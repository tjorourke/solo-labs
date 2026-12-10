#!/usr/bin/env bash
# Skip ahead: creates what steps 2 and 3 of the page build in the UI (the weather-mcp
# RemoteMCPServer, the weather-template AgentTemplate and weather-agent), plus
# k8s-readonly-template, after running both step 1 terminal steps itself. Safe to run again.
#
#   export KUBECONFIG=<the install lab's kubeconfig>   # for example ../kagent-enterprise-poc-kind/kubeconfig
#   ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"
command -v kubectl >/dev/null || { echo "kubectl is not on PATH"; exit 1; }
kubectl get deployment kagent-controller -n kagent >/dev/null || { echo "No kagent install in this cluster. Do an install lab first."; exit 1; }
source steps/01-weather-mcp.sh
source steps/02-worker-pool.sh
kubectl apply -f seed/20-tools.yaml
kubectl wait remotemcpserver/weather-mcp -n kagent --for=condition=Accepted --timeout=120s
kubectl apply -f seed/50-templates.yaml -f seed/60-agents.yaml
kubectl wait agent/weather-agent -n kagent --for=condition=Ready --timeout=300s
kubectl get remotemcpservers,agenttemplates,agents -n kagent
