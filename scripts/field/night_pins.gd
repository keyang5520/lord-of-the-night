class_name NightPins
extends RefCounted
## 밤 지도에 핀을 놓는 일: 오늘 밤 채울 자리 · 옆길 · 강한 몹 · 흔적 · 서브 퀘스트 · 숨은 자리. NightMapLogic이 하나 들고 있음 (night.pins_maker).


var _night: WeakRef


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)


func _n() -> NightMapLogic:
	return _night.get_ref() as NightMapLogic


## 밤 시작에 한 번. 튜토리얼 밤(지도 데이터에 그 날이 있으면)은 고정, 아니면 무작위
func place_pins(events: Array[NightEventData] = []) -> void:
	var night: NightMapLogic = _n()
	night.pins.clear()
	if events.is_empty():
		events = night.load_events()
	var tut: int = night.tutorial_step if night.tutorial_step > 0 else night.day
	var entries: Array = _tutorial_entries(tut)
	if not entries.is_empty():
		for entry: Dictionary in entries:
			var pin: Dictionary = make_pin(String(entry.kind), String(entry.site), events)
			if entry.has("battles"):
				pin.battles = (entry.battles as Array).duplicate()
				pin.level = int(entry.get("level", pin.level))
			if entry.has("enemy_first"):
				pin.enemy_first = (entry.enemy_first as Array).duplicate()
			if entry.has("lessons"):  # 튜토리얼 전투 번호 1~6 (C-051 9장)
				pin.lessons = (entry.lessons as Array).duplicate()
			if entry.has("title"):  # 이름 붙은 무리 (C-098 늑대 우두머리)
				pin.title = String(entry.title)
			if entry.has("trinket"):  # 이기면 이 장신구 (C-098)
				pin.trinket = String(entry.trinket)
			if entry.has("event"):
				pin.event = String(entry.event)
			if String(entry.kind) == "clue" and not entry.has("battles"):  # 튜토리얼 흔적은 지키는 적 없이 살피기만
				pin.battles = []
			for key: String in ["tclue", "ostep", "guest", "story", "fight_label", "tmult", "intro", "oath_rescue", "rescue_name", "mult"]:  # 송곳니 흔적 번호 · 서장 단계 · 구할 사냥꾼 · 글 (C-120 · C-139) · 서장 적 배율 (C-146) · 전투 앞 연출 (C-167)
				if entry.has(key):
					pin[key] = entry[key]
			pin.tutorial = true  # 서장 고정 핀 (C-146)
			if pin.has("oath_rescue"):
				night.recruit_points[entry.site] = "oath:" + String(pin.oath_rescue)
			night.pins[entry.site] = pin
		_place_strong(events)
		_place_bases(events)
		_place_twig_ends(events)
		_fill_open_sites(events)  # C-110: 고정 핀 그대로 + 나머지 열린 칸 채움
		_west_only_pins(events)
		return
	_place_strong(events)
	_place_hidden(events)  # 숨은 자리 (C-176): 단서를 얻은 곳의 지키는 무리
	_place_clues(events)
	_church_watch()
	if night.sus.bell:  # 수도원의 종 (C-161, 의심 90↑): 순찰대 핀 +1
		_bell_patrol()
	_place_bases(events)
	if night.siege_site != "" and night.site_open(night.siege_site):  # 보복: 포위된 거점 (C-053 ⑥)
		night.pins[night.siege_site] = make_pin("siege", night.siege_site, events)
	if night.trap_night and not night.trap_cleared:  # 남작의 덫 (C-137)
		_place_trap_box(events)
	var flag_at: String = night.baron_site()
	if flag_at != "" and flag_at != night.siege_site and not night.spent_site(flag_at) and String(((night.pins as Dictionary).get(flag_at, {}) as Dictionary).get("kind", "")) != "boss":  # 남작군 ⚑ (C-134): 밀어내기 전투 (강한 몹 핀은 안 덮음)
		night.pins[flag_at] = make_pin("baron", flag_at, events)
	_place_specials(events)
	_place_frontier(events)
	_place_wolfpack(events)
	_place_rescues(events)
	_place_stories(events)
	# 드워프 의뢰 핀은 마을 장로 회관에서 받을 때만 (C-112 ⑤)
	if night.cart:  # 검은 마차는 성 칸에 (C-099)
		night.pins[night.castle()] = make_pin("black_cart", night.castle(), events)
	_place_side_pins(events)  # 서브 퀘스트 (C-141): ⚔ 조우 · 다음 단계 자리 (빈 칸 채우기 전에)
	_place_twig_ends(events)
	_fill_open_sites(events)
	_west_only_pins(events)


## 결전으로 가는 큰길: 바르그가 내려오면 (varg_road) 그 앞 두 칸, 바르그를 이기면 (gate:east) 남작 성 앞까지 지키는 무리가 없음.
## 군대는 바르그와 함께 나왔다가 성벽 뒤로 숨었으므로. 안 비우면 Lv11 ~ 12 무리를 넷 이겨야 결전에 닿음
const ROAD_FREE: Dictionary = {Flags.VARG_ROAD: [15, 16], Flags.GATE + "east": [15, 22]}


func clear_east_road() -> void:
	var night: NightMapLogic = _n()
	for flag: String in ROAD_FREE:
		if not night.flags.has(flag):
			continue
		night.flags[Flags.SHOWN + ("e_t23" if flag == Flags.GATE + "east" else "e_t17")] = true  # 그 길의 끝은 안개 너머라도 목표로 보임
		for s: Dictionary in night.map.sites:
			var k: int = int(s.get("trunk_k", 0))
			var at: String = String(s.id)
			if String(s.kind) == "trunk" and night.site_realm(at) == "east" and k >= int(ROAD_FREE[flag][0]) and k <= int(ROAD_FREE[flag][1]) and night.pins.has(at) and night.is_battle_pin(night.pins[at]) and not String(night.pins[at].kind) in ["boss", "core", "baron", "siege"] and not (night.pins[at] as Dictionary).has("oath_rescue"):
				night.pins.erase(at)


## 2막에 열린 땅 (Act2Plan): 처음 걷는 줄기에는 싸움이 없고, 아직 안 훔친 등이 있으면 그 거점에 등 훔치기 핀
func place_lamp() -> void:
	var night: NightMapLogic = _n()
	for realm: String in Act2Plan.ORDER:
		if Act2Plan.road_of(night.flags, realm) == "":
			continue
		var land: Dictionary = Act2Plan.land(realm)
		for at: String in night.pins.keys():
			if night.site_realm(at) == realm and night.quiet_road(at) and (not (night.pins[at] as Dictionary).has("dark_stage") and night.is_battle_pin(night.pins[at]) or night.must_choose_event(night.pins[at]) != null):
				night.pins.erase(at)
		_place_duel(realm)
		if Act2Plan.lamp_of(night.flags, realm) != "":
			continue
		for at: String in night.pins.keys():  # 첫 밤에는 떠도는 늑대 무리도 비켜 줌
			if night.site_realm(at) == realm and String(night.pins[at].kind) == "wolfpack":
				night.pins.erase(at)
		var pin: Dictionary = make_pin("lamp", String(land.lamp_site), [] as Array[NightEventData])
		pin.battles = (land.battles as Array).duplicate()
		pin.level = int(land.level)
		pin.mult = (land.mult as Array).duplicate()
		pin.title = String(land.pin_title)
		pin.lamp = realm
		night.pins[String(land.lamp_site)] = pin


## 2막: 내가 직접 맞는 행렬 · 되찾을 땅 (그 땅 14칸) / 24일의 백야 요새
func place_march(run: RunState) -> void:
	var night: NightMapLogic = _n()
	var going: String = String(night.flags.get(Flags.ACT2_GO, ""))
	if going != "":
		var retake: bool = night.flags.has(Flags.ACT2_TAKEN + going)
		var row: Dictionary = (Act2Plan.MARCH.retake if retake else Act2Plan.MARCH.raid as Dictionary).duplicate(true)
		row.site = Act2Plan.land(going).lamp_site
		row.stage = Act2Plan.land(going).stage
		if not retake:  # 행렬을 직접 맞는 판은 심판관 하나 더
			row.battles[0] = String(row.battles[0]) + "|hunter_knight"
		_land_pin(going, row, "land_raid")
		night.pins[String(row.site)].keep = not retake
	if Act2Plan.date(run) >= 24 and not night.flags.has(Flags.ACT2_DONE):
		for at: String in night.pins.keys():  # 요새로 가는 길에는 꼭 골라야 하는 사건 (순찰대 등)도 없음
			if night.site_realm(at) == "east" and night.quiet_road(at) and night.must_choose_event(night.pins[at]) != null:
				night.pins.erase(at)
		var fort: Dictionary = make_pin("fortress", String(Act2Plan.FORT.site), [] as Array[NightEventData])
		fort.battles = (Act2Plan.FORT.battles as Array).duplicate()
		fort.battles[0] = Act2Plan.fort_gate(night.flags)  # 북쪽 준비: 성문의 적 하나 줄임
		if Act2Plan.mirror_lands(night.flags).contains(Act2Plan.OCCUPY):  # 점령한 땅마다 둘째 판에 기사 하나
			for i in Act2Plan.mirror_lands(night.flags).count(Act2Plan.OCCUPY):
				fort.battles[1] = String(fort.battles[1]) + "|road_patrol"
		fort.level = int(Act2Plan.FORT.level)
		fort.mult = (Act2Plan.FORT.mult[0] as Array).duplicate()
		fort.title = String(Act2Plan.FORT.title)
		fort.index = clampi(int(night.flags.get(Flags.ACT2_FORT_AT, 0)), 0, 2)  # 넘은 판은 기억함
		night.pins[String(Act2Plan.FORT.site)] = fort


## 2막의 결판: 17칸 경비 (공포의 길이면 달아나고 없음) → 23칸 주인
func _place_duel(realm: String) -> void:
	var night: NightMapLogic = _n()
	var land: Dictionary = Act2Plan.land(realm)
	for at: String in [String(land.guard.site), String(land.duel.site)]:
		night.pins.erase(at)
	var stage: String = Act2Plan.duel_stage(night.flags, realm)
	if stage == "":
		return
	var feared: bool = String(night.flags.get(Flags.RULE_PATH, "")) == "fear" or Act2Plan.lamp_of(night.flags, realm) == Act2Plan.ASKED  # 정문으로 간 땅도 경비가 비켜 있음
	if stage == "guard":
		_land_pin(realm, land.guard, "land_open" if feared else "land_guard")
	_land_pin(realm, land.duel, "land_lord")
	if (land.guard as Dictionary).has("more") and Act2Plan.lamp_of(night.flags, realm) == Act2Plan.MISSED:  # 등을 못 지켰으면 기사 둘이 더 (공포로 경비를 건너뛰면 주인전에)
		var where: String = String(land.duel.site) if feared else String(land.guard.site)
		if night.pins.has(where) and not (night.pins[where].battles as Array).is_empty():
			night.pins[where].battles[0] = String(night.pins[where].battles[0]) + "|" + String(land.guard.more)


func _land_pin(realm: String, row: Dictionary, kind: String) -> void:
	var night: NightMapLogic = _n()
	var pin: Dictionary = make_pin(kind, String(row.site), [] as Array[NightEventData])
	if kind != "land_open":
		pin.battles = (row.battles as Array).duplicate()
	pin.level = int(row.level)
	pin.mult = (row.mult as Array).duplicate()
	pin.title = String(row.title)
	pin.land = realm
	pin.land_stage = String(row.stage)
	night.pins[String(row.site)] = pin


## (구출 · 준비 · 요나스를 놓은 뒤에 부름) 채운 보통 무리 가운데 둘에 이름과 정해진 보상을 붙임. 가까운 자리부터, 이미 다른 이름이 있는 핀은 안 건드림
func place_lanes() -> void:
	var night: NightMapLogic = _n()
	if night.west_only:
		return
	var table: SidePathTable = load(NightMapLogic.LANES_PATH)
	for row: Dictionary in table.tonight(night.day):
		var best: String = ""
		var best_gap: int = 999
		for at: String in _lane_sites(row, table):
			var here: Dictionary = night.map.site(at)
			var k: int = _lane_step(here)
			var gap: int = absi(k - table.near) + (0 if NightMapLogic.LANE_KINDS.has(String((night.pins.get(at, {}) as Dictionary).get("kind", ""))) else 10)
			if gap < best_gap and night.reachable(at):
				best_gap = gap
				best = at
		if best == "":
			continue
		if best_gap >= 10:
			night.pins[best] = make_pin("beast", best, [] as Array[NightEventData])
		night.pins[best].lane = row.duplicate(true)
		night.pins[best].title = String(row.name)


func _lane_step(here: Dictionary) -> int:
	return int(here.get("trunk_k", 0)) if String(here.get("kind", "")) == "trunk" else int(here.get("near_k", 0)) + 1


func _lane_sites(row: Dictionary, table: SidePathTable) -> Array[String]:
	var night: NightMapLogic = _n()
	var out: Array[String] = []
	for s: Dictionary in night.map.sites:
		var at: String = String(s.id)
		var pin: Dictionary = night.pins.get(at, {})
		if night.site_realm(at) != String(row.realm) or _lane_step(s) > table.reach or not night.site_open(at) or String(s.get("role", "")) != "" or String(s.kind) == "hidden":
			continue
		if pin.is_empty() and not night.spent_site(at) and not night.site_reserved(at) and not bool(s.get("twig_end", false)):
			out.append(at)
		elif not pin.is_empty() and _plain_pin(pin):
			out.append(at)
	return out


## 오늘 밤 옆길 자리 → 줄 (끝낸 것은 빠짐)
func lanes() -> Dictionary:
	var night: NightMapLogic = _n()
	var out: Dictionary = {}
	for at: String in night.pins:
		if (night.pins[at] as Dictionary).has("lane") and not bool((night.pins[at] as Dictionary).get("done", false)) and not bool((night.pins[at].lane as Dictionary).get("taken", false)):
			out[at] = night.pins[at].lane
	return out


## 옆길의 첫 무리를 이김: 정해진 보상 (피는 1/3 없이 적힌 만큼)
func take_lane(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	if not pin.has("lane") or bool((pin.lane as Dictionary).get("taken", false)):
		return
	pin.lane.taken = true
	if int(pin.lane.blood) > 0:
		night.gain_drink(int(pin.lane.blood))
	for key: String in pin.lane.loot:
		night.site_work.add_loot(key, int(pin.lane.loot[key]))
	night.message.emit("%s: %s" % [String(pin.lane.name), String(pin.lane.text)])


## 낮에 보는 지도 (C-222): 나가기 전에 이미 정해져 있는 핀만 — 강한 몹 · 핵심부 · 흔적 · 포탈 거점 (서장이면 고정 핀). 무작위 무리는 밤마다 새로 정해지니 놓지 않음
func place_known_pins() -> void:
	var night: NightMapLogic = _n()
	if night.west_only:
		place_pins()  # 서장은 고정 핀뿐 (무작위 핀은 _west_only_pins가 지움)
		return
	night.pins.clear()
	var events: Array[NightEventData] = []
	_place_strong(events)
	_place_clues(events)
	for at: String in night.pins:
		if String(night.pins[at].kind) == "clue":  # 지키는 무리가 있을지는 그 밤에 정해짐
			night.pins[at].battles = []
	_place_bases(events)


func _pin_category(kind: String) -> String:
	if kind == "elite":
		return "elite"
	if NightMapLogic.BATTLE_KINDS.has(kind):
		return "battle"
	if kind in ["event", "traveler", "lost", "grave", "trap"]:
		return "event"
	if kind == "gather" or kind == "treasure":
		return kind
	return "special"


## 자리 종류 (trunk 줄기 · branch 가지 · twig 잔가지 가운데)의 묶음 비율 (C-117). 감독 리라: 전투 + hunter_battle_bonus
func fill_ratio(kind: String = "trunk") -> Dictionary:
	var night: NightMapLogic = _n()
	var text: String = night.rules.pin_ratio_trunk
	match kind:
		"branch":
			text = night.rules.pin_ratio_branch
		"twig":
			text = night.rules.pin_ratio_twig
	var ratio: Dictionary = {}
	for entry in text.split("|", false):
		ratio[entry.get_slice(":", 0)] = float(entry.get_slice(":", 1))
	if night.extra_battle_pins > 0:  # 리라가 사냥막 감독 (C-052): 전투 비율 ↑ (C-110)
		ratio["battle"] = float(ratio.get("battle", 0.0)) + night.rules.hunter_battle_bonus * night.extra_battle_pins
	return ratio


## 빈 자리 전부에 핀 (C-110 · C-117): 자리 종류 (줄기 · 가지 · 잔가지 가운데)마다 비율대로 묶음 장수를 정하고 (패),
## 패 한 장마다 놓을 자리를 고름 — 그 자리가 받는 종류만, 자주 나오는 종류 가중치, 같은 묶음이 길로 pin_run_max칸 (전투는 pin_run_battle_max칸) 넘게 이어지지 않게.
## 전투가 가장 많아 먼저 놓고 (줄이 길어지지 않게), 못 놓은 패 · 남은 자리는 놓을 수 있는 묶음으로.
## 글 이벤트는 안 쓴 글부터 고르게 (다 쓰면 덜 쓴 글을 다시). 나그네는 글 이벤트 몫 안에서 (traveler_from_day부터 밤에 traveler_chance로 1명)
func _fill_open_sites(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for kind in ["trunk", "branch", "twig"]:
		var open: Array[String] = []
		for s in night.map.sites:
			var sid: String = String(s.id)
			if String(s.kind) == kind and not night.pins.has(sid) and String(s.get("role", "")) == "" and not bool(s.get("twig_end", false)):
				if night.can_place(sid):  # 끝난 칸 (C-306 · C-323) · 비워 둔 칸 (C-332): 핀 없음
					open.append(sid)
		if open.is_empty():
			continue
		_shuffle(open)
		var ratio: Dictionary = fill_ratio(kind)
		var deck: Array[String] = _fill_deck(ratio, open.size())
		for cat in deck:
			var at: String = _fill_site(cat, open, events, true)
			if at != "":
				_fill_place(cat, at, events)
				open.erase(at)
		for at in open.duplicate():  # 남은 자리: 놓을 수 있는 묶음 중 비율대로
			var options: Array[String] = []
			var weights: Array[float] = []
			for cat: String in ratio:
				if float(ratio[cat]) > 0.0 and _fill_can(cat, at, events):
					options.append(cat)
					weights.append(float(ratio[cat]) * (1.0 if _run_ok(at, cat) else 0.05))
			if options.is_empty():
				continue
			_fill_place(options[_weighted(weights)], at, events)


## 묶음별 장수 (비율 × 자리 수, 나머지는 큰 순): 전투 먼저, 그다음 장수가 많은 묶음부터
func _fill_deck(ratio: Dictionary, count: int) -> Array[String]:
	var night: NightMapLogic = _n()
	var total: float = 0.0
	for cat: String in ratio:
		total += float(ratio[cat])
	var counts: Dictionary = {}
	var rest: Array = []
	var used: int = 0
	for cat: String in ratio:
		var exact: float = count * float(ratio[cat]) / maxf(total, 0.001)
		counts[cat] = floori(exact)
		used += floori(exact)
		rest.append([exact - floorf(exact) + night.rng.randf() * 0.001, cat])
	rest.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for i in mini(count - used, rest.size()):
		counts[rest[i][1]] = int(counts[rest[i][1]]) + 1
	var cats: Array = counts.keys()
	cats.sort_custom(func(a: String, b: String) -> bool:
		if (a == "battle") != (b == "battle"):
			return a == "battle"
		return int(counts[a]) > int(counts[b]))
	var deck: Array[String] = []
	for cat: String in cats:
		for i in int(counts[cat]):
			deck.append(cat)
	return deck


## 이 자리에 그 묶음을 놓을 수 있나 (자리가 받는 종류 · 글 이벤트 · 나그네가 남았나)
func _fill_can(cat: String, at: String, events: Array[NightEventData]) -> bool:
	var night: NightMapLogic = _n()
	var kinds: PackedStringArray = night.map.pin_kinds(at)
	var allowed: bool = false
	for kind: String in NightMapLogic.FILL_KINDS.get(cat, []):
		if kinds.has(kind):
			allowed = true
	if not allowed:
		return false
	if cat == "event":
		return (kinds.has("event") and not events.is_empty()) or (kinds.has("traveler") and _traveler_ok())
	return true


## 패 한 장을 놓을 자리: 놓을 수 있고 줄이 안 길어지는 자리 중, 그 묶음이 자주 나오는 자리에 가중치. 없으면 ""
func _fill_site(cat: String, open: Array[String], events: Array[NightEventData], strict: bool) -> String:
	var night: NightMapLogic = _n()
	var options: Array[String] = []
	var weights: Array[float] = []
	for at in open:
		if not _fill_can(cat, at, events) or (strict and not _run_ok(at, cat)):
			continue
		options.append(at)
		weights.append(float(night.rules.favored_weight) if (NightMapLogic.FILL_KINDS[cat] as Array).has(night.map.pin_kinds(at)[0]) else 1.0)
	return options[_weighted(weights)] if not options.is_empty() else ""


func _fill_place(cat: String, at: String, events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	var kind: String = _fill_kind(cat, night.map.pin_kinds(at))
	night.pins[at] = make_pin(kind, at, events)
	if kind == "event" and String(night.pins[at].event) == "":
		night.pins.erase(at)


## 가중치로 하나 고름 (번호)
func _weighted(weights: Array[float]) -> int:
	var night: NightMapLogic = _n()
	var total: float = 0.0
	for w in weights:
		total += w
	var roll: float = night.rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			return i
	return weights.size() - 1


## 묶음 안에서 종류 하나 (자주 나오는 종류 가중치). 나그네는 밤에 한 명까지
func _fill_kind(cat: String, kinds: PackedStringArray) -> String:
	var night: NightMapLogic = _n()
	if cat == "event":
		if kinds.has("traveler") and _traveler_ok() and (not kinds.has("event") or night.rng.randf() < night.rules.traveler_chance):
			return "traveler"
		return "event"
	var allowed: Array[String] = []
	var weights: Array[float] = []
	for kind: String in NightMapLogic.FILL_KINDS[cat]:
		if kinds.has(kind):
			allowed.append(kind)
			weights.append(float(night.rules.favored_weight) if kinds[0] == kind else 1.0)
	return allowed[_weighted(weights)]


## 나그네를 놓을 수 있나: 밤에 한 명까지, traveler_from_day부터
func _traveler_ok() -> bool:
	var night: NightMapLogic = _n()
	return _count_kind("traveler") == 0 and night.day >= night.rules.traveler_from_day


## at에 묶음 cat을 놓아도 같은 묶음 줄이 너무 길어지지 않나 (전투만 pin_run_battle_max칸까지)
func _run_ok(at: String, cat: String) -> bool:
	var night: NightMapLogic = _n()
	return _run_length(at, cat) <= (night.rules.pin_run_battle_max if cat == "battle" else night.rules.pin_run_max)


## at에 묶음 cat을 놓으면 길로 이어진 같은 묶음 칸이 몇 칸이 되나 (at 포함)
func _run_length(at: String, cat: String) -> int:
	var night: NightMapLogic = _n()
	var seen: Dictionary = {at: true}
	var frontier: Array[String] = [at]
	while not frontier.is_empty():
		var cur: String = frontier.pop_back()
		for other in night.road_neighbors(cur):
			if seen.has(other) or not night.pins.has(other) or _pin_category(String(night.pins[other].kind)) != cat:
				continue
			seen[other] = true
			frontier.append(other)
	return seen.size()


## 포탈 거점 16곳 (C-117): 늘 있는 핀. 종족 마을 거점은 마을 핀, 나머지는 거점 핀
func _place_bases(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for at in night.map.sites_by_role("base"):
		if not night.pins.has(at) and night.site_open(at):
			night.pins[at] = make_pin("abduct" if night.village_id(at) != "" else "base", at, events)


## 잔가지 끝 (C-117): 길이 1 · 2 · 3칸 → 작은 · 좋은 · 아주 좋은 보상 핀. 한 번 받은 끝 (used)은 건너뜀 (C-306).
## 옛 저장에서 좋은 보상만 받은 끝 (twig_taken)은 작은 보상을 한 번 더 받고 끝
func _place_twig_ends(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for s in night.map.sites:
		var at: String = String(s.id)
		if not bool(s.get("twig_end", false)) or night.pins.has(at) or night.site_marked(at) or not night.site_open(at) or night.flags.has(Flags.USED + at):
			continue
		var grade: int = 1 if night.flags.has(Flags.TWIG_TAKEN + at) else clampi(int(s.twig_depth), 1, 3)
		night.pins[at] = make_pin(NightMapLogic.TWIG_KINDS[grade - 1], at, events)


## 영입 쪽지 전투 (C-123): 손님방 사람의 어려운 길 「싸우기」 — 그 자리에 ☠ 핀 (지키는 적, 자리 레벨 +1). 이기면 그 사람이 다음 아침 성으로
func _place_rescues(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for at: String in night.rescue_pins:
		if not night.site_open(at):
			continue
		var info: Dictionary = night.rescue_pins[at]
		night.reopen(at)
		var pin: Dictionary = make_pin("rescue", at, events)
		pin.battles = [String(info.guard)]
		pin.level = int(pin.level) + 1
		pin.rescue_name = String(info.name)
		pin.title = "영입: %s" % String(info.name)
		night.recruit_points[at] = String(info.id)
		night.pins[at] = pin


## 동료 구출 자리 (C-259, 새 이야기): 정해진 칸에, 그 칸의 다른 핀은 이 밤만 비켜 줌. 안개 속이라도 처음부터 보임.
## list = RunState._rescue_pin_info(): [{named, name, site, title, hint, level, mult, enemies}]
func place_oath_rescues(list: Array[Dictionary]) -> void:
	var night: NightMapLogic = _n()
	night.oath_rescues = list.filter(func(info: Dictionary) -> bool: return not String(info.site) in [night.baron_site(), night.siege_site])  # 깃발 · 포위 전투가 선 자리면 이 밤은 안 놓음 (C-292)
	for info: Dictionary in night.oath_rescues:
		var at: String = String(info.site)
		night.reopen(at)
		var pin: Dictionary = make_pin("rescue", at, [])
		pin.battles = [String(info.enemies)]
		pin.level = int(info.level)
		pin.mult = info.mult
		pin.rescue_name = String(info.name)
		pin.title = "%s 구하기 · %s" % [String(info.name), String(info.title)]
		pin.oath_rescue = String(info.named)
		night.recruit_points[at] = "oath:" + String(info.named)
		night.flags[Flags.SHOWN + at] = true
		night.pins[at] = pin
		if String(info.named) == "h_kas":
			_calm_gallows_road()


## 카스의 교수대로 가는 큰길: 첫 칸만 싸우고, 둘째 칸은 비고, 바로 앞 칸은 순찰병이 두고 간 모닥불 (한 번 숨 고르기).
## 동료 둘로 길목 전투를 두세 번 치르고 닿으면 첫 자유로운 밤이 거의 패배로 끝났음. 구할 때까지 밤마다. 이야기가 선 자리는 안 건드림
const GALLOWS_FIGHT: String = "e_t1"
const GALLOWS_EMPTY: String = "e_t2"
const GALLOWS_FIRE: String = "e_t3"


func _calm_gallows_road() -> void:
	var night: NightMapLogic = _n()
	for at: String in [GALLOWS_FIGHT, GALLOWS_EMPTY, GALLOWS_FIRE]:
		var old: Dictionary = night.pins.get(at, {})
		if at in [night.baron_site(), night.siege_site] or String(old.get("kind", "")) in ["boss", "core", "base", "baron", "siege", "rescue"] or ["side", "story", "guest", "village_quest", "prep"].any(func(key: String) -> bool: return old.has(key)):
			continue
		if at == GALLOWS_FIGHT:  # 채집 · 보물 · 글이 뽑힌 밤만 도적으로 바꿈
			if String(old.get("kind", "")) in ["gather", "treasure", "event"]:
				night.pins[at] = make_pin("bandit", at, [] as Array[NightEventData])
			continue
		night.pins.erase(at)
		if at == GALLOWS_EMPTY:
			if not night.reserved.has(at):
				night.reserved.append(at)  # 옆길 · 작은 일도 이 밤은 안 놓음
			continue
		var fire: Dictionary = make_pin("breath", at, [] as Array[NightEventData])
		fire.battles = []
		fire.title = "꺼져 가는 모닥불"
		fire.road_fire = true
		night.flags[Flags.SHOWN + at] = true
		night.pins[at] = fire


## 4일 밤 모닥불 옆의 요나스 (LieThread, 새 이야기): 이 밤 나그네는 이 사람뿐. 지나는 길목이라 꼭 만나고, 하나를 골라야 지나감
func place_jonas() -> void:
	var night: NightMapLogic = _n()
	var at: String = jonas_site(night.flags, night.day, night.rules) if not night.west_only else ""
	if at == "" or night.map.site(at).is_empty() or at in [night.baron_site(), night.siege_site] or bool((night.pins.get(at, {}) as Dictionary).get("tutorial", false)) or String((night.pins.get(at, {}) as Dictionary).get("kind", "")) in ["rescue", "boss"]:
		return
	for other: String in night.pins.keys():
		if String(night.pins[other].kind) == "traveler":
			night.pins.erase(other)
	night.pins[at] = make_pin("traveler", at, [])
	night.pins[at].event = "traveler_jonas"


## 10일 준비 (C-260 · C-325): 북쪽 화약 (메인)과 옆길 둘 (늑대 거래 · 동료의 부탁)의 전투 핀. 끝낼 때까지 밤마다 그 자리에
func place_prep() -> void:
	var night: NightMapLogic = _n()
	for info: Dictionary in FinalePlan.prep_pins(night.flags):
		_place_prep_pin(info)


func _place_prep_pin(info: Dictionary) -> void:
	var night: NightMapLogic = _n()
	var at: String = String(info.site)
	if night.map.site(at).is_empty() or at in [night.baron_site(), night.siege_site] or String((night.pins.get(at, {}) as Dictionary).get("kind", "")) == "rescue":
		return
	if String(info.id) in ["powder", "love", "fear"]:  # 메인과 길의 옆길은 정해진 자리에서 (이미 지나간 칸이라도 이 밤 다시)
		night.reopen(at)
	if night.spent_site(at) or not night.site_open(at):  # 끝난 칸 · 1막 원 바깥이면 가까운 안 끝난 칸에서 (C-332)
		at = _spare_near(at)
		if at == "":
			return
	var pin: Dictionary = make_pin("rescue", at, [])
	pin.battles = [String(info.enemies)]
	pin.level = int(info.level)
	pin.mult = info.mult
	pin.title = String(info.title)
	pin.prep = String(info.id)
	pin.prep_won = String(info.won)
	night.recruit_points.erase(at)
	night.flags[Flags.SHOWN + at] = true
	night.pins[at] = pin


## 이야기 핀을 옮겨 놓을 자리: 같은 영지의 가장 가까운 안 끝난 길 칸 (비었거나 보통 핀만 선 칸). 다 끝났으면 가장 가까운 칸을 이 밤 다시 엶
func _spare_near(from: String) -> String:
	var night: NightMapLogic = _n()
	var spent: String = ""
	for at: String in night.sites_within(from, 99):
		if not night.site_open(at) or night.site_role(at) != "" or night.site_realm(at) != night.site_realm(from) or not night.site_kind(at) in ["trunk", "branch"] or night.site_reserved(at) or at in [night.baron_site(), night.siege_site] or not _plain_pin(night.pins.get(at, {})):
			continue
		if not night.spent_site(at):
			return at
		if spent == "":
			spent = at
	if spent != "":
		night.reopen(spent)
	return spent


## 이야기가 걸리지 않은 보통 핀인가 (없는 것도)
func _plain_pin(pin: Dictionary) -> bool:
	var kind: String = String(pin.get("kind", ""))
	if pin.is_empty():
		return true
	return (NightMapLogic.LANE_KINDS.has(kind) or (NightMapLogic.LANE_SPARE.has(kind) and String(pin.get("event", "")) != "traveler_jonas")) \
		and not ["title", "side", "village_quest", "lane", "guest", "prep", "oath_rescue", "story"].any(func(key: String) -> bool: return pin.has(key))


## 받은 의뢰를 할 자리가 오늘 밤 하나도 없을 때 놓을 곳: 성에서 가까운 이름 없는 자리 ("" = 없음)
func errand_site(row: Dictionary) -> String:
	var night: NightMapLogic = _n()
	var best: String = ""
	var best_cost: Array = []
	for s: Dictionary in night.map.sites:
		var at: String = String(s.id)
		var pin: Dictionary = night.pins.get(at, {})
		if not String(s.get("kind", "")) in ["trunk", "branch"] or String(s.get("role", "")) != "" or not night.ring_open(at) or not night.site_open(at) or not _plain_pin(pin) or night.site_reserved(at):
			continue
		if bool(pin.get("done", false)) or (pin.is_empty() and not night.can_place(at)):
			continue
		if String(row.kind) == "fetch" and not Array(night.site_work.gather_list(at)).any(func(entry: String) -> bool: return entry.get_slice(":", 0) == String(row.mat)):
			continue
		var wild: bool = String(row.kind) == "kill" and String((row.foes as Array)[0]).begins_with("wolf")
		var undead: bool = String(row.kind) == "kill" and not wild
		var wrong: int = 1 if (wild and night.site_realm(at) != "west") or (undead and night.site_realm(at) != "south") else 0
		var cost: Array = [wrong, absi(int(s.get("trunk_k", s.get("near_k", 0))) - 3), at]
		if best == "" or cost < best_cost:
			best = at
			best_cost = cost
	return best


## 사연 자리 (C-203 4-3): 1띠 = 그 영지 줄기 1 ~ 5칸 · 2띠 = 8 ~ 14칸의 빈 자리 하나에 전투 핀. 이기면 recruited("story:<id>")
func _place_stories(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	if night.west_only:
		return
	for info: Dictionary in night.story_pins:
		var band2: bool = int(info.get("band", 1)) >= 2
		var at: String = side_site({"realm": String(info.realm), "kind": "trunk", "kmin": 8 if band2 else 1, "kmax": 14 if band2 else 5})
		if at == "":
			continue
		var pin: Dictionary = make_pin("rescue", at, events)
		pin.battles = [String(info.enemies)]
		pin.rescue_name = String(info.name)
		pin.title = String(info.title)
		pin.dark_stage = String(info.stage)
		night.recruit_points[at] = "story:" + String(info.id)
		night.pins[at] = pin


## 서 · 늑대 무리 (C-097 짙은 숲, wolfpack_from_day부터): 서쪽 빈 자리 하나 (경계 5칸부터 바깥 14칸까지)에 움직이는 핀
func _place_wolfpack(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	if night.guide_wolf or night.day < night.rules.wolfpack_from_day or int(night.flags.get(Flags.WOLF_PEACE_UNTIL, -1)) >= night.day:
		return
	var far: Array[String] = []
	var near: Array[String] = []
	for s in night.map.sites:
		var sid: String = String(s.id)
		if String(s.get("realm", "")) != "west" or String(s.get("role", "")) != "" or not night.can_place(sid) or bool(s.get("twig_end", false)):
			continue
		if int(s.near_k) >= 5 and int(s.near_k) <= 14:
			far.append(sid)
		elif int(s.near_k) < 5:
			near.append(sid)
	var options: Array[String] = far if not far.is_empty() else near
	if options.is_empty():
		return
	var at: String = options[night.rng.randi_range(0, options.size() - 1)]
	var pin: Dictionary = make_pin("wolfpack", at, events)
	pin.moving = true
	night.pins[at] = pin


## 늑대 무리가 영주 쪽으로 한 칸 (C-097): 영주가 서쪽 칸에 도착할 때마다, 서쪽 길로만.
## 영주 자리로 들어오면 (그 자리에 다른 일이 없을 때) 덮침 = 적 선제 전투. 다른 일이 있으면 옆에서 기다림
func move_wolfpack() -> void:
	var night: NightMapLogic = _n()
	if night.site_realm(night.site) != "west":
		return
	for at: String in night.pins.keys():
		var pin: Dictionary = night.pins[at]
		if pin.kind != "wolfpack" or not bool(pin.get("moving", false)) or pin.done or int(pin.index) > 0 or at == night.site:
			continue
		var path: Array[String] = _west_path(at, night.site)
		if path.size() < 2:
			continue
		var to: String = path[1]
		if to == night.site and not night.pin_at(night.site).is_empty():
			continue
		if to != night.site and not night.pin_at(to).is_empty():
			continue
		if night.spent_site(to) or night.site_reserved(to):  # 끝난 칸엔 못 들어옴 (C-332): 그 앞에서 기다림
			continue
		night.pins.erase(at)
		pin.site = to
		night.pins[to] = pin
		if to == night.site:
			pin.enemy_first = [true]
			night.message.emit("늑대 무리가 덮쳐 왔다!")
		elif night.site_visible(to):
			night.message.emit("숲 속에서 늑대 울음이 가까워진다… (%s)" % String(night.map.site(to).name))


## 서쪽 자리끼리만 지나는 가장 짧은 길 (칸 수, 막힌 길 빼고). 못 가면 []
func _west_path(from: String, to: String) -> Array[String]:
	var night: NightMapLogic = _n()
	var came: Dictionary = {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		if cur == to:
			break
		for road in night.map.roads:
			if not night.road_open(road):
				continue
			var other: String = road.b if road.a == cur else (road.a if road.b == cur else "")
			if other == "" or came.has(other) or night.site_realm(other) != "west":
				continue
			came[other] = cur
			queue.append(other)
	var path: Array[String] = []
	if not came.has(to):
		return path
	var at: String = to
	while at != "":
		path.push_front(at)
		at = String(came[at])
	return path


func make_pin(kind: String, at: String, events: Array[NightEventData]) -> Dictionary:
	var night: NightMapLogic = _n()
	var pin: Dictionary = {"kind": kind, "site": at, "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "", "done": false}
	var z: Dictionary = night.map.zone(String(night.map.site(at).get("zone", "")))
	pin.level = night.site_level(at)
	var table: PackedStringArray = String(z.get("encounters", "")).split(";", false)
	match kind:
		"beast", "church", "patrol", "bandit", "ruin":  # 그 구역 무리 1번 (한 칸에 전투 한 번)
			if not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
		"traveler":
			pin.event = "traveler"
		"event":
			pin.event = _pick_event(events)
		"lost":
			pin.event = "lost_person"
		"grave":
			pin.event = "grave_robber"
		"trap":
			pin.event = "hunter_trap"
		"wolfpack":  # 늑대 무리 이동: 늑대 넷 (자리 레벨 +1)
			pin.battles = ["wolf|wolf|wolf|wolf"]
			pin.level = int(pin.level) + 1
		"caravan":  # 상단 행렬: 호위 1번 → 짐 (금화 · 재료 많이)
			pin.battles = ["dwarf_shield|dwarf_gunner" if night.site_realm(at) == "north" else "bandit|bandit_archer|bandit"]
		"convoy":  # 포로 호송대: 경비 1번 → 구하면 영지민 / 마시면 피
			pin.battles = ["silver_monk|priest|vigilante"]
		"wanted":
			var w: Dictionary = next_wanted()
			pin.battles = [String(w.get("group", "wolf|sigil_wolf"))]
			pin.level = int(w.get("level", pin.level))
			pin.wanted = String(w.get("id", ""))
			pin.wanted_name = String(w.get("name", ""))
			pin.gold = int(w.get("gold", 50))
		"elite":  # 강적 무리 (C-117): 그 구역 무리 · 레벨 +
			if not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
			pin.level = int(pin.level) + night.rules.elite_level_up
		"base_quest":  # 거점 의뢰: 그 구역 무리 · 레벨 +
			if not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
			pin.level = int(pin.level) + night.rules.base_quest_level_up
		"twig_good":  # 2칸 끝: 좋은 보상 50% · 지키는 적 50%
			pin.good = night.rng.randf() < night.rules.twig_good_chance
			if night.rng.randf() < night.rules.twig_guard_chance and not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
		"twig_great":  # 3칸 끝: 좋은 보상 확정 · 희귀 20% · 지키는 강적 확정
			pin.good = true
			pin.rare = night.rng.randf() < night.rules.twig_rare_chance
			if not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
			pin.level = int(pin.level) + night.rules.elite_level_up
		"depot":  # 보급 창고
			pin.battles = [table[0] if not table.is_empty() else "dwarf_shield|dwarf_gunner"]
		"workshop":  # 공방 습격 (정예, 무리는 임시)
			pin.battles = [NightMapLogic.WORKSHOP_GROUP]
			pin.level = int(pin.level) + 1
		"baron":  # 남작군 ⚑ (C-134): 그 구역 무리 2웨이브 · 자리 레벨 +1
			for i in 2 if not table.is_empty() else 0:
				(pin.battles as Array).append(table[night.rng.randi_range(0, table.size() - 1)])
			if (pin.battles as Array).is_empty():
				pin.battles = ["road_patrol|road_patrol", "road_patrol|road_patrol|road_patrol"]
			pin.level = int(pin.level) + 1
			pin.title = "남작군 ⚑"
		"siege":  # 포위된 거점 (보복, C-119: 그 영지 군대): 2웨이브
			var army: Array = ((night.map.finale as Dictionary).get(night.site_realm(at), {}) as Dictionary).get("battles", [])
			pin.battles = army.slice(0, 2) if army.size() >= 2 else ["dwarf_shield|dwarf_gunner|dwarf_shield", "dwarf_shield|dwarf_shield|turret"]
			pin.level = int(pin.level) + 1
		"clue":  # 흔적 (C-119): 절반은 지키는 적, 아니면 살피기
			if night.rng.randf() < night.rules.clue_guard_chance and not table.is_empty():
				pin.battles = [table[night.rng.randi_range(0, table.size() - 1)]]
		"core":  # 핵심부 결전 (C-119): 성벽 → 안뜰 → 영주
			var fin: Dictionary = night.map.finale.get(night.site_realm(at), {})
			pin.battles = (fin.get("battles", []) as Array).duplicate()
			pin.level = int(fin.get("level", pin.level))
			pin.title = "%s — 결전" % String(fin.get("lord", "영주"))
			if night.site_realm(at) == NightMapLogic.ACT1_FINALE_REALM:  # 새 이야기의 결전 (C-260)
				pin.battles = FinalePlan.finale_battles(night.flags)
				pin.level = BaronRules.kept().finale_level
	return pin


## 특별 핀 1~2개 (C-053 ④): 피의 샘 · 떠돌이 행상 · 길 잃은 사람 · 도굴꾼 · 함정 숲길 · 상단 행렬 · 포로 호송대 · 늑대 무리 · 현상수배 · 달빛 제단
func _place_specials(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	var options: Array[String] = []
	for kind in NightMapLogic.SPECIAL_KINDS:
		if kind == "wolfpack":  # 늑대 무리는 서쪽 규칙이 따로 놓음 (C-097 _place_wolfpack)
			continue
		if kind == "wanted" and next_wanted().is_empty():
			continue
		if _pick_site(kind, true) != "":
			options.append(kind)
	_shuffle(options)
	for kind in options.slice(0, night.rng.randi_range(night.rules.special_min, night.rules.special_max)):
		var at: String = _pick_site(kind)
		if at != "":
			if kind == "wanted":
				night.reopen(at)
			night.pins[at] = make_pin(kind, at, events)


## 드워프 핀 (C-053 ⑤): 드워프 장소 (정찰 · 보급 창고 · 공방)는 한 번씩 (C-332). 마을 핀은 _place_bases가 놓음
func _place_frontier(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for s in night.map.sites:
		var at: String = String(s.id)
		if night.pins.has(at):
			continue
		for kind in NightMapLogic.DWARF_KINDS:
			if night.map.pin_kinds(at).has(kind) and night.can_place(at):
				night.pins[at] = make_pin(kind, at, events)
				break


## 마을 의뢰 (C-112 ⑥): 그 자리에 전투 핀 (자리 레벨 +1), 이기면 그 마을 호감 +rules.favor_quest
func place_village_quest(data: VillageData) -> void:
	var night: NightMapLogic = _n()
	var at: String = String(data.quest.site)
	night.reopen(at)
	var pin: Dictionary = make_pin(String(data.quest.kind), at, [])
	pin.battles = [String(data.quest.group)]
	pin.level = int(pin.level) + 1
	pin.title = String(data.quest.get("title", "의뢰"))
	pin.village_quest = data.id
	if data.quest.has("choices"):  # 도착해서 고르는 부탁 (C-322)
		pin.kind = "village_task"
	night.pins[at] = pin
	night.flags[Flags.QUEST_DAY + data.id] = night.day
	night.changed.emit()


## 아직 안 잡은 현상수배 정예 중 지도에 자리가 있는 첫 번째 (C-085: 자리마다)
func next_wanted() -> Dictionary:
	var night: NightMapLogic = _n()
	for w: Dictionary in NightMapLogic.WANTED:
		if not night.flags.has(Flags.WANTED + String(w.id)) and _wanted_site(String(w.id)) != "":
			return w
	return {}


## 그 현상수배 정예가 나오는 자리 (자리의 wanted)
func _wanted_site(wanted_id: String) -> String:
	var night: NightMapLogic = _n()
	for s in night.map.sites:
		if String(s.get("wanted", "")) == wanted_id and night.site_open(String(s.id)):
			return String(s.id)
	return ""


## 드워프 의뢰 핀 (호감 30↑, 한 번 · C-141, 런이 favor_quest_open으로 정함): 깊은 갱도에 정예 광물 짐승
func place_dwarf_quest(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	var at: String = night.rules.favor_quest_site
	if not night.favor_quest_open or not night.site_open(at):
		return
	night.reopen(at)
	var pin: Dictionary = make_pin("dwarf_quest", at, events)
	pin.battles = [night.rules.favor_quest_group]
	pin.level = int(pin.level) + 1
	pin.title = String(night.village_data("dwarf_village").quest.title)
	night.pins[at] = pin


## 강한 몹 (경계 강적 · 문지기)과 핵심부를 밤마다 놓음 (C-119): 쓰러뜨릴 때까지 늘 지도에 있고 날짜 마감이 없음
func _place_strong(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for site_id: String in night.map.strong:
		if night.flags.has(Flags.SLAIN + site_id) or not night.site_open(site_id):
			continue
		var st: Dictionary = night.map.strong[site_id]
		var pin: Dictionary = make_pin("boss", site_id, events)
		pin.battles = [String(st.group)]
		pin.level = int(st.level) if site_id != BaronRules.kept().varg_site else BaronRules.kept().varg_level
		pin.title = String(st.name)
		if night.west_only and site_id == NightMapLogic.FANG_SITE:  # 서장 전투 4 (C-143): 큰 예고 바 · 꼭두각시 · HP 카드 · 갈증
			pin.lessons = [4]
			if st.has("tmult"):  # 서장 적 배율 (C-146)
				pin.tmult = (st.tmult as Array).duplicate()
		night.pins[site_id] = pin
	if night.flags.has(Flags.ACT_WON):
		return
	for site_id in night.map.sites_by_role("core"):
		if night.map.finale.has(night.site_realm(site_id)) and night.site_open(site_id):
			night.pins[site_id] = make_pin("core", site_id, events)


## 흔적 핀: 영지마다 아직 못 찾은 흔적 자리 (role clue1~3, 잔가지 끝)에. 문지기를 쓰러뜨린 영지는 그만
func _place_clues(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	if night.ringed:  # 문지기는 1막 원 바깥: 흔적은 2막 몫 (바르그는 흔적 없이 내려옴)
		return
	for realm: String in NightMapData.REALMS:
		if night.gate_cleared(realm):
			continue
		for i in range(1, night.rules.clue_need + 1):
			if night.flags.has(Flags.CLUE + "%s:%d" % [realm, i]):
				continue
			for at in night.map.sites_by_role("clue%d" % i, realm):
				if night.pins.has(at):
					continue
				var pin: Dictionary = make_pin("clue", at, events)
				pin.clue = i
				night.pins[at] = pin


## 서장의 고정 핀 목록. 새 이야기 (C-320)는 서 4칸이 브란 구출 (1일 밤), 그 밤 귀환 뒤의 밤부터는 북쪽 산길 (북 3칸)이 하겐 구출 (낮 준비가 덜 됐어도).
## 하겐을 이미 구한 전 저장 (C-228 ~ C-309)은 길목 (서 3칸)에 늑대 넷
func first_night_entries() -> Array:
	var night: NightMapLogic = _n()
	var list: Array = night.map.tutorial.get(1, [])
	list = list.map(func(entry: Dictionary) -> Dictionary:
		return entry if String(entry.site) != NightMapLogic.BREATH_SITE else _rescue_entry("h_brann", {"tclue": 3}))
	if night.flags.has(NightMapLogic.READY_FLAG) or night.flags.has(NightMapLogic.PACK_OPEN_FLAG):
		list.append(_rescue_entry("h_bram", {"ostep": NightMapLogic.PACK_STEP}) if night.bram_id == "" or night.flags.has(Flags.OPENING + NightMapLogic.PACK_STEP) else
			{"site": NightMapLogic.PACK_SITE, "kind": "beast", "battles": [NightMapLogic.PACK_FOES], "level": 1, "lessons": [6], "ostep": NightMapLogic.PACK_STEP, "title": "길목의 무리"})
	return list


## 서장의 구출 핀 (C-320): 뒤의 구출 (place_oath_rescues)과 같은 모양
func _rescue_entry(named: String, extra: Dictionary) -> Dictionary:
	var info: Dictionary = RescueData.of(named).pin_info()
	var entry: Dictionary = {"site": info.site, "kind": "rescue", "battles": [info.enemies], "level": info.level, "mult": info.mult,
		"title": "%s 구하기 · %s" % [info.name, info.title], "rescue_name": info.name, "oath_rescue": named}
	entry.merge(extra)
	return entry


## 이 밤의 고정 핀 (C-139 서장): 1밤 고정 핀 중 아직 안 끝낸 것이 있으면 그것부터 다시 (시간이 모자란 밤 · 쉰 밤 뒤), 없으면 그 튜토리얼 밤 것
func _tutorial_entries(tut: int) -> Array:
	var night: NightMapLogic = _n()
	if night.map.tutorial.has(tut) or night.west_only:
		var missing: Array = []
		for entry: Dictionary in first_night_entries():
			if not night.tutorial_entry_done(entry):
				missing.append(entry)
		if not missing.is_empty() or tut == 1:  # 끝낸 칸엔 고정 핀을 다시 놓지 않음 (C-146)
			return missing
	return night.map.tutorial.get(tut, [])


## 서장 (C-139 · C-146): 서 줄기 1~5칸의 고정 핀 · 송곳니 · 숨 고르기만 남김 (무작위 핀 없음, 성 칸은 그대로). 구출 뒤 송곳니 전 밤엔 서 4칸에 숨 고르기 자리 (C-143)
func _west_only_pins(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	if not night.west_only:
		return
	if night.flags.has(Flags.CLUE + "west_tutorial:3") and not night.fang_too_early() and not night.flags.has(Flags.SLAIN + NightMapLogic.FANG_SITE) and not (night.pins.get(NightMapLogic.BREATH_SITE, {}) as Dictionary).has("tclue"):
		night.pins[NightMapLogic.BREATH_SITE] = night.breath_pin(events)
	for at: String in night.pins.keys():
		if night.site_kind(at) == "castle":
			continue
		var pin: Dictionary = night.pins[at]
		var fixed: bool = at == NightMapLogic.FANG_SITE or String(pin.get("kind", "")) == "breath" or pin.has("tutorial")
		if not night.prologue_site(at) or not fixed:
			night.pins.erase(at)


## 6일 밤 「수상한 상자」 (C-137): 동쪽 큰길 어귀 (3칸까지)의 갈래길 · 오솔길 가운데 성에서 가장 가까운 빈 자리. 다 찼으면 성 둘레 1~2칸 잔가지 끝.
## 동쪽 먼저인 까닭: 5일 검문소 대장 · 남은 카스 · 포탈 잇기가 모두 동쪽이라 밤길이 안 엇갈림
func _place_trap_box(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	var best: String = ""
	var best_score: float = INF
	var home: Vector2 = night.map.site("castle").get("pos", Vector2.ZERO)
	for s in night.map.sites:
		var at: String = String(s.id)
		var k: int = int(s.get("near_k", 99))
		var east: bool = String(s.get("realm", "")) == "east" and k <= 3 and String(s.get("kind", "")) in ["branch", "twig"]
		if k < 1 or not (east or (k <= 2 and bool(s.get("twig_end", false)))) or night.pins.has(at) or night.reserved.has(at) or not night.road_reachable(at):
			continue
		var score: float = (0.0 if east else 10.0) + home.distance_to(s.pos)
		if score < best_score:
			best_score = score
			best = at
	if best == "":
		return
	var pin: Dictionary = make_pin("trap_box", best, events)
	pin.title = "수상한 상자"
	night.pins[best] = pin


## ⚔ 조우 하나 (50%) + 진행 중인 서브의 다음 단계 자리
func _place_side_pins(events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	if night.west_only:
		return
	var meet: Array[String] = []
	for id: String in NightMapLogic.SIDE_MEET:
		var s: Dictionary = night.side_of(id)
		var cfg: Dictionary = NightMapLogic.SIDE_MEET[id]
		if TerritoryRules.act_off(id) or String(s.get("status", "")) != "" or int(s.get("passes", 0)) >= 2 or night.day < int(cfg.day):
			continue
		if bool(cfg.get("baron", false)) and (night.baron.is_empty() or bool(night.baron.get("gone", false))):
			continue
		if night.site_work.event(id) == null:
			continue
		meet.append(id)
	if not meet.is_empty() and night.rng.randf() < NightMapLogic.SIDE_MEET_CHANCE:
		var id: String = meet[night.rng.randi_range(0, meet.size() - 1)]
		var at: String = side_site(NightMapLogic.SIDE_MEET[id], true)
		if at != "":
			var pin: Dictionary = make_pin("side", at, events)
			pin.event = id
			pin.side = id
			pin.title = night.site_work.event(id).display_name
			night.pins[at] = pin
	for id: String in NightMapLogic.SIDE_FIGHTS:
		var cfg: Dictionary = NightMapLogic.SIDE_FIGHTS[id]
		if not night.side_active(id, int(cfg.step)):
			continue
		var at: String = side_site(cfg)
		if at == "":
			continue
		var pin: Dictionary = make_pin("side_fight", at, events)
		pin.battles = [String(cfg.group)]
		pin.level = night.site_level(at)
		pin.title = String(cfg.title)
		pin.story = String(cfg.story)
		pin.fight_label = String(cfg.label)
		pin.side = id
		pin.sstep = int(cfg.step)
		night.pins[at] = pin
	if night.side_active(NightMapLogic.SIDE_OUTRIDER, 0):  # 척후 흔적: 밤마다 아직 흔적이 없는 영지 잔가지 끝 하나
		var found: Array = night.side_of(NightMapLogic.SIDE_OUTRIDER).get("clue_realms", [])
		var realms: Array = NightMapData.REALMS.keys().filter(func(r: String) -> bool: return not found.has(r) and not night.flags.has(Flags.SIDE + "%s:clue:%s" % [NightMapLogic.SIDE_OUTRIDER, r]))
		_shuffle(realms)
		for realm: String in realms:
			var at: String = side_site({"realm": realm, "kind": "twig", "kmin": 1, "kmax": 23})
			if at != "":
				var pin: Dictionary = make_pin("side", at, events)
				pin.side = NightMapLogic.SIDE_OUTRIDER
				pin.sstep = 0
				pin.side_clue = realm
				pin.title = "척후의 흔적"
				night.pins[at] = pin
				break


## 조건에 맞는 빈 자리 하나 (무작위). kind twig = 잔가지 끝.
## 끝난 칸 · 비워 둔 칸 (can_place)에는 안 놓음. 그 범위가 다 끝났으면 그 영지의 안 끝난 길 칸 아무 데나 (C-332). fresh_only = 그 범위만
func side_site(cfg: Dictionary, fresh_only: bool = false) -> String:
	var night: NightMapLogic = _n()
	var list: Array[String] = []
	for s in night.map.sites:
		var at: String = String(s.id)
		if night.pins.has(at) or String(s.get("role", "")) != "" or not night.site_open(at) or at == night.castle():
			continue
		if String(cfg.realm) != "" and String(s.get("realm", "")) != String(cfg.realm):
			continue
		var kind: String = String(s.get("kind", ""))
		if String(cfg.kind) == "twig":
			if not bool(s.get("twig_end", false)):
				continue
		elif String(cfg.kind) == "any":
			if not kind in ["trunk", "branch"]:
				continue
		elif kind != String(cfg.kind):
			continue
		var k: int = int(s.get("trunk_k", 0)) if kind == "trunk" else int(s.get("near_k", 0))
		if k < int(cfg.kmin) or k > int(cfg.kmax):
			continue
		if night.can_place(at):
			list.append(at)
	if list.is_empty() and not fresh_only and String(cfg.kind) != "any":
		return side_site({"realm": cfg.realm, "kind": "any", "kmin": 0, "kmax": 99}, true)
	if list.is_empty():
		return ""
	list.sort()
	return list[night.rng.randi_range(0, list.size() - 1)]


## 드워프 교역 마을: 광부의 몫 (C-141 3-3 광부의 지도 3단계)
func side_miner_due() -> bool:
	var night: NightMapLogic = _n()
	return night.site == NightMapLogic.DWARF_VILLAGE_SITE and (night.side_active(NightMapLogic.SIDE_MINER, 2) or (night.side_active(NightMapLogic.SIDE_MINER, 1) and night.flags.has(Flags.SIDE + "%s:s1" % NightMapLogic.SIDE_MINER))) and not night.flags.has(Flags.SIDE + "%s:share" % NightMapLogic.SIDE_MINER)


func side_miner(give: bool) -> String:
	var night: NightMapLogic = _n()
	night.reveal_hidden("forgotten_forge", "지도 조각 뒷면에 무너진 갱도 벽이 그려져 있다.")  # 광부의 지도 (C-176)
	night.flags[Flags.SIDE + "%s:share" % NightMapLogic.SIDE_MINER] = "give" if give else "keep"
	if give:
		night.site_work.add_loot("steel", night.rules.side_miner_give_steel)
		night.site_work.add_loot("rune_stone", night.rules.side_miner_give_rune)
		night.add_favor(night.rules.side_miner_favor, "광부의 몫")
		return "광부의 동생이 지도 조각을 쥐고 오래 울었다. (강철 +%d · 룬 돌 +%d · 드워프 호감 +%d)" % [night.rules.side_miner_give_steel, night.rules.side_miner_give_rune, night.rules.side_miner_favor]
	night.site_work.add_loot("steel", night.rules.side_miner_keep_steel)
	night.site_work.add_loot("rune_stone", night.rules.side_miner_keep_rune)
	return "몫은 다 챙겼다. 동생은 끝내 형의 소식을 듣지 못한다. (강철 +%d · 룬 돌 +%d)" % [night.rules.side_miner_keep_steel, night.rules.side_miner_keep_rune]


## 북 · 경보 (C-097): 드워프 칸 전투마다 +1. alarm_max가 되면 그 밤 남은 북쪽 핀 적 +alarm_level_up · 드워프 순찰대 핀 하나 (영주와 가장 가까운 빈 북쪽 자리)
func sound_alarm() -> void:
	var night: NightMapLogic = _n()
	if night.alarm >= night.rules.alarm_max:
		return
	night.alarm += 1
	if night.alarm < night.rules.alarm_max:
		night.message.emit("🔔 드워프 종이 울린다 (경보 %d/%d)" % [night.alarm, night.rules.alarm_max])
		return
	for at: String in night.pins:
		var pin: Dictionary = night.pins[at]
		if night.site_realm(at) == "north" and not pin.done and night.is_battle_pin(pin):
			pin.level = int(pin.level) + night.rules.alarm_level_up
	var best: String = ""
	var best_m: int = -1
	for s in night.map.sites:
		var at: String = String(s.id)
		if night.site_realm(at) != "north" or String(s.get("role", "")) != "" or at == night.site or not night.can_place(at):
			continue
		var m: int = int(night.route(night.site, at).minutes)
		if m >= 0 and (best_m < 0 or m < best_m):
			best = at
			best_m = m
	if best != "":
		var no_events: Array[NightEventData] = []
		var patrol: Dictionary = make_pin("patrol", best, no_events)
		patrol.battles = [night.rules.alarm_patrol]
		patrol.level = night.site_level(best) + night.rules.alarm_level_up
		patrol.title = "드워프 순찰대"
		night.pins[best] = patrol
	night.message.emit("🔔🔔🔔 경보! 드워프들이 깨어났다 — 남은 북쪽 적 +%d레벨%s" % [night.rules.alarm_level_up, " · 순찰대가 %s에" % String(night.map.site(best).name) if best != "" else ""])


## 상단 행렬 (C-053 ④): 영주가 움직일 때마다 길 하나만큼 옮겨 감 (앞질러 가서 기다리면 기습)
func move_caravans() -> void:
	var night: NightMapLogic = _n()
	for at: String in night.pins.keys():
		var pin: Dictionary = night.pins[at]
		if pin.kind != "caravan" or pin.done or int(pin.index) > 0 or at == night.site:
			continue
		var nexts: Array[String] = []
		for road in night.map.roads:
			var other: String = road.b if road.a == at else (road.a if road.b == at else "")
			if other != "" and other != night.site and night.site_open(other) and not night.pins.has(other) and String(night.map.site(other).get("role", "")) == "":
				nexts.append(other)
		if nexts.is_empty():
			continue
		var to: String = nexts[night.rng.randi_range(0, nexts.size() - 1)]
		night.pins.erase(at)
		pin.site = to
		pin.ahead = false
		night.pins[to] = pin
		if night.travel_minutes(to) >= 0 and night.site != to:
			for road in night.map.roads:  # 영주가 있는 자리 바로 옆으로 오면 「앞질렀다」 → 기다리면 기습
				if (road.a == night.site and road.b == to) or (road.b == night.site and road.a == to):
					pin.ahead = true


## 전투 핀 종류 하나: 그 종류를 놓을 빈 자리가 있고 같은 종류가 최대 수 미만인 것 중에서
## 의심 감시 · 수배 (C-057): 교회 핀이 없으면 하나 놓고, 수배면 순찰대로
func _church_watch() -> void:
	var night: NightMapLogic = _n()
	if night.suspicion_stage < 2:
		return
	if _count_kind("church") == 0:
		var at: String = _pick_site("church")
		if at == "":
			return
		var no_events: Array[NightEventData] = []
		night.pins[at] = make_pin("church", at, no_events)
	if night.suspicion_stage >= 3:
		for pin: Dictionary in night.pins.values():
			if pin.kind == "church" and not pin.get("patrol", false):
				pin.patrol = true
				pin.level = int(pin.level) + 2
				if (pin.battles as Array).is_empty():
					pin.battles = ["priest|silver_monk"]
				break


## 수도원의 종 (C-161): 교회 핀 하나를 더 놓고 순찰대로 (레벨 +2)
func _bell_patrol() -> void:
	var night: NightMapLogic = _n()
	var at: String = _pick_site("church")
	if at == "":
		return
	var no_events: Array[NightEventData] = []
	var pin: Dictionary = make_pin("church", at, no_events)
	pin.patrol = true
	pin.bell = true
	pin.level = int(pin.level) + 2
	if (pin.battles as Array).is_empty():
		pin.battles = ["priest|silver_monk"]
	night.pins[at] = pin


func _count_kind(kind: String) -> int:
	var night: NightMapLogic = _n()
	return night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == kind).size()


## 핀을 놓을 자리: 열린 빈 자리 중 그 종류를 받는 곳. 그 자리에 자주 나오는 종류(목록 첫 번째)면 가중치 ↑ (C-049 답)
func _pick_site(kind: String, dry_run: bool = false) -> String:
	var night: NightMapLogic = _n()
	if not dry_run and _count_kind(kind) >= night.rules.same_kind_max:
		return ""
	var candidates: Array[String] = []
	var weights: Array[int] = []
	for s in night.map.sites:
		if night.pins.has(s.id) or String(s.get("role", "")) != "" or not night.site_open(s.id):
			continue
		var kinds: PackedStringArray = night.map.pin_kinds(s.id)
		if not kinds.has(kind):
			continue
		if kind == "wanted" and String(s.get("wanted", "")) != String(next_wanted().get("id", "-")):  # 현상수배는 그 정예의 자리에만
			continue
		if kind != "wanted" and not night.can_place(String(s.id)):  # 끝난 칸 (C-306 · C-323) · 비워 둔 칸 (C-332). 현상수배 자리는 잡을 때까지 비워 둠
			continue
		candidates.append(s.id)
		weights.append(night.rules.favored_weight if kinds[0] == kind else 1)
	if candidates.is_empty():
		return ""
	if dry_run:
		return candidates[0]
	var total: int = 0
	for w in weights:
		total += w
	var roll: int = night.rng.randi_range(1, total)
	for i in candidates.size():
		roll -= weights[i]
		if roll <= 0:
			return candidates[i]
	return candidates[-1]


## 글 이벤트 하나 (가중치). 이 밤에 아직 안 쓴 글 먼저, 다 썼으면 가장 덜 쓴 글 (지도가 커서 글 수보다 글 이벤트 칸이 많음, C-117)
func _pick_event(events: Array[NightEventData]) -> String:
	var night: NightMapLogic = _n()
	var used: Dictionary = {}
	for p: Dictionary in night.pins.values():
		if String(p.event) != "":
			used[p.event] = int(used.get(p.event, 0)) + 1
	var options: Array[NightEventData] = []
	var least: int = -1
	for ev in events:
		if ev.condition == "traveler" or ev.weight <= 0:
			continue
		var n: int = int(used.get(ev.id, 0))
		if least < 0 or n < least:
			least = n
			options.clear()
		if n == least:
			options.append(ev)
	if options.is_empty():
		return ""
	var total: int = 0
	for ev in options:
		total += ev.weight
	var roll: int = night.rng.randi_range(1, total)
	for ev in options:
		roll -= ev.weight
		if roll <= 0:
			return ev.id
	return options[-1].id


func _shuffle(list: Array) -> void:
	var night: NightMapLogic = _n()
	for i in range(list.size() - 1, 0, -1):
		var j: int = night.rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


## 거점 의뢰를 놓을 자리: 거점에서 가까운 안 끝난 보통 자리 (전투 핀이 없는 곳 먼저, C-332). 없으면 ""
func base_quest_site(base: String) -> String:
	var night: NightMapLogic = _n()
	var target: String = ""
	for at in night.sites_within(base, 99):
		if at != night.site and night.site_open(at) and night.site_role(at) == "" and not bool(night.map.site(at).get("twig_end", false)) and night.site_realm(at) != "" and not night.spent_site(at) and not night.site_reserved(at):
			if target == "":
				target = at
			if night.pin_at(at).is_empty() or not night.is_battle_pin(night.pin_at(at)):
				return at
	return target


## 거점 의뢰 (C-117): 거점에서 두 칸 안의 보통 자리 하나에 의뢰 핀 (그 구역 무리 · 레벨 +). 이기면 그 거점의 포탈을 이을 수 있음
func place_base_quest(pin: Dictionary, group: String = "") -> String:
	var night: NightMapLogic = _n()
	var target: String = base_quest_site(night.site)
	if target == "":
		return "지금은 부탁할 일이 없다고 한다."
	var quest: Dictionary = make_pin("base_quest", target, [])
	quest.title = "거점 의뢰 · %s" % String(night.map.site(night.site).name)
	quest.base = night.site
	if group != "":  # 정해진 적 (C-322 세곡 수레)
		quest.battles = [group]
	night.pins[target] = quest
	night.flags[Flags.SHOWN + target] = true
	pin.quest_taken = true
	var ask: String = String(SmallVillageData.of(night.site).get("ask", "골칫거리가 있소. 치워 주면 문을 열어 드리지."))
	return "「%s」 (%s)" % [ask, String(night.map.site(target).name)]


## 그레이 길잡이 (C-176): 파티에 있으면 지금 자리 바로 옆의 숨은 칸이 드러남
func guide_hidden() -> void:
	var night: NightMapLogic = _n()
	if not night.in_party(NightMapLogic.HIDDEN_GUIDE):
		return
	for near in night.neighbor_list(night.site):
		var id: String = night.hidden_id_of(String(near))
		if id != "" and not night.hidden_known(id) and not (NightMapLogic.HIDDEN[id] as Dictionary).has("core"):
			night.reveal_hidden(id, "그레이가 코를 킁킁거린다. 「…이쪽. 바위 너머에 길이 있어.」")


## 밤 시작: 단서를 얻은 · 안 깬 숨은 자리마다 지키는 무리 핀
func _place_hidden(_events: Array[NightEventData]) -> void:
	var night: NightMapLogic = _n()
	for id: String in NightMapLogic.HIDDEN:
		if night.hidden_known(id) and not night.flags.has(Flags.CLEARED + id) and night.site_open(String(NightMapLogic.HIDDEN[id].site)):
			place_hidden_pin(id)


## 숨은 칸에 지키는 무리 핀 (자리 레벨 +2, 1막 동안 깰 때까지 밤마다)
func place_hidden_pin(id: String) -> void:
	var night: NightMapLogic = _n()
	var h: Dictionary = NightMapLogic.HIDDEN[id]
	var at: String = String(h.site)
	if night.flags.has(Flags.CLEARED + id) or (night.pins.has(at) and not bool((night.pins[at] as Dictionary).get("done", false))):
		return
	var pin: Dictionary = make_pin("ruin", at, [])
	pin.battles = (h.battles as Array).duplicate()
	pin.level = night.site_level(at) + NightMapLogic.HIDDEN_LEVEL_UP
	pin.title = String(h.get("title", h.name))
	pin.hidden_reward = id
	night.pins[at] = pin


## 이 밤 요나스가 앉아 있는 자리 ("" = 없음). 4일 밤 못 만나면 5 · 6일 밤에도 나가는 길목에
static func jonas_site(flags: Dictionary, night_day: int, rules: FieldRules) -> String:
	return "" if flags.has(Flags.JONAS) else String(rules.jonas_sites.get(night_day, ""))
