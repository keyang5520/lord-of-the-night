# C-316 · 안내 고리가 잘 보이게 (어두운 테두리 + 화살표 + 둘레 살짝 어둡게)

- 상태: 🔨 구현 끝 · 사용자 확인 뒤 정리 (2026-12-25)
- 요청: 신호진 2026-12-25 22:04 「노란색 원이 잘안보이는거 같아 튜토리얼때」 · 22:13 「주변 살짝 어두워 지는거 넣어줘」
- 기준 문서: `systems/screens.md` ⑧-2 (서장 1장 · 처음 하는 일), `game-plan.md` G2 튜토리얼
- 그림: `docs/art/guide-ring/before-after.png` (고치기 전과 뒤) · `methods.png` (방법 비교) · `motion.gif` (움직임)

## 왜 안 보였나 (게임을 띄워 확인)

1. **반쯤 투명해짐**: 「처음 하는 일」 고리는 진하기가 0.2 ~ 1.0을 오가서, 흐린 순간엔 거의 사라짐 (`first_guide.gd` `_draw_ring`의 `0.6 + 0.4 × sin`).
2. **배경과 같은 색**: 연한 금색 가는 선 (3)이 밝은 종이색 건설 바 · 주황 칸 위에 놓임. 창 색을 밝게 바꾼 (C-211 · C-217) 뒤로 더 묻힘.
3. **어두운 판 밑에 그려짐**: 서장 1장은 화면을 어둡게 하고 네모 구멍만 뚫는데, 고리가 그 판보다 아래층이라 구멍 밖으로 나온 부분이 같이 어두워짐.

## 전 → 후

| | 전 | 후 |
| --- | --- | --- |
| 진하기 | 처음 하는 일은 0.2 ~ 1.0으로 깜빡임 | **늘 1.0.** 밝기만 진한 금색 `ffb81c` ↔ 밝은 금색 `ffe27a`로 오감 |
| 선 | 금색 3 | **금색 4 + 안팎에 어두운 테두리 1.5씩** (`1c0f1e`) |
| 크기 | 바깥 끝이 대상에서 7까지 (여백 4 ± 1.5) | **바깥 끝 7 그대로** (C-240), 커졌다 작아졌다 하지 않음 |
| 화살표 | 없음 | **고리 위에서 아래를 가리키는 금색 화살표**, 6만큼 통통 뜀. 화면 위에 자리가 없으면 (영주 얼굴) 고리 아래에서 위를 가리킴 |
| 둘레 | 처음 하는 일 · 갈림길 종은 안 어두워짐 | **고리 둘레만 밝고 바깥은 35% 어둡게.** 경계는 60에 걸쳐 부드럽게, 0.3초에 켜지고 꺼짐 |
| 층 (서장 1장) | 어두운 판 밑 | **어두운 판 위, 세바스 말풍선 아래** |

- **둘레 어둡게** (22:13 추가):
  - 영지 · 밤 지도 · 전투 어디든 「처음 하는 일」과 서장 줄의 고리가 뜨면 같이 켜짐. **클릭은 안 막고 시계도 안 멈춤.**
  - **길어도 15초**: 갈림길 (60초) · 칙령 · 농사 (90초)처럼 오래 남는 고리는 15초 뒤 어둠만 걷히고 고리 · 화살표는 남음. 고리가 다음 곳으로 옮겨 가면 (칩 → 카드) 다시 15초.
  - 세바스 대화창 · 장 제목 · 연출이 뜨면 바로 꺼짐 (C-270).
  - 서장 1장 (꼭 따라가기): 이미 55% 어두운 단계는 **그대로** (겹쳐 어두워지지 않음). 화면을 안 막는 단계 (갈림길 종 등)는 고리 둘레만 살짝 어둡게. 칸 목록 · 가운데 창이 떠 있거나 고리가 화면 밖이면 없음.
  - 두 안내가 같이 쓰는 새 스크립트 `scripts/ui/ring_dim.gd` (`RingDim`).
- 모양 규칙 (거의 정사각형은 동그라미, 길쭉하면 둥근 네모)은 C-240 그대로.
- **화살표가 없는 곳**: 칸 「+」 목록의 줄 전체를 감싸는 네모 고리 (창 제목을 가리고, 가리킬 한 점이 없음).
- **갈림길 종**: 종 위 「면접 n명」 이름표를 안 가리게 화살표만 24 더 위로.
- 세바스 말풍선은 고리와 화살표를 둘 다 피함.
- 대화창 · 장 제목 · 연출 동안 숨는 것 (C-270), 누르면 사라지는 것, 15초 · 60초 · 90초는 그대로. 화살표는 고리와 같이 나오고 같이 사라지며, 클릭을 막지 않음.
- 전투의 「클릭!」 고리 (`dark_stage_view.gd`)는 안 바꿈: 이미 진하고, 어두운 바탕에 글자까지 있어 잘 보임.

## 고른 까닭 (방법 비교)

| 방법 | 좋은 점 | 나쁜 점 |
| --- | --- | --- |
| ① 굵게만 | 간단 | 밝은 칸 위에선 여전히 노랑 위 노랑. 대상 그림을 가림 |
| ② 어두운 테두리 | 밝은 곳 · 어두운 곳 모두 또렷 | 멀리 있으면 어디 있는지 늦게 찾음 |
| ③ 둘레 진하게 어둡게 (45%, 네모) | 눈에 띔 | 게임이 흐르는 중인데 다른 곳이 잘 안 보임 |
| ④ 테두리 + 화살표 | ②의 장점 + 움직임으로 바로 찾음, 고리 크기 그대로 | 화살표가 바로 위 36 높이를 잠깐 가림 |
| **⑤ ④ + 둘레 살짝 어둡게** (사용자가 고름) | 화면 어디에 있든 바로 눈이 감. 35%라 다른 곳도 읽힘 | 오래 켜 두면 답답함 → 15초까지만 |

## 없어지는 말

- `4 (± 1.5 깜빡임) 띄움 · 선 3`

## 할 일

- [ ] 아래 「고칠 코드」 대로 `scripts/ui/first_guide.gd` · `scripts/territory/territory_guide.gd` · 새 파일 `scripts/ui/ring_dim.gd`
- [ ] `tests/ui_guide_click.gd` 고리 크기 검사 옆에 추가: 화살표가 고리와 안 겹침 · 화면 맨 위 대상 (`LordButton`)은 화살표가 아래 · 종 단계에서 말풍선이 화살표와 안 겹침 · 고리가 뜨면 둘레가 어두워지고 15초 뒤 어둠만 꺼짐 · 어두운 동안 구멍 밖도 눌림 · 대화창이 뜨면 바로 꺼짐. 「사방 7까지」 검사는 그대로 통과해야 함
- [ ] `systems/screens.md` ⑧-2 「고리 모양」 줄: ~~대상에서 4 (± 1.5 깜빡임) 띄움 · 선 3~~ → 「바깥 끝은 대상에서 7, 금색 선 4 + 안팎 어두운 테두리 1.5 (흐려지지 않고 밝기만 오감) · 위에 통통 뛰는 화살표 (화면 위에 자리가 없으면 아래, 목록 고리는 없음) · 고리가 뜨면 둘레 바깥을 35% 어둡게 (길어도 15초, 클릭은 안 막음) (C-316)」
- [ ] 같은 장 「서장 1장」 줄에 「고리 · 화살표는 어두운 판 위」 추가
- [ ] `game-plan.md` G2 튜토리얼 줄에 「누를 곳은 테두리 있는 금색 고리 + 화살표, 둘레는 살짝 어둡게 (C-316)」 한 마디

## 확인

1. 새 게임 → [안내 받기]: 건축소 · 아래 바 칩 · 종 · 떠돌이 카드에 고리와 화살표가 또렷한지
2. 칸 「+」 목록이 열리면 네모 고리만 있고 화살표는 없는지
3. 2일 낮 할 일 상자의 서장 줄 누르기: 「모험」 칩 → 「길드」 카드로 고리와 화살표가 같이 옮겨 가는지
4. 밤 지도 첫 안내: 가장 가까운 칸에 고리와 화살표
5. 3번 · 4번과 갈림길 종에서 둘레가 살짝 어두워지고, 그동안 다른 버튼도 눌리는지. 15초 뒤 밝아지는지

> 사본에서 이 코드를 넣어 1152×648로 확인함 (고리 · 화살표는 1920×1080도). `ui_guide_click` · `ui_field_click` 통과. `ui_guide_click`은 고치기 전 코드에서도 「09:00 뒤 화면이 비면 연출 시작」 한 줄이 가끔 실패함 (같이 여러 개 돌릴 때 전 · 후 모두 나옴, 고리와 상관없음).

## 고칠 코드

`git apply`로 넣을 수 있는 차이. 숫자 (굵기 · 색 · 뛰는 폭 · 24 · 35% · 15초)는 임시 값.

```diff
--- a/scripts/ui/first_guide.gd
+++ b/scripts/ui/first_guide.gd
@@ -7,13 +7,22 @@
 ## 대사 · 기본 고리는 data/territory/guide.tres의 first 묶음. 본 안내 id는 영지 데이터 guide_done (런 저장에 들어감).
 
 const TABLE_PATH: String = "res://data/territory/guide.tres"
-const GOLD: Color = Color(1.0, 0.85, 0.35)
 ## 고리가 남는 초 (C-004 임시 값)
 const RING_SECONDS: float = 15.0
-## 고리 모양 (C-240, C-004 임시 값): 대상에서 띄우는 여백 ± 깜빡임 · 선 굵기 · 이 비율보다 길쭉하면 둥근 네모 · 그 모서리
-const RING_PAD: float = 4.0
-const RING_PULSE: float = 1.5
-const RING_WIDTH: float = 3.0
+## 고리 모양 (C-240 · C-316): 바깥 끝 = 대상에서 RING_OUT. 그 안에 어두운 테두리 · 금색 선 · 어두운 테두리 (흐려지지 않음)
+const RING_OUT: float = 7.0
+const RING_WIDTH: float = 4.0
+const RING_EDGE: float = 1.5
+const RING_DARK: Color = Color("1c0f1e")
+## 밝기만 오감: 진한 금색 ↔ 밝은 금색 · 빠르기
+const RING_LOW: Color = Color("ffb81c")
+const RING_HIGH: Color = Color("ffe27a")
+const RING_SPEED: float = 5.0
+## 화살표 (C-316): 차지하는 자리 (통통 뛰는 폭까지) · 고리와의 틈 · 뛰는 폭
+const ARROW_SIZE: Vector2 = Vector2(30.0, 36.0)
+const ARROW_GAP: float = 2.0
+const ARROW_HOP: float = 6.0
+## 이 비율보다 길쭉하면 둥근 네모 · 그 모서리
 const RING_LONG: float = 1.3
 const RING_CORNER: float = 10.0
 
@@ -34,6 +43,8 @@
 var _ring_follow: bool = false  # 켜져 있으면 고리 자리를 눌러도 안 끝남 (칩 → 카드로 옮겨 가는 고리, C-240)
 var _pulse: float = 0.0
 var _canvas: Control
+## 둘레를 살짝 어둡게 하는 판 (고리 밑, C-316)
+var _dim: RingDim
 ## 막아 둔 동안 (1일 꼭 따라가기 등) 처음 안내는 띄우지 않고 줄에서 기다림
 var hold: Callable = Callable()
 ## 화면이 여는 대화창 · 장 제목 · 연출이 떠 있나: 그동안 고리는 안 보이고 남은 초도 멈춤 (C-270)
@@ -44,6 +55,8 @@
 	layer = 40
 	process_mode = Node.PROCESS_MODE_ALWAYS
 	table = load(TABLE_PATH)
+	_dim = RingDim.new()
+	add_child(_dim)
 	_canvas = Control.new()
 	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
@@ -164,6 +177,7 @@
 			_ring_left = seconds
 			_ring_total = seconds
 			_ring_scene = from
+			_dim.restart()
 		if then.is_valid():
 			then.call()
 		_next())
@@ -207,6 +221,8 @@
 		_ring_left -= delta
 		if _ring_left <= 0.0 or ring_rect().size == Vector2.ZERO and _ring_left < _ring_total - 1.0:
 			_ring = null
+	var hidden: bool = covered() or busy()
+	_dim.follow(Rect2() if hidden else ring_rect(), delta, hidden)
 	_canvas.queue_redraw()
 
 
@@ -216,6 +232,7 @@
 		pressed_frame = Engine.get_process_frames()
 		if _ring_follow:
 			_ring_left = _ring_total
+			_dim.restart()
 		else:
 			_ring = null
 
@@ -245,7 +262,7 @@
 	var r: Rect2 = ring_rect()
 	if r.size == Vector2.ZERO:
 		return
-	draw_ring(_canvas, r, _pulse, Color(GOLD, 0.6 + 0.4 * sin(_pulse * 3.0)))
+	draw_ring(_canvas, r, _pulse)
 
 
 ## 길쭉한 대상 (긴 변이 짧은 변의 RING_LONG배 넘음) 또는 box면 둥근 네모, 아니면 동그라미
@@ -253,26 +270,56 @@
 	return box or maxf(r.size.x, r.size.y) > minf(r.size.x, r.size.y) * RING_LONG
 
 
-## 고리 하나 (C-240): 처음 안내 · 꼭 따라가기가 같이 씀. 대상에서 RING_PAD ± RING_PULSE 띄움
-static func draw_ring(canvas: CanvasItem, r: Rect2, pulse: float, color: Color, box: bool = false) -> void:
-	var pad: float = RING_PAD + RING_PULSE * sin(pulse * 5.0)
+## 고리 하나 (C-240 · C-316): 처음 안내 · 꼭 따라가기가 같이 씀. 크기는 안 바뀌고 밝기만 오가며, 화살표가 통통 뜀
+## box = 목록의 줄 전체 (네모 고리, 화살표 없음) · lift = 대상 위에 이름표가 있을 때 화살표를 그만큼 더 띄움
+static func draw_ring(canvas: CanvasItem, r: Rect2, pulse: float, box: bool = false, lift: float = 0.0) -> void:
+	var color: Color = RING_LOW.lerp(RING_HIGH, 0.5 + 0.5 * sin(pulse * RING_SPEED))
+	_ring_line(canvas, r, RING_OUT, RING_WIDTH + RING_EDGE * 2.0, RING_DARK, box)
+	_ring_line(canvas, r, RING_OUT - RING_EDGE, RING_WIDTH, color, box)
+	if not box:
+		_draw_arrow(canvas, r, pulse, lift)
+
+
+## 바깥 끝이 대상에서 out만큼 떨어진 굵기 width의 선
+static func _ring_line(canvas: CanvasItem, r: Rect2, out: float, width: float, color: Color, box: bool) -> void:
 	if ring_is_box(r, box):
 		var style := StyleBoxFlat.new()
 		style.draw_center = false
 		style.border_color = color
-		style.set_border_width_all(int(RING_WIDTH))
+		style.set_border_width_all(int(width))
 		style.set_corner_radius_all(int(RING_CORNER))
 		style.anti_aliasing = true
-		canvas.draw_style_box(style, r.grow(pad + RING_WIDTH / 2.0))
+		canvas.draw_style_box(style, r.grow(out))
 		return
-	var radius: float = maxf(r.size.x, r.size.y) / 2.0 + pad
-	canvas.draw_arc(r.get_center(), radius, 0, TAU, 48, color, RING_WIDTH, true)
+	canvas.draw_arc(r.get_center(), maxf(r.size.x, r.size.y) / 2.0 + out - width / 2.0, 0, TAU, 64, color, width, true)
+
+
+## 화살표 자리: 고리 위 (아래를 가리킴), 화면 위에 자리가 없으면 고리 아래 (위를 가리킴)
+static func arrow_rect(r: Rect2, lift: float = 0.0) -> Rect2:
+	var ring: Rect2 = ring_extent(r)
+	var x: float = r.get_center().x - ARROW_SIZE.x / 2.0
+	var y: float = ring.position.y - ARROW_GAP - lift - ARROW_SIZE.y
+	return Rect2(Vector2(x, y if y >= 4.0 else ring.end.y + ARROW_GAP), ARROW_SIZE)
+
+
+static func _draw_arrow(canvas: CanvasItem, r: Rect2, pulse: float, lift: float) -> void:
+	var a: Rect2 = arrow_rect(r, lift)
+	var down: bool = a.position.y < r.position.y
+	var hop: float = ARROW_HOP * absf(sin(pulse * 4.0))
+	var tip := Vector2(a.get_center().x, a.end.y - 2.0 - hop if down else a.position.y + 2.0 + hop)
+	var side: float = -1.0 if down else 1.0
+	var points := PackedVector2Array()
+	for p: Vector2 in [Vector2(0, 0), Vector2(13, 14), Vector2(6, 14), Vector2(6, 27), Vector2(-6, 27), Vector2(-6, 14), Vector2(-13, 14)]:
+		points.append(tip + Vector2(p.x, p.y * side))
+	canvas.draw_colored_polygon(points, RING_LOW)
+	var line: PackedVector2Array = points.duplicate()
+	line.append_array([points[0], points[1]])
+	canvas.draw_polyline(line, RING_DARK, 2.5, true)
 
 
-## 고리가 그려지는 가장 큰 넓이 (말풍선이 피하는 자리)
+## 고리가 그려지는 가장 큰 넓이 (말풍선이 피하는 자리). 화살표는 arrow_rect
 static func ring_extent(r: Rect2, box: bool = false) -> Rect2:
-	var out: float = RING_PAD + RING_PULSE + RING_WIDTH / 2.0
 	if ring_is_box(r, box):
-		return r.grow(out)
-	var radius: float = maxf(r.size.x, r.size.y) / 2.0 + out
+		return r.grow(RING_OUT)
+	var radius: float = maxf(r.size.x, r.size.y) / 2.0 + RING_OUT
 	return Rect2(r.get_center() - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
--- a/scripts/territory/territory_guide.gd
+++ b/scripts/territory/territory_guide.gd
@@ -7,7 +7,8 @@
 ## 단계 글 · 대사는 data/territory/guide.tres, 조건 · 대상은 여기서 id로
 
 const TABLE_PATH: String = "res://data/territory/guide.tres"
-const GOLD: Color = Color(1.0, 0.85, 0.35)
+## 종 위 「면접 n명」 이름표 높이: 화살표를 그만큼 더 띄움 (C-316)
+const BELL_LIFT: float = 24.0
 const SHADE: Color = Color(0, 0, 0, 0.55)
 ## 말풍선 자리를 찾는 방향 (왼쪽 → 위 → 오른쪽 → 아래) · 바 · 알림과 띄우는 틈
 const DIRS: Array[Vector2] = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
@@ -33,6 +34,10 @@
 var _in_picker: bool = false
 var _shades: Array[ColorRect] = []
 var _say: PanelContainer
+## 고리 · 화살표 (C-316): 어두운 판 위, 말풍선 아래. 예전엔 판 밑에 그려져 구멍 밖으로 나온 부분이 어두워졌음
+var _ring_layer: Control
+## 화면을 어둡게 막지 않는 단계 (갈림길 종 등)에서 고리 둘레만 살짝 어둡게 (C-316)
+var _dim: RingDim
 var _say_label: Label
 var _notes: Dictionary = {}
 var _pulse: float = 0.0
@@ -51,6 +56,8 @@
 	table = load(TABLE_PATH)
 	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 	mouse_filter = Control.MOUSE_FILTER_IGNORE
+	_dim = RingDim.new()
+	add_child(_dim)
 	for i in 4:
 		var shade := ColorRect.new()
 		shade.color = SHADE
@@ -58,6 +65,11 @@
 		shade.visible = false
 		add_child(shade)
 		_shades.append(shade)
+	_ring_layer = Control.new()
+	_ring_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
+	_ring_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
+	_ring_layer.draw.connect(_draw_ring)
+	add_child(_ring_layer)
 	_say = PanelContainer.new()
 	_say.add_theme_stylebox_override("panel", CozyTheme.window(8.0))  # 밝은 종이 (C-217)
 	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
@@ -154,11 +166,12 @@
 	if _t != null and _t.guide_on:
 		_hovel_line()
 	_refresh()
+	_follow_dim(delta)
 	_check_wait -= delta
 	if _check_wait <= 0.0:
 		_check_wait = CHECK_SECONDS
 		_check_firsts()
-	queue_redraw()
+	_ring_layer.queue_redraw()
 
 
 ## 지금 단계 고르기 · 끝난 단계 넘기기 · 고리 자리 · 어두운 판
@@ -193,6 +206,7 @@
 	if String(step.id) != _last_id:
 		_last_id = String(step.id)
 		_on_new_step(step)
+		_dim.restart()
 	_in_picker = false
 	target = _target_rect(String(step.id))
 	_hole = scene._picker.get_global_rect() if _in_picker else target
@@ -315,7 +329,12 @@
 func ring_bounds() -> Rect2:
 	if target.size == Vector2.ZERO:
 		return Rect2()
-	return FirstGuide.ring_extent(target, _in_picker)
+	var ring: Rect2 = FirstGuide.ring_extent(target, _in_picker)
+	return ring if _in_picker else ring.merge(FirstGuide.arrow_rect(target, _arrow_lift()))
+
+
+func _arrow_lift() -> float:
+	return BELL_LIFT if String(step.get("id", "")) == "h_gate" else 0.0
 
 
 ## 단계의 둘째 모습: 카드를 열었음 · 건축소 창 · 벌목장이 서 있음 · 식당 짓는 중 · 나무 부족
@@ -489,10 +508,16 @@
 		_shades[i].size = rects[i].size.max(Vector2.ZERO)
 
 
-func _draw() -> void:
+## 어두운 판이 켜진 단계 (이미 55%) · 칸 목록 · 가운데 창 · 고리가 화면 밖이면 없음
+func _follow_dim(delta: float) -> void:
+	var off: bool = step.is_empty() or _shades[0].visible or _in_picker or scene._report_box.is_visible_in_tree() or not get_viewport_rect().has_point(target.get_center())
+	_dim.follow(Rect2() if off else target, delta, _gs().guide_busy())
+
+
+func _draw_ring() -> void:
 	if step.is_empty() or target.size == Vector2.ZERO or _gs().guide_busy():
 		return
-	FirstGuide.draw_ring(self, target, _pulse, GOLD, _in_picker)  # 목록의 줄 전체는 늘 네모 고리 (C-101)
+	FirstGuide.draw_ring(_ring_layer, target, _pulse, _in_picker, _arrow_lift())  # 목록의 줄 전체는 늘 네모 고리 (C-101)
 
 
 # ── 꼭 따라가기 조건 ──────────────────────────────────
--- /dev/null
+++ b/scripts/ui/ring_dim.gd
@@ -0,0 +1,57 @@
+class_name RingDim
+extends ColorRect
+## 안내 고리 둘레를 살짝 어둡게 (C-316): 처음 안내 (FirstGuide) · 꼭 따라가기 (TerritoryGuide)가 같이 씀. 클릭은 안 막음.
+## 매 프레임 follow()에 고리가 도는 대상을 주면 그 둘레만 밝게 남김. 길어도 SECONDS초, 그 뒤엔 고리 · 화살표만 남음
+
+## 진하기 · 고리 바깥 끝부터 다 어두워질 때까지의 폭 · 켜지고 꺼지는 초 · 어두운 채로 있는 초 (임시 값, C-004)
+const ALPHA: float = 0.35
+const SOFT: float = 60.0
+const FADE: float = 0.3
+const SECONDS: float = 15.0
+const SHADER: String = """shader_type canvas_item;
+uniform vec2 center;
+uniform vec2 half_size;
+uniform float corner;
+uniform float soft;
+uniform float dark;
+varying vec2 at;
+void vertex() { at = VERTEX; }
+void fragment() {
+	vec2 q = abs(at - center) - half_size + vec2(corner);
+	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
+	COLOR = vec4(0.0, 0.0, 0.0, dark * smoothstep(0.0, soft, d));
+}"""
+
+## 지금 진하기 0 ~ 1 · 이 고리가 보인 초
+var now: float = 0.0
+var shown: float = 0.0
+var _paint: ShaderMaterial = ShaderMaterial.new()
+
+
+func _init() -> void:
+	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
+	mouse_filter = Control.MOUSE_FILTER_IGNORE
+	visible = false
+	_paint.shader = Shader.new()
+	_paint.shader.code = SHADER
+	material = _paint
+
+
+## 새 고리 · 고리가 다음 곳으로 옮겨 감: 다시 SECONDS초
+func restart() -> void:
+	shown = 0.0
+
+
+## target 크기 0 = 고리 없음 (서서히 밝아짐). cut = 대화창 · 연출이 뜸 (바로 끔, C-270)
+func follow(target: Rect2, delta: float, cut: bool = false) -> void:
+	var lit: bool = target.size != Vector2.ZERO and not cut
+	if lit:
+		shown += delta
+		var ring: Rect2 = FirstGuide.ring_extent(target)
+		_paint.set_shader_parameter("center", ring.get_center())
+		_paint.set_shader_parameter("half_size", ring.size / 2.0)
+		_paint.set_shader_parameter("corner", FirstGuide.RING_CORNER if FirstGuide.ring_is_box(target) else ring.size.x / 2.0)
+		_paint.set_shader_parameter("soft", SOFT)
+	now = 0.0 if cut else move_toward(now, 1.0 if lit and shown < SECONDS else 0.0, delta / FADE)
+	visible = now > 0.0
+	_paint.set_shader_parameter("dark", ALPHA * now)
```
