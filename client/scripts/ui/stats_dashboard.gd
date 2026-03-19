extends CanvasLayer

## 전투 상세 통계 대시보드

signal closed()

var bg: ColorRect
var main_panel: PanelContainer
var close_button: Button
var event_log_container: VBoxContainer

func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 어두운 오버레이 배경
	bg = ColorRect.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.color = Color(0, 0, 0, 0.7)
	add_child(bg)

	# 메인 패널
	main_panel = PanelContainer.new()
	main_panel.anchors_preset = Control.PRESET_CENTER
	main_panel.anchor_left = 0.5
	main_panel.anchor_top = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left = -340
	main_panel.offset_top = -260
	main_panel.offset_right = 340
	main_panel.offset_bottom = 260
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.95)
	style.border_color = Color(0.4, 0.4, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	main_panel.add_theme_stylebox_override("panel", style)
	add_child(main_panel)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	main_panel.add_child(root_vbox)

	# 타이틀
	var title = Label.new()
	title.text = "BATTLE STATISTICS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color.GOLD)
	root_vbox.add_child(title)

	var sep1 = HSeparator.new()
	root_vbox.add_child(sep1)

	# 두 열 (P1 | P2)
	var columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(columns)

	# P1 열 (placeholder, filled in show_stats)
	var p1_col = VBoxContainer.new()
	p1_col.name = "P1Column"
	p1_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(p1_col)

	# 구분선
	var vsep = VSeparator.new()
	columns.add_child(vsep)

	# P2 열
	var p2_col = VBoxContainer.new()
	p2_col.name = "P2Column"
	p2_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(p2_col)

	var sep2 = HSeparator.new()
	root_vbox.add_child(sep2)

	# 이벤트 로그 제목
	var log_title = Label.new()
	log_title.text = "Battle Timeline"
	log_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	log_title.add_theme_font_size_override("font_size", 14)
	log_title.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	root_vbox.add_child(log_title)

	# 스크롤 가능한 이벤트 로그
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 140)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	event_log_container = VBoxContainer.new()
	event_log_container.name = "EventLog"
	event_log_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(event_log_container)

	# 닫기 버튼
	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_child(btn_row)

	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(120, 35)
	close_button.pressed.connect(_on_close_pressed)
	btn_row.add_child(close_button)


func show_stats(battle_stats: BattleStats, p1_name: String, p2_name: String) -> void:
	visible = true

	var columns = main_panel.get_child(0).get_child(2)  # root_vbox -> columns (index 2 after title + sep)
	var p1_col: VBoxContainer = columns.get_node("P1Column")
	var p2_col: VBoxContainer = columns.get_node("P2Column")

	# 기존 내용 제거
	_clear_children(p1_col)
	_clear_children(p2_col)
	_clear_children(event_log_container)

	# P1 통계 채우기
	_fill_player_column(p1_col, p1_name, battle_stats.p1_stats, Color(0.3, 0.5, 1.0))

	# P2 통계 채우기
	_fill_player_column(p2_col, p2_name, battle_stats.p2_stats, Color(1.0, 0.3, 0.3))

	# 이벤트 로그 채우기
	var events = battle_stats.get_event_log()
	if events.is_empty():
		var no_events = Label.new()
		no_events.text = "(No events recorded)"
		no_events.add_theme_font_size_override("font_size", 11)
		no_events.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		event_log_container.add_child(no_events)
	else:
		for event in events:
			var line = Label.new()
			line.text = battle_stats.get_event_text(event)
			line.add_theme_font_size_override("font_size", 11)
			# 이벤트 타입별 색상
			match event.get("type", ""):
				"hit":
					line.add_theme_color_override("font_color", Color(1.0, 0.6, 0.6))
				"stun":
					line.add_theme_color_override("font_color", Color(1.0, 1.0, 0.4))
				"ko":
					line.add_theme_color_override("font_color", Color(1.0, 0.85, 0.0))
				_:
					line.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
			event_log_container.add_child(line)

	# 입장 애니메이션
	main_panel.scale = Vector2(0.8, 0.8)
	main_panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(main_panel, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(main_panel, "modulate:a", 1.0, 0.2)


func hide_stats() -> void:
	visible = false


func _fill_player_column(col: VBoxContainer, player_name: String, pstats: Dictionary, color: Color) -> void:
	# 이름
	var name_label = Label.new()
	name_label.text = player_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", color)
	col.add_child(name_label)

	# 데미지
	_add_stat_line(col, "Damage Dealt: %.0f" % pstats.get("damage_dealt", 0.0))
	_add_stat_line(col, "Damage Received: %.0f" % pstats.get("damage_received", 0.0))

	# 명중
	var landed = pstats.get("hits_landed", 0)
	var missed = pstats.get("hits_missed", 0)
	var total_shots = landed + missed
	var accuracy_str = ""
	if total_shots > 0:
		accuracy_str = " (%.0f%%)" % (float(landed) / total_shots * 100.0)
	_add_stat_line(col, "Hits: %d / %d%s" % [landed, total_shots, accuracy_str])

	# 스킬 사용 횟수
	var sep = HSeparator.new()
	col.add_child(sep)

	var skills_title = Label.new()
	skills_title.text = "Skills Used"
	skills_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skills_title.add_theme_font_size_override("font_size", 12)
	skills_title.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	col.add_child(skills_title)

	var skills = pstats.get("skills_used", {})
	for skill_name in skills:
		_add_stat_line(col, "  %s: %d" % [skill_name, skills[skill_name]])


func _add_stat_line(parent: VBoxContainer, text: String) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	parent.add_child(lbl)


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _on_close_pressed() -> void:
	hide_stats()
	closed.emit()
