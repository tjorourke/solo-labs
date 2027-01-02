#!/usr/bin/env bash
# Build an agentgateway plugin: agent identity for kagent
#   ./scripts/quick.sh up | test | teardown
set -Euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
if [ -n "${SECRETS_FILE:-}" ] && [ -f "$SECRETS_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$SECRETS_FILE" >/dev/null 2>&1
  set +a
fi
CLUSTER="${CLUSTER:-agentid-lab}"
CTX="kind-$CLUSTER"
STATE="${LAB_STATE:-/tmp/$CLUSTER-state}"
export KUBECONFIG="$STATE/kubeconfig"
die() { echo "ERROR: $*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*" >&2; }
k() { kubectl --context "$CTX" "${@}"; }

up() {
  AGENTGATEWAY_LICENSE_KEY="${AGENTGATEWAY_LICENSE_KEY:-${ENTERPRISE_AGENTGATEWAY_LICENSE_KEY:-}}"
  KAGENT_LICENSE_KEY="${KAGENT_LICENSE_KEY:-${SOLO_LICENSE_KEY:-}}"
  : "${AGENTGATEWAY_LICENSE_KEY:?set AGENTGATEWAY_LICENSE_KEY to a Solo Enterprise for agentgateway licence}"
  : "${KAGENT_LICENSE_KEY:?set KAGENT_LICENSE_KEY to a Solo Enterprise for kagent licence}"
  for c in docker kind kubectl helm curl jq python3; do command -v "$c" >/dev/null || die "$c not found"; done
  if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
    die "cluster $CLUSTER already exists; run teardown first or choose another CLUSTER"
  fi
  mkdir -p "$STATE/bin"
  chmod 700 "$STATE"

  step "Build the plugin"
  if [ -n "${PLUGIN_DIR:-}" ]; then
    plugin="$(cd "$PLUGIN_DIR" && pwd)"
  else
    rm -rf "$STATE/plugin"
    git clone --depth 1 https://github.com/tjorourke/agentgateway-agent-identity-plugin.git "$STATE/plugin"
    plugin="$STATE/plugin"
  fi
  case "$(uname -m)" in
    arm64|aarch64) arch=arm64 ;;
    x86_64|amd64) arch=amd64 ;;
    *) die "unsupported architecture $(uname -m)" ;;
  esac
  (cd "$plugin" && ./build.sh "$arch")
  docker build -f "$plugin/Dockerfile.gateway" -t agent-identity-gateway:local "$plugin"

  step "Create kind cluster $CLUSTER"
  kind create cluster --name "$CLUSTER" --image kindest/node:v1.37.0 --kubeconfig "$KUBECONFIG" --wait 120s

  step "Install Solo Enterprise for kagent and Agent Substrate"
  if ! command -v kagent >/dev/null 2>&1 || ! kagent version 2>/dev/null | grep -q '"kagent_version":"2026.12.2"'; then
    case "$(uname -s)" in Darwin) os=darwin ;; Linux) os=linux ;; *) die "unsupported operating system" ;; esac
    curl -fsSL -o "$STATE/bin/kagent" "https://storage.googleapis.com/enterprise-kagent-binaries/v2026.12.2/kagent-$os-$arch"
    chmod +x "$STATE/bin/kagent"
    export PATH="$STATE/bin:$PATH"
  fi
  printf 'install:\n  kagent:\n    values:\n      global:\n        cluster: %s\n' "$CLUSTER" > "$STATE/kagent-cli.yaml"
  KAGENT_LICENSE_KEY="$KAGENT_LICENSE_KEY" AGENTGATEWAY_LICENSE_KEY="$AGENTGATEWAY_LICENSE_KEY" OPENAI_API_KEY=lab-placeholder \
    kagent install --config "$STATE/kagent-cli.yaml" --profile minimal

  step "Deploy the mock model and the gateway"
  k apply -f "$ROOT/yaml/00-namespace.yaml"
  k apply -f "$ROOT/yaml/10-mock-model.yaml"
  kind load docker-image agent-identity-gateway:local --name "$CLUSTER"

  k get clustertrustbundle servicedns.podcert.ate.dev:identity:primary-bundle -o jsonpath='{.spec.trustBundle}' > "$STATE/idp-ca.crt"
  local port
  port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
  k -n ate-system port-forward svc/idp "$port:443" > "$STATE/idp-forward.log" 2>&1 &
  local pid=$!
  local ok=no
  for _ in $(seq 1 30); do
    if curl -fsS --noproxy '*' --cacert "$STATE/idp-ca.crt" --resolve "idp.ate-system.svc:$port:127.0.0.1" "https://idp.ate-system.svc:$port/openid/v1/jwks" -o "$STATE/jwks.json" 2>/dev/null; then ok=yes; break; fi
    sleep 1
  done
  kill "$pid" 2>/dev/null || true
  [ "$ok" = yes ] || die "could not fetch the Agent Substrate signing keys"

  k -n agent-identity create secret generic agent-identity-gateway \
    --from-file=ENTERPRISE_AGENTGATEWAY_LICENSE_KEY=<(printf '%s' "$AGENTGATEWAY_LICENSE_KEY") \
    --from-file=gateway.yaml="$ROOT/yaml/gateway.yaml" \
    --from-file=jwks.json="$STATE/jwks.json" \
    --dry-run=client -o yaml | k apply -f -
  k apply -f "$ROOT/yaml/20-gateway.yaml"
  k -n agent-identity rollout status deployment/mock-model --timeout=300s
  k -n agent-identity rollout status deployment/agent-identity-gateway --timeout=300s
  k -n agent-identity logs deployment/agent-identity-gateway | grep 'loaded plugin'

  step "Create the agents"
  k apply -f "$ROOT/yaml/30-agents.yaml"
  k -n kagent wait agent --all --for=condition=Ready --timeout=300s
  echo "Lab is up. Run ./scripts/quick.sh test. For kubectl: export KUBECONFIG=$KUBECONFIG"
}

teardown() {
  step "Delete kind cluster $CLUSTER"
  kind delete cluster --name "$CLUSTER" --kubeconfig "$KUBECONFIG" || true
  local nodes
  nodes=$(docker ps -a --filter "label=io.x-k8s.kind.cluster=$CLUSTER" --format '{{.Names}}')
  [ -z "$nodes" ] || die "kind node containers still exist: $nodes"
  rm -rf "$STATE"
  echo "Cluster $CLUSTER is gone."
}

case "${1:-}" in
  up) up ;;
  test)
    [ ! -x "$STATE/bin/kagent" ] || export PATH="$STATE/bin:$PATH"
    CLUSTER="$CLUSTER" bash "$SCRIPT_DIR/test.sh"
    ;;
  teardown) teardown ;;
  *) echo "usage: $0 {up|test|teardown}" >&2; exit 2 ;;
esac
