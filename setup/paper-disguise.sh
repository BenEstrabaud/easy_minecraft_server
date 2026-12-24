#!/bin/bash
# Downloads DisguisePlugin from Hangar: players turn into mobs with /dp.
# https://hangar.papermc.io/HistoryCat/disguise-plugin
#
# Hangar lists it for Minecraft 1.21.x only, but 1.0.0 also works on 26.3.
# Also writes a config on first install: the plugin's own defaults are Chinese,
# charge money for every disguise, and turn off the locator bar.

set -e

PLUGINS_DIR="./paper/plugins"
CONFIG_DIR="./data/plugins/DisguisePlugin"
API="https://hangar.papermc.io/api/v1/projects/HistoryCat/disguise-plugin/versions"
mkdir -p "$PLUGINS_DIR"

echo "Fetching DisguisePlugin from Hangar..."
RESPONSE=$(curl -sf "$API?limit=1" || true)
DOWNLOAD_URL=$(echo "$RESPONSE" | grep -oE '"downloadUrl":"[^"]+\.jar"' | head -1 | cut -d'"' -f4)
SHA256=$(echo "$RESPONSE" | grep -oE '"sha256Hash":"[0-9a-f]+"' | head -1 | cut -d'"' -f4)

if [ -z "$DOWNLOAD_URL" ] || [ -z "$SHA256" ]; then
  echo "Error: Could not fetch DisguisePlugin"
  echo "Visit https://hangar.papermc.io/HistoryCat/disguise-plugin to download manually"
  exit 1
fi

FILENAME=$(basename "$DOWNLOAD_URL")
TMP="$PLUGINS_DIR/$FILENAME.tmp"
echo "Downloading $FILENAME..."
curl -sfL -o "$TMP" "$DOWNLOAD_URL"

ACTUAL=$( (sha256sum "$TMP" 2>/dev/null || shasum -a 256 "$TMP") | cut -d' ' -f1)
if [ "$ACTUAL" != "$SHA256" ]; then
  rm -f "$TMP"
  echo "Error: Checksum mismatch, the download is corrupt. Try again."
  exit 1
fi
mv "$TMP" "$PLUGINS_DIR/$FILENAME"

# Remove old versions (from the source dir and the server's copied plugins dir)
find "$PLUGINS_DIR" ./data/plugins -maxdepth 1 -name "disguise-plugin-*.jar" ! -name "$FILENAME" -delete 2>/dev/null || true

if [ ! -f "$CONFIG_DIR/config.yml" ]; then
  mkdir -p "$CONFIG_DIR"
  unzip -p "$PLUGINS_DIR/$FILENAME" config.yml \
    | sed -e 's/^language: .*/language: en_us/' \
          -e 's/^dp-mode: .*/dp-mode: all/' \
          -e 's/^disable-locator-bar: .*/disable-locator-bar: false/' \
    > "$CONFIG_DIR/config.yml"
  # The server runs as uid 1000 and must be able to write here
  [ "$(id -u)" = "0" ] && chown -R 1000:1000 "$CONFIG_DIR"
  echo "Wrote $CONFIG_DIR/config.yml (English, free for all players)"
fi

echo ""
echo "DisguisePlugin downloaded to $PLUGINS_DIR/$FILENAME"
echo ""
echo "Restart the server to load the plugin:"
echo "  docker compose --profile paper restart minecraft-paper"
echo ""
echo "Players open the disguise menu with /dp"
