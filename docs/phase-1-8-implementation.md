# Implementation Batch — Combat, Encounters, Exploration, and Mobile Polish

**Scope:** production batch covering roadmap items 1–8 for the current vertical slice. This is an implementation record, not a claim that all future regions or enemy actors are playable.

## Implemented in source

1. **Combat feedback:** damage numbers, critical callouts, short-lived impact pulses capped at eight, and small camera shake on confirmed hits and received damage.
2. **Enemy and boss AI:** Field Stalker heavy bite, quick claw, delayed feint, near-range strafing, and stagger/recovery. Shrine Guardian has three runtime phases and three telegraphed patterns with transition lockout.
3. **Skill synergy:** successful skills prime a light finisher; successful parry/perfect dodge primes one heavy counter. Both are one-shot bonuses.
4. **Weapon movesets:** blade, greatblade, and polearm retain distinct chain lengths, reach, timing, and damage. Charged heavy, aerial strike, dodge counter, and swap animation paths remain available. Animation remains procedural graybox posing.
5. **Enemy variety:** delayed-feint attack data and an elite Field Stalker variant; Quiet Shrine final wave uses elite health/scale tuning. Ridge Scout and Ash Guard remain catalog-defined, not separate playable actors in this scene.
6. **Dungeon and boss:** Quiet Shrine three-wave loop, elite final wave, and three-phase Shrine Guardian. Existing reward paths are retained.
7. **Exploration and events:** offline event runtime with quest gate, wave tracking, duration expiry, cooldown persistence, and idempotent completion reward. FIELD EVENT starts Greenwake patrol; Field Stalker defeats advance waves. Existing landmark discovery and exploration loot remain.
8. **Low-end Android:** low/balanced preset data, disabled prototype directional shadows, capped transient damage labels/impact effects, Compatibility renderer, and no heavy post-processing.

## Validation status

- JSON catalogs are standard JSON and should be verified by the Android workflow.
- Source-level checks do not replace Godot parsing or device runtime.
- APK export must pass GitHub Actions before this batch is considered build-verified.
- Redmi 7 profiling is still required for frame time, memory, thermal behavior, and touch responsiveness.

## Known boundaries

This batch upgrades the existing single-scene vertical slice. It does not create every region, every enemy actor, production animation assets, a complete world map, or a release-ready settings/save-slot UI. Those require separate scene/content integration and on-device testing.
