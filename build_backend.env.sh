#!/bin/bash
set -eo pipefail

export MULIVE_ENV_PROFILE="dev" # ["dev", "playtest", "prod"]

export MULIVE_DOMAIN="localhost"
export MULIVE_UM_DOMAIN="${MULIVE_DOMAIN}/"
export MULIVE_GAMESERVER_DOMAIN="${MULIVE_DOMAIN}/ws"
export MULIVE_UM_PORT=8080
export MULIVE_GAMESERVER_PORT=45600

export POSTGRES_DB="mulive"
export POSTGRES_USER="postgres"
export POSTGRES_PASSWORD="root!238Ji*"
export JDBC_DATASOURCE_URL="jdbc:postgresql://db:5432/${POSTGRES_DB}"
export MULIVE_GAMESERVER_SECRET_HEADER="X-ML-GAMESERVER"
export MULIVE_GAMESERVER_SECRET_HEADER_VAL="test"
export MULIVE_UM_EMAIL_APP_PASSWORD="test"
export MULIVE_ACME_EMAIL="murlanlive@gmail.com"

if [[ "${MULIVE_ENV_PROFILE,,}" == "dev" ]]; then
    unset ACME_HOST
    export MULIVE_HTTPS_METHOD="noredirect"
else
    export ACME_HOST="$MULIVE_DOMAIN"
    export MULIVE_HTTPS_METHOD="redirect"
fi