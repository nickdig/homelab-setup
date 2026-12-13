#!/usr/bin/env bash
# Start the local k3s cluster that hosts Nextcloud.
set -euo pipefail

# shellcheck source=nextcloud/lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_cmd docker "Install Docker and start its daemon."
require_cmd k3d "Install k3d v5.9.0: curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | TAG=v5.9.0 bash"
require_cmd kubectl "Install kubectl. See nextcloud/README.md."

if ! docker info >/dev/null 2>&1; then
  echo "Docker is installed, but the daemon is not reachable." >&2
  exit 1
fi

if cluster_exists; then
  echo "k3d cluster ${CLUSTER_NAME} already exists."
else
  k3d cluster create "${CLUSTER_NAME}" \
    --servers 1 \
    --agents 0 \
    --port "${HOST_PORT}:80@loadbalancer" \
    --k3s-arg "--disable=traefik@server:0" \
    --wait
fi

kubectl config use-context "${KUBE_CONTEXT}" >/dev/null
kubectl --context "${KUBE_CONTEXT}" wait --for=condition=Ready node --all --timeout=180s
echo "Local k3s is ready. Nextcloud will be published at http://localhost:${HOST_PORT}"
