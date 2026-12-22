# Innate Arts, Dungeon Drops, and Collection — Prototype Contract

## Innate Arts
Innate Arts are original equipable power disciplines built around wind, ember, stone, and prismatic light themes. A player equips one active Art and up to two passive traits. Art skills share the Aether resource but retain distinct cooldowns and roles.

- Galeweave: mobility and spacing.
- Cinderforge: committed damage and break pressure.
- Stoneward: defense and timed counters.
- Lumenveil: precision and repositioning.

Arts are acquired from authored boss drops, exploration shrines, crafting, or quest rewards. There is no online gacha or daily server rotation. Duplicate tokens convert into a fixed material amount. Boss pity counters are local-save counters and advance only on completed eligible clears.

## Boss and dungeon drops
Every dungeon declares first-clear rewards, repeat rewards, and an optional bonus drop table. A run that is abandoned or failed cannot roll a boss completion drop. A completed clear receives one deterministic roll sequence with a persistent claim key. First-clear rewards and repeat-clear drops are separate.

Pity counters must be updated in the same save transaction as the drop claim. Reloading, leaving the dungeon, or resetting the encounter must not create extra rolls.

## Skills and loadouts
Weapon skills, discipline skills, and Innate Art skills are separate categories. Each skill references one owner system. Loadout changes happen only in safe zones. Skill prerequisites and unlock level are validated before assignment.

## Mobile constraints
- Keep active Art effects to a small number of readable particles.
- Avoid continuous expensive transparent effects and multiple real-time lights.
- Boss telegraphs remain readable and are not obscured by player effects.
- Large area attacks require clear telegraphs; control effects on bosses have reduced duration.

## Acceptance checks
1. A player can equip only one active Art and two passive traits.
2. Art skills cannot be cast without enough Aether.
3. Art unlocks persist after save/load.
4. Duplicate tokens convert exactly once.
5. Pity advances only on valid completed boss clears.
6. A failed or abandoned dungeon run grants no boss drop.
7. Each boss drop table references valid items.
8. All Art skills and discipline skills have unique IDs.
9. VFX budgets remain within the mobile profile.
