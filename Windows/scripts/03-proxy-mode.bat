@echo off
setlocal
set "AG_LS_PROXY=http://127.0.0.1:53129"
setx AG_LS_PROXY "%AG_LS_PROXY%" >nul

rem Point your desktop shortcut Exec/target to this wrapper:
rem   %~dp0..\assets\antigravity-proxy.bat
rem Set AG_APP if Antigravity is installed elsewhere.

echo [+] AG_LS_PROXY=%AG_LS_PROXY% persisted for the user.
echo [i] Wrapper: %~dp0..\assets\antigravity-proxy.bat
endlocal
