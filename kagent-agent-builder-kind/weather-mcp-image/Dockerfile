# isdaniel/mcp_weather_server 0.6.1 (Open-Meteo, no API key) with the MCP SDK pinned below 2.0.
# The published image dog830228/mcp_weather_server:0.6.1 pulls mcp 2.x and fails at import
# ("cannot import name 'McpError' from 'mcp'").
FROM python:3.12-slim
RUN pip install --no-cache-dir "mcp_weather_server==0.6.1" "mcp>=1.25,<2" starlette uvicorn
USER 65532
EXPOSE 8080
ENTRYPOINT ["python", "-m", "mcp_weather_server", "--mode", "streamable-http", "--host", "0.0.0.0", "--port", "8080", "--stateless"]
