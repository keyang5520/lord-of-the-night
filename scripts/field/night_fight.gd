class_name NightFight
extends RefCounted
## 밤 지도의 전투: 핀 → 전투 요청 · 적의 세기 · 이기고 진 뒤의 정산. NightMapLogic이 하나 들고 있음 (night.fight).

## 지금 기다리는 전투 (빈 값 = 전투 없음)
var battle: Dictionary = {}

var _night: WeakRef


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)


func _n() -> NightMapLogic:
	return _night.get_ref() as NightMapLogic


## 남은 전투의 적 무리 (지금 차례)
func pin_enemies(pin: Dictionary) -> Array[String]:
	var list: Array[String] = []
	var battles: Array = pin.get("battles", [])
	var index: int = int(pin.get("index", 0))
	if index < battles.size():
		for enemy_id in String(battles[index]).split("|", false):
			list.append(enemy_id)
	var less: int = SebasErrand.drops(_n().flags, String(pin.get("site", ""))) if index == 0 else 0  # 세바스가 낮에 빼낸 적
	if _n().dread_drop > 0 and list.size() >= 3 and not pin.has("oath_rescue") and _n().dark_kind(pin) == "night":  # 칙령 「가지런한 신발」: 적어도 둘은 남음
		less = maxi(less, mini(less + _n().dread_drop, list.size() - 2))
	return SebasErrand.drop_from(list, less) if less > 0 else list


## 위험도 0~4 (C-266): 적 전투력 ÷ 파티 전투력 → 승률 어림 (BattlePower). 95% 이상 0 · 80% 이상 1 · 60% 이상 2 · 40% 이상 3 · 그 아래 4 = 위험.
## 강한 몹도 같은 셈 (적어도 1), 핵심부 결전 (연속 3판)은 적어도 3, 동료 구출은 적어도 1 · 동료가 다쳤거나 HP가 낮으면 4 (BattlePower.rescue_*)
func danger(pin: Dictionary) -> int:
	var night: NightMapLogic = _n()
	if not night.is_battle_pin(pin):
		return 0
	var skulls: int = BattlePower.rules().skulls(power_ratio(pin))
	if pin.has("oath_rescue"):  # 구출 전투: 핀의 무리보다 적이 더 몰려옴 (beats) → 적어도 해골 1, 다친 동료가 있으면 위험
		var power: BattlePower = BattlePower.rules()
		skulls = NightMapLogic.DANGER_LEVEL if night.party_weakest < power.rescue_weak_hp else maxi(skulls, power.rescue_skulls)
	return maxi(skulls, 1 if pin.has("lane") else int({"boss": 1, "core": 3}.get(String(pin.kind), 0)))


## 이 핀의 지금 차례 무리 전투력 ÷ 파티 전투력 (1.0 = 이길 확률 절반)
func power_ratio(pin: Dictionary) -> float:
	return foe_power(pin) / maxf(_party_power(), 1.0)


## 이 핀의 지금 차례 무리 전투력: 그 전투에 실제로 걸리는 적 배율까지 (C-265)
func foe_power(pin: Dictionary) -> float:
	var night: NightMapLogic = _n()
	var kind: String = night.dark_kind(pin)
	var power: float = BattlePower.rules().foes(pin_enemies(pin), pin_level(pin), foe_mult(pin), kind == "night", night.party_ids.filter(func(id: String) -> bool: return id != "lord").size())
	for id in pin_enemies(pin):  # 추적자 한 명마다 × (C-203 8-1)
		var foe: UnitData = load("res://data/enemies/%s.tres" % id)
		if foe != null and foe.light_role == "tracker":
			power *= DarkBattleLogic.load_rules().skull_tracker
	return power


## 그 전투의 적 배율 [HP, 공격력]: 서장 자리 · 결전 · 강한 몹 자리 · 초반 자리 (C-266). 그 밖의 보통 전투는 [1, 1] (전투를 여는 쪽과 해골이 같이 씀)
func foe_mult(pin: Dictionary) -> Array:
	var night: NightMapLogic = _n()
	var mult: Array = _site_mult(pin)
	var soft: float = SebasErrand.soften(night.flags, "finale_%d" % int(pin.get("index", 0)) if night.dark_kind(pin) == "finale" else night.pin_site(pin))  # 세바스가 낮에 손을 써 둔 자리
	if pin.has("lane") and night.dark_kind(pin) == "night" and mult.size() == 2:  # 이름 붙은 옆길: 보통 무리보다 한 단계 어렵게
		var lane: Array = DarkBattleLogic.load_rules().lane_mult
		mult = [float(mult[0]) * float(lane[0]), float(mult[1]) * float(lane[1])]
	return mult if soft == 1.0 or mult.size() < 2 else [float(mult[0]) * soft, mult[1]]


func _site_mult(pin: Dictionary) -> Array:
	var night: NightMapLogic = _n()
	var r: DarkRules = DarkBattleLogic.load_rules()
	var at: String = night.pin_site(pin)
	if pin.has("oath_rescue") or pin.has("prep"):
		return pin.mult
	if at == BaronPlan.rules().varg_site:
		return BaronPlan.rules().varg_mult
	if at == BaronPlan.rules().captain_site and night.dark_kind(pin) == "strong":
		return BaronPlan.rules().captain_mult
	if night.dark_kind(pin) == "finale":
		var base: Array = BaronPlan.rules().finale_mult[clampi(int(pin.get("index", 0)), 0, 2)]
		var lean: float = 1.0 + BaronPlan.rules().finale_lean * clampf(night.party_level - BaronPlan.rules().finale_par, -2.0, 2.0)  # 파티가 낮으면 조금 약하게, 높으면 조금 세게
		return [float(base[0]) * lean, float(base[1]) * lean]
	match night.dark_kind(pin):
		"prologue":
			return r.prologue_mult.get(at, pin.get("tmult", [1.0, 1.0]) if night.west_only else [1.0, 1.0])
		"finale":
			return [r.finale_hp_mult, r.finale_atk_mult]
		"strong":
			var gate: bool = String(night.map.site(at).get("role", "")) == "gate"
			return r.strong_site_mult.get(at, [r.gate_hp_mult if gate else r.strong_hp_mult, r.gate_atk_mult if gate else r.strong_atk_mult])
	var mult: Array = _early_mult(pin, r)
	if not (night.side_open() and NightMapLogic.SIDE_PATH.has(at)):
		for step: Array in r.night_ease:
			if int(pin.get("level", 1)) <= int(step[0]):
				return [float(mult[0]) * float(step[1]), float(mult[1]) * float(step[2])]
	return mult


## 초반 자리 배율 (C-266, DarkRules.early_power): 무리 전투력이 그 칸의 범위에 들게. 내 파티와 상관없이 자리마다 고정 → 강해지면 해골이 줆.
## 더 털기로 오른 레벨 · 의심 레벨은 이 위에 그대로 더해짐
func _early_mult(pin: Dictionary, r: DarkRules) -> Array:
	var night: NightMapLogic = _n()
	var span: Array = r.early_power.get(int(night.map.site(night.pin_site(pin)).get("near_k", 0)), [])
	if night.side_open() and NightMapLogic.SIDE_PATH.has(night.pin_site(pin)):  # 2일 밤 옆길 (C-269): 송곳니와 싸운 뒤라 조금 쉽게
		span = r.side_path_power
	if span.size() < 3 or not r.early_kinds.has(String(pin.get("kind", ""))):
		return [1.0, 1.0]
	var plain: float = BattlePower.rules().foes(pin_enemies(pin), int(pin.get("level", 1)), [1.0, 1.0], true, int(span[2]))
	if plain <= 0.0:
		return [1.0, 1.0]
	var m: float = clampf(plain, float(span[0]), float(span[1])) / plain
	return [m, m]


## [개발용] 전투력 한 줄 (에디터 실행에서만 밤 지도 마우스 상자에): 전투 핀이 아니면 ""
func power_line(pin: Dictionary) -> String:
	var night: NightMapLogic = _n()
	if not night.is_battle_pin(pin):
		return ""
	var ratio: float = power_ratio(pin)
	return "[개발용] 전투력 파티 %d · 적 %d (×%.2f) · 승률 어림 %d%%" % [roundi(_party_power()), roundi(foe_power(pin)), ratio, roundi(BattlePower.rules().win_chance(ratio) * 100.0)]


func _party_power() -> float:
	var night: NightMapLogic = _n()
	if night.party_power > 0.0:
		return night.party_power
	var members: Array[UnitData] = []
	for id in night.party_ids:
		var data: UnitData = Units.of(id)
		if data != null:
			members.append(data.at_level(roundi(night.party_level)))
	return BattlePower.rules().party(members)


## 그 자리에서 싸워 거점을 엶
func fight_for_base(pin: Dictionary, group: String) -> String:
	pin.battles = [group]
	pin.index = 0
	pin.base_fight = true
	pin.event_battle = true
	request_pin_battle(pin)
	return "전투!"


## 전투 핀을 다 이김 (또는 뇌물): 종류별 보상 (C-053). 포로 호송대는 풀어 줄지 고르는 창이 남음
func _pin_won(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	var at: String = night.pin_site(pin)
	if pin.has("village_after"):  # 부탁 전투 (C-322): 고르는 창이 남음, 짐은 고른 대로
		if pin.kind == "caravan":
			night.pins_maker.maybe_artisan("miller", night.rules.artisan_chance_high)
		return
	match String(pin.kind):
		"elite":  # 강적 무리 (C-117): 보물상자
			night.message.emit(night.site_work.open_treasure(1.0))
		"base_quest":
			night.message.emit("의뢰를 마쳤다.")
			night.open_base(String(pin.get("base", "")))
		"clue":
			if not pin.has("tclue"):
				night.message.emit(night.site_work.take_clue(pin))
				night.use_up(at)
		"twig_small", "twig_good", "twig_great":
			night.message.emit(night.site_work.twig_reward(pin))
		"wanted":
			night.flags["wanted:" + String(pin.get("wanted", ""))] = true
			night.site_work.blueprint("crossbow_tower")
			night.site_work.add_loot("gold", int(pin.get("gold", 50)))
			night.message.emit("현상수배 %s 처치! 현상금 금화 +%d" % [String(pin.get("wanted_name", "")), int(pin.get("gold", 50))])
		"caravan":
			night.site_work.add_loot("gold", night.rules.caravan_gold)
			night.site_work.add_loot("plank", night.rules.caravan_goods)
			night.site_work.add_loot(ActGoods.mat("alch_oil"), night.rules.caravan_alch_oil)
			night.pins_maker.maybe_artisan("miller", night.rules.artisan_chance_high)
			night.message.emit("상단의 짐: 금화 +%d · 판자 +%d · %s +%d" % [night.rules.caravan_gold, night.rules.caravan_goods, night.item_name(ActGoods.mat("alch_oil")), night.rules.caravan_alch_oil])
		"convoy":
			pin.freed = true
			night.message.emit("경비가 쓰러졌다. 사슬에 묶인 포로들이 영주를 본다.")
			return
		"workshop":
			night.specials.append({"type": "blueprint", "id": "blast_furnace"})
			night.site_work.add_loot("steel", night.rules.workshop_iron)
			night.message.emit("공방: 설계도 1 · 강철 +%d" % night.rules.workshop_iron)
		"baron":
			night.baron_pushed = true
			night.site_work.add_loot("gold", night.rules.baron_gold)
			night.message.emit("남작군을 밀어냈다. 금빛 깃발이 %d칸으로 물러간다. (금화 +%d)" % [int(night.baron.get("base", night.rules.baron_start_k)), night.rules.baron_gold])
		"siege":
			night.siege_result = "held"
			night.message.emit("거점을 지켜 냈다. 포위하던 군대가 물러간다.")
	night.site_work.magic_site_bonus(at)
	night.site_work.finish_pin(pin)


## instant: [즉결] (C-163) — 털기 정예 굴림 뒤에도 즉결 조건이면 요청에 "instant" (화면이 전투 화면 없이 끝까지 돌림), 아니면 보통 전투
func request_pin_battle(pin: Dictionary, instant: bool = false) -> void:
	var night: NightMapLogic = _n()
	pin.erase("instant_ask")
	var index: int = int(pin.index)
	if pin.has("hidden_reward") and not bool(pin.get("paid", false)):  # 숨은 자리 여는 값 (C-176): 등불 · 강철
		pin.paid = true
		var paid: String = night.site_work.pay_hidden(String(pin.hidden_reward))
		if paid != "":
			night.message.emit("숨은 자리로 들어간다. (%s)" % paid)
	if night.loot_more_count(pin) >= night.rules.loot_more_elite_from and int(pin.get("elite_roll", 0)) < index and not bool(pin.get("safe_loot", false)):  # 털기 위험 (C-118): n번째 털기부터 정예가 섞일 수 있음
		pin.elite_roll = index
		var elite: String = night.kind_entry(night.rules.loot_more_elites, String(pin.kind))
		if elite != "" and night.rng.randf() < night.rules.loot_more_elite_chance:
			var group: PackedStringArray = String(pin.battles[index]).split("|", false)
			group[-1] = elite
			pin.battles[index] = "|".join(group)
			night.message.emit("안쪽에 센 놈이 섞여 있다!")
	var enemies: Array[String] = pin_enemies(pin)
	if enemies.is_empty():
		return
	var loot_mult: float = pow(night.rules.loot_more_reward_mult, night.loot_more_count(pin))  # 털 때마다 보상 ×1.5 누적
	var initiative: EncounterData.Initiative = EncounterData.Initiative.PLAYER_FIRST
	var first: Array = pin.get("enemy_first", [])
	if not pin.kind in ["boss", "core"] and (enemies.any(func(id: String) -> bool: return night.tier(id) == BattleTypes.Tier.ELITE) or (index < first.size() and bool(first[index]))):
		initiative = EncounterData.Initiative.ENEMY_FIRST
	if pin.kind == "caravan" and bool(pin.get("ahead", false)) and index == 0:  # 상단을 앞질러 기다림: 기습 (C-053)
		initiative = EncounterData.Initiative.AMBUSH
	var sus_added: Dictionary = night.sus.add_extras(night.site_realm(night.site), enemies) if pin.kind != "core" and not night.west_only and not pin.has("oath_rescue") else {}  # 끄나풀 · 현상금 사냥꾼 (C-161)
	var lessons: Array = pin.get("lessons", [])
	var here: Dictionary = night.map.site(night.site)
	battle = {"enemies": enemies, "enemy_level": pin_level(pin), "initiative": initiative, "site": night.site,
		"lesson": int(lessons[index]) if index < lessons.size() else 0,
		"witnesses": witness_count(night.site, pin),  # 목격자 (C-127)
		"finale": pin.kind == "core", "retreat": pin.kind == "boss" or pin.has("guest") or pin.has("oath_rescue"), "oath_rescue": String(pin.get("oath_rescue", "")), "guest": String(pin.get("guest", "")) if index == 0 else "", "reserves": (pin.get("reserves", []) as Array).duplicate(),  # 결전 (C-119): 져도 게임 오버가 아님 · 원군
		"exp_bonus": (load(NightMapLogic.LANES_PATH) as SidePathTable).exp_bonus if pin.has("lane") and index == 0 else 0,
		"gold_mult": (night.rules.road_gold_mult if bool(here.get("road", false)) else 1.0) * loot_mult,  # 동 큰길 (C-097)
		"blood_mult": pow(night.rules.depth_blood_mult, maxi(int(here.get("depth", 1)) - 1, 0)) * loot_mult,  # 남 지하 층 (C-097)
		"blood_share": NightMapLogic.blood_share(night.rules), "blood_base": night.blood_full,  # 밤 피 비율 (C-321)
		"back_bite": night.rules.back_bite_chance if night.day <= night.rules.back_bite_until_day and not night.west_only else 0.0, "back_bite_enemies": night.rules.back_bite_enemies,  # 1~3일 늑대 뒷줄 (C-098). 서장엔 없음 (C-146)
		"no_enrage": night.west_only}  # 서장 (C-146): 70초 뒤 적 공격력 누적 없음
	var kind_switch: String = night.dark_kind(pin)  # 새 전투 「어둠 속의 손」으로 넘긴 종류인가 (C-203 10-3)
	battle.dark_kind = kind_switch
	battle.realm = night.site_realm(night.site)
	battle.pin_kind = String(pin.kind)
	battle.stage_seed = hash("stage|%s" % night.site)
	battle.night_hour = night.night_hour()
	battle.left_dark = night.next_to_held(night.site) or night.smoke_ready
	if night.smoke_ready:  # 숯 연기 한 단지 (C-322): 이 전투 한 번
		night.smoke_ready = false
		night.message.emit("단지 뚜껑을 열었다. 검은 연기가 왼쪽부터 땅을 덮는다.")
	if pin.has("dark_stage"):  # 사연 전투: 정해진 무대
		battle.dark_stage = String(pin.dark_stage)
	elif kind_switch == "prologue":  # 서장 전투 4 (C-203 6-1): 자리마다 정해진 무대 · 새 전투용 적 배율
		var pro: DarkRules = DarkBattleLogic.load_rules()
		battle.dark_stage = String(pro.prologue_stages.get(night.site, ""))
		battle.dark_mult = foe_mult(pin) if pro.prologue_mult.has(night.site) else []
	elif kind_switch == "finale":  # 핵심부 결전 (5-3): 연속 3판의 무대 (판마다 어둠이 좁아짐)
		var fin: PackedStringArray = DarkBattleLogic.load_rules().finale_stages
		if not fin.is_empty():
			battle.dark_stage = fin[clampi(index, 0, fin.size() - 1)]
		battle.dark_stage = BaronPlan.rules().finale_stages[clampi(index, 0, 2)]
		if index < 2 and String(night.flags.get(RulePath.KEY, "")) == "love":  # 자애: 마을 사람이 따라나섬
			battle.reserves = ["militia"]
		if index >= 2 and pin.has("wolf_ally"):
			battle.reserves = [String(pin.wolf_ally)]
		battle.dark_mult = foe_mult(pin)
	else:  # 경계 강적 (5칸) · 문지기 (17칸) · 초반 자리 (C-266): 해골과 같은 배율
		battle.dark_mult = foe_mult(pin)
	var lock: String = night.auto_lock_text(pin, int(battle.lesson))  # 익숙해진 땅 (C-163): 아니면 [자동] 잠김
	battle.auto_ok = lock == ""
	battle.auto_lock_text = lock
	if instant:
		if night.can_instant(pin):
			battle.instant = true
		else:
			night.message.emit("만만치 않은 놈이 섞였다. 직접 싸운다.")
	if not sus_added.is_empty():
		battle.sus = sus_added
		night.message.emit("남작의 끄나풀이 섞여 있다!" if not sus_added.has("bounty") else "현상금 사냥꾼이 섞여 있다! 은 단검이 번뜩인다.")
	if String(battle.guest) == "" and not pin.has("oath_rescue"):  # 늑대 거래 지원 (C-161): 서 영지 전투 한 번
		battle.guest = night.sus.take_ally(night.site_realm(night.site))
	if index == 0 and night.errand_note(night.site) != "":
		night.message.emit(night.errand_note(night.site))
	var intro: String = String(pin.get("intro", "")) if index == 0 else ""
	if intro != "" and not night.flags.has("seen:" + intro):  # 전투 앞 연출 (C-167): 런에 한 번
		night.flags["seen:" + intro] = true
		battle.intro = intro
	var tmult: Array = pin.get("tmult", []) if night.west_only else []
	if tmult.size() >= 2:  # 서장 적 배율 (C-146): HP · 공격력
		battle.enemy_hp_mult = float(tmult[0])
		battle.enemy_atk_mult = float(tmult[1])
	if bool(here.get("dwarf", false)):  # 북 드워프 칸 (C-097): 싸울 때마다 경보 +1
		night.pins_maker.sound_alarm()
	night.message.emit({EncounterData.Initiative.AMBUSH: "그림자 속에서 덮쳤다!", EncounterData.Initiative.PLAYER_FIRST: "먼저 공격했다!",
		EncounterData.Initiative.ENEMY_FIRST: "적이 덮쳐 왔다!"}[initiative])
	night.changed.emit()
	night.battle_requested.emit(battle)


## 전투가 끝난 뒤: 이기면 다음 전투로 (남았으면) 또는 핀 끝 (field-play.md 5장). 도망은 없음 (C-051).
## extra_minutes: 장기전 「동이 터온다」로 더 쓴 밤 시간 (BattleLogic.extra_minutes)
func resolve_battle(result: BattleOutcome.Result, extra_minutes: int = 0) -> void:
	var night: NightMapLogic = _n()
	var at: String = String(battle.get("site", night.site))
	if result == BattleOutcome.Result.VICTORY:  # 섞인 끄나풀 · 현상금 사냥꾼을 잡음 (C-161)
		night.sus.won(battle.get("sus", {}))
	var was_dark: bool = String(battle.get("dark_kind", "")) != ""
	battle = {}
	var pin: Dictionary = night.pins.get(at, {})
	match result:
		BattleOutcome.Result.RETREAT:  # 빛에 밀려남 (C-203 2-9): 자리는 못 얻음 (핀 그대로, 다시 올 수 있음). 밤 시간 = 전투 + 철수
			night.spend(night.rules.minutes_battle + extra_minutes)
			night.message.emit("새벽빛에 밀려 물러났다. 그 무리는 제자리에 있다. (밤 시간 +%s)" % NightMapLogic.duration_text(night.rules.minutes_battle + extra_minutes))
		BattleOutcome.Result.DEFEAT:  # 털다가 지면 그 자리에서 얻은 것을 다 잃음 (C-118)
			if pin.has("guest"):  # 서장 몰린 사냥꾼에서 짐 (C-139): 물러나고 그 밤 끝, 다음 밤 같은 자리
				night.site = night.castle()
				night.returned = true
				night.message.emit("늑대 떼에 밀려 물러났다. 사냥꾼은 나무에 등을 붙이고 아직 버틴다. 다음 밤 다시 갈 수 있다.")
			elif pin.has("oath_rescue"):  # 동료 구출 (C-259): 물러나고 그 밤 끝
				night.site = night.castle()
				night.returned = true
				night.message.emit("%s 구하지 못하고 물러났다. 아직 거기서 버티고 있을 것이다." % BattleTypes.josa(String(pin.rescue_name), "을", "를"))
			if String(pin.get("kind", "")) == "boss":  # 강한 몹에게 짐 (C-119 · C-120): 게임 오버가 아님 — 물러나고 핀은 그대로 (다음 밤 다시)
				night.site = night.castle()
				night.returned = true
				night.message.emit("%s에게 밀려 물러났다. 그놈은 제 자리에 그대로 있다. 다음 밤 다시 도전할 수 있다." % String(pin.get("title", "강한 몹")))
			if String(pin.get("kind", "")) == "core":  # 결전 패배 (C-119): 성으로 끌려옴 → 그 영지 분노 100 · 2일 뒤 반격 (런이 처리)
				night.finale_result = "lost"
				night.finale_realm = night.site_realm(at)
				night.site = night.castle()
				night.returned = true
				night.message.emit("결전에서 졌다. 세바스가 영주를 끌고 성으로 달아났다.")
			if pin.has("vq"):  # 부탁 전투에서 짐 (C-322): 다시 고를 수 있게
				pin.kind = "village_task"
				pin.erase("vq")
			if NightMapLogic.LOOT_MORE_KINDS.has(String(pin.get("kind", ""))) and int(pin.get("index", 0)) > 0 and not bool(pin.get("safe_loot", false)):
				var gained: Dictionary = pin.get("gained", {})
				for key: String in gained:
					night.loot[key] = int(night.loot.get(key, 0)) - int(gained[key])
					if int(night.loot[key]) == 0:
						night.loot.erase(key)
				pin.gained = {}
				night.blood_full = maxf(night.blood_full - int(pin.get("gained_blood", 0)), 0.0)
				pin.erase("gained_blood")
				night.message.emit("욕심이 과했다. 이 자리에서 얻은 것을 모두 잃었다.")
			if was_dark and not pin.has("guest") and not pin.has("oath_rescue") and not String(pin.get("kind", "")) in ["boss", "core"]:  # 새 전투: 쫓겨 돌아옴 (동료 전멸 · 영주 HP 0, C-203 2-9 · C-204)
				_rout()
			if night.returned:
				night.main_lost = true
		BattleOutcome.Result.VICTORY:
			night.spend(night.rules.minutes_battle + extra_minutes)
			night.wins += 1
			if bool(night.map.site(at).get("road", false)):  # 동 · 눈에 띔 (C-097): 큰길 전투마다 내일 의심 +1
				night.suspicion += night.rules.road_suspicion
				night.message.emit("큰길에서 싸웠다. 지나가던 눈이 많았다. (내일 의심 +%d)" % night.rules.road_suspicion)
			var here: Dictionary = night.map.site(at)
			if String(here.get("realm", "")) == "east":  # 넓히는 일 (C-134): 동 영지 전투 n번
				night.east_wins += 1
			if pin.is_empty():
				night.changed.emit()
				return
			pin.index = int(pin.index) + 1
			night.pins_maker.take_lane(pin)
			if pin.has("prep"):  # 10일 준비를 끝냄 (C-260)
				BaronPlan.prep_done(night.flags, String(pin.prep))
				night.message.emit(String(pin.prep_won))
				night.notes.append(String(pin.prep_won))
			if pin.has("ostep") and int(pin.index) == 1:  # 서장 단계 (C-139): 그 핀의 첫 전투를 이김
				night.flags["opening:" + String(pin.ostep)] = true
			if pin.has("tclue") and int(pin.index) == 1 and not night.flags.has("clue:west_tutorial:%d" % int(pin.tclue)):  # 튜토리얼 송곳니 흔적 (C-120): 첫 전투를 이기면
				night.message.emit(night.site_work.take_tutorial_clue(pin))
			if pin.has("oath_rescue") and night.west_only and at == NightMapLogic.BREATH_SITE:  # 새 이야기 1일 밤: 브란을 구하면 숲 안쪽에서 울음소리
				night.flags["opening:p_howl"] = true
			elif pin.has("guest") and night.west_only and at == NightMapLogic.BREATH_SITE:  # 서장 구출을 이김 (C-143): 그 자리는 숨 고르기 자리로 (끝난 구출 핀은 버림)
				night.pins[at] = night.breath_pin(night.load_events())
			if NightMapLogic.LOOT_MORE_KINDS.has(String(pin.kind)) and int(pin.index) == 1 and not pin.get("event_battle", false):  # 첫 전투를 이기면 차지 (C-263): 「더 털기」는 덤이라 안 하고 떠나도 다음 밤에 또 안 막음
				night.hold(at, String(pin.kind))
			if NightMapLogic.LOOT_MORE_KINDS.has(String(pin.kind)) and int(pin.index) == 2 and not pin.get("event_battle", false):  # 첫 털기를 이김: 금고 · 창고 안쪽
				_loot_inner(pin)
			if pin.kind == "church" and not pin.get("event_battle", false):
				night.suspicion += night.rules.church_suspicion
				night.message.emit("교회 사람들을 쳤다. 내일 소문이 돌 것이다. (의심 +%d)" % night.rules.church_suspicion)
			if night.recruit_points.has(at) and int(pin.index) == 1:
				var unit_id: String = night.recruit_points[at]
				night.recruit_points.erase(at)
				night.recruited.emit(unit_id)
				if unit_id.begins_with("oath:"):
					night.message.emit("%s 새벽까지 함께한다." % BattleTypes.josa(String(pin.rescue_name), "이", "가"))
				elif unit_id.begins_with("story:"):
					night.message.emit("%s의 사연이 한 고비를 넘었다." % String(pin.get("rescue_name", "")))
				else:
					night.message.emit("%s 구했다! (%s)" % [BattleTypes.josa(String(pin.get("rescue_name", night.unit_name(unit_id))), "을", "를"), "내일 아침 성으로 온다" if unit_id.begins_with("note:") else ("관리인으로 영지에" if Units.exists(unit_id) else "동료로 길드에")])
			if int(pin.index) >= (pin.battles as Array).size() or pin.get("event_battle", false):
				if pin.kind == "core":  # 결전 승리 (C-119): 1막 끝
					night.finale_result = "won"
					night.finale_realm = night.site_realm(at)
					night.flags["act_won"] = night.finale_realm
					pin.done = true
					night.returned = true
					night.message.emit("%s 무릎을 꿇었다. 이 땅은 이제 영주님의 것이다." % BattleTypes.josa(String(((night.map.finale as Dictionary).get(night.finale_realm, {}) as Dictionary).get("lord", "영주")), "이", "가"))
					night.changed.emit()
					return
				if pin.kind == "boss" and night.map.strong.has(at):  # 강한 몹 처치 (C-119): 다시 안 나옴 · 그 영지 분노 +
					night.flags["slain:" + at] = true
					if at == NightMapLogic.FANG_SITE and night.side_open():
						night.open_side_path()
					if night.site_role(at) == "elite" and night.site_realm(at) != "" and not night.west_only:  # 띠 1 열쇠 (C-163). 서장 송곳니는 서장이 끝나며 조용히
						night.note_familiar(night.site_realm(at), 1)
					if night.site_realm(at) == "east" and night.site_role(at) == "elite":  # 검문소 대장 (C-138)
						night.checkpoint_slain = true
					if String(night.map.strong[at].unit) == "ash_fang":  # 은빛 인장 (C-120): 늑대인간 부족 떡밥 — 새벽 소식에 한 줄
						night.notes.append("세바스: 잿빛 송곳니의 목에 은빛 인장이 걸려 있었습니다. 짐승이 스스로 찰 물건은 아닙니다. 숲 깊은 곳에 주인이 있습니다.")
						night.message.emit("송곳니의 목에서 은빛 인장을 떼어 냈다.")
				if pin.kind == "beast" and night.fake_hunt_allowed and not night.fake_hunt_done:  # C-057
					night.fake_hunt_site = at
					night.message.emit("늑대 시체를 꾸밀 수 있다. (가짜 뱀파이어 사냥: +1시간 → 내일 의심 −)")
				match String(pin.kind):
					"dwarf_quest":  # 드워프 의뢰 (C-099)
						pin.village_quest = "dwarf_village"  # 이긴 자리에서 고름 (C-322)
					"ruin":
						night.message.emit(night.site_work.open_treasure(1.0))
				if pin.kind == "abduct" and bool(pin.get("abduct_force", false)):
					if night.village_dwarf(at):
						night.specials.append({"type": "dwarf_residents", "n": night.rules.abduct_force})
						night.message.emit("드워프 %d명을 끌고 간다." % night.rules.abduct_force)
						night.pins_maker.maybe_artisan("forge_master", night.rules.artisan_chance_high)
					elif night.village_data(at) != null:  # 다른 마을 습격 (C-112 ⑥)
						var raided: Dictionary = night.village_data(at).raid_loot
						for key: String in raided:
							night.site_work.add_loot(key, int(raided[key]))
						night.message.emit("마을을 털었다: %s" % night.loot_text(raided))
				night.hold(at, String(pin.kind))  # 확보한 길 (C-174 ④)
				if pin.has("hidden_reward"):  # 숨은 자리 (C-112 ⑦)
					night.site_work.hidden_reward(String(pin.hidden_reward))
				if pin.has("side"):  # 서브 퀘스트 (C-141)
					night.side_won(pin)
				if pin.has("village_quest") and not (night.village_data(String(pin.village_quest)).quest.get("after", []) as Array).is_empty():  # 이긴 뒤 고르기 (C-322): 옛 저장의 핀도
					pin.village_after = true
				elif pin.has("village_quest"):  # 마을 의뢰 (C-112 ⑥)
					night.site_work.village_quest_done(String(pin.village_quest), String(pin.get("vq", "")))
					if pin.has("vq"):
						night.message.emit(String(night.village_data(String(pin.village_quest)).quest_choice(String(pin.vq)).get("text", "")))
					elif night.village_data(String(pin.village_quest)).quest.has("text"):
						night.message.emit(String(night.village_data(String(pin.village_quest)).quest.text))
				if pin.kind == "base" and bool(pin.get("base_fight", false)):  # 거점 마을 일 · 짧은 전투 (C-117)
					night.open_base(at)
				if pin.kind == "abduct" and bool(pin.get("occupy", false)):  # 점령 (C-112 ⑤): 내 마을 · 매일 새벽 공물 · 출전 위치
					night.flags["occupied:" + night.village_id(at)] = true
					night.home_cache.clear()
					night.flags.erase("hostile:" + night.village_id(at))
					night.message.emit("%s 점령! 이제 내 마을이다. 매일 새벽 공물이 오고, 포탈로 여기서 출전할 수 있다." % String(night.map.site(at).name))
				if pin.kind == "bandit":
					night.pins_maker.maybe_artisan("clerk", night.rules.artisan_chance_low)
				if pin.kind == "beast" and String(night.map.site(at).get("zone", "")) == "west_deep":
					night.pins_maker.maybe_artisan("were_hunter", night.rules.artisan_chance_mid)
				if pin.kind == "ruin" and String(night.map.site(at).get("zone", "")) == "south_entry" and night.rng.randf() < night.rules.blueprint_chance:
					night.site_work.blueprint("donor_fountain")
				if pin.kind == "boss" and night.site_realm(at) == "west" and night.site_role(at) == "elite":
					var fang_gain: int = night.gain_blood(NightMapLogic.FANG_BLOOD)  # 새 이야기 (C-228 단계 4): 설계도 대신 피 6 · 은빛 인장 이야기
					night.message.emit("송곳니의 목에 은빛 인장이 걸려 있다. 하겐: 「늑대 목에 누가 이런 걸 걸었겠소.」" + (" (피 +%d)" % fang_gain if fang_gain > 0 else ""))
				if pin.kind == "boss" and night.site_role(at) == "gate":  # 문지기 (C-117): 안쪽 길이 열림
					night.clear_gate(night.site_realm(at))
					if night.site_realm(at) == NightMapLogic.ACT1_FINALE_REALM:  # 금니의 장부 (C-133 메인퀘스트 4단계 끝): 글 장면 + 새벽 소식 맨 위 일기
						night.story_pending = NightMapLogic.VARG_LEDGER
						night.notes.insert(0, "미라벨의 일기: 「길을 안내한 사냥꾼이 있었다. 등불 하나. 그 등불이 남작이 되어 있었다.」")
						night.reveal_hidden("vampire_keep", "세바스: 「장부 끝장에 옛 지도가 끼워져 있었습니다. 남과 서 사이 — 붉은 문장이 그려진 자리입니다.」")  # C-176
				if pin.kind == "boss":
					if night.map.strong.has(at) and String(night.map.strong[at].unit) == "ash_fang":  # 잿빛 송곳니 (C-139 서장 21): 정해진 장신구
						night.specials.append({"type": "exclusive", "id": "h_bram"})  # 새 이야기 (C-264): 하겐 전용 아이템의 핵심 재료 (장신구 대신)
						night.message.emit("송곳니의 이빨을 뽑았다. (하겐 전용 아이템 재료)")
					else:
						night.specials.append({"type": "trinket", "source": "boss"})  # 보스 장신구 (C-056)
				if pin.has("trinket"):  # 정해진 장신구 (C-098 늑대 우두머리 → 늑대 이빨 목걸이)
					night.specials.append({"type": "trinket", "id": String(pin.trinket)})
					night.message.emit("우두머리의 송곳니를 뽑았다. (장신구: 늑대 이빨 목걸이)")
				if NightMapLogic.LOOT_MORE_KINDS.has(String(pin.kind)) and int(pin.index) > night.rules.loot_more_max and night.rng.randf() < night.rules.loot_more_good_chance:  # 끝까지 턺: 좋은 보상 (C-118)
					night.message.emit("가장 안쪽에서 찾았다: " + night.site_work.good_reward(at))
				_pin_won(pin)
				if pin.kind in ["abduct", "base"] and is_same(night.pins.get(at), pin):  # 마을 · 거점 핀은 늘 있음 (C-112 ⑤)
					night.pins[at] = night.pins_maker.make_pin(String(pin.kind), at, [])
	night.changed.emit()


## 쫓겨 돌아옴 (C-203 2-9 · C-204 덧붙임, 새 전투에서 영주 HP 0): 강제 귀환 · 그 밤 전리품 절반 · 의심 +. 게임 오버가 아님.
## 참가 동료 부상은 RunState.record_battle이 (쓰러진 동료 = 부상), 지닌 피는 런이 버림 (routed를 봄)
func _rout() -> void:
	var night: NightMapLogic = _n()
	var dark_rules: DarkRules = DarkBattleLogic.load_rules()
	night.routed = true
	for key: String in night.loot.keys():
		if int(night.loot[key]) > 0 and key != "residents":
			night.loot[key] = floori(int(night.loot[key]) * dark_rules.rout_loot_ratio)
			if int(night.loot[key]) == 0:
				night.loot.erase(key)
	night.suspicion += dark_rules.rout_suspicion
	night.site = night.castle()
	night.returned = true
	night.message.emit("영주가 쓰러졌다. 쫓겨 성으로 돌아왔다. (이 밤 전리품 절반 · 내일 의심 +%d)" % dark_rules.rout_suspicion)


## 전투 전리품을 이 밤의 전리품에 (이겼을 때 · 새 전투는 빛에 밀려났을 때도 그때까지 쓰러뜨린 몫). reward_items는 "가죽 1" 같은 이름 문자열
func add_battle_loot(logic: BattleOutcome) -> void:
	var night: NightMapLogic = _n()
	var dark_logic: DarkBattleLogic = logic as DarkBattleLogic
	if logic.get_result() != BattleOutcome.Result.VICTORY and not (dark_logic != null and logic.get_result() == BattleOutcome.Result.RETREAT):
		return
	if dark_logic != null and String(night.pin_here().get("kind", "")) == "core" and int(night.pin_here().get("index", 0)) == 1 and dark_logic.witness_escaped > 0:  # 안뜰의 목격자를 놓침 (C-260)
		var last: Array = night.pin_here().battles
		last[2] = String(last[2]) + "|" + BaronPlan.rules().finale_extra
		night.message.emit("달아난 병사가 남작에게 알렸다. (마지막 전투의 적 +1)")
	if dark_logic != null:  # 새 전투 (C-203 2-6 · 5-1): 달아난 목격자 (한 전투 최대 +15) · 놓친 끄나풀
		if dark_logic.get_suspicion() > 0:
			night.suspicion += dark_logic.get_suspicion()
			night.message.emit("본 사람이 살아서 달아났다. (내일 의심 +%d)" % dark_logic.get_suspicion())
	elif logic.witness_escaped > 0:  # 목격자가 빠져나감 (C-127): 내일 의심 +
		var seen: int = logic.witness_escaped * logic.rules.witness_suspicion
		night.suspicion += seen
		night.message.emit("목격자가 마을로 달아났다. (내일 의심 +%d)" % seen)
	var blood: int = logic.get_blood_full()
	night.site_work.add_loot("blood", BattleOutcome.blood_step(night.blood_full, blood, NightMapLogic.blood_share(night.rules)), blood)  # C-321
	night.site_work.add_loot("gold", logic.get_reward_gold())
	for entry in logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = ItemData.id_by_name(parts[0])
		if item_id != "":
			night.site_work.add_loot(item_id, int(parts[1]) if parts.size() == 2 else 1)
	add_magic_loot(logic.get_defeated_enemies().map(func(u: BattleUnit) -> String: return u.data.id))
	for u: BattleUnit in logic.get_defeated_enemies():  # 의뢰 게시판 (C-114): 처치 · 지킬 조건
		night.quest_kills[u.data.id] = int(night.quest_kills.get(u.data.id, 0)) + 1
		if u.data.faction in NightMapLogic.QUEST_HUMAN_FACTIONS:
			night.quest_humans += 1
		if u.data.faction == "church":
			night.quest_church += 1
	night.village_fight_favor(night.pin_here())


## 전투에서 얻는 마법 재료 (C-112): 쓰러뜨린 적마다 (거미 · 박쥐 떼 → 그림자 비단 …) + 지하 묘소 영혼 재 (층마다 ×1.5) + 드워프 칸 룬 돌
func add_magic_loot(defeated: Array) -> void:
	var night: NightMapLogic = _n()
	var kill: Dictionary = {}
	for entry in ActGoods.text(night.rules.magic_kill).split("|", false):
		kill[entry.get_slice(":", 0)] = entry.get_slice(":", 1)
	for id in defeated:
		if kill.has(String(id)):
			night.site_work.add_loot(String(kill[id]), 1)
		if String(id) == "powder_bandit" and night.rng.randi_range(1, 100) <= night.rules.powder_drop_chance:  # 화약 (C-172)
			night.site_work.add_loot(ActGoods.mat("powder"), 1)
	var s: Dictionary = night.map.site(night.site)
	if s.has("depth"):
		night.site_work.add_loot("soul_ash", crypt_ash(s))
	if bool(s.get("dwarf", false)):
		night.site_work.add_loot("rune_stone", night.rules.dwarf_rune_stone)
	_research_loot(s)


## 지하 묘소 전투 한 번의 영혼 재 (층마다 ×1.5)
func crypt_ash(s: Dictionary) -> int:
	var night: NightMapLogic = _n()
	return roundi(night.rules.crypt_soul_ash * pow(1.5, int(s.depth) - 1))


## 연구 재료 (C-154): 그 영지 자리에서 이긴 전투마다. 대각선 포탈 거점 (영지 없음)은 없음. 전투 결과엔 얻은 이름만, 얻는 칸은 연구 창에서 연 지도에 (C-318)
func _research_loot(s: Dictionary) -> void:
	var night: NightMapLogic = _n()
	var mat: String = night.site_work.realm_entry(night.rules.research_mat, String(s.get("realm", "")))
	if mat == "" or String(s.get("kind", "")) == "cross":
		return
	var pin: Dictionary = night.pin_here()
	night.site_work.add_loot(mat, research_amount(s, String(pin.get("kind", "")), int(pin.get("index", 0))))
	if String(pin.get("kind", "")) == "boss":  # 경계의 표식 (C-320): 먼 곳 연구 · 포탈 수리
		night.site_work.add_loot("realm_mark", 1)


## 그 자리에서 이긴 전투 한 번의 연구 재료 수 (kind = 핀 종류, index = 그 핀의 몇 번째 전투)
func research_amount(s: Dictionary, kind: String, index: int = 0) -> int:
	var night: NightMapLogic = _n()
	var n: int = night.rules.research_strong if kind in ["elite", "boss", "core"] else night.rules.research_win
	if String(s.get("kind", "")) == "twig":
		n += night.rules.research_twig
	if (kind == "bandit" and index >= 1) or s.has("depth") or bool(s.get("ore", false)):  # 동 더 털기 · 남 묘소 층 · 북 갱도 칸
		n += night.rules.research_extra
	return n


## 그 칸의 싸움: {grade: "sure" 꼭 있음 / "maybe" 놓일 수 있음, kind: 정해진 핀 종류 ("" = 아직 모름), group: 정해진 적 ("" = 구역 무리에서)}. 없으면 {}
func site_fight(id: String) -> Dictionary:
	var night: NightMapLogic = _n()
	var s: Dictionary = night.map.site(id)
	var role: String = night.site_role(id)
	if role in ["elite", "gate", "core"]:
		if night.strong_state(id) != "open":
			return {}
		var army: Array = ((night.map.finale as Dictionary).get(night.site_realm(id), {}) as Dictionary).get("battles", [])
		return {"grade": "sure", "kind": "core" if role == "core" else "boss", "group": "|".join(army) if role == "core" else String(((night.map.strong as Dictionary).get(id, {}) as Dictionary).get("group", ""))}
	var pin: Dictionary = night.pin_at(id)
	if not pin.is_empty() and night.is_battle_pin(pin):  # 이미 정해진 싸움 (서장 고정 핀 · 구출 · 준비)
		return {"grade": "sure", "kind": String(pin.kind), "group": "|".join(pin.get("battles", []))}
	if night.west_only:  # 서장은 고정 핀뿐
		return {}
	if night.site_kind(id) == "hidden":
		var hid: String = night.hidden_id_of(id)
		if hid == "" or night.flags.has("cleared:" + hid) or night.hidden_lock_reason(hid) != "":
			return {}
		return {"grade": "sure", "kind": "ruin", "group": "|".join(NightMapLogic.HIDDEN[hid].battles)}
	if role.begins_with("clue") and not night.gate_cleared(night.site_realm(id)) and not night.flags.has("clue:%s:%s" % [night.site_realm(id), role.trim_prefix("clue")]):
		return {"grade": "maybe", "kind": "", "group": ""}  # 흔적: 지키는 무리가 있을 수도
	if bool(s.get("twig_end", false)):
		var depth: int = 1 if night.flags.has("twig_taken:" + id) else int(s.twig_depth)
		if depth <= 1:
			return {}
		return {"grade": "sure" if depth >= 3 else "maybe", "kind": "twig_great" if depth >= 3 else "", "group": ""}
	if role != "":
		return {}
	for kind in night.map.pin_kinds(id):
		if _fight_kind_ok(kind, id):
			return {"grade": "maybe", "kind": "", "group": ""}
	return {}


## 그 칸에 그 전투 핀이 놓일 수 있나 (이미 끝난 현상수배 · 털어 버린 드워프 자리는 아님)
func _fight_kind_ok(kind: String, id: String) -> bool:
	var night: NightMapLogic = _n()
	if not NightMapLogic.BATTLE_KINDS.has(kind):
		return false
	if kind == "wanted":
		return String(night.map.site(id).get("wanted", "")) == String(night.pins_maker.next_wanted().get("id", "-"))
	return night.dwarf_site_ready(id, kind) if NightMapLogic.DWARF_KINDS.has(kind) else true


## 그 싸움에서 그 재료를 떨어뜨리는 적 수: 적이 정해져 있으면 그 수, 구역 무리에서 뽑으면 나올 수 있을 때 1
func drop_count(mat: String, id: String, fight: Dictionary) -> int:
	var night: NightMapLogic = _n()
	if fight.is_empty():
		return 0
	var droppers: Array[String] = []
	for entry in ActGoods.text(night.rules.magic_kill).split("|", false):
		if entry.get_slice(":", 1) == mat:
			droppers.append(entry.get_slice(":", 0))
	if String(fight.group) != "":
		return Array(String(fight.group).split("|", false)).filter(func(e: String) -> bool: return droppers.has(e)).size()
	if String(fight.kind) == "" and not bool(night.map.site(id).get("twig_end", false)) and not Array(night.map.pin_kinds(id)).any(func(k: String) -> bool: return _fight_kind_ok(k, id) and not NightMapLogic.FIXED_GROUP_KINDS.has(k)):
		return 0
	var table: String = String(night.map.zone(String(night.map.site(id).get("zone", ""))).get("encounters", "")).replace(";", "|")
	return 1 if Array(table.split("|", false)).any(func(e: String) -> bool: return droppers.has(e)) else 0


## 지금 차례 전투의 적 레벨: 털 때마다 + (누적)
func pin_level(pin: Dictionary) -> int:
	var night: NightMapLogic = _n()
	if bool(pin.get("safe_loot", false)):  # 튜토리얼 더 털기 연습 (C-120): 위험 없음
		return int(pin.get("level", 1))
	var lamp: int = maxi(int(night.map.site(String(pin.get("site", ""))).get("depth", 1)) - 1, 0) if night.crypt_lamp else 0  # 묘지기의 등 (C-322)
	return maxi(int(pin.get("level", 1)) - lamp, 1) + night.loot_more_count(pin) * night.rules.loot_more_level + night.sus.level_bonus(night.site_realm(String(pin.get("site", ""))))  # 수도원 70↑ (C-161)


## 첫 털기 보상: 도적의 금고 · 보급 창고 안쪽
func _loot_inner(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
	if bool(pin.get("inner_done", false)):
		return
	pin.inner_done = true
	if pin.kind == "bandit":
		night.site_work.add_loot("gold", night.rules.bandit_vault_gold)
		night.site_work.add_loot(ActGoods.mat("alch_oil"), night.rules.vault_alch_oil)  # C-112
		night.message.emit("도적의 금고: 금화 +%d · %s +%d" % [night.rules.bandit_vault_gold, night.item_name(ActGoods.mat("alch_oil")), night.rules.vault_alch_oil])
	else:
		night.site_work.add_loot("plank", night.rules.depot_plank)
		night.site_work.add_loot("steel", night.rules.depot_iron)
		night.site_work.add_loot("meat", night.rules.depot_food)
		night.message.emit("보급 창고: 판자 +%d · 강철 +%d · 고기 +%d" % [night.rules.depot_plank, night.rules.depot_iron, night.rules.depot_food])


## 목격자 수 (C-127): 영지 가중치표로 0~2명. 튜토리얼 밤 · 강한 몹 · 결전엔 없음. 핀 진행과 따로 굴림 (밤 rng를 안 씀)
func witness_count(at: String, pin: Dictionary) -> int:
	var night: NightMapLogic = _n()
	if night.in_tutorial() or String(pin.get("kind", "")) in ["boss", "core"]:
		return 0
	var weights: PackedStringArray = night.site_work.realm_entry(night.rules.witness_weights, night.site_realm(at)).split(",", false)
	if weights.is_empty():
		return 0
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("%s|%d|%d|%d" % [at, night.day, night.minutes, int(pin.get("index", 0))])
	var total: int = 0
	for w in weights:
		total += int(w)
	var pick: int = roll.randi_range(1, maxi(total, 1))
	for i in weights.size():
		pick -= int(weights[i])
		if pick <= 0:
			return i
	return 0
