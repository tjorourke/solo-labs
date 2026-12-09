#!/usr/bin/env bash
# Seed the objects the Agent Builder lab uses on a finished kagent install: the weather MCP
# server, its RemoteMCPServer, two AgentTemplates and weather-agent. Safe to run again.
#
#   export KUBECONFIG=<the install lab's kubeconfig>   # for example ../kagent-enterprise-poc-kind/kubeconfig
#   export CLUSTER_NAME=kagent                         # kagent-prod for the production install
#   ./setup.sh
set -euo pipefail
cd "$(dirname "$0")"
for b in docker "${KIND:-kind}" kubectl; do command -v "$b" >/dev/null || { echo "$b is not on PATH"; exit 1; }; done
kubectl get deployment kagent-controller -n kagent >/dev/null || { echo "No kagent install in this cluster. Do an install lab first."; exit 1; }
for s in 01-image 02-weather-mcp 03-tools 04-templates-agent; do echo; echo "==> $s"; source "steps/$s.sh"; done
