# Tehchno Studios — Burger & Fry Diner

Playable Game 1 MVP for the **Tiny Business Empire** plan: a cozy, hands-on diner tycoon. Source of truth is this Git repo. Rojo syncs Luau into Roblox Studio. Studio MCP is for playtests, instances, and screenshots — not for editing Rojo-managed scripts.

This is a Roblox Luau/Rojo project, not a web app.

## What you get

- Rojo 7.8.0 project (`src/shared`, `src/server`, `src/client`)
- Reusable server-authoritative core: data, cash, inventory, upgrades, monetization, anti-exploit, remotes, analytics
- Procedural diner world that runs on a **blank Baseplate**
- 6 player plots, station cook timers, NPC customers, 7 upgrades + Drive-Thru tier-up
- Placeholder monetization IDs (`0`) until the experience is published

## Windows setup (DESKTOP-SEGEUJS)

Keep the repo and tools off the tight C: drive. Use **E:**.

1. Install [Git](https://git-scm.com/) if needed.
2. Install [Roblox Studio](https://create.roblox.com/docs/studio/setup) and sign in. Studio always installs to `%LOCALAPPDATA%\Roblox\` on C:.
3. Clone this repo:

```bat
mkdir E:\RobloxStudio
cd /d E:\RobloxStudio
git clone <this-repo-url> tehchno-studios
cd tehchno-studios
```

4. Install [Rokit](https://github.com/rojo-rbx/rokit) (toolchain manager), then Rojo 7.8.0 from the pin in `rokit.toml`:

```bat
rokit self-install
rokit install
rojo --version
```

You should see `Rojo 7.8.0`.

5. Install the Rojo Studio plugin once:

```bat
rojo plugin install
```

6. In Cursor, install the **Luau Language Server** extension (JohnnyMorganz) from Open VSX.

## Run the game in Studio

1. Open Roblox Studio and create a **Baseplate** place (File → New → Baseplate). Save it once (File → Save to Roblox) so it has a Place ID.
2. In the repo folder:

```bat
cd /d E:\RobloxStudio\tehchno-studios
rojo serve
```

Rojo listens on `localhost:34872`.

3. In Studio: **Plugins → Rojo → Connect**.
4. Press **Play**. The server builds the plaza, 6 diner plots, stations, and HUD. No map file is required.

Live sync: edit a `.luau` file, save, and Rojo updates the open place. Do not edit those scripts by hand in Studio — the next sync overwrites Studio-side script changes.

## Enable Studio MCP for Cursor

Studio’s built-in MCP server is local stdio. Cursor must run on the **same PC** as Studio.

1. Studio → **Assistant** → **…** → **Manage MCP Servers**
2. Turn on **Enable Studio as MCP server**
3. Quick connect → **Cursor**
4. Confirm the green connected indicator

Manual Cursor `mcp.json` on Windows:

```json
{
  "mcpServers": {
    "Roblox_Studio": {
      "command": "cmd.exe",
      "args": ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]
    }
  }
}
```

Rule: code changes go in Git/Rojo. Use MCP for the data model, playtests, console output, and screenshots.

## DataStore testing in Studio

Play Solo works **before** API access is enabled: `DataManager` falls back to in-memory profiles so the session never crashes.

To test real saves:

1. Studio → **Home → Game Settings → Security**
2. Turn on **Enable Studio Access to API Services**
3. Play, earn cash, stop, play again, and confirm cash persisted

Published servers always use DataStores. Session locking, retries, `BindToClose` flush, and capped offline earnings are already wired.

## First-session loop

1. You spawn on your plot (`<Name>'s Diner`).
2. Follow the glowing arrow: Supply Crate → Grill → Prep Station → Serving Counter plates [E] (waiting customers grab their meal automatically) → first upgrade (fries: Supply Crate → Fryer → Serving Counter plates).
3. Cooking runs on the station's floating countdown timer; grab the food when it shows READY.
4. Buy upgrades from the HUD or the plot Upgrade Board.
5. Save $450 and buy **Drive-Thru Window** to unlock Tier 2 cars.

The Shop drawer never auto-opens. Passes and products stay placeholders until real IDs replace `0` in `src/shared/Config/Monetization.luau`.

## Project layout

```
rokit.toml
default.project.json
src/shared/          -> ReplicatedStorage.Shared
src/server/          -> ServerScriptService.Server
src/client/          -> StarterPlayer.StarterPlayerScripts.Client
```

| Path | Role |
|---|---|
| `src/server/Core/` | DataManager, Currency, Inventory, Upgrades, Monetization, AntiExploit, Analytics |
| `src/shared/Core/Net.luau` | RemoteEvent registry |
| `src/shared/Config/` | Diner balance + monetization placeholders |
| `src/server/Diner/` | World gen, plots, cooking, customers |
| `src/client/Diner/` | HUD, onboarding beam |

## CI and publishing

- `.github/workflows/build.yml` runs `rojo build -o build.rbxl` on push/PR.
- `.github/workflows/publish.yml` is manual (`workflow_dispatch`). It builds, then `PATCH`es the Open Cloud Assets API and polls the operation.

Publishing needs a **user-owned** API key (group keys cannot be granted publish):

- Live publish: `universe:publish`
- Save unpublished version: `universe-places:write`

Add repo secrets `ROBLOX_API_KEY` and `ROBLOX_PLACE_ID`. Leave `publish` false until you intend to go live.

Open Cloud publishing does not update EditableImage, EditableMesh, PartOperation, SurfaceAppearance, or BaseWrap. This MVP uses Parts only, so Assets API publish is enough.

## Local build (optional)

```bat
rojo build -o build.rbxl
```

`*.rbxl` files are gitignored.
