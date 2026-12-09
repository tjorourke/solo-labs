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

# Re-run on 2026.12.0, 9 Dec 2026

Cluster `kagent` from the POC lab (kind v0.33.0, Kubernetes v1.37.0), Solo Enterprise for
kagent 2026.12.0, Agent Substrate 1.1.0-alpha2-c5e788ef, Keycloak 26.3 from the Keycloak lab
(issuer `http://keycloak.localtest.me:18091/realms/kagent`), model `claude-haiku-4-5`.
The worker image in both team files was changed to `ateworker-gvisor:v1.1.0-alpha2-c5e788ef`,
the image of the POC's `kagent-default` pool. UI checks ran in a headless Chrome that signed
in through Keycloak as each user. The earlier evidence above is kept as it was.

| Step | Result on 2026.12.0 |
| --- | --- |
| Step 0 checks | All `kagent` pods Running; controller pod containers `controller`; `groupsClaim: groups` |
| Two namespaces | `namespace1-pool` and `namespace2-pool` READY 1; `risk-assistant` and `payments-assistant` Ready (the cluster also has the Agent Builder lab's `weather-agent` in `kagent`) |
| Payments Harness pointed at `namespace1-pool` | Same: `ResolvedRefs False WorkerPoolNotFound`, `WorkerPool "namespace2/namespace1-pool" not found` |
| Chat before the credential policy (Tom) | Same: `403 Forbidden actor egress policy denied` |
| Chat after the credential policy (Tom) | Agent answered |
| No policy, signed in as Matt | 3 of 3 agents (including `weather-agent`); picker lists 12 namespaces (adds `keycloak` and `weather-mcp`) |
| Admin policy only | `platform-admins` Accepted. Matt: 0 of 0 agents, empty picker, "You do not have access to conversation counts". Tom: all agents, 12 namespaces |
| Matt's policy | `team-payments` Accepted. Matt: `payments-assistant` only, picker lists `namespace2` only |
| Matt opens `/agents/namespace1/risk-assistant/new` and sends a message | Same: `Could not start this conversation`, `Not authorized to access target Agent` |
| Matt chats with `payments-assistant` | Agent answered |
| Tom after both policies | All agents; picker lists 12 namespaces; chat with `risk-assistant` answered; `payments-assistant` shows 3 conversations, including Matt's |
| Matt with `manage` on agents and agent templates, opens `/agents/new` | Different wording: "You do not have access to namespaces", no form. Policy restored afterwards |
| Undo or remove | Both policies and both namespaces deleted; Substrate `namespacePolicies` back to `kagent` only |

Screenshots were not retaken. Matt's picker on 2026.12.0 shows the same content as
`img/matt-namespace-picker.png`; the 2026.12.0 UI labels the top-right button **New** instead of
**Create** and says "conversation" where 2026.11.2 said "chat". The captions name 2026.11.2.
