class_name ActionLibrary
extends RefCounted

## 액션 실행 라이브러리 - 행동 트리의 액션을 실제 게임 동작으로 매핑

var fighter: Fighter
var opponent: Fighter


func _init(p_fighter: Fighter, p_opponent: Fighter) -> void:
	fighter = p_fighter
	opponent = p_opponent


func execute_action(action: Dictionary) -> bool:
	"""액션을 실행합니다. 성공 시 true 반환."""
	var action_name = action.get("name", "")
	var params = action.get("params")
	if params == null:
		params = {}

	match action_name:
		"move_to_enemy":
			return _move_to_enemy()
		"maintain_distance":
			return _maintain_distance(params)
		"flee":
			return _flee()
		"cast_fireball":
			return _cast_fireball()
		"slash":
			return _slash()
		"stun_strike":
			return _stun_strike()
		"dodge":
			return _dodge(params)
		"wait":
			return _wait()
		"circle_enemy":
			return _circle_enemy(params)
		"use_potion":
			return _use_potion(params)
		"block":
			return _block(params)
		"retreat_and_heal":
			return _retreat_and_heal()
		_:
			return false


# --- 이동 액션 ---

func _move_to_enemy() -> bool:
	fighter.move_towards(opponent.position)
	return true


func _maintain_distance(params: Dictionary) -> bool:
	var min_dist = params.get("min", 250.0)
	var max_dist = params.get("max", 350.0)
	fighter.maintain_distance_from(opponent.position, float(min_dist), float(max_dist))
	return true


func _flee() -> bool:
	fighter.move_away_from(opponent.position)
	return true


func _circle_enemy(params: Dictionary) -> bool:
	var clockwise = params.get("direction", "clockwise") == "clockwise"
	fighter.circle_around(opponent.position, clockwise)
	return true


func _retreat_and_heal() -> bool:
	fighter.move_away_from(opponent.position)
	fighter.stats.hp = min(fighter.stats.max_hp, fighter.stats.hp + 0.5)
	return true


# --- 스킬 액션 (사거리 밖이면 실패 반환, 이동은 별도 처리) ---

func _cast_fireball() -> bool:
	if not SkillSystem.can_use_skill(fighter.stats, "fireball"):
		return false
	var dist = fighter.position.distance_to(opponent.position)
	if dist > SkillSystem.get_skill("fireball").get("range", 300.0):
		return false  # 사거리 밖 - 이동 액션이 처리
	return fighter.execute_skill("fireball")


func _slash() -> bool:
	if not SkillSystem.can_use_skill(fighter.stats, "slash"):
		return false
	if not SkillSystem.is_in_range(fighter.position, opponent.position, "slash"):
		return false  # 사거리 밖 - 이동 액션이 처리
	return fighter.execute_skill("slash")


func _stun_strike() -> bool:
	if not SkillSystem.can_use_skill(fighter.stats, "stun_strike"):
		return false
	if not SkillSystem.is_in_range(fighter.position, opponent.position, "stun_strike"):
		return false  # 사거리 밖 - 이동 액션이 처리
	return fighter.execute_skill("stun_strike")


func _dodge(params: Dictionary) -> bool:
	if not SkillSystem.can_use_skill(fighter.stats, "dodge"):
		return false
	return fighter.execute_skill("dodge")


# --- 패시브 액션 ---

func _wait() -> bool:
	fighter.stop_moving()
	return true


func _use_potion(params: Dictionary) -> bool:
	var potion_type = params.get("type", "hp")
	if potion_type == "hp":
		fighter.stats.hp = min(fighter.stats.max_hp, fighter.stats.hp + 20)
	else:
		fighter.stats.mp = min(fighter.stats.max_mp, fighter.stats.mp + 20)
	return true


func _block(params: Dictionary) -> bool:
	var duration = params.get("duration", 2.0)
	fighter.start_block(float(duration))
	return true
