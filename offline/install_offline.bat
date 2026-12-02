@echo off
setlocal
REM install_offline.bat - build a venv for vertex-agent with NO network (cmd.exe).
REM Installs every dependency from the local wheelhouse (Windows + Python 3.10).
REM
REM Usage (from the offline\ folder):
REM     install_offline.bat
REM     install_offline.bat "C:\Python310\python.exe"      (point at a specific python)
REM     install_offline.bat "py -3.10"                     (use the py launcher)

set "HERE=%~dp0"
set "WHEELHOUSE=%HERE%wheelhouse"
set "REQS=%HERE%requirements-all.txt"

REM python command: arg 1, else "python"
set "PYTHON=%~1"
if "%PYTHON%"=="" set "PYTHON=python"

echo ==> vertex-agent offline install

if not exist "%WHEELHOUSE%" (
    echo ERROR: wheelhouse folder not found next to this script.
    exit /b 1
)

%PYTHON% --version
if errorlevel 1 (
    echo ERROR: "%PYTHON%" not found. Try:  install_offline.bat "py -3.10"
    echo        or pass the full path, e.g. install_offline.bat "C:\Python310\python.exe"
    exit /b 1
)

REM warn if not 3.10 (compiled wheels are cp310)
for /f %%v in ('%PYTHON% -c "import sys;print(\"%%d.%%d\"%%sys.version_info[:2])"') do set "PYVER=%%v"
if not "%PYVER%"=="3.10" (
    echo WARNING: wheels are built for Python 3.10 but found %PYVER%.
    echo          pydantic-core/jiter/cffi/cryptography will NOT install on a different minor version.
)

echo ==> creating venv at %HERE%venv
%PYTHON% -m venv "%HERE%venv"
if errorlevel 1 ( echo ERROR: venv creation failed & exit /b 1 )

echo ==> installing from local wheelhouse (no network)
"%HERE%venv\Scripts\python.exe" -m pip install --no-index --find-links "%WHEELHOUSE%" -r "%REQS%"
if errorlevel 1 ( echo ERROR: pip install failed & exit /b 1 )

echo.
echo ==> done. activate with:
echo     call activate.bat
endlocal
