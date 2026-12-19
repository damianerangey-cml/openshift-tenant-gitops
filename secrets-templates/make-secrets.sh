#!/usr/bin/env bash
# Usage (values from your own shell, never from this repo):
#   KLIQUE_HUB_TOKEN=... TENANT=tenant-a KLIQUE_ACCESS_KEY=... KLIQUE_SECRET_KEY=... ./make-secrets.sh
#   KLIQUE_HUB_TOKEN=... ./make-secrets.sh argocd      # the Argo CD OCI repo secret, once
set -euo pipefail
: "${KLIQUE_HUB_TOKEN:?set KLIQUE_HUB_TOKEN}"
if [[ "${1:-}" == "argocd" ]]; then
  oc -n openshift-gitops apply -f - <<YAML
apiVersion: v1
kind: Secret
metadata:
  name: repo-kliqueai-oci
  labels: {argocd.argoproj.io/secret-type: repository}
stringData:
  type: helm
  name: kliqueai
  url: registry-1.docker.io/kliqueai
  enableOCI: "true"
  username: kliqueenterprise
  password: "${KLIQUE_HUB_TOKEN}"
YAML
  exit 0
fi
: "${TENANT:?set TENANT (tenant-a or tenant-b)}"
: "${KLIQUE_ACCESS_KEY:?}"; : "${KLIQUE_SECRET_KEY:?}"
oc -n "$TENANT" create secret docker-registry klique-registry \
  --docker-server=docker.io --docker-username=kliqueenterprise --docker-password="$KLIQUE_HUB_TOKEN" \
  --dry-run=client -o yaml | oc apply -f -
oc -n "$TENANT" create secret generic klique-daemon-credentials \
  --from-literal=orchestratork8sglue_key="$KLIQUE_ACCESS_KEY" \
  --from-literal=orchestratork8sglue_secret="$KLIQUE_SECRET_KEY" \
  --from-literal=clearml.conf='sdk {}' \
  --dry-run=client -o yaml | oc apply -f -
echo "secrets ready in $TENANT"
