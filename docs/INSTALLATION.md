# Installation guide (Windows)

## Before you begin
- Use a Windows 10/11 64-bit PC.
- Keep the USB connected throughout installation and use.
- Have at least 4 GB free space.
- Use an internet connection for the first download.
- The installer downloads the portable Python embeddable package, llama.cpp Windows CPU release and Qwen2.5 1.5B Q4_K_M GGUF model directly onto the USB.

## Install
1. Download this repository as a ZIP from GitHub.
2. Extract the repository contents into a folder on the USB, e.g. `H:\PORTABLE_AI`. The files `INSTALL.bat` and `START.bat` should be directly inside that folder.
3. Double-click `INSTALL.bat`.
4. Wait for downloads and verification to finish. Do not remove the USB.
5. If the llama.cpp release asset naming changes and the installer cannot identify it, download the official Windows CPU x64 ZIP from https://github.com/ggml-org/llama.cpp/releases and extract its contents into `runtime\llama`, then rerun the installer.
6. Run `START.bat` and approve the administrator prompt.
7. Open http://127.0.0.1:8080 in your browser.

## First run
- The app installs Windows Firewall outbound block rules for the exact portable Python and llama-server paths and begins OFFLINE.
- Local chat should work while offline.
- Click Enable internet to permit web search/page fetch for a maximum of 15 minutes.
- Click Turn internet OFF to revoke access immediately.
- Closing the app normally restores OFFLINE.

## Moving to another PC or USB drive letter
Keep the folder structure intact. Start.bat uses its own folder to locate files. Firewall rules are recreated at startup using the current absolute executable paths. Old rules from a different drive letter may remain; remove old `PortableUSB_AI_Python` and `PortableUSB_AI_Llama` rules from Windows Defender Firewall with Advanced Security if no longer needed.

## Performance
The 1.5B Q4 model is the starter choice for 8 GB RAM. USB 2.0 makes model loading slower; CPU and available RAM determine generation speed. Keep context at 2048 initially and close heavy applications. The model is not expected to be fast on a dual-core mobile CPU.
