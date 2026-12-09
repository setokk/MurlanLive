#!/bin/bash
set -eo pipefail

export MULIVE_ENV_PROFILE="dev" # ["dev", "playtest", "prod"]

export GODOT_PROJECT_DIR="./MuLiveUI"
export GODOT_EXPORT_DIR="${GODOT_PROJECT_DIR}/web-export"
export GODOT_EXPORT_PRESET="Web"
export GODOT_OUTPUT_HTML="${GODOT_EXPORT_DIR}/index.html"

export MULIVE_DOMAIN="localhost"
export MULIVE_UM_DOMAIN="${MULIVE_DOMAIN}/"
export MULIVE_GAMESERVER_DOMAIN="${MULIVE_DOMAIN}/ws"
export MULIVE_UM_PORT=8080
export MULIVE_GAMESERVER_PORT=45600
export MULIVE_UI_PORT=80

export POSTGRES_DB="mulive"
export POSTGRES_USER="postgres"
export GODOT_PROJECT_DIR="./MuLiveUI"
export GODOT_EXPORT_DIR="${GODOT_PROJECT_DIR}/web-export"
export POSTGRES_PASSWORD="root!238Ji*"
export JDBC_DATASOURCE_URL="jdbc:postgresql://db:5432/${POSTGRES_DB}"
export MULIVE_GAMESERVER_SECRET_HEADER="X-ML-GAMESERVER"
export MULIVE_GAMESERVER_SECRET_HEADER_VAL="test"
export MULIVE_UM_EMAIL_APP_PASSWORD="test"

export MULIVE_ACME_EMAIL="murlanlive@gmail.com"
export MULIVE_NGINX_PROXY_READ_TIMEOUT=300s
export MULIVE_HEARTBEAT_INTERVAL=25s

if [[ "${MULIVE_ENV_PROFILE,,}" == "dev" ]]; then
    unset ACME_HOST
    export MULIVE_HTTPS_METHOD="noredirect"
    export MULIVE_ALLOWED_CORS_ORIGINS="http://${MULIVE_DOMAIN}:${MULIVE_UI_PORT}"
else
    export ACME_HOST="$MULIVE_DOMAIN"
    export MULIVE_HTTPS_METHOD="redirect"
    export MULIVE_ALLOWED_CORS_ORIGINS="https://${MULIVE_DOMAIN}:${MULIVE_UI_PORT}"
fi