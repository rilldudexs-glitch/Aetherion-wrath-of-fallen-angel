# Sailor Piece Pattern Adaptation — Aetherion

**Purpose:** Convert broad design patterns studied in Sailor Piece into original, implementable systems for this offline RPG.

This folder is the translation layer between the research archive and the game's production specifications. It does not copy Sailor Piece names, characters, maps, art, exact values, item designs, or proprietary expression.

## Source of truth

- Research evidence stays in [Sailor Piece Database](../sailor-piece-database/README.md).
- Original game rules and implementation contracts stay in the main `docs/` specifications and `data/` catalogs.
- This folder records the adaptation decision, cross-system dependencies, and implementation sequence.

## Design constraints

1. Single-player and fully playable offline. No system may require a server, daily login, real-time event, player market, guild members, or online leaderboard.
2. Third-person 3D action RPG with readable combat and exploration-first world design.
3. Low-end Android is a first-class target. Systems must respect actor, memory, draw-call, VFX, and save-write budgets.
4. All content is original. Reference games inform high-level patterns only.
5. All progression values are tunable data, not hard-coded assumptions.
6. Every reward is claim-safe and persisted locally; repeated signals must never duplicate rewards.
7. A system is not complete until its data schema, runtime owner, UI flow, save behavior, and acceptance tests are defined.

## Existing specification links

| Domain | Existing source of truth |
|---|---|
| Overall game vision and core loop | [game-design-document.md](../game-design-document.md) |
| Offline substitutions and runtime managers | [offline-adaptation.md](../offline-adaptation.md) |
| IDs, records, reward tables, save schema | [data-model.md](../data-model.md) |
| Character progression, mastery, endgame | [progression-mastery-endgame-spec.md](../progression-mastery-endgame-spec.md) |
| Combat and enemy AI | [combat-and-ai-spec.md](../combat-and-ai-spec.md) |
| Arts, dungeon drops, collection | [innate-arts-dungeon-loot-spec.md](../innate-arts-dungeon-loot-spec.md) |
| NPCs, quests, contracts, local events | [npc-quest-contract-event-spec.md](../npc-quest-contract-event-spec.md) |
| Regions, travel, spawn, dungeon lifecycle | [world-exploration-spec.md](../world-exploration-spec.md) |
| Weapons, bosses, inventory, reward transactions | [weapon-boss-loot-spec.md](../weapon-boss-loot-spec.md) |
| Visual direction and character presentation | [anime-adventure-art-direction.md](../anime-adventure-art-direction.md) |

## Adaptation modules

See [systems-adaptation-matrix.md](systems-adaptation-matrix.md) for the complete pattern-to-Aetherion mapping and [implementation-backlog.md](implementation-backlog.md) for build order and completion gates.

## Status vocabulary

- **Specified:** design contract exists; not proof of runtime implementation.
- **Prototype:** a basic runtime path exists but needs validation and polish.
- **Planned:** accepted design, not yet implemented.
- **Deferred:** intentionally excluded from the first offline release.
- **Needs decision:** requires a product/design choice before implementation.

## Important distinction

The research archive contains a mixture of sourced facts, community reports, conflicting values, and earlier exploratory notes. None of those values automatically become Aetherion balance values. The adaptation documents define original rules; numeric tuning must be playtested in Aetherion.

## Runtime implementation contract

The next engineering layer is [Godot Runtime Foundation Contract](../runtime-foundation-contract.md). It defines service ownership, GDScript-facing APIs, transaction rules, save behavior, domain events, and acceptance tests for progression, inventory, equipment, and rewards. It is still a specification; runtime scripts must be implemented and tested separately.
