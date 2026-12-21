# Ultimate-battlegrounds
Fighting game

## Combat foundation

This repository contains a Rojo-ready Roblox source tree in `src`:

- `ReplicatedStorage`: shared combat rules and server-created remotes.
- `ServerScriptService`: authoritative combos, abilities, hit detection, stun, interruption, cooldowns, and knockback.
- `StarterPlayerScripts`: client input, replicated animation state, procedural joint animation, and visual effects.
- `StarterGui`: custom health, combat status, ability, and cooldown UI.

### Controls

- **M1**: four-hit punch combo.
- **F**: hold to block; release to stop blocking.
- **Q + WASD**: dash forward, backward, left, or right. Q without a movement key dashes forward.
- **1**: Uppercut.
- **2**: Downslam.
- **3**: Shockwave.
- **4**: Finisher.

### Animation assets

The included animator is procedural and uses standard R6/R15 `Motor6D` joints. It does not use or invent animation IDs. Authored animation clips are not included; a clip-based replacement can use `ProceduralAnimator.module.lua` as the single animation owner when adding assets.

### Training dummies

Hit detection supports players and models tagged with a `CombatDummy` boolean attribute. Models named `TrainingDummy` are also supported. A dummy must contain a `Humanoid` and a `HumanoidRootPart`.

### Verification

The source includes server-side request validation, rate limiting, cooldown checks, frontal block checks, line-of-sight hit checks, and server-only damage values. Roblox Studio playtesting is still required for animation feel, physics tuning, and multiplayer validation.
