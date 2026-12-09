#!/usr/bin/env bash
# Run Keycloak in the cluster with the kagent realm, and forward it to your laptop. Safe to run again.
set -euo pipefail
source "$(dirname "$0")/env.sh"

kubectl create namespace keycloak --dry-run=client -o yaml | kubectl apply -f -
# Keycloak fills the ${...} placeholders in the realm file from these variables at import.
kubectl -n keycloak create secret generic keycloak-demo \
  --from-literal=KC_BOOTSTRAP_ADMIN_USERNAME=admin \
  --from-literal=KC_BOOTSTRAP_ADMIN_PASSWORD="$KC_ADMIN_PASSWORD" \
  --from-literal=TOM_PASSWORD="$TOM_PASSWORD" \
  --from-literal=MATT_PASSWORD="$MATT_PASSWORD" \
  --from-literal=KAGENT_OIDC_CLIENT_SECRET="$KAGENT_OIDC_CLIENT_SECRET" \
  --from-literal=UI_URL="$UI_URL" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl -n keycloak create configmap keycloak-realm \
  --from-file=realm-kagent.json="$LAB_DIR/keycloak/realm-kagent.json" \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f "$LAB_DIR/keycloak/keycloak.yaml"
kubectl -n keycloak rollout status statefulset/keycloak --timeout=400s

# The Service has no node port, so forward it. keycloak.localtest.me resolves to 127.0.0.1,
# so the browser reaches Keycloak on the same address the controller uses.
pidfile="$LAB_DIR/run/keycloak-forward.pid"
if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
  echo "Keycloak forward already running (pid $(cat "$pidfile"))"
else
  nohup kubectl port-forward -n keycloak --address 127.0.0.1 service/keycloak "${KEYCLOAK_PORT}:${KEYCLOAK_PORT}" \
    > "$LAB_DIR/run/keycloak-forward.log" 2>&1 &
  echo $! > "$pidfile"
  sleep 3
fi
curl -s "$ISSUER/.well-known/openid-configuration" | jq -r .issuer
