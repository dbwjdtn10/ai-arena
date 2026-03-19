class_name Fighter
extends CharacterBody2D

## 전투 캐릭터

signal hp_changed(fighter: Fighter, new_hp: float, max_hp: float)
signal mp_changed(fighter: Fighter, new_mp: float, max_mp: float)
signal status_changed(fighter: Fighter, status: String)
signal skill_executed(fighter: Fighter, skill_name: String)
signal fighter_died(fighter: Fighter)
signal damage_dealt(fighter: Fighter, amount: float, skill_name: String)

@export var player_id: String = "p1"
@export var fighter_color: Color = Color.CORNFLOWER_BLUE

var stats: FighterStats
var opponent: Fighter = null
var current_action: String = ""

# 시각 요소 - 스프라이트 시트 기반
var sprite: Sprite2D
var body_container: Node2D
var hp_bar: ColorRect
var hp_bar_bg: ColorRect
var mp_bar: ColorRect
var mp_bar_bg: ColorRect
var label: Label
var status_label: Label

# 스프라이트 시트 설정 (96x96 프레임, 4열 x 7행)
const FRAME_SIZE := Vector2(96, 96)
const SHEET_COLUMNS := 4

# 애니메이션 행 매핑
enum AnimRow {
	IDLE = 0,
	WALK = 1,
	ATTACK = 2,
	HURT = 3,
	BLOCK = 4,
	CAST = 5,
	STUN = 6,
}

# 각 애니메이션의 프레임 수
const ANIM_FRAME_COUNTS := {
	AnimRow.IDLE: 4,
	AnimRow.WALK: 4,
	AnimRow.ATTACK: 4,
	AnimRow.HURT: 2,
	AnimRow.BLOCK: 2,
	AnimRow.CAST: 3,
	AnimRow.STUN: 2,
}

# 각 애니메이션의 FPS
const ANIM_FPS := {
	AnimRow.IDLE: 4.0,
	AnimRow.WALK: 8.0,
	AnimRow.ATTACK: 12.0,
	AnimRow.HURT: 6.0,
	AnimRow.BLOCK: 4.0,
	AnimRow.CAST: 6.0,
	AnimRow.STUN: 4.0,
}

# 애니메이션 상태
var _current_anim: int = AnimRow.IDLE
var _anim_frame: int = 0
var _anim_time: float = 0.0
var _anim_frame_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _hurt_anim_timer: float = 0.0

# 아레나 경계
var arena_rect: Rect2 = Rect2(50, 50, 924, 668)


func _ready() -> void:
	stats = FighterStats.new()
	_create_visuals()

	# Add collision shape
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(32, 32)
	collision.shape = shape
	add_child(collision)


func _create_visuals() -> void:
	# 캐릭터 본체 컨테이너
	body_container = Node2D.new()
	body_container.name = "BodyContainer"
	add_child(body_container)

	# 스프라이트 시트 기반 캐릭터
	sprite = Sprite2D.new()
	sprite.name = "FighterSprite"

	# fighter_color로 P1/P2 텍스처 선택 (파란 계열 → P1, 빨간 계열 → P2)
	var texture_path: String
	if fighter_color.b > fighter_color.r:
		texture_path = "res://assets/sprites/fighter_p1.png"
	else:
		texture_path = "res://assets/sprites/fighter_p2.png"
	sprite.texture = load(texture_path)

	# 리전 모드로 개별 프레임 선택
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, FRAME_SIZE.x, FRAME_SIZE.y)

	# 스프라이트를 캐릭터 중심에 배치 (원래 바디파트 기준 수직 중심 맞춤)
	sprite.centered = true
	sprite.position = Vector2(0, -12)

	# 픽셀아트 선명하게
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	body_container.add_child(sprite)

	# HP 바 배경 (스프라이트 위에 위치 조정)
	hp_bar_bg = ColorRect.new()
	hp_bar_bg.size = Vector2(40, 5)
	hp_bar_bg.position = Vector2(-20, -66)
	hp_bar_bg.color = Color(0.2, 0.2, 0.2)
	add_child(hp_bar_bg)

	# HP 바
	hp_bar = ColorRect.new()
	hp_bar.size = Vector2(40, 5)
	hp_bar.position = Vector2(-20, -66)
	hp_bar.color = Color.GREEN
	add_child(hp_bar)

	# MP 바 배경
	mp_bar_bg = ColorRect.new()
	mp_bar_bg.size = Vector2(40, 3)
	mp_bar_bg.position = Vector2(-20, -60)
	mp_bar_bg.color = Color(0.2, 0.2, 0.2)
	add_child(mp_bar_bg)

	# MP 바
	mp_bar = ColorRect.new()
	mp_bar.size = Vector2(40, 3)
	mp_bar.position = Vector2(-20, -60)
	mp_bar.color = Color.CORNFLOWER_BLUE
	add_child(mp_bar)

	# 이름 라벨
	label = Label.new()
	label.text = player_id.to_upper()
	label.position = Vector2(-16, -80)
	label.add_theme_font_size_override("font_size", 12)
	add_child(label)

	# 상태 라벨
	status_label = Label.new()
	status_label.text = ""
	status_label.position = Vector2(-20, 40)
	status_label.add_theme_font_size_override("font_size", 10)
	status_label.add_theme_color_override("font_color", Color.YELLOW)
	add_child(status_label)


func _physics_process(delta: float) -> void:
	stats.update(delta)
	_anim_time += delta
	if _attack_anim_timer > 0:
		_attack_anim_timer -= delta
	if _hurt_anim_timer > 0:
		_hurt_anim_timer -= delta
	_update_anim_state()
	_update_sprite_frame(delta)
	_update_facing()
	_update_visuals()
	_animate_character(delta)
	_update_status_display()
	_clamp_to_arena()
	move_and_slide()


func _update_anim_state() -> void:
	"""현재 상태에 따라 애니메이션 행을 결정"""
	var new_anim: int

	if _hurt_anim_timer > 0:
		new_anim = AnimRow.HURT
	elif stats.is_stunned:
		new_anim = AnimRow.STUN
	elif _attack_anim_timer > 0:
		new_anim = AnimRow.ATTACK
	elif stats.is_blocking:
		new_anim = AnimRow.BLOCK
	elif stats.is_casting:
		new_anim = AnimRow.CAST
	elif velocity.length() > 10.0:
		new_anim = AnimRow.WALK
	else:
		new_anim = AnimRow.IDLE

	# 애니메이션이 바뀌면 프레임 초기화
	if new_anim != _current_anim:
		_current_anim = new_anim
		_anim_frame = 0
		_anim_frame_timer = 0.0


func _update_sprite_frame(delta: float) -> void:
	"""프레임 타이머를 진행하고 스프라이트 리전을 갱신"""
	if sprite == null:
		return

	var fps: float = ANIM_FPS.get(_current_anim, 4.0)
	var frame_count: int = ANIM_FRAME_COUNTS.get(_current_anim, 1)

	_anim_frame_timer += delta
	var frame_duration := 1.0 / fps
	if _anim_frame_timer >= frame_duration:
		_anim_frame_timer -= frame_duration
		_anim_frame = (_anim_frame + 1) % frame_count

	# 스프라이트 리전 갱신
	var col: int = _anim_frame
	var row: int = _current_anim
	sprite.region_rect = Rect2(col * FRAME_SIZE.x, row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)


func _update_facing() -> void:
	"""상대 위치에 따라 좌우 반전"""
	if sprite == null:
		return
	if opponent != null:
		sprite.flip_h = opponent.position.x < position.x
	elif velocity.x != 0:
		sprite.flip_h = velocity.x < 0


func _update_visuals() -> void:
	# HP 바
	var hp_ratio = stats.hp / stats.max_hp
	hp_bar.size.x = 40.0 * hp_ratio
	if hp_ratio > 0.5:
		hp_bar.color = Color.GREEN
	elif hp_ratio > 0.25:
		hp_bar.color = Color.YELLOW
	else:
		hp_bar.color = Color.RED

	# MP 바
	var mp_ratio = stats.mp / stats.max_mp
	mp_bar.size.x = 40.0 * mp_ratio

	# 상태별 스프라이트 모듈레이션
	if sprite != null:
		if stats.is_stunned:
			sprite.modulate = Color.GRAY if fmod(stats.stun_timer, 0.2) > 0.1 else Color.WHITE
		elif stats.is_blocking:
			sprite.modulate = Color(1.0, 1.0, 1.0).lerp(Color(0.7, 0.7, 1.0), 0.5)
		elif stats.is_invincible:
			sprite.modulate = Color(1.0, 1.0, 1.0, 0.5)
		else:
			sprite.modulate = Color.WHITE

	hp_changed.emit(self, stats.hp, stats.max_hp)
	mp_changed.emit(self, stats.mp, stats.max_mp)


func _animate_character(_delta: float) -> void:
	if body_container == null:
		return

	# 기본 위치 초기화
	body_container.position = Vector2.ZERO
	body_container.rotation = 0.0
	body_container.scale = Vector2(1, 1)

	if stats.is_stunned:
		# 스턴: 좌우 흔들림 (wobble)
		body_container.rotation = sin(_anim_time * 12.0) * 0.15
	elif stats.is_blocking:
		# 블로킹: 웅크리기 (squish)
		body_container.scale = Vector2(1.1, 0.85)
		body_container.position.y = 4.0
	elif _attack_anim_timer > 0:
		# 공격: 전방 돌진
		var lunge_dir := 1.0
		if opponent and opponent.position.x < position.x:
			lunge_dir = -1.0
		var lunge_amount = _attack_anim_timer * 40.0  # 빠르게 전진 후 복귀
		body_container.position.x = lunge_dir * lunge_amount
	elif velocity.length() > 10.0:
		# 이동 중: 상하 바운스
		body_container.position.y = sin(_anim_time * 8.0) * 2.0
	else:
		# 대기: 미세한 호흡 애니메이션
		body_container.position.y = sin(_anim_time * 2.0) * 0.5


func _update_status_display() -> void:
	if stats.is_stunned:
		status_label.text = "STUNNED"
	elif stats.is_blocking:
		status_label.text = "BLOCK"
	elif stats.is_casting:
		status_label.text = "CAST"
	elif current_action != "":
		status_label.text = current_action
	else:
		status_label.text = ""


func _clamp_to_arena() -> void:
	position.x = clamp(position.x, arena_rect.position.x, arena_rect.end.x)
	position.y = clamp(position.y, arena_rect.position.y, arena_rect.end.y)


# --- 이동 ---

func move_towards(target_pos: Vector2) -> void:
	if stats.is_stunned:
		velocity = Vector2.ZERO
		return
	var direction = (target_pos - position).normalized()
	velocity = direction * stats.speed


func move_away_from(target_pos: Vector2) -> void:
	if stats.is_stunned:
		velocity = Vector2.ZERO
		return
	var direction = (position - target_pos).normalized()
	velocity = direction * stats.speed


func maintain_distance_from(target_pos: Vector2, min_dist: float, max_dist: float) -> void:
	if stats.is_stunned:
		velocity = Vector2.ZERO
		return
	var dist = position.distance_to(target_pos)
	if dist < min_dist:
		move_away_from(target_pos)
	elif dist > max_dist:
		move_towards(target_pos)
	else:
		var to_target = (target_pos - position).normalized()
		var perpendicular = Vector2(-to_target.y, to_target.x)
		velocity = perpendicular * stats.speed * 0.5


func circle_around(target_pos: Vector2, clockwise: bool = true) -> void:
	if stats.is_stunned:
		velocity = Vector2.ZERO
		return
	var to_target = (target_pos - position).normalized()
	var perpendicular: Vector2
	if clockwise:
		perpendicular = Vector2(to_target.y, -to_target.x)
	else:
		perpendicular = Vector2(-to_target.y, to_target.x)
	velocity = perpendicular * stats.speed * 0.7


func stop_moving() -> void:
	velocity = Vector2.ZERO


# --- 스킬 실행 ---

func execute_skill(skill_name: String) -> bool:
	if not SkillSystem.can_use_skill(stats, skill_name):
		return false

	var skill = SkillSystem.get_skill(skill_name)
	if skill.is_empty():
		return false

	if not stats.use_mp(skill.get("mp_cost", 0)):
		return false

	stats.set_cooldown(skill_name, skill.get("cooldown", 1.0))

	match skill_name:
		"fireball":
			_execute_fireball(skill)
		"slash":
			_execute_slash(skill)
		"dodge":
			_execute_dodge(skill)
		"stun_strike":
			_execute_stun_strike(skill)

	current_action = skill_name
	_attack_anim_timer = 0.15  # 공격 애니메이션 트리거
	skill_executed.emit(self, skill_name)
	return true


func _execute_fireball(skill: Dictionary) -> void:
	if opponent == null:
		return
	stats.is_casting = true

	var dir = (opponent.position - position).normalized()
	var proj = Projectile.new()
	proj.position = position + dir * 20
	proj.direction = dir
	proj.speed = skill.get("projectile_speed", 400.0)
	proj.damage = skill.get("damage", 25.0)
	proj.owner_id = player_id
	get_parent().add_child(proj)

	# 시전 이펙트
	_spawn_cast_effect(position, Color(1.0, 0.5, 0.0))

	get_tree().create_timer(0.3).timeout.connect(func(): stats.is_casting = false)


func _execute_slash(skill: Dictionary) -> void:
	if opponent == null:
		return
	if SkillSystem.is_in_range(position, opponent.position, "slash"):
		var dmg = opponent.take_damage(skill.get("damage", 20.0))
		_show_damage_number(opponent.position, dmg)
		# 베기 이펙트
		_spawn_slash_effect(opponent.position)
		if dmg > 0:
			damage_dealt.emit(self, dmg, "slash")


func _execute_dodge(skill: Dictionary) -> void:
	stats.is_invincible = true
	stats.invincible_timer = skill.get("invincible_frames", 0.5)

	# 잔상 이펙트
	_spawn_afterimage()

	if opponent:
		var away = (position - opponent.position).normalized()
		position += away * skill.get("dodge_distance", 120.0)
	_clamp_to_arena()


func _execute_stun_strike(skill: Dictionary) -> void:
	if opponent == null:
		return
	if SkillSystem.is_in_range(position, opponent.position, "stun_strike"):
		var dmg = opponent.take_damage(skill.get("damage", 10.0))
		opponent.stats.apply_stun(skill.get("stun_duration", 1.5))
		_show_damage_number(opponent.position, dmg)
		_spawn_stun_effect(opponent.position)
		opponent.status_changed.emit(opponent, "stunned")
		if dmg > 0:
			damage_dealt.emit(self, dmg, "stun_strike")


# --- 피해 ---

func take_damage(amount: float) -> float:
	var actual = stats.take_damage(amount)
	if actual > 0:
		_flash_hit()
		_hurt_anim_timer = 0.3  # hurt 애니메이션 트리거
	if stats.hp <= 0:
		fighter_died.emit(self)
	return actual


func start_block(duration: float = 2.0) -> void:
	if stats.is_stunned:
		return
	stats.is_blocking = true
	stats.block_timer = duration
	velocity = Vector2.ZERO


# --- 시각 이펙트 ---

func _flash_hit() -> void:
	"""피격 시 흰색 플래시"""
	if sprite == null:
		return
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(10.0, 10.0, 10.0, 1.0), 0.05)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)


func _spawn_cast_effect(pos: Vector2, color: Color) -> void:
	"""스킬 시전 이펙트 (원형 파동)"""
	var circle = _create_effect_rect(pos, Vector2(8, 8), color)
	var tween = get_tree().create_tween()
	tween.tween_property(circle, "scale", Vector2(3, 3), 0.3).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(circle, "modulate:a", 0.0, 0.3)
	tween.tween_callback(circle.queue_free)


func _spawn_slash_effect(target_pos: Vector2) -> void:
	"""베기 이펙트 (호 모양)"""
	var dir = (target_pos - position).normalized()
	var slash_visual = Line2D.new()
	slash_visual.width = 3.0
	slash_visual.default_color = Color(1.0, 1.0, 0.8, 0.9)

	var center = (position + target_pos) / 2.0
	var perp = Vector2(-dir.y, dir.x)
	slash_visual.add_point(center + perp * 25 - position)
	slash_visual.add_point(target_pos - position + dir * 10 - position + position)
	slash_visual.add_point(center - perp * 25 - position)

	add_child(slash_visual)
	var tween = get_tree().create_tween()
	tween.tween_property(slash_visual, "modulate:a", 0.0, 0.2)
	tween.tween_callback(slash_visual.queue_free)


func _spawn_stun_effect(pos: Vector2) -> void:
	"""스턴 이펙트 (별 모양)"""
	for i in range(3):
		var star = Label.new()
		star.text = "*"
		star.add_theme_font_size_override("font_size", 20)
		star.add_theme_color_override("font_color", Color.YELLOW)
		var offset = Vector2(cos(i * TAU / 3) * 20, sin(i * TAU / 3) * 20 - 30)
		star.position = pos + offset
		get_parent().add_child(star)

		var tween = get_tree().create_tween()
		tween.tween_property(star, "position:y", star.position.y - 15, 0.6)
		tween.parallel().tween_property(star, "modulate:a", 0.0, 0.6)
		tween.tween_callback(star.queue_free)


func _spawn_afterimage() -> void:
	"""회피 잔상 이펙트 (현재 스프라이트 프레임 사용)"""
	var ghost = Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.region_enabled = true
	ghost.region_rect = sprite.region_rect
	ghost.centered = true
	ghost.flip_h = sprite.flip_h
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.position = position + Vector2(0, -12)
	ghost.modulate = Color(1.0, 1.0, 1.0, 0.5)
	get_parent().add_child(ghost)

	var tween = get_tree().create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.4)
	tween.tween_callback(ghost.queue_free)


func _create_effect_rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var rect = ColorRect.new()
	rect.size = size
	rect.position = pos - size / 2
	rect.color = color
	rect.pivot_offset = size / 2
	get_parent().add_child(rect)
	return rect


func _show_damage_number(pos: Vector2, amount: float) -> void:
	if amount <= 0:
		return
	var dmg_label = Label.new()
	dmg_label.text = str(int(amount))
	dmg_label.position = pos + Vector2(-10, -30)
	dmg_label.add_theme_font_size_override("font_size", 18)
	dmg_label.add_theme_color_override("font_color", Color.RED)
	get_parent().add_child(dmg_label)

	var tween = get_tree().create_tween()
	tween.tween_property(dmg_label, "position:y", pos.y - 60, 0.8)
	tween.parallel().tween_property(dmg_label, "modulate:a", 0.0, 0.8)
	tween.tween_callback(dmg_label.queue_free)


# --- 상태 조회 ---

func get_status() -> String:
	if stats.is_stunned:
		return "stunned"
	if stats.is_casting:
		return "casting"
	if stats.is_blocking:
		return "blocking"
	return "idle"


func get_state_dict() -> Dictionary:
	return {
		"hp": stats.get_hp_percent(),
		"mp": stats.get_mp_percent(),
		"position": [position.x, position.y],
		"status": get_status(),
		"current_action": current_action,
	}
