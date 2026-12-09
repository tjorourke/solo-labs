#!/usr/bin/env bash
# Check the issuer from the laptop and the cluster, the Helm values and the controller pods.
# The browser sign-in (step 4 on the lab page) is a manual check.
set -euo pipefail
source "$(dirname "$0")/env.sh"
fail=0

echo "== Issuer from your laptop"
got=$(curl -s "$ISSUER/.well-known/openid-configuration" | jq -r .issuer 2>/dev/null || true)
echo "${got:-no answer}"
[ "$got" = "$ISSUER" ] || { echo "FAIL issuer does not answer on $ISSUER. Run scripts/01-keycloak.sh"; fail=1; }

echo "== Issuer from inside the cluster"
kubectl delete pod dnscheck --ignore-not-found >/dev/null
kubectl run dnscheck --restart=Never --image=curlimages/curl -- -s "$ISSUER/.well-known/openid-configuration" >/dev/null
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/dnscheck --timeout=90s >/dev/null || true
got=$(kubectl logs dnscheck 2>/dev/null | jq -r .issuer 2>/dev/null || true)
kubectl delete pod dnscheck >/dev/null
echo "${got:-no answer}"
[ "$got" = "$ISSUER" ] || { echo "FAIL the cluster cannot reach $ISSUER. Run scripts/02-dns.sh"; fail=1; }

echo "== Helm values"
vals=$(helm get values kagent -n kagent -o json)
jq '{issuer: .enterprise.oidc.issuer, secretRef: .enterprise.oidc.secretRef, groupsClaim: .enterprise.rbac.groupsClaim, uiClientId: .enterprise.ui.frontend.oidc.clientId}' <<<"$vals"
[ "$(jq -r .enterprise.oidc.issuer <<<"$vals")" = "$ISSUER" ] || { echo "FAIL the release does not use $ISSUER. Run scripts/03-connect.sh"; fail=1; }

echo "== Controller pods"
pods=$(kubectl get pods -n kagent -l app.kubernetes.io/component=controller \
  -o jsonpath='{range .items[*]}{.metadata.name}{": "}{.spec.containers[*].name}{"\n"}{end}')
echo "$pods"
grep -q '\bidp\b' <<<"$pods" && { echo "FAIL a controller pod still runs the bundled idp container"; fail=1; }

echo "== UI"
code=$(curl -s -o /dev/null -w '%{http_code}' "$UI_URL/" || true)
echo "$UI_URL/ returned $code"
[ "$code" = 200 ] || { echo "FAIL UI did not answer. Run the POC lab's scripts/03-ui.sh"; fail=1; }

[ $fail = 0 ] && echo "PASS: kagent uses Keycloak at $ISSUER. Now sign in at $UI_URL as matt and open /profile." || exit 1
