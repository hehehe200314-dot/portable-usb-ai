$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Ensure-Dir([string]$Path) {
    New-Item -ItemType Directory -Force -Path $Path | Out-Null
}
function Download-File([string]$Url, [string]$Destination) {
    Write-Host ""
    Write-Host "Downloading: $Url" -ForegroundColor Cyan
    Write-Host "Saving to:    $Destination"
    if (Test-Path $Destination) { Remove-Item -LiteralPath $Destination -Force }
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
    if (-not (Test-Path $Destination) -or (Get-Item $Destination).Length -lt 1024) {
        throw "Download failed or returned an unexpectedly small file: $Destination"
    }
}
function Expand-Zip([string]$Zip, [string]$Destination) {
    Ensure-Dir $Destination
    Write-Host "Extracting $([IO.Path]::GetFileName($Zip)) ..."
    Expand-Archive -LiteralPath $Zip -DestinationPath $Destination -Force
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " PORTABLE USB AI - AUTOMATIC INSTALLER"
Write-Host " Windows x64 | CPU mode | all project files stored on USB"
Write-Host "============================================================" -ForegroundColor Cyan

if (-not [Environment]::Is64BitOperatingSystem) {
    throw "This build requires 64-bit Windows."
}
$Drive = [IO.Path]::GetPathRoot($Root)
$FreeGB = [math]::Round((Get-PSDrive -Name $Drive.Substring(0,1)).Free / 1GB, 2)
Write-Host "USB/project location: $Root"
Write-Host "Free space on drive:  $FreeGB GB"
if ($FreeGB -lt 3.5) {
    throw "At least 3.5 GB free space is recommended. Free space and run INSTALL.bat again."
}

foreach ($d in @("runtime\python","runtime\llama","models","chats","knowledge","database","logs","config")) {
    Ensure-Dir (Join-Path $Root $d)
}
$Temp = Join-Path $Root "logs\download-temp"
Ensure-Dir $Temp

# Python 3.15.3 is the latest stable Python release as of 30 Dec 2026.
# Use the official Windows embeddable x64 ZIP: portable, no system-wide install.
$PythonVersion = "3.15.3"
$PythonBase = "https://www.python.org/ftp/python/$PythonVersion"
$PythonName = "python-$PythonVersion-embed-amd64.zip"
$PythonZip = Join-Path $Temp $PythonName
$PythonUrl = "$PythonBase/$PythonName"
Write-Host ""
Write-Host "[1/3] Portable Python $PythonVersion (official python.org)" -ForegroundColor Green
# Remove older embedded runtimes first so stale DLLs and *_._pth files cannot be selected.
$PythonRuntime = Join-Path $Root "runtime\python"
if (Test-Path $PythonRuntime) { Remove-Item -LiteralPath $PythonRuntime -Recurse -Force }
Ensure-Dir $PythonRuntime
Download-File $PythonUrl $PythonZip
Expand-Zip $PythonZip $PythonRuntime

# Enable site imports in the embeddable distribution. The filename changes
# between Python minor versions, so locate it rather than hard-code python312.
$Pth = Get-ChildItem (Join-Path $Root "runtime\python") -Filter "python*._pth" | Select-Object -First 1
if (-not $Pth) { throw "Python embeddable configuration file (*._pth) was not found." }
$PthText = Get-Content $Pth.FullName -Raw
if ($PthText -match '(?m)^\s*#\s*import site\s*$') {
    $PthText = $PthText -replace '(?m)^\s*#\s*import site\s*$', 'import site'
    Set-Content -Path $Pth.FullName -Value $PthText -Encoding ASCII
}

Write-Host ""
Write-Host "[2/3] Latest available llama.cpp Windows CPU x64 build (GitHub)" -ForegroundColor Green
$LlamaRuntime = Join-Path $Root "runtime\llama"
if (Test-Path $LlamaRuntime) { Remove-Item -LiteralPath $LlamaRuntime -Recurse -Force }
Ensure-Dir $LlamaRuntime
$Headers = @{ "User-Agent" = "Portable-USB-AI-Installer"; "Accept" = "application/vnd.github+json" }
$ReleaseApi = "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=20"
try {
    $Releases = Invoke-RestMethod -Headers $Headers -Uri $ReleaseApi
} catch {
    throw "Could not query GitHub releases for llama.cpp. Check internet/proxy access and retry. Details: $($_.Exception.Message)"
}
$ChosenRelease = $null
$Asset = $null
foreach ($r in $Releases) {
    $candidate = $r.assets | Where-Object {
        $_.name -match '^llama-.*-bin-win-cpu-x64\.zip$' -or
        $_.name -match 'bin-win-cpu-x64.*\.zip$' -or
        $_.name -match 'win-cpu-x64.*\.zip$'
    } | Select-Object -First 1
    if ($candidate) {
        $ChosenRelease = $r
        $Asset = $candidate
        break
    }
}
if (-not $Asset) {
    $Available = @()
    foreach ($r in $Releases) { $Available += @($r.assets | ForEach-Object { $_.name }) }
    $AssetList = ($Available | Select-Object -First 20) -join ", "
    throw "No Windows CPU x64 ZIP was found in the 20 latest llama.cpp releases. Assets seen: $AssetList. Open https://github.com/ggml-org/llama.cpp/releases and download the asset whose name ends in bin-win-cpu-x64.zip."
}
Write-Host "Selected release: $($ChosenRelease.tag_name)"
Write-Host "Selected asset:   $($Asset.name)"
$LlamaZip = Join-Path $Temp $Asset.name
Download-File $Asset.browser_download_url $LlamaZip
Expand-Zip $LlamaZip $LlamaRuntime

# llama.cpp Windows CPU binaries may depend on Microsoft's Visual C++ v14 runtime.
# Install the official x64 redistributable when it is not already registered.
Write-Host ""
Write-Host "[3/4] Checking Microsoft Visual C++ x64 runtime" -ForegroundColor Green
$VcRuntimeKey = "HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64"
$VcRuntime = Get-ItemProperty -Path $VcRuntimeKey -ErrorAction SilentlyContinue
if (-not $VcRuntime -or $VcRuntime.Installed -ne 1) {
    $VcRedist = Join-Path $Temp "vc_redist.x64.exe"
    Download-File "https://aka.ms/vc14/vc_redist.x64.exe" $VcRedist
    Write-Host "Microsoft Visual C++ runtime is missing. Windows will request administrator approval."
    $VcProcess = Start-Process -FilePath $VcRedist -ArgumentList "/install /quiet /norestart" -Wait -PassThru -Verb RunAs
    if ($VcProcess.ExitCode -notin @(0, 1638, 3010)) {
        throw "Microsoft Visual C++ Redistributable installation failed with exit code $($VcProcess.ExitCode). Install it manually from https://aka.ms/vc14/vc_redist.x64.exe and rerun INSTALL.bat."
    }
    Write-Host "Microsoft Visual C++ runtime installer exit code: $($VcProcess.ExitCode)"
} else {
    Write-Host "Microsoft Visual C++ x64 runtime is already installed (version $($VcRuntime.Version))."
}

$Server = Get-ChildItem (Join-Path $Root "runtime\llama") -Filter "llama-server.exe" -Recurse | Select-Object -First 1
if (-not $Server) {
    throw "The ZIP was downloaded and extracted, but llama-server.exe was not found. Delete runtime\llama and rerun INSTALL.bat. If it repeats, use the manual instructions in docs\INSTALLATION.md."
}

Write-Host ""
Write-Host "[4/4] Qwen2.5 1.5B Instruct Q4_K_M model (Hugging Face)" -ForegroundColor Green
$Model = Join-Path $Root "models\qwen2.5-1.5b-instruct-q4_k_m.gguf"
$ModelUrl = "https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf"
if (-not (Test-Path $Model) -or (Get-Item $Model).Length -lt 500MB) {
    Download-File $ModelUrl $Model
} else {
    Write-Host "Model already exists; keeping the existing file."
}

# Save the actual discovered server path in settings.
$ConfigPath = Join-Path $Root "config\settings.json"
$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$Config.llama_server = $Server.FullName.Substring($Root.Length).TrimStart('\', '/').Replace('\', '/')
$Config | ConvertTo-Json -Depth 5 | Set-Content -Path $ConfigPath -Encoding UTF8

Write-Host ""
Write-Host "Verifying installed components..." -ForegroundColor Cyan
$PythonExe = Join-Path $Root "runtime\python\python.exe"
& $PythonExe --version
if ($LASTEXITCODE -ne 0) { throw "Portable Python failed its version check." }
$VersionOutput = & $Server.FullName --version 2>&1 | Out-String
$ServerExitCode = $LASTEXITCODE
Write-Host $VersionOutput
if ($ServerExitCode -ne 0) {
    $ExitHex = "0x{0:X8}" -f ($ServerExitCode -band 0xffffffff)
    Write-Host "llama-server exit code: $ServerExitCode ($ExitHex)" -ForegroundColor Red
    Write-Host "llama-server location: $($Server.FullName)"
    Write-Host "DLL files found beside/under the runtime:"
    Get-ChildItem (Split-Path -Parent $Server.FullName) -Filter "*.dll" -Recurse | Select-Object -ExpandProperty Name -Unique | Write-Host
    if ($ExitHex -eq "0xC0000135") {
        throw "Windows could not load a required DLL (0xC0000135). The installer attempted to install Microsoft's VC++ x64 runtime. If the error remains, install it manually from https://aka.ms/vc14/vc_redist.x64.exe, restart Windows, and rerun INSTALL.bat."
    }
    throw "llama-server --version failed with exit code $ServerExitCode ($ExitHex). See the output above. Do not download individual DLLs from third-party sites."
}
if ((Get-Item $Model).Length -lt 500MB) { throw "The GGUF model file is too small; the download may be incomplete." }

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host " INSTALLATION SUCCESSFUL"
Write-Host " Python:      $PythonVersion (portable x64)"
Write-Host " llama.cpp:   $($ChosenRelease.tag_name) (Windows CPU x64)"
Write-Host " Model:       Qwen2.5 1.5B Instruct Q4_K_M"
Write-Host " Python path: $PythonExe"
Write-Host " Server path: $($Server.FullName)"
Write-Host " Model path:  $Model"
Write-Host "============================================================" -ForegroundColor Green
Write-Host "Next: run START.bat, approve the administrator prompt, then open http://127.0.0.1:8080"
