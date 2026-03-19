extends CanvasLayer

## 전투 HUD - HP/MP 바, 타이머, 코멘터리, 속도 조절

signal speed_changed(new_scale: float)

# --- 노드 참조 (코드로 생성) ---
var top_panel: PanelContainer
var p1_name: Label
var p1_hp_bar: ProgressBar
var p1_hp_label: Label
var p1_mp_bar: ProgressBar
var p1_mp_label: Label
var p1_strategy_label: Label
var p1_action_label: Label

var p2_name: Label
var p2_hp_bar: ProgressBar
var p2_hp_label: Label
var p2_mp_bar: ProgressBar
var p2_mp_label: Label
var p2_strategy_label: Label
var p2_action_label: Label

var timer_label: Label
var commentary_label: Label
var speed_label: Label
var countdown_label: Label

var _commentary_timer: float = 0.0
var _commentary_log: Array[String] = []

# 쿨다운 표시
const SKILL_NAMES: Array[String] = ["fireball", "slash", "dodge", "stun_strike"]
const SKILL_ABBREVS: Array[String] = ["FB", "SL", "DG", "ST"]
const SKILL_COLORS: Array[Color] = [
	Color(1.0, 0.5, 0.0),   # fireball - orange
	Color(0.8, 0.8, 1.0),   # slash - light blue
	Color(0.3, 1.0, 0.3),   # dodge - green
	Color(1.0, 1.0, 0.2),   # stun_strike - yellow
]
const COOLDOWN_DARK: Color = Color(0.25, 0.25, 0.25)

var p1_cd_rects: Array[ColorRect] = []
var p1_cd_labels: Array[Label] = []
var p2_cd_rects: Array[ColorRect] = []
var p2_cd_labels: Array[Label] = []

# 속도 프리셋
var speed_presets: Array[float] = [0.5, 1.0, 2.0, 4.0]
var current_speed_index: int = 1


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	# === 상단 패널 ===
	top_panel = PanelContainer.new()
	top_panel.offset_right = 1024.0
	top_panel.offset_bottom = 80.0
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.1, 0.1, 0.15, 0.9)
	top_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(top_panel)

	var main_vbox = VBoxContainer.new()
	top_panel.add_child(main_vbox)

	# -- 상단 행: P1 정보 | 타이머 | P2 정보 --
	var top_hbox = HBoxContainer.new()
	main_vbox.add_child(top_hbox)

	# P1 정보
	var p1_box = VBoxContainer.new()
	p1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(p1_box)

	var p1_header = HBoxContainer.new()
	p1_box.add_child(p1_header)
	p1_name = Label.new()
	p1_name.text = "P1"
	p1_name.add_theme_color_override("font_color", Color(0.3, 0.5, 1.0))
	p1_name.add_theme_font_size_override("font_size", 16)
	p1_header.add_child(p1_name)
	p1_strategy_label = Label.new()
	p1_strategy_label.text = ""
	p1_strategy_label.add_theme_font_size_override("font_size", 11)
	p1_strategy_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	p1_header.add_child(p1_strategy_label)

	# P1 HP
	var p1_hp_row = HBoxContainer.new()
	p1_box.add_child(p1_hp_row)
	var p1_hp_lbl = Label.new()
	p1_hp_lbl.text = "HP"
	p1_hp_lbl.add_theme_font_size_override("font_size", 11)
	p1_hp_row.add_child(p1_hp_lbl)
	p1_hp_bar = ProgressBar.new()
	p1_hp_bar.max_value = 100.0
	p1_hp_bar.value = 100.0
	p1_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_hp_bar.show_percentage = false
	p1_hp_bar.custom_minimum_size.y = 14
	p1_hp_row.add_child(p1_hp_bar)
	p1_hp_label = Label.new()
	p1_hp_label.text = "100"
	p1_hp_label.add_theme_font_size_override("font_size", 11)
	p1_hp_label.custom_minimum_size.x = 30
	p1_hp_row.add_child(p1_hp_label)

	# P1 MP
	var p1_mp_row = HBoxContainer.new()
	p1_box.add_child(p1_mp_row)
	var p1_mp_lbl = Label.new()
	p1_mp_lbl.text = "MP"
	p1_mp_lbl.add_theme_font_size_override("font_size", 11)
	p1_mp_row.add_child(p1_mp_lbl)
	p1_mp_bar = ProgressBar.new()
	p1_mp_bar.max_value = 100.0
	p1_mp_bar.value = 100.0
	p1_mp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_mp_bar.show_percentage = false
	p1_mp_bar.custom_minimum_size.y = 10
	p1_mp_row.add_child(p1_mp_bar)
	p1_mp_label = Label.new()
	p1_mp_label.text = "80"
	p1_mp_label.add_theme_font_size_override("font_size", 11)
	p1_mp_label.custom_minimum_size.x = 30
	p1_mp_row.add_child(p1_mp_label)

	# P1 액션
	p1_action_label = Label.new()
	p1_action_label.text = ""
	p1_action_label.add_theme_font_size_override("font_size", 10)
	p1_action_label.add_theme_color_override("font_color", Color.YELLOW)
	p1_box.add_child(p1_action_label)

	# P1 쿨다운 패널
	var p1_cd_box = HBoxContainer.new()
	p1_cd_box.add_theme_constant_override("separation", 6)
	p1_box.add_child(p1_cd_box)
	for i in range(SKILL_NAMES.size()):
		var skill_container = VBoxContainer.new()
		skill_container.add_theme_constant_override("separation", 1)
		p1_cd_box.add_child(skill_container)
		var cd_rect = ColorRect.new()
		cd_rect.custom_minimum_size = Vector2(16, 16)
		cd_rect.color = SKILL_COLORS[i]
		skill_container.add_child(cd_rect)
		p1_cd_rects.append(cd_rect)
		var cd_label = Label.new()
		cd_label.text = SKILL_ABBREVS[i]
		cd_label.add_theme_font_size_override("font_size", 8)
		cd_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill_container.add_child(cd_label)
		p1_cd_labels.append(cd_label)

	# 타이머 (중앙)
	var timer_box = VBoxContainer.new()
	timer_box.custom_minimum_size.x = 80
	top_hbox.add_child(timer_box)
	timer_label = Label.new()
	timer_label.text = "0:00"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 24)
	timer_box.add_child(timer_label)
	var vs_label = Label.new()
	vs_label.text = "VS"
	vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_label.add_theme_font_size_override("font_size", 12)
	vs_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	timer_box.add_child(vs_label)

	# P2 정보
	var p2_box = VBoxContainer.new()
	p2_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(p2_box)

	var p2_header = HBoxContainer.new()
	p2_header.alignment = BoxContainer.ALIGNMENT_END
	p2_box.add_child(p2_header)
	p2_strategy_label = Label.new()
	p2_strategy_label.text = ""
	p2_strategy_label.add_theme_font_size_override("font_size", 11)
	p2_strategy_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	p2_header.add_child(p2_strategy_label)
	p2_name = Label.new()
	p2_name.text = "P2"
	p2_name.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	p2_name.add_theme_font_size_override("font_size", 16)
	p2_header.add_child(p2_name)

	# P2 HP
	var p2_hp_row = HBoxContainer.new()
	p2_box.add_child(p2_hp_row)
	p2_hp_label = Label.new()
	p2_hp_label.text = "100"
	p2_hp_label.add_theme_font_size_override("font_size", 11)
	p2_hp_label.custom_minimum_size.x = 30
	p2_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_hp_row.add_child(p2_hp_label)
	p2_hp_bar = ProgressBar.new()
	p2_hp_bar.max_value = 100.0
	p2_hp_bar.value = 100.0
	p2_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_hp_bar.show_percentage = false
	p2_hp_bar.custom_minimum_size.y = 14
	p2_hp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	p2_hp_row.add_child(p2_hp_bar)
	var p2_hp_lbl = Label.new()
	p2_hp_lbl.text = "HP"
	p2_hp_lbl.add_theme_font_size_override("font_size", 11)
	p2_hp_row.add_child(p2_hp_lbl)

	# P2 MP
	var p2_mp_row = HBoxContainer.new()
	p2_box.add_child(p2_mp_row)
	p2_mp_label = Label.new()
	p2_mp_label.text = "80"
	p2_mp_label.add_theme_font_size_override("font_size", 11)
	p2_mp_label.custom_minimum_size.x = 30
	p2_mp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_mp_row.add_child(p2_mp_label)
	p2_mp_bar = ProgressBar.new()
	p2_mp_bar.max_value = 100.0
	p2_mp_bar.value = 100.0
	p2_mp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_mp_bar.show_percentage = false
	p2_mp_bar.custom_minimum_size.y = 10
	p2_mp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	p2_mp_row.add_child(p2_mp_bar)
	var p2_mp_lbl = Label.new()
	p2_mp_lbl.text = "MP"
	p2_mp_lbl.add_theme_font_size_override("font_size", 11)
	p2_mp_row.add_child(p2_mp_lbl)

	# P2 액션
	p2_action_label = Label.new()
	p2_action_label.text = ""
	p2_action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_action_label.add_theme_font_size_override("font_size", 10)
	p2_action_label.add_theme_color_override("font_color", Color.YELLOW)
	p2_box.add_child(p2_action_label)

	# P2 쿨다운 패널
	var p2_cd_box = HBoxContainer.new()
	p2_cd_box.add_theme_constant_override("separation", 6)
	p2_cd_box.alignment = BoxContainer.ALIGNMENT_END
	p2_box.add_child(p2_cd_box)
	for i in range(SKILL_NAMES.size()):
		var skill_container = VBoxContainer.new()
		skill_container.add_theme_constant_override("separation", 1)
		p2_cd_box.add_child(skill_container)
		var cd_rect = ColorRect.new()
		cd_rect.custom_minimum_size = Vector2(16, 16)
		cd_rect.color = SKILL_COLORS[i]
		skill_container.add_child(cd_rect)
		p2_cd_rects.append(cd_rect)
		var cd_label = Label.new()
		cd_label.text = SKILL_ABBREVS[i]
		cd_label.add_theme_font_size_override("font_size", 8)
		cd_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill_container.add_child(cd_label)
		p2_cd_labels.append(cd_label)

	# === 속도 조절 패널 (우측 상단) ===
	var speed_panel = HBoxContainer.new()
	speed_panel.anchors_preset = Control.PRESET_TOP_RIGHT
	speed_panel.anchor_left = 1.0
	speed_panel.anchor_right = 1.0
	speed_panel.offset_left = -200
	speed_panel.offset_top = 84
	speed_panel.offset_right = -10
	speed_panel.offset_bottom = 110
	add_child(speed_panel)

	for spd in speed_presets:
		var btn = Button.new()
		btn.text = "%.1fx" % spd if spd != int(spd) else "%dx" % int(spd)
		btn.custom_minimum_size.x = 42
		var captured_spd = spd
		btn.pressed.connect(func(): _on_speed_pressed(captured_spd))
		speed_panel.add_child(btn)

	speed_label = Label.new()
	speed_label.text = " 1x"
	speed_label.add_theme_font_size_override("font_size", 12)
	speed_panel.add_child(speed_label)

	# === 코멘터리 (하단) ===
	var commentary_panel = PanelContainer.new()
	commentary_panel.anchors_preset = Control.PRESET_BOTTOM_WIDE
	commentary_panel.anchor_top = 1.0
	commentary_panel.anchor_right = 1.0
	commentary_panel.anchor_bottom = 1.0
	commentary_panel.offset_top = -50
	var comm_style = StyleBoxFlat.new()
	comm_style.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	commentary_panel.add_theme_stylebox_override("panel", comm_style)
	add_child(commentary_panel)

	commentary_label = Label.new()
	commentary_label.text = ""
	commentary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	commentary_label.add_theme_font_size_override("font_size", 14)
	commentary_panel.add_child(commentary_label)

	# === 카운트다운 (중앙) ===
	countdown_label = Label.new()
	countdown_label.text = ""
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_label.anchors_preset = Control.PRESET_CENTER
	countdown_label.anchor_left = 0.5
	countdown_label.anchor_top = 0.5
	countdown_label.anchor_right = 0.5
	countdown_label.anchor_bottom = 0.5
	countdown_label.offset_left = -100
	countdown_label.offset_top = -50
	countdown_label.offset_right = 100
	countdown_label.offset_bottom = 50
	countdown_label.add_theme_font_size_override("font_size", 72)
	countdown_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(countdown_label)


func _process(delta: float) -> void:
	if _commentary_timer > 0:
		_commentary_timer -= delta
		if _commentary_timer <= 0:
			commentary_label.text = ""


func _on_speed_pressed(spd: float) -> void:
	speed_label.text = " %.1fx" % spd if spd != int(spd) else " %dx" % int(spd)
	speed_changed.emit(spd)


func update_p1(hp: float, max_hp: float, mp: float, max_mp: float) -> void:
	p1_hp_bar.value = (hp / max_hp) * 100.0
	p1_mp_bar.value = (mp / max_mp) * 100.0
	p1_hp_label.text = str(int(hp))
	p1_mp_label.text = str(int(mp))


func update_p2(hp: float, max_hp: float, mp: float, max_mp: float) -> void:
	p2_hp_bar.value = (hp / max_hp) * 100.0
	p2_mp_bar.value = (mp / max_mp) * 100.0
	p2_hp_label.text = str(int(hp))
	p2_mp_label.text = str(int(mp))


func update_timer(time: float) -> void:
	var minutes = int(time) / 60
	var seconds = int(time) % 60
	timer_label.text = "%d:%02d" % [minutes, seconds]


func update_actions(p1_phase: String, p1_action: String, p2_phase: String, p2_action: String) -> void:
	p1_action_label.text = p1_phase + " > " + p1_action if p1_phase != "" else p1_action
	p2_action_label.text = p2_phase + " > " + p2_action if p2_phase != "" else p2_action


func set_strategy_names(p1_strategy: String, p2_strategy: String) -> void:
	p1_strategy_label.text = "  [%s]" % p1_strategy
	p2_strategy_label.text = "[%s]  " % p2_strategy


func show_commentary(text: String) -> void:
	commentary_label.text = text
	_commentary_timer = 4.0
	_commentary_log.append(text)
	if _commentary_log.size() > 20:
		_commentary_log.pop_front()


func show_countdown(text: String) -> void:
	countdown_label.text = text
	if text != "":
		# 팝 애니메이션
		countdown_label.scale = Vector2(1.5, 1.5)
		var tween = get_tree().create_tween()
		tween.tween_property(countdown_label, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT)


func update_cooldowns(p1_cooldowns: Dictionary, p2_cooldowns: Dictionary) -> void:
	for i in range(SKILL_NAMES.size()):
		var skill = SKILL_NAMES[i]
		# P1
		var p1_cd = p1_cooldowns.get(skill, 0.0)
		if p1_cd <= 0.0:
			p1_cd_rects[i].color = SKILL_COLORS[i]
			p1_cd_labels[i].text = SKILL_ABBREVS[i]
		else:
			p1_cd_rects[i].color = COOLDOWN_DARK
			p1_cd_labels[i].text = "%.1f" % p1_cd
		# P2
		var p2_cd = p2_cooldowns.get(skill, 0.0)
		if p2_cd <= 0.0:
			p2_cd_rects[i].color = SKILL_COLORS[i]
			p2_cd_labels[i].text = SKILL_ABBREVS[i]
		else:
			p2_cd_rects[i].color = COOLDOWN_DARK
			p2_cd_labels[i].text = "%.1f" % p2_cd


func update_speed(scale: float) -> void:
	speed_label.text = " %.1fx" % scale if scale != int(scale) else " %dx" % int(scale)
