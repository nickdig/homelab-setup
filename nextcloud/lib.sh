#!/usr/bin/env bash
# Shared settings for the local Nextcloud k3s scripts.
# Sourced by the scripts in this directory. Do not execute directly.

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "Source this file from the nextcloud scripts. Do not run it directly." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="nextcloud"
KUBE_CONTEXT="k3d-${CLUSTER_NAME}"
HOST_PORT="8080"
# Callers that source this file read these variables.
export ROOT CLUSTER_NAME KUBE_CONTEXT HOST_PORT

require_cmd() {
  local cmd="$1"
  local hint="$2"
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "Required command not found: ${cmd}" >&2
    echo "${hint}" >&2
    exit 1
  fi
}

cluster_exists() {
  local listing
  listing="$(k3d cluster list -o json)"
  grep -Eq "\"name\"[[:space:]]*:[[:space:]]*\"${CLUSTER_NAME}\"" <<<"${listing}"
}

use_local_context() {
  require_cmd kubectl "Install kubectl. See nextcloud/README.md."
  if ! kubectl config get-contexts -o name | grep -qx "${KUBE_CONTEXT}"; then
    echo "Kubernetes context ${KUBE_CONTEXT} was not found." >&2
    echo "Start the local cluster with nextcloud/cluster-up.sh." >&2
    exit 1
  fi
  kubectl config use-context "${KUBE_CONTEXT}" >/dev/null
}
