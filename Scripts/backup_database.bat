@echo off
TITLE ProHorizon - Database Backup
SET PGPASSWORD=CHANGE_THIS_STRONG_PASSWORD
SET BACKUP_DIR=%~dp0..\Database\Backups
SET TIMESTAMP=%DATE:~-4,4%%DATE:~-7,2%%DATE:~0,2%_%TIME:~0,2%%TIME:~3,2%%TIME:~6,2%
SET TIMESTAMP=%TIMESTAMP: =0%
SET FILENAME=prohorizon_backup_%TIMESTAMP%.sql

IF NOT EXIST "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"
echo [ProHorizon] Creating database backup: %FILENAME%
pg_dump -h localhost -p 5432 -U prohorizon_user -d prohorizon_db -F p -f "%BACKUP_DIR%\%FILENAME%"
IF ERRORLEVEL 1 (echo [ERROR] Backup failed & pause & exit /b 1)
echo [OK] Backup saved to: %BACKUP_DIR%\%FILENAME%
pause
