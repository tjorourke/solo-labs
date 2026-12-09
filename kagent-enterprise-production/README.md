# Install Solo Enterprise for kagent for production

Lab page: `index.html`. Part 2 of the install series. The Helm install of Solo Enterprise for
kagent 2026.12.0 and Agent Substrate 1.1.0-alpha2-c5e788ef with your own PostgreSQL, on a
kind cluster `kagent-prod` at Kubernetes 1.35, so Agent Substrate runs in certificate
compatibility mode. Enterprise only.

Needs kind, kubectl, helm 3, docker, jq, openssl, curl and `kubectl-ate` v1.1.0-alpha2, plus
`KAGENT_LICENSE_KEY`, `AGENTGATEWAY_LICENSE_KEY` and `ANTHROPIC_API_KEY` in your shell.

```bash
./setup.sh     # steps 1 to 7 (safe to run again)
./cleanup.sh   # delete the cluster and certs/
```

Or follow the page step by step after `source steps/env.sh`.

| Path | What |
|---|---|
| `kind/cluster.yaml` | Two-node kind cluster, Kubernetes 1.35 |
| `steps/env.sh` | Shared settings, lab-local `kubeconfig`, and the `kapply` helper |
| `steps/01..07-*.sh` | Cluster, CRDs, certificates, PostgreSQL, Agent Substrate, kagent, UI check on kind |
| `steps/08-publish-ui.sh` | Production only, not run by `setup.sh`: Gateway with TLS and the chart's HTTPRoute. Needs `UI_HOST`, `GATEWAY_CLASS`, `TLS_CERT_FILE`, `TLS_KEY_FILE` |
| `steps/09-oidc.sh` | Production only, not run by `setup.sh`: your own OIDC identity provider. Needs `OIDC_ISSUER`, `CONTROLLER_CLIENT_ID`, `CONTROLLER_CLIENT_SECRET`, `FRONTEND_CLIENT_ID`, `OIDC_ALLOWED_AUDIENCE` |
| `yaml/podcert-values.yaml` | Pod certificate controller with the `ate-ca` issuer on |
| `yaml/postgres.yaml`, `yaml/databases.sql` | In-cluster PostgreSQL, databases, roles and schemas |
| `yaml/substrate-*.yaml` | Agent Substrate values: atelet, database, bundled RustFS, control plane |
| `yaml/kagent-database-values.yaml`, `yaml/kagent-values.yaml` | kagent Enterprise values |

The in-cluster PostgreSQL runs one replica with no TLS and no backups. Swap it for your own
instance (for example Amazon RDS) and keep the roles, schemas and Secrets from step 4.
`certs/` holds private keys and is in `.gitignore`. No file in this folder holds a key or
password; the database passwords live only in the Secrets.

`yaml/kagent-values.yaml` runs three controller replicas with a PodDisruptionBudget, sets Worker
requests and limits, and gives the bundled ClickHouse a 20Gi volume on kind's `standard` class.
Both licences are in Secrets, not Helm values. Snapshots still go to the bundled RustFS, which
is for evaluation: the page lists what production needs instead (S3 or GCS, your own CA,
external PostgreSQL, upgrades).

UI on kind: http://127.0.0.1:18083/agents (set `UI_PORT` to change the port). This is a local
check only; the bundled identity provider signs everyone in as admin. Production uses steps 8 and 9.
