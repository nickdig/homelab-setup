#!/usr/bin/env bash
# Show Nextcloud workload status and request the local status page.
set -euo pipefail

# shellcheck source=nextcloud/lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_cmd kubectl "Install kubectl. See nextcloud/README.md."
require_cmd curl "Install curl."
use_local_context

kubectl --context "${KUBE_CONTEXT}" -n nextcloud get pods,svc,pvc
echo
if ! curl -fsS --retry 12 --retry-delay 5 --retry-connrefused --max-time 15 \
  "http://localhost:${HOST_PORT}/status.php"; then
  echo >&2
  echo "Nextcloud is not responding at http://localhost:${HOST_PORT} yet." >&2
  echo "The first install can take several minutes. Run nextcloud/check.sh again." >&2
  exit 1
fi
echo
echo "Nextcloud is responding at http://localhost:${HOST_PORT}"
