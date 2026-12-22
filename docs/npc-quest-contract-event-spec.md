# NPC, Quest, Contract & World Event Specification — Prototype v1

**Status:** Data and runtime contract; not yet implemented in Godot.

## NPC interaction model
Mira is the first-region guide and quest giver. Tovin operates the basic supply service. Edda provides attribute and starter-skill training. Rook is the Cinderfall guide and gives the second-region quest chain. Dialogue graphs are data-driven and must validate every node, NPC, quest, service, and board reference before display.

Dialogue actions are limited to known runtime commands: close, offer an existing quest, open an existing service, open an existing contract board, or show a known region map. Actions must never directly grant items or currency.

## Main quest chain
1. Frontier introduction: discover Old Watchfield.
2. Clear Watchfield: defeat Field Stalkers.
3. Shrine signal: reach Stonewake Shrine.
4. Guardian trial: clear the first boss activity and unlock Cinderfall.
5. Cinder Bridge: discover the bridge landmark.
6. Skyforge Path: defeat Ash Guards on the forge road.
7. Skyforge Echo: clear the Sentinel trial.

The Skyforge activity requires the Skyforge Path quest, preventing a progression bypass. Level gates are additional checks, not replacements for quest prerequisites.

## Vendor, training, and crafting
Vendor stock uses explicit buy and sell prices. Show the full cost before confirmation. Check inventory capacity, currency, stock, and item validity before changing state. A purchase is one atomic transaction; failed transactions spend nothing. The first offline slice uses fixed stock with no real-time or daily refresh dependency.

Trainer actions show prerequisites and cost before confirmation. Respec operations must preview the resulting allocation and require explicit confirmation. Crafting consumes inputs and currency only after all checks pass and the output can be stored or safely sent to pending claims.

## Contract boards
Hearthstead offers a Watchfield clearance and Ridge Beacon defense contract. Cinder Rest offers an Ash Guard patrol contract. One board contract may be active at a time in the first slice. Contract progress persists; abandoning does not pay rewards. A completed contract has a unique claim ID and cannot be claimed twice.

## Offline world events
Greenwake Field Patrol and Cinderfall Surge are local encounters. They use saved cooldown state, not server time, daily reset schedules, or online events. Only one world event can run at a time. Events are optional and never block the main quest chain. Reward claims are idempotent.

## Save and recovery
Persist active contract ID and progress, claimed contract IDs, world-event state, and cooldowns. If a save contains an unknown contract or event ID, discard only that invalid activity state and preserve the rest of the save. A reload during an event must restore a safe state: resume from a defined checkpoint or cancel without duplicate rewards.

## Acceptance tests
- Every NPC interaction resolves to a dialogue or service interaction.
- Every dialogue node's next-node target exists.
- Every quest and service action references an existing ID.
- Every board action references an existing board.
- Every quest giver exists and the prerequisite graph is acyclic.
- Every quest target matches a real landmark, enemy, or activity.
- Skyforge Echo cannot begin before Skyforge Path is claimed and level requirements pass.
- Vendor purchase failure spends no currency and removes no items.
- Crafting cannot consume ingredients if output cannot be delivered.
- Contract progress survives save/load and rewards cannot be claimed twice.
- World-event cooldown survives save/load and does not depend on network time.
- Event failure cannot grant the full-clear reward.
