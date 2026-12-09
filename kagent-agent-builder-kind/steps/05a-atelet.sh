kubectl create secret generic kagent-rustfs-credentials -n ate-system \
  --from-literal=AWS_ACCESS_KEY_ID=rustfsadmin \
  --from-literal=AWS_SECRET_ACCESS_KEY=rustfsadmin

helm upgrade --install substrate-atelet \
  oci://us-docker.pkg.dev/solo-public/enterprise-substrate-helm/substrate-atelet \
  --version 1.1.0-alpha2-c5e788ef --namespace ate-system --wait --timeout 10m \
  -f yaml/substrate-object-store-values.yaml -f yaml/substrate-atelet-values.yaml
kubectl rollout status daemonset/atelet -n ate-system --timeout=5m
