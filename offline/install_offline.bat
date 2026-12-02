@echo off
setlocal
REM install_offline.bat - build a Python env for vertex-agent with NO network (cmd.exe).
REM Installs every dependency from the local wheelhouse (Windows + Python 3.10).
REM
REM Usage (from the offline\ folder):
REM   install_offline.bat
REM   install_offline.bat "<python.exe>"                 use a specific python 3.10
REM   install_offline.bat "<python.exe>" "<env_dir>"     create the env at a chosen path
REM
REM Examples:
REM   install_offline.bat "D:\work\DWHSTDDEV\APPS\PYTHON\envs\py310df\python.exe"
REM   install_offline.bat "D:\work\DWHSTDDEV\APPS\PYTHON\envs\py310df\python.exe" "D:\work\DWHSTDDEV\APPS\PYTHON\envs\vertex-agent"

set "HERE=%~dp0"
set "WHEELHOUSE=%HERE%wheelhouse"
set "REQS=%HERE%requirements-all.txt"

REM arg1 = python (default "python")
set "PYTHON=%~1"
if "%PYTHON%"=="" set "PYTHON=python"

REM arg2 = env dir (default .\venv next to this script)
set "VENVDIR=%~2"
if "%VENVDIR%"=="" set "VENVDIR=%HERE%venv"

echo ==> vertex-agent offline install
echo     python : %PYTHON%
echo     env    : %VENVDIR%

if not exist "%WHEELHOUSE%" (
    echo ERROR: wheelhouse folder not found next to this script.
    exit /b 1
)

%PYTHON% --version
if errorlevel 1 (
    echo ERROR: "%PYTHON%" not found. Pass the full path to a Python 3.10 python.exe.
    exit /b 1
)

REM warn if not 3.10 (compiled wheels are cp310)
for /f %%v in ('%PYTHON% -c "import sys;print(\"%%d.%%d\"%%sys.version_info[:2])"') do set "PYVER=%%v"
if not "%PYVER%"=="3.10" (
    echo WARNING: wheels are built for Python 3.10 but found %PYVER%.
    echo          pydantic-core/jiter/cffi/cryptography will NOT install on a different minor version.
)

echo ==> creating env at %VENVDIR%
%PYTHON% -m venv --prompt vertex-agent "%VENVDIR%"
if errorlevel 1 (
    echo     venv module unavailable - falling back to virtualenv ^(offline^)...
    %PYTHON% -m pip install --no-index --find-links "%WHEELHOUSE%" virtualenv
    if errorlevel 1 ( echo ERROR: could not install virtualenv from wheelhouse & exit /b 1 )
    %PYTHON% -m virtualenv --prompt vertex-agent "%VENVDIR%"
    if errorlevel 1 ( echo ERROR: virtualenv creation failed & exit /b 1 )
)

echo ==> installing from local wheelhouse (no network)
"%VENVDIR%\Scripts\python.exe" -m pip install --no-index --find-links "%WHEELHOUSE%" -r "%REQS%"
if errorlevel 1 ( echo ERROR: pip install failed & exit /b 1 )

echo.
echo ==> done. activate it anytime with:
echo     call "%VENVDIR%\Scripts\activate"
endlocal
