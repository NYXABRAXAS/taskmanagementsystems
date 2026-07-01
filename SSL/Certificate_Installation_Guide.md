# SSL Certificate Installation Guide
## ProHorizon Scope Tracker

---

## Option A — Let's Encrypt (Free, Linux)

```bash
# Install Certbot
sudo apt install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d yourdomain.com -d www.yourdomain.com

# Auto-renewal (add to cron)
0 12 * * * /usr/bin/certbot renew --quiet
```

---

## Option B — Purchased SSL (Windows / Linux)

1. Generate CSR on your server:
   ```bash
   openssl req -new -newkey rsa:2048 -nodes -keyout yourdomain.key -out yourdomain.csr
   ```
2. Submit CSR to your SSL provider (Comodo, DigiCert, etc.)
3. Download `.crt` and intermediate bundle files

### Nginx installation:
```
ssl_certificate     /etc/ssl/yourdomain.com.crt;
ssl_certificate_key /etc/ssl/yourdomain.com.key;
```

### IIS installation:
1. Open IIS Manager → Server Certificates
2. Import → select your `.pfx` file
3. Go to Site Bindings → Add → HTTPS → select certificate

---

## Option C — Self-Signed (Internal / Dev Only)

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout selfsigned.key -out selfsigned.crt
```

---

## Verify SSL
```bash
openssl s_client -connect yourdomain.com:443 -servername yourdomain.com
```
