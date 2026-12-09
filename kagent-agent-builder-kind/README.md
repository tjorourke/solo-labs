# Build agents with kagent Agent Builder and its assistant

Lab page: `index.html`. Part 1 of the Using Solo Enterprise for kagent series. It needs a
running Solo Enterprise for kagent 2026.12.0 install from one of the install labs:

- `../kagent-enterprise-poc-kind/` (kagent install, Kubernetes 1.37, evaluation database)
- `../kagent-enterprise-production/` (Helm, your own PostgreSQL, Kubernetes 1.35)

Point your shell at that cluster, then seed the objects Agent Builder works with:

```bash
# POC install, from kagent-enterprise-poc-kind/
export KUBECONFIG=$PWD/kubeconfig CLUSTER_NAME=kagent
# or production install, from kagent-enterprise-production/
source steps/env.sh

cd ../kagent-agent-builder-kind && ./setup.sh
```

`setup.sh` runs `steps/*.sh` in order and is safe to run again. A 1.37 cluster needs kind
v0.32.0 or later for `kind load`; set `KIND` to use another kind binary.

| Path | What |
|---|---|
| `weather-mcp-image/Dockerfile` | Weather MCP server 0.6.1 with the MCP SDK pinned below 2.0 |
| `seed/00-weather-mcp-server.yaml` | Namespace, Deployment and Service for the weather MCP server |
| `seed/20-tools.yaml` | RemoteMCPServer `weather-mcp` |
| `seed/50-templates.yaml` | AgentTemplates `weather-template` and `k8s-readonly-template` |
| `seed/60-agents.yaml` | Agent `weather-agent` |
| `steps/01-image.sh` | Build the image and `kind load` it into the nodes (no registry) |
| `steps/02..04-*.sh` | Apply the seed files and wait for each to be ready |
| `setup.sh` | All four steps in one go |

`agent-builder-assistant` is created from the UI (Set up the assistant), so there is no YAML
for it here. No key or password is stored in this folder.
