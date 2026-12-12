extends Node

# The machine has always had a volume slider; this is the audio behind it.
# Tones are generated at runtime, so the project ships no binary assets and the
# Sound page finally controls something real.

var _player: AudioStreamPlayer
var _streams: Dictionary = {}

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "Sfx"
	add_child(_player)
	OSState.settings_changed.connect(_apply_volume)
	OSState.toast.connect(_on_toast)
	_apply_volume()

func _apply_volume() -> void:
	if _player == null:
		return
	var level := 0.0
	if OSState.sound_enabled:
		level = clampf(float(OSState.volume) / 100.0, 0.0, 1.0)
	_player.volume_db = linear_to_db(level) if level > 0.0 else -80.0

func _on_toast(text: String) -> void:
	# A critical notification gets its own chime, so an alert is audible even
	# when the toast is missed.
	if text.begins_with("Critical"):
		play("critical")
		return
	play("notify")

func play(kind: String) -> void:
	if _player == null or not OSState.sound_enabled or OSState.volume <= 0:
		return
	var stream := _stream(kind)
	if stream == null:
		return
	_player.stream = stream
	_player.play()

func _stream(kind: String) -> AudioStream:
	if _streams.has(kind):
		var cached: AudioStream = _streams[kind]
		return cached
	var freqs: Array = [880.0]
	var ms := 90
	match kind:
		"notify":
			freqs = [880.0, 1174.7]
			ms = 70
		"success":
			freqs = [659.3, 987.8, 1318.5]
			ms = 70
		"error":
			freqs = [196.0, 146.8]
			ms = 120
		"end":
			freqs = [523.3, 392.0]
			ms = 190
		"critical":
			freqs = [1046.5, 783.99, 1046.5]
			ms = 110
		"bell":
			freqs = [440.0]
			ms = 140
		"click":
			freqs = [2200.0]
			ms = 18
	var wav := _tone(freqs, ms)
	_streams[kind] = wav
	return wav

# A short sine per frequency with a raised-sine envelope: a click, not a tune.
func _tone(freqs: Array, ms: int) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * ms / 1000.0)
	var total := per * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var index := 0
	for raw in freqs:
		var freq := float(raw)
		for i in range(per):
			var t := float(i) / float(rate)
			var env := sin(PI * float(i) / float(per))
			var sample := sin(TAU * freq * t) * env * 0.32
			data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
			index += 1
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
