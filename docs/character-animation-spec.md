# Character, Rig & Animation Framework — Prototype v1

**Status:** Design contract plus procedural graybox locomotion/combo pass; authored character models and animation files are still not included.

## Character identity
`data/characters.json` defines the player preset, original NPC visual profiles, modular outfit definitions, and attachment points. Gameplay identity is separate from cosmetic appearance. Hair, outfit colors, accessories, and equipment visuals must not change stats, collision, or hitbox size.

## Rig and animation
`data/animation-rigs.json` defines shared humanoid rig profiles, animation sets, clip names, blend layers, and animation events. Standard NPCs reuse a common rig family; heavier silhouettes may use a compatible profile. Weapon attachment points are explicit so the equipped weapon follows the correct hand or back socket.

## Runtime flow
1. Load character profile and resolve its rig, outfit, and animation set.
2. Instantiate the rig and bind available clips.
3. Attach outfit pieces and equipped visuals to named sockets.
4. Blend locomotion from movement state; layer upper-body combat only when compatible.
5. Start attack animation from the combat action request, but use combat action windows—not animation events alone—as the authority for hit detection.
6. On missing clips, use a safe idle/locomotion fallback and log the missing asset.

## Animation requirements
Player first-slice clips: idle, walk, run, jump, fall, land, dodge, three light attacks, heavy attack, air attack, guard, guard hit, guard counter, skill cast, hit reactions, knockdown, get-up, and victory. NPCs need idle, walk, turn, talk, and one role gesture. Enemy and boss animation sets will be authored in a later content pass.

## Mobile constraints
- Prefer shared skeletons and animation retargeting.
- Avoid runtime bone creation and excessive simultaneous skinned meshes.
- Use distance-based animation update rates for distant NPCs.
- Keep cloth secondary motion optional and disable it on the lowest preset.
- Do not use expensive ragdoll simulation in the first slice.
- Profile draw calls, skinning cost, and memory on target hardware before finalizing character complexity.

## Acceptance checks
- Every character profile resolves to an existing rig, outfit, and animation set.
- Every animation set resolves to an existing rig.
- Every NPC profile points to an existing NPC ID.
- Player weapon attachment sockets exist on the selected rig.
- Missing animation clips fall back safely without stopping gameplay.
- Cosmetic changes do not modify combat stats, collision, or hitboxes.
- Low graphics settings can disable secondary cloth motion and reduce distant NPC animation updates.


## Current graybox animation implementation
The player placeholder now uses pivoted leg nodes and a weapon-arm pivot. Runtime procedural motion drives alternating leg strides, arm counter-swing, run bob, airborne pose, a slight movement lean, dodge compression, and distinct timing/rotation profiles for the three-hit light combo and heavy strike. These motions are temporary procedural placeholders and do not satisfy the final authored clip list above. The next character milestone remains replacing the primitive silhouette with an original low-cost humanoid model on a shared rig, then binding authored idle/locomotion/combat clips while keeping gameplay hit windows independent from animation playback.
