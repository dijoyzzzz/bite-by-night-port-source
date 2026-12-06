$ErrorActionPreference = "Stop"

$addonDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$sourceDir = Join-Path $addonDir "bite_by_night_proto"
$zipPath = Join-Path $addonDir "bite_by_night_proto.zip"

if (-not (Test-Path -LiteralPath $sourceDir)) {
    throw "Addon folder not found: $sourceDir"
}

if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
    Write-Host "Removed old ZIP: $zipPath"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory(
    $sourceDir,
    $zipPath,
    [System.IO.Compression.CompressionLevel]::Optimal,
    $true
)

$zip = Get-Item -LiteralPath $zipPath
Write-Host ("Created ZIP: {0}" -f $zip.FullName)
Write-Host ("Size: {0:N0} bytes" -f $zip.Length)
