class_name TerritoryScene
extends DayScreen
## 영지 설계 화면 (screens.md ⑧, territory.md). 새벽: 개간·건설·동료 배치 → 낮 시작 → 집사 보고 → 해 질 녘 출발.
## 규칙은 TerritoryLogic(런이 들고 있음)에 맡기고, 여기서는 그리기·입력만. 마우스 중심 (controls.md 3장).
## 지도가 창 전체 (카메라: 휠 확대 · 오른쪽/휠 드래그·WASD 이동 · Home 전체), 나머지 UI는 지도 위에 떠 있는 창 (C-006).
## 지도는 네모 칸 3/4 시점 (C-008): 바닥은 정사각형, 건물·나무는 앞면이 위로 솟고 아래 줄일수록 앞.
## 칸 클릭 = 건물 선택 / 짓기 / 개간.

const MENU_SCENE: String = "res://scenes/ui/title.tscn"
## 접힌 창 기억 (할 일 · 사건 기록 · 일자리 목록). 이 컴퓨터에만
var prefs_path: String = GameStore.user_file("territory_ui.cfg")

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

var the_run: RunState
var terr: TerritoryLogic
var tool_mode: Mode = Mode.SELECT
## 오른쪽 클릭으로 지운 도로 칸 수 (저장 안 함, 1일 꼭 따라가기 「길 지우기」가 단계 시작 때 값과 비교, C-131)
var roads_erased: int = 0
## 서장 (C-139): 조건을 보는 간격 · 세바스 한 줄을 띄운 마지막 단계
var _opening_wait: float = 0.0
var bell := GateBell.new()  # 갈림길 면접 종 (C-220)
var _opening_said: String = ""
var building_now: String = ""
var move_uid: int = 0  # 옮기는 건물 (C-072, Mode.MOVE)
var selected_uid: int = 0
## 방금 완공된 일하는 건물 (screens.md ⑧-1): 그 건물을 눌러 창을 열면 빈 칸 「+」가 칸이 다 찰 때까지 깜빡임 (창은 저절로 안 열림, C-246)
## 침대 「+」를 눌러 다친 동료 목록이 펼쳐진 건물 (0 = 없음)
var bed_pick_uid: int = 0
var flash_uid: int = 0
var hover_cell: Vector2i = Vector2i(-1, -1)
## 벌목 · 채석 도구 (C-021 ④): 주문할 땅 "F" 숲 · "R" 바위, 왼쪽 드래그를 시작한 칸 (안 누르는 중이면 -1)
var box_from: Vector2i = Vector2i(-1, -1)

## 팀버본식 HUD (screens.md ⑧-1): 네 구석 + 자원 바 + 도구 바
var hud: TerritoryHud
## 대분류 탭 · 왼쪽 패널 · 「지금 가장 급한 일」 (C-028)
var tabs: TerritoryTabs
## 세바스의 안내 (C-027 · C-061): 1일 꼭 따라가기 · 영지의 처음 하는 일을 살핌 (화면 맨 위 층)
var guide_flow: TerritoryGuide
var grid_view: GridView
var side_box: VBoxContainer
## 아래 도구 바 (도구 · 건물 묶음 · 관리)
var bar_now: HBoxContainer
## 왼쪽 위 「영주」 탭 · 인벤토리 · 칙령 · 상태창 · 동료 (C-092)
var lord_menu: LordMenu
## 낮 시계 (분, 06:00 = 360 → 18:00 = 1080). 실제 1초 = 1.5분 (rules.minutes_per_second, day-cycle.md 0장). 18:00이면 집사 보고
## 한 시간마다 terr.work_hour() (생산·공사·수면 1/12씩, R-09). 영지에 다시 들어오면 이미 지난 시간부터
var minute: float = TerritoryHud.DAY_START
## 0 일시정지 · 1 1배 · 2 2배
var day_speed: int = 1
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
var cutscene: Control
var _grade_shown: bool = false
## 새 게임 세바스 대화창 (2026-12-09, 떠 있는 동안 시계 멈춤) · 대사
var talk: SebasDialog
## 상점 화면 (C-086, 열려 있는 동안 시계 멈춤) · 상인 방문을 물은 날
var shop_screen: ShopScreen
## 창고 창 (C-140)
var storage_screen: StorageWindow
var vault_screen: VaultWindow
## 지하실 지도 (C-154): 영지 지도 대신 보이는 뷰 · 지금 지하실에 있나 · 연구 창 · 무너진 벽 작은 창 · [영지로]
var cellar: CellarView
var in_cellar: bool = false
var research_screen: ResearchWindow
## 대장간 창 (C-278)
var smithy_screen: SmithyScreen
var wall_box: PanelContainer
var _cellar_exit: Button
## 지도 위 연출 「관과 책상」 (C-154)
var map_scene: MapCutscene
## 승급 연출 중 땅 모습 (C-210): {from: 앞 단계, t: 숲이 물러난 정도 0~1, cross: 이정표가 선 정도 0~1}. 비면 지금 땅 그대로
var land_fx: Dictionary = {}
## 밤 출정 연출 (C-210, 떠 있는 동안 시계 멈춤)
var departure: DepartureFx
## 일지 창 · 낮 퀘스트 보상 창 (C-141)
var journal: JournalWindow
var quest_reward: QuestRewardWindow
## 낮에 보는 밤의 땅 지도 (C-222)
var day_map: DayMapWindow
## 할 일 상자 머리의 「일지」 버튼 (새 서브 = 점)
var journal_button: Button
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
	"{stern} 역병으로 비고, 장부에서도 지워진 마을입니다. 주인이 없으니 먼저 일군 사람이 주인이지요.",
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
var bubbles: Array[Dictionary] = []
## 다 치운 칸 머리 위 「+나무 2」 (C-153): [{cell, text, left (초)}]. PeopleLayer가 떠오르며 흐려지게 그림
var pops: Array[Dictionary] = []
const POP_SECONDS: float = 1.6
var _chatter_wait: float = CHATTER_GAP
var _chatter_rng := RandomNumberGenerator.new()
## ④ 사건 기록 (오늘): "09:40 …"
var event_lines: Array[String] = []
## 포탈 확인 창 (screens.md ⑱) · 포탈 「예」로 낮을 빨리 감았나 (18:00 순서 다음 바로 사냥 맵, C-068)
var portal_box: PanelContainer
var portal_after_report: bool = false
## 낮에 성의 포탈 「예」로 감았나: 18:00 순서 다음 포탈 지도가 저절로. 저장 안 함
var gate_map_after: bool = false
## C-068: 새벽까지 빨리 감는 중 · 광장 축제 연출 (떠 있는 동안 시계 멈춤) · 22:00 「쉬시겠습니까?」 안내를 봤나
var to_dawn: bool = false
## 새 이야기 서장: 낮 할 일을 다 하고 18:00을 기다릴 때 [저녁까지 ▶▶]로 감는 중 (18:00 · 창이 뜨면 멈춤). 저장 안 함
var to_dusk: bool = false
## 나갈 시간 표시 (C-253): 18:00 순서 (식사 → 감찰 → 축제)가 도는 중 · 횃불 화르륵 시작 (people._time 기준) · 지금 보이는지. 저장 안 함
var dusk_busy: bool = false
var gate_flare_at: float = -10.0
var _sign_lit: bool = false
## 갈림길 이정표 자리 (갈림길 칸 기준 · 칸 수, C-247 · C-253)
const SIGN_POS := Vector2(-1.8, -0.6)
const SIGN_CELLS := Vector2(2.5, 1.4)
## 영지를 떠나는 중 (다음 프레임에 화면이 바뀜): 그동안 시계 · 저녁 순서를 멈춤
var leaving: bool = false
## 출정 연출로 걸어 나가는 파티 id (C-279): 영지 쪽 그림을 안 그림. 연출 뒤 장면이 바뀌므로 비우지 않음
var leaving_ids: PackedStringArray = []
var _fx: FestivalFx
## 새벽까지 넘길 때 배속 (게임 분 / 실제 초 · 배속 1 기준)
const DAWN_SKIP_SPEED: float = 120.0
var prompt: Label
var report_box: VBoxContainer
## 오른쪽 위: 세바스의 할 일 (0~4일) + 집사 지침 (day-play.md 9-2, day-events.md 1장)
var todo_box: VBoxContainer
var day_done: bool = false
## 성을 골랐나 (성 패널)
var castle_selected: bool = false
## 영주 집 창의 탭 (C-336): "house" 영주 집 · "quests" 의뢰 (게시판이 붙은 뒤에만 보임)
var castle_tab: String = "house"
## 고른 폐허 id (폐허 패널, day-play.md 9-1)
var selected_ruin: String = ""
## 오른쪽 창: "" 없음 / "residents" 사람 큰 창 (가운데, 영지민 · 동료 · 관리인 탭, C-107 · C-238) / "resident:<id>" 영지민 상태창 / "hunter:<id>" 동료 상태창 (C-249) / "sup:<id>" 관리인 상태창 (C-276)
## / "ghoul:<id>" 구울 / "prison" 지하 감옥 / "oath" 피의 서약 (screens.md ⑮)
var side_view: String = ""
## 영지민 관리창 (C-107): side_view == "residents"일 때 보임. 거르기는 아래 resident_filter
var manager: ResidentManager
## 영지민 상태창 탭 (work 일 · 집 · mood 기분 · people 사람, 2026-12-09)
var resident_tab: String = "work"
## 오른쪽 동료 상태창에서 마지막에 본 탭 (영지민 탭과 따로)
var hunter_tab: String = "work"
## 예전 영지민 패널 (3줄 · 일 현황): 영지민 명단 맨 위에 붙였다 뗐다 함 (창을 다시 그려도 안 버림)
var people_box: Control
## Tab 저장소 오버레이 (C-042): 토글 모드에서 켜져 있나
var storage_on: bool = false


## 저장소 현황 오버레이를 그리나: 기본은 Tab을 누르는 동안, ≡ 설정 「토글」이면 한 번 눌러 켜고 끔
func storage_overlay_on() -> bool:
	if is_instance_valid(shop_screen) or is_instance_valid(smithy_screen):  # 상점 · 대장간 창에선 Tab = 탭 넘기기 (C-086 · C-278)
		return false
	return storage_on if bool(pref("storage_toggle", false)) else Input.is_action_pressed("storage_overlay")


func _exit_tree() -> void:
	if get_window().size_changed.is_connected(_apply_ui_scale):
		get_window().size_changed.disconnect(_apply_ui_scale)
	UiScale.reset(get_window())  # 전투 · 밤 지도는 원래 배율 (C-182)
	if people_box != null and people_box.get_parent() == null:
		people_box.free()  # 명단이 닫혀 있으면 트리 밖에 있음
var resident_filter: String = ""
## 지도 위 영지민 동그라미 (걷기·클릭)
var people: PeopleLayer
## 선발대가 오는 날 오후: 먼 북소리 · 숨는 마을
var eve: RaidEve
## 건물을 누르면 나는 소리
var building_sounds := BuildingSounds.new()
var last_result: String = ""
## 지도 위에 떠 있는 UI 층 (C-006): 빈 곳은 클릭이 지도로 지나감
var ui_root: Control
var shade_now: ColorRect
const SHADE_ALPHA: float = 0.55
const SHADE_SECONDS: float = 0.15
## ⑦ 선택 창 (고른 것이 있을 때만) · ⑧ 할 일 창 (접기) · ⑨ 경고 묶음 · 안내 말풍선 · 보고 창 배경
var select_panel: PanelContainer
var _select_style_dark: int = -1  # 선택 창에 건 모양: 0 밝은 종이 · 1 지하실 (C-216)
## 건물 창 맨 아래 고정 버튼 줄 (C-181)
var select_foot: HBoxContainer
## 선택 창 ✕ 줄 (건물 창은 머리 줄에 ✕가 있어 숨김, C-181)
var select_close: Button
## 칸 「+」 목록 (C-065): 건물 창 옆
var picker: SeatPicker
var select_scroll: ScrollContainer
## 가운데 줄 (위 HUD와 아래 도구 바 사이): 선택 창 높이 한도
var middle: HBoxContainer
var todo_panel: PanelContainer
var todo_toggle: Button
var todo_badge: Label
var warn_box: VBoxContainer
## 경고마다 다음에 갈 대상 차례 (같은 경고를 다시 누르면 다음 대상)
var _warn_index: Dictionary = {}
var prompt_panel: PanelContainer
var _prompt_last: String = ""
var _prompt_time: float = 0.0
var report_panel: PanelContainer
## 사건 · 결산 · 넘친 물건 창 뒤: 답하기 전에는 다른 창을 못 열게 누르는 것을 막음 (안 보임)
var report_veil: Control
var prefs: ConfigFile = ConfigFile.new()
## 툴팁 (C-011, screens.md ⑧-1): 마우스를 0.4초 올리면 뜸. 짓기 목록 카드 · 도로 · 인벤토리 · 지도 위 사람 (지도 위 건물 · 영주 집은 안 뜸, C-243)
const TIP_DELAY: float = 0.4
var tip_now: PanelContainer
var tip_label: RichTextLabel
var _tip_key: String = ""
var _tip_wait: float = 0.0
var _tip_shown: float = 0.0
## UI 쪽(짓기 목록 등)에서 올린 것: 컨트롤 · 키 · 글 만드는 함수
var _tip_ui: Dictionary = {}

## 그리는 자리 (칸 가운데, 소수)
var lord_draw: Vector2 = Vector2.ZERO
## 포탈 창 틀에 지금 뜬 것: "portal"(Enter = 예) · "modal"(동료 고르기 · 게임 오버)
var modal_kind: String = ""
## 갈림길 면접 · 의심 사건 · 감찰 창 (C-020)
var first_ui: FirstDaysUi
var ledger_ui: LedgerUi  # 결산 창 · 태업 · 세율 · 구인 공고 (C-186)


## 창 크기에 맞춰 UI 배율 (C-182, UiScale)
func _apply_ui_scale() -> void:
	UiScale.apply(get_window())


func _ready() -> void:
	the_run = GameStore.now.run
	if the_run == null or the_run.territory == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	terr = the_run.territory
	terr.work_began.connect(_on_work.bind("hammer"))
	terr.work_finished.connect(_on_work.bind("built"))
	GameStore.now.ambience.follow(self, _ambience)
	_apply_ui_scale()  # 큰 창에선 UI를 줄임 (C-182): UI를 만들기 전에
	get_window().size_changed.connect(_apply_ui_scale)
	minute = TerritoryHud.DAY_START + terr.minute
	terr.day = the_run.territory_day()
	terr.gate.offers = {}  # 동료는 면접으로 안 옴 (C-099: 감독 ★4는 밤 기한 구출)
	the_run.sync_companions_to_territory()
	_view_back = _saved_view()
	if not _view_back.is_empty():  # 끝낸 화면 그대로 (C-242): 시계 (소수까지, 걷던 사람이 칸 사이 같은 자리에) · 배속
		minute = clampf(float(_view_back.get("minute", minute)), minute, minute + 0.999)
		day_speed = clampi(int(_view_back.get("speed", 1)), 0, 3)
	if not the_run.prologue:
		terr.shop.restock()  # 상점 아침 물건 (장날이면 금색 칸, C-086)
	terr.book.assign_homes()
	terr.book.assign_jobs()
	lord_draw = Vector2(terr.lord_at()) + Vector2(0.5, 0.5)
	HudBuilder.build_ui(self)
	first_ui = FirstDaysUi.new(self, terr)
	ledger_ui = LedgerUi.new(self, terr)
	_grade_shown = terr.minute > 0  # 낮에 불러오면 (C-207) 아침 감찰 등급 창을 또 안 띄움
	add_event("%d일 아침이 밝았다." % terr.day if terr.minute == 0 else "%d일 %02d:%02d부터 이어집니다." % [terr.day, int(minute) / 60 % 24, int(minute) % 60])
	for line in terr.start_day():  # 06:00 정리 (새벽 사건·일자리·아침 자원). 낮 도중 다시 들어오면 이미 했으니 빈 배열
		add_event(line)
	refresh()
	if GameStore.now.depart_on_arrival:  # 출발 준비 화면에서 첫 밤을 나섬
		GameStore.now.depart_on_arrival = false
		(func() -> void: PortalSide.portal_go(self)).call_deferred()
	elif opening_due():
		OpeningFlow.play_opening(self)
	elif the_run.dawn_pending:
		EveningFlow.start_dawn(self)
	elif terr.wages.pending:  # 결산 창을 닫기 전에 저장한 판 · 테스트 영지 (C-186)
		EveningFlow.after_dawn(self)
	else:
		terr.gate.open_today()  # 갈림길에 온 사람이 있으면 종이 울림 (C-220)


## 공사를 시작함 · 끝냄
func _on_work(sound: String) -> void:
	UiSounds.cue(sound)


## 음악 밑에 깔 배경 소리: 낮 숲 → 해가 지면 밤 숲. 컷신 · 지하실, 선발대의 북이 울리는 동안은 고요
func _ambience() -> String:
	if is_instance_valid(cutscene) or is_instance_valid(map_scene) or in_cellar or RaidEve.due(the_run):
		return ""
	return "night" if day_done or minute - TerritoryHud.DAY_START >= terr.rules.dusk_minute else "day"


## 새 게임 1일인데 오프닝 질문 (안내 받기 · 혼자 하기)에 아직 답하지 않았나
func opening_due() -> bool:
	return the_run.prologue and the_run.quiet_day == 1 and terr.minute == 0 and terr.only_start_village() and terr.gate.gate_day != terr.day and not the_run.field_flags.has(TestPreset.NO_CUTSCENES)


# ── 낮 시계 (screens.md ⑧-1 ③, controls.md 1-1) ─────

## 영지민 혼잣말: 시계가 갈 때만 CHATTER_GAP초마다 한 명 (떠 있는 말이 CHATTER_MAX개 아래일 때). 말풍선은 PeopleLayer가 그림
func _update_chatter(delta: float) -> void:
	if modal_up():  # 묻는 창이 떠 있으면 말풍선도 그대로
		delta = 0.0
	for pop: Dictionary in ClearWork.take_clear_pops(terr):
		pops.append({"cell": pop.cell, "text": pop.text, "left": POP_SECONDS})
	for pop: Dictionary in terr.logistics.look_pops:  # 분수대 · 동상을 다 봄 「기분 +3」
		pops.append({"cell": pop.cell, "text": pop.text, "left": POP_SECONDS})
	terr.logistics.look_pops.clear()
	for pop in pops:
		pop.left -= delta
	pops = pops.filter(func(pop: Dictionary) -> bool: return pop.left > 0.0)
	for b in bubbles:
		b.left -= delta
	bubbles = bubbles.filter(func(b: Dictionary) -> bool: return b.left > 0.0 and (b.has("key") or not terr.book.by_id(int(b.pid)).is_empty()))
	var asleep: bool = terr.minute >= terr.work_end() and not terr.life.evening()  # 근무가 끝나 모두 잠 (C-068)
	var running: bool = chatter_on and not day_done and not asleep and not to_dawn and not to_dusk and day_speed > 0 and not report_box.visible and not is_instance_valid(cutscene) and not is_instance_valid(talk) and not is_instance_valid(_fx) and not modal_up() and not guide_flow.holds_clock()
	if not running:
		terr.logistics.look_lines.clear()
		terr.book.shout_queue.clear()  # 빨리 감기 · 창이 떠 있는 동안 스스로 앉은 말은 버림
		return
	while not terr.book.shout_queue.is_empty():  # 자발적 일손 (C-160): 머리 위 「제가 해 볼게요!」
		var pid: int = terr.book.shout_queue.pop_front()
		bubbles = bubbles.filter(func(b: Dictionary) -> bool: return int(b.pid) != pid)
		bubbles.append({"pid": pid, "text": terr.rules.volunteer_line, "left": CHATTER_SECONDS})
	if _chatter == null or _chatter.terr.get_ref() != terr:
		_chatter = ChatterLogic.new(terr)
	for look: Dictionary in terr.logistics.look_lines:  # 분수대 · 동상 앞의 한마디
		var words: String = _chatter.look_line(String(look.key), _chatter_rng)
		if words != "":
			bubbles = bubbles.filter(func(b: Dictionary) -> bool: return int(b.pid) != int(look.pid))
			bubbles.append({"pid": int(look.pid), "text": words, "left": CHATTER_SECONDS})
	terr.logistics.look_lines.clear()
	_chatter_wait -= delta
	if _chatter_wait > 0.0 or bubbles.size() >= CHATTER_MAX:
		return
	_chatter_wait = CHATTER_GAP
	if _chatter_rng.randf() < 0.35:  # 낮 사건에 낀 사람의 말 (C-309)
		var scene_said: Dictionary = LieUi.say()
		if scene_said.is_empty():
			scene_said = terr.day_scenes.say()
		if not scene_said.is_empty() and not bubbles.any(func(b: Dictionary) -> bool: return String(b.get("key", "p:%d" % int(b.pid))) == String(scene_said.key)):
			bubbles.append({"pid": -1, "key": scene_said.key, "text": scene_said.text, "left": CHATTER_SECONDS})
			return
	var said: Dictionary = _chatter.pick(_chatter_rng, bubbles.map(func(b: Dictionary) -> int: return int(b.pid)))
	if not said.is_empty():
		bubbles.append({"pid": said.pid, "text": said.text, "left": CHATTER_SECONDS})


func _process(delta: float) -> void:
	if hud == null:
		return
	todo_panel.visible = not select_panel.visible and not in_cellar  # 오른쪽 줄: 선택 창이 뜨면 할 일은 잠깐 숨김 (닫으면 다시) · 지하실엔 없음 (C-154)
	if in_cellar and cellar.selected == "jail" and side_view != "prison":  # 감옥 창을 닫으면 외곽선도
		cellar.selected = ""
	# 멈추는 때: 일시정지, 새벽 소식·알현·오프닝·집사 보고 창이 떠 있는 동안 (day-cycle.md 0장)

	# 넘침 (C-059 1장): 한꺼번에 들어온 것이 상한을 넘으면 「넘친 물건」 창 — 포탈 창 틀이라 떠 있는 동안 시계가 멈춤
	if terr.logistics.overflowing() and not OpeningFlow.storage_soon(self) and not TownWindows.answer_up(self) and not windows_up() and not is_instance_valid(shop_screen) and not leaving:  # 큰 창에서 하던 일이 넘치게 했으면 그 창을 닫은 뒤에
		GameStore.now.first("first_overflow", "Discard", show_overflow)  # 처음이면 세바스 먼저 (C-061)
	_opening_wait -= delta
	if _opening_wait <= 0.0:  # 서장 (C-139): 0.5초마다 지금 단계 조건
		_opening_wait = 0.5
		opening_check()
		SmithyGuide.check(self)  # 대장간: 목걸이 다음 무기 주문 → 장착
		OpeningFlow.main_check(self)  # 새 이야기의 장 제목 · 세바스 한 줄 (C-321)
		_unlock_check()  # 열림 사슬 (C-148)
		_cellar_check()  # 지하실이 열릴 때 (C-154)
		if the_run != null and the_run.spoils.quest_rewards_pending():  # 다른 창 때문에 미뤄 둔 퀘스트 보상
			TownWindows.open_quest_reward(self)
	if _unlock_bubble_left > 0.0:
		_unlock_bubble_left -= delta
		unlock_bubble.visible = _unlock_bubble_left > 0.0
	EveningFlow.check_act2(self)  # 2막의 아침 장면
	EveningFlow.check_baron_envoy(self)  # C-136: 4일 남작의 사자 (상인보다 먼저)
	EveningFlow.check_merchant(self)
	_check_wanderers()
	_check_bell()
	bell.tick(delta, grid_view)
	if to_dusk and TodoCard.new_thing(dusk_seen, TodoCard.open_things(the_run)):  # 새 사람 · 일이 생김
		to_dusk = false
		add_event("넘기기를 멈췄습니다. 새 일이 생겼습니다.")
		refresh()
	if to_dusk and (selection_open() or tool_mode != Mode.SELECT):  # 건물을 누르거나 도구를 쥠: 볼일이 생긴 것
		to_dusk = false
		refresh()
	if not to_dusk and terr.day == 1 and EveningFlow.guide_dusk_due(self):
		EveningFlow.start_dusk_skip(self)
	if to_dusk and not EveningFlow.can_skip_to_dusk(self):  # 18:00이 됐거나 창 · 안내가 뜸 (낮 사건 · 넘침 …): 감기를 멈춤. 버튼은 다시 누를 수 있음
		to_dusk = false
		refresh()
	if not day_done and not leaving and not report_box.visible and not is_instance_valid(cutscene) and not is_instance_valid(talk) and not is_instance_valid(_fx) and not modal_up() and not is_instance_valid(shop_screen) and not windows_up() and day_speed > 0 and not guide_flow.holds_clock():
		minute += delta * terr.rules.minutes_per_second * day_speed * (DAWN_SKIP_SPEED if to_dawn or to_dusk else 1.0)  # 낮 1초 = 1.5분 (C-118)
		_run_hours()
		_first_day_moments()
		_check_reasons()  # 기침 · 방어 권유 · 유품 (C-138)
		if not report_box.visible and terr.wages.strike_due():  # 07:00 태업 (C-186)
			ledger_ui.show_strike()
		if the_run.manual_bedtime():  # 첫 사냥 전: 18:00 뒤에도 영지 그대로 → 근무가 끝나면 자동으로 잠 (C-039, residents.md 7-2)
			if minute >= bed_minute():
				minute = bed_minute()
				_go_to_bed()
		else:
			EveningFlow.evening(self)
	_update_daylight(delta)
	_update_chatter(delta)
	hud.tick(delta)
	tabs.tick_dock()
	if not terr.logistics.deposits.is_empty():  # 보관 건물에 들어온 짐 → 자원 칸 위 "+2 나무" (C-009)
		if not day_done:
			hud.show_gains(terr.logistics.deposits)
			WorkMotion.add_pops(terr.logistics.deposits)  # 일꾼 머리 위 +n (C-179)
		terr.logistics.deposits.clear()
	report_panel.visible = report_box.visible
	cellar.calls = in_cellar and terr.research.calls(terr)
	report_veil.visible = report_box.visible or portal_box.visible
	shade_now.color.a = move_toward(shade_now.color.a, SHADE_ALPHA if TownWindows.center_window_up(self) else 0.0, SHADE_ALPHA * delta / SHADE_SECONDS)
	ledger_ui.tick()
	_camera_keys(delta)
	_update_prompt(delta)
	_update_tip(delta)


## C-076: 1일 떠돌이 3명이 갈림길에 옴 (벌목장 놓기 · [혼자 하기]는 첫 완공 또는 10:00). [안내 받기]는 꼭 따라가기 ④가 대화창 · 종 고리,
## [혼자 하기]는 세바스 한 마디 (종을 누르면 면접, C-220)
func _check_wanderers() -> void:
	if terr.day != 1 or day_done or leaving or report_box.visible or is_instance_valid(cutscene) or is_instance_valid(talk) or is_instance_valid(map_scene) or modal_up():
		return
	if not terr.wanderers_ready() or not terr.gate.arrive_wanderers():
		return
	add_event("갈림길에 떠돌이 셋이 와 있다.")
	if terr.guide_on or the_run.field_flags.has(TestPreset.NO_CUTSCENES):
		return
	GameStore.now.first_guide.say(guide_flow.lines_of("first_wanderers"), func() -> void: pass)


## 갈림길 면접 종 (C-220): 기다리는 사람이 늘면 종이 울림 (창은 안 뜨고 시계도 그대로). 종을 누르면 면접
func _check_bell() -> void:
	var n: int = terr.gate.waiting()
	if n <= bell.told:
		bell.told = n
		return
	if day_done or leaving or in_cellar or report_box.visible or is_instance_valid(cutscene) or is_instance_valid(talk) or is_instance_valid(_fx) or is_instance_valid(map_scene) or modal_up():
		return
	bell.told = n
	bell.ring(self)
	var line: String = "갈림길 종이 울립니다. 면접 볼 사람이 %d명 기다립니다. 종을 누르면 면접을 시작합니다." % n
	add_event(line)
	prompt.text = line
	refresh()


## 종을 누름: 기다리는 사람이 있으면 면접
func _press_bell() -> void:
	if terr.gate.waiting() == 0:
		prompt.text = "면접 볼 사람이 없습니다. 누가 오면 종이 울립니다."
		return
	if not day_done:
		_show_gate()


## 카메라를 종으로 (「가장 급한 일」 줄)
func focus_bell() -> void:
	var r: Rect2i = terr.map.bell_rect() if terr.map.bell_rect().size != Vector2i.ZERO else terr.map.portal_rect()
	grid_view.focus_cell(Vector2(r.position) + Vector2(r.size) / 2.0)


## C-027 1일 낮 장면 (새 게임 1일): 09:00 2배속 안내. 낮에 온 사람은 종이 알림 (C-220)
func _first_day_moments() -> void:
	# C-087: 감찰 날(7일) 12시부터는 장부가 있는 할 일 상자를 펼쳐 둠 (한 번)
	if terr.first_days and terr.day == terr.rules.audit_day and terr.minute >= 360 and not _audit_pinned:
		_audit_pinned = true
		TodoSide.open_todos(self)
	if not report_box.visible and grade_due():
		_grade_shown = true  # 8일 아침: 감찰 등급 · 영지 이름 / 아침 식사 (C-030)
		first_ui.show_grade()
		return

	if terr.hunger_pending() and not report_box.visible:  # 참지 못한 밤 (C-032)
		first_ui.show_hunger()
		return
	# 영지민 바람 · 1일 10:00 「지붕」은 창 없이 사건 기록 한 줄만 (C-185)
	if report_box.visible:
		return
	if not the_run.prologue or terr.day != 1:
		return
	if not terr.speed_hint_done and terr.minute >= 180 and terr.guide_on:  # 세바스 한 줄: 「혼자 하기」면 없음 (C-061)
		terr.speed_hint_done = true
		if not _speed_used:
			var hint: String = "세바스: 기다리기 지루하시면 시계 옆 두 겹 화살표(F)를 누르시죠. 인간들이 두 배로 바빠집니다."
			add_event(hint)
			prompt.text = hint


## 건물 툴팁: UI(짓기 목록 · 성 안 시설) 먼저, 아니면 선택 도구일 때 지도 위 건물. 0.4초 뒤 뜨고 0.5초마다 숫자를 새로
func _update_tip(delta: float) -> void:
	var key: String = ""
	var make: Callable
	var held: Variant = _tip_ui.get("control")  # 창이 닫혀 버튼이 사라졌을 수 있음
	if held != null and is_instance_valid(held) and (held as Control).is_visible_in_tree():
		key = _tip_ui.key
		make = _tip_ui.make
	elif tool_mode == Mode.SELECT and hover_cell.x >= 0 and get_viewport().gui_get_hovered_control() == grid_view:  # 지도: 사람만 (건물 · 영주 집은 눌러서 여는 창으로만, C-243)
		var who: String = grid_view.person_pick(grid_view.get_local_mouse_position())  # 눌리는 사람과 같은 사람 (C-276)
		if who != "":  # 사람 위: 배고픔 한 줄 (C-015)
			key = "w:" + who
			make = _person_tip.bind(who)
	if key != _tip_key:
		_tip_key = key
		_tip_wait = 0.0
		tip_now.visible = false
	if key == "":
		return
	_tip_wait += delta
	if _tip_wait < TIP_DELAY:
		return
	_tip_shown -= delta
	if not tip_now.visible or _tip_shown <= 0.0:
		tip_label.text = CozyTheme.ink_bbcode(make.call())
		_tip_shown = 0.5
		tip_now.visible = true
		tip_now.reset_size()
	var view: Vector2 = get_viewport_rect().size
	var at: Vector2 = get_viewport().get_mouse_position() + Vector2(18, 18)
	at.x = minf(at.x, view.x - tip_now.size.x - 4)
	at.y = minf(at.y, view.y - tip_now.size.y - 4)
	if at.y < get_viewport().get_mouse_position().y and at.x < get_viewport().get_mouse_position().x + 4:
		at.y = get_viewport().get_mouse_position().y - tip_now.size.y - 8  # 아래가 모자라면 커서 위로
	tip_now.position = at


## 지도 사람 툴팁 (C-015): "p:<id>" 영지민 · "k:<id>" 혈족 · "g:<id>" 구울
func _person_tip(who: String) -> String:
	var id: String = who.get_slice(":", 1)
	match who.get_slice(":", 0):
		"p":
			var p: Dictionary = terr.book.by_id(int(id))
			return "" if p.is_empty() else "%s · %s\n%s" % [p.name, terr.book.years_text(p), WorkReport.hunger_tip(terr, p)]
		"c":  # 관리인 (C-276)
			if not terr.companions.has(id):
				return ""
			var place: Dictionary = Foremen.assigned_building(terr, id)
			return "%s (관리인)\n%s" % [Foremen.companion_name(terr, id), "맡은 건물 없음" if place.is_empty() else "👁 감독: " + terr.home_name(place)]
		"h":  # 이름 있는 동료 (C-230): 이름 · 낮 일
			var h: Dictionary = the_run.hunter(id) if the_run != null else {}
			return "" if h.is_empty() else "%s\n%s" % [h.name, hunter_doing_text(id)]
	return "구울"


## 동료의 지금 낮 일 한 줄 (마우스를 올리면, C-230)
func hunter_doing_text(id: String) -> String:
	if the_run.duty_of(id) == CompanionBeds.DUTY:
		return "%s 침대에서 치료 중" % terr.home_name(the_run.beds.bed_of(id))
	if the_run.beds.is_down(id):
		return "다쳐서 쉬는 중"
	if terr.day_scenes.mate_uid(id) != 0:  # 동료의 낮 (C-309)
		return "%s에서 %s" % [TerritoryLogic.building_data(terr.by_uid(terr.day_scenes.mate_uid(id)).id).display_name, String(terr.day_scenes.mate_info().act)]
	return {"rest": "쉬는 중 (마을을 돌아다님)", "train": "대련 중", "guard": "갈림길 경비", "lodge": "사냥막 일"}.get(the_run.duty_of(id), "쉬는 중")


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
func scene_up() -> bool:
	for node: Variant in [cutscene, talk, _fx, map_scene, departure]:
		if is_instance_valid(node):
			return true
	return false


## 카메라: WASD·화살표 · 화면 가장자리 (controls.md 3장). 창이 떠 있거나 글자 치는 중 · 연출 중 (C-291 · C-327)이면 안 움직임
func _camera_keys(delta: float) -> void:
	if report_box.visible or modal_up() or _typing() or scene_up() or is_instance_valid(day_map):  # 낮 지도 창이 열려 있으면 그 지도만 움직임 (C-309)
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
		grid_view.pan(-dir * GridView.PAN_SPEED * delta)


## 안내 한 줄: 바뀌면 4초 보였다가 사라짐. 도구(짓기·개간·채집·철거)를 쥐고 있는 동안은 계속
func _update_prompt(delta: float) -> void:
	if tool_mode == Mode.BUILD and building_now == "hovel" and terr.day == 1:  # 첫 움막: 이 자리 창에서 뒷문이 보이나
		prompt.text = door_note(hover_cell)
	if prompt.text != _prompt_last:
		_prompt_last = prompt.text
		_prompt_time = 4.0
	_prompt_time -= delta
	prompt_panel.visible = prompt.text != "" and (_prompt_time > 0.0 or tool_mode != Mode.SELECT)
	layout_dock_stack()


## 첫 움막을 놓을 자리의 한 줄: 영주 집과의 거리 (LieThread가 같은 거리로 「뒷문을 본 사람」을 정함)
func door_note(cell: Vector2i) -> String:
	var at: Vector2 = Vector2(cell) + Vector2(TerritoryLogic.building_data("hovel").size) / 2.0
	var sees: bool = at.distance_to(terr.castle_center()) < float(terr.rules.lie_door_cells)
	return "여기서는 뒷문이 보입니다. 간밤에 문이 열리는 걸 셀 수 있는 자리" if sees else "뒷문이 안 보이는 자리. 토빈이 푹 자겠습니다"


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
var unlock_bubble: PanelContainer
var _unlock_bubble_left: float = 0.0


func layout_dock_stack() -> void:
	if tabs == null:
		return
	var stack: Array[Control] = []
	if tabs.urgent != null and tabs.urgent.visible:
		stack.append(tabs.urgent)
	if prompt_panel.visible:
		stack.append(prompt_panel)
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
	var bottom: float = view.y - tabs.bottom_space()
	for item in stack:
		var box: Vector2 = item.get_combined_minimum_size()
		item.size = box
		var at := Vector2((view.x - box.x) / 2.0, bottom - box.y)
		var side: Control = tabs.panel  # 왼쪽 서재 창이 열려 있으면 그 오른쪽으로 비킴
		if side != null and side.is_visible_in_tree() and at.x < side.get_global_rect().end.x + DOCK_GAP:
			at.x = side.get_global_rect().end.x + DOCK_GAP
		for window: Control in [select_panel, picker]:  # 건물 창 · 앉히기 목록이 열려 있으면 그 왼쪽으로 비킴
			if window != null and window.is_visible_in_tree() and Rect2(at, box).grow(DOCK_GAP).intersects(window.get_global_rect()):
				at.x = maxf(DOCK_GAP, window.get_global_rect().position.x - DOCK_GAP - box.x)
		item.position = at.round()
		bottom -= box.y + DOCK_GAP
	if hud != null and hud.log_visible():
		_layout_log(stack, bottom)


## 사건 기록 창 (C-219): 왼쪽 아래. 아래 바 · 카드 창과 옆으로 겹치면 그 위에. 안내 줄들은 창 오른쪽으로 비키고, 비킬 자리가 없으면 창이 안내 줄 위로
func _layout_log(stack: Array[Control], stack_top: float) -> void:
	var view: Vector2 = get_viewport_rect().size
	var top: float = lord_menu.card.get_global_rect().end.y + DOCK_GAP
	var right: float = TerritoryHud.LOG_MARGIN + hud.popup.get_combined_minimum_size().x + DOCK_GAP
	var bottom: float = view.y - TerritoryHud.LOG_MARGIN
	for bar: Control in [tabs.dock_panel, tabs.build_panel, tabs.road_bar]:
		if bar != null and bar.is_visible_in_tree() and bar.get_global_rect().position.x < right:
			bottom = view.y - tabs.bottom_space()
	var spot: Rect2 = hud.place_log(top, bottom).grow(DOCK_GAP - 1.0)
	var moved: Array[Control] = []
	for item in stack:
		if not spot.intersects(item.get_global_rect()):
			continue
		var there := Rect2(Vector2(right, item.position.y), item.size)
		var room: bool = there.end.x <= view.x - DOCK_GAP
		for window: Control in [select_panel, picker]:
			if window != null and window.is_visible_in_tree() and there.grow(DOCK_GAP - 1.0).intersects(window.get_global_rect()):
				room = false
		if not room:
			hud.place_log(top, stack_top)
			return
		moved.append(item)
	for item in moved:
		item.position.x = right


## 근무가 끝나 자는 시각 (화면 시계 분, 06:00 = 360, C-039: 근무 시간 −/+)
func bed_minute() -> float:
	return TerritoryHud.DAY_START + terr.work_end()


## 대장간 주문이 아무리 늦어도 완성되는 시각 (06:00부터 분, C-273): 새벽 06:00, 조용한 날은 잠드는 시각 (하루가 거기서 닫힘)
func order_end() -> int:
	return terr.sleep_minute() if the_run != null and the_run.manual_bedtime() else TerritoryLogic.NIGHT_END


## 근무 시간 −/+ (C-039): 오늘부터 바로. 지금 시각보다 짧게는 못 줄임
func change_work_hours(step: int) -> void:
	if day_done or not terr.set_work_hours(terr.work_hours + step):
		return
	add_event("근무 시간 %d시간 (%02d:00까지)" % [terr.work_hours, (6 + terr.work_hours) % 24])
	hud.refresh()


## 식사 기준 −/+ (C-116, 영주 지침): 30~80, 10씩. 포만감이 이 아래면 밥 먹으러 감
func change_meal_line(step: int) -> void:
	if day_done or not terr.set_meal_line(terr.meal_line + step * terr.rules.meal_line_step):
		return
	add_event("식사 기준 %d: 포만감이 이 아래면 밥 먹으러 가요" % terr.meal_line)
	hud.refresh()


## [즉시 취침] (C-116): 확인 창 → [예] = 오늘 근무 끝을 지금 시각으로 (내일은 원래대로). 영주의 18:00 순서는 그대로
func ask_sleep_now() -> void:
	if day_done or not terr.can_sleep_now():
		return
	ConfirmBox.ask("지금 모두 일을 멈추고 잠자리에 듭니다. 오늘 남은 시간의 생산은 없습니다. 재울까요?",
		["내일은 원래대로 06:00 ~ %02d:00 근무" % ((6 + terr.work_hours) % 24)], func() -> void: sleep_now())


func sleep_now() -> void:
	if day_done or not terr.sleep_now():
		return
	for line in terr.work_until(terr.minute):  # 근무 끝 = 지금 → 그 자리에서 퇴근 (집으로 걸어감)
		add_event(line)
	add_event("%02d:%02d 즉시 취침: 모두 일을 멈추고 집으로 갑니다." % [(TerritoryHud.DAY_START + terr.minute) / 60 % 24, (TerritoryHud.DAY_START + terr.minute) % 60])
	refresh()


## 지난 시간만큼 낮을 1분씩 돌림 (C-009: 영지민이 걷고 캐고 나름, 한 시간마다 징세소·피로도). 마지막 1분(17:59~18:00)은 18:00 집사 보고가 돌림.
## 첫 사냥 전 날은 근무가 끝날 때까지 그대로 돌림 (자는 순간이 그날 끝, C-039).
## 완공·꽉 참 같은 일이 생기거나 한 시간이 지나면 화면 전체를, 아니면 자원 바·지도만 다시 그림
func _run_hours() -> void:
	var cap: int = terr.work_end() if the_run.manual_bedtime() else TerritoryLogic.NIGHT_END
	if not the_run.manual_bedtime() and terr.dusk_day != terr.day:  # 18:00 순서 전에는 18:00에서 멈춤 (C-068)
		cap = mini(cap, terr.rules.dusk_minute)
		minute = minf(minute, TerritoryHud.DAY_START + cap + 0.999)
	var elapsed: int = mini(int(minute - TerritoryHud.DAY_START), cap)
	if terr.minute >= elapsed:
		return
	var hour_before: int = terr.hour
	terr.gate.opening = the_run.opening != null and the_run.opening.active()  # 서장 동안엔 숙련 지원자가 안 옴 (C-186)
	var lines: Array[String] = terr.work_until(elapsed)
	_take_forged()
	_tell_hurt()
	for line in lines:
		add_event(line)
	for line in the_run.beds.sync():  # 다친 동료의 HP (1시간마다)
		add_event(line)
	var events: bool = not terr.events.is_empty()
	if events:
		if tool_mode == Mode.SELECT and not selection_open():
			_after_instant()  # 완공 문장 + 안내 줄 · 빈 칸 깜빡임 (창은 안 엶, C-246)
		else:  # 창을 보는 중 · 도구를 쥔 중: 보던 것은 그대로, 빈 칸 깜빡임만
			for line in terr.take_events():
				add_event(line)
			flash_if_seats(terr.by_uid(terr.just_completed))
			terr.just_completed = 0
	if events or not lines.is_empty() or terr.hour != hour_before:
		refresh()
	elif terr.minute % 5 == 0:
		hud.refresh()
		grid_view.queue_redraw()


func _input(event: InputEvent) -> void:
	if hud == null or event.is_echo():
		return
	if report_box.visible and event.is_action_pressed("ui_accept") and not ConfirmBox.is_open() and ledger_ui.accept():  # 결산 창 「하루 시작」 (C-186)
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(shop_screen) or windows_up():  # 상점 · 가운데 창이 키를 받음 (C-086)
		return
	if _typing() and not event.is_action_pressed("ui_cancel"):  # 관리창 이름 찾기에 글자를 치는 중 (C-107)
		return
	if ConfirmBox.is_open():  # 공용 확인 창 (C-071)이 Enter · Esc를 먼저 받음
		return
	if portal_box.visible:  # 가운데 창 (동료 고르기 C-017 · 넘친 물건): Esc만. 갈림길 · 새벽 창은 공용 확인 창으로 옮김 (C-071)
		if event.is_action_pressed("ui_cancel") and modal_kind != "overflow":  # 넘침 창은 「확인」으로만 닫힘
			portal_box.visible = false
			UiSounds.cue("cancel")
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not GameStore.now.guide_busy() and first_ui.close_gate():  # 면접 창 (C-296): 닫고 나중에
		get_viewport().set_input_as_handled()
		return
	if in_cellar and event.is_action_pressed("ui_cancel") and not GameStore.now.guide_busy() and side_view == "" and not is_instance_valid(map_scene) and not is_instance_valid(wall_box):  # Esc = 영지로
		leave_cellar()
		get_viewport().set_input_as_handled()
		return
	if scene_up() and (event.is_action_pressed("camera_home") or event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out")):  # 연출 중엔 확대 · Home도 (C-327)
		get_viewport().set_input_as_handled()
		return
	if in_cellar and (event.is_action_pressed("camera_home") or event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out")):  # 지하실 지도 (C-154)
		if event.is_action_pressed("camera_home"):
			cellar.center()
		else:
			cellar.zoom_step(1 if event.is_action_pressed("camera_zoom_in") else -1, cellar.size / 2.0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_home"):  # Home: 성으로 (C-019: C-017 "영주에게" → 예전처럼)
		grid_view.fit_view()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out"):
		grid_view.zoom_step(1 if event.is_action_pressed("camera_zoom_in") else -1, grid_view.size / 2.0)
		get_viewport().set_input_as_handled()
		return
	if not scene_up() and _window_key(event):  # 장 제목 · 대화 위로 창을 열지 않음
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") and not report_box.visible:  # Esc: 작은 창 → 도구 → 선택 창 → 탭 패널 순으로 닫기
		if picker.visible:  # 칸 「+」 목록 먼저 (C-065)
			picker.hide_list()
		elif hud.popup.visible:
			hud.close_popup()
		elif hud.drops_open():  # 자원 바 펼친 묶음 모두 접기 (C-079)
			hud.close_drops()
		elif tool_mode != Mode.SELECT:
			set_mode(Mode.SELECT)
		elif selection_open():
			close_selection()
		elif tabs.active != "":
			tabs.toggle("")
		elif not is_instance_valid(cutscene) and not is_instance_valid(talk) and not is_instance_valid(_fx) and not leaving:
			hud.open_menu()  # 닫을 것이 없으면 일시정지 메뉴 (C-207)
		else:
			return
		if PauseMenu.current == null:
			UiSounds.cue("cancel")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("time_pause"):
		set_speed(0 if day_speed > 0 else 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("time_speed"):
		set_speed({2: 3, 3: 1}.get(day_speed, 2))  # F: 1배 → 2배 → 3배 → 1배 (일시정지면 2배)
		get_viewport().set_input_as_handled()


## 창을 여닫는 단축키 (controls.md). 처리했으면 true
func _window_key(event: InputEvent) -> bool:
	if event.is_action_pressed("tab_plan") and not report_box.visible:  # 4: 할 일 상자 접기 · 펼치기 (예전 계획 탭 자리)
		set_pref("todo_open", not pref("todo_open", true))
		TodoSide.refresh_todos(self)
		return true
	if event.is_action("storage_overlay") and not event.is_echo():  # C-042: Tab 저장소 현황
		if event.is_pressed() and bool(pref("storage_toggle", false)):
			storage_on = not storage_on
		grid_view.queue_redraw()
		return true
	if event.is_action_pressed("tab_people") and not report_box.visible:  # 2: 사람 큰 창 영지민 탭 (자원 바 사람 칸과 같음, 같은 탭이면 닫음)
		_toggle_people("residents")
		return true
	if event.is_action_pressed("open_storage") and not report_box.visible and not guide_flow.hard_active():  # I: 창고 창 (C-140)
		TownWindows.open_storage(self)
		return true
	if event.is_action_pressed("open_journal") and not report_box.visible and not guide_flow.hard_active():  # J: 일지 창 (C-141)
		TownWindows.open_journal(self)
		return true
	if event.is_action_pressed("open_map") and not report_box.visible and not guide_flow.hard_active():  # M: 밤의 땅 지도, 보기만 (C-222)
		TownWindows.open_day_map(self)
		return true
	if event.is_action_pressed("tab_lord") and not report_box.visible:  # C: 영주 메뉴 펼치기 · 접기 (C-092)
		lord_menu.toggle()
		return true
	if event.is_action_pressed("tab_companions") and not report_box.visible:  # 6: 사람 큰 창 동료 탭 (C-238, 같은 탭이면 닫음)
		_toggle_people("hunter")
		return true
	if event.is_action_pressed("tab_party") and not report_box.visible:  # P: 영주 메뉴의 파티 창 (C-168, 같은 키 = 닫기)
		lord_menu.open("party")
		return true
	for i in TerritoryTabs.TABS.size():  # C-028: 1 건설 (4는 할 일, 2는 영지민 탭, 6은 동료 탭)
		if event.is_action_pressed(String(TerritoryTabs.TABS[i][3])) and not report_box.visible:
			tabs.toggle(String(TerritoryTabs.TABS[i][0]))
			return true
	return false


# ── 끝낸 화면 그대로 (C-242) ───────────────────────────

## 불러올 때 쓸 저장된 화면 ({} = 처음 자리 · 1배). 저장한 날 · 분이 지금과 같을 때만 (새벽 · 밤에서 돌아온 때는 다름)
var _view_back: Dictionary = {}


func _saved_view() -> Dictionary:
	var v: Dictionary = the_run.day_view
	return v if not v.is_empty() and String(v.get("mark", "")) == "%d:%d" % [terr.day, terr.minute] else {}


func can_leave() -> bool:
	return not day_done and not leaving


## 저장할 지금 화면: 시계 · 화면 가운데 칸 · 확대 · 배속 (창 크기가 달라도 맞게 픽셀이 아니라 칸으로)
func day_view_now() -> Dictionary:
	var center: Vector2 = MapGrid.to_cell_f(grid_view.size / 2.0 - grid_view.origin, grid_view.zoom_px) if grid_view != null else Vector2(-1, -1)
	return {"mark": "%d:%d" % [terr.day, terr.minute], "minute": minute, "center": [center.x, center.y], "zoom": grid_view.zoom_px if grid_view != null else 0.0, "speed": day_speed}


## 처음 fit_view 다음 한 번: 저장한 카메라 자리 · 확대 (ZOOMS에 있는 확대만)
func restore_camera() -> void:
	if _view_back.is_empty():
		return
	var zoom: float = float(_view_back.get("zoom", 0.0))
	if GridView.ZOOMS.has(zoom):
		grid_view.zoom_px = zoom
	var c: Array = _view_back.get("center", [])
	if c.size() == 2 and float(c[0]) >= 0.0:
		grid_view.set_origin(grid_view.size / 2.0 - MapGrid.to_screen(Vector2(float(c[0]), float(c[1])), grid_view.zoom_px))


func set_speed(speed: int) -> void:
	day_speed = speed
	if speed >= 2:
		_speed_used = true
	refresh()


## 열림 사슬 (C-148): 조건을 다시 보고, 새로 열린 건물이 있으면 알림 한 줄 · 사건 기록 · 세바스 말풍선 (대화창 아님, 시계 안 멈춤 · 혼자 하기면 없음)
var _plans_wait: Array[String] = []

func _unlock_check() -> void:
	var guiding: bool = guide_flow != null and guide_flow.hard_active()  # 1일 따라 하기 동안은 기록에만
	var fresh: Array[String] = the_run.sync_unlocks() if the_run != null else terr.unlocks.check(terr)
	var names: Array[String] = []
	var sebas: String = ""
	var plans: Array[String] = []  # 설계도로 열린 건물 (C-307)
	while not terr.unlocks.announce.is_empty():
		var a: Dictionary = terr.unlocks.announce.pop_front()
		if String(a.key).begins_with("research:"):  # 연구로 연 건물은 아래 「연구 끝」 줄이 대신 (C-154)
			continue
		for id: String in a.ids:
			if TerritoryLogic.build_hidden(id):  # 짓지 않고 저절로 붙는 것 (의뢰 게시판)
				continue
			names.append(TerritoryLogic.building_data(id).display_name)
			if String(a.key).begins_with(BuildUnlocks.BLUEPRINT_KEY):
				plans.append(id)
		if String(a.sebas) != "":
			sebas = String(a.sebas)
	if not names.is_empty():
		var line: String = "새 건물: " + " · ".join(names)
		add_event(line)
		if not guiding:
			prompt.text = line
	if TownWindows.answer_up(self):  # 큰 알림 카드는 결산 · 대화가 끝난 뒤에 (그 위에 겹치거나 못 보고 지나가지 않게)
		_plans_wait.append_array(plans)
		plans.clear()
	else:
		plans = _plans_wait + plans
		_plans_wait = []
	while not TownWindows.answer_up(self) and not terr.research.announce.is_empty():  # 연구 끝 (C-154): 알림 줄 (사건 기록 줄은 영지 사건으로 이미)
		var research_id: String = terr.research.announce.pop_front()
		prompt.text = ResearchLogic.finish_line(research_id)
		_show_done_card(research_id)
	if not plans.is_empty():
		_show_plan_card(plans)
	if sebas != "" and GameStore.now.guide_is_on() and not guiding:
		(unlock_bubble.get_child(0) as Label).text = "세바스: " + sebas
		unlock_bubble.visible = true
		_unlock_bubble_left = UNLOCK_BUBBLE_SECONDS
	if not fresh.is_empty():
		refresh()


## 연구가 끝났다는 큰 알림 (C-306): 화면 위 가운데 · 누르면 지하실의 연구 창으로 · DONE_CARD_SECONDS 뒤에 사라짐
const DONE_CARD_SECONDS: float = 9.0

func _show_done_card(research_id: String) -> void:
	_show_card("ResearchDone", 96.0, "✔ 「%s」 연구가 끝났습니다\n%s\n누르면 지하실 연구 창이 열립니다" % [ResearchLogic.data(research_id).display_name,
		ResearchLogic.finish_line(research_id).get_slice("— ", 1) if ResearchLogic.finish_line(research_id).contains("— ") else "효과가 바로 붙습니다"], "지하실로 내려가 다음 연구 고르기", func() -> void: TownWindows.go_research(self))


## 대장간에서 다 된 것을 바로 받음: 큰 알림. 누르면 전용 아이템은 그 동료, 무기는 대장간 창
func _take_forged() -> void:
	if the_run == null or terr.finished_gear.is_empty():
		return
	for made: Dictionary in the_run.gear_rack.take_finished():
		smithy_told_day = -1  # 장착 안내는 나온 그날 바로
		var own: ExclusiveData = ExclusiveData.of(String(made.id))
		if own != null:
			_show_card("ForgeReady", 96.0, "✔ 「%s」 완성\n%s에게 끼워졌습니다" % [own.display_name, own.owner_name], "대장간")
		else:
			_show_card("ForgeReady", 96.0, "✔ 「%s」 완성\n동료 상태창의 무기 칸에서 끼웁니다" % (load("res://data/equipment/%s.tres" % made.id) as EquipmentData).display_name, "대장간")
	refresh()


## 다친 순간 (Injuries): 알림 한 줄, 누르면 그 사람의 상태창. 처음 한 번은 세바스가 한마디
func _tell_hurt() -> void:
	if terr.book.hurt_news.is_empty() or TownWindows.answer_up(self):
		return
	var news: Dictionary = terr.book.hurt_news.pop_front()
	var id: int = int(news.id)
	_show_card("HurtCard", 96.0, String(news.text), "누르면 상태창", func() -> void:
		if not terr.book.by_id(id).is_empty():
			select_person("p:%d" % id))
	GameStore.now.first("first_hurt")


## 새 설계도 알림 (C-307): 누르면 짓기 목록에서 그 건물이 있는 칸이 열림
func _show_plan_card(ids: Array[String]) -> void:
	var names: Array = ids.map(func(id: String) -> String: return "「%s」" % TerritoryLogic.building_data(id).display_name)
	_show_card("PlanCard", 172.0, "새 설계도: %s\n누르면 짓기 목록이 열립니다" % " · ".join(names), "짓기 목록 열기", func() -> void:
		hud.close_popup()
		tabs.show_building(ids[-1]))


## 화면 위 가운데 큰 알림 한 장. 같은 이름의 앞 알림은 치움
func _show_card(card_name: String, top: float, text: String, tip: String, on_press: Callable = Callable()) -> void:
	if ui_root == null:
		return
	var old: Node = ui_root.get_node_or_null(card_name)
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
	ui_root.add_child(card)
	card.reset_size()
	card.position = Vector2((get_viewport_rect().size.x - card.size.x) / 2.0, top)
	card.pivot_offset = card.size / 2.0
	var tw: Tween = card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, 0.35).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(DONE_CARD_SECONDS)
	tw.tween_property(card, "modulate:a", 0.0, 0.5)
	tw.tween_callback(card.queue_free)


## 사건 기록 한 줄 (지금 시각을 앞에)
func add_event(text: String) -> void:
	var m: int = int(minute)
	event_lines.append("%02d:%02d %s" % [m / 60, m % 60, text])


# ── HUD가 부르는 것 ───────────────────────────────────

## 도구 바 「도구」 (C-059): select · demolish (철거: 건물 · 나무 · 돌 · 잔해) · road (도로, C-040)
func pick_tool(tool: String) -> void:
	hud.close_popup()
	set_mode({"select": Mode.SELECT, "demolish": Mode.DEMOLISH, "road": Mode.ROAD}.get(tool, Mode.SELECT))


## 도로 줄 하나 (C-040 · C-083): 누른 칸 → 뗀 칸 직선, 고른 종류 (흙 · 나무 · 돌). 다 깔린 같은 종류 줄이면 지움 (비용 돌려받음).
## 결과는 지도 그림으로만 (C-089: 안내 글 없음)
func finish_road(from: Vector2i, to: Vector2i) -> void:
	ClearWork.lay_roads(terr, ClearWork.road_line(from, to), TerritoryTabs.road_kind)
	prompt.text = ""
	refresh()


## 서장 퀘스트 (C-139): 해낸 단계 → 기록 · 보상 줄 · 할 일 다시 그림. [안내 받기]면 장 제목 · 새 단계의 세바스 한 줄 (1장은 꼭 따라가기 대사가 대신).
## 밤 단계 대사는 해 질 녘 (횃불이 켜진 뒤)에만. 서장 끝 → 큰 글 「서장 끝」 + 세바스
func opening_check() -> void:
	var op: OpeningQuest = the_run.opening if the_run != null else null
	if op == null or (not op.active() and op.end_shown) or op.skipped:
		return
	if leaving:  # 갈림길로 나가는 연출 중: 장 제목 · 세바스 한 줄은 밤 지도에서
		return
	if TownWindows.answer_up(self):  # 벼리는 장면 · 완성 카드도 (말이 뜨면 장면이 멈춤, C-306)
		return
	if lord_menu != null and lord_menu.status.visible and lord_menu.status.mode == "armor":  # 만든 전용 아이템을 보는 중: 다음 안내는 닫은 뒤 (C-264)
		return
	if edict_told and not the_run.spoils.edicts.is_empty():  # 방금 칙령을 끼움: 늘리는 법부터 말하고 다음 단계 (C-306)
		OpeningFlow.edict_done(self)
		return
	var done: Array[Dictionary] = op.tick()
	for line: String in op.take_messages():
		add_event(line)
	for s: Dictionary in done:
		var said: String = "★ 완료 · %s%s" % [String(s.title), " (%s)" % String(s.reward_text) if String(s.reward_text) != "" else ""]
		add_event(said)
		prompt.text = said
	if not done.is_empty():
		refresh()
	if OpeningFlow.ledger_due(op, terr):  # 「장부에 오르기」 (감찰 신청)는 3일 대장간 뒤
		_show_ledger(refresh)
		return
	var guide: bool = GameStore.now.guide_is_on()
	if not op.active():
		op.end_shown = true
		refresh()
		if guide:
			OpeningFlow.show_chapter(self, "서장 끝 — 잿빛 송곳니", func() -> void: GameStore.now.first_guide.say([OpeningQuest.END_LINE] as Array[String]))
		return
	if windows_up() or is_instance_valid(shop_screen) or (lord_menu != null and lord_menu.is_open()):  # 창 (창고 · 연구 · 대장간 · 상점 · 영주 메뉴)을 보는 중: 장 제목 · 세바스 한 줄 · 고리는 창을 닫은 뒤 (완료 기록 · 보상은 위에서 이미 함)
		return
	var cur: Dictionary = op.current(false)
	if cur.is_empty():
		return
	if in_cellar and not OpeningQuest.STUDY_STEPS.has(String(cur.id)):  # 지하실에선 영지 일을 시키지 않음 (올라오면 말함)
		return
	if bool(cur.night) and not PortalSide.portal_open(self):  # 밤 단계는 해 질 녘에
		return
	if guide_flow.hard_active():  # 1일 꼭 따라가기 (서장 1장) 동안엔 그 대사 · 고리가 대신 (장 제목도 미룸)
		return
	if OpeningQuest.STUDY_STEPS.has(String(cur.id)) and the_run.cellar_scene_due():  # 농사 (지하 연구실) 대사는 「관과 책상」 뒤에 (C-231)
		return
	var chapter: int = op.take_chapter(false)
	if not guide:
		_opening_said = String(cur.id)
		return
	var say_step: Callable = Callable()
	if String(cur.id) != _opening_said:
		_opening_said = String(cur.id)
		if int(cur.chapter) >= 2 and String(cur.sebas) != "" and not guide_flow.covers(String(cur.id)):
			say_step = func() -> void: OpeningFlow.say_opening_ring(self, cur)
	if chapter > 1:  # 1장은 꼭 따라가기 대화창이 대신 (장 제목은 2장부터). 세바스 한 줄은 큰 글이 사라진 뒤에
		OpeningFlow.show_chapter(self, OpeningQuest.chapter_title(chapter), say_step)
	elif say_step.is_valid():
		say_step.call()


## 대장간 안내 (SmithyGuide): 고리를 띄워 이끄는 중 · 마지막으로 말한 날
var smithy_led: bool = false
var smithy_told_day: int = -1


## 서장이 곧 할 말이 없나 (지금 낮 단계의 세바스 말을 이미 했음)
func opening_quiet() -> bool:
	var cur: Dictionary = the_run.opening.current(false)
	return not the_run.opening.active() or cur.is_empty() or bool(cur.night) or _opening_said == String(cur.id)


## 공사 중인 대장간 ({} = 없음). 다 지은 것은 SmithyWork.smithy(terr)
const SMITHY_RISING_SAY: String = "대장간은 아직 짓는 중입니다. 다 서면 목걸이를 벼릴 수 있습니다. 주인 칸에는 미리 사람을 앉혀 두시지요."
## 칙령 끼우기 안내 (C-267): 고리가 남는 초 · 세바스 한 줄
const EDICT_RING_SECONDS: float = 90.0
## 어디 있나 (창을 열기 전) → 끼우는 법 (창을 연 뒤, 고리가 따라감) → 칸 늘리는 법 (끼운 뒤) (C-306)
const EDICT_WHERE: String = "칙령은 왼쪽 위, 아가씨 얼굴을 누르시면 나오는 「칙령」에 있습니다. 제가 같이 열어 드리지요."
const EDICT_LINES: Array[String] = ["오른쪽이 서랍입니다. 어젯밤 고르신 칙령이 여기 들어 있지요. 왼쪽은 제단입니다. 거기 걸린 것만 듣습니다.",
	"먼저 서랍의 카드를 누르시고, 빛나는 제단 칸을 누르시면 끼워집니다. 서랍에 두기만 하면 효과가 없습니다."]
const EDICT_MORE: Array[String] = ["잘하셨습니다. 이제 이 칙령이 듣습니다. 다만 걸려 있던 칙령은 하루에 한 장만 내리실 수 있습니다. 영주가 아침저녁으로 말을 바꾸면 마을이 눈치를 채니까요.",
	"같은 무늬를 둘 걸면 버릇이 되고, 셋 걸면 이름이 됩니다. 어떤 이름으로 불리실지는, 아가씨가 고르시지요."]
var edict_told: bool = false


## 농장을 놓을 자리를 고르는 동안: 고리를 화면 밖에 두어 안 보이게만 (크기가 0이면 고리가 끝나 버림)
const FIELD_AIMING: Rect2 = Rect2(-9999, -9999, 1, 1)


## 할 일 줄에서 영주 창을 열어도 되나 (C-235): 다른 창 · 막는 것 · 떠남 · 하루 끝 · 연출 · 대화가 없을 때
func can_open_lord_window() -> bool:
	return not (windows_up() or ui_blocking() or leaving or day_done or is_instance_valid(cutscene) or is_instance_valid(talk))


## 영지를 키울 이유 사건 (C-138): 6일 우물 옆 기침 · ⚑ 3칸 방어 권유 · 영주 집 유품 글 장면
func _check_reasons() -> void:
	if report_box.visible or is_instance_valid(cutscene) or is_instance_valid(map_scene):
		return
	var rs: ReasonEvents = terr.reasons
	if not rs.relic_queue.is_empty() and calm():  # 유품 글 장면: 안내 · 메뉴를 보는 중엔 기다림 (C-231)
		var lv: int = rs.relic_queue.pop_front()
		if String(ReasonEvents.RELICS[lv]) == "relic_diary_last":  # 새 이야기 (C-260): 마지막 장은 1막 끝에서 읽음
			add_event("지하 창고에서 어머니의 일기를 다시 꺼냈습니다. 마지막 장은 젖어 붙어 있습니다. 세바스: 「말리는 데 며칠 걸리겠습니다, 아가씨.」")
			return
		add_event("영주 집 %d레벨: 지하 창고에서 붉은달 성의 유품 — %s" % [lv, String(ReasonEvents.RELIC_NAMES.get(lv, ""))])
		play_story(load("res://data/scenes/%s.tres" % String(ReasonEvents.RELICS[lv])) as StoryScript, func() -> void: refresh())
		return
	if the_run != null and not the_run.ring_quest().is_empty() and calm():  # 갈림길의 노파 (C-322)
		first_ui.show_ring()
		return
	if rs.defense_advice == "due":
		rs.defense_advice = "done"
		add_event("세바스: 방어 준비를 권합니다. 남작군 깃발이 성 가까이 왔습니다.")
		if not terr.defense_ready():  # 지을 시설이 없으면 기록 한 줄만 (C-305)
			return
		prompt.text = "세바스: 방어 준비를 권합니다. (방어 시설)"
		open_build_chip("village")  # 방어 시설은 마을 칩 끝 (C-180)
		return
	if rs.cough_due(terr.day) and terr.minute >= terr.rules.wanderers_minute:
		var auto: String = rs.cough_auto()
		if auto != "":
			add_event(auto)
			prompt.text = auto
		else:
			first_ui.show_cough()


## 건설 창을 그 칩으로 열기 (C-138: 기침 → 복지 · 방어 권유 → 마을, C-180)
func open_build_chip(chip_id: String) -> void:
	tabs.chip = chip_id
	if tabs.active != "build":
		tabs.toggle("build")
	else:
		tabs.refresh()


func start_build(id: String) -> void:
	set_mode(Mode.BUILD, id)


## 오른쪽 창 열기 ("" 동료 · prison · oath · market …)
func open_view(view: String) -> void:
	hud.close_popup()
	selected_uid = 0
	castle_selected = view == "prison"
	selected_ruin = ""
	side_view = view
	last_result = ""
	refresh()


## 영지민 관리창 (C-107): filter "" 전부 · "homeless" 노숙 · "free" 노는 · hungry·tired → 「지침·배고픔」 · anemia 빈혈 (경고 묶음)
## "job" 일터 순 · "fatigue" 피로 높은 순 · "satiety" 배고픈 순 (정렬로 엶)
func open_residents(filter: String) -> void:
	resident_filter = {"hungry": "worn", "tired": "worn"}.get(filter, filter if filter in ["homeless", "anemia", "free"] else "")
	manager.open_with({"job": "work", "fatigue": "fatigue", "satiety": "hunger"}.get(filter, "name"))
	open_people("residents")


## 사람 큰 창 (C-238): 여는 길 하나. tab "residents" 영지민 · "hunter" 동료 · "sup" 관리인, id가 있으면 그 사람을 고른 채.
## 열리면 영주 메뉴 창 · 상태창은 닫힘 (창이 겹치지 않게)
func open_people(tab: String, id: String = "") -> void:
	if lord_menu.window.visible or lord_menu.status.visible:
		lord_menu.close()
	manager.open_tab(tab, id)
	if side_view != "residents":
		open_view("residents")
	else:
		refresh()


## 6 · 2 키: 닫혀 있으면 그 탭으로 엶 · 다른 탭이면 바꿈 · 그 탭이면 닫음
func _toggle_people(tab: String) -> void:
	if side_view == "residents" and manager.tab == tab:
		close_selection()
	else:
		open_people(tab)


## 큰 창 상세의 [상태창 ▸]: 큰 창을 닫고 상태창 (「◂ 목록으로」가 같은 탭 · 같은 사람으로 돌아옴)
func show_people_status(unit_id: String) -> void:
	close_selection()
	lord_menu.show_status(unit_id)


func select_ruin(ruin_id: String) -> void:
	open_view("")
	set_mode(Mode.SELECT)
	selected_ruin = ruin_id
	refresh()


func select_castle() -> void:
	open_view("")
	castle_selected = true
	castle_tab = "house"
	refresh()
	GameStore.now.first("first_lord_house")  # 처음 영주 집 (C-061)


## 영주 집 창을 [의뢰] 탭으로 (C-336): 그림 속 게시판 · 쌓기 줄 「📌 새 부탁이 붙었습니다」 · 탭 단추
func select_castle_quests() -> void:
	if not terr.quest_board.is_up():
		select_castle()
		return
	open_view("")
	set_mode(Mode.SELECT)
	selected_uid = 0
	selected_ruin = ""
	castle_selected = true
	castle_tab = "quests"
	refresh()


## 영주 집 창의 탭 단추
func set_castle_tab(tab: String) -> void:
	castle_tab = tab
	refresh()


# ── 입력 (지도 칸) ────────────────────────────────────

func on_cell_clicked(cell: Vector2i, button: int) -> void:
	hud.close_popup()
	if button == MOUSE_BUTTON_LEFT and tool_mode == Mode.SELECT and terr.map.bell_rect().has_point(cell):  # 면접 종 (C-220)
		_press_bell()
		return
	var on_sign: bool = terr.map.sign_rect().has_point(cell) and terr.building_at(cell).is_empty()  # 이정표 판자 (C-247): 건물이 있으면 건물이 먼저
	if button == MOUSE_BUTTON_LEFT and tool_mode == Mode.SELECT and (terr.map.portal_rect().has_point(cell) or on_sign):
		if terr.map.bell_rect().size == Vector2i.ZERO and terr.dusk_day != terr.day and terr.gate.waiting() > 0:  # 종이 없는 옛 지도: 갈림길이 면접
			_show_gate()
			return
		PortalSide.show_portal(self)  # 해 질 녘에도 눌림 (screens.md ⑱)
		return
	var map_size: Vector2i = terr.map.size()
	if cell.x < 0 or cell.y < 0 or cell.x >= map_size.x or cell.y >= map_size.y:
		return  # 지도 바깥
	if button == MOUSE_BUTTON_LEFT and tool_mode == Mode.SELECT and terr.base_ground(cell) == "N":  # 아직 안 열린 땅 (C-210)
		close_selection()
		prompt.text = TerritoryLogic.DARK_FOREST
		return
	if day_done:
		return
	if button == MOUSE_BUTTON_RIGHT:
		if tool_mode == Mode.ROAD and ClearWork.remove_road(terr, cell):  # 도로 칸 오른쪽 클릭 = 그 칸 지움 (C-040, 글 없음 C-089)
			roads_erased += 1
			prompt.text = ""
			refresh()
			return
		set_mode(Mode.SELECT)
		return
	match tool_mode:
		Mode.BUILD:
			if not _place_here(cell):
				return
		Mode.ROAD:  # 그냥 클릭 = 한 칸
			finish_road(cell, cell)
		Mode.MOVE:  # 옮기기 (C-072): 왼쪽 클릭 = 그 자리로 바로 (무료) → 건물 창 다시
			if not _move_here(cell):
				return
		Mode.DEMOLISH:
			var b: Dictionary = terr.building_at(cell)
			if b.is_empty():
				var line: String = terr.demolish_cell(cell)  # 나무 · 돌 칸 · 잔해 → 치울 곳 표시 · 다시 누르면 취소 (C-153)
				prompt.text = "" if line.begins_with("못 함") else line  # C-115: 철거 안내 글 없음 · 표시는 사건 기록에 안 남김
			else:
				ask_demolish(b)  # 건물은 확인 창 → [예]일 때만 (C-071). 나무 · 돌 · 잔해 칸은 위에서 바로
		Mode.SELECT:
			var b: Dictionary = terr.building_at(cell)
			building_sounds.press(terr, b)
			selected_uid = b.uid if not b.is_empty() else 0
			castle_selected = b.is_empty() and terr.ground(cell) == "C"
			castle_tab = "house"  # 집을 누르면 [영주 집], 그림 속 게시판은 GridView가 먼저 받아 [의뢰] (C-336)
			var ruin: Dictionary = ClearWork.ruin_at(terr, cell)
			selected_ruin = ruin.id if not ruin.is_empty() and b.is_empty() else ""
			if not b.is_empty() and b.id == "portal" and not terr.gate_lit:  # 성의 포탈 (C-335)이 부서짐 · 고치는 중 · 꺼짐: 작은 창만. 켜졌으면 건물 창만 뜨고, 나가기는 그 창의 [포탈] 탭
				(func() -> void: PortalSide.show_portal_pick(self)).call_deferred()
				selected_uid = 0
			side_view = ""
			if b.is_empty() and not castle_selected:
				# 땅을 누르면 글 없음 (빈 땅 · 나무 · 돌 · 잔해)
				prompt.text = ""
	refresh()


## 건설 도구: 이 칸에 놓기. 못 놓으면 false
func _place_here(cell: Vector2i) -> bool:
	var reason: String = terr.place_block_reason(building_now, cell)
	if reason != "":
		prompt.text = "못 지음: %s" % reason
		return false
	var over: Array = terr.over_capacity(terr.build_cost(building_now))  # 비용 > 창고 상한이면 경고 (C-116)
	terr.place(building_now, cell)
	var data: BuildingData = TerritoryLogic.building_data(building_now)
	var placed: Dictionary = terr.buildings[-1]
	if terr.is_pending_site(placed):  # 예비 현장 (C-116): 창고에 다 모이면 한꺼번에 차감
		prompt.text = "%s 예비 현장 (%s) — 창고에 비용이 다 모이면 한꺼번에 내고 건축공이 와서 지어요. (오른쪽 클릭: 그만 짓기)" % [
			data.display_name, terr.blueprint_text(placed)]
		add_event("%s 예비 현장 (%s)" % [data.display_name, terr.blueprint_text(placed)])
		for o: Array in over:
			var warn: String = "경고: %s 비용 %d이 창고 상한 %d보다 커요. 창고를 늘려야 지을 수 있어요." % [Goods.title(String(o[0])), int(o[1]), int(o[2])]
			prompt.text += "\n" + warn
			add_event(warn)
	else:
		prompt.text = "%s 주문 — 비용을 냈어요. 건축공이 와서 %d분 만에 뚝딱 (건축 솜씨가 좋으면 더 빨리). (오른쪽 클릭: 그만 짓기)" % [
			data.display_name, terr.build_minutes_left(placed)]
		add_event("%s 주문" % data.display_name)
	_after_instant()
	return true


## 옮기기 도구 (C-072): 이 칸으로 바로 (무료) → 건물 창 다시. 못 옮기면 false
func _move_here(cell: Vector2i) -> bool:
	var mb: Dictionary = terr.by_uid(move_uid)
	var why: String = terr.move_block_reason(move_uid, cell)
	if mb.is_empty():
		set_mode(Mode.SELECT)
	elif why != "":
		prompt.text = "못 옮김: %s (오른쪽 클릭 · Esc = 취소)" % why
		return false
	else:
		var mname: String = TerritoryLogic.building_data(mb.id).display_name
		terr.move_building(move_uid, cell)
		for pid in terr.logistics.startled:  # 일하던 사람이 어리둥절 (C-188)
			bubbles = bubbles.filter(func(old: Dictionary) -> bool: return int(old.pid) != pid)
			bubbles.append({"pid": pid, "text": "!?", "left": STARTLED_SECONDS})
		terr.logistics.startled.clear()
		add_event("%s%s 옮겼습니다" % [mname, ConfirmBox.obj(mname)])
		var uid: int = move_uid
		set_mode(Mode.SELECT)
		selected_uid = 0 if mb.id == "portal" and not terr.gate_lit else uid  # 안 켜진 포탈은 건물 창이 없음 (C-335)
		castle_selected = false
		selected_ruin = ""
		side_view = ""
		prompt.text = "%s%s 옮겼습니다." % [mname, ConfirmBox.obj(mname)]
	return true


## 철거 도구로 끌기 (C-153): 시작 칸이 치울 곳이면 사각형 안 표시를 모두 취소, 아니면 모두 표시
func clear_box(from: Vector2i, to: Vector2i) -> void:
	var cancel: bool = not ClearWork.clear_job_at(terr, from).is_empty()
	var n: int = ClearWork.mark_clear_box(terr, from, to, cancel)
	prompt.text = ("치우기 취소 %d곳" if cancel else "치울 곳으로 표시 %d곳") % n if n > 0 else ""
	refresh()


func set_mode(mode: Mode, build_id: String = "") -> void:
	tool_mode = mode
	building_now = build_id
	box_from = Vector2i(-1, -1)
	if mode != Mode.MOVE:
		move_uid = 0
	match mode:
		Mode.MOVE:
			prompt.text = move_prompt(hover_cell)
		Mode.BUILD:
			var data: BuildingData = TerritoryLogic.building_data(build_id)
			prompt.text = "%s: 놓을 곳을 클릭 (%d×%d) · 취소는 오른쪽 클릭 또는 Esc" % [data.display_name, data.size.x, data.size.y]
		Mode.ROAD:
			prompt.text = ""  # C-089: 도로 안내 글 없음 (카드 · 그림자로)
		Mode.DEMOLISH:
			prompt.text = ""  # C-115: 철거 안내 글 없음 (커서 아래 밝은 칸 · 확인 창 · 결과 한 줄만)
		Mode.SELECT:
			prompt.text = ""  # 선택 도구는 안내 없음 (C-006: 도구를 고르거나 막혔을 때만)
	grid_view.tool_look()
	refresh()


# ── 낮 진행 ───────────────────────────────────────────

## 모두 자러 들어가 불 꺼진 집 (집 uid → true)
var dark_homes: Dictionary = {}
## 군대가 오는 저녁에 일부러 끈 집 (집 uid → true)
var shut_homes: Dictionary = {}


## 연출이 정한 시각의 하늘빛으로 바로 (-1 = 시계대로). MapCutscene의 sky 단계
var sky_at: float = -1.0


## 하늘빛 (screens.md ⑧): 시계를 따라 지도가 해 질 녘엔 노을빛, 밤엔 푸르게 어두워짐. 하루가 끝난 뒤(18:00 보고)에도 땅거미(19:00)까지 천천히 더 어두워짐.
## 시계가 확 뛰면 (빨리 감기 · 새 아침) 실제 1~2초 동안 따라감
func _update_daylight(delta: float) -> void:
	var first: bool = _sky_minute < 0.0 or sky_at >= 0.0
	if sky_at >= 0.0:
		_sky_minute = sky_at
	elif day_done:
		_sky_minute = move_toward(maxf(_sky_minute, minute), maxf(minute, DUSK_AFTER_DAY), DUSK_MINUTES_PER_SEC * delta)
	else:
		_sky_minute = minute  # 빨리 감기로 시계가 뛰어도 색은 아래에서 천천히 따라감
	var want: Color = sky_color(_sky_minute)
	grid_view.modulate = want if first else grid_view.modulate.lerp(want, minf(delta * 1.5, 1.0))
	NightLights.follow(grid_view)  # 밤 창 불빛
	var dark: Dictionary = terr.book.dark_homes()
	dark.merge(shut_homes)
	if dark != dark_homes:  # 자러 들어감 · 일어남: 그 집 불만 끄고 켬
		dark_homes = dark
		grid_view.queue_redraw()
	if departure_shown() != _sign_lit:  # 이정표 빛이 18:00에 켜지고 04:00에 꺼지는 게 바로 보이게 (C-253)
		_sign_lit = not _sign_lit
		grid_view.queue_redraw()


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
	if not terr.book.homeless().is_empty():
		GameStore.now.first("first_homeless", "BuildChip_house")  # 처음 노숙 (C-061): 「집」 칩 (C-240)
	_run_hours()
	add_event("%02d:%02d 근무가 끝나 모두 잠든다." % [int(minute) / 60 % 24, int(minute) % 60])
	_start_day()


## 하루를 닫음 (C-068): 남은 근무 · 광장 축제를 빨리 감고 집사 보고 (run_day). 갈림길 출발 · 새벽 · 조용한 날 취침 때
func close_day() -> Array[String]:
	day_done = true
	to_dawn = false
	hud.close_popup()
	set_mode(Mode.SELECT)
	return the_run.run_day()


## 조용한 날 취침 (C-039) · 감찰관이 묵는 밤 · 화면 테스트: 하루 닫기 → 보고 (창은 show_day_report일 때만) → 버튼 (잠들기 / 영주 집에서 / 사냥 맵으로)
func _start_day() -> void:
	if terr.audit.due():  # 7일 18:00 감찰관 오토 (C-030)
		first_ui.show_audit(_start_day)
		return
	if not the_run.manual_bedtime() and terr.dusk_day != terr.day:  # 18:00 순서를 건너뛴 채 닫으면 식사만 (C-068)
		the_run.dusk_meal()
	var stay: bool = audit_stay()
	add_event("세바스의 하루 보고")
	var report: Array[String] = close_day()
	for child in report_box.get_children():
		child.queue_free()
	var head := Label.new()
	head.text = "집사 세바스의 %d일 보고" % the_run.territory_day()
	GameTheme.title(head, 20)
	report_box.add_child(head)
	for line in report:
		if not show_day_report:
			add_event(line)
			continue
		var label := Label.new()
		label.text = "· " + line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		report_box.add_child(label)
	if the_run.is_quiet_day():  # 밤 사냥을 꺼 둔 날 (C-037 스위치): 보고 다음 잠들기
		var guide := Label.new()
		guide.text = "세바스: 오늘은 여기까지입니다. 이만 영지민들을 재우시지요."
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.add_theme_color_override("font_color", CozyTheme.GRAPE)
		report_box.add_child(guide)
	var go := Button.new()
	if stay:  # 7일 밤: 감찰관 때문에 사냥 안 감 (C-030). C-037: 사냥을 꺼 두면 아래 잠들기로
		go.text = "오늘 밤은 영주 집에서 보낸다 ▶ (%d일 새벽)" % terr.day
		go.pressed.connect((func() -> void: EveningFlow.rest_at_home(self)))
	elif the_run.is_quiet_day():  # 사냥 없는 날: 잠들기 → 다음 날 새벽 (C-020)
		go.text = "잠들기 ▶ (%d일 새벽)" % (the_run.territory_day() + 1)
		go.pressed.connect(_sleep_quiet)
	else:
		go.text = "사냥 맵으로 ▶ (%s · %d일 밤)" % [String(the_run.departure_region(the_run.next_night_day()).get("name", "?")), the_run.next_night_day()]
		go.pressed.connect(func() -> void: PortalSide.portal_go(self))
	report_box.add_child(go)
	if not show_day_report:  # 창 없이 넘어감: 버튼이 하던 일을 바로
		for child in report_box.get_children():
			if child is Label and child != head:
				add_event((child as Label).text)
		go.pressed.emit.call_deferred()
		return
	report_box.visible = true
	refresh()


## 오늘 밤 감찰관이 영주 집에 묵나 (C-030: 저녁 식사 · 사냥을 쉼)
func audit_stay() -> bool:
	return String(terr.audit.result.get("night", "")) in ["dine", "rest", "cart"] and int(terr.audit.result.get("day", -1)) == terr.day


# ── 18:00 · 저녁 · 밤 (C-068) ─────────────────────────

## 창 · 연출이 떠 있나 (그동안 18:00 순서 · 새벽을 미룸)
func window_open() -> bool:
	return report_box.visible or modal_up() or is_instance_valid(talk) or is_instance_valid(_fx) or is_instance_valid(cutscene) or is_instance_valid(map_scene) or is_instance_valid(departure) or guide_flow.holds_clock()


## 저녁에 나가겠냐고 묻기 (C-306): 다음에 물을 분 · 물은 날 · 오늘은 그만 묻기
var ask_at: int = 0
var ask_day: int = -1
var ask_off: bool = false
## 횃불이 켜지고 잠깐 뒤에 물음 (서장 첫 식사 한 줄이 먼저, _dusk)
const ASK_WAIT_MS: int = 1500
var ask_after_ms: int = 0
## 테스트가 저녁을 그대로 지나가게 끔
static var ask_depart_on: bool = true


## 서장: 식당은 있는데 요리사 칸이 빈 채 나가려 함 → 한 번 물어 바로 앉힘 (안 앉히면 송곳니 굴이 안 열리고 마을이 굶음). 물었으면 true
## 식탁 연습 장면을 만든 것 (단계표의 함수가 부르므로 끝날 때까지 들고 있음)
var study_maker: AuditScene
var cook_asked: int = 0
func windows_up() -> bool:
	return is_instance_valid(vault_screen) or is_instance_valid(storage_screen) or is_instance_valid(journal) or is_instance_valid(quest_reward) or is_instance_valid(research_screen) or is_instance_valid(smithy_screen) or is_instance_valid(map_scene) or is_instance_valid(day_map)


## 맨 위에 열린 큰 창 (안내 고리가 그 뒤에 가리는지 볼 때). 없으면 null. 낮 지도는 연구 창 위에도 뜸
func top_window() -> Control:
	for window: Variant in [day_map, journal, storage_screen, vault_screen, smithy_screen, research_screen, quest_reward, manager]:
		if is_instance_valid(window) and (window as Control).is_visible_in_tree():
			return window
	return null


## 저절로 나오는 것 (연출 · 사자 · 상인 · 유품 글 장면)을 지금 시작해도 되나 (C-231): 창 · 연출 · 안내 (대화창 · 고리 · 기다리는 줄) · 하는 일이 하나도 없을 때만
func calm() -> bool:
	if modal_up() or report_box.visible or windows_up() or is_instance_valid(shop_screen) or (lord_menu != null and lord_menu.is_open()):
		return false
	if is_instance_valid(cutscene) or is_instance_valid(talk) or is_instance_valid(_fx) or is_instance_valid(map_scene) or is_instance_valid(departure):
		return false
	var fg: FirstGuide = GameStore.now.first_guide
	if GameStore.now.guide_busy() or (fg != null and (fg.ringing() or fg.waiting())) or (guide_flow != null and guide_flow.hard_active()):
		return false
	return tool_mode == Mode.SELECT and not in_cellar and not leaving and not day_done


## 지도 위 연출을 시작할 때 (C-231): 영주 메뉴 · 안내 고리를 치움 (끝나도 남아 있지 않게). 기다리던 안내는 그대로
func clear_for_scene() -> void:
	TownWindows.make_room(self)
	if GameStore.now.first_guide != null:
		GameStore.now.first_guide.stop_ring()


# ── 지하실 지도 · 연구 창 (C-154, territory.md 「지하실 지도」 · screens.md) ─────

## 지하실이 열릴 때 (C-188 · C-231): 서장을 따라 하고 있으면 칙령 장착 (p_edict) 뒤 · 아니면 09:00부터, 화면이 빌 때 (calm) 지도 위 연출 「관과 책상」.
## 연출이 없는 판은 2일 06:00 알림 한 줄만
func _cellar_check() -> void:
	if the_run == null or day_done or not the_run.cellar_due():
		return
	if the_run.cellar_scene_due():
		var ready: bool = the_run.opening.is_done("p_edict") or terr.minute >= terr.rules.cellar_scene_latest_minute
		ready = the_run.opening.is_done("p_storage")  # 새 이야기 (C-267): 2일 낮 창고를 놓은 뒤, 「농사」 연구로 이어짐
		if not calm() or not ready:
			return
		set_speed(1)
		terr.research.open_cellar(terr)
		_play_coffin_desk()
		return
	if modal_up() or report_box.visible or is_instance_valid(cutscene) or is_instance_valid(talk) or GameStore.now.guide_busy() or is_instance_valid(map_scene) or windows_up():
		return
	terr.research.open_cellar(terr)
	_cellar_opened_line()


func _cellar_opened_line() -> void:
	var line: String = "영주 집: 지하실이 열렸습니다"
	add_event(line)
	prompt.text = line
	refresh()


## 지도 위 연출 「관과 책상」 (data/scenes/coffin_desk.tres): 끝나면 (Esc 포함) 지하실 지도에서 그대로 조작
func _play_coffin_desk() -> void:
	clear_for_scene()
	close_selection()
	tabs.toggle("")
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	map_scene = MapCutscene.new()
	map_scene.name = "MapCutscene"
	map_scene.setup(self, load("res://data/scenes/coffin_desk.tres") as CutsceneData)
	map_scene.finished.connect(func() -> void:
		layer.queue_free()
		map_scene = null
		_cellar_stage_off()
		people.visible = true
		if not in_cellar:
			enter_cellar()
		_cellar_exit.visible = true
		cellar.glow("desk")
		_cellar_opened_line()
		if not terr.research.visited:
			terr.research.visited = true
			_say_bubble("먼지는 좀 털어 두었습니다. 쥐는… 곧 털겠습니다."))
	layer.add_child(map_scene)


## 지하실을 연출 전 모습으로: 책상 · 세바스가 보이고 배우 · 소품 · 화면 톤 · 확대를 치움
func _cellar_stage_off() -> void:
	cellar.show_desk = true
	cellar.show_sebas = true
	cellar.actors.clear()
	cellar.props.clear()
	cellar.tone = Color(0, 0, 0, 0)
	cellar.zoom_px = CellarView.ZOOMS[1]
	cellar.center()


## 지도 위 연출 아무거나 (C-209 감찰관): 단계표를 재생하고 끝나면 then
func play_map_scene(data: CutsceneData, then: Callable) -> void:
	clear_for_scene()
	hud.close_popup()
	set_mode(Mode.SELECT)
	close_selection()
	tabs.toggle("")
	if in_cellar:
		leave_cellar()
	var layer := CanvasLayer.new()
	layer.layer = 24
	add_child(layer)
	map_scene = MapCutscene.new()
	map_scene.name = "MapCutscene"
	map_scene.setup(self, data)
	ui_root.visible = false  # 연출 중엔 자원 바 · 할 일 · 아래 바를 숨김
	map_scene.finished.connect(func() -> void:
		ui_root.visible = true
		layer.queue_free()
		map_scene = null
		people.visible = true
		_cellar_stage_off()
		refresh()
		then.call())
	layer.add_child(map_scene)


## 「승급 의식」 버튼 (영주 집 창 · 왼쪽 위 문장 메뉴가 같이 부름, C-308): 승급하고, 단계가 올랐으면 연출
func do_stage_up() -> void:
	var from: int = terr.stage
	add_event(BuildingLevels.stage_up(terr))
	refresh()
	if terr.stage > from:
		play_stage_up(from)


## 승급 연출 (C-210 · C-308): 땅은 이미 열렸고, 숲이 물러나고 영주 집이 다시 지어지는 모습만 보여 줌. 끝나면 보던 확대로.
## land_fx: from 앞 단계 · t 숲이 걷힌 정도 · cross 이정표 · house 성 짓기 (모두 0 ~ 1) · sec 숲이 걷히는 초 ·
##   d0 · d1 빛 물결의 처음 · 끝 거리 (새로 열리는 칸의 wave_distance 최소 · 최대) · floor 옛 숲 바닥 그림 · sinks 꺼질 나무 목록
func play_stage_up(from: int) -> void:
	if terr.map.land.is_empty():
		return
	var zoom: float = grid_view.zoom_px
	land_fx = {"from": from, "t": 0.0, "cross": 0.0, "house": 0.0, "sec": StageUpScene.LAND_SECONDS}
	land_fx.merge(stage_up_fx(terr, from))
	play_map_scene(StageUpScene.data(terr, from), func() -> void:
		land_fx = {}  # 꺼질 나무 목록 · 옛 숲 바닥 그림도 여기서 놓아줌
		grid_view.shake = Vector2.ZERO
		grid_view.set_zoom(zoom, grid_view.size / 2.0))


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
		cellar.show_desk = false
		cellar.show_sebas = false
		enter_cellar()
	else:
		leave_cellar()


## 영주 집 창 [지하실] → 지하실 지도 (짓기 UI 숨김 · 시계는 그대로). research = 바로 연구 창
func enter_cellar(research: bool = false) -> void:
	if not terr.research.open and not is_instance_valid(map_scene):  # 연출 (0일 「지하의 토빈」)은 잠긴 지하실도 보여 주기만 함
		return
	hud.close_popup()
	set_mode(Mode.SELECT)
	tabs.toggle("")
	close_selection()
	cellar.setup(terr.research, terr.castle)
	in_cellar = true
	grid_view.visible = false
	cellar.visible = true
	cellar.center()
	_set_build_ui(false)
	if _cellar_exit == null:
		_cellar_exit = Button.new()
		_cellar_exit.name = "CellarExit"
		_cellar_exit.text = "▲ 영지로 올라가기 (Esc)"
		_cellar_exit.focus_mode = Control.FOCUS_NONE
		_cellar_exit.custom_minimum_size = Vector2(240, 44)
		CozyTheme.style_button(_cellar_exit, CozyTheme.LILAC)
		_cellar_exit.pressed.connect(leave_cellar)
		ui_root.add_child(_cellar_exit)
	_cellar_exit.position = Vector2(get_viewport_rect().size.x / 2.0 - 120.0, 60.0)
	_cellar_exit.visible = not is_instance_valid(map_scene)
	_fade_in()
	if not terr.research.visited and not is_instance_valid(map_scene):
		terr.research.visited = true
		_say_bubble("먼지는 좀 털어 두었습니다. 쥐는… 곧 털겠습니다.")
	if research:
		TownWindows.open_research(self)
	refresh()


## [영지로] · 계단 → 영지 지도, 카메라는 영주 집 위
func leave_cellar() -> void:
	if not in_cellar:
		return
	in_cellar = false
	cellar.visible = false
	cellar.selected = ""
	grid_view.visible = true
	if _cellar_exit != null:
		_cellar_exit.visible = false
	if is_instance_valid(wall_box):
		wall_box.queue_free()
	if side_view == "prison":
		close_selection()
	_set_build_ui(true)
	grid_view.focus_cell(terr.castle_center())
	_fade_in()
	refresh()


## 짓기 버튼 · 건축 카드 창 · 할 일 상자 · 급한 일 줄 (지하실에선 숨김)
func _set_build_ui(on: bool) -> void:
	if tabs.dock_panel != null:
		tabs.dock_panel.visible = on
	if tabs.build_panel != null and not on:
		tabs.build_panel.visible = false
	if tabs.road_bar != null and not on:
		tabs.road_bar.visible = false
	if tabs.urgent != null and not on:
		tabs.urgent.visible = false
	todo_panel.visible = on and not select_panel.visible


## 장면 전환: 짧게 어두워졌다 밝아짐
func _fade_in() -> void:
	if not is_inside_tree():
		return
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 1)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.add_child(shade)
	ui_root.move_child(shade, 0)
	var tw := shade.create_tween()
	tw.tween_property(shade, "color:a", 0.0, 0.35)
	tw.tween_callback(shade.queue_free)


## 세바스 말풍선 (알림 줄 위, 시계 안 멈춤)
func _say_bubble(text: String) -> void:
	(unlock_bubble.get_child(0) as Label).text = "세바스: " + text
	unlock_bubble.visible = true
	_unlock_bubble_left = UNLOCK_BUBBLE_SECONDS


func on_cellar_object(id: String) -> void:
	if is_instance_valid(map_scene):
		return
	match id:
		"stairs":
			leave_cellar()
		"jail":
			cellar.selected = "jail"
			open_view("prison")
		"desk":
			TownWindows.open_research(self)
		"wall":
			TownWindows.show_wall_box(self)
		"jar", "altar", "ash":
			TownWindows.show_facility_box(self, id)


## 8일 아침 감찰 결과 연출을 아직 안 봤나 (C-209: 메인 1장 보상 창보다 먼저)
func grade_due() -> bool:
	return bool(terr.audit.result.get("done", false)) and not _grade_shown and int(terr.audit.result.day) + 1 == terr.day


## 할 일 상자 (C-208): 고정한 서브 (최대 3, 누르면 일지 창 그 서브)
var wanted_at: int = -1

func add_quest_lines(box: VBoxContainer) -> void:
	var q: QuestLog = the_run.quests
	for id: String in q.pinned_ids():
		var i: Dictionary = q.info(id)
		if i.is_empty():
			continue
		var steps: Array = i.get("steps", [])
		var tip: String = q.side_line(id) + "\n누르면 일지"
		var right: String = String(i.progress)
		if right == "" and not steps.is_empty():
			right = "보기 ›"
		if id == "sq_refugees" and terr.audit.result.is_empty():  # C-308: 무엇을 하라는 말인지 보이게, 누르면 그 사람들
			if terr.day == terr.rules.audit_day and not terr.audit.wanted_seen().is_empty():
				continue  # 7일 아침에는 위의 붉은 줄이 대신
			TodoSide.todo_row(self, box, "SideTodo_" + id, "쫓기는 피난민 %d명 숨기기" % terr.audit.wanted_people().size(), "감찰 전", CozyTheme.GRAPE, (func() -> void: TownWindows.show_wanted(self)), "%d일 감찰관의 수색 명단에 이름이 있는 사람들입니다. 그날 밤 근무나 채집을 시키거나 지하 창고에 숨기면 됩니다.\n누르면 그 사람들을 봅니다" % terr.rules.audit_day)
			continue
		TodoSide.todo_row(self, box, "SideTodo_" + id, String(i.title), right, CozyTheme.GRAPE, (func() -> void: TownWindows.open_journal(self, id)), tip)


## 20:00 고백 컷인 (영주가 영지에 있을 때): 쌍마다 하나씩, 두 번째부터 짧게
func play_confessions(pairs: Array, i: int) -> void:
	if i >= pairs.size():
		return
	var table: FestivalTable = terr.life.festival_table()
	var a: Dictionary = terr.book.by_id(int(pairs[i][0]))
	var b: Dictionary = terr.book.by_id(int(pairs[i][1]))
	if a.is_empty() or b.is_empty():
		play_confessions(pairs, i + 1)
		return
	var said: Array = ["저… 할 말이 있어요.", "…저도요."]
	if not table.confess_lines.is_empty():
		said = table.confess_lines[_chatter_rng.randi_range(0, table.confess_lines.size() - 1)]
	var short: bool = i > 0
	play_fx(func(fx: FestivalFx) -> void:
		fx.play_confess({"name": a.name, "gender": a.gender, "line": said[0]}, {"name": b.name, "gender": b.gender, "line": said[1]},
			table.confess_short_seconds if short else table.confess_seconds, short),
		play_confessions.bind(pairs, i + 1))


## 연출 하나를 띄움 (CanvasLayer 위, 끝나면 then)
func play_fx(start: Callable, then: Callable) -> void:
	TownWindows.make_room(self)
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
func plaza_cell() -> Dictionary:
	for b in terr.buildings:
		if b.id == "plaza" and b.days_left == 0:
			return b
	return {}


## 광장 가운데의 화면 좌표 (없으면 영주 집)
func plaza_screen() -> Vector2:
	var plaza: Dictionary = plaza_cell()
	var at: Vector2 = terr.center_of(plaza) if not plaza.is_empty() else terr.castle_center()
	return grid_view.global_position + grid_view.cell_to_screen(at)


## ④ 갈림길 횃불이 켜짐 (창 없음). 낮에 갈림길 「예」로 빨리 감았으면 바로 출발
func open_gate() -> void:
	if EveningFlow.baron_evening(self):  # 새 이야기 (C-260): 마지막 저녁 · 결전 준비를 먼저, 끝나면 다시 여기로
		return
	dusk_busy = false
	if not portal_after_report:
		gate_flare_at = people.time  # 횃불 화르륵 (C-253)
	ask_after_ms = Time.get_ticks_msec() + ASK_WAIT_MS
	add_event("해가 졌습니다. 갈림길에 횃불이 켜졌습니다.")
	refresh()
	if portal_after_report:
		portal_after_report = false
		leaving = true
		(func() -> void: PortalSide.portal_go(self)).call_deferred()
	elif gate_map_after:
		gate_map_after = false
		(func() -> void: PortalSide.open_portal_map(self, true)).call_deferred()


var prep_asked: int = 0


## 갈림길 횃불이 켜졌나 (C-068): 18:00 순서 뒤 ~ 04:00, 사냥을 나갈 수 있는 날 (감찰관이 묵는 밤 · 축제를 연 밤은 아님)
func gate_lit() -> bool:
	return not the_run.is_quiet_day() and not day_done and terr.dusk_day == terr.day and terr.minute < terr.rules.gate_close_minute and not audit_stay() and not terr.life.festival_today()


## 나갈 시간 표시를 보일까 (C-253): 횃불 · 이정표 빛 · 「출정 가능」 버튼. 18:00 순서 (식사 → 감찰 → 축제)가 다 끝난 뒤부터
func departure_shown() -> bool:
	return gate_lit() and not dusk_busy


## 넘기기를 시작할 때 이미 열려 있던 일 (TodoCard.open_things)
var dusk_seen: Dictionary = {}


## 글 장면 창 (C-075, screens.md): 다 보거나 건너뛰면 then. 보는 동안 시계 멈춤 (_cutscene으로 셈)
func play_story(story: StoryScript, then: Callable) -> void:
	TownWindows.make_room(self)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var scene_ui := StoryScene.new()
	scene_ui.setup(story)
	cutscene = scene_ui
	scene_ui.finished.connect(func() -> void:
		layer.queue_free()
		cutscene = null
		then.call())
	layer.add_child(scene_ui)


## 갈림길 면접 (screens.md ⑲, C-020 ⑥): 갈림길 종을 누르면 (C-220). 끝나면 영지로
func _show_gate() -> void:
	the_run.dawn_pending = false
	if terr.day == 1 and terr.guide_on:
		GameStore.now.guide_mark("first_interview")  # 1일은 꼭 따라가기 ①이 대신 (C-061)
	GameStore.now.first("first_interview", null, func() -> void: first_ui.show_gate(_after_gate))


## 1일 첫 면접 뒤는 「장부에 오르기」 대화 (C-150) → 바로 영지 (꼭 따라가기가 이어서 안내, C-061)
func _after_gate() -> void:
	report_box.visible = false  # 알현은 새벽 결산 뒤에 이미 봄 (C-220)
	refresh()

## 「장부에 오르기」 대화창 (C-136 · C-150): 세바스 대화창 · 시계 멈춤 → 이름 칸 「잿불 마을」 · 할 일 「감찰 D-n」이 켜짐
func _show_ledger(then: Callable) -> void:
	var hans: bool = terr.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == "한스")
	TownWindows.make_room(self)
	var lines: Array[String] = SEBAS_LEDGER.duplicate()
	lines.append(LEDGER_HANS if hans else LEDGER_SELF)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	talk = SebasDialog.new()
	talk.name = "LedgerTalk"
	talk.setup(lines)
	talk.chosen.connect(func(_choice: String) -> void:
		layer.queue_free()
		talk = null
		terr.audit.ledger_told = true
		add_event("세바스가 에버른 가 증서와 개간 신청서를 %s 케일 성읍 감찰청으로 보냈습니다." % ("한스에게 맡겨" if hans else "직접 들고"))
		refresh()
		then.call())
	layer.add_child(talk)


## 처음 하는 일 안내 하나 (C-061): 탭 · HUD처럼 화면 없이 테스트하는 스크립트는 GameState를 직접 못 불러 여기로
func guide_first(id: String, ring: Variant = null) -> void:
	GameStore.now.first(id, ring)

## 면접 종의 화면 사각형 (그림이 칸 위로 솟은 만큼 위로, C-220). 종이 없는 지도면 갈림길
func bell_rect() -> Rect2:
	var r: Rect2i = terr.map.bell_rect()
	if r.size == Vector2i.ZERO:
		return PortalSide.portal_rect(self)
	var a: Vector2 = grid_view.global_position + grid_view.cell_to_screen(Vector2(r.position) - Vector2(0, 1))
	var b: Vector2 = grid_view.global_position + grid_view.cell_to_screen(Vector2(r.end))
	return Rect2(a, Vector2.ZERO).expand(b)


## 남은 밤 (분): 지금 ~ 06:00 (C-068)
func night_left() -> int:
	var rules: FieldRules = load("res://data/field/rules.tres")
	var left: int = TerritoryLogic.NIGHT_END - maxi(terr.minute, terr.rules.dusk_minute)
	return maxi(left, rules.min_night_minutes)


## 가운데 창이 떠 있나: 동료 고르기 · 넘친 물건 (_portal_box) 또는 공용 확인 창 (C-071)
func modal_up() -> bool:
	return portal_box.visible or ConfirmBox.is_open()


## 남은 낮을 18:00까지 한꺼번에 → 18:00 순서
func fast_to_dusk() -> void:
	minute = TerritoryHud.DAY_START + terr.rules.dusk_minute
	_run_hours()
	if terr.dusk_day != terr.day:
		EveningFlow.dusk(self)


## 사냥 없는 날의 보고 다음 (C-020): 영지민 밤잠 → 저장 → 다음 날 새벽 영지 (새벽 소식부터)
func _sleep_quiet() -> void:
	the_run.end_quiet_day()
	GameStore.now.save_run()
	get_tree().change_scene_to_file(GameStore.TERRITORY_SCENE)


## 출발 준비 화면으로 (화면 테스트 · 옛 흐름): 영지를 떠나 하루를 닫고
func _depart() -> void:
	EveningFlow.leave_by_gate(self, true)


func loot_label(key: String, amount: int) -> String:
	var label: String = {"residents": "영지민", "exp": "경험치"}.get(key, "")
	return "%s %d" % [label if label != "" else Goods.title(key), amount]


# ── 표시 ──────────────────────────────────────────────

func refresh() -> void:
	if terr == null:
		return
	var finished: Array[String] = []
	if not day_done and the_run != null and the_run.quests != null:  # 퀘스트 (C-141): 단계 · 끝 · 보상 (낮이 지나면 다음 날 것을 미리 끝내지 않게)
		the_run.quests.update(finished)
	if not finished.is_empty():
		prompt.text = " / ".join(finished)
		for line in finished:
			add_event(line)
	if the_run != null:  # 밤 파티 (C-168): 떠난 동료 지우기 · 서장 끝 하겐 · 길드 칸이 늘면 채움 → 알림은 기록으로
		the_run.sync_party()
		for line: String in the_run.take_party_notes():
			add_event(line)
			prompt.text = line
	grid_view.queue_redraw()
	hud.refresh()
	TodoSide.refresh_todos(self)
	if the_run != null and the_run.spoils.quest_rewards_pending():  # 낮 퀘스트 보상 (C-141): 그 자리에서
		(func() -> void: TownWindows.open_quest_reward(self)).call_deferred()
	if tabs != null:
		tabs.refresh()
	if lord_menu != null:
		lord_menu.refresh()
	_refresh_warnings()
	_refresh_side()
	_wrap_buttons(side_box)
	select_panel.visible = selection_open() and side_view != "residents"
	if tabs != null:
		tabs.layout_bottom()  # 건물 창이 열리고 닫힐 때 아래 바가 비킴 (C-181)
	if manager != null:
		manager.sync()
	_fit_select_panel.call_deferred()
	if picker != null and picker.visible:
		picker.rebuild()


## 선택 창 폭을 지키게 (약 360): 긴 버튼 글자는 줄바꿈
func _wrap_buttons(node: Node) -> void:
	for child in node.get_children():
		if child is Button and (child as Button).text.length() > 14:
			(child as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_wrap_buttons(child)


## 공용 확인 창을 밝은 종이로 그릴까 (C-216): 낮 영지 위에서만. 지하실은 어두운 쪽
func bright_windows() -> bool:
	return not in_cellar


## ⑦ 선택 창이 열려 있나: 건물·폐허·성·영지민·목록 중 무엇이든 고름
func selection_open() -> bool:
	return side_view != "" or castle_selected or selected_ruin != "" or not terr.by_uid(selected_uid).is_empty()


func close_selection() -> void:
	selected_uid = 0
	castle_selected = false
	selected_ruin = ""
	side_view = ""
	refresh()


## 선택 창 높이: 내용만큼, 화면의 70%와 가운데 줄(도구 바 위까지) 중 작은 쪽까지 (넘치면 창 안에서 스크롤)
func _fit_select_panel() -> void:
	if select_scroll == null or not is_inside_tree():
		return
	var h: float = side_box.get_combined_minimum_size().y + 4
	# 남는 높이 = 창 − 위 줄 − 아래 줄 − 여백 − (선택 창 테두리·닫기 줄). 가운데 줄 크기는 이 창 때문에 늘 수 있어서 직접 계산
	var root: Control = middle.get_parent()
	var overhead: float = select_panel.get_combined_minimum_size().y - select_scroll.custom_minimum_size.y
	var used: float = (root.get_child(0) as Control).size.y + (root.get_child(root.get_child_count() - 1) as Control).size.y + 16.0 + 6.0 * 2.0 + overhead + 4.0
	var room: float = get_viewport_rect().size.y - used
	var dock_r: Rect2 = tabs.dock_panel.get_global_rect() if tabs != null and tabs.dock_panel != null else Rect2()
	if tabs != null and tabs.dock_panel != null and tabs.dock_panel.is_visible_in_tree() and dock_r.end.x > select_panel.get_global_rect().position.x - 2.0:  # 아래 바 (C-180)와 겹치면 그 위까지만 (C-181: 보통은 바가 왼쪽으로 비킴)
		var dock_top: float = get_viewport_rect().size.y - TerritoryTabs.DOCK_MARGIN - tabs.dock_panel.get_combined_minimum_size().y
		room = minf(room, dock_top - 6.0 - middle.get_global_rect().position.y - overhead)
	elif select_foot.visible:  # 건물 창 (C-181): 아래 바가 비켜서 화면 아래까지
		room = get_viewport_rect().size.y - TerritoryTabs.DOCK_MARGIN - middle.get_global_rect().position.y - overhead
	var cap: float = room if select_foot.visible else minf(get_viewport_rect().size.y * 0.7, room)
	select_scroll.custom_minimum_size.y = maxf(minf(h, cap), 60.0)


## ⑨ 경고 묶음 (C-006 4장): 빨간 테두리 + 문장 + (개수), 누르면 그곳으로
func _refresh_warnings() -> void:
	for child in warn_box.get_children():
		warn_box.remove_child(child)
		child.queue_free()
	if day_done:
		return
	for w in WorkReport.warnings(terr):
		var button := Button.new()
		button.text = "%s%s" % [w.text, " (%d)" % w.count if int(w.count) > 0 else ""]
		button.icon = TerritoryHud.icon("alert-triangle")
		button.add_theme_constant_override("icon_max_width", 14)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(300, 0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.18, 0.04, 0.05, 0.85)
		style.border_color = Color(0.9, 0.25, 0.25)
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(5)
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, style)
		button.tooltip_text = "누르면 그곳으로 (다시 누르면 다음 대상)"
		button.pressed.connect(on_warning.bind(w))
		warn_box.add_child(button)


## 경고·막힌 곳 안내를 누르면 (C-006 4장): 일자리 목록 · 건물 · 도구 · 영지민 목록 · 영지민 상태창. 같은 경고를 다시 누르면 다음 대상
func on_warning(w: Dictionary) -> void:
	var targets: Array = w.get("targets", [])
	if targets.is_empty():
		return
	var i: int = int(_warn_index.get(w.id, 0)) % targets.size()
	_warn_index[w.id] = i + 1
	var target: Dictionary = targets[i]
	match String(target.kind):
		"jobs":  # 일 · 칸 → 일별 영지민 목록
			open_residents("job")
		"building":
			focus_building(int(target.uid))
		"tool":
			pick_tool(String(target.tool))
		"build":  # 이 건물 짓기 도구를 쥠 (보관 칸이 꽉 참 → 창고 짓기, C-009)
			start_build(String(target.id))
		"residents":
			open_residents(String(target.filter))
		"resident":
			open_view("resident:%d" % int(target.id))
		"view":  # 갈증 혈족 → 큰 창 관리인 탭 (C-015 · C-238)
			if String(target.view) == "companions":
				open_people("sup")
			else:
				open_view(String(target.view))


## 이 건물로 카메라를 옮기고 선택 창을 엶 (일자리 목록·경고)
func focus_building(uid: int) -> void:
	var b: Dictionary = terr.by_uid(uid)
	if b.is_empty():
		return
	hud.close_popup()
	set_mode(Mode.SELECT)
	side_view = ""
	castle_selected = false
	selected_ruin = ""
	selected_uid = uid
	grid_view.focus_cell(terr.center_of(b))
	refresh()


## 새 이야기의 메인 (C-321): ★ 단계 + 진행 → 「오늘 밤: …」 (낮 단계일 때) 또는 끝 조건 한 줄 → 남은 일 최대 두 줄. ★이 공부면 true
const LEFT_MAX: int = 2
## 선택 창 (건물 · 영주 집 · 폐허 · 영지민) = 밝은 종이 (C-216): 색을 안 정한 글 · 버튼은 이 테마를 물려받음. 지하실 감옥 창만 어두운 쪽
func style_select_panel() -> void:
	if _select_style_dark == int(in_cellar):  # 바뀔 때만: 매번 다시 걸면 배치가 한 박자 늦게 자리잡음
		return
	_select_style_dark = int(in_cellar)
	select_panel.theme = null if in_cellar else CozyTheme.theme()
	select_panel.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.88) if in_cellar else CozyTheme.window(10.0))


## 오른쪽: 고른 건물 패널 (효율·대성공·배치) 또는 동료 목록
func _refresh_side() -> void:
	style_select_panel()
	for child in select_foot.get_children():
		select_foot.remove_child(child)
		child.queue_free()
	select_foot.visible = false
	select_close.visible = true
	for child in side_box.get_children():
		if child == people_box:
			side_box.remove_child(child)
			continue
		side_box.remove_child(child)  # 새 줄이 같은 이름(ResidentRow_n)을 쓰게 바로 뺌
		child.queue_free()
	if side_view == "residents":  # 가운데 관리창 (C-107)이 보여 줌: 오른쪽 창은 비움
		return
	if side_view.begins_with("resident:"):
		ResidentSide.resident_view(self, int(side_view.get_slice(":", 1)))
		return
	if side_view == "hider":  # 숨어 살던 사람 (C-309)
		DaySceneUi.hider_view(self)
		return
	if side_view.begins_with("hunter:"):
		HunterSide.build(self, side_view.substr(7))
		return
	if side_view.begins_with("sup:"):
		SupSide.build(self, side_view.substr(4))
		return
	if side_view == "prison":
		PrisonSide.prison_view(self)
		return
	if selected_ruin != "" and terr.cleared_ruins.has(selected_ruin):
		selected_ruin = ""  # 뒤지기가 끝나 치워진 폐허는 창을 닫음
	if selected_ruin != "":
		_ruin_view(selected_ruin)
		return
	if castle_selected:
		_castle_view()
		return
	var b: Dictionary = terr.by_uid(selected_uid)
	if not b.is_empty():
		BuildingPanel.new(self).fill(b)  # 건물 정보 창 (C-181): 그림 · 상태 · 생산 막대 · 얼굴 카드 · 단계 줄 · 아래 고정 버튼
		return


## 건물 철거 확인 창 (C-071 ①): 돌려받는 것 · 일자리 · 집 · 창고 상한. [예] → 헐림 (도구는 그대로 쥔 채)
## 「이동」 (C-072): 건물 창을 닫고 옮기기 도구를 쥠 (확인 창 없음)
func start_move(uid: int) -> void:
	if day_done or terr.by_uid(uid).is_empty():
		return
	close_selection()
	move_uid = uid
	set_mode(Mode.MOVE)


## 옮기기 도구 안내 줄: 커서 칸에 놓을 수 있나
func move_prompt(cell: Vector2i) -> String:
	var b: Dictionary = terr.by_uid(move_uid)
	if b.is_empty():
		return ""
	var bname: String = TerritoryLogic.building_data(b.id).display_name
	var why: String = terr.move_block_reason(move_uid, cell) if cell.x >= 0 else ""
	if why != "":
		return "%s 옮기기: %s (오른쪽 클릭 · Esc = 취소)" % [bname, why]
	return "%s 옮기기: 놓을 곳을 클릭 (무료 · 바로). 오른쪽 클릭 · Esc = 취소" % bname


func ask_demolish(b: Dictionary) -> void:
	if b.id == "portal":  # C-335
		prompt.text = "성의 포탈은 철거할 수 없습니다 (옮기기는 됨)"
		return
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var unfinished: bool = b.days_left > 0
	var notes: Array[String] = []
	var back: Dictionary = terr.demolish_refund(b)
	if unfinished and back.is_empty():
		notes.append("아직 낸 비용이 없어 돌려받을 것도 없습니다")
	elif unfinished:
		notes.append("낸 비용 전부를 돌려받습니다 (%s)" % _cost_text(back))
	else:
		notes.append(("%s 돌려받습니다" % BattleTypes.josa(String(_cost_text(back)), "을", "를") if not back.is_empty() else "돌려받는 것이 없습니다"))
	var workers: int = terr.book.seated(b.uid).size()
	if workers > 0:
		notes.append("일하던 %d명이 일자리를 잃습니다" % workers)
	var living: int = terr.book.residents_of(b.uid).size() if terr.is_home(b) else 0
	if living > 0:
		notes.append("사는 %d명이 집을 잃습니다" % living)
	if not unfinished:
		var cut: PackedStringArray = []
		for res: String in Logistics.STORED:
			var n: int = data.storage_cap(res, int(b.get("level", 1)))
			if n > 0:
				cut.append("%s −%d" % [Goods.title(res), n])
		if not cut.is_empty():
			notes.append("상한이 %s 줄어듭니다 (넘치면 넘친 물건 창이 뜹니다)" % BattleTypes.josa(" · ".join(cut), "으로", "로"))
	var level: String = " (Lv %d)" % int(b.get("level", 1)) if data.max_level > 1 else ""
	var fresh: bool = terr.is_new_site(b)  # 짓는 중 = 「취소」, 서 있는 건물 = 「철거」
	var ask: String = "%s 공사를 취소하시겠습니까?" % terr.home_name(b) if fresh else "%s%s%s 철거하시겠습니까?" % [terr.home_name(b), level, ConfirmBox.obj(terr.home_name(b))]
	ConfirmBox.ask(ask, notes, func() -> void:
		if terr.by_uid(b.uid).is_empty():
			return
		terr.demolish(b.uid)
		if selected_uid == b.uid:
			selected_uid = 0
		var done: String = "%s %s" % [data.display_name, "공사 취소" if fresh else "철거"]
		prompt.text = "%s — %s" % [done, "돌려받은 것 없음." if back.is_empty() else ("낸 비용을 전부 돌려받았다." if unfinished else "비용 50%를 돌려받았다.")]
		add_event(done)
		refresh())


## 업그레이드 취소 확인 창 (공사 줄 ✕ · 건물 창 [업그레이드 취소]): 건물은 원래 레벨로 남음
func ask_cancel_upgrade(b: Dictionary) -> void:
	var bname: String = terr.home_name(b)
	var paid: Dictionary = terr.bound(b)
	var notes: Array[String] = ["건물은 %d레벨 그대로 남습니다" % int(b.get("level", 1)),
		"낸 비용 전부를 돌려받습니다 (%s)" % _cost_text(paid) if not paid.is_empty() else "아직 낸 비용이 없어 돌려받을 것도 없습니다"]
	ConfirmBox.ask("%s 업그레이드를 취소하시겠습니까?" % bname, notes, func() -> void:
		if not terr.by_uid(b.uid).get("upgrading", false):  # 묻는 사이 끝남
			return
		var back: Dictionary = terr.cancel_upgrade(b.uid)
		var done: String = "%s 업그레이드 취소" % bname
		prompt.text = "%s — %s" % [done, "돌려받은 것 없음." if back.is_empty() else "낸 비용을 전부 돌려받았다."]
		add_event(done)
		refresh())


## 업그레이드 확인 창 (C-071 ②): 드는 것 → [예]일 때 재료가 빠짐
func ask_upgrade(b: Dictionary) -> void:
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var cost: Dictionary = BuildingLevels.upgrade_cost(terr, b)
	var notes: Array[String] = ["드는 것: %s" % _cost_text(cost)]  # 올리는 동안에도 원래 레벨로 일함 → 쉬는 줄 없음
	var level: int = int(b.get("level", 1))
	for row: Dictionary in BuildingLevels.level_changes(terr, b, level, level + 1):  # 바뀌는 것만 한 줄에 하나 (C-255)
		notes.append("%s %s → %s" % [row.name, row.now, row.next])
	if data.night_bonuses.size() >= level and TerritoryLogic.BONUS_TEXT.has(data.night_bonuses[level - 1]):
		notes.append("밤 보너스: " + String(TerritoryLogic.BONUS_TEXT[data.night_bonuses[level - 1]]))
	if terr.is_home(b):
		notes.append("올리는 동안에도 사는 사람은 그대로 잡니다")
	var bname: String = terr.home_name(b)
	ConfirmBox.ask("%s%s %d레벨로 올리시겠습니까?" % [bname, ConfirmBox.obj(bname), int(b.get("level", 1)) + 1], notes, func() -> void:
		BuildingLevels.upgrade(terr, b.uid)
		refresh())


## 비용 · 돌려받는 것 글: 「나무 15 · 돌 5」 (자원 · 아이템)
func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in cost:
		if int(cost[key]) <= 0:
			continue
		parts.append("%s %d" % [Goods.title(key) if Goods.NAMES.has(key) else item_name(key), int(cost[key])])
	return " · ".join(parts)


## 바로 완공 뒤: 완공 문장을 사건 기록에, 주거지·일하는 건물이면 안내 줄 (C-005 4장). 창은 저절로 안 엶 (고른 건물 · 열린 창 · 쥔 도구 그대로, C-246)
func _after_instant() -> void:
	for line in terr.take_events():
		add_event(line)
	var uid: int = terr.just_completed
	terr.just_completed = 0
	if uid == 0:
		return
	var b: Dictionary = terr.by_uid(uid)
	if b.is_empty() or not (terr.is_home(b) or TerritoryLogic.building_data(b.id).slot_kind() != ""):
		return
	if terr.is_home(b):  # 노숙하던 사람이 바로 들어감 (C-078): 「움막 완공: 토빈이 들어가 삽니다」, 빈자리가 남으면 들이기
		prompt.text = terr.move_in_text if terr.move_in_text != "" else "세바스: 새 집입니다. 들어올 사람이 생기면 알아서 들어갑니다."
	elif flash_if_seats(b):
		prompt.text = "%s 완공! 건물을 눌러 일할 사람을 앉혀 주세요." % TerritoryLogic.building_data(b.id).display_name
	else:
		prompt.text = "%s 완공! 앉혀 둔 사람이 일하러 갑니다." % TerritoryLogic.building_data(b.id).display_name


## 빈 칸이 있는 일하는 건물이면 깜빡일 건물로 기억 (눌러서 열면 「+」가 깜빡임, C-246). 기억했으면 true
func flash_if_seats(b: Dictionary) -> bool:
	if b.is_empty() or terr.is_home(b) or TerritoryLogic.building_data(b.id).slot_kind() == "" or terr.book.free_seats(b) <= 0:
		return false
	flash_uid = int(b.uid)
	return true


func home_name(uid: int) -> String:
	return "집 없음" if uid == 0 else "%s #%d" % [terr.home_name(terr.by_uid(uid)), uid]


## 맞는 동료가 감독할 때 특수 효과 (C-052, 툴팁)
const SUPERVISE_SPECIAL: Dictionary = {"blacksmith": "걸작: 무기 강화 하루 1번 +1 더", "hunter": "고기 ×2 · 다음 밤 사냥 핀 +1",
	"tax_officer": "장부소 금화 +50% · 장날 −20%", "cook": "요리 ×2 · 먹은 영지민 기분 +3", "alchemist": "사혈 피 +20% · 하급 회복약 하루 1개",
	"wolf_child": "벌목장 나무 ×2"}


## 건물 창 칸의 영지민을 바로 뺌 (오른쪽 클릭, C-116). 노는 영지민이 됨
func unseat_hand(p: Dictionary, b: Dictionary) -> void:
	terr.book.unseat(p)
	prompt.text = "%s: %s에서 뺐어요 (%s)." % [p.name, TerritoryLogic.building_data(b.id).display_name, terr.book.job_text(p)]
	refresh()


## 집에서 내보냄 (집 창 얼굴 오른쪽 클릭 · [−] · 바꾸기 목록 [내보내기])
func move_out(p: Dictionary, b: Dictionary) -> void:
	terr.book.set_home(p, 0)
	prompt.text = "%s: %s에서 내보냈어요." % [p.name, terr.home_name(b)]
	refresh()


## 잔해 패널 (C-059 · C-153): 치울 곳으로 표시 → 건축공이 와서 치움 → 보상 + 재료, 폐허는 빈 땅
func _ruin_view(ruin_id: String) -> void:
	var r: Dictionary = terr.map.ruin(ruin_id)
	var at := Vector2i(int(r.x), int(r.y))
	var job: Dictionary = ClearWork.clear_job_at(terr, at)
	side_label(r.name, 20)
	var minutes: int = int(terr.rules.clear_minutes.get("ruin", 90))
	if r.get("plot", false):  # 헐린 집터: 재료만 (C-343)
		var debris: Dictionary = ClearWork.debris_of(r)
		var parts: PackedStringArray = []
		for res: String in debris:
			parts.append("%s %d" % [Goods.title(res), int(debris[res])])
		side_label("건축공이 와서 치웁니다 (%d분). 다 치우면 %s가 나오고 빈 땅이 돼요." % [minutes, " · ".join(parts)], 13)
	else:
		side_label("건축공이 와서 치웁니다 (%d분). 다 치우면 %s, 그리고 빈 땅이 생겨요." % [minutes, terr.loot_text(ClearWork.ruin_loot(r))], 13)
	if not job.is_empty():
		var state: String = "치우는 중 · %d분 남음" % ClearWork.clear_minutes_left(terr, job) if terr.logistics.crew_on_clear(String(job.key), false) > 0 \
			else ("길이 막힘 (옆 칸이 막혀 건축공이 닿지 못함)" if bool(job.get("blocked", false)) else "공사 줄 %d번째" % WorkSide.queue_rank(self, String(job.key)))
		side_label(state, 12)
	var clear := Button.new()
	clear.name = "RuinClear"
	clear.text = "치우기 취소" if not job.is_empty() else "치울 곳으로 표시"
	clear.disabled = day_done or terr.cleared_ruins.has(ruin_id)
	clear.pressed.connect(func() -> void:
		prompt.text = terr.demolish_cell(at)
		refresh())
	side_box.add_child(clear)


## 펼친 치울 곳 묶음 (첫 key)
var queue_open_groups: Dictionary = {}

## 방금 만든 전용 아이템이 끼워진 것을 보여 줌 (C-264): 주인의 상태창을 「전용」 칸으로 열고 그 칸에 빛줄기
func show_exclusive(data: ExclusiveData) -> void:
	for h: Dictionary in the_run.hunter_list:
		if String(h.get("named", "")) == data.owner:
			lord_menu.open_gear(String(h.id), "armor")
			if the_run.gear_rack.exclusive_made(data.owner):
				lord_menu.status.stage.beam("armor")
			return


# ── 성 · 영지민 · 감옥 · 서약 (residents.md · dungeon.md · thralls.md) ──

## 영주 집 창 (C-183): 다른 건물 창과 같은 모양 (BuildingPanel.fill_castle). 서재 · 보관함 · 각성 · 눈빛은 다른 곳에서만
func _castle_view() -> void:
	BuildingPanel.new(self).fill_castle()


## 낮 사건 자리를 눌렀나 (C-309): 발자국 끝 (한 칸 둘레) → 다음 토막 · 숨어 살던 사람 → 창
func press_day_scene(cell: Vector2i, who: String) -> bool:
	if tool_mode == Mode.SELECT and LieUi.press(self, who):
		return true
	if tool_mode != Mode.SELECT or day_done or who != "" and who != "hider":
		return false
	var d: DayScenes = terr.day_scenes
	if who == "hider":
		open_view("hider")
		return true
	var end: Vector2i = d.trail_end()
	if end.x < 0 or maxi(absi(cell.x - end.x), absi(cell.y - end.y)) > 1:
		return false
	var text: String = d.follow()
	add_event(text)
	prompt.text = text
	if bool(d.bread.found):
		open_view("hider")
	else:
		refresh()
	return true


## 지도의 동그라미를 눌렀을 때 ("p:<id>" 영지민 · "g:<id>" 구울)
func select_person(key: String) -> void:
	selected_uid = 0
	castle_selected = false
	selected_ruin = ""
	if key.begins_with("h:") or key.begins_with("c:"):  # 동료 (C-249) · 관리인 (C-276) → 영지민과 같은 오른쪽 상태창
		if lord_menu.window.visible or lord_menu.status.visible:
			lord_menu.close()
		side_view = ("hunter:" if key.begins_with("h:") else "sup:") + key.substr(2)
		refresh()
		return
	side_view = "resident:" + key.get_slice(":", 1)
	refresh()


const RES_BAR_W: float = 34.0


func row_icon(tex: Texture2D, color: Color, node_name: String) -> TextureRect:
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
func mini_bar(value: int, high_good: bool, width: float = RES_BAR_W) -> Control:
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
	GameTheme.title(name_label, 20)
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
		key.add_theme_font_size_override("font_size", 13)
		key.add_theme_color_override("font_color", CozyTheme.INK2)
		bars.add_child(key)
		var bar: Control = mini_bar(int(stat[1]), bool(stat[2]), 170.0)
		bar.tooltip_text = String(stat[3])
		bar.mouse_filter = Control.MOUSE_FILTER_STOP
		bars.add_child(bar)
		var num := Label.new()
		num.name = String(stat[4])
		num.text = String(stat[5])
		num.add_theme_font_size_override("font_size", 13)
		bars.add_child(num)
	side_box.add_child(bars)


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
	side_box.add_child(tab_row)
	side_box.add_child(HSeparator.new())


func back_to(view: String) -> void:
	var back := Button.new()
	back.text = "◂ 목록으로"
	back.pressed.connect(func() -> void:
		side_view = view
		refresh())
	side_box.add_child(back)


func back_to_castle() -> void:
	var back := Button.new()
	back.text = "◂ 성으로"
	back.pressed.connect(func() -> void:
		side_view = ""
		castle_selected = true
		selected_uid = 0
		selected_ruin = ""
		refresh())
	side_box.add_child(back)


func item_name(item_id: String) -> String:
	return Goods.title(item_id)  # 아이템 · 식량 · 마법 재료 (C-112)


func side_label(text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(300, 0)
	label.add_theme_font_size_override("font_size", font_size)
	side_box.add_child(label)


## 지도 위에 떠 있는 창 (C-006 2장): 반투명 검정 + 얇은 테두리, 클릭이 지도로 안 새게
static func overlay_panel(alpha: float = 0.75) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MoonTheme.float_panel(maxf(alpha, 0.88)))  # 달밤의 성채 (C-180)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	return panel


## 접힌 창 기억 (user://territory_ui.cfg)
func pref(key: String, default: bool) -> bool:
	return bool(prefs.get_value("ui", key, default))


func set_pref(key: String, value: bool) -> void:
	prefs.set_value("ui", key, value)
	prefs.save(prefs_path)


# ── 영주 걷기 · 낮 햇빛 · 영지 사건 전투 (C-017) ─────────
## 웹으로 치면: 매 프레임(_process) 키 상태를 읽어 "다음 칸" 하나를 정하고, 그 칸까지는 CSS transition처럼 그림만 보간.


func ui_blocking() -> bool:
	return modal_up() or report_box.visible


## 가운데 창 (포탈 창과 같은 틀, 떠 있는 동안 시계 멈춤): 제목 + 내용 상자
func _open_modal(text: String) -> VBoxContainer:
	TownWindows.make_room(self)
	modal_kind = "modal"
	for child in portal_box.get_children():
		portal_box.remove_child(child)
		child.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	portal_box.add_child(box)
	var title := Label.new()
	title.text = text
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)
	portal_box.visible = true
	return box


## 「넘친 물건」 창 (C-059 1장): 자원마다 지금 / 상한 / 들어오려는 양 / 넘친 양 + 버리기 (− 버튼 · 숫자).
## 들어오는 것은 자동으로 버리지 않음. 모두 상한 안이면 「확인」이 켜지고, 누르면 닫히고 시계가 다시 흐름. Esc로는 안 닫힘
func show_overflow() -> void:
	var lg: Logistics = terr.logistics
	var box: VBoxContainer = _open_modal("넘친 물건: 창고가 가득 찼습니다")
	modal_kind = "overflow"
	var hint := Label.new()
	hint.text = "상한을 넘은 만큼 버려야 들어옵니다 (창고에 있던 것이든 들어오려는 것이든). 창고를 더 지으면 상한이 늘어요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(440, 0)
	hint.add_theme_font_size_override("font_size", 13)
	box.add_child(hint)
	for row: Dictionary in lg.overflow_rows():
		var res: String = String(row.res)
		var line := HBoxContainer.new()
		line.name = "Overflow_" + res
		line.add_theme_constant_override("separation", 6)
		box.add_child(line)
		var info := Label.new()
		info.text = "%s  지금 %d / 상한 %d · 들어오려는 양 %d · 넘침 %d" % [Goods.title(res), int(row.now), int(row.cap), int(row.incoming), int(row.over)]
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
			show_overflow())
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
			ConfirmBox.ask("%s %d%s 버리시겠습니까?" % [Goods.title(res), n, ConfirmBox.obj(str(n))], ["버린 것은 돌아오지 않습니다"], func() -> void:
				lg.discard(res, n)
				show_overflow()))
		line.add_child(drop)
	if terr.shop.built():  # 상점이 있으면 넘친 자원을 팔 수 있음 (C-086 4장)
		var sell := Button.new()
		sell.name = "OverflowShop"
		sell.text = "상점에 팔기"
		sell.focus_mode = Control.FOCUS_NONE
		sell.disabled = not terr.shop.is_open()
		sell.tooltip_text = "상점 문이 닫혔습니다 (06:00~22:00)" if sell.disabled else "상점 화면이 팔기 탭으로 열립니다"
		sell.pressed.connect(func() -> void: TownWindows.open_shop(self, "sell"))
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
		portal_box.visible = false
		modal_kind = ""
		refresh())
	box.add_child(ok)


