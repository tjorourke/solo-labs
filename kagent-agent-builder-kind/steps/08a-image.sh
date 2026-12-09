docker build -t localhost:5001/weather-mcp:0.6.1-mcp1 weather-mcp-image
docker push localhost:5001/weather-mcp:0.6.1-mcp1
curl -s http://localhost:5001/v2/weather-mcp/tags/list
