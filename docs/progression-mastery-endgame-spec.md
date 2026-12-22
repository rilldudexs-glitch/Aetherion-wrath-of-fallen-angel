# Progression, Mastery, Awakening, and Endgame — Prototype Contract

**Status:** Design/data contract only. No gameplay runtime is implemented yet.

## Player progression
- Level progression awards three attribute points and one skill point per level.
- Attributes remain Vitality, Power, Technique, and Endurance.
- EXP overflow is retained; level-up restoration and rewards are atomic.
- The current level cap is a prototype tuning limit, not a final cap.
- Attribute respec is performed through the trainer with a confirmation and visible cost.

## Mastery
- Weapon-family mastery and discipline mastery are independent tracks.
- Valid combat contribution awards mastery XP; duplicate defeat events must be idempotent.
- Repeatedly farming one target receives reduced XP after the anti-grind threshold.
- Mastery bonuses are passive and bounded. They must not bypass animation recovery, stamina, or boss telegraphs.

## Weapon awakening
- Awakening is a deterministic multi-stage investment, not a random reroll.
- Each weapon has an original path identity and one passive specialization.
- Show the complete material and currency cost before confirmation.
- Never destroy or downgrade a weapon on failure; transactions validate all costs before deduction.

## Equipment progression
- Upgrade rank is bounded by rarity.
- Enchantments improve one named stat and have a small rank cap.
- Rare and above equipment may contain sockets; replacing a gem returns the old gem.
- Set bonuses require exact set IDs and equipped-piece counts.
- All upgrade, enchant, socket, and craft operations are atomic and save-safe.

## Endgame loop
- Echo Tower: checkpointed boss gauntlet.
- Resonance Rift: timed material trial.
- Mastery Challenge: family-locked mastery tests.
- No online service, daily reset, or server rotation is required. Records live in the local save.

## Acceptance checks
1. EXP and mastery XP cannot be granted twice for one event ID.
2. Attribute and skill points persist across save/load.
3. Mastery bonuses apply only to the matching family or discipline.
4. Awakening refuses a purchase if any material is missing and spends nothing.
5. Equipment upgrades never exceed rarity caps.
6. Gem replacement returns the old gem exactly once.
7. Endgame checkpoint resume returns to a safe state.
8. All referenced IDs resolve before content is enabled.
9. Offline records persist without network access.
10. Prototype values require actual device playtesting before balance claims.
