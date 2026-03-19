extends CanvasLayer

## 설정 메뉴 UI

signal sfx_volume_changed(value: float)
signal bgm_volume_changed(value: float)
signal bgm_toggled(enabled: bool)
signal default_speed_changed(speed: float)
signal max_battle_time_changed(seconds: float)
signal closed()

# UI 노드 참조 (코드로 생성)
var bg: ColorRect
var main_panel: PanelContainer
var title_label: Label
var close_button: Button

var sfx_slider: HSlider
var sfx_value_label: Label
var bgm_slider: HSlider
var bgm_value_label: Label
var bgm_toggle: CheckButton
var speed_option: OptionButton
var time_option: OptionButton

# 설정 값
var settings: Dictionary = {
	"sfx_volume": 70.0,
	"bgm_volume": 50.0,
	"bgm_enabled": true,
	"default_speed": 1.0,
	"max_battle_time": 120.0,
}

var speed_options: Array = [0.5, 1.0, 2.0, 4.0]
var speed_labels: Array = ["0.5x", "1x", "2x", "4x"]
var time_options: Array = [60.0, 120.0, 180.0, 300.0]
var time_labels: Array = ["60s", "120s", "180s", "300s"]

const SETTINGS_PATH = "user://settings.json"


func _ready() -> void:
	visible = false
	_load_settings()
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
	main_panel.anchors_preset = Control.PRESET_CENTER
	main_panel.anchor_left = 0.5
	main_panel.anchor_top = 0.5
	main_panel.anchor_right = 0.5
	main_panel.anchor_bottom = 0.5
	main_panel.offset_left = -250
	main_panel.offset_top = -220
	main_panel.offset_right = 250
	main_panel.offset_bottom = 220
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.98)
	style.border_color = Color(0.35, 0.35, 0.5)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	main_panel.add_theme_stylebox_override("panel", style)
	add_child(main_panel)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	main_panel.add_child(root_vbox)

	# 헤더: 타이틀 + 닫기 버튼
	var header = HBoxContainer.new()
	root_vbox.add_child(header)

	title_label = Label.new()
	title_label.text = "Settings"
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

	# --- SFX Volume ---
	var sfx_row = _create_setting_row("SFX Volume")
	root_vbox.add_child(sfx_row)

	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 1.0
	sfx_slider.value = settings["sfx_volume"]
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_slider.custom_minimum_size = Vector2(200, 0)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	sfx_row.add_child(sfx_slider)

	sfx_value_label = Label.new()
	sfx_value_label.text = "%d%%" % int(settings["sfx_volume"])
	sfx_value_label.custom_minimum_size = Vector2(50, 0)
	sfx_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sfx_value_label.add_theme_font_size_override("font_size", 14)
	sfx_row.add_child(sfx_value_label)

	# --- BGM Volume ---
	var bgm_row = _create_setting_row("BGM Volume")
	root_vbox.add_child(bgm_row)

	bgm_slider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 100.0
	bgm_slider.step = 1.0
	bgm_slider.value = settings["bgm_volume"]
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_slider.custom_minimum_size = Vector2(200, 0)
	bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	bgm_row.add_child(bgm_slider)

	bgm_value_label = Label.new()
	bgm_value_label.text = "%d%%" % int(settings["bgm_volume"])
	bgm_value_label.custom_minimum_size = Vector2(50, 0)
	bgm_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bgm_value_label.add_theme_font_size_override("font_size", 14)
	bgm_row.add_child(bgm_value_label)

	# --- BGM ON/OFF ---
	var bgm_toggle_row = _create_setting_row("BGM ON/OFF")
	root_vbox.add_child(bgm_toggle_row)

	bgm_toggle = CheckButton.new()
	bgm_toggle.button_pressed = settings["bgm_enabled"]
	bgm_toggle.text = "ON" if settings["bgm_enabled"] else "OFF"
	bgm_toggle.toggled.connect(_on_bgm_toggled)
	bgm_toggle_row.add_child(bgm_toggle)

	# --- Default Battle Speed ---
	var speed_row = _create_setting_row("Default Battle Speed")
	root_vbox.add_child(speed_row)

	speed_option = OptionButton.new()
	for i in range(speed_labels.size()):
		speed_option.add_item(speed_labels[i], i)
	var speed_idx = speed_options.find(settings["default_speed"])
	if speed_idx >= 0:
		speed_option.selected = speed_idx
	else:
		speed_option.selected = 1  # default 1x
	speed_option.item_selected.connect(_on_speed_selected)
	speed_row.add_child(speed_option)

	# --- Max Battle Time ---
	var time_row = _create_setting_row("Max Battle Time")
	root_vbox.add_child(time_row)

	time_option = OptionButton.new()
	for i in range(time_labels.size()):
		time_option.add_item(time_labels[i], i)
	var time_idx = time_options.find(settings["max_battle_time"])
	if time_idx >= 0:
		time_option.selected = time_idx
	else:
		time_option.selected = 1  # default 120s
	time_option.item_selected.connect(_on_time_selected)
	time_row.add_child(time_option)


func _create_setting_row(label_text: String) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(160, 0)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	row.add_child(label)

	return row


# --- Signal handlers ---

func _on_sfx_volume_changed(value: float) -> void:
	settings["sfx_volume"] = value
	sfx_value_label.text = "%d%%" % int(value)
	sfx_volume_changed.emit(value)
	_save_settings()


func _on_bgm_volume_changed(value: float) -> void:
	settings["bgm_volume"] = value
	bgm_value_label.text = "%d%%" % int(value)
	bgm_volume_changed.emit(value)
	_save_settings()


func _on_bgm_toggled(pressed: bool) -> void:
	settings["bgm_enabled"] = pressed
	bgm_toggle.text = "ON" if pressed else "OFF"
	bgm_toggled.emit(pressed)
	_save_settings()


func _on_speed_selected(index: int) -> void:
	settings["default_speed"] = speed_options[index]
	default_speed_changed.emit(speed_options[index])
	_save_settings()


func _on_time_selected(index: int) -> void:
	settings["max_battle_time"] = time_options[index]
	max_battle_time_changed.emit(time_options[index])
	_save_settings()


func _on_close_pressed() -> void:
	visible = false
	closed.emit()


func show_settings() -> void:
	visible = true
	# 입장 애니메이션
	main_panel.scale = Vector2(0.8, 0.8)
	main_panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(main_panel, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(main_panel, "modulate:a", 1.0, 0.25)


# --- Save/Load ---

func _save_settings() -> void:
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	var json_str = JSON.stringify(settings, "\t")
	file.store_string(json_str)
	file.close()


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	file.close()
	if err != OK or json.data == null:
		return
	var data = json.data
	if data is Dictionary:
		for key in data:
			if key in settings:
				settings[key] = data[key]
