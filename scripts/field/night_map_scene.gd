class_name NightMapScene
extends Control
## 밤 지도 화면 (C-049, field-play.md 11장 · screens.md ②). 규칙은 NightMapLogic에 맡기고, 여기서는 그리기 · 입력 · 화면 전환만.
## 웹으로 치면 상태 스토어(NightMapLogic)를 읽어 그리는 컴포넌트. 이웃 자리를 누르면 → 1.5초 날아가는 연출 → move_to() → 도착하면 바로 그 자리 일.
## C-117 · C-175: 성이 가운데, 이웃 영지 4곳 (줄기 · 가지 · 잔가지 · 영지끼리 닿는 길) · 띠 4개 (성 둘레 원). 지도는 지금 자리를 가운데로 확대해 보여 주고, M = 확대 3단계 (가까이 → 둘레 → 전체 지도).
##
## 조작 (controls.md 1장): 이웃 자리 클릭 = 한 칸 이동 (이웃이 아니면 못 가는 이유만). 오른쪽 클릭 = 살펴보기 (정보 + 「여기로 이동」).
## R 귀환 · M 전체 지도. 마우스만으로도 전부 (핀 창 · 아래 버튼)
## 화면 (C-116 · C-214 그림 = NightMapArt): 지도 = 화면 전체 (배경 그림 + 어둠). 늘 떠 있는 것 = 왼쪽 위 영주 판 · 위 가운데 시계 판 · 오른쪽 아래 [귀환 n분] · 메뉴 · 기록.
## 할 일 줄 (★ · ✦ · ⚠, C-141) · 「✦ n」 · 핀 창 · 한 줄 알림 · 야영 · 시체 꾸미기는 있을 때만. 핀은 아이콘만 + 마우스 상자, 고른 길만 금색

const REWARD_SCENE: String = "res://scenes/ui/reward.tscn"
const MENU_SCENE: String = "res://scenes/ui/title.tscn"

## 기본 창 크기. 지도는 이보다 작아지지 않음
const BASE_SIZE: Vector2 = Vector2(1152, 648)
const SITE_RADIUS: float = 13.0
## 지도 확대 4단계 (C-309, 휠 · [-] [+] · = · - · M): 가까이 (지금 자리 가운데) · 조금 멀리 · 둘레 · 전체 지도. 지도 한 장 = 648 × 배율 (정사각).
## 가까이 = 배경 그림 1픽셀이 화면 2픽셀. 전체 지도는 위아래 판에 안 가리게 조금 작게 + 아래로.
## 단계 표: 아래 배열들은 같은 순서 (단계를 더하면 모두 한 칸씩)
const ZOOM_NAMES: Array[String] = ["가까이", "조금 멀리", "둘레", "전체"]
const ZOOMS: Array[float] = [NightMapArt.ART_SIZE / BASE_SIZE.y * 2.0, NightMapArt.ART_SIZE / BASE_SIZE.y * 1.4, 2.3, 588.0 / BASE_SIZE.y]
## 자리 반지름 (px) · 갈 수 있는 칸 고리가 그보다 큰 만큼 · 길 굵기
const ZOOM_RADIUS: Array[float] = [13.0, 13.0, 5.0, 3.0]
const ZOOM_RING: Array[float] = [6.0, 2.0, 5.0, 2.0]
const ZOOM_ROAD: Array[float] = [1.0, 1.0, 0.7, 0.6]
## 길 굵기 (화면 px, 테두리 빼고, 임시). 없는 종류 (영지끼리 닿는 길 · 숨은 길)는 ROAD_THIN · 지금 갈 수 있는 길은 그만큼 더 · 테두리 한쪽 · 점선 한 토막과 틈
const ROAD_WIDTH: Dictionary = {"trunk": 8.0, "branch": 6.0, "twig": 4.0}
const ROAD_THIN: float = 4.0
const ROAD_NEAR: float = 2.0
const ROAD_EDGE: float = 2.0
const ROAD_DASH: Vector2 = Vector2(14.0, 9.0)
## 한 칸 도착 때 영주에게서 밀려나며 열리는 곳 (지도 0~1). 더 먼 곳은 저마다 제자리에서
const NEAR_OPEN: float = 0.15
## 큰길 연출이 성에서 닿는 거리 (지도 0~1)
const ROAD_REACH: float = 0.55
## 메달로 그리는 마지막 단계 (그 뒤는 점) · 「둘레」 단계
const ZOOM_MEDAL_LAST: int = 1
const ZOOM_AROUND: int = 2
## 1막 원 (NightMapLogic.ringed)일 때의 「둘레」 배율 · 원 (또는 열린 큰길 끝)에서 화면 끝까지 남기는 지도 폭 (0~1)
const RING_AROUND: float = 3.3
const RING_MARGIN: float = 0.012
## 안개 너머 불빛 (가안): 원에서 불빛까지 · 불빛이 보이게 원 둘레에 더 보여 주는 폭 (지도 0~1)
const LAMP_OUT: float = 0.03
const LAMP_MARGIN: float = 0.03
const FULL_SHIFT: Vector2 = Vector2(0, 28)
## 누르는 범위: 자리 반지름 + 이만큼 (여럿이면 가장 가까운 것)
const CLICK_PAD: float = 10.0
## 옮겨 보기 (C-309): WASD · 화살표 빠르기 (화면 px/초, 영지 지도 GridView.PAN_SPEED와 같은 값) · 이보다 덜 움직인 오른쪽 클릭은 끌기가 아님 (영지 지도와 같은 규칙)
const PAN_SPEED: float = 700.0
const DRAG_PIXELS: float = 5.0
## 메달 하나가 차지하는 칸 (이름표가 이것을 안 덮게)
const MEDAL_BOX: Vector2 = Vector2(24, 26)
## 전투에서 돌아와도 보던 단계가 남게 (가까이 · 조금 멀리만, 저장 파일에는 안 넣음). 새 밤은 늘 「가까이」
static var _kept_zoom: int = 0
## 전체 지도의 영지 이름 상자 자리 (가운데, C-214). 기본 창 기준이라 큰 창에서는 화면 가운데에 맞춰 옮김
const REALM_BOXES: Dictionary = {"west": Vector2(150, 200), "south": Vector2(150, 460), "north": Vector2(1002, 200), "east": Vector2(1002, 460)}
## 띠 바닥을 나누는 각도 칸 수 (칸마다 가장 가까운 줄기의 영지 색)
const FLOOR_STEPS: int = 120
const BAND_RING_COLOR: Color = Color(0.85, 0.8, 0.7, 0.13)
const REALM_EDGE_COLOR: Color = Color(0.9, 0.85, 0.75, 0.13)
## 영지 이름 자리: 핵심부 쪽에서 이만큼 돌림 (라디안)
const REALM_LABEL_TURN: float = 0.3
## 영지끼리 닿는 곳 (C-175): 닿는 길 빨간 고리 · 포탈 금색 육각
const CONTACT_COLOR: Color = Color(0.9, 0.25, 0.2, 0.85)
## 숨은 자리 (C-176): 드러난 숨은 칸 · 숨은 길은 보라 ?, 깬 곳은 회색
const HIDDEN_COLOR: Color = Color(0.72, 0.45, 0.95)
const CROSS_ROAD_COLOR: Color = Color(0.73, 0.73, 0.73, 0.8)
## 익숙해진 땅의 길 (C-163): 영지 색을 이만큼 밝게
const FAMILIAR_LIGHTEN: float = 0.4
const FAMILIAR_LEGEND: String = "밝은 길 = 익숙해진 땅 (자동)"
## 잔가지 끝 등급 색
const GOLD: Color = Color("f1c40f")
## 고른 길 (마우스를 댄 이웃 · 살펴보는 이웃 · 가는 중인 길)만 금색 (C-116)
const PICK_ROAD_COLOR: Color = Color(1.0, 0.85, 0.3)
## 자동 이동 미리보기 (C-174): 고른 길 노랑 · 다른 길 회색 · 🌅 넘으면 빨강
const AUTO_COLOR: Color = Color(1.0, 0.9, 0.25)
const AUTO_ALT_COLOR: Color = Color(0.7, 0.7, 0.7, 0.7)
const AUTO_LATE_COLOR: Color = Color(0.95, 0.3, 0.25)
## 핀 아이콘 묶음 색 (C-053 · C-141): ⚔ 사냥 · ☠ 강적 · 👤 사람 · ⛺ 쉼터 · ? 수수께끼 · ♛ 보스 · ✦ 서브 퀘스트 (은색)
const GROUP_COLORS: Dictionary = {"hunt": Color(0.85, 0.55, 0.3), "elite": Color(0.75, 0.3, 0.85), "people": Color(0.95, 0.4, 0.4),
	"rest": Color(0.4, 0.85, 0.5), "mystery": Color(0.45, 0.7, 0.95), "boss": Color(0.95, 0.15, 0.2), "side": Color(0.85, 0.88, 0.95)}

## 지도 그림 자리 (화면 픽셀): 창 전체 (C-116). 알약 · 버튼 · 핀 창은 그 위에 뜸. 창 비율이 16:9가 아니면 기본보다 넓거나 길어짐 (C-268)
var map_rect: Rect2 = Rect2(Vector2.ZERO, BASE_SIZE)
var _run: RunState
var _night: NightMapLogic
var _leaving: bool = false
## 즉결 결과 창이 떠 있음 (C-163): [확인]을 누를 때까지 핀 창 · 이동을 막음
var _instant_open: bool = false
## 날아가는 연출: 지나갈 점들 (화면 좌표) · 0~1 · 도착할 자리 · 귀환인가 (가장 빠른 길로 한 번에) · 자동 이동의 한 칸인가 ("pass" 지나감 · "auto" 마지막 칸)
var _fly_points: PackedVector2Array = []  # 지도 좌표 (0~1): 가는 중에 화면이 움직여도 그대로
## _fly_points의 토막마다 길이 휜 만큼 (_bend)
var _fly_bends: PackedVector2Array = []
## 가는 중에 돌아섰을 때 영주가 떠 있는 곳 (지도 좌표, INF = 없음). 시계 · 자리는 도착할 때만 바뀌므로 돌아서는 데 드는 시간은 없음
var _lord_at: Vector2 = Vector2.INF
## 돌아서서 늘거나 준 길만큼 연출 시간도 늘이거나 줄임
var _fly_scale: float = 1.0
## 지도가 한 번에 튀지 않게 남은 어긋남 (지도 좌표) · 1초에 줄어드는 빠르기
var _cam_off: Vector2 = Vector2.ZERO
const CAM_EASE: float = 12.0
var _fly_t: float = 0.0
var _fly_to: String = ""
var _fly_home: bool = false
## 포탈로 돌아가는 연출: 고리 크기 0 ~ 1 (-1 = 없음)
const PORTAL_SECONDS: float = 0.6
var _portal_t: float = -1.0
var _fly_plan: String = ""
## 이번 날기 연출 길이 (초, 0 = rules.move_anim_seconds). 자동 이동은 한 칸 0.4초 (C-174)
var _fly_secs: float = 0.0
## 자동 이동 미리보기 (C-174 ②): 목표 칸 · 길 (NightMapLogic.auto_route) · B 길을 골랐나
var _preview_to: String = ""
var _preview: Dictionary = {}
var _preview_alt: bool = false
## 자동 이동 중 (C-174 ③): 남은 칸 · 목표 · 가는 중 클릭 (다음 칸에서 멈춤)
var _auto_path: Array[String] = []
var _auto_target: String = ""
var _auto_halt: bool = false
var _hover: String = ""
## 오른쪽 클릭으로 살펴보는 자리
var _selected: String = ""
var _sun_applied: int = 0
## 확대 단계 (ZOOM_NAMES): 0 가까이 · 1 조금 멀리 · 2 둘레 · 3 전체 지도
var _zoom_step: int = 0
## 옮겨 본 곳 (C-309, 지도 좌표). _look_on이 꺼져 있으면 영주를 따라감
var _look_on: bool = false
var _look: Vector2 = Vector2(0.5, 0.5)
## 끄는 중인 마우스 버튼 (0 = 없음) · 누른 뒤 움직인 거리 (px)
var _drag_button: int = 0
var _drag_moved: float = 0.0
var _zoom_out: Button
var _zoom_in: Button
var _zoom_name: Label
var _zoom_home: Button
## 전체 지도인가 (확대 없이 한눈에)
var _full_map: bool:
	get:
		return _zoom_step == ZOOMS.size() - 1
	set(value):
		_zoom_step = ZOOMS.size() - 1 if value else 0
## 보이는 자리 (안개 밖) — _refresh 때 한 번 셈 (그릴 때마다 길을 훑지 않게)
var _vis: Dictionary = {}
## 익숙해진 땅 (C-163, 보이는 자리만): 그 길은 한 단 밝게
var _familiar: Dictionary = {}
## 서장 안개 장벽 자리 (C-146): 성 · 서 줄기 1~5칸 밖으로 나가는 길 끝 {자리: true}
var _walls: Dictionary = {}
## 보이는 자리마다 오늘 밤 갈 만한가 (NightMapLogic.reach_states, _refresh 때). 낮 지도는 비어 있음
var _reach: Dictionary = {}
## 해 뜬 뒤에 돌아오는 자리 · 못 가는 자리가 보이나 (경계와 범례를 그릴지)
var _reach_late: bool = false
var _reach_shut: bool = false
var _range: NightMapArt.RangeMask
## 이번에 새로 열린 길 {길 열쇠: [가까운 끝, 먼 끝]}: 다음 칸에 닿을 때까지 밝게. 전투를 다녀와도 남음 (그 밤 동안만)
static var _new_ways: Dictionary = {}
static var _ways_known: Dictionary = {}
static var _ways_night: int = 0
static var _ways_site: String = ""
## 새 길이 뻗어 나가는 시계 (초, 음수 = 연출 없음) · 구름이 걷히기를 기다렸다 뻗는 시간
var _ways_t: float = -1.0
const WAYS_WAIT: float = 0.45
const WAYS_SECONDS: float = 0.7
## 뛰는 고리 · 새 길 연출만 그리는 겹 (지도 전체를 다시 그리지 않게)
var _pulse_view: PulseView
var _map_view: MapView
## 길 → 종류 (한 번만 셈)
var _road_kinds: Dictionary = {}
## 보기만 (C-222 낮에 보는 지도 DayMapWindow): 갈 수 있는 이웃 표시 · 확대 글자 없이, 자리를 모두 밝게
var _view_only: bool = false
## 바닥 (배경 그림 + 어둠) · 어둠 마스크 (C-214)
var _ground: NightMapArt.Ground
var _mask: NightMapArt.Mask
## 구름이 걷히는 연출 (밤에만, 낮 지도는 null): 시계 · 새로 열리는 자리의 마스크 · 묶음마다 새 길과 핀을 그리는 겹
var _clouds: NightClouds
var _open_mask: NightMapArt.Mask
var _fresh_views: Array[FreshView] = []
## 지금 그리는 겹: -1 = 다 걷힌 곳, 0부터 = 그 묶음의 새 길과 핀
var _pass: int = -1
var _vis_known: bool = false
var _fresh_night: bool = false
## 마지막으로 _vis를 셈한 때의 영주 자리 (한 칸 도착인지, 제자리에서 드러난 것인지)
var _vis_site: String = ""
## 큰길이 처음 열리는 밤: 걸린 시간 (음수 = 연출 없음)
var _road_t: float = -1.0
## 전투로 넘어갈 때 아직 눈에 안 보인 자리와 그 밤 (돌아오면 마저 엶)
static var _kept_unseen: Array[String] = []
static var _kept_night: int = 0

## 위 가운데 알약: 시계 + 「성까지 n → 도착 시각」 (C-116)
var _pill: PanelContainer
var _clock: Label
var _home: Label
## 왼쪽 위 작은 줄: 날 · 피 · 짐 · 👁 · 사냥 연쇄 · 반격 예고 (자세한 건 툴팁: 지도 이름 · 오늘 얻은 것 · 파티)
var _info: Label
## 공포 막대 한 줄 (영지와 같은 것, 영지가 있을 때만)
var _fear: FearGauge
var _blood_label: Label
var _bag_label: Label
var _portrait: NightMapArt.Portrait
## 시계 판: 해 뜨기까지 · 시간 칸
var _until_dawn: Label
var _hour_bar: NightMapArt.HourBar
var _side_panels: VBoxContainer
var _ground_clip: Control
var _menu_button: Button
## 할 일 줄 (C-141): 오른쪽 위 ★ · 고정 ✦ · ⚠ 늘 보임, 「✦ n」 버튼 = 고정하지 않은 서브를 펼침
var _quest_button: Button
var _todo: NightTodo
## 목표 자리 (C-320, _refresh 때 다시 고름) · 뛰는 고리의 시계
var _goal_at: String = ""
## 목표까지 처음 가는 길의 첫 칸 (NightMapLogic.first_way, "" = 없음): 목표 고리는 그대로 두고 이 옆 칸을 따로 밝힘
var _goal_next: String = ""
var _goal_clock: float = 0.0
var _goal_tick: float = 0.0
const GOAL_FRAME: float = 0.08
## 아직 못 가는 곳의 그림 색 (C-320)
const FAR_TINT: Color = Color(0.62, 0.6, 0.75, 0.55)
var _journal: JournalWindow
## 핀 창: 핀을 누르거나 도착했을 때만
var _pin_panel: PanelContainer
var _pin_box: VBoxContainer
var _pin_scroll: ScrollContainer
## 핀 창이 있는데 갈 곳 목록을 편 동안 (핀 창은 접으면 돌아옴)
var _todo_over: bool = false
## 오른쪽 핀 창을 작은 단추로 접어 둔 동안 (새 창이 뜨면 다시 펴짐)
var _pin_folded: bool = false
var _pin_fold: Button
## 기록: 구석 ≡ 버튼 → 누르면 펼침. 새 줄은 아래 가운데 한 줄 알림으로 4초
var _log_button: Button
var _level_badge: LordLevel
var _log_panel: PanelContainer
var _log: RichTextLabel
var _toast: Label
var _toast_tween: Tween
## 아래 가운데: 능력 묶음 + [귀환] (늘) · 그 위 줄: 야영 · 시체 꾸미기 (있을 때만)
var _bar: HBoxContainer
var _extra: HBoxContainer
var _fake_button: Button
var _home_button: Button
## 테스트 자동 사냥 (C-177, F9 · 에디터에서만): 화면 위 한 줄 · 다음 판단까지 남은 초
var _test_label: Label
var _test_wait: float = 0.0
## 자동 사냥: 판단 간격 (초) · 귀환할 영주 HP · 귀환 시간에 더 남길 밤 (분). 임시 값 (C-004)
const TEST_STEP_SECONDS: float = 0.35
const TEST_RETURN_HP: float = 0.3
const TEST_SPARE_MINUTES: int = 30


## 지도 훑어보기 (C-267): 세바스가 말하는 자리로 지도를 옮기고 키워서 보여 줌. 켜진 동안 누르기 · 이동은 쉼
var _tour_on: bool = false
## 지금 보는 곳 (지도 좌표) · 배율, 가리키는 자리들 [{id, name}]
var _tour_at: Vector2 = Vector2.ZERO
var _tour_zoom: float = 1.0
var _tour_marks: Array = []
## 가운데에서 위로 올린 정도 (0 = 보통 때 자리, 1 = 대사 창 위)
var _tour_lift: float = 0.0
const TOUR_SECONDS: float = 0.8
## 가까이 볼 때 배율 (ZOOMS와 같은 단위, 「가까이」와 같게 — 더 작으면 가리킬 때 오히려 멀어짐) · 대사 창에 안 가리게 가리키는 자리를 위로 올리는 폭
const TOUR_CLOSE: float = ZOOMS[0]
## 할 일을 눌러 그 자리를 보여 주는 시간 (초, C-308) · 남은 시간
const PEEK_SECONDS: float = 3.0
var _peek_left: float = 0.0
const SIDE_PATH_LINE: String = "숲의 주인이 쓰러지니 옆길이 트였습니다. 아직 기운이 남으셨으면 더 사냥하시고, 다치셨으면 이만 돌아오시지요."
const TOUR_SHIFT: Vector2 = Vector2(0, -90)


func _ready() -> void:
	_run = GameStore.now.run
	if _run == null:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
		return
	var fresh: bool = GameStore.now.night_map == null
	_fresh_night = fresh
	if fresh:
		GameStore.now.night_map = _run.make_night_map()
		_kept_zoom = 0
	_zoom_step = _kept_zoom
	_night = GameStore.now.night_map
	if _night.quests.rows.is_empty() and _run.territory != null:  # 밤 중 저장을 이어 할 때: 의뢰 목록은 저장하지 않음
		_night.quests.rows = _run.territory.quest_board.night_rows(_night.rescue_pins)
	_night.gather_use = _run.gather_use  # 채집 카드의 쓰임새 (C-320)
	_run.depart()
	_night.party_ids = _run.tonight_party_ids()
	_night.party_level = _run.party_level()
	_night.party_power = _run.party_power()  # 전투에서 다치거나 레벨이 오르면 해골도 (C-265)
	_night.party_weakest = _run.party_weakest()
	_sun_applied = _night.sun_hits
	_run.set_core_hunt(_night)
	_night.message.connect(_add_log)
	_night.cart_opened.connect(_open_cart)  # 어둠의 상인 (C-099)
	_night.village_opened.connect(_open_village)  # 종족 마을 (C-112 ⑤)
	_night.battle_requested.connect(_on_battle_requested)
	_night.recruited.connect(func(unit_id: String) -> void:
		_run.rescue_log.on_rescued(unit_id)  # 영입 쪽지 전투면 아침 합류 (C-123)
		_night.party_ids = _run.tonight_party_ids()
		_night.party_level = _run.party_level()
		_night.party_power = _run.party_power()
		_night.party_weakest = _run.party_weakest()
		_run.set_core_hunt(_night))
	_night.changed.connect(_refresh)
	_night.looted.connect(_on_looted)
	GameStore.now.ambience.follow(self, func() -> String: return "" if is_instance_valid(_story_layer) else "night")
	_build_ui()
	get_viewport().size_changed.connect(_on_window_resized)
	if fresh:
		_add_log("%d일 밤 · %s. 시계는 움직이거나 행동할 때만 흐릅니다." % [_night.day, _night.map.display_name])
		if _run.night_index == 0:
			_add_log("세바스: 빛나는 곳을 누르시면 그리로 갑니다. 해 뜨기(06:00) 전에 성으로 돌아오십시오. 위의 「성까지」를 보시면 됩니다.")
		if not _night.recruit_points.is_empty():
			_add_log("어딘가에서 사람 목소리가 들린다. 누군가 붙잡혀 있다.")
	else:
		_add_log("지도로 돌아왔다.")
	_night.instant_no_ask = GameSettings.now.instant_no_ask  # 즉결 설정 (C-163)
	_apply_costs()
	_refresh()
	_play_pending_story()
	if not fresh:
		_play_oath()  # 새 이야기 (C-228): 서약 장면 → 짧은 싸움 · 큰 울음소리
		_ask_oath_slot()
	if _night.returned and _story_layer != null:  # 장면을 본 뒤 끝 (2막 요새)
		return
	if _night.returned:  # 결전이 끝나 돌아옴 (C-119)
		_end_night()
		return
	if not fresh and not _night.pin_here().is_empty():
		_show_pin()
	_show_core()
	if not _night.is_waiting_battle():  # 불러온 중단 저장은 지워졌으니 그 자리에서 다시 (C-224). 막 나선 밤도 바로: 첫 핀 전에 꺼도 같은 지도로 이어짐
		GameStore.now.save_suspend()
	# 처음 안내 (C-061): 첫 밤 지도
	GameStore.now.first("first_night_map", _nearest_pin_rect)
	if _night.flags.has(Flags.CLUE + "west_tutorial:1"):  # 첫 흔적 뒤 (C-120): 강적 아이콘 설명
		GameStore.now.first("first_strong", func() -> Rect2: return _site_rect("w_t5"))
	if not _night.west_only:  # 서장이 끝난 첫 밤 (C-139): 네 영지 마커가 다 보임 → 주인 넷 · 포탈 거점 · 문지기 · 핵심부
		_run.opening.reveal_pending = false
		_tour_realms()
		if _night.band_familiar("west", 1):  # 서장에서 송곳니를 잡아 익숙해진 서쪽 들머리 (C-163): 서장 동안엔 조용히 → 여기서 처음 한 번
			GameStore.now.first("first_familiar")
	_show_familiar(true)  # 전투 화면에서 열쇠를 넘음 (C-163)


## 전투 밖에서 전리품을 얻음 (한꺼번에 여럿이어도 소리는 한 번)
func _on_looted() -> void:
	UiSounds.cue("loot")


## 자리의 화면 칸 (처음 안내 고리)
func _site_rect(id: String) -> Rect2:
	if not is_instance_valid(self) or _night == null:
		return Rect2()
	return Rect2(get_global_transform() * _site_pos(id) - Vector2(SITE_RADIUS, SITE_RADIUS), Vector2(SITE_RADIUS, SITE_RADIUS) * 2.0)


## 지금 자리에서 가장 가까운 열린 핀 (처음 안내 고리)
func _nearest_pin_rect() -> Rect2:
	if not is_instance_valid(self) or _night == null:
		return Rect2()
	var best: String = ""
	var best_m: int = 1 << 30
	for id in _night.movable_neighbors():
		if _night.pin_at(id).is_empty():
			continue
		var m: int = _night.travel_minutes(id)
		if m < best_m:
			best_m = m
			best = id
	if best == "":
		return Rect2()
	return Rect2(get_global_transform() * _site_pos(best) - Vector2(SITE_RADIUS, SITE_RADIUS), Vector2(SITE_RADIUS, SITE_RADIUS) * 2.0)


## 핀을 처음 골랐을 때 (C-061): 위험도 해골 · 글 이벤트 · 나그네
func _first_pin(at: String) -> void:
	var pin: Dictionary = _night.pin_at(at)
	if pin.is_empty():
		return
	var spot := func() -> Rect2: return Rect2(get_global_transform() * _site_pos(at) - Vector2(SITE_RADIUS, SITE_RADIUS * 2.0), Vector2(SITE_RADIUS * 2.0, SITE_RADIUS)) if is_instance_valid(self) else Rect2()
	if _night.is_battle_pin(pin) and _night.fight.danger(pin) > 0:
		GameStore.now.first("first_danger", spot)
	match String(pin.kind):
		"event":
			GameStore.now.first("first_event_pin")
		"traveler":
			GameStore.now.first("first_traveler")




func _process(delta: float) -> void:
	if _night == null:
		return
	_pan_keys(delta)
	_place_goal_arrow()
	_tick_road(delta)
	if _ways_t >= 0.0:
		_ways_t += delta
		if _ways_t >= WAYS_WAIT + WAYS_SECONDS:
			_ways_t = -1.0
		_pulse_view.queue_redraw()
	if _core_t > 0.0:
		_core_t = maxf(_core_t - delta, 0.0)
		_redraw()
	if _cam_off != Vector2.ZERO:
		_cam_off *= exp(-CAM_EASE * delta)
		if _cam_off.length() * _span() < 0.5:
			_cam_off = Vector2.ZERO
		_redraw()
	if _fly_to == "" and _lord_at != Vector2.INF and not ConfirmBox.is_open() and not _leaving:  # 돌아섰는데 새로 떠나지 않음: 있던 자리로
		_fly_begin(_night.site, [_night.site])
	if _fly_to == "":
		if _goal_at != "" and not _night.returned:  # 목표 고리 (C-320): 천천히 뜀
			_goal_tick += delta
			if _goal_tick >= GOAL_FRAME:
				_goal_clock = fmod(_goal_clock + _goal_tick, 1.6)
				_goal_tick = 0.0
				if _pulse_view != null:
					_pulse_view.queue_redraw()
		_test_auto_tick(delta)
		return
	_fly_t = minf(_fly_t + delta / ((_fly_secs if _fly_secs > 0.0 else _night.rules.move_anim_seconds) * _fly_scale), 1.0)
	if _steps < STEPS and _fly_t > float(_steps) / STEPS:
		_steps += 1
		UiSounds.cue("step_%d" % _steps)
	_redraw()
	if _fly_t >= 1.0:
		var to: String = _fly_to
		var home: bool = _fly_home
		var plan: String = _fly_plan
		_fly_to = ""
		_fly_home = false
		_fly_plan = ""
		_fly_points.clear()
		if home:
			_night.go_home()
		elif not _auto_path.is_empty() and _auto_path[0] == to:  # 자동 이동 한 칸 (C-174 ③)
			_auto_arrived(to)
			return
		else:
			_night.move_to(to, plan)
		_after_action()


func _unhandled_input(event: InputEvent) -> void:
	if _tour_on:
		return
	var view: Viewport = get_viewport()  # 창이 열리며 화면이 바뀌면 나중에는 못 얻음
	if _night != null and not _leaving and event.is_action_pressed("debug_auto_hunt") and OS.is_debug_build():  # 테스트 자동 사냥 (C-177)
		view.set_input_as_handled()
		_toggle_test_auto()
		return
	if _night == null or _leaving or is_instance_valid(_journal):
		return
	if event.is_action_pressed("map_return"):
		_go_home()
	elif event.is_action_pressed("open_map"):
		if not _view_locked():
			_set_zoom((_zoom_step + 1) % ZOOMS.size())
	elif event.is_action_pressed("camera_zoom_in") or event.is_action_pressed("camera_zoom_out"):
		if not _view_locked():
			_set_zoom(_zoom_step + (-1 if event.is_action_pressed("camera_zoom_in") else 1))
	elif event.is_action_pressed("camera_home"):
		if not _view_locked():
			_look_home()
	elif _fly_to != "":  # 가는 중: Esc = 다음 칸에서 멈춤, 창은 도착한 뒤에
		if event.is_action_pressed("ui_cancel") and not _auto_path.is_empty():
			_auto_halt = true
	elif event.is_action_pressed("open_journal"):  # 일지 창 (C-141)
		open_journal()
	elif event.is_action_pressed("ui_cancel") and _preview_to != "":  # 미리보기 취소 (C-174)
		UiSounds.cue("cancel")
		_preview_clear()
		_show_pin()
	elif event.is_action_pressed("ui_cancel"):  # 일시정지 메뉴 (C-207)
		view.set_input_as_handled()
		open_menu()


func open_menu() -> void:
	if _night == null or _leaving or _fly_to != "":
		return
	PauseMenu.open("night", "제 %d일차 밤 · %s" % [_night.day, _night.clock_text()], {"on_change": _refresh})


# ── 테스트 자동 사냥 (C-177, F9 · 에디터에서만) ──────────

func _toggle_test_auto() -> void:
	GameStore.now.set_test_auto(not GameStore.now.test_auto)
	_test_wait = 0.0
	_add_log("🧪 자동 사냥 켬" if GameStore.now.test_auto else "🧪 자동 사냥 끔")
	_refresh()


## 켜져 있으면 손이 비었을 때마다 한 번: 창 넘기기 → 귀환할지 → 가장 가까운 보통 전투 핀으로.
## 규칙 (시간 · 의심 · 피로 · 저장)은 손으로 할 때와 같은 길 (_act · _fly · _auto_start · _go_home_now)
func _test_auto_tick(delta: float) -> void:
	if not GameStore.now.test_auto or _leaving or _night.returned or not _auto_path.is_empty():
		return
	_test_wait -= delta
	if _test_wait > 0.0:
		return
	_test_wait = TEST_STEP_SECONDS
	var story: Node = find_child("NightStory", true, false)
	if story is StoryScene:  # 글 장면은 넘김
		(story as StoryScene).skip()
		return
	if story is CampCutscene:
		(story as CampCutscene).skip()
		return
	if ConfirmBox.is_open():
		ConfirmBox.close_any()
		return
	if is_instance_valid(_journal) or is_instance_valid(_cart_screen) or is_instance_valid(_village_screen) or is_instance_valid(_portal_map) or _night.is_waiting_battle():
		return
	if _instant_open:  # 즉결 결과 창: [확인] (지면 끔)
		var ok: Button = _pin_box.find_child("InstantOk", true, false) as Button
		if ok != null:
			ok.pressed.emit()
		else:
			GameStore.now.set_test_auto(false)
			_refresh()
		return
	if _night.instant_asking():  # [싸운다] / [즉결] → 싸운다
		_act("fight")
		return
	if String(_night.pin_here().get("kind", "")) == "event" or _night.choice_asking():  # 글 이벤트: 첫 선택지
		for option: Dictionary in _night.site_work.pin_options():
			if bool(option.enabled):
				_act(String(option.id))
				return
	var stop: String = ""
	var home: int = _night.home_minutes()
	if _run.lord_hp_ratio() < TEST_RETURN_HP:
		stop = "영주 HP %d%% 아래" % roundi(TEST_RETURN_HP * 100.0)
	elif home < 0 or _night.night_length - _night.minutes < home + TEST_SPARE_MINUTES:
		stop = "남은 밤이 귀환 + %d분보다 적음" % TEST_SPARE_MINUTES
	else:
		var target: Dictionary = _test_target()
		if target.is_empty():
			stop = "갈 전투 핀이 없음"
		elif (target.found as Dictionary).is_empty():
			_fly(String(target.site))
			return
		else:
			_preview_set(String(target.site), target.found)
			_auto_start(true)
			return
	_add_log("🧪 자동 사냥 끝 — %s → 귀환" % stop)
	GameStore.now.set_test_auto(false)
	_refresh()
	_go_home_now()


## 아직 안 싸운 보통 전투 핀 중 가장 가까운 곳 (이동 칸 수 → 시간): {site, found ({} = 옆 칸)}. 강한 몹 · 결전 · 나그네 · 글 이벤트는 뺌
func _test_target() -> Dictionary:
	var best: Dictionary = {}
	var best_cost: Array = []
	for id: String in _night.pins:
		if not _night.pins[id] is Dictionary or id == _night.site:
			continue
		var pin: Dictionary = _night.pin_at(id)
		if pin.is_empty() or String(pin.kind) in ["boss", "core"] or not _night.fights_on_arrival(pin):
			continue
		var found: Dictionary = {}
		var cost: Array = []
		if _night.can_move(id):
			cost = [1, _night.travel_minutes(id)]
		else:
			found = _night.auto_route(id)
			if int(found.minutes) < 0 or bool(found.late):
				continue
			cost = [(found.path as Array).size() - 1, int(found.minutes)]
		if best_cost.is_empty() or cost[0] < best_cost[0] or (cost[0] == best_cost[0] and cost[1] < best_cost[1]):
			best_cost = cost
			best = {"site": id, "found": found}
	return best


## 일지 창 (C-141): J. 이 밤의 깃발을 같이 읽음 (흔적 · 처치는 새벽에 반영되기 전이라도 보이게). 글 장면 · 확인 창 중엔 안 열림
func open_journal(start: String = "") -> void:
	if _run == null or _run.quests == null or is_instance_valid(_journal) or ConfirmBox.is_open() or find_child("NightStory", true, false) != null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 35
	add_child(layer)
	_journal = JournalWindow.new()
	_journal.setup(_run, _night.flags, start)
	_journal.changed.connect(_refresh)
	_journal.closed.connect(func() -> void:
		layer.queue_free()
		_journal = null
		_refresh())
	layer.add_child(_journal)


func _gui_input(event: InputEvent) -> void:
	if _peek_left > 0.0 and event is InputEventMouseButton and (event as InputEventMouseButton).pressed:  # 보여 주던 자리에서 돌아옴 (C-308)
		_peek_left = 0.0
		accept_event()
		return
	if _night == null or _leaving or _tour_on:
		_drag_button = MOUSE_BUTTON_NONE
		return
	if event is InputEventMouseMotion:
		if _drag_button == MOUSE_BUTTON_LEFT and not (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:  # 뗀 것을 다른 창이 가져감
			_drag_button = MOUSE_BUTTON_NONE
		if _drag_button != MOUSE_BUTTON_NONE:  # 어느 단추로든 끌기 = 옮겨 보기 (C-309)
			_drag_moved += (event as InputEventMouseMotion).relative.length()
			if _drag_moved > DRAG_PIXELS and not _view_locked():
				_look_by(-(event as InputEventMouseMotion).relative)
				return
		var at: String = _site_at((event as InputEventMouseMotion).position)
		if at != "" and not _night.site_visible(at):
			at = ""
		if at != _hover:
			_hover = at
			if at != "" and _night.can_move(at):
				_first_pin(at)
			_redraw()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:  # 휠 = 확대 · 축소 (마우스 아래 점이 그 자리에 남게). 자동 이동을 멈추게 하지 않음
			if click.pressed and not _view_locked():
				_set_zoom(_zoom_step + (-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1), click.position if _fly_to == "" else Vector2.INF)  # 가는 중엔 영주를 따라가는 채로
			return
		if click.pressed:
			_close_instant()
		var drag_key: bool = click.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
		if click.pressed and _fly_to != "" and click.button_index == MOUSE_BUTTON_LEFT:  # 가는 중 클릭 = 바로 그쪽으로
			_redirect(_site_at(click.position))
			return
		if click.pressed:  # 끌기일 수도 있으니 떼는 순간에 정함
			if drag_key or click.button_index == MOUSE_BUTTON_LEFT:
				_drag_button = click.button_index
				_drag_moved = 0.0
			return
		if _drag_button != click.button_index:
			return
		_drag_button = MOUSE_BUTTON_NONE
		if _drag_moved > DRAG_PIXELS or (drag_key and not event.is_action_released("map_pin_info")):
			return
		var at: String = _site_at(click.position)
		if at == "" or not (_night.site_visible(at) or _night.site_marked(at)):
			if not drag_key and _selected == "" and _preview_to == "" and _fly_to == "" and not _pin_panel.visible:
				_add_log("구름에 가린 땅입니다. 가까운 자리까지 가면 걷힙니다" if _hidden_near(click.position) else "길 위의 자리를 누르면 그리로 갑니다")
			if (_selected != "" or _preview_to != "") and _fly_to == "":  # 빈 곳을 누르면 살펴보던 창 · 미리보기를 닫음 (C-116 · C-174)
				_selected = ""
				_preview_clear()
				_show_pin()
				_redraw()
			elif at == "" and event.is_action_released("move_click") and _past_ring(click.position):
				_add_log(_night.press_ring(_ring_site(click.position)))
			return
		if drag_key:  # 핀 정보: 안 움직이고 뗀 오른쪽 클릭
			_select(at)
		elif event.is_action_released("move_click"):
			_click_site(at)


## 누른 곳에서 가장 가까운 자리가 아직 구름 속인가 (못 가는 까닭을 말해 주려고)
func _hidden_near(pos: Vector2) -> bool:
	var best: float = 90.0
	var hidden: bool = false
	for s: Dictionary in _night.map.sites:
		var gap: float = _site_pos(String(s.id)).distance_to(pos)
		if gap < best:
			best = gap
			hidden = not _night.site_visible(String(s.id))
	return hidden


## 화면을 덮는 장면이 떠 있나 (C-327): 글 장면 · 서약 · 울음소리 · 장 제목 · 마을 · 마차 상점. 그동안 뒤 지도가 안 움직임
func _scene_up() -> bool:
	for node: Variant in [_story_layer, _main_banner, _village_screen, _cart_screen, _gate]:
		if is_instance_valid(node):
			return true
	return false


# ── 확대 · 옮겨 보기 (C-309) ──────────────────────────

## 휠 · 끌기 · WASD · M · 버튼을 안 받는 때: 세바스가 자리를 가리키는 중 · 일지 창 · 확인 창
func _view_locked() -> bool:
	return _night == null or _leaving or _tour_on or _scene_up() or is_instance_valid(_journal) or is_instance_valid(_portal_map) or ConfirmBox.is_open()


## 확대 단계를 바꿈. anchor (화면 좌표) 아래의 지도 점이 그 자리에 남게 (없으면 화면 가운데). 전체 지도는 늘 한가운데
func _set_zoom(step: int, anchor: Vector2 = Vector2.INF) -> void:
	step = clampi(step, 0, ZOOMS.size() - 1)
	if step == _zoom_step:
		return
	var center: Vector2 = map_rect.get_center()
	var centered: bool = anchor == Vector2.INF
	if centered:
		anchor = center
	var point: Vector2 = (anchor - _origin()) / _span()  # 마우스 아래의 지도 점
	var from_full: bool = _full_map
	_zoom_step = step
	_full_pan = false
	if step <= ZOOM_MEDAL_LAST and not _view_only:
		_kept_zoom = step
	if not _full_map and not (centered and not _look_on) and not (from_full and centered):
		_look = _clamped(point - (anchor - center) / _span())
		_look_on = true
	elif _look_on:
		_look = _clamped(_look)
	_hover = ""
	_zoom_changed()


## 단계가 바뀐 뒤: 버튼 글 · 다시 그림 (미리보기는 그대로)
func _zoom_changed() -> void:
	_sync_zoom_ui()
	_redraw()


## 「전체」에서 끌어 옮겨 봄 (단계를 바꾸거나 [내 자리]면 다시 한가운데)
var _full_pan: bool = false
## 손으로 옮겨 볼 때 지도 끝을 더 지나갈 수 있는 길이 (px): 끝 칸을 왼쪽 위 상자 · 오른쪽 판 · 아래 단추 밑에서 꺼내려고
const EDGE_NEAR: Vector2 = Vector2(250, 100)
const EDGE_FAR: Vector2 = Vector2(350, 130)


## 손으로 옮겨 볼 때의 끝: 땅 끝에서 EDGE만큼 더. 낮 지도 창은 땅 끝까지만
func _clamped(at: Vector2) -> Vector2:
	if _view_only:
		return _strict(at)
	var half: Vector2 = map_rect.size / 2.0 / _span()
	var land: Rect2 = _land()
	var mid: Vector2 = land.get_center()
	return at.clamp((land.position + half).min(mid) - EDGE_NEAR / _span(), (land.end - half).max(mid) + EDGE_FAR / _span())


## 저절로 따라갈 때: 지도 끝에서 멈춤
func _strict(at: Vector2) -> Vector2:
	var half: Vector2 = map_rect.size / 2.0 / _span()
	var land: Rect2 = _land()
	var mid: Vector2 = land.get_center()
	return Vector2(clampf(at.x, land.position.x + half.x, land.end.x - half.x) if half.x < land.size.x / 2.0 else mid.x,
		clampf(at.y, land.position.y + half.y, land.end.y - half.y) if half.y < land.size.y / 2.0 else mid.y)


## 지도에서 보여 주는 땅 (0~1): 밤의 땅 전체. 1막에는 성 둘레 원, 동쪽 큰길이 열리면 그 끝까지
func _land() -> Rect2:
	if not _night.ringed:
		return Rect2(0, 0, 1, 1)
	var r: float = _ring_radius() + LAMP_MARGIN
	var land := Rect2(_castle_at() - Vector2(r, r), Vector2(r, r) * 2.0)
	for id: String in _open_road():
		land = land.merge(Rect2((_night.map.site(id).pos as Vector2) - Vector2.ONE * RING_MARGIN * 2.0, Vector2.ONE * RING_MARGIN * 4.0))
	return land


## 1막 원의 반지름 (지도 0~1)
func _ring_radius() -> float:
	if _rings.is_empty():
		_rings = _night.map.band_rings()
	return _rings[0]


## 원 바깥으로 열린 칸들 (동쪽 큰길 · 2막에 열린 땅). 열린 끝이 바뀔 때만 다시 셈 (그릴 때마다 묻는 값)
var _road_cache: Array[String] = []
var _road_cache_end: String = "-"


func _open_road() -> Array[String]:
	var end: String = _night.open_mark() if _night.ringed else ""
	if end == _road_cache_end:
		return _road_cache
	_road_cache_end = end
	_road_cache = []
	var out: Array[String] = _road_cache
	if end == "":
		return out
	for s in _night.map.sites:
		if _night.band_of(String(s.id)) > 1 and _night.site_open(String(s.id)):
			out.append(String(s.id))
	return out


## 화면의 그 점이 아직 막힌 원 바깥인가
func _past_ring(pos: Vector2) -> bool:
	if not _night.ringed or _night.west_only:
		return false
	var p: Vector2 = (pos - _origin()) / _span()
	return p.distance_to(_castle_at()) > _ring_radius() and not _open_road().any(func(id: String) -> bool: return p.distance_to(_map_pos(id)) < NightMapArt.LIGHT_RADIUS / NightMapArt.ART_SIZE)


## 누른 원 바깥 점이 어느 자리 곁인가 (어느 땅 · 큰길 옆길인지 말할 때): 가장 가까운 막힌 자리
func _ring_site(pos: Vector2) -> String:
	var p: Vector2 = (pos - _origin()) / _span()
	var best: String = ""
	var best_d: float = INF
	for s in _night.map.sites:
		var id: String = String(s.id)
		var d: float = p.distance_squared_to(s.pos as Vector2)
		if d < best_d and _night.band_of(id) > 1 and _night.site_realm(id) != "" and not _night.ring_open(id):
			best = id
			best_d = d
	return best


## 안개 너머 불빛: 땅마다 하나, 원 바로 바깥 줄기 쪽. 큰길이 열리면 남작의 등은 성안으로 물러남. 서장 동안은 없음
func _lamps() -> Array[Array]:
	var out: Array[Array] = []
	if not _night.ringed or _night.west_only:
		return out
	for realm: String in NightMapArt.LAMP_COLORS:
		var next: Dictionary = _night.map.site("%s_t%d" % [realm.left(1), NightMapLogic.RING_END_K + 1])
		if next.is_empty():
			continue
		var at: Vector2 = _castle_at() + ((next.pos as Vector2) - _castle_at()).normalized() * (_ring_radius() + LAMP_OUT)
		if realm == "east" and NightMapLogic.east_road_end(_night.flags) > 0:
			at = _night.map.site("e_t23").pos
		if Act2Plan.lamp_of(_night.flags, realm) == Act2Plan.STOLEN:  # 2막: 훔쳐 온 등
			continue
		if Act2Plan.road_of(_night.flags, realm) != "":
			at = _night.map.site(String(Act2Plan.land(realm).lamp_site)).pos
		out.append([at, NightMapArt.LAMP_COLORS[realm]])
	return out


## 확대 단계의 배율
func _zoom_of(step: int) -> float:
	return RING_AROUND if _night.ringed and step == ZOOM_AROUND else ZOOMS[step]


## 확대 단계마다 다른 그림 크기 (1막 원에서는 「전체」도 「둘레」만큼 가까워서 그 크기로)
func _by_zoom(table: Array[float]) -> float:
	return table[ZOOM_AROUND if _full_map and _night.ringed else _zoom_step]


## 화면을 px만큼 옮겨 봄 (끌기 · WASD). 영주가 걷는 것은 아님
func _look_by(px: Vector2) -> void:
	if px == Vector2.ZERO or (_full_map and _view_only):
		return
	_look = _clamped(_clamped(_cam_at()) + px / _span())
	_look_on = true
	_full_pan = _full_map
	_hover = ""
	_sync_zoom_ui()
	_redraw()


## 다시 영주에게 (Home · [내 자리] · 이동이나 귀환을 시작할 때)
func _look_home() -> void:
	if not _look_on:
		return
	var from: Vector2 = _clamped(_cam_at())
	_look_on = false
	_full_pan = false
	_cam_off = Vector2.ZERO
	_cam_off = from - _clamped(_cam_at())  # 튀지 않고 미끄러지듯
	_sync_zoom_ui()
	_redraw()


## WASD · 화살표를 누르고 있는 동안 옮겨 봄 (영지 지도와 같은 액션 · 빠르기)
func _pan_keys(delta: float) -> void:
	if _view_locked():
		return
	var dir: Vector2 = Input.get_vector("camera_left", "camera_right", "camera_up", "camera_down")
	if dir != Vector2.ZERO:
		_look_by(dir * PAN_SPEED * delta)


## [-] [+] · 단계 이름 · [내 자리] (낮 지도 창엔 없음)
func _sync_zoom_ui() -> void:
	if _zoom_name == null:
		return
	_zoom_name.text = ZOOM_NAMES[_zoom_step]
	_zoom_in.disabled = _zoom_step == 0
	_zoom_out.disabled = _zoom_step == ZOOMS.size() - 1
	_zoom_home.visible = _look_on and (_full_pan or not _full_map)


## 싸우지 않고 이긴 결과 창을 닫음 (C-306): [확인]을 안 눌러도 지도를 누르거나 귀환하면 저절로. 진 결과 창은 그대로
func _close_instant() -> void:
	if not _instant_open or _leaving:
		return
	var ok: Button = _pin_box.find_child("InstantOk", true, false) as Button
	if ok != null:
		ok.pressed.emit()


# ── 행동 ──────────────────────────────────────────────

## 자리 클릭 (C-085 · C-174): 성이면 귀환 확인 창 (C-307), 지금 자리면 핀 창, 갈 수 있는 이웃이면 바로 한 칸 이동,
## 먼 칸이면 길을 따라 바로 자동 이동 (길 · 시간은 마우스를 올리면 보임, 다른 길 고르기는 오른쪽 클릭). 길이 없으면 못 가는 이유
func _click_site(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or _instant_open:
		return
	if at == _night.castle():  # 성을 누르면 포탈 지도 (성에 서 있고 건너갈 마을이 있으면) 아니면 귀환 확인 창 (C-307). 성을 지나 다른 쪽으로 갈 때는 그 자리를 바로 누름
		_selected = ""
		_preview_clear()
		if _night.site_work.can_portal_hop() and _night.site == at and not _night.instant_asking() and not _night.choice_asking():
			_close_instant()
			_open_portal_map()
		else:
			_go_home(true)
		return
	if at == _night.site:
		_selected = ""
		_preview_clear()
		_show_pin()
		return
	if _night.can_move(at):
		_preview_clear()
		_ask_late(at, _ask_danger.bind(at, _fly.bind(at)))
		return
	if _night.instant_asking() or _night.choice_asking():  # 눈앞의 일부터: 핀 창은 그대로 두고 이유만
		_preview_clear()
		_add_log(_night.move_block_reason(at))
		_show_pin()
		return
	var found: Dictionary = _night.auto_route(at)
	if int(found.minutes) >= 0:
		_go_far(at, found)
		return
	_preview_clear()
	if not _night.ring_open(at):  # 원 바깥에 보이는 것 (남작군 깃발)
		_add_log(_night.press_ring(at))
	else:
		_add_log("%s: %s" % [String(_night.map.site(at).name), auto_block_text(at)])
	_select(at)


## 먼 칸으로 바로 출발. 해 뜬 뒤에 돌아오게 되면 하룻밤에 한 번 묻고, [아니오]면 길 미리보기만 남음
func _go_far(at: String, found: Dictionary) -> void:
	_preview_set(at, found)
	_ask_late(at, _auto_start, int(found.minutes), int(found.back))


## 가는 중에 다른 곳을 누름: 시계는 도착할 때만 흐르므로 그 자리에서 바로 돌아섬. 빈 곳 = 다음 칸에서 멈춤, 못 가는 곳 = 이유만 알리고 가던 길 그대로
func _redirect(at: String) -> void:
	if _fly_home or _fly_to == "":
		return
	var goal: String = _auto_target if not _auto_path.is_empty() else _fly_to
	if at == goal:
		_auto_halt = false
		return
	if at == "" or not (_night.site_visible(at) or _night.site_marked(at)):
		_auto_halt = not _auto_path.is_empty()
		return
	if at != _night.site and at != _night.castle() and not _night.can_move(at) and int(_night.auto_route(at).minutes) < 0:
		_add_log("%s: %s" % [String(_night.map.site(at).name), auto_block_text(at)])
		return
	_lord_at = _along(_fly_points, _fly_t)
	_fly_to = ""
	_fly_plan = ""
	_fly_secs = 0.0
	_fly_points.clear()
	_auto_path.clear()
	_auto_target = ""
	_auto_halt = false
	_to_portal = false
	_click_site(at)


## 한 번 움직이는 동안의 발소리 (멀어도 세 걸음만) · 지금까지 낸 걸음
const STEPS: int = 3
var _steps: int = 0


## 연출 시작: 지금 자리 → stops 차례로. 돌아서는 중이면 떠 있는 곳에서부터 (같은 길 위면 그대로 이어서, 아니면 있던 자리를 지나)
func _fly_begin(to: String, stops: Array) -> void:
	_night.hands_on = _plays_on()
	_gate_left = false
	_core_line = ""
	_fly_points = PackedVector2Array([_map_pos(_night.site)])
	_fly_bends = PackedVector2Array()
	var prev: String = _night.site
	for id: String in stops:
		_fly_points.append(_map_pos(id))
		_fly_bends.append(_bend(prev, id))
		prev = id
	_fly_scale = 1.0
	if _lord_at != Vector2.INF:
		var whole: float = _length(_fly_points)
		if Geometry2D.get_closest_point_to_segment(_lord_at, _fly_points[0], _fly_points[1]).distance_to(_lord_at) < 0.0005:
			_fly_points[0] = _lord_at
			_fly_bends[0] = Vector2.ZERO
		else:
			_fly_points.insert(0, _lord_at)
			_fly_bends.insert(0, Vector2.ZERO)
		_fly_scale = clampf(_length(_fly_points) / whole, 0.1, 2.0) if whole > 0.0 else 0.4
		_lord_at = Vector2.INF
	_fly_t = 0.0
	_steps = 0
	_fly_to = to
	_sync_todo()


static func _length(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	return total


## 먼 칸으로 못 가는 이유 (자동 이동 길이 없을 때)
func auto_block_text(at: String) -> String:
	var reason: String = _night.move_block_reason(at)
	if reason == "" or reason.begins_with("먼 자리"):
		var first: String = _night.first_way_text(at)  # 안개 때문이면 먼저 누를 옆 칸을 알림
		return first if first != "" else "가 본 자리로 이어진 길이 없다 (안개 · 문지기 · 숨은 길)"
	return reason


# ── 자동 이동 (C-174) ─────────────────────────────────

## 미리보기 켜기: 노란 길 + 오른쪽 창 「○○까지 n칸 · 시간 → 도착 · 돌아오기」 + [출발] (+ A · B 길)
func _preview_set(at: String, found: Dictionary) -> void:
	_preview_to = at
	_preview = found
	_preview_alt = false
	_selected = ""
	_show_preview()
	_redraw()


func _preview_clear() -> void:
	if _preview_to == "":
		return
	_preview_to = ""
	_preview = {}
	_preview_alt = false
	_redraw()


## 지금 고른 길 (A = 1등 · B = 다른 길)
func _preview_route() -> Dictionary:
	if _preview_alt and not (_preview.get("alt", {}) as Dictionary).is_empty():
		return _preview.alt
	return _preview


func _show_preview() -> void:
	_clear_pin_box()
	_pin_panel.visible = true
	var pick: Dictionary = _preview_route()
	var steps: int = (pick.path as Array).size() - 1
	var head := Label.new()
	head.name = "AutoInfo"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.text = "%s까지 %d칸 · %s → %s 도착 · 돌아오기 %s" % [String(_night.map.site(_preview_to).name), steps, NightMapLogic.duration_text(int(pick.minutes)), _night.clock_text(_night.minutes + int(pick.minutes)), NightMapLogic.duration_text(int(pick.back)) if int(pick.back) >= 0 else "못 함"]
	if not (pick.stops as Array).is_empty():
		head.text += "\n⚠ 멈출 곳 %d (싸울 무리 앞)" % (pick.stops as Array).size()
	if not (pick.passes as Array).is_empty():
		head.text += "\n지나치는 보물 %d (열지 않음)" % (pick.passes as Array).size()
	_pin_box.add_child(head)
	var alt: Dictionary = _preview.get("alt", {})
	if not alt.is_empty():
		var tabs := HBoxContainer.new()
		for b: bool in [false, true]:
			var r: Dictionary = alt if b else _preview
			var tab := Button.new()
			tab.name = "AutoRouteB" if b else "AutoRouteA"
			tab.focus_mode = Control.FOCUS_NONE
			tab.toggle_mode = true
			tab.button_pressed = _preview_alt == b
			tab.text = "%s 길 · %d칸 · ⚔%d" % ["B" if b else "A", (r.path as Array).size() - 1, (r.stops as Array).size()]
			tab.pressed.connect(func() -> void:
				_preview_alt = b
				_show_preview()
				_redraw())
			tabs.add_child(tab)
		_pin_box.add_child(tabs)
	var go := Button.new()
	go.name = "AutoGo"
	go.focus_mode = Control.FOCUS_NONE
	if bool(pick.late) and int(pick.back) >= 0:  # 해 뜬 뒤에 돌아옴 (C-306): 막지 않고 벌만 알림
		head.text += "\n🌅 해 뜬 뒤에 돌아옵니다\n" + _night.late_note(_night.minutes + int(pick.minutes) + int(pick.back))
		head.add_theme_color_override("font_color", Color(1.0, 0.72, 0.6))
	go.text = "%s (%d칸 · %s 도착)" % ["그래도 출발" if bool(pick.late) else "출발", steps, _night.clock_text(_night.minutes + int(pick.minutes))]
	go.pressed.connect(_auto_start)
	_pin_box.add_child(go)


## 미리보기한 길로 자동 이동 시작: 한 칸 0.4초 (칸이 많으면 줄여 전체 3초 안)
func _auto_start(sure: bool = false) -> void:
	if _preview_to == "" or _fly_to != "":
		return
	var pick: Dictionary = _preview_route()
	if (pick.path as Array).size() < 2 or _ask_link(_auto_start.bind(sure)):
		return
	if not sure and _warns_at(_preview_to):  # 끝 칸이 위험한 무리 (C-266): 가운데 칸은 싸우기 전에 멈춤
		_ask_danger(_preview_to, _auto_start.bind(true))
		return
	_auto_target = _preview_to
	_auto_path.assign((pick.path as Array).slice(1))
	_auto_halt = false
	_preview_clear()
	_clear_pin_box()
	_selected = ""
	_look_home()
	_auto_next()


## 다음 칸으로 (그 칸 앞에서 멈출 이유가 있으면 멈춤)
func _auto_next() -> void:
	if _auto_path.is_empty():
		_auto_end("")
		return
	var next: String = _auto_path[0]
	var last: bool = _auto_path.size() == 1
	var reason: String = _night.auto_stop_before(next, last)
	if reason == "" and _auto_halt:
		reason = "멈췄다"
	if reason != "":
		_auto_end(reason)
		return
	var r: NightMapLogic = _night
	_fly_begin(next, [next])
	_fly_plan = "auto" if last else "pass"
	_fly_secs = minf(r.rules.auto_step_seconds, r.rules.auto_total_max_seconds / maxf(float(_auto_path.size()), 1.0)) if _fly_secs <= 0.0 else _fly_secs


## 한 칸 도착 (연출 끝): 칸의 일 처리 → 멈출 이유 · 계속
func _auto_arrived(to: String) -> void:
	_auto_path.remove_at(0)
	var reason: String = _night.auto_step(to, _auto_path.is_empty())
	_apply_costs()
	if reason != "" or _auto_path.is_empty() or _leaving:
		_auto_end(reason)
		return
	_auto_next()  # 화면은 도착할 때 (NightMapLogic.changed) 이미 다시 그림


## 성의 포탈로 걸어가는 중: 성에 닿으면 포탈 지도가 저절로 뜸. 가다가 멈추거나 돌아서면 끝
var _to_portal: bool = false


## 「성의 포탈로 가기 (3칸 · 21:30 도착) ›」: 성 밖에서 성을 눌렀을 때 귀환 창 아래 한 줄. 포탈을 못 쓰거나 · 길이 없거나 · 이은 마을에 서 있으면 null
func _portal_walk_button() -> Button:
	if not _night.portal_on or _night.site == _night.castle() or _night.base_open(_night.site) or _night.site_work.portal_hop_targets().is_empty():
		return null
	var found: Dictionary = _night.auto_route(_night.castle())
	if int(found.minutes) < 0:
		return null
	var go := Button.new()
	go.name = "WalkToPortal"
	go.focus_mode = Control.FOCUS_NONE
	go.text = "성의 포탈로 가기 (%d칸 · %s 도착) ›" % [(found.path as Array).size() - 1, _night.clock_text(_night.minutes + int(found.minutes))]
	go.pressed.connect(func() -> void:
		ConfirmBox.close_any()
		_preview_set(_night.castle(), found)
		_ask_late(_night.castle(), _portal_walk, int(found.minutes), int(found.back)))
	return go


func _portal_walk() -> void:
	_to_portal = true
	_auto_start()


## 자동 이동 끝 (도착 · 멈춤). 남은 길이 있으면 기록 줄 + [계속 가기]
func _auto_end(reason: String) -> void:
	var at_portal: bool = _to_portal and reason == "" and _auto_path.is_empty() and _night.site == _night.castle()
	_to_portal = false
	var left: bool = not _auto_path.is_empty()
	var front: String = _auto_path[0] if left and _night.auto_stop_site(_auto_path[0]) else ""  # 싸울 무리 앞에서 멈춤
	_auto_path.clear()
	_fly_secs = 0.0
	_auto_halt = false
	if reason != "" and left and not reason in ["전투", "돌아왔다", "멈춤"]:
		_add_log(reason)
	_after_action()
	if left and not _leaving and not _night.returned and not _night.is_waiting_battle() and _auto_target != "" and _auto_target != _night.site:
		var more := Button.new()
		more.name = "AutoContinue"
		more.focus_mode = Control.FOCUS_NONE
		more.text = "계속 가기 → %s" % String(_night.map.site(_auto_target).name) if front == "" else "맞서 싸운다 → %s" % String(_night.map.site(front).name)
		var target: String = _auto_target if front == "" else front
		more.pressed.connect(func() -> void: _auto_continue(target))
		_pin_panel.visible = true
		_pin_box.add_child(more)
	else:
		_auto_target = ""
	if at_portal and _night.site_work.can_portal_hop() and not _leaving:
		_open_portal_map()


## [계속 가기]: 남은 길을 그 자리에서 다시 계산
func _auto_continue(target: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle():
		return
	if _night.can_move(target):
		_auto_target = ""
		_ask_danger(target, _fly.bind(target))
		return
	var found: Dictionary = _night.auto_route(target)
	if int(found.minutes) < 0:
		_add_log("%s: %s" % [String(_night.map.site(target).name), auto_block_text(target)])
		return
	_preview_set(target, found)
	_auto_start()


## 해 뜬 뒤에 돌아오게 되는 자리 (C-306): 하룻밤에 한 번만 벌을 알리고 물음. 그 뒤로는 그대로 감
var _late_ok: bool = false


func _ask_late(at: String, then: Callable, go: int = -1, back: int = -1) -> void:
	var home_at: int = _night.late_home_at(at, go, back)
	if home_at < 0 or _late_ok or GameStore.now.test_auto:
		then.call()
		return
	ConfirmBox.ask("해 뜨기 전에 못 돌아옵니다. 그래도 가시겠습니까?", [_night.late_note(home_at), "늦을수록 더 잃습니다 (가장 많이 −%d%%)" % roundi(_night.rules.dawn_loss_max * 100)], func() -> void:
		_late_ok = true
		then.call(), _ask_home_now)
	_ring_home()


## 늦는 곳을 그만둠: 그럼 지금 돌아갈지. 창이 닫힌 다음 프레임에 (다른 창이 밀어낸 것이면 묻지 않음)
func _ask_home_now() -> void:
	await get_tree().process_frame
	if not is_inside_tree() or ConfirmBox.is_open() or _leaving or _fly_to != "" or _night.returned or _night.is_waiting_battle() or _instant_open:
		return
	_preview_clear()
	var notes: Array[String] = ["성에 %s 도착 · 남은 밤은 빨리 감습니다" % _night.clock_text(_night.minutes + _night.home_minutes())]
	ConfirmBox.ask("그럼 지금 성으로 돌아가시겠습니까?", notes, _go_home_now)
	_ring_home()


## 돌아갈 단추에 뛰는 고리 (확인 창이 떠 있는 동안)
func _ring_home() -> void:
	if is_instance_valid(_home_button) and _home_button.is_visible_in_tree():
		NightHomeRing.over(self, func() -> Rect2: return _home_button.get_global_rect() if is_instance_valid(_home_button) else Rect2())


## 살펴보기 (오른쪽 클릭): 오른쪽 창에 그 자리 정보와 「여기로 이동 (n분)」
func _select(at: String) -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or _instant_open:
		return
	_selected = at
	_first_pin(at)
	_clear_pin_box()
	_pin_panel.visible = true
	var head := Label.new()
	head.text = _night.pin_tooltip(at)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin_box.add_child(head)
	if at == _night.site:
		return
	var go := Button.new()
	go.name = "MoveHere"
	go.focus_mode = Control.FOCUS_NONE
	var m: int = _night.step_minutes(at) if _night.step_minutes(at) >= 0 else _night.two_step_minutes(at)  # 마차 두 칸 (C-112 ③)
	var far: Dictionary = {} if _night.can_move(at) else _night.auto_route(at)  # 먼 칸 = 자동 이동 (C-174)
	if _night.can_move(at):
		go.text = "여기로 이동 (%s → %s 도착)" % [NightMapLogic.duration_text(m), _night.clock_text(_night.minutes + m)]
		go.pressed.connect(_ask_late.bind(at, _ask_danger.bind(at, _fly.bind(at))))
	elif int(far.get("minutes", -1)) >= 0:
		go.text = ("그래도 출발 (" if bool(far.late) else "출발 (") + "%d칸 · %s 도착)" % [(far.path as Array).size() - 1, _night.clock_text(_night.minutes + int(far.minutes))]
		go.pressed.connect(func() -> void:
			_preview_set(at, far)
			_auto_start())
		if not (far.alt as Dictionary).is_empty():  # 칸이 안 겹치는 다른 길 (A · B 탭)
			var ways := Button.new()
			ways.name = "OtherWays"
			ways.focus_mode = Control.FOCUS_NONE
			ways.text = "다른 길 보기"
			ways.pressed.connect(_preview_set.bind(at, far))
			_pin_box.add_child(ways)
	else:
		go.text = "갈 수 없음 (%s)" % auto_block_text(at)
		go.disabled = true
	_pin_box.add_child(go)
	_redraw()


## 가면 바로 위험한 무리와 싸우는 자리인가 (C-266)
func _warns_at(at: String) -> bool:
	var pin: Dictionary = _night.pin_at(at)
	return _night.fights_on_arrival(pin) and _night.warns(pin)


## 위험한 무리면 가기 전 확인 창 → [그래도 간다]일 때만 go. 아니면 바로 go
func _ask_danger(at: String, go: Callable) -> void:
	if ConfirmBox.is_open():
		return
	if not _warns_at(at):
		go.call()
		return
	_ask_fight(_night.pin_at(at), "그래도 간다", go)


func _ask_fight(pin: Dictionary, yes: String, go: Callable) -> void:
	ConfirmBox.ask("위험한 싸움입니다. 정말 싸우시겠습니까?", ["%s — 지금 우리 힘으로는 질 가능성이 더 큽니다" % String(pin.get("title", NightMapLogic.KIND_NAMES.get(pin.kind, "무리"))), "동료를 회복하거나 레벨을 올린 뒤 오는 편이 좋습니다"],
		go, Callable(), {"yes_text": yes, "no_text": "그만둔다"})


## 핀 창의 버튼: 위험한 무리와 싸우는 버튼이면 먼저 물음 (C-266)
func _press_option(option: String) -> void:
	var pin: Dictionary = _night.pin_here()
	if option == "fight" and _night.is_battle_pin(pin) and _night.warns(pin):
		if not ConfirmBox.is_open():
			_ask_fight(pin, "그래도 싸운다", _act.bind(option))
		return
	var play: Dictionary = _night.site_work.hand_play(option) if _plays_on() else {}
	if play.is_empty():
		_act(option)
	else:
		_open_play(option, play)


## 짧은 손놀이를 하나 (자동 진행 중엔 안 함)
func _plays_on() -> bool:
	return GameSettings.now.hand_plays and not GameStore.now.test_auto


## 고른 일을 손으로: 창 안이 놀이로 바뀌고, 끝나면 점수와 함께 그 일을 함
func _open_play(option: String, play: Dictionary) -> void:
	var title: String = String(NightMapLogic.KIND_NAMES.get(String(_night.pin_here().get("kind", "")), ""))
	for row: Dictionary in _night.site_work.pin_options():
		if String(row.id) == option:
			title = String(row.label)
	_clear_pin_box()
	_pin_panel.visible = true
	_lay_pin_panel(true)
	var view := HandPlayView.new(HandPlay.new(String(play.kind), String(play.look), _night.rules.hand_play_seconds), _night.site_realm(_night.site), title)
	view.finished.connect(func(score: float) -> void: _act(option, score), CONNECT_ONE_SHOT)
	_pin_box.add_child(view)
	_lay_pin_panel(true)


## 핀 창 자리: 넓은 창은 화면 가운데, 아니면 오른쪽 판 줄
func _lay_pin_panel(wide: bool) -> void:
	_pin_panel.top_level = wide
	_sync_todo()  # 가운데 넓은 창에는 [창 접기]가 없음
	_pin_box.custom_minimum_size.x = PinPicture.WIDE.x if wide else 306.0
	_fit_pin()
	if not wide:
		return
	_pin_panel.reset_size()
	var box: Vector2 = _pin_panel.get_combined_minimum_size()
	_pin_panel.size = box
	var at: Vector2 = map_rect.get_center() - box / 2.0
	if _todo.visible:
		at.x = minf(at.x, _side_panels.global_position.x - box.x - 8.0)  # 오른쪽 할 일 판을 안 덮게
	_pin_panel.global_position = at.round().max(Vector2(8, 8))


## 이웃 자리로 날아가는 연출 (move_anim_seconds) → 도착하면 move_to
func _fly(at: String) -> void:
	if _fly_to != "" or not _night.can_move(at) or _ask_link(_fly.bind(at)):
		return
	_selected = ""
	_clear_pin_box()
	_look_home()
	var mid: String = _night.two_step_mid(at) if _night.step_minutes(at) < 0 else ""  # 마차: 가운데 칸을 지나 (C-112 ③)
	_fly_begin(at, [at] if mid == "" else [mid, at])
	_fly_plan = ""
	_fly_secs = 0.0


## 귀환: 지나온 길 (절반 시간)을 따라 날아가는 연출 → go_home
func _fly_back() -> void:
	if _fly_to != "":
		return
	var target: String = _night.nearest_home(_night.site)
	var path: Array = _night.home_path(_night.site)
	if path.is_empty():
		return
	_selected = ""
	_clear_pin_box()
	_look_home()
	_fly_begin(target, path.slice(1))
	_fly_home = true


## 행동 뒤: 비용 적용 · 귀환 · 햇빛 · 핀 창 · 중단 저장
func _after_action() -> void:
	_apply_costs()
	if _leaving:
		return
	if _night.returned:
		_end_night()
		return
	if _night.is_waiting_battle():
		return
	if _instant_open:  # 즉결 결과 창 (C-163): [확인] 뒤에 핀 창
		_refresh()
		return
	_show_pin()
	_play_pending_story()  # 낙인 찍힌 말 (C-139): 도착하면 장면부터
	_show_core()
	_show_familiar()
	GameStore.now.save_suspend()
	_refresh()


## 「!!」 (find_core): 영주 머리 위 느낌표 + 한 줄. 다시 떠날 때까지 떠 있음
const CORE_POP_SECONDS: float = 0.9
var _core_line: String = ""
var _core_t: float = 0.0


func _show_core() -> void:
	_night.find_core()
	if _night.core_line == "":
		return
	_core_line = _night.core_line
	_night.core_line = ""
	_core_t = CORE_POP_SECONDS
	_refresh()


func _draw_core(c: Control, pos: Vector2) -> void:
	var hop: float = absf(sin(_core_t / CORE_POP_SECONDS * TAU)) * 14.0
	var big: Font = NightMapArt.font(30)
	c.draw_string_outline(big, pos + Vector2(-13, -42 - hop), "!!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color("2a1410"))
	c.draw_string(big, pos + Vector2(-13, -42 - hop), "!!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("ffd95a"))
	var font: Font = NightMapArt.font(15)
	var wide: float = font.get_string_size(_core_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0
	var box := Rect2(Vector2(clampf(pos.x - wide / 2.0, 8.0, maxf(c.size.x - wide - 8.0, 8.0)), maxf(pos.y - 110.0, 8.0)).round(), Vector2(wide, 30))
	c.draw_rect(box, Color(0.1, 0.07, 0.16, 0.92))
	c.draw_rect(box, Color(0.78, 0.55, 1.0), false, 2.0)
	c.draw_string(font, box.position + Vector2(12, 21), _core_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## 익숙해진 땅을 연 순간 (C-163): 처음 한 번은 세바스 대화창 (first_familiar), 그 뒤엔 알림 한 줄만. log: 전투 화면에서 열려 알림을 못 본 줄을 기록에
func _show_familiar(log: bool = false) -> void:
	if _night.familiar_pending == "":
		return
	if log:
		_add_log(_night.familiar_pending)
	_night.familiar_pending = ""
	_redraw()
	GameStore.now.first("first_familiar")


func _apply_costs() -> void:
	if _night.party_floor_pct > 0:  # 서장 숨 고르기 (C-143): 최대의 n%까지
		_run.heal_party_floor_pct(_night.party_floor_pct)
		_night.party_floor_pct = 0
	if _night.party_heal_pct > 0:  # 피의 샘 · 야영 · 달빛 제단 (C-053)
		_run.heal_party_pct(_night.party_heal_pct)
		_night.party_heal_pct = 0
	if _night.lord_hp_cost_pct > 0:
		_run.spend_lord_hp_pct(_night.lord_hp_cost_pct)
		_night.lord_hp_cost_pct = 0
	if _night.sun_hits > _sun_applied:
		var alive: bool = _run.apply_sun_damage(_night.sun_hits - _sun_applied, _night.rules.sun_damage_pct)
		_sun_applied = _night.sun_hits
		if not alive:
			_leaving = true
			_add_log("[color=red]영주가 햇빛에 타 버렸다… 게임 오버.[/color]")
			_show_game_over()


func _act(option: String, skill: float = 0.0) -> void:
	if option == "portal_hop":  # 포탈 건물 (C-171): 포탈 지도 (C-335)
		_open_portal_map()
		return
	if option == "gate":
		_open_gate()
		return
	_clear_pin_box()
	_night.site_work.act(option, skill)
	if is_instance_valid(_gate) and not _night.is_waiting_battle():
		_close_gate()
	_after_action()


## 영주 성 앞 (결전 · 항복 권고를 고르는 장면 창). 물러나면 그 자리에 [성문 앞에 선다]만 남음
var _gate: FinaleGate
var _gate_left: bool = false


func _open_gate() -> void:
	if is_instance_valid(_gate):
		return
	_clear_pin_box()
	_gate_left = false
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_gate = FinaleGate.new(FinaleGate.facts_of(_night, _run))
	_gate.picked.connect(_act, CONNECT_ONE_SHOT)
	_gate.left.connect(func() -> void:
		_close_gate()
		_gate_left = true
		_show_pin(), CONNECT_ONE_SHOT)
	layer.add_child(_gate)


func _close_gate() -> void:
	_gate.get_parent().queue_free()
	_gate = null


## 포탈 지도 (C-171 · C-335): 이은 마을에서 포탈을 누르거나 [포탈로 건너간다] → 전체 지도에서 고름. 마을 = 0분 건너가기, 성 = 되묻고 밤을 끝냄
var _portal_map: PortalMapWindow


func _open_portal_map() -> void:
	if ConfirmBox.is_open() or is_instance_valid(_portal_map) or _night.returned or _night.is_waiting_battle() or not (_night.base_open(_night.site) or (_night.site == _night.castle() and _night.site_work.can_portal_hop())):
		return
	var castle: String = _night.castle()
	var targets: Dictionary = {}
	if _night.site != castle:  # 성에 서 있으면 성 = 「지금 여기」
		targets[castle] = PackedStringArray(["포탈로 성에 돌아감", "오늘 밤을 끝냅니다"])
	var blocked: Dictionary = {}
	var note: String = "보랏빛 포탈을 누르십시오"
	var why: String = "성의 포탈이 없어 건너갈 수 없다"
	if not _night.portal_on:
		note = why + ". 성으로는 돌아갈 수 있습니다."
	for id: String in _night.site_work.portal_hop_targets():
		if _night.portal_on:
			var realm: String = _night.site_realm(id)
			targets[id] = PackedStringArray([String(NightMapData.REALMS[realm].short) if realm != "" else "갈림길 마을", "0분 · 전투 없음", "누르면 바로 건너감"])
		else:
			blocked[id] = why
	var layer := CanvasLayer.new()
	layer.layer = 34
	add_child(layer)
	_portal_map = PortalMapWindow.new()
	_portal_map.setup_portal(_run, _night, _night.site, "어디로 건너갈까요?", note, targets, blocked)
	_portal_map.closed.connect(func() -> void:
		layer.queue_free()
		_portal_map = null)
	_portal_map.picked.connect(_portal_picked.bind(layer))
	layer.add_child(_portal_map)


func _portal_picked(id: String, layer: CanvasLayer) -> void:
	if id == _night.castle():
		ConfirmBox.ask("성으로 돌아가 밤을 끝내시겠습니까?", ["포탈을 지나 바로 성에 갑니다"], func() -> void:
			_close_portal_map(layer)
			_act("end_night"), Callable(), {"yes_text": "돌아간다", "no_text": "더 있는다"})
		return
	_close_portal_map(layer)
	_clear_pin_box()
	UiSounds.cue("portal")
	_night.site_work.portal_hop(id)
	_after_action()


## 포탈 지도와 그 아래 마을 화면을 같이 닫음 (마을을 떠나므로)
func _close_portal_map(layer: CanvasLayer) -> void:
	layer.queue_free()
	_portal_map = null
	if is_instance_valid(_village_screen):
		_village_screen.get_parent().queue_free()
		_village_screen = null


## 어둠의 상인 「검은 마차」 (C-099): 상점 화면을 어두운 색 · 사기만으로. 산 장비는 런 가방으로, 사람 · 노예는 새벽에
var _cart_screen: ShopScreen


func _open_cart() -> void:
	if is_instance_valid(_cart_screen) or _run.territory == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_cart_screen = ShopScreen.new()
	_cart_screen.setup(_run.territory, "buy", _run.territory.dark_merchant)
	_cart_screen.traded.connect(func() -> void: _run.gear_rack.collect_bought_gear())
	_cart_screen.closed.connect(func() -> void:
		layer.queue_free()
		_refresh())
	layer.add_child(_cart_screen)


## 종족 마을 (C-112 ⑤): 마을 지도를 덮어 띄움. 나가면 밤 지도 그 자리로 (중단 저장)
var _village_screen: VillageScreen


func _open_village(site_id: String) -> void:
	var data: VillageData = _night.village_data(site_id)
	if data == null or is_instance_valid(_village_screen):
		return
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_village_screen = VillageScreen.new()
	_village_screen.setup(_night, data)
	_village_screen.closed.connect(func() -> void:
		layer.queue_free()
		_after_action())
	_village_screen.portal_pressed.connect(_open_portal_map)
	layer.add_child(_village_screen)
	UiSounds.cue("enter")

func _on_battle_requested(request: Dictionary) -> void:
	var encounter: EncounterData = _run.night_encounter(request)
	if bool(request.get("instant", false)):  # 즉결 (C-163): 전투 화면 없이 결과 창만
		_run_instant(encounter)
		return
	_leaving = true  # 전투 직전엔 저장하지 않음 (전투가 끝나면 전투 화면이 저장)
	UiSounds.cue("start")
	GameStore.now.field_encounter = encounter
	await get_tree().create_timer(0.4).timeout
	get_tree().change_scene_to_file(GameStore.BATTLE_SCENE)


## 즉결 (C-163): 규칙으로 끝까지 → 전투 화면이 끝날 때와 같은 정산 (DarkBattleScene.settle_lines) → 투닥투닥 장면과 결과 (ScuffleView)
func _run_instant(encounter: EncounterData) -> void:
	var logic: DarkBattleLogic = _run.instant_battle(encounter)
	_night.looted.disconnect(_on_looted)  # 즉결의 전리품 소리는 결과가 보일 때 (ScuffleView)
	var lines: PackedStringArray = DarkBattleScene.settle_lines(logic, encounter, _run, _night)
	_night.looted.connect(_on_looted)
	GameStore.now.save_suspend()
	_show_instant_result(logic, encounter, lines)


## 즉결 결과: 누르면 투닥투닥을 넘기고, [확인]이나 지도를 누르면 닫힘
func _show_instant_result(logic: DarkBattleLogic, encounter: EncounterData, lines: PackedStringArray) -> void:
	_clear_pin_box()
	_pin_panel.visible = true
	_instant_open = true
	var victory: bool = logic.get_result() == BattleOutcome.Result.VICTORY
	var loot: Array[Dictionary] = []
	if victory or logic.get_result() == BattleOutcome.Result.RETREAT:
		loot = [{"id": "blood", "count": logic.get_blood_to_storage()}, {"id": "gold", "count": logic.get_reward_gold()}]
		for entry: String in logic.get_reward_items():
			var parts: PackedStringArray = entry.rsplit(" ", true, 1)
			var item_id: String = ItemData.id_by_name(parts[0])
			loot.append({"id": item_id if item_id != "" else parts[0], "name": parts[0], "count": int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 1})
	var friends: PackedStringArray = ["mirabel"]  # 영주는 어둠 속에 있어 stage_units에 없음
	var foes: PackedStringArray = []
	for unit: DarkUnit in logic.stage_units:
		if unit.is_ally():
			friends.append(LordLook.hero_id(_run, unit.data.id))
		else:
			foes.append(unit.data.id)
	var view := ScuffleView.new({"land": _night.site_realm(_night.site), "friends": friends, "foes": foes, "group": encounter.title,
		"title": "싸우지 않고 승리" if victory else logic.result_title(), "loot": loot, "lines": lines}, victory)
	view.grew.connect(_lay_pin_panel.bind(true))
	view.closed.connect(func() -> void:
		_instant_open = false
		_after_action(), CONNECT_ONE_SHOT)
	_pin_box.add_child(view)
	_lay_pin_panel(true)
	_refresh()


func _end_night() -> void:
	_leaving = true
	GameStore.now.field_region_chosen = false
	var gained: Dictionary = _run.end_night_map(_night)
	GameStore.now.night_map = null
	_run.reward_pending = _run.act_over == ""
	if GameStore.now.save_run():  # 보상 · 엔딩 화면에서 꺼도 이긴 밤이 남게 (C-224)
		GameStore.now.clear_suspend()
	var parts: PackedStringArray = []
	for key: String in gained:
		if key != "exp":
			parts.append("%s %d" % [_night.item_name(key), gained[key]])
	_add_log("귀환! 오늘 얻은 것: %s" % (", ".join(parts) if not parts.is_empty() else "없음"))
	_refresh()
	if _night.portal_home != "":
		await _play_portal_home()
	else:
		await get_tree().create_timer(1.0).timeout
	if _run.act_over != "":  # 1막 끝 (C-119): 결전 승리 엔딩 · 무방비로 당한 밤
		get_tree().change_scene_to_file(GameStore.ENDING_SCENE)
		return
	get_tree().change_scene_to_file(REWARD_SCENE)


## 마을 포탈로 밤을 끝냄: 마을에서 포탈이 열림 → 성에서 나옴 → 귀환 보상 화면
func _play_portal_home() -> void:
	_add_log("%s의 포탈을 지나 성으로 돌아갑니다." % String(_night.map.site(_night.portal_home).name))
	await _portal_ring(true)
	_night.site = _night.castle()  # 저장 · 정산은 끝난 뒤라 그림 자리만 옮김
	_look_home()
	_refresh()
	_add_log("성에 도착했습니다.")
	await _portal_ring(false)
	await get_tree().create_timer(0.4).timeout


## 영주 둘레의 보라 고리 (열림: 오므라듦 · 나옴: 퍼짐)
func _portal_ring(closing: bool) -> void:
	if closing:
		UiSounds.cue("portal")
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		_portal_t = 1.0 - t if closing else t
		_redraw(), 0.0, 1.0, PORTAL_SECONDS)
	await tween.finished
	_portal_t = -1.0
	_redraw()


func _show_game_over() -> void:
	_clear_pin_box()
	_pin_panel.visible = true
	var head := Label.new()
	head.text = "영주님이 햇빛에 재가 되었습니다."
	_pin_box.add_child(head)
	var again := Button.new()
	again.text = "마지막 새벽으로"
	again.pressed.connect(func() -> void:
		if GameStore.now.load_last_dawn():
			get_tree().change_scene_to_file(GameStore.now.run_scene()))
	_pin_box.add_child(again)
	var menu := Button.new()
	menu.text = "메뉴로"
	menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE))
	_pin_box.add_child(menu)


# ── 핀 창 (오른쪽) ─────────────────────────────────────

func _show_pin() -> void:
	_clear_pin_box()
	var options: Array[Dictionary] = _night.site_work.pin_options()
	if options.is_empty():  # 할 일이 없는 자리: 핀 창 없음 (C-116, 범례는 기록 창 ≡ 아래)
		return
	var pin: Dictionary = _night.pin_here()
	if not _view_only and not GameStore.now.test_auto and options.any(func(o: Dictionary) -> bool: return String(o.id) == "finale"):
		if not _gate_left:
			_open_gate()
			return
		options = [{"id": "gate", "label": "성문 앞에 선다", "enabled": true}]
	if pin.has("land_after") and not _view_only:  # 2막 결판 뒤: 점령 / 동맹은 화면 가득
		_land_choice = LandChoice.new()
		_land_choice.setup(String(pin.land_after), options)
		_land_choice.picked.connect(_press_option)
		add_child(_land_choice)
		return
	_pin_panel.visible = true
	if _wide_pin(pin, options):
		_show_wide_pin(pin, options)
		return
	_show_here(options)
	var head := Label.new()
	head.name = "PinTitle"
	head.text = _night.pin_title()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override("font_size", 15)
	_pin_box.add_child(head)
	var town: String = String(SmallVillageData.of(_night.site).get("scene", "")) if String(_night.pin_here().get("kind", "")) == "base" else ""
	if town != "":  # 작은 마을 여덟 (C-322): 그림 한 장
		var picture := SmallVillageView.new(options.size() > 4)
		picture.name = "TownPicture"
		picture.scene = town
		_pin_box.add_child(picture)
	elif not _night.is_battle_pin(pin) and String(pin.get("kind", "")) != "base":
		var land: String = _night.site_realm(_night.site)
		_pin_box.add_child(PinPicture.new(PinPicture.scene_of(pin, land), land, false))
	var grid: GridContainer = null
	if String(_night.map.site(_night.site).get("role", "")) == "base" and options.size() > 4:  # 마을 · 거점: 할 일이 많으면 두 칸씩
		grid = GridContainer.new()
		grid.name = "PinGrid"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_pin_box.add_child(grid)
	for option in options:
		var cell: Container = _pin_box
		if grid != null:
			cell = VBoxContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.custom_minimum_size.x = 150.0
			grid.add_child(cell)
		var button := Button.new()
		button.name = "Pin_" + String(option.id).replace(":", "_")
		button.text = option.label if option.enabled else "%s (%s)" % [option.label, option.reason]
		button.disabled = not option.enabled
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_press_option.bind(String(option.id)))
		if grid != null:
			button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cell.add_child(button)
		if String(option.get("note", "")) != "":  # 버튼 아래 작은 글 (예: 고르고 나면 해 뜬 뒤에 돌아옴)
			var note := Label.new()
			note.name = "PinNote_" + String(option.id).replace(":", "_")
			note.text = String(option.note)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note.add_theme_font_size_override("font_size", 13)
			note.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
			cell.add_child(note)


## 장면 그림과 그림 카드로 묻는 핀인가: 싸우지 않는 일 (마을 · 거점 · 금색 단추로 하는 일은 오른쪽 창 그대로)
func _wide_pin(pin: Dictionary, options: Array[Dictionary]) -> bool:
	if _view_only or options.size() > 4 or String(pin.get("kind", "")) in ["base", "abduct", "core", "boss"]:
		return false
	return not options.any(func(o: Dictionary) -> bool: return HERE_OPTIONS.has(String(o.id)) or String(o.id) in ["fight", "instant", "locked"]) and (not _night.is_battle_pin(pin) or bool(pin.get("freed", false)))


## 화면 가운데 창: 이름 → 장면 그림 → 글 → 고를 것 (그림 카드)
func _show_wide_pin(pin: Dictionary, options: Array[Dictionary]) -> void:
	var words: PackedStringArray = _night.pin_title().split("\n", true, 1)
	var head := Label.new()
	head.name = "PinTitle"
	head.text = words[0]
	NightMapArt.set_font(head, 20)
	head.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	_pin_box.add_child(head)
	var land: String = _night.site_realm(_night.site)
	_pin_box.add_child(PinPicture.new(PinPicture.scene_of(pin, land), land, true))
	if words.size() > 1 and words[1] != "":
		_pin_box.add_child(_pin_words("PinText", words[1], Color("f3e3b8")))
	if _plays_on() and options.any(func(o: Dictionary) -> bool: return not _night.site_work.hand_play(String(o.id)).is_empty()):
		_pin_box.add_child(_pin_words("PinPlayNote", "손으로 직접 합니다. 잘하면 조금 더 얻습니다", NightMapArt.GUIDE))
	var cards := HBoxContainer.new()
	cards.name = "PinCards"
	cards.add_theme_constant_override("separation", 8)
	_pin_box.add_child(cards)
	for option: Dictionary in options:
		cards.add_child(_pin_card(option))
	for option: Dictionary in options:
		if String(option.get("note", "")) != "":
			_pin_box.add_child(_pin_words("PinNote_" + String(option.id).replace(":", "_"), String(option.note), NightMapArt.LATE))
	_lay_pin_panel(true)


func _pin_words(node_name: String, text: String, color: Color) -> Label:
	var l: Label = _small_line(node_name, text, color)
	l.custom_minimum_size.x = PinPicture.WIDE.x
	return l


## 그림 카드 하나: 위에 그림, 아래에 글
func _pin_card(option: Dictionary) -> Button:
	var card := Button.new()
	card.name = "Pin_" + String(option.id).replace(":", "_")
	card.text = String(option.label).replace(" (", "\n(") if bool(option.enabled) else "%s\n(%s)" % [option.label, option.reason]
	card.disabled = not bool(option.enabled)
	card.icon = PinPicture.big(PinPicture.card_art(String(option.id), _night.site_work.choice_effects(String(option.id)), String(option.label)))
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.focus_mode = Control.FOCUS_NONE
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(100, 124)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	NightMapArt.set_font(card, 15)
	for look: Array in [["normal", MoonTheme.PARCH2, MoonTheme.SILVER], ["hover", MoonTheme.BUTTON_ON, NightMapArt.GUIDE], ["pressed", MoonTheme.BUTTON_ON, NightMapArt.GUIDE], ["disabled", MoonTheme.PARCH2, MoonTheme.LINE]]:
		card.add_theme_stylebox_override(look[0], MoonTheme.box(look[1], look[2], 2, 8, 4))
	card.pressed.connect(_press_option.bind(String(option.id)))
	return card


## 지금 자리의 큰 금색 단추 (C-306). 색은 안내 고리와 같은 금색
const HERE_GOLD: Color = Color(1.0, 0.84, 0.42)
const HERE_OPTIONS: Array[String] = ["search", "side_search", "inspect_box", "link_portal"]
var _here_button: Button
var _here_option: String = ""
var _here_beat: Tween


func _show_here(options: Array[Dictionary]) -> void:
	for option: Dictionary in options:
		if HERE_OPTIONS.has(String(option.id)) and bool(option.enabled):
			_here_option = String(option.id)
			_here_button.text = String(option.label)
			_here_button.position = _here_spot()
			_here_button.visible = true
			_here_button.modulate.a = 1.0
			_here_beat = create_tween().set_loops()
			_here_beat.tween_property(_here_button, "modulate:a", 0.6, 0.6)
			_here_beat.tween_property(_here_button, "modulate:a", 1.0, 0.6)
			return


## 금색 단추 자리: 영주 아래, 거기에 갈 수 있는 이웃 칸이 있으면 위 · 더 아래 · 더 위 (단추가 길을 가리지 않게)
func _here_spot() -> Vector2:
	var size: Vector2 = _here_button.size.max(Vector2(300, 40))
	var mid: Vector2 = map_rect.get_center()
	var near: Array[String] = _night.movable_neighbors()
	var first := Vector2(roundf(mid.x - size.x / 2.0), roundf(mid.y) + 62.0)
	for y: float in [62.0, -62.0 - size.y, 130.0, -130.0 - size.y]:
		var box := Rect2(Vector2(first.x, roundf(mid.y + y)), size)
		if not near.any(func(id: String) -> bool: return box.grow(SITE_RADIUS).has_point(_site_pos(id))):
			return box.position
	return first


func _hide_here() -> void:
	if _here_beat != null:
		_here_beat.kill()
		_here_beat = null
	_here_button.visible = false


## 범례 (C-053): 아이콘 뜻은 _legend_icons, 여기는 선 · 빛의 뜻
static func _legend() -> String:
	var lines: PackedStringArray = []
	lines.append("주황 줄 = 해 뜨기 전에 돌아올 수 있는 끝. 그 너머 붉은 땅 · 해 표시는 가면 늦는 곳 (전리품을 잃고 햇빛에 다침) · 자물쇠 = 지금은 못 가는 곳")
	lines.append("하얀 길 = 방금 열린 새 길 · 금색 길 = 지나온 길 · 모래색 길 = 아직 안 간 길 · 점선 = 잔가지 (막다른 길, 끝에 보상 ◇ ◆) · 회색 점선 = 영지끼리 닿는 길 (빨간 고리)")
	lines.append("원 = 띠 (성 둘레, 1띠 ~ 4띠) · 띠마다 익숙해지면 [자동]")
	lines.append("금색 고리 = 지금 갈 수 있는 곳 · 흐린 그림 = 아직 먼 곳 · 작은 점 = 끝낸 곳 · 뛰는 고리 = 메인 퀘스트 또는 고른 길 · 작은 ★ = 남은 메인 퀘스트")
	lines.append("위험도와 얻을 것은 자리에 마우스를 올리면 나옵니다 (해골이 없으면 싸우지 않고 이김)")
	lines.append("붉은 빛 + 왕관 = 싸울 수 있는 강적 · 핵심부 (어두우면 잠김) · 마우스 휠 · M = 지도 확대 4단계")
	lines.append(FAMILIAR_LEGEND)
	return "\n".join(lines)


## 2막: 점령 / 동맹을 고르는 화면 (없으면 null)
var _land_choice: LandChoice


func _clear_pin_box() -> void:
	if is_instance_valid(_land_choice):
		_land_choice.queue_free()
	_land_choice = null
	_pin_panel.visible = false
	_lay_pin_panel(false)
	_hide_here()
	for child in _pin_box.get_children():
		_pin_box.remove_child(child)
		child.queue_free()
	_todo_over = false
	_pin_folded = false
	_sync_todo()


# ── 그리기 ────────────────────────────────────────────

## 지도 칸 (MapView)만 다시 그림
func _redraw() -> void:
	if _map_view != null:
		_map_view.queue_redraw()
		for view: FreshView in _fresh_views:
			view.queue_redraw()
		if _pulse_view != null:
			_pulse_view.queue_redraw()
		_ground.place(_origin(), _span())


## 지도 한 변의 화면 길이 (px)
func _span() -> float:
	if _draw_span > 0.0:
		return _draw_span
	var span: float = BASE_SIZE.y * (_tour_zoom if _tour_on else _zoom_of(_zoom_step))
	if _full_map and not _tour_on:
		var land: Vector2 = _land().size
		return minf(_full_box().size.y / land.y, _full_box().size.x / land.x)
	return maxf(span, maxf(map_rect.size.x, map_rect.size.y))  # 가로로 긴 창에서도 지도 밖이 안 보이게


## 「전체」의 땅이 들어갈 화면 칸 (위아래 판을 비켜 조금 아래로). 세로로 긴 창이면 그만큼 크게
func _full_box() -> Rect2:
	var tall: float = BASE_SIZE.y * ZOOMS[-1] + map_rect.size.y - BASE_SIZE.y
	return Rect2(Vector2(map_rect.position.x, map_rect.get_center().y + FULL_SHIFT.y - tall / 2.0), Vector2(map_rect.size.x, tall))


func _castle_at() -> Vector2:
	return _night.map.site("castle").get("pos", Vector2(0.5, 0.5))


## 지도 (0, 0)의 화면 자리. 지금 자리를 가운데로 (지도 밖이 보이지 않게 끝에서 멈춤), 전체 지도는 한가운데. 도트가 안 뭉개지게 정수로
func _origin() -> Vector2:
	if _draw_span > 0.0:
		return _draw_origin
	var span: float = _span()
	var at: Vector2 = _cam_at()
	if _tour_on:  # 끝에서 멈추지 않고 말하는 자리를 가운데 위로
		return (map_rect.get_center() + TOUR_SHIFT * _tour_lift - at * span).round()
	if _full_map:
		return (map_rect.get_center() - at * span).round()
	return (map_rect.get_center() - _clamped(at) * span).round()


## 지도 안 좌표 (0~1) → 화면 좌표.
func _map_to_screen(p: Vector2) -> Vector2:
	return _origin() + p * _span()


## 자리의 지도 좌표
func _map_pos(site_id: String) -> Vector2:
	return _night.map.site(site_id).get("pos", Vector2(0.5, 0.5))


## 지도 가운데에 둘 곳 (지도 좌표): 지금 자리. 옮겨 봤으면 그곳 (C-309, 낮 지도 창은 늘)
func _cam_at() -> Vector2:
	if _tour_on:
		return _tour_at
	if _look_on and (_full_pan or not _full_map):
		return _look
	if _full_map:  # 땅 가운데가 _full_box 가운데에 오게
		return _land().get_center() + (map_rect.get_center() - _full_box().get_center()) / _span() + _cam_off
	return _strict(_home_cam(_span())) + _cam_off


## 따로 옮겨 보지 않을 때: 영주를 가운데. 목표로 가는 다음 칸이 위쪽 시계 창 뒤에 숨으면 (성에서 북쪽 산길) 그 칸이 보일 만큼만 위로
const NEXT_TOP: float = 125.0


func _home_cam(span: float) -> Vector2:
	var at: Vector2 = _lord_map_pos()  # 가는 동안에도 영주를 따라감
	if _full_map or _goal_next == "":
		return at
	at.y = minf(at.y, _map_pos(_goal_next).y + (map_rect.size.y / 2.0 - NEXT_TOP) / span)
	return at


## 영주가 있는 곳 (지도 좌표): 가는 중이면 길 위
func _lord_map_pos() -> Vector2:
	if _fly_to != "" and _fly_points.size() >= 2:
		return _along(_fly_points, _fly_t, _fly_bends)
	return _lord_at if _lord_at != Vector2.INF else _map_pos(_night.site)


func _site_pos(site_id: String) -> Vector2:
	return _origin() + _map_pos(site_id) * _span()


## 성 그림이 차지하는 화면 칸
func _castle_rect() -> Rect2:
	var k: float = _span() / NightMapArt.ART_SIZE
	return Rect2(_site_pos("castle") + NightMapArt.CASTLE_BOX.position * k, NightMapArt.CASTLE_BOX.size * k)


## 길 하나의 두 끝 (화면). 성에 닿는 쪽은 성 그림 밖에서 시작
func _road_ends(a: String, b: String) -> PackedVector2Array:
	var p: Vector2 = _site_pos(a)
	var q: Vector2 = _site_pos(b)
	var castle: String = _night.castle()
	if a == castle:
		p = _leave_box(p, q)
	elif b == castle:
		q = _leave_box(q, p)
	return PackedVector2Array([p, q])


func _leave_box(from: Vector2, to: Vector2) -> Vector2:
	var box: Rect2 = _castle_rect()
	var d: Vector2 = to - from
	if box.has_point(to) or d.length() < 1.0:
		return from
	var t: float = 1.0
	if absf(d.x) > 0.01:
		t = minf(t, ((box.end.x if d.x > 0.0 else box.position.x) - from.x) / d.x)
	if absf(d.y) > 0.01:
		t = minf(t, ((box.end.y if d.y > 0.0 else box.position.y) - from.y) / d.y)
	return from + d * clampf(t, 0.0, 1.0)


## 지금 확대 단계의 자리 반지름
func _radius() -> float:
	return _by_zoom(ZOOM_RADIUS)


func _site_at(pos: Vector2) -> String:
	if not map_rect.has_point(pos):
		return ""
	var best: String = ""
	var best_d: float = _radius() + CLICK_PAD
	for s in _night.map.sites:
		var id: String = String(s.id)
		if not (_shown(id) or (_night.site_marked(id) and _night.prologue_site(id)) or _walls.has(id)):  # 서장 안개 장벽도 누를 수 있음 (세바스 한 줄, C-146)
			continue
		var d: float = _site_pos(id).distance_to(pos)
		if d <= best_d:
			best = id
			best_d = d
	if best == "" and _shown(_night.castle()) and _castle_rect().has_point(pos):  # 성은 그림 아무 데나 눌러도 됨 (C-214)
		return _night.castle()
	return best


## 지도 칸: 잘려서 그려지는 자식 컨트롤 (clip_contents). 그리기는 장면이 c.draw_*로 (좌표는 장면 기준)
class MapView extends Control:
	var scene: NightMapScene

	func _draw() -> void:
		draw_set_transform(-position)
		scene.hold_view()
		scene.draw_map(self)
		scene.drop_view()


func _draw() -> void:
	pass


## 구름이 걷히는 동안 새 길과 핀만 그리는 겹: 짙기만 바꾸므로 프레임마다 다시 그리지 않음
class FreshView extends Control:
	var scene: NightMapScene
	var slot: int = 0

	func _draw() -> void:
		draw_set_transform(-position)
		scene.hold_view()
		scene.draw_fresh(self, slot)
		scene.drop_view()


## 뛰는 고리와 새 길 연출만: 자주 다시 그려도 가벼움
class PulseView extends Control:
	var scene: NightMapScene

	func _draw() -> void:
		draw_set_transform(-position)
		scene.hold_view()
		scene.draw_pulse(self)
		scene.drop_view()


## 한 번 그리는 동안 지도 자리 · 배율은 안 바뀜: 자리마다 다시 셈하지 않게 쥐어 둠 (0 = 안 쥠)
var _draw_span: float = 0.0
var _draw_origin: Vector2 = Vector2.ZERO


func hold_view() -> void:
	if _night == null:
		return
	var origin: Vector2 = _origin()
	_draw_span = _span()
	_draw_origin = origin


func drop_view() -> void:
	_draw_span = 0.0


func draw_map(c: Control) -> void:
	if _night == null:
		return
	_tags.clear()
	if _goal_shown():  # 목표 이름표 자리를 먼저 맡아 둠: 다른 이름표 (옆길 보상 · 얼굴)가 비켜 감
		_tags.append(_goal_box())
	if _full_map:
		_draw_map_edge(c)
	_draw_faces(c)
	_draw_tour(c)
	if _night.is_warning():  # 04:00부터 지도 가장자리가 붉어짐 (field.md 2장)
		c.draw_rect(map_rect, Color(0.8, 0.15, 0.1, 0.8 if _night.is_dawn() else 0.5), false, 6.0)
	if _full_map and not _familiar.is_empty() and _familiar_legend_shown():  # 범례 (C-163): 왼쪽 아래 [-] [+] 줄 (C-309) 위
		c.draw_string(NightMapArt.font(15), map_rect.position + Vector2(16, map_rect.size.y - 96), FAMILIAR_LEGEND, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.75, 0.75))
	var realm: String = rule_realm()
	var low: float = 8.0 if _run != null and _run.in_act2() else 0.0  # 2막: 왼쪽 위 영주 상자에 안 걸리게 조금 아래로
	if realm != "":  # 방향 규칙 한 줄 (C-097): 마우스를 올린 자리, 아니면 지금 자리의 영지. 왼쪽 위 작은 줄 아래 흐리게
		var info: Dictionary = NightMapData.REALMS[realm]
		var words: String = "%s · %s" % [info.name, info.rule]
		_band(c, Rect2(map_rect.position + Vector2(10, 84 + low), Vector2(NightMapArt.font(15).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0, 23)), info.color)
		c.draw_string(NightMapArt.font(15), map_rect.position + Vector2(24, 100 + low), words, HORIZONTAL_ALIGNMENT_LEFT, map_rect.size.x - 40.0, 15, (info.color as Color).lightened(0.5))
	var sus_line: String = sus_realm_line(realm)
	if sus_line != "":  # 의심 효과 한 줄 (C-161): 규칙 줄 아래
		c.draw_string(NightMapArt.font(15), map_rect.position + Vector2(16, 120 + low), sus_line, HORIZONTAL_ALIGNMENT_LEFT, 780, 15, Color(1.0, 0.6, 0.5, 0.8))
	if _night.alarm > 0 or realm == "north":  # 북 경보 종 (C-097)
		var bell: String = "🔔 경보 %d/%d" % [_night.alarm, _night.rules.alarm_max]
		c.draw_string(NightMapArt.font(15), map_rect.position + Vector2(16, (140 if sus_line != "" else 120) + low), bell, HORIZONTAL_ALIGNMENT_LEFT, 160, 15, Color(1.0, 0.55, 0.25) if _night.alarm >= _night.rules.alarm_max else Color(1.0, 0.85, 0.5, 0.9))
	_draw_range(c)
	var near: Array[String] = _near_now()
	_draw_road_lines(c, near)
	_draw_guide(c)
	_draw_preview(c)
	_draw_sites(c, near)
	_draw_lamp_pins(c)
	_draw_name_tags(c)
	_draw_stars(c)
	_draw_goal(c)
	_draw_reach_legend(c)
	_draw_fog_walls(c)
	_draw_footprints(c)
	_draw_baron_flag(c)
	_draw_lord(c)
	_draw_hover_box(c)


## 새로 열리는 묶음의 길 · 핀 · 이름표만
func draw_fresh(c: Control, slot: int) -> void:
	if _night == null or not _clouds.slot_of.values().has(slot):
		return
	_pass = slot
	_tags.clear()
	var near: Array[String] = _near_now()
	_draw_road_lines(c, near)
	_draw_sites(c, near)
	_draw_name_tags(c)
	_pass = -1


## 자주 다시 그리는 것만: 새 길이 뻗는 모습 · 목표의 뛰는 고리 · 처음 가는 길의 첫 칸
func draw_pulse(c: Control) -> void:
	if _night == null:
		return
	if _ways_t >= 0.0:
		_draw_growing_ways(c)
	_draw_guide_steps(c)
	if _goal_shown():
		var wave: float = _goal_clock / 1.6
		c.draw_arc(_site_pos(_goal_at), _radius() + (5.0 if _full_map else 9.0) + wave * (8.0 if _full_map else 16.0), 0, TAU, 32, Color(NightMapArt.RING, 1.0 - wave), 2.0)
	_draw_first_step(c)


## 그 자리가 어느 겹의 것인가 (NightClouds 묶음, 다 걷혔으면 -1)
func _pass_of(id: String) -> int:
	return int(_clouds.slot_of.get(id, -1)) if _clouds != null else -1


func _near_now() -> Array[String]:
	var near: Array[String] = []
	if _fly_to == "" and not _night.returned and not _view_only:
		near = _night.movable_neighbors()
		near.append_array(_night.wagon_targets())  # 마차 두 칸도 밝게 (C-112 ③)
	return near


func _draw_road_lines(c: Control, near: Array[String]) -> void:
	var lines: Array[Array] = []  # [끝, 끝, 색, 굵기, 점선]
	var blocked: Array[Vector2] = []
	var asks: Array[Vector2] = []
	var picked: Array[String] = _picked_path(near)
	for road in _night.map.roads:
		if not (_shown(road.a) and _shown(road.b)) or not (_night.site_open(String(road.a)) and _night.site_open(String(road.b))):
			continue
		if maxi(_pass_of(String(road.a)), _pass_of(String(road.b))) != _pass:
			continue
		var ends: PackedVector2Array = _road_ends(String(road.a), String(road.b))
		var a: Vector2 = ends[0]
		var b: Vector2 = ends[1]
		var mine: bool = (road.a == _night.site and near.has(road.b)) or (road.b == _night.site and near.has(road.a))
		# 지나온 길 = 두 끝을 다 가 봄 → 금색, 아직 안 간 길 = 모래색 (C-214)
		var walked: bool = _night.site_seen(String(road.a)) and _night.site_seen(String(road.b))
		var color: Color = NightMapArt.ROAD_GOLD if walked else NightMapArt.ROAD_SAND
		if mine:
			color = color.lightened(0.2)
		var alpha: float = 1.0 if mine or walked else 0.8
		if _familiar.has(String(road.a)) or _familiar.has(String(road.b)):  # 익숙해진 땅 (C-163): 한 단 밝게 (성에 닿는 길은 바깥 칸 기준)
			if (_familiar.has(String(road.a)) or _night.band_of(String(road.a)) == 0) and (_familiar.has(String(road.b)) or _night.band_of(String(road.b)) == 0):
				color = color.lightened(FAMILIAR_LIGHTEN)
				alpha = minf(alpha + 0.25, 1.0)
		var kind: String = String(road.get("kind", ""))
		var width: float = _road_width(String(road.a), String(road.b)) + (ROAD_NEAR * _by_zoom(ZOOM_ROAD) if mine else 0.0)
		var open: bool = _night.road_open(road)
		match kind:  # 줄기 굵게 · 가지 중간 · 잔가지 점선 (C-117) + 영지끼리 닿는 길 회색 점선
			"trunk":
				if open:
					color.a = alpha
				else:  # 문지기가 막은 길
					color = Color(0.38, 0.36, 0.42)
					blocked.append((a + b) / 2.0)
			"branch":
				color.a = alpha * 0.95
			"twig":
				color = Color(color.lightened(0.2), alpha)
			"hidden":  # 숨은 길 (C-176): 흐린 보라 점선 + ?
				color = Color(HIDDEN_COLOR, 0.55)
				asks.append((a + b) / 2.0)
			_:
				color = Color(CROSS_ROAD_COLOR, 0.9 if mine else 0.5)
		if _new_ways.has(_night.road_key(String(road.a), String(road.b))) and not _view_only:  # 방금 열린 길: 가장 밝고 굵게
			color = NightMapArt.ROAD_FRESH
			width += ROAD_NEAR * _by_zoom(ZOOM_ROAD)
		if open and _on_path(picked, String(road.a), String(road.b)):  # 고른 길만 금색 (C-116)
			color = PICK_ROAD_COLOR
		lines.append([a, b, color, width, not kind in ["trunk", "branch"], _bend(String(road.a), String(road.b)) * _span()])
	_draw_roads(c, lines)
	_draw_new_tags(c)
	for mid: Vector2 in blocked:
		c.draw_line(mid + Vector2(-7, -7), mid + Vector2(7, 7), Color(0.85, 0.3, 0.3), 3.0)
		c.draw_line(mid + Vector2(-7, 7), mid + Vector2(7, -7), Color(0.85, 0.3, 0.3), 3.0)
	if _zoom_step <= ZOOM_AROUND:
		for mid: Vector2 in asks:
			c.draw_string_outline(NightMapArt.font(13), mid + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, NightMapArt.INK)
			c.draw_string(NightMapArt.font(13), mid + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, HIDDEN_COLOR.lightened(0.3))


func _draw_sites(c: Control, near: Array[String]) -> void:
	for top: bool in [false, true]:  # 두 번에 나눠 그림 (C-147): 빈 자리 · 끝낸 핀 → 역할 아이콘 · 핀 있는 자리 · 갈 수 있는 이웃 · 지금 자리가 위에
		for s in _night.map.sites:
			var id: String = String(s.id)
			if _draws_on_top(id, near) != top:
				continue
			if _shown(id) and _pass_of(id) == _pass:
				_draw_site(c, s, near)
				_draw_reach_mark(c, id, _site_pos(id), _radius(), _zoom_step <= ZOOM_MEDAL_LAST)
			elif _pass < 0 and _night.site_marked(id) and _night.prologue_site(id):  # 안개 속이어도 처음부터 보이는 아이콘 (C-117): 거점 · 강적 · 핵심부. 서장 동안은 서 줄기 1~5칸만 (C-139 · C-146)
				_draw_mark(c, s, 0.55)


## 자동 이동 미리보기 (C-174 ②): 고른 길 노랑 (🌅 넘으면 빨강) + 칸마다 점 · 멈출 칸 ⚠ · 지나칠 보물 「지나감」, 다른 길 회색
func _draw_preview(c: Control) -> void:
	var pick: Dictionary = _preview_route() if _preview_to != "" else {}
	var other: Dictionary = {}
	if not pick.is_empty():
		other = _preview if _preview_alt else _preview.get("alt", {})
	elif _hover != "" and _fly_to == "" and not _view_only and not _night.returned and not _night.can_move(_hover):  # 마우스를 올린 먼 칸까지 갈 길
		pick = _night.auto_route(_hover)
	if pick.is_empty() or (pick.path as Array).size() < 2:
		return
	var thin: float = _by_zoom(ZOOM_ROAD)
	if not other.is_empty():
		var o: Array = other.path
		var alt: Array[Array] = []
		for i in o.size() - 1:
			var oe: PackedVector2Array = _road_ends(String(o[i]), String(o[i + 1]))
			alt.append([oe[0], oe[1], AUTO_ALT_COLOR, _road_width(String(o[i]), String(o[i + 1])), false, _bend(String(o[i]), String(o[i + 1])) * _span()])
		_draw_roads(c, alt)
	var col: Color = AUTO_LATE_COLOR if bool(pick.late) else AUTO_COLOR
	var p: Array = pick.path
	var way: Array[Array] = []
	for i in p.size() - 1:
		if not (_shown(String(p[i])) and _shown(String(p[i + 1]))):  # 안개 속 길은 안 그림
			continue
		var pe: PackedVector2Array = _road_ends(String(p[i]), String(p[i + 1]))
		way.append([pe[0], pe[1], col, _road_width(String(p[i]), String(p[i + 1])), false, _bend(String(p[i]), String(p[i + 1])) * _span()])
	_draw_roads(c, way)
	for i in range(1, p.size()):
		if not _shown(String(p[i])):
			continue
		c.draw_circle(_site_pos(String(p[i])), maxf(5.0 * thin, 2.5), col)
	var font: Font = NightMapArt.font(15)
	for at: String in pick.stops:
		c.draw_string(font, _site_pos(at) + Vector2(-6, -10), "⚠", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, AUTO_LATE_COLOR)
	if _zoom_step <= ZOOM_AROUND:
		for at: String in pick.passes:
			c.draw_string(NightMapArt.font(15), _site_pos(at) + Vector2(6, -6), "지나감", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))


## 위에 그릴 자리 (C-147): 역할 아이콘 (거점 · 강한 몹 · 핵심부) · 아직 안 끝낸 핀 · 갈 수 있는 이웃 · 지금 자리
func _draws_on_top(id: String, near: Array[String]) -> bool:
	if id == _night.site or near.has(id) or _night.site_marked(id):
		return true
	var pin: Dictionary = _night.pins.get(id, {})
	return not pin.is_empty() and not bool(pin.get("done", false))


## 금색으로 그릴 길 (자리 차례): 가는 중이면 그 길, 아니면 마우스를 댄 (없으면 살펴보는) 갈 수 있는 자리까지
func _picked_path(near: Array[String]) -> Array[String]:
	var path: Array[String] = []
	if _fly_to != "":
		if _fly_home:
			return _night.home_path(_night.site)
		return _path_to(_fly_to)
	for at: String in [_hover, _selected]:
		if at != "" and near.has(at):
			return _path_to(at)
	return path


## 지금 자리 → 그 자리 (마차 두 칸이면 가운데 칸을 지나)
func _path_to(at: String) -> Array[String]:
	var mid: String = _night.two_step_mid(at) if _night.step_minutes(at) < 0 else ""
	var path: Array[String] = [_night.site, at]
	if mid != "":
		path.insert(1, mid)
	return path


static func _on_path(path: Array[String], a: String, b: String) -> bool:
	for i in path.size() - 1:
		if (path[i] == a and path[i + 1] == b) or (path[i] == b and path[i + 1] == a):
			return true
	return false


## 마우스를 댄 자리 옆 작은 상자 (C-116): 「이름 · 종류」 · 「n분 → 도착 시각」 (+ 잠김 · 피 냄새)
func _draw_hover_box(c: Control) -> void:
	if _hover == "" or _fly_to != "" or _night.returned:
		return
	var lines: PackedStringArray = _hover_lines(_hover)
	if lines.is_empty():
		return
	var width: float = 0.0
	for i in lines.size():
		var fs: int = 15
		width = maxf(width, NightMapArt.font(fs).get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var box := Vector2(ceilf(width) + 20.0, lines.size() * 20.0 + 12.0)
	var r: float = maxf(_radius(), 5.0)
	var pos: Vector2 = _site_pos(_hover) + Vector2(r + 14.0, -box.y / 2.0)
	if pos.x + box.x > map_rect.end.x - 8.0 or (_site_pos(_hover).x < _site_pos(_night.site).x - 4.0 and _site_pos(_hover).x - r - 14.0 - box.x > 8.0):  # 오른쪽에 자리가 없거나 지금 자리를 가리면 왼쪽
		pos.x = _site_pos(_hover).x - r - 14.0 - box.x
	pos.y = clampf(pos.y, map_rect.position.y + 8.0, map_rect.end.y - box.y - 8.0)
	pos = pos.round()
	c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH, 0.95), MoonTheme.SILVER, 2, 0), Rect2(pos, box))
	for i in lines.size():
		c.draw_string(NightMapArt.font(15), pos + Vector2(10, 21 + i * 20), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MoonTheme.SILVER_HI if i == 0 else MoonTheme.INK2)


## 마우스 상자에 적을 줄들
func _hover_lines(id: String) -> PackedStringArray:
	var lines: PackedStringArray = _night.hover_lines(id)
	if OS.is_debug_build() and not lines.is_empty() and _night.fight.power_line(_night.pin_at(id)) != "":  # 에디터 실행에서만 (C-265)
		lines.append(_night.fight.power_line(_night.pin_at(id)))
	return lines


## 전체 지도의 「밝은 길」 줄을 지도 위에 쓰나 (2막 낮 지도는 아래 설명에)
func _familiar_legend_shown() -> bool:
	return true


## 규칙 한 줄을 보여 줄 영지: 마우스를 올린 자리, 아니면 지금 자리 (성이면 없음)
func rule_realm() -> String:
	if _hover != "" and _night.site_realm(_hover) != "":
		return _night.site_realm(_hover)
	return _night.site_realm(_night.site)


## 띠 바닥 칸 [{realm, band, a0, a1, r0, r1}] (지도 데이터로 한 번만 셈)
var _floor: Array[Dictionary] = []
var _rings: PackedFloat32Array = []


func _build_floor() -> void:
	_floor.clear()
	_rings = _night.map.band_rings()
	var center: Vector2 = _night.map.site("castle").get("pos", Vector2(0.5, 0.5))
	for band in _rings.size():
		var r0: float = 0.002 if band == 0 else _rings[band - 1]
		var r1: float = _rings[band]
		for i in FLOOR_STEPS:
			var a0: float = TAU * i / FLOOR_STEPS
			var a1: float = TAU * (i + 1) / FLOOR_STEPS
			var mid: float = (a0 + a1) / 2.0
			var realm: String = _night.map.land_realm(center + Vector2(cos(mid), sin(mid)) * (r0 + r1) / 2.0)
			_floor.append({"realm": realm, "band": band + 1, "a0": a0, "a1": a1, "r0": r0, "r1": r1})


## 배경 그림 위의 옅은 표시 (C-175 · C-214): 영지 경계선 · 띠 원 4개 (4띠 바깥은 점선) · 영지 이름 · (전체 지도) 띠 이름 · 가 본 곳 · 닿는 곳 표시
func _draw_faces(c: Control) -> void:
	if _floor.is_empty():
		_build_floor()
	var center: Vector2 = _castle_at()
	var span: float = _span()
	var to_screen: Callable = func(a: float, r: float) -> Vector2: return _map_to_screen(center + Vector2(cos(a), sin(a)) * r)
	for i in _floor.size():
		var cell: Dictionary = _floor[i]
		if _night.ringed and int(cell.band) > 1:  # 원 바깥은 안개
			break
		var next: Dictionary = _floor[i + 1 - FLOOR_STEPS if (i + 1) % FLOOR_STEPS == 0 else i + 1]
		if String(next.realm) != String(cell.realm):  # 영지 경계선
			c.draw_line(to_screen.call(cell.a1, cell.r0), to_screen.call(cell.a1, cell.r1), REALM_EDGE_COLOR, 1.5)
	var mid_screen: Vector2 = _map_to_screen(center)
	for band in _rings.size():
		if _night.ringed and band > 0:
			break
		var radius: float = _rings[band] * span
		if band == _rings.size() - 1:  # 4띠 바깥: 점선
			for i in 96:
				if i % 2 == 0:
					c.draw_arc(mid_screen, radius, TAU * i / 96.0, TAU * (i + 1) / 96.0, 3, BAND_RING_COLOR, 1.5)
		else:
			c.draw_arc(mid_screen, radius, 0, TAU, 128, BAND_RING_COLOR, 1.5)
		if _full_map and not _night.ringed:  # 띠 이름 (오른쪽 위 비스듬히)
			var at: Vector2 = mid_screen + Vector2(cos(-PI / 4.0), sin(-PI / 4.0)) * radius
			c.draw_string(NightMapArt.font(15), at + Vector2(4, -2), "%d띠" % (band + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.8, 0.6))
	_draw_contacts(c)
	if _rings.is_empty():
		return
	for realm: String in REALM_BOXES:  # 영지 이름 (전체 지도는 옆 상자로): 그 영지 줄기 끝 쪽 4띠 바깥 가까이
		var tip: Dictionary = _night.map.site(realm.substr(0, 1) + "_t23")
		if tip.is_empty():
			continue
		var dir: Vector2 = (Vector2(tip.pos) - center).normalized().rotated(REALM_LABEL_TURN)  # 핵심부 아이콘을 비켜 조금 돌려서
		var at: Vector2 = _map_to_screen(center + dir * (_ring_radius() + 0.012 if _night.ringed else _rings[-1] - 0.03))
		var info: Dictionary = NightMapData.REALMS[realm]
		var label: String = String(info.name)
		if realm == "east" and _run != null and _run.territory != null and _run.territory.audit.envoy_choice != "":  # C-136: 남작의 사자 뒤 제국 태양 문장
			label += " ☀"
		if _full_map:
			_draw_realm_box(c, realm, String(info.short) + (" ☀" if label.ends_with("☀") else ""))
		else:
			var act2: bool = _run != null and _run.in_act2()
			if true:  # 땅 색에 안 묻히게 검은 테
				c.draw_string_outline(NightMapArt.font(15), at - Vector2(130, -4), label, HORIZONTAL_ALIGNMENT_CENTER, 260, 15, 5, NightMapArt.INK)
			c.draw_string(NightMapArt.font(15), at - Vector2(130, -4), label, HORIZONTAL_ALIGNMENT_CENTER, 260, 15, Color((info.color as Color).lightened(0.45), 1.0 if act2 else 0.9))


## 전체 지도 옆의 영지 상자: 「은갈기 부족령 · 가 본 곳 14 / 151」 (C-214)
func _draw_realm_box(c: Control, realm: String, label: String) -> void:
	var total: int = 0
	var seen: int = 0
	for s in _night.map.sites:
		if String(s.get("realm", "")) != realm or String(s.get("kind", "")) == "hidden" or not _night.site_open(String(s.id)):
			continue
		total += 1
		if _night.site_seen(String(s.id)):
			seen += 1
	var color: Color = (NightMapData.REALMS[realm].color as Color).lightened(0.3)
	var box := Rect2((Vector2(REALM_BOXES[realm]) + map_rect.get_center() - BASE_SIZE / 2.0).round() - Vector2(78, 21), Vector2(156, 42))
	c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.9), Color(color, 0.8), 1, 0), box)
	c.draw_string(NightMapArt.font(15), box.position + Vector2(0, 17), label, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, color)
	c.draw_string(NightMapArt.font(15), box.position + Vector2(0, 35), "가 본 곳 %d / %d" % [seen, total], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, MoonTheme.INK2)


## 영지끼리 닿는 곳 (C-175): 닿는 길 (cross_link) 가운데 빨간 고리 · 포탈 길 (cross_portal)의 포탈 거점 금색 육각. 한쪽 끝이 보이면
func _draw_contacts(c: Control) -> void:
	var r: float = maxf(_radius(), 5.0)
	for road in _night.map.roads:
		var kind: String = String(road.get("kind", ""))
		if kind != "cross_link" or not (_shown(String(road.a)) or _shown(String(road.b))) or not (_night.site_open(String(road.a)) and _night.site_open(String(road.b))):
			continue
		var mid: Vector2 = (_site_pos(String(road.a)) + _site_pos(String(road.b))) / 2.0
		c.draw_arc(mid, r * 0.6, 0, TAU, 16, CONTACT_COLOR, 1.5)
	for s in _night.map.sites:
		var id: String = String(s.id)
		if String(s.get("kind", "")) == "cross" and _night.site_open(id) and (_shown(id) or _night.prologue_site(id)):
			var edge: PackedVector2Array = _polygon(_site_pos(id), r + 4.0, 6)
			edge.append(edge[0])
			c.draw_polyline(edge, Color(GOLD, 0.8), 1.5)


## 의심 효과 한 줄 (C-161): 그 밤 시작 때 의심으로 「의심 70↑ — 수도원 적 +1레벨」 ("" = 없음)
func sus_realm_line(realm: String) -> String:
	if realm == "" or _night == null or _run == null or _run.territory == null:
		return ""
	return SecretLogic.band_realm_line(_night.sus.value, realm, _night.rules, _run.territory.rules)


## 이 자리를 그리나: 드러난 자리만 (안 보이는 자리 · 길은 아무것도 안 그림. 거점 · 강한 몹 · 핵심부 아이콘은 따로)
func _shown(site_id: String) -> bool:
	return _vis.has(site_id)


## 보이는 자리를 다시 셈 (_refresh 때)
func _update_visible() -> void:
	var before: Dictionary = _vis if _vis_known else _seen_before()
	_vis = _night.visible_sites()
	if _clouds != null:
		_open_clouds(before)
	_vis_known = true
	_vis_site = _night.site
	_familiar.clear()  # 익숙해진 땅 (C-163): 보이는 자리만 셈 (성은 띠 0이라 빼고)
	for id: String in _vis:
		if _night.band_of(id) > 0 and _night.familiar(id):
			_familiar[id] = true
	_reach = {} if _view_only else _night.reach_states()
	_reach_late = _reach.values().has(NightMapLogic.REACH_LATE)
	_reach_shut = _reach.values().has(NightMapLogic.REACH_SHUT)
	_find_new_ways()
	_walls.clear()
	if _night.west_only:  # 서장 (C-146): 성 · 서 줄기 1~5칸 밖으로 나가는 길 끝
		for road in _night.map.roads:
			var a: String = String(road.a)
			var b: String = String(road.b)
			if _night.prologue_site(a) != _night.prologue_site(b):
				_walls[b if _night.prologue_site(a) else a] = true
	_update_mask()


## 그려지는 길을 지난번과 견주어 새로 열린 길을 찾음 (구름이 걷혀서 · 길을 막던 강적을 잡아서 · 단서를 얻어서). 새 밤 · 이어하기의 첫 화면은 견줄 것이 없어 빈 채로
func _find_new_ways() -> void:
	if _view_only or _pulse_view == null:
		return
	var now: Dictionary = {}
	for road in _night.map.roads:
		var a: String = String(road.a)
		var b: String = String(road.b)
		if _vis.has(a) and _vis.has(b) and _night.road_open(road) and _night.site_open(a) and _night.site_open(b):
			now[_night.road_key(a, b)] = [a, b]
	if _ways_night != _night.get_instance_id():
		_ways_night = _night.get_instance_id()
		_ways_site = _night.site
		_new_ways = {}
	else:
		var found: Dictionary = {}
		for key: String in now:
			if not _ways_known.has(key):
				var ends: Array = now[key]
				var from: Vector2 = _map_pos(_night.site)
				found[key] = ends if from.distance_to(_map_pos(String(ends[0]))) <= from.distance_to(_map_pos(String(ends[1]))) else [ends[1], ends[0]]
		if not found.is_empty():
			_new_ways = found
			_ways_site = _night.site
			_ways_t = 0.0
		elif _night.site != _ways_site:
			_ways_site = _night.site
			_new_ways = {}
	_ways_known = now


## 새 길이 영주 쪽에서 먼 끝으로 한 번 뻗어 나감
func _draw_growing_ways(c: Control) -> void:
	var t: float = clampf((_ways_t - WAYS_WAIT) / WAYS_SECONDS, 0.0, 1.0)
	if t <= 0.0:
		return
	t = 1.0 - pow(1.0 - t, 2.0)
	for key: String in _new_ways:
		var ends: Array = _new_ways[key]
		var line: PackedVector2Array = _road_ends(String(ends[0]), String(ends[1]))
		var off: Vector2 = _bend(String(ends[0]), String(ends[1])) * _span()
		var points := PackedVector2Array()
		for i in 13:
			points.append(_bent(line[0], line[1], off, t * i / 12.0))
		var wide: float = _road_width(String(ends[0]), String(ends[1]))
		c.draw_polyline(points, Color(NightMapArt.GUIDE, 0.55 * (1.0 - t * 0.6)), wide + 10.0)
		c.draw_polyline(points, Color.WHITE, wide)
		_draw_glow(c, points[-1], 20.0, NightMapArt.ROAD_FRESH)


## 새로 열린 길의 이름표 「새 길」: 영주에게서 가까운 것부터 둘까지 (가까이 볼 때만)
func _draw_new_tags(c: Control) -> void:
	if _view_only or _new_ways.is_empty() or _zoom_step > ZOOM_MEDAL_LAST or _tour_on or _pass < 0 and _clouds != null and _clouds.busy():
		return
	var mids: Array[Vector2] = []
	for key: String in _new_ways:
		var ends: Array = _new_ways[key]
		if maxi(_pass_of(String(ends[0])), _pass_of(String(ends[1]))) != _pass:
			continue
		var line: PackedVector2Array = _road_ends(String(ends[0]), String(ends[1]))
		mids.append(_bent(line[0], line[1], _bend(String(ends[0]), String(ends[1])) * _span(), 0.5))
	var here: Vector2 = _site_pos(_night.site)
	mids.sort_custom(func(a: Vector2, b: Vector2) -> bool: return here.distance_squared_to(a) < here.distance_squared_to(b))
	var wide: float = ceilf(NightMapArt.font(15).get_string_size(NEW_WAY_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 12.0
	for mid: Vector2 in mids.slice(0, 2):
		var size := Vector2(wide, 21)
		if not map_rect.grow(-4.0).encloses(Rect2(mid - size, size * 2.0)):
			continue
		var box: Rect2 = _free_box("", [mid + Vector2(-wide / 2.0, 9), mid + Vector2(-wide / 2.0, -30), mid + Vector2(10, -10), mid + Vector2(-wide - 10, -10)], size)
		c.draw_style_box(MoonTheme.box(NightMapArt.ROAD_FRESH, NightMapArt.INK, 2, 4), box)
		c.draw_string(NightMapArt.font(15), box.position + Vector2(0, 16), NEW_WAY_TEXT, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, NightMapArt.INK)


const NEW_WAY_TEXT: String = "새 길"


## 이 화면이 뜨기 전에 이미 구름이 걷혀 있던 자리. 첫 밤은 없음 (온통 구름), 이어하기 · 전투에서 돌아왔을 때 · 둘째 밤부터는 모두
func _seen_before() -> Dictionary:
	if _clouds == null:
		return {}
	if _fresh_night and _run.night_index == 0:
		return {}
	var out: Dictionary = _night.visible_sites().duplicate()
	if _kept_night == _night.get_instance_id():  # 도착하자마자 전투로 넘어가 구름이 걷히는 것을 못 본 자리
		for id: String in _kept_unseen:
			out.erase(id)
	if _fresh_night and not _open_road().is_empty() and not _night.flags.has(Flags.CLOUDS + "road"):  # 동쪽 큰길이 열리고 처음 나온 밤
		_night.flags[Flags.CLOUDS + "road"] = true
		_road_t = 0.0
		for id: String in _open_road():
			out.erase(id)
	return out


## before 뒤에 새로 보이는 자리의 구름을 걷음: 한 칸 도착이면 영주에게서 바깥으로, 제자리에서 드러난 곳 (피 냄새 · 정찰 · 칙령)은 저마다 그 자리에서, 큰길은 성 쪽부터
func _open_clouds(before: Dictionary) -> void:
	var arrived: bool = not _vis_known or _night.site != _vis_site
	var from: Vector2 = _map_pos(_night.site)
	var near: Array[String] = []
	var apart: Array[String] = []
	var road: Array[String] = []
	var reach: float = 0.0
	for id: String in _vis:
		if before.has(id):
			continue
		if not _vis_known and _open_road().has(id):
			road.append(id)
		elif arrived and not _night.no_fog and from.distance_to(_map_pos(id)) < NEAR_OPEN:
			near.append(id)
			reach = maxf(reach, from.distance_to(_map_pos(id)))
		else:
			apart.append(id)
	var pad: float = NightMapArt.LIGHT_RADIUS / NightMapArt.ART_SIZE + 0.03
	var first: bool = not _vis_known and before.is_empty()
	_clouds.open(near, from, reach + pad, NightClouds.WIDE_SECONDS if first else NightClouds.CELL_SECONDS)
	_clouds.open(apart, from, -1.0)
	_clouds.open(road, _castle_at(), ROAD_REACH, NightClouds.WIDE_SECONDS)
	_paint_clouds()


## 걷히는 모습을 바닥과 새 길 · 핀의 짙기에 (프레임마다, 연출 중에만)
func _paint_clouds() -> void:
	var waves: Array[Vector4] = []
	for i in NightClouds.SLOTS:
		waves.append(_clouds.wave(i))
		_fresh_views[i].modulate.a = _clouds.fade(i)
	var road_front: float = 9.0
	if _road_t >= 0.0:
		road_front = lerpf(_ring_radius(), ROAD_REACH, clampf(_road_t / NightClouds.WIDE_SECONDS, 0.0, 1.0))
	_ground.set_waves(waves, _clouds.busy(), road_front)


## 큰길 연출의 시계 (구름 시계와 따로: 아직 안 가 본 큰길은 보이는 자리가 없어도 바깥 구름이 걷힘)
func _tick_road(delta: float) -> void:
	if _road_t < 0.0:
		return
	_road_t += delta
	if _road_t >= NightClouds.WIDE_SECONDS:
		_road_t = -1.0
	_paint_clouds()


## 한 묶음이 다 걷힘: 새 자리를 보통 겹과 마스크로 옮김
func _clouds_settled() -> void:
	_update_mask()
	_paint_clouds()
	_redraw()


## 구름 마스크 (C-214): 보이는 자리 둘레 + 보이는 두 자리를 잇는 길 + 성 둘레
func _update_mask() -> void:
	var spots: Array[Vector3] = []
	var opening: Array[Array] = [[] as Array[Vector3], [] as Array[Vector3], [] as Array[Vector3]]  # 걷히는 묶음마다
	for id: String in _vis:
		var p: Vector2 = _map_pos(id)
		var slot: int = _pass_of(id)
		(spots if slot < 0 else opening[slot] as Array[Vector3]).append(Vector3(p.x, p.y, NightMapArt.CASTLE_LIGHT if id == _night.castle() else NightMapArt.LIGHT_RADIUS))
	for road in _night.map.roads:
		if not (_vis.has(String(road.a)) and _vis.has(String(road.b))):
			continue
		var a: Vector2 = _map_pos(String(road.a))
		var b: Vector2 = _map_pos(String(road.b))
		var steps: int = floori(a.distance_to(b) * NightMapArt.ART_SIZE / 60.0)
		var slot: int = maxi(_pass_of(String(road.a)), _pass_of(String(road.b)))
		for i in range(1, steps):
			var m: Vector2 = a.lerp(b, float(i) / steps)
			(spots if slot < 0 else opening[slot] as Array[Vector3]).append(Vector3(m.x, m.y, NightMapArt.LIGHT_RADIUS * 0.8))
	var clear: Array[Vector3] = []  # 원 바깥 안개가 걷힌 동쪽 큰길
	for id: String in _open_road():
		clear.append(Vector3(_map_pos(id).x, _map_pos(id).y, NightMapArt.LIGHT_RADIUS))
	_mask.show_spots(spots, clear)
	_update_range()
	if _open_mask != null:
		_open_mask.show_spots(opening[0], opening[1], opening[2])
	_ground.pad = 1.0 if _run != null and _run.in_act2() else NightMapArt.Ground.FOG_PAD  # 2막 「전체」는 더 멀리 보여 안개도 더 넓게
	_ground.set_ring(_castle_at(), _ring_radius() if _night.ringed else 0.0)
	_ground.set_lamps(_lamps())


## 지도 위 글의 바탕 띠: 어떤 땅 위에서도 읽히게. 왼쪽 끝에 색 표시
func _band(c: Control, box: Rect2, color: Color) -> void:
	c.draw_rect(box, Color(MoonTheme.PARCH2, 0.8))
	c.draw_rect(Rect2(box.position, Vector2(4, box.size.y)), color)


## 오늘 밤 갈 만한 땅을 바닥 셰이더에 넘김: 늦는 자리가 보일 때만 경계가 그려짐. 못 가는 자리는 땅이 아니라 자리에 자물쇠로 표시
func _update_range() -> void:
	if _range == null:
		return
	var ok: Array[Vector3] = []
	var safe: Array[String] = [_night.site]
	var late: Array[Vector3] = []
	for id: String in _reach:
		var spot := Vector3(_map_pos(id).x, _map_pos(id).y, RANGE_STAMP)
		if _reach[id] == NightMapLogic.REACH_LATE:
			late.append(spot)
		elif _reach[id] == NightMapLogic.REACH_OK:
			safe.append(id)
	for id: String in safe:
		ok.append(Vector3(_map_pos(id).x, _map_pos(id).y, RANGE_OK_STAMP))
	for road in _night.map.roads:  # 다녀올 수 있는 두 자리를 잇는 길도 (마른 목처럼 끊기지 않게)
		if safe.has(String(road.a)) and safe.has(String(road.b)) and _night.road_open(road):
			var mid: Vector2 = (_map_pos(String(road.a)) + _map_pos(String(road.b))) / 2.0
			ok.append(Vector3(mid.x, mid.y, RANGE_OK_STAMP))
	_range.show_spots(ok, late)
	_ground.set_range(_range.get_texture(), _reach_late and not _night.returned)


## 한 자리의 세기: 늦는 자리가 여럿 겹쳐도 다녀올 수 있는 자리 둘레는 그대로 남게 더 세게
const RANGE_STAMP: float = 0.16
const RANGE_OK_STAMP: float = 0.5
const RANGE_TEXT: String = "여기부터는 해 뜨기 전에 못 돌아옵니다"


## 경계의 이름표 하나: 다녀올 수 있는 칸과 늦는 칸을 잇는 길 가운데, 영주에게 가장 가까운 곳. 둘레 · 전체에서는 왼쪽 아래 범례로
func _draw_range(c: Control) -> void:
	if _night.returned or not _reach_late or _tour_on or _zoom_step > ZOOM_MEDAL_LAST:
		return
	var here: Vector2 = _site_pos(_night.site)
	var spots: Array[Vector2] = []
	for road in _night.map.roads:
		var a: String = String(road.a)
		var b: String = String(road.b)
		if not (_vis.has(a) and _vis.has(b)):
			continue
		var late_a: bool = String(_reach.get(a, NightMapLogic.REACH_OK)) == NightMapLogic.REACH_LATE
		var late_b: bool = String(_reach.get(b, NightMapLogic.REACH_OK)) == NightMapLogic.REACH_LATE
		if late_a != late_b:
			spots.append((_site_pos(a) + _site_pos(b)) / 2.0)
	spots.sort_custom(func(p: Vector2, q: Vector2) -> bool: return here.distance_squared_to(p) < here.distance_squared_to(q))
	var wide: float = ceilf(NightMapArt.font(15).get_string_size(RANGE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 44.0
	var hud: Array[Rect2] = _hud_rects()
	for at: Vector2 in spots:
		for lift: Vector2 in [Vector2(-wide / 2.0, -48), Vector2(-wide / 2.0, 26), Vector2(16, -11), Vector2(-wide - 16, -11)]:
			var box := Rect2((at + lift).round(), Vector2(wide, 24))
			if map_rect.grow(-8.0).encloses(box) and not _past_ring(at) and not hud.any(func(r: Rect2) -> bool: return r.intersects(box)) and not _covers_medal("", box) and not _tags.any(func(r: Rect2) -> bool: return r.intersects(box)):
				c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.94), NightMapArt.LATE, 2, 4), box)
				c.draw_texture(NightMapArt.glyph("sunrise"), box.position + Vector2(8, 4))
				c.draw_string(NightMapArt.font(15), box.position + Vector2(34, 17), RANGE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffc79a"))
				_tags.append(box)
				return


## 못 가는 까닭이 보일 때만: 왼쪽 아래 확대 줄 위의 작은 범례
func _draw_reach_legend(c: Control) -> void:
	if _view_only or _tour_on or _night.returned or not (_reach_late or (_reach_shut and _zoom_step >= ZOOM_AROUND)):
		return
	var rows: Array[Array] = [["ok", "오늘 밤 다녀올 수 있는 곳"]]
	if _reach_late:
		rows.append(["late", "가면 해 뜨기 전에 못 돌아오는 곳"])
	if _reach_shut:
		rows.append(["shut", "지금은 못 가는 곳"])
	var box := Rect2(Vector2(16, map_rect.end.y - 92.0 - rows.size() * 20.0 - 10.0), Vector2(278, rows.size() * 20.0 + 10.0))
	c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.88), MoonTheme.LINE, 1, 4), box)
	for i in rows.size():
		var mid: Vector2 = box.position + Vector2(16, 15 + i * 20)
		match String(rows[i][0]):
			"ok":
				c.draw_circle(mid, 6.0, NightMapArt.INK)
				c.draw_circle(mid, 4.5, NightMapArt.ROAD_GOLD)
			"late":
				c.draw_texture(NightMapArt.glyph("sunrise"), (mid - Vector2(8, 8)).round())
			"shut":
				_draw_lock(c, mid)
		c.draw_string(NightMapArt.font(15), mid + Vector2(16, 5), String(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MoonTheme.INK if rows[i][0] == "ok" else (Color("ffc79a") if rows[i][0] == "late" else MoonTheme.INK2))


## 작은 자물쇠 (못 가는 자리)
func _draw_lock(c: Control, mid: Vector2) -> void:
	var at: Vector2 = mid.round()
	c.draw_arc(at + Vector2(0, -2), 4.0, PI, TAU, 12, NightMapArt.INK, 5.0)
	c.draw_arc(at + Vector2(0, -2), 4.0, PI, TAU, 12, Color("c6c3d2"), 2.0)
	c.draw_rect(Rect2(at + Vector2(-7, -2), Vector2(14, 11)), NightMapArt.INK)
	c.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(10, 7)), Color("9d99ae"))
	c.draw_rect(Rect2(at + Vector2(-1, 2), Vector2(2, 3)), NightMapArt.INK)


## 늦는 자리의 해 · 못 가는 자리의 자물쇠 (핀 오른쪽 위). 멀리 볼 때는 작은 점
func _draw_reach_mark(c: Control, id: String, pos: Vector2, r: float, close: bool) -> void:
	var state: String = String(_reach.get(id, ""))
	if state == "" or state == NightMapLogic.REACH_OK or id == _night.castle():
		return
	var late: bool = state == NightMapLogic.REACH_LATE
	if not close:
		c.draw_arc(pos, r + 1.0, 0, TAU, 16, NightMapArt.LATE if late else Color("9d99ae"), 1.5)
		return
	var at: Vector2 = pos + Vector2(r + 3.0, -r - 3.0)
	if late:
		c.draw_circle(at, 10.0, NightMapArt.INK)
		c.draw_texture(NightMapArt.glyph("sunrise"), (at - Vector2(8, 8)).round())
	else:
		_draw_lock(c, at)


## 정다각형 (위 꼭짓점부터)
static func _polygon(center: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in sides:
		var ang: float = TAU * i / sides - PI / 2.0
		points.append(center + Vector2(cos(ang), sin(ang)) * radius)
	return points


## 역할 아이콘 (C-117 · C-214 메달): 포탈 거점 (열림 = 금테 · 닫힘 = 회색) · 강한 몹 · 핵심부 (열림 = 붉은 빛 + 왕관 · 잠김 = 어둡게 · 쓰러뜨림 = ✓). 전체 지도에선 핵심부만 원래 크기, 나머지는 절반 (겹치지 않게)
func _draw_mark(c: Control, s: Dictionary, fade: float) -> void:
	var id: String = String(s.id)
	var pos: Vector2 = _site_pos(id)
	var role: String = String(s.get("role", ""))
	var far: bool = _zoom_step >= ZOOM_AROUND  # 둘레 · 전체: 거점과 강적은 절반 크기 (핵심부만 큰 그림, C-309)
	if role == "base":
		_draw_medal(c, "base" if _night.base_open(id) else "base_locked", pos, Color(1, 1, 1, 1.0 if _night.base_open(id) else maxf(fade, 0.85)), far)
		if _night.flags.has(Flags.BASE_READY + id) and _night.can_link(id):  # 마을 일은 풀었고 포탈만 남음 (C-335)
			c.draw_arc(pos, 18.0 if far else 30.0, 0.0, TAU, 40, Color(0.72, 0.5, 1.0, 0.9), 3.0, true)
		return
	if not role in ["core", "elite", "gate"]:
		return
	if role == "core" and String(s.get("realm", "")) != "east" and TerritoryRules.act_off("far_lords") and not _night.visited.has(id):  # 1막에 안 갈 이웃 땅의 주인: 안개에 둠
		return
	var state: String = _night.strong_state(id)
	if state == "slain":
		_draw_done_dot(c, pos, not far)
		return
	var live: bool = state == "open"
	if live:
		_draw_glow(c, pos, 18.0 if far and role != "core" else 34.0, Color(1.0, 0.2, 0.25, 0.45))
	_draw_medal(c, ("lord_" if role == "core" else "strong_") + String(s.get("realm", "")), pos, Color.WHITE if live else Color(0.7, 0.7, 0.8), far and role != "core")
	var crown: Texture2D = NightMapArt.glyph("crown")
	if live and crown != null and not far:
		c.draw_texture(crown, (pos + Vector2(-crown.get_width() / 2.0, -20 - crown.get_height())).round())


## 메달 하나 (small = 절반, 전체 지도의 거점 · 강한 몹). 그림이 없으면 동그라미
func _draw_medal(c: Control, file: String, pos: Vector2, tint: Color = Color.WHITE, small: bool = false) -> void:
	var tex: Texture2D = NightMapArt.medal(file)
	if tex == null:
		c.draw_circle(pos, _radius(), tint.darkened(0.4))
		return
	var side: Vector2 = tex.get_size() * (0.5 if small else 1.0)
	c.draw_texture_rect(tex, Rect2((pos - side / 2.0 + Vector2(0, 1)).round(), side), false, tint)


func _draw_glow(c: Control, pos: Vector2, radius: float, color: Color) -> void:
	c.draw_texture_rect(NightMapArt.glow(), Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## 이 길의 굵기 (지금 확대 단계, px)
func _road_width(a: String, b: String) -> float:
	if _road_kinds.is_empty():
		for road in _night.map.roads:
			_road_kinds[_night.road_key(String(road.a), String(road.b))] = String(road.get("kind", ""))
	return float(ROAD_WIDTH.get(_road_kinds.get(_night.road_key(a, b), ""), ROAD_THIN)) * _by_zoom(ZOOM_ROAD)


## 길이 살짝 휜 만큼 (지도 좌표, 가운데의 어긋남): 자로 그은 줄 대신 걸어 다닌 길처럼. 길마다 늘 같고, 성에 닿는 길과 점선으로 이은 영지 길은 곧음
const ROAD_BEND: float = 0.07


func _bend(a: String, b: String) -> Vector2:
	if a == _night.castle() or b == _night.castle():
		return Vector2.ZERO
	var key: String = _night.road_key(a, b)
	if not _bends.has(key):
		var first: bool = key.begins_with(a + "|")
		var way: Vector2 = (_map_pos(b) - _map_pos(a)) * (1.0 if first else -1.0)
		var roll: float = float(absi(hash(key)) % 1000) / 999.0 * 2.0 - 1.0
		roll = signf(roll) * lerpf(0.35, 1.0, absf(roll))
		_bends[key] = Vector2.ZERO if way.length() > 0.12 else way.orthogonal() * ROAD_BEND * roll
	return _bends[key]


var _bends: Dictionary = {}


## 휜 길 위 0~1 지점
static func _bent(a: Vector2, b: Vector2, off: Vector2, t: float) -> Vector2:
	return a.lerp(b, t) + off * 4.0 * t * (1.0 - t)


## 길들 [끝, 끝, 색, 굵기, 점선, 휜 만큼]: 테두리를 모두 먼저 깔고 그 위에 색 → 위쪽 밝은 줄. 끝은 둥글어서 꺾이는 칸에 틈이 없음
func _draw_roads(c: Control, lines: Array[Array]) -> void:
	var k: float = _by_zoom(ZOOM_ROAD)
	var edge: float = maxf(ROAD_EDGE * k, 1.0)
	var bits: Array[Array] = []
	for line: Array in lines:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		if not map_rect.grow(20.0).intersects(Rect2(a, Vector2.ZERO).expand(b)):  # 화면 밖
			continue
		var off: Vector2 = line[5]
		if not line[4]:
			var parts: int = 1 if off == Vector2.ZERO else clampi(ceili(a.distance_to(b) / 22.0), 4, 12)
			for i in parts:
				bits.append([_bent(a, b, off, float(i) / parts), _bent(a, b, off, float(i + 1) / parts), line[2], line[3], false])
			continue
		var long: float = a.distance_to(b)
		var step: float = (ROAD_DASH.x + ROAD_DASH.y) * k
		var at: float = 0.0
		while at < long:
			bits.append([_bent(a, b, off, at / long), _bent(a, b, off, minf(at + ROAD_DASH.x * k, long) / long), line[2], line[3], true])
			at += step
	for bit: Array in bits:
		if not bit[4] and (bit[2] as Color).a < 1.0:  # 이어진 길은 비치지 않게 (끝이 겹친 자리만 진해지지 않음): 흐린 만큼 어둡게
			bit[2] = Color(NightMapArt.INK.lerp(bit[2], 0.4 + 0.6 * (bit[2] as Color).a), 1.0)
		var ink := Color(NightMapArt.INK, (bit[2] as Color).a)
		if bit[4]:
			var out: Vector2 = ((bit[1] as Vector2) - (bit[0] as Vector2)).normalized() * edge
			c.draw_line((bit[0] as Vector2) - out, (bit[1] as Vector2) + out, ink, float(bit[3]) + edge * 2.0)
		else:
			c.draw_line(bit[0], bit[1], ink, float(bit[3]) + edge * 2.0)
			c.draw_circle(bit[0], float(bit[3]) / 2.0 + edge, ink)
			c.draw_circle(bit[1], float(bit[3]) / 2.0 + edge, ink)
	for bit: Array in bits:
		c.draw_line(bit[0], bit[1], bit[2], bit[3])
		if not bit[4]:
			c.draw_circle(bit[0], float(bit[3]) / 2.0, bit[2])
			c.draw_circle(bit[1], float(bit[3]) / 2.0, bit[2])
	for bit: Array in bits:
		var shine: float = roundf(float(bit[3]) * 0.2)
		if shine < 1.0:
			continue
		var side: Vector2 = ((bit[1] as Vector2) - (bit[0] as Vector2)).normalized().orthogonal() * (float(bit[3]) - shine) / 2.0
		if side.y > 0.0 or (side.y == 0.0 and side.x > 0.0):
			side = -side
		c.draw_line((bit[0] as Vector2) + side, (bit[1] as Vector2) + side, (bit[2] as Color).lightened(0.3), shine)


## 이름표 (C-214): 핵심부는 늘, 강한 몹 · 종족 마을은 안개가 걷히면 (전체 지도에선 핵심부만). 이름은 지도 데이터에서
func _draw_name_tags(c: Control) -> void:
	for s in _night.map.sites:
		var id: String = String(s.id)
		if not _night.site_marked(id) or not _night.prologue_site(id) or _pass_of(id) != _pass:
			continue
		var text: String = ""
		match String(s.get("role", "")):
			"core":
				text = String(((_night.map.finale as Dictionary).get(String(s.get("realm", "")), {}) as Dictionary).get("lord", ""))
			"elite", "gate":
				text = String(((_night.map.strong as Dictionary).get(id, {}) as Dictionary).get("name", "")) if _shown(id) and not _full_map and _night.strong_state(id) != "slain" else ""  # 끝낸 곳은 점만 (C-320)
			"base":
				text = String(s.get("name", "")) if _shown(id) and String(s.get("village", "")) != "" and not _full_map else ""
		if text == "":
			continue
		var width: float = ceilf(NightMapArt.font(15).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 12.0
		var strong: bool = String(s.role) != "base" and _night.strong_state(id) != "slain"
		var crowned: bool = strong and _night.strong_state(id) == "open" and _zoom_step < ZOOM_AROUND
		var box: Rect2 = _tag_box(id, Vector2(width, 22), crowned)
		if _run != null and _run.in_act2() and _hud_rects().any(func(r: Rect2) -> bool: return r.intersects(box)):  # 떠 있는 창 밑으로 삐져나오지 않게
			continue
		if not map_rect.intersects(box):
			continue
		c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.88), MoonTheme.BLOOD if strong else MoonTheme.INK3, 1, 0), box)
		c.draw_string(NightMapArt.font(15), box.position + Vector2(0, 16), text, HORIZONTAL_ALIGNMENT_CENTER, width, 15, MoonTheme.INK if strong else MoonTheme.INK2)


## 이름표 자리 (C-309): 아래 → 위 (왕관이 있으면 왕관 위) → 오른쪽 → 왼쪽 가운데 다른 자리의 메달 칸을 안 덮고 화면 안에 드는 첫 자리. 다 겹치면 아래
func _tag_box(id: String, size: Vector2, crowned: bool = false) -> Rect2:
	var pos: Vector2 = _site_pos(id)
	var up: float = 38.0 + (14.0 if crowned else 0.0)
	var spots: Array[Vector2] = [
		pos + Vector2(-size.x / 2.0, 20),
		pos + Vector2(-size.x / 2.0, -up),
		pos + Vector2(MEDAL_BOX.x / 2.0 + 4.0, -size.y / 2.0),
		pos + Vector2(-MEDAL_BOX.x / 2.0 - 4.0 - size.x, -size.y / 2.0),
		pos + Vector2(-size.x - 6.0, 22.0), pos + Vector2(6.0, 22.0), pos + Vector2(-size.x - 6.0, -up), pos + Vector2(6.0, -up),
	]
	return _free_box(id, spots, size)


## 이번에 그린 이름표 칸 (서로 안 겹치게). _draw_map이 매번 비움
var _tags: Array[Rect2] = []


## 지도 위에 떠 있는 판들 (이름표가 밑에 깔리지 않게)
func _hud_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for child: Node in get_children():
		var box := child as Control
		if box != null and box.visible and box != _map_view and box.size.x < map_rect.size.x * 0.6 and (box is Container or box is Button or box is LordLevel or box == _zoom_name):
			out.append(Rect2(box.position, box.size).grow(3.0))
	return out


## spots 가운데 다른 자리의 메달 칸 (영주가 선 자리 포함)과 안 겹치고 화면 안에 드는 첫 칸. 없으면 화면 안에 드는 첫 칸, 그것도 없으면 첫 칸
func _free_box(id: String, spots: Array[Vector2], size: Vector2) -> Rect2:
	var view: Rect2 = map_rect.grow(-2.0)
	var fallback: Rect2 = Rect2(spots[0].round(), size)
	var found_inside: bool = false
	var hud: Array[Rect2] = _hud_rects()
	for spot: Vector2 in spots:
		var box := Rect2(spot.round(), size)
		if not view.encloses(box) or hud.any(func(r: Rect2) -> bool: return r.intersects(box)):
			continue
		if not found_inside:
			fallback = box
			found_inside = true
		if not _covers_medal(id, box) and not _tags.any(func(r: Rect2) -> bool: return r.intersects(box)):
			_tags.append(box)
			return box
	_tags.append(fallback)
	return fallback


## box가 보이는 다른 자리의 메달 칸을 덮나 (둘레 · 전체에선 점이라 반지름만큼)
func _covers_medal(id: String, box: Rect2) -> bool:
	var cell: Vector2 = MEDAL_BOX if _zoom_step <= ZOOM_MEDAL_LAST else Vector2.ONE * _radius() * 2.0
	var reach: Rect2 = box.grow_individual(cell.x / 2.0, cell.y / 2.0, cell.x / 2.0, cell.y / 2.0)
	for s in _night.map.sites:
		var other: String = String(s.id)
		if other == id or String(s.get("role", "")) == "castle":
			continue
		if not (_shown(other) or other == _night.site or (_night.site_marked(other) and _night.prologue_site(other))):
			continue
		if reach.has_point(_site_pos(other)):
			return true
	return false


## 남작군 ⚑ (C-134): 동 줄기 위 금빛 태양 깃발 (안개 속이어도). 성까지 n칸 이하면 빨강
func _draw_baron_flag(c: Control) -> void:
	var at: String = _night.baron_site()
	if at == "":
		return
	var pos: Vector2 = _site_pos(at)
	var r: float = maxf(_radius(), 6.0)
	var near: bool = int(_night.baron.get("k", 99)) <= _night.rules.baron_near
	var cloth: Color = Color(0.85, 0.15, 0.12) if near else Color(0.95, 0.75, 0.2)
	var top: Vector2 = pos + Vector2(r * 0.9, -r * 2.6)
	c.draw_line(top, pos + Vector2(r * 0.9, r * 0.2), Color(0.25, 0.2, 0.15), 2.0)
	c.draw_colored_polygon(PackedVector2Array([top, top + Vector2(r * 1.6, r * 0.5), top + Vector2(0, r * 1.0)]), cloth)
	c.draw_circle(top + Vector2(r * 0.55, r * 0.5), r * 0.22, Color(1.0, 0.95, 0.6))


## 발자국 (C-119): 다음 흔적이 있는 쪽 줄기 칸 (보이는 자리만)
func _draw_footprints(c: Control) -> void:
	for id in _night.footprint_sites():
		if _vis.has(id):
			c.draw_string(NightMapArt.font(15), _site_pos(id) + Vector2(_radius() * 0.6, -_radius() * 0.9), "👣", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(_radius() * 1.1), 9), Color(1.0, 0.85, 0.5, 0.95))


## 자리 하나: 지금 자리 · 갈 수 있는 이웃은 밝게, 나머지는 흐리게 (C-085). 멀리 볼수록 (둘레 · 전체 지도) 점으로 줄여 그림
func _draw_site(c: Control, s: Dictionary, near: Array[String]) -> void:
	var id: String = String(s.id)
	var pos: Vector2 = _site_pos(id)
	var role: String = String(s.get("role", ""))
	var r: float = _radius()
	var close: bool = _zoom_step <= ZOOM_MEDAL_LAST
	var ring: Color = Color(1, 1, 1, 0.9) if id == _hover else (Color(1.0, 0.9, 0.5, 0.9) if near.has(id) else Color(1, 1, 1, 0.2))
	if id == _selected:
		ring = Color(1.0, 0.85, 0.3)
	var pin: Dictionary = _night.pin_at(id)
	var spent: bool = pin.is_empty() and (bool(Dictionary(_night.pins.get(id, {})).get("done", false)) or _night.spent_site(id))  # 끝낸 핀 · 끝난 칸 (C-306): 회색 ✓
	if near.has(id) and role != "castle":  # 갈 수 있는 곳: 금색 빛 (C-214)
		_draw_glow(c, pos, r + (4.0 if _full_map else 13.0), NightMapArt.RING)
	if _night.flags.has(Flags.HELD + id):  # 확보한 길 (C-174 ④): 영지 색 옅은 깃발 점
		var flag_col: Color = ((NightMapData.REALMS as Dictionary).get(String(s.get("realm", "")), {}) as Dictionary).get("color", Color(0.8, 0.8, 0.8))
		c.draw_line(pos + Vector2(r * 0.6, 0), pos + Vector2(r * 0.6, -r * 1.6), Color(flag_col.lightened(0.4), 0.6), 1.0)
		c.draw_circle(pos + Vector2(r * 0.6 + 2.5, -r * 1.4), maxf(r * 0.3, 1.5), Color(flag_col.lightened(0.4), 0.6))
	if String(s.get("kind", "")) == "hidden":  # 숨은 자리 (C-176): 보라 ? · 깨면 회색
		var hid: String = _night.hidden_id_of(id)
		var cleared: bool = _night.flags.has(Flags.CLEARED + hid)
		var col: Color = Color(0.45, 0.45, 0.48) if cleared else HIDDEN_COLOR
		c.draw_circle(pos, maxf(r - 2.0, 2.5), col)
		if _zoom_step <= ZOOM_AROUND:
			c.draw_string(NightMapArt.font(13), pos + Vector2(-r, 5), "✓" if cleared else "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, Color.BLACK)
		c.draw_arc(pos, r, 0, TAU, 24, ring, 1.5)
		return
	if role == "castle":
		if near.has(id) or id == _hover or id == _selected:  # 성은 배경 그림에 있음: 갈 수 있으면 둘레 금색
			c.draw_rect(_castle_rect().grow(3.0), ring, false, 2.0)
	elif _night.site_marked(id):
		_draw_mark(c, s, 1.0)
	else:
		if pin.is_empty() and not spent:  # 빈 자리: 가 본 곳 금색 점 · 아직이면 회색 점
			var dot: float = 4.0 if close else 2.0
			c.draw_circle(pos, dot + 1.5, NightMapArt.INK)
			c.draw_circle(pos, dot, NightMapArt.ROAD_GOLD if _night.site_seen(id) else Color("8d86a3"))
			if close:
				c.draw_circle(pos, 1.5, NightMapArt.INK)
	var lane: bool = pin.has("lane") and not bool((pin.lane as Dictionary).get("taken", false))
	var bright: bool = _view_only or near.has(id) or id == _hover or id == _selected or id == _night.site or id == _goal_at or lane
	var plain: bool = not bright and NightMapLogic.LANE_KINDS.has(String(pin.get("kind", ""))) and not pin.has("oath_rescue") and not pin.has("prep") and not pin.has("side") and not _errand_marks.has(id)  # 이름 없는 무리는 점으로 물러남
	if role != "castle" and (near.has(id) or id == _hover or id == _selected):
		c.draw_arc(pos, r + _by_zoom(ZOOM_RING), 0, TAU, 32, ring, 1.0 if _full_map else 2.0)
	if id == _night.home_site and role != "castle" and close:  # 포탈 출전 자리
		c.draw_string(NightMapArt.font(15), pos + Vector2(-14, -r - 8), "출전", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.85, 0.5))
	# 이름 · 🌅 · 해골 · 이동 시간 · 피 양은 마우스 상자 · 핀 창으로 (C-116)
	if pin.is_empty():
		if not _night.site_marked(id) and role != "castle" and spent:  # 끝낸 핀 · 끝난 칸: 회색 ✓ (끝난 칸은 1막 내내, C-306)
			_draw_done_dot(c, pos, close)
		return
	if _night.site_marked(id) and not _night.is_battle_pin(pin):
		return
	var kind: String = String(pin.kind)
	if not _night.site_marked(id):  # 그림은 다섯 종류, 상태는 밝기로 (C-320)
		if plain:  # 이름 없는 무리: 옆길 · 목표보다 눈에 띄지 않게 작고 흐린 점
			var speck: float = 4.0 if close else 2.0
			c.draw_circle(pos, speck + 1.5, Color(NightMapArt.INK, 0.8))
			c.draw_circle(pos, speck, Color(GROUP_COLORS.get(NightMapLogic.PIN_GROUPS.get(kind, "mystery"), Color.GRAY), 0.5))
		elif close:
			_draw_medal(c, NightMapArt.pin_medal(kind, _night.is_battle_pin(pin)), pos, Color.WHITE if bright else FAR_TINT)
		else:
			c.draw_circle(pos, maxf(r - 1.0, 2.5), NightMapArt.INK)
			c.draw_circle(pos, maxf(r - 2.0, 2.0), Color(GROUP_COLORS.get(NightMapLogic.PIN_GROUPS.get(kind, "mystery"), Color.GRAY), 1.0 if bright else 0.55))
	if lane:
		_draw_lane(c, id, pin.lane, pos, r, close)
	if _errand_marks.has(id):
		_draw_errand(c, pos, r, close)
	if not close:
		return
	if _night.errand_note(id) != "":  # 세바스가 낮에 손을 써 둔 자리: 작은 종
		var bell: Texture2D = PixelArt.texture("ui", "bell_mark")  # 들고 있는 그림 (그리다가 놓으면 흰 네모가 됨)
		c.draw_texture_rect(bell, Rect2(pos + Vector2(r - 6.0, -r - 14.0), Vector2(24, 24)), false)
	if pin.has("oath_rescue") and not _tour_on:  # 구할 사람의 얼굴 (C-259). 세바스가 가리키는 동안엔 이름표가 그 자리에
		var face: Texture2D = DarkHud.tex("ally/face_" + String(pin.oath_rescue))
		if face != null:
			var side: float = SITE_RADIUS * 2.0
			var frame: Rect2 = _free_box(id, [pos + Vector2(-side / 2.0, -SITE_RADIUS - side - 6.0), pos + Vector2(-side / 2.0, SITE_RADIUS + 8.0)], Vector2(side, side))  # 위 → 아래, 옆 칸을 안 덮는 쪽 (C-309)
			c.draw_rect(frame.grow(2.0), NightMapArt.INK)
			c.draw_texture_rect(face, frame, false)
			c.draw_rect(frame, NightMapArt.RING, false, 2.0)


## 오늘 밤의 옆길: 은빛 고리 두 겹 + 이름 · 보상 이름표 (멀리서도 고리는 보임)
func _draw_lane(c: Control, id: String, row: Dictionary, pos: Vector2, r: float, close: bool) -> void:
	var far: float = r + (9.0 if close else 4.0)  # 은빛 모서리 넷: 갈 수 있는 곳 · 목표의 둥근 고리와 모양부터 다르게
	var arm: float = 9.0 if close else 4.0
	for side: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner: Vector2 = (pos + side * far).round()
		var hook := PackedVector2Array([corner - Vector2(side.x * arm, 0), corner, corner - Vector2(0, side.y * arm)])
		c.draw_polyline(hook, NightMapArt.INK, 6.0 if close else 4.0)
		c.draw_polyline(hook, MoonTheme.SILVER, 2.0)
	if not close or _tour_on:
		return
	var font: Font = NightMapArt.font(15)
	var blood: bool = int(row.blood) > 0
	var icon: Texture2D = NightMapArt.glyph("drop" if blood else "bag")
	var icon_w: float = 20.0 if icon != null else 0.0
	var name_w: float = font.get_string_size(String(row.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var text_w: float = font.get_string_size(String(row.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + icon_w
	var size := Vector2(ceilf(maxf(name_w, text_w)) + 18.0, 44.0)
	var box: Rect2 = _free_box(id, [pos + Vector2(-size.x / 2.0, far + 6.0), pos + Vector2(-size.x / 2.0, -far - 6.0 - size.y), pos + Vector2(far + 6.0, -size.y / 2.0), pos + Vector2(-far - 6.0 - size.x, -size.y / 2.0),
		pos + Vector2(-size.x + 8.0, far + 30.0), pos + Vector2(-8.0, far + 30.0), pos + Vector2(-size.x / 2.0, far + 54.0)], size)
	c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.93), MoonTheme.SILVER, 1, 0), box)
	c.draw_string(font, box.position + Vector2(9, 18), String(row.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MoonTheme.SILVER_HI)
	if icon != null:  # 보상: 피 = 핏방울 · 그 밖 = 자루 (색을 못 가려도 읽히게)
		c.draw_texture_rect(icon, Rect2(box.position + Vector2(8, 23), Vector2(16, 16)), false)
	c.draw_string(font, box.position + Vector2(9 + icon_w, 37), String(row.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MoonTheme.BLOOD_HI if blood else GameTheme.GOLD)


## 받은 의뢰를 할 수 있는 자리: 왼쪽 위의 두루마리 (연두 테)
func _draw_errand(c: Control, pos: Vector2, r: float, close: bool) -> void:
	var half: float = 13.0 if close else (10.0 if not _full_map else 7.0)
	var at: Vector2 = (pos + Vector2(-r - half * 0.5, -r - half * 0.5)).round()
	c.draw_circle(at, half + 2.0, NightMapArt.INK)
	c.draw_circle(at, half, ERRAND_COLOR)
	var tex: Texture2D = NightMapArt.glyph("scroll")
	if tex != null and not _full_map:
		c.draw_texture_rect(tex, Rect2(at - Vector2.ONE * roundf(half * 0.7), Vector2.ONE * roundf(half * 0.7) * 2.0), false)


const ERRAND_COLOR: Color = Color("4f7d4a")
## 의뢰 자리 → 의뢰 제목들 (_sync_errands가 채움)
var _errand_marks: Dictionary = {}
var _errand_key: int = 0


## 의뢰 표시를 다시 셈: 자리나 잡은 수 · 모은 것이 바뀌었을 때만
func _sync_errands() -> void:
	var key: int = _night.quests.state_key()
	if key == _errand_key:
		return
	_errand_key = key
	_errand_marks = _night.quests.marks()


## 끝낸 곳 (C-306 · C-332): 회색 ✓
func _draw_done_dot(c: Control, pos: Vector2, close: bool) -> void:
	var r: float = _radius()  # 회색 동그라미 + ✓ (C-332): 핀과 같은 크기, 길 점 · 안 간 칸과 헷갈리지 않게
	c.draw_circle(pos, maxf(r - 1.0, 3.5), NightMapArt.INK)
	c.draw_circle(pos, maxf(r - 2.5, 2.5), Color("9a98a3"))
	if close:
		c.draw_string(NightMapArt.font(13), pos + Vector2(-r, 5), "✓", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, Color("2a2833"))


## 목표 자리 (C-320): 동료 구출 → 메인 퀘스트 → 결전 준비 → 고정한 서브. 보이는 곳 하나만 ("" = 없음)
func goal_site() -> String:
	goal_far = false
	_goal_real = ""
	for start: String in ["★", "♥", "◆"]:  # ◇ 옆길 · ✦ 이웃 영지 이야기는 목표가 아님 (제 이름표가 있음). 메인이 먼저 (C-325): 못 구한 동료가 남아 있어도 그날의 메인을 가리킴
		for row: Dictionary in quest_rows():
			var at: String = String(row.at)
			if not String(row.text).begins_with(start) or at == "" or at == _night.site or not _night.site_open(at) or not _night.prologue_site(at):
				continue
			if _shown(at) or _night.site_marked(at):
				_goal_real = at
				return at
			if _night.way_point(at) != "":  # 아직 안개 속: 가는 길에서 보이는 가장 먼 칸에
				goal_far = true
				_goal_real = at
				return _night.way_point(at)
	return ""


## 금빛 길이 이어질 자리: 「오늘 밤 갈 곳」에서 고른 길, 없으면 메인 (goal_site)
func _way_site() -> String:
	var at: String = NightTodo.picked(_night)
	if at != "" and (at == _night.site or _main_leads() or not _night.site_open(at) or not quest_rows().any(func(row: Dictionary) -> bool: return String(row.at) == at)):  # 닿았거나 끝난 일: 다시 메인
		NightTodo.pick(_night, "")
		at = ""
	if at == "":
		return goal_site()
	goal_far = not (_shown(at) or _night.site_marked(at))
	_goal_real = at
	return _night.way_point(at) if goal_far else at


## 서장 동안은 메인이 이끎 (다른 길을 못 고름)
func _main_leads() -> bool:
	return _run.opening.active() and _run.quests.stage(_night.flags) == 1


## 목표 이름표의 글과 작은 ★ 자리
func _sync_goal_name() -> void:
	_goal_name = ""
	_goal_lane = false
	_star_sites = []
	var picked: String = NightTodo.picked(_night)
	for row: Dictionary in quest_rows():
		var at: String = String(row.at)
		if at == "":
			continue
		if _goal_name == "" and at == _goal_real:
			_goal_name = ("★ " if String(row.kind) == "main" else "") + String(row.name)
			_goal_lane = String(row.kind) == "lane" and _shown(at)
		if String(row.kind) == "left" or (String(row.kind) == "main" and picked != ""):
			_star_sites.append(at)
	if _goal_arrow != null:
		_goal_arrow.text = "고른 길" if picked != "" else "★ 메인"


## 「오늘 밤 갈 곳」 카드를 누름: 그곳이 고른 길이 됨 (메인 카드 = 메인으로 되돌림). 지도가 그 자리를 잠깐 보여 줌
func _choose_way(card: Dictionary) -> void:
	var at: String = String(card.at)
	NightTodo.see(_night)
	if String(card.kind) == "main":
		NightTodo.pick(_night, "")
	elif at != _night.site and not _main_leads():
		if _night.guide_way(at).is_empty():
			var why: String = _night.move_block_reason(at)
			_add_log("%s: %s" % [String(card.title), why if why != "" and not why.begins_with("먼 자리") else "아직 길이 막혀 있습니다"])
		else:
			NightTodo.pick(_night, at)
	_refresh()
	show_site(at)


## 길 안내를 그리나: 미리보기 · 가리키는 중 · 살펴보는 중엔 그쪽 길이 먼저
func _guide_on() -> bool:
	return not _guide.is_empty() and not _view_only and not _tour_on and not _night.returned and _preview_to == ""


## 고른 길 (없으면 메인)의 자리까지 금빛 길 (보이는 데까지)
func _draw_guide(c: Control) -> void:
	if not _guide_on():
		return
	var p: Array = _guide.path
	var way: Array[Array] = []
	for i in p.size() - 1:
		var a: String = String(p[i])
		var b: String = String(p[i + 1])
		if not (_shown(a) and _shown(b)) or maxi(_pass_of(a), _pass_of(b)) >= 0:
			continue
		var ends: PackedVector2Array = _road_ends(a, b)
		_draw_soft_line(c, ends, _bend(a, b) * _span(), _road_width(a, b) + 12.0 * _by_zoom(ZOOM_ROAD))
		way.append([ends[0], ends[1], NightMapArt.GUIDE, _road_width(a, b) + ROAD_NEAR * _by_zoom(ZOOM_ROAD), false, _bend(a, b) * _span()])
	_draw_roads(c, way)


## 금빛 길 둘레의 옅은 빛
func _draw_soft_line(c: Control, ends: PackedVector2Array, off: Vector2, wide: float) -> void:
	var points := PackedVector2Array()
	for i in 9:
		points.append(_bent(ends[0], ends[1], off, i / 8.0))
	c.draw_polyline(points, Color(NightMapArt.GUIDE, 0.22), wide)


## 금빛 길 위를 목표 쪽으로 흐르는 화살 (가벼운 겹)
func _draw_guide_steps(c: Control) -> void:
	if not _guide_on() or _fly_to != "":
		return
	var p: Array = _guide.path
	var k: float = _by_zoom(ZOOM_ROAD)
	for i in p.size() - 1:
		var a: String = String(p[i])
		var b: String = String(p[i + 1])
		if not (_shown(a) and _shown(b)):
			break
		var ends: PackedVector2Array = _road_ends(a, b)
		var off: Vector2 = _bend(a, b) * _span()
		var long: float = ends[0].distance_to(ends[1])
		var gap: float = 42.0 * k
		var r: float = _radius() + 6.0
		var at: float = r + fmod(_goal_clock / 1.6, 1.0) * gap
		while at < long - r:
			var here: Vector2 = _bent(ends[0], ends[1], off, at / long)
			var way: Vector2 = (_bent(ends[0], ends[1], off, minf(at + 4.0, long) / long) - here).normalized()
			var side: Vector2 = way.orthogonal()
			c.draw_polyline(PackedVector2Array([here - way * 4.0 * k + side * 4.0 * k, here + way * 3.0 * k, here - way * 4.0 * k - side * 4.0 * k]), Color(0.5, 0.26, 0.04, 0.85), maxf(2.0 * k, 1.5))
			at += gap


## 처음 가는 길 (NightMapLogic.first_way): 살펴보는 자리 (없으면 목표)까지 가 본 길이 없을 때 먼저 누를 옆 칸에 작은 고리
func _draw_first_step(c: Control) -> void:
	if _fly_to != "" or _tour_on or _night.returned:
		return
	var next: String = String(_night.first_way(_selected).get("next", "")) if _selected != "" else _goal_next
	if next == "":
		return
	var wave: float = _goal_clock / 1.6
	c.draw_arc(_site_pos(next), _radius() + (2.0 if _full_map else 6.0) + wave * 4.0, 0, TAU, 32, Color(NightMapArt.RING, 1.0 - wave * 0.6), 2.0)


## 목표 (C-320): 하나만 뛰는 고리와 이름표
func _draw_lamp_pins(c: Control) -> void:
	for id: String in _night.pins:  # 2막: 아직 안 훔친 이웃의 등
		if String(_night.pins[id].kind) != "lamp" or _night.pin_at(id).is_empty():
			continue
		var tex: Texture2D = FrontierCards.lamp_art(_night.site_realm(id))
		var box: Vector2 = FrontierCards.LAMP_CELL * (1.0 if _full_map else 2.0)
		var at: Vector2 = _site_pos(id)
		_draw_glow(c, at, box.y * 0.9, Color(1.0, 0.8, 0.4, 0.7))
		c.draw_texture_rect(tex, Rect2((at - box / 2.0).round(), box), false)


func _draw_goal(c: Control) -> void:
	if not _goal_shown():
		return
	var pos: Vector2 = _site_pos(_goal_at)
	c.draw_arc(pos, _radius() + (5.0 if _full_map else 9.0), 0, TAU, 32, NightMapArt.RING, 2.0)  # 퍼지는 고리는 draw_pulse
	var box: Rect2 = _goal_box()
	if not map_rect.encloses(box):
		return
	c.draw_style_box(MoonTheme.box(Color(MoonTheme.PARCH2, 0.92), NightMapArt.RING, 1, 0), box)
	c.draw_string(NightMapArt.font(15), box.position + Vector2(0, 16), _goal_text(), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, NightMapArt.RING)


## 전체 지도: 그림의 네 변을 어둠으로 흐려 양옆 땅과 이어지게
func _draw_map_edge(c: Control) -> void:
	if _night.ringed and _run != null and _run.in_act2():  # 안개가 화면 끝까지 이어져 흐릴 변이 없음
		return
	var land := Rect2(_origin(), Vector2.ONE * _span())
	var dark := Color(NightMapArt.OUTSIDE, 1.0)
	var clear := Color(NightMapArt.OUTSIDE, 0.0)
	const SOFT: float = 90.0
	for side: Array in [[land.position.x, -1.0], [land.position.x, 1.0], [land.end.x, -1.0], [land.end.x, 1.0]]:
		var x: float = side[0]
		var far: float = x + SOFT * float(side[1])
		c.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(far, 0), Vector2(far, size.y), Vector2(x, size.y)]), PackedColorArray([dark, clear, clear, dark]))
	for side: Array in [[land.position.y, -1.0], [land.end.y, 1.0]]:
		c.draw_rect(Rect2(land.position.x, minf(side[0], side[0] + SOFT * float(side[1])), land.size.x, SOFT), dark)


## 확대 단계 이름 칸의 폭
const ZOOM_NAME_W: float = 76.0
## 목표 이름표의 글 (_fill_quests가 정함): 「★ 메인 퀘스트 제목」 또는 고른 곳의 이름
var _goal_name: String = ""
## 고른 곳에 옆길 이름표 (이름 · 보상)가 따로 있음
var _goal_lane: bool = false
## 작은 ★을 붙일 자리: 아직 남은 메인 (다른 길을 고른 동안에는 지금 메인도)
var _star_sites: Array[String] = []


func _goal_text() -> String:
	if _goal_lane and not _full_map:
		return "고른 길"
	return _goal_name + " · 이쪽" if goal_far else _goal_name


## 남은 메인 퀘스트의 자리: 오른쪽 위의 작은 ★
func _draw_stars(c: Control) -> void:
	for at: String in _star_sites:
		if at == _goal_at or not (_shown(at) or _night.site_marked(at)):
			continue
		var half: float = 8.0 if _full_map else 11.0
		var pos: Vector2 = (_site_pos(at) + Vector2(_radius() + half * 0.4, -_radius() - half * 0.4)).round()
		c.draw_circle(pos, half + 2.0, NightMapArt.INK)
		c.draw_circle(pos, half, Color("5a4520"))
		var star := PackedVector2Array()
		for i in 10:
			star.append(pos + Vector2.UP.rotated(TAU * i / 10.0) * half * (0.85 if i % 2 == 0 else 0.38))
		c.draw_colored_polygon(star, NightMapArt.GUIDE)


## 목표의 진짜 자리 (안개 속일 수도, goal_site가 같이 정함) · 거기까지의 길 (NightMapLogic.guide_way, {} = 없음)
var _goal_real: String = ""
var _guide: Dictionary = {}
## 목표가 아직 안개 속이라 길목을 가리키는 중
var goal_far: bool = false


func _goal_shown() -> bool:
	return _goal_at != "" and _goal_at != _night.site and not _tour_on and not _night.returned


## 목표 이름표 칸
func _goal_box() -> Rect2:
	var pos: Vector2 = _site_pos(_goal_at)
	var r: float = _radius() + (5.0 if _full_map else 9.0)
	var width: float = ceilf(NightMapArt.font(15).get_string_size(_goal_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x) + 12.0
	var below: bool = _night.pin_at(_goal_at).has("oath_rescue") or _night.strong_state(_goal_at) == "open"  # 위에 얼굴 · 왕관이 있으면 아래로
	var box := Rect2((pos + Vector2(-width / 2.0, r + 6.0 if below else -r - 24.0)).round(), Vector2(width, 22))
	if below and _night.site_marked(_goal_at):  # 이름표 아래로
		box.position.y = roundf(pos.y + 40.0)
	return box


func _draw_lord(c: Control) -> void:
	var pos: Vector2 = _origin() + _lord_map_pos() * _span()
	_draw_glow(c, pos, 14.0 if _full_map else 30.0, Color(0.7, 0.5, 1.0))  # 발밑 보랏빛 (C-214)
	if _portal_t >= 0.0:
		var ring: float = (0.5 if _full_map else 1.0) * (8.0 + 34.0 * _portal_t)
		c.draw_arc(pos, ring, 0, TAU, 40, Color(0.78, 0.55, 1.0, 1.0 - 0.6 * _portal_t), 3.0)
	var tex: Texture2D = PixelArt.character("lord")
	if tex != null:
		c.draw_texture_rect(tex, Rect2((pos + Vector2(-13.5, -30) * (0.5 if _full_map else 1.0)).round(), Vector2(27, 36) * (0.5 if _full_map else 1.0)), false)
	else:
		c.draw_rect(Rect2(pos + Vector2(-8, -30), Vector2(16, 16)), Color(0.8, 0.12, 0.25))
	if _core_line != "" and not _full_map:
		_draw_core(c, pos)


## 꺾은선 위 0~1 지점
static func _along(points: PackedVector2Array, t: float, bends: PackedVector2Array = PackedVector2Array()) -> Vector2:
	var total: float = 0.0
	for i in points.size() - 1:
		total += points[i].distance_to(points[i + 1])
	var want: float = total * t
	for i in points.size() - 1:
		var seg: float = points[i].distance_to(points[i + 1])
		if want <= seg or i == points.size() - 2:
			return _bent(points[i], points[i + 1], bends[i] if i < bends.size() else Vector2.ZERO, clampf(want / maxf(seg, 0.00001), 0.0, 1.0))
		want -= seg
	return points[-1]


# ── HUD ───────────────────────────────────────────────

func _build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	theme = NightMapArt.theme()
	bg.color = NightMapArt.OUTSIDE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	add_child(bg)
	var far := TextureRect.new()  # 전체 지도의 양옆: 같은 땅을 크게 · 어둡게 깔아 검은 띠가 안 남게
	far.name = "FarLand"
	far.texture = NightMapArt.background()
	far.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	far.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	far.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	far.modulate = Color(0.2, 0.23, 0.38)
	far.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	far.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(far)
	_mask = NightMapArt.Mask.new()  # 배경 그림 + 구름 (C-214)
	add_child(_mask)
	_open_mask = NightMapArt.Mask.new()
	add_child(_open_mask)
	_range = NightMapArt.RangeMask.new()
	add_child(_range)
	_clouds = NightClouds.new()
	_clouds.stepped.connect(_paint_clouds)
	_clouds.settled.connect(_clouds_settled)
	add_child(_clouds)
	var ground_clip := Control.new()  # 확대하면 화면보다 크니 잘라서
	ground_clip.name = "GroundClip"
	ground_clip.clip_contents = true
	ground_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground_clip)
	_ground_clip = ground_clip
	_ground = NightMapArt.Ground.new(_mask.get_texture(), _open_mask.get_texture())
	ground_clip.add_child(_ground)
	_map_view = MapView.new()
	_map_view.name = "MapView"
	_map_view.scene = self
	_map_view.clip_contents = true
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_view)
	for i in NightClouds.SLOTS:
		var fresh := FreshView.new()
		fresh.name = "FreshView%d" % i
		fresh.scene = self
		fresh.slot = i
		fresh.clip_contents = true
		fresh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fresh)
		_fresh_views.append(fresh)
	_pulse_view = PulseView.new()
	_pulse_view.name = "PulseView"
	_pulse_view.scene = self
	_pulse_view.clip_contents = true
	_pulse_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pulse_view)
	_goal_arrow = GoalArrow.new()
	_goal_arrow.visible = false
	_goal_arrow.pressed.connect(func() -> void: show_site(_goal_real))
	add_child(_goal_arrow)
	_build_lord_card()
	_build_clock()
	_build_quests()
	_build_home_row()
	_build_log()
	# 눈에 띄는 큰 단추 (C-306): 서 있는 자리에서 할 일이 싸움이 아닐 때 (흔적을 살핀다 등) 지도 가운데에 금색으로
	_here_button = Button.new()
	_here_button.name = "HereAct"
	_here_button.visible = false
	_here_button.focus_mode = Control.FOCUS_NONE
	_here_button.custom_minimum_size = Vector2(300, 54)
	NightMapArt.set_font(_here_button, 20)
	for look: Array in [["normal", MoonTheme.PARCH], ["hover", MoonTheme.BUTTON_ON], ["pressed", MoonTheme.BUTTON_ON]]:
		_here_button.add_theme_stylebox_override(look[0], MoonTheme.box(look[1], HERE_GOLD, 3, 12))
	_here_button.add_theme_color_override("font_color", HERE_GOLD)
	_here_button.pressed.connect(func() -> void: _press_option(_here_option))
	add_child(_here_button)
	# 왼쪽 아래 구석 (늘): 영주 레벨 패 (C-144). 밤엔 상태창이 없어 누르면 아무것도 안 함
	_level_badge = LordLevel.new()
	_level_badge.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_level_badge.size = _level_badge.custom_minimum_size
	add_child(_level_badge)
	# 레벨 패 바로 위: 확대 줄 [-] [+] 단계 이름 [내 자리] (C-309)
	var zoom_tip: String = "휠로도 확대 · 축소, 끌기 · WASD = 옮겨 보기"
	_zoom_out = _zoom_button("ZoomOut", "-", zoom_tip, func() -> void:
		if not _view_locked():
			_set_zoom(_zoom_step + 1))
	_zoom_in = _zoom_button("ZoomIn", "+", zoom_tip, func() -> void:
		if not _view_locked():
			_set_zoom(_zoom_step - 1))
	_zoom_name = Label.new()
	_zoom_name.name = "ZoomName"
	_zoom_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NightMapArt.set_font(_zoom_name, 15)
	_zoom_name.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_zoom_name.add_theme_color_override("font_outline_color", NightMapArt.INK)
	_zoom_name.add_theme_constant_override("outline_size", 4)
	_zoom_name.add_theme_stylebox_override("normal", MoonTheme.box(Color(MoonTheme.PARCH2, 0.88), MoonTheme.LINE, 1, 0.0))
	_zoom_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_zoom_name.custom_minimum_size = Vector2(ZOOM_NAME_W, 28)
	add_child(_zoom_name)
	_zoom_home = _zoom_button("ZoomHome", "내 자리", "영주가 있는 곳으로 [Home]", func() -> void:
		if not _view_locked():
			_look_home())
	_zoom_home.size = Vector2(60, 28)
	_sync_zoom_ui()
	# 화면 위 가운데 (시계 알약 아래): 테스트 자동 사냥 중 (C-177, F9)
	_test_label = Label.new()
	_test_label.name = "TestAutoLine"
	_test_label.text = "🧪 자동 사냥 중 — F9로 끔"
	_test_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	_test_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_test_label.add_theme_constant_override("outline_size", 4)
	_test_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_test_label.size = Vector2(300, 20)
	_test_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_test_label.visible = false
	add_child(_test_label)
	_place_ui()


## 왼쪽 위 영주 판 (C-214): 초상 (레벨) · 이름 · 피 · 짐 · 날과 그 밤 일
func _build_lord_card() -> void:
	# 왼쪽 위 영주 판 (C-214): 초상 (레벨) · 이름 · 피 · 짐 · 날과 그 밤 일 (자세한 숫자는 마우스를 대면)
	var card := _panel(0.94)
	card.name = "LordCard"
	card.position = Vector2(10, 8)
	add_child(card)
	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card.add_child(card_row)
	_portrait = NightMapArt.Portrait.new()
	card_row.add_child(_portrait)
	var card_box := VBoxContainer.new()
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_box.add_theme_constant_override("separation", 4)
	card_row.add_child(card_box)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	card_box.add_child(name_row)
	var lord_name := Label.new()
	lord_name.text = "미라벨"
	NightMapArt.set_font(lord_name, 15)
	name_row.add_child(lord_name)
	_blood_label = _count_label(name_row, "drop", MoonTheme.BLOOD_HI)
	_bag_label = _count_label(name_row, "bag", Color("f0dca8"))
	_info = Label.new()
	_info.name = "NightInfo"
	_info.mouse_filter = Control.MOUSE_FILTER_STOP
	NightMapArt.set_font(_info, 15)
	_info.add_theme_color_override("font_color", MoonTheme.INK2)
	card_box.add_child(_info)
	_fear = FearGauge.new(64.0, 13)
	card_box.add_child(_fear)


## 위 가운데 시계 판: 시계 · 해 뜨기까지 · 성까지 + 시간 칸
func _build_clock() -> void:
	# 위 가운데 시계 판: 시계 · 해 뜨기까지 · 성까지 + 시간 칸
	_pill = _panel(0.94)
	_pill.name = "ClockPill"
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pill)
	var pill_box := VBoxContainer.new()
	pill_box.add_theme_constant_override("separation", 2)
	pill_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(pill_box)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 10)
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_box.add_child(pill_row)
	pill_row.add_child(_glyph_rect("moon"))
	_clock = Label.new()
	NightMapArt.set_font(_clock, 24)
	pill_row.add_child(_clock)
	var pill_lines := VBoxContainer.new()
	pill_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	pill_lines.add_theme_constant_override("separation", 2)
	pill_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.add_child(pill_lines)
	_until_dawn = Label.new()
	_until_dawn.name = "UntilDawn"
	NightMapArt.set_font(_until_dawn, 15)
	pill_lines.add_child(_until_dawn)
	_home = Label.new()
	NightMapArt.set_font(_home, 15)
	pill_lines.add_child(_home)
	_hour_bar = NightMapArt.HourBar.new()
	pill_box.add_child(_hour_bar)


## 오른쪽 위: 할 일 줄 + 「✦ n」, 그 아래 핀 창 (있을 때만)
func _build_quests() -> void:
	# 오른쪽 위: 할 일 줄 (★ · 고정 ✦ · ⚠) + 「✦ n」, 그 아래 핀 창 (있을 때만)
	_quest_button = Button.new()
	_quest_button.name = "QuestButton"
	_quest_button.toggle_mode = true
	_quest_button.focus_mode = Control.FOCUS_NONE
	_quest_button.custom_minimum_size = Vector2(0, 30)
	_quest_button.clip_text = true
	_quest_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_quest_button.visible = false
	_quest_button.toggled.connect(_toggle_todo)
	add_child(_quest_button)
	_pin_fold = Button.new()
	_pin_fold.name = "PinFold"
	_pin_fold.focus_mode = Control.FOCUS_NONE
	_pin_fold.visible = false
	_pin_fold.pressed.connect(_toggle_pin)
	add_child(_pin_fold)
	var side := VBoxContainer.new()
	side.name = "SidePanels"
	_side_panels = side
	side.custom_minimum_size = Vector2(330, 0)
	side.add_theme_constant_override("separation", 6)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(side)
	side.minimum_size_changed.connect(side.reset_size)
	_todo = NightTodo.new()
	_todo.chosen.connect(_choose_way)
	side.add_child(_todo)
	_pin_panel = _panel(0.94)
	_pin_panel.name = "PinPanel"
	_pin_panel.visible = false
	side.add_child(_pin_panel)
	_pin_box = VBoxContainer.new()
	_pin_box.name = "PinBox"
	_pin_box.custom_minimum_size = Vector2(306, 0)
	_pin_box.add_theme_constant_override("separation", 6)
	_pin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pin_scroll = ScrollContainer.new()
	_pin_scroll.name = "PinScroll"
	_pin_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pin_scroll.add_child(_pin_box)
	_pin_panel.add_child(_pin_scroll)
	_pin_box.minimum_size_changed.connect(_fit_pin)
	_pin_panel.visibility_changed.connect(_sync_todo)


## 오른쪽 아래 [귀환 n분] · 그 위 줄 (시체 꾸미기)
func _build_home_row() -> void:
	# 오른쪽 아래 (늘, C-214): [귀환 n분]
	_bar = HBoxContainer.new()
	_bar.name = "NightBar"
	_bar.add_theme_constant_override("separation", 8)
	add_child(_bar)
	_home_button = _button(_bar, "Home", _go_home)
	_home_button.custom_minimum_size = Vector2(72, 72)
	NightMapArt.set_font(_home_button, 15)
	_home_button.icon = NightMapArt.glyph("home")
	_home_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	_home_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home_button.add_theme_constant_override("h_separation", 2)
	for look: Array in [["normal", MoonTheme.PARCH, MoonTheme.SILVER], ["hover", MoonTheme.BUTTON_ON, MoonTheme.SILVER_HI], ["pressed", MoonTheme.BUTTON_ON, MoonTheme.SILVER_HI]]:
		_home_button.add_theme_stylebox_override(look[0], MoonTheme.box(look[1], look[2], 2, 8, 36))
	# 그 위 줄 (있을 때만): 시체 꾸미기
	_extra = HBoxContainer.new()
	_extra.name = "NightExtra"
	_extra.add_theme_constant_override("separation", 8)
	add_child(_extra)
	_fake_button = _button(_extra, "FakeHunt", func() -> void:  # 가짜 뱀파이어 사냥 (C-057)
		if _night.fake_hunt():
			_add_log("시체를 꾸몄다. 내일 마을에 「뱀파이어를 잡았다」는 소문이 돌 것이다.")
		_after_action())
	_fake_button.text = "시체를 꾸민다 (+1시간)"
	_fake_button.tooltip_text = "가짜 뱀파이어 사냥: 내일 새벽 의심 −20 (수배면 −10). 밤 1번 · 7일에 2번"


## 아래 가운데 한 줄 알림 · 기록 창 · 메뉴 · 기록 단추
func _build_log() -> void:
	# 아래 가운데 한 줄 알림 (새 기록 한 줄, 4초) · 오른쪽 아래 구석 기록 ≡
	_toast = Label.new()
	_toast.name = "NightToast"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_stylebox_override("normal", MoonTheme.talk(6.0))
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_toast.add_theme_constant_override("outline_size", 4)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)
	_log_panel = _panel(0.94)
	_log_panel.name = "LogPanel"
	_log_panel.visible = false
	add_child(_log_panel)
	var log_box := VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 4)
	_log_panel.add_child(log_box)
	_log = RichTextLabel.new()
	_log.name = "NightLog"
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.custom_minimum_size = Vector2(524, 170)
	log_box.add_child(_log)
	var legend := Label.new()
	legend.text = _legend()
	legend.custom_minimum_size = Vector2(524, 0)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	NightMapArt.set_font(legend, 15)
	legend.add_theme_color_override("font_color", MoonTheme.INK2)
	log_box.add_child(_legend_icons())
	log_box.add_child(legend)
	var menu := Button.new()  # 일시정지 메뉴 (C-207, Esc와 같음): 기록 ≡ 왼쪽
	menu.name = "PauseButton"
	menu.icon = NightMapArt.glyph("menu")
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_theme_stylebox_override("normal", MoonTheme.box(Color(MoonTheme.PARCH, 0.94), MoonTheme.SILVER, 2, 6))
	menu.tooltip_text = "메뉴 [Esc]: 저장 · 불러오기 · 설정 · 나가기"
	menu.focus_mode = Control.FOCUS_NONE
	menu.custom_minimum_size = Vector2(36, 36)
	_menu_button = menu
	menu.pressed.connect(open_menu)
	add_child(menu)
	_log_button = Button.new()
	_log_button.name = "LogButton"
	_log_button.icon = NightMapArt.glyph("book")
	_log_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log_button.add_theme_stylebox_override("normal", MoonTheme.box(Color(MoonTheme.PARCH, 0.94), MoonTheme.SILVER, 2, 6))
	_log_button.tooltip_text = "기록 · 범례"
	_log_button.toggle_mode = true
	_log_button.focus_mode = Control.FOCUS_NONE
	_log_button.custom_minimum_size = Vector2(36, 36)
	_log_button.toggled.connect(func(on: bool) -> void:
		_log_panel.visible = on
		_toast.visible = not on)  # 기록 창이 열려 있으면 한 줄 알림은 숨김
	add_child(_log_button)


## 창 크기에 맞춰 지도와 구석에 붙는 것들을 놓음 (C-268). 시계 알약 · 아래 버튼 줄은 _refresh가 놓음
func _place_ui() -> void:
	map_rect = Rect2(Vector2.ZERO, get_viewport_rect().size.max(BASE_SIZE))
	for view: Control in [_ground_clip, _map_view, _pulse_view] + _fresh_views:
		view.position = map_rect.position
		view.size = map_rect.size
	_side_panels.position = Vector2(map_rect.end.x - 10 - 330, SIDE_TOP)
	_place_toast()
	_log_panel.position = Vector2(map_rect.end.x - 16 - 548, map_rect.end.y - 90 - 330)
	_menu_button.position = Vector2(map_rect.end.x - 10 - 36 - 42, map_rect.end.y - 10 - 36)
	_log_button.position = Vector2(map_rect.end.x - 10 - 36, map_rect.end.y - 10 - 36)
	_here_button.position = Vector2(roundf((map_rect.size.x - 300.0) / 2.0), roundf(map_rect.size.y / 2.0) + 62.0)
	_level_badge.position = Vector2(16, map_rect.end.y - 8 - 40)
	if _zoom_out != null:  # 확대 줄 (C-309): 레벨 패 바로 위
		var y: float = map_rect.end.y - 8 - 40 - 6 - 28
		_zoom_out.position = Vector2(16, y)
		_zoom_in.position = Vector2(16 + 28 + 4, y)
		_zoom_name.position = Vector2(16 + 28 * 2 + 8, y)
		_zoom_home.position = Vector2(16 + 28 * 2 + 12 + ZOOM_NAME_W, y)
	_test_label.position = Vector2(map_rect.size.x / 2.0 - 150.0, 84)


func _zoom_button(node_name: String, text: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(28, 28)
	NightMapArt.set_font(b, 15)
	MoonTheme.style_button(b)
	b.pressed.connect(on_press)
	add_child(b)
	return b


## 하는 도중에 창 크기를 바꿈 (전체 화면 ↔ 창)
func _on_window_resized() -> void:
	if not is_inside_tree():
		return
	_place_ui()
	_refresh()


## 달밤의 성채 판 (MoonTheme, 은색 테두리)
func _panel(alpha: float) -> PanelContainer:
	var panel := PanelContainer.new()
	var style: StyleBoxFlat = MoonTheme.window(alpha, 8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.shadow_size = 0
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _glyph_rect(file: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = NightMapArt.glyph(file)
	rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## 아이콘 + 숫자 (피 · 짐)
func _count_label(parent: Node, file: String, color: Color) -> Label:
	parent.add_child(_glyph_rect(file))
	var label := Label.new()
	NightMapArt.set_font(label, 15)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


## 범례 아이콘 줄 (C-214): 메달 + 뜻
func _legend_icons() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size = Vector2(524, 0)
	flow.add_theme_constant_override("h_separation", 10)
	for entry: Array in [["battle", "전투"], ["elite", "강적"], ["gather", "채집"], ["mystery", "사건"], ["people", "사람"], ["base", "포탈 거점"], ["base_locked", "닫힌 거점"]]:
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = NightMapArt.medal(entry[0])
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var word := Label.new()
		word.text = entry[1]
		NightMapArt.set_font(word, 15)
		row.add_child(word)
		flow.add_child(row)
	return flow


## 빛나는 포탈을 안 누르고 떠나려 함 (C-335, 작은 마을 · 자리마다 한 번): 물어봤으면 true. 종족 마을은 마을 화면의 [마을을 나간다]에서
func _ask_link(leave: Callable) -> bool:
	if GameStore.now.test_auto or _night.village_id(_night.site) != "" or not _night.take_link_reminder(_night.site):
		return false
	ConfirmBox.ask("포탈을 잇지 않고 떠나시겠습니까?", ["세바스: 「눌러 두시면 돌아가실 때 걷지 않으셔도 됩니다.」"], leave, Callable(), {"yes_text": "그냥 떠난다", "no_text": "남는다"})
	return true


## [귀환] · R · 성 누르기 → 확인 창 (C-071 ⑧): 도착 시각. by_castle = 지도의 성을 눌렀을 때만 포탈로 가는 줄이 붙음
func _go_home(by_castle: bool = false) -> void:
	_close_instant()
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or ConfirmBox.is_open():
		return
	if _night.instant_asking():  # 무리가 앞을 막음: 눌러도 아무 일 없던 것을 말로
		_add_log("무리가 앞을 막고 있다. 싸우거나, 싸우지 않고 이겨야 지나간다")
		return
	if _night.choice_asking():  # 꼭 골라야 하는 이벤트 앞 (C-310): 확인 창 대신 안내 한 줄
		_add_log(_night.choice_line())
		return
	if _ask_link(_go_home.bind(by_castle)):
		return
	var at: String = _night.nearest_home(_night.site)
	var notes: Array[String] = []
	if at != "" and at != _night.castle():  # 마을 포탈로 돌아가는 길을 미리 알림
		var town: String = String(_night.map.site(at).name)
		notes.append("%s의 포탈을 지나 바로 성으로 갑니다" % town if at == _night.site else "%s까지 간 뒤 그 마을의 포탈로 성에 갑니다" % town)
	notes.append("도착 %s · 남은 밤은 빨리 감습니다" % _night.clock_text(_night.minutes + _night.home_minutes()))
	if _night.home_late():
		notes.append("🌅 " + _night.late_note(_night.minutes + _night.home_minutes()))
	var walk: Button = _portal_walk_button() if by_castle else null
	ConfirmBox.ask("오늘 밤 사냥을 끝내고 성으로 돌아가시겠습니까?", notes, _go_home_now, Callable(), {"after": [walk]} if walk != null else {})


func _go_home_now() -> void:
	if _fly_to != "" or _night.returned or _night.is_waiting_battle() or _instant_open:
		return
	if _night.home_targets().has(_night.site):  # 성 · 열린 거점에 서 있으면 바로
		_night.go_home()
		_after_action()
		return
	_fly_back()


func _button(parent: Node, node_name: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(150, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(on_press)
	parent.add_child(button)
	return button


func _refresh() -> void:
	if _night == null or _clock == null:
		return
	_test_label.visible = GameStore.now.test_auto
	_opening_tick()  # 서장 (C-139)
	_main_tick()  # 새 이야기의 장 제목 · 세바스 한 줄 (C-321)
	_update_visible()
	_clock.text = _night.clock_text()
	_clock.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if _night.is_warning() else MoonTheme.SILVER_HI)
	_until_dawn.text = "해 뜨기까지 %s" % NightMapLogic.duration_text(maxi(_night.night_length - _night.minutes, 0))
	_hour_bar.show_time(_night.minutes, _night.night_length, _night.clock_text(_night.night_length))
	var home: int = _night.home_minutes()
	var late: bool = _night.home_late()
	var home_at: String = _night.nearest_home(_night.site)
	_home.text = "%s까지 %s → %s 도착%s" % ["성" if home_at == _night.castle() else "%s 포탈" % String(_night.map.site(home_at).get("name", "거점")), NightMapLogic.duration_text(home), _night.clock_text(_night.minutes + home), "  (해가 뜬다!)" if late else ""]
	_home.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3) if late else Color(0.8, 0.9, 1.0))
	_pill.reset_size()
	_pill.position = Vector2(roundf((map_rect.size.x - _pill.size.x) / 2.0), 8)
	# 왼쪽 위 작은 줄: 날 · 피 · 짐 · 👁 · 연쇄 · 반격 예고. 자세한 건 툴팁 (지도 이름 · 오늘 얻은 것 · 파티)
	var parts: PackedStringArray = []
	var carried: int = 0
	for key: String in _night.loot:
		if key != "exp" and int(_night.loot[key]) != 0:
			parts.append("%s %d" % [_night.item_name(key), _night.loot[key]])
			if key != "blood":
				carried += int(_night.loot[key])
	_blood_label.text = str(_night.blood_left())
	_bag_label.text = str(carried)
	_portrait.level = int(_run.levels.get("lord", 1))
	_info.text = "%d일 밤%s%s" % [_night.day, " · 👁 +%d" % _night.suspicion if _night.suspicion > 0 else "",
		"  · " + _run.defense.counter_text() if _run.defense.counter_text() != "" else ""]
	var tip: PackedStringArray = ["%d일 밤 · %s" % [_night.day, _night.map.display_name], "영지 피 %d" % _night.blood_left(),
		"오늘 얻은 것: " + (" · ".join(parts) if not parts.is_empty() else "—")]
	if _night.suspicion > 0:
		tip.append("내일 의심 +%d" % _night.suspicion)
	for unit in _run.tonight_party():
		var data: UnitData = unit.at_level(_run.levels.get(unit.id, 1))
		var status: String = "부상" if _run.injured.has(unit.id) else "HP %d/%d" % [_run.carried_hp(data), data.max_hp]
		var tired: String = "" if unit.is_lord else "  피로 %d" % _run.fatigue.get(unit.id, 0)
		tip.append("%s Lv%d  %s%s" % [data.display_name, data.level, status, tired])
	_info.tooltip_text = "\n".join(tip)
	_fear.visible = _run.territory != null
	if _fear.visible:
		_fear.show_town(_run.territory)
	_level_badge.show_run(_run)
	var cam_was: Vector2 = _clamped(_cam_at())
	_goal_at = _way_site()
	_sync_goal_name()
	_guide = _night.guide_way(_goal_real) if _goal_real != "" else {}
	_goal_next = String(_night.first_way(_goal_at).get("next", "")) if _goal_at != "" else ""
	_fill_quests()
	if not _look_on and not _tour_on and _fly_to == "" and is_instance_valid(_ground):  # 목표 칸이 바뀌어 지도가 밀릴 때도 미끄러지듯
		_cam_off += cam_was - _clamped(_cam_at())
	for at: String in _vis:  # 처음 ⚔ 조우 핀이 보임 (C-141)
		if String(((_night.pins as Dictionary).get(at, {}) as Dictionary).get("kind", "")) == "side" and String((_night.pins[at] as Dictionary).get("event", "")) != "":
			GameStore.now.first("first_night_encounter")
			break
	_home_button.text = "귀환\n%s" % NightMapLogic.duration_text(home)
	_light_home()
	_fake_button.visible = _night.fake_hunt_site != "" and not _night.fake_hunt_done
	_bar.reset_size()
	_bar.position = Vector2(map_rect.end.x - 10 - 36 - 42 - 8 - _bar.size.x, map_rect.end.y - 8 - _bar.size.y)
	_extra.visible = _fake_button.visible
	_extra.reset_size()
	_extra.position = Vector2(roundf((map_rect.size.x - _extra.size.x) / 2.0), map_rect.end.y - 8 - 34 - 6 - _extra.size.y)
	var now: int = (_night.start_clock + _night.minutes) % (24 * 60)
	if now >= 5 * 60 and now < 12 * 60 and not _night.returned:  # 처음 05:00 (C-061)
		GameStore.now.first("first_dawn", "Home")
	_redraw()


## 기록 한 줄: 기록 창 (≡)에 쌓고, 아래 가운데 한 줄 알림으로 4초 (C-116)
func _add_log(text: String) -> void:
	if _log == null or text == "":
		return
	_log.append_text(text + "\n")
	_toast.text = _plain(text)
	_place_toast()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(4.0 + 2.0 * _toast.text.count("\n"))
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)


## 한 줄 알림: 글 폭만큼의 판을 아래 가운데에 (길면 두 줄)
func _place_toast() -> void:
	var most: float = map_rect.size.x - 420.0
	var wide: float = 0.0
	for line: String in _toast.text.split("\n"):
		wide = maxf(wide, NightMapArt.font(15).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 28.0)
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide > most else TextServer.AUTOWRAP_OFF
	_toast.custom_minimum_size.x = minf(wide, most)
	_toast.size = Vector2(minf(wide, most), 0)
	_toast.position = Vector2(roundf(map_rect.get_center().x - minf(wide, most) / 2.0), map_rect.end.y - 96.0 - (20.0 if wide > most else 0.0) - 20.0 * _toast.text.count("\n"))


## [color=…] 같은 꾸밈 표시를 뺀 글
static func _plain(text: String) -> String:
	var re := RegEx.new()
	re.compile("\\[/?[a-z]+[^\\]]*\\]")
	return re.sub(text, "", true)


## 할 일 전부 (글만, 한 줄에 하나): ★ 큰 목표 → ♥ 구출 → ◆ 결전 준비 → ✦ 서브 → ⚠
func quest_lines() -> String:
	return "\n".join(quest_rows().map(func(r: Dictionary) -> String: return String(r.text)))


## [{text, at, kind, name, gain?, note?, wait?}] at = 누르면 갈 자리 ("" = 없음) · kind = NightTodo 묶음 · name = 제목만 · gain = 얻는 것
func quest_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _run == null or _run.territory == null or _run.quests == null:
		return out
	var q: QuestLog = _run.quests
	var main: String = q.main_line(_night.flags, true)
	var star: Dictionary = q.main_now(_night.flags, true) if q.stage(_night.flags) >= 2 else {}  # ★과 같은 줄은 아래에서 뺌 (C-321)
	var star_who: String = String((star.get("row", {}) as Dictionary).get("who", ""))
	if main != "":
		var main_at: String = q.main_site(_night.flags)
		for info: Dictionary in _night.oath_rescues:  # ★이 구출 단계면 그 사람이 있는 자리
			if star_who != "" and String(info.named) == star_who and String(_night.pin_at(String(info.site)).get("oath_rescue", "")) != "":
				main_at = String(info.site)
		if String((star.get("row", {}) as Dictionary).get("id", star.get("id", ""))) == "c1d":  # 6일 「수상한 상자」가 놓인 자리
			for at: String in _night.pins:
				if String((_night.pins[at] as Dictionary).get("kind", "")) == "trap_box" and not bool((_night.pins[at] as Dictionary).get("done", false)):
					main_at = at
		if bool(star.get("wait", false)):  # 할 일을 끝냈으면 더 사냥할 까닭을 (QuestLog.wait_line)
			main = q.wait_line(main, _night.loot, _night.sus.spy and not _night.sus.fought.has("east"))
		out.append({"text": "★ " + main, "at": main_at, "wait": bool(star.get("wait", false)), "kind": "main", "name": _main_name(main, star)})
	for info: Dictionary in _night.oath_rescues:  # 동료 구출 (C-259)
		if String(_night.pin_at(String(info.site)).get("oath_rescue", "")) != "" and String(info.named) != star_who:
			out.append({"text": "♥ %s 구하기 (%s쪽)" % [String(info.name), String(((NightMapData.REALMS as Dictionary).get(_night.site_realm(String(info.site)), {}) as Dictionary).get("name", "")).left(1)], "at": String(info.site), "kind": "rescue", "name": "%s 구하기" % String(info.name)})
	var lanes: Dictionary = _night.pins_maker.lanes()
	for at: String in lanes:  # 오늘 밤의 옆길 둘
		out.append({"text": "◇ %s — %s (%s쪽)" % [String(lanes[at].name), String(lanes[at].text), String(((NightMapData.REALMS as Dictionary).get(_night.site_realm(at), {}) as Dictionary).get("name", "")).left(1)], "at": at, "kind": "lane", "name": String(lanes[at].name), "gain": String(lanes[at].text)})
	for at: String in _night.pins:  # 결전 준비 (C-260)
		if (_night.pins[at] as Dictionary).has("prep") and not bool((_night.pins[at] as Dictionary).get("done", false)) and not (String(star.get("id", "")) == "c2c" and String(_night.pins[at].prep) == "powder"):
			out.append({"text": "◆ %s: %s (%s쪽)" % ["결전 준비" if String(_night.pins[at].prep) == "powder" else "옆길", String(_night.pins[at].title), String(((NightMapData.REALMS as Dictionary).get(_night.site_realm(at), {}) as Dictionary).get("name", "")).left(1)], "at": at, "kind": "prep", "name": String(_night.pins[at].title), "gain": "결전 준비" if String(_night.pins[at].prep) == "powder" else ""})
	for errand: Dictionary in _night.quests.rows:  # 받은 의뢰: 접어 두어도 보임
		var places: Array[String] = _night.quests.sites(errand) if not _night.quests.done(errand) else ([] as Array[String])  # 괄호가 없으면 as가 식 전체에 걸림
		var asked: QuestData = QuestBoard.data(String(errand.id).trim_prefix("sq_b_"))  # 게시판 의뢰가 아니면 (동료의 부탁) null
		out.append({"text": "✦ " + _night.quests.line(errand), "at": places[0] if not places.is_empty() else "", "note": _night.quests.where(errand), "kind": "errand", "name": _night.quests.line(errand), "gain": QuestBoard.reward_text(asked) if asked != null else ""})
	var shown: Array[String] = q.pinned_ids().filter(func(id: String) -> bool: return not _is_errand(id))
	for id: String in q.active_ids():
		if not shown.has(id) and not _is_errand(id):
			shown.append(id)
	for id: String in shown:
		var sites: Array[String] = _side_sites(id)
		out.append({"text": _side_line(id), "at": sites[0] if not sites.is_empty() else "", "kind": "side" if not sites.is_empty() else "know", "name": _side_line(id).trim_prefix("✦ ")})
	var threat: Dictionary = q.threat()
	if not threat.is_empty():
		out.append({"text": String(threat.text), "at": "", "kind": "know", "name": String(threat.text)})
	if _run.baron_front.baron_text() != "" and String(threat.get("kind", "")) != "baron":  # 남작군 ⚑ (C-134)
		out.append({"text": "⚑ " + _run.baron_front.baron_text() + ("" if _run.baron_front.baron_waiting(_night.day) else " — 오늘 밤 영지를 넓히면 멈춤"), "at": "", "kind": "know", "name": "⚑ " + _run.baron_front.baron_text()})
	var left: int = 1 if main != "" else 0  # 아직 남은 메인 (자리가 있고 위에 안 나온 것만): ★ 바로 아래
	for row: Dictionary in q.main_leftovers(_night.flags, true):
		var at: String = String(row.get("at", ""))
		if bool(row.opening) or at == "" or out.any(func(r: Dictionary) -> bool: return String(r.at) == at):
			continue
		out.insert(left, {"text": "남은 메인 · %s — %s" % [String(row.title), String(row.goal)], "at": at, "kind": "left", "name": String(row.title)})
		left += 1
	return out


## ★ 줄의 제목만 (「장부에 오르기」). 오늘 할 일을 끝냈으면 그 말
func _main_name(line: String, star: Dictionary) -> String:
	if bool(star.get("wait", false)):
		return "오늘 할 일 끝"
	return String(star.get("title", "")) if String(star.get("title", "")) != "" else line.get_slice(" — ", 0).trim_prefix("서장 · ")


## 밤 의뢰 줄로 이미 나온 일인가
func _is_errand(id: String) -> bool:
	return _night.quests.rows.any(func(row: Dictionary) -> bool: return String(row.id) == id)


const SIDE_TOP: float = 44.0
## 접은 「오늘 밤 갈 곳」 단추의 너비
const FOLDED: float = 34.0


## 오른쪽 위 「오늘 밤 갈 곳」: 접으면 작은 네모 단추 하나 (제목 · 어느 쪽 몇 칸은 마우스를 올리면), 펴면 카드 목록
func _fill_quests() -> void:
	_sync_errands()
	var rows: Array[Dictionary] = quest_rows()
	var urgent: bool = rows.any(func(r: Dictionary) -> bool: return String(r.text).begins_with("⚠"))
	_quest_button.visible = not rows.is_empty()
	_quest_button.set_meta("urgent", urgent)
	_quest_button.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45) if urgent else MoonTheme.SILVER_HI)
	_sync_todo()


## 접힘 · 펴짐을 지금 사정에 맞춤: 핀 창이 떠 있으면 접힘, 밤 시작엔 펴지고 하나 고르거나 첫 이동에서 접힘 (직접 접고 편 것이 먼저)
func _sync_todo() -> void:
	if _todo == null or _night == null or not is_inside_tree():
		return
	var rows: Array[Dictionary] = quest_rows()
	var pin_up: bool = _pin_panel.visible or _todo_over or _pin_folded
	var open: bool = not rows.is_empty() and (_todo_over if pin_up else NightTodo.wants_open(_night, _night.minutes == 0 and _fly_to == ""))
	_quest_button.set_pressed_no_signal(open)
	_quest_button.text = "접기 ▲" if open else ("!" if bool(_quest_button.get_meta("urgent", false)) else "★")
	_quest_button.tooltip_text = "오늘 밤 갈 곳을 접습니다" if open else "오늘 밤 갈 곳: %s\n누르면 펼칩니다" % _todo_head(rows)
	var wide: float = 90.0 if open else FOLDED
	_quest_button.size = Vector2(wide, 30)
	_quest_button.position = Vector2(map_rect.end.x - 10 - wide, 8)
	_pin_fold.visible = _pin_folded or (_pin_panel.visible and not _pin_panel.top_level)
	_pin_fold.text = "창 ▼" if _pin_folded else "창 접기 ▲"
	_pin_fold.tooltip_text = "접어 둔 창을 다시 폅니다" if _pin_folded else "이 창을 접고 뒤의 지도를 봅니다"
	_pin_fold.size = Vector2(56.0 if _pin_folded else 100.0, 30)
	_pin_fold.position = Vector2((_quest_button.position.x - 6.0 if _quest_button.visible else map_rect.end.x - 10.0) - _pin_fold.size.x, 8)
	_todo.visible = open
	_todo.set_tallest(_side_room())
	if open:
		_todo.show_cards(_todo_cards(rows))


func _toggle_todo(on: bool) -> void:
	if _pin_panel.visible or _todo_over or _pin_folded:  # 마을 창 위에서는 잠깐만 바꿔 봄
		_todo_over = on
		_pin_panel.visible = not on and not _pin_folded
	else:
		NightTodo.fold = NightTodo.Fold.OPEN if on else NightTodo.Fold.CLOSED
	_sync_todo()
	_redraw()


## 오른쪽 핀 창을 접고 폄: 접으면 오른쪽 위 지도가 드러나 누를 수 있음
func _toggle_pin() -> void:
	_pin_folded = not _pin_folded
	_todo_over = false
	_pin_panel.visible = not _pin_folded
	_sync_todo()
	_redraw()


## 오른쪽 판의 안쪽이 쓸 수 있는 높이: [귀환] 단추 위까지 (판 테두리를 뺌)
func _side_room() -> float:
	return map_rect.end.y - 8.0 - maxf(_bar.size.y, 108.0) - 10.0 - SIDE_TOP - 18.0


func _fit_pin() -> void:
	NightTodo.fit_scroll(_pin_scroll, _pin_box, INF if _pin_panel.top_level else _side_room())


## 접힌 한 줄: 지금 가는 곳의 이름 · 어느 쪽 몇 칸
func _todo_head(rows: Array[Dictionary]) -> String:
	var at: String = NightTodo.picked(_night)
	var row: Dictionary = {} if rows.is_empty() else rows[0]
	for r: Dictionary in rows:
		if at != "" and String(r.at) == at:
			row = r
			break
	if row.is_empty():
		return ""
	var title: String = ("★ " if String(row.kind) == "main" else "") + String(row.name)
	var way: String = _way_short(String(row.at))
	return title if way == "" or bool(row.get("wait", false)) else "%s · %s" % [title, way]


## 「남쪽 4칸」 · 「여기」 ("" = 자리 없음)
func _way_short(at: String) -> String:
	if at == "":
		return ""
	if at == _night.site:
		return "여기"
	var way: Dictionary = _night.guide_way(at)
	var land: String = String(((NightMapData.REALMS as Dictionary).get(_night.site_realm(at), {}) as Dictionary).get("name", "")).left(1)
	var side: String = "성" if at == _night.castle() else land + "쪽"
	return side if way.is_empty() else "%s %d칸" % [side, (way.path as Array).size() - 1]


func _todo_cards(rows: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var picked: String = NightTodo.picked(_night)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var at: String = String(row.at)
		var lines: Array[Array] = []
		if String(row.kind) in ["main", "left"]:
			var goal: String = String(row.text).get_slice(" — ", 1) if String(row.text).contains(" — ") else (String(row.text).trim_prefix("★ ") if bool(row.get("wait", false)) else "")
			if goal != "":
				lines.append(["QuestGoal", goal, MoonTheme.SILVER_HI])
		if String(row.kind) == "main":
			for line: Array in _guide_lines(row):
				lines.append(["GuideLine", line[0], line[1]])
		elif at != "":
			lines.append(_way_line(at))
		if String(row.get("note", "")) != "" and at == "":
			lines.append(["ErrandNote", String(row.note), Color("b9d6a4")])
		if String(row.get("gain", "")) != "":
			lines.append(["QuestGain", "얻는 것: " + String(row.gain) if String(row.kind) != "prep" else String(row.gain), Color("e8c98a")])
		out.append({"index": i, "kind": String(row.kind), "title": String(row.name), "lines": lines, "at": at,
			"on": at != "" and (at == picked if picked != "" else String(row.kind) == "main"),
			"tip": "누르면 메인 퀘스트로 길이 이어집니다" if String(row.kind) == "main" else "누르면 그리로 길이 이어집니다"})
	return out


## 카드의 길 한 줄: 「남쪽 4칸 · 23:30 도착」 (해 뜬 뒤에 돌아오면 붉게)
func _way_line(at: String) -> Array:
	var way: Dictionary = _night.guide_way(at)
	if at == _night.site:
		return ["QuestWay", "바로 여기입니다", NightMapArt.GUIDE]
	if way.is_empty():
		return ["QuestWay", "%s · 아직 길이 막혀 있습니다" % _way_short(at), NightMapArt.LATE]
	var words: String = "%s · %s 도착" % [_way_short(at), _night.clock_text(_night.minutes + int(way.minutes))]
	return ["QuestWay", words + " · 해 뜨기 전에 못 돌아옵니다", NightMapArt.LATE] if bool(way.late) else ["QuestWay", words, SAFE_COLOR]


func _small_line(node_name: String, text: String, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(286, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NightMapArt.set_font(l, 15)
	l.add_theme_color_override("font_color", color)
	return l


const SAFE_COLOR: Color = Color("9fe0b4")


## 지금 할 일 아래의 길 안내 [[글, 색]…]: 몇 칸 · 몇 시에 닿나 · 해 뜨기 전에 다녀올 수 있나
func _guide_lines(row: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	if _night.returned or not String(row.text).begins_with("★"):
		return out
	if bool(row.get("wait", false)):
		out.append(["오늘 할 일 끝. 더 사냥하거나 성으로 돌아가십시오", SAFE_COLOR])
		return out
	var at: String = String(row.at)
	if at == "":
		return out
	if at == _night.site:
		out.append(["바로 여기입니다", NightMapArt.GUIDE])
		return out
	var way: Dictionary = _night.guide_way(at)
	if way.is_empty():
		var why: String = _night.move_block_reason(at)
		out.append([why if why != "" and not why.begins_with("먼 자리") else "아직 길이 막혀 있습니다", NightMapArt.LATE])
		return out
	out.append(["%d칸 · %s 뒤 %s 도착" % [(way.path as Array).size() - 1, NightMapLogic.duration_text(int(way.minutes)), _night.clock_text(_night.minutes + int(way.minutes))], MoonTheme.SILVER_HI])
	if bool(way.late):
		out.append(["지금 가면 해 뜨기 전에 못 돌아옵니다", NightMapArt.LATE])
	else:
		out.append(["돌아오면 %s · 해 뜨기 전입니다" % _night.clock_text(_night.minutes + int(way.minutes) + int(way.back)), SAFE_COLOR])
	return out


## 목표가 화면 밖일 때 가장자리의 화살표. 누르면 지도가 그리로 갔다 돌아옴
var _goal_arrow: GoalArrow


class GoalArrow extends Button:
	var way: Vector2 = Vector2.RIGHT

	func _init() -> void:
		name = "GoalArrow"
		text = "★ 메인"
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(84, 34)
		size = custom_minimum_size
		tooltip_text = "누르면 가려는 자리를 보여 줍니다"
		NightMapArt.set_font(self, 15)
		for look: Array in [["normal", MoonTheme.PARCH], ["hover", MoonTheme.BUTTON_ON], ["pressed", MoonTheme.BUTTON_ON]]:
			add_theme_stylebox_override(look[0], MoonTheme.box(look[1], NightMapArt.GUIDE, 2, 6))
		for look: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			add_theme_color_override(look, NightMapArt.GUIDE)

	func _draw() -> void:
		var half: Vector2 = size / 2.0
		var edge: float = minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001)) + 5.0
		var base: Vector2 = half + way * edge
		var side: Vector2 = way.orthogonal() * 11.0
		var tip: PackedVector2Array = PackedVector2Array([base + side, base + way * 18.0, base - side])
		draw_colored_polygon(tip, NightMapArt.GUIDE)
		tip.append(tip[0])
		draw_polyline(tip, NightMapArt.INK, 2.0)


## 화살표 자리 (프레임마다: 지도를 옮겨 보거나 걷는 동안에도 따라감)
func _place_goal_arrow() -> void:
	if _goal_arrow == null:
		return
	var on: bool = _goal_real != "" and _goal_real != _night.site and not _full_map and not _tour_on and not _leaving and not _night.returned and not _scene_up()
	var inner: Rect2 = map_rect.grow_individual(-56.0, -118.0, -56.0, -112.0)
	var target: Vector2 = _site_pos(_goal_real) if on else Vector2.ZERO
	on = on and not map_rect.grow(-14.0).has_point(target)
	_goal_arrow.visible = on
	if not on:
		return
	var mid: Vector2 = map_rect.get_center()
	var way: Vector2 = (target - mid).normalized()
	var half: Vector2 = inner.size / 2.0
	var at: Vector2 = inner.get_center() + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	var box := Rect2((at - _goal_arrow.size / 2.0).round(), _goal_arrow.size)
	var side := Rect2(_side_panels.position, _side_panels.size).grow(24.0)
	if side.intersects(box):  # 오른쪽 위 안내 판을 비킴
		box.position.x = side.position.x - box.size.x
	_goal_arrow.position = box.position
	if not _goal_arrow.way.is_equal_approx(way):
		_goal_arrow.way = way
		_goal_arrow.queue_redraw()


## 지도를 그 자리로 옮겨 키우고 금색 고리가 뜀 (C-308). 누르거나 몇 초 지나면 제자리로
func show_site(at: String) -> void:
	if _tour_on or _leaving or _fly_to != "" or _night.is_waiting_battle() or _night.map.site(at).is_empty():
		return
	_tour_at = _cam_at()
	_tour_zoom = _span() / BASE_SIZE.y
	_tour_lift = 0.0
	var home_zoom: float = _tour_zoom
	var back: Vector2 = _tour_at  # 보던 곳으로 (옮겨 보던 중이면 거기로)
	_tour_on = true
	_peek_left = PEEK_SECONDS
	_tour_marks = []
	await _tour_move(_map_pos(at), TOUR_CLOSE, 0.0)
	_tour_marks = [{"id": at, "name": ""}]
	while is_inside_tree() and _peek_left > 0.0:
		await get_tree().process_frame
		_peek_left -= get_process_delta_time()
		_redraw()
	if not is_inside_tree():
		return
	_peek_left = 0.0
	_tour_marks = []
	await _tour_move(back, home_zoom, 0.0)
	if not is_inside_tree():
		return
	_tour_on = false
	_redraw()


## 서브 한 줄 (밤에 할 의뢰는 QuestMarks가 따로)
func _side_line(id: String) -> String:
	if id == "sq_refugees":
		return "✦ 쫓기는 피난민 %d명을 감찰 전에 숨기기 (낮에)" % _run.territory.audit.wanted_people().size()
	return _run.quests.side_line(id)


## 서브 하나의 목표 자리들
func _side_sites(id: String) -> Array[String]:
	var out: Array[String] = []
	for at: String in _night.pins:
		if String((_night.pins[at] as Dictionary).get("side", "")) == id and not (_night.pins[at] as Dictionary).get("done", false):
			out.append(at)
	for realm: String in QuestLog.REALM_SIDES:
		if id == String(QuestLog.REALM_SIDES[realm][0]):
			var p: String = realm.substr(0, 1)
			out.append("%s_t5" % p if bool(QuestLog.REALM_SIDES[realm][1]) and not _night.flags.has(Flags.SLAIN + "%s_t5" % p) and not _run.field_flags.has(Flags.SLAIN + "%s_t5" % p) else "%s_t17" % p)
	if id == QuestLog.EAST_SIDE and not _night.flags.has(Flags.SLAIN + "e_t5") and not _run.field_flags.has(Flags.SLAIN + "e_t5"):  # 「큰길의 주인」 (C-321): 남은 것이 흔적뿐이면 자리를 안 알려 줌
		out.append("e_t5")
	for vid: String in QuestLog.VILLAGE_SIDES:
		if id == String(QuestLog.VILLAGE_SIDES[vid]):
			out.append(String({"dwarf_village": "n_t7", "wolf_village": "w_t7", "goblin_market": "e_t7", "wraith_abbey": "s_t7"}[vid]))
	return out


## 글 장면 · 서약 장면이 올라간 층 (C-327: 떠 있는 동안 지도를 안 옮김)
var _story_layer: CanvasLayer


## 밤 로직이 남긴 장면 (유품 글 장면 · 금니의 장부는 야영지 연출 LedgerScene): 지도 위에 덮어 띄움. 밤 시계는 행동할 때만 흐르니 보는 동안 그대로
func _play_pending_story() -> void:
	var path: String = _night.story_pending
	_night.story_pending = ""
	if path == "" or (path != Act2Plan.ENDING and not ResourceLoader.exists(path)):
		return
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_story_layer = layer
	if path == NightMapLogic.VARG_LEDGER:
		var camp := CampCutscene.new()
		camp.name = "NightStory"
		camp.play(LedgerScene.build(_run, _night.party_ids, _night.day))
		camp.finished.connect(layer.queue_free)
		layer.add_child(camp)
		return
	var story := StoryScene.new()
	story.name = "NightStory"
	story.setup(load(path) as StoryScript if path != Act2Plan.ENDING else Act2Plan.take_scene(_run, "cassian"))
	story.finished.connect(func() -> void:
		layer.queue_free()
		if path == Act2Plan.ENDING:  # 요새를 넘은 밤은 여기서 끝
			_end_night())
	layer.add_child(story)


## 서약 장면 뒤로 미룬 세바스 한 마디 (C-228)
var _say_after_oath: Callable = Callable()


## 아직 안 본 서약 장면 · 울음소리가 있나
func _oath_due() -> bool:
	return (not _run.rescue_log.oath_scenes.is_empty() or (_night.flags.has(Flags.OPENING + "p_howl") and not _night.flags.has(Flags.SEEN + "p_howl")))


## 새 이야기 (C-228 · C-320): 서 4칸에서 브란을 구하고 돌아오면 큰 울음소리. 안 본 서약 장면 (전 저장)이 있으면 그것부터.
## 장면이 떠 있는 동안 세바스 한 마디는 줄에서 기다림
func _play_oath() -> void:
	if not _oath_due() or _leaving:
		return
	var scene: OathScene = null
	if not _run.rescue_log.oath_scenes.is_empty():
		scene = OathScene.oath(_run.rescue_log.oath_scenes[0], _run.rescue_log.oath_done.size())
	else:
		scene = OathScene.howl()
	if GameStore.now.test_auto:  # 테스트 자동 사냥 (C-177): 장면 없이
		_after_oath(scene.name == "HowlScene")
		scene.free()
		return
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	_story_layer = layer
	GameStore.now.first_guide.hold = func() -> bool: return is_instance_valid(layer) and not layer.is_queued_for_deletion()
	scene.finished.connect(func() -> void:
		GameStore.now.first_guide.hold = Callable()
		layer.queue_free()
		_after_oath(scene.name == "HowlScene"))
	layer.add_child(scene)


## 장면을 본 것으로 적음
func _after_oath(was_howl: bool) -> void:
	if _say_after_oath.is_valid():
		_say_after_oath.call()
		_say_after_oath = Callable()
	if was_howl:
		_night.flags[Flags.SEEN + "p_howl"] = true
		GameStore.now.save_suspend()
		return
	_run.rescue_log.oath_scenes.pop_front()
	GameStore.now.save_suspend()


## 서장의 귀환 단계: 왜 · 어떻게 돌아가는지까지 말하고 [귀환]에 고리
const HOME_LINES: Array[String] = ["이겼다고 밤이 끝난 것은 아닙니다. 얻으신 것은 성까지 가져오셔야 창고에 들어갑니다. 해가 뜬 뒤에 오시면 전리품의 %d%%를 길에 흘리십니다.",
	"오른쪽 아래의 [귀환]을 누르십시오. 왔던 길을 되짚으실 것 없습니다. 성에 닿으면 새벽 결산이 나오고, 새날이 시작됩니다."]
## 고리가 머무는 초 (임시). 그 뒤에도 [귀환] 단추는 금빛으로 남음
const HOME_RING_SECONDS: float = 60.0

func _say_home(line: String) -> void:
	GameStore.now.first_guide.say_ring([line, HOME_LINES[0] % roundi(_night.rules.dawn_loss_ratio * 100.0), HOME_LINES[1]] as Array[String], "Home", HOME_RING_SECONDS)


## 서장이 귀환만 남겼으면 [귀환] 단추를 금빛으로
var _home_lit: bool = false

func _light_home() -> void:
	var on: bool = not _view_only and _run != null and _run.opening.active() and OpeningQuest.RETURN_STEPS.has(String(_run.opening.current(true).get("id", "")))
	if on == _home_lit:
		return
	_home_lit = on
	_home_button.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.BUTTON_ON if on else MoonTheme.PARCH, Color("ffd873") if on else MoonTheme.SILVER, 4 if on else 2, 8, 36))


## 서장 (C-139): 해낸 단계는 기록 한 줄 (보상은 바로), [안내 받기]면 장 제목 · 다음 단계의 세바스 한 줄
func _opening_tick() -> void:
	if _run == null or not _run.opening.active():
		return
	var done: Array[Dictionary] = _run.opening.tick({"night": _night})
	for line: String in _run.opening.take_messages():
		_add_log(line)
	for s: Dictionary in done:
		_add_log("★ 완료 · %s%s" % [String(s.title), " (%s)" % String(s.reward_text) if String(s.reward_text) != "" else ""])
	var chapter: int = _run.opening.take_chapter(true)
	if not GameStore.now.guide_is_on():
		return
	var say_step: Callable = Callable()
	if not done.is_empty() or chapter > 0:
		var cur: Dictionary = _run.opening.current(true)
		if not cur.is_empty() and String(cur.sebas) != "":
			var at: String = _run.opening.step_site(String(cur.id))
			if String(cur.id) == "p_return2" and _night.side_open():  # 송곳니 뒤에 열린 옆길 (C-269)
				say_step = func() -> void: _tour([{"at": NightMapLogic.SIDE_PATH.keys(), "names": ["새로 열린 옆길", "", ""], "zoom": TOUR_CLOSE, "line": SIDE_PATH_LINE}])
			elif at != "":  # 말하는 자리를 지도에서 바로 보여 줌 (C-267)
				say_step = func() -> void: _tour([{"at": [at], "names": [String(cur.title)], "zoom": TOUR_CLOSE, "line": String(cur.sebas)}])
			else:
				say_step = func() -> void: _say_home(String(cur.sebas)) if OpeningQuest.RETURN_STEPS.has(String(cur.id)) else GameStore.now.first_guide.say([String(cur.sebas)] as Array[String])
	if chapter > 0:  # 큰 글이 사라진 뒤에 세바스 한 줄 → 처음 안내 (그동안 줄에서 기다림)
		var layer := CanvasLayer.new()
		layer.layer = 45
		add_child(layer)
		var banner := ChapterBanner.new()
		banner.setup(OpeningQuest.chapter_title(chapter))
		GameStore.now.first_guide.hold = func() -> bool: return is_instance_valid(banner) and not banner.is_queued_for_deletion()
		banner.finished.connect(func() -> void:
			GameStore.now.first_guide.hold = Callable()
			layer.queue_free()
			if say_step.is_valid():
				say_step.call())
		layer.add_child(banner)
	elif say_step.is_valid():
		if _oath_due():  # 새 이야기 (C-228): 서약 장면 · 울음소리가 먼저
			_say_after_oath = say_step
		else:
			say_step.call()


## 새 이야기의 메인 (C-321): 장이 바뀌고 처음 여는 지도면 큰 글 한 번 ([혼자 하기]면 기록만) → 단계가 처음 ★이 되면 세바스 한 줄을 기록에
var _main_banner: ChapterBanner

func _main_tick() -> void:
	if _run == null or _run.quests == null or _view_only or _leaving or _night.returned or is_instance_valid(_main_banner) or GameStore.now.first_guide.hold.is_valid() or GameStore.now.guide_busy():
		return
	var chapter: Dictionary = _run.quests.take_chapter(_night.flags)
	if not chapter.is_empty():
		_add_log("★ 새 목표: %s" % String(chapter.title))
		if String(chapter.sebas) != "":
			_add_log("세바스: 「%s」" % String(chapter.sebas))
	var said: String = _run.quests.take_say(_night.flags, true)
	if said != "":
		_add_log("세바스: 「%s」" % said)
	if chapter.is_empty() or not GameStore.now.guide_is_on() or GameStore.now.test_auto:
		return
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var banner := ChapterBanner.new()
	banner.setup(String(chapter.title))
	_main_banner = banner
	GameStore.now.first_guide.hold = func() -> bool: return is_instance_valid(banner) and not banner.is_queued_for_deletion()
	banner.finished.connect(func() -> void:
		GameStore.now.first_guide.hold = Callable()
		_main_banner = null
		layer.queue_free())
	layer.add_child(banner)


# ── 지도 훑어보기 (C-267) ─────────────────────────────

## stops: [{at: [자리 id…], names: [이름표…], zoom, line}]. 한 곳씩 옮겨 가 말하고, 끝나면 제자리로 돌아온 뒤 then
func _tour(stops: Array, then: Callable = Callable()) -> void:
	if GameStore.now.test_auto or _view_only or _tour_on:
		if then.is_valid():
			then.call()
		return
	while is_inside_tree() and (GameStore.now.guide_busy() or _fly_to != "" or is_instance_valid(_main_banner)):  # 장 제목이 먼저 (C-321)
		await get_tree().process_frame
	if not is_inside_tree() or _leaving:
		return
	_tour_at = _cam_at()
	_tour_zoom = _span() / BASE_SIZE.y
	var home_zoom: float = _tour_zoom
	_tour_lift = 0.0
	_tour_on = true
	GameStore.now.first_guide.hold = func() -> bool: return is_instance_valid(self) and is_inside_tree() and _tour_on
	for stop: Dictionary in stops:
		var sum := Vector2.ZERO
		for id: String in stop.at:
			sum += _tour_spot(id)
		_tour_marks = []
		await _tour_move(sum / float((stop.at as Array).size()), float(stop.zoom), float(stop.get("lift", 1.0)))
		if not is_inside_tree():
			return
		for i in (stop.at as Array).size():
			_tour_marks.append({"id": String(stop.at[i]), "name": String((stop.names as Array)[i])})
		_redraw()
		var open: Array[bool] = [true]
		GameStore.now.first_guide.say_over(String(stop.line), func() -> void: open[0] = false)
		while is_inside_tree() and open[0] and GameStore.now.guide_busy():
			await get_tree().process_frame
		if not is_inside_tree():
			return
		if not GameStore.now.guide_is_on():  # 「안내 그만 보기」
			break
	_tour_marks = []
	await _tour_move(_home_cam(maxf(BASE_SIZE.y * home_zoom, maxf(map_rect.size.x, map_rect.size.y))), home_zoom, 0.0)
	if not is_inside_tree():
		return
	_tour_on = false
	GameStore.now.first_guide.hold = Callable()
	_redraw()
	if then.is_valid():
		then.call()


## 훑어보는 도중에 화면이 바뀌면 안내 줄을 다시 풀어 줌
func _exit_tree() -> void:
	if _clouds != null and _night != null:
		_kept_unseen = _clouds.unseen()
		_kept_night = _night.get_instance_id()
	if _tour_on and GameStore.now.first_guide != null:
		GameStore.now.first_guide.hold = Callable()


func _tour_move(to: Vector2, zoom: float, lift: float = 1.0) -> void:
	var from_lift: float = _tour_lift
	var from: Vector2 = _tour_at
	var from_zoom: float = _tour_zoom
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		_tour_at = from.lerp(to, t)
		_tour_zoom = lerpf(from_zoom, zoom, t)
		_tour_lift = lerpf(from_lift, lift, t)
		_redraw(), 0.0, 1.0, TOUR_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


## 가리키는 곳 (지도 0~1). 안개 너머의 자리면 그 땅 주인의 등
func _tour_spot(id: String) -> Vector2:
	if not _night.site_open(id):
		for lamp: Array in _lamps():
			if lamp[1] == NightMapArt.LAMP_COLORS.get(_night.site_realm(id)):
				return lamp[0]
	return _map_pos(id)


## 가리키는 자리: 금빛 고리 + 이름표
func _draw_tour(c: Control) -> void:
	if not _tour_on:
		return
	var font: Font = NightMapArt.font(16)
	for mark: Dictionary in _tour_marks:
		var pos: Vector2 = _origin() + _tour_spot(String(mark.id)) * _span()
		c.draw_arc(pos, SITE_RADIUS + 12.0 + (absf(sin(Time.get_ticks_msec() / 260.0)) * 9.0 if _peek_left > 0.0 else 0.0), 0, TAU, 48, Color(1.0, 0.82, 0.4), 4.0, true)
		var text: String = String(mark.name)
		if text == "":
			continue
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0
		var box := Rect2(pos + Vector2(-w / 2.0, -SITE_RADIUS - 48.0), Vector2(w, 28))
		c.draw_rect(box, Color(MoonTheme.PARCH, 0.95))
		c.draw_rect(box, Color(1.0, 0.82, 0.4), false, 2.0)
		c.draw_string(font, box.position + Vector2(10, 20), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MoonTheme.SILVER_HI)


## 서장이 끝난 첫 밤 (C-139 · C-267): 네 영지, 가까운 서쪽 마을, 문지기, 핵심부를 차례로 보여 줌. 글과 자리는 guide.tres first_realms의 stops
func _tour_realms() -> void:
	if not GameStore.now.guide_wants("first_realms"):
		_tour_rescues()
		return
	GameStore.now.guide_mark("first_realms")
	_tour(GameStore.now.first_guide.entry("first_realms").get("stops", []), _tour_rescues)


# ── 동료 구출 (C-259) ─────────────────────────────────

## 그 밤 처음: 구할 사람이 있는 자리로 지도가 옮겨 가 세바스가 말함. 안내를 껐으면 기록 한 줄만
func _tour_rescues() -> void:
	var stops: Array = []
	for info: Dictionary in _night.oath_rescues:
		var key: String = "told:%s:%d" % [String(info.named), _night.day]
		if _night.flags.has(key) or String(_night.pin_at(String(info.site)).get("oath_rescue", "")) == "":
			continue
		_night.flags[key] = true
		_add_log("세바스: 「%s」" % String(info.hint))
		stops.append({"at": [String(info.site)], "names": [String(info.name)], "zoom": TOUR_CLOSE, "line": String(info.hint)})
	if not stops.is_empty() and GameStore.now.guide_is_on():
		_tour(stops)


## 되찾은 스킬을 끼울 칸이 없을 때: 지금 낀 것 중 하나와 바꿀지 물음. 고르면 이 밤 다음 전투부터 씀
func _ask_oath_slot() -> void:
	if _run.rescue_log.oath_swap == "" or _leaving:
		return
	if GameStore.now.test_auto:
		_run.rescue_log.place_oath_skill(-1)
		return
	var skill: SkillData = RunState.load_card(_run.rescue_log.oath_swap)
	var row := HBoxContainer.new()
	row.name = "OathSlots"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var equipped: Array[String] = _run.training.lord_equipped()
	for i in equipped.size():
		var now: SkillData = _run.training.form(equipped[i])
		var b := Button.new()
		b.name = "OathSlot%d" % (i + 1)
		b.text = "%d번\n%s" % [i + 1, now.display_name]
		b.icon = DarkHud.tex("skills/" + now.id)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.tooltip_text = OathScene.skill_line(now).replace(" (이름 임시)", "")
		b.custom_minimum_size = Vector2(118, 96)
		MoonTheme.style_button(b, 8.0)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void:
			_run.rescue_log.place_oath_skill(i)
			_add_log("%d번 칸에 「%s」%s 끼웠다." % [i + 1, skill.display_name, ConfirmBox.obj(skill.display_name)])
			GameStore.now.save_suspend()
			ConfirmBox.close_any())
		row.add_child(b)
	ConfirmBox.ask("「%s」%s 어느 칸에 낄까요?" % [skill.display_name, ConfirmBox.obj(skill.display_name)], [OathScene.skill_line(skill).replace(" (이름 임시)", ""), "고른 칸의 스킬은 빠집니다. 낮에 영주 메뉴에서 다시 바꿀 수 있어요"],
		Callable(), func() -> void:
			_run.rescue_log.place_oath_skill(-1)
			GameStore.now.save_suspend(), {"no_only": true, "no_text": "나중에", "no_name": "OathSlotLater", "extra": [row], "width": 560})


## 서장 (C-139 · C-146): 성 · 서 줄기 1~5칸 밖으로 나가는 길 끝마다 회색 안개 장벽 (동 · 남 · 북 들머리 · 서쪽 옆길 · 서 6칸) — 이동 안 됨
func _draw_fog_walls(c: Control) -> void:
	for id: String in _walls:
		var pos: Vector2 = _site_pos(id)
		for i in 3:
			c.draw_circle(pos + Vector2((i - 1) * 9.0, sin(i * 2.0) * 4.0), SITE_RADIUS * 1.6, Color(0.45, 0.46, 0.6, 0.35))
		if _tour_on and _tour_marks.any(func(m: Dictionary) -> bool: return absf(pos.x - _site_pos(String(m.id)).x) < 110.0 and absf(pos.y - _site_pos(String(m.id)).y + SITE_RADIUS + 34.0) < 34.0):  # 가리키는 자리의 이름표를 가리지 않게
			continue
		c.draw_string(NightMapArt.font(15), pos + Vector2(-30, 5), "안개", HORIZONTAL_ALIGNMENT_CENTER, 60, 15, Color(0.95, 0.95, 1.0, 0.9))
