# Sample Azure Container Apps Deployment with Traefik

This example demonstrates how to deploy a simple frontend and backend (Django) app using Docker, Traefik, and Azure Container Apps.

## Structure
- `frontend`: Static HTML app with Nginx
- `backend`: Lightweight Django API
- `traefik`: Traefik reverse proxy
- `docker-compose.yaml`: Local orchestration

## Quick Start
1. Build and run locally:
   ```bash
   docker-compose up --build
   ```
2. Access:
   - Frontend: http://localhost:8081
   - Backend API: http://localhost:8082/api/hello
   - Traefik Dashboard: http://localhost:8080

## Azure Container Apps
- Build and push each image to Azure Container Registry
- Deploy containers to Azure Container Apps
- Configure Traefik as ingress for frontend/backend

### Prerequisites
1. Azure CLI `az` logged into the correct subscription.
2. Resource group, Log Analytics workspace, and Container Apps environment (CAE) created:
   ```bash
   az group create -n rg-traefik-demo -l westus3
   az monitor log-analytics workspace create -g rg-traefik-demo -n law-traefik-demo
   az containerapp env create \
     -g rg-traefik-demo \
     -n cae-traefik-demo \
     --location westus3 \
     --logs-workspace-id $(az monitor log-analytics workspace show -g rg-traefik-demo -n law-traefik-demo --query customerId -o tsv) \
     --logs-workspace-key $(az monitor log-analytics workspace get-shared-keys -g rg-traefik-demo -n law-traefik-demo --query primarySharedKey -o tsv)
   ```
3. Azure Container Registry (ACR) with admin access disabled and `az acr login` performed. Replace `traefikdemoacr` with your registry name.

### Build & Push Images
```bash
REGISTRY=traefikdemoacr.azurecr.io
for svc in frontend backend traefik; do
  docker build -t $REGISTRY/$svc:latest $svc
  docker push $REGISTRY/$svc:latest
done
```

### Scenario A – Frontend & Backend Internal, Traefik Public
Goal: keep both app containers private inside the Container Apps environment; expose only Traefik, which proxies to the internal apps.

1. **Deploy frontend and backend as internal apps** (no external ingress):
   ```bash
   az containerapp create \
     -g rg-traefik-demo -n frontend-app -e cae-traefik-demo \
     --image $REGISTRY/frontend:latest \
     --ingress internal --target-port 80

   az containerapp create \
     -g rg-traefik-demo -n backend-app -e cae-traefik-demo \
     --image $REGISTRY/backend:latest \
     --ingress internal --target-port 8000
   ```
2. **Capture their internal FQDNs** (shown in `az containerapp show ... --query properties.configuration.ingress.fqdn`). They take the form `frontend-app.internal.<envId>.azurecontainerapps.io`.
3. **Deploy Traefik with external ingress** and point it to the internal URLs via environment variables:
   ```bash
   FRONTEND_INTERNAL_URL=https://frontend-app.internal.<envId>.azurecontainerapps.io
   BACKEND_INTERNAL_URL=https://backend-app.internal.<envId>.azurecontainerapps.io

   az containerapp create \
     -g rg-traefik-demo -n traefik-gateway -e cae-traefik-demo \
     --image $REGISTRY/traefik:latest \
     --ingress external --target-port 80 --transport auto \
     --min-replicas 1 --max-replicas 3 \
     --env-vars FRONTEND_INTERNAL_URL=$FRONTEND_INTERNAL_URL BACKEND_INTERNAL_URL=$BACKEND_INTERNAL_URL
   ```
4. Optionally enable the Traefik dashboard by exposing entrypoint `dashboard` on port `8080` with an Azure Container Apps TCP traffic rule or by binding it to an internal-only ingress.

**Traffic flow:** Clients hit `https://<traefik public fqdn>/`. Traefik routes `/` to the internal frontend app and `/api` or `/admin` to the backend, shielding both services from direct internet access.

### Scenario B – Public Frontend, Backend Hidden Behind Traefik
Goal: allow the static frontend to be directly reachable (for optimal latency or CDN use) while still keeping the backend private. Traefik exposes only the backend routes.

1. **Deploy frontend with external ingress** and optional custom domain:
   ```bash
   az containerapp create \
     -g rg-traefik-demo -n frontend-public -e cae-traefik-demo \
     --image $REGISTRY/frontend:latest \
     --ingress external --target-port 80 --cors-policy-origins "*"
   ```
   Attach Azure Front Door or Container Apps custom domains/managed certs as needed.
2. **Deploy backend internally** (same command as Scenario A, but app name `backend-internal`).
3. **Deploy Traefik with external ingress limited to API paths** and point it only to the backend:
   ```bash
   BACKEND_INTERNAL_URL=https://backend-internal.internal.<envId>.azurecontainerapps.io

   az containerapp create \
     -g rg-traefik-demo -n traefik-backend-proxy -e cae-traefik-demo \
     --image $REGISTRY/traefik:latest \
     --ingress external --target-port 80 \
     --env-vars FRONTEND_INTERNAL_URL=https://frontend-public.<fqdn> BACKEND_INTERNAL_URL=$BACKEND_INTERNAL_URL
   ```
   In the dynamic config, keep the frontend service definition so Traefik can still serve health checks (or remove it if not required). Update `frontend` router rule to a unique path (e.g., `/gateway-health`) to avoid conflicting with the standalone public frontend.
4. **Frontend-to-backend calls** should target the Traefik hostname (e.g., `https://api.<domain>/api/hello`). This avoids exposing the backend and allows Traefik features such as auth, rate limiting, or mTLS.

### Additional Recommendations
1. **Secrets:** Store ACR credentials or API keys as Container Apps secrets and reference them via `--secrets`/`--env-vars SECRETREF=secretref`. Avoid embedding secrets in Docker images.
2. **Certificates:** Use managed certificates on Container Apps ingress or terminate TLS ahead of Traefik and forward traffic over HTTPS between services.
3. **Scaling:** Configure min/max replicas per component and use HTTP-based scaling rules (`--scale-rule-http-concurrency`). Traefik handles fan-out when either app scales.
4. **Observability:** Enable Application Insights or send Traefik logs to Log Analytics for request tracing.
5. **Zero-downtime updates:** Push new images, then run `az containerapp update ... --image $REGISTRY/<svc>:<tag>` per component; Container Apps rolls traffic gradually.

## Notes
- All apps are dummy/minimal for demo purposes
- Traefik routes traffic to frontend and backend
- Compose file can be adapted for Azure Container Apps
