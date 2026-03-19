extends Node

## 메인 게임 컨트롤러
## 전략 입력 → 카운트다운 → 전투 → 결과의 전체 흐름 관리

enum GameState { STRATEGY_INPUT, BATTLE, RESULT }

var game_state: GameState = GameState.STRATEGY_INPUT

# 노드 참조
var arena: Node2D
var fighter_p1: Fighter
var fighter_p2: Fighter
var battle_manager: BattleManager
var ws_client: WSClient
var battle_hud: CanvasLayer
var strategy_input: Control
var result_screen: CanvasLayer
var sound_manager: SoundManager
var bgm: BGMGenerator
var matchup_chart: CanvasLayer
var stats_dashboard: CanvasLayer
var tournament_screen: CanvasLayer
var settings_menu: CanvasLayer
var help_screen: CanvasLayer

# 토너먼트 시스템
var tournament: Tournament

# 전적 시스템
var win_record: WinRecord

# 전략 준비 상태
var p1_strategy_ready: bool = false
var p2_strategy_ready: bool = false
var pending_p1_tree: Dictionary = {}
var pending_p2_tree: Dictionary = {}
var p1_strategy_name: String = "custom"
var p2_strategy_name: String = "custom"

# HTTP 전략 컴파일
var http_p1: HTTPRequest
var http_p2: HTTPRequest
var _server_url: String = "http://localhost:8001"

# WebSocket 상태 전송 타이머
var _ws_state_timer: float = 0.0
var _ws_state_interval: float = 1.0

# 스크린 쉐이크
var _shake_amount: float = 0.0
var _shake_decay: float = 8.0

# 리플레이용 마지막 결과 저장
var _last_winner: String = ""
var _last_reason: String = ""
var _last_stats: Dictionary = {}
var _last_record_text: String = ""


func _ready() -> void:
	win_record = WinRecord.new()
	_create_scene()
	_connect_signals()
	_show_strategy_input()
	# 서버 자동 연결
	ws_client.connect_to_server()


func _create_scene() -> void:
	# 아레나
	arena = preload("res://scenes/arena.tscn").instantiate()
	add_child(arena)

	# 파이터 생성
	fighter_p1 = Fighter.new()
	fighter_p1.player_id = "p1"
	fighter_p1.fighter_color = Color(0.3, 0.5, 1.0)
	fighter_p1.position = Vector2(200, 384)
	arena.get_node("Fighters").add_child(fighter_p1)

	fighter_p2 = Fighter.new()
	fighter_p2.player_id = "p2"
	fighter_p2.fighter_color = Color(1.0, 0.3, 0.3)
	fighter_p2.position = Vector2(824, 384)
	arena.get_node("Fighters").add_child(fighter_p2)

	fighter_p1.opponent = fighter_p2
	fighter_p2.opponent = fighter_p1

	# 배틀 매니저
	battle_manager = BattleManager.new()
	battle_manager.name = "BattleManager"
	add_child(battle_manager)
	battle_manager.setup(fighter_p1, fighter_p2)

	# WebSocket 클라이언트
	ws_client = WSClient.new()
	ws_client.name = "WSClient"
	add_child(ws_client)

	# HTTP 전략 컴파일 요청용
	http_p1 = HTTPRequest.new()
	http_p1.name = "HTTPRequestP1"
	http_p1.timeout = 30.0
	add_child(http_p1)
	http_p1.request_completed.connect(_on_http_p1_completed)

	http_p2 = HTTPRequest.new()
	http_p2.name = "HTTPRequestP2"
	http_p2.timeout = 30.0
	add_child(http_p2)
	http_p2.request_completed.connect(_on_http_p2_completed)

	# 전투 HUD
	battle_hud = preload("res://scenes/ui/battle_hud.tscn").instantiate()
	add_child(battle_hud)
	battle_hud.visible = false

	# 전략 입력 UI
	strategy_input = preload("res://scenes/ui/strategy_input.tscn").instantiate()
	add_child(strategy_input)

	# 결과 화면
	result_screen = preload("res://scenes/ui/result.tscn").instantiate()
	add_child(result_screen)

	# 사운드 매니저
	sound_manager = SoundManager.new()
	sound_manager.name = "SoundManager"
	add_child(sound_manager)

	# BGM 생성기
	bgm = BGMGenerator.new()
	bgm.name = "BGM"
	add_child(bgm)

	# 매치업 차트
	matchup_chart = preload("res://scenes/ui/matchup_chart.tscn").instantiate()
	add_child(matchup_chart)

	# 통계 대시보드
	stats_dashboard = preload("res://scenes/ui/stats_dashboard.tscn").instantiate()
	add_child(stats_dashboard)

	# 토너먼트 화면
	tournament_screen = preload("res://scenes/ui/tournament.tscn").instantiate()
	add_child(tournament_screen)

	# 설정 메뉴
	settings_menu = preload("res://scenes/ui/settings.tscn").instantiate()
	add_child(settings_menu)

	# 도움말 화면
	help_screen = preload("res://scenes/ui/help.tscn").instantiate()
	add_child(help_screen)

	# 전적 정보를 전략 입력 UI에 전달
	strategy_input.set_win_records(win_record)


func _connect_signals() -> void:
	# 전략 입력
	strategy_input.strategy_submitted.connect(_on_strategy_submitted)
	strategy_input.preset_selected.connect(_on_preset_selected)
	strategy_input.battle_requested.connect(_on_battle_requested)
	strategy_input.matchup_chart_requested.connect(_on_matchup_chart_requested)
	strategy_input.tournament_requested.connect(_on_tournament_requested)
	strategy_input.strategy_imported.connect(_on_strategy_imported)
	strategy_input.settings_requested.connect(_on_settings_requested)
	strategy_input.help_requested.connect(_on_help_requested)

	# 설정 메뉴
	settings_menu.sfx_volume_changed.connect(_on_sfx_volume_changed)
	settings_menu.bgm_volume_changed.connect(_on_bgm_volume_changed)
	settings_menu.bgm_toggled.connect(_on_bgm_toggled)
	settings_menu.default_speed_changed.connect(_on_default_speed_changed)
	settings_menu.max_battle_time_changed.connect(_on_max_battle_time_changed)

	# 도움말
	help_screen.closed.connect(_on_help_closed)

	# 토너먼트
	tournament_screen.tournament_start_requested.connect(_on_tournament_start)
	tournament_screen.tournament_closed.connect(_on_tournament_closed)

	# WebSocket
	ws_client.connected.connect(_on_ws_connected)
	ws_client.disconnected.connect(_on_ws_disconnected)
	ws_client.strategy_compiled.connect(_on_strategy_compiled)
	ws_client.strategy_error.connect(_on_strategy_error)
	ws_client.commentary_received.connect(_on_commentary_received)

	# 배틀
	battle_manager.battle_started.connect(_on_battle_started)
	battle_manager.battle_ended.connect(_on_battle_ended)
	battle_manager.battle_tick.connect(_on_battle_tick)
	battle_manager.countdown_tick.connect(_on_countdown_tick)
	battle_manager.hit_landed.connect(_on_hit_landed)

	# 결과 화면
	result_screen.rematch_requested.connect(_on_rematch)
	result_screen.replay_requested.connect(_on_replay)
	result_screen.new_strategy_requested.connect(_on_new_strategy)
	result_screen.stats_requested.connect(_on_stats_requested)

	# 통계 대시보드
	stats_dashboard.closed.connect(_on_stats_dashboard_closed)

	# 리플레이
	battle_manager.replay_system.replay_finished.connect(_on_replay_finished)

	# 파이터 스킬 사운드
	fighter_p1.skill_executed.connect(_on_skill_executed)
	fighter_p2.skill_executed.connect(_on_skill_executed)

	# HUD 속도 조절
	battle_hud.speed_changed.connect(_on_speed_changed)


func _process(_delta: float) -> void:
	# 스크린 쉐이크
	if _shake_amount > 0.1:
		arena.position = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
		_shake_amount = lerp(_shake_amount, 0.0, _shake_decay * _delta)
	else:
		arena.position = Vector2.ZERO
		_shake_amount = 0.0

	if game_state == GameState.BATTLE and ws_client.is_connected_to_server():
		_ws_state_timer -= _delta
		if _ws_state_timer <= 0:
			_ws_state_timer = _ws_state_interval
			ws_client.send_battle_state(
				fighter_p1.get_state_dict(),
				fighter_p2.get_state_dict(),
				battle_manager.battle_time,
			)


# --- 전략 입력 ---

func _show_strategy_input() -> void:
	game_state = GameState.STRATEGY_INPUT
	strategy_input.visible = true
	battle_hud.visible = false
	arena.visible = false
	p1_strategy_ready = false
	p2_strategy_ready = false


func _on_strategy_submitted(player: String, text: String) -> void:
	strategy_input.set_status("전략 컴파일 중... (AI 변환)")
	strategy_input.set_enabled(false)

	if player == "p1":
		p1_strategy_name = "custom"
	else:
		p2_strategy_name = "custom"

	# HTTP POST로 전략 컴파일 요청
	var body = JSON.stringify({"player": player, "strategy_text": text})
	var headers = PackedStringArray(["Content-Type: application/json"])
	var http = http_p1 if player == "p1" else http_p2
	var err = http.request(_server_url + "/api/strategy/compile", headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		strategy_input.set_status("HTTP 요청 실패 - 기본 전략 적용")
		_use_fallback_preset(player)


func _on_http_p1_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_handle_http_strategy_response("p1", result, response_code, body)


func _on_http_p2_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_handle_http_strategy_response("p2", result, response_code, body)


func _handle_http_strategy_response(player: String, result: int, response_code: int, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		var error_text = body.get_string_from_utf8() if body.size() > 0 else "서버 연결 실패"
		print("[HTTP] ", player, " 컴파일 실패: ", error_text)
		strategy_input.set_status("컴파일 오류 - 기본 전략 적용")
		strategy_input.set_enabled(true)
		_use_fallback_preset(player)
		return

	var json = JSON.new()
	var err = json.parse(body.get_string_from_utf8())
	if err != OK:
		_use_fallback_preset(player)
		return

	var data = json.data
	var tree = data.get("behavior_tree", {})
	var summary = data.get("strategy_summary", "")

	print("[HTTP] ", player, " 컴파일 성공: ", summary)
	strategy_input.set_status(player.to_upper() + " 전략: " + summary)
	_apply_strategy(player, tree)


func _on_preset_selected(player: String, preset_name: String) -> void:
	if player == "p1":
		p1_strategy_name = preset_name
	else:
		p2_strategy_name = preset_name

	if ws_client.is_connected_to_server():
		ws_client.send_preset(player, preset_name)
	else:
		_use_local_preset(player, preset_name)


func _on_battle_requested() -> void:
	if p1_strategy_ready and p2_strategy_ready:
		_start_battle()


func _use_local_preset(player: String, preset_name: String) -> void:
	var file = FileAccess.open("res://data/presets.json", FileAccess.READ)
	if file == null:
		_use_fallback_preset(player)
		return

	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	if err != OK or json.data == null:
		_use_fallback_preset(player)
		return
	var presets = json.data.get("presets", {})
	if preset_name in presets:
		var tree = presets[preset_name].get("behavior_tree", {})
		_apply_strategy(player, tree)
	else:
		_use_fallback_preset(player)


func _use_fallback_preset(player: String) -> void:
	var tree = {
		"strategy_name": "basic_fighter",
		"description": "기본 전투 전략",
		"phases": [
			{
				"name": "close_and_attack",
				"conditions": [
					{"variable": "distance_to_enemy", "operator": "<=", "value": 60}
				],
				"actions": [
					{"name": "slash", "priority": 2},
					{"name": "stun_strike", "priority": 1},
				]
			},
			{
				"name": "approach",
				"conditions": [
					{"variable": "distance_to_enemy", "operator": ">", "value": 60}
				],
				"actions": [
					{"name": "move_to_enemy", "priority": 3},
					{"name": "cast_fireball", "priority": 1},
				]
			}
		],
		"fallback_actions": [{"name": "move_to_enemy"}]
	}
	_apply_strategy(player, tree)


func _apply_strategy(player: String, tree: Dictionary) -> void:
	if player == "p1":
		pending_p1_tree = tree
		p1_strategy_ready = true
	else:
		pending_p2_tree = tree
		p2_strategy_ready = true

	# Export용으로 마지막 전략 저장
	strategy_input.set_last_strategy(player, tree)

	_check_ready_to_fight()


func _check_ready_to_fight() -> void:
	if p1_strategy_ready and p2_strategy_ready:
		strategy_input.set_status("양쪽 전략 준비 완료!")
		_start_battle()


# --- WebSocket 콜백 ---

func _on_ws_connected() -> void:
	strategy_input.set_status("서버 연결됨")


func _on_ws_disconnected() -> void:
	strategy_input.set_status("서버 연결 끊김 (로컬 모드)")


func _on_strategy_compiled(player: String, tree: Dictionary, summary: String) -> void:
	strategy_input.set_status(player.to_upper() + " 전략: " + summary)
	_apply_strategy(player, tree)


func _on_strategy_error(player: String, error: String) -> void:
	strategy_input.set_status("컴파일 오류: " + error)
	strategy_input.set_enabled(true)
	_use_fallback_preset(player)


func _on_commentary_received(text: String, _highlight: String) -> void:
	if battle_hud.visible:
		battle_hud.show_commentary(text)


# --- 전투 ---

func _start_battle() -> void:
	game_state = GameState.BATTLE

	strategy_input.visible = false
	arena.visible = true
	battle_hud.visible = true

	# 전략 이름 표시
	battle_hud.set_strategy_names(p1_strategy_name, p2_strategy_name)

	# 전략 적용
	battle_manager.set_strategy_p1(pending_p1_tree)
	battle_manager.set_strategy_p2(pending_p2_tree)

	# 전투 시작 (카운트다운 포함)
	battle_manager.start_battle()


func _on_countdown_tick(text: String) -> void:
	battle_hud.show_countdown(text)
	if text == "FIGHT!":
		sound_manager.play("countdown_go")
	elif text != "":
		sound_manager.play("countdown_beep")


func _on_battle_started() -> void:
	battle_hud.update_speed(1.0)
	bgm.start_bgm()


func _on_battle_tick(time: float) -> void:
	battle_hud.update_timer(time)
	battle_hud.update_p1(
		fighter_p1.stats.hp, fighter_p1.stats.max_hp,
		fighter_p1.stats.mp, fighter_p1.stats.max_mp
	)
	battle_hud.update_p2(
		fighter_p2.stats.hp, fighter_p2.stats.max_hp,
		fighter_p2.stats.mp, fighter_p2.stats.max_mp
	)
	# 액션 표시
	var ex1 = battle_manager.executor_p1
	var ex2 = battle_manager.executor_p2
	battle_hud.update_actions(
		ex1.current_phase, ex1.current_action_name,
		ex2.current_phase, ex2.current_action_name,
	)
	# 쿨다운 표시
	battle_hud.update_cooldowns(
		fighter_p1.stats.cooldowns,
		fighter_p2.stats.cooldowns,
	)


func _on_battle_ended(winner: String, reason: String) -> void:
	game_state = GameState.RESULT
	battle_manager.set_time_scale(1.0)
	bgm.stop_bgm()

	# KO 시 큰 스크린 쉐이크
	if reason == "KO!":
		shake_screen(12.0)

	var stats = battle_manager.get_battle_result()
	stats["winner"] = winner

	# 토너먼트 모드인 경우 토너먼트 흐름으로 처리
	if tournament != null and tournament.is_running:
		_on_tournament_battle_ended(winner, stats)
		return

	sound_manager.play("victory")

	# 전적 저장
	win_record.save_result(p1_strategy_name, p2_strategy_name, winner, stats)

	# 전적 정보 표시
	var p1_record = win_record.get_strategy_record(p1_strategy_name)
	var p2_record = win_record.get_strategy_record(p2_strategy_name)
	var record_text = "--- Record ---\n"
	record_text += "%s: %dW %dL %dD (%.0f%%)\n" % [
		p1_strategy_name,
		p1_record.get("wins", 0), p1_record.get("losses", 0), p1_record.get("draws", 0),
		win_record.get_strategy_winrate(p1_strategy_name),
	]
	record_text += "%s: %dW %dL %dD (%.0f%%)\n" % [
		p2_strategy_name,
		p2_record.get("wins", 0), p2_record.get("losses", 0), p2_record.get("draws", 0),
		win_record.get_strategy_winrate(p2_strategy_name),
	]
	record_text += "Total Battles: %d" % win_record.get_total_battles()

	# 리플레이 후 다시 표시하기 위해 저장
	_last_winner = winner
	_last_reason = reason
	_last_stats = stats
	_last_record_text = record_text

	result_screen.show_result(winner, reason, stats)
	result_screen.set_record_info(record_text)

	# 전적 갱신 반영
	strategy_input.set_win_records(win_record)

	if ws_client.is_connected_to_server():
		ws_client.send_battle_end(stats)


func _on_skill_executed(_fighter: Fighter, skill_name: String) -> void:
	match skill_name:
		"fireball": sound_manager.play("fireball_cast")
		"slash": sound_manager.play("slash")
		"stun_strike": sound_manager.play("stun")
		"dodge": sound_manager.play("dodge")


func shake_screen(amount: float) -> void:
	_shake_amount = max(_shake_amount, amount)


func _on_hit_landed(damage: float) -> void:
	sound_manager.play("hit")
	shake_screen(clamp(damage * 0.3, 2.0, 8.0))


func _on_speed_changed(new_scale: float) -> void:
	battle_manager.set_time_scale(new_scale)
	battle_hud.update_speed(new_scale)


# --- 결과 후 ---

func _on_rematch() -> void:
	battle_manager.reset_battle()
	battle_manager.set_strategy_p1(pending_p1_tree)
	battle_manager.set_strategy_p2(pending_p2_tree)
	game_state = GameState.BATTLE
	battle_hud.visible = true
	battle_manager.start_battle()


func _on_replay() -> void:
	result_screen.visible = false
	game_state = GameState.BATTLE
	battle_manager.start_replay()


func _on_replay_finished() -> void:
	game_state = GameState.RESULT
	result_screen.show_result(_last_winner, _last_reason, _last_stats)
	result_screen.set_record_info(_last_record_text)


func _on_new_strategy() -> void:
	battle_manager.reset_battle()
	_show_strategy_input()
	strategy_input.set_enabled(true)
	strategy_input.set_win_records(win_record)


func _on_matchup_chart_requested() -> void:
	matchup_chart.show_chart(win_record)


func _on_stats_requested() -> void:
	stats_dashboard.show_stats(battle_manager.battle_stats, p1_strategy_name, p2_strategy_name)


func _on_stats_dashboard_closed() -> void:
	pass  # Result screen remains visible behind


# --- Import/Export ---

func _on_strategy_imported(player: String, tree: Dictionary) -> void:
	if player == "p1":
		p1_strategy_name = "imported"
	else:
		p2_strategy_name = "imported"
	_apply_strategy(player, tree)


# --- 설정 ---

func _on_settings_requested() -> void:
	settings_menu.show_settings()


func _on_sfx_volume_changed(value: float) -> void:
	# 0-100% -> volume_db 변환 (0% = -80db mute, 100% = 0db)
	var db = -80.0 if value <= 0 else lerp(-30.0, 0.0, value / 100.0)
	for player_name in sound_manager.sfx_players:
		sound_manager.sfx_players[player_name].volume_db = db


func _on_bgm_volume_changed(value: float) -> void:
	var db = -80.0 if value <= 0 else lerp(-40.0, -6.0, value / 100.0)
	bgm.volume_db = db


func _on_bgm_toggled(enabled: bool) -> void:
	if not enabled and bgm.is_active:
		bgm.stop_bgm()


func _on_default_speed_changed(speed: float) -> void:
	# 다음 전투 시작 시 적용됨 (현재 전투 중에는 HUD에서 조절)
	pass


func _on_max_battle_time_changed(seconds: float) -> void:
	battle_manager.max_battle_time = seconds


# --- 도움말 ---

func _on_help_requested() -> void:
	help_screen.show_help()


func _on_help_closed() -> void:
	pass


# --- 토너먼트 ---

func _on_tournament_requested() -> void:
	tournament_screen.show_setup()


func _on_tournament_start(strategies: Array) -> void:
	var typed_strategies: Array[String] = []
	for s in strategies:
		typed_strategies.append(s as String)

	tournament = Tournament.new()
	tournament.setup(typed_strategies)
	tournament.match_ready.connect(_on_tournament_match_ready)
	tournament.tournament_finished.connect(_on_tournament_finished)
	tournament.start()


func _on_tournament_match_ready(p1_strat: String, p2_strat: String, index: int, total: int) -> void:
	# Update tournament screen progress
	tournament_screen.show_progress("Match %d / %d" % [index + 1, total], p1_strat, p2_strat)
	tournament_screen.update_progress_bar(index, total)

	# Load preset strategies for both players
	p1_strategy_name = p1_strat
	p2_strategy_name = p2_strat
	p1_strategy_ready = false
	p2_strategy_ready = false

	# Reset battle for next match
	battle_manager.reset_battle()

	# Load strategies via local presets
	_use_local_preset("p1", p1_strat)
	_use_local_preset("p2", p2_strat)

	# Hide tournament screen during battle, show arena
	tournament_screen.visible = false
	strategy_input.visible = false
	arena.visible = true
	battle_hud.visible = true
	battle_hud.set_strategy_names(p1_strategy_name, p2_strategy_name)


func _on_tournament_battle_ended(winner: String, stats: Dictionary) -> void:
	# Record result in tournament
	var current = tournament.get_current_match()
	var p1_name = current.get("p1", "")
	var p2_name = current.get("p2", "")

	# Also save to persistent win record
	win_record.save_result(p1_strategy_name, p2_strategy_name, winner, stats)

	# Add match result to tournament screen
	tournament_screen.add_match_result(p1_name, p2_name, winner)

	# Record in tournament (this may trigger next match or finish)
	tournament.record_result(winner, stats)


func _on_tournament_finished(rankings: Array) -> void:
	# Hide battle UI
	battle_hud.visible = false
	arena.visible = false

	# Show tournament results
	tournament_screen.visible = true
	tournament_screen.update_progress_bar(tournament.matches.size(), tournament.matches.size())
	tournament_screen.show_results(rankings)

	# Update win records in strategy input
	strategy_input.set_win_records(win_record)


func _on_tournament_closed() -> void:
	tournament = null
	tournament_screen.hide_screen()
	_show_strategy_input()
	strategy_input.set_enabled(true)
	strategy_input.set_win_records(win_record)
