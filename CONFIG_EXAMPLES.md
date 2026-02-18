# MCP Operations Manager Configuration Examples

This file contains configuration examples for different scenarios.

## Scenario 1: Development Environment

```bash
# .env file for development
LOG_LEVEL=DEBUG
SCOM_BASE_URL=http://localhost:8080/OperationsManager
SCOM_USERNAME=.\Administrator
SCOM_PASSWORD=admin123
SCOM_AUTH_MODE=Network
```

### Docker Compose Override for Development

Create `docker-compose.override.yml`:

```yaml
version: '3.8'

services:
  mcp-operations-manager:
    environment:
      - LOG_LEVEL=DEBUG
      - SCOM_BASE_URL=http://dev-scom-server/OperationsManager
      - SCOM_USERNAME=testdomain\testuser
      - SCOM_PASSWORD=${SCOM_PASSWORD}
    ports:
      - "8081:8080"
    volumes:
      - .:/app
      - /app/__pycache__
```

## Scenario 2: Production Environment

```bash
# .env file for production (use Azure Key Vault for secrets)
LOG_LEVEL=INFO
SCOM_BASE_URL=https://prod-scom-server/OperationsManager
SCOM_USERNAME=${SCOM_USERNAME}  # From Key Vault
SCOM_PASSWORD=${SCOM_PASSWORD}  # From Key Vault
SCOM_AUTH_MODE=Network
```

### Docker Compose for Production

```yaml
version: '3.8'

services:
  mcp-operations-manager:
    build:
      context: .
      dockerfile: Dockerfile
    environment:
      - LOG_LEVEL=INFO
    restart: always
    networks:
      - mcp-network
    deploy:
      replicas: 3
      resources:
        limits:
          cpus: '2'
          memory: 1Gi
        reservations:
          cpus: '1'
          memory: 512Mi
```

## Scenario 3: Azure Container Apps with Key Vault

### Prerequisites

```bash
# Create Azure Key Vault
az keyvault create \
  --resource-group myresourcegroup \
  --name mcp-secrets-vault

# Add secrets
az keyvault secret set \
  --vault-name mcp-secrets-vault \
  --name scom-username \
  --value "domain\username"

az keyvault secret set \
  --vault-name mcp-secrets-vault \
  --name scom-password \
  --value "your-password"
```

### Deployment with Key Vault References

```bash
# Create Container App with Key Vault references
az containerapp create \
  --name mcp-operations-manager \
  --resource-group myresourcegroup \
  --environment myacaenv \
  --image myregistry.azurecr.io/mcp-operations-manager:latest \
  --cpu 1.0 \
  --memory 0.5Gi \
  --secrets \
    scom-username=keyvaultref:mcp-secrets-vault/scom-username \
    scom-password=keyvaultref:mcp-secrets-vault/scom-password \
  --environment-variables \
    LOG_LEVEL=INFO \
    SCOM_BASE_URL=https://prod-scom-server/OperationsManager \
    SCOM_USERNAME=secretref:scom-username \
    SCOM_PASSWORD=secretref:scom-password
```

## Scenario 4: Multi-Environment Deployment

### Directory Structure

```
mcp-server-opsmanager/
├── .env.development
├── .env.staging
├── .env.production
├── docker-compose.yml
├── docker-compose.dev.yml
├── docker-compose.staging.yml
├── docker-compose.prod.yml
└── server.py
```

### Environment-Specific Environment Files

**`.env.development`:**
```
LOG_LEVEL=DEBUG
SCOM_BASE_URL=http://dev-scom:8080/OperationsManager
SCOM_USERNAME=dev\user
SCOM_PASSWORD=devpass
```

**`.env.staging`:**
```
LOG_LEVEL=INFO
SCOM_BASE_URL=https://staging-scom:443/OperationsManager
SCOM_USERNAME=staging\user
SCOM_PASSWORD=${STAGING_SCOM_PASSWORD}
```

**`.env.production`:**
```
LOG_LEVEL=INFO
SCOM_BASE_URL=https://prod-scom:443/OperationsManager
SCOM_USERNAME=${PROD_SCOM_USERNAME}
SCOM_PASSWORD=${PROD_SCOM_PASSWORD}
```

### Docker Compose per Environment

**`docker-compose.dev.yml`:**
```yaml
version: '3.8'
services:
  mcp-operations-manager:
    build: .
    env_file: .env.development
    ports:
      - "8080:8080"
    volumes:
      - .:/app
```

**`docker-compose.prod.yml`:**
```yaml
version: '3.8'
services:
  mcp-operations-manager:
    image: myregistry.azurecr.io/mcp-operations-manager:latest
    env_file: .env.production
    restart: always
    deploy:
      replicas: 3
      resources:
        limits:
          cpus: '2'
          memory: 1Gi
```

### Deployment Commands

```bash
# Development
docker-compose -f docker-compose.dev.yml up

# Staging
docker-compose -f docker-compose.yml \
  --env-file .env.staging up -d

# Production
docker-compose -f docker-compose.prod.yml \
  --env-file .env.production up -d
```

## Scenario 5: Network-Isolated Deployment

### Docker Compose with Custom Network

```yaml
version: '3.8'

networks:
  mcp-internal:
    driver: bridge
    ipam:
      config:
        - subnet: 172.25.0.0/16

services:
  mcp-operations-manager:
    build: .
    container_name: mcp-operations-manager
    environment:
      - SCOM_BASE_URL=http://scom-server:8080/OperationsManager
    networks:
      mcp-internal:
        ipv4_address: 172.25.0.2
    expose:
      - "8080"  # Not published to host
    restart: unless-stopped

  reverse-proxy:
    image: nginx:latest
    ports:
      - "8080:80"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
    networks:
      - mcp-internal
    depends_on:
      - mcp-operations-manager
```

### NGINX Configuration

**`nginx.conf`:**
```nginx
upstream mcp_server {
    server mcp-operations-manager:8080;
}

server {
    listen 80;
    location / {
        proxy_pass http://mcp_server;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

## Scenario 6: Azure Container Apps with VNet Integration

```bash
# Create VNet and subnet
az network vnet create \
  --resource-group myresourcegroup \
  --name mcp-vnet \
  --subnet-name mcp-subnet

# Create Container App with VNet integration
az containerapp create \
  --name mcp-operations-manager \
  --resource-group myresourcegroup \
  --environment myacaenv \
  --infrastructure-subnet-resource-id /subscriptions/<sub-id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/mcp-vnet/subnets/mcp-subnet \
  --image myregistry.azurecr.io/mcp-operations-manager:latest
```

## Scenario 7: CI/CD Deployment

### Environment Variables for GitHub Actions

```yaml
# GitHub Secrets
REGISTRY_URL: myregistry.azurecr.io
REGISTRY_USERNAME: <acr-username>
REGISTRY_PASSWORD: <acr-password>
RESOURCE_GROUP: myresourcegroup
CONTAINER_APP_NAME: mcp-operations-manager
AZURE_SUBSCRIPTION_ID: <subscription-id>
AZURE_CREDENTIALS: <service-principal-json>
```

### Deployment Workflow

See `.github/workflows/deploy.yml` for complete CI/CD setup.

## Configuration Best Practices

### Security

1. **Never commit secrets** - Use environment variables or Key Vault
2. **Use HTTPS** - Always use HTTPS in production
3. **Rotate credentials** - Rotate SCOM credentials regularly
4. **Limit access** - Use network policies and RBAC
5. **Monitor logs** - Enable and monitor all logs

### Performance

1. **Resource limits** - Set appropriate CPU and memory limits
2. **Scaling** - Configure auto-scaling based on metrics
3. **Caching** - Implement caching for frequently accessed data
4. **Connection pooling** - Use connection pooling for database connections
5. **Rate limiting** - Implement rate limiting to prevent abuse

### Reliability

1. **Health checks** - Configure proper health checks
2. **Restart policies** - Set appropriate restart policies
3. **Logging** - Comprehensive logging for troubleshooting
4. **Monitoring** - Monitor resource utilization and performance
5. **Backup** - Regular backups of important data

### Compliance

1. **Encryption** - Enable encryption at rest and in transit
2. **Audit logs** - Enable and retain audit logs
3. **Network security** - Use NSGs and network policies
4. **RBAC** - Implement proper access controls
5. **Compliance scanning** - Regular compliance checks

## Troubleshooting Configuration Issues

### Environment Variables Not Loading

```bash
# Check if .env file is in correct location
ls -la .env

# Verify environment variables
docker run --env-file .env mcp-operations-manager env | grep SCOM
```

### SCOM Connection Issues

```bash
# Test connectivity
curl -v http://scom-server:8080/OperationsManager

# Check DNS resolution
nslookup scom-server
```

### Performance Issues

```bash
# Monitor resource usage
docker stats mcp-operations-manager

# Check container logs
docker logs -f mcp-operations-manager
```

---

For more information, see README.md and DEPLOYMENT.md.
