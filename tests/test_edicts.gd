extends SceneTree
## 칙령 카드 (24장의 효과 · 칸 · 하루에 한 장) · 건물 · 장비 · 아이템 데이터 · 조사.
## 실행: python tests/run_tests.py edicts

var _failures: int = 0


func _init() -> void:
	_run("칙령 24장 · 전리품 · 칸", _test_edicts)
	_run("하루에 한 장", _test_swap)
	_run("24장의 효과", _test_all_effects)
	_run("데이터: 건물 · 카드 · 장비 · 아이템", _test_other_data)
	_run("조사", _test_josa)
	_run("아이템 아이콘 (C-095)", _test_item_icons)
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)


func _new_run() -> RunState:
	var plan: RunPlan = load("res://data/run/stage1_field.tres").duplicate()
	plan.territory_map = ""  # 영지 없이: 피가 런에 바로 쌓임
	var run := RunState.new(plan)
	run.rng.seed = 7
	run.start()
	return run


func _field_run() -> RunState:
	var plan: RunPlan = load("res://data/run/stage1_field.tres")
	var run := RunState.new(plan)
	run.rng.seed = 7
	run.start()
	run.opening.skip()  # 서장이 아닌 보통 밤 전투로
	return run


## 장수 · 전리품 3장 · 칸 · 하루에 한 장 · 서랍 · 불태우기 · 「+」 · 거울 · 저장
func _test_edicts() -> void:
	var run := _new_run()
	var s: Spoils = run.spoils
	var per: Dictionary = {}
	for card in Spoils.all_edicts():
		var key: String = card.tags[0]
		if not per.has(key):
			per[key] = [0, 0, 0, 0]
		per[key][card.grade - BattleTypes.Grade.COMMON] += 1
	_check(per.size() == 4 and per.values().all(func(n: Array) -> bool: return n == [2, 2, 1, 1]), "네 태그 모두 일반 2 · 고급 2 · 희귀 1 · 유니크 1 (%s)" % per)
	for tag: String in CardData.TAG_NAMES:
		var costs: int = Spoils.all_edicts().filter(func(c: CardData) -> bool: return c.tags.has(tag) and c.special == CardData.Special.COST).size()
		_check(costs == 1, "%s: 대가 카드 하나" % CardData.TAG_NAMES[tag])
	# 아직 모르는 스킬의 칙령은 안 나옴
	var hands: Dictionary = run.plan.edict_skills
	run.training.cards["lord"] = ["dh_stroke"]
	_check(hands.keys().all(func(id: String) -> bool: return Spoils.load_edict(id) != null and not s._edict_pool().has(Spoils.load_edict(id))) and s._edict_pool().size() == 24 - hands.size(), "모르는 스킬의 칙령 %d장은 빠짐" % hands.size())
	run.training.cards["lord"] = ["dh_stroke"] + hands.values()
	_check(s._edict_pool().size() == 24, "… 배우면 24장 모두 나옴")
	# 전리품
	s.picks_left = 1
	s.night_wins = 2
	s.edict_set.wear(["practiced_cough", "wind_excuse"])
	var ok: bool = true
	for i in 60:
		s.edict_offer.clear()
		run.rng.seed = 500 + i
		var cards: Array = s.make_spoils_offer().filter(func(o: Dictionary) -> bool: return o.kind == "edict")
		ok = ok and s.edict_offer.size() == 3 and cards.size() >= 2 and cards.any(func(o: Dictionary) -> bool: return (o.card as CardData).tags.has("shadow"))
	_check(ok, "3장 가운데 칙령 2장 이상 · 가장 많이 건 태그가 꼭 하나 (60번)")
	var first: PackedStringArray = s.edict_offer.duplicate()
	s.make_spoils_offer()
	_check(s.edict_offer == first, "다시 열어도 같은 3장")
	# 칸 → 서랍 → 불태우기
	s.edict_set.wear(["sharp_fangs"])
	s.edict_set.drawer.clear()
	for id: String in ["dread_aura", "hungry_night"]:
		s.edict_offer = PackedStringArray(["edict:" + id])
		s.picks_left = 1
		s.pick_spoil("edict:" + id)
	_check(s.edict_slots() == 2 and s.edicts == ["sharp_fangs", "dread_aura"] and s.edict_set.drawer == ["hungry_night"], "빈 칸 → 없으면 서랍 (칸 %d)" % s.edict_slots())
	s.edict_set.drawer.assign(["hungry_night", "practiced_cough", "decree:festival", "busy_hands"])
	s.edict_offer = PackedStringArray(["edict:kneel"])
	s.picks_left = 1
	run.blood = 0
	_check(s.spoil_needs_target("edict:kneel") and not s.pick_spoil("edict:kneel") and s.pick_spoil("edict:kneel", "sharp_fangs") and s.edicts == ["kneel", "dread_aura"] and run.blood == 10, "다 차면 하나를 불태우고 그 자리에 (피 +10)")
	s.edict_offer = PackedStringArray(["edict:kneel"])
	s.picks_left = 1
	_check(s.pick_spoil("edict:kneel") and is_equal_approx(s.edict_value("kneel"), 6.0), "같은 칙령 또 → 「+」 ×1.5")
	# 거울
	s.edict_set.plus.clear()
	s.edict_set.wear(["mirror_edict", "sharp_fangs"])
	_check(s.edict_set.effective() == ["sharp_fangs"] and s.place_edict("mirror_edict", 1) and is_equal_approx(s.edict_value("sharp_fangs"), 4.0) and s.edict_tag_level("blood") == 2, "거울: 첫 칸이면 쉬고, 앞 칸을 태그까지 한 번 더")
	# 태그 단계
	s.edict_set.wear(["sharp_fangs", "hungry_night", "blood_cycle"])
	_check(s.edict_tag_level("blood") == 3 and s.edict_set.title() == "피의 군주", "같은 태그 3장 → 칭호")
	# 지금 빌드에 어떻게 맞나
	s.edict_set.wear(["practiced_cough", "wind_excuse"])
	_check(s.fit_line("accomplice_village").contains("보이지 않는 영주") and s.fit_line("kneel").contains("그림자 2장"), "전리품 한 줄: 「%s」 / 「%s」" % [s.fit_line("accomplice_village"), s.fit_line("kneel")])
	# 저장 왕복 · 없어진 칙령은 조용히 버림
	s.edict_set.drawer.assign(["decree:amnesty", "hungry_night"])
	s.edict_set.plus.assign(["practiced_cough"])
	s.edict_offer = PackedStringArray(["edict:dread_aura", "decree:levy", "refine"])
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(loaded.spoils.edicts == s.edicts and loaded.spoils.edict_set.drawer == s.edict_set.drawer and loaded.spoils.edict_set.is_plus("practiced_cough") and loaded.spoils.edict_offer == s.edict_offer, "저장 왕복")
	var old: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	old.spoils.edict_set = {"battle": ["sharp_fangs", "hunt_journal", "dread_aura"], "home": ["stone_roads", "busy_hands"], "drawer": ["wide_storage"], "plus": ["hunt_journal"], "growth": {"hunt_journal": 3}, "drawer_bought": 0}
	old.spoils.edict_offer = ["edict:cold_gaze", "refine"]
	var shadow: Dictionary = old.duplicate(true)  # 걸어 둔 「그림자 군주」 (없앤 칙령)도 조용히 빠짐
	shadow.spoils.edict_set = {"worn": ["sharp_fangs", "shadow_lord"], "drawer": ["shadow_lord", "busy_hands"], "plus": ["shadow_lord"]}
	shadow.spoils.edict_offer = ["edict:shadow_lord", "refine"]
	var calm := RunState.from_dict(run.plan, shadow)
	_check(calm.spoils.edicts == ["sharp_fangs"] and calm.spoils.edict_set.drawer == ["busy_hands"] and calm.spoils.edict_set.plus.is_empty() and calm.spoils.edict_offer.is_empty() and not calm.make_night_map().no_fog, "옛 저장의 「그림자 군주」: 조용히 빠지고 밤이 시작됨")
	var back := RunState.from_dict(run.plan, old)
	_check(back.spoils.edicts == ["sharp_fangs", "dread_aura"] and back.spoils.edict_set.drawer == ["busy_hands"] and back.spoils.edict_set.plus.is_empty() and back.spoils.edict_offer.is_empty(), "칸이 둘로 나뉘던 저장: 없어진 칙령은 버리고 넘친 것은 서랍 (%s · %s)" % [back.spoils.edicts, back.spoils.edict_set.drawer])


## 하루에 한 장만 내림 (cards.md 2장) · 칸이 열리는 때
func _test_swap() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var s: Spoils = run.spoils
	t.day = 3
	t.minute = 100
	_check(s.edict_slots() == 2 and s.locked_slots().size() == 3, "3일: 2칸, 열 칸 셋 %s" % [s.locked_slots()])
	s.edict_set.wear(["sharp_fangs", "hungry_night"])
	s.edict_set.drawer.assign(["practiced_cough", "wind_excuse", "kneel"])
	_check(s.equip_edict("practiced_cough", "sharp_fangs") and s.edicts == ["practiced_cough", "hungry_night"] and s.edict_set.drawer.has("sharp_fangs") and not s.swap_left(), "한 장 내리고 다른 한 장")
	_check(not s.equip_edict("wind_excuse", "hungry_night") and not s.unequip_edict("hungry_night"), "같은 날 두 장째는 못 내림")
	_check(s.equip_edict("sharp_fangs", "practiced_cough") and s.swap_left(), "먹이 마르기 전이면 되돌리고, 몫도 돌아옴")
	s.equip_edict("practiced_cough", "sharp_fangs")
	t.minute += 300
	_check(not s.equip_edict("sharp_fangs", "practiced_cough"), "저녁에는 아침에 바꾼 것을 되돌릴 수 없음 (낮 칙령과 밤 칙령을 매일 갈아 끼우지 못함)")
	t.day = 4
	_check(s.equip_edict("wind_excuse", "hungry_night"), "다음 날엔 다시 한 장")
	t.day = 5
	_check(s.edict_slots() == 3 and s.equip_edict("kneel") and s.edicts.size() == 3 and s.swap_left(), "빈 칸에 거는 것은 몫을 안 씀")
	t.stage = 2
	run.field_flags["gate:east"] = true
	_check(s.edict_slots() == 5 and s.locked_slots().is_empty(), "승급 · 바르그까지 5칸")


## 24장 모두 하는 일이 실제로 켜지나. 여기서 본 카드를 모아 빠진 것이 없는지 셈
func _test_all_effects() -> void:
	var run := _field_run()
	var t: TerritoryLogic = run.territory
	var s: Spoils = run.spoils
	var seen: Dictionary = {}
	var put: Callable = func(ids: Array) -> void:
		s.edict_set.wear(ids)
		for id: String in ids:
			seen[id] = true
	var dawn: Callable = func() -> void: t._edicts_new_day([] as Array[String])
	var attack: Callable = func(lord: bool) -> int:
		var data: UnitData = _data("미라벨" if lord else "하겐", 100, 100, {"is_lord": lord})
		run._apply_edict_stats(data)
		return data.attack
	var plain: NightMapLogic = run.make_night_map()
	t.gold = 300
	t.blood = 20
	t.suspicion = 40
	for p: Dictionary in t.book.people:
		p.skills = {"wood": 2}
	# 피
	var meal: int = t.rules.meal_lord_by_stage[0]
	put.call(["hungry_night"])
	run.make_night_map()
	_check(t.lord_meal() == 0 and is_equal_approx(run.thirst_gauge, 14.0), "굶주린 밤: 식사 0 · 갈증 14 / 40")
	put.call(["blood_pact"])
	_check(t.lord_meal() == meal + 2 and is_equal_approx(float(s.edict_battle_values().blood_pact), 30.0), "핏빛 계약: 식사 +2 · 재사용 −30%")
	# 번영
	put.call(["busy_hands"])
	_check(is_equal_approx(t.edict_build_mult(), 0.75), "부지런한 망치")
	put.call(["bonfire_festival"])
	var scale: int = t.rule_scale
	dawn.call()
	_check(t.rule_scale == scale + 2, "광장 축제: 새벽 저울 +2")
	put.call(["night_workshop"])
	_check(is_equal_approx(t.edict_production_mult(), 1.25), "밤샘 공방")
	put.call(["golden_ledger"])
	_check(attack.call(true) == 106 and is_equal_approx(t.edict_production_mult(), 1.06), "황금 장부: 금화 300 → 둘 다 +6%")
	while t.book.people.size() < 2:
		t.book.add(t.book.make("rescued"))
	t.book.people[0].skills = {"wood": 3}
	t.book.people[1].skills = {"smith": 4}
	put.call(["guild_charter"])
	_check(attack.call(false) == 102 and is_equal_approx(t.edict_production_mult(), 1.06), "길드 헌장: ★3 두 명")
	# 그림자
	put.call(["practiced_cough"])
	_check(LieThread.cough(run) == 3, "연습한 기침")
	run.field_flags["lie:open"] = true
	t.suspicion = 40
	LieThread.answer_react(run, "witness:0", "soft")
	_check(t.suspicion == 40 - t.rules.lie_react_cut - 3, "… 웃어넘기면 의심이 3 더 내려감 (%d)" % t.suspicion)
	put.call(["outside_dawn"])
	var night: NightMapLogic = run.make_night_map()
	t.suspicion = 10
	dawn.call()
	_check(night.night_length == plain.night_length + 120 and t.suspicion > 10, "관 밖의 새벽: 밤 +2시간 · 의심 +")
	put.call(["accomplice_village"])
	_check(is_equal_approx(s.night_suspicion_mult(), 1.0), "공범의 마을: 마을이 아직 안 믿으면 그대로")
	run.field_flags["lie:trust"] = 2
	_check(is_equal_approx(s.night_suspicion_mult(), 0.5), "… 믿는 말 2 → 밤 의심 절반")
	# 군림
	t.curfew_scaled = false
	put.call(["iron_curfew"])
	scale = t.rule_scale
	dawn.call()
	dawn.call()
	_check(t.rule_scale == scale - 10 and is_equal_approx(s.night_suspicion_mult(), 0.75), "철의 통금: 저울 −10 한 번 · 밤 의심 −25%")
	put.call(["blood_oath"])
	_check(attack.call(false) == 112 and attack.call(true) == 100 and is_equal_approx(float(s.edict_battle_values().blood_oath_cost), 10.0), "피의 서약")
	put.call(["rumor_master"])
	t.suspicion = 45
	_check(is_equal_approx(float(s.edict_battle_values().rumor_master), 12.0), "소문의 주인: 의심 45 → +12%")
	t.rule_scale = -60
	put.call(["dread_aura"])
	_check(is_equal_approx(float(s.edict_battle_values().dread_aura), 8.0), "공포의 기운: 공포의 길 8초")
	t.rule_scale = 60
	put.call(["benevolent_lord"])
	run.prayer_spent = true
	var words: String = Spoils.load_edict("benevolent_lord").effect_text  # 카드 글의 숫자 = 실제 값
	_check(words.contains("HP가 %d%%" % roundi((load("res://data/battle/rules.tres") as BattleRules).prayer_hp * 100.0)) and words.contains("HP %d%% 보호막" % run.plan.scale_prayer_shield) and words.contains("전투마다"), "자애로운 영주: 영지의 기도가 무엇인지 적힘 (%s)" % words)
	_check(is_equal_approx(float(s.edict_battle_values().benevolent_lord), 50.0) and s.edict_battle_values().has("land_prayer"), "자애로운 영주: 회복 +50% · 기도가 전투마다")
	t.rule_scale = 0
	# 칭호
	put.call(["busy_hands", "guild_charter", "bonfire_festival"])
	scale = t.rule_scale
	dawn.call()
	_check(t.rule_scale == scale + 4 and is_equal_approx(t.edict_production_mult(), 1.16), "황금 시대: 저울 +2 (축제 +2 따로) · 생산 +10% (길드 헌장 +6% 따로)")
	put.call(["iron_curfew", "blood_oath", "kneel"])
	scale = t.rule_scale
	dawn.call()
	_check(t.rule_scale == scale - 2 and int(s.edict_battle_values().tag_dominion) == 3, "절대 군주: 저울 −2")
	put.call(["practiced_cough", "wind_excuse", "accomplice_village"])
	t.suspicion = 20
	dawn.call()
	_check(t.suspicion == 17, "보이지 않는 영주: 새벽 의심 −3")
	_test_battle_effects(seen)
	put.call(["mirror_edict"])
	var missing: Array = Spoils.all_edicts().map(func(c: CardData) -> String: return c.id).filter(func(id: String) -> bool: return not seen.has(id))
	_check(missing.is_empty(), "24장 모두 봄 %s" % [missing])


func _data(unit_name: String, hp: int, atk: int, props: Dictionary = {}) -> UnitData:
	var d: UnitData = (load("res://data/enemies/bandit.tres") as UnitData).duplicate()
	d.display_name = unit_name
	d.id = unit_name
	d.max_hp = hp
	d.attack = atk
	d.speed = 0.001
	d.humanoid = true
	d.gear_options = []
	for key: String in props:
		d.set(key, props[key])
	return d


## 가만히 선 적 · 흔들림 없는 규칙의 전투. 모닥불 (640, 250)
func _fight(edicts: Dictionary, foe_hp: PackedInt32Array) -> DarkBattleLogic:
	var d: DarkRules = DarkRules.kept().duplicate()
	for key: String in ["damage_variance", "crit_chance", "spawn_jitter", "attack_start_jitter"]:
		d.set(key, 0.0)
	d.enemy_hp_mult = 1.0
	d.unnoticed_seconds = 999.0
	var enc := EncounterData.new()
	enc.party.assign([_data("영주", 150, 20, {"is_lord": true, "gear_options": []}), _data("하겐", 100, 10)])
	enc.party_cards = PackedStringArray(["dh_veil|dh_whisper|dh_bless"])
	for i in foe_hp.size():
		enc.enemies.append(_data("도적%d" % i, foe_hp[i], 10))
	enc.carried_blood = 5
	enc.edicts = edicts
	var logic := DarkBattleLogic.from_encounter(enc, null, d)
	logic.rng.seed = 1
	logic.start()
	return logic


func _test_battle_effects(seen: Dictionary) -> void:
	for id: String in ["sharp_fangs", "blood_cycle", "undying_coffin", "wind_excuse", "kneel", "mist_chalice", "silent_wings", "hurled_warning"]:
		seen[id] = true
	var foes: Callable = func(l: DarkBattleLogic) -> Array: return l.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())
	var dark := Vector2(200, 250)
	var fire := Vector2(640, 250)
	# 송곳니 · 고개를 들지 마라 · 피의 군주
	var l := _fight({"sharp_fangs": 2.0, "kneel": 4.0, "tag_blood": 3}, [10, 30, 500])
	var row: Array = foes.call(l)
	for i in 3:
		(row[i] as DarkUnit).pos = dark + Vector2(0, i * 60 - 60)
	var had: int = l.carried_blood
	l.snatch(row[0])
	_check(l.carried_blood == had + l.dark.snatch_kill_gain + 2 and l.snatch_cd <= l.dark.edict_blood3_snatch_cd, "날카로운 송곳니 +2 · 피의 군주: 손이 바로 (%.1f초)" % l.snatch_cd)
	l.snatch_cd = 0.0
	l.carried_blood = 3
	had = l.carried_blood
	l.snatch(row[1])
	_check(l.carried_blood == had + l.dark.snatch_kill_gain and (row[2] as DarkUnit).frozen <= 0.0, "… 송곳니는 전투마다 한 번 · 가장 센 적이 아니면 안 굳음")
	var k := _fight({"kneel": 4.0}, [20, 500])
	row = foes.call(k)
	(row[1] as DarkUnit).hp = 1
	(row[1] as DarkUnit).pos = dark
	k.snatch(row[1])
	_check((row[0] as DarkUnit).frozen >= 4.0, "고개를 들지 마라: 가장 센 적을 쓰러뜨리면 4초 굳음")
	# 바람 탓 · 보이지 않는 영주
	var w := _fight({"wind_excuse": 1.0, "tag_shadow": 3}, [900, 900, 900])
	row = foes.call(w)
	for i in 3:
		(row[i] as DarkUnit).pos = fire + Vector2(i * 30, 0)
	_check(w.unit_lit(row[0]) and not w.would_expose(row[0]), "바람 탓: 첫 불빛 속 손은 안 드러난다고 미리 보임")
	w.snatch(row[0])
	_check(w.lit_snatches == 0 and not foes.call(w).any(func(u: DarkUnit) -> bool: return u.fleeing) and w.would_expose(row[0]), "… 드러나지 않고 목격자도 없음 · 두 번째부터는 드러남")
	w._make_witnesses([row[1], row[2]] as Array[DarkUnit])
	_check((row[1] as DarkUnit).frozen >= w.dark.witness_freeze + 1.4, "보이지 않는 영주: 본 사람이 1.5초 더 굳음 (%.1f)" % (row[1] as DarkUnit).frozen)
	# 순환 · 소문 · 절대 군주
	var c := _fight({"blood_cycle": 12.0}, [900])
	var base: int = c.snatch_damage()
	c.cycle_pending = 24.0
	_check(c.snatch_damage() > base, "피의 순환")
	var r := _fight({"rumor_master": 20.0, "tag_dominion": 3}, [900])
	row = foes.call(r)
	var gossip: int = r.snatch_damage(row[0])
	(row[0] as DarkUnit).clear_statuses() if row[0].has_method("clear_statuses") else null
	r.add_status(row[0], BattleTypes.Status.WEAKEN, 5.0)
	_check(gossip > base and r.snatch_damage(row[0]) > gossip, "소문의 주인 (%d → %d) · 절대 군주: 약화된 적 +40%% (%d)" % [base, gossip, r.snatch_damage(row[0])])
	# 스킬과 이어지는 칙령: 한 획 · 피안개 · 장막 · 내던지기 · 피의 가호
	var fang := _fight({"sharp_fangs": 2.0}, [1, 500])
	row = foes.call(fang)
	(row[0] as DarkUnit).pos = dark
	(row[1] as DarkUnit).pos = Vector2(800, 400)
	had = fang.carried_blood
	fang._stroke(dark - Vector2(60, 0), dark + Vector2(60, 0), 1.0)
	_check(not (row[0] as DarkUnit).is_active() and fang.carried_blood == had + 2, "날카로운 송곳니: 한 획으로 쓰러뜨려도 +2")
	var mist := _fight({"mist_chalice": 1.0}, [1, 1])
	row = foes.call(mist)
	(row[0] as DarkUnit).pos = dark
	(row[1] as DarkUnit).pos = Vector2(800, 400)
	mist.dark_zones.append({"pos": dark, "radius": 90.0, "life": 8.0, "bleed": 1.0, "thrown": []})
	had = mist.carried_blood
	mist.damage(row[1], 99, null, {})
	_check(mist.carried_blood == had, "안개가 마신 피: 안개 밖은 그대로")
	mist.damage(row[0], 99, null, {})
	_check(mist.carried_blood == had + 1, "… 안개 안에서 쓰러지면 +1")
	var wings := _fight({"silent_wings": 40.0}, [900])
	var slow: float = wings.snatch_cooldown()
	wings._veil()
	_check(is_equal_approx(wings.snatch_cooldown(), slow * 0.6), "날개 밑의 침묵: 장막 동안 재사용 −40%")
	wings._tick_lord_effects(wings.dark.veil_seconds + 0.1)
	_check(is_equal_approx(wings.snatch_cooldown(), slow), "… 장막이 끝나면 그대로")
	var hurl := _fight({"hurled_warning": 4.0}, [900, 900, 900])
	row = foes.call(hurl)
	(row[0] as DarkUnit).pos = dark
	(row[1] as DarkUnit).pos = dark + Vector2(80, 0)
	(row[2] as DarkUnit).pos = Vector2(800, 400)
	hurl._throw(row[0], Vector2(200, 0))
	for i in 40:
		if (row[0] as DarkUnit).fly != Vector2.ZERO:
			hurl._tick_throw(row[0], 0.1)
	var weak: Array = row.map(func(u: DarkUnit) -> bool: return u.has_status(BattleTypes.Status.WEAKEN))
	_check(weak == [true, true, false], "던져진 본보기: 던진 적과 부딪힌 적만 약화 %s" % [weak])
	var cup := _fight({"benevolent_lord": 50.0}, [900])
	_check(cup.bless_amount() == roundi(cup.dark.bless_heal * 1.5), "자애로운 영주: 회복 +50%% (%d)" % cup.bless_amount())
	# 관
	var g := _fight({"undying_coffin": 30.0}, [900])
	g.get_lord().hp = 1
	g._hit_lord(foes.call(g)[0], g.get_lord())
	_check(g.coffin_used and g.get_lord().hp == 45 and g.thirst_ratio() >= 1.0, "불사의 관: HP 30%% · 갈증 가득 (%d)" % g.get_lord().hp)


func _test_other_data() -> void:
	var canteen: BuildingData = load("res://data/buildings/canteen.tres")
	_check(canteen != null and canteen.size == Vector2i(6, 6) and canteen.talent_slot and canteen.fit_job == "cook", "식당: 6×6 (C-178), 배치 칸, 마르타")
	var fest: CardData = load("res://data/cards/bonfire_festival.tres")
	_check(fest != null and fest.when == CardData.When.DAY and fest.tags.has("prosperity") and is_equal_approx(fest.value, 3.0), "광장 축제: ☀ 낮, 번영 태그, 기분 +3")
	var blade: EquipmentData = load("res://data/equipment/iron_blade.tres")
	_check(blade != null and blade.slot == EquipmentData.Slot.WEAPON and blade.attack == 3 and blade.cost_materials.get("ore") == 2, "철 칼: 무기, 공격 +3, 철광석 2 (C-280)")
	var potion: ItemData = load("res://data/items/potion_small.tres")
	var flask: ItemData = load("res://data/items/fire_flask.tres")
	var hide: ItemData = load("res://data/items/hide.tres")
	_check(potion.battle_ready and potion.heal == 40, "하급 회복약: 전투에서 HP 40")
	_check(flask != null and not flask.battle_ready and flask.effect == "damage_fire", "화염병: 데이터는 있지만 전투 효과는 아직")
	_check(hide != null and hide.kind == ItemData.Kind.MATERIAL, "가죽: 재료")
	# 초 단위 데이터 (C-051)
	var drain: SkillData = load("res://data/skills/drain_slash.tres")
	_check(drain.weight == 2 and is_equal_approx(drain.cooldown_sec, 6.0), "흡혈 베기: 무게 2 · 재사용 6초")
	var hammer: SkillData = load("res://data/skills/hammer_stun.tres")
	_check(is_equal_approx(hammer.cooldown_sec, 18.0) and hammer.effects.any(func(e: SkillEffect) -> bool: return e.effect == BattleTypes.Effect.STUN and is_equal_approx(e.seconds, 2.5)) and hammer.ai_condition == BattleTypes.AiCondition.ENEMY_CASTING, "망치 내려치기: 대기 18초 · 기절 2.5초 · 예고 중인 적")
	var loan: SkillData = load("res://data/skills/ap_loan.tres")
	var wolf: UnitData = load("res://data/enemies/wolf.tres")
	var fang: UnitData = load("res://data/enemies/ash_fang.tres")
	var lord: UnitData = load("res://data/units/lord.tres")
	_check(is_equal_approx(wolf.beat, 3.0) and is_equal_approx(fang.beat, 2.0) and is_equal_approx(lord.beat, 2.0), "박자: 일반 적 3초 · 보스 2초 · 아군 2초")
	_check(lord.levelup_skills.has("blood_frenzy"), "영주 후보에 광란")
	var smoke: ItemData = load("res://data/items/smoke_bomb.tres")
	_check(not smoke.battle_ready, "연막탄: 도망이 없어져 전투에서 못 씀")


func _test_josa() -> void:
	_check(BattleTypes.josa("영주", "이", "가") == "영주가", "받침 없음 → 가")
	_check(BattleTypes.josa("대장장이", "이", "가") == "대장장이가", "대장장이가")
	_check(BattleTypes.josa("사냥꾼", "을", "를") == "사냥꾼을", "받침 있음 → 을")
	_check(BattleTypes.josa("출혈", "으로", "로") == "출혈로" and BattleTypes.josa("독침", "으로", "로") == "독침으로", "ㄹ 받침 → 로")


## data/items/ 아이템마다 assets/pixel/icons/<id>.png 그림이 있음 + 장신구 · 칙령 공통 그림
func _test_item_icons() -> void:
	var missing: PackedStringArray = []
	var count: int = 0
	for file: String in DirAccess.get_files_at("res://data/items"):
		if not file.ends_with(".tres"):
			continue
		count += 1
		if PixelArt.icon(file.get_basename()) == null:
			missing.append(file.get_basename())
	_check(count > 0 and missing.is_empty(), "아이템 %d개 모두 그림 있음%s" % [count, "" if missing.is_empty() else " (없음: %s)" % ", ".join(missing)])
	_check(PixelArt.icon(LootGrid.icon_id("ring_x", "accessory")) != null and PixelArt.icon(LootGrid.icon_id("x", "edict")) != null, "장신구 · 칙령 공통 그림")
