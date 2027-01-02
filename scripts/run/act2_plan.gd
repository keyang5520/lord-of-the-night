class_name Act2Plan
extends RefCounted
## 2막의 진행 (본편 · 시험판 같음, docs/changes/act2-start.md): 아침 장면 · 땅 고르기 · 등 훔치기 · 결판 (경비전 → 주인전) · 점령과 동맹 · 할 일 줄.
## 상태는 모두 런 깃발 (Flags.ACT2_*)에 있어 저장이 저절로 됨. 날짜가 아니라 한 일로 셈.
## 땅과 글은 data/text/act2_plan.json. 땅 하나의 차례: 고름 → 등 (훔침 · 못 훔침) → 결판 (open → guard → won, 세 번 놓치면 folded) → 점령 · 동맹

const TEXT: String = "act2_plan"
static var LANDS: Dictionary = GameText.dict(TEXT, "LANDS")
static var CARD: Dictionary = GameText.dict(TEXT, "CARD")
static var LINES: Dictionary = GameText.dict(TEXT, "LINES")
static var GOALS: Dictionary = GameText.dict(TEXT, "GOALS")
static var TODO: Dictionary = GameText.dict(TEXT, "TODO")
static var SAID: Dictionary = GameText.dict(TEXT, "SAID")
static var REVEAL: Dictionary = GameText.dict(TEXT, "REVEAL")
static var MARCH: Dictionary = GameText.dict(TEXT, "MARCH")
static var FORT: Dictionary = GameText.dict(TEXT, "FORT")
static var STARS: Dictionary = GameText.dict(TEXT, "STARS")
static var RECAP: Dictionary = GameText.dict(TEXT, "RECAP")
static var SCENES:Dictionary = GameText.dict(TEXT, "SCENES")

## 밤 지도가 마지막에 띄울 장면 (NightMapScene._play_pending_story)
const ENDING: String = "act2:cassian"
## 땅의 차례. 앞의 둘은 공개 전 (어느 쪽부터든), 북쪽은 20일부터
const ORDER: Array[String] = ["west", "south", "north"]
const LATE: String = "north"
## 길 (Flags.ACT2_ROAD): 줄기만 · 옆 가지까지 / 등 (Flags.ACT2_LAMP): 훔침 · 못 훔침 · 안 훔치고 정문으로 감
const ROAD: String = "road"
const DARK: String = "dark"
const STOLEN: String = "stolen"
const MISSED: String = "missed"
const ASKED: String = "asked"
## 결판 (Flags.ACT2_DUEL): 갈 수 있음 · 경비를 넘음 · 이김 · 접어 둠 / 끝 (Flags.ACT2_OUT): 점령 · 동맹
const OPEN: String = "open"
const GUARD: String = "guard"
const WON: String = "won"
const FOLDED: String = "folded"
const OCCUPY: String = "occupy"
const ALLY: String = "ally"
## 2막이 시작할 때 의심의 위 끝 (남작의 눈이 사라져서) · 결판을 놓칠 수 있는 밤 · 한 밤에 세우는 지킴이 · 지킴이를 세워도 남는 파티 칸
const START_SUSPICION: int = 60
const DUEL_TRIES: int = 3
const KEEPERS: int = 2
const KEEP_PARTY: int = 2
## 다음 땅을 안 고르고 쉴 수 있는 밤
const IDLE_MOST: int = 2
## 요새에서 져서 줄어드는 요새의 빛의 아래 끝 (0은 행렬을 직접 막거나 요새를 준비해야)
const EASE_TO: int = 1


# ── 땅 ────────────────────────────────────────────────

static func land(realm: String) -> Dictionary:
	return LANDS.get(realm, {})


static func road_of(flags: Dictionary, realm: String) -> String:
	return String(flags.get(Flags.ACT2_ROAD + realm, ""))


static func lamp_of(flags: Dictionary, realm: String) -> String:
	return String(flags.get(Flags.ACT2_LAMP + realm, ""))


static func duel_of(flags: Dictionary, realm: String) -> String:
	return String(flags.get(Flags.ACT2_DUEL + realm, ""))


static func outcome_of(flags: Dictionary, realm: String) -> String:
	return String(flags.get(Flags.ACT2_OUT + realm, ""))


static func finished(flags: Dictionary, realm: String) -> bool:
	return duel_of(flags, realm) in [WON, FOLDED]


## 지금 얻는 중인 땅 ("" = 아직 안 골랐거나 다 끝남)
static func current(flags: Dictionary) -> String:
	for realm: String in ORDER:
		if road_of(flags, realm) != "" and not finished(flags, realm):
			return realm
	return ""


## 다음에 고를 땅 (안 고르면 저절로 정해지는 것. "" = 지금 얻는 중이거나 다 끝남)
static func next_land(flags: Dictionary) -> String:
	if current(flags) != "":
		return ""
	for realm: String in ORDER:
		if road_of(flags, realm) == "" and (realm != LATE or flags.has(Flags.ACT2_NORTH)):
			return realm
	return ""


## 아직 훔치러 갈 등이 있는 땅 ("" = 없음)
static func target(flags: Dictionary) -> String:
	var realm: String = current(flags)
	return realm if realm != "" and lamp_of(flags, realm) == "" else ""


## 결판의 지금 판: 경비전 "guard" · 주인전 "lord" ("" = 결판이 아님)
static func duel_stage(flags: Dictionary, realm: String) -> String:
	return String({OPEN: "guard", GUARD: "lord"}.get(duel_of(flags, realm), ""))


static func can_pick(run: RunState, realm: String) -> bool:
	var next: String = next_land(run.field_flags) if run.in_act2() else ""
	return next != "" and (realm == next or (next != LATE and realm != LATE and road_of(run.field_flags, realm) == ""))


## 등을 안 훔치고 정문으로 갈 수 있나: 땅 하나를 끝낸 뒤의 둘째 땅만 (첫 땅은 훔치는 법을 배움)
static func can_front(run: RunState, realm: String) -> bool:
	return realm != LATE and can_pick(run, realm) and ORDER.any(func(r: String) -> bool: return finished(run.field_flags, r))


## 정문으로 감: 낮에 요구를 들어주고 그 밤 바로 결판 (경비 없음, 훔친 덕도 없음)
static func _front(run: RunState, realm: String) -> String:
	pick(run, realm)
	run.territory.pay(demand_cost(run, realm))
	run.field_flags[Flags.ACT2_DEMAND + realm] = true
	run.field_flags[Flags.ACT2_LAMP + realm] = ASKED
	_open_duel(run, realm)
	_aim(run)
	return String(SAID.front) % String(land(realm).short)


static func _open_duel(run: RunState, realm: String) -> void:
	run.field_flags[Flags.ACT2_DUEL + realm] = OPEN
	run.field_flags[Flags.SHOWN + String(land(realm).guard.site)] = true
	run.field_flags[Flags.SHOWN + String(land(realm).duel.site)] = true
	_open_base(run, String(land(realm).lamp_site))


## 카드의 [오늘 밤 간다]: 그쪽 큰길이 14칸까지 열리고, 오늘 밤은 7칸 마을의 포탈에서 나감. 한 일의 글 ("" = 못 고름)
static func pick(run: RunState, realm: String) -> String:
	if not can_pick(run, realm):
		return ""
	run.field_flags[Flags.ACT2_ROAD + realm] = ROAD
	run.field_flags[Flags.SHOWN + String(land(realm).lamp_site)] = true  # 안개 너머라도 갈 곳이 보이게
	_open_base(run, String(land(realm).start_site))
	_aim(run)
	return String(SAID.picked) % [String(land(realm).short), String(land(realm).start_name)] + String(land(realm).get("near_said", ""))


## 이야기가 여는 거점이라 성의 포탈이 부서져 있었으면 같이 다 고친 것으로 (sync_portal): 2막의 먼 길은 걸어서는 하룻밤에 못 감
static func _open_base(run: RunState, at: String) -> void:
	run.field_flags[Flags.BASE_OPEN + at] = true
	run.sync_portal()


## 오늘 밤 나갈 곳: 등은 7칸 마을, 결판은 14칸 거점, 할 일이 없으면 성 (포탈 지도에서 바꿀 수 있음)
static func _aim(run: RunState) -> void:
	var realm: String = current(run.field_flags)
	var at: String = forced_site(run)
	if at == "" and date(run) >= 24 and not run.field_flags.has(Flags.ACT2_DONE):
		at = String(FORT.start_site)
	elif at == "" and realm != "":
		at = String(land(realm).start_site if lamp_of(run.field_flags, realm) == "" else land(realm).lamp_site)
	run.deploy_site = at if at != "" and run.field_flags.has(Flags.BASE_OPEN + at) else "castle"


## 카드의 상태
static func card_state(run: RunState, realm: String) -> String:
	var flags: Dictionary = run.field_flags
	if flags.has(Flags.ACT2_TAKEN + realm):
		return "taken"
	if outcome_of(flags, realm) != "":
		return outcome_of(flags, realm)
	if duel_of(flags, realm) == FOLDED:
		return FOLDED
	if duel_stage(flags, realm) != "":
		return "duel"
	if lamp_of(flags, realm) != "":
		return lamp_of(flags, realm)
	if road_of(flags, realm) != "":
		return "tonight"
	return "hostile" if can_pick(run, realm) else "later"


## 결판에 남은 밤
static func chances(flags: Dictionary, realm: String) -> int:
	return DUEL_TRIES - int(flags.get(Flags.ACT2_LOST + realm, 0))


## 카드의 상태 글: 다른 땅에 가는 밤이면 결판 · 등은 못 감
static func state_text(run: RunState, realm: String) -> String:
	var state: String = card_state(run, realm)
	if forced_site(run) != "" and String(run.field_flags[Flags.ACT2_GO]) != realm and current(run.field_flags) == realm:
		return String(CARD.not_tonight)
	if state == OCCUPY:
		return String(CARD.occupy_lamp)
	if state == "duel":
		return "%s · %s" % [String(CARD.duel), String(CARD.chances) % chances(run.field_flags, realm)]
	return String(land(realm).get("card_tonight", CARD[state]) if state == "tonight" else CARD[state])


## 카드의 단추들: [{id, text, tip, enabled}]
static func card_actions(run: RunState, realm: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_march_actions(run, realm, out)
	_prep_action(run, realm, out)
	match card_state(run, realm):
		"hostile":
			out.append({"id": "pick", "text": String(CARD.pick), "tip": String(land(realm).get("pick_tip", "")), "enabled": true})
			if can_front(run, realm):
				var price: Dictionary = demand_cost(run, realm)
				out.append({"id": "front", "text": "%s\n%s" % [String(CARD.front), TerritoryLogic.cost_text(price)], "tip": String(CARD.front_tip), "enabled": run.territory.can_pay(price)})
		"duel":
			if not run.field_flags.has(Flags.ACT2_DEMAND + realm):
				var cost: Dictionary = demand_cost(run, realm)
				out.append({"id": "demand", "text": "%s\n%s" % [String(land(realm).demand.button), TerritoryLogic.cost_text(cost)], "tip": String(land(realm).demand.text) + "\n들어주면 결판에서 이긴 뒤 동맹을 고를 수 있어요", "enabled": run.territory.can_pay(cost)})
			out.append({"id": "fold", "text": String(CARD.fold), "tip": "이 땅은 구름으로 남고 재료도 지원도 없어요. 다시 열 수 없어요", "enabled": true})
		OCCUPY:
			_keeper_actions(run, realm, out)
			if not needs_guard(run, realm) and int(run.field_flags.get(Flags.ACT2_ASK_DAY + realm, 0)) != run.territory.day:  # 행렬이 안 오는 날의 할 거리
				var price: Dictionary = CARD.polish_cost[realm]
				out.append({"id": "polish", "text": "%s\n%s" % [String(CARD.polish), TerritoryLogic.cost_text(price)], "tip": String(CARD.polish_tip), "enabled": run.territory.can_pay(price)})
		ALLY:
			if needs_guard(run, realm):  # 행렬이 오늘이나 내일 닿음: 지킴이를 세울 수 있음
				_keeper_actions(run, realm, out)
			elif not keepers_at(run.field_flags, realm).is_empty():  # 행렬이 지나간 뒤: 불러들이기만
				_call_actions(run, realm, out)
			var n: int = int(run.field_flags.get(Flags.ACT2_ASK + realm, 0))
			if n < (land(realm).asks as Array).size() and int(run.field_flags.get(Flags.ACT2_ASK_DAY + realm, 0)) != run.territory.day:
				var ask: Dictionary = land(realm).asks[n]
				var last: bool = n + 1 >= (land(realm).asks as Array).size()
				out.append({"id": "ask", "text": "%s\n%s" % [String(ask.button), TerritoryLogic.cost_text(ask.cost)], "tip": String(ask.text) + ("\n들어주면 이제 밤마다 싸움 한 번에 도우러 와요" if last else "\n들어주면 오늘 밤 싸움 한 번에 도우러 와요. 부탁을 다 들어주면 밤마다 와요"), "enabled": run.territory.can_pay(ask.cost)})
	return out


static func _call_actions(run: RunState, realm: String, out: Array[Dictionary]) -> void:
	for who: String in keepers_at(run.field_flags, realm):
		out.append({"id": "call:" + who, "text": "%s 불러들이기" % String(run.hunter(who).get("name", "지킴이")), "tip": "지킴이를 빼면 오늘 밤부터 함께 나갈 수 있어요", "enabled": true})


static func _keeper_actions(run: RunState, realm: String, out: Array[Dictionary]) -> void:
	_call_actions(run, realm, out)
	if keepers(run).size() >= KEEPERS:
		return
	for h: Dictionary in run.hunter_list:
		if run.can_go_out(String(h.id)):
			out.append({"id": "keep:" + String(h.id), "text": "지킴이 · %s +%d" % [String(h.name), int(h.star)], "tip": "막는 힘을 ★만큼 (+%d) 보태요. 불러들일 때까지 밤에 함께 못 나가요. 점령한 땅은 지킴이가 서면 막는 힘이 하나 더 붙고 재료가 세 배예요" % int(h.star), "enabled": true})


## 은빛 행렬이 걸린 단추: 직접 막기 · 병사 · 연회 · 되찾기
static func _march_actions(run: RunState, realm: String, out: Array[Dictionary]) -> void:
	var flags: Dictionary = run.field_flags
	var today: int = date(run)
	if today < 19 or not realm in ORDER or outcome_of(flags, realm) == "":
		return
	var going: String = String(flags.get(Flags.ACT2_GO, ""))
	var lose: String = ""  # 그 밤 북쪽에서 포기하는 것
	if current(flags) != "":
		lose = "\n" + String(MARCH.lose_lamp if lamp_of(flags, current(flags)) == "" else MARCH.lose_duel)
	var host: String = "\n" + String(MARCH.hosting) if flags.has(Flags.ACT2_FEAST) else ""  # 연회를 연 밤에는 성을 못 비움
	if flags.has(Flags.ACT2_TAKEN + realm):
		out.append({"id": "go:", "text": String(MARCH.stay), "tip": "", "enabled": true} if going == realm else {"id": "go:" + realm, "text": String(MARCH.take_back) + host, "tip": String(MARCH.back_tip) + lose, "enabled": going == "" and host == ""})
		return
	if not needs_guard(run, realm):
		return
	var tonight: bool = touched(flags, today).has(realm)  # 아니면 내일: 지킴이와 병사만 미리
	if tonight and String(flags.get(Flags.ACT2_FEAST, "")) != realm:
		out.append({"id": "go:", "text": String(MARCH.stay), "tip": "", "enabled": true} if going == realm else {"id": "go:" + realm, "text": String(MARCH.go) + host, "tip": String(MARCH.go_tip) + (String(MARCH.away_tip) % int(MARCH.away_need) if touched(flags, today).size() > 1 else "") + lose, "enabled": going == "" and host == ""})
	if not has_soldiers(run):
		out.append({"id": "soldiers", "text": "%s\n%s" % [String(MARCH.soldiers), building_need(run, "military")], "tip": "군사시설을 지으면 병사 한 무리를 날마다 한 땅에 보낼 수 있어요 (막는 힘 +%d)" % int(MARCH.soldiers_power), "enabled": false})
	elif String(flags.get(Flags.ACT2_POST, "")) != realm:
		out.append({"id": "post:" + realm, "text": String(MARCH.post), "tip": "병사 한 무리는 한 땅에만 서요 (막는 힘 +%d)" % int(MARCH.soldiers_power), "enabled": true})
	if tonight and today >= int(MARCH.feast_from) and not flags.has(Flags.ACT2_FEASTED):
		var wait: String = building_need(run, "lord_hall")
		if wait == "" and going != "":
			wait = String(MARCH.away)
		out.append({"id": "feast", "text": "%s\n%s" % [String(MARCH.feast), wait if wait != "" else TerritoryLogic.cost_text(MARCH.feast_cost)], "tip": "한 번뿐. 오늘 밤 이 땅은 이웃이 대신 지켜요. 연회를 연 밤에는 다른 땅을 직접 막거나 되찾으러 못 가요", "enabled": wait == "" and run.territory.can_pay(MARCH.feast_cost)})


# ── 2막의 건물 ────────────────────────────────────────

## 지을 수 있게 된 건물을 엶 (RunState.sync_unlocks, 몇 번 불러도 한 번만): 군사시설은 2막의 첫날, 나머지는 짝이 되는 땅을 얻으면. 새로 연 건물 목록
static func open_buildings(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not run.in_act2() or run.territory == null:
		return out
	for id: String in MARCH.buildings:
		var row: Dictionary = MARCH.buildings[id]
		if (String(row.land) == "" or outcome_of(run.field_flags, String(row.land)) != "") and run.territory.unlocks.open_by_land(run.territory, id, String(row.sebas)):
			out.append(id)
	return out


## 그 건물이 없는 까닭 한 줄 ("" = 지어서 쓰는 중)
static func building_need(run: RunState, id: String) -> String:
	var t: TerritoryLogic = run.territory
	if t.count_built(id) > 0:
		return ""
	var title: String = TerritoryLogic.building_data(id).display_name
	if t.buildings.any(func(b: Dictionary) -> bool: return String(b.id) == id):
		return "%s 짓는 중" % title
	var from: String = String(MARCH.buildings[id].land)
	if from != "" and outcome_of(run.field_flags, from) == "":
		return "%s 땅을 얻으면 지을 수 있음" % String(land(from).short)
	return "%s 필요" % title


## 병사 한 무리가 있나: 군사시설, 또는 건물이 생기기 전의 저장에서 이미 산 병사
static func has_soldiers(run: RunState) -> bool:
	return run.field_flags.has(Flags.ACT2_SOLDIERS) or run.territory.count_built("military") > 0


## 카드의 단추를 누름. 한 일의 글 ("" = 못 함)
static func card_act(run: RunState, realm: String, id: String) -> String:
	if not card_actions(run, realm).any(func(a: Dictionary) -> bool: return String(a.id) == id and bool(a.enabled)):
		return ""
	match id.get_slice(":", 0):
		"pick":
			return pick(run, realm)
		"front":
			return _front(run, realm)
		"demand":
			run.territory.pay(demand_cost(run, realm))
			run.field_flags[Flags.ACT2_DEMAND + realm] = true
			return String(land(realm).demand.done)
		"fold":
			run.field_flags[Flags.ACT2_DUEL + realm] = FOLDED
			_aim(run)
			return folded_text(run.field_flags, realm)
		"keep", "call":
			var who: String = id.get_slice(":", 1)
			var list: Array[String] = keepers_at(run.field_flags, realm)
			if id.begins_with("call:"):
				list.erase(who)
			else:
				list.append(who)
				run.party_pick.erase(who)
			if list.is_empty():
				run.field_flags.erase(Flags.ACT2_KEEP + realm)
			else:
				run.field_flags[Flags.ACT2_KEEP + realm] = "|".join(PackedStringArray(list))
			run.sync_party()
			return String(SAID.keeper_off) if id.begins_with("call:") else String(SAID.keeper_on) % String(run.hunter(who).name)
		"go":
			if id == "go:":
				run.field_flags.erase(Flags.ACT2_GO)
			else:
				run.field_flags[Flags.ACT2_GO] = realm
			_aim(run)
			return String(MARCH.said_stay if id == "go:" else MARCH.said_go)
		"post":
			run.field_flags[Flags.ACT2_POST] = realm
			return String(MARCH.said_post) % String(land(realm).short)
		"feast":
			run.territory.pay(MARCH.feast_cost)
			run.field_flags[Flags.ACT2_FEASTED] = true
			run.field_flags[Flags.ACT2_FEAST] = realm
			return String(MARCH.said_feast)
		"prep":
			run.territory.pay(FORT.prep[realm].cost)
			run.field_flags[Flags.ACT2_PREP + realm] = true
			run.field_flags[Flags.ACT2_PREPPED] = true
			return String(FORT.prep[realm].done)
		"polish":
			run.territory.pay(CARD.polish_cost[realm])
			run.field_flags[Flags.ACT2_ASK_DAY + realm] = run.territory.day
			return String(CARD.polish_done)
		"ask":
			var n: int = int(run.field_flags.get(Flags.ACT2_ASK + realm, 0))
			run.territory.pay(land(realm).asks[n].cost)
			run.field_flags[Flags.ACT2_ASK + realm] = n + 1
			run.field_flags[Flags.ACT2_ASK_DAY + realm] = run.territory.day
			run.field_flags[Flags.ACT2_HELP] = realm
			return String(land(realm).asks[n].done)
	return ""


## 주인의 요구에 드는 것. 자애면 절반 (그 땅 사람들이 반을 해 둠)
static func demand_cost(run: RunState, realm: String) -> Dictionary:
	var out: Dictionary = (land(realm).demand.cost as Dictionary).duplicate()
	if RulePath.of(run.territory) == "love":
		for key: String in out:
			out[key] = ceili(int(out[key]) / 2.0)
	return out


## 그 땅의 첫 지킴이 ("" = 없음) · 모두
static func keeper_of(flags: Dictionary, realm: String) -> String:
	return String(flags.get(Flags.ACT2_KEEP + realm, "")).get_slice("|", 0)


static func keepers_at(flags: Dictionary, realm: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(String(flags.get(Flags.ACT2_KEEP + realm, "")).split("|", false))
	return out


## 지금 땅을 지키는 동료 id
static func keepers(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for realm: String in ORDER:
		for who: String in keepers_at(run.field_flags, realm):
			if not run.hunter(who).is_empty():
				out.append(who)
	return out


# ── 19일부터: 날짜 · 은빛 행렬 ─────────────────────────

## 기획의 날짜 (19 ~ 24, 그 전이면 0). 북쪽 결판에서 밀린 날은 뺌
static func date(run: RunState, day: int = -1) -> int:
	if not run.field_flags.has(Flags.ACT2_DAY19) or run.territory == null:
		return 0
	return mini(19 + (day if day >= 0 else run.territory.day) - int(run.field_flags[Flags.ACT2_DAY19]) - int(run.field_flags.get(Flags.ACT2_SLIP, 0)), 24)


## 그날 밤 행렬이 닿는 땅: 20일 첫 땅 · 22일 첫 땅과 남쪽 (얻었고 아직 안 빼앗긴 땅만)
static func touched(flags: Dictionary, on: int) -> Array[String]:
	var out: Array[String] = []
	for realm: String in (MARCH.dates as Dictionary).get(str(on), []):
		if outcome_of(flags, realm) != "" and not flags.has(Flags.ACT2_TAKEN + realm):
			out.append(realm)
	return out


## 지금 가지고 있는 땅 수 (빼앗긴 땅은 빼고): 칙령 「소문의 주인」
static func held_lands(flags: Dictionary) -> int:
	return ORDER.filter(func(realm: String) -> bool: return outcome_of(flags, realm) in [OCCUPY, ALLY] and not flags.has(Flags.ACT2_TAKEN + realm)).size()


## 행렬이 오늘이나 내일 그 땅에 닿나
static func needs_guard(run: RunState, realm: String) -> bool:
	var today: int = date(run)
	return today >= 19 and (touched(run.field_flags, today).has(realm) or touched(run.field_flags, today + 1).has(realm))


## 막는 힘: 지킴이의 ★ 합 · 병사는 ★ 둘 몫 · 동맹이면 이웃이 셋을 보탬 · 점령지는 지킴이가 서면 하나 더 (붉은 갓 아래서 지킴)
static func power(run: RunState, realm: String) -> int:
	var flags: Dictionary = run.field_flags
	var out: int = int(MARCH.ally_power) if outcome_of(flags, realm) == ALLY else 0
	for who: String in keepers_at(flags, realm):
		out += int(run.hunter(who).get("star", 0))
	if outcome_of(flags, realm) == OCCUPY and keeper_of(flags, realm) != "":
		out += int(MARCH.occupy_power)
	out += roundi(run.spoils.edict_value("practiced_cough")) if flags.has(Flags.ACT2_REVEAL) else 0  # 칙령 「연습한 기침」
	if has_soldiers(run) and String(flags.get(Flags.ACT2_POST, "")) == realm:
		out += int(MARCH.soldiers_power)
	return out


## 필요한 힘: 그날의 값 + 요새의 빛이 1보다 밝은 만큼 (0이면 하나 덜) · 공포면 22일 첫 땅은 하나 더
## 부인했으면 첫 행렬은 덜 (기사 몇이 증인으로 남음) · 내가 다른 땅에 직접 간 밤은 더 (빈 쪽으로 몰림)
static func need(run: RunState, realm: String, on: int) -> int:
	var out: int = int((MARCH.need as Dictionary).get(str(on), 5)) + fort_light(run.field_flags) - 1 + (1 if on == 22 and realm == ORDER[0] and RulePath.of(run.territory) == "fear" else 0)
	if on == 20 and String(run.field_flags.get(Flags.ACT2_REVEAL, "")) == "denied":
		out -= int(MARCH.denied_ease)
	if on in [date(run), date(run, run.current_day())] and not String(run.field_flags.get(Flags.ACT2_GO, "")) in ["", realm]:
		out += int(MARCH.away_need)
	return out


## 오늘 밤 그 땅이 어떻게 되나: go 내가 감 · feast 연회 · held 막음 · short 모자람
static func guard_state(run: RunState, realm: String, on: int) -> String:
	var flags: Dictionary = run.field_flags
	if String(flags.get(Flags.ACT2_GO, "")) == realm:
		return "go"
	if String(flags.get(Flags.ACT2_FEAST, "")) == realm:
		return "feast"
	return "held" if power(run, realm) >= need(run, realm, on) else "short"


## 카드의 행렬 한 줄 ("" = 없음)
static func march_line(run: RunState, realm: String) -> String:
	var today: int = date(run)
	if today < 19 or outcome_of(run.field_flags, realm) == "" or run.field_flags.has(Flags.ACT2_TAKEN + realm):
		return ""
	for on: int in [today, today + 1]:
		if touched(run.field_flags, on).has(realm):
			var state: String = guard_state(run, realm, on)
			return "%s · %s" % [String(MARCH.tonight if on == today else (MARCH.after_duel if current(run.field_flags) == LATE else MARCH.tomorrow)), String(MARCH.states[state]) + (" (%d / %d)" % [power(run, realm), need(run, realm, on)] if state in ["held", "short"] else "")]
	for ahead in range(today + 1, 23):
		if ((MARCH.dates as Dictionary).get(str(ahead), []) as Array).has(realm):
			return String(MARCH.ahead) % (ahead - today)
	return ""


## 새벽: 행렬이 닿은 땅의 결과
static func _settle_march(run: RunState, on: int, notes: Array[String]) -> void:
	var flags: Dictionary = run.field_flags
	var going: String = String(flags.get(Flags.ACT2_GO, ""))
	var won: bool = going != "" and flags.has(Flags.ACT2_RAID + going)
	var back: bool = won and flags.has(Flags.ACT2_TAKEN + going)  # 되찾은 밤: 같은 밤의 행렬까지 막은 것으로 또 세지 않음
	if back:
		flags.erase(Flags.ACT2_TAKEN + going)
		notes.append(String(MARCH.regained) % String(land(going).short))
	var states: Dictionary = {}  # 먼저 다 셈: 한 땅을 빼앗겨 빛이 밝아져도 같은 밤의 다른 땅은 그대로
	for realm: String in touched(flags, on):
		if back and realm == going:
			continue
		states[realm] = guard_state(run, realm, on)
		if states[realm] == "go":
			states[realm] = "won" if won else ("held" if power(run, realm) >= need(run, realm, on) else "short")
	for realm: String in states:
		var state: String = states[realm]
		if state == "won":
			flags[Flags.ACT2_BEATEN] = int(flags.get(Flags.ACT2_BEATEN, 0)) + 1
		if state == "short":
			flags[Flags.ACT2_TAKEN + realm] = true
			flags.erase(Flags.ACT2_KEEP + realm)
		notes.append(String(MARCH.results[state]) % String(land(realm).short))
	for realm: String in ORDER:
		flags.erase(Flags.ACT2_RAID + realm)
	flags.erase(Flags.ACT2_GO)
	flags.erase(Flags.ACT2_FEAST)


## 요새의 빛 (0 ~ 3, 공개한 뒤의 긴장): 1에서 시작. 빼앗긴 땅 · 못 지킨 북쪽 등 · 공개 뒤 결판에서 진 밤마다 +1, 행렬을 직접 돌려보낸 수 · 요새에서 질 때마다 (1까지만) −1, 24일부터 요새에 안 간 밤마다 +1, 요새 준비를 한 번이라도 했으면 −1. 되찾으면 저절로 내려감
static func fort_light(flags: Dictionary) -> int:
	return clampi(_raw_light(flags), 0, 3)


## 자르기 전의 셈. 새벽마다 0 ~ 3을 넘친 만큼을 ACT2_SPILL에 덜어 내서, 3에서도 −1이 늘 바로 보임
static func _raw_light(flags: Dictionary) -> int:
	var out: int = 1 + int(flags.get(Flags.ACT2_SCARS, 0)) + int(flags.get(Flags.ACT2_WAITED, 0)) - int(flags.get(Flags.ACT2_BEATEN, 0)) + (1 if lamp_of(flags, LATE) == MISSED else 0)
	for realm: String in ORDER:
		out += 1 if flags.has(Flags.ACT2_TAKEN + realm) else 0
	out -= int(flags.get(Flags.ACT2_EASED, 0)) + int(_eased_by_prep(flags))
	return out - int(flags.get(Flags.ACT2_SPILL, 0))


## 할 일 상자의 한 줄: 공개 전에는 의심 (거울), 공개 뒤에는 요새의 빛 ("" = 안 보임)
static func light_line(run: RunState) -> String:
	if mirror_line(run) != "":
		return mirror_line(run)
	if date(run) < 20 or run.field_flags.has(Flags.ACT2_DONE):
		return ""
	var n: int = fort_light(run.field_flags)
	return String(TODO.light) % [n, String(TODO.light_said[n])]


## 점령한 땅의 등 가운데 오늘 밤 아직 안 쓴 것 (전투마다 하나씩 끔, 단추의 수). 낮에 등을 닦아 둔 땅은 두 번이라 이름이 두 번 들어감
static func stills(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var flags: Dictionary = run.field_flags
	var today: int = run.current_day()
	for realm: String in ORDER:
		if outcome_of(flags, realm) != OCCUPY or flags.has(Flags.ACT2_TAKEN + realm):
			continue
		if int(flags.get(Flags.ACT2_STILL + realm, 0)) != today:
			out.append(realm)
		if int(flags.get(Flags.ACT2_ASK_DAY + realm, 0)) == today and int(flags.get(Flags.ACT2_STILL_MORE + realm, 0)) != today:
			out.append(realm)
	return out


static func use_still(run: RunState) -> void:
	var left: Array[String] = stills(run)
	if not left.is_empty():
		var first: bool = int(run.field_flags.get(Flags.ACT2_STILL + left[0], 0)) != run.current_day()
		run.field_flags[(Flags.ACT2_STILL if first else Flags.ACT2_STILL_MORE) + left[0]] = run.current_day()


## 도움 없이 요새에 가는 땅인가까지: 땅마다 occupy · ally · none (거울의 방)
static func mirror_lands(flags: Dictionary) -> String:
	var out: PackedStringArray = []
	for realm: String in ORDER:
		out.append(outcome_of(flags, realm) if outcome_of(flags, realm) != "" and not flags.has(Flags.ACT2_TAKEN + realm) else "none")
	return ",".join(out)


# ── 요새 준비 ─────────────────────────────────────────

## 23일부터 요새를 넘기 전까지, 얻은 땅마다 하나 (그 땅의 재료를 냄). 산 것은 요새를 넘을 때까지 이어짐
static func prep_open(run: RunState, realm: String) -> bool:
	return date(run) >= int(FORT.prep.from) and not run.field_flags.has(Flags.ACT2_DONE) and _fits(run, "here:" + realm)


static func prepped(flags: Dictionary, realm: String) -> bool:
	return flags.has(Flags.ACT2_PREP + realm)


## 첫 준비로 빛을 줄였나 (그 준비가 부서져도 남음)
static func _eased_by_prep(flags: Dictionary) -> bool:
	return flags.has(Flags.ACT2_PREPPED) or ORDER.any(func(realm: String) -> bool: return prepped(flags, realm))


## 요새에서 물러난 밤의 값: 해 둔 준비 가운데 뒤의 것 하나가 부서지고, 얻은 땅의 재료가 하루 끊김. 글 ("" = 안 졌거나 잃을 것이 없음)
static func _fort_toll(run: RunState) -> String:
	var flags: Dictionary = run.field_flags
	if not flags.has(Flags.ACT2_FELL) or not _fits(run, "lands:some"):
		return ""
	var did: Array[String] = ORDER.filter(func(realm: String) -> bool: return prepped(flags, realm))
	if did.is_empty():
		return String(SAID.fort_toll)
	flags.erase(Flags.ACT2_PREP + did[-1])
	return String(SAID.fort_toll_prep) % String(FORT.prep[did[-1]].short)


static func _prep_action(run: RunState, realm: String, out: Array[Dictionary]) -> void:
	if not prep_open(run, realm) or prepped(run.field_flags, realm):
		return
	var row: Dictionary = FORT.prep[realm]
	var tip: String = String(row.tip) % [int(FORT.rest), int(row.rest)] if row.has("rest") else String(row.tip)
	out.append({"id": "prep", "text": "%s\n%s" % [String(row.button), TerritoryLogic.cost_text(row.cost)], "tip": "요새 준비. %s%s. 요새에서 지면 하나씩 부서져요" % [tip, "" if _eased_by_prep(run.field_flags) else ". 첫 준비는 요새의 빛도 하나 줄여요"], "enabled": run.territory.can_pay(row.cost)})


## 요새의 판 사이 회복 (서쪽 준비) · 성문의 적 (북쪽 준비) · 마지막 판에 넘길 표시 (남쪽 준비, GimmickWhiteLamp)
static func fort_rest(flags: Dictionary) -> int:
	return int(FORT.prep.west.rest if prepped(flags, "west") else FORT.rest)


static func fort_gate(flags: Dictionary) -> String:
	var foes: PackedStringArray = String(FORT.battles[0]).split("|")
	if prepped(flags, "north"):
		foes.remove_at(maxi(foes.rfind(String(FORT.prep.north.drop)), 0))
	return "|".join(foes)


## 요새의 판 사이에 나오는 글 (at = 0부터): 이졸데의 말은 공개한 날을 기억함
static func fort_between(flags: Dictionary, at: int) -> String:
	var said: Dictionary = FORT.between_said
	return "%s %s" % [String(FORT.between[at]), String(said.get(String(flags.get(Flags.ACT2_REVEAL, "told")), said.told)[at])]


static func fort_hands(flags: Dictionary) -> Array:
	return ["lamp_low"] if prepped(flags, "south") else []


# ── 동료의 별 ─────────────────────────────────────────

## 오늘 아침 이름을 부를 수 있는 ★3 동료 (19일부터 요새를 넘기 전까지, 아침마다 한 사람)
static func four_due(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if date(run) >= 19 and not run.field_flags.has(Flags.ACT2_DONE):
		out = run.hunter_list.filter(func(h: Dictionary) -> bool: return int(h.star) == 3 and (STARS.four as Dictionary).has(String(h.get("named", ""))))
	return out


static func raise_four(run: RunState, id: String) -> String:
	var h: Dictionary = run.hunter(id)
	if h.is_empty():
		return ""
	h["star"] = 4
	run.refresh_hunter_units()
	run.sync_companions_to_territory()
	return String(STARS.raised) % [String(h.name), String(STARS.four_said[String(h.named)]), String(STARS.four[String(h.named)])]


## 사연이 남은 1막 동료 하나 ({} = 없음): ★3이 되면 ★4로 가는 길이 열림. 준비가 된 것부터
## 밤에 가면 되는 것 → 낮 준비를 지금 할 수 있는 것 → 아직 못 하는 것 (대련장이 없음 등) 차례
static func story_next(run: RunState) -> Dictionary:
	var later: Dictionary = {}
	var soon: Dictionary = {}
	for story: StoryData in run.stories.active():
		if story.to_star != 3:
			continue
		if run.stories.status(story.id) == StoryQuests.READY:
			return run.stories.hunter_of(story)
		if run.stories.status(story.id) == StoryQuests.OPEN:
			if run.stories.prep_block(story.id) == "":
				soon = run.stories.hunter_of(story) if soon.is_empty() else soon
			elif later.is_empty():
				later = run.stories.hunter_of(story)
	return soon if not soon.is_empty() else later


## 23일부터 요새를 넘기 전까지: ★5로 올릴 수 있는 1막 동료 (둘까지). 사연을 마쳐 ★3이면 됨 (★4를 안 거쳤어도). 빈 목록 = 물을 것 없음
static func five_due(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if date(run) < 23 or run.field_flags.has(Flags.ACT2_DONE):
		return out
	if run.hunter_list.filter(func(h: Dictionary) -> bool: return int(h.star) >= 5 and (STARS.five as Dictionary).has(String(h.get("named", "")))).size() >= 2:
		return out
	return vow_ready(run)


## 약속을 돌려줄 수 있는 사람: 사연을 마쳐 ★3 이상인 1막 동료 (이미 ★5면 빼고)
static func vow_ready(run: RunState) -> Array[Dictionary]:
	return run.hunter_list.filter(func(h: Dictionary) -> bool: return int(h.star) in [3, 4] and (STARS.five as Dictionary).has(String(h.get("named", ""))))


static func raise_five(run: RunState, id: String) -> String:
	var h: Dictionary = run.hunter(id)
	if h.is_empty():
		run.field_flags[Flags.ACT2_FIVE] = true
		return ""
	h["star"] = 5
	run.refresh_hunter_units()
	run.sync_companions_to_territory()
	var five: Dictionary = STARS.five[String(h.named)]
	return "%s ★★★★★ 「%s」 — %s" % [String(h.name), String(five.name), String(five.said)]


# ── 떠난 사람 되찾기 ──────────────────────────────────

## 찾아갈 사람이 있나 (21일부터 요새를 넘기 전까지, 할 일 줄을 눌러서)
static func sorry_due(run: RunState) -> bool:
	return date(run) >= 21 and not run.field_flags.has(Flags.ACT2_DONE) and int(run.field_flags.get(Flags.ACT2_LEFT, 0)) > 0 and not run.field_flags.has(Flags.ACT2_SORRY)


static func say_sorry(run: RunState, how: String) -> String:
	if how == "":
		return ""
	run.field_flags[Flags.ACT2_SORRY] = how
	var fx: Dictionary = MARCH.sorry_fx[how]
	var back: int = ceili(int(run.field_flags[Flags.ACT2_LEFT]) * float(fx.share))
	var gone: Variant = JSON.parse_string(String(run.field_flags.get(Flags.ACT2_GONE, "[]")))
	var book: ResidentBook = run.territory.book
	var names: PackedStringArray = []
	for raw: Dictionary in (gone as Array if gone is Array else []).slice(0, back):  # 떠난 차례대로 (앞사람이 이야기의 사람)
		var p: Dictionary = book.come_back(raw)
		book.add_memory_text(p, "act2_back", String(fx.memory), int(fx.mood), 9)
		names.append(String(p.name))
	if names.is_empty():  # 기록이 없는 옛 시험판 저장
		book.add_new(back, "rescued")
		return String(MARCH.sorry_done[how]) + " (%d명이 돌아옴)" % back
	return String(MARCH.sorry_done[how]) + " (돌아온 사람: %s · %s)" % [" · ".join(names), String(fx.said)]


# ── 밤 ────────────────────────────────────────────────

## 밤에 나가기 전 (RunState.make_night_map): 첫 땅을 안 골랐으면 서쪽
static func depart(run: RunState) -> void:
	if run.in_act2() and not ORDER.any(func(realm: String) -> bool: return road_of(run.field_flags, realm) != ""):
		pick(run, ORDER[0])


## 등을 들고 나옴 (밤 지도의 깃발에): 그 땅 바깥이 옆 가지까지 어두워짐
static func stole(flags: Dictionary, realm: String) -> void:
	flags[Flags.ACT2_LAMP + realm] = STOLEN
	flags[Flags.ACT2_ROAD + realm] = DARK


## 그 땅의 동료를 만남: 바로 합류해 새벽까지 함께 · 새 스킬 (이미 아는 스킬이면 쓰는 법만 바뀜)
static func meet(run: RunState, realm: String) -> void:
	var mate: Dictionary = land(realm).mate
	if run.has_named(String(mate.named)):
		return
	var id: String = run.add_hunter(3, String(mate.job), String(mate.name), String(mate.named), [String(mate.trait)])
	run.sync_companions_to_territory()
	if not run.night_done:
		run.rescue_log.rescued_tonight.append(id)
	var skill: String = String(mate.skill)
	if not run.training.lord_known().any(func(s: SkillData) -> bool: return s.id == skill):
		(run.training.cards.get_or_add("lord", []) as Array).append(skill)
		run.training.auto_equip("lord", skill)
	if not run.training.lord_equipped().has(skill):
		run.rescue_log.oath_swap = skill


## 지금 쓸 줄 아는 새 손동작 (EncounterData.hands)
static func hands(flags: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for realm: String in ORDER:
		if flags.has(Flags.ACT2_MET + realm):
			out.append(String(land(realm).mate.hand))
	if flags.has(Flags.ACT2_REVEAL) and not out.has("revealed"):
		out.append("revealed")
	return out


## 밤에 나갈 때 정해진 곳 ("" = 포탈 지도에서 고른 대로)
static func forced_site(run: RunState) -> String:
	var going: String = String(run.field_flags.get(Flags.ACT2_GO, ""))
	return String(land(going).lamp_site) if going != "" else ""


## 새벽 (나갔든 쉬었든): 못 훔친 등 · 놓친 결판 · 얻은 땅의 재료
static func dawn(run: RunState, notes: Array[String]) -> void:
	if not run.in_act2():
		return
	depart(run)
	var flags: Dictionary = run.field_flags
	var on: int = date(run, run.current_day())  # 막 끝난 밤의 날짜
	var light: int = fort_light(flags)
	var idle: bool = next_land(flags) != ""
	var fought: bool = flags.has(Flags.ACT2_FOUGHT)
	var gone: bool = flags.has(Flags.ACT2_GO) and (fought or flags.has(Flags.ACT2_RAID + String(flags[Flags.ACT2_GO])))  # 그 밤은 다른 땅을 막거나 되찾으러 가서 싸움 (간다고 해 놓고 쉰 밤은 쉰 밤)
	_settle_march(run, on, notes)
	var realm: String = current(flags)
	var late: bool = false  # 이 밤에 할 결판을 못 끝냄: 얻은 땅의 재료도 쉼
	if realm != "":
		if duel_of(flags, realm) != "":
			late = not gone
			if gone:
				notes.append(String(SAID.late_gone))
			else:
				_late(run, realm, notes, _fits(run, "lands:some"))
			if realm == LATE and duel_of(flags, realm) != FOLDED:  # 뒤의 날이 하루씩 밀림 (행렬도 쉼)
				flags[Flags.ACT2_SLIP] = int(flags.get(Flags.ACT2_SLIP, 0)) + 1
		else:
			if lamp_of(flags, realm) == "":
				flags[Flags.ACT2_LAMP + realm] = MISSED
				if not flags.has(Flags.ACT2_TRIED) and not gone:
					flags[Flags.ACT2_RESTED + realm] = true
				notes.append(String(land(realm).missed if flags.has(Flags.ACT2_TRIED) else land(realm).get("missed_rest", land(realm).missed)))
			_open_duel(run, realm)
			if bool(land(realm).get("kept_skips_guard", false)) and lamp_of(flags, realm) == STOLEN:  # 등을 지켜 준 값: 경비가 비켜 줌
				flags[Flags.ACT2_DUEL + realm] = GUARD
				flags[Flags.GATE + realm] = true
				flags[Flags.SLAIN + String(land(realm).guard.site)] = true
				notes.append(String(land(realm).kept))
		_open_base(run, String(land(realm).lamp_site))
	_wait_fort(flags, on, fought or gone, notes)
	var toll: String = _fort_toll(run)
	if toll != "":
		notes.append(toll)
	elif not late:
		_harvest(run, notes)
	flags.erase(Flags.ACT2_FELL)
	flags.erase(Flags.ACT2_HELP)
	flags.erase(Flags.ACT2_TRIED)
	flags.erase(Flags.ACT2_FOUGHT)
	flags[Flags.ACT2_SPILL] = int(flags.get(Flags.ACT2_SPILL, 0)) + _raw_light(flags) - fort_light(flags)
	if flags.has(Flags.ACT2_DONE) and not flags.has(Flags.ACT2_LIGHT):  # 백야등이 깨져 빼앗긴 등도 돌아옴
		flags[Flags.ACT2_LIGHT] = light
		if ORDER.any(func(r: String) -> bool: return flags.has(Flags.ACT2_TAKEN + r)):
			for r: String in ORDER:
				flags.erase(Flags.ACT2_TAKEN + r)
			notes.append(String(SAID.lamps_home))
	elif on >= 19 and fort_light(flags) != light:  # 요새에서 진 밤의 −1은 밤의 깃발로 이미 들어와 있어 여기 안 나옴 (fort_lost 글이 말함)
		notes.append(String(TODO.light_moved) % [light, fort_light(flags)])
	if idle:  # 다음 땅을 안 고른 밤: 이틀이면 세바스가 정함 (끝없이 미뤄지지 않게)
		flags[Flags.ACT2_IDLE] = int(flags.get(Flags.ACT2_IDLE, 0)) + 1
		if int(flags[Flags.ACT2_IDLE]) >= IDLE_MOST:
			notes.append(pick(run, next_land(flags)))
	_new_date(run, date(run, run.current_day() + 1))
	_aim(run)
	HomeForest.dawn(run, notes)
	if current(flags) == "" and next_land(flags) == "" and not flags.has(Flags.ACT2_TALE):
		flags[Flags.ACT2_TALE] = run.current_day() + 1


## 24일부터 요새에 안 간 밤: 이졸데가 등을 모아 요새의 빛 +1. 요새에서 진 다음 밤 하루와 땅을 되찾으러 간 밤은 안 오름 (3까지라 막히지는 않음)
static func _wait_fort(flags: Dictionary, on: int, fought: bool, notes: Array[String]) -> void:
	if on < 24 or flags.has(Flags.ACT2_DONE):
		return
	if flags.has(Flags.ACT2_FELL):
		flags[Flags.ACT2_MEND] = true
		return
	if not fought and not flags.has(Flags.ACT2_MEND):
		if fort_light(flags) < 3:
			notes.append(String(SAID.fort_waited))
		flags[Flags.ACT2_WAITED] = int(flags.get(Flags.ACT2_WAITED, 0)) + 1
	flags.erase(Flags.ACT2_MEND)


## 오늘 밤 쉬면 실제로 잃는 것 (새벽까지 넘기기 확인 창): 등 · 결판 기회 · 재료 · 행렬 · 요새의 빛. 빈 목록 = 없음
static func rest_loss(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var flags: Dictionary = run.field_flags
	if not run.in_act2() or flags.has(Flags.ACT2_DONE):
		return out
	var said: Dictionary = SAID.rest_loss
	var today: int = date(run)
	var up: String = String(said.light) if fort_light(flags) < 3 else ""
	var realm: String = current(flags)
	if realm == "":
		if not ORDER.any(func(r: String) -> bool: return road_of(flags, r) != ""):
			out.append(String(said.first) % BattleTypes.josa(String(land(ORDER[0]).lamp), "을", "를"))
	elif duel_of(flags, realm) != "":
		var left: int = chances(flags, realm) - 1
		out.append(String(said.duel) % [String(land(realm).short), left] if left > 0 else String(said.last) % String(land(realm).short))
		if _fits(run, "lands:some"):
			out.append(String(said.goods))
	elif lamp_of(flags, realm) == "":
		var lamp: String = BattleTypes.josa(String(land(realm).lamp), "을", "를")
		out.append(String(said.keep) % [lamp, up] if realm == LATE else String(said.lamp) % lamp)
	for at: String in touched(flags, today):
		if String(flags.get(Flags.ACT2_FEAST, "")) != at and power(run, at) < need(run, at, today):
			out.append(String(said.march) % [String(land(at).short), up])
	if today >= 24 and not flags.has(Flags.ACT2_MEND) and up != "":
		out.append(String(said.fort) % up)
	return out


## 밝아 온 날: 20일 북쪽이 열림 · ★4 · 24일 요새 가는 길
static func _new_date(run: RunState, on: int) -> void:
	if on < 19:
		return
	if on >= 20 and not run.field_flags.has(Flags.ACT2_NORTH):
		run.field_flags[Flags.ACT2_NORTH] = true
		pick(run, LATE)
	if on >= 24:
		_open_base(run, String(FORT.start_site))
		run.field_flags[Flags.SHOWN + String(FORT.site)] = true


## 결판을 못 끝낸 밤. 나가서 졌으면 (쉰 것과 달리) 공개 전에는 의심, 공개 뒤에는 요새의 빛이 오름
static func _late(run: RunState, realm: String, notes: Array[String], costs: bool) -> void:
	var flags: Dictionary = run.field_flags
	var lost: int = int(flags.get(Flags.ACT2_LOST + realm, 0)) + 1
	flags[Flags.ACT2_LOST + realm] = lost
	var said: String = String(SAID.late_known if lost == 1 and flags.has(Flags.ACT2_REVEAL) else SAID.late[mini(lost, 2) - 1])
	var toll: String = String(SAID.late_cost) if costs else ""
	if flags.has(Flags.ACT2_FOUGHT):
		said = String(SAID.late_lost[mini(lost, 2) - 1])
		if flags.has(Flags.ACT2_REVEAL):
			flags[Flags.ACT2_SCARS] = int(flags.get(Flags.ACT2_SCARS, 0)) + 1
			toll += String(SAID.lost_light)
		else:
			var before: int = run.territory.suspicion
			run.territory.secret.add(int(MARCH.loss_suspicion), "결판")
			toll += String(SAID.lost_sus) % (run.territory.suspicion - before)
	if lost >= DUEL_TRIES:
		flags[Flags.ACT2_DUEL + realm] = FOLDED
		notes.append(folded_text(flags, realm) + (" (%s)" % toll.trim_prefix(" · ") if toll != "" else ""))
	else:
		notes.append(said + " (결판이 하루 밀림 · %d번 더 갈 수 있음%s)" % [DUEL_TRIES - lost, toll])


## 접어 둔 땅의 글: 훔쳐 둔 등은 돌려놓음. 주인은 등을 안으로 들이고 문을 닫아 행렬도 못 떼어 감
static func folded_text(flags: Dictionary, realm: String) -> String:
	var back: String = String(land(realm).get("folded_stolen", "")) if lamp_of(flags, realm) == STOLEN else ""
	return String(land(realm).folded) + (" " + back if back != "" else "")


## 카드의 재료 글: 지금 들어오는 양 (지킴이 없는 점령지면 세웠을 때의 양도) · 해 둔 요새 준비
static func goods_line(run: RunState, realm: String) -> String:
	var out: String = String(CARD.goods) % TerritoryLogic.cost_text(goods_now(run, realm))
	if outcome_of(run.field_flags, realm) == OCCUPY and keeper_of(run.field_flags, realm) == "":
		out = String(CARD.goods_half) % [TerritoryLogic.cost_text(goods_now(run, realm)), TerritoryLogic.cost_text(land(realm).goods[OCCUPY])]
	return out + ("\n요새 준비: %s" % String(FORT.prep[realm].short) if prepped(run.field_flags, realm) else "")


## 지금 새벽마다 들어오는 재료: 점령은 지킴이가 있는 동안 세 배, 없으면 동맹만큼
static func goods_now(run: RunState, realm: String) -> Dictionary:
	return land(realm).goods[OCCUPY if outcome_of(run.field_flags, realm) == OCCUPY and keeper_of(run.field_flags, realm) != "" else ALLY]


static func _harvest(run: RunState, notes: Array[String]) -> void:
	for realm: String in ORDER:
		var how: String = outcome_of(run.field_flags, realm)
		if how == "" or run.territory == null or run.field_flags.has(Flags.ACT2_TAKEN + realm):
			continue
		var goods: Dictionary = goods_now(run, realm)
		for key: String in goods:
			run.territory.gain(key, int(goods[key]))
		notes.append("%s에서 온 것: %s%s" % [String(land(realm).short), TerritoryLogic.cost_text(goods), " (지킴이를 세우면 세 배)" if how == OCCUPY and keeper_of(run.field_flags, realm) == "" else ""])


## 다음 싸움에 도우러 올 이웃 ("" = 없음): 이웃마다 밤에 한 번. 부탁을 다 들어준 이웃은 날마다, 아니면 오늘 부탁을 들어준 이웃만. day = 오늘 밤 (−1 = 이미 온 것은 안 봄)
static func helper(flags: Dictionary, day: int = -1) -> String:
	for realm: String in ORDER:
		if outcome_of(flags, realm) != ALLY or flags.has(Flags.ACT2_TAKEN + realm) or int(flags.get(Flags.ACT2_HELPED + ":" + realm, 0)) == day:
			continue
		if String(flags.get(Flags.ACT2_HELP, "")) == realm or int(flags.get(Flags.ACT2_ASK + realm, 0)) >= (land(realm).asks as Array).size():
			return realm
	return ""


# ── 결판이 끝난 자리에서 ──────────────────────────────

## 주인을 이긴 뒤의 고르기: [{id, label, enabled, reason}]
static func after_options(flags: Dictionary, realm: String) -> Array[Dictionary]:
	var asked: bool = flags.has(Flags.ACT2_DEMAND + realm)
	return [{"id": "land:" + OCCUPY, "label": String(CARD.choose_occupy), "enabled": true, "reason": ""},
		{"id": "land:" + ALLY, "label": String(CARD.choose_ally_late if realm == LATE else CARD.choose_ally), "enabled": asked, "reason": "" if asked else "낮에 주인의 요구를 들어주지 않았다"}]


static func choose(flags: Dictionary, realm: String, how: String) -> String:
	flags[Flags.ACT2_DUEL + realm] = WON
	flags[Flags.ACT2_IDLE] = -1  # 이긴 이 밤은 쉰 밤으로 안 셈
	flags[Flags.ACT2_OUT + realm] = how
	flags[Flags.ACT2_ROAD + realm] = DARK
	var after: Dictionary = land(realm).after
	if flags.has(Flags.ACT2_RESTED + realm) and after.has(how + "_rested"):
		return String(after[how + "_rested"])
	return String(after.get("%s_%s" % [how, lamp_of(flags, realm)], after[how]))  # 못 훔침 · 정문으로 감이면 다른 글


# ── 할 일 줄 ──────────────────────────────────────────

## 지금 단계: pick · tonight · carried (이 밤에 훔쳤고 아직 안 돌아옴) · guard · lord · won (이 밤에 이김) · end. night_flags = 밤 동안의 깃발
static func step(run: RunState, night_flags: Dictionary = {}) -> String:
	var flags: Dictionary = night_flags if not night_flags.is_empty() else run.field_flags
	var realm: String = current(flags)
	if run.field_flags.has(Flags.ACT2_GO):
		return "go"
	if realm == "":
		if current(run.field_flags) != "":
			return "won"
		return "pick" if next_land(flags) != "" else _tale_step(run)
	if lamp_of(flags, realm) == "":
		return "tonight"
	if duel_of(flags, realm) == GUARD and flags.has(Flags.SLAIN + String(land(realm).duel.site)):  # 주인을 이기고 고르는 중
		return "choose"
	return duel_stage(flags, realm) if duel_of(flags, realm) != "" else "carried"


## 두 땅을 얻은 뒤: 편지가 온 날 → 공개 → 성 앞 방어전 → 19일부터는 날짜대로 → 백야 요새 → 끝
static func _tale_step(run: RunState) -> String:
	var flags: Dictionary = run.field_flags
	if flags.has(Flags.ACT2_DONE):
		return "end"
	match date(run):
		19:
			return "oath"
		20, 21, 22:
			return "march" if not touched(flags, date(run)).is_empty() else "quiet"
		23:
			return "table"
		24:
			return "fort"
	if flags.has(Flags.ACT2_REVEAL):
		return "defend"
	if not flags.has(Flags.ACT2_TALE):  # 마지막 땅을 낮에 접은 날: 편지는 내일
		return "quiet"
	return "reveal" if run.territory != null and run.territory.day > int(flags.get(Flags.ACT2_TALE, 9999)) else "letter"


static func line(run: RunState, night_flags: Dictionary = {}) -> String:
	var key: String = _step_text(run, night_flags)
	if key == "oath" and int(run.field_flags.get(Flags.ACT2_LEFT, 0)) <= 0:  # 아무도 안 떠난 판
		key = "oath_full"
	return " — ".join(PackedStringArray(LINES[key])).format(land(_step_land(run, night_flags)))


## 줄과 설명에 쓸 단계: 같은 단계라도 글이 다른 것 (정문으로 간 결판 · 얻은 땅이 없는 전날 · 둘째 땅 고르기 · 되찾으러 가는 밤)
static func _step_text(run: RunState, night_flags: Dictionary = {}) -> String:
	var at: String = step(run, night_flags)
	if at == "table" and not ORDER.any(func(r: String) -> bool: return outcome_of(run.field_flags, r) != ""):
		return "table_bare"
	if at == "guard" and lamp_of(run.field_flags, current(run.field_flags)) == ASKED:
		return "guard_asked"
	if at == "pick" and ORDER.any(func(r: String) -> bool: return road_of(run.field_flags, r) != ""):
		return "pick_next"
	if at == "go" and run.field_flags.has(Flags.ACT2_TAKEN + String(run.field_flags[Flags.ACT2_GO])):
		return "go_back"
	return at


## 줄과 설명에 이름이 들어갈 땅: 직접 가는 밤은 그 땅, 아니면 지금 얻는 땅
static func _step_land(run: RunState, night_flags: Dictionary = {}) -> String:
	return String(run.field_flags.get(Flags.ACT2_GO, current(night_flags if not night_flags.is_empty() else run.field_flags)))


static func goal(run: RunState, night_flags: Dictionary = {}) -> String:
	var at: String = _step_text(run, night_flags)
	var out: String = String(GOALS[at]).format(land(_step_land(run, night_flags)))
	if at in ["guard", "guard_asked", "lord"]:
		out += "\n" + String(TODO.chances) % chances(run.field_flags, current(run.field_flags))
		out += " " + (String(TODO.loss_light) if run.field_flags.has(Flags.ACT2_REVEAL) else String(TODO.loss_sus) % int(MARCH.loss_suspicion))
		if _fits(run, "lands:some"):
			out += " " + String(TODO.rest_cost)
	if step(run, night_flags) in ["table", "fort"] and run.hunter_list.any(func(h: Dictionary) -> bool: return int(h.star) >= 5):
		out += "\n" + String(TODO.vow)
	if date(run) in [19, 20, 21, 22] and vow_ready(run).size() < 2 and not story_next(run).is_empty():  # 모르고 놓치지 않게 미리
		out += "\n" + String(TODO.vow_soon) % vow_ready(run).size()
	for realm: String in touched(run.field_flags, date(run) + 1):
		if needs_guard(run, realm) and guard_state(run, realm, date(run) + 1) == "short":
			out += "\n" + String(TODO.muster) % need(run, realm, date(run) + 1)
			break
	return out + ("\n" + light_line(run) if light_line(run) != "" else "")


## 공개 전의 며칠 (첫 땅이 끝난 뒤부터): 의심이 100이면 말할 틈이 없음 ("" = 안 보임)
static func mirror_line(run: RunState) -> String:
	if run.territory == null or not run.in_act2() or run.field_flags.has(Flags.ACT2_REVEAL) or not ORDER.any(func(realm: String) -> bool: return finished(run.field_flags, realm)):
		return ""
	return String(TODO.mirror) % run.territory.suspicion


## 지금 할 일 (낮의 할 일 상자, 넷까지): [{text, right, hot, open}]. 누르면 open: 없으면 낮 지도 · journal 일지 · five ★5 약속 · sorry 사과 · branch 새 동료의 갈래
static func todos(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var flags: Dictionary = run.field_flags
	if run.territory == null or flags.has(Flags.ACT2_DONE) or step(run) in ["reveal", "defend"]:
		return out
	var today: int = date(run)
	for on: int in [today, today + 1]:
		for realm: String in touched(flags, on):
			var state: String = guard_state(run, realm, on)
			out.append({"text": String(TODO.tonight if on == today else (TODO.after_duel if current(flags) == LATE else TODO.tomorrow)) % String(land(realm).short), "right": String(TODO.power) % [power(run, realm), need(run, realm, on)] if state in ["held", "short"] else String(MARCH.states[state]), "hot": state == "short" and on == today})
	for realm: String in ORDER:
		if flags.has(Flags.ACT2_TAKEN + realm):
			out.append({"text": String(TODO.taken) % String(land(realm).short), "right": String(MARCH.states.go) if String(flags.get(Flags.ACT2_GO, "")) == realm else String(TODO.taken_now), "hot": false})
	var now: String = current(flags)
	if now != "" and duel_stage(flags, now) != "" and not flags.has(Flags.ACT2_DEMAND + now):
		out.append({"text": String(TODO.demand) % String(land(now).short), "right": String(TODO.demand_for), "hot": false})
	if now == "" and can_front(run, next_land(flags)):
		out.append({"text": String(TODO.front) % String(land(next_land(flags)).short), "right": String(TODO.front_for), "hot": false})
	# 여기부터는 급한 차례 (넷에서 잘림): 약속 → 요새 준비 → 떠난 사람 → 지킴이 불러들이기 → 갈래 → 사연 → 지킴이 세우기
	if not five_due(run).is_empty():  # 아침 물음을 미뤘어도 여기서 다시
		out.append({"text": String(TODO.five), "right": String(TODO.five_for), "hot": true, "open": "five"})
	var ready: Array[String] = ORDER.filter(func(realm: String) -> bool: return prep_open(run, realm))
	var did: int = ready.filter(func(realm: String) -> bool: return prepped(flags, realm)).size()
	if did < ready.size():
		out.append({"text": String(TODO.prep), "right": "%d/%d" % [did, ready.size()], "hot": false})
	if sorry_due(run):
		out.append({"text": String(TODO.sorry), "right": String(TODO.sorry_for), "hot": false, "open": "sorry"})
	if today >= 23 and not keepers(run).is_empty():  # 행렬은 끝났으니 요새에 데려갈 사람으로
		out.append({"text": String(TODO.recall), "right": String(TODO.recall_for), "hot": false})
	if branch_due(run) != "":
		out.append({"text": String(TODO.branch) % String(land(branch_due(run)).mate.name), "right": String(TODO.branch_for), "hot": false, "open": "branch"})
	if ORDER.any(func(realm: String) -> bool: return finished(flags, realm)) and not story_next(run).is_empty():
		out.append({"text": String(TODO.story) % String(story_next(run).name), "right": String(TODO.story_for), "hot": false, "open": "journal", "tip": String(TODO.story_tip)})
	if today < 23 and keepers(run).size() < KEEPERS:
		for realm: String in ORDER:
			if card_state(run, realm) == OCCUPY and keeper_of(flags, realm) == "" and not out.any(func(t: Dictionary) -> bool: return String(t.text).contains(String(land(realm).short))):
				out.append({"text": String(TODO.keeper) % String(land(realm).short), "right": String(TODO.keeper_now), "hot": false})
				break
	return out.slice(0, 4)


## 할 일을 누르면 낮 지도 (땅 카드)가 열리는 날
static func on_map(run: RunState) -> bool:
	return step(run) == "pick" or todos(run).any(func(t: Dictionary) -> bool: return not t.has("open"))


## 밤에 나갈 때 마차가 내려 주는 자리 ("" = 포탈에서 걸음): 싸움이 없는 빈 길을 줄임. 그 길의 포탈에서 나갈 때만
static func near_site(flags: Dictionary, from: String) -> String:
	var realm: String = current(flags)
	if realm == "" or flags.has(Flags.ACT2_GO):
		return ""
	if lamp_of(flags, realm) == "":
		return String(land(realm).get("lamp_near", "")) if from == String(land(realm).start_site) else ""
	if lamp_of(flags, realm) == STOLEN and duel_of(flags, realm) == GUARD:
		return String(land(realm).get("kept_near", "")) if from == String(land(realm).lamp_site) else ""
	return ""


## 밤 지도에서 가리킬 자리 ("" = 없음)
static func goal_site(run: RunState, night_flags: Dictionary = {}) -> String:
	var flags: Dictionary = night_flags if not night_flags.is_empty() else run.field_flags
	var realm: String = current(flags)
	match step(run, night_flags):
		"tonight", "carried":  # 등을 챙긴 뒤에는 그 마을의 포탈
			return String(land(realm).lamp_site)
		"guard":
			return String(land(realm).guard.site)
		"lord", "choose":
			return String(land(realm).duel.site)
		"go":
			return forced_site(run)
		"fort":
			return String(FORT.site)
	return ""


# ── 아침 장면 ─────────────────────────────────────────

## 지금 보여 줄 장면 id ("" = 없음): 첫날 집들이 → 등을 훔치러 간 다음 날 주인이 찾아옴 → 결판 다음 날
static func scene_due(run: RunState) -> String:
	if not run.in_act2() or run.act_over != "" or run.field_flags.has(TestPreset.NO_CUTSCENES):
		return ""
	var ids: Array[String] = ["house"]
	for realm: String in ORDER:
		if not run.field_flags.get(Flags.ACT2_MET + realm, true) is bool:  # 만난 다음 날 아침 (옛 시험판 저장은 날 대신 true라 안 나옴)
			ids.append("meet_" + realm)
		ids.append("%s_%s" % [realm, lamp_of(run.field_flags, realm)])
		ids.append("%s_%s" % [realm, outcome_of(run.field_flags, realm)])
	var tale: int = int(run.field_flags.get(Flags.ACT2_TALE, 0))
	if tale > 0:
		ids.append("letter")
		if run.territory.day > tale:
			ids.append("reveal")
	ids.append(String(run.field_flags.get(Flags.ACT2_REVEAL, "")))
	if run.field_flags.has(Flags.ACT2_HELD):
		ids.append("empty")
		var on: int = date(run)
		ids.append("oath4")
		ids.append("sorry_" + String(run.field_flags.get(Flags.ACT2_SORRY, "")))  # 사과를 고른 바로 뒤 (say · lamp)
		for row: Array in [[20, "north_letter"], [22, "ember"], [23, "table"], [24, "march"]]:
			if on >= int(row[0]):
				ids.append(String(row[1]))
		if run.field_flags.has(Flags.ACT2_DONE):
			ids = ["after_fort"] as Array[String]
	for id: String in ids:
		if SCENES.has(id) and not run.field_flags.has(Flags.ACT2_SCENE + id):
			return id
	return ""


## 장면이 다 끝난 아침에 저절로 뜨는 물음 ("" = 없음): 공개 · ★5 (23일, 둘까지. 그날은 ★4를 안 물음. 미루면 할 일 줄에서) · ★4 (19일부터, 하루 한 사람). 갈래와 사과는 할 일 줄에서
static func question_due(run: RunState) -> String:
	if reveal_due(run):
		return "reveal"
	if not run.field_flags.has(Flags.ACT2_FIVE) and not five_due(run).is_empty():
		return "five"
	return "four" if int(run.field_flags.get(Flags.ACT2_ASKED, 0)) != run.territory.day and not four_due(run).is_empty() else ""


static func asked(run: RunState) -> void:
	run.field_flags[Flags.ACT2_ASKED] = run.territory.day


## 2막 끝의 「이번 밤들」: 고른 것과 가 보지 않은 길 셋 (빈 목록 = 아직 · 이미 봄)
static func recap(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var flags: Dictionary = run.field_flags
	if not flags.has(Flags.ACT2_DONE) or not flags.has(Flags.ACT2_SCENE + "after_fort") or flags.has(Flags.ACT2_RECAP):
		return out
	var lands: PackedStringArray = []
	var roads: Array[String] = ["tell" if String(flags.get(Flags.ACT2_REVEAL, "")) != "told" else "deny"]
	for realm: String in ORDER:
		var how: String = outcome_of(flags, realm)
		lands.append("%s %s" % [String(land(realm).short), String(RECAP.how[how])])
		if roads.size() < 2:
			roads.append("%s_%s" % [realm, ALLY if how != ALLY else OCCUPY])
	var light: int = int(flags.get(Flags.ACT2_LIGHT, fort_light(flags)))
	if lamp_of(flags, LATE) == MISSED:
		roads.append("north_kept")
	elif light > 0:
		roads.append("dark")
	else:
		roads.append("north_" + (ALLY if outcome_of(flags, LATE) != ALLY else OCCUPY))
	out.append(" · ".join(lands))
	out.append("%s · %s" % [String(RECAP.get(String(flags.get(Flags.ACT2_REVEAL, "told")), "")), String(RECAP.light) % light])
	var five: Array = run.hunter_list.filter(func(h: Dictionary) -> bool: return int(h.star) >= 5).map(func(h: Dictionary) -> String: return String(h.name))
	if not five.is_empty():
		out.append(String(RECAP.five) % " · ".join(PackedStringArray(five)))
	var falls: int = int(flags.get(Flags.ACT2_FALLS, flags.get(Flags.ACT2_EASED, 0)))
	if falls > 0:
		out.append(String(RECAP.fell) % falls)
	out.append(String(RECAP.other))
	for id: String in roads:
		out.append(String(RECAP.roads[id]))
	out.append(String(SAID.end_note))
	return out


## 장면을 만들고 본 것으로 적음. 줄 = [말하는 사람, 글, 표정, 이 깃발이 있을 때만]
static func take_scene(run: RunState, id: String) -> StoryScript:
	run.field_flags[Flags.ACT2_SCENE + id] = true
	var made := StoryScript.new()
	made.id = "act2_" + id
	made.title = String(SCENES[id].title)
	for page: Dictionary in SCENES[id].pages:
		var lines: Array[Dictionary] = []
		var left: String = _left_of(run, page)
		var stands: String = left  # 왼쪽에 선 사람: 자리에 없던 사람이 말하면 바꿔 섬
		for row: Array in page.lines:
			if row.size() > 3 and not _fits(run, String(row[3])):
				continue
			var who: String = String(row[0])
			var one: Dictionary = {"who": who, "kind": "say" if who != "" else "narr", "text": String(row[1])}
			if row.size() > 2 and String(row[2]) != "":
				one.face = "%s/%s" % [who, String(row[2])]
			if who != "" and who != stands.get_slice("/", 0) and who != String(page.right).get_slice("/", 0):
				stands = left if who == left.get_slice("/", 0) else who  # 돌아온 사람은 처음 그림으로 (누워 있는 에버른)
				one.left = stands
			lines.append(one)
		if not lines.is_empty():  # hung = 마을 문에 등이 걸려 있음 (StoryScene이 그림)
			made.pages.append({"bg": page.bg, "left": left, "right": page.right, "lines": lines, "hung": bool(page.get("hung", String(page.bg) in ["gate_home", "gate_day", "gate_dawn"]))})
	return made


## 그 쪽의 왼쪽에 선 사람: "odo" 또는 [["hanna", 조건], ["jonas", 조건]] (맞는 것이 없으면 "")
static func _left_of(run: RunState, page: Dictionary) -> String:
	if page.left is String:
		return String(page.left)
	for row: Array in page.left:
		if row.size() < 2 or _fits(run, String(row[1])):
			return String(row[0])
	return ""


## 줄의 조건: 깃발 이름 · "mate:h_elin" 그 동료가 있음 · "!mate:…" 없음 · "가&나" 모두 맞음
static func _fits(run: RunState, rule: String) -> bool:
	if rule.contains("&"):  # !보다 먼저: march:west&!march:south
		return Array(rule.split("&")).all(func(one: String) -> bool: return _fits(run, one))
	if rule.begins_with("!"):
		return not _fits(run, rule.substr(1))
	var value_of: String = rule.get_slice(":", 1).get_slice("=", 0)  # 콜론 뒤의 땅 · 길 이름
	if rule.begins_with("lamp:"):  # lamp:west=stolen · missed
		return lamp_of(run.field_flags, value_of) == rule.get_slice("=", 1)
	if rule.begins_with("here:"):  # 얻었고 안 빼앗긴 땅
		return outcome_of(run.field_flags, value_of) != "" and not run.field_flags.has(Flags.ACT2_TAKEN + value_of)
	if rule.begins_with("march:"):  # 오늘 밤 행렬이 닿음
		return touched(run.field_flags, date(run)).has(value_of)
	if rule.begins_with("path:"):  # path:fear · love
		return RulePath.of(run.territory) == value_of
	if rule.begins_with("home:"):  # home:한나 = 아직 마을에 삶. 이야기 인물의 이름은 다른 사람에게 안 붙음 (residents.tres의 reserved)
		return run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.name) == value_of)
	if rule == "asker:some":  # 공개 날 물을 사람 (한나 · 요나스)이 아직 마을에 있음
		var asker: String = String({"lied": "한나", "truth": "한나", "dream": "요나스", "known": "요나스"}.get(String(run.field_flags.get(Flags.JONAS_END, "")), ""))
		return asker != "" and _fits(run, "home:" + asker)
	if rule.begins_with("light:"):  # 요새의 빛: 0 · some (1 ~ 2) · 3
		var light: int = fort_light(run.field_flags)
		return light in [1, 2] if value_of == "some" else light == int(value_of)
	if rule == "lands:some":
		return ORDER.any(func(realm: String) -> bool: return _fits(run, "here:" + realm))
	if rule == "ally:some":  # 안 빼앗긴 동맹이 하나라도
		return ORDER.any(func(realm: String) -> bool: return _fits(run, "here:" + realm) and outcome_of(run.field_flags, realm) == ALLY)
	if rule == "left:some":  # 공개 때 떠난 사람이 있음
		return int(run.field_flags.get(Flags.ACT2_LEFT, 0)) > 0
	if rule == "left:few":  # 떠난 사람이 없거나 한 사람뿐 (다 막아도 한 사람은 망설임)
		return int(run.field_flags.get(Flags.ACT2_LEFT, 0)) <= 1
	if rule == "left:many":
		return int(run.field_flags.get(Flags.ACT2_LEFT, 0)) > 1
	if rule == "stole:some":  # 이웃의 등을 훔친 적이 있음 (북쪽은 지킨 것이라 안 셈)
		return ORDER.any(func(realm: String) -> bool: return realm != LATE and lamp_of(run.field_flags, realm) == STOLEN)
	if rule.begins_with("out:"):  # out:west=ally
		return card_state(run, rule.get_slice(":", 1).get_slice("=", 0)) == rule.get_slice("=", 1)
	if rule.begins_with("mate:"):
		return run.has_named(rule.trim_prefix("mate:"))
	if rule.contains("="):  # 깃발=값 ("?" = 정해진 값이 없음)
		var value: String = String(run.field_flags.get(rule.get_slice("=", 0), ""))
		return value == rule.get_slice("=", 1) or (rule.ends_with("=?") and not value in ["lied", "truth", "dream", "known"])
	return run.field_flags.has(rule)


# ── 공개와 성 앞 방어전 ───────────────────────────────

## 지금 말할지 부인할지 고를 때인가 (공개 장면을 본 뒤)
static func reveal_due(run: RunState) -> bool:
	return run.field_flags.has(Flags.ACT2_SCENE + "reveal") and not run.field_flags.has(Flags.ACT2_REVEAL)


## 정체가 드러남: how = told · denied · mirror. 의심은 끝나고, 오늘 밤은 성 앞 방어전. 지킴이는 모두 불러들임
static func reveal(run: RunState, how: String) -> void:
	run.field_flags[Flags.ACT2_REVEAL] = how
	for realm: String in ORDER:
		run.field_flags.erase(Flags.ACT2_KEEP + realm)
	run.sync_party()
	run.territory.suspicion = 0
	run.territory.secret.come_out()
	run.defense.counter = {"day": run.next_night_day(), "realm": "", "reveal": true}


## prep = 해 질 녘 준비: 피의 결계면 첫 웨이브 하나 적음. 부인했으면 에버른이 시간을 벌어 첫 웨이브가 약함. 거울이 말했으면 본 기사 하나가 마지막 웨이브에 안 옴
static func reveal_waves(prep: Dictionary, denied: bool = false, mirrored: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Array = (REVEAL.waves as Array).duplicate()
	if denied:
		rows[0] = REVEAL.denied_first
	if mirrored:
		rows[-1] = REVEAL.mirror_last
	for line_text: String in rows:
		var enemies: Array[String] = []
		enemies.assign(line_text.split("|", false))
		out.append({"enemies": enemies, "level": int(REVEAL.level)})
	if bool(prep.get("barrier", false)):
		(out[0].enemies as Array).pop_back()
	return out


## 방어전이 끝남 (이기든 지든 이야기는 이어짐): 떠나는 사람 = 고른 말 · 저울 · 못 막은 웨이브
static func finish_reveal(run: RunState, held: int, prep: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var most: int = (REVEAL.waves as Array).size()
	run.field_flags[Flags.ACT2_HELD] = held
	lines.append(String(REVEAL.won) if held >= most else String(REVEAL.lost) % held)
	var leave: int = int(REVEAL.leave[String(run.field_flags.get(Flags.ACT2_REVEAL, "told"))]) + (most - held)
	match RulePath.of(run.territory):
		"love":
			leave -= 2
		"fear":
			leave += 2
	if run.territory.secret.open_secret:
		leave -= 1
	if bool(prep.get("hide", false)):
		leave = leave / 2
	leave = maxi(leave, 1)  # 다 막았어도 한 사람은 망설임
	if held < most:
		lines.append_array(HuntersLogic.apply_damage(run.territory, 3, prep))
		for broken: Dictionary in HuntersLogic.pick_targets(run.territory, 1):
			lines.append(HuntersLogic.damage_one(run.territory, broken))
	run.field_flags[Flags.ACT2_DAY19] = run.current_day() + 1
	var lied: bool = String(run.field_flags.get(Flags.JONAS_END, "")) == "lied"  # 거짓말한 판: 끝까지 말을 안 했으면 한나가 먼저 떠남
	var first: Array[String] = []
	var stay: Array[String] = ["토빈"]  # 뒤의 장면에 나오는 사람
	if lied and String(run.field_flags.get(Flags.ACT2_REVEAL, "")) != "told":
		first.append("한나")
	elif not lied:
		stay.append_array(["한나", "요나스"])
	var gone: Array = []
	lines.append_array(HuntersLogic.send_off(run.territory, leave, stay, first, gone))
	run.field_flags[Flags.ACT2_LEFT] = gone.size()
	run.field_flags[Flags.ACT2_GONE] = JSON.stringify(gone)
	return lines


## 갈래를 아직 안 고른 새 동료 ("" = 없음): 만난 다음 날 낮부터, 할 일 줄에서
static func branch_due(run: RunState) -> String:
	for realm: String in ORDER:
		if land(realm).has("mate"):
			var named: String = String(land(realm).mate.named)
			for h: Dictionary in run.hunter_list:
				if String(h.get("named", "")) == named and String(h.get("branch", "")) == "":
					return realm
	return ""


static func pick_branch(run: RunState, realm: String, branch: String) -> String:
	for h: Dictionary in run.hunter_list:
		if String(h.get("named", "")) == String(land(realm).mate.named):
			h["branch"] = branch
	run.refresh_hunter_units()
	run.sync_companions_to_territory()
	return String(land(realm).mate.branches[branch].said)
