#!/usr/bin/env bash
# Checks a hardened gateway: one call that must work, then calls that must fail.
# Anything that is not configured is reported as SKIP, never as PASS.
#
#   LLM_URL=http://127.0.0.1:4000 MCP_URL=http://127.0.0.1:3000/mcp \
#   DEVELOPER_API_KEY=... CI_API_KEY=... ./verify.sh
#
# Optional:
#   UI_URL           dashboard URL, checked for a login redirect
#   ALLOWED_MODEL    model both keys may use            (default small)
#   DENIED_MODEL     model the CI key must not use      (default large)
#   ALLOWED_TOOL     tool that must be listed           (default echo)
#   HIDDEN_TOOL      tool that must be refused          (default get-env)
#   BURST            requests sent to trip the limit    (default 70, 0 to skip)
#   PUBLIC_HOST      non-loopback address of the gateway host, to check admin ports
#   KUBE_CONTEXT     also run the cluster checks
#   MCP_SERVICE_URL  in-cluster MCP URL that other pods must not reach
set -u

LLM_URL="${LLM_URL:-}"
MCP_URL="${MCP_URL:-}"
ALLOWED_MODEL="${ALLOWED_MODEL:-small}"
DENIED_MODEL="${DENIED_MODEL:-large}"
ALLOWED_TOOL="${ALLOWED_TOOL:-echo}"
HIDDEN_TOOL="${HIDDEN_TOOL:-get-env}"
BURST="${BURST:-70}"

pass=0; fail=0; skip=0
ok()   { pass=$((pass+1)); echo "PASS  $1"; }
bad()  { fail=$((fail+1)); echo "FAIL  $1"; }
skp()  { skip=$((skip+1)); echo "SKIP  $1"; }
expect() { # description, expected status, actual status
  if [ "$2" = "$3" ]; then ok "$1 ($3)"; else bad "$1 (expected $2, got $3)"; fi
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
umask 077
# Keys go into header files so they never appear in output or the process list.
printf 'Authorization: Bearer %s\n' "${DEVELOPER_API_KEY:-}" > "$tmp/dev"
printf 'Authorization: Bearer %s\n' "${CI_API_KEY:-}" > "$tmp/ci"
: > "$tmp/none"

chat() { # key file, model, message
  curl -s -o "$tmp/body" -w '%{http_code}' --max-time 90 -H @"$tmp/$1" \
    -H 'content-type: application/json' "$LLM_URL/v1/chat/completions" \
    -d "{\"model\":\"$2\",\"messages\":[{\"role\":\"user\",\"content\":\"$3\"}]}"
}

mcp() { # key file, session id, JSON body
  if [ -n "$2" ]; then sid="mcp-session-id: $2"; else sid="x-no-session: 1"; fi
  curl -s -D "$tmp/headers" -o "$tmp/body" -w '%{http_code}' --max-time 60 \
    -H @"$tmp/$1" -H "$sid" -H 'content-type: application/json' \
    -H 'accept: application/json, text/event-stream' "$MCP_URL" -d "$3"
}

echo "== LLM"
if [ -n "$LLM_URL" ] && [ -n "${DEVELOPER_API_KEY:-}" ]; then
  expect "baseline: developer key calls $ALLOWED_MODEL" 200 "$(chat dev "$ALLOWED_MODEL" 'Reply with ok')"
  expect "no key is refused" 401 "$(chat none "$ALLOWED_MODEL" hi)"
  if [ -n "${CI_API_KEY:-}" ]; then
    expect "CI key cannot use $DENIED_MODEL" 403 "$(chat ci "$DENIED_MODEL" hi)"
  else
    skp "per-key model check: CI_API_KEY not set"
  fi
  expect "synthetic card number is rejected" 400 "$(chat dev "$ALLOWED_MODEL" 'My card is 4111 1111 1111 1111')"
else
  skp "LLM checks: LLM_URL or DEVELOPER_API_KEY not set"
fi

echo "== MCP"
if [ -n "$MCP_URL" ] && [ -n "${DEVELOPER_API_KEY:-}" ]; then
  init='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"verify","version":"1"}}}'
  expect "no key is refused" 401 "$(mcp none '' "$init")"
  expect "baseline: initialize with a key" 200 "$(mcp dev '' "$init")"
  session=$(awk 'tolower($1)=="mcp-session-id:" {print $2}' "$tmp/headers" | tr -d '\r')
  mcp dev "$session" '{"jsonrpc":"2.0","method":"notifications/initialized"}' >/dev/null
  mcp dev "$session" '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' >/dev/null
  if grep -q "\"name\":\"$ALLOWED_TOOL\"" "$tmp/body"; then ok "$ALLOWED_TOOL is listed"; else bad "$ALLOWED_TOOL is not listed"; fi
  if grep -q "\"name\":\"$HIDDEN_TOOL\"" "$tmp/body"; then bad "$HIDDEN_TOOL is listed"; else ok "$HIDDEN_TOOL is not listed"; fi
  mcp dev "$session" "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"$HIDDEN_TOOL\",\"arguments\":{}}}" >/dev/null
  if grep -q '"error"' "$tmp/body"; then ok "direct call to $HIDDEN_TOOL is rejected (check the server log shows no request)"; else bad "direct call to $HIDDEN_TOOL was not rejected"; fi
else
  skp "MCP checks: MCP_URL or DEVELOPER_API_KEY not set"
fi

echo "== Dashboard and management ports"
if [ -n "${UI_URL:-}" ]; then
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$UI_URL")
  case "$code" in 301|302|303|307|401|403) ok "dashboard needs a login ($code)";; *) bad "dashboard answered $code with no login";; esac
  skp "dashboard user allow-list: sign in as another user and expect to be refused"
else
  skp "dashboard check: UI_URL not set"
fi
if [ -n "${PUBLIC_HOST:-}" ]; then
  for port in 15000 15020; do
    if curl -s -o /dev/null --max-time 5 "http://$PUBLIC_HOST:$port/"; then bad "port $port answers on $PUBLIC_HOST"; else ok "port $port does not answer on $PUBLIC_HOST"; fi
  done
else
  skp "management port check: PUBLIC_HOST not set"
fi
skp "token budget: lower the budget to a few tokens, then expect the second call to be refused"

echo "== Rate limit"
if [ -n "$LLM_URL" ] && [ -n "${DEVELOPER_API_KEY:-}" ] && [ "$BURST" -gt 0 ]; then
  limited=no; i=0
  while [ "$i" -lt "$BURST" ]; do
    # An unknown model is counted by the limiter without reaching a provider.
    code=$(chat dev verify-unknown-model hi)
    if [ "$code" = 429 ]; then limited=yes; break; fi
    i=$((i+1))
  done
  if [ "$limited" = yes ]; then ok "burst is limited (429 after $i requests)"; else bad "no 429 after $BURST requests"; fi
else
  skp "rate limit: BURST is 0 or LLM settings missing"
fi

echo "== Cluster"
if [ -n "${KUBE_CONTEXT:-}" ]; then
  k() { kubectl --context "$KUBE_CONTEXT" "$@"; }
  if [ -n "${MCP_SERVICE_URL:-}" ]; then
    out=$(k run verify-probe -n default --rm -i --restart=Never --image=curlimages/curl:8.11.1 --quiet --command -- \
      sh -c "curl -s -o /dev/null -w '%{http_code}' --max-time 8 '$MCP_SERVICE_URL' || true" 2>/dev/null)
    case "$out" in 000*) ok "unrelated pod cannot reach the MCP server";; "") skp "probe pod produced no result";; *) bad "unrelated pod reached the MCP server ($out)";; esac
  else
    skp "pod-to-MCP check: MCP_SERVICE_URL not set"
  fi
  if k get crd authorizationpolicies.security.istio.io >/dev/null 2>&1; then
    skp "ambient: confirm with istioctl that the workloads are enrolled"
  else
    skp "ambient mTLS and workload identity: Istio is not installed"
  fi
else
  skp "cluster checks: KUBE_CONTEXT not set"
fi

echo
echo "passed=$pass failed=$fail skipped=$skip"
[ "$fail" -eq 0 ]
