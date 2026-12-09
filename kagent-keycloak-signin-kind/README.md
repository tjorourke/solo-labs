# Add Keycloak sign-in to Solo Enterprise for kagent

Lab page: `index.html`. Part 3 of the install series. Replaces the bundled identity provider
of a running Solo Enterprise for kagent install with Keycloak 26.3: realm `kagent`, users `tom`
(group `kagent-admins`) and `matt` (group `team-payments`), the `groups` claim, and one
`helm upgrade --reuse-values` from the Solo Keycloak guide. Enterprise only.

Runs on the POC lab's cluster by default: keep this folder next to `../kagent-enterprise-poc-kind/`
and the scripts use its `kubeconfig`, so your kube context is unchanged. For another cluster, such
as the production lab's, set `KUBECONFIG_LAB` and `UI_URL`.

Needs kubectl, helm 3, jq, curl and openssl, ports 18091 (Keycloak) and 18093 (UI) free on your
laptop, and these in your shell: `TOM_PASSWORD`, `MATT_PASSWORD`, `KC_ADMIN_PASSWORD` (read them
with `read -rs`) and `KAGENT_OIDC_CLIENT_SECRET` (`openssl rand -hex 16`). The scripts check they
are set and never print them.

```bash
./scripts/quick.sh up         # prereqs, Keycloak, DNS, connect, verify
./scripts/quick.sh test       # verify only; then sign in at http://localhost:18093 by hand
./scripts/quick.sh teardown   # bundled sign-in back, Keycloak and the DNS rewrite removed
```

| Path | What |
|---|---|
| `keycloak/realm-kagent.json` | Realm, groups, users, the two clients and the audience and groups mappers. Passwords, the client secret and the UI address are `${...}` placeholders filled at import |
| `keycloak/keycloak.yaml` | Keycloak 26.3 in dev mode, ClusterIP Service on 18091, issuer `http://keycloak.localtest.me:18091` |
| `yaml/kagent-oidc-values.yaml` | The Keycloak guide's Helm values plus `enterprise.rbac.groupsClaim: groups` |
| `scripts/env.sh` | Shared settings: kubeconfig, `UI_URL`, `KEYCLOAK_PORT`, and the UI forward check |
| `scripts/00-prereqs.sh` | Tools, the `kagent` release and the passwords |
| `scripts/01-keycloak.sh` | Namespace, Secret, realm ConfigMap, Keycloak, and a port-forward to 127.0.0.1:18091 |
| `scripts/02-dns.sh` | Lab-only CoreDNS rewrite for `keycloak.localtest.me` (added once), checked from a pod |
| `scripts/03-connect.sh` | `kagent-oidc-secret` and the `helm upgrade --reuse-values`; prints each controller pod's containers |
| `scripts/04-verify.sh` | Issuer from laptop and cluster, Helm values, no bundled `idp` container, UI answers; prints PASS |
| `scripts/99-remove.sh` | Issuer back to empty (bundled provider), chart defaults for `secretRef` and `groupsClaim`, Keycloak, forward and rewrite removed |

`keycloak.localtest.me` and the CoreDNS rewrite are lab devices, not from Solo's docs. A real
identity provider has a name that works from every browser and pod, and serves HTTPS.
