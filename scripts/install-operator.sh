#!/usr/bin/env bash

set -Eeuo pipefail

readonly RELEASE_NAME="${OPERATOR_RELEASE_NAME:-clickhouse-operator}"
readonly NAMESPACE="${OPERATOR_NAMESPACE:-clickhouse-operator}"
readonly CHART_VERSION="${OPERATOR_CHART_VERSION:-}"

require_command() {
  command -v "${1}" >/dev/null 2>&1 || {
    printf 'Required command not found: %s\n' "${1}" >&2
    exit 1
  }
}

require_command helm
require_command kubectl

printf 'Kubernetes context: %s\n' "$(kubectl config current-context)"
printf 'Installing Altinity ClickHouse Operator in namespace %s...\n' "${NAMESPACE}"

helm repo add clickhouse-operator https://helm.altinity.com --force-update
helm repo update clickhouse-operator

helm_args=(
  upgrade
  --install
  "${RELEASE_NAME}"
  clickhouse-operator/altinity-clickhouse-operator
  --namespace "${NAMESPACE}"
  --create-namespace
  --wait
  --timeout 5m
)

if [[ -n "${CHART_VERSION}" ]]; then
  helm_args+=(--version "${CHART_VERSION}")
else
  printf '%s\n' 'Warning: OPERATOR_CHART_VERSION is not set; Helm will select the latest chart.' >&2
fi

helm "${helm_args[@]}"

kubectl wait \
  --for=condition=Established \
  customresourcedefinition/clickhouseinstallations.clickhouse.altinity.com \
  --timeout=2m

printf '\nOperator pods:\n'
kubectl get pods --namespace "${NAMESPACE}"
