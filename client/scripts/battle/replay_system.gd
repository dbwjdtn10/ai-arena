class_name ReplaySystem
extends Node

## 전투 리플레이 녹화 및 재생 시스템

signal replay_finished()

var is_recording: bool = false
var is_playing: bool = false
var frames: Array = []  # Array of frame dictionaries
var current_frame: int = 0
var record_interval: float = 0.05  # 20fps recording
var _record_timer: float = 0.0
var playback_speed: float = 1.0

var fighter_p1: Fighter
var fighter_p2: Fighter


func setup(p1: Fighter, p2: Fighter) -> void:
	fighter_p1 = p1
	fighter_p2 = p2


func start_recording() -> void:
	frames.clear()
	current_frame = 0
	is_recording = true
	is_playing = false
	_record_timer = 0.0


func stop_recording() -> void:
	is_recording = false


func start_replay() -> void:
	if frames.is_empty():
		return
	is_playing = true
	is_recording = false
	current_frame = 0
	# Disable AI executors during replay (handled by caller)


func stop_replay() -> void:
	is_playing = false
	replay_finished.emit()


func _process(delta: float) -> void:
	if is_recording:
		_record_timer -= delta
		if _record_timer <= 0:
			_record_timer = record_interval
			_record_frame()

	if is_playing:
		_record_timer -= delta
		if _record_timer <= 0:
			_record_timer = record_interval / playback_speed
			_play_frame()


func _record_frame() -> void:
	var frame = {
		"p1_pos": [fighter_p1.position.x, fighter_p1.position.y],
		"p1_hp": fighter_p1.stats.hp,
		"p1_mp": fighter_p1.stats.mp,
		"p1_status": fighter_p1.get_status(),
		"p1_action": fighter_p1.current_action,
		"p1_stunned": fighter_p1.stats.is_stunned,
		"p1_blocking": fighter_p1.stats.is_blocking,
		"p1_invincible": fighter_p1.stats.is_invincible,
		"p2_pos": [fighter_p2.position.x, fighter_p2.position.y],
		"p2_hp": fighter_p2.stats.hp,
		"p2_mp": fighter_p2.stats.mp,
		"p2_status": fighter_p2.get_status(),
		"p2_action": fighter_p2.current_action,
		"p2_stunned": fighter_p2.stats.is_stunned,
		"p2_blocking": fighter_p2.stats.is_blocking,
		"p2_invincible": fighter_p2.stats.is_invincible,
	}
	frames.append(frame)


func _play_frame() -> void:
	if current_frame >= frames.size():
		stop_replay()
		return

	var frame = frames[current_frame]

	# Apply P1 state
	fighter_p1.position = Vector2(frame["p1_pos"][0], frame["p1_pos"][1])
	fighter_p1.stats.hp = frame["p1_hp"]
	fighter_p1.stats.mp = frame["p1_mp"]
	fighter_p1.current_action = frame["p1_action"]
	fighter_p1.stats.is_stunned = frame["p1_stunned"]
	fighter_p1.stats.is_blocking = frame["p1_blocking"]
	fighter_p1.stats.is_invincible = frame["p1_invincible"]
	fighter_p1.velocity = Vector2.ZERO

	# Apply P2 state
	fighter_p2.position = Vector2(frame["p2_pos"][0], frame["p2_pos"][1])
	fighter_p2.stats.hp = frame["p2_hp"]
	fighter_p2.stats.mp = frame["p2_mp"]
	fighter_p2.current_action = frame["p2_action"]
	fighter_p2.stats.is_stunned = frame["p2_stunned"]
	fighter_p2.stats.is_blocking = frame["p2_blocking"]
	fighter_p2.stats.is_invincible = frame["p2_invincible"]
	fighter_p2.velocity = Vector2.ZERO

	current_frame += 1


func get_total_duration() -> float:
	return frames.size() * record_interval


func get_current_time() -> float:
	return current_frame * record_interval


func has_replay() -> bool:
	return not frames.is_empty()


func reset() -> void:
	frames.clear()
	current_frame = 0
	is_recording = false
	is_playing = false
