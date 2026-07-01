# Required Environment Variables

## Critical (must change before deploying)
| Variable | Description | Example |
|----------|-------------|---------|
| DB_PASSWORD | PostgreSQL password | S3cur3P@ssw0rd |
| JWT_SECRET | 64-byte hex secret | Generate with: `node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"` |
| JWT_REFRESH_SECRET | Separate 64-byte hex secret | Same command as above |
| SMTP_PASS | Email server password | your_email_app_password |

## Generate secrets
```bash
node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
```
Run twice — use one output for JWT_SECRET and another for JWT_REFRESH_SECRET.

## Optional
| Variable | Default | Notes |
|----------|---------|-------|
| APP_URL | https://yourdomain.com | Your public domain |
| FRONTEND_URL | https://yourdomain.com | Same as APP_URL usually |
| SMTP_HOST | smtp.gmail.com | Your mail server |
| SWAGGER_ENABLED | false | Keep false in production |
| LOG_LEVEL | warn | warn recommended for prod |
