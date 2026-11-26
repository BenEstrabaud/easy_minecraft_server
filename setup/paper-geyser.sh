#!/bin/bash
# Downloads Geyser + Floodgate so Bedrock Edition players (Switch, PlayStation,
# Xbox, phones/tablets, Windows Bedrock) can join the Java server.
#
#   Geyser    - translates the Bedrock protocol, listens on 19132/udp
#   Floodgate - lets Bedrock players join without owning a Java account
#
# Usage: ./setup/paper-geyser.sh

set -e

PLUGINS_DIR="./paper/plugins"
mkdir -p "$PLUGINS_DIR"

API="https://download.geysermc.org/v2/projects"

for PROJECT in geyser floodgate; do
  META=$(curl -sfL "$API/$PROJECT/versions/latest/builds/latest")
  if [ -z "$META" ]; then
    echo "Error: Could not reach the GeyserMC download API for $PROJECT"
    echo "Visit https://geysermc.org/download to download manually"
    exit 1
  fi

  # Pull the spigot (Paper) jar name and checksum out of the JSON
  NAME=$(echo "$META" | grep -oE '"spigot":\{"name":"[^"]+"' | cut -d'"' -f6)
  SHA=$(echo "$META" | grep -oE '"spigot":\{"name":"[^"]+","sha256":"[0-9a-f]+"' | cut -d'"' -f10)
  VERSION=$(echo "$META" | grep -oE '"version":"[^"]+"' | head -1 | cut -d'"' -f4)
  BUILD=$(echo "$META" | grep -oE '"build":[0-9]+' | head -1 | cut -d: -f2)

  if [ -z "$NAME" ] || [ -z "$SHA" ]; then
    echo "Error: Unexpected response from the GeyserMC download API for $PROJECT"
    exit 1
  fi

  echo "Downloading $NAME ($PROJECT $VERSION build $BUILD)..."
  curl -sfL -o "$PLUGINS_DIR/$NAME.tmp" "$API/$PROJECT/versions/latest/builds/latest/downloads/spigot"

  # Verify against the published checksum (sha256sum on Linux, shasum on macOS)
  if command -v sha256sum >/dev/null; then
    ACTUAL=$(sha256sum "$PLUGINS_DIR/$NAME.tmp" | cut -d' ' -f1)
  else
    ACTUAL=$(shasum -a 256 "$PLUGINS_DIR/$NAME.tmp" | cut -d' ' -f1)
  fi
  if [ "$ACTUAL" != "$SHA" ]; then
    rm -f "$PLUGINS_DIR/$NAME.tmp"
    echo "Error: Checksum mismatch for $NAME. Try again."
    exit 1
  fi
  mv "$PLUGINS_DIR/$NAME.tmp" "$PLUGINS_DIR/$NAME"
done

echo ""
echo "Geyser and Floodgate downloaded to $PLUGINS_DIR"
echo ""
echo "Make sure 19132 is open over UDP and TCP (docker-compose.yml publishes both;"
echo "also add INBOUND rules for both in your hosting provider's firewall), then"
echo "recreate the server:"
echo "  docker compose --profile paper up -d"
echo ""
echo "Bedrock players connect to your server address on port 19132."
echo "Whitelist them after their first (refused) join attempt with:"
echo "  ./setup/bedrock-whitelist.sh <gamertag>"
echo ""
echo "Consoles (Switch, PlayStation, Xbox) can't add servers directly; see the"
echo "'Bedrock Edition players' section of the README."
