extends Node

@onready var stats: StatsComponent = $StatsComponent


func _ready() -> void:
	stats.stat_changed.connect(_on_stat_changed)
	print("Base move speed: %.1f" % stats.get_stat(&"move_speed"))
	stats.set_stat_scale(&"health", 1.25, 0.0)
	stats.apply_effect(load("res://addons/stats_system/examples/haste_buff.tres"))
	stats.apply_effect(load("res://addons/stats_system/examples/crippling_debuff.tres"))
	print("Scaled health: %.1f" % stats.get_stat(&"health"))
	print("Move speed with both effects: %.1f" % stats.get_stat(&"move_speed"))


func _on_stat_changed(stat_id: StringName, old_value: float, new_value: float) -> void:
	print("%s: %.1f -> %.1f" % [stat_id, old_value, new_value])
