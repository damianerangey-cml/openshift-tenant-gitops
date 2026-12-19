#!/usr/bin/env bash
# One customer-managed KMS key per tenant, then write its ARN into that tenant's StorageClass.
# Run once per cluster from the repo root. The EBS CSI driver's IAM identity must be allowed to use
# the keys: the script adds it to each key policy (cluster created in Mint mode: an IAM user
# named <infra-id>-aws-ebs-csi-driver-operator-...).
set -euo pipefail
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
CSI_USER=$(aws iam list-users --query "Users[?contains(UserName,'aws-ebs-csi-driver-operator')].Arn | [0]" --output text)
[ "$CSI_USER" != None ] || { echo "EBS CSI driver IAM user not found"; exit 1; }
for T in a b; do
  POLICY=$(cat <<JSON
{"Version":"2012-10-17","Statement":[
 {"Sid":"Root","Effect":"Allow","Principal":{"AWS":"arn:aws:iam::${ACCOUNT}:root"},"Action":"kms:*","Resource":"*"},
 {"Sid":"EbsCsi","Effect":"Allow","Principal":{"AWS":"${CSI_USER}"},
  "Action":["kms:Encrypt","kms:Decrypt","kms:ReEncrypt*","kms:GenerateDataKey*","kms:DescribeKey","kms:CreateGrant"],"Resource":"*"}]}
JSON
)
  ARN=$(aws kms create-key --description "klique-ocp tenant-$T volumes" \
        --tags TagKey=purpose,TagValue=klique-openshift-tenants TagKey=tenant,TagValue=tenant-$T \
        --policy "$POLICY" --query KeyMetadata.Arn --output text)
  aws kms create-alias --alias-name "alias/klique-ocp-tenant-$T" --target-key-id "$ARN"
  U=$(echo $T | tr a-z A-Z)
  sed -i.bak "s#__KMS_KEY_ARN_TENANT_${U}__#alias/klique-ocp-tenant-$T#" "tenants/tenant-$T/storageclass.yaml" && rm "tenants/tenant-$T/storageclass.yaml.bak"
  echo "tenant-$T -> $ARN"
done
