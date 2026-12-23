# Combat & Enemy AI Specification — Prototype v1

**Status:** Partially implemented in the current vertical slice. See `docs/phase-1-8-implementation.md` for implemented scope and remaining boundaries.

## 1. Combat goals

- Readable third-person action combat with responsive inputs.
- Clear attack windups, active windows, and recovery windows.
- Dodge, guard, counter, light/heavy attacks, and skill actions.
- Enemy roles should be recognizable without requiring complex simulation.
- Bosses use authored phases and telegraphed attacks.
- Keep simulation affordable for low-end Android hardware.

## 2. Combat pipeline

Every hit follows one deterministic pipeline:

1. Validate attacker, target, and current combat states.
2. Resolve hit geometry and line-of-sight rules where applicable.
3. Check dodge invulnerability and other immunity windows.
4. Resolve guard or counter timing.
5. Calculate weapon and attribute contribution.
6. Apply skill multiplier and outgoing modifiers.
7. Apply target defense and incoming modifiers.
8. Clamp final damage and update health.
9. Emit one combat event for UI, quests, drops, and save-facing systems.

Damage must be applied by the combat authority only. Animation callbacks may request an attack window, but must not independently subtract health. Each attack instance needs a unique event key to prevent duplicate hits from animation loops or overlapping collision callbacks.

## 3. Player action states

Suggested state flow:

`idle/move → startup → active → recovery → idle/move`

Dodge, hit reaction, guard, skill cast, and defeat can temporarily replace the normal action state. A state transition must clean up old hitboxes, timers, movement locks, and animation flags.

### Input buffer

Buffer a small number of player actions during recovery. Consume the buffered action only when the current state allows it. Clear invalid or stale inputs after the configured timeout.

### Guard and counter

Guard reduces incoming damage while stamina remains available. A counter is only available after a valid timed guard event. Do not grant counter damage merely because the player held guard.

## 4. Damage and defense

The JSON contains the prototype formulas and coefficients. Treat them as tunable starting values. Keep damage calculation in one function and expose its inputs in debug logs during development.

Required safeguards:
- Minimum and maximum clamps.
- No negative health, stamina, or energy.
- No duplicate damage from one attack instance.
- Boss control effects are shortened or rejected according to boss rules.
- A phase transition clears stale hitboxes and temporary control effects.

## 5. Enemy AI state machine

`idle → patrol → investigate → chase → windup → active → recovery`

Additional transitions handle stagger, return-home, and defeat. AI decisions run at a lower frequency than physics movement. Navigation and attack execution remain separate so decision logic does not run every rendered frame.

### Perception

Use radius, vertical difference, and line-of-sight checks. Once the player is detected, keep a last-known position and use a forget timer. Enemies return home after exceeding their leash or failing navigation recovery.

### Roles

- Field Stalker: close-range skirmisher with low aggression.
- Ridge Scout: ranged pressure and a close-range fallback.
- Ash Guard: slower heavy enemy with clearly telegraphed attacks.

Do not make every enemy permanently aggressive. The authored archetype data controls notice radius, preferred range, and aggression.

## 6. Boss director

Bosses are phase-driven. A phase can choose attacks from an authored list, but must respect global cooldown, repeat penalties, range checks, and telegraph duration. Major attacks must never create a damaging hitbox before the telegraph finishes.

Boss phase transitions:
- Stop current attack selection.
- Clear active hitboxes.
- Apply brief transition protection.
- Update phase and presentation.
- Resume decisions after the transition lock.

## 7. Performance constraints

- Pool hit effects and projectile instances.
- Keep AI decision frequency low.
- Limit simultaneous hitboxes and projectiles.
- Avoid per-frame scene-tree searches; cache references.
- Use simple collision shapes and short-lived overlap queries.
- Profile on the target Android device before increasing actor counts.

## 8. Integration events

Combat emits stable events such as:
- `combat.attack_started`
- `combat.hit_confirmed`
- `combat.damage_applied`
- `combat.guard_success`
- `combat.counter_success`
- `combat.enemy_defeated`
- `combat.boss_phase_changed`

Quest and reward systems consume defeat/completion events but never modify combat health directly. Every event should include a unique event ID and source entity ID.

## 9. Current prototype additions

- Skill-to-finisher and defensive-counter-to-heavy one-shot synergies.
- Damage numbers, capped impact pulses, and low-amplitude camera shake.
- Field Stalker heavy bite, quick claw, and delayed feint patterns.
- Shrine Guardian three-phase runtime with slam, sweep, and rush patterns.
- Quiet Shrine three-wave loop with an elite final wave.
- Offline Greenwake Field Patrol event progression with cooldown and idempotent reward.
- Compatibility renderer, disabled prototype directional shadows, and transient effect caps.

The prototype still uses proximity-based hit resolution and procedural graybox posing. Ridge Scout and Ash Guard are catalog-defined but do not yet have independent playable actor controllers in this scene.

## 10. Acceptance tests

- A single attack instance can damage a target at most once per hit window.
- Dodge invulnerability blocks damage only during the configured window.
- Guard drains stamina and cannot reduce damage after stamina is exhausted.
- Counter requires a successful guard timing event.
- Enemy loses target after the forget timer and returns home after leash timeout.
- Enemy with no navigation path cannot remain stuck indefinitely.
- Boss attack hitboxes activate only after their telegraphs.
- Scene changes clear all temporary combat state.
- Defeat event fires once, even if multiple hit callbacks arrive.
- Combat remains stable with the configured active actor and hitbox budget.
