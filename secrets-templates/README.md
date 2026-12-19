# Secrets (never committed)

Created out of band by the platform team, per tenant namespace, before the daemon syncs.
`make-secrets.sh` creates them from values you pass in the environment; nothing is written to disk.

| Secret | Namespace | Keys | Source |
|---|---|---|---|
| `klique-registry` | tenant-a, tenant-b | `.dockerconfigjson` | Klique Docker Hub token (kliqueenterprise) |
| `klique-daemon-credentials` | tenant-a, tenant-b | `orchestratork8sglue_key`, `orchestratork8sglue_secret`, `clearml.conf` | API key created in the tenant's Klique workspace (Settings > Workspace), revocable |
| `repo-kliqueai-oci` | openshift-gitops | Argo CD helm OCI repository | same Docker Hub token |

In a real customer setup these come from Sealed Secrets or External Secrets (Vault, AWS Secrets Manager).
