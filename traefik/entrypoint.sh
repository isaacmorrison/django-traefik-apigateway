#!/usr/bin/env bash
set -euo pipefail

: "${FRONTEND_INTERNAL_URL:=}"
: "${BACKEND_INTERNAL_URL:=}"
: "${TRAEFIK_DYNAMIC_TEMPLATE:=/etc/traefik/dynamic/dynamic.yml.tmpl}"
: "${TRAEFIK_DYNAMIC_OUTPUT:=/etc/traefik/dynamic/dynamic.yml}"

if [[ -z "${FRONTEND_INTERNAL_URL}" ]]; then
  echo "FRONTEND_INTERNAL_URL env var is required" >&2
  exit 1
fi

if [[ -z "${BACKEND_INTERNAL_URL}" ]]; then
  echo "BACKEND_INTERNAL_URL env var is required" >&2
  exit 1
fi

mkdir -p "$(dirname "${TRAEFIK_DYNAMIC_OUTPUT}")"

envsubst < "${TRAEFIK_DYNAMIC_TEMPLATE}" > "${TRAEFIK_DYNAMIC_OUTPUT}"

exec "$@"
