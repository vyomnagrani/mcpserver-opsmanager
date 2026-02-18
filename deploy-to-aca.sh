#!/bin/bash

# MCP Operations Manager - Azure Container Apps Deployment Script
# This script automates the deployment process to Azure Container Apps

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Default values
LOCATION="eastus"
SKU="Basic"
MIN_REPLICAS=1
MAX_REPLICAS=3
CPU="1.0"
MEMORY="0.5Gi"

# Functions
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    print_info "Checking prerequisites..."
    
    if ! command -v az &> /dev/null; then
        print_error "Azure CLI is not installed. Please install it first."
        exit 1
    fi
    
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install it first."
        exit 1
    fi
    
    print_info "Prerequisites check passed"
}

# Get user input
get_user_input() {
    print_info "Deployment Configuration"
    
    read -p "Resource Group Name: " RESOURCE_GROUP
    read -p "Azure Container Registry Name: " REGISTRY_NAME
    read -p "Container Apps Environment Name (default: aca-env): " CONTAINER_APPS_ENVIRONMENT
    CONTAINER_APPS_ENVIRONMENT=${CONTAINER_APPS_ENVIRONMENT:-aca-env}
    
    read -p "Container App Name (default: mcp-operations-manager): " CONTAINER_APP_NAME
    CONTAINER_APP_NAME=${CONTAINER_APP_NAME:-mcp-operations-manager}
    
    read -p "Location (default: $LOCATION): " LOCATION_INPUT
    LOCATION=${LOCATION_INPUT:-$LOCATION}
    
    read -p "Image Tag (default: v1.0): " IMAGE_TAG
    IMAGE_TAG=${IMAGE_TAG:-v1.0}
    
    read -p "CPU (default: $CPU): " CPU_INPUT
    CPU=${CPU_INPUT:-$CPU}
    
    read -p "Memory (default: $MEMORY): " MEMORY_INPUT
    MEMORY=${MEMORY_INPUT:-$MEMORY}
}

# Create resource group
create_resource_group() {
    print_info "Creating resource group: $RESOURCE_GROUP"
    
    if az group exists --name "$RESOURCE_GROUP" | grep -q "true"; then
        print_warning "Resource group already exists"
    else
        az group create \
            --name "$RESOURCE_GROUP" \
            --location "$LOCATION"
        print_info "Resource group created successfully"
    fi
}

# Create or get ACR
setup_registry() {
    print_info "Setting up Azure Container Registry: $REGISTRY_NAME"
    
    if az acr show --resource-group "$RESOURCE_GROUP" --name "$REGISTRY_NAME" &>/dev/null; then
        print_warning "Registry already exists"
    else
        print_info "Creating registry..."
        az acr create \
            --resource-group "$RESOURCE_GROUP" \
            --name "$REGISTRY_NAME" \
            --sku $SKU
    fi
    
    print_info "Logging in to registry..."
    az acr login --name "$REGISTRY_NAME"
}

# Build and push image
build_and_push() {
    print_info "Building and pushing Docker image"
    
    az acr build \
        --registry "$REGISTRY_NAME" \
        --image mcp-operations-manager:"$IMAGE_TAG" \
        "$SCRIPT_DIR"
    
    print_info "Image pushed successfully"
}

# Create or get Container Apps Environment
setup_aca_environment() {
    print_info "Setting up Container Apps Environment: $CONTAINER_APPS_ENVIRONMENT"
    
    if az containerapp env show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$CONTAINER_APPS_ENVIRONMENT" &>/dev/null; then
        print_warning "Environment already exists"
    else
        print_info "Creating environment..."
        az containerapp env create \
            --resource-group "$RESOURCE_GROUP" \
            --name "$CONTAINER_APPS_ENVIRONMENT" \
            --location "$LOCATION"
    fi
}

# Get registry credentials
get_registry_credentials() {
    print_info "Retrieving registry credentials..."
    
    REGISTRY_URL="${REGISTRY_NAME}.azurecr.io"
    REGISTRY_USERNAME=$(az acr credential show \
        --name "$REGISTRY_NAME" \
        --resource-group "$RESOURCE_GROUP" \
        --query username -o tsv)
    
    REGISTRY_PASSWORD=$(az acr credential show \
        --name "$REGISTRY_NAME" \
        --resource-group "$RESOURCE_GROUP" \
        --query passwords[0].value -o tsv)
}

# Create Container App
create_container_app() {
    print_info "Creating Container App: $CONTAINER_APP_NAME"
    
    IMAGE_URL="${REGISTRY_URL}/mcp-operations-manager:${IMAGE_TAG}"
    
    if az containerapp show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$CONTAINER_APP_NAME" &>/dev/null; then
        
        print_warning "Container App already exists. Updating..."
        
        az containerapp update \
            --name "$CONTAINER_APP_NAME" \
            --resource-group "$RESOURCE_GROUP" \
            --image "$IMAGE_URL" \
            --cpu "$CPU" \
            --memory "$MEMORY" \
            --set-env-vars LOG_LEVEL=INFO
    else
        print_info "Creating new Container App..."
        
        az containerapp create \
            --name "$CONTAINER_APP_NAME" \
            --resource-group "$RESOURCE_GROUP" \
            --environment "$CONTAINER_APPS_ENVIRONMENT" \
            --image "$IMAGE_URL" \
            --cpu "$CPU" \
            --memory "$MEMORY" \
            --environment-variables LOG_LEVEL=INFO \
            --registry-server "$REGISTRY_URL" \
            --registry-username "$REGISTRY_USERNAME" \
            --registry-password "$REGISTRY_PASSWORD" \
            --min-replicas "$MIN_REPLICAS" \
            --max-replicas "$MAX_REPLICAS"
    fi
    
    print_info "Container App created/updated successfully"
}

# Verify deployment
verify_deployment() {
    print_info "Verifying deployment..."
    
    STATUS=$(az containerapp show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$CONTAINER_APP_NAME" \
        --query properties.provisioningState -o tsv)
    
    print_info "Provisioning State: $STATUS"
    
    # Get the app URL if ingress is enabled
    FQDN=$(az containerapp show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$CONTAINER_APP_NAME" \
        --query properties.configuration.ingress.fqdn -o tsv 2>/dev/null || echo "N/A")
    
    print_info "Container App URL: $FQDN"
}

# Show logs
show_logs() {
    print_info "Recent logs:"
    az containerapp logs show \
        --resource-group "$RESOURCE_GROUP" \
        --name "$CONTAINER_APP_NAME" \
        --tail 20
}

# Main deployment flow
main() {
    print_info "===== MCP Operations Manager Deployment ====="
    print_info "This script will deploy the MCP Operations Manager to Azure Container Apps"
    print_info ""
    
    check_prerequisites
    get_user_input
    create_resource_group
    setup_registry
    build_and_push
    setup_aca_environment
    get_registry_credentials
    create_container_app
    verify_deployment
    show_logs
    
    print_info "===== Deployment Complete ====="
    print_info "Container App Name: $CONTAINER_APP_NAME"
    print_info "Resource Group: $RESOURCE_GROUP"
    print_info ""
    print_info "View logs with:"
    print_info "  az containerapp logs show -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME --follow"
    print_info ""
    print_info "Stream logs in real-time with:"
    print_info "  az containerapp logs show -g $RESOURCE_GROUP -n $CONTAINER_APP_NAME --follow"
}

# Run main function
main "$@"
