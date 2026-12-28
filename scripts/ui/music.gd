class_name Music
extends Node
## 배경음 하나로 관리: 지금 화면을 보고 곡을 고르고, 바뀌면 서로 겹쳐 가며 넘어감. GameState.music이 하나 갖고 있음 (웹으로 치면 전역 오디오 플레이어).
## 화면이 따로 부탁할 때만 hold(노드, 곡): 그 노드가 사라질 때까지 그 곡. 헤드리스 (테스트)에서는 소리 없이 playing만 바뀜.
## 곡은 모두 tools/make_audio.py가 만듦 (assets/audio/LICENSES.md)

## 곡 id → [파일, 크기 (곡마다 녹음 세기가 달라 맞춤)]
const TRACKS: Dictionary = {
	"day": ["day_territory_loop", 0.62], "night": ["night_loop", 0.62], "battle": ["battle_loop", 0.72],
	"strong": ["strong_loop", 0.78], "finale": ["finale_loop", 0.8], "supper": ["supper_loop", 0.62],
}
const DIR: String = "res://assets/audio/music/%s.wav"
## 겹쳐 넘어가는 초 · 화면을 보는 간격
const FADE: float = 1.4
const LOOK: float = 0.2
## 전투 종류 → 곡. 없으면 보통 전투
const BATTLE: Dictionary = {"strong": "strong", "crusade": "strong", "counter": "strong", "finale": "finale"}

## 지금 바라는 곡 (여럿이면 섞음): id → 0 ~ 1
var mix: Dictionary = {}
## 지금 가장 크게 들리는 곡 ("" = 고요)
var playing: String = ""
var _players: Dictionary = {}
var _level: Dictionary = {}
var _held: Array[Dictionary] = []
var _wait: float = 0.0
var _silent: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_silent = DisplayServer.get_name() == "headless"


## who가 살아 있는 동안 이 곡. id "" = 그만
func hold(who: Node, id: String) -> void:
	_held.assign(_held.filter(func(h: Dictionary) -> bool: return is_instance_valid(h.who) and h.who != who))
	if id != "":
		_held.append({"who": who, "id": id})
	_wait = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		mix = _choose()
		playing = ""
		for id: String in mix:
			if playing == "" or float(mix[id]) > float(mix[playing]):
				playing = id
	if _silent:
		return
	for id: String in mix:
		if float(mix[id]) > 0.0 and not _players.has(id):
			_make(id)
	for id: String in _players.keys():
		var goal: float = float(mix.get(id, 0.0)) if _store().bgm_on else 0.0
		_level[id] = move_toward(float(_level[id]), goal, delta / FADE)
		var player: AudioStreamPlayer = _players[id]
		player.volume_db = linear_to_db(maxf(sqrt(float(_level[id])) * _store().music_volume * float(TRACKS[id][1]), 0.0001))
		if float(_level[id]) <= 0.0 and goal <= 0.0:  # 다 잦아든 곡은 내려놓음 (다음엔 처음부터)
			player.queue_free()
			_players.erase(id)
			_level.erase(id)


func _choose() -> Dictionary:
	_held.assign(_held.filter(func(h: Dictionary) -> bool: return is_instance_valid(h.who) and (h.who as Node).is_inside_tree()))
	if not _held.is_empty():
		return {String(_held[-1].id): 1.0}
	var scene: Node = get_tree().current_scene
	if scene == null:
		return mix
	match scene.scene_file_path:
		"res://scenes/ui/title.tscn":
			var day: float = (scene as TitleScene).day_amount()
			return {"day": day, "night": 1.0 - day}
		"res://scenes/battle/dark_battle.tscn":
			return _battle(scene as DarkBattleScene)
		"res://scenes/territory/territory.tscn":
			return {"day": 1.0}
		"res://scenes/ui/ending.tscn":
			return {"supper": 1.0}
	return {"night": 1.0}


func _battle(scene: DarkBattleScene) -> Dictionary:
	var logic: DarkBattleLogic = scene.battle
	if logic == null:
		return mix
	var over: bool = scene.over
	if logic.kind == "opening":  # 붉은달 성의 밤: 성문이 열리면 결전의 곡, 검은 화면은 고요
		if over:
			return {}
		return {"finale" if logic.beats.lamp_carried else "battle": 1.0}
	if over:
		return {"night": 1.0}
	if logic.true_form_left > 0.0 and logic.kind != "finale":
		return {"strong": 1.0}
	return {String(BATTLE.get(logic.kind, "battle")): 1.0}


func _make(id: String) -> void:
	var path: String = DIR % String(TRACKS[id][0])
	var wav: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
	if wav == null:
		return
	wav = wav.duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = int(wav.get_length() * wav.mix_rate)
	var player := AudioStreamPlayer.new()
	player.stream = wav
	player.volume_db = -80.0
	add_child(player)
	player.play()
	_players[id] = player
	_level[id] = 0.0


func _store() -> GameStore:
	return get_parent() as GameStore
