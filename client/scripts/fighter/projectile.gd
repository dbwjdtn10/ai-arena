class_name Projectile
extends Node2D

## 투사체 (파이어볼 등)

var direction: Vector2 = Vector2.RIGHT
var speed: float = 400.0
var damage: float = 25.0
var owner_id: String = ""
var lifetime: float = 3.0

# 시각 효과
var sprite: AnimatedSprite2D
var trail_points: Array[Vector2] = []
var trail_line: Line2D


func _ready() -> void:
	# 투사체 본체 - 파이어볼 스프라이트시트 (192x48, 4프레임 48x48)
	sprite = AnimatedSprite2D.new()
	var sheet := load("res://assets/sprites/fireball.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.add_animation("fire")
	frames.set_animation_speed("fire", 12.0)
	frames.set_animation_loop("fire", true)
	for i in range(4):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * 48, 0, 48, 48)
		frames.add_frame("fire", atlas)
	sprite.sprite_frames = frames
	sprite.animation = "fire"
	sprite.play("fire")
	sprite.scale = Vector2(0.5, 0.5)  # 48x48 -> 24x24로 축소하여 적절한 크기
	add_child(sprite)

	# 잔상 트레일
	trail_line = Line2D.new()
	trail_line.width = 4.0
	trail_line.default_color = Color(1.0, 0.4, 0.0, 0.5)
	trail_line.gradient = Gradient.new()
	trail_line.gradient.set_color(0, Color(1.0, 0.6, 0.1, 0.8))
	trail_line.gradient.set_color(1, Color(1.0, 0.2, 0.0, 0.0))
	add_child(trail_line)


func _process(delta: float) -> void:
	position += direction * speed * delta
	lifetime -= delta

	# 트레일 업데이트
	trail_points.insert(0, position)
	if trail_points.size() > 8:
		trail_points.resize(8)
	trail_line.clear_points()
	for i in range(trail_points.size()):
		trail_line.add_point(trail_points[i] - position)

	# 깜빡임 효과 (스프라이트 투명도 변조)
	sprite.modulate.a = 0.7 + 0.3 * sin(lifetime * 20.0)

	if lifetime <= 0:
		queue_free()


func hit_effect(pos: Vector2) -> void:
	"""히트 시 파티클 효과 생성"""
	var parent = get_parent()
	if parent == null:
		return

	# 히트 스파크 (작은 사각형 여러 개 퍼짐)
	for i in range(6):
		var spark = ColorRect.new()
		spark.size = Vector2(4, 4)
		spark.position = pos + Vector2(-2, -2)
		spark.color = Color(1.0, 0.8, 0.2)
		parent.add_child(spark)

		var angle = randf() * TAU
		var dist = randf_range(20, 50)
		var target_pos = pos + Vector2(cos(angle), sin(angle)) * dist

		var tween = parent.get_tree().create_tween()
		tween.tween_property(spark, "position", target_pos, 0.3).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(spark, "modulate:a", 0.0, 0.3)
		tween.parallel().tween_property(spark, "scale", Vector2(0.1, 0.1), 0.3)
		tween.tween_callback(spark.queue_free)
