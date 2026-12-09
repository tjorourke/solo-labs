kapply create namespace postgres
# The admin password is generated once and stays in the cluster.
kubectl get secret postgres-admin -n postgres >/dev/null 2>&1 || \
  kubectl create secret generic postgres-admin -n postgres \
    --from-literal=password="$(openssl rand -base64 24 | tr -d '/+=')"
kubectl apply -f yaml/postgres.yaml
kubectl rollout status statefulset/postgres -n postgres --timeout=300s
