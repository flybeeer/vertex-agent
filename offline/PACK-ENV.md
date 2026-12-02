# Shipping a ready-to-use env (no rebuild on the target)

**Do NOT commit the raw env folder to git.** A venv/virtualenv/conda env hardcodes
absolute paths (base interpreter, `Scripts\*.exe` launchers, activate scripts), so a
copied folder breaks on any machine where the path differs — and it bloats the repo
by 100-300 MB. The portable, correct artifact is either:

1. **The wheelhouse** (already in this repo) + `install_offline.bat` — rebuild the env
   on each machine in ~30s, fully offline. **Recommended.**
2. **A packed tarball** made with `venv-pack`/`conda-pack` — a relocatable archive you
   unpack and run without rebuilding. Use this only if the target truly can't rebuild.

## Make a packed tarball

```bat
pack_env.bat "D:\work\DWHSTDDEV\APPS\PYTHON\envs\vertex-agent"
REM -> vertex-agent-env-win64.tar.gz  (auto-detects venv vs conda)
```

## Use it on another Windows x64 machine

```bat
mkdir vertex-agent-env
tar -xzf vertex-agent-env-win64.tar.gz -C vertex-agent-env
call vertex-agent-env\Scripts\activate
REM conda env only: run once after extracting to fix paths:
REM   vertex-agent-env\Scripts\conda-unpack.exe
python -c "import openai, fastapi, uvicorn, httpx, google.auth; print('all libs OK')"
```

## Where to store the tarball — NOT in git history

The tarball is a large binary; put it on a **GitHub Release** (asset), not committed:

```bash
# on a machine with gh + the tarball:
gh release create v0.1.0 vertex-agent-env-win64.tar.gz \
  -R flybeeer/vertex-agent \
  --title "v0.1.0" \
  --notes "Prebuilt Windows x64 / Python 3.10 env for vertex-agent"
# later updates:
gh release upload v0.1.0 vertex-agent-env-win64.tar.gz -R flybeeer/vertex-agent --clobber
```

Download later (no clone needed):
`https://github.com/flybeeer/vertex-agent/releases/download/v0.1.0/vertex-agent-env-win64.tar.gz`

## Caveats
- The tarball is **Windows x64 + Python 3.10 specific** — same constraint as the wheels.
- It's a snapshot; if you change dependencies, repack.
- `venv-pack` requires the source env to be a venv/virtualenv; `conda-pack` requires a
  conda env. `pack_env.bat` picks the right one by checking for `conda-meta\`.
