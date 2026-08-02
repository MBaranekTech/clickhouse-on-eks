#!/usr/bin/env bash

set -Eeuo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly REPOSITORY_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
readonly MANIFEST_DIR="${REPOSITORY_ROOT}/manifests/demo"
readonly NAMESPACE="clickhouse-demo"
readonly STORAGE_CLASS="gp3"

require_command() {
  command -v "${1}" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "${1}" >&2
    exit 1
  }
}

require_command kubectl

if [[ -z "${CLICKHOUSE_ADMIN_PASSWORD:-}" ]]; then
  printf '%s\n' 'CLICKHOUSE_ADMIN_PASSWORD is required.' >&2
  printf '%s\n' 'Example: CLICKHOUSE_ADMIN_PASSWORD="$(openssl rand -base64 32)" ./scripts/deploy-demo.sh' >&2
  exit 1
fi

if ! kubectl get customresourcedefinition \
  clickhouseinstallations.clickhouse.altinity.com >/dev/null 2>&1; then
  printf '%s\n' 'ClickHouseInstallation CRD not found. Run scripts/install-operator.sh first.' >&2
  exit 1
fi

if ! kubectl get storageclass "${STORAGE_CLASS}" >/dev/null 2>&1; then
  printf 'StorageClass %s was not found. Edit storageClassName in %s.\n' \
    "${STORAGE_CLASS}" "${MANIFEST_DIR}/clickhouse-installation.yaml" >&2
  exit 1
fi

printf 'Kubernetes context: %s\n' "$(kubectl config current-context)"
printf 'Creating namespace and credentials...\n'

kubectl apply --filename "${MANIFEST_DIR}/namespace.yaml"

kubectl create secret generic clickhouse-credentials \
  --namespace "${NAMESPACE}" \
  --from-literal="admin-password=${CLICKHOUSE_ADMIN_PASSWORD}" \
  --dry-run=client \
  --output yaml | kubectl apply --filename -

printf 'Applying ClickHouse demo manifests...\n'
kubectl apply --kustomize "${MANIFEST_DIR}"

printf 'Waiting for the ClickHouse pod to become ready...\n'
kubectl wait \
  --namespace "${NAMESPACE}" \
  --selector clickhouse.altinity.com/chi=clickhouse-demo \
  --for=condition=Ready \
  pod \
  --timeout=10m

printf '\nDemo deployed. Run scripts/verify-demo.sh next.\n'
