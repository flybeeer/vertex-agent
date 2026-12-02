@echo off
REM activate.bat - activate the vertex-agent venv and set default env vars (cmd.exe).
REM Call it so the changes stay in your shell:
REM     call activate.bat
REM Do NOT use setlocal here - env vars must leak into the calling shell.

set "HERE=%~dp0"
set "VENV_ACT=%HERE%venv\Scripts\activate.bat"

if not exist "%VENV_ACT%" (
    echo venv not found. Run install_offline.bat first.
    goto :eof
)

REM activate the venv (adds venv\Scripts to PATH for this shell)
call "%VENV_ACT%"

REM ---- agent defaults (edit as needed) ----
set "AGENT_BASE_URL=http://127.0.0.1:8787/v1"
set "AGENT_API_KEY=unused"
set "AGENT_MODEL=gemini-2.5-flash"
REM set "AGENT_WORKDIR=C:\path\to\your\project"   & REM <-- set before running the agent
REM set "AGENT_ALLOW_BASH=1"                        & REM uncomment to enable run_bash

REM ---- proxy defaults (only in the terminal that RUNS the proxy) ----
REM set "VERTEX_PROJECT=your-gcp-project-id"
REM set "VERTEX_LOCATION=us-central1"
REM set "PROXY_PORT=8787"
REM behind corporate TLS inspection, also:
REM set "REQUESTS_CA_BUNDLE=C:\hermes\ca-bundle.pem"
REM set "SSL_CERT_FILE=C:\hermes\ca-bundle.pem"

echo venv activated.
python --version
echo AGENT_MODEL=%AGENT_MODEL%  AGENT_BASE_URL=%AGENT_BASE_URL%
if not defined AGENT_WORKDIR echo NOTE: set AGENT_WORKDIR before running vertex_agent.py
