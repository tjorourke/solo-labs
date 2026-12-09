# The agentgateway licence goes in a Secret, not in the Helm values, so it is not stored in the
# release. The name and key below are the substrate chart's defaults for global.licensing.
kapply create secret generic enterprise-agentgateway-license -n ate-system \
  --from-literal=enterprise-agentgateway-license-key="$AGENTGATEWAY_LICENSE_KEY"

helm upgrade --install substrate \
  oci://us-docker.pkg.dev/solo-public/enterprise-substrate-helm/substrate \
  --version 1.1.0-alpha2-c5e788ef --namespace ate-system --wait --timeout 10m \
  -f yaml/substrate-database-values.yaml -f yaml/substrate-object-store-values.yaml \
  -f yaml/substrate-values.yaml
