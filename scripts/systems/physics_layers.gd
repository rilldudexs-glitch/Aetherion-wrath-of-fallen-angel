extends RefCounted
class_name PhysicsLayers

## Bit values for the 3D physics layers named in project.godot ([layer_names]).
## Use these instead of magic numbers when setting collision_layer / collision_mask.
const WORLD: int = 1
const PLAYER: int = 2
const ENEMY: int = 4
const INTERACTABLE: int = 8
