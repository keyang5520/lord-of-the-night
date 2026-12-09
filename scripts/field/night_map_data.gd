class_name NightMapData
extends Resource
## 밤 지도 한 장 (C-049, field-play.md 4장 · field-map-01~03.md 0장). data/field/maps/<지역>.tres.
## 지역 일러스트 한 장 위의 자리(site)와 자리를 잇는 길(road). 밤마다 자리에 핀이 놓인다.

@export var id: String = ""
@export var display_name: String = ""
## 구역 (적 무리 목록): [{id, name, enemy_level, encounters: "wolf;wolf|wolf"}]  (";" 후보, "|" 한 무리의 적)
@export var zones: Array[Dictionary] = []
## 자리: [{id, name, pos: Vector2 (지도 안 0~1), zone, pins: "beast|gather", unlock_day, role: "castle"/"tower"/""}]
## pins: 놓일 수 있는 핀 종류. 첫 종류가 그 자리에 자주 나오는 종류 (C-049 답: 같은 자리엔 같은 종류가 자주)
@export var sites: Array[Dictionary] = []
## 길: [{a, b, minutes, block: ""/"volk", bat: false}]. bat = 박쥐 변신으로만 가는 지름길
@export var roads: Array[Dictionary] = []
## 보스 (보름): [{site, group: "wolf|ash_fang|wolf", level}]
@export var bosses: Array[Dictionary] = []
## 튜토리얼 밤 고정 핀: 날 → [{site, kind, battles: ["wolf", "wolf|wolf"], level, event, fog, recruit, recruit_after, enemy_first: [false, true]}]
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
