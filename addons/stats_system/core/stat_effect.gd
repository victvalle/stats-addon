class_name StatEffect
extends Resource

## Reusable buff/debuff data. Effects contribute modifiers only; they do not
## mutate a shared StatSheet or target node.
enum Polarity {
	BUFF,
	DEBUFF,
	NEUTRAL,
}

enum StackingPolicy {
	REFRESH,
	ADD_STACK,
	IGNORE,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var polarity: Polarity = Polarity.NEUTRAL
## Duration in seconds. Values <= 0 are permanent until removed.
@export_range(0.0, 86400.0, 0.1, "or_greater") var duration: float = 0.0
@export_range(1, 999, 1, "or_greater") var max_stacks: int = 1
@export var stacking_policy: StackingPolicy = StackingPolicy.REFRESH
@export var modifiers: Array[StatModifier] = []
