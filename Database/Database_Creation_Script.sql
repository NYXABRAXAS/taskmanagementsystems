-- ============================================================
--  ProHorizon Scope Tracker — Database Creation Script
--  Run as: psql -U postgres -f Database_Creation_Script.sql
-- ============================================================

-- Create database and user
CREATE USER prohorizon_user WITH PASSWORD 'CHANGE_THIS_STRONG_PASSWORD';
CREATE DATABASE prohorizon_db
    OWNER prohorizon_user
    ENCODING 'UTF8'
    LC_COLLATE 'en_US.UTF-8'
    LC_CTYPE   'en_US.UTF-8'
    TEMPLATE template0;

GRANT ALL PRIVILEGES ON DATABASE prohorizon_db TO prohorizon_user;

-- Connect to the new database and run migration
\c prohorizon_db

-- Grant schema permissions
GRANT ALL ON SCHEMA public TO prohorizon_user;

-- Now run:  \i migration.sql
-- Then run: node database/seed.js  (from Backend folder)
