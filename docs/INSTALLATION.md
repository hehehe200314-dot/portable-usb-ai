# Installation guide (Windows)

## Before you begin
- Use a Windows 10/11 64-bit PC.
- Keep the USB connected throughout installation and use.
- Keep at least 4 GB free on the USB (more is helpful for downloads and temporary ZIP files).
- Connect to the internet for the first installation only.
- No system-wide Python installation, CUDA toolkit, Visual Studio, or NVIDIA GPU is required.
- The installer downloads Python, llama.cpp and the model to USB. It also installs/updates Microsoft Visual C++ x64 runtime on Windows because native Windows binaries may need it. This one shared runtime is installed on the host PC, not kept portable on the USB.

## What gets installed

| Item | Version selected | Download / source |
|---|---|---|
| Portable Python | Python 3.15.3 x64 embeddable ZIP | [Official Python 3.15.3 release](https://www.python.org/downloads/release/python-3153/) |
| Inference engine | Newest llama.cpp release containing a Windows CPU x64 ZIP; exact tag and ZIP name are printed during install | [Official llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases) |
| Microsoft runtime | Latest supported Visual C++ v14 x64 Redistributable | [Microsoft official download](https://aka.ms/vc14/vc_redist.x64.exe) | Required by some Windows native binaries |
| Local AI model | Qwen2.5 1.5B Instruct Q4_K_M GGUF | [Official Qwen2.5 GGUF repository](https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF) |

The llama.cpp installer searches the 20 newest GitHub releases, including build-tagged releases, and selects the newest matching asset whose filename identifies Windows CPU x64. It does not select CUDA, Vulkan, ARM, or other GPU-specific packages.

## Install automatically
1. Download this repository as a ZIP: [portable-usb-ai main branch](https://github.com/hehehe200314-dot/portable-usb-ai/archive/refs/heads/main.zip).
2. Extract the ZIP into a folder on the USB, e.g. `H:\PORTABLE_AI`. Make sure `INSTALL.bat` is directly inside that folder, not inside an extra nested folder.
3. Connect to the internet and double-click `INSTALL.bat`.
4. A PowerShell window shows each component, download URL, selected llama.cpp tag, and verification result. Keep the USB connected and do not close the window.
5. When asked, approve the administrator prompt for the Microsoft Visual C++ runtime installation/update.
6. When it says INSTALLATION SUCCESSFUL, run `START.bat` and approve the administrator prompt.
7. Open [http://127.0.0.1:8080](http://127.0.0.1:8080).

## Manual recovery if automatic llama.cpp selection fails
1. Open [official llama.cpp releases](https://github.com/ggml-org/llama.cpp/releases).
2. Download the ZIP whose filename ends with `bin-win-cpu-x64.zip` (for example, a filename similar to `llama-b13815-bin-win-cpu-x64.zip`). Do not download CUDA, Vulkan, ARM64, or Linux.
3. Extract the ZIP into the USB folder `runtime\llama`. The final folder must contain `llama-server.exe` somewhere below it.
4. Run `INSTALL.bat` again. It will verify the Python runtime, server executable and model.

## First run
- The app installs Windows Firewall outbound block rules for the exact portable Python and llama-server paths and begins OFFLINE.
- Local chat should work while offline.
- Click Enable internet to permit web search/page fetch for a maximum of 15 minutes.
- Click Turn internet OFF to revoke access immediately.
- Closing the app normally restores OFFLINE.

## Moving to another PC or USB drive letter
Keep the folder structure intact. Start.bat uses its own folder to locate files. Firewall rules are recreated at startup using the current absolute executable paths. Old rules from a different drive letter may remain; remove old `PortableUSB_AI_Python` and `PortableUSB_AI_Llama` rules from Windows Defender Firewall with Advanced Security if no longer needed.

## Performance
The 1.5B Q4 model is the starter choice for 8 GB RAM. USB 2.0 makes model loading slower; CPU and available RAM determine generation speed. Keep context at 2048 initially and close heavy applications. A newer/larger model is not automatically faster or better on this dual-core, 8 GB laptop.
