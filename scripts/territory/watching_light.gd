class_name WatchingLight
extends RefCounted
## 「지켜보는 불빛」: 처음 밤에 나가는 미라벨을, 등불 든 남자가 부서진 포탈의 돌문 뒤에 숨어서 봄 (지도 위 연출, 대사 없음).
## 자리는 영주 집 가운데에서 떨어진 칸. 남자의 자리는 진짜 포탈에 맞추고, 포탈이 집 왼쪽이면 좌우를 뒤집음.

## 남자: 이름 없는 관리인 그림을 거의 검게. 누구인지는 8일에 바르그가 말함
const MAN: String = "foreman_m1_2"
const MAN_TINT: Color = Color(0.2, 0.17, 0.27)
const LADY_TINT: Color = Color(0.6, 0.6, 0.85)
const NIGHT: Color = Color(0.03, 0.04, 0.16, 0.25)
## 해 질 녘에 나가도 장면은 깊은 밤 (22:00의 하늘빛)
const NIGHT_MINUTE: float = 1320.0
const ZOOM: float = 48.0
## 두 사람이 한 화면에: 집과 포탈 사이 + 양옆 이만큼 (칸)이 1152 도트 안에
const SIDE_CELLS: float = 11.0
const SCREEN_W: float = 1152.0
## 포탈 가운데 · 바닥에서 남자가 선 자리까지 (칸): 숨은 자리 · 몸 반쪽 · 얼굴만 · 어둠 속 · 바닥 줄에서 위로
const HIDE_X: float = -0.3
const HALF_X: float = -1.8
const PEEK_X: float = -1.55
const FAR_X: float = 6.0
const MAN_UP: float = 1.3


static func make(t: TerritoryLogic, night: int) -> CutsceneData:
	var gate: Dictionary = t.gate_building()
	var cells: Vector2 = Vector2(TerritoryLogic.building_data("portal").size)
	var door: Vector2 = Vector2(gate.pos as Vector2i) + Vector2(cells.x / 2.0, cells.y) - t.castle_center()
	var side: float = -1.0 if door.x < 0.0 else 1.0
	var to_door := Vector2(side, 0)
	var to_house := Vector2(-side, 0)
	var man_at := func(x: float) -> Vector2: return door + Vector2(side * x, -MAN_UP)
	var lady_at := func(x: float, y: float) -> Vector2: return Vector2(side * x, y)
	var data := CutsceneData.new()
	data.id = "watching_light"
	data.title = "지켜보는 불빛 (처음 나가는 밤)"
	data.end_view = "territory"
	data.click_ends = true
	data.steps = [{"do": "black"}, {"do": "hide_people"}, {"do": "sky", "minute": NIGHT_MINUTE}, {"do": "fronts"}, {"do": "zoom", "px": minf(ZOOM, floorf(SCREEN_W / (absf(door.x) + SIDE_CELLS)))},
		{"do": "camera", "at": Vector2(door.x / 2.0, 1.7 if absf(door.y) < 8.0 else door.y / 2.0)}, {"do": "tone", "color": NIGHT},
		{"do": "caption", "text": "%d일 밤" % night}, {"do": "wait", "sec": 0.8},
		# 등불이 어둠에서 와서 돌문 뒤로, 몸 반쪽만 내밀고 집을 봄
		{"do": "actor", "id": "man", "at": man_at.call(FAR_X), "sprite": MAN}, {"do": "act", "id": "man", "tint": MAN_TINT, "lamp": 1.0, "lamp_to": 1.0},
		{"do": "speed", "value": 3.0}, {"do": "walk", "id": "man", "to": man_at.call(HIDE_X), "follow": false}, {"do": "caption", "text": ""}, {"do": "wait", "sec": 0.5},
		{"do": "act", "id": "man", "lamp_side": side, "lamp_to": 0.7},
		{"do": "speed", "value": 1.3}, {"do": "walk", "id": "man", "to": man_at.call(HALF_X), "follow": false}, {"do": "face", "id": "man", "dir": to_house}, {"do": "wait", "sec": 1.0},
		# 미라벨이 집 뒤에서 빼꼼 → 등불을 끄고 쏙
		{"do": "actor", "id": "mirabel", "at": lady_at.call(1.2, -1.0)}, {"do": "act", "id": "mirabel", "tint": LADY_TINT},
		{"do": "speed", "value": 2.2}, {"do": "walk", "id": "mirabel", "to": lady_at.call(2.5, -1.0), "follow": false}, {"do": "face", "id": "mirabel", "dir": to_door}, {"do": "wait", "sec": 0.25},
		{"do": "act", "id": "man", "lamp_to": 0.0}, {"do": "hop", "id": "man", "to": man_at.call(HIDE_X), "sec": 0.2, "high": 1.0}, {"do": "wait", "sec": 1.1},
		# 나와서 반대쪽을 살피는 사이 얼굴만 다시
		{"do": "speed", "value": 3.6}, {"do": "walk", "id": "mirabel", "to": lady_at.call(4.4, -0.9), "follow": false}, {"do": "face", "id": "mirabel", "dir": to_house}, {"do": "wait", "sec": 0.3},
		{"do": "speed", "value": 1.6}, {"do": "walk", "id": "man", "to": man_at.call(PEEK_X), "follow": false}, {"do": "face", "id": "man", "dir": to_house}, {"do": "wait", "sec": 0.3},
		{"do": "speed", "value": 3.6}, {"do": "walk", "id": "mirabel", "path": [lady_at.call(4.5, 0.2), lady_at.call(4.5, 9.8)], "follow": false},
		{"do": "leave", "id": "mirabel"}, {"do": "wait", "sec": 0.7},
		# 등불을 다시 켜고 온 길로 서둘러
		{"do": "speed", "value": 2.2}, {"do": "walk", "id": "man", "to": man_at.call(HIDE_X), "follow": false}, {"do": "wait", "sec": 0.3},
		{"do": "act", "id": "man", "lamp_to": 1.0}, {"do": "wait", "sec": 0.7}, {"do": "act", "id": "man", "lamp_side": null},
		{"do": "speed", "value": 4.4}, {"do": "walk", "id": "man", "to": man_at.call(FAR_X + 0.5), "follow": false}, {"do": "dark", "sec": 0.6}]
	return data
