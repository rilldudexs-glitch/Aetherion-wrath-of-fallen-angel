extends Resource
class_name ElementData

## Data for one elemental skill. Instances live in res://resources/elements/.
@export var element_id: String = ""
@export var radius: float = 3.0
@export var damage: float = 30.0
@export var color: Color = Color.WHITE
## Health restored to the caster when the skill is used.
@export var heal_amount: float = 0.0
## Maximum targets hit by the skill; 0 means unlimited.
@export var max_targets: int = 0
## Slow applied to enemies hit (1.0 = no slow).
@export var slow_multiplier: float = 1.0
@export var slow_duration: float = 0.0
