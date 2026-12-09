helm upgrade --install kagent-crds \
  oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise-crds \
  --version 2026.12.0 --namespace kagent --create-namespace --wait

helm upgrade --install substrate-crds \
  oci://us-docker.pkg.dev/solo-public/enterprise-substrate-helm/substrate-crds \
  --version 1.1.0-alpha2-c5e788ef --namespace ate-system --create-namespace --wait
