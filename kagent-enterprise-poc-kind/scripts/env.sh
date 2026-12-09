# Shared settings, sourced by every script. Override any of them in your shell first.
LAB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export KAGENT_VERSION="${KAGENT_VERSION:-2026.12.0}"
export CLUSTER_NAME="${CLUSTER_NAME:-kagent}"
export UI_PORT="${UI_PORT:-18093}"
export KIND="${KIND:-kind}"
# The lab keeps its own kubeconfig, so your current kube context is left alone.
export KUBECONFIG="${LAB_KUBECONFIG:-$LAB_DIR/kubeconfig}"
# Keep the CLI sign-in in the lab folder rather than in your keychain.
export KAGENT_LOGIN_FILE="${KAGENT_LOGIN_FILE:-$LAB_DIR/.kagent-login.json}"
export PATH="$LAB_DIR/bin:$PATH"
mkdir -p "$LAB_DIR/run"
