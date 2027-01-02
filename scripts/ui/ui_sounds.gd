class_name UiSounds
extends Node
## 버튼 소리와, 화면이 바뀌어도 끝까지 나야 하는 짧은 소리 (밤 지도 · 공사 · 레벨). GameStore가 하나 가짐. 부르는 법: UiSounds.cue("loot").
## 버튼은 화면에 들어올 때 저절로 이어짐: 흐린 버튼 = denied · 닫기 = cancel · 나머지 = click. 다르게 하려면 UiSounds.tag(버튼, "confirm").
## 한 번 누르면 한 소리만: 그 프레임에 부탁받은 것 가운데 RANK가 높은 하나. 누르자마자 세상의 소리 (스킬 · 포탈 …)가 나면 click · confirm · cancel은 비켜 줌.
## 크기는 GameSettings.sfx_volume. 헤드리스 (테스트)에서는 소리 없이 played에 센 수만 남김

## 이름: [파일, 크기 (dB), 같은 소리가 다시 나기까지 (ms)]
const SOUNDS: Dictionary = {
	"click": ["ui_click", -4.0, 40], "confirm": ["ui_confirm", -3.0, 40], "cancel": ["ui_cancel", -3.0, 40],
	"denied": ["p_denied", -4.0, 40], "equip": ["p_equip", 0.0, 40], "trade": ["p_trade", 0.0, 40],
	# 밤 지도
	"start": ["p_start", 0.0, 300], "step_1": ["p_step_1", 0.0, 40], "step_2": ["p_step_2", 0.0, 40], "step_3": ["p_step_3", 0.0, 40],
	"loot": ["p_loot", -2.0, 400], "enter": ["p_enter", 0.0, 300], "portal": ["p_portal", 0.0, 300],
	# 낮 영지
	"hammer": ["build_hammer", -6.0, 1500], "built": ["build_done", -5.0, 1500], "level_up": ["level_up", -3.0, 300],
}
## 버튼 소리의 차례. 여기 없으면 세상의 소리
const RANK: Dictionary = {"click": 1, "confirm": 2, "cancel": 2, "denied": 3, "equip": 3, "trade": 3}
const PLAYERS: int = 8
const TAG: StringName = &"ui_sound"

static var now: UiSounds

## 이름 → 난 횟수 (효과음 0이면 안 셈)
var played: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _last: Dictionary = {}
## 누른 버튼의 소리와 누른 프레임 · 세상의 소리가 난 프레임
var _waiting: String = ""
var _asked_at: int = 0
var _world_at: int = -1


func _init() -> void:
	name = "UiSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS  # 창이 게임을 멈춰도


func _enter_tree() -> void:
	now = self
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)
	if now == self:
		now = null


static func cue(sound: String) -> void:
	if now != null:
		now._ask(sound)


## 다른 곳에서 난 소리 (전투 스킬 · 건물)가 이번 누름의 소리임: 버튼 소리는 비켜 줌
static func hush() -> void:
	if now != null:
		now._world_at = Engine.get_process_frames()


static func tag(button: BaseButton, sound: String) -> void:
	button.set_meta(TAG, sound)


## 이 버튼을 누르면 나는 소리
static func sound_of(button: BaseButton) -> String:
	if button.has_meta(TAG):
		return String(button.get_meta(TAG))
	var text: String = (button as Button).text if button is Button else ""
	if text == "✕" or text == "아니오" or text.begins_with("닫기") or button.tooltip_text.begins_with("닫기"):
		return "cancel"
	return "click"


func _ask(sound: String) -> void:
	if RANK.has(sound):
		if _waiting == "" or int(RANK[sound]) > int(RANK[_waiting]):
			_waiting = sound
			_asked_at = Engine.get_process_frames()
		return
	_world_at = Engine.get_process_frames()
	_play(sound)


func _process(_delta: float) -> void:
	if _waiting == "":
		return
	if int(RANK[_waiting]) >= 3 or _world_at < _asked_at:
		_play(_waiting)
	_waiting = ""


func _play(sound: String) -> void:
	var volume: float = GameSettings.now.sfx_volume
	var at: int = Time.get_ticks_msec()
	if volume <= 0.001 or at - int(_last.get(sound, -10000)) < int(SOUNDS[sound][2]):
		return
	_last[sound] = at
	played[sound] = int(played.get(sound, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = SoundFiles.stream(String(SOUNDS[sound][0]))
	if stream == null:
		return
	if _players.size() < PLAYERS:
		_players.append(AudioStreamPlayer.new())
		add_child(_players[-1])
		_next = _players.size() - 1
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = stream
	player.volume_db = linear_to_db(volume) + float(SOUNDS[sound][1])
	player.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		if not button.pressed.is_connected(_on_pressed.bind(button)):
			button.pressed.connect(_on_pressed.bind(button))
			button.gui_input.connect(_on_button_input.bind(button))
	elif node is Slider:
		var slider := node as Slider
		if not slider.drag_started.is_connected(_on_slider):
			slider.drag_started.connect(_on_slider)


func _on_pressed(button: BaseButton) -> void:
	_ask(sound_of(button))


## 흐린 버튼은 pressed가 안 나와서 누른 마우스를 직접 봄
func _on_button_input(event: InputEvent, button: BaseButton) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and button.disabled:
		_ask("denied")


func _on_slider() -> void:
	_ask("click")
