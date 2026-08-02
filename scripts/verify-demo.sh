#!/usr/bin/env bash

set -Eeuo pipefail

readonly NAMESPACE="clickhouse-demo"
readonly CHI_NAME="clickhouse-demo"

require_command() {
  command -v "${1}" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "${1}" >&2
    exit 1
  }
}

require_command base64
require_command kubectl

kubectl wait \
  --namespace "${NAMESPACE}" \
  --selector "clickhouse.altinity.com/chi=${CHI_NAME}" \
  --for=condition=Ready \
  pod \
  --timeout=10m

pod_name="$(kubectl get pod \
  --namespace "${NAMESPACE}" \
  --selector "clickhouse.altinity.com/chi=${CHI_NAME}" \
  --output jsonpath='{.items[0].metadata.name}')"

if [[ -z "${pod_name}" ]]; then
  printf 'No ClickHouse pod found in namespace %s.\n' "${NAMESPACE}" >&2
  exit 1
fi

admin_password="$(kubectl get secret clickhouse-credentials \
  --namespace "${NAMESPACE}" \
  --output jsonpath='{.data.admin-password}' | base64 --decode)"

printf 'ClickHouseInstallation:\n'
kubectl get clickhouseinstallation "${CHI_NAME}" --namespace "${NAMESPACE}"

printf '\nPods:\n'
kubectl get pods --namespace "${NAMESPACE}" --output wide

printf '\nServices:\n'
kubectl get services --namespace "${NAMESPACE}"

printf '\nPersistentVolumeClaims:\n'
kubectl get persistentvolumeclaims --namespace "${NAMESPACE}"

printf '\nClickHouse query:\n'
kubectl exec --namespace "${NAMESPACE}" "${pod_name}" -- \
  clickhouse-client \
  --user admin \
  --password "${admin_password}" \
  --query "SELECT version() AS version, hostName() AS host, uptime() AS uptime_seconds FORMAT PrettyCompact"
