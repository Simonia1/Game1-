extends Node

var _bgm_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _current_bgm: String = ""
var _base_bgm_db: float = -8.0

var bgm_volume: float = 0.80
var sfx_volume: float = 0.85


func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = _effective_bgm_db()
	add_child(_bgm_player)

	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	var files := {
		"bgm_village": "res://assets/audio/bgm_village.wav",
		"bgm_sanctum": "res://assets/audio/bgm_sanctum.wav",
		"bgm_port": "res://assets/audio/bgm_port.wav",
		"bgm_quarry": "res://assets/audio/bgm_quarry.wav",
		"bgm_city": "res://assets/audio/bgm_city.wav",
		"bgm_sewer": "res://assets/audio/bgm_sewer.wav",
		"bgm_prologue": "res://assets/audio/bgm_prologue.wav",
		"bgm_boss_p1": "res://assets/audio/bgm_boss_p1.wav",
		"bgm_boss_p2": "res://assets/audio/bgm_boss_p2.wav",
		"step_stone": "res://assets/audio/step_stone.wav",
		"step_wood": "res://assets/audio/step_wood.wav",
		"step_grass": "res://assets/audio/step_grass.wav",
		"step_water": "res://assets/audio/step_water.wav",
		"slash1": "res://assets/audio/sfx_slash1.wav",
		"slash2": "res://assets/audio/sfx_slash2.wav",
		"slash3": "res://assets/audio/sfx_slash3.wav",
		"hit": "res://assets/audio/sfx_hit.wav",
		"dash": "res://assets/audio/sfx_dash.wav",
		"flare": "res://assets/audio/sfx_flare.wav",
		"brazier": "res://assets/audio/sfx_brazier.wav",
		"ui_blip": "res://assets/audio/sfx_ui_blip.wav",
		"boss_roar": "res://assets/audio/sfx_boss_roar.wav",
		"victory": "res://assets/audio/sfx_victory.wav",
	}
	for k in files.keys():
		var path: String = files[k]
		if ResourceLoader.exists(path):
			var stream = load(path)
			if stream is AudioStreamWAV and k.begins_with("bgm_"):
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_frame := 4 if stream.stereo else 2
				stream.loop_end = stream.data.size() / bytes_per_frame
			_streams[k] = stream


func _effective_bgm_db() -> float:
	if bgm_volume <= 0.01:
		return -80.0
	return _base_bgm_db + linear_to_db(bgm_volume)


func _effective_sfx_db(volume_db: float) -> float:
	if sfx_volume <= 0.01:
		return -80.0
	return volume_db + linear_to_db(sfx_volume)


func set_bgm_volume(val: float) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	if _bgm_player:
		_bgm_player.volume_db = _effective_bgm_db()


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)


func play_bgm(track_name: String) -> void:
	if _current_bgm == track_name and _bgm_player.playing:
		return
	if not _streams.has(track_name):
		return
	_current_bgm = track_name
	var target_db := _effective_bgm_db()
	_bgm_player.stream = _streams[track_name]
	_bgm_player.volume_db = target_db - 18.0
	_bgm_player.play()
	var tw := create_tween()
	tw.tween_property(_bgm_player, "volume_db", target_db, 0.45)


func duck_bgm(duration: float = 0.8) -> void:
	var target_db := _effective_bgm_db()
	var tw := create_tween()
	tw.tween_property(_bgm_player, "volume_db", target_db - 4.5, 0.12)
	tw.tween_interval(duration)
	tw.tween_property(_bgm_player, "volume_db", target_db, 0.45)


func play_sfx(sfx_name: String, volume_db: float = -3.0, pitch_jitter: float = 0.06) -> void:
	if not _streams.has(sfx_name) or sfx_volume <= 0.01:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = _streams[sfx_name]
			p.volume_db = _effective_sfx_db(volume_db)
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return


func play_footstep(surface: String) -> void:
	var key := "step_" + surface
	if not _streams.has(key):
		key = "step_stone"
	play_sfx(key, -10.0, 0.10)
