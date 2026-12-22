# Offline Adaptation and Technical Architecture

**Target:** Single-player 3D RPG on low-end Android, with a 3 GB RAM device as an important performance reference.  
**Runtime assumption:** Godot 4.x or another engine that supports Android export; engine choice must be finalized before implementation.

## 1. Online-to-offline design translation

| Online-style feature pattern | Offline replacement | Reason |
|---|---|---|
| Guilds | NPC factions / personal reputation | Keeps social-style progression without real players |
| Player trading | NPC exchange and crafting | Avoids dependence on other players |
| World boss spawn timer | Local boss altar / repeatable encounter | Player controls when to start |
| Server leaderboard | Local records and personal bests | Fully offline |
| Daily login rewards | Exploration milestones and play-session-independent goals | No clock or internet dependency |
| Global event | Local seasonal scenario or permanent challenge | Content remains accessible |
| Party raid | Solo raid with companion support or tuned solo mechanics | Avoids mandatory co-op |
| Server inventory | Local save-backed inventory | User owns the save |
| Live economy | Fixed, balanced NPC prices and deterministic sinks | No server economy needed |

## 2. Runtime architecture

Keep systems modular. Suggested high-level managers:

- **GameState:** current mode, pause state, active region, transition state.
- **SaveManager:** versioned local saves, backup, load validation.
- **WorldManager:** region loading, exits, spawn points, portals, and scene transitions.
- **PlayerController:** movement, camera, input, interaction.
- **CombatManager:** damage events, hit validation, status effects, combat state.
- **EnemyManager:** enemy spawning limits, pooling, despawn, encounter groups.
- **QuestManager:** quest state, prerequisites, objective progress, rewards.
- **ProgressionManager:** EXP, level, attributes, mastery, unlocks.
- **InventoryManager:** items, materials, equipment, capacity.
- **ActivityManager:** dungeon, boss, defense, and trial state.
- **UIManager:** HUD, menus, dialogs, notifications.
- **AudioManager:** music, ambience, sound effects.
- **SettingsManager:** graphics, controls, camera, accessibility.

Avoid one giant script controlling the entire game. Systems should communicate through explicit signals/events and stable IDs.

## 3. Suggested scene structure

- Boot
- MainMenu
- WorldRoot
  - Player
  - CurrentRegion
  - NPCContainer
  - EnemyContainer
  - ActivityInstances
  - WorldUI
- UI
  - HUD
  - PauseMenu
  - Inventory
  - Character
  - QuestLog
  - Map
  - Settings

Each region should be a separate loadable scene or scene bundle. Keep shared assets in reusable resources.

## 4. Low-end Android performance plan

### Rendering
- Prefer low-poly meshes and simple materials.
- Use baked lighting where possible; limit dynamic shadows.
- Keep transparent particles and screen-wide effects sparse.
- Use distance-based visibility and level of detail.
- Avoid expensive post-processing as a default.
- Use texture atlases and compressed textures appropriate for Android.

### World and memory
- Load only the current region plus a small transition buffer.
- Pool common enemies and effects instead of repeatedly creating them.
- Limit active NPCs and enemies; distant actors can use simplified logic.
- Unload region-only textures and scenes when leaving.
- Avoid huge single meshes that prevent efficient visibility culling.
- Provide graphics presets that reduce effects, shadows, and render scale.

### Gameplay budgets (initial targets, to profile)
| Budget | Initial target |
|---|---|
| Active ordinary enemies | 4–8 near player |
| Active complex NPC AI | 3–6 near player |
| High-cost particle emitters | 1–3 during combat |
| Region memory | Load one playable region at a time |
| Save writes | On checkpoint / important state, not every frame |
| Frame pacing | Prefer stable frame pacing over unstable peak FPS |

These are prototype budgets, not guaranteed performance claims. Profile on the actual target phone before raising them.

## 5. Offline save design
Use a versioned save structure. Store:
- Save schema version.
- Player identity and selected appearance.
- Current region and safe spawn point.
- Level, EXP, attributes, mastery, and unlocked skills.
- Inventory, currency, equipment, and crafting materials.
- Quest states and completed milestones.
- Boss/activity unlocks and local records.
- Settings and control layout.

Never save transient physics state as the only way to restore the player. On load, validate the spawn point and fall back to a safe hub if the saved region is missing or invalid.

## 6. Reliability
- Write saves atomically where supported: write temporary file, validate, then replace main save.
- Keep one rotating backup.
- Handle missing or corrupted optional fields with defaults.
- Reject impossible values rather than crashing.
- Keep save migration code when fields change.
- Do not depend on device time for core rewards.
- Test force-close and low-storage scenarios.

## 7. Security and modding assumptions
This is a single-player offline game. The goal is data integrity, not anti-cheat against a hostile server client. Validate save values enough to prevent crashes and softlocks, but do not waste the first milestone on intrusive protection.

## 8. Build order
1. Boot, settings, and save/load.
2. Player movement, camera, and one test area.
3. One enemy and one readable encounter.
4. EXP, attributes, inventory, and one skill.
5. NPC interaction and quest chain.
6. Boss encounter.
7. Region transition and scene streaming.
8. Dungeon activity.
9. Optimization and Android profiling.
10. Content expansion.
