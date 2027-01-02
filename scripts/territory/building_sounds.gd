class_name BuildingSounds
extends Node
## 영지에서 다 지은 건물을 누르면 나는 그 건물의 짧은 소리. TerritoryScene이 하나 가짐 (누른 곳은 on_cell_clicked).
## 한 번에 한 소리: 새 소리가 나면 앞 소리는 FADE초에 사라짐. 헤드리스 (테스트)에서는 소리 없이 센 수만 남김.
## 소리 = assets/audio/sfx/b_<건물 id>.wav, tools/make_building_sounds.py (크기는 파일에서 이미 맞춤)

const PATH: String = "res://assets/audio/sfx/b_%s.wav"
## 소리가 있는 건물. 여기 없으면 (집 · 먹거리 · 꾸미기) 조용함
const IDS: PackedStringArray = ["smithy", "carpenter", "lumber_yard", "sawmill", "quarry", "mine", "brick_kiln", "smelter", "storehouse", "herb_hut", "bathhouse",
	"tavern", "shop", "tax_office", "graveyard", "well", "hunters_guild", "training_yard", "portal", "gallows", "donor_fountain"]
const FADE: float = 0.08
## 누를 때마다 음높이를 이만큼 안에서 바꿈
const PITCH: float = 0.04

## 건물 id → 난 횟수
var played: Dictionary = {}
var _now: AudioStreamPlayer


func _init() -> void:
	name = "BuildingSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS  # 누르자마자 창이 게임을 멈춰도 끝까지


## 이 건물을 눌렀을 때 소리가 나나 (다 지은 것만. 부서진 포탈도 조용함)
static func has_sound(t: TerritoryLogic, b: Dictionary) -> bool:
	if b.is_empty() or int(b.days_left) > 0 or t.is_pending_site(b):
		return false
	return IDS.has(String(b.id)) and (String(b.id) != "portal" or t.gate_whole())


func press(t: TerritoryLogic, b: Dictionary) -> void:
	if not has_sound(t, b) or GameSettings.now.sfx_volume <= 0.001:
		return
	var id: String = b.id
	played[id] = int(played.get(id, 0)) + 1
	UiSounds.hush()
	if DisplayServer.get_name() == "headless":
		return
	_fade_out()
	var player := AudioStreamPlayer.new()
	player.stream = load(PATH % id)
	player.volume_db = linear_to_db(GameSettings.now.sfx_volume)
	player.pitch_scale = randf_range(1.0 - PITCH, 1.0 + PITCH)
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
	_now = player


func _fade_out() -> void:
	if not is_instance_valid(_now):
		return
	var fade: Tween = _now.create_tween()
	fade.tween_property(_now, "volume_db", -60.0, FADE)
	fade.tween_callback(_now.queue_free)
