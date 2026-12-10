#!/usr/bin/env bash
# One-time manual bootstrap: remote state backends for both Terraform stacks.
# Run after `source ./env.sh`, `az login` and `aws configure`.
set -euo pipefail

# Refuse to run outside the isolated environment.
case "${AWS_CONFIG_FILE:-}" in
  */masters-multicloud/.isolated/*) ;;
  *) echo "Run 'source ~/masters-multicloud/env.sh' first." >&2; exit 2 ;;
esac

LOC=${LOC:-northeurope}
AWS_REGION=eu-west-1
SUB=$(az account show --query id -o tsv)
ACCT=$(aws sts get-caller-identity --query Account --output text)
SUFFIX=$(echo -n "$SUB" | shasum | cut -c1-6)

RG=rg-tfstate
SA="sttfstate${SUFFIX}"
BUCKET="tfstate-${ACCT}-${AWS_REGION}"

echo "Azure subscription: $SUB"
echo "AWS account:        $ACCT"
read -r -p "Create state backends? [y/N] " ok
[ "$ok" = y ] || exit 1

az group create -n "$RG" -l "$LOC" -o none
az storage account create -n "$SA" -g "$RG" -l "$LOC" \
  --sku Standard_LRS --min-tls-version TLS1_2 \
  --allow-blob-public-access false -o none
az storage container create -n tfstate --account-name "$SA" \
  --auth-mode login -o none

aws s3api create-bucket --bucket "$BUCKET" --region "$AWS_REGION" \
  --create-bucket-configuration LocationConstraint="$AWS_REGION" >/dev/null
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled

aws dynamodb create-table --table-name tfstate-lock \
  --billing-mode PAY_PER_REQUEST --region "$AWS_REGION" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH >/dev/null

echo "Azure state: rg=$RG storage=$SA container=tfstate"
echo "AWS state:   bucket=$BUCKET lock=tfstate-lock"
