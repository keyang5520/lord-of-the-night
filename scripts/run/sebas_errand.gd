class_name SebasErrand
extends RefCounted
## 세바스의 심부름: 새 이야기의 낮마다 둘 중 하나만 시킴 (「저는 하나뿐입니다」). 안 시킨 쪽은 그 밤이나 다음 새벽에 뒤탈이 됨.
## 할 일 상자에서 누르면 사람 사건과 같은 장면 (ErrandScene)으로 고르고, 18:00까지 말이 없으면 세바스가 숨기는 쪽 (a)을 함.
## 고른 것은 RunState.field_flags에 "errand:<id>" = "a" | "b" → 저장 · 밤 지도 (night.flags)가 그대로 봄. 화면을 모름.

const SETTLED: String = "errand_done:"


## 그날의 줄 ({} = 없음). 12일 뒤로는 결전 준비 한 번, 그다음은 되풀이 (id에 날이 붙음)
static func row_on(run: RunState, day: int) -> Dictionary:
	if run.act_over != "" or run.field_flags.has(Flags.ACT_WON):
		return {}
	var again: Dictionary = {}
	for row: Dictionary in ErrandEffects.table().rows:
		var need: String = String(row.get("need", ""))
		if ErrandEffects.table().off.has(String(row.id)) or (need != "" and not run.field_flags.has(need)):
			continue
		if int(row.day) == 0:
			if again.is_empty() and day >= run.rescue_log.story_date(12) and (not bool(row.get("once", false)) or String(run.field_flags.get(Flags.ERRAND_DAY + String(row.id), str(day))) == str(day)):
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
	if row.is_empty() or t.minute < int(row.get("from", 0)) or ErrandEffects.picked(run.field_flags, String(row.id)) != "":
		return {}
	return row


## 4일 심부름이 남작의 사자를 맞음 (따로 뜨던 대화창 대신): 사자는 정중히 돌아간 것으로
static func _met(run: RunState, row: Dictionary) -> void:
	if String(row.id) == "d4" and run.territory.audit.envoy_choice == "":
		run.territory.audit.envoy_choice = "polite"


## 이쪽을 시키면 얻고 잃는 것 모두: 한 일 + 안 시킨 쪽의 뒤탈 (단추 글 · 테스트)
static func outcome(row: Dictionary, side: String) -> Dictionary:
	var did: Dictionary = row[side]
	var left: Dictionary = row["b" if side == "a" else "a"]
	var out: Dictionary = ChoiceFx.merged(did.get("fx", {}), left.get("miss_fx", {}))
	if String(did.get("gain", "")) != "":
		out["night"] = String(did.gain)
	return out


## 시킴. 기록에 남길 말
static func pick(run: RunState, side: String) -> Array[String]:
	var row: Dictionary = open_row(run)
	if row.is_empty() or not side in ["a", "b"]:
		return []
	run.field_flags[ErrandEffects.KEY + String(row.id)] = side
	run.field_flags[Flags.ERRAND_DAY + String(row.id)] = str(run.territory.day)
	_met(run, row)
	return ["세바스: 「%s」" % String(row[side].say)]


## 18:00: 말이 없었으면 세바스가 숨기는 쪽을 함
static func dusk(run: RunState) -> Array[String]:
	var row: Dictionary = row_on(run, run.territory.day)
	if row.is_empty() or ErrandEffects.picked(run.field_flags, String(row.id)) != "":
		return []
	run.field_flags[ErrandEffects.KEY + String(row.id)] = "a"
	run.field_flags[Flags.ERRAND_DAY + String(row.id)] = str(run.territory.day)
	_met(run, row)
	return ["세바스: 「분부가 없으셔서 제 판단대로 했습니다. %s.」" % String(row.a.title)]


## 그날 정해진 줄 ({} = 없음): 밤사이 사정 (바르그 승리 등)이 바뀌어도 고른 그 줄
static func picked_row(run: RunState, day: int) -> Dictionary:
	for row: Dictionary in ErrandEffects.table().rows:
		for id: String in [String(row.id), "%s%d" % [row.id, day]]:
			if String(run.field_flags.get(Flags.ERRAND_DAY + id, "")) == str(day) and ErrandEffects.picked(run.field_flags, id) != "":
				var made: Dictionary = row.duplicate()
				made.id = id
				return made
	return {}


## 새벽 (new_day = 밝아 온 날): 어제 시킨 일과 안 시킨 일이 돌아옴
static func dawn(run: RunState, new_day: int) -> Array[String]:
	var out: Array[String] = []
	var row: Dictionary = picked_row(run, new_day - 1)
	if run.territory == null or row.is_empty():
		return out
	var id: String = String(row.id)
	var side: String = ErrandEffects.picked(run.field_flags, id)
	if side == "" or run.field_flags.has(SETTLED + id):
		return out
	run.field_flags[SETTLED + id] = true
	var did: Dictionary = row[side]
	var left: Dictionary = row["b" if side == "a" else "a"]
	var got: String = _apply(run, did.get("fx", {}), String(did.title))
	if String(did.get("dawn", "")) != "" or got != "":
		out.append((String(did.dawn) if String(did.get("dawn", "")) != "" else "세바스: 「%s」" % did.title) + got)
	var miss: Dictionary = left.get("miss_fx", {})
	if int(miss.get("suspicion", 0)) > 0:  # 자애: 안 시킨 숨기기를 마을이 대신
		var covered: String = RulePath.covers(run.territory, run.field_flags, String(left.title))
		if covered != "":
			out.append(covered)
			return out
	if String(left.get("miss", "")) != "":
		var said: String = String(left.miss)
		if int(miss.get("hunted", 0)) > 0:
			said = _hunted(run, said, String(left.get("miss_else", "")))
		out.append(said + _apply(run, miss, String(left.title)))
	return out


## 바로 바뀌는 것을 하고 「 (금화 +40 · 의심 +7)」
static func _apply(run: RunState, fx: Dictionary, why: String) -> String:
	var t: TerritoryLogic = run.territory
	var now: Dictionary = fx.duplicate()
	var spare: int = 0
	if int(now.get("suspicion", 0)) < 0:
		now.suspicion = int(now.suspicion) - LieThread.cough(run)
		spare = -(t.suspicion + int(now.suspicion))
	var done: Dictionary = ChoiceFx.apply(t, now, "못 챙긴 일" if int(now.get("suspicion", 0)) > 0 else why)
	if spare > 0:  # 더 내릴 의심이 없으면 그만큼 마을이 영주를 믿음
		LieThread.add_trust(run)
		done["scale"] = int(done.get("scale", 0)) + t.add_scale(ceili(spare / 2.0), why)
	return ChoiceFx.done_text(done)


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

## 이 새벽 남작군 깃발에 얹을 것: −1 = 멈춤, 1 = 한 칸 더, 0 = 없음
static func flag_push(run: RunState, new_day: int) -> int:
	var row: Dictionary = picked_row(run, new_day - 1)
	if row.is_empty():
		return 0
	var side: String = ErrandEffects.picked(run.field_flags, String(row.id))
	if side == "":
		return 0
	return int((((row[side] as Dictionary).get("fx", {}) as Dictionary) as Dictionary).get("flag", 0)) + int((((row["b" if side == "a" else "a"] as Dictionary).get("miss_fx", {}) as Dictionary) as Dictionary).get("flag", 0))


## 「내일: …」 한 줄 ("" = 없음)
static func tomorrow(run: RunState) -> String:
	if run.territory == null or run.act_over != "":
		return ""
	var next: int = run.territory.day + 1
	for base: Variant in ErrandEffects.table().tomorrow:
		if run.rescue_log.story_date(int(base)) != next:
			continue
		if int(base) > 3 and run.opening.west_phase():
			return ""
		if int(base) == 12 and not run.field_flags.has(Flags.GATE + "east"):
			return ""
		return "내일: " + String(ErrandEffects.table().tomorrow[base])
	return ""
