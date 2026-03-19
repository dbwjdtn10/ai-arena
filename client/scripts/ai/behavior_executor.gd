class_name BehaviorExecutor
extends Node

## 행동 트리 실행 엔진
## JSON 행동 트리를 매 프레임 평가하고 적절한 액션을 실행

# 액션 타입 분류 (이동과 스킬을 동시에 실행하기 위해)
const MOVEMENT_ACTIONS = [
	"move_to_enemy", "maintain_distance", "flee",
	"circle_enemy", "retreat_and_heal",
]
const PASSIVE_ACTIONS = ["wait", "block"]

var fighter: Fighter
var opponent: Fighter

var behavior_tree: Dictionary = {}
var condition_eval: ConditionEval
var action_lib: ActionLibrary
var battle_time: float = 0.0
var is_active: bool = false

# 현재 실행 중인 페이즈
var current_phase: String = ""
var current_action_name: String = ""
var action_timer: float = 0.0
var action_interval: float = 0.3  # 액션 실행 간격 (초)


func setup(p_fighter: Fighter, p_opponent: Fighter) -> void:
	fighter = p_fighter
	opponent = p_opponent
	condition_eval = ConditionEval.new(fighter, opponent)
	action_lib = ActionLibrary.new(fighter, opponent)


func set_behavior_tree(tree: Dictionary) -> void:
	behavior_tree = tree
	current_phase = ""
	current_action_name = ""
	is_active = true


func _process(delta: float) -> void:
	if not is_active or behavior_tree.is_empty():
		return
	if fighter == null or opponent == null:
		return
	if fighter.stats.hp <= 0:
		is_active = false
		return

	battle_time += delta
	condition_eval.battle_time = battle_time

	# 스턴 상태면 행동 불가
	if fighter.stats.is_stunned:
		fighter.stop_moving()
		return

	# 액션 타이머
	action_timer -= delta
	if action_timer > 0:
		return
	action_timer = action_interval

	# 페이즈 평가 및 액션 실행
	_evaluate_and_execute()


func _evaluate_and_execute() -> void:
	var phases = behavior_tree.get("phases", [])

	# 각 페이즈를 순서대로 평가 (우선순위 높은 것부터)
	for phase in phases:
		var conditions = phase.get("conditions", [])
		if condition_eval.evaluate_all(conditions):
			var phase_name = phase.get("name", "unknown")
			current_phase = phase_name
			_execute_phase_actions(phase)
			return

	# 모든 페이즈 조건 불충족 시 폴백 액션
	_execute_fallback()


func _execute_phase_actions(phase: Dictionary) -> void:
	var actions = phase.get("actions", [])
	if actions.is_empty():
		return

	# 이동 액션과 스킬 액션을 분리
	var movement_actions: Array = []
	var skill_actions: Array = []
	var passive_actions: Array = []

	for action in actions:
		var name = action.get("name", "")
		if name in MOVEMENT_ACTIONS:
			movement_actions.append(action)
		elif name in PASSIVE_ACTIONS:
			passive_actions.append(action)
		else:
			skill_actions.append(action)

	# 패시브 액션 (block, wait)은 단독으로 처리
	if not passive_actions.is_empty() and skill_actions.is_empty() and movement_actions.is_empty():
		passive_actions.sort_custom(_sort_by_priority)
		action_lib.execute_action(passive_actions[0])
		current_action_name = passive_actions[0].get("name", "")
		return

	# 1. 이동 액션 실행 (최고 우선순위 하나)
	if not movement_actions.is_empty():
		movement_actions.sort_custom(_sort_by_priority)
		action_lib.execute_action(movement_actions[0])
		current_action_name = movement_actions[0].get("name", "")

	# 2. 스킬 액션 실행 (최고 우선순위부터 하나 성공할 때까지 시도)
	if not skill_actions.is_empty():
		skill_actions.sort_custom(_sort_by_priority)
		for skill in skill_actions:
			if action_lib.execute_action(skill):
				current_action_name = skill.get("name", "")
				break


func _execute_fallback() -> void:
	var fallback = behavior_tree.get("fallback_actions", [])
	if fallback.is_empty():
		fighter.move_towards(opponent.position)
		current_action_name = "move_to_enemy"
		return

	for action in fallback:
		if action_lib.execute_action(action):
			current_action_name = action.get("name", "")
			return


func _sort_by_priority(a: Dictionary, b: Dictionary) -> bool:
	return a.get("priority", 0) > b.get("priority", 0)


func reset() -> void:
	battle_time = 0.0
	current_phase = ""
	current_action_name = ""
	action_timer = 0.0
	is_active = false
	behavior_tree = {}
