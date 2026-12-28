class_name RunState
extends RefCounted
## 한 판(런) 진행 상태: 몇째 밤인지, 캐릭터별로 배운 스킬, 칙령 카드, 밤 안에서 이어지는 HP.
## 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다. 저장은 to_dict()/from_dict() (파일 쓰기는 GameState).
##
## 흐름: start() → [밤 지도: make_night_map() → night_encounter() → dark_battle(enc) → record_battle(logic, enc)]
##        → is_night_over()면 귀환 보상: make_edict_offer() → pick_edict() → finish_return() → 다음 밤 … → is_finished()

## 2: C-020 (첫 밤이 3일 밤 · 조용한 날 · 영지민 피로도) — 예전 저장은 이어하기 안 됨
const SAVE_VERSION: int = 2
const SKILL_DIR: String = "res://data/skills/"

var plan: RunPlan
var night_index: int = 0
## 동료 방향 이름 (C-056 표, 임시): ① · ②
const COMPANION_PATHS: Dictionary = {"blacksmith": ["수호 탱커", "반격 전사"], "hunter": ["표식 저격", "출혈 화살비"], "tax_officer": ["시간 버퍼", "금화 버퍼"],
	"cook": ["처형자", "뒷줄 사냥꾼"], "wolf_child": ["연타 광전사", "늑대 무리"], "alchemist": ["치유사", "독 연금술사"]}
## 지난밤 파티 한 명 (영주)이 전투로 받은 경험 (C-122 대련장: 낮에 둔 동료가 이것의 60% · 90%)
var night_exp: int = 0
## 영주 후보가 다 떨어진 뒤 레벨업으로 늘어난 최대 HP
var lord_bonus_hp: int = 0
## 이번 밤 동안 이어지는 HP (유닛 id → 값). 새 밤이 시작되면 가득
var hp: Dictionary = {}
## 이번 밤에 부상으로 빠진 동료 id (다음 밤에 돌아온다)
var injured: Array[String] = []
## 칙령 「불사의 관」이 이번 밤에 이미 발동했나 (밤에 한 번)
var coffin_spent: bool = false
## 「영지의 기도」 (C-160, 저울 +50↑)가 이번 밤에 이미 보호막을 줬나 (밤에 한 번)
var prayer_spent: bool = false
## 포고 「야간 행군령」으로 오늘 밤에 더할 분
var decree_night_minutes: int = 0
## 이번 밤 치른 전투 수 (칙령 「굶주린 밤」 = 첫 전투)
var battles_tonight: int = 0
## 모은 피·금화 (영지로 갈 것, 지금은 기록만)
var blood: int = 0
var gold: int = 0
## 유닛 id → 경험치 (이번 레벨 안에서 쌓인 양) / 레벨
var exp: Dictionary = {}
var levels: Dictionary = {}
## 유닛 id → 마지막으로 상태창에서 본 레벨 (C-144: 레벨업 뒤 처음 열면 오른 능력치 깜빡임)
var seen_levels: Dictionary = {}
## 마지막 전투에서 오른 레벨 (화면용): 유닛 id → 새 레벨
var last_level_ups: Dictionary = {}
## 소지품: 아이템 id → 개수 (파티 공용, 전투에서 쓴 만큼 줄어듦)
var inventory: Dictionary = {}
## 영지로 갈 자재·재료·주민 (지금은 기록만): id → 수
var stock: Dictionary = {}
## 1막 동안 한 번만 주울 수 있는 필드 지점 중 주운 것
var collected_once: Dictionary = {}
## 1막 동안 남는 필드 상태 (박쥐 탑 활성화, 동료 능력으로 연 길)
var field_flags: Dictionary = {}
## 필드 모드: 성으로 돌아와 이 밤이 끝났는가
var night_done: bool = false
## 영지 (필드 모드). 피·금화·자재·식량·주민은 여기에 쌓인다
var territory: TerritoryLogic = null
## 동료 피로 (companions.md 2장): 유닛 id → 0~100
var fatigue: Dictionary = {}
## 동료 전투 성향 (battle.md 0장, C-045): 유닛 id → BattleTypes.Stance. 없으면 균형
var stances: Dictionary = {}
## 동료 충성도 (companion-roster.md 5-1): 유닛 id → 0~100. 없으면 UnitData.start_loyalty
var loyalty: Dictionary = {}
## 감독 특성 (C-099, 얻을 때 ★별로 한 번 뽑음): 동료 id → [특성 id] · 감독 경험 (레벨은 levels)
var sup_traits: Dictionary = {}
var sup_exp: Dictionary = {}
## 모험가 (C-099): [{id, name, job, star, traits, named}] · 다음 id 번호
var hunter_list: Array[Dictionary] = []
var hunter_seq: int = 1
## 밤 파티로 고른 동료 id, 칸 순서 (C-168, 영주 메뉴 「파티」 창). 영주 · 서장 브람은 안 넣음 (브람은 서장이 끝날 때 맨 앞에)
var party_pick: Array[String] = []
## 플레이어가 파티에서 뺀 동료: 길드 칸이 늘 때 저절로 다시 넣지 않음
var party_out: Array[String] = []
## 지난번에 본 길드 칸 수 (늘면 늘어난 칸만 저절로 채움) · 서장이 끝나 브람을 맨 앞에 넣었나
var party_slots_known: int = 0
var party_bram_set: bool = false
## 영지 화면이 기록에 옮길 파티 알림 (새 동료 합류 · 칸이 늘어 들어감)
var party_notes: Array[String] = []
## 모험가 부상 (C-099): id → 남은 날 (0이면 나음)
var injury_days: Dictionary = {}
## 무작위 감독 ★1~3 (C-099): [{id, name, star, fit: [건물 id], traits}] · 다음 id 번호
var sup_list: Array[Dictionary] = []
var sup_seq: int = 1
var site_wins: Dictionary = {}
var site_visits: Dictionary = {}
## 이번 밤에 출정 피로를 이미 더했나
var departed: bool = false
## 마지막 낮의 집사 보고
var last_report: Array[String] = []
## 하루를 닫으며 만든 보고 (굶주림 · 떠남 · 의심 · 저울 …): 다음 새벽 소식에 붙임 (사건 기록 · 결산 창 「챙길 일」). 새벽 창을 닫으면 비움. 저장함
var day_report: Array[String] = []
## 어젯밤 결과 (새벽 소식용, screens.md ⑦): {rested: bool, gained: {id: 수}, dawn_loss: bool}
var last_night: Dictionary = {}
## 새벽 소식을 아직 안 봤나 (귀환·쉬기 뒤 영지에 처음 들어갈 때 한 번)
var dawn_pending: bool = false
## 낮 영지 화면 그대로 (C-242): {mark "날:분", minute (화면 시계, 소수), center [칸 x, y], zoom, speed}. 영지가 뜰 때 mark가 지금 날 · 분과 같을 때만 씀
var day_view: Dictionary = {}
## 밤에서 돌아와 귀환 보상 화면을 아직 안 마침 (C-224): 이때 끈 저장은 보상 화면부터 이어짐
var reward_pending: bool = false
## 해 질 녘에 고른 지역 id (옛 걷는 필드만 씀. 밤 지도는 한 장, C-053)
var region: String = ""
## 출전 위치 (C-117): "castle" 또는 열린 포탈 거점 자리 id (출발 준비 화면에서 고름)
var deploy_site: String = "castle"
## 영주 자리 (C-125): "front" 앞줄 · "back" 뒷줄 (영주 레벨 lord_back_level부터, 출발 준비 화면에서 고름)
var lord_row: String = "front"
## 갈증 게이지 (C-128): 이 밤 전투들에 이어지는 양 (밤이 시작할 때 0, 전투가 끝나면 받아 둠)
var thirst_gauge: float = 0.0
## 방금 받은 첫 스킬 카드 id (전투 결과 화면이 「첫 스킬 카드」를 띄우고 비움)
var first_card_new: String = ""
## 포탈 건물로 고른 이 밤의 출전 위치 ("" = 갈림길 · 출전 위치 그대로)
var portal_pick: String = ""
## 1막 끝 (C-119): "" 진행 중 · "won:<영지>" 결전 승리 · "exposed" 교단의 진격 패배 (들킨 영주) · "conquered:<영지>" 결전 패배 뒤 반격도 짐
var act_over: String = ""
## 의심 경고를 한 단계 (0 · 70 · 90)
var suspicion_warned: int = 0
## 드워프 호감 (C-099 8장, 0~100, 분노와 따로) · 드워프 의뢰를 마친 날 · 받은 ★5 감독 단계 (호감 값)
var dwarf_favor: int = 20
var favor_quest_day: int = -99
var favor_rewards: Array[int] = []
const FRONTIER_MAP: String = "res://data/field/maps/frontier.tres"
## 혈족이 된 동료 id (thralls.md 5장): 전투 HP +20%·공격 +15%·흡혈 10%, 출정 피로 없음, 피 5/일
var kin: Array[String] = []
## 구해 온 관리인 (C-099 ★4 기한 구출)
var recruited: Array[String] = []
## 이번 밤에 제압해서 잡은 포로 (적 id) → 귀환하면 지하 감옥으로 (dungeon.md 1장)
var captives: Array[String] = []
## 이번 밤 영주 최대 HP 감소 % (굶주림 15, 혈족 의식 10)
var lord_hp_penalty: int = 0
## 다음 출발 때 더할 감소 % (혈족 의식)
var pending_hp_penalty: int = 0
## 마지막 해 질 녘 식사 결과 (화면용, resources.md 2-3)
var last_meal: Dictionary = {}
## 첫 사냥 전의 조용한 날들 (게임은 1일 낮부터, C-020): 사냥 없이 영지만. 마지막 조용한 날(3일) 취침 뒤 첫 밤(3일 밤)으로.
## 날 번호: N일 낮 → N일 밤 → N+1일 낮 (영지 TerritoryLogic.day = 지금 낮의 날)
var prologue: bool = false
## 조용한 날 번호 (1, 2, 3 …): prologue 동안의 영지 날
var quiet_day: int = 1
## 영주 각성 횟수 0~3 (C-050, 지하실 피의 제단 C-201): ① 최대 HP +20% ② 스킬 칸 +1 ③ 갈증 구간 +10%p
var awakening: int = 0
## 영주 메뉴 ● (C-092): 마지막으로 연 때 본 것 {edicts: [칙령 id], level: 영주 레벨, companions: ["id:레벨"]}
var menu_seen: Dictionary = {}
## 사냥을 쉰 밤의 날 (C-064): 튜토리얼 밤 1 → 2 → 3은 쉰 밤만큼 다음에 나가는 밤으로 밀림
var rested_days: Array[int] = []
## 영주 식사를 이미 한 밤의 날 · 그때 정해진 이 밤 최대 HP 감소 % (C-068: 18:00에 자동으로 먹음, 출발 · 쉬기 때 두 번 먹지 않게)
var meal_night: int = -1
var meal_penalty: int = 0
## 영지에서 갈림길로 나간 시각 (0시부터 분, C-068). 밤 지도 시계가 여기서 시작. -1 = 해 질 녘 (18:00)
var depart_clock: int = -1
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 서장 퀘스트 (C-139): 잿빛 송곳니까지 24단계 · 브람
var opening: OpeningQuest
## 동료 승급 · 사연 퀘스트 (C-203 4-2 · 4-3)
var stories: StoryQuests
## 가벼운 부상 (C-203 4-6, 영지 1단계): 동료 id → true — 하루 뒤 HP 절반으로 다시 나감
var injury_eased: Dictionary = {}
## 다친 채 돌아온 동료 (C-263, 쓰러진 부상과 따로): 유닛 id → 다음 밤 시작 HP %. 낮의 쉬기 · 치료소 · 병원이 올려 줌
var wounds: Dictionary = {}
## 다음 밤을 줄어든 HP로 시작하는 동료: 유닛 id → HP. 하루를 닫을 때 정하고 밤이 시작될 때 hp로 옮김 (_begin_night이 hp를 비우므로)
var start_hp: Dictionary = {}
## 메인 하위 단계 · 서브 퀘스트 · 위협 (C-141)
var quests: QuestLog
var training: LordTraining
var gear_rack: GearRack
var spoils: Spoils
var rescue_log: RescueLog
var defense: NightDefense
var baron_front: BaronFront


func _init(p_plan: RunPlan) -> void:
	plan = p_plan
	witch = WitchLogic.new(load(WITCH_RULES))
	opening = OpeningQuest.new(self)
	opening.skipped = true  # 서장은 영지가 있는 새 게임만 (start)
	stories = StoryQuests.new(self)
	quests = QuestLog.new(self)
	training = LordTraining.new(self)
	gear_rack = GearRack.new(self)
	spoils = Spoils.new(self)
	rescue_log = RescueLog.new(self)
	defense = NightDefense.new(self)
	baron_front = BaronFront.new(self)


# ── 진행 ──────────────────────────────────────────────

func start() -> void:
	night_index = 0
	_refresh_hunter_units()  # 지난 런의 모험가를 지움 (C-099)
	dwarf_favor = (load("res://data/field/rules.tres") as FieldRules).favor_start  # 드워프 호감 (C-099)
	inventory.clear()
	for entry in plan.start_items.split("|", false):
		inventory[entry.get_slice(":", 0)] = int(entry.get_slice(":", 1))
	if plan.territory_map != "":
		territory = TerritoryLogic.new(load(plan.territory_map), load("res://data/territory/rules.tres"))
		territory.rng.randomize()
		territory.day = 1
		territory.slept_day = territory.day  # 새 런의 1일 새벽에는 지난밤이 없음 (밤 근무 · 수면 정산을 건너뜀)
		territory.first_days = true  # 처음 3일 잠금 (C-020)
		territory.audit.pick_taste()  # 7일 감찰관 취향 (C-030)
		_wire_board()
		prologue = true
		opening = OpeningQuest.new(self)  # 서장 퀘스트 (C-139)
		quiet_day = 1
	spoils._link_edicts()
	_begin_night()


func current_day() -> int:
	return night_index + 1  # 밤 지도 런은 날짜 끝이 없음 (C-119: 결전을 이기면 1막 끝)


## 영지 화면의 날: 첫 사냥 전(조용한 날)이면 quiet_day, 아니면 방금 돌아온 밤의 다음 날 (N일 밤 → N+1일 낮)
func territory_day() -> int:
	return quiet_day if prologue else current_day() + 1


## 영지에서 출발하면 가는 밤의 날
func next_night_day() -> int:
	if prologue:
		return current_day()
	return night_index + 2


## 마지막 조용한 날 = 첫 사냥 밤의 날 (C-020: 첫 밤이 3일 밤이면 1 · 2일은 사냥 없고, 3일은 감찰 뒤 22:00에 포탈이 열림)
func last_quiet_day() -> int:
	return 1


## 오늘은 사냥을 못 나가는 날 (포탈 잠김, buildings.md 3장): 마지막 조용한 날 전까지
func is_quiet_day() -> bool:
	return prologue and (quiet_day < last_quiet_day())


## 영지가 근무 끝까지 이어지는 날 (첫 사냥 전 날들, C-039: 근무가 끝나면 자동으로 잠 → 하루 보고). 그 뒤로는 18:00 해 질 녘에 하루 보고
func manual_bedtime() -> bool:
	return prologue and is_quiet_day()  # C-030 · C-031 ⑤: 3일은 18:00에 와인이 바닥 → 바로 첫 사냥 (22:00 취침은 세바스가)


## 조용한 날의 취침 뒤 (사냥 없음): 영주·혈족 식사 → 영지민 밤잠 → 다음 날 새벽 소식
func end_quiet_day() -> void:
	eat_meal()
	quiet_day += 1
	last_night = {"quiet": true, "gained": {}, "night_work": _night_work()}
	dawn_pending = true


## 갈림길로 나감 (C-068): 나간 시각을 기억 (밤 지도 시계가 거기서 시작) → 하루를 닫고 (남은 근무 · 축제 빨리 감기) → 밤으로
func leave_by_gate() -> void:
	if territory != null:
		depart_clock = (360 + territory.minute) % (24 * 60)
		SebasErrand.dusk(self)  # 18:00을 거치지 않고 나가도 심부름은 정해짐
		run_day()
	leave_territory()


## 영지에서 해 질 녘 출발: 첫 사냥이면 조용한 날을 끝내고 첫 밤으로, 아니면 다음 밤으로
func leave_territory() -> void:
	if prologue:
		prologue = false
	else:
		finish_return()


func is_finished() -> bool:
	return act_over != ""


## 다음 밤이 있나 (귀환 보상 뒤 영지로)
func has_next_night() -> bool:
	return act_over == ""


## 화면 위에 쓸 진행 표시: "3일 밤 · 전투 2/2"
func progress_text() -> String:
	return "%d일 밤" % current_day()


## 전투가 끝난 뒤: 이 밤 안에서 HP를 이어 가고, 쓰러진 동료는 이 밤 동안 빠진다. 이기면 피 전리품
# ── 지닌 피 (C-203 2-3): 출정할 때 영지 피에서 0 ~ 10 챙김 · 밤 동안 이어짐 · 귀환하면 남은 것은 창고로 ──────────

## 이 밤 지금 지닌 피 · 출발 준비에서 고른 수 (기본값 = 지난 밤에 고른 수) · 이 밤 챙겼나
var carried_blood: int = 0
## 출발할 때 창고에서 꺼낸 피 (C-321): 귀환하면 이만큼은 그대로, 더 찬 몫은 밤 피 비율만큼만 창고로
var carried_taken: int = 0
var carry_pick: int = 0
var carried_tonight: bool = false


## 지금 챙길 수 있는 최대: 상한 (10)과 창고 피 가운데 적은 쪽
func carry_cap() -> int:
	var stored: int = territory.blood if territory != null else blood
	return clampi(stored, 0, DarkBattleLogic.load_rules().blood_max)


func set_carry_pick(n: int) -> void:
	carry_pick = clampi(n, 0, DarkBattleLogic.load_rules().blood_max)


## 출정: 고른 만큼 창고 피에서 빼서 지님 (모자라면 있는 만큼). 밤에 한 번 (거점 · 성에 들러도 더 못 챙김)
func _take_carry() -> void:
	if carried_tonight:
		return
	if opening != null and opening.active() and not field_flags.has("slain:" + OpeningQuest.FANG_SITE):
		carry_pick = maxi(carry_pick, DarkBattleLogic.load_rules().prologue_carry)  # 서장 밤 (6-1): 출발 준비 없이 3을 챙긴 채 시작
	carried_tonight = true
	carried_blood = mini(carry_pick, carry_cap())
	carried_taken = carried_blood
	if carried_blood > 0:
		_take_blood(carried_blood)


## 귀환: 남은 지닌 피는 창고로 (챙겨 간 만큼은 그대로 + 더 찬 몫은 밤 피 비율만큼, C-321). 쫓겨 돌아왔으면 전부 잃음. 돌려준 양
func _return_carry(routed: bool) -> int:
	var back: int = 0 if routed else carried_blood
	if back > carried_taken:
		back = carried_taken + roundi((back - carried_taken) * NightMapLogic.blood_share())
	if back > 0:
		_give_blood(back)
	carried_blood = 0
	carried_taken = 0
	carried_tonight = false
	return back


## field_flags 앞말: 이 동료의 재주 소개가 끝남 (C-269)
const TALENT_TOLD: String = "talent_told:"


func record_battle(logic: BattleOutcome, encounter: EncounterData) -> void:
	if logic is DarkBattleLogic:  # 새 전투: 지닌 피가 밤 동안 이어짐
		carried_blood = (logic as DarkBattleLogic).carried_blood
	thirst_gauge = logic.thirst_gauge  # 갈증 게이지는 밤 동안 이어짐 (C-128)
	for unit in logic.units:
		if unit.team != BattleUnit.Team.PLAYER:
			continue
		hp[unit.data.id] = unit.hp
		if unit.data.is_lord and unit.hp <= 0 and logic is DarkBattleLogic:  # 새 전투에서 쓰러진 영주 (쫓겨 돌아옴 · 강한 몹 · 결전): 세바스가 끌고 옴 → HP 1
			hp[unit.data.id] = 1
		if unit.hp <= 0 and not unit.data.is_lord and not injured.has(unit.data.id):
			if not hunter(unit.data.id).is_empty() and not prologue_mates().has(unit.data.id):  # 모험가 부상 (C-099): 며칠 못 나감. 서장의 동료는 다음 밤에도 동행 (C-143)
				injury_days[unit.data.id] = injury_length(unit.data.id)
				if territory != null and territory.stage <= 1:  # 초반 부상 완화 (4-6): 영지 1단계 동안은 하루 뒤 HP 절반으로 다시 나감
					injury_days[unit.data.id] = 1
					injury_eased[unit.data.id] = true
			injured.append(unit.data.id)
	if logic.get_result() == BattleOutcome.Result.VICTORY:  # 함께 이긴 전투 (C-203 4-3): 그 전투에 나간 동료마다
		var fought: Array = []
		for unit in logic.units:
			if unit.team == BattleUnit.Team.PLAYER and not unit.data.is_lord:
				fought.append(unit.data.id)
		stories.note_victory(fought)
		if territory != null:
			territory.day_scenes.note_fought(fought)  # 동료의 낮 (C-309)
	for item in logic.items:
		inventory[item.id] = logic.item_counts[item]
	if logic.coffin_used:
		coffin_spent = true  # 칙령 「불사의 관」: 밤에 한 번 (C-055)
	if logic.prayer_used:
		prayer_spent = true  # 「영지의 기도」: 밤에 한 번 (C-160)
	battles_tonight += 1
	if logic.get_result() == BattleOutcome.Result.VICTORY:  # 칙령 「사냥 일지」: 정예 · 보스 처치마다 (현상수배는 C-053)
		var big: int = logic.get_defeated_enemies().filter(func(u: BattleUnit) -> bool: return u.data.tier != BattleTypes.Tier.NORMAL or u.data.is_boss).size()
		spoils.edict_set.grow("hunt_journal", big)
	if logic.get_result() == BattleOutcome.Result.VICTORY and logic.get_defeated_enemies().any(func(u: BattleUnit) -> bool: return u.data.is_boss):
		spoils.boss_killed = true
	if territory != null and logic.get_result() == BattleOutcome.Result.VICTORY:
		for unit in logic.get_subdued_enemies():
			if CastleLogic.capturable(unit.data, territory.rules):
				captives.append(unit.data.id)
	if logic is DarkBattleLogic:  # 재주 소개는 영입 뒤 첫 전투에서만 (C-269)
		for unit in logic.units:
			if unit.team == BattleUnit.Team.PLAYER and not hunter(unit.data.id).is_empty():
				field_flags[TALENT_TOLD + unit.data.id] = true
	_gain_exp(logic, encounter)
	_guest_ratio = 1.0
	for unit in logic.units:  # 구출 전투의 손님에게 남은 HP (C-269): 바로 뒤 합류 (win_oath_rescue) 때 이어 줌
		if unit.data.id == RESCUE_GUEST_ID:
			_guest_ratio = float(unit.hp) / maxf(unit.data.max_hp, 1.0)
	var list: Array[String] = night_bonuses()
	var battle_fatigue: int = mini(3, _territory_rules().fatigue_battle) if list.has("battle_fatigue_5") else _territory_rules().fatigue_battle
	for unit in logic.units:
		if unit.team == BattleUnit.Team.PLAYER and not unit.data.is_lord:
			fatigue[unit.data.id] = mini(fatigue.get(unit.data.id, 0) + battle_fatigue, 100)
	_post_battle_heal(logic, list)
	_forget_guest()
	return


## 귀환 보상을 다 고른 뒤: 다음 밤으로 (끝났으면 is_finished())
func finish_return() -> void:
	spoils.picks_left = 0
	spoils.edict_offer.clear()
	spoils.boss_killed = false
	spoils.gatekeeper_tonight = ""
	spoils.spoils_gold_night = false
	night_index += 1
	if not is_finished():
		_begin_night()


func _begin_night() -> void:
	_reset_night_edicts()
	spoils.night_wins = 0
	spoils.bounty_tonight = false
	spoils.spoils_gold_night = false
	spoils.gatekeeper_tonight = ""
	lord_hp_penalty = 0
	captives.clear()
	night_done = false
	departed = false
	night_items.clear()
	injured.clear()
	rescue_log.rescued_tonight.clear()
	_carry_injuries()  # 낫지 않은 모험가 (C-099)
	hp.clear()
	_apply_start_hp()


## 밤마다 새로: 불사의 관 · 굶주린 밤 (C-055)
func _reset_night_edicts() -> void:
	coffin_spent = false
	prayer_spent = false
	battles_tonight = 0


# ── 전투에 나가는 파티 ─────────────────────────────────

## 이 전투의 파티원 i: 그 밤의 레벨 + 이 런에서 배운 카드. 부상이면 null (이번 밤엔 못 나감)
func party_member(encounter: EncounterData, i: int) -> UnitData:
	var base: UnitData = encounter.party[i]
	if injured.has(base.id):
		return null
	var level: int = level_for(encounter, i)
	var data: UnitData = base.at_level(level)
	_apply_stat_bonuses(data)
	gear_rack._apply_gear(data)
	var list: Array[SkillData] = []
	var carried: Array[SkillData] = battle_skills(base)
	for skill in carried:
		list.append(training._refined(base, skill.upgraded_for(level)))
	data.skills = list
	if base.is_lord:
		data.max_hp += lord_bonus_hp
	_apply_growth(data)
	return data


## 상태창용 영주 (C-092): 지금 레벨 · 능력치 보너스 · 장비 · 늘어난 HP · 특기를 넣은 데이터 (전투에 나가는 영주와 같은 셈)
func lord_view() -> UnitData:
	return unit_view("lord")


## 상태창용 캐릭터 (C-093): 영주 · 동료 같은 셈
func unit_view(unit_id: String) -> UnitData:
	var base: UnitData = Units.of(unit_id)
	var data: UnitData = base.at_level(levels.get(base.id, 1))
	_apply_stat_bonuses(data)
	gear_rack._apply_gear(data)
	if base.is_lord:
		data.max_hp += lord_bonus_hp
	_apply_growth(data)
	return data


## 영주 메뉴 ● (C-092): 아직 안 본 것이 있는 창 id 목록 ("edicts" · "status" · "companions")
func menu_news() -> Array[String]:
	var news: Array[String] = []
	var seen_edicts: Array = menu_seen.get("edicts", [])
	for card_id: String in _owned_edicts():
		if not seen_edicts.has(card_id):
			news.append("edicts")
			break
	if int(levels.get("lord", 1)) > int(menu_seen.get("level", 1)):
		news.append("status")
	var seen_companions: Array = menu_seen.get("companions", [])
	for key: String in _companion_keys():
		if not seen_companions.has(key):
			news.append("companions")
			break
	return news


## 그 창을 열면 ●를 지움
func see_menu(id: String) -> void:
	match id:
		"edicts":
			menu_seen["edicts"] = _owned_edicts()
		"status":
			menu_seen["level"] = int(levels.get("lord", 1))
		"companions":
			menu_seen["companions"] = _companion_keys()


func _owned_edicts() -> Array:
	var list: Array = spoils.edicts.duplicate()
	for entry: String in spoils.edict_set.drawer:
		if not EdictSet.is_decree(entry):
			list.append(entry)
	return list


func _companion_keys() -> Array:
	var list: Array = []
	for unit_id: String in recruited:
		list.append("%s:%d" % [unit_id, int(levels.get(unit_id, 1))])
	return list


## 특기 · 완성 보너스 (C-056)
func _apply_growth(data: UnitData) -> void:
	for perk: String in training.perks.get(data.id, []):
		match perk:
			"hp":
				data.max_hp = roundi(data.max_hp * 1.15)
			"atk":
				data.attack = roundi(data.attack * 1.15)
			"def":
				data.defense += 3
			"beat":
				data.beat = maxf(data.beat - 0.2, 0.8)
	match training.path_complete(data.id):
		0:
			data.max_hp = roundi(data.max_hp * 1.2)
		1:
			data.attack = roundi(data.attack * 1.2)


## 새로 합류하는 동료 · 관리인의 레벨 (C-122): 영주 레벨 − 2, 최소 1. 경험은 그 레벨 0부터
func join_level() -> int:
	return maxi(int(levels.get("lord", 1)) - plan.join_level_gap, 1)


## 전투에 들고 가는 스킬 (레벨 강화 전): 동료 = 고유 + 배운 것, 영주 = 장착한 것 (skill-cards.md 6장)
func battle_skills(base: UnitData) -> Array[SkillData]:
	var list: Array[SkillData] = base.skills.duplicate()
	for skill_id: String in training.cards_of(base.id):
		var skill: SkillData = load_card(skill_id)
		if skill != null:
			list.append(skill)
	if not base.is_lord:
		return list
	var equipped: Array[String] = training.lord_equipped()
	var dark_list: Array[SkillData] = []  # 새 성장 규칙: 장착한 영주 스킬 (지닌 피). 옛 전투로 나갈 때는 party_member가 옛 카드로 바꿔 줌
	for skill in training.lord_known():
		if equipped.has(skill.id):
			dark_list.append(skill)
	dark_list.sort_custom(func(a: SkillData, b: SkillData) -> bool: return equipped.find(a.id) < equipped.find(b.id))
	return dark_list


## 칙령 능력치 (C-055): 공격력 %는 더해서 한 번에 곱함
func _apply_edict_stats(data: UnitData) -> void:
	var pct: float = 0.0
	var blood_now: int = territory.blood if territory != null else blood
	var gold_now: int = territory.gold if territory != null else gold
	if data.is_lord:
		pct += spoils.edict_value("lord_of_thirst") * floori(blood_now / float(plan.edict_blood_step))  # 갈증의 군주: 영지 피 50마다
		pct += spoils.edict_value("hunt_journal")  # 사냥 일지 (쌓인 만큼)
		if battles_tonight == 0:
			pct += spoils.edict_value("hungry_night")  # 굶주린 밤: 그날 밤 첫 전투
		if spoils.has_edict("blood_pact"):  # 핏빛 계약의 대가: 최대 HP −20%
			data.max_hp = maxi(roundi(data.max_hp * (1.0 - spoils.edict_set.value2("blood_pact") / 100.0)), 1)
	else:
		pct += spoils.edict_value("blood_oath")  # 피의 서약: 동료 공격력
	if blood_now >= plan.edict_blood_step:
		pct += spoils.edict_set.value("blood_feast", CardData.Slot.BATTLE)  # 피의 연회 (전투 칸): 영지 피 50↑
	if territory != null and spoils.has_edict("legion_of_dread") and territory.secret.scale_stage() <= -2:
		pct += spoils.edict_value("legion_of_dread")  # 공포의 군단: 통치 저울 −50↓ (공포의 길 이하, C-157)
	pct += spoils.edict_value("plant_banner")  # 깃발 꽂기 (연 거점만큼, C-297)
	if spoils.edict_tag_level("dominion") >= 6:  # 절대 군주: 열린 포탈 거점마다 (C-297)
		pct += minf(plan.edict_dominion6_pct * open_base_count(), plan.edict_dominion6_max)
	if spoils.edict_set.has("golden_ledger", CardData.Slot.BATTLE):  # 황금 장부 (전투 칸): 금화 100마다 +1% (10번까지)
		pct += spoils.edict_set.value2_all("golden_ledger", CardData.Slot.BATTLE) * mini(floori(gold_now / float(plan.edict_gold_step)), plan.edict_gold_max)
	data.attack = roundi(data.attack * (1.0 + pct / 100.0)) + roundi(spoils.edict_set.value2_all("forge_ember", CardData.Slot.BATTLE))  # 대장간 불씨 (전투 칸): +1


## 열린 포탈 거점 수 (1막 동안)
func open_base_count() -> int:
	return field_flags.keys().filter(func(k: String) -> bool: return k.begins_with("base_open:")).size()


## 밤 보너스 중 능력치: 대장간 무기 공격력 +1, 군사시설 방어력 +1, 식당 최대 HP +10%
func _apply_stat_bonuses(data: UnitData) -> void:
	var list: Array[String] = night_bonuses()
	if list.has("weapon_atk_1"):
		data.attack += 1
	if list.has("def_plus_1"):
		data.defense += 1
	if list.has("max_hp_10"):
		data.max_hp = roundi(data.max_hp * 1.1)
	var moon: int = territory.research.effect("night_party_max_hp_pct") if territory != null else 0
	if moon > 0:  # 연구 「달밤 사냥」 (C-154): 밤 파티 최대 HP +10%
		data.max_hp = roundi(data.max_hp * (1.0 + moon / 100.0))
	if data.is_lord and awakening >= 1:  # 영주 각성 ① (C-050)
		data.max_hp = roundi(data.max_hp * (1.0 + _territory_rules().awaken_hp_pct / 100.0))
	_apply_edict_stats(data)
	if not data.is_lord:  # 피로 4단계 (C-052): 지침 공격 −10% · 녹초 −20%
		var stage: int = mini(_territory_rules().fatigue_stage(int(fatigue.get(data.id, 0))), 2)
		data.attack = roundi(data.attack * (1.0 - _territory_rules().fatigue_attack_cut[stage]))
	if data.is_lord and list.has("lord_max_hp_10"):
		data.max_hp = roundi(data.max_hp * 1.1)  # 관 안치소 (C-011)
	var rules: TerritoryRules = _territory_rules()
	# 영주: 굶주림 −15% · 혈족 의식 −10% (이번 밤, resources.md 2-3 · thralls.md 3장)
	if data.is_lord and lord_hp_penalty != 0:  # 0보다 작으면 푹 잔 밤 (C-260): 오히려 늘어남
		data.max_hp = maxi(roundi(data.max_hp * (1.0 - lord_hp_penalty / 100.0)), 1)
	# 혈족 (thralls.md 5장): 최대 HP +20%, 공격력 +15%, 기본 공격 흡혈 10%
	if kin.has(data.id):
		data.max_hp = roundi(data.max_hp * (1.0 + rules.kin_hp_bonus))
		data.attack = roundi(data.attack * (1.0 + rules.kin_atk_bonus))
		if data.basic_attack != null:
			var basic: SkillData = data.basic_attack.duplicate()
			var effects: Array[SkillEffect] = basic.effects.duplicate()
			effects.append(SkillEffect.make(BattleTypes.Effect.DRAIN, rules.kin_drain))
			basic.effects = effects
			data.basic_attack = basic


## 런에서의 레벨: 경험치로 오른 레벨. 프로토타입 런은 한 밤 전투가 1~2번뿐이라 (정식 5~7번)
## 밤별 추정 레벨(encounter.party_levels)을 최소 레벨로 쓴다
func level_for(encounter: EncounterData, i: int) -> int:
	var floor_level: int = encounter.party_levels[i] if i < encounter.party_levels.size() else 1
	return maxi(levels.get(encounter.party[i].id, 1), floor_level)


func exp_to_next(level: int) -> int:
	return level * _rules().exp_per_level


## 상태창을 열 때 (C-144): 지난번 본 레벨을 돌려주고 지금 레벨로 갱신. 처음 보는 캐릭터면 0 (깜빡임 없음)
func see_level(unit_id: String) -> int:
	var seen: int = int(seen_levels.get(unit_id, 0))
	seen_levels[unit_id] = int(levels.get(unit_id, 1))
	return seen


## 경험치를 받기 전: 상태창을 한 번도 안 열었어도 레벨업 깜빡임이 나오게 지금 레벨을 「본 레벨」로 둠
func _remember_level(unit_id: String) -> void:
	if not seen_levels.has(unit_id):
		seen_levels[unit_id] = int(levels.get(unit_id, 1))


## 전투 후 회복 (식당 3레벨 파티 5%, 병원 2·3레벨 동료 5·10%). 쓰러진 동료는 그대로
func _post_battle_heal(logic: BattleOutcome, list: Array[String]) -> void:
	if logic.get_result() != BattleOutcome.Result.VICTORY:
		return
	for unit in logic.units:
		if unit.team != BattleUnit.Team.PLAYER or unit.hp <= 0:
			continue
		var pct: int = 5 if list.has("post_heal_5") else 0
		if not unit.data.is_lord:
			pct += 10 if list.has("companion_heal_10") else (5 if list.has("companion_heal_5") else 0)
		if pct > 0:
			hp[unit.data.id] = mini(hp[unit.data.id] + floori(unit.data.max_hp * pct / 100.0), unit.data.max_hp)


## 이긴 전투의 경험치: 참가자 전원 같은 양 (쓰러진 동료 절반). 레벨이 오르면 HP 가득 (progression.md)
func _gain_exp(logic: BattleOutcome, encounter: EncounterData) -> void:
	last_level_ups.clear()
	if logic.get_reward_exp() <= 0:
		return
	for unit in logic.units:
		if unit.team != BattleUnit.Team.PLAYER:
			continue
		var id: String = unit.data.id
		var index: int = -1
		for i in encounter.party.size():
			if encounter.party[i].id == id:
				index = i
		var level: int = level_for(encounter, index) if index >= 0 else levels.get(id, 1)
		var gained: int = logic.exp_for(unit)
		var list: Array[String] = night_bonuses()
		gained = roundi(gained * (1.2 if list.has("exp_20") else (1.1 if list.has("exp_10") else 1.0)))
		if id == "lord":  # 대련장 (C-122): 그날 밤 파티 한 명 (영주)이 받은 경험
			night_exp += gained
		_remember_level(id)
		var total: int = exp.get(id, 0) + gained
		while level < level_cap_of(id) and total >= exp_to_next(level):
			total -= exp_to_next(level)
			level += 1
			last_level_ups[id] = level
		exp[id] = total
		levels[id] = level
		if last_level_ups.has(id) and keeps_hp():
			hp[id] = ceili(unit_view(id).max_hp * unit.hp / maxf(unit.data.max_hp, 1.0)) if unit.hp > 0 else int(hp.get(id, 0))
		elif last_level_ups.has(id):
			# 레벨업: HP 전부 회복 (다음 전투부터 새 최대치로)
			hp.erase(id)
			injured.erase(id)


## 새 이야기의 2일 밤부터 (C-269): 레벨이 올라도 HP가 안 참. 남은 비율이 다음 전투로 그대로 이어짐 (1일 밤은 배우는 밤이라 가득)
func keeps_hp() -> bool:
	return night_index > 0


func _rules() -> BattleRules:
	return load("res://data/battle/rules.tres")


## 이 밤에 이어지는 HP (처음 나오면 가득). 최대치는 그 밤 레벨의 값
func carried_hp(data: UnitData) -> int:
	return mini(hp.get(data.id, data.max_hp), data.max_hp)


## 동료 성향 (해 질 녘 · 전투 중에 바꿈). 없으면 균형
func stance_of(unit_id: String) -> BattleTypes.Stance:
	return stances.get(unit_id, BattleTypes.Stance.BALANCED)


func set_stance(unit_id: String, stance: BattleTypes.Stance) -> void:
	stances[unit_id] = stance


## 전투에 나가는 쪽 (C-099): 영주 + 모험가. 유닛 id → UnitData. 관리인는 companion_roster()
func roster() -> Dictionary:
	var list: Dictionary = {}
	list["lord"] = Units.of("lord")
	for h: Dictionary in hunter_list:
		list[String(h.id)] = Units.of(String(h.id))
	return list


## 지금까지 합류한 관리인 (C-099: 전투에 안 나감, 영주 포함). 유닛 id → UnitData
func companion_roster() -> Dictionary:
	var list: Dictionary = {}
	list["lord"] = Units.of("lord")  # 영주 + 구해 온 관리인 (C-099: 구출 · 테스트의 recruit)
	for unit_id: String in recruited:
		if Units.exists(unit_id) and hunter(unit_id).is_empty():
			list[unit_id] = Units.of(unit_id)
	return list


# ── 필드 모드 ─────────────────────────────────────────

## 오늘 밤 파티 (영주 포함, 자리 순서대로)
func tonight_party() -> Array[UnitData]:
	return _party_at(night_index)


## 피로 80↑ 「쓰러지기 직전」 동료는 출정 못 함 (C-052). 모험가는 오늘 낮 일까지 셈한 저녁 피로로 (C-195)
func too_tired(unit_id: String) -> bool:
	return unit_id != "lord" and evening_fatigue(unit_id) >= _territory_rules().fatigue_no_work


## 영지에서 출발하면 갈 밤의 파티 (포탈 확인 창 미리 보기: 0일이면 1일 밤, 아니면 다음 밤)
func next_party() -> Array[UnitData]:
	return _party_at(night_index if prologue else night_index + 1)


## 밤 파티 (C-099 · C-168): 영주 + 고른 동료 (party_pick 순서), 칸 = 길드 레벨. 다쳤거나 피로 80↑이면 못 나감
func _party_at(_night: int) -> Array[UnitData]:
	var list: Array[UnitData] = [Units.of("lord")]
	for unit_id: String in hunter_party_ids():
		list.append(Units.of(unit_id))
	return list


## 쓰러진 동료가 어떻게 되는지 한 줄 (C-306, 전투 결과 창)
func injury_line(id: String, named: String) -> String:
	if not injury_days.has(id):
		return "%s: 쓰러졌다 — 오늘 밤 남은 전투는 쉬고, 내일 다시 나섭니다" % named
	var where: String = "집에서"
	if territory != null and territory.count_built("hospital") > 0:
		where = "병원에서"
	elif territory != null and territory.count_built("herb_hut") > 0:
		where = "치료소에서"
	return "%s: 부상 — 오늘 밤은 더 못 싸우고, %s %d일 치료합니다%s" % [named, where, int(injury_days[id]), " (그 뒤 첫 밤은 HP 절반)" if injury_eased.has(id) else ""]


## 부상 길이 (C-099 10장, 사망 없음): 병원 1일 · 치료소 2일 · 둘 다 없으면 집에서 4일. 회복 빠름 −1 (최소 1)
func injury_length(id: String) -> int:
	var r: TerritoryRules = _territory_rules()
	var days: int = r.injury_days_rest
	if territory != null and territory.count_built("hospital") > 0:
		days = r.injury_days_hospital
	elif territory != null and territory.count_built("herb_hut") > 0:
		days = r.injury_days_clinic
	if Array(hunter(id).get("traits", [])).has("h_quick_heal"):
		days = maxi(days - 1, 1)
	return days


## 밤에서 돌아올 때 (C-263): 쓰러지지는 않았지만 많이 다친 동료는 피로가 쌓이고 다음 밤을 줄어든 HP로 시작. 서장의 브람은 빼고 (늘 동행).
## 쓰러진 동료는 부상 (며칠 못 나감)이 따로 있어 안 겹침
func _wound_dawn(notes: Array) -> void:
	if opening != null and opening.active():
		return
	var r: TerritoryRules = _territory_rules()
	for h: Dictionary in hunter_list:
		var id: String = String(h.id)
		if not hp.has(id) or injury_days.has(id) or injured.has(id):
			continue
		var ratio: float = float(hp[id]) / maxf(unit_view(id).max_hp, 1.0)
		if ratio >= r.wound_hp:
			continue
		var deep: bool = ratio < r.wound_deep_hp
		var tired: int = r.wound_fatigue[1 if deep else 0]
		wounds[id] = r.wound_start_pct[1 if deep else 0]
		fatigue[id] = mini(int(fatigue.get(id, 0)) + tired, 100)
		notes.append("%s: %s 돌아왔습니다. (피로 +%d · 다음 밤 HP %d%%로 시작, 낮에 쉬거나 치료소가 있으면 덜함)" % [String(h.name), "크게 다쳐" if deep else "다쳐서", tired, int(wounds[id])])


## 다친 동료가 다음 밤을 시작할 HP % (100 = 멀쩡): 상처 + 오늘 쉬기 · 치료소 · 병원. 이미 정해졌으면 그 값
func wound_start_pct(id: String) -> int:
	if start_hp.has(id):
		return clampi(roundi(100.0 * int(start_hp[id]) / maxf(unit_view(id).max_hp, 1.0)), 1, 100)
	if not wounds.has(id):
		return 100
	var r: TerritoryRules = _territory_rules()
	var pct: int = int(wounds[id])
	if duty_of(id) == "rest":
		pct += r.wound_heal_rest
	if territory != null and territory.count_built("hospital") > 0:
		pct += r.wound_heal_hospital
	elif territory != null and territory.count_built("herb_hut") > 0:
		pct += r.wound_heal_clinic
	return mini(pct, 100)


## 피로 치료하는 값 (C-306): 부상 = 남은 날마다, 다친 채 돌아온 동료 = 한 번. 멀쩡하면 0
func blood_heal_cost(id: String) -> int:
	var r: TerritoryRules = _territory_rules()
	if injury_days.has(id):
		return r.blood_heal_per_day * maxi(int(injury_days[id]), 1)
	return r.blood_heal_wound if wound_start_pct(id) < 100 else 0


## 영지의 피로 그 자리에서 다 낫게 함 (부상 · 상처 · 줄어든 HP). 피가 모자라거나 멀쩡하면 false
func blood_heal(id: String) -> bool:
	var cost: int = blood_heal_cost(id)
	if cost <= 0 or not _take_blood(cost):
		return false
	injury_days.erase(id)
	injury_eased.erase(id)
	injured.erase(id)
	wounds.erase(id)
	start_hp.erase(id)
	hp[id] = unit_view(id).max_hp
	return true


func _apply_start_hp() -> void:
	for id: String in start_hp:
		hp[id] = int(start_hp[id])
	start_hp.clear()


## 밤마다: 아직 낫지 않은 모험가는 출정 못 함
func _carry_injuries() -> void:
	for id: String in injury_days:
		if not injured.has(id):
			injured.append(id)


# ── 모험가의 낮 일 (C-195) ────────────────────────────

## 쉬기 · 대련 · 경비 · 사냥막 일 [id, 이름]
const DUTIES: Array[Array] = [["rest", "쉬기"], ["train", "대련"], ["guard", "경비"], ["lodge", "사냥막 일"]]
## 오늘 낮 일의 피로를 이미 셈했나 (해 질 녘 출발 때 한 번, 안 나갔으면 새벽에)
var duty_applied: bool = false


## 그 일의 자리 수 (쉬기는 끝 없음)
func duty_seats(duty: String) -> int:
	if territory == null:
		return 0
	var r: TerritoryRules = _territory_rules()
	match duty:
		"train":
			return training_seats()
		"guard":
			var posts: int = r.guard_base_seats
			for b: Dictionary in territory.buildings:
				if ["watchtower", "crossbow_tower", "castle_gate"].has(String(b.id)) and int(b.days_left) == 0 and String(b.get("damaged", "")) == "":
					posts += 1
			return posts
		"lodge":
			var seats: int = 0
			for b: Dictionary in territory.buildings:
				seats += territory.lodge_seats(b)
			return seats
	return 99


## 지금 그 일을 고른 모험가 수 (except 빼고)
func duty_count(duty: String, except: String = "") -> int:
	return hunter_list.filter(func(h: Dictionary) -> bool: return String(h.id) != except and not injury_days.has(String(h.id)) and String(h.get("duty", "rest")) == duty).size()


## 그 일을 못 고르는 이유 ("" = 됨)
func duty_block(id: String, duty: String) -> String:
	if duty == "rest" or String(hunter(id).get("duty", "rest")) == duty:
		return ""
	if injury_days.has(id):
		return "다쳐서 쉬는 중"
	if duty_applied:
		return "오늘 낮은 끝났음"
	var seats: int = duty_seats(duty)
	if seats <= 0:
		return "대련장이 없음" if duty == "train" else "사냥막이 없음"
	return "자리가 찼음 (%d)" % seats if duty_count(duty, id) >= seats else ""


## 낮 일 고르기. 못 하면 이유
func set_duty(id: String, duty: String) -> String:
	var why: String = duty_block(id, duty)
	if why == "" and not hunter(id).is_empty():
		hunter(id).duty = duty
		sync_duties()
	return why


## 실제로 하는 낮 일 (다쳤거나 자리가 없어졌으면 쉬기)
func duty_of(id: String) -> String:
	return String(hunter(id).get("doing", "rest"))


## 자리에 맞춰 낮 일을 다시 (목록 위부터) · 사냥막 일꾼은 어느 사냥막인지 (post) 정함
func sync_duties() -> void:
	if territory == null:
		return
	territory.hunters = hunter_list
	territory.hunter_injury = injury_days
	var left: Dictionary = {"train": duty_seats("train"), "guard": duty_seats("guard")}
	var lodges: Array[int] = []
	for b: Dictionary in territory.buildings:
		for i in territory.lodge_seats(b):
			lodges.append(int(b.uid))
	for h: Dictionary in hunter_list:
		var duty: String = String(h.get("duty", "rest"))
		h.post = 0
		h.doing = "rest"
		if duty == "rest" or injury_days.has(String(h.id)):
			continue
		if duty == "lodge":
			if not lodges.is_empty():
				h.post = lodges.pop_front()
				h.doing = duty
		elif int(left.get(duty, 0)) > 0:
			left[duty] -= 1
			h.doing = duty


## 오늘 낮 일이 바꾸는 피로 (쉬기 −, 나머지 +)
func duty_fatigue(id: String) -> int:
	var r: TerritoryRules = _territory_rules()
	return {"train": r.training_fatigue, "guard": r.guard_fatigue, "lodge": r.lodge_fatigue}.get(duty_of(id), hunter_rest(id))


## 오늘 밤 나갈 때의 피로: 낮 일을 아직 셈하지 않았으면 미리 더해 봄
func evening_fatigue(id: String) -> int:
	var now: int = int(fatigue.get(id, 0))
	if duty_applied or injury_days.has(id) or hunter(id).is_empty() or territory == null:
		return now
	return clampi(now + duty_fatigue(id), 0, 100)


func _apply_duties() -> void:
	if duty_applied or territory == null:
		return
	sync_duties()
	for h: Dictionary in hunter_list:
		fatigue[String(h.id)] = evening_fatigue(String(h.id))
	duty_applied = true


## 대련장 자리 (C-122)
func training_seats() -> int:
	if territory == null:
		return 0
	var r: TerritoryRules = _territory_rules()
	var seats: int = 0
	for b: Dictionary in territory.buildings:
		if b.id == "training_yard" and int(b.days_left) == 0:
			seats += r.training_seats[clampi(int(b.get("level", 1)), 1, r.training_seats.size()) - 1]
	return seats


## 대련 경험 비율 (C-122): 건물 레벨 1 = 0.6 · 2 = 0.9 · 3 = 1.2, ★5 뼈 교관이 감독하면 ×2. 대련장이 없으면 0
func _training_mult() -> float:
	if territory == null:
		return 0.0
	var r: TerritoryRules = _territory_rules()
	var best: float = 0.0
	for b: Dictionary in territory.buildings:
		if b.id != "training_yard" or int(b.days_left) != 0:
			continue
		var ratio: float = r.spar_ratio[clampi(int(b.get("level", 1)), 1, r.spar_ratio.size()) - 1]
		var who: String = String(b.get("assigned", ""))
		if who != "" and String(territory.companions.get(who, {}).get("effect_kind", "")) == "training_x2":  # ★5 뼈 교관 (C-099)
			ratio *= 2.0
		best = maxf(best, ratio)
	return best


## 동료의 낮 (C-099 10장 · C-122): 다쳤으면 치료 (하루씩 줄어듦) / 대련 (그날 밤 파티가 받은 경험의 60%, 영주 레벨 −1까지). 피로는 낮 일마다 (C-195, 해 질 녘에 셈)
func _hunter_daytime(report: Array[String]) -> void:
	_apply_duties()
	duty_applied = false
	start_hp.clear()
	for h: Dictionary in hunter_list:
		var id: String = String(h.id)
		if wounds.has(id):
			var pct: int = wound_start_pct(id)
			wounds.erase(id)
			if pct < 100 and not injury_days.has(id):
				hp[id] = maxi(floori(unit_view(id).max_hp * pct / 100.0), 1)
				start_hp[id] = hp[id]
				report.append("%s: 상처가 덜 아물었습니다. (오늘 밤 HP %d%%)" % [h.name, pct])
		if injury_days.has(id):
			injury_days[id] = int(injury_days[id]) - 1
			if int(injury_days[id]) <= 0:
				injury_days.erase(id)
				injured.erase(id)
				if injury_eased.has(id):
					injury_eased.erase(id)
					hp[id] = maxi(floori(unit_view(id).max_hp / 2.0), 1)
					start_hp[id] = hp[id]
					report.append("%s: 상처를 싸매고 다시 나섭니다. (오늘 밤 HP 절반)" % h.name)
					continue
				report.append("%s: 부상이 나았습니다." % h.name)
			continue
		if duty_of(id) == "train":
			_hunter_exp(id, roundi(night_exp * _training_mult()), report)
	sync_duties()


## 쉬는 모험가의 하루 피로 (C-195): 사는 집의 잠 회복 × 10 (움막 −50 · 오두막 −60 · 대저택 −90 …), 집이 없으면 영주 집 바닥 −30
func hunter_rest(id: String) -> int:
	var r: TerritoryRules = _territory_rules()
	var b: Dictionary = territory.by_uid(int(hunter(id).get("home", 0))) if territory != null else {}
	if b.is_empty() or not territory.is_home(b):
		return -r.hunter_rest_floor
	return -int(territory.home_tier(b).get("sleep", 5)) * r.hunter_rest_per_sleep


## 대련 경험: 전투 경험과 같은 표로 레벨업하되 영주 레벨 −1에서 멈춤 (C-122)
func _hunter_exp(id: String, amount: int, report: Array[String]) -> void:
	var cap: int = mini(level_cap(), int(levels.get("lord", 1)) - _territory_rules().spar_level_gap)
	var level: int = int(levels.get(id, 1))
	if amount <= 0 or level >= cap:
		return
	_remember_level(id)
	var total: int = int(exp.get(id, 0)) + amount
	while level < cap and total >= exp_to_next(level):
		total -= exp_to_next(level)
		level += 1
		report.append("%s: 대련으로 레벨 %d" % [hunter(id).get("name", id), level])
	exp[id] = 0 if level >= cap else total
	levels[id] = level


## 오늘 나갈 모험가 id (영주 빼고, 칸만큼): (서장이면 브람) + 고른 동료 중 지금 있고 · 안 다치고 · 피로 80 아래인 사람을 앞에서부터 (C-168)
func hunter_party_ids() -> Array[String]:
	sync_party()  # 길드가 막 완공됐거나 동료가 떠났을 때도 맞게
	var ids: Array[String] = []
	var slots: int = hunter_slots()
	var fixed: Array[String] = prologue_mates()  # 서장 동안 늘 동행 (C-143): 파티 칸 · 부상과 상관없이
	ids.append_array(fixed)
	slots = maxi(slots, fixed.size())
	for id: String in party_pick:
		if ids.size() >= slots:
			break
		if not fixed.has(id) and not hunter(id).is_empty() and can_go_out(id):
			ids.append(id)
	for id: String in rescue_log.rescued_tonight:  # 이 밤에 구한 사람은 칸과 상관없이 새벽까지 함께 (C-269)
		if not ids.has(id) and not hunter(id).is_empty() and can_go_out(id):
			ids.append(id)
	return ids


# ── 밤 파티 고르기 (C-168) ────────────────────────────

## 서장 동안 늘 동행하는 사람들 (브람 · 새 이야기는 브란도, C-320). 서장이 아니면 없음
func prologue_mates() -> Array[String]:
	var out: Array[String] = []
	if opening == null or not opening.active():
		return out
	for named: String in ([OpeningQuest.BRANN, OpeningQuest.BRAM]):
		if opening.mate_id(named) != "":
			out.append(opening.mate_id(named))
	return out


## 오늘 밤 나갈 수 있나 (다치지 않음 · 피로 80 아래)
func can_go_out(id: String) -> bool:
	return not injured.has(id) and not too_tired(id)


## 오늘 밤 못 나가는 이유 ("" = 나갈 수 있음)
func party_block_reason(id: String) -> String:
	if injured.has(id):
		return "부상 %d일 — 오늘 밤 못 나감" % int(injury_days.get(id, 1))
	if too_tired(id):
		return "쓰러지기 직전 — 오늘 밤 못 나감"
	return ""


## 길드 레벨 (다 지은 것, 없으면 0)
func guild_level() -> int:
	var level: int = 0
	if territory != null:
		for b: Dictionary in territory.buildings:
			if b.id == "hunters_guild" and int(b.days_left) == 0:
				level = maxi(level, int(b.get("level", 1)))
	return level


## 고를 수 있는 동료 칸 수 (길드 칸, 서장 브람이 한 칸)
func party_capacity() -> int:
	var slots: int = hunter_slots()
	var fixed: int = prologue_mates().size()
	return maxi(slots, fixed) - fixed


func party_free() -> int:
	return maxi(party_capacity() - party_pick.size(), 0)


## 파티 창에서 동료를 누름: 들어 있으면 빼고, 밖이면 빈 칸에 넣음. 결과 ("in" · "out" · 못 넣는 이유)
func party_toggle(id: String) -> String:
	if prologue_mates().has(id):
		return "서장 동안 늘 동행"
	if party_pick.has(id):
		party_pick.erase(id)
		if not party_out.has(id):
			party_out.append(id)
		return "out"
	if hunter(id).is_empty():
		return "없는 동료"
	if not can_go_out(id):
		return party_block_reason(id)
	if hunter_slots() <= 0 and prologue_mates().is_empty():
		return "길드를 지으면 동료를 데려갈 수 있어요"
	if party_free() <= 0:
		return "칸이 찼습니다 — 파티 칸의 동료를 눌러 빼세요"
	party_pick.append(id)
	party_out.erase(id)
	return "in"


## 빈 칸을 저절로 채움 (C-168): 목록 위부터, 못 나가는 사람 · 플레이어가 뺀 사람 · 서장 브람은 빼고. at_most칸까지. 들어간 id
func fill_party_slots(at_most: int = 99) -> Array[String]:
	var added: Array[String] = []
	var fixed: Array[String] = prologue_mates()
	for h: Dictionary in hunter_list:
		if party_free() <= 0 or added.size() >= at_most:
			break
		var id: String = String(h.id)
		if fixed.has(id) or party_pick.has(id) or party_out.has(id) or not can_go_out(id):
			continue
		party_pick.append(id)
		added.append(id)
	return added


## 새 동료가 합류함: 빈 칸이 있으면 저절로 파티에 (C-168)
func _party_join(id: String) -> void:
	if id == "" or prologue_mates().has(id) or party_pick.has(id):
		return
	var who: String = String(hunter(id).get("name", id))
	if party_free() > 0:
		party_pick.append(id)
		party_notes.append("%s 오늘 밤 파티에 들어갔습니다" % BattleTypes.josa(who, "이", "가"))
	elif hunter_slots() > 0:
		party_notes.append("파티 칸이 찼습니다 — 영주 메뉴 「파티」에서 바꿀 수 있어요")


## 파티 맞추기 (영지 화면이 시간마다 · 창을 열 때 부름): 떠난 동료 지우기 · 서장이 끝나면 브람을 맨 앞에 · 길드 칸이 늘면 늘어난 칸만 채움
func sync_party() -> void:
	sync_duties()
	party_pick = party_pick.filter(func(id: String) -> bool: return not hunter(id).is_empty())
	if not party_bram_set and opening != null and not opening.active():
		party_bram_set = true
		for named: String in [OpeningQuest.BRAM, OpeningQuest.BRANN]:
			var mate: String = opening.mate_id(named)
			if mate == "" or party_pick.has(mate) or party_out.has(mate):
				continue
			party_pick.insert(0, mate)
			while party_pick.size() > party_capacity():
				party_pick.pop_back()
	var slots: int = hunter_slots()
	if slots < party_slots_known:  # 길드가 헐리는 등 칸이 줄면 뒤에서부터 뺌 (다시 늘면 위부터 채움)
		while party_pick.size() > party_capacity():
			party_pick.pop_back()
	elif slots > party_slots_known:
		if not rescue_log.oath_told and guild_level() > 0:  # 길드 첫 완공 (C-166): 길드 규칙 첫 줄
			rescue_log.oath_told = true
			party_notes.append(OATH_GUILD_LINE)
		for id: String in fill_party_slots(slots - party_slots_known):
			party_notes.append("%s 오늘 밤 파티에 들어갔습니다" % BattleTypes.josa(String(hunter(id).get("name", id)), "이", "가"))
	party_slots_known = slots


## 불러오기 (C-168). 옛 저장 (party_pick 없음): 옛 규칙 (출정 표시 · 목록 위부터 칸만큼, 서장 브람 빼고)으로 채움
func _load_party(d: Dictionary) -> void:
	party_out.assign(Array(d.get("party_out", [])).map(func(x: Variant) -> String: return String(x)))
	if d.has("party_pick"):
		party_pick.assign(Array(d.party_pick).map(func(x: Variant) -> String: return String(x)))
		party_slots_known = int(d.get("party_slots_known", 0))
		party_bram_set = bool(d.get("party_bram_set", false))
		return
	var fixed: Array[String] = prologue_mates()
	for h: Dictionary in hunter_list:
		if party_pick.size() >= party_capacity():
			break
		var id: String = String(h.id)
		if not fixed.has(id) and bool(h.get("out", true)) and can_go_out(id):
			party_pick.append(id)
	party_slots_known = hunter_slots()
	party_bram_set = opening == null or not opening.active()
	rescue_log.oath_told = party_slots_known > 0


## 파티 알림을 가져감 (영지 기록으로)
func take_party_notes() -> Array[String]:
	var list: Array[String] = party_notes.duplicate()
	party_notes.clear()
	return list


## 앞줄 · 뒷줄 미리 보기 (make_field_encounter 자리 규칙 그대로): 유닛 id → "앞줄" · "뒷줄"
func party_rows(units: Array[UnitData]) -> Dictionary:
	var front: int = 3
	var back: int = 2
	var rows: Dictionary = {}
	for unit in units:
		var melee: bool = unit.basic_attack != null and unit.basic_attack.reach == BattleTypes.Reach.MELEE
		if unit.is_lord and lord_back():
			melee = false
		if melee and front > 0:
			front -= 1
			rows[unit.id] = "앞줄"
		elif back > 0:
			back -= 1
			rows[unit.id] = "뒷줄"
		elif front > 0:
			front -= 1
			rows[unit.id] = "앞줄"
	return rows


## 파티 평균 레벨 (필드의 약한 적 즉시 처치 판정)
func party_level() -> float:
	var party: Array[UnitData] = tonight_party()
	var total: int = 0
	for unit in party:
		total += levels.get(unit.id, 1)
	return float(total) / maxi(party.size(), 1)


## 오늘 밤 파티 전투력 (C-265, 위험도 해골용): 전투에 나가는 능력치 (레벨 · 장비 · 영지 보너스 · 특기)와 지금 HP로
func party_power() -> float:
	return _power_of(tonight_party())


## 오늘 밤 동료 가운데 가장 낮은 HP 비율 (동료가 없으면 1). 고른 동료가 부상으로 빠졌으면 0. 구출 전투의 위험 표시용 (NightMapLogic.danger)
func party_weakest() -> float:
	return _weakest_of(tonight_party())


## now는 _power_of와 같은 뜻
func _weakest_of(units: Array[UnitData], now: bool = true) -> float:
	if party_pick.any(func(id: String) -> bool: return injured.has(id)):
		return 0.0
	var lowest: float = 1.0
	for base in units:
		if base.is_lord:
			continue
		var data: UnitData = unit_view(base.id)
		lowest = minf(lowest, float(carried_hp(data)) / maxf(data.max_hp, 1.0) if now and hp.has(base.id) else wound_start_pct(base.id) / 100.0)
	return lowest


## now: 밤 한가운데면 지금 HP, 낮에 미리 볼 때는 다친 동료의 시작 HP로
func _power_of(units: Array[UnitData], now: bool = true) -> float:
	var members: Array[UnitData] = []
	var ratio: Dictionary = {}
	for base in units:
		if injured.has(base.id):
			continue
		var data: UnitData = unit_view(base.id)
		members.append(data)
		ratio[base.id] = float(carried_hp(data)) / maxf(data.max_hp, 1.0) if now and hp.has(base.id) else wound_start_pct(base.id) / 100.0
	return BattlePower.rules().party(members, ratio)


## 필드 조우 → 전투 구성. 파티는 자리 순서(앞줄 가운데부터), 적은 근접은 앞줄·원거리는 뒷줄
## 밤 지도 전투 요청 (NightMapLogic.battle_requested) → 전투 (전투 화면 · 즉결이 같이 씀)
func night_encounter(request: Dictionary) -> EncounterData:
	var encounter: EncounterData = make_field_encounter(request.enemies, request.enemy_level, request.initiative)
	encounter.gold_mult = float(request.get("gold_mult", 1.0))  # 방향 규칙 (C-097)
	encounter.blood_mult = float(request.get("blood_mult", 1.0))
	encounter.blood_share = float(request.get("blood_share", 1.0))  # C-321
	encounter.blood_base = float(request.get("blood_base", 0.0))
	encounter.dark_kind = String(request.get("dark_kind", ""))  # 새 전투로 넘긴 종류 (C-203 10-3)
	if encounter.dark_kind != "":
		encounter.stage = DarkStageData.pick(String(request.get("realm", "")), String(request.get("pin_kind", "")), int(request.get("stage_seed", 0)))
		if String(request.get("dark_stage", "")) != "":  # 사연 전투 (C-203 4-3): 정해진 무대 · 새벽빛 없음
			encounter.stage = String(request.dark_stage)
			encounter.no_enrage = true
			var full: Array[UnitData] = []  # 사연 전투는 적이 다섯을 넘기도 함 (옛 전투의 다섯 칸에 안 묶임)
			for enemy_id in request.enemies:
				full.append(load("res://data/enemies/%s.tres" % String(enemy_id)))
			encounter.enemies = full
		encounter.night_hour = float(request.get("night_hour", -1.0))
		encounter.left_dark = DarkBattleLogic.load_rules().left_dark if bool(request.get("left_dark", false)) else 0.0
		encounter.carried_blood = carried_blood
		_dark_items(encounter)
	encounter.finale = bool(request.get("finale", false))  # 핵심부 결전 (C-119)
	encounter.retreat = bool(request.get("retreat", false))  # 강한 몹: 져도 물러남
	encounter.witnesses = int(request.get("witnesses", 0))  # 목격자 (C-127)
	encounter.reserve_ids = PackedStringArray(request.get("reserves", []))
	encounter.gimmicks = true  # 강한 몹의 고유 장치 (C-260)
	encounter.back_bite_chance = float(request.get("back_bite", 0.0))  # 1~3일 늑대 뒷줄 (C-098)
	encounter.back_bite_enemies = String(request.get("back_bite_enemies", "")).split("|", false)
	encounter.enemy_hp_mult = float(request.get("enemy_hp_mult", 1.0))  # 서장 적 배율 (C-146)
	encounter.enemy_atk_mult = float(request.get("enemy_atk_mult", 1.0))
	if encounter.dark_kind != "" and (request.get("dark_mult", []) as Array).size() >= 2:  # 서장 (C-203 6-1): 새 전투용 적 배율 (옛 tmult 대신)
		encounter.enemy_hp_mult = float(request.dark_mult[0])
		encounter.enemy_atk_mult = float(request.dark_mult[1])
	encounter.no_enrage = bool(request.get("no_enrage", false)) or String(request.get("dark_stage", "")) != ""  # 사연 전투는 새벽빛 없음
	encounter.auto_ok = bool(request.get("auto_ok", true))  # 익숙해진 땅 (C-163)
	encounter.auto_lock_text = String(request.get("auto_lock_text", ""))
	if String(request.get("oath_rescue", "")) != "":  # 동료 구출 (C-259)
		_rescue_encounter(encounter, RescueLog.rescue_data(String(request.oath_rescue)))
	add_guest_ally(encounter, String(request.get("guest", "")))  # 서장 몰린 사냥꾼: 브람이 함께 (C-139)
	if encounter.dark_kind != "":  # 결전의 원군 (C-119): 새 전투에서는 전투원으로 함께 섬 (C-260)
		for id: String in encounter.reserve_ids:
			_add_reserve_ally(encounter, id)
	if encounter.finale:
		BaronPlan.fit_finale(self, encounter)
	encounter.intro = String(request.get("intro", ""))  # 전투 앞 연출 (C-167 브람 구출)
	if int(request.get("lesson", 0)) > 0 and encounter.dark_kind != "rescue":  # 튜토리얼 전투 1~6 (C-051 9장): 전투 화면이 안내를 띄움
		encounter.lesson = "tutorial_%d" % int(request.lesson)
	return encounter


## 밤 채집 카드의 쓰임새 (C-320): 지금 할 수 있는 연구에 모자라면 그 수, 아니면 낮에 쓰는 곳
const GATHER_USES: Dictionary = {"herb": "치료소", "meat": "식당 재료", "moon_herb": "연금술", "grain": "식당 재료", "gold": "급료와 공사", "alch_oil": "연금 공방",
	"stone": "공사", "faded_scripture": "돌봄 갈래 연구", "soul_ash": "피의 제단", "ore": "제련소", "ore_husk": "제련 갈래 연구", "rune_stone": "무기 속성 · 포탈", "steel": "무기 · 공사",
	"mana_ore": "마석 연마소", "wood": "공사"}


func gather_use(item: String, _amount: int, carried: int) -> String:
	if territory == null:
		return ""
	var r: ResearchLogic = territory.research
	for id: String in ResearchLogic.order():
		if not r.available(id):
			continue
		var data: ResearchData = ResearchLogic.data(id)
		var short: int = int(data.cost.get(item, 0)) - territory.amount_of(item) - carried
		if short > 0:
			return "「%s」 연구에 %d개 모자람" % [data.display_name, short]
	return String(GATHER_USES.get(item, ""))


## 동료 구출 전투 (C-259): 시험판 전투 (data/encounters/dark/rescue_*.tres)의 적 · 배율 · 진행표 · 무대에 오늘 밤 파티와 갇힌 동료를 넣음
func _rescue_encounter(encounter: EncounterData, data: RescueData) -> void:
	var plan_battle: EncounterData = load(rescue_battle_path(data.id))
	encounter.title = plan_battle.title
	encounter.dark_kind = "rescue"
	encounter.stage = plan_battle.stage
	encounter.beats = plan_battle.beats
	encounter.enemies = plan_battle.enemies
	encounter.enemy_level = plan_battle.enemy_level
	encounter.enemy_hp_mult = plan_battle.enemy_hp_mult * SebasErrand.soften(field_flags, data.night_site)
	encounter.enemy_atk_mult = plan_battle.enemy_atk_mult
	encounter.no_enrage = true
	encounter.left_dark = 0.0
	encounter.witnesses = 0
	encounter.ambush = false
	encounter.enemy_first = false
	_add_rescue_guest(encounter, data)


static func rescue_battle_path(named: String) -> String:
	return "res://data/encounters/dark/rescue_%s.tres" % named.trim_prefix("h_")


## 새 전투가 쓸 수 있는 소지품으로 다시 채움 (C-203 2-12: 연막탄 · 화염병 · 성수 …도)
func _dark_items(encounter: EncounterData) -> void:
	var items: Array[ItemData] = []
	var counts: PackedInt32Array = []
	for item_id: String in inventory:
		var path: String = "res://data/items/%s.tres" % item_id
		if int(inventory[item_id]) > 0 and ResourceLoader.exists(path):
			var item: ItemData = load(path)
			if DarkBattleLogic.item_usable(item):
				items.append(item)
				counts.append(int(inventory[item_id]))
	encounter.items = items
	encounter.item_counts = counts


## 새 전투를 화면 없이 끝까지 (즉결 · [자동] · 리포트): 영주 AI 「조심스러운 손」. 태도 「기다려라」는 사냥 길드 2레벨부터
func dark_battle(encounter: EncounterData, seed: int = -1) -> DarkBattleLogic:
	var logic: DarkBattleLogic = DarkBattleLogic.from_encounter(encounter, self)
	if seed >= 0:
		logic.rng.seed = seed
	else:
		logic.rng.randomize()
	logic.hold_open = guild_level() >= 2
	var encore: String = territory.day_scenes.encore_id() if territory != null else ""  # 동료의 낮 (C-309): 낮에 함께 일한 동료는 재주가 한 번 더
	for unit: DarkUnit in logic.stage_units:
		if encore != "" and unit.is_ally() and unit.data.id == encore:
			unit.encore = true
	return logic


## 싸우지 않고 이기기에서 이길 때까지 다시 굴리는 횟수 (C-266)
const INSTANT_TRIES: int = 20


## 즉결 (C-163): 전투 화면 없이 「조심스러운 손」으로 끝까지 돌린 전투.
## seed: 테스트에서 같은 시드로 비교 (-1 = 무작위)
func instant_battle(encounter: EncounterData, seed: int = -1) -> DarkBattleLogic:
	var logic: DarkBattleLogic = null
	for i in INSTANT_TRIES if seed < 0 else 1:  # 해골 없는 무리 = 싸우지 않고 이기기 (C-266): 드물게 지면 다시 굴림 (런은 정산 전이라 그대로)
		logic = dark_battle(encounter, seed)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		logic.run_to_end()
		if logic.get_result() == BattleOutcome.Result.VICTORY:
			break
	return logic


## 전투가 끝난 뒤 런에 남김 (HP · 경험치 · 피로 · 갈증 · 피의 기억 · 부상, 전투 화면 · 즉결이 같이 씀) → 레벨 업 줄
func battle_done_lines(logic: BattleOutcome, encounter: EncounterData) -> PackedStringArray:
	var lines: PackedStringArray = []
	record_battle(logic, encounter)
	var units: Dictionary = roster()
	for unit_id: String in last_level_ups:
		if not units.has(unit_id):  # 구출 전투의 손님 (guest_rescue)은 아직 명단에 없음 (C-284)
			continue
		lines.append("레벨 업! %s Lv%d%s" % [units[unit_id].display_name, last_level_ups[unit_id], "" if keeps_hp() else " (HP 회복)"])
	return lines


## 밤 지도 전투를 이긴 뒤: 전리품 → 핀 진행 · 밤 시간 (전투 화면 · 즉결이 같이 씀). 저장은 부른 쪽이
static func settle_night_battle(logic: BattleOutcome, night: NightMapLogic) -> void:
	night.add_battle_loot(logic)
	if logic is DarkBattleLogic:
		NightMemo.add_battle(night.flags, night.day, logic)
	night.resolve_battle(logic.get_result(), logic.extra_minutes)


func make_field_encounter(enemy_ids: Array, enemy_level: int, initiative: int, party_ids: Array = []) -> EncounterData:
	var encounter := EncounterData.new()
	encounter.title = "%d일 밤 · %s" % [current_day(), _group_name(enemy_ids)]
	encounter.rules = load("res://data/battle/rules.tres")
	var party: Array[UnitData] = []
	var front_order: Array[int] = [1, 0, 2]
	var back_order: Array[int] = [3, 4]
	var slots: PackedInt32Array = []
	var levels_list: PackedInt32Array = []
	var members: Array[UnitData] = tonight_party()
	if not party_ids.is_empty():  # 영지 사건 전투: 고른 동료만 (C-017)
		members = territory_party_units(party_ids)
	for unit in members:
		var melee: bool = unit.basic_attack != null and unit.basic_attack.reach == BattleTypes.Reach.MELEE
		if unit.is_lord and lord_back():  # 뒷줄 영주 (C-125): 기본 공격은 전투에서 핏방울로
			melee = false
		var slot: int = -1
		if melee and not front_order.is_empty():
			slot = front_order.pop_front()
		elif not back_order.is_empty():
			slot = back_order.pop_front()
		elif not front_order.is_empty():
			slot = front_order.pop_front()
		if slot == -1 and rescue_log.rescued_tonight.has(unit.id):  # 다섯 자리가 찼어도 이 밤에 구한 사람은 함께 (C-269)
			slot = slots.size()
		if slot == -1:
			continue
		party.append(unit)
		slots.append(slot)
		levels_list.append(levels.get(unit.id, 1))
	encounter.party = party
	encounter.party_slots = slots
	encounter.party_levels = levels_list
	var enemies: Array[UnitData] = []
	var enemy_slots: PackedInt32Array = []
	var free_front: Array[int] = [1, 0, 2]
	var free_back: Array[int] = [3, 4]
	for enemy_id in enemy_ids:
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy_id)
		var melee: bool = data.basic_attack == null or data.basic_attack.reach == BattleTypes.Reach.MELEE
		var slot: int = -1
		if melee and not free_front.is_empty():
			slot = free_front.pop_front()
		elif not melee and not free_back.is_empty():
			slot = free_back.pop_front()
		elif not free_front.is_empty():
			slot = free_front.pop_front()
		elif not free_back.is_empty():
			slot = free_back.pop_front()
		if slot == -1:
			continue
		enemies.append(data)
		enemy_slots.append(slot)
	encounter.enemies = enemies
	encounter.enemy_slots = enemy_slots
	encounter.enemy_level = enemy_level
	encounter.enemy_first = initiative == EncounterData.Initiative.ENEMY_FIRST
	encounter.bonuses = PackedStringArray(night_bonuses())
	encounter.edicts = spoils.edict_battle_values()
	encounter.ambush = initiative == EncounterData.Initiative.AMBUSH

	encounter.thirst = thirst_gauge  # 갈증 게이지 (C-128)
	var items: Array[ItemData] = []
	var counts: PackedInt32Array = []
	for item_id: String in inventory:
		var path: String = "res://data/items/%s.tres" % item_id
		if inventory[item_id] > 0 and ResourceLoader.exists(path):
			var item: ItemData = load(path)
			if item.battle_ready:
				items.append(item)
				counts.append(inventory[item_id])
	encounter.items = items
	encounter.item_counts = counts
	return encounter


func _group_name(enemy_ids: Array) -> String:
	var counts: Dictionary = {}
	for enemy_id in enemy_ids:
		counts[enemy_id] = counts.get(enemy_id, 0) + 1
	var parts: PackedStringArray = []
	for enemy_id: String in counts:
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy_id)
		parts.append(data.display_name + (" %d" % counts[enemy_id] if counts[enemy_id] > 1 else ""))
	return ", ".join(parts)


## 영주 능력 비용 (최대 HP %): 스킬처럼 HP 1 아래로는 안 내려감 (bloodlines.md)
func spend_lord_hp_pct(pct: int) -> void:
	for unit in tonight_party():
		if unit.is_lord:
			var lord: UnitData = unit.at_level(levels.get(unit.id, 1))
			hp[lord.id] = maxi(carried_hp(lord) - floori(lord.max_hp * pct / 100.0), 1)


## 영주 HP 비율. 영주가 없으면 1
func lord_hp_ratio() -> float:
	for unit in tonight_party():
		if unit.is_lord:
			var lord: UnitData = unit.at_level(levels.get(unit.id, 1))
			return float(carried_hp(lord)) / maxf(lord.max_hp, 1)
	return 1.0


# ── 모험가 (C-099) ────────────────────────────────────

## 밤 칸 = 길드 레벨 (길드가 없으면 0 → 영주 혼자)
func hunter_slots() -> int:
	var level: int = guild_level()
	var story: PackedInt32Array = _territory_rules().guild_slots_story  # 새 이야기 (C-308): 길드가 없어도 영주 집이 두 칸, 길드는 칸을 늘리는 건물
	return story[mini(level, story.size() - 1)]


## 둘 수 있는 모험가 수 = 길드 레벨 (C-195: 3 · 5 · 6, 길드가 없으면 0)
func hunter_cap() -> int:
	var level: int = guild_level()
	var table: PackedInt32Array = _territory_rules().guild_hold
	return table[mini(level, table.size()) - 1] if level > 0 else 0


## 밤의 서약 (C-166): 동료는 모두 영주의 정체를 알고 서약한 공범 → 본색을 봐도 의심 없음 (적 👁 목격자와 짝). 문구는 가안 (writer)
const OATH_RULE: String = "밤에 본 것은 밤에 묻는다."
const OATH_GUILD_LINE: String = "세바스: 「길드 규칙 첫 줄입니다, 아가씨. 『밤에 본 것은 밤에 묻는다.』 영주님과 사냥 나가는 자는 모두 정체를 알고 서약한 자입니다. 서약하지 않은 눈은 목격자지요.」"
const OATH_LEAVE_LINE: String = "「사냥은 접겠소. 입은 무덤까지.」"
const OATH_TIP: String = "밤의 서약: 아가씨의 정체를 알고 따르는 사람"


## 새 동료를 받을 자리가 있나 (길드)
func hunter_room() -> bool:
	return held_hunters() < hunter_cap()


## 길드 자리를 차지하는 동료 수. 새 이야기 (C-259)에서 서약한 1막 다섯은 안 셈 (약속하고 돌려보내지 않게)
func held_hunters() -> int:
	return hunter_list.filter(func(h: Dictionary) -> bool: return not rescue_log.oath_done.has(String(h.get("named", "")))).size()


## 길드가 차서 갈림길에서 기다리는 새 동료 (C-121): [{star, job, name, named, why}] — 한 명을 내보내거나 돌려보내야 함
var hunter_waiting: Array[Dictionary] = []


## 새 동료를 받음: 길드에 자리가 있으면 바로 (id), 차 있으면 기다리게 하고 "" (영지 화면이 「누구를 내보낼까요?」를 띄움)
func add_or_wait_hunter(star: int, job: String = "", hunter_name: String = "", named: String = "", why: String = "", traits: Array = []) -> String:
	if hunter_room():
		return add_hunter(star, job, hunter_name, named, traits)
	if hunter_name == "":
		var table: ResidentTable = load("res://data/territory/residents.tres")
		hunter_name = table.pick_name("m" if rng.randf() < 0.6 else "f", rng)
	var jobs: Array[String] = hunter_job_list()
	if job == "" or not jobs.has(job):
		job = jobs[rng.randi_range(0, jobs.size() - 1)]
	hunter_waiting.append({"star": clampi(star, 1, 5), "job": job, "name": hunter_name, "named": named, "why": why, "traits": traits.duplicate()})
	return ""


## 동료를 내보냄 (C-121 · C-166): 동료 목록에서 빠지고 영지를 떠남 (영지민이 되지 않음). 결과 문장
func dismiss_hunter(id: String) -> String:
	var h: Dictionary = hunter(id)
	if h.is_empty():
		return ""
	hunter_list.erase(h)
	for table: Dictionary in [levels, exp, fatigue, injury_days, hp, wounds, start_hp]:
		table.erase(id)
	injured.erase(id)
	party_pick.erase(id)  # 밤 파티에서도 (C-168)
	party_out.erase(id)
	_refresh_hunter_units()
	sync_companions_to_territory()
	return "%s 영지를 떠났습니다. %s: %s" % [BattleTypes.josa(String(h.name), "이", "가"), String(h.name), OATH_LEAVE_LINE]


## 직업 틀이 있는 직업 (수인 · 힐러는 유닛 데이터가 생기면 열림, C-004)
func hunter_job_list() -> Array[String]:
	var list: Array[String] = []
	for job: String in _territory_rules().hunter_jobs:
		if Units.exists(String(_territory_rules().hunter_jobs[job])):
			list.append(job)
	return list


## 모험가 하나 만들기 (★ · 직업 · 이름 정해짐, 특성은 ★별로 뽑음). job ""이면 무작위. 새 id
func add_hunter(star: int, job: String = "", hunter_name: String = "", named: String = "", traits: Array = []) -> String:
	var r: TerritoryRules = _territory_rules()
	var jobs: Array[String] = hunter_job_list()
	if job == "" or not jobs.has(job):
		job = jobs[rng.randi_range(0, jobs.size() - 1)]
	if hunter_name == "":
		var table: ResidentTable = load("res://data/territory/residents.tres")
		hunter_name = table.pick_name("m" if rng.randf() < 0.6 else "f", rng)
	var id: String = "h%d" % hunter_seq
	hunter_seq += 1
	hunter_list.append({"id": id, "name": hunter_name, "job": job, "star": clampi(star, 1, 5), "traits": traits.duplicate() if not traits.is_empty() else roll_hunter_traits(r, star, rng), "named": named})  # 영입 쪽지는 쪽지의 특성 (C-123)
	levels[id] = join_level()  # C-122: 영주 레벨 − 2로 합류 (지나간 고르기는 귀환 정산에서)
	_refresh_hunter_units()
	if named != OpeningQuest.BRAM:  # 밤의 서약 띠 (C-166). 브람은 서장 구출 장면에서
		if named == "":  # 무작위 동료: 길드 계약서 한 줄
			party_notes.append("길드 계약서: 「%s」" % OATH_RULE)
		party_notes.append(RescueLog.oath_banner(hunter_name))
	_party_join(id)  # 빈 칸이 있으면 저절로 파티에 (C-168)
	rescue_log.grant_oath(named)
	return id


static func roll_hunter_traits(r: TerritoryRules, star: int, roll: RandomNumberGenerator) -> Array[String]:
	var list: Array[String] = []
	for tier_name: String in r.sup_trait_slots[clampi(star, 1, 5) - 1]:
		var tier: String = tier_name
		if star == 1 and roll.randf() < r.sup_bad_chance:
			tier = "bad"
		var pool: Array[String] = []
		for id: String in r.hunter_traits:
			if String(r.hunter_traits[id].tier) == tier and not list.has(id):
				pool.append(id)
		if not pool.is_empty():
			list.append(pool[roll.randi_range(0, pool.size() - 1)])
	return list


## 무작위 감독 ★1~3 (C-099 2장): 맞는 건물은 일하는 칸이 있는 건물 중 무작위 1개. 새 id
func add_supervisor(star: int, sup_name: String = "", fit_id: String = "", traits: Array = []) -> String:
	var r: TerritoryRules = _territory_rules()
	if sup_name == "":
		sup_name = _roll_sup_name()
	var id: String = "s%d" % sup_seq
	sup_seq += 1
	var fit: Array = [fit_id if fit_id != "" else _roll_sup_fit()].filter(func(bid: String) -> bool: return bid != "")
	sup_list.append({"id": id, "name": sup_name, "star": clampi(star, 1, 5), "fit": fit, "traits": traits.duplicate() if not traits.is_empty() else TerritoryLogic.roll_sup_traits(r, star, rng)})
	levels[id] = join_level()
	sync_companions_to_territory()
	return id


func _roll_sup_name() -> String:
	var table: ResidentTable = load("res://data/territory/residents.tres")
	return table.pick_name("m" if rng.randf() < 0.5 else "f", rng)


## 무작위 관리인의 맞는 건물: 일하는 칸이 있고 감독을 둘 수 있는 건물 가운데 하나
func _roll_sup_fit() -> String:
	var options: Array[String] = []
	for data: BuildingData in TerritoryLogic.buildable_list(9):
		if data.talent_slot and data.slots_owner + data.slots_gather + data.slots_food > 0:
			options.append(data.id)
	return options[rng.randi_range(0, options.size() - 1)] if not options.is_empty() else ""


## 다음 아침 성에 오는 감독 · 모험가 (영지가 모아 둔 것 + 밤에 생긴 것). 모험가는 길드가 없으면 돌아감
func _take_arrivals(report: Array[String]) -> void:
	if territory == null:
		return
	var list: Array[Dictionary] = territory.arrivals.duplicate()
	territory.arrivals.clear()
	for a: Dictionary in list:
		var why: String = String(a.get("why", ""))
		if String(a.type) == "master":  # 명인 계약서 (어둠의 상인, C-099)
			recruit(String(a.id))
			report.append("%s ★★★★★가 계약서를 들고 성에 왔습니다. (%s만 감독)" % [RescueLog.rescue_data(String(a.id)).display_name, TerritoryLogic.building_data(RescueLog.rescue_data(String(a.id)).fit).display_name])
			continue
		if String(a.type) == "sup" or (String(a.type) == "hunter"):  # 밤 동료는 이름 있는 다섯뿐: 동료 몫은 관리인으로 (옛 저장에 남은 것도)
			add_supervisor(int(a.star), String(a.get("name", "")), String(a.get("fit", "")), a.get("traits", []))
			var s: Dictionary = sup_list[-1]
			report.append("%s %s (%s) 관리인이 되었습니다. 맞는 건물: %s" % [s.name, "★".repeat(int(s.star)), why, TerritoryLogic.building_data(String(s.fit[0])).display_name if not Array(s.fit).is_empty() else "없음"])

		elif hunter_cap() <= 0:
			report.append("%s: 동료로 쓸 만했지만 길드가 없어 데려올 수 없었습니다." % why)
		else:
			var hid: String = add_or_wait_hunter(int(a.star), "", "", "", why)
			if hid != "":
				var h: Dictionary = hunter(hid)
				report.append("%s %s %s (%s) 동료가 되었습니다." % [h.name, "★".repeat(int(h.star)), _territory_rules().hunter_job_names.get(h.job, h.job), why])
			else:
				report.append("%s (%s): 동료가 되고 싶어 하지만 길드가 찼습니다. 한 명을 내보내야 받을 수 있습니다." % [String(hunter_waiting[-1].name), why])


## 밤의 「길 잃은 사람」 중 감독 ★1 · 모험가 ★2감 (C-099 3장)
func _roll_lost_recruit() -> void:
	return  # 새 이야기 (C-308): 관리인은 정해진 사람만


## 직업 틀 유닛 id (모험가면 그 직업의 틀, 아니면 그대로): 방향 이름 등 유닛별 표를 찾을 때
func template_of(unit_id: String) -> String:
	var h: Dictionary = hunter(unit_id)
	return String(_territory_rules().hunter_jobs.get(h.job, unit_id)) if not h.is_empty() else unit_id

func hunter(id: String) -> Dictionary:
	for h: Dictionary in hunter_list:
		if String(h.id) == id:
			return h
	return {}


## 모험가 UnitData (직업 틀 사본 + ★ 배율 + 특성)를 Units.extra에 다시 채움
func _refresh_hunter_units() -> void:
	Units.extra.clear()
	Units.templates.clear()
	for h: Dictionary in hunter_list:
		var unit: UnitData = _hunter_unit(h)
		Units.extra[unit.id] = unit
		Units.templates[unit.id] = template_id(String(h.job))


## 직업 틀 유닛 id
func template_id(job: String) -> String:
	return String(_territory_rules().hunter_jobs.get(job, "blacksmith"))


## 동료 한 명 (hunter_list 한 줄)의 유닛: 직업 틀 사본 + ★ 배율 + 특성 + 재주
func _hunter_unit(h: Dictionary) -> UnitData:
	var r: TerritoryRules = _territory_rules()
	var base: UnitData = load("res://data/units/%s.tres" % template_id(String(h.job)))
	var unit: UnitData = base.duplicate()
	var mult: float = r.hunter_star_mult[clampi(int(h.star), 1, 5) - 1]
	unit.id = String(h.id)
	unit.display_name = String(h.name)
	unit.star = int(h.star)
	unit.max_hp = roundi(base.max_hp * mult * (1.0 + (r.hunter_sturdy_hp if Array(h.traits).has("h_sturdy") else 0.0)))
	unit.attack = roundi(base.attack * mult)
	unit.beat = base.beat + (r.hunter_nimble_beat if Array(h.traits).has("h_nimble") else 0.0) + (r.hunter_slow_beat if Array(h.traits).has("h_slow") else 0.0)
	unit.start_loyalty = 100
	unit.gear_options = PackedStringArray(Array(h.traits))  # 동료 특성 (C-121): 전투가 장신구 효과처럼 읽음 (h_vampiric · h_undying …)
	var dark_rules: DarkRules = DarkBattleLogic.load_rules()  # 새 전투 재주 (C-203 4-2): 이름 있는 동료 먼저, 없으면 직업
	unit.talent = String(dark_rules.role_by_named.get(String(h.get("named", "")), dark_rules.role_by_job.get(String(h.job), "")))
	unit.talent_branch = String(h.get("branch", ""))  # ★3 사연에서 고른 갈래
	return unit


## 오늘 밤 파티의 유닛 id
func tonight_party_ids() -> Array[String]:
	var ids: Array[String] = []
	for unit in tonight_party():
		ids.append(unit.id)
	return ids


## 해 질 녘에 고를 수 있는 지역: [{id, name, unlock_day, open}]
func regions(day: int = -1) -> Array[Dictionary]:
	if day < 0:
		day = current_day()
	var list: Array[Dictionary] = []
	for entry in plan.regions.split("|", false):
		var parts: PackedStringArray = entry.split(":")
		var unlock: int = int(parts[2])
		var has_map: bool = ResourceLoader.exists("res://data/field/%s.tres" % parts[0])
		list.append({"id": parts[0], "name": parts[1], "unlock_day": unlock, "open": day >= unlock and has_map})
	return list


## 밤에 얻은 것을 영지로 (resources.md): 피(상한)·금화(징세소에 핀치 +10%)·나무·돌·강철·고기→고기 재료 3·영지민·재료.
## 영지가 처리했으면 true (소모품은 false → 소지품으로)
func _deposit(key: String, amount: int) -> bool:
	match key:
		"blood":
			territory.blood = mini(territory.blood + territory.edict_blood(amount), territory.blood_cap())
		"gold":
			territory.wages.tag("other", "밤 전리품")
			territory.gold += roundi(amount * (1.1 if _assigned_to("tax_office", "tax_officer") else 1.0))
		"wood", "stone", "steel", "iron", "food", "meat":
			territory.gain("steel" if key == "iron" else key, amount)  # 고기 1 → 고기 재료 3 (C-024), 옛 철 → 강철 (C-059)
		"residents":
			territory.book.add_new(amount, "rescued")  # 집이 없어도 옴 → 노숙 (C-020)
		"exp":
			return false
		_:
			if Logistics.STORED.has(key):  # 재고 자원 (판자 · 마법 재료 C-112 …)은 상한 있는 창고로
				territory.gain(key, amount)
				return true
			var path: String = "res://data/items/%s.tres" % key
			if ResourceLoader.exists(path) and (load(path) as ItemData).kind == ItemData.Kind.CONSUMABLE:
				return false
			territory.items[key] = territory.items.get(key, 0) + amount
	return true


func _assigned_to(building_id: String, unit_id: String) -> bool:
	if territory == null:
		return false
	var b: Dictionary = territory.assigned_building(unit_id)
	return not b.is_empty() and b.id == building_id and b.days_left == 0


## 해 질 녘 출발: 뱀파이어 식사 + 파티 출정 피로 +20 (한 밤에 한 번, 혈족은 밤 체질이라 없음)
func depart() -> void:
	if departed:
		return
	departed = true  # HP는 낮에 다친 그대로 (C-017)
	_dinner()
	_take_carry()  # 지닌 피 (C-203 2-3): 식사 뒤 남은 창고 피에서
	_apply_duties()  # 낮 일 피로 (C-195): 밤에 나가기 전에
	_use_night_items()
	var amount: int = mini(15, _territory_rules().fatigue_departure) if night_bonuses().has("depart_fatigue_15") else _territory_rules().fatigue_departure
	for unit in tonight_party():
		if not unit.is_lord and not kin.has(unit.id):
			fatigue[unit.id] = mini(fatigue.get(unit.id, 0) + amount, 100)


## 뱀파이어 식사 (resources.md 2-3): 영주 3 · 5 · 10 (단계별) · 혈족 5 · 구울 1. 영주가 굶으면 이 밤 최대 HP −15%.
## 혈족 의식의 영주 HP −10%도 이 밤에 붙는다 (thralls.md 3장)
func eat_meal() -> void:
	if territory == null:
		return
	last_meal = territory.castle.vampire_meal(kin.size())
	territory.kin_unfed.assign(kin.slice(int(last_meal.kin_fed)))  # 앞에서부터 먹음 → 못 마신 혈족 (C-015)
	lord_hp_penalty = pending_hp_penalty + territory.lord_meal_result(bool(last_meal.lord_fed))  # 굶주림 단계 (C-032)
	pending_hp_penalty = 0


## 18:00 영지에서 (C-068): 오늘 밤 식사를 자동으로 (나가든 안 나가든). 이미 먹었으면 아무것도 안 함
func dusk_meal() -> void:
	var night: int = next_night_day()
	if meal_night == night:
		return
	eat_meal()
	meal_night = night
	meal_penalty = lord_hp_penalty


## 출발 · 쉬기: 18:00에 먹었으면 그때 정한 HP 감소만 다시 붙이고, 아니면 지금 먹음
func _dinner() -> void:
	if meal_night == current_day():
		lord_hp_penalty = meal_penalty
		return
	eat_meal()
	meal_night = current_day()
	meal_penalty = lord_hp_penalty


## 오늘 해 질 녘에 먹을 피 (화면용)
func meal_cost() -> int:
	return territory.castle.meal_cost(kin.size()) if territory != null else 0


## 지하실이 열릴 때인가 (C-154 · C-188): 2일 06:00부터
func cellar_due() -> bool:
	if territory == null or territory.research.open:
		return false
	return territory.day >= (territory.rules.oath_cellar_day)


## 지하실 「관과 책상」 연출을 보일 때인가: 서장을 따라 할 때만 (옛 저장 · 컷신 없는 테스트 영지는 연출 없이)
func cellar_scene_due() -> bool:
	return cellar_due() and opening != null and not opening.skipped and not field_flags.has(TestPreset.NO_CUTSCENES)


## 열림 사슬 (C-148): 런만 아는 것 (동료 수 · 송곳니 · 서장 단계)을 영지에 넘기고 조건을 다시 봄. 새로 열린 건물 id
func sync_unlocks() -> Array[String]:
	if territory == null:
		return []
	var u: BuildUnlocks = territory.unlocks
	u.counts["companions"] = hunter_list.size()
	if field_flags.has("slain:" + OpeningQuest.FANG_SITE):
		u.note("fang")
	var list: Array[String] = []
	if opening != null and opening.active() and not opening.skipped:  # 서장 안전장치: 지금 단계가 지으라는 건물은 엶
		list.append_array(u.open_for_step(String(opening.current(false).get("id", ""))))
	list.append_array(u.check(territory))
	return list


## 영지에 넘길 감독 상태 (C-099): 동료 id → {star, traits, level, exp, fatigue, injured, loyalty}. 특성은 처음 넘길 때 ★별로 한 번 뽑음
func sync_companions_to_territory() -> void:
	if territory == null:
		return
	var info: Dictionary = {}
	for unit_id: String in companion_roster():
		var unit: UnitData = companion_roster()[unit_id]
		if unit.is_lord:
			continue
		var star: int = maxi(unit.star, 1)
		if not sup_traits.has(unit_id):
			sup_traits[unit_id] = TerritoryLogic.roll_sup_traits(territory.rules, star, rng)
		info[unit_id] = {"star": star, "traits": sup_traits[unit_id].duplicate(), "level": levels.get(unit_id, 1), "exp": int(sup_exp.get(unit_id, 0)),
			"kin": kin.has(unit_id), "fatigue": fatigue.get(unit_id, 0), "injured": injured.has(unit_id), "loyalty": 100 if kin.has(unit_id) else loyalty.get(unit_id, unit.start_loyalty)}
	for unit_id: String in recruited:  # 유닛 데이터가 없는 관리인 (루 · 오스릭, C-099): 이름 · ★은 구출 데이터에서
		var rd: RescueData = RescueLog.rescue_data(unit_id)
		if Units.exists(unit_id) or rd == null or rd.kind != "sup":
			continue
		if not sup_traits.has(unit_id):
			sup_traits[unit_id] = TerritoryLogic.roll_sup_traits(territory.rules, rd.star, rng)
		info[unit_id] = {"name": rd.display_name, "star": rd.star, "traits": sup_traits[unit_id].duplicate(), "level": levels.get(unit_id, 1), "exp": int(sup_exp.get(unit_id, 0)),
			"kin": false, "fatigue": fatigue.get(unit_id, 0), "injured": false, "loyalty": int(loyalty.get(unit_id, 100))}
	for s: Dictionary in sup_list:  # 무작위 감독 ★1~3 (C-099)
		var sid: String = String(s.id)
		info[sid] = {"name": s.name, "star": int(s.star), "fit": Array(s.fit), "traits": Array(s.traits), "level": levels.get(sid, 1), "exp": int(sup_exp.get(sid, 0)),
			"master": String(s.get("master", "")), "effect_kind": RescueLog.rescue_data(String(s.master)).effect_kind if s.has("master") else "", "effect_value": RescueLog.rescue_data(String(s.master)).effect_value if s.has("master") else 0.0,
			"kin": false, "fatigue": fatigue.get(sid, 0), "injured": false, "loyalty": int(loyalty.get(sid, 100))}
	territory.companions = info
	territory.hunter_room_free = hunter_cap()  # 길드가 차 있어도 한 명을 내보내고 받을 수 있음 (C-121) → 길드가 있기만 하면 됨
	territory.hunters = hunter_list
	territory.hunter_injury = injury_days
	territory.book.assign_homes()  # 모험가도 빈 집에 (C-195)
	sync_duties()
	territory.logistics.restore_agents(["c:", "h:"] as Array[String])  # 저장한 동료 · 관리인 자리 (C-242): 목록이 찬 뒤 한 번 (두 번째부터는 남은 것이 없음)


## 영지가 바꾼 동료 상태(피로·충성)를 런으로 다시 가져온다 (낮 진행 뒤, 영지를 떠날 때)
func pull_companions_from_territory() -> void:
	if territory == null:
		return
	for unit_id: String in territory.companions:
		var info: Dictionary = territory.companions[unit_id]
		fatigue[unit_id] = info.get("fatigue", 0)
		loyalty[unit_id] = info.get("loyalty", 50)
		sup_exp[unit_id] = int(info.get("exp", 0))  # 감독 경험 · 레벨 (C-099)
		levels[unit_id] = maxi(int(levels.get(unit_id, 1)), int(info.get("level", 1)))


# ── 장비 (equipment.md) ───────────────────────────────

const SLOT_KEYS: Array[String] = ["weapon", "armor", "accessory"]
## 장신구 효과 글 (C-056, equipment.csv option → 화면)
const TRINKET_TEXT: Dictionary = {"holy_damage_cut_20": "교회 · 은 피해 −20%", "bleed_target_damage_10": "출혈 중인 적에게 피해 +10%", "loot_gold_10": "전투 금화 +10%",
	"card_cd_10": "영주 카드 재사용 −10%", "loan_interest_2": "시간 대출 이자 없음 (핀치)", "bleed_minus_5s": "받는 출혈 −5초", "survive_once": "한 번은 HP 1로 버팀",
	"fire_damage_cut_30": "화염 피해 −30%", "counter_damage_30": "반격 피해 +30%", "drain_plus_15": "영주 흡혈 +15%p", "basic_attack_bleed_50": "기본 공격 출혈 50%",
	"battle_start_def_5_no_counter": "방어력 +5 · 반격 안 함", "kill_haste": "처치하면 다음 행동 0.5초 빨리", "silver_damage_cut_30": "은 피해 −30%",
	"basic_boom_5": "기본 공격 5번마다 적 전체 화염 배율 0.5", "stun_immune": "기절 면역", "fallen_lord_heal_20": "끼운 동료가 쓰러지면 영주 HP 20%",
	"night_atk_10": "공격력 +10%", "max_hp_15": "최대 HP +15%", "def_3": "방어력 +3"}
## 무기군 (equipment.md 2장): 직업 → 무기군. 영주는 근접
const WEAPON_GROUPS: Dictionary = {"warrior": "melee", "berserker": "melee", "assassin": "melee", "beast": "melee",
	"archer": "ranged", "mage": "magic", "healer": "magic", "debuffer": "magic", "buffer": "magic"}


## 데이터 파일을 처음 한 번만 읽고 기억 (C-233). 없는 파일은 null. 모두가 같은 객체를 나눠 쓰므로 고치려면 duplicate() 뒤에
static var _kept: Dictionary = {}


static func kept(path: String) -> Resource:
	if not _kept.has(path):
		_kept[path] = load(path) if ResourceLoader.exists(path) else null
	return _kept[path]


# ── 동료 전용 아이템 (C-264) ───────────────────────────

func _has_named(named: String) -> bool:
	return hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == named)


## 낮 진행 (새벽 설계 다음): 영지 하루 → 집사 보고. 피로는 영지가 바꾼 값을 다시 가져온다
func run_day() -> Array[String]:
	# 새벽에 할 일 보상으로 바뀐 충성만 먼저 받아 둔다 (피로는 런 쪽 값이 최신)
	for unit_id: String in territory.companions:
		loyalty[unit_id] = territory.companions[unit_id].get("loyalty", loyalty.get(unit_id, 50))
	sync_companions_to_territory()
	last_report = territory.advance_day()
	_hunter_daytime(last_report)  # 모험가 치료 · 훈련 · 쉼 (C-099)
	_favor_daily()  # 드워프 호감 (C-099)

	for made: Dictionary in territory.finished_gear:
		gear_rack.add_gear(made.id, made.grade, made.label)
	territory.finished_gear.clear()
	gear_rack.collect_bought_gear()
	_apply_faith_change()
	_take_consumables()
	pull_companions_from_territory()
	day_report = last_report.duplicate()
	return last_report


## 영지가 얻은 소모품(잔해 뒤지기의 회복약·피 주머니 …)은 소지품으로 (resources.md: 소모품은 영지 재료가 아님)
func _take_consumables() -> void:
	for key: String in territory.items.keys():
		var path: String = "res://data/items/%s.tres" % key
		if territory.items[key] > 0 and ResourceLoader.exists(path) and (load(path) as ItemData).kind == ItemData.Kind.CONSUMABLE:
			inventory[key] = inventory.get(key, 0) + territory.items[key]
			territory.items.erase(key)


## 영지 건물 레벨로 켜진 밤 보너스 (day-play.md 3장 기둥 ①)
func night_bonuses() -> Array[String]:
	var list: Array[String] = []
	if territory != null:
		list = territory.night_bonuses()
	for id in night_items:
		if not list.has(id):
			list.append(id)
	return list


## 이 밤에 마신 준비물의 밤 보너스 (C-011): 진한 피 hp_cost_minus_2 · 장미 물약 drain_plus_15
var night_items: Array[String] = []
const NIGHT_ITEMS: Dictionary = {"thick_blood": "hp_cost_minus_2", "rose_potion": "drain_plus_15"}


## 해 질 녘 출발 때 준비물을 하나씩 마심 (밤 준비물 고르기 화면은 M2 — 그때까지는 있으면 자동),
## 혈족 회랑이면 혈족 HP 가득
func _use_night_items() -> void:
	night_items.clear()
	if territory == null:
		return
	for item_id: String in NIGHT_ITEMS:
		if int(territory.items.get(item_id, 0)) > 0:
			territory.items[item_id] = int(territory.items[item_id]) - 1
			if territory.items[item_id] <= 0:
				territory.items.erase(item_id)
			night_items.append(NIGHT_ITEMS[item_id])
	if night_bonuses().has("kin_full_hp"):
		for unit_id: String in kin:
			hp.erase(unit_id)


## 영주가 뒷줄에 서나 (C-125): 고른 자리가 뒷줄이고 레벨이 됨
func lord_back() -> bool:
	return lord_row == "back" and lord_back_open()


func lord_back_open() -> bool:
	return int(levels.get("lord", 1)) >= plan.lord_back_level


## 1막 레벨 상한 (C-203 8-7: 12. 옛 규칙 8)
func level_cap() -> int:
	return DarkBattleLogic.load_rules().level_cap


## 이 캐릭터가 오를 수 있는 최대 레벨: 영주 = 상한, 동료 = 영주 레벨까지 (C-203 8-7)
func level_cap_of(unit_id: String) -> int:
	if unit_id == "lord":
		return level_cap()
	return mini(level_cap(), int(levels.get("lord", 1)))


## 화면용 (런 없이): 지금 규칙의 레벨 상한
static func level_cap_now() -> int:
	return DarkBattleLogic.load_rules().level_cap


# ── 레벨업 스킬 (skill-cards.md 4장, C-047) ───────────

## 경계 강적의 자리 → 그 싸움에서 보고 빼앗는 스킬 (C-320): 검문소 대장 = 돌아보지 마 · 은도끼 수도사단 = 속삭임
const BOSS_SKILLS: Dictionary = {"e_t5": "dh_dread", "s_t5": "dh_whisper"}


# ── 영주 각성 (C-050 · C-201: 지하실 피의 제단에서) ─────────────────────

## 다음 각성에 드는 피 (다 했으면 0)
func awaken_cost() -> int:
	var costs: PackedInt32Array = _territory_rules().awaken_costs
	return costs[awakening] if awakening < costs.size() else 0


## 못 하면 이유 ("" = 가능)
func awaken_block_reason() -> String:
	if territory == null:
		return "영지가 없음"
	if awaken_cost() == 0:
		return "이미 세 번 각성함"
	var altar: int = territory.research.facility_level("altar")  # 제단 레벨만큼만 (C-201). 이미 한 각성은 그대로
	if altar <= awakening:
		return "지하 연구 「%s」 뒤에" % ResearchLogic.facility_data("altar", awakening + 1).display_name
	if territory.blood < awaken_cost():
		return "피 %d 필요 (지금 %d)" % [awaken_cost(), territory.blood]
	return ""


const AWAKEN_TEXT: Array[String] = ["최대 HP +20%", "영주 스킬 칸 +1", "갈증이 더 일찍 (HP 60% · 40% 이하)"]


## 영주 각성: 피를 쓰고 다음 효과. 결과 문장
func awaken() -> String:
	var reason: String = awaken_block_reason()
	if reason != "":
		return reason
	var cost: int = awaken_cost()
	territory.blood -= cost
	awakening += 1
	return "영주 각성 %d: %s (피 −%d)" % [awakening, AWAKEN_TEXT[awakening - 1], cost]


## ── 교단의 진격 (C-050, crusade.md) ──────────────

## 밖에서 오는 것 한 줄 (해 질 녘 · 영주 집 창): 「남작군 — 성까지 6칸 · n일 밤 거점 포위 예고 · ○○ 진격까지 2일」 ("" = 없음)
func threat_text() -> String:
	var parts: PackedStringArray = []
	if baron_front.baron_text() != "":
		parts.append(baron_front.baron_text())
	if not baron_front.siege.is_empty():
		parts.append("%d일 밤 거점 포위 예고" % int(baron_front.siege.day))
	if defense.counter_text() != "" and defense.counter_text() != baron_front.baron_text():
		parts.append(defense.counter_text())
	return " · ".join(parts)


## 각성 ③이면 갈증 구간을 올림 (BattleLogic.thirst_shift)
func awakening_thirst_shift() -> float:
	return _territory_rules().awaken_thirst_shift if awakening >= 3 else 0.0


func _territory_rules() -> TerritoryRules:
	return territory.rules if territory != null else load("res://data/territory/rules.tres")


## 햇빛 피해 (field.md 2장): 영주 최대 HP의 N%씩. 영주가 쓰러지면 false
func apply_sun_damage(hits: int, pct: int) -> bool:
	var lord: UnitData = null
	for unit in tonight_party():
		if unit.is_lord:
			lord = unit.at_level(levels.get(unit.id, 1))
	if lord == null or hits <= 0:
		return true
	hp[lord.id] = carried_hp(lord) - floori(lord.max_hp * pct / 100.0) * hits
	hp[lord.id] = maxi(hp[lord.id], 1)  # 새 이야기 (C-306): 늦으면 다치고 잃을 뿐, 햇빛에 죽지는 않음
	return hp[lord.id] > 0


## 밤 지도 (C-049): 오늘 밤 지역의 지도. 지도 파일이 없으면 null
func night_map_path() -> String:
	return FRONTIER_MAP


## 수도원 부탁의 반지 (C-322): 이긴 다음 새벽 영지에서 고를 일 ({} = 없음)
func ring_quest() -> Dictionary:
	return (load(NightMapLogic.VILLAGES.wraith_abbey) as VillageData).quest if field_flags.has("ring:pending") and territory != null else {}


## 반지를 전한다 · 녹인다 → 기록 한 줄 (한 번만)
func choose_ring(id: String) -> String:
	if ring_quest().is_empty():
		return ""
	var data: VillageData = load(NightMapLogic.VILLAGES.wraith_abbey)
	var c: Dictionary = data.quest_choice(id)
	field_flags.erase("ring:pending")
	field_flags["vq:" + data.id] = id
	field_flags["favor:" + data.id] = clampi(int(field_flags.get("favor:" + data.id, 20)) + int(c.favor), 0, 100)
	var parts: PackedStringArray = ["%s 호감 %+d" % [data.display_name, int(c.favor)]]
	if int(c.get("suspicion", 0)) != 0:
		territory.secret.add(int(c.suspicion), "반지를 전함")
		parts.append("의심 %+d" % int(c.suspicion))
	for key: String in c.get("items", {}):
		territory.items[key] = int(territory.items.get(key, 0)) + int(c.items[key])
		parts.append("%s +%d" % [(load("res://data/items/%s.tres" % key) as ItemData).display_name, int(c.items[key])])
	quests.note_village(data.id, String(c.note))
	return "%s (%s)" % [String(c.text), " · ".join(parts)]


## 출전 위치 후보 (C-117): 성 + 열린 포탈 거점 [{id, name}]
func deploy_options() -> Array[Dictionary]:
	var night := NightMapLogic.new(load(FRONTIER_MAP), null, next_night_day())  # 포위로 닫힌 포탈은 그 밤 기준 (C-119)
	night.flags = field_flags
	var list: Array[Dictionary] = [{"id": "castle", "name": "성"}]
	var road_only: bool = portal_level() < 1  # 새 이야기 (C-320): 성의 포탈을 고쳐야 열린 거점에서 출발
	for at in night.home_targets():
		if road_only and not (field_flags.has("varg_road") and at == BaronPlan.rules().varg_base):  # 바르그가 내려온 길 (C-325): 포탈이 없어도 방앗간 마을에서 출발 (성에서 걸으면 밤이 모자람)
			continue
		if at != "castle":
			var s: Dictionary = night.map.site(at)
			var realm: String = String(s.get("realm", ""))
			list.append({"id": at, "name": "%s%s" % [String(s.name), " (%s)" % String(NightMapData.REALMS[realm].short) if realm != "" else ""]})
	return list


func set_deploy(site_id: String) -> void:
	deploy_site = site_id if deploy_options().any(func(o: Dictionary) -> bool: return o.id == site_id) else "castle"


## 포탈 건물 레벨 (C-112 ④): 0 없음 · 1 불안정한 포탈 · 2 포탈 · 3 밤의 관문 (C-191)
func portal_level() -> int:
	if territory == null:
		return 0
	for b in territory.buildings:
		if String(b.id) == "portal" and int(b.days_left) == 0:
			return int(b.get("level", 1))
	return 0


## 포탈 건물에서 고르는 출전 위치 후보 (screens.md ⑱-2): 갈림길과 같음 (성 + 열린 포탈 거점, C-117)
func portal_options() -> Array[Dictionary]:
	return deploy_options()


## 파티 HP를 최대치의 pct%만큼 회복 (피의 샘 · 야영 · 달빛 제단, C-053)
func heal_party_pct(pct: int) -> void:
	for unit in tonight_party():
		var data: UnitData = unit.at_level(levels.get(unit.id, 1))
		hp[data.id] = mini(carried_hp(data) + ceili(data.max_hp * pct / 100.0), data.max_hp)


## 파티 HP를 최대의 pct%까지 채움 (이미 넘으면 그대로). 서장 숨 고르기 (C-143)
func heal_party_floor_pct(pct: int) -> void:
	for unit in tonight_party():
		var data: UnitData = unit.at_level(levels.get(unit.id, 1))
		hp[data.id] = maxi(carried_hp(data), mini(ceili(data.max_hp * pct / 100.0), data.max_hp))


## 드워프 공물 (C-053 ⑥, 영주 집 창): 금화 50 또는 철 20 → 분노 −15, 하루 1번. 못 하는 이유 ("" = 됨)


## 드워프 호감 보상 (C-099 8장): 60 · 100이 되면 ★5 감독 (그 건물만), 한 번씩
func _favor_rewards(notes: Array[String]) -> void:
	if territory == null or field_flags.has("occupied:dwarf_village"):
		return  # 점령하면 ★5 드워프 감독은 못 얻음 (C-112 ⑤)
	var r: FieldRules = load("res://data/field/rules.tres")
	for step: Dictionary in r.favor_sup_steps:
		var at: int = int(step.at)
		if dwarf_favor >= at and not favor_rewards.has(at):
			favor_rewards.append(at)
			add_supervisor(5, String(step.name), String(step.fit))
			notes.append("드워프 호감 %d: %s ★★★★★가 성에 왔습니다. (%s만 감독)" % [at, String(step.name), TerritoryLogic.building_data(String(step.fit)).display_name])


## 기분 70↑ 드워프 영지민 1명당 하루 호감 +1 (분노 60↑이면 안 오름)
func _favor_daily() -> void:
	if territory == null:
		return
	var r: FieldRules = load("res://data/field/rules.tres")
	var n: int = 0
	for p: Dictionary in territory.book.people:
		if String(p.get("race", "")) == "dwarf" and territory.book.mood(p) >= r.favor_happy_mood:
			n += 1
	dwarf_favor = mini(dwarf_favor + n, 100)


## 새벽 (C-119): 영지 분노 4개 — 이 밤 오른 것을 더하고 안 간 영지는 식음 · 포위 결과 · 결전 패배 · 단계 효과 (60↑ 다음 밤 거점 포위 · 사신, 100 → 2일 뒤 반격)
func _dwarf_dawn(night: NightMapLogic, notes: Array[String]) -> void:
	var r: FieldRules = night.rules
	if not baron_front.siege.is_empty() and int(baron_front.siege.day) == night.day:
		if baron_front.siege.has("baron"):  # 남작군 ⚑가 연 포위 (C-134): 막으면 출발 칸 · 못 막으면 다음 새벽 그대로 1칸
			baron_front.baron_flag["siege"] = "held" if night.siege_result == "held" else "lost"
		if night.siege_result != "held":
			var lost: String = String(baron_front.siege.site)
			field_flags["base_closed:" + lost] = night.day + r.portal_closed_days
			if deploy_site == lost:
				deploy_site = "castle"
			notes.append("%s 거점이 포위됐습니다. 그곳의 포탈이 %d일 동안 닫힙니다." % [String(night.map.site(lost).get("name", "")), r.portal_closed_days])
		baron_front.siege = {}
	dwarf_favor = clampi(dwarf_favor + night.favor_gain, 0, 100)  # 드워프 호감 (C-099)
	if night.favor_quest_done:
		favor_quest_day = night.day
	_favor_rewards(notes)
	var armies: Dictionary = night.map.finale
	if night.finale_result == "lost":  # 결전 패배: 그 영지 분노 100 → 2일 뒤 밤 반격 (지면 1막 끝)
		defense.counter = {"day": night.day + 1 + r.counter_delay_days, "realm": night.finale_realm, "finale": true}  # 새벽에서 세어 2일 뒤 밤 (준비할 낮이 둘)
		notes.append("세바스: %s이 성으로 옵니다. **%d일 뒤 밤**입니다. 그 밤을 못 넘기면… 끝입니다, 아가씨." % [String(armies.get(night.finale_realm, {}).get("army", "그들")), r.counter_delay_days])
	if night.finale_result == "won":  # 결전 승리 = 1막 끝
		act_over = "won:" + night.finale_realm
	_suspicion_warnings(notes)


## 의심 10구간이 그 밤에 거는 것 (C-161): 끄나풀 40↑ · 현상금 사냥꾼 80↑ · 수도원 적 +레벨 70↑ · 종 90↑ · 오늘 늑대 거래
func _night_suspicion(night: NightMapLogic) -> void:
	var v: int = territory.suspicion
	var tr: TerritoryRules = territory.rules
	var fr: FieldRules = night.rules
	var s: NightSuspicion = night.sus
	s.value = v
	s.spy = v >= tr.spy_from
	s.bounty = v >= tr.bounty_from
	s.south_level = fr.south_level if v >= fr.south_level_from else 0
	s.bell = v >= fr.bell_from
	s.wolf = territory.secret.wolf_tonight()
	s.spy_enemy = fr.spy_enemy
	s.bounty_enemy = fr.bounty_enemy
	var band_ev: BandEvents = territory.band_events  # 의심 구간 사건 (C-162): 은 십자가 · 유인 핀 · 순례자 (늦게 나감)
	s.cross = band_ev.tonight_cross()
	s.lure = band_ev.tonight_lure()
	s.lure_group = tr.band_lure_group
	s.lure_steps = tr.band_lure_steps
	var late: int = band_ev.tonight_late()
	if late > 0:
		night.start_clock += late
		night.night_length = maxi(night.night_length - late, fr.min_night_minutes)


## 6일 밤 남작의 덫 결과 (C-137): 치웠으면 새벽 일지, 못 치웠으면 7일 마을 점수 −8 · 의심 +10 (감찰 때)
func _trap_dawn(cleared: bool, notes: Array[String]) -> void:
	if territory == null or territory.audit.trap != "":
		return
	territory.audit.trap = "cleared" if cleared else "missed"
	if cleared:
		notes.append("미라벨의 일기: 「상자 바닥에 케일 성읍 상점 표식. 남작은 생각보다 급한 모양이다.」")
		notes.append("미라벨: 「손님이 오기도 전에 선물부터 보냈네.」")  # C-260


## 거점이 열렸을 때 한 줄: 새 이야기는 성의 포탈 건물이 있어야 거점에서 출발 (C-320). 포탈 없이도 되는 곳 (C-325 방앗간 마을)은 deploy_options를 따름
func _base_start_text(at: String, fallback: String) -> String:
	var base_name: String = String((load(FRONTIER_MAP) as NightMapData).site(at).get("name", fallback))
	return ("성의 포탈을 고치면 %s에서 밤을 시작할 수 있습니다." if portal_level() < 1 and not deploy_options().any(func(o: Dictionary) -> bool: return o.id == at) else "이제 %s에서 밤을 시작할 수 있습니다.") % base_name


## 의심 70 · 90 경고 (C-119): 100이면 다음 날 밤 교단의 진격 — 사실상 끝
func _suspicion_warnings(notes: Array[String]) -> void:
	if territory == null:
		return
	var s: int = territory.suspicion
	if s < 70:
		suspicion_warned = 0
	elif s < 90:
		if suspicion_warned < 70:
			notes.append("세바스: 마을의 눈이 매서워졌습니다 (의심 %d). 100이 되면 교단이 옵니다. 그 밤은… 이기기 어렵습니다." % s)
		suspicion_warned = 70
	elif suspicion_warned < 90:
		suspicion_warned = 90
		notes.append("세바스: **교단이 움직입니다** (의심 %d). 내일 100이 되면 그날 밤 진격입니다. 헌금 · 핑계 · 마녀 재판 · 가짜 뱀파이어 사냥으로 지금 낮추십시오." % s)


## 밤의 특별 전리품 (C-053): 설계도 · 드워프 영지민
func _night_specials(night: NightMapLogic, notes: Array[String]) -> void:
	for sp: Dictionary in night.specials:
		match String(sp.get("type", "")):
			"lost_recruit":  # 길 잃은 사람 (C-099)
				if territory != null:
					_roll_lost_recruit()
			"dwarf_residents":
				if territory != null:
					var before: int = territory.book.people.size()
					territory.book.add_new(int(sp.n), "rescued")
					for i in range(before, territory.book.people.size()):
						territory.book.people[i].race = "dwarf"
					notes.append("드워프 %d명이 영지에 왔습니다. 「여긴 맥주가 없소?」" % int(sp.n))
			"trinket":  # 장신구 (C-056): 보물 · 보스
				var tid: String = String(sp.id) if sp.has("id") else gear_rack.random_trinket(String(sp.get("source", "")))
				if tid != "":
					notes.append(gear_rack.add_trinket(tid))
			"exclusive":  # 동료 전용 아이템의 핵심 재료 (C-264)
				if gear_rack.give_exclusive_core(String(sp.id)):
					var ex: ExclusiveData = ExclusiveData.of_owner(String(sp.id))
					notes.append("%s 얻었습니다. 대장간에서 %s의 「%s」%s 만들 수 있습니다." % [BattleTypes.josa("「%s」" % ex.core, "을", "를"), ex.owner_name, ex.display_name, BattleTypes.josa(ex.display_name, "을", "를").trim_prefix(ex.display_name)])
			"artisan":  # 장인 (C-054): 지하 감옥에 「?」 손님
				if territory != null:
					notes.append(territory.castle.add_artisan_prisoner(String(sp.kind)))
			"blueprint":
				if territory != null:
					var got: String = territory.grant_blueprint(rng, String(sp.get("id", "")))
					notes.append("설계도를 얻었습니다: %s" % (TerritoryLogic.building_data(got).display_name + territory.last_blueprint_bonus if got != "" else "(더 얻을 설계도 없음 — 금화 50으로)"))  # + 재료 (C-173)
					if got == "":
						territory.gold += 50


## 오늘 밤 지도를 새로 만듦: 첫 밤은 해 질 녘에서 first_night_late_minutes 뒤 (3일 22:00), 핀 놓기까지
func make_night_map() -> NightMapLogic:
	thirst_gauge = 0.0  # 갈증 게이지는 밤마다 새로 (C-128)
	night_exp = 0  # 대련장 (C-122): 이 밤에 받는 경험을 새로 셈
	var rules: FieldRules = load("res://data/field/rules.tres")
	var day: int = current_day()
	var start: int = rules.night_start + plan.first_night_late_minutes if night_index == 0 and plan.first_night_late_minutes > 0 else -1
	if depart_clock >= 0:  # 갈림길로 나간 시각부터 (C-068)
		start = depart_clock
		depart_clock = -1
	var night := NightMapLogic.new(load(night_map_path()), rules, day, start)
	night.rng.seed = rng.randi()
	night.tutorial_step = tutorial_step()
	night.party_ids = tonight_party_ids()
	night.party_level = party_level()
	night.party_power = party_power()
	night.party_weakest = party_weakest()
	night.flags = field_flags.duplicate()
	var start_site: String = portal_pick if portal_pick != "" else deploy_site  # 출전 위치 (C-117): 성 또는 열린 포탈 거점 (이동 0분 · 전투 없음)
	if night.home_targets().has(start_site):
		night.home_site = start_site
	night.site = night.home_site
	portal_pick = ""
	night.set_portal_level(portal_level())  # 포탈 건물 (C-171): 밤 도중 열린 거점끼리 건너가기
	night.blood_pool = territory.blood if territory != null else blood
	if territory != null:  # 숨은 자리 여는 값 (C-176): 마석 등불 · 강철
		night.stock_have = {"mana_lantern": int(territory.items.get("mana_lantern", 0)), "steel": territory.amount_of("steel")}
	if territory != null and territory.castle.dwarf_returned > 0:  # 드워프 포로 돌려보내기 −20씩 (C-053 ⑥)
		dwarf_favor = mini(dwarf_favor + territory.castle.dwarf_returned * night.rules.favor_prisoner, 100)
		territory.castle.dwarf_returned = 0
	night.trap_night = territory != null and territory.audit.trap == "" and night.day == territory.rules.audit_trap_day  # 남작의 덫 (C-137)
	night.west_only = opening.west_phase()  # 서장 (C-139 · C-143): 송곳니를 잡을 때까지 서 줄기 1~5칸 한 줄 (C-146), 분노 · ⚑ 멈춤
	night.bram_id = opening.bram_id()
	_open_pack(night, true)
	night.side_state = quests.night_state() if territory != null else {}  # 서브 퀘스트 (C-141)
	night.baron = baron_front.baron_flag.duplicate()
	night.dwarf_favor = dwarf_favor
	night.favor_quest_open = dwarf_favor >= night.rules.favor_quest_from and favor_quest_day < 0  # 드워프 의뢰는 한 번 (C-141)
	if territory != null and day >= territory.rules.dark_from_day and night.home_site == "castle" and territory.dark_merchant.cart_due(day, true, rng.randf()):  # 어둠의 상인 (C-099, 8일 전엔 주사위도 안 굴림)
		territory.dark_merchant.contract_open = rescue_log.recruit_stage() >= 3  # 명인 계약서는 문지기를 잡은 뒤 (C-123)
		territory.dark_merchant.fill(day, rng)
		night.cart = true
	if territory != null:
		night.artisans_owned = territory.artisan_kinds()
		night.blueprints_owned = territory.blueprints.duplicate()
		night.wagon = territory.count_built("stable") > 0  # 마구간 → 마차 두 칸 이동 (C-112 ③)
		night.wagon_cut = territory.level_bonus("stable")  # 레벨마다 마차가 빨라짐 (C-191)
		if territory.count_built("bat_nest") > 0:  # 박쥐 둥지 (설계도, C-054): 박쥐 정찰 +1 · 피 냄새 피 0
			night.scout_left += 1 + roundi(territory.level_bonus("bat_nest"))
			night.scent_blood_free = true
	if not baron_front.siege.is_empty() and int(baron_front.siege.day) == day:
		night.siege_site = String(baron_front.siege.site)
	night.witch = witch
	night.stage = territory.stage if territory != null else 1
	night.traveler_cut = territory.research.effect("traveler_cut") if territory != null else 0  # 소각로 (C-201)
	if territory != null and territory.special_on("hunting_lodge", "hunter"):  # 리라 감독: 다음 밤 사냥 핀 +1 (C-052)
		night.extra_battle_pins = 1
	if territory != null:  # 의심 단계 · 가짜 뱀파이어 사냥 (C-057)
		night.suspicion_stage = territory.secret.stage()
		night.fake_hunt_allowed = territory.secret.fake_hunt_open()
		_night_suspicion(night)
	_apply_night_edicts(night)
	night.rescue_pins = rescue_log.rescue_pins(day)  # ★4 기한 구출 (C-099)
	night.story_pins = stories.night_pins()  # 사연 자리 (C-203 4-3): 낮 준비를 끝냈고 그 동료가 파티에 있을 때
	var points: Dictionary = rescue_log.recruit_points()
	night.recruit_points = points
	night.place_pins()
	night.place_oath_rescues(rescue_log._rescue_pin_info(rescue_log._open_rescues(night.day)))
	night.place_prep()
	night.place_jonas()
	night.place_lanes()
	return night




## 새 이야기: 1일 밤 귀환을 끝낸 뒤의 밤이면 길목에 브람 구출을 엶 (식당 · 창고 준비와 상관없음 — 송곳니 굴만 준비를 봄)
## keep = 진짜 밤 (런에도 남겨 서장 줄이 그 밤의 출발 · 구출 단계로 넘어감), false = 낮에 보는 지도 (런은 안 바뀜)
func _open_pack(night: NightMapLogic, keep: bool) -> void:
	if opening.active() and opening.done.has(OpeningQuest.RETURN_STEPS[0]):
		night.flags[NightMapLogic.PACK_OPEN_FLAG] = true
		if keep:
			field_flags[NightMapLogic.PACK_OPEN_FLAG] = true


## 첫 밤을 다녀왔나 (C-222): 그 전엔 낮에 지도 버튼 · M이 없음
func day_map_open() -> bool:
	return territory != null and (territory.unlocks.events.has("night_return") or not opening.west_phase())


## 낮에 보는 지도 (C-222): 오늘 밤 나갈 땅을 보기만. make_night_map과 달리 런 · 영지를 아무것도 바꾸지 않음 (주사위도 안 굴림)
func day_map() -> NightMapLogic:
	var rules: FieldRules = load("res://data/field/rules.tres")
	var night := NightMapLogic.new(load(night_map_path()), rules, next_night_day())
	night.party_ids.assign(next_party().map(func(u: UnitData) -> String: return u.id))
	night.party_level = party_level()
	night.party_power = _power_of(next_party(), false)
	night.party_weakest = _weakest_of(next_party(), false)
	night.flags = field_flags.duplicate()
	if night.home_targets().has(deploy_site):  # 출전 위치 (C-117)
		night.home_site = deploy_site
	night.site = night.home_site
	night.west_only = opening.west_phase()
	night.bram_id = opening.bram_id()
	_open_pack(night, false)
	night.baron = baron_front.baron_flag.duplicate()
	night.no_fog = spoils.has_edict("shadow_lord")
	if territory != null:
		night.stage = territory.stage
		night.wagon = territory.count_built("stable") > 0
		night.wagon_cut = territory.level_bonus("stable")
		night.sus.value = territory.suspicion
		night.stock_have = {"mana_lantern": int(territory.items.get("mana_lantern", 0)), "steel": territory.amount_of("steel")}  # 숨은 자리 여는 값 (C-318: 열린 숨은 자리 표시)
	night.place_known_pins()
	night.place_oath_rescues(rescue_log._rescue_pin_info(rescue_log.oath_rescues(night.day)))
	night.place_prep()
	return night


## 칙령이 밤 지도에 거는 것 (C-055): 박쥐 떼 · 밤의 지도책 · 피 냄새 맡는 개 · 새벽 지각생 · 그림자 군주 · 관 밖의 새벽 · 그림자 4장 · 야간 행군령
func _apply_night_edicts(night: NightMapLogic) -> void:
	_reset_night_edicts()
	night.scout_left += roundi(spoils.edict_value("bat_swarm"))
	night.move_mult -= spoils.edict_value("night_atlas") / 100.0
	if spoils.has_edict("blood_hound"):
		night.scent_free = true
		night.scent_blood_pct = spoils.edict_value("blood_hound")
	night.sun_grace = roundi(spoils.edict_value("late_return"))
	night.no_fog = spoils.has_edict("shadow_lord")
	var extra: int = roundi(spoils.edict_value("shadow_lord") + spoils.edict_value("outside_dawn")) + decree_night_minutes
	if spoils.edict_tag_level("shadow") >= 4:
		extra += 60
	night.night_length += extra
	decree_night_minutes = 0


## 밤 지도에서 성으로 돌아와 밤 끝 (field.md 2장): 06:00 이후면 자원 · 재료 30% 손실. 다음 날 의심 · 새벽 한 줄 · 포로 · 충성
func end_night_map(night: NightMapLogic) -> Dictionary:
	if territory != null:
		territory.unlocks.note("night_return")  # 첫 밤 귀환 → 사냥 건물이 열림 (C-148)
	var lost_ratio: float = night.dawn_loss()
	var gained: Dictionary = {}
	var before_loss: Dictionary = {}  # 귀환 정산 그림 칸: 새벽 손실 전 수 (빨갛게 줄어드는 연출, C-094)
	spoils.edict_set.grow("night_atlas", night.revealed)  # 칙령 「밤의 지도책」
	if night.blood_spent != 0:  # 지도 능력 · 제단에 쓴 영지 피 (C-053). 번 피보다 먼저 빼야 상한에서 덜 잘림
		if territory != null:
			territory.blood = maxi(territory.blood - night.blood_spent, 0)
		else:
			blood = maxi(blood - night.blood_spent, 0)
	for key: String in night.loot:
		var amount: int = night.loot[key]
		var full: int = amount
		if key != "exp" and key != "residents" and amount > 0:
			amount -= floori(amount * lost_ratio)
		if amount > 0 and SUPPLY_KEYS.has(key) and spoils.has_edict("supply_line"):  # 칙령 「보급선」: 자원 +30%
			amount = roundi(amount * (1.0 + spoils.edict_value("supply_line") / 100.0))
			full = roundi(full * (1.0 + spoils.edict_value("supply_line") / 100.0))
		if full > amount:
			before_loss[key] = full
		gained[key] = amount
		if key == "blood" and amount < 0:  # 이벤트로 쓴 피 (매혹으로 돌려보내기 등)
			if territory != null:
				territory.blood = maxi(territory.blood + amount, 0)
			else:
				blood = maxi(blood + amount, 0)
			continue
		if territory != null and _deposit(key, amount):
			continue
		match key:
			"blood":
				blood += amount
			"gold":
				gold += amount
			"exp":
				for unit in tonight_party():
					exp[unit.id] = exp.get(unit.id, 0) + amount
			_:
				var path: String = "res://data/items/%s.tres" % key
				if ResourceLoader.exists(path) and (load(path) as ItemData).kind == ItemData.Kind.CONSUMABLE:
					inventory[key] = inventory.get(key, 0) + amount
				else:
					stock[key] = stock.get(key, 0) + amount
	var expanded: bool = baron_front._night_expanded(night)  # 남작군 ⚑ (C-134): 깃발을 합치기 전에 새로 한 일을 셈
	spoils._spoils_night_marks(night)  # 금색 보장 · 두 번 고르기 (C-129): 깃발을 합치기 전에 새로 생긴 것을 셈
	for flag: String in night.flags:
		field_flags[flag] = night.flags[flag]  # "looted:<자리>"는 날짜 (C-053)
	if territory != null and night.map.sites_by_role("base").any(func(at: String) -> bool: return night.base_open(at)):
		territory.offer_portal()  # C-320
	count_strong_kills()
	captives.append_array(night.captives)
	spoils.night_wins = night.wins
	if territory != null:  # 숨은 자리에 쓴 등불 · 강철 (C-176)
		for key: String in night.stock_spent:
			if key == "mana_lantern":
				territory.items[key] = maxi(int(territory.items.get(key, 0)) - int(night.stock_spent[key]), 0)
			else:
				territory.pay({key: int(night.stock_spent[key])})
	if carried_tonight:  # 지닌 피 (C-203 2-3): 남은 것은 창고로 · 쫓겨 돌아오면 전부 잃음 (영주 HP가 0이었으면 1로, C-204)
		var had: int = carried_blood
		var back: int = _return_carry(night.routed)
		if night.routed:
			if had > 0:
				night.notes.append("쫓겨 돌아오느라 지닌 피 %d을 잃었습니다." % had)
			hp["lord"] = maxi(int(hp.get("lord", 1)), 1)
		elif back > 0:
			night.notes.append("남은 지닌 피 %d은 창고로 돌려놓았습니다." % back)
	if night.fake_hunt_done and territory != null:  # 가짜 뱀파이어 사냥 → 내일 새벽 의심 − (C-057)
		territory.secret.fake_hunt()
	if night.suspicion > 0:  # 칙령 「조용한 손」 · 그림자 태그 6장: 밤에 오른 의심을 줄임
		night.suspicion = roundi(night.suspicion * maxf(1.0 - spoils.edict_value("quiet_hand") / 100.0, 0.0) * (plan.edict_shadow6_night if spoils.edict_tag_level("shadow") >= 6 else 1.0))
	if night.suspicion > 0 and territory != null:
		territory.secret.add(night.suspicion, "밤 (나그네 · 사냥)")
	if night.suspicion_cut > 0 and territory != null:  # 망령의 종 (C-112 ⑥)
		territory.secret.add(-night.suspicion_cut, "밤의 마을 일")
	var sus_notes: Array[String] = []
	if territory != null:  # 끄나풀 · 현상금 사냥꾼을 잡음 (C-161)
		territory.secret.night_catches(night.sus.spies_caught, night.sus.hunters_caught, sus_notes)
		if night.sus.lure:  # 유인한 현상금 사냥꾼 (C-162): 이기면 의심 − · 조각 / 아니면 의심 +
			territory.band_events.night_lure(night.sus.lure_won, sus_notes)
	if night.loyalty_change != 0:
		for unit_id in night.party_ids:
			if unit_id != "lord":
				loyalty[unit_id] = clampi(int(loyalty.get(unit_id, 50)) + night.loyalty_change, 0, 100)
		sync_companions_to_territory()
	var notes: Array[String] = night.notes.duplicate()
	notes.append_array(sus_notes)
	_wound_dawn(notes)
	_night_specials(night, notes)
	if night.drank_traveler and recruited.has(NightMapLogic.MARTHA):  # C-132: 마르타는 아무 말 없이
		notes.append("마르타가 말없이 국 한 그릇을 더 떠 두었다.")
	_take_arrivals(notes)  # 길 잃은 사람 · 낮에 설득한 포로 → 새벽에 성으로 (C-099)
	_count_sites(night)
	if night.cart_visited and territory != null:  # 어둠의 상인: 들른 뒤 2밤은 안 옴
		territory.dark_merchant.last_visit_day = night.day
	_dwarf_dawn(night, notes)
	_village_tribute(notes)  # 점령한 마을 공물 (C-112 ⑤)
	_glutton_meal(notes)  # 먹보 동료 (C-121)
	if territory != null:  # 의뢰 게시판: 처치 · 구출 진행 · 지킬 조건 (C-114)
		notes.append_array(territory.quest_board.on_night(night.quest_kills, night.quest_humans, night.quest_church, night.quest_rescued, night.quest_missed_lost()))
		rescue_log._recruit_dawn(notes)  # 영입 쪽지: 끝낸 사람이 아침에 합류 (C-123)
		_story_dawn(notes)
	if (night.main_lost and rescue_log.story_fight_left(night.day)) or rescue_log._opening_behind(night.day):  # C-325
		rescue_log._delay_story(night.day + 1)
		notes.append("세바스: 「서두르실 것 없습니다, 아가씨. 하루 늦춰 다시 가시지요. 다음 일도 그만큼 기다려 줄 겁니다.」 (이야기 날짜가 하루 밀림)")
	rescue_log._rescue_dawn(night.day + 1, notes)
	if bool(defense.hunters.get("skipped", false)) and territory != null:  # 군대가 오는 밤에 사냥을 나감 → 무방비 = 0웨이브 결과 (C-050 · C-119)
		if defense.hunters.has("counter"):
			notes.append("아가씨가 사냥을 나간 사이 군대가 영주 집 앞에 왔습니다.")
			notes.append_array(defense._finish_counter(0, {}))
		else:
			var res: Dictionary = HuntersLogic.apply_result(territory, 0, {})
			pending_hp_penalty += int(res.lord_hp_penalty)
			notes.append("아가씨가 사냥을 나간 사이 교단이 영주 집 앞에 왔습니다.")
			notes.append_array(res.lines)
			if act_over == "":
				act_over = "exposed"
		defense.hunters = {}
	baron_front._baron_dawn(night.day + 1, expanded, notes, night.baron_pushed, night.finale_result == "lost")  # 남작군 ⚑ (C-134): 반격 결과 (사냥을 나간 밤) 뒤에
	rescue_log._rescue_rumors(night.day + 1, notes)  # 깃발이 옮겨 간 뒤 (C-292)
	if territory != null:  # 큰길 봉쇄 (C-138): ⚑를 봤나 · 밀어냈거나 검문소 대장을 쓰러뜨리면 다음 날 임시 장날
		territory.reasons.baron_seen = territory.reasons.baron_seen or not baron_front.baron_flag.is_empty()
		if night.baron_pushed or night.checkpoint_slain:
			var road: String = territory.reasons.open_road(night.day + 1)
			if road != "":
				notes.append(road)
	if night.trap_night:  # 남작의 덫 (C-137)
		_trap_dawn(night.trap_cleared, notes)
	if night.suspicion > 0:
		notes.append("어젯밤 일로 영지에 수군거림이 돕니다. (%s +%d)" % [territory.secret.gauge_name() if territory != null else "의심", night.suspicion])
	night_done = true
	rescue_log.rescued_tonight.clear()
	spoils.picks_left = spoils._picks_for_night(spoils.gatekeeper_tonight != "")
	if opening.active():  # 서장 (C-139 · C-143): 송곳니를 잡은 밤은 첫 전리품 (칙령 3장), 아니면 자원 정산만
		var fang: bool = night.flags.has("slain:" + OpeningQuest.FANG_SITE) and not opening.done.has("p_spoils")
		if fang or not opening.done.has("p_spoils"):  # 첫 전리품을 고른 뒤 (3일 밤부터, 농장 · 길드는 4일)는 보통 밤처럼
			spoils.picks_left = 1 if fang else 0
		spoils.opening_spoils = fang
		for s: Dictionary in opening.tick({"returned": true, "night": night}):
			notes.append("★ 서장 %d/%d 완료 · %s%s" % [opening.number(String(s.id)), OpeningQuest.steps().size(), String(s.title), " (%s)" % String(s.reward_text) if String(s.reward_text) != "" else ""])
		notes.append_array(opening.take_messages())
	if territory != null:  # 퀘스트 (C-141): 이 밤의 단계 · 끝 · 보상 (퀘스트 전리품 · 「찾아온 사람들」은 귀환 화면이)
		quests.update(notes, true)
	last_night = {"rested": false, "gained": gained.duplicate(), "before_loss": before_loss, "dawn_loss": lost_ratio > 0.0, "prisoners": _jail_captives(), "notes": notes, "joined": [], "night_work": _night_work()}
	dawn_pending = true
	return gained


## 먹보 동료 (C-121): 하루에 음식 1인분을 더 먹음. 없으면 피로 +
func _glutton_meal(notes: Array) -> void:
	if territory == null:
		return
	var r: TerritoryRules = _territory_rules()
	for h: Dictionary in hunter_list:
		if not Array(h.traits).has("h_glutton"):
			continue
		if territory.food >= r.hunter_glutton_food:
			territory.food -= r.hunter_glutton_food
		else:
			fatigue[String(h.id)] = mini(int(fatigue.get(String(h.id), 0)) + r.hunter_glutton_fatigue, 100)
			notes.append("%s (먹보): 먹을 게 모자라 기운이 없습니다. (피로 +%d)" % [String(h.name), r.hunter_glutton_fatigue])


## 쉰 밤 (C-068: 갈림길로 나가지 않고 새벽이 됨, day-cycle.md 1장): 밤을 건너뛰고 바로 새벽 설계로. 피로 0 (HP는 다음 밤 출발 때 가득).
## 하루는 지나고, 귀환 보상은 없음 (rewards.md)
func rest_night() -> void:
	night_exp = 0  # 아무도 안 나감 → 대련 경험 없음 (C-122)
	if not rested_days.has(current_day()):
		rested_days.append(current_day())
	_dinner()
	_apply_duties()
	for unit_id: String in roster().keys() + companion_roster().keys():
		if unit_id != "lord":
			fatigue[unit_id] = 0
	wounds.clear()  # 하룻밤 푹 쉼 (C-263)
	start_hp.clear()
	injured.clear()
	_carry_injuries()
	night_done = true
	departed = true
	spoils.picks_left = 0
	var notes: Array[String] = []
	if rescue_log._opening_behind(current_day()):
		rescue_log._delay_story(current_day() + 1)
	baron_front._baron_dawn(current_day() + 1, false, notes)  # 쉰 밤 = 넓힌 일 없음 (C-134)
	if territory != null and not baron_front.baron_flag.is_empty():  # C-138
		territory.reasons.baron_seen = true
	if territory != null and territory.audit.trap == "" and current_day() == territory.rules.audit_trap_day:  # 6일 밤을 쉼 = 상자를 못 치움 (C-137)
		_trap_dawn(false, notes)
	rescue_log._recruit_dawn(notes)  # 영입 쪽지 (C-123): 쉰 밤에도 아침 합류
	_story_dawn(notes)
	rescue_log._open_rescues(current_day())
	rescue_log._rescue_dawn(current_day() + 1, notes)
	rescue_log._rescue_rumors(current_day() + 1, notes)
	if territory != null:
		quests.update(notes, true)  # 퀘스트 (C-141)
	last_night = {"rested": true, "gained": {}, "dawn_loss": false, "joined": [] as Array[String], "night_work": _night_work(), "notes": notes}
	dawn_pending = true


# ── 성의 일 (dungeon.md · thralls.md) ─────────────────

## 이번 밤에 잡은 포로를 지하 감옥으로 (꽉 차면 그 자리에서 피를 마심). 보고 문장
func _jail_captives() -> Array[String]:
	var lines: Array[String] = []
	if territory == null:
		return lines
	for enemy_id in captives:
		lines.append(territory.castle.add_prisoner(enemy_id))
	captives.clear()
	return lines


## 처형 등으로 바뀐 신앙형 동료 충성 (dungeon.md 3장)
func _apply_faith_change() -> void:
	var change: int = territory.castle.faith_loyalty_change
	territory.castle.faith_loyalty_change = 0
	if change == 0:
		return
	for unit_id: String in companion_roster():
		var unit: UnitData = companion_roster()[unit_id]
		if unit.loyalty_type == "faith" and not kin.has(unit_id):
			loyalty[unit_id] = clampi(loyalty.get(unit_id, unit.start_loyalty) + change, 0, 100)


## 혈족으로 만들 수 없는 이유 ("" = 가능). forced = 충성 70 미만을 억지로 (피 150, 신앙형은 불가)
func kin_block_reason(unit_id: String, forced: bool = false) -> String:
	if territory == null:
		return "영지가 없음"
	var rules: TerritoryRules = territory.rules
	var castle: CastleLogic = territory.castle
	var unit: UnitData = roster().get(unit_id)
	if unit == null or unit.is_lord:
		return "동료가 아님"
	if not castle.is_oath_day():
		return "서약의 밤 새벽에만"
	if castle.oath_day == territory.day and castle.oath_kind != "":
		return "이번 서약 의식은 이미 함"
	if kin.has(unit_id):
		return "이미 혈족"
	if kin.size() >= territory.stage + territory.kin_cap_bonus():
		return "혈족은 영지 단계만큼 (%d명%s)" % [territory.stage + territory.kin_cap_bonus(), ", 관 안치소 +1" if territory.kin_cap_bonus() > 0 else ""]
	var loyal: bool = loyalty.get(unit_id, unit.start_loyalty) >= rules.kin_loyalty
	if not loyal and not forced:
		return "충성 %d 필요 (억지로 하면 피 %d)" % [rules.kin_loyalty, rules.kin_forced_cost]
	if not loyal and unit.loyalty_type == "faith":
		return "신앙형은 억지로 못 함"
	var cost: int = rules.kin_cost if loyal else rules.kin_forced_cost
	if territory.blood < cost:
		return "피 %d 필요" % cost
	return ""


## 피의 서약: 동료를 혈족으로 (thralls.md 2·3장). 결과 문장
func make_kin(unit_id: String, forced: bool = false) -> String:
	var reason: String = kin_block_reason(unit_id, forced)
	if reason != "":
		return reason
	var rules: TerritoryRules = territory.rules
	var unit: UnitData = roster()[unit_id]
	var loyal: bool = loyalty.get(unit_id, unit.start_loyalty) >= rules.kin_loyalty
	territory.blood -= rules.kin_cost if loyal else rules.kin_forced_cost
	kin.append(unit_id)
	loyalty[unit_id] = 100
	pending_hp_penalty += rules.kin_hp_pct
	territory.castle.record_kin()
	if not loyal:
		territory.add_scale(-rules.scale_kin_forced, "억지 혈족")
	# 다른 동료 반응: 인간 동료 −5, 신앙형 −15, 두려움형 +5
	for other_id: String in companion_roster():
		var other: UnitData = companion_roster()[other_id]
		if other.is_lord or other_id == unit_id or kin.has(other_id):
			continue
		var change: int = -5
		match other.loyalty_type:
			"faith":
				change = -15
			"fear":
				change = 5
		loyalty[other_id] = clampi(loyalty.get(other_id, other.start_loyalty) + change, 0, 100)
	sync_companions_to_territory()
	var text: String = "%s 영주님의 피를 나눠 받아 혈족이 되었습니다.%s (영주 최대 HP −%d%%, 다음 밤)" % [BattleTypes.josa(String(unit.display_name), "이", "가"), " 억지로." if not loyal else "", rules.kin_hp_pct]
	territory.castle.lines.append("피의 서약: " + text)
	return text


# ── 귀환 보상: 밤의 전리품 · 칙령 (rewards.md · cards.md, C-055) ─────────

func _add_gold(amount: int) -> void:
	if territory != null:
		territory.gold += amount
	else:
		gold += amount


func _take_blood(amount: int) -> bool:
	var have: int = territory.blood if territory != null else blood
	if have < amount:
		return false
	if territory != null:
		territory.blood -= amount
	else:
		blood -= amount
	return true


func _give_blood(amount: int) -> void:
	if territory != null:
		territory.blood = mini(territory.blood + amount, territory.blood_cap())
	else:
		blood += amount


# ── 스킬 배우기 ──────────────────────────────────────

func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ── 카드 목록 ─────────────────────────────────────────

const EDICT_DIR: String = "res://data/cards/"
## 칙령 「보급선」이 늘리는 밤 전리품 자원
const SUPPLY_KEYS: Array[String] = ["gold", "wood", "stone", "steel", "food", "plank", "brick"]


static func load_card(card_id: String) -> SkillData:
	return kept(SKILL_DIR + card_id + ".tres")


# ── 저장 (JSON으로 바꿀 수 있는 사전) ──────────────────

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "night_index": night_index, "oath_story": true, "lord_bonus_hp": lord_bonus_hp, "hp": hp.duplicate(), "injured": injured.duplicate(),
		"menu_seen": menu_seen.duplicate(true), "blood": blood, "gold": gold, "inventory": inventory.duplicate(), "stock": stock.duplicate(),
		"collected_once": collected_once.duplicate(), "field_flags": field_flags.duplicate(), "fatigue": fatigue.duplicate(), "loyalty": loyalty.duplicate(),
		"stances": stances.duplicate(), "sup_traits": sup_traits.duplicate(true), "sup_exp": sup_exp.duplicate(), "stories": stories.to_dict(),
		"injury_eased": injury_eased.duplicate(), "wounds": wounds.duplicate(), "start_hp": start_hp.duplicate(), "hunter_list": hunter_list.duplicate(true),
		"party_pick": party_pick.duplicate(), "party_out": party_out.duplicate(), "party_slots_known": party_slots_known, "duty_applied": duty_applied,
		"party_bram_set": party_bram_set, "hunter_waiting": hunter_waiting.duplicate(true), "night_exp": night_exp, "hunter_seq": hunter_seq,
		"injury_days": injury_days.duplicate(), "sup_list": sup_list.duplicate(true), "sup_seq": sup_seq, "site_wins": site_wins.duplicate(),
		"site_visits": site_visits.duplicate(), "prologue": prologue, "quiet_day": quiet_day, "carried_blood": carried_blood, "carried_taken": carried_taken,
		"carry_pick": carry_pick, "carried_tonight": carried_tonight, "last_night": last_night.duplicate(true), "day_report": day_report.duplicate(),
		"dawn_pending": dawn_pending, "day_view": day_view.duplicate(true), "reward_pending": reward_pending, "region": region, "deploy_site": deploy_site,
		"lord_row": lord_row, "thirst_gauge": thirst_gauge, "portal_pick": portal_pick, "act_over": act_over, "suspicion_warned": suspicion_warned, "dwarf_favor": dwarf_favor,
		"favor_quest_day": favor_quest_day, "favor_rewards": favor_rewards.duplicate(), "opening": opening.to_dict(), "quests": quests.to_dict(), "night_done": night_done,
		"departed": departed, "kin": kin.duplicate(), "recruited": recruited.duplicate(), "captives": captives.duplicate(), "lord_hp_penalty": lord_hp_penalty,
		"pending_hp_penalty": pending_hp_penalty, "meal_night": meal_night, "meal_penalty": meal_penalty, "depart_clock": depart_clock, "last_meal": last_meal.duplicate(),
		"night_items": night_items.duplicate(), "witch": witch.to_dict(), "territory": territory.to_dict() if territory != null else {}, "exp": exp.duplicate(),
		"levels": levels.duplicate(), "seen_levels": seen_levels.duplicate(), "awakening": awakening, "rested_days": rested_days.duplicate(), "coffin_spent": coffin_spent,
		"prayer_spent": prayer_spent, "battles_tonight": battles_tonight, "decree_night_minutes": decree_night_minutes, "spoils": spoils.to_dict(),
		"rescue_log": rescue_log.to_dict(), "baron_front": baron_front.to_dict(), "defense": defense.to_dict(), "gear_rack": gear_rack.to_dict(),
		"training": training.to_dict(),
	}


static func from_dict(p_plan: RunPlan, d: Dictionary) -> RunState:
	var run := RunState.new(p_plan)
	# 나눠 맡은 저장. 나누기 전의 저장은 같은 열쇠가 맨 위에 있음
	run.spoils.load_dict(d.get("spoils", d))
	run.rescue_log.load_dict(d.get("rescue_log", d))
	run.baron_front.load_dict(d.get("baron_front", d))
	run.defense.load_dict(d.get("defense", d))
	run.gear_rack.load_dict(d.get("gear_rack", d))
	run.training.load_dict(d.get("training", d))
	run.night_index = int(d.get("night_index", 0))
	run.blood = int(d.get("blood", 0))
	run.gold = int(d.get("gold", 0))
	for key: String in d.get("inventory", {}):
		run.inventory[key] = int(d.inventory[key])
	for key: String in d.get("stock", {}):
		run.stock[key] = int(d.stock[key])
	for key: String in d.get("collected_once", {}):
		run.collected_once[key] = true
	for key: String in d.get("field_flags", {}):
		var v: Variant = d.field_flags[key]
		run.field_flags[key] = int(v) if v is float else v  # "looted:<자리>"는 날짜
	for key: String in d.get("fatigue", {}):
		run.fatigue[key] = int(d.fatigue[key])
	for key: String in d.get("stances", {}):
		run.stances[key] = int(d.stances[key])
	for h in d.get("hunter_list", []):
		var entry: Dictionary = h
		entry.traits = Array(entry.get("traits", []))
		for key in ["home", "home_pref", "post"]:
			entry[key] = int(entry.get(key, 0))
		run.hunter_list.append(entry)
	for w: Dictionary in d.get("hunter_waiting", []):
		run.hunter_waiting.append({"star": int(w.star), "job": String(w.job), "name": String(w.name), "named": String(w.get("named", "")), "why": String(w.get("why", "")), "traits": Array(w.get("traits", []))})
	run.hunter_seq = int(d.get("hunter_seq", 1))
	run.duty_applied = bool(d.get("duty_applied", false))
	run.night_exp = int(d.get("night_exp", 0))
	for s in d.get("sup_list", []):
		var sup: Dictionary = s
		sup.fit = Array(sup.get("fit", []))
		sup.traits = Array(sup.get("traits", []))
		run.sup_list.append(sup)
	run.sup_seq = int(d.get("sup_seq", 1))
	for key: String in ["site_wins", "site_visits"]:
		var src: Dictionary = d.get(key, {})
		var dst: Dictionary = run.get(key)
		for k: String in src:
			dst[k] = int(src[k])
	for key: String in d.get("injury_days", {}):
		run.injury_days[key] = int(d.injury_days[key])
	run._refresh_hunter_units()
	for key: String in d.get("sup_traits", {}):
		run.sup_traits[key] = Array(d.sup_traits[key])
	for key: String in d.get("sup_exp", {}):
		run.sup_exp[key] = int(d.sup_exp[key])
	for key: String in d.get("loyalty", {}):
		run.loyalty[key] = int(d.loyalty[key])
	run.prologue = bool(d.get("prologue", false))
	run.quiet_day = int(d.get("quiet_day", 1))
	run.last_night = d.get("last_night", {})
	for line in d.get("day_report", []):
		run.day_report.append(String(line))
	run.dawn_pending = bool(d.get("dawn_pending", false))
	run.day_view = (d.get("day_view", {}) as Dictionary).duplicate(true)
	run.reward_pending = bool(d.get("reward_pending", false))
	run.region = String(d.get("region", ""))
	run.deploy_site = String(d.get("deploy_site", "castle"))
	run.lord_row = String(d.get("lord_row", "front"))
	run.thirst_gauge = float(d.get("thirst_gauge", 0.0))
	# 밤에 한 번 쓰는 것 · 굶주린 밤 · 야간 행군령 (C-055 · C-160): 밤 중단 저장에. 옛 저장은 안 쓴 것으로
	run.coffin_spent = bool(d.get("coffin_spent", false))
	run.prayer_spent = bool(d.get("prayer_spent", false))
	run.battles_tonight = int(d.get("battles_tonight", 0))
	run.decree_night_minutes = int(d.get("decree_night_minutes", 0))
	run.carried_blood = int(d.get("carried_blood", 0))  # 지닌 피 (C-203 8-8): 밤 중단 저장에
	run.carried_taken = int(d.get("carried_taken", run.carried_blood))  # 옛 저장 (C-321 전): 지금 지닌 만큼 돌려받음
	run.carry_pick = int(d.get("carry_pick", 0))
	run.carried_tonight = bool(d.get("carried_tonight", false))
	run.portal_pick = String(d.get("portal_pick", ""))
	run.act_over = String(d.get("act_over", ""))
	run.suspicion_warned = int(d.get("suspicion_warned", 0))
	run.dwarf_favor = int(d.get("dwarf_favor", 20))
	run.favor_quest_day = int(d.get("favor_quest_day", -99))
	for v in d.get("favor_rewards", []):
		run.favor_rewards.append(int(v))
	run.opening.load_dict(d.get("opening", {}))  # 옛 저장 = 서장 끝난 것으로
	run.stories.load_dict(d.get("stories", {}))  # 동료 사연 (C-203 4-3): 옛 저장은 빈 채로 (함께 이긴 횟수 0부터)
	run.injury_eased = d.get("injury_eased", {}).duplicate()
	for key: String in d.get("wounds", {}):
		run.wounds[key] = int(d.wounds[key])
	for key: String in d.get("start_hp", {}):
		run.start_hp[key] = int(d.start_hp[key])
	run.quests.load_dict(d.get("quests", {}))  # 퀘스트 (C-141): 옛 저장은 처음 update 때 지금까지를 보상 없이 맞춤
	if run.baron_front.baron_flag.has("k") and not bool(run.baron_front.baron_flag.get("gone", false)):  # 옛 저장: 강한 몹 칸에 서 있던 ⚑
		run.baron_front.baron_flag["k"] = run.baron_front._baron_free_k(int(run.baron_front.baron_flag.k), 1)
	run.night_done = bool(d.get("night_done", false))
	run.departed = bool(d.get("departed", false))
	if d.has("recruited"):
		for id in d.recruited:
			run.recruited.append(String(id))
	for id in d.get("kin", []):
		run.kin.append(String(id))
	for id in d.get("captives", []):
		run.captives.append(String(id))
	run.lord_hp_penalty = int(d.get("lord_hp_penalty", 0))
	for id in d.get("night_items", []):
		run.night_items.append(String(id))
	run.pending_hp_penalty = int(d.get("pending_hp_penalty", 0))
	run.meal_night = int(d.get("meal_night", -1))
	run.meal_penalty = int(d.get("meal_penalty", 0))
	run.depart_clock = int(d.get("depart_clock", -1))
	run.last_meal = d.get("last_meal", {})
	run.witch = WitchLogic.from_dict(d.get("witch", {}), load(WITCH_RULES))
	if p_plan.territory_map != "":
		var saved: Dictionary = d.get("territory", {})
		var map: TerritoryMapData = load(p_plan.territory_map)
		var rules: TerritoryRules = load("res://data/territory/rules.tres")
		if not run.rescue_log.story_delays.is_empty():  # 밀린 이야기 날짜 (C-325): 불러오는 동안에도 맞는 날짜를 보게
			rules = run.rescue_log.story_rules()
		run.territory = TerritoryLogic.from_dict(map, rules, saved) if not saved.is_empty() else TerritoryLogic.new(map, rules)
		run.territory.rng.randomize()
		if not saved.is_empty() and not bool(Dictionary(saved.get("research", {})).get("smithy_research", false)):  # 대장간 연구 (C-280) 전의 저장: 하던 것은 끝난 연구로 (한 번)
			run.territory.research.from_before_smithy(run.territory, run.gear_rack.gear)
		run._wire_board()
	run.spoils._link_edicts()
	for key: String in d.get("exp", {}):
		run.exp[key] = int(d.exp[key])
	run.awakening = int(d.get("awakening", 0))
	for x in d.get("rested_days", []):
		run.rested_days.append(int(x))
	for key: String in d.get("levels", {}):
		run.levels[key] = int(d.levels[key])
	for key: String in d.get("seen_levels", {}):
		run.seen_levels[key] = int(d.seen_levels[key])
	run.lord_bonus_hp = int(d.get("lord_bonus_hp", 0))
	run.menu_seen = Dictionary(d.get("menu_seen", {})).duplicate(true)
	# JSON은 숫자를 float로 돌려주므로 int로
	for key: String in d.get("hp", {}):
		run.hp[key] = int(d.hp[key])
	for id in d.get("injured", []):
		run.injured.append(String(id))
	run.migrate_portal_sites()
	if run.territory != null and not d.get("territory", {}).has("research") and run.cellar_due():  # 옛 저장 (C-154 전): 서장이 끝났으면 지하실 열린 채 (연출 없음)
		run.territory.research.open_cellar(run.territory)
		run.territory.research.visited = true
	run._load_party(d)
	run.count_strong_kills()
	run.training.boss_skills = int((d.get("training", d) as Dictionary).get("boss_skills", run.territory.strong_kills if run.territory != null else 0))  # 옛 저장: 이미 이긴 강적의 몫은 안 줌
	if run.territory != null:
		run.territory.open_cellar_wall()  # 2단계인데 벽을 안 치운 옛 저장 (C-202)
	run.rescue_log._swap_bram_oath()
	run.rescue_log._fill_oath_skills()
	run.spoils.migrate_edicts()  # 한 묶음이던 칙령 칸 → 전투 · 영지 (C-297)
	run.quests.migrate_main()  # 새 메인 퀘스트 표 전의 저장 (C-321)
	return run


## 승급 조건 (C-202): 밤 깃발에서 경계 강적 (줄기 5칸, 서장 잿빛 송곳니는 빼고) · 문지기 처치 수를 영지에 알려 줌
func count_strong_kills() -> void:
	if territory == null:
		return
	var strong: int = 0
	var gates: int = 0
	for key: String in field_flags:
		if key.begins_with("gate:"):
			gates += 1
		elif key.begins_with("slain:") and key.ends_with("_t5") and key != "slain:" + OpeningQuest.FANG_SITE:
			strong += 1
	territory.strong_kills = strong
	territory.gate_kills = gates


## C-175 전 저장: 옛 대각선 포탈 자리 (x_*)를 새 자리 (p_*)로 (깃발 · 출전 위치 · 포위 예고)
func migrate_portal_sites() -> void:
	field_flags = NightMapLogic.migrate_site_flags(field_flags)
	deploy_site = NightMapLogic.renamed_site(deploy_site)
	portal_pick = NightMapLogic.renamed_site(portal_pick)
	if baron_front.siege.has("site"):
		baron_front.siege.site = NightMapLogic.renamed_site(String(baron_front.siege.site))


# ── 이름 있는 ★4 · ★5 · 영입 쪽지 (C-099 · C-123) ──────────
# 데려오는 길은 의뢰 게시판 영입 쪽지 (QuestBoard). 런은 단계 (강한 몹 · 흔적) · 받을 자리 · 조건 · 밤 전투 핀 · 아침 합류를 맡음


## 게시판에 런을 이어 줌 (단계 · 받을 자리). 영지를 만들거나 불러올 때
func _wire_board() -> void:
	if territory == null:
		return
	territory.quest_board.stage_of = rescue_log.recruit_stage
	territory.quest_board.room_check = rescue_log.recruit_room
	territory.quest_board.night_only = func(named: String) -> bool: return RescueLog.RESCUES.has(named)  # 밤에 구하는 넷은 쪽지로 안 옴 (C-259)
	territory.quest_board.on_reward = func(grade: int, title: String, keys: Dictionary) -> String: return quests.reward(grade, title, keys)  # 난이도 기본 보상 (C-141)


# ── 동료 넷 구출 (C-259, 새 이야기만) ───────────────────

var _guest_ratio: float = 1.0


## 아침 (C-203 4-3): 사연을 끝낸 동료 승급 · 새로 생긴 사연 알림 · 길드를 지었으면 브란의 쪽지 안내
func _story_dawn(notes: Array[String]) -> void:
	stories.dawn(notes)
	var still: Array[Dictionary] = []  # 내보내기 없음 (4-6): 길드가 차서 기다리던 이름 있는 동료는 자리가 나면 들어옴. 옛 저장의 무작위 동료 대기는 돌려보냄
	for w: Dictionary in hunter_waiting:
		if String(w.get("named", "")) == "":
			continue
		if hunter_room():
			add_hunter(int(w.star), String(w.job), String(w.name), String(w.named), Array(w.get("traits", [])))
			notes.append("%s 길드에 들어왔습니다." % BattleTypes.josa(String(w.name), "이", "가"))
		else:
			still.append(w)
	hunter_waiting = still
	if territory != null:  # 새 이야기 (C-308)
		if territory.day >= plan.edict_slot_day and not stories.flags.has("told_edict5"):
			stories.flags["told_edict5"] = true
			if territory.day < plan.edict_slot_day + 3:
				notes.append("세바스: 「서약한 이가 늘었으니 칙령을 한 장 더 걸어 두시지요.」 (칙령 칸 +1)")
		if territory.day >= territory.rules.market_recruit_day and not stories.flags.has("market_recruit"):
			stories.flags["market_recruit"] = true
			quests.market_recruit()


## 밤에 이긴 자리 · 가 본 자리를 셈 (구출 조건)
func _count_sites(night: NightMapLogic) -> void:
	for at: String in night.pins:
		var pin: Dictionary = night.pins[at]
		if night.is_battle_pin(pin) and int(pin.get("index", 0)) > 0:
			site_wins[at] = int(site_wins.get(at, 0)) + 1
	for at: String in night.visited:
		site_visits[at] = int(site_visits.get(at, 0)) + 1


## 구함 (밤 지도 · 테스트): 관리인는 합류 (영지에), 이름 있는 모험가는 모험가 목록에. 구출이 아닌 id는 예전처럼 동료 합류
func recruit(unit_id: String) -> void:
	var r: RescueData = RescueLog.rescue_data(unit_id)
	if r != null:
		if rescue_log.rescue_done.has(r.id):
			return
		rescue_log.rescue_done.append(r.id)
		if r.fit != "":  # ★5 감독: 그 건물만 (C-099 6장)
			add_supervisor(5, r.display_name, r.fit)
			sup_list[-1].master = r.id
			if r.id == "m_smith":  # 드워프 공방장을 끌고 옴 = 호감 길과 반대
				dwarf_favor = maxi(dwarf_favor + (load("res://data/field/rules.tres") as FieldRules).favor_loot, 0)
			sync_companions_to_territory()
			return
		if r.kind == "hunter":
			add_or_wait_hunter(r.star, r.job, r.display_name, r.id, "구출")
			return
	if recruited.has(unit_id):
		return
	recruited.append(unit_id)
	sync_companions_to_territory()


## 영주가 밖에 있던 밤 동안 영지민 밤 근무 (residents.md 7-1). 새벽 소식 문장
func _night_work() -> Array[String]:
	return territory.night_work() if territory != null else ([] as Array[String])


## 이 밤에 바로 출발할 곳 (screens.md ⑱ 포탈). 밤 지도는 한 장 (C-053): 「밤의 땅 · 출전 위치」. 옛 지역 목록이 있으면 (걷는 필드) 그대로
func departure_region(day: int) -> Dictionary:
	if plan.regions == "":
		var at: String = "성"
		var want: String = portal_pick if portal_pick != "" else deploy_site  # 포탈로 고른 자리 (C-112 ④)
		for d in (portal_options() if portal_pick != "" else deploy_options()):
			if d.id == want:
				at = String(d.name)
		return {"id": "frontier", "name": "황혼 변경 (%s에서 출전)" % at, "open": true, "unlock_day": 0}
	var list: Array[Dictionary] = regions(day)
	for r in list:
		if r.id == region and r.open:
			return r
	for r in list:
		if r.open:
			return r
	return {}


# ── 마녀의 집 (C-016 · C-018: 영지 북서쪽 보라 늪) ──────────
## 마녀 상태(친분·상점·의뢰)는 WitchLogic, 여기서는 돈과 물건을 옮김.
## 돈: 영지가 있으면 영지 금화·피, 없으면(테스트 전투) 런의 금화·피. 물건: 소모품은 소지품(다음 밤에 씀), 재료는 영지 창고
## 날 = 영지의 날 (상점·의뢰는 매일 06:00에 바뀜, C-018)

const WITCH_RULES: String = "res://data/field/witch.tres"

var witch: WitchLogic


func witch_money(key: String) -> int:
	if territory != null:
		return territory.gold if key == "gold" else territory.blood
	return gold if key == "gold" else blood


func _witch_pay(key: String, amount: int) -> void:
	if territory != null:
		if key == "gold":
			territory.gold -= amount
		else:
			territory.blood -= amount
	elif key == "gold":
		gold -= amount
	else:
		blood -= amount


## 마녀의 날 (영지의 날)
func witch_day() -> int:
	return territory.day if territory != null else current_day()


## 가진 재료: 영지 창고 + 소지품 (어디에 있든, C-018)
func witch_holding(item: String) -> int:
	var stored: Dictionary = territory.items if territory != null else stock
	return int(stored.get(item, 0)) + int(inventory.get(item, 0))


## 창고에서 먼저, 모자라면 소지품에서
func _witch_take(item: String, amount: int) -> void:
	var stored: Dictionary = territory.items if territory != null else stock
	var from_store: int = mini(amount, int(stored.get(item, 0)))
	if from_store > 0:
		stored[item] = int(stored[item]) - from_store
		if stored[item] <= 0:
			stored.erase(item)
	var rest: int = amount - from_store
	if rest > 0:
		inventory[item] = int(inventory.get(item, 0)) - rest
		if inventory[item] <= 0:
			inventory.erase(item)


func _witch_give(key: String, amount: int) -> void:
	match key:
		"gold", "blood":
			_witch_pay(key, -amount)
			if key == "blood" and territory != null:
				territory.blood = mini(territory.blood, territory.blood_cap())
			return
	var path: String = "res://data/items/%s.tres" % key
	if ResourceLoader.exists(path) and (load(path) as ItemData).kind == ItemData.Kind.CONSUMABLE:
		inventory[key] = int(inventory.get(key, 0)) + amount
	elif territory != null:
		territory.items[key] = int(territory.items.get(key, 0)) + amount
	else:
		stock[key] = int(stock.get(key, 0)) + amount


## 마녀 집에 들어감: 오늘 상점·의뢰 준비. 기한이 지난 의뢰가 있으면 그 문장
func witch_open() -> String:
	return witch.open_day(witch_day(), territory.rng if territory != null else rng)


## 상점 칸(visible_stock()의 index) 사기: 금화 또는 피 (피는 금화값의 절반쯤, 표에 적힌 값). 한 일을 문장으로
func witch_buy(index: int, with_blood: bool) -> String:
	var list: Array[Dictionary] = witch.visible_stock()
	if index < 0 or index >= list.size():
		return ""
	var entry: Dictionary = list[index]
	var reason: String = witch_buy_block(entry, with_blood)
	if reason != "":
		return reason
	var key: String = "blood" if with_blood else "gold"
	_witch_pay(key, int(entry[key]))
	entry.left = int(entry.left) - 1
	_witch_give(String(entry.item), 1)
	return "%s 샀다 (%s %d)" % [BattleTypes.josa(witch_item_name(entry), "을", "를"), "피" if with_blood else "금화", int(entry[key])]


func witch_buy_block(entry: Dictionary, with_blood: bool) -> String:
	if not entry.get("ready", true):
		return "구현 전"
	if int(entry.left) <= 0:
		return "다 팔림"
	var key: String = "blood" if with_blood else "gold"
	if witch_money(key) < int(entry[key]):
		return "%s 부족" % ("피" if with_blood else "금화")
	return ""


func witch_item_name(entry: Dictionary) -> String:
	if String(entry.get("name", "")) != "":
		return entry.name
	var path: String = "res://data/items/%s.tres" % entry.item
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else String(entry.item)


## 마녀가 사 주는 값 (하나에)
func witch_sell_price(item: String) -> int:
	var path: String = "res://data/items/%s.tres" % item
	var price: int = (load(path) as ItemData).price if ResourceLoader.exists(path) else 0
	return maxi(floori(price * witch.rules.sell_ratio), 1)


## 그 재료를 전부 판다 (받은 의뢰의 모아 오기 재료라도 그대로 팖)
func witch_sell(item: String) -> String:
	var count: int = witch_holding(item)
	if count <= 0:
		return ""
	_witch_take(item, count)
	var earned: int = count * witch_sell_price(item)
	_witch_pay("gold", -earned)
	return "%s %d개를 팔았다 (금화 +%d)" % [witch_item_name({"item": item}), count, earned]


func witch_accept() -> String:
	return witch.accept(witch_day())


## 지금 의뢰의 진행 (모아 오기는 가진 수, 가마솥은 가진 피)
func witch_progress_holding() -> int:
	if witch.quest.is_empty():
		return 0
	match String(witch.quest.kind):
		"gather":
			return witch_holding(witch.quest.item)
		"cauldron":
			return witch_money("blood")
	return 0


func witch_quest_text() -> String:
	return witch.progress_text(witch_progress_holding())


func witch_turn_in_block() -> String:
	if witch.quest.is_empty():
		return "받은 의뢰 없음"
	if not witch.is_ready(witch_progress_holding()):
		return "아직 모자람"
	return ""


## 의뢰 넘기기: choice = 보상 고르기 (reward_options()의 index). 한 일을 문장으로
func witch_turn_in(choice: int = 0) -> String:
	if witch_turn_in_block() != "":
		return ""
	var quest: Dictionary = witch.quest
	match String(quest.kind):
		"gather":
			_witch_take(quest.item, int(quest.need))
		"cauldron":
			_witch_pay("blood", int(quest.need))
	var parts: PackedStringArray = []
	var options: Array[Dictionary] = witch.reward_options()
	if not options.is_empty():
		var reward: Dictionary = options[clampi(choice, 0, options.size() - 1)]
		for key: String in reward:
			_witch_give(key, int(reward[key]))
			parts.append("%s +%d" % [{"gold": "금화", "blood": "피"}.get(key, witch_item_name({"item": key})), reward[key]])
	var title: String = quest.text
	var last: bool = quest.kind == "cauldron"
	witch.complete(witch_day())
	if last:
		parts.append("특성화 카드 「%s」 (카드 효과는 기획 후 · 구현 전)" % witch.rules.chain_card_name)
		parts.append("친분 최대")
	else:
		parts.append("친분 +%d" % witch.rules.quest_friendship)
	return "의뢰 끝: %s → %s" % [title, ", ".join(parts)]


# ── 영지 사건 전투 (C-017) ─────────────────────────────
## 파티: 영주 + 그 시각 영지에 있는 동료 최대 N명. 낮에는 혈족이 관에서 자서 못 나옴, 부상이면 못 나옴

## 고를 수 있는 동료: [{id, name, reason}] (reason이 있으면 못 나옴)
func territory_battle_choices(daytime: bool) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var all: Dictionary = roster()
	for unit_id: String in all:
		var unit: UnitData = all[unit_id]
		if unit.is_lord:
			continue
		var reason: String = ""
		var info: Dictionary = territory.companions.get(unit_id, {}) if territory != null else {}
		if daytime and kin.has(unit_id):
			reason = "혈족: 낮엔 관에서 잠"
		elif injured.has(unit_id) or info.get("injured", false):
			reason = "부상"
		list.append({"id": unit_id, "name": unit.display_name, "reason": reason})
	return list


## 영주가 맨 앞, 그다음 고른 순서
func territory_party_units(party_ids: Array) -> Array[UnitData]:
	var list: Array[UnitData] = []
	var all: Dictionary = roster()
	for unit in _party_at(night_index):
		if unit.is_lord:
			list.append(unit)
	if list.is_empty():
		list.append(load("res://data/units/lord.tres"))
	for unit_id in party_ids:
		if all.has(unit_id) and not all[unit_id].is_lord and list.size() < 1 + _territory_rules().battle_party_max:
			list.append(all[unit_id])
	return list


func make_territory_encounter(party_ids: Array) -> EncounterData:
	var e: Dictionary = territory.battle_event
	var ids: Array[String] = ["lord"]
	ids.append_array(party_ids.map(func(id: Variant) -> String: return String(id)))
	var encounter: EncounterData = make_field_encounter(e.enemies, int(e.level), EncounterData.Initiative.PLAYER_FIRST, ids)
	encounter.title = "%d일 낮 · %s" % [territory_day(), TerritoryLogic.BATTLE_KINDS.get(e.kind, "영지 사건")]
	encounter.dark_kind = "day_event"  # 낮 사건 전투를 새 전투로 (C-203 6-4): 온 무대 햇빛 + 그늘 · 그 자리에서 지닌 피를 챙김
	encounter.stage = "day_yard"
	encounter.no_enrage = true
	day_carried = mini(DarkBattleLogic.load_rules().day_carry, territory.blood if territory != null else blood)
	if day_carried > 0:
		_take_blood(day_carried)
	encounter.carried_blood = day_carried
	var full: Array[UnitData] = []
	for enemy_id in e.enemies:
		full.append(load("res://data/enemies/%s.tres" % String(enemy_id)))
	encounter.enemies = full
	_dark_items(encounter)
	return encounter


## 낮 사건 전투 (새 전투)가 끝남: 남은 지닌 피는 창고로. 이기면 사건 해결, 영주가 쓰러지면 나쁜 결과 (게임 오버 아님). 결과 문장
var day_carried: int = 0
func finish_day_battle(logic: DarkBattleLogic) -> Array[String]:
	var lines: Array[String] = []
	if logic.carried_blood > 0:
		_give_blood(logic.carried_blood)
	day_carried = 0
	if logic.get_result() == BattleOutcome.Result.VICTORY:
		lines.append_array(finish_territory_battle(logic))
	else:
		lines.append("영주가 쓰러졌다. 세바스가 양산을 받쳐 들고 영주를 안으로 모셨다.")
		lines.append_array(territory.fail_battle_event())
	return lines


## 전투가 끝남 (record_battle 다음): 이기면 전리품을 영지로 + 사건 결과. 도망치면 사건은 그대로 (기한까지 다시 갈 수 있음)
func finish_territory_battle(logic: BattleOutcome) -> Array[String]:
	var lines: Array[String] = []
	if logic.get_result() != BattleOutcome.Result.VICTORY:
		return lines
	_deposit("blood", logic.get_blood_to_storage())
	_deposit("gold", logic.get_reward_gold())
	for entry in logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = ItemData.id_by_name(parts[0])
		if item_id != "" and not _deposit(item_id, int(parts[1]) if parts.size() == 2 else 1):
			inventory[item_id] = int(inventory.get(item_id, 0)) + (int(parts[1]) if parts.size() == 2 else 1)
	lines.append_array(territory.win_battle_event())
	return lines


## 1막 메인퀘스트 단계 (C-133): 1 튜토리얼 · 2 감찰 · 3 동 흔적 · 4 동 문지기 · 5 결전. 0 = 1막 끝 (또는 밤 지도 런이 아님)
## night_flags: 밤 동안엔 아직 새벽에 합치지 않은 이 밤의 깃발도 봄
func main_quest_stage(night_flags: Dictionary = {}) -> int:
	if act_over != "":
		return 0
	var has: Callable = func(key: String) -> bool: return field_flags.has(key) or night_flags.has(key)
	var realm: String = NightMapLogic.ACT1_FINALE_REALM
	if has.call("gate:" + realm):
		return 5
	if opening.active() and not has.call("main:open1") and not opening.resting():  # 3일 오후: 서장의 남은 일은 4일부터라 오늘 밤 구출이 메인
		return 1
	if territory != null and not bool(territory.audit.result.get("done", false)):
		return 2
	return 4 if has.call("varg_road") else 3


## 지금 메인퀘스트 한 줄 ("" = 없음)
func main_quest_line(night_flags: Dictionary = {}, at_night: bool = false) -> String:
	var stage: int = main_quest_stage(night_flags)
	if stage == 0:
		return ""
	if stage == 1 and opening.active():  # 서장 (C-139): 지금 단계 한 줄
		return opening.line(at_night)
	return quests.main_line(night_flags, at_night)  # C-321


## 오늘 밤이 몇 번째 튜토리얼 밤인가 (C-064): 날 − 그 전에 쉰 밤 수. 지도 데이터 tutorial의 열쇠 (1 · 2 · 3)
func tutorial_step() -> int:
	return current_day() - rested_days.filter(func(d: int) -> bool: return d < current_day()).size()


## 점령한 마을의 새벽 공물 (C-112 ⑤, 임시: 사냥을 나간 밤 다음 새벽마다)
func _village_tribute(notes: Array[String]) -> void:
	if territory == null:
		return
	for at: String in NightMapLogic.VILLAGES:  # flags는 마을 id로
		if not field_flags.has("occupied:" + at):
			continue
		var data: VillageData = load(NightMapLogic.VILLAGES[at])
		var parts: PackedStringArray = []
		for res: String in data.tribute:
			territory.gain(res, int(data.tribute[res]))
			parts.append("%s %d" % [TerritoryLogic.resource_name(res), int(data.tribute[res])])
		notes.append("%s에서 공물이 왔습니다: %s." % [data.display_name, " · ".join(parts)])


## 서장 몰린 사냥꾼 (C-139): 그 전투만 함께 싸우는 브람 (아직 동료가 아님). 뒷줄 빈 칸 (없으면 앞줄), 레벨 = 합류 레벨
const GUEST_ID: String = "guest_bram"
const WOLF_GUEST_ID: String = "guest_wolf"
const RESCUE_GUEST_ID: String = "guest_rescue"
const RESERVE_GUEST_ID: String = "guest_reserve"


func add_guest_ally(encounter: EncounterData, who: String) -> void:
	if not who in [OpeningQuest.BRAM, "wolf"] or encounter == null:
		return
	var r: TerritoryRules = _territory_rules()
	var wolf: bool = who == "wolf"  # 늑대 거래 지원 (C-161): 짐승 직업 틀 · ★2 (임시)
	var base: UnitData = load("res://data/units/%s.tres" % String(r.hunter_jobs.get("beast" if wolf else OpeningQuest.BRAM_JOB, "blacksmith")))
	var unit: UnitData = base.duplicate()
	var star: int = 2 if wolf else OpeningQuest.BRAM_STAR
	var mult: float = r.hunter_star_mult[clampi(star, 1, 5) - 1]
	unit.id = WOLF_GUEST_ID if wolf else GUEST_ID
	unit.display_name = "은갈기 늑대 (지원)" if wolf else OpeningQuest.BRAM_NAME
	unit.star = star
	unit.max_hp = roundi(base.max_hp * mult)
	unit.attack = roundi(base.attack * mult)
	unit.start_loyalty = 100
	Units.extra[unit.id] = unit
	Units.templates[unit.id] = base.id
	var slot: int = -1
	for s: int in [3, 4, 1, 0, 2]:
		if not encounter.party_slots.has(s):
			slot = s
			break
	if slot == -1:
		return
	encounter.party.append(unit)
	encounter.party_slots.append(slot)
	encounter.party_levels.append(join_level())


## 결전의 원군 (C-119 · C-260): 이웃 영지의 병사나 늑대인간 하나가 이 전투만 우리 편으로. 이름은 못 부름 (재주 없음)
func _add_reserve_ally(encounter: EncounterData, enemy_id: String) -> void:
	var base: UnitData = load("res://data/enemies/%s.tres" % enemy_id) as UnitData
	if base == null or encounter.party.any(func(u: UnitData) -> bool: return u.id == RESERVE_GUEST_ID):
		return
	var guest: UnitData = base.duplicate()
	guest.id = RESERVE_GUEST_ID
	guest.display_name = base.display_name + " (원군)"
	guest.max_hp = roundi(guest.max_hp * BaronPlan.rules().ally_mult[0])
	guest.attack = roundi(guest.attack * BaronPlan.rules().ally_mult[1])
	guest.light_role = ""
	guest.gimmick = ""
	guest.talent = ""
	guest.job = ""
	guest.start_loyalty = 100
	Units.extra[guest.id] = guest
	encounter.party.append(guest)
	encounter.party_slots.append(encounter.party_slots.size())
	encounter.party_levels.append(join_level())


## 유닛 id → 이름 있는 동료 id ("" = 아님)
func named_of(unit_id: String) -> String:
	return String(hunter(unit_id).get("named", ""))


## 구출 전투 (C-259)의 갇힌 동료: 이 전투만 손님. ★ · 특성 · 재주는 합류한 뒤와 같음. 레벨도 합류 레벨
func _add_rescue_guest(encounter: EncounterData, data: RescueData) -> void:
	var guest: UnitData = _hunter_unit({"id": RESCUE_GUEST_ID, "name": data.display_name, "job": data.job, "star": data.join_star, "traits": [data.trait_id], "named": data.id})
	Units.extra[guest.id] = guest
	Units.templates[guest.id] = template_id(data.job)
	encounter.party.append(guest)
	encounter.party_slots.append(encounter.party_slots.size())
	encounter.party_levels.append(join_level())


## 손님 아군은 전투가 끝나면 기록에서 지움 (경험 · HP · 피로 · 부상)
func _forget_guest() -> void:
	for id: String in [GUEST_ID, WOLF_GUEST_ID, RESCUE_GUEST_ID, RESERVE_GUEST_ID]:
		for table: Dictionary in [hp, fatigue, levels, exp, injury_days]:
			table.erase(id)
		injured.erase(id)
		Units.extra.erase(id)
		Units.templates.erase(id)


# ── 퀘스트 (C-141) ─────────────────────────────────────

## 퀘스트 경험치 (C-141 6-2): 영주 + 지금 파티 (모험가 칸). 레벨이 오르면 HP 가득
func grant_quest_exp(amount: int) -> void:
	for unit in tonight_party():
		var id: String = unit.id
		var level: int = levels.get(id, 1)
		_remember_level(id)
		var total: int = int(exp.get(id, 0)) + amount
		while level < level_cap_of(id) and total >= exp_to_next(level):
			total -= exp_to_next(level)
			level += 1
			hp.erase(id)
		exp[id] = total
		levels[id] = level


