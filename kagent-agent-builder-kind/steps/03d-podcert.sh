helm upgrade --install substrate-podcert \
  oci://us-docker.pkg.dev/solo-public/enterprise-substrate-helm/substrate-podcert \
  --version 1.1.0-alpha2-c5e788ef --namespace podcertificate-controller-system \
  --wait --timeout 5m -f yaml/podcert-values.yaml
