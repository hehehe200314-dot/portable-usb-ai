# Troubleshooting

## llama-server exits immediately or prints no version
- Re-download the current repository ZIP and replace the old project scripts.
- Run `INSTALL.bat` again. The updated installer installs/updates the official Microsoft Visual C++ x64 Redistributable from https://aka.ms/vc14/vc_redist.x64.exe.
- Approve the UAC administrator prompt when the Visual C++ installer appears.
- The official llama.cpp Windows CPU ZIP must be extracted as a complete folder. Keep every DLL from that ZIP together with `llama-server.exe`; do not copy only the EXE.
- If the installer reports exit code `0xC0000135`, Windows could not load a required DLL. Install the Microsoft runtime manually from the link above, restart Windows, and rerun `INSTALL.bat`.
- Do not download individual DLL files from random DLL websites.
- If it still fails, run `powershell -ExecutionPolicy Bypass -File .\scripts\Diagnostics.ps1` and send the full output. Also send the exact exit code and any Windows missing-DLL dialog text.
- See `logs\llama.log` after app startup.

## Installer cannot find a llama.cpp ZIP
The upstream release asset naming may change. Download the Windows CPU x64 archive from https://github.com/ggml-org/llama.cpp/releases and extract all files into `runtime\llama`. Rerun INSTALL.bat.

## Model download fails
Check internet access, available USB space and the Hugging Face model page. The model is a large file; allow time for USB 2.0 writes. Do not rename the model unless you also update config/settings.json.

## Firewall access denied
Run START.bat and approve the UAC administrator prompt. Check that Windows Defender Firewall service is enabled. Corporate/school policy may prevent rule changes.

## Local browser cannot connect
Confirm the app console says it is ready at http://127.0.0.1:8080. Keep the console window open. Check that another app is not already using ports 8080 or 8081.

## Local model is slow
Close browsers and heavy apps, keep context at 2048, use AC power and allow the laptop to cool. USB 2.0 affects loading time; CPU/RAM determine token generation.

## Restore OFFLINE manually
Run SET-OFFLINE.bat and approve the administrator prompt. If the app is already running, click Turn internet OFF as well.
