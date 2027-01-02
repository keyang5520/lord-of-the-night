class_name Ambience
extends Node
## 음악 밑에 깔리는 배경 소리 (낮 숲 · 밤 숲). GameStore.ambience가 하나 가짐. 화면이 follow(화면, 지금 깔 것을 주는 함수)로 부탁하고, 부탁한 화면이 없으면 멎음.
## 바뀌면 음악처럼 FADE초 동안 겹쳐 넘어감. 크기는 「효과음」을 따르고 「배경음 켜기」와는 상관없음. 헤드리스 (테스트)에서는 playing만 바뀜

## id → [파일, 크기 (dB, 임시)]. 원본이 음악보다 20dB쯤 작아서 그대로도 밑에 깔림
const LOOPS: Dictionary = {"day": ["p_day_loop", 0.0], "night": ["p_night_loop", 2.0]}
const FADE: float = Music.FADE
const LOOK: float = 0.2

## 지금 깔리는 것 ("" = 고요)
var playing: String = ""
var _asks: Dictionary = {}
var _players: Dictionary = {}
var _level: Dictionary = {}
var _wait: float = 0.0


func _init() -> void:
	name = "Ambience"
	process_mode = Node.PROCESS_MODE_ALWAYS


## screen이 지금 화면인 동안 ask() → "day" · "night" · ""
func follow(screen: Node, ask: Callable) -> void:
	_asks[screen] = ask
	screen.tree_exited.connect(func() -> void: _asks.erase(screen), CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		var scene: Node = get_tree().current_scene
		playing = String((_asks[scene] as Callable).call()) if scene != null and _asks.has(scene) else ""
	if DisplayServer.get_name() == "headless":
		return
	if playing != "" and not _players.has(playing):
		_make(playing)
	for id: String in _players.keys():
		_level[id] = move_toward(float(_level[id]), 1.0 if id == playing else 0.0, delta / FADE)
		var player: AudioStreamPlayer = _players[id]
		player.volume_db = linear_to_db(maxf(sqrt(float(_level[id])) * GameSettings.now.sfx_volume, 0.0001)) + float(LOOPS[id][1])
		if float(_level[id]) <= 0.0 and id != playing:
			player.queue_free()
			_players.erase(id)
			_level.erase(id)


func _make(id: String) -> void:
	var ogg := SoundFiles.stream(String(LOOPS[id][0])) as AudioStreamOggVorbis
	if ogg == null:
		return
	ogg = ogg.duplicate() as AudioStreamOggVorbis
	ogg.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = ogg
	player.volume_db = -80.0
	add_child(player)
	player.play()
	_players[id] = player
	_level[id] = 0.0
