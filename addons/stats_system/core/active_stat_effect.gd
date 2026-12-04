class_name ActiveStatEffect
extends RefCounted

## Runtime state for an effect resource, owned by a StatsComponent.
var definition: StatEffect
var remaining_seconds: float = 0.0
var stacks: int = 1


func is_permanent() -> bool:
	return definition == null or definition.duration <= 0.0
