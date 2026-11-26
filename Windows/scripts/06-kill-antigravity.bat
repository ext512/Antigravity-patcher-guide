@echo off
rem Hard-close all Antigravity components before re-patching or relaunching.
taskkill /IM language_server.exe /F 2>nul
taskkill /IM agy.exe /F 2>nul
taskkill /IM Antigravity.exe /F 2>nul
echo [+] Kill requests sent.
