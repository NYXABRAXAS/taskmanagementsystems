# Docker Deployment

## Quick Start (Linux/Mac)
```bash
cd Production_Deployment/Docker
cp ../Environment/.env.production ../.env
# Edit ../.env with real DB_PASSWORD, JWT_SECRET, SMTP credentials
docker-compose --env-file ../.env up -d
```

## Check Status
```bash
docker-compose ps
docker-compose logs -f prohorizon-api
```

## Stop
```bash
docker-compose down
```

## Database Backup (Docker)
```bash
docker exec prohorizon-db pg_dump -U prohorizon_user prohorizon_db > backup_$(date +%Y%m%d).sql
```

## Restore
```bash
docker exec -i prohorizon-db psql -U prohorizon_user prohorizon_db < backup_20260101.sql
```

## Update Application
```bash
docker-compose build prohorizon-api
docker-compose up -d prohorizon-api   # zero-downtime rolling restart
```
