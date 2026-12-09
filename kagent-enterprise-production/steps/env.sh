# Shared settings, sourced by setup.sh and by each step. Override any of them in your shell first.
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export CLUSTER_NAME="${CLUSTER_NAME:-kagent-prod}"
export UI_PORT="${UI_PORT:-18083}"
# The lab keeps its own kubeconfig, so your current kube context is left alone.
export KUBECONFIG="${LAB_KUBECONFIG:-$LAB_DIR/kubeconfig}"
mkdir -p "$LAB_DIR/run"
# kubectl create, made safe to run again: print the object and apply it.
kapply() { kubectl "$@" --dry-run=client -o yaml | kubectl apply -f -; }
