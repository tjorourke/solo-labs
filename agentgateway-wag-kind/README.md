# Workload Authorization Grant with Solo Enterprise for agentgateway

Acme runs two background agents, `report-builder` and `ticket-triager`, that read the
support tickets API. Each agent sends only its own workload credential (a SPIFFE JWT-SVID
stand-in). Solo Enterprise for agentgateway does the rest:

1. **Leg 1, RFC 8693 token exchange** at the platform's Workload Identity Provider (WIP):
   workload credential in, Workload Authorization Grant (WAG) out.
2. **Leg 2, RFC 7523 `jwt-bearer`** at the API's authorisation server (AS): WAG in, access
   token for the tickets API out. No client secret.

agentgateway calls the API with the access token and caches it per workload credential.
The agent never holds the WAG or the access token.

The full walkthrough, with the output of every step, is in [index.html](index.html).

## Set up WAG step by step

1. **Set up a Workload Identity Provider (WIP)** that checks each agent's workload
   credential and issues WAGs through RFC 8693 token exchange.
2. **Register the WIP once on the authorisation server** in front of the API, with
   RFC 7523 `jwt-bearer`, RFC 8707 `resource` checks and `jti` replay tracking.
3. **Configure `backendAuth.workloadAuthorizationGrant`** in Solo Enterprise for
   agentgateway.
4. **Give each agent its own workload credential** and send its calls through agentgateway.
5. **Check the exchange and the failure paths.**

## Layout

| Path | What it is |
|---|---|
| `yaml/00-namespace.yaml` | Namespace `wag-lab` |
| `yaml/10-wag-services-configmap.yaml` | The upstream Bun services (`start.ts`, `wip.ts`, `authorization-server.ts`, `api.ts`) |
| `yaml/20-agentgateway-configmap.yaml` | agentgateway standalone `config.yaml` with `backendAuth.workloadAuthorizationGrant` |
| `yaml/30-wag-platform.yaml` | Deployment `wag-platform` (Bun + agentgateway containers in one pod) and its Service |
| `src/wag-services/` | The same four TypeScript files, copied from [agentgateway `examples/traffic-workload-authz-grant/local`](https://github.com/agentgateway/agentgateway/tree/main/examples/traffic-workload-authz-grant/local) (Apache 2.0) at commit `e561e52` |
| `scripts/quick.sh` | `up`, `test`, `status`, `teardown` |
| `diagrams/wag-overview.svg` | The five components and the one-time WIP trust at the AS |
| `diagrams/wag-sequence.svg` | The two-leg exchange step by step (`gen-diagrams.py` regenerates both) |
| `screenshots/` | The agentgateway admin page and `config_dump` |

Bun is a fast runtime for JavaScript and TypeScript, like Node.js. It runs the three
stand-in services, taken unchanged from `examples/traffic-workload-authz-grant/local`:

- `wip.ts` (port 8701): the local Workload Identity Provider, which hands out workload
  credentials and issues 60-second WAGs.
- `authorization-server.ts` (port 8702): the local authorisation server, which trusts the
  WIP, rejects replayed WAGs and returns scoped access tokens.
- `api.ts` (port 8703): the sample tickets API, which checks the access token and returns
  its claims.

Everything except the agent runs in one pod. The Bun services bind `127.0.0.1` and use
`http://localhost` issuers, and `@agentregistrar/wag` only accepts plain HTTP for
localhost, so sharing the pod's network namespace keeps the upstream URLs unchanged. The
services are a teaching aid: keys live in memory and are regenerated on every restart.

## The WIP and authorisation server

`wip.ts` (issuer `http://localhost:8701`) accepts workload credentials signed by the
cluster key with `iss` `https://cluster.acme.example` and a `sub` under
`spiffe://acme.example/`, and answers RFC 8693 token exchange with
`requested_token_type=urn:ietf:params:oauth:token-type:wag` by signing a 60-second ES256
WAG (`typ: oauth-wag+jwt`). `authorization-server.ts` (issuer `http://localhost:8702`) is
`createWagTokenEndpoint` from `@agentregistrar/wag@0.2.0` with one provider registration,
`acme-platform`, for that WIP and zero per-agent clients. It redeems WAGs with RFC 7523
`jwt-bearer` plus a required RFC 8707 `resource` (`http://localhost:8703`) and issues an
RFC 9068 `at+jwt`.

In production the WIP needs RFC 8693 exchange that issues the WAG token type, and the AS
needs one-time WIP trust, clientless `jwt-bearer`, `resource` and `jti` replay tracking.
The detail is in the "How the WIP and the authorisation server are set up" section of [index.html](index.html).

## Run it

Needs a kind cluster (the script creates `agw-wag` if it does not exist), `kubectl`, `curl`,
`jq`, `openssl` and a Solo Enterprise for agentgateway licence key.

```bash
export AGENTGATEWAY_LICENSE_KEY=<your licence key>   # or: export SECRETS_FILE=/path/to/secrets-envs.sh
./scripts/quick.sh up
./scripts/quick.sh test
```

`CLUSTER` picks a different kind cluster (default `agw-wag`; the context is `kind-$CLUSTER`).

The Enterprise image refuses to start without a licence. The standalone binary reads it from
`ENTERPRISE_AGENTGATEWAY_LICENSE_KEY`, so `up` creates the Secret `agentgateway-enterprise`
with that key and a generated `SESSION_KEY`. Without `SESSION_KEY` agentgateway tries to
write a session key back into `config.yaml`, which is a read-only ConfigMap mount here. The
key is passed through a shell builtin and never printed.

`test` port-forwards to local ports 23040, 28701 and 28702 and checks:

| Check | Expected |
|---|---|
| WIP and AS metadata issuers | `http://localhost:8701`, `http://localhost:8702` |
| No credential | 400 |
| `report-builder` credential `sub` | `spiffe://acme.example/ns/agents/sa/report-builder` |
| Call with the credential | 200; token `aud` `http://localhost:8703`, `scope` `tickets:read`, `sub` `acme-platform:<url-encoded SPIFFE ID>`; credential not forwarded |
| WIP and AS logs | one WAG issued, one access token issued |
| Same credential again | 200, AS exchange count unchanged |
| `ticket-triager`, never seen before | 200, listed in `GET /agents` |
| Expired credential (`ttl=-60`) | 401, refused by agentgateway itself |
| Forged credential (`forge=1`) | 401, refused by the WIP with `invalid_grant` |
| `/wrong-resource` | 502, refused by the AS with `invalid_target` |

Result on 19 December 2026 against `agw-wag`: `19 passed, 0 failed`.

## Differences from the upstream example

- The upstream `try-it.sh` expects 400 for a forged credential. Enterprise 2026.12.2
  returns 401 (`www-authenticate: Bearer error="invalid_token"`). The WIP's own answer is
  400 `invalid_grant` either way.
- The access token's `sub` is `acme-platform:` followed by the URL-encoded SPIFFE ID: the
  AS keys agents by provider and subject.

## Clean up

```bash
./scripts/quick.sh teardown
```

Deletes the `wag-lab` namespace, then reads the state back and fails if the namespace or
any `wag-platform` pod is still present. The kind cluster is left running; delete it
yourself with `kind delete cluster --name agw-wag` when you no longer need it.
