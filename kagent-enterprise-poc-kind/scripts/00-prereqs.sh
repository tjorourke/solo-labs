#!/usr/bin/env bash
# Check the tools and keys, and download the kagent CLI into ./bin if the right version is missing.
set -euo pipefail
source "$(dirname "$0")/env.sh"

for b in "$KIND" kubectl helm curl shasum; do
  command -v "$b" >/dev/null || { echo "Missing: $b"; exit 1; }
done

# kind v0.32.0 or later is needed for a Kubernetes 1.37 node image.
kv=$("$KIND" version | sed -E 's/^kind v([0-9]+)\.([0-9]+).*/\1 \2/')
read -r kmaj kmin <<<"$kv"
if [ "$kmaj" -eq 0 ] && [ "$kmin" -lt 32 ]; then
  echo "kind $("$KIND" version | cut -d' ' -f2) is too old. Install kind v0.32.0 or later, or set KIND=/path/to/newer/kind."
  exit 1
fi
echo "kind: $("$KIND" version | cut -d' ' -f2)"

# Keys come from your shell. The script only checks that they are set, and never prints them.
provider_key="${PROVIDER_KEY_VAR:-ANTHROPIC_API_KEY}"
for v in KAGENT_LICENSE_KEY AGENTGATEWAY_LICENSE_KEY "$provider_key"; do
  [ -n "${!v:-}" ] || { echo "Set $v first, for example: read -rs $v && export $v"; exit 1; }
done
echo "keys: KAGENT_LICENSE_KEY, AGENTGATEWAY_LICENSE_KEY and $provider_key are set"

# The Solo Enterprise kagent CLI, checked against its published checksum.
have=$(kagent version 2>/dev/null | sed -nE 's/.*"kagent_version":"([^"]+)".*/\1/p' || true)
if [ "$have" != "$KAGENT_VERSION" ]; then
  os=$(uname -s | tr '[:upper:]' '[:lower:]'); arch=$(uname -m)
  case "$arch" in x86_64) arch=amd64 ;; aarch64|arm64) arch=arm64 ;; esac
  bin="kagent-${os}-${arch}"
  mkdir -p "$LAB_DIR/bin" && cd "$LAB_DIR/bin"
  curl -sSLO "https://storage.googleapis.com/enterprise-kagent-binaries/v${KAGENT_VERSION}/${bin}"
  curl -sSLO "https://storage.googleapis.com/enterprise-kagent-binaries/v${KAGENT_VERSION}/${bin}.sha256"
  shasum -a 256 -c "${bin}.sha256"
  chmod +x "$bin" && mv "$bin" kagent && rm -f "${bin}.sha256"
fi
echo "kagent CLI: $(kagent version 2>/dev/null | sed -nE 's/.*"kagent_version":"([^"]+)".*/\1/p')"
