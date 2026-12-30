param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("Offline","Online")]
    [string]$Mode,
    [switch]$InstallRules
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Config = Get-Content (Join-Path $Root "config\settings.json") -Raw | ConvertFrom-Json
$Python = Join-Path $Root $Config.python_executable
$Llama = Join-Path $Root $Config.llama_server

$targets = @(
    @{ Name = "PortableUSB_AI_Python"; Path = [System.IO.Path]::GetFullPath($Python) },
    @{ Name = "PortableUSB_AI_Llama"; Path = [System.IO.Path]::GetFullPath($Llama) }
)
foreach ($t in $targets) {
    if (-not (Test-Path $t.Path)) {
        throw "Required executable missing: $($t.Path). Run INSTALL.bat first."
    }
    $existing = Get-NetFirewallRule -Name $t.Name -ErrorAction SilentlyContinue
    if ($existing) { Remove-NetFirewallRule -Name $t.Name }
    New-NetFirewallRule -Name $t.Name -DisplayName $t.Name -Direction Outbound -Program $t.Path -Action Block -Profile Any -RemoteAddress Internet -Enabled ($Mode -eq "Offline") | Out-Null
}
Write-Output "Portable USB AI network mode: $Mode"
