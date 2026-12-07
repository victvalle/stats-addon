class_name StatsComponent
extends Node

## Attach one component to any actor/node and assign a reusable StatSheet.
## The component owns active effects and per-instance scaling; its Resources
## remain shared data and are never modified at runtime.
signal stat_changed(stat_id: StringName, old_value: float, new_value: float)
signal effect_applied(effect_id: StringName, stacks: int)
signal effect_removed(effect_id: StringName)
signal effect_stack_changed(effect_id: StringName, stacks: int)
## Emitted after each accepted automatic or manual time step, for integrations.
signal advanced(delta: float)

enum UpdateMode {
	AUTOMATIC,
	MANUAL,
}

@export var stat_sheet: StatSheet
@export var update_mode: UpdateMode = UpdateMode.AUTOMATIC:
	set(value):
		update_mode = value
		_update_processing()

var _active_effects: Array[ActiveStatEffect] = []
var _cached_values: Dictionary = {}
var _instance_scaling: Dictionary = {}
var _is_advancing: bool = false


func _ready() -> void:
	_sync_cache()
	_update_processing()


func _process(delta: float) -> void:
	if update_mode == UpdateMode.AUTOMATIC:
		_advance_active_effects(delta)


## Advance timed effects manually. This is accepted only in MANUAL mode.
## Returns false for automatic mode, invalid deltas, or reentrant calls.
func advance(delta: float) -> bool:
	if update_mode != UpdateMode.MANUAL or not is_finite(delta) or delta < 0.0 or _is_advancing:
		return false
	_advance_active_effects(delta)
	return true


func _advance_active_effects(delta: float) -> void:
	if _is_advancing:
		return
	_is_advancing = true
	var expired_ids: Array[StringName] = []
	for active in _active_effects:
		if active.is_permanent():
			continue
		active.remaining_seconds -= delta
		if active.remaining_seconds <= 0.0:
			expired_ids.append(active.definition.id)
	for effect_id in expired_ids:
		remove_effect(effect_id)
	_sync_cache()
	advanced.emit(delta)
	_is_advancing = false


## Return a derived final value. Unknown stats safely evaluate to 0.
func get_stat(stat_id: StringName) -> float:
	var definition := _get_definition(stat_id)
	if definition == null:
		return 0.0

	var value := definition.base_value
	if stat_sheet != null:
		var sheet_rule := stat_sheet.get_scaling(stat_id)
		if sheet_rule != null:
			value = sheet_rule.apply(value)

	if _instance_scaling.has(stat_id):
		var instance_rule: Dictionary = _instance_scaling[stat_id]
		value = value * float(instance_rule["scale"]) + float(instance_rule["offset"])

	var flat_total := 0.0
	var additive_percent_total := 0.0
	var multiplier_product := 1.0
	for active in _active_effects:
		if active.definition == null:
			continue
		for modifier in active.definition.modifiers:
			if modifier == null or modifier.stat_id != stat_id:
				continue
			match modifier.operation:
				StatModifier.Operation.FLAT:
					flat_total += modifier.value * active.stacks
				StatModifier.Operation.ADDITIVE_PERCENT:
					additive_percent_total += modifier.value * active.stacks
				StatModifier.Operation.MULTIPLIER:
					multiplier_product *= pow(modifier.value, active.stacks)

	value = (value + flat_total) * (1.0 + additive_percent_total) * multiplier_product
	return definition.clamp_value(value)


## Apply an effect resource to this instance. Returns false for invalid/ignored effects.
func apply_effect(effect: StatEffect) -> bool:
	if effect == null or effect.id == &"":
		return false

	var existing := _find_active_effect(effect.id)
	if existing != null:
		var previous_stacks := existing.stacks
		match effect.stacking_policy:
			StatEffect.StackingPolicy.IGNORE:
				return false
			StatEffect.StackingPolicy.REFRESH:
				existing.definition = effect
				existing.stacks = 1
				_refresh_duration(existing)
				if previous_stacks != existing.stacks:
					effect_stack_changed.emit(effect.id, existing.stacks)
			StatEffect.StackingPolicy.ADD_STACK:
				existing.definition = effect
				existing.stacks = mini(existing.stacks + 1, maxi(1, effect.max_stacks))
				_refresh_duration(existing)
				if previous_stacks != existing.stacks:
					effect_stack_changed.emit(effect.id, existing.stacks)
		_sync_cache()
		_update_processing()
		return true

	var active := ActiveStatEffect.new()
	active.definition = effect
	active.stacks = 1
	_refresh_duration(active)
	_active_effects.append(active)
	effect_applied.emit(effect.id, active.stacks)
	_sync_cache()
	_update_processing()
	return true


## Remove an effect by its resource ID. Returns whether one was active.
func remove_effect(effect_id: StringName) -> bool:
	var active := _find_active_effect(effect_id)
	if active == null:
		return false
	_active_effects.erase(active)
	effect_removed.emit(effect_id)
	_sync_cache()
	_update_processing()
	return true


func clear_effects() -> void:
	var removed_ids: Array[StringName] = []
	for active in _active_effects:
		removed_ids.append(active.definition.id)
	_active_effects.clear()
	for effect_id in removed_ids:
		effect_removed.emit(effect_id)
	_sync_cache()
	_update_processing()


func get_active_effect_stacks(effect_id: StringName) -> int:
	var active := _find_active_effect(effect_id)
	return active.stacks if active != null else 0


## Apply per-instance scaling without changing the shared StatSheet.
func set_stat_scale(stat_id: StringName, scale: float, offset: float = 0.0) -> void:
	_instance_scaling[stat_id] = {"scale": scale, "offset": offset}
	_sync_cache()


func clear_stat_scale(stat_id: StringName) -> void:
	if _instance_scaling.erase(stat_id):
		_sync_cache()


## Replace the sheet at runtime while retaining local effects/scaling.
func set_stat_sheet(value: StatSheet) -> void:
	stat_sheet = value
	_sync_cache()


func _refresh_duration(active: ActiveStatEffect) -> void:
	active.remaining_seconds = active.definition.duration


func _update_processing() -> void:
	if update_mode != UpdateMode.AUTOMATIC:
		set_process(false)
		return
	for active in _active_effects:
		if not active.is_permanent():
			set_process(true)
			return
	set_process(false)


func _find_active_effect(effect_id: StringName) -> ActiveStatEffect:
	for active in _active_effects:
		if active.definition != null and active.definition.id == effect_id:
			return active
	return null


func _get_definition(stat_id: StringName) -> StatDefinition:
	return stat_sheet.get_definition(stat_id) if stat_sheet != null else null


func _sync_cache() -> void:
	var current_ids: Dictionary = {}
	if stat_sheet != null:
		for definition in stat_sheet.stats:
			if definition != null and definition.id != &"":
				current_ids[definition.id] = true
	for active in _active_effects:
		if active.definition == null:
			continue
		for modifier in active.definition.modifiers:
			if modifier != null and modifier.stat_id != &"":
				current_ids[modifier.stat_id] = true

	for id_variant in current_ids:
		var stat_id: StringName = id_variant
		var new_value := get_stat(stat_id)
		if not _cached_values.has(stat_id) or not is_equal_approx(float(_cached_values[stat_id]), new_value):
			var old_value := float(_cached_values.get(stat_id, 0.0))
			_cached_values[stat_id] = new_value
			stat_changed.emit(stat_id, old_value, new_value)
	for id_variant in _cached_values.keys():
		if not current_ids.has(id_variant):
			var old_value := float(_cached_values[id_variant])
			_cached_values.erase(id_variant)
			stat_changed.emit(id_variant, old_value, 0.0)
