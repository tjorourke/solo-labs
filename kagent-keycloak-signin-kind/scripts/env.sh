# Shared settings, sourced by every script. Override any of them in your shell first.
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Use the POC lab's kubeconfig when it is next to this folder, so your own kube context is
# left alone. Otherwise use whatever KUBECONFIG your shell already points at.
poc_kubeconfig="$LAB_DIR/../kagent-enterprise-poc-kind/kubeconfig"
if [ -n "${KUBECONFIG_LAB:-}" ]; then
  export KUBECONFIG="$KUBECONFIG_LAB"
elif [ -f "$poc_kubeconfig" ]; then
  export KUBECONFIG="$(cd "$(dirname "$poc_kubeconfig")" && pwd)/kubeconfig"
fi
export UI_PORT="${UI_PORT:-18093}"                 # the POC lab's UI port
export UI_URL="${UI_URL:-http://localhost:${UI_PORT}}"  # the address you open the UI on
export KEYCLOAK_PORT="${KEYCLOAK_PORT:-18091}"     # must match keycloak/keycloak.yaml and the issuer
export ISSUER="http://keycloak.localtest.me:${KEYCLOAK_PORT}/realms/kagent"
mkdir -p "$LAB_DIR/run"

# A helm upgrade that changes the UI replaces its pod, which breaks a kubectl port-forward to it.
# If the UI no longer answers and the POC lab is next to this folder, restart the POC's forward.
ui_forward_check() {
  local poc="$LAB_DIR/../kagent-enterprise-poc-kind"
  for _ in 1 2 3; do
    curl -s -o /dev/null -m 5 "$UI_URL/" && { echo "UI answers on $UI_URL"; return 0; }
    sleep 2
  done
  if [ -x "$poc/scripts/03-ui.sh" ]; then
    [ -f "$poc/run/ui-forward.pid" ] && kill "$(cat "$poc/run/ui-forward.pid")" 2>/dev/null || true
    rm -f "$poc/run/ui-forward.pid"
    "$poc/scripts/03-ui.sh"
  else
    echo "The UI does not answer on $UI_URL. Restart your UI port-forward."
  fi
}
