class_name DarkFoeActor
extends DarkActor
## 새 전투 무대에 서는 적 그림 (C-229, art/source/battle_dot/enemy_night 41종). 보이기만 하고 규칙은 안 바꿈: 유닛 상태를 읽어 동작을 고름.
## 그림은 assets/pixel/battle/foe/이름.png (가로 7칸, 위 = 동작 · 아래 = 흰 실루엣), 칸 크기 · 발 자리 · 동작 표는 foes.json (enemy_night/src/export.py가 만듦)
## 이름_off = 든 불이 꺼진 그림 (횃불 · 등불을 든 적, 추적자)

## 자기 그림이 아직 없는 적 → 빌려 쓰는 그림 (촛불지기, C-324)
const SAME_AS: Dictionary = {"candle_keeper": "wraith", "mirror": "turret"}
const TABLE: String = "res://assets/pixel/battle/foe/foes.json"
const LOOPS: Array[String] = ["idle", "walk", "cast", "pray"]
## 끝까지 보여 줄 한 번짜리 동작
const ONCE: Array[String] = ["strike", "flare"]
## 쓰러진 몸: 이만큼 뒤부터 · 이만큼에 걸쳐 · 이 정도까지 옅어짐
## 이보다 걸음이 빠르면 걷는 그림도 그만큼 빨리 넘김 (미끄러져 보이지 않게)
const FAST_WALK: float = 150.0
const FADE_AFTER: float = 4.0
const FADE_SECONDS: float = 1.5
const FADE_TO: float = 0.35

static var _table: Dictionary = {}

## 칸 · 발 자리 · 선 키 · 몸 상자 (발 기준) · 동작 이름 → [첫 장, 장 수] · 닿는 장 (공격 안에서 몇 번째) · 장마다 초
var body: Rect2
var _tags: Dictionary
var _secs: Array
var _rows: int
var _hit: int
var _on: Texture2D
var _off: Texture2D
## 탐조등 방향 (포탑) · 지난 계산 때의 값 (방금 던졌나 · 쏘았나 · 모으던 중인가)
var _yaw: float = 0.0
var _last_flare: float = 0.0
var _last_judge: float = 0.0
var _winding: bool = false
## 고유 기술을 예고하는 중 (FoeArtView가 켬): 큰 기술처럼 무기를 치켜든 채
var _raised: bool = false


## 이름 없는 우리 편 (민병 · 하룻밤 용병 · 늑대 원군)이 빌려 입는 그림. 이 표에도 없으면 null (동그라미)
const GUEST_AS: Dictionary = {"militia": "vigilante", "guest_hired": "bounty_hunter"}


static func guest(unit: DarkUnit) -> DarkFoeActor:
	var look_id: String = String(unit.data.get_meta(GuestIds.LOOK, unit.data.id))
	look_id = String(GUEST_AS.get(look_id, look_id))
	if of(unit) == null and not _table.has(look_id):
		return null
	var made := DarkFoeActor.new(look_id)
	made.face = 1
	if made._off != null:  # 우리 편은 횃불을 안 듦
		made._on = made._off
		made.tex = made._off
	return made if made.tex != null else null


## 이 적의 그림. 없으면 null (동그라미)
static func of(unit: DarkUnit) -> DarkFoeActor:
	_read_table()
	var look_id: String = SAME_AS.get(unit.data.id, unit.data.id)
	if not _table.has(look_id):
		return null
	var made := DarkFoeActor.new(look_id)
	if SAME_AS.has(unit.data.id):  # 빌려 쓰는 그림은 조금 크게
		made.size = 1.3
	if unit.is_ally():  # 시작 전투의 서약기사: 오른쪽을 봄
		made.face = 1
	return made if made.tex != null else null


static func _read_table() -> void:
	if not _table.is_empty():
		return
	var json: JSON = load(TABLE) as JSON if ResourceLoader.exists(TABLE) else null
	if json != null:
		_table = json.data


## 전투 밖 장면 (결전 앞 · 투닥투닥)에 세울 적 그림. 없으면 null
static func by_id(unit_id: String) -> DarkFoeActor:
	_read_table()
	var look_id: String = String(GUEST_AS.get(unit_id, SAME_AS.get(unit_id, unit_id)))
	return DarkFoeActor.new(look_id) if _table.has(look_id) else null


func _init(p_id: String) -> void:
	super(p_id)
	face = -1  # 적은 오른쪽에서 왼쪽을 보고 시작
	_on = DarkHud.tex("foe/" + id)
	_off = DarkHud.tex("foe/%s_off" % id)
	tex = _on
	var look: Dictionary = _table[id]
	cell = Vector2(look.cell[0], look.cell[1])
	foot = Vector2(look.foot[0], look.foot[1])
	tall = float(look.tall)
	body = Rect2(look.box[0], look.box[1], look.box[2] - look.box[0], look.box[3] - look.box[1])
	wide = body.size.x
	_tags = look.tags
	_secs = look.times
	_rows = int(look.rows)
	_hit = int(look.hit) - _first("attack")


func knows(p_act: String) -> bool:
	return _tags.has(p_act)


func _first(p_act: String) -> int:
	return int(_tags[p_act][0])


func _times() -> Array:
	var first: int = _first(act)
	return _secs.slice(first, first + int(_tags[act][1]))


func windup() -> float:
	return sum(_secs.slice(_first("attack"), _first("attack") + _hit), _hit)


func frame() -> int:
	if act == "turn":  # 포탑: 0 = 오른쪽, 시계 방향으로 16칸
		return _first("turn") + posmod(roundi(_yaw / TAU * 16.0), 16)
	var times: Array = _times()
	var left: float = minf(t, windup() - 0.001) if act == "attack" and not _struck else t
	if act in LOOPS:
		left = fmod(t, sum(times, times.size()))
	for i in times.size():
		left -= float(times[i])
		if left < 0.0:
			return _first(act) + i
	return _first(act) + times.size() - 1


func source(white: bool) -> Rect2:
	var f: int = frame()
	return Rect2(Vector2(f % COLS, floori(float(f) / COLS) + (_rows if white else 0)) * cell, cell)


## 방금 때림. 큰 기술이면 (여럿이 맞아 여러 번 불려도) 내려치기 한 번
func strike(toward_x: float) -> void:
	if act == "turn" or act == "strike":
		return
	if _winding and _tags.has("strike"):
		_winding = false
		play("strike")
	else:
		super.strike(toward_x)
	look(toward_x)


## 고유 기술의 예고 시작 · 끝. 끊겼으면 내려치지 않고 팔을 내림
func raise(on: bool, broke: bool = false) -> void:
	_raised = on
	if broke and _winding:
		_winding = false
		if not act in ["down", "kneel"]:
			play("idle")


func hurt() -> void:
	if act in ["idle", "walk", "pray"]:  # 공격 · 모으기 · 쓰러짐은 안 끊음
		play("hit")


## 쓰러진 몸의 진하기
func fade() -> float:
	return lerpf(1.0, FADE_TO, clampf((t - FADE_AFTER) / FADE_SECONDS, 0.0, 1.0))


func follow(unit: DarkUnit, logic: DarkBattleLogic, dt: float) -> void:
	if not unit.entered:  # 추적자: 들어온 뒤부터
		return
	var lit: bool = logic.is_lit(unit.pos)
	if not _placed or shown.distance_to(unit.pos) > 120.0:
		shown = unit.pos + aside
		_last_pos = unit.pos
		_last_hp = unit.hp
		_last_flare = logic.flare_cd
		_last_judge = unit.judge_cd
		glow = 1.0 if lit else 0.0
		_placed = true
	shown = shown.lerp(unit.pos + aside, 1.0 - exp(-dt * 12.0))
	glow = move_toward(glow, 1.0 if lit else 0.0, dt * 4.0)
	var step: Vector2 = unit.pos - _last_pos
	_last_pos = unit.pos
	_walk_left = maxf(_walk_left - dt, 0.0)
	if step.length() > unit.speed * logic.dark.tick * 0.4:
		_walk_left = 0.22
		if not act in ["attack", "strike", "cast"]:
			look(step.x)
	var lost: bool = unit.hp < _last_hp
	_last_hp = unit.hp
	var tracker: bool = unit.role == DarkTypes.Role.TRACKER
	var threw: bool = tracker and logic.flare_cd > _last_flare + 0.5
	_last_flare = logic.flare_cd
	var flared: bool = unit.tag == "judge" and unit.judge_cd > _last_judge + 0.5
	_last_judge = unit.judge_cd
	if _off != null:
		tex = _off if (logic.flare_cd > 0.0 if tracker else unit.torch_off > 0.0) else _on
	if unit.hp <= 0 or unit.subdued:
		play("kneel" if unit.subdued and _tags.has("kneel") else "down")
		t += dt
		return
	if act in ["down", "kneel"]:
		play("idle")
	if unit.is_held():  # 굳음 · 기절: 그 자세로 멈춤 (모으던 큰 기술 · 기도는 끊김)
		_winding = false
		if act in ["cast", "pray"] or (act == "attack" and not _struck):
			play("idle")
		return
	t += dt * (clampf(unit.speed / FAST_WALK, 1.0, 2.0) if act == "walk" else 1.0)
	if _tags.has("turn"):  # 포탑: 늘 빛의 방향
		_yaw = unit.beam_angle
		face = 1
		play("turn")
		return
	if unit.wind_left > 0.0 or _raised:  # 큰 기술을 모으는 중: 전용 동작이 없으면 무기를 치켜든 채
		_winding = true
		if _tags.has("cast"):
			play("cast")
		else:
			if act != "attack" or _struck:
				play("idle")
				play("attack")
			t = minf(t, windup() - 0.001)
		return
	if _winding:  # 다 모음: 아무도 안 맞아도 내려침
		_winding = false
		if _tags.has("strike"):
			play("strike")
		else:
			super.strike(float(face) * 10.0)
	if threw:
		super.strike(-10.0 if unit.pos.x > logic.lord_place().x else 10.0)
	if flared and _tags.has("flare"):
		play("flare")
	if lost:
		hurt()
	if act == "attack":
		if _struck:
			if not done():
				return
		elif t < windup() + WAIT_SECONDS:
			return
	elif (act == "hit" or act in ONCE) and not done():
		return
	var foe: DarkUnit = _foe_in_reach(unit, logic)
	if foe != null and unit.attack_cd > 0.0 and unit.attack_cd <= windup() and _fights(unit):
		play("idle")
		play("attack")
		look(foe.pos.x - unit.pos.x)
	elif _tags.has("pray") and logic.praying(unit):
		play("pray")
	elif _walk_left > 0.0:
		play("walk")
	else:
		play("idle")
		if foe != null:
			look(foe.pos.x - unit.pos.x)


## 지금 칠 생각이 있는 적인가 (못 알아챔 · 도망 · 홀림 · 원래 안 싸우는 역할이면 무기를 안 듦)
func _fights(unit: DarkUnit) -> bool:
	return (unit.noticed or unit.is_ally()) and not unit.fleeing and unit.lured <= 0.0 			and not unit.role in [DarkTypes.Role.COWARD, DarkTypes.Role.PRIEST, DarkTypes.Role.TURRET, DarkTypes.Role.TRACKER]
