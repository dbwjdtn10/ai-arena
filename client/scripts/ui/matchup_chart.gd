extends CanvasLayer

## 상성 차트 UI - 전략 간 승률 매트릭스 및 카운터 전략 추천

signal closed()

var win_record: WinRecord

# UI 노드 참조 (코드로 생성)
var bg: ColorRect
var main_panel: PanelContainer
var title_label: Label
var close_button: Button
var grid_scroll: ScrollContainer
var grid_container: GridContainer
var counter_panel: VBoxContainer
var counter_title: Label
var counter_list: VBoxContainer
var no_data_label: Label

var _selected_strategy: String = ""


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 어두운 배경
	bg = ColorRect.new()
	bg.anchors_preset = Control.PRESET_FULL_RECT
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	bg.color = Color(0, 0, 0, 0.7)
	add_child(bg)

	# 메인 패널
	main_panel = PanelContainer.new()
	main_panel.anchors_preset = Control.PRESET_FULL_RECT
	main_panel.anchor_right = 1.0
	main_panel.anchor_bottom = 1.0
	main_panel.offset_left = 40
	main_panel.offset_top = 30
	main_panel.offset_right = -40
	main_panel.offset_bottom = -30
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.98)
	style.border_color = Color(0.35, 0.35, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	main_panel.add_theme_stylebox_override("panel", style)
	add_child(main_panel)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	main_panel.add_child(root_vbox)

	# 헤더: 타이틀 + 닫기 버튼
	var header = HBoxContainer.new()
	root_vbox.add_child(header)

	title_label = Label.new()
	title_label.text = "Strategy Matchup Chart"
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.5))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	close_button = Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(80, 32)
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)

	# 구분선
	var sep1 = HSeparator.new()
	root_vbox.add_child(sep1)

	# 데이터 없음 라벨 (기본 숨김)
	no_data_label = Label.new()
	no_data_label.text = "No battle records yet. Play some battles first!"
	no_data_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no_data_label.add_theme_font_size_override("font_size", 16)
	no_data_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	no_data_label.visible = false
	root_vbox.add_child(no_data_label)

	# 본문: 좌측 차트 + 우측 카운터 패널
	var body_hbox = HBoxContainer.new()
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 12)
	root_vbox.add_child(body_hbox)

	# === 좌측: 매치업 그리드 ===
	var grid_panel = PanelContainer.new()
	grid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_panel.size_flags_stretch_ratio = 2.0
	var grid_style = StyleBoxFlat.new()
	grid_style.bg_color = Color(0.08, 0.08, 0.12, 0.8)
	grid_style.set_border_width_all(1)
	grid_style.border_color = Color(0.3, 0.3, 0.4)
	grid_style.set_corner_radius_all(6)
	grid_style.content_margin_left = 8
	grid_style.content_margin_right = 8
	grid_style.content_margin_top = 8
	grid_style.content_margin_bottom = 8
	grid_panel.add_theme_stylebox_override("panel", grid_style)
	body_hbox.add_child(grid_panel)

	var grid_vbox = VBoxContainer.new()
	grid_vbox.add_theme_constant_override("separation", 6)
	grid_panel.add_child(grid_vbox)

	var grid_title = Label.new()
	grid_title.text = "Win Rate Matrix (Row vs Column)"
	grid_title.add_theme_font_size_override("font_size", 14)
	grid_title.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	grid_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grid_vbox.add_child(grid_title)

	grid_scroll = ScrollContainer.new()
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	grid_vbox.add_child(grid_scroll)

	grid_container = GridContainer.new()
	grid_container.add_theme_constant_override("h_separation", 2)
	grid_container.add_theme_constant_override("v_separation", 2)
	grid_scroll.add_child(grid_container)

	# === 우측: 카운터 전략 패널 ===
	var counter_outer = PanelContainer.new()
	counter_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counter_outer.size_flags_stretch_ratio = 1.0
	var counter_style = StyleBoxFlat.new()
	counter_style.bg_color = Color(0.08, 0.08, 0.12, 0.8)
	counter_style.set_border_width_all(1)
	counter_style.border_color = Color(0.3, 0.3, 0.4)
	counter_style.set_corner_radius_all(6)
	counter_style.content_margin_left = 10
	counter_style.content_margin_right = 10
	counter_style.content_margin_top = 10
	counter_style.content_margin_bottom = 10
	counter_outer.add_theme_stylebox_override("panel", counter_style)
	body_hbox.add_child(counter_outer)

	counter_panel = VBoxContainer.new()
	counter_panel.add_theme_constant_override("separation", 8)
	counter_outer.add_child(counter_panel)

	counter_title = Label.new()
	counter_title.text = "Counter Strategies"
	counter_title.add_theme_font_size_override("font_size", 16)
	counter_title.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	counter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter_panel.add_child(counter_title)

	var sep2 = HSeparator.new()
	counter_panel.add_child(sep2)

	var hint_label = Label.new()
	hint_label.text = "Click a strategy name in the chart\nto see its counter strategies."
	hint_label.add_theme_font_size_override("font_size", 12)
	hint_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	counter_panel.add_child(hint_label)

	var counter_scroll = ScrollContainer.new()
	counter_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	counter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	counter_panel.add_child(counter_scroll)

	counter_list = VBoxContainer.new()
	counter_list.add_theme_constant_override("separation", 4)
	counter_scroll.add_child(counter_list)


func show_chart(record: WinRecord) -> void:
	win_record = record
	visible = true
	_selected_strategy = ""
	_refresh_grid()
	_clear_counter_list()

	# 입장 애니메이션
	main_panel.scale = Vector2(0.8, 0.8)
	main_panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(main_panel, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(main_panel, "modulate:a", 1.0, 0.25)


func hide_chart() -> void:
	visible = false


func _on_close_pressed() -> void:
	hide_chart()
	closed.emit()


func _refresh_grid() -> void:
	# 기존 그리드 클리어
	for child in grid_container.get_children():
		child.queue_free()

	if win_record == null:
		no_data_label.visible = true
		return

	var strategies = win_record.get_all_strategies()
	if strategies.is_empty():
		no_data_label.visible = true
		return

	no_data_label.visible = false
	strategies.sort()

	# 그리드 열 수 = 전략 수 + 1 (헤더 열)
	var col_count = strategies.size() + 1
	grid_container.columns = col_count

	# 좌상단 빈 셀
	var corner = _create_cell_label("VS", Color(0.5, 0.5, 0.6), true)
	grid_container.add_child(corner)

	# 상단 헤더 (열 전략 이름)
	for strat in strategies:
		var header_btn = _create_strategy_button(strat)
		grid_container.add_child(header_btn)

	# 행별 데이터
	for row_strat in strategies:
		# 행 헤더
		var row_btn = _create_strategy_button(row_strat)
		grid_container.add_child(row_btn)

		# 각 매치업 셀
		for col_strat in strategies:
			if row_strat == col_strat:
				var self_cell = _create_cell_label("-", Color(0.4, 0.4, 0.4), false)
				grid_container.add_child(self_cell)
			else:
				var winrate = _get_winrate_for(row_strat, col_strat)
				var cell = _create_winrate_cell(winrate)
				grid_container.add_child(cell)


func _get_winrate_for(attacker: String, defender: String) -> float:
	## attacker가 defender를 상대로 한 승률을 반환
	var matchup = win_record.get_matchup(attacker, defender)
	if matchup.is_empty():
		return -1.0  # 데이터 없음

	var p1 = matchup.get("p1", "")
	var total = matchup["p1_wins"] + matchup["p2_wins"] + matchup["draws"]
	if total == 0:
		return -1.0

	if p1 == attacker:
		return float(matchup["p1_wins"]) / total * 100.0
	else:
		return float(matchup["p2_wins"]) / total * 100.0


func _create_cell_label(text: String, color: Color, is_header: bool) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(72, 32)
	var cell_style = StyleBoxFlat.new()
	cell_style.bg_color = Color(0.15, 0.15, 0.2) if is_header else Color(0.12, 0.12, 0.16)
	cell_style.set_corner_radius_all(3)
	panel.add_theme_stylebox_override("panel", cell_style)

	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", color)
	panel.add_child(label)
	return panel


func _create_strategy_button(strat_name: String) -> Button:
	var btn = Button.new()
	btn.text = strat_name
	btn.custom_minimum_size = Vector2(72, 32)
	btn.add_theme_font_size_override("font_size", 11)
	var captured_name = strat_name
	btn.pressed.connect(func(): _on_strategy_clicked(captured_name))

	# 선택된 전략 하이라이트
	if strat_name == _selected_strategy:
		btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	return btn


func _create_winrate_cell(winrate: float) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(72, 32)

	var cell_style = StyleBoxFlat.new()
	cell_style.set_corner_radius_all(3)

	var label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)

	if winrate < 0:
		# 데이터 없음
		cell_style.bg_color = Color(0.12, 0.12, 0.16)
		label.text = "N/A"
		label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
	else:
		label.text = "%.0f%%" % winrate
		if winrate > 60.0:
			# 높은 승률: 녹색
			cell_style.bg_color = Color(0.1, 0.3, 0.1, 0.9)
			label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
		elif winrate >= 40.0:
			# 중간 승률: 노란색
			cell_style.bg_color = Color(0.3, 0.28, 0.08, 0.9)
			label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.4))
		else:
			# 낮은 승률: 빨간색
			cell_style.bg_color = Color(0.3, 0.08, 0.08, 0.9)
			label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))

	panel.add_theme_stylebox_override("panel", cell_style)
	panel.add_child(label)
	return panel


func _on_strategy_clicked(strategy_name: String) -> void:
	_selected_strategy = strategy_name
	_refresh_grid()
	_show_counters(strategy_name)


func _clear_counter_list() -> void:
	for child in counter_list.get_children():
		child.queue_free()


func _show_counters(strategy_name: String) -> void:
	_clear_counter_list()

	counter_title.text = "Counter: %s" % strategy_name

	if win_record == null:
		return

	var counters = win_record.get_counter_strategies(strategy_name)

	if counters.is_empty():
		var empty_label = Label.new()
		empty_label.text = "No matchup data for this strategy."
		empty_label.add_theme_font_size_override("font_size", 12)
		empty_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		counter_list.add_child(empty_label)
		return

	# 헤더
	var header_hbox = HBoxContainer.new()
	counter_list.add_child(header_hbox)

	var rank_header = Label.new()
	rank_header.text = "#"
	rank_header.custom_minimum_size.x = 24
	rank_header.add_theme_font_size_override("font_size", 11)
	rank_header.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	header_hbox.add_child(rank_header)

	var name_header = Label.new()
	name_header.text = "Strategy"
	name_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_header.add_theme_font_size_override("font_size", 11)
	name_header.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	header_hbox.add_child(name_header)

	var wr_header = Label.new()
	wr_header.text = "Win%"
	wr_header.custom_minimum_size.x = 50
	wr_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wr_header.add_theme_font_size_override("font_size", 11)
	wr_header.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	header_hbox.add_child(wr_header)

	var games_header = Label.new()
	games_header.text = "Games"
	games_header.custom_minimum_size.x = 44
	games_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	games_header.add_theme_font_size_override("font_size", 11)
	games_header.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	header_hbox.add_child(games_header)

	var header_sep = HSeparator.new()
	counter_list.add_child(header_sep)

	# 카운터 목록
	for i in range(counters.size()):
		var counter = counters[i]
		var row = HBoxContainer.new()
		counter_list.add_child(row)

		# 순위
		var rank_label = Label.new()
		rank_label.text = str(i + 1)
		rank_label.custom_minimum_size.x = 24
		rank_label.add_theme_font_size_override("font_size", 12)
		row.add_child(rank_label)

		# 전략 이름
		var name_label = Label.new()
		name_label.text = counter["strategy"]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 12)
		row.add_child(name_label)

		# 승률
		var wr_label = Label.new()
		wr_label.text = "%.1f%%" % counter["winrate"]
		wr_label.custom_minimum_size.x = 50
		wr_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		wr_label.add_theme_font_size_override("font_size", 12)
		row.add_child(wr_label)

		# 승률 색상
		if counter["winrate"] > 60.0:
			wr_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
			name_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
		elif counter["winrate"] >= 40.0:
			wr_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.4))
			name_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.4))
		else:
			wr_label.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
			name_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))

		# 게임 수
		var games_label = Label.new()
		games_label.text = str(counter["games"])
		games_label.custom_minimum_size.x = 44
		games_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		games_label.add_theme_font_size_override("font_size", 11)
		games_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
		row.add_child(games_label)

		# 1위 표시
		if i == 0 and counter["winrate"] > 50.0:
			rank_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			rank_label.text = "★"
