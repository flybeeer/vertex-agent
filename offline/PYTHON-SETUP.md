# Installing Python 3.10 on the offline machine

The offline machine has **no Python** and **no network**. You can't install it
from there. Plan: **download on a networked machine, copy the file across** (same
as you did with the repo ZIP), then install offline.

> Must be **Python 3.10 (64-bit)** — the wheels in `wheelhouse\` are cp310/win_amd64
> and won't install on 3.11/3.12.

---

## Option A — Official installer (recommended, simplest)

**On a machine WITH internet:**

1. Download:
   `https://www.python.org/ftp/python/3.10.11/python-3.10.11-amd64.exe`
2. (optional) verify integrity — compare the hash against the one on
   https://www.python.org/downloads/release/python-31011/ :
   ```powershell
   Get-FileHash .\python-3.10.11-amd64.exe -Algorithm SHA256
   ```
3. Copy `python-3.10.11-amd64.exe` to the offline machine (USB / shared drive).

**On the offline machine** — either double-click and **tick "Add python.exe to
PATH"** on the first screen, or run a silent per-user install (no admin needed):

```bat
python-3.10.11-amd64.exe /quiet InstallAllUsers=0 PrependPath=1 Include_pip=1
```

Open a **new** terminal, confirm:
```bat
python --version   &  REM -> Python 3.10.11
```
Then run the offline installer in this folder:
```bat
install_offline.bat
call activate.bat
```

---

## Option B — Portable build (no admin, nothing to "install")

Good if you can't run installers or lack admin rights.

**On a machine WITH internet:**
1. Open https://github.com/astral-sh/python-build-standalone/releases/latest
2. Download the asset named like:
   `cpython-3.10.*-x86_64-pc-windows-msvc-install_only.tar.gz`
   (the `install_only` + `x86_64-pc-windows-msvc` one — it includes pip).
3. Copy it to the offline machine.

**On the offline machine:**
```powershell
# extract (tar ships with Windows 10/11)
tar -xzf cpython-3.10.*-x86_64-pc-windows-msvc-install_only.tar.gz
# -> creates a "python\" folder; the interpreter is python\python.exe
```
Point the offline installer at it (no PATH change needed):
```bat
install_offline.bat "C:\path\to\python\python.exe"
call activate.bat
```

---

## Which to pick
- **Option A** if you can run an installer — cleanest, puts `python` on PATH.
- **Option B** if the machine blocks installers / you have no admin — just extract and go.

Either way, after Python is present, `install_offline.bat` installs all libs from
the local wheelhouse with **no network**.
