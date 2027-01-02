class_name SoundFiles
extends RefCounted
## 효과음 파일 찾기. p_로 시작하면 받은 소리 팩에서 온 것 (assets/audio/pack/, GitHub에 없음 → tools/import_pack_sounds.py),
## 나머지는 assets/audio/sfx/. 팩이 없는 컴퓨터에서도 게임이 돌게 늘 있는지 보고 부름 (preload를 쓰지 않음)

const PACK: String = "res://assets/audio/pack/%s"
const OWN: String = "res://assets/audio/sfx/%s.wav"


static func path(sound: String) -> String:
	if sound.begins_with("p_"):
		return PACK % (sound + (".ogg" if sound.ends_with("_loop") else ".wav"))
	return OWN % sound


## 없으면 null (그 소리만 안 남)
static func stream(sound: String) -> AudioStream:
	var at: String = path(sound)
	return load(at) as AudioStream if ResourceLoader.exists(at) else null
