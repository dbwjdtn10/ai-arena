class_name ConditionEval
extends RefCounted

## 행동 트리 조건 평가기

var fighter: Fighter
var opponent: Fighter
var battle_time: float = 0.0


func _init(p_fighter: Fighter, p_opponent: Fighter) -> void:
	fighter = p_fighter
	opponent = p_opponent


func evaluate(condition: Dictionary) -> bool:
	var variable = condition.get("variable", "")
	var op = condition.get("operator", "==")
	var value = condition.get("value", 0)
	var params = condition.get("params")
	if params == null:
		params = {}

	var actual_value = _get_variable_value(variable, params)
	if actual_value == null:
		return false

	return _compare(actual_value, op, value)


func evaluate_all(conditions: Array) -> bool:
	"""모든 조건이 참인지 확인 (AND)"""
	for cond in conditions:
		if not evaluate(cond):
			return false
	return true


func _get_variable_value(variable: String, params: Dictionary):
	match variable:
		"distance_to_enemy":
			return fighter.position.distance_to(opponent.position)
		"my_hp":
			return fighter.stats.get_hp_percent()
		"my_mp":
			return fighter.stats.get_mp_percent()
		"enemy_hp":
			return opponent.stats.get_hp_percent()
		"enemy_mp":
			return opponent.stats.get_mp_percent()
		"enemy_is_stunned":
			return opponent.stats.is_stunned
		"enemy_is_casting":
			return opponent.stats.is_casting
		"skill_cooldown_ready":
			var skill_name = params.get("skill_name", "")
			return fighter.stats.is_skill_ready(skill_name)
		"battle_time_elapsed":
			return battle_time
		_:
			return null


func _compare(actual, op: String, expected) -> bool:
	match op:
		">":
			return actual > expected
		"<":
			return actual < expected
		">=":
			return actual >= expected
		"<=":
			return actual <= expected
		"==":
			return actual == expected
		"!=":
			return actual != expected
		_:
			return false
