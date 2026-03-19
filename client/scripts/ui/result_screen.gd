extends CanvasLayer

## 결과 화면

signal rematch_requested()
signal replay_requested()
signal new_strategy_requested()
signal stats_requested()

var panel: PanelContainer
var winner_label: Label
var detail_label: Label
var stats_label: Label
var record_label: Label
var rematch_button: Button
var replay_button: Button
var new_strategy_button: Button
var stats_button: Button


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 어두운 배경
	var bg = ColorRect.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.color = Color(0, 0, 0, 0.5)
	add_child(bg)

	# 결과 패널
	panel = PanelContainer.new()
	panel.anchors_preset = Control.PRESET_CENTER
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -220
	panel.offset_top = -160
	panel.offset_right = 220
	panel.offset_bottom = 160
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.18, 0.95)
	style.border_color = Color(0.4, 0.4, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# 승자 라벨
	winner_label = Label.new()
	winner_label.text = "WINNER!"
	winner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	winner_label.add_theme_font_size_override("font_size", 32)
	winner_label.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(winner_label)

	# 상세 라벨
	detail_label = Label.new()
	detail_label.text = ""
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(detail_label)

	# 구분선
	var sep = HSeparator.new()
	vbox.add_child(sep)

	# 통계 라벨
	stats_label = Label.new()
	stats_label.text = ""
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(stats_label)

	# 전적 라벨
	record_label = Label.new()
	record_label.text = ""
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record_label.add_theme_font_size_override("font_size", 11)
	record_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	vbox.add_child(record_label)

	# 버튼 행
	var btn_box = HBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override("separation", 20)
	vbox.add_child(btn_box)

	rematch_button = Button.new()
	rematch_button.text = "Rematch"
	rematch_button.custom_minimum_size = Vector2(120, 35)
	rematch_button.pressed.connect(func():
		hide_result()
		rematch_requested.emit()
	)
	btn_box.add_child(rematch_button)

	replay_button = Button.new()
	replay_button.text = "Replay"
	replay_button.custom_minimum_size = Vector2(120, 35)
	replay_button.pressed.connect(func():
		hide_result()
		replay_requested.emit()
	)
	btn_box.add_child(replay_button)

	new_strategy_button = Button.new()
	new_strategy_button.text = "New Strategy"
	new_strategy_button.custom_minimum_size = Vector2(120, 35)
	new_strategy_button.pressed.connect(func():
		hide_result()
		new_strategy_requested.emit()
	)
	btn_box.add_child(new_strategy_button)

	stats_button = Button.new()
	stats_button.text = "View Stats"
	stats_button.custom_minimum_size = Vector2(120, 35)
	stats_button.pressed.connect(func():
		stats_requested.emit()
	)
	btn_box.add_child(stats_button)


func show_result(winner: String, reason: String, stats: Dictionary) -> void:
	visible = true

	if winner.is_empty():
		winner_label.text = "DRAW!"
		winner_label.add_theme_color_override("font_color", Color.GRAY)
	else:
		winner_label.text = winner + " WINS!"
		if winner == "P1":
			winner_label.add_theme_color_override("font_color", Color(0.3, 0.5, 1.0))
		else:
			winner_label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))

	detail_label.text = reason

	stats_label.text = "Duration: %.1fs\nP1 HP: %.0f%%  |  P2 HP: %.0f%%\nP1 Dmg: %.0f  |  P2 Dmg: %.0f" % [
		stats.get("duration", 0),
		stats.get("p1_hp", 0),
		stats.get("p2_hp", 0),
		stats.get("p1_damage_dealt", 0),
		stats.get("p2_damage_dealt", 0),
	]

	# 입장 애니메이션
	panel.scale = Vector2(0.5, 0.5)
	panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(panel, "scale", Vector2(1, 1), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(panel, "modulate:a", 1.0, 0.3)


func set_record_info(text: String) -> void:
	record_label.text = text


func hide_result() -> void:
	visible = false
