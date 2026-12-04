extends SceneTree

const SHEET_PATH := "res://addons/stats_system/examples/combat_stats.tres"
const BUFF_PATH := "res://addons/stats_system/examples/haste_buff.tres"
const DEBUFF_PATH := "res://addons/stats_system/examples/crippling_debuff.tres"

var _failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sheet: StatSheet = load(SHEET_PATH)
	var buff: StatEffect = load(BUFF_PATH)
	var debuff: StatEffect = load(DEBUFF_PATH)
	_check(sheet != null, "example StatSheet loads")
	_check(buff != null and debuff != null, "example effects load")
	if sheet == null or buff == null or debuff == null:
		_finish()
		return

	var actor_a := StatsComponent.new()
	var actor_b := StatsComponent.new()
	actor_a.stat_sheet = sheet
	actor_b.stat_sheet = sheet
	root.add_child(actor_a)
	root.add_child(actor_b)
	await process_frame

	_check(is_equal_approx(actor_a.get_stat(&"health"), 100.0), "base stat")
	_check(is_equal_approx(actor_a.get_stat(&"missing"), 0.0), "unknown stat fallback")
	var speed_rule := sheet.get_scaling(&"move_speed")
	speed_rule.scale = 1.25
	_check(is_equal_approx(actor_a.get_stat(&"move_speed"), 300.0), "sheet-level scale")
	_check(is_equal_approx(actor_b.get_stat(&"move_speed"), 300.0), "sheet scale is shared")
	speed_rule.scale = 1.0
	actor_a.set_stat_scale(&"health", 1.5, 10.0)
	_check(is_equal_approx(actor_a.get_stat(&"health"), 160.0), "per-instance scale and offset")
	_check(is_equal_approx(actor_b.get_stat(&"health"), 100.0), "instance scale does not leak")
	actor_a.apply_effect(buff)
	_check(is_equal_approx(actor_a.get_stat(&"move_speed"), 276.0), "buff percent modifier")
	actor_a.apply_effect(debuff)
	_check(is_equal_approx(actor_a.get_stat(&"move_speed"), 216.0), "buff/debuff percentage contributions compose")
	actor_b.apply_effect(buff)
	_check(is_equal_approx(actor_b.get_stat(&"move_speed"), 276.0), "effects are independently applied")
	actor_a.remove_effect(&"crippling")
	_check(is_equal_approx(actor_a.get_stat(&"move_speed"), 276.0), "effect can be removed")
	_check(is_equal_approx(actor_b.get_stat(&"move_speed"), 276.0), "removal does not affect other component")
	_check(buff.max_stacks == 3, "shared effect resource remains unchanged")

	var stacking_buff := StatEffect.new()
	stacking_buff.id = &"test_stack"
	stacking_buff.duration = 30.0
	stacking_buff.max_stacks = 2
	stacking_buff.stacking_policy = StatEffect.StackingPolicy.ADD_STACK
	var stack_modifier := StatModifier.new()
	stack_modifier.stat_id = &"move_speed"
	stack_modifier.operation = StatModifier.Operation.FLAT
	stack_modifier.value = 10.0
	stacking_buff.modifiers.append(stack_modifier)
	actor_a.apply_effect(stacking_buff)
	actor_a.apply_effect(stacking_buff)
	actor_a.apply_effect(stacking_buff)
	_check(actor_a.get_active_effect_stacks(&"test_stack") == 2, "stacks respect configured maximum")
	_check(is_equal_approx(actor_a.get_stat(&"move_speed"), 299.0), "flat modifier scales by stack count")

	var multiplier_effect := StatEffect.new()
	multiplier_effect.id = &"test_multiplier"
	var multiplier_modifier := StatModifier.new()
	multiplier_modifier.stat_id = &"health"
	multiplier_modifier.operation = StatModifier.Operation.MULTIPLIER
	multiplier_modifier.value = 1.5
	multiplier_effect.modifiers.append(multiplier_modifier)
	actor_a.apply_effect(multiplier_effect)
	_check(is_equal_approx(actor_a.get_stat(&"health"), 240.0), "multiplier uses a direct factor")
	actor_a.remove_effect(&"test_multiplier")

	var expiring := StatEffect.new()
	expiring.id = &"test_expire"
	expiring.duration = 0.01
	actor_a.apply_effect(expiring)
	await create_timer(0.05).timeout
	_check(actor_a.get_active_effect_stacks(&"test_expire") == 0, "timed effects expire")

	actor_a.free()
	actor_b.free()
	_finish()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: %s" % label)
	else:
		_failures += 1
		push_error("FAIL: %s" % label)


func _finish() -> void:
	if _failures == 0:
		print("All stats addon tests passed.")
		quit(0)
	else:
		push_error("%d test(s) failed." % _failures)
		quit(1)
