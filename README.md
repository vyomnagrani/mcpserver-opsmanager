# MCP Server for Microsoft Operations Manager

A Model Context Protocol (MCP) server implementation that provides tools for interacting with Microsoft System Center Operations Manager (SCOM) REST API.

## Overview

This MCP server enables seamless integration with the Microsoft Operations Manager REST API, allowing you to:

- **Authenticate** with SCOM servers
- **Retrieve alert details** and search for alerts
- **Query monitors** with flexible criteria
- **Manage dashboards** (create and retrieve)
- **Handle CSRF tokens** for secure operations (SCOM 2019 UR1+)

## Features

### Supported Operations

- **Authentication**: Network-based authentication with CSRF token support
- **Alerts Management**: Get alert details, retrieve alerts with filtering
- **Monitors**: Query monitors with custom criteria
- **Dashboards**: List and create monitoring dashboards
- **Async/await**: Non-blocking I/O for high performance
- **Error Handling**: Comprehensive error handling and logging

## Prerequisites

- Python 3.11+
- Docker & Docker Compose (for containerized deployment)
- Access to a Microsoft Operations Manager 2019 server or later
- Network connectivity to the SCOM server

## Local Development Setup

### 1. Create Virtual Environment

```bash
python -m venv venv

# On Windows
.\venv\Scripts\activate

# On macOS/Linux
source venv/bin/activate
```

### 2. Install Dependencies

```bash
pip install -r requirements.txt
```

### 3. Run the Server

```bash
python server.py
```

The server will start and await incoming MCP connections over stdin/stdout.

## Docker Deployment

### Build and Run with Docker Compose

```bash
# Start the service
docker-compose up -d

# View logs
docker-compose logs -f mcp-operations-manager

# Stop the service
docker-compose down
```

### Build Docker Image Manually

```bash
docker build -t mcp-operations-manager:latest .
docker run -d \
  --name mcp-operations-manager \
  -e LOG_LEVEL=INFO \
  mcp-operations-manager:latest
```

## Azure Container Apps Deployment

### Prerequisites

- Azure CLI installed and authenticated
- Azure Container Registry (or use Docker Hub)
- Azure Container Apps environment

### Deployment Steps

```bash
# 1. Push image to Azure Container Registry
az acr build --registry <your-registry> --image mcp-operations-manager:latest .

# 2. Create Container App
az containerapp create \
  --resource-group <your-rg> \
  --name mcp-operations-manager \
  --environment <your-aca-environment> \
  --image <your-registry>.azurecr.io/mcp-operations-manager:latest \
  --cpu 1.0 \
  --memory 0.5Gi \
  --environment-variables LOG_LEVEL=INFO

# 3. View logs
az containerapp logs show \
  --resource-group <your-rg> \
  --name mcp-operations-manager
```

## Configuration

### Environment Variables

Create a `.env` file based on `.env.example`:

```bash
cp .env.example .env
```

Available variables:

- `LOG_LEVEL`: Logging level (DEBUG, INFO, WARNING, ERROR)
- `SCOM_BASE_URL`: Base URL of SCOM server
- `SCOM_USERNAME`: Username for authentication
- `SCOM_PASSWORD`: Password for authentication
- `SCOM_AUTH_MODE`: Authentication mode (default: Network)

### Docker Compose Configuration

Edit `docker-compose.yml` to customize:

- Port mappings
- Resource limits
- Environment variables
- Network settings
- Volume mounts

## API Tools

### 1. Authenticate

Authenticate with the SCOM server.

**Parameters:**
- `base_url` (required): Base URL of SCOM server (e.g., `http://scomserver/OperationsManager`)
- `username` (required): Username
- `password` (required): Password
- `auth_mode` (optional): Authentication mode (default: "Network")

**Example:**
```json
{
  "name": "authenticate",
  "arguments": {
    "base_url": "http://scomserver/OperationsManager",
    "username": "domain\\username",
    "password": "password"
  }
}
```

### 2. Get Alert Details

Retrieve details for a specific alert.

**Parameters:**
- `alert_id` (required): Alert ID (GUID)

**Example:**
```json
{
  "name": "get_alert_details",
  "arguments": {
    "alert_id": "6A88FBC1-0EDC-4173-9BB1-30FFEC296672"
  }
}
```

### 3. Get Alerts

Retrieve alerts with optional filtering.

**Parameters:**
- `filter` (optional): Filter criteria (e.g., "SQL")
- `limit` (optional): Maximum results (default: 100)

**Example:**
```json
{
  "name": "get_alerts",
  "arguments": {
    "filter": "SQL",
    "limit": 50
  }
}
```

### 4. Get Monitors

Query monitors with custom criteria.

**Parameters:**
- `criteria` (optional): Search criteria (e.g., "DisplayName LIKE %SQL%")

**Example:**
```json
{
  "name": "get_monitors",
  "arguments": {
    "criteria": "DisplayName LIKE %SQL%"
  }
}
```

### 5. Get Dashboards

List all available dashboards.

**Example:**
```json
{
  "name": "get_dashboards",
  "arguments": {}
}
```

### 6. Create Dashboard

Create a new dashboard.

**Parameters:**
- `name` (required): Dashboard name
- `path` (required): Dashboard path/ID

**Example:**
```json
{
  "name": "create_dashboard",
  "arguments": {
    "name": "TestAPIDashboard",
    "path": "35b6eba3-6202-8738-a47f-16acf476230f"
  }
}
```

## Usage Examples

### PowerShell Example

```powershell
# Authenticate with SCOM
$auth_response = Invoke-MCP -Tool authenticate -Arguments @{
    base_url = "http://scomserver/OperationsManager"
    username = "domain\username"
    password = "password"
}

# Get alert details
$alert_response = Invoke-MCP -Tool get_alert_details -Arguments @{
    alert_id = "6A88FBC1-0EDC-4173-9BB1-30FFEC296672"
}

# Get all SQL-related alerts
$alerts = Invoke-MCP -Tool get_alerts -Arguments @{
    filter = "SQL"
    limit = 100
}
```

### Python Example

```python
import subprocess
import json

def call_mcp_tool(tool_name, arguments):
    """Call MCP tool via stdio"""
    cmd = json.dumps({
        "jsonrpc": "2.0",
        "method": "tools/call",
        "params": {
            "name": tool_name,
            "arguments": arguments
        }
    })
    
    result = subprocess.run(
        ["python", "server.py"],
        input=cmd,
        capture_output=True,
        text=True
    )
    
    return json.loads(result.stdout)

# Usage
auth_result = call_mcp_tool("authenticate", {
    "base_url": "http://scomserver/OperationsManager",
    "username": "domain\\username",
    "password": "password"
})

print(auth_result)
```

## Security Considerations

### CSRF Token Handling

The server automatically handles CSRF tokens for SCOM 2019 UR1 and later:

1. Extracts token from authentication response
2. Includes token in all subsequent requests
3. Manages session and cookies securely

### SSL/TLS Communication

For production deployments:

1. Enable SSL verification in your SCOM server configuration
2. Use HTTPS endpoints instead of HTTP
3. Implement proper certificate management

### Authentication Best Practices

- **Do NOT hardcode credentials** in environment variables in production
- Use Azure Key Vault or similar for secret management
- Implement credential rotation policies
- Use service accounts with minimal required permissions

### Network Security

When deploying to Azure Container Apps:

1. Use virtual network integration
2. Configure network security groups
3. Implement ingress restrictions
4. Use private endpoints if available

## Monitoring and Logging

### Log Levels

- `DEBUG`: Detailed information for troubleshooting
- `INFO`: General informational messages
- `WARNING`: Warning messages for recoverable issues
- `ERROR`: Error messages for failures

### View Logs

**Docker Compose:**
```bash
docker-compose logs -f mcp-operations-manager
```

**Azure Container Apps:**
```bash
az containerapp logs show \
  --resource-group <your-rg> \
  --name mcp-operations-manager
```

### Structured Logging

All logs include:

- Timestamp
- Log level
- Component/module name
- Message
- Stack trace (for errors)

## Troubleshooting

### Authentication Failures

**Issue:** "Authentication failed: 401"

**Solutions:**
- Verify SCOM server URL is accessible
- Check username and password
- Ensure user has appropriate SCOM permissions
- Verify authentication mode (Network/Windows)

### CSRF Token Errors

**Issue:** "CSRF token missing or invalid"

**Solutions:**
- Ensure SCOM 2019 UR1 or later is installed
- Verify token is being extracted from authentication response
- Check that token is included in subsequent requests

### Connection Timeouts

**Issue:** "Connection timeout to SCOM server"

**Solutions:**
- Check network connectivity to SCOM server
- Verify firewall rules allow HTTP/HTTPS traffic
- Check SCOM server is running and responsive
- Increase timeout values if network is slow

### Memory/Resource Issues

**Solutions:**
- Adjust Docker resource limits in `docker-compose.yml`
- Monitor container memory usage
- Implement connection pooling for high-volume scenarios
- Enable request rate limiting if needed

## Development

### Project Structure

```
mcp-server-opsmanager/
├── server.py              # Main server implementation
├── requirements.txt       # Python dependencies
├── Dockerfile            # Docker image definition
├── docker-compose.yml    # Docker Compose configuration
├── .env.example          # Environment variables template
├── README.md             # This file
└── LICENSE               # Apache 2.0 License
```

### Adding New Tools

To add new SCOM API operations:

1. Add method to `OperationsManagerClient` class
2. Create tool definition in `setup_tools()`
3. Add handler in `handle_tool_call()`

### Running Tests

```bash
# Install test dependencies
pip install pytest pytest-asyncio

# Run tests
pytest
```

## Architecture

### Component Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    MCP Client                                │
│              (Claude, Copilot, etc.)                        │
└────────────────────┬────────────────────────────────────────┘
                     │
                     │ MCP Protocol (JSON-RPC)
                     │ stdin/stdout
                     │
┌────────────────────▼────────────────────────────────────────┐
│              MCP Server (server.py)                          │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  Tool Handlers                                       │  │
│  │  - authenticate                                      │  │
│  │  - get_alert_details                                 │  │
│  │  - get_alerts                                        │  │
│  │  - get_monitors                                      │  │
│  │  - get_dashboards                                    │  │
│  │  - create_dashboard                                  │  │
│  └──────────────────────────────────────────────────────┘  │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  OperationsManagerClient                             │  │
│  │  - Authentication & CSRF token handling              │  │
│  │  - HTTP session management                           │  │
│  │  - API method wrappers                               │  │
│  └──────────────────────────────────────────────────────┘  │
└────────────────────┬────────────────────────────────────────┘
                     │
                     │ HTTP(S)
                     │
┌────────────────────▼────────────────────────────────────────┐
│     Microsoft Operations Manager (SCOM)                     │
│     REST API Endpoints                                      │
└─────────────────────────────────────────────────────────────┘
```

## Performance Optimization

### Recommended Settings for Production

**Docker Compose:**
```yaml
deploy:
  resources:
    limits:
      cpus: '2'
      memory: 1024M
    reservations:
      cpus: '1'
      memory: 512M
```

**Azure Container Apps:**
```bash
--cpu 2.0 --memory 1.0Gi
```

### Connection Pooling

The server uses httpx's connection pooling:

- Default: 100 connections
- Threads: 10
- Timeout: 5 seconds per request

### Caching Recommendations

For frequently accessed data:

```python
from functools import lru_cache

@lru_cache(maxsize=128)
async def get_cached_alert(alert_id):
    return await scom_session.get_alert_details(alert_id)
```

## API Reference

### Base URL

```
http://<scom-server>/OperationsManager
```

### Authentication

```
POST /authenticate
Content-Type: application/json
Body: Base64(AuthMode:Username:Password)
```

### Alert Operations

```
GET /data/alertDetails/{alertId}
POST /data/alertDetails
```

### Monitor Operations

```
POST /data/class/monitors
Body: Criteria string (JSON)
```

### Dashboard Operations

```
GET /monitoring/dashboard
POST /monitoring/dashboard
```

## License

Apache 2.0 License - See LICENSE file for details

## Support

For issues, questions, or improvements:

1. Check the Troubleshooting section
2. Review SCOM REST API documentation
3. Check MCP Protocol specification
4. Open an issue in the repository

## References

- [Operations Manager REST API](https://learn.microsoft.com/en-us/rest/api/operationsmanager/)
- [MCP Protocol Specification](https://modelcontextprotocol.io/)
- [Azure Container Apps Documentation](https://docs.microsoft.com/en-us/azure/container-apps/)
- [Docker Documentation](https://docs.docker.com/)
- [System Center Operations Manager](https://docs.microsoft.com/en-us/system-center/scom/)

## Changelog

### Version 1.0.0 (Initial Release)

- Initial MCP server implementation
- Support for core SCOM operations
- Docker and Docker Compose support
- Azure Container Apps deployment guide
- Comprehensive documentation

---

**Last Updated:** February 17, 2026
**Status:** Production Ready
