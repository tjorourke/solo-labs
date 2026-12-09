#!/usr/bin/env bash
# Stop the UI forward and delete the kind cluster, with the evaluation database in it.
set -euo pipefail
source "$(dirname "$0")/env.sh"

pidfile="$LAB_DIR/run/ui-forward.pid"
[ -f "$pidfile" ] && kill "$(cat "$pidfile")" 2>/dev/null || true
"$KIND" delete cluster --name "$CLUSTER_NAME"
rm -rf "$LAB_DIR/run" "$LAB_DIR/kubeconfig" "$LAB_DIR/kagent-cli-config.yaml" "$LAB_DIR"/.kagent-login.json*
echo "Removed cluster $CLUSTER_NAME. The kagent CLI in ./bin is kept; delete it with: rm -rf bin"
