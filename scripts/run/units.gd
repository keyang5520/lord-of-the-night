class_name Units
extends RefCounted
## 유닛 찾기 (C-099): data/units/*.tres (영주 · 감독 동료) + 런이 만든 사냥꾼 (직업 틀 사본, RunState가 extra에 채움).
## 웹으로 치면 정적 데이터 + 런타임 캐시를 한 번에 찾는 조회 함수.

## 사냥꾼: id → UnitData (RunState._refresh_hunter_units)
static var extra: Dictionary = {}


static func exists(id: String) -> bool:
	return extra.has(id) or ResourceLoader.exists("res://data/units/%s.tres" % id)


## 없으면 null
static func of(id: String) -> UnitData:
	if extra.has(id):
		return extra[id]
	var path: String = "res://data/units/%s.tres" % id
	return load(path) if ResourceLoader.exists(path) else null


## 사냥꾼: id → 직업 틀 유닛 id (전사 → blacksmith …). 밤 지도 능력 · 방향 이름처럼 「그 직업이면」을 볼 때
static var templates: Dictionary = {}


## 직업 틀 id (사냥꾼이 아니면 그대로)
static func template_of(id: String) -> String:
	return String(templates.get(id, id))
