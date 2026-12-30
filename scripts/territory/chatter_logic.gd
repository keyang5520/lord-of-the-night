class_name ChatterLogic
extends RefCounted
## 영지민 혼잣말 (2026-12-09): 머리 위 말풍선. 누가 · 무슨 말을 할지만 정함 (그리는 건 화면).
## 처지에 따라 말이 달라요: 살림살이 문제 (집 · 배고픔 · 피로 · 빈혈 · 일 없음) > 의심 · 관계 · 사건 > 태도 (따름이면 기분, C-158).
## 같은 사람은 게임 시간 COOLDOWN_MIN분에 한 번. 저장하지 않음 (지나가는 말).

const TABLE_PATH: String = "res://data/territory/chatter.tres"
const COOLDOWN_MIN: int = 120
## 갈래별 무게: 문제가 있는 사람이 먼저 말함
const WEIGHT: Dictionary = {"need": 6, "suspicion": 3, "event": 3, "mood": 1}

var table: ChatterTable
var terr: WeakRef
## 사람 id → 마지막으로 말한 때 (날 × 10000 + 분)
var _last: Dictionary = {}


func _init(territory: TerritoryLogic) -> void:
	terr = weakref(territory)
	table = load(TABLE_PATH)


func _now() -> int:
	var t: TerritoryLogic = terr.get_ref()
	return t.day * 10000 + t.minute


## 이 사람이 지금 할 수 있는 말의 열쇠들: [{key, group, name (%s에 들어갈 이름, 없으면 "")}]
func topics(p: Dictionary) -> Array[Dictionary]:
	var t: TerritoryLogic = terr.get_ref()
	var book: ResidentBook = t.book
	var out: Array[Dictionary] = []
	# 살림살이 문제
	if int(p.get("home", 0)) == 0:
		out.append({"key": "homeless", "group": "need"})
	var hunger: int = t.hunger_stage(p)
	if hunger >= 2:
		out.append({"key": "starving", "group": "need"})
	elif hunger == 1:
		out.append({"key": "hungry", "group": "need"})
	if int(p.get("fatigue", 0)) >= t.rules.rest_stop:
		out.append({"key": "tired", "group": "need"})
	if int(p.get("blood_vol", 100)) <= t.rules.severe_anemia_threshold:
		out.append({"key": "anemic", "group": "need"})
	if t.idle_people().has(p):  # 노는 영지민 (C-052: 칸 없음 · 반경에 할 일이 떨어짐)
		out.append({"key": "idle", "group": "need"})
	# 의심
	var sus_key: String = String(t.secret.band_effect("chatter", ""))  # 의심 구간 (C-161): 0~9 sus0 「좋은 분」 · 30 sus1 · 60 sus2 · 80 sus3
	if sus_key != "":
		out.append({"key": sus_key, "group": "suspicion"})
	var path: String = RulePath.of(t)  # 자애 · 공포 (J-4)
	if path != "":
		out.append({"key": "path_" + path, "group": "suspicion"})
	# 관계 · 사건
	var bond: Dictionary = t.life.bond_of(int(p.id))  # 서로 좋아함 · 연인 · 부부 → 진짜 상대 이름 (C-256)
	if not bond.is_empty():
		out.append({"key": "crush", "group": "event", "name": String(book.by_id(int(bond.id)).name)})
	for fid: int in p.get("family", []):
		var other: Dictionary = book.by_id(fid)
		if not other.is_empty():
			out.append({"key": "family", "group": "event", "name": String(other.name)})
			break

	if String(p.get("job", "")) == "build" and t.under_construction() > 0:
		out.append({"key": "building", "group": "event"})
	# 태도 (C-158): 따름은 기분 말 · 겁먹음은 말 없음 (떨림 아이콘만) · 나머지는 태도 말 「att_<태도>」
	var mood: int = book.mood(p)
	var att: String = book.attitude(p, mood)
	if att == "follow":
		out.append({"key": "mood_bad" if mood <= 40 else ("mood_good" if mood >= 70 else "mood_mid"), "group": "mood"})
	elif att != "scared":
		out.append({"key": "att_" + att, "group": "mood"})
	return out.filter(func(x: Dictionary) -> bool: return not (table.lines.get(x.key, []) as Array).is_empty())


## 이 사람의 한마디 {key, text} (말할 게 없으면 {}). 문제가 있으면 문제 말이 먼저
func line_for(p: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var t: TerritoryLogic = terr.get_ref()
	if t.life.evening() and t.life.attending(p):  # 광장 축제 말풍선 (C-068, festival.tres)
		var bubbles: Array[String] = t.life.festival_table().bubbles if t.life.festival_table() != null else ([] as Array[String])
		if not bubbles.is_empty():
			return {"key": "festival", "text": bubbles[rng.randi_range(0, bubbles.size() - 1)]}
	var list: Array[Dictionary] = topics(p)
	if list.is_empty():
		return {}
	var total: int = 0
	for x in list:
		total += int(WEIGHT[x.group])
	var roll: int = rng.randi_range(1, total)
	var pick: Dictionary = list[0]
	for x in list:
		roll -= int(WEIGHT[x.group])
		if roll <= 0:
			pick = x
			break
	var options: Array = table.lines[pick.key]
	var text: String = String(options[rng.randi_range(0, options.size() - 1)])
	if text.contains("%s"):
		text = BattleTypes.fill_name(text, String(pick.get("name", "그 사람")))
	return {"key": pick.key, "text": text}


## 말할 사람 하나를 골라 한마디 {pid, key, text} ({} = 아무도 안 함). busy: 지금 말풍선이 떠 있는 사람 id
## 문제가 있는 사람일수록 뽑힐 확률이 높음. 말하면 그 사람은 COOLDOWN_MIN분 동안 조용
func pick(rng: RandomNumberGenerator, busy: Array = []) -> Dictionary:
	var t: TerritoryLogic = terr.get_ref()
	if bool(t.secret.scale_effect("no_chatter", false)):  # 통치 저울 얼어붙은 마을: 혼잣말 없음 (C-157)
		return {}
	var now: int = _now()
	var pool: Array[Dictionary] = []
	var weights: Array[int] = []
	var total: int = 0
	var festival: bool = t.life.evening()  # 광장 축제 중 (C-068): 모인 사람만 축제 말풍선
	for p in t.book.people:
		if busy.has(int(p.id)) or not ready(int(p.id)) or (festival and not t.life.attending(p)):
			continue
		var w: int = 1
		for x in topics(p):
			w = maxi(w, int(WEIGHT[x.group]))
		pool.append(p)
		weights.append(w)
		total += w
	if pool.is_empty():
		return {}
	var roll: int = rng.randi_range(1, total)
	for i in pool.size():
		roll -= weights[i]
		if roll <= 0:
			var said: Dictionary = line_for(pool[i], rng)
			if said.is_empty():
				return {}
			_last[int(pool[i].id)] = now
			said["pid"] = int(pool[i].id)
			return said
	return {}


## 분수대 · 동상 앞의 한마디 (ComfortVisits). 얼어붙은 마을에서는 ""
func look_line(key: String, rng: RandomNumberGenerator) -> String:
	var t: TerritoryLogic = terr.get_ref()
	var options: Array = table.lines.get(key, [])
	if options.is_empty() or bool(t.secret.scale_effect("no_chatter", false)):
		return ""
	return String(options[rng.randi_range(0, options.size() - 1)])


## 이 사람이 다시 말할 수 있나 (마지막 말 뒤 COOLDOWN_MIN분, 날이 바뀌면 다시)
func ready(pid: int) -> bool:
	if not _last.has(pid):
		return true
	var last: int = int(_last[pid])
	var now: int = _now()
	return last / 10000 != now / 10000 or now - last >= COOLDOWN_MIN
