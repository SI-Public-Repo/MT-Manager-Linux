#!/bin/bash
# Checks for a newer MT Manager release and installs it in place.
# Runs silently from the app: no prompts, no sudo, no password.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="SI-Public-Repo/MT-Manager-Linux"
BASE="${MT_RELEASE_BASE:-https://raw.githubusercontent.com/$REPO/main}"

echo "=== Checking for updates ==="
TAG="$(curl -fsSL "$BASE/releases/latest.txt" 2>/dev/null | tr -d '[:space:]')" || true
if [ -z "$TAG" ]; then
    echo "Update failed: could not reach the release server."
    exit 1
fi

TAR_URL="$BASE/releases/$TAG/mtml-linux-x86_64.tar.gz"
SHA_URL="$TAR_URL.sha256"

# The checksum identifies the build, so a release that is rebuilt under the same
# version number is still picked up.
EXPECT="$(curl -fsSL "$SHA_URL" 2>/dev/null | cut -d' ' -f1 | tr -d '[:space:]')" || true
if [ -z "$EXPECT" ]; then
    echo "Update failed: could not read the release checksum."
    exit 1
fi

if [ "$EXPECT" = "$(cat "$DIR/.release_sha" 2>/dev/null)" ]; then
    echo "Already up to date."
    exit 0
fi

echo "=== Downloading $TAG ==="
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -o "$TMP/release.tar.gz" "$TAR_URL" || { echo "Update failed: download error."; exit 1; }
if [ "$(sha256sum "$TMP/release.tar.gz" | cut -d' ' -f1)" != "$EXPECT" ]; then
    echo "Update failed: checksum mismatch."
    exit 1
fi

tar -xzf "$TMP/release.tar.gz" -C "$DIR" || { echo "Update failed: could not unpack."; exit 1; }
echo "$TAG" > "$DIR/.release_version"
echo "$EXPECT" > "$DIR/.release_sha"
echo "Update installed."
