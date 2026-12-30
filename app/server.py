import json
import os
import re
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from ipaddress import ip_address

ROOT = Path(__file__).resolve().parent.parent
os.chdir(ROOT)
CONFIG = json.loads((ROOT / "config" / "settings.json").read_text(encoding="utf-8-sig"))
LOG = ROOT / "logs" / "app.log"
CHAT_DIR = ROOT / "chats"
CHAT_DIR.mkdir(exist_ok=True)
MODE_LOCK = threading.Lock()
ONLINE_UNTIL = 0.0
MODE = "OFFLINE"
LLAMA = None
STOP = threading.Event()

def log(message):
    LOG.parent.mkdir(exist_ok=True)
    with LOG.open("a", encoding="utf-8") as f:
        f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + str(message) + "\n")

def ps_firewall(mode):
    script = ROOT / "scripts" / "Firewall.ps1"
    cmd = ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(script), "-Mode", mode.title()]
    result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    if result.returncode:
        raise RuntimeError((result.stderr or result.stdout or "Firewall command failed").strip())
    log("Firewall set to " + mode)

def set_mode(online):
    global MODE, ONLINE_UNTIL
    with MODE_LOCK:
        if online:
            ps_firewall("Online")
            MODE = "ONLINE"
            ONLINE_UNTIL = time.time() + int(CONFIG.get("online_minutes", 15)) * 60
        else:
            ps_firewall("Offline")
            MODE = "OFFLINE"
            ONLINE_UNTIL = 0.0
    return status()

def status():
    with MODE_LOCK:
        remaining = max(0, int(ONLINE_UNTIL - time.time())) if MODE == "ONLINE" else 0
        return {"mode": MODE, "seconds_remaining": remaining}

def require_online():
    with MODE_LOCK:
        if MODE != "ONLINE" or time.time() >= ONLINE_UNTIL:
            raise PermissionError("Internet is OFFLINE. Enable ONLINE mode in the dashboard first.")

def public_url(url):
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme not in ("http", "https") or not parsed.hostname:
        raise ValueError("Only valid http:// and https:// URLs are allowed.")
    host = parsed.hostname.lower()
    if host in ("localhost",) or host.endswith(".local"):
        raise ValueError("Local-network destinations are not allowed.")
    try:
        infos = socket.getaddrinfo(host, parsed.port or (443 if parsed.scheme == "https" else 80), type=socket.SOCK_STREAM)
        for info in infos:
            addr = ip_address(info[4][0])
            if not addr.is_global:
                raise ValueError("Private, loopback and non-public network destinations are blocked.")
    except socket.gaierror as exc:
        raise ValueError("Could not resolve the website hostname.") from exc
    return url

def fetch_url(url, limit=18000):
    require_online()
    url = public_url(url)
    req = urllib.request.Request(url, headers={"User-Agent": "PortableUSB-AI/1.0 (local research assistant)"})
    with urllib.request.urlopen(req, timeout=15) as response:
        data = response.read(2_000_000)
        charset = response.headers.get_content_charset() or "utf-8"
    text = data.decode(charset, errors="replace")
    text = re.sub(r"(?is)<(script|style|noscript).*?>.*?</\\1>", " ", text)
    text = re.sub(r"(?s)<[^>]+>", " ", text)
    text = re.sub(r"&nbsp;|&#160;", " ", text)
    text = re.sub(r"&amp;", "&", text)
    text = re.sub(r"\\s+", " ", text).strip()
    return text[:limit]

def search_web(query):
    require_online()
    q = urllib.parse.quote_plus(query[:300])
    search_url = "https://html.duckduckgo.com/html/?q=" + q
    req = urllib.request.Request(search_url, headers={"User-Agent": "Mozilla/5.0 PortableUSB-AI/1.0"})
    with urllib.request.urlopen(req, timeout=15) as response:
        html = response.read(1_500_000).decode("utf-8", errors="replace")
    # Extract result links from DuckDuckGo's HTML response before stripping markup.
    results = []
    for match in re.finditer(r'<a[^>]+class="result__a"[^>]+href="([^"]+)"[^>]*>(.*?)</a>', html, re.I | re.S):
        href = match.group(1)
        title = re.sub(r"<.*?>", "", match.group(2)).strip()
        title = re.sub(r"\\s+", " ", title)
        href = urllib.parse.unquote(href)
        if "uddg=" in href:
            href = urllib.parse.parse_qs(urllib.parse.urlparse(href).query).get("uddg", [href])[0]
        if href.startswith("http"):
            results.append({"title": title[:200], "url": href})
        if len(results) >= int(CONFIG.get("max_search_results", 5)):
            break
    return results

def llama_chat(messages):
    url = "http://127.0.0.1:%s/v1/chat/completions" % CONFIG["llama_port"]
    payload = json.dumps({"messages": messages, "temperature": 0.7, "max_tokens": 700, "stream": False}).encode()
    req = urllib.request.Request(url, data=payload, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=180) as response:
        data = json.loads(response.read().decode("utf-8"))
    return data["choices"][0]["message"]["content"]

def start_llama():
    global LLAMA
    exe = ROOT / CONFIG["llama_server"]
    model = ROOT / CONFIG["model_file"]
    if not exe.exists() or not model.exists():
        raise FileNotFoundError("Model or llama-server missing. Run INSTALL.bat.")
    cmd = [str(exe), "-m", str(model), "-c", str(CONFIG["context_size"]), "-t", str(CONFIG["threads"]), "-ngl", "0", "--host", "127.0.0.1", "--port", str(CONFIG["llama_port"])]
    LLAMA = subprocess.Popen(cmd, cwd=str(ROOT), stdout=(ROOT / "logs" / "llama.log").open("a", encoding="utf-8"), stderr=subprocess.STDOUT)
    deadline = time.time() + 180
    while time.time() < deadline:
        if LLAMA.poll() is not None:
            raise RuntimeError("llama-server exited. Inspect logs/llama.log.")
        try:
            urllib.request.urlopen("http://127.0.0.1:%s/health" % CONFIG["llama_port"], timeout=2).close()
            log("llama-server ready")
            return
        except Exception:
            time.sleep(1)
    raise TimeoutError("Timed out waiting for llama-server. Inspect logs/llama.log.")

HTML = """<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Portable USB AI</title>
<style>
:root{color-scheme:dark;font-family:Segoe UI,Arial;background:#0b1020;color:#e8edf8}*{box-sizing:border-box}body{margin:0}.wrap{max-width:960px;margin:auto;padding:24px}.top{display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap}.panel{background:#151d32;border:1px solid #293650;border-radius:16px;padding:18px;margin:16px 0}.muted{color:#9baac4;font-size:13px}.pill{padding:7px 12px;border-radius:30px;background:#293650}.online{background:#145b3a}.offline{background:#63342e}button{border:0;border-radius:10px;padding:11px 16px;background:#315ee8;color:white;font-weight:600;cursor:pointer}button.secondary{background:#33415c}button:disabled{opacity:.5}textarea,input{width:100%;background:#0d1528;border:1px solid #35435e;border-radius:10px;color:white;padding:12px;font:inherit}textarea{min-height:100px;resize:vertical}.row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}.row button{flex:1}.chat{white-space:pre-wrap;line-height:1.5}.msg{padding:12px;border-radius:12px;background:#0d1528;margin:10px 0}.user{border-left:3px solid #6288ff}.assistant{border-left:3px solid #39b980}.small{font-size:12px;color:#9baac4}a{color:#8eafff}
</style></head><body><div class="wrap">
<div class="top"><div><h1 style="margin:0">Portable USB AI</h1><div class="muted">Local model · USB storage · Windows firewall control</div></div><div id="mode" class="pill offline">OFFLINE</div></div>
<div class="panel"><div class="row" style="justify-content:space-between"><div><b>Internet access for AI tools</b><div class="muted">Offline is the default. Online permission expires automatically.</div></div><button id="toggle" class="secondary">Enable internet</button></div><p id="timer" class="small">Internet blocked for configured AI processes.</p></div>
<div class="panel"><h3>Chat with your local model</h3><div id="messages" class="chat"></div><textarea id="prompt" placeholder="Ask your local AI something..."></textarea><div class="row" style="margin-top:10px"><button id="send">Send message</button><button id="clear" class="secondary">Clear display</button></div></div>
<div class="panel"><h3>Web search (requires ONLINE)</h3><input id="query" placeholder="Search the web..."><div class="row" style="margin-top:10px"><button id="search">Search web</button><button id="read" class="secondary">Read URL</button></div><input id="url" placeholder="https://example.com" style="margin-top:10px"><div id="webout" class="chat"></div></div>
<div class="small">Local dashboard: 127.0.0.1 · Chats saved on USB · Do not expose this service to a network.</div></div>
<script>
const $=id=>document.getElementById(id);let history=[];
function show(role,text){const d=document.createElement('div');d.className='msg '+role;d.textContent=(role==='user'?'You: ':'AI: ')+text;$('messages').appendChild(d);d.scrollIntoView({behavior:'smooth'});}
async function api(path,data){const r=await fetch(path,{method:data?'POST':'GET',headers:{'Content-Type':'application/json'},body:data?JSON.stringify(data):undefined});const j=await r.json();if(!r.ok)throw Error(j.error||'Request failed');return j;}
async function refresh(){try{const s=await api('/api/status');$('mode').textContent=s.mode;$('mode').className='pill '+s.mode.toLowerCase();$('toggle').textContent=s.mode==='ONLINE'?'Turn internet OFF':'Enable internet';$('timer').textContent=s.mode==='ONLINE'?'Online permission remaining: '+Math.ceil(s.seconds_remaining/60)+' minute(s).':'Internet blocked for configured AI processes.';}catch(e){$('timer').textContent=e.message;}}
$('toggle').onclick=async()=>{try{const s=await api('/api/network',{online:$('mode').textContent!=='ONLINE'});await refresh();}catch(e){alert(e.message)}};
$('send').onclick=async()=>{const p=$('prompt').value.trim();if(!p)return;$('prompt').value='';show('user',p);history.push({role:'user',content:p});$('send').disabled=true;try{const r=await api('/api/chat',{messages:history});history.push({role:'assistant',content:r.answer});show('assistant',r.answer);}catch(e){show('assistant','Error: '+e.message)}finally{$('send').disabled=false;}};
$('clear').onclick=()=>{$('messages').innerHTML='';history=[];};
$('search').onclick=async()=>{try{const r=await api('/api/search',{query:$('query').value});$('webout').textContent=JSON.stringify(r.results,null,2);}catch(e){$('webout').textContent=e.message;}};
$('read').onclick=async()=>{try{const r=await api('/api/fetch',{url:$('url').value});$('webout').textContent=r.text;}catch(e){$('webout').textContent=e.message;}};
setInterval(refresh,2000);refresh();
</script></body></html>"""

class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        log(fmt % args)
    def send_json(self, obj, code=200):
        raw = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code); self.send_header("Content-Type","application/json; charset=utf-8")
        self.send_header("Content-Length",str(len(raw))); self.send_header("Cache-Control","no-store")
        self.end_headers(); self.wfile.write(raw)
    def body(self):
        n = int(self.headers.get("Content-Length","0"))
        if n > 1000000: raise ValueError("Request too large.")
        return json.loads(self.rfile.read(n).decode("utf-8")) if n else {}
    def do_GET(self):
        if self.path == "/":
            raw=HTML.encode()
            self.send_response(200);self.send_header("Content-Type","text/html; charset=utf-8")
            self.send_header("Content-Length",str(len(raw)));self.end_headers();self.wfile.write(raw)
        elif self.path == "/api/status": self.send_json(status())
        else: self.send_json({"error":"Not found"},404)
    def do_POST(self):
        try:
            data=self.body()
            if self.path=="/api/network":
                online=bool(data.get("online"))
                self.send_json(set_mode(online))
            elif self.path=="/api/chat":
                msgs=data.get("messages",[])
                if not isinstance(msgs,list) or len(msgs)>30: raise ValueError("Invalid conversation history.")
                answer=llama_chat(msgs)
                stamp=time.strftime("%Y%m%d")
                with (CHAT_DIR/("chat-"+stamp+".jsonl")).open("a",encoding="utf-8") as f:
                    f.write(json.dumps({"time":time.time(),"messages":msgs,"answer":answer},ensure_ascii=False)+"\n")
                self.send_json({"answer":answer})
            elif self.path=="/api/search":
                self.send_json({"results":search_web(str(data.get("query","")))})
            elif self.path=="/api/fetch":
                self.send_json({"text":fetch_url(str(data.get("url","")))})
            else: self.send_json({"error":"Not found"},404)
        except PermissionError as e: self.send_json({"error":str(e)},403)
        except Exception as e:
            log("ERROR "+repr(e)); self.send_json({"error":str(e)},500)

def watchdog():
    while not STOP.wait(2):
        with MODE_LOCK:
            expired = MODE=="ONLINE" and time.time() >= ONLINE_UNTIL
        if expired:
            try: set_mode(False)
            except Exception as exc: log("WATCHDOG ERROR "+repr(exc))

def main():
    global MODE
    # Must be elevated so the process can create firewall rules.
    try:
        set_mode(False)
        start_llama()
    except Exception as exc:
        log("STARTUP ERROR "+repr(exc))
        print("Startup failed:",exc)
        input("Press Enter to close...")
        return
    threading.Thread(target=watchdog,daemon=True).start()
    server=ThreadingHTTPServer((CONFIG["ui_host"],int(CONFIG["ui_port"])),Handler)
    server.daemon_threads=True
    print("Portable USB AI is ready: http://127.0.0.1:%s" % CONFIG["ui_port"])
    print("Network mode starts OFFLINE. Close this window to stop.")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        STOP.set()
        try: set_mode(False)
        except Exception as exc: log("SHUTDOWN OFFLINE ERROR "+repr(exc))
        server.server_close()
        if LLAMA and LLAMA.poll() is None:
            LLAMA.terminate()
            try: LLAMA.wait(timeout=10)
            except subprocess.TimeoutExpired: LLAMA.kill()
        log("Application stopped.")

if __name__=="__main__":
    main()
