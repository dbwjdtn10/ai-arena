extends Control

## 전략 입력 UI

signal strategy_submitted(player: String, strategy_text: String)
signal preset_selected(player: String, preset_name: String)
signal battle_requested()
signal matchup_chart_requested()
signal tournament_requested()
signal strategy_imported(player: String, tree: Dictionary)
signal settings_requested()
signal help_requested()

@onready var p1_input: TextEdit = $VBox/InputPanel/HBox/P1Panel/P1Input
@onready var p2_input: TextEdit = $VBox/InputPanel/HBox/P2Panel/P2Input
@onready var p1_preset: OptionButton = $VBox/InputPanel/HBox/P1Panel/P1Preset
@onready var p2_preset: OptionButton = $VBox/InputPanel/HBox/P2Panel/P2Preset
@onready var start_button: Button = $VBox/StartButton
@onready var status_label: Label = $VBox/StatusLabel

var presets = ["custom", "berserker", "mage", "strategist", "tank", "gambler"]
var preset_names_kr = ["직접 입력", "버서커", "마법사", "전략가", "탱커", "도박사"]

var matchup_button: Button
var tournament_button: Button
var settings_button: Button
var help_button: Button
var p1_import_export_hbox: HBoxContainer
var p2_import_export_hbox: HBoxContainer
var _win_record: WinRecord = null

# 마지막 사용된 전략 트리 (Export용)
var _last_p1_tree: Dictionary = {}
var _last_p2_tree: Dictionary = {}


func _ready() -> void:
	# 프리셋 옵션 추가
	for i in range(presets.size()):
		p1_preset.add_item(preset_names_kr[i], i)
		p2_preset.add_item(preset_names_kr[i], i)

	p1_preset.selected = 0
	p2_preset.selected = 0

	p1_input.placeholder_text = "P1 전략을 자연어로 입력하세요...\n예: 원거리에서 마법으로 견제하다가, 상대 MP가 낮아지면 돌진"
	p2_input.placeholder_text = "P2 전략을 자연어로 입력하세요...\n예: 풀 어그로 근접 러시, 스턴 넣고 연타"

	start_button.pressed.connect(_on_start_pressed)
	p1_preset.item_selected.connect(_on_p1_preset_selected)
	p2_preset.item_selected.connect(_on_p2_preset_selected)

	# 상성 차트 버튼 추가 (StartButton 아래)
	matchup_button = Button.new()
	matchup_button.text = "View Matchup Chart"
	matchup_button.custom_minimum_size = Vector2(0, 35)
	matchup_button.pressed.connect(_on_matchup_chart_pressed)
	start_button.get_parent().add_child(matchup_button)
	# StartButton 뒤로 이동 (StatusLabel 앞)
	start_button.get_parent().move_child(matchup_button, start_button.get_index() + 1)

	# 토너먼트 모드 버튼 추가 (matchup_button 아래)
	tournament_button = Button.new()
	tournament_button.text = "Tournament Mode"
	tournament_button.custom_minimum_size = Vector2(0, 35)
	tournament_button.pressed.connect(_on_tournament_pressed)
	start_button.get_parent().add_child(tournament_button)
	start_button.get_parent().move_child(tournament_button, matchup_button.get_index() + 1)

	# P1 Import/Export 버튼 (프리셋 셀렉터 아래)
	p1_import_export_hbox = HBoxContainer.new()
	p1_import_export_hbox.add_theme_constant_override("separation", 6)
	var p1_panel = p1_preset.get_parent()
	p1_panel.add_child(p1_import_export_hbox)
	p1_panel.move_child(p1_import_export_hbox, p1_preset.get_index() + 1)

	var p1_import_btn = Button.new()
	p1_import_btn.text = "Import"
	p1_import_btn.custom_minimum_size = Vector2(0, 28)
	p1_import_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_import_btn.pressed.connect(_on_p1_import)
	p1_import_export_hbox.add_child(p1_import_btn)

	var p1_export_btn = Button.new()
	p1_export_btn.text = "Export"
	p1_export_btn.custom_minimum_size = Vector2(0, 28)
	p1_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_export_btn.pressed.connect(_on_p1_export)
	p1_import_export_hbox.add_child(p1_export_btn)

	# P2 Import/Export 버튼 (프리셋 셀렉터 아래)
	p2_import_export_hbox = HBoxContainer.new()
	p2_import_export_hbox.add_theme_constant_override("separation", 6)
	var p2_panel = p2_preset.get_parent()
	p2_panel.add_child(p2_import_export_hbox)
	p2_panel.move_child(p2_import_export_hbox, p2_preset.get_index() + 1)

	var p2_import_btn = Button.new()
	p2_import_btn.text = "Import"
	p2_import_btn.custom_minimum_size = Vector2(0, 28)
	p2_import_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_import_btn.pressed.connect(_on_p2_import)
	p2_import_export_hbox.add_child(p2_import_btn)

	var p2_export_btn = Button.new()
	p2_export_btn.text = "Export"
	p2_export_btn.custom_minimum_size = Vector2(0, 28)
	p2_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_export_btn.pressed.connect(_on_p2_export)
	p2_import_export_hbox.add_child(p2_export_btn)

	# Settings & Help 버튼 (하단)
	var bottom_hbox = HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 10)
	bottom_hbox.alignment = BoxContainer.ALIGNMENT_END
	start_button.get_parent().add_child(bottom_hbox)

	settings_button = Button.new()
	settings_button.text = "Settings"
	settings_button.custom_minimum_size = Vector2(0, 30)
	settings_button.pressed.connect(_on_settings_pressed)
	bottom_hbox.add_child(settings_button)

	help_button = Button.new()
	help_button.text = "? Help"
	help_button.custom_minimum_size = Vector2(0, 30)
	help_button.pressed.connect(_on_help_pressed)
	bottom_hbox.add_child(help_button)


func _on_start_pressed() -> void:
	# P1 전략 처리
	if p1_preset.selected == 0:
		var text = p1_input.text.strip_edges()
		if text.is_empty():
			status_label.text = "P1 전략을 입력해주세요!"
			return
		strategy_submitted.emit("p1", text)
	else:
		preset_selected.emit("p1", presets[p1_preset.selected])

	# P2 전략 처리
	if p2_preset.selected == 0:
		var text = p2_input.text.strip_edges()
		if text.is_empty():
			status_label.text = "P2 전략을 입력해주세요!"
			return
		strategy_submitted.emit("p2", text)
	else:
		preset_selected.emit("p2", presets[p2_preset.selected])

	battle_requested.emit()


func _on_p1_preset_selected(index: int) -> void:
	p1_input.editable = (index == 0)
	if index > 0:
		p1_input.text = "[프리셋: " + preset_names_kr[index] + "]"


func _on_p2_preset_selected(index: int) -> void:
	p2_input.editable = (index == 0)
	if index > 0:
		p2_input.text = "[프리셋: " + preset_names_kr[index] + "]"


func set_status(text: String) -> void:
	status_label.text = text


func set_enabled(enabled: bool) -> void:
	start_button.disabled = not enabled
	p1_input.editable = enabled and p1_preset.selected == 0
	p2_input.editable = enabled and p2_preset.selected == 0


func _on_matchup_chart_pressed() -> void:
	matchup_chart_requested.emit()


func _on_tournament_pressed() -> void:
	tournament_requested.emit()


func set_win_records(win_record: WinRecord) -> void:
	_win_record = win_record
	_update_preset_winrates()


func _update_preset_winrates() -> void:
	if _win_record == null:
		return
	# 프리셋 옵션에 승률 표시 업데이트
	for option_btn in [p1_preset, p2_preset]:
		for i in range(presets.size()):
			if i == 0:
				option_btn.set_item_text(i, preset_names_kr[i])
			else:
				var winrate = _win_record.get_strategy_winrate(presets[i])
				var record = _win_record.get_strategy_record(presets[i])
				var total = record["wins"] + record["losses"] + record["draws"]
				if total > 0:
					option_btn.set_item_text(i, "%s (%.0f%% - %dG)" % [preset_names_kr[i], winrate, total])
				else:
					option_btn.set_item_text(i, preset_names_kr[i])


# --- Import/Export ---

func set_last_strategy(player: String, tree: Dictionary) -> void:
	if player == "p1":
		_last_p1_tree = tree
	else:
		_last_p2_tree = tree


func _on_p1_import() -> void:
	_import_strategy("p1")


func _on_p2_import() -> void:
	_import_strategy("p2")


func _on_p1_export() -> void:
	_export_strategy("p1")


func _on_p2_export() -> void:
	_export_strategy("p2")


func _import_strategy(player: String) -> void:
	var clipboard_text = DisplayServer.clipboard_get()
	if clipboard_text.strip_edges().is_empty():
		status_label.text = "Clipboard is empty!"
		return

	var json = JSON.new()
	var err = json.parse(clipboard_text)
	if err != OK or json.data == null or not (json.data is Dictionary):
		status_label.text = "Invalid JSON in clipboard!"
		return

	var tree = json.data as Dictionary
	# 기본 유효성 검사: phases 또는 fallback_actions 가 있는지
	if not tree.has("phases") and not tree.has("fallback_actions"):
		status_label.text = "Invalid strategy format! (missing phases/fallback_actions)"
		return

	set_last_strategy(player, tree)
	status_label.text = player.to_upper() + " strategy imported from clipboard!"
	strategy_imported.emit(player, tree)


func _export_strategy(player: String) -> void:
	var tree = _last_p1_tree if player == "p1" else _last_p2_tree
	if tree.is_empty():
		status_label.text = player.to_upper() + " has no compiled strategy to export!"
		return

	var json_str = JSON.stringify(tree, "\t")
	DisplayServer.clipboard_set(json_str)
	status_label.text = player.to_upper() + " strategy copied to clipboard!"


# --- Settings & Help ---

func _on_settings_pressed() -> void:
	settings_requested.emit()


func _on_help_pressed() -> void:
	help_requested.emit()
