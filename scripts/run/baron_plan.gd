class_name BaronPlan
extends RefCounted
## 새 이야기의 남작 사건 (C-260, 4 ~ 12일)에서 런이 묻는 것: 선발대 · 10일 준비 · 바르그 · 결전 구성 · 12일 저녁. 값은 BaronRules.
## 진행은 모두 RunState.field_flags에 적음 → 저장 · 밤 지도 (night.flags)가 그대로 봄.
## audit7:orders 명령서 · audit7:powder 화약 자국 · audit7:lamp 긁힌 문장 · audit7:asked 되물음 / vanguard "held" · "lost" / prep10_pick 고른 준비 ·
## prep10:powder · prep10:wolf · prep10:bond 끝낸 준비 (bond = 동료 id) / varg_road 바르그가 내려옴 / supper12 마지막 저녁을 먹음

## 동료의 부탁 한마디 (3성 사연, C-259가 들어오면 그 장면이 대신함)
const BOND_ASK: Dictionary = {
	"h_bram": "개들 무덤에 늑대가 꼬였소. 혼자 가려 했는데… 같이 가 주시겠소.",
	"h_brann": "나를 거미줄에 버리고 간 놈들이 큰길에 있대. 이번엔 앞에 내가 서.",
	"h_kas": "빚 문서 몇 장이 아직 남아 있어. 태우는 데 손이 하나 더 필요하군.",
	"h_sera": "옛 동료들이 사냥감 값을 또 매기고 있어요. 셈을 끝내고 싶어요.",
	"h_elin": "묘지에 아직 인사를 못 한 환자들이 있어요. 같이 가 주실래요?",
}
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


# ── 8일 선발대 ────────────────────────────────────────

## 웨이브마다 적의 수: 기본 3 · 감찰 S · A −1 · C +1 · 마차에서 명령서를 봤으면 −1 · 아무리 줄어도 둘
static func vanguard_count(run: RunState) -> int:
	var r: BaronRules = BaronRules.kept()
	var n: int = r.vanguard_size
	match String(run.territory.audit.result.get("grade", "")):
		"S", "A":
			n -= 1
		"C":
			n += 1
	if run.field_flags.has(Flags.AUDIT7 + "orders"):
		n -= 1
	return maxi(maxi(n, r.vanguard_least) - ErrandEffects.drops(run.field_flags, "vanguard"), 1)


static func vanguard_waves(run: RunState) -> Array[Dictionary]:
	var r: BaronRules = BaronRules.kept()
	var out: Array[Dictionary] = []
	for line: String in r.vanguard_waves:
		var enemies: Array[String] = []
		enemies.assign(line.split("|", false).slice(0, vanguard_count(run)))
		out.append({"enemies": enemies, "level": r.vanguard_level})
	return out


# ── 10일 준비 ─────────────────────────────────────────

## 해 질 녘에 준비를 물을 때인가: 10일부터, 아직 안 골랐고 결전이 안 끝났을 때
static func prep_due(run: RunState) -> bool:
	return run.next_night_day() >= run.rescue_log.story_date(BaronRules.kept().prep_day) and not run.field_flags.has(Flags.PREP10_PICK) and not run.field_flags.has(Flags.ACT_WON) and not run.opening.west_phase()


## 오늘 밤 안 나가면 이야기가 멈추거나 사라지는 것이 있나 (광장 축제를 안 묻는 밤): 서장 · 6일 수상한 상자 · 성을 지키는 밤 · 10일 준비 · 바르그가 내려온 뒤 ~ 1막 끝.
## 감찰 날과 막의 마지막 날은 VillageLife.roll_festival이 봄
static func must_go_out(run: RunState) -> bool:
	var night: int = run.territory.day
	return run.opening.active() or run.defense.hunters_due() or night == run.territory.rules.audit_trap_day or night == run.rescue_log.story_date(BaronRules.kept().prep_day) \
		or ((run.field_flags.has(Flags.VARG_ROAD) or run.field_flags.has(Flags.GATE + "east")) and not run.field_flags.has(Flags.ACT_WON))


## 부탁을 들어 줄 수 있는 동료 (서약했고 지금 곁에 있는 다섯)
static func bond_list(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for h: Dictionary in run.hunter_list:
		var named: String = String(h.get("named", ""))
		if SUPPER.has(named) and not out.has(named):
			out.append(named)
	return out


static func gold_block(run: RunState, id: String) -> String:
	if run.field_flags.has(FinalePlan.GOLD_KEY):
		return "금고는 이미 열었습니다"
	var cost: int = BaronRules.kept().gold_blood_cost if id == "blood" else BaronRules.kept().gold_bribe_cost
	return "" if run.territory.gold >= cost else "금화 %d 필요 (지금 %d)" % [cost, run.territory.gold]


static func open_vault(run: RunState, id: String) -> String:
	if gold_block(run, id) != "":
		return ""
	run.field_flags[FinalePlan.GOLD_KEY] = id
	if id == "blood":
		run.territory.gold -= BaronRules.kept().gold_blood_cost
		run.territory.gain("blood", BaronRules.kept().gold_blood)
		return "장의사의 지하 통을 통째로 사들였습니다. 세바스: 「연도는 묻지 않았습니다. 향으로 보아 좋은 해였던 듯합니다.」 (금화 −%d · 피 +%d)" % [BaronRules.kept().gold_blood_cost, BaronRules.kept().gold_blood]
	run.territory.gold -= BaronRules.kept().gold_bribe_cost
	return "남작 성의 횃불지기 둘이 병가를 냈습니다. 세바스: 「전염병이라더군요. 금화로 옮는.」 (금화 −%d · 결전 첫 · 둘째 전투의 적 하나씩 빠짐)" % BaronRules.kept().gold_bribe_cost


## 옆길 하나는 지금 다스리는 길의 일로 굳음 (그 뒤 저울이 바뀌어도 그대로)
static func road_now(run: RunState) -> String:
	var path: String = RulePath.of(run.territory)
	return path if path != "" else "wolf"


static func pick_prep(run: RunState, id: String) -> void:
	run.field_flags[Flags.ROAD10] = road_now(run)
	run.field_flags[Flags.ROAD10_DAY] = run.next_night_day()
	run.field_flags[Flags.PREP10_PICK] = id  # powder (부탁은 안 들음) · bond:<동료> (화약 + 그 동료의 부탁) · none (옛 저장)


## 고른 뒤 기록에 남길 말
static func pick_lines(pick: String, road: String = "wolf") -> Array[String]:
	var kind: String = pick.get_slice(":", 0)
	if not FinalePlan.PREP_TEXT.has(kind):
		return []
	var out: Array[String] = ["결전 준비: %s. 밤 지도에 「%s」 표시가 생깁니다." % [FinalePlan.PREP_TEXT.powder.title, FinalePlan.PREP_TEXT.powder.pin],
		"옆길: 「%s」%s. %s" % [FinalePlan.PREP_TEXT[road].pin, " · 「%s」" % String(FinalePlan.PREP_TEXT.bond.pin) % String(Vows.NAMES.get(pick.get_slice(":", 1), "")) if kind == "bond" else "", String((FinalePlan.PREP_TEXT[road] as Dictionary).get("when", "안 가도 되고, 결전 전까지 언제든 갈 수 있습니다."))]]
	if kind == "bond":
		var who: String = pick.get_slice(":", 1)
		out.append("%s: 「%s」" % [String(Vows.NAMES.get(who, "")), String(BOND_ASK.get(who, ""))])
	return out


## 새벽: 길의 옆길을 이틀 밤 안에 안 갔으면 뒤탈 ([] = 없음)
static func road_dawn(run: RunState, new_day: int) -> Array[String]:
	var f: Dictionary = run.field_flags
	var road: String = FinalePlan.road_of(f)
	if not FinalePlan.road_rules().has(road) or f.has(Flags.PREP10 + road) or f.has(Flags.ROAD10_END) or f.has(Flags.ACT_WON) or new_day < int(f.get(Flags.ROAD10_DAY, new_day)) + run.territory.rules.road10_nights:
		return []
	f[Flags.ROAD10_END] = "missed"
	var miss: Dictionary = FinalePlan.road_rules()[road].miss
	var tail: PackedStringArray = []
	var people: Array[Dictionary] = run.territory.book.people
	if int(miss.lost) > 0 and people.size() > 1:
		var gone: Dictionary = people[-1]
		run.territory.book.remove(gone)
		tail.append("%s 돌아오지 않음" % BattleTypes.josa(String(gone.name), "이", "가"))
	tail.append("의심 %+d" % LieThread.move(run, int(miss.suspicion), String(FinalePlan.PREP_TEXT[road].pin)))
	return ["%s (%s)" % [String(FinalePlan.PREP_TEXT[road].miss), " · ".join(tail)]]


# ── 새벽 소식 ─────────────────────────────────────────

## 4일 밤 모닥불 (LieThread 요나스)을 두고 동료마다 한마디: [마셨을 때, 살렸을 때]. 새벽마다 한 사람씩
static var JONAS_SAID: Dictionary = GameText.dict("baron_plan", "JONAS_SAID")


## 새벽마다 한 번씩만 나오는 이음매 말 (3 ~ 10일). 말한 것은 field_flags의 told:<이름>
static func dawn_lines(run: RunState, new_day: int) -> Array[String]:
	var rows: Array = [
		["gallows", new_day == 3 and not run.rescue_log.oath_done.has("h_kas"), "우물가 마을 사람: 「내일 새벽에 검문소에서 하나 매단답니다. 장부를 훔쳐봤다나요.」"],
		["kas_ledger", new_day < 11 and run.has_named("h_kas"), "카스: 「남작 장부엔 평생 푼돈만 들어와. 그런데 7년 전에 한 번, 큰돈이 들어왔어. 준 사람 칸만 긁혀 있고.」"],
		["kas_valere", new_day >= 5 and new_day < 11 and run.has_named("h_kas"), "카스: 「그 긁힌 칸 밑에 서명 꼬리는 남았더군. 끝을 위로 올려 써. 글씨 배울 때 누가 말려 줬어야 할 버릇이지.」 아무도 웃지 않습니다. 세바스가 차를 새로 내오겠다고 합니다. 차는 아직 뜨거웠습니다."],

	]
	rows.append(["mule", run.field_flags.has(Flags.PREP10 + "powder"), "어젯밤 엎은 화약 수레의 노새가 문 앞까지 따라왔습니다. 토빈이 이름을 「화약」이라고 지었습니다."])
	var best: String = _longest_mate(run)  # 모닥불 이야기는 가장 오래 함께 싸운 한 사람만
	if run.field_flags.has(Flags.JONAS_END) and JONAS_SAID.has(best):
		rows.append(["jonas", true, String(JONAS_SAID[best][0 if String(run.field_flags.get(Flags.JONAS, "")) == "drank" else 1])])
	for row: Array in rows:  # 하루에 하나만. 나머지는 다음 새벽으로
		if bool(row[1]) and not run.field_flags.has(Flags.TOLD + String(row[0])):
			run.field_flags[Flags.TOLD + String(row[0])] = true
			return [String(row[2])]
	return []


static func _longest_mate(run: RunState) -> String:
	var best: String = ""
	for h: Dictionary in run.hunter_list:
		var named: String = String(h.get("named", ""))
		if named != "" and (best == "" or run.stories.wins_of(named) > run.stories.wins_of(best)):
			best = named
	return best


# ── 12일 결전 ─────────────────────────────────────────

## 이번 판 전투에 결전의 사정을 얹음: 못 온 동료 · 부탁을 들어 준 동료
static func fit_finale(run: RunState, encounter: EncounterData) -> void:
	encounter.bond = String(run.field_flags.get(Flags.PREP10 + "bond", ""))
	var here: PackedStringArray = []
	for unit: UnitData in encounter.party:
		here.append(run.named_of(unit.id))
	var absent: PackedStringArray = []
	for named: String in run.rescue_log.oath_done:
		if Vows.VOWS.has(named) and not here.has(named):
			absent.append(named)
	encounter.absent = absent


## 결전의 적 수에 맞춤: 남작 판은 호위가 몰려오고 호위마다 약하게, 성벽 · 안뜰은 하나하나의 전리품을 줄임
static func fit_guards(encounter: EncounterData, foes: Array) -> void:
	var r: BaronRules = BaronRules.kept()
	if not foes.has("baron"):
		encounter.exp_mult = r.finale_loot
		encounter.gold_mult *= r.finale_loot
		encounter.blood_mult *= r.finale_loot
		return
	encounter.guards = {"squads": r.finale_guards, "least": r.finale_guard_least, "rest": r.finale_guard_rest}
	for id: String in foes + Array("|".join(r.finale_guards).split("|", false)):
		if id != "baron":
			encounter.enemy_unit_mult[id] = r.finale_guard_mult


## 12일 저녁 (다 함께 먹는 마지막 저녁)을 보여 줄 때인가: 바르그를 이겼고 결전에 처음 나가는 날
static func supper_due(run: RunState) -> bool:
	return run.field_flags.has(Flags.GATE + "east") and not run.field_flags.has(Flags.SUPPER12) and not run.field_flags.has(Flags.ACT_WON)
