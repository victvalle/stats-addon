class_name StatDefinition
extends Resource

## Definition of one stat in a reusable StatSheet.
@export var id: StringName = &""
@export var display_name: String = ""
@export var base_value: float = 0.0
@export var minimum: float = -999999999.0
@export var maximum: float = 999999999.0


func clamp_value(value: float) -> float:
	return clampf(value, minimum, maximum)
