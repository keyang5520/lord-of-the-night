class_name ErrandEffects
extends RefCounted
## 세바스 심부름이 그 밤에 남기는 것: 깃발만 보고 셈 (밤 지도 · 결전도 부름). 시키는 일은 SebasErrand

const TABLE_PATH: String = "res://data/run/errands.tres"
const KEY: String = "errand:"


## 처음 한 번만 읽고 들고 있음 (밤 지도가 그릴 때마다 핀 수만큼 부름). 모두가 나눠 쓰니 고치지 않음
static var _table: ErrandTable


static func table() -> ErrandTable:
	if _table == null:
		_table = load(TABLE_PATH)
	return _table


static func picked(flags: Dictionary, id: String) -> String:
	return String(flags.get(KEY + id, ""))


## 이 자리 (또는 선발대 "vanguard")에서 빠지는 적 수
static func drops(flags: Dictionary, at: String) -> int:
	var said: int = 0
	if at == "vanguard":  # 낮의 한마디가 줄인 선발대: 식탁에서 모른 척 (남작이 얕봄) · 바르그에게 제 값을 물음 (몇을 돌려보냄)
		said = int(flags.has(Flags.AUDIT7 + "odd")) + int(String(flags.get(Flags.VARG_COIN, "")) == "asked")
	return said + fx_of(flags, "drop").filter(func(fx: Dictionary) -> bool: return String(fx.drop) == at).size()


## 무리에서 뒤쪽 졸개부터 n명을 뺌 (두목은 남기고 적어도 하나는 남김)
static func drop_from(ids: Array[String], n: int) -> Array[String]:
	var out: Array[String] = ids.duplicate()
	for i in range(out.size() - 1, -1, -1):
		if n <= 0 or out.size() <= 1:
			break
		if not (load("res://data/enemies/%s.tres" % out[i]) as UnitData).is_boss:
			out.remove_at(i)
			n -= 1
	return out


## 시킨 일들의 fx 가운데 이 열쇠의 값 모두
static func fx_of(flags: Dictionary, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in table().rows:
		var side: String = picked(flags, String(row.id))
		if side != "" and ((row[side] as Dictionary).get("fx", {}) as Dictionary).has(key):
			out.append(row[side].fx)
	return out


## 이 자리 전투의 적 HP에 곱할 값 (선발대 "vanguard" · 결전 "finale_0" ~ "finale_2")
static func soften(flags: Dictionary, at: String) -> float:
	var mult: float = 1.0
	if at == "vanguard" and flags.has(Flags.AUDIT7 + "asked"):  # 식탁에서 되물음: 남작이 서둘러 보낸 선발대
		mult = BaronRules.kept().asked_vanguard_hp
	for fx: Dictionary in fx_of(flags, "soft"):
		if String(fx.soft) == at:
			mult *= float(fx.get("soft_hp", 1.0))
	return mult


## 밤 지도의 그 자리에 붙는 한 줄 ("" = 손쓴 것 없음)
static func site_note(flags: Dictionary, at: String) -> String:
	for row: Dictionary in table().rows:
		var side: String = picked(flags, String(row.id))
		if side == "":
			continue
		var fx: Dictionary = (row[side] as Dictionary).get("fx", {})
		if String(fx.get("drop", "")) == at:
			return "세바스가 낮에 다녀감 — %s (%s)" % [String(row[side].title), String(row[side].gain)]
		if String(fx.get("soft", "")) == at:
			return "세바스가 낮에 다녀감 — %s (적 HP −%d%%)" % [String(row[side].title), roundi((1.0 - float(fx.get("soft_hp", 1.0))) * 100.0)]
	return ""


## 결전에서 빠지는 적 수 (판 번호 → 수)
static func finale_less(flags: Dictionary, index: int) -> int:
	var n: int = 0
	for fx: Dictionary in fx_of(flags, "finale"):
		if int(fx.finale) == index:
			n += 1
	return n
