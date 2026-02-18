# Troubleshooting Guide

Common issues and solutions for the MCP Operations Manager Server.

## Installation Issues

### Python Version Error

**Issue:** `Python 3.11+ is required`

**Solution:**
```bash
# Check Python version
python --version

# Install Python 3.11+ from https://www.python.org/downloads/

# Or use a version manager
# Using pyenv (macOS/Linux)
brew install pyenv
pyenv install 3.11.0
pyenv global 3.11.0

# Using Windows Package Manager
winget install Python.Python.3.11
```

### Pip Install Fails

**Issue:** `pip: command not found` or `Failed to install packages`

**Solution:**
```bash
# Update pip
python -m pip install --upgrade pip

# Install with verbose output
pip install -r requirements.txt -v

# Check for conflicting packages
pip check

# Use a fresh virtual environment
python -m venv venv_new
source venv_new/bin/activate
pip install -r requirements.txt
```

### Docker Build Fails

**Issue:** `Docker build command not found`

**Solution:**
```bash
# Install Docker from https://www.docker.com/products/docker-desktop

# Verify Docker installation
docker --version
docker run hello-world

# Check Docker daemon is running
# Windows: Use Docker Desktop App
# macOS: Use Docker Desktop App
# Linux: sudo systemctl start docker
```

## Runtime Issues

### Port Already in Use

**Issue:** `Port 8080 is already in use`

**Solutions:**

**Option 1: Change port in docker-compose.yml**
```yaml
ports:
  - "8081:8080"  # Use 8081 instead
```

**Option 2: Kill process using port**
```bash
# Linux/macOS
lsof -i :8080
kill -9 <PID>

# Windows (PowerShell)
Get-NetTCPConnection -LocalPort 8080 | Select-Object -ExpandProperty OwningProcess | Stop-Process
```

### Memory Issues

**Issue:** `Container killed due to out of memory`

**Solution:**

**Increase Docker memory limit:**

**Docker Desktop:**
1. Open Docker Desktop Settings
2. Go to Resources
3. Increase Memory slider
4. Click Apply

**Or modify docker-compose.yml:**
```yaml
services:
  mcp-operations-manager:
    deploy:
      resources:
        limits:
          memory: 1Gi  # Increase from 0.5Gi
```

### High CPU Usage

**Issue:** Container consuming too much CPU

**Solutions:**

```bash
# Monitor CPU usage
docker stats mcp-operations-manager

# Reduce logging level
# Edit .env: LOG_LEVEL=WARNING

# Limit CPU in docker-compose.yml
deploy:
  resources:
    limits:
      cpus: '1'
```

## Connectivity Issues

### Cannot Connect to SCOM Server

**Issue:** `Connection refused` or `Network unreachable`

**Diagnosis:**
```bash
# Check if SCOM server is reachable
curl -v http://scom-server:8080/OperationsManager

# Check DNS resolution
nslookup scom-server
dig scom-server

# Test from Docker container
docker-compose exec mcp-operations-manager curl -v http://scom-server:8080/OperationsManager

# Check firewall
# Windows: Check Windows Defender Firewall
# Linux: sudo ufw status
# macOS: System Preferences > Security & Privacy > Firewall
```

**Solutions:**

1. **Check SCOM server URL:**
   ```bash
   # Invalid
   http://scom-server:8080/OperationsManager/
   
   # Valid
   http://scom-server:8080/OperationsManager
   ```

2. **Verify SCOM server is running:**
   ```bash
   # On SCOM server
   Get-Service OMSdk*
   Get-Service OMEngine
   ```

3. **Check network connectivity:**
   ```bash
   # Ping SCOM server
   ping scom-server
   
   # Test port connectivity
   telnet scom-server 8080
   ```

4. **Firewall rules:**
   ```bash
   # Linux: Open port
   sudo ufw allow 8080
   
   # Windows: Add firewall rule
   netsh advfirewall firewall add rule \
     name="Allow Operations Manager" \
     protocol=tcp \
     dir=in \
     action=allow \
     localport=8080
   ```

### Docker Network Issues

**Issue:** Container can't reach other services

**Solution:**

```bash
# Check container network
docker network inspect mcp-network

# Verify service DNS resolution
docker-compose exec mcp-operations-manager nslookup scom-server

# Check network connectivity from container
docker-compose exec mcp-operations-manager ping scom-server
```

## Authentication Issues

### Authentication Failed

**Issue:** `Authentication failed` or `401 Unauthorized`

**Diagnosis:**

```bash
# Verify credentials format
# Should be: domain\username (with backslash)
# NOT: domain/username or username@domain

# Test SCOM authentication manually
curl -X POST http://scom-server:8080/OperationsManager/authenticate \
  -H "Content-Type: application/json" \
  -d '"(Network):domain\user:password"'
```

**Solutions:**

1. **Check username format:**
   ```bash
   # Verify credentials in .env
   echo $SCOM_USERNAME
   # Should show: domain\username
   ```

2. **Verify SCOM user permissions:**
   ```bash
   # On SCOM server
   Get-SCOMUser -Name "domain\username"
   Get-SCOMUserRole -User (Get-SCOMManagementUser "domain\username")
   ```

3. **Check SCOM server logs:**
   ```bash
   # On SCOM server
   Get-EventLog -LogName "Operations Manager" -Newest 20
   ```

4. **Test with simple credentials:**
   ```bash
   # Use local account if available
   SCOM_USERNAME=.\Administrator
   SCOM_PASSWORD=localpass
   ```

### CSRF Token Issues

**Issue:** `CSRF token missing` or `403 Forbidden`

**Note:** Only applicable to SCOM 2019 UR1 and later

**Solution:**

```bash
# Verify SCOM version
# SCOM 2019 UR1+ required for CSRF token support

# Check SCOM version
# On SCOM server:
Get-SCOMVersion
# Or in Control Panel > Programs > Programs and Features
```

## Azure Deployment Issues

### Azure CLI Not Found

**Issue:** `az: command not found`

**Solution:**
```bash
# Install Azure CLI
# https://docs.microsoft.com/en-us/cli/azure/install-azure-cli

# macOS
brew install azure-cli

# Linux
curl -sL https://aka.ms/InstallAzureCLIDeb | bash

# Windows
# Download from https://aka.ms/azurecliBundled
# Or: choco install azure-cli
```

### Not Authenticated with Azure

**Issue:** `Please run 'az login' to setup account`

**Solution:**
```bash
# Login to Azure
az login

# Select subscription
az account set --subscription <subscription-id>

# Verify login
az account show
```

### Container Registry Access Denied

**Issue:** `unauthorized: authentication required`

**Solution:**
```bash
# Login to registry
az acr login --name <registry-name>

# Or with Docker
docker login <registry-name>.azurecr.io \
  -u <username> \
  -p <password>

# Check credentials
az acr credential show --name <registry-name>
```

### Container App Deployment Failed

**Issue:** `Deployment failed` or `CreateContainerAppFailed`

**Diagnosis:**
```bash
# Check deployment status
az containerapp show \
  --resource-group <rg> \
  --name <app-name> \
  --query properties.provisioningState

# View error details
az containerapp show \
  --resource-group <rg> \
  --name <app-name>

# Check logs
az containerapp logs show \
  --resource-group <rg> \
  --name <app-name> \
  --tail 100
```

**Solutions:**

1. **Image not found:**
   ```bash
   # Verify image exists
   az acr repository list --name <registry-name>
   az acr repository show-tags \
     --name <registry-name> \
     --repository mcp-operations-manager
   ```

2. **Insufficient resources:**
   ```bash
   # Check quota
   az account get-access-token
   
   # Increase quotas if needed
   ```

3. **Invalid environment variables:**
   ```bash
   # Check environment variables
   az containerapp env show \
     --resource-group <rg> \
     --name <env-name>
   ```

## Logging and Debugging

### Check Application Logs

**Local:**
```bash
# Run with debug logging
LOG_LEVEL=DEBUG python server.py
```

**Docker:**
```bash
# View container logs
docker-compose logs mcp-operations-manager

# Stream logs in real-time
docker-compose logs -f mcp-operations-manager

# View last 50 lines
docker-compose logs --tail 50 mcp-operations-manager
```

**Azure Container Apps:**
```bash
# View logs
az containerapp logs show \
  --resource-group <rg> \
  --name <app-name> \
  --tail 50

# Stream logs
az containerapp logs show \
  --resource-group <rg> \
  --name <app-name> \
  --follow
```

### Enable Debug Logging

**Create `.env` file:**
```bash
LOG_LEVEL=DEBUG
```

**Or set environment variable:**
```bash
# Linux/macOS
export LOG_LEVEL=DEBUG

# Windows
set LOG_LEVEL=DEBUG

# Docker
docker-compose exec mcp-operations-manager \
  -e LOG_LEVEL=DEBUG python server.py
```

### Check Server Health

```bash
# Docker
docker ps | grep mcp-operations-manager

# Azure Container Apps
az containerapp show \
  --resource-group <rg> \
  --name <app-name> \
  --query properties.provisioningState

# Check replica status
az containerapp replica list \
  --resource-group <rg> \
  --app <app-name>
```

## Performance Issues

### Slow Response Times

**Diagnosis:**
```bash
# Check resource utilization
docker stats mcp-operations-manager

# Monitor network latency
docker-compose exec mcp-operations-manager \
  ping -c 10 scom-server

# Check SCOM server performance
# On SCOM server: Check Event Viewer
```

**Solutions:**

1. **Increase resources:**
   ```yaml
   deploy:
     resources:
       limits:
         cpus: '2'
         memory: 1Gi
   ```

2. **Optimize SCOM queries:**
   - Use specific filters instead of wildcards
   - Limit number of results returned
   - Cache frequently accessed data

3. **Check network:**
   - Latency between containers
   - SCOM server load
   - Network capacity

### High Memory Usage

**Diagnosis:**
```bash
# Monitor memory
docker stats mcp-operations-manager --no-stream

# Check container limits
docker inspect mcp-operations-manager \
  --format='{{.HostConfig.Memory}}'
```

**Solutions:**

1. **Increase memory limit:**
   ```yaml
   deploy:
     resources:
       limits:
         memory: 1Gi
   ```

2. **Optimize code:**
   - Check for memory leaks
   - Implement connection pooling
   - Cache management

## Common Tool Errors

### "Not authenticated. Call authenticate first."

**Issue:** Tools require authentication before use

**Solution:**
```bash
# First, call authenticate tool
# Then call other tools
```

### "Unknown tool: <tool-name>"

**Issue:** Tool name is incorrect

**Solution:**
```bash
# Check tool name spelling
# Valid tools:
# - authenticate
# - get_alert_details
# - get_alerts
# - get_monitors
# - get_dashboards
# - create_dashboard
```

## Getting Help

If you can't resolve an issue:

1. **Check logs** - Review application and SCOM server logs
2. **Read documentation** - See README.md and DEPLOYMENT.md
3. **Verify configuration** - Double-check all settings
4. **Test connectivity** - Ensure SCOM server is reachable
5. **Check firewall** - Verify firewall rules
6. **Enable debug logging** - Set LOG_LEVEL=DEBUG

## Reporting Issues

When reporting issues, include:

1. **Error message** - Complete error text
2. **Logs** - Recent application logs
3. **Configuration** - Relevant .env settings (without secrets)
4. **Environment** - OS, Docker version, Python version
5. **Steps to reproduce** - How to reproduce the issue
6. **Expected behavior** - What should happen
7. **Actual behavior** - What actually happens

---

For more information, see:
- [README.md](README.md) - Overview and basic usage
- [DEPLOYMENT.md](DEPLOYMENT.md) - Deployment guide
- [QUICKSTART.md](QUICKSTART.md) - Quick start guide
- [CONFIG_EXAMPLES.md](CONFIG_EXAMPLES.md) - Configuration examples
