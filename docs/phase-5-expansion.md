# Phase 5 — Post-Release and Expansion

## Purpose

Phase 5 expands Aetherion after the offline core campaign is stable. New content must be optional, self-contained, compatible with existing saves, and playable without a server, account, or network connection.

## Existing foundation

`data/endgame.json` already describes four offline endgame tracks:

- **Echo Tower:** a 20-floor ascending challenge with checkpoints every five floors and a local highest-floor record.
- **Resonance Rift:** a five-round timed material trial with a local best-time record.
- **Mastery Challenge:** weapon-family trials with local medal records.
- **Lunar Remnant:** an optional hidden-boss challenge with local completion-time records.

The catalog also defines collection categories, a completion title, bounded difficulty scaling, and an offline policy. The save contract already reserves local endgame record fields. These are design/data foundations, not yet complete playable modes.

## Delivery order

1. **Endgame runtime and persistence**
   - Validate catalog entries and unlock requirements.
   - Store best floors, times, medals, and clear flags locally.
   - Use stable record keys and idempotent reward claims.
   - Resume only from explicitly defined checkpoints; never restore an unsafe actor state.
2. **Challenge integration**
   - Connect the four catalog modes to playable encounters and clear/fail states.
   - Keep difficulty scaling bounded and legible.
   - Ensure failure never deletes persistent campaign progress.
3. **Collections and rewards**
   - Track discoveries, boss clears, equipment sets, and titles.
   - Grant completion rewards once, with a persistent claim key.
4. **Content expansion**
   - Add new original regions, quest arcs, bosses, traversal links, and equipment.
   - Each content pack must include unlock rules, rewards, save keys, and regression coverage.
5. **Maintenance**
   - Test old-save migration and offline operation on every expansion.
   - Profile low-end Android after adding content.
   - Keep release notes and a rollback-safe save version.

## Acceptance criteria

- All endgame records survive app restart and offline use.
- Repeated reward callbacks cannot duplicate one-time rewards.
- A player can leave/re-enter only at documented safe checkpoints.
- Difficulty growth respects the caps in the catalog.
- Existing campaign saves load without losing progression.
- Every new region and activity has a complete start, completion, failure, and exit path.
- Performance and touch behavior are measured on target hardware.

## Explicitly out of scope

No online leaderboard, daily login reward, server rotation, multiplayer requirement, or device-clock exploit is introduced by Phase 5.
