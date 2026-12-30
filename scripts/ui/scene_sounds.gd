class_name SceneSounds
extends Node
## 연출 (MapCutscene · 그림 컷씬)이 내는 효과음: assets/audio/sfx/<이름>.wav를 한 번씩. 연출이 사라지면 나던 소리도 같이 멎음.
## 크기는 GameSettings.sfx_volume. 헤드리스 (테스트)에선 소리 없이 played에 센 수만 남김

const PATH: String = "res://assets/audio/sfx/%s.wav"

var played: Dictionary = {}
## 지금 나는 소리: 이름 → AudioStreamPlayer (헤드리스는 null)
var playing: Dictionary = {}


func play(sound: String, louder: float = 0.0) -> void:
	stop(sound)
	played[sound] = int(played.get(sound, 0)) + 1
	playing[sound] = null
	var volume: float = GameSettings.now.sfx_volume
	if DisplayServer.get_name() == "headless" or volume <= 0.001 or not ResourceLoader.exists(PATH % sound):
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(PATH % sound)
	player.volume_db = linear_to_db(volume) + louder
	add_child(player)
	playing[sound] = player
	player.play()


func stop(sound: String) -> void:
	var player: AudioStreamPlayer = playing.get(sound) as AudioStreamPlayer
	if player != null:
		player.stop()
		player.queue_free()
	playing.erase(sound)


func stop_all() -> void:
	for sound: String in playing.keys():
		stop(sound)
