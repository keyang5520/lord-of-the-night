extends SceneTree
## 밤 지도의 짧은 손놀이 (HandPlay)와 그 보너스 · 선택지 그림
## 실행: python tests/run_tests.py hand_play

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_test_kinds()
	_test_bonus()
	_test_arrive()
	_test_pictures()
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print("  ok   " if cond else "  FAIL ", label)
	if not cond:
		_failures += 1


## 잘하는 손: 맞는 때에만 누름
func _play_well(p: HandPlay) -> void:
	for i in 4000:
		if p.over:
			return
		p.tick(0.02)
		match p.kind:
			"pick":
				p.press(p.lit)
			"tie":
				p.press(p.hits)
			"strike":
				if absf(p.needle - p.zone) < 0.04:
					p.press()
			"lock":
				if absf(wrapf(p.needle - p.zone, -0.5, 0.5)) < 0.03:
					p.press()
			"hold":
				if not p.holding:
					p.press()
				elif p.fill >= p.zone:
					p.release()


func _test_kinds() -> void:
	print("[다섯 방식]")
	for kind: String in HandPlay.NEED:
		var good := HandPlay.new(kind, "", 30.0, 5)
		_play_well(good)
		_check(good.over and good.score() == 1.0, "%s: 제때 누르면 만점 (%.1f초 남음)" % [kind, good.left])
		var idle := HandPlay.new(kind, "", 8.0, 5)
		for i in 900:
			idle.tick(0.01)
		_check(idle.over and idle.score() == 0.0, "%s: 안 눌러도 8초면 끝남" % kind)
	var mash := HandPlay.new("strike", "ore", 8.0, 5)
	mash.needle = 0.0
	mash.zone = 0.7
	_check(not mash.press() and mash.stun > 0.0, "빗나가면 잠깐 못 누름 (마구 누르기 막음)")
	mash.needle = mash.zone
	_check(not mash.press() and mash.hits == 0, "그동안은 맞아도 안 셈")
	var spill := HandPlay.new("hold", "spring", 8.0, 5)
	spill.press()
	for i in 200:
		spill.tick(0.01)
	_check(not spill.holding and spill.hits == 0 and not spill.over, "넘치면 처음부터, 끝나지는 않음")


func _night(kind: String, event: String = "") -> NightMapLogic:
	var rules: FieldRules = load("res://data/field/rules.tres").duplicate()
	rules.small_chance = ""
	rules.trinket_chest_chance = 0.0
	var night := NightMapLogic.new(load(RunState.FRONTIER_MAP), rules, 9)
	night.rng.seed = 3
	night.site = "w_t2"
	var pin: Dictionary = night.pins_maker.make_pin(kind, "w_t2", night.load_events())
	if event != "":
		pin.event = event
	if kind == "convoy":
		pin.freed = true
	night.pins = {"w_t2": pin}
	return night


func _gain(kind: String, option: String, key: String, skill: float, event: String = "") -> int:
	var night: NightMapLogic = _night(kind, event)
	night.site_work.act(option, skill)
	return int(night.loot.get(key, 0)) if key != "heal" else night.party_heal_pct


func _test_bonus() -> void:
	print("[보너스: 못해도 기본, 잘하면 조금 더]")
	for row: Array in [["gather", "gather:herb", "herb", ""], ["treasure", "open", "gold", ""], ["spring", "spring", "heal", ""], ["event", "choice:0", "gold", "wounded_bandit"], ["event", "choice:1", "blood", "wounded_bandit"], ["convoy", "free", "gold", ""]]:
		var base: int = _gain(row[0], row[1], row[2], 0.0, row[3])
		var poor: int = _gain(row[0], row[1], row[2], 0.2, row[3])
		var best: int = _gain(row[0], row[1], row[2], 1.0, row[3])
		_check(poor == base and best > base and best <= maxi(roundi(base * 1.31), base + 6), "%s %s: 건너뜀 %d · 서툶 %d · 만점 %d" % [row[0], row[1], base, poor, best])
	var calm: NightMapLogic = _night("gather")
	_check(calm.site_work.hand_play("pass").is_empty() and not calm.site_work.hand_play("gather:meat").is_empty(), "지나가기엔 놀이 없음")
	var wagon: NightMapLogic = _night("event", "church_patrol")
	_check(wagon.site_work.hand_play("choice:0").is_empty() and wagon.site_work.hand_play("choice:1").is_empty(), "숨기 · 싸우기에는 놀이를 안 붙임")


func _test_arrive() -> void:
	print("[도착]")
	var fast: NightMapLogic = _night("treasure")
	fast.arrive_pin()
	_check(bool(fast.pins["w_t2"].done) and int(fast.loot.get("gold", 0)) > 0, "자동 진행 · 테스트: 보물을 바로 받음")
	var slow: NightMapLogic = _night("treasure")
	slow.hands_on = true
	slow.arrive_pin()
	_check(not bool(slow.pins["w_t2"].done) and slow.site_work.pin_options().any(func(o: Dictionary) -> bool: return o.id == "open"), "손으로 여는 중엔 [상자를 연다]를 기다림")


func _test_pictures() -> void:
	print("[그림]")
	for scene: String in PinPicture.SCENES:
		for it: Array in PinPicture.SCENES[scene]:
			if PinPicture.art(String(it[0])) == null:
				_check(false, "장면 %s의 그림 없음: %s" % [scene, it[0]])
	for path: String in PinPicture.CARD_ART.values() + PinPicture.ITEM_ART.values():
		if PinPicture.art(path) == null:
			_check(false, "카드 그림 없음: " + path)
	var rules: FieldRules = load("res://data/field/rules.tres")
	for realm: String in rules.gather_by_realm:
		for entry in ActGoods.text(String(rules.gather_by_realm[realm])).split("|", false):
			_check(PinPicture.card_art("gather:" + entry.get_slice(":", 0)) != null, "%s 채집 %s의 그림" % [realm, entry.get_slice(":", 0)])
