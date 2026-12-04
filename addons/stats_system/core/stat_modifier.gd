class_name StatModifier
extends Resource

## A modifier contribution. Modifiers with the same stat ID are combined in
## this order: flat additions, additive percentages, then multipliers.
## MULTIPLIER uses a direct factor (1.25 = x1.25) per stack.
enum Operation {
	FLAT,
	ADDITIVE_PERCENT,
	MULTIPLIER,
}

@export var stat_id: StringName = &""
@export var operation: Operation = Operation.FLAT
@export var value: float = 0.0
