# Roblox Port Setup (CookieClicker_3)

This folder contains a **functional Roblox Lua (Luau) port** of the exported Rec Room project.

## Paste Layout in a blank Roblox place

- `ReplicatedStorage/Modules`
  - `GameConfig` (**ModuleScript**)
  - `EnemyProfiles` (**ModuleScript**)
  - `WeaponProfiles` (**ModuleScript**)
- `ServerScriptService`
  - `GameServer` (**Script**)
  - `Modules/PlayerDataService` (**ModuleScript**)
  - `Modules/EnemyService` (**ModuleScript**)
  - `Modules/WeaponService` (**ModuleScript**)
- `StarterPlayer/StarterPlayerScripts`
  - `GameClient` (**LocalScript**)
- `Workspace`
  - `CookieSpin` (**Script**)

> Important: `GameServer` creates all required runtime instances automatically (arena map, cookie interactable, core/base object, enemy folder, shop pads, remotes, and starter tools).

## Included systems

- Cookie clicker economy
- Weapon system (starter gun + purchasable rifle)
- Server-authoritative firing, damage, reload, and rewards
- Enemy wave spawning + AI movement + base damage
- Upgrade progression (click income, player weapon damage, base/core max health)
- HUD state updates and feedback toasts

No external dependencies are required.
