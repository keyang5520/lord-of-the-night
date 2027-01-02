class_name DarkBattleLogic
extends BattleOutcome
## 새 전투 「어둠 속의 손」 규칙 (C-203 2장). 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 출발점은 시안 docs/archive/dark-hand-proto/logic.js. 값은 DarkRules (data/battle/dark_rules.tres).
##
## 동료와 적은 넓은 무대 (900 × 500)를 걸어 다니며 알아서 싸우고, 영주는 무대에 없이 어둠 속에서만 손을 쓴다.
## 시간은 0.1초 고정 간격 (dark.tick)으로만 흐른다 → 같은 씨앗이면 같은 결과.
## 사용 흐름 (화면 쪽, 웹의 requestAnimationFrame 루프와 비슷):
##   logic.rng.seed = … → logic.start() (자리 잡기) → 매 프레임 delta를 모아 dark.tick마다 logic.step() 한 번. 일시정지 = step()을 안 부름
##   영주: snatch(적) 낚아채기 · use_skill(스킬, 대상) · set_eye(커서 자리)
##   미리보기: is_lit(자리) · witnesses_for(적) · snatch_block_reason(적) · skill_block_reason(스킬, 대상)
## 화면 없이 끝까지: ai_policy를 정하고 run_to_end() (즉결 · 리포트 · 테스트)
## 단계 1 범위: 모닥불 · 든 횃불 · 꽂힌 횃불 · 어둠 구역 · 새벽빛, 적 역할 넷 + 추적자, 영주 스킬 3. 나머지는 C-203 단계 2 ~ 5.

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
## 스킬이 만든 한 가지 (화면이 그 적 · 동료 머리 위에 띄움): 휘청 · 홀린 등 · 되받아침 …
signal skill_felt(unit: DarkUnit, kind: String, text: String)
## 스킬이 듣기 바로 전 (보이는 것만: 불이 꺼지기 전 · 끌려오기 전의 자리를 화면이 읽음, C-227)
signal skill_casting(skill_id: String, target: DarkUnit, spot: Vector2)
## 동료 재주가 듣는 순간 (보이는 것만, C-227): kind = trap · snap · pull · torch · douse · flare · chase · grab · aid · revive · incense
## 동료 전용 아이템의 효과가 남 (C-264): 주인 · 화면에 띄울 짧은 글
signal exclusive_used(unit: DarkUnit, text: String)
signal role_used(unit: DarkUnit, kind: String, info: Dictionary)
## 이름 부르기 (C-223): 이 동료를 불러 재주가 나감
signal ally_called(unit: DarkUnit)
## 추적자가 횃불을 던짐 (from → to)
signal flare_thrown(from: Vector2, to: Vector2)
signal status_added(unit: BattleUnit, id: int)
signal tracker_arrived(unit: DarkUnit)
## 한 획을 그음 (from → to, 벤 수. −1 = 되돌아오는 둘째 획) · 본모습 시작 / 끝
signal stroked(from: Vector2, to: Vector2, hits: int)
## 내던지기: 날아가던 적이 other와 부딪힘 (count = 이번에 몇 번째) · 떨어짐 (hits = 부딪힌 수)
signal bumped(other: DarkUnit, way: Vector2, count: int)
signal throw_landed(unit: DarkUnit, hits: int)
## 그림자 목줄이 팽팽해져 튕겨 돌아감 · 검은 울타리에 막힘 (slam = 날아와 세게 부딪힘)
signal leash_snapped(unit: DarkUnit)
signal walled(unit: DarkUnit, way: Vector2, slam: bool)
signal true_form_changed(active: bool)
## 첫 본모습 (C-228 단계 4): HP 절반에서 구름이 걷힘 · 구름이 돌아옴
signal moon_bared()
signal clouds_back()
## 동료가 다 쓰러져 영주 혼자 남음 (남은 적이 영주에게 덤빔)
signal lord_alone()
## 성 앞 방어: 웨이브를 막음 (그 웨이브 번호) · 다음 웨이브가 들어옴 · 적이 문에 닿음
signal wave_cleared(index: int)
signal wave_started(index: int)
## 대장의 호위가 더 들어옴 (들어온 유닛들 · 남은 무리 수) · 대장이 쓰러져 남은 호위가 달아남 (달아난 수)
signal guards_came(list: Array[DarkUnit], left: int)
signal guards_ran(count: int)
signal door_reached(unit: DarkUnit)
signal door_knocked(unit: DarkUnit)
## 강한 몹이 큰 기술을 모으기 시작 / 끝 (쏘았거나 끊김)
signal cast_changed(unit: DarkUnit, on: bool)
## 적의 고유 기술 (FoeArts): 예고 시작 (area = 무대 좌표의 모양) · 터짐 (차례로 터지면 조각마다, area.index · area.lord = 영주도 맞음) · 끊김이나 쓰러짐
signal art_started(unit: DarkUnit, art: String, area: Dictionary, seconds: float)
signal art_fired(unit: DarkUnit, art: String, area: Dictionary, hits: Array[DarkUnit])
signal art_broken(unit: DarkUnit, art: String)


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
## 영주 각성 ③: 본모습 게이지가 덜 듦 (비율)
var thirst_ease: float = 0.0
var stage: DarkStageData
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 무대 위 사람들 (동료 → 적 순서. 영주는 무대에 없어 units에만 있음)
var stage_units: Array[DarkUnit] = []

## 고정 빛 (모닥불): {kind: DarkTypes.Light, pos: Vector2, radius: float, off: bool, off_for: float}
var fires: Array[Dictionary] = []
## 꽂힌 횃불: {pos, radius, delay (떨어지는 중 남은 초), life (남은 초), from (던진 자리)}
var flares: Array[Dictionary] = []
## 2막, 정체가 드러난 뒤: 불빛 속의 손을 본 사람 적이 달아나지 않고 가장 가까운 어둠에 횃불을 던짐. 성 앞에서는 둘째 웨이브부터
var revealed: bool = false
## 던지는 중인 적 · 날아갈 횃불 · 다음에 던질 수 있을 때까지의 초
var _thrower: DarkUnit = null
var _thrown: Dictionary = {}
var _throw_wait: float = 0.0
## 마지막으로 횃불을 던진 웨이브 · 아무도 안 던진 채 지난 초
var _torch_wave: int = -1
var _torch_wait: float = 0.0
## 어둠 구역 (연기 · 밤안개): {pos, radius, life}. 빛을 이김 (새벽빛은 못 이김)
var dark_zones: Array[Dictionary] = []

# ── 영주 상태 한 묶음: 지닌 피 · 재사용 · 스킬 · 눈 (커서) · 드러남. 영주 HP는 units의 영주 BattleUnit (get_lord().hp, 런에서 받아 밤 내내 이어짐) ──
## 지닌 피 (2-3): 전투 데이터 (EncounterData.carried_blood)에서 받고, 끝나면 남은 값을 밖이 받아 감
var carried_blood: int = 0
## 드러남 (C-204): 불빛 안에서 낚아채면 그 자리에 잠깐 드러남. 남은 초 · 자리 · 이번에 영주를 칠 수 있는 적 (아직 안 친) · 영주가 맞은 횟수
var lord_exposed: float = 0.0
var lord_spot: Vector2 = Vector2.ZERO
var _lord_attackers: Array[DarkUnit] = []
var lord_hits: int = 0
## 영주가 쓰러져 끝났나 (HP 0 = 쫓겨 돌아옴. 지는 조건은 이것 하나)
var lord_down: bool = false
var lord_survived: bool = false
## 영주 자리가 정해졌나 (한 번이라도 낚아챔) · 「혼자 남았다」를 알렸나
var _lord_placed: bool = false
## 영주가 숨지 않고 무대에 서 있는 전투 (시작 전투 · 5인 테스트 전투): 늘 보이고, 가까운 적이 언제든 침
var lord_stands: bool = false
## 그중 걸어 다니는 전투 (5인 테스트 전투): 낚아챈 자리에 잠깐 섰다가 동료 곁으로 걸어 돌아옴. 낚아챈 자리에 더 서 있을 남은 초
var lord_walks: bool = false
var lord_stay: float = 0.0
var _hunt_told: bool = false
## 본모습 (2-3): 남은 초 · 이 전투에서 끝났나 (스킬 지닌 피 값 +1). 갈증 게이지 thirst_gauge는 BattleOutcome에 (밤 동안 이어짐)
var true_form_left: float = 0.0
## 첫 본모습 장면 (새 이야기의 잿빛 송곳니, C-228 단계 4): 이 적의 HP가 절반이 되면 한 번 (한 방에 더 깎여도 절반에서 멈춤) 구름이 걷히고 갈증이 가득 참.
## 본모습이 풀리거나 bare_left초가 지나면 구름이 돌아옴. 화면이 정함 (null = 없음)
var bare_at_half: DarkUnit = null
var bare_left: float = 0.0
var _clouds_kept: Array[Dictionary] = []
## 영주 레벨 (12레벨 스킬 재사용 −10%, 8-7)
var lord_level: int = 1
## 「빚 독촉」으로 더 얻은 금화
var bonus_gold: int = 0
## 성 앞 방어 (6-3): 방어 시설 수 · 뒤 웨이브들 · 지금 웨이브 번호 · 숨 고르기 남은 초 · 영주 집 문 자리 · 문에 닿은 적 수 · 예비 칸
var defense_mode: bool = false
var defense: Dictionary = {}
var later_waves: Array = []
var wave_index: int = 0
## 밤 지도의 웨이브 전투인가 (문은 없고 웨이브만)
var waved: bool = false
## 대장의 호위 (EncounterData.guards): 아직 안 들어온 무리들 (UnitData 목록) · 이 수 이하로 줄면 부름 · 부른 뒤 들어오기까지 · 남은 초 (-1 = 안 부름)
var guard_squads: Array = []
var guarded: bool = false
var guard_least: int = 0
var guard_rest: float = 0.0
var _guard_wait: float = -1.0
var exp_mult: float = 1.0
## 이 전투에서 지닐 수 있는 피 (피 항아리 연구 전 5 · 뒤 10)
var blood_max: int = 10
## 이어 하기: 이미 막은 웨이브 수 (화면 글의 웨이브 번호에만 씀)
var wave_offset: int = 0
var rest_left: float = 0.0
var door: Vector2 = Vector2.ZERO
var door_hits: int = 0
var door_broken: bool = false
var reserves: Array[UnitData] = []
var reserves_used: int = 0
var reserve_wait: float = 0.0
## 스위치 종류 (prologue · night …) · 안내 번호 (tutorial_1 ~ 4) · 서장 「몰린 사냥꾼」에서 불 곁에 몰린 동료 (시작 자리를 불 곁으로)
var kind: String = ""
var lesson: String = ""
var cornered: DarkUnit = null
## 몰린 사냥꾼이 서는 곳 (모닥불 반지름 ×)
var corner_at: float = 0.5
## 그 자리에서 안 움직이고 쏘나 (새 이야기): 적을 쫓아 불빛 안으로 들어가면 늑대도 불빛 안에만 있어 낚아챌 틈이 없음
var corner_holds: bool = false
var true_form_done: bool = false
## 「붉은 밤」 · 「붉은 자국」 남은 초 · 「달 가리기」 구역 {pos, radius, life} (못 끄는 빛 · 새벽빛까지 가림)
var frenzy_left: float = 0.0
## 「긴 밤」으로 이번에 늘어난 초
var _frenzy_more: float = 0.0
var trail_left: float = 0.0
var eclipse_zones: Array[Dictionary] = []
## 낚아채기 재사용 남은 초 · 스킬 칸 (최대 4) · 스킬 id → 재사용 남은 초
var snatch_cd: float = 0.0
## 이번 재사용이 시작된 길이 (화면의 고리가 차오르는 기준)
var snatch_cd_from: float = 0.0
## 이름 부르기 (C-223): 남은 횟수 (방어전은 웨이브마다 다시 참)
var calls_left: int = 0
## 어둠 속에 낚아챌 적이 하나도 없이 지난 초 (부를 만한 순간 알림에만 씀)
var no_prey_for: float = 0.0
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
var lit_kills: int = 0

## 시작 (2-8): 먼저 공격 · 선제 · 기습당함. 선제면 첫 낚아채기는 재사용 없음
var start_mode: DarkTypes.Start = DarkTypes.Start.FIRST
var _free_snatch: bool = false
## 무대 왼쪽의 못 밝히는 어둠 (불 꺼진 땅과 이웃한 자리, 8-1): x가 이보다 작으면 늘 어둠 (새벽빛 빼고)
var left_dark: float = 0.0
## 달빛 (서쪽, 5-2): 무대 전체가 불빛, 구름 그림자 아래만 어둠. clouds = [{x (가운데), w (폭)}], 오른쪽으로 흘러감
var moon: bool = false
var clouds: Array[Dictionary] = []
## 잠깐 켜지는 빛: 화염병 불길 · 화약 섬광 {kind, pos, radius, life, smoke (꺼진 뒤 연기 초)}
var temp_lights: Array[Dictionary] = []
## 적의 고유 기술
var arts: FoeArts = FoeArts.new(self)
## 덫 (하겐): {pos, root (발 묶임 초)}
var traps: Array[Dictionary] = []
## 이번 낚아채기는 재사용 없이 바로 다시 (전용 아이템 「끊어진 밧줄」, C-264)
var _snatch_again: bool = false
## 표적 (오른쪽 클릭 · T): 동료가 먼저 노림. 태도 (F1 · F2): true = 「기다려라」 (불빛 가장자리에서 멈춤). hold_open = 열렸나 (사냥 길드 2레벨)
var focus_target: DarkUnit = null
var hold: bool = false
var hold_open: bool = true
## 「제압」을 켠 채 사람 적을 낚아채 쓰러뜨리면 포로 (지닌 피 · 전리품 없음)
var subdue_mode: bool = false
## 아이템끼리 재사용 남은 초 · 눈부심 (화약 섬광: 영주가 낚아채기를 못 씀) 남은 초
var item_cd: float = 0.0
var dazzle: float = 0.0
## 영지 건물의 밤 보너스 · 칙령 효과 (EncounterData.bonuses · edicts)
var bonuses: PackedStringArray = []
## 낚아채기 강화 (C-308): {cd · pow · blood: 고른 횟수} (RunState.lord_refines["snatch"])
var snatch_up: Dictionary = {}
var edicts: Dictionary = {}
## 칙령: 「바람 탓」 남은 횟수 · 「날카로운 송곳니」를 이 전투에서 썼나 · 「고개를 들지 마라」의 가장 센 적
var wind_left: int = 0
var _fangs_fed: bool = false
## 칙령 「날개 밑의 침묵」: 박쥐 장막이 끈 불이 꺼져 있는 남은 초
var _wings_left: float = 0.0
var _kneel_to: DarkUnit = null
## 칙령 「피의 순환」: 다음 낚아채기 피해 +% (스킬에 쓴 지닌 피만큼 쌓임)
var cycle_pending: float = 0.0
## 은 해독약: 이 전투 동안 교회 세력에게 받는 피해 −N% · 되살림 향을 썼나 (전투당 1번)
var silver_guard_pct: int = 0
var revive_used: bool = false
## 빠져나간 도망꾼 (적 id). 회계면 금화 없음 · 끄나풀이면 의심 · 분노 +
var runners_escaped: PackedStringArray = []

## 화면 없이 돌릴 때의 영주 AI (DarkLordAi). NONE = 손 안 씀
var ai_policy: DarkTypes.Policy = DarkTypes.Policy.NONE
var _ai_wait: float = 0.0

var _started: bool = false
## 처음에 동료가 있었나 (동료 없는 전투는 패배 없음, 6-2)
var _had_companions: bool = false
var _result: Result = Result.ONGOING
## 시작 자리 번호 (stage_units와 같은 순서) · 무대가 덮어쓴 역할
var spawn_index: Dictionary = {}
## 전투 진행표 (C-226). null = 보통 전투
var beats: DarkBeatRunner = null
## 강한 몹의 고유 장치 (C-260). null = 없음
var gimmick: DarkGimmick = null
## 보통 밤 전투의 「노림」 (불빛 안에서 동료를 노리는 적). 없는 전투는 null
var menace: DarkMenace = null
## 문에 이만큼 닿으면 못 막음 (0 = 규칙 값 door_limit, 8일 선발대는 둘)
var door_most: int = 0
## 2막의 전투인가 (EncounterData.hands가 있음): 아무도 안 달아나는 판에서도 동료의 재주가 나가게
var act2: bool = false
## 2막 시험판: 피의 표식이 「사냥 순서」 (1 · 2 · 3 차례로 찍기) · 꼭두각시가 「실 끌기」 (누른 채 끌고 다니기)
var orders: bool = false
var strings: bool = false
## 시험판: 불씨 삼키기 자리에 「그림자 목줄」 · 서약의 잔 자리에 「검은 울타리」
var leashes: bool = false
var fences: bool = false
## 서 있는 울타리들: {a, b, life, total, met: 이미 부딪혀 휘청인 적}
var walls: Array[Dictionary] = []
## 시험판에서 이름과 설명이 바뀐 스킬 id
var renamed: PackedStringArray = []
## 사냥 순서: 스킬을 쓰기 전에 화면이 찍은 적 · 아직 안 벤 적 (앞이 다음) · 다음 손까지 초 · 벤 수 · 지금 베는 중인가 · 그것이 끝 손인가 · 불빛 속에서 벴나
var order_picks: Array[DarkUnit] = []
var order_queue: Array[DarkUnit] = []
var order_left: float = 0.0
var order_done: int = 0
var order_running: bool = false
var order_last: bool = false
var _order_lit: bool = false
var _order_power: float = 1.0
## 실 끌기: 실에 걸린 적 (남은 초는 그 적의 puppet) · 끌고 갈 자리 · 마우스로 쥐고 있나 (아니면 자리에 닿자마자 놓음)
var string_unit: DarkUnit = null
var string_spot: Vector2 = Vector2.ZERO
var string_hand: bool = false


# ── 만들기 ────────────────────────────────────────────

## run이 있으면 그 런의 레벨 · 이어지는 HP를 쓴다 (없으면 테스트 전투: party_levels · party_cards 고정).
## p_dark: 규칙 값을 바꿔 끼울 때 (테스트). 비면 data/battle/dark_rules.tres
static func from_encounter(encounter: EncounterData, side: DarkParty = null, p_dark: DarkRules = null) -> DarkBattleLogic:
	var logic := DarkBattleLogic.new()
	logic.dark = p_dark if p_dark != null else DarkRules.kept()
	logic.rules = encounter.rules if encounter.rules != null else BattleRules.new()
	var found: DarkStageData = DarkStageData.find(encounter.stage)
	logic.stage = found if found != null else DarkStageData.fallback()
	var list: Array[BattleUnit] = []
	for i in encounter.party.size():
		var data: UnitData = side.units[i] if side != null else party_member(encounter, i)
		if data == null:
			continue  # 부상으로 이번 밤엔 못 나감
		var unit: BattleUnit = BattleUnit.new(data, BattleUnit.Team.PLAYER, 0) if data.is_lord else DarkUnit.new(data, BattleUnit.Team.PLAYER)
		if side != null:
			unit.hp = side.hp[i]
		if data.is_lord:
			logic.lord_level = side.lord_level if side != null else (int(encounter.party_levels[i]) if i < encounter.party_levels.size() else 1)
		list.append(unit)
		if unit is DarkUnit:
			var ally: DarkUnit = unit
			ally.talent = data.talent if data.talent != "" else String(logic.dark.role_by_job.get(data.job, ""))
			ally.talent_star = clampi(data.star, 1, 2)
			ally.talent_branch = data.talent_branch if data.star >= 3 else ""  # ★3 = ★2 값 + 사연에서 고른 갈래 (4-2)
			logic.stage_units.append(ally)
	var scaled: Dictionary = {}
	var spot: int = 0
	var lineup: Array[UnitData] = []
	if encounter.beats == null:  # 진행표가 있으면 적은 진행표가 넣음
		lineup.assign(encounter.enemies)
	var led: bool = not encounter.hands.is_empty() and lineup.any(func(d: UnitData) -> bool: return d.is_boss)
	if led:  # 2막의 강적: 목록의 어디에 있든 대장 자리에 서고, 무대 역할은 안 덮어씀 (부하가 대장이 되지 않게)
		var chiefs: Array[UnitData] = lineup.filter(func(d: UnitData) -> bool: return d.is_boss)
		lineup.assign(chiefs + lineup.filter(func(d: UnitData) -> bool: return not d.is_boss))
	var index: int = 0
	for base in lineup:
		if not scaled.has(base):
			var unit_mult: Array = logic.dark.night_unit_mult.get(base.id, [1.0, 1.0]) if encounter.dark_kind == "night" else encounter.enemy_unit_mult.get(base.id, [1.0, 1.0])
			scaled[base] = prologue_scale(scale_enemy_dark(base, encounter.enemy_level, logic.dark), encounter.enemy_hp_mult * float(unit_mult[0]), encounter.enemy_atk_mult * float(unit_mult[1]))
		index += 1
		var extra: bool = encounter.beats == null and index > lineup.size() - encounter.extras
		var enemy := DarkUnit.new(_only_blood(scaled[base]) if extra else scaled[base], BattleUnit.Team.ENEMY)
		enemy.role = DarkTypes.ROLE_IDS.get(base.light_role, DarkTypes.Role.FIGHTER)
		enemy.tag = base.light_role  # 남 · 북의 특별한 적 (5-1): priest · turret · silver · shield · golem · bat · wraith · judge
		if enemy.role != DarkTypes.Role.TRACKER:  # 추적자는 늦게 들어와서 시작 자리를 안 씀
			if not led and not extra and spot < logic.stage.enemy_roles.size() and logic.stage.enemy_roles[spot] != "":
				enemy.role = DarkTypes.ROLE_IDS.get(logic.stage.enemy_roles[spot], enemy.role)
				enemy.tag = logic.stage.enemy_roles[spot]
			logic.spawn_index[enemy] = spot
			spot += 1
		list.append(enemy)
		logic.stage_units.append(enemy)
	_name_duplicates(list)
	logic.units = list
	logic.enemy_level = encounter.enemy_level
	logic.gold_mult = encounter.gold_mult
	logic.blood_mult = encounter.blood_mult
	logic.blood_share = encounter.blood_share
	logic.blood_base = encounter.blood_base
	logic.no_dawn = encounter.no_enrage
	logic.kind = encounter.dark_kind
	if side != null:
		logic.snatch_up = side.snatch_up
	logic.lord_walks = encounter.lord_stands or (side != null and logic.dark.lord_shown_kinds.has(encounter.dark_kind))  # 밤 전투: 영주가 처음부터 무대에 보이고 걸어 다님 (C-306)
	logic.lord_stands = logic.lord_walks or encounter.dark_kind == "opening"
	logic.lesson = encounter.lesson
	if encounter.intro == "bram_rescue":  # 서장 「몰린 사냥꾼」 (6-1): 하겐은 불 곁에서 늑대에 몰린 채 · 한 입 물린 HP로 시작
		for ally in logic.stage_units:
			if ally.is_ally() and ally.data.id == GuestIds.HAGEN:
				ally.hp = ally.data.max_hp - roundi(ally.data.max_hp * logic.dark.prologue_bram_bite)
				logic.cornered = ally
				logic.corner_holds = side != null
				logic.corner_at = logic.dark.oath_bram_corner if logic.corner_holds else logic.dark.prologue_bram_corner
	logic.dawn_from = logic.dark.dawn_from_at(encounter.night_hour)
	logic.thirst_gauge = encounter.thirst
	logic.thirst_ease = encounter.thirst_ease
	logic.blood_max = maxi(side.blood_max, encounter.carried_blood) if side != null and side.blood_max > 0 else logic.dark.blood_max
	logic.carried_blood = clampi(encounter.carried_blood, 0, logic.blood_max)
	if not encounter.waves.is_empty():  # 이어지는 무리 (점령 · 결전)는 한 전투의 웨이브로
		logic.waved = true
		logic.no_dawn = true
		for wave: Dictionary in encounter.waves:
			logic.later_waves.append(logic.wave_units(wave.ids, int(wave.level), wave.mult, encounter.enemy_unit_mult))
	if not encounter.guards.is_empty():
		logic.guarded = true
		logic.guard_least = int(encounter.guards.least)
		logic.guard_rest = float(encounter.guards.rest)
		for squad: String in encounter.guards.squads:
			logic.guard_squads.append(logic.wave_units(Array(squad.split("|", false)), encounter.enemy_level, [encounter.enemy_hp_mult, encounter.enemy_atk_mult], encounter.enemy_unit_mult).map(_no_loot))
	logic.exp_mult = encounter.exp_mult
	logic.bonuses = encounter.bonuses
	logic.edicts = encounter.edicts
	logic.left_dark = encounter.left_dark
	if encounter.ambush:
		logic.start_mode = DarkTypes.Start.AMBUSH
	elif encounter.enemy_first:
		logic.start_mode = DarkTypes.Start.ENEMY_FIRST
	if side != null and side.blood_stage > 0:  # 피 보상은 영지 단계 표로 (C-050)
		logic.blood_stage = side.blood_stage
	for i in encounter.items.size():
		logic.add_item(encounter.items[i], encounter.item_counts[i])
	logic.act2 = not encounter.hands.is_empty()
	logic.orders = encounter.hands.has("order")
	logic.strings = encounter.hands.has("string")
	logic.leashes = encounter.hands.has("leash")
	logic.fences = encounter.hands.has("wall")
	logic.revealed = encounter.hands.has("revealed")
	logic.stills = encounter.hands.has("still")
	for hand in encounter.hands:
		if hand.begins_with("fort_light:"):
			logic.fort_light = clampi(hand.get_slice(":", 1).to_int(), 0, 3)
	logic.pick_lord_skills(side != null)
	if encounter.beats != null:
		if encounter.dark_kind == "rescue":  # 구출 전투 (C-259): 적도 레벨 · 배율대로
			var foes: Array[UnitData] = []
			for base in encounter.enemies:
				foes.append(prologue_scale(scale_enemy_dark(base, encounter.enemy_level, logic.dark), encounter.enemy_hp_mult, encounter.enemy_atk_mult))
			logic.beats = DarkRescueRunner.new(logic, encounter.beats, foes)
		else:
			logic.beats = DarkBeatRunner.new(logic, encounter.beats, encounter.enemies)
	if encounter.gimmicks or encounter.hands.has("lantern") or encounter.hands.has("bell") or encounter.hands.has("keep") or encounter.hands.has("mirrors") or encounter.hands.has("gate"):
		logic.gimmick = GimmickMaker.find(logic, encounter)
	if DarkMenace.fits(logic):
		logic.menace = DarkMenace.new(logic)
	return logic


## 적 사본: 새 전투의 적 HP 배율 + 적 레벨 (HP · 공격 · 경험치). 같은 적은 같은 사본을 써야 이름이 A, B로 나뉜다
## 함께 나온 잔챙이: 전리품은 피만
static func _only_blood(data: UnitData) -> UnitData:
	var copy: UnitData = data.duplicate()
	copy.reward_exp = 0
	copy.reward_gold = 0
	copy.reward_items = PackedStringArray()
	return copy


## 도중에 불려 온 호위: 전리품 없음 (더 부르게 해서 버는 일이 없게)
static func _no_loot(data: UnitData) -> UnitData:
	var copy: UnitData = _only_blood(data)
	copy.reward_blood = 0
	return copy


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
## in_run: 새 이야기의 영주는 배운 것이 없으면 빈 채로 (낚아채기만)
func pick_lord_skills(in_run: bool = false) -> void:
	lord_skills.clear()
	var lord: BattleUnit = get_lord()
	if lord != null:
		for skill in lord.data.skills:
			if skill.cost_type == BattleTypes.Cost.CARRIED_BLOOD and lord_skills.size() < 4:
				lord_skills.append(skill)
	if lord_skills.is_empty() and kind != "rescue" and not in_run:  # 구출 시험판도 새 이야기 (C-320)
		var ids: Array = Array(dark.start_skills)
		for id: String in ids:
			var path: String = "res://data/skills/%s.tres" % id
			if ResourceLoader.exists(path):
				lord_skills.append(load(path))
	_rename_skill("dh_tether", "내던지기", "유혹 · 지닌 피 %d. 적을 누르고 뒤로 당겼다 놓으면 반대쪽으로 %d까지 날아감. 적끼리 부딪히면 둘 다 피해 %d · %s초 휘청임. 강적은 안 날아가고 휘청이기만", [roundi(dark.throw_length), bump_damage(), sec(dark.tether_stagger)])
	_rename_skill("dh_mist", "피안개", "장막 · 지닌 피 %d. 찍은 자리 반지름 %d이 %s초 동안 어둠. 그 안의 적은 %s초마다 피해 %d (던져 넣은 적은 ×%s). 동료는 안 다침", [roundi(dark.smoke_radius), sec(dark.smoke_seconds), sec(dark.fog_interval), fog_damage(), sec(dark.fog_thrown_mult)])
	if orders:
		_rename_skill("dh_mark", "사냥 순서", "송곳니 · 지닌 피 %d. 적을 1 · 2 · 3 차례로 찍으면 그 순서로 스치며 이어서 낚아챔. 피해 " + " → ".join(Array(dark.order_mults).map(func(m: float) -> String: return "×" + sec(m))) + ". 불빛 속의 적을 넣으면 드러남. 지닌 피는 쓰러뜨렸을 때만 참", [])
	if strings:
		_rename_skill("dh_puppet", "실 끌기", "유혹 · 지닌 피 %d. 적을 누른 채 %s초 동안 끌고 다님. 횃불을 든 적은 빛도 따라오고, 다른 적은 닿은 제 편을 침. 끄는 동안 낚아채기는 못 함. 강적은 안 걸림", [sec(dark.string_seconds)])
	if leashes:
		_rename_skill("dh_snuff", "그림자 목줄", "유혹 · 지닌 피 %d. 적 1명의 그림자를 %s초 동안 땅에 묶음. 줄 (%d)이 팽팽해지면 묶인 자리로 튕겨 돌아오고, 부딪힌 적과 둘 다 피해 %d. 묶인 자리는 어둠. 강적은 안 묶임", [sec(dark.leash_seconds), roundi(dark.leash_length), bump_damage()], "a2_leash", dark.leash_cost, dark.leash_cd)
	if fences:
		_rename_skill("dh_oath", "검은 울타리", "장막 · 지닌 피 %d. 끌어서 선을 그으면 %s초 동안 어둠의 담이 섬 (길이 %d까지). 적은 못 넘고 처음 닿으면 휘청임. 날아와 부딪히면 피해 %d. 동료와 화살은 지나감. 강적은 못 막음", [sec(dark.wall_seconds), roundi(dark.wall_length), bump_damage()], "a2_wall", dark.wall_cost, dark.wall_cd)
	for skill in lord_skills:
		skill_cd[skill.id] = 0.0


## 시험판에서만 이름과 설명을 바꿈 (데이터는 그대로). text의 첫 %d는 지닌 피 값. new_id를 주면 아예 다른 스킬로 (값 · 재사용도)
func _rename_skill(id: String, title: String, text: String, values: Array, new_id: String = "", cost: int = 0, cooldown: float = 0.0) -> void:
	for i in lord_skills.size():
		if lord_skills[i].id == id:
			var copy: SkillData = lord_skills[i].duplicate()
			copy.display_name = title
			if new_id != "":
				copy.id = new_id
				copy.cost = cost
				copy.cooldown_sec = cooldown
			copy.description = text % ([copy.cost] + values)
			lord_skills[i] = copy
			renamed.append(copy.id)


# ── 시작 ──────────────────────────────────────────────

## 전투 시작 (처음 step() 때 저절로): 빛을 놓고 모두 제자리에. 씨앗을 넣은 뒤에 불러야 자리가 같다
func start() -> void:
	if _started:
		return
	_started = true
	refill_calls()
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
		unit.pos = _jitter(_spot(stage.enemy_spots, int(spawn_index.get(unit, 0)), Vector2(640, 250)))
		unit.home_fire = nearest_fire(unit.pos)
		if unit.role == DarkTypes.Role.TORCH:
			unit.torch_radius = unit.data.light_radius if unit.data.light_radius > 0.0 else dark.torch_radius
		if unit.role == DarkTypes.Role.POWDER:
			unit.powder_cd = dark.powder_cooldown / 2.0
	if dark.attack_start_jitter > 0.0:  # 첫 공격까지의 흔들림 (판마다 조금씩 다르게)
		for unit in stage_units:
			unit.attack_cd = rng.randf() * maxf(unit.data.beat, 0.2) * dark.attack_start_jitter
	if defense_mode:  # 첫 웨이브: 오른쪽에서 들어온 것으로 · 함정
		reserve_wait = dark.reserve_delay
		_defense_wave()
	if lord_walks:  # 영주도 동료 곁에서 시작
		lord_spot = _lord_home()
		_lord_placed = true
	moon = stage.moon
	for x in stage.cloud_spots:
		clouds.append({"x": x, "w": dark.cloud_width})
	for unit in stage_units:  # 동료 재주 대기 · 덫 수
		if not unit.is_ally() or unit.talent == "":
			continue
		var ready: bool = unit.data.gear_options.has("h_gale")  # 특성 「질풍」: 대기 0으로 시작
		if unit == cornered and not fires.is_empty():  # 몰린 사냥꾼: 불 바로 곁 (동료 쪽)에서 시작
			unit.pos = clamp_stage((fires[0].pos as Vector2) + Vector2(-float(fires[0].radius) * corner_at, 0))
		unit.talent_cd = 0.0 if ready else talent_cooldown(unit) * dark.talent_start_ratio
		unit.incense_cd = 0.0 if ready else dark.incense_cooldown * dark.talent_start_ratio
		if unit.talent == "trap":
			unit.talent_cd = 0.0  # 덫꾼은 싸움이 시작되자마자 하나 놓음 (C-263)
			unit.traps_left = DarkRules.by_star_i(dark.trap_count, unit.talent_star)
	# 영주 스킬 재사용 시작 값 (cards_ready: 선제 전투에서는 스킬 칸이 모두 찬 채 시작)
	var marched: bool = start_mode == DarkTypes.Start.AMBUSH and bonuses.has("cards_ready")
	for skill in lord_skills:
		skill_cd[skill.id] = 0.0 if marched else skill_cooldown(skill) * dark.skill_start_ratio
	if start_mode == DarkTypes.Start.AMBUSH:
		_free_snatch = true
		message.emit("그림자 속에서 덮쳤다 — 적은 %d초 동안 알아채지 못한다" % roundi(dark.ambush_unnoticed))
	elif start_mode == DarkTypes.Start.ENEMY_FIRST:
		_surround()
		message.emit("기습당했다! 적이 이미 동료를 둘러싸고 있다")
	_start_effects()
	if beats != null:
		beats.begin()
	if gimmick != null:
		gimmick.begin()


## 기습당함 (2-8): 적이 동료를 둘러싸고 시작 (빛잡이도 곁에). 추적자가 있으면 처음부터 나와 있음
func _surround() -> void:
	var center := Vector2.ZERO
	var allies: int = 0
	for unit in stage_units:
		if unit.is_ally():
			center += unit.pos
			allies += 1
	if allies == 0:
		return
	center /= allies
	var ring: Array[DarkUnit] = []
	for unit in stage_units:
		if unit.team != BattleUnit.Team.ENEMY:
			continue
		unit.noticed = true
		if unit.role == DarkTypes.Role.TRACKER:
			unit.entered = true
			unit.pos = unit.post
		elif unit.role != DarkTypes.Role.KEEPER:  # 불지기는 제 불 곁에서 쏨
			ring.append(unit)
	for i in ring.size():
		var angle: float = -PI / 2.0 + PI * (i + 0.5) / ring.size()  # 오른쪽 반원 (적의 불 쪽)에서 감쌈
		ring[i].pos = _jitter(center + Vector2.from_angle(angle) * dark.surround_radius)


## 전투 시작 효과: 교수대 · 칙령 「공포의 기운」 · 「바람 탓」 · 「고개를 들지 마라」 (8-3)
func _start_effects() -> void:
	if beats == null and units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and u.is_active() and _opt(u, "start_blood_2")):  # 장신구 「피 맺힌 반지」
		carried_blood = mini(carried_blood + dark.trinket_blood, blood_max)
	wind_left = roundi(float(edicts.get("wind_excuse", 0.0)))
	var foes: Array[DarkUnit] = []
	for unit in stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.is_active():
			foes.append(unit)
	if foes.is_empty():
		return
	if bonuses.has("weaken_all"):
		for foe in foes:
			add_status(foe, BattleTypes.Status.WEAKEN, 5.0)
		message.emit("교수대의 그림자가 적 모두를 움츠러들게 한다 (약화 5초)")
	elif edicts.has("dread_aura"):
		for foe in foes:
			add_status(foe, BattleTypes.Status.WEAKEN, float(edicts.dread_aura))
		message.emit("공포의 기운이 적 모두를 짓누른다 (약화 %s초)" % sec(float(edicts.dread_aura)))
	elif bonuses.has("weaken_one"):
		add_status(foes[rng.randi_range(0, foes.size() - 1)], BattleTypes.Status.WEAKEN, 5.0)
	if edicts.has("kneel") and foes.size() > 1:  # 무리에서 가장 센 적
		_kneel_to = foes[0]
		for foe in foes:
			if foe.data.max_hp * foe.data.attack > _kneel_to.data.max_hp * _kneel_to.data.attack:
				_kneel_to = foe


## 이 동료 재주의 대기 초
func talent_cooldown(unit: DarkUnit) -> float:
	match unit.talent:
		"trap":
			return dark.trap_cooldown
		"pull":
			return dark.pull_cooldown
		"torch_shot":
			return dark.torch_shot_cooldown
		"grab":
			return dark.grab_cooldown
		"aid":
			return dark.aid_cooldown
		"howl":
			return dark.cry_cooldown
		"drum":
			return dark.drum_cooldown
		"shade":
			return dark.shade_cooldown
	return 0.0


## i번째 시작 자리. 자리가 모자라면 첫 자리 (없으면 기본 자리) 둘레에 고르게
func _spot(spots: PackedVector2Array, i: int, default_spot: Vector2) -> Vector2:
	if i < spots.size():
		return spots[i]
	var center: Vector2 = spots[0] if not spots.is_empty() else default_spot
	return center + Vector2.from_angle(i * 2.4) * 50.0


func _jitter(p: Vector2) -> Vector2:
	var x: float = (rng.randf() - 0.5) * dark.spawn_jitter
	var y: float = (rng.randf() - 0.5) * dark.spawn_jitter
	return clamp_stage(p + Vector2(x, y))


func clamp_stage(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, dark.margin_side, dark.stage_width - dark.margin_side),
			clampf(p.y, dark.margin_top, dark.stage_height - dark.margin_bottom))


func nearest_fire(p: Vector2) -> int:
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
	if beats != null:
		beats.step(dt)
	snatch_cd = maxf(snatch_cd - dt, 0.0)
	flare_cd = maxf(flare_cd - dt, 0.0)
	item_cd = maxf(item_cd - dt, 0.0)
	dazzle = maxf(dazzle - dt, 0.0)
	_tick_exposed(dt)
	_tick_lord_walk(dt)
	if not _hunt_told and _had_companions and lord_hunted() and not is_over():
		_hunt_told = true
		message.emit("동료가 모두 쓰러졌다 — 남은 적이 영주에게 덤빈다!")
		lord_alone.emit()
	_tick_lord_effects(dt)
	arts.step(dt)
	_tick_realm(dt)
	if gimmick != null:
		gimmick.step(dt)
	if menace != null:
		menace.step(dt)
	_tick_defense(dt)
	_tick_guards(dt)
	if check_over():
		return
	for id: String in skill_cd:
		skill_cd[id] = maxf(float(skill_cd[id]) - dt, 0.0)
	_tick_lights(dt)
	for unit in stage_units:
		if unit.role == DarkTypes.Role.TRACKER and not unit.entered and unit.is_active() and time + 0.0001 >= dark.tracker_enter_time:
			unit.entered = true
			message.emit("%s 횃불을 들고 나타났다 — 낚아챈 자리에 횃불을 던진다" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			tracker_arrived.emit(unit)
	for wall in walls:
		wall.life = float(wall.life) - dt
	walls = _keep(walls, func(w: Dictionary) -> bool: return float(w.life) > 0.0001)
	for unit in stage_units:
		if unit.wary and not unit_lit(unit):  # 어둠에 들면 방금 본 손을 잊음
			unit.wary = false
		var before: Vector2 = unit.pos
		_tick_unit(unit, dt)
		if not walls.is_empty():
			_hold_at_wall(unit, before)
		if check_over():
			return
	_push_apart()
	_tick_exclusives(dt)
	_spring_traps()
	_tick_fog(dt)
	_tick_order(dt)
	if string_unit != null and not string_unit.on_stage():
		let_string()
	if check_over():
		return
	no_prey_for = no_prey_for + dt if _no_prey() else 0.0
	if ai_policy != DarkTypes.Policy.NONE:
		_ai_wait -= dt
		if _ai_wait <= 0.0001:
			_ai_wait = dark.ai_interval
			DarkLordAi.act(self, ai_policy)
			check_over()


func _tick_lights(dt: float) -> void:
	_tick_stars(dt)
	if revealed:
		_tick_thrower(dt)
	for i in fires.size():
		var fire: Dictionary = fires[i]
		if not fire.off or bool(fire.get("dead", false)):  # dead = 장치가 끈 불 (2막): 아무도 못 켬
			continue
		fire.off_for = float(fire.off_for) + dt
		if float(fire.get("wet", 0.0)) > 0.0:  # 젖은 화살로 끈 불: N초 뒤 저절로 다시 붙음
			fire["wet"] = float(fire.wet) - dt
			if float(fire.wet) <= 0.0001:
				fire.off = false
				fire.off_for = 0.0
				continue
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
	for light in temp_lights:
		light.life = float(light.life) - dt
		if float(light.life) <= 0.0001 and float(light.get("smoke", 0.0)) > 0.0:  # 화약: 섬광 뒤 연기 = 어둠
			add_dark_zone(light.pos, dark.smoke_radius, float(light.smoke))
	temp_lights = _keep(temp_lights, func(l: Dictionary) -> bool: return float(l.life) > 0.0001)
	for cloud in clouds:  # 구름 그림자: 오른쪽으로 흘러가고, 다 지나가면 왼쪽 끝에서 다시
		cloud.x = float(cloud.x) + dark.cloud_speed * dt
		if float(cloud.x) - float(cloud.w) / 2.0 > dark.stage_width:
			cloud.x = -float(cloud.w) / 2.0


## 장치가 무대의 불을 모두 끔 (빛이 장치뿐인 2막의 무대). 불지기도 다시 못 켬
func kill_fires() -> void:
	for fire in fires:
		fire.off = true
		fire["dead"] = true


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
	if not unit.on_stage() or unit.scenery:  # 거울 같은 세간은 안 움직임
		return
	if unit.fly != Vector2.ZERO:
		_tick_throw(unit, dt)
		if not unit.on_stage():  # 부딪힌 피해로 쓰러짐
			return
	elif unit.leash > 0.0:
		_tick_leash(unit, dt)
	unit.torch_off = maxf(unit.torch_off - dt, 0.0)
	var rate: float = 1.0 / maxf(1.0 - dark.bless_interval_cut, 0.1) if unit.haste > 0.0 else 1.0
	if unit.team == BattleUnit.Team.ENEMY:
		rate *= 1.0 - _smoke_slow(unit.pos)
	unit.attack_cd = maxf(unit.attack_cd - dt * rate, 0.0)
	unit.haste = maxf(unit.haste - dt, 0.0)
	unit.rooted = maxf(unit.rooted - dt, 0.0)
	unit.seized = maxf(unit.seized - dt, 0.0)
	unit.charmed = maxf(unit.charmed - dt, 0.0)
	if unit.has_status(BattleTypes.Status.BLEED):  # 출혈: N초마다 최대 HP의 비율 (방어력 무시)
		unit.bleed_tick -= dt
		if unit.bleed_tick <= 0.0001:
			unit.bleed_tick += dark.bleed_interval
			damage(unit, maxi(roundi(unit.data.max_hp * dark.bleed_hp_ratio), 1), null, {"dot": true})
			if not unit.on_stage():
				return
	unit.tick_statuses(dt)
	if unit == string_unit:  # 실 끌기: 굳어 있어도 끌려감
		_tick_string(unit, dt)
		return
	if unit.frozen > 0.0:  # 굳음: 움직이지도 때리지도 못함
		unit.frozen = maxf(unit.frozen - dt, 0.0)
		return
	if unit.has_status(BattleTypes.Status.STUN):
		return
	if unit.is_ally():
		_act_ally(unit, dt)
		return
	if unit.role == DarkTypes.Role.TRACKER:  # 추적자: 제자리로 가서 섬. 싸우지 않고 달아나지 않음
		if unit.pos.distance_to(unit.post) > 6.0:
			move_to_now(unit, unit.post, dt)
		return
	if unit.puppet > 0.0:  # 꼭두각시: 빛잡이는 횃불을 든 채 찍은 곳 (어둠)으로, 다른 적은 제 편을 침
		unit.puppet = maxf(unit.puppet - dt, 0.0)
		if unit.torch_radius > 0.0:
			move_to_now(unit, unit.puppet_spot, dt)
		else:
			var mate: DarkUnit = null
			for other in stage_units:
				if other != unit and other.team == BattleUnit.Team.ENEMY and other.on_stage() and (mate == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(mate.pos)):
					mate = other
			_act_fighter(unit, mate, dt)
		return
	if unit.fleeing:
		if beats == null or not beats.flee(unit, dt):
			_flee(unit, dt)
		return
	if lord_exposed > 0.0 and _lord_attackers.has(unit) and not unit.ranged:  # 드러난 영주 (C-204)에게 달려듦: 닿으면 _tick_exposed가 한 대
		move_to_now(unit, lord_spot, dt, dark.lord_rush_speed)
		return
	if unit.taunt_left > 0.0:  # 도발 (끌어내기): 그 동료를 쫓음. 역할 · 속삭임보다 먼저
		unit.taunt_left = maxf(unit.taunt_left - dt, 0.0)
		if unit.taunt_by != null and unit.taunt_by.on_stage():
			unit.lured = 0.0
			var lit_now: bool = is_lit(unit.pos)
			if unit.taunt_by.talent_branch == "a" and unit.taunt_lit and not lit_now:  # 등을 맡긴다: 끌려 나와 어둠에 들어서는 순간 굳음
				freeze(unit, dark.pull_back_freeze)
			unit.taunt_lit = lit_now
			_act_fighter(unit, unit.taunt_by, dt)
			return
		unit.taunt_left = 0.0
	if unit.lured > 0.0:  # 속삭임: 불에서 멀어지는 쪽 (왼쪽 어둠)으로
		unit.lured = maxf(unit.lured - dt, 0.0)
		var center: Vector2 = fires[nearest_fire(unit.pos)].pos if not fires.is_empty() else Vector2(dark.stage_width, unit.pos.y)
		var away: Vector2 = (unit.pos - center).normalized() if unit.pos.distance_to(center) > 0.01 else Vector2.LEFT
		move_to_now(unit, unit.pos + Vector2((away.x - 0.8) * 100.0, away.y * 60.0), dt, dark.whisper_speed_mult)
		if not unit_lit(unit) and not in_web(unit.pos):  # 어둠에 닿음: 멈춰 서서 등을 내줌
			unit.lured = 0.0
			unit.charmed = dark.charm_seconds
			freeze(unit, dark.whisper_hold)
			skill_felt.emit(unit, "charm", "홀린 등 ×%s" % String.num(dark.charm_mult, 1))
		return
	if not unit.noticed:  # 먼저 공격 (2-8): 처음 N초는 동료를 못 알아챔 (선제면 더 오래)
		if time + 0.0001 < unnoticed_seconds():
			return
		unit.noticed = true
	if unit.role == DarkTypes.Role.COWARD and defense_mode:  # 성 앞 방어에서는 도망꾼도 영주에게
		unit.hunting = true
	elif unit.role == DarkTypes.Role.COWARD:  # 도망꾼: 싸움이 시작되면 (알아채면) 바로 달아남. 목격자는 아님
		unit.fleeing = true
		unit.coward_run = true
		message.emit("%s 등을 돌려 달아난다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
		return
	if unit.wind_left <= 0.0 and (menace == null or menace.by != unit) and arts.try_small(unit, dt):  # 정예 · 보통 적의 고유 기술
		return
	if unit.role == DarkTypes.Role.PRIEST or unit.role == DarkTypes.Role.TURRET:  # 사제는 서서 기도 · 포탑은 안 움직임
		return
	if unit.wind_left > 0.0:  # 큰 기술을 모으는 중
		return
	if menace != null and menace.by == unit:  # 노리는 중: 그 자리에서 자세를 잡음
		return
	if gimmick != null and gimmick.act(unit, dt):  # 강한 몹의 장치 (C-260)
		return
	if unit.role == DarkTypes.Role.BOSS and unit.noticed and (gimmick == null or gimmick.casts(unit)):  # 강한 몹: N초마다 큰 기술 예고
		unit.wind_cd -= dt
		if unit.wind_cd <= 0.0 and arts.art_of(unit) != "" and arts.start(unit, dark.boss_cast_seconds if unit.data.is_boss else dark.boss_cast_seconds_small):
			return
		if unit.wind_cd <= 0.0:
			unit.wind_left = dark.boss_cast_seconds if unit.data.is_boss else dark.boss_cast_seconds_small
			message.emit("%s 큰 기술을 모은다 (%s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(unit.wind_left)])
			cast_changed.emit(unit, true)
			return
	if defense_mode and not unit.hunting and unit.rooted <= 0.0 and _march_to_door(unit, dt):  # 성 앞 방어: 막는 동료가 없으면 문으로
		return
	if unit.hunting or lord_hunted() or _lord_nearer(unit):  # 동료가 다 쓰러졌거나 (C-204 덧붙임), 마지막으로 혼자 남은 사람 적: 영주 자리로 걸어와 침
		_act_hunt_lord(unit, dt)
		return
	var target: DarkUnit = nearest_foe(unit)
	if gimmick != null:
		target = gimmick.target_for(unit, target)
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
		DarkTypes.Role.POWDER:
			_act_powder(unit, target, dt)
		_:
			_act_fighter(unit, target, dt)


## 적이 동료를 못 알아채는 초 (먼저 공격 5초 · 선제 12초 · 기습당함 0)
func unnoticed_seconds() -> float:
	match start_mode:
		DarkTypes.Start.AMBUSH:
			return dark.ambush_unnoticed
		DarkTypes.Start.ENEMY_FIRST:
			return 0.0
	if _started and lord_solo():  # 영주 혼자: 숨겨 줄 동료가 없음 → 곧 알아채고 덤빔 (사용자 2026-12-23)
		return dark.solo_unnoticed
	return dark.unnoticed_seconds


# ── 동료 (2-4 · 4-2) ──────────────────────────────────

## 동료 한 명의 0.1초: 특성 「겁쟁이」 → 재주 → 끌어내는 중 · 붙잡는 중 → 표적 · 가장 가까운 적 (태도 「기다려라」면 불빛 앞에서 멈춤)
func _act_ally(unit: DarkUnit, dt: float) -> void:
	unit.talent_cd = maxf(unit.talent_cd - dt, 0.0)
	unit.incense_cd = maxf(unit.incense_cd - dt, 0.0)
	unit.counter_wait = maxf(unit.counter_wait - dt, 0.0)
	var foe: DarkUnit = focus_target if focus_target != null and focus_target.on_stage() else nearest_foe(unit)
	if focus_target != null and not focus_target.on_stage():
		focus_target = null
	if unit.data.gear_options.has("h_coward") and unit.hp_ratio() < dark.trait_coward_hp:  # 겁쟁이: HP 30% 아래면 어둠으로 물러남
		_retreat(unit, dt)
		_attack_in_reach(unit)
		return
	if defense_mode and focus_target == null:  # 성 앞 방어: 빠져나가 문으로 가는 적부터 막고, 웨이브 사이에는 막는 줄로 돌아옴
		var loose: DarkUnit = _loose_foe(unit)
		if loose != null:
			foe = loose
		elif foe == null and rest_left > 0.0:
			move_to_now(unit, _guard_post(unit), dt)
			return
	use_role(unit)
	if unit.pulling > 0.0:  # 끌어내기: 도발한 적을 달고 어둠으로 물러남
		unit.pulling = maxf(unit.pulling - dt, 0.0)
		if unit.pulling <= 0.0:
			unit.pull_cut = 0.0
		_retreat(unit, dt)
		_attack_in_reach(unit)
		return
	if unit.grab_target != null:  # 붙잡기: 달아나는 적에게 걸음 ×2로 붙어 기절
		var runner: DarkUnit = unit.grab_target
		if not runner.on_stage() or not (runner.fleeing or act2):
			unit.grab_target = null
		elif unit.pos.distance_to(runner.pos) > unit.attack_range:
			move_to_now(unit, runner.pos, dt, dark.grab_speed)
			return
		else:
			add_status(runner, BattleTypes.Status.STUN, dark.grab_stun)
			runner.seized = dark.grab_stun
			var was: Vector2 = runner.pos
			if unit.talent_branch == "a":  # 남의 목: 어둠 속으로 끌고 옴
				runner.pos = clamp_stage(runner.pos + _away_from_light(runner.pos) * dark.grab_drag)
			elif unit.talent_branch == "b":  # 빚 독촉: 큰 피해 · 사람 적이면 금화 +
				damage(runner, maxi(roundi(unit.data.attack * dark.grab_debt_power * dark.deal_mult), 1), unit, {"grab": true})
				if runner.data.humanoid:
					bonus_gold += dark.grab_debt_gold
			role_used.emit(unit, "grab", {"target": runner, "from": was, "branch": unit.talent_branch})
			message.emit("%s %s 붙잡았다 (기절 %s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), BattleTypes.josa(runner.get_display_name(), "을", "를"), sec(dark.grab_stun)])
			unit.grab_target = null
			try_attack(unit, runner)
			return
	if foe == null:
		return
	var d: float = unit.pos.distance_to(foe.pos)
	if hold and hold_open and _in_light(unit.pos):  # 기다려라: 불빛 안에 있으면 물러남 (손이 닿는 적은 치면서) → 적을 끌어냄
		_retreat(unit, dt)
		_attack_in_reach(unit)
		return
	if d <= unit.attack_range:
		try_attack(unit, foe)
		return
	if hold and hold_open:  # 기다려라: 불빛 가장자리에서 멈춤
		var ahead: Vector2 = unit.pos + (foe.pos - unit.pos) / d * (minf(unit.speed * dt, d) + dark.hold_margin)
		if _in_light(ahead):
			return
	if unit == cornered and corner_holds:
		return
	move_to_now(unit, foe.pos, dt)


## 손이 닿는 가장 가까운 적이 있으면 공격 (물러나는 중에도)
func _attack_in_reach(unit: DarkUnit) -> void:
	var foe: DarkUnit = nearest_foe(unit)
	if foe != null and unit.pos.distance_to(foe.pos) <= unit.attack_range:
		try_attack(unit, foe)


## 빛 안인가 (새벽빛은 빼고: 동료가 「기다려라」로 피하는 것은 적의 불 · 달빛)
func _in_light(p: Vector2) -> bool:
	if p.x < left_dark or in_dark_zone(p):
		return false
	return not lights_at(p).is_empty()


## 가까운 어둠으로 물러남: 이미 어둠이면 제자리. 달빛이면 가장 가까운 구름 그림자로, 아니면 비추는 빛에서 멀어지는 쪽 (왼쪽으로 치우쳐)
func _retreat(unit: DarkUnit, dt: float) -> void:
	if not _in_light(unit.pos):
		return
	var around: Array[Dictionary] = lights_at(unit.pos)
	var only_moon: bool = around.all(func(l: Dictionary) -> bool: return int(l.kind) == DarkTypes.Light.MOON)
	if only_moon and not clouds.is_empty():
		var best_x: float = float(clouds[0].x)
		for cloud in clouds:
			if absf(float(cloud.x) - unit.pos.x) < absf(best_x - unit.pos.x):
				best_x = float(cloud.x)
		move_to_now(unit, Vector2(best_x, unit.pos.y), dt)
		return
	var center: Vector2 = around[0].pos
	for light in around:
		if int(light.kind) != DarkTypes.Light.MOON:
			center = light.pos
			break
	var away: Vector2 = (unit.pos - center).normalized() if unit.pos.distance_to(center) > 0.01 else Vector2.LEFT
	move_to_now(unit, unit.pos + (away + Vector2.LEFT * 0.8).normalized() * 80.0, dt)


## 이름 부르기가 있는 전투인가 (C-223): 서장 (배우는 중) · 시작 전투에는 없음
func calls_open() -> bool:
	return dark.calls_per_battle > 0 and not kind in ["prologue", "opening"]


## 부를 수 있는 횟수를 채움 (전투 시작 · 방어전의 웨이브마다): 동료가 많을수록 여러 번, 같은 동료는 한 번
func refill_calls() -> void:
	var mates: int = 0
	for unit in stage_units:
		if unit.is_ally():
			unit.called = false
			mates += 1 if unit.talent != "" else 0
	calls_left = dark.calls_per_battle + maxi(mates - dark.calls_crowd, 0) if calls_open() else 0


## 이 동료를 지금 부를 수 없는 이유 ("" = 부를 수 있음). 쓸 대상이 있는지는 불러 봐야 앎 (call_ally)
func call_block_reason(unit: DarkUnit) -> String:
	if not _started or is_over() or not calls_open():
		return "지금은 부를 수 없어요"
	if unit == null or not unit.is_ally() or unit.talent == "":
		return "부를 재주가 없어요"
	if gimmick != null and gimmick.calls_each():
		if gimmick.was_called(unit):
			return "이 동료의 약속은 이미 외쳤어요"
		if gimmick.call_wait() > 0.0:
			return "약속은 하나씩 (%d초)" % ceili(gimmick.call_wait())
	elif unit.data.star >= 4:  # ★4 (2막): 전투에 한 번이 아니라 쉬었다 다시. 여럿을 불러 두면 다음 스킬에 함께 이어짐
		if unit.call_rest > 0.0:
			return "다시 부르기까지 %d초" % ceili(unit.call_rest)
	elif calls_left <= 0:
		return "이번 웨이브에서는 이미 불렀어요" if defense_mode else "이번 전투에서는 이미 불렀어요"
	elif unit.called:
		return "%s 이미 불렀어요 (남은 부르기 %d번)" % [BattleTypes.josa(unit.get_display_name(), "은", "는"), calls_left]
	if not unit.on_stage():
		return "쓰러져서 못 와요"
	if unit.is_held():
		return "굳어서 못 움직여요"
	return ""


## 이름 부르기: 대기와 상관없이 재주를 바로 씀. 못 부르면 이유를 돌려주고 ("" = 나감), 재주가 나갔을 때만 횟수가 줆
func call_ally(unit: DarkUnit) -> String:
	var block: String = call_block_reason(unit)
	if block != "":
		return block
	var freed: bool = gimmick != null and gimmick.called(unit)
	if not use_role(unit, true) and not freed and unit.data.star < 4:  # ★4는 재주를 쓸 데가 없어도 이어 쓰기가 열림
		return String(DarkTypes.CALL_MISS.get(unit.talent, "지금은 쓸 데가 없어요"))
	if unit.data.star >= 4:
		unit.call_rest = dark.link_rest
	elif gimmick == null or not gimmick.calls_each():
		calls_left -= 1
		unit.called = true
	if unit.data.star >= 4:
		if link_left > 0.0 and link_unit != null and link_unit != unit:
			_links[link_unit] = link_left
		_links.erase(unit)
		link_unit = unit
		link_left = dark.link_seconds
	ally_called.emit(unit)
	changed.emit()
	return ""


# ── 4성 · 5성 (2막 시험판) ─────────────────────────────

## 이름을 부른 ★4 동료와 이어진 남은 초: 그 안에 쓰는 다음 스킬에 따라붙음
var link_unit: DarkUnit = null
var link_left: float = 0.0
## 그 앞에 불러 아직 안 이어진 동료들: 동료 → 남은 초. 다음 스킬 하나에 모두 함께 이어짐
var _links: Dictionary = {}
## 붉은 갓을 내린 뒤 남은 초 (낚아채기가 세짐)
var still_left: float = 0.0
## 5성의 약속이 이어지는 남은 초: 숲 (덫에 걸린 적은 어둠) · 대신 맞기 · 빛 멈춤 · 함께 낚아채기
var vow_shade: float = 0.0
var vow_guard: float = 0.0
var vow_guard_by: DarkUnit = null
var vow_blind: float = 0.0
## 점령한 땅의 등을 끌 수 있는 밤인가 · 이 전투에서 껐나 (런이 깃발로 적음) / 요새의 빛 0 ~ 3: 클수록 요새의 장치가 빨라짐 (1 = 보통)
var stills: bool = false
var still_used: bool = false
var fort_light: int = 1
var vow_grab: float = 0.0
var _vow_grabbing: bool = false


func _tick_stars(dt: float) -> void:
	link_left = maxf(link_left - dt, 0.0)
	still_left = maxf(still_left - dt, 0.0)
	for waiting: DarkUnit in _links.keys():
		_links[waiting] = float(_links[waiting]) - dt
		if float(_links[waiting]) <= 0.0 or not waiting.on_stage():
			_links.erase(waiting)
	for unit in stage_units:
		unit.call_rest = maxf(unit.call_rest - dt, 0.0)
	vow_shade = maxf(vow_shade - dt, 0.0)
	vow_guard = maxf(vow_guard - dt, 0.0)
	vow_blind = maxf(vow_blind - dt, 0.0)
	vow_grab = maxf(vow_grab - dt, 0.0)


## 스킬에 「닿은 적」 셋까지: 찍은 적 → 자리 둘레의 적 → 노리는 적 → 가장 가까운 적
func _touched_foes(target: DarkUnit, spot: Vector2) -> Array[DarkUnit]:
	var out: Array[DarkUnit] = []
	if target != null and not target.is_ally() and target.on_stage():
		out.append(target)
	var at: Vector2 = target.pos if target != null else spot
	if at.x >= 0.0:
		for unit in stage_units:
			if not unit.is_ally() and unit.on_stage() and not unit.scenery and not out.has(unit) and unit.pos.distance_to(at) <= dark.link_reach:
				out.append(unit)
	if out.is_empty() and menace != null and menace.by != null and menace.by.on_stage():
		out.append(menace.by)
	if out.is_empty() and link_unit != null and nearest_foe(link_unit) != null:
		out.append(nearest_foe(link_unit))
	return out.slice(0, 3)


## 이 동료의 이어 쓰기가 남은 초 (카드에 보임)
func link_of(unit: DarkUnit) -> float:
	return link_left if unit == link_unit else float(_links.get(unit, 0.0))


## 부른 동료 모두가 이 스킬에 이어서 움직임
func _follow_skill(target: DarkUnit, spot: Vector2) -> void:
	var mates: Array[DarkUnit] = []
	mates.assign(_links.keys())
	if link_left > 0.0 and link_unit != null:
		mates.append(link_unit)
	mates.assign(mates.filter(func(u: DarkUnit) -> bool: return u.on_stage()))
	if mates.is_empty():
		return
	var foes: Array[DarkUnit] = _touched_foes(target, spot)
	if foes.is_empty():
		return
	link_left = 0.0
	_links.clear()
	for mate in mates:
		_follow_one(mate, foes.filter(func(u: DarkUnit) -> bool: return u.on_stage()))


func _follow_one(mate: DarkUnit, foes: Array[DarkUnit]) -> void:
	if foes.is_empty():
		return
	for foe in foes:
		match mate.talent:
			"trap":
				traps.append({"pos": foe.pos, "root": DarkRules.by_star_f(dark.trap_root, 2), "branch": "", "attack": mate.data.attack})
			"pull":
				foe.taunt_by = mate
				foe.taunt_left = dark.link_taunt
				foe.noticed = true
			"torch_shot":
				if foe.torch_radius > 0.0 and foe.torch_off <= 0.0:
					foe.torch_off = dark.torch_shot_seconds
				else:
					add_status(foe, BattleTypes.Status.VULNERABLE, dark.link_taunt, 30)
			"grab":
				if foe.data.is_boss:  # 강적은 안 끌려옴: 대신 틈이 벌어짐
					add_status(foe, BattleTypes.Status.VULNERABLE, dark.link_taunt, 30)
				elif foe == foes[0]:
					foe.pos = clamp_stage(foe.pos + _dark_dir(foe.pos, dark.link_drag) * dark.link_drag)
					freeze(foe, 0.5)
			"aid":
				add_dark_zone(foe.pos, dark.link_shade, dark.link_shade_seconds)
			"howl":
				if foe.data.is_boss:
					add_status(foe, BattleTypes.Status.WEAKEN, dark.link_taunt)
				else:
					var away: Vector2 = (foe.pos - foes[0].pos).normalized() if foe != foes[0] else Vector2.RIGHT
					foe.pos = clamp_stage(foe.pos + away * dark.link_scatter)
					freeze(foe, 0.8)
			"drum":
				add_status(foe, BattleTypes.Status.WEAKEN, dark.link_taunt)
			"shade":
				add_dark_zone(foe.pos, dark.link_shade, dark.link_shade_seconds)
	role_used.emit(mate, "link", {"target": foes[0]})
	message.emit("%s 이어서 움직인다" % BattleTypes.josa(mate.get_display_name(), "이", "가"))


## 5성의 약속을 지금 못 쓰는 까닭 ("" = 쓸 수 있음)
func vow_block(unit: DarkUnit) -> String:
	if unit == null or unit.data.star < 5:
		return "아직 그런 약속은 없어요"
	if not _started or is_over() or not unit.on_stage():
		return "지금은 쓸 수 없어요"
	return "" if unit.vow_ready and not unit.vow_used else "오늘 밤은 이미 썼어요"


## 5성: 밤에 한 번 규칙을 어김 (동료 카드를 꾹 누름)
func use_vow(unit: DarkUnit) -> String:
	var why: String = vow_block(unit)
	if why != "":
		return why
	unit.vow_used = true
	match unit.talent:
		"trap":
			vow_shade = dark.vow_seconds
			for foe in stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.scenery).slice(0, 3):
				traps.append({"pos": foe.pos, "root": DarkRules.by_star_f(dark.trap_root, 2), "branch": "", "attack": unit.data.attack})
		"pull":
			vow_guard = dark.vow_seconds
			vow_guard_by = unit
		"torch_shot":
			_still_lights(dark.vow_seconds)
		"grab":
			vow_grab = dark.vow_seconds
		"aid":
			var lord: BattleUnit = get_lord()
			if lord != null:
				lord.heal(roundi(lord.data.max_hp * dark.vow_heal))
	ally_called.emit(unit)
	message.emit("%s의 약속" % unit.get_display_name())
	changed.emit()
	return ""


## 그 동료의 약속이 이어지는 남은 초 (카드에 보임)
func vow_left(unit: DarkUnit) -> float:
	if not unit.vow_used:
		return 0.0
	match unit.talent:
		"trap":
			return vow_shade
		"pull":
			return vow_guard
		"torch_shot":
			return vow_blind
		"grab":
			return vow_grab
	return 0.0


## 모든 빛이 멈춤 (새벽빛만 남음): 모닥불 · 횃불 · 달빛 · 성광 · 탐조등 · 강적 장치의 빛
func _still_lights(seconds: float) -> void:
	vow_blind = maxf(vow_blind, seconds)
	for other in stage_units:
		if not other.is_ally():
			other.torch_off = maxf(other.torch_off, seconds)


## 점령한 땅의 등 끄기 (2막, 밤에 한 번)를 지금 못 쓰는 까닭 ("" = 쓸 수 있음)
func still_block() -> String:
	if not stills:
		return "갓을 내릴 등이 없어요"
	if still_used:
		return "이 싸움에서는 이미 내렸어요"
	if gimmick != null and gimmick.still_waste() != "":
		return gimmick.still_waste()
	return "" if _started and not is_over() else "지금은 쓸 수 없어요"


func use_still() -> String:
	var why: String = still_block()
	if why != "":
		return why
	still_used = true
	still_left = dark.still_seconds
	if gimmick != null and gimmick.stilled():  # 백야등은 한 칸만 (마지막 싸움을 건너뛰지 않게)
		changed.emit()
		return ""
	_still_lights(dark.still_seconds)
	message.emit("먼 땅의 등에 붉은 갓이 내려온다 — %s초 동안 모든 빛이 멈춘다" % sec(dark.still_seconds))
	changed.emit()
	return ""


## 그 스킬을 지금 끼고 있나 (배웠어도 안 꼈으면 안내하지 않음). 내던지기 dh_tether · 사냥 순서 dh_mark · 실 끌기 dh_puppet
func can_throw() -> bool:
	return lord_skills.any(func(s: SkillData) -> bool: return s.id == "dh_tether")


func can_order() -> bool:
	return orders and lord_skills.any(func(s: SkillData) -> bool: return s.id == "dh_mark")


func can_string() -> bool:
	return strings and lord_skills.any(func(s: SkillData) -> bool: return s.id == "dh_puppet")


## 지금 부를 만한 동료 하나 (카드가 반짝임, 없으면 null). 보기만 하고 아무것도 안 바꿈
func call_hint() -> DarkUnit:
	if gimmick != null and gimmick.call_hint() != null and call_block_reason(gimmick.call_hint()) == "":
		return gimmick.call_hint()
	if gimmick != null and gimmick.calls_each():
		return null
	if not calls_open():
		return null
	for id in DarkTypes.CALL_HINT_ORDER:
		for unit in stage_units:
			if unit.talent == id and call_block_reason(unit) == "" and _worth_calling(unit):
				return unit
	return null


## 이 동료를 지금 부르면 전투에 도움이 되나: 재주가 한참 뒤에야 다시 차고, 바로 쓸 곳이 있을 때만
func _worth_calling(unit: DarkUnit) -> bool:
	if unit.talent_cd <= dark.call_hint_wait and not (unit.talent == "trap" and unit.traps_left <= 0):
		return false
	match unit.talent:
		"aid":  # 위급한 동료 · 일으킬 수 있는 동료
			return _ally_in_danger() or (unit.talent_branch == "b" and not unit.revive_used \
					and stage_units.any(func(u: DarkUnit) -> bool: return u.is_ally() and u != unit and u.hp <= 0 and not u.escaped))
		"grab":  # 목격자가 달아나는 중
			return unit.grab_target == null and (_grab_runner(unit) != null or _thrower != null or (act2 and no_prey_for >= dark.call_hint_no_prey and _grab_pick(unit) != null))
		"trap":  # 위급한 동료가 있는데 근접 적이 아직 다가오는 중 (이미 붙은 적은 묶어도 때림)
			var foe: DarkUnit = nearest_foe(unit)
			if foe == null or foe.rooted > 0.0 or foe.attack_range > dark.trap_distance or not _ally_in_danger():
				return false
			var gap: float = unit.pos.distance_to(foe.pos)
			return gap > foe.attack_range + dark.trap_radius and gap <= dark.trap_distance * 2.0 and _trap_spot(unit, foe).x >= 0.0
		"torch_shot":  # 낚아챌 적이 없는데, 그 횃불만 끄면 어두워짐
			var bearer: DarkUnit = _torch_pick(unit)
			return bearer != null and no_prey_for >= dark.call_hint_no_prey and not in_dawn(bearer.pos) and lights_at(bearer.pos).size() <= 1
		"pull":  # 낚아챌 적이 없음
			return no_prey_for >= dark.call_hint_no_prey and unit.pulling <= 0.0 and not _pull_picks(unit, true).is_empty()
		"howl":  # 2막 동료 셋: 울음을 들을 적이 둘 이상
			return stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.data.is_boss and not u.scenery \
					and u.pos.distance_to(unit.pos) <= dark.cry_radius).size() >= 2
		"drum":  # 동료가 위급하거나 강적과 싸우는 중
			return nearest_foe(unit) != null and (_ally_in_danger() or stage_units.any(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and u.data.is_boss and u.noticed))
		"shade":  # 낚아챌 적이 없음
			return no_prey_for >= dark.call_hint_no_prey and nearest_foe(unit) != null
	return false


func _ally_in_danger() -> bool:
	return stage_units.any(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage() and u.hp_ratio() < dark.call_hint_hp)


## 어둠 속에 낚아챌 적이 하나도 없나 (장치의 AI가 씀)
func dark_foes_none() -> bool:
	return _no_prey()


## 어둠 속 (거미줄 밖)에 적이 하나도 없음 = 영주의 손이 갈 곳이 없음 (본모습이면 불빛 안도 되니 아님)
func _no_prey() -> bool:
	return true_form_left <= 0.0 and not stage_units.any(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not unit_lit(u) and not in_web(u.pos))


## 재주 쓰기 (4-2 · 4-5). forced = 이름을 부름 (C-223): 대기를 안 보고, 헛일이 안 되게 조건도 느슨함. 썼으면 true
func use_role(unit: DarkUnit, forced: bool = false) -> bool:
	if unit == null or not unit.is_ally() or not unit.on_stage() or unit.is_held() or unit.talent == "":
		return false
	var star: int = unit.talent_star
	if unit.talent == "aid":  # 엘린은 재주가 둘: 응급 처치 (대기 8초) · 향 피우기 (대기 18초)
		var used: bool = false
		if forced or unit.incense_cd <= 0.0001:
			used = _incense(unit)
		if (forced or unit.talent_cd <= 0.0001) and _first_aid(unit, forced):
			used = true
			_encore(unit)
		return used
	if not forced and unit.talent_cd > 0.0001:
		return false
	var done: bool = false
	match unit.talent:
		"trap":
			done = _lay_trap(unit, star, forced)
		"pull":
			done = _pull(unit, star, forced)
		"torch_shot":
			done = _torch_shot(unit)
		"grab":
			done = _grab(unit, forced)
		"howl":
			done = _cry(unit)
		"drum":
			done = _drum(unit)
		"shade":
			done = _shade(unit)
	if done:
		unit.talent_cd = talent_cooldown(unit)
		_encore(unit)
		changed.emit()
	return done


## 울음 (그레이, 2막 시험판): 가까운 짐승과 늑대인간이 굳음. 갈래 「무리의 목소리」면 사람 적도
func _cry(unit: DarkUnit) -> bool:
	var heard: int = 0
	for foe in stage_units:
		if foe.is_ally() or not foe.on_stage() or foe.data.is_boss or foe.pos.distance_to(unit.pos) > dark.cry_radius:
			continue
		if foe.data.faction in ["beast", "werewolf"]:
			freeze(foe, dark.cry_beast)
		elif unit.talent_branch == "a":
			freeze(foe, dark.cry_human)
		elif act2 and not foe.scenery:  # 2막: 갈래가 없어도 사람과 드워프 · 망자가 잠깐 움찔함
			freeze(foe, dark.cry_human / 2.0)
		else:
			continue
		heard += 1
	if heard > 0:
		role_used.emit(unit, "howl", {"count": heard})
	return heard > 0


## 방패 그늘 (그림발트, 2막 시험판): 등 뒤에 어둠. 갈래 「깊은 그늘」이면 넓고, 「세워 둔 문」이면 오래
func _shade(unit: DarkUnit) -> bool:
	if nearest_foe(unit) == null:
		return false
	var at: Vector2 = clamp_stage(unit.pos + Vector2(-45.0, 0.0))
	add_dark_zone(at, dark.shade_radius * (1.4 if unit.talent_branch == "a" else 1.0), dark.shade_seconds * (1.6 if unit.talent_branch == "b" else 1.0))
	role_used.emit(unit, "shade", {"at": at})
	return true


## 북소리 (로완, 2막 시험판): 동료 모두 공격 +. 갈래 「느린 박자」면 가까운 적 둘이 굳고, 「진군 박자」면 더 세고 오래
func _drum(unit: DarkUnit) -> bool:
	var foe: DarkUnit = nearest_foe(unit)
	if foe == null:
		return false
	var fast: bool = unit.talent_branch == "b"
	for mate in stage_units:
		if mate.is_ally() and mate.on_stage():
			mate.remove_status(BattleTypes.Status.ATK_UP)
			add_status(mate, BattleTypes.Status.ATK_UP, dark.drum_seconds * (1.4 if fast else 1.0), roundi(dark.drum_attack * (1.6 if fast else 1.0)))
	if unit.talent_branch == "a":
		var near: Array[DarkUnit] = stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.data.is_boss)
		near.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return a.pos.distance_to(unit.pos) < b.pos.distance_to(unit.pos))
		for slow in near.slice(0, 2):
			freeze(slow, dark.drum_slow)
	role_used.emit(unit, "drum", {})
	return true


## 동료의 낮 (C-309): 재주를 쓴 직후 한 번만 대기를 비움
func _encore(unit: DarkUnit) -> void:
	if not unit.encore:
		return
	unit.encore = false
	unit.talent_cd = 0.0
	if unit.talent == "trap":
		unit.traps_left += 1
	message.emit("%s 낮의 기운이 남아 재주를 한 번 더 쓴다" % BattleTypes.josa(unit.get_display_name(), "은", "는"))


## 덫 놓기: 가장 가까운 적 쪽 어둠에 (_trap_spot). 밟으면 피해 · 기절 · 발 묶임 (C-263). called (이름을 부름)면 덫이 떨어졌어도 하나 더
func _lay_trap(unit: DarkUnit, star: int, called: bool = false) -> bool:
	if unit.traps_left <= 0 and not called:
		return false
	var foe: DarkUnit = nearest_foe(unit)
	if foe == null:
		return false
	var spot: Vector2 = Vector2(-1, -1)
	if unit.talent_branch == "b":  # 터지는 덫: 불빛 안으로 던져 깖 (가장 가까운 적 바로 앞, 던지는 거리 안)
		spot = clamp_stage(unit.pos + (foe.pos - unit.pos).normalized() * minf(unit.pos.distance_to(foe.pos) - dark.trap_radius, dark.trap_throw))
	else:
		spot = _trap_spot(unit, foe)
		if spot.x < 0.0 and act2 and called:  # 2막: 온통 환한 판에서도 이름을 부르면 적 앞에 놓음
			spot = clamp_stage(unit.pos + (foe.pos - unit.pos).limit_length(dark.trap_distance))
		if spot.x < 0.0:
			return false
	unit.traps_left = maxi(unit.traps_left - 1, 0)
	var root: float = dark.trap_tame_root if unit.talent_branch == "a" else DarkRules.by_star_f(dark.trap_root, star)
	traps.append({"pos": spot, "root": root, "branch": unit.talent_branch, "attack": unit.data.attack})
	role_used.emit(unit, "trap", {"at": spot})
	message.emit("%s 덫을 놓았다 (남은 덫 %d)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), unit.traps_left])
	return true


## 덫을 놓을 어둠: 80 지점 (적이 더 가까우면 그 적 앞)부터 발밑까지 당겨 봄. 없으면 (−1, −1)
func _trap_spot(unit: DarkUnit, foe: DarkUnit) -> Vector2:
	var way: Vector2 = foe.pos - unit.pos
	var far: float = minf(dark.trap_distance, maxf(way.length() - dark.trap_radius * 0.5, 0.0))
	for i in 5:
		var spot: Vector2 = clamp_stage(unit.pos + way.normalized() * far * (1.0 - i / 4.0))
		if not is_lit(spot):
			return spot
	return Vector2(-1, -1)


## 덫을 밟은 적: 피해 (놓은 사람 공격력 × trap_power) + 잠깐 기절 + 발 묶임 (못 움직임, 기절이 풀리면 공격은 함). 추적자도 걸림
func _spring_traps() -> void:
	if traps.is_empty():
		return
	var left: Array[Dictionary] = []
	for trap in traps:
		var caught: DarkUnit = null
		for unit in stage_units:
			if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.scenery and unit.pos.distance_to(trap.pos) < dark.trap_radius:
				caught = unit
				break
		if caught == null:
			left.append(trap)
			continue
		caught.rooted = maxf(caught.rooted, float(trap.root))
		caught.noticed = true
		var was: Vector2 = caught.pos
		match String(trap.get("branch", "")):
			"a":  # 길들인 이빨: 늑대가 물고 어둠 쪽으로 끌어옴
				caught.pos = clamp_stage(caught.pos + _away_from_light(caught.pos) * dark.trap_tame_pull)
			"b":  # 터지는 덫: 피해 + 주변 적 기절
				var near: Array[DarkUnit] = []
				for other in stage_units:
					if other != caught and other.team == BattleUnit.Team.ENEMY and other.on_stage() and other.pos.distance_to(trap.pos) < dark.trap_blast_radius:
						near.append(other)
				near.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return a.pos.distance_squared_to(trap.pos) < b.pos.distance_squared_to(trap.pos))
				for i in mini(near.size(), dark.trap_blast_count):
					add_status(near[i], BattleTypes.Status.STUN, dark.trap_blast_stun)
		var power: float = dark.trap_blast_power if String(trap.get("branch", "")) == "b" else dark.trap_power
		if float(trap.get("attack", 0)) > 0.0:  # 놓은 사람이 있는 덫 (방어전 준비 「함정」은 발만 묶음)
			add_status(caught, BattleTypes.Status.STUN, dark.trap_stun)
			damage(caught, maxi(roundi(float(trap.attack) * power * dark.deal_mult), 1), null, {"trap": true})
		role_used.emit(null, "snap", {"target": caught, "at": trap.pos, "from": was, "branch": String(trap.get("branch", ""))})
		message.emit("%s 덫을 밟았다 (발 묶임 %s초)" % [BattleTypes.josa(caught.get_display_name(), "이", "가"), sec(float(trap.root))])
	traps = left


## 끌어내기: 가장 가까운 불빛 안의 적 N명을 도발 → 어둠으로 물러남. 그동안 받는 피해 −. called (이름을 부름)면 거리를 안 봄
func _pull(unit: DarkUnit, star: int, called: bool = false) -> bool:
	var lit_foes: Array[DarkUnit] = _pull_picks(unit, called)
	if lit_foes.is_empty():
		return false
	lit_foes.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return unit.pos.distance_squared_to(a.pos) < unit.pos.distance_squared_to(b.pos))
	var count: int = mini(DarkRules.by_star_i(dark.pull_count, star), lit_foes.size())
	for i in count:
		lit_foes[i].taunt_by = unit
		lit_foes[i].taunt_lit = true
		lit_foes[i].pulled = true
		lit_foes[i].taunt_left = dark.pull_seconds
		lit_foes[i].noticed = true
	unit.pulling = dark.pull_seconds
	unit.pull_cut = DarkRules.by_star_f(dark.pull_cut, star)
	role_used.emit(unit, "pull", {"target": lit_foes[0], "all": lit_foes.slice(0, count)})
	message.emit("%s 적 %d명을 끌어낸다" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), count])
	return true


## 끌어낼 수 있는 적들: 불빛 안 · 거미줄 안 (C-259: 빛 없는 숲에서도 나가게)
func _pull_picks(unit: DarkUnit, called: bool) -> Array[DarkUnit]:
	var lit_foes: Array[DarkUnit] = []
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.on_stage() and not other.scenery and not other.fleeing and other.role != DarkTypes.Role.TRACKER \
				and other.taunt_left <= 0.0 and (called or unit.pos.distance_to(other.pos) <= dark.pull_reach) and (is_lit(other.pos) or in_web(other.pos) or (act2 and called)):
			lit_foes.append(other)
	return lit_foes


## 횃불 쏘기: 가장 가까운 든 횃불을 쏴 떨어뜨림 (N초 꺼짐)
func _torch_shot(unit: DarkUnit) -> bool:
	var best: DarkUnit = _torch_pick(unit)
	if best == null:
		if unit.talent_branch == "a":  # 젖은 화살: 든 횃불이 없으면 모닥불도 쏴서 잠깐 끔
			for fire in fires:
				if int(fire.kind) == DarkTypes.Light.CAMPFIRE and not fire.off and float(fire.get("wet", 0.0)) <= 0.0:
					fire.off = true
					fire.off_for = 0.0
					fire["wet"] = dark.wet_arrow_seconds
					role_used.emit(unit, "douse", {"at": fire.pos})
					message.emit("%s 젖은 화살로 모닥불을 껐다 (%s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(dark.wet_arrow_seconds)])
					return true
		return _open_shot(unit)
	best.torch_off = 9999.0 if unit.talent_branch == "a" else dark.torch_shot_seconds  # 젖은 화살: 떨군 횃불은 다시 못 주움
	if unit.talent_branch == "b":  # 정확한 셈: 횃불을 놓친 적 취약
		add_status(best, BattleTypes.Status.VULNERABLE, dark.count_vulnerable_seconds, dark.count_vulnerable_pct)
	role_used.emit(unit, "torch", {"target": best, "branch": unit.talent_branch})
	_quiver_blood(unit)
	message.emit("%s %s의 횃불을 쏴 떨어뜨렸다 (%s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), best.get_display_name(), sec(dark.torch_shot_seconds)])
	return true


## 2막: 쏠 횃불이 없는 판에서는 가장 가까운 적의 빈틈을 쏨 (취약)
func _open_shot(unit: DarkUnit) -> bool:
	var foe: DarkUnit = nearest_foe(unit) if act2 else null
	if foe == null or foe.has_status(BattleTypes.Status.VULNERABLE):
		return false
	add_status(foe, BattleTypes.Status.VULNERABLE, dark.link_taunt, 30)
	role_used.emit(unit, "link", {"target": foe})
	message.emit("%s %s의 빈틈을 쐈다 (취약 %s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), foe.get_display_name(), sec(dark.link_taunt)])
	return true


## 가장 가까운 든 횃불 (켜진 것)
func _torch_pick(unit: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.on_stage() and other.torch_radius > 0.0 and other.torch_off <= 0.0:
			if best == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(best.pos):
				best = other
	return best


## 붙잡기: 달아나는 적 (가장 가까운)을 쫓기 시작
func _grab(unit: DarkUnit, forced: bool = false) -> bool:
	var best: DarkUnit = _grab_pick(unit)
	if best == null or (not forced and not best.fleeing and unit.pos.distance_to(best.pos) > dark.grab_reach):  # 2막의 안 달아나는 적: 스스로는 가까울 때만
		return false
	unit.grab_target = best
	return true


## 붙잡을 적: 달아나는 적 → (2막) 횃불을 던지려는 적 → 횃불 든 적 → 가까운 부하
func _grab_pick(unit: DarkUnit) -> DarkUnit:
	var runner: DarkUnit = _grab_runner(unit)
	if runner != null or not act2:
		return runner
	if _thrower != null and _thrower.on_stage():
		return _thrower
	if _torch_pick(unit) != null and not _torch_pick(unit).data.is_boss:
		return _torch_pick(unit)
	var best: DarkUnit = null
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.on_stage() and not other.data.is_boss and not other.scenery and not other.is_held():
			if best == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(best.pos):
				best = other
	return best


func _grab_runner(unit: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.on_stage() and other.fleeing and not other.has_status(BattleTypes.Status.STUN):
			if best == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(best.pos):
				best = other
	return best


## 응급 처치: HP 비율이 가장 낮은 동료 (기준 아래일 때) +N. called (이름을 부름)면 조금만 다쳤어도 · 쓰러진 동료를 일으킬 수 있으면 그것부터
func _first_aid(unit: DarkUnit, called: bool = false) -> bool:
	var worst: DarkUnit = null
	var raise: bool = called and unit.talent_branch == "b" and not unit.revive_used \
			and stage_units.any(func(u: DarkUnit) -> bool: return u.is_ally() and u != unit and u.hp <= 0 and not u.escaped)
	for other in stage_units:
		if not raise and other.is_ally() and other.on_stage() and other.hp_ratio() < (1.0 if called else dark.aid_hp_ratio):
			if worst == null or other.hp_ratio() < worst.hp_ratio():
				worst = other
	if worst == null:
		if unit.talent_branch == "b" and not unit.revive_used:  # 살아 계시죠: 전투에 한 번, 쓰러진 동료를 일으킴
			for other in stage_units:
				if other.is_ally() and other != unit and other.hp <= 0 and not other.escaped:
					unit.revive_used = true
					other.hp = maxi(roundi(other.data.max_hp * dark.aid_revive_ratio), 1)
					unit.talent_cd = dark.aid_cooldown
					role_used.emit(unit, "revive", {"target": other})
					message.emit("%s: 「살아 계시죠?」 — %s 다시 일어섰다 (HP %d)" % [unit.get_display_name(), BattleTypes.josa(other.get_display_name(), "이", "가"), other.hp])
					return true
		return false
	var healed: int = worst.heal(dark.aid_heal)
	unit.talent_cd = dark.aid_cooldown
	role_used.emit(unit, "aid", {"target": worst})
	message.emit("%s 응급 처치: %s HP +%d" % [unit.get_display_name(), worst.get_display_name(), healed])
	return true


## 향 피우기: 적이 가장 많은 고정 빛의 (동료 쪽) 가장자리에 어둠 구역
func _incense(unit: DarkUnit) -> bool:
	var best: int = -1
	var best_count: int = 0
	for i in fires.size():
		if bool(fires[i].off):
			continue
		var count: int = 0
		for other in stage_units:
			if other.team == BattleUnit.Team.ENEMY and other.on_stage() and other.pos.distance_to(fires[i].pos) < float(fires[i].radius):
				count += 1
		if count > best_count:
			best_count = count
			best = i
	if best < 0:
		return false
	var center: Vector2 = fires[best].pos
	var toward: Vector2 = (unit.pos - center).normalized() if unit.pos.distance_to(center) > 0.01 else Vector2.LEFT
	add_dark_zone(center + toward * float(fires[best].radius))
	dark_zones[-1]["incense"] = true
	if unit.talent_branch == "a":  # 잠드는 향: 연기 안의 적 걸음 · 공격 간격이 느려짐
		dark_zones[-1]["slow"] = dark.incense_slow
	unit.incense_cd = dark.incense_cooldown
	role_used.emit(unit, "incense", {"zone": dark_zones[-1]})
	message.emit("%s 향을 피웠다 — 불빛 가장자리에 연기 (%s초)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(dark.smoke_seconds)])
	return true


## 화약 (5-1): 원거리로 싸우다, 간격마다 화약을 던짐 → 섬광 (빛 + 영주 눈부심) 뒤 연기 (어둠)
func _act_powder(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	unit.powder_cd = maxf(unit.powder_cd - dt, 0.0)
	if unit.pos.distance_to(target.pos) > unit.attack_range:
		move_to_now(unit, target.pos, dt)
		return
	if unit.powder_cd <= 0.0001:
		unit.powder_cd = dark.powder_cooldown
		temp_lights.append({"kind": DarkTypes.Light.POWDER, "pos": target.pos, "radius": dark.powder_radius, "life": dark.powder_flash, "smoke": dark.powder_smoke})
		dazzle = maxf(dazzle, dark.powder_flash)
		message.emit("%s 화약을 던졌다 — 눈이 부시다! (낚아채기 %s초 못 씀)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(dark.powder_flash)])
	try_attack(unit, target)


## 기본 행동 (동료 · 싸움꾼): 가장 가까운 상대에게 다가가 공격. 원거리는 사거리 끝에서 쏨
func _act_fighter(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	if target == null:
		return
	if unit.pos.distance_to(target.pos) > unit.attack_range:
		move_to_now(unit, target.pos, dt)
	else:
		try_attack(unit, target)


## 빛잡이: 가장 가까운 싸움꾼 뒤를 따라다니며 비춤. 동료가 가까우면 (torch_engage) 횃불을 든 채 덤비고, 따라다닐 싸움꾼이 없어도 덤빔 (C-263)
func _act_torch(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	if unit.pos.distance_to(target.pos) <= dark.torch_engage:
		_act_fighter(unit, target, dt)
		return
	var leader: DarkUnit = null
	var best: float = INF
	for other in stage_units:
		if other.team == BattleUnit.Team.ENEMY and other.role == DarkTypes.Role.FIGHTER and other.on_stage() and not other.fleeing:
			var d: float = unit.pos.distance_to(other.pos)
			if d < best:
				best = d
				leader = other
	if leader == null:
		_act_fighter(unit, target, dt)
	else:
		var back: Vector2 = (leader.pos - target.pos).normalized() if leader.pos.distance_to(target.pos) > 0.01 else Vector2.RIGHT
		var behind: Vector2 = leader.pos + back * dark.torch_follow_distance
		if unit.pos.distance_to(behind) > 5.0:
			move_to_now(unit, behind, dt)


## 불지기: 제 고정 빛 안에서만 움직이며 공격. 맞았거나 · 근접인데 동료가 가까이 (keeper_engage) 왔거나 · 같이 싸울 제 편이 없거나 · 닿지 않는 상대를 오래 바라봤으면 불을 두고 나옴 (C-263)
func _act_keeper(unit: DarkUnit, target: DarkUnit, dt: float) -> void:
	if unit.home_fire < 0 or _keeper_leaves(unit, target):
		_act_fighter(unit, target, dt)
		return
	var d: float = unit.pos.distance_to(target.pos)
	if d <= unit.attack_range:
		try_attack(unit, target)
		return
	var fire: Dictionary = fires[unit.home_fire]
	var next: Vector2 = unit.pos + (target.pos - unit.pos) / d * minf(unit.speed * dt, d)
	if next.distance_to(fire.pos) < float(fire.radius) - dark.keeper_margin:
		move_to_now(unit, next, dt)
	else:
		unit.idle_for += dt  # 불빛 끝에서 닿지 않는 상대를 바라만 봄 → keeper_patience초 뒤 나옴


## 불지기가 불을 두고 나오나 (C-263). 시작 전투 (C-226)는 연출대로 제자리
func _keeper_leaves(unit: DarkUnit, target: DarkUnit) -> bool:
	if kind == "opening":
		return false
	if unit.idle_for >= dark.keeper_patience or unit.hp < unit.data.max_hp or (not unit.ranged and unit.pos.distance_to(target.pos) <= dark.keeper_engage):
		return true
	for other in stage_units:
		if other != unit and other.team == unit.team and other.on_stage() and not other.fleeing \
				and not other.role in [DarkTypes.Role.KEEPER, DarkTypes.Role.TRACKER, DarkTypes.Role.PRIEST, DarkTypes.Role.TURRET]:
			return false
	return true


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


## 남은 적이 영주에게 덤비는 중인가 (C-204 덧붙임): 데려온 동료가 다 쓰러짐. 전투는 안 끝남 — 영주 혼자 낚아채기 · 스킬로 싸움.
## 처음부터 동료 없이 온 전투 (영주 혼자 · 서장 전투 1 · 2)도 같은 상태: 적이 알아채면 영주 자리로 덤빔 (사용자 2026-12-23)
func lord_hunted() -> bool:
	return _started and _allies_left() == 0


## 처음부터 동료 없이 온 전투인가 (서장 전투 1 · 2 · 홀로 사냥). 동료가 있다가 다 쓰러진 전투는 아님
func lord_solo() -> bool:
	return lord_hunted() and not _had_companions


## 보고 달아날 수 있는 적인가. 시작 전투 (C-226)는 뱀파이어인 줄 알고 온 싸움이라 봐도 안 달아남
func _may_witness(unit: DarkUnit) -> bool:
	return kind != "opening" and unit.can_witness()


## 영주가 무대에 서 있는 전투: 동료보다 가까우면 영주를 침. 제 불빛을 지키는 적은 불을 안 떠나고, 사거리 안일 때만 (시작 전투에서는 안 침)
func _lord_nearer(unit: DarkUnit) -> bool:
	if not lord_stands:
		return false
	if unit.role == DarkTypes.Role.KEEPER and (kind == "opening" or unit.pos.distance_to(lord_place()) > unit.attack_range):
		return false
	var foe: DarkUnit = nearest_foe(unit)  # 가까운 순 (C-306): 영주든 동료든 더 가까운 쪽
	return foe == null or unit.pos.distance_to(lord_place()) <= unit.pos.distance_to(foe.pos)


## 영주가 있는 자리: 마지막으로 낚아챈 (그은) 자리, 아직 없으면 무대 왼쪽 어둠 가장자리 (임시)
func lord_place() -> Vector2:
	return lord_spot if _lord_placed else Vector2(dark.margin_side + 20.0, dark.stage_height / 2.0)


## 장치가 영주를 옮김 (등 훔치기)
func put_lord(p: Vector2) -> void:
	lord_spot = p
	_lord_placed = true


## 장치가 영주를 치게 함 (등빛 속의 영주)
func hit_lord(attacker: DarkUnit, mult: float, why: String, most: int = 0) -> void:
	if get_lord() != null and get_lord().hp > 0:
		_hit_lord(attacker, get_lord(), mult, why, most)


## 적의 고유 기술이 영주를 노릴 수 있나: 무대에 서 있거나 · 혼자 남았거나 · 손을 쓴 자리에 있을 때 (서장은 빼고. 다른 곳에 손을 쓰면 자리가 옮겨져 피함)
func lord_reachable() -> bool:
	if kind == "opening" or get_lord() == null or get_lord().hp <= 0:
		return false
	return lord_stands or lord_hunted() or (_lord_placed and kind != "prologue")


## 영주가 적이 아닌 것에 손을 뻗음 (오도의 종): 그 자리에 드러나고, 불빛 속 손처럼 늦게 돌아옴. 빛 속의 부하만 덤빔
func reach_out(p: Vector2) -> void:
	eye = p
	put_lord(p)
	lord_stay = dark.lord_stay_sec
	snatch_cd = dark.lit_snatch_cooldown
	snatch_cd_from = snatch_cd
	lord_exposed = dark.lord_exposed_sec
	_lord_attackers = stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.data.is_boss and not u.scenery and not u.is_held() and u.data.basic_attack != null and unit_lit(u))
	changed.emit()


## 장치의 빛에 영주가 뎀 (거울의 방): 최대 HP의 비율. 이것만으로는 안 쓰러짐 (HP 1까지)
func burn_lord(ratio: float, why: String) -> void:
	var lord: BattleUnit = get_lord()
	if lord == null or lord.hp <= 1:
		return
	var amount: int = mini(maxi(roundi(lord.data.max_hp * ratio), 1), lord.hp - 1)
	lord.hp -= amount
	lord.hit_at = time
	hit.emit(null, lord, amount, {"lord": true})
	message.emit("%s (HP −%d)" % [why, amount])


## 걸어 다니는 영주가 돌아갈 자리: 서 있는 동료들의 가운데에서 조금 뒤 (왼쪽). 동료가 없으면 지금 자리
func _lord_home() -> Vector2:
	var sum := Vector2.ZERO
	var count: int = 0
	for unit in stage_units:
		if unit.is_ally() and unit.on_stage():
			sum += unit.pos
			count += 1
	return clamp_stage(sum / count + Vector2(-dark.lord_home_gap, 0.0)) if count > 0 else lord_place()


## 걸어 다니는 영주: 낚아챈 자리에 잠깐 (드러난 동안은 내내) 서 있다가 동료 곁으로 걸어감
func _tick_lord_walk(dt: float) -> void:
	if not lord_walks:
		return
	lord_stay = maxf(lord_stay - dt, 0.0)
	if lord_stay <= 0.0 and lord_exposed <= 0.0:
		lord_spot = lord_spot.move_toward(_lord_home(), dark.lord_walk_speed * dt)


## 영주에게 덤빔: 영주 자리로 걸어와 (어둠 속이어도) 제 박자대로 침
func _act_hunt_lord(unit: DarkUnit, dt: float) -> void:
	var lord: BattleUnit = get_lord()
	if lord == null or lord.hp <= 0 or unit.data.basic_attack == null:
		return
	var at: Vector2 = lord_place()
	if unit.pos.distance_to(at) > unit.attack_range or (in_web(unit.pos) and not in_web(at)):  # 거미줄 안에서는 안 침: 손이 닿는 데까지 내려옴 (C-320)
		move_to_now(unit, at, dt, dark.lord_rush_speed if lord_solo() else 1.0)  # 영주 혼자인 전투는 달려듦
	elif unit.attack_cd <= 0.0001:
		unit.attack_cd = maxf(unit.data.beat, 0.2) * dark.lord_hunt_interval_mult
		unit.acted_at = time
		_hit_lord(unit, lord, dark.lord_hunt_hit_mult if lord_hunted() or unit.hunting else dark.lord_near_hit_mult, "덤빔")


## 목격자: 굳었다가 가장 가까운 무대 끝으로 달아남 → 끝에 닿으면 빠져나감 (처치 아님 · 전리품 없음)
func _flee(unit: DarkUnit, dt: float) -> void:
	if unit.rooted > 0.0:  # 발 묶임: 못 달아남
		return
	unit.pos += flee_way(unit) * unit.speed * dark.flee_speed_mult * (dark.leash_panic if unit.leash > 0.0 else 1.0) * dt
	if unit.pos.x < 0.0 or unit.pos.x > dark.stage_width or unit.pos.y < dark.margin_top / 2.0 or unit.pos.y > dark.stage_height:
		unit.escaped = true
		unit.fleeing = false
		if focus_target == unit:
			focus_target = null
		if unit.coward_run:  # 도망꾼: 목격자가 아님. 회계면 금화가 · 끄나풀이면 소문이 같이 달아남
			runners_escaped.append(unit.data.id)
			var note: String = " — 금화를 들고 갔다" if dark.gold_runners.has(unit.data.id) else (" — 의심 +%d" % dark.spy_suspicion if dark.spy_runners.has(unit.data.id) else "")
			message.emit("%s 달아났다%s" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), note])
		else:
			witness_escaped += 1
			message.emit("%s 달아났다 — 의심 +%d" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), dark.witness_suspicion])
		escaped.emit(unit)


## 달아나는 쪽: 가장 가까운 무대 끝
func flee_way(unit: DarkUnit) -> Vector2:
	var exit_x: float = dark.stage_width + 30.0 if unit.pos.x > dark.stage_width / 2.0 else -30.0
	var to_side: float = absf(exit_x - unit.pos.x)
	var to_top: float = unit.pos.y
	var to_bottom: float = dark.stage_height - unit.pos.y
	if to_side <= to_top and to_side <= to_bottom:
		return Vector2(signf(exit_x - unit.pos.x), 0.0)
	return Vector2(0.0, -1.0 if to_top < to_bottom else 1.0)


func move_to_now(unit: DarkUnit, target: Vector2, dt: float, mult: float = 1.0) -> void:
	var d: float = unit.pos.distance_to(target)
	if d < 1.0 or unit.rooted > 0.0:  # 발 묶임: 못 움직임 (공격은 함)
		return
	if unit.team == BattleUnit.Team.ENEMY:
		mult *= 1.0 - _smoke_slow(unit.pos)
	var walk: float = minf(d, unit.speed * mult * dt)
	unit.pos = clamp_stage(unit.pos + (target - unit.pos) / d * walk)


## 서로 밀어내기 (겹침 풀기). 달아나는 적은 밀리지 않음
func _push_apart() -> void:
	var list: Array[DarkUnit] = []
	for unit in stage_units:
		if unit.on_stage() and not unit.fleeing and not unit.scenery:
			list.append(unit)
	for i in list.size():
		for k in range(i + 1, list.size()):
			var a: DarkUnit = list[i]
			var b: DarkUnit = list[k]
			var d: float = a.pos.distance_to(b.pos)
			if d < dark.body_gap:
				var way: Vector2 = (a.pos - b.pos) / d if d > 0.01 else Vector2.from_angle(i * 2.4 + k)  # 똑같은 자리면 순서로 정한 쪽으로 (안 그러면 영영 안 풀림)
				var push: Vector2 = way * (dark.body_gap - d)
				if a.team != b.team:  # 맞붙은 적과 아군: 비켜서는 쪽은 늘 아군 (동료 둘이 붙었다고 적이 불빛 밖으로 밀려나지 않게)
					if a.is_ally():
						a.pos += push * dark.foe_gap
					else:
						b.pos -= push * dark.foe_gap
				else:
					_nudge(a, push / 2.0)
					_nudge(b, -push / 2.0)


## 밀려남. 불빛 속의 적은 제 편에 밀려도 어둠으로 나가지는 않음
func _nudge(unit: DarkUnit, push: Vector2) -> void:
	var was: Vector2 = unit.pos
	var lit: bool = not unit.is_ally() and unit_lit(unit)
	unit.pos += push
	if lit and not unit_lit(unit):
		unit.pos = was


## 가장 가까운 상대 (서 있고 무대에 들어온). 같은 거리면 앞 순서
func nearest_foe(unit: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	var best_d: float = INF
	for other in stage_units:
		if other.team != unit.team and other.on_stage() and not other.scenery:
			var d: float = unit.pos.distance_to(other.pos)
			if d < best_d:
				best_d = d
				best = other
	return best


# ── 피해와 상태 (2-7) ─────────────────────────────────

func try_attack(unit: DarkUnit, target: DarkUnit) -> void:
	if unit.attack_cd > 0.0001 or unit.data.basic_attack == null:
		return
	unit.attack_cd = maxf(unit.data.beat, 0.2)
	unit.acted_at = time
	unit.last_target = target
	attack_with(unit, unit.data.basic_attack, target)


## 한 대: 옛 전투와 같은 식 (BattleOutcome.hit_damage: 뺄셈 · 최소 20% · 약점 · 치명타 1.5)
func attack_with(attacker: DarkUnit, skill: SkillData, victim: DarkUnit, is_counter: bool = false) -> void:
	var attack: float = attacker.data.attack
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= dark.weaken_attack_multiplier
	if attacker.has_status(BattleTypes.Status.ATK_UP):
		attack *= 1.0 + attacker.status_value(BattleTypes.Status.ATK_UP) / 100.0
	if attacker.tag == "bat" and is_lit(attacker.pos):  # 박쥐 떼: 불빛에 들어가면 약해짐
		attack *= dark.bat_lit_attack
	if attacker.is_ally() and frenzy_left > 0.0:  # 「붉은 밤」: 동료 공격 +
		attack *= 1.0 + dark.frenzy_attack
	if attacker.talent == "pull" and attacker.talent_branch == "b" and is_lit(attacker.pos):  # 칼값: 불빛 안에서 버티는 동안 공격 +
		attack *= 1.0 + dark.pull_price_attack
	if attacker.talent == "grab" and not is_lit(attacker.pos):  # 붙잡기 (카스): 어둠 속 공격 +
		attack *= 1.0 + dark.grab_dark_attack
	if attacker.talent == "howl" and (attacker.talent_branch == "b" or not is_lit(attacker.pos)):  # 밤눈 (그레이): 어둠에서 강함 · 「달을 등지고」면 어디서나
		attack *= 1.0 + dark.cry_dark_attack
	if _opt(attacker, "h_blood_oath") and carried_blood <= dark.trait_oath_blood:  # 피의 맹세: 지닌 피 3 이하
		attack *= 1.0 + dark.trait_oath_atk
	if attacker.next_up > 0:  # 화살촉: 다음 공격 +%
		attack *= 1.0 + attacker.next_up / 100.0
		attacker.next_up = 0
	var raw: float = attack * skill.power
	var roll: float = rng.randf_range(1.0 - dark.damage_variance, 1.0 + dark.damage_variance)
	var weak: bool = skill.element != BattleTypes.Element.NONE and victim.data.weaknesses.has(skill.element)
	var crit: bool = rng.randf() < dark.crit_chance + (dark.trait_vital_crit if _opt(attacker, "h_vital") else 0.0)  # 급소
	raw = hit_damage(raw, roll, dark.weakness_multiplier if weak else 1.0, dark.crit_multiplier if crit else 1.0,
			float(defense_of(victim)), dark.min_damage_ratio)
	if attacker.team == BattleUnit.Team.ENEMY:
		raw *= dark.enemy_damage_mult
	else:
		raw *= dark.deal_mult
	if victim.fleeing:  # 달아나는 등: 받는 피해 +50%
		raw *= dark.flee_damage_mult
	if _opt(attacker, "held_bite_25") and (victim.is_held() or victim.rooted > 0.0):  # 장신구 「늑대 이빨 목걸이」
		raw *= 1.0 + dark.trinket_held
	if _opt(victim, "church_cut_30") and attacker.data.faction == "church":  # 장신구 「깨진 성수병」
		raw *= 1.0 - dark.trinket_church
	if victim.has_status(BattleTypes.Status.VULNERABLE):
		raw *= 1.0 + victim.status_value(BattleTypes.Status.VULNERABLE) / 100.0
	if victim.is_ally():
		if victim.pulling > 0.0 and victim.pull_cut > 0.0:  # 끌어내기: 물러나는 동안 받는 피해 −
			raw *= 1.0 - victim.pull_cut
		if edicts.has("blood_oath_cost") and not victim.data.is_lord:  # 칙령 「피의 서약」의 대가 (C-297)
			raw *= 1.0 + float(edicts.blood_oath_cost) / 100.0
		if silver_guard_pct > 0 and attacker.data.faction == "church":  # 은 해독약
			raw *= 1.0 - silver_guard_pct / 100.0
	var amount: int = maxi(roundi(raw), 1)
	damage(victim, amount, attacker, {"crit": crit, "weak": weak, "counter": is_counter})
	if _opt(attacker, "h_vampiric") and attacker.is_active():  # 흡혈: 준 피해 % 회복
		attacker.heal(floori(amount * dark.trait_vampiric_pct / 100.0))
	if not victim.is_active():
		if _opt(attacker, "kill_haste"):  # 장신구 「늑대 송곳니 목걸이」
			attacker.attack_cd = 0.0
		return
	if attacker.next_bleed:  # 숫돌: 다음 공격에 출혈 확정
		attacker.next_bleed = false
		add_status(victim, BattleTypes.Status.BLEED)
	for e in skill.effects:
		if HIT_STATUSES.has(e.effect) and rng.randf() < e.chance:
			add_status(victim, HIT_STATUSES[e.effect], e.seconds, e.value)
	# 되받아침 패시브 (전사 · 수인): 맞으면 손이 닿는 그 적에게 바로 기본 공격 1번, 그 뒤 N초는 다시 안 함
	if not is_counter and victim.is_ally() and attacker.team == BattleUnit.Team.ENEMY and victim.counter_wait <= 0.0 and not victim.is_held() \
			and dark.counter_jobs.has(victim.data.job) and victim.data.basic_attack != null and attacker.is_active() \
			and victim.pos.distance_to(attacker.pos) <= victim.attack_range + dark.body_gap:
		victim.counter_wait = dark.counter_cooldown
		attack_with(victim, victim.data.basic_attack, attacker, true)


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


func damage(victim: DarkUnit, amount: int, attacker: BattleUnit, info: Dictionary) -> void:
	if gimmick != null:
		amount = gimmick.soften(victim, amount, info)
	victim.take_damage(amount)
	if victim == bare_at_half and victim.hp <= ceili(victim.data.max_hp / 2.0):
		victim.hp = ceili(victim.data.max_hp / 2.0)
		_bare_moon()
	if victim.tag == "priest":  # 사제는 맞으면 기도가 끊김
		victim.pray_break = dark.pray_break_seconds
	if kind == "prologue" and victim.is_ally() and victim.hp <= 0:  # 서장 (C-146 그대로): 동료 HP가 1 아래로 안 내려감
		victim.hp = 1
	if beats != null:
		beats.hold_unit(victim)
	victim.hit_at = time
	victim.flash = 0.15
	victim.noticed = true
	if attacker is DarkUnit and (attacker as DarkUnit).is_ally():
		_alert_near(victim)
	hit.emit(attacker, victim, amount, info)
	if victim.hp <= 0 and not victim.survived and (_opt(victim, "h_undying") or _opt(victim, "survive_once")):  # 불사 · 해골 반지: 한 번은 HP 1로 버팀
		victim.survived = true
		victim.hp = 1
		message.emit("%s 쓰러지지 않는다! (HP 1)" % BattleTypes.josa(victim.get_display_name(), "은", "는"))
	if victim.hp <= 0 and gimmick != null and gimmick.save(victim):
		return
	if victim.hp <= 0:
		if edicts.has("mist_chalice") and not victim.is_ally() and has_blood(victim) and in_fog(victim.pos):  # 칙령 「안개가 마신 피」
			_gain_blood(roundi(edicts.mist_chalice))
		knock_out(victim)


func _bare_moon() -> void:
	bare_at_half.rooted = 0.0
	bare_at_half = null
	_clouds_kept = clouds.duplicate(true)
	clouds.clear()
	bare_left = dark.bare_moon_seconds
	thirst_gauge = thirst_max()
	message.emit("구름이 걷혔다 — 숲이 온통 달빛이다")
	moon_bared.emit()


func _return_clouds() -> void:
	if _clouds_kept.is_empty():
		return
	clouds = _clouds_kept
	_clouds_kept = []
	bare_left = 0.0
	clouds_back.emit()


## 동료가 때리는 소리 (C-263): 맞은 적 둘레의 적도 알아챔 — 제 편이 옆에서 맞는데 멀뚱히 서 있지 않게. 영주의 낚아채기 · 스킬은 소리가 없음
func _alert_near(victim: DarkUnit) -> void:
	for other in stage_units:
		if other.team == victim.team and not other.noticed and other.on_stage() and other.pos.distance_to(victim.pos) <= dark.alert_radius:
			other.noticed = true


func knock_out(unit: DarkUnit) -> void:
	if unit.team == BattleUnit.Team.ENEMY and frenzy_left > 0.0 and _frenzy_more < dark.form_frenzy_most and is_evolved("dh_frenzy"):  # 「긴 밤」
		frenzy_left += dark.form_frenzy
		_frenzy_more += dark.form_frenzy
	unit.lured = 0.0
	unit.fleeing = false
	unit.frozen = 0.0
	unit.puppet = 0.0
	unit.marked = 0.0
	unit.shrouded = 0.0
	unit.rooted = 0.0
	unit.taunt_left = 0.0
	unit.pulling = 0.0
	unit.grab_target = null
	if focus_target == unit:
		focus_target = null
	unit.statuses.clear()
	unit.status_values.clear()
	arts.drop(unit)
	if gimmick != null:
		gimmick.fallen(unit)
	var last: bool = unit.team == BattleUnit.Team.ENEMY and foes_left() == 0
	message.emit("%s 쓰러졌다" % BattleTypes.josa(unit.get_display_name(), "이", "가") if unit.team == BattleUnit.Team.ENEMY
			else "%s 쓰러졌다 (부상)" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
	if unit.is_ally() and _opt(unit, "fallen_lord_heal_20") and get_lord() != null and get_lord().hp > 0:  # 장신구 「피 묻은 리본」
		get_lord().heal(roundi(get_lord().data.max_hp * dark.trinket_ribbon))
		message.emit("피 묻은 리본이 풀린다. 영주 HP +%d%%" % roundi(dark.trinket_ribbon * 100.0))
	knocked_out.emit(unit, last)
	if guarded and unit.team == BattleUnit.Team.ENEMY and unit.data.is_boss:
		_scatter_guards()


func foes_left() -> int:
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
	if vow_blind > 0.0:
		return out
	for i in fires.size():
		if not fires[i].off:
			out.append({"kind": fires[i].kind, "pos": fires[i].pos, "radius": fires[i].radius, "owner": null, "index": i})
	for unit in stage_units:  # 성광 (2-2): 사제가 기도하는 동안만 (기절 · 굳음 · 맞아서 끊긴 동안은 꺼짐). 박쥐 장막이 안 통함
		if praying(unit):
			out.append({"kind": DarkTypes.Light.HOLY, "pos": unit.pos, "radius": unit.data.light_radius if unit.data.light_radius > 0.0 else dark.holy_radius, "owner": unit, "index": -1})
	for unit in stage_units:
		if unit.on_stage() and unit.torch_radius > 0.0 and unit.torch_off <= 0.0:
			out.append({"kind": DarkTypes.Light.TORCH, "pos": unit.pos, "radius": unit.torch_radius, "owner": unit, "index": -1})
	for i in flares.size():
		if float(flares[i].delay) <= 0.0:
			out.append({"kind": DarkTypes.Light.FLARE, "pos": flares[i].pos, "radius": flares[i].radius, "owner": null, "index": i})
	for i in temp_lights.size():
		out.append({"kind": temp_lights[i].kind, "pos": temp_lights[i].pos, "radius": temp_lights[i].radius, "owner": null, "index": i})
	if gimmick != null:
		gimmick.add_lights(out)
	return out


## 이 자리를 비추는 빛들 (새벽빛 · 어둠 구역은 안 봄). 달빛 아래면 {kind: MOON}도 하나 들어감
func lights_at(p: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for light in lights():
		if p.distance_to(light.pos) < float(light.radius):
			out.append(light)
	if moon_lit(p):
		out.append({"kind": DarkTypes.Light.MOON, "pos": p, "radius": INF, "owner": null, "index": -1})
	for unit in stage_units:  # 탐조등 (2-2): 포탑에서 뻗는 부채꼴. 못 끔 (지나간 뒤를 노리거나 포탑을 처치)
		if beam_on(unit) and in_beam(unit, p):
			out.append({"kind": DarkTypes.Light.SEARCH, "pos": unit.pos, "radius": dark.search_length, "owner": unit, "index": -1})
	return out


## 달빛 아래인가: 달이 뜬 무대에서 구름 그림자 밖
func moon_lit(p: Vector2) -> bool:
	if not moon or vow_blind > 0.0:
		return false
	for cloud in clouds:
		if absf(p.x - float(cloud.x)) < float(cloud.w) / 2.0:
			return false
	return true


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


## 불빛인가. 겹치면 새벽빛 > 왼쪽의 못 밝히는 어둠 · 연기 · 밤안개 > 빛 (달빛 포함) > 어둠
func is_lit(p: Vector2) -> bool:
	if in_eclipse(p):  # 「달 가리기」: 새벽빛 · 달빛까지 가림
		return false
	if in_dawn(p):
		return true
	if p.x < left_dark or in_dark_zone(p):
		return false
	return not lights_at(p).is_empty()


## 어둠 구역을 만든다 (연막탄 · 밤안개: 단계 2 · 3에서 씀). radius · seconds 0이면 규칙 기본값
## 남 · 북의 빛과 적 (5-1 · 5-2): 탐조등 돌기 · 기도 끊김 · 용광로 (풀무지기가 쓰러지면 식음) · 심판관의 성광탄 · 강한 몹의 큰 기술 예고 (2-5)
func _tick_realm(dt: float) -> void:
	for i in fires.size():
		var fire: Dictionary = fires[i]
		if int(fire.kind) != DarkTypes.Light.FORGE:
			continue
		if _keeper_of(i) != null:
			fire["kept"] = true
		elif bool(fire.get("kept", false)) and not fire.off:
			fire.off = true
			message.emit("풀무지기가 쓰러졌다 — 용광로가 식는다")
	for unit in stage_units:
		if unit.team != BattleUnit.Team.ENEMY or not unit.on_stage():
			continue
		unit.pray_break = maxf(unit.pray_break - dt, 0.0)
		if unit.tag == "turret" and not unit.is_held():
			unit.beam_angle = wrapf(unit.beam_angle + TAU / dark.search_turn * dt, -PI, PI)
		if unit.tag == "judge" and not unit.is_held() and unit.noticed:  # 심판관: N초마다 가장 가까운 동료 (없으면 영주) 자리에 성광탄
			unit.judge_cd -= dt
			if unit.judge_cd <= 0.0:
				unit.judge_cd = dark.judge_cooldown
				var foe: DarkUnit = nearest_foe(unit)
				var spot: Vector2 = foe.pos if foe != null else lord_place()
				temp_lights.append({"kind": DarkTypes.Light.HOLY, "pos": spot, "radius": dark.judge_radius, "life": dark.judge_seconds, "smoke": 0.0})
				message.emit("%s 성광탄을 쏘아 올렸다 (%s초 · 박쥐 장막이 안 통함)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(dark.judge_seconds)])
		if unit.wind_left > 0.0:  # 큰 기술 예고: 기절 · 굳음 · 꼭두각시로 끊김
			if unit.is_held() or unit.puppet > 0.0 or arts.stopped(unit):
				unit.wind_left = 0.0
				unit.wind_cd = arts.rest(unit)
				message.emit("%s의 큰 기술이 끊겼다!" % unit.get_display_name())
				cast_changed.emit(unit, false)
				arts.drop(unit)
				continue
			unit.wind_left -= dt
			if unit.wind_left <= 0.0:
				unit.wind_left = 0.0
				unit.wind_cd = arts.rest(unit)
				cast_changed.emit(unit, false)
				if not arts.release(unit):
					_boss_strike(unit)


## 공통 큰 기술 (고유 기술이 없는 강적): 사거리 + 여유 안의 동료 모두에게 큰 한 대 (동료가 없으면 영주 자리에 닿을 때 영주에게)
func _boss_strike(unit: DarkUnit) -> void:
	var hit_any: bool = false
	for other in stage_units:
		if other.is_ally() and other.on_stage() and unit.pos.distance_to(other.pos) <= unit.attack_range + dark.boss_cast_reach:
			damage(other, maxi(roundi(unit.data.attack * dark.boss_cast_power * dark.enemy_damage_mult), 1), unit, {"cast": true})
			hit_any = true
	var lord: BattleUnit = get_lord()
	if ((lord_stands and kind != "opening") or (not hit_any and lord_hunted())) and lord != null and lord.hp > 0 and unit.pos.distance_to(lord_place()) <= unit.attack_range + dark.boss_cast_reach:
		_hit_lord(unit, lord, dark.boss_cast_power, "큰 기술")
	message.emit("%s의 큰 기술!" % unit.get_display_name())


## 그 자리를 비추는 가장 가까운 빛에서 멀어지는 쪽 (빛이 없거나 달빛뿐이면 왼쪽 = 우리 쪽 어둠)
func _away_from_light(p: Vector2) -> Vector2:
	var best: Vector2 = Vector2.LEFT
	var best_d: float = INF
	for light in lights():
		var d: float = p.distance_to(light.pos)
		if d < float(light.radius) and d < best_d and d > 0.01:
			best_d = d
			best = (p - (light.pos as Vector2)) / d
	return best


## 사제가 지금 기도 중인가 (성광이 켜져 있나)
func praying(unit: DarkUnit) -> bool:
	return unit.tag == "priest" and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.is_held() and unit.pray_break <= 0.0 and not unit.fleeing and unit.puppet <= 0.0


## 포탑의 탐조등이 켜져 있나 · 그 부채꼴 안인가 (길이 search_length · 각 search_angle, search_turn초에 한 바퀴)
func beam_on(unit: DarkUnit) -> bool:
	return vow_blind <= 0.0 and unit.tag == "turret" and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.is_held()


func in_beam(unit: DarkUnit, p: Vector2) -> bool:
	var to: Vector2 = p - unit.pos
	if to.length() > dark.search_length or to.length() < 0.01:
		return to.length() < 0.01
	return absf(angle_difference(unit.beam_angle, to.angle())) <= deg_to_rad(dark.search_angle) / 2.0


## 「잠드는 향」 연기 안이면 느려지는 비율 (아니면 0)
func _smoke_slow(p: Vector2) -> float:
	var slow: float = 0.0
	for zone in dark_zones:
		if zone.has("slow") and p.distance_to(zone.pos) < float(zone.radius):
			slow = maxf(slow, float(zone.slow))
	return slow


## 무대 깃발 (사연 전투의 특별 규칙, stages.csv flags): trap_shade 덫에 걸린 적 발밑은 그늘 · no_veil 박쥐 장막이 모닥불을 못 끔
func stage_flag(flag: String) -> bool:
	return stage != null and stage.flags.has(flag)


# ── 성 앞 방어 (교단의 진격 · 반격 방어전, 6-3) ───────────────

## 성 앞 방어로 바꿈: 지금 무대의 적 = 첫 웨이브, more = 뒤 웨이브들 (스케일된 UnitData 목록). 시작 전에 부름.
## p_defense = {gate (바리케이드 수) · gate_lv · trap (함정 준비)}, p_reserves = 예비 칸 (쓰러지면 들어옴)
func setup_defense(p_defense: Dictionary, more: Array, p_reserves: Array[UnitData]) -> void:
	defense_mode = true
	defense = p_defense.duplicate()
	later_waves = more.duplicate()
	reserves = p_reserves.duplicate()
	no_dawn = true
	door = Vector2(dark.margin_side + 10.0, dark.stage_height / 2.0)


func waves_total() -> int:
	return wave_offset + wave_index + 1 + later_waves.size()


## 나중 웨이브의 적들 (레벨 · 배율까지 넣은 것)
func wave_units(ids: Array, level: int, mult: Array, unit_mult: Dictionary = {}) -> Array[UnitData]:
	var list: Array[UnitData] = []
	for id in ids:
		var more: Array = unit_mult.get(String(id), [1.0, 1.0])
		list.append(prologue_scale(scale_enemy_dark(load("res://data/enemies/%s.tres" % String(id)), level, dark), float(mult[0]) * float(more[0]), float(mult[1]) * float(more[1])))
	return list


## 웨이브가 들어올 때: 적은 모두 이쪽을 알고 옴 · 함정 준비 = 덫 2개가 깔린 채
func _defense_wave() -> void:
	for unit in stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			unit.noticed = true
	if bool(defense.get("trap", false)):
		for i in dark.defense_traps:
			traps.append({"pos": Vector2(dark.stage_width * 0.45, dark.stage_height * (0.35 + 0.3 * i)), "root": DarkRules.by_star_f(dark.trap_root, 2), "branch": "", "attack": 0})
		message.emit("앞마당에 덫 %d개가 깔려 있다" % dark.defense_traps)


## 다음 웨이브가 오른쪽 끝에서 들어옴
func _spawn_wave() -> void:
	var list: Array = later_waves.pop_front()
	wave_index += 1
	refill_calls()
	for i in list.size():
		add_foe(list[i] as UnitData, Vector2(dark.stage_width - dark.margin_side - 20.0 - 30.0 * (i % 2), dark.stage_height * (0.2 + 0.6 * float(i) / maxf(list.size() - 1, 1))))
	message.emit("%d웨이브가 들어온다 (%d / %d)" % [wave_offset + wave_index + 1, wave_offset + wave_index + 1, waves_total()])
	_defense_wave()
	wave_started.emit(wave_index)


## 대장의 호위: 줄어들면 다음 무리가 오른쪽 문으로 들어옴 (대장이 서 있는 동안만)
func _tick_guards(dt: float) -> void:
	if guard_squads.is_empty() or is_over():
		return
	if _guard_wait < 0.0:
		var standing: int = 0
		var chief: bool = false
		for unit in stage_units:
			if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
				chief = chief or unit.data.is_boss
				standing += int(not unit.data.is_boss and not unit.fleeing)
		if chief and standing <= guard_least:
			_guard_wait = guard_rest
		return
	_guard_wait -= dt
	if _guard_wait > 0.0:
		return
	_guard_wait = -1.0
	var squad: Array = guard_squads.pop_front()
	var came: Array[DarkUnit] = []
	for i in squad.size():
		var unit: DarkUnit = add_foe(squad[i] as UnitData, Vector2(dark.stage_width - dark.margin_side - 20.0 - 30.0 * (i % 2), dark.stage_height * (0.3 + 0.4 * float(i) / maxf(squad.size() - 1, 1))))
		unit.noticed = true
		came.append(unit)
	message.emit("문이 열리고 호위 %d명이 더 들어온다 (%s)" % [came.size(), "남은 무리 %d" % guard_squads.size() if not guard_squads.is_empty() else "마지막 무리"])
	guards_came.emit(came, guard_squads.size())


## 대장이 쓰러짐: 남은 호위는 달아남 (목격자가 아니라 도망꾼: 의심이 안 오름)
func _scatter_guards() -> void:
	guard_squads.clear()
	_guard_wait = -1.0
	var ran: int = 0
	for unit in stage_units:
		if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.data.is_boss:
			unit.fleeing = true
			unit.coward_run = true
			ran += 1
	if ran > 0:
		message.emit("남은 호위가 무기를 버리고 달아난다")
		guards_ran.emit(ran)


## 전투 도중 적 하나가 들어옴 (다음 웨이브 · 종소리에 온 순찰병)
func add_foe(data: UnitData, at: Vector2) -> DarkUnit:
	var enemy := DarkUnit.new(data, BattleUnit.Team.ENEMY)
	enemy.role = DarkTypes.ROLE_IDS.get(data.light_role, DarkTypes.Role.FIGHTER)
	enemy.tag = data.light_role
	enemy.pos = clamp_stage(at)
	fit_unit(enemy)
	if enemy.role == DarkTypes.Role.TORCH:
		enemy.torch_radius = data.light_radius if data.light_radius > 0.0 else dark.torch_radius
	units.append(enemy)
	stage_units.append(enemy)
	return enemy


## 전투 도중 들어온 유닛 (다음 웨이브 · 예비 칸)의 사거리 · 걸음 (시작 때와 같은 식)
func fit_unit(unit: DarkUnit) -> void:
	unit.ranged = unit.data.basic_attack != null and unit.data.basic_attack.reach == BattleTypes.Reach.RANGED
	unit.attack_range = unit.data.attack_range if unit.data.attack_range > 0.0 else (dark.range_ranged if unit.ranged else dark.range_melee)
	if unit.is_ally():
		unit.speed = unit.data.speed if unit.data.speed > 0.0 else (dark.ally_speed_ranged if unit.ranged else dark.ally_speed_melee)
	else:
		unit.speed = unit.data.speed if unit.data.speed > 0.0 else (dark.enemy_speed_ranged if unit.ranged else dark.enemy_speed_melee)
	unit.attack_cd = maxf(unit.data.beat, 0.2) * 0.5


## 방어전의 흐름: 웨이브 사이 숨 고르기 → 다음 웨이브 · 쓰러진 동료 자리에 예비 칸
func _tick_defense(dt: float) -> void:
	if not (defense_mode or waved) or is_over():
		return
	if rest_left > 0.0:
		rest_left -= dt
		if rest_left <= 0.0 and not later_waves.is_empty():
			_spawn_wave()
	if not reserves.is_empty():  # 예비 칸: 쓰러진 동료가 생기면 N초 뒤 왼쪽 끝에서 걸어 들어옴
		var fallen: int = 0
		for unit in stage_units:
			if unit.is_ally() and unit.hp <= 0:
				fallen += 1
		if fallen > reserves_used:
			reserve_wait -= dt
			if reserve_wait <= 0.0:
				reserve_wait = dark.reserve_delay
				reserves_used += 1
				var data: UnitData = reserves.pop_front()
				var ally := DarkUnit.new(data, BattleUnit.Team.PLAYER)
				ally.pos = clamp_stage(door + Vector2(20, -40 + 30 * (reserves_used % 3)))
				fit_unit(ally)
				ally.talent = data.talent if data.talent != "" else String(dark.role_by_job.get(data.job, ""))
				ally.talent_star = clampi(data.star, 1, 2)
				units.append(ally)
				stage_units.append(ally)
				_had_companions = true
				message.emit("%s 예비 칸에서 달려 나왔다" % BattleTypes.josa(ally.get_display_name(), "이", "가"))
		else:
			reserve_wait = dark.reserve_delay


## 문에 닿으면 지는 적의 수
func door_limit() -> int:
	return door_most if door_most > 0 else dark.door_limit


## 막는 줄에서 이 동료의 자리 (웨이브 사이에 돌아올 곳): 문과 앞마당 사이에 위아래로 나란히
func _guard_post(unit: DarkUnit) -> Vector2:
	var line: Array[DarkUnit] = stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage())
	var i: int = line.find(unit)
	return Vector2(dark.stage_width * (dark.guard_line - (0.08 if unit.ranged else 0.0)), dark.stage_height * lerpf(0.3, 0.75, (i + 0.5) / maxf(line.size(), 1.0)))


## 나보다 문에 가까운 적 가운데 내가 가장 가까운 동료인 것 (빠져나간 적은 한 사람만 쫓음). 없으면 null
func _loose_foe(unit: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	for foe in stage_units:
		if foe.is_ally() or not foe.on_stage() or foe.fleeing or foe.pos.distance_to(door) >= unit.pos.distance_to(door):
			continue
		var mine: bool = true
		for other in stage_units:
			if other != unit and other.is_ally() and other.on_stage() and other.pos.distance_to(foe.pos) < unit.pos.distance_to(foe.pos):
				mine = foe.door_left >= 0.0  # 문을 두드리는 적에게는 모두 달려감
		if mine and (best == null or foe.pos.distance_to(door) < best.pos.distance_to(door)):
			best = foe
	return best


## 방어전의 적: 가까이 (defense_aggro)에 동료가 없으면 영주 집 문으로 감. 문에 닿으면 사라지고 닿은 수 +1 (3명이면 못 막음)
func _march_to_door(unit: DarkUnit, dt: float) -> bool:
	var foe: DarkUnit = nearest_foe(unit)
	if foe != null and unit.pos.distance_to(foe.pos) <= dark.defense_aggro:
		return false
	if unit.pos.distance_to(door) <= dark.door_reach:
		if unit.door_left < 0.0:  # 문을 두드리기 시작: 부수기까지 막을 틈이 있음
			unit.door_left = dark.door_seconds + dark.door_seconds_gate * int(defense.get("gate", 0))
			unit.attack_cd = maxf(unit.data.beat, 0.2)
			message.emit("%s 영주 집 문을 두드린다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			door_knocked.emit(unit)
		unit.door_left -= dt
		if unit.door_left > 0.0:
			return true
		door_hits += 1
		unit.escaped = true
		message.emit("%s 영주 집 문에 닿았다! (%d / %d)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), door_hits, door_limit()])
		door_reached.emit(unit)
		return true
	move_to_now(unit, door, dt, 1.0)
	return true


## 거미줄 구역 안인가 (영주의 손이 안 닿음. stages.csv webs)
func in_web(p: Vector2) -> bool:
	if stage == null:
		return false
	for i in stage.web_spots.size():
		if p.distance_to(stage.web_spots[i]) < stage.web_radii[i]:
			return true
	return false


func add_dark_zone(p: Vector2, radius: float = 0.0, seconds: float = 0.0) -> void:
	dark_zones.append({"pos": p, "radius": radius if radius > 0.0 else dark.smoke_radius, "life": seconds if seconds > 0.0 else dark.smoke_seconds})


## 꽂힌 횃불을 놓는다 (추적자가 던짐). delay = 떨어지는 데 걸리는 초
func add_flare(p: Vector2, from: Vector2, delay: float = -1.0) -> void:
	flares.append({"pos": p, "radius": dark.flare_radius, "delay": delay if delay >= 0.0 else dark.flare_delay, "life": dark.flare_seconds, "from": from})


## 이 적을 지금 낚아채면 목격자가 될 적 (2-6): 불빛 속에서 맞고도 안 쓰러질 그 사람 적 하나 (대장 · 추적자 · 짐승은 아님).
## 어둠 속이거나 새벽빛만 있는 곳, 한 번에 쓰러질 적이면 빈 목록. 공개 뒤 (2막)에는 둘레에서 보고 횃불을 던질 적들
func witnesses_for(target: DarkUnit) -> Array[DarkUnit]:
	if revealed:
		return _crowd_around(target)
	var out: Array[DarkUnit] = _only_witness(target)
	if not out.is_empty() and lit_snatch_damage(target) >= target.hp + target.shield:
		out.clear()
	return out


## 불빛 속에서 맞은 사람 적 하나 (피해는 안 봄)
func _only_witness(target: DarkUnit) -> Array[DarkUnit]:
	var out: Array[DarkUnit] = []
	if target == null or in_dark_zone(target.pos) or target.pos.x < left_dark or lights_at(target.pos).is_empty():
		return out
	if target.on_stage() and not target.fleeing and _may_witness(target) and not _pinned_by_price(target):
		out.append(target)
	return out


## 칼값 (브란): 그와 싸우는 사람 적은 목격자가 못 됨
func _pinned_by_price(unit: DarkUnit) -> bool:
	return unit.taunt_left > 0.0 and unit.taunt_by != null and unit.taunt_by.on_stage() and unit.taunt_by.talent_branch == "b"


## 대상과 같은 빛 안의 다른 사람 적들
func _crowd_around(target: DarkUnit) -> Array[DarkUnit]:
	var seen: Array[DarkUnit] = []
	if target == null or in_dark_zone(target.pos) or target.pos.x < left_dark:
		return seen
	var around: Array[Dictionary] = lights_at(target.pos)
	if around.is_empty():
		return seen
	for unit in stage_units:
		if unit == target or not unit.on_stage() or unit.fleeing or not _may_witness(unit):
			continue
		if _pinned_by_price(unit):
			continue
		for light in around:
			if int(light.kind) == DarkTypes.Light.MOON:  # 달빛: 같은 달 아래 (구름 그림자 · 어둠 구역 밖)에 있는 사람
				if moon_lit(unit.pos) and not in_dark_zone(unit.pos) and unit.pos.x >= left_dark:
					seen.append(unit)
					break
			elif unit.pos.distance_to(light.pos) < float(light.radius):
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
	var raw: float = (lord.data.attack if lord != null else 0) * dark.snatch_power * dark.deal_mult * (1.0 + thirst_bonus()) * (1.0 + dark.snatch_up_pow * int(snatch_up.get("pow", 0)))
	raw *= 1.0 + float(edicts.get("rumor_master", 0.0)) / 100.0  # 칙령 「소문의 주인」: 의심만큼
	if target != null and int(edicts.get("tag_dominion", 0)) >= EdictSet.TITLE and target.has_status(BattleTypes.Status.WEAKEN):  # 칭호 「절대 군주」
		raw *= 1.0 + dark.edict_dominion3_snatch
	if cycle_pending > 0.0:  # 칙령 「피의 순환」: 스킬에 쓴 지닌 피만큼 다음 낚아채기 +
		raw *= 1.0 + cycle_pending / 100.0
	if target != null and target.fleeing:
		raw *= dark.flee_damage_mult
	if target != null and target.rooted > 0.0:  # 전용 아이템 「송곳니 목걸이」 (하겐, C-264): 덫에 걸린 적
		raw *= 1.0 + _exclusive_value("ex_bram")
	if target != null and target.tag == "golem":  # 석상: 낚아채기 피해 절반
		raw *= dark.golem_snatch_mult
	if target != null and target.tag == "shield" and not shield_engaged(target):  # 방패: 동료와 싸우고 있지 않으면 막음
		raw *= dark.shield_snatch_mult
	if target != null and _opt(lord, "held_bite_25") and (target.is_held() or target.rooted > 0.0):
		raw *= 1.0 + dark.trinket_held
	if target != null and target.charmed > 0.0:  # 속삭임에 홀린 등
		raw *= dark.charm_mult
	if still_left > 0.0:  # 붉은 갓 (2막): 빛이 멈춘 동안 손이 세짐
		raw *= dark.still_snatch
	if beats != null:
		raw *= beats.rule.snatch_power
	return maxi(roundi(raw), 1)


## 방패병이 지금 동료와 싸우는 중인가 (방금 동료를 쳤거나 맞았음)
func shield_engaged(unit: DarkUnit) -> bool:
	return unit.last_target != null and (unit.last_target as DarkUnit).is_ally() and (unit.last_target as DarkUnit).on_stage() and time - unit.acted_at <= dark.shield_engage_seconds


## 피가 있는 적인가 (낚아채면 지닌 피가 참). 망자 · 석상 · 포탑은 +0
func has_blood(unit: DarkUnit) -> bool:
	return blood_kind(unit.data.faction) != "" and not unit.tag in ["golem", "wraith", "turret"]


## 낚아챌 수 없는 이유 ("" = 낚아챌 수 있음)
func snatch_block_reason(target: DarkUnit) -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if target == null or target.team != BattleUnit.Team.ENEMY or not target.on_stage():
		return "낚아챌 적이 없음"
	if beats != null and beats.snatch_block() != "":
		return beats.snatch_block()
	if string_unit != null:
		return "실을 쥐고 있어요 (놓으면 낚아챌 수 있음)"
	if not order_queue.is_empty() and not order_running:
		return "차례로 사냥하는 중"
	if snatch_cd > 0.0001:
		return "낚아채기 재사용 %s초" % sec(ceilf(snatch_cd * 10.0) / 10.0)
	if dazzle > 0.0001:
		return "눈이 부셔요 (%s초)" % sec(ceilf(dazzle * 10.0) / 10.0)
	if in_web(target.pos):
		return "거미줄이 손을 막아요 (끌어내야 함)"
	if gimmick != null and gimmick.snatch_refuse(target) != "":
		return gimmick.snatch_refuse(target)
	if target.tag == "wraith" and vow_blind <= 0.0 and not unit_lit(target) and true_form_left <= 0.0 and target.charmed <= 0.0:  # 망령: 어둠 속에서는 안 잡힘 (규칙을 뒤집는 적)
		return "어둠 속의 망령은 손에 안 잡혀요 (불빛 안에서만)"
	return ""


## 재사용만 다 차면 낚아챌 수 있는 적인가 (드러나는 것은 안 봄)
func can_grab(target: DarkUnit) -> bool:
	var cd: float = snatch_cd
	snatch_cd = 0.0
	var free: bool = snatch_block_reason(target) == ""
	snatch_cd = cd
	return free


## 재사용만 다 차면 안 드러나고 낚아챌 수 있는 적인가 (C-223 은색 고리): 어둠 속 (본모습이면 불빛 안도) · 거미줄 · 망령 규칙 그대로
func can_grab_unseen(target: DarkUnit) -> bool:
	if would_expose(target):
		return false
	var cd: float = snatch_cd
	snatch_cd = 0.0
	var free: bool = snatch_block_reason(target) == ""
	snatch_cd = cd
	return free


## 지금 낚아채면 드러나나 (불빛 안이고 본모습이 아님)
func would_expose(target: DarkUnit) -> bool:
	return unit_lit(target) and ((true_form_left <= 0.0 and wind_left <= 0) or _sees_all(target))


## 본모습도 못 숨는 빛 (결전의 성문 등, C-260) 안인가
func _sees_all(target: DarkUnit) -> bool:
	return gimmick != null and gimmick.sees_all(target)


## 이 적을 지금 낚아채면 드러난 영주를 때릴 적들 (C-204): 대상과 같은 빛 안의 적 (대상 · 굳은 적 · 달아나는 적 · 추적자 · 방금 보고 굳을 목격자 빼고).
## 처음부터 영주 혼자인 전투 (서장 전투 1 · 2)는 낚아채인 대상도 침 — 적이 하나뿐이면 드러나도 때릴 적이 없었음 (늑대 우두머리, 사용자 2026-12-23).
## 어둠 속이거나 새벽빛만 있는 곳이면 빈 목록
func attackers_for(target: DarkUnit) -> Array[DarkUnit]:
	var list: Array[DarkUnit] = []
	if target == null or ((in_dark_zone(target.pos) or target.pos.x < left_dark) and not _outshines(target)):
		return list
	var around: Array[Dictionary] = lights_at(target.pos)
	if around.is_empty():
		return list
	var back: bool = lord_solo() or (gimmick != null and gimmick.hits_back(target))  # 2막의 강적은 낚아채인 그 자리에서 되받아침
	for unit in stage_units:  # 사람 적 (곧 보고 달아날 목격자)도 침 — 드러난 영주는 누구나 친다 (사용자 2026-12-23)
		if (unit == target and not back) or unit.scenery or unit.team != BattleUnit.Team.ENEMY or not unit.on_stage() or unit.fleeing or unit.is_held() \
				or unit.role == DarkTypes.Role.TRACKER or unit.data.basic_attack == null:
			continue
		for light in around:
			if int(light.kind) == DarkTypes.Light.MOON:
				if moon_lit(unit.pos) and not in_dark_zone(unit.pos) and unit.pos.x >= left_dark:
					list.append(unit)
					break
			elif unit.pos.distance_to(light.pos) < float(light.radius):
				list.append(unit)
				break
	return list


## 빛 속 손의 피해 배율: 처음은 세지만, 버틴 적은 손을 봐서 다음부터는 잘 안 통함
func lit_power(target: DarkUnit) -> float:
	return dark.lit_wary_power if target.wary else dark.lit_snatch_power


## 빛 속에서 버티면 손을 외우는 적인가. 강적 (장치가 따로 있음) · 망령 (빛 속에서만 잡힘) · 영주 혼자 · 서장은 빼고
func _learns_hand(target: DarkUnit) -> bool:
	return not target.data.is_boss and target.tag != "wraith" and not kind in ["prologue", "opening"] and not lord_solo()


## 불빛 속 낚아채기가 줄 피해 (누르기 전에 보여 줌)
func lit_snatch_damage(target: DarkUnit) -> int:
	return maxi(roundi(snatch_damage(target) * (dark.mark_mult if target.marked > 0.0 else 1.0) * lit_power(target)), 1)


## 지금 불빛 속에서 낚아채면 나를 볼 적 모두 (머리 위에 눈): 볼 사람 + 덤빌 적
func eyes_on(target: DarkUnit) -> Array[DarkUnit]:
	var out: Array[DarkUnit] = witnesses_for(target)
	for unit in attackers_for(target):
		if not out.has(unit):
			out.append(unit)
	return out


## 빛이 영주에게 닿음 (치켜든 횃불): 낚아채지 않았어도 드러나, 그 빛 안의 적이 덤빔
func reveal_lord(by: DarkUnit) -> void:
	lord_exposed = dark.lord_exposed_sec
	_lord_attackers = attackers_for(by)
	if not _lord_attackers.has(by):
		_lord_attackers.append(by)
	message.emit("치켜든 횃불에 영주가 드러났다!")


## 드러난 동안: 칠 수 있는 적이 영주를 한 번씩 공격 (원거리는 바로, 근접은 사거리 안일 때만)
func _tick_exposed(dt: float) -> void:
	if lord_exposed <= 0.0:
		return
	var lord: BattleUnit = get_lord()
	if dark.lord_exposed_sec - lord_exposed < dark.lit_penalty_delay - 0.0001:  # 낚아챈 손맛이 먼저, 맞는 것은 조금 뒤
		lord_exposed -= dt
		return
	var waiting: Array[DarkUnit] = []
	var runners: Array[DarkUnit] = []
	for unit in _lord_attackers:
		if lord == null or lord.hp <= 0 or not unit.on_stage() or unit.fleeing:
			continue
		if unit.is_held() or unit.pos.distance_to(lord_spot) > unit.attack_range:
			waiting.append(unit)
			continue
		_hit_lord(unit, lord)
		if unit.strike_first:
			runners.append(unit)
	_lord_attackers = waiting
	lord_exposed = maxf(lord_exposed - dt, 0.0)
	if lord_exposed <= 0.0:
		_lord_attackers.clear()
		for unit in stage_units:  # 못 닿은 사람 적도 드러남이 끝나면 달아남
			if unit.strike_first and unit.on_stage() and not runners.has(unit):
				runners.append(unit)
	for unit in runners:
		unit.strike_first = false
	if not runners.is_empty() and not is_over():
		_make_witnesses(runners)


## 영주가 맞음: 동료와 같은 피해 공식 (영주 방어력 적용). most = 한 번에 맞는 한도 (0 = 없음)
func _hit_lord(attacker: DarkUnit, lord: BattleUnit, mult: float = -1.0, why: String = "드러남", most: int = 0) -> void:
	if mult < 0.0:
		mult = dark.lord_hit_mult * minf(1.0 + dark.lit_again * maxi(lit_snatches - 1, 0), dark.lit_again_most)  # 같은 전투에서 거듭 드러날수록 적이 손을 외움
	var attack: float = attacker.data.attack
	if attacker.has_status(BattleTypes.Status.WEAKEN):
		attack *= dark.weaken_attack_multiplier
	if attacker.has_status(BattleTypes.Status.ATK_UP):
		attack *= 1.0 + attacker.status_value(BattleTypes.Status.ATK_UP) / 100.0
	var skill: SkillData = attacker.data.basic_attack
	var roll: float = rng.randf_range(1.0 - dark.damage_variance, 1.0 + dark.damage_variance)
	var weak: bool = skill.element != BattleTypes.Element.NONE and lord.data.weaknesses.has(skill.element)
	var crit: bool = rng.randf() < dark.crit_chance
	var raw: float = hit_damage(attack * skill.power, roll, dark.weakness_multiplier if weak else 1.0, dark.crit_multiplier if crit else 1.0,
			float(defense_of(lord)), dark.min_damage_ratio) * dark.enemy_damage_mult * mult * (1.0 - dark.trinket_church if _opt(lord, "church_cut_30") and attacker.data.faction == "church" else 1.0)
	var amount: int = maxi(roundi(raw), 1)
	if most > 0:
		amount = mini(amount, most)
	if vow_guard > 0.0 and vow_guard_by != null and vow_guard_by.on_stage():  # 미끼는 없다 (브란 5성): 대신 맞고, 안 쓰러짐
		vow_guard_by.hp = maxi(vow_guard_by.hp - amount, 1)
		hit.emit(attacker, vow_guard_by, amount, {"guard": true})
		return
	lord.take_damage(amount)
	if beats != null:
		beats.hold_lord(lord)
	lord.hit_at = time
	lord_hits += 1
	hit.emit(attacker, lord, amount, {"crit": crit, "weak": weak, "lord": true})
	message.emit("%s → 영주 %d 피해 (%s)" % [attacker.get_display_name(), amount, why])
	if lord.hp > 0 and edicts.has("land_prayer") and not prayer_used and lord.hp_ratio() < rules.prayer_hp:  # 「영지의 기도」 (C-160, 그대로): 밤에 한 번 보호막
		prayer_used = true
		lord.shield = maxi(roundi(lord.data.max_hp * float(edicts.land_prayer) / 100.0), 1)
		message.emit("영지의 기도 — 「…다들 기다리고 있어.」 (보호막 %d)" % lord.shield)
	if lord.hp <= 0 and edicts.has("undying_coffin") and not coffin_used:  # 칙령 「불사의 관」: 밤에 한 번 영주 HP 0에 HP N%로 일어남 (C-204 덧붙임)
		coffin_used = true
		lord.hp = maxi(floori(lord.data.max_hp * float(edicts.undying_coffin) / 100.0), 1)
		_fill_thirst(thirst_max())
		message.emit("불사의 관이 삐걱이며 영주를 일으킨다! 목이 탄다. (HP %d · 갈증 가득)" % lord.hp)
	if lord.hp <= 0 and not lord_survived and _opt(lord, "survive_once"):  # 장신구 「해골 반지」
		lord_survived = true
		lord.hp = 1
		message.emit("해골 반지에 금이 간다. 영주는 쓰러지지 않는다! (HP 1)")
	if lord.hp <= 0:
		lord_down = true
		message.emit("영주가 쓰러졌다 — 세바스가 영주를 끌고 달아난다")


## 적 하나가 지금 불빛 안인가 (낚아채기 · 한 획이 보는 것). 「돌아보지 마」에 굳은 적은 그동안 어둠 속으로 침
func unit_lit(unit: DarkUnit) -> bool:
	if unit != null and _outshines(unit):
		return true
	if unit != null and vow_shade > 0.0 and unit.rooted > 0.0 and not unit.is_ally():  # 숲이 된 자리 (하겐 5성)
		return false
	if unit != null and unit.rooted > 0.0 and stage_flag("trap_shade"):  # 사연 「옛 사냥터」: 덫에 걸린 적 발밑만 그늘
		return false
	return unit != null and unit.shrouded <= 0.0 and is_lit(unit.pos)


## 제 손에 든 큰 빛이 안개 · 연기를 이기는 강적인가 (2막의 브론 · 이졸데). 빛이 모두 멈춘 동안은 아님
func _outshines(unit: DarkUnit) -> bool:
	return gimmick != null and vow_blind <= 0.0 and gimmick.outshines(unit)


## 낚아채기 재사용 (레벨업 강화까지, C-308)
func snatch_cooldown() -> float:
	var wings: float = float(edicts.get("silent_wings", 0.0)) / 100.0 if _wings_left > 0.0 else 0.0
	return dark.snatch_cooldown * pow(dark.snatch_up_cd, int(snatch_up.get("cd", 0))) * (1.0 - wings)


## 낚아채기 (왼쪽 클릭). 어둠 속이면 지닌 피가 차고, 불빛 안이면 그 자리에 드러나 맞음 + 같은 빛 안의 사람 적이 달아남 (C-204).
## 추적자가 있으면 낚아챈 자리에 횃불을 던짐. 썼으면 true
func snatch(target: DarkUnit) -> bool:
	if snatch_block_reason(target) != "":
		return false
	snatches += 1
	var lit: bool = would_expose(target)
	var killed: bool = _snatch_hit(target, 1.0, false)
	if _free_snatch:  # 선제: 첫 낚아채기는 재사용 없음
		snatch_cd = 0.0
	elif true_form_left > 0.0:
		snatch_cd = dark.true_form_snatch_cd
	elif frenzy_left > 0.0:
		snatch_cd = dark.frenzy_snatch_cd
	else:
		snatch_cd = maxf(snatch_cooldown(), dark.lit_snatch_cooldown) if lit else snatch_cooldown()  # 드러난 손은 늦게 돌아옴
	if _snatch_again:  # 전용 아이템 「끊어진 밧줄」 (카스)
		snatch_cd = 0.0
		_snatch_again = false
	if killed and not lit and int(edicts.get("tag_blood", 0)) >= EdictSet.TITLE:  # 칭호 「피의 군주」: 손이 바로 돌아옴
		snatch_cd = minf(snatch_cd, dark.edict_blood3_snatch_cd)
	_free_snatch = false
	if killed and _opt(get_lord(), "kill_haste"):
		snatch_cd = minf(snatch_cd, dark.trinket_haste)
	snatch_cd_from = snatch_cd
	check_over()
	changed.emit()
	return true


## 칙령 「날카로운 송곳니」: 전투마다 손 (낚아채기 · 한 획)으로 쓰러뜨린 첫 사냥감
func _feed_fangs(target: DarkUnit) -> void:
	if _fangs_fed or not edicts.has("sharp_fangs") or not has_blood(target):
		return
	_fangs_fed = true
	_gain_blood(roundi(edicts.sharp_fangs))
	message.emit("날카로운 송곳니 — 지닌 피 +%d" % roundi(edicts.sharp_fangs))


## 낚아채는 한 대 (낚아채기 · 「남김없이」가 같이 씀). power = 피해 배율, fang = 「남김없이」 (얻는 피 ×2). 쓰러뜨렸으면 true
func _snatch_hit(target: DarkUnit, power: float, fang: bool) -> bool:
	var wind: bool = wind_left > 0 and true_form_left <= 0.0 and unit_lit(target) and not _sees_all(target)  # 칙령 「바람 탓」: 첫 불빛 속 손은 안 드러남
	var form: bool = wind or true_form_left > 0.0 and not _sees_all(target)  # 본모습: 불빛을 무시하고 낚아챔 (안 드러남 · 피도 참). 본 사람 적은 그대로 목격자
	var in_light: bool = unit_lit(target)
	var lit: bool = in_light and not form
	var spot: Vector2 = target.pos
	var seen: Array[DarkUnit] = []
	if wind:
		wind_left -= 1
		message.emit("불이 잠깐 누웠다 일어났다 — 바람 탓이다 (안 드러남)")
	elif in_light:
		seen = _crowd_around(target) if revealed else _only_witness(target)
		if fang and revealed:
			seen = []
			for unit in stage_units:
				if unit != target and unit.on_stage() and not unit.fleeing and _may_witness(unit):
					seen.append(unit)
	var amount: int = maxi(roundi(snatch_damage(target) * power * (dark.mark_mult if target.marked > 0.0 else 1.0) * (lit_power(target) if lit and not fang else 1.0)), 1)
	if beats != null and beats.one_blow(target):
		amount = maxi(amount, target.hp + target.shield)
	target.charmed = 0.0
	_exclusive_on_snatch(target)
	eye = spot
	if lit:  # 불빛 안 (C-204): 그 자리에 잠깐 드러남 → 같은 빛 안의 적이 영주를 침
		if gimmick == null or gimmick.counts_lit(target):  # 2막 강적에게 뻗은 손은 「거듭 드러날수록 아픈 벌」에 안 셈 (장치의 값이 따로 있음)
			lit_snatches += 1
		lord_exposed = dark.lord_exposed_sec
		_lord_attackers = attackers_for(target)
	lord_spot = spot  # 영주 자리 = 마지막으로 낚아챈 자리 (동료가 없으면 적이 이리로 덤빔)
	_lord_placed = true
	lord_stay = dark.lord_stay_sec
	message.emit("%s: %s %d 피해%s" % ["남김없이" if fang else "낚아챘다", target.get_display_name(), amount, " (불빛 안 · 드러났다!)" if lit else ""])
	cycle_pending = 0.0
	var captured: bool = subdue_mode and can_subdue(target) and amount >= target.hp + target.shield
	if captured:  # 제압: 쓰러뜨리는 대신 포로로 (지닌 피 · 전리품 없음)
		target.hp = 1
		target.subdued = true
		target.fleeing = false
		target.lured = 0.0
		if focus_target == target:
			focus_target = null
		hit.emit(null, target, amount, {"snatch": true, "lit": lit, "subdue": true})
		message.emit("%s 제압했다 (포로)" % BattleTypes.josa(target.get_display_name(), "을", "를"))
		knocked_out.emit(target, foes_left() == 0)
	else:
		damage(target, amount, null, {"snatch": true, "lit": lit})
	var killed: bool = not target.is_active()
	if not revealed and (killed or captured):  # 쓰러뜨리면 아무도 못 봄
		seen = []
	if lit and not killed and _learns_hand(target):
		target.wary = true
	if menace != null:
		menace.touched(target, lit)
	arts.touched(target, lit)
	if target == _thrower:  # 2막: 팔을 든 적을 붙들면 횃불을 떨어뜨림 (안 쓰러져도)
		_drop_torch()
	if target.tag == "silver" and not killed and carried_blood > 0:  # 은 수도사: 낚아채면 손이 덴다
		carried_blood = maxi(carried_blood - dark.silver_burn, 0)
		message.emit("은에 손이 데었다 (지닌 피 −%d)" % dark.silver_burn)
	if not lit and has_blood(target) and not captured:
		if get_lord() != null and get_lord().hp > 0:  # 피를 마심: 영주 HP도 조금
			get_lord().heal(dark.sip_heal_kill if killed else dark.sip_heal)
		_gain_blood((dark.snatch_kill_gain if killed else (0 if order_running else dark.snatch_gain)) * (dark.fang_gain_mult if fang else 1) + (dark.snatch_up_blood if killed and int(snatch_up.get("blood", 0)) > 0 else 0))
	if killed and not captured:
		_feed_fangs(target)
	if killed and target == _kneel_to:  # 칙령 「고개를 들지 마라」
		_kneel_to = null
		for unit in stage_units:
			if unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
				freeze(unit, float(edicts.kneel))
		message.emit("고개를 들지 마라 — 남은 적이 %s초 동안 바닥만 본다" % sec(float(edicts.kneel)))
	if lit and killed and has_blood(target) and not captured:  # 불빛 속 한 방: 쓰러뜨렸을 때만 피가 참
		_gain_blood(dark.lit_kill_blood)
	if lit and killed:
		lit_kills += 1
	if fang and killed and skill_cd.has("dh_stroke"):  # 「남김없이」로 쓰러뜨리면 한 획 재사용이 바로 참
		skill_cd["dh_stroke"] = 0.0
	if trail_left > 0.0:  # 「붉은 자국」: 낚아챈 자리에 어둠이 남음
		add_dark_zone(spot, dark.trail_width / 2.0, dark.trail_life)
	if lit and not seen.is_empty():  # 본 사람 적도 드러난 영주를 침: 먼저 달려들어 한 대 치고 (원거리는 바로), 그다음 (또는 드러남이 끝나면) 굳어 달아남
		var now: Array[DarkUnit] = []
		for unit in seen:
			if _lord_attackers.has(unit) and lord_exposed > 0.0:
				unit.strike_first = true
				unit.lured = 0.0
			else:
				now.append(unit)
		seen = now
	if not seen.is_empty():
		_make_witnesses(seen)
	if lit:
		_howl(spot, target)
	_tracker_throw(spot)
	if gimmick != null:
		gimmick.snatched(target, killed)
	if vow_grab > 0.0 and not _vow_grabbing:  # 외상 없는 손 (카스 5성): 어둠 속의 다른 적 하나도 함께
		_vow_grabbing = true
		for other: DarkUnit in stage_units.duplicate():
			if other != target and not other.is_ally() and other.on_stage() and not unit_lit(other) and other.tag != "wraith":
				_snatch_hit(other, dark.vow_grab_power, false)
				break
		_vow_grabbing = false
	snatched.emit(target, lit, killed)
	return killed


# ── 동료 전용 아이템 (C-264, exclusives.csv): 재주가 만든 기회를 영주가 낚아채면 저절로 ───

## 이 전용 아이템을 끼고 서 있는 동료 (없으면 null)
func _exclusive_owner(id: String) -> DarkUnit:
	for unit in stage_units:
		if unit.is_ally() and unit.on_stage() and unit.data.gear_options.has(id):
			return unit
	return null


## 효과 숫자. 주인이 없거나 쓰러졌으면 0
func _exclusive_value(id: String) -> float:
	return ExclusiveData.of(id).value if _exclusive_owner(id) != null else 0.0


## 낚아챈 적 (쓰러지기 전)을 보고 하겐 · 브란 · 카스 · 엘린의 효과를 냄 (하겐의 피해는 snatch_damage에서 이미 셈)
func _exclusive_on_snatch(target: DarkUnit) -> void:
	var bram: DarkUnit = _exclusive_owner("ex_bram") if target.rooted > 0.0 else null
	if bram != null:
		_exclusive_say(bram, "ex_bram", "피해 +%d%%" % roundi(_exclusive_value("ex_bram") * 100.0))
	if target.pulled and target.taunt_left > 0.0:  # 끌어낸 적마다 한 번
		target.pulled = false
		var brann: DarkUnit = _exclusive_owner("ex_brann")
		if brann != null:
			var healed: int = brann.heal(maxi(roundi(brann.data.max_hp * _exclusive_value("ex_brann")), 1))
			_exclusive_say(brann, "ex_brann", "HP +%d" % healed)
	if target.seized > 0.0:  # 붙잡은 적마다 한 번 (끝없이 이어지지 않게)
		target.seized = 0.0
		var kas: DarkUnit = _exclusive_owner("ex_kas")
		if kas != null:
			_snatch_again = true
			_exclusive_say(kas, "ex_kas", "낚아채기 바로 다시")
	if dark_zones.any(func(z: Dictionary) -> bool: return z.get("incense", false) and target.pos.distance_to(z.pos) < float(z.radius)):
		var elin: DarkUnit = _exclusive_owner("ex_elin")
		if elin != null:
			for ally in stage_units:
				if ally.is_ally() and ally.on_stage():
					ally.heal(maxi(roundi(ally.data.max_hp * _exclusive_value("ex_elin")), 1))
			_exclusive_say(elin, "ex_elin", "모두 HP +%d%%" % roundi(_exclusive_value("ex_elin") * 100.0))


## 전용 스킬 (exclusives.csv skill): 끼고 있으면 대기가 찰 때마다 저절로
var _exclusive_skills := DarkExclusiveSkills.new()


func _tick_exclusives(dt: float) -> void:
	for used: Dictionary in _exclusive_skills.step(self, dt):
		_exclusive_say(used.unit, String(used.id), String(used.text))


## 「추적자의 화살통」 (세라): 횃불을 떨어뜨리면 지닌 피 +
func _quiver_blood(unit: DarkUnit) -> void:
	if unit.data.gear_options.has("ex_sera"):
		var gain: int = roundi(ExclusiveData.of("ex_sera").value)
		_gain_blood(gain)
		_exclusive_say(unit, "ex_sera", "지닌 피 +%d" % gain)


func _exclusive_say(unit: DarkUnit, id: String, text: String) -> void:
	message.emit("%s의 「%s」: %s" % [unit.get_display_name(), ExclusiveData.of(id).display_name, text])
	exclusive_used.emit(unit, text)


## 진행표가 피를 줌 (구출 전투)
func gain_blood(amount: int) -> void:
	_gain_blood(amount)
	changed.emit()


## 지닌 피를 얻음 (상한까지) + 갈증 게이지
func _gain_blood(amount: int) -> void:
	if amount <= 0:
		return
	carried_blood = mini(carried_blood + amount, blood_max)
	_fill_thirst(amount)


## 본 사람 적들: 굳었다가 달아남
## 공개 뒤: 본 사람 적 하나가 팔을 들고, 손이 닿은 자리에서 가장 가까운 어둠에 횃불을 던짐 (떨어질 자리는 미리 보임)
func _answer_with_fire(seen: Array[DarkUnit]) -> void:
	if (defense_mode and wave_offset + wave_index < 1) or _throw_wait > 0.0 or flares.size() >= maxi(dark.reveal_flares - int(edicts.get("fewer_torches", 0)), 1):  # 칙령 「철의 통금」
		return
	var spot: Vector2 = _near_dark(lord_spot)
	if spot == Vector2.INF:
		return
	for unit in seen:
		if unit.data.humanoid and unit.on_stage() and not unit.is_held():
			_thrower = unit
			add_flare(spot, unit.pos, dark.reveal_windup)
			_thrown = flares[-1]
			_thrown.life = dark.reveal_life  # 내버려 두면 오래, 넓게 어둠을 빼앗음
			_thrown.radius = dark.reveal_radius
			_throw_wait = dark.flare_cooldown * (1.0 + float(edicts.get("slow_torches", 0.0)) / 100.0)  # 칙령 「공범의 마을」
			_torch_wave = wave_index
			_torch_wait = 0.0
			skill_felt.emit(unit, "startle", "횃불을 든다!")
			message.emit("%s 어둠에 횃불을 던지려 한다 (%s초 안에 붙들면 떨어뜨림)" % [BattleTypes.josa(unit.get_display_name(), "이", "가"), sec(dark.reveal_windup)])
			flare_thrown.emit(unit.pos, spot)
			return


## 그 자리에서 가장 가까운 어둠 (없으면 INF)
func _near_dark(from: Vector2) -> Vector2:
	for ring in range(0, 9):
		for i in 12:
			var p: Vector2 = clamp_stage(from + Vector2.RIGHT.rotated(TAU * i / 12.0) * 30.0 * ring)
			if not is_lit(p):
				return p
	return Vector2.INF


func _tick_thrower(dt: float) -> void:
	_throw_wait = maxf(_throw_wait - dt, 0.0)
	if _thrower == null:
		if defense_mode and wave_offset + wave_index >= 1 and _torch_wave != wave_index:  # 성 앞: 조심해서 안 들켜도 웨이브마다 한 번은 의심스러운 어둠에 던짐
			_torch_wait += dt
			if _torch_wait >= dark.reveal_suspect:
				_torch_wait = 0.0
				_answer_with_fire(stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage()))
		return
	if float(_thrown.get("delay", 0.0)) <= 0.0:
		_thrower = null
	elif not _thrower.on_stage() or _thrower.is_held():  # 던지기 전에 붙들림
		_drop_torch()


func _drop_torch() -> void:
	flares.erase(_thrown)
	_thrower = null
	message.emit("횃불을 떨어뜨렸다")


## 지금 횃불을 던지려고 팔을 든 적 (없으면 null)
func torch_hand() -> DarkUnit:
	return _thrower


func _make_witnesses(seen: Array[DarkUnit]) -> void:
	if revealed:
		_answer_with_fire(seen)
		return
	var runners: Array[DarkUnit] = []
	for unit in seen:
		unit.lured = 0.0
		unit.puppet = 0.0
		if defense_mode:  # 성 앞 방어: 달아나지 않고 바로 영주에게 (사용자 2027-01-02). 의심도 안 생김
			_turn_on_lord(unit)
			message.emit("%s 물러서지 않는다 — 영주에게 덤빈다!" % BattleTypes.josa(unit.get_display_name(), "은", "는"))
			continue
		var alone: bool = true  # 마지막으로 혼자 남은 사람 적: 달아나지 않고 영주에게 덤빔 (그 적으로는 의심 없음, C-204 덧붙임)
		for other in stage_units:
			if other != unit and other.team == BattleUnit.Team.ENEMY and other.on_stage():
				alone = false
		if alone:
			_turn_on_lord(unit)
			message.emit("%s 혼자 남았다 — 달아나지 않고 영주에게 덤빈다!" % BattleTypes.josa(unit.get_display_name(), "이", "가"))
			continue
		unit.fleeing = true
		freeze(unit, dark.witness_freeze + (dark.edict_shadow3_freeze if int(edicts.get("tag_shadow", 0)) >= EdictSet.TITLE else 0.0))
		runners.append(unit)
	if runners.is_empty():
		return
	message.emit("봤다! %d명이 겁에 질려 달아난다" % runners.size())
	witnessed.emit(runners)


## 이제부터 영주만 쫓음
func _turn_on_lord(unit: DarkUnit) -> void:
	unit.hunting = true
	unit.noticed = true
	unit.door_left = -1.0


# ── 갈증 게이지 · 본모습 (2-3) ─────────────────────────

## 갈증 게이지가 가득일 때의 값 (스킬에 쓴 지닌 피 + 낚아채기로 얻은 지닌 피만큼 참. 밤 동안 이어짐)
func thirst_max() -> float:
	return dark.thirst_full * (1.0 - thirst_ease)


func thirst_ratio() -> float:
	return clampf(thirst_gauge / maxf(thirst_max(), 1.0), 0.0, 1.0)


func _fill_thirst(amount: float) -> void:
	if true_form_left > 0.0:
		return
	thirst_gauge = minf(thirst_gauge + amount, thirst_max())


## 본모습을 못 쓰는 이유 ("" = 쓸 수 있음)
func true_form_block_reason() -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if true_form_left > 0.0:
		return "본모습 중"
	if thirst_gauge + 0.0001 < thirst_max():
		return "갈증 게이지 %d / %d" % [floori(thirst_gauge), roundi(thirst_max())]
	return ""


## 본모습이 될 때 · 풀릴 때: 영주 둘레의 적이 form_push 거리까지 밀려남 (피해 없음). hold초 동안 그 자리에 굳음. 화면에서는 미끄러지듯 따라감 (DarkActor.follow).
## 못 움직이는 적 (걸음 0) · 덫에 걸린 적은 그대로
func _push_from_lord(hold: float = 0.0) -> void:
	var at: Vector2 = lord_place()
	for unit in stage_units:
		if unit.is_ally() or not unit.on_stage() or unit.data.speed <= 0.0 or unit.rooted > 0.0:
			continue
		var gap: float = unit.pos.distance_to(at)
		if gap >= dark.form_push:
			continue
		var side: float = -1.0 if unit.pos.x < at.x else 1.0
		var way: Vector2 = (unit.pos - at) / gap if gap > 1.0 else Vector2(side, 0.0)
		var step: float = minf(dark.form_push - gap, dark.form_push_most)
		var to: Vector2 = clamp_stage(unit.pos + way * step)
		if to.distance_to(at) < gap + step * 0.8:  # 무대 끝에 막힘: 돌려 보며 가장 멀어지는 쪽으로 (벽을 따라 미끄러짐)
			for i in 16:
				var turned: Vector2 = clamp_stage(unit.pos + way.rotated(TAU * i / 16.0) * step)
				if turned.distance_to(at) > to.distance_to(at) + 1.0:
					to = turned
		unit.pos = to
		freeze(unit, hold)


## 본모습 (6번 키): 8초 동안 불빛을 무시하고 낚아챔 (안 드러남 · 재사용 1.5초). 그동안 본 사람 적은 목격자. 끝나면 그 전투 동안 스킬 지닌 피 값 +1
func use_true_form() -> bool:
	if true_form_block_reason() != "":
		return false
	thirst_gauge = 0.0
	true_form_left = dark.true_form_seconds
	snatch_cd = minf(snatch_cd, dark.true_form_snatch_cd)
	_push_from_lord()
	message.emit("본모습 — %s초 동안 불빛이 영주를 막지 못한다" % sec(true_form_left))
	true_form_changed.emit(true)
	changed.emit()
	return true


# ── 영주 스킬 15 (3-1) ────────────────────────────────

## 스킬 id → 찍는 것: none (바로) · enemy (적) · ally (동료, 안 찍으면 알아서) · spot (자리) · light (든 횃불 · 꽂힌 횃불) · line (끌어 긋기)
const SKILL_TARGETS: Dictionary = {
	"dh_veil": "none", "dh_mist": "spot", "dh_eclipse": "spot", "dh_snuff": "light",
	"dh_whisper": "enemy", "dh_puppet": "enemy", "dh_tether": "throw",
	"dh_stroke": "line", "dh_mark": "enemy", "dh_trail": "none", "dh_fang": "enemy",
	"dh_bless": "none", "dh_dread": "none", "dh_frenzy": "none", "dh_oath": "ally",
	"a2_leash": "enemy", "a2_wall": "wall",  # 시험판
}


func skill_target_kind(skill: SkillData) -> String:
	if skill == null or (skill.evolved and skill.id == "dh_oath"):  # 도는 잔: 모두에게서
		return "none"
	if orders and skill.id == "dh_mark":
		return "order"
	if strings and skill.id == "dh_puppet":
		return "drag"
	return String(SKILL_TARGETS.get(skill.id, "none"))


## 이 전투에 변형해서 들고 온 스킬인가
func is_evolved(id: String) -> bool:
	return lord_skills.any(func(s: SkillData) -> bool: return s.id == id and s.evolved)


## 변형한 스킬이 하나 더 잡는 적: target에서 가장 가까운 (form_reach 안) · fits에 맞는 적. 없으면 null
func _next_foe(target: DarkUnit, from: Vector2, fits: Callable) -> DarkUnit:
	var best: DarkUnit = null
	var best_d: float = dark.form_reach
	for unit in stage_units:
		if unit != target and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.scenery and unit.pos.distance_to(from) <= best_d and fits.call(unit):
			best = unit
			best_d = unit.pos.distance_to(from)
	return best


## 변형이 붙이는 표식 (박쥐 떼 · 월식). 이미 어둠 속이라 굳지는 않음
func _form_mark(unit: DarkUnit) -> void:
	unit.marked = maxf(unit.marked, dark.form_mark)
	unit.mark_lit = false


## 대상을 찍어야 하는 스킬인가 (화면: 조준). 동료를 고르는 스킬 (서약의 잔)은 안 찍어도 나감
func needs_target(skill: SkillData) -> bool:
	return skill_target_kind(skill) in ["enemy", "spot", "light", "line", "throw", "order", "drag", "wall"]


## 지닌 피 값 (본모습이 끝난 뒤엔 그 전투 동안 +1)
func skill_cost(skill: SkillData) -> int:
	if skill.cost_type != BattleTypes.Cost.CARRIED_BLOOD:
		return 0
	return skill.cost + (dark.true_form_cost_up if true_form_done else 0)


## 스킬 효과 배율: 카드 다듬기 「효과 +20%」가 SkillData.power에 곱해져 옴 (기본 1)
func _scale(skill: SkillData) -> float:
	return skill.power if skill.power > 0.0 else 1.0


## 스킬을 못 쓰는 이유 ("" = 쓸 수 있음). target이 null · spot이 없으면 대상 조건은 안 봄 (조준을 시작해도 되는지)
func skill_block_reason(skill: SkillData, target: DarkUnit = null, spot: Vector2 = Vector2(-1, -1)) -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if skill == null or not lord_skills.has(skill):
		return "안 낀 스킬"
	if string_unit != null:
		return "실을 쥐고 있어요"
	if not order_queue.is_empty():
		return "차례로 사냥하는 중"
	if beats != null and beats.skill_block(skill.id) != "":
		return beats.skill_block(skill.id)
	if float(skill_cd.get(skill.id, 0.0)) > 0.0001:
		return "재사용 %s초" % sec(ceilf(float(skill_cd[skill.id]) * 10.0) / 10.0)
	if carried_blood < skill_cost(skill):
		return "지닌 피가 모자라요 (%d 필요)" % skill_cost(skill)
	var foe_ok: bool = target != null and target.team == BattleUnit.Team.ENEMY and target.on_stage()
	if target != null and skill_target_kind(skill) in ["enemy", "throw", "order", "drag"] and not foe_ok:
		return "대상이 될 적이 없음"
	if foe_ok and target.scenery and not skill.id in ["dh_fang", "dh_mark"]:  # 거울의 방
		return "%s 낚아채거나, 적을 던져 맞혀야 깨져요" % BattleTypes.josa(target.get_display_name(), "은", "는")
	match skill.id:
		"dh_veil":
			if not _has_dousable():
				return _no_douse("끌 불이 없어요")
		"dh_snuff":
			if (target != null or spot.x >= 0.0) and snuff_target(target, spot).is_empty():
				return _no_douse("누를 횃불이 없어요")
			if target == null and spot.x < 0.0 and not _has_torch_or_flare():
				return _no_douse("누를 횃불이 없어요")
		"dh_whisper":
			if foe_ok and not target.can_be_lured():
				return "%s 안 넘어가요" % BattleTypes.josa(target.get_display_name(), "은", "는")
		"dh_puppet":
			if foe_ok and (target.data.is_boss or target.role == DarkTypes.Role.BOSS or target.role == DarkTypes.Role.TRACKER):
				return "%s 안 넘어가요" % BattleTypes.josa(target.get_display_name(), "은", "는")
			if foe_ok and time < target.puppet_resist_until:
				return "아직 다시 못 걸어요 (내성)"
		"dh_fang":
			if foe_ok and dazzle > 0.0001:
				return "눈이 부셔요"
			if foe_ok and in_web(target.pos):
				return "거미줄이 손을 막아요"
		"dh_stroke":
			if dazzle > 0.0001:
				return "눈이 부셔요"
		"dh_bless", "dh_frenzy":
			if _allies_left() == 0:
				return "동료가 없어요"
		"dh_dread":
			if not stage_units.any(func(u: DarkUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.on_stage() and (u.fleeing or (skill.evolved and unit_lit(u)))) and (menace == null or menace.by == null):
				return "달아나거나 노리는 적이 없어요"
		"dh_oath":
			var giver: DarkUnit = oath_giver(target)
			if giver == null:
				return "피를 내줄 동료가 없어요 (HP %d%% 아래는 안 됨)" % roundi(dark.oath_hp_ratio * 100)
		"a2_leash":
			if foe_ok and (not can_fly(target) or target.role == DarkTypes.Role.TRACKER):
				return "%s 안 묶여요" % BattleTypes.josa(target.get_display_name(), "은", "는")
			if foe_ok and target.leash > 0.0:
				return "이미 묶여 있어요"
		"dh_mist", "dh_eclipse", "dh_tether", "dh_mark", "dh_trail", "a2_wall":
			pass
		_:
			return "모르는 스킬"
	return ""


## 스킬 쓰기 (1 ~ 4번 칸). enemy · light는 target, spot은 spot, 한 획 (line)은 spot → spot2. 썼으면 true
func use_skill(skill: SkillData, target: DarkUnit = null, spot: Vector2 = Vector2(-1, -1), spot2: Vector2 = Vector2(-1, -1)) -> bool:
	if skill_block_reason(skill, target, spot) != "":
		return false
	var kind: String = skill_target_kind(skill)
	if kind in ["enemy", "order", "drag"] and target == null:
		return false
	if kind == "spot" and spot.x < 0.0:
		return false
	if kind in ["line", "wall"] and (spot.x < 0.0 or spot2.x < 0.0):
		return false
	if kind == "wall" and spot.distance_to(spot2) < dark.wall_least:
		return false
	if kind == "light" and snuff_target(target, spot).is_empty():
		return false
	if kind == "throw":
		if target == null:
			return false
		if spot == Vector2(-1, -1):  # 자리를 안 정함 (영주 AI): 가까운 어둠으로
			spot = target.pos - _dark_dir(target.pos, dark.throw_length) * dark.throw_length
		if throw_path(target, spot) == Vector2.ZERO:
			return false
	var k: float = _scale(skill)
	var cost: int = skill_cost(skill)
	skill_casting.emit(skill.id, target, spot)
	match skill.id:
		"dh_veil":
			var caught: Array = stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and not u.data.is_boss and u.role != DarkTypes.Role.BOSS and unit_lit(u))
			_veil(k)
			for unit: DarkUnit in caught:  # 불이 꺼지는 순간: 빛에 익은 눈이 멂
				if not unit_lit(unit):
					freeze(unit, dark.veil_startle)
					skill_felt.emit(unit, "startle", "앞이 안 보인다!")
					if skill.evolved:
						_form_mark(unit)
		"dh_mist":
			add_dark_zone(spot, dark.smoke_radius, dark.smoke_seconds * k)
			dark_zones[-1]["bleed"] = dark.fog_interval / 2.0  # 다음 피해까지
			dark_zones[-1]["thrown"] = []  # 던져 넣은 적
			if skill.evolved:
				for unit in stage_units:
					if not unit.is_ally() and unit.on_stage() and not unit.data.is_boss and unit.pos.distance_to(spot) < dark.smoke_radius:
						freeze(unit, dark.form_mist)
						skill_felt.emit(unit, "startle", "여기가 어디지?")
			message.emit(skill.display_name + ": 찍은 자리가 %s초 동안 어둠" % sec(dark.smoke_seconds * k))
		"dh_eclipse":
			eclipse_zones.append({"pos": spot, "radius": dark.eclipse_radius, "life": dark.eclipse_seconds * k})
			if skill.evolved:
				for unit in stage_units:
					if not unit.is_ally() and unit.on_stage() and unit.pos.distance_to(spot) < dark.eclipse_radius:
						_form_mark(unit)
			message.emit("달 가리기: 못 끄는 빛까지 %s초 가렸다" % sec(dark.eclipse_seconds * k))
		"dh_snuff":
			var from: Vector2 = _snuff(snuff_target(target, spot), k)
			var snuffed: int = 1
			if skill.evolved:
				var more: Dictionary = _next_torch(from)
				if not more.is_empty():
					_snuff(more, k)
					snuffed = 2
			snatch_cd = 0.0  # 삼킨 손으로 바로
			message.emit("%s: 횃불 %s 눌러 껐다 (지닌 피 +%d)" % [skill.display_name, "하나를" if snuffed == 1 else "둘을", dark.snuff_blood * snuffed])
		"dh_whisper":
			var heard: Array[DarkUnit] = [target]
			var echo: DarkUnit = _next_foe(target, target.pos, func(u: DarkUnit) -> bool: return u.can_be_lured()) if skill.evolved else null
			if echo != null:
				heard.append(echo)
			for unit in heard:
				unit.lured = dark.whisper_seconds * k
				unit.noticed = true
			message.emit("속삭임: %s 홀린 듯 어둠으로 걸어 나온다" % BattleTypes.josa(target.get_display_name(), "이", "가"))
		"dh_puppet":
			if strings:
				_take_string(target, spot, k)
			else:
				_puppet(target, spot, k)
			var second: DarkUnit = _next_foe(target, target.pos, func(u: DarkUnit) -> bool: return not u.data.is_boss and u.role != DarkTypes.Role.BOSS and u.role != DarkTypes.Role.TRACKER and time >= u.puppet_resist_until) if skill.evolved and not strings else null
			if second != null:
				_puppet(second, spot, k)
		"dh_tether":
			var way: Vector2 = throw_path(target, spot)
			_throw(target, way * k)
			var also: DarkUnit = _next_foe(target, target.pos, func(_u: DarkUnit) -> bool: return true) if skill.evolved else null
			if also != null:
				_throw(also, way * k)
			message.emit("내던지기: %s 날아간다" % BattleTypes.josa(target.get_display_name(), "이", "가") if can_fly(target) else "내던지기: %s 휘청일 뿐 안 날아간다" % BattleTypes.josa(target.get_display_name(), "은", "는"))
		"dh_stroke":
			_stroke(spot, spot2, k)
		"a2_leash":
			target.leash = dark.leash_seconds * k
			target.leash_spot = target.pos
			target.lured = 0.0
			target.noticed = true
			add_dark_zone(target.pos, dark.leash_dark, target.leash)
			message.emit("그림자 목줄: %s 묶였다" % BattleTypes.josa(target.get_display_name(), "이", "가"))
		"a2_wall":
			_raise_wall(clamp_stage(spot), wall_end(spot, spot2), k)
		"dh_mark":
			if orders:
				_set_order(target, k)
			else:
				var marked: Array[DarkUnit] = _mark_targets(target, stage_units.size() if skill.evolved else dark.mark_count)
				for unit in marked:
					unit.marked = dark.mark_seconds * k * (dark.form_mark_all if skill.evolved else 1.0)
					unit.mark_lit = unit_lit(unit)
				message.emit("피의 표식: 적 %d명" % marked.size())
		"dh_trail":
			trail_left = dark.trail_seconds * k
			if skill.evolved:
				var steps: Array = stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage() and unit_lit(u))
				for unit: DarkUnit in steps.slice(0, dark.form_trail):
					add_dark_zone(unit.pos, dark.trail_width / 2.0, dark.trail_life)
			message.emit("붉은 자국: %s초 동안 손이 지난 자리에 어둠이 남는다" % sec(dark.trail_seconds * k))
		"dh_fang":
			var bitten: DarkUnit = _next_foe(target, target.pos, func(u: DarkUnit) -> bool: return not unit_lit(u) and u.tag != "wraith" and not in_web(u.pos)) if skill.evolved else null
			_snatch_hit(target, dark.fang_power * k, true)
			if bitten != null and bitten.on_stage() and not is_over():
				_snatch_hit(bitten, dark.fang_power * dark.form_fang * k, true)
		"dh_bless":
			for unit in stage_units:
				if unit.is_ally() and unit.on_stage():
					var amount: int = bless_amount(k)
					var spare: int = amount - unit.heal(amount)
					if skill.evolved and spare > 0:
						unit.shield = maxi(unit.shield, mini(unit.shield + spare, roundi(unit.data.max_hp * dark.form_shield)))
						skill_felt.emit(unit, "shield", "방패 %d" % unit.shield)
					unit.haste = dark.bless_seconds
			message.emit("피의 가호: 동료 전원 HP +%d · %s초 동안 공격이 빨라짐" % [bless_amount(k), sec(dark.bless_seconds)])
		"dh_dread":
			var held: int = 0
			for unit in stage_units:
				if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and (unit.fleeing or (menace != null and menace.by == unit)):
					freeze(unit, dark.dread_seconds * k)
					unit.shrouded = dark.dread_seconds * k
					held += 1
				elif skill.evolved and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.data.is_boss and unit.role != DarkTypes.Role.BOSS and unit_lit(unit):
					freeze(unit, dark.form_dread * k)
					unit.shrouded = dark.form_dread * k
					held += 1
			message.emit("돌아보지 마: %d명이 굳었다" % held)
		"dh_frenzy":
			frenzy_left = dark.frenzy_seconds * k
			_frenzy_more = 0.0
			snatch_cd = minf(snatch_cd, dark.frenzy_snatch_cd)
			message.emit("붉은 밤: %s초 동안 동료 공격 +%d%% · 낚아채기가 빨라짐" % [sec(dark.frenzy_seconds * k), roundi(dark.frenzy_attack * 100)])
		"dh_oath":
			var givers: Array[DarkUnit] = [oath_giver(target)]
			if skill.evolved:
				givers.assign(stage_units.filter(func(u: DarkUnit) -> bool: return u.is_ally() and u.on_stage() and u.hp > 1))
			var fury: int = dark.form_oath_fury if skill.evolved else dark.oath_fury
			var paid: int = 0
			for giver in givers:
				var one: int = mini(floori(giver.hp * (dark.form_oath_hp if skill.evolved else dark.oath_hp_ratio)), giver.hp - 1)
				giver.hp -= one
				paid += one
				hit.emit(null, giver, one, {"oath": true})
				add_status(giver, BattleTypes.Status.ATK_UP, dark.oath_fury_seconds, fury)
				skill_felt.emit(giver, "fury", "피값을 받겠다! 공격 +%d%%" % fury)
			_gain_blood(roundi(dark.oath_blood * k))
			message.emit("%s: %s의 피를 받았다 (HP −%d · 지닌 피 +%d)" % [skill.display_name, "모두" if skill.evolved else givers[0].get_display_name(), paid, roundi(dark.oath_blood * k)])
	carried_blood = maxi(carried_blood - cost, 0)
	_fill_thirst(cost)
	if edicts.has("blood_cycle") and skill.id != "dh_fang" and skill.id != "dh_stroke":  # 칙령 「피의 순환」: 스킬에 쓴 지닌 피 1마다 다음 낚아채기 피해 +N%
		cycle_pending += cost * float(edicts.blood_cycle)
	skill_cd[skill.id] = skill_cooldown(skill)
	_follow_skill(target, spot)
	skill_used.emit(skill.id)
	check_over()
	changed.emit()
	return true


## 피의 가호가 채우는 HP (칙령 「자애로운 영주」까지)
func bless_amount(k: float = 1.0) -> int:
	return roundi(dark.bless_heal * k * (1.0 + float(edicts.get("benevolent_lord", 0.0)) / 100.0))


## 「불씨 삼키기」 하나: 횃불을 끄고 지닌 피를 얻음. 끈 자리를 돌려줌
func _snuff(found: Dictionary, k: float) -> Vector2:
	var at: Vector2
	if found.has("unit"):
		at = (found.unit as DarkUnit).pos
		(found.unit as DarkUnit).torch_off = dark.snuff_seconds * k
	else:
		at = flares[int(found.flare)].pos
		flares.remove_at(int(found.flare))
	_gain_blood(dark.snuff_blood)
	return at


## 「두 불씨」: from에서 가장 가까운 켜진 횃불 (snuff_target과 같은 모양). 없으면 {}
func _next_torch(from: Vector2) -> Dictionary:
	var out: Dictionary = {}
	var best: float = dark.form_reach
	var holder: DarkUnit = _next_foe(null, from, func(u: DarkUnit) -> bool: return u.torch_radius > 0.0 and u.torch_off <= 0.0)
	if holder != null:
		out = {"unit": holder}
		best = holder.pos.distance_to(from)
	for i in flares.size():
		if float(flares[i].delay) <= 0.0 and from.distance_to(flares[i].pos) < best:
			best = from.distance_to(flares[i].pos)
			out = {"flare": i}
	return out


## 「꼭두각시」 하나. 정예는 버틸 수 있음
func _puppet(target: DarkUnit, spot: Vector2, k: float) -> void:
	target.puppet_resist_until = time + dark.puppet_resist
	if target.data.tier == BattleTypes.Tier.ELITE and rng.randf() >= dark.puppet_elite_chance:
		message.emit("꼭두각시: %s 버텼다" % BattleTypes.josa(target.get_display_name(), "이", "가"))
		return
	target.puppet = dark.puppet_seconds * k
	target.puppet_spot = spot if spot.x >= 0.0 else Vector2(dark.margin_side + 40.0, target.pos.y)
	target.fleeing = false  # 본 것을 잊음
	target.lured = 0.0
	target.noticed = true
	message.emit("꼭두각시: %s 실에 걸렸다 (%s초)" % [BattleTypes.josa(target.get_display_name(), "이", "가"), sec(dark.puppet_seconds * k)])


## 강적은 안 날아가고 휘청이기만
func can_fly(unit: DarkUnit) -> bool:
	return not unit.data.is_boss and unit.role != DarkTypes.Role.BOSS and not unit.scenery


## 내던지기: spot까지 당겼다 놓으면 날아갈 길 (당긴 반대쪽). 덜 당겼으면 ZERO
func throw_path(target: DarkUnit, spot: Vector2) -> Vector2:
	var pull: Vector2 = target.pos - spot
	if pull.length() < dark.throw_min_pull:
		return Vector2.ZERO
	return pull.normalized() * minf(pull.length() * dark.throw_gain, dark.throw_length)


## 놓기 전에 보일 것: {end: 떨어질 자리, hits: 부딪힐 적, lit: 떨어질 자리가 밝은가}. 든 횃불은 같이 날아가니 밝음
func throw_preview(target: DarkUnit, spot: Vector2) -> Dictionary:
	var end: Vector2 = clamp_stage(target.pos + throw_path(target, spot)) if can_fly(target) else target.pos
	var hits: Array[DarkUnit] = []
	for unit in stage_units:
		if _bumps(target, unit, target.pos, end):
			hits.append(unit)
	return {"end": end, "hits": hits, "fog": in_fog(end), "lit": _lit_without(end, target) or (target.torch_radius > 0.0 and target.torch_off <= 0.0)}


## 그 자리가 이 적이 든 횃불 말고 다른 빛에 밝은가
func _lit_without(p: Vector2, holder: DarkUnit) -> bool:
	if in_eclipse(p):
		return false
	if in_dawn(p):
		return true
	if p.x < left_dark or in_dark_zone(p):
		return false
	return lights_at(p).any(func(l: Dictionary) -> bool: return l.get("owner") != holder)


func _bumps(thrown: DarkUnit, unit: DarkUnit, from: Vector2, to: Vector2) -> bool:
	return unit != thrown and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and from != to \
			and Geometry2D.get_closest_point_to_segment(unit.pos, from, to).distance_to(unit.pos) <= dark.throw_width


## 피안개 안에서 한 번 닳는 피해
func fog_damage() -> int:
	var lord: BattleUnit = get_lord()
	return maxi(roundi((lord.data.attack if lord != null else 0) * dark.fog_power * dark.deal_mult), 1)


func in_fog(p: Vector2) -> bool:
	return dark_zones.any(func(z: Dictionary) -> bool: return z.has("bleed") and p.distance_to(z.pos) < float(z.radius))


func _tick_fog(dt: float) -> void:
	for zone: Dictionary in dark_zones.duplicate():
		if not zone.has("bleed"):
			continue
		zone.bleed = float(zone.bleed) - dt
		if float(zone.bleed) > 0.0001:
			continue
		zone.bleed = float(zone.bleed) + dark.fog_interval
		for unit: DarkUnit in stage_units.duplicate():
			if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.entered and unit.pos.distance_to(zone.pos) < float(zone.radius):
				var soaked: bool = (zone.thrown as Array).has(unit)
				damage(unit, roundi(fog_damage() * (dark.fog_thrown_mult if soaked else 1.0)), null, {"fog": true, "soaked": soaked})


## 한 번 부딪힐 때의 피해
func bump_damage() -> int:
	var lord: BattleUnit = get_lord()
	return maxi(roundi((lord.data.attack if lord != null else 0) * dark.throw_power * dark.deal_mult), 1)


func _throw(target: DarkUnit, way: Vector2) -> void:
	target.noticed = true
	target.lured = 0.0
	freeze(target, dark.tether_stagger)
	if not can_fly(target):
		return
	target.fly = clamp_stage(target.pos + way) - target.pos
	target.fly_hits.clear()


## 날아가는 한 박자: 지나가며 닿은 적은 다치고 휘청임. 던져진 적은 다 날고 떨어질 때 부딪힌 수만큼 한꺼번에 다침 (미리 본 길을 끝까지 가게)
func _tick_throw(unit: DarkUnit, dt: float) -> void:
	var from: Vector2 = unit.pos
	var move: Vector2 = unit.fly.limit_length(dark.throw_speed * dt)
	var way: Vector2 = move.normalized()
	var stop: Vector2 = _wall_stop(from, from + move + way * dark.wall_thick)
	var slam: bool = stop != Vector2.INF
	if slam:  # 검은 울타리에 부딪힘: 담 앞에서 멈춤
		move = way * maxf(from.distance_to(stop) - dark.wall_thick, 0.0)
		unit.fly = move
	unit.pos += move
	unit.fly -= move
	for other: DarkUnit in stage_units.duplicate():
		if not unit.fly_hits.has(other) and _bumps(unit, other, from, unit.pos):
			unit.fly_hits.append(other)
			other.noticed = true
			freeze(other, dark.tether_stagger)
			bumped.emit(other, way, unit.fly_hits.size())
			_make_example(other)
			damage(other, bump_damage(), null, {"throw": true})
	freeze(unit, dark.tether_stagger)  # 떨어진 때부터 셈
	if unit.fly.length() < 0.5:
		unit.fly = Vector2.ZERO
		for zone in dark_zones:  # 피안개에 던져 넣음: 그 안개에서는 피해 2배
			if zone.has("bleed") and unit.pos.distance_to(zone.pos) < float(zone.radius) and not (zone.thrown as Array).has(unit):
				(zone.thrown as Array).append(unit)
		throw_landed.emit(unit, unit.fly_hits.size())
		if slam:
			walled.emit(unit, way, true)
		var knocks: int = unit.fly_hits.size() + (1 if slam else 0)
		if knocks > 0:
			_make_example(unit)
			damage(unit, bump_damage() * knocks, null, {"throw": true})


## 칙령 「던져진 본보기」: 내던져져 부딪힌 적은 약화
func _make_example(unit: DarkUnit) -> void:
	if edicts.has("hurled_warning"):
		add_status(unit, BattleTypes.Status.WEAKEN, float(edicts.hurled_warning))


## 목줄에 묶인 한 박자: 줄이 팽팽해지거나 무대 밖으로 나가려 하면 묶인 자리로 튕겨 돌아감. 풀릴 때까지 되풀이
func _tick_leash(unit: DarkUnit, dt: float) -> void:
	unit.leash = maxf(unit.leash - dt, 0.0)
	if unit.leash <= 0.0 or unit == string_unit or unit.frozen > 0.0:
		return
	var way: Vector2 = unit.leash_spot - unit.pos
	var edge: bool = unit.fleeing and (unit.pos.x < 14.0 or unit.pos.x > dark.stage_width - 14.0 or unit.pos.y < dark.margin_top / 2.0 + 14.0 or unit.pos.y > dark.stage_height - 14.0)
	if way.length() < dark.leash_length and not edge:
		return
	leash_snapped.emit(unit)
	freeze(unit, dark.tether_stagger)
	unit.lured = 0.0
	if way.length() > 1.0:
		unit.fly = way
		unit.fly_hits.clear()


# ── 검은 울타리 ───────────────────────────────────────

## 울타리의 끝점: 길이를 wall_length까지로 자름
func wall_end(from: Vector2, to: Vector2) -> Vector2:
	return clamp_stage(from + (to - from).limit_length(dark.wall_length))


func _raise_wall(a: Vector2, b: Vector2, k: float) -> void:
	var life: float = dark.wall_seconds * k
	walls.append({"a": a, "b": b, "life": life, "total": life, "met": []})
	var steps: int = maxi(ceili(a.distance_to(b) / 45.0), 1)
	for i in steps + 1:
		add_dark_zone(a.lerp(b, float(i) / steps), dark.wall_dark, life)
	message.emit("검은 울타리가 솟았다 (%s초)" % sec(life))


## from에서 to로 가다 울타리에 닿는 자리. 안 닿으면 INF
func _wall_stop(from: Vector2, to: Vector2) -> Vector2:
	var best := Vector2.INF
	for wall in walls:
		var at: Variant = Geometry2D.segment_intersects_segment(from, to, wall.a, wall.b)
		if at != null and from.distance_to(at) < from.distance_to(best):
			best = at
	return best


## 걸어서는 못 넘음. 처음 닿으면 휘청임. 동료 · 강적 · 추적자 · 날아가는 적 (따로 셈)은 빼고
func _hold_at_wall(unit: DarkUnit, before: Vector2) -> void:
	if unit.is_ally() or not unit.on_stage() or unit.fly != Vector2.ZERO or unit.pos == before or not can_fly(unit) or unit.role == DarkTypes.Role.TRACKER:
		return
	for wall in walls:
		var now: float = Geometry2D.get_closest_point_to_segment(unit.pos, wall.a, wall.b).distance_to(unit.pos)
		var was: float = Geometry2D.get_closest_point_to_segment(before, wall.a, wall.b).distance_to(before)
		if (now < dark.wall_thick and now < was) or Geometry2D.segment_intersects_segment(before, unit.pos, wall.a, wall.b) != null:
			var way: Vector2 = (unit.pos - before).normalized()
			unit.pos = before
			if not (wall.met as Array).has(unit):
				(wall.met as Array).append(unit)
				freeze(unit, dark.tether_stagger)
				walled.emit(unit, way, false)
			return


## 사냥 순서를 걺. 화면이 찍은 순서가 없으면 (영주 AI) 찍은 적과 가까운 어둠 속 적을 HP가 낮은 차례로 (센 적이 끝)
func _set_order(target: DarkUnit, k: float) -> void:
	var picks: Array[DarkUnit] = order_picks.duplicate()
	order_picks.clear()
	if picks.is_empty() or picks[0] != target:
		picks.assign(_mark_targets(target, stage_units.size()).filter(func(u: DarkUnit) -> bool: return u == target or not unit_lit(u)).slice(0, dark.order_mults.size()))
		picks.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return a.hp < b.hp)
	order_queue.assign(picks.filter(func(u: DarkUnit) -> bool: return u.on_stage()))
	order_left = dark.order_delay
	order_done = 0
	_order_power = k
	_order_lit = false
	message.emit("사냥 순서: %s" % " → ".join(order_queue.map(func(u: DarkUnit) -> String: return u.get_display_name())))


## 몇 번째 손의 배율
func order_mult(done: int) -> float:
	return dark.order_mults[mini(done, dark.order_mults.size() - 1)]


## 사냥 순서의 한 박자: 간격마다 다음 적을 저절로 낚아챔. 동료가 먼저 쓰러뜨린 적은 빠지고 다음 번호가 당겨짐
func _tick_order(dt: float) -> void:
	if order_queue.is_empty():
		return
	order_queue.assign(order_queue.filter(func(u: DarkUnit) -> bool: return u.on_stage()))
	order_left -= dt
	if order_left <= 0.0001:
		order_left = dark.order_gap
		_cut_next()
	if order_queue.is_empty():  # 다 벰: 손이 돌아오는 시간은 여기서부터
		snatch_cd = maxf(snatch_cooldown(), dark.lit_snatch_cooldown) if _order_lit else snatch_cooldown()
		snatch_cd_from = snatch_cd


## 다음 적 하나를 벰. 거미줄 속처럼 손이 안 닿는 적은 건너뜀
func _cut_next() -> void:
	order_running = true
	while not order_queue.is_empty():
		var target: DarkUnit = order_queue.pop_front()
		snatch_cd = 0.0
		if snatch_block_reason(target) != "":
			continue
		order_last = order_queue.is_empty()
		_order_lit = _order_lit or would_expose(target)
		snatches += 1
		skill_felt.emit(target, "order", "%d  ×%s" % [order_done + 1, sec(order_mult(order_done))])
		_snatch_hit(target, order_mult(order_done) * _order_power, false)
		order_done += 1
		break
	order_running = false


## 실 끌기: 실을 걺. 자리를 안 정하면 (영주 AI) 왼쪽 어둠으로
func _take_string(target: DarkUnit, spot: Vector2, k: float) -> void:
	target.puppet_resist_until = time + dark.puppet_resist
	target.puppet = dark.string_seconds * k
	target.fleeing = false  # 본 것을 잊음
	target.lured = 0.0
	target.noticed = true
	target.fly = Vector2.ZERO
	target.attack_cd = 0.0
	string_unit = target
	string_hand = false
	pull_string(spot if spot.x >= 0.0 else Vector2(dark.margin_side + 40.0, target.pos.y))
	message.emit("실 끌기: %s 실에 걸렸다" % BattleTypes.josa(target.get_display_name(), "이", "가"))


func pull_string(spot: Vector2) -> void:
	string_spot = clamp_stage(spot)


func let_string() -> void:
	if string_unit != null:
		string_unit.puppet = 0.0
	string_unit = null
	string_hand = false


## 실에 걸린 한 박자: 끌려감. 횃불 없는 적은 닿은 제 편을 침
func _tick_string(unit: DarkUnit, dt: float) -> void:
	unit.frozen = maxf(unit.frozen - dt, 0.0)
	unit.puppet = maxf(unit.puppet - dt, 0.0)
	unit.pos = clamp_stage(unit.pos + (string_spot - unit.pos).limit_length(dark.string_speed * dt))
	if unit.puppet <= 0.0001 or (not string_hand and unit.pos.distance_to(string_spot) < 2.0):
		let_string()
		return
	if unit.torch_radius > 0.0 or unit.is_held():
		return
	var mate: DarkUnit = null
	for other in stage_units:
		if other != unit and other.team == BattleUnit.Team.ENEMY and other.on_stage() and (mate == null or unit.pos.distance_to(other.pos) < unit.pos.distance_to(mate.pos)):
			mate = other
	if mate != null and unit.pos.distance_to(mate.pos) <= unit.attack_range:
		try_attack(unit, mate)


## 든 횃불 · 꽂힌 횃불이 켜져 있나
func _has_torch_or_flare() -> bool:
	for light in lights():
		if int(light.kind) in [DarkTypes.Light.TORCH, DarkTypes.Light.FLARE]:
			return true
	return false


## 끌 불이 없을 때의 말. 성문 등이 켜져 있으면 그 까닭 (C-260)
func _no_douse(why: String) -> String:
	return gimmick.douse_block() if gimmick != null and gimmick.douse_block() != "" else why


## 「불씨 삼키기」가 누를 것: {unit} (든 횃불이 켜진 적) 또는 {flare: 번호} (찍은 자리 가까이 꽂힌 횃불). 없으면 {}
func snuff_target(target: DarkUnit, spot: Vector2) -> Dictionary:
	if target != null and target.on_stage() and target.torch_radius > 0.0 and target.torch_off <= 0.0:
		return {"unit": target}
	var at: Vector2 = spot if spot.x >= 0.0 else (target.pos if target != null else Vector2(-999, -999))
	var best: int = -1
	var best_d: float = dark.snuff_reach
	for i in flares.size():
		if float(flares[i].delay) <= 0.0 and at.distance_to(flares[i].pos) < best_d:
			best_d = at.distance_to(flares[i].pos)
			best = i
	if best >= 0:
		return {"flare": best}
	for unit in stage_units:  # 자리만 찍었으면 그 가까이 횃불 든 적
		if spot.x >= 0.0 and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.torch_radius > 0.0 and unit.torch_off <= 0.0 and unit.pos.distance_to(spot) < dark.snuff_reach:
			return {"unit": unit}
	return {}


## 가장 가까운 어둠 쪽 방향 (reach 안에서 찾음). 없으면 Vector2.ZERO
func _dark_dir(from: Vector2, reach: float) -> Vector2:
	var best: Vector2 = Vector2.ZERO
	var best_d: float = INF
	for ring in range(1, 8):
		var d: float = reach * ring / 7.0
		if d >= best_d:
			break
		for i in 16:
			var dir: Vector2 = Vector2.from_angle(TAU * i / 16.0)
			var p: Vector2 = from + dir * d
			if p.x < dark.margin_side or p.x > dark.stage_width - dark.margin_side or p.y < dark.margin_top or p.y > dark.stage_height - dark.margin_bottom:
				continue
			if not is_lit(p):
				best = dir
				best_d = d
				break
	return best


## 「피의 표식」: 찍은 적 + 그 가까운 적 (모두 most명까지)
func _mark_targets(target: DarkUnit, most: int) -> Array[DarkUnit]:
	var others: Array[DarkUnit] = []
	for unit in stage_units:
		if unit != target and unit.team == BattleUnit.Team.ENEMY and unit.on_stage():
			others.append(unit)
	others.sort_custom(func(a: DarkUnit, b: DarkUnit) -> bool: return target.pos.distance_squared_to(a.pos) < target.pos.distance_squared_to(b.pos))
	var out: Array[DarkUnit] = [target]
	for unit in others:
		if out.size() < most:
			out.append(unit)
	return out


## 「서약의 잔」: 피를 내줄 동료 (고른 동료, 안 골랐으면 HP가 가장 많은 동료). HP 비율이 기준 아래면 null
func oath_giver(target: DarkUnit) -> DarkUnit:
	var best: DarkUnit = null
	if target != null and target.is_ally():
		best = target if target.on_stage() else null
	else:
		for unit in stage_units:
			if unit.is_ally() and unit.on_stage() and (best == null or unit.hp > best.hp):
				best = unit
	if best == null or best.hp_ratio() < dark.oath_hp_ratio or best.hp <= 1:
		return null
	return best


## 한 획의 끝점: 길이를 stroke_length까지로 자름
func stroke_end(from: Vector2, to: Vector2) -> Vector2:
	var d: float = from.distance_to(to)
	return to if d <= dark.stroke_length or d < 0.01 else from + (to - from) / d * dark.stroke_length


## 한 획이 긋는 선들 [시작, 끝]: 하나, 「두 획」이면 같은 길을 끝에서 시작으로 되돌아오는 획이 하나 더
func stroke_lines(from: Vector2, to: Vector2) -> Array[PackedVector2Array]:
	var end: Vector2 = stroke_end(from, to)
	var out: Array[PackedVector2Array] = [PackedVector2Array([from, end])]
	if is_evolved("dh_stroke"):
		out.append(PackedVector2Array([end, from]))
	return out


## 한 획 미리보기: {cuts: 선마다 벨 적, hits: 벨 적 (선에서 stroke_width 안의 어둠 속 적), seen: 볼 적 (공개 뒤에만: 선이 지나는 불빛 안의 사람 적)}
func stroke_preview(from: Vector2, to: Vector2) -> Dictionary:
	var end: Vector2 = stroke_end(from, to)
	var hits: Array[DarkUnit] = []
	var seen: Array[DarkUnit] = []
	var cuts: Array[Array] = []
	var crossed: Array[Dictionary] = []
	for line in stroke_lines(from, to):
		var cut: Array[DarkUnit] = []
		for unit in stage_units:
			if unit.team != BattleUnit.Team.ENEMY or not unit.on_stage():
				continue
			if Geometry2D.get_closest_point_to_segment(unit.pos, line[0], line[1]).distance_to(unit.pos) <= dark.stroke_width and not unit_lit(unit):
				cut.append(unit)
				if not hits.has(unit):
					hits.append(unit)
		cuts.append(cut)
		var steps: int = maxi(ceili(line[0].distance_to(line[1]) / 20.0), 1)
		for i in steps + 1:
			var p: Vector2 = line[0].lerp(line[1], float(i) / steps)
			if in_dark_zone(p) or p.x < left_dark or in_eclipse(p):
				continue
			for light in lights_at(p):
				crossed.append(light)
	if revealed and not crossed.is_empty():  # 빛 속의 적은 안 베이니 목격자도 없음. 공개 뒤에는 보고 횃불을 던짐
		for unit in stage_units:
			if not unit.on_stage() or unit.fleeing or not _may_witness(unit) or hits.has(unit) or seen.has(unit):
				continue
			for light in crossed:
				if (int(light.kind) == DarkTypes.Light.MOON and moon_lit(unit.pos)) or (int(light.kind) != DarkTypes.Light.MOON and unit.pos.distance_to(light.pos) < float(light.radius)):
					seen.append(unit)
					break
	return {"cuts": cuts, "hits": hits, "seen": seen, "end": end}


## 한 획으로 가장 많이 베는 선 (적 둘씩 지나는 선 가운데): [시작, 끝]. 벨 적이 없으면 빈 것
func best_stroke() -> PackedVector2Array:
	var foes: Array[DarkUnit] = stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	var best := PackedVector2Array()
	var most: int = 0
	var longest: float = 0.0  # 같은 수를 베면 긴 선 (끝의 적까지 다 지나는 쪽)
	for a in foes:
		for b in foes:
			if a == b and foes.size() > 1:
				continue
			var way: Vector2 = (b.pos - a.pos).normalized() if a != b else Vector2.RIGHT
			if way == Vector2.ZERO:
				continue
			var spare: float = clampf((dark.stroke_length - a.pos.distance_to(b.pos)) / 2.0, 0.0, 50.0)
			var from: Vector2 = clamp_stage(a.pos - way * spare)
			var to: Vector2 = clamp_stage(b.pos + way * spare)
			var count: int = (stroke_preview(from, to).hits as Array).size()
			if count > most or (count == most and count > 0 and from.distance_to(to) > longest + 1.0):
				most = count
				longest = from.distance_to(to)
				best = PackedVector2Array([from, to])
	return best


## 한 획: 선에서 가까운 어둠 속 적 모두에게 낚아채기 피해 × 배율. 2명 이상 베면 한 명마다 지닌 피 +
func _stroke(from: Vector2, to: Vector2, k: float) -> void:
	var view: Dictionary = stroke_preview(from, to)
	var hits: Array[DarkUnit] = view.hits
	var seen: Array[DarkUnit] = view.seen
	var end: Vector2 = view.end
	var lines: Array[PackedVector2Array] = stroke_lines(from, to)
	eye = lines[-1][1]  # 두 획이면 되돌아온 자리
	for i in lines.size():
		for unit: DarkUnit in view.cuts[i]:
			if not unit.on_stage():  # 첫 획에 이미 쓰러짐
				continue
			var amount: int = maxi(roundi(snatch_damage(unit) * dark.stroke_power * k * (dark.form_back if i > 0 else 1.0) * (dark.mark_mult if unit.marked > 0.0 else 1.0)), 1)
			damage(unit, amount, null, {"snatch": true, "stroke": true, "back": i > 0})
			if not unit.is_active():
				_feed_fangs(unit)
			if menace != null:
				menace.touched(unit)
			arts.touched(unit, false)
	cycle_pending = 0.0
	if hits.size() >= 2:
		_gain_blood(hits.size() * dark.stroke_multi_blood)
	if trail_left > 0.0:  # 「붉은 자국」: 그은 선을 따라 어둠
		for line in lines:
			var steps: int = maxi(ceili(line[0].distance_to(line[1]) / (dark.trail_width / 2.0)), 1)
			for i in steps + 1:
				add_dark_zone(line[0].lerp(line[1], float(i) / steps), dark.trail_width / 2.0, dark.trail_life)
	message.emit("한 획: %d명을 벴다%s" % [hits.size(), " (지닌 피 +%d)" % (hits.size() * dark.stroke_multi_blood) if hits.size() >= 2 else ""])
	stroked.emit(from, end, hits.size())
	for line in lines.slice(1):
		stroked.emit(line[0], line[1], -1)
	if not seen.is_empty():
		_make_witnesses(seen)


## 「달 가리기」 안인가 (못 끄는 빛 · 새벽빛까지 가림)
func in_eclipse(p: Vector2) -> bool:
	for zone in eclipse_zones:
		if p.distance_to(zone.pos) < float(zone.radius):
			return true
	return false


## 영주 쪽 남은 시간들 (본모습 · 붉은 밤 · 붉은 자국 · 달 가리기 · 표식 · 꼭두각시)
func _tick_lord_effects(dt: float) -> void:
	if true_form_left > 0.0:
		true_form_left = maxf(true_form_left - dt, 0.0)
		if true_form_left <= 0.0:
			true_form_done = true
			_push_from_lord(dark.form_push_hold)
			message.emit("본모습이 풀렸다." + (" 이 전투 동안 스킬의 지닌 피 값 +%d" % dark.true_form_cost_up if true_form_done else ""))
			true_form_changed.emit(false)
			_return_clouds()
	elif bare_left > 0.0:
		bare_left = maxf(bare_left - dt, 0.0)
		if bare_left <= 0.0:
			_return_clouds()
	frenzy_left = maxf(frenzy_left - dt, 0.0)
	_wings_left = maxf(_wings_left - dt, 0.0)
	trail_left = maxf(trail_left - dt, 0.0)
	for zone in eclipse_zones:
		zone.life = float(zone.life) - dt
	eclipse_zones = _keep(eclipse_zones, func(z: Dictionary) -> bool: return float(z.life) > 0.0001)
	for unit in stage_units:
		unit.shrouded = maxf(unit.shrouded - dt, 0.0)
		if unit.marked > 0.0:
			unit.marked = maxf(unit.marked - dt, 0.0)
			var lit_now: bool = unit.on_stage() and unit_lit(unit)
			if unit.on_stage() and unit.mark_lit and not lit_now:  # 표식이 붙은 적이 어둠에 들어서는 순간 굳음
				freeze(unit, dark.mark_freeze)
			unit.mark_lit = lit_now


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
	# 정예 짐승 (늑대 우두머리 · 인장 늑대)이 섞인 무리는 더 세게 · 더 오래
	var elite: bool = pack.any(func(u: DarkUnit) -> bool: return u.data.tier != BattleTypes.Tier.NORMAL)
	var bonus: int = dark.howl_elite_attack if elite else dark.howl_attack
	var seconds: float = dark.howl_elite_seconds if elite else dark.howl_seconds
	for unit in pack:
		unit.remove_status(BattleTypes.Status.ATK_UP)
		add_status(unit, BattleTypes.Status.ATK_UP, seconds, bonus)
	message.emit("짐승이 운다 — 무리의 공격 +%d%% (%s초)" % [bonus, sec(seconds)])
	howled.emit(pack)


## 추적자: 방금 낚아챈 자리에 횃불을 던짐 (재사용이 찼을 때)
func _tracker_throw(spot: Vector2) -> void:
	if flare_cd > 0.0001:
		return
	for unit in stage_units:
		if unit.role == DarkTypes.Role.TRACKER and unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and not unit.is_held():
			flare_cd = dark.flare_cooldown
			for ally in stage_units:  # 횃불 쏘기 (세라): 날아오는 추적자의 횃불을 확률로 떨굼
				if ally.is_ally() and ally.on_stage() and ally.talent == "torch_shot" and not ally.is_held():
					if ally.talent_branch == "b" or rng.randf() < dark.torch_shot_flare_chance:  # 정확한 셈: 추적자의 횃불을 늘 떨굼
						role_used.emit(ally, "flare", {"at": unit.pos.lerp(spot, 0.5)})
						_quiver_blood(ally)
						message.emit("%s 날아오는 횃불을 쏴 떨궜다" % BattleTypes.josa(ally.get_display_name(), "이", "가"))
						return
					break
			add_flare(spot, unit.pos)
			flare_thrown.emit(unit.pos, spot)
			return


## 스킬 재사용 초 (칙령 「핏빛 계약」: 스킬 재사용 −%. 낚아채기는 아님)
func skill_cooldown(skill: SkillData) -> float:
	var cut: float = float(edicts.get("blood_pact", 0.0)) / 100.0
	var gear_cut: float = 0.0  # 12레벨 · 박쥐 날개 브로치 · 밤의 귀족 (card_cd_10, 그대로): 스킬 재사용 −10%씩
	for id in bonuses:
		if id == "card_cd_10":
			gear_cut += 0.1
	var lord: BattleUnit = get_lord()
	if lord != null and lord.data.gear_options.has("card_cd_10"):
		gear_cut += 0.1
	if lord_level >= dark.lord_cd_level:  # 12레벨: 스킬 재사용 −10% (8-7)
		gear_cut += dark.lord_cd_cut
	return skill.cooldown_sec * (1.0 - clampf(cut, 0.0, 0.9)) * (1.0 - minf(gear_cut, 0.3))


# ── 표적 · 태도 · 제압 (2-3 · 2-4 · 4-5) ───────────────

## 표적: 그 적을 동료 모두가 먼저 노림. 같은 적을 다시 고르면 끔
func set_focus(target: DarkUnit) -> void:
	focus_target = null if target == focus_target or target == null or target.team != BattleUnit.Team.ENEMY or not target.on_stage() else target
	changed.emit()


## 태도: true = 「기다려라」 (불빛 가장자리에서 멈추고 물러나 적을 끌어냄) · false = 「들어가라」 (기본). 안 열렸으면 false
func set_hold(on: bool) -> bool:
	if on and not hold_open:
		return false
	hold = on
	changed.emit()
	return true


## 제압할 수 있는 적인가: 사람 적 (강한 몹 빼고)
func can_subdue(target: DarkUnit) -> bool:
	return target != null and target.team == BattleUnit.Team.ENEMY and target.data.humanoid and not target.data.is_boss


func set_subdue(on: bool) -> void:
	subdue_mode = on
	changed.emit()


# ── 아이템 (2-12) ─────────────────────────────────────

## 새 전투에서 쓸 수 있는 아이템 효과 → 대상 종류 (ally · enemy · spot · none)
const ITEM_TARGETS: Dictionary = {
	"heal_hp": "ally", "heal_hp_pct": "ally", "cleanse": "ally", "revive": "ally", "next_attack_bleed": "ally", "next_attack_up": "ally",
	"carried_blood": "none", "silver_guard": "none",
	"damage_fire": "spot", "smoke": "spot",
	"damage_silver": "enemy", "poison": "enemy",
}


## 이 아이템의 새 전투 효과 id · 값 (items.csv의 dark_effect · dark_value. 비면 effect · value 그대로)
static func item_effect(item: ItemData) -> String:
	return item.dark_effect if item.dark_effect != "" else item.effect


static func item_value(item: ItemData) -> int:
	return item.dark_value if item.dark_effect != "" else item.value


## 새 전투에서 쓸 수 있는 아이템인가
static func item_usable(item: ItemData) -> bool:
	return item != null and item.use_in.has("battle") and ITEM_TARGETS.has(item_effect(item))


## 찍어야 하는 대상 종류: ally (동료) · enemy (적) · spot (자리) · none (바로)
func item_target_kind(item: ItemData) -> String:
	return String(ITEM_TARGETS.get(item_effect(item), "none"))


func item_block_reason(item: ItemData) -> String:
	if not _started or is_over():
		return "전투 중이 아님"
	if int(item_counts.get(item, 0)) <= 0:
		return "없음"
	if not item_usable(item):
		return "전투에서 못 씀"
	if item_cd > 0.0001:
		return "%.1f초" % item_cd
	if item_effect(item) == "revive" and revive_used:
		return "전투에 한 번"
	return ""


## 아이템 쓰기 (재사용 5초를 같이 씀). ally 대상이 비면 가장 다친 동료 (되살림 향은 쓰러진 동료), enemy · spot은 꼭 줘야 함. 썼으면 true
func use_item(item: ItemData, target: DarkUnit = null, spot: Vector2 = Vector2(-1, -1)) -> bool:
	if item_block_reason(item) != "":
		return false
	var effect: String = item_effect(item)
	var value: int = item_value(item)
	var kind: String = item_target_kind(item)
	var note: String = ""
	if (item.self_only or item.lord_only) and effect in ["heal_hp", "heal_hp_pct"]:  # 영주에게 쓰는 것 (피 주머니: 영주 HP, C-204)
		return _heal_lord(item)
	if target == null and _lord_most_hurt(item):  # 회복약 · 도시락 (C-263): 대상을 안 주면 영주까지 쳐서 가장 다친 사람
		return _heal_lord(item)
	match kind:
		"ally":
			if target == null or not target.is_ally():
				target = _item_ally(effect)
			if target == null or (effect == "revive") != (target.hp <= 0):
				return false
		"enemy":
			if target == null or target.team != BattleUnit.Team.ENEMY or not target.on_stage():
				return false
		"spot":
			if spot.x < 0.0:
				return false
	match effect:
		"heal_hp":
			note = "%s HP +%d" % [target.get_display_name(), target.heal(value)]
		"heal_hp_pct":
			note = "%s HP +%d" % [target.get_display_name(), target.heal(floori(target.data.max_hp * value / 100.0))]
		"cleanse":
			for status: BattleTypes.Status in BattleTypes.DEBUFFS:
				target.remove_status(status)
			note = "%s의 나쁜 상태를 지움" % target.get_display_name()
		"revive":
			revive_used = true
			target.hp = maxi(floori(target.data.max_hp * value / 100.0), 1)
			note = "%s 다시 일어섰다 (HP %d)" % [BattleTypes.josa(target.get_display_name(), "이", "가"), target.hp]
		"next_attack_bleed":
			target.next_bleed = true
			note = "%s의 다음 공격에 출혈" % target.get_display_name()
		"next_attack_up":
			target.next_up = value
			note = "%s의 다음 공격 +%d%%" % [target.get_display_name(), value]
		"carried_blood":
			carried_blood = mini(carried_blood + value, blood_max)
			note = "지닌 피 +%d" % value
		"silver_guard":
			silver_guard_pct = maxi(silver_guard_pct, value)
			note = "교회에게 받는 피해 −%d%%" % value
		"damage_fire":  # 찍은 자리 피해 + 불길 (빛) = 양날
			var burned: int = 0
			for unit in stage_units:
				if unit.team == BattleUnit.Team.ENEMY and unit.on_stage() and unit.pos.distance_to(spot) < dark.flask_radius:
					damage(unit, _element_damage(value, unit, BattleTypes.Element.FIRE), null, {"item": true})
					burned += 1
			temp_lights.append({"kind": DarkTypes.Light.FIRE, "pos": spot, "radius": dark.flask_radius, "life": dark.flask_fire_seconds, "smoke": 0.0})
			note = "적 %d명에게 불 — %s초 동안 불길 (빛)" % [burned, sec(dark.flask_fire_seconds)]
		"smoke":
			add_dark_zone(spot)
			note = "연기 — %s초 동안 어둠" % sec(dark.smoke_seconds)
		"damage_silver":
			carried_blood = maxi(carried_blood - dark.holy_blood_cost, 0)
			damage(target, _element_damage(value, target, BattleTypes.Element.SILVER), null, {"item": true})
			note = "%s에게 은 (지닌 피 −%d)" % [target.get_display_name(), dark.holy_blood_cost]
		"poison":
			add_status(target, BattleTypes.Status.BLEED, dark.poison_seconds)
			note = "%s 중독" % target.get_display_name()
	item_counts[item] -= 1
	item_cd = dark.item_cooldown
	message.emit("%s 사용 → %s" % [item.display_name, note])
	check_over()
	changed.emit()
	return true


## 영주에게도 쓸 수 있는 회복 아이템인가 (회복약 · 도시락 · 피 주머니, C-263): HP를 채우는 것만. 영주 HP가 가득이거나 0이면 못 씀
func item_fits_lord(item: ItemData) -> bool:
	var lord: BattleUnit = get_lord()
	return item != null and item_effect(item) in ["heal_hp", "heal_hp_pct"] and lord != null and lord.hp > 0 and lord.hp < lord.data.max_hp


## 회복 아이템을 영주에게 (영주 판을 누름, C-263). 썼으면 true
func use_item_on_lord(item: ItemData) -> bool:
	return item_block_reason(item) == "" and item_fits_lord(item) and _heal_lord(item)


## 영주가 무대 위의 동료보다 더 다쳤나 (HP 비율). 동료가 없으면 영주
func _lord_most_hurt(item: ItemData) -> bool:
	if not item_fits_lord(item):
		return false
	var ally: DarkUnit = _item_ally(item_effect(item))
	return ally == null or get_lord().hp_ratio() < ally.hp_ratio()


func _heal_lord(item: ItemData) -> bool:
	var lord: BattleUnit = get_lord()
	if lord == null:
		return false
	var value: int = item_value(item)
	var healed: int = lord.heal(value if item_effect(item) == "heal_hp" else floori(lord.data.max_hp * value / 100.0))
	item_counts[item] -= 1
	item_cd = dark.item_cooldown
	message.emit("%s 사용 → 영주 HP +%d" % [item.display_name, healed])
	changed.emit()
	return true


## 아이템 기본 대상: 가장 다친 동료 (되살림 향은 쓰러진 동료)
func _item_ally(effect: String) -> DarkUnit:
	var best: DarkUnit = null
	for unit in stage_units:
		if not unit.is_ally():
			continue
		if effect == "revive":
			if unit.hp <= 0 and not unit.subdued and best == null:
				best = unit
		elif unit.on_stage() and (best == null or unit.hp_ratio() < best.hp_ratio()):
			best = unit
	return best


## 아이템 피해 (방어 무시, 약점이면 ×1.5)
func _element_damage(value: int, victim: DarkUnit, element: BattleTypes.Element) -> int:
	return maxi(roundi(value * (dark.weakness_multiplier if victim.data.weaknesses.has(element) else 1.0)), 1)


## 박쥐 장막이 끌 수 있는 불이 켜져 있나
func _has_dousable() -> bool:
	for light in lights():
		if int(light.kind) in [DarkTypes.Light.CAMPFIRE, DarkTypes.Light.TORCH, DarkTypes.Light.FLARE]:
			return true
	return false


## 박쥐 장막: 모든 모닥불 · 든 횃불을 끄고 꽂힌 횃불은 없앰. 모닥불은 불지기가 다시 지필 때까지 꺼져 있음
func _veil(k: float = 1.0) -> void:
	_wings_left = dark.veil_seconds * k
	for fire in fires:
		if int(fire.kind) == DarkTypes.Light.CAMPFIRE and not fire.off and not stage_flag("no_veil"):  # no_veil: 장막이 안 통하는 큰 화톳불
			fire.off = true
			fire.off_for = 0.0
	for unit in stage_units:
		if unit.on_stage() and unit.torch_radius > 0.0:
			unit.torch_off = dark.veil_seconds * k
	flares = _keep(flares, func(f: Dictionary) -> bool: return float(f.delay) > 0.0)
	message.emit("박쥐 장막: 불이 꺼졌다")


# ── 끝 (2-9) ──────────────────────────────────────────

func get_result() -> Result:
	return _result


## 웨이브 사이: 서 있는 동료와 영주가 숨을 돌림
func _catch_breath() -> void:
	for unit in units:
		if unit.team == BattleUnit.Team.PLAYER and unit.is_active():
			unit.heal(roundi(unit.data.max_hp * dark.wave_heal))


## 끝났는지 보고, 끝났으면 결과를 굳힘 (승리 → 패배 → 빛에 밀려남 순서로 봄)
func check_over() -> bool:
	if _result != Result.ONGOING:
		return true
	if not _started:
		return false
	if kind == "opening":  # 시작 전투 (C-226): 적 0 · 영주 HP 0을 안 보고 진행표가 끝냄. 결말은 늘 짐
		if beats == null or beats.ended:
			_result = Result.DEFEAT
		return _result != Result.ONGOING
	if defense_mode and door_hits >= door_limit():  # 성 앞 방어: 적 셋 (선발대는 둘)이 영주 집 문에 닿음 = 못 막음
		door_broken = true
		_result = Result.DEFEAT
		message.emit(result_title())
		return true
	if (defense_mode or waved) and not lord_down and foes_left() == 0 and not later_waves.is_empty():  # 웨이브를 막음 → 숨 고르기 → 다음 웨이브
		if rest_left <= 0.0:
			rest_left = dark.wave_rest
			_catch_breath()
			wave_cleared.emit(wave_index)
			message.emit("%d웨이브를 막았다 — 숨 고르기 %s초" % [wave_offset + wave_index + 1, sec(dark.wave_rest)])
		return false
	if gimmick != null and gimmick.won():
		_result = Result.VICTORY
	elif foes_left() == 0 and (beats == null or beats.ended) and (gimmick == null or not gimmick.blocks_win()):  # 구출 전투 (C-259): 적이 잠깐 없어도 진행표가 끝나야 이김
		_result = Result.VICTORY
	elif lord_down:  # 지는 조건은 영주 HP 0 하나 (C-204 덧붙임) = 쫓겨 돌아옴. 동료가 다 쓰러져도 전투는 안 끝남 (밖은 is_routed()만 봄)
		_result = Result.DEFEAT
	elif not no_dawn and dawn_cover() >= dark.stage_width - 0.0001:
		_result = Result.RETREAT
		extra_minutes = dark.retreat_minutes
	if _result != Result.ONGOING:
		message.emit(result_title())
		return true
	return false


## 쫓겨 돌아오는 결과인가 (2-9 · C-204 덧붙임): 영주 HP 0일 때만. 게임 오버가 아님 — 밖 (밤 지도 · 런)은 이것 하나만 보고 처리
func is_routed() -> bool:
	return _result == Result.DEFEAT


## 빛에 밀려나도 그때까지 쓰러뜨린 적의 보상은 받음
func _rewards_open() -> bool:
	return _result == Result.VICTORY or _result == Result.RETREAT


func _exp_ratio() -> float:
	return exp_mult


## 뒤탈 없는 사냥: 빠져나간 적 0 · 쓰러진 동료 0으로 승리
func is_clean() -> bool:
	return _result == Result.VICTORY and witness_escaped == 0 and runners_escaped.is_empty() and get_injured_companions().is_empty()


## 옛 식 그대로 (쓰러뜨린 적의 피 합 × 배율) + 뒤탈 없는 사냥이면 +20%
func get_reward_blood() -> int:
	var total: int = super()
	if is_clean() and dark.clean_blood_bonus > 0.0:
		total = roundi(total * (1.0 + dark.clean_blood_bonus))
	return total


## 옛 식 그대로. 다만 금화를 든 도망꾼 (도적 회계)을 놓치면 그 전투 금화 보상 없음 (5-1)
func get_reward_gold() -> int:
	for id in runners_escaped:
		if dark.gold_runners.has(id):
			return 0
	return super() + (bonus_gold if _rewards_open() else 0)


## 빠져나간 끄나풀 수 (놓치면 의심 + · 그 영지 분노 +, 5-1)
func spies_escaped() -> int:
	var count: int = 0
	for id in runners_escaped:
		if dark.spy_runners.has(id):
			count += 1
	return count


## 이 전투로 오르는 의심: 달아난 목격자 한 명마다 +5 (한 전투 최대 +15) + 놓친 끄나풀마다 +5
func get_suspicion() -> int:
	return mini(witness_escaped * dark.witness_suspicion, dark.witness_suspicion_max) + spies_escaped() * dark.spy_suspicion


## 결과 창 제목
func result_title() -> String:
	match _result:
		Result.VICTORY:
			if gimmick != null and gimmick.win_title() != "":
				return gimmick.win_title()
			if is_clean():
				return "뒤탈 없는 사냥"
			return "소문이 남은 사냥" if witness_escaped > 0 else "거친 사냥"
		Result.DEFEAT:
			return "문이 부서졌다" if door_broken else "영주가 쓰러졌다"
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
