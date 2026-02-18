# Azure Container Apps Deployment Guide

This guide walks you through deploying the MCP Operations Manager Server to Azure Container Apps.

## Prerequisites

- Azure CLI installed and authenticated (`az login`)
- Azure subscription with appropriate permissions
- Azure Container Registry (ACR) or Docker Hub account
- Docker installed locally (for building images)

## Quick Start

### Step 1: Prepare the Environment

```bash
# Set variables
export RESOURCE_GROUP="my-resource-group"
export REGISTRY_NAME="myregistry"
export CONTAINER_APPS_ENVIRONMENT="my-aca-env"
export CONTAINER_APP_NAME="mcp-operations-manager"
export LOCATION="eastus"

# Create resource group if it doesn't exist
az group create \
  --name $RESOURCE_GROUP \
  --location $LOCATION
```

### Step 2: Create or Configure Azure Container Registry

```bash
# Create ACR (if not already exists)
az acr create \
  --resource-group $RESOURCE_GROUP \
  --name $REGISTRY_NAME \
  --sku Basic

# Get ACR login credentials
az acr credential show \
  --name $REGISTRY_NAME \
  --resource-group $RESOURCE_GROUP
```

### Step 3: Build and Push Docker Image

```bash
# Build and push to ACR
az acr build \
  --registry $REGISTRY_NAME \
  --image $CONTAINER_APP_NAME:v1.0 \
  .

# Or, build locally and push
docker build -t $REGISTRY_NAME.azurecr.io/$CONTAINER_APP_NAME:v1.0 .
az acr login --name $REGISTRY_NAME
docker push $REGISTRY_NAME.azurecr.io/$CONTAINER_APP_NAME:v1.0
```

### Step 4: Create Container Apps Environment (if not exists)

```bash
# Check if environment exists
az containerapp env show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APPS_ENVIRONMENT 2>/dev/null || {
  
  # Create the environment
  az containerapp env create \
    --resource-group $RESOURCE_GROUP \
    --name $CONTAINER_APPS_ENVIRONMENT \
    --location $LOCATION
}
```

### Step 5: Create Container App

```bash
# Define the registry info
REGISTRY_URL="${REGISTRY_NAME}.azurecr.io"

# Get registry credentials
REGISTRY_USERNAME=$(az acr credential show \
  --name $REGISTRY_NAME \
  --query username -o tsv)

REGISTRY_PASSWORD=$(az acr credential show \
  --name $REGISTRY_NAME \
  --query passwords[0].value -o tsv)

# Create the Container App
az containerapp create \
  --name $CONTAINER_APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --environment $CONTAINER_APPS_ENVIRONMENT \
  --image $REGISTRY_URL/$CONTAINER_APP_NAME:v1.0 \
  --cpu 1.0 \
  --memory 0.5Gi \
  --environment-variables \
    LOG_LEVEL=INFO \
  --registry-server $REGISTRY_URL \
  --registry-username $REGISTRY_USERNAME \
  --registry-password $REGISTRY_PASSWORD \
  --min-replicas 1 \
  --max-replicas 3
```

### Step 6: Verify Deployment

```bash
# Get the Container App details
az containerapp show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME

# View logs
az containerapp logs show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --tail 50

# Get the application URL
az containerapp show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --query properties.configuration.ingress.fqdn -o tsv
```

## Advanced Configuration

### Enable Ingress (External Access)

```bash
az containerapp ingress enable \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --type external \
  --target-port 8080 \
  --protocol http
```

### Configure Environment Variables

```bash
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --set-env-vars \
    LOG_LEVEL=DEBUG \
    SCOM_BASE_URL=http://your-scom-server/OperationsManager
```

### Set Resource Limits and Requests

```bash
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --cpu 2.0 \
  --memory 1.0Gi
```

### Configure Scaling Rules

```bash
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --min-replicas 2 \
  --max-replicas 5
```

### Enable Managed Identity

```bash
# Create system-assigned identity
az containerapp identity assign \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --system-assigned
```

## Secrets Management

### Add Secrets to Container App

```bash
# Create a secret for SCOM credentials
az containerapp secrets set \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --secrets \
    scom-username="domain\\username" \
    scom-password="password"

# Reference in environment variables
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --set-env-vars \
    SCOM_USERNAME="secretref:scom-username" \
    SCOM_PASSWORD="secretref:scom-password"
```

### Use Azure Key Vault

```bash
# Create Key Vault
az keyvault create \
  --resource-group $RESOURCE_GROUP \
  --name "kv-$CONTAINER_APP_NAME" \
  --location $LOCATION

# Add secrets
az keyvault secret set \
  --vault-name "kv-$CONTAINER_APP_NAME" \
  --name "scom-username" \
  --value "domain\\username"

az keyvault secret set \
  --vault-name "kv-$CONTAINER_APP_NAME" \
  --name "scom-password" \
  --value "password"

# Assign access to Container App identity
CONTAINER_APP_ID=$(az containerapp show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --query identity.principalId -o tsv)

az keyvault set-policy \
  --name "kv-$CONTAINER_APP_NAME" \
  --object-id $CONTAINER_APP_ID \
  --secret-permissions get list
```

## Monitoring and Diagnostics

### View Application Logs

```bash
# Stream logs in real-time
az containerapp logs show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --follow

# Get last 100 lines
az containerapp logs show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --tail 100
```

### Monitor Replicas

```bash
az containerapp replica list \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME
```

### View Revision History

```bash
az containerapp revision list \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME
```

## Continuous Deployment

### GitHub Actions Integration

1. Add GitHub Secrets to your repository:

```bash
# ACR credentials
REGISTRY_URL
REGISTRY_USERNAME
REGISTRY_PASSWORD

# Azure credentials (create with az ad sp create-for-rbac)
AZURE_CREDENTIALS
RESOURCE_GROUP
CONTAINER_APP_NAME
```

2. The `.github/workflows/deploy.yml` will automatically build and deploy on push to main.

## Troubleshooting

### Application Won't Start

```bash
# Check revision status
az containerapp revision show \
  --resource-group $RESOURCE_GROUP \
  --app $CONTAINER_APP_NAME \
  --name <revision-name>

# View detailed logs
az containerapp logs show \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --follow
```

### Authentication Issues

```bash
# Verify image can be pulled
az acr check-health \
  --name $REGISTRY_NAME \
  --ignore-errors

# Verify registry credentials
az acr credential show \
  --name $REGISTRY_NAME
```

### Performance Issues

```bash
# Check resource utilization
az containerapp replica list \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME

# Increase resources if needed
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --cpu 2.0 \
  --memory 1.0Gi
```

## Cost Optimization

### Use Auto-Scaling

```bash
# Set min/max replicas based on demand
az containerapp update \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --min-replicas 0 \
  --max-replicas 2
```

### Use Consumption Tier

The default billing uses consumption tier - you only pay for actual usage.

### Clean Up Resources

```bash
# Delete Container App (keeps environment)
az containerapp delete \
  --resource-group $RESOURCE_GROUP \
  --name $CONTAINER_APP_NAME \
  --yes

# Delete entire resource group
az group delete \
  --name $RESOURCE_GROUP \
  --yes --no-wait
```

## References

- [Azure Container Apps Documentation](https://docs.microsoft.com/en-us/azure/container-apps/)
- [Azure CLI Container Apps Commands](https://docs.microsoft.com/en-us/cli/azure/containerapp)
- [Pricing](https://azure.microsoft.com/en-us/pricing/details/container-apps/)

## Support

For issues or questions:

1. Check Azure Container Apps logs
2. Review MCP server logs
3. Verify SCOM server connectivity
4. Check Azure CLI documentation
