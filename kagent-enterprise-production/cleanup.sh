#!/usr/bin/env bash
# Stop the UI forward and delete the kind cluster, with the in-cluster PostgreSQL in it.
set -euo pipefail
cd "$(dirname "$0")"
source steps/env.sh
[ -f run/ui-forward.pid ] && kill "$(cat run/ui-forward.pid)" 2>/dev/null || true
kind delete cluster --name "$CLUSTER_NAME"
rm -rf run kubeconfig certs
echo "Removed cluster $CLUSTER_NAME and the certs/ folder"
