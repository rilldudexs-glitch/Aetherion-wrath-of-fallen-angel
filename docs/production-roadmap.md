# Production Roadmap

This roadmap is for the original offline 3D RPG, not for recreating Sailor Piece content.

## Phase 0 — Pre-production
- [x] Create a separate Sailor Piece research archive.
- [x] Record evidence labels and known uncertainty.
- [x] Draft the original game design document.
- [x] Define offline adaptation and technical architecture.
- [x] Define stable data records and balancing rules.
- [ ] Choose and lock the project title.
- [ ] Lock engine version and Android renderer after a device test.

## Phase 1 — Vertical slice
**Goal:** one small but complete playable loop.
- [ ] Main menu and settings.
- [ ] Local save slots.
- [x] Third-person movement and camera prototype.
- [x] One small region with a safe hub graybox.
- [x] One NPC interaction and quest chain prototype.
- [x] One enemy archetype and one boss prototype.
- [x] EXP, attributes, inventory, one discipline, and active skills.
- [x] One reward chest / activity reward flow.
- [ ] Android profiling on a low-end device.

## Phase 2 — Core RPG foundation
- [x] Enemy AI and combat archetype data (actor integration remains).
- [x] Mastery progression.
- [x] Skill and weapon progression foundations.
- [x] Crafting and materials.
- [ ] Region transition and world map.
- [x] Side-quest and exploration data foundations.
- [ ] Reliable save migration.

## Phase 3 — Activities and content
- [x] Quiet Shrine dungeon graybox.
- [ ] Repeatable boss challenge UI and all boss actor integrations.
- [ ] Full defense activity and endless trial runtime.
- [ ] Endless trial.
- [ ] More regions and quest hubs.
- [ ] More equipment and build options.

## Phase 4 — Polish and release
- [x] Low-end Android performance preset data and prototype effect caps; device profiling remains.
- [ ] UI scale and mobile control customization.
- [ ] Audio, accessibility, and save recovery.
- [ ] Full progression balance pass.
- [ ] Offline test with airplane mode.
- [ ] Clean Android export and release checklist.

## Non-goals for the first playable build
- Online multiplayer.
- Guilds, player trading, or global leaderboards.
- Huge open world with dozens of unfinished regions.
- Large roster of build modifiers before combat is fun.
- Monetization systems.
- Live events that require internet or device-clock tricks.

## Exit criteria for the vertical slice
The slice is ready to expand only when:
1. A new player can start, understand the controls, complete a quest, defeat the boss, receive rewards, save, quit, and load successfully.
2. The game remains playable offline.
3. No progression softlock exists in the slice.
4. Performance is measured on the actual target device.
5. The full loop is enjoyable before adding large amounts of content.
