# MCP Operations Manager - Azure Container Apps Deployment Script (PowerShell)
# This script automates the deployment process to Azure Container Apps

param(
    [string]$ResourceGroup = "",
    [string]$RegistryName = "",
    [string]$ContainerAppsEnvironment = "aca-env",
    [string]$ContainerAppName = "mcp-operations-manager",
    [string]$Location = "eastus",
    [string]$ImageTag = "v1.0",
    [string]$CPU = "1.0",
    [string]$Memory = "0.5Gi",
    [string]$SKU = "Basic",
    [int]$MinReplicas = 1,
    [int]$MaxReplicas = 3
)

# Functions
function Write-Info {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Green
}

function Write-Error-Custom {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

function Write-Warning-Custom {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Check-Prerequisites {
    Write-Info "Checking prerequisites..."
    
    # Check Azure CLI
    if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
        Write-Error-Custom "Azure CLI is not installed. Please install it first."
        exit 1
    }
    
    # Check Docker
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Error-Custom "Docker is not installed. Please install it first."
        exit 1
    }
    
    Write-Info "Prerequisites check passed"
}

function Get-UserInput {
    Write-Info "Deployment Configuration"
    Write-Host ""
    
    if (-not $ResourceGroup) {
        $ResourceGroup = Read-Host "Resource Group Name"
    }
    
    if (-not $RegistryName) {
        $RegistryName = Read-Host "Azure Container Registry Name"
    }
    
    Write-Info "Using the following configuration:"
    Write-Host "  Resource Group: $ResourceGroup"
    Write-Host "  Registry: $RegistryName"
    Write-Host "  ACA Environment: $ContainerAppsEnvironment"
    Write-Host "  Container App Name: $ContainerAppName"
    Write-Host "  Location: $Location"
    Write-Host "  CPU: $CPU"
    Write-Host "  Memory: $Memory"
    Write-Host ""
    
    $confirm = Read-Host "Continue with deployment? (y/n)"
    if ($confirm -ne 'y') {
        Write-Error-Custom "Deployment cancelled"
        exit 0
    }
}

function Create-ResourceGroup {
    Write-Info "Creating resource group: $ResourceGroup"
    
    try {
        $exists = az group exists --name $ResourceGroup | ConvertFrom-Json
        
        if ($exists) {
            Write-Warning-Custom "Resource group already exists"
        }
        else {
            Write-Info "Creating resource group..."
            az group create `
                --name $ResourceGroup `
                --location $Location
            Write-Info "Resource group created successfully"
        }
    }
    catch {
        Write-Error-Custom "Failed to create resource group: $_"
        exit 1
    }
}

function Setup-Registry {
    Write-Info "Setting up Azure Container Registry: $RegistryName"
    
    try {
        $registryExists = az acr show --resource-group $ResourceGroup --name $RegistryName -o none 2>&1
        
        if ($LASTEXITCODE -eq 0) {
            Write-Warning-Custom "Registry already exists"
        }
        else {
            Write-Info "Creating registry..."
            az acr create `
                --resource-group $ResourceGroup `
                --name $RegistryName `
                --sku $SKU
        }
        
        Write-Info "Logging in to registry..."
        az acr login --name $RegistryName
    }
    catch {
        Write-Error-Custom "Failed to setup registry: $_"
        exit 1
    }
}

function Build-AndPush {
    Write-Info "Building and pushing Docker image"
    
    try {
        $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
        
        az acr build `
            --registry $RegistryName `
            --image "mcp-operations-manager:$ImageTag" `
            $scriptDir
        
        Write-Info "Image pushed successfully"
    }
    catch {
        Write-Error-Custom "Failed to build and push image: $_"
        exit 1
    }
}

function Setup-ACAEnvironment {
    Write-Info "Setting up Container Apps Environment: $ContainerAppsEnvironment"
    
    try {
        $envExists = az containerapp env show `
            --resource-group $ResourceGroup `
            --name $ContainerAppsEnvironment -o none 2>&1
        
        if ($LASTEXITCODE -eq 0) {
            Write-Warning-Custom "Environment already exists"
        }
        else {
            Write-Info "Creating environment..."
            az containerapp env create `
                --resource-group $ResourceGroup `
                --name $ContainerAppsEnvironment `
                --location $Location
        }
    }
    catch {
        Write-Error-Custom "Failed to setup ACA environment: $_"
        exit 1
    }
}

function Get-RegistryCredentials {
    Write-Info "Retrieving registry credentials..."
    
    try {
        $script:RegistryUrl = "$RegistryName.azurecr.io"
        $script:RegistryUsername = az acr credential show `
            --name $RegistryName `
            --resource-group $ResourceGroup `
            --query username -o tsv
        
        $script:RegistryPassword = az acr credential show `
            --name $RegistryName `
            --resource-group $ResourceGroup `
            --query passwords[0].value -o tsv
    }
    catch {
        Write-Error-Custom "Failed to get registry credentials: $_"
        exit 1
    }
}

function Create-ContainerApp {
    Write-Info "Creating Container App: $ContainerAppName"
    
    try {
        $imageUrl = "$RegistryUrl/mcp-operations-manager:$ImageTag"
        
        $appExists = az containerapp show `
            --resource-group $ResourceGroup `
            --name $ContainerAppName -o none 2>&1
        
        if ($LASTEXITCODE -eq 0) {
            Write-Warning-Custom "Container App already exists. Updating..."
            
            az containerapp update `
                --name $ContainerAppName `
                --resource-group $ResourceGroup `
                --image $imageUrl `
                --cpu $CPU `
                --memory $Memory `
                --set-env-vars "LOG_LEVEL=INFO"
        }
        else {
            Write-Info "Creating new Container App..."
            
            az containerapp create `
                --name $ContainerAppName `
                --resource-group $ResourceGroup `
                --environment $ContainerAppsEnvironment `
                --image $imageUrl `
                --cpu $CPU `
                --memory $Memory `
                --environment-variables "LOG_LEVEL=INFO" `
                --registry-server $RegistryUrl `
                --registry-username $RegistryUsername `
                --registry-password $RegistryPassword `
                --min-replicas $MinReplicas `
                --max-replicas $MaxReplicas
        }
        
        Write-Info "Container App created/updated successfully"
    }
    catch {
        Write-Error-Custom "Failed to create Container App: $_"
        exit 1
    }
}

function Verify-Deployment {
    Write-Info "Verifying deployment..."
    
    try {
        $status = az containerapp show `
            --resource-group $ResourceGroup `
            --name $ContainerAppName `
            --query properties.provisioningState -o tsv
        
        Write-Info "Provisioning State: $status"
        
        # Get the app URL if ingress is enabled
        $fqdn = az containerapp show `
            --resource-group $ResourceGroup `
            --name $ContainerAppName `
            --query properties.configuration.ingress.fqdn -o tsv 2>$null
        
        if ($fqdn) {
            Write-Info "Container App URL: $fqdn"
        }
    }
    catch {
        Write-Warning-Custom "Could not verify deployment: $_"
    }
}

function Show-Logs {
    Write-Info "Recent logs:"
    
    try {
        az containerapp logs show `
            --resource-group $ResourceGroup `
            --name $ContainerAppName `
            --tail 20
    }
    catch {
        Write-Warning-Custom "Could not show logs: $_"
    }
}

# Main deployment flow
function Main {
    Write-Host ""
    Write-Host "===== MCP Operations Manager Deployment =====" -ForegroundColor Cyan
    Write-Host "This script will deploy the MCP Operations Manager to Azure Container Apps" -ForegroundColor Cyan
    Write-Host ""
    
    Check-Prerequisites
    Get-UserInput
    Create-ResourceGroup
    Setup-Registry
    Build-AndPush
    Setup-ACAEnvironment
    Get-RegistryCredentials
    Create-ContainerApp
    Verify-Deployment
    Show-Logs
    
    Write-Host ""
    Write-Host "===== Deployment Complete =====" -ForegroundColor Cyan
    Write-Host "Container App Name: $ContainerAppName" -ForegroundColor Green
    Write-Host "Resource Group: $ResourceGroup" -ForegroundColor Green
    Write-Host ""
    Write-Host "Useful commands:" -ForegroundColor Cyan
    Write-Host "  View logs:"
    Write-Host "    az containerapp logs show -g $ResourceGroup -n $ContainerAppName --tail 50"
    Write-Host ""
    Write-Host "  Stream logs in real-time:"
    Write-Host "    az containerapp logs show -g $ResourceGroup -n $ContainerAppName --follow"
    Write-Host ""
    Write-Host "  Update image:"
    Write-Host "    az containerapp update -g $ResourceGroup -n $ContainerAppName --image <new-image-url>"
    Write-Host ""
}

# Execute main
Main
