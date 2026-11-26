@echo off
rem Proxy-mode wrapper for Windows. Override AG_APP with full path to Antigravity.exe.
set "AG_LS_PROXY=http://127.0.0.1:53129"
if "%AG_APP%"=="" set "AG_APP=%LOCALAPPDATA%\Programs\Antigravity\Antigravity.exe"
if not exist "%AG_APP%" (
  echo [x] Antigravity.exe not found: %AG_APP%
  echo     Set AG_APP="full\path\Antigravity.exe"
  exit /b 1
)
start "" "%AG_APP%" %*
