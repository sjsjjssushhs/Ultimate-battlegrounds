# NEIGHBOURS — Urban Sandbox Source

Complete Da Hood-style systems for the existing NEIGHBOURS Roblox map, delivered as
copy-paste-ready Luau source (29 scripts) plus an optional Rojo-style layout.

**Start here: [INSTALL.md](INSTALL.md)** — Option A is a single paste into the Studio
Command Bar (`OneCommandInstall.lua`) that installs all 29 scripts with correct names in
one go; Option B is the manual per-script guide.

## What's included

| System | Highlights |
|---|---|
| Combat | Server-validated punches, combos with finishers, heavy attacks, blocking, dodging, stun, knockback, hit reactions, ragdoll knockdowns, procedural replicated animations |
| Weapons | 12 weapons across pistols / revolvers / shotguns / SMGs / rifles / melee — every model built procedurally, server-side fire validation, spread, damage falloff, headshots, mags + reserve ammo |
| Economy | Server-authoritative cash + bank, ATMs, deposits/withdrawals, player payments, cash drops, DataStore persistence |
| Vehicles | 11 vehicles (5 supercars, 5 luxury, 1 starter) built from code with real constraint physics — spring suspension, motor wheels, steering servos, headlights, brake lights, locking, respray, speedometer |
| Dealership | Pedestal displays with rotating preview cars, buy prompts, garage with spawn/store |
| Inventory | Saved item/weapon inventory, equip/use, ammo types, consumables, armour |
| Character | Skin tones, 5 procedural haircuts + colours, streetwear (hoodies, tracksuits, jackets, trainers, caps, chains, masks) — all saved and re-applied on respawn |
| Shops & map | Gun shop, corner shop, clothing store, barber, bank, safe zones, job hub (pizza + trash jobs), ATMs, houses, garage — auto-attaches to named parts in your own map |
| Interactions | Cash transfers, item+cash trading with live two-sided UI, emotes, sitting, safe-zone protection |
| UI | Dark urban HUD (cash, bank, health, armour, weapon + ammo, speedometer), tabbed menu, notifications, hitmarkers, tracers, damage numbers |

## Architecture

* `NeighboursShared` (ReplicatedStorage) — config + definitions + remote layer
* `NeighboursServer` (ServerScriptService) — 14 server services, one bootstrap script
* `NeighboursClient` (StarterPlayerScripts) — 5 client controllers, one bootstrap script

Everything multiplayer-safe: server validates every action; clients only send intents.
