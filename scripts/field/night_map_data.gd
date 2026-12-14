class_name NightMapData
extends Resource
## 밤 지도 한 장 (C-049, field-play.md 4장 · field-map-01~03.md 0장). data/field/maps/<지역>.tres.
## 지역 일러스트 한 장 위의 자리(site)와 자리를 잇는 길(road). 밤마다 자리에 핀이 놓인다.
## C-085 방사형: 성이 가운데, 가지 4개 (서 · 동 · 남 · 북)가 고리 1~4를 지나 바깥으로. 만드는 곳: tools/make_frontier.gd

## 고리 1~4의 자리 반지름 (그림 px, 가로로 긴 타원) · 고리 띠 바깥 경계 · 지도 한 장의 폭 (좌표 0~1로 줄일 때)
const RING_RX: Array[float] = [150.0, 290.0, 420.0, 540.0]
const RING_RY: Array[float] = [105.0, 200.0, 290.0, 370.0]
const BAND_RX: Array[float] = [205.0, 345.0, 475.0, 595.0]
const BAND_RY: Array[float] = [143.0, 238.0, 328.0, 408.0]
const SPAN: Vector2 = Vector2(1240.0, 860.0)
## 가지: id → 이름
const BRANCHES: Dictionary = {"west": "서 · 검은 숲", "east": "동 · 들판과 도적", "south": "남 · 교회와 죽은 자의 땅", "north": "북 · 광산과 드워프 국경"}

@export var id: String = ""
@export var display_name: String = ""
## 구역 (적 무리 목록): [{id, name, enemy_level, encounters: "wolf;wolf|wolf"}]  (";" 후보, "|" 한 무리의 적)
@export var zones: Array[Dictionary] = []
## 자리: [{id, name, branch, ring, angle, pos: Vector2 (지도 안 0~1), zone, pins: "beast|gather", enemy_level, unlock_day, role: "castle"/"outpost"/""}]
## pins: 놓일 수 있는 핀 종류. 첫 종류가 그 자리에 자주 나오는 종류 (C-049 답: 같은 자리엔 같은 종류가 자주)
@export var sites: Array[Dictionary] = []
## 길: [{a, b, minutes, block: ""/"volk", bat: false, side: false}]. bat = 박쥐 변신으로만 가는 지름길 · side = 이웃 가지를 잇는 곁길
@export var roads: Array[Dictionary] = []
## 보스 (보름): [{site, group: "wolf|ash_fang|wolf", level}]
@export var bosses: Array[Dictionary] = []
## 튜토리얼 밤 고정 핀: 밤 → [{site, kind, battles: ["wolf", "wolf|wolf"], level, event, lessons, enemy_first: [false, true]}]
@export var tutorial: Dictionary = {}


func site(site_id: String) -> Dictionary:
	for s in sites:
		if s.id == site_id:
			return s
	return {}


func site_by_role(role: String) -> Dictionary:
	for s in sites:
		if String(s.get("role", "")) == role:
			return s
	return {}


func zone(zone_id: String) -> Dictionary:
	for z in zones:
		if z.id == zone_id:
			return z
	return {}


## 이 자리의 핀 종류 목록 (첫 번째가 자주 나오는 종류)
func pin_kinds(site_id: String) -> PackedStringArray:
	return String(site(site_id).get("pins", "")).split("|", false)
