kubectl apply -f seed/00-weather-mcp-server.yaml
kubectl rollout status deployment/weather-mcp -n weather-mcp --timeout=180s
