# Hardening agentgateway and kagent

Configuration and manifests that lock down the model and MCP paths, with a script that tests the main controls with requests that should fail.

## What is here

| Path | Contents | Edition |
|---|---|---|
| `standalone/config-oss.yaml` | API keys, per-key model access, request and token limits, prompt guard, MCP tool allow-lists, `failClosed`, dashboard user rule | OSS and Enterprise |
| `standalone/config-enterprise.yaml` | The same, plus a daily token budget per key and dashboard roles | Enterprise |
| `standalone/compose.hardening.yaml` | Dropped capabilities, `no-new-privileges`, read-only root, loopback ports | Both |
| `kubernetes/oss/` | TLS listeners, route authentication, MCP tool allow-list, limits and prompt guard | OSS and Enterprise |
| `kubernetes/enterprise/` | Enterprise limits and guard, token budget, kagent RBAC, dashboard role values | Enterprise |
| `kubernetes/kagent/` | ServiceAccounts, approval before a change, NetworkPolicies, Pod Security | Both |
| `kubernetes/ambient/` | Strict mTLS and caller identity rules | Needs Istio ambient |

`ui.rbac` is a Helm chart value. A standalone gateway uses `ui.policies.authorization` and, on Enterprise, the top-level `rbac` block.

## Why each control

- **API keys and JWTs:** without them anyone who can reach the port can spend your model budget and call your tools.
- **Per-key model access and tool allow-lists:** a leaked or compromised client can only use what it was given, even if it calls a hidden tool by name.
- **`failClosed`:** a broken MCP target returns an error instead of quietly serving a partial tool list.
- **Request limits, token limits and budgets:** a looping agent or stolen key stops at a fixed cost.
- **Prompt guard:** card numbers and credentials pasted into a prompt are stopped before they reach a model provider.
- **Dashboard user rule and roles:** signing in to your identity provider is not enough to change gateway config.
- **Dedicated ServiceAccounts with `automountServiceAccountToken: false`:** a compromised MCP server pod has no Kubernetes API token to pivot with.
- **NetworkPolicies:** a compromised pod cannot skip the gateway to reach a tool server, or send data straight to the internet.
- **Approval before a change:** a prompt-injected agent cannot act on its own.
- **Pod Security, dropped capabilities and read-only root:** code execution in a container is harder to turn into control of the node.

## Standalone

1. Export the variables listed at the top of the config file.
2. Check the file: `agentgateway --validate-only -f standalone/config-oss.yaml`.
3. Run it:

   ```bash
   cd standalone
   mkdir -p data
   export AGW_UID=$(id -u) AGW_GID=$(id -g)
   CONFIG=config-oss.yaml IMAGE=<agentgateway image> docker compose -f compose.hardening.yaml up -d
   ```

For Enterprise use `CONFIG=config-enterprise.yaml`, an Enterprise image, and set `ENTERPRISE_AGENTGATEWAY_LICENSE_KEY` and `DATABASE_URL=sqlite:////data/agentgateway.db`.

For an MCP server to test against:

```bash
npx -y @modelcontextprotocol/server-everything@2.5.1 streamableHttp
```

From a container, set `MCP_SERVER_URL=http://host.docker.internal:3001/mcp`.

## Kubernetes

Replace the hostnames and issuer, create the Secrets described in each file, then apply in this order and test after each step.

1. `kubernetes/kagent/serviceaccounts-rbac.yaml`
2. `kubernetes/kagent/pod-security.yaml`
3. `kubernetes/oss/route-auth.yaml`
4. `kubernetes/oss/mcp-authz.yaml`
5. `kubernetes/oss/model-limits.yaml`, or `kubernetes/enterprise/model-limits.yaml`
6. Enterprise only: `kubernetes/enterprise/budget.yaml` and `kagent-rbac.yaml`
7. `kubernetes/kagent/agent-approval.yaml`
8. `kubernetes/kagent/networkpolicy.yaml`, one document at a time
9. With Istio ambient installed: `kubernetes/ambient/`

`kubernetes/oss/gateway-tls.example.yaml` shows the HTTPS listeners. `kubernetes/enterprise/helm-rbac-values.yaml` is a values file, not a manifest.

## Verify

```bash
LLM_URL=http://127.0.0.1:4000 \
MCP_URL=http://127.0.0.1:3000/mcp \
UI_URL=http://127.0.0.1:15001/ui \
DEVELOPER_API_KEY=... CI_API_KEY=... \
./verify.sh
```

It makes one model call that must succeed, then checks that:

- a request with no key gets 401, on models and on MCP
- the CI key gets 403 on the larger model
- a synthetic card number gets 400
- a hidden tool is missing from `tools/list` and a direct call to it is rejected
- the dashboard asks for a login
- a burst of requests gets 429
- with `PUBLIC_HOST`, the admin and metrics ports do not answer
- with `KUBE_CONTEXT` and `MCP_SERVICE_URL`, an unrelated pod cannot reach the MCP server

Anything you have not configured is reported as `SKIP`. The script never prints a key.
