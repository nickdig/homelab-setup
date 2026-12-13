#!/usr/bin/env bash
# Deploy Nextcloud and MariaDB into the local k3s cluster.
set -euo pipefail

# shellcheck source=nextcloud/lib.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

require_cmd kubectl "Install kubectl. See nextcloud/README.md."
use_local_context

env_file="${ROOT}/.env"
if [[ ! -f "${env_file}" ]]; then
  echo "Missing ${env_file}." >&2
  echo "Copy nextcloud/.env.example to nextcloud/.env and set passwords." >&2
  exit 1
fi

NC_ADMIN_USER=""
NC_ADMIN_PASSWORD=""
NC_DB_NAME=""
NC_DB_USER=""
NC_DB_PASSWORD=""
NC_DB_ROOT_PASSWORD=""
NC_TRUSTED_DOMAINS=""

# shellcheck disable=SC1090
set -a
# shellcheck disable=SC1090
source "${env_file}"
set +a

require_value() {
  local name="$1"
  local value="${!name:-}"
  if [[ -z "${value}" ]]; then
    echo "Set ${name} in ${env_file}." >&2
    exit 1
  fi
  if [[ "${value}" == *$'\n'* ]]; then
    echo "${name} must be a single line." >&2
    exit 1
  fi
}

require_value NC_ADMIN_USER
require_value NC_ADMIN_PASSWORD
require_value NC_DB_NAME
require_value NC_DB_USER
require_value NC_DB_PASSWORD
require_value NC_DB_ROOT_PASSWORD
require_value NC_TRUSTED_DOMAINS

for secret_name in NC_ADMIN_PASSWORD NC_DB_PASSWORD NC_DB_ROOT_PASSWORD; do
  if [[ "${!secret_name}" == change-me* ]]; then
    echo "Replace the placeholder in ${secret_name} before deploying." >&2
    exit 1
  fi
done

secret_env="$(mktemp)"
chmod 600 "${secret_env}"
cleanup() {
  rm -f "${secret_env}"
}
trap cleanup EXIT

{
  printf 'MARIADB_DATABASE=%s\n' "${NC_DB_NAME}"
  printf 'MARIADB_USER=%s\n' "${NC_DB_USER}"
  printf 'MARIADB_PASSWORD=%s\n' "${NC_DB_PASSWORD}"
  printf 'MARIADB_ROOT_PASSWORD=%s\n' "${NC_DB_ROOT_PASSWORD}"
  printf 'MYSQL_DATABASE=%s\n' "${NC_DB_NAME}"
  printf 'MYSQL_USER=%s\n' "${NC_DB_USER}"
  printf 'MYSQL_PASSWORD=%s\n' "${NC_DB_PASSWORD}"
  printf 'NEXTCLOUD_ADMIN_USER=%s\n' "${NC_ADMIN_USER}"
  printf 'NEXTCLOUD_ADMIN_PASSWORD=%s\n' "${NC_ADMIN_PASSWORD}"
  printf 'NEXTCLOUD_TRUSTED_DOMAINS=%s\n' "${NC_TRUSTED_DOMAINS}"
} > "${secret_env}"
unset NC_ADMIN_PASSWORD NC_DB_PASSWORD NC_DB_ROOT_PASSWORD

kubectl --context "${KUBE_CONTEXT}" apply -f "${ROOT}/manifests/namespace.yaml"
kubectl --context "${KUBE_CONTEXT}" -n nextcloud create secret generic nextcloud-secrets \
  --from-env-file="${secret_env}" \
  --dry-run=client -o yaml | kubectl --context "${KUBE_CONTEXT}" apply -f -
kubectl --context "${KUBE_CONTEXT}" apply \
  -f "${ROOT}/manifests/mariadb.yaml" \
  -f "${ROOT}/manifests/nextcloud.yaml"
kubectl --context "${KUBE_CONTEXT}" -n nextcloud rollout status deployment/mariadb --timeout=300s
kubectl --context "${KUBE_CONTEXT}" -n nextcloud rollout status deployment/nextcloud --timeout=900s

echo "Nextcloud is deployed. Open http://localhost:${HOST_PORT}"
echo "Sign in with NC_ADMIN_USER from nextcloud/.env."
