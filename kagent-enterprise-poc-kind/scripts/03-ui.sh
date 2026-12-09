#!/usr/bin/env bash
# Port-forward the kagent UI to 127.0.0.1:$UI_PORT in the background. Safe to run again.
set -euo pipefail
source "$(dirname "$0")/env.sh"

pidfile="$LAB_DIR/run/ui-forward.pid"
if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
  echo "UI forward already running (pid $(cat "$pidfile"))"
else
  nohup kubectl port-forward -n kagent --address 127.0.0.1 service/kagent-ui "${UI_PORT}:8080" \
    > "$LAB_DIR/run/ui-forward.log" 2>&1 &
  echo $! > "$pidfile"
  sleep 3
fi
echo "Open http://127.0.0.1:${UI_PORT}/agents"
