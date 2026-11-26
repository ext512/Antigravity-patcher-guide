@echo off
setlocal
set "APP=%~1"
if "%APP%"=="" set "APP=C:\Program Files\Antigravity"
set "BIN=%APP%\resources\bin\language_server.exe"

if not exist "%BIN%" (
  echo [x] Not found: %BIN%
  exit /b 1
)

powershell -NoProfile -Command "
$bin = '%BIN%';
$bytes = [IO.File]::ReadAllBytes($bin);
$text = [Text.Encoding]::ASCII.GetString($bytes);
function C($s) { ($text.Split($s).Count - 1) };
Write-Host ('sha256    ' + (Get-FileHash $bin -Algorithm SHA256).Hash.ToLower());
Write-Host ('ineligible=' + C 'ineligible');
Write-Host ('inexigible=' + C 'inexigible');
Write-Host ('https_proxy=' + C 'https_proxy');
Write-Host ('AG_LS_PROXY=' + C 'AG_LS_PROXY');
"
endlocal
