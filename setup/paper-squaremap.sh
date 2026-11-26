#!/bin/bash
# Downloads the squaremap plugin build matching the server's Minecraft version.
# squaremap jars are built per Minecraft version (e.g. squaremap-paper-mc26.3-1.4.4.jar);
# a jar for the wrong version fails to enable and the web map on :8080 stays down.
#
# Usage: ./setup/paper-squaremap.sh [minecraft-version]
#   minecraft-version defaults to VERSION in .env, or the version the running
#   server reports if VERSION is LATEST.

set -e

PLUGINS_DIR="./paper/plugins"
mkdir -p "$PLUGINS_DIR"

MC_VERSION="$1"
if [ -z "$MC_VERSION" ] && [ -f .env ]; then
  MC_VERSION=$(grep -E '^VERSION=' .env | cut -d= -f2 | tr -d '"' || true)
fi
if [ -z "$MC_VERSION" ] || [ "$MC_VERSION" = "LATEST" ]; then
  MC_VERSION=$(docker logs minecraft-server 2>&1 \
    | grep -oE 'for Minecraft [0-9][0-9.]*' | tail -1 | awk '{print $3}' || true)
fi
if [ -z "$MC_VERSION" ]; then
  echo "Error: Could not determine the Minecraft version."
  echo "Pass it explicitly, e.g.: ./setup/paper-squaremap.sh 26.3"
  exit 1
fi

echo "Looking up squaremap for Minecraft $MC_VERSION on Modrinth..."

API="https://api.modrinth.com/v2/project/squaremap/version"
RESPONSE=$(curl -sfG "$API" \
  --data-urlencode "game_versions=[\"$MC_VERSION\"]" \
  --data-urlencode 'loaders=["paper"]')

DOWNLOAD_URL=$(echo "$RESPONSE" | grep -oE '"url":"[^"]+\.jar"' | head -1 | cut -d'"' -f4)

if [ -z "$DOWNLOAD_URL" ]; then
  echo "Error: No squaremap release found for Minecraft $MC_VERSION."
  echo "Check https://modrinth.com/plugin/squaremap/versions — if there is no build"
  echo "for this version yet, pin VERSION in .env to one that squaremap supports."
  exit 1
fi

FILENAME=$(basename "$DOWNLOAD_URL")
echo "Downloading $FILENAME..."
curl -sfL -o "$PLUGINS_DIR/$FILENAME.tmp" "$DOWNLOAD_URL"

# A truncated/HTML download leaves a broken jar that Paper rejects with
# "zip END header not found" — verify before installing.
if ! unzip -tq "$PLUGINS_DIR/$FILENAME.tmp" >/dev/null 2>&1; then
  rm -f "$PLUGINS_DIR/$FILENAME.tmp"
  echo "Error: Downloaded file is not a valid jar. Try again."
  exit 1
fi
mv "$PLUGINS_DIR/$FILENAME.tmp" "$PLUGINS_DIR/$FILENAME"

# Remove old versions (from the source dir and the server's copied plugins dir)
find "$PLUGINS_DIR" ./data/plugins -maxdepth 1 -name "squaremap-*.jar" ! -name "$FILENAME" -delete 2>/dev/null || true

echo ""
echo "squaremap downloaded to $PLUGINS_DIR/$FILENAME"
echo ""
echo "Restart the server to load the plugin:"
echo "  docker compose --profile paper restart minecraft-paper"
echo ""
echo "Web UI will be at http://localhost:8080"
