@echo off
title Puzish Hub - TG Screen + Mini App Helper
cd /d "%~dp0"
if not exist "%~dp0cloudflared.exe" (
    echo [helper] cloudflared.exe not found, downloading portable binary...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-WebRequest -Uri 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe' -OutFile '%~dp0cloudflared.exe'"
)
python "%~dp0tg_screen_helper.py"
if errorlevel 1 (
    echo.
    echo [helper] Failed to start. Make sure Python 3 + Pillow are installed.
    pause
)
