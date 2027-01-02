class_name DarkActor
extends RefCounted
## 새 전투 무대에 서는 그림 하나 (C-225): 영주 · 이름 있는 동료의 도트 인물 (hero_night). 보이기만 하고 규칙은 안 바꿈.
## 웹으로 치면 스프라이트 시트 + 지금 재생 중인 CSS 애니메이션 상태.
## 그림은 assets/pixel/battle/hero/이름.png: 144 × 116 칸이 가로 7개, 위 5줄 = 동작 35장, 아래 5줄 = 같은 자세의 흰 실루엣 (art/source/battle_ui/hero_export.lua)

const CELL := Vector2(144, 116)
const COLS: int = 7
const WHITE_ROW: int = 5
## 칸 안의 발 자리 · 선 자세에서 발부터 머리 위까지 (그림 픽셀)
const FOOT := Vector2(54, 108)
const TALL: float = 84.0
## 동작: 첫 장 번호 (0부터) · 한 장마다의 초 (원본 .aseprite의 프레임 시간)
const FIRST: Dictionary = {"idle": 0, "attack": 8, "walk": 20, "hit": 28, "down": 31, "cast": 8, "reveal": 8, "spent": 34}
const TIMES: Dictionary = {
	"idle": [0.14, 0.14, 0.14, 0.14, 0.14, 0.14, 0.14, 0.14],
	"attack": [0.07, 0.07, 0.07, 0.15, 0.05, 0.07, 0.10, 0.08, 0.08, 0.08, 0.08, 0.10],
	"bow": [0.08, 0.08, 0.07, 0.08, 0.12, 0.18, 0.06, 0.08, 0.10, 0.08, 0.08, 0.10],
	"walk": [0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10, 0.10],
	"hit": [0.06, 0.12, 0.10],
	"down": [0.10, 0.10, 0.12, 0.60],
	"cast": [0.06, 0.06, 0.08, 0.50],  # 영주가 스킬을 씀 (C-227): 공격 준비 자세 = 손을 치켜듦
	"spent": [1.5],  # 본모습이 풀림: 무릎 꿇고 숨을 고름 (사라지기 전까지)
	"reveal": [0.06, 0.06, 0.08, 0.85],  # 본모습: 날개가 펼쳐지는 동안
}
## 공격이 닿는 장 (공격 12장 중 0부터): 근접 · 활
const STRIKE: int = 4
const STRIKE_BOW: int = 6
const BOWS: Array[String] = ["bram", "sera"]
## 준비 자세까지 갔는데 공격이 안 나가면 (적이 물러남) 이만큼 기다렸다 풀기
const WAIT_SECONDS: float = 0.3

var id: String
var tex: Texture2D
## 칸 · 발 자리 · 키: 적 (DarkFoeActor, C-229)은 저마다 다름
var cell: Vector2 = CELL
var foot: Vector2 = FOOT
var tall: float = TALL
## 겹치지 않게 비켜 그리는 폭 (그림 픽셀) · 비켜 선 만큼 (무대 좌표, DarkStageView가 정함). 규칙의 자리는 안 바뀜 (C-229)
var wide: float = 46.0
var aside: Vector2 = Vector2.ZERO
var act: String = "idle"
var t: float = 0.0
## 1 = 오른쪽 · −1 = 왼쪽 (원본은 오른쪽)
var face: int = 1
## 무대에 보이는 자리 (규칙은 0.1초마다 움직이므로 그 사이를 부드럽게 이음)
var shown: Vector2 = Vector2.ZERO
## 불빛에 물든 정도 0 ~ 1
var glow: float = 0.0
## 한 색 실루엣으로 그림 (투명 = 보통 그림) · 크기 배율 (시작 전투 C-226의 임시 그림)
var flat: Color = Color.TRANSPARENT
var size: float = 1.0
## 몸 둘레 한 줄의 색 (편 표시, DarkStageView가 정함. 투명 = 없음)
var rim: Color = Color.TRANSPARENT
var _struck: bool = false
var _placed: bool = false
var _last_pos: Vector2 = Vector2.ZERO
var _walk_left: float = 0.0
var _last_hp: int = 0


func _init(p_id: String) -> void:
	id = p_id
	tex = DarkHud.tex("hero/" + id)


func _times() -> Array:
	return TIMES["bow" if act == "attack" and BOWS.has(id) else act]


## 무대에 한 번이라도 세웠나 (그 전엔 보이는 자리가 없음)
func is_placed() -> bool:
	return _placed


static func sum(list: Array, count: int) -> float:
	var total: float = 0.0
	for i in count:
		total += float(list[i])
	return total


## 공격 시작부터 닿기까지의 초
func windup() -> float:
	return sum(TIMES["bow"], STRIKE_BOW) if BOWS.has(id) else sum(TIMES["attack"], STRIKE)


## 이 그림에 있는 동작인가
func knows(p_act: String) -> bool:
	return FIRST.has(p_act)


func play(p_act: String) -> void:
	if act != p_act:
		act = p_act
		t = 0.0
		_struck = false


## 한 번짜리 동작 (공격 · 맞음)이 끝났나
func done() -> bool:
	return t >= sum(_times(), _times().size())


## 방금 때림: 닿는 장부터 이어서 (규칙의 피해가 난 순간 = 닿는 장)
func strike(toward_x: float) -> void:
	act = "attack"
	t = windup() + 0.001
	_struck = true
	look(toward_x)


func hurt() -> void:
	if act != "attack" and act != "down":
		act = "hit"
		t = 0.0


func look(dx: float) -> void:
	if absf(dx) > 1.0:
		face = 1 if dx > 0.0 else -1


## 지금 그릴 장 (시트 번호, 0부터)
func frame() -> int:
	var times: Array = _times()
	var left: float = t if act != "attack" or _struck else minf(t, windup() - 0.001)  # 아직 안 때렸으면 닿기 직전 자세에서 기다림
	if act == "idle" or act == "walk":
		left = fmod(t, sum(times, times.size()))
	for i in times.size():
		left -= float(times[i])
		if left < 0.0:
			return int(FIRST[act]) + i
	return int(FIRST[act]) + times.size() - 1


func source(white: bool) -> Rect2:
	var f: int = frame()
	return Rect2(Vector2(f % COLS, floori(float(f) / COLS) + (WHITE_ROW if white else 0)) * CELL, CELL)


## 동료 한 명을 따라감: 걸음 · 공격 준비 · 맞음 · 쓰러짐을 유닛 상태에서 읽음
func follow(unit: DarkUnit, logic: DarkBattleLogic, dt: float) -> void:
	if not _placed or shown.distance_to(unit.pos) > 120.0:
		shown = unit.pos + aside
		_last_pos = unit.pos
		_last_hp = unit.hp
		glow = 1.0 if logic.is_lit(unit.pos) else 0.0
		_placed = true
	shown = shown.lerp(unit.pos + aside, 1.0 - exp(-dt * 12.0))
	glow = move_toward(glow, 1.0 if logic.is_lit(unit.pos) else 0.0, dt * 4.0)
	var step: Vector2 = unit.pos - _last_pos
	_last_pos = unit.pos
	_walk_left = maxf(_walk_left - dt, 0.0)
	if step.length() > unit.speed * logic.dark.tick * 0.4:  # 서로 밀려난 작은 움직임은 걸음으로 안 침
		_walk_left = 0.22
		if act != "attack":
			look(step.x)
	var lost: bool = unit.hp < _last_hp
	_last_hp = unit.hp
	if unit.hp <= 0:
		play("down")
		t += dt
		return
	if act == "down":
		play("idle")
	if unit.is_held():  # 굳음 · 기절: 그 자세로 멈춤
		if act == "attack" and not _struck:
			play("idle")
		return
	t += dt
	if lost:
		hurt()
	if act == "attack":
		if _struck:
			if not done():
				return
		elif t < windup() + WAIT_SECONDS:
			return
	elif act == "hit" and not done():
		return
	var foe: DarkUnit = _foe_in_reach(unit, logic)
	if foe != null and unit.attack_cd > 0.0 and unit.attack_cd <= windup() and unit.pulling <= 0.0:
		play("idle")
		play("attack")
		look(foe.pos.x - unit.pos.x)
	elif _walk_left > 0.0:
		play("walk")
	else:
		play("idle")
		if foe != null:
			look(foe.pos.x - unit.pos.x)


func _foe_in_reach(unit: DarkUnit, logic: DarkBattleLogic) -> DarkUnit:
	var best: DarkUnit = null
	for other in logic.stage_units:
		if other.team != unit.team and other.on_stage() and unit.pos.distance_to(other.pos) <= unit.attack_range + 2.0 \
				and (best == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(best.pos)):
			best = other
	return best
