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
