# kagent-runtime-yaml

**Configure where and how kagent Enterprise runs your agents: worker pools, harnesses, Git workspaces, standalone sandboxes and a microVM on bare metal.**

The walkthrough is the lab page (`index.html`), published on
[mastertheagent.com](https://mastertheagent.com/solo/kagent-runtime-yaml/).
Point it at a running Solo Enterprise for kagent 2026.12.0 install with Agent Substrate, for example
`../kagent-enterprise-poc-kind/`.

The page has the YAML, a short field table for each resource with docs and Go type
links, and the command output.

## Files

| Path | What |
|---|---|
| `yaml/10-workerpool-gvisor.yaml` | WorkerPool on the `gvisor` sandbox class |
| `yaml/11-workerpool-microvm.yaml` | WorkerPool on the `microvm` sandbox class (needs `/dev/kvm`) |
| `yaml/20-harness-kagent.yaml` | A `kagent`-type Harness with compaction |
| `yaml/30-agents.yaml` | AgentTemplate and Agent for the kagent harness |
| `yaml/31-agent-git-workspace.yaml` | An Agent whose sessions start from a Git checkout |
| `yaml/40-sandbox-templates.yaml` | Two SandboxTemplates: a plain one and a Git-workspace one |
