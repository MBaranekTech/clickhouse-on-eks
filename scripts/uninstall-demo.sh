#!/usr/bin/env bash

set -Eeuo pipefail

readonly NAMESPACE="clickhouse-demo"
readonly CHI_NAME="clickhouse-demo"
readonly EXPECTED_CONFIRMATION="delete-clickhouse-demo"

require_command() {
  command -v "${1}" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "${1}" >&2
    exit 1
  }
}

require_command kubectl

confirmation="${CONFIRM_DELETE:-}"

if [[ "${confirmation}" != "${EXPECTED_CONFIRMATION}" ]]; then
  printf 'This will delete namespace %s and its namespaced resources.\n' "${NAMESPACE}"
  printf '%s\n' 'Retained PersistentVolumes or EBS volumes may remain.'
  read -r -p "Type ${EXPECTED_CONFIRMATION} to continue: " confirmation
fi

if [[ "${confirmation}" != "${EXPECTED_CONFIRMATION}" ]]; then
  printf '%s\n' 'Confirmation did not match; nothing was deleted.' >&2
  exit 1
fi

printf 'Deleting ClickHouseInstallation %s...\n' "${CHI_NAME}"
kubectl delete clickhouseinstallation "${CHI_NAME}" \
  --namespace "${NAMESPACE}" \
  --ignore-not-found \
  --wait=true

printf 'Deleting namespace %s...\n' "${NAMESPACE}"
kubectl delete namespace "${NAMESPACE}" --ignore-not-found --wait=true

printf '\nThe operator was not removed. Inspect retained volumes before deleting them:\n'
kubectl get persistentvolumes
