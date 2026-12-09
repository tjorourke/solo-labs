kubectl apply -f seed/50-templates.yaml -f seed/60-agents.yaml
kubectl wait agent/weather-agent -n kagent --for=condition=Ready --timeout=300s
kubectl get agenttemplates,agents -n kagent
