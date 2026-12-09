#!/usr/bin/env bash
# Lab only: make keycloak.localtest.me resolve to the Keycloak Service inside the cluster,
# so the controller sees the same issuer as your browser. Safe to run again.
set -euo pipefail
source "$(dirname "$0")/env.sh"

rule="    rewrite name keycloak.localtest.me keycloak.keycloak.svc.cluster.local"
corefile=$(kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}')
if grep -qF "rewrite name keycloak.localtest.me" <<<"$corefile"; then
  echo "CoreDNS rewrite already in place"
else
  awk -v rule="$rule" '/^    ready$/{print; print rule; next} 1' <<<"$corefile" > "$LAB_DIR/run/Corefile"
  grep -qF "rewrite name keycloak.localtest.me" "$LAB_DIR/run/Corefile" \
    || { echo "Could not find the 'ready' line in the Corefile. Add the rewrite by hand."; exit 1; }
  kubectl -n kube-system create cm coredns --from-file=Corefile="$LAB_DIR/run/Corefile" \
    --dry-run=client -o yaml | kubectl -n kube-system apply -f -
  kubectl -n kube-system rollout restart deploy/coredns
  kubectl -n kube-system rollout status deploy/coredns --timeout=90s
fi

# Ask for the issuer from inside the cluster.
kubectl delete pod dnscheck --ignore-not-found >/dev/null
kubectl run dnscheck --restart=Never --image=curlimages/curl -- -s "$ISSUER/.well-known/openid-configuration" >/dev/null
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/dnscheck --timeout=90s >/dev/null
kubectl logs dnscheck | jq -r .issuer
kubectl delete pod dnscheck >/dev/null
