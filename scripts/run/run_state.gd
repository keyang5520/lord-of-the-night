class_name RunState
extends RefCounted
## 한 판(런) 진행 상태: 몇째 밤의 몇 번째 전투인지, 캐릭터별로 배운 스킬, 칙령 카드, 밤 안에서 이어지는 HP.
## 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다. 저장은 to_dict()/from_dict() (파일 쓰기는 GameState).
##
## 흐름: start() → [전투: current_encounter() → BattleLogic.from_encounter(enc, run) → record_battle(logic)] (logic = BattleOutcome: 옛 · 새 전투 공통 결과 틀, C-203)
##        → is_night_over()면 귀환 보상: make_edict_offer() → pick_edict() → finish_return() → 다음 밤 … → is_finished()

## 2: C-020 (첫 밤이 3일 밤 · 조용한 날 · 영지민 피로도) — 예전 저장은 이어하기 안 됨
const SAVE_VERSION: int = 2
const SKILL_DIR: String = "res://data/skills/"

var plan: RunPlan
var night_index: int = 0
## 이번 밤에 몇 번째 전투인지
var battle_index: int = 0
## 유닛 id → 레벨업으로 배운 스킬 id 목록 (고유 스킬은 UnitData에 있어서 여기 없음)
var cards: Dictionary = {}
## 동료 레벨업 방향 (C-056): 유닛 id → [0 · 1 …] (3 · 6 · 9레벨에 고른 방향 ① = 0 · ② = 1). 같은 방향 3번 = 완성 보너스
var path_choices: Dictionary = {}
## 동료 특기 (C-056, 5 · 10레벨 2장 중 1장): 유닛 id → ["hp", "atk" …]
var perks: Dictionary = {}
## 영주 카드 다듬기 (C-056, 다 배운 뒤): 스킬 id → {cd: 재사용 −15% 횟수, pow: 효과 +20% 횟수}
## 낚아채기 강화 (C-308)는 스킬 id 자리에 SNATCH: {cd · pow · blood}
var lord_refines: Dictionary = {}
const SNATCH: String = "snatch"
## 경계 강적의 피로 되찾은 스킬 수 (C-308, 새 이야기): strong_kills보다 적으면 다음 새벽에 3장 중 1장
var boss_skills: int = 0
## 동료 방향 이름 (C-056 표, 임시): ① · ②
const COMPANION_PATHS: Dictionary = {"blacksmith": ["수호 탱커", "반격 전사"], "hunter": ["표식 저격", "출혈 화살비"], "tax_officer": ["시간 버퍼", "금화 버퍼"],
	"cook": ["처형자", "뒷줄 사냥꾼"], "wolf_child": ["연타 광전사", "늑대 무리"], "alchemist": ["치유사", "독 연금술사"]}
## 특기 (C-056, 임시): id → [이름, 설명]
const PERKS: Dictionary = {"hp": ["강인함", "최대 HP +15%"], "atk": ["날 선 손", "공격력 +15%"], "def": ["굳은살", "방어력 +3"],
	"beat": ["재빠름", "박자 −0.2초"], "cd": ["손에 익음", "스킬 대기 −15%"]}
## 완성 보너스 (같은 방향 3번, C-056 임시): ① 최대 HP +20% · ② 공격력 +20%
const PATH_BONUS_TEXT: Array[String] = ["최대 HP +20%", "공격력 +20%"]
## 레벨업 스킬 (skill-cards.md 4장): 유닛 id → 스킬 고르기를 끝낸 레벨 (없으면 1)
var skill_done: Dictionary = {}
## 지난밤 파티 한 명 (영주)이 전투로 받은 경험 (C-122 대련장: 낮에 둔 동료가 이것의 60% · 90%)
var night_exp: int = 0
## 지금 고르는 레벨업 스킬 {unit_id, level, ids: [2개]} (비면 없음, 저장됨)
var skill_offer: Dictionary = {}
## 레벨업 스킬을 저절로 처리한 줄 (후보 1개 → 바로 배움 · 후보 없음 → 최대 HP) — 귀환 화면이 보여 주고 비움
var skill_notes: Array[String] = []
## 영주 장착 스킬 (기본 스킬 id, 해 질 녘에 바꿈). 비어 있으면 아는 것 앞에서부터
var lord_loadout: Array[String] = []
## 영주 후보가 다 떨어진 뒤 레벨업으로 늘어난 최대 HP
var lord_bonus_hp: int = 0
## 이번 밤 동안 이어지는 HP (유닛 id → 값). 새 밤이 시작되면 가득
var hp: Dictionary = {}
## 이번 밤에 부상으로 빠진 동료 id (다음 밤에 돌아온다)
var injured: Array[String] = []
## 이번 귀환에 남은 고르기 횟수 (보스 밤은 2, 이긴 전투가 없으면 0)
var picks_left: int = 0
## 가진 칙령: 장착 칸 · 서랍 · 「+」 · 성장 (cards.md, C-055). 영지와 같은 객체
var edict_set: EdictSet = EdictSet.new()
## 장착한 칙령 id 전부 (전투 칸 → 영지 칸, 읽기만) = edict_set.equipped()
var edicts: Array[String]:
	get:
		return edict_set.equipped()
## 칙령 「불사의 관」이 이번 밤에 이미 발동했나 (밤에 한 번)
var coffin_spent: bool = false
## 「영지의 기도」 (C-160, 저울 +50↑)가 이번 밤에 이미 보호막을 줬나 (밤에 한 번)
var prayer_spent: bool = false
## 포고 「야간 행군령」으로 오늘 밤에 더할 분
var decree_night_minutes: int = 0
## 이번 밤 치른 전투 수 (칙령 「굶주린 밤」 = 첫 전투)
var battles_tonight: int = 0
## 지금 보여 주는 밤의 전리품 3장 "종류:id" (edict:sharp_fangs · decree:festival · refine). 고르거나 다시 뽑으면 비움
var edict_offer: PackedStringArray = []
## 이번 밤 이긴 전투 수 (금색 확률, rewards.md 3장)
var night_wins: int = 0
## 오늘 밤 현상수배 정예를 잡았나 (C-059 금색 보장, 귀환 정산이 세움)
var bounty_tonight: bool = false
## 오늘 밤 금색 보장 (C-129): 강한 몹 처치 · 영지 가장 깊은 거점 (20칸)을 처음 엶 · 포위 방어 승리 (귀환 정산이 세움)
var spoils_gold_night: bool = false
## 오늘 밤 쓰러뜨린 문지기 이름 ("" = 없음) — 두 번 고르기 (C-129)
var gatekeeper_tonight: String = ""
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
## 이번 밤에 보스를 쓰러뜨렸나 (보상 2번)
var boss_killed: bool = false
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
## 길드 첫 완공 때 세바스가 길드 규칙 첫 줄 (밤의 서약, C-166)을 말했나
var oath_told: bool = false
## 영지 화면이 기록에 옮길 파티 알림 (새 동료 합류 · 칸이 늘어 들어감)
var party_notes: Array[String] = []
## 모험가 부상 (C-099): id → 남은 날 (0이면 나음)
var injury_days: Dictionary = {}
## 무작위 감독 ★1~3 (C-099): [{id, name, star, fit: [건물 id], traits}] · 다음 id 번호
var sup_list: Array[Dictionary] = []
var sup_seq: int = 1
## ★4 기한 구출 (C-099): 구함 · 놓침 · 복선 보고함 · 기한 첫날 알림 (구출 id) · 자리별 이긴 밤 · 가 본 밤
var rescue_done: Array[String] = []
var site_wins: Dictionary = {}
var site_visits: Dictionary = {}
## 이번 밤에 출정 피로를 이미 더했나
var departed: bool = false
## 마지막 낮의 집사 보고
var last_report: Array[String] = []
## 하루를 닫으며 만든 보고 (굶주림 · 떠남 · 의심 · 저울 …): 다음 새벽 소식에 붙임 (사건 기록 · 결산 창 「챙길 일」). 새벽 창을 닫으면 비움. 저장함
var day_report: Array[String] = []
## 가진 장비: [{uid, id, grade, plus, element, fails, label}] (equipment.md)
var gear: Array[Dictionary] = []
## 장착: 유닛 id → {weapon: uid, armor: uid, accessory: uid}
var equipped: Dictionary = {}
var next_gear_uid: int = 1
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
## 영지 분노 0~100 (C-119): 영지 → 값. 북 영지 값의 옛 이름이 dwarf_rage (드워프 호감 · 공물 코드가 씀)
var realm_rage: Dictionary = {"west": 0, "east": 0, "south": 0, "north": 0}
var dwarf_rage: int:
	get:
		return int(realm_rage.get("north", 0))
	set(value):
		realm_rage["north"] = clampi(value, 0, 100)
## 예고된 반격 방어전 (C-119): {day, realm, finale (결전 패배 뒤 = 지면 게임 오버)} · 사신이 다녀간 영지 ("paid:<영지>" = 통행료 냄)
var counter: Dictionary = {}
var envoys: Array[String] = []
## 1막 끝 (C-119): "" 진행 중 · "won:<영지>" 결전 승리 · "exposed" 교단의 진격 패배 (들킨 영주) · "conquered:<영지>" 결전 패배 뒤 반격도 짐
var act_over: String = ""
## 의심 경고를 한 단계 (0 · 70 · 90)
var suspicion_warned: int = 0
## 드워프 호감 (C-099 8장, 0~100, 분노와 따로) · 드워프 의뢰를 마친 날 · 받은 ★5 감독 단계 (호감 값)
var dwarf_favor: int = 20
var favor_quest_day: int = -99
var favor_rewards: Array[int] = []
var siege: Dictionary = {}
## 남작군 ⚑ (C-134, 동 영지 분노 대신): {k: 성까지 칸, base: 출발 칸, day: 나타난 날, hold: 이번 새벽 안 움직임, forced: 결전 패배 뒤 (넓히기와 상관없이 1칸),
## grew: 영지민 50 넘김 +1을 씀, warned: 3칸 경고, siege: 이 밤 ⚑ 포위 결과 (held · lost), refugees: 다음 새벽 영지민 +n, gone: 동 문지기 처치로 멈춤} · {} = 아직 안 나타남
var baron_flag: Dictionary = {}
## 영향력 바닥이 처음 30을 넘은 새벽 경고를 했나 (C-135)
var influence_warned: bool = false
## 영지마다 사신 대사 · 바닥 경고 (C-135, 가안)
const ENVOY_LINES: Dictionary = {"west": "밤에 사냥하는 자는 하나면 충분하다.", "south": "죽은 자도 조용히 살고 싶소. 제국 장부에 오른 영지가 커지면, 제국의 눈도 이 변경으로 오겠지.", "north": "전쟁은 돈이 되지만, 남의 전쟁이어야지."}
const FLOOR_LINES: Dictionary = {"west": "늑대들이 우리 피 냄새가 숲 경계를 넘는다고 합니다.", "south": "수도원 종이 밤에 울렸답니다. 경고라더군요.", "north": "드워프 상인들이 남작에게 화약을 더 싣고 갑니다."}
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
## 밤 사냥 스위치 (C-037에 꺼 두었다가 C-049에 켬). 꺼 두면 포탈이 늘 잠기고 매일 조용한 날 (동료 안 드러남 · 영주 굶주림 없음)
static var hunt_on: bool = true
## 영주 각성 횟수 0~3 (C-050, 지하실 피의 제단 C-201): ① 최대 HP +20% ② 스킬 칸 +1 ③ 갈증 구간 +10%p
var awakening: int = 0
## 영주 메뉴 ● (C-092): 마지막으로 연 때 본 것 {edicts: [칙령 id], level: 영주 레벨, companions: ["id:레벨"]}
var menu_seen: Dictionary = {}
## 교단의 진격 (C-050): {done_days: 강제 판을 치른 날, active, wave, held, prep, forced, waves, skipped}
var hunters: Dictionary = {}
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
## 이번 귀환 전리품이 서장 첫 전리품인가 (칙령 3장, 피 태그 1장 포함)
var opening_spoils: bool = false
## 동료 전용 아이템 (C-264): 동료 (hunters.csv id) → "core" 핵심 재료를 가짐 · "made" 만들어 끼움. 없으면 아직
var exclusives: Dictionary = {}
## 새 이야기 (C-228): 서약 규칙 (합류 = 영주 스킬 하나) · 서장 24단계 · 1 ~ 3일을 새 순서로. 기존 「새 게임 시작」은 false 그대로
var oath_story: bool = false:
	set(value):
		oath_story = value
		OpeningQuest.oath = value
## 서약을 맺은 이름 있는 동료 id · 아직 안 보여 준 서약 장면 (밤 지도가 하나씩 꺼냄)
var oath_done: Array[String] = []
var oath_scenes: Array[String] = []
static var _oath_ids: Array[String] = []
## 메인 하위 단계 · 서브 퀘스트 · 위협 (C-141)
var quests: QuestLog
## 퀘스트 전리품을 고르는 중 ({title, grade}, {} = 아님): 귀환 화면 · 낮 퀘스트 보상 화면이 같은 3장을 씀
var quest_spoil_now: Dictionary = {}


func _init(p_plan: RunPlan) -> void:
	plan = p_plan
	oath_story = false  # 단계표 (OpeningQuest.oath)도 함께 맞춤
	witch = WitchLogic.new(load(WITCH_RULES))
	opening = OpeningQuest.new(self)
	opening.skipped = true  # 서장은 영지가 있는 새 게임만 (start)
	stories = StoryQuests.new(self)
	quests = QuestLog.new(self)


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
		territory.realm_money = oath_story  # 새 이야기의 영지 살림 (C-308)
		sync_portal()
		territory.audit.pick_taste()  # 7일 감찰관 취향 (C-030)
		_wire_board()
		prologue = true
		opening = OpeningQuest.new(self)  # 서장 퀘스트 (C-139)
		quiet_day = 1
	_link_edicts()
	_begin_night()


func is_field() -> bool:
	return plan.field_map != ""


func current_day() -> int:
	return night_index + 1 if is_field() else plan.night_days[night_index]  # 밤 지도 런은 날짜 끝이 없음 (C-119: 결전을 이기면 1막 끝)


## 영지 화면의 날: 첫 사냥 전(조용한 날)이면 quiet_day, 아니면 방금 돌아온 밤의 다음 날 (N일 밤 → N+1일 낮)
func territory_day() -> int:
	return quiet_day if prologue else current_day() + 1


## 영지에서 출발하면 가는 밤의 날
func next_night_day() -> int:
	if prologue:
		return current_day()
	return night_index + 2 if is_field() else plan.night_days[mini(night_index + 1, plan.night_count() - 1)]


## 마지막 조용한 날 = 첫 사냥 밤의 날 (C-020: 첫 밤이 3일 밤이면 1 · 2일은 사냥 없고, 3일은 감찰 뒤 22:00에 포탈이 열림)
func last_quiet_day() -> int:
	return plan.night_days[0] if plan.night_count() > 0 and not is_field() else 1


## 오늘은 사냥을 못 나가는 날 (포탈 잠김, buildings.md 3장): 마지막 조용한 날 전까지
func is_quiet_day() -> bool:
	return prologue and (not hunt_on or quiet_day < last_quiet_day())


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
		run_day()
	leave_territory()


## 영지에서 해 질 녘 출발: 첫 사냥이면 조용한 날을 끝내고 첫 밤으로, 아니면 다음 밤으로
func leave_territory() -> void:
	if prologue:
		prologue = false
	else:
		finish_return()


func is_finished() -> bool:
	return act_over != "" if is_field() else night_index >= plan.night_count()


## 다음 밤이 있나 (귀환 보상 뒤 영지로)
func has_next_night() -> bool:
	return act_over == "" if is_field() else night_index + 1 < plan.night_count()


func night_encounter_ids() -> PackedStringArray:
	return plan.night_encounters[night_index].split("|", false)


func current_encounter() -> EncounterData:
	return load(plan.encounter_path(night_encounter_ids()[battle_index]))


func is_night_over() -> bool:
	if is_field():
		return night_done
	return battle_index >= night_encounter_ids().size()


## 고정 전투 런의 보스 밤 (밤 지도 런엔 보스 밤이 없음 — 강한 몹은 늘 지도에, C-119)
func is_boss_night() -> bool:
	return not is_field() and plan.boss_nights.has(current_day())


## 화면 위에 쓸 진행 표시: "3일 밤 · 전투 2/2"
func progress_text() -> String:
	if is_field():
		return "%d일 밤" % current_day()
	return "%d일 밤 · 전투 %d/%d" % [current_day(), mini(battle_index + 1, night_encounter_ids().size()), night_encounter_ids().size()]


## 전투가 끝난 뒤: 이 밤 안에서 HP를 이어 가고, 쓰러진 동료는 이 밤 동안 빠진다. 이기면 피 전리품
# ── 지닌 피 (C-203 2-3): 출정할 때 영지 피에서 0 ~ 10 챙김 · 밤 동안 이어짐 · 귀환하면 남은 것은 창고로 ──────────

## 이 밤 지금 지닌 피 · 출발 준비에서 고른 수 (기본값 = 지난 밤에 고른 수) · 이 밤 챙겼나
var carried_blood: int = 0
## 출발할 때 창고에서 꺼낸 피 (C-321): 귀환하면 이만큼은 그대로, 더 찬 몫은 밤 피 비율만큼만 창고로
var carried_taken: int = 0
var carry_pick: int = 0
var carried_tonight: bool = false


## 새 전투로 넘어간 밤인가 (스위치 night). 아니면 지닌 피 칸은 안 보이고 안 챙김
func uses_carry() -> bool:
	return is_field() and DarkBattleLogic.switched("night")


## 지금 챙길 수 있는 최대: 상한 (10)과 창고 피 가운데 적은 쪽
func carry_cap() -> int:
	var stored: int = territory.blood if territory != null else blood
	return clampi(stored, 0, DarkBattleLogic.load_rules().blood_max)


func set_carry_pick(n: int) -> void:
	carry_pick = clampi(n, 0, DarkBattleLogic.load_rules().blood_max)


## 출정: 고른 만큼 창고 피에서 빼서 지님 (모자라면 있는 만큼). 밤에 한 번 (거점 · 성에 들러도 더 못 챙김)
func _take_carry() -> void:
	if carried_tonight or not uses_carry():
		return
	if opening != null and opening.active() and not field_flags.has("slain:" + OpeningQuest.FANG_SITE) and DarkBattleLogic.switched("prologue"):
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


func record_battle(logic: BattleOutcome, encounter: EncounterData = null) -> void:
	if encounter == null:
		encounter = current_encounter()
	if logic is DarkBattleLogic:  # 새 전투: 지닌 피가 밤 동안 이어짐
		carried_blood = (logic as DarkBattleLogic).carried_blood
	if logic.get_result() == BattleOutcome.Result.VICTORY and encounter.lesson == plan.first_card_lesson and not oath_story:  # 튜토리얼 첫 스킬 카드 (C-125)
		grant_first_card()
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
				if named_only() and territory != null and territory.stage <= 1:  # 초반 부상 완화 (4-6): 영지 1단계 동안은 하루 뒤 HP 절반으로 다시 나감
					injury_days[unit.data.id] = 1
					injury_eased[unit.data.id] = true
			injured.append(unit.data.id)
	if not is_field():
		# 필드 모드는 전투 전리품을 그 밤의 필드 전리품에 넣는다 (새벽 손실 뒤 영지로)
		blood += logic.get_blood_to_storage()
		gold += logic.get_reward_gold()
		if logic.get_result() == BattleOutcome.Result.VICTORY:
			night_wins += 1
	if logic.get_result() == BattleOutcome.Result.VICTORY and dark_growth():  # 함께 이긴 전투 (C-203 4-3): 그 전투에 나간 동료마다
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
		edict_set.grow("hunt_journal", big)
	if logic.get_result() == BattleOutcome.Result.VICTORY and logic.get_defeated_enemies().any(func(u: BattleUnit) -> bool: return u.data.is_boss):
		boss_killed = true
	if is_field() and territory != null and logic.get_result() == BattleOutcome.Result.VICTORY:
		for unit in logic.get_subdued_enemies():
			if CastleLogic.capturable(unit.data, territory.rules):
				captives.append(unit.data.id)
	if oath_story and logic is DarkBattleLogic:  # 재주 소개는 영입 뒤 첫 전투에서만 (C-269)
		for unit in logic.units:
			if unit.team == BattleUnit.Team.PLAYER and not hunter(unit.data.id).is_empty():
				field_flags[TALENT_TOLD + unit.data.id] = true
	_gain_exp(logic, encounter)
	_guest_ratio = 1.0
	for unit in logic.units:  # 구출 전투의 손님에게 남은 HP (C-269): 바로 뒤 합류 (win_oath_rescue) 때 이어 줌
		if unit.data.id == RESCUE_GUEST_ID:
			_guest_ratio = float(unit.hp) / maxf(unit.data.max_hp, 1.0)
	if is_field():
		var list: Array[String] = night_bonuses()
		var battle_fatigue: int = mini(3, _territory_rules().fatigue_battle) if list.has("battle_fatigue_5") else _territory_rules().fatigue_battle
		for unit in logic.units:
			if unit.team == BattleUnit.Team.PLAYER and not unit.data.is_lord:
				fatigue[unit.data.id] = mini(fatigue.get(unit.data.id, 0) + battle_fatigue, 100)
		_post_battle_heal(logic, list)
		_forget_guest()
		return
	battle_index += 1
	if is_night_over():
		picks_left = _picks_for_night(is_boss_night())


## 귀환 보상 고르기 수 (rewards.md 3장): 이긴 전투가 없으면 0, 문지기를 잡은 밤 (밤 지도) · 보스 밤 (고정 전투 런)은 2 — 최대 2
func _picks_for_night(boss: bool) -> int:
	if night_wins <= 0:
		return 0
	return 2 if boss else 1


## 귀환 보상을 다 고른 뒤: 다음 밤으로 (끝났으면 is_finished())
func finish_return() -> void:
	picks_left = 0
	edict_offer.clear()
	boss_killed = false
	gatekeeper_tonight = ""
	spoils_gold_night = false
	night_index += 1
	if not is_finished():
		_begin_night()


func _begin_night() -> void:
	_reset_night_edicts()
	battle_index = 0
	night_wins = 0
	bounty_tonight = false
	spoils_gold_night = false
	gatekeeper_tonight = ""
	lord_hp_penalty = 0
	captives.clear()
	night_done = false
	departed = false
	night_items.clear()
	injured.clear()
	rescued_tonight.clear()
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
	if is_field():
		_apply_stat_bonuses(data)
		_apply_gear(data)
	var list: Array[SkillData] = []
	var carried: Array[SkillData] = battle_skills(base)
	if base.is_lord and dark_growth() and encounter.dark_kind == "":  # 옛 전투로 남은 종류: 옛 카드로
		carried = _old_lord_cards(base, lord_equipped(base))
	for skill in carried:
		list.append(_refined(base, _unique_up(base, skill.upgraded_for(level), level)))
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
	_apply_gear(data)
	if base.is_lord:
		data.max_hp += lord_bonus_hp
	_apply_growth(data)
	return data


## 장비 비교 상자 (C-093): 이 장비를 끼면 (uid) · 이 칸을 비우면 (uid 0 + key) 능력치. 실제 장착은 바꾸지 않음
func preview_gear(unit_id: String, uid: int, key: String = "") -> UnitData:
	var saved: Dictionary = equipped.duplicate(true)
	if uid > 0:
		equip(unit_id, uid)
	elif key != "":
		unequip(unit_id, key)
	var data: UnitData = unit_view(unit_id)
	equipped = saved
	return data


## 이 장비를 끼고 있는 캐릭터 id ("" = 아무도)
func gear_wearer(uid: int) -> String:
	for unit_id: String in equipped:
		if Dictionary(equipped[unit_id]).values().has(uid):
			return unit_id
	return ""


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
	var list: Array = edicts.duplicate()
	for entry: String in edict_set.drawer:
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
	for perk: String in perks.get(data.id, []):
		match perk:
			"hp":
				data.max_hp = roundi(data.max_hp * 1.15)
			"atk":
				data.attack = roundi(data.attack * 1.15)
			"def":
				data.defense += 3
			"beat":
				data.beat = maxf(data.beat - 0.2, 0.8)
	match path_complete(data.id):
		0:
			data.max_hp = roundi(data.max_hp * 1.2)
		1:
			data.attack = roundi(data.attack * 1.2)


## 카드 다듬기 · 특기 「손에 익음」을 스킬에 (C-056): 재사용 −15%씩 · 효과(배율) +20%씩
func _refined(base: UnitData, skill: SkillData) -> SkillData:
	var r: Dictionary = lord_refines.get(skill.id, {}) if base.is_lord else {}
	var cd_cut: int = int(r.get("cd", 0)) + (1 if Array(perks.get(base.id, [])).has("cd") else 0)
	if cd_cut == 0 and int(r.get("pow", 0)) == 0:
		return skill
	var copy: SkillData = skill.duplicate()
	copy.cooldown_sec = skill.cooldown_sec * pow(0.85, cd_cut)
	copy.power = skill.power * pow(1.2, int(r.get("pow", 0)))
	return copy


## 동료 고유 스킬 강화 단계 (C-122): 2 · 6레벨에 자동으로 한 단계씩
func unique_stage(level: int) -> int:
	if dark_growth():  # 새 성장 규칙 (4-4): 2 · 6레벨 자동 강화 없음 (★ 승급이 대신함)
		return 0
	var n: int = 0
	for lv in plan.companion_unique_levels:
		if level >= lv:
			n += 1
	return n


## 고유 스킬에 강화 단계를 적용: 배율 + 0.1씩 (배율이 없는 스킬은 재사용 대기 −10%씩)
func _unique_up(base: UnitData, skill: SkillData, level: int) -> SkillData:
	var n: int = unique_stage(level)
	if base.is_lord or n == 0 or not base.skills.any(func(s: SkillData) -> bool: return s.id == skill.id):
		return skill
	var copy: SkillData = skill.duplicate()
	if skill.power > 0.0:
		copy.power = skill.power + plan.companion_unique_step * n
	else:
		copy.cooldown_sec = skill.cooldown_sec * pow(1.0 - plan.companion_unique_step, n)
	return copy


## 새로 합류하는 동료 · 관리인의 레벨 (C-122): 영주 레벨 − 2, 최소 1. 경험은 그 레벨 0부터
func join_level() -> int:
	return maxi(int(levels.get("lord", 1)) - plan.join_level_gap, 1)


## 그 동료가 아직 안 고른 고르기 (방향 · 특기) 수 — 늦게 합류하면 지나간 고르기가 한꺼번에 (C-122)
func pending_picks(unit_id: String) -> int:
	var n: int = 0
	for lv in range(int(skill_done.get(unit_id, 1)) + 1, int(levels.get(unit_id, 1)) + 1):
		if plan.companion_pick_levels.has(lv) or plan.companion_perk_levels.has(lv):
			n += 1
	return n


## [사연대로 정하기] (C-122): 그 동료의 남은 고르기를 「어울리는 방향」 (동료의 path, 없으면 ①)으로 모두 자동. 칸이 차면 가장 먼저 배운 것을 잊음. 고른 것들의 글
func auto_pick_by_story(unit_id: String) -> PackedStringArray:
	var said: PackedStringArray = []
	var path: int = clampi(int(hunter(unit_id).get("path", 0)), 0, 1)
	var data: UnitData = roster().get(unit_id)
	for i in 20:
		var pick: Dictionary = next_skill_pick()
		if pick.is_empty() or String(pick.unit_id) != unit_id:
			break
		var ids: Array = pick.ids
		var choice: String = String(ids[0])
		for id: String in ids:
			if data != null and data.levelup_skills.has(id) and data.levelup_skills.find(id) / 3 == path:
				choice = id
		var forget: String = ""
		if not choice.begins_with("perk:") and slots_full(unit_id) and not cards_of(unit_id).is_empty():
			forget = cards_of(unit_id)[0]
		if not choose_skill(choice, forget):
			discard_skill_pick()
			continue
		said.append(String(pick_text(unit_id, choice).name))
	return said


## 전투에 들고 가는 스킬 (레벨 강화 전): 동료 = 고유 + 배운 것, 영주 = 장착한 것 (skill-cards.md 6장)
func battle_skills(base: UnitData) -> Array[SkillData]:
	var list: Array[SkillData] = base.skills.duplicate()
	for skill_id: String in cards_of(base.id):
		var skill: SkillData = load_card(skill_id)
		if skill != null:
			list.append(skill)
	if not base.is_lord:
		return list
	var equipped: Array[String] = lord_equipped(base)
	if dark_growth():  # 새 성장 규칙: 장착한 영주 스킬 (지닌 피). 옛 전투로 나갈 때는 party_member가 옛 카드로 바꿔 줌
		var dark_list: Array[SkillData] = []
		for skill in lord_known(base):
			if equipped.has(skill.id):
				dark_list.append(skill)
		dark_list.sort_custom(func(a: SkillData, b: SkillData) -> bool: return equipped.find(a.id) < equipped.find(b.id))
		return dark_list
	return list.filter(func(skill: SkillData) -> bool: return equipped.has(skill.id))


## 칙령 능력치 (C-055): 공격력 %는 더해서 한 번에 곱함
func _apply_edict_stats(data: UnitData) -> void:
	var pct: float = 0.0
	var blood_now: int = territory.blood if territory != null else blood
	var gold_now: int = territory.gold if territory != null else gold
	if data.is_lord:
		pct += edict_value("lord_of_thirst") * floori(blood_now / float(plan.edict_blood_step))  # 갈증의 군주: 영지 피 50마다
		pct += edict_value("hunt_journal")  # 사냥 일지 (쌓인 만큼)
		if battles_tonight == 0:
			pct += edict_value("hungry_night")  # 굶주린 밤: 그날 밤 첫 전투
		if has_edict("blood_pact"):  # 핏빛 계약의 대가: 최대 HP −20%
			data.max_hp = maxi(roundi(data.max_hp * (1.0 - edict_set.value2("blood_pact") / 100.0)), 1)
	else:
		pct += edict_value("blood_oath")  # 피의 서약: 동료 공격력
	if blood_now >= plan.edict_blood_step:
		pct += edict_set.value("blood_feast", CardData.Slot.BATTLE)  # 피의 연회 (전투 칸): 영지 피 50↑
	if territory != null and has_edict("legion_of_dread") and territory.secret.scale_stage() <= -2:
		pct += edict_value("legion_of_dread")  # 공포의 군단: 통치 저울 −50↓ (공포의 길 이하, C-157)
	pct += edict_value("plant_banner")  # 깃발 꽂기 (연 거점만큼, C-297)
	if edict_tag_level("dominion") >= 6:  # 절대 군주: 열린 포탈 거점마다 (C-297)
		pct += minf(plan.edict_dominion6_pct * open_base_count(), plan.edict_dominion6_max)
	if edict_set.has("golden_ledger", CardData.Slot.BATTLE):  # 황금 장부 (전투 칸): 금화 100마다 +1% (10번까지)
		pct += edict_set.value2_all("golden_ledger", CardData.Slot.BATTLE) * mini(floori(gold_now / float(plan.edict_gold_step)), plan.edict_gold_max)
	data.attack = roundi(data.attack * (1.0 + pct / 100.0)) + roundi(edict_set.value2_all("forge_ember", CardData.Slot.BATTLE))  # 대장간 불씨 (전투 칸): +1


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
		if is_field():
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
	return oath_story and night_index > 0


func _rules() -> BattleRules:
	var encounter: EncounterData = current_encounter() if not is_field() and not is_finished() and not is_night_over() else null
	if encounter != null and encounter.rules != null:
		return encounter.rules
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
	if is_field():
		list["lord"] = Units.of("lord")
		for h: Dictionary in hunter_list:
			list[String(h.id)] = Units.of(String(h.id))
		return list
	for i in night_index + 1:
		if i >= plan.night_count():
			break
		for id in plan.night_encounters[i].split("|", false):
			var encounter: EncounterData = load(plan.encounter_path(id))
			for unit in encounter.party:
				list[unit.id] = unit
	return list


## 지금까지 합류한 관리인 (C-099: 전투에 안 나감, 영주 포함). 유닛 id → UnitData
func companion_roster() -> Dictionary:
	var list: Dictionary = {}
	if is_field():  # 영주 + 구해 온 관리인 (C-099: 구출 · 테스트의 recruit)
		list["lord"] = Units.of("lord")
		for unit_id: String in recruited:
			if Units.exists(unit_id) and hunter(unit_id).is_empty():
				list[unit_id] = Units.of(unit_id)
		return list
	return roster()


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
	for id: String in rescued_tonight:  # 이 밤에 구한 사람은 칸과 상관없이 새벽까지 함께 (C-269)
		if not ids.has(id) and not hunter(id).is_empty() and can_go_out(id):
			ids.append(id)
	return ids


# ── 밤 파티 고르기 (C-168) ────────────────────────────

## 서장 동안 늘 동행하는 사람들 (브람 · 새 이야기는 브란도, C-320). 서장이 아니면 없음
func prologue_mates() -> Array[String]:
	var out: Array[String] = []
	if opening == null or not opening.active():
		return out
	for named: String in ([OpeningQuest.BRANN, OpeningQuest.BRAM] if oath_story else [OpeningQuest.BRAM]):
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
		if not oath_told and guild_level() > 0:  # 길드 첫 완공 (C-166): 길드 규칙 첫 줄
			oath_told = true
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
		oath_told = bool(d.get("oath_told", party_slots_known > 0))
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
	oath_told = party_slots_known > 0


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
	encounter.gimmicks = oath_story  # 강한 몹의 고유 장치 (C-260)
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
		_rescue_encounter(encounter, rescue_data(String(request.oath_rescue)))
	add_guest_ally(encounter, String(request.get("guest", "")))  # 서장 몰린 사냥꾼: 브람이 함께 (C-139)
	if encounter.dark_kind != "":  # 결전의 원군 (C-119): 새 전투에서는 전투원으로 함께 섬 (C-260)
		for id: String in encounter.reserve_ids:
			_add_reserve_ally(encounter, id)
	if encounter.finale and oath_story:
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
	encounter.enemy_hp_mult = plan_battle.enemy_hp_mult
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


## 즉결 (C-163): 전투 화면 없이 [자동]으로 끝까지 돌린 전투. 전투 화면과 같은 준비 (전체 명령 · 지휘 열림), 영주 차례 멈춤 없음.
## seed: 테스트에서 같은 시드로 비교 (-1 = 무작위)
func instant_battle(encounter: EncounterData, command: int = -1, seed: int = -1) -> BattleOutcome:
	if encounter.dark_kind != "":  # 새 전투 (C-203 2-11): 「조심스러운 손」으로 끝까지
		var dark_logic: DarkBattleLogic = null
		for i in INSTANT_TRIES if seed < 0 else 1:  # 해골 없는 무리 = 싸우지 않고 이기기 (C-266): 드물게 지면 다시 굴림 (런은 정산 전이라 그대로)
			dark_logic = dark_battle(encounter, seed)
			dark_logic.ai_policy = DarkTypes.Policy.CAREFUL
			dark_logic.run_to_end()
			if dark_logic.get_result() == BattleOutcome.Result.VICTORY:
				break
		return dark_logic
	var logic: BattleLogic = BattleLogic.from_encounter(encounter, self)
	if seed >= 0:
		logic.rng.seed = seed
	else:
		logic.rng.randomize()
	var companions: int = logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord).size()
	logic.command_open = companions >= 2
	logic.appoint_open = guild_level() >= 2
	if logic.command_open and BattleTypes.COMMAND_NAMES.has(command):
		logic.command = command
	logic.turn_stop = false
	logic.auto_lord = true
	logic.start()
	logic.run_to_end()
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
		if slot == -1 and rescued_tonight.has(unit.id):  # 다섯 자리가 찼어도 이 밤에 구한 사람은 함께 (C-269)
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
	encounter.enemy_first = initiative == FieldLogic.Initiative.ENEMY_FIRST
	encounter.bonuses = PackedStringArray(night_bonuses())
	encounter.edicts = edict_battle_values()
	encounter.ambush = initiative == FieldLogic.Initiative.AMBUSH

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
	if oath_story:  # 새 이야기 (C-308): 길드가 없어도 영주 집이 두 칸, 길드는 칸을 늘리는 건물
		var story: PackedInt32Array = _territory_rules().guild_slots_story
		return story[mini(level, story.size() - 1)]
	var table: PackedInt32Array = _territory_rules().guild_slots
	return table[mini(level, table.size()) - 1] if level > 0 else 0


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


static func oath_banner(who: String) -> String:
	return "🩸 %s: 밤의 서약" % who


## 새 동료를 받을 자리가 있나 (길드)
func hunter_room() -> bool:
	return held_hunters() < hunter_cap()


## 길드 자리를 차지하는 동료 수. 새 이야기 (C-259)에서 서약한 1막 다섯은 안 셈 (약속하고 돌려보내지 않게)
func held_hunters() -> int:
	if not oath_story:
		return hunter_list.size()
	return hunter_list.filter(func(h: Dictionary) -> bool: return not oath_done.has(String(h.get("named", "")))).size()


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


## 기다리는 새 동료 처리 (C-121): dismiss_id를 내보내고 받음. ""이면 새 사람을 돌려보냄. 결과 문장
func resolve_waiting(dismiss_id: String) -> String:
	if hunter_waiting.is_empty():
		return ""
	var w: Dictionary = hunter_waiting.pop_front()
	if dismiss_id == "" or hunter(dismiss_id).is_empty():
		return "%s 돌려보냈습니다." % BattleTypes.josa(String(w.name), "을", "를")
	var said: String = dismiss_hunter(dismiss_id)
	add_hunter(int(w.star), String(w.job), String(w.name), String(w.named), Array(w.get("traits", [])))
	return "%s %s %s 새 동료가 되었습니다." % [said, String(w.name), "★".repeat(int(w.star))]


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
		party_notes.append(oath_banner(hunter_name))
	_party_join(id)  # 빈 칸이 있으면 저절로 파티에 (C-168)
	grant_oath(named)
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
			report.append("%s ★★★★★가 계약서를 들고 성에 왔습니다. (%s만 감독)" % [rescue_data(String(a.id)).display_name, TerritoryLogic.building_data(rescue_data(String(a.id)).fit).display_name])
			continue
		if String(a.type) == "sup" or (named_only() and String(a.type) == "hunter"):  # 밤 동료는 이름 있는 다섯뿐: 동료 몫은 관리인으로 (옛 저장에 남은 것도)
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
	if oath_story:  # 새 이야기 (C-308): 관리인은 정해진 사람만
		return
	var r: TerritoryRules = _territory_rules()
	var roll: float = rng.randf()
	if roll < r.lost_sup_chance:
		territory.arrivals.append({"type": "sup", "star": 1, "why": "길 잃은 사람"})
	elif roll < r.lost_sup_chance + r.lost_hunter_chance:
		territory.arrivals.append({"type": "sup" if named_only() else "hunter", "star": 1 if named_only() else 2, "why": "길 잃은 사람"})


## 직업 틀 유닛 id (모험가면 그 직업의 틀, 아니면 그대로): 방향 이름 등 유닛별 표를 찾을 때
func template_of(unit_id: String) -> String:
	var h: Dictionary = hunter(unit_id)
	return String(_territory_rules().hunter_jobs.get(h.job, unit_id)) if not h.is_empty() else unit_id

func hunter(id: String) -> Dictionary:
	for h: Dictionary in hunter_list:
		if String(h.id) == id:
			return h
	return {}


## 특성 이름 줄
func hunter_trait_names(id: String) -> String:
	var names: Array[String] = []
	for t: String in hunter(id).get("traits", []):
		names.append(String(_territory_rules().hunter_traits.get(t, {}).get("name", t)))
	return " · ".join(names)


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
	unit.talent_branch = String(h.get("branch", ""))  # 사연에서 고른 갈래 (★과 상관없음, C-330)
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
	return territory.day >= (territory.rules.oath_cellar_day if oath_story else territory.rules.cellar_day)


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
		var rd: RescueData = rescue_data(unit_id)
		if Units.exists(unit_id) or rd == null or rd.kind != "sup":
			continue
		if not sup_traits.has(unit_id):
			sup_traits[unit_id] = TerritoryLogic.roll_sup_traits(territory.rules, rd.star, rng)
		info[unit_id] = {"name": rd.display_name, "star": rd.star, "traits": sup_traits[unit_id].duplicate(), "level": levels.get(unit_id, 1), "exp": int(sup_exp.get(unit_id, 0)),
			"kin": false, "fatigue": fatigue.get(unit_id, 0), "injured": false, "loyalty": int(loyalty.get(unit_id, 100))}
	for s: Dictionary in sup_list:  # 무작위 감독 ★1~3 (C-099)
		var sid: String = String(s.id)
		info[sid] = {"name": s.name, "star": int(s.star), "fit": Array(s.fit), "traits": Array(s.traits), "level": levels.get(sid, 1), "exp": int(sup_exp.get(sid, 0)),
			"master": String(s.get("master", "")), "effect_kind": rescue_data(String(s.master)).effect_kind if s.has("master") else "", "effect_value": rescue_data(String(s.master)).effect_value if s.has("master") else 0.0,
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
const HEAVY_ARMOR_JOBS: Array[String] = ["warrior", "berserker"]
## 고급·희귀 제작 장비의 옵션 (equipment.md 4장 "정해진 값", 임시값): 무기 출혈 10%, 갑옷 HP +5%
const GRADE_OPTIONS: Dictionary = {"weapon": "bleed_10", "armor": "hp_pct_5"}


## 장신구 얻기 (C-056, 밤에서만): 같은 것을 또 얻으면 「+」. 결과 문장
func add_trinket(id: String) -> String:
	for g in gear:
		if g.id == id:
			g.plus = int(g.plus) + 1
			return "장신구 「%s」 +%d" % [gear_data(g).display_name, int(g.plus)]
	var made: Dictionary = add_gear(id)
	return "장신구 %s 얻었다 (해 질 녘에 끼움)" % BattleTypes.josa("「%s」" % gear_data(made).display_name, "을", "를")


## 장신구 하나 무작위 (source: chest 보물 · boss 보스). 없으면 ""
func random_trinket(source: String = "") -> String:
	var list: Array[String] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			if data.slot == EquipmentData.Slot.ACCESSORY and (source == "" or data.source == source):
				list.append(data.id)
	return list[rng.randi_range(0, list.size() - 1)] if not list.is_empty() else ""


func add_gear(id: String, grade: int = BattleTypes.Grade.COMMON, label: String = "") -> Dictionary:
	var g: Dictionary = {"uid": next_gear_uid, "id": id, "grade": grade, "plus": 0, "element": "", "fails": 0, "label": label}
	next_gear_uid += 1
	gear.append(g)
	return g


func gear_by_uid(uid: int) -> Dictionary:
	for g in gear:
		if g.uid == uid:
			return g
	return {}


static func gear_data(g: Dictionary) -> EquipmentData:
	return kept("res://data/equipment/%s.tres" % g.id)


## 데이터 파일을 처음 한 번만 읽고 기억 (C-233). 없는 파일은 null. 모두가 같은 객체를 나눠 쓰므로 고치려면 duplicate() 뒤에
static var _kept: Dictionary = {}


static func kept(path: String) -> Resource:
	if not _kept.has(path):
		_kept[path] = load(path) if ResourceLoader.exists(path) else null
	return _kept[path]


static func slot_key(data: EquipmentData) -> String:
	return SLOT_KEYS[data.slot]


## 화면용 이름: "명품 철 칼 +3 (화염)"
func gear_name(g: Dictionary) -> String:
	var data: EquipmentData = gear_data(g)
	var text: String = ("%s " % g.label if g.label != "" else "") + data.display_name
	if g.plus > 0:
		text += " +%d" % g.plus
	if g.element != "":
		text += " (%s)" % BattleTypes.element_name(BattleTypes.ELEMENT_IDS[g.element])
	return text


## 이 캐릭터가 이 장비를 못 끼는 이유 ("" = 가능)
func equip_block_reason(unit_id: String, g: Dictionary) -> String:
	var unit: UnitData = Units.of(unit_id)
	var data: EquipmentData = gear_data(g)
	var job: String = "lord" if unit.is_lord else unit.job
	match data.slot:
		EquipmentData.Slot.WEAPON:
			var group: String = "melee" if unit.is_lord else WEAPON_GROUPS.get(job, "melee")
			if data.group != group:
				return "무기군이 다름"
			if unit.is_lord and String(g.element) == "silver":
				return "은 무기는 영주가 못 쥠"
		EquipmentData.Slot.ARMOR:
			return "갑옷 없음 (장비는 무기 1 + 장신구 1, C-056)"
		EquipmentData.Slot.ACCESSORY:
			if data.id == "tax_abacus" and job != "buffer":
				return "버퍼 전용"
	return ""


func equip(unit_id: String, uid: int) -> bool:
	var g: Dictionary = gear_by_uid(uid)
	if g.is_empty() or equip_block_reason(unit_id, g) != "":
		return false
	for other: String in equipped:  # 다른 사람이 끼고 있었으면 벗김
		for key: String in equipped[other].keys():
			if equipped[other][key] == uid:
				equipped[other].erase(key)
	var slots: Dictionary = equipped.get(unit_id, {})
	slots[slot_key(gear_data(g))] = uid
	equipped[unit_id] = slots
	return true


func unequip(unit_id: String, key: String) -> void:
	if equipped.has(unit_id):
		equipped[unit_id].erase(key)


func equipped_gear(unit_id: String, key: String) -> Dictionary:
	return gear_by_uid(equipped.get(unit_id, {}).get(key, 0))


## 장비 능력치를 전투 데이터에 (equipment.md 3·5장)
func _apply_gear(data: UnitData) -> void:
	var weapon: Dictionary = equipped_gear(data.id, "weapon")
	if not weapon.is_empty():
		var w: EquipmentData = gear_data(weapon)
		data.attack += w.attack + weapon.plus
		var basic: SkillData = data.basic_attack.duplicate()
		if weapon.element != "":
			# 기본 공격·반격은 무기 속성을 따름
			basic.element = BattleTypes.ELEMENT_IDS[weapon.element]
			if weapon.element == "silver" and data.is_lord:
				data.self_damage_pct = 2  # 은 무기를 쥔 영주: 매 턴 최대 HP 2%
		if weapon.grade >= BattleTypes.Grade.UNCOMMON:
			var effects: Array[SkillEffect] = basic.effects.duplicate()
			effects.append(SkillEffect.make(BattleTypes.Effect.BLEED, 0, 3, 0.1))
			basic.effects = effects
		data.basic_attack = basic
	var armor: Dictionary = {}  # 갑옷 없음 (C-056): 옛 저장의 갑옷은 무시
	if not armor.is_empty():
		var a: EquipmentData = gear_data(armor)
		data.max_hp += a.hp + 5 * armor.plus
		data.defense += a.defense + (1 if armor.plus >= 2 else 0) + (1 if armor.plus >= 4 else 0)
		if armor.grade >= BattleTypes.Grade.UNCOMMON:
			data.max_hp = roundi(data.max_hp * 1.05)
	var accessory: Dictionary = equipped_gear(data.id, "accessory")
	if not accessory.is_empty():
		var option: String = gear_data(accessory).option
		var options: PackedStringArray = data.gear_options.duplicate()  # 동료 특성 (h_*)은 그대로 두고 장신구 효과를 더함
		options.append(option)
		data.gear_options = options
		data.max_hp = roundi(data.max_hp * (1.0 + 0.05 * int(accessory.plus)))  # 장신구 「+」: 최대 HP +5%씩 (C-056 임시)
		match option:  # 능력치 장신구 (C-056)
			"max_hp_15":
				data.max_hp = roundi(data.max_hp * 1.15)
			"def_3":
				data.defense += 3
			"night_atk_10":
				data.attack = roundi(data.attack * 1.1)
			"basic_attack_bleed_50":
				var b2: SkillData = data.basic_attack.duplicate()
				var fx: Array[SkillEffect] = b2.effects.duplicate()
				fx.append(SkillEffect.make(BattleTypes.Effect.BLEED, 0, 15, 0.5))
				b2.effects = fx
				data.basic_attack = b2
			"battle_start_def_5_no_counter":
				data.defense += 5
	var own: ExclusiveData = exclusive_of(data.id)  # 동료 전용 아이템 (C-264): 전투가 id로 읽음
	if own != null:
		var with_own: PackedStringArray = data.gear_options.duplicate()
		with_own.append(own.id)
		data.gear_options = with_own


# ── 동료 전용 아이템 (C-264) ───────────────────────────

## 전용 아이템을 쓰는 런인가: 새 이야기 (C-228), 또는 재료를 받은 테스트 영지
func exclusive_open() -> bool:
	return oath_story or not exclusives.is_empty()


## 핵심 재료를 줌 (동료마다 한 번). named = hunters.csv id. 정해진 전투를 이겼을 때 · 놓친 동료가 찾아올 때 둘 다 불러도 됨. 새로 줬으면 true
func give_exclusive_core(named: String) -> bool:
	if not oath_story or exclusives.has(named) or ExclusiveData.of_owner(named) == null:
		return false
	exclusives[named] = "core"
	return true


func exclusive_made(named: String) -> bool:
	return String(exclusives.get(named, "")) == "made"


## 이 캐릭터 (유닛 id)가 낀 전용 아이템. 없으면 null
func exclusive_of(unit_id: String) -> ExclusiveData:
	var named: String = String(hunter(unit_id).get("named", "")) if not exclusives.is_empty() else ""
	return ExclusiveData.of_owner(named) if named != "" and exclusive_made(named) else null


## 대장간에 보일 전용 아이템: 합류한 동료의 것 + 재료를 이미 가진 것
func exclusive_list() -> Array[ExclusiveData]:
	var list: Array[ExclusiveData] = []
	for item_id: String in ExclusiveData.ALL:
		var data: ExclusiveData = ExclusiveData.of(item_id)
		if exclusive_open() and data != null and (exclusives.has(data.owner) or _has_named(data.owner)):
			list.append(data)
	return list


func _has_named(named: String) -> bool:
	return hunter_list.any(func(h: Dictionary) -> bool: return String(h.get("named", "")) == named)


## 못 만드는 이유 ("" = 가능). 핵심 재료가 없으면 얻는 곳
func exclusive_block_reason(data: ExclusiveData) -> String:
	if exclusive_made(data.owner):
		return "만들었음"
	if not exclusives.has(data.owner):
		return "%s 필요: %s" % [data.core, data.core_from]
	if not _has_named(data.owner):
		return "%s 아직 합류하지 않음" % BattleTypes.josa(data.owner_name, "이", "가")
	var no_smith: String = territory.smithy_block() if territory != null else "대장간이 필요"  # 주인도 있어야 (C-281)
	if no_smith != "":
		return no_smith
	for key: String in data.cost:
		if territory.available(key) < int(data.cost[key]):
			return "%s 부족 (%d 필요)" % [TerritoryLogic.resource_name(key), int(data.cost[key])]
	return ""


## 대장간에서 만듦: 바로 완성 · 그 동료에게 바로 끼워짐
func craft_exclusive(data: ExclusiveData) -> bool:
	if exclusive_block_reason(data) != "":
		return false
	territory.pay(data.cost)
	exclusives[data.owner] = "made"
	return true


## 강화 성공 확률 (C-056: +1~+3 실패 없음)
func enhance_chance(g: Dictionary) -> float:
	return 0.0 if int(g.plus) >= _territory_rules().enhance_max else 1.0


## 강화 금화: +n마다 20, 드워프식 용광로 (설계도, C-054)가 있으면 −30%
func enhance_gold(g: Dictionary) -> int:
	var cost: int = int(g.plus) * _territory_rules().enhance_gold_per_plus
	if territory != null and territory.count_built("blast_furnace") > 0:
		cost = ceili(cost * (1.0 - _territory_rules().furnace_enhance_cut - territory.level_bonus("blast_furnace", 0, "blast_enhance")))
	return cost


func enhance_block_reason(g: Dictionary) -> String:
	var rules: TerritoryRules = _territory_rules()
	var no_smith: String = territory.smithy_block() if territory != null else "대장간이 필요"  # 주인도 있어야 (C-281)
	if no_smith != "":
		return no_smith
	if gear_data(g).slot == EquipmentData.Slot.ACCESSORY:
		return "장신구는 강화 없음"
	if g.plus >= rules.enhance_max:
		return "최대 +%d" % rules.enhance_max
	if not territory.research.upgrade_open("smithy_enhance"):  # 연구 「담금질」 (C-280)
		return territory.research.need_text("smithy_enhance")
	if territory.items.get("temper_stone", 0) < 1:
		return "강화석 부족"
	if territory.gold < enhance_gold(g):
		return "금화 부족"
	return ""


## 강화 한 번 (강화석 1 + 금화 현재 강화 × 20). 실패해도 단계는 그대로. 결과 문장
func enhance(uid: int) -> String:
	var g: Dictionary = gear_by_uid(uid)
	var reason: String = enhance_block_reason(g)
	if reason != "":
		return reason
	var chance: float = enhance_chance(g)
	territory.items["temper_stone"] -= 1
	territory.gold -= enhance_gold(g)
	if rng.randf() < chance:
		g.plus += 1
		g.fails = 0
		if territory.special_on("smithy", "blacksmith") and territory.masterwork_day != territory.day and g.plus < _territory_rules().enhance_max \
				and gear_data(g).slot == EquipmentData.Slot.WEAPON:  # 볼크 감독 걸작: 무기 강화 하루 1번 +1 더 (C-052)
			g.plus += 1
			territory.masterwork_day = territory.day
			return "강화 성공 + 볼크의 걸작! %s" % gear_name(g)
		return "강화 성공! %s" % gear_name(g)
	g.fails += 1
	return "강화 실패… (확률 %d%%, 다음엔 +%d%%p)" % [roundi(chance * 100), roundi(g.fails * _territory_rules().enhance_fail_bonus * 100)]


func element_block_reason(g: Dictionary, element: String) -> String:
	var rules: TerritoryRules = _territory_rules()
	var no_smith: String = territory.smithy_block() if territory != null else "대장간이 필요"  # 주인도 있어야 (C-281)
	if no_smith != "":
		return no_smith
	if gear_data(g).slot != EquipmentData.Slot.WEAPON:
		return "무기만"
	if g.plus < rules.element_min_plus:
		return "+%d부터" % rules.element_min_plus
	if not territory.research.upgrade_open("weapon_element"):  # 연구 「속성 새김」 (C-280)
		return territory.research.need_text("weapon_element")
	var cost: String = rules.element_costs[element]
	var item: String = cost.get_slice(":", 0)
	var amount: int = int(cost.get_slice(":", 1))
	var have: int = territory.blood if item == "blood" else territory.items.get(item, 0)
	if have < amount:
		return "%s %d 필요" % [TerritoryLogic.resource_name(item), amount]
	return ""


## 속성 부여 (+3부터, 바꾸면 덮어씀)
func add_element(uid: int, element: String) -> bool:
	var g: Dictionary = gear_by_uid(uid)
	if element_block_reason(g, element) != "":
		return false
	var cost: String = _territory_rules().element_costs[element]
	var item: String = cost.get_slice(":", 0)
	var amount: int = int(cost.get_slice(":", 1))
	if item == "blood":
		territory.blood -= amount
	else:
		territory.items[item] -= amount
	g.element = element
	return true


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
		add_gear(made.id, made.grade, made.label)
	territory.finished_gear.clear()
	collect_bought_gear()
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
	var list: Array[String] = territory.night_bonuses() if territory != null else []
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


## 동료가 배운 스킬 칸 (skill-cards.md 6장): 1, 4레벨부터 2 (C-122) (혈족 회랑이 있으면 혈족 +1, C-011). 영주는 배우는 수에 제한 없음 (장착 칸이 따로)
func card_slots(unit_id: String) -> int:
	if unit_id == "lord":
		return 999
	var extra: int = 1 if kin.has(unit_id) and territory != null and territory.count_on("kin_gallery") > 0 else 0
	if int(levels.get(unit_id, 1)) >= plan.companion_extra_slot_level and not dark_growth():  # 새 성장 규칙 (4-4): 스킬 칸 +1 없음
		extra += 1
	return plan.companion_learned_slots + extra


## 영주가 뒷줄에 서나 (C-125): 고른 자리가 뒷줄이고 레벨이 됨
func lord_back() -> bool:
	return lord_row == "back" and lord_back_open()


func lord_back_open() -> bool:
	return int(levels.get("lord", 1)) >= plan.lord_back_level


## 튜토리얼 첫 스킬 카드 (C-125): 매혹의 눈을 배우고 3번 칸에 끼움 (밤 사냥 중이어도). 이미 알면 아무것도 안 함
func grant_first_card() -> bool:
	var first_id: String = DarkBattleLogic.load_rules().prologue_skill if dark_growth() else plan.first_card  # 새 성장 규칙: 서장에서 얻는 것은 「속삭임」 (3-1)
	if first_id == "" or cards_of("lord").has(first_id) or load_card(first_id) == null:
		return false
	if dark_growth() and lord_known().any(func(s: SkillData) -> bool: return s.id == first_id):  # 서장을 건너뛴 런은 이미 가짐
		return false
	var list: Array = cards.get("lord", [])
	list.append(first_id)
	cards["lord"] = list
	var equipped: Array[String] = lord_equipped()
	equipped.erase(first_id)
	if equipped.size() >= lord_equip_slots():
		equipped.resize(lord_equip_slots() - 1)
	equipped.insert(mini(plan.first_card_slot, equipped.size()), first_id)
	lord_loadout = equipped
	first_card_new = first_id
	return true


## 밤의 서약 (C-228): 이름 있는 1막 동료가 합류하면 그 사람과 맺은 서약으로 잃었던 스킬 하나를 돌려받음. 부르는 곳은 add_hunter 하나.
## 장착 칸이 비었으면 바로 끼우고, 찼으면 알림만. 이미 알면 아무것도 안 함. 돌려받은 스킬 id ("" = 없음)
func grant_oath(named: String) -> String:
	if not oath_story or named == "":
		return ""
	var data: RescueData = rescue_data(named)
	if data == null or data.oath_skill == "" or oath_done.has(named):
		return ""
	oath_done.append(named)
	if lord_known().any(func(s: SkillData) -> bool: return s.id == data.oath_skill):
		return ""
	var list: Array = cards.get("lord", [])
	list.append(data.oath_skill)
	cards["lord"] = list
	_auto_equip("lord", data.oath_skill)
	if not lord_equipped().has(data.oath_skill):
		var skill_name: String = load_card(data.oath_skill).display_name
		party_notes.append("「%s」%s 돌아왔습니다. 장착 칸이 찼으니 출발 준비에서 낄 수 있어요" % [skill_name, BattleTypes.josa(skill_name, "이", "가").trim_prefix(skill_name)])
	oath_scenes.append(named)
	return data.oath_skill


## 브람의 서약이 속삭임이던 저장 (C-267 전): 한 획으로 바꿈. 속삭임은 다음 동료 브란이 돌려주니, 둘 다 만난 뒤면 그대로
func _swap_bram_oath() -> void:
	var known: Array = cards.get("lord", [])
	if not oath_story or not oath_done.has("h_bram") or oath_done.has("h_brann") or known.has("dh_stroke") or not known.has("dh_whisper"):
		return
	known[known.find("dh_whisper")] = "dh_stroke"
	if lord_loadout.has("dh_whisper"):
		lord_loadout[lord_loadout.find("dh_whisper")] = "dh_stroke"


## 서약 순서를 바꾸기 전 저장 (C-320 전): 이미 서약한 사람이 이제 돌려주는 스킬이 없으면 그것도 줌 (전에 받은 스킬은 그대로)
func _fill_oath_skills() -> void:
	if not oath_story:
		return
	for named: String in oath_done:
		var data: RescueData = rescue_data(named)
		if data == null or data.oath_skill == "" or lord_known().any(func(s: SkillData) -> bool: return s.id == data.oath_skill):
			continue
		(cards.get_or_add("lord", []) as Array).append(data.oath_skill)
		_auto_equip("lord", data.oath_skill)


## 서약으로만 돌려받는 스킬 id들 (레벨업 고르기에서 늘 빠짐, C-228)
static func oath_skill_ids() -> Array[String]:
	if _oath_ids.is_empty():
		for file_name in DirAccess.get_files_at("res://data/rescues"):
			var data: RescueData = load("res://data/rescues/" + file_name.trim_suffix(".remap")) as RescueData
			if data != null and data.oath_skill != "":
				_oath_ids.append(data.oath_skill)
	return _oath_ids


## 영주 스킬 장착 칸: 4, 영주 각성 ② (C-050) +1
func lord_equip_slots() -> int:
	return plan.lord_equip_slots + (1 if awakening >= 2 else 0)


## 밤 동료는 이름 있는 1막 다섯뿐인가 (C-203 4-1 · 4-6, 사용자 확정): 무작위 ★1 ~ 3 모험가가 오던 길 (면접 · 길 잃은 사람 · 포로 설득 ·
## 찾아온 사람 · 무작위 영입 쪽지)은 관리인만 줌. 새 성장 규칙과 같은 스위치 (옛 규칙 테스트는 그대로)
static func named_only() -> bool:
	return DarkBattleLogic.switched("night")


## 새 성장 규칙 (C-203 단계 3)을 쓰나: 새 전투로 넘긴 런 (스위치 night). 영주 스킬 15 · 레벨 상한 12 · 동료 방향 고르기 없음.
## 스위치를 끈 테스트 (옛 전투 기준)는 옛 규칙 그대로. 단계 6에서 스위치와 함께 이 갈림을 지움
func dark_growth() -> bool:
	return DarkBattleLogic.switched("night")


## 1막 레벨 상한 (C-203 8-7: 12. 옛 규칙 8)
func level_cap() -> int:
	return DarkBattleLogic.load_rules().level_cap if dark_growth() else _rules().max_level


## 이 캐릭터가 오를 수 있는 최대 레벨: 영주 = 상한, 동료 = 영주 레벨까지 (C-203 8-7)
func level_cap_of(unit_id: String) -> int:
	if unit_id == "lord" or not dark_growth():
		return level_cap()
	return mini(level_cap(), int(levels.get("lord", 1)))


## 화면용 (런 없이): 지금 규칙의 레벨 상한
static func level_cap_now() -> int:
	if DarkBattleLogic.switched("night"):
		return DarkBattleLogic.load_rules().level_cap
	return (load("res://data/battle/rules.tres") as BattleRules).max_level


## 옛 영주 카드 id → 새 스킬 id (3-1 표. 모르는 id는 "")
static func new_lord_skill(old_id: String) -> String:
	var dark_rules: DarkRules = DarkBattleLogic.load_rules()
	if dark_rules.lord_skill_ids.has(old_id):
		return old_id
	return String(dark_rules.old_card_map.get(old_id, ""))


## 옛 저장의 영주 카드 값을 새 스킬로 (8-8): 배운 카드 · 장착 · 카드 다듬기. 없는 id는 버리고, 다 사라지면 시작 2장으로 (lord_known이 채움)
func migrate_lord_cards() -> void:
	if not dark_growth():
		return
	var learned: Array = []
	for id in cards.get("lord", []):
		var mapped: String = new_lord_skill(String(id))
		if mapped != "" and not learned.has(mapped) and not lord_start_skills().has(mapped):
			learned.append(mapped)
	cards["lord"] = learned
	var loadout: Array[String] = []
	for id in lord_loadout:
		var mapped: String = new_lord_skill(String(id))
		if mapped != "" and not loadout.has(mapped):
			loadout.append(mapped)
	lord_loadout = loadout
	var refines: Dictionary = {}
	for id: String in lord_refines:
		var mapped: String = id if id == SNATCH else new_lord_skill(id)
		if mapped != "" and not refines.has(mapped):
			refines[mapped] = lord_refines[id]
	lord_refines = refines


## 옛 저장의 이름 있는 1막 동료 (옛 ★4)를 승급 단계로 (C-203 4-1 · 8-8): ★이 1막 상한 3보다 높으면 합류 ★로 내림 (사연은 처음부터).
## 무작위 동료 · 뒤 막 동료는 그대로 둠 (싸우기는 함, 사연 없음)
func migrate_hunters() -> void:
	if not named_only():
		return
	var changed: bool = false
	for h: Dictionary in hunter_list:
		var data: RescueData = rescue_data(String(h.get("named", ""))) if String(h.get("named", "")) != "" else null
		if data != null and data.kind == "hunter" and data.act == 1 and int(h.get("star", 1)) != data.join_star:  # ★은 합류한 그대로 (C-330), 고른 갈래는 남음
			h["star"] = data.join_star
			changed = true
	if changed:
		_refresh_hunter_units()


## 옛 전투로 남은 종류 (서장 · 강한 몹 · 결전 · 교단 · 낮 사건)에 나갈 때: 장착한 새 스킬에 맞는 옛 카드들 (없으면 옛 시작 2장). 단계 6에서 지움
func _old_lord_cards(base: UnitData, equipped: Array[String]) -> Array[SkillData]:
	var dark_rules: DarkRules = DarkBattleLogic.load_rules()
	var list: Array[SkillData] = []
	for new_id in equipped:
		for old_id: String in dark_rules.old_card_map:
			if String(dark_rules.old_card_map[old_id]) == new_id:
				var card: SkillData = load_card(old_id)
				if card != null and not list.has(card):
					list.append(card)
				break
	return list if not list.is_empty() else base.skills.duplicate()


## 처음부터 아는 영주 스킬. 새 이야기는 없음: 낚아채기만으로 시작하고, 첫 스킬은 브람의 서약 (한 획)
func lord_start_skills() -> Array:
	return [] if oath_story else Array(DarkBattleLogic.load_rules().start_skills)


## 영주가 아는 스킬 (기본 2 + 배운 것). 새 성장 규칙이면 영주 스킬 15 가운데 시작 2 + 배운 것 (C-203 3-1)
func lord_known(lord: UnitData = null) -> Array[SkillData]:
	if dark_growth():
		var dark_list: Array[SkillData] = []
		var ids: Array = lord_start_skills()
		var gift: String = DarkBattleLogic.load_rules().prologue_skill if not oath_story else ""
		if gift != "" and opening != null and opening.skipped:  # 서장을 건너뛴 런 (옛 저장 · 중간부터 시작): 서장에서 얻는 「속삭임」을 이미 가진 것으로
			ids.insert(mini(1, ids.size()), gift)
		for id in cards.get("lord", []):
			var mapped: String = new_lord_skill(String(id))
			if mapped != "" and not ids.has(mapped):
				ids.append(mapped)
		for id: String in ids:
			var dark_skill: SkillData = load_card(id)
			if dark_skill != null:
				dark_list.append(dark_skill)
		return dark_list
	if lord == null:
		lord = load("res://data/units/lord.tres")
	var list: Array[SkillData] = lord.skills.duplicate()
	for skill_id: String in cards_of(lord.id):
		var skill: SkillData = load_card(skill_id)
		if skill != null:
			list.append(skill)
	return list


## 영주 장착 스킬 id: 고른 것 중 아는 것, 칸만큼. 아무것도 안 골랐으면 아는 것 앞에서부터
func lord_equipped(lord: UnitData = null) -> Array[String]:
	var known: Array[String] = []
	for skill in lord_known(lord):
		known.append(skill.id)
	var source: Array[String] = lord_loadout if not lord_loadout.is_empty() else known
	var result: Array[String] = []
	for skill_id in source:
		if known.has(skill_id) and not result.has(skill_id) and result.size() < lord_equip_slots():
			result.append(skill_id)
	return result


## 영주 스킬 장착 켜기 · 끄기 (낮 상태창 · 해 질 녘, C-093). 칸이 차 있으면 못 켬. 밤 사냥 중엔 못 바꿈. 성공하면 true
func set_lord_equip(skill_id: String, on: bool) -> bool:
	if loadout_locked():
		return false
	var equipped: Array[String] = lord_equipped()
	if on:
		if equipped.has(skill_id) or equipped.size() >= lord_equip_slots():
			return false
		if not lord_known().any(func(s: SkillData) -> bool: return s.id == skill_id):
			return false
		equipped.append(skill_id)
	else:
		if not equipped.has(skill_id) or equipped.size() <= 1:
			return false
		equipped.erase(skill_id)
	lord_loadout = equipped
	return true


## 밤 사냥 중 (출발 ~ 귀환): 영주 스킬을 못 바꿈 (C-093)
func loadout_locked() -> bool:
	return departed and not night_done


## 상태창 스킬 동그라미 (C-093): 이 스킬을 칸 at에 — 빈 칸(at ≥ 장착 수)이면 뒤에 붙이고, 찬 칸이면 그 스킬과 바꿈 (이미 낀 스킬이면 두 칸 자리 바꿈). 성공하면 true
func place_lord_skill(skill_id: String, at: int) -> bool:
	if loadout_locked() or at < 0 or at >= lord_equip_slots():
		return false
	if not lord_known().any(func(s: SkillData) -> bool: return s.id == skill_id):
		return false
	var list: Array[String] = lord_equipped()
	var from: int = list.find(skill_id)
	if at >= list.size():
		if from >= 0:
			return false  # 이미 끼고 있음
		list.append(skill_id)
	elif from >= 0:
		list[from] = list[at]
		list[at] = skill_id
	else:
		list[at] = skill_id
	lord_loadout = list
	return true


# ── 레벨업 스킬 (skill-cards.md 4장, C-047) ───────────

## 다음에 고를 레벨업 스킬 {unit_id, level, ids}. 없으면 {}. 동료는 홀수 레벨 (3 · 5 · 7 방향, 8 특기 — C-122), 영주는 매 레벨.
## 후보가 없거나 1개뿐인 고비는 여기서 저절로 처리하고 skill_notes에 한 줄 (귀환 정산에서 모아서 부름)
func next_skill_pick() -> Dictionary:
	if not skill_offer.is_empty():
		return skill_offer
	var boss_pick: Dictionary = _boss_skill_pick()
	if not boss_pick.is_empty():
		skill_offer = boss_pick
		return skill_offer
	var team: Dictionary = roster()
	var order: Array = team.keys()  # 귀환 화면 순서 (C-129): 영주 → 동료 (이번 레벨업) → 새로 합류한 동료의 지나간 고르기
	order.sort_custom(func(a: String, b: String) -> bool: return _pick_rank(a) < _pick_rank(b))
	for unit_id: String in order:
		var data: UnitData = team[unit_id]
		var level: int = int(levels.get(unit_id, 1))
		for lv in range(int(skill_done.get(unit_id, 1)) + 1, level + 1):
			if data.is_lord and oath_story and not DarkBattleLogic.load_rules().lord_pick_levels.has(lv):  # 새 이야기 (C-228): 2 · 4 · 6 · 8 · 10레벨에만 고름
				skill_done[unit_id] = lv
				continue
			if data.is_lord and oath_story and dark_growth():  # 새 이야기 (C-308): 레벨업은 새 스킬이 아니라 가진 스킬 · 낚아채기가 세짐 (새 스킬은 서약 · 경계 강적에서만)
				skill_offer = {"unit_id": unit_id, "level": lv, "ids": _refine_offer()}
				return skill_offer
			if not data.is_lord and not oath_story and plan.companion_perk_levels.has(lv):  # 특기 (C-056): 2장 중 1장
				var options: Array = PERKS.keys().filter(func(k: String) -> bool: return not Array(perks.get(unit_id, [])).has(k))
				_shuffle(options)
				if options.size() >= 1:
					skill_offer = {"unit_id": unit_id, "level": lv, "ids": options.slice(0, 2).map(func(k: String) -> String: return "perk:" + k)}
					return skill_offer
				skill_done[unit_id] = lv
				continue
			if not data.is_lord and dark_growth():  # 새 성장 규칙 (4-4): 동료는 3 · 5 · 7 방향 고르기 · 2 · 6 자동 강화 · 스킬 칸 +1이 없음 (8레벨 특기만, 위에서)
				skill_done[unit_id] = lv
				continue
			if not data.is_lord and not plan.companion_pick_levels.has(lv):
				skill_done[unit_id] = lv
				if plan.companion_unique_levels.has(lv):  # 짝수 자동 강화는 한 줄 알림 (C-129)
					skill_notes.append("%s Lv%d · 고유 스킬 강화" % [data.display_name, lv])
				elif lv == plan.companion_extra_slot_level:
					skill_notes.append("%s Lv%d · 스킬 칸 +1" % [data.display_name, lv])
				continue
			if not data.is_lord and data.levelup_skills.size() >= 6:  # 방향 ① vs ② (C-056): 그 단계의 두 장
				var tier: int = plan.companion_pick_levels.find(lv)
				var pair: Array[String] = []
				for path in 2:
					var sid: String = data.levelup_skills[path * 3 + tier]
					if not cards_of(unit_id).has(sid):
						pair.append(sid)
				if not pair.is_empty():
					skill_offer = {"unit_id": unit_id, "level": lv, "ids": pair}
					return skill_offer
				skill_done[unit_id] = lv
				continue
			var candidates: Array[String] = []
			var pool: Array = Array(data.levelup_skills)
			var offer_size: int = plan.skill_offer_size
			if data.is_lord and dark_growth():  # 영주 스킬 15 가운데 아직 모르는 것에서 3개 중 1개 (3-1)
				var known_ids: Array = lord_known().map(func(s: SkillData) -> String: return s.id)
				pool = Array(DarkBattleLogic.load_rules().lord_skill_ids).filter(func(id: String) -> bool: return not known_ids.has(id) and not (oath_story and oath_skill_ids().has(id)))
				offer_size = DarkBattleLogic.load_rules().lord_offer_size
			for skill_id: String in pool:
				if not cards_of(unit_id).has(skill_id):
					candidates.append(skill_id)
			if candidates.size() >= 2 or (candidates.size() == 1 and not data.is_lord):
				_shuffle(candidates)
				skill_offer = {"unit_id": unit_id, "level": lv, "ids": candidates.slice(0, offer_size)}
				return skill_offer
			skill_done[unit_id] = lv
			if candidates.size() == 1:  # 영주: 하나 남으면 바로 배움
				learn(unit_id, candidates[0])
				_auto_equip(unit_id, candidates[0])
				skill_notes.append("%s Lv%d: %s 배웠다." % [data.display_name, lv, BattleTypes.josa("「%s」" % load_card(candidates[0]).display_name, "을", "를")])
			elif data.is_lord:  # 다 배웠으면 카드 다듬기 (C-056): 아는 카드 하나 — 재사용 −15% 또는 효과 +20%
				var known: Array[SkillData] = lord_known()
				if not known.is_empty():
					var card: SkillData = known[rng.randi_range(0, known.size() - 1)]
					skill_offer = {"unit_id": unit_id, "level": lv, "ids": ["refine_cd:" + card.id, "refine_pow:" + card.id]}
					return skill_offer
	return {}


## 영주 레벨업 3장 (C-308): 아는 스킬 둘까지 (재사용 또는 효과) + 낚아채기 강화로 채움
func _refine_offer() -> Array[String]:
	var ids: Array[String] = []
	var known: Array = lord_known()
	_shuffle(known)
	for skill: SkillData in known.slice(0, 2):
		ids.append(("refine_cd:" if rng.randf() < 0.5 else "refine_pow:") + skill.id)
	var ups: Array = ["refine_cd:" + SNATCH, "refine_pow:" + SNATCH]
	if int((lord_refines.get(SNATCH, {}) as Dictionary).get("blood", 0)) == 0:  # 피 +1은 한 번만
		ups.append("refine_blood:" + SNATCH)
	_shuffle(ups)
	for id: String in ups:
		if ids.size() < DarkBattleLogic.load_rules().lord_offer_size:
			ids.append(id)
	return ids


## 경계 강적의 자리 → 그 싸움에서 보고 빼앗는 스킬 (C-320): 검문소 대장 = 돌아보지 마 · 은도끼 수도사단 = 속삭임
const BOSS_SKILLS: Dictionary = {"e_t5": "dh_dread", "s_t5": "dh_whisper"}


## 경계 강적의 피 (C-308): 네 방향 5칸의 강적 (서쪽 잿빛 송곳니는 본모습을 주므로 빼고)을 이길 때마다 서약으로 안 얻는 스킬 3장 중 1장. {} = 없음
func _boss_skill_pick() -> Dictionary:
	if not oath_story or not dark_growth() or territory == null or territory.strong_kills <= boss_skills:
		return {}
	var known: Array = lord_known().map(func(s: SkillData) -> String: return s.id)
	var pool: Array = Array(DarkBattleLogic.load_rules().lord_skill_ids).filter(func(id: String) -> bool: return not known.has(id) and not oath_skill_ids().has(id))
	if pool.is_empty():
		boss_skills = territory.strong_kills
		return {}
	_shuffle(pool)
	for at: String in BOSS_SKILLS:  # 그 강적에게서 빼앗은 힘은 꼭 셋 안에 (C-320)
		if field_flags.has("slain:" + at) and pool.has(BOSS_SKILLS[at]):
			pool.erase(BOSS_SKILLS[at])
			pool.push_front(BOSS_SKILLS[at])
			break
	return {"unit_id": "lord", "level": int(skill_done.get("lord", 1)), "ids": pool.slice(0, DarkBattleLogic.load_rules().lord_offer_size), "boss": true}


## 레벨업 고르기 순서 (C-129): 영주 0 · 고를 것이 하나뿐인 동료 1 · 지나간 고르기가 쌓인 (새로 합류한) 동료 2
func _pick_rank(unit_id: String) -> int:
	if unit_id == "lord":
		return 0
	return 2 if pending_picks(unit_id) >= 2 else 1


## 레벨업 스킬 고르기: 동료 칸이 차 있으면 forget_id를 잊고 배움. 성공하면 true
func choose_skill(skill_id: String, forget_id: String = "") -> bool:
	if skill_offer.is_empty() or not Array(skill_offer.ids).has(skill_id):
		return false
	var unit_id: String = skill_offer.unit_id
	if skill_id.begins_with("perk:"):  # 특기 (C-056)
		var got: Array = perks.get(unit_id, [])
		got.append(skill_id.trim_prefix("perk:"))
		perks[unit_id] = got
		_close_skill_pick()
		return true
	if skill_id.begins_with("refine_"):  # 영주 카드 다듬기 (C-056)
		var card_id: String = skill_id.get_slice(":", 1)
		var r: Dictionary = lord_refines.get(card_id, {"cd": 0, "pow": 0})
		var part: String = skill_id.get_slice(":", 0).trim_prefix("refine_")
		r[part] = int(r.get(part, 0)) + 1
		lord_refines[card_id] = r
		_close_skill_pick()
		return true
	if not learn(unit_id, skill_id, forget_id):
		return false
	var data: UnitData = roster().get(unit_id)
	if data != null and not data.is_lord and data.levelup_skills.has(skill_id):  # 방향 기록 (C-056)
		var picks: Array = path_choices.get(unit_id, [])
		picks.append(data.levelup_skills.find(skill_id) / 3)
		path_choices[unit_id] = picks
	_auto_equip(unit_id, skill_id)
	_close_skill_pick()
	return true


## 완성 보너스 방향 (같은 방향 3번, C-056): 0 · 1, 없으면 -1
func path_complete(unit_id: String) -> int:
	var picks: Array = path_choices.get(unit_id, [])
	for path in 2:
		if picks.count(path) >= 3:
			return path
	return -1


## 고를 거리 글 (보상 화면): 스킬 · 특기 · 카드 다듬기. {name, text, path}
func pick_text(unit_id: String, id: String) -> Dictionary:
	if id.begins_with("perk:"):
		var perk: Array = PERKS.get(id.trim_prefix("perk:"), ["?", ""])
		return {"name": "특기 「%s」" % perk[0], "text": perk[1], "path": ""}
	if id.get_slice(":", 1) == SNATCH:  # 낚아채기 강화 (C-308)
		var dark_rules: DarkRules = DarkBattleLogic.load_rules()
		match id.get_slice(":", 0):
			"refine_cd":
				return {"name": "빠른 손", "text": "낚아채기 재사용 −%d%%" % roundi((1.0 - dark_rules.snatch_up_cd) * 100.0), "path": "낚아채기 강화"}
			"refine_blood":
				return {"name": "깊이 문다", "text": "어둠에서 낚아채 쓰러뜨리면 지닌 피 +%d 더" % dark_rules.snatch_up_blood, "path": "낚아채기 강화"}
		return {"name": "날 선 손톱", "text": "낚아채기 피해 +%d%%" % roundi(dark_rules.snatch_up_pow * 100.0), "path": "낚아채기 강화"}
	if id.begins_with("refine_"):
		var card: SkillData = load_card(id.get_slice(":", 1))
		return {"name": "「%s」 강화" % card.display_name if oath_story else "카드 다듬기 「%s」" % card.display_name, "text": "재사용 −15%" if id.begins_with("refine_cd") else "효과 +20%", "path": ""}
	var skill: SkillData = load_card(id)
	var data: UnitData = roster().get(unit_id)
	var path: String = ""
	if data != null and not data.is_lord and data.levelup_skills.has(id):
		var names: Array = COMPANION_PATHS.get(template_of(unit_id), ["①", "②"])
		path = "%s %s" % ["①" if data.levelup_skills.find(id) < 3 else "②", names[0 if data.levelup_skills.find(id) < 3 else 1]]
	return {"name": skill.display_name, "text": skill.description, "path": path}


## 새 스킬을 버림 (지금 칸 그대로)
func discard_skill_pick() -> void:
	if not skill_offer.is_empty():
		_close_skill_pick()


func _close_skill_pick() -> void:
	if bool(skill_offer.get("boss", false)):  # 경계 강적의 피 (C-308): 레벨업이 아님
		boss_skills += 1
	else:
		skill_done[String(skill_offer.unit_id)] = int(skill_offer.level)
	skill_offer = {}


## 영주가 새로 배운 스킬은 장착 칸이 남아 있으면 바로 장착
func _auto_equip(unit_id: String, skill_id: String) -> void:
	if unit_id != "lord":
		return
	var equipped: Array[String] = lord_equipped()
	if equipped.size() < lord_equip_slots() and not equipped.has(skill_id):
		equipped.append(skill_id)
		lord_loadout = equipped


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

## 오늘 해 질 녘에 성으로 군대가 오나 (의심 100 = 교단의 진격 · 반격 방어전 · 18:00에 정해 둔 밤)
func hunters_due() -> bool:
	return territory != null and not bool(hunters.get("active", false)) and not bool(hunters.get("skipped", false)) and (territory.secret.hunters_tonight or counter_due() or hunters.has("held_day"))


## 오늘 밤이 반격 방어전인가 (C-119: 영지 분노 100 또는 결전 패배 → 2일 뒤 밤)
func counter_due() -> bool:
	return territory != null and not counter.is_empty() and int(counter.day) <= next_night_day()


## 영지 분노 한 줄 (해 질 녘 · 영주 집 창): 「남작군 — 성까지 6칸 · 영지 분노 — 은갈기 부족령 35 · … · n일 밤 거점 포위 예고 · ○○ 진격까지 2일」 ("" = 다 0이고 예고 없음)
func rage_text() -> String:
	var parts: PackedStringArray = []
	for realm: String in NightMapData.REALMS:
		if int(realm_rage.get(realm, 0)) > 0:
			parts.append("%s %d%s" % [String(NightMapData.REALMS[realm].short), int(realm_rage[realm]), " (바닥 %d)" % rage_floor() if rage_floor() > 0 and realm != "east" else ""])
	if not siege.is_empty():
		parts.append("%d일 밤 거점 포위 예고" % int(siege.day))
	if counter_text() != "" and counter_text() != baron_text():
		parts.append(counter_text())
	var head: PackedStringArray = []
	if baron_text() != "":  # 동은 분노 대신 남작군 ⚑ (C-134)
		head.append(baron_text())
	if not parts.is_empty():
		head.append("영지 분노 — " + " · ".join(parts))
	return " · ".join(head)


## 오늘 밤 오는 것이 반격군인가 (교단의 진격과 겹치면 교단이 먼저, 반격은 다음 밤)
func counter_tonight() -> bool:
	return counter_due() and not territory.secret.hunters_tonight


## 화면 위 한 줄: 「○○ 진격까지 n일」 ("" = 없음)
func counter_text() -> String:
	if counter.is_empty():
		return ""
	var army: String = String((load(FRONTIER_MAP) as NightMapData).finale.get(String(counter.realm), {}).get("army", "이웃 군대"))
	if vanguard_tonight() and not territory.secret.hunters_tonight:
		return "오늘 밤 남작의 선발대가 옵니다"
	var days: int = int(counter.day) - next_night_day()
	if days > 0 and String(counter.realm) == "east" and baron_text() != "":  # 결전 패배 뒤 남작군 (C-134): 날 대신 칸
		return baron_text()
	return "오늘 밤 %s이 옵니다" % army if days <= 0 else "%s 진격까지 %d일" % [army, days]


## 오늘 밤 걸린 것이 남작의 선발대인가 (C-260, 새 이야기 8일): 두 웨이브 · 문에 둘이 닿으면 짐 · 져도 이야기는 이어짐
func vanguard_tonight() -> bool:
	return counter_due() and bool(counter.get("vanguard", false))


## 방어전의 웨이브 수 (출발 준비 화면이 씀)
func defense_wave_count() -> int:
	return BaronPlan.rules().vanguard_waves.size() if counter_tonight() and vanguard_tonight() else 3


## C-068: 18:00 영지에서 사냥꾼의 밤으로 정함 → 하루를 닫아 날이 넘어가도 출발 준비 화면에서 이 밤으로
func hold_hunters() -> void:
	hunters["held_day"] = territory.day


## 사냥꾼의 밤이 걸린 영지 날 (18:00에 정해 뒀으면 그날)
func _hunters_day() -> int:
	return int(hunters.get("held_day", territory.day if territory != null else -1))


## 준비 비용을 못 내면 이유 ("" = 가능): barrier 피 20 · donation 금화 100 · hide (다음 날 일 쉼)
func hunters_prep_block(key: String) -> String:
	var r: TerritoryRules = _territory_rules()
	match key:
		"barrier":
			return "" if territory.blood >= r.hunters_barrier_blood else "피 %d 필요" % r.hunters_barrier_blood
		"donation":
			return "" if territory.gold >= r.hunters_donation_gold else "금화 %d 필요" % r.hunters_donation_gold
		"trap":
			return "" if territory.plank >= r.hunters_trap_plank and territory.steel >= r.hunters_trap_iron else "판자 %d · 강철 %d 필요" % [r.hunters_trap_plank, r.hunters_trap_iron]
		"call_all":
			return "" if not _reserve_companions().is_empty() else "부를 동료가 없음"
	return ""


## 방어 시설을 말하는 글 (C-305): 손볼 시설이 있을 때만
func _defense_hint(text: String) -> String:
	return text if territory != null and territory.defense_ready() else ""


## 해 질 녘 한 줄 (C-057): 방어선 안 시설 · 예비 · 민병 · 밀고자
func defense_summary() -> String:
	var counts: Dictionary = territory.defense_counts()
	var names: Dictionary = {"fence": "울타리", "tower": "망루", "gate": "바리케이드", "crossbow": "석궁 망대", "torch": "빗물통"}
	var parts: PackedStringArray = []
	for key: String in names:
		if int(counts.get(key, 0)) > 0:
			parts.append("%s %d" % [names[key], int(counts[key])])
	var text: String = "방어선 (영주 집 반경 %d칸): %s" % [roundi(territory.rules.defense_radius), " · ".join(parts) if not parts.is_empty() else "시설 없음"]
	text += " · 예비 칸 %d" % _reserve_companions().size()
	var militia: int = territory.secret.militia_count()
	if militia > 0:
		text += " · %s 민병 %d" % [territory.secret.scale_name(), militia]
	if territory.secret.informant_at_gate():
		text += " · ⚠ %s: 밀고자가 문을 열 것 (1웨이브 적 +1)" % territory.secret.scale_name()
	return text


## 파티 밖에서 예비 칸으로 부를 수 있는 동료 (합류 · 부상 없음 · 피로 80 아래)
func _reserve_companions() -> Array[String]:
	var party: Array[String] = tonight_party_ids()
	var list: Array[String] = []
	for unit_id: String in recruited:
		if not party.has(unit_id) and not injured.has(unit_id) and not too_tired(unit_id) and Units.exists(unit_id):
			list.append(unit_id)
	return list


## [성을 지킨다]: 준비 비용을 내고 3웨이브 방어 시작. 식사 · HP 가득 · 사냥 없음
func start_hunters(prep: Dictionary) -> void:
	var r: TerritoryRules = _territory_rules()
	var paid: Dictionary = {}
	for key: String in ["barrier", "donation", "hide", "trap", "call_all"]:
		if bool(prep.get(key, false)) and hunters_prep_block(key) == "":
			paid[key] = true
	if paid.has("barrier"):
		territory.blood -= r.hunters_barrier_blood
	if paid.has("hide"):  # 다음 날 모든 영지민 일 쉼 (숨어 있음)
		territory.holiday_day = territory.day + 1
	if paid.has("donation"):
		territory.gold -= r.hunters_donation_gold
	if paid.has("trap"):
		territory.plank -= r.hunters_trap_plank
		territory.steel -= r.hunters_trap_iron
	var reserves: Array[String] = []
	if paid.has("call_all"):  # 동료 모두 부르기: 감독을 멈추고 예비 칸으로 (C-057)
		reserves = _reserve_companions()
		for unit_id in reserves:
			territory.unassign(unit_id)
	for i in territory.secret.militia_count():  # 통치 저울 자애의 길 2칸 · 성녀 영주 3칸, 「경애」 영지민 수까지 (예비 뒤, C-157 · C-158)
		reserves.append("militia")
	_apply_duties()
	var defense: Dictionary = territory.defense_counts()
	var guards: int = territory.guard_count()  # 경비 서는 모험가 (C-195): 방어 시설 효과 +
	if guards > 0:
		defense["guard"] = guards
	if int(defense.get("gate", 0)) > 0:
		paid["gate"] = int(defense.get("gate_lv", 1))  # 바리케이드 레벨만큼의 웨이브에서 적 −1 (C-191)
	if territory.secret.informant_at_gate():  # 공포의 길 이하: 밀고자가 문을 엶 → 1웨이브 적 +1
		paid["informant"] = true
	if territory.masterwork_of("fishing_hut") >= 1.0:  # 늑대인간 어부 (C-054): 1웨이브 적 −1
		paid["lodge_master"] = true
	_dinner()
	departed = true
	hp.clear()  # 사냥을 안 나갔으니 HP 가득 (그 밤의 굶주림 벌은 그대로)
	_apply_start_hp()  # 어젯밤 다친 동료만 빼고 (C-263)
	injured.clear()
	_carry_injuries()
	if DarkBattleLogic.switched("counter" if counter_tonight() else "crusade"):
		_take_carry()  # 새 전투: 출발 준비에서 고른 만큼 지닌 피를 챙김 (끝나면 남은 것은 창고로)
	hunters = {"active": true, "wave": 0, "held": 0, "prep": paid, "defense": defense, "reserves": reserves, "day": _hunters_day(),
		"waves": HuntersLogic.waves(r, territory.stage, territory.secret.hunters_count, paid)}
	if counter_tonight():  # 반격 방어전 (C-119): 그 영지 군대 3웨이브 (교단의 진격 화면을 씀)
		hunters["counter"] = String(counter.realm)
		hunters["waves"] = _counter_waves()
		if vanguard_tonight():
			hunters["vanguard"] = true
			if field_flags.has("audit7:powder"):  # 7일 밤 마차 바닥의 화약 자국 (C-260): 길목을 알고 덫을 미리 깖
				paid["trap"] = true


func defense_title() -> String:
	if bool(hunters.get("vanguard", false)):
		return "남작의 선발대"
	return "반격 방어전" if hunters.has("counter") else "교단의 진격"


## 웨이브의 전투 (기본: 지금 웨이브). 전투 화면은 지금 웨이브로 시작하고 남은 웨이브를 이어 붙인다 (C-051 10장)
func hunters_encounter(wave: int = -1) -> EncounterData:
	var index: int = int(hunters.wave) if wave < 0 else wave
	var w: Dictionary = hunters.waves[index]
	var enemies: Array = w.enemies
	var encounter: EncounterData = make_field_encounter(enemies, int(w.level), FieldLogic.Initiative.PLAYER_FIRST)
	encounter.title = "%d일 밤 · %s (%d / %d웨이브)" % [current_day(), defense_title(), index + 1, hunters.waves.size()]
	var kind: String = "counter" if hunters.has("counter") else "crusade"
	if DarkBattleLogic.switched(kind):  # 성 앞 방어를 새 전투로 (C-203 6-3): 영주 집 앞마당 · 새벽빛 없음 · 방어전 적 배율
		var dark_rules: DarkRules = DarkBattleLogic.load_rules()
		encounter.dark_kind = kind
		encounter.stage = "crusade_yard"
		encounter.no_enrage = true
		encounter.enemy_hp_mult = dark_rules.counter_hp_mult if kind == "counter" else dark_rules.crusade_hp_mult
		encounter.enemy_atk_mult = dark_rules.counter_atk_mult if kind == "counter" else dark_rules.crusade_atk_mult
		if bool(hunters.get("vanguard", false)):
			encounter.enemy_hp_mult = BaronPlan.rules().vanguard_mult[0]
			encounter.enemy_atk_mult = BaronPlan.rules().vanguard_mult[1]
		encounter.gimmicks = oath_story
		encounter.carried_blood = carried_blood
		var full: Array[UnitData] = []  # 웨이브의 적은 옛 다섯 칸에 안 묶임
		for enemy_id in enemies:
			full.append(load("res://data/enemies/%s.tres" % String(enemy_id)))
		encounter.enemies = full
		_dark_items(encounter)
	return encounter


## 성 앞 방어 (교단의 진격 · 반격 방어전)의 새 전투 (C-203 6-3): 지금 웨이브로 시작 + 남은 웨이브 · 방어 시설 · 함정 · 예비 칸
func dark_defense(encounter: EncounterData, seed: int = -1) -> DarkBattleLogic:
	var logic: DarkBattleLogic = dark_battle(encounter, seed)
	var more: Array = []
	for i in range(int(hunters.wave) + 1, (hunters.waves as Array).size()):
		var next: EncounterData = hunters_encounter(i)
		var list: Array[UnitData] = []
		for base in next.enemies:
			list.append(BattleOutcome.prologue_scale(DarkBattleLogic.scale_enemy_dark(base, next.enemy_level, logic.dark), next.enemy_hp_mult, next.enemy_atk_mult))
		more.append(list)
	var defense: Dictionary = (hunters.get("defense", {}) as Dictionary).duplicate()
	if bool((hunters.get("prep", {}) as Dictionary).get("trap", false)):
		defense["trap"] = true
	var extra: Array[UnitData] = []
	for unit_id: String in hunters.get("reserves", []):  # 예비 칸 → 민병 (C-057)
		if Units.exists(unit_id):
			var base_unit: UnitData = Units.of(unit_id)
			extra.append(base_unit.at_level(levels.get(unit_id, 1)) if unit_id != "militia" else base_unit)
	logic.setup_defense(defense, more, extra)
	logic.wave_offset = int(hunters.wave)
	logic.door_most = BaronPlan.rules().vanguard_door if bool(hunters.get("vanguard", false)) else 0
	return logic


## 웨이브 전투가 끝남: 이기면 다음 웨이브. 남은 웨이브가 있으면 true
func hunters_battle_done(result: BattleOutcome.Result) -> bool:
	if result == BattleOutcome.Result.VICTORY:
		hunters.held = int(hunters.held) + 1
		hunters.wave = int(hunters.wave) + 1
		return int(hunters.wave) < hunters.waves.size()
	return false


## 교단의 진격 · 반격 방어전 끝: 결과 적용 → 남은 밤 빨리 감기 → 새벽 (귀환 보상 없음). 새벽 소식 문장.
## 교단의 진격을 다 못 막으면 「들킨 영주」로 1막 끝 (C-119)
func finish_hunters() -> Array[String]:
	var lines: Array[String] = []
	var gained: Dictionary = {}
	var held: int = int(hunters.get("held", 0))
	if hunters.has("counter"):
		lines = _finish_counter(held, hunters.get("prep", {}))
	else:
		var res: Dictionary = HuntersLogic.apply_result(territory, held, hunters.get("prep", {}))
		pending_hp_penalty += int(res.lord_hp_penalty)
		lines.assign(res.lines)
		gained = {"blood": int(res.blood)}
		if held < 3:
			act_over = "exposed"
			lines.append("심판관들이 영주 집 문을 부쉈습니다. 다정한 영주의 정체가 드러났습니다.")
	_return_carry(false)  # 방어전에 챙겼던 지닌 피의 남은 것은 창고로
	_baron_dawn(current_day() + 1, false, lines)  # 방어전 밤 = 넓힌 일 없음 (C-134, 반격을 막았으면 출발 칸에서 멈춤)
	if territory != null and not baron_flag.is_empty():  # C-138
		territory.reasons.baron_seen = true
	if territory != null and territory.audit.trap == "" and current_day() == territory.rules.audit_trap_day:  # C-137
		_trap_dawn(false, lines)
	_open_rescues(current_day())  # 방어전 밤도 하룻밤으로 셈 (C-259)
	_rescue_dawn(current_day() + 1, lines)
	_rescue_rumors(current_day() + 1, lines)
	hunters = {}
	night_done = true
	departed = true
	picks_left = 0
	last_night = {"rested": false, "hunters": true, "gained": gained, "dawn_loss": false, "prisoners": _jail_captives(), "notes": lines, "joined": [], "night_work": _night_work()}
	dawn_pending = true
	return lines


## [사냥을 나간다]: 영지는 무방비 → 귀환할 때 0웨이브 결과 (end_night_map)
func skip_hunters() -> void:
	hunters = {"skipped": true, "day": _hunters_day()}
	if counter_tonight():
		hunters["counter"] = String(counter.realm)


## 반격 방어전의 웨이브 (C-119): 그 영지 군대 — 결전 패배 뒤면 성벽 · 안뜰 · 영주가 직접, 분노 100이면 성벽 · 안뜰 · 성벽 (레벨 −2)
func _counter_waves() -> Array[Dictionary]:
	if bool(counter.get("vanguard", false)):
		return BaronPlan.vanguard_waves(self)
	var fin: Dictionary = (load(FRONTIER_MAP) as NightMapData).finale.get(String(counter.realm), {})
	var battles: Array = fin.get("battles", [])
	var boss: bool = bool(counter.get("finale", false))
	var level: int = int(fin.get("level", 12)) - (0 if boss else 2)
	var waves: Array[Dictionary] = []
	for i: int in [0, 1, 2 if boss else 0]:
		var enemies: Array[String] = []
		enemies.assign(String(battles[i]).split("|", false) if i < battles.size() else PackedStringArray(["vigilante", "vigilante"]))
		waves.append({"enemies": enemies, "level": level})
	return waves


## 반격 방어전 결과 (C-119): 다 막으면 분노 0 · 전리품. 못 막으면 건물 · 영지민 피해 + 그 영지 포탈 닫힘 — 결전 패배 뒤의 반격이면 1막 끝 (게임 오버)
func _finish_counter(held: int, prep: Dictionary) -> Array[String]:
	if bool(counter.get("vanguard", false)):
		return _finish_vanguard(held, prep)
	var r: FieldRules = load("res://data/field/rules.tres")
	var map: NightMapData = load(FRONTIER_MAP)
	var realm: String = String(counter.get("realm", hunters.get("counter", "")))
	var army: String = String(map.finale.get(realm, {}).get("army", "이웃 군대"))
	var lines: Array[String] = []
	if held >= 3:
		realm_rage[realm] = 0 if realm == "east" else rage_floor()  # 영향력 바닥 (C-135)
		if realm == "east":  # 남작군 ⚑ (C-134): 출발 칸으로
			_baron_reset()
		territory.gold += r.counter_win_gold
		lines.append("%s을 갈림길에서 물리쳤습니다. 그 영지는 당분간 조용할 겁니다. (%s · 전리품 금화 +%d)" % [army, "깃발은 출발 칸으로" if realm == "east" else "분노 %d" % int(realm_rage[realm]), r.counter_win_gold])
		if bool(counter.get("finale", false)):
			lines.append("세바스: 이제 다시 핵심부로 가실 수 있습니다.")
	elif bool(counter.get("finale", false)):
		act_over = "conquered:" + realm
		lines.append("%s이 영주 집을 차지했습니다. 영지는 지도에서 지워졌습니다." % army)
	else:
		lines.append("%s을 %d웨이브까지 막았습니다." % [army, held])
		lines.append_array(HuntersLogic.apply_damage(territory, held, prep))
		var until: int = current_day() + r.portal_closed_days
		for at in map.sites_by_role("base", realm):
			if field_flags.has("base_open:" + at):
				field_flags["base_closed:" + at] = until
		if String(map.site(deploy_site).get("realm", "")) == realm:
			deploy_site = "castle"
		if realm == "east":  # 남작군 ⚑ (C-134): 군대는 돌아가 다시 출발 칸에서 (임시)
			_baron_reset()
		else:
			realm_rage[realm] = maxi(r.rage_after_counter, rage_floor())
		lines.append("그 영지의 포탈이 %d일 동안 닫힙니다. (분노 %d)" % [r.portal_closed_days, r.rage_after_counter])
	counter = {}
	return lines


## 8일 선발대 결과 (C-260): 다 막으면 금화 · 버리고 간 야영지 (동 7칸 거점) · 10일 장날. 못 막아도 건물 피해만 (게임 오버 아님)
func _finish_vanguard(held: int, prep: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var won: bool = held >= BaronPlan.rules().vanguard_waves.size()
	field_flags["vanguard"] = "held" if won else "lost"
	territory.reasons.vanguard = "held" if won else "lost"
	counter = {}
	if won:
		var gold: int = (load("res://data/field/rules.tres") as FieldRules).counter_win_gold
		territory.gold += gold
		lines.append("남작의 선발대를 성 앞에서 돌려보냈습니다. (전리품 금화 +%d)" % gold)
		var at: String = BaronPlan.rules().vanguard_base
		if not field_flags.has("base_open:" + at):
			field_flags["base_open:" + at] = true
			edict_set.grow("plant_banner")
			lines.append("버리고 간 야영지를 차지했습니다. 이제 %s에서 밤을 시작할 수 있습니다." % String((load(FRONTIER_MAP) as NightMapData).site(at).get("name", "고블린 땅굴 시장")))
	else:
		lines.append("선발대를 %d웨이브까지 막았습니다. 문은 지켰지만 마을이 상했습니다." % held)
		lines.append_array(HuntersLogic.apply_damage(territory, held + 1, prep))
	lines.append("달아나던 병사가 소리쳤습니다. 「이틀이면 본대가 온다!」")
	return lines


## 각성 ③이면 갈증 구간을 올림 (BattleLogic.thirst_shift)
func awakening_thirst_shift() -> float:
	return _territory_rules().awaken_thirst_shift if awakening >= 3 else 0.0


## 적 시야 배율: 사냥막 2레벨 -10%
## 2026-12-04 필드에서 순찰 적 시야를 없애 지금은 아무도 안 씀. 사냥막 보너스를 무엇으로 바꿀지 정해지면 고칠 것
func enemy_sight_scale() -> float:
	return 0.9 if night_bonuses().has("sight_minus_10") else 1.0


## 리라가 사냥막에 있으면 다음 밤 적 시야 -20% (buildings.md 7-2)
func enemy_sight_penalty() -> int:
	return 1 if _assigned_to("hunting_lodge", "hunter") else 0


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
	if oath_story:  # 새 이야기 (C-306): 늦으면 다치고 잃을 뿐, 햇빛에 죽지는 않음
		hp[lord.id] = maxi(hp[lord.id], 1)
	return hp[lord.id] > 0


## 성으로 돌아와 밤 끝: 필드에서 얻은 것을 정산 (06:00 이후면 자원·재료 30% 손실, field.md 2장)
func end_field_night(field: FieldLogic) -> Dictionary:
	var lost_ratio: float = field.rules.dawn_loss_ratio if field.is_dawn() else 0.0
	var gained: Dictionary = {}
	for key: String in field.loot:
		var amount: int = field.loot[key]
		if key != "exp" and key != "residents":
			amount -= floori(amount * lost_ratio)
		gained[key] = amount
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
	for point_id: String in field.collected_once:
		collected_once[point_id] = true
	for flag: String in field.flags:
		field_flags[flag] = true
	night_done = true
	night_wins = maxi(night_wins, 1)  # 걷는 필드 (꺼 둠)는 전투 수를 세지 않음
	picks_left = _picks_for_night(boss_killed)
	last_night = {"rested": false, "gained": gained.duplicate(), "dawn_loss": lost_ratio > 0.0, "prisoners": _jail_captives(), "joined": [], "night_work": _night_work()}
	dawn_pending = true
	return gained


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
	for at in night.home_targets():
		if at != "castle":
			var s: Dictionary = night.map.site(at)
			var realm: String = String(s.get("realm", ""))
			list.append({"id": at, "name": "%s%s" % [String(s.name), " (%s)" % String(NightMapData.REALMS[realm].short) if realm != "" else ""]})
	return list


func set_deploy(site_id: String) -> void:
	deploy_site = site_id if deploy_options().any(func(o: Dictionary) -> bool: return o.id == site_id) else "castle"


## 성의 포탈 (C-335, 새 이야기): 처음부터 영지에 부서진 채 서 있고, 고친 뒤 밤에 첫 거점을 이으면 켜짐.
## 켜졌는지는 따로 저장하지 않고 열린 거점 깃발에서 읽음. 포탈이 없는 옛 저장엔 여기서 세움
func sync_portal() -> void:
	if not oath_story or territory == null:
		return
	if not territory.old_gate:  # 이 규칙 전 저장: 점령한 마을은 이미 이어져 있던 것으로
		var probe := NightMapLogic.new(load(FRONTIER_MAP), null, 1)
		for key: String in field_flags.keys():
			if key.begins_with("occupied:"):
				field_flags["base_open:" + probe.village_site(key.get_slice(":", 1))] = true
	territory.set_old_gate(field_flags.keys().any(func(k: String) -> bool: return k.begins_with("base_open:")))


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


## 포탈로 출전 위치를 고름 (이 밤만). 후보가 아니면 ""
func set_portal_pick(site_id: String) -> void:
	portal_pick = site_id if portal_options().any(func(o: Dictionary) -> bool: return o.id == site_id) else ""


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
var tribute_day: int = -1


func tribute_block(kind: String) -> String:
	if territory == null:
		return "영지 없음"
	if tribute_day == current_day():
		return "오늘은 이미 보냄"
	if dwarf_rage <= 0:
		return "드워프가 화나 있지 않음"
	var r: FieldRules = load("res://data/field/rules.tres")
	if kind == "steel" and territory.suspicion >= r.tribute_steel_block_from:  # 의심 90↑: 드워프는 금화만 (C-161)
		return "드워프가 금화만 받음 (의심 %d↑)" % r.tribute_steel_block_from
	if kind == "gold" and territory.gold < tribute_cost(kind):
		return "금화 %d 필요" % tribute_cost(kind)
	if kind == "steel" and territory.available("steel") < tribute_cost(kind):
		return "강철 %d 필요" % tribute_cost(kind)
	return ""


## 공물 값 (C-161): 의심 50↑ +10% · 70↑ +20% (드워프 위험 수당, 올림)
func tribute_cost(kind: String) -> int:
	var r: FieldRules = load("res://data/field/rules.tres")
	var base: int = r.tribute_gold if kind == "gold" else r.tribute_iron
	var markup: float = 0.0
	if territory != null:
		for step: Vector2 in r.tribute_markups:
			if territory.suspicion >= int(step.x):
				markup = step.y
				break
	return ceili(base * (1.0 + markup) - 0.0001)


## 공물로 내려가는 분노 (C-161): 의심 0~9면 +5 (믿을 만한 거래처)
func tribute_rage() -> int:
	var r: FieldRules = load("res://data/field/rules.tres")
	return r.rage_tribute + (r.tribute_calm_bonus if territory != null and territory.suspicion < r.tribute_calm_below else 0)


func pay_tribute(kind: String) -> String:
	if tribute_block(kind) != "":
		return ""
	if kind == "gold":
		territory.gold -= tribute_cost(kind)
	else:
		territory.pay({"steel": tribute_cost(kind)})
	tribute_day = current_day()
	var before: int = dwarf_rage
	dwarf_rage = maxi(dwarf_rage - tribute_rage(), rage_floor())  # 영향력 바닥 밑으로는 안 내려감 (C-135)
	return "드워프 국경에 공물을 보냈습니다. (북 영지 분노 %d → %d)" % [before, dwarf_rage]


## 사신 (C-119, 영주 집 창): 분노 60↑에서 영지마다 한 번 오고, 통행료를 내면 그 영지 분노 −. 못 내는 이유 ("" = 됨)
func envoy_block(realm: String) -> String:
	var r: FieldRules = load("res://data/field/rules.tres")
	if not envoys.has(realm):
		return "사신이 오지 않음"
	if envoys.has("paid:" + realm):
		return "이미 통행료를 냄"
	if territory == null or territory.gold < r.envoy_toll_gold:
		return "금화 %d 필요" % r.envoy_toll_gold
	return ""


func pay_envoy(realm: String) -> String:
	if envoy_block(realm) != "":
		return ""
	var r: FieldRules = load("res://data/field/rules.tres")
	territory.gold -= r.envoy_toll_gold
	envoys.append("paid:" + realm)
	var before: int = int(realm_rage.get(realm, 0))
	realm_rage[realm] = maxi(before - r.envoy_toll_rage, rage_floor())  # C-135 바닥
	return "%s의 사신에게 통행료를 냈습니다. (분노 %d → %d)" % [String(NightMapData.REALMS[realm].short), before, int(realm_rage[realm])]


## 통행료를 기다리는 사신의 영지
func envoys_waiting() -> Array[String]:
	var list: Array[String] = []
	for realm: String in envoys:
		if not realm.begins_with("paid:") and not envoys.has("paid:" + realm):
			list.append(realm)
	return list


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
	if dwarf_rage >= r.rage_retaliate:
		return
	var n: int = 0
	for p: Dictionary in territory.book.people:
		if String(p.get("race", "")) == "dwarf" and territory.book.mood(p) >= r.favor_happy_mood:
			n += 1
	dwarf_favor = mini(dwarf_favor + n, 100)


## 밤에 오른 분노를 줄임 (C-297): 칙령 「조용한 손」 −40% × 그림자 태그 6장 절반. 내린 값은 그대로
func _quiet_rage(gain: int) -> int:
	if gain <= 0:
		return gain
	return roundi(gain * maxf(1.0 - edict_value("quiet_hand") / 100.0, 0.0) * (plan.edict_shadow6_rage if edict_tag_level("shadow") >= 6 else 1.0))


## 새벽 (C-119): 영지 분노 4개 — 이 밤 오른 것을 더하고 안 간 영지는 식음 · 포위 결과 · 결전 패배 · 단계 효과 (60↑ 다음 밤 거점 포위 · 사신, 100 → 2일 뒤 반격)
func _dwarf_dawn(night: NightMapLogic, notes: Array[String]) -> void:
	var r: FieldRules = night.rules
	if not siege.is_empty() and int(siege.day) == night.day:
		if siege.has("baron"):  # 남작군 ⚑가 연 포위 (C-134): 막으면 출발 칸 · 못 막으면 다음 새벽 그대로 1칸
			baron_flag["siege"] = "held" if night.siege_result == "held" else "lost"
		if night.siege_result != "held":
			var lost: String = String(siege.site)
			field_flags["base_closed:" + lost] = night.day + r.portal_closed_days
			if deploy_site == lost:
				deploy_site = "castle"
			notes.append("%s 거점이 포위됐습니다. 그곳의 포탈이 %d일 동안 닫힙니다." % [String(night.map.site(lost).get("name", "")), r.portal_closed_days])
		siege = {}
	var quiet: bool = night.map.tutorial.has(night.tutorial_step if night.tutorial_step > 0 else night.day)  # 튜토리얼 밤엔 분노가 안 움직임
	for realm: String in NightMapData.REALMS:
		if realm == "east":  # 동은 분노 대신 남작군 ⚑ (C-134)
			realm_rage[realm] = 0
			continue
		var visited: bool = night.realms_visited.has(realm) or night.site_realm(night.home_site) == realm
		var cool: int = 0 if visited or quiet else r.rage_quiet_night
		if cool > 0 and realm == "south" and territory != null and territory.suspicion >= r.south_cool_from:  # 수도원 분노가 덜 식음 (C-161, 의심 50↑)
			cool = r.rage_quiet_south
		realm_rage[realm] = clampi(int(realm_rage.get(realm, 0)) + _quiet_rage(int(night.rage_gains.get(realm, 0))) - cool, 0, 100)
	_apply_rage_floor(notes)  # 영향력 바닥 (C-135)
	dwarf_favor = clampi(dwarf_favor + night.favor_gain, 0, 100)  # 드워프 호감 (C-099)
	if night.favor_quest_done:
		favor_quest_day = night.day
	_favor_rewards(notes)
	var armies: Dictionary = night.map.finale
	if night.finale_result == "lost":  # 결전 패배: 그 영지 분노 100 → 2일 뒤 밤 반격 (지면 1막 끝)
		if night.finale_realm != "east":  # 동은 분노 대신 ⚑를 성 앞 2칸에 (C-134, _baron_dawn)
			realm_rage[night.finale_realm] = 100
		counter = {"day": night.day + 1 + r.counter_delay_days, "realm": night.finale_realm, "finale": true}  # 새벽에서 세어 2일 뒤 밤 (준비할 낮이 둘)
		notes.append("세바스: %s이 성으로 옵니다. **%d일 뒤 밤**입니다. 그 밤을 못 넘기면… 끝입니다, 아가씨." % [String(armies.get(night.finale_realm, {}).get("army", "그들")), r.counter_delay_days])
	for realm: String in NightMapData.REALMS:
		var v: int = int(realm_rage[realm])
		var short: String = String(NightMapData.REALMS[realm].short)
		if realm == "east":  # 동은 ⚑가 포위 · 반격을 부름 (C-134), 사신도 없음
			continue
		if counter.is_empty() and v >= r.rage_counter:
			counter = {"day": night.day + 1 + r.counter_delay_days, "realm": realm, "finale": false}
			notes.append("세바스: %s의 분노가 끓어 넘쳤습니다. **%d일 뒤 밤** %s이 성으로 옵니다.%s" % [short, r.counter_delay_days, String(armies.get(realm, {}).get("army", "군대")), _defense_hint(" 방어 시설을 손봐 두십시오.")])
		if v >= r.rage_retaliate and not envoys.has(realm):
			envoys.append(realm)
			notes.append("%s에서 사신이 왔습니다. 「%s」 통행료 금화 %d를 내면 분노가 %d 내려갑니다. (영주 집 창)" % [short, String(ENVOY_LINES.get(realm, "")), r.envoy_toll_gold, r.envoy_toll_rage])
		if siege.is_empty() and v >= r.rage_retaliate:
			var target: String = ""
			for site_id in night.map.sites_by_role("base", realm):  # 그 영지에서 가장 깊이 연 거점
				if field_flags.has("base_open:" + site_id) and int(field_flags.get("base_closed:" + site_id, 0)) <= night.day:
					target = site_id
			if target != "":
				siege = {"day": night.day + 1, "site": target}
				notes.append("세바스: %s 군대가 %s 쪽으로 모이고 있습니다. **오늘 밤** 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다." % [short, String(night.map.site(target).get("name", ""))])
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


## 영향력 (C-135): 열린 포탈 거점 + 쓰러뜨린 강한 몹 × 2 + 영지민 25명마다 1. 서 · 남 · 북 분노는 영향력 × 3 밑으로 안 내려감
func influence() -> int:
	var parts: Dictionary = influence_parts()
	return int(parts.bases) + int(parts.slain) * _field_rules().influence_slain + int(parts.people) / _field_rules().influence_people


func influence_parts() -> Dictionary:
	var bases: int = 0
	var slain: int = 0
	for key: String in field_flags:
		if key.begins_with("base_open:"):
			bases += 1
		elif key.begins_with("slain:"):
			slain += 1
	return {"bases": bases, "slain": slain, "people": territory.book.people.size() if territory != null else 0}


## 영주 집 창 마우스 상자: 무엇으로 셈하는지
func influence_tip() -> String:
	var p: Dictionary = influence_parts()
	var r: FieldRules = _field_rules()
	return "영향력 = 열린 포탈 거점 %d + 쓰러뜨린 강한 몹 %d × %d + 영지민 %d명 ÷ %d\n서 · 남 · 북 영지 분노는 영향력 × %d (= %d) 밑으로 안 내려가요. 커질수록 이웃이 불안해해요." % [int(p.bases), int(p.slain), r.influence_slain, int(p.people), r.influence_people, r.influence_floor, rage_floor()]


## 서 · 남 · 북 분노 바닥 (0~100)
func rage_floor() -> int:
	if not is_field():
		return 0
	return mini(influence() * _field_rules().influence_floor, 100)


func _field_rules() -> FieldRules:
	return load("res://data/field/rules.tres")


## 새벽 (C-135): 서 · 남 · 북 분노를 바닥까지 올림 (30 · 60 단계는 그 뒤 판정에서 그대로 터짐). 바닥이 처음 30을 넘으면 영지마다 한 줄
func _apply_rage_floor(notes: Array[String]) -> void:
	var floor_now: int = rage_floor()
	for realm: String in NightMapData.REALMS:
		if realm != "east":
			realm_rage[realm] = maxi(int(realm_rage.get(realm, 0)), floor_now)
	if floor_now > _field_rules().influence_warn and not influence_warned:
		influence_warned = true
		for realm: String in FLOOR_LINES:
			notes.append("세바스: %s (영향력 %d → 이웃 영지 분노 바닥 %d)" % [String(FLOOR_LINES[realm]), influence(), floor_now])


## 남작군 ⚑ (C-134): 이 밤 「넓히는 일」을 했나 — 새 포탈 거점 · 흔적 (어느 영지든) · 경계 강적 · 문지기 처치 · 동 영지 전투 n번↑. 깃발을 합치기 전에 부름
func _night_expanded(night: NightMapLogic) -> bool:
	if night.east_wins >= night.rules.baron_east_battles:
		return true
	for key: String in night.flags:
		if field_flags.has(key):
			continue
		if key.begins_with("base_open:") or key.begins_with("slain:") or key.begins_with("gate:"):
			return true
		if key.begins_with("clue:") and not key.begins_with("clue:west_tutorial"):
			return true
	return false


## 6일 밤 남작의 덫 결과 (C-137): 치웠으면 새벽 일지, 못 치웠으면 7일 마을 점수 −8 · 의심 +10 (감찰 때)
func _trap_dawn(cleared: bool, notes: Array[String]) -> void:
	if territory == null or territory.audit.trap != "":
		return
	territory.audit.trap = "cleared" if cleared else "missed"
	if cleared:
		notes.append("미라벨의 일기: 「상자 바닥에 케일 성읍 상점 표식. 남작은 생각보다 급한 모양이다.」")
		if oath_story:  # C-260
			notes.append("미라벨: 「손님이 오기도 전에 선물부터 보냈네.」")


## 남작군 ⚑를 출발 칸으로 (밀어내기 · 포위 막음 · 반격 방어전). 그 새벽엔 안 움직임
func _baron_reset() -> void:
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)):
		return
	baron_flag["k"] = int(baron_flag.get("base", 8))
	baron_flag["hold"] = true
	baron_flag.erase("forced")
	baron_flag.erase("warned")


## 남작군 ⚑는 살아 있는 강한 몹 (검문소 대장 등) 칸에 서지 않음 — 그 몹이 사라지고 길이 열리므로. 그 칸이면 step 쪽 (−1 = 성, +1 = 출발 칸)으로 한 칸 더
func _baron_free_k(k: int, step: int) -> int:
	var map: NightMapData = load(FRONTIER_MAP)
	for id: String in map.strong:
		var s: Dictionary = map.site(id)
		if String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k and not field_flags.has("slain:" + id):
			return k + step
	return k


## 새벽마다 (C-134): 나타남 (8일 06:00, 감찰 S · A면 10일 · C면 7칸) → 넓힌 일이 없으면 성 쪽으로 1칸 (감시면 2칸, 영지민 처음 50 넘으면 +1)
## → 열린 포탈 거점 칸이면 그날 밤 포위 · 성 (0칸)이면 그날 밤 반격 방어전. 동 문지기를 잡으면 그 자리에서 멈춤 (결전만 남음)
func _baron_dawn(dawn_day: int, expanded: bool, notes: Array[String], pushed: bool = false, finale_lost: bool = false) -> void:
	if not is_field() or territory == null or act_over != "" or opening.west_phase():  # 송곳니를 잡을 때까지 ⚑ 멈춤 (C-143)
		return
	var r: FieldRules = load("res://data/field/rules.tres")
	if finale_lost:  # 결전 패배 (C-119 반격 예고는 _dwarf_dawn): ⚑를 성 앞 2칸에 → 새벽마다 넓히기와 상관없이 1칸
		var base: int = int(baron_flag.get("base", r.baron_start_k))
		baron_flag = {"k": 2, "base": base, "day": int(baron_flag.get("day", dawn_day)), "forced": true, "warned": true, "grew": bool(baron_flag.get("grew", false))}
		notes.append("남작군 깃발이 성 앞 2칸에 꽂혔습니다.")
		territory.reasons.advise_defense()  # 방어 권유 (C-138)
		return
	if oath_story:
		_varg_dawn(dawn_day, notes)
	if field_flags.has("gate:east") and not bool(counter.get("finale", false)):
		if not baron_flag.is_empty() and not bool(baron_flag.get("gone", false)):
			baron_flag["gone"] = true
			notes.append("남작군 깃발이 물러갔습니다. 사병대장을 잃은 군대는 남작의 성벽 뒤로 숨었습니다. 이제 남은 건 남작 본인뿐입니다.")
		elif baron_flag.is_empty():
			baron_flag = {"gone": true}
		return
	if bool(baron_flag.get("gone", false)):
		return
	if baron_flag.is_empty():
		var grade: String = String(territory.audit.result.get("grade", ""))
		var appear: int = r.baron_late_day if grade in ["S", "A"] and not oath_story else story_date(r.baron_appear_day)
		if dawn_day < appear:
			return
		var k: int = r.baron_c_start_k if grade == "C" else r.baron_start_k
		baron_flag = {"k": k, "base": k, "day": dawn_day}
		if oath_story:  # 새 이야기 (C-260): 깃발은 이틀 서 있고, 오늘 밤엔 선발대가 옴
			notes.append("세바스: 동쪽 큰길에 금빛 태양 깃발이 섰습니다. 장부로 안 되니 창을 보냈군요. 본대보다 먼저 **오늘 밤** 선발대가 성 앞까지 올 겁니다.%s" % _defense_hint(" (낮에 방어 시설을 지을 수 있음)"))
			territory.reasons.advise_defense()
			_call_vanguard(dawn_day)
			return
		notes.append("세바스: 동쪽 큰길 %d칸에 금빛 태양 깃발이 섰습니다. 장부로 안 되니 창을 보냈군요. 가만히 계시면 저 깃발이 대문 앞에 꽂힙니다. (밤마다 영지를 넓히면 멈춤 · 깃발 칸에서 이기면 물러감)" % k)
		return
	if oath_story:
		_call_vanguard(dawn_day)  # 다른 군대와 겹쳤으면 비는 밤에
		if dawn_day < int(baron_flag.get("day", dawn_day)) + BaronPlan.rules().flag_wait and not pushed:
			return
	var refugees: int = int(baron_flag.get("refugees", 0))
	if refugees > 0:  # 밀어낸 다음 새벽: 남작령 사람들이 갈림길 면접 없이 들어옴
		territory.book.add_new(refugees, "migrant")
		baron_flag.erase("refugees")
		notes.append("남작령 사람 %d명이 짐을 싸서 우리 쪽으로 왔다. 「거기보단 낫겠지요.」 (영지민 +%d)" % [refugees, refugees])
	if pushed:
		_baron_reset()
		baron_flag["refugees"] = r.baron_residents
		baron_flag.erase("hold")
		notes.append("남작군 깃발이 %d칸으로 물러갔습니다." % int(baron_flag.k))
		return
	var siege_res: String = String(baron_flag.get("siege", ""))
	baron_flag.erase("siege")
	if siege_res == "held" or bool(baron_flag.get("hold", false)):
		if siege_res == "held":
			_baron_reset()
			notes.append("거점을 지켜 냈습니다. 남작군 깃발이 %d칸으로 물러갔습니다." % int(baron_flag.k))
		baron_flag.erase("hold")
		return
	var steps: int = 0
	var why: PackedStringArray = []
	if bool(baron_flag.get("forced", false)):
		steps = 1
		why.append("결전에서 진 뒤")
	elif siege_res == "lost":
		steps = 1
		why.append("거점을 잃음")
	elif not expanded:
		steps = 2 if territory.suspicion >= r.baron_watch_suspicion else 1
		why.append("어젯밤 영지를 넓히지 않음" + (" · 의심 감시 (2칸)" if steps == 2 else ""))
	if not bool(baron_flag.get("grew", false)) and territory.book.people.size() > r.baron_pop:
		baron_flag["grew"] = true
		steps += 1
		why.append("영지민이 %d명을 넘어 눈에 띔 (+1칸)" % r.baron_pop)
	if territory.secret.take_baron_flag_report():  # 남작의 보고서가 감찰 뒤에 감 (C-161, 의심 70↑ 한 번)
		steps += r.baron_report_steps
		why.append("남작의 보고서 (+%d칸)" % r.baron_report_steps)
	var before: int = int(baron_flag.k)
	var aim: int = maxi(before - steps, 0)
	baron_flag["k"] = _baron_free_k(aim, -1)
	var k_now: int = int(baron_flag.k)
	if k_now != aim:
		why.append("강한 몹이 지키는 %d칸을 건너뜀" % aim)
	if steps == 0:
		notes.append("남작군 깃발은 %d칸에 머물러 있습니다. (어젯밤 영지를 넓힘)" % k_now)
		return
	notes.append("남작군 깃발이 다가왔습니다: %d칸 → %d칸 (%s)" % [before, k_now, " · ".join(why)])
	if k_now <= r.baron_near and k_now > 0 and not bool(baron_flag.get("warned", false)):
		baron_flag["warned"] = true
		notes.append("세바스: 아가씨, 깃발이 보입니다. 방어 준비를 권합니다.")
		if territory != null:  # 방어 시설 짓기 창 (C-138)
			territory.reasons.advise_defense()
	if k_now == 0:
		if counter.is_empty():
			counter = {"day": dawn_day, "realm": "east", "finale": false}
			notes.append("세바스: 남작군이 대문 앞에 깃발을 꽂았습니다. **오늘 밤** 성으로 옵니다.%s" % _defense_hint(" 방어 시설을 손봐 두십시오."))
		return
	if siege.is_empty():
		var map: NightMapData = load(FRONTIER_MAP)
		for s: Dictionary in map.sites:
			var at: String = String(s.id)
			if String(s.get("realm", "")) == "east" and String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == k_now \
					and field_flags.has("base_open:" + at) and int(field_flags.get("base_closed:" + at, 0)) <= dawn_day:
				siege = {"day": dawn_day, "site": at, "baron": true}
				notes.append("세바스: 남작군 깃발이 %s에 닿았습니다. **오늘 밤** 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다." % String(s.get("name", "")))


## 선발대를 오늘 밤에 걺 (C-260). 이미 다른 군대가 잡혀 있으면 그 밤이 지난 새벽에 다시
func _call_vanguard(dawn_day: int) -> void:
	if field_flags.has("vanguard") or not counter.is_empty():
		return
	counter = {"day": dawn_day, "realm": "east", "finale": false, "vanguard": true}
	territory.reasons.vanguard = "wait"


## 10일 밤이 지난 새벽 (C-260): 바르그가 큰길로 내려옴 → 동 14칸 거점이 비어 열리고, 흔적 없이도 바르그에게 갈 수 있음
func _varg_dawn(dawn_day: int, notes: Array[String]) -> void:
	var r: BaronRules = BaronPlan.rules()
	if dawn_day < story_date(r.prep_day + 1) or field_flags.has("varg_road") or field_flags.has("gate:east") or not field_flags.has("vanguard"):
		return
	field_flags["varg_road"] = true
	if not field_flags.has("base_open:" + r.varg_base):
		field_flags["base_open:" + r.varg_base] = true
		sync_portal()  # C-335
		edict_set.grow("plant_banner")
	notes.append("세바스: 「금니 바르그가 제 성을 비우고 큰길로 내려왔답니다. 금고를 싣고요.」 (동쪽 %s에서 밤을 시작할 수 있습니다)" % String((load(FRONTIER_MAP) as NightMapData).site(r.varg_base).get("name", "방앗간 마을")))


## 해 질 녘 · 영주 집 창 한 줄 (C-134): 「남작군 — 성까지 n칸」 ("" = 없음 · 사라짐)
func baron_text() -> String:
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)):
		return ""
	return "남작군 — 성까지 %d칸%s" % [int(baron_flag.get("k", 0)), " (아직 움직이지 않음)" if baron_waiting() else ""]


## 새 이야기 (C-260): 깃발이 선 뒤 이틀은 본대를 기다리며 서 있음
func baron_waiting(night_day: int = -1) -> bool:
	return oath_story and not baron_flag.is_empty() and (night_day if night_day > 0 else next_night_day()) + 1 < int(baron_flag.get("day", 0)) + BaronPlan.rules().flag_wait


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
				var tid: String = String(sp.id) if sp.has("id") else random_trinket(String(sp.get("source", "")))
				if tid != "":
					notes.append(add_trinket(tid))
			"exclusive":  # 동료 전용 아이템의 핵심 재료 (C-264)
				if give_exclusive_core(String(sp.id)):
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
	if oath_story and territory != null and territory.gate_whole():  # 성의 포탈이 멀쩡함 (C-335): 이 밤 마을과 이을 수 있음
		field_flags["gate_fixed"] = true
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
	if territory != null:  # 의심 구간 사건 (C-162): 낮에 바뀐 이웃 영지 분노 (늑대인간 사자 · 헌금 요구 · 밀정)
		var moved: Dictionary = territory.band_events.take_rage()
		for realm: String in moved:
			if realm_rage.has(realm):
				realm_rage[realm] = clampi(int(realm_rage[realm]) + int(moved[realm]), rage_floor() if realm != "east" else 0, 100)
	night.rage = realm_rage.duplicate()
	night.rage_floor = rage_floor()  # C-135
	night.trap_night = territory != null and territory.audit.trap == "" and night.day == territory.rules.audit_trap_day  # 남작의 덫 (C-137)
	night.oath_story = oath_story
	night.west_only = opening.west_phase()  # 서장 (C-139 · C-143): 송곳니를 잡을 때까지 서 줄기 1~5칸 한 줄 (C-146), 분노 · ⚑ 멈춤
	night.bram_id = opening.bram_id()
	_open_pack(night, true)
	night.side_state = quests.night_state() if is_field() and territory != null else {}  # 서브 퀘스트 (C-141)
	night.baron = baron_flag.duplicate()
	night.dwarf_favor = dwarf_favor
	night.favor_quest_open = dwarf_favor >= night.rules.favor_quest_from and favor_quest_day < 0  # 드워프 의뢰는 한 번 (C-141)
	if territory != null and day >= territory.rules.dark_from_day and night.home_site == "castle" and territory.dark_merchant.cart_due(day, true, rng.randf()):  # 어둠의 상인 (C-099, 8일 전엔 주사위도 안 굴림)
		territory.dark_merchant.contract_open = recruit_stage() >= 3  # 명인 계약서는 문지기를 잡은 뒤 (C-123)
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
	if not siege.is_empty() and int(siege.day) == day:
		night.siege_site = String(siege.site)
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
	night.rescue_pins = rescue_pins(day)  # ★4 기한 구출 (C-099)
	night.story_pins = stories.night_pins() if dark_growth() else []  # 사연 자리 (C-203 4-3): 낮 준비를 끝냈고 그 동료가 파티에 있을 때
	var points: Dictionary = recruit_points()
	night.recruit_points = points
	night.reserved = reserved_sites()
	night.place_pins()
	night.place_oath_rescues(_rescue_pin_info(_open_rescues(night.day)))
	night.place_prep()
	return night


## 한 번뿐인 이야기 전투가 기다리는 칸 (C-332): 끝날 때까지 다른 핀 · 작은 일을 안 놓음. 구출 자리 · 영입 쪽지 자리 (마을 의뢰 · 현상수배는 밤 지도가 앎)
func reserved_sites() -> Array[String]:
	var out: Array[String] = []
	if oath_story:
		for named: String in RESCUES:
			var data: RescueData = rescue_data(named)
			if data != null and data.night_day > 0 and not _has_named(named) and not oath_done.has(named):
				out.append(data.night_site)
		if not field_flags.has("prep10:powder"):  # 10일 화약 수레 (메인)
			out.append(String(BaronPlan.rules().preps.powder.site))
	for at: String in rescue_pins(current_day()):
		out.append(at)
	return out


## 밤 지도에 넘기는 구출 자리 (C-259)
func _rescue_pin_info(list: Array[RescueData]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for data: RescueData in list:
		out.append(rescue_info(data))
	return out


static func rescue_info(data: RescueData) -> Dictionary:
	var battle: EncounterData = load(rescue_battle_path(data.id))
	return {"named": data.id, "name": data.display_name, "site": data.night_site, "title": data.night_title, "hint": data.night_hint, "level": battle.enemy_level, "mult": [battle.enemy_hp_mult, battle.enemy_atk_mult],
		"enemies": "|".join(PackedStringArray(battle.enemies.map(func(u: UnitData) -> String: return u.id)))}


## 새 이야기: 1일 밤 귀환을 끝낸 뒤의 밤이면 길목에 브람 구출을 엶 (식당 · 창고 준비와 상관없음 — 송곳니 굴만 준비를 봄)
## keep = 진짜 밤 (런에도 남겨 서장 줄이 그 밤의 출발 · 구출 단계로 넘어감), false = 낮에 보는 지도 (런은 안 바뀜)
func _open_pack(night: NightMapLogic, keep: bool) -> void:
	if oath_story and opening.active() and opening.done.has(OpeningQuest.RETURN_STEPS[0]):
		night.flags[NightMapLogic.PACK_OPEN_FLAG] = true
		if keep:
			field_flags[NightMapLogic.PACK_OPEN_FLAG] = true


## 첫 밤을 다녀왔나 (C-222): 그 전엔 낮에 지도 버튼 · M이 없음
func day_map_open() -> bool:
	return is_field() and territory != null and (territory.unlocks.events.has("night_return") or not opening.west_phase())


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
	night.rage = realm_rage.duplicate()
	night.rage_floor = rage_floor()
	night.oath_story = oath_story
	night.west_only = opening.west_phase()
	night.bram_id = opening.bram_id()
	_open_pack(night, false)
	night.baron = baron_flag.duplicate()
	night.no_fog = has_edict("shadow_lord")
	if territory != null:
		night.stage = territory.stage
		night.wagon = territory.count_built("stable") > 0
		night.wagon_cut = territory.level_bonus("stable")
		night.sus.value = territory.suspicion
		night.stock_have = {"mana_lantern": int(territory.items.get("mana_lantern", 0)), "steel": territory.amount_of("steel")}  # 숨은 자리 여는 값 (C-318: 열린 숨은 자리 표시)
	night.place_known_pins()
	night.place_oath_rescues(_rescue_pin_info(oath_rescues(night.day)))
	night.place_prep()
	return night


## 칙령이 밤 지도에 거는 것 (C-055): 박쥐 떼 · 밤의 지도책 · 피 냄새 맡는 개 · 새벽 지각생 · 그림자 군주 · 관 밖의 새벽 · 그림자 4장 · 야간 행군령
func _apply_night_edicts(night: NightMapLogic) -> void:
	_reset_night_edicts()
	night.scout_left += roundi(edict_value("bat_swarm"))
	night.move_mult -= edict_value("night_atlas") / 100.0
	if has_edict("blood_hound"):
		night.scent_free = true
		night.scent_blood_pct = edict_value("blood_hound")
	night.sun_grace = roundi(edict_value("late_return"))
	night.no_fog = has_edict("shadow_lord")
	var extra: int = roundi(edict_value("shadow_lord") + edict_value("outside_dawn")) + decree_night_minutes
	if edict_tag_level("shadow") >= 4:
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
	edict_set.grow("night_atlas", night.revealed)  # 칙령 「밤의 지도책」
	for key: String in night.loot:
		var amount: int = night.loot[key]
		var full: int = amount
		if key != "exp" and key != "residents" and amount > 0:
			amount -= floori(amount * lost_ratio)
		if amount > 0 and SUPPLY_KEYS.has(key) and has_edict("supply_line"):  # 칙령 「보급선」: 자원 +30%
			amount = roundi(amount * (1.0 + edict_value("supply_line") / 100.0))
			full = roundi(full * (1.0 + edict_value("supply_line") / 100.0))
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
	var expanded: bool = _night_expanded(night)  # 남작군 ⚑ (C-134): 깃발을 합치기 전에 새로 한 일을 셈
	_spoils_night_marks(night)  # 금색 보장 · 두 번 고르기 (C-129): 깃발을 합치기 전에 새로 생긴 것을 셈
	for flag: String in night.flags:
		field_flags[flag] = night.flags[flag]  # "looted:<자리>"는 날짜 (C-053)
	if oath_story and territory != null and night.map.sites_by_role("base").any(func(at: String) -> bool: return night.base_open(at)):
		sync_portal()  # C-335
	count_strong_kills()
	captives.append_array(night.captives)
	night_wins = night.wins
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
	if night.blood_spent != 0:  # 지도 능력 · 제단에 쓴 영지 피 (C-053)
		if territory != null:
			territory.blood = maxi(territory.blood - night.blood_spent, 0)
		else:
			blood = maxi(blood - night.blood_spent, 0)
	if night.fake_hunt_done and territory != null:  # 가짜 뱀파이어 사냥 → 내일 새벽 의심 − (C-057)
		territory.secret.fake_hunt()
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
		_recruit_dawn(notes)  # 영입 쪽지: 끝낸 사람이 아침에 합류 (C-123)
		_story_dawn(notes)
	if night.main_lost and story_fight_left(night.day):  # C-325
		_delay_story(night.day + 1)
		notes.append("세바스: 「서두르실 것 없습니다, 아가씨. 하루 늦춰 다시 가시지요. 다음 일도 그만큼 기다려 줄 겁니다.」 (이야기 날짜가 하루 밀림)")
	_rescue_dawn(night.day + 1, notes)
	if bool(hunters.get("skipped", false)) and territory != null:  # 군대가 오는 밤에 사냥을 나감 → 무방비 = 0웨이브 결과 (C-050 · C-119)
		if hunters.has("counter"):
			notes.append("아가씨가 사냥을 나간 사이 군대가 영주 집 앞에 왔습니다.")
			notes.append_array(_finish_counter(0, {}))
		else:
			var res: Dictionary = HuntersLogic.apply_result(territory, 0, {})
			pending_hp_penalty += int(res.lord_hp_penalty)
			notes.append("아가씨가 사냥을 나간 사이 교단이 영주 집 앞에 왔습니다.")
			notes.append_array(res.lines)
			if act_over == "":
				act_over = "exposed"
		hunters = {}
	_baron_dawn(night.day + 1, expanded, notes, night.baron_pushed, night.finale_result == "lost")  # 남작군 ⚑ (C-134): 반격 결과 (사냥을 나간 밤) 뒤에
	_rescue_rumors(night.day + 1, notes)  # 깃발이 옮겨 간 뒤 (C-292)
	if territory != null:  # 큰길 봉쇄 (C-138): ⚑를 봤나 · 밀어냈거나 검문소 대장을 쓰러뜨리면 다음 날 임시 장날
		territory.reasons.baron_seen = territory.reasons.baron_seen or not baron_flag.is_empty()
		if night.baron_pushed or night.checkpoint_slain:
			var road: String = territory.reasons.open_road(night.day + 1)
			if road != "":
				notes.append(road)
	if night.trap_night:  # 남작의 덫 (C-137)
		_trap_dawn(night.trap_cleared, notes)
	if night.suspicion > 0:
		notes.append("어젯밤 일로 영지에 수군거림이 돕니다. (%s +%d)" % [territory.secret.gauge_name() if territory != null else "의심", night.suspicion])
	night_done = true
	rescued_tonight.clear()
	picks_left = _picks_for_night(gatekeeper_tonight != "")
	if opening.active():  # 서장 (C-139 · C-143): 송곳니를 잡은 밤은 첫 전리품 (칙령 3장), 아니면 자원 정산만
		var fang: bool = night.flags.has("slain:" + OpeningQuest.FANG_SITE) and not opening.done.has("p_spoils")
		picks_left = 1 if fang else 0
		opening_spoils = fang
		for s: Dictionary in opening.tick({"returned": true, "night": night}):
			notes.append("★ 서장 %d/%d 완료 · %s%s" % [opening.number(String(s.id)), OpeningQuest.steps().size(), String(s.title), " (%s)" % String(s.reward_text) if String(s.reward_text) != "" else ""])
		notes.append_array(opening.take_messages())
	if is_field() and territory != null:  # 퀘스트 (C-141): 이 밤의 단계 · 끝 · 보상 (퀘스트 전리품 · 「찾아온 사람들」은 귀환 화면이)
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
	picks_left = 0
	var notes: Array[String] = []
	_baron_dawn(current_day() + 1, false, notes)  # 쉰 밤 = 넓힌 일 없음 (C-134)
	if territory != null and not baron_flag.is_empty():  # C-138
		territory.reasons.baron_seen = true
	if territory != null and territory.audit.trap == "" and current_day() == territory.rules.audit_trap_day:  # 6일 밤을 쉼 = 상자를 못 치움 (C-137)
		_trap_dawn(false, notes)
	_recruit_dawn(notes)  # 영입 쪽지 (C-123): 쉰 밤에도 아침 합류
	_story_dawn(notes)
	_open_rescues(current_day())
	_rescue_dawn(current_day() + 1, notes)
	_rescue_rumors(current_day() + 1, notes)
	if is_field() and territory != null:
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


## 장터에서 산 장비를 바로 가방으로
func collect_bought_gear() -> void:
	if territory == null:
		return
	for bought: Dictionary in territory.castle.bought_gear:
		add_gear(bought.id, bought.grade)
	territory.castle.bought_gear.clear()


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

## 칙령 총 칸: 3으로 시작 → 2단계 승급 4 → 3단계 승급 5 → 처음으로 문지기를 잡으면 6 (cards.md 2장, C-129)
func edict_slots() -> int:
	var slots: int = plan.edict_slots_base
	if territory != null:
		slots += mini(maxi(territory.stage - 1, 0), 2)
		if oath_story and territory.day >= plan.edict_slot_day:  # 새 이야기 (C-308): 감찰 준비가 시작되는 5일 새벽에 하나
			slots += 1
	if field_flags.keys().any(func(k: String) -> bool: return k.begins_with("gate:")):
		slots += 1
	return slots


## 그 쪽 칸 수 (C-297): 전투 = 총 칸의 절반을 올림, 영지 = 나머지 (3 → 2+1 · 4 → 2+2 · 5 → 3+2 · 6 → 3+3)
func edict_slots_of(side: CardData.Slot) -> int:
	return ceili(edict_slots() / 2.0) if side == CardData.Slot.BATTLE else floori(edict_slots() / 2.0)


## 칸 수 한 줄: 「전투 1/2 · 영지 1/1 · 서랍 2/4」 (귀환 · 퀘스트 보상 화면)
func edict_count_text() -> String:
	return "전투 %d/%d · 영지 %d/%d · 서랍 %d/%d" % [edict_set.battle.size(), edict_slots_of(CardData.Slot.BATTLE), edict_set.home.size(), edict_slots_of(CardData.Slot.HOME),
		edict_set.drawer.size(), drawer_slots()]


## 서랍 칸: 4 → 영주 집 서재에서 피 30 → 5 · 피 60 → 6 (C-306: 피 상한 100인 1단계에서도 살 수 있게)
func drawer_slots() -> int:
	return plan.drawer_slots_base + edict_set.drawer_bought


## 서랍을 한 칸 더 넓히는 피. 더 못 넓히면 -1
func drawer_slot_cost() -> int:
	if edict_set.drawer_bought >= plan.drawer_slot_costs.size():
		return -1
	return plan.drawer_slot_costs[edict_set.drawer_bought]


func buy_drawer_slot() -> bool:
	var cost: int = drawer_slot_cost()
	if cost < 0 or not _take_blood(cost):
		return false
	edict_set.drawer_bought += 1
	return true


func has_edict(card_id: String) -> bool:
	return edict_set.has(card_id)


## 칙령 효과 첫 수치 (「+」 · 거울 복사 반영, 장착 안 했으면 0)
func edict_value(card_id: String) -> float:
	return edict_set.value(card_id)


## 전투에 넘기는 칙령 효과 (EncounterData.edicts): 전투 안에서 쓰는 카드 수치 + 태그 단계
func edict_battle_values() -> Dictionary:
	var values: Dictionary = {}
	for card_id: String in ["sharp_fangs", "dread_aura", "cold_gaze", "blood_cycle", "blood_pact", "night_march", "shadow_back"]:
		if has_edict(card_id):
			values[card_id] = edict_value(card_id)
	if has_edict("undying_coffin") and not coffin_spent:
		values["undying_coffin"] = edict_value("undying_coffin")
	if has_edict("blood_oath"):  # 피의 서약의 대가: 동료가 받는 피해 + (C-297)
		values["blood_oath_cost"] = edict_set.value2("blood_oath")
	if edict_set.has("benevolent_lord", CardData.Slot.BATTLE) and territory != null and territory.secret.scale_stage() >= 2:  # 자애로운 영주: 통치 저울 +50↑ (C-157)
		values["benevolent_lord"] = edict_set.value("benevolent_lord", CardData.Slot.BATTLE)
	var stage: int = territory.secret.scale_stage() if territory != null else 0
	if stage <= -2:  # 「공포의 기운」 기본 (C-160): 저울 −50↓이면 칙령 없이 약화 3초, 칙령이 있으면 +3초
		values["dread_aura"] = float(values.get("dread_aura", 0.0)) + plan.scale_dread_bonus if values.has("dread_aura") else plan.scale_dread_seconds
	elif stage >= 2 and not prayer_spent:  # 「영지의 기도」 (C-160): 저울 +50↑, 밤에 한 번 영주 HP 30%↓ 보호막
		values["land_prayer"] = plan.scale_prayer_shield
	values["tag_blood"] = edict_tag_level("blood")
	return values


## 영지가 칙령을 보게 함 (같은 객체를 나눠 씀: 고르면 영지에도 바로)
func _link_edicts() -> void:
	edict_set.plus_mult = plan.edict_plus_mult
	if territory != null:
		territory.edict_set = edict_set


## 장착한 칙령의 태그별 장수 (거울 복사 포함): {"blood": 2, …}
func edict_tag_counts() -> Dictionary:
	return edict_set.tag_counts()


## 태그 보너스 단계 (cards.md 5장): 0 · 2 · 4 · 6
func edict_tag_level(tag: String) -> int:
	return edict_set.tag_level(tag)


## 이번 고르기가 금색(희귀 이상) 1장을 보장하는가 (C-129): 강한 몹 처치 · 가장 깊은 거점을 처음 엶 · 포위 방어 승리 ·
## edict_gold_wins (7)승 이상 · 현상수배 처치 · 문지기 처치 두 번째 고르기 (고정 전투 런은 보스 밤)
func edict_gold_guaranteed() -> bool:
	if not quest_spoil_now.is_empty():  # 퀘스트 전리품 (C-141): 💀4만 금색 보장
		return int(quest_spoil_now.get("grade", 3)) >= 4
	return is_bonus_pick() or is_boss_night() or night_wins >= plan.edict_gold_wins or bounty_tonight or spoils_gold_night


## 두 번째 고르기 (금색 보장, 유니크 후보 포함): 밤 지도 = 문지기를 잡은 밤, 고정 전투 런 = 보스 밤
func is_bonus_pick() -> bool:
	return quest_spoil_now.is_empty() and (gatekeeper_tonight != "" if is_field() else boss_killed) and picks_left == 1


## 귀환 정산 (C-129): 이 밤에 새로 생긴 깃발로 금색 보장 · 문지기 이름을 셈 (field_flags에 합치기 전에 부름)
func _spoils_night_marks(night: NightMapLogic) -> void:
	for key: String in night.flags:
		if field_flags.has(key):
			continue
		if key.begins_with("slain:"):  # 강한 몹 (경계 강적 · 문지기)
			spoils_gold_night = true
			var at: String = key.get_slice(":", 1)
			if String(night.map.site(at).get("role", "")) == "gate":
				gatekeeper_tonight = String(night.map.strong.get(at, {}).get("name", "문지기"))
		elif key.begins_with("base_open:"):  # 영지 가장 깊은 거점 (20칸)을 처음 엶 (교차 마을 · 다른 거점은 아님)
			edict_set.grow("plant_banner")  # 칙령 「깃발 꽂기」: 새로 연 거점마다 (C-297)
			var s: Dictionary = night.map.site(key.get_slice(":", 1))
			if String(s.get("kind", "")) == "trunk" and int(s.get("trunk_k", 0)) == 20:
				spoils_gold_night = true
		elif key.begins_with("wanted:"):  # 현상수배 처치
			bounty_tonight = true
	if night.baron_pushed:  # 남작군 ⚑ 밀어내기 (C-134): 전리품 금색 보장
		spoils_gold_night = true
	if night.siege_result == "held":  # 포위 방어 승리
		spoils_gold_night = true


## 지금 고를 전리품 3장. 이미 뽑아 둔 게 있으면 그대로 (저장 · 불러오기로 다시 뽑지 못하게)
func make_spoils_offer() -> Array[Dictionary]:
	if edict_offer.is_empty():
		edict_offer = _draw_spoils()
	var list: Array[Dictionary] = []
	for entry: String in edict_offer:
		list.append(spoil_info(entry))
	return list


## 전리품 한 장 설명: {entry, kind, id, card (칙령이면), name, text, plus (이미 가진 칙령 → 「+」)}
func spoil_info(entry: String) -> Dictionary:
	var kind: String = entry.get_slice(":", 0)
	var id: String = entry.get_slice(":", 1) if entry.contains(":") else ""
	var info: Dictionary = {"entry": entry, "kind": kind, "id": id, "card": null, "name": "", "text": "", "plus": false}
	match kind:
		"edict":
			var card: CardData = load_edict(id)
			info.card = card
			info.name = card.display_name if card != null else id
			info.text = card.effect_text if card != null else ""
			info.plus = edict_set.owns(id)
		"decree":
			var decree: Dictionary = plan.decrees.get(id, {})
			info.name = String(decree.get("name", id))
			info.text = String(decree.get("text", ""))
		"refine":
			info.name = "칙령 다듬기"
			info.text = "장착한 칙령 하나를 「+」로 (효과 ×%s)" % str(plan.edict_plus_mult)
		"trinket":  # 장신구 (C-056)
			var tdata: EquipmentData = load("res://data/equipment/%s.tres" % id)
			info.name = tdata.display_name
			info.text = String(TRINKET_TEXT.get(tdata.option, tdata.option)) + " · 같은 것을 또 얻으면 「+」 (최대 HP +5%씩)"
			info.plus = gear.any(func(g: Dictionary) -> bool: return g.id == id)
		"blueprint":  # 설계도 (C-054) + 그 건물 마법 재료 (C-173)
			var data: BuildingData = TerritoryLogic.building_data(id)
			info.name = (data.display_name if data != null else id) + (territory.blueprint_bonus_text(id) if territory != null else "")
			info.text = (" · ".join(territory.tip_plain(data, 1)) if territory != null else " · ".join(data.tooltip)) if data != null else ""
		"visitor":  # 찾아온 사람 (C-054): 숙련 ★3, 드물게 장인
			if id == "sup" or id == "hunter":  # 감독 ★2 · 모험가 ★3 (C-099)
				var star: int = int(entry.get_slice(":", 2))
				var who: Dictionary = _visitor_sup_info(entry)
				if id == "sup" and String(who.fit) != "":  # 누구인지 · 무엇을 잘하는지 (C-307)
					var tr: TerritoryRules = _territory_rules()
					info.name = "관리인 %s %s" % [who.name, "★".repeat(star)]
					var lines: PackedStringArray = ["%s 효율 +%d%%%s" % [TerritoryLogic.building_data(String(who.fit)).display_name, roundi(tr.sup_fit_bonus[star - 1] * 100.0), " (아직 없는 건물)" if territory == null or territory.count_built(String(who.fit)) == 0 else ""]]
					for tid: String in who.traits:
						lines.append("%s: %s" % [tr.sup_traits[tid].name, tr.sup_traits[tid].text])
					info.text = " · ".join(lines)
					info.other = "다른 건물은 +%d%%" % roundi(tr.sup_other_bonus[star - 1] * 100.0)
					return info
				info.name = "%s %s" % ["관리인 후보" if id == "sup" else "동료 후보", "★".repeat(star)]
				info.text = "내일 아침 성에 옵니다. " + ("건물 하나를 잘 감독합니다." if id == "sup" else "밤에 데려갈 수 있습니다 (길드 자리 1).")
				return info
			var artisan: String = entry.get_slice(":", 2) if entry.get_slice_count(":") > 2 else ""
			var r: TerritoryRules = _territory_rules()
			info.name = String(r.artisans[artisan][0]) if artisan != "" else "숙련 일꾼 (%s ★3)" % id_skill_name(id)
			info.text = ("장인 — %s에 앉히면 「명품」" % TerritoryLogic.building_data(String(r.artisans[artisan][1])).display_name) if artisan != "" else "갈림길에 숙련 일꾼이 찾아왔습니다. 바로 영지민으로."
	return info


func id_skill_name(skill: String) -> String:
	if territory != null:
		return String(territory.book.table.skills.get(skill, skill))
	return skill


## 이 전리품을 고르려면 대상을 골라야 하나: 칙령 다듬기 · 칸과 서랍이 다 찬 새 칙령 · 서랍이 찬 포고 (→ 불태울 것)
func spoil_needs_target(entry: String) -> bool:
	var info: Dictionary = spoil_info(entry)
	match String(info.kind):
		"refine":
			return true
		"edict":
			return not info.plus and edict_room(String(info.id)) == CardData.Slot.EITHER and edict_set.drawer.size() >= drawer_slots()
		"decree":
			return edict_set.drawer.size() >= drawer_slots()
	return false


## 전리품을 고른다. target = 칙령 다듬기면 「+」할 장착 칙령, 자리가 없으면 불태울 칙령 · 포고 (피 +10). 성공하면 true
func pick_spoil(entry: String, target: String = "") -> bool:
	if not edict_offer.has(entry):
		return false
	var info: Dictionary = spoil_info(entry)
	var id: String = info.id
	match String(info.kind):
		"edict":
			if info.plus:
				if edict_set.is_plus(id):
					return false
				edict_set.plus.append(id)
			elif opening_spoils and opening.active() and _place_in_drawer(id, ""):  # 서장 첫 칙령은 서랍으로 (C-267): 끼우는 것을 낮에 직접 해 봄 (p_edict)
				pass
			elif not _place_edict(id, target):
				return false
		"decree":
			if not _place_in_drawer(EdictSet.DECREE_PREFIX + id, target):
				return false
		"refine":
			if not edicts.has(target) or edict_set.is_plus(target) or target == EdictSet.MIRROR:
				return false
			edict_set.plus.append(target)
		"blueprint":
			if territory == null or territory.grant_blueprint(rng, id) == "":
				return false
		"trinket":
			add_trinket(id)
		"visitor":
			if territory == null:
				return false
			if id == "sup" or id == "hunter":  # 감독 · 모험가 (C-099): 다음 아침 성에
				var come: Dictionary = {"type": id, "why": "찾아온 사람"}
				come.merge(_visitor_sup_info(entry))
				territory.arrivals.append(come)
				var said: Array[String] = []
				_take_arrivals(said)  # 새벽 = 아침: 바로 성에
				if last_night.has("notes"):
					last_night.notes.append_array(said)
			else:
				_welcome_visitor(id, String(entry.get_slice(":", 2)) if entry.get_slice_count(":") > 2 else "")
		_:
			return false
	if opening_spoils:  # 서장 「첫 전리품」 (C-139)
		opening_spoils = false
		opening.note("spoils")
	_end_pick()
	return true


## 칙령 다듬기로 「+」할 수 있는 장착 칙령
func refine_targets() -> Array[String]:
	var list: Array[String] = []
	for card_id: String in edicts:
		if not edict_set.is_plus(card_id) and card_id != EdictSet.MIRROR and not list.has(card_id):
			list.append(card_id)
	return list


## 이 칙령이 들어갈 빈 칸이 있는 쪽 (「둘 다」는 전투 먼저). 없으면 EITHER
func edict_room(card_id: String) -> CardData.Slot:
	for side: CardData.Slot in EdictSet.sides_for(card_id):
		if edict_set.cells(side).size() < edict_slots_of(side):
			return side
	return CardData.Slot.EITHER


## 자리가 없을 때 불태울 수 있는 것 (C-297): 새 칙령 = 같은 쪽에 낀 칙령 + 서랍 · 포고 = 서랍
func burn_targets(info: Dictionary) -> Array[String]:
	var list: Array[String] = []
	if String(info.kind) == "edict":
		for side: CardData.Slot in EdictSet.sides_for(String(info.id)):
			list.append_array(edict_set.cells(side))
	list.append_array(edict_set.drawer)
	return list


func _place_edict(card_id: String, burn: String) -> bool:
	var room: CardData.Slot = edict_room(card_id)
	if room != CardData.Slot.EITHER:
		edict_set.cells(room).append(card_id)
		return true
	if edict_set.drawer.size() < drawer_slots():
		edict_set.drawer.append(card_id)
		return true
	var worn: CardData.Slot = edict_set.side_of(burn)
	if worn != CardData.Slot.EITHER:
		if not EdictSet.sides_for(card_id).has(worn):
			return false
		var index: int = edict_set.cells(worn).find(burn)
		burn_edict(burn)
		edict_set.cells(worn).insert(index, card_id)
		return true
	if edict_set.drawer.has(burn):
		burn_edict(burn)
		edict_set.drawer.append(card_id)
		return true
	return false


func _place_in_drawer(entry: String, burn: String) -> bool:
	if edict_set.drawer.size() < drawer_slots():
		edict_set.drawer.append(entry)
		return true
	if edict_set.drawer.has(burn):
		burn_edict(burn)
		edict_set.drawer.append(entry)
		return true
	return false


## 칙령 · 포고를 불태움 (칸 · 서랍에서 사라짐, 피 +10). 받은 피 (없으면 0)
func burn_edict(entry: String) -> int:
	if edicts.has(entry):
		edict_set.cells(edict_set.side_of(entry)).erase(entry)
	elif edict_set.drawer.has(entry):
		edict_set.drawer.erase(entry)
	else:
		return 0
	if not EdictSet.is_decree(entry):
		edict_set.plus.erase(entry)
		edict_set.growth.erase(entry)
	_give_blood(plan.edict_burn_blood)
	return plan.edict_burn_blood


## 서랍 칙령을 제 쪽 빈 칸에 장착 (해 질 녘 · 새벽, C-297). to = 이 쪽에만 (제단에서 누른 줄).
## 그 쪽이 차 있으면 replace_id와 자리를 바꿈 (다른 쪽 칙령과는 못 바꿈). 성공하면 true
func equip_edict(card_id: String, replace_id: String = "", to: CardData.Slot = CardData.Slot.EITHER) -> bool:
	if not edict_set.drawer.has(card_id) or EdictSet.is_decree(card_id):
		return false
	var worn: CardData.Slot = edict_set.side_of(replace_id)
	if worn != CardData.Slot.EITHER:
		to = worn
	if to == CardData.Slot.EITHER:
		to = edict_room(card_id)
	if to == CardData.Slot.EITHER or not EdictSet.sides_for(card_id).has(to):
		return false
	var row: Array[String] = edict_set.cells(to)
	if row.size() < edict_slots_of(to):
		edict_set.drawer.erase(card_id)
		row.append(card_id)
		return true
	if worn == CardData.Slot.EITHER:
		return false
	row[row.find(replace_id)] = card_id
	edict_set.drawer[edict_set.drawer.find(card_id)] = replace_id
	return true


## 장착 칙령을 서랍으로 (서랍에 자리가 있을 때)
func unequip_edict(card_id: String) -> bool:
	if not edicts.has(card_id) or edict_set.drawer.size() >= drawer_slots():
		return false
	edict_set.cells(edict_set.side_of(card_id)).erase(card_id)
	edict_set.drawer.append(card_id)
	return true


## 장착 칙령 자리 옮기기 (같은 쪽 안에서, 거울 칙령은 바로 왼쪽 칸을 복사): step −1 = 왼쪽
func move_edict(card_id: String, step: int) -> bool:
	var row: Array[String] = edict_set.cells(edict_set.side_of(card_id))
	var index: int = row.find(card_id)
	var to: int = index + step
	if index < 0 or to < 0 or to >= row.size():
		return false
	row[index] = row[to]
	row[to] = card_id
	return true


## 장착 칙령을 side 쪽 칸 index로 (C-113 · C-297): 다른 칙령이 있으면 자리 바꿈, 빈 칸이면 맨 뒤 칸으로.
## 쪽을 넘는 것은 두 칙령이 모두 상대 쪽에 들어갈 수 있을 때만
func place_edict(card_id: String, side: CardData.Slot, index: int) -> bool:
	var from: CardData.Slot = edict_set.side_of(card_id)
	if from == CardData.Slot.EITHER or index < 0 or index >= edict_slots_of(side) or not EdictSet.sides_for(card_id).has(side):
		return false
	var old: Array[String] = edict_set.cells(from)
	var row: Array[String] = edict_set.cells(side)
	var at: int = old.find(card_id)
	if from == side and index == at:
		return false
	if index < row.size():
		var other: String = row[index]
		if not EdictSet.sides_for(other).has(from):
			return false
		old[at] = other
		row[index] = card_id
	else:
		old.remove_at(at)
		row.append(card_id)
	return true


## C-297 전 저장 (장착이 한 묶음): 순서대로 제 쪽 칸 → 넘치면 서랍 → 서랍도 넘치면 「+」 없는 낮은 등급부터 불태움 (피 +10)
func migrate_edicts() -> void:
	if edict_set.legacy.is_empty():
		return
	edict_set.drawer.append_array(edict_set.wear(edict_set.legacy, edict_slots_of(CardData.Slot.BATTLE), edict_slots_of(CardData.Slot.HOME)))
	edict_set.legacy.clear()
	var burned: PackedStringArray = []
	while edict_set.drawer.size() > drawer_slots():
		var list: Array = edict_set.drawer.filter(func(e: String) -> bool: return not EdictSet.is_decree(e) and load_edict(e) != null)
		if list.is_empty():
			break
		var rank: Callable = func(e: String) -> int: return load_edict(e).grade + (100 if edict_set.is_plus(e) else 0)
		var worst: String = list.reduce(func(a: String, b: String) -> String: return b if rank.call(b) < rank.call(a) else a)
		burned.append("「%s」" % load_edict(worst).display_name)
		burn_edict(worst)
	if not burned.is_empty() and territory != null:
		territory.castle.lines.append("칙령 칸이 전투와 영지로 나뉘었습니다. 서랍에 다 들어가지 않는 %s 불태웠습니다. (피 +%d)" % [BattleTypes.josa(" · ".join(burned), "을", "를"), burned.size() * plan.edict_burn_blood])


## 서랍의 포고를 쓴다 (한 번 쓰면 사라짐). 결과 문장 ("" = 못 씀)
func use_decree(decree_id: String) -> String:
	var entry: String = EdictSet.DECREE_PREFIX + decree_id
	if not edict_set.drawer.has(entry) or not plan.decrees.has(decree_id):
		return ""
	var decree: Dictionary = plan.decrees[decree_id]
	if territory == null and (decree.has("mood") or decree.has("plank") or decree.has("brick") or decree.has("suspicion")):
		return ""
	edict_set.drawer.erase(entry)
	if decree.has("mood"):
		for p: Dictionary in territory.book.people:
			territory.book.add_memory_text(p, "decree_" + decree_id, String(decree.name), int(decree.mood), 3)
	for res: String in ["plank", "brick"]:
		if decree.has(res):
			territory.set(res, int(territory.get(res)) + int(decree[res]))
	if decree.has("suspicion"):
		territory.secret.add(int(decree.suspicion), "포고")
	if decree.has("night_minutes"):
		decree_night_minutes += int(decree.night_minutes)
	return "%s: %s" % [decree.name, decree.text]


## 서랍에 든 포고 id
func drawer_decrees() -> Array[String]:
	var list: Array[String] = []
	for entry: String in edict_set.drawer:
		if EdictSet.is_decree(entry):
			list.append(entry.trim_prefix(EdictSet.DECREE_PREFIX))
	return list


## 칸이 차서 새 카드를 버림 (고르기는 쓴 것으로)
func discard_edict() -> void:
	_end_pick()


## 건너뛸 수 있는가: 서장 첫 전리품은 꼭 한 장 고름 (칙령이 없으면 다음 단계 「칙령 끼우기」가 막힘)
func can_skip_spoils() -> bool:
	return not opening_spoils


## 건너뛰기: 금화 20 (rewards.md 3장)
func skip_edict() -> void:
	if not can_skip_spoils():
		return
	_add_gold(plan.edict_skip_gold)
	_end_pick()


## 다시 뽑기: 피 20으로 3장을 새로. 피가 모자라면 false
func reroll_edict() -> bool:
	if not _take_blood(plan.edict_reroll_blood):
		return false
	edict_offer.clear()
	return true


func _end_pick() -> void:
	quest_spoil_now = {}  # 퀘스트 전리품도 한 장으로 끝 (C-141)
	picks_left = maxi(picks_left - 1, 0)
	edict_offer.clear()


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


## 보상으로 나올 수 있는 칙령: 40장 중 「+」까지 끝난 것 빼고 (가진 것은 「+」로 나옴)
func _edict_pool() -> Array[CardData]:
	var list: Array[CardData] = []
	var off_cards: PackedStringArray = PackedStringArray()
	if not NightMapLogic.abilities_on():  # 지도 능력을 꺼 둔 동안 (C-205): 거기에만 걸린 칙령은 후보에서 빠짐 (데이터 · 가진 것은 그대로)
		off_cards = (load("res://data/field/rules.tres") as FieldRules).map_ability_cards
	for card in all_edicts():
		if not edict_set.is_plus(card.id) and not off_cards.has(card.id):
			list.append(card)
	return list


## 전리품 3장 (C-055): 종류 확률 (칙령 55 · 포고 20 · 다듬기 10 …) → 최소 1장은 칙령 → 칙령은 등급 확률 · 금색 보장 · 같은 태그 보장
func _draw_spoils() -> PackedStringArray:
	if opening_spoils:  # 서장 첫 전리품 (C-139): 이번만 칙령 3장, 피 태그 1장 포함
		return _opening_edicts()
	var kinds: Array[String] = []
	for i in plan.edict_offer_size:
		kinds.append(_pick_spoil_kind(kinds))
	if not kinds.has("edict"):
		kinds[0] = "edict"
	var edict_count: int = kinds.count("edict")
	var drawn: PackedStringArray = _draw_edicts(edict_count)
	var decrees: Array = plan.decrees.keys()
	_shuffle(decrees)
	var out: PackedStringArray = []
	var ci: int = 0
	for kind: String in kinds:
		match kind:
			"edict":
				if ci < drawn.size():
					out.append("edict:" + drawn[ci])
					ci += 1
			"decree":
				if not decrees.is_empty():
					out.append("decree:" + String(decrees.pop_back()))
			"refine":
				out.append("refine")
			"blueprint":
				var bp: String = _random_blueprint(out)
				if bp != "":
					out.append("blueprint:" + bp)
				else:  # 더 얻을 설계도가 없음 → 포고로
					out.append("decree:" + String(decrees.pop_back()) if not decrees.is_empty() else "refine")
			"visitor":
				out.append(_random_visitor())
			"trinket":  # 장신구 (C-056)
				var tid: String = random_trinket()
				out.append("trinket:" + tid if tid != "" else "refine")
	return out


## 아직 없는 설계도 건물 하나 (전리품에 이미 나온 것 빼고). 없으면 ""
func _random_blueprint(already: PackedStringArray) -> String:
	if territory == null:
		return ""
	var options: Array[String] = territory.blueprint_options().filter(func(bid: String) -> bool: return not already.has("blueprint:" + bid))  # 받는 쪽 (grant_blueprint)과 같은 목록 (C-307)
	return options[rng.randi_range(0, options.size() - 1)] if not options.is_empty() else ""


## 찾아온 사람 (C-054): 20%는 아직 없는 종류의 장인, 아니면 숙련 일꾼 (솜씨 무작위). "visitor:<솜씨>" / "visitor:<솜씨>:<장인>"
func _random_visitor() -> String:
	var tr: TerritoryRules = _territory_rules()
	if territory != null and not oath_story:  # 새 이야기 (C-308): 관리인은 정해진 사람만. 감독 ★2 (20%) · 8일부터 모험가 ★3 (20%, 길드가 있을 때) — C-099 3장
		var roll: float = rng.randf()
		if roll < tr.visitor_sup_chance:
			return _visitor_supervisor(2)
		if named_only() and roll < tr.visitor_sup_chance + tr.visitor_hunter_chance:  # 동료 몫은 관리인으로 (C-203 4-6)
			return _visitor_supervisor(2)
		if territory.day >= tr.visitor_star3_day and hunter_cap() > 0 and roll < tr.visitor_sup_chance + tr.visitor_hunter_chance:
			return "visitor:hunter:3"
	var r: TerritoryRules = _territory_rules()
	if territory != null and rng.randf() < plan.visitor_artisan_chance:
		var kinds: Array = r.artisans.keys().filter(func(k: String) -> bool: return not territory.artisan_kinds().has(k))
		if not kinds.is_empty():
			var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
			return "visitor:%s:%s" % [String(r.artisans[kind][2]), kind]
	var skills: Array = ["wood", "stone", "smith", "cook", "farm", "int"]
	return "visitor:" + String(skills[rng.randi_range(0, skills.size() - 1)])


## 찾아온 관리인 (C-307): 이름 · 맞는 건물 · 특성을 카드를 만들 때 정해 보여 줌. "visitor:sup:<별>:<건물>:<이름>:<특성,특성>"
func _visitor_supervisor(star: int) -> String:
	return "visitor:sup:%d:%s:%s:%s" % [star, _roll_sup_fit(), _roll_sup_name(), ",".join(TerritoryLogic.roll_sup_traits(_territory_rules(), star, rng))]


## 카드 글에서 꺼낸 관리인 {star, fit, name, traits}. 옛 저장 ("visitor:sup:2")은 별만
func _visitor_sup_info(entry: String) -> Dictionary:
	var part: PackedStringArray = entry.split(":")
	return {"star": int(part[2]), "fit": part[3] if part.size() > 3 else "", "name": part[4] if part.size() > 4 else "",
		"traits": Array(part[5].split(",", false)) if part.size() > 5 else []}


func _welcome_visitor(skill: String, artisan: String) -> void:
	var p: Dictionary = territory.book.make("migrant")
	p.skills = {skill: territory.rules.artisan_skill if artisan != "" else 3}  # 장인 ★5 (C-258) · 숙련 ★3
	if artisan != "":
		p.artisan = artisan
		p.grade = "artisan"
	else:
		p.grade = "skilled"
	territory.book.add(p)


func _pick_spoil_kind(already: Array[String]) -> String:
	var total: int = 0
	var options: Dictionary = {}
	for kind: String in plan.spoils_weights:
		var w: int = int(plan.spoils_weights[kind])
		if kind == "refine" and (refine_targets().is_empty() or already.has("refine")):
			w = 0
		if not plan.spoils_ready.has(kind):  # 아직 없는 종류: 그 몫은 칙령으로 (C-059)
			options["edict"] = int(options.get("edict", 0)) + w
			total += w
			continue
		if w > 0:
			options[kind] = int(options.get(kind, 0)) + w
			total += w
	var roll: int = rng.randi_range(1, maxi(total, 1))
	for kind: String in options:
		roll -= int(options[kind])
		if roll <= 0:
			return kind
	return "edict"


## 칙령 n장 뽑기 (cards.md 4장): 등급 확률 → 금색 보장 → 장착 카드와 같은 태그 1장 보장
func _draw_edicts(count: int) -> PackedStringArray:
	var pool: Array[CardData] = _edict_pool()
	var gold_night: bool = edict_gold_guaranteed()
	var weights: PackedInt32Array = plan.edict_weights_gold if gold_night else plan.edict_weights
	weights = weights.duplicate()
	if night_wins <= plan.edict_low_wins_max and not gold_night:  # 1~3승: 금색 확률 낮음 (희귀 · 유니크 절반, C-129 · C-004 임시)
		for i in range(2, weights.size()):
			weights[i] = maxi(roundi(weights[i] * plan.edict_low_wins_gold_mult), 1)
	var picked: Array[CardData] = []
	var remaining: Array[CardData] = pool.duplicate()
	# 등급 먼저 (C-115): 표 값 = 등급 확률. 남은 카드가 없는 등급은 빼고 다시 나눔 → 그 등급 안에서 한 장
	while picked.size() < count and not remaining.is_empty():
		var by_grade: Dictionary = {}
		for card in remaining:
			var index: int = _grade_index(card, weights)
			if not by_grade.has(index):
				by_grade[index] = []
			by_grade[index].append(card)
		var total: int = 0
		for index: int in by_grade:
			total += maxi(weights[index], 1)
		var roll: int = rng.randi_range(1, maxi(total, 1))
		for index: int in by_grade:
			roll -= maxi(weights[index], 1)
			if roll <= 0:
				var card: CardData = _pick_scaled(by_grade[index])  # 같은 등급 안: 통치 저울 쪽 카드 ×1.5 (C-160)
				picked.append(card)
				remaining.erase(card)
				break
	# 금색 보장: 희귀 이상이 없으면 마지막 장을 남은 희귀 이상으로
	if gold_night and not picked.is_empty() and not picked.any(_is_gold):
		var golds: Array[CardData] = remaining.filter(_is_gold)
		if not golds.is_empty():
			picked[picked.size() - 1] = golds[rng.randi_range(0, golds.size() - 1)]
			remaining.erase(picked[picked.size() - 1])
	# 같은 태그 보장: 장착한 카드가 있는데 태그가 하나도 안 겹치면, 금색이 아닌 장을 같은 태그 카드로
	var owned_tags: Dictionary = edict_tag_counts()
	if not owned_tags.is_empty() and not picked.is_empty() and not picked.any(func(c: CardData) -> bool: return _shares_tag(c, owned_tags)):
		var matching: Array[CardData] = remaining.filter(func(c: CardData) -> bool: return _shares_tag(c, owned_tags))
		if not matching.is_empty():
			var slot: int = picked.size() - 1
			for i in picked.size():
				if not _is_gold(picked[i]) or not gold_night:
					slot = i
					break
			picked[slot] = matching[rng.randi_range(0, matching.size() - 1)]
	var ids: PackedStringArray = []
	for card in picked:
		ids.append(card.id)
	return ids


## 같은 등급 카드 중 한 장: 통치 저울 −50↓ 공포 쪽 · +50↑ 자애 쪽 카드는 무게 × edict_scale_mult (C-160), 나머지 1
func _pick_scaled(cards_in: Array) -> CardData:
	if not cards_in.any(func(c: CardData) -> bool: return edict_scale_mark(c.id) != ""):
		return cards_in[rng.randi_range(0, cards_in.size() - 1)]  # 가중치가 없으면 예전과 같은 뽑기
	var weights: Array[float] = []
	var total: float = 0.0
	for card: CardData in cards_in:
		var w: float = plan.edict_scale_mult if edict_scale_mark(card.id) != "" else 1.0
		weights.append(w)
		total += w
	var roll: float = rng.randf() * total
	for i in cards_in.size():
		roll -= weights[i]
		if roll < 0.0:
			return cards_in[i]
	return cards_in[cards_in.size() - 1]


## 귀환 보상 카드 구석 표시 (C-160): 통치 저울 쪽이라 잘 나오는 카드면 "☠" (공포 −50↓) · "♥" (자애 +50↑), 아니면 ""
func edict_scale_mark(card_id: String) -> String:
	var stage: int = territory.secret.scale_stage() if territory != null else 0
	if stage <= -2 and plan.edict_fear_cards.has(card_id):
		return "☠"
	if stage >= 2 and plan.edict_kind_cards.has(card_id):
		return "♥"
	return ""


static func _grade_index(card: CardData, weights: PackedInt32Array) -> int:
	return clampi(card.grade - BattleTypes.Grade.COMMON, 0, weights.size() - 1)


static func _is_gold(card: CardData) -> bool:
	return card.grade >= BattleTypes.Grade.RARE


static func _shares_tag(card: CardData, tags: Dictionary) -> bool:
	for tag: String in card.tags:
		if tags.has(tag):
			return true
	return false


# ── 스킬 배우기 ──────────────────────────────────────

## 스킬을 배운다. 칸이 차 있으면 forget_id를 지워야 한다. 성공하면 true
func learn(unit_id: String, card_id: String, forget_id: String = "") -> bool:
	var list: Array = cards.get(unit_id, [])
	if list.has(card_id):
		return false
	if forget_id != "":
		if not list.has(forget_id):
			return false
		list.erase(forget_id)
	if list.size() >= card_slots(unit_id):
		return false
	list.append(card_id)
	cards[unit_id] = list
	return true


func cards_of(unit_id: String) -> Array:
	return cards.get(unit_id, [])


func slots_full(unit_id: String) -> bool:
	return cards_of(unit_id).size() >= card_slots(unit_id)


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


# ── 카드 목록 ─────────────────────────────────────────

static var _card_cache: Array[SkillData] = []
static var _edict_cache: Array[CardData] = []
const EDICT_DIR: String = "res://data/cards/"
## 칙령 「보급선」이 늘리는 밤 전리품 자원
const SUPPLY_KEYS: Array[String] = ["gold", "wood", "stone", "steel", "food", "plank", "brick"]


## 칙령 카드 전부 (data/cards, id 순)
static func all_edicts() -> Array[CardData]:
	if not _edict_cache.is_empty():
		return _edict_cache
	for file_name in DirAccess.get_files_at(EDICT_DIR):
		var path: String = EDICT_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var card: CardData = load(path)
			if card != null:
				_edict_cache.append(card)
	_edict_cache.sort_custom(func(a: CardData, b: CardData) -> bool: return a.id < b.id)
	return _edict_cache


static func load_edict(card_id: String) -> CardData:
	return kept(EDICT_DIR + card_id + ".tres")


## 보상으로 나올 수 있는 스킬 카드: 등급이 있는 액티브 (고유 스킬·강화판·적 스킬 제외)
static func all_cards() -> Array[SkillData]:
	if not _card_cache.is_empty():
		return _card_cache
	for file_name in DirAccess.get_files_at(SKILL_DIR):
		var path: String = SKILL_DIR + file_name.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var skill: SkillData = load(path)
		if skill != null and skill.kind == BattleTypes.SkillKind.ACTIVE and skill.grade != BattleTypes.Grade.NONE and skill.owner != "enemy":
			_card_cache.append(skill)
	_card_cache.sort_custom(func(a: SkillData, b: SkillData) -> bool: return a.id < b.id)
	return _card_cache


static func load_card(card_id: String) -> SkillData:
	return kept(SKILL_DIR + card_id + ".tres")


# ── 저장 (JSON으로 바꿀 수 있는 사전) ──────────────────

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"night_index": night_index,
		"battle_index": battle_index,
		"cards": cards.duplicate(true),
		"exclusives": exclusives.duplicate(),
		"oath_story": oath_story, "oath_done": oath_done.duplicate(), "oath_scenes": oath_scenes.duplicate(),
		"rescue_days": rescue_days.duplicate(), "story_delays": story_delays.duplicate(), "rescue_cores": rescue_cores.duplicate(), "rescue_core_day": rescue_core_day, "oath_swap": oath_swap, "rescued_tonight": rescued_tonight.duplicate(), "rescue_talks": rescue_talks.duplicate(),
		"skill_done": skill_done.duplicate(), "skill_offer": skill_offer.duplicate(true), "boss_skills": boss_skills, "path_choices": path_choices.duplicate(true), "perks": perks.duplicate(true), "lord_refines": lord_refines.duplicate(true), "lord_loadout": lord_loadout.duplicate(), "lord_bonus_hp": lord_bonus_hp,
		"hp": hp.duplicate(),
		"injured": injured.duplicate(),
		"picks_left": picks_left,
		"menu_seen": menu_seen.duplicate(true),
		"edict_set": edict_set.to_dict(), "edict_offer": Array(edict_offer), "night_wins": night_wins, "bounty_tonight": bounty_tonight, "spoils_gold_night": spoils_gold_night, "gatekeeper_tonight": gatekeeper_tonight,
		"blood": blood,
		"gold": gold,
		"inventory": inventory.duplicate(),
		"stock": stock.duplicate(),
		"collected_once": collected_once.duplicate(),
		"field_flags": field_flags.duplicate(),
		"fatigue": fatigue.duplicate(), "loyalty": loyalty.duplicate(), "stances": stances.duplicate(), "sup_traits": sup_traits.duplicate(true), "sup_exp": sup_exp.duplicate(),
		"stories": stories.to_dict(), "injury_eased": injury_eased.duplicate(), "wounds": wounds.duplicate(), "start_hp": start_hp.duplicate(), "hunter_list": hunter_list.duplicate(true), "party_pick": party_pick.duplicate(), "party_out": party_out.duplicate(), "party_slots_known": party_slots_known, "duty_applied": duty_applied, "party_bram_set": party_bram_set, "oath_told": oath_told, "hunter_waiting": hunter_waiting.duplicate(true), "night_exp": night_exp, "hunter_seq": hunter_seq, "injury_days": injury_days.duplicate(), "sup_list": sup_list.duplicate(true), "sup_seq": sup_seq, "rescue_done": rescue_done.duplicate(), "site_wins": site_wins.duplicate(), "site_visits": site_visits.duplicate(),
		"prologue": prologue, "quiet_day": quiet_day,
		"carried_blood": carried_blood, "carried_taken": carried_taken, "carry_pick": carry_pick, "carried_tonight": carried_tonight,
		"last_night": last_night.duplicate(true), "day_report": day_report.duplicate(), "dawn_pending": dawn_pending, "day_view": day_view.duplicate(true), "reward_pending": reward_pending, "region": region, "deploy_site": deploy_site, "lord_row": lord_row, "thirst_gauge": thirst_gauge, "portal_pick": portal_pick, "realm_rage": realm_rage.duplicate(), "counter": counter.duplicate(), "envoys": envoys.duplicate(), "act_over": act_over, "suspicion_warned": suspicion_warned, "dwarf_favor": dwarf_favor, "favor_quest_day": favor_quest_day, "favor_rewards": favor_rewards.duplicate(), "siege": siege.duplicate(), "baron_flag": baron_flag.duplicate(), "opening": opening.to_dict(), "opening_spoils": opening_spoils, "quests": quests.to_dict(), "quest_spoil_now": quest_spoil_now.duplicate(), "influence_warned": influence_warned, "tribute_day": tribute_day,
		"night_done": night_done, "departed": departed,
		"gear": gear.duplicate(true),
		"equipped": equipped.duplicate(true),
		"next_gear_uid": next_gear_uid,
		"kin": kin.duplicate(), "recruited": recruited.duplicate(), "captives": captives.duplicate(), "lord_hp_penalty": lord_hp_penalty,
		"pending_hp_penalty": pending_hp_penalty, "meal_night": meal_night, "meal_penalty": meal_penalty, "depart_clock": depart_clock, "last_meal": last_meal.duplicate(), "night_items": night_items.duplicate(), "witch": witch.to_dict(),
		"territory": territory.to_dict() if territory != null else {},
		"exp": exp.duplicate(),
		"levels": levels.duplicate(), "seen_levels": seen_levels.duplicate(),
		"awakening": awakening, "hunters": hunters.duplicate(true), "rested_days": rested_days.duplicate(),
		"coffin_spent": coffin_spent, "prayer_spent": prayer_spent, "battles_tonight": battles_tonight, "decree_night_minutes": decree_night_minutes,
	}


static func from_dict(p_plan: RunPlan, d: Dictionary) -> RunState:
	var run := RunState.new(p_plan)
	run.oath_story = bool(d.get("oath_story", false))  # 서장 단계표를 고르니 맨 먼저 (C-228)
	run.exclusives = (d.get("exclusives", {}) as Dictionary).duplicate()
	run.oath_done.assign(d.get("oath_done", []))
	run.oath_scenes.assign(d.get("oath_scenes", []))
	for v in d.get("story_delays", []):  # C-325
		run.story_delays.append(int(v))
	for named: String in d.get("rescue_days", {}):  # 동료 구출 (C-259)
		run.rescue_days[named] = int(d.rescue_days[named])
	for named: String in d.get("rescue_late", []):  # C-292 전 저장: 스스로 찾아온 사람의 안 본 서약 장면 (스킬은 이미 받음, 이제 새벽 장면이 없음)
		run.oath_scenes.erase(named)
	run.rescue_cores.assign(d.get("rescue_cores", []))
	run.rescue_core_day = int(d.get("rescue_core_day", 0))
	run.oath_swap = String(d.get("oath_swap", ""))
	run.rescue_talks.assign(d.get("rescue_talks", []))
	run.rescued_tonight.assign(d.get("rescued_tonight", []))
	run.night_index = int(d.get("night_index", 0))
	run.battle_index = int(d.get("battle_index", 0))
	run.picks_left = int(d.get("picks_left", 0))
	if d.has("edict_set"):
		run.edict_set.load_dict(d.edict_set)
	else:  # 예전 저장: 장착한 것만
		run.edict_set.legacy.assign(Array(d.get("edicts", [])).map(func(x: Variant) -> String: return String(x)))
	run.edict_offer = PackedStringArray(Array(d.get("edict_offer", [])).map(func(x: Variant) -> String: return String(x) if String(x).contains(":") or String(x) == "refine" else "edict:" + String(x)))
	run.night_wins = int(d.get("night_wins", 0))
	run.bounty_tonight = bool(d.get("bounty_tonight", false))
	run.spoils_gold_night = bool(d.get("spoils_gold_night", false))
	run.gatekeeper_tonight = String(d.get("gatekeeper_tonight", ""))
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
	for v in d.get("rescue_done", []):  # 옛 저장의 기한 구출 기록 (놓침 · 복선)은 버림 (C-123)
		run.rescue_done.append(String(v))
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
	run.dwarf_rage = int(d.get("dwarf_rage", 0))  # 옛 저장: 북 영지 분노만
	var rr: Dictionary = d.get("realm_rage", {})
	for realm: String in rr:
		run.realm_rage[realm] = int(rr[realm])
	var ct: Dictionary = d.get("counter", {})
	run.counter = {} if ct.is_empty() else {"day": int(ct.day), "realm": String(ct.realm), "finale": bool(ct.get("finale", false)), "vanguard": bool(ct.get("vanguard", false))}
	for e in d.get("envoys", []):
		run.envoys.append(String(e))
	run.act_over = String(d.get("act_over", ""))
	run.suspicion_warned = int(d.get("suspicion_warned", 0))
	run.dwarf_favor = int(d.get("dwarf_favor", 20))
	run.favor_quest_day = int(d.get("favor_quest_day", -99))
	for v in d.get("favor_rewards", []):
		run.favor_rewards.append(int(v))
	var sg: Dictionary = d.get("siege", {})
	run.siege = {} if sg.is_empty() else {"day": int(sg.day), "site": String(sg.site)}
	if bool(sg.get("baron", false)):
		run.siege["baron"] = true
	run.baron_flag = d.get("baron_flag", {})
	run.opening.load_dict(d.get("opening", {}))  # 옛 저장 = 서장 끝난 것으로
	run.stories.load_dict(d.get("stories", {}))  # 동료 사연 (C-203 4-3): 옛 저장은 빈 채로 (함께 이긴 횟수 0부터)
	run.injury_eased = d.get("injury_eased", {}).duplicate()
	for key: String in d.get("wounds", {}):
		run.wounds[key] = int(d.wounds[key])
	for key: String in d.get("start_hp", {}):
		run.start_hp[key] = int(d.start_hp[key])
	run.quests.load_dict(d.get("quests", {}))  # 퀘스트 (C-141): 옛 저장은 처음 update 때 지금까지를 보상 없이 맞춤
	run.quest_spoil_now = d.get("quest_spoil_now", {}).duplicate()
	run.opening_spoils = bool(d.get("opening_spoils", false))
	run.influence_warned = bool(d.get("influence_warned", false))
	for key: String in ["k", "base", "day", "refugees"]:  # JSON 숫자는 float로 옴
		if run.baron_flag.has(key):
			run.baron_flag[key] = int(run.baron_flag[key])
	if run.baron_flag.has("k") and not bool(run.baron_flag.get("gone", false)):  # 옛 저장: 강한 몹 칸에 서 있던 ⚑
		run.baron_flag["k"] = run._baron_free_k(int(run.baron_flag.k), 1)
	run.tribute_day = int(d.get("tribute_day", -1))
	run.night_done = bool(d.get("night_done", false))
	run.departed = bool(d.get("departed", false))
	for g: Dictionary in d.get("gear", []):
		run.gear.append({"uid": int(g.uid), "id": g.id, "grade": int(g.grade), "plus": int(g.plus), "element": g.element,
			"fails": int(g.fails), "label": g.get("label", "")})
	for unit_id: String in d.get("equipped", {}):
		var slots: Dictionary = {}
		for key: String in d.equipped[unit_id]:
			slots[key] = int(d.equipped[unit_id][key])
		run.equipped[unit_id] = slots
	run.next_gear_uid = int(d.get("next_gear_uid", 1))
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
		if not run.story_delays.is_empty():  # 밀린 이야기 날짜 (C-325): 불러오는 동안에도 맞는 날짜를 보게
			rules = run.story_rules()
		run.territory = TerritoryLogic.from_dict(map, rules, saved) if not saved.is_empty() else TerritoryLogic.new(map, rules)
		run.territory.rng.randomize()
		if run.oath_story:  # 새 이야기인데 영지 살림 (C-308)이 꺼진 채 저장된 런을 바로잡음
			run.territory.realm_money = true
		if not saved.is_empty() and not bool(Dictionary(saved.get("research", {})).get("smithy_research", false)):  # 대장간 연구 (C-280) 전의 저장: 하던 것은 끝난 연구로 (한 번)
			run.territory.research.from_before_smithy(run.territory, run.gear)
		run._wire_board()
	run._link_edicts()
	for key: String in d.get("exp", {}):
		run.exp[key] = int(d.exp[key])
	run.awakening = int(d.get("awakening", 0))
	run.hunters = d.get("hunters", {})
	for x in d.get("rested_days", []):
		run.rested_days.append(int(x))
	if run.hunters.has("done_days"):  # JSON은 숫자를 실수로
		run.hunters["done_days"] = Array(run.hunters.done_days).map(func(x: Variant) -> int: return int(x))
	for key: String in ["wave", "held"]:
		if run.hunters.has(key):
			run.hunters[key] = int(run.hunters[key])
	for key: String in d.get("levels", {}):
		run.levels[key] = int(d.levels[key])
	for key: String in d.get("seen_levels", {}):
		run.seen_levels[key] = int(d.seen_levels[key])
	for key: String in d.get("skill_done", {}):
		run.skill_done[key] = int(d.skill_done[key])
	var offer: Dictionary = d.get("skill_offer", {})
	if not offer.is_empty():
		run.skill_offer = {"unit_id": String(offer.unit_id), "level": int(offer.level), "ids": Array(offer.ids).map(func(x: Variant) -> String: return String(x))}
		if bool(offer.get("boss", false)):
			run.skill_offer["boss"] = true
	run.lord_loadout.assign(Array(d.get("lord_loadout", [])).map(func(x: Variant) -> String: return String(x)))
	run.lord_bonus_hp = int(d.get("lord_bonus_hp", 0))
	run.menu_seen = Dictionary(d.get("menu_seen", {})).duplicate(true)
	for unit_id: String in d.get("path_choices", {}):
		run.path_choices[unit_id] = Array(d.path_choices[unit_id]).map(func(x: Variant) -> int: return int(x))
	for unit_id: String in d.get("perks", {}):
		run.perks[unit_id] = Array(d.perks[unit_id]).map(func(x: Variant) -> String: return String(x))
	for card_id: String in d.get("lord_refines", {}):
		run.lord_refines[card_id] = {"cd": int(d.lord_refines[card_id].get("cd", 0)), "pow": int(d.lord_refines[card_id].get("pow", 0))}
		if int(d.lord_refines[card_id].get("blood", 0)) > 0:
			run.lord_refines[card_id]["blood"] = int(d.lord_refines[card_id].blood)
	var saved_cards: Dictionary = d.get("cards", {})
	for unit_id: String in saved_cards:
		var list: Array = []
		for card_id in saved_cards[unit_id]:
			list.append(String(card_id))
		run.cards[unit_id] = list
	# JSON은 숫자를 float로 돌려주므로 int로
	for key: String in d.get("hp", {}):
		run.hp[key] = int(d.hp[key])
	for id in d.get("injured", []):
		run.injured.append(String(id))
	run.migrate_portal_sites()
	if run.drop_old_map_flags() and run.last_night.has("notes"):
		(run.last_night.notes as Array).append("세바스: 황혼 변경 지도가 다시 그려졌습니다. 가 본 길의 기록이 지워졌으니, 1막을 새로 시작하시길 권합니다.")
	if run.territory != null and not d.get("territory", {}).has("research") and run.cellar_due():  # 옛 저장 (C-154 전): 서장이 끝났으면 지하실 열린 채 (연출 없음)
		run.territory.research.open_cellar(run.territory)
		run.territory.research.visited = true
	run._load_party(d)
	run.migrate_lord_cards()  # 옛 영주 카드 id → 새 스킬 id (C-203 8-8)
	run.migrate_hunters()
	run.count_strong_kills()
	run.boss_skills = int(d.get("boss_skills", run.territory.strong_kills if run.territory != null else 0))  # 옛 저장: 이미 이긴 강적의 몫은 안 줌
	run._swap_bram_oath()
	run._fill_oath_skills()
	run.migrate_edicts()  # 한 묶음이던 칙령 칸 → 전투 · 영지 (C-297)
	run.quests.migrate_main()  # 새 메인 퀘스트 표 전의 저장 (C-321)
	run.sync_portal()  # 성의 포탈 (C-335): 켜짐 · 포탈이 없던 옛 저장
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
	if siege.has("site"):
		siege.site = NightMapLogic.renamed_site(String(siege.site))


## 옛 지도 (C-117 전)의 저장인가: 지금 지도에 없는 자리의 깃발이 있으면 밤 지도 깃발 · 출전 위치 · 보복 예고를 비움. 비웠으면 true
func drop_old_map_flags() -> bool:
	var map: NightMapData = load(FRONTIER_MAP)
	var intros: Array[String] = map.intro_ids()  # 「seen:<연출>」(C-167)은 자리가 아님: 브람을 구한 저장이 옛 지도로 보이지 않게 (C-224)
	var old: bool = false  # 지금 지도에 없는 자리가 있음
	var known: bool = false  # 지금 지도에 있는 자리가 하나라도 있음 → 옛 지도가 아님. 모르는 깃발 (seen:p_howl 같은 장면 표시)은 그대로 둠 (C-332)
	for key: String in field_flags:
		if intros.has(key.trim_prefix("seen:")):
			continue
		if key.begins_with("outpost:"):
			old = true
		elif key.begins_with("seen:") or key.begins_with("shown:"):
			if map.site(key.get_slice(":", 1)).is_empty():
				old = old or key != "seen:p_howl"
			else:
				known = true
	if not old or known:
		return false
	field_flags.clear()
	deploy_site = "castle"
	portal_pick = ""
	siege = {}
	return true


## 심문으로 얻은 정보 (dungeon.md 2장): 정보 1개당 숨은 곳 1곳을 이 밤 필드에 미리 드러냄
func reveal_intel(field: FieldLogic) -> int:
	if territory == null:
		return 0
	var count: int = territory.castle.intel + (1 if night_bonuses().has("bat_scout") else 0)  # 박쥐 둥지 정찰 +1 (C-011)
	if count <= 0:
		return 0
	var shown: int = 0
	for point in field.map.points:
		if shown >= count:
			break
		if point.kind == "hidden" and not field.revealed.has(point.id) and not (point.once and field.collected_once.has(point.id)):
			field.revealed[point.id] = true
			shown += 1
	territory.castle.intel = 0
	return shown


# ── 이름 있는 ★4 · ★5 · 영입 쪽지 (C-099 · C-123) ──────────
# 데려오는 길은 의뢰 게시판 영입 쪽지 (QuestBoard). 런은 단계 (강한 몹 · 흔적) · 받을 자리 · 조건 · 밤 전투 핀 · 아침 합류를 맡음

const RESCUE_DIR: String = "res://data/rescues/"
static var _rescue_cache: Array[RescueData] = []


## 구출 데이터 전부 (기한 시작 순)
static func rescues() -> Array[RescueData]:
	if _rescue_cache.is_empty() and DirAccess.dir_exists_absolute(RESCUE_DIR):
		for file_name in DirAccess.get_files_at(RESCUE_DIR):
			var path: String = RESCUE_DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_rescue_cache.append(load(path))
		_rescue_cache.sort_custom(func(a: RescueData, b: RescueData) -> bool: return a.id < b.id)
	return _rescue_cache


static func rescue_data(id: String) -> RescueData:
	for r in rescues():
		if r.id == id:
			return r
	return null


## 이 판에서 쓸 수 있는 구출인가 (모험가는 그 직업의 틀 유닛이 있어야, 수인 · 힐러는 아직 없음)
func rescue_usable(r: RescueData) -> bool:
	if r.site == "":  # 명인 계약서 ★5는 핀이 아님 (어둠의 상인)
		return false
	if r.kind == "sup":  # 감독은 전투 데이터가 없어도 됨 (루 · 오스릭)
		return true
	return Units.exists(String(_territory_rules().hunter_jobs.get(r.job, "")))


## 조건 한 줄 → 모자란 것 (맞으면 "")
func _need_gap(part: String, day: int) -> String:
	var key: String = part.get_slice(":", 0)
	var arg: String = part.get_slice(":", 1) if part.get_slice_count(":") > 1 else ""
	var n: int = int(part.get_slice(":", 2)) if part.get_slice_count(":") > 2 else int(arg)
	var t: TerritoryLogic = territory
	match key:
		"day":
			return "" if day >= n else "%d일부터" % n
		"built":
			return "" if t != null and t.count_built(arg) > 0 else "%s 필요" % TerritoryLogic.building_data(arg).display_name
		"level":
			var best: int = 0
			if t != null:
				for b in t.buildings:
					if b.id == arg and int(b.days_left) == 0:
						best = maxi(best, int(b.get("level", 1)))
			return "" if best >= n else "%s %d레벨 필요" % [TerritoryLogic.building_data(arg).display_name, n]
		"gold":
			var gold_now: int = t.gold if t != null else gold
			return "" if gold_now >= n else "금화 %d 보유 (지금 %d)" % [n, gold_now]
		"mood":
			var mood: int = t.book.average_mood() if t != null else 0
			return "" if mood >= n else "영지민 평균 기분 %d 이상 (지금 %d)" % [n, mood]
		"checkups":
			var done: int = t.checkups_total if t != null else 0
			return "" if done >= n else "치료소 사혈 누적 %d명 (지금 %d)" % [n, done]
		"wins":
			var w: int = int(site_wins.get(arg, 0))
			return "" if w >= n else "%s에서 %d번 이기기 (지금 %d)" % [_site_name(arg), n, w]
		"visits":
			var v: int = int(site_visits.get(arg, 0))
			return "" if v >= n else "%s에 %d번 가 보기 (지금 %d)" % [_site_name(arg), n, v]
		"flag":  # 런 깃발 (예: 열린 포탈 거점 "base_open:n_t14")
			var flag: String = part.substr(5)
			return "" if field_flags.has(flag) else ("%s 포탈 열기" % _site_name(flag.get_slice(":", 1)) if flag.begins_with("base_open:") else flag)
		"bed":
			return "" if hunter_cap() > 0 else "길드"
	return part


## 조건 전부 → 모자란 것 (" · "로 이음, 맞으면 "")
func rescue_gap(text: String, day: int) -> String:
	var gaps: PackedStringArray = []
	for part in text.split(";", false):
		var gap: String = _need_gap(part, day)
		if gap != "":
			gaps.append(gap)
	return " · ".join(gaps)


func _site_name(site_id: String) -> String:
	var path: String = night_map_path() if plan != null else ""
	if path == "" or not ResourceLoader.exists(path):
		return site_id
	return String((load(path) as NightMapData).site(site_id).get("name", site_id))


## 영입 쪽지 단계 (C-123): 0 게시판이 붙은 뒤 · 1 잿빛 송곳니를 잡음 · 2 어느 영지든 흔적 3 (문지기 열림) · 3 문지기를 잡음
func recruit_stage() -> int:
	var map: NightMapData = load(FRONTIER_MAP)
	for gate in map.sites_by_role("gate"):
		if field_flags.has("slain:" + gate):
			return 3
	var need: int = (load("res://data/field/rules.tres") as FieldRules).clue_need
	for realm: String in NightMapData.REALMS:
		var n: int = 0
		for i in range(1, need + 1):
			if field_flags.has("clue:%s:%d" % [realm, i]):
				n += 1
		if n >= need:
			return 2
	return 1 if field_flags.has("slain:w_t5") else 0


## 게시판에 런을 이어 줌 (단계 · 받을 자리). 영지를 만들거나 불러올 때
func _wire_board() -> void:
	if territory == null:
		return
	territory.quest_board.stage_of = recruit_stage
	territory.quest_board.room_check = recruit_room
	territory.quest_board.night_only = func(named: String) -> bool: return oath_story and RESCUES.has(named)  # 밤에 구하는 넷은 쪽지로 안 옴 (C-259)
	territory.quest_board.on_reward = func(grade: int, title: String, keys: Dictionary) -> String: return quests.reward(grade, title, keys)  # 난이도 기본 보상 (C-141)


## 영입 쪽지를 받을 자리 ("" = 됨): 동료 = 길드 자리 · 관리인 = 동료 숙소 + 관리인 4명까지
func recruit_room(kind: String) -> String:
	if kind == "hunter":
		if hunter_cap() <= 0:
			return "길드가 있어야 받음"
		return "" if hunter_room() else "길드가 가득 (%d명)" % hunter_cap()
	if territory == null or territory.count_built("barracks_rest") == 0:
		return "동료 숙소가 있어야 받음"
	var sups: int = sup_list.size() + recruited.filter(func(id: String) -> bool: return id != "lord").size()
	return "" if sups < RECRUIT_SUP_CAP else "관리인 자리가 가득 (%d명)" % RECRUIT_SUP_CAP


const RECRUIT_SUP_CAP: int = 4


## 찾아온 사람을 데려올지 묻는 창의 덧붙임 줄 (C-328): 밤 동료는 자리 · 관리인은 숙소 빈 침대가 없을 때만 잠자리
func recruit_note(kind: String) -> Array:
	if kind == "hunter":
		return ["자리가 없으면 손님방에서 기다려요"]
	if territory == null or territory.companions.size() < territory.rules.lodging_capacity * territory.count_built("barracks_rest"):
		return []
	return ["동료 숙소에 빈 침대가 없으면 다른 건물에서 자요 (쉴 때 피로가 절반만 풀림)"]


## 손님방 사람의 밤 전투 자리 · 적 ({} = 없음): 어려운 길 「fight」만
func recruit_fight() -> Dictionary:
	if territory == null:
		return {}
	var board: QuestBoard = territory.quest_board
	var a: Dictionary = board.recruit_active
	if a.is_empty() or bool(a.ready):
		return {}
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	if String(task.type) != "fight":
		return {}
	var map: NightMapData = load(FRONTIER_MAP)
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var guard: String = String(task.group)
	var realm: String = String(task.realm)
	if guard == "guard":
		var r: RescueData = rescue_data(String(info.named))
		if r == null:
			return {}
		guard = r.guard
		realm = String(map.site(r.site).get("realm", "west"))
		var star4: Array[String] = map.sites_by_role("star4", realm)
		return {"site": star4[0], "guard": guard} if not star4.is_empty() else {}
	var best: String = ""  # 그 영지 가지 칸 중 줄기 3칸부터 가장 가까운 빈 자리 (C-004)
	var best_k: int = 999
	for s in map.sites:
		if String(s.get("realm", "")) == realm and String(s.get("kind", "")) == "branch" and String(s.get("role", "")) == "" and int(s.get("near_k", 0)) >= 3 and not field_flags.has("held:" + String(s.id)) and not field_flags.has("used:" + String(s.id)):
			var k: int = int(s.near_k)
			if k < best_k or (k == best_k and String(s.id) < best):
				best = String(s.id)
				best_k = k
	return {"site": best, "guard": guard} if best != "" else {}


## 이 밤의 영입 전투 핀: 자리 id → {id ("note:<쪽지 id>"), name, guard, need "", left 0}
func rescue_pins(_day: int) -> Dictionary:
	var out: Dictionary = {}
	var fight: Dictionary = recruit_fight()
	if not fight.is_empty():
		var a: Dictionary = territory.quest_board.recruit_active
		out[String(fight.site)] = {"id": "note:" + String(a.id), "name": String(a.name), "guard": String(fight.guard), "need": "", "left": 0}
	return out


## 이 밤 핀에 숨어 있는 사람 (지점 id → id)
func recruit_points() -> Dictionary:
	var points: Dictionary = {}
	var pins: Dictionary = rescue_pins(current_day())
	for site_id: String in pins:
		points[site_id] = String(pins[site_id].id)
	return points


## 밤에 구함 (밤 지도 신호): 영입 쪽지 전투면 손님방 사람이 아침에 합류, 아니면 바로 합류
func on_rescued(unit_id: String) -> void:
	if unit_id.begins_with("story:"):  # 사연 전투를 이김 (C-203 4-3)
		stories.on_won(unit_id.trim_prefix("story:"))
		return
	if unit_id.begins_with("oath:"):  # 동료 구출 (C-259)
		win_oath_rescue(unit_id.trim_prefix("oath:"))
		return
	if unit_id.begins_with("note:"):
		if territory != null and String(territory.quest_board.recruit_active.get("id", "")) == unit_id.trim_prefix("note:"):
			territory.quest_board.recruit_mark_ready()
		return
	recruit(unit_id)


# ── 동료 넷 구출 (C-259, 새 이야기만) ───────────────────

## 구출하는 다섯 사람. 앞의 둘은 서장 (1 · 2일 밤)이라 고정 핀으로 나옴 (C-320) (나오는 순서) . 구출 전투를 이겨야만 합류하고, 구할 때까지 핀이 남음 (C-292)
const RESCUES: Array[String] = ["h_brann", "h_bram", "h_kas", "h_sera", "h_elin"]
## named → 처음 나온 밤
var rescue_days: Dictionary = {}
## 다음 새벽에 건넬 전용 재료의 주인 · 재료를 받은 마지막 밤 · 칸을 고를 차례인 스킬 ("" = 없음)
var rescue_cores: Array[String] = []
var rescue_core_day: int = 0
var oath_swap: String = ""
## 전투로 구해, 다음 새벽에 한마디 나눌 사람
var rescue_talks: Array[String] = []
## 이 밤에 구한 사람 (C-269): 파티 칸과 상관없이 새벽까지 함께 싸움. 다음 밤부터는 파티 칸대로
var rescued_tonight: Array[String] = []
var _guest_ratio: float = 1.0


## 메인 전투에서 진 밤 다음 새벽의 날들 (C-325, 새 이야기만): 그 새벽부터의 이야기 날짜가 하루씩 밀림
var story_delays: Array[int] = []


## 이야기 날짜 (기획의 날) → 이 런의 날. 이미 지난 날은 안 바뀜
func story_date(base: int) -> int:
	var at: int = base
	for dawn: int in story_delays:
		if at >= dawn:
			at += 1
	return at


## 글 속의 「n일」 (4 ~ 12일)을 이 런의 날로
func story_text(text: String) -> String:
	if story_delays.is_empty():
		return text
	var find := RegEx.create_from_string("(?<![0-9])([4-9]|1[0-2])일")
	var out: String = ""
	var from: int = 0
	for m: RegExMatch in find.search_all(text):
		out += text.substr(from, m.get_start() - from) + "%d일" % story_date(int(m.get_string(1)))
		from = m.get_end()
	return out + text.substr(from)


## 이 런의 밤 → 이야기로 몇 번째 밤 (0 = 옛 이야기)
func story_night(day: int) -> int:
	if not oath_story:
		return 0
	return maxi(day - story_delays.filter(func(dawn: int) -> bool: return dawn <= day).size(), 1)


## 오늘 밤의 메인 전투를 아직 못 이겼나: 가장 늦게 열린 것 하나만 봄. 6 · 7 · 8 · 11 · 12일은 밀 것이 없음
const STORY_FIGHTS: Dictionary = {1: "h_brann", 2: "slain:w_t5", 3: "h_kas", 4: "h_sera", 5: "slain:e_t5", 9: "h_elin", 10: "prep10:powder"}


func story_fight_left(day: int) -> bool:
	if not oath_story or field_flags.has("varg_road") or field_flags.has("gate:east") or field_flags.has("act_won"):
		return false
	var key: String = String(STORY_FIGHTS.get(story_night(day), ""))
	if key == "" or oath_done.has(key) or field_flags.has(key):
		return false
	return not (key == "prep10:powder" and String(field_flags.get("prep10_pick", "")) == "none")


## 메인 전투를 못 이기고 쫓겨 온 새벽: 남은 이야기가 모두 하루 밀림
func _delay_story(dawn_day: int) -> void:
	story_delays.append(dawn_day)
	if territory != null:
		territory.rules = story_rules()


## 밀린 날짜를 영지 규칙에 (영지 코드는 rules의 날짜를 그대로 읽음). 원본 규칙은 안 건드림
const STORY_DAY_KEYS: Array[String] = ["audit_day", "audit_trap_day", "audit_envoy_day", "audit_refugee_day", "reason_cough_day", "hunters_from_day"]


func story_rules() -> TerritoryRules:
	var base: TerritoryRules = load("res://data/territory/rules.tres")
	var out: TerritoryRules = base.duplicate()
	for key: String in STORY_DAY_KEYS:
		out.set(key, story_date(int(base.get(key))))
	var skips := PackedInt32Array()
	for d: int in base.scene_skip_days:
		skips.append(story_date(d))
	out.scene_skip_days = skips
	return out


## 그날 밤 구출할 수 있는 사람들. 앞 이야기 (잿빛 송곳니)가 끝나야 나오고, 앞사람을 못 구했어도 제 날에는 나옴
func oath_rescues(day: int) -> Array[RescueData]:
	var out: Array[RescueData] = []
	if not oath_story or opening.west_phase():
		return out
	for named: String in RESCUES:
		var data: RescueData = rescue_data(named)
		if data == null or data.night_day <= 0 or day < story_date(data.night_day) or _has_named(named) or oath_done.has(named):
			continue
		out.append(data)
	return out


## 남작군 깃발이 그 자리에 서 있나 (C-292): 그 밤은 구출 핀 대신 깃발 전투. 깃발이 옮겨 가면 다시 나옴
func _rescue_blocked(data: RescueData) -> bool:
	return NightMapLogic.flag_site(load(night_map_path()), baron_flag) == data.night_site


## 밤이 시작됨 (나가든 쉬든 성을 지키든): 처음 나온 밤을 적어 둠
func _open_rescues(day: int) -> Array[RescueData]:
	if oath_story and not opening.west_phase():  # 송곳니를 잡은 뒤 처음 시작하는 밤 = 1장 (C-321)
		field_flags["main:open1"] = true
	var list: Array[RescueData] = oath_rescues(day)
	for data: RescueData in list:
		if not rescue_days.has(data.id) and not _rescue_blocked(data):
			rescue_days[data.id] = day
	return list


## 구출 전투를 이김: 바로 합류 · 스킬 · 전용 재료. 서약 장면은 전투 안에서 봤으니 다시 안 보임
func win_oath_rescue(named: String) -> void:
	if _has_named(named):
		return
	var told: int = party_notes.size()
	var id: String = _join_rescued(named)
	party_notes.assign(party_notes.slice(0, told) + party_notes.slice(told).filter(func(n: String) -> bool: return not n.begins_with("파티 칸이 찼습니다")))
	if not night_done:
		rescued_tonight.append(id)
	hp[id] = clampi(ceili(unit_view(id).max_hp * _guest_ratio), 1, unit_view(id).max_hp)  # 구출 전투에서 남은 HP 그대로
	_guest_ratio = 1.0
	rescue_talks.append(named)
	oath_scenes.erase(named)
	var skill_id: String = rescue_data(named).oath_skill
	if not lord_equipped().has(skill_id):
		oath_swap = skill_id
	if rescue_core_day == current_day():  # 전용 재료는 하룻밤에 하나: 둘째 것은 다음 새벽에 건넴
		rescue_cores.append(named)
	elif named != OpeningQuest.BRAM and give_exclusive_core(named):  # 브람의 재료는 그 밤 송곳니에게서
		rescue_core_day = current_day()


func _join_rescued(named: String) -> String:
	var data: RescueData = rescue_data(named)
	if not rescue_done.has(named):
		rescue_done.append(named)
	var id: String = add_hunter(data.join_star, data.job, data.display_name, named, [data.trait_id] if data.trait_id != "" else [])
	sync_companions_to_territory()
	return id


## 되찾은 스킬을 이 칸에 (구출한 밤에는 밤 중에도 바꿀 수 있음). at < 0 = 나중에
func place_oath_skill(at: int) -> void:
	var skill_id: String = oath_swap
	oath_swap = ""
	if skill_id == "" or at < 0 or at >= lord_equip_slots() or lord_equipped().has(skill_id):
		return
	var list: Array[String] = lord_equipped()
	if at < list.size():
		list[at] = skill_id
	else:
		list.append(skill_id)
	lord_loadout = list


## 새벽 (new_day = 밝아 온 날): 어젯밤 구한 사람의 한마디 · 밀린 전용 재료 · 남작 이야기
func _rescue_dawn(new_day: int, notes: Array) -> void:
	if not oath_story:
		return
	for named: String in rescue_talks:
		for line: String in rescue_data(named).dawn_lines.split("|", false):
			notes.append("%s: 「%s」" % [line.get_slice(": ", 0), line.get_slice(": ", 1)])
	rescue_talks.clear()
	for named: String in rescue_cores:
		if give_exclusive_core(named):
			notes.append("%s: 어젯밤 챙겨 온 재료를 건넸습니다. 대장간에서 전용 아이템을 만들 수 있습니다." % rescue_data(named).display_name)
	rescue_cores.clear()
	if not opening.west_phase():
		notes.append_array(BaronPlan.dawn_lines(self, new_day))  # 남작 이야기의 이음매 (C-260)


## 새벽: 오늘 밤 구할 사람의 소문 (C-259 · C-292). 처음 나오는 날 = 알림 줄, 그 뒤로는 「아직 기다리는 줄」, 깃발이 막고 있으면 까닭.
## 남작군 깃발이 움직인 뒤 (_baron_dawn)에 부를 것
func _rescue_rumors(new_day: int, notes: Array) -> void:
	for data: RescueData in oath_rescues(new_day):
		var line: String = data.wait_line if rescue_days.has(data.id) else data.night_hint
		if _rescue_blocked(data):
			line = "검문소 앞에 남작군이 진을 쳤습니다. 깃발부터 치워야 %s에게 갑니다." % data.display_name
		notes.append("세바스: 「%s」" % line)


## 아침 (C-203 4-3): 사연을 끝낸 동료 승급 · 새로 생긴 사연 알림 · 길드를 지었으면 브란의 쪽지 안내
func _story_dawn(notes: Array[String]) -> void:
	if not dark_growth():
		return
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
	if oath_story and territory != null:  # 새 이야기 (C-308)
		if territory.day >= plan.edict_slot_day and not stories.flags.has("told_edict5"):
			stories.flags["told_edict5"] = true
			if territory.day < plan.edict_slot_day + 3:
				notes.append("세바스: 「서약한 이가 늘었으니 칙령을 한 장 더 걸어 두시지요.」 (칙령 칸 +1)")
		if territory.day >= territory.rules.market_recruit_day and not stories.flags.has("market_recruit"):
			stories.flags["market_recruit"] = true
			quests.market_recruit()


## 아침 (C-123): 조건 길은 맞았는지 보고, 끝낸 손님방 사람을 데려옴. 새벽 소식 문장
func _recruit_dawn(notes: Array[String]) -> void:
	if territory == null:
		return
	var board: QuestBoard = territory.quest_board
	var a: Dictionary = board.recruit_active
	if a.is_empty():
		return
	var qd: QuestData = QuestBoard.data(String(a.id))
	var task: Dictionary = QuestBoard.parse_task(QuestBoard.recruit_task(qd, String(a.path)))
	if not bool(a.ready) and String(task.type) == "need" and rescue_gap(String(task.cond), current_day()) == "":
		board.recruit_mark_ready()
	if not bool(a.ready):
		return
	var info: Dictionary = QuestBoard.recruit_info(qd)
	var traits: Array = QuestBoard.recruit_traits(qd, String(a.path))
	var person: String = String(a.name)
	match String(info.kind):
		"hunter":
			var id: String = add_or_wait_hunter(int(info.star), String(info.job), person, String(info.named), "영입 쪽지", traits)
			if id == "":
				notes.append("%s: 동료가 되려 했지만 길드가 찼습니다. 한 명을 내보내야 받을 수 있습니다." % person)
		_:
			if String(info.named) != "" and String(info.fit) == "":  # 이름 있는 관리인 (볼크 · 리라 …): 동료 유닛
				if not recruited.has(String(info.named)):
					recruited.append(String(info.named))
				sync_companions_to_territory()
			else:
				add_supervisor(int(info.star), person, String(info.fit), traits)
				if String(info.named) != "":
					sup_list[-1].master = String(info.named)
					sync_companions_to_territory()
	if String(info.named) != "" and not rescue_done.has(String(info.named)):
		rescue_done.append(String(info.named))
	board.finish_recruit()
	notes.append("세바스: 손님방의 %s %s 짐을 풀었습니다. 이제 %s입니다.%s" % [person, "★".repeat(int(info.star)), "동료" if String(info.kind) == "hunter" else "관리인", " 「%s」" % qd.quote if qd.quote != "" else ""])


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
	var r: RescueData = rescue_data(unit_id)
	if r != null:
		if rescue_done.has(r.id):
			return
		rescue_done.append(r.id)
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
## 필드에서 쓰는 마녀 물건 (effect → 하는 일)
const FIELD_ITEM_EFFECTS: Array[String] = ["wolf_bait", "fog_minutes", "drain_night"]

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


## 필드에서 쓸 수 있는 소지품 (늑대 미끼 · 안개 향 · 흡혈 강화 약): [{id, name, count}]
func field_items() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for item_id: String in inventory:
		var path: String = "res://data/items/%s.tres" % item_id
		if int(inventory[item_id]) > 0 and ResourceLoader.exists(path):
			var item: ItemData = load(path)
			if FIELD_ITEM_EFFECTS.has(item.effect):
				list.append({"id": item_id, "name": item.display_name, "count": int(inventory[item_id]), "description": item.description})
	return list


func use_field_item(field: FieldLogic, item_id: String) -> String:
	var path: String = "res://data/items/%s.tres" % item_id
	if int(inventory.get(item_id, 0)) <= 0 or not ResourceLoader.exists(path):
		return ""
	var item: ItemData = load(path)
	var text: String = ""
	match item.effect:
		"wolf_bait":
			field.bait_group = witch.rules.bait_group
			text = "늑대 미끼를 뿌렸다. 다음 수풀에서는 늑대가 나온다."
		"fog_minutes":
			field.fog_minutes = maxi(field.fog_minutes, item.value)
			text = "안개 향을 피웠다. %d분 동안 수풀이 조용하다." % item.value
		"drain_night":
			if night_items.has("drain_plus_20"):
				return "이미 마셨다."
			night_items.append("drain_plus_20")
			text = "흡혈 강화 약을 마셨다. 이 밤 영주 흡혈 +%d%%." % item.value
		_:
			return ""
	inventory[item_id] = int(inventory[item_id]) - 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	return text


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
	var encounter: EncounterData = make_field_encounter(e.enemies, int(e.level), FieldLogic.Initiative.PLAYER_FIRST, ids)
	encounter.title = "%d일 낮 · %s" % [territory_day(), TerritoryLogic.BATTLE_KINDS.get(e.kind, "영지 사건")]
	if DarkBattleLogic.switched("day_event"):  # 낮 사건 전투를 새 전투로 (C-203 6-4): 온 무대 햇빛 + 그늘 · 그 자리에서 지닌 피를 챙김
		encounter.dark_kind = "day_event"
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
		var item_id: String = FieldLogic._item_id_by_name(parts[0])
		if item_id != "" and not _deposit(item_id, int(parts[1]) if parts.size() == 2 else 1):
			inventory[item_id] = int(inventory.get(item_id, 0)) + (int(parts[1]) if parts.size() == 2 else 1)
	lines.append_array(territory.win_battle_event())
	return lines


## 1막 메인퀘스트 문구 (C-133, 단계 1~5). 할 일 줄 맨 위 금색 한 줄
const MAIN_QUEST: Array[String] = [
	"서장 · 잿빛 송곳니",
	"장부에 오르기 — 7일 감찰 통과",
	"남작군을 막아라 — 케일 남작령 흔적 %d/%d",
	"금니의 장부 — 금니 바르그 (17칸)",
	"변경의 첫 불 — 케일 남작 결전 (23칸)",
]


## 1막 메인퀘스트 단계 (C-133): 1 튜토리얼 · 2 감찰 · 3 동 흔적 · 4 동 문지기 · 5 결전. 0 = 1막 끝 (또는 밤 지도 런이 아님)
## night_flags: 밤 동안엔 아직 새벽에 합치지 않은 이 밤의 깃발도 봄
func main_quest_stage(night_flags: Dictionary = {}) -> int:
	if act_over != "" or not is_field():
		return 0
	var has: Callable = func(key: String) -> bool: return field_flags.has(key) or night_flags.has(key)
	var realm: String = NightMapLogic.ACT1_FINALE_REALM
	if has.call("gate:" + realm):
		return 5
	if oath_story:  # 새 이야기 (C-321): 1장은 송곳니 뒤 첫 밤부터 (서장이 덜 끝났어도), 2장은 바르그가 내려올 때까지
		if opening.active() and not has.call("main:open1"):
			return 1
		if territory != null and not bool(territory.audit.result.get("done", false)):
			return 2
		return 4 if has.call("varg_road") else 3
	if opening.active():  # 서장 (C-139)
		return 1
	if territory != null and not bool(territory.audit.result.get("done", false)):
		return 2
	var r: FieldRules = load("res://data/field/rules.tres")
	for i in range(1, r.clue_need + 1):
		if not has.call("clue:%s:%d" % [realm, i]):
			return 3
	return 4


## 지금 메인퀘스트 한 줄 ("" = 없음)
func main_quest_line(night_flags: Dictionary = {}, at_night: bool = false) -> String:
	var stage: int = main_quest_stage(night_flags)
	if stage == 0:
		return ""
	if stage == 1 and opening.active():  # 서장 (C-139): 지금 단계 한 줄
		return opening.line(at_night)
	if oath_story:  # C-321
		return quests.main_line(night_flags, at_night)
	if stage == 3:
		var r: FieldRules = load("res://data/field/rules.tres")
		var n: int = 0
		for i in range(1, r.clue_need + 1):
			if field_flags.has("clue:%s:%d" % [NightMapLogic.ACT1_FINALE_REALM, i]) or night_flags.has("clue:%s:%d" % [NightMapLogic.ACT1_FINALE_REALM, i]):
				n += 1
		return MAIN_QUEST[2] % [n, r.clue_need]
	return MAIN_QUEST[stage - 1]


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


## 서장 첫 전리품 (C-139): 칙령 3장, 그중 1장은 피 태그
func _opening_edicts() -> PackedStringArray:
	var drawn: PackedStringArray = _draw_edicts(plan.edict_offer_size)
	var has_blood: bool = false
	for id: String in drawn:
		var card: CardData = load_edict(id)
		if card != null and Array(card.tags).has("blood"):
			has_blood = true
	if not has_blood and not drawn.is_empty():
		var bloods: Array[CardData] = _edict_pool().filter(func(c: CardData) -> bool: return Array(c.tags).has("blood") and not drawn.has(c.id))
		if not bloods.is_empty():
			drawn[drawn.size() - 1] = bloods[rng.randi_range(0, bloods.size() - 1)].id
	var out: PackedStringArray = []
	for id: String in drawn:
		out.append("edict:" + id)
	return out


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
	if oath_story:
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

## 다음 퀘스트 전리품 고르기를 시작: 3장을 뽑아 둠 ({} = 없음). 이미 고르는 중이면 그대로
func start_quest_spoil() -> Dictionary:
	if not quest_spoil_now.is_empty():
		if edict_offer.is_empty():
			edict_offer = _draw_spoils()
		picks_left = maxi(picks_left, 1)
		return quest_spoil_now
	if quests.spoils.is_empty():
		return {}
	quest_spoil_now = quests.spoils.pop_front()
	edict_offer = _draw_spoils()
	picks_left = 1
	return quest_spoil_now


## 화면이 보여 줄 퀘스트 보상이 남았나 (전리품 · 「찾아온 사람들」)
func quest_rewards_pending() -> bool:
	return quests != null and (not quests.spoils.is_empty() or not quests.recruits.is_empty() or not quest_spoil_now.is_empty())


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


## 남작군 ⚑를 n칸 뒤로 (C-141 고유 보상) → 문장 ("" = ⚑ 없음)
func baron_step_back(n: int) -> String:
	if baron_flag.is_empty() or bool(baron_flag.get("gone", false)) or not baron_flag.has("k") or n <= 0:
		return ""
	var before: int = int(baron_flag.k)
	baron_flag["k"] = _baron_free_k(before + n, 1)
	return "남작군 ⚑ %d칸 뒤로 (성까지 %d칸)" % [int(baron_flag.k) - before, int(baron_flag.k)]


## 메인 영입 보상 (C-141 6-4): 이름 있는 ★4를 쉬운 길 특성으로 데려옴. 밤 동료는 길드 자리가 없으면 "" (기다림) · 관리인은 바로 (C-328)
func join_named_recruit(qid: String) -> String:
	var qd: QuestData = QuestBoard.data(qid)
	if qd == null or territory == null:
		return ""
	var info: Dictionary = QuestBoard.recruit_info(qd)
	if String(info.kind) == "hunter" and recruit_room("hunter") != "":  # 관리인은 숙소 · 4명 제한을 안 봄 (C-328)
		return ""
	var traits: Array = QuestBoard.recruit_traits(qd, "easy")
	var sup_id: String = ""
	var person: String = String(info.name)
	match String(info.kind):
		"hunter":
			if add_or_wait_hunter(int(info.star), String(info.job), person, String(info.named), "찾아온 사람들", traits) == "":
				return ""
		_:
			if String(info.named) != "" and String(info.fit) == "":
				if not recruited.has(String(info.named)):
					recruited.append(String(info.named))
				sup_id = String(info.named)
			else:
				add_supervisor(int(info.star), person, String(info.fit), traits)
				if String(info.named) != "":
					sup_list[-1].master = String(info.named)
				sup_id = String(sup_list[-1].get("id", ""))
			sync_companions_to_territory()
	if String(info.named) != "" and not rescue_done.has(String(info.named)):
		rescue_done.append(String(info.named))
	var sleep: String = ""  # 잠자리 (C-328): 막 합류한 사람은 영지에 옮긴 뒤에 물어야 나옴
	if territory.companions.has(sup_id) and not territory.sup_sleep_bed(sup_id):
		sleep = " 동료 숙소가 %s %s에서 잡니다. (쉴 때 피로가 절반만 풀림)" % ["없어" if territory.count_built("barracks_rest") == 0 else "가득 차", territory.sup_sleep_name(sup_id)]
	return "세바스: %s %s 짐을 풀었습니다. 이제 %s입니다.%s%s" % [person, "★".repeat(int(info.star)), "동료" if String(info.kind) == "hunter" else "관리인", " 「%s」" % qd.quote if qd.quote != "" else "", sleep]
