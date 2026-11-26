@echo off
setlocal
set "APP=%~1"
if "%APP%"=="" set "APP=C:\Program Files\Antigravity"
set "BIN=%APP%\resources\bin\language_server.exe"

net session >nul 2>&1
if errorlevel 1 (
  echo [x] Run this as Administrator.
  exit /b 1
)

if not exist "%BIN%" (
  echo [x] Not found: %BIN%
  exit /b 1
)

if exist "%BIN%.bak" (
  echo [i] Backup already exists: %BIN%.bak
) else (
  copy /Y "%BIN%" "%BIN%.bak" >nul
  echo [+] Created %BIN%.bak
)
endlocal
