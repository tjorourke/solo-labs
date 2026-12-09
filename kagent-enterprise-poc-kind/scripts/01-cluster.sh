#!/usr/bin/env bash
# Create the two-node Kubernetes 1.37 kind cluster. Does nothing if it already exists.
set -euo pipefail
source "$(dirname "$0")/env.sh"

if "$KIND" get clusters 2>/dev/null | grep -x "$CLUSTER_NAME" >/dev/null; then
  echo "Cluster $CLUSTER_NAME already exists"
  "$KIND" export kubeconfig --name "$CLUSTER_NAME" >/dev/null
else
  "$KIND" create cluster --name "$CLUSTER_NAME" --config "$LAB_DIR/kind/cluster.yaml"
fi
kubectl wait node --all --for=condition=Ready --timeout=180s
# Default credential mode needs both certificate APIs at certificates.k8s.io/v1.
kubectl api-resources --api-group=certificates.k8s.io
kubectl api-resources --api-group=certificates.k8s.io | grep podcertificaterequests >/dev/null \
  || { echo "This cluster does not serve PodCertificateRequest. Use the production lab instead."; exit 1; }
