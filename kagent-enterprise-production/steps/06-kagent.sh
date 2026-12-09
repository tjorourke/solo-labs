kapply create secret generic enterprise-kagent-license -n kagent \
  --from-literal=enterprise-kagent-license-key="$KAGENT_LICENSE_KEY"
kapply create secret generic kagent-anthropic -n kagent \
  --from-literal=ANTHROPIC_API_KEY="$ANTHROPIC_API_KEY"
kubectl label namespace kagent ate.dev/api-access=true --overwrite

helm upgrade --install kagent \
  oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise \
  --version 2026.12.0 --namespace kagent \
  -f yaml/kagent-database-values.yaml -f yaml/kagent-values.yaml
kubectl rollout status deployment/kagent-controller -n kagent --timeout=420s
