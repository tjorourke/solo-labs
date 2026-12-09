#!/usr/bin/env bash
# Point kagent at Keycloak with the helm upgrade from the Keycloak guide, Step 4:
# https://docs.solo.io/kagent/latest/security/idp/keycloak/
set -euo pipefail
source "$(dirname "$0")/env.sh"

# The controller client secret, under the key that enterprise.oidc.secretRef reads.
kubectl -n kagent create secret generic kagent-oidc-secret \
  --from-literal=clientSecret="$KAGENT_OIDC_CLIENT_SECRET" \
  --dry-run=client -o yaml | kubectl apply -f -

# --reuse-values keeps everything the release was installed with, licence keys included.
helm upgrade kagent oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise \
  --version "$(helm get metadata kagent -n kagent -o json | jq -r .version)" \
  --namespace kagent --reuse-values \
  -f "$LAB_DIR/yaml/kagent-oidc-values.yaml"
kubectl rollout status deployment/kagent-controller -n kagent --timeout=300s
kubectl rollout status deployment/kagent-ui -n kagent --timeout=300s

# Wait for the old controller pods, which still run the bundled idp container, to go.
for _ in $(seq 1 60); do
  kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
    -o jsonpath='{.items[*].spec.containers[*].name}' | grep -qw idp || break
  sleep 3
done
# Each controller pod should now run only the controller container, without the bundled idp.
kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
  -o jsonpath='{range .items[*]}{.metadata.name}{": "}{.spec.containers[*].name}{"\n"}{end}'

# The upgrade replaces the UI pod, which ends a port-forward to it. See ui_forward_check in env.sh.
ui_forward_check
