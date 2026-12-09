# kagent-namespace-rbac-kind

**Give each team its own namespace in kagent: worker pools and UI access.**

The walkthrough is the lab page (`index.html`), published on
[mastertheagent.com](https://mastertheagent.com/solo/kagent-namespace-rbac-kind/).
Solo Enterprise for kagent only: UI access control (`EnterpriseKagentRBACPolicy`)
is an Enterprise feature.

Runs on the POC install (`../kagent-enterprise-poc-kind/`, Solo Enterprise for kagent
2026.12.0 on Agent Substrate 1.1.0-alpha2) with Keycloak sign-in from
`../kagent-keycloak-signin-kind/`. It adds two team namespaces with a WorkerPool each,
Agent Substrate credential policies, and two policies so `tom` sees every namespace and
`matt` sees only `namespace2`, with no list of other namespaces.

## Files

- `yaml/namespace1-risk.yaml`, `yaml/namespace2-payments.yaml`: ServiceAccount,
  WorkerPool, Harness, ModelConfig and Agent per team namespace. Each WorkerPool has an
  optional, commented-out `spec.template.resources` block for per-team CPU and memory
  limits. The tested run did not set it.
- `yaml/substrate-namespace-policies.yaml`: the Agent Substrate credential policy list
- `yaml/01-platform-admins.yaml`: apply first, it ends open access
- `yaml/02-team-payments.yaml`: Matt's policy, deliberately without `kagent:system-namespaces`

## Prerequisites

1. Part 1 of the install series, `../kagent-enterprise-poc-kind/` (the kind cluster `kagent`).
2. Part 3, `../kagent-keycloak-signin-kind/` (realm `kagent`, users `tom` and `matt`,
   `groupsClaim: groups`, UI on http://localhost:18093).

Then `kubectl`, `helm` 3, `yq` 4, `jq`, `curl` and `ANTHROPIC_API_KEY`. Point kubectl at the
POC cluster with `export KUBECONFIG=$PWD/../kagent-enterprise-poc-kind/kubeconfig`.

Companion KB: [kagent UI RBAC and running agents in separate namespaces](https://mastertheagent.com/solo/kagent-ui-rbac-namespaces/).

## Status

First built on its own kind cluster with 2026.11.2 on 9 Dec 2026, then run again end to end on
the POC cluster with 2026.12.0 on 9 Dec 2026. See `evidence/verification.md`.
