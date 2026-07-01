# IIS Configuration (Windows Server)

## Prerequisites
1. IIS with ARR (Application Request Routing) module
2. IIS URL Rewrite module
3. Node.js 18+ installed
4. PM2 running the backend on port 5000

## Setup Steps
1. Create IIS site pointing to the Frontend/ folder
2. Copy web.config to the Frontend/ folder root
3. Enable proxy in ARR: IIS Manager → Server → Application Request Routing → Enable Proxy
4. Bind your domain and SSL certificate in IIS Site Bindings
5. Start the backend: Scripts\start.bat

## Port Configuration
- IIS listens on port 80/443
- Node.js runs on port 5000 (internal only)
- ARR proxies /api/* and /socket.io/* to port 5000
