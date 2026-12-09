#!/usr/bin/env bash
# Check that every release deployed, the pods are up, the worker pool is Ready and the UI answers.
set -euo pipefail
source "$(dirname "$0")/env.sh"
fail=0

echo "== Helm releases"
helm list -A
for r in kagent-crds:kagent substrate-crds:ate-system substrate-podcert:podcertificate-controller-system \
         substrate-atelet:ate-system substrate:ate-system kagent:kagent; do
  name=${r%%:*}; ns=${r##*:}
  st=$(helm status "$name" -n "$ns" 2>/dev/null | awk '/^STATUS:/{print $2}')
  [ "$st" = deployed ] || { echo "FAIL release $name in $ns is '${st:-missing}'"; fail=1; }
done

echo "== Pods"
kubectl get pods -n kagent
kubectl get pods -n ate-system
for d in kagent-controller kagent-ui; do
  kubectl rollout status deployment/$d -n kagent --timeout=60s >/dev/null || { echo "FAIL $d not ready"; fail=1; }
done
# The evaluation database that kagent install deploys (labelled by the CLI).
db=$(kubectl get pods -n kagent -l app.kubernetes.io/managed-by=kagent-cli,app.kubernetes.io/component=database \
  -o jsonpath='{.items[*].status.phase}')
[[ "$db" == *Running* ]] || { echo "FAIL evaluation database pod is not Running"; fail=1; }

echo "== Worker pool, harnesses, default model"
kubectl get workerpools,harnesses,modelconfigs -n kagent
ready=$(kubectl get workerpool kagent-default -n kagent -o jsonpath='{.status.readyReplicas}' 2>/dev/null || true)
[ "${ready:-0}" -ge 1 ] || { echo "FAIL worker pool kagent-default has no ready worker"; fail=1; }

echo "== Licence"
# The licence state is only in the controller log. A missing or invalid key does not stop the
# install, so this is a warning, not a failure (https://docs.solo.io/kagent/latest/setup/licensing/).
lic=$(kubectl logs -n kagent deployment/kagent-controller -c controller 2>/dev/null | grep "SOLO LICENSE" | tail -1 || true)
echo "${lic:-no [SOLO LICENSE] line in the controller log}"
[[ "$lic" == *'"state":"Licensed"'* ]] || echo "WARN licence state is not Licensed"

echo "== UI"
code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${UI_PORT}/agents" || true)
echo "http://127.0.0.1:${UI_PORT}/agents returned $code"
[ "$code" = 200 ] || { echo "FAIL UI did not answer. Run scripts/03-ui.sh"; fail=1; }

[ $fail = 0 ] && echo "PASS: Solo Enterprise for kagent $KAGENT_VERSION is installed and the UI answers" || exit 1
