extends "res://tests/support/nightmap_test.gd"
## 핀 놓기 · 이벤트 · 보상 · 재료


func _tests() -> void:
	ActGoods.off = true  # 2막 재료 표까지 봄 (1막 바꿈은 test_day_flow)
	_run("C-117 핀 놓기: 자리 종류마다 비율 · 줄 · 글 이벤트 한 번 · 나그네", _test_random_pins)
	_run("자리마다 자주 나오는 종류", _test_favored)
	_run("보스 핀 · 리라 감독", _test_boss_pin)
	_run("C-117 잔가지 끝: 등급 고정 핀 · 좋은 보상은 1막에 한 번 · 숨은 자리 소문", _test_twig_ends)
	_run("C-176 숨은 자리 6: 띠마다 고정 · 단서 · 여는 조건 · 일지", _test_hidden_sites)
	_run("C-110 빈 칸 작은 일 · [지나간다]", _test_small_events)
	_run("C-323 이긴 사냥터도 1막 내내 끝 (예외 핀 · 옛 저장)", _test_won_hunts)
	_run("C-306 보상을 받은 칸은 1막 내내 끝 (회색 · 새 핀 · 작은 일 없음 · 지나갈 수는 있음)", _test_spent_sites)
	_run("C-112 ②: 마법 재료를 밤에 얻는 곳", _test_magic_loot)
	_run("C-154: 연구 재료 (영지마다 하나 · 잔가지 · 강한 몹 · 갱도 · 교차 마을 없음)", _test_research_loot)
	_run("C-318: 재료를 얻는 칸 (연구 창에서 연 지도)", _test_material_sites)
	_run("C-169: 재료 길잡이 (방향 글자 · 핀 창 마법 재료)", _test_material_hints)
	_run("C-172: 출처 없는 재료 4개 (잔불의 핵 · 화약 · 금니 조각 · 강화석)", _test_missing_drops)
	_run("털기 위험 (C-118): 레벨 누적 · 정예 · 보상 배율 · 지면 다 잃음", _test_loot_more)
	_run("밤의 전리품 맞추기 (C-129): 금색 보장 · 7승 / 1~3승 · 문지기 두 번 · 6번째 칸", _test_spoils_fit)
	_run("글 이벤트 · 나그네", _test_events)
	_run("글 이벤트 데이터 (CSV → tres)", _test_event_data)
	_run("밤 피 1/3 (C-321, 기본값): 전투 · 나그네 · 글 이벤트의 피 · 밤 전체로 반올림 · 내는 피는 영지 피에서", _test_night_blood_third)


func _test_random_pins() -> void:
	var cats: Dictionary = {"trunk": {}, "branch": {}, "twig": {}}
	var long_runs: int = 0
	var placed: int = 0
	for seed in [1, 2, 3, 4, 5, 6]:
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.pins_maker.place_pins()
		_check(_all_filled(night), "씨앗 %d: 보통 자리 전부에 핀 (%d곳)" % [seed, night.pins.size()])
		var used_events: Array[String] = []
		var bad: Array[String] = []
		for at: String in night.pins.keys():
			var pin: Dictionary = night.pins[at]
			var s: Dictionary = night.map.site(at)
			var kind: String = String(pin.kind)
			var cat: String = night.pins_maker._pin_category(kind)
			if cat != "special" and String(s.role) == "" and not bool(s.twig_end) and night.FILL_KINDS[cat].has(kind):
				if not night.map.pin_kinds(at).has(kind):
					bad.append("%s에 %s" % [at, kind])
				var by: Dictionary = cats[String(s.kind)]
				by[cat] = int(by.get(cat, 0)) + 1
				placed += 1
				night.pins.erase(at)  # 자기를 빼고 다시 재면 = 이 칸을 놓을 때의 줄 길이
				if not night.pins_maker._run_ok(at, cat):
					long_runs += 1
				night.pins[at] = pin
			if kind == "event":
				used_events.append(String(pin.event))
		var per_event: Dictionary = {}
		for ev_id in used_events:
			per_event[ev_id] = int(per_event.get(ev_id, 0)) + 1
		_check(bad.is_empty() and per_event.size() >= 5 and int(per_event.values().max()) - int(per_event.values().min()) <= 2, "씨앗 %d: 자리가 받는 종류만 · 글 이벤트는 고르게 돌아가며 %s %s" % [seed, bad.slice(0, 3), per_event.values()])
		_check(night.pins.values().filter(func(p: Dictionary) -> bool: return p.kind == "traveler").size() <= 1, "씨앗 %d: 나그네는 밤에 한 명까지" % seed)
	for kind: String in cats:
		var probe: NightMapLogic = _night(6)
		var ratio: Dictionary = probe.pins_maker.fill_ratio(kind)
		var total: int = 0
		for n: int in (cats[kind] as Dictionary).values():
			total += n
		var parts: PackedStringArray = []
		var ok: bool = true
		for cat: String in ratio:
			var got: float = 100.0 * int((cats[kind] as Dictionary).get(cat, 0)) / maxi(total, 1)
			parts.append("%s %.0f%% (표 %d)" % [cat, got, int(ratio[cat])])
			ok = ok and absf(got - float(ratio[cat])) <= 5.0
		_check(ok, "%s 비율이 표와 ±5%%p: %s" % [kind, ", ".join(parts)])
	_check(not (cats.twig as Dictionary).has("treasure") and not (cats.twig as Dictionary).has("elite") and not (cats.branch as Dictionary).has("elite"), "잔가지 가운데엔 보물 · 강적 없음, 강적은 줄기에만")
	_check(long_runs * 100 <= placed * 3, "같은 묶음이 길로 2칸 (전투는 3칸) 넘게 이어지지 않음 (어긋난 칸 %d / %d)" % [long_runs, placed])
	var travelers: int = 0
	for seed in range(20):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.pins_maker.place_pins()
		travelers += 1 if night.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler") else 0
	_check(travelers > 4 and travelers <= 20, "나그네: 글 이벤트 몫 안에서 (%d/20)" % travelers)
	var early: NightMapLogic = _night(3)
	early.pins_maker.place_pins()
	_check(not early.pins.values().any(func(p: Dictionary) -> bool: return p.kind == "traveler" and not early.map.tutorial.get(3, []).any(func(e: Dictionary) -> bool: return String(e.site) == String(p.site))), "나그네는 4일부터 (3일 밤엔 고정 핀의 나그네만)")


func _test_favored() -> void:
	var on_first: int = 0
	var total: int = 0
	var first_sites: int = 0
	var gather_sites: int = 0
	for seed in range(8):
		var night: NightMapLogic = _night(6)
		night.rng.seed = seed
		night.pins_maker.place_pins()
		for at: String in night.pins:
			if night.pins[at].kind == "gather":
				total += 1
				on_first += 1 if night.map.pin_kinds(at)[0] == "gather" else 0
	for s in (load(MAP) as NightMapData).sites:
		var kinds: PackedStringArray = String(s.pins).split("|", false)
		if kinds.has("gather"):
			gather_sites += 1
			first_sites += 1 if kinds[0] == "gather" else 0
	_check(float(on_first) / maxi(total, 1) > float(first_sites) / gather_sites + 0.15, "채집 핀은 채집이 첫 종류인 자리에 더 자주 (%d/%d, 그런 자리는 %d/%d)" % [on_first, total, first_sites, gather_sites])


func _test_boss_pin() -> void:
	var full: NightMapLogic = _night(10)
	full.pins_maker.place_pins()
	_check(full.pins.has("w_t5") and full.pins.w_t5.kind == "boss" and full.pins.w_t5.battles == ["ash_fang"], "강한 몹은 밤마다 (C-119): 서 경계 강적 자리 (5칸)에 잿빛 송곳니")
	_check(_all_filled(full) and full.fight.danger(full.pins.w_t5) >= 1, "보스 + 나머지 자리 전부, 보스는 해골 1 이상 (C-265)")
	var base: Dictionary = _night(9).pins_maker.fill_ratio("trunk")
	var lira: NightMapLogic = _night(9)
	lira.extra_battle_pins = 1
	_check(lira.pins_maker.fill_ratio("trunk").battle == base.battle + lira.rules.hunter_battle_bonus and base.battle == 60.0 and _night(9).pins_maker.fill_ratio("twig").gather == 40.0, "비율 표: 줄기 사냥 60 · 잔가지 채집 40 · 감독 리라 전투 +%d%%p" % lira.rules.hunter_battle_bonus)


## C-117 잔가지 끝: 1칸 작은 보상 / 2칸 좋은 보상 50% · 지키는 적 50% / 3칸 좋은 보상 확정 · 희귀 20% · 지키는 강적. 좋은 보상은 1막에 한 번
func _test_twig_ends() -> void:
	var night: NightMapLogic = _night(6)
	night.pins_maker.place_pins()
	var wrong: Array[String] = []
	for s in night.map.sites:
		if bool(s.twig_end) and not String(s.role).begins_with("clue") and String(night.pins.get(String(s.id), {}).get("kind", "")) != NightMapLogic.TWIG_KINDS[int(s.twig_depth) - 1]:
			wrong.append(String(s.id))
	_check(wrong.is_empty(), "잔가지 끝마다 길이에 맞는 등급 핀 (1칸 작은 · 2칸 좋은 · 3칸 아주 좋은) %s" % [wrong.slice(0, 3)])
	var guarded: int = 0
	var good: int = 0
	var twos: int = 0
	var great_ok: bool = true
	for seed in range(12):
		var n: NightMapLogic = _night(6)
		n.rng.seed = seed
		n.pins_maker.place_pins()
		for pin: Dictionary in n.pins.values():
			if pin.kind == "twig_good":
				twos += 1
				guarded += 1 if not (pin.battles as Array).is_empty() else 0
				good += 1 if bool(pin.good) else 0
			elif pin.kind == "twig_great":
				great_ok = great_ok and bool(pin.good) and (pin.battles as Array).size() == 1 and int(pin.level) == n.site_level(String(pin.site)) + n.rules.elite_level_up
	_check(great_ok, "3칸 끝 = 좋은 보상 확정 · 지키는 강적 (레벨 +1)")
	_check(absf(float(guarded) / twos - 0.5) < 0.1 and absf(float(good) / twos - 0.5) < 0.1, "2칸 끝: 지키는 적 약 50%% (%d/%d) · 좋은 보상 약 50%% (%d/%d)" % [guarded, twos, good, twos])
	# 1칸 끝: 도착하면 바로 작은 보상
	var small: NightMapLogic = _night(6)
	small.pins_maker.place_pins()
	_stand(small, "w_t2")
	small.move_to("w_tw2_1")
	_check(small.pin_at("w_tw2_1").is_empty() and not small.loot.is_empty() and small.flags.has("used:w_tw2_1") and small.minutes == 30, "1칸 끝: 도착하면 바로 작은 보상 (%s) · 한 번 받으면 끝 (C-306)" % [small.loot])
	var small_next: NightMapLogic = _night(7)
	small_next.flags = small.flags.duplicate()
	small_next.pins_maker.place_pins()
	_check(not small_next.pins.has("w_tw2_1") and small_next.spent_site("w_tw2_1"), "작은 보상을 받은 끝: 다음 밤 핀 없음")
	# 3칸 끝: 지키는 강적 → 좋은 보상 → 끝. 옛 저장 (twig_taken만)은 작은 보상을 한 번 더
	var great: NightMapLogic = _night(6)
	great.rules.twig_rare_chance = 0.0
	great.pins_maker.place_pins()
	great.night_length = 99999
	_stand(great, "w_tw8_2")
	great.pins.erase("w_tw8_2")  # 꼭 골라야 하는 글 이벤트가 서 있으면 못 떠남
	var asked: Array[Dictionary] = []
	great.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	_check(great.is_battle_pin(great.pins.w_tw8_3) and great.pin_tooltip("w_tw8_3").contains("좋은 보상 확정"), "3칸 끝은 전투 핀 (지키는 적) · 살펴보기에 보상 등급")
	great.move_to("w_tw8_3")
	_check(asked.size() == 1 and great.is_waiting_battle(), "3칸 끝 도착 → 지키는 강적과 바로 전투")
	great.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var got_trinket: bool = great.specials.any(func(sp: Dictionary) -> bool: return sp.type == "trinket")
	_check(great.flags.has("used:w_tw8_3") and int(great.loot.get("gold", 0)) >= great.rules.twig_great_gold and (got_trinket or great.loot.size() >= 2) and great.pin_at("w_tw8_3").is_empty(), "이기면 좋은 보상 + 금화, 「받음」 깃발 (%s)" % [great.loot])
	var again: NightMapLogic = _night(7)
	again.flags = great.flags.duplicate()
	again.pins_maker.place_pins()
	_check(not again.pins.has("w_tw8_3"), "두 번째 밤: 그 끝엔 핀 없음 (C-306)")
	var old_save: NightMapLogic = _night(7)
	old_save.flags = {"twig_taken:w_tw8_3": true}
	old_save.pins_maker.place_pins()
	_check(String(old_save.pins.get("w_tw8_3", {}).get("kind", "")) == "twig_small" and (old_save.pins.w_tw8_3.battles as Array).is_empty(), "옛 저장 (좋은 보상만 받은 끝): 작은 보상 한 번 더 (지키는 적 없음)")
	# 2칸 끝: 좋은 보상이 아니면 작은 보상 둘 · 받았으니 끝
	var two: NightMapLogic = _night(6)
	_stand(two, "w_tw11_1")
	var plain: Dictionary = _pin("twig_good", "w_tw11_2")
	plain.good = false
	two.pins = {"w_tw11_2": plain}
	two.move_to("w_tw11_2")
	_check(two.flags.has("used:w_tw11_2") and not two.loot.is_empty() and two.pin_here().is_empty(), "2칸 끝 (좋은 보상 아님): 작은 보상 둘 · 등급과 상관없이 끝")
	# 희귀: 숨은 자리 소문 (C-176)
	var rolls: Dictionary = {}
	for seed in range(40):
		var r: NightMapLogic = _night(6)
		r.rng.seed = seed
		var text: String = r.site_work._rare_reward("w_tw8_3")
		rolls["hidden" if text.begins_with("숨은") else "blueprint"] = true
	_check(rolls.size() == 2, "희귀 보상 2가지: 설계도 · 숨은 자리 소문 (%s)" % [rolls.keys()])
	var all_known: NightMapLogic = _night(6)
	for id: String in NightMapLogic.HIDDEN:
		all_known.flags["heard:" + id] = true
	var kinds_left: Dictionary = {}
	for seed in range(30):
		all_known.rng.seed = seed
		kinds_left[all_known.site_work._rare_reward("w_tw8_3").begins_with("숨은")] = true
	_check(not kinds_left.has(true), "숨은 자리가 다 드러났으면 희귀 보상은 설계도 · 동료 단서만")


## C-176 숨은 자리 6: 띠마다 고정 숨은 칸 · 단서 · 여는 조건 · 안 닫힘 · 일지
func _test_hidden_sites() -> void:
	var night: NightMapLogic = _night(6)
	night.no_fog = true
	night.night_length = 99999
	night.pins_maker.place_pins()
	for id: String in NightMapLogic.HIDDEN:
		var at: String = String(NightMapLogic.HIDDEN[id].site)
		_check(night.map.site(at).kind == "hidden" and night.hidden_id_of(at) == id and int(night.map.site(at).band) == int(NightMapLogic.HIDDEN[id].band), "%s: 숨은 칸 %s (%d띠)" % [id, at, int(NightMapLogic.HIDDEN[id].band)])
	var bands: Dictionary = {}
	for id: String in NightMapLogic.HIDDEN:
		bands[int(NightMapLogic.HIDDEN[id].band)] = true
	_check(bands.size() == 4, "띠마다 하나 이상")
	var den: String = "h_goblin_den"
	_stand(night, "e_b0_2_w3")
	_check(not night.site_visible(den) and not night.can_move(den) and not night.pins.has(den), "단서 없이: 숨은 칸이 안 보이고 (그림자 군주 「안개 없음」이어도) 못 감 · 핀 없음")
	_check(not night.road_open({"a": "e_b0_2_w3", "b": den, "kind": "hidden"}), "단서 없이: 숨은 길 닫힘")
	_check(night.reveal_hidden("goblin_den", "") and night.site_visible(den) and night.can_move(den) and night.pins.has(den) and not night.reveal_hidden("goblin_den"), "단서 하나 → 숨은 칸 · 길이 드러나고 지키는 무리 핀 (다시 얻어도 그대로)")
	_check(int(night.pins[den].level) == night.site_level(den) + NightMapLogic.HIDDEN_LEVEL_UP, "지키는 무리 = 자리 레벨 +2")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to(den)
	_check(asks.size() == 1, "여는 조건 없음 (고블린 굴): 도착하면 바로 전투")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.flags.has("cleared:goblin_den") and int(night.loot.get("gold", 0)) >= 150, "이기면 보상 · cleared")
	var next: NightMapLogic = _night(7)
	next.flags = night.flags.duplicate()
	next.pins_maker.place_pins()
	_check(next.hidden_shown(den) and not next.pins.has(den), "깬 뒤: 다음 밤 다시 안 나옴 (회색으로 보임)")
	# 안 닫힘: 단서만 얻고 안 싸운 곳은 다음 밤에도 핀
	var keep: NightMapLogic = _night(7)
	keep.flags["heard:moon_gate"] = true
	keep.pins_maker.place_pins()
	_check(keep.pins.has("h_moon_gate"), "안 닫힘: 단서를 얻은 곳은 다음 밤에도 지키는 무리")
	# 여는 조건
	var gate: NightMapLogic = _night(6)
	gate.night_length = 99999
	gate.flags["heard:moon_gate"] = true
	gate.flags["heard:fairy_ring"] = true
	gate.flags["heard:saint_tomb"] = true
	gate.flags["heard:forgotten_forge"] = true
	gate.pins_maker.place_pins()
	gate.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	_stand(gate, "w_b2_2_w2")
	gate.minutes = 60  # 19:00
	gate.move_to("h_moon_gate")
	_check(gate.site == "h_moon_gate" and not gate.is_waiting_battle() and gate.site_work.pin_options()[0].id == "locked" and String(gate.site_work.pin_options()[0].label).contains("자정"), "달의 문: 자정 전엔 핀 창 한 줄 (%s)" % gate.site_work.pin_options()[0].label)
	gate.minutes = 6 * 60 + 30  # 00:30
	_check(gate.hidden_lock_reason("moon_gate") == "" and gate.site_work.pin_options()[0].id == "fight", "달의 문: 0~2시엔 열림")
	gate.party_ids = ["lord", "h1"]
	_check(gate.hidden_lock_reason("fairy_ring") != "", "요정 고리: 동료가 있으면 닫힘")
	gate.party_ids = ["lord"]
	_check(gate.hidden_lock_reason("fairy_ring") == "", "요정 고리: 영주 혼자면 열림")
	_check(gate.hidden_lock_reason("saint_tomb").contains("강철 5"), "성자의 묘: 강철 5 없으면 닫힘")
	gate.stock_have = {"steel": 5}
	_check(gate.hidden_lock_reason("saint_tomb") == "" and gate.hidden_lock_reason("forgotten_forge").contains("볼크"), "성자의 묘: 강철 5면 열림 · 대장간은 볼크 · 강철 10 없으면 닫힘")
	gate.party_ids = ["lord", NightMapLogic.VOLK]
	_check(gate.hidden_lock_reason("forgotten_forge") == "" and gate.site_work.pay_hidden("forgotten_forge") == "", "대장간: 볼크가 있으면 열림 (강철 안 씀)")
	gate.party_ids = ["lord"]
	gate.stock_have.steel = 12
	_check(gate.hidden_lock_reason("forgotten_forge") == "", "대장간: 강철 10이면 열림")
	_stand(gate, "s_b5_4_w1")
	gate.pins.erase("s_b5_4_w1")
	gate.move_to("h_saint_tomb")
	_check(int(gate.stock_spent.get("steel", 0)) == 5, "성자의 묘에 들어가면 강철 5를 씀")
	# 단서 연결
	var clues: NightMapLogic = _night(6)
	clues.night_length = 99999
	clues.blood_pool = 100
	_stand(clues, "w_b3_4_w1")
	clues.party_ids = ["lord", NightMapLogic.HIDDEN_GUIDE]
	clues.pins.clear()
	_stand(clues, "w_b2_2_w1")
	clues.move_to("w_b2_2_w2")
	_check(clues.hidden_known("moon_gate"), "그레이 길잡이: 숨은 칸 바로 옆에 들어서면 단서 없이 드러남")
	_check(clues.pins_maker.side_miner(true) != "" and clues.hidden_known("forgotten_forge"), "광부의 지도 → 잊힌 대장간 단서")
	var abbey := VillageLogic.new(clues, clues.village_data("s_t7"))
	abbey.act("confession", "rumor")
	_check(clues.hidden_known("saint_tomb") and not clues.hidden_known("vampire_keep"), "망령 수도원 고해소 소문 ① → 성자의 묘")
	clues.day += 1
	var abbey2 := VillageLogic.new(clues, clues.village_data("s_t7"))
	abbey2.act("confession", "rumor")
	_check(clues.hidden_known("vampire_keep"), "다음 밤 소문 ② → 옛 뱀파이어 성터 (남과 서 사이)")
	# 저장
	var saved: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(gate.to_dict())), gate.rules)
	_check(saved.hidden_known("moon_gate") and int(saved.stock_spent.get("steel", 0)) == 5 and int(saved.stock_have.get("steel", 0)) == 12, "중단 저장: 단서 · 쓴 강철 · 가진 수")
	# 일지
	var rows: Array[Dictionary] = NightMapLogic.hidden_rows({"heard:moon_gate": true, "cleared:goblin_den": true})
	var states: Dictionary = {}
	for row: Dictionary in rows:
		states[row.id] = row.state
	_check(rows.size() == 11 and rows.filter(func(r: Dictionary) -> bool: return String(r.core) != "").size() == 5 and states.goblin_den == "cleared" and states.moon_gate == "known" and states.fairy_ring == "unknown", "일지 「숨은 자리」 칸 6 + 전용 재료 5: ? · 단서 · 깸")


func _test_small_events() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.pins_maker.place_pins()
	night.pins.erase("w_t1")
	night.pins.erase("w_t2")
	night.rules.small_chance = "gather:1"
	var before: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	night.move_to("w_t1")
	var gained: int = night.loot.values().reduce(func(a: int, b: int) -> int: return a + b, 0) - before
	_check(gained >= 1 and gained <= 2 and (night.loot.has("herb") or night.loot.has("wood")) and night.minutes == 30, "작은 채집: 서쪽 약초 · 나무 +1~2, 시간 안 듦 (이동 30분만)")
	night.rules.small_chance = "chatter:1"
	var said: Array[String] = []
	night.message.connect(func(t: String) -> void: said.append(t))
	night.move_to("castle")
	_check(night.pin_here().is_empty() and not said.any(func(t: String) -> bool: return t.contains("「")), "성에선 작은 일 없음")
	night.move_to("w_t1")
	_check(said.any(func(t: String) -> bool: return t.begins_with(night.unit_name("blacksmith") + ": 「")), "혼잣말: 파티 동료 한 줄 (%s)" % [said.back() if not said.is_empty() else ""])
	night.rules.small_chance = "trace:1"
	var hidden: int = night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size()
	var text: String = night.site_work.small_event()
	_check(text.begins_with("흔적") and night.map.sites.filter(func(s: Dictionary) -> bool: return not night.site_visible(String(s.id))).size() == hidden - 1, "흔적: 안 보이던 핀 칸 하나가 드러남 (%s)" % text)
	night.rules.small_chance = "ambush:1"
	var requests: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	night.site_work.small_event()
	_check(requests.size() == 1 and requests[0].initiative == EncounterData.Initiative.ENEMY_FIRST and (requests[0].enemies as Array).size() <= 2, "기습: 그 구역 약한 적 1~2마리, 적 선제")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_here().is_empty() and not night.is_waiting_battle(), "기습을 이기면 다시 빈 칸")
	var early: NightMapLogic = _night(3)
	early.rules.small_chance = "ambush:1"
	early.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	early.site_work.small_event()
	_check(requests.size() == 1, "1~3일엔 기습 없음")
	# [지나간다]: 글 이벤트 · 채집
	var gather: NightMapLogic = _night(6)
	gather.pins = {"w_t1": _pin("gather", "w_t1")}
	gather.move_to("w_t1")
	_check(gather.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "pass" and o.label == "지나간다"), "채집 창에 [지나간다]")
	var by_side: Array = ["w_t1", "e_t1", "s_t1", "n_t1"].map(func(at: String) -> Array:
		gather.site = at
		return Array(gather.site_work.gather_list()).map(func(e: String) -> String: return e.get_slice(":", 0)))
	gather.site = "w_t1"
	_check(by_side == [["herb", "meat", "moon_herb"], ["grain", "gold", "alch_oil"], ["stone", "faded_scripture", "soul_ash"], ["ore", "ore_husk", "rune_stone"]], "채집은 방향마다 다름 (C-320) %s" % [by_side])
	var m: int = gather.minutes
	gather.site_work.act("pass")
	_check(gather.minutes == m and gather.pin_here().is_empty(), "[지나간다]: 시간 안 듦 · 핀 끝")
	var ev: NightMapLogic = _night(6)
	ev.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	ev.move_to("w_t1")
	_check(ev.site_work.pin_options().back().id == "pass", "글 이벤트 창에 [지나간다] (선택지에 없을 때)")
	_test_must_choose()


## C-323: 사냥터 넷 (짐승 · 도적 · 유적 · 교회)도 한 번 이기면 1막 내내 끝
func _test_won_hunts() -> void:
	for kind: String in NightMapLogic.HELD_HUNT_KINDS:
		var win: NightMapLogic = _night(6)
		win.night_length = 99999
		win.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		var fights: Array = ["wolf"] if kind != "bandit" else ["wolf", "wolf", "wolf"]
		win.pins = {"w_t1": _pin(kind, "w_t1", fights)}
		win.move_to("w_t1")
		win.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		var more: bool = win.site_work.pin_options().any(func(o: Dictionary) -> bool: return String(o.label).begins_with("더 털기"))
		_check(win.spent_site("w_t1") and more == (kind == "bandit"), "%s: 이기면 끝난 칸%s" % [kind, " · 그 밤 「더 털기」는 됨" if more else ""])
		var back: int = 0
		for seed in range(20):
			var next: NightMapLogic = _night(7)
			next.flags = win.flags.duplicate()
			next.rng.seed = seed
			next.suspicion_stage = 3  # 감시 · 수배: 교회 핀도 끝난 칸엔 안 놓임
			next.pins_maker.place_pins()
			back += 1 if next.pins.has("w_t1") else 0
		_check(back == 0, "%s: 다음 밤 (시드 20) 핀 없음 (%d)" % [kind, back])
		var lose: NightMapLogic = _night(6)
		lose.night_length = 99999
		lose.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		lose.pins = {"w_t1": _pin(kind, "w_t1", fights)}
		lose.move_to("w_t1")
		lose.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
		_check(not lose.spent_site("w_t1"), "%s: 지면 안 끝남" % kind)
	# 끝난 사냥터에 놓인 이야기 · 군대 핀: 자동 이동이 그냥 지나치지 않고, 들어가면 싸움
	for kind: String in ["baron", "siege", "beast"]:
		var night: NightMapLogic = _night(7)
		night.night_length = 99999
		night.flags = {"held:w_t1": "beast", "held:w_t2": "beast", "seen:w_t1": true, "seen:w_t2": true, "seen:w_t3": true}
		var pin: Dictionary = _pin(kind, "w_t2", ["wolf"])
		if kind == "beast":  # 동료 구출
			pin.title = "구하기"
			pin.oath_rescue = "h_brann"
			pin.mult = [1.0, 1.0]
			pin.rescue_name = "브란"
		night.pins = {"w_t2": pin}
		var stops: Array = night.auto_route("w_t3").stops
		_check(stops.size() == 1 and night._auto_stop_site("w_t2"), "끝난 사냥터의 %s 핀: 자동 이동이 멈출 칸으로 셈 %s" % [kind, stops])
		night.auto_step("w_t1", false)
		var why: String = night.auto_step("w_t2", false)
		_check(night.site == "w_t2" and why == "전투", "%s: 들어가면 싸움 (약한 무리면 즉결 창)" % kind)
	# 옛 저장
	var old: NightMapLogic = _night(7)
	old.flags = {"held:w_t1": "beast", "held:w_t2": "bandit", "held:w_t3": "beast", "held:w_t4": "ruin"}
	old.pins = {"w_t1": _pin("beast", "w_t1", ["wolf"]), "w_t2": _pin("bandit", "w_t2", ["bandit", "bandit", "bandit"]), "w_t4": _pin("ruin", "w_t4", ["wolf"])}
	old.pins.w_t2.index = 1
	old.pins.w_t4.event_battle = true
	var load_back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())), load("res://data/field/rules.tres"))
	_check(load_back.pin_at("w_t1").is_empty() and load_back.spent_site("w_t1") and load_back.pin_tooltip("w_t1").contains(NightMapLogic.SPENT_LINE), "밤 중간 저장의 반복 사냥 핀은 사라지고 회색 ✓")
	_check(load_back.pins.has("w_t2") and load_back.pins.has("w_t4"), "「더 털기」 중 · 글에서 난 전투 핀은 남음")
	# 끝난 칸엔 어떤 전투도 다시 안 놓임 (C-332): 남작군 ⚑ · 늑대 무리 · 창고도
	var once: NightMapLogic = _night(9)
	for s in once.map.sites:
		if String(s.realm) in ["west", "east", "north"] and String(s.get("role", "")) == "" and not bool(s.get("twig_end", false)) and int(s.near_k) <= 13:
			once.flags["held:" + String(s.id)] = "road"
	once.baron = {"k": 4}
	for i in 8:
		once.rng.seed = i
		once.pins_maker.place_pins()
		var bad: Array = once.pins.keys().filter(func(at: String) -> bool: return once.is_battle_pin(once.pins[at]) and once.spent_site(at))
		_check(bad.is_empty(), "씨앗 %d: 끝난 칸에 전투 핀 없음 %s" % [i, bad])


## C-154: 연구 재료 — 그 영지 자리에서 이긴 전투마다 그 영지 재료 (서 힘줄 · 동 쪽지 · 남 경전 · 북 껍질)
## C-306: 보상을 한 번 받은 이벤트 칸 · 잔가지 끝은 1막 내내 끝 (flags "used:<자리>")
func _test_spent_sites() -> void:
	var night: NightMapLogic = _night(6)
	night.night_length = 99999
	night.rules.small_chance = "gather:1"
	night.pins = {"w_t1": _pin("gather", "w_t1"), "w_t2": _pin("beast", "w_t2", ["wolf"])}
	night.move_to("w_t1")
	var picks: Array[Dictionary] = night.site_work.pin_options().filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("gather:"))
	night.site_work.act(String(picks[0].id))
	_check(night.flags.has("used:w_t1") and night.spent_site("w_t1"), "채집 하나를 캠 → 끝난 칸 (used)")
	_check(night.hover_lines("w_t1")[0].contains(NightMapLogic.SPENT_LINE) and night.pin_tooltip("w_t1").contains(NightMapLogic.SPENT_LINE), "올리면 「%s」" % NightMapLogic.SPENT_LINE)
	night.move_to("w_t2")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.held_hunt("w_t2") == "beast" and night.spent_site("w_t2"), "이긴 사냥터도 끝난 칸 (C-323)")
	var loot: Dictionary = night.loot.duplicate()
	var m: int = night.minutes
	night.move_to("w_t1")
	_check(night.site == "w_t1" and night.loot == loot and not night.is_waiting_battle() and night.minutes - m == 15, "끝난 칸에 다시 도착: 작은 일 없음 · 시계만 (지나온 길 15분)")
	night.move_to("w_t2")
	_check(night.site == "w_t2", "끝난 칸을 지나 그 너머로")
	# 다음 밤: 그 자리에 새 핀 없음 · 이긴 사냥터도 · 자동 이동으로 지나감
	var hunts: int = 0
	var filled: int = 0
	for seed in range(20):
		var next: NightMapLogic = _night(7)
		next.flags = night.flags.duplicate()
		next.rng.seed = seed
		next.pins_maker.place_pins()
		filled += 1 if next.pins.has("w_t1") else 0
		hunts += 1 if next.pins.has("w_t2") else 0
	_check(filled == 0, "다음 밤 (시드 20): 끝난 칸에 새 핀 없음 (%d)" % filled)
	_check(hunts == 0, "다음 밤 (시드 20): 이긴 사냥터에 다시 놓인 핀 없음 (%d)" % hunts)
	var auto: NightMapLogic = _night(7)
	auto.night_length = 99999
	auto.rules.small_chance = "gather:1"
	auto.flags = night.flags.duplicate()
	auto.pins.clear()
	for k in range(1, 4):
		auto.flags["seen:w_t%d" % k] = true
	var route: Dictionary = auto.auto_route("w_t2")
	_check(route.path == ["castle", "w_t1", "w_t2"] and (route.stops as Array).is_empty(), "자동 이동: 끝난 칸을 지나는 길 (%s)" % str(route.path))
	auto.auto_step("w_t1", false)
	_check(auto.loot.is_empty(), "자동 이동으로 지나가도 작은 일 없음")
	auto.auto_step("w_t2", true)
	_check(auto.site == "w_t2", "자동 이동으로 그 너머 칸에 도착")
	# 중단 저장 → 이어하기
	var back: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(back.spent_site("w_t1") and back.spent_site("w_t2"), "중단 저장 뒤에도 끝난 칸")
	# 보상을 안 받고 떠남: 안 끝남
	var skip: NightMapLogic = _night(6)
	skip.pins = {"w_t1": _pin("gather", "w_t1")}
	skip.move_to("w_t1")
	skip.site_work.act("pass")
	_check(not skip.flags.has("used:w_t1") and not skip.spent_site("w_t1"), "[지나간다]: 안 끝남")
	var refill: int = 0
	for seed in range(20):
		var next: NightMapLogic = _night(7)
		next.flags = skip.flags.duplicate()
		next.rng.seed = seed
		next.pins_maker.place_pins()
		refill += 1 if next.pins.has("w_t1") else 0
	_check(refill > 0, "[지나간다]를 누른 칸은 다음 밤 새 핀이 놓일 수 있음 (%d/20)" % refill)
	var spring: NightMapLogic = _night(6)
	spring.pins = {"w_t1": _pin("spring", "w_t1")}
	spring.move_to("w_t1")
	spring.site_work.act("leave")
	_check(not spring.flags.has("used:w_t1"), "[떠나기]: 안 끝남")
	var drink: NightMapLogic = _night(6)
	drink.pins = {"w_t1": _pin("spring", "w_t1")}
	drink.move_to("w_t1")
	drink.site_work.act("spring")
	_check(drink.flags.has("used:w_t1"), "샘물을 마심: 끝")
	# 글 이벤트: 피 · 금화 · 영지민 · 포로를 준 선택만
	var sip: NightMapLogic = _night(6)
	sip.pins = {"w_t1": _pin("traveler", "w_t1", [], 1, "traveler")}
	sip.move_to("w_t1")
	sip.site_work.act("choice:1")
	_check(sip.flags.has("used:w_t1"), "나그네 「조금만」: 끝")
	var free: NightMapLogic = _night(6)
	free.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	free.move_to("w_t1")
	free.site_work.act("choice:2")
	_check(not free.flags.has("used:w_t1") and free.pin_here().is_empty(), "부상당한 도적 「놓아준다」: 안 끝남 (그 밤만 끝낸 핀)")
	var jail: NightMapLogic = _night(6)
	jail.pins = {"w_t1": _pin("event", "w_t1", [], 1, "wounded_bandit")}
	jail.move_to("w_t1")
	jail.site_work.act("choice:0")
	_check(jail.flags.has("used:w_t1") and jail.captives.size() == 1, "부상당한 도적 「포로로」: 끝")
	# 성 · 다른 역할 자리 · 잔가지 끝 (길 끝 보상이 아닌 핀)은 안 적음
	var guard: NightMapLogic = _night(6)
	guard.use_up("castle")
	guard.use_up("w_tw2_1")
	_check(not guard.flags.has("used:castle") and not guard.flags.has("used:w_tw2_1"), "성 · 잔가지 끝의 다른 핀은 끝난 칸으로 안 적음")


## C-112 ②: 마법 재료를 밤에 얻는 곳
func _test_magic_loot() -> void:
	var night: NightMapLogic = _night(6)
	night.site = "w_t2"
	_check(night.site_work.gather_list().has("moon_herb:2") and not night.site_work.gather_list().has("mana_ore:2"), "서쪽 채집: 월광초 선택지")
	_check(night.site_work.gather_amount("moon_herb", 2) == 2, "월광초는 늘 같은 양 (C-118: 달 주기 없음)")
	night.site = "n_tw8_1"
	_check(night.site_work.gather_list().has("mana_ore:2") and night.site_work.gather_amount("mana_ore", 2) == 4, "갱도 채집: 마석 원석 (갱도 ×2)")
	var crystal: Array = night.map.sites.filter(func(s: Dictionary) -> bool: return bool(s.get("crystal", false)))
	night.site = String(crystal[0].id)
	_check(not crystal.is_empty() and night.site_work.gather_amount("mana_ore", 2) == 6 and String(crystal[0].name).contains("수정 동굴"), "수정 동굴 (북 3칸 잔가지 끝): 마석 원석 ×3")
	night.site = "w_t9"
	night.fight.add_magic_loot(["spider", "spider", "wolf"])
	_check(int(night.loot.get("shadow_silk", 0)) == 2, "거미 2마리 → 그림자 비단 2")
	night.site = "s_tw8_3"
	night.fight.add_magic_loot(["ghoul"])
	_check(int(night.loot.get("soul_ash", 0)) == 5, "지하 묘소 3층 전투 → 영혼 재 2 × 2.25 = 5 (%d)" % int(night.loot.get("soul_ash", 0)))
	night.site = "n_t9"
	night.fight.add_magic_loot(["dwarf_shield"])
	_check(int(night.loot.get("rune_stone", 0)) == 1, "드워프 칸 전투 → 룬 돌 1")
	var silk: int = int(night.loot.get("shadow_silk", 0))
	night.site_work.magic_site_bonus("w_tw8_1")
	night.site_work.magic_site_bonus("w_t9")
	_check(int(night.loot.get("shadow_silk", 0)) == silk + 2, "짙은 숲 잔가지 칸의 핀을 끝내면 그림자 비단 +2 (줄기 칸은 아님)")
	night.rules.small_chance = "gather:100"
	night.rules.small_magic_chance = 100
	night.site = "w_t3"
	var before: int = int(night.loot.get("moon_herb", 0))
	night.site_work._small_gather()
	_check(int(night.loot.get("moon_herb", 0)) > before, "작은 채집에 그 영지 마법 재료가 섞임 (서 = 월광초)")


func _test_research_loot() -> void:
	var night: NightMapLogic = _night(6)
	night.site = "w_t2"
	night.pins = {}
	night.fight.add_magic_loot(["wolf"])
	_check(int(night.loot.get("beast_sinew", 0)) == 1, "서 줄기 칸 전투 → 짐승 힘줄 1")
	night.site = "w_tw8_1"
	night.fight.add_magic_loot(["wolf"])
	_check(int(night.loot.get("beast_sinew", 0)) == 3, "서 잔가지 칸 → +2 (기본 1 + 잔가지 1)")
	night.site = "w_t5"
	night.pins = {"w_t5": _pin("boss", "w_t5")}
	night.fight.add_magic_loot(["ash_fang"])
	_check(int(night.loot.get("beast_sinew", 0)) == 6, "강한 몹 → 3")
	night.pins = {}
	night.site = "n_tw8_1"
	night.fight.add_magic_loot(["ore_beast"])
	_check(int(night.loot.get("ore_husk", 0)) >= 2, "북 갱도 칸 → 광물 껍질 +1 (%d)" % int(night.loot.get("ore_husk", 0)))
	night.site = "s_tw8_3"
	night.fight.add_magic_loot(["ghoul"])
	_check(int(night.loot.get("faded_scripture", 0)) >= 2, "남 지하 묘소 층 → 빛바랜 경전 +1")
	night.site = "e_t2"
	night.fight.add_magic_loot(["bandit"])
	_check(int(night.loot.get("ledger_scrap", 0)) == 1, "동 → 장부 쪽지")
	var crosses: Array = night.map.sites.filter(func(s: Dictionary) -> bool: return String(s.get("kind", "")) == "cross")
	var before: int = night.loot.size()
	if not crosses.is_empty():
		night.site = String(crosses[0].id)
		var total: int = 0
		for k in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			total += int(night.loot.get(k, 0))
		night.fight.add_magic_loot(["wolf"])
		var after: int = 0
		for k in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			after += int(night.loot.get(k, 0))
		_check(after == total, "교차 마을 · 영지 사이 길은 연구 재료 없음")
	_check(before > 0 and Goods.title("beast_sinew") == "짐승 힘줄" and Logistics.STORED.has("ore_husk"), "이름 · 상한 있는 재고 자원")


## C-318: 재료 12가지의 얻는 칸 — 안개 · 끝난 칸은 없고, 영지가 맞고, 이긴 사냥터는 없고, 강한 몹은 「잘 나오는 칸」, 주사위 · 핀은 그대로
func _test_material_sites() -> void:
	var dirs: Dictionary = (load("res://scripts/territory/territory_rules.gd").new()).material_dir
	var realms: Dictionary = {"서": "west", "동": "east", "남": "south", "북": "north"}
	var night: NightMapLogic = _night(6)
	for at: String in ["w_t1", "w_t2", "w_t3", "w_t4", "w_t5", "e_t1", "e_t2", "s_t1", "s_t2", "n_t1", "n_t2"]:
		night.flags["seen:" + at] = true
	night.flags["held:w_t1"] = "beast"
	night.flags["held:w_t2"] = "road"
	night.flags["used:w_t3"] = true
	night.flags["held:e_t1"] = "bandit"
	night.pins_maker.place_known_pins()
	var pins: String = JSON.stringify(night.pins)
	var dice: int = night.rng.state
	var fog: int = 0
	var spent: int = 0
	var astray: Array[String] = []
	var stable: bool = true
	for mat: String in dirs:
		var found: Dictionary = night.material_sites(mat)
		stable = stable and found == night.material_sites(mat)
		for at: String in found:
			fog += 0 if night.site_visible(at) else 1
			spent += 1 if night.spent_site(at) else 0
			if mat in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk", "moon_herb", "soul_ash", "mana_ore", "rune_stone"] and night.site_realm(at) != realms[dirs[mat]]:
				astray.append("%s:%s" % [mat, at])
			if night.material_amount(mat, at) <= 0 or night.material_note(mat, at) == "":
				astray.append("%s:%s 수 없음" % [mat, at])
	_check(dirs.size() == 12 and fog == 0 and spent == 0, "재료 %d가지: 안개 속 칸 %d · 끝난 칸 %d" % [dirs.size(), fog, spent])
	_check(astray.is_empty(), "영지가 맞고 수가 있음 %s" % [astray])
	_check(stable and night.rng.state == dice and JSON.stringify(night.pins) == pins, "두 번 불러도 같고 주사위 · 핀 그대로")
	var sinew: Dictionary = night.material_sites("beast_sinew")
	_check(not sinew.has("w_t1") and not sinew.has("w_t2") and not sinew.has("w_t3") and sinew.get("w_t4", "") == "maybe", "짐승 힘줄: 이긴 사냥터 · 확보한 길 · 끝난 칸은 없음 · 빈 칸 = 나올 수 있음")
	_check(sinew.get("w_t5", "") == "sure" and night.material_amount("beast_sinew", "w_t5") == 3, "열린 강한 몹 = 잘 나오는 칸 3")
	_check(not night.material_sites("alch_oil").has("e_t1"), "연금 기름: 이긴 도적 야영지엔 없음")
	# 강한 몹을 다 잡아 「잘 나오는 칸」이 없는 날: 점선 고리 (나올 수 있는 칸)는 남음 (C-323)
	var weak: NightMapLogic = _night(6)
	weak.flags = night.flags.duplicate()
	weak.flags["slain:w_t5"] = true
	weak.pins_maker.place_known_pins()
	var dotted: Dictionary = weak.material_sites("beast_sinew")
	_check(not dotted.is_empty() and dotted.values().all(func(g: String) -> bool: return g == "maybe"), "잘 나오는 칸이 없어도 나올 수 있는 칸은 나옴 (%d칸)" % dotted.size())
	_check(night.material_note("moon_herb", "w_t4") == "채집이 나오면 2", "월광초: 서쪽 채집 칸 (%s)" % night.material_note("moon_herb", "w_t4"))
	_check(night.material_sites("votive_wax").get("s_t5", "") == "" and not night.material_sites("votive_wax").is_empty(), "안개 속 강한 몹은 아이콘이 보여도 뺌 · 봉헌 촛농은 순례길 어귀 (사제)")
	# 서쪽 줄기 5칸만 밝힌 때: 깊은 재료는 아직 없음 → 화살표 자리
	var early: NightMapLogic = _night(3)
	for i in range(1, 6):
		early.flags["seen:w_t%d" % i] = true
	early.pins_maker.place_known_pins()
	for mat: String in ["moon_fang", "mana_ore"]:  # 영혼 재 · 룬 돌은 이제 남 · 북 첫 칸 채집에서도 (C-320)
		_check(early.material_sites(mat).is_empty(), "서 5칸까지: %s는 보이는 칸에 없음 %s" % [Goods.title(mat), early.material_sites(mat)])
	for mat: String in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
		_check(not early.material_sites(mat).is_empty(), "서 5칸까지: %s %d칸" % [Goods.title(mat), early.material_sites(mat).size()])
	_check(early.farthest_trunk("west") == "w_t6", "가장 멀리 밝힌 서쪽 줄기 칸 (%s)" % early.farthest_trunk("west"))
	# 다 밝히면 재료마다 하나는 있고, 정해진 적이 있는 강한 몹은 그 수만큼
	var all: NightMapLogic = _night(20)
	all.no_fog = true
	for realm: String in realms.values():
		for i in 3:
			all.flags["clue:%s:%d" % [realm, i + 1]] = true
	all.pins_maker.place_known_pins()
	for mat: String in dirs:
		var found: Dictionary = all.material_sites(mat)
		_check(not found.is_empty(), "다 밝힌 지도: %s — 잘 %d · 나올 수 %d" % [Goods.title(mat), found.values().count("sure"), found.values().count("maybe")])
	_check(all.material_sites("moon_fang").get("w_t17", "") == "sure" and all.material_amount("votive_wax", "s_t5") == 2, "달의 늑대 곁 정찰병 = 달의 송곳니 · 은도끼 수도사 둘 = 봉헌 촛농 2")
	# 마우스 상자 숫자 = 실제로 이겼을 때 얻는 수
	var won: NightMapLogic = _night(6)
	won.flags = all.flags
	won.no_fog = true
	var wrong: Array[String] = []
	for mat: String in ["beast_sinew", "faded_scripture", "ore_husk", "soul_ash", "rune_stone"]:
		for at: String in won.material_sites(mat):
			if won.fight.site_fight(at).get("grade", "") == "" or not won.material_note(mat, at).contains("싸"):
				continue
			won.site = at
			won.loot = {}
			won.pins = {at: _pin("boss", at)} if won.site_role(at) in ["elite", "gate", "core"] else {}
			won.fight.add_magic_loot([])
			won.site_work.magic_site_bonus(at)  # 핀을 끝내면 붙는 잔가지 몫
			var real: int = int(won.loot.get(mat, 0))
			won.pins = {}
			if real != won.material_amount(mat, at):
				wrong.append("%s:%s %d≠%d" % [mat, at, won.material_amount(mat, at), real])
	_check(wrong.is_empty(), "마우스 상자 수 = 실제 전리품 %s" % [wrong.slice(0, 5)])


## C-169: 핀 창 마법 재료 (숫자 없이) · 연구 재료는 핀 창에 없음 · 재료 방향 글자
func _test_material_hints() -> void:
	var night := _night(10)
	var crypt: String = ""
	var ore: String = ""
	var dwarf: String = ""
	var early: String = ""
	for s: Dictionary in night.map.sites:
		var id: String = String(s.id)
		if crypt == "" and s.has("depth") and String(s.get("realm", "")) == "south":
			crypt = id
		if ore == "" and bool(s.get("ore", false)):
			ore = id
		if dwarf == "" and bool(s.get("dwarf", false)):
			dwarf = id
		if early == "" and String(s.get("realm", "")) == "north" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) <= 7 and not bool(s.get("dwarf", false)) and not bool(s.get("ore", false)):
			early = id
	night.pins[crypt] = _pin("ruin", crypt, ["wraith"])
	night.pins[ore] = _pin("gather", ore)
	night.pins[dwarf] = _pin("beast", dwarf, ["ore_beast"])
	night.pins[early] = _pin("beast", early, ["wolf"])
	_check(night.pin_magic(crypt) == ["soul_ash"] and night.pin_tooltip(crypt).contains("영혼 재"), "남 묘소 핀: 영혼 재 (%s)" % [night.pin_magic(crypt)])
	_check(night.pin_magic(ore).has("mana_ore"), "북 갱도 핀: 마석 원석")
	_check(night.pin_magic(dwarf).has("rune_stone"), "북 드워프 칸 전투: 룬 돌")
	_check(not night.pin_magic(early).has("rune_stone"), "북 들머리 전투엔 룬 돌 없음")
	var swarm: String = "w_t3"
	night.pins[swarm] = _pin("beast", swarm, ["spider|bat_swarm", "were_scout"])
	_check(night.pin_magic(swarm) == ["shadow_silk", "moon_fang"], "무리: 거미 · 박쥐 떼 = 그림자 비단 · 늑대인간 정찰병 = 달의 송곳니")
	night.pins[swarm] = _pin("caravan", swarm, ["bandit"])
	_check(night.pin_magic(swarm).has("alch_oil"), "상단 행렬: 연금 기름")
	for id: String in [crypt, ore, dwarf, early, swarm]:
		for mat: String in ["beast_sinew", "ledger_scrap", "faded_scripture", "ore_husk"]:
			_check(not night.pin_magic(id).has(mat) and not night.pin_tooltip(id).contains(Goods.title(mat)), "핀 창에 연구 재료 %s 없음 (%s)" % [mat, id])
	var t := TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres"))
	_check(t.material_label("faded_scripture") == "빛바랜 경전 (남)" and t.material_label("rune_stone") == "룬 돌 (북)" and t.material_label("mana_stone") == "마석" and t.material_label("wood") == "나무", "방향 글자: 연구 · 마법 재료만, 가공품은 없음")


## C-172: 국경 사령관 잔불의 핵 · 바르그 금니 조각 · 브론 강철 수염 · 화약 도적 30% · 보물 20% 강화석 · 잊힌 대장간 잔불의 핵
func _test_missing_drops() -> void:
	var want: Dictionary = {"dwarf_commander": "ember_core", "gold_tooth_varg": "gold_tooth_shard", "bron": "steel_beard"}
	for enemy: String in want:
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy)
		var ids: Array = Array(data.reward_items).map(func(e: String) -> String: return ItemData.id_by_name(e.rsplit(" ", true, 1)[0]))
		_check(ids.has(want[enemy]), "%s 전리품에 %s (%s)" % [enemy, want[enemy], data.reward_items])
	var night := _night(10)
	_stand(night, "e_t3")
	night.rules.powder_drop_chance = 100
	night.fight.add_magic_loot(["powder_bandit"])
	_check(int(night.loot.get("powder", 0)) == 1, "화약 도적: 확률 안이면 화약 1")
	night.rules.powder_drop_chance = 0
	night.fight.add_magic_loot(["powder_bandit", "powder_bandit"])
	_check(int(night.loot.get("powder", 0)) == 1, "확률 밖이면 없음")
	night.rules.treasure_temper_chance = 100
	var said: String = night.site_work.open_treasure(1.0)
	_check(int(night.loot.get("temper_stone", 0)) == 1 and said.contains("강화석"), "보물 핀: 강화석 1 (%s)" % said)
	night.rules.treasure_temper_chance = 0
	night.site_work.open_treasure(1.0)
	_check(int(night.loot.get("temper_stone", 0)) == 1, "확률 밖이면 강화석 없음 (숫돌은 마르타 규칙 그대로)")
	_check(int(NightMapLogic.HIDDEN.forgotten_forge.loot.get("steel", 0)) == 1, "숨은 자리 잊힌 대장간: 잔불의 핵 대신 강철 (속성은 2막)")


## C-118 털기 위험: 털 때마다 적 +1레벨 · 보상 ×1.5 누적 · 2번째 털기부터 정예 · 지면 그 자리에서 얻은 것을 다 잃음
func _test_loot_more() -> void:
	var night: NightMapLogic = _night(6, ["lord", "blacksmith"])
	night.night_length = 99999
	night.rules.loot_more_elite_chance = 1.0
	night.rules.loot_more_good_chance = 1.0
	var camp: Dictionary = night.pins_maker.make_pin("bandit", "e_b0_1", [])
	_check(camp.battles.size() == 1 + night.rules.loot_more_max, "도적 야영지: 첫 전투 + 더 털기 %d번" % night.rules.loot_more_max)
	camp.level = 3
	night.pins = {"e_b0_1": camp}
	night.party_power = 1.0  # 해골 0이면 싸우기 전에 「싸우지 않고 이기기」를 물으니 약한 파티로
	_stand(night, "e_t3")
	var asks: Array[Dictionary] = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	night.move_to("e_b0_1")
	_check(asks.size() == 1 and int(asks[0].enemy_level) == 3 and is_equal_approx(float(asks[0].gold_mult), 1.0), "첫 전투: 레벨 · 보상 그대로")
	night.site_work.add_loot("gold", 20)  # 첫 전투에서 얻은 것
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	var label: String = night.site_work.pin_options()[0].label
	_check(label.begins_with("더 털기") and label.contains("적 Lv+1") and label.contains("보상 ×1.5") and label.contains("금고") and label.contains("지면") and not label.contains("정예"), "첫 털기 미리 보기: %s" % label)
	night.site_work.act("fight")
	_check(asks.size() == 2 and int(asks[1].enemy_level) == 4 and is_equal_approx(float(asks[1].gold_mult), 1.5) and is_equal_approx(float(asks[1].blood_mult), 1.5), "첫 털기: 적 +1레벨 · 보상 ×1.5")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(int(night.loot.gold) == 20 + night.rules.bandit_vault_gold and not night.pin_at("e_b0_1").is_empty(), "첫 털기를 이기면 금고, 한 번 더 털 수 있음")
	label = night.site_work.pin_options()[0].label
	_check(label.contains("적 Lv+2") and label.contains("정예 100%") and label.contains("보상 ×2.25") and night.pin_tooltip("e_b0_1").contains("더 털기:"), "두 번째 털기 미리 보기: %s" % label)
	var save: Dictionary = night.to_dict()
	night.site_work.act("fight")
	_check(asks.size() == 3 and int(asks[2].enemy_level) == 5 and is_equal_approx(float(asks[2].gold_mult), 2.25) and (asks[2].enemies as Array)[-1] == "bandit_raider", "두 번째 털기: 적 +2레벨 · 보상 ×2.25 · 정예가 섞임 (%s)" % [asks[2].enemies])
	var specials: int = night.specials.size()
	var kinds: int = night.loot.size()
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(night.pin_at("e_b0_1").is_empty() and (night.specials.size() > specials or night.loot.size() > kinds), "끝까지 털면 좋은 보상 (확률 25%, 여기선 100%)")
	# 지면 다 잃음
	var lost: NightMapLogic = NightMapLogic.from_dict(save, night.rules)
	lost.rng.seed = 7
	lost.loot["wood"] = 5  # 다른 자리에서 얻은 것은 남음
	lost.battle_requested.connect(func(_r: Dictionary) -> void: pass)
	lost.site_work.act("fight")
	lost.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	_check(int(lost.loot.get("gold", 0)) == 0 and int(lost.loot.get("alch_oil", 0)) == 0, "털다가 지면 그 자리에서 얻은 것 (금화 · 금고)을 모두 잃음 (%s)" % [lost.loot])


## C-129 밤의 전리품: 금색 보장 = 강한 몹 처치 · 가장 깊은 거점 (20칸) 첫 밤 · 포위 방어 승리 · 7승 · 현상수배 / 1~3승 금색 절반 / 문지기 밤만 두 번 (최대 2) / 첫 문지기 → 칙령 6번째 칸
func _test_spoils_fit() -> void:
	var make := func(wins: int, flags: Dictionary, held: bool = false) -> RunState:
		var r := RunState.new(load("res://data/run/stage1_field.tres"))
		r.rng.seed = 4
		r.start()
		r.opening.skip()
		r.prologue = false
		r.night_index = 5
		var n: NightMapLogic = r.make_night_map()
		n.wins = wins
		for key: String in flags:
			n.flags[key] = flags[key]
		if held:
			n.siege_result = "held"
		r.end_night_map(n)
		return r
	var plain: RunState = make.call(6, {})
	_check(plain.spoils.picks_left == 1 and not plain.spoils.edict_gold_guaranteed() and not plain.spoils.spoils_gold_night, "6승 밤: 한 번 고르기 · 금색 보장 아님")
	var seven: RunState = make.call(7, {})
	_check(seven.spoils.edict_gold_guaranteed() and seven.plan.edict_gold_wins == 7, "7승 밤: 금색 보장")
	var elite: RunState = make.call(2, {"slain:e_t5": true})
	_check(elite.spoils.spoils_gold_night and elite.spoils.gatekeeper_tonight == "" and elite.spoils.picks_left == 1 and elite.spoils.edict_gold_guaranteed() and not elite.spoils.is_bonus_pick(), "경계 강적 처치 밤: 금색 보장 · 한 번")
	var gate: RunState = make.call(2, {"slain:n_t17": true, "gate:north": true})
	_check(gate.spoils.gatekeeper_tonight == "국경 사령관" and gate.spoils.picks_left == 2 and not gate.spoils.is_bonus_pick() and gate.spoils.edict_gold_guaranteed(), "문지기 처치 밤: 두 번 고르기 (첫 번째도 금색 보장)")
	gate.spoils.picks_left = 1
	_check(gate.spoils.is_bonus_pick(), "두 번째 고르기 = 보너스 (유니크 후보)")
	var both: RunState = make.call(3, {"slain:n_t17": true, "gate:north": true, "slain:w_t5": true, "slain:e_t17": true, "gate:east": true})
	_check(both.spoils.picks_left == 2, "강한 몹을 여럿 잡아도 최대 2번")
	var deep: RunState = make.call(2, {"base_open:w_t20": true})
	var shallow: RunState = make.call(2, {"base_open:w_t7": true})
	_check(deep.spoils.spoils_gold_night and not shallow.spoils.spoils_gold_night, "가장 깊은 거점 (20칸)을 처음 연 밤만 금색 보장 (7칸 거점은 아님)")
	var again := RunState.new(load("res://data/run/stage1_field.tres"))
	again.start()
	again.opening.skip()
	again.prologue = false
	again.night_index = 6
	again.field_flags["base_open:w_t20"] = true
	var n2: NightMapLogic = again.make_night_map()
	n2.wins = 2
	again.end_night_map(n2)
	_check(not again.spoils.spoils_gold_night, "이미 열려 있던 거점은 다시 세지 않음")
	_check(make.call(1, {}, true).spoils.spoils_gold_night, "포위 방어 승리 밤: 금색 보장")
	var bounty: RunState = make.call(1, {"wanted:black_powder": true})
	_check(bounty.spoils.bounty_tonight and bounty.spoils.edict_gold_guaranteed(), "현상수배 처치 밤: 금색 보장")
	# 칙령 6번째 칸: 처음 문지기를 잡으면
	var before: int = plain.spoils.edict_slots()
	_check(gate.spoils.edict_slots() == before + 1, "첫 문지기 처치 → 칙령 칸 +1 (%d → %d)" % [before, gate.spoils.edict_slots()])
	# 저장 · 순서
	var copy := RunState.from_dict(gate.plan, JSON.parse_string(JSON.stringify(gate.to_dict())))
	_check(copy.spoils.gatekeeper_tonight == "국경 사령관" and copy.spoils.spoils_gold_night, "저장: 문지기 이름 · 금색 보장 밤")


func _test_events() -> void:
	var night: NightMapLogic = _night(6)
	night.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	night.move_to("w_t1")
	var options: Array[Dictionary] = night.site_work.pin_options()
	_check(options.size() == 3, "나그네: 마신다 / 조금만 / 지나간다")
	night.site_work.act("choice:0")
	_check(night.loot.blood == 10 and night.suspicion == 10 and night.notes.size() == 1 and night.minutes == 40, "마신다: 피 +10 · 내일 의심 +10 · 새벽 세바스 한 줄 · +10분")
	var sip: NightMapLogic = _night(6)
	sip.pins = {"w_t1": {"kind": "traveler", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "traveler", "done": false}}
	sip.move_to("w_t1")
	sip.site_work.act("choice:1")
	_check(sip.loot.blood == 3 and sip.suspicion == 2 and sip.lord_hp_cost_pct == 5, "조금만: 피 +3 · 의심 +2 · 영주 HP −5%")
	var patrol: NightMapLogic = _night(6)
	patrol.pins = {"w_t1": {"kind": "event", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "church_patrol", "done": false}}
	var requests: Array[Dictionary] = []
	patrol.battle_requested.connect(func(r: Dictionary) -> void: requests.append(r))
	patrol.blood_pool = 0
	patrol.move_to("w_t1")
	_check(not patrol.site_work.pin_options()[2].enabled, "매혹으로 돌려보내기 (피 −5): 영지 피가 모자라면 못 고름")
	patrol.site_work.act("choice:1")
	_check(requests.size() == 1 and requests[0].enemies == ["silver_monk", "priest"] and requests[0].enemy_level == 1 and patrol.suspicion == 3, "싸운다: 교회 전투 (자리 레벨) + 의심 +3")
	patrol.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	_check(patrol.pin_at("w_t1").is_empty() and patrol.suspicion == 3, "전투가 끝나면 이벤트 핀 끝 (의심은 한 번만)")
	var wagon_battles: Array[int] = [0]
	for seed in range(20):
		var w: NightMapLogic = _night(6)
		w.rng.seed = seed
		w.pins = {"w_t1": {"kind": "event", "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": "abandoned_wagon", "done": false}}
		w.battle_requested.connect(func(_r: Dictionary) -> void: wagon_battles[0] += 1)
		w.move_to("w_t1")
		w.site_work.act("choice:0")
		_check(w.is_waiting_battle() != (w.loot.get("gold", 0) == 40), "씨앗 %d: 마차 — 금화 또는 매복 (둘 중 하나)" % seed)
	_check(wagon_battles[0] > 3 and wagon_battles[0] < 17, "마차 매복 약 50%% (%d/20)" % wagon_battles[0])


func _test_event_data() -> void:
	var night: NightMapLogic = _night(6)
	var events: Array[NightEventData] = night.load_events()
	var normal: int = events.filter(func(e: NightEventData) -> bool: return e.stage == 1 and e.condition == "").size()
	_check(normal == 5, "1단계 글 이벤트 5개 (C-049 답: 먼저 5개)")
	_check(events.any(func(e: NightEventData) -> bool: return e.id == "traveler" and e.choices.size() == 3), "나그네 선택지 3개")
	for e in events:
		_check(not e.choices.is_empty() and e.text != "", "%s: 글 · 선택지" % e.id)


func _test_night_blood_third() -> void:
	NightMapLogic.blood_override = null
	_check(is_equal_approx(NightMapLogic.blood_share(), night_blood_default()), "기본값은 규칙 값")
	var event_pin := func(kind: String, event: String) -> Dictionary:
		return {"w_t1": {"kind": kind, "site": "w_t1", "battles": [], "level": 1, "enemy_first": [], "index": 0, "event": event, "done": false}}
	# 반올림은 밤 전체로: 늑대의 피 1도 세 번이면 1
	var steps: Array[int] = []
	var sum: NightMapLogic = _night(6)
	for i in 6:
		var step: int = BattleOutcome.blood_step(sum.blood_full, 1, NightMapLogic.blood_share())
		sum.site_work.add_loot("blood", step, 1)
		steps.append(step)
	_check(steps.max() == 1 and int(sum.loot.blood) == 2 and sum.blood_full == 6.0, "피 1씩 여섯 번 = 2 %s" % str(steps))
	var copy: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(sum.to_dict())), sum.rules)
	_check(copy.blood_full == 6.0 and copy.blood_gain(2) == 1, "누적이 중단 저장에 들어감")
	# 전투: 전투가 아는 값 = 전리품에 들어가는 값
	var fight: NightMapLogic = _night(6)
	fight.pins = {"w_t1": _pin("beast", "w_t1", ["wolf|wolf"])}
	fight.blood_full = 2.0
	var asks: Array[Dictionary] = []
	fight.battle_requested.connect(func(r: Dictionary) -> void: asks.append(r))
	_check(fight.pin_tooltip("w_t1").contains("보상: 피 조금 · 고기"), "핀 미리보기에 피가 다시 보임")
	_enter(fight, "w_t1")
	_check(asks.size() == 1 and is_equal_approx(float(asks[0].blood_share), night_blood_default()) and is_equal_approx(float(asks[0].blood_base), 2.0) and is_equal_approx(float(asks[0].blood_mult), 1.0), "전투 요청에 비율 · 모은 피")
	# 나그네
	var night: NightMapLogic = _night(6)
	night.pins = event_pin.call("traveler", "traveler")
	night.move_to("w_t1")
	night.site_work.act("choice:0")
	_check(int(night.loot.get("blood", 0)) == 10 and night.suspicion == 10 and night.drank_traveler and night.pin_at("w_t1").is_empty(), "나그네를 마시면 피 +10을 다 받음 (밤 비율 없음) · 의심 +10 · 칸은 끝")
	# 한 번에 받는 선택은 적어도 1
	var small: NightMapLogic = _night(6)
	_check(small.blood_gain(1) == 1 and small.gain_blood(1) == 1 and int(small.loot.blood) == 1, "한 번에 받는 피는 최소 1")
	# 털다가 지면 누적도 되돌림
	var greedy: NightMapLogic = _night(6)
	greedy.site = "w_t1"
	greedy.pins = {"w_t1": _pin("bandit", "w_t1", ["bandit", "bandit"])}
	greedy.site_work.add_loot("blood", 1, 4)
	_check(int(greedy.pins.w_t1.gained_blood) == 4 and int(greedy.pins.w_t1.gained.blood) == 1, "털기: 이 자리에서 얻은 피를 따로 적음")
	# 교회 순찰대: 매혹 값은 영지 피에서
	var patrol: NightMapLogic = _night(6)
	patrol.pins = event_pin.call("event", "church_patrol")
	patrol.blood_pool = 4
	patrol.move_to("w_t1")
	_check(not patrol.site_work.pin_options()[2].enabled and String(patrol.site_work.pin_options()[2].reason) == "영지 피 5 필요", "영지 피 4: 매혹으로 못 돌려보냄")
	patrol.blood_pool = 5
	_check(patrol.site_work.pin_options()[2].enabled, "영지 피 5: 고를 수 있음")
	patrol.site_work.act("choice:2")
	_check(patrol.blood_left() == 0 and patrol.blood_spent == 5 and not patrol.loot.has("blood"), "매혹: 영지 피 5를 냄")
	# 비율 0 · 1
	for want: Array in [[0.0, 0], [1.0, 10]]:
		NightMapLogic.blood_override = want[0]
		var other: NightMapLogic = _night(6)
		other.pins = event_pin.call("traveler", "traveler")
		other.move_to("w_t1")
		other.site_work.act("choice:0")
		_check(int(other.loot.get("blood", 0)) == want[1], "비율 %s: 나그네 피 %d" % want)
	NightMapLogic.blood_override = 1.0


func night_blood_default() -> float:
	return (load("res://data/field/rules.tres") as FieldRules).night_blood_mult
