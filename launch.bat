@echo off
title SecureVault Launcher
cd /d "%~dp0"

:: Add portable Node.js to PATH
set "NODE_DIR=%~dp0node-v20.11.1-win-x64"
if exist "%NODE_DIR%\node.exe" (
    set "PATH=%NODE_DIR%;%PATH%"
    echo [OK] Portable Node.js found.
) else (
    echo [INFO] Using system Node.js.
)

echo ========================================================
echo   SECUREVAULT LAUNCHER - STARTING ALL SERVICES
echo ========================================================

:: Kill anything on our ports
echo [1/4] Clearing ports 3000, 5000, 5001...
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":3000 " 2^>nul') do taskkill /F /PID %%a >nul 2>&1
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":5000 " 2^>nul') do taskkill /F /PID %%a >nul 2>&1
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":5001 " 2^>nul') do taskkill /F /PID %%a >nul 2>&1
timeout /t 1 /nobreak >nul

:: Launch Backend
echo [2/4] Starting Backend on port 5000...
start "SecureVault Backend" cmd /k "cd /d "%~dp0backend" && node server.js"

:: Launch AI Engine
echo [3/4] Starting AI Engine on port 5001...
start "SecureVault AI Engine" cmd /k "cd /d "%~dp0ai_engine" && python app.py"

:: Wait a moment then launch Frontend
echo [4/4] Starting Frontend on port 3000...
timeout /t 3 /nobreak >nul
start "SecureVault Frontend" cmd /k "cd /d "%~dp0frontend" && npm run dev"

echo.
echo ========================================================
echo   ALL SERVICES ARE STARTING...
echo   Opening browser in 12 seconds...
echo ========================================================
echo.
echo   Frontend  : http://127.0.0.1:3000
echo   Backend   : http://127.0.0.1:5000
echo   AI Engine : http://127.0.0.1:5001
echo.

timeout /t 12 /nobreak
start "" "http://127.0.0.1:3000"
