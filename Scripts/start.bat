@echo off
TITLE ProHorizon - Start
echo [ProHorizon] Starting API server with PM2...
cd /d "%~dp0..\Backend"
pm2 start ecosystem.config.js --env production
pm2 save
echo [OK] Server started. Run: pm2 status
pause
