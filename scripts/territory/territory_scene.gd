extends Control
## 영지 설계 화면 (screens.md ⑧, territory.md). 새벽: 개간·건설·동료 배치 → 낮 시작 → 집사 보고 → 해 질 녘 출발.
## 규칙은 TerritoryLogic(런이 들고 있음)에 맡기고, 여기서는 그리기·입력만. 마우스 중심 (controls.md 3장).
## 지도가 창 전체 (카메라: 휠 확대 · 오른쪽/휠 드래그·WASD 이동 · Home 전체), 나머지 UI는 지도 위에 떠 있는 창 (C-006).
## 지도는 네모 칸 3/4 시점 (C-008): 바닥은 정사각형, 건물·나무는 앞면이 위로 솟고 아래 줄일수록 앞.
## 칸 클릭 = 건물 선택 / 짓기 / 개간.

const MENU_SCENE: String = "res://scenes/ui/title.tscn"
## 접힌 창 기억 (할 일 · 사건 기록 · 일자리 목록). 이 컴퓨터에만
const PREFS_PATH: String = "user://territory_ui.cfg"

const GROUND_COLORS: Dictionary = {
	".": Color("3f9a48"),
	"H": Color(0.2, 0.35, 0.15),
	"M": Color(0.18, 0.14, 0.2),
	"F": Color(0.08, 0.2, 0.1),
	"R": Color(0.35, 0.34, 0.36),
	"C": Color(0.35, 0.18, 0.4),
	"X": Color(0.22, 0.2, 0.18),
	"W": Color(0.2, 0.36, 0.7),
	"=": Color(0.6, 0.45, 0.25),
	"I": Color(0.35, 0.5, 0.75),
}

enum Mode { SELECT, BUILD, CLEAR, GATHER, DEMOLISH, ROAD, MOVE }

var _run: RunState
var _t: TerritoryLogic
var _mode: Mode = Mode.SELECT
## 오른쪽 클릭으로 지운 도로 칸 수 (저장 안 함, 1일 꼭 따라가기 「길 지우기」가 단계 시작 때 값과 비교, C-131)
var roads_erased: int = 0
## 서장 (C-139): 조건을 보는 간격 · 세바스 한 줄을 띄운 마지막 단계
var _opening_wait: float = 0.0
var _bell := GateBell.new()  # 갈림길 면접 종 (C-220)
var _opening_said: String = ""
var _build_id: String = ""
var _move_uid: int = 0  # 옮기는 건물 (C-072, Mode.MOVE)
var _selected_uid: int = 0
## 방금 완공된 일하는 건물 (screens.md ⑧-1): 그 건물을 눌러 창을 열면 빈 칸 「+」가 칸이 다 찰 때까지 깜빡임 (창은 저절로 안 열림, C-246)
var _flash_uid: int = 0
var _hover: Vector2i = Vector2i(-1, -1)
## 벌목 · 채석 도구 (C-021 ④): 주문할 땅 "F" 숲 · "R" 바위, 왼쪽 드래그를 시작한 칸 (안 누르는 중이면 -1)
var _box_from: Vector2i = Vector2i(-1, -1)

## 팀버본식 HUD (screens.md ⑧-1): 네 구석 + 자원 바 + 도구 바
var _hud: TerritoryHud
## 대분류 탭 · 왼쪽 패널 · 「지금 가장 급한 일」 (C-028)
var _tabs: TerritoryTabs
## 세바스의 안내 (C-027 · C-061): 1일 꼭 따라가기 · 영지의 처음 하는 일을 살핌 (화면 맨 위 층)
var _guide: TerritoryGuide
var _grid: GridView
var _side: VBoxContainer
## 아래 도구 바 (도구 · 건물 묶음 · 관리)
var _bar: HBoxContainer
## 왼쪽 위 「영주」 탭 · 인벤토리 · 칙령 · 상태창 · 동료 (C-092)
var _lord_menu: LordMenu
## 낮 시계 (분, 06:00 = 360 → 18:00 = 1080). 실제 1초 = 1.5분 (rules.minutes_per_second, day-cycle.md 0장). 18:00이면 집사 보고
## 한 시간마다 _t.work_hour() (생산·공사·수면 1/12씩, R-09). 영지에 다시 들어오면 이미 지난 시간부터
var _minute: float = TerritoryHud.DAY_START
## 0 일시정지 · 1 1배 · 2 2배
var _speed: int = 1
## C-027: 2배속을 한 번이라도 눌렀나 (1일 09:00 안내) · 「지붕」 카드를 띄운 영지민 id
var _speed_used: bool = false
## 하늘빛 (낮 → 해 질 녘 → 밤): 지도 층에만 입히는 색. 시계 따라 목표 색이 바뀌고, 화면 색은 천천히 따라감
const DAYLIGHT: Array = [[360, Color(0.72, 0.76, 0.95)], [450, Color.WHITE], [960, Color.WHITE], [1020, Color(1.0, 0.9, 0.76)],
	[1080, Color(0.92, 0.66, 0.58)], [1140, Color(0.5, 0.5, 0.74)], [1260, Color(0.32, 0.34, 0.58)], [1560, Color(0.3, 0.32, 0.56)],
	[1710, Color(0.32, 0.34, 0.58)], [1800, Color(0.72, 0.76, 0.95)]]
## 하루가 끝난 뒤 (18:00 보고) 이어서 어두워지는 시각: 19:00 땅거미까지 실제 초당 이만큼 (분)
const DUSK_AFTER_DAY: int = 1140
const DUSK_MINUTES_PER_SEC: float = 12.0
var _sky_minute: float = -1.0  # -1 = 아직 안 그림 (화면을 열자마자 그 시각 색으로)
var _audit_pinned: bool = false
## 새 게임 오프닝 컷씬 · 그 뒤 글 장면 (C-075). 떠 있는 동안 시계 멈춤 (OpeningCutscene 또는 StoryScene)
var _cutscene: Control
var _grade_shown: bool = false
## 새 게임 세바스 대화창 (2026-12-09, 떠 있는 동안 시계 멈춤) · 대사
var _talk: SebasDialog
## 상점 화면 (C-086, 열려 있는 동안 시계 멈춤) · 상인 방문을 물은 날
var _shop_screen: ShopScreen
## 창고 창 (C-140)
var _storage_screen: StorageWindow
var _vault_screen: VaultWindow
## 지하실 지도 (C-154): 영지 지도 대신 보이는 뷰 · 지금 지하실에 있나 · 연구 창 · 무너진 벽 작은 창 · [영지로]
var _cellar: CellarView
var _in_cellar: bool = false
var _research_screen: ResearchWindow
## 대장간 창 (C-278)
var _smithy_screen: SmithyScreen
var _wall_box: PanelContainer
var _cellar_exit: Button
## 지도 위 연출 「관과 책상」 (C-154)
var _map_scene: MapCutscene
## 승급 연출 중 땅 모습 (C-210): {from: 앞 단계, t: 숲이 물러난 정도 0~1, cross: 이정표가 선 정도 0~1}. 비면 지금 땅 그대로
var _land_fx: Dictionary = {}
## 밤 출정 연출 (C-210, 떠 있는 동안 시계 멈춤)
var _departure: DepartureFx
## 일지 창 · 낮 퀘스트 보상 창 (C-141)
var _journal: JournalWindow
var _quest_reward: QuestRewardWindow
## 낮에 보는 밤의 땅 지도 (C-222)
var _day_map: DayMapWindow
## 할 일 상자 머리의 「일지」 버튼 (새 서브 = 점)
var _journal_button: Button
## 오프닝 대화창 (C-150: 한두 마디 + 안내 받을지. 감찰 이야기는 첫 면접 뒤 SEBAS_LEDGER로). 줄 앞 {표정} = 도트 초상 표정 (SebasDialog)
const SEBAS_OPENING: Array[String] = [
	"{smile} 짐 풀 곳은 정했습니다. 오늘은 지붕 · 나무 · 밥, 그리고 해가 지면 아가씨 식사입니다.",
	"안내를 받으시겠습니까? (메뉴 ≡ 에서 언제든 끄고 켤 수 있습니다)",
]
## 「장부에 오르기」 (C-136 · C-150): 1일 첫 면접 창이 닫힌 바로 뒤, [혼자 하기]도 나옴 (이야기라서). 끝 줄은 편지를 누가 가져가나
const SEBAS_LEDGER: Array[String] = [
	"{stern} 굴뚝 연기는 숨길 수 없습니다. 남작령 순찰이 사나흘이면 봅니다. 장부에 없는 마을은 수색 대상이고, 장부에 있는 마을은 세금 대상이지요. 저는 세금 쪽이 낫다고 봅니다.",
	"[미라벨] {angry} …제국에 돈을 내라고? 나를 불태운 그 제국에?",
	"{sigh} 복수도 장부에 오른 다음에 하시는 겁니다. 에버른 가 증서와 개간 신청서를 케일 성읍 감찰청에 보내겠습니다. 법대로라면 7일 해 질 녘에 감찰관이 옵니다.",
	"{smile} 그때까지 아가씨는 이 마을의 마을 주인이십니다. 영주라는 말은 법이 7일에 따라올 겁니다.",
]
const LEDGER_HANS: String = "마침 저 한스라는 자가 성읍 길을 안답니다. 편지는 저자에게 맡기지요."
const LEDGER_SELF: String = "받은 사람이 없으니 편지는 제가 다녀오지요."
## 서장 1일 18:00 첫 식사 (C-150): 남은 피 · 며칠 치
const FIRST_MEAL_LINE: String = "첫 식사를 드셨습니다. 남은 피는 %d, %s 치입니다. 그 뒤로는 굶으시는 겁니다."
const DAY_WORDS: Array[String] = ["", "하루", "이틀", "사흘", "나흘", "닷새"]
## 영지민 혼잣말 말풍선 (2026-12-09): 떠 있는 말 [{pid, text, left (초)}] · 다음 말까지 남은 초. 화면에 동시에 CHATTER_MAX개, 한 마디 CHATTER_SECONDS초
const CHATTER_MAX: int = 2
const CHATTER_SECONDS: float = 4.0
## 건물을 옮겼을 때 「!?」 (C-188)
const STARTLED_SECONDS: float = 1.5
const CHATTER_GAP: float = 3.0
var chatter_on: bool = true
var _chatter: ChatterLogic
var _bubbles: Array[Dictionary] = []
## 다 치운 칸 머리 위 「+나무 2」 (C-153): [{cell, text, left (초)}]. PeopleLayer가 떠오르며 흐려지게 그림
var _pops: Array[Dictionary] = []
const POP_SECONDS: float = 1.6
var _chatter_wait: float = CHATTER_GAP
var _chatter_rng := RandomNumberGenerator.new()
## ④ 사건 기록 (오늘): "09:40 …"
var _events: Array[String] = []
## 포탈 확인 창 (screens.md ⑱) · 포탈 「예」로 낮을 빨리 감았나 (18:00 순서 다음 바로 사냥 맵, C-068)
var _portal_box: PanelContainer
var _portal_after_report: bool = false
## C-068: 새벽까지 빨리 감는 중 · 광장 축제 연출 (떠 있는 동안 시계 멈춤) · 22:00 「쉬시겠습니까?」 안내를 봤나
var _to_dawn: bool = false
## 새 이야기 서장: 낮 할 일을 다 하고 18:00을 기다릴 때 [해 질 녘까지 ▶▶]로 감는 중 (18:00 · 창이 뜨면 멈춤). 저장 안 함
var _to_dusk: bool = false
## 나갈 시간 표시 (C-253): 18:00 순서 (식사 → 감찰 → 축제)가 도는 중 · 횃불 화르륵 시작 (_people._time 기준) · 지금 보이는지. 저장 안 함
var _dusk_busy: bool = false
var _gate_flare_at: float = -10.0
var _sign_lit: bool = false
## 갈림길 이정표 자리 (갈림길 칸 기준 · 칸 수, C-247 · C-253)
const SIGN_POS := Vector2(-1.8, -0.6)
const SIGN_CELLS := Vector2(2.5, 1.4)
## 영지를 떠나는 중 (다음 프레임에 화면이 바뀜): 그동안 시계 · 저녁 순서를 멈춤
var _leaving: bool = false
## 출정 연출로 걸어 나가는 파티 id (C-279): 영지 쪽 그림을 안 그림. 연출 뒤 장면이 바뀌므로 비우지 않음
var _leaving_ids: PackedStringArray = []
var _fx: FestivalFx
## 새벽까지 넘길 때 배속 (게임 분 / 실제 초 · 배속 1 기준)
const DAWN_SKIP_SPEED: float = 120.0
var _prompt: Label
var _report_box: VBoxContainer
## 오른쪽 위: 세바스의 할 일 (0~4일) + 집사 지침 (day-play.md 9-2, day-events.md 1장)
var _todo_box: VBoxContainer
var _day_done: bool = false
## 성을 골랐나 (성 패널)
var _castle_selected: bool = false
## 영주 집 창의 탭 (C-336): "house" 영주 집 · "quests" 의뢰 (게시판이 붙은 뒤에만 보임)
var _castle_tab: String = "house"
## 고른 폐허 id (폐허 패널, day-play.md 9-1)
var _selected_ruin: String = ""
## 오른쪽 창: "" 없음 / "residents" 사람 큰 창 (가운데, 영지민 · 동료 · 관리인 탭, C-107 · C-238) / "resident:<id>" 영지민 상태창 / "hunter:<id>" 동료 상태창 (C-249) / "sup:<id>" 관리인 상태창 (C-276)
## / "ghoul:<id>" 구울 / "prison" 지하 감옥 / "oath" 피의 서약 (screens.md ⑮)
var _side_view: String = ""
## 영지민 관리창 (C-107): _side_view == "residents"일 때 보임. 거르기는 아래 _resident_filter
var _manager: ResidentManager
## 영지민 상태창 탭 (work 일 · 집 · mood 기분 · people 사람, 2026-12-09)
var _resident_tab: String = "work"
## 동료 상태창 (C-249)에서 마지막에 본 탭: work · skill · story (영지민 탭과 따로)
var _hunter_tab: String = "work"
## 예전 영지민 패널 (3줄 · 일 현황): 영지민 명단 맨 위에 붙였다 뗐다 함 (창을 다시 그려도 안 버림)
var _people_box: Control
## Tab 저장소 오버레이 (C-042): 토글 모드에서 켜져 있나
var _storage_on: bool = false


## 저장소 현황 오버레이를 그리나: 기본은 Tab을 누르는 동안, ≡ 설정 「토글」이면 한 번 눌러 켜고 끔
func storage_overlay_on() -> bool:
	if is_instance_valid(_shop_screen) or is_instance_valid(_smithy_screen):  # 상점 · 대장간 창에선 Tab = 탭 넘기기 (C-086 · C-278)
		return false
	return _storage_on if bool(_pref("storage_toggle", false)) else Input.is_action_pressed("storage_overlay")


func _exit_tree() -> void:
	if get_window().size_changed.is_connected(_apply_ui_scale):
		get_window().size_changed.disconnect(_apply_ui_scale)
	UiScale.reset(get_window())  # 전투 · 밤 지도는 원래 배율 (C-182)
	if _people_box != null and _people_box.get_parent() == null:
		_people_box.free()  # 명단이 닫혀 있으면 트리 밖에 있음
var _resident_filter: String = ""
## 피의 서약 창: 후보 전부 보기 (직접 고르기)
var _oath_all: bool = false
## 지도 위 영지민 동그라미 (걷기·클릭)
var _people: PeopleLayer
var _last_result: String = ""
## 지도 위에 떠 있는 UI 층 (C-006): 빈 곳은 클릭이 지도로 지나감
var _ui_root: Control
## ⑦ 선택 창 (고른 것이 있을 때만) · ⑧ 할 일 창 (접기) · ⑨ 경고 묶음 · 안내 말풍선 · 보고 창 배경
var _select_panel: PanelContainer
var _select_style_dark: int = -1  # 선택 창에 건 모양: 0 밝은 종이 · 1 지하실 (C-216)
## 건물 창 맨 아래 고정 버튼 줄 (C-181)
var _select_foot: HBoxContainer
## 선택 창 ✕ 줄 (건물 창은 머리 줄에 ✕가 있어 숨김, C-181)
var _select_close: Button
## 칸 「+」 목록 (C-065): 건물 창 옆
var _picker: SeatPicker
var _select_scroll: ScrollContainer
## 가운데 줄 (위 HUD와 아래 도구 바 사이): 선택 창 높이 한도
var _middle: HBoxContainer
var _todo_panel: PanelContainer
var _todo_toggle: Button
var _todo_badge: Label
var _warn_box: VBoxContainer
## 경고마다 다음에 갈 대상 차례 (같은 경고를 다시 누르면 다음 대상)
var _warn_index: Dictionary = {}
var _prompt_panel: PanelContainer
var _prompt_last: String = ""
var _prompt_time: float = 0.0
var _report_panel: PanelContainer
var _prefs: ConfigFile = ConfigFile.new()
## 툴팁 (C-011, screens.md ⑧-1): 마우스를 0.4초 올리면 뜸. 짓기 목록 카드 · 도로 · 인벤토리 · 지도 위 사람 (지도 위 건물 · 영주 집은 안 뜸, C-243)
const TIP_DELAY: float = 0.4
var _tip: PanelContainer
var _tip_label: RichTextLabel
var _tip_key: String = ""
var _tip_wait: float = 0.0
var _tip_shown: float = 0.0
## UI 쪽(짓기 목록 등)에서 올린 것: 컨트롤 · 키 · 글 만드는 함수
var _tip_ui: Dictionary = {}

## 영주 걷기 (C-017): 로직 칸(_t.lord_cell)은 다음 칸에 닿는 순간 바뀌고, 그 사이는 그림만 미끄러짐 (필드 C-012와 같음)
var _lord_dir: Vector2i = Vector2i.ZERO
var _lord_t: float = 0.0
var _lord_path: Array[Vector2i] = []
## 그리는 자리 (칸 가운데, 소수)
var _lord_draw: Vector2 = Vector2.ZERO
var _lord_step_seconds: float = 0.18
## 가장자리·드래그로 다른 데를 보는 중 (영주가 움직이면 다시 따라감)
var _look_free: bool = false
var _sun_minute: int = -1
var _lord_burning: bool = false
var _battle_box: PanelContainer
var _sun_edge: Control
var _game_over: bool = false
## 포탈 창 틀에 지금 뜬 것: "portal"(Enter = 예) · "modal"(동료 고르기 · 게임 오버)
var _modal_kind: String = ""
## 마녀 창 (C-018, 영지 보라 늪)
var _witch: WitchPanel
## 갈림길 면접 · 의심 사건 · 감찰 창 (C-020)
var _first_ui: FirstDaysUi
var _ledger_ui: LedgerUi  # 결산 창 · 태업 · 세율 · 구인 공고 (C-186)


## 창 크기에 맞춰 UI 배율 (C-182, UiScale)
func _apply_ui_scale() -> void:
	UiScale.apply(get_window())


func _ready() -> void:
	_run = GameState.run
	if _run == null or _run.territory == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	_t = _run.territory
	_apply_ui_scale()  # 큰 창에선 UI를 줄임 (C-182): UI를 만들기 전에
	get_window().size_changed.connect(_apply_ui_scale)
	_minute = TerritoryHud.DAY_START + _t.minute
	_t.day = _run.territory_day()
	_t.gate.offers = {}  # 동료는 면접으로 안 옴 (C-099: 감독 ★4는 밤 기한 구출)
	_run.sync_companions_to_territory()
	_view_back = _saved_view()
	if not _view_back.is_empty():  # 끝낸 화면 그대로 (C-242): 시계 (소수까지, 걷던 사람이 칸 사이 같은 자리에) · 배속
		_minute = clampf(float(_view_back.get("minute", _minute)), _minute, _minute + 0.999)
		_speed = clampi(int(_view_back.get("speed", 1)), 0, 3)
	if not _run.prologue:
		_t.shop.restock()  # 상점 아침 물건 (장날이면 금색 칸, C-086)
	_t.book.assign_homes()
	_t.book.assign_jobs()
	_lord_draw = Vector2(_t.lord_at()) + Vector2(0.5, 0.5)
	_build_ui()
	_first_ui = FirstDaysUi.new(self, _t)
	_ledger_ui = LedgerUi.new(self, _t)
	_lord_step_seconds = (load("res://data/field/rules.tres") as FieldRules).player_step_seconds * 0.5  # C-178: 영지 칸이 2배로 잘아져 한 칸 걸음도 절반
	_lord_step_now = _lord_step_seconds
	_sun_minute = _t.minute
	_grade_shown = _t.minute > 0  # 낮에 불러오면 (C-207) 아침 감찰 등급 창을 또 안 띄움
	_log("%d일 아침이 밝았다." % _t.day if _t.minute == 0 else "%d일 %02d:%02d부터 이어집니다." % [_t.day, int(_minute) / 60 % 24, int(_minute) % 60])
	# C-019: 낮 영주 걷기 꺼 둠 (장막탑 안내도)
	#if _run.prologue:
	#	_log("(임시) 세바스: 낮에 나가실 거면 장막부터 세우시죠. 첫 검은 장막탑은 제가 사 두었습니다. (특수 → 검은 장막탑, 무료)")
	for line in _t.start_day():  # 06:00 정리 (새벽 사건·일자리·아침 자원). 낮 도중 다시 들어오면 이미 했으니 빈 배열
		_log(line)
	_refresh()
	if _run.prologue and _run.quiet_day == 1 and _t.minute == 0 and _t.only_start_village() and _t.gate.gate_day != _t.day and not _run.field_flags.has(TestPreset.NO_CUTSCENES):
		_play_opening()
	elif _run.dawn_pending:
		_start_dawn()
	elif _t.wages.pending:  # 결산 창을 닫기 전에 저장한 판 · 테스트 영지 (C-186)
		_after_dawn()
	else:
		_t.gate.open_today()  # 갈림길에 온 사람이 있으면 종이 울림 (C-220)


# ── 낮 시계 (screens.md ⑧-1 ③, controls.md 1-1) ─────

## 영지민 혼잣말: 시계가 갈 때만 CHATTER_GAP초마다 한 명 (떠 있는 말이 CHATTER_MAX개 아래일 때). 말풍선은 PeopleLayer가 그림
func _update_chatter(delta: float) -> void:
	for pop: Dictionary in _t.take_clear_pops():
		_pops.append({"cell": pop.cell, "text": pop.text, "left": POP_SECONDS})
	for pop in _pops:
		pop.left -= delta
	_pops = _pops.filter(func(pop: Dictionary) -> bool: return pop.left > 0.0)
	for b in _bubbles:
		b.left -= delta
	_bubbles = _bubbles.filter(func(b: Dictionary) -> bool: return b.left > 0.0 and (b.has("key") or not _t.book.by_id(int(b.pid)).is_empty()))
	var asleep: bool = _t.minute >= _t.work_end() and not _t.life.evening()  # 근무가 끝나 모두 잠 (C-068)
	var running: bool = chatter_on and not _day_done and not asleep and not _to_dawn and not _to_dusk and _speed > 0 and not _report_box.visible and not is_instance_valid(_cutscene) and not is_instance_valid(_talk) and not is_instance_valid(_fx) and not _modal_up() and not _guide.holds_clock()
	if not running:
		_t.book.shout_queue.clear()  # 빨리 감기 · 창이 떠 있는 동안 스스로 앉은 말은 버림
		return
	while not _t.book.shout_queue.is_empty():  # 자발적 일손 (C-160): 머리 위 「제가 해 볼게요!」
		var pid: int = _t.book.shout_queue.pop_front()
		_bubbles = _bubbles.filter(func(b: Dictionary) -> bool: return int(b.pid) != pid)
		_bubbles.append({"pid": pid, "text": _t.rules.volunteer_line, "left": CHATTER_SECONDS})
	_chatter_wait -= delta
	if _chatter_wait > 0.0 or _bubbles.size() >= CHATTER_MAX:
		return
	_chatter_wait = CHATTER_GAP
	if _chatter_rng.randf() < 0.35:  # 낮 사건에 낀 사람의 말 (C-309)
		var scene_said: Dictionary = _t.day_scenes.say()
		if not scene_said.is_empty() and not _bubbles.any(func(b: Dictionary) -> bool: return String(b.get("key", "p:%d" % int(b.pid))) == String(scene_said.key)):
			_bubbles.append({"pid": -1, "key": scene_said.key, "text": scene_said.text, "left": CHATTER_SECONDS})
			return
	if _chatter == null or _chatter._t.get_ref() != _t:
		_chatter = ChatterLogic.new(_t)
	var said: Dictionary = _chatter.pick(_chatter_rng, _bubbles.map(func(b: Dictionary) -> int: return int(b.pid)))
	if not said.is_empty():
		_bubbles.append({"pid": said.pid, "text": said.text, "left": CHATTER_SECONDS})


func _process(delta: float) -> void:
	if _hud == null:
		return
	_todo_panel.visible = not _select_panel.visible and not _in_cellar  # 오른쪽 줄: 선택 창이 뜨면 할 일은 잠깐 숨김 (닫으면 다시) · 지하실엔 없음 (C-154)
	if _in_cellar and _cellar.selected == "jail" and _side_view != "prison":  # 감옥 창을 닫으면 외곽선도
		_cellar.selected = ""
	# 멈추는 때: 일시정지, 새벽 소식·알현·오프닝·집사 보고 창이 떠 있는 동안 (day-cycle.md 0장)

	# 넘침 (C-059 1장): 한꺼번에 들어온 것이 상한을 넘으면 「넘친 물건」 창 — 포탈 창 틀이라 떠 있는 동안 시계가 멈춤
	if _t.logistics.overflowing() and not _storage_soon() and not _modal_up() and not _report_box.visible and not is_instance_valid(_cutscene) and not is_instance_valid(_talk) and not is_instance_valid(_map_scene):
		GameState.first("first_overflow", "Discard", _show_overflow)  # 처음이면 세바스 먼저 (C-061)
	_opening_wait -= delta
	if _opening_wait <= 0.0:  # 서장 (C-139): 0.5초마다 지금 단계 조건
		_opening_wait = 0.5
		_opening_check()
		_main_check()  # 새 이야기의 장 제목 · 세바스 한 줄 (C-321)
		_unlock_check()  # 열림 사슬 (C-148)
		_cellar_check()  # 지하실이 열릴 때 (C-154)
	if _unlock_bubble_left > 0.0:
		_unlock_bubble_left -= delta
		_unlock_bubble.visible = _unlock_bubble_left > 0.0
	_check_baron_envoy()  # C-136: 4일 남작의 사자 (상인보다 먼저)
	_check_merchant()
	_check_wanderers()
	_check_bell()
	_bell.tick(delta, _grid)
	if not RunState.named_only() and not _run.hunter_waiting.is_empty() and not ConfirmBox.is_open() and not _modal_up() and not _report_box.visible and not is_instance_valid(_cutscene) and not is_instance_valid(_talk) and not is_instance_valid(_map_scene):
		_ask_dismiss()  # 침대가 차서 기다리는 새 동료 (C-121): 「누구를 내보낼까요?」
	if _to_dusk and not can_skip_to_dusk():  # 18:00이 됐거나 창 · 안내가 뜸 (낮 사건 · 넘침 …): 감기를 멈춤. 버튼은 다시 누를 수 있음
		_to_dusk = false
		_refresh()
	if not _day_done and not _leaving and not _report_box.visible and not is_instance_valid(_cutscene) and not is_instance_valid(_talk) and not is_instance_valid(_fx) and not _modal_up() and not is_instance_valid(_shop_screen) and not _windows_up() and not _witch.visible and _speed > 0 and not _guide.holds_clock():
		_minute += delta * _t.rules.minutes_per_second * _speed * (DAWN_SKIP_SPEED if _to_dawn or _to_dusk else 1.0)  # 낮 1초 = 1.5분 (C-118)
		_run_hours()
		_first_day_moments()
		_check_reasons()  # 기침 · 방어 권유 · 유품 (C-138)
		if not _report_box.visible and _t.audit.refugee_due(_t.day) and _t.minute >= _t.rules.wanderers_minute:  # 5일 피난민 행렬 (C-137)
			_first_ui.show_refugees()
		if not _report_box.visible:  # 낮 의심 사건 (C-020 ⑧) — 창이 뜨면 시계가 멈춤
			var due: Dictionary = _t.secret.due_event()
			if not due.is_empty():
				_first_ui.show_secret_event(due)
			if not _report_box.visible and not _windows_up():  # 의심 구간 사건 (C-162): 의심 사건과 같은 하루 자리
				var band_due: Dictionary = _t.band_events.due()
				if not band_due.is_empty():
					_first_ui.show_band_event(band_due)
		if not _report_box.visible:  # 저울 사건 (C-159) — 의심 사건과 겹치면 그다음에
			var scale_due: Dictionary = _t.scale_events.due()
			if not scale_due.is_empty():
				_first_ui.show_scale_event(scale_due)
		if not _report_box.visible and _t.wages.strike_due():  # 07:00 태업 (C-186)
			_ledger_ui.show_strike()
		if _run.manual_bedtime():  # 첫 사냥 전: 18:00 뒤에도 영지 그대로 → 근무가 끝나면 자동으로 잠 (C-039, residents.md 7-2)
			if _minute >= bed_minute():
				_minute = bed_minute()
				_go_to_bed()
		else:
			_evening()
	_update_daylight(delta)
	_update_chatter(delta)
	_hud.tick(delta)
	if not _t.logistics.deposits.is_empty():  # 보관 건물에 들어온 짐 → 자원 칸 위 "+2 나무" (C-009)
		if not _day_done:
			_hud.show_gains(_t.logistics.deposits)
			WorkMotion.add_pops(_t.logistics.deposits)  # 일꾼 머리 위 +n (C-179)
		_t.logistics.deposits.clear()
	_report_panel.visible = _report_box.visible
	_ledger_ui.tick()
	# C-019: 낮 영주 걷기 · 햇빛 · 카메라 추적 꺼 둠 (다시 켤 때 아래 주석 해제)
	#if not _game_over:
	#	_walk_lord(delta)
	#	_sun_check()
	#_follow_lord(delta)
	_camera_keys(delta)
	_update_prompt(delta)
	_update_tip(delta)


## 침대가 찼을 때 새 동료를 받으려면 (C-121 · C-166): 한 명을 골라 내보냄 (영지를 떠남) 또는 새 사람을 돌려보냄
func _ask_dismiss() -> void:
	var w: Dictionary = _run.hunter_waiting[0]
	var r: TerritoryRules = _t.rules
	var picks: Array = []
	var list := VBoxContainer.new()
	list.name = "DismissList"
	list.add_theme_constant_override("separation", 6)
	for h: Dictionary in _run.hunter_list:
		var id: String = String(h.id)
		var b := Button.new()
		b.name = "Dismiss_" + id
		b.focus_mode = Control.FOCUS_NONE
		b.text = "%s %s %s Lv%d 내보내기" % [String(h.name), "★".repeat(int(h.star)), r.hunter_job_names.get(h.job, h.job), int(_run.levels.get(id, 1))]
		b.pressed.connect(func() -> void:
			picks.append(id)
			ConfirmBox.close_any())
		list.add_child(b)
	ConfirmBox.ask("누구를 내보낼까요?", ["새 동료: %s %s %s (%s)" % [String(w.name), "★".repeat(int(w.star)), r.hunter_job_names.get(w.job, w.job), String(w.why)],
		"길드가 찼습니다 (%d/%d). 내보낸 동료는 영지를 떠납니다 (서약은 지킵니다)." % [_run.hunter_list.size(), _run.hunter_cap()]], Callable(), func() -> void:
			var said: String = _run.resolve_waiting(String(picks[0]) if not picks.is_empty() else "")
			_log(said)
			_prompt.text = said
			_refresh(), {"no_only": true, "no_text": "새 사람을 돌려보낸다", "no_name": "DismissNone", "extra": [list]})


## 안내 고리에 알림 (면접 카드의 일 · 집 고르기, C-027)
func guide_note(kind: String) -> void:
	if _guide != null:
		_guide.note(kind)


## C-076: 1일 떠돌이 3명이 갈림길에 옴 (벌목장 놓기 · [혼자 하기]는 첫 완공 또는 10:00). [안내 받기]는 꼭 따라가기 ④가 대화창 · 종 고리,
## [혼자 하기]는 세바스 한 마디 (종을 누르면 면접, C-220)
func _check_wanderers() -> void:
	if _t.day != 1 or _day_done or _leaving or _report_box.visible or is_instance_valid(_cutscene) or is_instance_valid(_talk) or is_instance_valid(_map_scene) or _modal_up():
		return
	if not _t.wanderers_ready() or not _t.gate.arrive_wanderers():
		return
	_log("갈림길에 떠돌이 셋이 와 있다.")
	if _t.guide_on or _run.field_flags.has(TestPreset.NO_CUTSCENES):
		return
	GameState.first_guide.say(_guide.lines_of("first_wanderers"), func() -> void: pass)


## 갈림길 면접 종 (C-220): 기다리는 사람이 늘면 종이 울림 (창은 안 뜨고 시계도 그대로). 종을 누르면 면접
func _check_bell() -> void:
	var n: int = _t.gate.waiting()
	if n <= _bell.told:
		_bell.told = n
		return
	if _day_done or _leaving or _in_cellar or _report_box.visible or is_instance_valid(_cutscene) or is_instance_valid(_talk) or is_instance_valid(_fx) or is_instance_valid(_map_scene) or _modal_up():
		return
	_bell.told = n
	_bell.ring(self)
	var line: String = "갈림길 종이 울립니다. 면접 볼 사람이 %d명 기다립니다. 종을 누르면 면접을 시작합니다." % n
	_log(line)
	_prompt.text = line
	_refresh()


## 종을 누름: 기다리는 사람이 있으면 면접
func _press_bell() -> void:
	if _t.gate.waiting() == 0:
		_prompt.text = "면접 볼 사람이 없습니다. 누가 오면 종이 울립니다."
		return
	if not _day_done:
		_show_gate()


## 카메라를 종으로 (「가장 급한 일」 줄)
func focus_bell() -> void:
	var r: Rect2i = _t.map.bell_rect() if _t.map.bell_rect().size != Vector2i.ZERO else _t.map.portal_rect()
	_grid.focus_cell(Vector2(r.position) + Vector2(r.size) / 2.0)


## C-027 1일 낮 장면 (새 게임 1일): 09:00 2배속 안내. 낮에 온 사람은 종이 알림 (C-220)
func _first_day_moments() -> void:
	# C-087: 감찰 날(7일) 12시부터는 장부가 있는 할 일 상자를 펼쳐 둠 (한 번)
	if _t.first_days and _t.day == _t.rules.audit_day and _t.minute >= 360 and not _audit_pinned:
		_audit_pinned = true
		open_todos()
	if not _report_box.visible and _grade_due():
		_grade_shown = true  # 8일 아침: 감찰 등급 · 영지 이름 / 아침 식사 (C-030)
		_first_ui.show_grade()
		return

	if _t.hunger_pending() and not _report_box.visible:  # 참지 못한 밤 (C-032)
		_first_ui.show_hunger()
		return
	# 영지민 바람 · 1일 10:00 「지붕」은 창 없이 사건 기록 한 줄만 (C-185)
	if _report_box.visible:
		return
	if not _run.prologue or _t.day != 1:
		return
	if not _t.speed_hint_done and _t.minute >= 180 and _t.guide_on:  # 세바스 한 줄: 「혼자 하기」면 없음 (C-061)
		_t.speed_hint_done = true
		if not _speed_used:
			var hint: String = "세바스: 기다리기 지루하시면 시계 옆 두 겹 화살표(F)를 누르시죠. 인간들이 두 배로 바빠집니다."
			_log(hint)
			_prompt.text = hint


## 건물 툴팁: UI(짓기 목록 · 성 안 시설) 먼저, 아니면 선택 도구일 때 지도 위 건물. 0.4초 뒤 뜨고 0.5초마다 숫자를 새로
func _update_tip(delta: float) -> void:
	var key: String = ""
	var make: Callable
	var held: Variant = _tip_ui.get("control")  # 창이 닫혀 버튼이 사라졌을 수 있음
	if held != null and is_instance_valid(held) and (held as Control).is_visible_in_tree():
		key = _tip_ui.key
		make = _tip_ui.make
	elif _mode == Mode.SELECT and _hover.x >= 0 and get_viewport().gui_get_hovered_control() == _grid:  # 지도: 사람만 (건물 · 영주 집은 눌러서 여는 창으로만, C-243)
		var who: String = _grid.person_pick(_grid.get_local_mouse_position())  # 눌리는 사람과 같은 사람 (C-276)
		if who != "":  # 사람 위: 배고픔 한 줄 (C-015)
			key = "w:" + who
			make = _person_tip.bind(who)
		# C-019: 마녀의 집 꺼 둠
		#elif _t.map.witch_rect().has_point(_hover):  # 마녀의 집 (C-018): 왼쪽 클릭·마우스는 정보만
		#	key = "witch"
		#	make = _witch_tip
	if key != _tip_key:
		_tip_key = key
		_tip_wait = 0.0
		_tip.visible = false
	if key == "":
		return
	_tip_wait += delta
	if _tip_wait < TIP_DELAY:
		return
	_tip_shown -= delta
	if not _tip.visible or _tip_shown <= 0.0:
		_tip_label.text = CozyTheme.ink_bbcode(make.call())
		_tip_shown = 0.5
		_tip.visible = true
		_tip.reset_size()
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = get_viewport().get_mouse_position() + Vector2(18, 18)
	at.x = minf(at.x, view.x - _tip.size.x - 4)
	at.y = minf(at.y, view.y - _tip.size.y - 4)
	if at.y < get_viewport().get_mouse_position().y and at.x < get_viewport().get_mouse_position().x + 4:
		at.y = get_viewport().get_mouse_position().y - _tip.size.y - 8  # 아래가 모자라면 커서 위로
	_tip.position = at


## 지도 사람 툴팁 (C-015): "p:<id>" 영지민 · "k:<id>" 혈족 · "g:<id>" 구울
func _person_tip(who: String) -> String:
	var id: String = who.get_slice(":", 1)
	match who.get_slice(":", 0):
		"p":
			var p: Dictionary = _t.book.by_id(int(id))
			return "" if p.is_empty() else "%s · %s\n%s" % [p.name, _t.book.years_text(p), _t.hunger_tip(p)]
		"k":
			return "%s (혈족)\n%s" % [_t._unit_name(id), _t.kin_thirst_tip(id)]
		"c":  # 관리인 (C-276)
			if not _t.companions.has(id):
				return ""
			var place: Dictionary = _t.assigned_building(id)
			return "%s (관리인)\n%s" % [_t.companion_name(id), "💤 쉬는 중" if place.is_empty() else "👁 감독: " + _t.home_name(place)]
		"h":  # 이름 있는 동료 (C-230): 이름 · 낮 일
			var h: Dictionary = _run.hunter(id) if _run != null else {}
			return "" if h.is_empty() else "%s\n%s" % [h.name, _hunter_doing_text(id)]
	return "구울"


## 동료의 지금 낮 일 한 줄 (마우스를 올리면, C-230)
func _hunter_doing_text(id: String) -> String:
	if _run.injury_days.has(id):
		return "다쳐서 쉬는 중"
	if _t.day_scenes.mate_uid(id) != 0:  # 동료의 낮 (C-309)
		return "%s에서 %s" % [TerritoryLogic.building_data(_t.by_uid(_t.day_scenes.mate_uid(id)).id).display_name, String(_t.day_scenes.mate_info().act)]
	return {"rest": "쉬는 중 (마을을 돌아다님)", "train": "대련 중", "guard": "갈림길 경비", "lodge": "사냥막 일"}.get(_run.duty_of(id), "쉬는 중")


## 이 컨트롤에 마우스를 올리면 건물 툴팁 (make: 글을 만드는 함수 → BBCode)
func tip_on(control: Control, key: String, make: Callable) -> void:
	control.tooltip_text = ""
	control.mouse_entered.connect(func() -> void: _tip_ui = {"control": control, "key": key, "make": make})
	control.mouse_exited.connect(func() -> void:
		if _tip_ui.get("control") == control:
			_tip_ui = {})


## 글자 칸에 치는 중인가 (이름 짓기 · 이름 찾기 · 만들 수 …, C-291): 단축키 · 카메라 키를 안 받음.
## 초점만 보면 안 됨: Enter로 끝낸 칸은 초점이 남아 있어도 글자를 안 받음 → 그때는 키가 다시 지도로
func _typing() -> bool:
	var focus: Control = get_viewport().gui_get_focus_owner()
	return (focus is LineEdit and (focus as LineEdit).is_editing()) or focus is TextEdit


## 연출 · 대화창이 화면을 덮고 있나 (C-327): 장 제목 · 글 장면 · 세바스 대화창 · 축제 · 지도 연출 · 출정. 그동안 뒤 지도가 안 움직임
func _scene_up() -> bool:
	for node: Variant in [_cutscene, _talk, _fx, _map_scene, _departure]:
		if is_instance_valid(node):
			return true
	return false


## 카메라: WASD·화살표 · 화면 가장자리 (controls.md 3장). 창이 떠 있거나 글자 치는 중 · 연출 중 (C-291 · C-327)이면 안 움직임
func _camera_keys(delta: float) -> void:
	if _report_box.visible or _modal_up() or _typing() or _scene_up() or is_instance_valid(_day_map):  # 낮 지도 창이 열려 있으면 그 지도만 움직임 (C-309)
		return
	# C-019: WASD·화살표 = 다시 카메라 이동 (C-017 영주 걷기 꺼 둠)
	var dir: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if dir == Vector2.ZERO and DisplayServer.get_name() != "headless" and DisplayServer.window_is_focused():
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var view: Vector2 = get_viewport_rect().size
		var edge: float = 4.0
		if Rect2(Vector2.ZERO, view).has_point(mouse):
			dir.x = -1.0 if mouse.x < edge else (1.0 if mouse.x > view.x - edge else 0.0)
			dir.y = -1.0 if mouse.y < edge else (1.0 if mouse.y > view.y - edge else 0.0)
	if dir != Vector2.ZERO:
		_look_free = true
		_grid.pan(-dir * GridView.PAN_SPEED * delta)


## 안내 한 줄: 바뀌면 4초 보였다가 사라짐. 도구(짓기·개간·채집·철거)를 쥐고 있는 동안은 계속
func _update_prompt(delta: float) -> void:
	if _prompt.text != _prompt_last:
		_prompt_last = _prompt.text
		_prompt_time = 4.0
	_prompt_time -= delta
	_prompt_panel.visible = _prompt.text != "" and (_prompt_time > 0.0 or _mode != Mode.SELECT)
	_layout_dock_stack()


## 아이콘 줄 위 쌓기 줄 (C-102): 아래에서 위로 「가장 급한 일」 알약 1층 → 안내 한 줄 2층 → 그 밖 (dock_extras), 사이 6px, 가운데.
## 알약이 없으면 안내가 1층. 건설 · 도로 카드 창이 열리면 bottom_space()가 카드 창 위로 올려 줌. 3줄까지 (알약은 늘, 넘치면 오래된 것부터 숨김)
const DOCK_GAP: float = 6.0
const DOCK_MAX: int = 3
## 쌓기 줄에 더 올릴 글 (먼저 넣은 것 = 오래된 것). 보일 때만 자리를 차지함
var dock_extras: Array[Control] = []
## 쌓기 줄 맨 위의 세바스 안내 말풍선 (TerritoryGuide가 고리 없는 단계에 넣음, null = 없음). 3줄 셈에 안 들어감
var dock_top: Control
## 열림 사슬 세바스 말풍선 (C-148) · 남은 초
const UNLOCK_BUBBLE_SECONDS: float = 6.0
var _unlock_bubble: PanelContainer
var _unlock_bubble_left: float = 0.0


func _layout_dock_stack() -> void:
	if _tabs == null:
		return
	var stack: Array[Control] = []
	if _tabs.urgent != null and _tabs.urgent.visible:
		stack.append(_tabs.urgent)
	if _prompt_panel.visible:
		stack.append(_prompt_panel)
	var extras: Array[Control] = []
	for extra in dock_extras:
		if is_instance_valid(extra) and extra.visible:
			extras.append(extra)
	while stack.size() + extras.size() > DOCK_MAX and not extras.is_empty():
		extras.pop_front().visible = false  # 오래된 것부터 숨김
	if stack.size() > DOCK_MAX:  # 알약 + 안내뿐이면 넘칠 일은 없음 (지켜 둠)
		stack.resize(DOCK_MAX)
	stack.append_array(extras)
	if dock_top != null and dock_top.visible:
		stack.append(dock_top)
	var view: Vector2 = get_viewport_rect().size
	var bottom: float = view.y - _tabs.bottom_space()
	for item in stack:
		var box: Vector2 = item.get_combined_minimum_size()
		item.size = box
		var at := Vector2((view.x - box.x) / 2.0, bottom - box.y)
		var side: Control = _tabs.panel  # 왼쪽 서재 창이 열려 있으면 그 오른쪽으로 비킴
		if side != null and side.is_visible_in_tree() and at.x < side.get_global_rect().end.x + DOCK_GAP:
			at.x = side.get_global_rect().end.x + DOCK_GAP
		for window: Control in [_select_panel, _picker]:  # 건물 창 · 앉히기 목록이 열려 있으면 그 왼쪽으로 비킴
			if window != null and window.is_visible_in_tree() and Rect2(at, box).grow(DOCK_GAP).intersects(window.get_global_rect()):
				at.x = maxf(DOCK_GAP, window.get_global_rect().position.x - DOCK_GAP - box.x)
		item.position = at.round()
		bottom -= box.y + DOCK_GAP
	if _hud != null and _hud.log_visible():
		_layout_log(stack, bottom)


## 사건 기록 창 (C-219): 왼쪽 아래. 아래 바 · 카드 창과 옆으로 겹치면 그 위에. 안내 줄들은 창 오른쪽으로 비키고, 비킬 자리가 없으면 창이 안내 줄 위로
func _layout_log(stack: Array[Control], stack_top: float) -> void:
	var view: Vector2 = get_viewport_rect().size
	var top: float = _lord_menu.card.get_global_rect().end.y + DOCK_GAP
	var right: float = TerritoryHud.LOG_MARGIN + _hud.popup.get_combined_minimum_size().x + DOCK_GAP
	var bottom: float = view.y - TerritoryHud.LOG_MARGIN
	for bar: Control in [_tabs.dock_panel, _tabs.build_panel, _tabs.road_bar]:
		if bar != null and bar.is_visible_in_tree() and bar.get_global_rect().position.x < right:
			bottom = view.y - _tabs.bottom_space()
	var spot: Rect2 = _hud.place_log(top, bottom).grow(DOCK_GAP - 1.0)
	var moved: Array[Control] = []
	for item in stack:
		if not spot.intersects(item.get_global_rect()):
			continue
		var there := Rect2(Vector2(right, item.position.y), item.size)
		var room: bool = there.end.x <= view.x - DOCK_GAP
		for window: Control in [_select_panel, _picker]:
			if window != null and window.is_visible_in_tree() and there.grow(DOCK_GAP - 1.0).intersects(window.get_global_rect()):
				room = false
		if not room:
			_hud.place_log(top, stack_top)
			return
		moved.append(item)
	for item in moved:
		item.position.x = right


## 근무가 끝나 자는 시각 (화면 시계 분, 06:00 = 360, C-039: 근무 시간 −/+)
func bed_minute() -> float:
	return TerritoryHud.DAY_START + _t.work_end()


## 대장간 주문이 완성되는 시각 (06:00부터 분, C-273): 새벽 06:00, 조용한 날은 잠드는 시각 (하루가 거기서 닫힘)
func order_end() -> int:
	return _t.sleep_minute() if _run != null and _run.manual_bedtime() else TerritoryLogic.NIGHT_END


## 근무 시간 −/+ (C-039): 오늘부터 바로. 지금 시각보다 짧게는 못 줄임
func change_work_hours(step: int) -> void:
	if _day_done or not _t.set_work_hours(_t.work_hours + step):
		return
	_log("근무 시간 %d시간 (%02d:00까지)" % [_t.work_hours, (6 + _t.work_hours) % 24])
	_hud.refresh()


## 식사 기준 −/+ (C-116, 영주 지침): 30~80, 10씩. 포만감이 이 아래면 밥 먹으러 감
func change_meal_line(step: int) -> void:
	if _day_done or not _t.set_meal_line(_t.meal_line + step * _t.rules.meal_line_step):
		return
	_log("식사 기준 %d: 포만감이 이 아래면 밥 먹으러 가요" % _t.meal_line)
	_hud.refresh()


## 영주 지침 「늦은 근무」 (C-160): 저울 −20↓에서만 켬. 켜면 근무 +2시간 · 생산 +15% · 피로 하루 +6 · 켠 날마다 저울 −1
func toggle_late_shift() -> void:
	if _day_done or not _t.set_late_shift(not _t.late_shift):
		return
	if _t.late_shift:
		_log("늦은 근무: 오늘부터 %02d:00까지 일합니다. (생산 +%d%% · 피로 하루 +%d · 켠 날마다 저울 −%d)" % [(6 + _t.work_end() / 60) % 24, roundi(_t.rules.late_shift_eff * 100), _t.rules.late_shift_fatigue, _t.rules.late_shift_scale_day])
	else:
		_log("늦은 근무를 껐습니다.")
	_refresh()


## 「늦은 근무」 버튼 글 · 툴팁 · 못 켜는 이유 ("" = 누를 수 있음)
func late_shift_text() -> String:
	return "늦은 근무 %s" % ("켬" if _t.late_shift else "끔")


func late_shift_tip() -> String:
	return "영주 지침 「늦은 근무」 (공포 쪽): 근무 06:00 ~ 24:00 (+%d시간) · 생산 +%d%% · 일한 사람 피로 하루 +%d · 켠 날마다 저울 −%d\n저울이 %+d을 넘으면 저절로 꺼집니다" % [_t.rules.late_shift_minutes / 60, roundi(_t.rules.late_shift_eff * 100), _t.rules.late_shift_fatigue, _t.rules.late_shift_scale_day, _t.rules.late_shift_scale]


func late_shift_block() -> String:
	if _day_done:
		return "오늘은 끝났어요"
	if not _t.late_shift and not _t.can_late_shift():
		return "저울 %+d 아래에서 켤 수 있어요" % _t.rules.late_shift_scale
	return ""


## [즉시 취침] (C-116): 확인 창 → [예] = 오늘 근무 끝을 지금 시각으로 (내일은 원래대로). 영주의 18:00 순서는 그대로
func ask_sleep_now() -> void:
	if _day_done or not _t.can_sleep_now():
		return
	ConfirmBox.ask("지금 모두 일을 멈추고 잠자리에 듭니다. 오늘 남은 시간의 생산은 없습니다. 재울까요?",
		["내일은 원래대로 06:00 ~ %02d:00 근무" % ((6 + _t.work_hours) % 24)], func() -> void: sleep_now())


func sleep_now() -> void:
	if _day_done or not _t.sleep_now():
		return
	for line in _t.work_until(_t.minute):  # 근무 끝 = 지금 → 그 자리에서 퇴근 (집으로 걸어감)
		_log(line)
	_log("%02d:%02d 즉시 취침: 모두 일을 멈추고 집으로 갑니다." % [(TerritoryHud.DAY_START + _t.minute) / 60 % 24, (TerritoryHud.DAY_START + _t.minute) % 60])
	_refresh()


## 지난 시간만큼 낮을 1분씩 돌림 (C-009: 영지민이 걷고 캐고 나름, 한 시간마다 징세소·피로도). 마지막 1분(17:59~18:00)은 18:00 집사 보고가 돌림.
## 첫 사냥 전 날은 근무가 끝날 때까지 그대로 돌림 (자는 순간이 그날 끝, C-039).
## 완공·꽉 참 같은 일이 생기거나 한 시간이 지나면 화면 전체를, 아니면 자원 바·지도만 다시 그림
func _run_hours() -> void:
	var cap: int = _t.work_end() if _run.manual_bedtime() else TerritoryLogic.NIGHT_END
	if not _run.manual_bedtime() and _t.dusk_day != _t.day:  # 18:00 순서 전에는 18:00에서 멈춤 (C-068)
		cap = mini(cap, _t.rules.dusk_minute)
		_minute = minf(_minute, TerritoryHud.DAY_START + cap + 0.999)
	var elapsed: int = mini(int(_minute - TerritoryHud.DAY_START), cap)
	if _t.minute >= elapsed:
		return
	var hour_before: int = _t.hour
	_t.gate.opening = _run.opening != null and _run.opening.active()  # 서장 동안엔 숙련 지원자가 안 옴 (C-186)
	var lines: Array[String] = _t.work_until(elapsed)
	for line in lines:
		_log(line)
	var events: bool = not _t.events.is_empty()
	if events:
		if _mode == Mode.SELECT and not _selection_open():
			_after_instant()  # 완공 문장 + 안내 줄 · 빈 칸 깜빡임 (창은 안 엶, C-246)
		else:  # 창을 보는 중 · 도구를 쥔 중: 보던 것은 그대로, 빈 칸 깜빡임만
			for line in _t.take_events():
				_log(line)
			_flash_if_seats(_t.by_uid(_t.just_completed))
			_t.just_completed = 0
	if events or not lines.is_empty() or _t.hour != hour_before:
		_refresh()
	elif _t.minute % 5 == 0:
		_hud.refresh()
		_grid.queue_redraw()


func _input(event: InputEvent) -> void:
	if _hud == null or event.is_echo():
		return
	if _witch.visible:  # 마녀 창 (C-018): Esc · E로 닫기
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			_witch.close()
			get_viewport().set_input_as_handled()
		return
	if _report_box.visible and event.is_action_pressed("ui_accept") and not ConfirmBox.is_open() and _ledger_ui.accept():  # 결산 창 「하루 시작」 (C-186)
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_shop_screen) or _windows_up():  # 상점 · 가운데 창이 키를 받음 (C-086)
		return
	if _typing() and not event.is_action_pressed("ui_cancel"):  # 관리창 이름 찾기에 글자를 치는 중 (C-107)
		return
	if ConfirmBox.is_open():  # 공용 확인 창 (C-071)이 Enter · Esc를 먼저 받음
		return
	if _portal_box.visible:  # 가운데 창 (동료 고르기 C-017 · 넘친 물건): Esc만. 갈림길 · 새벽 창은 공용 확인 창으로 옮김 (C-071)
		if event.is_action_pressed("ui_cancel") and not _game_over and _modal_kind != "overflow":  # 넘침 창은 「확인」으로만 닫힘
			_portal_box.visible = false
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not GameState.guide_busy() and _first_ui.close_gate():  # 면접 창 (C-296): 닫고 나중에
		get_viewport().set_input_as_handled()
		return
	# C-019: 마녀의 집 · 영지 사건 전투 꺼 둠 (E 조사)
	#if event.is_action_pressed("interact") and not _ui_blocking() and _t.near_witch(_t.lord_at()):  # E: 마녀의 집 앞 (C-018)
	#	_open_witch()
	#	get_viewport().set_input_as_handled()
	#	return
	#if event.is_action_pressed("interact") and not _ui_blocking():  # E: 바로 옆 사건 조사 → 전투 준비 (C-017)
	#	var ev: Vector2i = _t.battle_event_cell()
	#	if ev.x >= 0 and absi(_t.lord_at().x - ev.x) <= 2 and absi(_t.lord_at().y - ev.y) <= 2:
	#		_show_battle_picker()
	#		get_viewport().set_input_as_handled()
	#		return
	if _scene_up() and (event.is_action_pressed("camera_home") or event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out")):  # 연출 중엔 확대 · Home도 (C-327)
		get_viewport().set_input_as_handled()
		return
	if _in_cellar and (event.is_action_pressed("camera_home") or event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out")):  # 지하실 지도 (C-154)
		if event.is_action_pressed("camera_home"):
			_cellar.center()
		else:
			_cellar.zoom_step(1 if event.is_action_pressed("camera_zoom_in") else -1, _cellar.size / 2.0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_home"):  # Home: 성으로 (C-019: C-017 "영주에게" → 예전처럼)
		_grid.fit_view()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out"):
		_grid.zoom_step(1 if event.is_action_pressed("camera_zoom_in") else -1, _grid.size / 2.0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_plan") and not _report_box.visible:  # 4: 할 일 상자 접기 · 펼치기 (예전 계획 탭 자리)
		_set_pref("todo_open", not _pref("todo_open", true))
		_refresh_todos()
		get_viewport().set_input_as_handled()
		return
	if event.is_action("storage_overlay") and not event.is_echo():  # C-042: Tab 저장소 현황
		if event.is_pressed() and bool(_pref("storage_toggle", false)):
			_storage_on = not _storage_on
		_grid.queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_people") and not _report_box.visible:  # 2: 사람 큰 창 영지민 탭 (자원 바 사람 칸과 같음, 같은 탭이면 닫음)
		_toggle_people("residents")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_storage") and not _report_box.visible and not _guide.hard_active():  # I: 창고 창 (C-140)
		open_storage()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_journal") and not _report_box.visible and not _guide.hard_active():  # J: 일지 창 (C-141)
		open_journal()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_map") and not _report_box.visible and not _guide.hard_active():  # M: 밤의 땅 지도, 보기만 (C-222)
		open_day_map()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_lord") and not _report_box.visible:  # C: 영주 메뉴 펼치기 · 접기 (C-092)
		_lord_menu.toggle()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_companions") and not _report_box.visible:  # 6: 사람 큰 창 동료 탭 (C-238, 같은 탭이면 닫음)
		_toggle_people("hunter")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_party") and not _report_box.visible:  # P: 영주 메뉴의 파티 창 (C-168, 같은 키 = 닫기)
		_lord_menu.open("party")
		get_viewport().set_input_as_handled()
		return
	for i in TerritoryTabs.TABS.size():  # C-028: 1 건설 (4는 할 일, 2는 영지민 탭, 6은 동료 탭)
		if event.is_action_pressed(String(TerritoryTabs.TABS[i][3])) and not _report_box.visible:
			_tabs.toggle(String(TerritoryTabs.TABS[i][0]))
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_cancel") and not _report_box.visible:  # Esc: 작은 창 → 도구 → 선택 창 → 탭 패널 순으로 닫기
		if _picker.visible:  # 칸 「+」 목록 먼저 (C-065)
			_picker.hide_list()
		elif _hud.popup.visible:
			_hud.close_popup()
		elif _hud.drops_open():  # 자원 바 펼친 묶음 모두 접기 (C-079)
			_hud.close_drops()
		elif _mode != Mode.SELECT:
			_set_mode(Mode.SELECT)
		elif _selection_open():
			_close_selection()
		elif _tabs.active != "":
			_tabs.toggle("")
		elif not is_instance_valid(_cutscene) and not is_instance_valid(_talk) and not is_instance_valid(_fx) and not _leaving:
			_hud.open_menu()  # 닫을 것이 없으면 일시정지 메뉴 (C-207)
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("time_pause"):
		_set_speed(0 if _speed > 0 else 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("time_speed"):
		_set_speed({2: 3, 3: 1}.get(_speed, 2))  # F: 1배 → 2배 → 3배 → 1배 (일시정지면 2배)
		get_viewport().set_input_as_handled()


# ── 끝낸 화면 그대로 (C-242) ───────────────────────────

## 불러올 때 쓸 저장된 화면 ({} = 처음 자리 · 1배). 저장한 날 · 분이 지금과 같을 때만 (새벽 · 밤에서 돌아온 때는 다름)
var _view_back: Dictionary = {}


func _saved_view() -> Dictionary:
	var v: Dictionary = _run.day_view
	return v if not v.is_empty() and String(v.get("mark", "")) == "%d:%d" % [_t.day, _t.minute] else {}


## 저장할 지금 화면: 시계 · 화면 가운데 칸 · 확대 · 배속 (창 크기가 달라도 맞게 픽셀이 아니라 칸으로)
func day_view_now() -> Dictionary:
	var center: Vector2 = MapGrid.to_cell_f(_grid.size / 2.0 - _grid.origin, _grid.zoom_px) if _grid != null else Vector2(-1, -1)
	return {"mark": "%d:%d" % [_t.day, _t.minute], "minute": _minute, "center": [center.x, center.y], "zoom": _grid.zoom_px if _grid != null else 0.0, "speed": _speed}


## 처음 fit_view 다음 한 번: 저장한 카메라 자리 · 확대 (ZOOMS에 있는 확대만)
func _restore_camera() -> void:
	if _view_back.is_empty():
		return
	var zoom: float = float(_view_back.get("zoom", 0.0))
	if GridView.ZOOMS.has(zoom):
		_grid.zoom_px = zoom
	var c: Array = _view_back.get("center", [])
	if c.size() == 2 and float(c[0]) >= 0.0:
		_look_free = true  # 영주를 따라 카메라가 돌아가지 않게
		_grid.set_origin(_grid.size / 2.0 - MapGrid.to_screen(Vector2(float(c[0]), float(c[1])), _grid.zoom_px))


func _set_speed(speed: int) -> void:
	_speed = speed
	if speed >= 2:
		_speed_used = true
	_refresh()


## 열림 사슬 (C-148): 조건을 다시 보고, 새로 열린 건물이 있으면 알림 한 줄 · 사건 기록 · 세바스 말풍선 (대화창 아님, 시계 안 멈춤 · 혼자 하기면 없음)
func _unlock_check() -> void:
	var fresh: Array[String] = _run.sync_unlocks() if _run != null else _t.unlocks.check(_t)
	var names: Array[String] = []
	var sebas: String = ""
	var plans: Array[String] = []  # 설계도로 열린 건물 (C-307)
	while not _t.unlocks.announce.is_empty():
		var a: Dictionary = _t.unlocks.announce.pop_front()
		if String(a.key).begins_with("research:"):  # 연구로 연 건물은 아래 「연구 끝」 줄이 대신 (C-154)
			continue
		for id: String in a.ids:
			names.append(TerritoryLogic.building_data(id).display_name)
			if String(a.key).begins_with(BuildUnlocks.BLUEPRINT_KEY):
				plans.append(id)
		if String(a.sebas) != "":
			sebas = String(a.sebas)
	if not names.is_empty():
		var line: String = "새 건물: " + " · ".join(names)
		_log(line)
		_prompt.text = line
	while not _t.research.announce.is_empty():  # 연구 끝 (C-154): 알림 줄 (사건 기록 줄은 영지 사건으로 이미)
		var research_id: String = _t.research.announce.pop_front()
		_prompt.text = ResearchLogic.finish_line(research_id)
		_show_done_card(research_id)
	if not plans.is_empty():
		_show_plan_card(plans)
	if sebas != "" and GameState.guide_is_on():
		(_unlock_bubble.get_child(0) as Label).text = "세바스: " + sebas
		_unlock_bubble.visible = true
		_unlock_bubble_left = UNLOCK_BUBBLE_SECONDS
	if not fresh.is_empty():
		_refresh()


## 연구가 끝났다는 큰 알림 (C-306): 화면 위 가운데 · 누르거나 DONE_CARD_SECONDS 뒤에 사라짐.
const DONE_CARD_SECONDS: float = 9.0

func _show_done_card(research_id: String) -> void:
	_show_card("ResearchDone", 96.0, "✔ 「%s」 연구가 끝났습니다\n%s" % [ResearchLogic.data(research_id).display_name,
		ResearchLogic.finish_line(research_id).get_slice("— ", 1) if ResearchLogic.finish_line(research_id).contains("— ") else "효과가 바로 붙습니다"], "누르면 닫힘")


## 새 설계도 알림 (C-307): 누르면 짓기 목록에서 그 건물이 있는 칸이 열림
func _show_plan_card(ids: Array[String]) -> void:
	var names: Array = ids.map(func(id: String) -> String: return "「%s」" % TerritoryLogic.building_data(id).display_name)
	_show_card("PlanCard", 172.0, "새 설계도: %s\n누르면 짓기 목록이 열립니다" % " · ".join(names), "짓기 목록 열기", func() -> void:
		_hud.close_popup()
		_tabs.show_building(ids[-1]))


## 화면 위 가운데 큰 알림 한 장. 같은 이름의 앞 알림은 치움
func _show_card(card_name: String, top: float, text: String, tip: String, on_press: Callable = Callable()) -> void:
	if _ui_root == null:
		return
	var old: Node = _ui_root.get_node_or_null(card_name)
	if old != null:
		old.name = card_name + "Old"
		old.queue_free()
	var card := Button.new()
	card.name = card_name
	card.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(card, CozyTheme.LEMON, 12.0)
	card.add_theme_font_size_override("font_size", 18)
	card.text = text
	card.tooltip_text = tip
	card.pressed.connect(func() -> void:
		card.queue_free()
		if on_press.is_valid():
			on_press.call())
	_ui_root.add_child(card)
	card.reset_size()
	card.position = Vector2((get_viewport_rect().size.x - card.size.x) / 2.0, top)
	card.pivot_offset = card.size / 2.0
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.35).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(DONE_CARD_SECONDS)
	tw.tween_property(card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(card.queue_free)


## 사건 기록 한 줄 (지금 시각을 앞에)
func _log(text: String) -> void:
	var m: int = int(_minute)
	_events.append("%02d:%02d %s" % [m / 60, m % 60, text])


# ── HUD가 부르는 것 ───────────────────────────────────

## 도구 바 「도구」 (C-059): select · demolish (철거: 건물 · 나무 · 돌 · 잔해) · road (도로, C-040)
func _pick_tool(tool: String) -> void:
	_hud.close_popup()
	_set_mode({"select": Mode.SELECT, "demolish": Mode.DEMOLISH, "road": Mode.ROAD}.get(tool, Mode.SELECT))


## 도로 줄 하나 (C-040 · C-083): 누른 칸 → 뗀 칸 직선, 고른 종류 (흙 · 나무 · 돌). 다 깔린 같은 종류 줄이면 지움 (비용 돌려받음).
## 결과는 지도 그림으로만 (C-089: 안내 글 없음)
func _finish_road(from: Vector2i, to: Vector2i) -> void:
	_t.lay_roads(TerritoryLogic.road_line(from, to), TerritoryTabs.road_kind)
	_prompt.text = ""
	_refresh()


## 서장 퀘스트 (C-139): 해낸 단계 → 기록 · 보상 줄 · 할 일 다시 그림. [안내 받기]면 장 제목 · 새 단계의 세바스 한 줄 (1장은 꼭 따라가기 대사가 대신).
## 밤 단계 대사는 해 질 녘 (횃불이 켜진 뒤)에만. 서장 끝 → 큰 글 「서장 끝」 + 세바스
func _opening_check() -> void:
	var op: OpeningQuest = _run.opening if _run != null else null
	if op == null or (not op.active() and op.end_shown) or op.skipped:
		return
	if _leaving:  # 갈림길로 나가는 연출 중: 장 제목 · 세바스 한 줄은 밤 지도에서
		return
	if _modal_up() or _report_box.visible or is_instance_valid(_cutscene) or is_instance_valid(_talk) or GameState.guide_busy() or is_instance_valid(_map_scene):
		return
	if _lord_menu != null and _lord_menu.status.visible and _lord_menu.status.mode == "armor":  # 만든 전용 아이템을 보는 중: 다음 안내는 닫은 뒤 (C-264)
		return
	if is_instance_valid(_smithy_screen) and _smithy_screen.forging():  # 벼리는 장면 · 완성 카드 동안: 다음 안내는 카드를 닫은 뒤 (말이 뜨면 장면이 멈춤, C-306)
		return
	if _edict_told and not _run.edicts.is_empty():  # 방금 칙령을 끼움: 늘리는 법부터 말하고 다음 단계 (C-306)
		_edict_done()
		return
	var done: Array[Dictionary] = op.tick()
	for line: String in op.take_messages():
		_log(line)
	for s: Dictionary in done:
		var said: String = "★ 서장 %d/%d 완료 · %s%s" % [op.number(String(s.id)), OpeningQuest.steps().size(), String(s.title), " (%s)" % String(s.reward_text) if String(s.reward_text) != "" else ""]
		_log(said)
		_prompt.text = said
	if not done.is_empty():
		_refresh()
	if _run.oath_story and op.is_done("p_canteen") and not _t.audit.ledger_told:  # 「장부에 오르기」 (감찰 신청)는 2일 식당 뒤 (C-228)
		_show_ledger(_refresh)
		return
	var guide: bool = GameState.guide_is_on()
	if not op.active():
		op.end_shown = true
		_refresh()
		if guide:
			_show_chapter("서장 끝 — 잿빛 송곳니")
			GameState.first_guide.say([OpeningQuest.END_LINE] as Array[String])
		return
	if _windows_up() or is_instance_valid(_shop_screen) or (_lord_menu != null and _lord_menu.is_open()):  # 창 (창고 · 연구 · 대장간 · 상점 · 영주 메뉴)을 보는 중: 장 제목 · 세바스 한 줄 · 고리는 창을 닫은 뒤 (완료 기록 · 보상은 위에서 이미 함)
		return
	var cur: Dictionary = op.current(false)
	if cur.is_empty():
		return
	if bool(cur.night) and not portal_open():  # 밤 단계는 해 질 녘에
		return
	if _guide.hard_active():  # 1일 꼭 따라가기 (서장 1장) 동안엔 그 대사 · 고리가 대신 (장 제목도 미룸)
		return
	if String(cur.id) == "p_farm" and _run.cellar_scene_due():  # 농사 (지하 연구실) 대사는 「관과 책상」 뒤에 (C-231)
		return
	var chapter: int = op.take_chapter(false)
	if not guide:
		_opening_said = String(cur.id)
		return
	var say_step: Callable = Callable()
	if String(cur.id) != _opening_said:
		_opening_said = String(cur.id)
		if int(cur.chapter) >= 2 and String(cur.sebas) != "" and not _guide.covers(String(cur.id)):
			say_step = func() -> void: _say_opening_ring(cur)
	if chapter > 1:  # 1장은 꼭 따라가기 대화창이 대신 (장 제목은 2장부터). 세바스 한 줄은 큰 글이 사라진 뒤에
		_show_chapter(OpeningQuest.chapter_title(chapter), say_step)
	elif say_step.is_valid():
		say_step.call()


## 새 이야기의 메인 (C-321): 장이 바뀌면 큰 글 한 번 ([혼자 하기]면 기록만) → 단계가 처음 ★이 되면 세바스 한 줄을 기록에.
## 「서장 끝」 큰 글 · 8일 감찰 결과 · 보상 창이 먼저
func _main_check() -> void:
	if _run == null or _run.quests == null or not _run.oath_story or not _calm() or _grade_due() or _run.quest_rewards_pending():
		return
	var op: OpeningQuest = _run.opening
	if not op.skipped and not op.active() and not op.end_shown:
		return
	var chapter: Dictionary = _run.quests.take_chapter()
	if not chapter.is_empty():
		_log("★ 새 목표: %s" % String(chapter.title))
		if String(chapter.sebas) != "":
			_log("세바스: 「%s」" % String(chapter.sebas))
		if GameState.guide_is_on():
			_show_chapter(String(chapter.title))
		return
	var said: String = _run.quests.take_say()
	if said != "":
		_log("세바스: 「%s」" % said)


## 새 이야기 (C-228): 창고를 짓는 단계 (2일 낮)가 끝나기 전에는 넘친 물건 창을 안 띄움. 넘친 것은 기다림
func _storage_soon() -> bool:
	return _run != null and _run.oath_story and _run.opening != null and not _run.opening.is_done("p_storage")


## 장 제목 큰 글 (C-139): 1.5초 · 누르면 넘김, 떠 있는 동안 시계 멈춤 (_cutscene)
func _show_chapter(text: String, then: Callable = Callable()) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)
	var banner := ChapterBanner.new()
	banner.setup(text)
	_cutscene = banner
	banner.finished.connect(func() -> void:
		layer.queue_free()
		if _cutscene == banner:
			_cutscene = null
		if then.is_valid() and not _leaving:
			then.call())
	layer.add_child(banner)


## 서장 단계 줄을 누름 (C-139): [안내 받기]면 그 단계의 세바스 한 줄 + 고리, [혼자 하기]면 툴팁만
func _opening_replay() -> void:
	var cur: Dictionary = _run.opening.current(false) if _run != null else {}
	match String(cur.get("id", "")):  # 그 창을 바로 엶 (C-235, 안내를 꺼도). 세바스 대사는 다시 안 띄움
		"p_equip":
			if _can_open_lord_window():
				var uid: int = 0
				for g: Dictionary in _run.gear:
					if String(g.id) == OpeningQuest.FANG_TOOTH:
						uid = int(g.uid)
				GameState.first_guide.stop_ring()
				_lord_menu.open_gear("lord", "accessory", uid)
			return
		"p_necklace":  # 다 지은 대장간의 [동료 전용] 탭을 바로 (C-264 · C-278)
			if not _t.smithy().is_empty():
				GameState.first_guide.stop_ring()
				if _t.smithy_block() == "":
					open_smithy("exclusive")
				else:  # 주인부터 앉힘 (C-281)
					_seat_smith()
					if GameState.guide_is_on():
						GameState.first_guide.say_ring([String(cur.sebas)] as Array[String], _guide.ring_seat(int(_t.smithy().uid), "OwnerSlot"))
			else:  # 아직 짓는 중: 그 대장간을 보여 주고 기다리라고 말함 (눌러도 말이 없던 것)
				var rising: Dictionary = _smithy_rising()
				if not rising.is_empty():
					GameState.first_guide.stop_ring()
					_focus_building(int(rising.uid))
					if GameState.guide_is_on():
						GameState.first_guide.say([SMITHY_RISING_SAY] as Array[String])
			return
		"p_edict":
			_show_edicts()
			return
	if cur.is_empty() or not GameState.guide_is_on() or String(cur.sebas) == "":
		return
	if bool(cur.get("night", false)) and not gate_lit():  # 18:00 전: 나가라고 하지 않음 (C-306)
		var wait_lines: Array[String] = ["아직 해가 높습니다. 18:00이 되면 제가 여쭙겠습니다. 그때까지는 영지를 돌보시지요."]
		if _run.oath_story:  # 새 이야기: 시계 옆 버튼으로 넘길 수 있음 (can_skip_to_dusk)
			wait_lines.append("더 볼일이 없으시면 시계 옆 [해 질 녘까지 ▶▶]를 누르십시오.")
		GameState.first_guide.say(wait_lines)
		return
	if String(cur.id) == "p_depart":  # 밤으로 가는 곳: 갈림길을 화면에 보여 주고 고리
		_guide.lead_to_gate([String(cur.sebas)] as Array[String])
		return
	_say_opening_ring(cur)


## 공사 중인 대장간 ({} = 없음). 다 지은 것은 _t.smithy()
const SMITHY_RISING_SAY: String = "대장간은 아직 짓는 중입니다. 다 서면 목걸이를 벼릴 수 있습니다. 주인 칸에는 미리 사람을 앉혀 두시지요."
func _smithy_rising() -> Dictionary:
	for b: Dictionary in _t.buildings:
		if String(b.id) == "smithy" and int(b.days_left) > 0:
			return b
	return {}


## 서장 단계의 세바스 한 줄 + 고리 (C-240): 고리 이름이 BuildItem_<건물>이면 칩 → 카드로 옮겨 가는 고리 (칩을 눌러도 안 끝남)
func _say_opening_ring(cur: Dictionary) -> void:
	if String(cur.id) == "p_edict":  # 영주 버튼 → 칙령 → 서랍의 카드 → 빈 칸으로 옮겨 가는 고리 (C-267)
		GameState.guide_mark("first_edict")  # 같은 이야기를 두 번 안 함
		GameState.first_guide.say([String(cur.sebas), EDICT_WHERE] as Array[String], func() -> void:
			if is_instance_valid(self) and not _leaving:
				_show_edicts())
		return
	if String(cur.id) == "p_farm" and _run.oath_story:  # 연구대 → 「농사」 → [연구하기]로 옮겨 가는 고리 (C-267)
		GameState.first_guide.say_ring([String(cur.sebas)] as Array[String], farm_ring(), EDICT_RING_SECONDS, true)
		return
	if String(cur.id) == "p_field":  # 농장 카드 → 놓은 농장의 빈 칸으로 옮겨 가는 고리 (C-285)
		GameState.first_guide.say_ring([String(cur.sebas)] as Array[String], field_ring(), EDICT_RING_SECONDS, true)
		return
	var ring: Variant = opening_ring(String(cur.get("ring", "")))
	GameState.first_guide.say_ring([String(cur.sebas)] as Array[String], ring, FirstGuide.RING_SECONDS, ring is Callable)


## 칙령 끼우기 안내 (C-267): 고리가 남는 초 · 세바스 한 줄
const EDICT_RING_SECONDS: float = 90.0
## 어디 있나 (창을 열기 전) → 끼우는 법 (창을 연 뒤, 고리가 따라감) → 칸 늘리는 법 (끼운 뒤) (C-306)
const EDICT_WHERE: String = "칙령은 왼쪽 위, 아가씨 얼굴을 누르시면 나오는 「칙령」에 있습니다. 제가 같이 열어 드리지요."
const EDICT_LINES: Array[String] = ["오른쪽이 서랍입니다. 어젯밤 고르신 칙령이 여기 들어 있지요. 왼쪽은 제단입니다. 윗줄은 밤 전투, 아랫줄은 영지에 듣는 칙령입니다.",
	"먼저 서랍의 카드를 누르시고, 빛나는 제단 칸을 누르시면 끼워집니다. 서랍에 두기만 하면 효과가 없습니다."]
const EDICT_MORE: Array[String] = ["잘하셨습니다. 이제 이 칙령이 듣습니다. 바꾸고 싶으시면 낀 카드를 누르고 「장착 해제」를 누르시면 됩니다.",
	"제단의 칸은 영지가 승급하면 늘어나고, 서랍은 오른쪽 위 「한 칸 넓히기」에 피를 쓰면 늘어납니다."]
var _edict_told: bool = false


## 칙령 창을 같이 열고 끼우는 법 (C-306). 다 끼우면 _edict_done이 늘리는 법을 말함
func _show_edicts() -> void:
	if not _can_open_lord_window():
		return
	if not (_lord_menu.window.visible and _lord_menu.current == "edicts"):  # open은 다시 누르면 닫음
		_lord_menu.open("edicts")
	if GameState.guide_is_on():
		_edict_told = true
		GameState.first_guide.say_ring(EDICT_LINES, edict_ring(), EDICT_RING_SECONDS, true)


## 처음 끼운 순간: 바꾸는 법 · 늘리는 법 (C-306, 안내를 보던 판에서 한 번)
func _edict_done() -> void:
	if not _edict_told or _run.edicts.is_empty() or GameState.guide_busy():
		return
	_edict_told = false
	GameState.first_guide.say(EDICT_MORE)


## 칙령 (· 농사 연구 · 농장) 고리가 떠 있는 동안엔 다른 처음 안내가 끼어들지 않음
func edict_guiding() -> bool:
	return _run != null and GameState.first_guide.ringing() and String(_run.opening.current(false).get("id", "")) in ["p_edict", "p_farm", "p_field"]


## 칙령을 끼울 때까지 다음에 누를 곳을 따라가는 고리. 끼웠으면 없음
func edict_ring() -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(self) or _run == null or not _run.edicts.is_empty():
			return Rect2()
		if _lord_menu.window.visible and _lord_menu.current == "edicts":
			var picked: bool = String(_lord_menu._edict_state.get("from", "")) == "drawer"
			return _guide._node_rect("Slot_*" if picked else "Drawer_*")
		return _guide._node_rect("LordItem_edicts" if _lord_menu.expanded() else "LordButton")


## 「농사」 연구를 시작할 때까지 다음에 누를 곳: 영주 집 → [내려가기] → 연구대 → 「농사」 칸 → [연구하기]. 다른 연구 중이거나 시작했으면 없음 (C-267)
func farm_ring() -> Callable:
	return func() -> Rect2:
		if not is_instance_valid(self) or _t.research.current != "" or _t.research.done.has("farming"):
			return Rect2()
		if is_instance_valid(_research_screen):
			var press: Button = _research_screen.start_button if _research_screen.selected == "farming" else _research_screen.node_buttons.get("farming")
			return press.get_global_rect() if is_instance_valid(press) else Rect2()
		if _in_cellar:
			var desk: Rect2 = _cellar.sprite_rect("desk")
			return Rect2(_cellar.global_position + desk.position, desk.size)
		var go: Rect2 = _guide._node_rect("CellarButton")
		return go if go.size != Vector2.ZERO else _guide._world_rect(_t.castle_center() - Vector2(1.5, 1.5), Vector2(3, 3))


## 농장을 놓고 한 명 앉힐 때까지 다음에 누를 곳: 「먹거리」 칩 → 농장 카드 → 농장 → 빈 칸 「+」 → 목록 (C-285)
func field_ring() -> Callable:
	var build: Callable = _guide.ring_build("farm")
	return func() -> Rect2:
		if not is_instance_valid(self) or _run == null or _run.opening.is_done("p_field"):
			return Rect2()
		var farms: Array = _t.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "farm")
		if farms.any(func(b: Dictionary) -> bool: return not _t.book.sent_to(int(b.uid)).is_empty()):
			return Rect2()
		if not farms.is_empty():
			return _guide.ring_seat(int(farms[0].uid), "SeatSlot").call()
		if _mode == Mode.BUILD and _build_id == "farm":
			return FIELD_AIMING
		return build.call()


## 농장을 놓을 자리를 고르는 동안: 고리를 화면 밖에 두어 안 보이게만 (크기가 0이면 고리가 끝나 버림)
const FIELD_AIMING: Rect2 = Rect2(-9999, -9999, 1, 1)


## 서장 고리 이름 → 고리: 「BuildItem_」 = 그 건물 짓는 길 · 빈 이름 = 없음 · 나머지 = 이름 그대로
func opening_ring(ring_name: String) -> Variant:
	if ring_name == "":
		return null
	if ring_name.begins_with("BuildItem_"):
		return _guide.ring_build(ring_name.trim_prefix("BuildItem_"))
	return ring_name


## 할 일 줄에서 영주 창을 열어도 되나 (C-235): 다른 창 · 막는 것 · 떠남 · 하루 끝 · 연출 · 대화가 없을 때
func _can_open_lord_window() -> bool:
	return not (_windows_up() or _ui_blocking() or _leaving or _day_done or is_instance_valid(_cutscene) or is_instance_valid(_talk))


## 영지를 키울 이유 사건 (C-138): 6일 우물 옆 기침 · ⚑ 3칸 방어 권유 · 영주 집 유품 글 장면
func _check_reasons() -> void:
	if _report_box.visible or is_instance_valid(_cutscene) or is_instance_valid(_map_scene):
		return
	var rs: ReasonEvents = _t.reasons
	if not rs.relic_queue.is_empty() and _calm():  # 유품 글 장면: 안내 · 메뉴를 보는 중엔 기다림 (C-231)
		var lv: int = rs.relic_queue.pop_front()
		if _run.oath_story and String(ReasonEvents.RELICS[lv]) == "relic_diary_last":  # 새 이야기 (C-260): 마지막 장은 1막 끝에서 읽음
			_log("지하 창고에서 어머니의 일기를 다시 꺼냈습니다. 마지막 장은 젖어 붙어 있습니다. 세바스: 「말리는 데 며칠 걸리겠습니다, 아가씨.」")
			return
		_log("영주 집 %d레벨: 지하 창고에서 붉은달 성의 유품 — %s" % [lv, String(ReasonEvents.RELIC_NAMES.get(lv, ""))])
		_play_story(load("res://data/scenes/%s.tres" % String(ReasonEvents.RELICS[lv])) as StoryScript, func() -> void: _refresh())
		return
	if _run != null and not _run.ring_quest().is_empty() and _calm():  # 갈림길의 노파 (C-322)
		_first_ui.show_ring()
		return
	if rs.defense_advice == "due":
		rs.defense_advice = "done"
		_log("세바스: 방어 준비를 권합니다. 남작군 깃발이 성 가까이 왔습니다.")
		if not _t.defense_ready():  # 지을 시설이 없으면 기록 한 줄만 (C-305)
			return
		_prompt.text = "세바스: 방어 준비를 권합니다. (방어 시설)"
		open_build_chip("village")  # 방어 시설은 마을 칩 끝 (C-180)
		return
	if rs.cough_due(_t.day) and _t.minute >= _t.rules.wanderers_minute:
		var auto: String = rs.cough_auto()
		if auto != "":
			_log(auto)
			_prompt.text = auto
		else:
			_first_ui.show_cough()


## 건설 창을 그 칩으로 열기 (C-138: 기침 → 복지 · 방어 권유 → 마을, C-180)
func open_build_chip(chip_id: String) -> void:
	_tabs.chip = chip_id
	if _tabs.active != "build":
		_tabs.toggle("build")
	else:
		_tabs.refresh()


func _start_build(id: String) -> void:
	_set_mode(Mode.BUILD, id)


## 오른쪽 창 열기 ("" 동료 · prison · oath · market …)
func _open_view(view: String) -> void:
	_hud.close_popup()
	_selected_uid = 0
	_castle_selected = view in ["prison", "oath"]
	_selected_ruin = ""
	_side_view = view
	_last_result = ""
	_refresh()


## 영지민 관리창 (C-107): filter "" 전부 · "homeless" 노숙 · "free" 노는 · hungry·tired → 「지침·배고픔」 · anemia 빈혈 (경고 묶음)
## "job" 일터 순 · "fatigue" 피로 높은 순 · "satiety" 배고픈 순 (정렬로 엶)
func _open_residents(filter: String) -> void:
	_resident_filter = {"hungry": "worn", "tired": "worn"}.get(filter, filter if filter in ["homeless", "anemia", "free"] else "")
	_manager.open_with({"job": "work", "fatigue": "fatigue", "satiety": "hunger"}.get(filter, "name"))
	_open_people("residents")


## 사람 큰 창 (C-238): 여는 길 하나. tab "residents" 영지민 · "hunter" 동료 · "sup" 관리인, id가 있으면 그 사람을 고른 채.
## 열리면 영주 메뉴 창 · 상태창은 닫힘 (창이 겹치지 않게)
func _open_people(tab: String, id: String = "") -> void:
	if _lord_menu.window.visible or _lord_menu.status.visible:
		_lord_menu.close()
	_manager.open_tab(tab, id)
	if _side_view != "residents":
		_open_view("residents")
	else:
		_refresh()


## 6 · 2 키: 닫혀 있으면 그 탭으로 엶 · 다른 탭이면 바꿈 · 그 탭이면 닫음
func _toggle_people(tab: String) -> void:
	if _side_view == "residents" and _manager.tab == tab:
		_close_selection()
	else:
		_open_people(tab)


## 큰 창 상세의 [상태창 ▸]: 큰 창을 닫고 상태창 (「◂ 목록으로」가 같은 탭 · 같은 사람으로 돌아옴)
func show_people_status(unit_id: String) -> void:
	_close_selection()
	_lord_menu.show_status(unit_id)


func _select_ruin(ruin_id: String) -> void:
	_open_view("")
	_set_mode(Mode.SELECT)
	_selected_ruin = ruin_id
	_refresh()


func _select_castle() -> void:
	_open_view("")
	_castle_selected = true
	_castle_tab = "house"
	_refresh()
	GameState.first("first_lord_house")  # 처음 영주 집 (C-061)


## 영주 집 창을 [의뢰] 탭으로 (C-336): 그림 속 게시판 · 쌓기 줄 「📌 새 부탁이 붙었습니다」 · 탭 단추
func select_castle_quests() -> void:
	if not _t.quest_board.is_up():
		_select_castle()
		return
	_open_view("")
	_set_mode(Mode.SELECT)
	_selected_uid = 0
	_selected_ruin = ""
	_castle_selected = true
	_castle_tab = "quests"
	_refresh()


## 영주 집 창의 탭 단추
func set_castle_tab(tab: String) -> void:
	_castle_tab = tab
	_refresh()


# ── 입력 (지도 칸) ────────────────────────────────────

func _on_cell_clicked(cell: Vector2i, button: int) -> void:
	_hud.close_popup()
	if button == MOUSE_BUTTON_LEFT and _mode == Mode.SELECT and _t.map.bell_rect().has_point(cell):  # 면접 종 (C-220)
		_press_bell()
		return
	var on_sign: bool = _t.map.sign_rect().has_point(cell) and _t.building_at(cell).is_empty()  # 이정표 판자 (C-247): 건물이 있으면 건물이 먼저
	if button == MOUSE_BUTTON_LEFT and _mode == Mode.SELECT and (_t.map.portal_rect().has_point(cell) or on_sign):
		if _t.map.bell_rect().size == Vector2i.ZERO and _t.dusk_day != _t.day and _t.gate.waiting() > 0:  # 종이 없는 옛 지도: 갈림길이 면접
			_show_gate()
			return
		_show_portal()  # 해 질 녘에도 눌림 (screens.md ⑱)
		return
	var map_size: Vector2i = _t.map.size()
	if cell.x < 0 or cell.y < 0 or cell.x >= map_size.x or cell.y >= map_size.y:
		return  # 지도 바깥
	# C-019: 오른쪽 클릭 영주 걷기 꺼 둠
	#if button == MOUSE_BUTTON_RIGHT and _mode == Mode.SELECT:  # 땅 오른쪽 클릭 → 영주가 그 자리로 걸어감 (밤에도, C-017)
	#	_lord_walk_to(cell)
	#	return
	if button == MOUSE_BUTTON_LEFT and _mode == Mode.SELECT and _t.base_ground(cell) == "N":  # 아직 안 열린 땅 (C-210)
		_close_selection()
		_prompt.text = TerritoryLogic.DARK_FOREST
		return
	if button == MOUSE_BUTTON_LEFT and _mode == Mode.SELECT and _t.is_swamp_cell(cell):  # 보라 늪 (C-018): 정보만
		_close_selection()
		_prompt.text = "보라 늪 — 짓기·벌목·채석은 안 됩니다."  # C-019: 마녀의 집 안내 꺼 둠
		return
	if _day_done:
		return
	if button == MOUSE_BUTTON_RIGHT:
		if _mode == Mode.ROAD and _t.remove_road(cell):  # 도로 칸 오른쪽 클릭 = 그 칸 지움 (C-040, 글 없음 C-089)
			roads_erased += 1
			_prompt.text = ""
			_refresh()
			return
		_set_mode(Mode.SELECT)
		return
	match _mode:
		Mode.BUILD:
			var reason: String = _t.place_block_reason(_build_id, cell)
			if reason != "":
				_prompt.text = "못 지음: %s" % reason
				return
			var over: Array = _t.over_capacity(_t.build_cost(_build_id))  # 비용 > 창고 상한이면 경고 (C-116)
			_t.place(_build_id, cell)
			var data: BuildingData = TerritoryLogic.building_data(_build_id)
			var placed: Dictionary = _t.buildings[-1]
			if _t.is_pending_site(placed):  # 예비 현장 (C-116): 창고에 다 모이면 한꺼번에 차감
				_prompt.text = "%s 예비 현장 (%s) — 창고에 비용이 다 모이면 한꺼번에 내고 건축공이 와서 지어요. (오른쪽 클릭: 그만 짓기)" % [
					data.display_name, _t.blueprint_text(placed)]
				_log("%s 예비 현장 (%s)" % [data.display_name, _t.blueprint_text(placed)])
				for o: Array in over:
					var warn: String = "경고: %s 비용 %d이 창고 상한 %d보다 커요. 창고를 늘려야 지을 수 있어요." % [TerritoryLogic.resource_name(String(o[0])), int(o[1]), int(o[2])]
					_prompt.text += "\n" + warn
					_log(warn)
			else:
				_prompt.text = "%s 주문 — 비용을 냈어요. 건축공이 와서 %d분 만에 뚝딱 (건축 솜씨가 좋으면 더 빨리). (오른쪽 클릭: 그만 짓기)" % [
					data.display_name, _t.build_minutes_left(placed)]
				_log("%s 주문" % data.display_name)
			_after_instant()
		Mode.ROAD:  # 그냥 클릭 = 한 칸
			_finish_road(cell, cell)
		Mode.MOVE:  # 옮기기 (C-072): 왼쪽 클릭 = 그 자리로 바로 (무료) → 건물 창 다시
			var mb: Dictionary = _t.by_uid(_move_uid)
			var why: String = _t.move_block_reason(_move_uid, cell)
			if mb.is_empty():
				_set_mode(Mode.SELECT)
			elif why != "":
				_prompt.text = "못 옮김: %s (오른쪽 클릭 · Esc = 취소)" % why
				return
			else:
				var mname: String = TerritoryLogic.building_data(mb.id).display_name
				_t.move_building(_move_uid, cell)
				for pid in _t.logistics.startled:  # 일하던 사람이 어리둥절 (C-188)
					_bubbles = _bubbles.filter(func(old: Dictionary) -> bool: return int(old.pid) != pid)
					_bubbles.append({"pid": pid, "text": "!?", "left": STARTLED_SECONDS})
				_t.logistics.startled.clear()
				_log("%s%s 옮겼습니다" % [mname, ConfirmBox.obj(mname)])
				var uid: int = _move_uid
				_set_mode(Mode.SELECT)
				_selected_uid = 0 if mb.id == "portal" and not _t.gate_lit else uid  # 안 켜진 포탈은 건물 창이 없음 (C-335)
				_castle_selected = false
				_selected_ruin = ""
				_side_view = ""
				_prompt.text = "%s%s 옮겼습니다." % [mname, ConfirmBox.obj(mname)]
		Mode.DEMOLISH:
			var b: Dictionary = _t.building_at(cell)
			if b.is_empty():
				var line: String = _t.demolish_cell(cell)  # 나무 · 돌 칸 · 잔해 → 치울 곳 표시 · 다시 누르면 취소 (C-153)
				_prompt.text = "" if line.begins_with("못 함") else line  # C-115: 철거 안내 글 없음 · 표시는 사건 기록에 안 남김
			else:
				_ask_demolish(b)  # 건물은 확인 창 → [예]일 때만 (C-071). 나무 · 돌 · 잔해 칸은 위에서 바로
		Mode.SELECT:
			var b: Dictionary = _t.building_at(cell)
			_selected_uid = b.uid if not b.is_empty() else 0
			_castle_selected = b.is_empty() and _t.ground(cell) == "C"
			_castle_tab = "house"  # 집을 누르면 [영주 집], 그림 속 게시판은 MapGrid가 먼저 받아 [의뢰] (C-336)
			var ruin: Dictionary = _t.ruin_at(cell)
			_selected_ruin = ruin.id if not ruin.is_empty() and b.is_empty() else ""
			if not b.is_empty() and b.id == "shop" and int(b.days_left) == 0:  # 상점 클릭 → 상점 화면 (C-086)
				open_shop.call_deferred()
			if not b.is_empty() and b.id == "portal" and (int(b.days_left) == 0 or not _t.gate_lit):  # 포탈 클릭 → 출전 위치 고르기 (C-112 ④)
				_show_portal_pick.call_deferred()
				if not _t.gate_lit:  # 부서짐 · 고치는 중 · 꺼짐 (C-335): 작은 창만 (건물 창은 이은 뒤부터)
					_selected_uid = 0
			_side_view = ""
			if b.is_empty() and not _castle_selected:
				# 땅을 누르면 글 없음 (빈 땅 · 나무 · 돌 · 잔해)
				_prompt.text = ""
	_refresh()


## 철거 도구로 끌기 (C-153): 시작 칸이 치울 곳이면 사각형 안 표시를 모두 취소, 아니면 모두 표시
func _clear_box(from: Vector2i, to: Vector2i) -> void:
	var cancel: bool = not _t.clear_job_at(from).is_empty()
	var n: int = _t.mark_clear_box(from, to, cancel)
	_prompt.text = ("치우기 취소 %d곳" if cancel else "치울 곳으로 표시 %d곳") % n if n > 0 else ""
	_refresh()


func _set_mode(mode: Mode, build_id: String = "") -> void:
	_mode = mode
	_build_id = build_id
	_box_from = Vector2i(-1, -1)
	if mode != Mode.MOVE:
		_move_uid = 0
	match mode:
		Mode.MOVE:
			_prompt.text = _move_prompt(_hover)
		Mode.BUILD:
			var data: BuildingData = TerritoryLogic.building_data(build_id)
			_prompt.text = "%s: 놓을 곳을 클릭 (%d×%d) · 취소는 오른쪽 클릭 또는 Esc" % [data.display_name, data.size.x, data.size.y]
		Mode.ROAD:
			_prompt.text = ""  # C-089: 도로 안내 글 없음 (카드 · 그림자로)
		Mode.DEMOLISH:
			_prompt.text = ""  # C-115: 철거 안내 글 없음 (커서 아래 밝은 칸 · 확인 창 · 결과 한 줄만)
		Mode.SELECT:
			_prompt.text = ""  # 선택 도구는 안내 없음 (C-006: 도구를 고르거나 막혔을 때만)
	_grid.tool_look()
	_refresh()


# ── 낮 진행 ───────────────────────────────────────────

## 모두 자러 들어가 불 꺼진 집 (집 uid → true)
var _dark_homes: Dictionary = {}


## 하늘빛 (screens.md ⑧): 시계를 따라 지도가 해 질 녘엔 노을빛, 밤엔 푸르게 어두워짐. 하루가 끝난 뒤(18:00 보고)에도 땅거미(19:00)까지 천천히 더 어두워짐.
## 시계가 확 뛰면 (빨리 감기 · 새 아침) 실제 1~2초 동안 따라감
func _update_daylight(delta: float) -> void:
	var first: bool = _sky_minute < 0.0
	if _day_done:
		_sky_minute = move_toward(maxf(_sky_minute, _minute), maxf(_minute, DUSK_AFTER_DAY), DUSK_MINUTES_PER_SEC * delta)
	else:
		_sky_minute = _minute  # 빨리 감기로 시계가 뛰어도 색은 아래에서 천천히 따라감
	var want: Color = sky_color(_sky_minute)
	_grid.modulate = want if first else _grid.modulate.lerp(want, minf(delta * 1.5, 1.0))
	NightLights.follow(_grid)  # 밤 창 불빛
	var dark: Dictionary = _t.book.dark_homes()
	if dark != _dark_homes:  # 자러 들어감 · 일어남: 그 집 불만 끄고 켬
		_dark_homes = dark
		_grid.queue_redraw()
	if departure_shown() != _sign_lit:  # 이정표 빛이 18:00에 켜지고 04:00에 꺼지는 게 바로 보이게 (C-253)
		_sign_lit = not _sign_lit
		_grid.queue_redraw()


## 이 시각 (06:00 = 360, 02:00 = 1560)의 하늘빛
static func sky_color(m: float) -> Color:
	for i in range(1, DAYLIGHT.size()):
		if m <= float(DAYLIGHT[i][0]):
			var a: Array = DAYLIGHT[i - 1]
			var k: float = clampf((m - float(a[0])) / (float(DAYLIGHT[i][0]) - float(a[0])), 0.0, 1.0)
			return (a[1] as Color).lerp(DAYLIGHT[i][1], smoothstep(0.0, 1.0, k))
	return DAYLIGHT[-1][1]


## 근무가 끝남 (C-039): 그 시각까지 영지민 일 → 모두 잠 → 하루 보고
## 하루 끝 집사 보고 창을 띄우나 (2026-12-09: 안 띄움 — 문장은 사건 기록에만, 바로 다음으로).
## 첫 사냥 날만 세바스 포탈 안내 한 줄 + 버튼 창 (보고 문장 없이). 화면 테스트는 켜고 창을 봄
var show_day_report: bool = false


func _go_to_bed() -> void:
	if not _t.book.homeless().is_empty():
		GameState.first("first_homeless", "BuildChip_house")  # 처음 노숙 (C-061): 「집」 칩 (C-240)
	_run_hours()
	_log("%02d:%02d 근무가 끝나 모두 잠든다." % [int(_minute) / 60 % 24, int(_minute) % 60])
	_start_day()


## 하루를 닫음 (C-068): 남은 근무 · 광장 축제를 빨리 감고 집사 보고 (run_day). 갈림길 출발 · 새벽 · 조용한 날 취침 때
func _close_day() -> Array[String]:
	_day_done = true
	_to_dawn = false
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	return _run.run_day()


## 조용한 날 취침 (C-039) · 감찰관이 묵는 밤 · 화면 테스트: 하루 닫기 → 보고 (창은 show_day_report일 때만) → 버튼 (잠들기 / 영주 집에서 / 사냥 맵으로)
func _start_day() -> void:
	if _t.audit.due():  # 7일 18:00 감찰관 오토 (C-030)
		_first_ui.show_audit(_start_day)
		return
	if not _run.manual_bedtime() and _t.dusk_day != _t.day:  # 18:00 순서를 건너뛴 채 닫으면 식사만 (C-068)
		_run.dusk_meal()
	var stay: bool = _audit_stay()
	_log("세바스의 하루 보고")
	var report: Array[String] = _close_day()
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "집사 세바스의 %d일 보고" % _run.territory_day()
	head.add_theme_font_size_override("font_size", 20)
	_report_box.add_child(head)
	for line in report:
		if not show_day_report:
			_log(line)
			continue
		var label := Label.new()
		label.text = "· " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_report_box.add_child(label)
	if _run.is_quiet_day():  # 밤 사냥을 꺼 둔 날 (C-037 스위치): 보고 다음 잠들기
		var guide := Label.new()
		guide.text = "세바스: 오늘은 여기까지입니다. 이만 영지민들을 재우시지요."
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.add_theme_color_override("font_color", CozyTheme.GRAPE)
		_report_box.add_child(guide)
	var go := Button.new()
	if stay and RunState.hunt_on:  # 7일 밤: 감찰관 때문에 사냥 안 감 (C-030). C-037: 사냥을 꺼 두면 아래 잠들기로
		go.text = "오늘 밤은 영주 집에서 보낸다 ▶ (%d일 새벽)" % _t.day
		go.pressed.connect(_rest_at_home)
	elif _run.is_quiet_day():  # 사냥 없는 날: 잠들기 → 다음 날 새벽 (C-020)
		go.text = "잠들기 ▶ (%d일 새벽)" % (_run.territory_day() + 1)
		go.pressed.connect(_sleep_quiet)
	else:
		go.text = "사냥 맵으로 ▶ (%s · %d일 밤)" % [String(_run.departure_region(_run.next_night_day()).get("name", "?")), _run.next_night_day()]
		go.pressed.connect(_portal_go)
	_report_box.add_child(go)
	if not show_day_report:  # 창 없이 넘어감: 버튼이 하던 일을 바로
		for child in _report_box.get_children():
			if child is Label and child != head:
				_log((child as Label).text)
		go.pressed.emit.call_deferred()
		return
	_report_box.visible = true
	_refresh()


## 오늘 밤 감찰관이 영주 집에 묵나 (C-030: 저녁 식사 · 사냥을 쉼)
func _audit_stay() -> bool:
	return String(_t.audit.result.get("night", "")) in ["dine", "rest", "cart"] and int(_t.audit.result.get("day", -1)) == _t.day


# ── 18:00 · 저녁 · 밤 (C-068) ─────────────────────────

## 창 · 연출이 떠 있나 (그동안 18:00 순서 · 새벽을 미룸)
func _window_open() -> bool:
	return _report_box.visible or _modal_up() or is_instance_valid(_talk) or is_instance_valid(_fx) or is_instance_valid(_cutscene) or is_instance_valid(_map_scene) or is_instance_valid(_departure) or _guide.holds_clock()


## 저녁 · 밤에 매 프레임: 18:00 순서 → 20:00 고백 컷인 → 「출발을 준비할까요?」 (30분마다, C-306) → 06:00 쉰 밤
func _evening() -> void:
	if _day_done or _leaving or _window_open():
		return
	if _t.dusk_day != _t.day:
		if _t.minute >= _t.rules.dusk_minute:
			_dusk()
		return
	if _t.life.festival_today() and not _t.life.confess_seen and _t.minute >= (_t.rules.confession_hour - 6) * 60:
		_t.life.confess_seen = true
		_play_confessions(_t.life.confessed.duplicate(), 0)
		return
	if _t.minute >= TerritoryLogic.NIGHT_END:
		_leaving = true
		_rest_at_home.call_deferred()
		return
	_ask_depart()


## 저녁에 나가겠냐고 묻기 (C-306): 다음에 물을 분 · 물은 날 · 오늘은 그만 묻기
var _ask_at: int = 0
var _ask_day: int = -1
var _ask_off: bool = false
## 횃불이 켜지고 잠깐 뒤에 물음 (서장 첫 식사 한 줄이 먼저, _dusk)
const ASK_WAIT_MS: int = 1500
var _ask_after_ms: int = 0
## 테스트가 저녁을 그대로 지나가게 끔
static var ask_depart_on: bool = true


## 18:00 순서가 끝나면 「출발을 준비할까요?」 → 예 = 바로 출발, 아니오 = 영지에 남고 30분 뒤 다시. 서장의 사냥 밤은 나가는 것만
func _ask_depart() -> void:
	if not ask_depart_on or not departure_shown() or _to_dawn or GameState.guide_busy() or _portal_after_report or Time.get_ticks_msec() < _ask_after_ms:
		return
	if _ask_day != _t.day:
		_ask_day = _t.day
		_ask_at = _t.rules.dusk_minute
		_ask_off = false
	if _ask_off or _t.minute < _ask_at or _run.departure_region(_run.next_night_day()).is_empty():
		return
	if _lord_menu.window.visible or _lord_menu.status.visible or _mode != Mode.SELECT:  # 무언가 하는 중이면 끝난 뒤
		return
	_ask_at = int(_t.minute) + _t.rules.depart_ask_minutes
	_hud.close_popup()
	if must_depart():
		ConfirmBox.ask("해가 졌습니다. 사냥을 나가실 시간입니다.", ["세바스: 말을 준비해 두었습니다, 아가씨. 영지민들은 22:00까지 하던 일을 계속할 겁니다."], Callable(), _portal_go,
			{"no_only": true, "no_text": "출발한다", "no_name": "DepartGo", "locked": true, "extra": [_portal_info()]})
		return
	var quiet := Button.new()  # 오늘은 그만 묻기: 갈림길 · 「출정 가능 ›」로는 언제든 나감
	quiet.name = "DepartQuiet"
	quiet.text = "오늘은 그만 묻기"
	quiet.flat = true
	quiet.focus_mode = Control.FOCUS_NONE
	quiet.add_theme_font_size_override("font_size", 12)
	quiet.add_theme_color_override("font_color", CozyTheme.INK2)
	quiet.tooltip_text = "나가실 때는 갈림길이나 시계 옆 「출정 가능 ›」을 누르시면 됩니다"
	quiet.pressed.connect(func() -> void:
		_ask_off = true
		ConfirmBox.close_any())
	ConfirmBox.ask("출발을 준비할까요?", ["「아니오」면 영지에 남고, %d분 뒤에 다시 여쭙겠습니다." % _t.rules.depart_ask_minutes], _portal_go, Callable(),
		{"yes_name": "DepartGo", "no_name": "DepartLater", "extra": [_portal_info()], "after": [_portal_links(), quiet]})


## 서장에서 꼭 나가야 하는 밤인가 (C-306): 낮 할 일을 다 했고 다음 단계가 「출발」. 쉬기 · 새벽까지 넘기기가 없음
func must_depart() -> bool:
	return _run != null and _run.oath_story and _run.opening != null and String(_run.opening.current(false).get("id", "")) in ["p_depart", "p_depart2"]


## 18:00 순서 (C-068): ① 영주 식사 (자동) → ② 그날 정해진 일 (사냥꾼의 밤 · 감찰) → ③ 광장 축제 → ④ 갈림길 횃불이 켜짐
func _dusk() -> void:
	_t.dusk_day = _t.day
	_to_dusk = false
	_dusk_busy = true
	_run.dusk_meal()
	var meal: Dictionary = _run.last_meal
	if not meal.is_empty() and not bool(meal.get("lord_fed", true)):
		_log("18:00 세바스: 아가씨, 오늘 밤 드실 피가 모자랍니다. (굶주림)")
	elif not meal.is_empty():
		_log("18:00 영주 식사: 피 %d (남은 피 %d)" % [int(meal.get("eaten", 0)), _t.blood])
	_refresh()
	if not meal.is_empty() and bool(meal.get("lord_fed", true)) and _run.opening != null and _run.opening.active() and not _run.field_flags.has("first_meal_told"):
		_run.field_flags["first_meal_told"] = true  # 서장 첫 식사 (C-150): 피 칸이 붉게 3번 · 세바스 한 줄 ([혼자 하기]도)
		_hud.flash_cell("blood")
		var left: int = _t.blood
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if is_instance_valid(self):
				var days: int = left / maxi(_t.lord_meal(), 1)
				var word: String = "하루도 못 갈" if days <= 0 else (DAY_WORDS[days] if days < DAY_WORDS.size() else "%d일" % days)
				GameState.first_guide.say([FIRST_MEAL_LINE % [left, word]] as Array[String]))
	if RunState.hunt_on and not _run.is_quiet_day() and _run.hunters_due():  # 사냥꾼의 밤 (C-050): 출발 준비 화면이 저절로
		_portal_after_report = false
		_run.hold_hunters()
		_leaving = true
		_leave_by_gate.call_deferred(true)
		return
	if _t.audit.due():  # 7일 제국 감찰 (C-030)
		_first_ui.show_audit(_after_audit)
		return
	_dusk_festival()


## 감찰 뒤: 감찰관이 묵으면 그 밤은 새벽까지 넘김 (사냥 없음), 몰래 사냥이면 갈림길
func _after_audit() -> void:
	_report_box.visible = false
	if _audit_stay():
		_portal_after_report = false
		_log("세바스: 오늘 밤은 손님방에 감찰관이 묵습니다. 관 속에서 얌전히 계시지요. (새벽까지 넘깁니다)")
		_start_dawn_skip()
		return
	_open_gate()


## ③ 광장 축제 굴리기 → 오픈 연출 → (처음이면 세바스 안내) → 질문
func _dusk_festival() -> void:
	if not _t.life.roll_festival():
		_open_gate()
		return
	var table: FestivalTable = _t.life.festival_table()
	var plaza: Dictionary = _plaza()
	if not plaza.is_empty():
		_grid.focus_cell(_t.center_of(plaza))
	var short: bool = _t.life.festival_count > 0
	_play_fx(func(fx: FestivalFx) -> void:
		fx.play_open(_plaza_screen(), table.lanterns, table.fireworks, table.open_short_seconds if short else table.open_seconds, short),
		func() -> void: GameState.first("first_festival", null, _ask_festival))


## 축제 질문 (세바스 대화창): [열어 준다] / [오늘은 안 된다]
func _ask_festival() -> void:
	var table: FestivalTable = _t.life.festival_table()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	var lines: Array[String] = [table.question]
	_talk.setup(lines, [{"name": "FestivalYes", "text": "열어 준다 (저울 +%d)" % _t.rules.scale_festival, "main": true}, {"name": "FestivalNo", "text": "오늘은 안 된다", "main": false}])
	_talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		_talk = null
		if choice == "FestivalYes":
			_log("세바스: " + table.yes_line)
			_log(_t.life.open_festival())
			_refresh()
			_open_gate()
		else:
			_log("세바스: " + table.no_line)
			_play_fx(func(fx: FestivalFx) -> void: fx.play_fall(_plaza_screen(), table.lanterns), _open_gate))
	layer.add_child(_talk)


## 할 일 상자의 「에버른 가 공부」 줄: 누르면 바로 세바스 대화창으로 공부 시작. 지금 못 하면 까닭을 한 줄로
func _press_study() -> void:
	var why: String = "낮에만" if _day_done else _t.audit.study_block(_t.day)
	if why != "":
		_prompt.text = "에버른 가 공부: %s" % why
		return
	open_study()


## 에버른 가 공부 (C-136, 할 일 상자 · 서재 → 세바스 대화창): 안 외운 장 하나를 묻고 보기 셋 → 맞히면 외움 ✓, 틀리면 내일 다시
func open_study() -> void:
	var card: String = _t.audit.study_card()
	if card == "" or _t.audit.study_block(_t.day) != "" or is_instance_valid(_talk):
		return
	var s: Dictionary = AuditLogic.STUDY[card]
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	var lines: Array[String] = ["에버른 가 공부입니다, 아가씨. 감찰관은 서류와 다른 말 한마디를 기다립니다. (%s · %d/3)" % [String(s.title), _t.audit.studied.size()], String(s.q)]
	var choices: Array = []
	for i in (s.options as Array).size():
		choices.append({"name": "Study_%d" % i, "text": String(s.options[i]), "main": false})
	_talk.setup(lines, choices)
	_talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		_talk = null
		var picked: String = String(s.options[int(choice.get_slice("_", 1))]) if choice.begins_with("Study_") else ""
		var said: Array[String] = _t.audit.study(card, picked, _t.day)
		for line in said:
			_log(line)
		_refresh()
		_show_study_result(card, said))
	layer.add_child(_talk)


## 공부 답을 고른 바로 뒤: 같은 대화창으로 「정답 · 틀림」 → 그 장의 한마디. 클릭하면 닫힘
func _show_study_result(card: String, said: Array[String]) -> void:
	var title: String = String(AuditLogic.STUDY[card].title)
	var lines: Array[String] = []
	if _t.audit.studied.has(card):
		lines.append("{smile} 정답입니다, 아가씨! (%s · 외움 %d/3)" % [title, _t.audit.studied.size()])
	else:
		lines.append("{worried} 틀렸습니다, 아가씨. 내일 다시 여쭙겠습니다. (%s)" % title)
	for line in said:
		var parts: PackedStringArray = line.split(": 「", true, 1)
		if parts.size() == 2:  # 「세바스: 「…」」 → 대화창 이름 줄
			lines.append(("" if parts[0] == "세바스" else "[%s] " % parts[0]) + parts[1].trim_suffix("」"))
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	_talk.setup(lines)
	_talk.chosen.connect(func(_choice: String) -> void:
		layer.queue_free()
		_talk = null
		_refresh())
	layer.add_child(_talk)


## 4일 새벽 「남작의 사자」 (C-136): 새벽 소식 · 면접 · 알현 창이 다 닫힌 뒤 한 번. 세바스 대화창 (이름 줄 [사자])
func _check_baron_envoy() -> void:
	if _t.day != _t.rules.audit_envoy_day or _t.audit.envoy_choice != "" or _day_done or _leaving:
		return
	if not _calm():  # 안내 고리 · 영주 메뉴를 보는 중엔 기다림 (C-231)
		return
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	var lines: Array[String] = ["{worried} 아가씨, 동쪽에서 말 탄 사람이 왔습니다. 케일 남작의 문장을 달았군요.",
		"[사자] 케일 남작님의 말씀이오. 이 마을은 본디 케일 남작령이다. 감찰청에 무단 정착과 도망 농노를 숨긴 죄로 고발했으니, 7일에 끝장날 줄 알라. 도망 농노도 돌려보내라."]
	if _run.oath_story:  # C-260: 등불 이야기의 첫 씨앗
		lines.append("[사자] 남작님께서는 이웃의 등불이 밤마다 꺼져 있는 것을 걱정하십니다.")
	lines.assign(lines.map(_run.story_text))
	_talk.setup(lines, [{"name": "EnvoyPolite", "text": "정중히 돌려보낸다", "main": true}, {"name": "EnvoyBold", "text": "「병약한 영애」가 직접 나선다 (의심 +%d)" % _t.rules.audit_envoy_bold_suspicion, "main": false}])
	_talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		_talk = null
		for line in _t.audit.meet_envoy("bold" if choice == "EnvoyBold" else "polite"):
			_log(line)
		_refresh())
	layer.add_child(_talk)


## 상인 방문 (C-086 1장 · C-189): 연구 「장사」가 끝나면 바로 (다른 창이 다 닫히고 도구를 안 쥔 때), 「나중에」 뒤엔 그날 아침 (07:00 전)
func _check_merchant() -> void:
	if _day_done or _leaving or _mode != Mode.SELECT or not _t.shop.visit_due():
		return
	if _t.shop.state == "later" and _minute - TerritoryHud.DAY_START >= 60.0:
		return
	if not _calm():  # 안내 고리 · 영주 메뉴를 보는 중엔 기다림 (C-231)
		return
	_ask_merchant()


## 상인 대화창 (세바스 대화창 틀, 이름 줄 [상인]): [좋다] / [나중에] → 3일 뒤 다시 (상점은 어느 쪽이든 지을 수 있음)
func _ask_merchant() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	var lines: Array[String] = ["{smile} 영주님, 갈림길에 짐 보따리를 진 상인이 찾아왔습니다.",
		"[상인] 이 영지, 사람 냄새가 제법 나는군요. 장사가 되겠습니다. 영주님, 작은 가게 하나만 지어 주시면 안 되겠습니까? 재료 절반은 제가 대지요."]
	_talk.setup(lines, [{"name": "ShopYes", "text": "좋다", "main": true}, {"name": "ShopLater", "text": "나중에", "main": false}])
	_talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		_talk = null
		if choice == "ShopYes":
			_log(_t.shop.accept_visit())
			_log("상인: 현명하십니다. 다 지어지면 바로 문을 열지요.")
		else:
			_log(_t.shop.postpone_visit())
		_refresh())
	layer.add_child(_talk)


## 상점 화면 (C-086 5장). 문 닫은 시간엔 한 줄만. tab "sell"이면 팔기 탭으로 (넘친 물건 창에서), "deal"이면 의뢰 탭으로 (할 일 상자에서, C-298)
func open_shop(tab: String = "buy") -> void:
	if is_instance_valid(_shop_screen):
		return
	if not _t.shop.is_open():
		_prompt.text = "문이 닫혔습니다. 내일 아침에 오시지요."
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30  # 넘친 물건 창 · 안내 고리보다 위, 확인 창(90)보다 아래
	add_child(layer)
	_shop_screen = ShopScreen.new()
	_shop_screen.bright = true  # 낮 영지 상점 (C-216)
	_shop_screen.setup(_t, tab)
	_shop_screen.traded.connect(func() -> void:
		_run.collect_bought_gear()
		_refresh())
	_shop_screen.said.connect(_log)  # 납품 계약 (C-187)
	_shop_screen.closed.connect(func() -> void:
		layer.queue_free()
		_shop_screen = null
		if _modal_kind == "overflow":
			_show_overflow()
		_refresh())
	layer.add_child(_shop_screen)



## 창고 창 (C-140): 상점처럼 영지 위에 (CanvasLayer 30), 열려 있는 동안 시계 멈춤. 여는 곳 = 창고 건물 창 [창고] 탭 (C-188) · 영주 집 보관함 · 자원 바 · I 키
func open_storage(tab: String = "") -> void:
	if is_instance_valid(_storage_screen):
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_storage_screen = StorageWindow.new()
	_storage_screen.setup(_t, tab)
	_storage_screen.changed.connect(_refresh)
	_storage_screen.closed.connect(func() -> void:
		layer.queue_free()
		_storage_screen = null
		_refresh())
	_storage_screen.shop_requested.connect(func() -> void:
		_storage_screen.close()
		open_shop("sell"))

	layer.add_child(_storage_screen)
	GameState.first("first_storage", "StorageTab_drop")  # 처음 엶 (고리 = [버리기] 탭)


## 금고 창 (C-205): 자원 바의 금화 칸
func open_vault() -> void:
	if _windows_up() or _report_box.visible or _guide.hard_active():
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_vault_screen = VaultWindow.new()
	_vault_screen.setup(_t, _day_done)
	_vault_screen.changed.connect(_refresh)
	_vault_screen.closed.connect(func() -> void:
		layer.queue_free()
		_vault_screen = null
		_refresh())
	layer.add_child(_vault_screen)


## 영지 위 가운데 창이 열려 있나 (금고 · 창고 · 대장간 · 일지 · 퀘스트 보상 · 낮 지도): 시계 멈춤 · 키는 그 창이
func _windows_up() -> bool:
	return is_instance_valid(_vault_screen) or is_instance_valid(_storage_screen) or is_instance_valid(_journal) or is_instance_valid(_quest_reward) or is_instance_valid(_research_screen) or is_instance_valid(_smithy_screen) or is_instance_valid(_map_scene) or is_instance_valid(_day_map)


## 저절로 나오는 것 (연출 · 사자 · 상인 · 유품 글 장면)을 지금 시작해도 되나 (C-231): 창 · 연출 · 안내 (대화창 · 고리 · 기다리는 줄) · 하는 일이 하나도 없을 때만
func _calm() -> bool:
	if _modal_up() or _report_box.visible or _windows_up() or is_instance_valid(_shop_screen) or (_lord_menu != null and _lord_menu.is_open()):
		return false
	if is_instance_valid(_cutscene) or is_instance_valid(_talk) or is_instance_valid(_fx) or is_instance_valid(_map_scene) or is_instance_valid(_departure):
		return false
	var fg: FirstGuide = GameState.first_guide
	if GameState.guide_busy() or (fg != null and (fg.ringing() or fg.waiting())) or (_guide != null and _guide.hard_active()):
		return false
	return _mode == Mode.SELECT and not _in_cellar and not _leaving and not _day_done


## 지도 위 연출을 시작할 때 (C-231): 영주 메뉴 · 안내 고리를 치움 (끝나도 남아 있지 않게). 기다리던 안내는 그대로
func _clear_for_scene() -> void:
	if _lord_menu != null:
		_lord_menu.close()
	if GameState.first_guide != null:
		GameState.first_guide.stop_ring()


# ── 지하실 지도 · 연구 창 (C-154, territory.md 「지하실 지도」 · screens.md) ─────

## 지하실이 열릴 때 (C-188 · C-231): 서장을 따라 하고 있으면 칙령 장착 (p_edict) 뒤 · 아니면 09:00부터, 화면이 빌 때 (_calm) 지도 위 연출 「관과 책상」.
## 연출이 없는 판은 2일 06:00 알림 한 줄만
func _cellar_check() -> void:
	if _run == null or _day_done or not _run.cellar_due():
		return
	if _run.cellar_scene_due():
		var ready: bool = _run.opening.is_done("p_edict") or _t.minute >= _t.rules.cellar_scene_latest_minute
		if _run.oath_story:  # 새 이야기 (C-267): 2일 낮 창고를 놓은 뒤, 「농사」 연구로 이어짐
			ready = _run.opening.is_done("p_storage")
		if not _calm() or not ready:
			return
		if _run.oath_story:
			_set_speed(1)
		_t.research.open_cellar(_t)
		_play_coffin_desk()
		return
	if _modal_up() or _report_box.visible or is_instance_valid(_cutscene) or is_instance_valid(_talk) or GameState.guide_busy() or is_instance_valid(_map_scene) or _windows_up():
		return
	_t.research.open_cellar(_t)
	_cellar_opened_line()


func _cellar_opened_line() -> void:
	var line: String = "영주 집: 지하실이 열렸습니다"
	_log(line)
	_prompt.text = line
	_refresh()


## 지도 위 연출 「관과 책상」 (data/scenes/coffin_desk.tres): 끝나면 (Esc 포함) 지하실 지도에서 그대로 조작
func _play_coffin_desk() -> void:
	_clear_for_scene()
	_close_selection()
	_tabs.toggle("")
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	_map_scene = MapCutscene.new()
	_map_scene.name = "MapCutscene"
	_map_scene.setup(self, load("res://data/scenes/coffin_desk.tres") as CutsceneData)
	_map_scene.finished.connect(func() -> void:
		layer.queue_free()
		_map_scene = null
		_cellar.show_desk = true
		_cellar.show_sebas = true
		_cellar.actors.clear()
		_cellar.props.clear()
		_cellar.tone = Color(0, 0, 0, 0)
		_people.visible = true
		if not _in_cellar:
			enter_cellar()
		_cellar_exit.visible = true
		_cellar.glow("desk")
		_cellar_opened_line()
		if not _t.research.visited:
			_t.research.visited = true
			_say_bubble("먼지는 좀 털어 두었습니다. 쥐는… 곧 털겠습니다."))
	layer.add_child(_map_scene)


## 지도 위 연출 아무거나 (C-209 감찰관): 단계표를 재생하고 끝나면 then
func play_map_scene(data: CutsceneData, then: Callable) -> void:
	_clear_for_scene()
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	_close_selection()
	_tabs.toggle("")
	if _in_cellar:
		leave_cellar()
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	_map_scene = MapCutscene.new()
	_map_scene.name = "MapCutscene"
	_map_scene.setup(self, data)
	_ui_root.visible = false  # 연출 중엔 자원 바 · 할 일 · 아래 바를 숨김
	_map_scene.finished.connect(func() -> void:
		_ui_root.visible = true
		layer.queue_free()
		_map_scene = null
		_people.visible = true
		_look_free = false
		_refresh()
		then.call())
	layer.add_child(_map_scene)


## 「승급 의식」 버튼 (영주 집 창 · 왼쪽 위 문장 메뉴가 같이 부름, C-308): 승급하고, 단계가 올랐으면 연출
func do_stage_up() -> void:
	var from: int = _t.stage
	_log(_t.stage_up())
	_refresh()
	if _t.stage > from:
		play_stage_up(from)


## 승급 연출 (C-210 · C-308): 땅은 이미 열렸고, 숲이 물러나고 영주 집이 다시 지어지는 모습만 보여 줌. 끝나면 보던 확대로.
## _land_fx: from 앞 단계 · t 숲이 걷힌 정도 · cross 이정표 · house 성 짓기 (모두 0 ~ 1) · sec 숲이 걷히는 초 ·
##   d0 · d1 빛 물결의 처음 · 끝 거리 (새로 열리는 칸의 wave_distance 최소 · 최대) · floor 옛 숲 바닥 그림 · sinks 꺼질 나무 목록
func play_stage_up(from: int) -> void:
	if _t.map.land.is_empty():
		return
	var zoom: float = _grid.zoom_px
	_land_fx = {"from": from, "t": 0.0, "cross": 0.0, "house": 0.0, "sec": StageUpScene.LAND_SECONDS}
	_land_fx.merge(stage_up_fx(_t, from))
	play_map_scene(StageUpScene.data(_t, from), func() -> void:
		_land_fx = {}  # 꺼질 나무 목록 · 옛 숲 바닥 그림도 여기서 놓아줌
		_grid.shake = Vector2.ZERO
		_grid.set_zoom(zoom, _grid.size / 2.0))


## 승급 연출 준비 (한 번만): 빛 물결의 처음 · 끝 거리, 옛 숲 바닥, 꺼질 나무.
## 꺼지는 것은 「어두운 숲」을 그린 나무뿐 — 새 땅에 원래 있는 진짜 나무 (F) 자리의 숲 나무는 뺌 (어두운 진짜 나무가 그 자리를 대신하고, 남음)
static func stage_up_fx(t: TerritoryLogic, from: int) -> Dictionary:
	var d0: float = INF
	var d1: float = 0.0
	var size: Vector2i = t.map.size()
	for y in size.y:
		for x in size.x:
			if t.map.land_stage(Vector2i(x, y)) == t.stage:
				var d: float = GridView.wave_distance(t, Vector2(x, y))
				d0 = minf(d0, d)
				d1 = maxf(d1, d)
	if d0 == INF:
		d0 = 0.0
	var sinks: Array[Dictionary] = []
	for tree: Dictionary in LandArt.forest_trees(t.map, from):
		var cell: Vector2i = tree.cell
		if t.map.land_stage(cell) != t.stage:
			continue
		var real: bool = false
		for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			real = real or t.base_ground(cell + off) == "F"
		if real:
			continue
		var sink: Dictionary = tree.duplicate()
		sink.dist = GridView.wave_distance(t, Vector2(cell) + Vector2(0.5, 0.5))
		sinks.append(sink)
	return {"d0": d0, "d1": d1, "floor": LandArt.forest_floor(t.map, from), "sinks": sinks}


## 연출이 장면을 바꿈 ("cellar" · "territory"), 지하실 연출 상태 (연구대 · 세바스 숨김)
func cutscene_view(to: String) -> void:
	if to == "cellar":
		_cellar.show_desk = false
		_cellar.show_sebas = false
		enter_cellar()
	else:
		leave_cellar()


## 영주 집 창 [지하실] → 지하실 지도 (짓기 UI 숨김 · 시계는 그대로). research = 바로 연구 창
func enter_cellar(research: bool = false) -> void:
	if not _t.research.open:
		return
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	_tabs.toggle("")
	_close_selection()
	_cellar.setup(_t.research, _t.castle)
	_in_cellar = true
	_grid.visible = false
	_cellar.visible = true
	_cellar.center()
	_set_build_ui(false)
	if _cellar_exit == null:
		_cellar_exit = Button.new()
		_cellar_exit.name = "CellarExit"
		_cellar_exit.text = "영지로"
		_cellar_exit.focus_mode = Control.FOCUS_NONE
		_cellar_exit.custom_minimum_size = Vector2(110, 34)
		_cellar_exit.pressed.connect(leave_cellar)
		_ui_root.add_child(_cellar_exit)
	_cellar_exit.position = Vector2(get_viewport_rect().size.x / 2.0 - 55.0, 64.0)
	_cellar_exit.visible = not is_instance_valid(_map_scene)
	_fade_in()
	if not _t.research.visited and not is_instance_valid(_map_scene):
		_t.research.visited = true
		_say_bubble("먼지는 좀 털어 두었습니다. 쥐는… 곧 털겠습니다.")
	if research:
		open_research()
	_refresh()


## [영지로] · 계단 → 영지 지도, 카메라는 영주 집 위
func leave_cellar() -> void:
	if not _in_cellar:
		return
	_in_cellar = false
	_cellar.visible = false
	_cellar.selected = ""
	_grid.visible = true
	if _cellar_exit != null:
		_cellar_exit.visible = false
	if is_instance_valid(_wall_box):
		_wall_box.queue_free()
	if _side_view == "prison":
		_close_selection()
	_set_build_ui(true)
	_grid.focus_cell(_t.castle_center())
	_fade_in()
	_refresh()


## 짓기 버튼 · 건축 카드 창 · 할 일 상자 · 급한 일 줄 (지하실에선 숨김)
func _set_build_ui(on: bool) -> void:
	if _tabs.dock_panel != null:
		_tabs.dock_panel.visible = on
	if _tabs.build_panel != null and not on:
		_tabs.build_panel.visible = false
	if _tabs.road_bar != null and not on:
		_tabs.road_bar.visible = false
	if _tabs.urgent != null and not on:
		_tabs.urgent.visible = false
	_todo_panel.visible = on and not _select_panel.visible


## 장면 전환: 짧게 어두워졌다 밝아짐
func _fade_in() -> void:
	if not is_inside_tree():
		return
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 1)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(shade)
	_ui_root.move_child(shade, 0)
	var tw := shade.create_tween()
	tw.tween_property(shade, "color:a", 0.0, 0.35)
	tw.tween_callback(shade.queue_free)


## 세바스 말풍선 (알림 줄 위, 시계 안 멈춤)
func _say_bubble(text: String) -> void:
	(_unlock_bubble.get_child(0) as Label).text = "세바스: " + text
	_unlock_bubble.visible = true
	_unlock_bubble_left = UNLOCK_BUBBLE_SECONDS


func _on_cellar_object(id: String) -> void:
	if is_instance_valid(_map_scene):
		return
	match id:
		"stairs":
			leave_cellar()
		"jail":
			_cellar.selected = "jail"
			_open_view("prison")
		"desk":
			open_research()
		"wall":
			_show_wall_box()
		"jar", "altar", "ash":
			_show_facility_box(id)


## 연구 창: 가운데 큰 창 (시계 멈춤)
func open_research() -> void:
	if _windows_up() or not _t.research.open:
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_research_screen = ResearchWindow.new()
	_research_screen.setup(_t, _run != null and _run.day_map_open())
	_research_screen.changed.connect(_refresh)
	_research_screen.map_wanted.connect(open_material_map)
	_research_screen.closed.connect(func() -> void:
		layer.queue_free()
		_research_screen = null
		_refresh())
	layer.add_child(_research_screen)


## 대장간 창 (C-278): 가운데 큰 창 (시계 멈춤). 여는 곳 = 대장간 건물 창 [제작하기] · 할 일 「송곳니 목걸이」 (전용 탭)
func open_smithy(tab: String = "gear") -> void:
	if _windows_up() or _t.smithy().is_empty():
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_smithy_screen = SmithyScreen.new()
	_smithy_screen.setup(_t, _run, tab, order_end(), _day_done)
	_smithy_screen.changed.connect(_refresh)
	_smithy_screen.closed.connect(func() -> void:
		layer.queue_free()
		_smithy_screen = null
		_refresh())
	_smithy_screen.made_exclusive.connect(func(data: ExclusiveData) -> void:  # 벼리는 장면은 대장간 화면이 보여 줌 (C-306). 여기서는 기록만
		_log("%s의 「%s」 완성. 세바스: 「%s」" % [data.owner_name, data.display_name, data.sebas])
		_refresh())
	_smithy_screen.show_exclusive.connect(func(data: ExclusiveData) -> void:  # [착용 모습 보기]: 창을 닫고 그 동료의 상태창으로 (C-264)
		_smithy_screen.close()
		_refresh()
		_show_exclusive(data))
	_smithy_screen.seat_wanted.connect(func() -> void:
		_smithy_screen.close()
		_seat_smith())
	layer.add_child(_smithy_screen)


## 대장간 건물 창을 열고 빈 주인 칸 「+」를 깜빡임 (C-281)
func _seat_smith() -> void:
	var b: Dictionary = _t.smithy()
	if b.is_empty():
		return
	_flash_if_seats(b)
	_focus_building(int(b.uid))
	_select_scroll.scroll_vertical = 0  # [제작하기]까지 굴려 둔 창이어도 맨 위의 「+」가 보이게


## 무너진 벽 작은 창 (C-331): 연구 「지하실 증축」으로 치운다는 한 줄만 (값 · 버튼 없음)
func _show_wall_box() -> void:
	if is_instance_valid(_wall_box):
		_wall_box.queue_free()
	_cellar.selected = "wall"
	_wall_box = overlay_panel(0.95)
	_wall_box.name = "CellarWallBox"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_wall_box.add_child(col)
	var label := Label.new()
	var expand: ResearchData = ResearchLogic.data(ResearchLogic.EXPAND)
	if _t.research.current == expand.id:
		label.text = "무너진 벽 — 세바스가 치우고 있어요 (남은 %d시간)" % _t.research.hours_left()
	elif _t.stage < expand.need_stage:
		label.text = "무너진 벽 — 영지 %d단계부터 연구 「%s」으로 치워요" % [expand.need_stage, expand.display_name]
	else:
		label.text = "무너진 벽 — 연구대에서 「%s」을 연구하면 치워져요" % expand.display_name
	col.add_child(label)
	var close := Button.new()
	close.text = "닫기"
	close.pressed.connect(func() -> void:
		_cellar.selected = ""
		_wall_box.queue_free())
	col.add_child(close)
	_ui_root.add_child(_wall_box)
	_wall_box.position = _cellar.cell_to_screen(Vector2(CellarView.SPOTS.wall.position) + Vector2(1.2, 0))


## 지하실로 내려가 피의 제단 창을 엶 (영주 상태창 · 문장 메뉴 [영주 각성], C-201)
func open_altar() -> void:
	if _t.research.facility_level("altar") == 0:
		return
	if not _in_cellar:
		enter_cellar()
	_show_facility_box("altar")


## 지하실 시설 작은 창 (C-201): 이름 · 지금 효과 · 다음 레벨 연구. 제단이면 [각성한다]
func _show_facility_box(id: String) -> void:
	if is_instance_valid(_wall_box):
		_wall_box.queue_free()
	var r: ResearchLogic = _t.research
	var level: int = r.facility_level(id)
	if level == 0:
		return
	_cellar.selected = id
	_wall_box = overlay_panel(0.95)
	_wall_box.name = "CellarFacilityBox"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_wall_box.add_child(col)
	var line := func(text: String, size: int, color: Color) -> void:
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		col.add_child(l)
	var now: ResearchData = ResearchLogic.facility_data(id, level)
	line.call("%s · %d레벨" % [now.display_name, level], 16, MoonTheme.SILVER_HI)
	line.call(now.note, 13, MoonTheme.INK)
	var next: ResearchData = ResearchLogic.facility_data(id, level + 1)
	if next != null:
		line.call("다음: 연구 「%s」 — %s%s" % [next.display_name, next.note, " · 영지 %d단계" % next.need_stage if next.need_stage > _t.stage else ""], 12, MoonTheme.INK2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if id == "altar" and _run != null:
		var cost: int = _run.awaken_cost()
		var block: String = _run.awaken_block_reason()
		if cost > 0:
			line.call("각성 %d/3 → %s" % [_run.awakening + 1, RunState.AWAKEN_TEXT[_run.awakening]], 13, MoonTheme.INK)
			line.call(block if block != "" else "피 %d (지금 %d)" % [cost, _t.blood], 12, MoonTheme.BLOOD_HI if block != "" else MoonTheme.DONE)
		else:
			line.call("각성 3/3 · 다 했어요", 13, MoonTheme.DONE)
		var awaken := Button.new()
		awaken.name = "AltarAwaken"
		awaken.text = "각성한다"
		awaken.disabled = block != ""
		awaken.pressed.connect(func() -> void:
			var before: int = _run.awakening
			_log(_run.awaken())
			if _run.awakening > before:
				_cellar.pillar()
			_refresh()
			_show_facility_box("altar"))
		row.add_child(awaken)
	col.add_child(row)
	var close := Button.new()
	close.name = "FacilityClose"
	close.text = "닫기"
	close.pressed.connect(func() -> void:
		_cellar.selected = ""
		_wall_box.queue_free())
	row.add_child(close)
	_ui_root.add_child(_wall_box)
	var spot: Rect2i = CellarView.SPOTS[id]
	var at: Vector2 = _cellar.cell_to_screen(Vector2(spot.end.x + 0.2, spot.position.y))
	var room: Vector2 = get_viewport_rect().size - _wall_box.get_combined_minimum_size() - Vector2(8, 8)
	_wall_box.position = Vector2(clampf(at.x, 8.0, maxf(room.x, 8.0)), clampf(at.y, 8.0, maxf(room.y, 8.0)))


## 일지 창 (C-141): J · 할 일 상자 「일지」 · ✦ 줄. start = 서브 id 또는 탭
func open_journal(start: String = "") -> void:
	if _windows_up() or _run == null or _run.quests == null:
		return
	_hud.close_popup()
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_journal = JournalWindow.new()
	_journal.setup(_run, {}, start)
	_journal.changed.connect(_refresh)
	_journal.closed.connect(func() -> void:
		layer.queue_free()
		_journal = null
		_refresh())
	layer.add_child(_journal)


## 밤의 땅 지도 (C-222): 시계 상자의 「지도 (M)」. 보기만 — 이동은 18:00 뒤 갈림길로 나가서
func open_day_map() -> void:
	if _windows_up() or is_instance_valid(_day_map) or _leaving or _report_box.visible or _run == null or not _run.day_map_open():
		return
	_hud.close_popup()
	_add_day_map(30)


## 연구 창의 빨간 재료 → 그 재료를 얻는 칸을 보이는 낮 지도 (C-318): 연구 창 위에 열리고, 닫으면 연구 창이 그대로
func open_material_map(material: String, want: int) -> void:
	if not is_instance_valid(_research_screen) or is_instance_valid(_day_map) or _run == null or not _run.day_map_open():
		return
	_research_screen.set_process_unhandled_key_input(false)  # Esc가 아래 연구 창을 먼저 닫지 않게
	_add_day_map(31, material, want)
	_day_map.closed.connect(func() -> void:
		if is_instance_valid(_research_screen):
			_research_screen.set_process_unhandled_key_input(true))


func _add_day_map(layer_index: int, material: String = "", want: int = 0) -> void:
	var layer := CanvasLayer.new()
	layer.layer = layer_index
	add_child(layer)
	var dim := ColorRect.new()  # 지도 (1152×648 비율) 밖에 남는 곳
	dim.color = Color(0.03, 0.03, 0.05)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	_day_map = DayMapWindow.new()
	_day_map.setup(_run, _t.dusk_day == _t.day, material, _t.amount_of(material) if material != "" else 0, want)
	_day_map.closed.connect(func() -> void:
		layer.queue_free()
		_day_map = null
		_refresh())
	layer.add_child(_day_map)


## 8일 아침 감찰 결과 연출을 아직 안 봤나 (C-209: 메인 1장 보상 창보다 먼저)
func _grade_due() -> bool:
	return bool(_t.audit.result.get("done", false)) and not _grade_shown and int(_t.audit.result.day) + 1 == _t.day


## 낮 퀘스트 보상 창 (C-141 6장): 퀘스트 전리품 · 「찾아온 사람들」이 남아 있으면 그 자리에서
func _open_quest_reward() -> void:
	if _windows_up() or _grade_due() or _run == null or not _run.quest_rewards_pending() or _day_done or _report_box.visible or _modal_up() or ConfirmBox.is_open():
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_quest_reward = QuestRewardWindow.new()
	_quest_reward.setup(_run)
	_quest_reward.closed.connect(func() -> void:
		var said: String = _quest_reward.last_note  # C-328: 창과 함께 사라지던 결과 글을 남김
		layer.queue_free()
		_quest_reward = null
		_refresh()
		if said != "":
			_log(said)
			_prompt.text = said)
	_quest_reward.changed.connect(func() -> void: _hud.refresh())
	layer.add_child(_quest_reward)


## 할 일 상자 (C-208): 고정한 서브 (최대 3, 누르면 일지 창 그 서브)
var _wanted_at: int = -1

func _add_quest_lines(box: VBoxContainer) -> void:
	var q: QuestLog = _run.quests
	for id: String in q.pinned_ids():
		var i: Dictionary = q.info(id)
		if i.is_empty():
			continue
		var steps: Array = i.get("steps", [])
		var tip: String = q.side_line(id) + "\n누르면 일지"
		var right: String = String(i.progress)
		if right == "" and not steps.is_empty():
			right = "보기 ›"
		if id == "sq_refugees" and _t.audit.result.is_empty():  # C-308: 무엇을 하라는 말인지 보이게, 누르면 그 사람들
			if _t.day == _t.rules.audit_day and not _t.audit.wanted_seen().is_empty():
				continue  # 7일 아침에는 위의 붉은 줄이 대신
			todo_row(box, "SideTodo_" + id, "쫓기는 피난민 %d명 숨기기" % _t.audit.wanted_people().size(), "감찰 전", CozyTheme.GRAPE, show_wanted, "%d일 감찰관의 수색 명단에 이름이 있는 사람들입니다. 그날 밤 근무나 채집을 시키거나 지하 창고에 숨기면 됩니다.\n누르면 그 사람들을 봅니다" % _t.rules.audit_day)
			continue
		todo_row(box, "SideTodo_" + id, String(i.title), right, CozyTheme.GRAPE, open_journal.bind(id), tip)


## 쫓기는 피난민들을 하나씩 보여 줌 (C-308): 누를 때마다 다음 사람. 그 사람 창이 열림
func show_wanted() -> void:
	var list: Array[Dictionary] = _t.audit.wanted_people()
	if list.is_empty():
		return
	_wanted_at = (_wanted_at + 1) % list.size()
	_log("쫓기는 피난민: " + ", ".join(list.map(func(p: Dictionary) -> String: return "%s (%s)" % [p.name, "숨음" if _t.audit.hidden_from_audit(p) else "눈에 띔"])))
	var home: int = int(list[_wanted_at].home)
	_grid.focus_cell(_t.logistics.door(home if home != 0 else Logistics.CASTLE))
	_select_person("p:%d" % int(list[_wanted_at].id))


## 20:00 고백 컷인 (영주가 영지에 있을 때): 쌍마다 하나씩, 두 번째부터 짧게
func _play_confessions(pairs: Array, i: int) -> void:
	if i >= pairs.size():
		return
	var table: FestivalTable = _t.life.festival_table()
	var a: Dictionary = _t.book.by_id(int(pairs[i][0]))
	var b: Dictionary = _t.book.by_id(int(pairs[i][1]))
	if a.is_empty() or b.is_empty():
		_play_confessions(pairs, i + 1)
		return
	var said: Array = ["저… 할 말이 있어요.", "…저도요."]
	if not table.confess_lines.is_empty():
		said = table.confess_lines[_chatter_rng.randi_range(0, table.confess_lines.size() - 1)]
	var short: bool = i > 0
	_play_fx(func(fx: FestivalFx) -> void:
		fx.play_confess({"name": a.name, "gender": a.gender, "line": said[0]}, {"name": b.name, "gender": b.gender, "line": said[1]},
			table.confess_short_seconds if short else table.confess_seconds, short),
		_play_confessions.bind(pairs, i + 1))


## 연출 하나를 띄움 (CanvasLayer 위, 끝나면 then)
func _play_fx(start: Callable, then: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_fx = FestivalFx.new()
	layer.add_child(_fx)
	start.call(_fx)
	_fx.finished.connect(func() -> void:
		layer.queue_free.call_deferred()
		_fx = null
		if then.is_valid():
			then.call())


## 광장 (완공된 첫 채, 없으면 {})
func _plaza() -> Dictionary:
	for b in _t.buildings:
		if b.id == "plaza" and b.days_left == 0:
			return b
	return {}


## 광장 가운데의 화면 좌표 (없으면 영주 집)
func _plaza_screen() -> Vector2:
	var plaza: Dictionary = _plaza()
	var at: Vector2 = _t.center_of(plaza) if not plaza.is_empty() else _t.castle_center()
	return _grid.global_position + _grid.cell_to_screen(at)


## ④ 갈림길 횃불이 켜짐 (창 없음). 낮에 갈림길 「예」로 빨리 감았으면 바로 출발
func _open_gate() -> void:
	if _baron_evening():  # 새 이야기 (C-260): 마지막 저녁 · 결전 준비를 먼저, 끝나면 다시 여기로
		return
	_dusk_busy = false
	if not _portal_after_report:
		_gate_flare_at = _people._time  # 횃불 화르륵 (C-253)
	_ask_after_ms = Time.get_ticks_msec() + ASK_WAIT_MS
	_log("해가 졌습니다. 갈림길에 횃불이 켜졌습니다.")
	_refresh()
	if _portal_after_report:
		_portal_after_report = false
		_leaving = true
		_portal_go.call_deferred()


var _prep_asked: int = 0


## 해 질 녘의 남작 이야기 (C-260): 바르그를 이긴 뒤 첫 저녁 = 다 함께 먹는 저녁, 10일부터 = 결전 준비 고르기. 띄웠으면 true
func _baron_evening() -> bool:
	if not _run.oath_story or not RunState.hunt_on or _run.is_quiet_day():
		return false
	if BaronPlan.supper_due(_run):
		_run.field_flags["supper12"] = true
		_play_story(BaronScenes.supper(_run), _open_gate)
		return true
	if _prep_asked == _t.day or not BaronPlan.prep_due(_run):
		return false
	_prep_asked = _t.day
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var panel := BaronPrepPanel.new()
	panel.setup(BaronPlan.bond_list(_run))
	_cutscene = panel
	panel.done.connect(func(pick: String) -> void:
		layer.queue_free()
		_cutscene = null
		if pick != "":
			BaronPlan.pick_prep(_run, pick)
			for line: String in BaronPlan.pick_lines(pick):
				_log(line)
		_open_gate())
	layer.add_child(panel)
	return true


## 갈림길 횃불이 켜졌나 (C-068): 18:00 순서 뒤 ~ 04:00, 사냥을 나갈 수 있는 날
func gate_lit() -> bool:
	return RunState.hunt_on and not _run.is_quiet_day() and not _day_done and _t.dusk_day == _t.day and _t.minute < _t.rules.gate_close_minute and not _audit_stay()


## 나갈 시간 표시를 보일까 (C-253): 횃불 · 이정표 빛 · 「출정 가능」 버튼. 18:00 순서 (식사 → 감찰 → 축제)가 다 끝난 뒤부터
func departure_shown() -> bool:
	return gate_lit() and not _dusk_busy


## [새벽까지 ▶▶]를 보일까 (18:00 ~ 06:00, 영지에 남아 있는 동안)
func can_skip_to_dawn() -> bool:
	return not _run.manual_bedtime() and not _day_done and _t.dusk_day == _t.day and not must_depart()


## [해 질 녘까지 ▶▶]를 보일까: 새 이야기 서장에서 낮 할 일을 다 해 다음 단계가 밤 (할 일 줄 「18:00부터 출발 …」)이고, 안내 · 창이 없는 18:00 전
func can_skip_to_dusk() -> bool:
	if _run == null or not _run.oath_story or _run.opening == null or not _run.opening.active() or _run.manual_bedtime():
		return false
	if _day_done or _leaving or _t.dusk_day == _t.day or _t.minute >= _t.rules.dusk_minute or not bool(_run.opening.current(false).get("night", false)):
		return false
	return not _window_open() and not _windows_up() and not is_instance_valid(_shop_screen) and not _witch.visible and not _guide.hard_active() and not GameState.guide_busy()


## [해 질 녘까지 ▶▶] 확인 창: 순간이동 (_fast_to_dusk)이 아니라 감아서 일꾼 · 자원이 차는 것이 보임. 18:00에 멈추고 저절로 나가지는 않음
func ask_skip_to_dusk() -> void:
	if not can_skip_to_dusk() or _to_dusk:
		return
	_hud.close_popup()
	ConfirmBox.ask("해 질 녘까지 넘기시겠습니까?", ["18:00에 멈춥니다. 도중에 일이 생기면 거기서 멈춥니다."],
		_start_dusk_skip, Callable(), {"yes_name": "DuskYes"})


func _start_dusk_skip() -> void:
	_to_dusk = true
	if _speed == 0:
		_set_speed(1)
	_log("해 질 녘까지 넘깁니다 ▶▶")
	_refresh()


## [새벽까지 ▶▶] 확인 창 (공용 확인 창, C-071)
func ask_skip_to_dawn() -> void:
	if not can_skip_to_dawn() or _to_dawn:
		return
	_hud.close_popup()
	ConfirmBox.ask("새벽까지 넘기시겠습니까? 오늘 밤은 나가지 않습니다.", ["쉰 밤: 동료 피로 0 · 부상 회복. 귀환 보상은 없습니다."],
		_start_dawn_skip, Callable(), {"yes_name": "DawnYes"})


## 새벽까지 빨리 감기 (밤 근무 산출은 새벽 정산 그대로). 20:00 고백 컷인이 있으면 한 번 멈춰 보여 줌
func _start_dawn_skip() -> void:
	_to_dawn = true
	if _speed == 0:
		_set_speed(1)
	_log("새벽까지 넘깁니다 ▶▶")
	_refresh()


## 06:00 (나가지 않음) · 감찰관이 묵는 밤: 쉰 밤 → 새벽 영지 (C-068)
func _rest_at_home() -> void:
	if not _day_done:
		for line in _close_day():
			_log(line)
	_run.leave_territory()
	if _run.is_finished():
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	_run.rest_night()
	GameState.field_region_chosen = false
	GameState.save_run()
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


## 갈림길로 나감 (C-068): 하루를 닫고 (나간 시각 기억) → 밤 지도. to_prep · 갈 곳 없음 · 사냥꾼의 밤이면 출발 준비 화면
func _leave_by_gate(to_prep: bool = false) -> void:
	if not _day_done:
		_day_done = true
		_to_dawn = false
		_hud.close_popup()
		_run.leave_by_gate()
	else:
		_run.leave_territory()
	if _run.is_finished():
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	var region: Dictionary = _run.departure_region(_run.current_day())
	if to_prep or region.is_empty() or _run.hunters_due():
		GameState.prep_from_territory = false
		get_tree().change_scene_to_file(GameState.DUSK_SCENE)
		return
	GameState.depart_to_field(region.id)


## 새 게임 오프닝 컷씬 (act1-tutorial.md 0장, 2026-12-08): 장면 4개 + 자막 → 끝나면 오프닝 창 (감찰 소식 · 안내 받을지).
## 대사는 미확정 — 데이터(stage1_field.tres의 opening_lines · opening_scenes)에 있음
func _play_opening() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20  # 안내 고리(10)보다 위
	add_child(layer)
	var test_skip: bool = OpeningCutscene.skip_next  # 화면 테스트가 오프닝을 건너뛰면 글 장면도 건너뜀
	var cut := OpeningCutscene.new()
	_cutscene = cut
	cut.setup(_run.plan.opening_lines, _run.plan.opening_scenes)
	cut.finished.connect(func() -> void:
		layer.queue_free()
		if test_skip or _run.plan.opening_story == "" or not ResourceLoader.exists(_run.plan.opening_story):
			_cutscene = null
			_show_opening()
		else:
			_play_story(load(_run.plan.opening_story), _show_opening))
	layer.add_child(cut)


## 글 장면 창 (C-075, screens.md): 다 보거나 건너뛰면 then. 보는 동안 시계 멈춤 (_cutscene으로 셈)
func _play_story(story: StoryScript, then: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var scene_ui := StoryScene.new()
	scene_ui.setup(story)
	_cutscene = scene_ui
	scene_ui.finished.connect(func() -> void:
		layer.queue_free()
		_cutscene = null
		then.call())
	layer.add_child(scene_ui)


## 오프닝 창 (C-136 「장부에 오르기」): 개간 신청 · 7일 감찰 소식 → 안내를 받을지 → 갈림길 면접
func _show_opening() -> void:
	# 세바스 대화창 (2026-12-09): 화면 아래, 클릭하면 다음 말 → 마지막 말에서 안내를 받을지
	var layer := CanvasLayer.new()
	layer.layer = 20  # 안내 고리(10)보다 위
	add_child(layer)
	var again: bool = int(_pref("guide_games", 0)) > 0  # 두 번째 게임부터는 「혼자 하기」가 앞
	var yes: Dictionary = {"name": "GuideYes", "text": "안내 받기 ▶", "main": not again}
	var no: Dictionary = {"name": "GuideNo", "text": "혼자 하기 ▶", "main": again}
	_talk = SebasDialog.new()
	_talk.setup(SEBAS_OPENING, [no, yes] if again else [yes, no])
	_talk.chosen.connect(func(choice: String) -> void:
		layer.queue_free()
		_talk = null
		_set_pref("guide_games", int(_pref("guide_games", 0)) + 1)
		_guide.set_on(choice == "GuideYes")
		_run.dawn_pending = false
		_t.gate.open_today()  # C-076: 1일 떠돌이는 아침엔 아직 안 옴 (건설부터). 온 사람은 종이 알림 (C-220)
		_report_box.visible = false
		_refresh())
	layer.add_child(_talk)

## 갈림길 면접 (screens.md ⑲, C-020 ⑥): 갈림길 종을 누르면 (C-220). 끝나면 영지로
func _show_gate() -> void:
	_run.dawn_pending = false
	if _t.day == 1 and _t.guide_on:
		GameState.guide_mark("first_interview")  # 1일은 꼭 따라가기 ①이 대신 (C-061)
	GameState.first("first_interview", null, func() -> void: _first_ui.show_gate(_after_gate))


## 1일 첫 면접 뒤는 「장부에 오르기」 대화 (C-150) → 바로 영지 (꼭 따라가기가 이어서 안내, C-061)
func _after_gate() -> void:
	if _t.day == 1 and not _t.audit.ledger_told and not _run.oath_story:  # 새 이야기 (C-228)는 2일 식당 뒤 (_opening_check)
		_show_ledger(_after_gate)
		return
	_report_box.visible = false  # 알현은 새벽 결산 뒤에 이미 봄 (C-220)
	_refresh()

## 「장부에 오르기」 대화창 (C-136 · C-150): 세바스 대화창 · 시계 멈춤 → 이름 칸 「잿불 마을」 · 할 일 「감찰 D-n」이 켜짐
func _show_ledger(then: Callable) -> void:
	var hans: bool = _t.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == "한스")
	var lines: Array[String] = SEBAS_LEDGER.duplicate()
	lines.append(LEDGER_HANS if hans else LEDGER_SELF)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_talk = SebasDialog.new()
	_talk.name = "LedgerTalk"
	_talk.setup(lines)
	_talk.chosen.connect(func(_choice: String) -> void:
		layer.queue_free()
		_talk = null
		_t.audit.ledger_told = true
		_log("세바스가 에버른 가 증서와 개간 신청서를 %s 케일 성읍 감찰청으로 보냈습니다." % ("한스에게 맡겨" if hans else "직접 들고"))
		_refresh()
		then.call())
	layer.add_child(_talk)


## 처음 하는 일 안내 하나 (C-061): 탭 · HUD처럼 화면 없이 테스트하는 스크립트는 GameState를 직접 못 불러 여기로
func guide_first(id: String, ring: Variant = null) -> void:
	GameState.first(id, ring)

## 해 질 녘 갈림길 횃불이 켜짐이고 사냥을 나갈 수 있나 (처음 안내 first_departure, C-061)
func portal_open() -> bool:
	return gate_lit() and not _report_box.visible and not _modal_up()


## 갈림길 (포탈)의 화면 사각형
func portal_rect() -> Rect2:
	var r: Rect2i = _t.map.portal_rect()
	if not _t.map.crossroads.is_empty():
		r = r.merge(Rect2i(r.position + Vector2i(-1, -1), Vector2i(3, 2)))  # 이정표 그림은 갈림길 칸보다 왼쪽 · 위로 나와 있음 (C-210)
	var a: Vector2 = _grid.global_position + _grid.cell_to_screen(Vector2(r.position))
	var b: Vector2 = _grid.global_position + _grid.cell_to_screen(Vector2(r.end))
	return Rect2(a, Vector2.ZERO).expand(b)


## 면접 종의 화면 사각형 (그림이 칸 위로 솟은 만큼 위로, C-220). 종이 없는 지도면 갈림길
func bell_rect() -> Rect2:
	var r: Rect2i = _t.map.bell_rect()
	if r.size == Vector2i.ZERO:
		return portal_rect()
	var a: Vector2 = _grid.global_position + _grid.cell_to_screen(Vector2(r.position) - Vector2(0, 1))
	var b: Vector2 = _grid.global_position + _grid.cell_to_screen(Vector2(r.end))
	return Rect2(a, Vector2.ZERO).expand(b)


## 남은 밤 (분): 지금 ~ 06:00 (C-068)
func night_left() -> int:
	var rules: FieldRules = load("res://data/field/rules.tres")
	var left: int = TerritoryLogic.NIGHT_END - maxi(_t.minute, _t.rules.dusk_minute)
	return maxi(left, rules.min_night_minutes)


## 갈림길 확인 창 (screens.md ⑱, C-068 · C-071 공용 확인 창): 낮 「아직 해가 떠 있습니다…」 / 18:00 ~ 04:00 「사냥 맵으로…」 / 04:00 ~ 06:00 「오늘 밤은 늦었습니다」
func _show_portal(from_portal: bool = false) -> void:
	_hud.close_popup()
	if not from_portal:  # 갈림길로 나가면 포탈에서 고른 자리는 버림 (C-112 ④)
		_run.portal_pick = ""
	var evening: bool = _t.dusk_day == _t.day
	var closed: String = ""
	if _run.is_quiet_day():  # 밤 사냥을 꺼 둔 날만 (C-037)
		closed = "꺼진 돌문입니다.|세바스: 밤 사냥 문은 아직 닫혀 있습니다."
	elif evening and _audit_stay():
		closed = "오늘 밤은 나갈 수 없습니다.|세바스: 손님방에 감찰관이 묵고 있습니다."
	elif evening and _t.minute >= _t.rules.gate_close_minute:
		closed = "곧 동이 틉니다. 오늘 밤은 늦었습니다."
	if closed != "":
		ConfirmBox.ask(closed.get_slice("|", 0), [closed.get_slice("|", 1)] if closed.contains("|") else [], Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
		return
	var region: Dictionary = _run.departure_region(_run.next_night_day())
	var box: ConfirmBox = ConfirmBox.ask("사냥 맵으로 이동하시겠습니까?" if evening else "아직 해가 떠 있습니다. 해 질 녘까지 기다렸다가 사냥 맵으로 이동하시겠습니까?",
		[], _portal_yes, Callable(), {"yes_name": "PortalYes", "extra": [_portal_info()], "after": [_portal_links()]})
	box.yes_button.disabled = region.is_empty()


## 「검은 숲 · 미라벨 + 브람 · 18:00 · 남은 밤 12시간」 한 줄 (갈림길 창 · 18:00 물음)
func _portal_info() -> Label:
	var region: Dictionary = _run.departure_region(_run.next_night_day())
	var names: PackedStringArray = []
	for unit in _run.next_party():
		names.append(unit.display_name)
	var m: int = int(_minute) if _t.dusk_day == _t.day else TerritoryHud.DAY_END
	var left: int = night_left()
	var info := Label.new()
	info.name = "PortalInfo"
	info.text = "%s · %s · %02d:%02d · 남은 밤 %d시간%s" % [region.get("name", "갈 수 있는 곳 없음"), " + ".join(names), m / 60 % 24, m % 60,
		left / 60, " %d분" % (left % 60) if left % 60 != 0 else ""]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", CozyTheme.INK2)
	return info


## 「파티 바꾸기 ›」 (영주 메뉴 파티 창) · 「출발 준비 ›」 (출전 위치 · 칙령 · 스킬 · 장신구) (C-168)
func _portal_links() -> HBoxContainer:
	var links := HBoxContainer.new()
	links.name = "PortalLinks"
	links.alignment = BoxContainer.ALIGNMENT_END
	links.add_theme_constant_override("separation", 12)
	for entry: Array in [["PortalParty", "파티 바꾸기 ›", "영주 메뉴의 파티 창 (동료 넣기 · 빼기). 다시 갈림길을 누르면 이 창", func() -> void:
			ConfirmBox.close_any()
			_lord_menu.open("party")],
		["PortalChange", "출발 준비 ›", "출발 준비 화면으로 (출전 위치 · 칙령 · 스킬 · 장신구). [닫기]로 영지에 돌아옴", func() -> void:
			ConfirmBox.close_any()
			_portal_change()]]:
		var link := Button.new()
		link.name = String(entry[0])
		link.text = String(entry[1])
		link.flat = true
		link.focus_mode = Control.FOCUS_NONE
		link.add_theme_font_size_override("font_size", 12)
		link.add_theme_color_override("font_color", CozyTheme.GRAPE)
		link.tooltip_text = String(entry[2])
		link.pressed.connect(entry[3] as Callable)
		links.add_child(link)
	return links


## 성의 포탈 1레벨 그림 (C-335): 부서짐 · 꺼짐 (고치는 중에도) · 켜짐
func gate_art(b: Dictionary) -> String:
	if bool(b.get("broken", false)):
		return "portal_broken"
	return "portal_lit" if _t.gate_lit and int(b.days_left) == 0 else "portal"


func _ask_repair_gate() -> void:
	var notes: Array[String] = ["성보다 오래된 돌문입니다. 아치에서 돌 몇 개가 빠졌습니다."]
	if _t.gate.opening:
		notes.append("세바스: 「지붕부터 얹으시지요. 이 문은 수백 년을 기다렸습니다.」")
		ConfirmBox.ask("부서진 포탈", notes, Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
		return
	notes.append("드는 것: %s · 건축공 한 명이 %d시간" % [_cost_text(_t.rules.gate_repair_cost), ceili(_t.rules.gate_repair_minutes * _t.edict_build_mult() / 60.0)])
	notes.append("고친 뒤 밤에 마을의 포탈을 누르면 성과 이어집니다.")
	ConfirmBox.ask("부서진 포탈을 고치시겠습니까?", notes, func() -> void:
		_t.repair_gate()
		_refresh(), Callable(), {"yes_text": "고친다", "no_text": "나중에", "after": [_gate_move_link()]})


## 포탈 창 아래의 [옮기기] (C-335): 부서졌거나 꺼진 포탈은 건물 창이 없어서 여기서 옮김. 켜진 뒤엔 건물 창의 「이동」
func _gate_move_link() -> Button:
	var link := Button.new()
	link.name = "GateMove"
	link.text = "옮기기 ›"
	link.flat = true
	link.focus_mode = Control.FOCUS_NONE
	link.size_flags_horizontal = Control.SIZE_SHRINK_END
	link.add_theme_font_size_override("font_size", 12)
	link.add_theme_color_override("font_color", CozyTheme.GRAPE)
	link.tooltip_text = "포탈을 다른 자리로 옮김 (무료 · 바로)"
	link.pressed.connect(func() -> void:
		ConfirmBox.close_any()
		_start_move(int(_t.gate_building().uid)))
	return link


## 포탈 건물 (C-171 · C-335, screens.md ⑱-2): 부서짐 · 고치는 중 · 꺼짐 = 작은 창, 켜졌으면 나갈 수 있는 저녁엔 포탈 지도, 그 밖엔 안내 글
func _show_portal_pick() -> void:
	_hud.close_popup()
	if bool(_t.gate_building().get("broken", false)):  # 성의 부서진 포탈 (C-335)
		_ask_repair_gate()
		return
	if not _t.gate_whole():
		ConfirmBox.ask("포탈을 고치는 중", ["%s" % ("재료를 기다립니다: " + _cost_text(_t.gate_building().get("cost", {})) if _t.is_pending_site(_t.gate_building()) else "남은 공사 %d분 (건축공 한 명)" % _t.build_minutes_left(_t.gate_building()))], Callable(), Callable(), {"no_only": true, "no_text": "닫기"})
		return
	if not _t.gate_lit:  # 고쳤지만 아직 안 이음
		ConfirmBox.ask("꺼진 포탈", ["성보다 오래된 돌문입니다. 지금은 꺼져 있습니다.", "밤에 마을의 포탈을 누르면 이 포탈과 이어집니다."], Callable(), Callable(), {"no_only": true, "no_text": "닫기", "after": [_gate_move_link()]})
		return
	if _t.old_gate and departure_shown() and not _run.hunters_due():
		_open_portal_map()
		return
	var level: int = _run.portal_level()
	var hops: int = load("res://data/field/rules.tres").portal_hops[clampi(level, 1, 3) - 1]
	var notes: Array = ["해가 지고 갈림길에 횃불이 켜진 뒤 누르면, 이은 마을을 골라 거기서 밤을 시작합니다." if _t.old_gate else "출전 위치는 갈림길의 「출발 준비」에서 고르십시오."]
	if hops > 0:
		notes.append("밤마다 건너가기 %d번: 이은 마을에서 포탈을 누르면 다른 이은 마을로 갑니다 (0분 · 전투 없음)" % hops)
	else:
		notes.append("밤에 마을끼리 건너가는 것은 승급한 뒤 2레벨부터입니다.")
	ConfirmBox.ask(_t.home_name({"id": "portal", "level": maxi(level, 1)}), notes, Callable(), Callable(), {"no_only": true, "no_text": "닫기"})


## 저녁에 켜진 성의 포탈 (C-335): 포탈 지도에서 마을을 고르면 갈림길을 걷지 않고 바로 거기서 밤 시작
func _open_portal_map() -> void:
	if is_instance_valid(_day_map) or _leaving:
		return
	var night: NightMapLogic = _run.day_map()
	night.site = night._castle()  # 보기만 하는 지도라 자리만 성으로
	var targets: Dictionary = {}
	for id: String in night.home_targets():
		if id != night.site:
			var realm: String = night.site_realm(id)
			targets[id] = PackedStringArray([String(NightMapData.REALMS[realm].short) if realm != "" else "갈림길 마을", "걷지 않고 여기서 시작", "누르면 밤이 시작됨"])
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var dim := ColorRect.new()  # 지도 (1152×648 비율) 밖에 남는 곳
	dim.color = Color(0.03, 0.03, 0.05)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var window := PortalMapWindow.new()
	window.setup_portal(_run, night, night.site, "어디서 밤을 시작할까요?", "보랏빛 마을을 누르십시오. 어두운 포탈은 아직 안 이은 마을입니다.", targets)
	window.closed.connect(func() -> void:
		layer.queue_free()
		_day_map = null
		_refresh())
	window.picked.connect(func(id: String) -> void:
		_leaving = true
		_run.set_portal_pick(id)
		_leave_by_gate(false))
	_day_map = window
	layer.add_child(window)


## 가운데 창이 떠 있나: 동료 고르기 · 넘친 물건 (_portal_box) 또는 공용 확인 창 (C-071)
func _modal_up() -> bool:
	return _portal_box.visible or ConfirmBox.is_open()


func _portal_button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 36)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	return button


## 「예」: 저녁이면 바로 출발, 낮이면 남은 낮 빨리 감기 → 18:00 순서 (축제 질문이 걸리면 물어봄) → 출발
func _portal_yes() -> void:
	if _t.dusk_day != _t.day:
		_portal_after_report = true
		_log("갈림길: 남은 낮을 빨리 감는다")
		_fast_to_dusk()
		return
	_portal_go()


## 남은 낮을 18:00까지 한꺼번에 → 18:00 순서
func _fast_to_dusk() -> void:
	_minute = TerritoryHud.DAY_START + _t.rules.dusk_minute
	_run_hours()
	if _t.dusk_day != _t.day:
		_dusk()


## 「출발 준비 ›」 (C-168): 출발 준비 화면 (영지는 그대로, [닫기]로 돌아옴. 낮이면 먼저 18:00까지 빨리 감기)
func _portal_change() -> void:
	if _t.dusk_day != _t.day:
		_portal_after_report = false
		_fast_to_dusk()
		if _day_done or _t.dusk_day != _t.day or _window_open():
			return  # 18:00 순서가 창을 띄웠거나 (축제 · 감찰) 영지를 떠났음 → 다시 갈림길을 누르면 됨
	GameState.prep_from_territory = true
	GameState.save_run()
	get_tree().change_scene_to_file(GameState.DUSK_SCENE)


## 갈림길 출발 → 자동 저장 → 밤 지도 (지역 · 파티는 출발 준비에서 마지막으로 정한 그대로)
func _portal_go() -> void:
	if _t.map.crossroads.is_empty() or DepartureFx.skip_all or _run.departure_region(_run.next_night_day()).is_empty():
		_leave_by_gate(false)
		return
	_play_departure(_leave_by_gate.bind(false))


## 파티가 갈림길을 지나 어두운 숲으로 걸어 나감 (C-210) → then
func _play_departure(then: Callable) -> void:
	_leaving = true
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	_close_selection()
	_ui_root.visible = false
	var ids: PackedStringArray = []
	for unit in _run.next_party():
		ids.append(unit.id)
	_leaving_ids = ids
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	_departure = DepartureFx.new()
	_departure.name = "DepartureFx"
	_departure.setup(self, ids)
	_departure.finished.connect(func() -> void: then.call_deferred())
	layer.add_child(_departure)


## 사냥 없는 날의 보고 다음 (C-020): 영지민 밤잠 → 저장 → 다음 날 새벽 영지 (새벽 소식부터)
func _sleep_quiet() -> void:
	_run.end_quiet_day()
	GameState.save_run()
	get_tree().change_scene_to_file(GameState.TERRITORY_SCENE)


## 출발 준비 화면으로 (화면 테스트 · 옛 흐름): 영지를 떠나 하루를 닫고
func _depart() -> void:
	_leave_by_gate(true)


## 귀환 · 쉰 밤 뒤 영지의 새벽 (C-203): 따로 보고 창 없이 문장은 모두 사건 기록에, 놓치면 안 되는 것만 결산 창에
func _start_dawn() -> void:
	var lines: Array[String] = _dawn_lines()
	for line in lines:
		_log(line)
	var news: Array[String] = lines.duplicate()
	if _t.gate.full_line() != "":  # 오늘 아침 (start_day) 돌아간 지원자: 사건 기록에는 이미 있으니 결산 창 카드에만
		news.append(_t.gate.full_line())
	_ledger_ui.set_news(news)
	_after_dawn()


## 어젯밤 문장들 (밤 결과 · 영지 하루). 얻은 것은 귀환 정산 화면이 이미 보여 줌
func _dawn_lines() -> Array[String]:
	var night: Dictionary = _run.last_night
	var lines: Array[String] = []
	if not night.get("quiet", false) and not night.get("rested", false):
		var parts: PackedStringArray = []
		var gained: Dictionary = night.get("gained", {})
		for key: String in gained:
			if int(gained[key]) > 0:
				parts.append(_loot_label(key, int(gained[key])))
		lines.append("어젯밤 얻은 것: " + (", ".join(parts) if not parts.is_empty() else "없음"))
	if night.get("dawn_loss", false):
		lines.append("해가 뜬 뒤에 돌아오셔서 짐의 30%를 잃었습니다. 햇빛은 언제나 세금이 비쌉니다.")
	for key: String in ["prisoners", "notes", "joined"]:
		for line: String in night.get(key, []):
			lines.append(line.replace("**", ""))
	for line in _run.day_report:  # 어제 하루를 닫으며 만든 보고 (굶주림 · 떠남 · 의심 · 저울): 갈림길로 나가면 볼 틈이 없었음
		lines.append(line.replace("**", ""))
	for line: String in night.get("night_work", []):
		lines.append(line.replace("**", ""))
	var meal: Dictionary = _run.last_meal
	if not meal.is_empty() and not meal.get("lord_fed", true) and _t.hunger_pct() > 0:
		lines.append("어젯밤 영주님은 피가 모자라 굶으셨습니다 (최대 HP −%d%%)." % _t.hunger_pct())
	if _t.castle.is_market_day():
		lines.append("오늘은 장날입니다. 상점에 금색 특별 물건이 들어왔습니다 (22:00까지).")
	if _t.castle.is_oath_day():
		lines.append("오늘은 서약의 밤입니다. 피의 서약을 올릴 수 있습니다 (영주 집 → 피의 서약).")
	return lines


## 새벽 순서: 결산 창 (C-186) → 알현. 갈림길에 온 사람은 창이 다 닫힌 뒤 종이 알림 (C-220)
func _after_dawn() -> void:
	_ledger_ui.show_ledger(func() -> void:
		_run.dawn_pending = false
		_run.day_report.clear()
		_t.gate.open_today()
		_show_audience())


func _loot_label(key: String, amount: int) -> String:
	var label: String = {"residents": "영지민", "exp": "경험치"}.get(key, "")
	return "%s %d" % [label if label != "" else TerritoryLogic.resource_name(key), amount]


# ── 표시 ──────────────────────────────────────────────

func _refresh() -> void:
	if _t == null:
		return
	var finished: Array[String] = []
	if not _day_done and _run != null and _run.quests != null:  # 퀘스트 (C-141): 단계 · 끝 · 보상 (낮이 지나면 다음 날 것을 미리 끝내지 않게)
		_run.quests.update(finished)
	if not finished.is_empty():
		_prompt.text = " / ".join(finished)
		for line in finished:
			_log(line)
	if _run != null:  # 밤 파티 (C-168): 떠난 동료 지우기 · 서장 끝 브람 · 길드 칸이 늘면 채움 → 알림은 기록으로
		_run.sync_party()
		for line: String in _run.take_party_notes():
			_log(line)
			_prompt.text = line
	_grid.queue_redraw()
	_hud.refresh()
	_refresh_todos()
	if _run != null and _run.quest_rewards_pending():  # 낮 퀘스트 보상 (C-141): 그 자리에서
		_open_quest_reward.call_deferred()
	if _run != null and _run.quests != null and _run.quests.dot and not _windows_up():  # 처음 서브 퀘스트 (C-141)
		GameState.first("first_side_quest", "JournalButton")
	if _tabs != null:
		_tabs.refresh()
	if _lord_menu != null:
		_lord_menu.refresh()
	_refresh_warnings()
	_refresh_side()
	_wrap_buttons(_side)
	_select_panel.visible = _selection_open() and _side_view != "residents"
	if _tabs != null:
		_tabs._layout_bottom()  # 건물 창이 열리고 닫힐 때 아래 바가 비킴 (C-181)
	if _manager != null:
		_manager.sync()
	_fit_select_panel.call_deferred()
	if _picker != null and _picker.visible:
		_picker.rebuild()


## 선택 창 폭을 지키게 (약 360): 긴 버튼 글자는 줄바꿈
func _wrap_buttons(node: Node) -> void:
	for child in node.get_children():
		if child is Button and (child as Button).text.length() > 14:
			(child as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_wrap_buttons(child)


## 공용 확인 창을 밝은 종이로 그릴까 (C-216): 낮 영지 위에서만. 지하실은 어두운 쪽
func bright_windows() -> bool:
	return not _in_cellar


## ⑦ 선택 창이 열려 있나: 건물·폐허·성·영지민·목록 중 무엇이든 고름
func _selection_open() -> bool:
	return _side_view != "" or _castle_selected or _selected_ruin != "" or not _t.by_uid(_selected_uid).is_empty()


func _close_selection() -> void:
	_selected_uid = 0
	_castle_selected = false
	_selected_ruin = ""
	_side_view = ""
	_refresh()


## 선택 창 높이: 내용만큼, 화면의 70%와 가운데 줄(도구 바 위까지) 중 작은 쪽까지 (넘치면 창 안에서 스크롤)
func _fit_select_panel() -> void:
	if _select_scroll == null or not is_inside_tree():
		return
	var h: float = _side.get_combined_minimum_size().y + 4
	# 남는 높이 = 창 − 위 줄 − 아래 줄 − 여백 − (선택 창 테두리·닫기 줄). 가운데 줄 크기는 이 창 때문에 늘 수 있어서 직접 계산
	var root: Control = _middle.get_parent()
	var overhead: float = _select_panel.get_combined_minimum_size().y - _select_scroll.custom_minimum_size.y
	var used: float = root.get_child(0).size.y + root.get_child(root.get_child_count() - 1).size.y + 16.0 + 6.0 * 2.0 + overhead + 4.0
	var room: float = get_viewport_rect().size.y - used
	var dock_r: Rect2 = _tabs.dock_panel.get_global_rect() if _tabs != null and _tabs.dock_panel != null else Rect2()
	if _tabs != null and _tabs.dock_panel != null and _tabs.dock_panel.is_visible_in_tree() and dock_r.end.x > _select_panel.get_global_rect().position.x - 2.0:  # 아래 바 (C-180)와 겹치면 그 위까지만 (C-181: 보통은 바가 왼쪽으로 비킴)
		var dock_top: float = get_viewport_rect().size.y - TerritoryTabs.DOCK_MARGIN - _tabs.dock_panel.get_combined_minimum_size().y
		room = minf(room, dock_top - 6.0 - _middle.get_global_rect().position.y - overhead)
	elif _select_foot.visible:  # 건물 창 (C-181): 아래 바가 비켜서 화면 아래까지
		room = get_viewport_rect().size.y - TerritoryTabs.DOCK_MARGIN - _middle.get_global_rect().position.y - overhead
	var cap: float = room if _select_foot.visible else minf(get_viewport_rect().size.y * 0.7, room)
	_select_scroll.custom_minimum_size.y = maxf(minf(h, cap), 60.0)


## ⑨ 경고 묶음 (C-006 4장): 빨간 테두리 + 문장 + (개수), 누르면 그곳으로
func _refresh_warnings() -> void:
	for child in _warn_box.get_children():
		_warn_box.remove_child(child)
		child.queue_free()
	if _day_done:
		return
	for w in _t.warnings():
		var button := Button.new()
		button.text = "%s%s" % [w.text, " (%d)" % w.count if int(w.count) > 0 else ""]
		button.icon = TerritoryHud.icon("alert-triangle")
		button.add_theme_constant_override("icon_max_width", 14)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(300, 0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.18, 0.04, 0.05, 0.85)
		style.border_color = Color(0.9, 0.25, 0.25)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(5)
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, style)
		button.tooltip_text = "누르면 그곳으로 (다시 누르면 다음 대상)"
		button.pressed.connect(_on_warning.bind(w))
		_warn_box.add_child(button)


## 경고·막힌 곳 안내를 누르면 (C-006 4장): 일자리 목록 · 건물 · 도구 · 영지민 목록 · 영지민 상태창. 같은 경고를 다시 누르면 다음 대상
func _on_warning(w: Dictionary) -> void:
	var targets: Array = w.get("targets", [])
	if targets.is_empty():
		return
	var i: int = int(_warn_index.get(w.id, 0)) % targets.size()
	_warn_index[w.id] = i + 1
	var target: Dictionary = targets[i]
	match String(target.kind):
		"jobs":  # 일 · 칸 → 일별 영지민 목록
			_open_residents("job")
		"building":
			_focus_building(int(target.uid))
		"tool":
			_pick_tool(String(target.tool))
		"build":  # 이 건물 짓기 도구를 쥠 (보관 칸이 꽉 참 → 창고 짓기, C-009)
			_start_build(String(target.id))
		"residents":
			_open_residents(String(target.filter))
		"resident":
			_open_view("resident:%d" % int(target.id))
		"view":  # 갈증 혈족 → 큰 창 관리인 탭 (C-015 · C-238)
			if String(target.view) == "companions":
				_open_people("sup")
			else:
				_open_view(String(target.view))


## 이 건물로 카메라를 옮기고 선택 창을 엶 (일자리 목록·경고)
func _focus_building(uid: int) -> void:
	var b: Dictionary = _t.by_uid(uid)
	if b.is_empty():
		return
	_hud.close_popup()
	_set_mode(Mode.SELECT)
	_side_view = ""
	_castle_selected = false
	_selected_ruin = ""
	_selected_uid = uid
	_grid.focus_cell(_t.center_of(b))
	_refresh()


## 할 일 제목 옆 배지: 1~7일 감찰 D-n (C-087) · 그 뒤 진행 중 서브 ✦ 수 (C-141)
func todo_badge() -> String:
	if _t.audit.shown_days_left() >= 0:
		return "감찰 D-%d" % _t.audit.shown_days_left()
	var n: int = _run.quests.active_ids().size() if _run != null and _run.quests != null else 0  # 그 뒤 진행 중 ✦ 수 (C-141)
	return "✦ %d" % n if n > 0 else ""


## 할 일 상자 펼치기 (급한 일 「할 일: …」 · 감찰 날 · 4 키)
func open_todos() -> void:
	_set_pref("todo_open", true)
	_refresh_todos()


func _refresh_todos() -> void:
	for child in _todo_box.get_children():
		_todo_box.remove_child(child)  # 이름 (MainQuest 등)이 새 줄과 겹치지 않게 바로 뺌
		child.queue_free()
	var open: bool = _pref("todo_open", true)
	_todo_toggle.text = "할 일" if open else "할 일  +"
	_todo_badge.text = todo_badge() if not _day_done else ""
	(_todo_badge.get_parent() as Control).visible = _todo_badge.text != ""
	if _journal_button != null:
		_journal_button.text = "일지" + (" •" if _run != null and _run.quests != null and _run.quests.dot else "")
	_todo_box.visible = open
	var quests: QuestLog = _run.quests if _run != null else null
	var threat: Dictionary = quests.threat() if quests != null and not _day_done else {}
	if not threat.is_empty():  # ⚠ 위협 (C-141): 가장 급하니 맨 위
		var parts: PackedStringArray = String(threat.text).trim_prefix("⚠ ").split(" — ")
		todo_row(_todo_box, "ThreatTodo", parts[0], parts[1] if parts.size() > 1 else "", CozyTheme.ROSE, _select_castle, String(threat.text), CozyTheme.ROSE)
	var studying: bool = false
	if quests != null and quests.main_line() != "":
		studying = _add_main_line(quests)
	if not studying and not _day_done and _t.day >= 2 and _t.day < _t.rules.audit_day and _t.audit.study_card() != "" and _t.audit.study_day != _t.day:  # 에버른 가 공부 (C-136): 메인 줄이 이미 공부면 안 겹치게 · 오늘 한 것은 안 보임 (C-180)
		todo_row(_todo_box, "StudyTodo", "에버른 가 공부", "%d/3" % _t.audit.studied.size(), CozyTheme.GRAPE, _press_study, "누르면 바로 공부 (하루 한 번)")
	if _first_ui != null and not _day_done:  # 4~7일 감찰 장부 (day-play.md 12-1)
		_first_ui.add_ledger(_todo_box)
	var wanted: Array[Dictionary] = []
	if _t.day == _t.rules.audit_day and _t.audit.result.is_empty() and not _day_done:
		wanted = _t.audit.wanted_seen()
	if not wanted.is_empty():  # 7일 아침 (C-137): 감찰관 눈에 띌 수색 명단
		var row: Button = todo_row(_todo_box, "WantedTodo", "쫓기는 피난민 %d명 숨기기" % wanted.size(), "", CozyTheme.ROSE, show_wanted, "정화령에 쫓기는 피난민입니다. 감찰관의 수색 명단에 이름이 있어 눈에 띄면 한 명마다 마을 점수가 4점 깎입니다.\n밤 근무나 채집을 시키거나 지하 창고에 숨기면 됩니다. 누르면 그 사람들을 봅니다")
		todo_button(row, "WantedHide", "숨기기", func() -> void:
			_log(_t.audit.hide_wanted())
			_refresh()).tooltip_text = "지하 창고에 숨긴다: 오늘 감찰관 눈에 안 띔 (밤 근무 · 채집 칸에 둬도 안 보여요)"
	DaySceneUi.todos(self, _todo_box)  # 낮 사건 (C-309)
	if _t.reasons.road_todo() != "":  # 큰길 봉쇄 (C-138)
		todo_row(_todo_box, "RoadTodo", "막힌 큰길 열기", "", CozyTheme.ROSE, open_journal, _t.reasons.road_todo())
	if quests != null and not _day_done:  # 고정한 서브 최대 3 (C-141)
		_add_quest_lines(_todo_box)
	if not _day_done and _t.shop.market.todo_text() != "":  # 상인의 납품 계약 (C-187): 누르면 상점
		var deal: Array = _t.shop.market.todo_parts()
		todo_row(_todo_box, "ContractTodo", deal[0], deal[1], CozyTheme.LEAF, open_shop.bind("deal"), _t.shop.market.todo_text(), CozyTheme.LEAF if _t.shop.market.offered() else CozyTheme.INK)
	var hint: String = _t.tutorial_hint() if not _day_done else ""
	if hint != "":  # 0일 세바스 안내 (act1-tutorial.md)
		_todo_note("TodoHint", hint)
	if _todo_box.get_child_count() == 0:
		_todo_note("TodoEmpty", "급한 일이 없어요")


## 메인 퀘스트 한 줄 (C-133 · C-141 · C-208): 지금 하위 단계 이름 + 오른쪽 진행. 서장은 아래에 끝 조건 한 줄 (무엇을 할지 알아야 하니).
## 지금 단계가 「에버른 가 공부」면 true
func _add_main_line(quests: QuestLog) -> bool:
	if _run.oath_story and quests.stage() >= 2:
		return _add_oath_main(quests)
	if _run.opening.active():  # 서장 (C-139): 누르면 그 단계의 세바스 한 줄 다시
		var cur: Dictionary = _run.opening.current(false)
		var parts: PackedStringArray = quests.main_line().split(" — ", true, 1)
		var head: PackedStringArray = parts[0].split(" · ", true, 1)
		var tip: String = String(cur.get("goal", ""))
		match String(cur.get("id", "")):
			"p_equip":
				tip += "\n누르면 장비 칸이 열려요"
			"p_necklace":
				tip += "\n누르면 대장간이 열려요" if not _t.smithy().is_empty() else "\n대장간이 다 지어지면 만들 수 있어요 (누르면 짓는 곳을 보여 줘요)"
			"p_edict":
				tip += "\n누르면 칙령 창이 열려요"
		var row: Button = todo_row(_todo_box, "MainQuest", head[1] if head.size() > 1 else parts[0], head[0] if head.size() > 1 else "", CozyTheme.GRAPE, _opening_replay, tip)
		var block: bool = _guide.hard_active()  # 1장 꼭 따라가기 동안엔 고리 클릭을 가리지 않게
		if block:
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if parts.size() > 1:
			_todo_note("MainGoal", parts[1])
		return false
	var stage: Dictionary = quests.stage_row(quests.stage())
	var sub: Dictionary = quests.current_sub()
	var title: String = String(stage.get("title", ""))
	var tip: String = "%s\n%s" % [quests.main_line(), quests.main_goal()]
	if sub.is_empty():
		todo_row(_todo_box, "MainQuest", title, "보기 ›", CozyTheme.GRAPE, open_journal, tip)
		return false
	var study: bool = String(sub.title).begins_with("에버른 가 공부")
	var progress: String = quests.sub_progress(String(sub.id))
	if study and _t.audit.study_day == _t.day:
		progress += " · 내일"
	todo_row(_todo_box, "MainQuest", String(sub.title), progress.replace(" / ", "/") if progress != "" else "보기 ›", CozyTheme.GRAPE, _press_study if study else open_journal, tip)
	return study


## 새 이야기의 메인 (C-321): ★ 단계 + 진행 → 「오늘 밤: …」 (낮 단계일 때) 또는 끝 조건 한 줄 → 남은 일 최대 두 줄. ★이 공부면 true
const LEFT_MAX: int = 2
func _add_oath_main(quests: QuestLog) -> bool:
	var now: Dictionary = quests.main_now()
	var study: bool = String(now.id) == "c1s"
	var tip: String = "%s\n%s" % [String(quests.stage_row(quests.stage()).get("title", "")), String(now.goal)]
	todo_row(_todo_box, "MainQuest", String(now.title), String(now.progress) if String(now.progress) != "" else "보기 ›", CozyTheme.GRAPE, _press_study if study else open_journal.bind("main"), tip)
	var tonight: Dictionary = now.tonight
	if not tonight.is_empty():
		var side: String = quests.sub_side(tonight)
		_todo_note("MainTonight", "오늘 밤: %s%s" % [quests.sub_label(tonight), " · " + side if side != "" else ""])
	elif String((now.row as Dictionary).get("when", "")) != "day":
		_todo_note("MainGoal", String(now.goal))
	var left: Array[Dictionary] = quests.main_leftovers().filter(func(l: Dictionary) -> bool: return String(l.id) != "c1s")  # 공부는 아래 「에버른 가 공부」 줄이 보임
	for i in mini(left.size(), LEFT_MAX):
		var node_name: String = "MainLeft_%d" % i
		if i == LEFT_MAX - 1 and left.size() > LEFT_MAX:
			todo_row(_todo_box, node_name, "남은 일 %d개" % (left.size() - i), "보기 ›", CozyTheme.INK2, open_journal.bind("main"), "\n".join(left.slice(i).map(func(l: Dictionary) -> String: return "%s — %s" % [l.title, l.goal])))
			break
		var l: Dictionary = left[i]
		todo_row(_todo_box, node_name, "남은 일 · " + String(l.label), String(l.side) if String(l.side) != "" else String(l.progress), CozyTheme.INK2,
			_opening_replay if bool(l.opening) else open_journal.bind("main"), "%s\n%s" % [l.title, l.goal])
	return study


## 할 일 한 줄 (C-208): ♥ 이름 ……… 값. 자세한 글은 툴팁, 누르면 그곳으로
func todo_row(box: Container, node_name: String, left: String, right: String, dot: Color, on_press: Callable = Callable(), tip: String = "", right_color: Color = CozyTheme.INK) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 26)
	CozyTheme.style_button(b, CozyTheme.PAPER2, 2.0)
	b.tooltip_text = tip
	if on_press.is_valid():
		b.pressed.connect(on_press)
	box.add_child(b)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	b.add_child(row)
	for part: Array in [["♥", 12, dot], [left, 14, CozyTheme.INK], [right, 14, right_color]]:
		var l := Label.new()
		l.text = part[0]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", part[1])
		l.add_theme_color_override("font_color", part[2])
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
	var name_label: Label = row.get_child(1)
	name_label.name = "Left"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	row.get_child(2).name = "Right"
	return b


## 할 일 줄 오른쪽의 작은 버튼
func todo_button(line: Button, node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(b, CozyTheme.PEACH, 3.0)
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size = Vector2(0, 22)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	line.get_node("Row").add_child(b)
	return b


func _todo_note(node_name: String, text: String) -> void:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(TerritoryHud.SIDE_INNER, 0)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", CozyTheme.INK2)
	_todo_box.add_child(l)


func _reward_text(reward: Dictionary) -> String:
	if reward.is_empty():
		return "찾은 것"
	var parts: PackedStringArray = []
	for key: String in reward:
		var label: String = {"happiness": "행복"}.get(key, "")
		if key.begins_with("loyalty:"):
			var unit_id: String = key.get_slice(":", 1)
			label = "%s 충성" % _t.companion_name(unit_id)
		if label == "":
			parts.append(_t.loot_text({key: reward[key]}))
		else:
			parts.append("%s +%d" % [label, reward[key]])
	return ", ".join(parts)


## 선택 창 (건물 · 영주 집 · 폐허 · 영지민) = 밝은 종이 (C-216): 색을 안 정한 글 · 버튼은 이 테마를 물려받음. 지하실 감옥 창만 어두운 쪽
func _style_select_panel() -> void:
	if _select_style_dark == int(_in_cellar):  # 바뀔 때만: 매번 다시 걸면 배치가 한 박자 늦게 자리잡음
		return
	_select_style_dark = int(_in_cellar)
	_select_panel.theme = null if _in_cellar else CozyTheme.theme()
	_select_panel.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.88) if _in_cellar else CozyTheme.window(10.0))


## 오른쪽: 고른 건물 패널 (효율·대성공·배치) 또는 동료 목록
func _refresh_side() -> void:
	_style_select_panel()
	for child in _select_foot.get_children():
		_select_foot.remove_child(child)
		child.queue_free()
	_select_foot.visible = false
	_select_close.visible = true
	for child in _side.get_children():
		if child == _people_box:
			_side.remove_child(child)
			continue
		_side.remove_child(child)  # 새 줄이 같은 이름(ResidentRow_n)을 쓰게 바로 뺌
		child.queue_free()
	if _side_view == "residents":  # 가운데 관리창 (C-107)이 보여 줌: 오른쪽 창은 비움
		return
	if _side_view.begins_with("resident:"):
		_resident_view(int(_side_view.get_slice(":", 1)))
		return
	if _side_view == "hider":  # 숨어 살던 사람 (C-309)
		DaySceneUi.hider_view(self)
		return
	if _side_view.begins_with("hunter:"):
		HunterSide.build(self, _side_view.substr(7))
		return
	if _side_view.begins_with("sup:"):
		SupSide.build(self, _side_view.substr(4))
		return
	if _side_view.begins_with("ghoul:"):
		_ghoul_view(int(_side_view.get_slice(":", 1)))
		return
	if _side_view == "prison":
		_prison_view()
		return
	if _side_view == "oath":
		_oath_view()
		return
	if _selected_ruin != "" and _t.cleared_ruins.has(_selected_ruin):
		_selected_ruin = ""  # 뒤지기가 끝나 치워진 폐허는 창을 닫음
	if _selected_ruin != "":
		_ruin_view(_selected_ruin)
		return
	if _castle_selected:
		_castle_view()
		return
	var b: Dictionary = _t.by_uid(_selected_uid)
	if not b.is_empty():
		BuildingPanel.new(self).fill(b)  # 건물 정보 창 (C-181): 그림 · 상태 · 생산 막대 · 얼굴 카드 · 단계 줄 · 아래 고정 버튼
		return


## 건물 철거 확인 창 (C-071 ①): 돌려받는 것 · 일자리 · 집 · 창고 상한. [예] → 헐림 (도구는 그대로 쥔 채)
## 「이동」 (C-072): 건물 창을 닫고 옮기기 도구를 쥠 (확인 창 없음)
func _start_move(uid: int) -> void:
	if _day_done or _t.by_uid(uid).is_empty():
		return
	_close_selection()
	_move_uid = uid
	_set_mode(Mode.MOVE)


## 옮기기 도구 안내 줄: 커서 칸에 놓을 수 있나
func _move_prompt(cell: Vector2i) -> String:
	var b: Dictionary = _t.by_uid(_move_uid)
	if b.is_empty():
		return ""
	var bname: String = TerritoryLogic.building_data(b.id).display_name
	var why: String = _t.move_block_reason(_move_uid, cell) if cell.x >= 0 else ""
	if why != "":
		return "%s 옮기기: %s (오른쪽 클릭 · Esc = 취소)" % [bname, why]
	return "%s 옮기기: 놓을 곳을 클릭 (무료 · 바로). 오른쪽 클릭 · Esc = 취소" % bname


func _ask_demolish(b: Dictionary) -> void:
	if _t.old_gate and b.id == "portal":  # C-335
		_prompt.text = "성의 포탈은 철거할 수 없습니다 (옮기기는 됨)"
		return
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var unfinished: bool = b.days_left > 0
	var notes: Array[String] = []
	var back: Dictionary = _t.demolish_refund(b)
	notes.append("낸 비용을 전부 돌려받습니다" if unfinished else ("%s 돌려받습니다" % BattleTypes.josa(String(_cost_text(back)), "을", "를") if not back.is_empty() else "돌려받는 것이 없습니다"))
	var workers: int = _t.book.seated(b.uid).size()
	if workers > 0:
		notes.append("일하던 %d명이 일자리를 잃습니다" % workers)
	var living: int = _t.book.residents_of(b.uid).size() if _t.is_home(b) else 0
	if living > 0:
		notes.append("사는 %d명이 집을 잃습니다" % living)
	if not unfinished:
		var cut: PackedStringArray = []
		for res: String in Logistics.STORED:
			var n: int = data.storage_cap(res, int(b.get("level", 1)))
			if n > 0:
				cut.append("%s −%d" % [TerritoryLogic.resource_name(res), n])
		if not cut.is_empty():
			notes.append("상한이 %s 줄어듭니다 (넘치면 넘친 물건 창이 뜹니다)" % BattleTypes.josa(" · ".join(cut), "으로", "로"))
	var level: String = " (Lv %d)" % int(b.get("level", 1)) if data.max_level > 1 else ""
	ConfirmBox.ask("%s%s%s 철거하시겠습니까?" % [_t.home_name(b), level, ConfirmBox.obj(_t.home_name(b))], notes, func() -> void:
		if _t.by_uid(b.uid).is_empty():
			return
		_t.demolish(b.uid)
		if _selected_uid == b.uid:
			_selected_uid = 0
		_prompt.text = "%s 철거 — %s" % [data.display_name, "낸 비용을 전부 돌려받았다." if unfinished else "비용 50%를 돌려받았다."]
		_log("%s 철거" % data.display_name)
		_refresh())


## 업그레이드 확인 창 (C-071 ②): 드는 것 → [예]일 때 재료가 빠짐
func _ask_upgrade(b: Dictionary) -> void:
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var cost: Dictionary = _t.upgrade_cost(b)
	var notes: Array[String] = ["드는 것: %s" % _cost_text(cost)]  # 올리는 동안에도 원래 레벨로 일함 → 쉬는 줄 없음
	var level: int = int(b.get("level", 1))
	for row: Dictionary in _t.level_changes(b, level, level + 1):  # 바뀌는 것만 한 줄에 하나 (C-255)
		notes.append("%s %s → %s" % [row.name, row.now, row.next])
	if data.night_bonuses.size() >= level and TerritoryLogic.BONUS_TEXT.has(data.night_bonuses[level - 1]):
		notes.append("밤 보너스: " + String(TerritoryLogic.BONUS_TEXT[data.night_bonuses[level - 1]]))
	if _t.is_home(b):
		notes.append("올리는 동안에도 사는 사람은 그대로 잡니다")
	var bname: String = _t.home_name(b)
	ConfirmBox.ask("%s%s %d레벨로 올리시겠습니까?" % [bname, ConfirmBox.obj(bname), int(b.get("level", 1)) + 1], notes, func() -> void:
		_t.upgrade(b.uid)
		_refresh())


## 집 단계 값 한 줄 (C-188): 「어른 2명 · 잠 회복 −7/시간 · 기분 +5 · 유지비 금화 1/일」
static func home_tier_text(tier: Dictionary) -> String:
	var parts: PackedStringArray = ["어른 %d명" % int(tier.beds), "잠 회복 −%d/시간" % int(tier.sleep)]
	if int(tier.mood) != 0:
		parts.append("기분 %+d" % int(tier.mood))
	if int(tier.upkeep) > 0:
		parts.append("유지비 금화 %d/일" % int(tier.upkeep))
	return " · ".join(parts)


## 비용 · 돌려받는 것 글: 「나무 15 · 돌 5」 (자원 · 아이템)
func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in cost:
		if int(cost[key]) <= 0:
			continue
		parts.append("%s %d" % [TerritoryLogic.resource_name(key) if TerritoryLogic.RESOURCE_NAMES.has(key) else _item_name(key), int(cost[key])])
	return " · ".join(parts)


## 바로 완공 뒤: 완공 문장을 사건 기록에, 주거지·일하는 건물이면 안내 줄 (C-005 4장). 창은 저절로 안 엶 (고른 건물 · 열린 창 · 쥔 도구 그대로, C-246)
func _after_instant() -> void:
	for line in _t.take_events():
		_log(line)
	var uid: int = _t.just_completed
	_t.just_completed = 0
	if uid == 0:
		return
	var b: Dictionary = _t.by_uid(uid)
	if b.is_empty() or not (_t.is_home(b) or TerritoryLogic.building_data(b.id).slot_kind() != ""):
		return
	if _t.is_home(b):  # 노숙하던 사람이 바로 들어감 (C-078): 「움막 완공: 토빈이 들어가 삽니다」, 빈자리가 남으면 들이기
		_prompt.text = _t.move_in_text if _t.move_in_text != "" else "세바스: 새 집입니다. 들어올 사람이 생기면 알아서 들어갑니다."
	elif _flash_if_seats(b):
		_prompt.text = "%s 완공! 건물을 눌러 일할 사람을 앉혀 주세요." % TerritoryLogic.building_data(b.id).display_name
	else:
		_prompt.text = "%s 완공! 앉혀 둔 사람이 일하러 갑니다." % TerritoryLogic.building_data(b.id).display_name


## 빈 칸이 있는 일하는 건물이면 깜빡일 건물로 기억 (눌러서 열면 「+」가 깜빡임, C-246). 기억했으면 true
func _flash_if_seats(b: Dictionary) -> bool:
	if b.is_empty() or _t.is_home(b) or TerritoryLogic.building_data(b.id).slot_kind() == "" or _t.book.free_seats(b) <= 0:
		return false
	_flash_uid = int(b.uid)
	return true


func _home_name(uid: int) -> String:
	return "집 없음" if uid == 0 else "%s #%d" % [_t.home_name(_t.by_uid(uid)), uid]


## 건물별 덧붙임 (대장간 제작 · 병원 사혈 · 치료소 사혈 · 연금술 등불): 건물 창 단계 줄 아래 (BuildingPanel이 부름)
func _building_extras(b: Dictionary) -> void:
	if _t.guest_text(b) != "":  # 손님 자리 (C-213)
		_side_label(_t.guest_text(b), 14)
	if b.id == "smithy" and b.days_left == 0:
		_smithy_section()
	if b.id == "tavern" and b.days_left == 0:  # 구인 공고 (C-186)
		_side.add_child(_ledger_ui.notice_section())
	if b.id == "hospital" and b.days_left == 0:  # C-022: 사혈은 병원 (예전 혈창고)
		_donation_section()
	if b.id == "herb_hut" and b.days_left == 0:  # C-069: 치료소 사혈 치료
		_clinic_section(b)
	if b.id == "alchemy_lab" and b.days_left == 0:  # C-112: 마석 등불
		var lamp := Button.new()
		lamp.name = "LanternButton"
		lamp.text = "마석 등불 만들기 (마석 1 · 연금 기름 1)"
		lamp.tooltip_text = "밤 가방에 넣고 지하 묘소 3층에 가면 쓰는 등불" + ("\n(%s)" % _t.lantern_block() if _t.lantern_block() != "" else "")
		lamp.disabled = _t.lantern_block() != "" or _day_done
		lamp.pressed.connect(func() -> void:
			if _t.craft_lantern():
				_log("마석 등불을 만들었다.")
			_refresh())
		_side.add_child(lamp)


## 맞는 동료가 감독할 때 특수 효과 (C-052, 툴팁)
const SUPERVISE_SPECIAL: Dictionary = {"blacksmith": "걸작: 무기 강화 하루 1번 +1 더", "hunter": "고기 ×2 · 다음 밤 사냥 핀 +1",
	"tax_officer": "장부소 금화 +50% · 장날 −20%", "cook": "요리 ×2 · 먹은 영지민 기분 +3", "alchemist": "사혈 피 +20% · 하급 회복약 하루 1개",
	"wolf_child": "반경 안 묘목 자람 ×2"}


## 감독 칸 옆 작은 글 한 줄 (C-074)
func _box_text(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## 건물 창 칸의 영지민을 바로 뺌 (오른쪽 클릭, C-116). 노는 영지민이 됨
func unseat_hand(p: Dictionary, b: Dictionary) -> void:
	_t.book.unseat(p)
	_prompt.text = "%s: %s에서 뺐어요 (%s)." % [p.name, TerritoryLogic.building_data(b.id).display_name, _t.book.job_text(p)]
	_refresh()


## 집에서 내보냄 (집 창 얼굴 오른쪽 클릭 · [−] · 바꾸기 목록 [내보내기])
func move_out(p: Dictionary, b: Dictionary) -> void:
	_t.book.set_home(p, 0)
	_prompt.text = "%s: %s에서 내보냈어요." % [p.name, _t.home_name(b)]
	_refresh()


## 잔해 패널 (C-059 · C-153): 치울 곳으로 표시 → 건축공이 와서 치움 → 보상 + 재료, 폐허는 빈 땅
func _ruin_view(ruin_id: String) -> void:
	var r: Dictionary = _t.map.ruin(ruin_id)
	var at := Vector2i(int(r.x), int(r.y))
	var job: Dictionary = _t.clear_job_at(at)
	_side_label(r.name, 20)
	_side_label("건축공이 와서 치웁니다 (%d분). 다 치우면 쓸 만한 것과 재료가 나와요." % int(_t.rules.clear_minutes.get("ruin", 90)), 13)
	if not job.is_empty():
		var state: String = "치우는 중 · %d분 남음" % _t.clear_minutes_left(job) if _t.logistics.crew_on_clear(String(job.key), false) > 0 \
			else ("길이 막힘 (옆 칸이 막혀 건축공이 닿지 못함)" if bool(job.get("blocked", false)) else "공사 줄 %d번째" % queue_rank(String(job.key)))
		_side_label(state, 12)
	var clear := Button.new()
	clear.name = "RuinClear"
	clear.text = "치우기 취소" if not job.is_empty() else "치울 곳으로 표시"
	clear.disabled = _day_done or _t.cleared_ruins.has(ruin_id)
	clear.pressed.connect(func() -> void:
		_prompt.text = _t.demolish_cell(at)
		_refresh())
	_side.add_child(clear)


## 공사 줄 수 (C-153): x = 짓는 중 (건축공이 닿아 일하는 중), y = 기다림
func queue_counts() -> Vector2i:
	var busy: int = 0
	var list: Array[Dictionary] = _t.work_queue()
	for item: Dictionary in list:
		if (item.kind == "site" and _t.logistics.crew_on(int(item.b.uid), false) > 0) or (item.kind == "clear" and _t.logistics.crew_on_clear(String(item.job.key), false) > 0):
			busy += 1
	return Vector2i(busy, list.size() - busy)


## 건축소 창이 열려 있나 (지도 위 치울 곳 순번을 보임)
func queue_open() -> bool:
	return _selected_uid != 0 and String(_t.by_uid(_selected_uid).get("id", "")) == "carpenter"


## 할 일 상자 「🔨 공사 …」 → 건축소 창 (공사 줄)
func open_queue() -> void:
	for b in _t.buildings:
		if b.id == "carpenter" and int(b.days_left) == 0:
			_selected_uid = int(b.uid)
			_selected_ruin = ""
			_castle_selected = false
			_side_view = ""
			_refresh()
			return


## 펼친 치울 곳 (key). 묶음 가운데 하나라도 들어 있으면 그 묶음은 펼쳐 보임
var _queue_open_groups: Dictionary = {}

## 공사 줄에서 화면에 보이는 줄들 (C-326): 줄 하나 = 일 하나, 접힌 치울 곳 묶음은 여럿이 한 줄.
## {rank: 첫 일의 순번, items, fold: 펼친 묶음의 첫 줄이면 그 묶음의 key들}
func _queue_rows() -> Array[Dictionary]:
	var list: Array[Dictionary] = _t.work_queue()
	var rows: Array[Dictionary] = []
	var i: int = 0
	while i < list.size():
		var run: Array[Dictionary] = [list[i]]
		if list[i].kind == "clear" and String(list[i].job.kind) != "ruin":
			while i + run.size() < list.size() and list[i + run.size()].kind == "clear" and String(list[i + run.size()].job.kind) == String(list[i].job.kind):
				run.append(list[i + run.size()])
		var keys: Array = run.map(_t.work_key)
		if run.size() > 1 and keys.any(func(k: String) -> bool: return _queue_open_groups.has(k)):
			for k in run.size():
				rows.append({"rank": i + k + 1, "items": [run[k]], "fold": keys if k == 0 else []})
		else:
			rows.append({"rank": i + 1, "items": run, "fold": []})
		i += run.size()
	return rows


## 건축소 창 「공사 줄」 (C-153): 줄 순서대로 번호 · 이름 · 상태 · ▲ ▼ 한 칸씩 (C-326) · ✕ 취소. 이어진 같은 종류 치울 곳은 한 줄로 묶음 (▾ 펼침 · ▴ 접음)
func _queue_section() -> void:
	var size: int = _t.work_queue().size()
	_side_label("공사 줄 %d" % size if size > 0 else "공사 줄: 비어 있음", 14)
	var box := VBoxContainer.new()
	box.name = "WorkQueue"
	box.add_theme_constant_override("separation", 2)
	var rows: Array[Dictionary] = _queue_rows()
	for i in rows.size():
		box.add_child(_queue_row(i, rows))
	_side.add_child(box)


## 보이는 줄 하나를 위 (−1) · 아래 (+1) 줄과 맞바꿈. 마우스로 눌렀으면 옮겨 간 줄의 같은 버튼으로 마우스도 따라감 (이어서 누르게)
func _queue_move(index: int, step: int) -> void:
	var rows: Array[Dictionary] = _queue_rows()
	if index + step < 0 or index + step >= rows.size():
		return
	var moved: String = _t.work_key(rows[index].items[0])
	var row: Dictionary = rows[index]
	rows[index] = rows[index + step]
	rows[index + step] = row
	var keys: Array[String] = []
	for r in rows:
		for item: Dictionary in r.items:
			keys.append(_t.work_key(item))
	_t.set_work_order(keys)
	_t.logistics.wake_builders()
	_refresh()
	_queue_follow(moved, "Up" if step < 0 else "Down")


func _queue_follow(key: String, button_name: String) -> void:
	await get_tree().process_frame  # 새 줄의 자리가 잡힌 뒤
	var box: Node = _side.find_child("WorkQueue", false, false)
	var rows: Array[Dictionary] = _queue_rows()
	for i in rows.size():
		if box == null or i >= box.get_child_count() or not rows[i].items.any(func(it: Dictionary) -> bool: return _t.work_key(it) == key):
			continue
		var button: Button = box.get_child(i).get_node(button_name)
		_select_scroll.ensure_control_visible(button)
		await get_tree().process_frame
		if is_instance_valid(button) and button.is_inside_tree():
			button.warp_mouse(button.size / 2.0)
		return


func _queue_name(item: Dictionary) -> String:
	if item.kind == "site":
		var b: Dictionary = item.b
		return TerritoryLogic.building_data(b.id).display_name + (" (Lv%d로)" % (int(b.get("level", 1)) + 1) if b.get("upgrading", false) else "")
	return {"F": "나무", "R": "돌"}.get(String(item.job.kind), "잔해")


func _queue_state(item: Dictionary) -> String:
	if item.kind == "site":
		var b: Dictionary = item.b
		if _t.is_pending_site(b):
			return "재료 기다림 (%s)" % _t.blueprint_text(b)
		if _t.logistics.crew_on(int(b.uid), false) > 0:
			return "짓는 중 · 남은 %s" % _hm(_t.build_minutes_left(b))
		return "건축공 기다림"
	var job: Dictionary = item.job
	if _t.logistics.crew_on_clear(String(job.key), false) > 0:
		return "치우는 중 · 남은 %s" % _hm(_t.clear_minutes_left(job))
	if bool(job.get("blocked", false)):
		return "길이 막힘"
	return "건축공 기다림"


## 「1시간 20분」 · 「40분」
static func _hm(minutes: int) -> String:
	return "%d시간 %d분" % [minutes / 60, minutes % 60] if minutes >= 60 and minutes % 60 != 0 else ("%d시간" % (minutes / 60) if minutes >= 60 else "%d분" % minutes)


func _queue_row(index: int, rows: Array[Dictionary]) -> Control:
	var items: Array = rows[index].items
	var fold: Array = rows[index].fold
	var item: Dictionary = items[0]
	var many: bool = items.size() > 1
	var row := HBoxContainer.new()
	var label := Button.new()
	label.flat = true
	label.alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = "%d. %s%s — %s" % [rows[index].rank, _queue_name(item), " × %d ▾" % items.size() if many else (" ▴" if not fold.is_empty() else ""), _queue_state(item)]
	label.add_theme_font_size_override("font_size", 12)
	label.clip_text = true
	label.tooltip_text = label.text + ("\n누르면 펼침" if many else ("\n누르면 접음" if not fold.is_empty() else "\n누르면 그 자리로"))
	var cell: Vector2 = _t.center_of(item.b) if item.kind == "site" else _clear_center(item.job)
	label.pressed.connect(func() -> void:
		_grid.focus_cell(cell)
		if many:
			for it: Dictionary in items:
				_queue_open_groups[_t.work_key(it)] = true
			_refresh()
		elif not fold.is_empty():
			for k: String in fold:
				_queue_open_groups.erase(k)
			_refresh())
	row.add_child(label)
	for step: int in [-1, 1]:
		var move := Button.new()
		move.name = "Up" if step < 0 else "Down"
		move.text = "▲" if step < 0 else "▼"
		move.tooltip_text = "한 칸 위로" if step < 0 else "한 칸 아래로"
		move.disabled = _day_done or index + step < 0 or index + step >= rows.size()
		move.pressed.connect(_queue_move.bind(index, step))
		row.add_child(move)
	var x := Button.new()
	x.name = "Cancel"
	x.text = "✕"
	x.tooltip_text = "취소 (현장은 확인 창 · 낸 것 전부 돌려받음, 치울 곳은 바로)"
	x.disabled = _day_done
	x.pressed.connect(func() -> void:
		if item.kind == "site":
			_ask_demolish(item.b)
			return
		for it: Dictionary in items:
			_t.unmark_clear(it.job.cell)
		_refresh())
	row.add_child(x)
	return row


## 치울 곳의 가운데 (카메라가 가는 곳): 나무 · 돌은 짝수 2×2칸 가운데 (C-234), 잔해는 첫 칸 가운데
func _clear_center(job: Dictionary) -> Vector2:
	var c: Vector2i = job.cell
	if String(job.kind) == "ruin":
		return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(c.x - posmod(c.x, 2), c.y - posmod(c.y, 2)) + Vector2.ONE


## 공사 줄에서 몇 번째인가 (1부터, 없으면 0): 현장 key = "site:uid", 치울 곳 = 그 key
func queue_rank(key: String) -> int:
	var list: Array[Dictionary] = _t.work_queue()
	for i in list.size():
		var item: Dictionary = list[i]
		var k: String = "site:%d" % int(item.b.uid) if item.kind == "site" else String(item.job.key)
		if k == key:
			return i + 1
	return 0


## 대장간 패널: 제작 주문 (equipment.md 6장)
## 창고: 늘려 주는 상한 · 생산 건물: 멈춘 이유 (C-059)
## 가공 주문 (C-077): 「나무 2 → 판자 1 · 30분」 · 「만들 수 [−] n [+] [∞ 계속]」 · 진행 막대. 0개면 「만들 수」 줄이 깜빡.
## 제재소 · 벽돌 가마 (C-303)는 「채울 수」: 자원마다 숫자 하나를 같이 쓰고, 막대 = 지금 영지에 있는 양 / 채울 수.
## − / + 는 1씩, Shift + 누르기 = 5씩 (rules.craft_step_big). 숫자 칸을 눌러 직접 입력 (0 ~ 99, Enter로 적용)
func _craft_section(b: Dictionary) -> void:
	var lg: Logistics = _t.logistics
	var keep: bool = lg.is_keep(b)
	var made: String = lg.produce_res(b)
	var c: Dictionary = {"mode": "loop" if lg.keep_of(made) < 0 else "count", "goal": maxi(lg.keep_of(made), 0), "done": lg.stock(made)} if keep else lg.craft(b)
	c.told = true  # 건물 창을 열면 「다 만들었습니다」 알림은 봄
	var need: Dictionary = _t.rules.produce_input.get(b.id, {})
	var ins: PackedStringArray = []
	for res: String in need:
		ins.append("%s %d" % [TerritoryLogic.resource_name(res), int(need[res])])
	var out: String = "%s 1" % TerritoryLogic.resource_name(lg.produce_res(b))
	_side_label("%s → %s · %d분" % [" · ".join(ins), out, int(_t.rules.produce_minutes.get(b.id, 0))], 13)
	var loop: bool = c.mode == "loop"
	var row := HBoxContainer.new()
	row.name = "CraftRow"
	row.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "채울 수" if keep else "만들 수"
	title.add_theme_font_size_override("font_size", 13)
	row.add_child(title)
	var big: int = _t.rules.craft_step_big
	var minus := Button.new()
	minus.name = "CraftMinus"
	minus.text = "−"
	minus.tooltip_text = "1개 줄이기 (Shift + 누르기 = %d개)" % big
	minus.focus_mode = Control.FOCUS_NONE
	minus.disabled = loop
	row.add_child(minus)
	var amount := LineEdit.new()
	amount.name = "CraftAmount"
	amount.text = "∞" if loop else str(int(c.goal))
	amount.editable = not loop
	amount.alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.custom_minimum_size = Vector2(44, 0)
	amount.max_length = 2
	amount.tooltip_text = "눌러서 직접 입력 (0 ~ %d) → Enter" % _t.rules.craft_max
	row.add_child(amount)
	var plus := Button.new()
	plus.name = "CraftPlus"
	plus.text = "+"
	plus.tooltip_text = "1개 늘리기 (Shift + 누르기 = %d개)" % big
	plus.focus_mode = Control.FOCUS_NONE
	plus.disabled = loop
	row.add_child(plus)
	var inf := Button.new()
	inf.name = "CraftLoop"
	inf.text = "∞ 계속"
	inf.toggle_mode = true
	inf.button_pressed = loop
	inf.tooltip_text = ("창고가 찰 때까지 계속 만듦. 다시 누르면 %d개까지" % int(_t.rules.keep_default[made])) if keep else "원료가 있는 한 계속 만듦. 다시 누르면 「n개 만들기」(마지막 수)로"
	inf.focus_mode = Control.FOCUS_NONE
	row.add_child(inf)
	_side.add_child(row)
	for pair: Array in [[minus, -1], [plus, 1]]:
		var button: Button = pair[0]
		var dir: int = pair[1]
		button.gui_input.connect(func(event: InputEvent) -> void:  # Shift는 누른 마우스 이벤트에서 읽음 (키를 코드에 안 씀)
			if event is InputEventMouseButton and event.pressed:
				button.set_meta("shift", (event as InputEventMouseButton).shift_pressed))
		button.pressed.connect(func() -> void:
			var step: int = big if button.get_meta("shift", false) else 1
			lg.set_craft_goal(b, (lg.keep_of(made) if keep else int(lg.craft(b).goal)) + dir * step)
			_refresh())
	amount.text_submitted.connect(func(text: String) -> void:  # 칸을 떠날 때는 적용 안 함 (창을 다시 그릴 때 빠지는 칸이 _refresh를 또 부르지 않게)
		if text.strip_edges().is_valid_int():
			lg.set_craft_goal(b, int(text.strip_edges()))
		_refresh())
	inf.toggled.connect(func(on: bool) -> void:
		lg.set_craft_loop(b, on)
		_refresh())
	if not loop and int(c.goal) > 0:
		var bar := ProgressBar.new()
		bar.name = "CraftBar"
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.max_value = int(c.goal)
		bar.value = mini(int(c.done), int(c.goal))
		_side.add_child(bar)
	_side_label(lg.craft_status(b), 12)
	if not loop and int(c.goal) == 0:  # 0개: 「만들 수」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)


## 식당 · 빵집 (C-130): 「목표 [−] n [+] 인분 · 지금 22 / 30 (보관 60)」 · 메뉴 체크 (다음 레벨은 🔒, 재료 없으면 흐린 「(고기 없음)」) · 만드는 중.
## − / + 는 5씩, Shift + 누르기 = 20씩. 숫자 칸을 눌러 직접 입력 → Enter. 목표 0이면 줄이 깜빡 (C-077 「만들 수」와 같은 조작)
func _dish_section(b: Dictionary) -> void:
	var k: Kitchen = _t.kitchen
	var here: int = k.store_total(int(b.uid))
	var row := HBoxContainer.new()
	row.name = "TargetRow"
	row.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "목표"
	title.add_theme_font_size_override("font_size", 13)
	row.add_child(title)
	var step: int = _t.rules.dish_target_step
	var big: int = _t.rules.dish_target_step_shift
	var minus := Button.new()
	minus.name = "TargetMinus"
	minus.text = "−"
	minus.tooltip_text = "%d인분 줄이기 (Shift + 누르기 = %d)" % [step, big]
	minus.focus_mode = Control.FOCUS_NONE
	row.add_child(minus)
	var amount := LineEdit.new()
	amount.name = "TargetAmount"
	amount.text = str(k.target(b))
	amount.alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.custom_minimum_size = Vector2(48, 0)
	amount.max_length = 3
	amount.tooltip_text = "눌러서 직접 입력 (0 ~ %d) → Enter" % k.cap(b)
	row.add_child(amount)
	var plus := Button.new()
	plus.name = "TargetPlus"
	plus.text = "+"
	plus.tooltip_text = "%d인분 늘리기 (Shift + 누르기 = %d)" % [step, big]
	plus.focus_mode = Control.FOCUS_NONE
	row.add_child(plus)
	var now := Label.new()
	now.name = "TargetNow"
	now.text = "인분 · 지금 %d / %d (보관 %d)" % [here, k.target(b), k.cap(b)]
	now.tooltip_text = "이 건물에 늘 이만큼 쌓아 둠. 모자라면 재료가 있는 메뉴를 골라 만들고, 닿으면 쉼.\n요리 · 빵은 상하지 않지만 보관 상한 넘게는 안 쌓임"
	now.mouse_filter = Control.MOUSE_FILTER_PASS
	now.add_theme_font_size_override("font_size", 12)
	row.add_child(now)
	_side.add_child(row)
	for pair: Array in [[minus, -1], [plus, 1]]:
		var button: Button = pair[0]
		var dir: int = pair[1]
		button.gui_input.connect(func(event: InputEvent) -> void:  # Shift는 누른 마우스 이벤트에서 읽음 (키를 코드에 안 씀)
			if event is InputEventMouseButton and event.pressed:
				button.set_meta("shift", (event as InputEventMouseButton).shift_pressed))
		button.pressed.connect(func() -> void:
			k.set_target(b, k.target(b) + dir * (big if button.get_meta("shift", false) else step))
			_refresh())
	amount.text_submitted.connect(func(text: String) -> void:
		if text.strip_edges().is_valid_int():
			k.set_target(b, int(text.strip_edges()))
		_refresh())
	var quick := HBoxContainer.new()  # 목표 단추 (C-307): 1일치 · 2일치는 사람 수를, 최대는 보관 상한을 따라 저절로 늚
	quick.name = "TargetModes"
	quick.add_theme_constant_override("separation", 4)
	for mode: String in Kitchen.TARGET_MODES:
		var pick := Button.new()
		pick.name = "Target_" + mode
		pick.text = String(Kitchen.TARGET_MODES[mode])
		pick.toggle_mode = true
		pick.focus_mode = Control.FOCUS_NONE
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.add_theme_font_size_override("font_size", 12)
		pick.set_pressed_no_signal(k.target_mode(b) == mode)
		pick.tooltip_text = "보관 상한까지 채움 (지금 %d인분). 건물을 올리면 같이 늘어남" % k.cap(b) if mode == "max" else "영지민 %d명의 %s. 사람이 늘면 목표도 같이 늘어남" % [_t.book.people.size(), pick.text]
		pick.pressed.connect(func() -> void:
			k.set_target_mode(b, mode)
			_refresh())
		quick.add_child(pick)
	_side.add_child(quick)
	if k.target(b) == 0:  # 0: 「목표」 줄이 깜빡
		var blink: Tween = row.create_tween().set_loops()
		blink.tween_property(row, "modulate:a", 0.35, 0.45)
		blink.tween_property(row, "modulate:a", 1.0, 0.45)
	# 메뉴 켜기 / 끄기: 지금 레벨 것은 체크, 다음 레벨은 🔒 흐림
	var menu := GridContainer.new()
	menu.name = "MenuGrid"
	menu.columns = 2
	menu.add_theme_constant_override("h_separation", 8)
	menu.add_theme_constant_override("v_separation", 0)
	var level: int = int(b.get("level", 1))
	for rec: Dictionary in k.menu(b):
		var id: String = String(rec.id)
		var check := CheckBox.new()
		check.name = "Menu_" + id
		check.focus_mode = Control.FOCUS_NONE
		check.add_theme_font_size_override("font_size", 12)
		var ins: PackedStringArray = []
		for res: String in rec.input:
			ins.append("%s %d" % [TerritoryLogic.resource_name(res), int(rec.input[res])])
		check.tooltip_text = "%s → %d인분 · 포만감 +%d%s · %d분" % [" + ".join(ins), int(rec.out), int(rec.satiety),
			" · 기분 +%d 「%s」" % [int(rec.mood), String(rec.get("mood_text", ""))] if int(rec.get("mood", 0)) > 0 else "", int(rec.minutes)]
		if int(rec.level) > level:
			check.text = "%s 🔒%d레벨" % [rec.name, int(rec.level)]
			check.disabled = true
			check.modulate.a = 0.5
		else:
			var lack: String = k.lacking(rec)
			check.text = String(rec.name) + (" (%s 없음)" % lack if lack != "" else "")
			check.button_pressed = Kitchen.menu_on(b, id)
			if lack != "":
				check.add_theme_color_override("font_color", CozyTheme.INK2)
				check.add_theme_color_override("font_pressed_color", CozyTheme.INK2)
			check.toggled.connect(func(_on: bool) -> void:
				k.toggle_menu(b, id)
				_refresh())
		menu.add_child(check)
	_side.add_child(menu)
	_side_label("음식: %s" % k.dishes_text(int(b.uid)), 12)
	_side_label(k.status_line(b), 12)


func _storage_section(b: Dictionary) -> void:
	var lg: Logistics = _t.logistics
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var kinds: Array = data.storage.keys().filter(func(r: String) -> bool: return Logistics.STORED.has(r))
	if not kinds.is_empty():
		var parts: PackedStringArray = []
		for res: String in ["wood", "plank", "ore", "grain"]:
			if kinds.has(res):
				parts.append("%s +%d" % [TerritoryLogic.resource_name(res), data.storage_cap(res, int(b.get("level", 1)))])
		_side_label("영지 상한 " + " · ".join(parts) + " (같은 묶음도 같이)", 13)
	match lg.stop_reason(b):
		"order" when lg.is_keep(b):  # C-303
			var goal: int = lg.keep_of(lg.produce_res(b))
			_side_label("%d개를 다 채워 쉬는 중 (쓰면 바로 다시)" % goal if goal > 0 else "채울 수가 0이라 쉬는 중", 13)
		"held":
			_side_label("공사에 쓸 %s 남겨 두고 쉬는 중" % BattleTypes.josa(TerritoryLogic.resource_name(lg.held_raw(b)), "을", "를"), 13)
		"order":
			_side_label("주문 끝 — 일꾼은 자리에 앉아 쉬는 중 (만들 수를 올리면 바로)" if int(lg.craft(b).goal) > 0 else "만들 수가 0개라 쉬는 중", 13)
		"full":
			_side_label("창고가 가득 차 쉬는 중 — 창고를 짓거나 올리세요", 13)
		"input":
			_side_label("원료가 없어 쉬는 중", 13)


## 대장간 건물 창 (C-278): 만들기 · 강화는 모두 대장간 창에서. 여기는 여는 단추와 만드는 중 한 줄만
func _smithy_section() -> void:
	var open := Button.new()
	open.name = "SmithyOpen"
	open.text = "제작하기"
	open.custom_minimum_size = Vector2(0, 40)
	CozyTheme.style_button(open, CozyTheme.MINT)
	open.pressed.connect(open_smithy)
	_side.add_child(open)
	if not _t.orders.is_empty():
		_side_label("만드는 중: %s (%s)" % [SmithyScreen.order_names(_t), "오늘 밤 완성" if _run != null and _run.manual_bedtime() else "새벽에 완성"], 13)


## 방금 만든 전용 아이템이 끼워진 것을 보여 줌 (C-264): 주인의 상태창을 「전용」 칸으로 열고 그 칸에 빛줄기
func _show_exclusive(data: ExclusiveData) -> void:
	for h: Dictionary in _run.hunter_list:
		if String(h.get("named", "")) == data.owner:
			_lord_menu.open_gear(String(h.id), "armor")
			_lord_menu.status.stage.beam("armor")
			return


# ── 성 · 영지민 · 감옥 · 서약 (residents.md · dungeon.md · thralls.md) ──

## 영주 집 창 (C-183): 다른 건물 창과 같은 모양 (BuildingPanel.fill_castle). 서재 · 보관함 · 각성 · 눈빛은 다른 곳에서만
func _castle_view() -> void:
	BuildingPanel.new(self).fill_castle()


func _view_button(text: String, view: String) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(func() -> void:
		if view == "residents":  # 성 → 영지민 목록은 늘 전부
			_resident_filter = ""
		_open_view(view))  # 영주 집 창에서 다른 창으로 (영주 집 선택을 풂, 감옥은 그대로)
	_side.add_child(button)


## 낮 사건 자리를 눌렀나 (C-309): 발자국 끝 (한 칸 둘레) → 다음 토막 · 숨어 살던 사람 → 창
func press_day_scene(cell: Vector2i, who: String) -> bool:
	if _mode != Mode.SELECT or _day_done or who != "" and who != "hider":
		return false
	var d: DayScenes = _t.day_scenes
	if who == "hider":
		_open_view("hider")
		return true
	var end: Vector2i = d.trail_end()
	if end.x < 0 or maxi(absi(cell.x - end.x), absi(cell.y - end.y)) > 1:
		return false
	var text: String = d.follow()
	_log(text)
	_prompt.text = text
	if bool(d.bread.found):
		_open_view("hider")
	else:
		_refresh()
	return true


## 지도의 동그라미를 눌렀을 때 ("p:<id>" 영지민 · "g:<id>" 구울)
func _select_person(key: String) -> void:
	_selected_uid = 0
	_castle_selected = false
	_selected_ruin = ""
	if key.begins_with("h:") or key.begins_with("c:"):  # 동료 (C-249) · 관리인 (C-276) → 영지민과 같은 오른쪽 상태창
		if _lord_menu.window.visible or _lord_menu.status.visible:
			_lord_menu.close()
		_side_view = ("hunter:" if key.begins_with("h:") else "sup:") + key.substr(2)
		_refresh()
		return
	if key.begins_with("k:"):  # 목욕하러 가는 혈족 → 큰 창 관리인 탭 (혈족 기분, C-014)
		_open_people("sup", key.substr(2))
		return
	_side_view = ("resident:" if key.begins_with("p:") else "ghoul:") + key.get_slice(":", 1)
	_refresh()


const RES_BAR_W: float = 34.0


## 일터 고르기 목록 (관리창 줄 · 상태창, C-052): [uid, 글, 툴팁, 못 고름]. 맨 위 「노는 중」(0), 그다음 칸 있는 건물 (일 이름 · 앉은 수/칸)
## recommend: 그 사람의 솜씨가 맞는 건물 글 끝에 「★ 추천」 (관리창, C-107)
func _workplace_items(p: Dictionary, recommend: bool = false) -> Array:
	var book: ResidentBook = _t.book
	var items: Array = [[0, "노는 중", "칸에서 빼기 (건축공이 없으면 공사를 도움)", false]]
	for b in _t.buildings:
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var kind: String = data.slot_kind()
		if kind == "":
			continue
		var cap: int = data.slots(kind, int(b.get("level", 1)))
		var label: String = "%s %d/%d%s" % [data.display_name, book.sent_to(b.uid).size(), cap, " (짓는 중)" if b.days_left > 0 else ""]
		var skill: String = String(ResidentBook.SKILL_FOR.get(b.id, ""))
		if recommend and skill != "" and int(p.get("skills", {}).get(skill, 0)) > 0:
			label += " ★ 추천"
		items.append([int(b.uid), label, "%s · %s" % [ResidentBook.JOB_TEXT[kind], data.worker if data.worker != "" else data.display_name],
			book.free_seats(b) <= 0 and int(p.work_pref) != int(b.uid)])
	return items


func _row_icon(tex: Texture2D, color: Color, node_name: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.texture = tex
	icon.custom_minimum_size = Vector2(16, 16)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = color
	return icon


## 작은 막대 (0~100): 좋음 초록 → 나쁨 빨강. high_good = false면 낮을수록 좋음 (피로)
func _mini_bar(value: int, high_good: bool, width: float = RES_BAR_W) -> Control:
	var good: float = clampf((value if high_good else 100 - value) / 100.0, 0.0, 1.0)
	var back := ColorRect.new()
	back.color = Color(0.45, 0.32, 0.25, 0.45)
	back.custom_minimum_size = Vector2(width, 7)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := ColorRect.new()
	var mid := Color("f0b83e")
	fill.color = Color("e2574c").lerp(mid, good * 2.0) if good < 0.5 else mid.lerp(Color("7cbf6b"), (good - 0.5) * 2.0)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(value / 100.0, 0.04, 1.0)
	back.add_child(fill)
	return back


func _bar_text(label: String, value: int) -> String:
	var filled: int = clampi(roundi(value / 10.0), 0, 10)
	return "%s %s %d" % [label, "■".repeat(filled) + "□".repeat(10 - filled), value]


## 영지민 상태창 (residents.md 2·3장, screens.md ⑮)
## 오른쪽 상태창 머리 (영지민 · 동료가 같이 씀, C-249): 얼굴 44 · 이름 20. [머리 줄, 오른쪽 글 상자, 이름 줄]. 머리 줄은 다 채운 뒤 _side에 넣음
func side_head(face_tex: Texture2D, title: String) -> Array:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var face := TextureRect.new()
	face.texture = face_tex
	face.custom_minimum_size = Vector2(44, 44)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(face)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.name = "SideName"
	name_label.text = title
	name_label.add_theme_font_size_override("font_size", 20)
	name_row.add_child(name_label)
	info.add_child(name_row)
	head.add_child(info)
	return [head, info, name_row]


## 상태창 막대 줄 (영지민 · 동료가 같이 씀): [이름, 값 0~100, 높을수록 좋음, 툴팁, 숫자 노드 이름, 숫자 글]
func side_bars(stats: Array) -> void:
	var bars := GridContainer.new()
	bars.columns = 3
	bars.add_theme_constant_override("h_separation", 8)
	bars.add_theme_constant_override("v_separation", 2)
	for stat: Array in stats:
		var key := Label.new()
		key.text = String(stat[0])
		key.custom_minimum_size.x = 44
		key.add_theme_font_size_override("font_size", 12)
		key.add_theme_color_override("font_color", CozyTheme.INK2)
		bars.add_child(key)
		var bar: Control = _mini_bar(int(stat[1]), bool(stat[2]), 170.0)
		bar.tooltip_text = String(stat[3])
		bar.mouse_filter = Control.MOUSE_FILTER_STOP
		bars.add_child(bar)
		var num := Label.new()
		num.name = String(stat[4])
		num.text = String(stat[5])
		num.add_theme_font_size_override("font_size", 12)
		bars.add_child(num)
	_side.add_child(bars)


## 상태창 탭 줄 (영지민 · 동료가 같이 씀): 노드 이름 prefix + key, 고르면 pick(key) + 아래 줄
func side_tabs(prefix: String, names: Dictionary, current: String, pick: Callable) -> void:
	var tab_row := HBoxContainer.new()
	for key: String in names:
		var tab := Button.new()
		tab.name = prefix + key
		tab.flat = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.text = String(names[key])
		tab.add_theme_color_override("font_color", CozyTheme.WARN if current == key else CozyTheme.INK2)
		tab.add_theme_color_override("font_hover_color", CozyTheme.WARN)
		tab.pressed.connect(pick.bind(key))
		tab_row.add_child(tab)
	_side.add_child(tab_row)
	_side.add_child(HSeparator.new())


func _resident_view(id: int) -> void:
	var book: ResidentBook = _t.book
	var p: Dictionary = book.by_id(id)
	if p.is_empty():
		_side_label("이 영지민은 이제 영지에 없어요.", 14)
		_back_to("residents")
		return
	GameState.first("first_resident_window")  # 처음 영지민 상태창 (C-061)
	var table: ResidentTable = book.table
	var mood: int = book.mood(p)
	# ── 위 카드 (2026-12-09): 얼굴 · 이름 · 한 줄 소개 · 지금 하는 일, 막대 5개, 영주의 손길 버튼
	var parts: Array = side_head(PixelArt.servant(p.id, String(p.get("gender", ""))), "%s %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.get("gender", ""), "")])
	var head: HBoxContainer = parts[0]
	var info: VBoxContainer = parts[1]
	var name_row: HBoxContainer = parts[2]
	var rank: String = book.rank_label(p)
	var wage: String = _t.wages.wage_text(p)
	var owed: int = int(p.get("debt", 0))
	if rank != "" or wage != "" or owed > 0:  # 이름 옆 「★3 숙련공 · 품삯 4」 · 「품삯 1」 · 「품삯 없음」 (C-258 · C-317)
		var bits: PackedStringArray = []
		if rank != "":
			bits.append(rank)
		if wage != "":
			bits.append(wage)
		elif rank == "":
			bits.append("밀린 품삯 %d" % owed)
		var mark := Label.new()
		mark.name = "RankMark"
		mark.text = " · ".join(bits)
		var tips: PackedStringArray = []
		if rank != "":
			tips.append(book.rank_tip(p))
		if _t.wages.wage_of(p) > 0 and rank == "":
			tips.append("품삯 하루 금화 %d (06:00)" % _t.wages.wage_of(p))
		elif wage != "" and _t.wages.wage_of(p) == 0:
			tips.append("일터가 없으면 품삯이 없습니다")
		if owed > 0:
			tips.append("밀린 품삯 %d" % owed)
		mark.tooltip_text = "\n".join(tips)
		mark.mouse_filter = Control.MOUSE_FILTER_STOP
		mark.add_theme_font_size_override("font_size", 11)
		mark.add_theme_color_override("font_color", CozyTheme.WARN)
		name_row.add_child(mark)
	var hunger: int = _t.hunger_stage(p)
	if hunger > 0:  # 배고픔 표정 (C-015)
		var hungry := _row_icon(HungerFace.face(hunger), Color.WHITE, "HungerIcon")
		hungry.custom_minimum_size = Vector2(22, 22)
		hungry.tooltip_text = _t.hunger_tip(p)
		name_row.add_child(hungry)
	var att: String = book.attitude(p, mood)  # 태도 아이콘 (C-158)
	var att_label := Label.new()
	att_label.name = "AttitudeIcon"
	att_label.text = "%s %s" % [book.attitude_icon(att), book.attitude_name(att)]
	att_label.add_theme_font_size_override("font_size", 13)
	att_label.add_theme_color_override("font_color", CozyTheme.BAD if att in ["grudge", "leaving"] else (CozyTheme.GOOD if att in ["adore", "worship"] else CozyTheme.INK2))
	att_label.tooltip_text = "태도: " + book.attitude_reason(p)
	att_label.mouse_filter = Control.MOUSE_FILTER_STOP
	name_row.add_child(att_label)
	var sub := Label.new()
	sub.name = "ResidentSub"
	sub.text = "%s · %s · %s" % [_t.book.years_text(p), table.races.get(p.race, p.race), table.origins.get(p.origin, p.origin)]
	if bool(p.get("wanted", false)):  # 정화령 피난민 (C-137): 수색 명단
		sub.text += " · 🔍 수색 명단%s" % (" (%s)" % String(p.refugee_role) if p.has("refugee_role") else "")
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", CozyTheme.INK2)
	info.add_child(sub)
	if String(p.get("quote", "")) != "":  # 정해진 사람의 한마디 (C-063 첫 건축공)
		var quote := Label.new()
		quote.name = "QuoteLine"
		quote.text = "「%s」" % p.quote
		quote.add_theme_font_size_override("font_size", 12)
		quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(quote)
	var now := Label.new()
	now.text = "지금: %s · 효율 %d%%" % [book.activity(p), roundi(book.efficiency(p) * 100)]
	now.add_theme_font_size_override("font_size", 12)
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(now)
	var bond_line: Button = bond_button(p, "BondLine")  # ♥ 그레타와 서로 좋아함 (C-256)
	if bond_line != null:
		info.add_child(bond_line)
	_side.add_child(head)
	var reasons: PackedStringArray = []
	for r in book.mood_reasons(p):
		reasons.append("%s %+d" % [r.text, r.value])
	# 막대 4개 + 단계 이름 (C-158: 건강은 화면에서 뺌)
	var stats: Array = []
	for stat: Array in [["기분", mood, true, "기분 %d (기본 %d)\n%s" % [mood, _t.rules.mood_base, "\n".join(reasons)], "mood"], ["배", int(p.satiety), true, "포만감 %d / 100" % int(p.satiety), "satiety"],
			["피로", int(p.fatigue), false, "피로도 %d / 100 (높을수록 나쁨)" % int(p.fatigue), "fatigue"], ["혈액량", int(p.blood_vol), true, "혈액량 %d / 100" % int(p.blood_vol), "blood_vol"]]:
		stats.append([stat[0], stat[1], stat[2], stat[3], "BarStage_" + String(stat[4]), ("%d %s" % [int(stat[1]), book.bar_stage_text(String(stat[4]), int(stat[1]))]).strip_edges()])
	side_bars(stats)
	DaySceneUi.bet_section(self, p)  # 일 내기 (C-309)
	# 영주의 손길: 창가의 눈빛 (C-031 ⑥) · 불러서 칭찬 · 경고 · ♥ 같은 집에 (C-031 ①)
	var actions := HFlowContainer.new()
	var life: VillageLife = _t.life
	var gaze_why: String = life.gaze_block(p)
	var gaze := Button.new()
	gaze.name = "GazeButton"
	gaze.text = "눈빛 %d/%d" % [life.gaze_left(), _t.rules.gaze_per_day]
	gaze.disabled = gaze_why != "" or _day_done
	gaze.tooltip_text = "창가의 눈빛: %d시간 동안 일 속도 +%d%% · 안 지침 · 눈이 붉게 빛남. 쓸 때마다 의심 +%d%s%s" % [_t.rules.gaze_minutes / 60, roundi(_t.rules.gaze_speed * 100), life.gaze_suspicion(),
		" (목마른 영주: 굶주린 눈은 감추기 어려움)" if _t.lord_thirsty() else "", "\n못 씀: " + gaze_why if gaze_why != "" else ""]
	gaze.pressed.connect(func() -> void:
		_log(life.gaze(p))
		_refresh())
	actions.add_child(gaze)
	var summoned: bool = _t.castle.summon_day == _t.day
	for praise: bool in ([true, false] if _t.rules.audience_on else []):  # 알현에 불러 칭찬 · 경고 — 알현을 꺼 두면 없음 (2026-12-09)
		var button := Button.new()
		button.text = "칭찬" if praise else "경고"
		button.tooltip_text = "알현에 불러서 %s (하루 1명): %s" % ["칭찬" if praise else "경고", "기분 +5 · 저울 +%d" % _t.rules.scale_praise if praise else "저울 −%d" % _t.rules.scale_warn]
		button.disabled = summoned or _day_done
		button.pressed.connect(func() -> void:
			_prompt.text = _t.castle.summon(p.id, praise)
			_refresh())
		actions.add_child(button)
	var crush: int = life.crush_of(int(p.id))
	if crush >= 0:
		var together := Button.new()
		together.name = "TogetherButton"
		var pair: Array = life.crushes[crush]
		var other: Dictionary = book.by_id(int(pair[1]) if int(pair[0]) == int(p.id) else int(pair[0]))
		together.text = "♥ %s 같은 집에" % BattleTypes.josa(String(other.get("name", "?")), "과", "와")
		together.pressed.connect(func() -> void:
			_log(life.place_together(crush))
			_refresh())
		actions.add_child(together)
	_side.add_child(actions)
	# ── 탭 3개: 일 · 집 / 기분 / 사람
	side_tabs("ResidentTab_", {"work": "일 · 집", "mood": "기분", "people": "사람"}, _resident_tab, func(key: String) -> void:
		_resident_tab = key
		_refresh())
	match _resident_tab:
		"mood":
			_resident_mood_tab(p, mood)
		"people":
			_resident_people_tab(p)
		_:
			_resident_work_tab(p)
	if not p.has("companion_id"):  # 떠나보내기 (C-186): 영지에서 내보냄
		var away := Button.new()
		away.name = "SendAway"
		away.text = "떠나보내기"
		away.focus_mode = Control.FOCUS_NONE
		away.tooltip_text = "이 사람을 영지에서 내보냄 (의심 +%d)" % (_t.rules.dismiss_suspicion * (2 if int(p.get("debt", 0)) > 0 else 1))
		away.disabled = _day_done
		away.pressed.connect(func() -> void:
			ConfirmBox.ask("%s 영지에서 내보낼까요? 소문이 날 수 있습니다." % BattleTypes.josa(String(p.name), "을", "를"), [], func() -> void:
				var said: String = book.dismiss(p)
				_log(said)
				_prompt.text = said
				_open_view("residents")))
		_side.add_child(away)
	_back_to("residents")


## 「일 · 집」 탭: 일 · 칸 · 근무 · 사혈 · 집을 누르면 펼쳐지는 버튼 하나씩 + 솜씨 · 특성
func _resident_work_tab(p: Dictionary) -> void:
	var book: ResidentBook = _t.book
	var table: ResidentTable = book.table
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	# 일터 = 건물 칸 (residents.md 7-1, C-052): 일은 그 건물이 정함
	_pick_row(grid, "일터", "JobPick", _workplace_items(p), int(p.work_pref), func(uid: Variant) -> void: book.seat_by_hand(p, int(uid)))
	if int(p.get("work_pref", 0)) != 0:  # 일터에서 빼기 (C-116): 칸을 비우고 노는 영지민으로
		grid.add_child(Control.new())
		var unseat := Button.new()
		unseat.name = "UnseatButton"
		unseat.text = "일터에서 빼기"
		unseat.tooltip_text = "이 사람을 지금 일하는 건물 칸에서 빼 노는 영지민으로"
		unseat.disabled = _day_done
		unseat.pressed.connect(func() -> void:
			var where: Dictionary = _t.by_uid(int(p.work_pref))
			book.unseat(p)
			if not where.is_empty():
				_prompt.text = "%s: %s에서 뺐어요." % [p.name, TerritoryLogic.building_data(where.id).display_name]
			_refresh())
		grid.add_child(unseat)
	var shifts: Array = []
	for key: String in ResidentBook.SHIFT_TEXT:
		var locked: bool = key in ["night", "both"] and _t.feature_lock() != ""
		shifts.append([key, ResidentBook.SHIFT_TEXT[key], {"day": "낮에 일하고 밤에 잠", "night": "영주가 사냥하는 밤에 일함: 산출 절반, 효율 −10%",
			"both": "낮·밤 둘 다: 산출 ×2, 수면 −80. 이틀이면 쓰러짐", "rest": "일 안 하고 잠"}[key] + ("\n(밤 근무는 %s)" % _t.feature_lock() if locked else ""), locked])
	_pick_row(grid, "근무", "ShiftPick", shifts, String(p.get("shift", "day")), func(key: Variant) -> void:
		p.shift = String(key)
		book.assign_jobs())
	_pick_row(grid, "사혈", "DonatePick", [["", "보통", "", false], ["priority", "우선", "병원에서 먼저 뽑음", false], ["exclude", "빼기", "사혈을 받지 않음", false]], String(p.donate),
		func(key: Variant) -> void: p.donate = String(key))
	# 집 옮기기: 고르면 기분 미리보기 (C-005 4장)
	var homes: Array = [[int(p.home), _home_name(p.home) + (" (직접 고름)" if int(p.get("home_pref", 0)) != 0 else ""), "지금 사는 곳", false]]
	for uid in [0] + Array(book.home_options(p)):
		if uid == p.home:
			continue
		var preview: Dictionary = book.home_mood_preview(p, uid)
		homes.append([int(uid), "%s · 기분 %+d" % [_home_name(uid), preview.mood], "\n".join(preview.reasons) if not preview.reasons.is_empty() else "자리 효과 차이 없음", false])
	_pick_row(grid, "집", "HomePick", homes, int(p.home), func(uid: Variant) -> void:
		book.set_home(p, int(uid))
		_prompt.text = "%s: %s 옮겼어요." % [p.name, BattleTypes.josa(_home_name(int(uid)), "으로", "로")]
		for line in _t.life.take_notes():  # ♥ 둘이 같은 집이 됨 (C-256)
			_log(line))
	_side.add_child(grid)
	var skills: PackedStringArray = []
	for key: String in p.skills:
		skills.append("%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	_side_label("솜씨: " + (", ".join(skills) if not skills.is_empty() else "없음"), 13)
	var traits := HFlowContainer.new()
	var title := Label.new()
	title.text = "특성:"
	title.add_theme_font_size_override("font_size", 13)
	traits.add_child(title)
	for trait_id: String in p.traits:
		var chip := Label.new()
		chip.text = table.trait_name(trait_id)
		chip.tooltip_text = table.trait_desc(trait_id)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.add_theme_font_size_override("font_size", 13)
		chip.add_theme_color_override("font_color", CozyTheme.WARN)
		traits.add_child(chip)
	if p.traits.is_empty():
		title.text = "특성: 없음"
	_side.add_child(traits)


## 「기분」 탭: 기분 이유 (+ 초록 · − 빨강) · 태도 (C-158) · 사혈 · 피 맛
func _resident_mood_tab(p: Dictionary, mood: int) -> void:
	var book: ResidentBook = _t.book
	_side_label("기분 %d (기본 %d)" % [mood, _t.rules.mood_base], 15)
	var list: Array = book.mood_reasons(p)
	if list.is_empty():
		_side_label("특별한 일 없음", 13)
	for r in list:
		var row := HBoxContainer.new()
		var text := Label.new()
		text.text = String(r.text)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_font_size_override("font_size", 13)
		row.add_child(text)
		var value := Label.new()
		value.text = "%+d" % int(r.value)
		value.add_theme_font_size_override("font_size", 13)
		value.add_theme_color_override("font_color", CozyTheme.GOOD if int(r.value) > 0 else CozyTheme.BAD)
		row.add_child(value)
		_side.add_child(row)
	_side.add_child(HSeparator.new())
	var att: String = book.attitude(p, mood)
	_side_label("태도 %s %s — %s" % [book.attitude_icon(att), book.attitude_name(att), book.attitude_reason(p)], 13)
	_side_label("병원 사혈 %d번 · 피 맛 %s" % [p.donations, book.table.tastes.get(p.taste, p.taste)], 13)
	_side_label("%s%s" % [book.grade_text(p), " · " + String(p.title) if String(p.get("title", "")) != "" else ""], 13)  # 등급 (★은 처음 받은 그대로, C-330)


## 「사람」 탭: 관계 (가족 · 친구 · 앙숙, 누르면 그 사람) · 일지
func _resident_people_tab(p: Dictionary) -> void:
	var book: ResidentBook = _t.book
	var any: bool = false
	var bond: Dictionary = _t.life.bond_of(int(p.id))
	if not bond.is_empty():  # 맨 위 ♥ 관계 (C-256): 부부 · 연인 · 서로 좋아함
		any = true
		var o: Dictionary = book.by_id(int(bond.id))
		var lover := Button.new()
		lover.name = "BondPerson"
		lover.flat = true
		lover.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lover.icon = PixelArt.servant(int(o.id), String(o.get("gender", "")))
		lover.text = "♥ %s · %s" % [VillageLife.BOND_WORD[bond.kind], o.name]
		lover.add_theme_color_override("font_color", CozyTheme.ROSE)
		var lid: int = int(o.id)
		lover.pressed.connect(func() -> void: _select_person("p:%d" % lid))
		_side.add_child(lover)
	for kind: String in ["family", "friends", "rivals"]:
		for other_id in p[kind]:
			var o: Dictionary = book.by_id(int(other_id))
			if o.is_empty() or (kind == "family" and int(o.id) == int(p.get("spouse", 0))):
				continue
			any = true
			var button := Button.new()
			button.flat = true
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.icon = PixelArt.servant(int(o.id), String(o.get("gender", "")))
			button.text = "%s · %s" % [{"family": "가족", "friends": "친구", "rivals": "앙숙"}[kind], o.name]
			var oid: int = int(o.id)
			button.pressed.connect(func() -> void: _select_person("p:%d" % oid))
			_side.add_child(button)
	if not any:
		_side_label("아직 가까운 사람이 없어요.", 13)
	_side.add_child(HSeparator.new())
	_side_label("일지", 15)
	if p.log.is_empty():
		_side_label("아직 적힌 게 없어요.", 12)
	for l in p.log.slice(maxi(p.log.size() - 8, 0)):
		_side_label("· " + String(l), 12)


## ♥ 관계 한 줄 (C-256): 분홍 납작한 버튼, 누르면 상대의 상태창. 관계가 없으면 null
func bond_button(p: Dictionary, node_name: String) -> Button:
	var text: String = _t.life.bond_text(p)
	if text == "":
		return null
	var other: int = int(_t.life.bond_of(int(p.id)).id)
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = text
	b.tooltip_text = "누르면 %s의 상태창" % _t.book.by_id(other).name
	b.add_theme_font_size_override("font_size", 12)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, CozyTheme.ROSE)
	b.pressed.connect(func() -> void: _select_person("p:%d" % other))
	return b


## 「이름 [고르기 ▾]」 한 줄 (웹의 <label> + <select>). items: [[키, 글, 툴팁, 막힘]]. 고르면 on_pick(키) 뒤 다시 그림
func _pick_row(grid: GridContainer, label: String, node_name: String, items: Array, current: Variant, on_pick: Callable) -> void:
	_grid_label(grid, label)
	var pick := OptionButton.new()
	pick.name = node_name
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.clip_text = true
	pick.disabled = _day_done
	var keys: Array = []
	for i in items.size():
		var item: Array = items[i]
		keys.append(item[0])
		pick.add_item(String(item[1]))
		if String(item[2]) != "":
			pick.set_item_tooltip(i, String(item[2]))
		pick.set_item_disabled(i, bool(item[3]))
	pick.select(maxi(keys.find(current), 0))
	pick.item_selected.connect(func(index: int) -> void:
		on_pick.call(keys[index])
		_refresh())
	grid.add_child(pick)


func _grid_label(grid: GridContainer, text: String, color: Color = CozyTheme.INK2) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color)
	grid.add_child(l)



func _ghoul_view(id: int) -> void:
	var g: Dictionary = {}
	for one in _t.book.ghouls:
		if one.id == id:
			g = one
	if g.is_empty():
		_side_label("이 구울은 이제 없어요.", 14)
		_back_to("residents")
		return
	_side_label(g.name, 20)
	_side_label("구울 · 예전: %s\n말없이 일만 해요. 건축 · 채집 1명. 해 질 녘 피 %d을 먹어요.\n%s" % [g.former, _t.rules.meal_ghoul,
		"배부름" if g.fed else "굶은 지 %d일 (%d일이면 날뜀)" % [g.hungry_days, _t.rules.ghoul_rampage_days]], 13)
	_back_to("residents")


func _back_to(view: String) -> void:
	var back := Button.new()
	back.text = "◂ 목록으로"
	back.pressed.connect(func() -> void:
		_side_view = view
		_refresh())
	_side.add_child(back)


func _back_to_castle() -> void:
	var back := Button.new()
	back.text = "◂ 성으로"
	back.pressed.connect(func() -> void:
		_side_view = ""
		_castle_selected = true
		_selected_uid = 0
		_selected_ruin = ""
		_refresh())
	_side.add_child(back)


## 지하 감옥 (dungeon.md 2장): 포로 카드 + 하루 행동 하나
func _prison_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("지하 감옥 (%d/%d칸)" % [castle.prisoners.size(), castle.prison_cells()], 20)
	_side_label("밤에 제압한 인간형 적이 포로로 와요. 포로도 식량 %.1f을 먹고, 가끔 탈옥해요. 포로 1명당 하루 한 가지." % _t.rules.food_per_prisoner, 12)
	if _last_result != "":
		_side_label(_last_result, 13)
	# C-022: 심문실 증축은 없앰 (뱀파이어 건물)
	if castle.prisoners.is_empty():
		_side_label("비어 있어요. 밤에 인간형 적을 「제압」하면 데려와요.", 13)
	for p in castle.prisoners:
		_side_label("%s · 건강 %d · 심문 %d/%d%s" % [p.name, p.health, p.interrogations, _t.rules.interrogations, " · 오늘 함" if p.acted_day == _t.day else ""], 14)
		var row := HFlowContainer.new()
		for action: String in CastleLogic.PRISONER_ACTIONS:
			var reason: String = castle.prisoner_block_reason(p.id, action)
			var button := Button.new()
			button.text = CastleLogic.PRISONER_ACTIONS[action]
			button.tooltip_text = _prisoner_tip(action, p) + ("\n못 함: " + reason if reason != "" else "")
			button.disabled = reason != "" or _day_done
			var id: int = p.id
			var who: String = String(p.name)
			button.pressed.connect(func() -> void:
				var run_it: Callable = func() -> void:
					_last_result = castle.prisoner_action(id, action)
					if action == "donate" and not castle.last_drain.is_empty():
						_play_drain(castle.last_drain)
					_refresh()
				# 포로가 사라지는 선택은 확인 창 (C-071 ⑤): 팔기 · 처형
				var question: String = {"sell": "포로 %s 상인에게 파시겠습니까?",
					"execute": "포로 %s 처형하시겠습니까?"}.get(action, "")
				if question == "":
					run_it.call()
				else:
					ConfirmBox.ask(question % (who + ConfirmBox.obj(who)), [_prisoner_tip(action, castle.prisoner_by_id(id))], run_it))
			row.add_child(button)
		_side.add_child(row)
	_back_to_castle()


## 피 뽑기 컷신 (C-314): 보는 동안 시계 멈춤 (_cutscene으로 셈). 숫자는 이미 끝났으니 건너뛰어도 그대로
func _play_drain(info: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	var cut := DrainScene.new()
	cut.setup(info)
	_cutscene = cut
	cut.finished.connect(func() -> void:
		if _cutscene == cut:
			_cutscene = null
		layer.queue_free())
	layer.add_child(cut)


func _prisoner_tip(action: String, p: Dictionary) -> String:
	var r: TerritoryRules = _t.rules
	match action:
		"interrogate":
			return "다음 밤 필드 정보 +%d (숨은 곳이 보임) · 저울 −%d" % [r.interrogation_intel if _t.castle.has_part("interrogation_room") else 1, r.scale_interrogate]
		"donate":
			return "피 +%d, 건강 −%d" % [r.prisoner_donate_blood, r.prisoner_donate_health] + ("\n이번에 뽑으면 죽어요" if int(p.health) <= r.prisoner_donate_health else "")
		"persuade":
			return "성공하면 영지민이 됨 (지금 확률 %d%%: 기본 %d%%, 통치 저울 엄격 +10%%p, 심문실 +%d%%, 교회 포로는 핏빛 예배당 +%d%%)" % [
				roundi(_t.castle.persuade_chance(p) * 100), roundi(r.persuade_base * 100), roundi(r.interrogation_persuade * 100), roundi(r.chapel_persuade * 100)]
		"keep":
			return "아무것도 안 함 (탈옥 확률이 줄어듦)"
		"sell":
			return "장날(상점이 있을 때)에 상인에게 팖"
		"execute":
			return "피 +%d, 저울 −%d, 신앙형 동료 충성 %d" % [r.execute_blood, r.scale_execute, r.faith_execute_loyalty]
	return ""


## 피의 서약 (thralls.md, C-022 꺼 둠): 서약의 밤 새벽, 구울 최대 3명 또는 혈족 1명
func _oath_view() -> void:
	var castle: CastleLogic = _t.castle
	_side_label("피의 서약", 20)
	_side_label("서약의 밤 새벽에 한 번: 구울(피 %d, 최대 %d명) 또는 혈족 1명(피 %d). 구울 %d/%d명" % [_t.rules.ghoul_cost, _t.rules.oath_ghoul_max,
		_t.rules.kin_cost, _t.book.ghouls.size(), castle.ghoul_cap()], 12)
	if _last_result != "":
		_side_label(_last_result, 13)
	_side_label("구울로 만들기", 16)
	var reason: String = castle.ghoul_block_reason()
	if reason != "":
		_side_label("못 함: " + reason, 12)
	for c in castle.ghoul_candidates(_oath_all):
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s (%s)" % [c.name, c.note]
		button.disabled = reason != "" or _day_done
		var kind: String = c.kind
		var id: int = c.id
		button.pressed.connect(func() -> void:
			_last_result = castle.make_ghoul(kind, id)
			_refresh())
		_side.add_child(button)
	var all := Button.new()
	all.text = "후보만 보기" if _oath_all else "직접 고르기 (영지민 전부)"
	all.pressed.connect(func() -> void:
		_oath_all = not _oath_all
		_refresh())
	_side.add_child(all)
	_side_label("혈족으로 만들기 (동료, %d/%d명)" % [_run.kin.size(), _t.stage], 16)
	for unit_id: String in _t.companions:
		if not Units.exists(unit_id):  # 혈족은 이름 있는 동료만 (무작위 감독 제외, C-099)
			continue
		var unit: UnitData = Units.of(unit_id)
		var why: String = _run.kin_block_reason(unit_id)
		var forced: bool = why.begins_with("충성") and _run.kin_block_reason(unit_id, true) == ""
		var button := Button.new()
		button.text = "%s (충성 %d)%s" % [unit.display_name, int(_t.companions[unit_id].get("loyalty", 50)),
			" — 억지로 (피 %d)" % _t.rules.kin_forced_cost if forced else (" (%s)" % why if why != "" else "")]
		button.tooltip_text = "전투 HP +20%%, 공격 +15%%, 흡혈. 영지 적성 한 단계 ↓. 다음 밤 영주 최대 HP −%d%%.\n다른 인간 동료 충성 −5 (신앙형 −15, 두려움형 +5)" % _t.rules.kin_hp_pct
		button.disabled = (why != "" and not forced) or _day_done
		button.pressed.connect(func() -> void:
			_last_result = _run.make_kin(unit_id, forced)
			_refresh())
		_side.add_child(button)
	_back_to_castle()


## 병원 사혈 정책 (residents.md 5장)
## 치료소 창 (C-069): 오늘 사혈 n/자리 · 내일 사혈 받을 사람 (혈액량 80↑) · 빈혈 치료 중. 사혈 정책은 병원에만
func _clinic_section(b: Dictionary) -> void:
	var r: TerritoryRules = _t.rules
	var staffed: bool = not _t.book.seated(b.uid).is_empty()
	var level: int = clampi(int(b.get("level", 1)), 1, r.checkup_slots.size())
	var slots: int = r.checkup_slots[level - 1]
	_side_label("사혈 치료 (하루 %d자리, 혈액량 %d↑ · 높은 순)" % [slots, r.checkup_threshold], 14)
	if not staffed:
		_side_label("약초사가 없어 문을 닫았습니다.", 13)
		return
	_side_label("오늘 사혈 %d/%d" % [mini(_t.checkups_today, _t.clinic_slots()), _t.clinic_slots()], 13)
	var ready: int = _t.book.people.filter(func(p: Dictionary) -> bool: return p.donate != "exclude" and int(p.blood_vol) >= r.checkup_threshold).size()
	_side_label("내일 사혈 받을 사람 %d명 (혈액량 %d↑)" % [ready, r.checkup_threshold], 13)
	var anemic: int = _t.book.people.filter(func(p: Dictionary) -> bool: return int(p.blood_vol) <= r.anemia_threshold).size()
	_side_label("빈혈 치료 중 %d명 (혈액량 회복 ×%s)" % [anemic, str(r.anemia_heal_mult).trim_suffix(".0")], 13)


func _donation_section() -> void:
	var book: ResidentBook = _t.book
	_side_label("사혈 치료 방침 (하루 %d자리, 혈액량 높은 영지민부터)" % _t.rules.donation_slots, 14)
	var row := HFlowContainer.new()
	for key: String in _t.rules.donation_policies:
		var button := Button.new()
		button.text = "%s (혈액량 %d↑)" % [{"light": "가볍게", "normal": "보통", "squeeze": "짜내기"}.get(key, key), int(_t.rules.donation_policies[key])]
		button.tooltip_text = {"squeeze": "짜내기: 뽑은 날 저울 −%d" % _t.rules.scale_squeeze_day, "light": "가볍게: %d일 이어지면 저울 +%d" % [_t.rules.scale_light_days, _t.rules.scale_light]}.get(key, "")
		button.disabled = book.policy == key or _day_done
		button.pressed.connect(func() -> void:
			book.policy = key
			_refresh())
		row.add_child(button)
	_side.add_child(row)
	var excluded: int = book.people.filter(func(p: Dictionary) -> bool: return p.donate == "exclude").size()
	var priority: int = book.people.filter(func(p: Dictionary) -> bool: return p.donate == "priority").size()
	_side_label("사혈 빼기 %d명 · 우선 %d명 (영지민 상태창에서 바꿈)" % [excluded, priority], 12)


## 알현 (audience.md): 새벽 소식 다음, 청원 0~2건
func _show_audience() -> void:
	var list: Array[Dictionary] = _t.castle.make_petitions()
	if list.is_empty():
		_report_box.visible = false
		return
	for child in _report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "알현 시간 · 청원 %d건" % list.size()
	head.add_theme_font_size_override("font_size", 22)
	_report_box.add_child(head)
	var entry: Dictionary = list[0]
	var data: Dictionary = _t.castle.petition_data(entry.petition)
	var p: Dictionary = _t.book.by_id(entry.resident)
	var who := Label.new()
	if not p.is_empty():
		who.text = "%s (%s · 기분 %d)" % [p.name, _t.book.table.races.get(p.race, p.race), _t.book.mood(p)]
	_report_box.add_child(who)
	var text := Label.new()
	text.text = "「%s」" % data.get("text", "")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_box.add_child(text)
	for choice: String in ["a", "b", "skip"]:
		var button := Button.new()
		button.name = "Petition_" + choice
		if choice == "skip":
			button.text = "세바스에게 맡긴다 (돌려보냄, 기분 −2)"
		else:
			button.text = "%s  (%s)" % [data.get(choice, ""), data.get(choice + "_tip", "")]
		button.pressed.connect(func() -> void:
			_prompt.text = _t.castle.answer_petition(0, choice)
			_show_audience()
			_refresh())
		_report_box.add_child(button)
	_report_box.visible = true


func _item_name(item_id: String) -> String:
	return TerritoryLogic.resource_name(item_id)  # 아이템 · 식량 · 마법 재료 (C-112)


## 선택 창 버튼 하나: 누르면 할 일을 하고 새로 그림 (밤이 끝났으면 잠김)
func _action_button(text: String, disabled: bool, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = disabled or _day_done
	button.pressed.connect(func() -> void:
		on_press.call()
		_refresh())
	_side.add_child(button)
	return button


## 예비 현장 창 (C-116): 「예비 현장 · 3번째」 · 비용 줄마다 창고 / 비용 (모자란 줄은 빨강) · 「먼저 ▲」
func _blueprint_section(b: Dictionary) -> void:
	var rank: int = _t.pending_rank(b)
	_side_label("예비 현장 · %d번째 — 창고에 비용이 다 모이면 놓은 순서대로 한꺼번에 내고, 건축공이 와서 지어요" % rank, 13)
	var got: Dictionary = _t.bound(b)  # 옛 저장에서 이미 묶인 몫
	var need: Dictionary = b.get("need", {})
	var box := VBoxContainer.new()
	box.name = "BlueprintCost"
	box.add_theme_constant_override("separation", 0)
	for key: String in b.get("cost", {}):
		var label := Label.new()
		label.name = "Need_" + key
		var have: int = int(got.get(key, 0)) + (maxi(_t.available(key), 0) if need.has(key) else 0)
		label.text = "%s %d / %d" % [TerritoryLogic.resource_name(key), have, int(b.cost[key])]
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", CozyTheme.ROSE if need.has(key) and have < int(b.cost[key]) else CozyTheme.LEAF)
		box.add_child(label)
	_side.add_child(box)
	var first := Button.new()
	first.name = "BlueprintFirst"
	first.text = "먼저 ▲"
	first.tooltip_text = "이 현장이 창고의 재료를 가장 먼저 씀"
	first.disabled = rank <= 1
	first.pressed.connect(func() -> void:
		_t.blueprint_first(int(b.uid))
		_refresh())
	_side.add_child(first)


func _side_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(300, 0)
	label.add_theme_font_size_override("font_size", font_size)
	_side.add_child(label)


func _build_ui() -> void:
	_prefs.load(PREFS_PATH)
	var background := ColorRect.new()
	background.color = Color(0.04, 0.05, 0.06)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	# 지도: 창 전체 (C-006)
	_grid = GridView.new()
	_grid.scene = self
	_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_grid)
	_cellar = CellarView.new()  # 지하실 지도 (C-154): 영지 지도와 같은 자리, 들어갈 때만 보임
	_cellar.name = "CellarView"
	_cellar.setup(_t.research, _t.castle)
	_cellar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cellar.visible = false
	_cellar.object_pressed.connect(_on_cellar_object)
	add_child(_cellar)
	_people = PeopleLayer.new()
	_people.scene = self
	_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grid.add_child(_people)
	# 그 위에 떠 있는 UI 층 (빈 곳은 IGNORE라 클릭이 지도로)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_ui_root = Control.new()
	_ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_ui_root)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	_ui_root.add_child(margin)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)
	# 위: ① 영지민 패널 · ② 자원 바 · ③ 날짜·시간 · ⑤ 성 문장 (screens.md ⑧-1)
	_hud = TerritoryHud.new(self)
	_hud.build_top(root)
	# 가운데: 왼쪽 ⑧ 할 일 · ⑨ 경고 | (지도가 보이는 빈 곳) | 오른쪽 ⑦ 선택 창
	var middle := HBoxContainer.new()
	_middle = middle
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 8)
	root.add_child(middle)
	# 왼쪽 줄은 길어져도 아래 도구 바를 밀지 않게 잘라 냄 (넘치면 아래가 가려짐, 휠은 지도로)
	var left_clip := ScrollContainer.new()
	left_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_clip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_clip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	left_clip.custom_minimum_size = Vector2(320, 0)
	left_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(left_clip)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.custom_minimum_size = Vector2(320, 0)
	left.add_theme_constant_override("separation", 6)
	left_clip.add_child(left)
	_todo_panel = overlay_panel()
	_todo_panel.name = "TodoPanel"
	_todo_panel.add_theme_stylebox_override("panel", CozyTheme.window(8.0))  # 밝은 종이 상자 (C-211)
	_todo_panel.size_flags_horizontal = Control.SIZE_SHRINK_END  # 오른쪽 위 시계 아래 (2026-12-08, 예전 계획 탭)
	var todo_inner := VBoxContainer.new()
	todo_inner.custom_minimum_size = Vector2(TerritoryHud.SIDE_INNER, 0)  # 위 시계 상자와 같은 너비
	_todo_panel.add_child(todo_inner)
	_todo_toggle = Button.new()
	_todo_toggle.flat = true
	_todo_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_todo_toggle.focus_mode = Control.FOCUS_NONE
	_todo_toggle.add_theme_font_size_override("font_size", 14)
	CozyTheme.ink_button(_todo_toggle)
	_todo_toggle.tooltip_text = "누르면 접기 · 펼치기"
	_todo_toggle.pressed.connect(func() -> void:
		_set_pref("todo_open", not _pref("todo_open", true))
		_refresh_todos())
	var todo_head := HBoxContainer.new()
	var head_panel := PanelContainer.new()  # 머리 띠: 분홍 (C-211). 머리를 누르면 상자가 머리 한 줄로 접힘
	head_panel.name = "TodoHead"
	var head_style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PINK, CozyTheme.edge(CozyTheme.PINK), 2.0)
	head_style.content_margin_left = 8
	head_panel.add_theme_stylebox_override("panel", head_style)
	head_panel.add_child(todo_head)
	todo_inner.add_child(head_panel)
	todo_head.add_theme_constant_override("separation", 6)
	todo_head.add_child(CozyTheme.mark_rect("heart", CozyTheme.ROSE))
	todo_head.add_child(_todo_toggle)
	var badge := PanelContainer.new()  # 「감찰 D-2」 「✦ 3」 (C-208)
	badge.name = "TodoBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PAPER, CozyTheme.ROSE, 1.0)
	badge_style.content_margin_left = 7
	badge_style.content_margin_right = 7
	badge.add_theme_stylebox_override("panel", badge_style)
	_todo_badge = Label.new()
	_todo_badge.add_theme_font_size_override("font_size", 12)
	_todo_badge.add_theme_color_override("font_color", CozyTheme.ROSE)
	badge.add_child(_todo_badge)
	todo_head.add_child(badge)
	var head_gap := Control.new()
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	todo_head.add_child(head_gap)
	_journal_button = Button.new()  # 일지 창 (C-141): 새 서브가 생기면 점
	_journal_button.name = "JournalButton"
	_journal_button.text = "일지"
	_journal_button.flat = true
	_journal_button.focus_mode = Control.FOCUS_NONE
	_journal_button.tooltip_text = "일지 (J) — 메인 · 서브 퀘스트"
	_journal_button.add_theme_font_size_override("font_size", 12)
	CozyTheme.ink_button(_journal_button)
	_journal_button.pressed.connect(open_journal)
	todo_head.add_child(_journal_button)
	_todo_box = VBoxContainer.new()
	_todo_box.add_theme_constant_override("separation", 3)
	todo_inner.add_child(_todo_box)
	_warn_box = VBoxContainer.new()
	_warn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn_box.add_theme_constant_override("separation", 3)
	_warn_box.visible = false  # 경고 묶음은 화면에 안 보임 (2026-12-08: 「지금 가장 급한 일」 한 줄로), 바로 가기 계산용으로만 둠
	left.add_child(_warn_box)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(gap)
	# 오른쪽 줄: 할 일 (위) · 선택 창 (아래)
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 6)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	middle.add_child(right)
	right.add_child(_todo_panel)
	_select_panel = overlay_panel()
	_style_select_panel()
	_select_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_select_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_select_panel.visible = false
	right.add_child(_select_panel)
	_picker = SeatPicker.new(self)
	add_child(_picker)
	var select_inner := VBoxContainer.new()
	_select_panel.add_child(select_inner)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.tooltip_text = "닫기 (Esc · 빈 땅 클릭)"
	close.pressed.connect(_close_selection)
	select_inner.add_child(close)
	_select_close = close
	_select_scroll = ScrollContainer.new()
	_select_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_select_scroll.custom_minimum_size = Vector2(340, 0)
	select_inner.add_child(_select_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	_select_scroll.add_child(_side)
	_select_foot = HBoxContainer.new()  # 건물 창 맨 아래 고정: 이동 · 업그레이드 · 철거 (C-181, 스크롤 밖)
	_select_foot.name = "SelectFoot"
	_select_foot.add_theme_constant_override("separation", 6)
	_select_foot.visible = false
	select_inner.add_child(_select_foot)
	# 아래: 안내 한 줄 (몇 초 뒤 사라짐) · ④ 사건 기록 · ⑥ 도구 바
	_prompt_panel = overlay_panel()
	_prompt_panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.WOOD, 6.0))
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_prompt_panel)  # 줄 배치 밖: 도구 바 바로 위에 떠 있음 (생겼다 사라져도 배치가 안 흔들리게)
	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", CozyTheme.INK)
	_prompt_panel.add_child(_prompt)
	_unlock_bubble = overlay_panel()  # 열림 사슬 세바스 한 줄 (C-148): 쌓기 줄에 올라감
	_unlock_bubble.name = "UnlockBubble"
	_unlock_bubble.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 6.0))
	_unlock_bubble.visible = false
	_unlock_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(_unlock_bubble)
	var bubble_text := Label.new()
	bubble_text.add_theme_font_size_override("font_size", 12)
	bubble_text.add_theme_color_override("font_color", CozyTheme.INK)
	_unlock_bubble.add_child(bubble_text)
	dock_extras.append(_unlock_bubble)
	_bar = _hud.build_bottom(root)
	# C-028: 왼쪽 위 대분류 탭 + 패널 하나 (할 일 칸 · 경고 · 영지민 패널 · 도구 바를 탭 안으로), 아래 도구 바 · 영주 집 문장은 숨김
	_tabs = TerritoryTabs.new(self, _hud)
	_tabs.build(left)
	_bar.get_parent().get_parent().visible = false
	_hud.crest.visible = false
	_tabs.build_urgent(_ui_root)
	_tabs.build_dock(_ui_root)  # 아래 가운데: 둥근 아이콘 줄 + 건설 카드 창 (2026-12-08)
	_lord_menu = LordMenu.new(self)  # 왼쪽 위 「영주」 탭 (C-092 · C-218)
	_ui_root.add_child(_lord_menu)
	_tabs.refresh()
	var guide_layer := CanvasLayer.new()
	guide_layer.layer = 10
	add_child(guide_layer)
	_guide = TerritoryGuide.new()
	guide_layer.add_child(_guide)
	_guide.setup(self)
	# 가운데 큰 창: 보고 · 포탈
	_report_panel = PanelContainer.new()  # 보고 · 사건 · 면접 · 결산 창: 밝은 종이 (C-217)
	_report_panel.theme = CozyTheme.theme()
	_report_panel.add_theme_stylebox_override("panel", CozyTheme.window(12.0))
	_report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_report_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_report_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_report_panel.visible = false
	_report_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 보고 창 배경은 클릭이 지나감 (해 질 녘 포탈도 눌리게), 버튼만 받음
	_ui_root.add_child(_report_panel)
	_report_box = VBoxContainer.new()
	_report_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_report_box.custom_minimum_size = Vector2(520, 0)
	_report_box.visible = false
	_report_panel.add_child(_report_box)
	_portal_box = PanelContainer.new()
	_portal_box.theme = CozyTheme.theme()  # 넘친 물건 · 동료 고르기 창도 밝은 종이 (C-216)
	_portal_box.add_theme_stylebox_override("panel", CozyTheme.window(18.0))
	_portal_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_portal_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_portal_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_portal_box.custom_minimum_size = Vector2(400, 0)
	_portal_box.z_index = 20
	_portal_box.visible = false
	_sun_edge = Control.new()  # 햇빛 받는 동안 화면 가장자리 노랑 (C-017)
	_sun_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sun_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sun_edge.draw.connect(_draw_sun_edge)
	_ui_root.add_child(_sun_edge)
	_ui_root.add_child(_portal_box)
	_witch = WitchPanel.new(_run)
	_witch.logged.connect(func(text: String) -> void:
		if text != "":
			_log(text)
			_hud.refresh())
	_ui_root.add_child(_witch)
	_manager = ResidentManager.new(self)  # 영지민 관리창 (C-107): 가운데 큰 창
	_ui_root.add_child(_manager)
	# 건물 툴팁 (C-011): 맨 위, 마우스를 막지 않음
	_tip = overlay_panel(0.94)
	_tip.theme = CozyTheme.theme()  # 밝은 종이 (C-217): 글 속 색은 ink_bbcode가 바꿈
	_tip.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.WOOD, 8.0))
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = 30
	_tip.visible = false
	_tip_label = RichTextLabel.new()
	_tip_label.bbcode_enabled = true
	_tip_label.fit_content = true
	_tip_label.scroll_active = false
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.custom_minimum_size = Vector2(320, 0)
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_label.add_theme_font_size_override("normal_font_size", 12)
	_tip_label.add_theme_font_size_override("bold_font_size", 14)
	_tip.add_child(_tip_label)
	_ui_root.add_child(_tip)
	_set_mode(Mode.SELECT)


## 지도 위에 떠 있는 창 (C-006 2장): 반투명 검정 + 얇은 테두리, 클릭이 지도로 안 새게
static func overlay_panel(alpha: float = 0.75) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MoonTheme.float_panel(maxf(alpha, 0.88)))  # 달밤의 성채 (C-180)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	return panel


## 접힌 창 기억 (user://territory_ui.cfg)
func _pref(key: String, default: bool) -> bool:
	return bool(_prefs.get_value("ui", key, default))


func _set_pref(key: String, value: bool) -> void:
	_prefs.set_value("ui", key, value)
	_prefs.save(PREFS_PATH)


# ── 영주 걷기 · 낮 햇빛 · 영지 사건 전투 (C-017) ─────────
## 웹으로 치면: 매 프레임(_process) 키 상태를 읽어 "다음 칸" 하나를 정하고, 그 칸까지는 CSS transition처럼 그림만 보간.

var _lord_from: Vector2i = Vector2i.ZERO
var _lord_step_now: float = 0.18
var _lord_goal_kind: String = ""
var _sun_warned: bool = false


func _ui_blocking() -> bool:
	return _modal_up() or _report_box.visible or _witch.visible or _game_over


func _walk_lord(delta: float) -> void:
	if _lord_dir != Vector2i.ZERO:
		_lord_t += delta / maxf(_lord_step_now, 0.01)
		var from: Vector2 = Vector2(_lord_from) + Vector2(0.5, 0.5)
		var to: Vector2 = from + Vector2(_lord_dir)
		if _lord_t < 1.0:
			_lord_draw = from.lerp(to, _lord_t)
			return
		_lord_draw = to
		_t.lord_cell = _lord_from + _lord_dir
		_lord_dir = Vector2i.ZERO
		_on_lord_step()
		if _ui_blocking():
			return
	if _ui_blocking():
		return
	var key := Vector2i(int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left")),
		int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up")))
	var next: Vector2i = Vector2i(-1, -1)
	var here: Vector2i = _t.lord_at()
	if key != Vector2i.ZERO:
		_lord_path.clear()
		_lord_goal_kind = ""
		var lw: Callable = _t.logistics.lord_walkable
		for d: Vector2i in [key, Vector2i(key.x, 0), Vector2i(0, key.y)]:  # 대각선이 막히면 한 축으로 미끄러짐
			if d != Vector2i.ZERO and lw.call(here + d) and (d.x == 0 or d.y == 0 or (lw.call(here + Vector2i(d.x, 0)) and lw.call(here + Vector2i(0, d.y)))):
				next = here + d
				break
		if next.x < 0 and _t.is_swamp_cell(here + key) and not _t.swamp_open():
			_prompt.text = "짙은 보라 안개 — 아직 길이 보이지 않는다. (%d일부터)" % _t.rules.witch_open_day
	elif not _lord_path.is_empty():
		next = _lord_path.pop_front()
		if not _t.logistics.lord_walkable(next):  # 길이 막혔으면 (건물을 지었으면) 다시 찾기
			var goal: Vector2i = _lord_path.back() if not _lord_path.is_empty() else next
			_lord_path = _t.logistics.path_for_lord(here, goal)
			next = _lord_path.pop_front() if not _lord_path.is_empty() else Vector2i(-1, -1)
	if next.x < 0:
		return
	_lord_from = here
	_lord_dir = next - here
	_lord_t = 0.0
	# 진흙 (C-018): 이 걸음은 1.5배 느림
	_lord_step_now = _lord_step_seconds * (Logistics.MUD_SLOW if _t.map.tile(next) == "U" or _t.map.tile(here) == "U" else 1.0)
	_look_free = false  # 움직이면 카메라가 다시 영주를 따라감


## 땅 오른쪽 클릭: 그 자리로 걸어감. 성을 누르면 갈림길, 포탈을 누르면 포탈 앞, 사건 자리를 누르면 그 자리
func _lord_walk_to(cell: Vector2i) -> void:
	var goal: Vector2i = cell
	_lord_goal_kind = ""
	if _t.map.castle_rect().has_point(cell):
		goal = _t.logistics.door(Logistics.CASTLE)
		_lord_goal_kind = "castle"
	elif _t.map.portal_rect().has_point(cell):
		goal = _t.logistics.portal_door()
		_lord_goal_kind = "portal"
	elif _t.map.witch_rect().has_point(cell) or cell == _t.map.witch_door():  # 마녀의 집 → 문 앞 (C-018)
		goal = _t.map.witch_door()
		_lord_goal_kind = "witch"
	var start: Vector2i = _t.lord_cell if _lord_dir == Vector2i.ZERO else _lord_from + _lord_dir  # 걷는 중이면 가던 칸에 닿은 뒤
	if start == goal:
		_on_lord_arrived()
		return
	_lord_path = _t.logistics.path_for_lord(start, goal)
	if _lord_path.is_empty():
		_prompt.text = "짙은 보라 안개 — 아직 길이 보이지 않는다. (%d일부터)" % _t.rules.witch_open_day if _t.map.in_swamp(Vector2(goal)) and not _t.swamp_open() else "영주님이 갈 수 없는 곳입니다."
		_lord_goal_kind = ""
	_look_free = false


## 한 칸 닿음: 사건 자리면 전투 준비, 길 끝이면 도착
func _on_lord_step() -> void:
	var event_cell: Vector2i = _t.battle_event_cell()
	if event_cell.x >= 0 and not _day_done and absi(_t.lord_cell.x - event_cell.x) <= 1 and absi(_t.lord_cell.y - event_cell.y) <= 1:
		_lord_path.clear()
		_lord_goal_kind = ""
		_show_battle_picker()
		return
	if _lord_path.is_empty():
		_on_lord_arrived()


func _on_lord_arrived() -> void:
	var kind: String = _lord_goal_kind
	_lord_goal_kind = ""
	if kind == "" and _t.lord_cell == _t.logistics.door(Logistics.CASTLE):
		kind = "castle"
	elif kind == "" and _t.lord_cell == _t.logistics.portal_door():
		kind = "portal"
	elif kind == "" and _t.lord_cell == _t.map.witch_door():
		kind = "witch"
	match kind:
		"castle":
			_select_castle()
		"portal":
			_show_portal()
		"witch":
			if _t.near_witch(_t.lord_cell):
				_open_witch()


## 마녀의 집 문 앞 (C-018): 마녀 창 (떠 있는 동안 시계 멈춤)
func _open_witch() -> void:
	_lord_path.clear()
	_hud.close_popup()
	_witch.open()


## 마녀의 집 툴팁 (C-011 규칙: 왼쪽 클릭·마우스는 정보만, 창은 영주가 걸어가서)
func _witch_tip() -> String:
	var w: WitchLogic = _run.witch
	var lines: PackedStringArray = ["마녀의 집 (보라 늪)", "늙은 마녀 · 친분 %d (%s)" % [w.friendship, w.tier_name()], "상점 (매일 06:00에 바뀜) · 의뢰 · 이야기"]
	if not w.quest.is_empty():
		lines.append(_run.witch_quest_text())
	if not _t.swamp_open():
		lines.append("아직 짙은 안개 (%d일부터)" % _t.rules.witch_open_day)
	else:
		lines.append("영주가 걸어가 문 앞에 닿으면 들어감 (오른쪽 클릭: 그리로 걷기 · 옆에서 E)")
	lines.append("늪 안은 그늘 (낮에도 햇빛 피해 없음)")
	return "\n".join(lines)


## 카메라: 다른 데를 보는 중이 아니면 영주를 화면 가운데로 부드럽게
func _follow_lord(delta: float) -> void:
	if _look_free or _grid == null or _grid.size == Vector2.ZERO:
		return
	var target: Vector2 = _grid.size / 2.0 - MapGrid.to_screen(_lord_draw, _grid.zoom_px)
	if _grid.origin.distance_to(target) < 0.5:
		return
	_grid.set_origin(_grid.origin.lerp(target, minf(delta * 8.0, 1.0)))


## 낮 햇빛: 게임 시계가 흐른 만큼 (시계가 멈추면 피해도 멈춤). 그늘 밖이면 연기 + 화면 가장자리 노랑
func _sun_check() -> void:
	var burning: bool = not _day_done and not _t.in_shade(_lord_draw)
	if burning != _lord_burning:
		_lord_burning = burning
		if _sun_edge != null:
			_sun_edge.queue_redraw()
		if burning:
			_log("햇빛이 영주님의 살갗을 태웁니다. (그늘 밖: %d분마다 HP −%d%%)" % [_t.rules.lord_sun_every, _t.rules.lord_sun_pct])
	if _t.minute <= _sun_minute:
		_sun_minute = _t.minute
		return
	var passed: int = _t.minute - _sun_minute
	_sun_minute = _t.minute
	if _day_done:
		return
	var hits: int = _t.sun_step(passed, _lord_draw)
	if hits <= 0:
		return
	var alive: bool = _run.apply_sun_damage(hits, _t.rules.lord_sun_pct)
	_hud.refresh()
	if not alive:
		_lord_burned()
		return
	var ratio: float = _run.lord_hp_ratio()
	if ratio < _t.rules.lord_sun_warn_ratio and not _sun_warned:
		_sun_warned = true
		_log("⚠ 영주님 HP %d%%! 그늘로 (화살표 쪽 · 영주 집 둘레 %d칸 · 검은 장막탑)" % [roundi(ratio * 100), roundi(_t.rules.castle_shade_radius)])
	elif ratio >= _t.rules.lord_sun_warn_ratio:
		_sun_warned = false


## 햇빛에 영주 사망 = 게임 오버 → 마지막 저장으로
func _lord_burned() -> void:
	_game_over = true
	_lord_path.clear()
	var box: VBoxContainer = _open_modal("영주님이 햇빛에 재가 되었습니다.\n세바스가 빗자루를 가지러 갔습니다.")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var again := Button.new()
	again.text = "마지막 저장으로"
	again.pressed.connect(func() -> void:
		if GameState.load_run():
			get_tree().change_scene_to_file(GameState.run_scene()))
	row.add_child(again)


## 가운데 창 (포탈 창과 같은 틀, 떠 있는 동안 시계 멈춤): 제목 + 내용 상자
func _open_modal(text: String) -> VBoxContainer:
	_hud.close_popup()
	_modal_kind = "modal"
	for child in _portal_box.get_children():
		_portal_box.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_portal_box.add_child(box)
	var title := Label.new()
	title.text = text
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)
	_portal_box.visible = true
	return box


## 「넘친 물건」 창 (C-059 1장): 자원마다 지금 / 상한 / 들어오려는 양 / 넘친 양 + 버리기 (− 버튼 · 숫자).
## 들어오는 것은 자동으로 버리지 않음. 모두 상한 안이면 「확인」이 켜지고, 누르면 닫히고 시계가 다시 흐름. Esc로는 안 닫힘
func _show_overflow() -> void:
	var lg: Logistics = _t.logistics
	var box: VBoxContainer = _open_modal("넘친 물건: 창고가 가득 찼습니다")
	_modal_kind = "overflow"
	var hint := Label.new()
	hint.text = "상한을 넘은 만큼 버려야 들어옵니다 (창고에 있던 것이든 들어오려는 것이든). 창고를 더 지으면 상한이 늘어요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(440, 0)
	hint.add_theme_font_size_override("font_size", 12)
	box.add_child(hint)
	for row: Dictionary in lg.overflow_rows():
		var res: String = String(row.res)
		var line := HBoxContainer.new()
		line.name = "Overflow_" + res
		line.add_theme_constant_override("separation", 6)
		box.add_child(line)
		var info := Label.new()
		info.text = "%s  지금 %d / 상한 %d · 들어오려는 양 %d · 넘침 %d" % [TerritoryLogic.resource_name(res), int(row.now), int(row.cap), int(row.incoming), int(row.over)]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 13)
		line.add_child(info)
		var minus := Button.new()
		minus.name = "Minus"
		minus.text = "−"
		minus.tooltip_text = "1개 버리기"
		minus.focus_mode = Control.FOCUS_NONE
		minus.pressed.connect(func() -> void:
			lg.discard(res, 1)
			_show_overflow())
		line.add_child(minus)
		var amount := SpinBox.new()
		amount.name = "Amount"
		amount.min_value = 1
		amount.max_value = maxi(lg.stock(res), 1)
		amount.value = int(row.over)
		amount.custom_minimum_size = Vector2(80, 0)
		line.add_child(amount)
		var drop := Button.new()
		drop.name = "Discard"
		drop.text = "버리기"
		drop.focus_mode = Control.FOCUS_NONE
		drop.pressed.connect(func() -> void:  # 「버리기」는 확인 창 (C-071 ⑦), 「−」 1개는 바로
			var n: int = int(amount.value)
			ConfirmBox.ask("%s %d%s 버리시겠습니까?" % [TerritoryLogic.resource_name(res), n, ConfirmBox.obj(str(n))], ["버린 것은 돌아오지 않습니다"], func() -> void:
				lg.discard(res, n)
				_show_overflow()))
		line.add_child(drop)
	if _t.shop.built():  # 상점이 있으면 넘친 자원을 팔 수 있음 (C-086 4장)
		var sell := Button.new()
		sell.name = "OverflowShop"
		sell.text = "상점에 팔기"
		sell.focus_mode = Control.FOCUS_NONE
		sell.disabled = not _t.shop.is_open()
		sell.tooltip_text = "상점 문이 닫혔습니다 (06:00~22:00)" if sell.disabled else "상점 화면이 팔기 탭으로 열립니다"
		sell.pressed.connect(func() -> void: open_shop("sell"))
		box.add_child(sell)
	var ok := Button.new()
	ok.name = "OverflowOk"
	ok.text = "확인"
	ok.disabled = lg.overflowing()
	ok.tooltip_text = "모든 자원이 상한 안에 들어와야 누를 수 있어요" if ok.disabled else ""
	ok.pressed.connect(func() -> void:
		if lg.overflowing():
			return
		lg.incoming.clear()
		_portal_box.visible = false
		_modal_kind = ""
		_refresh())
	box.add_child(ok)


## 사건 자리에 닿음: 데려갈 동료 고르기 (영주 + 최대 4명). 낮엔 혈족 못 나옴, 부상이면 못 나옴
func _show_battle_picker() -> void:
	var e: Dictionary = _t.battle_event
	var foes: PackedStringArray = []
	for id: String in e.enemies:
		var data: UnitData = load("res://data/enemies/%s.tres" % id)
		foes.append(data.display_name if data != null else id)
	var box: VBoxContainer = _open_modal("⚔ %s" % e.text)
	var info := Label.new()
	info.text = "적: %s (Lv %d) · 영주 HP %d%% (이어짐) · 기한 %s" % [", ".join(foes), int(e.level), roundi(_run.lord_hp_ratio() * 100), _t._clock(int(e.deadline))]
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", CozyTheme.INK2)
	box.add_child(info)
	var hint := Label.new()
	hint.text = "데려갈 동료 (최대 %d명, 전투 피로 +%d)" % [_t.rules.battle_party_max, _t.rules.fatigue_battle]
	box.add_child(hint)
	var picked: Array[String] = []
	var checks: Array[CheckBox] = []
	for choice: Dictionary in _run.territory_battle_choices(not _day_done):
		var check := CheckBox.new()
		var reason: String = String(choice.reason)
		check.text = String(choice.name) + ("  (%s)" % reason if reason != "" else "")
		check.disabled = reason != ""
		check.set_meta("id", String(choice.id))
		checks.append(check)
		box.add_child(check)
	var limit := func() -> void:
		var on: int = checks.filter(func(c: CheckBox) -> bool: return c.button_pressed).size()
		for c in checks:
			if not c.button_pressed and not c.text.ends_with(")"):
				c.disabled = on >= _t.rules.battle_party_max
	for c in checks:
		c.toggled.connect(func(_on: bool) -> void: limit.call())
	# 처음엔 나올 수 있는 동료를 앞에서부터 채워 둠
	for c in checks:
		if not c.disabled and picked.size() < _t.rules.battle_party_max:
			c.button_pressed = true
			picked.append(String(c.get_meta("id")))
	limit.call()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var go := Button.new()
	go.text = "싸운다 ⚔"
	go.pressed.connect(func() -> void:
		var ids: Array = []
		for c in checks:
			if c.button_pressed:
				ids.append(String(c.get_meta("id")))
		_start_territory_battle(ids))
	row.add_child(go)
	var back := Button.new()
	back.text = "나중에"
	back.pressed.connect(func() -> void: _portal_box.visible = false)
	row.add_child(back)


## 전투 화면으로 (낮 시계는 이 화면이 없는 동안 멈춤 — _t.minute 그대로)
func _start_territory_battle(party_ids: Array) -> void:
	_portal_box.visible = false
	GameState.field_encounter = _run.make_territory_encounter(party_ids)
	GameState.territory_battle = true
	get_tree().change_scene_to_file(GameState.BATTLE_SCENE)


## 화면 가장자리 노랑 (햇빛 받는 중)
func _draw_sun_edge() -> void:
	if not _lord_burning:
		return
	var s: Vector2 = _sun_edge.size
	var a: float = 0.22 + 0.08 * sin(Time.get_ticks_msec() / 300.0)
	for i in 6:
		var w: float = 6.0 + i * 6.0
		var c := Color(1.0, 0.8, 0.2, a * (1.0 - i / 6.0) * 0.5)
		_sun_edge.draw_rect(Rect2(Vector2.ZERO, Vector2(s.x, w)), c)
		_sun_edge.draw_rect(Rect2(Vector2(0, s.y - w), Vector2(s.x, w)), c)
		_sun_edge.draw_rect(Rect2(Vector2.ZERO, Vector2(w, s.y)), c)
		_sun_edge.draw_rect(Rect2(Vector2(s.x - w, 0), Vector2(w, s.y)), c)


## 분지 지도 (창 전체 C-006, 네모 칸 3/4 시점 C-008): 땅 → 바닥 표시 → 솟는 것(나무·바위·건물·성)을 아래 줄일수록 나중에.
## 카메라 = 확대(zoom_px: 칸 한 변) + 이동(origin: 칸 (0, 0) 왼쪽 위의 화면 자리).
## 칸 ↔ 화면은 cell_to_screen / screen_to_cell 두 함수만 (MapGrid 공식).
## 가려진 뒤쪽: 커서 아래 바닥 칸이 먼저 골라지고, 그 칸을 덮은 앞 그림은 반투명 (C-008 2장)
class GridView extends Control:
	## 확대 단계: 16×16 타일의 1 · 2 · 3 · 4배 (C-073, 정수 배율만). 처음 · Home은 영주 가운데 2배 (C-178: 건물 칸 2배라 3배면 화면이 꽉 참)
	const ZOOMS: Array[float] = [16.0, 32.0, 48.0, 64.0]
	const START_ZOOM: float = 32.0
	## 이보다 작게 보면 칸 그림 대신 지도 한 장 그림 (65,536칸을 하나씩 안 그림)
	const OVERVIEW_BELOW: float = 12.0
	## 땅 색 (멀리 볼 때)
	const OVERVIEW_COLORS: Dictionary = {".": Color(0.22, 0.52, 0.26), "F": Color(0.09, 0.3, 0.2), "R": Color(0.46, 0.43, 0.54), "W": Color(0.2, 0.36, 0.7),
		"=": Color(0.6, 0.45, 0.25), "#": Color(0.05, 0.05, 0.08), "L": Color(0.42, 0.42, 0.46), "N": Color(0.04, 0.09, 0.08), "C": Color(0.55, 0.22, 0.62), "P": Color(0.8, 0.55, 1.0), "H": Color(0.5, 0.85, 0.3),
		"M": Color(0.85, 0.3, 0.6), "I": Color(0.35, 0.6, 1.0),
		"V": Color(0.36, 0.16, 0.43), "U": Color(0.5, 0.3, 0.55), "K": Color(0.55, 0.4, 0.3), "D": Color(0.8, 0.78, 0.85), "T": Color(0.45, 0.95, 0.4), "J": Color(0.3, 1.0, 0.35)}
	## 보라 늪 색 (C-018, B안 팔레트 안에서 보라만 튀게: #5b2a6e 계열 + 형광 초록)
	const SWAMP_WATER := Color(0.42, 0.2, 0.52)
	const SWAMP_MUD := Color(0.2, 0.13, 0.18)

	## 늪 칸 하나 (지도 칸 그림 단계: 도형). 마녀의 집 칸은 진흙만 (집은 사람 층이 그림)
	## 성벽 · 성문 한 칸 (도형, 옛 성벽 지도): 회색 돌 + 줄눈. 성문은 나무 문짝, 해 질 녘엔 문틈이 보라빛 (밤 사냥 출발)
	func _wall_tile(gate: bool, rect: Rect2) -> void:
		var s: float = rect.size.x
		if gate:
			draw_rect(rect, Color(0.32, 0.22, 0.14))
			for k in 4:
				var x: float = rect.position.x + s * (0.12 + 0.25 * k)
				draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0.2, 0.13, 0.08), maxf(s * 0.05, 1.0))
			draw_rect(Rect2(rect.position + Vector2(0, s * 0.35), Vector2(s, s * 0.1)), Color(0.15, 0.15, 0.17))
			if scene.gate_lit():
				draw_rect(rect.grow(-s * 0.1), Color(0.7, 0.45, 1.0, 0.35 + 0.25 * sin(Time.get_ticks_msec() / 250.0)))
			return
		draw_rect(rect, Color(0.42, 0.42, 0.46))
		var line := Color(0.28, 0.28, 0.32)
		var w: float = maxf(s * 0.05, 1.0)
		draw_line(Vector2(rect.position.x, rect.position.y + s * 0.5), Vector2(rect.end.x, rect.position.y + s * 0.5), line, w)
		draw_line(Vector2(rect.position.x + s * 0.5, rect.position.y), Vector2(rect.position.x + s * 0.5, rect.position.y + s * 0.5), line, w)
		draw_line(Vector2(rect.position.x + s * 0.25, rect.position.y + s * 0.5), Vector2(rect.position.x + s * 0.25, rect.end.y), line, w)
		draw_line(Vector2(rect.position.x + s * 0.75, rect.position.y + s * 0.5), Vector2(rect.position.x + s * 0.75, rect.end.y), line, w)
		draw_rect(rect, Color(0.22, 0.22, 0.25), false, w)

	func _swamp_tile(ch: String, cell: Vector2i, rect: Rect2) -> void:
		var shade: float = 0.92 + 0.08 * float((cell.x * 7 + cell.y * 13) % 5) / 4.0
		var mud: Color = SWAMP_MUD * shade
		mud.a = 1.0
		match ch:
			"V":
				var water: Color = SWAMP_WATER * shade
				water.a = 1.0
				draw_rect(rect, water)
				draw_line(rect.position + rect.size * Vector2(0.15, 0.35 + 0.3 * ((cell.x + cell.y) % 2)), rect.position + rect.size * Vector2(0.55, 0.35 + 0.3 * ((cell.x + cell.y) % 2)), Color(0.7, 0.5, 0.85, 0.6), maxf(1.0, rect.size.x / 16.0))
			"K":
				draw_rect(rect, mud)
				var plank := Color(0.45, 0.32, 0.22)
				for i in 3:
					var y: float = rect.position.y + rect.size.y * (0.18 + i * 0.3)
					draw_rect(Rect2(rect.position.x + rect.size.x * 0.08, y, rect.size.x * 0.84, rect.size.y * 0.22), plank)
			"D":
				draw_rect(rect, mud)
				var foot: Vector2 = rect.position + rect.size * Vector2(0.5, 0.95)
				var w: float = maxf(1.5, rect.size.x / 8.0)
				var bone := Color(0.85, 0.83, 0.88)
				draw_line(foot, foot - Vector2(0, rect.size.y * 0.9), bone, w)
				draw_line(foot - Vector2(0, rect.size.y * 0.55), foot + Vector2(rect.size.x * 0.3, -rect.size.y * 0.85), bone, w * 0.7)
				draw_line(foot - Vector2(0, rect.size.y * 0.4), foot + Vector2(-rect.size.x * 0.3, -rect.size.y * 0.7), bone, w * 0.7)
				draw_line(foot + Vector2(rect.size.x * 0.2, -rect.size.y * 0.75), foot + Vector2(rect.size.x * 0.2, -rect.size.y * 0.45), Color(0.4, 0.6, 0.35, 0.8), w * 0.5)  # 이끼 줄
			"T":
				draw_rect(rect, mud)
				for i in 3:
					var at: Vector2 = rect.position + rect.size * Vector2(0.25 + i * 0.25, 0.7 - (i % 2) * 0.2)
					draw_line(at, at + Vector2(0, rect.size.y * 0.15), Color(0.85, 0.85, 0.75), maxf(1.0, rect.size.x / 16.0))
					draw_circle(at, rect.size.x * 0.12, Color(0.6, 0.25, 0.75) if i != 1 else Color(0.45, 0.95, 0.4))
			_:
				draw_rect(rect, mud)
				if (cell.x * 5 + cell.y) % 6 == 0:  # 발자국 같은 얼룩
					draw_circle(rect.position + rect.size * 0.5, rect.size.x * 0.12, Color(0.2, 0.1, 0.22))
	## 키보드·가장자리 이동 속도 (픽셀/초)
	const PAN_SPEED: float = 700.0
	## 분지 밖에 깔 어두운 숲 칸 수 (가장자리 너머)
	const OUTSIDE: int = 24
	## 가려진 칸을 가리킬 때 앞 그림의 투명도
	const SEE_THROUGH: float = 0.35
	var scene: Node
	var zoom_px: float = 32.0
	var origin: Vector2 = Vector2.ZERO
	## 연출의 화면 흔들림 (C-308, MapCutscene이 넣음). origin은 안 건드림 — 카메라 자리 저장 · _clamp · 사람 자리가 밀리지 않게
	var shake: Vector2 = Vector2.ZERO
	var _fit_px: float = 32.0
	var _fitted: bool = false
	## 오른쪽·휠 클릭 드래그 (이동). 5픽셀 안 움직이고 떼면 오른쪽 클릭
	var _drag_button: int = 0
	var _drag_moved: float = 0.0
	## 이번에 그린 솟는 그림: [{rect, key, foot(바닥 칸 Rect2), cell(눌렀을 때 고를 칸, 없으면 (-1,-1)), tex}] — 영지민 가림·솟은 그림 클릭에 씀
	var sprites: Array[Dictionary] = []
	## 철거 도구가 가리키는 칸 (보이는 나무 그림까지, C-234). 다른 도구면 (-1, -1)
	var pick_hover: Vector2i = Vector2i(-1, -1)
	var _overview: ImageTexture = null
	var _overview_img: Image = null
	var _overview_of: TerritoryLogic = null

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and not _fitted and size.x > 0:
			fit_view()
			scene._restore_camera()  # 끝낸 화면 그대로 (C-242)

	## 칸 좌표(소수 가능, 모서리 기준) → 지도 Control 안 화면 자리
	func cell_to_screen(cell: Vector2) -> Vector2:
		return origin + shake + MapGrid.to_screen(cell, zoom_px)

	## 화면 자리 → 칸
	func screen_to_cell(pos: Vector2) -> Vector2i:
		return MapGrid.to_cell(pos - origin - shake, zoom_px)

	## 칸 한 변 (사람 그림·반경 배율)
	func cell_size() -> float:
		return zoom_px

	## 건물 위 작은 진행 막대 (지하 연구 · 대장간 제작). 돌려주는 값 = 막대 왼쪽 끝 (동그란 그림 자리)
	func _draw_work_bar(top: Rect2, ratio: float) -> Vector2:
		var bar := Rect2(Vector2(top.get_center().x - top.size.x * 0.3, top.position.y - 8.0), Vector2(top.size.x * 0.6, 5.0))
		draw_rect(bar, Color(0.08, 0.08, 0.1, 0.85))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(0.4, 0.85, 0.45))
		return Vector2(bar.position.x, bar.get_center().y)

	const ORDER_ICONS: Dictionary = {"weapon": preload("res://assets/icons/sword.svg"), "tool": preload("res://assets/icons/hammer.svg")}

	## 대장간에서 만드는 것 (C-273): 막대 왼쪽 끝의 동그란 그림 (무기 = 칼 · 도구 = 망치). 주문이 둘이면 오른쪽 아래에 「2」
	func _draw_order_badge(orders: Array[Dictionary], at: Vector2) -> void:
		var r: float = clampf(cell_size() * 0.75, 13.0, 24.0)
		var c: Vector2 = at - Vector2(r + 3.0, 0)
		draw_circle(c, r, Color(0.08, 0.07, 0.11, 0.95))
		draw_arc(c, r, 0, TAU, 32, Color(0.4, 0.85, 0.45), 2.0, true)
		var side := Vector2(r, r) * 1.3
		draw_texture_rect(ORDER_ICONS["tool" if String(orders[0].id) == "tool" else "weapon"], Rect2(c - side / 2.0, side), false, MoonTheme.SILVER_HI)
		if orders.size() > 1:
			draw_string_outline(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
			draw_string(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

	## 지금 하는 연구 (C-204): 진행 막대 왼쪽 끝의 동그란 그림 (연구 창의 칸과 같은 그림, C-286)
	func _draw_research_badge(d: ResearchData, at: Vector2) -> void:
		if d == null:
			return
		var r: float = clampf(cell_size() * 0.75, 13.0, 24.0)
		var c: Vector2 = at - Vector2(r + 3.0, 0)
		draw_circle(c, r, Color(0.08, 0.07, 0.11, 0.95))
		draw_arc(c, r, 0, TAU, 32, Color(0.4, 0.85, 0.45), 2.0, true)
		var tex: Texture2D = PixelArt.research_art(d)
		if tex != null:
			var size: Vector2 = tex.get_size()
			size *= r * 1.35 / maxf(size.x, size.y)
			draw_texture_rect(tex, Rect2(c - size / 2.0, size), false)
			return
		var font: Font = ThemeDB.fallback_font
		var px: int = roundi(r * 1.1)
		var w: float = font.get_string_size(d.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(font, c + Vector2(-w / 2.0, px * 0.36), d.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, MoonTheme.SILVER_HI)

	## 도트 그림 배율 (그림 16px → 화면 칸)
	func art_scale() -> float:
		return zoom_px / MapGrid.ART_CELL

	func cell_center(cell: Vector2) -> Vector2:
		return cell_to_screen(cell + Vector2(0.5, 0.5))

	## 짓기 그림자 아래 비용 줄 (C-081): 「나무 6 · 돌 2」, 모자란 것만 빨강, 하나라도 모자라면 끝에 「· 예비로 놓기」
	func _draw_cost_line(t: TerritoryLogic, data: BuildingData, foot: Rect2) -> void:
		var font: Font = ThemeDB.fallback_font
		var cost: Dictionary = t.build_cost(data.id)
		var parts: Array[Array] = []
		var short: bool = false
		for key: String in cost:
			if int(cost[key]) <= 0:
				continue
			var lack: bool = t.available(key) < int(cost[key])
			short = short or lack
			parts.append(["%s %d" % [TerritoryLogic.resource_name(key), int(cost[key])], Color(1.0, 0.45, 0.4) if lack else Color(0.95, 0.92, 0.8)])
		if parts.is_empty():
			parts.append(["무료", Color(0.95, 0.92, 0.8)])
		if short:
			parts.append(["예비로 놓기", Color(1.0, 0.85, 0.45)])
		var gap: String = " · "
		var width: float = 0.0
		for i in parts.size():
			width += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			if i > 0:
				width += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var at := Vector2(foot.get_center().x - width / 2.0, foot.end.y + 14.0)
		draw_rect(Rect2(at - Vector2(4, 12), Vector2(width + 8, 16)), Color(0.06, 0.05, 0.08, 0.8))
		for i in parts.size():
			if i > 0:
				draw_string(font, at, gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.7, 0.7, 0.7))
				at.x += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(font, at, String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, parts[i][1])
			at.x += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x


	## 바닥 사각형 (칸 pos부터 cells칸)
	func cell_rect(pos: Vector2, cells: Vector2 = Vector2.ONE) -> Rect2:
		return Rect2(cell_to_screen(pos), cells * zoom_px)

	## 처음 확대: UI를 줄인 만큼 (C-182) 지도는 화면에서 전과 비슷한 크기가 되게 가장 가까운 단계
	func start_zoom() -> float:
		var want: float = START_ZOOM / maxf(0.1, get_window().content_scale_factor)
		var best: float = START_ZOOM
		for z: float in ZOOMS:
			if absf(z - want) < absf(best - want):
				best = z
		return best

	## 처음 · Home: 큰 지도면 영주 가운데 3배 (C-073), 작은 지도(옛 20×20)면 전체가 보이게
	func fit_view() -> void:
		var m: Vector2 = Vector2(scene._t.map.size())
		_fitted = true
		if m.x > 40 or m.y > 40:
			_fit_px = start_zoom()
			zoom_px = _fit_px
			scene._look_free = false  # 처음엔 영주가 가운데 (C-017)
			set_origin(size / 2.0 - MapGrid.to_screen(scene._lord_draw, zoom_px))
			return
		var avail: Vector2 = size - Vector2(80, 190)
		_fit_px = clampf(floorf(minf(avail.x / m.x, avail.y / m.y)), 8.0, 48.0)
		zoom_px = _fit_px
		origin = (size - m * zoom_px) / 2.0 + Vector2(0, 14)
		queue_redraw()

	## 지도 한 장 그림 (한 칸 = 1픽셀, 땅 색) — 멀리 볼 때 (C-010).
	## 처음 한 번만 통째로 (약 70ms), 그 뒤엔 바뀐 칸(TerritoryLogic.ground_changes)만 다시 칠함
	func overview() -> ImageTexture:
		var t: TerritoryLogic = scene._t
		if _overview == null or _overview_of != t or t.ground_rebuild:
			var m: Vector2i = t.map.size()
			_overview_img = Image.create_empty(m.x, m.y, false, Image.FORMAT_RGB8)
			for y in m.y:
				var row: String = t.map.rows[y]
				for x in m.x:
					var ch: String = row[x]
					if (ch == "F" or ch == "R") and t.base_ground(Vector2i(x, y)) == ".":
						ch = "."
					_overview_img.set_pixel(x, y, OVERVIEW_COLORS.get(ch, Color.BLACK))
			_overview = ImageTexture.create_from_image(_overview_img)
			_overview_of = t
			t.ground_rebuild = false
			t.ground_changes.clear()
		elif not t.ground_changes.is_empty():
			for c in t.ground_changes:
				_overview_img.set_pixelv(c, OVERVIEW_COLORS.get(t.base_ground(c), Color.BLACK))
			t.ground_changes.clear()
			_overview.update(_overview_img)
		return _overview

	## 휠: 다음 확대 단계 (마우스 아래 칸이 그 자리에 남게)
	func zoom_step(dir: int, at: Vector2) -> void:
		var levels: Array[float] = ZOOMS.duplicate()
		if not levels.has(_fit_px) and scene._t.map.size().x <= 40:
			levels.append(_fit_px)
		levels.sort()
		var i: int = 0
		for k in levels.size():
			if absf(levels[k] - zoom_px) < absf(levels[i] - zoom_px):
				i = k
		set_zoom(levels[clampi(i + dir, 0, levels.size() - 1)], at)

	func set_zoom(px: float, at: Vector2) -> void:
		var cell: Vector2 = MapGrid.to_cell_f(at - origin, zoom_px)
		zoom_px = px
		origin = at - MapGrid.to_screen(cell, zoom_px)
		_clamp()

	func pan(delta: Vector2) -> void:
		origin += delta
		_clamp()

	## 카메라가 영주를 따라갈 때 (다른 데 보기로 치지 않음)
	func set_origin(value: Vector2) -> void:
		origin = value
		_clamp()

	## 이 칸이 화면 가운데에 오게
	func focus_cell(cell: Vector2) -> void:
		scene._look_free = true  # 경고·건물 찾기: 잠깐 그쪽을 봄 (영주가 움직이면 돌아옴, C-017)
		origin = size / 2.0 - MapGrid.to_screen(cell, zoom_px)
		_clamp()

	## 지도가 화면 밖으로 다 나가지 않게 (가장자리 120픽셀은 남김)
	func _clamp() -> void:
		var m: Vector2 = Vector2(scene._t.map.size()) * zoom_px
		var keep: float = 120.0
		origin.x = clampf(origin.x, keep - m.x, size.x - keep)
		origin.y = clampf(origin.y, keep - m.y, size.y - keep)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			if _drag_button != 0:
				_drag_moved += motion.relative.length()
				if _drag_moved > 5.0:
					scene._look_free = true
					pan(motion.relative)
			var cell: Vector2i = screen_to_cell(motion.position)
			var pick: Vector2i = demolish_pick(motion.position) if scene._mode == Mode.DEMOLISH else Vector2i(-1, -1)
			var on_board: bool = scene._mode == Mode.SELECT and board_rect(scene._t).has_point(motion.position)
			if cell != scene._hover or pick != pick_hover or on_board != board_hover:
				board_hover = on_board  # 같은 칸 안에서 움직이면 다시 그릴 필요 없음 (가리키는 나무가 바뀌면 다시)
				scene._hover = cell
				pick_hover = pick
				if scene._mode == Mode.MOVE:
					scene._prompt.text = scene._move_prompt(cell)
				tool_look()
				queue_redraw()
			return
		var click := event as InputEventMouseButton
		if click == null:
			return
		if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_step(1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1, click.position)
			accept_event()
			return
		if click.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if click.pressed:
				_drag_button = click.button_index
				_drag_moved = 0.0
			else:
				var was_click: bool = _drag_moved <= 5.0 and click.button_index == MOUSE_BUTTON_RIGHT
				_drag_button = 0
				if was_click:
					scene._on_cell_clicked(screen_to_cell(click.position), MOUSE_BUTTON_RIGHT)
			accept_event()
			return
		# 치울 곳 끌기 (C-153): 누른 칸 → 뗀 칸 사각형. 같은 칸이면 그냥 클릭
		if click.button_index == MOUSE_BUTTON_LEFT and scene._mode == Mode.DEMOLISH:
			var spot: Vector2i = screen_to_cell(click.position)
			var aim: Vector2i = demolish_pick(click.position)  # 클릭은 보이는 나무 · 돌 그림도 고름 (C-234). 끌기 사각형은 칸 기준
			if click.pressed:
				scene._box_from = aim
			elif scene._box_from.x >= 0:
				var start: Vector2i = scene._box_from
				scene._box_from = Vector2i(-1, -1)
				if start == aim or start == spot:
					scene._on_cell_clicked(start, MOUSE_BUTTON_LEFT)
				else:
					scene._clear_box(start, spot)
			queue_redraw()
			accept_event()
			return
		# 도로 (C-040): 누른 칸 → 뗀 칸 직선
		if click.button_index == MOUSE_BUTTON_LEFT and scene._mode == Mode.ROAD:
			var at: Vector2i = screen_to_cell(click.position)
			if click.pressed:
				scene._box_from = at
			elif scene._box_from.x >= 0:
				var from: Vector2i = scene._box_from
				scene._box_from = Vector2i(-1, -1)
				scene._finish_road(from, at)
			queue_redraw()
			accept_event()
			return
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			var cell: Vector2i = screen_to_cell(click.position)
			# 보이는 사람이 먼저 (C-276): 건물 앞에서 일하는 사람도. 안내 고리가 가리키는 곳은 건물이 먼저
			var who: String = "" if _guide_points(global_position + click.position) else person_pick(click.position)
			if scene.press_day_scene(cell, who):  # 발자국 끝 · 숨어 살던 사람 (C-309)
				accept_event()
				return
			if who != "":
				scene._select_person(who)
				accept_event()
				return
			if scene._mode == Mode.SELECT and board_rect(scene._t).has_point(click.position):  # 그림 속 의뢰 게시판 → 영주 집 [의뢰] 탭 (C-336)
				scene.select_castle_quests()
				accept_event()
				return
			# 그다음 커서 아래 바닥 칸: 건물·폐허·성·포탈 칸이면 앞 그림이 덮고 있어도 그 칸 (C-008 2장)
			if scene._mode == Mode.SELECT and is_bare(cell):
				# 빈 땅 위의 솟은 그림(지붕·벽, 투명한 곳 빼고)을 누르면 그 건물
				var hit: Vector2i = sprite_cell(click.position)
				if hit.x >= 0:
					cell = hit
			scene._on_cell_clicked(cell, MOUSE_BUTTON_LEFT)
			accept_event()

	## 도로 그림 (C-040 · C-083): 한 칸 그림은 RoadArt (카드 그림 · 끄는 동안 그림자와 같음, C-089)
	func _draw_roads(t: TerritoryLogic, view: Rect2i) -> void:
		var area: Rect2i = view.grow(1)
		var fill := func(r: Rect2, col: Color) -> void: draw_rect(r, col)
		for key: String in t.roads:
			var c: Vector2i = TerritoryLogic.cell_of(key)
			if not area.has_point(c):
				continue
			var kind: String = t.road_kind(c)
			RoadArt.paint(fill, cell_rect(Vector2(c)), kind, c, func(dir: Vector2i) -> bool: return t.road_kind(c + dir) == kind)

	## 끄는 동안 그림자 (C-089): 깔릴 칸 = 고른 도로 반투명 · 못 까는 칸 · 재료 모자란 칸 = 빨강 · 지워질 칸 = 흐린 점선
	func _draw_road_preview(t: TerritoryLogic) -> void:
		var cells: Array[Vector2i] = TerritoryLogic.road_line(scene._box_from if scene._box_from.x >= 0 else scene._hover, scene._hover)
		var kind: String = TerritoryTabs.road_kind
		var plan: Dictionary = t.road_preview(cells, kind)
		var ghost := func(r: Rect2, col: Color) -> void: draw_rect(r, Color(col, 0.55))
		for c: Vector2i in cells:
			var rect: Rect2 = cell_rect(Vector2(c), Vector2.ONE)
			match String(plan.get(c, "blocked")):
				"lay":
					RoadArt.paint(ghost, rect, kind, c, func(dir: Vector2i) -> bool: return cells.has(c + dir) and plan.get(c + dir, "") == "lay")
				"remove":
					var dash: float = rect.size.x / 4.0
					for i in 4:
						if i % 2 == 0:
							var off := Vector2(i * dash, 0)
							draw_line(rect.position + off, rect.position + off + Vector2(dash, 0), Color(1, 1, 1, 0.5), 1.0)
							draw_line(rect.position + Vector2(0, rect.size.y) + off, rect.position + Vector2(0, rect.size.y) + off + Vector2(dash, 0), Color(1, 1, 1, 0.5), 1.0)
							var offy := Vector2(0, i * dash)
							draw_line(rect.position + offy, rect.position + offy + Vector2(0, dash), Color(1, 1, 1, 0.5), 1.0)
							draw_line(rect.position + Vector2(rect.size.x, 0) + offy, rect.position + Vector2(rect.size.x, 0) + offy + Vector2(0, dash), Color(1, 1, 1, 0.5), 1.0)
				_:  # blocked · short
					draw_rect(rect, Color(1.0, 0.3, 0.3, 0.35))

	## 두 칸을 모서리로 하는 네모 (두 칸 포함)
	static func box_rect(a: Vector2i, b: Vector2i) -> Rect2i:
		var lo: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
		return Rect2i(lo, Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1))

	## 이 자리에서 눌리는 사람 (C-276, "" = 없음): 클릭과 툴팁이 같이 씀. 이정표 · 갈림길 · 면접 종 칸은 사람보다 먼저
	func person_pick(pos: Vector2) -> String:
		if scene._mode != Mode.SELECT or scene._day_done:
			return ""
		var t: TerritoryLogic = scene._t
		var cell: Vector2i = screen_to_cell(pos)
		if t.map.portal_rect().has_point(cell) or t.map.bell_rect().has_point(cell) or (t.map.sign_rect().has_point(cell) and t.building_at(cell).is_empty()):
			return ""
		return scene._people.hit(pos, not is_bare(cell) or sprite_cell(pos).x >= 0)  # 지붕 그림이 덮은 빈 땅도: 가려져 흐린 사람은 건물이 먼저

	## 안내 고리가 가리키는 자리를 눌렀나 (C-276): 꼭 따라가기 고리 · 처음 안내 고리 (고리는 누르는 순간 먼저 지워져서 누른 프레임으로 봄)
	func _guide_points(at: Vector2) -> bool:
		var first: FirstGuide = GameState.first_guide
		return (scene._guide != null and scene._guide.hard_active() and scene._guide.target.has_point(at)) or (first != null and first.pressed_frame == Engine.get_process_frames())

	## 고를 것이 없는 땅 칸인가 (건물·폐허·성·포탈이 아님)
	func is_bare(cell: Vector2i) -> bool:
		var t: TerritoryLogic = scene._t
		return t.ground(cell) != "C" and t.building_at(cell).is_empty() and t.ruin_at(cell).is_empty() and not t.map.portal_rect().has_point(cell) and not t.map.bell_rect().has_point(cell)

	## 나무 · 돌 하나의 화면 네모 (C-234): 짝수 2×2칸 (반만 남은 나무도 2×2칸). 나무 · 돌이 아니면 그 한 칸
	func thing_rect(t: TerritoryLogic, cell: Vector2i) -> Rect2:
		if not t.ground(cell) in ["F", "R"]:
			return cell_rect(Vector2(cell), Vector2.ONE)
		return cell_rect(Vector2(cell.x - posmod(cell.x, 2), cell.y - posmod(cell.y, 2)), Vector2(2, 2))

	## 쥔 도구와 가리키는 칸에 맞는 마우스 모양 (C-308)
	func tool_look() -> void:
		ToolCursor.setup()
		var t: TerritoryLogic = scene._t
		var at: Vector2i = scene._hover
		var shape: Control.CursorShape = Control.CURSOR_ARROW
		match scene._mode:
			Mode.BUILD:
				shape = ToolCursor.HAMMER if t.place_block_reason(scene._build_id, at) == "" else ToolCursor.NO
			Mode.MOVE:
				shape = ToolCursor.HAMMER if t.move_block_reason(scene._move_uid, at) == "" else ToolCursor.NO
			Mode.ROAD:
				shape = ToolCursor.SHOVEL if scene._box_from.x >= 0 or String(t.road_preview([at] as Array[Vector2i], TerritoryTabs.road_kind).get(at, "blocked")) != "blocked" else ToolCursor.NO
			Mode.DEMOLISH:
				var aim: Vector2i = pick_hover if pick_hover.x >= 0 else at
				shape = ToolCursor.PICK if scene._box_from.x >= 0 or t.ground(aim) in ["F", "R"] or not t.building_at(aim).is_empty() or not t.ruin_at(aim).is_empty() or t.road_kind(aim) != "" else ToolCursor.NO
			Mode.SELECT:
				if board_hover:  # 영주 집의 의뢰 게시판 (C-336)
					shape = Control.CURSOR_POINTING_HAND
		mouse_default_cursor_shape = shape

	## 철거로 끄는 동안 (C-308): 붉은 점선 네모 + 고른 수. 시작 칸이 이미 치울 곳이면 취소라 회색
	func _draw_clear_box(t: TerritoryLogic) -> void:
		var from: Vector2i = scene._box_from
		if from == scene._hover or scene._hover.x < 0:
			return
		var cancel: bool = not t.clear_job_at(from).is_empty()
		var box: Rect2i = box_rect(from, scene._hover)
		var r: Rect2 = cell_rect(Vector2(box.position), Vector2(box.size))
		var color := Color(1.0, 0.3, 0.28) if not cancel else Color(0.85, 0.85, 0.85)
		draw_rect(r, Color(color, 0.16))
		for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
			draw_dashed_line(side[0], side[1], color, 3.0, 9.0)
		var n: Dictionary = t.count_clear_box(from, scene._hover, cancel)
		var parts: PackedStringArray = []
		for entry: Array in [["F", "나무"], ["R", "돌"], ["ruin", "잔해"]]:
			if int(n.get(entry[0], 0)) > 0:
				parts.append("%s %d" % [entry[1], int(n[entry[0]])])
		var text: String = ("취소: " if cancel else "") + (", ".join(parts) if not parts.is_empty() else "치울 것 없음")
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0
		var tag := Rect2(Vector2(clampf(r.get_center().x - w / 2.0, 4.0, maxf(size.x - w - 4.0, 4.0)), maxf(r.position.y - 30.0, 60.0)), Vector2(w, 24))
		draw_rect(tag, Color(0.12, 0.06, 0.06, 0.88))
		draw_string(font, tag.position + Vector2(7, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe9cf"))

	## 철거 도구가 고르는 칸 (C-234): 누른 칸에 치울 것 · 건물이 없으면 그 자리를 덮은 맨 앞 나무 · 돌 그림 (투명한 곳은 통과)
	func demolish_pick(pos: Vector2) -> Vector2i:
		var cell: Vector2i = screen_to_cell(pos)
		var t: TerritoryLogic = scene._t
		if t.ground(cell) in ["F", "R"] or not t.building_at(cell).is_empty() or not t.ruin_at(cell).is_empty():
			return cell
		var best: Dictionary = {}
		for s in sprites:
			var thing: Vector2i = s.get("thing", Vector2i(-1, -1))
			if thing.x < 0 or not (s.rect as Rect2).has_point(pos):
				continue
			if s.tex != null and not PixelArt.opaque_at(s.tex, (pos - (s.rect as Rect2).position) / art_scale()):
				continue
			if best.is_empty() or s.key > best.key:
				best = s
		if best.is_empty():
			return cell
		var base: Vector2i = best.thing
		for q: Vector2i in [base, base + Vector2i(1, 0), base + Vector2i(0, 1), base + Vector2i(1, 1)]:
			if t.ground(q) in ["F", "R"]:
				return q
		return cell

	## 이 화면 자리를 덮은 솟는 그림(건물·성·포탈·폐허)의 칸 — 맨 앞 그림, 그림의 투명한 곳은 통과. 없으면 (-1, -1)
	func sprite_cell(pos: Vector2) -> Vector2i:
		var best: Dictionary = {}
		for s in sprites:
			if s.cell.x < 0 or not (s.rect as Rect2).has_point(pos):
				continue
			var rect: Rect2 = s.rect
			if s.tex != null and not PixelArt.opaque_at(s.tex, (pos - rect.position) / art_scale()):
				continue
			if best.is_empty() or s.key > best.key:
				best = s
		return best.cell if not best.is_empty() else Vector2i(-1, -1)

	## 흙길 (C-210, 꾸미기): 영주 집 앞 → 갈림길. 건물 · 깐 도로 · 나무가 있는 칸은 그쪽이 덮음. 숲속 길은 숲 그림에 있음
	func _draw_trail(t: TerritoryLogic, view: Rect2i, fx: Dictionary) -> void:
		var path: Dictionary = LandArt.trail(t.map, t.stage)
		var fill := func(r: Rect2, col: Color) -> void: draw_rect(r, col)
		var area: Rect2i = view.grow(1)
		for c: Vector2i in path:
			if area.has_point(c) and t.base_ground(c) in [".", "P"] and (fx.is_empty() or veil(t, c, fx) < 1.0):
				RoadArt.paint(fill, cell_rect(Vector2(c)), "dirt", c, func(dir: Vector2i) -> bool: return path.has(c + dir))

	func _draw_forest(t: TerritoryLogic) -> void:
		var tex: Texture2D = LandArt.forest(t.map, t.stage)
		if tex != null:
			draw_texture_rect(tex, cell_rect(-Vector2.ONE * LandArt.EDGE, Vector2(tex.get_size()) / LandArt.CELL), false)

	## 승급 연출의 빛 테두리가 지금 있는 거리 · 칸까지의 거리 (가로로 긴 타원, 칸)
	const WAVE_WIDE: float = 1.6
	const WAVE_SOFT: float = 4.0
	## 꺼지는 나무 한 그루 (C-308, 초): 물결이 닿기 이만큼 전 + 나무마다 0 ~ SINK_JITTER 다르게 시작 → 떨기 → 꺼지기
	const SINK_EARLY: float = 0.2
	const SINK_JITTER: float = 0.25
	const SINK_TREMBLE: float = 0.35
	const SINK_DOWN: float = 0.5
	const SINK_DIRT: Color = Color(0.42, 0.3, 0.2)
	## 빛이 닿기 전 진짜 나무의 밝기
	const REAL_TREE_DARK: float = 0.38

	## 빛 물결이 지금 있는 거리 (칸): 옛 경계 (d0)에서 바로 출발해 새 경계 너머 (d1 + WAVE_SOFT)까지
	static func wave_at(fx: Dictionary) -> float:
		return lerpf(float(fx.get("d0", 0.0)), float(fx.get("d1", 38.0)) + WAVE_SOFT, float(fx.t))

	static func wave_distance(t: TerritoryLogic, cell: Vector2) -> float:
		var off: Vector2 = cell + Vector2(0.5, 0.5) - t.castle_center()
		return Vector2(off.x / WAVE_WIDE, off.y).length()

	## 아직 숲으로 덮인 정도 (1 = 그대로 숲, 0 = 다 열림). 새로 열리는 칸만
	static func veil(t: TerritoryLogic, cell: Vector2i, fx: Dictionary) -> float:
		if t.map.land_stage(cell) <= int(fx.from):
			return 0.0
		return 1.0 - clampf((wave_at(fx) - wave_distance(t, Vector2(cell))) / WAVE_SOFT, 0.0, 1.0)

	## 승급 연출 (C-308): 옛 숲 바닥 — 새로 열리는 칸에 veil 투명도로 (솟는 그림들보다 먼저). 아직 안 열리는 바깥 숲은 옛 그림이 새 그림 위에서 서서히 사라짐
	func _draw_old_forest(t: TerritoryLogic, fx: Dictionary, view: Rect2i) -> void:
		var floor_tex: Texture2D = fx.get("floor")
		var old: Texture2D = LandArt.forest(t.map, int(fx.from))
		var size_px := Vector2(LandArt.CELL, LandArt.CELL)
		var map_size: Vector2i = t.map.size()
		var fade: float = 1.0 - float(fx.t)
		for y in range(maxi(view.position.y, -LandArt.EDGE), mini(view.end.y, map_size.y + LandArt.EDGE)):
			for x in range(maxi(view.position.x, -LandArt.EDGE), mini(view.end.x, map_size.x + LandArt.EDGE)):
				var cell := Vector2i(x, y)
				var at: int = t.map.land_stage(cell)
				var region := Rect2(Vector2(cell + Vector2i.ONE * LandArt.EDGE) * LandArt.CELL, size_px)
				if at == t.stage:
					var v: float = veil(t, cell, fx)
					if v > 0.0 and floor_tex != null:
						draw_texture_rect_region(floor_tex, cell_rect(Vector2(cell)), region, Color(1, 1, 1, v))
				elif (at <= 0 or at > t.stage) and fade > 0.0 and old != null:
					draw_texture_rect_region(old, cell_rect(Vector2(cell)), region, Color(1, 1, 1, fade))

	## 꺼지는 나무 한 그루 (C-308): 떨다가 (좌우 1도트) 아래부터 잘려 땅속으로 (좌우 2도트) + 발밑 흙먼지 5개
	func _draw_sink(it: Dictionary, fx: Dictionary) -> void:
		var tree: Dictionary = it.tree
		var tex: Texture2D = it.tex
		if tex == null:
			return
		var s: float = art_scale()
		var span: float = maxf(float(fx.get("d1", 38.0)) + WAVE_SOFT - float(fx.get("d0", 0.0)), 0.01)
		var start: float = (float(tree.dist) - float(fx.get("d0", 0.0))) / span * float(fx.get("sec", 4.2)) - SINK_EARLY + SINK_JITTER * float(int(tree.h) % 100) / 100.0
		var age: float = float(fx.t) * float(fx.get("sec", 4.2)) - start
		if age >= SINK_TREMBLE + SINK_DOWN or float(fx.t) >= 1.0:
			return
		var foot: Vector2 = cell_to_screen(LandArt.px_to_cell(Vector2(tree.foot as Vector2i)))
		var size_px: Vector2 = Vector2(tex.get_size()) * s
		var tint: Color = LandArt.tree_tint(float(tree.light))
		var q: float = clampf((age - SINK_TREMBLE) / SINK_DOWN, 0.0, 1.0)
		var sway: float = 0.0
		if age > 0.0:
			sway = (2.0 if q > 0.0 else 1.0) * s * (1.0 if floori(age / 0.06) % 2 == 0 else -1.0)
		var keep: float = floorf(tex.get_height() * (1.0 - q))  # 위쪽 이만큼만 남음 (아래부터 땅속으로)
		if keep > 0.0:
			draw_texture_rect_region(tex, Rect2(foot.x - size_px.x / 2.0 + sway, foot.y - keep * s, size_px.x, keep * s), Rect2(0, 0, tex.get_width(), keep), tint)
		if q > 0.0:
			for i in 5:
				var side: float = float(i - 2)
				var up: float = sin(PI * q) * (3.0 + float((int(tree.h) / (i + 1)) % 4)) * s
				draw_rect(Rect2(foot + Vector2(side * 3.0 * s * (0.6 + q), -up - s), Vector2(2.0, 2.0) * s), Color(SINK_DIRT, 1.0 - q * 0.5))

	## 승급 연출 (C-210 · C-308): 빛 테두리가 지나가는 칸의 금빛 + 테두리 고리 (맨 위)
	func _draw_reveal(t: TerritoryLogic, fx: Dictionary, view: Rect2i) -> void:
		for y in range(maxi(view.position.y, 0), mini(view.end.y, t.map.size().y)):
			for x in range(maxi(view.position.x, 0), mini(view.end.x, t.map.size().x)):
				var cell := Vector2i(x, y)
				if t.map.land_stage(cell) != t.stage:
					continue
				var v: float = veil(t, cell, fx)
				if v > 0.0 and v < 1.0:
					draw_rect(cell_rect(Vector2(cell)), Color(1.0, 0.9, 0.6, 0.4 * sin(v * PI)))
		if float(fx.t) > 0.0 and float(fx.t) < 1.0:
			var center: Vector2 = cell_to_screen(t.castle_center())
			var r: float = wave_at(fx) * zoom_px
			var ring: PackedVector2Array = []
			for i in 65:
				ring.append(center + Vector2(cos(TAU * i / 64.0) * WAVE_WIDE, sin(TAU * i / 64.0)) * r)
			draw_polyline(ring, Color(1.0, 0.88, 0.6, 0.8 * (1.0 - float(fx.t))), maxf(zoom_px * 0.25, 2.0), true)

	## 영주 집 그림: 1단계 큰 집 (manor) · 2단계 작은 돌성 (castle) · 3단계 밤의 성 (castle_3, C-308). 의뢰 게시판이 붙었으면 「_board」 (C-336)
	static func lord_house_art(t: TerritoryLogic, stage: int = 0) -> String:
		return HouseBuildFx.art(stage if stage > 0 else t.stage, t.quest_board.is_up())

	## 영주 집 그림 속 의뢰 게시판의 화면 네모 (C-336, 없으면 빈 네모): 그림 도트 자리 × 지도 배율. 3단계 그림은 바닥보다 넓어 칸으로 재면 안 맞음
	func board_rect(t: TerritoryLogic) -> Rect2:
		var art: String = lord_house_art(t)
		var tex: Texture2D = PixelArt.td_building(art)
		if tex == null or not HouseBuildFx.BOARD_BOX.has(art):
			return Rect2()
		var castle: Rect2i = t.map.castle_rect()
		var box: Rect2 = HouseBuildFx.BOARD_BOX[art]
		return Rect2(sprite_rect(tex, Vector2(castle.position), Vector2(castle.size)).position + box.position * art_scale(), box.size * art_scale())

	## 마우스가 그 게시판 위에 있나 (고르기 도구일 때만)
	var board_hover: bool = false

	## 그림을 바닥(칸 pos, cells칸)의 왼쪽 아래에 맞춘 화면 사각형 (그림 아래 끝 = 바닥 아래 끝, 위로 솟음)
	func sprite_rect(tex: Texture2D, pos: Vector2, cells: Vector2) -> Rect2:
		var bottom_left: Vector2 = cell_to_screen(Vector2(pos.x, pos.y + cells.y))
		var size_px: Vector2 = Vector2(tex.get_size()) * art_scale()
		return Rect2(Vector2(bottom_left.x + (cells.x * zoom_px - size_px.x) / 2.0, bottom_left.y - size_px.y), size_px)

	## 앞 그림이 이 칸들(바닥 Rect2)을 가리나: 그림이 칸 위를 덮고, 칸이 그 그림 바닥보다 위 줄(뒤)에 있음
	static func covers(sprite: Dictionary, area: Rect2, area_screen: Rect2) -> bool:
		var foot: Rect2 = sprite.foot
		return area.end.y <= foot.end.y and not foot.encloses(area) and (sprite.rect as Rect2).intersects(area_screen)

	## 이 칸 자리(at, 발)가 이 그림 뒤에 있나 (영지민 가림): 발이 그 바닥 아래 끝보다 위 줄
	static func is_behind(at: Vector2, sprite: Dictionary) -> bool:
		return at.y < (sprite.foot as Rect2).end.y

	## 보이는 칸 범위 (지도 밖 포함)
	func _visible_cells() -> Rect2i:
		var a: Vector2i = screen_to_cell(Vector2.ZERO)
		var b: Vector2i = screen_to_cell(size)
		return Rect2i(a - Vector2i.ONE, b - a + Vector2i(3, 4))  # 아래 줄 그림이 위로 솟으니 한두 줄 더

	func _draw() -> void:
		var t: TerritoryLogic = scene._t
		var map_size: Vector2i = t.map.size()
		var view: Rect2i = _visible_cells()
		var s: float = art_scale()
		sprites.clear()
		# 1. 땅: 분지 밖은 어두운 숲 바닥, 안은 16×16 타일 (그림이 없으면 색 네모)
		var dark: Texture2D = PixelArt.td("tiles", "forest_floor")
		var far: bool = zoom_px < OVERVIEW_BELOW
		if far:  # 멀리: 지도 밖은 검게, 안은 지도 한 장 그림 (C-010)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.05))
			draw_texture_rect(overview(), cell_rect(Vector2.ZERO, Vector2(map_size)), false)
		for y in range(maxi(view.position.y, -OUTSIDE), mini(view.end.y, map_size.y + OUTSIDE)) if not far else []:
			for x in range(maxi(view.position.x, -OUTSIDE), mini(view.end.x, map_size.x + OUTSIDE)):
				var cell := Vector2i(x, y)
				var rect := cell_rect(Vector2(cell))
				var ch: String = t.base_ground(cell) if x >= 0 and y >= 0 and x < map_size.x and y < map_size.y else "#"
				if TerritoryMapData.SWAMP.contains(ch):  # 보라 늪 (C-018, 도형)
					_swamp_tile(ch, cell, rect)
					continue
				if ch == "L" or (ch == "P" and t.map.walled):  # 옛 성벽 지도 · 성문 (2026-12-11, 도형)
					_wall_tile(ch == "P", rect)
					continue
				if ch == "N" or (ch == "#" and not t.map.land.is_empty()):  # 어두운 숲 (C-210): 아래에서 한 장 그림으로
					draw_rect(rect, LandArt.NIGHT_BLUE)
					continue
				if ch == "#":  # 절벽 · 지도 밖: 어두운 숲 바닥
					if dark != null:
						draw_texture_rect(dark, rect, false, Color(0.4, 0.4, 0.5))
					else:
						draw_rect(rect, Color(0.04, 0.08, 0.05))
					continue
				if ch == "Y":  # 과일 덤불 (C-020, 도형): 풀 바닥 + 둥근 덤불, 열렸으면 붉은 열매
					draw_rect(rect, GROUND_COLORS["."])
					draw_circle(rect.get_center() + Vector2(rect.size.x * 0.06, rect.size.y * 0.06), rect.size.x * 0.42, Color("1c5546"))
					draw_circle(rect.get_center(), rect.size.x * 0.4, Color("2f864c"))
					draw_circle(rect.get_center() - Vector2(rect.size.x * 0.1, rect.size.y * 0.12), rect.size.x * 0.24, Color("7ad05c"))
					if t.day >= int(t.bush_ripe_day.get("%d,%d" % [cell.x, cell.y], -1)):
						for k in 4:
							draw_circle(rect.get_center() + Vector2(cos(k * 1.7), sin(k * 1.7)) * rect.size.x * 0.22, maxf(rect.size.x * 0.07, 1.0), Color(0.85, 0.2, 0.25))
					continue
				var tex: Texture2D = PixelArt.td_ground("." if ch in ["F", "R"] and not t.map.land.is_empty() else ch, cell)  # 폐허 지도: 나무 · 돌 밑도 풀 (C-210)
				if tex != null:
					draw_texture_rect(tex, rect, false, Color(0.75, 0.85, 1.0) if ch == "I" else Color.WHITE)
				else:
					draw_rect(rect, GROUND_COLORS.get(ch, Color.BLACK))
		# 1-1. 도로 (C-040): 흙길 + 이웃 도로 쪽은 테두리 없이 이어짐
		var fx: Dictionary = scene._land_fx
		if not far:
			if not t.map.land.is_empty():
				_draw_trail(t, view, fx)
			_draw_roads(t, view)
			if not t.map.land.is_empty():
				_draw_forest(t)
				if not fx.is_empty():
					_draw_old_forest(t, fx, view)
		# 2. 솟는 것 목록 (아래 줄일수록 나중에)
		var items: Array[Dictionary] = []
		if not fx.is_empty() and not far:  # 승급 연출 (C-308): 꺼지는 숲 나무도 줄 순서대로 (건물 · 진짜 나무와 앞뒤가 맞게)
			var near: Rect2i = view.grow(4)
			for tree: Dictionary in fx.get("sinks", []):
				var tcell: Vector2i = tree.cell
				if near.has_point(tcell):
					items.append({"key": MapGrid.sort_key(tcell.y + 2, tcell.x), "kind": "sink", "pos": Vector2(tcell), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "tree": tree, "tex": PixelArt.td_object(String(tree.tex))})
		for y in range(maxi(view.position.y - 1, 0), mini(view.end.y, map_size.y)) if not far else []:  # 한 칸 위 · 왼쪽까지 (2×2 나무가 화면 끝에서 갑자기 사라지지 않게)
			for x in range(maxi(view.position.x - 1, 0), mini(view.end.x, map_size.x)):
				var ch: String = t.base_ground(Vector2i(x, y))
				if (ch == "F" or ch == "R") and PeopleLayer._object_anchor(t, Vector2i(x, y), ch):  # C-178: 나무 · 바위 그림이 2배라 2×2 칸마다 하나
					var base := Vector2i(x - posmod(x, 2), y - posmod(y, 2))  # 그림 · 자리는 짝수 2×2칸 기준 (반만 남은 나무도 그대로, C-234)
					items.append({"key": MapGrid.sort_key(base.y + 2, base.x), "kind": "object", "pos": Vector2(base), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "thing": base,
						"tex": LandArt.rock_art(t.map, base) if ch != "F" else PixelArt.td_object("tree2" if (base.x * 3 + base.y) % 4 == 0 else "tree"), "vein": ch == "I", "shrink": 1.0})
		var castle: Rect2i = t.map.castle_rect()
		items.append({"key": MapGrid.sort_key(castle.end.y, castle.position.x), "kind": "castle", "pos": Vector2(castle.position), "size": Vector2(castle.size),
			"cell": castle.position + Vector2i.ONE, "tex": PixelArt.td_building(lord_house_art(t) if fx.is_empty() or float(fx.get("house", 1.0)) > 0.0 else lord_house_art(t, int(fx.from))), "fallback": Color(0.35, 0.18, 0.4)})
		var portal: Rect2i = t.map.portal_rect()
		if not t.map.crossroads.is_empty():  # 갈림길: 이정표 + 횃불 둘 (C-210). 켜진 불은 사람 층이 그림
			for part: Array in [["signpost", SIGN_POS, SIGN_CELLS], ["torch_off", Vector2(-3.2, 0.0), Vector2(1.0, 2.0)], ["torch_off", Vector2(6.4, 0.0), Vector2(1.0, 2.0)]]:  # 이정표와 종이 가로로 같은 선 (C-247)
				var at: Vector2 = Vector2(portal.position) + (part[1] as Vector2)
				items.append({"key": MapGrid.sort_key(floori(at.y + part[2].y), floori(at.x)), "kind": "crossroad", "pos": at, "size": part[2],
					"cell": portal.position, "tex": PixelArt.td_object(String(part[0])), "fallback": Color(0.5, 0.32, 0.18)})
			var bell: Rect2i = t.map.bell_rect()  # 면접 종 (C-220)
			items.append({"key": MapGrid.sort_key(bell.end.y, bell.position.x), "kind": "bell", "pos": Vector2(bell.position), "size": Vector2(bell.size),
				"cell": bell.position, "tex": PixelArt.td_object("gate_bell_%d" % scene._bell.frame()), "fallback": Color(0.95, 0.75, 0.3)})
		elif portal.size != Vector2i.ZERO and not t.map.walled:  # 옛 성벽 지도는 성문이 포탈 (땅 그림, _wall_tile)
			items.append({"key": MapGrid.sort_key(portal.end.y, portal.position.x), "kind": "portal", "pos": Vector2(portal.position), "size": Vector2(portal.size),
				"cell": portal.position, "tex": PixelArt.td_building("portal_lit" if scene.gate_lit() else "portal"),
				"fallback": Color(0.55, 0.3, 0.85) if scene.gate_lit() else Color(0.35, 0.3, 0.4)})
		for r: Dictionary in t.map.ruins:
			if r.building == "" or t.cleared_ruins.has(r.id):
				continue
			var rsize: Vector2i = TerritoryLogic.building_data(r.building).size
			items.append({"key": MapGrid.sort_key(r.y + rsize.y, r.x), "kind": "ruin", "ruin": r, "pos": Vector2(r.x, r.y), "size": Vector2(rsize),
				"cell": Vector2i(r.x, r.y), "tex": PixelArt.td_building(String(r.get("art", "ruin"))), "fallback": Color(0.3, 0.27, 0.24)})
		for b in t.buildings:
			var bsize: Vector2i = TerritoryLogic.building_data(b.id).size
			items.append({"key": MapGrid.sort_key(b.pos.y + bsize.y, b.pos.x), "kind": "building", "b": b, "pos": Vector2(b.pos), "size": Vector2(bsize),
				"cell": b.pos, "tex": PixelArt.td_building(scene.gate_art(b)) if b.id == "portal" and t.old_gate and int(b.get("level", 1)) == 1 else (PixelArt.td_map(b.id, int(b.get("level", 1))) if b.days_left == 0 else PixelArt.td_level(b.id, int(b.get("level", 1)))), "fallback": Color(0.6, 0.45, 0.25) if b.days_left == 0 else Color(0.4, 0.35, 0.3, 0.7)})
		items.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.key < c.key)
		# 그림 자리를 먼저 정해 두고 (가림 판정), 커서가 가리키는 칸(또는 지을 자리)을 덮는 앞 그림은 반투명
		for it in items:
			it.rect = _item_rect(it)
			if String(it.kind) in ["crossroad", "bell"] and not fx.is_empty():  # 위에서 내려와 쿵 섬
				it.rect.position.y -= (1.0 - Tween.interpolate_value(0.0, 1.0, float(fx.cross), 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)) * zoom_px * 6.0
		var focus := Rect2()
		var moving: Dictionary = t.by_uid(scene._move_uid) if scene._mode == Mode.MOVE else {}
		if scene._mode == Mode.BUILD and scene._hover.x >= 0:
			focus = Rect2(Vector2(scene._hover), Vector2(TerritoryLogic.building_data(scene._build_id).size))
		elif not moving.is_empty() and scene._hover.x >= 0:
			focus = Rect2(Vector2(scene._hover), Vector2(TerritoryLogic.building_data(moving.id).size))
		elif scene._hover.x >= 0 and scene._hover.y >= 0:
			focus = Rect2(Vector2(scene._hover), Vector2.ONE)
		var focus_screen := cell_rect(focus.position, focus.size)
		var tags: Array[Array] = []
		for it in items:
			if String(it.kind) == "sink":  # 꺼지는 숲 나무 (C-308): 그림만, 누르는 것 아님
				_draw_sink(it, fx)
				continue
			var entry: Dictionary = {"rect": it.rect, "key": it.key, "foot": Rect2(it.pos, it.size), "cell": it.cell, "tex": it.tex, "thing": it.get("thing", Vector2i(-1, -1)), "open": String(it.kind) == "building" and String(it.b.id) == "training_yard"}
			var alpha: float = 1.0
			if focus.size != Vector2.ZERO and covers(entry, focus, focus_screen):
				alpha = SEE_THROUGH
			var hidden: float = veil(t, Vector2i(it.pos), fx) if not fx.is_empty() and String(it.kind) in ["object", "ruin"] else 0.0  # 승급 연출: 빛이 아직 안 닿은 정도
			match String(it.kind):
				"object":
					if it.tex != null:
						if hidden > 0.0 and (it.thing as Vector2i).x >= 0 and t.base_ground(it.thing) == "F":  # 진짜 나무는 남음: 어두운 색 → 제 색 (C-308)
							var lit: float = lerpf(1.0, REAL_TREE_DARK, hidden)
							draw_texture_rect(it.tex, it.rect, false, Color(lit * 0.9, lit, minf(lit * 1.15, 1.0), alpha))
						else:  # 돌 · 무너진 담: 위의 숲 나무가 꺼지면서 드러남
							draw_texture_rect(it.tex, it.rect, false, Color(0.55, 0.75, 1.0, alpha * (1.0 - hidden)) if it.get("vein", false) else Color(1, 1, 1, alpha * (1.0 - hidden)))
				"building":
					var b: Dictionary = it.b
					var data: BuildingData = TerritoryLogic.building_data(b.id)
					if not moving.is_empty() and b.uid == moving.uid:
						alpha = minf(alpha, 0.4)  # 옮기는 중인 원래 건물은 반투명 (C-072)
					var tint := Color.WHITE
					tint.a = (1.0 if b.days_left == 0 else (0.3 if t.is_pending_site(b) else 0.5)) * alpha
					_draw_item(it, tint)  # 예비 현장은 더 흐리게 (C-081)
					if b.days_left == 0 and not scene._dark_homes.has(int(b.uid)):
						NightLights.draw(self, it.tex, it.rect, tint.a)  # 밤 창 불빛 (모두 잠든 집은 꺼짐)
					var rect: Rect2 = it.rect
					if b.id == "fountain" and it.tex == null:  # 분수대 (C-084, 도형): 회색 돌 네모 + 가운데 파란 물 (솟는 물은 사람 층 _draw_props)
						draw_rect(rect, Color(0.5, 0.5, 0.52, alpha))
						draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.62, 0.62, 0.64, alpha))
						draw_circle(rect.get_center(), rect.size.x * 0.28, Color(0.25, 0.5, 0.9, alpha))
					if b.id == "shop" and it.tex == null and b.days_left == 0:  # 상점 (C-086, 도형): 갈색 네모 + 빨강 · 크림 차양 + 금화 간판, 장날엔 금색 깃발
						draw_rect(rect, Color(0.36, 0.22, 0.12, alpha))
						if t.shop.is_open():
							draw_rect(Rect2(rect.position + rect.size * Vector2(0.3, 0.55), rect.size * Vector2(0.4, 0.2)), Color(1.0, 0.85, 0.4, alpha))
						for k in 6:
							draw_rect(Rect2(rect.position + Vector2(rect.size.x * k / 6.0, rect.size.y * 0.3), Vector2(rect.size.x / 6.0, rect.size.y * 0.15)), Color(0.8, 0.2, 0.2, alpha) if k % 2 == 0 else Color(0.95, 0.9, 0.75, alpha))
						draw_circle(rect.position + rect.size * Vector2(0.5, 0.15), rect.size.x * 0.1, Color(1.0, 0.82, 0.3, alpha))
						if t.shop.festival_today():
							var pole: Vector2 = rect.position + rect.size * Vector2(0.85, 0.05)
							draw_line(pole, pole + Vector2(0, rect.size.y * 0.3), Color(0.3, 0.2, 0.1, alpha), maxf(1.0, s))
							draw_colored_polygon(PackedVector2Array([pole, pole + Vector2(rect.size.x * 0.12, rect.size.y * 0.06), pole + Vector2(0, rect.size.y * 0.12)]), Color(1.0, 0.82, 0.3, alpha))
					var selected: bool = b.uid == scene._selected_uid
					var hovered: bool = Rect2i(b.pos, data.size).has_point(scene._hover)
					var label: String = t.home_name(b) if selected or hovered or it.tex == null else ""
					var badge: String = " (예비)" if t.is_pending_site(b) else " (%d초)" % t.build_minutes_left(b) if b.days_left > 0 else (" Lv%d" % b.get("level", 1) if data.max_level > 1 and b.get("level", 1) > 1 else "")
					if label + badge != "":
						tags.append([rect.position + Vector2(1, 1), (label + badge).strip_edges(), Color.WHITE])
					if b.id == "smithy" and not t.is_build_site(b) and not t.orders.is_empty():  # 대장간 제작 중 (C-273): 영주 집 위 연구 막대와 같은 모양
						_draw_order_badge(t.orders, _draw_work_bar(rect, t.order_progress(scene.order_end())))
				"ruin":
					var r: Dictionary = it.ruin
					_draw_item(it, Color(1, 1, 1, alpha * (1.0 - hidden)))
					var mark: String = "" if t.searches_left(r.id) > 0 else " (빈)"
					if scene._selected_ruin == r.id or mark != "" or Rect2i(Vector2i(r.x, r.y), Vector2i(it.size)).has_point(scene._hover):
						tags.append([(it.rect as Rect2).position + Vector2(1, 1), "폐허" + mark, Color(0.9, 0.85, 0.75)])
				"crossroad":
					if fx.is_empty() or float(fx.cross) > 0.0:
						var lit := Color(1, 1, 1, alpha)
						if it.size == SIGN_CELLS and scene.departure_shown():  # 나갈 시간: 이정표는 밤 색을 되돌려 제 색으로 (C-253)
							var sky: Color = modulate
							lit = Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2), alpha)
						_draw_item(it, lit)
					if it.tex != null and it.size.x > 2.0 and (t.map.portal_rect().has_point(scene._hover) or (t.map.sign_rect().has_point(scene._hover) and t.building_at(scene._hover).is_empty())):
						tags.append([(it.rect as Rect2).position + Vector2(1, -12), "갈림길 → 밤 사냥", Color(1.0, 0.88, 0.6)])
				"bell":
					if fx.is_empty() or float(fx.cross) > 0.0:
						_draw_item(it, Color(1, 1, 1, alpha))
					if t.map.bell_rect().has_point(scene._hover) and t.gate.waiting() == 0:  # 기다리는 사람이 있으면 사람 층이 이름표를 늘 띄움
						tags.append([(it.rect as Rect2).position + Vector2(1, -12), "면접 종 (기다리는 사람 없음)", Color(1.0, 0.88, 0.6)])
				"portal":
					_draw_item(it, Color(1, 1, 1, alpha))
					if Rect2(it.pos, it.size).has_point(Vector2(scene._hover)):
						tags.append([(it.rect as Rect2).position + Vector2(1, 1), "포탈 → 사냥 맵", Color(0.85, 0.75, 1.0)])
				"castle":
					var build: float = float(fx.get("house", 1.0)) if not fx.is_empty() else 1.0
					if build > 0.0 and build < 1.0:  # 승급 연출 (C-308): 비계 → 헐기 → 쌓기. 짓는 동안 창 불빛 · 연구 막대는 숨김
						HouseBuildFx.draw(self, PixelArt.td_building(lord_house_art(t, int(fx.from))), it.tex, cell_rect(it.pos, it.size), s, build, alpha)
						if HouseBuildFx.lights_on(build):
							NightLights.draw(self, it.tex, it.rect, alpha)
						sprites.append(entry)
						continue
					_draw_item(it, Color(1, 1, 1, alpha))
					NightLights.draw(self, it.tex, it.rect, alpha)  # 밤 창 불빛
					if board_hover and scene._mode == Mode.SELECT:  # 눌리는 표시 (C-336): 게시판 테두리 + 이름표
						var board: Rect2 = board_rect(t)
						draw_rect(board, Color(1.0, 0.85, 0.3, 0.9), false, 2.0)
						tags.append([board.position + Vector2(1, -15), "의뢰 게시판", Color(1.0, 0.88, 0.6)])
					if t.research.current != "":  # 지하 연구 중 (C-154): 영주 집 위 작은 진행 막대
						_draw_research_badge(ResearchLogic.data(t.research.current), _draw_work_bar(it.rect, t.research.progress()))
			sprites.append(entry)
		if not fx.is_empty() and not far:
			_draw_reveal(t, fx, view)
		# 4. 고른 것 테두리 (바닥 사각형, 그림 위에)
		var gold := Color(1.0, 0.85, 0.3)
		if scene._castle_selected:
			draw_rect(cell_rect(Vector2(castle.position), Vector2(castle.size)), gold, false, 3.0)
		var sel: Dictionary = t.by_uid(scene._selected_uid)
		if not sel.is_empty():
			draw_rect(cell_rect(Vector2(sel.pos), Vector2(TerritoryLogic.building_data(sel.id).size)), gold, false, 3.0)
		if scene._selected_ruin != "":
			var r: Dictionary = t.map.ruin(scene._selected_ruin)
			if not r.is_empty():
				draw_rect(cell_rect(Vector2(r.x, r.y), Vector2(TerritoryLogic.building_data(r.building).size)), gold, false, 3.0)
		if scene.storage_overlay_on():
			_draw_storage_overlay(t)
		# 5. 지을 자리 미리 보기: 바닥 (초록·빨강) + 반투명 건물
		if scene._mode == Mode.BUILD and scene._hover.x >= 0:
			var data: BuildingData = TerritoryLogic.building_data(scene._build_id)
			var ok: bool = t.place_block_reason(scene._build_id, scene._hover) == ""
			draw_rect(cell_rect(Vector2(scene._hover), Vector2(data.size)), Color(0.3, 1.0, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.3, 0.45))
			var tex: Texture2D = PixelArt.td_building(data.id)
			if tex != null:
				draw_texture_rect(tex, sprite_rect(tex, Vector2(scene._hover), Vector2(data.size)), false, Color(1, 1, 1, 0.55))
			if ok:
				_draw_cost_line(t, data, cell_rect(Vector2(scene._hover), Vector2(data.size)))
		# 5-0. 옮길 자리 미리 보기 (C-072): 짓기와 같은 그림자 (초록 · 빨강)
		if not moving.is_empty() and scene._hover.x >= 0:
			var mdata: BuildingData = TerritoryLogic.building_data(moving.id)
			var mok: bool = t.move_block_reason(int(moving.uid), scene._hover) == ""
			draw_rect(cell_rect(Vector2(scene._hover), Vector2(mdata.size)), Color(0.3, 1.0, 0.4, 0.35) if mok else Color(1.0, 0.3, 0.3, 0.45))
			var mtex: Texture2D = PixelArt.td_level(mdata.id, int(moving.get("level", 1)))  # 지금 단계 모습으로 (C-251)
			if mtex != null:
				draw_texture_rect(mtex, sprite_rect(mtex, Vector2(scene._hover), Vector2(mdata.size)), false, Color(1, 1, 1, 0.55))
		# 5-1. 철거 (C-059): 커서 아래 나무 · 돌 칸 · 잔해를 밝게 (누르면 바로 치움)
		var aim: Vector2i = pick_hover if pick_hover.x >= 0 else scene._hover  # 밝은 것 = 눌리는 것 (보이는 나무 그림을 가리켜도, C-234)
		if scene._mode == Mode.DEMOLISH and aim.x >= 0 and t.building_at(aim).is_empty():
			var ruin: Dictionary = t.ruin_at(aim)
			if not ruin.is_empty():
				var rr: Rect2i = t.ruin_rect(ruin)
				draw_rect(cell_rect(Vector2(rr.position), Vector2(rr.size)), Color(1.0, 0.6, 0.4, 0.35))
			elif t.ground(aim) in ["F", "R"]:
				draw_rect(thing_rect(t, aim), Color(0.55, 1.0, 0.45, 0.45) if t.ground(aim) == "F" else Color(1.0, 0.85, 0.45, 0.45))
		if scene._mode == Mode.DEMOLISH and scene._box_from.x >= 0:
			_draw_clear_box(t)
		# 5-2. 도로 줄 그림자 (C-040 · C-089)
		if scene._mode == Mode.ROAD and scene._hover.x >= 0:
			_draw_road_preview(t)
		# 6. 글자 (맨 위)
		for tag in tags:
			_tag(tag[0], tag[1], tag[2])

	## 솟는 것 하나의 화면 사각형: 건물류는 바닥 왼쪽 아래 기준, 나무·바위는 2×2칸 가운데 아래
	func _item_rect(it: Dictionary) -> Rect2:
		var tex: Texture2D = it.tex
		if tex == null:
			var foot: Rect2 = cell_rect(it.pos, it.size)
			return Rect2(foot.position - Vector2(0, zoom_px * 0.5), foot.size + Vector2(0, zoom_px * 0.5))
		if String(it.kind) == "object":
			var size_px: Vector2 = Vector2(tex.get_size()) * art_scale() * float(it.get("shrink", 1.0))  # 캐는 중인 칸은 작아짐 (C-025)
			var foot: Rect2 = cell_rect(it.pos, it.size)  # 2×2칸 가운데 아래 (C-234)
			return Rect2(Vector2(foot.get_center().x - size_px.x / 2.0, foot.position.y + zoom_px * 1.9 - size_px.y), size_px)
		return sprite_rect(tex, it.pos, it.size)

	## 바닥 w×h칸에 서는 그림 하나 (없으면 색 상자)
	func _draw_item(it: Dictionary, tint: Color) -> void:
		if it.tex == null:
			draw_rect(it.rect, it.fallback * tint)  # 색 · 투명도 둘 다 곱함 (흰색이면 그대로)
		else:
			draw_texture_rect(it.tex, it.rect, false, tint)

	## 그림 위에 읽히게: 검은 바탕 + 작은 글자
	func _tag(pos: Vector2, text: String, color: Color) -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(pos, Vector2(w + 4, 14)), Color(0, 0, 0, 0.6))
		draw_string(font, pos + Vector2(2, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)

	## Tab 현황 (C-042 · C-059): 생산 건물은 만드는 것 + 「창고 가득」 · 「원료 없음」(주황), 식당 · 빵집은 음식 n/n
	func _draw_storage_overlay(t: TerritoryLogic) -> void:
		var lg: Logistics = t.logistics
		var font: Font = ThemeDB.fallback_font
		for b in t.buildings:
			if b.days_left != 0:
				continue
			var data: BuildingData = TerritoryLogic.building_data(b.id)
			var lines: Array[Array] = []  # [아이콘 id, 글, 색]
			if Kitchen.is_kitchen(b):  # 음식 n/목표 (C-130)
				var dish_goal: int = t.kitchen.target(b)
				var dish_n: int = t.kitchen.store_total(int(b.uid))
				lines.append(["food", "음식 %d/%d" % [dish_n, dish_goal], Color(1.0, 0.65, 0.3) if dish_goal == 0 else Color.WHITE])
			var out_res: String = lg.produce_res(b)
			if out_res != "":
				var stop: String = lg.stop_reason(b)
				var text: String = {"full": "창고 가득", "input": "원료 없음", "held": "공사 몫 남김", "order": "다 채움" if lg.is_keep(b) and lg.keep_of(out_res) > 0 else "주문 끝"}.get(stop, "%s %d/%d" % [TerritoryLogic.resource_name(out_res), lg.stock(out_res), lg.capacity(out_res)])
				lines.append([out_res, text, Color(1.0, 0.65, 0.3) if stop != "" else Color.WHITE])
			if lines.is_empty():
				continue
			var top: Vector2 = cell_to_screen(Vector2(b.pos) + Vector2(float(data.size.x) / 2.0, 0.0))
			var w: float = 0.0
			for line: Array in lines:
				w = maxf(w, font.get_string_size(String(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
			var box := Rect2(top - Vector2((w + 24.0) / 2.0, 16.0 * lines.size() + 8.0), Vector2(w + 24.0, 16.0 * lines.size() + 4.0))
			draw_rect(box, Color(0.06, 0.05, 0.08, 0.85))
			draw_rect(box, Color(0.85, 0.7, 0.35, 0.8), false, 1.0)
			for i in lines.size():
				var y: float = box.position.y + 2.0 + 16.0 * i
				var tex: Texture2D = PixelArt.icon(String(lines[i][0])) if String(lines[i][0]) != "" else null
				if tex != null:
					draw_texture_rect(tex, Rect2(box.position.x + 3.0, y, 14.0, 14.0), false)
				draw_string(font, Vector2(box.position.x + 20.0, y + 12.0), String(lines[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lines[i][2])


class PeopleLayer extends Control:
	const RACE_COLORS: Dictionary = {"human": Color(0.95, 0.85, 0.65), "dwarf": Color(0.85, 0.55, 0.3), "werewolf": Color(0.55, 0.7, 0.95)}
	## 짐·더미 색
	const RES_COLORS: Dictionary = {"wood": Color(0.6, 0.4, 0.2), "stone": Color(0.62, 0.62, 0.66), "steel": Color(0.45, 0.55, 0.7), "ore": Color(0.5, 0.42, 0.4),
		"food": Color(0.85, 0.75, 0.3), "herb": Color(0.4, 0.75, 0.35), "mushroom": Color(0.7, 0.45, 0.6), "hide": Color(0.7, 0.55, 0.4)}
	var scene: Node
	var _time: float = 0.0
	## 일하는 몸짓 시계 (C-012 배속을 조금 따라감, 일시정지면 멈춤)
	var _work_time: float = 0.0
	## 마지막으로 그린 자리: "p:<id>" · "g:<id>" → 화면 좌표
	var _spots: Dictionary = {}
	## 누르는 자리 (C-276): 열쇠 → {box 몸 네모, y 발, behind 건물 뒤에 가려짐} · 이번에 그린 사람의 가려짐 (_person이 적음)
	var _bodies: Dictionary = {}
	var _behind: Dictionary = {}
	## _bodies를 적을 때의 카메라 자리: 그 뒤 카메라가 움직였으면 그만큼 옮겨서 봄
	var _bodies_origin: Vector2 = Vector2.ZERO
	## 머리 위 아이콘 (C-158): 영지민 id → ResidentBook.head_icon. 기분 계산이 무거워 0.5초마다 다시 구함
	var _heads: Dictionary = {}
	var _heads_at: float = -1.0


	func _process(delta: float) -> void:
		_time += delta
		_step_t = delta
		if scene._speed > 0 and not scene._day_done:
			_work_time += delta * (1.0 + 0.25 * (scene._speed - 1))
		queue_redraw()

	# ── 서는 자리 · 보는 쪽 (겹치지 않게) ──────────────────────

	## 한 사람이 차지하는 자리 (칸, 발 기준): 큰 머리까지
	const BODY_BOX := Rect2(-0.56, -1.75, 1.12, 1.8)
	## 비켜설 자리 후보 (칸, 가까운 순)
	static var _nudges: Array[Vector2] = []
	var _step_t: float = 0.0
	## "p:<id>" → {at 지난 자리, off 아직 덜 옮긴 거리, mode, look, flip, moving}
	var _moves: Dictionary = {}
	## 서 있는 사람의 비켜선 자리: 열쇠 → {base, at}. 0.25초마다 다시 봄
	var _stands: Dictionary = {}
	var _stands_at: float = -1.0

	static func _nudge_list() -> Array[Vector2]:
		if _nudges.is_empty():
			for y in range(-3, 5):
				for x in range(-7, 8):
					_nudges.append(Vector2((x + (0.5 if y % 2 != 0 else 0.0)) * 1.2, y * 0.95))
			_nudges.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() + (0.4 if a.y < 0.0 else 0.0) < b.length() + (0.4 if b.y < 0.0 else 0.0))
		return _nudges

	## 서 있는 사람들을 서로 (일하는 사람 · 소품과도) 안 겹치게 비켜 세움. rows = [{key, at}], taken = 이미 찬 자리
	func _spread(rows: Array[Dictionary], taken: Array[Rect2]) -> void:
		var again: bool = _time - _stands_at >= 0.25 or _stands_at < 0.0
		var wait: Array[Dictionary] = []
		if again:
			_stands_at = _time
			var keys: Dictionary = {}
			for e in rows:
				keys[e.key] = true
			for key: String in _stands.keys():
				if not keys.has(key):
					_stands.erase(key)
		for e in rows:
			var old: Dictionary = _stands.get(e.key, {})
			if old.is_empty() or (old.base as Vector2).distance_to(e.at) > 0.05:
				wait.append(e)
			elif again and _blocked(old.at, taken):
				wait.append(e)
			else:
				e.at = old.at
				taken.append(Rect2(e.at + BODY_BOX.position, BODY_BOX.size))
		for e in wait:
			var base: Vector2 = e.at
			for d in _nudge_list():
				var to: Vector2 = base + d
				if (d == Vector2.ZERO or scene._t.logistics.walkable(Vector2i(to.floor()))) and not _blocked(to, taken):
					e.at = to
					break
			_stands[e.key] = {"base": base, "at": e.at}
			taken.append(Rect2(e.at + BODY_BOX.position, BODY_BOX.size))

	static func _blocked(at: Vector2, taken: Array[Rect2]) -> bool:
		var box := Rect2(at + BODY_BOX.position, BODY_BOX.size).grow(-0.05)
		for r in taken:
			if r.intersects(box):
				return true
		return false

	## 그림 자리를 부드럽게: 일 · 서기 · 걷기가 바뀌어 자리가 튀면 걸어서 옮겨 감. 움직인 쪽으로 보는 쪽도 정함
	func _glide(key: String, at: Vector2, mode: String) -> Dictionary:
		var m: Dictionary = _moves.get(key, {})
		if m.is_empty():
			m = {"at": at, "to": at, "off": Vector2.ZERO, "mode": mode, "look": PixelArt.Look.DOWN, "flip": 1.0, "moving": false}
			_moves[key] = m
		if m.mode != mode or (mode != "walk" and at.distance_to(m.to) > 0.01):
			m.off = m.at - at
			if (m.off as Vector2).length() > 9.0:  # 아주 먼 곳 (새 아침 · 빨리 감기): 바로 그 자리에
				m.off = Vector2.ZERO
		m.mode = mode
		m.to = at
		if scene._speed > 0:  # 일시정지면 그림도 그 자리에 (C-244), 시간이 흐르면 이어서
			m.off = (m.off as Vector2).move_toward(Vector2.ZERO, _step_t * (2.2 * scene._speed + (m.off as Vector2).length() * 1.2))
		var now: Vector2 = at + m.off
		var d: Vector2 = now - m.at
		m.at = now
		m.moving = (m.off as Vector2).length() > 0.03 or (mode == "walk" and d.length() > 0.0005)
		if d.length() > 0.0005 and d.length() < 3.0:
			if absf(d.x) >= absf(d.y) * 0.8:
				m.look = PixelArt.Look.SIDE
				m.flip = signf(d.x)
			else:
				m.look = PixelArt.Look.DOWN if d.y > 0.0 else PixelArt.Look.UP
				m.flip = 1.0
		return m

	static func _face(m: Dictionary, look: int, flip: float = 1.0) -> void:
		m.look = look
		m.flip = flip

	## 일하는 대상 쪽을 봄 (대상 크기에 맞춰 옆 · 위 · 아래)
	static func _face_target(m: Dictionary, act: Dictionary) -> void:
		var half: Vector2 = act.get("half", Vector2(0.5, 0.5))
		var d: Vector2 = (act.at as Vector2) - (m.at as Vector2) + Vector2(0, 0.0)
		var over: Vector2 = Vector2(absf(d.x), absf(d.y)) - half
		if over.x >= over.y:
			_face(m, PixelArt.Look.SIDE, -1.0 if d.x < 0.0 else 1.0)
		else:
			_face(m, PixelArt.Look.UP if d.y < 0.0 else PixelArt.Look.DOWN)

	## 가만히 서 있을 때: 몇 초마다 다른 쪽을 둘러봄
	func _look_around(m: Dictionary, salt: int) -> void:
		if scene._speed <= 0:
			return
		var k: int = absi(hash(salt * 31 + int(_time / 3.0 + salt * 0.37))) % 5
		if k == 0 or k == 1:
			_face(m, PixelArt.Look.SIDE, -1.0 if k == 0 else 1.0)
		else:
			_face(m, PixelArt.Look.DOWN)

	## 그릴 사람 줄의 정렬 · 흔들림 번호: 영지민 = id, 동료 = 키로 만든 수 (C-230: 동료 id h1은 숫자가 아님)
	static func _row_salt(row: Dictionary) -> int:
		return int(row.salt) if row.has("salt") else int(row.p.id)

	## 지금 고른 사람 (「p:<id>」 · 「h:<id>」, 없으면 "")
	var _selected_key: String = ""
	## 고른 사람의 ♥ 상대 id (C-256, 0 = 없음) · 이번에 그린 영지민 자리 (칸) · 쌍 → 마지막 하트 시각 · 떠 있는 하트 [{at 칸, start}]
	var _bond_other: int = 0
	var _person_at: Dictionary = {}
	var _bond_last: Dictionary = {}
	var _bond_hearts: Array[Dictionary] = []
	## ♥인 쌍 (머리 위 아이콘과 같이 0.5초마다 다시 구함)
	var _bond_pairs: Array = []

	## 하트 도형 (festival_fx와 같은 모양)
	func _heart(center: Vector2, r: float, color: Color) -> void:
		if r <= 0.5 or color.a <= 0.0:
			return
		var pts := PackedVector2Array()
		for i in 24:
			var a: float = i * TAU / 24.0
			pts.append(center + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 16.0)
		draw_colored_polygon(pts, color)

	## ♥인 둘이 가까이 있으면 둘 사이 위로 하트가 떠올랐다 사라짐 (C-256). 시계가 멈춰 있으면 새로 안 띄움
	func _draw_bond_hearts(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var r: TerritoryRules = t.rules
		if scene._speed > 0 and not scene._day_done:
			for pair: Array in _bond_pairs:
				if not (_person_at.has(int(pair[0])) and _person_at.has(int(pair[1]))):
					continue
				var a: Vector2 = _person_at[int(pair[0])]
				var b: Vector2 = _person_at[int(pair[1])]
				var key: String = "%d-%d" % [pair[0], pair[1]]
				if a.distance_to(b) <= r.bond_heart_near and (not _bond_last.has(key) or _time - float(_bond_last[key]) >= r.bond_heart_every):
					_bond_last[key] = _time
					_bond_hearts.append({"at": (a + b) / 2.0, "start": _time})
		var keep: Array[Dictionary] = []
		for h in _bond_hearts:
			var k: float = (_time - float(h.start)) / r.bond_heart_seconds
			if k >= 1.0:
				continue
			keep.append(h)
			var at: Vector2 = grid.cell_to_screen((h.at as Vector2) - Vector2(0, 0.6 * k)) - Vector2(0, cs * 2.0)
			_heart(at, cs * 0.4 * 0.5, Color(CozyTheme.ROSE, 1.0 - k))
		_bond_hearts = keep

	## 이름 있는 동료 한 명 (C-230): 자기 걷기 시트로 걷는 쪽을 보고, 서 있으면 가끔 둘러봄. 일하는 팔 몸짓 · 머리 위 아이콘은 없음
	func _draw_town_hunter(row: Dictionary, grid: GridView, cs: float) -> void:
		var move: Dictionary = row.move
		var salt: int = int(row.salt)
		if not move.moving:
			_look_around(move, salt)
		var foot: Vector2 = grid.cell_to_screen(move.at)
		if move.moving and scene._speed > 0:
			foot.y -= absf(sin(_time * 9.0 + salt)) * cs * 0.06
		if String(row.key) == _selected_key:  # 고른 동료 (C-249): 영지민과 같은 표시
			_pick_ring(foot, cs)
		var tex: Texture2D = PixelArt.hunter(row.hunter)
		if row.has("spar") and not move.moving and SparMotion.COLORS.has(String(row.hunter.get("named", ""))):  # 대련 (C-294)
			_face(move, PixelArt.Look.SIDE, row.spar.flip)
			SparMotion.draw(self, tex, String(row.hunter.named), foot, cs / 16.0, row.spar, _work_time)
			_behind[String(row.key)] = false
			_spots[row.key] = foot - Vector2(0, cs * 1.0)
			_mark_body(String(row.key), foot, cs)
			return
		_person(tex, foot, cs, Color.WHITE, move.at, move.flip, move.look, _walk_frame(move, salt), String(row.key))
		if scene._t.day_scenes.mate_uid(String(row.hunter.id)) != 0:  # 동료의 낮 (C-309): 자기 물건을 들고 있음
			DaySceneUi.draw_prop(self, String(scene._t.day_scenes.mate_info().prop), foot, cs, _work_time, float(move.flip))
		_spots[row.key] = foot - Vector2(0, cs * 1.0)
		_mark_body(String(row.key), foot, cs)

	## 걸음 칸 (시트): 서기 · 걸음 1 · 서기 · 걸음 2
	func _walk_frame(m: Dictionary, salt: int) -> int:
		if not m.moving or scene._speed <= 0:
			return 0
		return [1, 0, 2, 0][int(_time * 8.0 + salt) % 4]

	## 이 화면 자리의 사람 (맨 앞, "" = 없음). over = 건물 · 영주 집 · 잔해의 칸이나 그림 위인가 → 건물 뒤에 가려진 사람은 뺌 (C-276)
	func hit(pos: Vector2, over: bool = false) -> String:
		var best: String = ""
		var best_y: float = -INF
		pos += _bodies_origin - scene._grid.origin
		for key: String in _bodies:
			var b: Dictionary = _bodies[key]
			if (b.box as Rect2).has_point(pos) and not (over and b.behind) and float(b.y) > best_y:
				best = key
				best_y = float(b.y)
		return best

	## 누르는 자리 (C-276): 몸 그림 (폭 18 · 키 25 도트) + 1도트. 손에 든 도구 · 소품은 빼서 그쪽은 건물이 눌림
	func _mark_body(key: String, foot: Vector2, cs: float) -> void:
		var k: float = cs / 16.0
		var size: Vector2 = BODY_DOTS * k
		_bodies[key] = {"box": Rect2(foot - Vector2(size.x / 2.0, size.y), size).grow(k), "y": foot.y, "behind": bool(_behind.get(key, false))}

	## 고른 사람 발밑 고리
	func _pick_ring(foot: Vector2, cs: float, color: Color = Color(1.0, 0.85, 0.3)) -> void:
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, cs * 0.6, 0, TAU, 24, color, 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## 지금 분이 얼마나 지났나 (0~1): 낮 시계(_minute, 실수) − 로직이 돈 분. 일시정지면 그대로, 2배속이면 2배로 흐름 (C-012)
	func _frac() -> float:
		return clampf(scene._minute - TerritoryHud.DAY_START - scene._t.minute, 0.0, 1.0)

	## 칸 사이를 같은 속도로 미끄러지는 자리 (로직 칸은 그대로, 그림만 보간, C-012)
	## 줄 서는 자리 (C-213): 문에서 오른쪽으로 한 사람씩, 여섯 명마다 아랫줄. 막힌 땅이면 문 앞
	func _queue_spot(lg: Logistics, agent: Dictionary, at: Vector2) -> Vector2:
		var rank: int = lg.queue_rank(agent)
		var spot: Vector2 = at + Vector2(1.2 + 0.9 * (rank % 6), 0.9 * (rank / 6))
		return spot if lg.walkable(Vector2i(spot.floor())) else at

	func _walk_pos(agent: Dictionary) -> Vector2:
		return scene._t.logistics.draw_pos(agent, _frac())

	## 걸을 때 위아래로 통통 (화면 픽셀, 쉬면 0)
	func _bob(agent: Dictionary, salt: int, cs: float) -> Vector2:
		if agent.is_empty() or not scene._t.logistics.is_walking(agent) or scene._speed <= 0 or scene._day_done:
			return Vector2.ZERO
		return Vector2(0, -absf(sin(_time * 9.0 + salt)) * cs * 0.08)

	## 자는 집 (C-188): 지붕 위로 떠오르는 z (창 불은 꺼짐)
	func _draw_sleepers(t: TerritoryLogic, grid: GridView, cs: float, sleepers: Dictionary) -> void:
		for uid: int in sleepers:
			var b: Dictionary = t.by_uid(uid)
			if b.is_empty():
				continue
			var size: Vector2 = Vector2(TerritoryLogic.building_data(b.id).size)
			var top: Vector2 = grid.cell_to_screen(Vector2(b.pos) + Vector2(size.x * 0.7, 0))
			for i in 3:
				var k: float = fmod(_time * 0.4 + i / 3.0 + uid * 0.17, 1.0)
				draw_string(ThemeDB.fallback_font, top + Vector2(k * cs * 0.6, -k * cs * 1.3), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11 + k * 7), Color(0.92, 0.94, 1.0, sin(k * PI)))

	## 영지민 혼잣말 말풍선 (2026-12-09): 머리 위 흰 상자 + 꼬리, 끝나기 전 0.5초 동안 옅어짐
	func _draw_bubbles(cs: float) -> void:
		var font: Font = ThemeDB.fallback_font
		var size: int = 12
		var placed: Array[Rect2] = []  # 가까이 선 사람끼리 겹치면 위로 쌓음
		for b: Dictionary in scene._bubbles:
			var key: String = String(b.get("key", "p:%d" % int(b.pid)))
			if not _spots.has(key):
				continue
			var alpha: float = clampf(float(b.left) / 0.5, 0.0, 1.0)
			var text_size: Vector2 = font.get_string_size(String(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size)
			var tip: Vector2 = (_spots[key] as Vector2) - Vector2(0, cs * 1.25)
			var box := Rect2(tip + Vector2(-text_size.x / 2.0 - 7, -text_size.y - 10), Vector2(text_size.x + 14, text_size.y + 6))
			for i in 6:
				if not placed.any(func(r: Rect2) -> bool: return r.grow(1).intersects(box)):
					break
				box.position.y -= box.size.y + 3
			placed.append(box)
			if box.end.y < tip.y - 6:  # 위로 밀린 말풍선: 머리까지 가는 가는 줄
				draw_line(Vector2(tip.x, box.end.y), tip - Vector2(0, 4), Color(0.2, 0.15, 0.1, 0.6 * alpha), 1.0)
			var style := StyleBoxFlat.new()
			style.bg_color = Color(1.0, 0.98, 0.92, 0.95 * alpha)
			style.border_color = Color(0.2, 0.15, 0.1, alpha)
			style.set_border_width_all(1)
			style.set_corner_radius_all(6)
			draw_style_box(style, box)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -4.5), tip + Vector2(5, -4.5), tip]), Color(1.0, 0.98, 0.92, 0.95 * alpha))
			draw_string(font, Vector2(box.position.x + 7, box.end.y - 6), String(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.15, 0.1, 0.08, alpha))

	func _draw() -> void:
		var t: TerritoryLogic = scene._t
		var grid: GridView = scene._grid
		var cs: float = grid.cell_size()
		var book: ResidentBook = t.book
		var lg: Logistics = t.logistics
		var gate: Vector2 = Vector2(lg.door(Logistics.CASTLE)) + Vector2(0.5, 0.5)
		_prune_fades()
		_draw_ground_marks(t, grid, cs)
		_draw_clear_marks(t, grid, cs)
		if not scene._day_done:
			DaySceneUi.draw_trail(self, grid, t.day_scenes, cs, _time)  # 발자국 (C-309)
		var cross: Rect2i = t.map.portal_rect()
		if scene.departure_shown() and not t.map.crossroads.is_empty() and scene._land_fx.is_empty():  # 나갈 시간 (C-253): 사람보다 먼저
			_draw_sign_glow(grid, cross, cs)
			_draw_sign_sparkles(grid, cross, cs)
		#_draw_veil_shade(t, grid, cs)  # C-019: 장막탑 그늘 꺼 둠
		_draw_props(t, grid, cs)
		_spots.clear()
		_bodies.clear()
		_bodies_origin = grid.origin
		_behind.clear()
		_selected_key = ""  # 고른 표시: 영지민 · 동료 (C-249) · 관리인 (C-276)
		for pair: Array in [["resident:", "p:"], ["hunter:", "h:"], ["sup:", "c:"]]:
			if scene._side_view.begins_with(pair[0]):
				_selected_key = String(pair[1]) + scene._side_view.substr(String(pair[0]).length())
		_person_at.clear()
		_bond_other = 0
		if _selected_key.begins_with("p:"):  # 고른 사람의 ♥ 상대 (C-256)
			_bond_other = int(t.life.bond_of(int(_selected_key.substr(2))).get("id", 0))
		if _time - _heads_at >= 0.5 or _heads_at < 0.0:
			_heads_at = _time
			_bond_pairs = t.life.bond_pairs()
			_heads.clear()
			for p in book.people:
				_heads[int(p.id)] = book.head_icon(p)
		var seats: Dictionary = _work_seats(t)  # C-179: 건물 uid → 그 건물 칸 영지민 id (일하는 자리 순서)
		_draw_work_buildings(t, grid, cs, seats)
		var sleepers: Dictionary = {}  # 집 uid → 자는 사람 수 (C-188)
		var rows: Array[Dictionary] = []  # 그릴 사람: 자리를 다 정한 뒤 뒤쪽(위)부터 그림
		var idle: Array[Dictionary] = []
		var taken: Array[Rect2] = []  # 이미 찬 자리 (일하는 사람 + 소품)
		for uid: int in seats:  # 감독 자리는 비워 둠
			if t.by_uid(uid).is_empty() or not WorkMotion.KIND.has(String(t.by_uid(uid).id)):
				continue
			for i in (seats[uid] as Array).size() + 1:
				var foot: Vector2 = WorkMotion.spot(t, uid, i, (seats[uid] as Array).size())
				var plan: Dictionary = WorkMotion.layout(String(t.by_uid(uid).id), uid, (seats[uid] as Array).size())
				if i < (plan.spots as Array).size() and String(t.by_uid(uid).id) != "fishing_hut":
					var box: Rect2 = plan.spots[i].box
					taken.append(Rect2(box.position + foot - (plan.spots[i].at as Vector2), box.size))
				else:
					taken.append(Rect2(foot + BODY_BOX.position, BODY_BOX.size))
		for p in book.people:
			var key: String = "p:%d" % p.id
			if book.asleep_inside(p):  # 집에 들어가 잠: 사람은 안 그리고 지붕 위 z
				sleepers[int(p.home)] = int(sleepers.get(int(p.home), 0)) + 1
				_moves.erase(key)
				continue
			var agent: Dictionary = lg.agents.get(key, {})
			var at: Vector2
			var mode: String = "stand"
			var seat_uid: int = _seat_uid(agent)
			if seat_uid != 0 and seats.has(seat_uid):  # 건물 앞 일하는 자리 (C-179): 문 앞 줄에 나란히
				var ids: Array = seats[seat_uid]
				at = WorkMotion.spot(t, seat_uid, maxi(ids.find(int(p.id)), 0), ids.size())
				mode = "seat"
			elif not agent.is_empty():
				at = _walk_pos(agent)
				if lg.queue_rank(agent) >= 0:  # 자리를 기다림 (C-213): 문 옆으로 온 순서대로 줄
					at = _queue_spot(lg, agent, at)
				if not (agent.path as Array).is_empty():
					mode = "walk"
				elif not lg.action(agent).is_empty():  # 짓기 · 치우기
					mode = "work"
					taken.append(Rect2(at + BODY_BOX.position, BODY_BOX.size))
			else:  # 낮에 일 안 함 (밤 근무·쉬기·쓰러짐·일자리 없음): 집 앞
				var home: Vector2 = gate if p.home == 0 else Vector2(lg.door(int(p.home))) + Vector2(0.5, 0.5)
				if p.home == 0 and int(p.get("stand", 0)) != 0 and not t.by_uid(int(p.stand)).is_empty():  # 첫 건축공 토빈: 건축소 앞 (C-076)
					home = Vector2(lg.door(int(p.stand))) + Vector2(0.5, 0.5)
				at = home
			var ring: Vector2 = _festival_spot(t, p, at)  # 광장 축제 (C-068): 광장 둘레에 둥글게
			var dancing: bool = ring.x > -9000.0
			if not dancing and t.wages.striking(p):  # 태업 (C-186): 광장에 모여 섬
				at = _strike_spot(t, p, at)
				mode = "walk"
			if dancing:
				at = ring
				mode = "walk"
			var row: Dictionary = {"key": key, "p": p, "agent": agent, "at": at, "mode": mode, "seat": seat_uid, "dancing": dancing}
			rows.append(row)
			if mode == "stand":
				idle.append(row)
		var ring_keys: Array[String] = lg.sparring()
		var ring_yard: Dictionary = lg.spar_yard()
		for key: String in lg.agents:  # 이름 있는 동료 (C-230): 낮에 쉬면 돌아다니고, 낮 일이 있으면 그 자리 둘레를 오감 (C-290)
			if not key.begins_with("h:"):
				continue
			var hagent: Dictionary = lg.agents[key]
			if scene._leaving_ids.has(String(hagent.who.id)):  # 출정 연출 (C-279): 걸어 나가는 그림은 DepartureFx가 그림
				continue
			var hrow: Dictionary = {"key": key, "hunter": hagent.who, "agent": hagent, "at": _walk_pos(hagent), "mode": "walk" if not (hagent.path as Array).is_empty() else "stand",
				"salt": 7919 + absi(key.hash()) % 997}
			var turn: int = ring_keys.find(key)
			if turn >= 0:  # 대련장 안에서 대련 (C-294)
				hrow["spar"] = SparMotion.place(turn, ring_keys.size(), t.minute)
				hrow.at = Vector2(ring_yard.pos) + (hrow.spar.at as Vector2)
				hrow.mode = "seat"
			rows.append(hrow)
			if hrow.mode == "stand":
				idle.append(hrow)
		_spread(idle, taken)
		for row in rows:
			row["move"] = _glide(row.key, row.at, row.mode)
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.move.at.y) < float(b.move.at.y) or (float(a.move.at.y) == float(b.move.at.y) and _row_salt(a) < _row_salt(b)))
		for row in rows:
			if row.has("hunter"):
				_draw_town_hunter(row, grid, cs)
				continue
			var p: Dictionary = row.p
			var key: String = row.key
			var agent: Dictionary = row.agent
			var seat_uid: int = row.seat
			var dancing: bool = row.dancing
			var move: Dictionary = row.move
			var at: Vector2 = move.at
			var act: Dictionary = {} if move.moving and row.mode != "walk" else lg.action(agent)
			var slot: int = maxi((seats.get(seat_uid, []) as Array).find(int(p.id)), 0)  # 자리마다 다른 일 (C-179)
			var guest: String = lg.guest_stage(int(p.id))
			var eats: bool = row.mode == "stand" and not move.moving and guest == "eat" and (lg.eating(int(p.id)) or String(t.by_uid(int(agent.task.uid)).get("id", "")) == "tavern")
			if dancing and scene._plaza().size() > 0:
				_face_target(move, {"at": t.center_of(scene._plaza()), "half": Vector2.ZERO})
			elif act.has("half"):
				_face_target(move, act)
			elif row.mode == "seat" and not move.moving:
				var plan: Dictionary = WorkMotion.layout(String(t.by_uid(seat_uid).id), seat_uid, (seats[seat_uid] as Array).size())
				if String(t.by_uid(seat_uid).id) == "fishing_hut":
					_face(move, PixelArt.Look.SIDE)
				else:
					_face(move, plan.spots[slot].look, plan.spots[slot].flip)
			elif eats:
				_face(move, PixelArt.Look.DOWN if int(p.id) % 3 == 0 else PixelArt.Look.SIDE, 1.0 if int(p.id) % 3 == 1 else -1.0)
			elif not move.moving and act.is_empty():
				_look_around(move, int(p.id))
			var foot: Vector2 = grid.cell_to_screen(at)
			if move.moving and scene._speed > 0:
				foot.y -= absf(sin(_time * 9.0 + int(p.id))) * cs * 0.06
			var pos: Vector2 = foot + (_work_dip(act, p.id, cs, foot) if WorkMotion.kind_of(act) == "" else Vector2.ZERO)  # 발 자리
			if dancing and scene._speed > 0:
				pos.y -= absf(sin(_time * 4.0 + p.id)) * cs * 0.06
			var color: Color = Color.WHITE.lerp(RACE_COLORS.get(p.race, Color.WHITE), 0.2)  # 종족은 옅은 물빛 (C-178: 그림이 색이 많아 옅게)
			_person_at[int(p.id)] = at
			if "p:%d" % int(p.id) == _selected_key or int(p.id) == _bond_other:  # 고른 사람 노랑 · 그 ♥ 상대 분홍 (C-256)
				_pick_ring(pos, cs, Color(1.0, 0.85, 0.3) if int(p.id) != _bond_other else Color(1.0, 0.45, 0.65))
			if WorkMotion.kind_of(act) != "":  # 일하는 모습 (C-179): 그 영지민 그림 + 팔 자세 · 도구 · 소품
				var tex: Texture2D = PixelArt.servant(p.id, String(p.get("gender", "")))
				var water: bool = WorkMotion.kind_of(act) != "rod" or String(act.get("b", "")) == "fishing_hut" or t.map.tile(Vector2i(at + Vector2(1.4, 0.6))) == "W"  # 낚시찌 자리
				WorkMotion.draw_worker(self, tex, foot, cs / 16.0, act, p.id, _work_time, color, water, slot, move.look, move.flip)
			elif eats:
				WorkMotion.draw_eater(self, PixelArt.servant(p.id, String(p.get("gender", ""))), foot, cs / 16.0, p.id, _work_time, color, move.look, move.flip)
			else:
				_work_tool(act, p.id, pos, cs, true)
				_person(PixelArt.servant(p.id, String(p.get("gender", ""))), pos, cs, color, at, move.flip, move.look, _walk_frame(move, int(p.id)), "p:%d" % p.id)
				_work_tool(act, p.id, pos, cs)
			_load(agent, pos, cs)
			var head: String = String(_heads.get(int(p.id), ""))
			if guest in ["wait", "eat"] and head in ["starving", "hungry"]:  # 먹으러 와 있는 사람은 배고픔 대신 시계 (C-213)
				head = ""
			if head in ["starving", "hungry"]:
				_hunger_mark(pos, cs, t.hunger_stage(p), false, p.id)
			elif head != "":
				_head_mark(pos, cs, head)
			if t.day_scenes.in_bet(int(p.id)):  # 일 내기 (C-309)
				DaySceneUi.draw_bet_tag(self, t.day_scenes, int(p.id), pos, cs)
			elif head != "":  # 머리 위 아이콘은 하나만 (C-158): 숟가락 · 배탈 · 다툼 · 「…」은 아이콘이 없을 때만
				pass
			elif int(p.id) == _bond_other:  # 고른 사람의 ♥ 상대 (C-256): 머리 위 작은 분홍 ♥
				_heart(pos + Vector2(0, -cs * 2.3), cs * 0.15, Color(1.0, 0.45, 0.65))
			elif guest == "wait":  # 자리를 기다림 (C-213): 머리 위 작은 시계
				var clock: Vector2 = pos + Vector2(0, -cs * 2.35)
				draw_circle(clock, cs * 0.2, Color(0.98, 0.95, 0.86))
				draw_arc(clock, cs * 0.2, 0, TAU, 16, Color(0.35, 0.25, 0.3), 1.5)
				draw_line(clock, clock + Vector2(0, -cs * 0.13), Color(0.35, 0.25, 0.3), 1.5)
				draw_line(clock, clock + Vector2(cs * 0.09, 0), Color(0.35, 0.25, 0.3), 1.5)
			elif lg.eating(int(p.id)) and not eats:  # 밥 먹으러 감 (C-024): 머리 위 숟가락
				draw_line(pos + Vector2(0, -cs * 2.45), pos + Vector2(0, -cs * 2.1), Color(0.9, 0.9, 0.95), 2.0)
				draw_circle(pos + Vector2(0, -cs * 2.5), cs * 0.09, Color(0.9, 0.9, 0.95))
			elif book.is_sick(p):  # 배탈 (C-024): 머리 위 초록 물결
				for i in 2:
					var y: float = -cs * (2.25 + 0.15 * i)
					draw_polyline(PackedVector2Array([pos + Vector2(-6, y), pos + Vector2(-2, y - 3), pos + Vector2(2, y), pos + Vector2(6, y - 3)]), Color(0.45, 0.9, 0.35), 2.0)
			if head != "":
				pass
			elif p.memories.any(func(m: Dictionary) -> bool: return m.key == "fight"):
				draw_string(ThemeDB.fallback_font, pos + Vector2(-3, -cs * 2.2), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.3, 0.3))
			elif book.idle_reason(p) in ["none", "no_seat"]:  # 쉬는 영지민 (일 없음 · 칸 없음): 머리 위 「…」 (screens.md ⑧-1)
				draw_string(ThemeDB.fallback_font, pos + Vector2(-6, -cs * 2.15), "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.9, 0.6))
			_spots[key] = pos - Vector2(0, cs * 1.0)  # C-178: 16×32 몸 가운데
			_mark_body(key, pos, cs)
		if t.day_scenes.hider_cell().x >= 0 and not scene._day_done:  # 숨어 살던 사람 (C-309)
			var hid: Vector2 = Vector2(t.day_scenes.hider_cell()) + Vector2(0.5, 0.5)
			var hid_foot: Vector2 = grid.cell_to_screen(hid)
			_person(DaySceneUi.hider_texture(t.day_scenes), hid_foot, cs, Color.WHITE, hid)
			draw_string(ThemeDB.fallback_font, hid_foot + Vector2(-3, -cs * 2.1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.85, 0.3))
			_mark_body("hider", hid_foot, cs)
		_draw_sleepers(t, grid, cs, sleepers)
		_draw_bond_hearts(t, grid, cs)
		WorkMotion.draw_pops(self, cs / 16.0, func(uid: int) -> Vector2:  # 생산 +n (C-179): 그 건물 첫 일꾼 머리 위
			if not seats.has(uid) or t.by_uid(uid).is_empty():
				return Vector2.INF
			return grid.cell_to_screen(WorkMotion.spot(t, uid, 0, (seats[uid] as Array).size())) - Vector2(0, cs * 2.3))
		_draw_bubbles(cs)
		# 구울: 잿빛. 일하는 구울은 건축 영지민처럼 걷고, 굶은 구울은 갈림길 옆
		for g in book.ghouls:
			var key: String = "g:%d" % g.id
			var agent: Dictionary = lg.agents.get(key, {})
			var at: Vector2 = _walk_pos(agent) if not agent.is_empty() else gate + Vector2(1.2 + 0.3 * (g.id % 3), 0.2)
			var gact: Dictionary = lg.action(agent)
			var gmove: Dictionary = _glide(key, at, "walk")
			if gact.has("half"):
				_face_target(gmove, gact)
			var pos: Vector2 = grid.cell_to_screen(at) + _bob(agent, g.id * 7, cs) + _work_dip(gact, g.id * 7, cs, grid.cell_to_screen(at))
			_work_tool(gact, g.id * 7, pos, cs, true)
			_person(PixelArt.character("ghoul"), pos, cs, Color.WHITE if g.fed else Color(0.6, 0.6, 0.6), at, gmove.flip, gmove.look, _walk_frame(gmove, int(g.id)), key)
			_work_tool(gact, g.id * 7, pos, cs)
			_load(agent, pos, cs)
			_spots[key] = pos - Vector2(0, cs * 0.75)
			_mark_body(key, pos, cs)
		# 감독하는 동료 (C-052 · C-074): 그 건물로 걸어가 앞에 서 있음. 머리 위 표시 없음 (제복 · 자기 도트로 알아봄)
		for key: String in lg.agents:
			if not key.begins_with("c:"):
				continue
			var agent: Dictionary = lg.agents[key]
			var unit_id: String = key.substr(2)
			var at: Vector2 = _walk_pos(agent)
			var cact: Dictionary = lg.action(agent)
			var cmode: String = "walk"
			if WorkMotion.at_building(cact) and seats.has(int(cact.uid)):  # 감독 (C-179): 일꾼 줄 오른쪽 끝에 섬
				var n: int = (seats[int(cact.uid)] as Array).size()
				at = WorkMotion.spot(t, int(cact.uid), n, n)
				cmode = "seat"  # 순시 (C-290)를 오갈 때 그 자리까지 미끄러지게
			var seed_n: int = unit_id.hash() % 97
			var move: Dictionary = _glide(key, at, cmode)
			if not move.moving:
				_look_around(move, seed_n)
			at = move.at
			var pos: Vector2 = grid.cell_to_screen(at)
			if move.moving and scene._speed > 0:
				pos.y -= absf(sin(_time * 9.0 + seed_n)) * cs * 0.06
			if key == _selected_key:
				_pick_ring(pos, cs)
			_person(PixelArt.overseer(unit_id, t.companions.get(unit_id, {})), pos, cs, Color.WHITE, at, move.flip, move.look, _walk_frame(move, seed_n), key)
			_spots[key] = pos - Vector2(0, cs * 0.75)
			_mark_body(key, pos, cs)
		_draw_resting_companions(t, grid, cs)
		_draw_bathers(t, grid, cs, gate)
		_draw_castle_thirst(t, grid, cs)
		_draw_festival_lanterns(t, grid, cs)
		if scene.departure_shown() and not t.map.crossroads.is_empty() and scene._land_fx.is_empty():
			_draw_torches(grid, cross, cs)
		if t.gate.waiting() > 0 and not scene._day_done and scene._land_fx.is_empty():
			scene._bell.draw_call_out(self, grid, t, cs, _time)  # 면접 종 위 「면접 n명」 (C-220)
		_draw_swamp(t, grid, cs)  # 보라 늪 · 마녀의 집 (C-018)
		# 갈림길 집사 세바스: 2026-12-09 지도에서 안 보이게 함 (다시 켤 때 아래 두 줄 주석 해제)
		#var sebas: Vector2 = gate + Vector2(0.9, 0.3)
		#_person(PixelArt.character("sebas"), grid.cell_to_screen(sebas), cs, Color.WHITE, sebas)
		#_draw_lord(t, grid, cs)  # C-019: 낮 영주 걷기 꺼 둠

	## 나갈 시간 (C-253): 이정표 둘레 금빛이 천천히 숨쉼
	func _draw_sign_glow(grid: GridView, cross: Rect2i, cs: float) -> void:
		var sky: Color = grid.modulate
		var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
		var foot: Vector2 = grid.cell_to_screen(Vector2(cross.position) + SIGN_POS + Vector2(SIGN_CELLS.x / 2.0, SIGN_CELLS.y))
		var box := Vector2(cs * 5.6, cs * 4.8)
		var a: float = 0.45 + 0.15 * sin(_time * TAU / 2.4)
		draw_texture_rect(LandArt.glow(), Rect2(foot - Vector2(0, cs * 1.5) - box / 2.0, box), false, Color(up.r, up.g * 0.86, up.b * 0.48, a))

	## 이정표 반짝이 (C-253): 자리 = signpost.png (40×48) 안의 도트 자리, 판자 가장자리
	const SPARK_POINTS: Array[Vector2] = [Vector2(6, 8), Vector2(34, 20), Vector2(16, 2), Vector2(8, 30), Vector2(30, 31), Vector2(22, 14), Vector2(36, 24), Vector2(12, 24)]
	const SPARK_SLOTS: int = 5
	const SPARK_GAP: float = 0.3    # 다음 별까지 (초)
	const SPARK_LIFE: float = 0.5   # 별 하나 (초)

	func _draw_sign_sparkles(grid: GridView, cross: Rect2i, cs: float) -> void:
		var tex: Texture2D = PixelArt.td_object("signpost")
		if tex == null:
			return
		var sky: Color = grid.modulate
		var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
		var corner: Vector2 = grid.sprite_rect(tex, Vector2(cross.position) + SIGN_POS, SIGN_CELLS).position
		var dot: float = cs / 16.0  # 그림의 도트 하나
		var turn: float = SPARK_GAP * SPARK_SLOTS
		for i in SPARK_SLOTS:
			var p: float = _time - i * SPARK_GAP
			var n: int = floori(p / turn)
			var age: float = p - n * turn
			if age >= SPARK_LIFE:
				continue
			var arm: int = roundi(1.0 + 2.0 * sin(PI * age / SPARK_LIFE))  # 팔 길이 1 → 3 → 1 도트
			var at: Vector2 = corner + SPARK_POINTS[posmod(n * 3 + i, SPARK_POINTS.size())] * dot
			for q in range(-arm, arm + 1):
				var col: Color = Color(1.0, 1.0, 0.94) if absi(q) <= 1 else Color(1.0, 0.88, 0.5)
				draw_rect(Rect2(at + Vector2(q, 0) * dot, Vector2(dot, dot)), col * up)
				draw_rect(Rect2(at + Vector2(0, q) * dot, Vector2(dot, dot)), col * up)

	## 갈림길 횃불 (C-210): 18:00 순서가 끝나면 켜짐. 지도 전체에 입힌 밤 색을 되돌려 곱해 불빛만 밝게
	func _draw_torches(grid: GridView, cross: Rect2i, cs: float) -> void:
		var sky: Color = grid.modulate
		var up := Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2))
		var frame: Texture2D = PixelArt.td_object("torch_%d" % (int(_time * 8.0) % 4))
		var flick: float = 0.9 + 0.1 * sin(_time * 9.0) * sin(_time * 5.3)
		var k: float = clampf((_time - scene._gate_flare_at) / 1.2, 0.0, 1.0)  # 켜지는 순간 화르륵 1.2초 (C-253)
		var burst: float = (1.0 - k) * (1.0 - k)
		var dot: float = cs / 16.0
		for x: float in [-2.7, 6.9]:  # 꺼진 횃불 그림 (-3.2 · 6.4)과 꼭 같이 옮김 (C-247)
			var foot: Vector2 = grid.cell_to_screen(Vector2(cross.position) + Vector2(x, 2.0))
			var flame: Vector2 = foot - Vector2(0, cs * 2.4)
			var glow: Vector2 = Vector2(cs * 9.0, cs * 7.0) * flick * (1.0 + 0.6 * burst)
			draw_texture_rect(LandArt.glow(), Rect2(flame - glow / 2.0, glow), false, Color(up.r, up.g * 0.62, up.b * 0.25, 0.42 + 0.15 * burst))
			if k < 1.0:  # 불티 6개: 위로 솟으며 옆으로 벌어지고 사라짐 (자리는 번호로)
				for i in 6:
					var side: float = (float(i) - 2.5) * 0.35 * (0.6 + 0.2 * float(i % 3))
					var at: Vector2 = flame + Vector2(side * cs * k, -cs * 2.0 * k * (0.7 + 0.1 * float(i % 4)))
					var spark := Color(1.0, 0.75, 0.35) * up
					spark.a = 1.0 - k
					draw_rect(Rect2(at, Vector2(dot, dot) * 2.0), spark)
			if frame != null:
				var ts: Vector2 = Vector2(frame.get_size()) * cs / 16.0
				draw_texture_rect(frame, Rect2(foot - Vector2(ts.x / 2.0, ts.y), ts), false, up)

	## 광장 축제 자리 (C-068): 모인 사람이 18:00부터 30분 동안 집 앞 → 광장 둘레로 걸어가고, 22:00부터 30분 동안 돌아감. 아니면 (-9999, -9999)
	func _festival_spot(t: TerritoryLogic, p: Dictionary, home: Vector2) -> Vector2:
		var none := Vector2(-9999, -9999)
		if not t.life.attending(p):
			return none
		var m: float = scene._minute - TerritoryHud.DAY_START
		var start: float = t.rules.dusk_minute
		var end: float = t.life.festival_end_minute()
		if m < start or m >= end + 30.0:
			return none
		var plaza: Dictionary = scene._plaza()
		if plaza.is_empty():
			return none
		var ids: Array = t.book.people.filter(func(o: Dictionary) -> bool: return t.life.attending(o)).map(func(o: Dictionary) -> int: return int(o.id))
		var i: int = ids.find(int(p.id))
		var size: Vector2 = Vector2(TerritoryLogic.building_data("plaza").size)
		var radius: float = maxf(size.x, size.y) * 0.5 + 0.6
		var n: int = ids.size()
		while n > floori(TAU * radius / 1.5):  # 한 바퀴에 다 못 서면 바깥 둘레에 한 겹 더
			var fit: int = floori(TAU * radius / 1.5)
			if i < fit:
				n = fit
				break
			i -= fit
			n -= fit
			radius += 2.0
		var ang: float = TAU * float(i) / float(maxi(n, 1)) + _time * 0.15
		var spot: Vector2 = t.center_of(plaza) + Vector2(cos(ang), sin(ang)) * radius
		var k: float = clampf((m - start) / 30.0, 0.0, 1.0) if m < end else 1.0 - clampf((m - end) / 30.0, 0.0, 1.0)
		return home.lerp(spot, smoothstep(0.0, 1.0, k))


	## 태업 자리 (C-186): 07:00부터 20분 동안 광장 (없으면 영주 집 앞)으로 걸어가 한 줄로 섬
	func _strike_spot(t: TerritoryLogic, p: Dictionary, home: Vector2) -> Vector2:
		var i: int = (t.wages.strike.ids as Array).find(int(p.id))
		var plaza: Dictionary = scene._plaza()
		var spot: Vector2 = t.center_of(plaza) if not plaza.is_empty() else Vector2(t.logistics.door(Logistics.CASTLE)) + Vector2(0.5, 1.8)
		spot.x += (float(i) - (t.wages.strike.ids.size() - 1) / 2.0) * 1.2
		return home.lerp(spot, clampf((scene._minute - TerritoryHud.DAY_START - t.rules.strike_minute) / 20.0, 0.0, 1.0))


	## 광장 축제 등불 (18:00 ~ 22:00 켜져 살짝 흔들림, 22:00부터 하나씩 꺼짐)
	func _draw_festival_lanterns(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		if not t.life.festival_today():
			return
		var plaza: Dictionary = scene._plaza()
		if plaza.is_empty():
			return
		var m: float = scene._minute - TerritoryHud.DAY_START
		var end: float = t.life.festival_end_minute()
		if m < t.rules.dusk_minute or m >= end + 30.0:
			return
		var table: FestivalTable = t.life.festival_table()
		var n: int = table.lanterns if table != null else 10
		var size: Vector2 = Vector2(TerritoryLogic.building_data("plaza").size)
		var c: Vector2 = t.center_of(plaza)
		for i in n:
			if m >= end and (m - end) / 30.0 > float(i) / float(n):
				continue  # 22:00부터 하나씩 꺼짐
			var ang: float = TAU * float(i) / float(n)
			var at: Vector2 = grid.cell_to_screen(c + Vector2(cos(ang), sin(ang)) * (maxf(size.x, size.y) * 0.5 + 0.2)) - Vector2(0, cs * (1.4 + 0.08 * sin(_time * 2.0 + i)))
			draw_circle(at, cs * 0.32, Color(1.0, 0.62, 0.25, 0.2))
			draw_circle(at, cs * 0.14, Color(1.0, 0.75, 0.4))


	## 일하는 몸짓 (Logistics.action): 도구 이름. 건물 일은 건물마다 (없으면 몸만 살짝)
	const CRAFT_TOOLS: Dictionary = {"smithy": "hammer", "lumber_yard": "axe", "quarry": "pick", "farm": "hoe", "garden": "hoe", "canteen": "ladle"}
	const ACT_TOOLS: Dictionary = {"chop": "axe", "dig": "pick", "reap": "sickle", "build": "hammer"}
	## 도구별 휘두르는 빠르기 (번/초) · 길이 (칸 크기 배)
	const TOOL_RATE: Dictionary = {"axe": 0.9, "pick": 0.8, "hammer": 1.7, "sickle": 1.3, "hoe": 1.0, "ladle": 0.7}
	const TOOL_LEN: Dictionary = {"axe": 0.85, "pick": 0.85, "hammer": 0.62, "sickle": 0.55, "hoe": 0.95, "ladle": 0.5}
	## 내리칠 때 튀는 조각 색
	const CHIP_COLORS: Dictionary = {"chop": Color(0.72, 0.5, 0.28), "dig": Color(0.75, 0.75, 0.78), "reap": Color(0.45, 0.8, 0.35),
		"build": Color(0.85, 0.7, 0.45), "smithy": Color(1.0, 0.65, 0.2), "lumber_yard": Color(0.72, 0.5, 0.28), "quarry": Color(0.75, 0.75, 0.78),
		"farm": Color(0.55, 0.4, 0.25), "garden": Color(0.55, 0.4, 0.25)}

	func _tool_of(act: Dictionary) -> String:
		if act.is_empty():
			return ""
		if act.act == "craft":
			return CRAFT_TOOLS.get(act.b, "")
		return ACT_TOOLS.get(act.act, "")

	## 얼굴 방향 (+1 오른쪽 · -1 왼쪽): 일하는 대상 쪽. 바로 위에 서 있으면 번호로
	func _side(act: Dictionary, salt: int, foot: Vector2) -> float:
		var dx: float = scene._grid.cell_to_screen(act.at).x - foot.x
		if absf(dx) < 2.0:
			return 1.0 if salt % 2 == 0 else -1.0
		return signf(dx)

	## 휘두르기 박자 (0~1): 0 = 막 내리친 순간 → 0.65까지 천천히 들어 올림 → 1까지 빠르게 내리침
	func _phase(tool: String, salt: int) -> float:
		return fmod(_work_time * float(TOOL_RATE.get(tool, 1.0)) + salt * 0.137, 1.0)

	## 도구 각도 (도: 0 = 머리 위, 100 = 앞으로 내리침)
	func _swing_deg(ph: float) -> float:
		if ph < 0.65:
			return lerpf(100.0, -35.0, ease(ph / 0.65, 0.5))
		var k: float = (ph - 0.65) / 0.35
		return lerpf(-35.0, 100.0, k * k)

	## 일하는 자리 표 (C-179): 건물 uid → 칸에 앉은 낮 근무 영지민 id (id 순)
	func _work_seats(t: TerritoryLogic) -> Dictionary:
		var seats: Dictionary = {}
		for key: String in t.logistics.agents:
			var agent: Dictionary = t.logistics.agents[key]
			if not key.begins_with("p:") or int(agent.get("home", 0)) <= 0:
				continue
			var uid: int = int(agent.home)
			if not seats.has(uid):
				seats[uid] = []
			(seats[uid] as Array).append(key.get_slice(":", 1).to_int())
		for uid: int in seats:
			(seats[uid] as Array).sort()
		return seats

	## 이 사람이 지금 건물 앞 자리에 있나 (걷지 않고, 그 건물 일 중): 그 건물 uid (아니면 0)
	func _seat_uid(agent: Dictionary) -> int:
		if agent.is_empty() or not (agent.path as Array).is_empty():
			return 0
		if String((agent.get("task", {}) as Dictionary).get("type", "")) != "produce":
			return 0
		var b: Dictionary = scene._t.by_uid(int(agent.get("home", 0)))
		return int(b.uid) if not b.is_empty() and WorkMotion.KIND.has(String(b.id)) else 0

	## 건물 쪽 (C-179): 쌓인 더미 (창고 양) · 일할 때 움직임 (연기 · 불빛 · 물레) · 방앗간 날개
	func _draw_work_buildings(t: TerritoryLogic, grid: GridView, cs: float, seats: Dictionary) -> void:
		var view := Rect2(Vector2.ZERO, size).grow(cs * 4.0)
		for b: Dictionary in t.buildings:
			if b.days_left > 0:
				continue
			var id: String = String(b.id)
			if not (WorkMotion.PILE_RES.has(id) or WorkMotion.BUILDING_FX.has(id) or id == "mill"):
				continue
			var level: int = int(b.get("level", 1))
			var tex: Texture2D = PixelArt.td_map(id, level)
			if tex == null:
				continue
			var rect: Rect2 = grid.sprite_rect(tex, Vector2(b.pos), Vector2(TerritoryLogic.building_data(id).size))
			if not view.intersects(rect):
				continue
			var working: bool = false
			for pid: int in seats.get(int(b.uid), []):
				if not t.logistics.action(t.logistics.agents.get("p:%d" % pid, {})).is_empty():
					working = true
					break
			var count: int = (seats.get(int(b.uid), []) as Array).size()
			WorkMotion.draw_pile(self, t, id, grid.cell_to_screen(WorkMotion.pile_spot(t, int(b.uid), count)), cs / 16.0)
			WorkMotion.draw_building(self, id, level, rect, grid.art_scale(), _work_time, working)

	## 몸 움직임 (발 자리에 더함): 내리칠 때 앞으로 숙임 · 뒤지기·버섯은 쪼그려 들썩 · 과일은 발돋움
	func _work_dip(act: Dictionary, salt: int, cs: float, foot: Vector2) -> Vector2:
		if act.is_empty():
			return Vector2.ZERO
		var tool: String = _tool_of(act)
		if tool != "":
			var strike: float = clampf(1.0 - _phase(tool, salt) / 0.15, 0.0, 1.0)
			return Vector2(_side(act, salt, foot) * cs * 0.05 * strike, cs * 0.05 * strike)
		match String(act.act):
			"search", "forage":
				return Vector2(0, cs * (0.05 + 0.04 * absf(sin(_work_time * 5.0 + salt))))
			"pick":
				return Vector2(0, -cs * 0.06 * absf(sin(_work_time * 3.0 + salt)))
		return Vector2(0, -cs * 0.03 * absf(sin(_work_time * 2.5 + salt)))  # 건물 일 (도구 없음): 살짝 들썩

	## 손에 든 도구 + 내리칠 때 튀는 조각 · 뒤지기 먼지 · 과일 따는 손.
	## back = 몸 뒤 차례 (사람보다 먼저 그림): 머리 위로 든 도구만 (얼굴을 안 가리게). 나머지는 사람 다음에
	func _work_tool(act: Dictionary, salt: int, foot: Vector2, cs: float, back: bool = false) -> void:
		if act.is_empty():
			return
		var side: float = _side(act, salt, foot)
		var hand: Vector2 = foot + Vector2(side * cs * 0.18, -cs * 0.7)
		var tool: String = _tool_of(act)
		var ph: float = _phase(tool, salt) if tool != "" else 0.0
		var deg: float = _swing_deg(ph)
		if back != (tool != "" and tool != "ladle" and deg < 30.0):
			return
		if tool == "":
			_work_hands(act, salt, foot, hand, side, cs)
			return
		if tool == "ladle":  # 국자: 솥을 휘휘 저음 (앞에서 작은 원)
			var c: Vector2 = foot + Vector2(side * cs * 0.4, -cs * 0.45)
			var tip: Vector2 = c + Vector2(cos(_work_time * 4.0 + salt), sin(_work_time * 4.0 + salt) * 0.5) * cs * 0.12
			draw_line(hand, tip, Color(0.55, 0.36, 0.2), maxf(cs * 0.06, 2.0))
			draw_circle(tip, maxf(cs * 0.07, 2.0), Color(0.78, 0.8, 0.85))
			return
		_draw_tool(tool, hand, deg, side, cs)
		if ph < 0.25:  # 막 내리침: 조각이 튐
			var key: String = String(act.b) if act.act == "craft" else String(act.act)
			var col: Color = CHIP_COLORS.get(key, Color(0.8, 0.8, 0.8))
			var th: float = deg_to_rad(100.0)
			var hit: Vector2 = hand + Vector2(sin(th) * side, -cos(th)) * cs * float(TOOL_LEN.get(tool, 0.5))
			var k: float = ph / 0.25
			col.a = 1.0 - k
			for i in 3:
				var spread: float = (float(i) - 1.0) * 0.6 + side * 0.5
				var p: Vector2 = hit + Vector2(spread * cs * 0.3 * k, -cs * 0.35 * k + cs * 0.3 * k * k)
				draw_rect(Rect2(p - Vector2.ONE * maxf(cs * 0.04, 1.5), Vector2.ONE * maxf(cs * 0.08, 3.0)), col)

	## 도구 그림: 손잡이(나무) + 머리(쇠). deg = 머리 위에서 앞으로 돈 각도
	func _draw_tool(tool: String, hand: Vector2, deg: float, side: float, cs: float) -> void:
		var th: float = deg_to_rad(deg)
		var dir := Vector2(sin(th) * side, -cos(th))  # 손 → 도구 끝
		var n: Vector2 = -dir.orthogonal() * side  # 도구 머리가 향하는 앞쪽
		var tip: Vector2 = hand + dir * cs * float(TOOL_LEN.get(tool, 0.5))
		var wood := Color(0.55, 0.36, 0.2)
		var metal := Color(0.8, 0.82, 0.88)
		var dark := Color(0.15, 0.12, 0.12)
		var w: float = maxf(cs * 0.07, 2.0)
		draw_line(hand, tip, wood, w)
		match tool:
			"axe":  # 앞으로 넓어지는 날
				var a: Vector2 = tip - dir * cs * 0.16
				var poly := PackedVector2Array([a, tip, tip + n * cs * 0.22 + dir * cs * 0.05, a + n * cs * 0.22 - dir * cs * 0.05])
				draw_colored_polygon(poly, metal)
				poly.append(a)
				draw_polyline(poly, dark, 1.0)
			"pick":  # 양쪽으로 휜 쇠
				draw_polyline(PackedVector2Array([tip + n * cs * 0.3 - dir * cs * 0.1, tip + n * cs * 0.1 + dir * cs * 0.02,
					tip - n * cs * 0.1 + dir * cs * 0.02, tip - n * cs * 0.3 - dir * cs * 0.1]), metal, w * 1.2)
			"hammer":  # 네모 머리
				var poly := PackedVector2Array([tip + n * cs * 0.13 - dir * cs * 0.07, tip + n * cs * 0.13 + dir * cs * 0.07,
					tip - n * cs * 0.09 + dir * cs * 0.07, tip - n * cs * 0.09 - dir * cs * 0.07])
				draw_colored_polygon(poly, Color(0.55, 0.57, 0.62))
				poly.append(poly[0])
				draw_polyline(poly, dark, 1.0)
			"sickle":  # 앞으로 굽은 날
				draw_polyline(PackedVector2Array([tip, tip + n * cs * 0.13 + dir * cs * 0.07, tip + n * cs * 0.24 - dir * cs * 0.03,
					tip + n * cs * 0.2 - dir * cs * 0.15]), metal, w)
			"hoe":  # 끝에서 앞으로 꺾인 날
				draw_line(tip, tip + n * cs * 0.18 - dir * cs * 0.08, metal, w * 1.4)

	## 도구 없이 손으로 하는 일: 잔해 뒤지기 (먼지 · 조각이 튐) · 버섯 따기 · 과일 따기 (손을 위로) · 건물 일
	func _work_hands(act: Dictionary, salt: int, foot: Vector2, hand: Vector2, side: float, cs: float) -> void:
		match String(act.act):
			"search", "forage":
				var low: Vector2 = foot + Vector2(side * cs * 0.3, -cs * 0.2)
				draw_line(hand, low + Vector2(0, -cs * 0.05 * sin(_work_time * 10.0 + salt)), Color(0.95, 0.85, 0.7), maxf(cs * 0.06, 2.0))
				var k: float = fmod(_work_time * 1.2 + salt * 0.31, 1.0)
				var col: Color = Color(0.7, 0.62, 0.5, 1.0 - k) if act.act == "search" else Color(0.75, 0.5, 0.65, 1.0 - k)
				for i in 2:
					var p: Vector2 = low + Vector2((i * 2 - 1) * cs * 0.2 * k, -cs * 0.4 * k + cs * 0.35 * k * k)
					draw_rect(Rect2(p, Vector2.ONE * maxf(cs * 0.07, 2.0)), col)
			"pick":
				var up: Vector2 = foot + Vector2(side * cs * 0.3, -cs * (1.3 + 0.08 * sin(_work_time * 3.0 + salt)))
				draw_line(hand, up, Color(0.95, 0.85, 0.7), maxf(cs * 0.06, 2.0))
				if fmod(_work_time * 0.8 + salt * 0.2, 1.0) < 0.5:
					draw_circle(up, maxf(cs * 0.08, 2.5), Color(0.85, 0.2, 0.25))

	## 머리 위 짐: 자원 색 네모 + 수 (C-059 뒤로 그릴 짐 없음)
	func _load(agent: Dictionary, pos: Vector2, cs: float) -> void:
		if agent.is_empty() or int(agent.get("carry_n", 0)) <= 0:  # C-059: 나르는 짐은 없음 (자리만 남김)
			return
		var color: Color = RES_COLORS.get(agent.carry_res, Color.WHITE)
		var box := Rect2(pos + Vector2(-cs * 0.22, -cs * 2.45), Vector2(cs * 0.44, cs * 0.32))
		draw_rect(box, color)
		draw_rect(box, Color(0, 0, 0, 0.8), false, 1.0)
		if int(agent.carry_n) > 1:
			draw_string(ThemeDB.fallback_font, box.position + Vector2(box.size.x + 1, box.size.y), str(agent.carry_n), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

	## 피의 목욕탕 문 칸 가운데 (C-014)
	func lg_bath_door(t: TerritoryLogic, b: Dictionary) -> Vector2:
		return Vector2(t.logistics.door(int(b.uid))) + Vector2(0.5, 0.5)


	## 오늘 새벽 목욕한 혈족의 지도 위치 (갈림길 → 목욕탕 → 머묾 → 갈림길, 영지민 걷기 속도). 끝났으면 빈 배열.
	## 돌려주는 것: [{id, at(칸 좌표), bathing}]
	func bath_walk(t: TerritoryLogic, door: Vector2, gate: Vector2) -> Array[Dictionary]:
		var list: Array[Dictionary] = []
		var ids: Array[String] = t.bathed_this_morning()
		if ids.is_empty():
			return list
		var now: float = scene._minute - TerritoryHud.DAY_START
		var walk: float = gate.distance_to(door) * t.rules.walk_minutes
		var stay: float = t.rules.bath_stay_minutes
		for i in ids.size():
			var offset := Vector2((i - (ids.size() - 1) / 2.0) * 0.5, 0)
			var at: Vector2
			var bathing: bool = false
			if now < walk:
				at = gate.lerp(door, now / maxf(walk, 0.01))
			elif now < walk + stay:
				at = door
				bathing = true
			elif now < walk * 2 + stay:
				at = door.lerp(gate, (now - walk - stay) / maxf(walk, 0.01))
			else:
				continue  # 성으로 들어가 관에 듦
			list.append({"id": ids[i], "at": at + offset, "bathing": bathing})
		return list


	func _bath_busy(t: TerritoryLogic, door: Vector2, gate: Vector2) -> bool:
		return bath_walk(t, door, gate).any(func(e: Dictionary) -> bool: return e.bathing)


	## 목욕하러 가는 혈족 그리기 (목욕 중엔 욕조 안이라 안 보임)
	func _draw_bathers(t: TerritoryLogic, grid: GridView, cs: float, gate: Vector2) -> void:
		var baths: Array = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "blood_bath" and b.days_left == 0)
		if baths.is_empty():
			return
		for e: Dictionary in bath_walk(t, lg_bath_door(t, baths[0]), gate):
			if e.bathing:
				continue
			var tex: Texture2D = PixelArt.unit(e.id)
			_person(tex, grid.cell_to_screen(e.at), cs, Color(1.0, 0.85, 0.85), e.at, 1.0, 0, 0, "k:" + String(e.id))
			_hunger_mark(grid.cell_to_screen(e.at), cs, t.kin_thirst_stage(String(e.id)), true, String(e.id).hash())
			_spots["k:" + String(e.id)] = grid.cell_to_screen(e.at) - Vector2(0, cs * 0.75)
			_mark_body("k:" + String(e.id), grid.cell_to_screen(e.at), cs)


	const OVERSEER_MARK_Y: float = 1.95  # 쉬는 관리인 머리 위 💤 높이 (칸, 키 25 + 올림머리 · 귀 5도트 위, C-274)

	## 근무가 끝난 뒤 쉬는 관리인 (C-052 · 낮에는 돌아다님 C-290): 동료 숙소 앞 (없으면 영주 집 앞)에 나란히, 머리 위 💤
	func _draw_resting_companions(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var sleeps: Dictionary = t.sup_sleep_places()  # C-328: 각자 잠자리 건물 앞 (없으면 영주 집)
		var counts: Dictionary = {}  # 건물 uid (영주 집 0) → 그 앞에 선 사람 수
		for unit_id: String in t.companions:
			if not t.assigned_building(unit_id).is_empty() or t.logistics.agents.has("c:" + unit_id):  # 낮에는 돌아다님 (C-290)
				continue
			var bed: Dictionary = sleeps.get(unit_id, {}).get("building", {})
			var house: Rect2 = Rect2(t.map.castle_rect()) if bed.is_empty() else Rect2(Vector2(bed.pos), Vector2(TerritoryLogic.building_data(String(bed.id)).size))
			var front := Vector2(house.get_center().x, house.end.y)  # 건물 앞 가운데 (logistics.door()는 옆 칸을 줄 때가 있어 안 씀)
			var i: int = int(counts.get(int(bed.get("uid", 0)), 0))
			counts[int(bed.get("uid", 0))] = i + 1
			# 건물 앞에 넷씩 나란히, 문 앞은 비움 (C-274: 몸 폭 18도트 = 1.1칸이라 1.5칸 넘게 벌림)
			var at: Vector2 = front + Vector2(0, 0.9) + Vector2([-1.5, 1.5, -3.0, 3.0][i % 4] + 0.4 * (i / 4 % 2), 1.6 * (i / 4))
			var pos: Vector2 = grid.cell_to_screen(at)
			if "c:" + unit_id == _selected_key:
				_pick_ring(pos, cs)
			_person(PixelArt.overseer(unit_id, t.companions.get(unit_id, {})), pos, cs, Color(1, 1, 1, 0.85), at, 1.0, PixelArt.Look.DOWN, 0, "c:" + unit_id)
			draw_string(ThemeDB.fallback_font, pos + Vector2(-6, -cs * OVERSEER_MARK_Y), "💤", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.85, 1.0))
			_spots["c:" + unit_id] = pos - Vector2(0, cs * 0.75)
			_mark_body("c:" + unit_id, pos, cs)


	## 머리 위 아이콘 (C-158, 배고픔 · 굶주림 빼고): 떠날 마음 ⚠ (깜빡) · 심한 빈혈 · 빈혈 (핏방울) · 쓰러짐 💤 · 원망 💢 · 겁먹음 (떨림) · 경애 👍 (♥는 서로 좋아하는 사이에만, C-256)
	const HEAD_MARKS: Dictionary = {"leaving": ["⚠", Color(1.0, 0.65, 0.2)], "strike": ["✊", Color(1.0, 0.8, 0.4)], "severe_anemia": ["💧", Color(0.95, 0.25, 0.25)], "anemia": ["💧", Color(1.0, 0.75, 0.75)],
		"down": ["💤", Color(0.8, 0.85, 1.0)], "grudge": ["💢", Color(1.0, 0.35, 0.3)], "scared": ["😨", Color(0.75, 0.8, 1.0)], "adore": ["👍", Color(0.7, 0.95, 0.6)]}

	func _head_mark(foot: Vector2, cs: float, key: String) -> void:
		var mark: Array = HEAD_MARKS.get(key, [])
		if mark.is_empty():
			return
		if key == "leaving" and fmod(_time * 2.0, 1.0) >= 0.7:
			return
		var at: Vector2 = foot + Vector2(-6, -cs * 2.1)
		if key == "scared":  # 떨림
			at.x += sin(_time * 40.0) * 1.5
		draw_string(ThemeDB.fallback_font, at, String(mark[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, mark[1])

	## 머리 위 배고픔 표시 (C-015): 작은 표정 + 아이콘 (빈 그릇 · 핏방울). 2단계는 깜빡, 인간은 가끔 "꼬르륵"
	func _hunger_mark(foot: Vector2, cs: float, stage: int, kin: bool, seed: int) -> void:
		if stage <= 0:
			return
		var head: Vector2 = foot - Vector2(0, cs * 2.05)
		var s: float = maxf(cs * 0.42, 8.0)
		draw_texture_rect(HungerFace.face(stage, kin), Rect2(head + Vector2(-s, -s / 2.0), Vector2(s, s)), false)
		if stage == 1 or fmod(_time * 2.0, 1.0) < 0.65:
			draw_texture_rect(HungerFace.icon(stage, kin), Rect2(head + Vector2(1, -s / 2.0), Vector2(s, s)), false)
		if stage == 2 and not kin and fmod(_time + seed * 0.37, 9.0) < 1.4:
			draw_string(ThemeDB.fallback_font, head + Vector2(-s, -s * 0.8), "꼬르륵", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.9, 0.8))

	## 영주 (C-017): 걷는 자리. 햇빛을 받으면 연기, HP가 낮으면 그늘 쪽 화살표. 전투 사건 자리엔 빨간 "!"
	func _draw_lord(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var at: Vector2 = scene._lord_draw
		var foot: Vector2 = grid.cell_to_screen(at)
		var walking: bool = scene._lord_dir != Vector2i.ZERO
		var bob: Vector2 = Vector2(0, -absf(sin(_time * 14.0)) * cs * 0.08) if walking else Vector2.ZERO
		_person(PixelArt.character("lord"), foot + bob, cs, Color(1.0, 0.85, 0.7) if scene._lord_burning else Color.WHITE, at)
		if scene._lord_burning:
			for i in 4:
				var k: float = fmod(_time * 0.8 + i * 0.25, 1.0)
				draw_circle(foot + Vector2(sin(_time * 3.0 + i) * cs * 0.2, -cs * (1.0 + k * 1.2)), cs * (0.08 + k * 0.12), Color(0.75, 0.72, 0.7, 0.6 * (1.0 - k)))
			if scene._run.lord_hp_ratio() < t.rules.lord_sun_warn_ratio:
				var shade: Vector2 = grid.cell_to_screen(t.nearest_shade(at))
				var dir: Vector2 = (shade - foot).normalized()
				var tip: Vector2 = foot - Vector2(0, cs * 2.4) + dir * cs * 1.2
				var base: Vector2 = foot - Vector2(0, cs * 2.4)
				draw_line(base, tip, Color(1.0, 0.85, 0.3), 3.0)
				draw_colored_polygon(PackedVector2Array([tip + dir * cs * 0.35, tip + dir.orthogonal() * cs * 0.2, tip - dir.orthogonal() * cs * 0.2]), Color(1.0, 0.85, 0.3))
		var cell: Vector2i = t.battle_event_cell()
		if cell.x >= 0:
			var mark: Vector2 = grid.cell_to_screen(Vector2(cell) + Vector2(0.5, 0.5)) - Vector2(0, cs * 1.6 + absf(sin(_time * 4.0)) * cs * 0.3)
			draw_circle(mark, cs * 0.45, Color(0.75, 0.05, 0.08))
			draw_string(ThemeDB.fallback_font, mark + Vector2(-cs * 0.1, cs * 0.25), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(cs * 0.8, 12.0)), Color.WHITE)
			var foes: Array = t.battle_event.get("enemies", [])
			for i in mini(foes.size(), 3):
				var spot: Vector2 = Vector2(cell) + Vector2(0.5 + (i - 1) * 0.7, 0.6)
				var tex: Texture2D = PixelArt.unit(String(foes[i]))
				if tex != null:
					_person(tex, grid.cell_to_screen(spot), cs, Color(1.0, 0.75, 0.75), spot)

	## 보라 늪 (C-018): 낮게 흐르는 보라 안개 (낮엔 더 짙게) · 밤엔 반딧불 · 독버섯 빛 · 마녀의 집 (기운 오두막 · 굴뚝 초록 연기 · 가마솥 · 문 앞 등불).
	## 3일 06:00 전엔 늪 전체가 짙은 안개 (못 들어감)
	const WITCH_OFF: bool = true  # C-019: 마녀의 집 꺼 둠 (다시 켤 때 false)
	var _mushrooms: Array[Vector2] = []
	var _mushrooms_of: TerritoryMapData = null

	func _draw_swamp(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var hut: Rect2i = t.map.witch_rect()
		if hut.size == Vector2i.ZERO or t.map.swamp_radius <= 0.0:
			return
		var center: Vector2 = t.map.swamp_center()
		var radius: float = t.map.swamp_radius
		var mid: Vector2 = grid.cell_to_screen(center)
		if not Rect2(Vector2.ZERO, size).grow(radius * cs + cs * 4).has_point(mid):
			return
		var night: bool = scene._day_done
		if not t.swamp_open():
			for i in 4:
				draw_circle(mid + Vector2(sin(_time * 0.3 + i) * cs, cos(_time * 0.2 + i * 2) * cs), radius * cs * (1.05 - i * 0.12), Color(0.35, 0.18, 0.45, 0.35))
			if WITCH_OFF:  # C-019: 마녀의 집 꺼 둠 → 아래 "길이 보이지 않는다" 글 안 씀
				return
			var font: Font = ThemeDB.fallback_font
			var text: String = "짙은 보라 안개 — 아직 길이 보이지 않는다 (%d일부터)" % t.rules.witch_open_day
			var fs: int = int(clampf(cs * 0.5, 11.0, 18.0))
			var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(font, mid - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
			draw_string(font, mid - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.85, 0.7, 1.0))
			return
		#_draw_witch_hut(t, grid, cs)  # C-019: 마녀의 집 꺼 둠
		# 낮게 흐르는 안개 띠 (반투명 보라 타원이 천천히 옆으로)
		var fog_a: float = 0.16 if not night else 0.09
		for i in 7:
			var phase: float = _time * 0.05 + i * 0.37
			var off := Vector2(sin(phase * TAU) * radius * 0.55, (i - 3) * radius * 0.26)
			var at: Vector2 = grid.cell_to_screen(center + off)
			draw_set_transform(at, 0.0, Vector2(1.0, 0.35))
			draw_circle(Vector2.ZERO, radius * cs * 0.45, Color(0.55, 0.3, 0.7, fog_a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not night:
			return
		# 밤: 독버섯 빛 + 반딧불 (보라 · 초록 점)
		if _mushrooms_of != t.map:
			_mushrooms_of = t.map
			_mushrooms.clear()
			var r: int = ceili(radius) + 3
			for y in range(int(center.y) - r, int(center.y) + r):
				for x in range(int(center.x) - r, int(center.x) + r):
					if t.map.tile(Vector2i(x, y)) == "T":
						_mushrooms.append(Vector2(x, y) + Vector2(0.5, 0.6))
		for m in _mushrooms:
			var glow: float = 0.25 + 0.15 * sin(_time * 2.0 + m.x)
			draw_circle(grid.cell_to_screen(m), cs * 0.45, Color(0.45, 1.0, 0.4, glow * 0.5))
		for i in 14:
			var k: float = float(i) * 1.7
			var p: Vector2 = center + Vector2(sin(_time * 0.4 + k) * radius * 0.8 * fmod(k, 1.0), cos(_time * 0.33 + k * 1.3) * radius * 0.7 * fmod(k * 0.7, 1.0))
			var blink: float = 0.5 + 0.5 * sin(_time * 3.0 + k * 5.0)
			var fly: Color = Color(0.8, 0.55, 1.0, blink) if i % 2 == 0 else Color(0.6, 1.0, 0.45, blink)
			draw_circle(grid.cell_to_screen(p), maxf(cs * 0.3, 4.0), Color(fly.r, fly.g, fly.b, blink * 0.25))
			draw_circle(grid.cell_to_screen(p), maxf(cs * 0.1, 2.0), fly)

	## 마녀의 집: 기운 나무 오두막 + 굴뚝 초록 연기 + 가마솥 (피 연출이면 가끔 손) + 문 앞 등불 (C-016 그림을 영지 칸 크기로)
	func _draw_witch_hut(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var hut: Rect2i = t.map.witch_rect()
		var door: Vector2 = grid.cell_to_screen(Vector2(t.map.witch_door()) + Vector2(0.5, 0.0))
		var base: Vector2 = door  # 집 아래 끝 (문 앞 칸 위쪽 가장자리)
		var w: float = cs * hut.size.x
		var h: float = cs * 1.9
		var k: float = cs / 32.0
		var wood := Color(0.32, 0.22, 0.14)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-w / 2, 0), base + Vector2(w / 2, 0), base + Vector2(w / 2 + 6 * k, -h), base + Vector2(-w / 2 + 10 * k, -h)]), wood)
		for i in 4:
			var y: float = -h * (i + 1) / 5.0
			draw_line(base + Vector2(-w / 2 + 2 * (i + 1) * k, y), base + Vector2(w / 2 + 1.5 * (i + 1) * k, y), wood.darkened(0.35), maxf(1.0, 1.5 * k))
		var roof_l: Vector2 = base + Vector2(-w / 2 - 6 * k, -h)
		var roof_r: Vector2 = base + Vector2(w / 2 + 14 * k, -h)
		draw_colored_polygon(PackedVector2Array([roof_l, roof_r, base + Vector2(8 * k, -h - cs * 1.4)]), Color(0.22, 0.14, 0.26))
		var chimney: Vector2 = base + Vector2(w * 0.25, -h - cs * 0.9)
		draw_rect(Rect2(chimney - Vector2(5, 14) * k, Vector2(10, 16) * k), Color(0.3, 0.28, 0.3))
		draw_rect(Rect2(base + Vector2(-8, -24) * k, Vector2(16, 24) * k), Color(0.12, 0.08, 0.05))
		draw_rect(Rect2(base + Vector2(-w * 0.32, -h * 0.65), Vector2(12, 10) * k), Color(0.95, 0.8, 0.35))
		for i in 4:  # 초록 연기
			var s: float = fmod(_time * 0.5 + i * 0.25, 1.0)
			draw_circle(chimney + Vector2(sin(_time + i) * 6.0 + s * 10.0, -16 - s * 40.0) * k, (4.0 + s * 6.0) * k, Color(0.45, 0.9, 0.4, 0.55 * (1.0 - s)))
		var lamp: Vector2 = base + Vector2(-cs * 0.9, cs * 0.1)  # 문 앞 등불
		draw_line(lamp, lamp + Vector2(0, -18 * k), Color(0.2, 0.2, 0.2), maxf(1.0, 2.0 * k))
		draw_circle(lamp + Vector2(0, -20 * k), (4.0 + sin(_time * 6.0) * 0.6) * k, Color(1.0, 0.75, 0.3))
		var pot: Vector2 = grid.cell_to_screen(Vector2(hut.end.x, hut.end.y) + Vector2(0.4, -0.2))  # 가마솥 (집 오른쪽 아래)
		draw_circle(pot, 11.0 * k, Color(0.08, 0.08, 0.1))
		draw_set_transform(pot + Vector2(0, -6 * k), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 10.0 * k, Color(0.35, 0.75, 0.3))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in 3:
			var s: float = fmod(_time * 0.9 + i * 0.33, 1.0)
			draw_circle(pot + Vector2(-5 + i * 5, -8 - s * 6.0) * k, 2.0 * k, Color(0.55, 0.95, 0.45, 1.0 - s))

	## 검은 장막탑 반경: 보라빛 그늘 (낮에만 뜻이 있지만 늘 살짝)
	func _draw_veil_shade(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		for b in t.buildings:
			if b.id != "veil_tower" or b.days_left > 0:
				continue
			var r: float = TerritoryLogic.building_data(b.id).aura_radius * cs
			draw_circle(grid.cell_to_screen(t.center_of(b)), r, Color(0.25, 0.1, 0.35, 0.18))

	## 혈족이 하나라도 갈증이면 성 위에 빨간 핏방울 (혈족은 낮에 관에서 자서 잘 안 보임)
	func _draw_castle_thirst(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		if not t.kin_ids().any(func(id: String) -> bool: return t.kin_thirst_stage(id) == 2):
			return
		if fmod(_time * 2.0, 1.0) >= 0.65:
			return
		var top: Vector2 = grid.cell_to_screen(t.castle_center()) - Vector2(0, cs * 4.2)
		var s: float = maxf(cs * 0.7, 12.0)
		draw_texture_rect(HungerFace.icon(2, true), Rect2(top - Vector2(s / 2.0, s / 2.0), Vector2(s, s)), false)

	## 지도 위 꾸밈 (C-059: 텃밭 싹은 없앰). 남겨 둔 자리
	func _draw_props(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		for b in t.buildings:
			if b.id != "fountain" or b.days_left != 0 or t.is_pending_site(b):
				continue
			# 분수대 (C-084): 가운데 물이 천천히 커졌다 작아지고, 물방울이 솟음
			var c: Vector2 = grid.cell_to_screen(t.center_of(b))
			var pulse: float = 0.5 + 0.5 * sin(_time * 2.0 + float(b.uid))
			draw_circle(c, cs * (0.35 + 0.15 * pulse), Color(0.45, 0.7, 1.0, 0.35))
			for k in 4:
				var ph: float = fmod(_time * 0.9 + k * 0.25, 1.0)
				var side: float = (float(k % 2) * 2.0 - 1.0) * cs * 0.18 * ph
				draw_circle(c + Vector2(side, -cs * 0.9 * sin(ph * PI)), maxf(cs * 0.06, 1.5), Color(0.7, 0.85, 1.0, 0.9 * (1.0 - ph)))


	func _draw_ground_marks(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var font: Font = ThemeDB.fallback_font
		var lg: Logistics = t.logistics
		# 공사 진행 막대 (buildings.md 2-0) · 건축공 기다림 · 창고 가득 · 원료 없음 (C-059)
		for b in t.buildings:
			var data: BuildingData = TerritoryLogic.building_data(b.id)
			var top: Vector2 = grid.cell_to_screen(Vector2(b.pos) + Vector2(data.size.x / 2.0, 0.0)) - Vector2(0, cs * 0.6)
			var chair: String = t.empty_chair(b)
			if chair != "":  # 빈 의자 (screens.md ⑧-1): 주인 없음 빨강 · 칸이 덜 참 노랑
				_chair(grid.cell_to_screen(Vector2(b.pos) + Vector2(data.size.x, 0.0)) + Vector2(-cs * 0.35, cs * 0.05), cs,
					Color(1.0, 0.35, 0.3) if chair == "red" else Color(1.0, 0.85, 0.3))
			if t.is_pending_site(b):  # 예비 현장 (C-081): 점선 테두리 + 머리 위 모자란 것 「나무 3 / 6 · 돌 0 / 2」
				var foot: Rect2 = grid.cell_rect(Vector2(b.pos), Vector2(data.size))
				_dashed_rect(foot.grow(-1), Color(1.0, 0.85, 0.45, 0.9), maxf(cs * 0.25, 4.0))
				var need: String = t.blueprint_text(b)
				var nw: float = font.get_string_size(need, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
				draw_rect(Rect2(top - Vector2(nw / 2.0 + 3, 21), Vector2(nw + 6, 14)), Color(0.06, 0.05, 0.08, 0.75))
				draw_string(font, top - Vector2(nw / 2.0, 10), need, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.6, 0.5))
				continue
			if t.is_build_site(b):
				var bar := Rect2(top - Vector2(cs * 0.9, 10), Vector2(cs * 1.8, 7))
				draw_rect(bar.grow(1), Color(0, 0, 0, 0.7))
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * t.build_progress(b), bar.size.y)), Color(1.0, 0.8, 0.35))
				var crew: int = lg.crew_on(b.uid, false)
				if crew > 0:  # 망치질: 건축공이 붙어 있으면 막대 위에서 「뚝딱」이 들썩임
					var hop: float = absf(sin(Time.get_ticks_msec() / 120.0)) * 3.0
					draw_string(font, top - Vector2(12, 13 + hop), "뚝딱", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.9, 0.6))
				elif t.waiting_carpenter(b):
					draw_string(font, top - Vector2(24, 13), "건축공 기다림", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.75, 0.5))
				continue
			var badge: String = lg.craft_badge(b)
			if badge == "":
				badge = t.kitchen.badge(b)  # 식당 · 빵집 (C-130): 「22/30」 · ✓ · 0
			if badge != "":  # 가공 주문 (C-077): 건물 머리 왼쪽 위에 남은 수 · ∞ · ✓ · 0 (흐린 빨강)
				var bc: Color = {"∞": Color(1.0, 0.85, 0.45), "✓": Color(0.55, 0.95, 0.55), "0": Color(0.9, 0.4, 0.4, 0.75)}.get(badge, Color.WHITE)
				var at: Vector2 = grid.cell_to_screen(Vector2(b.pos)) + Vector2(cs * 0.15, -cs * 0.15)
				var bw: float = maxf(font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6.0, 15.0)
				draw_rect(Rect2(at - Vector2(bw / 2.0, 8), Vector2(bw, 15)), Color(0.06, 0.05, 0.08, 0.8))
				draw_rect(Rect2(at - Vector2(bw / 2.0, 8), Vector2(bw, 15)), Color(bc, 0.8), false, 1.0)
				draw_string(font, at + Vector2(-bw / 2.0 + 3.0, 4), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, bc)
			var text: String = ""
			if t.guest_seats_of(b) > 0 and lg.guests_waiting(int(b.uid)) > 0:  # 자리가 참 (C-213)
				text = "만석 · %d명 기다림" % lg.guests_waiting(int(b.uid))
			elif not t.book.seated(b.uid, "day").is_empty() or not t.book.seated(b.uid, "night").is_empty():
				text = {"full": "창고 가득", "input": "원료 없음", "held": "공사 몫 남김"}.get(lg.stop_reason(b), "")
			if text == "":
				continue
			var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_rect(Rect2(top - Vector2(w / 2.0 + 3, 12), Vector2(w + 6, 15)), Color(0, 0, 0, 0.6))
			draw_string(font, top - Vector2(w / 2.0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.9, 0.6))

	## 치울 곳 (C-153): 주황 테두리 + 도끼 (나무) · 곡괭이 (돌) · 망치 (잔해), 치우는 중이면 진행 막대.
	## 줄 순번은 철거 도구를 쥐었거나 공사 줄을 열었을 때만 (나무가 많으면 지저분해서)
	const CLEAR_COLOR: Color = Color(1.0, 0.6, 0.2)
	func _draw_clear_marks(t: TerritoryLogic, grid: GridView, cs: float) -> void:
		var font: Font = ThemeDB.fallback_font
		for pop: Dictionary in scene._pops:  # 「+나무 2」 떠오름
			var k: float = 1.0 - float(pop.left) / scene.POP_SECONDS
			var at: Vector2 = grid.cell_to_screen(Vector2(pop.cell) + Vector2(1.0, 0.0)) - Vector2(0, cs * 0.3 + k * cs * 0.8)  # 2×2칸 가운데 위 (C-234)
			var tw: float = font.get_string_size(String(pop.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(font, at - Vector2(tw / 2.0, 0), String(pop.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.92, 0.6, 1.0 - k * k))
		if t.clear_jobs.is_empty():
			return
		var numbers: bool = scene._mode == Mode.DEMOLISH or scene.queue_open()
		var rank: int = 0
		for item: Dictionary in t.work_queue():
			rank += 1
			if item.kind != "clear":
				continue
			var job: Dictionary = item.job
			var cells: Array[Vector2i] = t.clear_cells(job)
			if cells.is_empty():
				continue
			var lo: Vector2i = cells[0]
			var hi: Vector2i = cells[-1]
			var foot: Rect2 = grid.cell_rect(Vector2(lo), Vector2(hi - lo + Vector2i.ONE))
			if String(job.kind) != "ruin":  # 나무 · 돌 하나 = 짝수 2×2칸 네모 (반만 남은 것도, C-234)
				foot = grid.cell_rect(Vector2(lo.x - posmod(lo.x, 2), lo.y - posmod(lo.y, 2)), Vector2(2, 2))
			draw_rect(foot.grow(-1), Color(CLEAR_COLOR, 0.9), false, maxf(cs * 0.06, 1.5))
			var tool: String = {"F": "axe", "R": "pick"}.get(String(job.kind), "hammer")
			_draw_tool(tool, foot.get_center() + Vector2(0, cs * 0.1), -35.0, 1.0, cs * 0.7)
			var top: Vector2 = Vector2(foot.get_center().x, foot.position.y)
			if float(job.work_min) > 0.0:
				var bar := Rect2(top - Vector2(cs * 0.4, 6), Vector2(cs * 0.8, 4))
				draw_rect(bar.grow(1), Color(0, 0, 0, 0.7))
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * t.clear_progress(job), bar.size.y)), CLEAR_COLOR)
			elif bool(job.get("blocked", false)):
				draw_string(font, top - Vector2(cs * 0.4, 2), "길이 막힘", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.5, 0.45))
			if numbers:
				draw_string(font, foot.position + Vector2(2, 10), str(rank), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.9, 0.6))

	## 점선 네모 (예비 현장 테두리, C-081)
	func _dashed_rect(r: Rect2, color: Color, dash: float) -> void:
		var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, dash)


	## 빈 의자 하나 (pos = 의자 아래 가운데): 등받이 · 앉는 판 · 다리 두 개, 검은 테두리
	func _chair(pos: Vector2, cs: float, color: Color) -> void:
		var u: float = maxf(cs * 0.09, 2.0)
		var parts: Array[Rect2] = [Rect2(pos + Vector2(-2 * u, -7 * u), Vector2(u, 5 * u)), Rect2(pos + Vector2(-2 * u, -3 * u), Vector2(4 * u, u)),
			Rect2(pos + Vector2(-2 * u, -2 * u), Vector2(u, 2 * u)), Rect2(pos + Vector2(u, -2 * u), Vector2(u, 2 * u))]
		for r in parts:
			draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
		for r in parts:
			draw_rect(r, color)

	## 2×2 칸 묶음에서 같은 땅(나무 F · 바위 R)인 첫 칸에만 솟는 그림 (C-178: 나무 44×64 · 바위 32×28 = 칸 2개 넓이)
	static func _object_anchor(t: TerritoryLogic, cell: Vector2i, ch: String) -> bool:
		var base := Vector2i(cell.x - posmod(cell.x, 2), cell.y - posmod(cell.y, 2))
		for q: Vector2i in [base, base + Vector2i(1, 0), base + Vector2i(0, 1), base + Vector2i(1, 1)]:
			if t.base_ground(q) == ch:
				return q == cell
		return false

	## 서 있는 사람 그림 하나 (발 = pos, 16×32 그림을 지도 배율대로, C-178 · 구울은 옛 그림 그대로). 그림이 없으면 동그라미.
	## 앞(아래 줄) 건물·나무 그림에 가려지는 자리면 반투명 + 외곽선 (C-008 2장)
	## 몸 다섯 점 (C-236, 발 자리에서 잰 도트: 폭 18 · 키 25): 머리 · 가슴 · 허리 · 양 어깨. 시트 칸 크기와 상관없음 (동료 칸 40×40은 위 · 옆이 빔)
	const BODY_POINTS: Array[Vector2] = [Vector2(0, -22), Vector2(0, -16), Vector2(0, -10), Vector2(-6, -17), Vector2(6, -17)]
	const BODY_DOTS := Vector2(18, 25)
	const BEHIND_ALPHA: float = 0.65
	const FADE_SECONDS: float = 0.25
	## 사람 열쇠 → {a 지금 투명도, ms 마지막으로 본 때}. 실제 시간으로 옮겨 감 (일시정지 중에도)
	var _fades: Dictionary = {}

	## 앞줄 그림에 몸이 가려졌나 (C-236): 몸 다섯 점 중 셋 이상이 앞줄 그림의 칠해진 도트에 덮임 (여러 그림이 나눠 가려도 합쳐 셈). 그림이 없으면 (색 상자) 네모로
	static func body_covered(sprites: Array[Dictionary], at: Vector2, foot: Vector2, cs: float, art: float) -> bool:
		var k: float = cs / 16.0
		var body := Rect2(foot - Vector2(BODY_DOTS.x / 2.0, BODY_DOTS.y) * k, BODY_DOTS * k)
		var front: Array[Dictionary] = []
		for s: Dictionary in sprites:
			if s.get("open", false):  # 바닥만 있는 마당 (대련장, C-294): 안에 선 사람을 안 가림
				continue
			if GridView.is_behind(at, s) and (s.rect as Rect2).intersects(body):
				front.append(s)
		if front.is_empty():
			return false
		var hits: int = 0
		for d: Vector2 in BODY_POINTS:
			var pt: Vector2 = foot + d * k
			for s: Dictionary in front:
				var r: Rect2 = s.rect
				if r.has_point(pt) and (s.get("tex") == null or PixelArt.opaque_at(s.tex, (pt - r.position) / art)):
					hits += 1
					break
		return hits >= 3

	## 가려짐 투명도를 목표 값으로 스르르 (C-236). 열쇠가 없으면 바로
	func _fade_alpha(fade_key: String, target: float) -> float:
		if fade_key == "":
			return target
		var now: int = Time.get_ticks_msec()
		var f: Dictionary = _fades.get(fade_key, {"a": target, "ms": now})
		var dt: float = clampf(float(now - int(f.ms)) / 1000.0, 0.0, FADE_SECONDS)
		f.a = move_toward(float(f.a), target, dt * (1.0 - BEHIND_ALPHA) / FADE_SECONDS)
		f.ms = now
		_fades[fade_key] = f
		return float(f.a)

	## 한동안 안 그린 사람의 투명도 기억은 지움
	func _prune_fades() -> void:
		var now: int = Time.get_ticks_msec()
		for key: String in _fades.keys():
			if now - int(_fades[key].ms) > 1000:
				_fades.erase(key)

	func _person(tex: Texture2D, pos: Vector2, cs: float, tint: Color, at: Vector2, facing: float = 1.0, look: int = 0, frame: int = 0, fade_key: String = "") -> void:
		var sheet: Texture2D = PixelArt.walk_sheet(tex)
		var size := Vector2(cs, cs * 2.0) if tex == null else Vector2(tex.get_size()) * (cs / 16.0)  # 그림 크기대로 (영지민 16×32 · 구울 16×24)
		var cell: Vector2 = PixelArt.walk_cell(sheet)  # 한 칸 크기는 시트마다 (영지민 18×29 · 동료 40×40, C-230)
		if sheet != null:
			size = cell * (cs / 16.0)
		var rect := Rect2(pos - Vector2(size.x / 2.0, size.y), size)
		var behind: bool = body_covered(scene._grid.sprites, at, pos, cs, scene._grid.art_scale())
		if fade_key != "":
			_behind[fade_key] = behind  # 누르는 자리가 다시 안 재게 (C-276)
		tint.a *= _fade_alpha(fade_key, BEHIND_ALPHA if behind else 1.0)  # 몸이 정말 가려질 때만 살짝 흐리게, 스르르 (C-236)
		if tex == null:
			draw_circle(rect.get_center(), cs * 0.25, tint)
		elif sheet != null or facing < 0.0:  # 네 방향 시트 · 왼쪽을 볼 땐 좌우를 뒤집어 그림
			draw_set_transform(pos, 0.0, Vector2(-1.0 if facing < 0.0 else 1.0, 1.0))
			var box := Rect2(Vector2(-size.x / 2.0, -size.y), size)
			if sheet != null:
				draw_texture_rect_region(sheet, box, PixelArt.walk_region(look, frame, cell), tint)
			else:
				draw_texture_rect(tex, box, false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(tex, rect, false, tint)
