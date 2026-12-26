#!/usr/bin/bash
set -eo pipefail

MAN=$(cat <<-END
Usage: $0 [--skip-gameserver <BUILD_GAMESERVER: boolean>] [--skip-umserver <BUILD_UMSERVER: boolean>]
                          [--skip-db <BUILD_DB: boolean>] [--skip-drop-create <DROP_CREATE_DB: boolean>]
                          [--test-data || -t <IMPORT_TEST_DATA: boolean>]

List of available options:

    --skip-gameserver       Skips the build process of the game server (WebSocket real-time server).
                            Default is false.
    --skip-umserver         Skips the build process of the user management server.
                            Default is false.
    --skip-db               Skips the build process of the database.
                            Default is false.
    --skip-prometheus       Skip the build of prometheus
                            Default is false.
    --skip-grafana          Skips the build of grafana.
                            Default is false.
    --drop-create           Drops and recreates all database entities.
                            Default is false.
    --test-data or -t       Imports test data to the DB. Also sets --drop-create to true. Can be used only in dev.
                            Default is false.
END
)

source logger.sh
source env.sh

MIGRATION_SQL_SCRIPTS="./MuLiveUM/src/main/resources/migration"
IMPORT_TEST_DATA_SCRIPT="import-test-data.sql"
IMPORT_TEST_DATA_SCRIPT_PATH="./helpfulScripts/dev/${IMPORT_TEST_DATA_SCRIPT}"
BUILD_GAMESERVER=true
BUILD_UMSERVER=true
BUILD_DB=true
BUILD_PROMETHEUS=true
BUILD_GRAFANA=true
DROP_CREATE_DB=false
IMPORT_TEST_DATA=false
while [[ "$#" -gt 0 ]]; do
  if [[ "$1" == "--skip-gameserver" ]]; then
    BUILD_GAMESERVER=false
  elif [[ "$1" == "--skip-umserver" ]]; then
    BUILD_UMSERVER=false
  elif [[ "$1" == "--skip-db" ]]; then
    BUILD_DB=false
  elif [[ "$1" == "--skip-prometheus" ]]; then
    BUILD_PROMETHEUS=false
  elif [[ "$1" == "--skip-grafana" ]]; then
    BUILD_GRAFANA=false
  elif [[ "$1" == "--drop-create" ]]; then
    DROP_CREATE_DB=true
  elif [[ "$1" == "--test-data" || "$1" == "-t" ]]; then
    IMPORT_TEST_DATA=true
    DROP_CREATE_DB=true
  elif [[ "$1" == "--help" || "$1" == "-h" ]]; then
    echo "$MAN"
    exit 0
  else
    warn "Unknown argument: $1"
  fi
  shift
done

IS_PROD_ENV=false; [[ "${MULIVE_ENV_PROFILE,,}" == "prod" ]] && IS_PROD_ENV=true
if $IS_PROD_ENV && $IMPORT_TEST_DATA; then
  error "--test-data || -t is disabled in prod mode. Exiting..."
  exit 1
fi

if $IS_PROD_ENV && $DROP_CREATE_DB; then
  error "--test-data || -t is disabled in prod mode. Exiting..."
  exit 1
fi

if $IS_PROD_ENV; then
    info "Deployment configuration:"
    echo

    cat <<EOF
╔══════════════════════════════════════════════════╗
║              MuLive Deployment Config            ║
╠══════════════════════════════════════════════════╣
║ Environment:              ${MULIVE_ENV_PROFILE}
║ Migration SQL scripts:    ${MIGRATION_SQL_SCRIPTS}
║ Test data script:         ${IMPORT_TEST_DATA_SCRIPT}
║ Test data script path:    ${IMPORT_TEST_DATA_SCRIPT_PATH}
╠══════════════════════════════════════════════════╣
║ Build GameServer:         ${BUILD_GAMESERVER}
║ Build UMServer:           ${BUILD_UMSERVER}
║ Build Database:           ${BUILD_DB}
║ Drop & Create Database:   ${DROP_CREATE_DB}
║ Import Test Data:         ${IMPORT_TEST_DATA}
╚══════════════════════════════════════════════════╝
EOF

    echo

    warn "Confirmation:"
    read -r -p "You are about to deploy the backend in ${RED}${MULIVE_ENV_PROFILE}${NC} mode. Continue? (y/n): " answer

    if [[ "$answer" =~ ^[Yy]$ ]]; then
        info "Deployment confirmed!"
    else
        warn "Deployment cancelled."
        exit 0
    fi
fi

cp ./wait-for-it.sh ./MuLiveUM/
cp ./wait-for-it.sh ./MuLiveGameServer/

declare -a SERVICES_TO_BUILD=("nginx" "acme")
if $BUILD_DB; then
  SERVICES_TO_BUILD+=("db")
fi
if $BUILD_UMSERVER; then
  SERVICES_TO_BUILD+=("umserver")
fi
if $BUILD_GAMESERVER; then
  SERVICES_TO_BUILD+=("gameserver")
fi
if $BUILD_PROMETHEUS; then
    SERVICES_TO_BUILD+=("prometheus")
fi
if $BUILD_GRAFANA; then
    SERVICES_TO_BUILD+=("grafana")
fi

docker compose --profile backend up -d --build "${SERVICES_TO_BUILD[@]}"

if $DROP_CREATE_DB; then
  if $BUILD_UMSERVER; then
    docker stop mulive-umserver | log_as_info
  fi

  until docker exec mulive-db \
    pg_isready -U "$POSTGRES_USER" -d "$POSTGRES_DB" >/dev/null 2>&1; do
      sleep 1
  done
  sleep 2

  docker exec -it mulive-db psql -U postgres -c "DROP DATABASE IF EXISTS ${POSTGRES_DB};" | log_as_info
  docker exec -it mulive-db psql -U postgres -c "CREATE DATABASE ${POSTGRES_DB} WITH ENCODING 'UTF8' LC_COLLATE 'en_US.UTF-8' LC_CTYPE 'en_US.UTF-8' TEMPLATE template0;" | log_as_info

  info "Copying migration scripts to mulive-db..."
  docker cp "${MIGRATION_SQL_SCRIPTS}" mulive-db:/ 2>&1 # Copy migration scripts to database container

  if $IMPORT_TEST_DATA; then
    info "Copying test data script to mulive-db..."
    docker cp "${IMPORT_TEST_DATA_SCRIPT_PATH}" mulive-db:/ 2>&1
  fi

  sql_scripts=($(ls -1v ${MIGRATION_SQL_SCRIPTS}))
  for script in "${sql_scripts[@]}"; do
    info "Executing SQL script: ${script}"
    docker exec -it mulive-db psql -U postgres -d "${POSTGRES_DB}" --set ON_ERROR_QUIT=1 -f "migration/${script}" | log_as_info
  done

  if $IMPORT_TEST_DATA; then
    docker exec -it mulive-db psql -U postgres -d "${POSTGRES_DB}" --set ON_ERROR_QUIT=1 -f "${IMPORT_TEST_DATA_SCRIPT}" | log_as_info
  fi
  # After running DB scripts, check if umserver is to be built.
  # If it is, start again in order for SpringBoot to start-up with the updated DB
  if $BUILD_UMSERVER; then
    docker start mulive-umserver | log_as_info
  fi
fi

success "Build successful!"