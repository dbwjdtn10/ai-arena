extends CanvasLayer

## 토너먼트 모드 UI - 설정, 진행, 결과 화면

signal tournament_start_requested(strategies: Array)
signal tournament_closed()

var preset_strategies: Array[String] = ["berserker", "mage", "strategist", "tank", "gambler"]
var preset_names_kr: Dictionary = {
	"berserker": "버서커",
	"mage": "마법사",
	"strategist": "전략가",
	"tank": "탱커",
	"gambler": "도박사",
}

# UI 노드 참조 (코드로 생성)
var bg: ColorRect
var main_panel: PanelContainer
var root_vbox: VBoxContainer

# Setup phase
var setup_container: VBoxContainer
var checkboxes: Dictionary = {}  # strategy_name -> CheckBox
var start_tournament_btn: Button

# Progress phase
var progress_container: VBoxContainer
var progress_label: Label
var progress_bar: ProgressBar
var current_match_label: Label
var match_results_scroll: ScrollContainer
var match_results_list: VBoxContainer

# Results phase
var results_container: VBoxContainer
var rankings_scroll: ScrollContainer
var rankings_list: VBoxContainer
var back_button: Button

# Header
var title_label: Label
var close_button: Button


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 어두운 배경
	bg = ColorRect.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.color = Color(0, 0, 0, 0.75)
	add_child(bg)

	# 메인 패널
	main_panel = PanelContainer.new()
	main_panel.anchors_preset = Control.PRESET_FULL_RECT
	main_panel.anchor_right = 1.0
	main_panel.anchor_bottom = 1.0
	main_panel.offset_left = 60
	main_panel.offset_top = 40
	main_panel.offset_right = -60
	main_panel.offset_bottom = -40
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.13, 0.98)
	style.border_color = Color(0.4, 0.35, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	main_panel.add_theme_stylebox_override("panel", style)
	add_child(main_panel)

	root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	main_panel.add_child(root_vbox)

	# --- Header ---
	var header = HBoxContainer.new()
	root_vbox.add_child(header)

	title_label = Label.new()
	title_label.text = "Tournament Mode"
	title_label.add_theme_font_size_override("font_size", 26)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	close_button = Button.new()
	close_button.text = "X"
	close_button.custom_minimum_size = Vector2(36, 36)
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)

	var sep = HSeparator.new()
	root_vbox.add_child(sep)

	# === Setup Container ===
	_build_setup_ui()

	# === Progress Container ===
	_build_progress_ui()

	# === Results Container ===
	_build_results_ui()


func _build_setup_ui() -> void:
	setup_container = VBoxContainer.new()
	setup_container.add_theme_constant_override("separation", 10)
	root_vbox.add_child(setup_container)

	var setup_title = Label.new()
	setup_title.text = "Select strategies for the round-robin tournament:"
	setup_title.add_theme_font_size_override("font_size", 16)
	setup_title.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	setup_container.add_child(setup_title)

	# Checkboxes panel
	var check_panel = PanelContainer.new()
	var check_style = StyleBoxFlat.new()
	check_style.bg_color = Color(0.1, 0.1, 0.16, 0.8)
	check_style.set_border_width_all(1)
	check_style.border_color = Color(0.25, 0.25, 0.35)
	check_style.set_corner_radius_all(6)
	check_style.content_margin_left = 16
	check_style.content_margin_right = 16
	check_style.content_margin_top = 12
	check_style.content_margin_bottom = 12
	check_panel.add_theme_stylebox_override("panel", check_style)
	setup_container.add_child(check_panel)

	var check_vbox = VBoxContainer.new()
	check_vbox.add_theme_constant_override("separation", 8)
	check_panel.add_child(check_vbox)

	for strat in preset_strategies:
		var cb = CheckBox.new()
		var display_name = preset_names_kr.get(strat, strat)
		cb.text = "%s (%s)" % [strat, display_name]
		cb.button_pressed = true
		cb.add_theme_font_size_override("font_size", 15)
		check_vbox.add_child(cb)
		checkboxes[strat] = cb

	# Info label
	var info_label = Label.new()
	info_label.text = "Minimum 3 strategies required. Each pair plays one match."
	info_label.add_theme_font_size_override("font_size", 12)
	info_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	setup_container.add_child(info_label)

	# Start button
	start_tournament_btn = Button.new()
	start_tournament_btn.text = "Start Tournament"
	start_tournament_btn.custom_minimum_size = Vector2(0, 44)
	start_tournament_btn.add_theme_font_size_override("font_size", 18)
	start_tournament_btn.pressed.connect(_on_start_tournament_pressed)
	setup_container.add_child(start_tournament_btn)


func _build_progress_ui() -> void:
	progress_container = VBoxContainer.new()
	progress_container.add_theme_constant_override("separation", 8)
	progress_container.visible = false
	root_vbox.add_child(progress_container)

	# Current match info
	current_match_label = Label.new()
	current_match_label.text = "Preparing..."
	current_match_label.add_theme_font_size_override("font_size", 18)
	current_match_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	current_match_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_container.add_child(current_match_label)

	# Progress bar
	progress_label = Label.new()
	progress_label.text = "Match 0 / 0"
	progress_label.add_theme_font_size_override("font_size", 13)
	progress_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_container.add_child(progress_label)

	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(0, 20)
	progress_bar.min_value = 0
	progress_bar.max_value = 1
	progress_bar.value = 0
	progress_container.add_child(progress_bar)

	# Match results scroll
	var results_title = Label.new()
	results_title.text = "Match Results:"
	results_title.add_theme_font_size_override("font_size", 14)
	results_title.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	progress_container.add_child(results_title)

	match_results_scroll = ScrollContainer.new()
	match_results_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	match_results_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	progress_container.add_child(match_results_scroll)

	match_results_list = VBoxContainer.new()
	match_results_list.add_theme_constant_override("separation", 4)
	match_results_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match_results_scroll.add_child(match_results_list)


func _build_results_ui() -> void:
	results_container = VBoxContainer.new()
	results_container.add_theme_constant_override("separation", 10)
	results_container.visible = false
	root_vbox.add_child(results_container)

	var results_title = Label.new()
	results_title.text = "Tournament Results"
	results_title.add_theme_font_size_override("font_size", 22)
	results_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	results_container.add_child(results_title)

	var sep = HSeparator.new()
	results_container.add_child(sep)

	# Rankings table
	rankings_scroll = ScrollContainer.new()
	rankings_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rankings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	results_container.add_child(rankings_scroll)

	rankings_list = VBoxContainer.new()
	rankings_list.add_theme_constant_override("separation", 4)
	rankings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rankings_scroll.add_child(rankings_list)

	# Back button
	back_button = Button.new()
	back_button.text = "Back to Menu"
	back_button.custom_minimum_size = Vector2(0, 40)
	back_button.add_theme_font_size_override("font_size", 16)
	back_button.pressed.connect(_on_close_pressed)
	results_container.add_child(back_button)


# --- Public methods ---

func show_setup() -> void:
	visible = true
	setup_container.visible = true
	progress_container.visible = false
	results_container.visible = false
	title_label.text = "Tournament Mode"

	# Reset checkboxes
	for strat in checkboxes:
		checkboxes[strat].button_pressed = true

	# Clear previous match results
	for child in match_results_list.get_children():
		child.queue_free()

	# Entrance animation
	main_panel.scale = Vector2(0.85, 0.85)
	main_panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(main_panel, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(main_panel, "modulate:a", 1.0, 0.25)


func show_progress(match_info: String, p1: String, p2: String) -> void:
	setup_container.visible = false
	progress_container.visible = true
	results_container.visible = false
	title_label.text = "Tournament In Progress"

	current_match_label.text = "%s  vs  %s" % [p1, p2]
	progress_label.text = match_info


func update_progress_bar(current: int, total: int) -> void:
	progress_bar.max_value = total
	progress_bar.value = current


func add_match_result(p1: String, p2: String, winner: String) -> void:
	var result_label = Label.new()
	var winner_text: String
	if winner == "P1":
		winner_text = p1 + " wins!"
	elif winner == "P2":
		winner_text = p2 + " wins!"
	else:
		winner_text = "Draw"

	result_label.text = "  %s  vs  %s  ->  %s" % [p1, p2, winner_text]
	result_label.add_theme_font_size_override("font_size", 13)

	if winner == "P1":
		result_label.add_theme_color_override("font_color", Color(0.3, 0.8, 1.0))
	elif winner == "P2":
		result_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.3))
	else:
		result_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.5))

	match_results_list.add_child(result_label)

	# Auto-scroll to bottom
	await get_tree().process_frame
	match_results_scroll.scroll_vertical = int(match_results_scroll.get_v_scroll_bar().max_value)


func show_results(rankings: Array) -> void:
	setup_container.visible = false
	progress_container.visible = false
	results_container.visible = true
	title_label.text = "Tournament Complete!"

	# Clear previous rankings
	for child in rankings_list.get_children():
		child.queue_free()

	# Table header
	var header_row = _create_ranking_row("#", "Strategy", "W", "L", "D", "Pts", true)
	rankings_list.add_child(header_row)

	var header_sep = HSeparator.new()
	rankings_list.add_child(header_sep)

	# Ranking rows
	for i in range(rankings.size()):
		var r = rankings[i]
		var rank_str: String
		if i == 0:
			rank_str = "1st"
		elif i == 1:
			rank_str = "2nd"
		elif i == 2:
			rank_str = "3rd"
		else:
			rank_str = "%dth" % (i + 1)

		var row = _create_ranking_row(
			rank_str,
			r["strategy"],
			str(r["wins"]),
			str(r["losses"]),
			str(r["draws"]),
			str(r["points"]),
			false
		)

		# Highlight top 3
		if i == 0:
			_color_row(row, Color(1.0, 0.85, 0.2))  # Gold
		elif i == 1:
			_color_row(row, Color(0.75, 0.75, 0.8))  # Silver
		elif i == 2:
			_color_row(row, Color(0.8, 0.55, 0.3))  # Bronze

		rankings_list.add_child(row)


func hide_screen() -> void:
	visible = false


# --- Internal ---

func _create_ranking_row(rank: String, name_text: String, wins: String, losses: String, draws: String, points: String, is_header: bool) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var font_size = 13 if is_header else 15
	var font_color = Color(0.6, 0.6, 0.7) if is_header else Color(0.85, 0.85, 0.9)

	# Rank
	var rank_label = Label.new()
	rank_label.text = rank
	rank_label.custom_minimum_size = Vector2(48, 0)
	rank_label.add_theme_font_size_override("font_size", font_size)
	rank_label.add_theme_color_override("font_color", font_color)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(rank_label)

	# Strategy name
	var name_label = Label.new()
	name_label.text = name_text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", font_size)
	name_label.add_theme_color_override("font_color", font_color)
	row.add_child(name_label)

	# Wins
	var wins_label = Label.new()
	wins_label.text = wins
	wins_label.custom_minimum_size = Vector2(40, 0)
	wins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wins_label.add_theme_font_size_override("font_size", font_size)
	wins_label.add_theme_color_override("font_color", font_color)
	row.add_child(wins_label)

	# Losses
	var losses_label = Label.new()
	losses_label.text = losses
	losses_label.custom_minimum_size = Vector2(40, 0)
	losses_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	losses_label.add_theme_font_size_override("font_size", font_size)
	losses_label.add_theme_color_override("font_color", font_color)
	row.add_child(losses_label)

	# Draws
	var draws_label = Label.new()
	draws_label.text = draws
	draws_label.custom_minimum_size = Vector2(40, 0)
	draws_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draws_label.add_theme_font_size_override("font_size", font_size)
	draws_label.add_theme_color_override("font_color", font_color)
	row.add_child(draws_label)

	# Points
	var points_label = Label.new()
	points_label.text = points
	points_label.custom_minimum_size = Vector2(48, 0)
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	points_label.add_theme_font_size_override("font_size", font_size)
	points_label.add_theme_color_override("font_color", font_color)
	row.add_child(points_label)

	return row


func _color_row(row: HBoxContainer, color: Color) -> void:
	for child in row.get_children():
		if child is Label:
			child.add_theme_color_override("font_color", color)


func _on_start_tournament_pressed() -> void:
	var selected: Array[String] = []
	for strat in preset_strategies:
		if checkboxes[strat].button_pressed:
			selected.append(strat)

	if selected.size() < 3:
		# Show warning
		title_label.text = "Select at least 3 strategies!"
		title_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
		get_tree().create_timer(1.5).timeout.connect(func():
			title_label.text = "Tournament Mode"
			title_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		)
		return

	tournament_start_requested.emit(selected)


func _on_close_pressed() -> void:
	hide_screen()
	tournament_closed.emit()
