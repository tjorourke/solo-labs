#!/usr/bin/env bash
set -euo pipefail
CLUSTER="${CLUSTER:-agentid-lab}"
CTX="kind-$CLUSTER"
k() { kubectl --context "$CTX" "${@}"; }
pids=()
cfg=$(mktemp)
cleanup() { for p in "${pids[@]:-}"; do [ -n "$p" ] && kill "$p" 2>/dev/null || true; done; rm -f "$cfg"; }
trap cleanup EXIT

free_port() { python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()'; }
forward() {
  local ns="$1" svc="$2" remote="$3" localport
  localport=$(free_port)
  k -n "$ns" port-forward "svc/$svc" "$localport:$remote" >/dev/null 2>&1 &
  pids+=("$!")
  for _ in $(seq 1 50); do
    if python3 -c "import socket; socket.create_connection(('127.0.0.1',$localport),0.2).close()" 2>/dev/null; then break; fi
    sleep 0.2
  done
  FORWARDED="$localport"
}
forward kagent kagent-ui 8080; ui=$FORWARDED
forward kagent kagent-controller 8083; api=$FORWARDED
forward agent-identity agent-identity-gateway 80; gw=$FORWARDED

KAGENT_ENTERPRISE_TOKEN=$(curl -fsS --noproxy '*' -X POST "http://localhost:$ui/autoauth/token" -H 'Content-Type: application/json' -d '{"user_type":"admin"}' | jq -r .access_token)
export KAGENT_ENTERPRISE_TOKEN
printf '{}\n' > "$cfg"
ka() { kagent --config "$cfg" --api-url "http://localhost:$api" --gateway-url "http://localhost:$api" --timeout 60s "${@}"; }

invoke() {
  local agent="$1" prompt="$2" sid
  sid=$(ka agent session create --agent "$agent" -o json | jq -er '.session.id')
  ka agent invoke --session "$sid" --task "$prompt"
}

for agent in support-triage billing-review; do
  echo "== $agent"
  case "$agent" in
    support-triage) prompt="Which support tickets should I review this afternoon?" ;;
    billing-review) prompt="Can you check why the March invoice differs from the February one?" ;;
  esac
  out=$(invoke "$agent" "$prompt" 2>&1) || { echo "$out"; exit 1; }
  echo "$out"
  model=$(k -n agent-identity logs deployment/mock-model --tail=20)
  echo "$model" | tail -n 1 | grep -F '"provider_key": true' >/dev/null || { echo "Model did not receive the configured provider credential" >&2; exit 1; }
  logs=$(k -n agent-identity logs deployment/agent-identity-gateway --tail=100)
  echo "$logs" | grep -F "agent=" | grep -F "kagent/$agent" >/dev/null || { echo "Gateway log did not show kagent/$agent" >&2; exit 1; }
done

echo "== token without the lookup audience"
before=$(k -n agent-identity logs deployment/mock-model | wc -l | tr -d ' ')
invoke audit-check "Check whether this audit request can reach the model." 2>&1 || true
sleep 1
logs=$(k -n agent-identity logs deployment/agent-identity-gateway --tail=100)
echo "$logs" | grep -E 'http.status=403' | tail -3
echo "$logs" | grep -E 'http.status=403' >/dev/null || { echo "Expected a 403 response" >&2; exit 1; }
after=$(k -n agent-identity logs deployment/mock-model | wc -l | tr -d ' ')
[ "$before" = "$after" ] || { echo "Denied request reached the model" >&2; exit 1; }

echo "== request without a token"
code=$(curl -s --noproxy '*' -o /dev/null -w '%{http_code}' "http://localhost:$gw/v1/chat/completions" -H 'content-type: application/json' -d '{"model":"lab-model","messages":[{"role":"user","content":"What is the status of ticket 1042?"}]}')
echo "$code"
[ "$code" = 401 ] || exit 1

echo "== gateway access log"
k -n agent-identity logs deployment/agent-identity-gateway --tail=100 | grep -E 'http.status=' || true
echo "All checks passed."
