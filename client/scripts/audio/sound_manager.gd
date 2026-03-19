class_name SoundManager
extends Node

## WAV 파일 기반 사운드 효과 시스템

var sfx_players: Dictionary = {}  # name -> AudioStreamPlayer

# Sound name to WAV file path mapping
const SFX_FILES: Dictionary = {
	"hit": "res://assets/sfx/hit.wav",
	"slash": "res://assets/sfx/slash.wav",
	"fireball_cast": "res://assets/sfx/fireball.wav",
	"stun": "res://assets/sfx/stun.wav",
	"dodge": "res://assets/sfx/dodge.wav",
	"block": "res://assets/sfx/block.wav",
	"victory": "res://assets/sfx/victory.wav",
	"countdown_beep": "res://assets/sfx/countdown.wav",
	"countdown_go": "res://assets/sfx/go.wav",
}

func _ready() -> void:
	_load_sounds()

func _load_sounds() -> void:
	for snd_name in SFX_FILES:
		var path = SFX_FILES[snd_name]
		var stream = load(path)
		if stream:
			_add_sound(snd_name, stream)
		else:
			push_warning("SoundManager: Failed to load sound '%s' from '%s'" % [snd_name, path])

func play(sound_name: String) -> void:
	if sound_name in sfx_players:
		var player = sfx_players[sound_name]
		if player.playing:
			# Create temporary player for overlapping sounds
			var temp = AudioStreamPlayer.new()
			temp.stream = player.stream
			temp.volume_db = player.volume_db
			add_child(temp)
			temp.play()
			temp.finished.connect(temp.queue_free)
		else:
			player.play()

func _add_sound(snd_name: String, stream: AudioStream) -> void:
	var player = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -10.0
	add_child(player)
	sfx_players[snd_name] = player
