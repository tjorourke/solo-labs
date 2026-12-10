# kagent-runtime-yaml

**The kagent runtime building blocks in commented YAML: worker pools, harnesses, sandboxes, Git workspaces and a real microVM.**

The walkthrough is the lab page (`index.html`), published on
[mastertheagent.com](https://mastertheagent.com/solo/kagent-runtime-yaml/).
Solo Enterprise for kagent only, no install steps: point it at a running
Solo Enterprise for kagent 2026.12.0 install with Agent Substrate, for example
`../kagent-enterprise-poc-kind/`.

Every object in `yaml/` is commented field by field. The page carries the field
tables, the docs and Go type links, and the real captured output for every file.

## Files

| Path | What |
|---|---|
| `yaml/10-workerpool-gvisor.yaml` | WorkerPool on the `gvisor` sandbox class |
| `yaml/11-workerpool-microvm.yaml` | WorkerPool on the `microvm` sandbox class (needs `/dev/kvm`) |
| `yaml/15-model-configs.yaml` | ModelConfigs for the codex and claude harnesses, and an embedding model for memory |
| `yaml/20-harness-kagent.yaml` | Two `kagent`-type Harnesses: one with compaction, one with memory |
| `yaml/21-harness-codex.yaml` | A `codex`-type Harness |
| `yaml/22-harness-claude.yaml` | A `claude`-type Harness |
| `yaml/23-harness-byo.yaml` | A `byo`-type Harness (not run; needs your own image) |
| `yaml/30-agents.yaml` | Three AgentTemplate/Agent pairs, one per managed harness type |
| `yaml/31-agent-git-workspace.yaml` | An Agent whose sessions start from a Git checkout |
| `yaml/40-sandbox-templates.yaml` | Two SandboxTemplates: a plain one and a Git-workspace one |
| `yaml/50-code-runner.yaml` | An agent that runs Python in a standalone Sandbox through its own MCP tool calls (see the page: this one fails, with the full root cause) |

## Prerequisites

A running Solo Enterprise for kagent 2026.12.0 install with Agent Substrate 1.1.0-alpha2,
for example `../kagent-enterprise-poc-kind/`. `kagent-openai` and `kagent-anthropic`
Secrets with your provider keys (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`), and
`config.runtimeDefaults.tokenPropagation.enabled=true` in the Helm values. No key or
password is stored in this folder.

## Status

Built and run against the POC install on kind, Solo Enterprise for kagent 2026.12.0,
Agent Substrate 1.1.0-alpha2, 10 Dec 2026. The microVM class was additionally proven on
a bare-metal EC2 host (`/dev/kvm` present) running k3s, with a real sandbox exec showing
the Kata guest kernel and the host's `cloud-hypervisor` process. See the page for every
pass, fail and the evidence behind each.
