# MCP Operations Manager Server - Project Overview

A complete, production-ready MCP Server implementation for Microsoft Operations Manager (SCOM) with full Docker and Azure Container Apps support.

## Project Structure

```
mcp-server-opsmanager/
├── server.py                          # Main MCP server application
├── requirements.txt                   # Python dependencies
├── Dockerfile                         # Multi-stage Docker image
├── docker-compose.yml                 # Production Docker Compose
├── docker-compose.dev.yml             # Development Docker Compose
├── deploy-to-aca.sh                   # Bash deployment script for ACA
├── deploy-to-aca.ps1                  # PowerShell deployment script for ACA
├── .env.example                       # Environment variables template
├── .dockerignore                      # Docker ignore patterns
├── .gitignore                         # Git ignore patterns
├── LICENSE                            # Apache 2.0 License
├── README.md                          # Complete documentation
├── QUICKSTART.md                      # Quick start guide
├── DEPLOYMENT.md                      # Azure deployment guide
├── TROUBLESHOOTING.md                 # Troubleshooting guide
├── CONFIG_EXAMPLES.md                 # Configuration examples
├── tests/
│   ├── __init__.py                    # Test package marker
│   ├── conftest.py                    # Pytest configuration & fixtures
│   └── test_server.py                 # Unit tests
└── .github/
    └── workflows/
        └── deploy.yml                 # GitHub Actions CI/CD workflow
```

## What's Included

### Core Application
- **server.py** - Full MCP server with 6 tools for SCOM operations
- Async/await support for non-blocking I/O
- CSRF token handling for SCOM 2019 UR1+
- Comprehensive error handling and logging

### Tools Provided
1. **authenticate** - Authenticate with SCOM server
2. **get_alert_details** - Retrieve specific alert details
3. **get_alerts** - Search and filter alerts
4. **get_monitors** - Query monitors with criteria
5. **get_dashboards** - List available dashboards
6. **create_dashboard** - Create new dashboards

### Containerization
- **Dockerfile** - Multi-stage build for optimization
- **docker-compose.yml** - Production deployment
- **docker-compose.dev.yml** - Development with live code reload
- **.dockerignore** - Optimized Docker builds

### Azure Deployment
- **deploy-to-aca.sh** - Automated Bash deployment script
- **deploy-to-aca.ps1** - Automated PowerShell deployment script
- **DEPLOYMENT.md** - Complete deployment guide
- **.github/workflows/deploy.yml** - CI/CD pipeline
- Support for Azure Key Vault integration

### Documentation
- **README.md** - Comprehensive documentation (20+ pages)
- **QUICKSTART.md** - Get started in 5-15 minutes
- **DEPLOYMENT.md** - Azure deployment procedures
- **TROUBLESHOOTING.md** - Problem diagnosis and solutions
- **CONFIG_EXAMPLES.md** - Configuration scenarios
- **LICENSE** - Apache 2.0 license

### Testing
- **tests/test_server.py** - Unit tests with pytest
- **tests/conftest.py** - Test fixtures and configuration
- Test coverage for:
  - Client initialization
  - Authentication flow
  - Tool handlers
  - Input validation
  - Error handling

### Configuration
- **.env.example** - Environment variable template
- Multi-environment support (dev, staging, prod)
- Docker Compose overrides for customization
- GitHub Actions secrets template

## Quick Start

### Local Development (5 minutes)
```bash
python -m venv venv
source venv/bin/activate  # or: venv\Scripts\activate (Windows)
pip install -r requirements.txt
python server.py
```

### Docker (10 minutes)
```bash
docker-compose up -d
docker-compose logs -f
```

### Azure Container Apps (15-20 minutes)
```bash
# Linux/macOS
chmod +x deploy-to-aca.sh
./deploy-to-aca.sh

# Windows PowerShell
.\deploy-to-aca.ps1
```

## Key Features

✅ **Production Ready**
- Error handling and logging
- Health checks and monitoring
- Resource limits and scaling
- Security best practices

✅ **Easy Deployment**
- Docker Compose for local/staging
- Automated ACA deployment scripts
- GitHub Actions CI/CD pipeline
- Environment-based configuration

✅ **Comprehensive Documentation**
- 20+ page README with detailed examples
- Quick start guide for getting started fast
- Deployment guide for Azure
- Troubleshooting guide for common issues
- Configuration examples for different scenarios

✅ **Well-Tested**
- Unit tests with pytest
- Mock fixtures for testing
- Test configuration management
- Input validation tests

✅ **Secure**
- CSRF token handling
- Secure credential management
- Network isolation options
- Azure Key Vault integration support

✅ **Scalable**
- Auto-scaling configuration
- Connection pooling
- Resource limits
- Load balancing ready

## Technology Stack

- **Language:** Python 3.11+
- **MCP SDK:** mcp (latest version)
- **HTTP Client:** httpx (async)
- **Container:** Docker & Docker Compose
- **Cloud:** Azure Container Apps
- **Testing:** pytest, pytest-asyncio
- **CI/CD:** GitHub Actions

## Deployment Options

### Option 1: Local Python
- Best for: Development and testing
- Time: 5 minutes
- Requirements: Python 3.11+, pip

### Option 2: Docker Compose
- Best for: Development and staging
- Time: 10 minutes
- Requirements: Docker, Docker Compose

### Option 3: Azure Container Apps
- Best for: Production
- Time: 15-20 minutes
- Requirements: Azure CLI, Azure subscription

## API Endpoints Supported

Based on Microsoft Operations Manager REST API:

- **Authentication**: `/authenticate`
- **Alert Details**: `/data/alertDetails/{alertId}`
- **Alerts**: `/data/alertDetails`
- **Monitors**: `/data/class/monitors`
- **Dashboards**: `/monitoring/dashboard`

## Configuration

### Environment Variables

```
LOG_LEVEL=INFO
SCOM_BASE_URL=http://scom-server/OperationsManager
SCOM_USERNAME=domain\username
SCOM_PASSWORD=password
SCOM_AUTH_MODE=Network
```

### Docker Compose Customization

- Ports: Change via `ports` configuration
- Resources: Adjust in `deploy.resources.limits`
- Networks: Create isolated networks
- Volumes: Mount additional data

### Azure Container Apps

- CPU/Memory: Configure based on workload
- Scaling: Set min/max replicas
- Secrets: Use Azure Key Vault
- VNet: Private network integration

## Security Features

✅ **Credential Management**
- Support for environment variables
- Azure Key Vault integration
- Encrypted secrets handling

✅ **Network Security**
- VNet integration for Azure
- Network policies support
- Firewall configuration

✅ **Authentication**
- SCOM authentication support
- CSRF token handling
- Session management

✅ **Logging & Monitoring**
- Structured logging
- Error tracking
- Performance monitoring

## Monitoring & Logging

### Log Levels
- DEBUG: Detailed troubleshooting
- INFO: General operations
- WARNING: Potential issues
- ERROR: Failures

### Azure Container Apps
```bash
# View logs
az containerapp logs show -g <rg> -n <app-name> --tail 50

# Stream logs
az containerapp logs show -g <rg> -n <app-name> --follow

# Check status
az containerapp show -g <rg> -n <app-name> --query properties.provisioningState
```

## Next Steps

1. **Read documentation**: Start with [README.md](README.md)
2. **Try quick start**: Follow [QUICKSTART.md](QUICKSTART.md)
3. **Deploy to production**: Use [DEPLOYMENT.md](DEPLOYMENT.md)
4. **Troubleshoot issues**: Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
5. **Customize**: Review [CONFIG_EXAMPLES.md](CONFIG_EXAMPLES.md)

## File Size Reference

```
server.py                           ~15 KB
requirements.txt                    ~100 B
Dockerfile                          ~1 KB
docker-compose.yml                  ~1 KB
docker-compose.dev.yml              ~1 KB
deploy-to-aca.sh                    ~8 KB
deploy-to-aca.ps1                   ~10 KB
README.md                           ~30 KB
DEPLOYMENT.md                       ~15 KB
QUICKSTART.md                       ~10 KB
TROUBLESHOOTING.md                  ~20 KB
CONFIG_EXAMPLES.md                  ~15 KB
tests/test_server.py                ~5 KB
tests/conftest.py                   ~3 KB
.github/workflows/deploy.yml        ~5 KB

Total: ~150 KB (very lightweight)
```

## Development Workflow

### Local Development
```bash
# activate venv
source venv/bin/activate

# install dependencies
pip install -r requirements.txt

# run server
python server.py

# run tests
pytest tests/ -v
```

### Docker Development
```bash
# build image
docker-compose build

# run container
docker-compose -f docker-compose.dev.yml up -d

# view logs
docker-compose logs -f

# stop container
docker-compose down
```

### Production Deployment
```bash
# deploy to ACA
./deploy-to-aca.sh   # or .ps1 on Windows

# monitor logs
az containerapp logs show -g <rg> -n <app-name> --follow
```

## Support & Resources

### Included Documentation
- Quickstart guide
- Complete API documentation
- Deployment procedures
- Configuration examples
- Troubleshooting guide
- GitHub Actions setup

### External Resources
- [Operations Manager REST API](https://learn.microsoft.com/en-us/rest/api/operationsmanager/)
- [MCP Protocol](https://modelcontextprotocol.io/)
- [Azure Container Apps](https://docs.microsoft.com/en-us/azure/container-apps/)
- [Docker Documentation](https://docs.docker.com/)

## Performance Characteristics

- **Startup Time**: ~2-3 seconds
- **Memory Usage**: ~50-100 MB (at rest)
- **CPU Usage**: Minimal (depends on API calls)
- **HTTP Response Time**: <500ms (depends on SCOM server)
- **Concurrent Connections**: Support for multiple concurrent clients

## License

Apache 2.0 - See LICENSE file for details

---

**Ready to get started?** See [QUICKSTART.md](QUICKSTART.md)

**Need help?** Check [TROUBLESHOOTING.md](TROUBLESHOOTING.md)

**Want to deploy to Azure?** Follow [DEPLOYMENT.md](DEPLOYMENT.md)

**Need detailed info?** Read [README.md](README.md)
