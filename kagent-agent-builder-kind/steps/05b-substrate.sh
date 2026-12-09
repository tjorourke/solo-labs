LIC=$(mktemp) && chmod 600 "$LIC"
printf 'global:\n  licensing:\n    licenseKey: "%s"\n' "$AGENTGATEWAY_LICENSE_KEY" > "$LIC"

helm upgrade --install substrate \
  oci://us-docker.pkg.dev/solo-public/enterprise-substrate-helm/substrate \
  --version 1.1.0-alpha2-c5e788ef --namespace ate-system --wait --timeout 10m \
  -f yaml/substrate-database-values.yaml -f yaml/substrate-object-store-values.yaml \
  -f yaml/substrate-values.yaml -f "$LIC"
rm -f "$LIC"
