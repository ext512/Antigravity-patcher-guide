@echo off
setlocal
set "TOOL=%~1"
if "%TOOL%"=="" set "TOOL=%~dp0..\ag_unlocker.exe"

net session >nul 2>&1
if errorlevel 1 (
  echo [x] Run as Administrator.
  exit /b 1
)

if not exist "%TOOL%" (
  echo [x] ag_unlocker.exe not found: %TOOL%
  echo     Download it from upstream Releases or pass full path as %%1.
  exit /b 1
)

"%TOOL%" --help 2>nul || "%TOOL%" --cli
endlocal
