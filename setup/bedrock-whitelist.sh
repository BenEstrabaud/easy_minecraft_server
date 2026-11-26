#!/bin/bash
# Whitelist a Bedrock (Geyser/Floodgate) player by gamertag.
#
# `fwhitelist add <gamertag>` looks the gamertag up in GeyserMC's global cache,
# which often doesn't know new players yet ("Unable to find user in our cache").
# This script instead finds the player's Floodgate UUID in the server log line
# written when they were refused, e.g.:
#   .Gamertag (00000000-0000-0000-0009-...) lost connection: You are not whitelisted
# and whitelists that UUID. The whitelist stays on throughout.
#
# Usage:
#   1. Have the player try to join once (they'll be refused).
#   2. ./setup/bedrock-whitelist.sh <gamertag>

set -e

GAMERTAG="${1#.}"   # accept with or without the Floodgate "." prefix
CONTAINER="${CONTAINER:-minecraft-server}"

if [ -z "$GAMERTAG" ]; then
  echo "Usage: $0 <bedrock-gamertag>"
  exit 1
fi

rcon() {
  docker exec "$CONTAINER" rcon-cli --host 127.0.0.1 "$1" < /dev/null | sed 's/\x1b\[[0-9;]*m//g'
}

# Floodgate UUIDs are 00000000-0000-0000-xxxx-xxxxxxxxxxxx (the player's XUID in hex)
UUID=$(docker logs "$CONTAINER" 2>&1 \
  | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' \
  | grep -aF ".$GAMERTAG (" \
  | grep -aoE '00000000-0000-0000-[0-9a-f]{4}-[0-9a-f]{12}' \
  | tail -1 || true)

if [ -z "$UUID" ]; then
  echo "No Floodgate UUID found in the logs for .$GAMERTAG."
  echo "Ask them to try joining once (they'll be refused), then run this again."
  echo "Gamertags are case-sensitive; check the spelling in the server log:"
  echo "  docker logs $CONTAINER 2>&1 | grep -a 'not whitelisted'"
  exit 1
fi

echo "Found .$GAMERTAG -> $UUID"
rcon "fwhitelist add $UUID"
sleep 1
if grep -q "$UUID" ./data/whitelist.json 2>/dev/null; then
  echo "Whitelisted. (It shows as 'unknown' in /whitelist list; it's matched by UUID.)"
else
  echo "Sent 'fwhitelist add $UUID'; check with:"
  echo "  docker exec $CONTAINER rcon-cli --host 127.0.0.1 'whitelist list'"
fi
