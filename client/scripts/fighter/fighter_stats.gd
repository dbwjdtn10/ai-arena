class_name FighterStats
extends Resource

## 캐릭터 스탯 관리

@export var max_hp: float = 100.0
@export var max_mp: float = 80.0
@export var attack: float = 15.0
@export var defense: float = 8.0
@export var speed: float = 200.0

var hp: float
var mp: float

# MP 자연 회복
var mp_regen_rate: float = 2.0  # 초당 MP 회복량

# 상태
var is_stunned: bool = false
var is_casting: bool = false
var is_blocking: bool = false
var is_invincible: bool = false
var stun_timer: float = 0.0
var block_timer: float = 0.0
var invincible_timer: float = 0.0

# 스킬 쿨다운
var cooldowns: Dictionary = {}


func _init() -> void:
	hp = max_hp
	mp = max_mp
	cooldowns = {
		"fireball": 0.0,
		"slash": 0.0,
		"dodge": 0.0,
		"stun_strike": 0.0,
	}


func reset() -> void:
	hp = max_hp
	mp = max_mp
	is_stunned = false
	is_casting = false
	is_blocking = false
	is_invincible = false
	stun_timer = 0.0
	block_timer = 0.0
	invincible_timer = 0.0
	for key in cooldowns:
		cooldowns[key] = 0.0


func update(delta: float) -> void:
	# 쿨다운 감소
	for key in cooldowns:
		if cooldowns[key] > 0:
			cooldowns[key] = max(0.0, cooldowns[key] - delta)

	# 스턴 타이머
	if is_stunned:
		stun_timer -= delta
		if stun_timer <= 0:
			is_stunned = false
			stun_timer = 0.0

	# 블록 타이머
	if is_blocking:
		block_timer -= delta
		if block_timer <= 0:
			is_blocking = false
			block_timer = 0.0

	# 무적 타이머
	if is_invincible:
		invincible_timer -= delta
		if invincible_timer <= 0:
			is_invincible = false
			invincible_timer = 0.0

	# MP 자연 회복
	if not is_stunned:
		mp = min(max_mp, mp + mp_regen_rate * delta)


func take_damage(amount: float) -> float:
	if is_invincible:
		return 0.0
	var actual_damage = amount
	if is_blocking:
		actual_damage *= 0.5
	actual_damage = max(0, actual_damage - defense * 0.3)
	hp = max(0, hp - actual_damage)
	return actual_damage


func use_mp(amount: float) -> bool:
	if mp >= amount:
		mp -= amount
		return true
	return false


func is_skill_ready(skill_name: String) -> bool:
	return cooldowns.get(skill_name, 0.0) <= 0.0


func set_cooldown(skill_name: String, duration: float) -> void:
	cooldowns[skill_name] = duration


func apply_stun(duration: float) -> void:
	is_stunned = true
	stun_timer = duration


func get_hp_percent() -> float:
	return (hp / max_hp) * 100.0


func get_mp_percent() -> float:
	return (mp / max_mp) * 100.0
