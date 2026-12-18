class_name Sfx
extends Node
## 전투 효과음 (C-124): assets/sfx/<이름>.wav. 플레이어 8개를 돌려 쓰고, 같은 소리는 0.05초 안에 겹치지 않게, 음높이 ±5%.
## 헤드리스 (테스트)에선 아무것도 안 냄. 크기는 GameState.sfx_volume

const NAMES: Array[String] = ["slash", "hit", "crit", "drain", "cast_warn", "break", "down"]
const PLAYERS: int = 8
const SAME_GAP_MS: int = 50

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last: Dictionary = {}
var _next: int = 0
var _rng := RandomNumberGenerator.new()  # 연출 전용 (전투 로직의 rng와 따로)
var enabled: bool = true


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	for sfx_name: String in NAMES:
		var path: String = "res://assets/sfx/%s.wav" % sfx_name
		if ResourceLoader.exists(path):
			_streams[sfx_name] = load(path)
	for i in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sfx_name: String) -> void:
	if not enabled or not _streams.has(sfx_name):
		return
	var volume: float = GameState.sfx_volume
	if volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_last.get(sfx_name, -1000)) < SAME_GAP_MS:
		return
	_last[sfx_name] = now
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = _streams[sfx_name]
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = _rng.randf_range(0.95, 1.05)
	player.play()
