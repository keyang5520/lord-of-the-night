class_name SceneCue
## 연출 단계표 (CutsceneData.steps)에 끼우는 소리 · 음악 단계. 재생은 MapCutscene, 언제 무엇인지는 docs/plan/sound.md.
## 소리 = assets/audio/sfx/c_<이름>.wav (tools/make_cutscene_sounds.py), 곡 = Music.TRACKS

## 음악 크기 (임시): 보통 · 조금 작게 (8일 오후 북소리 때와 같음, RaidEve.MUSIC) · 뜻이 있는 대화. 멎음은 hush()
const FULL: float = 1.0
const LOW: float = 0.35
const SOFT: float = 0.15
## 콰쾅 파일이 시작되고 터지기까지 (초)
const TWIST_LEAD: float = 0.12


static func music(track: String, level: float = FULL) -> Dictionary:
	return {"do": "music", "track": track, "level": level}


## 음악이 멎음: 비밀이 드러나거나, 들킬 뻔하거나, 크게 고르는 순간
static func hush() -> Dictionary:
	return {"do": "music", "track": ""}


## after = 이만큼 뒤에 (기다리지 않고 다음 단계로 감)
static func sound(id: String, after: float = 0.0) -> Dictionary:
	return {"do": "sound", "id": "c_" + id, "after": after}


## 장면 내내 이어지는 소리
static func ambience(id: String) -> Dictionary:
	return {"do": "sound", "id": "c_" + id, "loop": true}


## 콰쾅과 함께 step (앞이 대사라 미리 낼 수 없을 때)
static func twist(step: Dictionary) -> Array:
	return [sound("twist"), {"do": "wait", "sec": TWIST_LEAD}, step]


## sec초 기다린 뒤 step, 그 순간에 콰쾅
static func twist_after(sec: float, step: Dictionary) -> Array:
	return [sound("twist", sec - TWIST_LEAD), {"do": "wait", "sec": sec}, step]
