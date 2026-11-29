# Draeven character asset

The runtime skinned model is committed at:

`res://assets/characters/draeven/draeven_Apose.glb`

`scripts/player/draeven_visual.gd` loads this GLB automatically. If it is unavailable or cannot be imported, the procedural visual remains as a fallback.

## Verified source structure

- 1 glTF mesh with 12 material primitives
- 1 skin with 58 joints
- 4,532 weighted vertices
- 12 named animation clips:
  - Locomotion: `idle-loop`, `walk-loop`, `run-loop`
  - Combat: `attack_light`, `attack_heavy`, `combo`, `finisher`
  - Actions and reactions: `dodge`, `hit_reaction`, `weapon_switch`, `death`, `victory`

The dedicated `Sword` joint is a child of `RightHand`. The weapon socket now prefers `Sword` and falls back to supported hand-bone names. This keeps Soul Arms attached to the weapon pivot rather than guessing the hand orientation.

## Runtime animation wiring

- Movement selects idle/walk; sprint selects the imported `run` clip.
- Godot 4.3 renames source `idle-loop`, `walk-loop`, and `run-loop` to `idle`, `walk`, and `run`; the runtime loader resolves both naming schemes.
- Light/heavy attacks select their corresponding clips; the third light-combo step selects `finisher`.
- Player damage and defeat signals trigger `hit_reaction` and `death`.
- Weapon switching plays `weapon_switch`.
- The procedural fallback remains available if the GLB cannot load.

On touch devices, hold the virtual stick at its outer edge to sprint.

## Vergil reference

The supplied `vergil_V_1_0_0.blend` is loaded into a separate hidden reference collection during the Blender audit. Its 266 objects include a 512-bone reference armature and separate hair, coat, clothing, and weapon meshes. It is currently used for inspection/reference only; those meshes have not been transferred onto Draeven's 58-bone rig.

## Validation status

The Blender pipeline imports the model, verifies the skin binding, samples all 12 actions at multiple frames, checks vertex deformation, and exports a clean GLB. The latest successful deformation audit sampled all 12 clips with non-zero vertex displacement. The isolated Godot 4.3 runtime smoke test also passed: `DraevenVisual` loaded the skinned GLB, found all 58 bones and 12 imported clips, attached the weapon socket to `Sword`, and routed walk, run, finisher, dodge, weapon switch, hit reaction, victory, and death animations.

Full project scene/runtime validation is tracked separately. The hand-held weapon alignment still needs visual confirmation in the actual game camera before calling the model production-ready.
