# Database Setup

## Files
| File | Purpose |
|------|---------|
| `Database_Creation_Script.sql` | Creates DB user + database |
| `migration.sql` | Creates all tables, indexes, enums |
| `seed.js` | Inserts initial roles, permissions, departments, and demo users |

## Step-by-Step

### 1. Create database (as postgres superuser)
```bash
psql -U postgres -f Database_Creation_Script.sql
```

### 2. Run migrations
```bash
psql -U prohorizon_user -d prohorizon_db -f migration.sql
```

### 3. Seed initial data
```bash
cd Backend
cp .env.production .env   # configure DB credentials first
node database/seeders/seed.js
```

## Default Admin Credentials (after seed)
| Email | Password | Role |
|-------|----------|------|
| admin@prohorizon.com | Admin@123 | Super Admin |
| pm@prohorizon.com | Admin@123 | Project Manager |

**Change all passwords immediately after first login.**

## Backup
```bash
pg_dump -U prohorizon_user -d prohorizon_db > backup_$(date +%Y%m%d_%H%M%S).sql
```

## Restore
```bash
psql -U prohorizon_user -d prohorizon_db < backup_YYYYMMDD_HHMMSS.sql
```
