# Klique tenant landing zones on OpenShift (GitOps)

Step 2 of Klique tenant onboarding, as the platform team runs it today.

1. **Klique (step 1):** the tenant is created in the Klique control plane, with its pools, quotas, RBAC and identity provider.
2. **OpenShift (step 2, this repo):** Argo CD creates the tenant's landing zone: namespace, network boundary,
   quota, storage class and service accounts. Then it installs the tenant's Klique daemon, which connects the two.

## Layout

```
bootstrap/            once per cluster: Argo CD rights, AppProject, ApplicationSets
platform/             shared ClusterRoles granting the nonroot-v2 / anyuid SCCs (bound per namespace)
tenants/base/         what every tenant gets
  serviceaccounts     klique-daemon, klique-task
  rbac                SCC bindings, in the tenant's namespace only
  networkpolicies     default deny; allow same namespace, DNS, Kubernetes API (daemon only), internet 443/80
  resourcequota       CPU, memory, GPU slices (4 of 8 = 0.5 A10G), storage; blocks other storage classes
  limitrange          defaults so every pod counts against the quota
tenants/tenant-a|b/   namespace + the tenant's own encrypted StorageClass (own KMS key)
components/udn/       optional: a primary User Defined Network per tenant (not yet tested on 5.0)
daemon-values/        the Klique daemon config per tenant: queue -> namespace, resources, GPU share, storage, node
secrets-templates/    how the out-of-band secrets are made (nothing secret is in this repo)
kms-keys.sh           creates the two tenant KMS keys and writes their ARNs into the StorageClasses
```

## Order

1. Cluster prerequisites: NFD + NVIDIA GPU Operator (with the Klique fractional GPU device-plugin config),
   the Klique fractional GPU injector, OpenShift GitOps. GPU node labelled `klique/gpu=a10g`.
2. Repo: `https://github.com/damianerangey-cml/openshift-tenant-gitops` (public, so Argo CD needs no git credentials).
   To use your own copy, fork it and change the URL in `bootstrap/`.
3. `./kms-keys.sh` (fills `__KMS_KEY_ARN_TENANT_A__` / `_B__`), commit.
4. `oc apply -k bootstrap/`; `KLIQUE_HUB_TOKEN=... secrets-templates/make-secrets.sh argocd`.
5. Klique side: give each tenant a pool and GPU/CPU profiles for the OpenShift capacity; put each tenant's queue names into
   `daemon-values/tenant-*.yaml` (`__GPU_QUEUE__`, `__CPU_QUEUE__`), commit.
6. **On camera:** sync `landing-zone-tenant-a` and `-b` (the namespaces appear). Create each tenant's secrets
   (`make-secrets.sh`), sync `klique-daemon-tenant-a` and `-b`. The workers appear in the PMC and in each tenant's Klique UI.

## What a viewer can check on screen

| Claim | Check |
|---|---|
| Work lands in the right tenant | `oc get pods -n tenant-a -l klique.ai/role=task` |
| Two tenants share one GPU node | `oc get pods -A -o wide --field-selector spec.nodeName=<gpu-node> -l klique.ai/role=task` |
| Each gets half the GPU, enforced | `oc describe quota -n tenant-a` (nvidia.com/gpu-0 used 4 of 4) |
| Tenants can't reach each other | `oc rsh` into a tenant A task pod, curl a tenant B pod IP: times out |
| Storage is per tenant | the PVC's StorageClass is `tenant-a-gp3`; a PVC on `tenant-b-gp3` in tenant-a is refused by quota |
| Users never touch Kubernetes | they only use the Klique UI; no tenant has an OpenShift login |

## Status

Every manifest renders with `oc kustomize`, and the daemon values with `helm template` against the Klique
orchestrator chart 0.9.2. First apply on OpenShift 5.0 in progress.
