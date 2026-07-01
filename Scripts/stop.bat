@echo off
TITLE ProHorizon - Stop
echo [ProHorizon] Stopping API server...
pm2 stop prohorizon-api
echo [OK] Server stopped.
pause
