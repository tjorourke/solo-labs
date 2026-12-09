# kagent-namespace-rbac-kind

**Give each team its own namespace in kagent: worker pools and UI access.**

The walkthrough is the lab page (`index.html`), published on
[mastertheagent.com](https://mastertheagent.com/solo/kagent-namespace-rbac-kind/).
Solo Enterprise for kagent only: UI access control (`EnterpriseKagentRBACPolicy`)
is an Enterprise feature.

From an empty kind cluster: Keycloak with two users, Solo Enterprise for kagent
2026.11.2 on Agent Substrate 1.1.0-alpha1, two team namespaces with a WorkerPool
each, Agent Substrate credential policies, and two policies so `tom` sees every
namespace and `matt` sees only `namespace2`, with no list of other namespaces.

## Files

- `kind/cluster.yaml`: Kubernetes 1.37 kind cluster, Keycloak on localhost:18090
- `keycloak/realm-kagent.json`, `keycloak/keycloak.yaml`: realm, users, groups and mappers.
  Passwords and the client secret are `${...}` placeholders filled from the
  `keycloak-demo` Secret at import time. No credentials are stored in this folder.
- `yaml/kagent-values.yaml`: OIDC and `enterprise.rbac.groupsClaim` values for `kagent install`
- `yaml/namespace1-risk.yaml`, `yaml/namespace2-payments.yaml`: ServiceAccount,
  WorkerPool, Harness, ModelConfig and Agent per team namespace. Each WorkerPool has an
  optional, commented-out `spec.template.resources` block for per-team CPU and memory
  limits. The tested run did not set it.
- `yaml/substrate-namespace-policies.yaml`: the Agent Substrate credential policy list
- `yaml/01-platform-admins.yaml`: apply first, it ends open access
- `yaml/02-team-payments.yaml`: Matt's policy, deliberately without `kagent:system-namespaces`

## Prerequisites

`kind` v0.32.0+, `kubectl`, `helm` 3, `yq` 4, `jq`, the Solo Enterprise `kagent`
CLI 2026.11.2, `KAGENT_LICENSE_KEY`, `AGENTGATEWAY_LICENSE_KEY` and `ANTHROPIC_API_KEY`.

Companion KB: [kagent UI RBAC and running agents in separate namespaces](https://mastertheagent.com/solo/kagent-ui-rbac-namespaces/).

## Status

Built and walked end to end on kind on 9 Dec 2026. See `evidence/verification.md`.
