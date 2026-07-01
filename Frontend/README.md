# ProHorizon Frontend — Production Deployment

## Technology
Single-page HTML application — Bootstrap 5.3 · Chart.js · DataTables · Font Awesome

## Deployment

### Option A — Nginx (Linux)
```bash
sudo cp index.html /var/www/prohorizon/
sudo chown -R nginx:nginx /var/www/prohorizon/
```
Point the Nginx `root` directive to `/var/www/prohorizon/`.

### Option B — IIS (Windows Server)
1. Create IIS site pointing to this folder.
2. Copy `../IIS/web.config` into this folder.
3. Ensure ARR and URL Rewrite modules are installed.

### Option C — Simple (same machine as backend)
Open `index.html` directly in the browser or serve with any static server.

## API URL Configuration
The frontend connects to the backend at `http://localhost:5000`.
If backend is on a different host, find and replace in `index.html`:

```
const API_BASE = 'http://localhost:5000/api/v1';
```
Change to:
```
const API_BASE = 'https://yourdomain.com/api/v1';
```
