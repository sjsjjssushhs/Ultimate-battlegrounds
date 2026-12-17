# Ultimate Battlegrounds

Anime-inspired Roblox fighting game framework in the style of *The Strongest Battlegrounds*.
Full combat system: M1 combo with launcher/downslam finishers, M2 block breaker, blocking,
dashing with afterimages, four data-driven abilities, an ultimate meter, and a **G-key
world-ending ability** that physically flings the map into the sky. Every effect and the
entire HUD is generated procedurally in code — zero asset uploads required to run.

## Controls

| Input | Action |
| --- | --- |
| Left Mouse | M1 — 4-hit combo. On hit 4: hold **Space** to launch, or attack while falling to downslam |
| Right Mouse | M2 — heavy strike, **breaks blocks** |
| **F** (hold) | Block (reduces damage 78%, can be guard-broken by M2) |
| **Q** | Dash with afterimages |
| **1** | Crimson Slash — blink-forward cleave with shockwave |
| **2** | Meteor Fist — leap + ground crater AoE |
| **3** | Void Barrage — 8 teleport strikes around the nearest target + finisher |
| **4** | Heaven Piercer — piercing aura beam |
| **G** | **WORLD SHATTER** (needs 100% ultimate meter) — cinematic charge, then flings all map geometry within 260 studs, damages and ragdolls every player, darkens the sky |

The ultimate meter fills by dealing damage (45%), taking damage (30%), combo bonuses, and KOs (+10).

## Setup

### Option A — Rojo (recommended)

1. Install [Rojo](https://rojo.space) (`aftman add rojo-rbx/rojo` or from releases).
2. Open this folder and run `rojo build -o UltimateBattlegrounds.rbxlx` for a full place file, or `rojo serve` and connect from an existing place via the Rojo plugin.
3. Press Play. Everything works immediately — UI, VFX, procedural animations are all code-generated.

### Option B — Manual (Studio only)

Copy by folder, matching `default.project.json`:

- `src/shared` → a folder named `UBShared` in **ReplicatedStorage** (all children are ModuleScripts)
- `src/server/init.server.lua` → a **Script** named `UBServer` in **ServerScriptService**, with `CombatService` and `UltimateService` as ModuleScripts inside it
- `src/client/init.client.lua` → a **LocalScript** named `UBClient` in **StarterPlayerScripts**, with the other client files as ModuleScripts inside it

## Architecture

```
src/shared   → ReplicatedStorage/UBShared
  GameConfig      every tunable number (damage, cooldowns, colors, sounds)
  Moves           data-driven ability definitions (read by client AND server)
  Remotes         remote registry (CombatRequest, StateUpdate, VFX, ...)
  Hitbox          spatial-query hitbox engine (GetPartBoundsInBox/Radius)
  Signal          dependency-free signal class
  Spring          damped spring for smooth motion
  AnimationData   animation registry — paste real animation IDs here
  ProceduralAnim  keyframed Motor6D procedural animator (R6 + R15)

src/server   → ServerScriptService/UBServer
  CombatService   authoritative combat: rate limiting, cooldowns, combos,
                  block/guard-break, stun, ragdoll, meter, damage numbers
  UltimateService WORLD SHATTER: charge cinematic, map destruction
                  (unanchors + flings real parts), mass damage/ragdoll

src/client   → StarterPlayerScripts/UBClient
  CombatController     input, M1/M2 combo state machine, block, dash,
                       ability sequences, ultimate
  AnimationController  plays uploaded animations, falls back to procedural
  VFXController        shockwaves, slashes, craters, beams, hitsparks,
                       afterimages, ultimate cinematics — all procedural
  UIController         fully programmatic HUD: health + damage ghost bar,
                       ultimate meter with ready pulse, ability bar with
                       cooldown sweeps, combo counter, damage numbers,
                       hurt vignette, white flash
  CameraController     spring camera shake, FOV kicks, combat blur
  StateController      routes server state (meter, combo, knockback, leap,
                       barrage, cooldowns) to UI and character physics
  RagdollController    client-owned ragdoll via BallSocketConstraints
```

**Security model:** the client only *requests* actions. The server re-validates everything —
request rate limits, server-side cooldowns, combo-window math, hitboxes run exclusively on
the server, and knockback/teleports are replicated back through `StateUpdate` to the owning
client (which owns its character's physics).

## Adding real animations

`AnimationData.lua` entries with `Id = 0` use the built-in procedural animator (local view
only). Upload your animations to Roblox, then:

```lua
M1_1 = { Id = 123456789, Priority = Enum.AnimationPriority.Action, Loop = false },
```

Tracks play through the Animator and **replicate to every player automatically**.

## Tuning

Everything is in `GameConfig.lua` and `Moves.lua`: damage, windups, cooldowns, knockback,
meter rates, ultimate radius/fling power, colors, sounds. Designers never touch logic files.
