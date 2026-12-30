$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Ensure-Dir($Path) {
    New-Item -ItemType Directory -Force -Path $Path | Out-Null
}
function Download-File($Url, $Destination) {
    Write-Host "Downloading $Url"
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
}
function Expand-Zip($Zip, $Destination) {
    Ensure-Dir $Destination
    Expand-Archive -LiteralPath $Zip -DestinationPath $Destination -Force
}

foreach ($d in @("runtime\python","runtime\llama","models","chats","knowledge","database","logs","config")) {
    Ensure-Dir (Join-Path $Root $d)
}

$Temp = Join-Path $Root "logs\download-temp"
Ensure-Dir $Temp

# Portable Python 3.12 embeddable package (x64). No system-wide installation.
$PythonZip = Join-Path $Temp "python-3.12.10-embed-amd64.zip"
$PythonUrl = "https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-amd64.zip"
Download-File $PythonUrl $PythonZip
Expand-Zip $PythonZip (Join-Path $Root "runtime\python")

# Enable site imports in the embeddable distribution (needed for normal stdlib site setup).
$Pth = Join-Path $Root "runtime\python\python312._pth"
if (Test-Path $Pth) {
    $Text = Get-Content $Pth -Raw
    $Text = $Text -replace '#import site', 'import site'
    Set-Content -Path $Pth -Value $Text -Encoding ASCII
}

# Find latest official llama.cpp Windows CPU x64 release asset.
$Headers = @{ "User-Agent" = "Portable-USB-AI-Installer"; "Accept" = "application/vnd.github+json" }
$Release = Invoke-RestMethod -Headers $Headers -Uri "https://api.github.com/repos/ggml-org/llama.cpp/releases/latest"
$Asset = $Release.assets | Where-Object {
    $_.name -match 'win-cpu-x64.*\.zip$' -or $_.name -match 'bin-win-cpu-x64.*\.zip$'
} | Select-Object -First 1
if (-not $Asset) {
    throw "Could not identify the official llama.cpp Windows CPU x64 ZIP in latest release. Download it manually from https://github.com/ggml-org/llama.cpp/releases and extract its contents into runtime\llama."
}
$LlamaZip = Join-Path $Temp $Asset.name
Download-File $Asset.browser_download_url $LlamaZip
Expand-Zip $LlamaZip (Join-Path $Root "runtime\llama")

$Server = Get-ChildItem (Join-Path $Root "runtime\llama") -Filter "llama-server.exe" -Recurse | Select-Object -First 1
if (-not $Server) { throw "llama-server.exe was not found after extraction. Check the release archive." }

# Download the official Qwen GGUF model from Hugging Face.
$Model = Join-Path $Root "models\qwen2.5-1.5b-instruct-q4_k_m.gguf"
$ModelUrl = "https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf"
if (-not (Test-Path $Model)) {
    Download-File $ModelUrl $Model
}

# Save resolved llama-server path for the app.
$ConfigPath = Join-Path $Root "config\settings.json"
$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$Config.llama_server = $Server.FullName.Substring($Root.Length).TrimStart('\', '/').Replace('\', '/')
$Config | ConvertTo-Json -Depth 5 | Set-Content -Path $ConfigPath -Encoding UTF8

# Verify both runtimes.
& (Join-Path $Root "runtime\python\python.exe") --version
if ($LASTEXITCODE -ne 0) { throw "Portable Python failed its version check." }
& $Server.FullName --version
if ($LASTEXITCODE -ne 0) { throw "llama-server failed its version check. Check DLLs and CPU build." }

Write-Host ""
Write-Host "Installation successful."
Write-Host "USB project root: $Root"
Write-Host "Model: $Model"
