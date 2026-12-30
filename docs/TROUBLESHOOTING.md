# Troubleshooting

## llama-server exits immediately or prints no version
- Confirm `runtime\llama\llama-server.exe` exists.
- Confirm all DLL files from the same release archive are alongside the executable.
- Download the Windows x64 CPU build, not CUDA or ARM.
- Run `runtime\llama\llama-server.exe --version` from PowerShell and inspect its exit code.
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
