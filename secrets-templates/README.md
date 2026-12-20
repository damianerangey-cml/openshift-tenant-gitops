# Secrets (never committed)

Created out of band by the platform team, per tenant namespace, before the daemon syncs.
`make-secrets.sh` creates them from values you pass in the environment; nothing is written to disk.

| Secret | Namespace | Keys | Source |
|---|---|---|---|
| `klique-registry` | tenant-a, tenant-b | `.dockerconfigjson` | Klique Docker Hub token (kliqueenterprise) |
| `klique-daemon-credentials` | tenant-a, tenant-b | `orchestratork8sglue_key`, `orchestratork8sglue_secret` | API key created in the tenant's Klique workspace (Settings > Workspace), revocable |
| `klique-gateway-credentials` | tenant-a, tenant-b | `api_key`, `api_secret` | API key for the tenant's Klique router, created in the tenant's Klique workspace, revocable |
| `klique-gateway-tls` | tenant-a, tenant-b | `tls.crt`, `tls.key` | the tenant's certificate for `router-<tenant>` and `*.router-<tenant>` (any CA; this build uses Let's Encrypt) |
| `resource-metrics-collector-ingest-auth` | klique-metrics | `access_key`, `secret_key` | platform-management credential for the PMC hardware ingest |
| `klique-charts` (ConfigMap) | klique-mirror | the Klique Helm charts + `index.yaml`, loaded into the on-prem chart mirror | none: copied once from the Klique chart registry |

In a real customer setup these come from Sealed Secrets or External Secrets (Vault, AWS Secrets Manager).
