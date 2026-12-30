Write-Host "=== Portable USB AI diagnostics ==="
$Root = Split-Path -Parent $PSScriptRoot
Write-Host "Project root: $Root"
Write-Host "Drive: $([System.IO.Path]::GetPathRoot($Root))"
Get-PSDrive -Name ([System.IO.Path]::GetPathRoot($Root).Substring(0,1)) | Format-List Name,Used,Free
foreach ($p in @("runtime\python\python.exe","runtime\llama\llama-server.exe","models\qwen2.5-1.5b-instruct-q4_k_m.gguf")) {
    $full = Join-Path $Root $p
    "{0}: {1}" -f $p,(Test-Path $full)
    if (Test-Path $full) { Get-Item $full | Select-Object Name,Length }
}
