class_name Spoils
extends RefCounted
## 귀환 보상과 칙령 (rewards.md · cards.md, C-055 · C-297): 전리품 3장 뽑기 · 고르기, 칙령 칸 · 서랍 · 태그. RunState가 하나 들고 있음 (run.spoils).
## 이번 귀환에 남은 고르기 횟수 (보스 밤은 2, 이긴 전투가 없으면 0)
var picks_left: int = 0
## 가진 칙령: 장착 칸 · 서랍 · 「+」 · 성장 (cards.md, C-055). 영지와 같은 객체
var edict_set: EdictSet = EdictSet.new()
## 제단에 건 칙령 id 전부 (칸 순서, 읽기만) = edict_set.equipped()
var edicts: Array[String]:
	get:
		return edict_set.equipped()
## 지금 보여 주는 밤의 전리품 3장 "종류:id" (edict:sharp_fangs · decree:festival · refine). 고르거나 다시 뽑으면 비움
var edict_offer: PackedStringArray = []
## 이번 밤 이긴 전투 수 (금색 확률, rewards.md 3장)
var night_wins: int = 0
## 오늘 밤 현상수배 정예를 잡았나 (C-059 금색 보장, 귀환 정산이 세움)
var bounty_tonight: bool = false
## 오늘 밤 금색 보장 (C-129): 강한 몹 처치 · 영지 가장 깊은 거점 (20칸)을 처음 엶 · 포위 방어 승리 (귀환 정산이 세움)
var spoils_gold_night: bool = false
## 오늘 밤 쓰러뜨린 문지기 이름 ("" = 없음) — 두 번 고르기 (C-129)
var gatekeeper_tonight: String = ""
## 이번 밤에 보스를 쓰러뜨렸나 (보상 2번)
var boss_killed: bool = false
## 퀘스트 전리품을 고르는 중 ({title, grade}, {} = 아님): 귀환 화면 · 낮 퀘스트 보상 화면이 같은 3장을 씀
var quest_spoil_now: Dictionary = {}
## 이번 귀환 전리품이 서장 첫 전리품인가 (칙령 3장, 피 태그 1장 포함)
var opening_spoils: bool = false

## 칸을 여는 일 셋 (locked_slots)
const SLOT_FROM: Array[String] = ["%d일 새벽", "영지 승급", "금니 바르그를 이김"]
static var _edict_cache: Array[CardData] = []
var _run: WeakRef


func _init(run: RunState) -> void:
	_run = weakref(run)


func _r() -> RunState:
	return _run.get_ref() as RunState


## 귀환 보상 고르기 수 (rewards.md 3장): 이긴 전투가 없으면 0, 문지기를 잡은 밤 (밤 지도) · 보스 밤 (고정 전투 런)은 2 — 최대 2
func picks_for_night(boss: bool) -> int:
	if night_wins <= 0:
		return 0
	return 2 if boss else 1


## 칙령 칸 (한 줄): 2로 시작 → 5일 새벽 · 승급 · 처음으로 문지기를 잡으면 하나씩 → 최대 5 (cards.md 2장)
func edict_slots() -> int:
	return _r().plan.edict_slots_base + SLOT_FROM.size() - locked_slots().size()


## 아직 안 열린 칸을 여는 일 (열리는 차례대로, 제단의 자물쇠 툴팁)
func locked_slots() -> Array[String]:
	var run: RunState = _r()
	var out: Array[String] = []
	if run.territory == null or run.territory.day < run.plan.edict_slot_day:
		out.append(SLOT_FROM[0] % run.plan.edict_slot_day)
	if run.territory == null or run.territory.stage < 2:
		out.append(SLOT_FROM[1])
	if not run.field_flags.keys().any(func(k: String) -> bool: return k.begins_with(Flags.GATE)):
		out.append(SLOT_FROM[2])
	return out


## 칸 수 한 줄: 「2/3 · 서랍 2/4」 (귀환 · 퀘스트 보상 화면이 앞에 「칙령 칸」을 붙임)
func edict_count_text() -> String:
	return "%d/%d · 서랍 %d/%d" % [edict_set.worn.size(), edict_slots(), edict_set.drawer.size(), drawer_slots()]


## 서랍 칸: 4 → 영주 집 서재에서 피 30 → 5 · 피 60 → 6 (C-306: 피 상한 100인 1단계에서도 살 수 있게)
func drawer_slots() -> int:
	var run: RunState = _r()
	return run.plan.drawer_slots_base + edict_set.drawer_bought


## 서랍을 한 칸 더 넓히는 피. 더 못 넓히면 -1
func drawer_slot_cost() -> int:
	var run: RunState = _r()
	if edict_set.drawer_bought >= run.plan.drawer_slot_costs.size():
		return -1
	return run.plan.drawer_slot_costs[edict_set.drawer_bought]


func buy_drawer_slot() -> bool:
	var run: RunState = _r()
	var cost: int = drawer_slot_cost()
	if cost < 0 or not run.take_blood(cost):
		return false
	edict_set.drawer_bought += 1
	return true


func has_edict(card_id: String) -> bool:
	return edict_set.has(card_id)


## 칙령 효과 첫 수치 (「+」 · 거울 복사 반영, 장착 안 했으면 0)
func edict_value(card_id: String) -> float:
	return edict_set.value(card_id)


## 전투에 넘기는 칙령 효과 (EncounterData.edicts): 전투 안에서 쓰는 카드 수치 + 태그 단계
func edict_battle_values() -> Dictionary:
	var run: RunState = _r()
	var values: Dictionary = {}
	for card_id: String in ["sharp_fangs", "dread_aura", "blood_cycle", "blood_pact", "wind_excuse", "kneel", "mist_chalice", "silent_wings", "hurled_warning", "benevolent_lord"]:
		if has_edict(card_id):
			values[card_id] = edict_value(card_id)
	if has_edict("undying_coffin") and not run.coffin_spent:
		values["undying_coffin"] = edict_value("undying_coffin")
	if has_edict("blood_oath"):  # 피의 서약의 대가: 동료가 받는 피해 +
		values["blood_oath_cost"] = edict_set.value2("blood_oath")
	if has_edict("rumor_master"):  # 소문의 주인: 의심 10마다
		var steps: int = Act2Plan.held_lands(run.field_flags) if edict_set.revealed else floori((run.territory.suspicion if run.territory != null else 0) / 10.0)
		values["rumor_master"] = minf(edict_value("rumor_master") * steps, edict_set.value2("rumor_master"))
	if edict_set.revealed:  # 공개 뒤의 횃불 던지기를 막는 칙령 둘
		values["fewer_torches"] = roundi(edict_value("iron_curfew"))
		values["slow_torches"] = edict_value("accomplice_village")
	var path: String = RulePath.of(run.territory)
	if path == "fear" and values.has("dread_aura"):  # 「공포의 기운」: 칙령을 걸었을 때만 +3초
		values["dread_aura"] = float(values.dread_aura) + run.plan.scale_dread_bonus
	elif path == "love" and (not run.prayer_spent or values.has("benevolent_lord")):  # 「영지의 기도」 (C-160): 밤에 한 번 (자애로운 영주면 전투마다) 영주 HP 30%↓ 보호막
		values["land_prayer"] = run.plan.scale_prayer_shield
	for tag: String in EdictSet.BONUS:
		values["tag_" + tag] = edict_tag_level(tag)
	return values


## 밤에 오른 의심에 곱할 값: 철의 통금 · 공범의 마을 (마을의 믿음 2 이상)
func night_suspicion_mult() -> float:
	if edict_set.revealed:
		return 1.0
	var mult: float = 1.0 - edict_value("iron_curfew") / 100.0
	if has_edict("accomplice_village") and LieThread.trust(_r()) >= roundi(edict_set.value2("accomplice_village")):
		mult *= 1.0 - edict_value("accomplice_village") / 100.0
	return maxf(mult, 0.0)


## 영지가 칙령을 보게 함 (같은 객체를 나눠 씀: 고르면 영지에도 바로)
func link_edicts() -> void:
	var run: RunState = _r()
	edict_set.plus_mult = run.plan.edict_plus_mult
	if run.territory != null:
		run.territory.edict_set = edict_set
		edict_set.revealed = run.territory.secret.revealed


## 장착한 칙령의 태그별 장수 (거울 복사 포함): {"blood": 2, …}
func edict_tag_counts() -> Dictionary:
	return edict_set.tag_counts()


## 태그 보너스 단계 (cards.md 4장): 0 · 2 버릇 · 3 칭호
func edict_tag_level(tag: String) -> int:
	return edict_set.tag_level(tag)


## 이번 고르기가 금색(희귀 이상) 1장을 보장하는가 (C-129): 강한 몹 처치 · 가장 깊은 거점을 처음 엶 · 포위 방어 승리 ·
## edict_gold_wins (7)승 이상 · 현상수배 처치 · 문지기 처치 두 번째 고르기 (고정 전투 런은 보스 밤)
func edict_gold_guaranteed() -> bool:
	var run: RunState = _r()
	if not quest_spoil_now.is_empty():  # 퀘스트 전리품 (C-141): 💀4만 금색 보장
		return int(quest_spoil_now.get("grade", 3)) >= 4
	return is_bonus_pick() or night_wins >= run.plan.edict_gold_wins or bounty_tonight or spoils_gold_night


## 두 번째 고르기 (금색 보장, 유니크 후보 포함): 밤 지도 = 문지기를 잡은 밤, 고정 전투 런 = 보스 밤
func is_bonus_pick() -> bool:
	return quest_spoil_now.is_empty() and gatekeeper_tonight != "" and picks_left == 1


## 귀환 정산 (C-129): 이 밤에 새로 생긴 깃발로 금색 보장 · 문지기 이름을 셈 (field_flags에 합치기 전에 부름)
func spoils_night_marks(night: NightMapLogic) -> void:
	var run: RunState = _r()
	for key: String in night.flags:
		if run.field_flags.has(key):
			continue
		if key.begins_with(Flags.SLAIN):  # 강한 몹 (경계 강적 · 문지기)
			spoils_gold_night = true
			var at: String = key.get_slice(":", 1)
			if String(night.map.site(at).get("role", "")) == "gate":
				gatekeeper_tonight = String(((night.map.strong as Dictionary).get(at, {}) as Dictionary).get("name", "문지기"))
		elif key.begins_with(Flags.BASE_OPEN):  # 영지 가장 깊은 거점 (20칸)을 처음 엶 (교차 마을 · 다른 거점은 아님)
			var s: Dictionary = night.map.site(key.get_slice(":", 1))
			if String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == 20:
				spoils_gold_night = true
		elif key.begins_with(Flags.WANTED):  # 현상수배 처치
			bounty_tonight = true
	if night.baron_pushed:  # 남작군 ⚑ 밀어내기 (C-134): 전리품 금색 보장
		spoils_gold_night = true
	if night.siege_result == "held":  # 포위 방어 승리
		spoils_gold_night = true


## 지금 고를 전리품 3장. 이미 뽑아 둔 게 있으면 그대로 (저장 · 불러오기로 다시 뽑지 못하게)
func make_spoils_offer() -> Array[Dictionary]:
	if edict_offer.is_empty():
		edict_offer = _draw_spoils()
	var list: Array[Dictionary] = []
	for entry: String in edict_offer:
		list.append(spoil_info(entry))
	return list


## 전리품 한 장 설명: {entry, kind, id, card (칙령이면), name, text, plus (이미 가진 칙령 → 「+」)}
func spoil_info(entry: String) -> Dictionary:
	var run: RunState = _r()
	var kind: String = entry.get_slice(":", 0)
	var id: String = entry.get_slice(":", 1) if entry.contains(":") else ""
	var info: Dictionary = {"entry": entry, "kind": kind, "id": id, "card": null, "name": "", "text": "", "plus": false}
	match kind:
		"edict":
			var card: CardData = load_edict(id)
			info.card = card
			info.name = card.display_name if card != null else id
			info.text = edict_set.text_of(card)
			info.plus = edict_set.owns(id)
		"decree":
			var decree: Dictionary = decree_data(id)
			info.name = String(decree.get("name", id))
			info.text = String(decree.get("text", ""))
		"refine":
			info.name = "칙령 다듬기"
			info.text = "장착한 칙령 하나를 「+」로 (효과 ×%s)" % str(run.plan.edict_plus_mult)
		"trinket":  # 장신구 (C-056)
			var tdata: EquipmentData = load("res://data/equipment/%s.tres" % id)
			info.name = tdata.display_name
			info.text = String(RunState.TRINKET_TEXT.get(tdata.option, tdata.option)) + " · 같은 것을 또 얻으면 「+」 (최대 HP +5%씩)"
			info.plus = run.gear_rack.gear.any(func(g: Dictionary) -> bool: return g.id == id)
		"blueprint":  # 설계도 (C-054) + 그 건물 마법 재료 (C-173)
			var data: BuildingData = TerritoryLogic.building_data(id)
			info.name = (data.display_name if data != null else id) + (BuildingLevels.blueprint_bonus_text(run.territory, id) if run.territory != null else "")
			info.text = (" · ".join(WorkReport.tip_plain(run.territory, data, 1)) if run.territory != null else " · ".join(data.tooltip)) if data != null else ""
		"visitor":  # 찾아온 사람 (C-054): 숙련 ★3, 드물게 장인
			if id == "sup" or id == "hunter":  # 감독 ★2 · 모험가 ★3 (C-099)
				var star: int = int(entry.get_slice(":", 2))
				var who: Dictionary = _visitor_sup_info(entry)
				if id == "sup" and String(who.fit) != "":  # 누구인지 · 무엇을 잘하는지 (C-307)
					var tr: TerritoryRules = run.territory_rules()
					info.name = "관리인 %s %s" % [who.name, "★".repeat(star)]
					var lines: PackedStringArray = ["%s 효율 +%d%%%s" % [TerritoryLogic.building_data(String(who.fit)).display_name, roundi(tr.sup_fit_bonus[star - 1] * 100.0), " (아직 없는 건물)" if run.territory == null or run.territory.count_built(String(who.fit)) == 0 else ""]]
					for tid: String in who.traits:
						lines.append("%s: %s" % [tr.sup_traits[tid].name, tr.sup_traits[tid].text])
					info.text = " · ".join(lines)
					info.other = "다른 건물은 +%d%%" % roundi(tr.sup_other_bonus[star - 1] * 100.0)
					return info
				info.name = "%s %s" % ["관리인 후보" if id == "sup" else "동료 후보", "★".repeat(star)]
				info.text = "내일 아침 성에 옵니다. " + ("건물 하나를 잘 감독합니다." if id == "sup" else "밤에 데려갈 수 있습니다 (길드 자리 1).")
				return info
			var artisan: String = entry.get_slice(":", 2) if entry.get_slice_count(":") > 2 else ""
			var r: TerritoryRules = run.territory_rules()
			info.name = String(r.artisans[artisan][0]) if artisan != "" else "숙련 일꾼 (%s ★3)" % id_skill_name(id)
			info.text = ("장인 — %s에 앉히면 「명품」" % TerritoryLogic.building_data(String(r.artisans[artisan][1])).display_name) if artisan != "" else "갈림길에 숙련 일꾼이 찾아왔습니다. 바로 영지민으로."
	return info


func id_skill_name(skill: String) -> String:
	var run: RunState = _r()
	if run.territory != null:
		return String(run.territory.book.table.skills.get(skill, skill))
	return skill


## 이 전리품을 고르려면 대상을 골라야 하나: 칙령 다듬기 · 칸과 서랍이 다 찬 새 칙령 · 서랍이 찬 포고 (→ 불태울 것)
func spoil_needs_target(entry: String) -> bool:
	var info: Dictionary = spoil_info(entry)
	match String(info.kind):
		"refine":
			return true
		"edict":
			return not info.plus and not edict_room() and edict_set.drawer.size() >= drawer_slots()
		"decree":
			return edict_set.drawer.size() >= drawer_slots()
	return false


## 전리품을 고른다. target = 칙령 다듬기면 「+」할 장착 칙령, 자리가 없으면 불태울 칙령 · 포고 (피 +10). 성공하면 true
func pick_spoil(entry: String, target: String = "") -> bool:
	var run: RunState = _r()
	if not edict_offer.has(entry):
		return false
	var info: Dictionary = spoil_info(entry)
	var id: String = info.id
	match String(info.kind):
		"edict":
			if info.plus:
				if edict_set.is_plus(id):
					return false
				edict_set.plus.append(id)
			elif opening_spoils and run.opening.active() and _place_in_drawer(id, ""):  # 서장 첫 칙령은 서랍으로 (C-267): 끼우는 것을 낮에 직접 해 봄 (p_edict)
				pass
			elif not _place_edict(id, target):
				return false
		"decree":
			if not _place_in_drawer(EdictSet.DECREE_PREFIX + id, target):
				return false
		"refine":
			if not edicts.has(target) or edict_set.is_plus(target) or target == EdictSet.MIRROR:
				return false
			edict_set.plus.append(target)
		"blueprint":
			if run.territory == null or BuildingLevels.grant_blueprint(run.territory, run.rng, id) == "":
				return false
		"trinket":
			run.gear_rack.add_trinket(id)
		"visitor":
			if run.territory == null:
				return false
			if id == "sup" or id == "hunter":  # 감독 · 모험가 (C-099): 다음 아침 성에
				var come: Dictionary = {"type": id, "why": "찾아온 사람"}
				come.merge(_visitor_sup_info(entry))
				run.territory.arrivals.append(come)
				var said: Array[String] = []
				run.take_arrivals(said)  # 새벽 = 아침: 바로 성에
				if run.last_night.has("notes"):
					(run.last_night.notes as Array).append_array(said)
			else:
				_welcome_visitor(id, String(entry.get_slice(":", 2)) if entry.get_slice_count(":") > 2 else "")
		_:
			return false
	if opening_spoils:  # 서장 「첫 전리품」 (C-139)
		opening_spoils = false
		run.opening.note("spoils")
	_end_pick()
	return true


## 칙령 다듬기로 「+」할 수 있는 장착 칙령
func refine_targets() -> Array[String]:
	var list: Array[String] = []
	for card_id: String in edicts:
		if not edict_set.is_plus(card_id) and card_id != EdictSet.MIRROR and not list.has(card_id):
			list.append(card_id)
	return list


## 제단에 빈 칸이 있나
func edict_room() -> bool:
	return edict_set.worn.size() < edict_slots()


## 자리가 없을 때 불태울 수 있는 것: 새 칙령 = 건 칙령 + 서랍 · 포고 = 서랍
func burn_targets(info: Dictionary) -> Array[String]:
	return edict_set.worn + edict_set.drawer if String(info.kind) == "edict" else edict_set.drawer.duplicate()


func _place_edict(card_id: String, burn: String) -> bool:
	if edict_room():
		edict_set.worn.append(card_id)
		edict_set.note_up(card_id, now())
		return true
	if not edict_set.worn.has(burn):
		return _place_in_drawer(card_id, burn)
	var index: int = edict_set.worn.find(burn)
	burn_edict(burn)
	edict_set.worn.insert(index, card_id)
	edict_set.note_up(card_id, now())
	return true


func _place_in_drawer(entry: String, burn: String) -> bool:
	if edict_set.drawer.size() < drawer_slots():
		edict_set.drawer.append(entry)
		return true
	if edict_set.drawer.has(burn):
		burn_edict(burn)
		edict_set.drawer.append(entry)
		return true
	return false


## 칙령 · 포고를 불태움 (칸 · 서랍에서 사라짐, 피 +10). 받은 피 (없으면 0)
func burn_edict(entry: String) -> int:
	var run: RunState = _r()
	if edict_set.worn.has(entry):
		edict_set.worn.erase(entry)
	elif edict_set.drawer.has(entry):
		edict_set.drawer.erase(entry)
	else:
		return 0
	if not EdictSet.is_decree(entry):
		edict_set.plus.erase(entry)
	run.give_blood(run.plan.edict_burn_blood)
	return run.plan.edict_burn_blood


## 지금 (게임 분, 날 × 1440 + 시각): 칙령을 걸고 내린 때를 적는 데 씀
func now() -> int:
	var run: RunState = _r()
	return run.territory.day * 1440 + run.territory.minute if run.territory != null else run.current_day() * 1440


## 걸려 있는 칙령을 지금 내릴 수 있나: 하루에 한 장 (방금 건 것은 언제나)
func can_take_down(card_id: String) -> bool:
	return edict_set.can_take_down(card_id, now())


## 오늘 내릴 몫이 남았나 (제단의 표시)
func swap_left() -> bool:
	return edict_set.down_day != now() / 1440


## 서랍 칙령을 제단에 걺. 빈 칸이 있으면 그냥, 없으면 replace_id를 내리고 그 자리에 (하루에 한 장). 성공하면 true
func equip_edict(card_id: String, replace_id: String = "") -> bool:
	if not edict_set.drawer.has(card_id) or EdictSet.is_decree(card_id):
		return false
	if edict_room():
		edict_set.drawer.erase(card_id)
		edict_set.worn.append(card_id)
	else:
		if not can_take_down(replace_id):
			return false
		edict_set.note_down(replace_id, now())
		edict_set.worn[edict_set.worn.find(replace_id)] = card_id
		edict_set.drawer[edict_set.drawer.find(card_id)] = replace_id
	edict_set.note_up(card_id, now())
	return true


## 건 칙령을 서랍으로 (서랍에 자리가 있고, 오늘 아직 안 내렸을 때)
func unequip_edict(card_id: String) -> bool:
	if not can_take_down(card_id) or edict_set.drawer.size() >= drawer_slots():
		return false
	edict_set.note_down(card_id, now())
	edict_set.worn.erase(card_id)
	edict_set.drawer.append(card_id)
	return true


## 건 칙령을 칸 index로: 다른 칙령이 있으면 자리 바꿈, 빈 칸이면 맨 뒤로 (거울의 「앞 칸」을 고를 때. 내리는 것이 아니라 언제나)
func place_edict(card_id: String, index: int) -> bool:
	var row: Array[String] = edict_set.worn
	var at: int = row.find(card_id)
	if at < 0 or index < 0 or index >= edict_slots() or index == at:
		return false
	if index < row.size():
		row[at] = row[index]
		row[index] = card_id
	else:
		row.remove_at(at)
		row.append(card_id)
	return true


## 칸보다 많이 걸린 저장: 뒤에서부터 서랍으로 → 서랍도 넘치면 「+」 없는 낮은 등급부터 불태움 (피 +10)
func fit_slots() -> void:
	var run: RunState = _r()
	while edict_set.worn.size() > edict_slots():
		edict_set.drawer.append(edict_set.worn.pop_back())
	var burned: PackedStringArray = []
	while edict_set.drawer.size() > drawer_slots():
		var list: Array = edict_set.drawer.filter(func(e: String) -> bool: return not EdictSet.is_decree(e))
		if list.is_empty():
			break
		var rank: Callable = func(e: String) -> int: return load_edict(e).grade + (100 if edict_set.is_plus(e) else 0)
		var worst: String = list.reduce(func(a: String, b: String) -> String: return b if rank.call(b) < rank.call(a) else a)
		burned.append("「%s」" % load_edict(worst).display_name)
		burn_edict(worst)
	if not burned.is_empty() and run.territory != null:
		run.territory.castle.lines.append("제단이 좁아져 서랍에도 다 들어가지 않는 %s 불태웠습니다. (피 +%d)" % [BattleTypes.josa(" · ".join(burned), "을", "를"), burned.size() * run.plan.edict_burn_blood])


## 이 칙령을 걸면 지금 빌드가 어떻게 되나 한 줄 (전리품 카드 · 제단 설명 칸)
func fit_line(card_id: String) -> String:
	var card: CardData = load_edict(card_id)
	if card == null:
		return ""
	if edict_set.owns(card_id) and edict_set.is_plus(card_id):
		return ""
	if card_id == EdictSet.MIRROR:
		return "거울은 앞 칸을 따라 합니다" if not edicts.is_empty() else "앞에 비출 칙령이 아직 없습니다"
	var tag: String = card.tags[0]
	var name: String = String(CardData.TAG_NAMES[tag])
	var n: int = int(edict_tag_counts().get(tag, 0))
	if edicts.has(card_id):
		return "%s %d장째 걸려 있음" % [name, n]
	match n + 1:
		EdictSet.HABIT:
			return "걸면 %s 2장 — %s" % [name, EdictSet.BONUS[tag].habit]
		EdictSet.TITLE:
			return "걸면 칭호 「%s」" % EdictSet.BONUS[tag].title
	if n >= EdictSet.TITLE:
		return "이미 「%s」" % EdictSet.BONUS[tag].title
	var top: String = ""
	for other: String in edict_tag_counts():
		if int(edict_tag_counts()[other]) >= EdictSet.HABIT:
			top = other
	return "%s 1장째 · 2장이면 효과%s" % [name, "\n(지금은 %s %d장)" % [CardData.TAG_NAMES[top], int(edict_tag_counts()[top])] if top != "" else ""]


## 포고의 지금 뜻: 정체가 드러난 뒤에는 의심을 덜던 포고가 다른 일을 함
func decree_data(decree_id: String) -> Dictionary:
	var row: Dictionary = run_decree(decree_id)
	if edict_set.revealed and row.has("open"):
		var open: Dictionary = (row.open as Dictionary).duplicate()
		open["name"] = row.name
		return open
	return row


func run_decree(decree_id: String) -> Dictionary:
	return _r().plan.decrees.get(decree_id, {})


## 서랍의 포고를 쓴다 (한 번 쓰면 사라짐). 결과 문장 ("" = 못 씀)
func use_decree(decree_id: String) -> String:
	var run: RunState = _r()
	var entry: String = EdictSet.DECREE_PREFIX + decree_id
	if not edict_set.drawer.has(entry) or not run.plan.decrees.has(decree_id):
		return ""
	var decree: Dictionary = decree_data(decree_id)
	if run.territory == null and (decree.has("mood") or decree.has("plank") or decree.has("brick") or decree.has("suspicion") or decree.has("scale")):
		return ""
	edict_set.drawer.erase(entry)
	if decree.has("mood"):
		for p: Dictionary in run.territory.book.people:
			run.territory.book.add_memory_text(p, "decree_" + decree_id, String(decree.name), int(decree.mood), 3)
	for res: String in ["plank", "brick"]:
		if decree.has(res):
			run.territory.set(res, int(run.territory.get(res)) + int(decree[res]))
	if decree.has("suspicion"):
		run.territory.secret.add(int(decree.suspicion), "포고")
	if decree.has("scale"):
		run.territory.add_scale(int(decree.scale), "포고")
	if decree.has("night_minutes"):
		run.decree_night_minutes += int(decree.night_minutes)
	return "%s: %s" % [decree.name, decree.text]


## 칸이 차서 새 카드를 버림 (고르기는 쓴 것으로)
func discard_edict() -> void:
	_end_pick()


## 건너뛸 수 있는가: 서장 첫 전리품은 꼭 한 장 고름 (칙령이 없으면 다음 단계 「칙령 끼우기」가 막힘)
func can_skip_spoils() -> bool:
	return not opening_spoils


## 건너뛰기: 금화 20 (rewards.md 3장)
func skip_edict() -> void:
	var run: RunState = _r()
	if not can_skip_spoils():
		return
	run.add_gold(run.plan.edict_skip_gold)
	_end_pick()


## 다시 뽑기: 피 20으로 3장을 새로. 피가 모자라면 false
func reroll_edict() -> bool:
	var run: RunState = _r()
	if not run.take_blood(run.plan.edict_reroll_blood):
		return false
	edict_offer.clear()
	return true


func _end_pick() -> void:
	quest_spoil_now = {}  # 퀘스트 전리품도 한 장으로 끝 (C-141)
	picks_left = maxi(picks_left - 1, 0)
	edict_offer.clear()


## 보상으로 나올 수 있는 칙령: 「+」까지 끝난 것 · 아직 모르는 스킬의 것 빼고 (가진 것은 「+」로 나옴)
func _edict_pool() -> Array[CardData]:
	var run: RunState = _r()
	var known: Array = run.training.lord_known().map(func(k: SkillData) -> String: return k.id)
	var list: Array[CardData] = []
	for card in all_edicts():
		if not edict_set.is_plus(card.id) and (not run.plan.edict_skills.has(card.id) or known.has(run.plan.edict_skills[card.id])):
			list.append(card)
	return list


## 전리품 3장 (C-055): 종류 확률 (칙령 55 · 포고 20 · 다듬기 10 …) → 최소 2장은 칙령 → 칙령은 등급 확률 · 금색 보장 · 같은 태그 보장
func _draw_spoils() -> PackedStringArray:
	var run: RunState = _r()
	if opening_spoils:  # 서장 첫 전리품 (C-139): 이번만 칙령 3장, 피 태그 1장 포함
		return _opening_edicts()
	var kinds: Array[String] = []
	for i in run.plan.edict_offer_size:
		kinds.append(_pick_spoil_kind(kinds))
	for i in kinds.size():  # 적어도 edict_offer_min장은 칙령
		if kinds.count("edict") < run.plan.edict_offer_min and kinds[i] != "edict":
			kinds[i] = "edict"
	var edict_count: int = kinds.count("edict")
	var drawn: PackedStringArray = _draw_edicts(edict_count)
	var decrees: Array = run.plan.decrees.keys()
	run.shuffle(decrees)
	var out: PackedStringArray = []
	var ci: int = 0
	for kind: String in kinds:
		match kind:
			"edict":
				if ci < drawn.size():
					out.append("edict:" + drawn[ci])
					ci += 1
			"decree":
				if not decrees.is_empty():
					out.append("decree:" + String(decrees.pop_back()))
			"refine":
				out.append("refine")
			"blueprint":
				var bp: String = _random_blueprint(out)
				if bp != "":
					out.append("blueprint:" + bp)
				else:  # 더 얻을 설계도가 없음 → 포고로
					out.append("decree:" + String(decrees.pop_back()) if not decrees.is_empty() else "refine")
			"visitor":
				out.append(_random_visitor())
			"trinket":  # 장신구 (C-056)
				var tid: String = run.gear_rack.random_trinket()
				out.append("trinket:" + tid if tid != "" else "refine")
	return out


## 아직 없는 설계도 건물 하나 (전리품에 이미 나온 것 빼고). 없으면 ""
func _random_blueprint(already: PackedStringArray) -> String:
	var run: RunState = _r()
	if run.territory == null:
		return ""
	var options: Array[String] = BuildingLevels.blueprint_options(run.territory).filter(func(bid: String) -> bool: return not already.has("blueprint:" + bid))  # 받는 쪽 (grant_blueprint)과 같은 목록 (C-307)
	return options[run.rng.randi_range(0, options.size() - 1)] if not options.is_empty() else ""


## 찾아온 사람 (C-054): 20%는 아직 없는 종류의 장인, 아니면 숙련 일꾼 (솜씨 무작위). "visitor:<솜씨>" / "visitor:<솜씨>:<장인>"
func _random_visitor() -> String:
	var run: RunState = _r()
	var r: TerritoryRules = run.territory_rules()
	if run.territory != null and run.rng.randf() < run.plan.visitor_artisan_chance:
		var kinds: Array = r.artisans.keys().filter(func(k: String) -> bool: return not run.territory.artisan_kinds().has(k))
		if not kinds.is_empty():
			var kind: String = kinds[run.rng.randi_range(0, kinds.size() - 1)]
			return "visitor:%s:%s" % [String(r.artisans[kind][2]), kind]
	var skills: Array = ["wood", "stone", "smith", "cook", "farm", "int"]
	return "visitor:" + String(skills[run.rng.randi_range(0, skills.size() - 1)])


## 카드 글에서 꺼낸 관리인 {star, fit, name, traits}. 옛 저장 ("visitor:sup:2")은 별만
func _visitor_sup_info(entry: String) -> Dictionary:
	var part: PackedStringArray = entry.split(":")
	return {"star": int(part[2]), "fit": part[3] if part.size() > 3 else "", "name": part[4] if part.size() > 4 else "",
		"traits": Array(part[5].split(",", false)) if part.size() > 5 else []}


func _welcome_visitor(skill: String, artisan: String) -> void:
	var run: RunState = _r()
	var p: Dictionary = run.territory.book.make("migrant")
	p.skills = {skill: run.territory.rules.artisan_skill if artisan != "" else 3}  # 장인 ★5 (C-258) · 숙련 ★3
	if artisan != "":
		p.artisan = artisan
		p.grade = "artisan"
	else:
		p.grade = "skilled"
	run.territory.book.add(p)


func _pick_spoil_kind(already: Array[String]) -> String:
	var run: RunState = _r()
	var total: int = 0
	var options: Dictionary = {}
	for kind: String in run.plan.spoils_weights:
		var w: int = int(run.plan.spoils_weights[kind])
		if kind == "refine" and (refine_targets().is_empty() or already.has("refine")):
			w = 0
		if not run.plan.spoils_ready.has(kind):  # 아직 없는 종류: 그 몫은 칙령으로 (C-059)
			options["edict"] = int(options.get("edict", 0)) + w
			total += w
			continue
		if w > 0:
			options[kind] = int(options.get(kind, 0)) + w
			total += w
	var roll: int = run.rng.randi_range(1, maxi(total, 1))
	for kind: String in options:
		roll -= int(options[kind])
		if roll <= 0:
			return kind
	return "edict"


## 칙령 n장 뽑기 (cards.md 4장): 등급 확률 → 금색 보장 → 가장 많이 건 태그 1장 보장
func _draw_edicts(count: int) -> PackedStringArray:
	var run: RunState = _r()
	var pool: Array[CardData] = _edict_pool()
	var gold_night: bool = edict_gold_guaranteed()
	var weights: PackedInt32Array = run.plan.edict_weights_gold if gold_night else run.plan.edict_weights
	var picked: Array[CardData] = []
	var remaining: Array[CardData] = pool.duplicate()
	# 등급 먼저 (C-115): 표 값 = 등급 확률. 남은 카드가 없는 등급은 빼고 다시 나눔 → 그 등급 안에서 한 장
	while picked.size() < count and not remaining.is_empty():
		var by_grade: Dictionary = {}
		for card in remaining:
			var index: int = _grade_index(card, weights)
			if not by_grade.has(index):
				by_grade[index] = []
			(by_grade[index] as Array).append(card)
		var total: int = 0
		for index: int in by_grade:
			total += maxi(weights[index], 1)
		var roll: int = run.rng.randi_range(1, maxi(total, 1))
		for index: int in by_grade:
			roll -= maxi(weights[index], 1)
			if roll <= 0:
				var card: CardData = _pick_scaled(by_grade[index])  # 같은 등급 안: 통치 저울 쪽 카드 ×1.5 (C-160)
				picked.append(card)
				remaining.erase(card)
				break
	# 금색 보장: 희귀 이상이 없으면 마지막 장을 남은 희귀 이상으로
	if gold_night and not picked.is_empty() and not picked.any(_is_gold):
		var golds: Array[CardData] = remaining.filter(_is_gold)
		if not golds.is_empty():
			picked[picked.size() - 1] = golds[run.rng.randi_range(0, golds.size() - 1)]
			remaining.erase(picked[picked.size() - 1])
	# 같은 태그 보장: 가장 많이 건 태그 (같으면 모두)가 하나도 없으면, 금색이 아닌 장을 그 태그 카드로
	var owned_tags: Dictionary = edict_tag_counts()
	var most: int = owned_tags.values().max() if not owned_tags.is_empty() else 0
	for tag: String in owned_tags.keys():
		if int(owned_tags[tag]) < most:
			owned_tags.erase(tag)
	if not owned_tags.is_empty() and not picked.is_empty() and not picked.any(func(c: CardData) -> bool: return _shares_tag(c, owned_tags)):
		var matching: Array[CardData] = remaining.filter(func(c: CardData) -> bool: return _shares_tag(c, owned_tags))
		if not matching.is_empty():
			var slot: int = picked.size() - 1
			for i in picked.size():
				if not _is_gold(picked[i]) or not gold_night:
					slot = i
					break
			picked[slot] = matching[run.rng.randi_range(0, matching.size() - 1)]
	var ids: PackedStringArray = []
	for card in picked:
		ids.append(card.id)
	return ids


## 같은 등급 카드 중 한 장: 통치 저울 −50↓ 공포 쪽 · +50↑ 자애 쪽 카드는 무게 × edict_scale_mult (C-160), 나머지 1
func _pick_scaled(cards_in: Array) -> CardData:
	var run: RunState = _r()
	if not cards_in.any(func(c: CardData) -> bool: return edict_scale_mark(c.id) != ""):
		return cards_in[run.rng.randi_range(0, cards_in.size() - 1)]  # 가중치가 없으면 예전과 같은 뽑기
	var weights: Array[float] = []
	var total: float = 0.0
	for card: CardData in cards_in:
		var w: float = run.plan.edict_scale_mult if edict_scale_mark(card.id) != "" else 1.0
		weights.append(w)
		total += w
	var roll: float = run.rng.randf() * total
	for i in cards_in.size():
		roll -= weights[i]
		if roll < 0.0:
			return cards_in[i]
	return cards_in[cards_in.size() - 1]


## 귀환 보상 카드 구석 표시 (C-160): 통치 저울 쪽이라 잘 나오는 카드면 "☠" (공포 −50↓) · "♥" (자애 +50↑), 아니면 ""
func edict_scale_mark(card_id: String) -> String:
	var run: RunState = _r()
	var stage: int = run.territory.secret.scale_stage() if run.territory != null else 0
	if stage <= -2 and run.plan.edict_fear_cards.has(card_id):
		return "☠"
	if stage >= 2 and run.plan.edict_kind_cards.has(card_id):
		return "♥"
	return ""


static func _grade_index(card: CardData, weights: PackedInt32Array) -> int:
	return clampi(card.grade - BattleTypes.Grade.COMMON, 0, weights.size() - 1)


static func _is_gold(card: CardData) -> bool:
	return card.grade >= BattleTypes.Grade.RARE


static func _shares_tag(card: CardData, tags: Dictionary) -> bool:
	for tag: String in card.tags:
		if tags.has(tag):
			return true
	return false


## 칙령 카드 전부 (data/cards, id 순)
static func all_edicts() -> Array[CardData]:
	if not _edict_cache.is_empty():
		return _edict_cache
	for file_name in DirAccess.get_files_at(RunState.EDICT_DIR):
		var path: String = RunState.EDICT_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var card: CardData = load(path)
			if card != null:
				_edict_cache.append(card)
	_edict_cache.sort_custom(func(a: CardData, b: CardData) -> bool: return a.id < b.id)
	return _edict_cache


static func load_edict(card_id: String) -> CardData:
	return RunState.kept(RunState.EDICT_DIR + card_id + ".tres")


## 서장 첫 전리품 (C-139): 칙령 3장, 그중 1장은 피 태그
func _opening_edicts() -> PackedStringArray:
	var run: RunState = _r()
	var drawn: PackedStringArray = _draw_edicts(run.plan.edict_offer_size)
	var has_blood: bool = false
	for id: String in drawn:
		var card: CardData = load_edict(id)
		if card != null and Array(card.tags).has("blood"):
			has_blood = true
	if not has_blood and not drawn.is_empty():
		var bloods: Array[CardData] = _edict_pool().filter(func(c: CardData) -> bool: return Array(c.tags).has("blood") and not drawn.has(c.id))
		if not bloods.is_empty():
			drawn[drawn.size() - 1] = bloods[run.rng.randi_range(0, bloods.size() - 1)].id
	var out: PackedStringArray = []
	for id: String in drawn:
		out.append("edict:" + id)
	return out


## 다음 퀘스트 전리품 고르기를 시작: 3장을 뽑아 둠 ({} = 없음). 이미 고르는 중이면 그대로
func start_quest_spoil() -> Dictionary:
	var run: RunState = _r()
	if not quest_spoil_now.is_empty():
		if edict_offer.is_empty():
			edict_offer = _draw_spoils()
		picks_left = maxi(picks_left, 1)
		return quest_spoil_now
	if run.quests.spoils.is_empty():
		return {}
	quest_spoil_now = run.quests.spoils.pop_front()
	edict_offer = _draw_spoils()
	picks_left = 1
	return quest_spoil_now


## 화면이 보여 줄 퀘스트 보상이 남았나 (전리품 · 「찾아온 사람들」)
func quest_rewards_pending() -> bool:
	var run: RunState = _r()
	return run.quests != null and (not run.quests.spoils.is_empty() or not run.quests.recruits.is_empty() or not quest_spoil_now.is_empty())


func to_dict() -> Dictionary:
	return {
		"picks_left": picks_left, "edict_set": edict_set.to_dict(), "edict_offer": Array(edict_offer), "night_wins": night_wins, "bounty_tonight": bounty_tonight,
		"spoils_gold_night": spoils_gold_night, "gatekeeper_tonight": gatekeeper_tonight, "opening_spoils": opening_spoils, "quest_spoil_now": quest_spoil_now.duplicate(),
	}


func load_dict(d: Dictionary) -> void:
	picks_left = int(d.get("picks_left", 0))
	if d.has("edict_set"):
		edict_set.load_dict(d.edict_set)
		edict_set.keep_only(func(id: String) -> bool: return EdictSet.is_decree(id) or load_edict(id) != null)  # 데이터에서 없어진 칙령은 버림
	edict_offer = PackedStringArray(Array(d.get("edict_offer", [])).map(func(x: Variant) -> String: return String(x)))
	if Array(edict_offer).any(func(e: String) -> bool: return e.begins_with("edict:") and load_edict(e.trim_prefix("edict:")) == null):  # 없어진 칙령이 섞인 3장은 다시 뽑음
		edict_offer.clear()
	if Array(edict_offer).any(func(e: String) -> bool: return e.begins_with("blueprint:") and TerritoryLogic.building_data(e.trim_prefix("blueprint:")) == null):  # 지운 건물의 설계도 카드도 다시 뽑음
		edict_offer.clear()
	night_wins = int(d.get("night_wins", 0))
	bounty_tonight = bool(d.get("bounty_tonight", false))
	spoils_gold_night = bool(d.get("spoils_gold_night", false))
	gatekeeper_tonight = String(d.get("gatekeeper_tonight", ""))
	quest_spoil_now = (d.get("quest_spoil_now", {}) as Dictionary).duplicate()
	opening_spoils = bool(d.get("opening_spoils", false))
