# Production Roadmap

This roadmap covers the original offline 3D action RPG. Research references are used only for broad design patterns; all shipped names, characters, regions, quests, art, and content remain original.

## Phase 0 — Pre-production
- [x] Create a separate research archive and record evidence/uncertainty.
- [x] Draft the original game design document and offline-first architecture.
- [x] Define stable data records and balancing rules.
- [x] Set the working project title to Aetherion: Wrath of Fallen Angel.
- [x] Set the baseline engine to Godot 4.4.1 and Compatibility renderer for low-end Android; final device confirmation remains required.
- [ ] Finalize scope, engine patch, and renderer after Redmi 7 device testing.

## Phase 1 — Vertical Slice
**Goal:** one small but complete playable loop.
- [ ] Main menu, settings, and clear new-game flow.
- [ ] Reliable local save slots, backup, and recovery.
- [x] Third-person movement and camera prototype.
- [x] Starter hub/region graybox and discovery events.
- [x] NPC quest chain prototype.
- [x] Enemy and boss prototypes with combat feedback.
- [x] EXP, attributes, inventory, mastery, equipment, and active-skill foundations.
- [x] Reward and activity loop foundations.
- [ ] Complete the end-to-end start → quest → boss → reward → save → reload acceptance test.
- [ ] Profile on the target low-end Android device.

## Phase 2 — Core RPG Foundation
- [x] Data-driven progression, mastery, equipment, crafting, materials, and skill foundations.
- [x] Enemy archetype and boss phase data; full actor integration remains.
- [x] Quest, exploration, faction, story, travel, and world-unlock data foundations.
- [ ] Integrate region transitions, map navigation, and fast-travel anchors into playable scenes.
- [ ] Finish save migration, transaction safety, and recovery UI.
- [ ] Validate all progression gates and prevent softlocks.

## Phase 3 — Activities and Content
- [x] Quiet Shrine dungeon graybox and first boss encounter loop.
- [x] Activity, defense, endless-trial, and boss-challenge design data.
- [ ] Integrate repeatable boss challenge UI and remaining boss actors.
- [ ] Implement complete defense and endless-trial runtimes.
- [ ] Build additional playable regions, quest hubs, and traversal routes.
- [ ] Add and validate equipment/build variety through playable rewards.

## Phase 4 — Polish and Release
- [x] Low-end performance preset data, Compatibility renderer baseline, shadow reduction, and transient-effect caps.
- [ ] Add scalable UI and configurable mobile controls.
- [ ] Add audio, accessibility options, and save recovery UX.
- [ ] Complete progression/economy balance and exploit checks.
- [ ] Run offline/airplane-mode and save-corruption tests.
- [ ] Complete Android export, install, smoke test, and release checklist.
- [ ] Measure frame pacing, memory, thermals, and touch responsiveness on target hardware.

## Phase 5 — Post-Release and Expansion
**Goal:** expand the finished offline game without destabilizing the core campaign.
- [x] Define offline endgame modes, collection categories, local records, and bounded difficulty scaling in `data/endgame.json`.
- [x] Add a local endgame record runtime for highest floors, best clear times, medals, and clear flags with backup-aware persistence.
- [ ] Implement Echo Tower checkpoint/resume and local highest-floor records.
- [ ] Implement Resonance Rift timed trial and local best-time records.
- [ ] Implement mastery-family challenges and medal records.
- [ ] Integrate hidden-boss remnant challenges and collection completion rewards.
- [ ] Add new original regions, quest arcs, bosses, and equipment in tested content packs.
- [ ] Add optional challenge modifiers with clear rewards and bounded scaling.
- [ ] Regression-test old saves, offline behavior, and performance after each content expansion.
- [ ] Publish version notes and maintain a rollback-safe local save format.

## First playable release non-goals
- Online multiplayer, guilds, player trading, and global leaderboards.
- Server-timed live events, daily-login pressure, or online-only progression.
- An enormous unfinished open world or a large modifier roster before the core loop is fun.
- Monetization systems before the offline game is stable and complete.

## Exit criteria
A phase is not complete merely because design data exists. Runtime integration, automated/static validation, and relevant in-game tests must pass. The vertical slice is ready to expand only when a new player can start, understand controls, complete a quest, defeat a boss, receive rewards, save, quit, and reload without a progression softlock; the loop must remain offline and performance must be measured on target hardware.
