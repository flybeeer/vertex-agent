# activate.ps1 — activate the vertex-agent venv and set default env vars.
# Dot-source it so the changes stay in your shell:
#     . .\activate.ps1
#
# Edit the values below to match your setup before first use.

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$activate = Join-Path $here "venv\Scripts\Activate.ps1"

if (-not (Test-Path $activate)) {
    Write-Error "venv not found. Run install_offline.ps1 first."
    return
}

# activate the venv
. $activate

# ---- agent defaults (edit as needed) ----
$env:AGENT_BASE_URL = "http://127.0.0.1:8787/v1"
$env:AGENT_API_KEY  = "unused"
$env:AGENT_MODEL    = "gemini-2.5-flash"
# $env:AGENT_WORKDIR = "C:\path\to\your\project"   # <-- set before running the agent
# $env:AGENT_ALLOW_BASH = "1"                       # uncomment to enable run_bash

# ---- proxy defaults (only needed in the terminal that RUNS the proxy) ----
# $env:VERTEX_PROJECT  = "your-gcp-project-id"
# $env:VERTEX_LOCATION = "us-central1"
# $env:PROXY_PORT      = "8787"
# behind corporate TLS inspection, also:
# $env:REQUESTS_CA_BUNDLE = "C:\hermes\ca-bundle.pem"
# $env:SSL_CERT_FILE      = "C:\hermes\ca-bundle.pem"

Write-Host "venv activated. python: $(python --version)"
Write-Host "AGENT_MODEL=$($env:AGENT_MODEL)  AGENT_BASE_URL=$($env:AGENT_BASE_URL)"
if (-not $env:AGENT_WORKDIR) {
    Write-Host "NOTE: set `$env:AGENT_WORKDIR before running vertex_agent.py" -ForegroundColor Yellow
}
