# Build agents with kagent Agent Builder and its assistant

Lab page: `index.html`. It builds a new kind cluster (`agent-builder`), installs Solo
Enterprise for kagent 2026.12.0 and Agent Substrate 1.1.0-alpha2-c5e788ef in certificate
compatibility mode (Kubernetes 1.35), seeds the objects Agent Builder works with, and walks
through Agent Builder and its assistant. Enterprise only.

Run every command from this folder, in order, in one terminal. The page shows each command
and each YAML file in full. `setup.sh` is an optional shortcut for steps 1 to 8 and runs the
same `steps/*.sh` files the page shows.

| Path | What |
|---|---|
| `kind/cluster.yaml` | Two-node kind cluster, Kubernetes 1.35, containerd set up for the local registry |
| `yaml/local-registry-hosting.yaml` | Tells tools the cluster uses `localhost:5001` |
| `yaml/podcert-values.yaml` | Pod certificate controller with the `ate-ca` issuer on |
| `yaml/postgres.yaml`, `yaml/databases.sql` | Evaluation PostgreSQL, databases, roles and schemas (passwords never stored) |
| `yaml/substrate-*.yaml` | Agent Substrate values: atelet, database, bundled RustFS, control plane |
| `yaml/kagent-database-values.yaml`, `yaml/kagent-values.yaml` | kagent Enterprise values, with harnesses and kagent-tools on |
| `weather-mcp-image/Dockerfile` | Weather MCP server 0.6.1 with the MCP SDK pinned below 2.0 |
| `seed/00-weather-mcp-server.yaml` | Namespace, Deployment and Service for the weather MCP server |
| `seed/10-models.yaml` | ModelConfigs `anthropic-sonnet` and `openai-gpt-5-mini` |
| `seed/20-tools.yaml` | RemoteMCPServer `weather-mcp` |
| `seed/30-harnesses.yaml` | Harness `demo-kagent-compaction` |
| `seed/40-egress.yaml` | EgressPolicies `open-meteo` and `kubernetes-docs` |
| `seed/50-templates.yaml` | AgentTemplates `weather-template` and `k8s-readonly-template` |
| `seed/60-agents.yaml` | Agent `weather-agent` |
| `second-example-prompt.txt` | The request to paste into the Agent Builder assistant (step 11) |
| `steps/*.sh` | The commands for each step, as shown on the page |
| `setup.sh` | Optional: steps 1 to 8 in one go |

Keys come from your shell: `KAGENT_LICENSE_KEY`, `AGENTGATEWAY_LICENSE_KEY`,
`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`. No file in this folder holds a key or password.
`certs/` (written in step 3) holds a private key and is in `.gitignore`.

UI: `kubectl port-forward -n kagent --address 127.0.0.1 service/kagent-ui 18083:8080`, then
http://127.0.0.1:18083/agents. No sign-in: the bundled identity provider signs every visitor
in as administrator.

`agent-builder-assistant` is created from the UI (Set up the assistant), so there is no YAML
for it here. No skills are seeded: Agent Substrate could not pull a skill image from the
plain-HTTP local registry.
