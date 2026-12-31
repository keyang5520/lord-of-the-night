class_name SceneSounds
extends Node
## 연출 (MapCutscene · 그림 컷씬)이 내는 효과음: assets/audio/sfx/<이름>.wav를 한 번씩. 연출이 사라지면 나던 소리도 같이 멎음.
## 크기는 GameSettings.sfx_volume. 헤드리스 (테스트)에선 소리 없이 played에 센 수만 남김

const PATH: String = "res://assets/audio/sfx/%s.wav"

var played: Dictionary = {}
## 지금 나는 소리: 이름 → AudioStreamPlayer (헤드리스는 null)
var playing: Dictionary = {}


## loop = 멈출 때까지 이음새 없이 되풀이
func play(sound: String, louder: float = 0.0, loop: bool = false) -> void:
	stop(sound)
	played[sound] = int(played.get(sound, 0)) + 1
	playing[sound] = null
	var volume: float = GameSettings.now.sfx_volume
	if DisplayServer.get_name() == "headless" or volume <= 0.001 or not ResourceLoader.exists(PATH % sound):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _looped(load(PATH % sound)) if loop else load(PATH % sound)
	player.volume_db = linear_to_db(volume) + louder
	add_child(player)
	playing[sound] = player
	player.play()


func _looped(once: AudioStreamWAV) -> AudioStreamWAV:
	var wav := once.duplicate() as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	return wav


## 겹쳐 울리는 소리 (북 · 횃불): 앞서 난 같은 소리를 안 끊고, 다 울리면 스스로 치워짐
func ring(sound: String, louder: float = 0.0) -> void:
	if not playing.has(sound):
		play(sound, louder)
		return
	var last: AudioStreamPlayer = playing[sound] as AudioStreamPlayer
	if last != null and last.playing:
		last.finished.connect(last.queue_free)
	elif last != null:
		last.queue_free()
	playing.erase(sound)
	play(sound, louder)


func stop(sound: String) -> void:
	var player: AudioStreamPlayer = playing.get(sound) as AudioStreamPlayer
	if player != null:
		player.stop()
		player.queue_free()
	playing.erase(sound)


func stop_all() -> void:
	for sound: String in playing.keys():
		stop(sound)
	for node in get_children():  # 겹쳐 울리던 꼬리
		node.queue_free()
