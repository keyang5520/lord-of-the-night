class_name Sfx
extends Node
## 전투 효과음 (C-124 · C-227): assets/audio/sfx/<파일>.wav. 플레이어 12개를 돌려 쓰고, 같은 소리는 0.05초 안에 겹치지 않게, 음높이 ±5%. 팩 소리 (p_)는 SoundFiles
## 헤드리스 (테스트)에선 소리 없이 played에 센 수만 남김. 크기는 GameSettings.sfx_volume

## 이름: [파일, 음높이, 크기 (dB)]
const SOUNDS: Dictionary = {
	"claw": ["hit_slash", 1.15, 0.0],   # 낚아채기
	"thud": ["hit_blunt", 0.8, -3.0],   # 낚아채기 · 한 획이 몸에 닿음
	"stroke": ["hit_slash", 0.72, 1.0], # 한 획
	"drain": ["blood_drain", 1.1, -7.0], # 피 얻기
	"bell": ["night_bell", 0.72, -2.0], # 본모습: 변신 (풀릴 때는 작고 높게)
	# 스킬마다 제 소리 (tools/make_audio.py sfx_skills)
	"veil": ["skill_veil", 1.0, 0.0], "snuff": ["skill_snuff", 1.0, -1.0], "whisper": ["skill_whisper", 1.0, -2.0], "tether": ["skill_tether", 1.0, 0.0],
	"bless": ["skill_bless", 1.0, -1.0], "parry": ["skill_parry", 1.0, -1.0], "dread": ["skill_dread", 1.0, 0.0], "oath": ["skill_oath", 1.0, -2.0], "menace": ["menace", 1.0, -6.0],
	# 보스전 (tools/make_boss_sounds.py)
	"boss_enter": ["boss_enter", 1.0, 1.0], "boss_phase": ["boss_phase", 1.0, 0.0], "boss_fall": ["boss_fall", 1.0, 2.0], "boss_howl": ["boss_howl", 1.0, 0.0], "boss_thunder": ["boss_thunder", 1.0, 0.0],
	# 적의 고유 기술 (tools/make_boss_sounds.py arts)
	"art_wolf": ["art_wolf", 1.0, 0.0], "art_fire": ["art_fire", 1.0, 0.0], "art_gold": ["art_gold", 1.0, 1.0], "art_beam": ["art_beam", 1.0, 0.0], "art_silver": ["art_silver", 1.0, 0.0],
	"art_growl": ["art_growl", 1.0, 0.0], "art_break": ["art_break", 1.0, 1.0],
	"coin": ["coin", 0.9, 0.0], "gate_bell": ["gate_bell", 0.8, 0.0],
	# 성 앞 방어전 (tools/make_audio.py sfx_raid)
	"drum": ["war_drum", 1.0, -5.0], "horn": ["war_horn", 1.0, -3.0], "boom": ["war_boom", 1.0, 0.0], "door_break": ["door_break", 1.0, 0.0], "torch_lit": ["torch_lit", 0.8, -2.0],
	# 주고받는 보통 공격: 낚아채기 (claw, 파일의 가장 큰 곳 −2.5dB)보다 6dB 작게 (임시)
	"melee": ["p_melee", 1.0, -2.5], "bite": ["p_bite", 1.0, -2.5], "bow": ["p_bow", 1.0, -2.5], "arrow": ["p_arrow", 1.0, -2.5],
	"hurt": ["p_hurt", 1.0, 0.0], "enemy_down": ["p_enemy_down", 1.0, 0.0], "ally_down": ["p_ally_down", 1.0, 0.0],
	"shield": ["p_shield", 1.0, 0.0], "trap": ["p_trap", 1.0, 0.0], "douse": ["p_douse", 1.0, -2.0],
}
const PLAYERS: int = 12
const SAME_GAP_MS: int = 50
## 자동으로 이어져 몰리는 소리: 겹치지 않는 사이 (ms) · 음높이가 흔들리는 폭 (임시)
const BUSY: PackedStringArray = ["melee", "bite", "bow", "arrow"]
const BUSY_GAP_MS: int = 120
const BUSY_PITCH: float = 0.08

var played: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last: Dictionary = {}
var _next: int = 0
var _rng := RandomNumberGenerator.new()  # 연출 전용 (전투 로직의 rng와 따로)
var enabled: bool = true


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	for sound: String in SOUNDS:
		var stream: AudioStream = SoundFiles.stream(String(SOUNDS[sound][0]))
		if stream != null:
			_streams[sound] = stream
	for i in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## pitch · louder는 그 소리의 기본값에 더하는 변화 (곱 · dB)
func play(sound: String, pitch: float = 1.0, louder: float = 0.0) -> void:
	played[sound] = int(played.get(sound, 0)) + 1
	if not enabled or not _streams.has(sound):
		return
	var volume: float = GameSettings.now.sfx_volume
	if volume <= 0.001:
		return
	var now: int = Time.get_ticks_msec()
	var busy: bool = BUSY.has(sound)
	if now - int(_last.get(sound, -1000)) < (BUSY_GAP_MS if busy else SAME_GAP_MS):
		return
	_last[sound] = now
	for i in PLAYERS:  # 쉬는 것부터: 긴 소리 (동료 쓰러짐)가 몰리는 타격에 끊기지 않게
		if not _players[(_next + i) % PLAYERS].playing:
			_next = (_next + i) % PLAYERS
			break
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = _streams[sound]
	player.volume_db = linear_to_db(volume) + float(SOUNDS[sound][2]) + louder
	var wide: float = BUSY_PITCH if busy else 0.05
	player.pitch_scale = _rng.randf_range(1.0 - wide, 1.0 + wide) * float(SOUNDS[sound][1]) * pitch
	player.play()
