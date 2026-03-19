class_name WSClient
extends Node

## WebSocket 클라이언트 - FastAPI 서버와 실시간 통신

signal connected()
signal disconnected()
signal strategy_compiled(player: String, behavior_tree: Dictionary, summary: String)
signal strategy_error(player: String, error: String)
signal commentary_received(text: String, highlight: String)
signal error_received(message: String)

@export var server_url: String = "ws://localhost:8001/ws/battle/"

var _socket: WebSocketPeer = WebSocketPeer.new()
var _is_connected: bool = false
var battle_id: String = ""

# 상태 전송 간격
var _state_timer: float = 0.0
var _state_interval: float = 1.0  # 1초마다 상태 전송
var _tick: int = 0


func connect_to_server(p_battle_id: String = "") -> void:
	if p_battle_id.is_empty():
		battle_id = str(randi())
	else:
		battle_id = p_battle_id

	var url = server_url + battle_id
	var err = _socket.connect_to_url(url)
	if err != OK:
		push_error("WebSocket 연결 실패: " + str(err))


func disconnect_from_server() -> void:
	_socket.close()
	_is_connected = false


func _process(delta: float) -> void:
	_socket.poll()
	var state = _socket.get_ready_state()

	match state:
		WebSocketPeer.STATE_OPEN:
			if not _is_connected:
				_is_connected = true
				connected.emit()
			while _socket.get_available_packet_count() > 0:
				var packet = _socket.get_packet()
				_handle_message(packet.get_string_from_utf8())

		WebSocketPeer.STATE_CLOSING:
			pass

		WebSocketPeer.STATE_CLOSED:
			if _is_connected:
				_is_connected = false
				disconnected.emit()


func send_strategy(player: String, strategy_text: String) -> void:
	"""자연어 전략을 서버에 전송하여 컴파일 요청"""
	_send_json({
		"type": "set_strategy",
		"player": player,
		"strategy_text": strategy_text,
	})


func send_preset(player: String, preset_name: String) -> void:
	"""프리셋 전략 적용 요청"""
	_send_json({
		"type": "set_preset",
		"player": player,
		"preset": preset_name,
	})


func send_battle_state(p1_state: Dictionary, p2_state: Dictionary, time_elapsed: float) -> void:
	"""전투 상태를 서버에 전송"""
	_tick += 1
	_send_json({
		"type": "battle_state",
		"tick": _tick,
		"time_elapsed": time_elapsed,
		"p1": p1_state,
		"p2": p2_state,
	})


func send_battle_end(result: Dictionary) -> void:
	"""전투 종료 알림"""
	_send_json({
		"type": "battle_end",
		"data": result,
	})


func _send_json(data: Dictionary) -> void:
	if _is_connected:
		_socket.send_text(JSON.stringify(data))


func _handle_message(raw: String) -> void:
	var json = JSON.new()
	var err = json.parse(raw)
	if err != OK:
		push_error("JSON 파싱 실패: " + raw)
		return

	var data = json.data
	var msg_type = data.get("type", "")

	match msg_type:
		"strategy_compiled":
			strategy_compiled.emit(
				data.get("player", ""),
				data.get("behavior_tree", {}),
				data.get("strategy_summary", ""),
			)
		"strategy_error":
			strategy_error.emit(
				data.get("player", ""),
				data.get("error", "알 수 없는 오류"),
			)
		"commentary":
			commentary_received.emit(
				data.get("text", ""),
				data.get("highlight", ""),
			)
		"error":
			error_received.emit(data.get("message", ""))
		"battle_ended":
			pass


func is_connected_to_server() -> bool:
	return _is_connected


func reset() -> void:
	_tick = 0
	_state_timer = 0.0
