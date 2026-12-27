# C-314 · 포로 피 뽑기 컷신 (글 없이 그림만) (2026-12-25)

- 상태: ⬜ 확정 (2026-12-25)
- 요청이 바뀐 차례 (맨 아래가 지금 것):
  - 19:48 「포로들 피뽑을때 묘사가 있었으면 해 다키스트 던전처럼」 → ~~지하실 지도가 어두워지며 해설 글~~
  - 20:13 참고 그림 + 「이런건데 좀 어둡고 딥하게 칼로 피빼는 느낌」 → ~~입체 조명 느낌의 컷신 42장 + 해설 두 줄~~
  - 20:37 「글은 없이 그림으로만 할건데 너무 3d 느낌이다 2d 로 좀 고어하게」 → 글 없음 (그대로) · ~~팔을 긋고 그릇에 피가 차는 평면 도트 45장~~
  - **20:50 「집사가 칼을든다 겁에질린 얼굴을하는 포로 그리고 소리를 지른다(정면) 이렇게 바꿔주고 도트 너무 투박하고 허접해」 → 장면 셋 (칼 → 겁 → 비명), 두 배 촘촘한 도트 34장 (그대로)**
  - **21:06 「포로 좀더 디테일하게 이빨도 그렇고 조금 부자연스러워」 → 포로 정면 그림 (겁 · 비명 · 어두워짐)만 새로 그림. 세바스 장면 · 길이 · 코드는 그대로**
  - **21:20 다키스트 던전 그림 + 「이렇게 안돼? 그림체」 → 도트를 버리고 굵은 잉크 선의 만화 그림으로 세 장면을 모두 새로 그림**
  - **21:39 손 · 팔꿈치에 표시하고 「부자연스러워」 → 손과 팔을 뼈대부터 다시 그림 · 21:40 밝기 「어둡게」 고름**
- 왜: 포로의 피를 뽑아도 숫자 한 줄뿐이라 무게가 없어요.
- **숫자는 하나도 안 바뀜** (피 +2 · 2 · 3, 건강 −20, 하루 한 가지, 죽으면 저울 −1).
- 다키스트 던전과 참고 그림은 느낌 · 구도만 참고. 그 게임들의 그림 · 문장 · 소리는 쓰지 않음.
- 순서: C-312 · C-313 다음. 먼저 해도 깨지지 않음.
- 미리보기 (게임 사본에 시험으로 넣고 찍은 화면): `docs/art/preview/prisoner-drain.gif` (처음 → 보통 → 마지막 차례로) · `prisoner-drain.png`
- **그림은 다 그려 둠**: `docs/art/prisoner-drain/frames/00.jpg` ~ `19.jpg` (1920 × 1080, 20장, 모두 7 MB). 만든 스크립트도 같은 폴더.
- ~~`drain.png` (도트 34장) · `paint.py` · `scene.py` · `seq.py` · `sheet.py`~~ 는 옛 도트 판. 쓰지 않으니 지움 (할 일에 있음)
- 영향 문서: `systems/dungeon.md` 3장 · `systems/screens.md` ⑰ · `game-plan.md` D8

## 21:20 ~ 21:40에 바뀐 것 (전 → 후)

| | 전 (21:06, 도트) | 후 (지금) |
| --- | --- | --- |
| 그림체 | ~~576 × 240 도트, 잔 붓질~~ | **잉크 만화**: 굵기가 변하는 검은 선, 납작한 색, 짧은 빗금, 화면 절반 이상이 검은 그림자 |
| 크기 | ~~가운데 띠 (위아래 검은 띠)~~ | **화면 가득 1920 × 1080** |
| 색 | ~~128색~~ | 검정 · 붉은 벽돌 · 바랜 살색 · 피. 벽돌은 어둡게 (사용자가 고름) |
| 공포를 보이는 법 | ~~눈 · 이빨 · 땀을 자세히~~ | 눈구멍은 그늘에 묻고 눈빛만, 이는 밝은 조각 몇 개만. **두 손의 자세**로 보임 |
| 포로 손 | — | 겁 = 한 손은 막고 한 손은 옷을 움켜쥠 (벽에 칼 그림자). 비명 = 쇠사슬에 두 팔이 당겨짐 |
| 움직임 | ~~장마다 다시 그린 34장~~ | 20장 + 코드가 천천히 다가가고 (겁), 비명 때 화면을 흔듦 |
| 세바스 | ~~대화창 원화를 다시 칠함~~ | 같은 그림체로 새로 그림 (은발 · 외알 안경 · 콧수염 · 붉은 조끼 · 흰 장갑 그대로) |

손을 다시 그릴 때 지킬 것: 손바닥이 보이면 **엄지는 얼굴 쪽**, 손가락은 손바닥 길이만큼, 어깨 → 팔꿈치 → 손목은 한 덩어리로.

## 바뀌는 규칙 (전 → 후)

| | 전 | 후 |
| --- | --- | --- |
| [피 뽑기]를 누르면 | ~~감옥 창에 결과 한 줄만~~ | **컷신** → 끝나면 감옥 창에 결과 한 줄 (그대로) |
| 시계 | — | 컷신 동안 멈춤 |
| 건너뛰기 | — | 아무 데나 클릭 · Space · Enter · Esc 한 번이면 바로 끝. 피와 건강은 이미 계산돼 있어 달라지지 않음 |
| 건강 20 이하인 포로의 버튼 도움말 | ~~피 +2, 건강 −20~~ | 피 +2, 건강 −20 + **「이번에 뽑으면 죽어요」** 한 줄 |

## 컷신

화면 가득 그림 한 장씩. 벽돌 감옥, 빛은 왼쪽에서만. 모든 포로가 같은 얼굴 (긴 앞머리, 손목 쇠고랑, 누더기).

| 언제 | 보이는 것 | 길이 |
| --- | --- | --- |
| **처음** (저장마다 한 번) | 칼을 들어 올림 → 날을 따라 빛이 지나감 → 겁에 질린 얼굴이 떨며 다가옴 → 비명, 피가 튐 | 3.7초 |
| **보통** | 이미 든 칼에 빛이 지나감 → 겁 → 비명 | 3.2초 |
| **마지막** (건강 0) | 칼 → 겁 → 비명 → 비명이 끊기고 고개가 떨어지며 어두워짐 | 4.1초 |

| 묶음 | 장 번호 | 한 장 | 확대 |
| --- | --- | --- | --- |
| 칼을 올림 `RAISE` | 0 ~ 3 | 0.11초 | 1.03 |
| 날의 빛 `GLINT` | 4 ~ 7 | 0.15초 | 1.03 → 1.08 |
| 겁에 질림 `FEAR` | 8 ~ 11, 두 번 | 0.14초 | 1.03 → 1.14 (다가감) |
| 비명 `SCREAM` | 12 ~ 16 | 0.12초 | 1.18 → 1.06, 0.7초 동안 흔들림 |
| 어두워짐 `LAST` | 17 ~ 19 | 0.3초 | 1.06 → 1.04, 밝기 15%까지 |
| 머무는 동안 떨림 `SHIVER` | 15 · 16 번갈아 | 0.1초 | — |

- 매번 길게 보여 주지 않는 까닭: 하루에 포로 수만큼 (최대 7번) 누르는 버튼이라서.
- 소리: 있는 `blood_drain.wav`를 낮고 작게, 비명과 함께 피가 튈 때 한 번. 비명 소리는 아직 없음 (목소리 파일이 없음).
- 화면 번쩍임 없음. 비명 때만 그림이 22점 안에서 흔들리다 잦아듦.
- 그림은 뒤에서 미리 읽음 (`load_threaded_request`): 버튼을 누른 순간 멈칫하지 않게.
- **잔인함의 선**: 피의 양과 색으로만 세게. 잘린 몸 · 속살이나 뼈 · 내장은 그리지 않음.
- 그림을 더 그릴 때: `ink.py` (붓 · 벽) · `hands.py` (손 · 팔) · `sebas.py` · `fear.py` · `scream.py` (장면) · `frames.py` (20장). 다시 만들기 = `python3 docs/art/prisoner-drain/frames.py 나갈폴더` (Pillow · numpy, 30초쯤).
- 지하실 밖에서 연 감옥 창 (할 일의 [감옥 보기])에서도 똑같이 나옴.

## 코드

2026-12-25 PC 코드에 맞춰 시험한 것. 줄 번호가 밀렸으면 함수 이름으로 찾아요.

### 새 파일 `scripts/ui/drain_scene.gd`

```gdscript
class_name DrainScene
extends Control
## 포로 피 뽑기 컷신 (C-314): 화면 가득 잉크 그림 20장 (1920 × 1080, assets/cutscene/drain/00 ~ 19.jpg). 글은 없음.
## 세바스가 칼을 듦 → 겁에 질린 포로 얼굴 (정면) → 비명. 처음 = 칼을 올리는 것부터 · 마지막 = 비명이 끊기고 어두워짐.
## 넘기기: 클릭 · Space · Enter · Esc 한 번이면 바로 끝. 웹으로 치면 그림 몇 장을 확대하며 넘기는 모달.

signal finished

const PATH: String = "res://assets/cutscene/drain/%02d.jpg"
const PICTURE := Vector2(1920, 1080)
## 묶음: [첫 장, 장 수, 한 장 초, 되풀이, 처음 확대, 끝 확대]
const RAISE: Array = [0, 4, 0.11, 1, 1.03, 1.03]   # 칼을 들어 올림
const GLINT: Array = [4, 4, 0.15, 1, 1.03, 1.08]   # 날을 따라 빛이 지나감
const FEAR: Array = [8, 4, 0.14, 2, 1.03, 1.14]    # 겁에 질린 얼굴로 천천히 다가감
const SCREAM: Array = [12, 5, 0.12, 1, 1.18, 1.06] # 비명, 피가 튐
const LAST: Array = [17, 3, 0.3, 1, 1.06, 1.04]    # 비명이 끊기고 어두워짐
## 머무는 동안 비명 끝 두 장을 번갈아 (떨림)
const SHIVER: Array = [15, 2, 0.1]
const FADE_IN: float = 0.2
const FADE_OUT: float = 0.35
## 다 나온 뒤 머무는 초
const HOLD: float = 0.9
## 비명 때 화면이 흔들리는 크기 (그림 점)와 잦아드는 초
const SHAKE: float = 22.0
const SHAKE_TIME: float = 0.7

## [장 번호, 끝나는 초, 확대]
var _plan: Array = []
var _t: float = 0.0
var _length: float = 0.0
## 피 소리를 낼 때 (초) → 낸 것은 지움
var _blood_at: Array[float] = []
var _scream_at: float = 0.0
## 어두워지기 시작하는 초 (마지막이 아니면 -1)
var _dark_at: float = -1.0
var _player: AudioStreamPlayer


func setup(info: Dictionary) -> void:
	name = "DrainScene"
	var parts: Array = [GLINT, FEAR, SCREAM]
	if bool(info.get("first", false)):
		parts = [RAISE, GLINT, FEAR, SCREAM]
	if bool(info.get("dead", false)):
		parts.append(LAST)
	var at: float = 0.0
	for part: Array in parts:
		if part == SCREAM:
			_scream_at = at
			_blood_at.append(at + float(part[2]))
		if part == LAST:
			_dark_at = at
		var steps: int = int(part[1]) * int(part[3])
		for i in steps:
			at += float(part[2])
			_plan.append([int(part[0]) + i % int(part[1]), at, lerpf(float(part[4]), float(part[5]), float(i) / maxi(1, steps - 1))])
	_length = at + HOLD


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	for p: Array in _plan:   # 뒤에서 미리 읽어 둠 (누른 순간 멈칫하지 않게)
		ResourceLoader.load_threaded_request(PATH % int(p[0]))
	if DisplayServer.get_name() != "headless":
		_player = AudioStreamPlayer.new()
		_player.stream = load("res://assets/audio/sfx/blood_drain.wav")
		_player.pitch_scale = 0.6
		add_child(_player)


func _process(delta: float) -> void:
	_t += delta
	while not _blood_at.is_empty() and _t >= _blood_at[0]:
		_blood_at.pop_front()
		var volume: float = get_node("/root/GameState").sfx_volume  # 이름으로 바로 쓰면 이 클래스를 쓰는 --script 테스트가 못 읽음
		if _player != null and volume > 0.001:
			_player.volume_db = linear_to_db(volume) - 8.0
			_player.play()
	if _t >= _length:
		close()
	queue_redraw()


## 지금 보일 장
func frame() -> int:
	for p: Array in _plan:
		if _t < float(p[1]):
			return int(p[0])
	var end: int = int(_plan[-1][0])
	if end >= int(LAST[0]):
		return end
	return int(SHIVER[0]) + int(_t / float(SHIVER[2])) % int(SHIVER[1])


## 지금 확대 (다음 장 확대까지 고르게 이어서 끊겨 보이지 않게)
func zoom() -> float:
	var from: float = 0.0
	for i in _plan.size():
		var to: float = float(_plan[i][1])
		if _t < to:
			var next: float = float(_plan[i][2])
			if i + 1 < _plan.size() and int(_plan[i + 1][0]) / 4 == int(_plan[i][0]) / 4:
				next = float(_plan[i + 1][2])
			return lerpf(float(_plan[i][2]), next, (_t - from) / (to - from))
		from = to
	return float(_plan[-1][2])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var k: float = minf(size.x / PICTURE.x, size.y / PICTURE.y)
	var off: Vector2 = ((size - PICTURE * k) / 2.0).round()
	var light: float = clampf(minf(_t / FADE_IN, (_length - _t) / FADE_OUT), 0.0, 1.0)
	if _dark_at >= 0.0 and _t > _dark_at:
		light *= lerpf(1.0, 0.15, clampf((_t - _dark_at) / (_length - _dark_at - FADE_OUT), 0.0, 1.0))
	var part: Vector2 = PICTURE / zoom()
	var room: Vector2 = (PICTURE - part) / 2.0
	var shake: float = SHAKE * clampf(1.0 - (_t - _scream_at) / SHAKE_TIME, 0.0, 1.0) if _t >= _scream_at else 0.0
	var move := Vector2(sin(_t * 71.0), cos(_t * 59.0)) * shake
	var picture: Texture2D = load(PATH % frame())
	draw_texture_rect_region(picture, Rect2(off, PICTURE * k), Rect2(room + move.clamp(-room, room), part), Color(light, light, light))
	var spot: Vector2 = off + Vector2(PICTURE.x * k - 200.0, 1050.0 * k)
	var letter: int = roundi(24.0 * k)
	draw_string_outline(ThemeDB.fallback_font, spot, "건너뛰기  Space", HORIZONTAL_ALIGNMENT_RIGHT, 184.0, letter, 4, Color(0, 0, 0, 0.8))
	draw_string(ThemeDB.fallback_font, spot, "건너뛰기  Space", HORIZONTAL_ALIGNMENT_RIGHT, 184.0, letter, Color(MoonTheme.INK3, 0.9))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		close()


## 컷신이 떠 있는 동안 키는 모두 여기서 먹음 (뒤 화면의 단축키가 안 눌리게)
func _input(event: InputEvent) -> void:
	if not event is InputEventKey and not event is InputEventJoypadButton:
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and (event.is_action("ui_accept") or event.is_action("ui_cancel")):
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	finished.emit()
	queue_free()
```

### 고치는 곳 둘 (`castle_logic.gd` · `territory_scene.gd`)

```diff
--- a/scripts/territory/castle_logic.gd
+++ b/scripts/territory/castle_logic.gd
@@ -38,4 +38,8 @@
 ## 집사 보고에 넣을 새벽 일 (advance_day가 가져감)
 var lines: Array[String] = []
+## 이 저장에서 피를 뽑아 본 적이 있나 (처음 한 번은 긴 컷신)
+var drained_once: bool = false
+## 방금 뽑은 피 (DrainScene이 씀): {first 이 저장에서 처음, dead 이번에 죽음}
+var last_drain: Dictionary = {}
 var next_id: int = 1
 var _t: WeakRef
@@ -202,4 +206,5 @@
 	var p: Dictionary = prisoner_by_id(id)
 	p.acted_day = t.day
+	last_drain = {}
 	var text: String = ""
 	match action:
@@ -213,4 +218,6 @@
 			t.gain("blood", donated)
 			p.health -= r.prisoner_donate_health
+			last_drain = {"dead": p.health <= 0, "first": not drained_once}
+			drained_once = true
 			text = "%s에게서 피 %d를 짜냈습니다. (건강 %d)" % [p.name, donated, maxi(p.health, 0)]
 			if p.health <= 0:
@@ -716,5 +723,5 @@
 		"bought_gear": bought_gear.duplicate(true),
 		"oath_kind": oath_kind, "oath_count": oath_count, "oath_day": oath_day, "lines": lines.duplicate(), "next_id": next_id,
-		"parts": parts.duplicate(), "memory_drunk": memory_drunk.duplicate()}
+		"parts": parts.duplicate(), "drained_once": drained_once, "memory_drunk": memory_drunk.duplicate()}
 
 
@@ -728,4 +735,6 @@
 			prisoners[-1].reveal_day = int(p.get("reveal_day", 0))
 	intel = int(d.get("intel", 0))
+	drained_once = bool(d.get("drained_once", false))
+	last_drain = {}
 	parts.clear()
 	var saved_parts: Dictionary = d.get("parts", {})
--- a/scripts/territory/territory_scene.gd
+++ b/scripts/territory/territory_scene.gd
@@ -4412,4 +4412,6 @@
 				var run_it: Callable = func() -> void:
 					_last_result = castle.prisoner_action(id, action)
+					if action == "donate" and not castle.last_drain.is_empty():
+						_play_drain(castle.last_drain)
 					_refresh()
 				# 포로가 사라지는 선택은 확인 창 (C-071 ⑤): 몸값 · 팔기 · 처형
@@ -4425,4 +4427,19 @@
 
 
+## 피 뽑기 컷신 (C-314): 보는 동안 시계 멈춤 (_cutscene으로 셈). 숫자는 이미 끝났으니 건너뛰어도 그대로
+func _play_drain(info: Dictionary) -> void:
+	var layer := CanvasLayer.new()
+	layer.layer = 24
+	add_child(layer)
+	var cut := DrainScene.new()
+	cut.setup(info)
+	_cutscene = cut
+	cut.finished.connect(func() -> void:
+		if _cutscene == cut:
+			_cutscene = null
+		layer.queue_free())
+	layer.add_child(cut)
+
+
 func _prisoner_tip(action: String, p: Dictionary) -> String:
 	var r: TerritoryRules = _t.rules
@@ -4431,5 +4448,5 @@
 			return "다음 밤 필드 정보 +%d (숨은 곳이 보임) · 저울 −%d" % [r.interrogation_intel if _t.castle.has_part("interrogation_room") else 1, r.scale_interrogate]
 		"donate":
-			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood, r.prisoner_donate_health]
+			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood, r.prisoner_donate_health] + ("\n이번에 뽑으면 죽어요" if int(p.health) <= r.prisoner_donate_health else "")
 		"ransom":
 			return "금화 %d (풀어 줌)" % int(r.ransom.get(p.enemy, 0)) if r.ransom.has(p.enemy) else "몸값을 낼 곳이 없음"
```

### 새 테스트 `tests/test_drain_scene.gd`

```gdscript
extends SceneTree
## 피 뽑기 컷신 (C-314): 처음 · 보통 · 마지막에 맞는 그림 묶음이 나오는지, 표시가 저장되는지
## 실행: Godot --headless --path . --script res://tests/test_drain_scene.gd

var _fails: int = 0


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _frames(info: Dictionary) -> Array[int]:
	var scene := DrainScene.new()
	scene.setup(info)
	var seen: Array[int] = []
	while scene._t < scene._length:
		if not seen.has(scene.frame()):   # 머무는 동안 떠는 두 장은 한 번만 셈
			seen.append(scene.frame())
		scene._t += 0.01
	scene.free()
	return seen


func _range(from: int, to: int) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(from, to))
	return out


func _initialize() -> void:
	_check("보통 = 칼 → 겁 → 비명 (4 ~ 16장)", _frames({"first": false, "dead": false}) == _range(4, 17))
	_check("처음 = 칼을 올리는 것부터 (0 ~ 16장)", _frames({"first": true, "dead": false}) == _range(0, 17))
	_check("마지막 = 어두워질 때까지 (4 ~ 19장)", _frames({"first": false, "dead": true}) == _range(4, 20))
	for i in 20:
		_check("그림 %02d" % i, ResourceLoader.exists(DrainScene.PATH % i))
	var t := TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres"))
	var c: CastleLogic = t.castle
	c.add_prisoner("bandit")
	c.add_prisoner("bandit")
	c.prisoner_action(c.prisoners[0].id, "donate")
	_check("첫 번째는 first", c.last_drain == {"dead": false, "first": true})
	c.prisoners[1].health = 20
	c.prisoner_action(c.prisoners[1].id, "donate")
	_check("건강 20에서 뽑으면 dead, first 아님", c.last_drain == {"dead": true, "first": false})
	print("전체 통과" if _fails == 0 else "%d개 실패" % _fails)
	quit(_fails)
```

## 없어지는 말

- 기준 문서에는 없음 (더하기만 함). 이 파일의 옛 판에만 있던 `drain_lines` · `DrainLines`는 코드에 없어야 함

## 할 일

- [ ] `docs/art/prisoner-drain/frames/`의 20장을 `assets/cutscene/drain/`으로 복사 → 에디터를 한 번 열어 임포트 (안 하면 그림이 null)
- [ ] 생긴 `assets/cutscene/drain/*.jpg.import` 20개에서 `compress/mode=1` (손실) · `compress/lossy_quality=0.88`로 고치고 다시 임포트 (안 하면 게임 용량이 크게 늚. 손실이면 모두 4 MB쯤)
- [ ] 옛 도트 판 지우기: `docs/art/prisoner-drain/`의 `drain.png` · `paint.py` · `scene.py` · `seq.py` · `sheet.py`, `docs/art/preview/prisoner-drain-before-after.png` (이미 구현했다면 `assets/pixel/cutscene/drain.png`도)
- [ ] `scripts/ui/drain_scene.gd` · `tests/test_drain_scene.gd` 만들기
- [ ] 두 파일 고치기 (위 diff). 저장에 `drained_once` 하나가 늘고, 옛 저장은 없으면 false (긴 컷신이 한 번 나옴)
- [ ] `tests/ui_territory_click.gd`에 추가: 지하실 감옥 창에서 [피 뽑기] → `DrainScene`이 뜨고 피 +2 · 컷신 동안 시계 멈춤 · 클릭과 Esc로 닫히고 **감옥 창은 그대로** · 건강 20인 포로를 뽑으면 포로 수가 줄고 에러 없음
- [ ] `dungeon.md` 3장 표 아래에 「피 뽑기 컷신」 한 묶음 (컷신 표 · 잔인함의 선)
- [ ] `screens.md` ⑰ 「감옥」 줄 아래에 한 줄: 피 뽑기 = 전체 화면 컷신, 글 없음 (처음 3.7 · 보통 3.2 · 마지막 4.1초), 한 번 누르면 끝 · 건강 20 이하 도움말
- [ ] `game-plan.md` D8에 「(피 뽑기는 글 없는 잉크 그림 컷신, C-314)」
- [ ] `CLAUDE.md` 테스트 목록에 `test_drain_scene.gd`

## 임시 값 (구현 때 `C-004`에 한 줄)

한 장 시간과 확대 (`DrainScene`의 묶음 다섯과 떨림), 머무는 0.9초, 흔들림 22점 · 0.7초, 소리 −8 dB.

## 확인

- 테스트: `test_drain_scene` · `test_territory_logic` · `test_save_migrate` · `ui_territory_click` · `ui_research_click`
- 사람 적을 [제압]으로 잡아 온 날 낮 → 영주 집 [지하실] → 감옥 → [피 뽑기]: 처음이라 칼을 들어 올리는 것부터
- 다른 포로를 뽑으면 이미 칼을 든 데서 시작 (짧게). 아무 때나 한 번 누르면 바로 감옥 창으로
- 컷신에 「건너뛰기 Space」 말고 글자가 없음
- 창을 넓적하게 · 좁게 바꿔도 그림이 찌그러지지 않고 남는 곳은 검정
- 한 포로를 닷새 뽑으면 다섯 번째에 비명이 끊기고 화면이 어두워진 뒤 포로가 사라짐
