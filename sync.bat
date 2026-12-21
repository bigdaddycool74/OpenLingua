@echo off
setlocal

:: Configuration
set "LOCAL_HTML=%~dp0index.html"
:: Syncs index.html and all data\es-ES\*.js files (core, ci, blocks, bank, words)
set "LOCAL_DATA=%~dp0data\es-ES"
set "VPS_USER=ubuntu"
set "VPS_HOST=bigdaddycool74.duckdns.org"
set "REMOTE_HTML=/var/www/openlingua/index.html"
set "REMOTE_DATA=/var/www/openlingua/data/es-ES"

echo.
echo === Syncing OpenLingua to %VPS_HOST% ===
echo.

if not exist "%LOCAL_HTML%" (
    if exist "%~dp0openlingua.html" (
        set "LOCAL_HTML=%~dp0openlingua.html"
    ) else (
        echo [ERROR] Could not find index.html or openlingua.html in:
        echo         %~dp0
        echo.
        pause
        exit /b 1
    )
)

scp "%LOCAL_HTML%" %VPS_USER%@%VPS_HOST%:%REMOTE_HTML%
if %ERRORLEVEL% NEQ 0 goto :fail

if exist "%LOCAL_DATA%\*.js" (
    ssh %VPS_USER%@%VPS_HOST% "mkdir -p %REMOTE_DATA%"
    if %ERRORLEVEL% NEQ 0 goto :fail

    scp "%LOCAL_DATA%\*.js" %VPS_USER%@%VPS_HOST%:%REMOTE_DATA%/
    if %ERRORLEVEL% NEQ 0 goto :fail
)

echo.
echo [SUCCESS] Synced to %VPS_HOST%
echo Hard-refresh https://lingua.bigdaddycool74.duckdns.org (Ctrl+Shift+R) to see changes.
echo.
pause
exit /b 0

:fail
echo.
echo [ERROR] Sync failed. Check your SSH key/connection or remote folder permissions.
echo.
pause
exit /b 1