class_name BattleLogic
extends RefCounted
## 실시간 전투 규칙 (docs/systems/battle.md, C-051). 자리 고정 · 행동력 없음.
## 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 시간은 0.1초 고정 간격(rules.tick)으로만 흐른다 → 같은 시드면 같은 결과.
## 사용 흐름 (화면 쪽, 웹의 requestAnimationFrame 루프와 비슷):
##   매 프레임 delta × 속도를 모아서 rules.tick마다 logic.step() 한 번. 일시정지 = step()을 안 부름
##   영주: 플레이어는 use_card(카드) · set_focus(표적) · subdue(제압) · use_item(아이템)
##   영주 차례 멈춤 (C-164): turn_stop = true (화면이 넣음)면 영주 박자 시계가 0일 때 awaiting_lord = true + 신호 lord_turn,
##     그동안 step()은 바로 돌아옴 (시간 · 대기 · 예고 바 안 흐름). lord_attack · use_card (무게 1↑) · lord_wait로 차례가 끝남.
##     turn_stop = false (기본, 테스트 · 헤드리스) · [자동]이면 영주 기본 공격은 저절로 (실시간 그대로)
##   동료 지휘 (C-156): set_focus(표적) · set_command(전체 명령) · appoint(지명)
##   auto_lord = true면 영주 카드도 AI 「갈증 유지」 (제압할 수 있는 적이 생기면 꺼지고 auto_stop_reason)
##   동료 · 적은 자기 박자마다 자동. 적의 큰 스킬은 예고 바(cast)를 띄운 뒤 쏜다
## 테스트: run_for(초) · run_to_end()

signal message(text: String)
## 플레이어 행동(카드 · 표적 · 명령 · 지명 · 제압 · 아이템) 뒤 화면을 바로 다시 그리라는 신호. 시간 흐름은 화면이 매 프레임 그린다
signal changed
## 연출용 사건 신호 (C-124). 화면이 번쩍 · 숫자 · 소리를 붙임. 로직 값 · 순서는 이 신호와 상관없음
## info = {crit, weak, counter, blocked, skill_id, is_card, weight}
signal hit(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary)
signal drained(unit: BattleUnit, amount: int)
signal dot(unit: BattleUnit, amount: int, kind: String)
signal status_added(unit: BattleUnit, id: int)
signal card_used(unit: BattleUnit, skill_id: String)
signal cast_started(unit: BattleUnit, skill_id: String)
signal cast_fired(unit: BattleUnit, skill_id: String)
signal cast_interrupted(unit: BattleUnit, skill_id: String)
## last_enemy = 이 쓰러짐으로 마지막 웨이브의 적이 모두 쓰러짐 (화면: 슬로모)
signal knocked_out(unit: BattleUnit, last_enemy: bool)
## 목격자 (C-127): 본색을 들킴 (👁 → 🔴 된 적들) · 목격자가 빠져나감
signal witness_exposed(witnesses: Array)
signal witness_fled(unit: BattleUnit)
## 피의 기억을 얻음 (C-126): 그 적 종류 id
signal memory_gained(enemy_id: String)
## 꼭두각시 (C-128): 예고 중 매혹된 적이 그 기술을 제 편에 쏨 · 본모습 시작 / 끝
signal puppet_fired(unit: BattleUnit, skill_id: String)
signal true_form_changed(active: bool)
## 지명 (C-156): 그 동료의 다음 행동을 이 스킬로 고정함 (화면: 흰 테 번쩍 · 「지명!」)
signal appointed(unit: BattleUnit, skill_id: String)
## 영주 차례가 왔다 (C-164, turn_stop일 때만): 화면이 차례 패널을 띄움
signal lord_turn

enum Result { ONGOING, VICTORY, DEFEAT }

## 지금 영주 카드로 쓰는 중인가 (C-124 hit 신호의 is_card)
var _card_in_use: bool = false

## 피의 기억 (C-126): 들고 나간 기억 카드 · 싸우다 얻어 그 전투 동안 바꿔 낀 카드 · 이 전투에서 썼나 (한 전투에 한 번)
var memory_card: SkillData = null
var memory_swap: SkillData = null
var memory_used: bool = false
## 보스 기억을 얻어도 되나 (밤마다 한 번, 런이 정함) · 이 전투에서 얻은 기억 (적 종류 id) · 영주가 적마다 빨아들인 HP
var memory_boss_ok: bool = true
var memories_gained: Array[String] = []
## 목격자 (C-127): 이 전투의 👁 수 · 본색을 들켰나 · 빠져나간 목격자 수 (밤 지도가 의심 +)
var witness_count: int = 0
var exposed: bool = false
var witness_escaped: int = 0
var _lord_drank: Dictionary = {}
## 👁를 이미 붙였나 (사냥 접근 C-165가 전투 전에 붙임) · 사냥 접근에서 들킴: 목격자 도망 바가 이 비율만큼 찬 채 시작
var _witnesses_placed: bool = false
var flee_head_start: float = 0.0
## 갈증 게이지 (C-128): 밤 동안 이어짐 (EncounterData.thirst → 끝나면 런이 받아 감) · 본모습 남은 초 · 본모습이 끝났나 (그 전투 HP 비용 ×)
var thirst_gauge: float = 0.0
var true_form_left: float = 0.0
var true_form_done: bool = false
var _true_form_cards: Array[SkillData] = []
## [자동]이 고른 카드의 대상 (꼭두각시로 예고 중인 적을 노릴 때)
var _auto_target: BattleUnit = null
## 기억을 얻는 흡혈량: 그 적 최대 HP의 이 비율 이상 (C-126 · C-004)
const MEMORY_DRAIN_RATIO: float = 0.35

var rules: BattleRules
var units: Array[BattleUnit] = []
## 전투가 시작되고 흐른 시간 (초)
var time: float = 0.0
var _started: bool = false

## true면 기습당함: 적이 먼저 움직임. ambush면 선제: 아군 먼저 · 적은 처음 4초 행동 없음
var enemy_first: bool = false
var ambush: bool = false

## 순서 유지용 목록 + 남은 개수. 아이템끼리 재사용 item_cd초
var items: Array[ItemData] = []
var item_counts: Dictionary = {}
var item_cd: float = 0.0

var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## 장기전으로 더 쓴 밤 시간 (분). 밤 지도에서 밤 시간에서 뺀다
var extra_minutes: int = 0

## 영지 건물의 밤 보너스 (day-play.md 3장 기둥 ①) · 칙령 (C-047)
var bonuses: PackedStringArray = []
## 칙령 효과 (C-055): 칙령 id → 수치, "tag_blood" → 태그 단계 (EncounterData.edicts)
var edicts: Dictionary = {}
## 불사의 관 (칙령)이 이 전투에서 발동했나 → RunState가 그 밤엔 다시 안 넘김
var coffin_used: bool = false
## 「영지의 기도」 (C-160, 통치 저울 +50↑ → edicts.land_prayer = 보호막 %)가 이 전투에서 발동했나 → RunState가 그 밤엔 다시 안 넘김
var prayer_used: bool = false
## 칙령 「피의 순환」: 영주가 카드로 쓴 HP 중 다음 기본 공격에 더할 피해
var cycle_pending: float = 0.0
## 은 해독약 (C-016): 이 전투 동안 교회 세력에게 받는 피해 −N%
var silver_guard_pct: int = 0

## 이 전투의 적 레벨 (부르기로 나온 적도 같은 레벨)
var enemy_level: int = 1
## 금화 · 피 보상 배율 (C-097 밤 지도 방향 규칙, EncounterData)
var gold_mult: float = 1.0
var blood_mult: float = 1.0
## 뒷줄 노림 (C-098, EncounterData)
var back_bite_chance: float = 0.0
var back_bite_enemies: PackedStringArray = []
## 서장 전투 (C-146): 70초 뒤 적 공격력 누적 없음
var no_enrage: bool = false
## 서장 전투 (C-146): 적 HP · 공격력 배율 (부른 적에게도)
var enemy_hp_mult: float = 1.0
var enemy_atk_mult: float = 1.0
## 피 보상 단계 (C-050): 0이면 적 데이터의 reward_blood, 1~3이면 분류 × 단계 표 (rules.blood_by_kind)
var blood_stage: int = 0
## 영주 각성 3번째 (C-050): 갈증 구간 +N (50% → 60% · 30% → 40%)
var thirst_shift: float = 0.0
var _scaled_enemies: Dictionary = {}

## 표적 (C-051 3-2 · C-156): 그 적이 쓰러질 때까지 동료 · 영주 기본 공격이 먼저 노림. 같은 적을 다시 고르면 끔
var focus_target: BattleUnit = null
## 전체 명령 (C-156): 동료 전원의 성향을 그 전투 동안 덮어씀 (Stance 값, 없음 = -1)
var command: int = -1
## 지휘가 열렸나 (C-156): 화면이 런 상태로 정함 (테스트 · 전투 선택 메뉴는 다 열림)
var command_open: bool = true
var appoint_open: bool = true
## 지명 재사용 남은 초 (동료 전체가 같이 씀)
var appoint_left: float = 0.0
## [자동] 영주 AI 「갈증 유지」 (C-051 3-3)
var auto_lord: bool = false
## [자동]이 멈춘 이유 (제압할 수 있는 적이 생김). 화면이 알림을 띄운다
var auto_stop_reason: String = ""
## 영주 차례 멈춤 (C-164): 화면이 넣음 (설정 「영주 차례에 멈춤」). false면 실시간 그대로 (영주 기본 공격 자동)
var turn_stop: bool = false
## 영주 차례를 기다리는 중 (차례 패널). 이 동안 step()은 시간을 안 흘림
var awaiting_lord: bool = false
## 영주 차례에서 멈춘 계산 한 번 (0.1초)의 나머지: 영주 뒤 순서의 유닛들. 차례가 끝나면 다음 step()이 이어서 돌림
## (같은 시드면 「멈춤 + 매 차례 기본 공격」 = 「실시간 + 카드 안 씀」)
var _resume_order: Array[BattleUnit] = []
var _resume_i: int = 0
## 카드가 차례 밖이라 못 눌릴 때 이유 (화면은 글 없이 어둡게만)
const NOT_YOUR_TURN: String = "차례 아님"
## 「이긴 이유」 (battle.md): "이름|종류" → 수치. 종류 cover · block · heal · kill
var stats: Dictionary = {}

## 교단의 진격 (C-051 10장): 다음 웨이브들. 각 웨이브 = {"enemies": Array[UnitData], "slots": PackedInt32Array}
var waves: Array[Dictionary] = []
## 지금 싸우는 웨이브 (0부터). 웨이브 없는 전투는 0
var wave_index: int = 0
## 교단의 진격 방어 시설 (C-057): {fence, tower, crossbow, torch, trap} 방어선 안에 멀쩡한 수 · 함정
var defense: Dictionary = {}
## 교단의 진격 예비 칸 (C-057): 앞에서 쓰러지면 빈자리에 2초 뒤 들어오는 동료 → 민병 순서 (UnitData, 레벨은 데이터 그대로)
var reserves: Array[UnitData] = []
var _reserve_wait: float = 0.0
## 숨 고르기 남은 초 (0이면 아님)
var wave_break_left: float = 0.0
## 화면 · 로그의 웨이브 번호 시작 (중단 뒤 2웨이브부터 이어 하면 1)
var wave_offset: int = 0

## 앞줄이 빈 채로 지난 초 (진영별)
var _front_empty_for: Dictionary = {}
## 지금까지 더한 「동이 터온다」 횟수 · 광폭화 단계
var _dawn_count: int = 0
var _enrage_steps: int = 0
## N초부터 패시브의 다음 발동 시각 (유닛 → 초)
var _time_from_next: Dictionary = {}


## run이 있으면 그 런의 레벨·장착 스킬·이어지는 HP를 쓴다 (없으면 테스트 전투: party_cards 고정)
static func from_encounter(encounter: EncounterData, run: RunState = null) -> BattleLogic:
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		var data: UnitData = run.party_member(encounter, i) if run != null else party_member(encounter, i)
		if data == null:
			continue  # 부상으로 이번 밤엔 못 나감
		var unit := BattleUnit.new(data, BattleUnit.Team.PLAYER, encounter.party_slots[i])
		if run != null:
			unit.hp = run.carried_hp(data)
			unit.stance = run.stance_of(data.id)
		list.append(unit)
	var rules: BattleRules = encounter.rules if encounter.rules != null else BattleRules.new()
	var scaled: Dictionary = {}
	for i in encounter.enemies.size():
		var base: UnitData = encounter.enemies[i]
		if not scaled.has(base):
			scaled[base] = scale_enemy(base, encounter.enemy_level, rules)
			scaled[base] = prologue_scale(scaled[base], encounter.enemy_hp_mult, encounter.enemy_atk_mult)  # 서장 적 배율 (C-146)
		list.append(BattleUnit.new(scaled[base], BattleUnit.Team.ENEMY, encounter.enemy_slots[i]))
	_name_duplicates(list)
	for unit in list:  # 뒷줄 영주 (C-125): 기본 공격 = 핏방울
		if unit.data.is_lord and unit.team == BattleUnit.Team.PLAYER and not unit.is_front():
			set_lord_back(unit)
	var logic := BattleLogic.new(list, rules)
	logic.enemy_first = encounter.enemy_first
	logic.ambush = encounter.ambush
	logic.bonuses = encounter.bonuses
	logic.edicts = encounter.edicts
	logic.enemy_level = encounter.enemy_level
	logic.gold_mult = encounter.gold_mult
	logic.blood_mult = encounter.blood_mult
	logic.back_bite_chance = encounter.back_bite_chance
	logic.back_bite_enemies = encounter.back_bite_enemies
	logic.no_enrage = encounter.no_enrage
	logic.enemy_hp_mult = encounter.enemy_hp_mult
	logic.enemy_atk_mult = encounter.enemy_atk_mult
	if encounter.memory_skill != "" and ResourceLoader.exists("res://data/skills/%s.tres" % encounter.memory_skill):  # 피의 기억 (C-126)
		logic.memory_card = load("res://data/skills/%s.tres" % encounter.memory_skill)
	logic.memory_boss_ok = encounter.memory_boss_ok
	logic.witness_count = encounter.witnesses
	logic.thirst_gauge = encounter.thirst  # 갈증 게이지 (C-128)
	logic._scaled_enemies = scaled
	if run != null and run.territory != null:  # 피 보상은 영지 단계 표로 · 영주 각성 3 (C-050)
		logic.blood_stage = run.territory.stage
		logic.thirst_shift = run.awakening_thirst_shift()
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	return logic


## 뒷줄에 선 영주 (C-125): 기본 공격을 핏방울 (원거리 0.8 어둠)로. 근접 카드는 usable_row 앞줄이라 저절로 잠김
static func set_lord_back(unit: BattleUnit) -> void:
	unit.set_meta("melee_basic", unit.data.basic_attack)
	unit.data = unit.data.duplicate()
	unit.data.basic_attack = load("res://data/skills/basic_blood_drop.tres")


## 앞줄 아군이 다 쓰러지면 뒷줄 영주가 앞으로 걸어 나옴 (C-125): 빈 앞줄 칸 · 기본 공격 · 근접 카드가 돌아옴
func _lord_step_forward() -> void:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active() or lord.is_front():
		return
	if _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and u.is_front()).size() > 0:
		return
	for slot: int in [1, 0, 2]:
		if unit_at(BattleUnit.Team.PLAYER, slot) == null:
			lord.slot = slot
			if lord.has_meta("melee_basic"):
				lord.data.basic_attack = lord.get_meta("melee_basic")
			message.emit("앞줄이 무너졌다 — %s 앞으로 나선다! (근접 카드 풀림)" % BattleTypes.josa(lord.get_display_name(), "이", "가"))
			changed.emit()
			return


## 적 사본: 적 HP 배율 (C-051 1장) + 적 레벨 (HP · 공격 · 경험치). 같은 적은 같은 사본을 써야 이름이 A, B로 나뉜다
## 서장 전투 (C-146): 레벨 성장 뒤 HP · 공격력 배율. 1이면 그대로
static func prologue_scale(data: UnitData, hp_mult: float, atk_mult: float) -> UnitData:
	if is_equal_approx(hp_mult, 1.0) and is_equal_approx(atk_mult, 1.0):
		return data
	var weak: UnitData = data.duplicate()
	weak.max_hp = maxi(roundi(data.max_hp * hp_mult), 1)
	weak.attack = maxi(roundi(data.attack * atk_mult), 1)
	return weak


static func scale_enemy(base: UnitData, level: int, rules: BattleRules) -> UnitData:
	var lv: int = maxi(level, 1)
	if lv <= 1 and is_equal_approx(rules.enemy_hp_mult, 1.0):
		return base
	var copy: UnitData = base.duplicate()
	copy.level = lv
	copy.max_hp = roundi(base.max_hp * rules.enemy_hp_mult * (1.0 + rules.enemy_hp_per_level * (lv - 1)))
	copy.attack = roundi(base.attack * (1.0 + rules.enemy_atk_per_level * (lv - 1)))
	copy.reward_exp = roundi(base.reward_exp * (1.0 + rules.enemy_exp_per_level * (lv - 1)))  # C-144
	return copy


## 전투에 나가는 파티원 i: 그 밤의 레벨 + 장착한 스킬 카드
static func party_member(encounter: EncounterData, i: int) -> UnitData:
	var level: int = encounter.party_levels[i] if i < encounter.party_levels.size() else 1
	var data: UnitData = encounter.party[i].at_level(level)
	if i < encounter.party_cards.size():
		var list: Array[SkillData] = data.skills.duplicate()
		for card_id in encounter.party_cards[i].split("|", false):
			var card: SkillData = load("res://data/skills/%s.tres" % card_id.strip_edges())
			if card == null:
				push_error("%s: 없는 스킬 카드 '%s'" % [encounter.title, card_id])
				continue
			list.append(card.upgraded_for(level))
		data.skills = list
	return data


## 같은 데이터의 유닛이 둘 이상이면 이름 뒤에 A, B, C…
static func _name_duplicates(list: Array[BattleUnit]) -> void:
	var counts: Dictionary = {}
	for unit in list:
		counts[unit.data] = counts.get(unit.data, 0) + 1
	var seen: Dictionary = {}
	for unit in list:
		if counts[unit.data] > 1:
			var index: int = seen.get(unit.data, 0)
			unit.name_suffix = " " + char(65 + index)
			seen[unit.data] = index + 1


func _init(p_units: Array[BattleUnit], p_rules: BattleRules = null) -> void:
	units = p_units
	rules = p_rules if p_rules != null else BattleRules.new()


func add_item(item: ItemData, count: int) -> void:
	if not items.has(item):
		items.append(item)
		item_counts[item] = 0
	item_counts[item] += count


## 교단의 진격: 지금 웨이브 다음에 올 웨이브를 더한다 (HP · 상태 · 대기 이어짐, C-051 10장). level -1이면 이 전투의 적 레벨
func add_wave(enemies: Array[UnitData], slots: PackedInt32Array, level: int = -1) -> void:
	waves.append({"enemies": enemies, "slots": slots, "level": level if level > 0 else enemy_level})


# ── 시간 진행 ─────────────────────────────────────────

## 전투 시작 (처음 step() 때 저절로). 박자 시계 · 카드 재사용 · 대기 · 전투 시작 효과
func start() -> void:
	if _started:
		return
	_started = true
	for unit in units:
		_start_clock(unit)
	for unit in _active_where(func(_u: BattleUnit) -> bool: return true):
		for p in unit.get_passives():
			if p.trigger == BattleTypes.Trigger.BATTLE_START:
				_fire_passive(unit, p)
	# 교수대 2·3레벨 · 칙령 「공포의 기운」: 전투 시작 시 적 1명 / 전원 약화 5초
	var foes: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	var weaken := SkillEffect.make(BattleTypes.Effect.WEAKEN, 0, 5.0)
	if bonuses.has("weaken_all"):
		for foe in foes:
			_add_status(foe, BattleTypes.Status.WEAKEN, weaken)
		message.emit("교수대의 그림자가 적 모두를 움츠러들게 한다 (약화 5초)")
	elif edicts.has("dread_aura"):  # 칙령 「공포의 기운」 (C-055)
		var aura := SkillEffect.make(BattleTypes.Effect.WEAKEN, 0, float(edicts.dread_aura))
		for foe in foes:
			_add_status(foe, BattleTypes.Status.WEAKEN, aura)
		message.emit("공포의 기운이 적 모두를 짓누른다 (약화 %s초)" % _sec_text(float(edicts.dread_aura)))
	elif bonuses.has("weaken_one") and not foes.is_empty():
		var target: BattleUnit = _pick(foes)
		_add_status(target, BattleTypes.Status.WEAKEN, weaken)
		message.emit("%s 교수대를 떠올리고 움츠러든다 (약화 5초)" % BattleTypes.josa(target.get_display_name(), "이", "가"))
	if edicts.has("cold_gaze") and not foes.is_empty():  # 칙령 「차가운 눈빛」: 영주를 노리는 적 1명 (앞줄 먼저)
		var gazed: BattleUnit = _pick(foes)
		_add_status(gazed, BattleTypes.Status.WEAKEN, SkillEffect.make(BattleTypes.Effect.WEAKEN, 0, float(edicts.cold_gaze)))
		message.emit("영주의 차가운 눈빛에 %s 얼어붙는다 (약화 %s초)" % [BattleTypes.josa(gazed.get_display_name(), "이", "가"), _sec_text(float(edicts.cold_gaze))])
	if not defense.is_empty():
		_defense_wave(foes)
	place_witnesses()
	if ambush:
		message.emit("적은 등 뒤를 찔려 아직 정신을 못 차린다! (처음 %d초 행동 없음)" % roundi(rules.ambush_enemy_wait))
	elif enemy_first:
		message.emit("기습당했다! 적이 먼저 움직인다")


## 박자 시계 · 재사용 · 대기의 시작 값 (C-051 2장 · 3-1 · 4-2)
func _start_clock(unit: BattleUnit) -> void:
	var beat: float = unit.data.beat
	var mine_first: bool = (unit.team == BattleUnit.Team.PLAYER and ambush) or (unit.team == BattleUnit.Team.ENEMY and enemy_first)
	var theirs_first: bool = (unit.team == BattleUnit.Team.ENEMY and ambush) or (unit.team == BattleUnit.Team.PLAYER and enemy_first)
	if mine_first:
		unit.beat_timer = 0.0
	elif theirs_first:
		unit.beat_timer = maxf(beat, rules.ambush_enemy_wait) if ambush else beat
	else:
		unit.beat_timer = rng.randf_range(0.0, beat * rules.start_jitter)
	unit.cooldowns.clear()
	if unit.team != BattleUnit.Team.PLAYER:
		return
	var ratio: float = rules.companion_start_ratio
	if unit.data.is_lord:
		# 「카드가 모두 차 있음」 (사냥막 · 선제 보너스): 기습당한 전투에는 안 됨
		# 칙령 「밤의 행군」: 선제 · 기습 전투 (C-055)
		ratio = 0.0 if (bonuses.has("cards_ready") or (edicts.has("night_march") and ambush)) and not enemy_first else rules.card_start_ratio
	elif bonuses.has("companion_ready") or _opt(unit, "h_gale"):
		ratio = 0.0  # 마력 발전소 밤 보너스 · 동료 특성 「질풍」 (C-121): 스킬 대기 0으로 시작
	for skill in unit.get_skills():
		var wait: float = skill_cooldown(unit, skill) * ratio
		if wait > 0.0:
			unit.cooldowns[skill] = wait


## 0.1초 진행. 전투가 끝났으면 아무것도 안 함
## 영주 차례 멈춤 (C-164): 영주 차례면 아무것도 안 함 (lord_attack · use_card · lord_wait를 기다림)
func step() -> void:
	start()
	if is_over():
		return
	if awaiting_lord:
		if lord_turn_open():
			return
		_release_turn()  # [자동]을 켰거나 설정을 껐거나 칠 적이 없어짐: 실시간처럼 기본 공격 (또는 한 박자 쉼)
	var dt: float = rules.tick
	if _resume_order.is_empty():
		time += dt
		item_cd = maxf(item_cd - dt, 0.0)
		appoint_left = maxf(appoint_left - dt, 0.0)
		if wave_break_left > 0.0:
			wave_break_left -= dt
			if wave_break_left <= 0.0:
				_spawn_next_wave()
		if true_form_left > 0.0:  # 본모습 (C-128)
			true_form_left -= dt
			if true_form_left <= 0.0001:
				true_form_left = 0.0
				true_form_done = true
				message.emit("본모습이 풀렸다. 이 전투 동안 카드 HP 비용 ×%d" % rules.true_form_cost_mult)
				true_form_changed.emit(false)
				changed.emit()
		_resume_order = _tick_order()
		_resume_i = 0
	while _resume_i < _resume_order.size():
		var unit: BattleUnit = _resume_order[_resume_i]
		_resume_i += 1
		if unit.is_active():
			_tick_unit(unit, dt)
		if awaiting_lord or is_over():
			break
	if awaiting_lord and not is_over():
		return  # 영주 차례: 이 계산의 나머지는 차례가 끝난 뒤
	_resume_order.clear()
	for unit in units:  # 「영지의 기도」 (C-160): 카드 HP 비용 등 맞지 않고 떨어진 HP도
		_land_prayer(unit)
	_resume_i = 0
	if is_over():
		return
	for team: BattleUnit.Team in [BattleUnit.Team.PLAYER, BattleUnit.Team.ENEMY]:
		_check_front(team, dt)
	_long_fight()
	_reserve_tick(dt)
	if auto_lord:
		_lord_auto_tick()
	_check_wave_clear()


## 테스트 · 밸런스용: 초만큼 진행 (끝나면 멈춤)
func run_for(seconds: float) -> void:
	var steps: int = roundi(seconds / rules.tick)
	for i in steps:
		if is_over():
			return
		step()


## 테스트 · 밸런스용: 끝날 때까지 (안전 상한 초)
func run_to_end(max_seconds: float = 900.0) -> void:
	run_for(max_seconds)


## 같은 시각에 움직이는 순서: 아군 자리 순 → 적 자리 순 (같은 시드면 같은 결과)
func _tick_order() -> Array[BattleUnit]:
	var list: Array[BattleUnit] = units.duplicate()
	list.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		if a.team != b.team:
			return a.team == BattleUnit.Team.PLAYER
		return a.slot < b.slot)
	return list


func _tick_unit(unit: BattleUnit, dt: float) -> void:
	# 지속 효과 (출혈 · 재생 · 6초마다)
	if unit.has_status(BattleTypes.Status.BLEED):
		unit.bleed_tick -= dt
		if unit.bleed_tick <= 0.0001:
			unit.bleed_tick += rules.bleed_interval
			var damage: int = maxi(roundi(unit.data.max_hp * rules.bleed_hp_ratio), 1)
			unit.take_damage(damage)
			dot.emit(unit, damage, "bleed")
			_undying_coffin(unit)
			_land_prayer(unit)
			message.emit("%s: 출혈로 %d 피해" % [unit.get_display_name(), damage])
			if not unit.is_active():
				_knock_out(unit)
				return
			_check_phase(unit)
	if unit.has_status(BattleTypes.Status.REGEN):
		unit.regen_tick -= dt
		if unit.regen_tick <= 0.0001:
			unit.regen_tick += rules.regen_interval
			_heal_note(unit, floori(unit.data.max_hp * unit.status_value(BattleTypes.Status.REGEN) / 100.0), "재생")
	if unit.data.self_damage_pct > 0:
		unit.periodic_tick -= dt
		if unit.periodic_tick <= 0.0001:
			unit.periodic_tick += rules.periodic_seconds
			var burn: int = maxi(floori(unit.data.max_hp * unit.data.self_damage_pct / 100.0), 1)
			unit.hp = maxi(unit.hp - burn, 1)
			message.emit("%s: 은이 손을 태운다 (HP -%d)" % [unit.get_display_name(), burn])
	unit.tick_statuses(dt)
	for skill: SkillData in unit.cooldowns.keys():
		unit.cooldowns[skill] -= dt
		if unit.cooldowns[skill] <= 0.0001:
			unit.cooldowns.erase(skill)
	if unit.damage_cut_left > 0.0:
		unit.damage_cut_left -= dt
		if unit.damage_cut_left <= 0.0001:
			unit.damage_cut = 0
	if unit.cover_left > 0.0:
		unit.cover_left -= dt
		if unit.cover_left <= 0.0001:
			unit.covering = null
	if unit.evade_left > 0.0:
		unit.evade_left -= dt
		if unit.evade_left <= 0.0001:
			unit.evade_charges = 0
	unit.counter_cd = maxf(unit.counter_cd - dt, 0.0)
	unit.haste_cd = maxf(unit.haste_cd - dt, 0.0)

	# 「도망칠 셈이다!」 바 (도적 회계 줄행랑, C-051 5장 · 목격자 C-127)
	if unit.flee_left > 0.0:
		unit.flee_left -= dt
		if unit.flee_left <= 0.0001:
			unit.escaped = true
			unit.leave_field()
			if unit.witness_flee:  # 목격자가 빠져나감: 의심 + (밤 지도가 새벽에)
				witness_escaped += 1
				message.emit("목격자 %s 빠져나갔다… (내일 의심 +%d)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), rules.witness_suspicion])
				witness_fled.emit(unit)
			else:
				message.emit("%s 도망쳤다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			if focus_target == unit:
				focus_target = null
			return
	elif unit.witness == 2 and unit.hp_ratio() <= rules.witness_flee_hp and not unit.has_status(BattleTypes.Status.CHARM):
		unit.flee_total = rules.witness_flee_seconds
		unit.flee_left = rules.witness_flee_seconds * (1.0 - clampf(flee_head_start, 0.0, 0.9))  # 사냥 접근에서 들킴 (C-165): 절반 찬 채
		unit.witness_flee = true
		message.emit("목격자 %s 달아난다! (%d초 안에 막아라)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), roundi(unit.flee_left)])
	elif will_flee(unit):
		unit.flee_left = rules.flee_bar_seconds
		unit.flee_total = unit.flee_left
		message.emit("%s: 도망칠 셈이다! (%d초 안에 제압하면 붙잡음)" % [unit.get_display_name(), roundi(rules.flee_bar_seconds)])

	if unit.has_status(BattleTypes.Status.STUN):
		return  # 기절: 그동안 행동 없음 (박자 시계도 멈춤)
	if unit.is_casting():
		unit.cast_left -= dt
		if unit.cast_left <= 0.0001:
			_fire_cast(unit)
		return
	unit.beat_timer -= dt
	if unit.beat_timer <= 0.0001:
		_act(unit)


## 박자 시계가 0이 됐을 때 행동 하나 (C-051 2장 · 4-2 · 5장)
func _act(unit: BattleUnit) -> void:
	unit.crouching = false  # 웅크림은 다음 자기 행동까지
	unit.wait_guard = false  # 기다리기 (C-164)도 다음 차례까지
	for p in unit.get_passives():
		if p.trigger == BattleTypes.Trigger.TURN_START:
			_fire_passive(unit, p)
	if not unit.is_active():
		return
	var action: Dictionary
	if unit.has_status(BattleTypes.Status.CHARM):
		var basic: SkillData = unit.data.basic_attack
		action = {"skill": basic, "target": _ai_pick_target(unit, BattleTypes.Ai.RANDOM, get_skill_targets(unit, basic), basic)}
		if action.target != null:
			message.emit("%s: 매혹되어 제 편을 노린다!" % unit.get_display_name())
	elif unit.team == BattleUnit.Team.ENEMY:
		action = _ai_choose(unit)
	elif unit.data.is_lord:
		if turn_stop and not auto_lord and _lord_can_turn():  # 영주 차례 멈춤 (C-164)
			awaiting_lord = true
			lord_turn.emit()
			changed.emit()
			return
		_lord_basic(unit)
		return
	elif not unit.forced.is_empty():
		action = _forced_action(unit)  # 지명 (C-156): 다음 행동 하나를 고른 대로
	else:
		action = _companion_choose(unit)
	if action.is_empty() or (action.skill != null and action.target == null and _needs_target(action.skill)):
		unit.beat_timer = unit.data.beat  # 할 게 없으면 한 박자 쉼 (적이 없는 숨 고르기 등)
		return
	unit.acted_at = time
	if action.skill == null:
		crouch(unit)
		unit.beat_timer += unit.data.beat
		return
	unit.crouched_last = false
	var skill: SkillData = action.skill
	# 적의 큰 스킬은 예고 바부터 (C-051 5장). 대기는 예고를 시작할 때 감
	if unit.team == BattleUnit.Team.ENEMY and not skill.is_basic_attack and skill.weight >= rules.cast_min_weight \
			and not unit.has_status(BattleTypes.Status.CHARM):
		_start_cast(unit, skill, action.target)
		return
	use_skill(unit, skill, action.target)
	unit.beat_timer += unit.data.beat * maxi(skill.weight, 1)


## 영주 기본 공격 (실시간의 저절로 나가는 공격 · 차례의 「공격」): 대상 = 고른 적 → 표적 → HP가 가장 적은 적. 칠 적이 없으면 한 박자 쉼
func _lord_basic(unit: BattleUnit, target: BattleUnit = null) -> void:
	var basic: SkillData = unit.data.basic_attack
	var targets: Array[BattleUnit] = get_skill_targets(unit, basic)
	if target == null or not targets.has(target):
		target = _lord_pick_target(targets)
	if target == null and _needs_target(basic):
		unit.beat_timer = unit.data.beat
		return
	unit.acted_at = time
	unit.crouched_last = false
	use_skill(unit, basic, target)
	unit.beat_timer += unit.data.beat * maxi(basic.weight, 1)


# ── 영주 차례 (C-164) ─────────────────────────────────

## 영주 차례가 열려 있나 (패널을 띄우고 시간을 멈출 때)
func lord_turn_open() -> bool:
	return awaiting_lord and turn_stop and not auto_lord and _lord_can_turn()


## 차례가 올 수 있나: 영주가 서 있고 기절 아님 · 상대할 적이 있음 (웨이브 사이 숨 고르기엔 안 멈춤)
func _lord_can_turn() -> bool:
	var lord: BattleUnit = get_lord()
	return lord != null and lord.is_active() and not lord.has_status(BattleTypes.Status.STUN) and not foes_of(lord).is_empty()


## 차례가 더는 열려 있을 수 없음: 실시간처럼 기본 공격 (칠 적이 없으면 한 박자 쉼)
func _release_turn() -> void:
	awaiting_lord = false
	var lord: BattleUnit = get_lord()
	if lord != null and lord.is_active():
		_lord_basic(lord)


## 차례: 기본 공격 (적 클릭 · Space/Enter). target이 없으면 표적 → HP가 가장 적은 적. 차례가 끝나면 true
func lord_attack(target: BattleUnit = null) -> bool:
	if not lord_turn_open():
		return false
	awaiting_lord = false
	_lord_basic(get_lord(), target)
	changed.emit()
	return true


## 차례: 기다리기 (W). 아무 행동 없이 차례를 넘김 — 다음 차례가 박자 × wait_beat_ratio 뒤, 그때까지 받는 피해 −wait_damage_cut
func lord_wait() -> bool:
	if not lord_turn_open():
		return false
	awaiting_lord = false
	var lord: BattleUnit = get_lord()
	lord.beat_timer = lord.data.beat * rules.wait_beat_ratio  # 카드처럼 덮어씀
	lord.wait_guard = true
	message.emit("%s: 기다린다 (다음 차례 %s초 뒤 · 받는 피해 −%d%%)" % [lord.get_display_name(), _sec(lord.data.beat * rules.wait_beat_ratio), roundi(rules.wait_damage_cut * 100)])
	changed.emit()
	return true


## 순서 띠 (C-164): 앞으로의 행동 count개, 먼저 오는 순. {unit, at_sec, cast_skill, cast_target}.
## 지금 박자 시계 · 예고 바 남은 초 · 기절 남은 초로만 셈 (그다음 행동은 박자 1번씩으로 어림). 로직 값을 안 바꿈
func order_preview(count: int = 8) -> Array[Dictionary]:
	return _preview(count, {}, -1.0)


## 이 카드 (또는 기본 공격)를 쓴 뒤의 순서 띠: 영주 다음 차례 = 박자 × 무게 (무게 0 = 차례 그대로) · 늦추기 +박자 · 예고 늦추기 +초만 반영.
## 영주 다음 차례가 count칸 밖이면 맨 끝에 한 칸 더 붙임
func preview_after(skill: SkillData, target: BattleUnit = null, count: int = 8) -> Array[Dictionary]:
	var lord: BattleUnit = get_lord()
	if lord == null or skill == null:
		return order_preview(count)
	var lord_at: float = 0.0 if skill.weight <= 0 and not skill.is_basic_attack else lord.data.beat * maxi(skill.weight, 1)
	var shifts: Dictionary = {}
	var targets: Array[BattleUnit] = get_skill_targets(lord, skill)
	if _needs_target(skill) and (target == null or not targets.has(target)):
		target = _lord_pick_target(targets)
	var hit: Array[BattleUnit] = []
	if skill.target == BattleTypes.Target.ENEMY_ALL:
		hit = targets
	elif target != null:
		hit.append(target)
	for victim in hit:
		if victim.team == lord.team:
			continue
		var delay: SkillEffect = skill.get_effect(BattleTypes.Effect.DELAY)
		if delay != null:
			shifts[victim] = float(shifts.get(victim, 0.0)) + victim.data.beat * maxi(delay.value, 1)
		var cast_delay: SkillEffect = skill.get_effect(BattleTypes.Effect.CAST_DELAY)
		if cast_delay != null and victim.is_casting():
			shifts[victim] = float(shifts.get(victim, 0.0)) + float(cast_delay.value)
	return _preview(count, shifts, lord_at)


## 기다리기를 고른 뒤의 순서 띠
func preview_wait(count: int = 8) -> Array[Dictionary]:
	var lord: BattleUnit = get_lord()
	return _preview(count, {}, lord.data.beat * rules.wait_beat_ratio if lord != null else -1.0)


## 남은 초 → 계산 횟수 (0.1초 단위, 그 계산에서 행동). 최소 1
func _steps_for(seconds: float) -> int:
	return maxi(ceili((seconds - 0.0001) / rules.tick), 1)


func _preview(count: int, shifts: Dictionary, lord_at: float) -> Array[Dictionary]:
	var order: Array[BattleUnit] = _tick_order()
	var rest: Array[BattleUnit] = []  # 멈춘 계산에서 아직 안 움직인 유닛 (이번 계산에 한 번 더 움직임)
	if not _resume_order.is_empty():
		rest = _resume_order.slice(_resume_i)
	var events: Array[Dictionary] = []
	for rank in order.size():
		var unit: BattleUnit = order[rank]
		if not unit.is_active():
			continue
		var steps: int
		var casting: bool = unit.is_casting()
		if unit.data.is_lord and lord_at >= 0.0:
			steps = 0 if lord_at <= 0.0 else _steps_for(lord_at)
		elif unit.data.is_lord and awaiting_lord:
			steps = 0
		else:
			var left: float = (unit.cast_left if casting else unit.beat_timer) + float(shifts.get(unit, 0.0))
			steps = _steps_for(left)
			if unit.has_status(BattleTypes.Status.STUN):
				steps += _steps_for(float(unit.statuses[BattleTypes.Status.STUN])) - 1
			if rest.has(unit):
				steps -= 1
			steps = maxi(steps, 0)
		var period: int = maxi(roundi(unit.data.beat / rules.tick), 1)
		for k in count:
			var entry: Dictionary = {"unit": unit, "at_sec": steps * rules.tick, "steps": steps, "rank": rank,
				"cast_skill": unit.cast_skill if casting and k == 0 else null, "cast_target": unit.cast_target if casting and k == 0 else null}
			events.append(entry)
			if casting and k == 0:
				steps += _steps_for(maxf(unit.data.beat * maxi(unit.cast_skill.weight, 1) - unit.cast_total, 0.0))
			else:
				steps += period
	events.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.steps != b.steps:
			return a.steps < b.steps
		return a.rank < b.rank)
	var picked: Array = events.slice(0, count)
	if lord_at >= 0.0 and not picked.any(func(e: Dictionary) -> bool: return e.unit.data.is_lord):
		for e in events:  # 미리보기: 영주 다음 차례가 8칸 밖이면 맨 끝에 붙여 보여 줌
			if e.unit.data.is_lord:
				picked.append(e)
				break
	var out: Array[Dictionary] = []
	for e in picked:
		e.erase("steps")
		e.erase("rank")
		out.append(e)
	return out


func _needs_target(skill: SkillData) -> bool:
	return skill.target == BattleTypes.Target.ENEMY_ONE or skill.target == BattleTypes.Target.ALLY_ONE


## 웅크림 (C-051 4-2 · 5장): 다음 자기 행동까지 받는 피해 −50%
func crouch(unit: BattleUnit) -> void:
	unit.crouching = true
	unit.crouched_last = true
	message.emit("%s: 웅크린다" % unit.get_display_name())


func _start_cast(unit: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	_pay_cost(unit, skill)
	var wait: float = skill_cooldown(unit, skill)
	if wait > 0.0:
		unit.cooldowns[skill] = wait
	unit.cast_skill = skill
	unit.cast_target = target if target != unit else null
	unit.cast_total = rules.cast_seconds_boss if unit.data.is_boss else rules.cast_seconds
	unit.cast_left = unit.cast_total
	unit.last_target = unit.cast_target
	var who: String = cast_target_text(unit)
	message.emit("%s: 「%s」 준비%s" % [unit.get_display_name(), skill.display_name, " → " + who if who != "" else ""])
	cast_started.emit(unit, skill.id)


## 예고 바가 다 찼다: 쏜다. 대상이 쓰러졌거나 도발이 생겼으면 지금 다시 고름
func _fire_cast(unit: BattleUnit) -> void:
	var skill: SkillData = unit.cast_skill
	var target: BattleUnit = unit.cast_target if unit.cast_target != null else unit
	# 예고 바는 그 행동의 박자 × 무게 안에 들어감 (C-004: 예고 2초 + 남은 시간)
	unit.beat_timer = maxf(unit.data.beat * maxi(skill.weight, 1) - unit.cast_total, 0.0)
	unit.cancel_cast()
	unit.acted_at = time
	cast_fired.emit(unit, skill.id)
	if _needs_target(skill):
		var targets: Array[BattleUnit] = get_skill_targets(unit, skill)
		if not targets.has(target):
			target = _ai_skill_target(unit, skill)
			if target == null:
				return
	_perform(unit, skill, target)
	changed.emit()


## 앞줄이 다 비면 1초 뒤 뒷줄이 걸어 나옴 (C-051 2장)
func _check_front(team: BattleUnit.Team, dt: float) -> void:
	var active: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == team)
	if active.is_empty() or active.any(func(u: BattleUnit) -> bool: return u.is_front()):
		_front_empty_for[team] = 0.0
		return
	_front_empty_for[team] = _front_empty_for.get(team, 0.0) + dt
	if _front_empty_for[team] + 0.0001 < rules.pull_forward_delay:
		return
	_front_empty_for[team] = 0.0
	active = _by_slot(active)
	for i in active.size():
		active[i].slot = i
		message.emit("%s 앞줄로 나왔다" % BattleTypes.josa(active[i].get_display_name(), "이", "가"))


## 장기전 압박 (C-051 6장): 45초부터 15초마다 밤 +10분, 70초부터 10초마다 적 공격 +15%, 고유 광폭화
func _long_fight() -> void:
	if time + 0.0001 >= rules.dawn_from:
		var due: int = floori((time - rules.dawn_from + 0.0001) / rules.dawn_interval) + 1
		while _dawn_count < due:
			_dawn_count += 1
			extra_minutes += rules.dawn_minutes
			message.emit("동이 터온다… 밤 시간 +%d분 (이 전투에서 +%d분)" % [rules.dawn_minutes, extra_minutes])
	var bonus: float = enrage_bonus()
	var steps: int = roundi(bonus / rules.enrage_atk_step) if rules.enrage_atk_step > 0.0 else 0
	if steps > _enrage_steps:
		_enrage_steps = steps
		message.emit("광폭화! 적 공격력 +%d%%" % roundi(bonus * 100))
	for unit in _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY):
		for p in unit.get_passives():
			if p.trigger != BattleTypes.Trigger.TIME_FROM:
				continue
			var next: float = _time_from_next.get(unit, float(p.trigger_value))
			if time + 0.0001 >= next:
				_time_from_next[unit] = next + rules.enrage_interval
				_fire_passive(unit, p)


## 지금 적 공격력 보너스 (70초 +15%, 80초 +30% …). 고유 광폭화(N초부터 패시브)가 있는 적이 있으면 0
func enrage_bonus() -> float:
	if no_enrage or time + 0.0001 < rules.enrage_from:
		return 0.0
	for unit in units:
		if unit.team == BattleUnit.Team.ENEMY and unit.data.passives.any(func(p: SkillData) -> bool: return p.trigger == BattleTypes.Trigger.TIME_FROM):
			return 0.0
	return rules.enrage_atk_step * (floori((time - rules.enrage_from + 0.0001) / rules.enrage_interval) + 1)


## 「동이 터온다」 중인가 (화면 띠)
func is_dawn() -> bool:
	return time + 0.0001 >= rules.dawn_from


## 예비 칸 (C-057): 우리 편 자리(0~4)가 비면 reserve_delay초 뒤 예비 → 민병 순서로 채움
func _reserve_tick(dt: float) -> void:
	if reserves.is_empty():
		return
	var taken: Dictionary = {}
	for u in units:
		if u.team == BattleUnit.Team.PLAYER and u.is_active():
			taken[u.slot] = true
	var free: int = -1
	for s in BattleTypes.FRONT_SLOTS + 2:
		if not taken.has(s):
			free = s
			break
	if free < 0:
		_reserve_wait = 0.0
		return
	_reserve_wait += dt
	if _reserve_wait < rules.reserve_delay:
		return
	_reserve_wait = 0.0
	var data: UnitData = reserves.pop_front()
	var unit := BattleUnit.new(data, BattleUnit.Team.PLAYER, free)
	unit.beat_timer = unit.data.beat
	units.append(unit)
	message.emit("%s 빈자리로 뛰어든다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	changed.emit()


## 경비 서는 모험가 (C-195): 한 명마다 방어 시설 효과 +15%
func _guard_mult() -> float:
	return 1.0 + float(defense.get("guard", 0)) * rules.guard_defense


## 웨이브가 들어올 때 방어 시설 (C-057): 울타리 → 앞줄 3초 묶임 · 망루 → 적 하나 큰 피해 (뒷줄 먼저) · 석궁 망대 → 적 전원 피해
func _defense_wave(foes: Array[BattleUnit]) -> void:
	if foes.is_empty():
		return
	if int(defense.get("fence", 0)) > 0:
		var hold: float = rules.fence_hold + rules.fence_hold_lv * _defense_up("fence")
		hold *= _guard_mult()
		for foe in foes:
			if foe.slot < BattleTypes.FRONT_SLOTS:
				foe.beat_timer += hold
		message.emit("나무 울타리에 막혀 앞줄 적이 %d초 동안 다가오지 못한다" % roundi(hold))
	for i in int(defense.get("tower", 0)):
		var back: Array[BattleUnit] = foes.filter(func(u: BattleUnit) -> bool: return u.is_active() and u.slot >= BattleTypes.FRONT_SLOTS)
		var pool: Array[BattleUnit] = back if not back.is_empty() else foes.filter(func(u: BattleUnit) -> bool: return u.is_active())
		if pool.is_empty():
			break
		var target: BattleUnit = pool[rng.randi_range(0, pool.size() - 1)]
		target.take_damage(maxi(roundi(target.data.max_hp * (rules.tower_damage_pct + rules.tower_damage_lv * _defense_up("tower")) * _guard_mult()), 1))
		message.emit("망루의 화살이 %s 꿰뚫는다" % BattleTypes.josa(target.get_display_name(), "을", "를"))
	if bool(defense.get("trap", false)):
		for foe in foes:
			if foe.is_active() and foe.slot < BattleTypes.FRONT_SLOTS:
				_add_status(foe, BattleTypes.Status.BLEED, SkillEffect.make(BattleTypes.Effect.BLEED, rules.trap_bleed, rules.trap_seconds))
		message.emit("앞줄 적이 함정에 걸려 피를 흘린다")
	if int(defense.get("crossbow", 0)) > 0:
		for foe in foes:
			if foe.is_active():
				foe.take_damage(maxi(roundi(foe.data.max_hp * (rules.crossbow_damage_pct + rules.crossbow_damage_lv * _defense_up("crossbow")) * _guard_mult()), 1))
		message.emit("석궁 망대가 적 모두에게 볼트를 퍼붓는다")


## 방어 시설 레벨 − 1 (C-191, 같은 시설이 여럿이면 가장 높은 레벨)
func _defense_up(kind: String) -> int:
	return maxi(int(defense.get(kind + "_lv", 1)) - 1, 0)


## 웨이브를 다 쓰러뜨렸고 다음 웨이브가 남았으면 숨 고르기 시작
func _check_wave_clear() -> void:
	if wave_break_left > 0.0 or wave_index >= waves.size():
		return
	if _team_active(BattleUnit.Team.ENEMY):
		return
	wave_break_left = rules.wave_break
	focus_target = null
	message.emit("── 숨 고르기 %d초 · 다음 웨이브가 온다 ──" % roundi(rules.wave_break))


func _spawn_next_wave() -> void:
	wave_break_left = 0.0
	var wave: Dictionary = waves[wave_index]
	wave_index += 1
	var added: Array[BattleUnit] = []
	var list: Array = wave.enemies
	var level: int = int(wave.get("level", enemy_level))
	var scaled: Dictionary = {}
	for i in list.size():
		var base: UnitData = list[i]
		if not scaled.has(base):
			scaled[base] = scale_enemy(base, level, rules)
		var unit := BattleUnit.new(scaled[base], BattleUnit.Team.ENEMY, (wave.slots as PackedInt32Array)[i])
		unit.beat_timer = unit.data.beat
		units.append(unit)
		added.append(unit)
	_name_duplicates(added)
	message.emit("── %d웨이브가 오른쪽에서 걸어 들어온다! ──" % (wave_offset + wave_index + 1))
	if not defense.is_empty():
		_defense_wave(added)
	for unit in added:
		for p in unit.get_passives():
			if p.trigger == BattleTypes.Trigger.BATTLE_START:
				_fire_passive(unit, p)
	changed.emit()


func get_result() -> Result:
	var lord: BattleUnit = get_lord()
	if lord != null and not lord.is_active():
		return Result.DEFEAT
	if not _team_active(BattleUnit.Team.PLAYER):
		return Result.DEFEAT
	if not _team_active(BattleUnit.Team.ENEMY) and wave_index >= waves.size() and wave_break_left <= 0.0:
		return Result.VICTORY
	return Result.ONGOING


func is_over() -> bool:
	return get_result() != Result.ONGOING


func get_lord() -> BattleUnit:
	for unit in units:
		if unit.data.is_lord:
			return unit
	return null


# ── 전투 후 정산 ──────────────────────────────────────

## 부상으로 쓰러진 동료 (전투 후 영지 병원으로)
func get_injured_companions() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord and u.hp <= 0)


func get_subdued_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.subdued)


func get_defeated_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and not u.is_active() and not u.escaped)


## 전리품을 주는 적: 쓰러뜨린 적 (제압한 적은 포로가 되므로 피·금화·재료 없음, dungeon.md 1장)
func get_looted_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and not u.is_active() and not u.escaped and not u.subdued)


## 스스로 도망친 적 (전리품 없음)
func get_escaped_enemies() -> Array[BattleUnit]:
	return _filter(units, func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.escaped)


func get_reward_blood() -> int:
	var total: int = 0
	for unit in get_looted_enemies():
		total += blood_of(unit.data)
	if blood_mult != 1.0:  # 남 지하 층 (C-097)
		total = roundi(total * blood_mult)
	return total


## 쓰러뜨린 적의 보상을 합친다 (제압한 적은 포로라 없음). "가죽 1" + "가죽 1" → "가죽 2"
func get_reward_items() -> PackedStringArray:
	var totals: Dictionary = {}
	for unit in get_looted_enemies():
		for entry in unit.data.reward_items:
			var parts: PackedStringArray = entry.rsplit(" ", true, 1)
			var item_name: String = parts[0]
			var count: int = int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 1
			totals[item_name] = totals.get(item_name, 0) + count
	var list: PackedStringArray = []
	for item_name: String in totals:
		list.append("%s %d" % [item_name, totals[item_name]])
	return list


## 쓰러뜨린 적의 금화 (승리했을 때만, 제압한 적 제외)
func get_reward_gold() -> int:
	if get_result() != Result.VICTORY:
		return 0
	var total: int = 0
	for unit in get_looted_enemies():
		total += unit.data.reward_gold
	if units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and _opt(u, "loot_gold_10")):  # 도적의 장갑 (C-056)
		total = roundi(total * 1.1)
	if units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and _opt(u, "book_bandit")):  # 피의 도감 도적 쪽 완성 (C-126)
		total = roundi(total * 1.2)
	if gold_mult != 1.0:  # 동 큰길 (C-097)
		total = roundi(total * gold_mult)
	return total


## 참가자 한 명이 받는 경험치 (승리했을 때만). 광폭화 시간(70초) 이후 승리면 -20%. 쓰러진 동료는 exp_for()에서 절반
func get_reward_exp() -> int:
	if get_result() != Result.VICTORY:
		return 0
	var total: int = 0
	for unit in get_defeated_enemies():
		total += unit.data.reward_exp
	if time + 0.0001 >= rules.enrage_from:
		total = floori(total * rules.exp_long_fight_ratio)
	return total


## 이 아군이 받는 경험치
func exp_for(unit: BattleUnit) -> int:
	var amount: int = get_reward_exp()
	return floori(amount * rules.exp_downed_ratio) if unit.hp <= 0 else amount


## 영주 집으로 가는 피 (전리품). 승리했을 때만
func get_blood_to_storage() -> int:
	return get_reward_blood() if get_result() == Result.VICTORY else 0


# ── 조회 ──────────────────────────────────────────────

func unit_at(team: BattleUnit.Team, slot: int) -> BattleUnit:
	for unit in units:
		if unit.team == team and unit.slot == slot and unit.is_active():
			return unit
	return null


func allies_of(unit: BattleUnit) -> Array[BattleUnit]:
	return _active_where(func(u: BattleUnit) -> bool: return u.team == unit.team)


## 공격할 수 있는 상대. 매혹된 유닛은 자기 편(자신 제외)을 노린다.
func foes_of(unit: BattleUnit) -> Array[BattleUnit]:
	if unit.has_status(BattleTypes.Status.CHARM):
		return _active_where(func(u: BattleUnit) -> bool: return u.team == unit.team and u != unit)
	return _active_where(func(u: BattleUnit) -> bool: return u.team != unit.team)


## 이 스킬을 지금 못 쓰는 이유. 쓸 수 있으면 빈 문자열.
func skill_block_reason(actor: BattleUnit, skill: SkillData) -> String:
	if actor.cooldowns.get(skill, 0.0) > 0.0:
		return "%.1f초" % actor.cooldowns[skill]
	if skill.usable_row == BattleTypes.Row.FRONT and not actor.is_front():
		return "앞줄에서만"
	if skill.usable_row == BattleTypes.Row.BACK and actor.is_front():
		return "뒷줄에서만"
	if skill.cost_type == BattleTypes.Cost.HP_PCT and actor.hp < hp_cost(actor, skill):
		return "HP 부족"
	if get_skill_targets(actor, skill).is_empty():
		return "대상 없음"
	return ""


func can_use_skill(actor: BattleUnit, skill: SkillData) -> bool:
	return skill_block_reason(actor, skill) == ""


## 피의 권능: 최대 HP의 N% (소수점 버림)
func hp_cost(actor: BattleUnit, skill: SkillData) -> int:
	var pct: int = skill.cost
	if actor.data.is_lord and bonuses.has("hp_cost_minus_1"):
		pct = maxi(pct - 1, 0)  # 혈창고 3레벨
	if actor.data.is_lord and bonuses.has("hp_cost_minus_2"):
		pct = maxi(pct - 2, 0)  # 진한 피 (C-011)
	if actor.data.is_lord and true_form_done:  # 본모습이 끝난 뒤 그 전투 동안 (C-128)
		pct *= rules.true_form_cost_mult
	return floori(actor.data.max_hp * pct / 100.0)


## 스킬을 쓴 뒤 기다리는 초: 영주 카드는 재사용 감소 보너스 (−10%씩, 최대 −30%)
func skill_cooldown(actor: BattleUnit, skill: SkillData) -> float:
	var wait: float = skill.cooldown_sec
	if actor != null and actor.data.is_lord and wait > 0.0:
		wait *= 1.0 - card_cooldown_cut()
		wait *= 1.0 - edict_cooldown_cut()
	return wait


## 칙령이 줄이는 영주 카드 재사용 (C-055): 핏빛 계약 · 피 태그 6장 「피의 군주」. 장비 · 밤 보너스 상한과 따로 곱함 (C-004)
func edict_cooldown_cut() -> float:
	var cut: float = float(edicts.get("blood_pact", 0.0)) / 100.0
	if int(edicts.get("tag_blood", 0)) >= 6:
		cut += rules.edict_blood6_cooldown_cut
	return minf(cut, rules.edict_cooldown_cut_max)


## 영주 카드 재사용 감소 비율 (C-051 6장: 박쥐 날개 브로치 · 밤의 귀족 · 12레벨 = card_cd_10, 밤 보너스나 영주 장신구)
func card_cooldown_cut() -> float:
	var cut: float = 0.0
	for id in bonuses:
		if id == "card_cd_10":
			cut += 0.1
	var lord: BattleUnit = get_lord()
	if lord != null and lord.data.gear_options.has("card_cd_10"):
		cut += 0.1
	return minf(cut, rules.card_cooldown_cut_max)


## 갈증 (bloodlines.md 2장 · C-128): 영주 HP 50% 이하 +10%, 30% 이하 +20%. 피해를 계산할 때마다 판정
func thirst_bonus(unit: BattleUnit) -> float:
	if not unit.data.is_lord:
		return 0.0
	var ratio: float = unit.hp_ratio()
	var extra: float = rules.edict_blood6_thirst if int(edicts.get("tag_blood", 0)) >= 6 else 0.0  # 피 태그 6장 「피의 군주」
	if ratio <= rules.thirst_ratio_2 + thirst_shift:
		return rules.thirst_bonus_2 + extra
	if ratio <= rules.thirst_ratio_1 + thirst_shift:
		return rules.thirst_bonus_1 + extra
	return 0.0


static func _sec_text(sec: float) -> String:
	return str(roundi(sec)) if is_equal_approx(sec, roundf(sec)) else "%.1f" % sec


func get_skill_targets(actor: BattleUnit, skill: SkillData) -> Array[BattleUnit]:
	match skill.target:
		BattleTypes.Target.ENEMY_ONE, BattleTypes.Target.ENEMY_ALL:
			var foes: Array[BattleUnit] = foes_of(actor)
			if skill.has_effect(BattleTypes.Effect.CHARM):
				foes = _filter(foes, func(u: BattleUnit) -> bool: return not u.data.is_boss)
			if skill.target == BattleTypes.Target.ENEMY_ONE and skill.reach == BattleTypes.Reach.MELEE:
				var front: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.is_front())
				if not front.is_empty():
					foes = front
			if skill.target == BattleTypes.Target.ENEMY_ONE:
				# 도발: 노릴 수 있는 적 중에 도발한 캐릭터가 있으면 그 캐릭터만
				var taunting: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.TAUNT))
				if not taunting.is_empty():
					return taunting
			return foes
		BattleTypes.Target.ALLY_ONE:
			var allies: Array[BattleUnit] = allies_of(actor)
			# 수호 · 즉시 행동 · 카드 재사용 줄이기는 다른 아군에게만
			if skill.has_effect(BattleTypes.Effect.COVER) or skill.has_effect(BattleTypes.Effect.HASTE) or skill.has_effect(BattleTypes.Effect.CARD_CUT):
				allies.erase(actor)
			return allies
		BattleTypes.Target.ALLY_ALL:
			return allies_of(actor)
		_:
			var self_only: Array[BattleUnit] = [actor]
			return self_only


## 반격 패시브 (C-051 4-2): 볼크 · 가렛 · 루, 앞줄에 있을 때 늘 켜져 있다
func has_counter(unit: BattleUnit) -> bool:
	return rules.counter_jobs.has(unit.data.job) and unit.is_front() and unit.is_active() and not _opt(unit, "battle_start_def_5_no_counter")


# ── 영주 (C-051 3장) ──────────────────────────────────

## 영주 카드 = 장착한 스킬 (장착 4)
func get_cards() -> Array[SkillData]:
	if true_form_left > 0.0:  # 본모습 (C-128): 카드 4장이 본모습 카드로
		return true_form_cards()
	var lord: BattleUnit = get_lord()
	var list: Array[SkillData] = []
	if lord != null:
		list = lord.get_skills()
	return list


# ── 갈증 게이지 · 본모습 (C-128) ──────────────────────

func true_form_cards() -> Array[SkillData]:
	if _true_form_cards.is_empty():
		for id in rules.true_form_cards:
			var path: String = "res://data/skills/%s.tres" % id
			if ResourceLoader.exists(path):
				_true_form_cards.append(load(path))
	return _true_form_cards


## 갈증 게이지 가득 = 영주 최대 HP × thirst_gauge_ratio
func thirst_max() -> float:
	var lord: BattleUnit = get_lord()
	return maxf((lord.data.max_hp if lord != null else 100) * rules.thirst_gauge_ratio, 1.0)


func thirst_ratio() -> float:
	return clampf(thirst_gauge / thirst_max(), 0.0, 1.0)


func _fill_thirst(amount: float) -> void:
	if amount <= 0.0 or true_form_left > 0.0:
		return
	var was_full: bool = thirst_gauge >= thirst_max()
	thirst_gauge = minf(thirst_gauge + amount, thirst_max())
	if not was_full and thirst_gauge >= thirst_max():
		message.emit("갈증이 차올랐다 — [6] 본모습")


## 본모습을 못 쓰는 이유 ("" = 됨): 게이지 가득일 때 · 한 번에 하나
func true_form_block_reason() -> String:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active() or is_over():
		return "쓰러짐"
	if true_form_left > 0.0:
		return "본모습 중"
	if thirst_gauge < thirst_max() - 0.001:
		return "갈증 %d%%" % floori(thirst_ratio() * 100)
	if true_form_cards().is_empty():
		return "본모습 카드 없음"
	return ""


## 본모습 (6번 키): 8초 동안 카드 4장이 본모습 카드로. 게이지 0. 끝나면 그 전투 HP 비용 ×2. [자동]은 안 씀. 썼으면 true
func use_true_form() -> bool:
	if true_form_block_reason() != "":
		return false
	thirst_gauge = 0.0
	true_form_left = rules.true_form_seconds
	var lord: BattleUnit = get_lord()
	for card in true_form_cards():
		lord.cooldowns.erase(card)
	message.emit("본모습! %s초 동안 피의 짐승이 된다" % _sec(rules.true_form_seconds))
	true_form_changed.emit(true)
	changed.emit()
	return true


## 이 카드를 지금 못 누르는 이유. 누를 수 있으면 ""
func card_block_reason(skill: SkillData) -> String:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active():
		return "쓰러짐"
	if is_over() or wave_break_left > 0.0 and skill.deals_damage():
		return "대상 없음"
	if lord.has_status(BattleTypes.Status.STUN):
		return "기절"
	var reason: String = skill_block_reason(lord, skill)
	if reason == "" and turn_stop and not auto_lord and not awaiting_lord:
		return NOT_YOUR_TURN  # 영주 차례 멈춤 (C-164): 카드는 영주 차례에만
	return reason


## 카드 재사용이 얼마나 찼나 (0~1, 1이면 빛남)
func card_ready_ratio(skill: SkillData) -> float:
	var lord: BattleUnit = get_lord()
	var total: float = skill_cooldown(lord, skill)
	if lord == null or total <= 0.0:
		return 1.0
	return clampf(1.0 - lord.cooldowns.get(skill, 0.0) / total, 0.0, 1.0)


# ── 피의 기억 (C-126) ─────────────────────────────────

## 지금 기억 칸의 카드 (싸우다 얻은 것이 먼저). 없으면 null
func memory_slot() -> SkillData:
	return memory_swap if memory_swap != null else memory_card


## 기억 칸을 못 누르는 이유 ("" = 됨). 한 전투에 한 번
func memory_block_reason() -> String:
	var card: SkillData = memory_slot()
	if card == null:
		return "기억 없음"
	if memory_used:
		return "이번 전투엔 이미 씀"
	return card_block_reason(card)


## 기억 칸을 씀 (5번 키). [자동]은 쓰지 않음. 썼으면 true
func use_memory(target: BattleUnit = null) -> bool:
	if memory_block_reason() != "":
		return false
	var card: SkillData = memory_slot()
	if not use_card(card, target):
		return false
	memory_used = true
	message.emit("피의 기억: 「%s」" % card.display_name)
	changed.emit()
	return true


## 그 적 종류의 기억을 얻음: 피가 없는 적 · 이미 얻음 · 보스 (밤에 한 번) 빼고. 카드가 있으면 그 전투 동안 기억 칸을 바꿔 낌
func _gain_memory(victim: BattleUnit) -> void:
	var id: String = victim.data.id
	if victim.team != BattleUnit.Team.ENEMY or victim.data.memory_skill == "none" or memories_gained.has(id):
		return
	if victim.data.is_boss and not memory_boss_ok:
		return
	memories_gained.append(id)
	if victim.data.is_boss:
		memory_boss_ok = false
	var text: String = "피의 기억: %s의 피가 기억을 남겼다" % victim.data.display_name
	var path: String = "res://data/skills/%s.tres" % victim.data.memory_skill
	if victim.data.memory_skill != "" and ResourceLoader.exists(path):
		var card: SkillData = load(path)
		if memory_slot() == null or memory_slot().id != card.id:
			memory_swap = card
			text += " — 이 전투 동안 기억 칸: 「%s」 [5]" % card.display_name
	message.emit(text)
	memory_gained.emit(id)
	changed.emit()


## 카드를 누름: 바로 나감 (C-051 3-1). 대상이 필요한데 안 줬으면 표적 → HP가 가장 적은 적. 썼으면 true
func use_card(skill: SkillData, target: BattleUnit = null) -> bool:
	if card_block_reason(skill) != "":
		return false
	var lord: BattleUnit = get_lord()
	var targets: Array[BattleUnit] = get_skill_targets(lord, skill)
	if _needs_target(skill) and (target == null or not targets.has(target)):
		target = _lord_pick_target(targets)
	if _needs_target(skill) and target == null:
		return false
	card_used.emit(lord, skill.id)
	if reveals(skill):  # 목격자 (C-127): 흡혈 · 원거리 · 기억 카드 = 본색
		_expose()
	_card_in_use = true
	use_skill(lord, skill, target)
	_card_in_use = false
	if skill.id.begins_with("blood_surge"):  # 혈액 역류 (C-128): 갈증 게이지도 채움
		_fill_thirst(thirst_max() * rules.thirst_surge_ratio)
	if skill.deals_damage() and lord.armor_charge > 0.0:  # 피의 갑옷이 모은 위력은 피해 카드 한 장에 다 씀 (C-125)
		lord.armor_charge = 0.0
	lord.acted_at = time
	if skill.weight > 0:
		lord.beat_timer = lord.data.beat * skill.weight  # 다음 기본 공격 (영주 차례)이 늦어짐
		awaiting_lord = false  # 영주 차례 끝 (C-164). 무게 0 카드 (광란)는 차례 그대로
	return true


## 표적 (C-051 3-2 · C-156): 언제든. 같은 적을 다시 고르면 끔
func set_focus(target: BattleUnit) -> void:
	if target == null or target == focus_target or not target.is_active():
		focus_target = null
		message.emit("표적 끔")
	else:
		focus_target = target
		message.emit("표적: %s" % target.get_display_name())
	changed.emit()


# ── 동료 지휘 (C-156): 전체 명령 · 개인 성향 · 지명 ──────

## 전체 명령: 몰아쳐라 (공격) · 지켜라 (보호) · 끊어라 (끊기). 같은 명령 다시 · -1 = 풀기 (개인 성향으로).
## 언제든 (일시정지 중에도), 재사용 없음. 새 명령은 그 전투에서 따로 바꾼 개인 성향도 덮음
func set_command(stance: int) -> bool:
	if not command_open:
		return false
	if stance == command or not BattleTypes.COMMAND_NAMES.has(stance):
		stance = -1
	command = stance
	for unit in units:
		unit.stance_override = false
	if stance >= 0:
		message.emit("전체 명령: %s" % BattleTypes.COMMAND_NAMES[stance])
	else:
		message.emit("전체 명령 풀기 — 동료마다 개인 성향")
	changed.emit()
	return true


## 동료 한 명의 개인 성향을 바꿈. 전체 명령 중이면 그 동료만 그 전투 동안 개인 성향을 씀
func set_unit_stance(unit: BattleUnit, stance: BattleTypes.Stance) -> void:
	unit.stance = stance
	unit.stance_override = command >= 0
	changed.emit()


## 지금 이 동료가 따르는 성향: 따로 바꾼 동료 → 개인, 아니면 전체 명령, 없으면 개인
func effective_stance(unit: BattleUnit) -> BattleTypes.Stance:
	if command < 0 or unit.stance_override or unit.data.is_lord or unit.team != BattleUnit.Team.PLAYER:
		return unit.stance
	return command as BattleTypes.Stance


## 이 동료가 전체 명령을 따르는 중인가 (화면: 발밑 한 줄 금색)
func follows_command(unit: BattleUnit) -> bool:
	return command >= 0 and not unit.stance_override and not unit.data.is_lord and unit.team == BattleUnit.Team.PLAYER


## 끊는 스킬 (「끊기」 성향이 예고 · 도망 바를 띄운 적에게 아껴 두는 것): 기절 · 다음 행동 늦추기 · 예고 늦추기 ·
## 켜지는 조건 enemy_casting · enemy_fleeing
func is_interrupt_skill(skill: SkillData) -> bool:
	return skill.has_effect(BattleTypes.Effect.STUN) or skill.has_effect(BattleTypes.Effect.DELAY) \
		or skill.has_effect(BattleTypes.Effect.CAST_DELAY) \
		or skill.ai_condition == BattleTypes.AiCondition.ENEMY_CASTING or skill.ai_condition == BattleTypes.AiCondition.ENEMY_FLEEING


## 예고 바 · 도망 바를 띄운 적 (「끊기」가 먼저 노림, C-127 목격자 도망 포함)
func _pressing_foes(actor: BattleUnit) -> Array[BattleUnit]:
	return _filter(foes_of(actor), func(u: BattleUnit) -> bool: return u.is_casting() or u.flee_left > 0.0)


## 바가 가장 빨리 끝나는 적 (예고 남은 초 · 도망 남은 초)
func _soonest(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	var best_left: float = INF
	for u in _by_slot(list):
		var left: float = u.cast_left if u.is_casting() else u.flee_left
		if left < best_left:
			best = u
			best_left = left
	return best


## 지명을 못 하는 이유 (화면: 버튼 · 목록). 할 수 있으면 ""
func appoint_block_reason(unit: BattleUnit = null) -> String:
	if not appoint_open:
		return "잠김"
	if is_over():
		return "전투 끝"
	if appoint_left > 0.0:
		return "%.1f초" % appoint_left
	if unit == null:
		return ""
	if unit.team != BattleUnit.Team.PLAYER or unit.data.is_lord or not unit.is_active():
		return "동료만"
	if unit.has_status(BattleTypes.Status.STUN):
		return "기절"
	if unit.has_status(BattleTypes.Status.CHARM):
		return "매혹"
	if unit.is_casting():
		return "예고 중"
	return ""


## 지명 목록에서 이 스킬을 못 고르는 이유 (대기 · 줄 · 대상, 켜지는 조건은 무시). 고를 수 있으면 ""
func appoint_skill_block(unit: BattleUnit, skill: SkillData) -> String:
	if not unit.get_skills().has(skill):
		return "칸에 없음"
	return skill_block_reason(unit, skill)


## 지명 (C-156): 그 동료 박자 시계 0 + 다음 행동을 이 스킬 · 대상으로 고정. 재사용은 동료 전체가 같이 (rules.appoint_cooldown)
func appoint(unit: BattleUnit, skill: SkillData, target: BattleUnit = null) -> bool:
	if appoint_block_reason(unit) != "" or appoint_skill_block(unit, skill) != "":
		return false
	if _needs_target(skill) and (target == null or not get_skill_targets(unit, skill).has(target)):
		target = null  # 대상을 안 골랐으면 그 스킬의 보통 대상 (쏠 때 고름)
	unit.forced = {"skill": skill, "target": target}
	unit.beat_timer = 0.0
	appoint_left = rules.appoint_cooldown
	var who: String = (" → " + target.get_display_name()) if target != null else ""
	message.emit("지명: %s — %s%s" % [unit.get_display_name(), skill.display_name, who])
	appointed.emit(unit, skill.id)
	changed.emit()
	return true


## 지명된 행동 (다음 행동 한 번). 대상이 그새 쓰러졌으면 같은 스킬의 보통 대상, 스킬을 못 쓰게 됐으면 평소대로
func _forced_action(unit: BattleUnit) -> Dictionary:
	var skill: SkillData = unit.forced.get("skill")
	var target: BattleUnit = unit.forced.get("target")
	unit.forced = {}
	if skill == null or not can_use_skill(unit, skill):
		return _companion_choose(unit)
	var targets: Array[BattleUnit] = get_skill_targets(unit, skill)
	match skill.target:
		BattleTypes.Target.SELF, BattleTypes.Target.ALLY_ALL, BattleTypes.Target.ENEMY_ALL:
			return {"skill": skill, "target": unit}
		BattleTypes.Target.ALLY_ONE:
			if target == null or not targets.has(target):
				target = _companion_ally_target(unit, skill, targets)
			if target == null:
				target = _most_hurt(targets)
		_:
			if target == null or not targets.has(target):
				target = _companion_pick_target(unit, targets)
	return {"skill": skill, "target": target}


## 제압할 수 있는 적: 인간형이고 HP가 20% 이하 (손 아이콘)
func get_subdue_targets() -> Array[BattleUnit]:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active():
		return []
	return _filter(foes_of(lord), _is_subduable)


func _is_subduable(u: BattleUnit) -> bool:
	var limit: float = rules.witness_subdue_hp if u.witness_flee and u.flee_left > 0.0 else rules.subdue_hp_ratio  # 달아나는 목격자는 HP 30%↓부터 (C-127)
	return u.team == BattleUnit.Team.ENEMY and u.data.humanoid and u.hp_ratio() <= limit


# ── 목격자 (C-127) ────────────────────────────────────

## 사람 적 중 witness_count명에게 👁 (보스 빼고). 전투 시작 때 (사냥 접근이 있으면 그 전에, 한 번만)
func place_witnesses() -> void:
	if _witnesses_placed:
		return
	_witnesses_placed = true
	if witness_count <= 0:
		return
	var foes: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	var humans: Array[BattleUnit] = _filter(foes, func(u: BattleUnit) -> bool: return u.data.humanoid and not u.data.is_boss)
	var placed: int = 0
	while placed < witness_count and not humans.is_empty():
		var u: BattleUnit = humans.pop_at(rng.randi_range(0, humans.size() - 1))
		u.witness = 1
		placed += 1
	if placed > 0:
		message.emit("👁 목격자 %d명 — 흡혈 · 원거리 · 기억 카드를 쓰면 정체를 들킨다" % placed)


## 이 영주 카드가 본색을 드러내나: 흡혈 카드 · 원거리 카드 · 기억 카드
func reveals(skill: SkillData) -> bool:
	return skill != null and (skill.has_effect(BattleTypes.Effect.DRAIN) or skill.reach == BattleTypes.Reach.RANGED or skill.id.begins_with("mem_"))


## 살아 있는 👁 → 🔴. 처음 들킨 순간 아군이 목격자를 먼저 노림
func _expose() -> void:
	var seen: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.witness == 1)
	if seen.is_empty():
		return
	for u in seen:
		u.witness = 2
	exposed = true
	message.emit("목격자가 봤다! 도망치기 전에 막아라 (%d명)" % seen.size())
	witness_exposed.emit(seen)


## 🔴 목격자 (달아나는 쪽 먼저). 없으면 []
func _witness_targets(targets: Array[BattleUnit]) -> Array[BattleUnit]:
	var red: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.witness == 2)
	var running: Array[BattleUnit] = _filter(red, func(u: BattleUnit) -> bool: return u.flee_left > 0.0)
	return running if not running.is_empty() else red


## 늦추기 카드 (피의 사슬 등)가 달아나는 목격자에게: 도망 바 +초
func _slow_flee(skill: SkillData, unit: BattleUnit) -> void:
	if unit == null or not unit.witness_flee or unit.flee_left <= 0.0:
		return
	if skill.has_effect(BattleTypes.Effect.DELAY) or skill.has_effect(BattleTypes.Effect.CAST_DELAY):
		unit.flee_left += rules.witness_slow_seconds
		unit.flee_total += rules.witness_slow_seconds
		message.emit("%s의 도망이 늦어진다 (+%d초)" % [unit.get_display_name(), roundi(rules.witness_slow_seconds)])


## 사냥 접근의 몰래 물기 (C-165): 전투 시작 전에. 적이 2명 이상이면 그 적은 빠짐 —
## "subdue" = 제압 (포로, 전리품 없음, 인간형만) · "drain" = 흡혈 (쓰러뜨림: 전리품 · 피 · 경험치는 보통 처치와 같음 + 영주 최대 HP 회복 + 처치 회복,
## 피의 기억 마신 양 = 그 적 최대 HP · 갈증 게이지 = 회복량). 👁 목격자면 목격자 수 −1.
## 적이 1명뿐이면 빠지지 않고 HP 비율 + 기절 (전투가 사라지지 않게). 물었으면 true
func apply_bite(target: BattleUnit, mode: String) -> bool:
	var lord: BattleUnit = get_lord()
	if target == null or target.team != BattleUnit.Team.ENEMY or not target.is_active() or lord == null or not lord.is_active():
		return false
	var foes: Array[BattleUnit] = _active_where(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY)
	if foes.size() <= 1:
		target.hp = maxi(roundi(target.data.max_hp * rules.stalk_single_hp), 1)
		_add_status(target, BattleTypes.Status.STUN, SkillEffect.make(BattleTypes.Effect.STUN, 0, rules.stalk_single_stun))
		message.emit("몰래 물었다! %s 비틀거린다 (HP %d%% · 기절 %s초)" % [BattleTypes.josa(target.get_display_name(), "이", "가"), roundi(rules.stalk_single_hp * 100), _sec_text(rules.stalk_single_stun)])
		changed.emit()
		return true
	if target.witness > 0:
		target.witness = 0
		witness_count = maxi(witness_count - 1, 0)
	if mode == "subdue" and target.data.humanoid:
		target.subdued = true
		target.leave_field()
		message.emit("몰래 덮쳐 %s 제압했다 (포로)" % BattleTypes.josa(target.get_display_name(), "을", "를"))
		changed.emit()
		return true
	target.hp = 0
	_lord_drank[target] = target.data.max_hp  # 피의 기억 (C-126): 그 적 최대 HP만큼 마신 것으로
	_gain_memory(target)
	var before: int = lord.hp
	_heal_note(lord, floori(lord.data.max_hp * rules.stalk_bite_heal), "몰래 물기")
	_knock_out(target)
	_on_kill(lord, lord.data.basic_attack)
	if lord.hp > before:
		drained.emit(lord, lord.hp - before)
		_fill_thirst(lord.hp - before)  # 갈증 게이지 (C-128): 물기 회복량만큼
	message.emit("어둠 속에서 %s 물었다." % BattleTypes.josa(target.get_display_name(), "을", "를"))
	changed.emit()
	return true


## 제압 (재사용 없음). 제압한 적은 포로 (전리품 없음, dungeon.md 1장)
func subdue(target: BattleUnit) -> bool:
	if not get_subdue_targets().has(target):
		return false
	target.subdued = true
	target.leave_field()
	if focus_target == target:
		focus_target = null
	message.emit("%s 제압! (전투 후 설득할 수 있다)" % BattleTypes.josa(target.get_display_name(), "을", "를"))
	changed.emit()
	return true


func item_block_reason(item: ItemData) -> String:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active():
		return "쓰러짐"
	if item_counts.get(item, 0) <= 0:
		return "없음"
	if not item.battle_ready:
		return "전투에서 못 씀"
	if item_cd > 0.0001:
		return "%.1f초" % item_cd
	return ""


func get_item_targets(item: ItemData) -> Array[BattleUnit]:
	var lord: BattleUnit = get_lord()
	if item.self_only:
		var self_only: Array[BattleUnit] = [lord]
		return self_only
	return allies_of(lord)


## 아이템 (영주만, 아이템끼리 재사용 5초). target이 없으면 가장 다친 아군. 썼으면 true
func use_item(item: ItemData, target: BattleUnit = null) -> bool:
	if item_block_reason(item) != "":
		return false
	var lord: BattleUnit = get_lord()
	var targets: Array[BattleUnit] = get_item_targets(item)
	if target == null or not targets.has(target):
		target = _most_hurt(targets)
	item_counts[item] -= 1
	item_cd = rules.item_cooldown
	var parts: PackedStringArray = []
	if item.heal > 0:
		parts.append("HP +%d" % _heal(target, item.heal))
	if item.heal_hp_pct > 0:
		parts.append("HP +%d" % _heal(target, floori(target.data.max_hp * item.heal_hp_pct / 100.0)))
	if item.silver_guard_pct > 0:
		silver_guard_pct = maxi(silver_guard_pct, item.silver_guard_pct)
		parts.append("교회에게 받는 피해 −%d%%" % item.silver_guard_pct)
	message.emit("%s: %s 사용 → %s %s" % [lord.get_display_name(), item.display_name, target.get_display_name(), ", ".join(parts)])
	changed.emit()
	return true


# ── 스킬 실행 ─────────────────────────────────────────

## 비용 · 재사용을 치르고 스킬을 쓴다 (영주 카드 · 동료 · 적 작은 스킬)
func use_skill(actor: BattleUnit, skill: SkillData, target: BattleUnit = null) -> void:
	_pay_cost(actor, skill)
	if not skill.is_basic_attack:
		message.emit("%s의 「%s」!" % [actor.get_display_name(), skill.display_name])
	_perform(actor, skill, target)
	# 재사용은 효과 뒤에 (광란이 자기 자신은 0으로 만들지 않게)
	var wait: float = skill_cooldown(actor, skill)
	if wait > 0.0:
		actor.cooldowns[skill] = wait
	changed.emit()


## 스킬 효과만 (비용 · 재사용 없이)
func _perform(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	if target != null and target.team != actor.team:
		actor.last_target = target
	match skill.target:
		BattleTypes.Target.ENEMY_ONE:
			if target == null:
				return
			if skill.deals_damage():
				var multi: SkillEffect = skill.get_effect(BattleTypes.Effect.MULTI_HIT)
				var hits: int = maxi(multi.value, 1) if multi != null else 1
				for i in hits:
					if not target.is_active() or not actor.is_active():
						break
					_hit(actor, skill, target)
			else:
				_apply_effects(actor, skill, target)
		BattleTypes.Target.ENEMY_ALL:
			for foe in foes_of(actor):
				if not actor.is_active():
					break  # 반격에 쓰러졌다
				_hit(actor, skill, foe)
		BattleTypes.Target.ALLY_ONE:
			if target != null:
				_apply_effects(actor, skill, target)
		BattleTypes.Target.SELF:
			_apply_effects(actor, skill, actor)
		BattleTypes.Target.ALLY_ALL:
			for ally in allies_of(actor):
				_apply_effects(actor, skill, ally)
	# 공격 스킬에 붙은 버프(도발·공격↑ 등)는 쓴 사람에게
	if skill.deals_damage() and actor.is_active():
		for e in skill.effects:
			if SELF_EFFECTS.has(e.effect) and rng.randf() < e.chance:
				_apply_effect(actor, e, actor)


# ── 적 AI (enemies.md 4장) ────────────────────────────

## 적이 지금 할 행동 하나를 고른다. {skill, target} — skill이 null이면 웅크림. 할 게 없으면 {}
func _ai_choose(actor: BattleUnit) -> Dictionary:
	# 도망 AI (도적 회계): 싸우지 않고 웅크림만 반복. 실제로 빠지는 건 패시브 줄행랑
	if actor.data.ai == BattleTypes.Ai.FLEE:
		return {"skill": null, "target": actor}
	# 인간형은 HP 30% 이하면 웅크림과 공격을 번갈아
	if actor.data.humanoid and actor.hp_ratio() <= rules.ai_defend_hp_ratio and not actor.crouched_last:
		return {"skill": null, "target": actor}
	# 1. 쓸 수 있는 스킬 먼저 (부르기 → 피해 없는 스킬 → 배율 높은 공격)
	for skill in _ai_skill_order(actor):
		var target: BattleUnit = _ai_skill_target(actor, skill)
		if target != null:
			return {"skill": skill, "target": target}
	# 2. 기본 공격
	var basic: SkillData = actor.data.basic_attack
	if can_use_skill(actor, basic):
		return {"skill": basic, "target": _ai_pick_target(actor, actor.data.ai, get_skill_targets(actor, basic), basic)}
	return {}


## 스킬을 고르는 순서: 부르기 → 피해 없는 스킬(회복·디버프) → 센 공격
func _ai_skill_order(actor: BattleUnit) -> Array[SkillData]:
	var list: Array[SkillData] = []
	for skill in actor.get_skills():
		if can_use_skill(actor, skill):
			list.append(skill)
	list.sort_custom(func(a: SkillData, b: SkillData) -> bool: return _ai_skill_rank(a) > _ai_skill_rank(b))
	return list


func _ai_skill_rank(skill: SkillData) -> float:
	if skill.has_effect(BattleTypes.Effect.SUMMON):
		return 100.0
	if not skill.deals_damage():
		return 50.0
	return skill.power * maxi(skill.get_effect(BattleTypes.Effect.MULTI_HIT).value if skill.has_effect(BattleTypes.Effect.MULTI_HIT) else 1, 1)


## 이 스킬을 지금 쓸 대상. 쓸 이유가 없으면 null (자신 대상은 자신)
func _ai_skill_target(actor: BattleUnit, skill: SkillData) -> BattleUnit:
	var targets: Array[BattleUnit] = get_skill_targets(actor, skill)
	if skill.has_effect(BattleTypes.Effect.SUMMON):
		return actor if _can_summon(actor, skill.get_effect(BattleTypes.Effect.SUMMON)) else null
	if skill.has_effect(BattleTypes.Effect.HEAL):
		var hurt: BattleUnit = _most_hurt(targets)
		return hurt if hurt != null and hurt.hp_ratio() < rules.ai_heal_hp_ratio else null
	if skill.target == BattleTypes.Target.SELF or skill.target == BattleTypes.Target.ALLY_ALL or skill.target == BattleTypes.Target.ENEMY_ALL:
		return actor
	if not skill.deals_damage():
		# 디버프는 한 명씩: 이미 걸린 대상이 있으면 안 쓰고 그 대상을 친다 (사냥감 표시 → 그 대상을 먼저, enemies.md 3-1)
		if targets.any(func(u: BattleUnit) -> bool: return _has_all_statuses(u, skill)):
			return null
		var fresh: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not _has_all_statuses(u, skill))
		return _ai_pick_target(actor, actor.data.ai, fresh, skill)
	return _ai_pick_target(actor, actor.data.ai, targets, skill)


func _is_debuff(skill: SkillData) -> bool:
	return skill.effects.any(func(e: SkillEffect) -> bool: return HIT_STATUSES.has(e.effect))


func _has_all_statuses(unit: BattleUnit, skill: SkillData) -> bool:
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and not unit.has_status(HIT_STATUSES[e.effect]):
			return false
	return true


## AI id대로 대상 고르기 (enemies.md 4장). 취약(사냥감 표시)이 걸린 대상이 있으면 그쪽을 먼저 노린다
func _ai_pick_target(actor: BattleUnit, ai: BattleTypes.Ai, targets: Array[BattleUnit], skill: SkillData) -> BattleUnit:
	if targets.is_empty():
		return null
	# 뒷줄 노림 (C-098 1~3일 늑대): 앞줄을 뛰어넘어 뒷줄을 문다 (도발이 있으면 안 함)
	if back_bite_chance > 0.0 and actor.team == BattleUnit.Team.ENEMY and back_bite_enemies.has(actor.data.id) and not actor.has_status(BattleTypes.Status.CHARM) \
			and skill.deals_damage() and skill.target == BattleTypes.Target.ENEMY_ONE \
			and not targets.any(func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.TAUNT)):
		var back_row: Array[BattleUnit] = _filter(foes_of(actor), func(u: BattleUnit) -> bool: return not u.is_front())
		if not back_row.is_empty() and rng.randf() < back_bite_chance:
			return _pick(back_row)
	# 인간형은 근접 공격 대상에서 반격 패시브가 있는 앞줄 아군을 뺀다 (다른 대상이 있을 때)
	if actor.data.humanoid and skill.reach == BattleTypes.Reach.MELEE:
		var safe: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not has_counter(u))
		if not safe.is_empty():
			targets = safe
	# 취약을 거는 스킬이 있는 적(사냥감 표시)만, 표시한 대상을 먼저 노린다
	var marks: bool = actor.get_skills().any(func(s: SkillData) -> bool: return s.has_effect(BattleTypes.Effect.VULNERABLE))
	if skill.deals_damage() and marks:
		var marked: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.has_status(BattleTypes.Status.VULNERABLE))
		if not marked.is_empty():
			targets = marked
	match ai:
		BattleTypes.Ai.WEAKEST:
			return _most_hurt(targets)
		BattleTypes.Ai.FRONT:
			var front: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_front())
			if not front.is_empty():
				return _pick(front)
		BattleTypes.Ai.BACK:
			var back: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return not u.is_front())
			if not back.is_empty():
				return _pick(back)
		BattleTypes.Ai.LORD_FIRST:
			for unit in targets:
				if unit.data.is_lord:
					return unit
		BattleTypes.Ai.COUNTER_HUNTER:
			var countering: Array[BattleUnit] = _filter(targets, has_counter)
			if not countering.is_empty():
				return _pick(countering)
	return _pick(targets)


# ── 예고 바 (C-051 5장) ───────────────────────────────

## 예고 바 대상 이름 ("아군 전체" · "" = 자신)
func cast_target_text(enemy: BattleUnit) -> String:
	if enemy.cast_skill == null:
		return ""
	if enemy.cast_skill.target == BattleTypes.Target.ENEMY_ALL:
		return "아군 전체"
	if enemy.cast_target != null and enemy.cast_target != enemy:
		return enemy.cast_target.get_display_name()
	return ""


## 이 적의 예고 바가 이 아군을 노리는가 (전체 공격 포함)
func casts_at(enemy: BattleUnit, ally: BattleUnit) -> bool:
	if not enemy.is_casting() or not enemy.cast_skill.deals_damage():
		return false
	return enemy.cast_skill.target == BattleTypes.Target.ENEMY_ALL or enemy.cast_target == ally


## 영주를 노리는 예고 바가 있는가 (영주 초상화가 붉게 깜빡임 · lord_targeted 조건)
func lord_targeted() -> bool:
	var lord: BattleUnit = get_lord()
	if lord == null:
		return false
	return _active_where(func(u: BattleUnit) -> bool: return u.team != lord.team).any(func(u: BattleUnit) -> bool: return casts_at(u, lord))


## 이 아군을 노리는 적 수 (화면 · 방어↑ 대상): 예고 바 + 방금 그 아군을 친 적
func get_threat_count(ally: BattleUnit) -> int:
	var count: int = 0
	for enemy in _active_where(func(u: BattleUnit) -> bool: return u.team != ally.team):
		if casts_at(enemy, ally) or (not enemy.is_casting() and enemy.last_target == ally):
			count += 1
	return count


## 줄행랑처럼 "HP N% 이하면 도망" 패시브의 조건이 맞았나 (「도망칠 셈이다!」 바를 띄움)
func will_flee(unit: BattleUnit) -> bool:
	if unit.flee_left > 0.0:
		return true
	for p in unit.get_passives():
		if p.trigger == BattleTypes.Trigger.HP_BELOW and p.has_effect(BattleTypes.Effect.FLEE_SELF) and _passive_active(unit, p):
			return true
	return false


# ── 동료 자동 · 영주 [자동] (C-051 3-3 · 4-2) ───────────

## 동료 한 명의 행동 고르기: ① 보호 성향 HP 40% 이하 → 웅크림 ② 대기가 끝났고 조건이 맞는 첫 스킬 ③ 기본 공격
func _companion_choose(actor: BattleUnit) -> Dictionary:
	if effective_stance(actor) == BattleTypes.Stance.PROTECT and actor.hp_ratio() <= rules.protect_defend_hp_ratio and not actor.crouched_last:
		return {"skill": null, "target": actor}
	if _opt(actor, "h_calm") and foes_of(actor).any(func(u: BattleUnit) -> bool: return u.is_casting()):  # 침착함 (C-121): 예고 바를 끊는 스킬이 1초 일찍 준비됨
		for skill in actor.get_skills():
			if skill.ai_condition == BattleTypes.AiCondition.ENEMY_CASTING and float(actor.cooldowns.get(skill, 0.0)) <= rules.trait_calm_sec:
				actor.cooldowns.erase(skill)
	for skill in _companion_skill_order(actor):
		if not can_use_skill(actor, skill):
			continue
		var target: BattleUnit = _companion_skill_target(actor, skill)
		if target != null:
			if _opt(actor, "h_coward") and actor.hp_ratio() <= rules.trait_coward_hp and not actor.crouched_last:  # 겁쟁이 (C-121): 스킬 대신 웅크림
				return {"skill": null, "target": actor}
			return {"skill": skill, "target": target}
	var basic: SkillData = actor.data.basic_attack
	if can_use_skill(actor, basic):
		return {"skill": basic, "target": _companion_pick_target(actor, get_skill_targets(actor, basic))}
	return {}


## 스킬 칸 순서. 공격 성향은 피해 스킬 먼저, 보호 성향은 피해 없는 스킬(수호·회복·도발·버프) 먼저,
## 끊기 (C-156)는 예고 · 도망 바를 띄운 적이 있을 때만 끊는 스킬을 먼저 (없으면 끊는 스킬은 아껴 둠)
func _companion_skill_order(actor: BattleUnit) -> Array[SkillData]:
	var stance: BattleTypes.Stance = effective_stance(actor)
	if stance == BattleTypes.Stance.INTERRUPT:
		var breakers: Array[SkillData] = []
		var rest: Array[SkillData] = []
		for skill in actor.get_skills():
			if is_interrupt_skill(skill):
				breakers.append(skill)
			else:
				rest.append(skill)
		return breakers + rest if not _pressing_foes(actor).is_empty() else rest
	var damage: Array[SkillData] = []
	var support: Array[SkillData] = []
	for skill in actor.get_skills():
		if skill.deals_damage():
			damage.append(skill)
		else:
			support.append(skill)
	match stance:
		BattleTypes.Stance.AGGRESSIVE:
			return damage + support
		BattleTypes.Stance.PROTECT:
			return support + damage
	return actor.get_skills()


## 이 스킬의 켜지는 조건이 맞으면 대상, 아니면 null (자신·전체 대상은 자신)
func _companion_skill_target(actor: BattleUnit, skill: SkillData) -> BattleUnit:
	var targets: Array[BattleUnit] = get_skill_targets(actor, skill)
	if targets.is_empty():
		return null
	var pool: Array[BattleUnit] = targets
	var pct: float = float(skill.ai_value) if skill.ai_value.is_valid_float() else 0.0
	var lord: BattleUnit = get_lord()
	match skill.ai_condition:
		BattleTypes.AiCondition.ALLY_HP_BELOW:
			var hurt: Array[BattleUnit] = _filter(allies_of(actor), func(u: BattleUnit) -> bool: return u.hp_ratio() * 100.0 <= pct)
			if hurt.is_empty():
				return null
			if skill.target == BattleTypes.Target.ALLY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return hurt.has(u))
		BattleTypes.AiCondition.LORD_HP_BELOW:
			if lord == null or not lord.is_active() or lord.hp_ratio() * 100.0 > pct:
				return null
			if skill.target == BattleTypes.Target.ALLY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return u == lord)
		BattleTypes.AiCondition.ENEMY_COUNT_FROM:
			if foes_of(actor).size() < int(pct):
				return null
		BattleTypes.AiCondition.ENEMY_HP_BELOW:
			pool = _filter(targets, func(u: BattleUnit) -> bool: return u.team != actor.team and u.hp_ratio() * 100.0 <= pct)
		BattleTypes.AiCondition.TARGET_HAS:
			var status: int = BattleTypes.STATUS_IDS.get(skill.ai_value, -1)
			pool = _filter(targets, func(u: BattleUnit) -> bool: return u.has_status(status))
		BattleTypes.AiCondition.ENEMY_CASTING:
			# 예고 바를 띄운 적을 끊으러 감 (보스는 끊기지 않지만 예고 +2초)
			var casting: Array[BattleUnit] = _filter(foes_of(actor), func(u: BattleUnit) -> bool: return u.is_casting())
			if casting.is_empty():
				return null
			if skill.target == BattleTypes.Target.ENEMY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return casting.has(u))
		BattleTypes.AiCondition.LORD_TARGETED:
			if not lord_targeted():
				return null
			if skill.target == BattleTypes.Target.ALLY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return u == lord)
		BattleTypes.AiCondition.ENEMY_FLEEING:  # 도망 바를 띄운 적 (C-127)
			var fleeing: Array[BattleUnit] = _filter(foes_of(actor), func(u: BattleUnit) -> bool: return u.flee_left > 0.0)
			if fleeing.is_empty():
				return null
			if skill.target == BattleTypes.Target.ENEMY_ONE:
				pool = _filter(targets, func(u: BattleUnit) -> bool: return fleeing.has(u))
	if pool.is_empty():
		return null
	match skill.target:
		BattleTypes.Target.SELF, BattleTypes.Target.ALLY_ALL, BattleTypes.Target.ENEMY_ALL:
			if skill.has_effect(BattleTypes.Effect.HEAL) and not allies_of(actor).any(func(u: BattleUnit) -> bool: return u.hp_ratio() < rules.ai_heal_hp_ratio):
				return null
			return actor
		BattleTypes.Target.ALLY_ONE:
			return _companion_ally_target(actor, skill, pool)
	if not skill.deals_damage() and _is_debuff(skill):
		pool = _filter(pool, func(u: BattleUnit) -> bool: return not _has_all_statuses(u, skill))
		if pool.is_empty():
			return null
	if effective_stance(actor) == BattleTypes.Stance.INTERRUPT and is_interrupt_skill(skill):  # 끊기 (C-156): 끊는 스킬은 바를 띄운 적에게만
		var pressing: Array[BattleUnit] = _pressing_foes(actor)
		pool = _filter(pool, func(u: BattleUnit) -> bool: return pressing.has(u))
		if pool.is_empty():
			return null
	return _companion_pick_target(actor, pool)


## 아군 대상 스킬: 회복은 가장 다친 아군, 수호 · 공격↑ · 카드 재사용은 영주, 즉시 행동은 박자가 가장 많이 남은 동료,
## 방어↑은 가장 노려지는 아군 (C-051 4-2)
func _companion_ally_target(actor: BattleUnit, skill: SkillData, pool: Array[BattleUnit]) -> BattleUnit:
	var lord: BattleUnit = get_lord()
	var lord_ok: bool = lord != null and pool.has(lord)
	if skill.has_effect(BattleTypes.Effect.HEAL):
		var hurt: BattleUnit = _most_hurt(pool)
		var limit: float = 1.0 if skill.ai_condition != BattleTypes.AiCondition.ALWAYS else rules.ai_heal_hp_ratio
		return hurt if hurt != null and hurt.hp_ratio() < limit else null
	if skill.has_effect(BattleTypes.Effect.CARD_CUT):
		# 행동력 대출 → 영주 카드 재사용 −4초: 기다리는 카드가 있을 때만
		if not lord_ok or not lord.cooldowns.values().any(func(left: float) -> bool: return left >= 2.0):
			return null
		return lord
	if skill.has_effect(BattleTypes.Effect.HASTE):
		var best: BattleUnit = null
		for unit in pool:
			if unit.data.is_lord or unit.haste_cd > 0.0 or unit.is_casting():
				continue
			if best == null or unit.beat_timer > best.beat_timer:
				best = unit
		return best if best != null and best.beat_timer >= 1.0 else null
	if skill.has_effect(BattleTypes.Effect.DEF_UP):
		var threatened: BattleUnit = null
		for unit in pool:
			if threatened == null or get_threat_count(unit) > get_threat_count(threatened):
				threatened = unit
		if threatened != null and get_threat_count(threatened) > 0:
			return threatened
	if lord_ok:
		return lord
	return _most_hurt(pool)


## 동료의 적 대상: (끊기면 예고 · 도망 바가 가장 빨리 끝나는 적) → 표적 → 성향. 도발은 get_skill_targets가 이미 걸렀다
func _companion_pick_target(actor: BattleUnit, targets: Array[BattleUnit]) -> BattleUnit:
	if targets.is_empty():
		return null
	var seen: Array[BattleUnit] = _witness_targets(targets)  # 들킨 뒤엔 목격자 먼저 (C-127)
	if not seen.is_empty():
		return _weakest(seen)
	var stance: BattleTypes.Stance = effective_stance(actor)
	if stance == BattleTypes.Stance.INTERRUPT:  # 끊기 (C-156): 바를 띄운 적 먼저, 없으면 표적 → 균형
		var pressing: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_casting() or u.flee_left > 0.0)
		if not pressing.is_empty():
			return _soonest(pressing)
	if focus_target != null and targets.has(focus_target):
		return focus_target
	if stance == BattleTypes.Stance.AGGRESSIVE:
		return _weakest(targets)
	var lord: BattleUnit = get_lord()
	var at_lord: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool:
		return lord != null and (casts_at(u, lord) or (not u.is_casting() and u.last_target == lord)))
	if not at_lord.is_empty():
		return _weakest(at_lord)
	var front: Array[BattleUnit] = _filter(targets, func(u: BattleUnit) -> bool: return u.is_front())
	return _weakest(front if not front.is_empty() else targets)


## 영주 기본 공격 · 카드 대상: 표적 → HP가 가장 적은 적, 같으면 앞줄
func _lord_pick_target(targets: Array[BattleUnit]) -> BattleUnit:
	if focus_target != null and targets.has(focus_target):
		return focus_target
	if auto_lord:  # [자동] 영주도 목격자 먼저 (C-127)
		var seen: Array[BattleUnit] = _witness_targets(targets)
		if not seen.is_empty():
			return _weakest(seen)
	return _weakest(targets)


## [자동] 「갈증 유지」 (C-051 3-3): 매 계산마다 카드 하나를 고를 수 있으면 씀
func _lord_auto_tick() -> void:
	var lord: BattleUnit = get_lord()
	if lord == null or not lord.is_active() or lord.has_status(BattleTypes.Status.STUN):
		return
	if not get_subdue_targets().is_empty():
		auto_lord = false
		auto_stop_reason = "제압할 수 있습니다"
		message.emit("제압할 수 있는 적이 있다 — [자동]을 끕니다")
		changed.emit()
		return
	_auto_target = null
	var choice: SkillData = lord_auto_choice()
	if choice != null:
		use_card(choice, _auto_target)


## [자동]이 지금 누를 카드 (없으면 null). 1. HP 70% 초과: 배율이 가장 높은 피해 카드 (쓴 뒤 50% 아래로 안 떨어질 때만)
## 2. 50~70%: 흡혈 카드 3. 50% 미만: HP 안 쓰는 흡혈 카드만 + 영주를 노리는 예고 바면 피의 갑옷
func lord_auto_choice() -> SkillData:
	var lord: BattleUnit = get_lord()
	var ratio: float = lord.hp_ratio()
	# 매혹은 HP를 쓰니 사람이 할 법한 때만 (밸런스 2026-12-18): 영주 HP가 넉넉할 때 (50%↑)
	var can_charm: bool = ratio >= rules.lord_auto_low_ratio
	if can_charm and not _witness_targets(foes_of(lord)).is_empty():  # 목격자 (C-127): 매혹을 먼저 (본 것을 잊게)
		for skill in get_cards():
			if skill.has_effect(BattleTypes.Effect.CHARM) and card_block_reason(skill) == "":
				return skill
	for skill in get_cards():  # 꼭두각시 (C-128): 큰 피해 예고 (무게 2↑)를 하는 적만 매혹 → 그 기술을 제 편에
		if can_charm and skill.has_effect(BattleTypes.Effect.CHARM) and card_block_reason(skill) == "":
			for u in get_skill_targets(lord, skill):
				if u.is_casting() and u.cast_skill.deals_damage() and u.cast_skill.weight >= 2 and u.charm_resist_until <= time:
					_auto_target = u
					return skill
	if ratio < rules.lord_auto_low_ratio and lord_targeted() and lord.damage_cut <= 0:
		for skill in get_cards():
			if skill.has_effect(BattleTypes.Effect.DAMAGE_CUT) and card_block_reason(skill) == "":
				return skill
	var choice: SkillData = null
	for skill in get_cards():
		if not skill.deals_damage() or card_block_reason(skill) != "":
			continue
		var cost: int = hp_cost(lord, skill) if skill.cost_type == BattleTypes.Cost.HP_PCT else 0
		var drains: bool = skill.has_effect(BattleTypes.Effect.DRAIN)
		if ratio > rules.lord_auto_high_ratio:
			if float(lord.hp - cost) / lord.data.max_hp < rules.lord_auto_low_ratio:
				continue
		elif not (drains and (ratio >= rules.lord_auto_low_ratio or cost == 0)):
			continue
		if choice == null or _ai_skill_rank(skill) > _ai_skill_rank(choice):
			choice = skill
	return choice


# ── 내부: 전투 시작 효과 ──────────────────────────────

## 칙령 「불사의 관」 (C-055): 밤에 한 번, 영주가 쓰러지면 HP N%로 일어남 (그 밤엔 RunState가 다시 안 넘김)
## 장신구 효과가 있나 (C-056, UnitData.gear_options)
func _opt(unit: BattleUnit, id: String) -> bool:
	return unit != null and unit.data.gear_options.has(id)


## 해골 반지: 한 번은 HP 1로 버팀 (C-056)
func _skull_ring(unit: BattleUnit) -> void:
	if unit.hp > 0 or bool(unit.get_meta("survived", false)) or not (_opt(unit, "survive_once") or _opt(unit, "h_undying")):
		return
	unit.hp = 1
	unit.set_meta("survived", true)
	message.emit("%s: %s (HP 1)" % [unit.get_display_name(), "해골 반지가 부서지며 버텼다!" if _opt(unit, "survive_once") else "쓰러지지 않는다! (불사)"])


## 「영지의 기도」 (C-160): 통치 저울 +50↑이면 밤에 한 번, 영주 HP가 30% 아래로 처음 떨어질 때 보호막 = 최대 HP n%
func _land_prayer(unit: BattleUnit) -> void:
	if prayer_used or not edicts.has("land_prayer") or unit == null or not unit.data.is_lord or unit.team != BattleUnit.Team.PLAYER:
		return
	if unit.hp <= 0 or unit.hp_ratio() >= rules.prayer_hp:
		return
	prayer_used = true
	unit.shield = maxi(roundi(unit.data.max_hp * float(edicts.land_prayer) / 100.0), 1)
	message.emit("영지의 기도 — 「…다들 기다리고 있어.」 (보호막 %d)" % unit.shield)
	changed.emit()


func _undying_coffin(unit: BattleUnit) -> void:
	if unit.hp > 0 or not unit.data.is_lord or coffin_used or not edicts.has("undying_coffin"):
		return
	unit.hp = maxi(floori(unit.data.max_hp * float(edicts.undying_coffin) / 100.0), 1)
	coffin_used = true
	message.emit("불사의 관이 삐걱이며 영주를 일으킨다! (HP %d)" % unit.hp)


# ── 피해·효과 ─────────────────────────────────────────

## is_counter: 반격으로 때리는 중 (수호에 막히지 않고, 반격을 다시 부르지 않는다)
func _hit(attacker: BattleUnit, skill: SkillData, target: BattleUnit, is_counter: bool = false) -> void:
	var victim: BattleUnit = target if is_counter else _cover_for(target)
	victim.hit_at = time  # 화면용 (C-094 큰 HP 바)
	var covered: bool = victim != target
	if covered:
		message.emit("%s %s 대신 막아섰다!" % [BattleTypes.josa(victim.get_display_name(), "이", "가"), target.get_display_name()])
	if victim.evade_charges > 0:
		victim.evade_charges -= 1
		message.emit("%s → %s: 회피!" % [attacker.get_display_name(), victim.get_display_name()])
		return

	var notes: PackedStringArray = []
	var element: BattleTypes.Element = skill.element
	if element != BattleTypes.Element.NONE:
		for e in _passive_effects(attacker, BattleTypes.Effect.ELEMENT, victim):
			element = BattleTypes.ELEMENT_IDS[e.param]
	var passive_drain: int = 0
	for e in _passive_effects(attacker, BattleTypes.Effect.DRAIN, victim):
		passive_drain += e.value
	var attack: float = attacker.data.attack
	for e in _passive_effects(attacker, BattleTypes.Effect.ATK_UP, victim):
		attack *= 1.0 + e.value / 100.0
	if attacker.team == BattleUnit.Team.ENEMY and enrage_bonus() > 0.0:
		attack *= 1.0 + enrage_bonus()
		notes.append("광폭화 +%d%%" % roundi(enrage_bonus() * 100))
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= rules.weaken_attack_multiplier
	if attacker.has_status(BattleTypes.Status.ATK_UP):
		attack *= 1.0 + attacker.status_value(BattleTypes.Status.ATK_UP) / 100.0
	var thirst: float = thirst_bonus(attacker)
	if thirst > 0.0:
		attack *= 1.0 + thirst
		notes.append("갈증 +%d%%" % roundi(thirst * 100))
	if attacker.team == BattleUnit.Team.PLAYER and int(defense.get("torch", 0)) > 0:  # 횃불 기둥 (C-057)
		attack *= 1.0 + (rules.torch_attack + rules.torch_attack_lv * _defense_up("torch")) * mini(int(defense.torch), rules.torch_max) * _guard_mult()
	if attacker.data.is_lord and ambush and edicts.has("shadow_back"):  # 칙령 「등 뒤의 그림자」: 기습 전투
		attack *= 1.0 + float(edicts.shadow_back) / 100.0
	if _opt(attacker, "bleed_target_damage_10") and victim.has_status(BattleTypes.Status.BLEED):  # 늑대 이빨 목걸이 (C-056)
		attack *= 1.1
	if is_counter and _opt(attacker, "counter_damage_30"):  # 금니
		attack *= 1.3
	if _opt(attacker, "h_blood_oath") and get_lord() != null and get_lord().is_active() and get_lord().hp_ratio() <= rules.trait_oath_hp:  # 피의 맹세 (C-121)
		attack *= 1.0 + rules.trait_oath_atk
		notes.append("피의 맹세")
	# ① 기본 피해 (battle.md 2장)
	var raw: float = attack * skill.power
	if attacker.data.is_lord and _card_in_use and attacker.armor_charge > 0.0:  # 피의 갑옷이 모은 위력 (C-125)
		raw *= 1.0 + attacker.armor_charge / 100.0
		notes.append("모은 피 +%d%%" % roundi(attacker.armor_charge))
	raw *= rng.randf_range(1.0 - rules.damage_variance, 1.0 + rules.damage_variance)
	var weak: bool = element != BattleTypes.Element.NONE and victim.data.weaknesses.has(element)
	if weak:
		raw *= rules.weakness_multiplier
		notes.append("약점 %s" % BattleTypes.element_name(element))
	var crit: bool = rng.randf() < rules.crit_chance + (rules.trait_vital_crit if _opt(attacker, "h_vital") else 0.0)  # 급소 (C-121)
	if crit:
		raw *= rules.crit_multiplier
		notes.append("치명타")
	# ② 방어력을 그대로 뺀다 (한 대마다). ③ 그래도 기본 피해의 20%는 들어간다
	var armor: float = defense_of(victim)
	var pierce: SkillEffect = skill.get_effect(BattleTypes.Effect.PIERCE)
	if pierce != null and armor > 0:
		armor *= 1.0 - pierce.value / 100.0
		notes.append("방어 %d%% 무시" % pierce.value)
	raw = maxf(raw - armor, raw * rules.min_damage_ratio)
	if attacker.data.is_lord and skill.is_basic_attack and cycle_pending > 0.0:  # 칙령 「피의 순환」
		raw += cycle_pending
		notes.append("피의 순환 +%d" % roundi(cycle_pending))
		cycle_pending = 0.0
	if attacker.team == BattleUnit.Team.ENEMY and not attacker.has_status(BattleTypes.Status.CHARM):
		raw *= rules.enemy_damage_mult
	var before_cut: float = raw
	# ④ 피해 감소는 뺄셈 다음에 곱으로
	if victim.team == BattleUnit.Team.PLAYER and edicts.has("benevolent_lord"):  # 칙령 「자애로운 영주」 (기분 조건은 RunState가)
		raw *= 1.0 - float(edicts.benevolent_lord) / 100.0
	if victim.crouching:
		raw *= rules.crouch_multiplier
		notes.append("웅크림")
	if victim.damage_cut > 0:
		raw *= 1.0 - victim.damage_cut / 100.0
		notes.append("피해 -%d%%" % victim.damage_cut)
	if victim.wait_guard:  # 기다리기 (C-164): 다음 차례까지. 피의 갑옷과는 곱
		raw *= 1.0 - rules.wait_damage_cut
		notes.append("기다림")
	if silver_guard_pct > 0 and victim.team == BattleUnit.Team.PLAYER and attacker.data.faction == "church":
		raw *= 1.0 - silver_guard_pct / 100.0
		notes.append("은 해독약 -%d%%" % silver_guard_pct)
	if _opt(victim, "holy_damage_cut_20") and (attacker.data.faction == "church" or element == BattleTypes.Element.SILVER):  # 낡은 묵주 (C-056)
		raw *= 0.8
	if _opt(victim, "silver_damage_cut_30") and element == BattleTypes.Element.SILVER:  # 깨진 성수병
		raw *= 0.7
		notes.append("깨진 성수병")
	if _opt(victim, "book_church") and element == BattleTypes.Element.SILVER:  # 피의 도감 교회 쪽 완성 (C-126)
		raw *= 0.7
	if _opt(attacker, "book_beast") and victim.data.faction in ["beast", "werewolf"]:  # 피의 도감 짐승 쪽 완성 (C-126): 짐승 사냥 +10%
		raw *= 1.1
	if _opt(victim, "fire_damage_cut_30") and element == BattleTypes.Element.FIRE:  # 화약 냄새 스카프
		raw *= 0.7
	if victim.has_status(BattleTypes.Status.VULNERABLE):
		var vulnerable: int = victim.status_value(BattleTypes.Status.VULNERABLE)
		raw *= 1.0 + vulnerable / 100.0
		notes.append("취약 +%d%%" % vulnerable)
	if victim.witness_flee and victim.flee_left > 0.0:  # 달아나는 목격자 (C-127): 받는 피해 +50%
		raw *= rules.witness_flee_damage
		notes.append("달아나는 등 +%d%%" % roundi((rules.witness_flee_damage - 1.0) * 100))
	var damage: int = maxi(roundi(raw), 1)
	var execute: SkillEffect = skill.get_effect(BattleTypes.Effect.EXECUTE)
	var executed: bool = execute != null and victim.data.tier == BattleTypes.Tier.NORMAL and not victim.data.is_boss and victim.hp <= victim.data.max_hp * execute.value / 100.0
	if executed:  # 송곳니 「목을 문다」 (C-125): 보통 적 HP n%↓면 마무리 + 흡혈 +
		damage = maxi(victim.hp, damage)
		notes.append("목을 문다!")
	if victim.team == BattleUnit.Team.PLAYER and victim.armor_store_max > 0 and victim.damage_cut > 0 and before_cut > raw:  # 피의 갑옷: 막은 피해를 모음 (C-125)
		victim.armor_charge = minf(victim.armor_charge + (before_cut - raw), float(victim.armor_store_max))
	var shield_before: int = victim.shield
	victim.take_damage(damage)
	if shield_before > victim.shield:
		notes.append("보호막 %d" % (shield_before - victim.shield))
	hit.emit(attacker, victim, damage, {"crit": crit, "weak": weak, "counter": is_counter, "blocked": before_cut > raw, "skill_id": skill.id, "is_card": _card_in_use and attacker.data.is_lord, "weight": skill.weight})
	_undying_coffin(victim)
	_skull_ring(victim)
	_land_prayer(victim)
	if victim.team == BattleUnit.Team.PLAYER:
		if covered:
			_stat(victim, "cover", damage)
		if before_cut > raw:
			_stat(victim, "block", roundi(before_cut - raw))

	var line: String = "%s%s → %s %d 피해" % ["반격! " if is_counter else "", attacker.get_display_name(), victim.get_display_name(), damage]
	if not notes.is_empty():
		line += " (%s)" % ", ".join(notes)
	message.emit(line)

	var drain: SkillEffect = skill.get_effect(BattleTypes.Effect.DRAIN)
	var drain_pct: int = passive_drain + (drain.value if drain != null else 0)
	if _opt(attacker, "h_vampiric"):  # 흡혈 (C-121): 준 피해 10% 회복
		drain_pct += rules.trait_vampiric_pct
	if executed:
		drain_pct += rules.execute_drain_bonus
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_10"):
		drain_pct += 10  # 혈창고 2레벨
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_15"):
		drain_pct += 15  # 장미 물약 (C-011)
	if drain_pct > 0 and attacker.data.is_lord and bonuses.has("drain_plus_20"):
		drain_pct += 20  # 흡혈 강화 약 (마녀의 집, C-016)
	if drain_pct > 0 and attacker.data.is_lord and edicts.has("sharp_fangs"):
		drain_pct += roundi(float(edicts.sharp_fangs))  # 칙령 「날카로운 송곳니」
	var lord_drink: bool = false
	if drain_pct > 0:
		var drained_hp: float = damage * drain_pct / 100.0
		var before_hp: int = attacker.hp
		_heal_note(attacker, floori(drained_hp), "흡혈")
		if attacker.hp > before_hp:
			drained.emit(attacker, attacker.hp - before_hp)
			if attacker.data.is_lord and attacker.team == BattleUnit.Team.PLAYER:  # 갈증 게이지 (C-128): 흡혈 회복 (흡혈 베기 ×2)
				_fill_thirst((attacker.hp - before_hp) * (rules.thirst_drain_slash_mult if skill.id.begins_with("drain_slash") else 1.0))
		if attacker.data.is_lord and victim.team != attacker.team and floori(drained_hp) > 0:  # 피의 기억 (C-126): 영주가 마신 양 (회복이 막혀도 셈)
			lord_drink = true
			_lord_drank[victim] = int(_lord_drank.get(victim, 0)) + floori(drained_hp)
			if int(_lord_drank[victim]) >= victim.data.max_hp * MEMORY_DRAIN_RATIO:
				_gain_memory(victim)
	if skill.has_effect(BattleTypes.Effect.DETONATE) and victim.is_active() and victim.has_status(BattleTypes.Status.BLEED):  # 피의 폭풍 (C-125): 남은 출혈을 한 번에
		var ticks: int = maxi(ceili(victim.statuses.get(BattleTypes.Status.BLEED, 0.0) / rules.bleed_interval), 1)
		var burst: int = maxi(roundi(victim.data.max_hp * rules.bleed_hp_ratio), 1) * ticks
		victim.remove_status(BattleTypes.Status.BLEED)
		victim.take_damage(burst)
		dot.emit(victim, burst, "burst")
		message.emit("%s: 남은 출혈이 터졌다! %d 피해" % [victim.get_display_name(), burst])
	_check_phase(victim)

	if not victim.is_active():
		if lord_drink:  # 흡혈로 막타 (C-126)
			_gain_memory(victim)
		_knock_out(victim)
		if victim.team != attacker.team:
			_on_kill(attacker, skill)
		return

	_apply_on_hit_status(skill, victim)
	if skill.is_basic_attack and not is_counter and _opt(attacker, "basic_boom_5"):  # 화약 주머니 (C-056): 기본 공격 5번마다 폭발
		var n: int = int(attacker.get_meta("booms", 0)) + 1
		attacker.set_meta("booms", n % 5)
		if n >= 5:
			message.emit("%s의 화약 주머니가 터진다!" % attacker.get_display_name())
			for foe in foes_of(attacker):
				if foe.is_active():
					foe.take_damage(maxi(roundi(attacker.data.attack * 0.5 * (rules.weakness_multiplier if foe.data.weaknesses.has(BattleTypes.Element.FIRE) else 1.0)), 1))
					if not foe.is_active():
						_knock_out(foe)
			if not victim.is_active():
				return

	# 반격 패시브 (C-051 4-2): 맞으면 그 적에게 바로 기본 공격 1번, 그 뒤 4초는 다시 반격 안 함. 기절 중엔 안 함
	if not is_counter and victim.team != attacker.team and victim.counter_cd <= 0.0 \
			and has_counter(victim) and attacker.is_active() and not victim.has_status(BattleTypes.Status.STUN):
		victim.counter_cd = rules.counter_cooldown
		_hit(victim, victim.data.basic_attack, attacker, true)


## 맞힌 적에게 거는 상태 효과 (효과마다 확률을 따로 굴린다)
const HIT_STATUSES: Dictionary = {
	BattleTypes.Effect.BLEED: BattleTypes.Status.BLEED,
	BattleTypes.Effect.STUN: BattleTypes.Status.STUN,
	BattleTypes.Effect.WEAKEN: BattleTypes.Status.WEAKEN,
	BattleTypes.Effect.VULNERABLE: BattleTypes.Status.VULNERABLE,
	BattleTypes.Effect.ARMOR_BREAK: BattleTypes.Status.ARMOR_BREAK,
}
## 아군·자신에게 거는 상태 효과
const BUFF_STATUSES: Dictionary = {
	BattleTypes.Effect.ATK_UP: BattleTypes.Status.ATK_UP,
	BattleTypes.Effect.DEF_UP: BattleTypes.Status.DEF_UP,
	BattleTypes.Effect.TAUNT: BattleTypes.Status.TAUNT,
	BattleTypes.Effect.REGEN: BattleTypes.Status.REGEN,
}
## 공격 스킬에 붙으면 쓴 사람에게 거는 효과
const SELF_EFFECTS: Array[BattleTypes.Effect] = [
	BattleTypes.Effect.ATK_UP, BattleTypes.Effect.DEF_UP, BattleTypes.Effect.TAUNT, BattleTypes.Effect.REGEN,
	BattleTypes.Effect.EVADE, BattleTypes.Effect.DAMAGE_CUT,
]
## 상태별 기본 지속 초 (효과에 초가 비었을 때, C-051 6장)
const DEFAULT_SECONDS: Dictionary = {
	BattleTypes.Status.BLEED: 15.0, BattleTypes.Status.STUN: 2.5, BattleTypes.Status.CHARM: 4.0,
	BattleTypes.Status.TAUNT: 5.0, BattleTypes.Status.REGEN: 15.0,
}


## 방어력 = 기본 + 방어↑ − 방어 깨기 (0 아래로는 안 내려감)
func defense_of(unit: BattleUnit) -> int:
	var passive: int = 0
	for e in _passive_effects(unit, BattleTypes.Effect.DEF_UP):
		passive += e.value
	return maxi(unit.data.defense + passive + unit.status_value(BattleTypes.Status.DEF_UP) - unit.status_value(BattleTypes.Status.ARMOR_BREAK), 0)


func _apply_on_hit_status(skill: SkillData, victim: BattleUnit) -> void:
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and rng.randf() < e.chance:
			_add_status(victim, HIT_STATUSES[e.effect], e)
		elif e.effect == BattleTypes.Effect.DELAY and rng.randf() < e.chance:
			_delay(victim, e.value)
		elif e.effect == BattleTypes.Effect.CAST_DELAY and victim.is_casting():  # 피의 사슬 (C-125): 예고 바 +n초 (보스도)
			victim.cast_left += e.value
			message.emit("%s의 예고가 %d초 늦어진다" % [victim.get_display_name(), e.value])
	_slow_flee(skill, victim)


## 다음 행동 +N박자 (C-051 6장: 피의 사슬 · 다리 쏘기 …). 예고 중이면 예고 바가 늘어남
func _delay(unit: BattleUnit, beats: int) -> void:
	var extra: float = unit.data.beat * maxi(beats, 1)
	if unit.is_casting():
		unit.cast_left += extra
	else:
		unit.beat_timer += extra
	message.emit("%s: 다음 행동 +%s초" % [unit.get_display_name(), _sec(extra)])


func _add_status(unit: BattleUnit, status: BattleTypes.Status, e: SkillEffect) -> void:
	if is_immune(unit, status):
		message.emit("%s: %s 면역" % [unit.get_display_name(), BattleTypes.STATUS_NAMES[status]])
		return
	var seconds: float = e.seconds if e.seconds > 0.0 else DEFAULT_SECONDS.get(status, 5.0)
	if status == BattleTypes.Status.BLEED and _opt(unit, "bleed_minus_5s"):  # 사제의 성수병 (C-056)
		seconds = maxf(seconds - 5.0, 1.0)
	if status == BattleTypes.Status.STUN and unit.data.is_boss:
		# 보스는 기절 대신 다음 행동 +2초, 예고 중이면 예고 바 +2초 (끊기지 않음)
		if unit.is_casting():
			unit.cast_left += rules.boss_cast_interrupt_extra
			message.emit("%s: 기절하지 않는다 — 대신 예고가 %s초 늦어짐" % [unit.get_display_name(), _sec(rules.boss_cast_interrupt_extra)])
		else:
			unit.beat_timer += rules.boss_stun_delay
			message.emit("%s: 기절하지 않는다 — 대신 다음 행동 +%s초" % [unit.get_display_name(), _sec(rules.boss_stun_delay)])
		return
	if status == BattleTypes.Status.BLEED and not unit.has_status(status):
		unit.bleed_tick = rules.bleed_interval
	if status == BattleTypes.Status.REGEN and not unit.has_status(status):
		unit.regen_tick = rules.regen_interval
	unit.add_status(status, seconds, e.value)
	status_added.emit(unit, status)
	if status == BattleTypes.Status.STUN:
		_interrupt(unit)
	var size: String = ""
	match status:
		BattleTypes.Status.VULNERABLE, BattleTypes.Status.ATK_UP, BattleTypes.Status.REGEN:
			size = " %d%%" % e.value
		BattleTypes.Status.ARMOR_BREAK, BattleTypes.Status.DEF_UP:
			size = " %d" % e.value
	message.emit("%s: %s%s (%s초)" % [unit.get_display_name(), BattleTypes.STATUS_NAMES[status], size, _sec(seconds)])


## 꼭두각시 (C-128): 예고 중 매혹된 유닛은 그 기술을 제 편에 쏨 (피해 기술만, 대상은 제 편에서 다시 고름).
## 예고가 없거나 피해 기술이 아니면 예고만 끊김 (매혹 동안은 기본 공격으로 제 편을 침)
func _puppet(unit: BattleUnit) -> void:
	if not unit.is_casting() or not unit.cast_skill.deals_damage():
		_interrupt(unit)
		return
	var skill: SkillData = unit.cast_skill
	unit.cancel_cast()
	unit.beat_timer = unit.data.beat
	var target: BattleUnit = _ai_skill_target(unit, skill) if _needs_target(skill) else unit
	if _needs_target(skill) and target == null:
		message.emit("%s: 꼭두각시가 됐지만 쏠 상대가 없다" % unit.get_display_name())
		cast_interrupted.emit(unit, skill.id)
		return
	message.emit("꼭두각시! %s 「%s」를 제 편에 쏜다" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), skill.display_name])
	puppet_fired.emit(unit, skill.id)
	cast_fired.emit(unit, skill.id)
	_perform(unit, skill, target)


## 예고 중 기절 · 매혹 → 스킬 취소, 대기만 감 (C-051 5장)
func _interrupt(unit: BattleUnit) -> void:
	if not unit.is_casting():
		return
	message.emit("%s의 「%s」 예고가 끊겼다!" % [unit.get_display_name(), unit.cast_skill.display_name])
	var cut_id: String = unit.cast_skill.id
	unit.cancel_cast()
	cast_interrupted.emit(unit, cut_id)
	unit.beat_timer = unit.data.beat


## 피해 없는 스킬의 효과들 (회복·수호·피의 갑옷·회피·매혹·버프·디버프)
func _apply_effects(actor: BattleUnit, skill: SkillData, target: BattleUnit) -> void:
	for e in skill.effects:
		if rng.randf() >= e.chance:
			message.emit("%s: 「%s」 효과가 듣지 않았다" % [actor.get_display_name(), skill.display_name])
			continue
		# param "self": 이 효과만 쓴 사람에게 (행동력 대출의 이자 등)
		_apply_effect(actor, e, actor if e.param == "self" else target)


func _apply_effect(actor: BattleUnit, e: SkillEffect, target: BattleUnit) -> void:
	match e.effect:
		BattleTypes.Effect.HEAL:
			# 최대 HP의 N% (effects.md 3-2)
			var amount: int = floori(target.data.max_hp * e.value / 100.0)
			var healed: int = _heal(target, amount)
			_stat(actor, "heal", healed)
			message.emit("%s HP +%d" % [target.get_display_name(), healed])
		BattleTypes.Effect.COVER:
			actor.covering = target
			actor.cover_left = e.seconds if e.seconds > 0.0 else 5.0
			message.emit("%s: %s초 동안 %s 지킨다" % [actor.get_display_name(), _sec(actor.cover_left), BattleTypes.josa(target.get_display_name(), "을", "를")])
		BattleTypes.Effect.DAMAGE_CUT:
			target.damage_cut = e.value
			target.damage_cut_left = e.seconds if e.seconds > 0.0 else 5.0
			message.emit("%s: %s초 동안 받는 피해 -%d%%" % [target.get_display_name(), _sec(target.damage_cut_left), e.value])
		BattleTypes.Effect.EVADE:
			target.evade_charges = 1
			target.evade_left = rules.evade_seconds
			message.emit("%s: 다음 공격 1번 회피" % target.get_display_name())
		BattleTypes.Effect.HASTE:
			# 「작전 지시」: 그 동료 박자 시계 즉시 0 (같은 동료는 6초에 한 번)
			if target.haste_cd > 0.0:
				message.emit("%s: 아직 다시 재촉할 수 없다" % target.get_display_name())
			else:
				target.beat_timer = 0.0
				target.haste_cd = rules.haste_cooldown
				message.emit("%s: 바로 움직인다!" % target.get_display_name())
		BattleTypes.Effect.CARD_CUT:
			# 행동력 대출 · 광란: 영주 카드 재사용 줄이기
			var lord: BattleUnit = target if target != null and target.data.is_lord else get_lord()
			if lord != null:
				for skill: SkillData in lord.cooldowns.keys():
					if e.param == "all":
						lord.cooldowns.erase(skill)
					else:
						lord.cooldowns[skill] -= e.value
						if lord.cooldowns[skill] <= 0.0:
							lord.cooldowns.erase(skill)
				message.emit("영주 카드 재사용 %s" % ("모두 0!" if e.param == "all" else "−%d초" % e.value))
		BattleTypes.Effect.REST:
			# 시간 대출의 이자: N초 동안 행동 안 함 (세무관의 주판이면 2초)
			var rest: int = 0 if target.data.gear_options.has("loan_interest_2") else e.value  # 세무관의 주판: 이자 없음 (C-056)
			target.beat_timer = maxf(target.beat_timer, 0.0) + rest
			message.emit("%s: %d초 동안 쉰다 (이자)" % [target.get_display_name(), rest])
		BattleTypes.Effect.DELAY:
			_delay(target, e.value)
		BattleTypes.Effect.ARMOR_STORE:  # 피의 갑옷 (C-125): 이번 갑옷 동안 막은 피해를 모음 (최대 +n%)
			target.armor_store_max = e.value
		BattleTypes.Effect.CHARM:
			if target != null and target.is_active():
				var seconds: float = e.seconds if e.seconds > 0.0 else DEFAULT_SECONDS[BattleTypes.Status.CHARM]
				if target.charm_resist_until > time:  # 같은 적은 내성 (C-125)
					message.emit("%s: 매혹이 통하지 않는다 (내성 %s초)" % [target.get_display_name(), _sec(target.charm_resist_until - time)])
					return
				target.charm_resist_until = time + seconds + rules.charm_resist_seconds
				if target.data.tier == BattleTypes.Tier.ELITE and rng.randf() >= rules.charm_elite_chance:  # 정예는 반반 (C-125)
					message.emit("%s: 매혹을 떨쳐 냈다!" % target.get_display_name())
					return
				target.add_status(BattleTypes.Status.CHARM, seconds)
				_puppet(target)
				if target.witness == 2:  # 목격자 (C-127): 매혹하면 본 것을 잊음 (🔴 → 👁, 도망 멈춤)
					target.witness = 1
					if target.witness_flee:
						target.witness_flee = false
						target.flee_left = 0.0
					message.emit("%s 본 것을 잊었다" % BattleTypes.josa(target.get_display_name(), "이", "가"))
				message.emit("%s: 매혹되었다! %s초 동안 제 편을 공격한다" % [target.get_display_name(), _sec(seconds)])
		BattleTypes.Effect.SUMMON:
			_summon(actor, e)
		BattleTypes.Effect.FLEE_SELF:
			pass  # 「도망칠 셈이다!」 바로 처리 (_tick_unit)
		_:
			if HIT_STATUSES.has(e.effect):
				_add_status(target, HIT_STATUSES[e.effect], e)
			elif BUFF_STATUSES.has(e.effect):
				_add_status(target, BUFF_STATUSES[e.effect], e)


# ── 패시브·적 전용 부품 ────────────────────────────────

## 패시브의 발동 조건이 지금 맞는가. target: 공격 대상 (target_has·on_attack용)
func _passive_active(unit: BattleUnit, p: SkillData, target: BattleUnit = null) -> bool:
	match p.trigger:
		BattleTypes.Trigger.ALWAYS:
			return true
		BattleTypes.Trigger.PARTY_HAS:
			# 같은 편에 이 세력(또는 직업)인 다른 캐릭터가 있을 때
			return allies_of(unit).any(func(u: BattleUnit) -> bool: return u != unit and (u.data.faction == p.trigger_value or u.data.job == p.trigger_value))
		BattleTypes.Trigger.HP_BELOW:
			return unit.hp_ratio() * 100.0 <= float(p.trigger_value)
		BattleTypes.Trigger.IN_ROW:
			return unit.is_front() == (p.trigger_value == "front")
		BattleTypes.Trigger.TIME_FROM:
			return time + 0.0001 >= float(p.trigger_value)
		BattleTypes.Trigger.TARGET_HAS:
			return target != null and target.has_status(BattleTypes.STATUS_IDS[p.trigger_value])
		BattleTypes.Trigger.ON_ATTACK:
			return target != null and (p.trigger_value == "" or (p.trigger_value == "lord" and target.data.is_lord))
	return false


## 조건이 맞는 계속형 패시브의 이 종류 효과들 (공격력·방어력·흡혈·속성·면역)
func _passive_effects(unit: BattleUnit, kind_of: BattleTypes.Effect, target: BattleUnit = null) -> Array[SkillEffect]:
	var list: Array[SkillEffect] = []
	for p in unit.get_passives():
		if BattleTypes.CONTINUOUS_TRIGGERS.has(p.trigger) and _passive_active(unit, p, target):
			for e in p.effects:
				if e.effect == kind_of:
					list.append(e)
	return list


func is_immune(unit: BattleUnit, status: BattleTypes.Status) -> bool:
	if status == BattleTypes.Status.STUN and _opt(unit, "stun_immune"):  # 드워프 귀마개 (C-056)
		return true
	for e in _passive_effects(unit, BattleTypes.Effect.IMMUNE):
		if BattleTypes.STATUS_IDS.get(e.param, -1) == status:
			return true
	return false


## 그때 한 번 발동하는 패시브 (전투 시작 · 자기 행동 · N초부터)
func _fire_passive(unit: BattleUnit, p: SkillData) -> void:
	message.emit("%s: 「%s」" % [unit.get_display_name(), p.display_name])
	var targets: Array[BattleUnit] = [unit]
	if p.target == BattleTypes.Target.ALLY_ALL:
		targets = allies_of(unit)
	for target in targets:
		for e in p.effects:
			if rng.randf() < e.chance:
				_apply_effect(unit, e, target)


## HP가 페이즈 기준 이하로 떨어지면 페이즈 2 스킬·패시브를 붙인다 (보스)
func _check_phase(unit: BattleUnit) -> void:
	if unit.phase_active or unit.data.phase_hp_pct <= 0 or not unit.is_active():
		return
	if unit.hp_ratio() * 100.0 > unit.data.phase_hp_pct:
		return
	unit.phase_active = true
	var names: PackedStringArray = []
	for skill in unit.data.phase_skills + unit.data.phase_passives:
		names.append(skill.display_name)
	message.emit("%s: HP %d%% 이하 — %s!" % [unit.get_display_name(), unit.data.phase_hp_pct, ", ".join(names)])


## 부를 수 있나: 부를 적이 있고, 같은 적이 최대 수보다 적고, 빈 칸이 있을 때
func _can_summon(actor: BattleUnit, e: SkillEffect) -> bool:
	if e == null or e.summon_unit == null:
		return false
	var same: int = _active_where(func(u: BattleUnit) -> bool: return u.team == actor.team and u.data.id == e.summon_unit.id).size()
	return same < e.value and _free_slot(actor.team) != -1


func _summon(actor: BattleUnit, e: SkillEffect) -> void:
	if not _can_summon(actor, e):
		message.emit("%s: 부를 수 없다 (자리 또는 수 제한)" % actor.get_display_name())
		return
	if not _scaled_enemies.has(e.summon_unit):
		_scaled_enemies[e.summon_unit] = prologue_scale(scale_enemy(e.summon_unit, enemy_level, rules), enemy_hp_mult, enemy_atk_mult)
	var unit := BattleUnit.new(_scaled_enemies[e.summon_unit], actor.team, _free_slot(actor.team))
	unit.beat_timer = unit.data.beat
	units.append(unit)
	_name_duplicates(units)
	message.emit("%s 나타났다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))


## 빈 칸 (앞줄 먼저). 없으면 -1
func _free_slot(team: BattleUnit.Team) -> int:
	for slot in BattleTypes.SLOT_COUNT:
		if unit_at(team, slot) == null:
			return slot
	return -1


func _heal(target: BattleUnit, amount: int) -> int:
	return target.heal(amount)


## target을 지키고 있는 아군이 있으면 그 아군이 대신 맞는다
func _cover_for(target: BattleUnit) -> BattleUnit:
	for unit in units:
		if unit.covering == target and unit.is_active() and unit.team == target.team:
			return unit
	return target


func _pay_cost(actor: BattleUnit, skill: SkillData) -> void:
	if skill.cost_type == BattleTypes.Cost.HP_PCT:
		# 스킬 비용으로는 HP가 1 아래로 내려가지 않는다
		var before: int = actor.hp
		actor.hp = maxi(actor.hp - hp_cost(actor, skill), 1)
		if actor.data.is_lord and actor.team == BattleUnit.Team.PLAYER:  # 갈증 게이지 (C-128): 쓴 HP
			_fill_thirst(before - actor.hp)
		if actor.data.is_lord and edicts.has("blood_cycle"):  # 칙령 「피의 순환」: 쓴 HP의 N%를 다음 기본 공격에
			cycle_pending += (before - actor.hp) * float(edicts.blood_cycle) / 100.0


## 적을 쓰러뜨렸을 때: 영주는 최대 HP 5% 회복 + 스킬의 막타 보너스 (따로 더함)
func _on_kill(attacker: BattleUnit, skill: SkillData) -> void:
	if not attacker.is_active():
		return
	if _opt(attacker, "kill_haste"):  # 늑대 송곳니 목걸이 (C-056): 다음 행동 0.5초 빨리
		attacker.beat_timer = maxf(attacker.beat_timer - 0.5, 0.0)
	if attacker.team == BattleUnit.Team.PLAYER:
		_stat(attacker, "kill", 1)
	if attacker.data.is_lord:  # 칙령 피 태그 4장: 처치 회복 ×2 (C-055)
		var kill_mult: float = 2.0 if int(edicts.get("tag_blood", 0)) >= 4 else 1.0
		_heal_note(attacker, floori(attacker.data.max_hp * rules.lord_kill_heal_pct * kill_mult / 100.0), "처치 회복")
	var bonus: SkillEffect = skill.get_effect(BattleTypes.Effect.KILL_HEAL)
	if bonus != null:
		_heal_note(attacker, floori(attacker.data.max_hp * bonus.value / 100.0), "막타 보너스")


func _heal_note(unit: BattleUnit, amount: int, reason: String) -> void:
	var healed: int = _heal(unit, amount)
	_stat(unit, "heal", healed)
	if healed > 0:
		message.emit("%s: %s HP +%d" % [unit.get_display_name(), reason, healed])


func _knock_out(unit: BattleUnit) -> void:
	unit.leave_field()
	if unit.team == BattleUnit.Team.PLAYER and _opt(unit, "fallen_lord_heal_20"):  # 피 묻은 리본 (C-056)
		var lord: BattleUnit = get_lord()
		if lord != null and lord.is_active():
			_heal_note(lord, roundi(lord.data.max_hp * 0.2), "피 묻은 리본")
	if focus_target == unit:
		focus_target = null
	if unit.team == BattleUnit.Team.ENEMY:
		message.emit("%s 쓰러짐" % unit.get_display_name())
	elif unit.data.is_lord:
		message.emit("%s 쓰러졌다…" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	else:
		message.emit("%s 부상으로 쓰러짐" % unit.get_display_name())
	knocked_out.emit(unit, unit.team == BattleUnit.Team.ENEMY and not _team_active(BattleUnit.Team.ENEMY) and wave_index >= waves.size())
	if unit.team == BattleUnit.Team.PLAYER and not unit.data.is_lord:
		_lord_step_forward()


# ── 이긴 이유 (battle.md) ─────────────────────────────

func _stat(unit: BattleUnit, kind: String, amount: int) -> void:
	if amount <= 0 or unit.team != BattleUnit.Team.PLAYER:
		return
	var key: String = "%s|%s" % [unit.data.display_name, kind]
	stats[key] = stats.get(key, 0) + amount


## 그 전투에서 수치가 가장 큰 항목 하나: 막은 피해 · 회복량 · 처치 수. 이기지 않았거나 없으면 ""
func get_win_reason() -> String:
	if get_result() != Result.VICTORY or stats.is_empty():
		return ""
	var best: String = ""
	for key: String in stats:
		if best == "" or stats[key] > stats[best]:
			best = key
	var who: String = best.get_slice("|", 0)
	var amount: int = stats[best]
	match best.get_slice("|", 1):
		"cover":
			return "%s의 수호가 피해 %s 막음" % [who, _num_josa(amount)]
		"block":
			return "%s의 웅크림 · 피의 갑옷이 피해 %s 막음" % [who, _num_josa(amount)]
		"heal":
			return "%s의 회복 HP +%d" % [who, amount]
		"kill":
			return "%s 적 %d명을 쓰러뜨림" % [BattleTypes.josa(who, "이", "가"), amount]
	return ""


## 숫자 뒤 을/를: 84를, 30을
static func _num_josa(n: int) -> String:
	var last: int = n % 10
	var with_reul: bool = last in [2, 4, 5, 9]
	return "%d%s" % [n, "를" if with_reul else "을"]


## 화면 · 로그용 초: 2.5 → "2.5", 4.0 → "4"
static func _sec(seconds: float) -> String:
	return str(roundi(seconds)) if is_equal_approx(seconds, roundf(seconds)) else "%.1f" % seconds


## 전투 시간 0:32
func time_text() -> String:
	var total: int = floori(time)
	return "%d:%02d" % [total / 60, total % 60]


# ── 도우미 ────────────────────────────────────────────

func _team_active(team: BattleUnit.Team) -> bool:
	return units.any(func(u: BattleUnit) -> bool: return u.team == team and u.is_active())


## HP가 가장 적은 유닛 (같으면 앞줄, 그다음 자리 순)
func _weakest(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or unit.hp < best.hp or (unit.hp == best.hp and unit.slot < best.slot):
			best = unit
	return best


func _most_hurt(list: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	for unit in list:
		if best == null or unit.hp_ratio() < best.hp_ratio():
			best = unit
	return best


func _by_slot(list: Array[BattleUnit]) -> Array[BattleUnit]:
	var sorted: Array[BattleUnit] = list.duplicate()
	sorted.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
	return sorted


func _pick(list: Array[BattleUnit]) -> BattleUnit:
	if list.is_empty():
		return null
	return list[rng.randi_range(0, list.size() - 1)]


func _active_where(condition: Callable) -> Array[BattleUnit]:
	var active: Array[BattleUnit] = _filter(units, func(u: BattleUnit) -> bool: return u.is_active())
	return _filter(active, condition)


## Array.filter()는 타입 없는 배열을 돌려줘서, typed 배열로 받으려면 이걸 쓴다
static func _filter(list: Array[BattleUnit], condition: Callable) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for unit in list:
		if condition.call(unit):
			result.append(unit)
	return result


## 적 하나의 피 보상 (C-050): 단계가 정해져 있으면 분류 × 단계, 보스는 단계별, 정예는 × N
func blood_of(data: UnitData) -> int:
	return stage_blood(data, blood_stage, rules)


## 단계 표로 본 적 하나의 피 (화면 없는 곳에서도: 밤 지도 피 냄새). stage 0이면 데이터 값
static func stage_blood(data: UnitData, stage: int, p_rules: BattleRules) -> int:
	if stage <= 0 or p_rules == null:
		return data.reward_blood
	var i: int = clampi(stage - 1, 0, 2)
	if data.tier == BattleTypes.Tier.BOSS:
		return p_rules.blood_boss[mini(i, p_rules.blood_boss.size() - 1)]
	var kind: String = blood_kind(data.faction)
	if kind == "":
		return 0
	var values: Array = p_rules.blood_by_kind.get(kind, [0])
	var value: int = int(values[mini(i, values.size() - 1)])
	return value * (p_rules.blood_elite_mult if data.tier == BattleTypes.Tier.ELITE else 1)


## 전투력 (C-051 10장, 위험도 해골용 · 화면엔 안 보임): HP × 공격 ÷ 박자 × (1 + 스킬 0.1개씩).
## 적은 적 HP 배율 · 적 피해 배율 · 적 레벨을 넣어서. 임시 식 (C-004)
static func unit_power(data: UnitData, is_enemy: bool, p_rules: BattleRules, level: int = 1) -> float:
	var d: UnitData = scale_enemy(data, level, p_rules) if is_enemy else data
	var attack: float = d.attack * (p_rules.enemy_damage_mult if is_enemy else 1.0)
	return d.max_hp * attack / maxf(d.beat, 0.5) * (1.0 + 0.1 * d.skills.size())


## 적 faction → 피 분류: beast · human · church ("" = 피 없음)
static func blood_kind(faction: String) -> String:
	match faction:
		"beast":
			return "beast"
		"church":
			return "church"
		"bandit", "empire", "hunter", "human", "dwarf":
			return "human"
	return ""
