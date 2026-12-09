kubectl apply -f seed/20-tools.yaml
kubectl wait remotemcpserver/weather-mcp -n kagent --for=condition=Accepted --timeout=120s
kubectl get remotemcpservers -n kagent
