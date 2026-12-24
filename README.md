# Minecraft Server (Docker)

Containerized Minecraft server supporting both **PaperMC** and **Fabric**, optimized for small deployments (1-2 players, 2 cores, 3GB RAM).

## Quick Start

```bash
# PaperMC (plugin-based)
docker compose --profile paper up -d

# Fabric (mod-based)
docker compose --profile fabric up -d

# View logs (wait for "Done" message)
docker compose logs -f
```

World borders for all dimensions are set automatically on startup based on `.env` settings.

## Server Types

| Feature | PaperMC | Fabric |
|---|---|---|
| Extension type | Plugins (Bukkit/Spigot API) | Mods (Fabric API) |
| Built-in optimizations | Yes (patched server) | No (add optimization mods) |
| Web map | Squaremap (port 8080) | BlueMap (port 8100) |
| Plugin/mod ecosystem | Large (Hangar, SpigotMC) | Large (Modrinth, CurseForge) |
| Best for | Vanilla+ with admin tools | Modular performance tuning |

Both use the same world data directory (`./data/`), so you can switch between them. Stop one profile before starting the other.

## PaperMC Setup

```bash
# Core admin commands (EssentialsX)
./setup/paper-essentials.sh

# Web map viewer
./setup/paper-squaremap.sh

# Proximity voice chat
./setup/paper-voicechat.sh

# Chunk pregenerator
./setup/paper-chunky.sh

# Turn into mobs with /dp
./setup/paper-disguise.sh

# Bedrock Edition crossplay (Switch, PlayStation, Xbox, phones, tablets)
./setup/paper-geyser.sh

# Restart to load plugins
docker compose --profile paper restart minecraft-paper
```

**EssentialsX** adds utility commands: `/home`, `/sethome`, `/back`, `/spawn`, `/tpa`, etc.

**Squaremap** web UI: `http://your-server:8080`

### Player skins (SkinsRestorer)

[SkinsRestorer](https://modrinth.com/plugin/skinsrestorer) is installed by default on both Paper (`MODRINTH_PROJECTS`) and Fabric (`FABRIC_MODRINTH_PROJECTS`). Players can change their skin without changing it on their Mojang account:

```
/skin <player name>       # wear another player's skin
/skin url <image url>     # skin from a PNG (e.g. a NameMC or MinecraftSkins link)
/skin undo                # previous skin
/skin clear               # back to your own skin
/skins                    # browse skins in a menu
```

Every player gets these commands by default (`commands.forceDefaultPermissions` in `data/plugins/SkinsRestorer/config.yml`). The new skin is shown to other players right away; the player themselves may need to rejoin.

### Mob disguises

Players can turn into mobs, and everyone else sees the mob. Both versions are server-side only, so players don't install anything.

| | Paper | Fabric |
|---|---|---|
| Install | `./setup/paper-disguise.sh` | `./setup/fabric-disguise.sh` |
| Project | [DisguisePlugin](https://hangar.papermc.io/HistoryCat/disguise-plugin) | [Disguises](https://modrinth.com/mod/server-disguises) (alpha releases) |
| Disguise | `/dp`, then pick a mob in the menu | `/disguise <mob>`, e.g. `/disguise sheep setColor RED` |
| Back to normal | `/dp`, then the barrier button | `/undisguise` |
| Config | `data/plugins/DisguisePlugin/config.yml` | `data/config/disguises.json` |

The scripts write a config on first install that lets every player disguise themselves for free. To restrict it to admins, set `dp-mode: admin` on Paper or `"permLevelSelf": 2` on Fabric.

On Paper, a disguise is more than a costume:

- Players get the mob's health (a chicken has 4 hearts, a warden 250) and its powers: F uses the mob's ability, and some mobs can fly.
- Ghast, wither and blaze disguises shoot real fireballs or skulls, which can damage builds and start fires while the `mob_griefing` gamerule is on. The creeper's explosion doesn't break blocks.
- Hangar only lists the plugin for Minecraft 1.21.x. Version 1.0.0 was tested on 26.3; try it on a copy before upgrading Minecraft.
- Stopping or restarting the server removes disguises cleanly. If it crashes, a disguised player can come back with the mob's health; leaving and rejoining fixes it.

### Auto-updating plugins and Java version compatibility

A plain Paper server only accepts Java clients on **exactly** its version. The Minecraft Launcher updates to the newest release by default, so as soon as Mojang ships a new version, players get `Outdated server` and can't join until the server is upgraded.

[ViaVersion](https://modrinth.com/plugin/viaversion) fixes that: it lets **newer** Java clients join an older server (e.g. 26.4 clients on a 26.3 server). It's installed by default through `MODRINTH_PROJECTS`. Those players won't see content the server doesn't have yet, and ViaVersion itself needs an update when a brand-new Minecraft version comes out (usually within days). Older clients still can't join; [ViaBackwards](https://modrinth.com/plugin/viabackwards) covers that, but it's rarely needed because the launcher keeps Java up to date. Geyser also relies on ViaVersion when the server isn't on the newest Java version.

Plugins listed in `MODRINTH_PROJECTS` (in `.env`, comma-separated) are **downloaded fresh on every start**: the container picks the newest build compatible with `VERSION` and removes old ones. So after a new Minecraft or Bedrock release, a restart is usually all it takes to update them:

```bash
# .env: auto-update ViaVersion, SkinsRestorer, the web map and voice chat
MODRINTH_PROJECTS=viaversion,skinsrestorer,squaremap,simple-voice-chat:beta
```

- `:beta` allows beta builds, for projects whose builds for a new Minecraft version are only published as beta.
- Don't also install these with the `setup/` scripts, or you'll manage the same plugin two ways.
- For Geyser + Floodgate (published on GeyserMC's own site, not as Modrinth releases), uncomment the `PLUGINS` block in `docker-compose.yml` instead of running `setup/paper-geyser.sh`.
- Not every plugin works this way: EssentialsX, for example, may not have a Modrinth build tagged for the newest Minecraft version, so it stays a manual install (`setup/paper-essentials.sh`).

### Bedrock Edition players (Geyser + Floodgate)

[Geyser](https://geysermc.org) lets Bedrock Edition players (Switch, PlayStation, Xbox, iOS/Android, Windows Bedrock) join the Java server. [Floodgate](https://geysermc.org/wiki/floodgate/) lets them join with their Microsoft/Xbox account, without owning Java Edition. Bedrock players show up in game with a `.` prefix (e.g. `.Gamertag`).

```bash
./setup/paper-geyser.sh
docker compose --profile paper up -d   # recreate so port 19132 is published
```

**Ports.** Geyser uses port 19132 over **both UDP and TCP**: current Geyser versions default to Bedrock's newer NetherNet transport, which needs a TCP "signaling" listener on the same port. `docker-compose.yml` publishes both, but you must also allow both as **inbound** rules in your hosting provider's firewall (e.g. Hetzner Cloud Firewall).

If Bedrock players get "Connecting to external server" followed by "An error has occurred", traffic usually isn't reaching the server. Test from another machine. A timeout means a firewall is dropping it; "connection reset" or a reply means it reached Geyser:

```bash
nc -vz -w 5 your-server 19132   # TCP signaling port
```

**Running in Docker: set the public address.** Geyser tells players which address to connect to. Inside a container it only sees the container's internal IP, so set your server's public IP or hostname in `data/plugins/Geyser-Spigot/config.yml` (the file is created on first start), then restart:

```yaml
bedrock:
  signaling:
    advertise-addresses: ["203.0.113.10"]   # your server's public IP
```

**Bedrock version.** NetherNet needs Bedrock 26.40 or newer (fully supported from 26.50). Consoles and phones normally update automatically. To also accept older clients, set `transport: both` with a separate `webrtc-port` (e.g. 19133, which must also be published), so RakNet keeps 19132.

**"Trust this server?" prompt.** With the default plain-HTTP signaling, each Bedrock player is asked once, on their first join, whether to trust the server. That's expected. Serving signaling over HTTPS removes it (see [Geyser: NetherNet HTTPS](https://geysermc.org/wiki/geyser/nethernet-https/)), but the certificate puts the hostname in public CT logs (see [Web map behind nginx](#web-map-behind-nginx-optional)).

**Whitelist.** Bedrock players aren't covered by `WHITELIST` in `.env`. Have them try to join once (they'll be refused), then run:

```bash
./setup/bedrock-whitelist.sh Gamertag
```

The script finds the player's Floodgate UUID in the refusal line of the server log (`.Gamertag (00000000-0000-0000-0009-…) lost connection: You are not whitelisted`) and adds it with `fwhitelist add <uuid>`. The whitelist stays on throughout. The player then shows as `unknown` in `/whitelist list`, because they're matched by UUID.

Floodgate's own `fwhitelist add Gamertag` command looks the name up in GeyserMC's global cache, which often doesn't know new players yet ("Unable to find user in our cache"). That's why the script uses the UUID from the log. To remove a player: `fwhitelist remove <uuid>`.

Bedrock players appear with a `.` prefix in commands, e.g. `/tp .Gamertag SomeJavaPlayer`. Their Bedrock account is a separate player from any Java account they own, with its own inventory and position.

**How each device connects:**

| Device | How to join |
|---|---|
| iOS, Android, Windows (Bedrock) | Play → Servers → Add Server: your address, port 19132 |
| Switch, PlayStation, Xbox | Consoles can't add custom servers, so use one of these: |
| | **MCXboxBroadcast** (server-side): a bot Xbox account advertises the server; players friend it and join from the Friends/Worlds tab. Nothing to configure on each console. See [MCXboxBroadcast](https://github.com/MCXboxBroadcast/Broadcaster). |
| | **BedrockConnect**: change the console's DNS, then pick the server from a menu. See [BedrockConnect](https://github.com/Pugmatt/BedrockConnect). |
| | **LAN emulation app** (e.g. MCCompanion, BridgePlay) on a phone on the same Wi-Fi: the server appears as a LAN game. |

See [Using Geyser with consoles](https://geysermc.org/wiki/geyser/using-geyser-with-consoles/).

## Fabric Setup

```bash
# Performance mods (Lithium, FerriteCore, Krypton, C2ME, ServerCore)
./setup/fabric-optimization.sh

# Web map viewer (BlueMap)
./setup/fabric-bluemap.sh

# Proximity voice chat
./setup/fabric-voicechat.sh

# Chunk pregenerator
./setup/fabric-chunky.sh

# Turn into mobs with /disguise
./setup/fabric-disguise.sh

# Restart to load mods
docker compose --profile fabric restart minecraft-fabric
```

Fabric API and SkinsRestorer are installed automatically from Modrinth on every start through `FABRIC_MODRINTH_PROJECTS` in `.env`, which works like `MODRINTH_PROJECTS` on Paper. Don't put a second `fabric-api-*.jar` in `fabric/mods/`: Fabric refuses to start with duplicate mods.

**BlueMap** web UI: `http://your-server:8100`

## Shared Features

These work with both PaperMC and Fabric.

### Datapacks

```bash
./setup/common-datapacks.sh
```

Datapacks are vanilla Minecraft features and work with any server type.

### Chunk Pregeneration

After installing Chunky (Paper or Fabric version):

```bash
# Pregenerate overworld (uses world border automatically)
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky worldborder"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky start"

# Monitor progress
docker compose logs -f

# After overworld completes, do nether
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky world world_nether"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky worldborder"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky start"

# Then the end
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky world world_the_end"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky worldborder"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky start"

# Pause/resume if needed
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky pause"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "chunky continue"
```

### Console Access

**Option 1: Docker attach**
```bash
docker attach minecraft-server
# Detach with Ctrl+P, Ctrl+Q
```

**Option 2: RCON CLI**
```bash
# Single command
docker exec minecraft-server rcon-cli --host 127.0.0.1 "list"

# Interactive mode
docker exec -i minecraft-server rcon-cli --host 127.0.0.1
```
Note: `--host 127.0.0.1` is required because Minecraft RCON only listens on IPv4.

**Option 3: Web RCON (optional)**
```bash
docker compose --profile paper --profile rcon up -d
```

The web RCON UI gives full console access, so it only listens on the server's localhost. Reach it from your machine through an SSH tunnel (both ports: the page and its websocket):

```bash
ssh -L 4326:127.0.0.1:4326 -L 4327:127.0.0.1:4327 your-server
# then open http://localhost:4326
```

### Whitelist

Whitelist is enabled by default. Add players in `.env`:

```env
WHITELIST=Player1,Player2,Player3
```

Then recreate the container:
```bash
docker compose --profile paper up -d --force-recreate
```

Or manage at runtime via RCON:
```bash
docker exec minecraft-server rcon-cli --host 127.0.0.1 "whitelist add PlayerName"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "whitelist remove PlayerName"
docker exec minecraft-server rcon-cli --host 127.0.0.1 "whitelist list"
```

## Migrating from Paper to Fabric

A migration script handles the full process — backup, stop, install mods, and start Fabric:

```bash
./setup/migrate-paper-to-fabric.sh
```

The script will:
1. Save all world data via RCON
2. Create a timestamped backup of `data/`
3. Stop the Paper server
4. Install Fabric optimization mods (if not already present)
5. Start the Fabric server

**What transfers automatically:**
- All world data (overworld, nether, the end)
- Player inventories, positions, advancements, statistics
- Whitelist, ops, banned players
- World border settings (re-applied on startup)
- Datapacks

**What does NOT transfer:**
- EssentialsX data (homes, warps, economy) — no Fabric equivalent
- Squaremap renders — BlueMap generates its own 3D map
- Plugin configs in `data/plugins/` — left on disk, ignored by Fabric

After migration, install Fabric equivalents for your plugins:

```bash
./setup/fabric-bluemap.sh       # Web map (replaces Squaremap)
./setup/fabric-voicechat.sh     # Voice chat (same mod, Fabric version)
./setup/fabric-chunky.sh        # Chunk pregenerator
./setup/fabric-disguise.sh      # Mob disguises (replaces DisguisePlugin)
docker compose --profile fabric restart minecraft-fabric
```

To revert, the script prints a restore command using the backup it created.

## Migrating from Fabric to Paper

```bash
./setup/migrate-fabric-to-paper.sh
```

The script will:
1. Save all world data via RCON
2. Create a timestamped backup of `data/`
3. Stop the Fabric server
4. Install EssentialsX plugin (if `paper/plugins/` is empty)
5. Start the Paper server

**What transfers automatically:**
- All world data (overworld, nether, the end)
- Player inventories, positions, advancements, statistics
- Whitelist, ops, banned players
- World border settings (re-applied on startup)
- Datapacks

**What does NOT transfer:**
- Mod data (ServerCore config, BlueMap renders, etc.)
- Mod-specific configs in `data/config/` — left on disk, ignored by Paper

After migration, install Paper equivalents for your mods:

```bash
./setup/paper-squaremap.sh     # Web map (replaces BlueMap)
./setup/paper-voicechat.sh     # Voice chat (Paper version)
./setup/paper-chunky.sh        # Chunk pregenerator
./setup/paper-disguise.sh      # Mob disguises (replaces Disguises)
docker compose --profile paper restart minecraft-paper
```

To revert, the script prints a restore command using the backup it created.

## Switching Server Types

Both profiles share the same `./data/` directory. World data is compatible between Paper and Fabric. Only one can run at a time (they share `container_name: minecraft-server`).

```bash
# Stop current server
docker compose --profile paper down

# Start the other
docker compose --profile fabric up -d
```

Plugins and mods are not interchangeable. Paper plugins go in `paper/plugins/`, Fabric mods go in `fabric/mods/`.

## Directory Structure

```
minecraft/
├── docker-compose.yml
├── .env                      # Configuration
├── paper/
│   ├── plugins/              # PaperMC plugin JARs
│   └── config/               # Paper config files
├── fabric/
│   └── mods/                 # Fabric mod JARs
├── setup/
│   ├── paper-squaremap.sh    # Squaremap web map
│   ├── paper-essentials.sh   # EssentialsX admin commands
│   ├── paper-geyser.sh       # Geyser + Floodgate (Bedrock crossplay)
│   ├── bedrock-whitelist.sh  # Whitelist a Bedrock player by gamertag
│   ├── paper-voicechat.sh    # Simple Voice Chat (Paper)
│   ├── paper-chunky.sh       # Chunky pregenerator (Paper)
│   ├── paper-disguise.sh     # DisguisePlugin (mob disguises, Paper)
│   ├── fabric-optimization.sh # Lithium, FerriteCore, etc.
│   ├── fabric-bluemap.sh     # BlueMap web map
│   ├── fabric-voicechat.sh   # Simple Voice Chat (Fabric)
│   ├── fabric-chunky.sh      # Chunky pregenerator (Fabric)
│   ├── fabric-disguise.sh    # Disguises (mob disguises, Fabric)
│   ├── common-datapacks.sh   # Vanilla datapacks
│   ├── migrate-paper-to-fabric.sh  # Paper → Fabric migration
│   └── migrate-fabric-to-paper.sh  # Fabric → Paper migration
└── data/                     # Server data (auto-created)
```

## Configuration

Edit `.env` to customize:
- `VERSION` - Minecraft version. **Pin this after the first start** (e.g. `VERSION=26.3`). With `LATEST`, every restart can upgrade Minecraft and silently break plugins and datapacks. Never set it lower than a version the world has already run on. Changes only apply after `docker compose --profile paper up -d` (recreate), not `restart`.
- `MEMORY` - JVM heap size
- `VIEW_DISTANCE` / `SIMULATION_DISTANCE` - Chunk loading
- `SEED` - World seed
- `WORLD_BORDER` - Overworld/End border diameter (default: 5000)
- `NETHER_BORDER` - Nether border diameter (default: 625, should be WORLD_BORDER/8)
- `RCON_PASSWORD` - Minecraft RCON password (change this!)
- `RWA_USERNAME` / `RWA_PASSWORD` - RCON web admin login
- `MAP_BIND` - Bind address for the web map port (default `0.0.0.0`, i.e. public). Set to `127.0.0.1` when serving the map through nginx (see [Web map behind nginx](#web-map-behind-nginx-optional))
- `ENABLE_WHITELIST` - Enable whitelist (default: true)
- `WHITELIST` - Comma-separated Minecraft usernames
- `MODRINTH_PROJECTS` - Paper plugins auto-updated from Modrinth on every start (default: `viaversion,skinsrestorer`; see [Auto-updating plugins](#auto-updating-plugins-and-java-version-compatibility))
- `FABRIC_MODRINTH_PROJECTS` - Same for Fabric mods (default: `fabric-api,skinsrestorer`)

## Ports

| Port | Service |
|---|---|
| 25565 | Minecraft server |
| 8080 | Squaremap web UI (Paper), public unless `MAP_BIND=127.0.0.1` |
| 8100 | BlueMap web UI (Fabric), public unless `MAP_BIND=127.0.0.1` |
| 19132/udp + tcp | Geyser: Bedrock Edition players (Paper) |
| 24454/udp | Simple Voice Chat |
| 4326 | RCON web UI (optional, localhost only) |
| 4327 | RCON websocket (optional, localhost only) |

## Useful Commands

```bash
# Stop server
docker compose --profile paper down
# or
docker compose --profile fabric down

# Backup world
tar -czf backup-$(date +%Y%m%d).tar.gz data/world*

# Update server
docker compose pull
docker compose --profile paper up -d

# View resource usage
docker stats minecraft-server
```

## Troubleshooting

**Server stuck in a restart loop.** With `restart: unless-stopped` a server that fails during startup restarts forever, and nothing looks wrong from outside except that nobody can connect. Check:

```bash
docker inspect -f '{{.RestartCount}}' minecraft-server   # anything large = crash loop
docker logs --tail 100 minecraft-server | grep -E 'ERROR|Caused by'
```

**`Unbound values in registry ... minecraft:loot_table` / `Failed to load datapacks`.** A datapack is outdated for the current Minecraft version (common with Vanilla Tweaks packs after an upgrade). Move it out of `data/world/datapacks/`, start the server, then download a version of the pack for the new Minecraft version.

**`Error loading plugin: zip END header not found`.** A plugin jar is corrupt or a failed download (check for a tiny file in `paper/plugins/`). Delete it from both `paper/plugins/` and `data/plugins/` and download it again.

**Squaremap web UI (port 8080) not responding.** squaremap jars are built for one Minecraft version. Look for `This squaremap jar is built for Minecraft X` in the logs. Run `./setup/paper-squaremap.sh` again to get the matching build.

**`EssentialsX ... is not in valid version format`.** EssentialsX older than 2.22 can't parse Minecraft 26.x version numbers. Run `./setup/paper-essentials.sh` again.

**Multiverse worlds won't load or portals don't teleport after upgrading to Minecraft 26.x.** The logs show `Can't load this world because the folder was deleted/moved` and `Portal ... has an invalid DESTINATION!`. Minecraft 26.x moves every extra world into the main world's folder (`data/world/dimensions/minecraft/<name>`), and Multiverse 4.x doesn't look there. The world data is still there. Upgrade to Multiverse 5: back up `data/plugins/Multiverse-*`, delete the old `Multiverse-*.jar` files from `paper/plugins/` and `data/plugins/`, add the plugins to `MODRINTH_PROJECTS`, and recreate the container (`docker compose --profile paper up -d`):

```bash
MODRINTH_PROJECTS=viaversion,multiverse-core,multiverse-portals,multiverse-inventories
```

On first start, Multiverse 5 converts its 4.x settings, worlds and portals by itself. Check with `mv list` and `mvp list` in the console.

**Admins stay in survival in a Multiverse creative world.** Regular players get creative mode, but admins keep their hunger bar, can't fly and see the survival inventory. Multiverse only sets a world's gamemode for players without `mv.bypass.gamemode.<world>`, and a LuckPerms group with `*` (all permissions) has that bypass. Remove the bypass for the group, then have the admin leave the world and come back through the portal:

```bash
docker exec minecraft-server rcon-cli "lp group admin permission set mv.bypass.gamemode.* false"
```

**Java players get `Outdated server`.** Their client is newer than the server. Check that `viaversion` is in `MODRINTH_PROJECTS` and restart, so it updates to a build that knows the new version. If it says `Outdated client` instead, the player's game is older than the server: they should update, or you can add `viabackwards`.

**Bedrock players get "Outdated Geyser proxy".** A new Bedrock version came out. Update Geyser (restart if it's in `PLUGINS`, otherwise run `./setup/paper-geyser.sh` again). GeyserMC usually supports new Bedrock versions within days. Run `geyser version` in the console to see the supported range.

**Fabric won't start: `Mod 'Fabric API' (fabric-api) ... duplicate`.** Fabric API is now auto-installed through `FABRIC_MODRINTH_PROJECTS`; delete the old manually downloaded copies (`rm fabric/mods/fabric-api-*.jar data/mods/fabric-api-*.jar`) and restart; the container downloads a single fresh copy.

**After upgrading Minecraft:** restart so auto-updated plugins refresh, run the setup scripts again for manually installed plugins, check datapacks, then pin `VERSION` in `.env`.

## Web map behind nginx (optional)

By default the web map is published straight to the internet on port 8080 (Squaremap) or 8100 (BlueMap). To serve it through an nginx reverse proxy on a subdomain instead, and keep it away from bots that scan the internet:

1. Set `MAP_BIND=127.0.0.1` in `.env` and recreate the container (`docker compose --profile paper up -d`). The map port then only listens on localhost.
2. Point a DNS record (or a `*.example.com` wildcard) at the server.
3. Add an nginx site for the subdomain (example for Squaremap; use port 8100 for BlueMap):

   ```nginx
   server {
       listen 80;
       listen [::]:80;
       server_name map.example.com;

       location / {
           proxy_pass         http://127.0.0.1:8080;
           proxy_http_version 1.1;
           proxy_set_header   Host $host;
           proxy_set_header   X-Real-IP $remote_addr;
           proxy_set_header   X-Forwarded-For $proxy_add_x_forwarded_for;
           add_header         X-Robots-Tag "noindex, nofollow" always;
       }
   }
   ```

4. Add a catch-all `default_server` that returns 404, so requests to the bare IP or an unknown hostname don't land on the map:

   ```nginx
   server {
       listen 80 default_server;
       listen [::]:80 default_server;
       server_name _;
       return 404;
   }
   # For 443, add a matching default_server with a self-signed cert and `return 404;`
   ```

**Why plain HTTP and no certificate?** Every publicly trusted TLS certificate (Let's Encrypt included) is published in public [Certificate Transparency](https://certificate.transparency.dev/) logs, hostname included. Scanners watch those logs and probe new hostnames within minutes. A subdomain served over plain HTTP, with no certificate, never appears there, and with a wildcard DNS record it isn't visible in DNS either. Internet-wide scanners only see the IP, which returns 404. This hides the map from automated scanning, but it isn't access control: anyone who has the URL can open it. If you need that, add `auth_basic` to the server block. A login sent over plain HTTP is unencrypted, so it then needs HTTPS too, which means the hostname becomes public.

Don't run `certbot` for this hostname. Any hostname that has ever had a certificate is permanently in the logs, so if that happens, switch to a new name.

## Firewall

**Docker-published ports bypass ufw.** Docker writes its own iptables rules ahead of ufw, so a port published as `"8080:8080"` is reachable from the internet even if ufw doesn't allow it. `ufw deny` has no effect on it. To keep a container port private, either:

- bind it to localhost in `docker-compose.yml` (`"127.0.0.1:8080:8080"`, or `MAP_BIND=127.0.0.1` for the web map), or
- block it with your hosting provider's firewall (e.g. Hetzner Cloud Firewall, AWS security group), which sits in front of the server.

In this setup only the game ports need to be public:

| Port | Public? |
|---|---|
| 25565/tcp | Yes: Minecraft |
| 19132/udp + tcp | Yes, if using Geyser: Bedrock Edition players |
| 24454/udp | Yes: Simple Voice Chat |
| 8080 / 8100 | Optional: web map (`MAP_BIND`) |
| 4326 / 4327 | No: bound to localhost, use an SSH tunnel |
| 25575 | No: RCON is never published |

ufw is still useful for services that run outside Docker (e.g. SSH, nginx):

```bash
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp      # nginx, if serving the map via a reverse proxy
sudo ufw allow 443/tcp
```
