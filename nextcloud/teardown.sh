#!/usr/bin/env bash
# Remove Nextcloud from the local k3s cluster. The cluster keeps running.
set -euo pipefail

# shellcheck source=nextcloud/lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_cmd kubectl "Install kubectl. See nextcloud/README.md."
use_local_context

if kubectl --context "${KUBE_CONTEXT}" get namespace nextcloud >/dev/null 2>&1; then
  kubectl --context "${KUBE_CONTEXT}" delete namespace nextcloud --timeout=180s
  echo "Deleted namespace nextcloud, including its workloads and volumes."
else
  echo "Namespace nextcloud is already gone."
fi
