class_name BattleManager
extends Node

## 전투 진행 관리

signal battle_started()
signal battle_ended(winner: String, reason: String)
signal battle_tick(time: float)
signal countdown_tick(text: String)
signal hit_landed(damage: float)

enum BattleState { IDLE, COUNTDOWN, FIGHTING, ENDING, ENDED }

var state: BattleState = BattleState.IDLE
var battle_time: float = 0.0
var max_battle_time: float = 120.0
var time_scale: float = 1.0

var fighter_p1: Fighter
var fighter_p2: Fighter
var executor_p1: BehaviorExecutor
var executor_p2: BehaviorExecutor
var replay_system: ReplaySystem

# 투사체 충돌
var _projectile_check_timer: float = 0.0
var _projectile_check_interval: float = 0.05

# 전투 통계
var p1_damage_dealt: float = 0.0
var p2_damage_dealt: float = 0.0

# 상세 전투 통계
var battle_stats: BattleStats

# 카운트다운
var _countdown_timer: float = 0.0


func setup(p1: Fighter, p2: Fighter) -> void:
	fighter_p1 = p1
	fighter_p2 = p2

	executor_p1 = BehaviorExecutor.new()
	executor_p1.name = "ExecutorP1"
	add_child(executor_p1)
	executor_p1.setup(fighter_p1, fighter_p2)

	executor_p2 = BehaviorExecutor.new()
	executor_p2.name = "ExecutorP2"
	add_child(executor_p2)
	executor_p2.setup(fighter_p2, fighter_p1)

	replay_system = ReplaySystem.new()
	replay_system.name = "ReplaySystem"
	add_child(replay_system)
	replay_system.setup(fighter_p1, fighter_p2)

	battle_stats = BattleStats.new()

	fighter_p1.fighter_died.connect(_on_fighter_died)
	fighter_p2.fighter_died.connect(_on_fighter_died)

	fighter_p1.damage_dealt.connect(_on_melee_damage_dealt)
	fighter_p2.damage_dealt.connect(_on_melee_damage_dealt)

	fighter_p1.skill_executed.connect(_on_skill_executed_stats)
	fighter_p2.skill_executed.connect(_on_skill_executed_stats)


func set_strategy_p1(behavior_tree: Dictionary) -> void:
	executor_p1.set_behavior_tree(behavior_tree)
	executor_p1.is_active = false  # 카운트다운 끝날 때까지 대기


func set_strategy_p2(behavior_tree: Dictionary) -> void:
	executor_p2.set_behavior_tree(behavior_tree)
	executor_p2.is_active = false


func start_battle() -> void:
	if state == BattleState.FIGHTING or state == BattleState.COUNTDOWN:
		return

	battle_time = 0.0
	p1_damage_dealt = 0.0
	p2_damage_dealt = 0.0

	fighter_p1.stats.reset()
	fighter_p2.stats.reset()
	fighter_p1.position = Vector2(200, 384)
	fighter_p2.position = Vector2(824, 384)
	fighter_p1.stop_moving()
	fighter_p2.stop_moving()

	# 카운트다운 시작
	state = BattleState.COUNTDOWN
	_countdown_timer = 3.0
	countdown_tick.emit("3")


func _actually_start() -> void:
	"""카운트다운 후 실제 전투 시작"""
	state = BattleState.FIGHTING
	executor_p1.battle_time = 0.0
	executor_p2.battle_time = 0.0
	executor_p1.is_active = true
	executor_p2.is_active = true
	replay_system.start_recording()
	battle_started.emit()


func stop_battle(winner: String = "", reason: String = "") -> void:
	if state == BattleState.ENDING or state == BattleState.ENDED:
		return

	state = BattleState.ENDING
	replay_system.stop_recording()
	executor_p1.is_active = false
	executor_p2.is_active = false
	fighter_p1.stop_moving()
	fighter_p2.stop_moving()

	# 슬로우 모션 연출
	Engine.time_scale = 0.3
	var real_timer = get_tree().create_timer(0.5, true)
	real_timer.timeout.connect(func():
		Engine.time_scale = 1.0
		state = BattleState.ENDED
		battle_ended.emit(winner, reason)
	)


func reset_battle() -> void:
	state = BattleState.IDLE
	battle_time = 0.0
	Engine.time_scale = 1.0
	fighter_p1.stats.reset()
	fighter_p2.stats.reset()
	fighter_p1.position = Vector2(200, 384)
	fighter_p2.position = Vector2(824, 384)
	fighter_p1.stop_moving()
	fighter_p2.stop_moving()
	executor_p1.reset()
	executor_p2.reset()
	replay_system.reset()
	battle_stats.reset()
	_clear_projectiles()


func start_replay() -> void:
	executor_p1.is_active = false
	executor_p2.is_active = false
	replay_system.start_replay()


func stop_replay() -> void:
	replay_system.stop_replay()


func has_replay() -> bool:
	return replay_system.has_replay()


func set_time_scale(scale: float) -> void:
	time_scale = scale
	if state == BattleState.FIGHTING:
		Engine.time_scale = scale


func _process(delta: float) -> void:
	match state:
		BattleState.COUNTDOWN:
			_process_countdown(delta)
		BattleState.FIGHTING:
			_process_fighting(delta)


func _process_countdown(delta: float) -> void:
	var prev = ceili(_countdown_timer)
	_countdown_timer -= delta
	var curr = ceili(_countdown_timer)

	if curr != prev and curr > 0:
		countdown_tick.emit(str(curr))

	if _countdown_timer <= 0:
		countdown_tick.emit("FIGHT!")
		get_tree().create_timer(0.5).timeout.connect(func():
			countdown_tick.emit("")
		)
		_actually_start()


func _process_fighting(delta: float) -> void:
	battle_time += delta
	battle_tick.emit(battle_time)

	# 투사체 충돌
	_projectile_check_timer -= delta
	if _projectile_check_timer <= 0:
		_projectile_check_timer = _projectile_check_interval
		_check_projectile_collisions()

	# 시간 초과
	if battle_time >= max_battle_time:
		_time_over()


func _on_melee_damage_dealt(fighter: Fighter, amount: float, _skill_name: String) -> void:
	if state != BattleState.FIGHTING:
		return
	if fighter == fighter_p1:
		p1_damage_dealt += amount
		battle_stats.record_hit("p1", "p2", amount, _skill_name, battle_time)
		if _skill_name == "stun_strike":
			battle_stats.record_stun("p1", "p2", battle_time)
	else:
		p2_damage_dealt += amount
		battle_stats.record_hit("p2", "p1", amount, _skill_name, battle_time)
		if _skill_name == "stun_strike":
			battle_stats.record_stun("p2", "p1", battle_time)
	hit_landed.emit(amount)


func _on_fighter_died(fighter: Fighter) -> void:
	if state != BattleState.FIGHTING:
		return
	var winner = "P2" if fighter == fighter_p1 else "P1"
	battle_stats.record_ko(winner, battle_time)
	stop_battle(winner, "KO!")


func _time_over() -> void:
	if fighter_p1.stats.hp > fighter_p2.stats.hp:
		stop_battle("P1", "Time Over - HP 우세")
	elif fighter_p2.stats.hp > fighter_p1.stats.hp:
		stop_battle("P2", "Time Over - HP 우세")
	else:
		stop_battle("", "Draw - Time Over")


func _check_projectile_collisions() -> void:
	var fighters_node = fighter_p1.get_parent()
	if fighters_node == null:
		return

	for child in fighters_node.get_children():
		if child is Projectile:
			var proj: Projectile = child
			var target: Fighter = null
			if proj.owner_id == "p1":
				target = fighter_p2
			elif proj.owner_id == "p2":
				target = fighter_p1
			else:
				continue

			if proj.position.distance_to(target.position) < 24:
				var dmg = target.take_damage(proj.damage)
				var attacker_id = proj.owner_id
				var target_id = "p2" if attacker_id == "p1" else "p1"
				if attacker_id == "p1":
					p1_damage_dealt += dmg
				else:
					p2_damage_dealt += dmg
				battle_stats.record_hit(attacker_id, target_id, dmg, "fireball", battle_time)
				# 히트 이펙트 + 사운드
				proj.hit_effect(target.position)
				hit_landed.emit(dmg)
				proj.queue_free()


func _clear_projectiles() -> void:
	var fighters_node = fighter_p1.get_parent()
	if fighters_node == null:
		return
	for child in fighters_node.get_children():
		if child is Projectile:
			child.queue_free()


func _on_skill_executed_stats(fighter: Fighter, skill_name: String) -> void:
	if state != BattleState.FIGHTING:
		return
	var pid = "p1" if fighter == fighter_p1 else "p2"
	battle_stats.record_skill(pid, skill_name, battle_time)


func get_battle_result() -> Dictionary:
	return {
		"winner": "",
		"duration": battle_time,
		"p1_hp": fighter_p1.stats.get_hp_percent(),
		"p2_hp": fighter_p2.stats.get_hp_percent(),
		"p1_damage_dealt": p1_damage_dealt,
		"p2_damage_dealt": p2_damage_dealt,
	}
