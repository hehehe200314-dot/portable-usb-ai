# Portable USB AI

A local-first Windows AI assistant designed to live on a USB drive. It runs a GGUF model locally with llama.cpp, stores its data beside the application, and provides a browser interface with an explicit Windows Firewall-controlled internet mode.

## Hardware target
- Windows 10/11 x64
- Intel/AMD CPU; CPU inference (no NVIDIA/CUDA requirement)
- 8 GB RAM: start with Qwen2.5 1.5B Instruct Q4_K_M and a 2,048-token context
- USB 2.0 works but model loading is slow; use a reliable USB 3.x drive where possible

## What this project does
- Installs a portable Python runtime, llama.cpp CPU runtime and a small GGUF model onto the selected USB drive.
- Starts llama-server and a local web dashboard.
- Stores chats, settings and logs under the USB project directory.
- Starts in OFFLINE mode and installs Windows Defender Firewall outbound block rules for the dedicated portable Python and llama-server executables.
- ONLINE mode temporarily disables those two program-specific block rules; OFFLINE re-enables them. The online permission has a time limit and resets to OFFLINE on normal app shutdown.
- Provides optional web search and page retrieval through the app's Python process.

## Important security and privacy notes
- The app requires Administrator approval to manage Windows Firewall rules.
- The firewall rules apply to the exact portable executable paths. They do not disable networking for Windows or other applications.
- This is an application-level control, not a whole-computer air gap. Do not run untrusted plugins or arbitrary shell commands.
- A forced power loss or process kill while ONLINE can prevent the normal shutdown reset. The firewall rule state persists; run `scripts/SET-OFFLINE.bat` as Administrator to restore OFFLINE.
- The browser UI is bound to 127.0.0.1 only. Do not expose it to your LAN.
- Internet search uses third-party public websites when ONLINE. Do not submit secrets.
- Windows may still write paging, temporary and system files to the host computer. This project keeps its own app/model/chat data on USB but cannot make Windows itself portable.
- Back up the USB. Flash drives can fail.
- Only download software and model files from the official sources listed in the installer.

## Quick start
1. Create an empty folder on the USB, e.g. `H:\PORTABLE_AI`.
2. Download this repository as a ZIP and extract its contents into that folder, or clone it there.
3. Run `INSTALL.bat` while connected to the internet. It downloads the portable runtime and model to the USB.
4. Run `START.bat` and approve the Windows administrator prompt.
5. Open `http://127.0.0.1:8080`.
6. The default network mode is OFFLINE. Use the dashboard toggle to enable internet tools temporarily.

See [docs/INSTALLATION.md](docs/INSTALLATION.md), [docs/NETWORK-SECURITY.md](docs/NETWORK-SECURITY.md), and [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Project layout
```
portable-usb-ai/
  app/                 Local web app and chat UI
  config/              Default configuration
  docs/                Setup, security and troubleshooting
  scripts/             Installer and Windows firewall helpers
  INSTALL.bat
  START.bat
  SET-OFFLINE.bat
```

## License
MIT. See [LICENSE](LICENSE). Third-party runtime and model licenses remain with their respective publishers.
