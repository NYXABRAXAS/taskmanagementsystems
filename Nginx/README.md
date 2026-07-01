# Nginx Configuration

## Files
- `nginx.conf` — replace /etc/nginx/nginx.conf
- `reverse-proxy.conf` — place in /etc/nginx/conf.d/prohorizon.conf

## Steps
1. Install Nginx: `sudo apt install nginx`
2. Copy files to their locations above
3. Replace `yourdomain.com` with your actual domain
4. Update SSL certificate paths
5. Update root path to your Frontend folder
6. Test: `sudo nginx -t`
7. Reload: `sudo systemctl reload nginx`
