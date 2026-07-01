@echo off
TITLE ProHorizon - Database Restore
SET PGPASSWORD=CHANGE_THIS_STRONG_PASSWORD
IF "%1"=="" (
    echo Usage: restore_database.bat path\to\backup.sql
    pause & exit /b 1
)
echo [WARNING] This will OVERWRITE the current database!
SET /P CONFIRM=Type YES to continue: 
IF NOT "%CONFIRM%"=="YES" (echo Aborted & pause & exit /b 0)
echo [ProHorizon] Restoring from: %1
psql -h localhost -p 5432 -U prohorizon_user -d prohorizon_db -f "%1"
IF ERRORLEVEL 1 (echo [ERROR] Restore failed & pause & exit /b 1)
echo [OK] Database restored successfully.
pause
