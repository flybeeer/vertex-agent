# vertex-agent

A tiny, Claude-Code-style **CLI coding agent** that runs on **Gemini (Vertex AI)**.

A command-line REPL where the model can **read / write / list files in one
directory** (and optionally run shell commands) through an agentic tool-calling
loop. The model speaks the OpenAI API and is reached through a small local proxy
that forwards to Vertex AI — so inference bills your Google Cloud account/credits,
not the AI Studio prepaid pool.

```
you ─> vertex_agent.py ──(OpenAI chat.completions + tools)──> proxy :8787 ─> Vertex AI (Gemini)
                                                                 ^ injects a GCP token
```

## Why

Google Cloud credits (scope *all of Google Cloud Platform*) pay for **Vertex AI**
but not the AI Studio Gemini API. Many OpenAI-compatible agents only know the
AI Studio endpoint. The `proxy/` here exposes an OpenAI-compatible endpoint backed
by Vertex, so any such agent — including this one — runs on Vertex with no code changes.

## Features

- REPL agent loop with OpenAI-style function calling.
- File tools **scoped to a working directory** — paths escaping it are refused.
- Optional `run_bash` tool (off by default), runs inside the working dir.
- Backend-agnostic: it's just the OpenAI SDK pointed at the proxy. Swap in any
  OpenAI-compatible endpoint if you like.

## Quick start

**1. Start the Vertex proxy** (needs Google Cloud CLI + ADC — see `proxy/WINDOWS.md`):

```bash
cd proxy
python -m venv venv && ./venv/bin/pip install -r requirements.txt   # Windows: .\venv\Scripts\...
# auth once:
gcloud auth application-default login
gcloud auth application-default set-quota-project <PROJECT_ID>
# run:
VERTEX_PROJECT=<PROJECT_ID> VERTEX_LOCATION=us-central1 ./venv/bin/python vertex_proxy.py
# health: curl http://127.0.0.1:8787/healthz
```

**2. Run the agent** (new terminal):

```bash
python -m venv venv && ./venv/bin/pip install -r requirements.txt
AGENT_WORKDIR=./myproject ./venv/bin/python vertex_agent.py
# Windows PowerShell:
#   $env:AGENT_WORKDIR="C:\path\to\project"; .\venv\Scripts\python vertex_agent.py
```

Type a request, e.g. `create app.py with a FastAPI hello-world, then read it back`.
`/exit` to quit.

## Config (env vars)

| Var | Default | Meaning |
|---|---|---|
| `AGENT_BASE_URL` | `http://127.0.0.1:8787/v1` | the proxy endpoint |
| `AGENT_API_KEY` | `unused` | proxy injects the real GCP token |
| `AGENT_MODEL` | `gemini-2.5-flash` | proxy auto-prefixes `google/` |
| `AGENT_WORKDIR` | `.` | the only directory file tools may touch |
| `AGENT_ALLOW_BASH` | `0` | set `1` to enable `run_bash` |
| `AGENT_MAX_STEPS` | `25` | tool-loop cap per message |

Proxy env: `VERTEX_PROJECT` (required), `VERTEX_LOCATION` (default `us-central1`),
`PROXY_PORT` (default `8787`). Behind TLS inspection, set `REQUESTS_CA_BUNDLE` /
`SSL_CERT_FILE` to a bundle that includes your corporate root CA.

## Safety

- **Path scoping**: any path resolving outside `AGENT_WORKDIR` is refused.
- **`run_bash` is off by default** — it runs arbitrary commands in the workdir.
  Enable only against a trusted, version-controlled folder.
- Minimal by design: no diff preview, no undo, no write confirmation — it overwrites
  files the model targets. Use git in your workdir to review/revert.
- Never commit secrets: `.gitignore` excludes `*.pem`, `sa-key.json`, `.env`,
  `application_default_credentials.json`.

## Status

Core loop, file tools, and path scoping are covered by local tests. Gemini
tool-calling through the OpenAI-compat layer can be less reliable than Claude/GPT;
`gemini-2.5-pro` tends to be steadier for tool use than `flash`.

## License

MIT — see `LICENSE`.
