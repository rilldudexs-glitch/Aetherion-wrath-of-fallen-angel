# Original Offline 3D RPG — Project Workspace

This repository now contains two separate tracks:

1. **Sailor Piece research archive** under `docs/sailor-piece-database/`. It records reference-game observations and evidence status. Community reports are not automatically verified facts.
2. **Original offline RPG design** in the other `docs/` files. This project uses broad genre/system patterns as research input, while all game names, characters, maps, quests, assets, and content must be original.

## Core direction

- Third-person 3D open-world action RPG.
- Single-player and fully playable offline.
- Progression through quests, levels, attributes, mastery, skills, activities, and exploration.
- Designed with low-end Android performance in mind.
- No online dependency for core progression.

## Documents

- [Game Design Document](docs/game-design-document.md)
- [Offline Adaptation and Technical Architecture](docs/offline-adaptation.md)
- [Data Model and Balancing Framework](docs/data-model.md)
- [Production Roadmap](docs/production-roadmap.md)
- [Post-Release Expansion Plan](docs/phase-5-expansion.md)
- [Vertical Slice Specification](docs/vertical-slice-spec.md)
- [Sailor Piece Research Archive](docs/sailor-piece-database/README.md)

## Current production status

Pre-production documentation is in place. The first playable milestone is a small vertical slice: one hub, one region, a quest chain, one enemy archetype, one boss, progression rewards, and reliable local saves.

A Godot 4.x starter project now exists at the repository root. It uses the Compatibility renderer as a low-end Android starting point; this is a provisional choice and still needs import, export, and device profiling.


## Current playable prototype status

The project now launches `scenes/vertical_slice.tscn` by default. The scene builds a small procedural Greenwake training field, a capsule placeholder player, a follow camera, keyboard movement, basic touch-direction buttons, and a discovery button that publishes the Old Watchfield quest event.

This is a **graybox prototype**, not yet the full RPG. It has no authored character model/animations, production combat, full inventory interface, island streaming, or Android export package. The earlier event test harness remains available at `scenes/runtime_test.tscn`. The new scene and scripts have been committed but have not been compiled or run in Godot in this environment.


### Combat graybox update

The 3D vertical slice now includes a simple procedural humanoid placeholder with a visible blade, basic movement bob/arm swing, one Field Stalker training enemy, a short telegraphed enemy attack, player HP, light attack, dodge, jump, and touch buttons. Defeating the Field Stalker publishes the existing `defeat / enemy_field_stalker` quest event. All models are primitive graybox meshes and the combat values are prototype tuning only.


### Combo combat and offline rewards update

The graybox now has a three-step light combo (20 / 23 / 30 prototype damage), a separate heavy strike, enemy hit-stun/knockback, and keyboard/touch heavy-attack input. A new `ProgressionRuntime` receives quest rewards and grants Field Stalker test rewards (EXP, Silver Marks, and Woven Fiber), tracks level/EXP/currency/basic item stacks, and persists them locally in `user://progression_state.json`. The HUD displays level, EXP progress, and currency. These are early prototype systems: there is no full inventory screen, equipment UI, balanced drop table roll, or attribute allocation yet. The updated scripts have not been compiled or run in Godot in this environment.


### Inventory, attributes, and data-driven loot

The prototype now loads enemy-to-reward-table mappings from `data/enemies.json` and reward definitions from `data/reward-tables.json`. Enemy defeats grant the configured EXP, randomized currency range, guaranteed material ranges, and optional weighted item rolls. The inventory panel lists owned items and supports claiming stack-overflow items from a pending-claims queue. Each level-up grants three attribute points; the BAG panel lets the player spend them on Vitality, Power, Technique, or Endurance. Vitality increases max HP and Power adds melee damage; Technique and Endurance are recorded but their combat/energy effects still need their respective skill and stamina systems. Progression, inventory, pending claims, and attributes are saved locally. This remains a prototype UI and reward implementation; transaction recovery, full inventory slot limits, gear/equipment screens, and Godot runtime validation remain outstanding.


### Equipment, loadout, and first active skill

A lightweight `LoadoutRuntime` now reads the authored equipment and discipline-skill catalogs. It tracks owned/equipped gear by slot, checks level requirements, applies equipped Power to the prototype's melee hit calculation, persists the loadout separately, and adds an Energy pool with regeneration and cooldown handling for the first active discipline skill, Rising Arc. The BAG panel exposes starter-blade equip and Rising Arc unlock/cast controls; a touch SKILL button and keyboard L key are also available. This is the first runtime slice only: equipment drops, full gear acquisition, visual weapon swapping, all other skills, defense/stat integration, and balance validation remain future work. Godot compilation and device testing have not yet been performed.


### Second active skill and defensive reposition

The loadout skill runtime now returns each skill's authored role. The vertical-slice UI includes a Guarded Step unlock/cast control (level 5 gate from the skill catalog). Casting it consumes Energy, starts its catalog cooldown, and performs a short defensive reposition using the prototype dodge window. This is still a simple graybox behavior rather than a final animation or true guard/parry system. The earlier keyboard/touch skill input and panel controls were also normalized to real source line breaks after an editing-format issue was found. Godot compilation/device validation remains outstanding.


### First boss arena prototype — Shrine Guardian

The training-field graybox now has a gated Shrine Guardian trial after the Field Stalker is defeated. The Guardian has a 420 HP bar, two phases with a 50% transition, two alternating telegraphed attack patterns, and phase-two tempo/damage increases. A first-clear reward path uses the existing Shrine Guardian reward tables, persists first-clear state, and grants the Guardian Token equipment item. This is a prototype arena encounter: attacks are proximity checks rather than authored hitboxes, the boss uses the existing primitive humanoid placeholder, and no Godot build/device test has been run.


### Quiet Shrine dungeon graybox

The vertical slice now includes an enclosed Quiet Shrine arena reachable from the **ENTER DUNGEON** HUD control. The instance prototype runs three enemy waves followed by the Shrine Guardian boss room. Wave enemies reuse the Field Stalker placeholder and reward table with a small HP increase per wave. Defeating the boss grants the existing first-clear/repeat reward path and returns the player to Greenwake; being defeated inside the instance resets the run and returns the player to the field. The room is built from a few primitive meshes and reuses the existing enemy actor to keep the prototype lightweight. This is a single-room graybox representation of the larger authored dungeon graph, not yet a full room-by-room traversal or checkpoint system. Godot compilation and Android device testing have not been performed.


### Greenwake open-world starter area

The graybox has been refocused around the open-world loop: Hearthstead starter village, a visible road leading toward Meadow Path and Old Watchfield, simple low-cost village houses and tree clusters, and a larger walkable ground footprint. The HUD reports the current broad zone (Hearthstead, Meadow Path, Old Watchfield, Stonewake approach, or Greenwake wilds). The Shrine Trial remains an optional activity control rather than the main world progression. This is still a single-scene prototype with placeholder geometry; the other islands, real NPC interactions, streaming, boats, and production assets are not implemented in the runtime yet. No Godot compile or Android device test has been performed.

### First Hearthstead NPC and quest interaction

Hearthstead now has Mira, the Frontier Guide, as a visible NPC with a proximity-gated TALK interaction. Her panel reads the quest catalog and shows available, active, completed-but-unclaimed, and claimed quests. Players accept tasks from Mira, complete objectives in the world, then return to claim EXP, currency, and item rewards. Prerequisite quests unlock only after the previous reward is claimed, so the intended loop is talk → accept → explore/fight → return → claim → continue. QuestRuntime persists separate active, completed, and claimed states; older saves migrate completed quests as already claimed to avoid duplicating rewards that were granted by the previous implementation. This remains a graybox NPC and simple UI interaction; authored dialogue, voiced lines, full quest journal/map markers, and Godot/device validation remain future work.

### Virtual joystick and stabilized follow camera

Mobile movement uses a circular virtual joystick supporting 360-degree input, with keyboard movement retained for desktop testing. The camera uses a separate root-level follow rig and frame-rate-independent exponential smoothing. This is a source-level implementation; validate touch capture, camera feel, and Android performance in a later device build before treating the controls as final.



## Sailor Piece pattern adaptation

Research patterns have been translated into original, offline-first Aetherion system contracts. See [Adaptation Workspace](docs/sailor-piece-adaptation/README.md), [Systems Adaptation Matrix](docs/sailor-piece-adaptation/systems-adaptation-matrix.md), and [Implementation Backlog](docs/sailor-piece-adaptation/implementation-backlog.md). These are design specifications, not a claim that every system is implemented in the runtime.


### Combined combat, encounter, and mobile optimization batch

The current vertical slice now includes capped damage/impact feedback, small camera shake, one-shot skill and counter synergies, three Field Stalker attack timings, an elite Quiet Shrine final wave, and a three-phase Shrine Guardian encounter. An offline Greenwake Field Patrol event can be started from the FIELD EVENT control after its prerequisite quest is claimed; Field Stalker defeats advance the event and its completion reward is keyed per run. New performance preset data targets low-end Android, and the graybox directional light has real-time shadows disabled. See [Combined Implementation Batch](docs/phase-1-8-implementation.md) for the exact scope and limitations. These changes are source-level implementations and still require Godot CI and Redmi 7 device validation.


### Six-phase production roadmap

The roadmap now runs from Phase 0 (pre-production) through Phase 5 (post-release expansion). The Phase 5 design reuses the existing offline endgame catalog for Echo Tower, Resonance Rift, mastery challenges, hidden-boss remnant content, and local collection records. These remain design/data foundations until their gameplay runtimes and save integration are implemented and tested. See [Post-Release Expansion Plan](docs/phase-5-expansion.md).
