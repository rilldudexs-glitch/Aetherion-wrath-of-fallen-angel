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
- [Vertical Slice Specification](docs/vertical-slice-spec.md)
- [Sailor Piece Research Archive](docs/sailor-piece-database/README.md)

## Current production status

Pre-production documentation is in place. The first playable milestone is a small vertical slice: one hub, one region, a quest chain, one enemy archetype, one boss, progression rewards, and reliable local saves.

A Godot 4.x starter project now exists at the repository root. It uses the Compatibility renderer as a low-end Android starting point; this is a provisional choice and still needs import, export, and device profiling.
