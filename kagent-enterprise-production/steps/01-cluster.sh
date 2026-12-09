if kind get clusters 2>/dev/null | grep -x "$CLUSTER_NAME" >/dev/null; then
  echo "Cluster $CLUSTER_NAME already exists"
  kind export kubeconfig --name "$CLUSTER_NAME" >/dev/null
else
  kind create cluster --name "$CLUSTER_NAME" --config kind/cluster.yaml
fi
