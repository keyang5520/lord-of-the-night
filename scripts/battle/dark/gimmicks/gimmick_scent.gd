class_name GimmickScent
extends DarkGimmick
## 은갈기 아스트라의 냄새 (2막 시험판): 영주가 마지막으로 손을 쓴 자리에 냄새가 남고, 아스트라가 맡아 2초 뒤 그 자리를 덮침. 어둠 속이어도.
## 그사이 다른 자리의 적을 낚아채면 냄새가 옮겨 가 헛치고, 등을 보임. 던진 적에게는 냄새가 묻어 아스트라가 제 편을 덮침.
## 아스트라를 낚아채도 냄새가 남고, 혼자 남으면 무리를 한 마리씩 부름.
## 무리도 다 떨어졌으면 (냄새를 옮길 적이 없음) 빈 땅을 짚어 (누름) 냄새를 옮김: 그 손은 늦게 돌아옴.
## HP 절반: 구름이 얇아져 달빛이 넓어짐. 등을 훔쳤으면 (hands의 cloud) 구름 하나가 더 있는 채 시작.

var _has: bool = false
var _spot: Vector2 = Vector2.ZERO
## 냄새가 묻은 적 (던져진 적). 냄새가 따라다님
var _on: DarkUnit = null
## 맡는 중: 남은 초 (0 = 아님) · 덮칠 자리
var _sniff: float = 0.0
var _aim: Vector2 = Vector2.ZERO
var _wait: float = 0.0
## 헛쳐서 등을 보이는 초
var _open: float = 0.0
var _extra_cloud: bool = false
## 부를 늑대 · 혼자 남은 초 · 부른 수
var _wolf: UnitData = null
var _alone: float = 0.0
var _called: int = 0


func setup(encounter: EncounterData) -> void:
	_extra_cloud = encounter.hands.has("cloud")


func begin() -> void:
	_wait = rules.scent_first
	for unit in foes():
		if unit != boss:
			_wolf = unit.data  # 맨 끝의 부하
	if _extra_cloud:
		logic.clouds.append({"x": 620.0, "w": logic.dark.cloud_width})
	logic.throw_landed.connect(func(unit: DarkUnit, _hits: int) -> void:
		if unit != boss:
			_on = unit
			_mark(unit.pos))
	logic.stroked.connect(func(_from: Vector2, to: Vector2, hits: int) -> void:
		if hits > 0:
			_on = null
			_mark(to))


func _mark(at: Vector2) -> void:
	_has = true
	_spot = at


func snatched(target: DarkUnit, _killed: bool) -> void:
	if target == boss and _sniff > 0.0:  # 맡는 동안 제 몸에 닿은 손으로는 못 속임
		return
	_on = null
	if target == boss and _open > 0.0:  # 등을 보인 동안 낚아챈 손은 냄새를 못 남김 (잘 푼 몫)
		_has = false
		return
	_mark(target.pos)


## 맡는 동안 곁에 다른 적이 하나도 없으면 빈 땅을 짚어 냄새를 옮길 수 있음
func touch(p: Vector2) -> bool:
	if _sniff <= 0.0 or foes().size() > 1 or not hand_free() or p.distance_to(_aim) <= rules.scent_radius:
		return false
	logic.reach_out(logic.clamp_stage(p))
	_on = null
	_mark(logic.clamp_stage(p))
	happened.emit("stop", _spot)
	said.emit(null, "미라벨이 빈 땅을 짚어 냄새를 옮겼습니다")
	return true


## 냄새가 묻은 적이 쓰러지면 냄새도 사라짐 (던져 부딪혀 죽은 자리에 안 남게)
func fallen(unit: DarkUnit) -> void:
	if unit == _on:
		_on = null
		_has = false


## 등을 보이는 동안이 아니면 달빛 속에서 낚아챈 손을 물어뜯음
func hits_back(unit: DarkUnit) -> bool:
	return unit == boss and _open <= 0.0


## 지금 냄새가 나는 자리
func scent() -> Vector2:
	return _on.pos if _on != null and _on.on_stage() else _spot


func tick(dt: float) -> void:
	_open = maxf(_open - dt, 0.0)
	if not boss.on_stage():
		return
	_tick_pack(dt)
	if _sniff > 0.0:
		if boss.is_held():  # 맡는 동안 굳히면 냄새를 놓침
			_sniff = 0.0
			_has = false
			_wait = rules.scent_every_half if is_half else rules.scent_every
			happened.emit("stop", boss.pos)
			return
		if _on != null and _on.on_stage():
			_aim = _on.pos
		_sniff -= dt
		if _sniff <= 0.0:
			_leap()
		return
	_wait -= dt
	if _wait <= 0.0 and _has and can_act(boss) and boss.wind_left <= 0.0:
		_sniff = rules.scent_seconds
		_aim = scent()
		said.emit(boss, "…거기냐.")
		happened.emit("charge", _aim)


## 혼자 남으면 무리를 부름: 냄새를 옮길 다른 적이 늘 하나는 있게
func _tick_pack(dt: float) -> void:
	if foes().size() > 1 or _called >= rules.scent_call_most or _wolf == null:
		_alone = 0.0
		return
	_alone += dt
	if _alone >= rules.scent_call and can_act(boss):
		_alone = 0.0
		_called += 1
		var from: Vector2 = Vector2(logic.dark.stage_width - 40.0, 150.0 if boss.pos.y > 250.0 else 400.0)
		bring(_wolf, from, rules.scent_call_hp)
		said.emit(boss, "…나와라.")
		happened.emit("moon", from)


func _leap() -> void:
	_sniff = 0.0
	_wait = rules.scent_every_half if is_half else rules.scent_every
	boss.pos = logic.clamp_stage(_aim)
	happened.emit("broke", boss.pos)
	if _on != null and _on.on_stage():  # 냄새가 묻은 제 편
		var prey: DarkUnit = _on
		_on = null
		said.emit(null, "냄새에 속은 아스트라가 %s 덮쳤습니다" % BattleTypes.josa(prey.get_display_name(), "을", "를"))
		logic.damage(prey, maxi(roundi(boss.data.attack * rules.scent_prey * logic.dark.deal_mult), 1), boss, {"cast": true})
		_miss()
	elif _has and scent().distance_to(_aim) <= rules.scent_radius:
		logic.hit_lord(boss, rules.scent_hit, "냄새")
		var lost: int = mini(logic.carried_blood, rules.scent_blood)  # 물리면 지닌 피를 빼앗김: 다음 스킬이 멀어짐
		logic.carried_blood -= lost
		said.emit(null, "아스트라에게 물렸습니다! 지닌 피 −%d" % lost if lost > 0 else "아스트라에게 물렸습니다!")
		for unit in allies():
			if unit.pos.distance_to(boss.pos) <= rules.scent_radius:
				logic.damage(unit, maxi(roundi(boss.data.attack * logic.dark.enemy_damage_mult), 1), boss, {"cast": true})
	else:
		said.emit(null, "냄새가 옮겨 갔습니다. 아스트라가 등을 보입니다")
		_miss()
	_has = false


func _miss() -> void:
	_open = rules.scent_open
	logic.freeze(boss, rules.scent_open)
	happened.emit("open", boss.pos)


## 냄새를 맡는 동안은 제자리
func act(unit: DarkUnit, _dt: float) -> bool:
	return unit == boss and _sniff > 0.0


func soften(victim: DarkUnit, amount: int, _info: Dictionary) -> int:
	return roundi(amount * rules.scent_open_mult) if victim == boss and _open > 0.0 else amount


func casts(unit: DarkUnit) -> bool:
	return unit != boss


func counts_lit(unit: DarkUnit) -> bool:
	return unit != boss


func half() -> void:
	for cloud in logic.clouds:
		cloud.w = float(cloud.w) * rules.scent_cloud
	said.emit(null, "구름이 얇아집니다. 달빛이 넓어졌습니다")
	happened.emit("moon", boss.pos)


func hint() -> String:
	if _open > 0.0:
		return "아스트라가 등을 보입니다! 지금 낚아채세요 (피해 ×%s)" % BattleOutcome.sec(rules.scent_open_mult)
	if _sniff > 0.0 and foes().size() <= 1:
		return "아스트라가 냄새를 맡았습니다! 떨어진 빈 땅을 눌러 냄새를 옮기세요"
	if _sniff > 0.0:
		return "아스트라가 냄새를 맡았습니다! 다른 자리의 적을 낚아채 냄새를 옮기세요" + (" · 던진 적에게도 묻습니다" if logic.can_throw() else "")
	return "냄새 · 마지막으로 손을 쓴 자리를 아스트라가 덮칩니다 (물리면 지닌 피 −%d)" % rules.scent_blood


func marks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _has:
		out.append({"shape": "scent", "pos": scent(), "unit": _on if _on != null and _on.on_stage() else null})
	if _sniff > 0.0:
		out.append({"shape": "trail", "pos": _aim, "from": boss})
		out.append({"shape": "oil", "pos": _aim, "radius": rules.scent_radius})
		out.append({"shape": "ring", "unit": boss, "pos": boss.pos, "color": Color("ff7a2c"), "text": "킁… %d" % ceili(_sniff)})
	return out


func ai() -> bool:
	if _open > 0.0:
		return ai_grab(boss, true)
	if _sniff > 0.0 and scent().distance_to(_aim) <= rules.scent_radius:
		for unit in foes():
			if unit != boss and unit.pos.distance_to(_aim) > rules.scent_radius and ai_grab(unit):
				return true
		if foes().size() <= 1:
			return touch(Vector2(200.0 if _aim.x > 450.0 else 700.0, 250.0))
		return _on == null and _sniff < 1.2 and ai_toss(boss.pos)
	return false
