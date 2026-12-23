class_name DarkBeats
extends Resource
## 전투 진행표 (C-226): 「언제 → 무엇을」. docs/data/battle_beats.csv → tools/csv_to_tres.gd → data/battle/beats/<표 이름>.tres.
## 웹으로 치면 타임라인 JSON. 돌리는 것은 DarkBeatRunner, 보이는 것은 화면 (DarkOpening).

## 할 수 있는 일 (do 칸)
const ACTIONS: Array[String] = ["spawn", "learn", "skill_off", "form_off", "knock_out", "carry_lamp", "light_move", "rule", "halt", "say", "shake", "end"]
## 규칙 (rule의 args, 이름=값): blood_free 지닌 피가 안 줆 · ally_floor / lord_floor HP가 이 비율 아래로 안 내려감 ·
## pull 적이 없으면 다음 일을 앞당김 · keep 적이 이보다 적으면 더 보냄 (keep_wait초마다) · snatch_power 낚아채기 피해 배율 · one_blow 1이면 낚아채기 한 번에 쓰러짐 (is_boss 빼고) · snatch 낚아채기 재사용 상한 초 · fall_to 영주 HP 0이면 건너뛸 시각
const RULES: Array[String] = ["blood_free", "ally_floor", "lord_floor", "pull", "keep", "keep_wait", "snatch", "snatch_power", "one_blow", "fall_to"]

@export var id: String = ""
## 시각 순서대로: {at: 초, do, who, args: PackedStringArray, text}
@export var rows: Array[Dictionary] = []


## 「병사:560:250:flee」 → {id, pos, flags}
static func spawn_of(part: String) -> Dictionary:
	var f: PackedStringArray = part.split(":")
	return {"id": f[0], "pos": Vector2(float(f[1]), float(f[2])), "flags": f.slice(3)}
