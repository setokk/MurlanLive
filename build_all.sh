#!/usr/bin/bash
set -eo pipefail

source logger.sh

./build_backend.sh "$@"
./build_ui.sh

success "Built whole project!"