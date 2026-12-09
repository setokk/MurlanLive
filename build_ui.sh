#!/usr/bin/bash
set -eo pipefail

MAN=$(cat <<-END
Usage: $0 [--export-only]

List of available options:

    --export-only       Skips the project resource import process and proceeds directly to export.
                        Default is false.
END
)

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$SCRIPT_DIR"

source "$SCRIPT_DIR/logger.sh"
source "$SCRIPT_DIR/env.sh"


EXPORT_ONLY=false
while [[ "$#" -gt 0 ]]; do
  if [[ "$1" == "--export-only" ]]; then
    EXPORT_ONLY=true
  elif [[ "$1" == "--help" || "$1" == "-h" ]]; then
    echo "$MAN"
    exit 0
  else
    warn "Unknown argument: $1"
  fi
  shift
done

if [[ -z "${GODOT_PROJECT_DIR:-}" ]]; then
    error "GODOT_PROJECT_DIR is not defined."
    exit 1
fi

if [[ -z "${GODOT_EXPORT_DIR:-}" ]]; then
    error "GODOT_EXPORT_DIR is not defined."
    exit 1
fi

case "$GODOT_PROJECT_DIR" in
    /*) ;;
    *) GODOT_PROJECT_DIR="$SCRIPT_DIR/${GODOT_PROJECT_DIR#./}" ;;
esac

case "$GODOT_EXPORT_DIR" in
    /*) ;;
    *) GODOT_EXPORT_DIR="$SCRIPT_DIR/${GODOT_EXPORT_DIR#./}" ;;
esac

export GODOT_PROJECT_DIR
export GODOT_EXPORT_DIR
export GODOT_OUTPUT_HTML="${GODOT_EXPORT_DIR}/index.html"

if [[ ! -f "$GODOT" ]]; then
    error "Godot executable not found: $GODOT"
    exit 1
fi

if [[ ! -d "$GODOT_PROJECT_DIR" ]]; then
    error "Godot project directory not found: $GODOT_PROJECT_DIR"
    exit 1
fi

info "Clearing previous export..."
rm -rf -- "$GODOT_EXPORT_DIR"
mkdir -p -- "$GODOT_EXPORT_DIR"

info "Importing project resources..."
"$GODOT" \
    --headless \
    --path "$GODOT_PROJECT_DIR" \
    --import

info "Exporting preset '${GODOT_EXPORT_PRESET}'..."
"$GODOT" \
    --headless \
    --path "$GODOT_PROJECT_DIR" \
    --export-release "$GODOT_EXPORT_PRESET" \
    "$GODOT_OUTPUT_HTML"

if [[ ! -s "$GODOT_OUTPUT_HTML" ]]; then
    error "HTML export was not generated."
    exit 1
fi

shopt -s nullglob
WASM_FILES=("$GODOT_EXPORT_DIR"/*.wasm)

if (( ${#WASM_FILES[@]} == 0 )); then
    error "WASM export was not generated."
    exit 1
fi

echo ""
echo "======================================"
success " Export completed successfully!"
echo "======================================"
info "Project:          ${GODOT_PROJECT_DIR}"
info "Output directory: ${GODOT_EXPORT_DIR}"
info "Entry point:      ${GODOT_OUTPUT_HTML}"
info "WASM file:        ${WASM_FILES[0]}"
echo ""

ls -lh "$GODOT_EXPORT_DIR"

if ! $EXPORT_ONLY; then
  info "Running docker compose for profile: ui"
  docker compose --profile ui build --no-cache ui && docker compose --profile ui up -d --force-recreate --no-deps ui
fi

success "Build successful!"