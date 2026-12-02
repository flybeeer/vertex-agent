# install_offline.ps1 — build a venv for vertex-agent with NO network.
# Installs every dependency from the local .\wheelhouse (prebuilt for Windows + Python 3.10).
#
# Usage (from the folder that contains this script + wheelhouse\):
#   powershell -ExecutionPolicy Bypass -File .\install_offline.ps1
#   # or point at a specific python:
#   powershell -ExecutionPolicy Bypass -File .\install_offline.ps1 -Python "C:\Python310\python.exe"

param(
    [string]$Python = "python",
    [string]$VenvDir = ".\venv"
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$wheelhouse = Join-Path $here "wheelhouse"
$reqs = Join-Path $here "requirements-all.txt"

Write-Host "==> vertex-agent offline install"

# sanity
if (-not (Test-Path $wheelhouse)) { throw "wheelhouse folder not found next to this script" }
& $Python --version
$ver = (& $Python -c "import sys;print('%d.%d'%sys.version_info[:2])")
if ($ver -ne "3.10") {
    Write-Warning "These wheels are built for Python 3.10 (found $ver). pydantic-core/jiter/cffi/cryptography will NOT install on a different minor version. Use a 3.10 interpreter (pass -Python <path>)."
}

# 1. create venv (offline — no network needed)
Write-Host "==> creating venv at $VenvDir"
& $Python -m venv $VenvDir
$venvPy = Join-Path $VenvDir "Scripts\python.exe"

# 2. install everything from the local wheelhouse, no index
Write-Host "==> installing from local wheelhouse (no network)"
& $venvPy -m pip install --no-index --find-links $wheelhouse -r $reqs

Write-Host ""
Write-Host "==> done. activate with:"
Write-Host "    .\venv\Scripts\Activate.ps1"
Write-Host "    (or run:  .\activate.ps1  for env + hints)"
