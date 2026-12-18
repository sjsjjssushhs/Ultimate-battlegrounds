# NEIGHBOURS — Install Guide

## Option A — One command (recommended)

1. Open `OneCommandInstall.lua` in this folder, **copy the entire file**.
2. In Roblox Studio, open the **Command Bar** (View > Command Bar if hidden).
3. Paste the whole file into the command bar and press **Enter**.

It creates every folder, script and module with the correct names and source, and prints
`[Neighbours] Installer done: ...` when finished. It is safe to re-run: it only overwrites
the scripts it installs, never your map. (Command bar has write permission for script
sources; normal game scripts do not, which is why this must be the command bar.)

Then continue at **Step 4 — Enable saving** below.

---

# Manual copy-paste install (Option B)

This source adds a complete Da Hood-style urban sandbox on top of your **existing** map:
nothing here deletes or replaces your work. Every built location lives in one
`NeighboursLocations` folder in Workspace that you can move or delete freely.

There are **29 scripts** in 3 groups. Script **names must match exactly** (they are how the
modules find each other).

---

## Step 1 — ReplicatedStorage (8 ModuleScripts)

1. In Roblox Studio, open **ReplicatedStorage** and create a **Folder** named `NeighboursShared`.
2. Inside it, create a **ModuleScript** for each file below. Name it exactly as shown,
   open it, delete the default code, paste the file's contents.

| File in this repo | Create ModuleScript named |
|---|---|
| `1_ReplicatedStorage/NeighboursShared/Config.lua` | `Config` |
| `1_ReplicatedStorage/NeighboursShared/Util.lua` | `Util` |
| `1_ReplicatedStorage/NeighboursShared/Remotes.lua` | `Remotes` |
| `1_ReplicatedStorage/NeighboursShared/WeaponDefinitions.lua` | `WeaponDefinitions` |
| `1_ReplicatedStorage/NeighboursShared/VehicleDefinitions.lua` | `VehicleDefinitions` |
| `1_ReplicatedStorage/NeighboursShared/ItemDefinitions.lua` | `ItemDefinitions` |
| `1_ReplicatedStorage/NeighboursShared/ClothingDefinitions.lua` | `ClothingDefinitions` |
| `1_ReplicatedStorage/NeighboursShared/SoundIds.lua` | `SoundIds` |

## Step 2 — ServerScriptService (1 Script + 14 ModuleScripts)

1. In **ServerScriptService**, create a **Script** named `NeighboursServer`.
   Paste in `2_ServerScriptService/NeighboursServer.server.lua`.
2. **Inside that Script** (select the script, Insert > ModuleScript so it becomes a child),
   create a **Folder** named `NeighboursServerModules`.
3. Inside the folder, create these **ModuleScripts** (name exactly, paste contents):

| File | ModuleScript name |
|---|---|
| `DataService.lua` | `DataService` |
| `EconomyService.lua` | `EconomyService` |
| `RagdollService.lua` | `RagdollService` |
| `CombatService.lua` | `CombatService` |
| `InventoryService.lua` | `InventoryService` |
| `WeaponService.lua` | `WeaponService` |
| `VehicleService.lua` | `VehicleService` |
| `DealershipService.lua` | `DealershipService` |
| `CharacterService.lua` | `CharacterService` |
| `ShopService.lua` | `ShopService` |
| `JobService.lua` | `JobService` |
| `InteractionService.lua` | `InteractionService` |
| `SafeZoneService.lua` | `SafeZoneService` |
| `MapService.lua` | `MapService` |

## Step 3 — StarterPlayerScripts (1 LocalScript + 5 ModuleScripts)

1. In **StarterPlayer > StarterPlayerScripts**, create a **LocalScript** named `NeighboursClient`.
   Paste in `3_StarterPlayerScripts/NeighboursClient.client.lua`.
2. Inside it, create a **Folder** named `NeighboursClientModules`.
3. Inside the folder, create these **ModuleScripts**:

| File | ModuleScript name |
|---|---|
| `UIBuilder.lua` | `UIBuilder` |
| `EffectsController.lua` | `EffectsController` |
| `HUDController.lua` | `HUDController` |
| `InputController.lua` | `InputController` |
| `Menus.lua` | `Menus` |

## Step 4 — Enable saving

* **Game Settings > Security > Enable Studio Access to API Services** — ON
  (required for DataStores while testing in Studio).
* Publish the place once before testing so DataStores can load.

## Step 5 — Play test

Press Play. You should see in Output:
`[Neighbours] Loaded service: ...` ×14, then `[Neighbours] All services started.`
and `[Neighbours] Client ready.`
A "Downtown" block of buildings (gun shop, clothing store, barber, bank, corner shop,
dealership, job hub, safe zones, ATMs, houses, garage) is built near `(60, 0, 40)`.
Everything is inside **Workspace > NeighboursLocations** — drag that whole folder anywhere
to reposition your district.

---

## Using YOUR map instead of the built buildings

For any location, place a part in your map named exactly like a trigger and the system
attaches to it instead of building one:

| Part name in Workspace | Attaches |
|---|---|
| `Neighbours_GunShop` | Gun shop prompt |
| `Neighbours_ClothingStore` | Clothing store prompt |
| `Neighbours_BarberShop` | Barber prompt |
| `Neighbours_ConvenienceStore` | Corner shop prompt |
| `Neighbours_Bank` | Bank ATM prompt |
| `Neighbours_Dealership` | Dealership pad (displays are built around it) |
| `Neighbours_SafeZone` / `Neighbours_SafeZone2` | Safe zone (no combat inside, heals) |
| `Neighbours_House` / `Neighbours_House2` | Skips house build |
| `Neighbours_Garage` | Skips garage build |
| `Neighbours_JobHub` | Skips job hub build |
| `Neighbours_ATM_ATM` / `Neighbours_ATM_ATM2` / `Neighbours_ATM_ATM3` | ATM prompt |

Your existing scripts and map are never touched. If a name clashes with something you
already have, rename either side.

## Controls

| Key | Action |
|---|---|
| **M1** | Punch (fists) · fire gun · melee swing |
| **F** | Heavy punch |
| **C** (hold) | Block |
| **Q** | Dodge (in movement direction) |
| **R** | Reload |
| **TAB** | Main menu (Inventory · Garage · Bank · Wardrobe · Shop · Players · Settings) |
| **M** | Quick inventory |
| **H** / **L** | Headlights / lock-toggle your vehicles |
| **E** | All prompts (shops, ATMs, jobs, buy cars) |

## Tuning & swapping

* **Sounds**: all ids are in `NeighboursShared/SoundIds` and per-weapon in
  `WeaponDefinitions`. If a catalog id stops playing, swap it there — no system code
  changes needed.
* **Prices, damage, economy**: everything is in `NeighboursShared/Config` and the
  definition modules.
* **Vehicle handling**: per-vehicle `TopSpeed / Acceleration / Handling /
  SuspensionStiffness` in `VehicleDefinitions`. The chassis uses real constraints
  (spring suspension, motor wheels, steering servos) built from code — if a specific car
  feels too tippy in your map, raise its `SuspensionStiffness` or lower `TopSpeed`.
* **Combat animations** are procedural (server-driven Motor6D poses) so they replicate to
  every player with zero uploaded animation assets. When you later upload custom
  animations, you can layer them on top in `CombatService.doPunchSwing`.

## Multiplayer notes

* All money, damage, ammo, purchases, trades and inventory are **server-authoritative**;
  clients only send intents.
* Every player's data saves to DataStore `NeighboursPlayerData_v1` (autosave every
  2 minutes, on leave, and on server close).
* Test with **Test > Clients and Servers > 2 players** to verify combat, trading and
  vehicle locking between players.

## Known gaps / next steps

* Vehicle physics was written to be tunable from definitions but the final feel (torque
  values, steering angles) deserves a hands-on pass in Studio on your map's roads.
* Custom animation assets: when you upload punches/reloads via the Animation Editor, drop
  their ids into the combat/weapon services to upgrade from the procedural poses.
* Sound ids point at public catalog sounds; verify each plays in your experience and swap
  freely.
