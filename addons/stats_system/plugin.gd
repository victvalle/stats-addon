@tool
extends EditorPlugin

const COMPONENT_SCRIPT := preload("res://addons/stats_system/core/stats_component.gd")


func _enter_tree() -> void:
	add_custom_type("StatsComponent", "Node", COMPONENT_SCRIPT, null)


func _exit_tree() -> void:
	remove_custom_type("StatsComponent")
