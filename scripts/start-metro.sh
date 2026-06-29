#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT" || exit 1
# shellcheck disable=SC1091
. "$SCRIPT_DIR/ensure-node.sh"
exec node node_modules/react-native/cli.js start "$@"
