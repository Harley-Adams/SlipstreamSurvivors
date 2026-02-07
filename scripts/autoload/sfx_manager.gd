extends Node

## SFXManager - Autoload for procedural / placeholder sound effects.
## Uses AudioStreamPlayer nodes with generated waveforms for:
## shooting, enemy_death, xp_pickup, level_up, engine_hum, player_hit

var _players: Dictionary = {}  # name -> AudioStreamPlayer

# Prebuilt AudioStreamWAV samples (generated on _ready)
var _samples: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_generate_samples()
	_create_players()

	# Connect to game signals
	GameManager.enemy_killed.connect(_on_enemy_killed)
	GameManager.xp_collected.connect(_on_xp_collected)
	GameManager.level_up.connect(_on_level_up)


func _generate_samples() -> void:
	# All samples are 22050 Hz, 8-bit, mono
	_samples["shoot"] = _make_noise_burst(0.06, 800.0, 0.3)
	_samples["enemy_death"] = _make_noise_burst(0.12, 200.0, 0.25)
	_samples["xp_pickup"] = _make_tone(0.08, 1200.0, 0.2)
	_samples["level_up"] = _make_rising_tone(0.3, 600.0, 1400.0, 0.35)
	_samples["player_hit"] = _make_noise_burst(0.15, 120.0, 0.4)


func _create_players() -> void:
	for sfx_name in _samples.keys():
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = _samples[sfx_name]
		player.bus = "Master"
		add_child(player)
		_players[sfx_name] = player


func play(sfx_name: String, volume_db: float = 0.0) -> void:
	var player: AudioStreamPlayer = _players.get(sfx_name) as AudioStreamPlayer
	if player and not player.playing:
		player.volume_db = volume_db
		player.play()


func play_overlap(sfx_name: String, volume_db: float = 0.0) -> void:
	# Create a temporary player for overlapping sounds
	var sample: AudioStreamWAV = _samples.get(sfx_name) as AudioStreamWAV
	if not sample:
		return
	var temp: AudioStreamPlayer = AudioStreamPlayer.new()
	temp.stream = sample
	temp.volume_db = volume_db
	add_child(temp)
	temp.play()
	temp.finished.connect(temp.queue_free)


# --- Signal handlers ---

func _on_enemy_killed(_pos: Vector2, _xp: int) -> void:
	play_overlap("enemy_death", -8.0)


func _on_xp_collected(_amount: int) -> void:
	play("xp_pickup", -12.0)


func _on_level_up(_new_level: int) -> void:
	play("level_up", -4.0)


# --- Waveform generation helpers ---

func _make_tone(duration: float, freq: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var num_samples: int = int(duration * sample_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples)

	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var envelope: float = 1.0 - (float(i) / float(num_samples))  # Linear fade out
		var sample_val: float = sin(t * freq * TAU) * volume * envelope
		data[i] = int(clamp((sample_val + 1.0) * 0.5 * 255.0, 0, 255))

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream


func _make_rising_tone(duration: float, freq_start: float, freq_end: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var num_samples: int = int(duration * sample_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples)

	for i in range(num_samples):
		var t: float = float(i) / float(sample_rate)
		var progress: float = float(i) / float(num_samples)
		var freq: float = lerp(freq_start, freq_end, progress)
		var envelope: float = 1.0 - progress * 0.3  # Slight fade
		var sample_val: float = sin(t * freq * TAU) * volume * envelope
		data[i] = int(clamp((sample_val + 1.0) * 0.5 * 255.0, 0, 255))

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream


func _make_noise_burst(duration: float, filter_freq: float, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var num_samples: int = int(duration * sample_rate)
	var data: PackedByteArray = PackedByteArray()
	data.resize(num_samples)

	# Simple low-pass filtered noise
	var prev: float = 0.0
	var alpha: float = clamp(filter_freq / float(sample_rate), 0.01, 1.0)

	for i in range(num_samples):
		var noise: float = randf_range(-1.0, 1.0)
		prev = prev + alpha * (noise - prev)
		var envelope: float = 1.0 - (float(i) / float(num_samples))
		var sample_val: float = prev * volume * envelope
		data[i] = int(clamp((sample_val + 1.0) * 0.5 * 255.0, 0, 255))

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
