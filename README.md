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

## Notes
- All apps are dummy/minimal for demo purposes
- Traefik routes traffic to frontend and backend
- Compose file can be adapted for Azure Container Apps
