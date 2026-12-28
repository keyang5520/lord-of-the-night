## 1막에 쓸 곳이 없는 밤 재료를 쓸 곳이 있는 것으로 바꿔 줌 (TerritoryRules.act1_swap). 연구와 건물을 2막으로 미뤘으므로 재료도 같이.
## 데이터 (채집 표 · 마을 · 숨은 자리 · 상점)는 그대로 두고 읽을 때 여기를 거침. 2막에서는 act1_swap을 비우면 예전처럼 나옴
class_name ActGoods
extends RefCounted

static var _villages: Dictionary = {}
## 테스트용: 2막 재료 표를 바꾸지 않은 그대로 봄
static var off: bool = false


static func _swap() -> Dictionary:
	return {} if off else (load("res://data/territory/rules.tres") as TerritoryRules).act1_swap


## 재료 하나: 바뀐 id (안 바뀌면 그대로)
static func mat(id: String) -> String:
	return String(_swap().get(id, id))


## 「west:moon_herb|east:alch_oil:2」 같은 표 글: 재료 이름만 바꿈
static func text(table: String) -> String:
	var rows: PackedStringArray = []
	for row in table.split("|", false):
		var cells: PackedStringArray = []
		for cell in row.split(":"):
			cells.append(mat(cell))
		rows.append(":".join(cells))
	return "|".join(rows)


## 겹친 것을 뺀 목록
static func list(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		if not out.has(mat(String(id))):
			out.append(mat(String(id)))
	return out


## 사전 · 배열 속까지: 재료 이름인 열쇠와 값을 바꿈. 같은 재료가 겹치면 수는 더하고, 값 묶음 (시세)은 먼저 있던 것
static func deep(v: Variant) -> Variant:
	if v is Dictionary:
		var out: Dictionary = {}
		for key: Variant in v:
			var to: Variant = mat(key) if key is String else key
			var value: Variant = deep(v[key])
			if out.has(to) and (value is int or value is float):
				out[to] += value
			elif not out.has(to):
				out[to] = value
		return out
	if v is Array:
		var copy: Array = (v as Array).duplicate()
		for i in copy.size():
			copy[i] = deep(copy[i])
		return copy
	return mat(v) if v is String else v


## 마을 하나: 시세 · 맞바꿈 · 주문 · 공물 · 부탁의 재료를 바꾼 사본 (한 번 만들어 둠)
static func village(data: VillageData) -> VillageData:
	if data == null or _swap().is_empty():
		return data
	if not _villages.has(data.id):
		var copy: VillageData = data.duplicate()
		for key: String in ["market", "tribute", "raid_loot", "gifts", "quest", "orders", "barter"]:
			copy.set(key, deep(data.get(key)))
		copy.barter.assign(copy.barter.filter(func(b: Dictionary) -> bool: return b.give != b.get("get")))
		_villages[data.id] = copy
	return _villages[data.id]
