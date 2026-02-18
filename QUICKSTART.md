# Quick Start Guide

Get the MCP Operations Manager Server up and running in minutes!

## Option 1: Local Development (5 minutes)

### Requirements

- Python 3.11+
- pip package manager

### Steps

1. **Clone the repository and navigate to the project:**

```bash
cd mcp-server-opsmanager
```

2. **Create a virtual environment:**

```bash
# Windows
python -m venv venv
venv\Scripts\activate

# macOS/Linux
python3 -m venv venv
source venv/bin/activate
```

3. **Install dependencies:**

```bash
pip install -r requirements.txt
```

4. **Run the server:**

```bash
python server.py
```

The MCP server is now running and listening for connections on stdin/stdout.

## Option 2: Docker (10 minutes)

### Requirements

- Docker
- Docker Compose

### Steps

1. **Start the container:**

```bash
docker-compose up -d
```

2. **View logs:**

```bash
docker-compose logs -f mcp-operations-manager
```

3. **Stop the container:**

```bash
docker-compose down
```

## Option 3: Azure Container Apps (15-20 minutes)

### Requirements

- Azure CLI (`az` command)
- Azure subscription
- Docker (for building images)

### Automatic Deployment

**For Linux/macOS:**

```bash
chmod +x deploy-to-aca.sh
./deploy-to-aca.sh
```

**For Windows (PowerShell):**

```powershell
.\deploy-to-aca.ps1
```

The script will guide you through:
1. Creating a resource group
2. Setting up a container registry
3. Building and pushing the Docker image
4. Creating a Container Apps environment
5. Deploying the container app

### Manual Deployment

If you prefer manual steps:

```bash
# 1. Set variables
export RESOURCE_GROUP="my-rg"
export REGISTRY_NAME="myregistry"
export CONTAINER_APP_NAME="mcp-operations-manager"

# 2. Create resource group
az group create --name $RESOURCE_GROUP --location eastus

# 3. Create registry
az acr create --name $REGISTRY_NAME --resource-group $RESOURCE_GROUP --sku Basic

# 4. Build and push image
az acr build --registry $REGISTRY_NAME --image mcp-operations-manager:v1.0 .

# 5. Create ACA environment
az containerapp env create \
  --resource-group $RESOURCE_GROUP \
  --name aca-env \
  --location eastus

# 6. Deploy container app
az containerapp create \
  --name $CONTAINER_APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --environment aca-env \
  --image myregistry.azurecr.io/mcp-operations-manager:v1.0 \
  --cpu 1.0 \
  --memory 0.5Gi
```

## Using the MCP Server

### Authenticate with SCOM

Once the server is running, you can authenticate:

```json
{
  "name": "authenticate",
  "arguments": {
    "base_url": "http://your-scom-server/OperationsManager",
    "username": "domain\\username",
    "password": "your-password"
  }
}
```

### Get Alerts

```json
{
  "name": "get_alerts",
  "arguments": {
    "filter": "SQL",
    "limit": 10
  }
}
```

### Get Monitors

```json
{
  "name": "get_monitors",
  "arguments": {
    "criteria": "DisplayName LIKE %SQL%"
  }
}
```

## Configuration

### Environment Variables

Create a `.env` file:

```bash
cp .env.example .env
```

Edit `.env` with your settings:

```
LOG_LEVEL=INFO
SCOM_BASE_URL=http://your-scom-server/OperationsManager
SCOM_USERNAME=domain\username
SCOM_PASSWORD=your-password
```

### Docker Configuration

Edit `docker-compose.yml` to customize:

- Port mappings
- Environment variables
- Resource limits
- Restart policies

## Verify Installation

### Local/Docker

Check logs for startup messages:

```bash
# Docker
docker-compose logs mcp-operations-manager

# Local
# Check console output
```

### Azure Container Apps

```bash
# View logs
az containerapp logs show -g <resource-group> -n mcp-operations-manager --tail 50

# Check status
az containerapp show -g <resource-group> -n mcp-operations-manager \
  --query properties.provisioningState
```

## Troubleshooting

### Port Already in Use

```bash
# Docker: Change port in docker-compose.yml
# Change: ports: - "8080:8080" to "8081:8080"

docker-compose down
docker-compose up -d
```

### Authentication Errors

1. Verify SCOM server is accessible:
```bash
curl http://your-scom-server/OperationsManager
```

2. Check username/password:
   - Format: `domain\username` (with backslash)
   - Password: Must be correct for domain user

3. Verify network connectivity:
   - Ensure firewall allows HTTP/HTTPS traffic
   - Check SCOM server is running

### Container Won't Start

```bash
# Check logs
docker-compose logs mcp-operations-manager

# Rebuild image
docker-compose build --no-cache
docker-compose up -d
```

### Azure Deployment Issues

```bash
# Check if resource group exists
az group list --query "[].name"

# Check if registry exists
az acr list --resource-group <resource-group>

# View application logs
az containerapp logs show -g <resource-group> -n mcp-operations-manager --tail 100
```

## Next Steps

1. **Read the full documentation:** See [README.md](README.md)
2. **Configure SCOM credentials:** Update `.env` or environment variables
3. **Deploy to production:** Follow [DEPLOYMENT.md](DEPLOYMENT.md)
4. **Monitor and logs:** Check container logs for issues
5. **Scale:** Adjust resource limits and replicas as needed

## Common Commands

### Local Development

```bash
# Activate virtual environment
source venv/bin/activate  # macOS/Linux
venv\Scripts\activate     # Windows

# Run server
python server.py

# Deactivate environment
deactivate
```

### Docker

```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# Rebuild
docker-compose build --no-cache

# View logs
docker-compose logs -f

# Execute command in container
docker-compose exec mcp-operations-manager <command>
```

### Azure Container Apps

```bash
# View logs
az containerapp logs show -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME --tail 50

# Stream logs
az containerapp logs show -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME --follow

# Update image
az containerapp update -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME --image <new-image>

# Scale
az containerapp update -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME \
  --min-replicas 1 --max-replicas 5

# View status
az containerapp show -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME
```

## Support

For issues:

1. Check the Troubleshooting section above
2. Review [README.md](README.md) for detailed documentation
3. Check application logs for error messages
4. Verify SCOM server connectivity and credentials

## What's Next?

- **Add more tools:** Extend the server with additional SCOM API operations
- **Add authentication:** Implement API key or OAuth for your MCP clients
- **Monitor:** Set up application monitoring and alerts
- **Scale:** Configure auto-scaling policies for production usage
- **Test:** Create integration tests for your tools

Happy deploying! 🚀
