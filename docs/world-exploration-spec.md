# World, Islands & Exploration Specification — Prototype v1

**Status:** Design contract; not an implemented runtime.  
**World:** Wayfarer Reach, an original anime-adventure setting.

## 1. World layout
The initial world graph contains two islands: Greenwake Isle (Verdant Frontier) and Cinderfall Isle (Ashen Highlands). Greenwake is the first playable region and contains Hearthstead, Meadow Path, Old Watchfield, Lookout Ridge, and Stonewake Shrine. Cinderfall is a later unlock containing Cinder Rest, Cinder Bridge, Skyforge Road, and Skyforge.

The world graph, zone graph, landmarks, and scene-streaming policy are defined in `data/world-structure.json`. Scene paths are planned identifiers and must not be treated as existing assets.

## 2. Exploration and map
Landmarks reveal map areas once. Discovery grants its configured one-time reward and persists immediately. The map retains revealed tiles between sessions. Fast-travel anchors become available only after discovery and only when the player is in a safe state. Combat, boss encounters, dungeon instances, falling, and knockdown block travel.

Validate the destination before beginning travel. If a saved anchor becomes invalid, move the player to the nearest valid safe anchor rather than loading into a hazard.

## 3. NPC dialogue
Dialogue data is node-based. Every interaction has one start node, stable node IDs, options, and optional conditions/actions. Quest offers and service routes must reference existing quest and service IDs. Dialogue cannot create rewards directly; reward and quest systems remain authoritative.

Only one dialogue can be open at once. Freeze player movement during dialogue and close it on scene transition.

## 4. Dungeon lifecycle
Each activity instance defines an entry, room graph, optional checkpoint, boss room, and exit. On entry, save a safe overworld return anchor. On normal clear, failure, or forced recovery, return to the declared safe exit anchor. Never infer an exit from the player's last position.

Checkpoint state is temporary to the current instance. First-clear flags and claimed rewards are persistent and idempotent. Abandoning an encounter grants no completion reward. Invalid or missing room references force a safe exit.

## 5. Spawn director
Field spawns are controlled by zone groups with explicit anchors, alive caps, respawn timers, aggro radius, and leash radius. Never spawn inside the player collision capsule or in safe hubs. Enemies that leave their leash return home after combat ends. Pause respawns when the player is far away.

Bosses are spawned only by their activity/room trigger. The director must prevent duplicate bosses and duplicate spawn events after reload. Low-memory devices reduce concurrent enemy counts before reducing combat readability.

## 6. Offline persistence
Persist discovered landmarks, map reveal state, discovered fast-travel anchors, dialogue flags, dungeon unlocks, and dungeon first-clear state. Do not persist transient enemy positions or active projectiles. Save transitions atomically and validate IDs on load.

## 7. Mobile performance targets
- Stream only the current zone and immediately adjacent zones.
- Keep field enemy concurrency within the global cap.
- Pool common enemy actors and projectiles.
- Use simple collision and low-cost navigation for field enemies.
- Avoid loading an entire island's decorative props at once.
- Keep discovery and travel UI lightweight and readable on small screens.

## 8. Acceptance tests
- Discovering one landmark twice grants its reward only once.
- Revealed map tiles remain revealed after reload.
- Fast travel is rejected during combat and inside a dungeon.
- An undiscovered or invalid anchor cannot be selected.
- Every dialogue option resolves to a valid node or valid action.
- A quest offer references a real quest ID.
- Every dungeon graph reaches its declared exit.
- Dungeon failure and normal exit both return to a safe anchor.
- A boss trigger cannot create two copies in one attempt.
- Enemies do not spawn inside safe hubs or player collision.
- Invalid saved positions recover to a safe anchor without a softlock.
