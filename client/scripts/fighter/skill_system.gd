class_name SkillSystem
extends Node

## 스킬 실행 시스템

signal skill_used(fighter: Node2D, skill_name: String)
signal damage_dealt(attacker: Node2D, target: Node2D, amount: float)

# 스킬 정의
const SKILLS = {
	"fireball": {
		"type": "ranged",
		"damage": 25.0,
		"mp_cost": 15.0,
		"cooldown": 3.0,
		"range": 300.0,
		"projectile_speed": 400.0,
	},
	"slash": {
		"type": "melee",
		"damage": 20.0,
		"mp_cost": 5.0,
		"cooldown": 1.0,
		"range": 50.0,
	},
	"dodge": {
		"type": "movement",
		"mp_cost": 10.0,
		"cooldown": 2.0,
		"invincible_frames": 0.5,
		"dodge_distance": 120.0,
	},
	"stun_strike": {
		"type": "melee",
		"damage": 10.0,
		"mp_cost": 20.0,
		"cooldown": 8.0,
		"stun_duration": 1.5,
		"range": 50.0,
	},
}


static func get_skill(skill_name: String) -> Dictionary:
	return SKILLS.get(skill_name, {})


static func can_use_skill(stats: FighterStats, skill_name: String) -> bool:
	if stats.is_stunned:
		return false
	var skill = SKILLS.get(skill_name, {})
	if skill.is_empty():
		return false
	if not stats.is_skill_ready(skill_name):
		return false
	if stats.mp < skill.get("mp_cost", 0):
		return false
	return true


static func is_in_range(user_pos: Vector2, target_pos: Vector2, skill_name: String) -> bool:
	var skill = SKILLS.get(skill_name, {})
	if skill.is_empty():
		return false
	var skill_range = skill.get("range", 50.0)
	return user_pos.distance_to(target_pos) <= skill_range
