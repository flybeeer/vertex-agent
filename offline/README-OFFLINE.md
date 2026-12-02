# Offline install for vertex-agent (Windows, Python 3.10, no network)

This folder installs all Python dependencies **without `pip install` hitting the
network** — every wheel is prebuilt here for **Windows x64 + CPython 3.10** and
lives in `wheelhouse\`.

## Contents
| Item | What |
|---|---|
| `wheelhouse\` | 29 `.whl` files — all deps + sub-deps |
| `requirements-all.txt` | the dependency list (agent + proxy) |
| `install_offline.ps1` / `install_offline.bat` | creates a venv and installs from `wheelhouse` (no net) — PowerShell / cmd.exe |
| `activate.ps1` / `activate.bat` | activates the venv + sets default env vars — PowerShell / cmd.exe |

## Prerequisite
- **Python 3.10.x (64-bit)** on the machine. The compiled wheels
  (`pydantic_core`, `jiter`, `cffi`, `cryptography`) are cp310/win_amd64 — they
  will **not** install on 3.11/3.12 or 32-bit. Check: `python --version`.
- Creating a venv and installing from local wheels need **no network**.
- **No Python installed?** See `PYTHON-SETUP.md` — download it on a networked
  machine and copy the installer across (same as the repo ZIP).

## Steps
Put this folder next to the repo code (or inside it).

### cmd.exe
```bat
REM 1. install (offline). Pass your existing Python 3.10 and (optionally) where to put the env.
install_offline.bat "D:\work\DWHSTDDEV\APPS\PYTHON\envs\py310df\python.exe"
REM put the env next to your other envs instead:
REM install_offline.bat "D:\...\envs\py310df\python.exe" "D:\...\envs\vertex-agent"

REM 2. activate it (prompt shows (vertex-agent))
call "D:\...\envs\vertex-agent\Scripts\activate"
REM (or if you used the default: call activate.bat )

REM 3. run - proxy first (needs gcloud ADC; see proxy\WINDOWS.md), then the agent
set "AGENT_WORKDIR=C:\path\to\project"
python vertex_agent.py
```

### PowerShell
```powershell
# 1. install (offline)
powershell -ExecutionPolicy Bypass -File .\install_offline.ps1
# if `python` isn't 3.10, point at the right one:
#   powershell -ExecutionPolicy Bypass -File .\install_offline.ps1 -Python "C:\Python310\python.exe"

# 2. activate (dot-source so it sticks)
. .\activate.ps1

# 3. run
$env:AGENT_WORKDIR = "C:\path\to\project"
python vertex_agent.py
```

## Notes
- `install_offline.ps1` runs `pip install --no-index --find-links wheelhouse -r requirements-all.txt`
  — `--no-index` means pip never contacts PyPI, so the network block doesn't matter.
- This covers BOTH the agent (`openai`) and the proxy (`fastapi`, `uvicorn`,
  `httpx`, `google-auth`) — one venv runs everything.
- The proxy still needs **Google Cloud CLI + ADC** for auth; that's separate from
  pip and must be set up per `proxy\WINDOWS.md`. gcloud is not a pip package.
- If you ever need to refresh/extend the wheelhouse on a networked machine:
  ```
  pip download -r requirements-all.txt --only-binary=:all: ^
    --platform win_amd64 --python-version 3.10 --implementation cp --abi cp310 ^
    -d wheelhouse
  ```

## "No module named venv"

Some Python builds (notably conda envs) ship without the `venv` module. Two fixes:

- **Have conda?** Clone your existing env offline — cleanest, touches nothing:
  ```bat
  conda create --clone py310df -n vertex-agent
  call D:\...\envs\vertex-agent\Scripts\activate
  pip install --no-index --find-links wheelhouse -r requirements-all.txt
  ```
- **No conda?** `install_offline.bat` auto-falls back to **virtualenv** (its
  wheels are bundled in `wheelhouse\`), so just re-run it — no extra steps.

## If `python --version` is NOT 3.10
Tell me your exact version and I'll rebuild the wheelhouse for it (the pure-Python
wheels are fine; only the 4 compiled ones are version-locked).
