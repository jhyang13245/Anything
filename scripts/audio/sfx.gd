extends Node
## 효과음과 빗소리 (Autoload: Sfx)
## 외부 음원 없이 코드로 합성한다. 나중에 실제 녹음 파일이 생기면 _sounds에 AudioStream을 바꿔 넣으면 된다.

const MIX_RATE := 22050

var _sounds: Dictionary = {}
var _players: Array = []
var _rain_player: AudioStreamPlayer
var _rain_playback: AudioStreamGeneratorPlayback
var _rain_level := 0.0
var _rain_target := 0.0
var _lp1 := 0.0
var _lp2 := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_sounds["tap"] = _make(0.09, func(t): return sin(TAU * 520.0 * t) * exp(-t * 60.0) * 0.5)
	_sounds["lid"] = _make(0.28, func(t): return (sin(TAU * 140.0 * t) * 0.7 + sin(TAU * 310.0 * t) * 0.3) * exp(-t * 18.0) + _noise() * exp(-t * 80.0) * 0.4)
	_sounds["page"] = _make(0.35, func(t): return _noise() * sin(PI * t / 0.35) * 0.35)
	_sounds["cut"] = _make(0.12, func(t): return _noise() * exp(-t * 30.0) * 0.45)
	_sounds["rub"] = _make(0.08, func(t): return _noise() * sin(PI * t / 0.08) * 0.18)
	_sounds["chime"] = _make(0.9, func(t): return (sin(TAU * 880.0 * t) + 0.6 * sin(TAU * 1320.0 * t) + 0.3 * sin(TAU * 1760.0 * t)) * exp(-t * 4.5) * 0.22)
	_sounds["soft"] = _make(0.5, func(t): return (sin(TAU * 392.0 * t) + 0.5 * sin(TAU * 587.0 * t)) * exp(-t * 6.0) * 0.25)
	_sounds["pop"] = _make(0.18, func(t): return sin(TAU * (330.0 + 900.0 * t) * t) * exp(-t * 22.0) * 0.55)
	_sounds["coin"] = _make(0.35, func(t): return (sin(TAU * 1568.0 * t) * (1.0 if t < 0.07 else 0.0) + sin(TAU * 2093.0 * t) * (0.0 if t < 0.07 else 1.0)) * exp(-t * 9.0) * 0.25)
	_sounds["level"] = _make(1.2, func(t): return (sin(TAU * 523.0 * t) * (1.0 if t < 0.15 else 0.0) + sin(TAU * 659.0 * t) * (1.0 if t >= 0.15 and t < 0.3 else 0.0) + sin(TAU * 784.0 * t) * (1.0 if t >= 0.3 else 0.0)) * exp(-maxf(0.0, t - 0.3) * 3.0) * 0.25)
	_sounds["whoosh"] = _make(0.22, func(t): return _noise() * sin(PI * t / 0.22) * 0.25)
	_sounds["bump"] = _make(0.15, func(t): return sin(TAU * 110.0 * t) * exp(-t * 25.0) * 0.6)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	_rain_player = AudioStreamPlayer.new()
	_rain_player.stream = gen
	_rain_player.volume_db = -6.0
	add_child(_rain_player)
	_rain_player.play()
	_rain_playback = _rain_player.get_stream_playback()


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _make(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count := int(seconds * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var v := clampf(float(wave.call(t)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


func play(sound_name: String, pitch := 1.0, volume_db := 0.0) -> void:
	if not _sounds.has(sound_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sounds[sound_name]
			p.pitch_scale = pitch * _rng.randf_range(0.95, 1.05)
			p.volume_db = volume_db
			p.play()
			return


## 빗소리 세기 0~1. 서서히 바뀐다.
func set_rain(level: float) -> void:
	_rain_target = clampf(level, 0.0, 1.0)


func _process(delta: float) -> void:
	_rain_level = move_toward(_rain_level, _rain_target, delta * 0.5)
	if _rain_playback == null:
		return
	var frames := _rain_playback.get_frames_available()
	for i in frames:
		var n := _noise()
		# 두 번 걸러 부드러운 빗소리로, 가끔 굵은 빗방울
		_lp1 += (n - _lp1) * 0.35
		_lp2 += (_lp1 - _lp2) * 0.5
		var drop := 0.0
		if _rng.randf() < 0.0015 * _rain_level:
			drop = _rng.randf_range(0.3, 0.8)
		var v := (_lp2 * 0.9 + drop * n) * _rain_level * 0.6
		_rain_playback.push_frame(Vector2(v, v))
