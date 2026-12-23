extends Control
## 전투 화면 (C-051 실시간). 규칙은 BattleLogic에 맡기고, 여기서는 시간 흘리기 · 보여주기 · 입력만 한다.
## UI 노드는 전부 코드로 만든다 (도형 프로토타입 단계).
##
## 시간: 매 프레임 delta × 속도(1 · 2 · 3배, 마지막 적 슬로모 동안은 0.25 고정)를 모아서 0.1초마다 logic.step() — 웹의 requestAnimationFrame 루프 같은 것.
## 일시정지(Space) 중엔 step()을 안 부르고, 그동안 누른 카드는 예약 → 풀리면 바로 나감 (영주 차례 멈춤이면 다음 영주 차례에).
## 영주 차례 멈춤 (C-164, 설정 「영주 차례에 멈춤」 · [자동] 끔): 영주 박자마다 로직이 awaiting_lord → step()을 안 부르고 차례 패널
## (TurnPanel: [공격 Space] [기다리기 W] + 지휘 줄) · 순서 띠 (OrderStrip) · 영주 발밑 금색 원. 카드 1장 · 공격 · 기다리기 중 하나면 차례 끝.
## 플레이어가 하는 일: 영주 카드 4장(1~4) · 아이템(Q) · 제압 손 아이콘 클릭 · [자동](A) · 속도(Tab).
## 동료 지휘 (C-156, 지휘 줄 = CommandBar): 표적 (T · 적 오른쪽 클릭) · 전체 명령 (F1 ~ F3) · 지명 (동료 왼쪽 클릭 → 스킬 → 대상) ·
## 동료 오른쪽 클릭 = 개인 성향.

const SELECT_SCENE: String = "res://scenes/battle/battle_select.tscn"
const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
## 테스트 자동 (C-177): 결과 창을 넘기기 전 기다림 (초)
const TEST_CONFIRM_SECONDS: float = 0.8
## AI 자동전투 (개발용 임시): 한 번에 계산하는 상한 (0.1초 × 9000 = 전투 900초, run_to_end와 같음)
const AI_FINISH_MAX_STEPS: int = 9000
## 서장 전투 4개 (C-143 · C-150, battle.md 12장): 시작 안내. 전투마다 새 것 하나 ~ 둘. 문장은 가안 (writer가 나중에)
const LESSONS: Dictionary = {
	"tutorial_1": "차례가 오면 멈춥니다. 카드를 고르거나 공격하세요 [Space]. 피는 쓰라고 있는 겁니다 — 「흡혈 베기」 [1]는 HP가 조금 들고, 벤 만큼 돌아옵니다.",
	"tutorial_2": "늑대 우두머리 — 정예입니다. [자동](A)은 낯선 땅 · 강한 놈 앞에선 잠겨 있습니다 — 땅이 눈에 익으면 맡길 수 있지요. 적을 오른쪽 클릭하거나 [표적](T)을 누르면 그 적부터 칩니다.",
	"tutorial_3": "브람이 뒷줄에서 스스로 활을 쏩니다 (동료는 알아서 싸움). 적 머리 위 붉은 바를 잘 보세요.",
	"tutorial_4": "잿빛 송곳니는 무리를 부릅니다 — 부른 놈부터. 큰 기술을 겨누는 적을 「매혹의 눈」으로 홀리면 그 기술이 제 편을 칩니다. (위 순서 띠에 겨누는 기술이 보입니다)",
}
## 실시간 설정 (영주 차례에 멈춤 끔, C-164)일 때 서장 전투 1 시작 안내
const LESSON_REALTIME_1: String = "피는 쓰라고 있는 겁니다. 「흡혈 베기」 카드 한 장에 HP가 조금 들고, 벤 만큼 돌아옵니다. 카드가 빛나면 눌러 보세요 [1]."

## 서장 전투 결과 (C-150): 전투 1 · 2 · 3을 카드 0장으로 이기면 한 줄
const NO_CARD_LINE: String = "세바스: 카드를 쓰셨으면 훨씬 덜 다치셨을 겁니다."
## 튜토리얼 중 그 순간에 한 번씩 띄우는 안내: 조건 id → 문장
const LESSON_MOMENTS: Dictionary = {
	"card_ready": "「흡혈 베기」가 빛납니다 — 눌러 보세요 [1]",
	"card_used": "카드는 쓰고 나면 다시 차는 데 몇 차례가 걸립니다 (재사용). 그동안은 공격 [Space] · 기다리기 [W].",
	"thirst": "세바스: 목이 마르시군요. 그만큼 이빨이 날카로워집니다. (갈증: HP 50% 아래 공격력 +10%)",
	"warning_bar": "⚠ 붉은 바가 차면 큰 기술이 나옵니다. 영주를 노리면 「피의 갑옷」으로 받으시지요 [2]",
	"charm_cast": "적이 큰 기술을 겨눕니다 (위 순서 띠). 예고 중인 적을 「매혹의 눈」으로 홀리면 그 기술이 제 편을 칩니다 — 이 차례에 카드를 고르세요.",
}
## 실시간 설정일 때 바뀌는 순간 안내 (C-164: 기본 문장은 영주 차례 멈춤 기준)
const LESSON_MOMENTS_REALTIME: Dictionary = {
	"card_used": "카드는 쓰고 나면 다시 차는 데 시간이 걸립니다 (재사용). 기본 공격은 그동안에도 저절로.",
	"charm_cast": "적이 큰 기술을 겨눕니다 — 예고 중인 적을 「매혹의 눈」으로 홀리면 그 기술이 제 편을 칩니다.",
}

## 전투 선택 메뉴를 거치지 않고 이 씬을 바로 실행(F6)할 때 쓰는 기본 전투
@export var encounter: EncounterData = preload("res://data/encounters/stage1_01.tres")

var _logic: BattleLogic
var _paused: bool = false
var _over: bool = false
## 0.1초 단위로 쌓는 시간 (1배속 초)
var _acc: float = 0.0
## 대상을 고르는 중인 카드와 남은 시간 (실제 초, 실시간 설정에선 0.5초 안에 안 고르면 자동 대상 · 영주 차례 멈춤이면 시간 제한 없음)
var _pending_card: SkillData = null
var _pending_left: float = 0.0
## 일시정지 중 예약한 카드 (풀리면 바로 나감 · 영주 차례 멈춤이면 다음 영주 차례에, 카드마다 하나)
var _reserved: Array[SkillData] = []
## 영주 차례 (C-164): 차례 패널 · 순서 띠 · 화면 가장자리 어둡게 · 방금 차례가 왔나 (다음 프레임에 예약 · 안내 처리) ·
## 순서 띠 미리보기용으로 마우스가 올라간 카드 / 행동 ("attack" · "wait")
var _turn_panel: TurnPanel
var _order_strip: OrderStrip
var _turn_shade: TurnShade
var _turn_started: bool = false
var _hover_card: SkillData = null
var _hover_action: String = ""
## 서장 전투 4 (C-128 · C-164): 첫 예고를 봤음 → 다음 영주 차례에 꼭두각시 안내
var _charm_hint_pending: bool = false
## 교단의 진격: 이 전투가 시작한 웨이브 (중단 뒤 이어 하기) · 지금까지 저장한 웨이브
var _hunters_start: int = 0
var _hunters_saved: int = 0
## 교단의 진격 연출 (C-057 ⑥): 영지 앞마당 배경 · 처음 5초 횃불 행렬 (그동안 전투 시계 멈춤, 클릭하면 넘김)
var _backdrop: CrusadeBackdrop
var _intro_left: float = 0.0
const CRUSADE_INTRO_SEC: float = 5.0
## 전투 앞 연출 (C-167 브람 구출): 떠 있는 동안 전투 시계 멈춤 · 전투 단축키 안 받음
var _intro: BattleIntro = null
## 사냥 접근 (C-165): 싸움 전 그림자 차례 (로직 · 화면). null이면 접근 중 아님
var _stalk: StalkLogic = null
var _stalk_view: StalkView = null
var _stalk_tough: bool = false
var _stalk_picking: bool = false
var _stalk_target: BattleUnit = null
## 튜토리얼: 이미 띄운 순간 안내
var _lesson_shown: Dictionary = {}
## 이 전투에서 영주 카드를 쓴 수 (C-150: 서장 결과 창 한 줄)
var _cards_played: int = 0
## 동료 지휘 (C-156): 지휘 줄 · 표적 고르는 중 · 지명 목록이 떠 있는 동료 (그동안 전투 시간 멈춤) · 대상을 고르는 지명 스킬
var _command_bar: CommandBar
var _picking_target: bool = false
var _appoint_unit: BattleUnit = null
var _appoint_skill: SkillData = null

var _slot_views: Array[SlotView] = []
## 전투 연출 (C-124): 숫자 · 점 · 카드 튀기 층 · 효과음 · 히트스톱 · 슬로모 · 흔들림 (실제 시간, 전투 로직과 상관없음)
var _fx: BattleFx
var _sfx: Sfx
## 헤드리스 (테스트)에선 시간을 늦추는 연출 (히트스톱 · 슬로모 · 흔들림)을 끔 — 클릭 테스트의 시간 · 좌표가 그대로이게
var _fx_timing: bool = DisplayServer.get_name() != "headless"
var _stop_left: float = 0.0
var _stop_log: Array[Vector2] = []  # [실제 시각 (초), 멈춘 초]
var _slow_left: float = 0.0
var _ending: bool = false
var _shake_left: float = 0.0
var _shake_amp: float = 0.0
var _last_victim: BattleUnit = null
var _fx_rng := RandomNumberGenerator.new()
const HITSTOP_NORMAL: float = 0.04
const HITSTOP_CRIT: float = 0.08
const HITSTOP_HEAVY_CARD: float = 0.1
const HITSTOP_BUDGET: float = 0.15  # 1초 안에 합
const SLOW_SECONDS: float = 0.5
const SLOW_SCALE: float = 0.25
## 목격자에게 들킨 순간 느려짐 (C-127)
const WITNESS_SLOW_SECONDS: float = 0.3
const SHAKE_SECONDS: float = 0.25
## 옆에서 보는 무대 (C-094) · 맨 위 큰 HP 바 · 알림 한 줄 · 가운데 창 (성향 · 결과) · [메뉴] 창
var _stage: Control
var _boss_bar: BossBar
var _notice_label: Label
var _center_panel: PanelContainer
var _result_head: VBoxContainer
var _center_scroll: ScrollContainer  # 가운데 창 안: 화면보다 길면 스크롤
var _center_box: VBoxContainer
var _menu_panel: PanelContainer
var _time_label: Label
var _banner_label: Label
var _title_label: Label
var _pause_button: Button
var _speed_button: Button
## 오른쪽 위 (시간 · [메뉴]) · 오른쪽 아래 ([자동] · 속도): 전투 앞 연출 동안 숨김 (C-167)
var _top_right: HBoxContainer
var _bottom_right: VBoxContainer
var _auto_button: Button
## [자동]을 켤 수 있나 · 잠긴 이유 (C-163 익숙해진 땅 · 강한 몹 · 교단의 진격)
var _auto_ok: bool = true
var _auto_lock_text: String = ""
const AUTO_TIP: String = "켜면 영주 카드도 AI가 (「갈증 유지」: HP 50~70%를 지키며). 다음 전투에도 이어짐. 정예가 섞이면 꺼진 채 시작 [A]"
var _lord_label: Label
var _card_box: HBoxContainer
var _cards: Array[CardView] = []
var _item_button: Button
## 피의 기억 칸 (C-126, 5번 키)
var _memory_button: Button
## 본모습 (C-128): 갈증 게이지 버튼 [6]
var _true_form_button: Button
var _prompt_label: Label
var _menu: HFlowContainer
var _log: RichTextLabel


func _ready() -> void:
	var run: RunState = GameState.run
	if run != null and GameState.field_encounter != null:
		encounter = GameState.field_encounter  # 밤 지도 · 영지 사건 · 교단의 진격
	elif run != null:
		encounter = run.current_encounter()
	elif GameState.selected_encounter != null:
		encounter = GameState.selected_encounter
	_logic = BattleLogic.from_encounter(encounter, run)
	_logic.rng.randomize()
	_logic.turn_stop = GameState.battle_turn_stop  # 영주 차례에 멈춤 (C-164, 설정)
	_logic.message.connect(_add_log)
	_logic.changed.connect(_refresh)
	_logic.lord_turn.connect(func() -> void: _turn_started = true)
	if GameState.hunters_battle and run != null:
		_queue_hunter_waves(run)
		_logic.defense = run.hunters.get("defense", {}).duplicate()  # 방어 시설 · 함정 (C-057)
		if bool(run.hunters.get("prep", {}).get("trap", false)):
			_logic.defense["trap"] = true
		for unit_id: String in run.hunters.get("reserves", []):  # 예비 칸 → 민병 (C-057)
			if Units.exists(unit_id):
				var base: UnitData = Units.of(unit_id)
				_logic.reserves.append(base.at_level(run.levels.get(unit_id, 1)) if unit_id != "militia" else base)
	_open_command(run)
	for unit_id: String in encounter.reserve_ids:  # 결전 원군 (C-119): 다른 영지 경비 1명이 예비 칸에
		var path: String = "res://data/enemies/%s.tres" % unit_id
		if ResourceLoader.exists(path):
			_logic.reserves.append((load(path) as UnitData).at_level(encounter.enemy_level))
	_build_ui()
	_connect_fx()
	# [자동] 잠금 (C-163): 익숙하지 않은 땅 · 강한 몹 · 결전 · 서장 전투 (밤 지도가 정함) · 교단의 진격. 잠기면 GameState.battle_auto는 그대로
	_auto_ok = encounter.auto_ok and not GameState.hunters_battle
	_auto_lock_text = NightMapLogic.AUTO_LOCK_HARD if GameState.hunters_battle or encounter.auto_lock_text == "" else encounter.auto_lock_text
	_lock_auto_button()
	# 보스 · 정예 전투는 [자동]이 꺼진 채 시작 (C-051 3-3)
	var tough: bool = _logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.data.tier != BattleTypes.Tier.NORMAL)
	_set_auto(GameState.battle_auto and not tough, false)
	_set_speed(GameState.battle_speed)
	var intro_data: BattleIntroData = _load_intro()
	if intro_data != null:  # 전투 앞 연출 (C-167): 끝나면 _begin (그동안 전투 시계 멈춤 · 카드 · 버튼 숨김)
		_set_battle_ui(false)
		_intro = BattleIntro.new()
		_intro.setup(self, intro_data)
		_intro.finished.connect(func() -> void:
			_intro.queue_free()
			_intro = null
			_set_battle_ui(true)
			_enter_fight(tough))
		add_child(_intro)
		_refresh()
		return
	_enter_fight(tough)


## 연출 뒤 (없으면 바로): 사냥 접근 (C-165)을 할 전투면 그림자 차례부터, 아니면 싸움 시작.
## [자동]이 켜진 채 · 설정 「사냥 접근 건너뛰기」면 건너뜀 → 지금 시작 규칙 (그림자 걸음이면 그때 선제)
func _enter_fight(tough: bool) -> void:
	if encounter.stalk and not GameState.hunters_battle:
		if not _logic.auto_lord and not GameState.stalk_skip:
			_start_stalk(tough)
			return
		if encounter.shadow:
			_logic.ambush = true
			_logic.enemy_first = false
	_begin(tough)


## 전투 앞 연출 데이터 (C-167): encounter.intro → data/battle/intros/<id>.tres
func _load_intro() -> BattleIntroData:
	if encounter.intro == "":
		return null
	var path: String = "res://data/battle/intros/%s.tres" % encounter.intro
	return load(path) as BattleIntroData if ResourceLoader.exists(path) else null


## 동료 지휘가 열렸나 (C-156): 전체 명령 = 이 전투 동료 2명 이상 · 지명 = 길드 2레벨 (런이 없으면 = 전투 선택 메뉴 · 테스트, 열림).
## 켜 둔 전체 명령은 다음 전투에도 (GameState.battle_command)
func _open_command(run: RunState) -> void:
	var companions: int = _logic.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord).size()
	_logic.command_open = companions >= 2
	_logic.appoint_open = run == null or run.guild_level() >= 2
	if _logic.command_open and BattleTypes.COMMAND_NAMES.has(GameState.battle_command):
		_logic.command = GameState.battle_command


## 연출 동안 숨기는 것 (C-167): 카드 줄 (아이템 · 기억 · 갈증 게이지 포함) · 지휘 줄 · [자동] · 속도 · [메뉴]
func _set_battle_ui(on: bool) -> void:
	_card_box.visible = on
	_turn_panel.visible = on
	_order_strip.visible = on and _turn_mode()
	_top_right.visible = on
	_bottom_right.visible = on


## 싸움 시작: 시작 안내 → 전투 시계 → 처음 안내 대화창
func _begin(tough: bool) -> void:
	if LESSONS.has(encounter.lesson):
		if encounter.lesson == "tutorial_1":
			_set_auto(false)  # 첫 전투는 카드를 직접 눌러 보게
		var lesson: String = LESSONS[encounter.lesson]
		if encounter.lesson == "tutorial_1" and not _logic.turn_stop:
			lesson = LESSON_REALTIME_1
		_notice("📖 " + lesson)
	_logic.start()
	if _backdrop != null and _hunters_start == 0:  # 연출 5초: 숲 쪽 도로에서 횃불 행렬 · 영지민 문이 닫힘
		_intro_left = CRUSADE_INTRO_SEC
		_notice("숲 쪽 도로에서 횃불 행렬이 다가온다. 영지민들의 집집마다 문이 닫힌다… (클릭하면 넘김)")
	_refresh()
	# 처음 안내 (C-061): 첫 전투 → (정예 · 보스면) 첫 강한 적. 대화창이 떠 있는 동안 전투가 멈춤
	GameState.first("first_battle", "Cards")
	if tough:
		GameState.first("first_elite", "AutoButton")
	if encounter.witnesses > 0:  # 처음 목격자 (C-139)
		GameState.first("first_witness")
	if _logic.enemy_first:  # 처음 기습당함 (C-143) · 사냥 접근에서 들킴 (C-165)
		GameState.first("first_ambush")
	if _logic.command_open:  # 동료 지휘가 열림 (C-156): 처음 동료 2명 · 처음 길드 2레벨
		GameState.first("first_command", "CommandBar")
	if _logic.appoint_open and GameState.run != null:
		GameState.first("first_appoint", "CmdAppoint")


# ── 사냥 접근 (C-165) ─────────────────────────────────

## 그림자 차례 시작: 👁를 먼저 붙이고 (물 수 있게) · 카드 줄 · 지휘 줄 숨김 · 동료는 뒤에서 흐리게 · 처음이면 세바스 한 마디
func _start_stalk(tough: bool) -> void:
	_stalk_tough = tough
	_logic.place_witnesses()
	_stalk = StalkLogic.new(_logic.rules, _active_enemies(), _logic.witness_count, encounter.stalk_alert, encounter.shadow, encounter.stalk_seed)
	_stalk.exposed.connect(func() -> void:
		_sfx.play("cast_warn")
		_fx.word(get_viewport_rect().size * Vector2(0.62, 0.35), "들켰다!", Color(1.0, 0.35, 0.35)))
	_set_battle_ui(false)
	_stalk_view = StalkView.new()
	_stalk_view.setup(_stalk, _head_of)
	_stalk_view.action_pressed.connect(_on_stalk_action)
	_stalk_view.bite_mode_chosen.connect(_on_bite_mode)
	add_child(_stalk_view)
	for view in _slot_views:
		if view.team == BattleUnit.Team.PLAYER and not (view.unit != null and view.unit.data.is_lord):
			view.modulate = Color(1, 1, 1, 0.35)
	_stalk_view.set_prompt("어둠 속에서 무리에 다가간다. 들키기 전에 거리를 좁혀라.")
	_add_log("사냥 접근: 거리 %d · 들킴 %d%%%s" % [_stalk.distance, roundi(_stalk.alert), " · 그림자 걸음" if _stalk.shadow else ""])
	_stalk_view.refresh(_stalk)
	_refresh()
	GameState.first("first_stalk", "StalkPanel")


func _stalk_input(event: InputEvent) -> void:
	if event.is_action("ui_cancel"):
		if _stalk_picking:
			_stalk_cancel_pick()
		else:
			_open_menu()  # 일시정지 메뉴 (C-207)
	else:
		var keys: Array[String] = ["battle_skill_1", "battle_skill_2", "battle_skill_3", "battle_skill_4", "battle_memory"]
		var found: bool = false
		for i in keys.size():
			if event.is_action(keys[i]):
				_on_stalk_action(StalkView.ACTIONS[i])
				found = true
				break
		if not found:
			return
	get_viewport().set_input_as_handled()


func _on_stalk_action(id: String) -> void:
	if _stalk == null or _stalk.over or _stalk.block_reason(id) != "":
		return
	_stalk_cancel_pick()
	var before: float = _stalk.alert
	match id:
		"approach":
			_stalk.approach()
			_add_log("다가간다 — 거리 %d · 들킴 %d%%" % [_stalk.distance, roundi(_stalk.alert)])
		"hide":
			_stalk.hide()
			_add_log("그림자에 숨는다 — 들킴 %d%%" % roundi(_stalk.alert))
		"stone":
			_stalk.stone()
			_add_log("돌을 던졌다. 적들이 딴 곳을 본다 (들킴 오름 절반)")
		"pounce":
			_stalk.pounce()
		"bite":
			_stalk_picking = true
			var biteable: Array[BattleUnit] = []
			for unit in _active_enemies():
				if _stalk.can_bite(unit):
					biteable.append(unit)
			_set_targeting(biteable)
			_stalk_view.set_prompt("물 적을 고르세요 (보통 등급만 · Esc 취소)")
			return
	if not _stalk.over:
		var rose: float = _stalk.alert - before
		_stalk_view.set_prompt("들킴 %+d%%. %s" % [roundi(rose), "코앞이다 — 몰래 물거나 덮쳐라." if _stalk.distance == 0 else "조금 더…"])
	_after_stalk_action()


## 물 적을 누름: 인간형 (적 2명 이상)이면 제압 / 흡혈 고르기, 아니면 바로 흡혈
func _stalk_pick(unit: BattleUnit) -> void:
	if not _stalk_picking or unit == null:
		return
	if not _stalk.can_bite(unit):
		_notice("그 적은 몰래 물 수 없다 (보통 등급만)")
		return
	var modes: PackedStringArray = StalkLogic.bite_modes(unit)
	if modes.size() > 1 and _active_enemies().size() > 1:
		_stalk_target = unit
		_set_targeting([])
		_stalk_view.show_bite_choice(true, unit.get_display_name())
		return
	_do_bite(unit, "drain")


func _on_bite_mode(mode: String) -> void:
	if mode == "" or _stalk_target == null:
		_stalk_cancel_pick()
		return
	_do_bite(_stalk_target, mode)


func _do_bite(unit: BattleUnit, mode: String) -> void:
	_stalk_cancel_pick()
	if _stalk.bite(unit, mode):
		_after_stalk_action()


func _stalk_cancel_pick() -> void:
	_stalk_picking = false
	_stalk_target = null
	if _stalk_view != null:
		_stalk_view.show_bite_choice(false)
	_set_targeting([])


func _after_stalk_action() -> void:
	if _stalk.over:
		_end_stalk()
	else:
		_stalk_view.refresh(_stalk)
		_refresh()


## 접근 끝 → 시작 규칙 (거리 0 덮침 · 물기 = 선제, 거리 1 ~ 3 덮침 = 먼저 공격, 들킴 = 기습당함 · 목격자 도망 바 절반) · 물기 정산 → 싸움 시작
func _end_stalk() -> void:
	var stalk: StalkLogic = _stalk
	_stalk = null
	_logic.ambush = stalk.result == "ambush"
	_logic.enemy_first = stalk.result == "exposed"
	if stalk.result == "exposed" and _logic.witness_count > 0:
		_logic.flee_head_start = _logic.rules.stalk_exposed_flee
	if stalk.bitten != null and _logic.apply_bite(stalk.bitten, stalk.bite_mode):
		_sfx.play("drain")
		_fx.word(_head_of(stalk.bitten) + Vector2(0, -30), "몰래 물기!" if stalk.bite_mode == "drain" else "제압!", Color(0.9, 0.3, 0.4))
	_stalk_view.queue_free()
	_stalk_view = null
	for view in _slot_views:
		view.modulate = Color.WHITE
	_set_battle_ui(true)
	_add_log({"ambush": "그림자 속에서 덮쳤다!", "first": "먼저 공격했다!", "exposed": "들켰다! 적이 먼저 움직인다"}[stalk.result])
	_begin(_stalk_tough)


# ── 연출 (C-124) ────────────────────────────────────

func _connect_fx() -> void:
	_fx = BattleFx.new()
	_fx.name = "BattleFx"
	add_child(_fx)
	_sfx = Sfx.new()
	_sfx.name = "Sfx"
	add_child(_sfx)
	_logic.hit.connect(_on_fx_hit)
	_logic.drained.connect(_on_fx_drained)
	_logic.dot.connect(_on_fx_dot)
	_logic.status_added.connect(func(unit: BattleUnit, _id: int) -> void:
		var view: SlotView = _view_of(unit)
		if view != null:
			view.status_fx())
	_logic.card_used.connect(_on_fx_card)
	_logic.cast_started.connect(func(_unit: BattleUnit, _id: String) -> void: _sfx.play("cast_warn"))
	_logic.cast_interrupted.connect(func(unit: BattleUnit, _id: String) -> void:
		_fx.word(_head_of(unit) + Vector2(0, -30), "끊었다!")
		_sfx.play("break"))
	_logic.knocked_out.connect(_on_fx_down)
	_logic.card_used.connect(func(_unit: BattleUnit, _id: String) -> void: _cards_played += 1)
	_logic.puppet_fired.connect(func(unit: BattleUnit, _id: String) -> void:  # 꼭두각시 (C-128)
		_fx.word(_head_of(unit) + Vector2(0, -30), "꼭두각시!", Color(0.85, 0.5, 1.0)))
	_logic.true_form_changed.connect(func(active: bool) -> void:
		if active:
			_fx.edge_flash()
		_refresh())
	_logic.witness_exposed.connect(_on_witness_exposed)
	_logic.appointed.connect(func(unit: BattleUnit, _id: String) -> void:  # 지명 (C-156): 흰 테 번쩍 · 「지명!」 · 예고 소리 재사용
		var view: SlotView = _view_of(unit)
		if view != null:
			view.appoint_fx()
		_sfx.play("cast_warn"))
	_logic.witness_fled.connect(func(unit: BattleUnit) -> void:
		_fx.word(_head_of(unit) + Vector2(0, -30), "놓쳤다! 의심 +%d" % _logic.rules.witness_suspicion, Color(1.0, 0.4, 0.4)))


func _view_of(unit: BattleUnit) -> SlotView:
	if unit == null:
		return null
	for view in _slot_views:
		if view.team == unit.team and view.slot == unit.slot:
			return view
	return null


## 그 유닛 머리 위 (화면 좌표)
func _head_of(unit: BattleUnit) -> Vector2:
	var view: SlotView = _view_of(unit)
	if view == null:
		return get_viewport_rect().size / 2.0
	var body: float = SlotView.BOSS_H if unit.data.tier == BattleTypes.Tier.BOSS else SlotView.BODY_H
	return view.global_position + Vector2(view.size.x / 2.0, SlotView.FOOT_Y - body)


func _on_fx_hit(attacker: BattleUnit, victim: BattleUnit, amount: int, info: Dictionary) -> void:
	_last_victim = victim
	var view: SlotView = _view_of(victim)
	if view != null:
		view.hit_fx()
	var crit: bool = bool(info.get("crit", false))
	var heavy_card: bool = bool(info.get("is_card", false)) and int(info.get("weight", 0)) >= 2
	if GameState.fx_numbers:
		var kind: String = "crit" if crit else ("weak" if bool(info.get("weak", false)) else ("blocked" if bool(info.get("blocked", false)) else "normal"))
		_fx.number(_head_of(victim) + Vector2(0, 10), amount, kind)
	_hitstop(HITSTOP_HEAVY_CARD if heavy_card else (HITSTOP_CRIT if crit else HITSTOP_NORMAL))
	var amp: float = 0.0
	if crit:
		amp = 3.0
	if heavy_card:
		amp = maxf(amp, 4.0)
	if victim.data.is_lord and amount >= victim.data.max_hp * 0.15:
		amp = maxf(amp, 5.0)
	if attacker.data.tier == BattleTypes.Tier.BOSS and attacker.data.basic_attack != null and String(info.get("skill_id", "")) != attacker.data.basic_attack.id:
		amp = maxf(amp, 6.0)
	_shake(amp)
	_sfx.play("crit" if crit else ("slash" if attacker.team == BattleUnit.Team.PLAYER else "hit"))


func _on_fx_drained(unit: BattleUnit, amount: int) -> void:
	if GameState.fx_numbers:
		_fx.number(_head_of(unit) + Vector2(0, 10), amount, "heal")
	if _last_victim != null:
		_fx.drain_dots(_head_of(_last_victim) + Vector2(0, 30), _head_of(unit) + Vector2(0, 40))
	_sfx.play("drain")


func _on_fx_dot(unit: BattleUnit, amount: int, _kind: String) -> void:
	if GameState.fx_numbers:
		_fx.number(_head_of(unit) + Vector2(0, 20), amount, "bleed")


func _on_fx_card(unit: BattleUnit, skill_id: String) -> void:
	var glyph: String = "✦"
	for skill in _logic.get_cards():
		if skill.id == skill_id and skill.display_name != "":
			glyph = skill.display_name.substr(0, 1)
	_fx.card_pop(_head_of(unit) + Vector2(0, -10), glyph)
	if skill_id.contains("storm"):  # 피의 폭풍: 화면 가장자리 붉은 테
		_fx.edge_flash()


## 목격자에게 들킨 순간 (C-127): 눈 「쿵」 · 붉은 맥박 + 잠깐 느려짐 · 영주 · 동료 말풍선 (띠는 _banner_text)
func _on_witness_exposed(seen: Array) -> void:
	for unit: BattleUnit in seen:
		var view: SlotView = _view_of(unit)
		if view != null:
			view.status_fx()
		_fx.word(_head_of(unit) + Vector2(0, -34), "👁!", Color(1.0, 0.25, 0.25))
	_fx.edge_flash()
	if _fx_timing:
		_slow_left = maxf(_slow_left, WITNESS_SLOW_SECONDS)
	var lord: BattleUnit = _logic.get_lord()
	if lord != null:
		_fx.word(_head_of(lord) + Vector2(0, -56), "…봤구나. 살려 보낼 수는 없어.", Color(1.0, 0.75, 0.75))
	for ally in _logic.units:
		if ally.team == BattleUnit.Team.PLAYER and not ally.data.is_lord and ally.is_active():
			_fx.word(_head_of(ally) + Vector2(0, -56), "저놈은 살려 두면 안 됩니다!", Color(0.85, 0.9, 1.0))
			break
	_sfx.play("cast_warn")


func _on_fx_down(unit: BattleUnit, last_enemy: bool) -> void:
	var view: SlotView = _view_of(unit)
	if view != null:
		view.die_fx()
	_sfx.play("down")
	if last_enemy and _fx_timing:
		_slow_left = SLOW_SECONDS


## 히트스톱: 잠깐 전투 시간을 쌓지 않음. 1초 안에 합 HITSTOP_BUDGET까지
func _hitstop(seconds: float) -> void:
	if not _fx_timing:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	_stop_log = _stop_log.filter(func(v: Vector2) -> bool: return now - v.x < 1.0)
	var used: float = 0.0
	for v in _stop_log:
		used += v.y
	var add: float = minf(seconds, HITSTOP_BUDGET - used)
	if add <= 0.0:
		return
	_stop_log.append(Vector2(now, add))
	_stop_left = maxf(_stop_left, add)


func _shake(amp: float) -> void:
	if amp <= 0.0 or not GameState.fx_shake or not _fx_timing:
		return
	if amp >= _shake_amp or _shake_left <= 0.0:
		_shake_amp = amp
		_shake_left = SHAKE_SECONDS


func _shake_tick(delta: float) -> void:
	if _stage == null:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var a: float = _shake_amp * clampf(_shake_left / SHAKE_SECONDS, 0.0, 1.0)
		_stage.position = Vector2(_fx_rng.randf_range(-a, a), _fx_rng.randf_range(-a, a))
	elif _stage.position != Vector2.ZERO:
		_stage.position = Vector2.ZERO
		_shake_amp = 0.0


## 교단의 진격 (C-051 10장): 한 화면에서 남은 웨이브를 이어서
func _queue_hunter_waves(run: RunState) -> void:
	_hunters_start = int(run.hunters.wave)
	_hunters_saved = _hunters_start
	_logic.wave_offset = _hunters_start
	for i in range(_hunters_start + 1, run.hunters.waves.size()):
		var next: EncounterData = run.hunters_encounter(i)
		_logic.add_wave(next.enemies, next.enemy_slots, next.enemy_level)


# ── 시간 흐름 ─────────────────────────────────────────

func _process(delta: float) -> void:
	_shake_tick(delta)
	if _intro != null:  # 전투 앞 연출 (C-167): 시간이 흐르지 않음, 그림만
		_refresh()
		return
	if _stalk != null:  # 사냥 접근 (C-165): 전투 시간 · 밤 시간이 안 흐름
		_stalk_view.refresh(_stalk)
		_refresh()
		return
	if _over:
		return
	if _pending_card != null and not _turn_mode():
		_pending_left -= delta
		if _pending_left <= 0.0:
			_fire_card(_pending_card, null)  # 실시간 설정: 0.5초 안에 안 고르면 표적 → HP가 가장 적은 적
	if _intro_left > 0.0:
		_intro_left -= delta
		if _intro_left <= 0.0:
			_notice("── 1웨이브: 횃불 든 자경단이 앞마당으로 들이닥친다! ──")
	elif _ending:  # 마지막 적: 슬로모가 끝나면 결과 (C-124)
		_slow_left -= delta
		if _slow_left <= 0.0:
			_ending = false
			_over = true
			_finish()
	elif not _paused and _appoint_unit == null and not _logic.lord_turn_open():  # 지명 목록 · 대상 고르기 · 영주 차례 (C-164) 동안은 시간이 안 흐름
		if _stop_left > 0.0:  # 히트스톱: 이 동안 전투 시간을 쌓지 않음 (C-124)
			_stop_left -= delta
		else:
			# 마지막 적 슬로모는 전투 속도와 상관없이 0.25배속 고정 (C-142)
			_acc += delta * (SLOW_SCALE if _slow_left > 0.0 else float(GameState.battle_speed))
		_slow_left = maxf(_slow_left - delta, 0.0)
		var steps: int = 0
		while _acc >= _logic.rules.tick and steps < 40:
			_acc -= _logic.rules.tick
			steps += 1
			_logic.step()
			if _logic.is_over() or _logic.lord_turn_open():
				break
		if _logic.lord_turn_open():
			_acc = 0.0  # 영주 차례 (C-164): 남은 시간은 버림 (풀리면 0부터)
		_after_steps()
	if _turn_started:
		_turn_started = false
		_on_lord_turn()
	_refresh()


## 영주 차례가 왔다 (C-164): 예약한 카드 → 대상 고르기부터 · 서장 꼭두각시 안내
func _on_lord_turn() -> void:
	if not _logic.lord_turn_open():
		return
	if _charm_hint_pending:
		_charm_hint_pending = false
		_moment("charm_cast")
	if not _paused:
		_fire_reserved()


## 예약한 카드 (C-164): 차례가 오면 앞에서부터. 대상이 필요하면 고르기부터, 무게 0 카드면 다음 예약도
func _fire_reserved() -> void:
	while not _reserved.is_empty() and _logic.lord_turn_open() and _pending_card == null:
		var skill: SkillData = _reserved.pop_front()
		if _logic.card_block_reason(skill) == "":
			_press_card(skill)


## 튜토리얼 전투: 그 순간에 안내 한 줄 (한 번씩)
func _lesson_moments() -> void:
	if not LESSONS.has(encounter.lesson):
		return
	var lord: BattleUnit = _logic.get_lord()
	if lord == null:
		return
	var cards: Array[SkillData] = _logic.get_cards()
	var first: SkillData = cards[0] if not cards.is_empty() else null
	match encounter.lesson:
		"tutorial_1":
			if first != null and _logic.card_block_reason(first) == "":
				_moment("card_ready")
			if first != null and lord.cooldowns.has(first) and _lesson_shown.has("card_ready"):
				_moment("card_used")
		"tutorial_3":  # 서장 전투 3 (C-150): 동료는 알아서 · 첫 예고 바 · 피의 갑옷
			if _logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.is_active() and u.is_casting()):
				_moment("warning_bar")
		"tutorial_4":  # 서장 전투 4 잿빛 송곳니 (C-150): 꼭두각시 하나만 — 첫 예고 뒤 첫 영주 차례에 안내 (C-164, 따로 안 멈춤)
			var charm: SkillData = null
			for card in cards:
				if card.has_effect(BattleTypes.Effect.CHARM):
					charm = card
			var aiming: bool = _logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.is_active() and u.is_casting())
			if charm != null and aiming and not _lesson_shown.has("charm_cast") and not _charm_hint_pending:
				if _turn_mode():
					_charm_hint_pending = true
				else:
					_moment("charm_cast")


## 서장 갈증 (C-150): 서장 전투 어디서든 영주 HP가 처음 50% 아래로 가는 순간 한 줄 (런에 한 번, 시계 안 멈춤)
func _thirst_moment() -> void:
	if not LESSONS.has(encounter.lesson) or GameState.run == null or GameState.run.field_flags.has("thirst_told"):
		return
	var lord: BattleUnit = _logic.get_lord()
	if lord != null and _logic.thirst_bonus(lord) > 0.0:
		GameState.run.field_flags["thirst_told"] = true
		GameState.guide_mark("first_thirst")  # 처음 안내 대화창은 대신함
		_moment("thirst")


func _moment(id: String) -> void:
	if _lesson_shown.has(id):
		return
	_lesson_shown[id] = true
	var text: String = LESSON_MOMENTS[id]
	if not _logic.turn_stop and LESSON_MOMENTS_REALTIME.has(id):
		text = LESSON_MOMENTS_REALTIME[id]
	_notice("📖 " + text)


## 시간이 흐른 뒤: [자동]이 멈췄는지 · 웨이브 저장 · 끝났는지
func _after_steps() -> void:
	if not _logic.is_over():  # 처음 안내 (C-061): 예고 바 · 갈증
		if _logic.units.any(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.ENEMY and u.is_casting()):
			GameState.first("first_warning_bar")
		_thirst_moment()
		var hero: BattleUnit = _logic.get_lord()
		if hero != null and hero.hp * 2 < hero.data.max_hp:
			GameState.first("first_thirst")
		if not _logic.get_subdue_targets().is_empty():  # 처음 제압 (C-139: 서장에서 안 가르침)
			GameState.first("first_subdue")
	_lesson_moments()
	if _logic.auto_stop_reason != "" and GameState.test_auto:  # 테스트 자동 (C-177): 제압 멈춤 없이 계속
		_logic.auto_stop_reason = ""
	if _logic.auto_stop_reason != "":
		_logic.auto_stop_reason = ""
		_set_auto(false)
		_notice("✋ 제압할 수 있습니다 — [자동]을 껐어요. 손 아이콘을 누르세요")
	if GameState.hunters_battle and GameState.run != null:
		_save_hunter_progress()
	if _logic.is_over() and not _ending:
		if _slow_left > 0.0 and _fx_timing:  # 마지막 적이 쓰러지는 슬로모를 보여 준 뒤 결과
			_ending = true
			return
		_over = true
		_finish()


## 교단의 진격: 웨이브를 넘길 때마다 저장 (중단하면 그 웨이브 처음부터, C-051 10장)
func _save_hunter_progress() -> void:
	var cleared: int = _hunters_start + _logic.wave_index
	while _hunters_saved < cleared:
		GameState.run.hunters_battle_done(BattleLogic.Result.VICTORY)
		_hunters_saved += 1
		GameState.save_run()


# ── 카드 · 아이템 · 제압 (C-051 3장) ─────────────

## 카드를 누름: 일시정지 중이면 예약 (다시 누르면 취소), 대상이 필요하면 적 클릭을 기다림 (실시간 설정은 0.5초, 영주 차례는 제한 없음 · Esc 취소).
## 영주 차례 멈춤이면 차례에만 (차례 사이엔 어두움)
func _press_card(skill: SkillData) -> void:
	if _over:
		return
	if _paused:
		if _reserved.has(skill):
			_reserved.erase(skill)
		else:
			_reserved.append(skill)
		_refresh()
		return
	if _logic.card_block_reason(skill) != "":
		return
	_end_target_pick()
	if skill.target == BattleTypes.Target.ENEMY_ONE:
		_pending_card = skill
		_pending_left = _logic.rules.card_target_window
		_set_targeting(_logic.get_skill_targets(_logic.get_lord(), skill))
		return
	_fire_card(skill, null)


func _fire_card(skill: SkillData, target: BattleUnit) -> void:
	_pending_card = null
	_set_targeting([])
	_logic.use_card(skill, target)
	_refresh()


# ── 영주 차례 (C-164) ─────────────────────────────────

## 영주 차례 멈춤이 켜져 있나 (설정 켬 · [자동] 끔)
func _turn_mode() -> bool:
	return _logic != null and _logic.turn_stop and not _logic.auto_lord


## [공격] · Space/Enter: 기본 공격 (대상 = 표적 → HP가 가장 적은 적). 대상을 고르는 카드가 있으면 그 카드를 보통 대상에게
func _press_attack(target: BattleUnit = null) -> void:
	if _over or not _logic.lord_turn_open():
		return
	if _pending_card != null and target == null:
		_fire_card(_pending_card, null)
		return
	_end_target_pick()
	_pending_card = null
	_set_targeting([])
	_logic.lord_attack(target)
	_refresh()


## [기다리기] · W: 아무 행동 없이 차례를 넘김 (다음 차례가 빨리 · 그동안 받는 피해 −20%)
func _press_wait() -> void:
	if _over or not _logic.lord_turn_open():
		return
	_end_target_pick()
	_pending_card = null
	_set_targeting([])
	_logic.lord_wait()
	_refresh()


func _on_turn_action(id: String) -> void:
	match id:
		"attack":
			_press_attack()
		"wait":
			_press_wait()


## 순서 띠 미리보기 (C-164): 차례 중 카드 · 공격 · 기다리기에 마우스를 올렸거나 대상을 고르는 카드가 있으면 그 뒤의 띠
func _strip_preview() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if not _logic.lord_turn_open():
		return none
	var lord: BattleUnit = _logic.get_lord()
	if _pending_card != null:
		return _logic.preview_after(_pending_card)
	if _hover_card != null and _logic.card_block_reason(_hover_card) == "":
		return _logic.preview_after(_hover_card)
	if _hover_action == "attack" and lord != null:
		return _logic.preview_after(lord.data.basic_attack)
	if _hover_action == "wait":
		return _logic.preview_wait()
	return none


## 순서 띠에서 마우스를 올린 캐릭터를 무대에서 강조
func _on_strip_hovered(unit: BattleUnit) -> void:
	for view in _slot_views:
		view.order_hover = unit != null and view.unit == unit
		view.queue_redraw()


## 재사용 남은 초 → 「N차례」 (영주 박자로 나눠 올림)
func _turn_count(seconds: float) -> int:
	var lord: BattleUnit = _logic.get_lord()
	return ceili(seconds / maxf(lord.data.beat, 0.1) - 0.001) if lord != null and seconds > 0.0 else 0


## 피의 기억 칸 (C-126): 대상은 표적 → HP가 가장 적은 적
func _use_memory() -> void:
	if _over or _paused:
		return
	_logic.use_memory(null)
	_refresh()


## 본모습 (C-128, 6번 키): 갈증 게이지가 가득일 때 8초
func _use_true_form() -> void:
	if _over or _paused:
		return
	_logic.use_true_form()
	_refresh()


func _use_item() -> void:
	if _over:
		return
	for item in _logic.items:
		if _logic.item_block_reason(item) == "":
			_logic.use_item(item)
			return


func _on_slot_pressed(view: SlotView) -> void:
	if view.unit == null:
		return
	if _stalk != null:  # 사냥 접근 (C-165): 물 적 고르기
		_stalk_pick(view.unit)
		return
	if _appoint_skill != null:  # 지명 대상 (C-156)
		_do_appoint(view.unit)
	elif _picking_target and view.unit.team == BattleUnit.Team.ENEMY:  # 표적 고르는 중 (C-156)
		_logic.set_focus(view.unit)
		_end_target_pick()
	elif _pending_card != null:
		_fire_card(_pending_card, view.unit)


## 왼쪽 클릭: 제압 손 아이콘이 떠 있으면 제압 · 영주 차례면 적 = 기본 공격 (C-164) · 동료면 지명 목록 (C-156, 지명이 열렸을 때)
func _on_slot_inspected(view: SlotView) -> void:
	if _stalk != null:
		if view.unit != null and view.unit.team == BattleUnit.Team.ENEMY:
			_stalk_pick(view.unit)
		return
	if view.unit != null and _logic.get_subdue_targets().has(view.unit):
		_logic.subdue(view.unit)
	elif view.unit != null and view.unit.team == BattleUnit.Team.ENEMY and _logic.lord_turn_open():
		_press_attack(view.unit)
	elif view.unit != null and view.unit.team == BattleUnit.Team.PLAYER and not view.unit.data.is_lord and _logic.appoint_open:
		_open_appoint_menu(view.unit)


## 적 오른쪽 클릭 = 표적 (다시 누르면 끔). 일시정지 중에도 됨
func _on_focus_requested(view: SlotView) -> void:
	if not _over and view.unit != null and view.unit.is_active():
		_logic.set_focus(view.unit)
		_end_target_pick()


# ── 동료 지휘 (C-156): 표적 · 전체 명령 · 지명 ─────────────

## [표적] · T: 처음 누르면 표적 고르는 중 (적에 흐린 과녁 → 적 클릭). 고르는 중에 다시 누르면 다음 적 (앞줄 → 뒷줄)
func _press_target() -> void:
	if _over:
		return
	_cancel_appoint()
	var enemies: Array[BattleUnit] = _active_enemies()
	if enemies.is_empty():
		return
	if not _picking_target:
		_pending_card = null
		_picking_target = true
		_set_targeting(enemies)
		_refresh()
		return
	var next: BattleUnit = enemies[(enemies.find(_logic.focus_target) + 1) % enemies.size()]
	_logic.set_focus(next)


func _end_target_pick() -> void:
	if not _picking_target:
		return
	_picking_target = false
	_set_targeting([])


## 살아 있는 적, 자리 순 (앞줄 0 · 1 · 2 → 뒷줄 3 · 4)
func _active_enemies() -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	for slot in BattleTypes.SLOT_COUNT:
		var unit: BattleUnit = _logic.unit_at(BattleUnit.Team.ENEMY, slot)
		if unit != null:
			list.append(unit)
	return list


## 전체 명령 버튼 · F1 ~ F3: 같은 명령 다시 = 풀기. 다음 전투에도 이어짐
func _press_command(stance: int) -> void:
	if _over or not _logic.command_open:
		return
	_logic.set_command(stance)
	GameState.battle_command = _logic.command
	_refresh()


## [지명] 버튼: 동료 고르기 (동료 왼쪽 클릭과 같음)
func _press_appoint() -> void:
	if _over or not _logic.appoint_open:
		return
	_end_target_pick()
	var allies: Array[BattleUnit] = _logic.units.filter(func(u: BattleUnit) -> bool:
		return u.team == BattleUnit.Team.PLAYER and not u.data.is_lord and u.is_active())
	if allies.size() == 1:
		_open_appoint_menu(allies[0])
		return
	_clear_menu("지명할 동료를 고르세요 (동료 왼쪽 클릭과 같음)")
	for ally: BattleUnit in allies:
		_add_button(ally.get_display_name(), _logic.appoint_block_reason(ally), "", _open_appoint_menu.bind(ally))
	_add_button("닫기", "", "", func() -> void: _clear_menu(""))


## 지명 목록 (C-156): 그 동료의 스킬 (대기가 끝난 것만 누를 수 있음, 켜지는 조건은 무시). 떠 있는 동안 전투 시간 멈춤
func _open_appoint_menu(unit: BattleUnit) -> void:
	if _over:
		return
	var reason: String = _logic.appoint_block_reason(unit)
	if reason != "":
		_notice("지명할 수 없어요 — %s (%s)" % [unit.get_display_name(), reason])
		return
	_end_target_pick()
	_pending_card = null
	_set_targeting([])
	_appoint_unit = unit
	_appoint_skill = null
	var lines: PackedStringArray = ["지명: %s — 쓸 스킬을 고르세요 (전투 멈춤 · Esc 취소)" % unit.get_display_name()]
	for skill in unit.get_skills():
		var wait: float = unit.cooldowns.get(skill, 0.0)
		lines.append("  · %s — %s%s" % [skill.display_name, skill.description, (" (대기 %.1f초)" % wait) if wait > 0.0 else ""])
	_clear_menu("\n".join(lines))
	for skill in unit.get_skills():
		_add_button(skill.display_name, _logic.appoint_skill_block(unit, skill), skill.description, _pick_appoint_skill.bind(skill))
	_add_button("취소", "", "Esc", _cancel_appoint)


func _pick_appoint_skill(skill: SkillData) -> void:
	if _appoint_unit == null:
		return
	_appoint_skill = skill
	if skill.target == BattleTypes.Target.ENEMY_ONE or skill.target == BattleTypes.Target.ALLY_ONE:
		_clear_menu("지명: %s「%s」 — 대상을 클릭하세요 (Esc 취소)" % [_appoint_unit.get_display_name(), skill.display_name])
		_add_button("취소", "", "Esc", _cancel_appoint)
		_set_targeting(_logic.get_skill_targets(_appoint_unit, skill))
		return
	_do_appoint(null)


func _do_appoint(target: BattleUnit) -> void:
	if _appoint_unit != null and _appoint_skill != null:
		_logic.appoint(_appoint_unit, _appoint_skill, target)
	_cancel_appoint()


func _cancel_appoint() -> void:
	if _appoint_unit == null:
		return
	_appoint_unit = null
	_appoint_skill = null
	_set_targeting([])
	_clear_menu("")
	_refresh()


## 동료 오른쪽 클릭 = 성향 바꾸기 (무료, C-051 4-2)
func _on_stance_requested(view: SlotView) -> void:
	_open_stance_menu(view.unit)


func _open_stance_menu(unit: BattleUnit) -> void:
	if _over or unit == null or unit.data.is_lord or not unit.is_active():
		return
	_cancel_appoint()
	var lines: PackedStringArray = ["%s — 성향 (지금 %s). 스킬:" % [unit.get_display_name(), BattleTypes.STANCE_NAMES[unit.stance]]]
	if _logic.follows_command(unit):
		lines[0] = "%s — 전체 명령 「%s」을 따르는 중 (개인 성향 %s). 여기서 고르면 이 동료만 이 전투 동안 개인 성향. 스킬:" % [
			unit.get_display_name(), BattleTypes.COMMAND_NAMES[_logic.command], BattleTypes.STANCE_NAMES[unit.stance]]
	for skill in unit.get_skills():
		lines.append("  · %s" % _companion_skill_text(unit, skill))
	if _logic.has_counter(unit):
		lines.append("  · 반격 (패시브): 앞줄에서 맞으면 바로 기본 공격 1번, 그 뒤 4초는 안 함")
	_clear_menu("\n".join(lines))
	var tips: Dictionary = {
		BattleTypes.Stance.AGGRESSIVE: "HP가 가장 적은 적 · 피해 스킬 먼저 · 웅크림 안 함",
		BattleTypes.Stance.BALANCED: "영주를 노리는 적 → 앞줄 · 스킬 칸 순서",
		BattleTypes.Stance.PROTECT: "영주를 치려는 적 · 수호·회복·도발 먼저 · HP 40% 이하면 웅크림",
		BattleTypes.Stance.INTERRUPT: "예고 바 · 도망 바를 띄운 적 먼저 · 기절 · 늦추기 스킬은 그때만 (평소엔 아낌) · 없으면 균형",
	}
	for stance: BattleTypes.Stance in tips:
		var label: String = BattleTypes.STANCE_NAMES[stance] + (" ✓" if stance == unit.stance else "")
		_add_button(label, "", tips[stance], _set_stance.bind(unit, stance))
	_add_button("닫기", "", "", func() -> void: _clear_menu(""))


func _set_stance(unit: BattleUnit, stance: BattleTypes.Stance) -> void:
	_logic.set_unit_stance(unit, stance)
	if GameState.run != null:
		GameState.run.set_stance(unit.data.id, stance)
	_add_log("%s 성향: %s" % [unit.get_display_name(), BattleTypes.STANCE_NAMES[stance]])
	_clear_menu("")


## 동료 스킬 한 줄: 이름 · 대기 · 켜지는 조건 (controls.md 2장 툴팁)
func _companion_skill_text(unit: BattleUnit, skill: SkillData) -> String:
	var wait: float = unit.cooldowns.get(skill, 0.0)
	var state: String = "쓸 수 있음" if wait <= 0.0 else "%d초 남음" % ceili(wait)
	return "%s (대기 %s초 · %s · %s) — %s" % [skill.display_name, BattleLogic._sec(skill.cooldown_sec),
		condition_text(skill), state, skill.description]


## 켜지는 조건을 읽을 수 있는 말로
static func condition_text(skill: SkillData) -> String:
	match skill.ai_condition:
		BattleTypes.AiCondition.ALLY_HP_BELOW:
			return "아군 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.LORD_HP_BELOW:
			return "영주 HP %s%% 이하" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_COUNT_FROM:
			return "적 %s명 이상" % skill.ai_value
		BattleTypes.AiCondition.ENEMY_HP_BELOW:
			return "HP %s%% 이하인 적" % skill.ai_value
		BattleTypes.AiCondition.TARGET_HAS:
			var status: int = BattleTypes.STATUS_IDS.get(skill.ai_value, -1)
			return "%s 걸린 적" % BattleTypes.STATUS_NAMES.get(status, skill.ai_value)
		BattleTypes.AiCondition.ENEMY_CASTING:
			return "예고 바를 띄운 적"
		BattleTypes.AiCondition.LORD_TARGETED:
			return "예고 바가 영주를 노릴 때"
		BattleTypes.AiCondition.ENEMY_FLEEING:
			return "도망치는 적"
	return "언제나"


## 일시정지 메뉴 (C-207): 전투는 도중에 저장 안 함. 닫으면 바꾼 설정을 이 전투에도
func _open_menu() -> void:
	if _over:
		return
	var run: RunState = GameState.run
	PauseMenu.open("battle", "제 %d일차 밤 · 전투 중" % run.current_day() if run != null else "테스트 전투", {
		"save_block": "전투 중에는 저장할 수 없어요. 전투가 끝나면 저절로 저장돼요" if run != null else "테스트 전투는 저장되지 않아요",
		"on_change": func() -> void:
			_logic.turn_stop = GameState.battle_turn_stop
			_sync_settings()
			_refresh()})


# ── 일시정지 · 속도 · [자동] ──────────────────────────

func _toggle_pause() -> void:
	if _over:
		return
	_paused = not _paused
	_pause_button.text = "▶ 계속" if _paused else "메뉴"
	_menu_panel.visible = _paused  # [메뉴] = 일시정지 + 메뉴 (C-094)
	if not _paused and _turn_mode():
		_fire_reserved()  # 영주 차례 멈춤 (C-164): 예약은 영주 차례에 (지금이 차례면 바로)
	elif not _paused:
		# 예약한 카드는 풀리면 바로 (대상은 표적 → HP가 가장 적은 적)
		var list: Array[SkillData] = _reserved.duplicate()
		_reserved.clear()
		for skill in list:
			_logic.use_card(skill)
	_refresh()


func _toggle_speed() -> void:
	_set_speed(GameState.battle_speed % 3 + 1)  # 1 → 2 → 3 → 1 (C-142)


func _set_speed(speed: int) -> void:
	GameState.battle_speed = clampi(speed, 1, 3)
	_speed_button.text = ["▶ 1배", "▶▶ 2배", "▶▶▶ 3배"][GameState.battle_speed - 1]


func _toggle_auto() -> void:
	if not _auto_ok:  # 잠긴 [자동] (C-163): A 키 · 버튼 모두 알림 한 줄만
		_notice("🔒 [자동] — " + _auto_lock_text)
		return
	_set_auto(not _logic.auto_lord)


## 테스트 자동 (C-177, F9): 켜면 잠긴 전투도 [자동] + 3배, 끄면 원래 [자동] · 속도로
func _toggle_test_auto() -> void:
	GameState.set_test_auto(not GameState.test_auto)
	_set_auto(true if GameState.test_auto else GameState.battle_auto, false)
	_set_speed(GameState.battle_speed)
	_notice("🧪 테스트 자동" if GameState.test_auto else "🧪 테스트 자동 끔")


## AI 자동전투 (개발용 임시, 에디터에서만): 누르면 이 전투를 그 자리에서 끝까지 계산해 바로 결과 창.
## 영주 카드는 [자동] 「갈증 유지」 AI (BattleLogic.lord_auto_choice — 기본 공격만보다 세고, 보통 사람만큼만 씀), 즉결 (C-163)과 같은 계산.
## 잠긴 [자동] · 영주 차례 멈춤 · 사냥 접근 · 일시정지와 상관없이 끝냄. GameState.battle_auto는 안 건드림
func _ai_finish() -> void:
	if _over or _intro != null:
		return
	if _stalk != null:  # 사냥 접근 중: 「건너뛰기」와 같은 시작 규칙 (_enter_fight)
		_stalk = null
		_stalk_view.queue_free()
		_stalk_view = null
		for view in _slot_views:
			view.modulate = Color.WHITE
		_set_battle_ui(true)
		if encounter.shadow:
			_logic.ambush = true
			_logic.enemy_first = false
	_cancel_appoint()
	_paused = false
	_menu_panel.visible = false
	_pause_button.text = "메뉴"
	_pending_card = null
	_picking_target = false
	_reserved.clear()
	_intro_left = 0.0
	_logic.turn_stop = false
	_sfx.enabled = false  # 한 프레임에 몰리는 소리 · 숫자 · 흔들림은 버림
	var steps: int = 0
	while not _logic.is_over() and steps < AI_FINISH_MAX_STEPS:
		_logic.auto_lord = true  # 제압할 적이 생기면 로직이 [자동]을 끄므로 매번 다시 켬
		_logic.auto_stop_reason = ""
		_logic.step()
		steps += 1
	_sfx.enabled = true
	_fx.clear()
	_logic.auto_stop_reason = ""
	_stop_left = 0.0
	_slow_left = 0.0
	_shake_left = 0.0
	_acc = 0.0
	_ending = false
	_add_log("🤖 AI 자동전투: %s에 끝" % _logic.time_text())
	if not _logic.is_over():
		_notice("🤖 AI 자동전투: %d초 안에 안 끝났어요 — 이어서 직접 싸우세요" % roundi(AI_FINISH_MAX_STEPS * _logic.rules.tick))
	_after_steps()
	_refresh()


## 테스트 자동 (C-177): 결과 창 · 첫 카드 창을 첫 버튼으로 넘김 (지면 테스트 자동을 끔)
func _test_auto_confirm() -> void:
	if not GameState.test_auto or not is_inside_tree():
		return
	var first_card: Button = find_child("FirstCardOk", true, false) as Button
	if first_card != null and not first_card.is_queued_for_deletion():
		first_card.pressed.emit()
		get_tree().create_timer(TEST_CONFIRM_SECONDS).timeout.connect(_test_auto_confirm)
		return
	var ok: Button = _menu.get_node_or_null("ResultOk")
	if ok != null and not ok.is_queued_for_deletion():
		ok.pressed.emit()


## remember: 고른 값을 다음 전투로 (GameState.battle_auto). 시작할 때 꺼 둔 것 (보스 · 정예) · 잠긴 전투는 안 남김 (C-163)
func _set_auto(on: bool, remember: bool = true) -> void:
	if GameState.test_auto:  # 테스트 자동 (C-177, F9): 잠금 · 첫 전투 · 제압 멈춤과 상관없이 늘 켬, 다음 전투로 안 남김
		_logic.auto_lord = true
		_auto_button.text = "🧪 [자동]"
		_auto_button.button_pressed = true
		return
	if not _auto_ok:
		on = false
		remember = false
	_logic.auto_lord = on
	if remember and not GameState.hunters_battle:
		GameState.battle_auto = on  # 켜 두면 다음 전투에도 이어짐
	_auto_button.text = ("[자동] 켬" if on else "[자동] 끔") if _auto_ok else "🔒 [자동]"
	_auto_button.button_pressed = on


## 잠긴 [자동] (C-163): 회색 + 마우스 올리면 이유 한 줄
func _lock_auto_button() -> void:
	_auto_button.disabled = not _auto_ok
	_auto_button.tooltip_text = AUTO_TIP if _auto_ok else _auto_lock_text


func _unhandled_input(event: InputEvent) -> void:
	if _intro != null:  # 전투 앞 연출 (C-167): 연출이 입력을 받음
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("debug_auto_hunt") and OS.is_debug_build() and not _over:  # 테스트 자동 (C-177, 에디터에서만)
		_toggle_test_auto()
		get_viewport().set_input_as_handled()
		return
	if _stalk != null:  # 사냥 접근 (C-165): 1 ~ 5 = 차례 버튼 (카드 키 대신) · Esc = 물기 고르기 취소
		_stalk_input(event)
		return
	if _appoint_unit != null:  # 지명 목록 · 대상 고르기 (C-156): Esc 취소만 받음
		if event.is_action("ui_cancel"):
			_cancel_appoint()
			get_viewport().set_input_as_handled()
		return
	if _intro_left > 0.0:  # 교단의 진격 연출 넘기기
		_intro_left = 0.001
		get_viewport().set_input_as_handled()
		return
	if _over and event.is_action("ui_accept"):  # C-103: 결과 창 「확인」 = Enter · 패드 A
		var ok: Button = _menu.get_node_or_null("ResultOk")
		if ok != null and not ok.is_queued_for_deletion():
			get_viewport().set_input_as_handled()  # 누르면 화면이 바뀌므로 먼저
			ok.pressed.emit()
			return
	if _logic.lord_turn_open() and not _paused and event.is_action("battle_attack"):  # 영주 차례 (C-164): Space/Enter = 공격
		_press_attack()
	elif _logic.lord_turn_open() and not _paused and event.is_action("battle_wait"):
		_press_wait()
	elif event.is_action("battle_pause"):
		_toggle_pause()
	elif event.is_action("battle_speed"):
		_toggle_speed()
	elif event.is_action("battle_auto"):
		_toggle_auto()
	elif event.is_action("battle_item"):
		_use_item()
	elif event.is_action("battle_memory"):
		_use_memory()
	elif event.is_action("battle_true_form"):
		_use_true_form()
	elif event.is_action("battle_target"):
		_press_target()
	elif event.is_action("battle_command_1"):
		_press_command(BattleTypes.Stance.AGGRESSIVE)
	elif event.is_action("battle_command_2"):
		_press_command(BattleTypes.Stance.PROTECT)
	elif event.is_action("battle_command_3"):
		_press_command(BattleTypes.Stance.INTERRUPT)
	elif event.is_action("ui_cancel") and _picking_target:
		_end_target_pick()
	elif event.is_action("ui_cancel") and _pending_card != null:
		_pending_card = null
		_set_targeting([])
	elif event.is_action("ui_cancel"):  # 일시정지 메뉴 (C-207)
		_open_menu()
	else:
		var cards: Array[SkillData] = _logic.get_cards()
		for i in mini(cards.size(), 4):
			if event.is_action("battle_skill_%d" % (i + 1)):
				_press_card(cards[i])
				get_viewport().set_input_as_handled()
				return
		return
	get_viewport().set_input_as_handled()


# ── 끝 ────────────────────────────────────────────────

func _finish() -> void:
	_hover_card = null
	_hover_action = ""
	_appoint_unit = null
	_appoint_skill = null
	_picking_target = false
	_pending_card = null
	_reserved.clear()
	_set_targeting([])
	_show_result()


func _show_result() -> void:
	_set_targeting([])
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # C-103: 결과 창은 줄 · 버튼 모두 가운데
	_menu.alignment = FlowContainer.ALIGNMENT_CENTER
	var lines: PackedStringArray = []
	match _logic.get_result():
		BattleLogic.Result.VICTORY:
			_banner_label.text = ""
			_result_header(true)
			lines.append("경험치 %d · 전투 %s" % [_logic.get_reward_exp(), _logic.time_text()])
			if encounter.repeat_note != "":  # 확보한 사냥터 반복 사냥 (C-203 8-1)
				lines.append(encounter.repeat_note)
			if encounter.lesson in ["tutorial_1", "tutorial_2", "tutorial_3"] and _cards_played == 0:
				lines.append(NO_CARD_LINE)  # C-150 · C-151: 카드를 쓴 보람 (덜 다침)
			var reason: String = _logic.get_win_reason()
			if reason != "":
				_add_log("이긴 이유: " + reason)  # C-103: 결과 창엔 안 보이고 [메뉴] 전투 기록에만
			var subdued: PackedStringArray = _names(_logic.get_subdued_enemies())
			if not subdued.is_empty():
				lines.append("제압: %s (인간형은 포로로 성 지하 감옥에, 전리품 없음)" % ", ".join(subdued))
			var escaped: PackedStringArray = _names(_logic.get_escaped_enemies())
			if not escaped.is_empty():
				lines.append("도망친 적: %s (전리품 없음)" % ", ".join(escaped))
			if _logic.witness_escaped > 0:
				lines.append("목격자가 달아났다 — 내일 의심 +%d" % (_logic.witness_escaped * _logic.rules.witness_suspicion))
		_:
			_banner_label.text = ""
			_result_header(false)
			lines.append("영주가 쓰러졌다. 마지막 저장 지점으로 돌아간다.")
	var injured: PackedStringArray = _names(_logic.get_injured_companions())
	if not injured.is_empty() and _logic.get_result() != BattleLogic.Result.DEFEAT:
		lines.append("부상: %s (영지 병원으로)" % ", ".join(injured))
	if GameState.run != null:
		_show_run_result(lines)
		return
	_clear_menu("\n".join(lines))
	var next: EncounterData = GameState.next_encounter(encounter)
	if _logic.get_result() == BattleLogic.Result.VICTORY and next != null:
		_add_button("다음 전투 ▶", "", next.title, _start_encounter.bind(next))
	_add_button("다시 하기", "", "", _start_encounter.bind(encounter))
	_add_button("전투 선택으로", "", "", _go_to_select)


## 전투 결과 머리 (C-094, screens.md ④): 작은 금색 「무리 · 지역」 + 가는 금선 + 큰 「전투 승리」 + 전리품 그림 칸 줄
func _result_header(victory: bool) -> void:
	var where: String = encounter.title
	if GameState.night_map != null:
		var zone: Dictionary = GameState.night_map.map.zone(_zone_id())
		if zone.has("name"):
			where += " · " + String(zone.name)
	var small := Label.new()
	small.text = where
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.add_theme_font_size_override("font_size", 13)
	small.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	_result_head.add_child(small)
	var line := ColorRect.new()
	line.color = Color(1.0, 0.8, 0.4, 0.7)
	line.custom_minimum_size = Vector2(0, 1)
	_result_head.add_child(line)
	var big := Label.new()
	big.name = "ResultTitle"
	big.text = "전투 승리" if victory else ("패배 — 게임 오버" if not GameState.hunters_battle else "패배")
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_font_size_override("font_size", 34)
	big.add_theme_color_override("font_color", Color(1.0, 0.88, 0.6) if victory else Color(1.0, 0.4, 0.4))
	big.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.05))
	big.add_theme_constant_override("outline_size", 6)
	_result_head.add_child(big)
	if not victory:
		return
	var entries: Array[Dictionary] = [{"id": "blood", "count": _logic.get_blood_to_storage()}, {"id": "gold", "count": _logic.get_reward_gold()}]
	for entry: String in _logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = FieldLogic._item_id_by_name(parts[0])
		entries.append({"id": item_id if item_id != "" else parts[0], "name": parts[0], "count": int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 1})
	var grid: HFlowContainer = LootGrid.build(entries)
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	_result_head.add_child(grid)


## 런: 이기면 다음 전투(또는 귀환 보상), 지면 이 밤 처음(자동 저장)으로
func _show_run_result(lines: PackedStringArray) -> void:
	var run: RunState = GameState.run
	if GameState.test_auto:  # 테스트 자동 (C-177): 이기면 결과 창을 넘김, 지면 끔
		if _logic.get_result() == BattleLogic.Result.VICTORY and not GameState.hunters_battle:
			get_tree().create_timer(TEST_CONFIRM_SECONDS).timeout.connect(_test_auto_confirm)
		else:
			GameState.set_test_auto(false)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # C-103 (영지 사건 전투 등 여기로 바로 오는 결과도)
	_menu.alignment = FlowContainer.ALIGNMENT_CENTER
	if GameState.hunters_battle:
		_show_hunters_result(lines)
		return
	if _logic.get_result() == BattleLogic.Result.DEFEAT:
		_clear_menu("\n".join(lines))
		if GameState.territory_battle:  # 영지 사건 전투에서 영주가 쓰러짐 → 마지막 저장 (C-017)
			GameState.territory_battle = false
			GameState.field_encounter = null
			_add_button("마지막 저장으로", "", "영지 수동 저장 · 밤 출발 자동 저장 중 마지막", func() -> void:
				if GameState.load_run():
					get_tree().change_scene_to_file(GameState.run_scene()))
		elif GameState.night_map != null and (encounter.finale or encounter.retreat):  # 핵심부 결전 · 강한 몹 패배 (C-119): 게임 오버가 아님
			GameState.night_map.resolve_battle(BattleLogic.Result.DEFEAT)
			GameState.field_encounter = null
			if encounter.finale:
				_add_button("성으로 물러난다", "", "세바스가 영주를 끌고 달아난다. 2일 뒤 밤, 그들이 성으로 온다", _back_to_field)
			else:
				_add_button("성으로 물러난다", "", "그놈은 제 자리에 그대로 있다. 다음 밤 다시 도전할 수 있다", _back_to_field)
			return
		elif GameState.night_map != null:  # 밤 지도 (C-049): 영주 사망 = 마지막 새벽
			_add_button("마지막 새벽으로", "", "귀환한 새벽 자동 저장으로 돌아간다 (없으면 이 밤 출발)", func() -> void:
				if GameState.load_last_dawn():
					get_tree().change_scene_to_file(GameState.run_scene()))
		else:
			_add_button("%d일 밤 처음부터 (자동 저장)" % run.current_day(), "", "밤을 출발할 때 저장된 상태로 돌아간다", _retry_night)
		_add_button("메뉴로", "", "", _go_to_select)
		return
	lines.append_array(run.battle_done_lines(_logic, encounter))  # 즉결 (C-163)과 같은 정산
	if run.first_card_new != "":  # 튜토리얼 첫 스킬 카드 (C-125)
		_show_first_card(run.first_card_new)
		lines.append("첫 스킬 카드: 「%s」 — %d번 칸에 끼웠다." % [RunState.load_card(run.first_card_new).display_name, run.plan.first_card_slot + 1])
		run.first_card_new = ""
	if GameState.territory_battle:  # 영지 사건 전투 (C-017): 영지로 돌아감 (낮 시계는 전투 동안 멈춰 있었음)
		GameState.territory_battle = false
		GameState.field_encounter = null
		lines.append_array(run.finish_territory_battle(_logic))
		lines.append("HP는 이어진다 (그 밤 사냥까지). 동료 피로 +%d." % run._territory_rules().fatigue_battle)
		_clear_menu("\n".join(lines))
		_add_ok("영지로 돌아갑니다", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))
		return
	if GameState.field_encounter != null:
		# 밤 지도로 돌아간다: 이긴 무리는 사라지고 시간이 흐른다 (장기전으로 더 쓴 시간 포함)
		if encounter.ambush:
			lines.append("그림자 속에서 덮쳤다. 비겁하지만 효과적이었다.")
		if _logic.extra_minutes > 0:
			lines.append("동이 터오는 동안 밤 시간 +%d분" % _logic.extra_minutes)
		if GameState.night_map != null:  # 밤 지도 (C-049): 핀 진행 → 중단 저장
			RunState.settle_night_battle(_logic, GameState.night_map)  # 즉결 (C-163)과 같은 정산
			GameState.save_suspend()
		else:
			GameState.field.add_battle_loot(_logic)
			GameState.field.resolve_battle(_logic.get_result())
		GameState.field_encounter = null
		_clear_menu("\n".join(lines))
		_add_ok("밤 지도로 돌아갑니다" if GameState.night_map != null else "필드로 돌아갑니다", _back_to_field)
		return
	if run.is_night_over():
		lines.append("이번 밤 전투 끝 — 성으로 귀환한다. (모은 피 %d)" % run.blood)
		_clear_menu("\n".join(lines))
		_add_button("귀환 ▶ 보상 고르기", "", "", _go_to_reward)
	else:
		lines.append("HP는 다음 전투로 이어진다.")
		_clear_menu("\n".join(lines))
		_add_button("다음 전투 ▶", "", run.current_encounter().title, _reload)
	_add_button("메뉴로", "", "진행은 밤 출발 때 자동 저장된다", _go_to_select)


## 교단의 진격 (C-051 10장): 한 화면에서 3웨이브가 끝났거나 영주가 쓰러짐 → 결과 → 새벽.
## 영주가 쓰러져도 게임 오버가 아님 (관으로 도망 = 그 웨이브 패배)
func _show_hunters_result(lines: PackedStringArray) -> void:
	var run: RunState = GameState.run
	var result: BattleLogic.Result = _logic.get_result()
	_save_hunter_progress()
	if result == BattleLogic.Result.DEFEAT:
		lines = PackedStringArray(["영주님이 관으로 몸을 피했습니다. 심판관들이 문을 두드립니다… (교단의 진격엔 게임 오버가 아님)"])
	else:
		run.record_battle(_logic, encounter)
		while int(run.hunters.wave) < run.hunters.waves.size():
			run.hunters_battle_done(BattleLogic.Result.VICTORY)
	GameState.field_encounter = null
	GameState.hunters_battle = false
	lines.append_array(run.finish_hunters())
	if _backdrop != null:  # 연출: 부서진 시설 · 건물에 연기 (C-057 ⑥)
		_backdrop.aftermath = true
		_backdrop.queue_redraw()
	GameState.save_dawn()
	_clear_menu("\n".join(lines))
	if run.act_over != "":  # 교단의 진격 · 반격을 못 막음 (C-119): 1막 끝
		_add_ok("…", func() -> void: get_tree().change_scene_to_file(GameState.ENDING_SCENE))
		return
	_add_ok("새벽으로: 남은 밤은 빨리 감기 (밤 근무 영지민은 그대로)", func() -> void: get_tree().change_scene_to_file(GameState.TERRITORY_SCENE))


func _back_to_field() -> void:
	get_tree().change_scene_to_file(GameState.field_scene())


func _reload() -> void:
	get_tree().reload_current_scene()


func _retry_night() -> void:
	if GameState.load_run():
		get_tree().reload_current_scene()
	else:
		_go_to_select()


func _go_to_reward() -> void:
	get_tree().change_scene_to_file(REWARD_SCENE)


func _start_encounter(next: EncounterData) -> void:
	GameState.selected_encounter = next
	get_tree().reload_current_scene()


func _go_to_select() -> void:
	get_tree().change_scene_to_file(SELECT_SCENE)


# ── 화면 갱신 ─────────────────────────────────────────

func _refresh() -> void:
	if _logic == null or _time_label == null:
		return
	var lord: BattleUnit = _logic.get_lord()
	var alarm: bool = _logic.lord_targeted()
	var subduable: Array[BattleUnit] = _logic.get_subdue_targets()
	var turn_open: bool = not _over and _logic.lord_turn_open()
	_refresh_boss_bar()
	_refresh_turn(lord, turn_open)
	for view in _slot_views:
		var unit: BattleUnit = _logic.unit_at(view.team, view.slot)
		view.now = _logic.time
		view.focused = unit != null and unit == _logic.focus_target
		view.reticle_preview = _picking_target and unit != null and unit.team == BattleUnit.Team.ENEMY
		view.sub_gold = unit != null and _logic.follows_command(unit)
		view.bar_target = unit != null and unit == _boss_bar.unit and unit.data.tier != BattleTypes.Tier.BOSS
		view.subduable = unit != null and subduable.has(unit)
		view.lord_alarm = unit != null and unit == lord and alarm
		view.turn_ring = unit != null and unit == lord and turn_open
		view.cast_text = ""
		view.threat_count = 0
		view.ally_info = ""
		if unit != null:
			if unit.team == BattleUnit.Team.ENEMY:
				if unit.is_casting():
					var who: String = _logic.cast_target_text(unit)
					view.cast_text = "「%s」%s %.1f초" % [unit.cast_skill.display_name, " → " + who if who != "" else "", maxf(unit.cast_left, 0.0)]
			else:
				view.threat_count = _logic.get_threat_count(unit)
				view.ally_info = _ally_info(unit)
		view.show_unit(unit)
	_time_label.text = _logic.time_text()
	if not _over:
		_banner_label.text = _banner_text()
	if lord != null:
		var text: String = "영주 HP %d/%d" % [maxi(lord.hp, 0), lord.data.max_hp]
		var thirst: float = _logic.thirst_bonus(lord)
		if thirst > 0.0:
			text += "  갈증 공격력 +%d%%" % roundi(thirst * 100)
		if alarm:
			text += "  ⚠ 영주를 노리는 예고!"
		_lord_label.text = text
	var shown: Array[SkillData] = _logic.get_cards()  # 본모습이면 본모습 카드 4장 (C-128)
	for i in mini(_cards.size(), shown.size()):
		if _cards[i].skill != shown[i]:
			_cards[i].skill = shown[i]
			_cards[i].tooltip_text = "%s
%s" % [shown[i].display_name, shown[i].description]
	for card in _cards:
		card.block = _logic.card_block_reason(card.skill)
		card.ready_ratio = _logic.card_ready_ratio(card.skill)
		card.wait_left = float(lord.cooldowns.get(card.skill, 0.0)) if lord != null else 0.0
		card.hp_cost = _logic.hp_cost(lord, card.skill) if lord != null and card.skill.cost_type == BattleTypes.Cost.HP_PCT else 0
		card.reserved = _reserved.has(card.skill)
		card.aiming = _pending_card == card.skill
		card.turns_left = _turn_count(card.wait_left) if _turn_mode() else 0
		card.queue_redraw()
	_item_button.text = _item_text()
	if _command_bar != null:
		var appoint_ready: float = 1.0 - _logic.appoint_left / maxf(_logic.rules.appoint_cooldown, 0.01) if not _over else 0.0
		_command_bar.refresh(_picking_target, _logic.focus_target != null and _logic.focus_target.is_active(), _logic.command,
			appoint_ready, "◔" if _logic.appoint_left <= 0.0 else "%.1f" % _logic.appoint_left)
	var tf_block: String = _logic.true_form_block_reason()
	_true_form_button.text = ("본모습 %s초 [6]" % BattleLogic._sec(_logic.true_form_left)) if _logic.true_form_left > 0.0 else ("갈증 %d%% [6]" % floori(_logic.thirst_ratio() * 100))
	_true_form_button.disabled = _over or tf_block != ""
	_true_form_button.tooltip_text = "갈증 게이지 (밤 동안 이어짐): 쓴 HP · 흡혈로 회복한 만큼 참. 가득이면 6번 키로 %s초 본모습 (카드 4장이 바뀜), 끝나면 그 전투 HP 비용 ×%d. [자동]은 안 씀" % [BattleLogic._sec(_logic.rules.true_form_seconds), _logic.rules.true_form_cost_mult]
	var mem: SkillData = _logic.memory_slot()
	var mem_block: String = _logic.memory_block_reason()
	_memory_button.text = "기억 [5]
%s" % (mem.display_name if mem != null else "없음") + ("" if mem == null or mem_block == "" else "
(%s)" % mem_block)
	_memory_button.disabled = _over or mem_block != ""
	_memory_button.tooltip_text = "피의 기억 (한 전투에 한 번, [자동]은 안 씀): %s" % (mem.description if mem != null and mem.description != "" else "출발 준비 화면에서 마신 적의 기억을 고름. 적의 최대 HP 35%를 흡혈하면 그 적의 기억을 얻음")
	_item_button.disabled = _over or not _logic.items.any(func(i: ItemData) -> bool: return _logic.item_block_reason(i) == "")
	var menu_open: bool = _prompt_label.text != "" or _menu.get_children().any(func(n: Node) -> bool: return not n.is_queued_for_deletion()) or _result_head.get_child_count() > 0
	if _center_panel.visible != menu_open:
		_center_panel.visible = menu_open
		_layout_stage.call_deferred()


## 영주 차례 (C-164): 차례 패널 제목 · 버튼 · 순서 띠 · 화면 가장자리 어둡게. 실시간 설정 · [자동]이면 지휘 줄만
func _refresh_turn(lord: BattleUnit, turn_open: bool) -> void:
	if _turn_panel == null:
		return
	var mode: bool = _turn_mode() and not _over
	_turn_panel.show_turn(mode)
	var title: String = "영주 차례"
	if not turn_open and lord != null:
		title = "다음 차례 %.1f초" % maxf(lord.beat_timer, 0.0) if lord.is_active() else ""
	_turn_panel.set_turn(turn_open, title)
	_order_strip.visible = mode and _intro == null and _stalk == null
	if _order_strip.visible:
		_order_strip.entries = _logic.order_preview()
		_order_strip.preview = _strip_preview()
		_order_strip.queue_redraw()
	_turn_shade.visible = turn_open and _intro == null and _stalk == null
	_layout_top(mode)


## 맨 위 큰 HP 바의 적 (C-094): 보스전 = 보스 · 표적이면 그 적 · 아니면 가장 최근에 맞은 적 (쓰러졌으면 0까지 보이다 다음에 맞는 적으로) · 시작은 맨 앞 적
func _bar_unit() -> BattleUnit:
	var enemies: Array[BattleUnit] = []
	for unit in _logic.units:
		if unit.team == BattleUnit.Team.ENEMY:
			enemies.append(unit)
	for unit in enemies:
		if unit.data.tier == BattleTypes.Tier.BOSS and unit.is_active():
			return unit
	if _logic.focus_target != null and _logic.focus_target.is_active():
		return _logic.focus_target
	var best: BattleUnit = null
	for unit in enemies:
		if unit.hit_at > -1.0 and (best == null or unit.hit_at > best.hit_at):
			best = unit
	if best != null:
		return best
	for slot in 5:
		var front: BattleUnit = _logic.unit_at(BattleUnit.Team.ENEMY, slot)
		if front != null:
			return front
	return null


func _refresh_boss_bar() -> void:
	var unit: BattleUnit = _bar_unit()
	if unit != _boss_bar.unit:
		_boss_bar.unit = unit
		_boss_bar.shown = unit.hp_ratio() if unit != null else 0.0
	elif unit != null:
		_boss_bar.shown = move_toward(_boss_bar.shown, unit.hp_ratio(), get_process_delta_time() * 1.5)
	_boss_bar.queue_redraw()


## 화면 위 띠: 일시정지 · 숨 고르기 · 광폭화 · 동이 터온다
func _banner_text() -> String:
	var parts: PackedStringArray = []
	if _paused:
		parts.append("일시정지 (카드를 누르면 %s)" % ("다음 영주 차례에 예약" if _turn_mode() else "예약"))
	if _logic.wave_break_left > 0.0:
		parts.append("숨 고르기 %d초" % ceili(_logic.wave_break_left))
	if not _logic.waves.is_empty():
		parts.append("%d / %d웨이브" % [_logic.wave_offset + _logic.wave_index + 1, _logic.wave_offset + _logic.waves.size() + 1])
	if _logic.exposed and _logic.units.any(func(u: BattleUnit) -> bool: return u.witness == 2 and u.is_active()):  # 목격자 띠 (C-127)
		parts.append("👁 목격자 — 도망치기 전에 막아라")
	var enrage: float = _logic.enrage_bonus()
	if enrage > 0.0:
		parts.append("광폭화 +%d%%" % roundi(enrage * 100))
	elif _logic.is_dawn():
		parts.append("동이 터온다")
	return "   ".join(parts)


func _item_text() -> String:
	var parts: PackedStringArray = []
	for item in _logic.items:
		if item.battle_ready and _logic.item_counts.get(item, 0) > 0:
			parts.append("%s×%d" % [item.display_name, _logic.item_counts[item]])
	if parts.is_empty():
		return "아이템 없음 [Q]"
	var text: String = "[Q] " + " · ".join(parts)
	if _logic.item_cd > 0.0001:
		text += " (%.1f초)" % _logic.item_cd
	return text


## 동료 칸 아래 한 줄: 성향 (전체 명령 중이면 명령 이름, 금색) · 반격 · → 표적 (C-156)
func _ally_info(unit: BattleUnit) -> String:
	if unit.data.is_lord:
		return "[자동]" if _logic.auto_lord else ""
	var parts: PackedStringArray = [BattleTypes.COMMAND_NAMES[_logic.command] if _logic.follows_command(unit) else BattleTypes.STANCE_NAMES[unit.stance]]
	if _logic.has_counter(unit):
		parts.append("반격")
	if _logic.focus_target != null and _logic.focus_target.is_active():
		parts.append("→ 표적")
	return " · ".join(parts)


func _notice(text: String) -> void:
	_notice_label.text = text
	_add_log(text)


func _add_log(text: String) -> void:
	if _log != null:
		_log.append_text(text + "\n")


func _set_targeting(units: Array[BattleUnit]) -> void:
	for view in _slot_views:
		var unit: BattleUnit = _logic.unit_at(view.team, view.slot)
		view.targetable = unit != null and units.has(unit)


## 「첫 스킬 카드」 창 (C-125): 카드 한 장 · 한 줄 · [받는다]. 결과 창 위에 뜸
func _show_first_card(card_id: String) -> void:
	var card: SkillData = RunState.load_card(card_id)
	var shade := ColorRect.new()
	shade.name = "FirstCard"
	shade.color = Color(0, 0, 0, 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 14)
	shade.add_child(box)
	var title := Label.new()
	title.text = "첫 스킬 카드"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("f1c40f"))
	box.add_child(title)
	var tile: CardTile = CardTile.create().setup({"id": card_id, "name_prefix": "FirstCard_", "star": clampi(int(card.grade), 1, 4), "size": Vector2(150, 240),
		"art_text": card.display_name.left(1), "name": card.display_name, "subs": [card.description], "foots": ["원거리 · 어느 줄에서나"]})
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(tile)
	var note := Label.new()
	note.text = "우두머리의 눈빛을 빼앗았다. 「%s」를 %d번 칸에 끼웠습니다.
적이 큰 기술을 겨눌 때 (붉은 예고 바) 홀리면 끊을 수 있어요." % [card.display_name, GameState.run.plan.first_card_slot + 1]
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	var ok := Button.new()
	ok.name = "FirstCardOk"
	ok.text = "받는다"
	ok.custom_minimum_size = Vector2(160, 40)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.focus_mode = Control.FOCUS_NONE
	ok.pressed.connect(shade.queue_free)
	box.add_child(ok)


func _clear_menu(prompt: String) -> void:
	_prompt_label.text = prompt
	for child in _menu.get_children():
		child.queue_free()


## 결과 창에서 다음 화면으로 넘기는 버튼 하나 (C-103): 「확인」 · 가운데 · 너비 160 · Enter (ui_accept)
func _add_ok(tooltip: String, on_press: Callable) -> void:
	_add_button("확인", "", tooltip, on_press)
	var button: Button = _menu.get_child(_menu.get_child_count() - 1)
	button.name = "ResultOk"
	button.custom_minimum_size = Vector2(160, 34)


## block_reason이 비어 있지 않으면 버튼을 끄고 이유를 붙인다
func _add_button(text: String, block_reason: String, tooltip: String, on_press: Callable) -> void:
	var button := Button.new()
	button.text = text if block_reason == "" else "%s (%s)" % [text, block_reason]
	button.disabled = block_reason != ""
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(100, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	_menu.add_child(button)


func _names(list: Array[BattleUnit]) -> PackedStringArray:
	var names: PackedStringArray = []
	for unit in list:
		names.append(unit.get_display_name())
	return names


# ── UI 만들기 ─────────────────────────────────────────

func _build_ui() -> void:
	if GameState.hunters_battle and GameState.run != null and GameState.run.territory != null:
		var plain := ColorRect.new()
		plain.color = Color(0.07, 0.06, 0.1)
		plain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(plain)
		_backdrop = CrusadeBackdrop.new()  # 교단의 진격: 내 영지 앞마당 위에서 싸움 (C-057 ⑥)
		_backdrop.name = "CrusadeBackdrop"
		_backdrop.territory = GameState.run.territory
		_backdrop.modulate = Color(1, 1, 1, 0.6)
		_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_backdrop)
	else:
		var scenery := BattleBackdrop.new()  # 지역 배경 (밤, C-094)
		scenery.name = "BattleBackdrop"
		scenery.kind = BattleBackdrop.kind_for(_zone_id(), GameState.night_map.site_realm(GameState.night_map.site) if GameState.night_map != null else "")
		scenery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(scenery)

	# 무대: 아군 왼쪽 · 적 오른쪽 (옆에서, C-094 · C-095). 자리는 _layout_stage가 화면 크기에 맞춰
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	for slot: int in [3, 4, 0, 1, 2]:  # 뒷줄 먼저 그려 앞줄이 위에
		for team: BattleUnit.Team in [BattleUnit.Team.ENEMY, BattleUnit.Team.PLAYER]:
			var view := SlotView.new(team, slot)
			view.name = "%s_%d" % ["Enemy" if team == BattleUnit.Team.ENEMY else "Ally", slot]
			view.pressed.connect(_on_slot_pressed)
			view.inspected.connect(_on_slot_inspected)
			view.focus_requested.connect(_on_focus_requested)
			view.stance_requested.connect(_on_stance_requested)
			_stage.add_child(view)
			_slot_views.append(view)
	_stage.resized.connect(_layout_stage)

	# 맨 위 가운데: 적 이름 + 큰 HP 바 + 약화 마름모 → 띠 한 줄 → 알림 한 줄
	_boss_bar = BossBar.new()
	_boss_bar.name = "BossBar"
	_boss_bar.custom_minimum_size = Vector2(560, 66)
	_pin(_boss_bar, Control.PRESET_CENTER_TOP, Rect2(-280, 10, 560, 66))
	add_child(_boss_bar)
	_banner_label = _centered_label(Vector2(-350, 80), 700, 15, Color(1.0, 0.7, 0.4))
	_banner_label.name = "Banner"
	_notice_label = _centered_label(Vector2(-350, 102), 700, 13, Color(1.0, 0.9, 0.6))
	_notice_label.name = "Notice"
	_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# 왼쪽 위: 어디서 · 무엇과
	_title_label = Label.new()
	_title_label.position = Vector2(14, 10)
	_title_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_title_label.add_theme_font_size_override("font_size", 13)
	_title_label.text = encounter.title if GameState.run == null else "%s · %s" % [GameState.run.progress_text(), encounter.title]
	add_child(_title_label)

	# 오른쪽 위: 전투 시간 · [메뉴] (누르면 일시정지 + 메뉴)
	var top_right := HBoxContainer.new()
	_top_right = top_right
	top_right.add_theme_constant_override("separation", 10)
	var ai_finish: bool = OS.is_debug_build()  # AI 자동전투 (개발용 임시): 에디터 실행에서만 보임
	_pin(top_right, Control.PRESET_TOP_RIGHT, Rect2(-324, 10, 310, 40) if ai_finish else Rect2(-190, 10, 176, 40))
	add_child(top_right)
	if ai_finish:
		var ai_button: Button = _top_button("🤖 AI 자동전투", "개발용: 이 전투를 바로 끝까지 계산해 결과로 (영주 카드는 [자동] AI — 보통 사람만큼만 씀)", _ai_finish)
		ai_button.name = "AiFinishButton"
		ai_button.custom_minimum_size = Vector2(124, 36)
		top_right.add_child(ai_button)
	_time_label = Label.new()
	_time_label.name = "Time"
	_time_label.add_theme_font_size_override("font_size", 24)
	_time_label.custom_minimum_size = Vector2(80, 0)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_right.add_child(_time_label)
	_pause_button = _top_button("메뉴", "일시정지 + 메뉴 (멈춘 채 카드 예약) [Space]", _toggle_pause)
	_pause_button.name = "MenuButton"
	_pause_button.custom_minimum_size = Vector2(80, 36)
	top_right.add_child(_pause_button)

	# 오른쪽 아래: [자동] · [▶▶]
	var bottom_right := VBoxContainer.new()
	_bottom_right = bottom_right
	bottom_right.add_theme_constant_override("separation", 8)
	_pin(bottom_right, Control.PRESET_BOTTOM_RIGHT, Rect2(-140, -112, 124, 100))
	add_child(bottom_right)
	_auto_button = _top_button("[자동]", AUTO_TIP, _toggle_auto)
	_auto_button.toggle_mode = true
	_auto_button.name = "AutoButton"
	_auto_button.custom_minimum_size = Vector2(124, 44)
	bottom_right.add_child(_auto_button)
	_speed_button = _top_button("▶▶", "속도 1 → 2 → 3배 [Tab]", _toggle_speed)
	_speed_button.name = "SpeedButton"
	_speed_button.custom_minimum_size = Vector2(140, 44)
	bottom_right.add_child(_speed_button)

	# 아래 가운데: 아이템 칸 + 큰 기울어진 카드 4장 (재사용 중이면 어둡게 + 아래 남은 초)
	_card_box = HBoxContainer.new()
	_card_box.name = "Cards"
	_card_box.add_theme_constant_override("separation", 14)
	_card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pin(_card_box, Control.PRESET_CENTER_BOTTOM, Rect2(-330, -196, 660, 170))
	add_child(_card_box)
	var item_column := VBoxContainer.new()
	item_column.alignment = BoxContainer.ALIGNMENT_END
	_card_box.add_child(item_column)
	_lord_label = Label.new()
	_lord_label.name = "LordLine"
	_lord_label.add_theme_font_size_override("font_size", 11)
	_lord_label.custom_minimum_size = Vector2(110, 0)
	_lord_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_column.add_child(_lord_label)
	_item_button = Button.new()
	_item_button.name = "Item"
	_item_button.focus_mode = Control.FOCUS_NONE
	_item_button.custom_minimum_size = Vector2(110, 54)
	_item_button.clip_text = true
	_item_button.add_theme_font_size_override("font_size", 11)
	_item_button.tooltip_text = "아이템 (영주만, 아이템끼리 재사용 5초). 대상은 가장 다친 아군 [Q]"
	_item_button.pressed.connect(_use_item)
	item_column.add_child(_item_button)
	_memory_button = Button.new()  # 피의 기억 칸 (C-126): 한 전투에 한 번, [자동]은 안 씀
	_memory_button.name = "MemorySlot"
	_memory_button.focus_mode = Control.FOCUS_NONE
	_memory_button.custom_minimum_size = Vector2(110, 54)
	_memory_button.clip_text = true
	_memory_button.add_theme_font_size_override("font_size", 11)
	_memory_button.pressed.connect(_use_memory)
	item_column.add_child(_memory_button)
	_true_form_button = Button.new()  # 갈증 게이지 · 본모습 (C-128): 가득이면 [6], [자동]은 안 씀
	_true_form_button.name = "TrueForm"
	_true_form_button.focus_mode = Control.FOCUS_NONE
	_true_form_button.custom_minimum_size = Vector2(110, 40)
	_true_form_button.clip_text = true
	_true_form_button.add_theme_font_size_override("font_size", 11)
	_true_form_button.pressed.connect(_use_true_form)
	item_column.add_child(_true_form_button)
	var cards: Array[SkillData] = _logic.get_cards()
	var tilt: Array[float] = [-5.0, -1.7, 1.7, 5.0]
	for i in mini(cards.size(), 4):
		var card := CardView.new(cards[i], i + 1)
		card.name = "Card_%s" % cards[i].id
		card.pivot_offset = card.custom_minimum_size / 2.0
		card.rotation_degrees = tilt[i]
		card.card_pressed.connect(_press_card)
		card.mouse_entered.connect(func() -> void: _hover_card = card.skill)  # 순서 띠 미리보기 (C-164)
		card.mouse_exited.connect(func() -> void:
			if _hover_card == card.skill:
				_hover_card = null)
		_card_box.add_child(card)
		_cards.append(card)

	# 카드 줄 위: 차례 패널 (C-164) = 「영주 차례」 [공격 Space] [기다리기 W] + 동료 지휘 줄 (C-156, 차례 사이에도 누름).
	# 실시간 설정 · [자동]이면 지휘 줄만
	_turn_panel = TurnPanel.new()
	_pin(_turn_panel, Control.PRESET_CENTER_BOTTOM, Rect2(-320, -236, 640, 32))
	_turn_panel.add_action("attack", "공격 Space", "기본 공격: 표적 → HP가 가장 적은 적 (적을 왼쪽 클릭하면 그 적). 차례 끝 [Space · Enter]")
	_turn_panel.add_action("wait", "기다리기 W", "아무것도 안 하고 차례를 넘김: 다음 차례가 박자 절반 뒤 · 그때까지 받는 피해 −%d%% [W]" % roundi(_logic.rules.wait_damage_cut * 100))
	_turn_panel.action_pressed.connect(_on_turn_action)
	_turn_panel.action_hovered.connect(func(id: String) -> void: _hover_action = id)
	add_child(_turn_panel)
	_command_bar = CommandBar.new()
	_command_bar.setup(_logic.command_open, _logic.appoint_open)
	_command_bar.target_pressed.connect(_press_target)
	_command_bar.command_pressed.connect(_press_command)
	_command_bar.appoint_pressed.connect(_press_appoint)
	_turn_panel.attach(_command_bar)

	# 맨 위 큰 HP 바 아래: 순서 띠 (C-164, 다음 행동 8개) · 영주 차례면 화면 가장자리 살짝 어둡게
	_order_strip = OrderStrip.new()
	_pin(_order_strip, Control.PRESET_CENTER_TOP, Rect2(-330, 78, 660, 32))
	_order_strip.target_text = _logic.cast_target_text
	_order_strip.hovered.connect(_on_strip_hovered)
	add_child(_order_strip)
	_turn_shade = TurnShade.new()
	_turn_shade.name = "TurnShade"
	_turn_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_turn_shade.visible = false
	add_child(_turn_shade)
	move_child(_turn_shade, _stage.get_index() + 1)  # 무대 바로 위 (버튼 · 카드보다 아래)

	# 가운데 창: 동료 성향 · 지명 목록 · 전투 결과 (「전투 승리」 · 전리품 그림 칸 · 버튼)
	_center_panel = PanelContainer.new()
	_center_panel.name = "CenterPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.03, 0.06, 0.92)
	style.border_color = Color(1.0, 0.8, 0.4, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(14)
	_center_panel.add_theme_stylebox_override("panel", style)
	_center_panel.visible = false
	add_child(_center_panel)
	# 창 → 스크롤 → 내용. 스크롤 높이는 _layout_center()가 내용 높이와 화면 높이 중 작은 쪽으로 정함
	_center_scroll = ScrollContainer.new()
	_center_scroll.name = "CenterScroll"
	_center_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_center_panel.add_child(_center_scroll)
	var center_box := VBoxContainer.new()
	_center_box = center_box
	center_box.custom_minimum_size = Vector2(CENTER_WIDTH, 0)
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.add_theme_constant_override("separation", 8)
	_center_scroll.add_child(center_box)
	_result_head = VBoxContainer.new()
	_result_head.name = "ResultHead"
	center_box.add_child(_result_head)
	_prompt_label = Label.new()
	_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_label.custom_minimum_size = Vector2(CENTER_WIDTH, 0)  # 줄바꿈 글 칸은 너비가 정해져야 높이가 맞음
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	center_box.add_child(_prompt_label)
	_menu = HFlowContainer.new()
	_menu.add_theme_constant_override("h_separation", 6)
	_menu.add_theme_constant_override("v_separation", 6)
	center_box.add_child(_menu)

	# [메뉴] 창: 계속 · 전투 기록
	_menu_panel = PanelContainer.new()
	_menu_panel.name = "MenuPanel"
	_menu_panel.add_theme_stylebox_override("panel", style)
	_menu_panel.visible = false
	_pin(_menu_panel, Control.PRESET_TOP_RIGHT, Rect2(-420, 56, 400, 0))
	add_child(_menu_panel)
	var menu_box := VBoxContainer.new()
	menu_box.custom_minimum_size = Vector2(400, 0)
	_menu_panel.add_child(menu_box)
	var resume := Button.new()
	resume.name = "Resume"
	resume.text = "▶ 계속 [Space]"
	resume.focus_mode = Control.FOCUS_NONE
	resume.pressed.connect(_toggle_pause)
	menu_box.add_child(resume)
	var more := Button.new()  # C-207
	more.name = "OpenPauseMenu"
	more.text = "불러오기 · 도움말 · 나가기 [Esc]"
	more.focus_mode = Control.FOCUS_NONE
	more.pressed.connect(_open_menu)
	menu_box.add_child(more)
	_build_fx_settings(menu_box)
	var log_title := Label.new()
	log_title.text = "전투 기록"
	log_title.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	menu_box.add_child(log_title)
	_log = RichTextLabel.new()
	_log.custom_minimum_size = Vector2(400, 240)
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 12)
	menu_box.add_child(_log)
	_layout_stage.call_deferred()


## 위 띠 · 알림 줄 자리 (C-164): 순서 띠가 보이면 그 아래로 내림
func _layout_top(strip: bool) -> void:
	var y: float = 112.0 if strip else 80.0
	if not is_equal_approx(_banner_label.offset_top, y):
		_banner_label.offset_top = y
		_banner_label.offset_bottom = y + 20.0
		_notice_label.offset_top = y + 22.0
		_notice_label.offset_bottom = y + 42.0


## 화면 크기에 맞춰 무대 자리 (C-094 · C-096): 앞줄이 가운데 쪽, 아래 줄일수록 바깥쪽으로 비스듬히.
## 칸끼리 안 겹치게 (C-096): 줄 간격 STAGE_ROW_GAP > 캐릭터 키 92, 옆으로 STAGE_ROW_STEP씩 비켜 서서
## 위 사람 발밑 HP 바 · 이름이 아래 사람 몸 옆으로 빠짐. 뒷줄 2명은 앞줄 사이 높이 · 더 바깥쪽.
## 1152×648에서 맨 아래 줄 글자는 영주 카드 위 끝(452)을 안 넘고, 비어 있는 아이템 칸 위에 걸림.
const STAGE_FRONT_X: float = 0.382  # 앞줄 첫 칸의 발 가운데 = 무대 너비 × 이 값
const STAGE_ROW_STEP: float = 116.0  # 아래 줄로 갈 때 바깥쪽으로 비켜 서는 폭
const STAGE_ROW_GAP: float = 120.0  # 줄 간격 (캐릭터 키 92 + 발밑 HP 바 · 이름)
const STAGE_BACK_OFFSET: float = 247.0  # 뒷줄 첫 칸이 앞줄 첫 칸보다 바깥쪽인 거리
const STAGE_FRONT_TOP: float = 104.0  # 앞줄 첫 칸 위 끝 (위 알림 줄 아래)

func _layout_stage() -> void:
	if _stage == null:
		return
	var w: float = _stage.size.x
	var top: float = maxf((_stage.size.y - 648.0) / 2.0, 0.0)
	var half_w: float = SlotView.VIEW_SIZE.x / 2.0
	var front_cx: float = w * STAGE_FRONT_X
	for view in _slot_views:
		var front: bool = view.slot < 3
		var row: int = view.slot if front else view.slot - 3
		var cx: float = front_cx - row * STAGE_ROW_STEP
		var y: float = STAGE_FRONT_TOP + row * STAGE_ROW_GAP
		if not front:
			cx -= STAGE_BACK_OFFSET
			y += STAGE_ROW_GAP / 2.0
		if view.team == BattleUnit.Team.ENEMY:  # 적은 오른쪽 (좌우 거울, 앞줄이 가운데 쪽)
			cx = w - cx
		view.position = Vector2(roundf(cx - half_w), y + top)
	_layout_center.call_deferred()  # 무대 자리 · 창 내용이 다 정해진 다음 프레임에 가운데 맞춤


## 가운데 창 (전투 결과 등): 너비 고정 CENTER_WIDTH, 높이는 화면 안으로 (넘치면 스크롤), 화면 가운데
const CENTER_WIDTH: float = 540.0
const CENTER_SCREEN_MARGIN: float = 40.0  # 화면 위아래로 남길 틈

func _layout_center(again: bool = true) -> void:
	if _center_panel == null:
		return
	if again:  # 전리품 칸 · 버튼 줄(HFlow)도 너비가 정해진 뒤에야 높이가 맞음 → 자리 잡힌 다음 한 번 더 잼
		_layout_center.call_deferred(false)
	# 줄바꿈 글 칸 너비를 먼저 정해 둬야 최소 높이가 한 글자씩 줄바꿈한 값으로 커지지 않음
	_prompt_label.size = Vector2(CENTER_WIDTH, _prompt_label.size.y)
	_center_box.size = Vector2(CENTER_WIDTH, _center_box.size.y)
	var content_h: float = _center_box.get_combined_minimum_size().y
	var style: StyleBox = _center_panel.get_theme_stylebox("panel")
	var pad: Vector2 = style.get_minimum_size() if style != null else Vector2.ZERO
	var max_h: float = maxf(size.y - CENTER_SCREEN_MARGIN * 2.0 - pad.y, 80.0)
	_center_scroll.custom_minimum_size = Vector2(CENTER_WIDTH, minf(content_h, max_h))
	_center_panel.reset_size()
	var pos: Vector2 = (size - _center_panel.size) / 2.0 - Vector2(0, 40)
	pos.y = clampf(pos.y, CENTER_SCREEN_MARGIN / 2.0, maxf(size.y - _center_panel.size.y - CENTER_SCREEN_MARGIN / 2.0, CENTER_SCREEN_MARGIN / 2.0))
	_center_panel.position = pos.round()


## 앵커 기준 자리 (웹의 position: absolute; right: … 같은 것). rect.position = 앵커에서 떨어진 거리
func _pin(control: Control, preset: Control.LayoutPreset, rect: Rect2) -> void:
	control.set_anchors_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.position.x + rect.size.x
	control.offset_bottom = rect.position.y + rect.size.y


func _centered_label(at: Vector2, width: float, font_size: int, color: Color) -> Label:
	var label := Label.new()
	_pin(label, Control.PRESET_CENTER_TOP, Rect2(at.x, at.y, width, 20))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## 지금 밤 지도에서 서 있는 지대 id (배경 고르기). 없으면 ""
func _zone_id() -> String:
	if GameState.night_map == null:
		return ""
	var night: NightMapLogic = GameState.night_map
	return String(night.map.site(night.site).get("zone", ""))


## 전투 연출 설정 3개 (C-124): 화면 흔들림 · 피해 숫자 · 효과음 크기. 바꾸면 바로 저장 (user://settings.cfg)
func _build_fx_settings(box: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.name = "FxSettings"
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var shake := CheckBox.new()
	shake.name = "FxShake"
	shake.text = "화면 흔들림"
	shake.focus_mode = Control.FOCUS_NONE
	shake.button_pressed = GameState.fx_shake
	shake.toggled.connect(func(on: bool) -> void:
		GameState.fx_shake = on
		GameState.save_settings())
	row.add_child(shake)
	var numbers := CheckBox.new()
	numbers.name = "FxNumbers"
	numbers.text = "피해 숫자"
	numbers.focus_mode = Control.FOCUS_NONE
	numbers.button_pressed = GameState.fx_numbers
	numbers.toggled.connect(func(on: bool) -> void:
		GameState.fx_numbers = on
		GameState.save_settings())
	row.add_child(numbers)
	var vol_label := Label.new()
	vol_label.text = "효과음"
	row.add_child(vol_label)
	var volume := HSlider.new()
	volume.name = "FxVolume"
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = GameState.sfx_volume
	volume.custom_minimum_size = Vector2(90, 0)
	volume.focus_mode = Control.FOCUS_NONE
	volume.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = v
		GameState.save_settings())
	row.add_child(volume)
	var turn_stop := CheckBox.new()  # 영주 차례에 멈춤 (C-164): 다음 영주 차례부터
	turn_stop.name = "TurnStopSetting"
	turn_stop.text = "영주 차례에 멈춤"
	turn_stop.tooltip_text = "켜면 영주 차례마다 전투가 멈추고 카드 · 공격 · 기다리기를 고릅니다. 끄면 실시간 (기본 공격 자동 · 카드 언제든)"
	turn_stop.focus_mode = Control.FOCUS_NONE
	turn_stop.button_pressed = GameState.battle_turn_stop
	turn_stop.toggled.connect(func(on: bool) -> void:
		GameState.battle_turn_stop = on
		GameState.save_settings()
		_logic.turn_stop = on
		_refresh())
	box.add_child(turn_stop)
	var instant := CheckBox.new()  # 즉결 (C-163): 밤 지도에서 조건이 맞는 핀은 묻지 않고 바로 결과
	instant.name = "InstantSetting"
	instant.text = "약한 전투는 묻지 않고 즉결"
	instant.tooltip_text = "켜면 익숙해진 땅의 해골 없는 보통 무리는 [싸운다] / [즉결] 창 없이 바로 즉결합니다"
	instant.focus_mode = Control.FOCUS_NONE
	instant.button_pressed = GameState.instant_no_ask
	instant.toggled.connect(func(on: bool) -> void:
		GameState.instant_no_ask = on
		GameState.save_settings()
		if GameState.night_map != null:
			GameState.night_map.instant_no_ask = on)
	box.add_child(instant)
	var stalk_skip := CheckBox.new()  # 사냥 접근 건너뛰기 (C-165): 다음 전투부터
	stalk_skip.name = "StalkSkipSetting"
	stalk_skip.text = "사냥 접근 건너뛰기"
	stalk_skip.tooltip_text = "켜면 싸움 전 그림자 차례 (다가가기 · 숨기 · 몰래 물기) 없이 바로 싸웁니다. 보통 무리 = 먼저 공격, 정예가 섞이면 기습당함"
	stalk_skip.focus_mode = Control.FOCUS_NONE
	stalk_skip.button_pressed = GameState.stalk_skip
	stalk_skip.toggled.connect(func(on: bool) -> void:
		GameState.stalk_skip = on
		GameState.save_settings())
	box.add_child(stalk_skip)


## 일시정지 메뉴에서 바꾼 값을 전투 [메뉴] 칸에도 (C-207)
func _sync_settings() -> void:
	var values: Dictionary = {"FxShake": GameState.fx_shake, "FxNumbers": GameState.fx_numbers, "TurnStopSetting": GameState.battle_turn_stop, "InstantSetting": GameState.instant_no_ask, "StalkSkipSetting": GameState.stalk_skip}
	for id: String in values:
		(_menu_panel.find_child(id, true, false) as CheckBox).set_pressed_no_signal(values[id])
	(_menu_panel.find_child("FxVolume", true, false) as HSlider).set_value_no_signal(GameState.sfx_volume)


func _top_button(text: String, tooltip: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(54, 0)
	button.pressed.connect(on_press)
	return button


# ── 카드 · 큰 HP 바 (코드로 그리는 작은 컨트롤) ──────────

## 영주 스킬 카드 하나 (C-094): 크게 · 살짝 기울게. 가운데 스킬 그림 (그림이 없으면 핏빛 문양 + 첫 글자),
## 재사용 중이면 어둡게 + 카드 아래 큰 숫자 「6.2s」, HP 비용 · 예약은 모서리
class CardView extends Control:
	signal card_pressed(skill: SkillData)

	var skill: SkillData
	var key: int
	var block: String = ""
	var ready_ratio: float = 1.0
	## 남은 재사용 초 (0 = 쓸 수 있음)
	var wait_left: float = 0.0
	var hp_cost: int = 0
	var reserved: bool = false
	var aiming: bool = false
	## 영주 차례 멈춤 (C-164): 남은 재사용을 영주 차례 수로 (0 = 안 보임)
	var turns_left: int = 0

	func _init(p_skill: SkillData, p_key: int) -> void:
		skill = p_skill
		key = p_key
		custom_minimum_size = Vector2(112, 148)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "%s\n무게 %d · 재사용 %s초%s\n%s" % [skill.display_name, skill.weight, BattleLogic._sec(skill.cooldown_sec),
			" · 최대 HP %d%%" % skill.cost if skill.cost_type == BattleTypes.Cost.HP_PCT else "", skill.description]

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			card_pressed.emit(skill)
			accept_event()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var usable: bool = block == ""
		draw_rect(rect, Color(0.3, 0.07, 0.1))
		draw_rect(rect.grow(-5), Color(0.14, 0.05, 0.08))
		var font: Font = get_theme_default_font()
		var art := Rect2(10, 28, size.x - 20, size.y - 70)
		draw_rect(art, Color(0.42, 0.08, 0.13))
		var c: Vector2 = art.get_center()
		for i in 6:  # 핏빛 문양
			var a: float = i * TAU / 6.0
			draw_line(c, c + Vector2(cos(a), sin(a)) * 30.0, Color(0.85, 0.25, 0.3, 0.6), 2.0)
		draw_circle(c, 18.0, Color(0.6, 0.1, 0.15))
		var glyph: String = skill.display_name.substr(0, 1)
		var gw: float = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, c + Vector2(-gw / 2.0, 9), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.85, 0.8))
		draw_string(font, Vector2(8, 20), "%d" % key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.6))
		draw_string(font, Vector2(22, 20), skill.display_name, HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 13, Color.WHITE)
		if hp_cost > 0:
			draw_string(font, Vector2(8, size.y - 10), "HP %d" % hp_cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.6, 0.6))
		if reserved:
			draw_string(font, Vector2(size.x - 36, size.y - 10), "예약", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.85, 0.3))
		if usable:
			draw_rect(rect.grow(-1), Color(1.0, 0.5, 0.45), false, 2.0)  # 빛남
		elif block == BattleLogic.NOT_YOUR_TURN:
			draw_rect(rect, Color(0, 0, 0, 0.35))  # 영주 차례 사이 (C-164): 글 없이 살짝 어둡게
		else:
			draw_rect(rect, Color(0, 0, 0, 0.55))  # 어둡게
			draw_rect(Rect2(0, size.y * (1.0 - ready_ratio), 4, size.y * ready_ratio), Color(1.0, 0.4, 0.4))
			if block != "" and wait_left <= 0.0:
				draw_string(font, Vector2(8, size.y / 2.0 + 30), block, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 11, Color(1.0, 0.7, 0.7))
		if aiming:
			draw_rect(rect.grow(-3), Color(1.0, 0.85, 0.2), false, 3.0)
		if wait_left > 0.0:  # 카드 아래 큰 숫자 (영주 차례 멈춤이면 「N차례」도, C-164)
			var text: String = "%.1fs" % wait_left + (" · %d차례" % turns_left if turns_left > 0 else "")
			var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string_outline(font, Vector2((size.x - w) / 2.0, size.y + 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 4, Color.BLACK)
			draw_string(font, Vector2((size.x - w) / 2.0, size.y + 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)


## 맨 위 가운데 큰 HP 바 (C-094): 적 이름 · 막대 · 「1,020 / 1,500」 · 아래 약화 마름모 (이름). 보스전 = 보스, 일반 = 지금 공격당하는 적
class BossBar extends Control:
	var unit: BattleUnit = null
	## 보이는 비율 (대상이 바뀌거나 줄면 0.2초쯤 따라감)
	var shown: float = 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## 1500 → "1,500"
	static func comma(n: int) -> String:
		var text: String = str(absi(n))
		var out: String = ""
		while text.length() > 3:
			out = "," + text.substr(text.length() - 3) + out
			text = text.substr(0, text.length() - 3)
		return ("-" if n < 0 else "") + text + out

	func _draw() -> void:
		if unit == null:
			return
		var font: Font = get_theme_default_font()
		var boss: bool = unit.data.tier == BattleTypes.Tier.BOSS
		var title: String = unit.get_display_name() + (" · 보스" if boss else (" · 정예" if unit.data.tier == BattleTypes.Tier.ELITE else ""))
		var tw: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(font, Vector2((size.x - tw) / 2.0, 16), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
		draw_string(font, Vector2((size.x - tw) / 2.0, 16), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.6) if boss else Color.WHITE)
		var bar := Rect2(0, 22, size.x, 18)
		draw_rect(bar.grow(2), Color(0, 0, 0, 0.75))
		draw_rect(bar, Color(0.2, 0.05, 0.06))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(shown, 0.0, 1.0), bar.size.y)), Color(0.85, 0.12, 0.15))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(unit.hp_ratio(), 0.0, 1.0), bar.size.y)), Color(0.75, 0.1, 0.12) if shown > unit.hp_ratio() else Color(0, 0, 0, 0))
		var numbers: String = "%s / %s" % [comma(maxi(unit.hp, 0)), comma(unit.data.max_hp)]
		var nw: float = font.get_string_size(numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(font, Vector2((size.x - nw) / 2.0, 36), numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color.BLACK)
		draw_string(font, Vector2((size.x - nw) / 2.0, 36), numbers, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		var x: float = size.x / 2.0
		var names: PackedStringArray = []
		for status: BattleTypes.Status in unit.statuses:
			if BattleTypes.ICON_STATUSES.has(status) and not status in [BattleTypes.Status.ATK_UP, BattleTypes.Status.DEF_UP, BattleTypes.Status.TAUNT]:
				names.append(BattleTypes.STATUS_NAMES[status])
		var total: float = 0.0
		for n in names:
			total += font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 22.0
		x -= total / 2.0
		for n in names:
			var p := Vector2(x + 6, 54)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), Color(0.9, 0.2, 0.2))
			draw_string(font, Vector2(x + 15, 58), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.75, 0.7))
			x += font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 22.0


## 영주 차례 (C-164): 화면 가장자리를 살짝 어둡게 (멈춤 표시). 마우스는 안 받음
class TurnShade extends Control:
	const EDGE: float = 70.0
	const STEPS: int = 7

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in STEPS:
			var inset: float = EDGE * i / STEPS
			var r := Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0)
			draw_rect(r, Color(0, 0, 0, 0.07), false, EDGE / STEPS)
