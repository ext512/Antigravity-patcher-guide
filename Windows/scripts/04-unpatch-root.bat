@echo off
setlocal
set "APP=%~1"
set "TOOL=%~2"
if "%APP%"=="" set "APP=C:\Program Files\Antigravity"
if "%TOOL%"=="" set "TOOL=%~dp0..\ag_unlocker.exe"

net session >nul 2>&1
if errorlevel 1 (
  echo [x] Run as Administrator.
  exit /b 1
)

if not exist "%TOOL%" (
  echo [x] Not found: %TOOL%
  exit /b 1
)

"%TOOL%" --unpatch-root "%APP%"
endlocal
