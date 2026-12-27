# Homelab agent factory

Sanitised companion manifests, policies and configuration examples for the seven-part My home lab blog series on mastertheagent.com.

## Layout

- kagent/: AgentTemplate and keyless ModelConfig manifests (api.kagent.dev/v1alpha3) used in Parts 1 and 2.
- incluster-gateway/: in-cluster agentgateway A2A JWT, per-tool MCP authorisation and routing policies used in Parts 2 and 3.
- standalone-gateway/: stock Solo Enterprise for agentgateway configuration example with failover tiers, Anthropic OAuth passthrough and adaptive routing.auto used in Part 4.
- client-setup/: client setup notes for agent-launcher, Claude Code, OpenCode and Codex used in Part 5.
- observability/: Tempo, Loki and Grafana egress dashboard manifests used in Part 6.
- hardening/: hardened standalone configs, Kubernetes manifests and a verify script used in Part 7.

[Part 7](https://mastertheagent.com/solo/homelab-agent-factory-part-7-hardening-best-practices/) is a checklist for public routes, dashboard permissions and kagent controller network policies. Its configs and manifests are in [hardening/](hardening/).

All hostnames, emails and repository paths are replaced with placeholders (gateway.example.ts.net, <gateway-host>:8448, example-org/solo). No secrets or licence keys are included.
