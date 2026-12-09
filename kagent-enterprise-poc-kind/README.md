# Install Solo Enterprise for kagent for a POC

Lab page: `index.html`. Part 1 of the install series. A two-node kind cluster `kagent` on
Kubernetes 1.37 and one `kagent install` command, which installs the kagent and Agent
Substrate charts and an evaluation PostgreSQL. Enterprise only.

Needs kind v0.32.0 or later (set `KIND` for another binary), kubectl, helm 3, docker, curl
and shasum, plus these in your shell: `KAGENT_LICENSE_KEY`, `AGENTGATEWAY_LICENSE_KEY`,
`ANTHROPIC_API_KEY`. The scripts check they are set and never print them.

```bash
./scripts/quick.sh up         # prereqs, cluster, install, UI forward, verify
./scripts/quick.sh test       # verify only
./scripts/quick.sh teardown   # delete the cluster
```

| Path | What |
|---|---|
| `kind/cluster.yaml` | Two-node kind cluster, Kubernetes 1.37 |
| `yaml/kagent-values.yaml` | Extra Helm values for the kagent release (kagent-tools on) |
| `scripts/env.sh` | Shared settings; writes a lab-local `kubeconfig`, so your context is unchanged |
| `scripts/00-prereqs.sh` | Tools, kind version, keys, and the kagent CLI 2026.12.0 into `bin/` |
| `scripts/01-cluster.sh` | Create the cluster (skips if it exists) and check the certificate APIs |
| `scripts/02-install.sh` | Write the CLI config and run `kagent install`. Running it again re-applies the same releases; to upgrade, export to Helm and follow the upgrade guide |
| `scripts/03-ui.sh` | Port-forward the UI to http://127.0.0.1:18093 in the background |
| `scripts/04-verify.sh` | Releases, pods, evaluation database, worker pool, licence state and UI; prints PASS (and WARN if the licence is not Licensed) |
| `scripts/99-cleanup.sh` | Stop the forward and delete the cluster |

The evaluation database is one replica on a 500Mi volume with certificate sign-in, has no
pgvector, is not copied if you move to your own database, and is removed by `kagent uninstall`.
The bundled ClickHouse uses an emptyDir, so traces are lost when its pod restarts. For your own PostgreSQL use `../kagent-enterprise-production/`.
`kagent install` writes the licence keys and the model key into the Helm release values.
