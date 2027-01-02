class_name NightFight
extends RefCounted
## 밤 지도의 전투: 핀 → 전투 요청 · 적의 세기 · 이기고 진 뒤의 정산. NightMapLogic이 하나 들고 있음 (night.fight).

## 지금 기다리는 전투 (빈 값 = 전투 없음)
var battle: Dictionary = {}

var _night: WeakRef
var _end: NightBattleEnd


func _init(night: NightMapLogic) -> void:
	_night = weakref(night)
	_end = NightBattleEnd.new(night)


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
	var less: int = ErrandEffects.drops(_n().flags, String(pin.get("site", ""))) if index == 0 else 0  # 세바스가 낮에 빼낸 적
	if _n().dread_drop > 0 and list.size() >= 3 and not pin.has("oath_rescue") and _n().dark_kind(pin) == "night":  # 칙령 「가지런한 신발」: 적어도 둘은 남음
		less = maxi(less, mini(less + _n().dread_drop, list.size() - 2))
	return ErrandEffects.drop_from(list, less) if less > 0 else list


## 보통 밤 전투에 덤으로 나오는 잔챙이 (DarkRules.swarm_*): 그 무리의 특별한 재주가 없는 적을 차례로 하나 더. 이어지는 웨이브 전투 · 무대가 정해진 전투는 아님
func extra_foes(pin: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if _n().dark_kind(pin) != "night" or pin.has("oath_rescue") or pin.has("prep") or pin.has("lamp") or pin.has("land") or pin.has("guest") or pin.has("dark_stage") or String(pin.kind) == "fortress" or wave_count(pin) > 1:
		return out
	var list: Array[String] = pin_enemies(pin)
	var plain: Array[String] = list.filter(func(id: String) -> bool:
		var data: UnitData = load("res://data/enemies/%s.tres" % id)
		return data != null and data.tier == BattleTypes.Tier.NORMAL and data.light_role == "")
	if plain.is_empty():
		return out
	for i in clampi(DarkRules.kept().swarm_most - list.size(), 0, DarkRules.kept().swarm_add):
		out.append(plain[i % plain.size()])
	return out


## 한 전투로 이어서 싸울 무리 수 (1 = 웨이브 없음): 점령 · 남작군 · 포위는 남은 무리 모두, 결전은 성벽과 안뜰까지 (영주는 따로)
func wave_count(pin: Dictionary) -> int:
	var left: int = (pin.get("battles", []) as Array).size() - int(pin.get("index", 0))
	if left <= 1 or _n().west_only or _n().in_tutorial() or String(pin.get("kind", "")) in ["boss", "fortress"] or pin.has("lamp") or pin.has("land") or pin.has("oath_rescue") or pin.has("dark_stage") or not (pin.get("lessons", []) as Array).is_empty() or bool(pin.get("event_battle", false)):
		return 1
	return maxi(left - 1, 1) if String(pin.get("kind", "")) == "core" else left


## 나중에 들어올 무리들 (첫 무리 빼고): 저마다 제 차례의 배율로
func _later_waves(pin: Dictionary) -> Array:
	var out: Array = []
	for i in range(1, wave_count(pin)):
		var next: Dictionary = pin.duplicate()
		next.index = int(pin.get("index", 0)) + i
		var mult: Array = foe_mult(next)
		out.append({"ids": pin_enemies(next), "level": pin_level(pin), "mult": mult if mult.size() >= 2 else [1.0, 1.0]})
	return out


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
	return maxi(skulls, 2 if String(pin.kind) == "land_lord" else 3 if String(pin.kind) == "fortress" else 1 if pin.has("lane") or pin.has("lamp") or pin.has("land") else int({"boss": 1, "core": 3}.get(String(pin.kind), 0)))


## 이 핀의 지금 차례 무리 전투력 ÷ 파티 전투력 (1.0 = 이길 확률 절반)
func power_ratio(pin: Dictionary) -> float:
	return foe_power(pin) / maxf(_party_power(), 1.0)


## 이 핀의 지금 차례 무리 전투력: 그 전투에 실제로 걸리는 적 배율까지 (C-265)
func foe_power(pin: Dictionary) -> float:
	var night: NightMapLogic = _n()
	var kind: String = night.dark_kind(pin)
	var mates: int = night.party_ids.filter(func(id: String) -> bool: return id != "lord").size()
	var power: float = BattlePower.rules().foes(pin_enemies(pin) + extra_foes(pin), pin_level(pin), foe_mult(pin), kind == "night", mates) * BattlePower.rules().skull_mult(pin_enemies(pin), mates)
	for id in pin_enemies(pin):  # 추적자 한 명마다 × (C-203 8-1)
		var foe: UnitData = load("res://data/enemies/%s.tres" % id)
		if foe != null and foe.light_role == "tracker":
			power *= DarkRules.kept().skull_tracker
	return power


## 그 전투의 적 배율 [HP, 공격력]: 서장 자리 · 결전 · 강한 몹 자리 · 초반 자리 (C-266). 그 밖의 보통 전투는 [1, 1] (전투를 여는 쪽과 해골이 같이 씀)
func foe_mult(pin: Dictionary) -> Array:
	var night: NightMapLogic = _n()
	var mult: Array = _site_mult(pin)
	var soft: float = ErrandEffects.soften(night.flags, "finale_%d" % int(pin.get("index", 0)) if night.dark_kind(pin) == "finale" else night.pin_site(pin))  # 세바스가 낮에 손을 써 둔 자리
	if night.dark_kind(pin) == "finale":  # 10일 옆길에서 손을 써 둔 것
		soft *= FinalePlan.road_soft(night.flags, int(pin.get("index", 0)))
	if pin.has("lane") and night.dark_kind(pin) == "night" and mult.size() == 2:  # 이름 붙은 옆길: 보통 무리보다 한 단계 어렵게
		var lane: Array = DarkRules.kept().lane_mult
		mult = [float(mult[0]) * float(lane[0]), float(mult[1]) * float(lane[1])]
	if night.dark_kind(pin) in ["night", "strong", "finale"] and mult.size() == 2:  # 동료가 셋을 넘으면 적도 조금 단단하게
		var extra: int = maxi(night.party_ids.size() - 1 - 3, 0)
		var crowd: Array[float] = DarkRules.kept().crowd_mult if night.dark_kind(pin) != "finale" else BaronRules.kept().finale_crowd
		if extra > 0:
			mult = [float(mult[0]) * (1.0 + crowd[0] * extra), float(mult[1]) * (1.0 + crowd[1] * extra)]
	return mult if soft == 1.0 or mult.size() < 2 else [float(mult[0]) * soft, mult[1]]


func _site_mult(pin: Dictionary) -> Array:
	var night: NightMapLogic = _n()
	var r: DarkRules = DarkRules.kept()
	var at: String = night.pin_site(pin)
	if pin.kind == "fortress":
		return Act2Plan.FORT.mult[clampi(int(pin.index), 0, 2)]
	if pin.has("oath_rescue") or pin.has("prep") or pin.has("lamp") or pin.has("land"):
		return pin.mult
	if at == BaronRules.kept().varg_site:
		return BaronRules.kept().varg_mult
	if at == BaronRules.kept().captain_site and night.dark_kind(pin) == "strong":
		return BaronRules.kept().captain_mult
	if night.dark_kind(pin) == "finale":
		var base: Array = BaronRules.kept().finale_mult[clampi(int(pin.get("index", 0)), 0, 2)]
		var lean: float = 1.0 + BaronRules.kept().finale_lean * clampf(night.party_level - BaronRules.kept().finale_par, -2.0, 2.0)  # 파티가 낮으면 조금 약하게, 높으면 조금 세게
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
## 의심 레벨은 이 위에 그대로 더해짐
func _early_mult(pin: Dictionary, r: DarkRules) -> Array:
	var night: NightMapLogic = _n()
	var span: Array = r.early_power.get(int(night.map.site(night.pin_site(pin)).get("near_k", 0)), [])
	if night.side_open() and NightMapLogic.SIDE_PATH.has(night.pin_site(pin)):  # 2일 밤 옆길 (C-269): 송곳니와 싸운 뒤라 조금 쉽게
		span = r.side_path_power
	if span.size() < 3 or not r.early_kinds.has(String(pin.get("kind", ""))):
		var few: int = pin_enemies(pin).size()  # 수가 는 만큼 하나하나는 약하게
		var thin: float = float(few) / maxi(few + extra_foes(pin).size(), 1)
		return [thin, thin]
	var plain: float = BattlePower.rules().foes(pin_enemies(pin) + extra_foes(pin), int(pin.get("level", 1)), [1.0, 1.0], true, int(span[2]))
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


## instant: [즉결] (C-163) — 즉결 조건이면 요청에 "instant" (화면이 전투 화면 없이 끝까지 돌림), 아니면 보통 전투
func request_pin_battle(pin: Dictionary, instant: bool = false) -> void:
	var night: NightMapLogic = _n()
	pin.erase("instant_ask")
	var index: int = int(pin.index)
	if pin.has("hidden_reward") and not bool(pin.get("paid", false)):  # 숨은 자리 여는 값 (C-176): 등불 · 강철
		pin.paid = true
		var paid: String = night.site_work.pay_hidden(String(pin.hidden_reward))
		if paid != "":
			night.message.emit("숨은 자리로 들어간다. (%s)" % paid)
	var enemies: Array[String] = pin_enemies(pin)
	if enemies.is_empty():
		return
	var initiative: EncounterData.Initiative = EncounterData.Initiative.PLAYER_FIRST
	var first: Array = pin.get("enemy_first", [])
	if not pin.kind in ["boss", "core", "lamp", "land_guard", "land_lord", "land_raid", "fortress"] and (enemies.any(func(id: String) -> bool: return night.tier(id) == BattleTypes.Tier.ELITE) or (index < first.size() and bool(first[index]))):
		initiative = EncounterData.Initiative.ENEMY_FIRST
	if pin.kind == "caravan" and bool(pin.get("ahead", false)) and index == 0:  # 상단을 앞질러 기다림: 기습 (C-053)
		initiative = EncounterData.Initiative.AMBUSH
	var sus_added: Dictionary = night.sus.add_extras(night.site_realm(night.site), enemies) if not pin.kind in ["core", "lamp", "land_guard", "land_lord", "land_raid", "fortress"] and not night.west_only and not pin.has("oath_rescue") else {}  # 끄나풀 · 현상금 사냥꾼 (C-161)
	var lessons: Array = pin.get("lessons", [])
	var here: Dictionary = night.map.site(night.site)
	battle = {"enemies": enemies, "enemy_level": pin_level(pin), "initiative": initiative, "site": night.site,
		"lesson": int(lessons[index]) if index < lessons.size() else 0,
		"witnesses": witness_count(night.site, pin),  # 목격자 (C-127)
		"finale": pin.kind == "core", "retreat": pin.kind in ["boss", "fortress"] or pin.has("land") or pin.has("guest") or pin.has("oath_rescue"), "oath_rescue": String(pin.get("oath_rescue", "")), "guest": String(pin.get("guest", "")) if index == 0 else "", "reserves": (pin.get("reserves", []) as Array).duplicate(),  # 결전 (C-119): 져도 게임 오버가 아님 · 원군
		"exp_bonus": (load(NightMapLogic.LANES_PATH) as SidePathTable).exp_bonus if pin.has("lane") and index == 0 else 0,
		"gold_mult": night.rules.road_gold_mult if bool(here.get("road", false)) else 1.0,  # 동 큰길 (C-097)
		"blood_mult": pow(night.rules.depth_blood_mult, maxi(int(here.get("depth", 1)) - 1, 0)),  # 남 지하 층 (C-097)
		"blood_share": NightMapLogic.blood_share(night.rules), "blood_base": night.blood_full,  # 밤 피 비율 (C-321)
		"back_bite": night.rules.back_bite_chance if night.day <= night.rules.back_bite_until_day and not night.west_only else 0.0, "back_bite_enemies": night.rules.back_bite_enemies,  # 1~3일 늑대 뒷줄 (C-098). 서장엔 없음 (C-146)
		"no_enrage": night.west_only}  # 서장 (C-146): 70초 뒤 적 공격력 누적 없음
	battle.extras = extra_foes(pin)
	battle.waves = _later_waves(pin)
	battle.rounds = wave_count(pin)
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
	if pin.has("lamp"):  # 이웃의 등 훔치기 (2막, GimmickLantern)
		battle.hands = [String(Act2Plan.land(String(pin.lamp)).get("hand", "lantern"))]
		battle.hands_stage = String(Act2Plan.land(String(pin.lamp)).stage)
		battle.no_dawn = (battle.hands as Array).has("keep")
	if pin.has("land"):  # 2막 결판: 정해진 무대. 등을 훔쳤으면 주인전이 유리하게 시작
		battle.hands_stage = String(pin.land_stage)
		if pin.kind == "land_lord" and Act2Plan.lamp_of(night.flags, String(pin.land)) == Act2Plan.STOLEN:
			battle.hands = ["cloud"]
		if pin.kind == "land_raid":
			battle.no_dawn = true
			if bool(pin.get("keep", false)):
				battle.hands = ["keep", "shade", "raid"]
	if pin.kind == "fortress":  # 백야 요새 세 판: 무대 · 거울
		battle.no_dawn = true
		battle.hands_stage = String(Act2Plan.FORT.stages[clampi(index, 0, 2)])
		if index == 1:
			battle.hands = ["mirrors", "mirrors:" + Act2Plan.mirror_lands(night.flags)]
		elif index == 2:  # 남쪽 준비: 백야등이 한 칸 어둡게 시작
			battle.hands = Act2Plan.fort_hands(night.flags)
		else:
			battle.hands = ["gate"]
		battle.hands = (battle.hands as Array) + ["fort_light:%d" % Act2Plan.fort_light(night.flags)]
	_act2_sides(battle)
	if pin.has("dark_stage"):  # 사연 전투: 정해진 무대
		battle.dark_stage = String(pin.dark_stage)
	elif kind_switch == "prologue":  # 서장 전투 4 (C-203 6-1): 자리마다 정해진 무대 · 새 전투용 적 배율
		var pro: DarkRules = DarkRules.kept()
		battle.dark_stage = String(pro.prologue_stages.get(night.site, ""))
		battle.dark_mult = foe_mult(pin) if pro.prologue_mult.has(night.site) else []
	elif kind_switch == "finale":  # 핵심부 결전 (5-3): 연속 3판의 무대 (판마다 어둠이 좁아짐)
		var fin: PackedStringArray = DarkRules.kept().finale_stages
		if not fin.is_empty():
			battle.dark_stage = fin[clampi(index, 0, fin.size() - 1)]
		battle.dark_stage = BaronRules.kept().finale_stages[clampi(index, 0, 2)]
		if index < 2 and String(night.flags.get(Flags.RULE_PATH, "")) == "love":  # 자애: 마을 사람이 따라나섬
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
	if intro != "" and not night.flags.has(Flags.SEEN + intro):  # 전투 앞 연출 (C-167): 런에 한 번
		night.flags[Flags.SEEN + intro] = true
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


## 2막: 배운 새 손동작 · 부탁을 들어준 이웃의 도움 (밤에 한 번)
func _act2_sides(request: Dictionary) -> void:
	var night: NightMapLogic = _n()
	var hands: Array = request.get("hands", []) + Act2Plan.hands(night.flags)
	if not hands.is_empty():
		request.hands = hands
	var friend: String = Act2Plan.helper(night.flags)
	if friend != "" and int(night.flags.get(Flags.ACT2_HELPED, 0)) != night.day and (request.reserves as Array).is_empty():
		night.flags[Flags.ACT2_HELPED] = night.day
		request.reserves = [String(Act2Plan.land(friend).help)]
		night.message.emit(String(Act2Plan.land(friend).help_said))


## 전투가 끝난 뒤: 이기면 다음 전투로 (남았으면) 또는 핀 끝 (field-play.md 5장). 도망은 없음 (C-051). 핀에서 일어나는 일은 NightBattleEnd.
## extra_minutes: 새벽빛에 밀려 더 쓴 밤 시간
func resolve_battle(result: BattleOutcome.Result, extra_minutes: int = 0) -> void:
	var night: NightMapLogic = _n()
	var at: String = String(battle.get("site", night.site))
	var minutes: int = night.rules.minutes_battle + extra_minutes
	if result == BattleOutcome.Result.VICTORY:  # 섞인 끄나풀 · 현상금 사냥꾼을 잡음 (C-161)
		night.sus.won(battle.get("sus", {}))
	var was_dark: bool = String(battle.get("dark_kind", "")) != ""
	var rounds: int = int(battle.get("rounds", 1))
	battle = {}
	var pin: Dictionary = night.pins.get(at, {})
	match result:
		BattleOutcome.Result.RETREAT:
			_end.pushed_back(minutes)
		BattleOutcome.Result.DEFEAT:
			_end.lost(pin, at, was_dark)
		BattleOutcome.Result.VICTORY:
			_end.won(pin, at, minutes, rounds)
	night.changed.emit()


## 전투 전리품을 이 밤의 전리품에 (이겼을 때 · 새 전투는 빛에 밀려났을 때도 그때까지 쓰러뜨린 몫). reward_items는 "가죽 1" 같은 이름 문자열
func add_battle_loot(logic: BattleOutcome) -> void:
	var night: NightMapLogic = _n()
	if logic.get_result() != BattleOutcome.Result.VICTORY and logic.get_result() != BattleOutcome.Result.RETREAT:
		return
	if String(night.pin_here().get("kind", "")) == "core" and int(night.pin_here().get("index", 0)) + int(battle.get("rounds", 1)) == 2 and logic.witness_escaped > 0:  # 안뜰의 목격자를 놓침 (C-260)
		var last: Array = night.pin_here().battles
		last[2] = String(last[2]) + "|" + BaronRules.kept().finale_extra
		night.message.emit("달아난 병사가 남작에게 알렸다. (마지막 전투의 적 +1)")
	if logic.get_suspicion() > 0:  # 달아난 목격자 (C-203 2-6 · 5-1): 한 전투 최대 +15
		night.suspicion += logic.get_suspicion()
		night.message.emit("본 사람이 살아서 달아났다. (내일 의심 +%d)" % logic.get_suspicion())
	var blood: int = logic.get_blood_full()
	blood = ceili(blood * _feared())
	night.site_work.add_loot("blood", BattleOutcome.blood_step(night.blood_full, blood, NightMapLogic.blood_share(night.rules)), blood)  # C-321
	night.site_work.add_loot("gold", ceili(logic.get_reward_gold() * _feared()))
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


## 공포로 경비를 건너뛴 결판은 전리품이 절반 (2막)
func _feared() -> float:
	return 0.5 if String(_n().pin_here().get("kind", "")) == "land_lord" and String(_n().flags.get(Flags.RULE_PATH, "")) == "fear" else 1.0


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
	night.site_work.add_loot(mat, research_amount(s, String(pin.get("kind", ""))))
	if String(pin.get("kind", "")) == "boss":  # 경계의 표식 (C-320): 먼 곳 연구 · 포탈 수리
		night.site_work.add_loot("realm_mark", 1)


## 그 자리에서 이긴 전투 한 번의 연구 재료 수 (kind = 핀 종류)
func research_amount(s: Dictionary, kind: String) -> int:
	var night: NightMapLogic = _n()
	var n: int = night.rules.research_strong if kind in ["elite", "boss", "core"] else night.rules.research_win
	if String(s.get("kind", "")) == "twig":
		n += night.rules.research_twig
	if kind == "bandit" or s.has("depth") or bool(s.get("ore", false)):  # 동 도적 야영지 · 남 묘소 층 · 북 갱도 칸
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
		if hid == "" or night.flags.has(Flags.CLEARED + hid) or night.hidden_lock_reason(hid) != "":
			return {}
		return {"grade": "sure", "kind": "ruin", "group": "|".join(NightMapLogic.HIDDEN[hid].battles)}
	if role.begins_with("clue") and not night.gate_cleared(night.site_realm(id)) and not night.flags.has(Flags.CLUE + "%s:%s" % [night.site_realm(id), role.trim_prefix("clue")]):
		return {"grade": "maybe", "kind": "", "group": ""}  # 흔적: 지키는 무리가 있을 수도
	if bool(s.get("twig_end", false)):
		var depth: int = 1 if night.flags.has(Flags.TWIG_TAKEN + id) else int(s.twig_depth)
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
	if droppers.is_empty():  # 적의 전리품 (가죽 · 뼈 · 은 조각 …)
		droppers = _item_droppers(mat)
	if droppers.is_empty():
		return 0
	if String(fight.group) != "":
		return Array(String(fight.group).split("|", false)).filter(func(e: String) -> bool: return droppers.has(e)).size()
	if String(fight.kind) == "" and not bool(night.map.site(id).get("twig_end", false)) and not Array(night.map.pin_kinds(id)).any(func(k: String) -> bool: return _fight_kind_ok(k, id) and not NightMapLogic.FIXED_GROUP_KINDS.has(k)):
		return 0
	var table: String = String(night.map.zone(String(night.map.site(id).get("zone", ""))).get("encounters", "")).replace(";", "|")
	return 1 if Array(table.split("|", false)).any(func(e: String) -> bool: return droppers.has(e)) else 0


static var _droppers: Dictionary = {}


## 그 아이템을 떨어뜨리는 적 id들 (enemies.csv reward_items). 한 번 찾아 둠
static func _item_droppers(mat: String) -> Array[String]:
	if _droppers.is_empty():
		for file_name in DirAccess.get_files_at("res://data/enemies/"):
			var foe: UnitData = load("res://data/enemies/" + file_name.trim_suffix(".remap")) as UnitData
			if foe == null:
				continue
			for entry in foe.reward_items:
				var id: String = ItemData.id_by_name(entry.rsplit(" ", true, 1)[0])
				var list: Array = _droppers.get_or_add(id, [])
				list.append(foe.id)
	var out: Array[String] = []
	out.assign(_droppers.get(mat, []))
	return out


## 지금 차례 전투의 적 레벨
func pin_level(pin: Dictionary) -> int:
	var night: NightMapLogic = _n()
	var lamp: int = maxi(int(night.map.site(String(pin.get("site", ""))).get("depth", 1)) - 1, 0) if night.crypt_lamp else 0  # 묘지기의 등 (C-322)
	return maxi(int(pin.get("level", 1)) - lamp, 1) + night.sus.level_bonus(night.site_realm(String(pin.get("site", ""))))  # 수도원 70↑ (C-161)


## 옛 저장의 이어 싸우던 핀을 끝냄 (NightMapLogic.from_dict)
func settle_old(pin: Dictionary, at: String) -> void:
	_end.settle_old(pin, at)


## 이긴 자리에서 바로: 도적의 금고 · 보급 창고 안쪽
func loot_inner(pin: Dictionary) -> void:
	var night: NightMapLogic = _n()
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
	if night.in_tutorial() or String(pin.get("kind", "")) in ["boss", "core", "lamp", "land_guard", "land_lord", "land_raid", "fortress"]:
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
