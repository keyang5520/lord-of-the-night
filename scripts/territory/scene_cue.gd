class_name SceneCue
## 연출 단계표 (CutsceneData.steps)에 끼우는 소리 · 음악 단계. 재생은 MapCutscene, 언제 무엇인지는 docs/plan/sound.md.
## 소리 = assets/audio/sfx/c_<이름>.wav (tools/make_cutscene_sounds.py), 곡 = Music.TRACKS

## 음악 크기 (임시): 보통 · 조금 작게 (8일 오후 북소리 때와 같음, RaidEve.MUSIC) · 뜻이 있는 대화. 멎음은 hush()
const FULL: float = 1.0
const LOW: float = 0.35
const SOFT: float = 0.15
## 반전의 콰쾅 네 가지 (c_twist_<이름>): 파일이 시작되고 터지기까지 (초). 터지는 순간이 글자 · 흔들림과 맞게 그만큼 먼저 냄
const TWIST_LEAD: Dictionary[String, float] = {"baron": 0.30, "sign": 0.46, "gate": 0.55, "diary": 0.50}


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
static func twist(id: String, step: Dictionary) -> Array:
	return [sound("twist_" + id), {"do": "wait", "sec": TWIST_LEAD[id]}, step]


## sec초 기다린 뒤 step, 그 순간에 콰쾅
static func twist_after(id: String, sec: float, step: Dictionary) -> Array:
	return [twist_in(id, sec), {"do": "wait", "sec": sec}, step]


## 지금부터 sec초 뒤에 터지는 콰쾅 (기다리지 않음)
static func twist_in(id: String, sec: float) -> Dictionary:
	return sound("twist_" + id, sec - TWIST_LEAD[id])


## 새로 펴는 종이 (CampCutscene의 paper 단계)가 c_paper 대신 내는 소리
static func paper(id: String, page: Dictionary) -> Dictionary:
	return page.merged({"sound": "c_paper_" + id})
