@echo off
TITLE ProHorizon - Restart
echo [ProHorizon] Reloading API (zero-downtime)...
cd /d "%~dp0..\Backend"
pm2 reload prohorizon-api
echo [OK] Server reloaded.
pause
