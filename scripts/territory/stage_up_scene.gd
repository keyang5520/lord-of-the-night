class_name StageUpScene
extends RefCounted
## 승급 연출 (C-210 · C-308): 땅이 울리고 → 옛 경계에서 바깥으로 빛이 퍼지며 어두운 숲의 나무가 한 그루씩 꺼지고 →
## 영주 집이 다시 지어지고 (HouseBuildFx) → 갈림길 이정표가 더 남쪽에 다시 섬 (MapCutscene 재생).
## 땅은 이미 열려 있음 (BuildingLevels.stage_up). 여기는 그 앞 모습에서 뒤 모습으로 넘어가는 그림만. 대사는 미확정.

## 의식이 시작될 때 화면 톤 (숲이 물러나며 걷힘)
const RITUAL: Color = Color(0.08, 0.03, 0.22, 0.5)
## 지도를 멀리서 보는 확대 (칸 한 변) · 숲이 물러나는 시간 · 이정표가 서는 시간 (초)
const FAR_ZOOM: float = 16.0
const LAND_SECONDS: float = 4.2
const CROSS_SECONDS: float = 1.1
## 땅울림 (초 · 세기 처음 → 끝) · 숲이 걷힐 때 · 이정표가 설 때 흔들림 (1배에서 픽셀, C-308)
const RUMBLE_SECONDS: float = 0.9
const RUMBLE: Vector2 = Vector2(1.0, 2.0)
const LAND_SHAKE: float = 3.0
const CROSS_SHAKE: float = 3.0
## 성 짓기를 볼 때 확대 · 카메라 (영주 집 가운데에서 떨어진 칸: 높은 성의 꼭대기가 위 검은 띠에 안 잘리게)
const HOUSE_ZOOM: float = 32.0
const HOUSE_CAMERA: Vector2 = Vector2(0, -4)
const LINES: Dictionary = {
	2: [["sebas", "", "의식을 시작하겠습니다. …숲이 이 집의 주인을 알아보는군요."],
		["mirabel", "smug", "흥. 진작 비켰어야지."],
		["sebas", "smile", "땅이 넓어졌습니다. 나무와 잔해는 건축공이 치워야 하고, 이정표는 더 남쪽으로 옮겨 두었습니다."]],
	3: [["sebas", "", "숲이 한 번 더 물러납니다. 이제 지도에 이름을 올려도 될 넓이입니다."],
		["mirabel", "", "…예전 성의 정원만 하군."],
		["sebas", "smile", "그 정원보다는 세금이 잘 걷힐 겁니다."]],
}


static func data(t: TerritoryLogic, from: int) -> CutsceneData:
	var to: int = t.stage
	var lines: Array = LINES.get(to, LINES[3])
	var cross: Rect2i = t.map.crossroad_at(to)
	var at: Vector2 = Vector2(cross.get_center()) - t.castle_center()
	var d := CutsceneData.new()
	d.id = "stage_up"
	d.title = "승급 의식"
	d.end_view = "territory"
	d.steps = [
		{"do": "zoom", "px": FAR_ZOOM}, {"do": "camera", "at": Vector2.ZERO},
		{"do": "tone", "color": RITUAL}, {"do": "caption", "text": "승급 의식"},
		_say(lines[0]),
		{"do": "rumble", "sec": RUMBLE_SECONDS, "from": RUMBLE.x, "to": RUMBLE.y},
		{"do": "land", "sec": LAND_SECONDS, "shake": LAND_SHAKE},
		{"do": "caption", "text": "영지 %d단계 · 땅 %d칸 → %d칸" % [to, t.map.land_cells(from), t.map.land_cells(to)]},
		{"do": "wait", "sec": 0.5},
		_say(lines[1]),
		{"do": "zoom", "px": HOUSE_ZOOM}, {"do": "camera", "at": HOUSE_CAMERA},
		{"do": "house", "sec": HouseBuildFx.SECONDS},
		{"do": "wait", "sec": 0.4},
		{"do": "pan", "to": at, "sec": 1.2},
		{"do": "cross", "sec": CROSS_SECONDS, "shake": CROSS_SHAKE},
		_say(lines[2]),
	]
	return d


static func _say(line: Array) -> Dictionary:
	return {"do": "say", "who": line[0], "portrait": line[1], "text": line[2]}
