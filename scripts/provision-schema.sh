#!/usr/bin/env bash
set -euo pipefail

stack_dir="$1"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"

output() {
  terraform -chdir="$stack_dir" output -raw "$1"
}

ENVIRONMENT="$(output schema)"
CLUSTER_NAME="$(output cluster_name)"
PROVISIONER_ROLE_ARN="$(output provisioner_role_arn)"
MASTER_SECRET_ARN="$(output master_secret_arn)"
APP_SECRET_ARN="$(output app_secret_arn)"
AUTH_SECRET_ARN="$(output auth_secret_arn)"
DB_ADDRESS="$(output db_address)"
DB_PORT="$(output db_port)"
DB_NAME="$(output db_name)"
AWS_REGION="${AWS_REGION:?AWS_REGION ausente}"
export ENVIRONMENT PROVISIONER_ROLE_ARN MASTER_SECRET_ARN APP_SECRET_ARN AUTH_SECRET_ARN DB_ADDRESS DB_PORT DB_NAME AWS_REGION

aws eks update-kubeconfig --name "$CLUSTER_NAME" --region "$AWS_REGION" >/dev/null

kubectl -n "$ENVIRONMENT" create configmap db-provisioner \
  --from-file="$repo_root/k8s/fetch-secrets.sh" \
  --from-file="$repo_root/k8s/provision.sh" \
  --from-file="$repo_root/k8s/provision.sql" \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl -n "$ENVIRONMENT" delete job db-provisioner --ignore-not-found --wait=true

envsubst "\${ENVIRONMENT} \${PROVISIONER_ROLE_ARN} \${MASTER_SECRET_ARN} \${APP_SECRET_ARN} \${AUTH_SECRET_ARN} \${DB_ADDRESS} \${DB_PORT} \${DB_NAME} \${AWS_REGION}" \
  < "$repo_root/k8s/provision-job.yaml" | kubectl apply -f -

status=0
kubectl -n "$ENVIRONMENT" wait job/db-provisioner --for=condition=Complete --timeout=300s || status=$?

kubectl -n "$ENVIRONMENT" logs job/db-provisioner --all-containers=true --prefix=true || true

if [ "$status" -ne 0 ]; then
  kubectl -n "$ENVIRONMENT" describe job/db-provisioner || true
  kubectl -n "$ENVIRONMENT" get events --sort-by=.lastTimestamp || true
  exit "$status"
fi

echo "schema ${ENVIRONMENT} provisionado"
