extends Node

## Autoload managing era-specific instrumental background music (smooth crossfades)
## and rate-limited combat/UI sound effects with subtle pitch variation.

const ERA_MUSIC_PATHS: Array[String] = [
	"res://assets/music/era_0.ogg",
	"res://assets/music/era_1.ogg",
	"res://assets/music/era_2.ogg",
	"res://assets/music/era_3.ogg",
	"res://assets/music/era_4.ogg",
	"res://assets/music/era_5.ogg",
]

const SFX_DIR: String = "res://assets/sfx/"
const SFX_NAMES: Array[String] = [
	"bonk", "slash", "arrow", "fireball", "gun", "laser", "phaser",
	"psionic", "crit", "heal", "kill", "skill", "ui_click", "era_up",
]

const MUSIC_MAX_DB: float = -8.0
const MUSIC_SILENT_DB: float = -52.0
const SFX_GAIN_OFFSET_DB: float = 2.0
const CROSSFADE_SEC: float = 1.6

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _active_is_a: bool = true
var _current_era_track: int = -1
var _fade_t: float = 1.0

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _sfx_cooldowns: Dictionary = {}
var _music_streams: Array[AudioStream] = []


func _ready() -> void:
	_music_a = AudioStreamPlayer.new()
	_music_a.volume_db = MUSIC_SILENT_DB
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.volume_db = MUSIC_SILENT_DB
	add_child(_music_b)

	for _i in range(10):
		var sp: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(sp)
		_sfx_players.append(sp)

	_load_audio_assets()


func _load_audio_assets() -> void:
	_music_streams.clear()
	for p in ERA_MUSIC_PATHS:
		if ResourceLoader.exists(p):
			var st: Variant = load(p)
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
				_music_streams.append(st)
			elif st is AudioStream:
				_music_streams.append(st)
			else:
				_music_streams.append(null)
		else:
			_music_streams.append(null)

	_sfx_streams.clear()
	for sname in SFX_NAMES:
		var path: String = SFX_DIR + sname + ".wav"
		if ResourceLoader.exists(path):
			var st: Variant = load(path)
			if st is AudioStream:
				_sfx_streams[sname] = st


func get_music_target_db() -> float:
	if not GameState.music_enabled or GameState.music_volume <= 0.001:
		return MUSIC_SILENT_DB
	return maxf(MUSIC_SILENT_DB, MUSIC_MAX_DB + linear_to_db(clampf(GameState.music_volume, 0.001, 1.0)))


func get_sfx_db_offset() -> float:
	if not GameState.sfx_enabled or GameState.sfx_volume <= 0.001:
		return -80.0
	return SFX_GAIN_OFFSET_DB + linear_to_db(clampf(GameState.sfx_volume, 0.001, 1.0))


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	for k in _sfx_cooldowns.keys():
		var left: float = float(_sfx_cooldowns[k]) - dt
		if left <= 0.0:
			_sfx_cooldowns.erase(k)
		else:
			_sfx_cooldowns[k] = left

	var active: AudioStreamPlayer = _music_a if _active_is_a else _music_b
	var inactive: AudioStreamPlayer = _music_b if _active_is_a else _music_a
	var target_db: float = get_music_target_db()

	if not GameState.music_enabled or GameState.music_volume <= 0.001:
		active.volume_db = MUSIC_SILENT_DB
		inactive.volume_db = MUSIC_SILENT_DB
		return

	if _fade_t < 1.0:
		_fade_t = minf(1.0, _fade_t + dt / CROSSFADE_SEC)
		active.volume_db = lerpf(MUSIC_SILENT_DB, target_db, _fade_t)
		inactive.volume_db = lerpf(target_db, MUSIC_SILENT_DB, _fade_t)
		if _fade_t >= 1.0 and inactive.playing:
			inactive.stop()
	else:
		active.volume_db = target_db


func play_era_music(era_idx: int) -> void:
	var idx: int = clampi(era_idx, 0, ERA_MUSIC_PATHS.size() - 1)
	if idx == _current_era_track:
		var cur: AudioStreamPlayer = _music_a if _active_is_a else _music_b
		if not cur.playing and cur.stream != null and GameState.music_enabled and GameState.music_volume > 0.001:
			cur.volume_db = get_music_target_db()
			cur.play()
		return
	if idx >= _music_streams.size() or _music_streams[idx] == null:
		return

	_current_era_track = idx
	_active_is_a = not _active_is_a
	var next_p: AudioStreamPlayer = _music_a if _active_is_a else _music_b
	next_p.stream = _music_streams[idx]
	next_p.volume_db = MUSIC_SILENT_DB
	next_p.play()
	_fade_t = 0.0


func refresh_music_mute() -> void:
	var active: AudioStreamPlayer = _music_a if _active_is_a else _music_b
	var target_db: float = get_music_target_db()
	if GameState.music_enabled and GameState.music_volume > 0.001:
		if not active.playing and active.stream != null:
			active.play()
		active.volume_db = target_db
	else:
		active.volume_db = MUSIC_SILENT_DB


func play_sfx(sfx_name: String, volume_db: float = -9.0, min_gap: float = 0.065, pitch_jitter: float = 0.08) -> void:
	if not GameState.sfx_enabled or GameState.sfx_volume <= 0.001:
		return
	if not _sfx_streams.has(sfx_name):
		return
	if _sfx_cooldowns.has(sfx_name):
		return
	_sfx_cooldowns[sfx_name] = min_gap

	var chosen: AudioStreamPlayer = null
	for sp in _sfx_players:
		if not sp.playing:
			chosen = sp
			break
	if chosen == null:
		chosen = _sfx_players[0]
	chosen.stream = _sfx_streams[sfx_name]
	chosen.volume_db = clampf(volume_db + get_sfx_db_offset(), -60.0, 6.0)
	chosen.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	chosen.play()
