class_name DarkMenace
extends RefCounted
## 「노림」: 보통 밤 전투의 적이 불빛 안에서 자세를 잡고, 몇 초 뒤 가장 다친 동료를 크게 치거나 (STRIKE) 횃불을 치켜들어 영주를 비춤 (KINDLE).
## 불빛 안이라 그냥은 손이 안 닿음 → 스킬로 끊거나 · 불빛 속 낚아채기로 욕심내거나 · 피의 가호로 버티거나 · 그냥 맞음. 매 전투의 질문 하나.
## 웹으로 치면 전투 로직에 끼우는 플러그인. DarkBattleLogic.step()이 부르고, 화면은 아래 시그널과 by · at · left만 읽음. 값은 DarkRules 「노림」.

signal started(by: DarkUnit, at: DarkUnit)
signal delayed(by: DarkUnit)
signal broken(by: DarkUnit, why: String)
signal landed(by: DarkUnit, at: DarkUnit)

## STRIKE 동료 치기 · KINDLE 횃불 치켜들기 · HYMN 사제의 찬송 (적을 모두 낫게 함) · DRAIN 망령이 지닌 피를 노림
enum Kind { STRIKE, KINDLE, HYMN, DRAIN }

## 장막 · 불씨 삼키기로 끌 수 있는 빛
const DOUSABLE: Array[int] = [DarkTypes.Light.CAMPFIRE, DarkTypes.Light.TORCH, DarkTypes.Light.FLARE]
## 영주 AI가 답으로 써 보는 순서 (싼 것부터)
const ANSWERS: Array[String] = ["dh_snuff", "dh_tether", "dh_veil", "dh_dread", "dh_whisper", "dh_mist", "dh_puppet", "dh_eclipse", "dh_bless"]

var logic: DarkBattleLogic
## 지금 노리는 적 (없으면 null) · 맞을 동료 (KINDLE이면 null) · 남은 초
var by: DarkUnit = null
var at: DarkUnit = null
var kind: Kind = Kind.STRIKE
var left: float = 0.0
## 이번 노림이 자세를 잡는 초 (남은 비율의 기준)
var total: float = 1.0
## 이 전투에서 시작한 · 끊은 · 맞은 횟수 (결과 · 리포트)
var begun: int = 0
var stopped: int = 0
var landed_count: int = 0

var _wait: float = 0.0
## 불빛 안에서 시작했나 (어둠에서 시작한 노림은 빛을 잃어서 끊기지 않음: 낚아채면 됨)
var _lit_start: bool = true
var _last: DarkUnit = null
## 이번 노림을 불빛 속 손으로 이미 늦췄나
var _delayed: bool = false
## 치켜든 횃불: 유닛 → {left, radius (원래)}
var _bright: Dictionary = {}


func _init(p_logic: DarkBattleLogic) -> void:
	logic = p_logic
	_wait = logic.dark.menace_first
	logic.skill_used.connect(func(id: String) -> void:  # 망령: 피를 써 버리면 빼앗을 것이 흐트러짐
		if by != null and kind == Kind.DRAIN and _costs(id):
			var ghost: DarkUnit = by
			_stop("피는 이미 흘렀다")
			ghost.charmed = logic.dark.wraith_bare  # 허공을 움킨 망령: 잠깐 형체가 드러나 어둠 속에서도 손에 잡힘
			logic.freeze(ghost, logic.dark.whisper_hold)
			logic.skill_felt.emit(ghost, "charm", "형체가 드러났다! ×%s" % String.num(logic.dark.charm_mult, 1)))


## 이 전투에 「노림」이 있나: 정한 종류이고, 진행표 · 강한 몹 장치가 이미 질문을 던지지 않는 전투
static func fits(p_logic: DarkBattleLogic) -> bool:
	return p_logic.dark.menace_kinds.has(p_logic.kind) and p_logic.beats == null and p_logic.gimmick == null


func step(dt: float) -> void:
	_tick_bright(dt)
	if by == null:
		_wait -= dt * (logic.dark.menace_exposed_rate if logic.lord_exposed > 0.0 else 1.0)  # 드러난 영주는 적을 대담하게 함
		if _wait <= 0.0 and not _begin():
			_wait = 0.5
		return
	var why: String = _why_broken()
	if why != "":
		_stop(why)
		return
	left -= dt
	if left <= 0.0001:
		_land()


## 영주의 손 (낚아채기 · 한 획)이 닿음: 어둠 속이면 끊기고 휘청임. 불빛 속이면 (다 보이는 손이라) 한 번만 조금 늦출 뿐 — 쓰러뜨려야 끊김
func touched(unit: DarkUnit, lit: bool = false) -> void:
	if by == null or unit != by:
		return
	if lit and by.is_active():
		if not _delayed:
			_delayed = true
			left += logic.dark.menace_lit_delay
			total = maxf(total, left)
			delayed.emit(by)
		return
	if by.is_active():
		logic.freeze(by, logic.dark.menace_stagger)
	_stop("손에 끊겼다")


## 이 스킬이 지금의 노림에 답이 되나 (칸이 빛남 · 영주 AI)
func answered_by(id: String) -> bool:
	if by == null:
		return false
	if kind == Kind.DRAIN:
		return _costs(id)
	if not _lit_start and id in ["dh_veil", "dh_snuff", "dh_mist", "dh_eclipse"]:
		return false
	match id:
		"dh_whisper":
			return by.can_be_lured()
		"dh_tether", "dh_puppet", "dh_mist", "dh_eclipse", "dh_dread", "dh_fang":
			return true
		"dh_veil":
			return kind != Kind.HYMN and logic.lights_at(by.pos).all(func(l: Dictionary) -> bool: return DOUSABLE.has(int(l.kind)))
		"dh_snuff":  # 제가 든 횃불 하나에만 비칠 때
			return logic.lights_at(by.pos).all(func(l: Dictionary) -> bool: return l.owner == by)
		"dh_bless":
			return kind == Kind.STRIKE
	return false


func _costs(id: String) -> bool:
	var skill: SkillData = DarkLordAi.skill_of(logic, id)
	return skill != null and logic.skill_cost(skill) > 0


## 영주 AI 「조심스러운 손」: 쓸 수 있는 답 하나를 씀. 썼으면 true
func answer() -> bool:
	if by == null or left > total - logic.dark.menace_ai_wait:
		return false
	if kind == Kind.HYMN and logic.focus_target != by:  # 동료를 사제에게
		logic.set_focus(by)
		return true
	for id in ANSWERS:
		var skill: SkillData = DarkLordAi.skill_of(logic, id)
		if skill == null or not answered_by(id) or logic.skill_block_reason(skill, by if logic.skill_target_kind(skill) in ["enemy", "throw", "drag"] else null) != "":
			continue
		if id == "dh_bless" and at != null and at.haste > left:  # 이미 버틸 준비가 됨
			return false
		var spot: Vector2 = by.pos if logic.skill_target_kind(skill) == "spot" else Vector2(-1, -1)
		if logic.use_skill(skill, by if logic.needs_target(skill) else null, spot):
			return true
	return false


## 맞으면 잃는 HP (피의 가호를 받는 중이면 줄어듦)
func hurt() -> int:
	if at == null:
		return 0
	var ratio: float = lerpf(logic.dark.menace_hurt_low, logic.dark.menace_hurt_high, clampf((logic.enemy_level - 1) / 7.0, 0.0, 1.0))
	return maxi(roundi(at.data.max_hp * ratio * (logic.dark.menace_bless_mult if at.haste > 0.0 else 1.0) * (logic.dark.trinket_menace if at.data.gear_options.has("menace_half") else 1.0)), 1)


## 다음 노림까지 쉬는 초: 적이 많을수록 짧음
func _rest() -> float:
	return lerpf(logic.dark.menace_every, logic.dark.menace_every_many, clampf((logic.foes_left() - 2) / 3.0, 0.0, 1.0))


func _begin() -> bool:
	var victim: DarkUnit = null
	for unit in logic.stage_units:
		if unit.is_ally() and unit.on_stage() and (victim == null or unit.hp_ratio() < victim.hp_ratio()):
			victim = unit
	if victim == null:
		return false
	var torch_turn: bool = begun % 2 == 1  # 두 번에 한 번은 횃불 (든 적이 있을 때)
	var best: DarkUnit = null
	for unit in logic.stage_units:
		if not (_can_aim(unit) or _can_pray(unit) or _can_drain(unit)):
			continue
		if best == null or _worth(unit, torch_turn) > _worth(best, torch_turn):
			best = unit
	if best == null:
		return false
	by = best
	by.noticed = true
	_lit_start = logic.unit_lit(by)
	_delayed = false
	if best.tag == "priest":
		kind = Kind.HYMN
	elif best.tag == "wraith":
		kind = Kind.DRAIN
	else:
		kind = Kind.KINDLE if torch_turn and logic.lord_walks and _holds_torch(best) else Kind.STRIKE
	at = victim if kind == Kind.STRIKE else null
	total = lerpf(logic.dark.menace_seconds, logic.dark.menace_seconds_late, clampf((logic.enemy_level - 1) / 7.0, 0.0, 1.0))
	if at != null and at.data.gear_options.has("h_calm"):  # 특성 「침착함」
		total += logic.dark.calm_seconds
	left = total
	begun += 1
	_last = by
	logic.message.emit("%s %s" % [BattleTypes.josa(by.get_display_name(), "이", "가"), deed()])
	started.emit(by, at)
	return true


## 무엇을 하려는가 (안내 줄 · 기록)
func deed() -> String:
	match kind:
		Kind.KINDLE:
			return "횃불을 치켜든다"
		Kind.HYMN:
			return "찬송을 높인다 — 적이 모두 낫는다"
		Kind.DRAIN:
			return "지닌 피를 노린다 (−%d)" % logic.dark.drain_blood
	return "%s 노린다 (HP −%d)" % [BattleTypes.josa(at.get_display_name(), "을", "를"), hurt()]


func _free(unit: DarkUnit) -> bool:
	return unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.wind_left <= 0.0 and not unit.is_held() and not unit.fleeing and unit.lured <= 0.0 and unit.puppet <= 0.0 and unit.taunt_left <= 0.0


## 사제: 기도하는 중이고, 낫게 할 다친 적이 있을 때
func _can_pray(unit: DarkUnit) -> bool:
	return unit.tag == "priest" and _free(unit) and logic.praying(unit) \
			and logic.stage_units.any(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and u.hp < u.data.max_hp)


## 망령: 빼앗을 만큼 피를 지녔을 때. 어둠 속에서도 나섬 (손이 안 닿는 곳에서)
func _can_drain(unit: DarkUnit) -> bool:
	return unit.tag == "wraith" and _free(unit) and unit.noticed and logic.carried_blood >= logic.dark.drain_blood


func _can_aim(unit: DarkUnit) -> bool:
	return unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.wind_left <= 0.0 and not unit.data.is_boss and not unit.tag in ["wraith", "priest"] \
			and unit.role in [DarkTypes.Role.FIGHTER, DarkTypes.Role.TORCH, DarkTypes.Role.KEEPER] and unit.data.basic_attack != null \
			and not unit.is_held() and not unit.fleeing and not unit.hunting and unit.rooted <= 0.0 \
			and unit.lured <= 0.0 and unit.puppet <= 0.0 and unit.taunt_left <= 0.0


## 누가 나서나: 횃불 차례면 횃불, 아니면 공격이 센 쪽. 방금 나선 적은 뒤로
func _worth(unit: DarkUnit, torch_turn: bool) -> float:
	return unit.data.attack + (300.0 if logic.unit_lit(unit) else 0.0) + (1000.0 if torch_turn and _holds_torch(unit) else 0.0) - (500.0 if unit == _last else 0.0) + (100.0 if unit.tag in ["priest", "wraith"] else 0.0)


func _holds_torch(unit: DarkUnit) -> bool:
	return unit.torch_radius > 0.0 and unit.torch_off <= 0.0


func _why_broken() -> String:
	if not by.on_stage():
		return "쓰러졌다"
	if by.fleeing:
		return "달아난다"
	if by.lured > 0.0 or by.puppet > 0.0:
		return "홀렸다"
	if by.taunt_left > 0.0:
		return "끌려 나왔다"
	if by.is_held():
		return "굳었다"
	if kind == Kind.HYMN and by.pray_break > 0.0:
		return "기도가 끊겼다"
	if kind == Kind.DRAIN:
		return "빼앗을 피가 없다" if logic.carried_blood < 1 else ""
	if _lit_start and not logic.unit_lit(by):
		return "빛을 잃었다"
	if kind == Kind.STRIKE and not at.on_stage():
		return "노릴 이가 없다"
	if kind == Kind.STRIKE and logic.in_dark_zone(at.pos):
		return "어둠에 가렸다"
	return ""


func _stop(why: String) -> void:
	var who: DarkUnit = by
	by = null
	at = null
	_wait = _rest()
	stopped += 1
	broken.emit(who, why)


func _land() -> void:
	var who: DarkUnit = by
	var victim: DarkUnit = at
	var amount: int = hurt()
	var done: Kind = kind
	var braced: bool = victim != null and victim.haste > 0.0
	by = null
	at = null
	_wait = _rest()
	landed_count += 1
	if done == Kind.DRAIN:
		logic.carried_blood = maxi(logic.carried_blood - logic.dark.drain_blood, 0)
		who.heal(roundi(who.data.max_hp * logic.dark.hymn_heal))
	elif done == Kind.HYMN:
		for unit in logic.stage_units:
			if not unit.is_ally() and unit.on_stage():
				unit.heal(roundi(unit.data.max_hp * logic.dark.hymn_heal))
	elif done == Kind.KINDLE:
		_kindle(who)
	else:
		if not who.ranged and who.data.speed > 0.0:  # 근접은 덮쳐 옴 → 불 밖으로 나온 셈이라 되갚을 틈이 생김
			var way: Vector2 = (who.pos - victim.pos).normalized() if who.pos.distance_to(victim.pos) > 1.0 else Vector2.RIGHT
			who.pos = logic.clamp_stage(victim.pos + way * who.attack_range)
		who.acted_at = logic.time
		who.attack_cd = maxf(who.data.beat, 0.2)
		logic.damage(victim, amount, who, {"cast": true, "menace": true})
		if braced and victim.is_active() and who.on_stage():  # 가호를 받은 채 버팀: 되받아쳐 넘어뜨림
			logic.add_status(who, BattleTypes.Status.STUN, logic.dark.parry_stun)
			logic.skill_felt.emit(who, "parry", "되받아쳤다! %s초" % String.num(logic.dark.parry_stun, 0))
	landed.emit(who, victim)


## 횃불을 치켜듦: 빛이 커지고, 그 빛이 영주에게 닿으면 드러남
func _kindle(who: DarkUnit) -> void:
	if not _bright.has(who):
		_bright[who] = {"radius": who.torch_radius}
		who.torch_radius *= logic.dark.kindle_mult
	_bright[who]["left"] = logic.dark.kindle_seconds
	if who.pos.distance_to(logic.lord_place()) < who.torch_radius and logic.is_lit(logic.lord_place()):
		logic.reveal_lord(who)


func _tick_bright(dt: float) -> void:
	for unit: DarkUnit in _bright.keys():
		_bright[unit].left = float(_bright[unit].left) - dt
		if float(_bright[unit].left) <= 0.0 or not unit.on_stage():
			unit.torch_radius = float(_bright[unit].radius)
			_bright.erase(unit)
