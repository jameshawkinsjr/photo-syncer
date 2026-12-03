#!/bin/bash
#
# Copies the shared UI kit (DevonshireKit) from the devonshire-labs repo into
# Sources/DevonshireKit. Never edit that copy: change the kit, then run this again.
#
#   scripts/sync-kit.sh            replace the copy with the kit's current sources
#   scripts/sync-kit.sh --check    list files that differ from the kit; exit 1 if any do
#
# Environment:
#   DEVONSHIRE_LABS_DIR   the devonshire-labs checkout (default ~/Projects/devonshire-labs)

set -euo pipefail
cd "$(dirname "$0")/.."
KIT="${DEVONSHIRE_LABS_DIR:-$HOME/Projects/devonshire-labs}"
exec "$KIT/kit/sync.sh" swift Sources/DevonshireKit "$@"
