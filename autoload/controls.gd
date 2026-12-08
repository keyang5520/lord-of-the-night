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
	"tab_lord": [KEY_5],
	"tab_companions": [KEY_6],
	# 저장소 현황 오버레이 (C-042): 누르는 동안 (≡ 설정에서 토글로)
	"storage_overlay": [KEY_TAB],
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
