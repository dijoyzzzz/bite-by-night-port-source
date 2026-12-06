# Bite by Night Full Port - Phase 0 build.
# Runs the static source audit, then static validation, then packages only
# addon/bite_by_night. Legacy prototype, Roblox sources and generated output
# are never added to the ZIP.

[CmdletBinding()]
param(
    [string]$Python = $env:BBN_PYTHON
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$addonRoot = Join-Path $repoRoot "addon\bite_by_night"
$zipPath = Join-Path $repoRoot "bite_by_night_full_port.zip"

function Resolve-BbnPython {
    if ($Python -and (Test-Path -LiteralPath $Python)) {
        return $Python
    }
    foreach ($name in @("python", "python3", "py")) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) {
            return $cmd.Source
        }
    }
    $candidates = @(
        (Join-Path $repoRoot ".venv\Scripts\python.exe"),
        (Join-Path $repoRoot "python\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python312\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python311\python.exe"),
        (Join-Path $env:LOCALAPPDATA "Programs\Python\Python310\python.exe")
    )
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return $candidate
        }
    }
    throw "Python not found. Install Python or pass -Python <path> / set BBN_PYTHON."
}

if (-not (Test-Path -LiteralPath $addonRoot)) {
    Write-Host "ERROR: addon folder not found: $addonRoot" -ForegroundColor Red
    exit 1
}

$python = Resolve-BbnPython
Write-Host "Python: $python"

Write-Host ""
Write-Host "=== 1/3 audit_source.py ==="
& $python (Join-Path $PSScriptRoot "audit_source.py")
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: audit_source.py failed; build stopped." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== 2/3 validate_project.py (static only) ==="
& $python (Join-Path $PSScriptRoot "validate_project.py")
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: static validation failed; build stopped." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== 3/3 package addon/bite_by_night ==="
if (Test-Path -LiteralPath $zipPath) {
    Remove-Item -LiteralPath $zipPath -Force
    Write-Host "Removed old ZIP: $zipPath"
}

Compress-Archive -LiteralPath $addonRoot -DestinationPath $zipPath -CompressionLevel Optimal

$item = Get-Item -LiteralPath $zipPath
Write-Host ""
Write-Host "ZIP:  $($item.FullName)"
Write-Host "Size: $($item.Length) bytes"
exit 0
