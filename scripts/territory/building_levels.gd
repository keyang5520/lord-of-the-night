class_name BuildingLevels
extends RefCounted
## 건물 레벨 · 승급 · 설계도


## 그 레벨의 값 줄 (건물 창 「n레벨이 되면」 · 업그레이드 확인 창, C-191 · C-255): [{key, name, value, upkeep}]
## 지금 레벨과 다음 레벨을 key로 짝지어 다른 줄만 보여 줌. 유지비 줄은 upkeep = true (맨 아래). 밤 보너스는 창이 따로 적음
static func level_rows(t: TerritoryLogic, b: Dictionary, level: int) -> Array[Dictionary]:
	var id: String = String(b.id)
	var data: BuildingData = TerritoryLogic.building_data(id)
	var rows: Array[Dictionary] = []
	var add := func(key: String, name: String, value: String, upkeep: bool = false) -> void:
		rows.append({"key": key, "name": name, "value": value, "upkeep": upkeep})
	var up: int = maxi(level - 1, 0)
	var at: Callable = func(table: Variant) -> Variant: return table[clampi(level, 1, (table as Array).size()) - 1]
	var pct := func(x: float) -> String: return "%d%%" % roundi(x * 100.0)
	var tier: Dictionary = t.home_tier(b, level)
	if not tier.is_empty():  # 집 4종 (C-188)
		add.call("beds", "사는 사람", "%d명" % int(tier.beds))
		add.call("sleep", "잠 회복", "−%d / 시간" % int(tier.sleep))
		add.call("mood", "기분", ("%+d" % int(tier.mood)).replace("-", "−") if int(tier.mood) != 0 else "0")
		add.call("upkeep", "유지비", "금화 %d / 일" % int(tier.upkeep) if int(tier.upkeep) > 0 else "없음", true)
		return rows
	if id == "storehouse":  # 창고 (C-190)
		add.call("cap_wood", "나무 · 돌 상한", "+%d" % data.storage_cap("wood", level))
		add.call("cap_plank", "판자 · 벽돌 상한", "+%d" % data.storage_cap("plank", level))
		add.call("cap_ore", "쇠 · 재료 상한", "+%d" % data.storage_cap("ore", level))
		add.call("cap_grain", "식량 상한", "+%d" % data.storage_cap("grain", level))
		return rows
	var kind: String = data.slot_kind()
	if kind != "" and id != "hunting_lodge":  # 일하는 칸 (C-194). 사냥막은 아래 「동료 칸」
		add.call("slots", "%s 칸" % (data.worker if data.worker != "" else ResidentBook.JOB_TEXT[kind]), "%d" % data.slots(kind, level))
	if t.logistics.produce_res(b) != "":
		add.call("bonus", "레벨 보너스", "+" + pct.call(t.level_step(id) * up))
	match id:
		"canteen":
			add.call("seats", String(t.rules.guest_seat_names[id]), "%d" % t.guest_seats(id, level))
		"tax_office":
			add.call("tax", "버는 금화", "×%s" % String.num(1.0 + t.level_bonus(id, level), 2))
		"well":
			add.call("aura", "영지 기분", "+%d" % roundi(t.level_bonus(id, level)))
		"lord_statue":
			add.call("aura", "영지 기분", "+%d" % (data.aura_mood + roundi(t.level_bonus(id, level))))
		"stable":
			add.call("ride", "마차 이동 시간", "−" + pct.call(t.level_bonus(id, level)))
		"herb_hut":
			var ward: bool = level >= t.rules.hospital_level
			add.call("checkup", "하루 사혈", "%d명" % at.call(t.rules.checkup_slots))
			add.call("policy", "사혈 방침", "고를 수 있음" if ward else "늘 가볍게")
			add.call("seats", "진료 자리", "%d" % t.guest_seats(id, level))
			add.call("ward_beds", "동료 침대", "%d개" % at.call(t.rules.clinic_beds))
			add.call("ward_heal", "1시간에 HP", "+%d%%" % roundi(at.call(t.rules.heal_bed)))
			add.call("health", "영지민 건강", "+%d / 일" % (3 + (t.rules.hospital_health if ward else 0)))
			add.call("upkeep", "유지비", "금화 %d / 일" % at.call(t.rules.level_upkeep[id]) if int(at.call(t.rules.level_upkeep[id])) > 0 else "없음", true)
		"bathhouse":
			add.call("bath", "저녁 손님", "%d명" % (t.rules.bath_visitors + roundi(t.level_bonus(id, level))))
		"tavern":
			add.call("seats", "술자리", "%d" % t.guest_seats(id, level))
			add.call("guests", "저녁 손님", "%d명" % (t.guest_seats(id, level) * t.rules.tavern_rounds))
			add.call("notice", "구인 공고", "하루 %d번" % at.call(t.rules.notice_per_day))
			add.call("applicants", "공고 지원자", "%d~%d명" % [t.rules.hire_notice_min + at.call(t.rules.notice_extra), t.rules.hire_notice_max + at.call(t.rules.notice_extra)])
			add.call("skilled", "숙련 지원자", pct.call(at.call(t.rules.notice_skilled_chance)))
		"shop":
			add.call("stock", "물건 수량", "+%d" % roundi(t.level_bonus(id, level)))
		"portal":
			add.call("hops", "이은 마을끼리 건너가기", "제한 없음")
		"hunters_guild":
			add.call("night", "밤에 데려갈 동료", "%d명" % (t.rules.guild_slots_story[mini(level, 3)]))
		"hunting_lodge":
			add.call("lodge", "동료 칸", "%d" % at.call(t.rules.lodge_seats))
			add.call("make", "생산", "×%s" % String.num(1.0 + t.level_step(id) * up, 2))
		"training_yard":
			add.call("seats", "자리", "%d" % at.call(t.rules.training_seats))
			add.call("spar", "받는 경험", pct.call(at.call(t.rules.spar_ratio)))
		"castle_gate":
			add.call("gate", "적 −1인 웨이브", "%d웨이브까지" % level)
		"blast_furnace":
			add.call("steel", "강철", "×%s" % String.num(1.0 + t.rules.furnace_iron + t.level_bonus(id, level), 2))
			add.call("enhance", "강화 금화", "−" + pct.call(t.rules.furnace_enhance_cut + t.level_bonus(id, level, "blast_enhance")))
		"donor_fountain":
			add.call("fountain", "새벽마다 피", "+%d" % t.rules.fountain_blood)
		"lord_hall":
			add.call("feast_mood", "연회 기분", "+%d" % (t.rules.feast_mood + roundi(t.level_bonus(id, level))))
			add.call("feast_sus", "연회 의심", "−%d" % (t.rules.feast_suspicion + roundi(t.level_bonus(id, level))))
	return rows


## 지금 → 다음 레벨에서 바뀌는 줄만 (C-255): [{name, now, next, upkeep}]. 유지비 줄은 맨 아래
static func level_changes(t: TerritoryLogic, b: Dictionary, level: int, next: int) -> Array[Dictionary]:
	var now_rows: Dictionary = {}
	for r in level_rows(t, b, level):
		now_rows[r.key] = r
	var out: Array[Dictionary] = []
	var tail: Array[Dictionary] = []
	for r in level_rows(t, b, next):
		var was: String = String(now_rows[r.key].value) if now_rows.has(r.key) else "없음"
		if was == String(r.value):
			continue
		(tail if bool(r.upkeep) else out).append({"name": r.name, "now": was, "next": r.value, "upkeep": r.upkeep})
	out.append_array(tail)
	return out


## 짓기 카드의 「바로 앞 건물보다」: {name 앞 건물, rows: [{name, now, next, better 1 · -1 · 0}]}. 짝이 없으면 {} (rules.build_before)
static func against_before(t: TerritoryLogic, id: String) -> Dictionary:
	var before: String = String(t.rules.build_before.get(id, ""))
	if before == "":
		return {}
	var old: Dictionary = {}
	for r in level_rows(t, _sample(before), 1):
		old[r.key] = r
	var rows: Array[Dictionary] = []
	for r in level_rows(t, _sample(id), 1):
		var was: String = String(old[r.key].value) if old.has(r.key) else "없음"
		if was == String(r.value):
			continue
		var gap: int = _number(String(r.value)) - _number(was)
		if r.key == "sleep":  # 「−6 / 시간」: 많이 풀릴수록 좋음
			gap = -gap
		rows.append({"name": r.name, "now": was, "next": r.value, "better": signi(-gap if bool(r.upkeep) else gap)})
	return {"name": TerritoryLogic.building_data(before).display_name, "rows": rows}


## 짓기 카드의 「2레벨이 되면」: 지을 건물을 한 번 올렸을 때 바뀌는 줄 (level_changes와 같은 모양)
static func next_if_built(t: TerritoryLogic, id: String) -> Array[Dictionary]:
	if TerritoryLogic.building_data(id).max_level < 2:
		return []
	return level_changes(t, _sample(id), 1, 2)


static func _sample(id: String) -> Dictionary:
	return {"id": id, "uid": 0, "level": 1, "days_left": 0, "assigned": "", "upgrading": false}


## 「−6 / 시간」 · 「금화 2 / 일」 · 「없음」 → 숫자
static func _number(text: String) -> int:
	var digits := RegEx.create_from_string("[-−]?\\d+").search(text)
	return int(digits.get_string().replace("−", "-")) if digits != null else 0


## 설계도 하나 주기 (C-053 · C-054): want가 있고 아직 없으면 그것, 아니면 아직 없는 설계도 건물 중 무작위. 다 있으면 ""
static func grant_blueprint(t: TerritoryLogic, roll: RandomNumberGenerator, want: String = "") -> String:
	t.last_blueprint_bonus = ""
	if want != "" and blueprint_useful(t, want):
		_take_blueprint(t, want)
		return want
	var options: Array[String] = blueprint_options(t)
	if options.is_empty():
		return ""
	var got: String = options[roll.randi_range(0, options.size() - 1)]
	_take_blueprint(t, got)
	return got


## 지금 받아서 쓸 수 있는 설계도인가 (C-307): 아직 없음 · 숨긴 건물 아님 · 포탈 아님 (승급이 줌, C-112) · 지금 단계에서 지을 수 있음 · 짝이 되는 건물이 있음 (용광로 = 제련소)
static func blueprint_useful(t: TerritoryLogic, id: String) -> bool:
	var data: BuildingData = TerritoryLogic.building_data(id)
	if data == null or not data.blueprint or t.blueprints.has(id) or id == "portal" or TerritoryLogic.build_hidden(id) or data.unlock_stage > t.stage:
		return false
	var pair: String = String(t.rules.blueprint_needs.get(id, ""))
	return pair == "" or t.count_built(pair) > 0


## 지금 보상으로 나올 수 있는 설계도 목록 (전리품 카드 · 무작위 보상이 같이 씀, C-307)
static func blueprint_options(t: TerritoryLogic) -> Array[String]:
	var list: Array[String] = []
	for data: BuildingData in TerritoryLogic.buildable_list(t.stage):
		if blueprint_useful(t, data.id):
			list.append(data.id)
	return list


## 설계도를 받음 → 재료 · 짓기 목록에 열림 · 아침 알림 (C-307)
static func _take_blueprint(t: TerritoryLogic, id: String) -> void:
	t.blueprints.append(id)
	_give_blueprint_mats(t, id)
	t.unlocks.note_blueprint(id)


## 설계도와 같이 받는 마법 재료 (C-173): 그 건물 cost_magic 한 번 지을 만큼 · 처음 한 번만 · 포탈 설계도는 빼기. {} = 없음
static func blueprint_bonus(t: TerritoryLogic, id: String) -> Dictionary:
	var data: BuildingData = TerritoryLogic.building_data(id)
	if id == "portal" or t.blueprint_mats.has(id) or data == null:
		return {}
	return data.cost_magic.duplicate()


## 「 + 그림자 비단 3」 (없으면 "")
static func blueprint_bonus_text(t: TerritoryLogic, id: String) -> String:
	var parts: PackedStringArray = []
	var bonus: Dictionary = blueprint_bonus(t, id)
	for key: String in bonus:
		parts.append("%s %d" % [Goods.title(key), int(bonus[key])])
	return " + " + " · ".join(parts) if not parts.is_empty() else ""


static func _give_blueprint_mats(t: TerritoryLogic, id: String) -> void:
	t.last_blueprint_bonus = blueprint_bonus_text(t, id)
	var bonus: Dictionary = blueprint_bonus(t, id)
	if bonus.is_empty():
		return
	t.blueprint_mats.append(id)
	for key: String in bonus:
		t.gain(key, int(bonus[key]))  # 상한을 넘으면 넘친 물건 창 (logistics)


## 업그레이드 비용: {gold·wood·stone·steel·blood·재료 id: 수} (건설비 × 2.5 / × 5 (금화는 × 1.75 / × 3) + 밤 재료, 적어도 금화 15 / 45). 더 못 올리면 {}
static func upgrade_cost(t: TerritoryLogic, b: Dictionary) -> Dictionary:
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var level: int = b.get("level", 1)
	if level >= data.max_level or _later_act(t, data, level + 1):
		return {}
	if t.rules.upgrade_costs.has(String(b.id)):  # 레벨별 비용을 따로 정한 건물 (C-099)
		var fixed: Array = t.rules.upgrade_costs[String(b.id)]
		return (fixed[mini(level - 1, fixed.size() - 1)] as Dictionary).duplicate()
	var mult: float = t.rules.upgrade_cost_mult[level - 1]
	var cost: Dictionary = {}
	var base: Dictionary = data.cost()
	for key: String in base:
		if base[key] > 0:
			cost[key] = ceili(base[key] * (t.rules.upgrade_gold_mult[level - 1] if key == "gold" else mult))
	# 업그레이드는 가공 재료로 (C-021): 나무 → 판자 · 돌 → 벽돌 (절반)
	for pair: Array in [["wood", "plank"], ["stone", "brick"]]:
		if cost.has(pair[0]):
			cost[pair[1]] = int(cost.get(pair[1], 0)) + ceili(int(cost[pair[0]]) / 2.0)
			cost.erase(pair[0])
		var over: int = int(cost.get(pair[1], 0)) - t.rules.upgrade_refined_max[level - 1]
		if over > 0:  # 넘는 가공품은 원재료 두 배로
			cost[pair[1]] = t.rules.upgrade_refined_max[level - 1]
			cost[pair[0]] = mini(over * 2, t.rules.upgrade_raw_max[level - 1])
	var extra: Dictionary = data.upgrade_items[level - 1]
	for key: String in extra:
		cost[key] = cost.get(key, 0) + int(extra[key])
	cost["gold"] = maxi(int(cost.get("gold", 0)), t.rules.upgrade_gold_min[level - 1])  # 금화가 안 들던 건물도 조금은
	var off: int = int(t.quest_board.discounts.get(String(b.id), 0))  # 의뢰 보상 「업그레이드 할인」 (C-114)
	if off > 0:
		for key: String in cost:
			cost[key] = ceili(int(cost[key]) * (100 - off) / 100.0)
	return cost


## 지금 막에서 오를 수 있는 마지막 레벨 (건물 창의 단계 줄 · 다음 칸 미리 보기)
static func top_level(t: TerritoryLogic, b: Dictionary) -> int:
	var data: BuildingData = TerritoryLogic.building_data(String(b.id))
	var top: int = int(b.get("level", 1))
	while top < data.max_level and not _later_act(t, data, top + 1):
		top += 1
	return top


## 그 레벨이 2막으로 미룬 연구를 기다리나: 1막에서는 지금 레벨이 끝
static func _later_act(t: TerritoryLogic, data: BuildingData, next: int) -> bool:
	if next - 2 >= data.upgrade_reqs.size():
		return false
	for entry: String in String(data.upgrade_reqs[next - 2]).split("|", false):
		var id: String = entry.strip_edges().trim_prefix("research:")
		if entry.contains("research:") and not t.research.done.has(id) and ResearchLogic.put_off(id):
			return true
	return false


static func upgrade_block_reason(t: TerritoryLogic, uid: int) -> String:
	var b: Dictionary = t.by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if b.days_left > 0:
		return "짓는 중"
	if b.get("upgrading", false):
		return "올리는 중"
	if b.id == "portal" and not t.gate_lit:  # C-335
		return "먼저 고쳐야 함" if bool(b.get("broken", false)) else "밤에 마을과 먼저 이어야 함"
	var cost: Dictionary = upgrade_cost(t, b)
	if cost.is_empty():
		return "최고 레벨" if TerritoryLogic.building_data(b.id).max_level > 1 else "업그레이드 없음"
	for req: Dictionary in upgrade_conditions(t, b):  # 업그레이드 조건 (C-184): 첫 번째 안 맞는 것
		if not req.ok:
			return String(req.text)
	for key: String in cost:
		if t.available(key) < int(cost[key]):
			return "%s 부족 (%d 필요)" % [Goods.title(key), cost[key]]
	return ""


## 다음 레벨 업그레이드 조건 (C-184, buildings.md 2-1장): [{text, ok}]. 3레벨은 영지 단계가 먼저, 그다음 buildings.csv `upgrade_req_2/3`
static func upgrade_conditions(t: TerritoryLogic, b: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var next: int = int(b.get("level", 1)) + 1
	if data == null or next > data.max_level:
		return list
	if next >= 3 and not (next - 2 < data.upgrade_reqs.size() and String(data.upgrade_reqs[next - 2]).contains("stage:")):  # 단계를 따로 정한 건물 (밤의 장원)은 그 줄만
		list.append({"text": "3레벨은 영지 %d단계부터" % t.rules.level3_stage, "ok": t.stage >= t.rules.level3_stage})
	if next - 2 < data.upgrade_reqs.size():
		for entry: String in String(data.upgrade_reqs[next - 2]).split("|", false):
			list.append(_upgrade_req(t, entry.strip_edges()))
	return list


## 조건 한 줄: 「제재소가 있어야 합니다」 · 「영지민 30명 (지금 22)」
static func _upgrade_req(t: TerritoryLogic, entry: String) -> Dictionary:
	var kind: String = entry.get_slice(":", 0)
	var arg: String = entry.get_slice(":", 1)
	match kind:
		"built":
			return {"text": "%s 있어야 합니다" % BuildUnlocks.josa(BuildUnlocks.name_now(arg), "이", "가"), "ok": BuildUnlocks.built_level(t, arg) >= 1}
		"level":
			var n: int = int(entry.get_slice(":", 2))
			return {"text": "%s 있어야 합니다" % BuildUnlocks.josa(BuildUnlocks.level_name(arg, n), "이", "가"), "ok": BuildUnlocks.built_level(t, arg) >= n}
		"residents":
			return {"text": "영지민 %s명 (지금 %d)" % [arg, t.book.population()], "ok": t.book.population() >= int(arg)}
		"companions":
			var have: int = int(t.unlocks.counts.get("companions", 0))
			return {"text": "동료 %s명 (지금 %d)" % [arg, have], "ok": have >= int(arg)}
		"research":
			var r: ResearchData = ResearchLogic.data(arg)
			return {"text": "지하 연구실: 「%s」 연구 뒤에 열립니다" % (r.display_name if r != null else arg), "ok": t.research.done.has(arg)}
		"stage":
			return {"text": "영지 %s단계 (승급 의식 뒤에 열립니다)" % arg, "ok": t.stage >= int(arg)}
	return {"text": entry, "ok": false}


## 업그레이드 주문: 비용을 바로 냄 (C-059). 건축공이 와서 건물 시간 × 1.5 (2레벨) · × 2 (3레벨)
static func upgrade(t: TerritoryLogic, uid: int) -> bool:
	if upgrade_block_reason(t, uid) != "":
		return false
	var b: Dictionary = t.by_uid(uid)
	b.upgrading = true
	b.build_min = t.upgrade_minutes(b)
	t.open_site(b, upgrade_cost(t, b))
	t.quest_board.discounts.erase(String(b.id))  # 할인은 한 번만
	return true


## 지금 건물 레벨로 켜진 밤 보너스 id 목록 (day-play.md 3장 기둥 ①)
static func night_bonuses(t: TerritoryLogic) -> Array[String]:
	var list: Array[String] = []
	for b in t.buildings:
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		if not t.is_on(b):
			continue
		if data.night_bonus != "" and not list.has(data.night_bonus):
			list.append(data.night_bonus)  # 1레벨부터 (관 안치소 · 박쥐 둥지 · 혈족 회랑, C-011)
		if data.night_bonuses.is_empty():
			continue
		for lv in range(2, b.get("level", 1) + 1):
			if lv - 2 >= data.night_bonuses.size():  # 4레벨 건물 (길드, C-099)
				break
			var id: String = data.night_bonuses[lv - 2]
			if id != "" and not list.has(id):
				list.append(id)
	return list


## 다음 단계 승급 조건 (buildings.md 3장). 없으면 {} (1막 마지막 단계)
static func stage_up_cost(t: TerritoryLogic) -> Dictionary:
	var index: int = t.stage - 1
	if t.stage >= t.rules.act1_last_stage:  # 새 이야기 1막은 2단계까지
		return {}
	return RulePath.stage_cost(t, t.rules.stage_up[index]) if index >= 0 and index < t.rules.stage_up.size() else {}


## 승급 조건 줄 (C-202): [{key, name, have, want, ok}] — 창 · 급한 일 줄 · 막힌 까닭이 모두 이것을 씀
static func stage_up_needs(t: TerritoryLogic) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var cost: Dictionary = stage_up_cost(t)
	for key: String in cost:
		var have: int = 0
		var label: String = ""
		match key:
			"residents":
				have = t.book.people.size()
				label = "영지민"
			"strong":
				have = t.strong_kills + t.gate_kills  # 문지기는 더 센 몹이라 같이 침 (서쪽으로만 간 사람)
				label = "강적"
			"gate":
				have = t.gate_kills
				label = "문지기"
			_:
				have = t.available(key)
				label = Goods.title(key)
		list.append({"key": key, "name": label, "have": have, "want": int(cost[key]), "ok": have >= int(cost[key])})
	return list


## 승급 의식을 못 하는 이유 ("" = 가능, buildings.md 3장)
static func stage_up_block_reason(t: TerritoryLogic) -> String:
	if stage_up_cost(t).is_empty():
		return "더 오를 단계 없음"
	var missing: PackedStringArray = []
	for n: Dictionary in stage_up_needs(t):
		if not n.ok:
			missing.append("%s %d / %d" % [n.name, n.have, n.want])
	return "" if missing.is_empty() else "모자람: " + " · ".join(missing)


## 승급 의식: 피 · 금화 · 재료를 쓰고 영지 단계 +1 (영주 집 레벨 = 피 상한 +100, 다음 건물 · 연구 열림). 결과 문장
static func stage_up(t: TerritoryLogic) -> String:
	var reason: String = stage_up_block_reason(t)
	if reason != "":
		return reason
	for n: Dictionary in stage_up_needs(t):
		if not n.key in ["residents", "strong", "gate"]:
			t.pay({n.key: n.want})
	t.stage += 1
	t.reasons.on_stage(t.stage)  # 영주 집 유품 (C-138)
	var line: String = "승급 의식: 영지가 %d단계가 되었습니다. 피 상한 %d · 영주 식사 하루 피 %d. 세바스: 성이 조금 더 성다워졌습니다." % [t.stage, t.blood_cap(), t.lord_meal()]
	t.events.append(line)
	return line


## 지하실 무너진 벽을 치움: 재료를 내면 그 자리에서 (승급 전에도 됨). 치웠으면 true
static func clear_cellar_wall(t: TerritoryLogic) -> bool:
	if not t.research.open or t.research.level >= 2 or not t.can_pay(t.rules.cellar_wall_cost):
		return false
	t.pay(t.rules.cellar_wall_cost)
	t.research.level = 2
	return true


## 다음 단계에 열리는 것 (C-200, 영주 집 창): [[이름, 내용]]. 2단계만 (3단계 몫은 아직 안 정함). 숫자 · 건물은 데이터에서
static func stage_opens(t: TerritoryLogic) -> Array[Array]:
	var list: Array[Array] = []
	if t.stage != 1:
		return list
	var next: int = t.stage + 1
	var names: PackedStringArray = []
	for d in TerritoryLogic.buildable_list(next):
		if d.unlock_stage == next:
			names.append(d.display_name + (" (설계도 필요)" if d.blueprint and d.id != "portal" else ""))
	list.append(["새 건물", " · ".join(names)])
	if t.rules.level3_stage == next:
		list.append(["건물", "3레벨까지 올리기"])
	if not t.map.land.is_empty() and t.map.land_cells(next) > t.map.land_cells(t.stage):  # C-210: 승급 = 땅이 넓어짐
		list.append(["땅", "%s칸 → %s칸 (숲이 물러남)" % [t.map.land_cells(t.stage), t.map.land_cells(next)]])
	list.append(["칙령", "칸 +1"])
	list.append(["영주 집", "피 상한 +100 · 지하 감옥 +%d칸" % t.rules.prison_cells_per_stage])
	var meals: PackedInt32Array = t.rules.meal_lord_by_stage
	if meals.size() > t.stage:
		list.append(["영주 식사", "하루 피 %d → %d" % [meals[t.stage - 1], meals[t.stage]]])
	return list


## 승급 조건 안내 문장 ("2단계: 영지민 20 + 피 100 + 판자 30 + …")
static func stage_up_text(t: TerritoryLogic) -> String:
	if stage_up_cost(t).is_empty():
		return "더 오를 단계 없음"
	var parts: PackedStringArray = []
	for n: Dictionary in stage_up_needs(t):
		parts.append("%s %d" % [n.name, n.want])
	return "%d단계: %s" % [t.stage + 1, " + ".join(parts)]
