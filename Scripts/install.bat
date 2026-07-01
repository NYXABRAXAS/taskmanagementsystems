@echo off
TITLE ProHorizon - Installation
echo ============================================================
echo  ProHorizon Scope Tracker - Production Installation
echo  ProHorizon DigiTech Private Limited
echo ============================================================
echo.

:: Check Node.js
node --version >nul 2>&1
IF ERRORLEVEL 1 (
    echo [ERROR] Node.js is not installed. Install Node.js 18+ from https://nodejs.org
    pause & exit /b 1
)
echo [OK] Node.js found: && node --version

:: Check npm
npm --version >nul 2>&1
IF ERRORLEVEL 1 (echo [ERROR] npm not found & pause & exit /b 1)
echo [OK] npm found: && npm --version

:: Check PM2
pm2 --version >nul 2>&1
IF ERRORLEVEL 1 (
    echo [INSTALLING] PM2 process manager...
    npm install -g pm2
)
echo [OK] PM2 ready

:: Install backend dependencies
echo.
echo [STEP] Installing backend dependencies...
cd /d "%~dp0..\Backend"
npm install --omit=dev
IF ERRORLEVEL 1 (echo [ERROR] npm install failed & pause & exit /b 1)
echo [OK] Dependencies installed

:: Copy env
IF NOT EXIST ".env" (
    copy ".env.production" ".env"
    echo [ACTION REQUIRED] Edit Backend\.env with your database credentials!
)

:: Create required folders
IF NOT EXIST "uploads" mkdir uploads
IF NOT EXIST "logs"    mkdir logs

echo.
echo ============================================================
echo  Installation complete!
echo  NEXT: Edit Backend\.env then run start.bat
echo ============================================================
pause
