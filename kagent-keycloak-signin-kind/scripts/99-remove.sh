#!/usr/bin/env bash
# Put kagent back on the bundled identity provider, then remove Keycloak and the DNS rewrite.
# The bundled provider page says an empty enterprise.oidc.issuer restores it:
# https://docs.solo.io/kagent/latest/security/idp/bundled/
set -euo pipefail
source "$(dirname "$0")/env.sh"

# Chart defaults from `helm show values` for 2026.12.0. groupsClaim goes back to Groups,
# the claim the bundled provider's tokens carry.
helm upgrade kagent oci://us-docker.pkg.dev/solo-public/kagent-enterprise-helm/charts/kagent-enterprise \
  --version "$(helm get metadata kagent -n kagent -o json | jq -r .version)" \
  --namespace kagent --reuse-values \
  --set enterprise.oidc.issuer="" \
  --set enterprise.oidc.secretRef=kagent-enterprise-oidc-secret \
  --set enterprise.rbac.groupsClaim=Groups
kubectl rollout status deployment/kagent-controller -n kagent --timeout=300s
kubectl rollout status deployment/kagent-ui -n kagent --timeout=300s
# Wait until every controller pod runs the bundled idp container again.
for _ in $(seq 1 60); do
  kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
    -o jsonpath='{range .items[*]}{.spec.containers[*].name}{"\n"}{end}' | grep -vqw idp || break
  sleep 3
done
kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
  -o jsonpath='{range .items[*]}{.metadata.name}{": "}{.spec.containers[*].name}{"\n"}{end}'
kubectl -n kagent delete secret kagent-oidc-secret --ignore-not-found

pidfile="$LAB_DIR/run/keycloak-forward.pid"
[ -f "$pidfile" ] && kill "$(cat "$pidfile")" 2>/dev/null || true
rm -f "$pidfile"
kubectl delete namespace keycloak --ignore-not-found

corefile=$(kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}')
if grep -qF "rewrite name keycloak.localtest.me" <<<"$corefile"; then
  grep -vF "rewrite name keycloak.localtest.me" <<<"$corefile" > "$LAB_DIR/run/Corefile"
  kubectl -n kube-system create cm coredns --from-file=Corefile="$LAB_DIR/run/Corefile" \
    --dry-run=client -o yaml | kubectl -n kube-system apply -f -
  kubectl -n kube-system rollout restart deploy/coredns
  kubectl -n kube-system rollout status deploy/coredns --timeout=90s
fi
# The upgrade replaced the UI pod, which ends a port-forward to it. See ui_forward_check in env.sh.
ui_forward_check
echo "Removed Keycloak. kagent is back on the bundled identity provider."
