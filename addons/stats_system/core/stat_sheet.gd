class_name StatSheet
extends Resource

## Base stats composed into a node through StatsComponent.
@export var stats: Array[StatDefinition] = []
@export var scaling: Array[StatScaling] = []


func get_definition(stat_id: StringName) -> StatDefinition:
	for definition in stats:
		if definition != null and definition.id == stat_id:
			return definition
	return null


func get_scaling(stat_id: StringName) -> StatScaling:
	for rule in scaling:
		if rule != null and rule.stat_id == stat_id:
			return rule
	return null
