#!/bin/bash
# Load nvm and select the Node version from .nvmrc (React Native 0.84 requires Node 22+).
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  # shellcheck disable=SC1090
  . "$NVM_DIR/nvm.sh"
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
  if [ -f "$PROJECT_ROOT/.nvmrc" ]; then
    nvm use >/dev/null 2>&1 || nvm use "$(tr -d '[:space:]' < "$PROJECT_ROOT/.nvmrc")"
  fi
fi

NODE_MAJOR="$(node -p "process.versions.node.split('.')[0]" 2>/dev/null || echo 0)"
if [ "$NODE_MAJOR" -lt 22 ]; then
  echo "error: Node.js >= 22 is required for this project (see .nvmrc)."
  echo "       Current version: $(node -v 2>/dev/null || echo 'not found')"
  echo "       Run: nvm install && nvm use"
  exit 1
fi
