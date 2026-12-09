# Verification, 9 Dec 2026

Cluster `kagent-ns-rbac` (kind v0.33.0, Kubernetes v1.37.0), Solo Enterprise for
kagent 2026.11.2 (stock UI image `solo-enterprise-ui-frontend:2026.11.2`), Agent
Substrate 1.1.0-alpha1-7354c972, Keycloak 26.3, model `claude-haiku-4-5`.
UI checks were run in a headless browser that signed in through Keycloak as each user.

| Step | Result |
| --- | --- |
| Keycloak issuer from the laptop and from a pod | Both `http://keycloak.localtest.me:18090/realms/kagent` |
| `kagent install --provider Anthropic` | Installed; controller, UI, ClickHouse, PostgreSQL, telemetry and `kagent-default` pool Running |
| Matt's profile | Issued by `http://keycloak.localtest.me:18090/realms/kagent` |
| Two namespaces | `namespace1-pool` and `namespace2-pool` READY 1; `risk-assistant` and `payments-assistant` Ready |
| Payments Harness pointed at `namespace1-pool` | Agent `ResolvedRefs False WorkerPoolNotFound`: `WorkerPool "namespace2/namespace1-pool" not found` |
| Chat before the credential policy | `403 Forbidden actor egress policy denied` |
| Chat after the credential policy | Agent answered |
| No policy, signed in as Matt | Both agents; picker lists all 11 namespaces |
| Admin policy only | `platform-admins` Accepted. Matt: 0 of 0 agents, empty picker. Tom: both agents, all namespaces |
| Matt's policy | `team-payments` Accepted. Matt: `payments-assistant` only, picker lists `namespace2` only |
| Matt opens `/agents/namespace1/risk-assistant/new` and sends a message | `GetAgent` Not authorized; `Could not start this conversation`, `Not authorized to access target Agent` |
| Matt chats with `payments-assistant` | Agent answered |
| Tom after both policies | Both agents; picker lists all 11 namespaces |
| Matt with `manage` on agents and agent templates, Create then Agent | `Could not load namespaces`, `Not authorized`. Not included as a lab step |

Stock 2026.11.2 UI result: with no `kagent:system-namespaces` grant, Matt's Agents
page loads and the namespace picker lists only `namespace2`. It does not show
"Could not load agents".
