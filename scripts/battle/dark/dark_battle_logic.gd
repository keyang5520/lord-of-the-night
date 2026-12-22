class_name DarkBattleLogic
extends BattleOutcome
## 새 전투 「어둠 속의 손」 규칙 (C-186 2장). 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 출발점은 시안 docs/archive/dark-hand-proto/logic.js. 값은 DarkRules (data/battle/dark_rules.tres).
##
## 동료와 적은 넓은 무대 (900 × 500)를 걸어 다니며 알아서 싸우고, 영주는 무대에 없이 어둠 속에서만 손을 쓴다.
## 시간은 0.1초 고정 간격 (dark.tick)으로만 흐른다 → 같은 씨앗이면 같은 결과.
## 사용 흐름 (화면 쪽, 웹의 requestAnimationFrame 루프와 비슷):
##   logic.rng.seed = … → logic.start() (자리 잡기) → 매 프레임 delta를 모아 dark.tick마다 logic.step() 한 번. 일시정지 = step()을 안 부름
##   영주: snatch(적) 낚아채기 · use_skill(스킬, 대상) · set_eye(커서 자리)
##   미리보기: is_lit(자리) · witnesses_for(적) · snatch_block_reason(적) · skill_block_reason(스킬, 대상)
## 화면 없이 끝까지: ai_policy를 정하고 run_to_end() (즉결 · 리포트 · 테스트)
## 단계 1 범위: 모닥불 · 든 횃불 · 꽂힌 횃불 · 어둠 구역 · 새벽빛, 적 역할 넷 + 추적자, 영주 스킬 3. 나머지는 C-186 단계 2 ~ 5.

signal message(text: String)
## 영주가 손을 쓴 뒤 화면을 바로 다시 그리라는 신호. 시간 흐름은 화면이 매 프레임 그린다
signal changed
## 연출용 사건 신호. 로직 값 · 순서는 이 신호와 상관없음
## attacker가 null이면 영주의 낚아채기. info = {crit, weak, snatch, lit}
signal hit(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary)
signal snatched(target: DarkUnit, lit: bool, killed: bool)
## 짐승의 울음 (목격 대신): 운 짐승들
signal howled(beasts: Array)
## 불빛 안에서 낚아채는 것을 본 적들 (굳었다가 달아남) · 빠져나간 적
signal witnessed(witnesses: Array)
signal escaped(unit: DarkUnit)
signal knocked_out(unit: BattleUnit, last_enemy: bool)
signal skill_used(skill_id: String)
## 추적자가 횃불을 던짐 (from → to)
signal flare_thrown(from: Vector2, to: Vector2)
signal status_added(unit: BattleUnit, id: int)
signal tracker_arrived(unit: DarkUnit)

const RULES_PATH: String = "res://data/battle/dark_rules.tres"

## 맞힌 적에게 거는 상태 효과 (스킬의 효과 부품 → 상태)
const HIT_STATUSES: Dictionary = {
	BattleTypes.Effect.BLEED: BattleTypes.Status.BLEED,
	BattleTypes.Effect.STUN: BattleTypes.Status.STUN,
	BattleTypes.Effect.WEAKEN: BattleTypes.Status.WEAKEN,
}
## 상태별 기본 지속 초 (효과에 초가 비었을 때)
const DEFAULT_SECONDS: Dictionary = {
	BattleTypes.Status.BLEED: 15.0, BattleTypes.Status.STUN: 2.5, BattleTypes.Status.WEAKEN: 5.0,
}

var dark: DarkRules
var stage: DarkStageData
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 무대 위 사람들 (동료 → 적 순서. 영주는 무대에 없어 units에만 있음)
var stage_units: Array[DarkUnit] = []

## 고정 빛 (모닥불): {kind: DarkTypes.Light, pos: Vector2, radius: float, off: bool, off_for: float}
var fires: Array[Dictionary] = []
## 꽂힌 횃불: {pos, radius, delay (떨어지는 중 남은 초), life (남은 초), from (던진 자리)}
var flares: Array[Dictionary] = []
## 어둠 구역 (연기 · 밤안개): {pos, radius, life}. 빛을 이김 (새벽빛은 못 이김)
var dark_zones: Array[Dictionary] = []

## 지닌 피 (2-3): 전투 데이터 (EncounterData.carried_blood)에서 받고, 끝나면 남은 값을 밖이 받아 감
var carried_blood: int = 0
## 낚아채기 재사용 남은 초 · 스킬 칸 (최대 4) · 스킬 id → 재사용 남은 초
var snatch_cd: float = 0.0
var lord_skills: Array[SkillData] = []
var skill_cd: Dictionary = {}
## 붉은 눈 (커서 자리). 화면이 넣음
var eye: Vector2 = Vector2(200, 120)

## 새벽빛 없음 (강한 몹 · 결전 · 성 앞 방어전 · 서장: EncounterData.no_enrage) · 번지기 시작하는 시각
var no_dawn: bool = false
var dawn_from: float = 45.0
## 추적자 횃불 던지기 재사용 남은 초
var flare_cd: float = 0.0
## 이 전투의 적 레벨
var enemy_level: int = 1
## 통계: 낚아챈 횟수 · 그중 불빛 안
var snatches: int = 0
var lit_snatches: int = 0

## 화면 없이 돌릴 때의 영주 AI (DarkLordAi). NONE = 손 안 씀
var ai_policy: DarkTypes.Policy = DarkTypes.Policy.NONE
var _ai_wait: float = 0.0

var _started: bool = false
## 처음에 동료가 있었나 (동료 없는 전투는 패배 없음, 6-2)
var _had_companions: bool = false
var _result: Result = Result.ONGOING
## 시작 자리 번호 (stage_units와 같은 순서) · 무대가 덮어쓴 역할
var _spawn_index: Dictionary = {}


# ── 만들기 ────────────────────────────────────────────

## run이 있으면 그 런의 레벨 · 이어지는 HP를 쓴다 (없으면 테스트 전투: party_levels · party_cards 고정).
## p_dark: 규칙 값을 바꿔 끼울 때 (테스트). 비면 data/battle/dark_rules.tres
static func from_encounter(encounter: EncounterData, run: RunState = null, p_dark: DarkRules = null) -> DarkBattleLogic:
	var logic := DarkBattleLogic.new()
	logic.dark = p_dark if p_dark != null else load_rules()
	logic.rules = encounter.rules if encounter.rules != null else BattleRules.new()
	var found: DarkStageData = DarkStageData.find(encounter.stage)
	logic.stage = found if found != null else DarkStageData.fallback()
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		var data: UnitData = run.party_member(encounter, i) if run != null else party_member(encounter, i)
		if data == null:
			continue  # 부상으로 이번 밤엔 못 나감
		var unit: BattleUnit = BattleUnit.new(data, BattleUnit.Team.PLAYER, 0) if data.is_lord else DarkUnit.new(data, BattleUnit.Team.PLAYER)
		if run != null:
			unit.hp = run.carried_hp(data)
		list.append(unit)
		if unit is DarkUnit:
			logic.stage_units.append(unit)
	var scaled: Dictionary = {}
	var spot: int = 0
	for base in encounter.enemies:
		if not scaled.has(base):
			scaled[base] = prologue_scale(scale_enemy_dark(base, encounter.enemy_level, logic.dark), encounter.enemy_hp_mult, encounter.enemy_atk_mult)
		var enemy := DarkUnit.new(scaled[base], BattleUnit.Team.ENEMY)
		enemy.role = DarkTypes.ROLE_IDS.get(base.light_role, DarkTypes.Role.FIGHTER)
		if enemy.role != DarkTypes.Role.TRACKER:  # 추적자는 늦게 들어와서 시작 자리를 안 씀
			if spot < logic.stage.enemy_roles.size() and logic.stage.enemy_roles[spot] != "":
				enemy.role = DarkTypes.ROLE_IDS.get(logic.stage.enemy_roles[spot], enemy.role)
			logic._spawn_index[enemy] = spot
			spot += 1
		list.append(enemy)
		logic.stage_units.append(enemy)
	_name_duplicates(list)
	logic.units = list
	logic.enemy_level = encounter.enemy_level
	logic.gold_mult = encounter.gold_mult
	logic.blood_mult = encounter.blood_mult
	logic.no_dawn = encounter.no_enrage
	logic.dawn_from = logic.dark.dawn_from_at(encounter.night_hour)
	logic.thirst_gauge = encounter.thirst
	logic.carried_blood = clampi(encounter.carried_blood, 0, logic.dark.blood_max)
	if run != null and run.territory != null:  # 피 보상은 영지 단계 표로 (C-050)
		logic.blood_stage = run.territory.stage
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	logic._pick_lord_skills()
	return logic


## 넘기는 스위치 (10-3): 이 전투 종류 (test · night · prologue · strong · finale · crusade · counter · day_event)를 새 전투로 돌리나.
## data/battle/rules.tres의 dark_kinds에 들어 있으면 true. 단계 6에서 스위치째 지움
static func switched(kind: String, p_rules: BattleRules = null) -> bool:
	var r: BattleRules = p_rules if p_rules != null else load("res://data/battle/rules.tres") as BattleRules
	return r != null and r.dark_kinds.has(kind)


static func load_rules() -> DarkRules:
	if ResourceLoader.exists(RULES_PATH):
		return load(RULES_PATH) as DarkRules
	return DarkRules.new()


## 적 사본: 새 전투의 적 HP 배율 + 적 레벨 (HP · 공격 · 경험치). 같은 적은 같은 사본을 써야 이름이 A, B로 나뉜다
static func scale_enemy_dark(base: UnitData, level: int, p_dark: DarkRules) -> UnitData:
	var lv: int = maxi(level, 1)
	if lv <= 1 and is_equal_approx(p_dark.enemy_hp_mult, 1.0):
		return base
	var copy: UnitData = base.duplicate()
	copy.level = lv
	copy.max_hp = roundi(base.max_hp * p_dark.enemy_hp_mult * (1.0 + p_dark.enemy_hp_per_level * (lv - 1)))
	copy.attack = roundi(base.attack * (1.0 + p_dark.enemy_atk_per_level * (lv - 1)))
	copy.reward_exp = roundi(base.reward_exp * (1.0 + p_dark.enemy_exp_per_level * (lv - 1)))
	return copy


func add_item(item: ItemData, count: int) -> void:
	if not items.has(item):
		items.append(item)
		item_counts[item] = 0
	item_counts[item] += count


## 영주 스킬 칸: 영주 데이터에 낀 것 가운데 지닌 피를 쓰는 스킬 (최대 4). 없으면 시작 스킬
func _pick_lord_skills() -> void:
	lord_skills.clear()
	var lord: BattleUnit = get_lord()
	if lord != null:
		for skill in lord.data.skills:
			if skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD and lord_skills.size() < 4:
				lord_skills.append(skill)
	if lord_skills.is_empty():
		for id in dark.start_skills:
			var path: String = "res://data/skills/%s.tres" % id
			if ResourceLoader.exists(path):
				lord_skills.append(load(path))
	for skill in lord_skills:
		skill_cd[skill.id] = 0.0


# ── 시작 ──────────────────────────────────────────────

## 전투 시작 (처음 step() 때 저절로): 빛을 놓고 모두 제자리에. 씨앗을 넣은 뒤에 불러야 자리가 같다
func start() -> void:
	if _started:
		return
	_started = true
	for i in stage.light_spots.size():
		var kind: int = DarkTypes.LIGHT_IDS.get(stage.light_kinds[i], DarkTypes.Light.CAMPFIRE)
		var radius: float = stage.light_radii[i] if i < stage.light_radii.size() and stage.light_radii[i] > 0.0 else dark.campfire_radius
		fires.append({"kind": kind, "pos": stage.light_spots[i], "radius": radius, "off": false, "off_for": 0.0})
	var ally_i: int = 0
	for unit in stage_units:
		unit.ranged = unit.data.basic_attack != null and unit.data.basic_attack.reach == BattleTypes.Reach.RANGED
		unit.attack_range = unit.data.attack_range if unit.data.attack_range > 0.0 else (dark.range_ranged if unit.ranged else dark.range_melee)
		if unit.is_ally():
			unit.speed = unit.data.speed if unit.data.speed > 0.0 else (dark.ally_speed_ranged if unit.ranged else dark.ally_speed_melee)
			unit.pos = _jitter(_spot(stage.ally_spots, ally_i, Vector2(280, 250)))
			unit.noticed = true
			ally_i += 1
			if unit.hp > 0:
				_had_companions = true
			continue
		unit.speed = unit.data.speed if unit.data.speed > 0.0 else (dark.enemy_speed_ranged if unit.ranged else dark.enemy_speed_melee)
		if unit.role == DarkTypes.Role.TRACKER:
			unit.entered = false
			unit.speed = dark.tracker_speed
			unit.pos = stage.tracker_entry if stage.tracker_entry.x >= 0.0 else Vector2(dark.stage_width - 20.0, 120.0)
			unit.post = stage.tracker_spot if stage.tracker_spot.x >= 0.0 else Vector2(dark.stage_width - 165.0, 170.0)
			continue
		unit.pos = _jitter(_spot(stage.enemy_spots, int(_spawn_index.get(unit, 0)), Vector2(640, 250)))
		unit.home_fire = _nearest_fire(unit.pos)
		if unit.role == DarkTypes.Role.TORCH:
			unit.torch_radius = unit.data.light_radius if unit.data.light_radius > 0.0 else dark.torch_radius


## i번째 시작 자리. 자리가 모자라면 첫 자리 (없으면 기본 자리) 둘레에 고르게
func _spot(spots: PackedVector2Array, i: int, default_spot: Vector2) -> Vector2:
	if i < spots.size():
		return spots[i]
	var center: Vector2 = spots[0] if not spots.is_empty() else default_spot
	return center + Vector2.from_angle(i * 2.4) * 50.0


func _jitter(p: Vector2) -> Vector2:
	var x: float = (rng.randf() - 0.5) * dark.spawn_jitter
	var y: float = (rng.randf() - 0.5) * dark.spawn_jitter
	return _clamp_stage(p + Vector2(x, y))


func _clamp_stage(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, dark.margin_side, dark.stage_width - dark.margin_side),
			clampf(p.y, dark.margin_top, dark.stage_height - dark.margin_bottom))


func _nearest_fire(p: Vector2) -> int:
	var best: int = -1
	var best_d: float = INF
	for i in fires.size():
		var d: float = p.distance_to(fires[i].pos)
		if d < best_d:
			best_d = d
			best = i
	return best


# ── 시간 진행 ─────────────────────────────────────────

## 0.1초 진행. 전투가 끝났으면 아무것도 안 함
func step() -> void:
	start()
	if is_over():
		return
	var dt: float = dark.tick
	time += dt
	snatch_cd = maxf(snatch_cd - dt, 0.0)
	flare_cd = maxf(flare_cd - dt, 0.0)
	for id: String in skill_cd:
		skill_cd[id] = maxf(float(skill_cd[id]) - dt, 0.0)
	_tick_lights(dt)
	for unit in stage_units:
		if unit.role == DarkTypes.Role.TRACKER and not unit.entered and unit.is_active() and time + 0.0001 >= dark.tracker_enter_time:
			unit.entered = true
			message.emit("%s 횃불을 들고 나타났다 — 낚아챈 자리에 횃불을 던진다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			tracker_arrived.emit(unit)
	for unit in stage_units:
		_tick_unit(unit, dt)
		if _check_over():
			return
	_push_apart()
	if _check_over():
		return
	if ai_policy != DarkTypes.Policy.NONE:
		_ai_wait -= dt
		if _ai_wait <= 0.0001:
			_ai_wait = dark.ai_interval
			DarkLordAi.act(self, ai_policy)
			_check_over()


func _tick_lights(dt: float) -> void:
	for i in fires.size():
		var fire: Dictionary = fires[i]
		if not fire.off:
			continue
		fire.off_for = float(fire.off_for) + dt
		if float(fire.off_for) + 0.0001 >= dark.keeper_relight_seconds and _keeper_of(i) != null:
			fire.off = false
			fire.off_for = 0.0
			message.emit("%s 불을 다시 지폈다" % BattleTypes.josa(_keeper_of(i).get_display_name(), "이", "가"))
	for flare in flares:
		if float(flare.delay) > 0.0:
			flare.delay = float(flare.delay) - dt
		else:
			flare.life = float(flare.life) - dt
	flares = _keep(flares, func(f: Dictionary) -> bool: return float(f.life) > 0.0001)
	for zone in dark_zones:
		zone.life = float(zone.life) - dt
	dark_zones = _keep(dark_zones, func(z: Dictionary) -> bool: return float(z.life) > 0.0001)


## Array.filter()는 타입 없는 배열을 돌려줘서, typed 배열로 받으려면 이걸 쓴다
static func _keep(list: Array[Dictionary], condition: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in list:
		if condition.call(entry):
			out.append(entry)
	return out


## 이 고정 빛을 지킬 불지기 (서 있고, 달아나지 않는). 없으면 null
func _keeper_of(fire_index: int) -> DarkUnit:
	for unit in stage_units:
		if unit.role == DarkTypes.Role.KEEPER and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() \
				and not unit.fleeing and unit.home_fire == fire_index:
			return unit
	return null


func _tick_unit(unit: DarkUnit, dt: float) -> void:
	unit.flash = maxf(unit.flash - dt, 0.0)
	if not unit.on_stage():
		return
	unit.torch_off = maxf(unit.torch_off - dt, 0.0)
	var rate: float = 1.0 / maxf(1.0 - dark.bless_interval_cut, 0.1) if unit.haste > 0.0 else 1.0
	unit.attack_cd = maxf(unit.attack_cd - dt * rate, 0.0)
	unit.haste = maxf(unit.haste - dt, 0.0)
	if unit.has_status(BattleTypes.Status.BLEED):  # 출혈: N초마다 최대 HP의 비율 (방어력 무시)
		unit.bleed_tick -= dt
		if unit.bleed_tick <= 0.0001:
			unit.bleed_tick += dark.bleed_interval
			_damage(unit, maxi(roundi(unit.data.max_hp * dark.bleed_hp_ratio), 1), null, {"dot": true})
			if not unit.on_stage():
				return
	unit.tick_statuses(dt)
	if unit.frozen > 0.0:  # 굳음: 움직이지도 때리지도 못함
		unit.frozen = maxf(unit.frozen - dt, 0.0)
		return
	if unit.has_status(BattleTypes.Status.STUN):
		return
	if unit.is_ally():
		_act_fighter(unit, _nearest_foe(unit), dt)
		return
	if unit.role == DarkTypes.Role.TRACKER:  # 추적자: 제자리로 가서 섬. 싸우지 않고 달아나지 않음
		if unit.pos.distance_to(unit.post) > 6.0:
			_move_to(unit, unit.post, dt)
		return
	if unit.fleeing:
		_flee(unit, dt)
		return
	if unit.lured > 0.0:  # 속삭임: 불에서 멀어지는 쪽 (왼쪽 어둠)으로
		unit.lured = maxf(unit.lured - dt, 0.0)
		var center: Vector2 = fires[_nearest_fire(unit.pos)].pos if not fires.is_empty() else Vector2(dark.stage_width, unit.pos.y)
		var away: Vector2 = (unit.pos - center).normalized() if unit.pos.distance_to(center) > 0.01 else Vector2.LEFT
		_move_to(unit, unit.pos + Vector2((away.x - 0.8) * 100.0, away.y * 60.0), dt, dark.whisper_speed_mult)
		return
	if not unit.noticed:  # 먼저 공격 (2-8): 처음 N초는 동료를 못 알아챔
		if time + 0.0001 < dark.unnoticed_seconds:
			return
		unit.noticed = true
	var target: DarkUnit = _nearest_foe(unit)
	if target == null:
		return
	match unit.role:
		DarkTypes.Role.BOSS:
			if _boss_holds(unit, target):
				return
			_act_fighter(unit, target, dt)
		DarkTypes.Role.TORCH:
			_act_torch(unit, target, dt)
		DarkTypes.Role.KEEPER:
			_act_keeper(unit, target, dt)
		_:
			_act_fighter(unit, target, dt)


## 기본 행동 (동료 · 싸움꾼): 가장 가까운 상대에게 다가가 공격. 원거리는 사거리 끝에서 쏨
func _act_fighter(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	if target == null:
		return
	if unit.pos.distance_to(target.pos) > unit.attack_range:
		_move_to(unit, target.pos, dt)
	else:
		_try_attack(unit, target)


## 빛잡이: 가장 가까운 싸움꾼 뒤를 따라다니며 비춤. 싸움꾼이 없으면 불 곁. 붙은 동료는 때림
func _act_torch(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	var leader: DarkUnit = null
	var best: float = INF
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.role == DarkTypes.Role.FIGHTER and other.on_stage() and not other.fleeing:
			var d: float = unit.pos.distance_to(other.pos)
			if d < best:
				best = d
				leader = other
	if leader != null:
		var back: Vector2 = (leader.pos - target.pos).normalized() if leader.pos.distance_to(target.pos) > 0.01 else Vector2.RIGHT
		var behind: Vector2 = leader.pos + back * dark.torch_follow_distance
		if unit.pos.distance_to(behind) > 5.0:
			_move_to(unit, behind, dt)
	elif unit.home_fire >= 0:
		var fire_pos: Vector2 = fires[unit.home_fire].pos
		if unit.pos.distance_to(fire_pos) > dark.torch_follow_distance:
			_move_to(unit, fire_pos, dt)
	else:
		_act_fighter(unit, target, dt)
		return
	if unit.pos.distance_to(target.pos) <= unit.attack_range:
		_try_attack(unit, target)


## 불지기: 제 고정 빛 안에서만 움직이며 원거리 공격
func _act_keeper(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	if unit.home_fire < 0:
		_act_fighter(unit, target, dt)
		return
	var d: float = unit.pos.distance_to(target.pos)
	if d <= unit.attack_range:
		_try_attack(unit, target)
		return
	var fire: Dictionary = fires[unit.home_fire]
	var next: Vector2 = unit.pos + (target.pos - unit.pos) / d * minf(unit.speed * dt, d)
	if next.distance_to(fire.pos) < float(fire.radius) - dark.keeper_margin:
		_move_to(unit, next, dt)


## 대장: 싸울 부하가 남아 있으면 불 곁. 맞았거나 · 동료가 가까이 오면 나옴
func _boss_holds(unit: DarkUnit, target: DarkUnit) -> bool:
	if unit.hp < unit.data.max_hp or unit.pos.distance_to(target.pos) <= dark.boss_engage_distance:
		return false
	var minions: int = 0
	for other in stage_units:
		if other != unit and other.team == BattleUnit.Team.ENEMY and other.on_stage() and not other.fleeing \
				and other.role != DarkTypes.Role.BOSS and other.role != DarkTypes.Role.TRACKER:
			minions += 1
	return minions > dark.boss_minions_left


## 목격자: 굳었다가 가장 가까운 무대 끝으로 달아남 → 끝에 닿으면 빠져나감 (처치 아님 · 전리품 없음)
func _flee(unit: DarkUnit, dt: float) -> void:
	var exit_x: float = dark.stage_width + 30.0 if unit.pos.x > dark.stage_width / 2.0 else -30.0
	var to_side: float = absf(exit_x - unit.pos.x)
	var to_top: float = unit.pos.y
	var to_bottom: float = dark.stage_height - unit.pos.y
	var walk: float = unit.speed * dark.flee_speed_mult * dt
	if to_side <= to_top and to_side <= to_bottom:
		unit.pos.x += signf(exit_x - unit.pos.x) * walk
	else:
		unit.pos.y += (-1.0 if to_top < to_bottom else 1.0) * walk
	if unit.pos.x < 0.0 or unit.pos.x > dark.stage_width or unit.pos.y < dark.margin_top / 2.0 or unit.pos.y > dark.stage_height:
		unit.escaped = true
		unit.fleeing = false
		witness_escaped += 1
		message.emit("%s 달아났다 — 의심 +%d" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), dark.witness_suspicion])
		escaped.emit(unit)


func _move_to(unit: DarkUnit, target: Vector2, dt: float, mult: float = 1.0) -> void:
	var d: float = unit.pos.distance_to(target)
	if d < 1.0:
		return
	var walk: float = minf(d, unit.speed * mult * dt)
	unit.pos = _clamp_stage(unit.pos + (target - unit.pos) / d * walk)


## 서로 밀어내기 (겹침 풀기). 달아나는 적은 밀리지 않음
func _push_apart() -> void:
	var list: Array[DarkUnit] = []
	for unit in stage_units:
		if unit.on_stage() and not unit.fleeing:
			list.append(unit)
	for i in list.size():
		for k in range(i + 1, list.size()):
			var a: DarkUnit = list[i]
			var b: DarkUnit = list[k]
			var d: float = a.pos.distance_to(b.pos)
			if d < dark.body_gap and d > 0.01:
				var push: Vector2 = (a.pos - b.pos) / d * (dark.body_gap - d) / 2.0
				a.pos += push
				b.pos -= push


## 가장 가까운 상대 (서 있고 무대에 들어온). 같은 거리면 앞 순서
func _nearest_foe(unit: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	var best_d: float = INF
	for other in stage_units:
		if other.team != unit.team and other.on_stage():
			var d: float = unit.pos.distance_to(other.pos)
			if d < best_d:
				best_d = d
				best = other
	return best


# ── 피해와 상태 (2-7) ─────────────────────────────────

func _try_attack(unit: DarkUnit, target: DarkUnit) -> void:
	if unit.attack_cd > 0.0001 or unit.data.basic_attack == null:
		return
	unit.attack_cd = maxf(unit.data.beat, 0.2)
	unit.acted_at = time
	unit.last_target = target
	attack_with(unit, unit.data.basic_attack, target)


## 한 대: 옛 전투와 같은 식 (BattleOutcome.hit_damage: 뺄셈 · 최소 20% · 약점 · 치명타 1.5)
func attack_with(attacker: DarkUnit, skill: SkillData, victim: DarkUnit) -> void:
	var attack: float = attacker.data.attack
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= dark.weaken_attack_multiplier
	if attacker.has_status(BattleTypes.Status.ATK_UP):
		attack *= 1.0 + attacker.status_value(BattleTypes.Status.ATK_UP) / 100.0
	var raw: float = attack * skill.power
	var roll: float = rng.randf_range(1.0 - dark.damage_variance, 1.0 + dark.damage_variance)
	var weak: bool = skill.element != BattleTypes.Element.NONE and victim.data.weaknesses.has(skill.element)
	var crit: bool = rng.randf() < dark.crit_chance
	raw = hit_damage(raw, roll, dark.weakness_multiplier if weak else 1.0, dark.crit_multiplier if crit else 1.0,
			float(defense_of(victim)), dark.min_damage_ratio)
	if attacker.team == BattleUnit.Team.ENEMY:
		raw *= dark.enemy_damage_mult
	if victim.fleeing:  # 달아나는 등: 받는 피해 +50%
		raw *= dark.flee_damage_mult
	if victim.has_status(BattleTypes.Status.VULNERABLE):
		raw *= 1.0 + victim.status_value(BattleTypes.Status.VULNERABLE) / 100.0
	_damage(victim, maxi(roundi(raw), 1), attacker, {"crit": crit, "weak": weak})
	if not victim.is_active():
		return
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and rng.randf() < e.chance:
			add_status(victim, HIT_STATUSES[e.effect], e.seconds, e.value)


## 방어력 = 기본 + 방어↑ − 방어 깨기 (0 아래로는 안 내려감)
func defense_of(unit: BattleUnit) -> int:
	return maxi(unit.data.defense + unit.status_value(BattleTypes.Status.DEF_UP) - unit.status_value(BattleTypes.Status.ARMOR_BREAK), 0)


## 상태를 건다 (출혈 · 기절 · 약화 …). seconds 0이면 기본 초. 굳음은 freeze()
func add_status(unit: BattleUnit, status: BattleTypes.Status, seconds: float = 0.0, value: int = 0) -> void:
	if not unit.is_active():
		return
	var sec: float = seconds if seconds > 0.0 else float(DEFAULT_SECONDS.get(status, 5.0))
	if status == BattleTypes.Status.BLEED and not unit.has_status(status):
		unit.bleed_tick = dark.bleed_interval
	unit.add_status(status, sec, value)
	status_added.emit(unit, status)


## 굳음: N초 동안 못 움직이고 못 때림
func freeze(unit: DarkUnit, seconds: float) -> void:
	unit.frozen = maxf(unit.frozen, seconds)


func _damage(victim: DarkUnit, amount: int, attacker: BattleUnit, info: Dictionary) -> void:
	victim.take_damage(amount)
	victim.hit_at = time
	victim.flash = 0.15
	victim.noticed = true
	hit.emit(attacker, victim, amount, info)
	if victim.hp <= 0:
		_knock_out(victim)


func _knock_out(unit: DarkUnit) -> void:
	unit.lured = 0.0
	unit.fleeing = false
	unit.frozen = 0.0
	unit.statuses.clear()
	unit.status_values.clear()
	var last: bool = unit.team == BattleUnit.Team.ENEMY and _foes_left() == 0
	message.emit("%s 쓰러졌다" % BattleTypes.josa(unit.get_display_name(), "이", "가") if unit.team == BattleUnit.Team.ENEMY
			else "%s 쓰러졌다 (부상)" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	knocked_out.emit(unit, last)


func _foes_left() -> int:
	var count: int = 0
	for unit in stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			count += 1
	return count


func _allies_left() -> int:
	var count: int = 0
	for unit in stage_units:
		if unit.is_ally() and unit.on_stage():
			count += 1
	return count


# ── 빛과 어둠 (2-2) ───────────────────────────────────

## 지금 켜져 있는 빛 (새벽빛 빼고): {kind, pos, radius, owner (든 횃불이면 든 사람), index (모닥불 번호 · 꽂힌 횃불 번호)}
func lights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in fires.size():
		if not fires[i].off:
			out.append({"kind": fires[i].kind, "pos": fires[i].pos, "radius": fires[i].radius, "owner": null, "index": i})
	for unit in stage_units:
		if unit.on_stage() and unit.torch_radius > 0.0 and unit.torch_off <= 0.0:
			out.append({"kind": DarkTypes.Light.TORCH, "pos": unit.pos, "radius": unit.torch_radius, "owner": unit, "index": -1})
	for i in flares.size():
		if float(flares[i].delay) <= 0.0:
			out.append({"kind": DarkTypes.Light.FLARE, "pos": flares[i].pos, "radius": flares[i].radius, "owner": null, "index": i})
	return out


## 이 자리를 비추는 빛들 (새벽빛 · 어둠 구역은 안 봄)
func lights_at(p: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for light in lights():
		if p.distance_to(light.pos) < float(light.radius):
			out.append(light)
	return out


## 새벽빛이 무대 끝에서 번져 온 거리 (0 = 아직)
func dawn_cover() -> float:
	if no_dawn or time < dawn_from:
		return 0.0
	return minf((time - dawn_from) * dark.dawn_speed, dark.stage_width)


## 새벽빛이 무대를 다 덮을 때까지 남은 초 (새벽빛 없는 전투는 -1)
func dawn_seconds_left() -> float:
	if no_dawn:
		return -1.0
	return maxf(dawn_from + dark.stage_width / dark.dawn_speed - time, 0.0)


func in_dawn(p: Vector2) -> bool:
	var cover: float = dawn_cover()
	if cover <= 0.0:
		return false
	return p.x < cover if stage.dawn_side == "left" else p.x > dark.stage_width - cover


func in_dark_zone(p: Vector2) -> bool:
	for zone in dark_zones:
		if p.distance_to(zone.pos) < float(zone.radius):
			return true
	return false


## 불빛인가. 겹치면 새벽빛 > 연기 · 밤안개 > 빛 > 어둠
func is_lit(p: Vector2) -> bool:
	if in_dawn(p):
		return true
	if in_dark_zone(p):
		return false
	return not lights_at(p).is_empty()


## 어둠 구역을 만든다 (연막탄 · 밤안개: 단계 2 · 3에서 씀). radius · seconds 0이면 규칙 기본값
func add_dark_zone(p: Vector2, radius: float = 0.0, seconds: float = 0.0) -> void:
	dark_zones.append({"pos": p, "radius": radius if radius > 0.0 else dark.smoke_radius, "life": seconds if seconds > 0.0 else dark.smoke_seconds})


## 꽂힌 횃불을 놓는다 (추적자가 던짐). delay = 떨어지는 데 걸리는 초
func add_flare(p: Vector2, from: Vector2, delay: float = -1.0) -> void:
	flares.append({"pos": p, "radius": dark.flare_radius, "delay": delay if delay >= 0.0 else dark.flare_delay, "life": dark.flare_seconds, "from": from})


## 이 적을 지금 낚아채면 볼 사람들 (2-6): 대상과 같은 빛 안에 있는 사람 적 (대상 · 대장 · 추적자 · 이미 달아나는 적 빼고).
## 어둠 속이거나 새벽빛만 있는 곳이면 빈 목록
func witnesses_for(target: DarkUnit) -> Array[DarkUnit]:
	var seen: Array[DarkUnit] = []
	if target == null or in_dark_zone(target.pos):
		return seen
	var around: Array[Dictionary] = lights_at(target.pos)
	if around.is_empty():
		return seen
	for unit in stage_units:
		if unit == target or not unit.on_stage() or unit.fleeing or not unit.can_witness():
			continue
		for light in around:
			if unit.pos.distance_to(light.pos) < float(light.radius):
				seen.append(unit)
				break
	return seen


# ── 영주 (2-3) ────────────────────────────────────────

func set_eye(p: Vector2) -> void:
	eye = p


## 갈증 보너스: 지닌 피가 적을수록 낚아채기 피해 +
func thirst_bonus() -> float:
	return dark.thirst_bonus(carried_blood)


## 낚아채기 피해 (방어 무시): 영주 공격력 × 배율 × 갈증. 달아나는 적은 +50%
func snatch_damage(target: DarkUnit = null) -> int:
	var lord: BattleUnit = get_lord()
	var raw: float = (lord.data.attack if lord != null else 0) * dark.snatch_power * (1.0 + thirst_bonus())
	if target != null and target.fleeing:
		raw *= dark.flee_damage_mult
	return maxi(roundi(raw), 1)


## 피가 있는 적인가 (낚아채면 지닌 피가 참). 망자 · 석상 · 포탑은 +0
func has_blood(unit: DarkUnit) -> bool:
	return blood_kind(unit.data.faction) != ""


## 낚아챌 수 없는 이유 ("" = 낚아챌 수 있음)
func snatch_block_reason(target: DarkUnit) -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if target == null or target.team != BattleUnit.Team.ENEMY or not target.on_stage():
		return "낚아챌 적이 없음"
	if snatch_cd > 0.0001:
		return "낚아채기 재사용 %s초" % _sec(ceilf(snatch_cd * 10.0) / 10.0)
	if is_lit(target.pos) and carried_blood < dark.lit_cost:
		return "불빛 안이에요. 지닌 피가 %d은 있어야 해요" % dark.lit_cost
	return ""


## 낚아채기 (왼쪽 클릭). 어둠 속이면 지닌 피가 차고, 불빛 안이면 지닌 피 −2 + 같은 빛 안의 사람 적이 달아남.
## 추적자가 있으면 낚아챈 자리에 횃불을 던짐. 썼으면 true
func snatch(target: DarkUnit) -> bool:
	if snatch_block_reason(target) != "":
		return false
	var lit: bool = is_lit(target.pos)
	var spot: Vector2 = target.pos
	var seen: Array[DarkUnit] = []
	if lit:
		seen = witnesses_for(target)
	var amount: int = snatch_damage(target)
	snatches += 1
	eye = spot
	if lit:
		carried_blood -= dark.lit_cost
		lit_snatches += 1
	message.emit("낚아챘다: %s %d 피해%s" % [target.get_display_name(), amount, " (불빛 안 · 지닌 피 −%d)" % dark.lit_cost if lit else ""])
	_damage(target, amount, null, {"snatch": true, "lit": lit})
	var killed: bool = not target.is_active()
	if not lit and has_blood(target):
		carried_blood = mini(carried_blood + (dark.snatch_kill_gain if killed else dark.snatch_gain), dark.blood_max)
	snatch_cd = dark.snatch_cooldown
	if not seen.is_empty():
		for unit in seen:
			unit.fleeing = true
			unit.lured = 0.0
			freeze(unit, dark.witness_freeze)
		message.emit("봤다! %d명이 달아난다" % seen.size())
		witnessed.emit(seen)
	if lit:
		_howl(spot, target)
	_tracker_throw(spot)
	snatched.emit(target, lit, killed)
	_check_over()
	changed.emit()
	return true


## 짐승은 목격 대신 울음 (2-6): 불빛 안에서 낚아챈 자리 가까이에 짐승이 있으면 울어, 짐승 무리 전체의 공격 +15% 6초.
## 새벽빛만 있는 곳 · 어둠 구역 안은 목격과 마찬가지로 없음
func _howl(spot: Vector2, target: DarkUnit) -> void:
	if in_dark_zone(spot) or lights_at(spot).is_empty():
		return
	var pack: Array[DarkUnit] = []
	var heard: bool = false
	for unit in stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.data.humanoid and unit.data.faction == "beast":
			pack.append(unit)
			if unit != target and unit.pos.distance_to(spot) < dark.howl_radius:
				heard = true
	if not heard:
		return
	for unit in pack:
		add_status(unit, BattleTypes.Status.ATK_UP, dark.howl_seconds, dark.howl_attack)
	message.emit("짐승이 운다 — 무리의 공격 +%d%% (%s초)" % [dark.howl_attack, _sec(dark.howl_seconds)])
	howled.emit(pack)


## 추적자: 방금 낚아챈 자리에 횃불을 던짐 (재사용이 찼을 때)
func _tracker_throw(spot: Vector2) -> void:
	if flare_cd > 0.0001:
		return
	for unit in stage_units:
		if unit.role == DarkTypes.Role.TRACKER and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.is_held():
			flare_cd = dark.flare_cooldown
			add_flare(spot, unit.pos)
			flare_thrown.emit(unit.pos, spot)
			return


## 대상을 찍어야 하는 스킬인가 (화면: 조준)
func needs_target(skill: SkillData) -> bool:
	return skill.target == BattleTypes.Target.ENEMY_ONE or skill.target == BattleTypes.Target.ALLY_ONE


## 지닌 피 값
func skill_cost(skill: SkillData) -> int:
	return skill.cost if skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD else 0


## 스킬을 못 쓰는 이유 ("" = 쓸 수 있음). target이 null이면 대상 조건은 안 봄 (조준을 시작해도 되는지)
func skill_block_reason(skill: SkillData, target: DarkUnit = null) -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if skill == null or not lord_skills.has(skill):
		return "안 낀 스킬"
	if float(skill_cd.get(skill.id, 0.0)) > 0.0001:
		return "재사용 %s초" % _sec(ceilf(float(skill_cd[skill.id]) * 10.0) / 10.0)
	if carried_blood < skill_cost(skill):
		return "지닌 피가 모자라요 (%d 필요)" % skill_cost(skill)
	match skill.id:
		"dh_veil":
			if not _has_dousable():
				return "끌 불이 없어요"
		"dh_whisper":
			if target != null and (target.team != BattleUnit.Team.ENEMY or not target.on_stage()):
				return "부를 적이 없음"
			if target != null and not target.can_be_lured():
				return "%s 안 넘어가요" % BattleTypes.josa(target.get_display_name(), "은", "는")
		"dh_bless":
			if _allies_left() == 0:
				return "동료가 없어요"
		_:
			return "아직 못 쓰는 스킬 (C-186 단계 3)"
	return ""


## 스킬 쓰기 (1 ~ 4번 칸). 대상이 필요한 스킬은 target을 줘야 함. 썼으면 true
func use_skill(skill: SkillData, target: DarkUnit = null) -> bool:
	if skill_block_reason(skill, target) != "":
		return false
	if needs_target(skill) and target == null:
		return false
	match skill.id:
		"dh_veil":
			_veil()
		"dh_whisper":
			target.lured = dark.whisper_seconds
			target.noticed = true
			message.emit("속삭임: %s 홀린 듯 어둠으로 걸어 나온다" % BattleTypes.josa(target.get_display_name(), "이", "가"))
		"dh_bless":
			for unit in stage_units:
				if unit.is_ally() and unit.on_stage():
					unit.heal(dark.bless_heal)
					unit.haste = dark.bless_seconds
			message.emit("피의 가호: 동료 전원 HP +%d · %s초 동안 공격이 빨라짐" % [dark.bless_heal, _sec(dark.bless_seconds)])
	carried_blood -= skill_cost(skill)
	skill_cd[skill.id] = skill.cooldown_sec
	skill_used.emit(skill.id)
	changed.emit()
	return true


## 박쥐 장막이 끌 수 있는 불이 켜져 있나
func _has_dousable() -> bool:
	for light in lights():
		if int(light.kind) in [DarkTypes.Light.CAMPFIRE, DarkTypes.Light.TORCH, DarkTypes.Light.FLARE]:
			return true
	return false


## 박쥐 장막: 모든 모닥불 · 든 횃불을 끄고 꽂힌 횃불은 없앰. 모닥불은 불지기가 다시 지필 때까지 꺼져 있음
func _veil() -> void:
	for fire in fires:
		if int(fire.kind) == DarkTypes.Light.CAMPFIRE and not fire.off:
			fire.off = true
			fire.off_for = 0.0
	for unit in stage_units:
		if unit.on_stage() and unit.torch_radius > 0.0:
			unit.torch_off = dark.veil_seconds
	flares = _keep(flares, func(f: Dictionary) -> bool: return float(f.delay) > 0.0)
	message.emit("박쥐 장막: 불이 꺼졌다")


# ── 끝 (2-9) ──────────────────────────────────────────

func get_result() -> Result:
	return _result


## 끝났는지 보고, 끝났으면 결과를 굳힘 (승리 → 패배 → 빛에 밀려남 순서로 봄)
func _check_over() -> bool:
	if _result != Result.ONGOING:
		return true
	if not _started:
		return false
	if _foes_left() == 0:
		_result = Result.VICTORY
	elif _had_companions and _allies_left() == 0:
		_result = Result.DEFEAT
	elif not no_dawn and dawn_cover() >= dark.stage_width - 0.0001:
		_result = Result.RETREAT
		extra_minutes = dark.retreat_minutes
	if _result != Result.ONGOING:
		message.emit(result_title())
		return true
	return false


## 빛에 밀려나도 그때까지 쓰러뜨린 적의 보상은 받음
func _rewards_open() -> bool:
	return _result == Result.VICTORY or _result == Result.RETREAT


## 뒤탈 없는 사냥: 빠져나간 적 0 · 쓰러진 동료 0으로 승리
func is_clean() -> bool:
	return _result == Result.VICTORY and witness_escaped == 0 and get_injured_companions().is_empty()


## 옛 식 그대로 (쓰러뜨린 적의 피 합 × 배율) + 뒤탈 없는 사냥이면 +20%
func get_reward_blood() -> int:
	var total: int = super()
	if is_clean() and dark.clean_blood_bonus > 0.0:
		total = roundi(total * (1.0 + dark.clean_blood_bonus))
	return total


## 달아난 목격자로 오르는 의심 (한 명마다 +5, 한 전투 최대 +15)
func get_suspicion() -> int:
	return mini(witness_escaped * dark.witness_suspicion, dark.witness_suspicion_max)


## 결과 창 제목
func result_title() -> String:
	match _result:
		Result.VICTORY:
			if is_clean():
				return "뒤탈 없는 사냥"
			return "소문이 남은 사냥" if witness_escaped > 0 else "거친 사냥"
		Result.DEFEAT:
			return "동료가 모두 쓰러졌다"
		Result.RETREAT:
			return "빛에 밀려났다"
	return ""


## 화면 없이 끝까지 (즉결 · 리포트 · 테스트): ai_policy대로 영주 AI가 손을 씀. 안전 상한 초
func run_to_end(max_seconds: float = 900.0) -> void:
	var steps: int = roundi(max_seconds / dark.tick)
	for i in steps:
		if is_over():
			return
		step()


func run_for(seconds: float) -> void:
	var steps: int = roundi(seconds / dark.tick)
	for i in steps:
		if is_over():
			return
		step()
