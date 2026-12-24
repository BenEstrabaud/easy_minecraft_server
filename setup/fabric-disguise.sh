#!/bin/bash
# Downloads the Disguises mod (Fabric counterpart of setup/paper-disguise.sh)
# from Modrinth: players turn into mobs with /disguise. Server-side only.
# https://modrinth.com/mod/server-disguises
#
# Usage: ./setup/fabric-disguise.sh [minecraft-version]
#   minecraft-version defaults to VERSION in .env, or the version the running
#   server reports if VERSION is LATEST.

set -e

MODS_DIR="./fabric/mods"
CONFIG_DIR="./data/config"
mkdir -p "$MODS_DIR"

MC_VERSION="$1"
if [ -z "$MC_VERSION" ] && [ -f .env ]; then
  MC_VERSION=$(grep -E '^VERSION=' .env | cut -d= -f2 | tr -d '"' || true)
fi
if [ -z "$MC_VERSION" ] || [ "$MC_VERSION" = "LATEST" ]; then
  MC_VERSION=$(docker logs minecraft-server 2>&1 \
    | grep -oE 'Starting minecraft server version [0-9][0-9.]*' | tail -1 | awk '{print $5}' || true)
fi
if [ -z "$MC_VERSION" ]; then
  echo "Error: Could not determine the Minecraft version."
  echo "Pass it explicitly, e.g.: ./setup/fabric-disguise.sh 26.3"
  exit 1
fi

echo "Looking up Disguises for Minecraft $MC_VERSION on Modrinth..."
RESPONSE=$(curl -sfG "https://api.modrinth.com/v2/project/server-disguises/version" \
  --data-urlencode "game_versions=[\"$MC_VERSION\"]" \
  --data-urlencode 'loaders=["fabric"]' || true)
DOWNLOAD_URL=$(echo "$RESPONSE" | grep -oE '"url":"[^"]+\.jar"' | head -1 | cut -d'"' -f4)

if [ -z "$DOWNLOAD_URL" ]; then
  echo "Error: No Disguises build found for Minecraft $MC_VERSION."
  echo "Check https://modrinth.com/mod/server-disguises/versions"
  exit 1
fi

FILENAME=$(basename "$DOWNLOAD_URL")
echo "Downloading $FILENAME..."
curl -sfL -o "$MODS_DIR/$FILENAME.tmp" "$DOWNLOAD_URL"
if ! unzip -tq "$MODS_DIR/$FILENAME.tmp" >/dev/null 2>&1; then
  rm -f "$MODS_DIR/$FILENAME.tmp"
  echo "Error: Downloaded file is not a valid jar. Try again."
  exit 1
fi
mv "$MODS_DIR/$FILENAME.tmp" "$MODS_DIR/$FILENAME"

# Remove old versions (from the source dir and the server's copied mods dir)
find "$MODS_DIR" ./data/mods -maxdepth 1 -name "disguises-*.jar" ! -name "$FILENAME" -delete 2>/dev/null || true

# By default only ops can disguise themselves. Let every player do it, like
# /dp on Paper; the mod fills in the other settings on first start.
if [ ! -f "$CONFIG_DIR/disguises.json" ]; then
  mkdir -p "$CONFIG_DIR"
  echo '{ "permLevelSelf": 0 }' > "$CONFIG_DIR/disguises.json"
  # The server runs as uid 1000 and must be able to write here
  [ "$(id -u)" = "0" ] && chown 1000:1000 "$CONFIG_DIR" "$CONFIG_DIR/disguises.json"
  echo "Wrote $CONFIG_DIR/disguises.json (all players may disguise themselves)"
fi

echo ""
echo "Disguises downloaded to $MODS_DIR/$FILENAME"
echo ""
echo "Restart the server to load the mod:"
echo "  docker compose --profile fabric restart minecraft-fabric"
echo ""
echo "Players use /disguise <mob> and /undisguise"
