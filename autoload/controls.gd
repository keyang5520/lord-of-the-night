extends Node
## 기본 키 배치 (controls.md). 게임이 켜질 때 InputMap에 액션이 없으면 등록한다.
## 코드에서는 키가 아니라 액션 이름(move_up, interact …)만 쓴다. 나중에 키 설정 화면이 생기면 여기 값을 덮어쓰면 된다.

## 액션 이름 → 기본 키 목록 (Key 상수) / 마우스 버튼은 "mouse:1"
const DEFAULTS: Dictionary = {
	# 필드 (controls.md 1장)
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_click": ["mouse:1"],
	"interact": [KEY_E],
	"ability_1": [KEY_1],
	"ability_2": [KEY_2],
	"ability_3": [KEY_3],
	"open_map": [KEY_M],
	"open_menu": [KEY_ESCAPE, KEY_TAB],
	# 밤 지도 (controls.md 1장, C-049): R 귀환 · 핀 정보 (마우스는 올리기 / 오른쪽 클릭)
	"map_return": [KEY_R],
	"map_pin_info": ["mouse:2"],
	# 영지 낮 시간 (controls.md 1-1). Tab은 메뉴라 배속은 F
	"time_pause": [KEY_SPACE],
	"time_speed": [KEY_F],
	# 영지 카메라 (controls.md 3장, C-006): WASD·화살표 이동, = · − 확대, Home 분지 전체. 휠·오른쪽/휠 드래그는 지도가 직접 받음
	"camera_up": [KEY_W, KEY_UP],
	"camera_down": [KEY_S, KEY_DOWN],
	"camera_left": [KEY_A, KEY_LEFT],
	"camera_right": [KEY_D, KEY_RIGHT],
	"camera_zoom_in": [KEY_EQUAL, KEY_KP_ADD],
	"camera_zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT],
	"camera_home": [KEY_HOME],
	# 영지 대분류 탭 (C-028): 1 건설 · 2 영지민 · 3 먹거리 · 4 계획 · 5 영주 집 · 6 동료
	"tab_build": [KEY_1],
	"tab_people": [KEY_2],
	"tab_food": [KEY_3],
	"tab_plan": [KEY_4],
	"tab_lord": [KEY_C],  # 영주 메뉴 (C-092)
	"tab_companions": [KEY_6],
	"tab_party": [KEY_P],  # 영주 메뉴 파티 창 (C-168)
	# 저장소 현황 오버레이 (C-042): 누르는 동안 (≡ 설정에서 토글로)
	"storage_overlay": [KEY_TAB],
	"shop_tab": [KEY_TAB],  # 상점 화면: 사기 ↔ 팔기 (C-086, 상점이 열려 있으면 storage_overlay보다 먼저)
	"open_storage": [KEY_I],  # 창고 창 (C-140, 영지 화면만)
	"open_journal": [KEY_J],  # 일지 창 (C-141, 영지 · 밤 지도)
	# 전투 (controls.md 2장, C-051 실시간 · C-164 영주 차례): 카드 1~4 · 피의 기억 5 · 본모습 6 · 아이템 Q · [자동] A · 일시정지 Space · 속도 Tab.
	# 영주 차례 중: 공격 Space/Enter · 기다리기 W
	# 동료 지휘 (C-156): 표적 T (= 적 오른쪽 클릭) · 전체 명령 F1 ~ F3 · 지명 = 동료 왼쪽 클릭, 성향 = 동료 오른쪽 클릭, 제압 = 손 아이콘 클릭
	"battle_skill_1": [KEY_1],
	"battle_skill_2": [KEY_2],
	"battle_skill_3": [KEY_3],
	"battle_skill_4": [KEY_4],
	"battle_memory": [KEY_5],  # 피의 기억 칸 (C-126)
	"battle_true_form": [KEY_6],  # 본모습 (C-128): 갈증 게이지가 가득일 때
	"battle_item": [KEY_Q],
	"battle_auto": [KEY_A],
	"battle_pause": [KEY_SPACE],
	"battle_attack": [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER],  # 영주 차례 (C-164): 기본 공격 (차례 사이엔 Space = 일시정지)
	"battle_wait": [KEY_W],  # 영주 차례 (C-164): 기다리기
	"battle_speed": [KEY_TAB],
	"battle_target": [KEY_T],  # 표적 고르기 (C-156): 다시 누르면 다음 적
	"battle_command_1": [KEY_F1],  # 몰아쳐라
	"battle_command_2": [KEY_F2],  # 지켜라
	"battle_command_3": [KEY_F3],  # 끊어라
	# 테스트 전용 (C-177): 에디터에서 돌릴 때만 (OS.is_debug_build). 전투 = 잠금 무시 [자동] + 3배 · 밤 지도 = 자동 사냥. 도움말 표에 안 넣음
	"debug_auto_hunt": [KEY_F9],
}


func _ready() -> void:
	for action: String in DEFAULTS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in DEFAULTS[action]:
			if key is String and key.begins_with("mouse:"):
				var click := InputEventMouseButton.new()
				click.button_index = int(key.get_slice(":", 1)) as MouseButton
				InputMap.action_add_event(action, click)
			else:
				var event := InputEventKey.new()
				event.physical_keycode = key
				InputMap.action_add_event(action, event)
