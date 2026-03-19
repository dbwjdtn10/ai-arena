extends CanvasLayer

## 도움말/튜토리얼 화면

signal closed()

# UI 노드 참조 (코드로 생성)
var bg: ColorRect
var main_panel: PanelContainer
var title_label: Label
var close_button: Button
var scroll: ScrollContainer
var content_vbox: VBoxContainer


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
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	main_panel.add_theme_stylebox_override("panel", style)
	add_child(main_panel)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	main_panel.add_child(root_vbox)

	# 헤더: 타이틀 + 닫기 버튼
	var header = HBoxContainer.new()
	root_vbox.add_child(header)

	title_label = Label.new()
	title_label.text = "Help / Tutorial"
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
	var sep = HSeparator.new()
	root_vbox.add_child(sep)

	# 스크롤 가능한 컨텐츠
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(scroll)

	content_vbox = VBoxContainer.new()
	content_vbox.add_theme_constant_override("separation", 16)
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_vbox)

	_add_content()


func _add_content() -> void:
	# === 게임 컨셉 ===
	_add_section_title("게임 소개")
	_add_paragraph(
		"AI Arena는 두 플레이어가 각자의 AI 전략을 작성하고,\n" +
		"AI끼리 자동으로 전투하는 것을 관전하는 전략 게임입니다.\n" +
		"직접 조작하지 않고, 전략만으로 승부를 결정합니다!"
	)

	# === 플레이 방법 ===
	_add_section_title("플레이 방법 (How to Play)")
	_add_paragraph(
		"1. 프리셋을 선택하거나 직접 전략을 자연어로 작성합니다.\n" +
		"2. 양쪽 플레이어의 전략이 설정되면 전투 준비 완료!\n" +
		"3. 'FIGHT!' 버튼을 눌러 AI 전투를 관전하세요!\n\n" +
		"전략은 자연어로 입력하면 서버가 행동 트리로 변환합니다.\n" +
		"서버 미연결 시 프리셋 전략을 사용할 수 있습니다."
	)

	# === 사용 가능한 액션 ===
	_add_section_title("사용 가능한 액션 (Available Actions)")
	var actions_text = ""
	actions_text += "1. move_to_enemy - 적에게 접근합니다.\n"
	actions_text += "2. move_away - 적에게서 멀어집니다.\n"
	actions_text += "3. slash - 근접 참격 공격 (MP 소모 적음, 근거리)\n"
	actions_text += "4. stun_strike - 스턴 공격 (상대를 잠시 기절시킴)\n"
	actions_text += "5. cast_fireball - 파이어볼 발사 (원거리 마법 공격)\n"
	actions_text += "6. dodge - 회피 동작 (잠시 무적)\n"
	actions_text += "7. block - 방어 자세 (데미지 감소)\n"
	actions_text += "8. heal - 회복 (HP 회복, MP 소모)\n"
	actions_text += "9. charge_mp - MP 충전 (행동 불가 동안 MP 회복)\n"
	actions_text += "10. dash_attack - 돌진 공격 (빠르게 돌진하며 공격)\n"
	actions_text += "11. counter_stance - 카운터 자세 (적의 공격에 반격)\n"
	actions_text += "12. wait - 대기 (아무것도 하지 않음)"
	_add_paragraph(actions_text)

	# === 사용 가능한 조건 ===
	_add_section_title("사용 가능한 조건 (Available Conditions)")
	var conditions_text = ""
	conditions_text += "- distance_to_enemy: 적과의 거리\n"
	conditions_text += "- my_hp / my_hp_percent: 내 HP (절대값 / 퍼센트)\n"
	conditions_text += "- enemy_hp / enemy_hp_percent: 적 HP\n"
	conditions_text += "- my_mp / my_mp_percent: 내 MP\n"
	conditions_text += "- enemy_mp / enemy_mp_percent: 적 MP\n"
	conditions_text += "- enemy_is_stunned: 적이 기절 상태인지\n"
	conditions_text += "- enemy_is_blocking: 적이 방어 중인지\n"
	conditions_text += "- enemy_is_casting: 적이 시전 중인지\n"
	conditions_text += "- battle_time: 전투 경과 시간\n"
	conditions_text += "\n연산자: ==, !=, <, <=, >, >="
	_add_paragraph(conditions_text)

	# === 전략 작성 팁 ===
	_add_section_title("전략 작성 팁 (Strategy Tips)")
	_add_paragraph(
		"- 여러 상황에 대한 조건분기를 만드세요.\n" +
		"  예: '거리가 멀면 파이어볼, 가까우면 참격'\n\n" +
		"- HP/MP 관리가 중요합니다.\n" +
		"  예: 'MP가 부족하면 충전, HP가 낮으면 회복'\n\n" +
		"- 적의 상태를 활용하세요.\n" +
		"  예: '적이 기절하면 연속 공격, 방어 중이면 대기'\n\n" +
		"- 페이즈(Phase)를 나누어 전략을 구성하세요.\n" +
		"  초반/중반/후반 또는 상황별 전략을 설정할 수 있습니다.\n\n" +
		"- fallback_actions로 기본 행동을 설정하면\n" +
		"  어떤 조건에도 해당하지 않을 때 실행됩니다."
	)

	# === 프리셋 전략 설명 ===
	_add_section_title("프리셋 전략 설명 (Preset Strategies)")
	var presets_text = ""
	presets_text += "버서커 (Berserker)\n"
	presets_text += "  - 공격적인 근접 전투 스타일\n"
	presets_text += "  - 끊임없이 돌진하고 연타 공격\n\n"
	presets_text += "마법사 (Mage)\n"
	presets_text += "  - 원거리 마법 공격 중심\n"
	presets_text += "  - 거리를 유지하며 파이어볼로 견제\n\n"
	presets_text += "전략가 (Strategist)\n"
	presets_text += "  - 상황에 따라 유연하게 대응\n"
	presets_text += "  - 적의 상태를 분석하여 최적의 행동 선택\n\n"
	presets_text += "탱커 (Tank)\n"
	presets_text += "  - 높은 방어력과 생존력\n"
	presets_text += "  - 방어 위주로 버티며 반격\n\n"
	presets_text += "도박사 (Gambler)\n"
	presets_text += "  - 예측 불가능한 랜덤 전략\n"
	presets_text += "  - 운에 따라 강력하거나 취약"
	_add_paragraph(presets_text)


func _add_section_title(text: String) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	content_vbox.add_child(label)

	var sep = HSeparator.new()
	content_vbox.add_child(sep)


func _add_paragraph(text: String) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_child(label)


func show_help() -> void:
	visible = true
	# 입장 애니메이션
	main_panel.scale = Vector2(0.8, 0.8)
	main_panel.modulate.a = 0.0
	var tween = get_tree().create_tween()
	tween.tween_property(main_panel, "scale", Vector2(1, 1), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(main_panel, "modulate:a", 1.0, 0.25)


func _on_close_pressed() -> void:
	visible = false
	closed.emit()
