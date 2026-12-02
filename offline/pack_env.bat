@echo off
setlocal
REM pack_env.bat - package a READY env into a relocatable tarball you can ship
REM to another Windows machine (unpack + run, no rebuild). Offline.
REM
REM Usage:
REM   pack_env.bat "<path to the vertex-agent env>"  ["<output .tar.gz>"]
REM
REM Example:
REM   pack_env.bat "D:\work\DWHSTDDEV\APPS\PYTHON\envs\vertex-agent"
REM   -> creates vertex-agent-env-win64.tar.gz in this folder

set "HERE=%~dp0"
set "WHEELHOUSE=%HERE%wheelhouse"
set "ENVDIR=%~1"
set "OUT=%~2"
if "%ENVDIR%"=="" ( echo ERROR: pass the env path & exit /b 1 )
if "%OUT%"=="" set "OUT=%HERE%vertex-agent-env-win64.tar.gz"

set "PY=%ENVDIR%\Scripts\python.exe"
if not exist "%PY%" ( echo ERROR: %PY% not found & exit /b 1 )

REM detect conda env (has conda-meta) vs plain venv/virtualenv
if exist "%ENVDIR%\conda-meta" (
    echo ==> conda env detected - using conda-pack
    "%PY%" -m pip install --no-index --find-links "%WHEELHOUSE%" conda-pack
    if errorlevel 1 ( echo ERROR: conda-pack install failed & exit /b 1 )
    "%PY%" -m conda_pack -p "%ENVDIR%" -o "%OUT%" --format tar.gz
) else (
    echo ==> venv/virtualenv detected - using venv-pack
    "%PY%" -m pip install --no-index --find-links "%WHEELHOUSE%" venv-pack
    if errorlevel 1 ( echo ERROR: venv-pack install failed & exit /b 1 )
    "%PY%" -m venv_pack -p "%ENVDIR%" -o "%OUT%" --format tar.gz
)
if errorlevel 1 ( echo ERROR: packing failed & exit /b 1 )

echo.
echo ==> packed: %OUT%
echo     ship this file; on the target machine (Windows x64):
echo       mkdir vertex-agent-env ^&^& tar -xzf %~nx2 -C vertex-agent-env
echo       call vertex-agent-env\Scripts\activate
echo       (conda env: run  vertex-agent-env\Scripts\conda-unpack.exe  once after extract)
endlocal
