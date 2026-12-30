$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Write-Host "Portable USB AI - read-only USB benchmark"
Write-Host "Project root: $Root"
$File = Get-ChildItem -LiteralPath $Root -File -Recurse -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Length -gt 100MB } |
    Sort-Object Length -Descending |
    Select-Object -First 1
if (-not $File) {
    Write-Host "No file larger than 100 MB found."
    Write-Host "After installation, the GGUF model file can be used for this test."
    exit 1
}
Write-Host ("Test file: {0}" -f $File.FullName)
Write-Host ("Size: {0:N2} MB" -f ($File.Length / 1MB))
$stream = [System.IO.File]::OpenRead($File.FullName)
$buffer = New-Object byte[] (4MB)
$timer = [Diagnostics.Stopwatch]::StartNew()
$total = 0L
try {
    while (($read = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) { $total += $read }
} finally {
    $timer.Stop()
    $stream.Dispose()
}
$speed = ($total / 1MB) / [Math]::Max($timer.Elapsed.TotalSeconds, 0.001)
Write-Host ""
Write-Host ("Sequential read speed: {0:N2} MB/s" -f $speed)
Write-Host ("Read duration: {0}" -f $timer.Elapsed)
Write-Host "This is a sequential-read estimate, not a model tokens/second benchmark."
