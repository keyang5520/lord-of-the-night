class_name SebasErrand
extends RefCounted
## 세바스의 심부름: 새 이야기의 낮마다 둘 중 하나만 시킴 (「저는 하나뿐입니다」). 안 시킨 쪽은 그 밤이나 다음 새벽에 뒤탈이 됨.
## 할 일 상자에서 누르면 사람 사건과 같은 장면 (ErrandScene)으로 고르고, 18:00까지 말이 없으면 세바스가 숨기는 쪽 (a)을 함.
## 고른 것은 RunState.field_flags에 "errand:<id>" = "a" | "b" → 저장 · 밤 지도 (night.flags)가 그대로 봄. 화면을 모름.

const TABLE_PATH: String = "res://data/run/errands.tres"
const KEY: String = "errand:"
const SETTLED: String = "errand_done:"
## 자원 이름이 아니라 규칙으로 처리하는 fx
const RULE_FX: Array[String] = ["soft", "soft_hp", "suspicion", "drop", "scale", "satiety", "fatigue", "flag", "hunted", "finale"]


static func table() -> ErrandTable:
	return load(TABLE_PATH)


## 그날의 줄 ({} = 없음). 12일 뒤로는 결전 준비 한 번, 그다음은 되풀이 (id에 날이 붙음)
static func row_on(run: RunState, day: int) -> Dictionary:
	if run.act_over != "" or run.field_flags.has("act_won"):
		return {}
	var again: Dictionary = {}
	for row: Dictionary in table().rows:
		var need: String = String(row.get("need", ""))
		if table().off.has(String(row.id)) or (need != "" and not run.field_flags.has(need)):
			continue
		if int(row.day) == 0:
			if again.is_empty() and day >= run.rescue_log.story_date(12) and (not bool(row.get("once", false)) or String(run.field_flags.get("errand_day:" + String(row.id), str(day))) == str(day)):
				again = row
		elif day == run.rescue_log.story_date(int(row.day)) and (int(row.day) <= 2 or not run.opening.west_phase()):
			return row
	if again.is_empty() or run.opening.west_phase():
		return {}
	var made: Dictionary = again.duplicate(true)
	if not bool(made.get("once", false)):
		made.id = "%s%d" % [made.id, day]
	return made


## 지금 고를 수 있는 줄 ({} = 없거나 이미 시킴). 18:00까지
static func open_row(run: RunState) -> Dictionary:
	var t: TerritoryLogic = run.territory
	if t == null or t.dusk_day == t.day:
		return {}
	var row: Dictionary = row_on(run, t.day)
	if row.is_empty() or t.minute < int(row.get("from", 0)) or picked(run.field_flags, String(row.id)) != "":
		return {}
	return row


static func picked(flags: Dictionary, id: String) -> String:
	return String(flags.get(KEY + id, ""))


## 4일 심부름이 남작의 사자를 맞음 (따로 뜨던 대화창 대신): 사자는 정중히 돌아간 것으로
static func _met(run: RunState, row: Dictionary) -> void:
	if String(row.id) == "d4" and run.territory.audit.envoy_choice == "":
		run.territory.audit.envoy_choice = "polite"


## 시킴. 기록에 남길 말
static func pick(run: RunState, side: String) -> Array[String]:
	var row: Dictionary = open_row(run)
	if row.is_empty() or not side in ["a", "b"]:
		return []
	run.field_flags[KEY + String(row.id)] = side
	run.field_flags["errand_day:" + String(row.id)] = str(run.territory.day)
	_met(run, row)
	return ["세바스: 「%s」" % String(row[side].say)]


## 18:00: 말이 없었으면 세바스가 숨기는 쪽을 함
static func dusk(run: RunState) -> Array[String]:
	var row: Dictionary = row_on(run, run.territory.day)
	if row.is_empty() or picked(run.field_flags, String(row.id)) != "":
		return []
	run.field_flags[KEY + String(row.id)] = "a"
	run.field_flags["errand_day:" + String(row.id)] = str(run.territory.day)
	_met(run, row)
	return ["세바스: 「분부가 없으셔서 제 판단대로 했습니다. %s.」" % String(row.a.title)]


## 그날 정해진 줄 ({} = 없음): 밤사이 사정 (바르그 승리 등)이 바뀌어도 고른 그 줄
static func picked_row(run: RunState, day: int) -> Dictionary:
	for row: Dictionary in table().rows:
		for id: String in [String(row.id), "%s%d" % [row.id, day]]:
			if String(run.field_flags.get("errand_day:" + id, "")) == str(day) and picked(run.field_flags, id) != "":
				var made: Dictionary = row.duplicate()
				made.id = id
				return made
	return {}


## 이 자리 (또는 선발대 "vanguard")에서 빠지는 적 수
static func drops(flags: Dictionary, at: String) -> int:
	return _fx_of(flags, "drop").filter(func(fx: Dictionary) -> bool: return String(fx.drop) == at).size()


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


## 새벽 (new_day = 밝아 온 날): 어제 시킨 일과 안 시킨 일이 돌아옴
static func dawn(run: RunState, new_day: int) -> Array[String]:
	var out: Array[String] = []
	var row: Dictionary = picked_row(run, new_day - 1)
	if run.territory == null or row.is_empty():
		return out
	var id: String = String(row.id)
	var side: String = picked(run.field_flags, id)
	if side == "" or run.field_flags.has(SETTLED + id):
		return out
	run.field_flags[SETTLED + id] = true
	var did: Dictionary = row[side]
	var left: Dictionary = row["b" if side == "a" else "a"]
	_apply(run, did.get("fx", {}), String(did.title))
	if String(did.get("dawn", "")) != "":
		out.append(String(did.dawn))
	var miss: Dictionary = left.get("miss_fx", {})
	if int(miss.get("suspicion", 0)) > 0:  # 자애: 안 시킨 숨기기를 마을이 대신
		var covered: String = RulePath.covers(run, String(left.title))
		if covered != "":
			out.append(covered)
			return out
	if String(left.get("miss", "")) != "":
		var said: String = String(left.miss)
		if int(miss.get("hunted", 0)) > 0:
			said = _hunted(run, said, String(left.get("miss_else", "")))
		_apply(run, miss, String(left.title))
		out.append(said)
	return out


static func _apply(run: RunState, fx: Dictionary, why: String) -> void:
	var t: TerritoryLogic = run.territory
	for key: String in fx:
		match key:
			"suspicion":
				var change: int = int(fx[key]) - (LieThread.cough(run) if int(fx[key]) < 0 else 0)
				var spare: int = -(t.suspicion + change)
				t.secret.add(change, "못 챙긴 일" if change > 0 else why)
				if spare > 0:  # 더 내릴 의심이 없으면 그만큼 마을이 영주를 믿음
					LieThread.add_trust(run)
					t.add_scale(ceili(spare / 2.0), why)
			"scale":
				t.add_scale(int(fx[key]), why)
			"satiety", "fatigue":
				for p: Dictionary in t.book.people:
					p[key] = clampi(int(p[key]) + int(fx[key]), 0, 100)
			_:
				if not RULE_FX.has(key):
					t.gain(key, int(fx[key]))


## 추적자가 피난민 하나를 끌고 감. 받은 피난민이 없으면 다른 글
static func _hunted(run: RunState, text: String, otherwise: String) -> String:
	var t: TerritoryLogic = run.territory
	var list: Array[Dictionary] = t.audit.wanted_people()
	if list.is_empty():
		return otherwise
	var p: Dictionary = list[-1]
	t.book.remove(p)
	return text % String(p.name)


# ── 밤 · 깃발이 묻는 것 ──────────────────────────────

## 시킨 일들의 fx 가운데 이 열쇠의 값 모두
static func _fx_of(flags: Dictionary, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in table().rows:
		var side: String = picked(flags, String(row.id))
		if side != "" and ((row[side] as Dictionary).get("fx", {}) as Dictionary).has(key):
			out.append(row[side].fx)
	return out


## 이 자리 전투의 적 HP에 곱할 값 (선발대 "vanguard" · 결전 "finale_0" ~ "finale_2")
static func soften(flags: Dictionary, at: String) -> float:
	var mult: float = 1.0
	for fx: Dictionary in _fx_of(flags, "soft"):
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
	for fx: Dictionary in _fx_of(flags, "finale"):
		if int(fx.finale) == index:
			n += 1
	return n


## 이 새벽 남작군 깃발에 얹을 것: −1 = 멈춤, 1 = 한 칸 더, 0 = 없음
static func flag_push(run: RunState, new_day: int) -> int:
	var row: Dictionary = picked_row(run, new_day - 1)
	if row.is_empty():
		return 0
	var side: String = picked(run.field_flags, String(row.id))
	if side == "":
		return 0
	return int((((row[side] as Dictionary).get("fx", {}) as Dictionary) as Dictionary).get("flag", 0)) + int((((row["b" if side == "a" else "a"] as Dictionary).get("miss_fx", {}) as Dictionary) as Dictionary).get("flag", 0))


## 「내일: …」 한 줄 ("" = 없음)
static func tomorrow(run: RunState) -> String:
	if run.territory == null or run.act_over != "":
		return ""
	var next: int = run.territory.day + 1
	for base: Variant in table().tomorrow:
		if run.rescue_log.story_date(int(base)) != next:
			continue
		if int(base) > 3 and run.opening.west_phase():
			return ""
		if int(base) == 12 and not run.field_flags.has("gate:east"):
			return ""
		return "내일: " + String(table().tomorrow[base])
	return ""
