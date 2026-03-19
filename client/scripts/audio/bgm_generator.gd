class_name BGMGenerator
extends AudioStreamPlayer

## WAV 파일 기반 배경 음악 플레이어

var is_active: bool = false

const BGM_PATH = "res://assets/bgm/battle_bgm.wav"

func _ready() -> void:
	var bgm_stream = load(BGM_PATH)
	if bgm_stream:
		# Enable looping for AudioStreamWAV
		if bgm_stream is AudioStreamWAV:
			bgm_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			bgm_stream.loop_end = bgm_stream.data.size() / (2 if bgm_stream.format == AudioStreamWAV.FORMAT_16_BITS else 1) / (2 if bgm_stream.stereo else 1)
		stream = bgm_stream
	else:
		push_warning("BGMGenerator: Failed to load BGM from '%s'" % BGM_PATH)
	volume_db = -18.0


func start_bgm() -> void:
	if stream:
		play()
		is_active = true


func stop_bgm() -> void:
	is_active = false
	stop()
