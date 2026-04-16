# Roblox Port Package (CookieClicker_3-inspired)

This folder contains a **drop-in Roblox LuaU port** that recreates a multiplayer cookie clicker loop with combat, enemies, and purchasable upgrades.

## Folder-to-Service mapping
Copy scripts into a blank Roblox place using this mapping:

- `Game/ReplicatedStorage/*` -> `ReplicatedStorage`
- `Game/ServerStorage/*` -> `ServerStorage`
- `Game/ServerScriptService/*` -> `ServerScriptService`
- `Game/StarterPlayer/StarterPlayerScripts/*` -> `StarterPlayer/StarterPlayerScripts`

## Included gameplay systems
- Click/touch cookie generator that awards Cookies currency.
- Wave-based enemy spawner with scaling HP/reward values.
- Server-authoritative damage and rewards.
- Buy stations for:
  - Click Power upgrade
  - Fire-rate upgrade
  - Base damage upgrade
- Auto-created blaster tool in StarterPack.
- Client HUD (currency, wave, enemies left, weapon stats).

## Script type notation
Each script starts with a first-line comment showing intended type:
- `--!strict` + `-- ScriptType: Script` (server scripts)
- `--!strict` + `-- ScriptType: LocalScript` (client scripts)
- `--!strict` + `-- ScriptType: ModuleScript` (modules)

## Notes
- This is a practical gameplay port built from available room metadata (clicker/game context) rather than a byte-perfect conversion of Rec Room binary scene/chip graphs.
- All core runtime parts are spawned by script so it works in a blank place.
