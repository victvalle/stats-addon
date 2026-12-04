class_name StatScaling
extends Resource

## Optional curve-style scaling independent from character levels.
## Example: x=1.0 leaves a stat unchanged; x=1.25 scales it by 25%.
@export var stat_id: StringName = &""
@export var scale: float = 1.0
@export var offset: float = 0.0
@export var minimum: float = -999999999.0
@export var maximum: float = 999999999.0


func apply(value: float) -> float:
	return clampf(value * scale + offset, minimum, maximum)
