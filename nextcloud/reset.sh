#!/usr/bin/env bash
# Delete the local k3s cluster and the Nextcloud data stored in it.
set -euo pipefail

# shellcheck source=nextcloud/lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_cmd k3d "Install k3d v5.9.0. See nextcloud/README.md."

if cluster_exists; then
  k3d cluster delete "${CLUSTER_NAME}"
  echo "Deleted k3d cluster ${CLUSTER_NAME} and its volume data."
else
  echo "k3d cluster ${CLUSTER_NAME} is already gone."
fi
echo "Passwords in nextcloud/.env were left in place."
echo "Start clean with nextcloud/cluster-up.sh and nextcloud/deploy.sh."
