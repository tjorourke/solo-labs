#!/usr/bin/env bash
# quick.sh: run the agentgateway Workload Authorization Grant (WAG) lab on kind.
#   ./scripts/quick.sh up         # namespace, licence Secret, services, gateway
#   ./scripts/quick.sh test       # every scenario from the page, with assertions
#   ./scripts/quick.sh status     # what is running
#   ./scripts/quick.sh teardown   # delete the wag-lab namespace (the cluster stays)
#
# The licence key comes from AGENTGATEWAY_LICENSE_KEY, or from SECRETS_FILE if set.
# It goes into the cluster as a Secret and is never printed.
set -Euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [ -n "${SECRETS_FILE:-}" ] && [ -f "$SECRETS_FILE" ]; then
  # shellcheck disable=SC1090
  source "$SECRETS_FILE" >/dev/null 2>&1
fi

CLUSTER="${CLUSTER:-agw-wag}"
CTX="kind-${CLUSTER}"
NS=wag-lab
# Local ports for the test port-forward, kept away from the ones the page uses.
P_GW=23040 P_WIP=28701 P_AS=28702

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*" >&2; }
k()    { kubectl --context "$CTX" "$@"; }
die()  { echo "ERROR: $*" >&2; exit 1; }

up() {
  : "${AGENTGATEWAY_LICENSE_KEY:?set AGENTGATEWAY_LICENSE_KEY (or point SECRETS_FILE at secrets-envs.sh)}"
  command -v kind >/dev/null || die "kind not found"

  step "kind cluster '$CLUSTER'"
  kind get clusters 2>/dev/null | grep -qx "$CLUSTER" || kind create cluster --name "$CLUSTER"

  step "namespace"
  k apply -f "$ROOT/yaml/00-namespace.yaml"

  step "Secret agentgateway-enterprise (licence key + session key, values not shown)"
  local session_key
  session_key="$(k -n "$NS" get secret agentgateway-enterprise -o jsonpath='{.data.SESSION_KEY}' 2>/dev/null | base64 -d 2>/dev/null || true)"
  [ -n "$session_key" ] || session_key="$(openssl rand -hex 32)"
  # printf is a shell builtin, so the key never appears in a process listing.
  k -n "$NS" create secret generic agentgateway-enterprise \
    --from-env-file=<(printf 'ENTERPRISE_AGENTGATEWAY_LICENSE_KEY=%s\nSESSION_KEY=%s\n' \
      "$AGENTGATEWAY_LICENSE_KEY" "$session_key") \
    --dry-run=client -o yaml | k apply -f - >/dev/null
  echo "secret/agentgateway-enterprise configured"

  step "Bun services, gateway config, wag-platform"
  local existed=no
  k -n "$NS" get deploy wag-platform >/dev/null 2>&1 && existed=yes
  k apply -f "$ROOT/yaml/10-wag-services-configmap.yaml" \
          -f "$ROOT/yaml/20-agentgateway-configmap.yaml" \
          -f "$ROOT/yaml/30-wag-platform.yaml"
  # A changed ConfigMap needs a fresh pod: the Bun services read their source once.
  [ "$existed" = yes ] && k -n "$NS" rollout restart deploy/wag-platform >/dev/null
  k -n "$NS" rollout status deploy/wag-platform --timeout=300s
  k -n "$NS" get pods -l app=wag-platform
}

status() {
  k -n "$NS" get deploy,pods,svc,cm,secret 2>/dev/null || echo "namespace $NS not present"
}

PF_PID=""
stop_pf() { [ -n "$PF_PID" ] && kill "$PF_PID" 2>/dev/null; wait "$PF_PID" 2>/dev/null; PF_PID=""; }

start_pf() {
  k -n "$NS" port-forward deploy/wag-platform "$P_GW:3040" "$P_WIP:8701" "$P_AS:8702" >/dev/null 2>&1 &
  PF_PID=$!
  for _ in $(seq 1 30); do
    curl -s -o /dev/null "http://localhost:$P_AS/agents" && return 0
    sleep 1
  done
  die "port-forward did not come up"
}

test_lab() {
  command -v jq >/dev/null || die "jq not found"
  k -n "$NS" rollout status deploy/wag-platform --timeout=120s >/dev/null || die "wag-platform not ready"
  trap stop_pf EXIT
  start_pf

  local GW="http://localhost:$P_GW" WIP="http://localhost:$P_WIP" AS="http://localhost:$P_AS"
  local API_ISS="http://localhost:8703"
  local pass=0 fail=0 BODY; BODY="$(mktemp)"
  credential() { local w=$1; shift; curl -s "$WIP/workload-credential" -d "workload=$w" "$@"; }
  call() {
    if [ -n "${2:-}" ]; then curl -s -o "$BODY" -w '%{http_code}' "$GW$1" -H "Authorization: Bearer $2"
    else curl -s -o "$BODY" -w '%{http_code}' "$GW$1"; fi
  }
  exchanges_for() { curl -s "$AS/agents" | jq --arg s "$1" '[.[] | select(.sub==$s)][0].exchanges // 0'; }
  jwt_payload() {
    local p; p="$(cut -d. -f2 <<<"$1" | tr '_-' '/+')"
    while [ $(( ${#p} % 4 )) -ne 0 ]; do p="$p="; done
    base64 -d <<<"$p"
  }
  check() {
    if [ "$2" = "$3" ]; then echo "  PASS $1 ($3)"; pass=$((pass + 1))
    else echo "  FAIL $1: expected $2, got $3"; fail=$((fail + 1)); fi
  }

  echo "1. WIP and AS publish their metadata"
  check "WIP issuer" "http://localhost:8701" "$(curl -s "$WIP/.well-known/oauth-authorization-server" | jq -r .issuer)"
  check "AS issuer" "http://localhost:8702" "$(curl -s "$AS/.well-known/oauth-authorization-server" | jq -r .issuer)"

  echo "2. No credential"
  check "gateway returns" 400 "$(call /tickets)"

  echo "3. Workload credential for report-builder"
  local SPIFFE=spiffe://acme.example/ns/agents/sa/report-builder CRED
  CRED="$(credential report-builder)"
  check "credential sub" "$SPIFFE" "$(jwt_payload "$CRED" | jq -r .sub)"

  echo "4. Call /tickets with the credential"
  local before; before="$(exchanges_for "$SPIFFE")"
  check "gateway returns" 200 "$(call /tickets "$CRED")"
  # The AS keys agents by (WIP, sub): sub = <provider id>:<url-encoded SPIFFE ID>.
  check "access token sub" "acme-platform:$(jq -rn --arg s "$SPIFFE" '$s|@uri')" "$(jq -r .token.sub "$BODY")"
  check "access token aud" "$API_ISS" "$(jq -r .token.aud "$BODY")"
  check "access token scope" "tickets:read" "$(jq -r .token.scope "$BODY")"
  check "credential not forwarded upstream" false "$(jq -r --arg c "$CRED" '.headers.authorization | contains($c)' "$BODY")"

  echo "5. Both legs in the logs"
  local logs; logs="$(k -n "$NS" logs deploy/wag-platform -c wag-services --since=5m)"
  check "WIP issued a WAG for report-builder" yes "$(grep -q "\[wip\] issued a WAG for $SPIFFE" <<<"$logs" && echo yes || echo no)"
  check "AS issued an access token" yes "$(grep -q '\[authorization-server\] issued an access token, scope=tickets:read' <<<"$logs" && echo yes || echo no)"

  echo "6. Same credential again comes from the gateway cache"
  check "gateway returns" 200 "$(call /tickets "$CRED")"
  check "AS exchanges for report-builder" $((before + 1)) "$(exchanges_for "$SPIFFE")"

  echo "7. ticket-triager, never seen before"
  check "gateway returns" 200 "$(call /tickets "$(credential ticket-triager)")"
  check "AS has seen ticket-triager" true \
    "$(curl -s "$AS/agents" | jq 'any(.sub=="spiffe://acme.example/ns/agents/sa/ticket-triager")')"

  echo "8. Rejections"
  check "expired credential" 401 "$(call /tickets "$(credential report-builder -d ttl=-60)")"
  # The gateway refuses an expired JWT itself. A forged one reaches the WIP, which
  # answers invalid_grant; Enterprise 2026.12.2 returns that to the caller as 401.
  check "forged credential" 401 "$(call /tickets "$(credential report-builder -d forge=1)")"
  check "WIP refused the forged credential" yes "$(k -n "$NS" logs deploy/wag-platform -c wag-services --since=1m \
    | grep -q '\[wip\] rejected: subject_token is not signed by this platform' && echo yes || echo no)"
  check "/wrong-resource" 502 "$(call /wrong-resource/tickets "$CRED")"

  rm -f "$BODY"
  echo
  echo "$pass passed, $fail failed"
  [ "$fail" -eq 0 ]
}

teardown() {
  step "delete namespace $NS (cluster $CLUSTER is left running)"
  k delete namespace "$NS" --ignore-not-found --wait=true --timeout=180s || true
  # Read the state back rather than trusting the exit code.
  if k get namespace "$NS" >/dev/null 2>&1; then
    die "namespace $NS still present: $(k get namespace "$NS" -o jsonpath='{.status.phase}')"
  fi
  local left; left="$(k get pods -A -l app=wag-platform --no-headers 2>/dev/null | wc -l | tr -d ' ')"
  [ "$left" = "0" ] || die "$left wag-platform pods still present"
  echo "namespace $NS gone, no wag-platform pods left"
}

case "${1:-}" in
  up)       up ;;
  test)     test_lab ;;
  status)   status ;;
  teardown) teardown ;;
  *) echo "usage: $0 {up|test|status|teardown}" >&2; exit 2 ;;
esac
