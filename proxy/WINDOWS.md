# Running the proxy + test on Windows (desktop-k3048c4)

No bash/launchd here — use these instead of `setup.sh`/`run.sh`.
Commands shown for **PowerShell**. Run them from the `vertex-proxy` folder.

> **Is this machine behind corporate TLS inspection?** The Mac was (SCB TechX).
> This desktop may not be. You'll find out in step 4: if the real Vertex call
> gives `CERTIFICATE_VERIFY_FAILED`, you're behind inspection here too — see
> "If TLS inspection" at the bottom. If not, **skip all the CA steps** — plain
> certifi just works.

## 1. Create venv + install deps
```powershell
python -m venv venv
.\venv\Scripts\python -m pip install --upgrade pip
.\venv\Scripts\pip install -r requirements.txt
```

## 2. gcloud + ADC  (install Google Cloud CLI first if missing)
```powershell
gcloud projects create hermes-vertex-01 --name="hermes-vertex"   # or reuse one
gcloud billing projects link hermes-vertex-01 --billing-account=0184D2-130C23-204CD8
gcloud services enable aiplatform.googleapis.com --project=hermes-vertex-01
gcloud auth application-default login
gcloud auth application-default set-quota-project hermes-vertex-01
```

## 3. Start the proxy (one terminal)
```powershell
$env:VERTEX_PROJECT  = "hermes-vertex-01"
$env:VERTEX_LOCATION = "us-central1"      # or asia-southeast1 (verify model there)
$env:PROXY_PORT      = "8787"
.\venv\Scripts\python vertex_proxy.py
```
Leave it running. (cmd.exe form: `set VERTEX_PROJECT=hermes-vertex-01` etc.)

## 4. Test with Python (another terminal) — this replaces Hermes
```powershell
cd <this folder>
.\venv\Scripts\python test_client.py
# or:
.\venv\Scripts\python test_client.py --model gemini-2.5-pro --prompt "say hello in Thai"
```
Expect: healthz 200 → non-streaming `proxy-ok` → streaming prints `proxy-ok`.

That confirms **proxy → Vertex** works. Only then wire Hermes (config snippet).

---

## If TLS inspection IS active on this machine
Same fix as the Mac, Windows paths:

1. Export the corp root CA to a file, e.g. `C:\hermes\corp-ca.pem` (from
   Windows cert store via `certmgr.msc` → Trusted Root → export Base-64, or ask IT).
2. Build a combined bundle:
   ```powershell
   $certifi = .\venv\Scripts\python -c "import certifi;print(certifi.where())"
   Copy-Item $certifi C:\hermes\ca-bundle.pem
   Get-Content C:\hermes\corp-ca.pem | Add-Content C:\hermes\ca-bundle.pem
   ```
3. Point gcloud + the proxy at it:
   ```powershell
   gcloud config set core/custom_ca_certs_file C:\hermes\ca-bundle.pem
   $env:REQUESTS_CA_BUNDLE = "C:\hermes\ca-bundle.pem"
   $env:SSL_CERT_FILE      = "C:\hermes\ca-bundle.pem"
   ```
   (set these in the same terminal before `python vertex_proxy.py`)
4. Also patch the venv certifi so it survives without the env var:
   ```powershell
   Get-Content C:\hermes\corp-ca.pem | Add-Content $certifi
   ```

The proxy reads `REQUESTS_CA_BUNDLE`/`SSL_CERT_FILE` and uses it for both the
token refresh and the Vertex call — no code change needed.
