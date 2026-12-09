# Build the weather MCP server image and load it straight into the kind nodes, so no registry is needed.
# CLUSTER_NAME is your kind cluster: kagent for the POC install, kagent-prod for the production one.
# A Kubernetes 1.37 cluster needs kind v0.32.0 or later here too. Set KIND to use another kind binary.
docker build -t localhost:5001/weather-mcp:0.6.1-mcp1 weather-mcp-image
"${KIND:-kind}" load docker-image localhost:5001/weather-mcp:0.6.1-mcp1 --name "${CLUSTER_NAME:-kagent}"
