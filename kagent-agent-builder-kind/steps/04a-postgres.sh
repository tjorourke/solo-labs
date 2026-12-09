kubectl create namespace postgres
kubectl create secret generic postgres-admin -n postgres \
  --from-literal=password="$(openssl rand -base64 24 | tr -d '/+=')"
kubectl apply -f yaml/postgres.yaml
kubectl rollout status statefulset/postgres -n postgres --timeout=300s
