"""
Minimal local shim: OpenAI-compatible -> Vertex AI Gemini.

Injects a fresh GCP OAuth bearer token (from Application Default Credentials)
and forwards OpenAI-shaped requests to Vertex AI's OpenAI-compatible Chat
Completions endpoint. Supports SSE streaming (the path that fails in Hermes'
native gemini provider on this corp network).

Why this exists: the user's $20 GCP credits only cover "all of Google Cloud
Platform" (Vertex AI), NOT the AI Studio Gemini API that Hermes calls natively.
Routing through Vertex lets those credits pay for inference.

Env:
  VERTEX_PROJECT   (required)  GCP project id linked to the credited billing acct
  VERTEX_LOCATION  (optional)  default us-central1
  PROXY_PORT       (optional)  default 8787
  REQUESTS_CA_BUNDLE / SSL_CERT_FILE  -> corp CA bundle (TLS inspection); the
                   token refresh (google-auth/requests) and the forward call
                   (httpx) both honor it.

Run:
  VERTEX_PROJECT=my-proj VERTEX_LOCATION=us-central1 \
  REQUESTS_CA_BUNDLE=$HOME/.hermes/ca-bundle.pem \
  ~/.hermes/vertex-proxy/venv/bin/python ~/.hermes/vertex-proxy/vertex_proxy.py
"""
import os
import json

import httpx
import google.auth
from google.auth.transport.requests import Request as GAuthRequest
from fastapi import FastAPI, Request, Response
from fastapi.responses import StreamingResponse, JSONResponse
import uvicorn

PROJECT = os.environ.get("VERTEX_PROJECT")
LOCATION = os.environ.get("VERTEX_LOCATION", "us-central1")
PORT = int(os.environ.get("PROXY_PORT", "8787"))
CA = os.environ.get("REQUESTS_CA_BUNDLE") or os.environ.get("SSL_CERT_FILE")

if not PROJECT:
    raise SystemExit("VERTEX_PROJECT env var is required")

BASE = (
    f"https://{LOCATION}-aiplatform.googleapis.com/v1"
    f"/projects/{PROJECT}/locations/{LOCATION}/endpoints/openapi"
)

# ADC: picks up `gcloud auth application-default login` credentials, or a
# service-account key if GOOGLE_APPLICATION_CREDENTIALS points at one.
_creds, _ = google.auth.default(
    scopes=["https://www.googleapis.com/auth/cloud-platform"]
)
_gauth = GAuthRequest()  # uses requests under the hood -> honors REQUESTS_CA_BUNDLE


def bearer() -> str:
    if not _creds.valid:
        _creds.refresh(_gauth)
    return _creds.token


def normalize_model(body_bytes: bytes) -> bytes:
    """Vertex's OpenAI endpoint wants `google/<model>`. If Hermes sends a bare
    `gemini-2.5-flash`, add the prefix so the config can stay simple and a
    missing prefix doesn't 404."""
    try:
        obj = json.loads(body_bytes)
    except Exception:
        return body_bytes
    m = obj.get("model")
    if isinstance(m, str) and "/" not in m:
        obj["model"] = f"google/{m}"
        return json.dumps(obj).encode()
    return body_bytes


app = FastAPI()
_client = httpx.AsyncClient(timeout=None, verify=CA if CA else True)


@app.get("/healthz")
async def healthz():
    return {"ok": True, "project": PROJECT, "location": LOCATION, "ca": bool(CA)}


async def _forward(request: Request):
    raw = await request.body()
    body = normalize_model(raw)
    try:
        stream = json.loads(body).get("stream", False)
    except Exception:
        stream = False

    url = f"{BASE}/chat/completions"
    headers = {
        "Authorization": f"Bearer {bearer()}",
        "Content-Type": "application/json",
    }

    if stream:
        async def gen():
            async with _client.stream("POST", url, content=body, headers=headers) as r:
                if r.status_code >= 400:
                    yield await r.aread()
                    return
                async for chunk in r.aiter_raw():
                    yield chunk
        return StreamingResponse(gen(), media_type="text/event-stream")

    r = await _client.post(url, content=body, headers=headers)
    return Response(
        content=r.content,
        status_code=r.status_code,
        media_type=r.headers.get("content-type", "application/json"),
    )


# Serve both spellings so it works whether Hermes' base_url ends in /v1 or not.
@app.post("/v1/chat/completions")
async def chat_v1(request: Request):
    return await _forward(request)


@app.post("/chat/completions")
async def chat_bare(request: Request):
    return await _forward(request)


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=PORT)
