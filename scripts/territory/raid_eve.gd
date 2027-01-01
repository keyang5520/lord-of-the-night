class_name RaidEve
extends Node
## 선발대가 오는 날 오후: 낮 음악이 잦아들고 먼 북소리, 17:00부터 영지민이 집으로 숨고 창문이 하나씩 꺼짐. TerritoryScene이 하나 가짐.
## 그림과 소리만: 규칙 속 영지민은 근무를 마저 해서 그날 수입이 보통 날과 같음. 저장하는 것 없음 (시각으로만 정해서 불러와도 같음)

## 바르그를 안 만났으면 이때부터 · 숨기 시작 (06:00부터 분)
const FROM: int = 540
const HIDE_FROM: float = 660.0
## 집을 나서는 때가 흩어지는 폭 · 한 칸 걷는 분 · 늦어도 이만큼 걷고 들어감
const SPREAD: float = 26.0
const STEP: float = 0.9
const WALK_MAX: float = 26.0
## 사람이 안 사는 건물의 창문이 꺼지는 폭 (분)
const WINDOWS: float = 50.0
## 낮 음악 크기: 북이 들리기 시작하면 · 숨은 뒤
const MUSIC: Vector2 = Vector2(0.35, 0.1)
## 북 간격 (초) · 크기 (dB): 처음 → 18:00
const DRUM_GAP: Vector2 = Vector2(9.0, 4.0)
const DRUM_DB: Vector2 = Vector2(-20.0, -9.0)

var scene: TerritoryScene
var sounds := SceneSounds.new()
var _drum: float = 1.0
## 영지민 id → {path 걷는 칸들, from 나선 분, sec 걷는 분}
var _walks: Dictionary = {}
var _was_on: bool = false


func _init(on: TerritoryScene) -> void:
	scene = on
	name = "RaidEve"


func _ready() -> void:
	add_child(sounds)
	GameStore.now.music.follow(scene, func() -> Dictionary:
		return {"day": 1.0 if not is_on() else (MUSIC.y if clock() >= HIDE_FROM else MUSIC.x)})


## 선발대가 오는 날 오후인가
static func due(run: RunState) -> bool:
	if run == null or run.territory == null or not run.defense.vanguard_tonight() or run.territory.secret.hunters_tonight:
		return false
	return run.territory.minute >= FROM or run.field_flags.has(Flags.LATE + "varg")


func is_on() -> bool:
	return due(scene.the_run)


## 급한 일 줄의 글 ("" = 없음)
static func line(run: RunState) -> String:
	if not due(run):
		return ""
	var left: int = run.territory.rules.dusk_minute - run.territory.minute
	return "" if left <= 0 else "선발대 도착까지 %d시간 · 멀리서 북소리가 들립니다" % ceili(left / 60.0)


func clock() -> float:
	return scene.minute - TerritoryHud.DAY_START


func hiding() -> bool:
	return is_on() and clock() >= HIDE_FROM


## 이 영지민이 나서는 때 (분). 사람마다 정해져 있음
func _leaves(p: Dictionary) -> float:
	return HIDE_FROM + 1.0 + fposmod(int(p.id) * 7.13, SPREAD)


## 그릴 자리: {} = 보통 때처럼 · {gone} = 집에 들어감 · {at} = 집으로 가는 중. now = 지금 그려지던 자리
func spot(p: Dictionary, now: Vector2) -> Dictionary:
	if not hiding() or clock() < _leaves(p):
		return {}
	var id: int = int(p.id)
	if not _walks.has(id):
		var lg: Logistics = scene.terr.logistics
		var door: Vector2i = lg.rest_door(p) if int(p.get("home", 0)) != 0 else lg.door(Logistics.CASTLE)  # 집이 없으면 영주 집으로
		var path: Array = [now]
		path.append_array(lg.path_for_lord(Vector2i(now.floor()), door).map(func(c: Vector2i) -> Vector2: return Vector2(c) + Vector2(0.5, 0.5)))
		_walks[id] = {"path": path, "sec": minf(path.size() * STEP, WALK_MAX)}
	var walk: Dictionary = _walks[id]
	var steps: Array = walk.path
	var k: float = (clock() - _leaves(p)) / float(walk.sec) * (steps.size() - 1)
	if steps.size() < 2 or k >= steps.size() - 1:
		return {"gone": true}
	return {"at": (steps[int(k)] as Vector2).lerp(steps[int(k) + 1], fposmod(k, 1.0))}


func gone(id: int) -> bool:
	return _walks.has(id) and hiding() and clock() >= _leaves({"id": id}) + float(_walks[id].sec)


func _process(delta: float) -> void:
	if scene.cutscene != null:  # 행렬 장면이 이어받음
		return
	var on: bool = hiding()
	if on:
		scene.shut_homes = shut()
	elif _was_on:
		scene.shut_homes = {}
		_walks.clear()
	_was_on = on
	if not is_on() or scene.day_speed <= 0 or scene.day_done or scene.modal_up() or clock() >= scene.terr.rules.dusk_minute:
		return
	_drum -= delta
	if _drum <= 0.0:
		var near: float = clampf(inverse_lerp(FROM, scene.terr.rules.dusk_minute, clock()), 0.0, 1.0)
		_drum = lerpf(DRUM_GAP.x, DRUM_GAP.y, near)
		sounds.ring("war_drum", lerpf(DRUM_DB.x, DRUM_DB.y, near))


## 창문이 꺼진 건물: 사는 사람이 모두 들어간 집, 나머지는 하나씩
func shut() -> Dictionary:
	var out: Dictionary = {}
	var awake: Dictionary = {}
	var lived: Dictionary = {}
	for p in scene.terr.book.people:
		lived[int(p.get("home", 0))] = true
		if not gone(int(p.id)) and not scene.terr.book.asleep_inside(p) and not Injuries.in_treatment(scene.terr, p):
			awake[int(p.get("home", 0))] = true
	for b in scene.terr.buildings:
		var uid: int = int(b.uid)
		if not awake.has(uid) if lived.has(uid) else clock() >= HIDE_FROM + 3.0 + fposmod(uid * 11.7, WINDOWS):
			out[uid] = true
	return out
