#!/bin/bash
#
# Publishes the committed code: builds the app, hands it to the devonshire-labs publish kit
# (disk image + Sparkle appcast on releases.devonshirelabs.io), then tags the commit
# v<version>-<build> and pushes the tag (a failed push only warns).
#
#   scripts/release.sh                       notes are the commit titles since the last release
#   scripts/release.sh --notes "What changed, in a line or two."
#
# Handoff's after-merge step runs this in its _release checkout of main.
#
# The build number is the git commit count (scripts/build-app.sh stamps it into the app): commit
# before releasing again. The version comes from the VERSION file; raise it for a new version
# number.
# Needs the devonshire-labs repo (DEVONSHIRE_LABS_DIR, default ~/Projects/devonshire-labs) with
# its R2 credentials set up.
#
# Environment:
#   NOTES         The same as --notes.
#   VERSION, CODESIGN_IDENTITY, BUNDLE_ID
#                 As for scripts/build-app.sh.

set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/common.sh
# Signed as every release so far. macOS ties the app's permissions to its certificate, and build-app.sh would take a
# newer Apple certificate by itself once the keychain has one.
export CODESIGN_IDENTITY="${CODESIGN_IDENTITY:-$LOCAL_SIGNING_NAME}"

KIT="${DEVONSHIRE_LABS_DIR:-$HOME/Projects/devonshire-labs}"

NOTES="${NOTES:-}"
while [ "$#" -gt 0 ]; do
    case "$1" in
        --notes)
            if [ "$#" -lt 2 ]; then
                echo "--notes needs the text to publish." >&2
                exit 64
            fi
            NOTES="$2"
            shift 2
            ;;
        -h | --help)
            sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 64
            ;;
    esac
done

fail() {
    echo "$1" >&2
    exit 1
}

if [ -n "$(git status --porcelain)" ]; then
    fail "Commit or stash your changes first: a release is built from the committed code."
fi

if ! scripts/sync-kit.sh --check >&2; then
    fail "Sources/DevonshireKit doesn't match the kit in $KIT. Bring that checkout up to date, run scripts/sync-kit.sh and commit the copy."
fi

TAG="v$VERSION-$(git rev-list --count HEAD)"
if git rev-parse -q --verify "refs/tags/$TAG" >/dev/null; then
    fail "Release $TAG already exists. Commit something new first."
fi

if [ -z "$NOTES" ]; then
    PREVIOUS="$(git describe --tags --abbrev=0 --match 'v*' 2>/dev/null || true)"
    NOTES="$(git log --no-merges --format='- %s' ${PREVIOUS:+$PREVIOUS..}HEAD | head -n 30)"
fi

scripts/build-app.sh

# No --dmg: the kit builds a plain one (make-dmg.sh scripts Finder and can stall unattended).
node "$KIT/release/publish.js" photo-syncer --app "$BUILD_DIR/$APP_NAME.app" --notes "$NOTES"

if git tag -a "$TAG" -m "Photo Syncer $VERSION ($(git rev-list --count HEAD))" && git push --quiet origin "refs/tags/$TAG"; then
    echo "==> Tagged and pushed $TAG"
else
    echo "    Couldn't tag or push $TAG; the release is published anyway. Push it later with: git push origin $TAG" >&2
fi
