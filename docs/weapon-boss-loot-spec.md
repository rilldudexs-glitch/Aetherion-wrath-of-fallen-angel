# Weapon, Boss, Loot & Inventory Systems — Prototype v1

**Status:** Design contract and starter data, not implemented gameplay code.

## Weapon framework
`data/weapons.json` defines weapon families, weapons, movesets, action timings, and weapon skills. Equipment records remain in `data/equipment.json`; each non-null `equipment_id` must resolve. Runtime action flow: validate state and resource costs → play authored animation → detect hits only during active frames → apply shared damage pipeline → enter recovery. No infinite combo loops; swaps occur only in safe states.

## Boss framework
`data/boss-framework.json` extends `data/bosses.json`. Every boss phase and attack reference must resolve. Boss flow: enter arena → intro → select attack → telegraph → active pattern → recovery → evaluate phase/enrage → next decision. Phase transitions cancel attack selection and grant a readable transition window. The director avoids consecutive duplicate attacks and stops tracking after an attack is committed.

## Loot and inventory
`data/loot-inventory.json` defines pickup, stacking, capacity, sorting, drop rolls, and claim safety. Reward transaction: create unique claim key → check existing key → persist pending transaction → grant EXP/currency/items atomically → mark complete. On load, reconcile incomplete transactions without duplicate grants. Overflow goes to pending claims; it is never silently deleted. First-clear flags are persisted before repeat reward selection.

## Anime visual direction
See `docs/anime-adventure-art-direction.md` for the original anime-inspired 3D visual identity, character language, world direction, mobile tiers, UI, and first visual slice.

## Validation and acceptance
- Weapon equipment, moveset, action, and skill references resolve.
- Boss IDs and phase IDs match `data/bosses.json`; attack and reward references resolve.
- Reward item IDs exist in the item catalog.
- Save data persists inventory instances, currency, first-clear flags, claim keys, and pending transactions.
- Insufficient resources prevent action start; combo resets after timeout; boss phases never overlap active attacks; reward reload cannot duplicate claims; inventory overflow preserves all items; first-clear rewards occur once; low settings preserve telegraph visibility.
