extends SceneTree
## 칙령 카드 (C-047 · C-055 · C-297) · 건물 · 장비 · 아이템 데이터 · 조사.
## 실행: python tests/run_tests.py edicts

var _failures: int = 0


func _init() -> void:
	_run("칙령 카드 (C-047)", _test_edicts)
	_run("칙령 전투 칸 · 영지 칸 (C-297)", _test_edict_sides)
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


## 칙령 · 밤의 전리품 (cards.md · rewards.md, C-055): 40장 · 태그 4 · 전리품 3장 · 서랍 · 불태우기 · 「+」 · 성장 · 거울 · 포고 · 저장
func _test_edicts() -> void:
	var run := _new_run()
	var all: Array[CardData] = Spoils.all_edicts()
	_check(all.size() == 40, "칙령 40장 (실제 %d)" % all.size())
	var per_tag: Dictionary = {}
	for card in all:
		per_tag[card.tags[0]] = int(per_tag.get(card.tags[0], 0)) + 1
	_check(per_tag == {"blood": 10, "prosperity": 10, "shadow": 10, "dominion": 10}, "태그 4 × 10장 (%s)" % str(per_tag))
	var specials: Array = all.filter(func(c: CardData) -> bool: return c.special != CardData.Special.NONE)
	_check(specials.size() == 8, "특별한 카드 8장: 성장 3 · 대가 4 · 복사 1 (실제 %d)" % specials.size())
	# 전리품 3장: 최소 1장은 칙령, 다시 열어도 같음
	run.spoils.picks_left = 1
	run.spoils.night_wins = 2
	var always_edict: bool = true
	for i in 40:
		run.spoils.edict_offer.clear()
		run.rng.seed = 500 + i
		var offer: Array[Dictionary] = run.spoils.make_spoils_offer()
		always_edict = always_edict and offer.size() == 3 and offer.any(func(o: Dictionary) -> bool: return o.kind == "edict")
	_check(always_edict, "전리품 3장, 최소 1장은 칙령 (40번)")
	var first: PackedStringArray = run.spoils.edict_offer.duplicate()
	run.spoils.make_spoils_offer()
	_check(run.spoils.edict_offer == first, "다시 열어도 같은 3장")
	run.blood = 25
	_check(run.spoils.reroll_edict() and run.blood == 5 and not run.spoils.reroll_edict(), "다시 뽑기 피 20, 모자라면 못 함")
	# 칸 → 서랍 → 불태우기
	run.spoils.edict_offer = PackedStringArray(["edict:sharp_fangs"])
	_check(run.spoils.pick_spoil("edict:sharp_fangs") and run.spoils.edicts == ["sharp_fangs"] and run.spoils.picks_left == 0, "칙령 1장 → 장착 칸으로")
	run.spoils.edict_set.wear(["lord_of_thirst", "iron_curfew", "dread_aura"])
	run.spoils.picks_left = 1
	run.spoils.edict_offer = PackedStringArray(["edict:bat_swarm"])
	_check(run.spoils.pick_spoil("edict:bat_swarm") and run.spoils.edict_set.drawer == ["bat_swarm"], "칸이 차면 서랍으로")
	run.spoils.edict_set.drawer.assign(["bat_swarm", "sebas_wit", "decree:festival", "tithe_box"])
	run.spoils.edict_offer = PackedStringArray(["edict:cold_gaze"])
	run.spoils.picks_left = 1
	_check(run.spoils.spoil_needs_target("edict:cold_gaze") and not run.spoils.pick_spoil("edict:cold_gaze"), "칸 · 서랍이 다 차면 불태울 것을 골라야 함")
	run.blood = 0
	_check(run.spoils.burn_targets(run.spoils.spoil_info("edict:cold_gaze")) == ["lord_of_thirst", "dread_aura", "bat_swarm", "sebas_wit", "decree:festival", "tithe_box"] and not run.spoils.pick_spoil("edict:cold_gaze", "iron_curfew") and run.spoils.edict_set.home == ["iron_curfew"],
		"불태울 것 = 같은 쪽 칸 + 서랍, 영지 칸 칙령은 없음 (C-297)")
	_check(run.spoils.pick_spoil("edict:cold_gaze", "lord_of_thirst") and run.spoils.edicts == ["cold_gaze", "dread_aura", "iron_curfew"] and run.blood == 10, "불태우기: 그 자리에 새 칙령, 피 +10")
	# 같은 카드 또 → 「+」 (효과 ×1.5)
	run.spoils.edict_offer = PackedStringArray(["edict:cold_gaze"])
	run.spoils.picks_left = 1
	_check(run.spoils.pick_spoil("edict:cold_gaze") and run.spoils.edict_set.is_plus("cold_gaze") and is_equal_approx(run.spoils.edict_value("cold_gaze"), 7.5), "같은 칙령 또 → 「+」 효과 ×1.5 (5 → 7.5초)")
	_check(not run.spoils.make_spoils_offer().any(func(o: Dictionary) -> bool: return o.entry == "edict:cold_gaze") or run.spoils.edict_offer.is_empty(), "「+」까지 끝난 칙령은 다시 안 나옴")
	# 칙령 다듬기
	run.spoils.edict_offer = PackedStringArray(["refine"])
	run.spoils.picks_left = 1
	_check(run.spoils.spoil_needs_target("refine") and run.spoils.pick_spoil("refine", "dread_aura") and run.spoils.edict_set.is_plus("dread_aura"), "칙령 다듬기: 장착 칙령 하나 「+」")
	# 포고: 서랍에 들어가고, 쓰면 사라짐
	run.spoils.edict_set.drawer.assign(["bat_swarm"])
	run.spoils.edict_offer = PackedStringArray(["decree:night_march"])
	run.spoils.picks_left = 1
	_check(run.spoils.pick_spoil("decree:night_march") and run.spoils.drawer_decrees() == ["night_march"], "포고는 서랍으로")
	_check(run.spoils.use_decree("night_march") != "" and run.decree_night_minutes == 120 and run.spoils.drawer_decrees().is_empty(), "야간 행군령: 오늘 밤 +2시간, 서랍에서 사라짐")
	# 장착 ↔ 서랍
	_check(not run.spoils.equip_edict("bat_swarm", "iron_curfew") and run.spoils.equip_edict("bat_swarm", "cold_gaze") and run.spoils.edicts[0] == "bat_swarm" and run.spoils.edict_set.drawer == ["cold_gaze"], "서랍 칙령과 장착 칙령 자리 바꾸기")
	_check(run.spoils.unequip_edict("dread_aura") and run.spoils.edicts.size() == 2 and run.spoils.edict_set.drawer.has("dread_aura"), "장착 칙령을 서랍으로")
	# 태그 2 · 4 · 6
	run.spoils.edict_set.wear(["sharp_fangs", "lord_of_thirst", "dread_aura"])
	_check(run.spoils.edict_tag_level("blood") == 2 and run.spoils.edict_tag_level("dominion") == 0, "피 2장 → 2장 보너스")
	run.spoils.edict_set.wear(["sharp_fangs", "lord_of_thirst", "undying_coffin", "dread_aura"])
	_check(run.spoils.edict_tag_level("blood") == 2, "피 3장은 아직 2장 보너스")
	run.spoils.edict_set.wear(["sharp_fangs", "lord_of_thirst", "undying_coffin", "hungry_night", "blood_cycle", "tithe_box"])
	_check(run.spoils.edict_tag_level("blood") == 6, "피 6장 → 칭호 「피의 군주」")
	# 거울 칙령: 바로 왼쪽 칸 복사 (태그도)
	run.spoils.edict_set.plus.clear()
	run.spoils.edict_set.wear(["sharp_fangs", "mirror_edict", "dread_aura"])
	_check(run.spoils.edict_set.battle.size() == 3 and is_equal_approx(run.spoils.edict_value("sharp_fangs"), 20.0) and run.spoils.edict_tag_level("blood") == 2, "거울 칙령: 송곳니 두 번 (흡혈 +20%) · 피 태그 2장")
	_check(run.spoils.move_edict("mirror_edict", 1) and is_equal_approx(run.spoils.edict_value("dread_aura"), 10.0) and is_equal_approx(run.spoils.edict_value("sharp_fangs"), 10.0), "자리를 옮기면 다른 칙령을 복사")
	run.spoils.edict_set.wear(["mirror_edict", "sharp_fangs"])
	_check(run.spoils.edict_set.effective() == ["sharp_fangs"], "맨 왼쪽 거울은 쉼")
	# 제단 칸 (C-113): 칙령끼리 자리 바꿈 · 빈 칸이면 맨 뒤로
	run.spoils.edict_set.wear(["sharp_fangs", "dread_aura", "mirror_edict"])
	_check(run.spoils.place_edict("mirror_edict", CardData.Slot.BATTLE, 0) and run.spoils.edicts == ["mirror_edict", "dread_aura", "sharp_fangs"], "제단: 다른 칙령 칸에 놓으면 자리 바꿈")
	_check(run.spoils.place_edict("mirror_edict", CardData.Slot.HOME, 0) and run.spoils.edict_set.battle == ["dread_aura", "sharp_fangs"] and run.spoils.edict_set.home == ["mirror_edict"], "「둘 다」 칙령은 다른 쪽 빈 칸으로 (C-297)")
	_check(not run.spoils.place_edict("dread_aura", CardData.Slot.HOME, 0) and not run.spoils.place_edict("mirror_edict", CardData.Slot.BATTLE, 0), "전투 칙령은 영지 칸에 못 놓고, 영지 칸의 거울과 자리도 못 바꿈 (C-297)")
	_check(not run.spoils.place_edict("dread_aura", CardData.Slot.BATTLE, 2), "제단: 안 열린 칸엔 못 놓음")
	# 성장: 사냥 일지 정예 · 보스마다 +2% (최대 20%)
	run.spoils.edict_set.wear(["hunt_journal"])
	run.spoils.edict_set.grow("hunt_journal", 3)
	_check(is_equal_approx(run.spoils.edict_value("hunt_journal"), 6.0), "사냥 일지 3번 → +6%")
	run.spoils.edict_set.grow("hunt_journal", 50)
	_check(is_equal_approx(run.spoils.edict_value("hunt_journal"), 20.0), "최대 20%")
	# 서재: 서랍 넓히기 피 30 → 60 (C-306)
	run.blood = 100
	_check(run.spoils.drawer_slots() == 4 and run.spoils.buy_drawer_slot() and run.spoils.buy_drawer_slot() and run.spoils.drawer_slots() == 6 and run.blood == 10 and not run.spoils.buy_drawer_slot(), "서랍 4 → 5 (피 30) → 6 (피 60)")
	# 금색 보장: 7승 밤은 희귀 이상 1장 (C-129)
	var all_gold: bool = true
	for i in 30:
		run.spoils.edict_set.wear([])
		run.spoils.edict_offer.clear()
		run.spoils.night_wins = 7
		run.rng.seed = 100 + i
		var spoils: Array[Dictionary] = run.spoils.make_spoils_offer()
		all_gold = all_gold and spoils.any(func(o: Dictionary) -> bool: return o.card != null and (o.card as CardData).grade >= BattleTypes.Grade.RARE)
	_check(all_gold, "7승 밤은 금색 칙령 1장 보장 (30번, C-129)")
	# C-059: 현상수배 처치 밤도 금색 보장, 칙령 약 절반 (없는 종류 몫은 칙령으로)
	for flag in ["bounty_tonight"]:
		var gold_ok: bool = true
		for i in 20:
			run.spoils.edict_set.wear([])
			run.spoils.edict_offer.clear()
			run.spoils.night_wins = 1
			run.set(flag, true)
			run.rng.seed = 300 + i
			gold_ok = gold_ok and run.spoils.make_spoils_offer().any(func(o: Dictionary) -> bool: return o.card != null and (o.card as CardData).grade >= BattleTypes.Grade.RARE)
			run.set(flag, false)
		_check(gold_ok, "%s → 금색 칙령 1장 보장 (C-059)" % flag)
	var kinds: Dictionary = {}
	for i in 2000:
		var k: String = run.spoils._pick_spoil_kind([] as Array[String])
		kinds[k] = int(kinds.get(k, 0)) + 1
	var edict_share: float = float(kinds.get("edict", 0)) / 2000.0
	_check(edict_share > 0.48 and edict_share < 0.63 and float(kinds.get("decree", 0)) / 2000.0 > 0.15 and kinds.has("trinket") and kinds.has("blueprint") and kinds.has("visitor"), "전리품 종류: 칙령 약 55%% (다듬기 대상이 없으면) · 포고 약 20%% · 장신구 · 설계도 · 찾아온 사람 모두 나옴 (%s)" % [kinds])
	# C-115: 표 값 = 등급 확률 (4승 밤 60 · 28 · 10 · 2%) — 카드 장수와 상관없음
	run.spoils.edict_set.wear([])
	run.spoils.night_wins = 4
	var grades: Dictionary = {}
	for i in 3000:
		for card_id: String in run.spoils._draw_edicts(1):
			var g: int = Spoils.load_edict(card_id).grade
			grades[g] = int(grades.get(g, 0)) + 1
	var rare_share: float = float(grades.get(BattleTypes.Grade.RARE, 0)) / 3000.0
	var common_share: float = float(grades.get(BattleTypes.Grade.COMMON, 0)) / 3000.0
	_check(rare_share > 0.075 and rare_share < 0.125 and common_share > 0.56 and common_share < 0.64 and grades.has(BattleTypes.Grade.UNIQUE),
		"칙령 등급 확률: 희귀 약 10%% · 일반 약 60%% · 유니크도 나옴 (%s)" % [grades])
	run.spoils.night_wins = 0
	_check(run.spoils._picks_for_night(true) == 0 and run.spoils._picks_for_night(false) == 0, "이긴 전투 0 → 보상 없음")
	run.spoils.night_wins = 1
	_check(run.spoils._picks_for_night(true) == 2, "보스를 잡은 밤 → 2번")
	# 저장 왕복
	run.spoils.edict_set.wear(["bat_swarm", "sebas_wit", "mirror_edict"], 1)  # 전투 1칸: 거울은 영지 칸
	run.spoils.edict_set.drawer.assign(["decree:amnesty", "tithe_box"])
	run.spoils.edict_set.plus.assign(["bat_swarm"])
	run.spoils.edict_offer = PackedStringArray(["edict:dread_aura", "decree:levy", "refine"])
	var loaded := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(loaded.spoils.edicts == run.spoils.edicts and loaded.spoils.edict_set.drawer == run.spoils.edict_set.drawer and loaded.spoils.edict_set.is_plus("bat_swarm") and loaded.spoils.edict_set.drawer_bought == 2
		and loaded.spoils.edict_offer == run.spoils.edict_offer and loaded.spoils.edict_set.home == ["sebas_wit", "mirror_edict"] and loaded.spoils.edict_tag_level("shadow") == 2 and is_equal_approx(loaded.spoils.edict_value("sebas_wit"), 4.0), "칙령 · 서랍 · 「+」 저장 → 불러오기")


## 칙령 전투 칸 · 영지 칸 (C-297): 칸 수 · 쪽 · 「둘 다」 · 거울 · 옛 저장
func _test_edict_sides() -> void:
	var B := CardData.Slot.BATTLE
	var H := CardData.Slot.HOME
	var all: Array[CardData] = Spoils.all_edicts()
	var count: Callable = func(side: CardData.Slot) -> int: return all.filter(func(c: CardData) -> bool: return c.side == side).size()
	_check(count.call(B) == 20 and count.call(H) == 15 and count.call(CardData.Slot.EITHER) == 5, "전투 20 · 영지 15 · 둘 다 5장")
	var run := _new_run()
	var got: Array = []
	for total: int in [3, 4, 5, 6]:
		run.plan = run.plan.duplicate()
		run.plan.edict_slots_base = total
		got.append([run.spoils.edict_slots_of(B), run.spoils.edict_slots_of(H)])
	_check(got == [[2, 1], [2, 2], [3, 2], [3, 3]], "총 3 ~ 6칸 → 전투 · 영지 (%s)" % [got])
	run.plan.edict_slots_base = 3
	# 얻기: 제 쪽 빈 칸 → 서랍. 「둘 다」는 전투 먼저
	for id: String in ["golden_ledger", "stone_roads", "mirror_edict", "busy_hands", "forge_ember"]:
		run.spoils.edict_offer = PackedStringArray(["edict:" + id])
		run.spoils.picks_left = 1
		run.spoils.pick_spoil("edict:" + id)
	_check(run.spoils.edict_set.battle == ["golden_ledger", "mirror_edict"] and run.spoils.edict_set.home == ["stone_roads"] and run.spoils.edict_set.drawer == ["busy_hands", "forge_ember"],
		"제 쪽 빈 칸 → 없으면 서랍 (전투 %s · 영지 %s · 서랍 %s)" % [run.spoils.edict_set.battle, run.spoils.edict_set.home, run.spoils.edict_set.drawer])
	_check(run.spoils.edict_count_text() == "전투 2/2 · 영지 1/1 · 서랍 2/4", "칸 수 한 줄 (%s)" % run.spoils.edict_count_text())
	_check(not run.spoils.equip_edict("busy_hands", "golden_ledger") and not run.spoils.equip_edict("busy_hands", "", B) and run.spoils.equip_edict("busy_hands", "stone_roads"), "같은 쪽 칙령과만 바뀜")
	# 거울은 그 쪽의 왼쪽만 · 「둘 다」는 놓은 쪽만
	_check(run.spoils.edict_set.copies("golden_ledger", B) == 2 and run.spoils.edict_set.copies("golden_ledger", H) == 0 and is_equal_approx(run.spoils.edict_set.value2_all("golden_ledger", B), 2.0), "전투 칸의 거울 → 황금 장부 공격력 두 번")
	run.spoils.edict_set.battle.assign(["sharp_fangs"])
	run.spoils.edict_set.home.assign(["busy_hands", "mirror_edict"])
	_check(run.spoils.edict_set.copies("busy_hands") == 2 and run.spoils.edict_set.copies("sharp_fangs") == 1 and run.spoils.edict_tag_level("prosperity") == 2, "영지 칸의 거울은 영지 칸의 왼쪽을 복사")
	run.spoils.edict_set.battle.assign(["sharp_fangs"])
	run.spoils.edict_set.home.assign(["mirror_edict"])
	_check(run.spoils.edict_set.effective() == ["sharp_fangs"], "그 쪽 맨 왼쪽 거울은 쉼 (다른 쪽을 복사하지 않음)")
	# 옛 저장: 한 묶음 6장 → 제 쪽 칸 → 서랍 → 넘치면 「+」 없는 낮은 등급부터 불태움
	run.spoils.edict_set.wear([])
	run.spoils.edict_set.drawer.assign(["decree:festival", "tithe_box", "cold_gaze"])
	run.spoils.edict_set.plus.assign(["tithe_box"])
	run.spoils.edict_set.growth = {"hunt_journal": 4}
	run.blood = 0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	saved.spoils.edict_set.erase("battle")
	saved.spoils.edict_set.erase("home")
	saved.spoils.edict_set["equipped"] = ["hunt_journal", "sharp_fangs", "lord_of_thirst", "undying_coffin", "mirror_edict", "sebas_wit"]
	var old := RunState.from_dict(run.plan, saved)
	_check(old.spoils.edict_set.battle == ["hunt_journal", "sharp_fangs"] and old.spoils.edict_set.home == ["mirror_edict"], "옛 저장 → 순서대로 제 쪽 칸 (전투 %s · 영지 %s)" % [old.spoils.edict_set.battle, old.spoils.edict_set.home])
	_check(old.spoils.edict_set.drawer == ["decree:festival", "tithe_box", "lord_of_thirst", "undying_coffin"] and old.blood == 20 and is_equal_approx(old.spoils.edict_value("hunt_journal"), 8.0),
		"넘친 것은 서랍 → 서랍도 넘치면 낮은 등급 2장 불태움, 피 +20 · 「+」와 성장은 그대로 (%s, 피 %d)" % [old.spoils.edict_set.drawer, old.blood])
	var again := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(again.spoils.edict_set.battle == old.spoils.edict_set.battle and again.spoils.edict_set.home == old.spoils.edict_set.home and again.spoils.edict_set.drawer == old.spoils.edict_set.drawer and again.blood == old.blood, "새 저장은 그대로 왕복")


func _test_other_data() -> void:
	var canteen: BuildingData = load("res://data/buildings/canteen.tres")
	_check(canteen != null and canteen.size == Vector2i(6, 6) and canteen.talent_slot and canteen.fit_job == "cook", "식당: 6×6 (C-178), 배치 칸, 마르타")
	var tithe: CardData = load("res://data/cards/tithe_box.tres")
	_check(tithe != null and tithe.when == CardData.When.DAY and tithe.tags.has("blood") and is_equal_approx(tithe.value, 20.0), "헌금함: ☀ 낮, blood 태그, 사혈 +20")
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
	_check(is_equal_approx(hammer.cooldown_sec, 18.0) and is_equal_approx(hammer.get_effect(BattleTypes.Effect.STUN).seconds, 2.5) and hammer.ai_condition == BattleTypes.AiCondition.ENEMY_CASTING, "망치 내려치기: 대기 18초 · 기절 2.5초 · 예고 중인 적")
	var loan: SkillData = load("res://data/skills/ap_loan.tres")
	_check(loan.get_effect(BattleTypes.Effect.CARD_CUT).value == 4 and loan.get_effect(BattleTypes.Effect.REST).value == 4, "행동력 대출: 카드 재사용 −4초 · 이자 4초")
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
