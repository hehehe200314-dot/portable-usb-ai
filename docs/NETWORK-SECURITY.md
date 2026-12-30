# Network security model

## OFFLINE
The app creates two Windows Defender Firewall outbound BLOCK rules scoped to the predefined Internet address range, so local loopback connections to the model and dashboard remain available:
- PortableUSB_AI_Python: the dedicated embeddable Python executable under this USB project.
- PortableUSB_AI_Llama: llama-server.exe under this USB project.

The rules are enabled by default. The UI binds only to 127.0.0.1. The local browser UI talks to the local Python server and llama-server; Windows Firewall normally does not filter loopback traffic.

## ONLINE
The dashboard disables those two program-specific block rules. This allows the app's Python process to make HTTP/HTTPS requests for its search and fetch functions. The permission expires after 15 minutes by default (configurable in config/settings.json) and a watchdog restores OFFLINE.

## Shutdown and recovery
Normal application shutdown restores OFFLINE. If Windows crashes, power is lost, or the app is force-killed while ONLINE, the online rule state may persist. Run SET-OFFLINE.bat as Administrator to re-enable the block rules. If the USB is not connected, Windows Firewall rules may still reference its old path; reconnect the USB and run the recovery script.

## Scope and limitations
- This is process-specific outbound filtering for public Internet destinations, not a system-wide network kill switch. Local LAN destinations are not universally blocked by these rules; the app's URL fetcher separately rejects private and loopback targets.
- The browser is not blocked; it displays the local UI and remains a separate internet-capable application.
- Firewall rules do not prevent all possible data exfiltration by other executables, browser extensions, or Windows components.
- Do not execute untrusted code through this app.
- Search providers and visited websites receive normal network requests in ONLINE mode.
- The app blocks private and loopback destination URLs in its page-fetch helper to reduce server-side request forgery risks.
- The helper is a basic research utility, not a hardened general-purpose browser. It does not execute page JavaScript.
- Review the firewall rules in Windows Defender Firewall with Advanced Security.
