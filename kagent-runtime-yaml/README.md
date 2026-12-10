# kagent-runtime-yaml

**Configure where and how kagent Enterprise runs your agents: worker pools, harnesses, Git workspaces, standalone sandboxes and a microVM on bare metal.**

The walkthrough is the lab page (`index.html`), published on
[mastertheagent.com](https://mastertheagent.com/solo/kagent-runtime-yaml/).
Solo Enterprise for kagent only, no install steps: point it at a running
Solo Enterprise for kagent 2026.12.0 install with Agent Substrate, for example
`../kagent-enterprise-poc-kind/`.

The page has the YAML, a short field table for each resource with docs and Go type
links, and the command output from a live cluster.

## Files

| Path | What |
|---|---|
| `yaml/10-workerpool-gvisor.yaml` | WorkerPool on the `gvisor` sandbox class |
| `yaml/11-workerpool-microvm.yaml` | WorkerPool on the `microvm` sandbox class (needs `/dev/kvm`) |
| `yaml/15-model-configs.yaml` | ModelConfigs for the codex and claude harnesses |
| `yaml/20-harness-kagent.yaml` | A `kagent`-type Harness with compaction |
| `yaml/21-harness-codex.yaml` | A `codex`-type Harness |
| `yaml/22-harness-claude.yaml` | A `claude`-type Harness |
| `yaml/30-agents.yaml` | AgentTemplate/Agent pairs for the kagent, codex and claude harnesses |
| `yaml/31-agent-git-workspace.yaml` | An Agent whose sessions start from a Git checkout |
| `yaml/40-sandbox-templates.yaml` | Two SandboxTemplates: a plain one and a Git-workspace one |

## Prerequisites

A running Solo Enterprise for kagent 2026.12.0 install with Agent Substrate 1.1.0-alpha2,
for example `../kagent-enterprise-poc-kind/`, and `kagent-openai` and `kagent-anthropic`
Secrets with your provider keys (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`). No key or
password is stored in this folder.
