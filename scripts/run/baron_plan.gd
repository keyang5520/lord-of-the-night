class_name BaronPlan
extends RefCounted
## 새 이야기의 남작 사건 (C-260, 4 ~ 12일)에서 런이 묻는 것: 선발대 · 10일 준비 · 바르그 · 결전 구성 · 12일 저녁. 값은 BaronRules.
## 진행은 모두 RunState.field_flags에 적음 → 저장 · 밤 지도 (night.flags)가 그대로 봄.
## audit7:orders 명령서 · audit7:powder 화약 자국 · audit7:lamp 긁힌 문장 · audit7:asked 되물음 / vanguard "held" · "lost" / prep10_pick 고른 준비 ·
## prep10:powder · prep10:wolf · prep10:bond 끝낸 준비 (bond = 동료 id) / varg_road 바르그가 내려옴 / supper12 마지막 저녁을 먹음

const RULES_PATH: String = "res://data/run/baron_rules.tres"
const PREPS: PackedStringArray = ["powder", "wolf", "bond"]

## 10일 준비 (C-325: 북쪽 화약은 정해진 메인, 나머지 둘은 옆길): 이름 · 하는 일 · 결전에서 · 밤 지도 핀 제목 · 이겼을 때
static var PREP_TEXT: Dictionary = GameText.dict("baron_plan", "PREP_TEXT")
## 동료의 부탁 한마디 (3성 사연, C-259가 들어오면 그 장면이 대신함)
const BOND_ASK: Dictionary = {
	"h_bram": "개들 무덤에 늑대가 꼬였소. 혼자 가려 했는데… 같이 가 주시겠소.",
	"h_brann": "나를 거미줄에 버리고 간 놈들이 큰길에 있대. 이번엔 앞에 내가 서.",
	"h_kas": "빚 문서 몇 장이 아직 남아 있어. 태우는 데 손이 하나 더 필요하군.",
	"h_sera": "옛 동료들이 사냥감 값을 또 매기고 있어요. 셈을 끝내고 싶어요.",
	"h_elin": "묘지에 아직 인사를 못 한 환자들이 있어요. 같이 가 주실래요?",
}
## 부탁을 마치고 나란히 서서 하는 말 (PREP_TEXT.bond.won 대신)
static var BOND_WON: Dictionary = GameText.dict("baron_plan", "BOND_WON")
## 12일 저녁 식탁의 한마디 (결전에서 미라벨이 외치는 약속 = GimmickLamp.VOWS와 짝)
const SUPPER: Dictionary = {
	"h_bram": "숲에서 혼자 먹던 것보다 맛이 없소. …그런데 더 먹게 되는군.",
	"h_brann": "이번에도 앞은 내가 서. 미끼 말고.",
	"h_kas": "떠나도 된다길래. 하루 더 있어 봤지.",
	"h_sera": "여기 밥값은 정말 안 세는 거죠?",
	"h_elin": "다녀오시면 기침부터 봐 드릴게요. 다 살아 계시죠?",
}


## 마지막 저녁에 꺼내다 마는 다음 이야기 (2막의 동료 사연, docs/changes/draft/act2-companion-stars.md). 한 사람만
const SUPPER_NEXT: Dictionary = {
	"h_bram": "…그 굴 앞에서 말이오. 새끼 우는 소리를 들었소. …아니, 다녀와서 말하겠소.",
	"h_brann": "야, 그 용병대 말인데. 다음에 누굴 팔 건지 내가 들은 게… 아니다. 밥 먹어.",
	"h_kas": "태운 문서 말이야. 그게 사본이면… 국이 식는군.",
	"h_sera": "그 가죽, 아직 제가 갖고 있어요. 주인이 누구냐면요. …나중에요. 셈이 길어요.",
	"h_elin": "병동에, 아직 못 재운 분들이… 아니에요. 오늘은 다 드시고 이야기해요.",
}


static func rules() -> BaronRules:
	return load(RULES_PATH)


# ── 8일 선발대 ────────────────────────────────────────

## 웨이브마다 적의 수: 기본 3 · 감찰 S · A −1 · C +1 · 마차에서 명령서를 봤으면 −1 · 아무리 줄어도 둘
static func vanguard_count(run: RunState) -> int:
	var r: BaronRules = rules()
	var n: int = r.vanguard_size
	match String(run.territory.audit.result.get("grade", "")):
		"S", "A":
			n -= 1
		"C":
			n += 1
	if run.field_flags.has("audit7:orders"):
		n -= 1
	return maxi(maxi(n, r.vanguard_least) - SebasErrand.drops(run.field_flags, "vanguard"), 1)


static func vanguard_waves(run: RunState) -> Array[Dictionary]:
	var r: BaronRules = rules()
	var out: Array[Dictionary] = []
	for line: String in r.vanguard_waves:
		var enemies: Array[String] = []
		enemies.assign(line.split("|", false).slice(0, vanguard_count(run)))
		out.append({"enemies": enemies, "level": r.vanguard_level})
	return out


# ── 10일 준비 ─────────────────────────────────────────

## 해 질 녘에 준비를 물을 때인가: 10일부터, 아직 안 골랐고 결전이 안 끝났을 때
static func prep_due(run: RunState) -> bool:
	return run.next_night_day() >= run.rescue_log.story_date(rules().prep_day) and not run.field_flags.has("prep10_pick") and not run.field_flags.has("act_won") and not run.opening.west_phase()


## 부탁을 들어 줄 수 있는 동료 (서약했고 지금 곁에 있는 다섯)
static func bond_list(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for h: Dictionary in run.hunter_list:
		var named: String = String(h.get("named", ""))
		if SUPPER.has(named) and not out.has(named):
			out.append(named)
	return out


## 금고를 엶 (10일, 하나만): blood 피를 통째로 삼 · bribe 횃불지기 매수 (결전 첫 · 둘째 전투에서 적 하나씩 빠짐)
const GOLD_KEY: String = "prep10:gold"


static func gold_block(run: RunState, id: String) -> String:
	if run.field_flags.has(GOLD_KEY):
		return "금고는 이미 열었습니다"
	var cost: int = rules().gold_blood_cost if id == "blood" else rules().gold_bribe_cost
	return "" if run.territory.gold >= cost else "금화 %d 필요 (지금 %d)" % [cost, run.territory.gold]


static func open_vault(run: RunState, id: String) -> String:
	if gold_block(run, id) != "":
		return ""
	run.field_flags[GOLD_KEY] = id
	if id == "blood":
		run.territory.gold -= rules().gold_blood_cost
		run.territory.gain("blood", rules().gold_blood)
		return "장의사의 지하 통을 통째로 사들였습니다. 세바스: 「연도는 묻지 않았습니다. 향으로 보아 좋은 해였던 듯합니다.」 (금화 −%d · 피 +%d)" % [rules().gold_blood_cost, rules().gold_blood]
	run.territory.gold -= rules().gold_bribe_cost
	return "남작 성의 횃불지기 둘이 병가를 냈습니다. 세바스: 「전염병이라더군요. 금화로 옮는.」 (금화 −%d · 결전 첫 · 둘째 전투의 적 하나씩 빠짐)" % rules().gold_bribe_cost


static func pick_prep(run: RunState, id: String) -> void:
	run.field_flags["prep10_pick"] = id  # powder (부탁은 안 들음) · bond:<동료> (화약 + 그 동료의 부탁) · none (옛 저장)


## 고른 뒤 기록에 남길 말
static func pick_lines(pick: String) -> Array[String]:
	var kind: String = pick.get_slice(":", 0)
	if not PREP_TEXT.has(kind):
		return []
	var out: Array[String] = ["결전 준비: %s. 밤 지도에 「%s」 표시가 생깁니다." % [PREP_TEXT.powder.title, PREP_TEXT.powder.pin],
		"옆길: 「%s」%s. 안 가도 되고, 결전 전까지 언제든 갈 수 있습니다." % [PREP_TEXT.wolf.pin, " · 「%s」" % String(PREP_TEXT.bond.pin) % String(GimmickLamp.NAMES.get(pick.get_slice(":", 1), "")) if kind == "bond" else ""]]
	if kind == "bond":
		var who: String = pick.get_slice(":", 1)
		out.append("%s: 「%s」" % [String(GimmickLamp.NAMES.get(who, "")), String(BOND_ASK.get(who, ""))])
	return out


# ── 새벽 소식 ─────────────────────────────────────────

## 4일 밤 모닥불 (LieThread 요나스)을 두고 동료마다 한마디: [마셨을 때, 살렸을 때]. 새벽마다 한 사람씩
static var JONAS_SAID: Dictionary = GameText.dict("baron_plan", "JONAS_SAID")


## 새벽마다 한 번씩만 나오는 이음매 말 (3 ~ 10일). 말한 것은 field_flags의 told:<이름>
static func dawn_lines(run: RunState, new_day: int) -> Array[String]:
	var rows: Array = [
		["gallows", new_day == 3 and not run.rescue_log.oath_done.has("h_kas"), "우물가 마을 사람: 「내일 새벽에 검문소에서 하나 매단답니다. 장부를 훔쳐봤다나요.」"],
		["kas_ledger", new_day < 11 and BaronScenes.has_named(run, "h_kas"), "카스: 「남작 장부엔 평생 푼돈만 들어와. 그런데 7년 전에 한 번, 큰돈이 들어왔어. 준 사람 칸만 긁혀 있고.」"],
		["kas_valere", new_day >= 5 and new_day < 11 and BaronScenes.has_named(run, "h_kas"), "카스: 「그 긁힌 칸 밑에 서명 꼬리는 남았더군. 끝을 위로 올려 써. 글씨 배울 때 누가 말려 줬어야 할 버릇이지.」 아무도 웃지 않습니다. 세바스가 차를 새로 내오겠다고 합니다. 차는 아직 뜨거웠습니다."],
		["brann_debt", new_day >= 4 and new_day < 11 and BaronScenes.has_named(run, "h_brann"), "브란이 새벽부터 칼을 갈고 있습니다. 「거미줄에서 내려 준 값, 아직 안 냈어.」 얼마냐고 묻자 한참 셉니다. 「…비싸. 평생 갚아야겠는데.」"],
		["bram_ground", new_day >= 6 and new_day < 11 and BaronScenes.has_named(run, "h_bram"), "브람이 옛 사냥터에 다녀왔습니다. 덫은 놓지 않았답니다. 「개 밥그릇이 아직 있더군. 물만 채워 두고 왔소.」"],
		["sun_seal", new_day < 11 and BaronScenes.has_named(run, "h_sera"), "세라가 주워 온 수배서를 밝은 데서 봅니다. 이름 칸은 비었고 금화 500. 구석에 금빛 태양 도장이 찍혀 있습니다. 케일 남작의 도장입니다."],
		["two_carts", new_day == run.territory.rules.audit_day - 1, "우물가 소문: 「내일은 마차가 두 대라던데요. 감찰관이 둘인가?」"],
		["powder_road", new_day == run.rescue_log.story_date(rules().prep_day) and not run.field_flags.has("act_won"), "우물가 소문: 「남작 성으로 가는 화약 수레는 북쪽 고개로 온답니다.」"],
	]
	var out: Array[String] = []
	for row: Array in rows:
		if bool(row[1]) and not run.field_flags.has("told:" + String(row[0])):
			run.field_flags["told:" + String(row[0])] = true
			out.append(String(row[2]))
	if run.field_flags.has("jonas_end"):
		for named: String in JONAS_SAID:
			if BaronScenes.has_named(run, named) and not run.field_flags.has("told:jonas_" + named):
				run.field_flags["told:jonas_" + named] = true
				out.append(String(JONAS_SAID[named][0 if String(run.field_flags.get("jonas", "")) == "drank" else 1]))
				break
	return out


## 오늘 밤 지도에 놓을 준비 핀 모두 (C-325): 북쪽 화약 (메인)이 맨 앞, 옆길 둘은 뒤. 끝낸 것은 빠짐
static func prep_pins(flags: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in PREPS:
		var pin: Dictionary = prep_pin(flags, kind)
		if not pin.is_empty():
			out.append(pin)
	return out


## 준비 하나의 핀 ({} = 없음). 해 질 녘에 준비 이야기를 들은 뒤부터
static func prep_pin(flags: Dictionary, kind: String = "powder") -> Dictionary:
	var pick: String = String(flags.get("prep10_pick", ""))
	if not PREPS.has(pick.get_slice(":", 0)) or flags.has("prep10:" + kind) or flags.has("act_won") or (kind == "bond" and pick.get_slice(":", 0) != "bond"):
		return {}
	var row: Dictionary = rules().preps.get(kind, {})
	if row.is_empty():
		return {}
	var who: String = pick.get_slice(":", 1) if kind == "bond" else ""
	var name: String = String(GimmickLamp.NAMES.get(who, ""))
	var text: Dictionary = PREP_TEXT[kind]
	var pin: Dictionary = row.duplicate(true)
	if kind == "bond":
		var spot: Array = rules().bond_spots.get(who, [])
		if spot.size() < 2:
			return {}
		pin.site = spot[0]
		pin.enemies = spot[1]
	pin.merge({"id": kind, "who": who, "title": String(text.pin) % name if kind == "bond" else String(text.pin),
		"won": String(BOND_WON.get(who, String(text.won) % BattleTypes.josa(name, "이", "가"))) if kind == "bond" else String(text.won)}, true)
	return pin


## 준비를 끝냄 (밤 지도에서 그 핀을 이김) → 깃발
static func prep_done(flags: Dictionary, kind: String) -> void:
	if PREPS.has(kind):
		flags["prep10:" + kind] = String(flags.get("prep10_pick", "")).get_slice(":", 1) if kind == "bond" else true


# ── 12일 결전 ─────────────────────────────────────────

static func finale_battles(flags: Dictionary) -> Array:
	var out: Array = Array(rules().finale_battles)
	if flags.has("prep10:powder"):
		out[1] = "|".join(PackedStringArray(Array(String(out[1]).split("|", false)).filter(func(id: String) -> bool: return id != "powder_bandit")))
	var walked: int = int(flags.get(WALK_KEY, 1))  # 남작군 깃발이 바르그를 이길 때까지 걸어온 칸
	if walked <= 0:
		out[0] = _drop_last(String(out[0]))
	if String(flags.get("late:eyes", "")) == "scare":  # 10일 의사가 퍼뜨린 이야기에 병사 하나가 달아남 (LateDays)
		out[0] = _drop_last(String(out[0]))
	for i in 2:
		if walked >= int(rules().walk_extra[i]):
			out[i] = "%s|%s" % [out[i], rules().finale_extra]
		if i == 0 and String(flags.get(RulePath.KEY, "")) == "fear":  # 공포: 소문을 들은 적 하나가 달아남
			out[i] = _drop_last(String(out[i]))
		if String(flags.get(GOLD_KEY, "")) == "bribe":
			out[i] = _drop_last(String(out[i]))
		for n in SebasErrand.finale_less(flags, i):
			out[i] = _drop_last(String(out[i]))
	return out


const WALK_KEY: String = "baron_walk"


## 결전 한 판에서 맨 뒤 적 하나를 뺌 (적어도 둘은 남김: 준비를 다 겹쳐도 싸움은 싸움)
static func _drop_last(line: String) -> String:
	var list: PackedStringArray = line.split("|", false)
	return "|".join(list.slice(0, maxi(list.size() - 1, mini(list.size(), 2))))


## 깃발이 출발 칸에서 걸어온 칸을 적어 둠 (바르그를 이기면 그 자리에서 굳음)
static func note_walk(flags: Dictionary, walked: int) -> void:
	flags[WALK_KEY] = maxi(walked, 0)


## 「결전 적 +1」: 깃발이 지금 자리에서 멈추면 결전이 어떻게 되나 ("" = 그대로)
static func walk_text(flags: Dictionary) -> String:
	if not flags.has(WALK_KEY):
		return ""
	var walked: int = int(flags[WALK_KEY])
	if walked <= 0:
		return "결전 적 −1"
	var more: int = 0
	for n: int in rules().walk_extra:
		more += int(walked >= n)
	return "결전 적 +%d" % more if more > 0 else ""


## 이번 판 전투에 결전의 사정을 얹음: 못 온 동료 · 부탁을 들어 준 동료
static func fit_finale(run: RunState, encounter: EncounterData) -> void:
	encounter.bond = String(run.field_flags.get("prep10:bond", ""))
	var here: PackedStringArray = []
	for unit: UnitData in encounter.party:
		here.append(run.named_of(unit.id))
	var absent: PackedStringArray = []
	for named: String in run.rescue_log.oath_done:
		if GimmickLamp.VOWS.has(named) and not here.has(named):
			absent.append(named)
	encounter.absent = absent


## 12일 저녁 (다 함께 먹는 마지막 저녁)을 보여 줄 때인가: 바르그를 이겼고 결전에 처음 나가는 날
static func supper_due(run: RunState) -> bool:
	return run.field_flags.has("gate:east") and not run.field_flags.has("supper12") and not run.field_flags.has("act_won")
