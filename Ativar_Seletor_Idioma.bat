@echo off
chcp 65001 >nul
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0aplicar_patch_opcoes.ps1" -GameRoot "%~dp0."
pause
