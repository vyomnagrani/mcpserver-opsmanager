#!/usr/bin/env python3
"""
MCP Server for Microsoft Operations Manager (SCOM)
Provides tools for interacting with SCOM REST API endpoints
"""

import json
import logging
import base64
from typing import Any, Optional
from urllib.parse import urljoin
import httpx

from mcp.server import Server
from mcp.types import TextContent, Tool
import mcp.types as types

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# MCP Server initialization
server = Server("mcp-operations-manager")

# Global HTTP client and session
http_client = None
scom_session = None


class OperationsManagerClient:
    """Client for interacting with Operations Manager REST API"""
    
    def __init__(self, base_url: str, username: str, password: str, auth_mode: str = "Network"):
        """
        Initialize Operations Manager client
        
        Args:
            base_url: Base URL of SCOM server (e.g., http://scomserver/OperationsManager)
            username: Username for authentication
            password: Password for authentication
            auth_mode: Authentication mode (default: "Network")
        """
        self.base_url = base_url.rstrip('/')
        self.username = username
        self.password = password
        self.auth_mode = auth_mode
        self.csrf_token = None
        self.session = None
        
    async def authenticate(self) -> bool:
        """Authenticate with the SCOM server and retrieve CSRF token"""
        try:
            # Prepare authentication
            auth_string = f"({self.auth_mode}):{self.username}:{self.password}"
            auth_bytes = auth_string.encode('utf-8')
            encoded_auth = base64.b64encode(auth_bytes).decode('utf-8')
            json_body = json.dumps(encoded_auth)
            
            headers = {
                'Content-Type': 'application/json; charset=utf-8',
                'Accept': 'application/json'
            }
            
            # Create session with cookies
            async with httpx.AsyncClient(verify=False) as client:
                response = await client.post(
                    f"{self.base_url}/authenticate",
                    headers=headers,
                    content=json_body
                )
                
                if response.status_code not in (200, 302):
                    logger.error(f"Authentication failed: {response.status_code}")
                    return False
                
                # Extract CSRF token from cookies
                cookies = response.cookies
                if 'SCOM-CSRF-TOKEN' in cookies:
                    self.csrf_token = cookies['SCOM-CSRF-TOKEN']
                    logger.info("CSRF token retrieved successfully")
                
                # Store cookies for future requests
                self.session = httpx.AsyncClient(
                    verify=False,
                    cookies=cookies,
                    headers={
                        'Content-Type': 'application/json; charset=utf-8',
                        'Accept': 'application/json',
                        'SCOM-CSRF-TOKEN': self.csrf_token or ''
                    }
                )
                
                return True
                
        except Exception as e:
            logger.error(f"Authentication error: {str(e)}")
            return False
    
    async def get_alert_details(self, alert_id: str) -> dict:
        """Get details for a specific alert"""
        if not self.session:
            raise RuntimeError("Not authenticated. Call authenticate() first.")
        
        try:
            response = await self.session.get(
                f"{self.base_url}/data/alertDetails/{alert_id}"
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Error fetching alert details: {str(e)}")
            raise
    
    async def get_alerts(self, limit: int = 100, **filters) -> dict:
        """Get alerts with optional filtering criteria"""
        if not self.session:
            raise RuntimeError("Not authenticated. Call authenticate() first.")
        
        try:
            # Build criteria query
            criteria_parts = []
            for key, value in filters.items():
                criteria_parts.append(f"DisplayName LIKE '%{value}%'")
            
            criteria = " AND ".join(criteria_parts) if criteria_parts else "*"
            
            response = await self.session.post(
                f"{self.base_url}/data/alertDetails",
                content=json.dumps(criteria)
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Error fetching alerts: {str(e)}")
            raise
    
    async def get_monitors(self, criteria: str = "") -> dict:
        """Get monitors matching specified criteria"""
        if not self.session:
            raise RuntimeError("Not authenticated. Call authenticate() first.")
        
        try:
            response = await self.session.post(
                f"{self.base_url}/data/class/monitors",
                content=json.dumps(criteria)
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Error fetching monitors: {str(e)}")
            raise
    
    async def get_dashboards(self) -> dict:
        """Get all available dashboards"""
        if not self.session:
            raise RuntimeError("Not authenticated. Call authenticate() first.")
        
        try:
            response = await self.session.get(
                f"{self.base_url}/monitoring/dashboard"
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Error fetching dashboards: {str(e)}")
            raise
    
    async def create_dashboard(self, name: str, path: str) -> dict:
        """Create a new dashboard"""
        if not self.session:
            raise RuntimeError("Not authenticated. Call authenticate() first.")
        
        try:
            body = {
                "refreshing": False,
                "Name": name,
                "path": path
            }
            response = await self.session.post(
                f"{self.base_url}/monitoring/dashboard",
                content=json.dumps(body)
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            logger.error(f"Error creating dashboard: {str(e)}")
            raise
    
    async def close(self):
        """Close the SCOM session"""
        if self.session:
            await self.session.aclose()


# Tool definitions
async def setup_tools():
    """Register all available tools"""
    
    tools = [
        {
            "name": "authenticate",
            "description": "Authenticate with the SCOM server",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "base_url": {
                        "type": "string",
                        "description": "Base URL of SCOM server (e.g., http://scomserver/OperationsManager)"
                    },
                    "username": {
                        "type": "string",
                        "description": "Username for authentication"
                    },
                    "password": {
                        "type": "string",
                        "description": "Password for authentication"
                    },
                    "auth_mode": {
                        "type": "string",
                        "description": "Authentication mode (default: Network)",
                        "default": "Network"
                    }
                },
                "required": ["base_url", "username", "password"]
            }
        },
        {
            "name": "get_alert_details",
            "description": "Get details for a specific alert",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "alert_id": {
                        "type": "string",
                        "description": "The ID of the alert to retrieve"
                    }
                },
                "required": ["alert_id"]
            }
        },
        {
            "name": "get_alerts",
            "description": "Get alerts with optional filtering",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "filter": {
                        "type": "string",
                        "description": "Optional filter criteria (e.g., 'SQL' to find SQL-related alerts)"
                    },
                    "limit": {
                        "type": "integer",
                        "description": "Maximum number of alerts to return",
                        "default": 100
                    }
                }
            }
        },
        {
            "name": "get_monitors",
            "description": "Get monitors matching specified criteria",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "criteria": {
                        "type": "string",
                        "description": "Search criteria (e.g., 'DisplayName LIKE %SQL%')"
                    }
                }
            }
        },
        {
            "name": "get_dashboards",
            "description": "Get all available dashboards",
            "inputSchema": {
                "type": "object",
                "properties": {}
            }
        },
        {
            "name": "create_dashboard",
            "description": "Create a new dashboard",
            "inputSchema": {
                "type": "object",
                "properties": {
                    "name": {
                        "type": "string",
                        "description": "Name of the dashboard"
                    },
                    "path": {
                        "type": "string",
                        "description": "Path/ID for the dashboard"
                    }
                },
                "required": ["name", "path"]
            }
        }
    ]
    
    for tool in tools:
        server.register_tool(tool)


@server.call_tool()
async def handle_tool_call(name: str, arguments: dict) -> str:
    """Handle tool invocations"""
    global scom_session
    
    try:
        if name == "authenticate":
            scom_session = OperationsManagerClient(
                base_url=arguments["base_url"],
                username=arguments["username"],
                password=arguments["password"],
                auth_mode=arguments.get("auth_mode", "Network")
            )
            
            if await scom_session.authenticate():
                return json.dumps({
                    "status": "authenticated",
                    "message": "Successfully authenticated with SCOM server"
                })
            else:
                return json.dumps({
                    "status": "error",
                    "message": "Authentication failed"
                })
        
        elif name == "get_alert_details":
            if not scom_session:
                return json.dumps({"error": "Not authenticated. Call authenticate first."})
            
            result = await scom_session.get_alert_details(arguments["alert_id"])
            return json.dumps(result)
        
        elif name == "get_alerts":
            if not scom_session:
                return json.dumps({"error": "Not authenticated. Call authenticate first."})
            
            filters = {}
            if "filter" in arguments:
                filters["displayname"] = arguments["filter"]
            
            result = await scom_session.get_alerts(
                limit=arguments.get("limit", 100),
                **filters
            )
            return json.dumps(result)
        
        elif name == "get_monitors":
            if not scom_session:
                return json.dumps({"error": "Not authenticated. Call authenticate first."})
            
            criteria = arguments.get("criteria", "")
            result = await scom_session.get_monitors(criteria)
            return json.dumps(result)
        
        elif name == "get_dashboards":
            if not scom_session:
                return json.dumps({"error": "Not authenticated. Call authenticate first."})
            
            result = await scom_session.get_dashboards()
            return json.dumps(result)
        
        elif name == "create_dashboard":
            if not scom_session:
                return json.dumps({"error": "Not authenticated. Call authenticate first."})
            
            result = await scom_session.create_dashboard(
                name=arguments["name"],
                path=arguments["path"]
            )
            return json.dumps(result)
        
        else:
            return json.dumps({"error": f"Unknown tool: {name}"})
    
    except Exception as e:
        logger.error(f"Tool call error: {str(e)}")
        return json.dumps({"error": str(e)})


async def main():
    """Main server loop"""
    await setup_tools()
    
    async with httpx.AsyncClient() as client:
        await server.run_stdio()


if __name__ == "__main__":
    import asyncio
    asyncio.run(main())
