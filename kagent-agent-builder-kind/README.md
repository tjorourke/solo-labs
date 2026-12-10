# Build agents with kagent Agent Builder and its assistant

Lab page: `index.html`. Part 1 of the Using Solo Enterprise for kagent series. It needs a
running Solo Enterprise for kagent 2026.12.0 install from one of the install labs:

- `../kagent-enterprise-poc-kind/` (kagent install, Kubernetes 1.37, evaluation database)
- `../kagent-enterprise-production/` (Helm, your own PostgreSQL, Kubernetes 1.35)

The lab is UI-first: the only terminal step is running the weather MCP server. Everything
else (adding it as an MCP server, and building three agents in Agent Builder) is done in
the UI, screen by screen, with the text to paste at every step.

Point your shell at the cluster, then run the one terminal step:

```bash
# POC install, from kagent-enterprise-poc-kind/
export KUBECONFIG=$PWD/kubeconfig
# or production install, from kagent-enterprise-production/
source steps/env.sh

cd ../kagent-agent-builder-kind && source steps/01-weather-mcp.sh && source steps/02-worker-pool.sh
```

| Path | What |
|---|---|
| `steps/01-weather-mcp.sh` | Terminal step: runs the weather MCP server (`kubectl apply` heredoc) |
| `steps/02-worker-pool.sh` | Terminal step: adds WorkerPool `lab-pool` (2 workers) and Harness `lab-pool-harness` (`kubectl apply` heredoc) |
| `seed/00-weather-mcp-server.yaml` | Same manifest as `steps/01-weather-mcp.sh`, for reference |
| `seed/05-worker-pool.yaml` | Same manifest as `steps/02-worker-pool.sh`, for reference |
| `seed/20-tools.yaml` | RemoteMCPServer `weather-mcp` (what step 2 creates in the UI) |
| `seed/50-templates.yaml` | AgentTemplates `weather-template` (what step 3 creates in the UI) and `k8s-readonly-template` (only via `setup.sh`) |
| `seed/60-agents.yaml` | Agent `weather-agent` (what step 3 creates in the UI) |
| `yaml/ui-created.yaml` | Exported from the cluster after doing every UI step on the page (Appendix A) |
| `setup.sh` | Skip ahead: runs both step 1 terminal steps, then applies `seed/20`, `50` and `60` (Appendix B) |

`agent-builder-assistant` is created from the UI (Set up the assistant), so there is no YAML
for it here. No key or password is stored in this folder.
