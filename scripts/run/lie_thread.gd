class_name LieThread
extends RefCounted
## 「거짓말 한 줄기」 (새 이야기): 1일 저녁 고른 핑계 하나가 2 · 3 · 6일 낮 사람들의 입에서 돌아오고, 7일 식탁에서 남작이 되물음.
## 4일 밤의 나그네 (요나스)는 5일 낮에 가족으로 (마셨으면) 또는 제 발로 (살렸으면) 찾아옴. 그 밖의 날엔 어젯밤 나쁜 짓에 한 사람이 반응함.
## 하루 많아야 하나. 저절로 창이 뜨지 않고 지도에서 그 사람을 누름. 화면은 LieUi · LieScenes. 숫자는 TerritoryRules lie_*.
## 상태는 모두 RunState.field_flags (저장 · 밤 지도가 그대로 봄): alibi 고른 핑계 · alibi_slip 말이 어긋난 장면 / jonas "drank" · "sipped" · "spared" · jonas_day 그 밤 · jonas_end 끝맺음 /
## (어젯밤 한 짓은 NightMemo) lie:day 오늘 정한 날 · lie:scene 오늘 사람 · lie:who 그 영지민 · lie:open 아직 안 만남 / lie:said:<장면> 대답한 핑계 / lie:seen 놓친 목격자 합 · lie:end:<종류> 그 이야기를 어떻게 다뤘나 (soft · hard · none) · lie:lit_day 불빛 이야기를 들은 날

const ALIBIS: PackedStringArray = ["sick", "pray", "sleep"]
## 핑계: 고르는 말 · 남이 옮기는 말 (남작이 글자 그대로 되물음) · 세바스의 한마디
static var ALIBI: Dictionary = GameText.dict("lie_thread", "ALIBI")
## 「7년 뒤」의 공백 (떠돌며 숨는 법을 배운 시간)을 짐작하게 하는 조각: 7일 식탁 table · 창가 window · 10일 doctor · 12일 supper. [사람, 글, 표정]
static var ROAD: Dictionary = GameText.dict("lie_thread", "ROAD")
## 정해진 사람들의 물음 (차례대로 하나씩). hole = 핑계마다 어긋나 보이는 구석 · answers = 핑계마다 맞는 대답
static var TALKS: Dictionary = GameText.dict("lie_thread", "TALKS")
static var GIFTS: Dictionary = GameText.dict("lie_thread", "GIFTS")
const TRUST_MAX: int = 3
## 이만큼이면 감찰 뒤 마을이 한목소리로 감싸 줌
const TRUST_HOLD: int = 2
## 움막 창에서 뒷문이 보일 때 (2일): 첫마디가 하나 더. 어긋나면 의심이 더 큼
const BACK_DOOR: String = "아, 그리고요. 저희 움막 창에서 영주 집 뒷문이 바로 보이더라고요. 새벽에 문이 열리던데… 맨발이셨어요."
## 정해진 날의 차례
const TALK_ORDER: PackedStringArray = ["window", "wine", "mirror"]
## 어젯밤 나쁜 짓의 반응: 사람의 말 → 웃어넘김 (soft) · 겁을 줌 (hard) · 값이 되는 것을 챙김 (take). 얻고 잃는 것은 outcomes
static var REACTS: Dictionary = GameText.dict("lie_thread", "REACTS")
## 불빛 속에서 여러 번 낚아챈 밤 (목격자는 놓치지 않음): 멀리서 본 빛 이야기
## 정해진 물음의 날에도 어젯밤이 묻어남: 첫마디 앞에 붙는 말 (놓친 목격자 · 불빛)
const LEAD: Dictionary = {
	"witness": "그보다 영주님, 새벽에 웬 사람이 신발도 없이 뛰어왔어요. 숲에 손이 있대요. 빵을 줬더니 울더라고요.",
}
## 그 이야기가 끝난 뒤에도 하루 종일 도는 말풍선
const GOSSIP: Dictionary = {
	"witness": ["손만 나왔대.", "문 잠갔어? 두 번?", "못 들은 걸로 하자."],
	"drank": ["그 모닥불, 누가 껐대?", "신발은 왜 벗었을까.", "오늘은 숲에 안 가."],
}
## 어젯밤 모닥불 옆의 사람 (4일 밤): 이름 있는 유일한 나그네. 가족 = 한나 · 딸 리제
const JONAS_PEOPLE: Array[Dictionary] = [
	{"name": "한나", "gender": "f", "years": 31, "traits": ["diligent"], "skills": {"cook": 1}},
	{"name": "요나스", "gender": "m", "years": 34, "traits": ["sturdy"], "skills": {"wood": 2}},
]
## 끝맺음 (jonas_end)마다 12일 저녁 식탁에서 한나 · 요나스가 하는 말 [이름, 초상, 말]
const SUPPER: Dictionary = {
	"lied": ["한나", "hanna", "한 그릇은 덮어 뒀어요. 그이가 늦어서요. …식어도 먹는 사람이에요."],
	"truth": ["한나", "hanna", "장갑, 끼고 가세요. 밖이 추워요. …그 사람한테 하려던 말이었는데."],
	"dream": ["요나스", "jonas", "숲에 가시거든 모닥불에 장작 좀 부탁드려요. 누가 졸고 있을지 모르니까."],
	"known": ["요나스", "jonas", "제 옆에 앉아 계셨던 것처럼, 돌아와서도 거기 앉으세요. 자리 맡아 둘게요."],
}


static func on(run: RunState) -> bool:
	return run != null and run.territory != null


static func alibi(run: RunState) -> String:
	return String(run.field_flags.get(Flags.ALIBI, ""))


## 남이 옮기는 그 말. 안 고른 옛 저장은 앓아누움 (늘 하던 기침)
static func said(run: RunState) -> String:
	return String(ALIBI[alibi(run) if ALIBI.has(alibi(run)) else "sick"].said)


## 나갈 때 핑계를 고를 차례인가: 아직 안 골랐고 감찰 전. 1일 저녁 한 번
static func alibi_due(run: RunState) -> bool:
	return on(run) and alibi(run) == "" and run.territory.day < run.territory.rules.audit_day and run.territory.audit.result.is_empty()


static func pick_alibi(run: RunState, id: String) -> String:
	if not ALIBI.has(id) or alibi(run) != "":
		return ""
	run.field_flags[Flags.ALIBI] = id
	return "내가 한 말 (%d일 밤): 「%s」. 세바스: 「%s」" % [run.territory.day, ALIBI[id].said, ALIBI[id].sebas]


## 말이 어긋난 장면에서 한 말 ("" = 어긋난 적 없음): 그 핑계 id
static func slipped(run: RunState) -> String:
	var at: String = String(run.field_flags.get(Flags.ALIBI_SLIP, ""))
	return String(run.field_flags.get(Flags.LIE + "said:" + at, "")) if at != "" else ""


## 일지에 남는 「내가 한 말」: 언제나 다시 볼 수 있음
static func journal(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not on(run):
		return out
	if alibi(run) != "":
		out.append("첫날 밤에는 「%s」" % said(run))
		out.append(trust_help(run))
	for id: String in TALK_ORDER:
		var a: String = String(run.field_flags.get(Flags.LIE + "said:" + id, ""))
		if ALIBI.has(a):
			out.append("%s: %s%s" % [TALKS[id].todo, TALKS[id].answers[a], "" if a == alibi(run) else "  — 첫날 한 말과 어긋남"])
	match String(run.field_flags.get(Flags.JONAS_END, "")):
		"lied":
			out.append("한나에게: 「못 봤어」")
		"truth":
			out.append("한나에게: 「내가 봤어. 마지막까지」")
		"dream":
			out.append("요나스에게: 「꿈이야」")
		"known":
			out.append("요나스에게: 「불이 꺼져 가길래」")
	return out


## 「1막 완료」 화면의 줄: 이 판의 거짓말 · 마신 사람
static func summary(run: RunState) -> PackedStringArray:
	var f: Dictionary = run.field_flags
	var drunk: int = int(f.get(Flags.LIE + "drunk", 0)) + (1 if String(f.get(Flags.JONAS, "")) == "drank" else 0)
	var kept: String = {"vouched": "식탁에서도 지켰다", "kept": "식탁에서 겨우 지켰다", "broken": "식탁에서 바꿨다"}.get(String(f.get(Flags.AUDIT7 + "alibi", "")), "")
	var out: PackedStringArray = ["내가 한 말: 「%s」%s · %s" % [said(run), " (%s)" % kept if kept != "" else "", trust_text(run)],
		"마신 나그네 %s · 놓친 목격자 %d명" % ["%d명" % drunk if drunk > 0 else "없음", int(f.get(Flags.LIE + "seen", 0))]]
	var end: String = {"lied": "한나는 아직 밥을 한 그릇 더 뜬다", "truth": "한나는 장갑의 나머지 한 짝을 떠 주었다", "sent": "한나와 리제는 남쪽에서 기다린다", "dream": "요나스는 좋은 꿈을 꾸었다", "known": "요나스는 평생 꿈이라고 하기로 했다"}.get(String(f.get(Flags.JONAS_END, "")), "")
	if end != "":
		out.append(end)
	return out


# ── 오늘의 사람 ───────────────────────────────────────

## 오늘 만날 사람 {id, kind: talk · visit · react, who 영지민 id (visit = 0), todo, bubble}. 없으면 {}. 하루의 첫 물음에 정해 둠
static func today(run: RunState) -> Dictionary:
	if not on(run) or run.territory.day < 2:
		return {}
	var f: Dictionary = run.field_flags
	if int(f.get(Flags.LIE + "day", 0)) != run.territory.day:
		if f.has(Flags.LIE + "open"):  # 어제 해 질 녘을 그냥 지나간 판 (바로 새벽으로 넘김)
			miss(run)
		_plan(run)
	if not f.has(Flags.LIE + "open") or (run.territory.day == 2 and run.territory.minute < run.territory.rules.lie_first_minute):  # 2일 아침은 할 일이 많으니 첫 물음은 오후에
		return {}
	var id: String = String(f.get(Flags.LIE + "scene", ""))
	var out: Dictionary = {"id": id, "kind": "talk", "who": int(f.get(Flags.LIE + "who", 0))}
	if TALKS.has(id):
		out.merge({"todo": TALKS[id].todo, "bubble": TALKS[id].bubble})
	elif id.begins_with("late:"):
		var late: Dictionary = LateDays.ROWS[id.trim_prefix("late:")]
		out.merge({"kind": "visit", "who": 0, "todo": late.todo, "bubble": late.bubble}, true)
	elif id == "march":
		out.merge({"kind": "visit", "who": 0, "todo": "큰길의 행렬", "bubble": "저 마을, 불이 켜져 있어."}, true)
	elif id.begins_with("jonas"):
		var drank: bool = String(f.get(Flags.JONAS, "")) == "drank"
		out.merge({"kind": "visit", "who": 0, "todo": "문 앞의 두 사람" if drank else "문 앞의 세 사람", "bubble": "아빠, 여기 있어?" if drank else "여기 맞지? 제일 따뜻한 집."}, true)
	else:
		var row: Dictionary = react_row(id)
		if row.is_empty():
			return {}
		out.merge({"kind": "react", "todo": row.todo, "bubble": row.bubble}, true)
	if out.kind != "visit" and run.territory.book.by_id(int(out.who)).is_empty():  # 그 사람이 떠났으면 다른 사람이
		f[Flags.LIE + "who"] = _pick_person(run, id)
		out.who = int(f[Flags.LIE + "who"])
		if int(out.who) == 0:
			return {}
	return out


static func react_row(id: String) -> Dictionary:
	var kind: String = id.get_slice(":", 0)
	var list: Array = REACTS.get(kind, [])
	var i: int = int(id.get_slice(":", 1))
	return list[i] if i < list.size() else {}


## 오늘 하나를 정함: 요나스 → (감찰 전 밀린 물음) → 어젯밤 나쁜 짓 → 정해진 물음
static func _plan(run: RunState) -> void:
	var f: Dictionary = run.field_flags
	var t: TerritoryLogic = run.territory
	f[Flags.LIE + "day"] = t.day
	for key: String in ["lie:open", "lie:scene", "lie:who"]:
		f.erase(key)
	f[Flags.LIE + "seen"] = int(f.get(Flags.LIE + "seen", 0)) + NightMemo.count(f, t.day - 1, NightMemo.WITNESS)  # 7일 식탁 · 1막 완료 화면이 셈
	f[Flags.LIE + "drunk"] = int(f.get(Flags.LIE + "drunk", 0)) + NightMemo.count(f, t.day - 1, NightMemo.DRANK)
	var talk: String = _next_talk(run)
	var id: String = ""
	if f.has(Flags.JONAS) and not f.has(Flags.JONAS_END) and t.day > int(f.get(Flags.JONAS_DAY, 0)):
		id = "jonas"  # 5일이면 피난민 행렬 끝에 섞여 옴 (LieScenes)
	elif t.audit.refugee_due(t.day):
		id = "march"
	elif talk != "" and t.day <= int(t.rules.lie_days.wine):
		id = talk
	elif LateDays.due(run) != "":  # 감찰 뒤 8 ~ 11일: 문 앞에 오는 사람
		id = "late:" + LateDays.due(run)
	else:
		id = _react_id(run)
		if id == "" or (talk != "" and t.day == t.rules.audit_day):  # 7일 저녁 전에 마지막 물음까지
			id = talk if talk != "" else id
	if id == "":
		return
	var at_door: bool = id in ["jonas", "march"] or id.begins_with("late:")
	var who: int = 0 if at_door else _pick_person(run, id)
	if not at_door and who == 0:
		return
	f[Flags.LIE + "scene"] = id
	f[Flags.LIE + "who"] = who
	f[Flags.LIE + "open"] = true


## 아직 안 지나간 정해진 물음 (그날이 됐고 감찰 전). 없으면 ""
static func _next_talk(run: RunState) -> String:
	var t: TerritoryLogic = run.territory
	if alibi(run) == "" or t.day > t.rules.audit_day or not t.audit.result.is_empty():
		return ""
	for id: String in TALK_ORDER:
		if t.day >= int(t.rules.lie_days[id]) and not run.field_flags.has(Flags.LIE + "said:" + id):
			return id
	return ""


## 어젯밤 무엇을 남겼나: "witness" 놓친 목격자 · "drank" 마신 나그네 · "" 조용함
static func last_kind(run: RunState) -> String:
	return NightMemo.worst(run.field_flags, run.territory.day - 1)


## 어젯밤 한 짓 → 반응 하나 ("witness:1"). 같은 말이 이어지지 않게 차례로
static func _react_id(run: RunState) -> String:
	var kind: String = last_kind(run)
	var f: Dictionary = run.field_flags
	if kind == "":
		return ""
	var n: int = int(f.get(Flags.LIE + "n:" + kind, 0))
	f[Flags.LIE + "n:" + kind] = n + 1
	return "%s:%d" % [kind, n % (REACTS[kind] as Array).size()]


## 정해진 물음 앞에 붙는 어젯밤 한마디 ("" = 없음)
static func lead(run: RunState) -> String:
	return String(LEAD.get(last_kind(run), ""))


## 오늘의 사람을 만난 뒤에도 도는 말풍선 ("" = 조용한 밤이었음)
static func gossip(run: RunState, roll: int) -> String:
	var list: Array = GOSSIP.get(last_kind(run), []) if on(run) else []
	return String(list[absi(roll) % list.size()]) if not list.is_empty() else ""


static func _pick_person(run: RunState, id: String) -> int:
	var t: TerritoryLogic = run.territory
	var pool: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return not bool(p.get("down", false)))
	if pool.is_empty():
		return 0
	if id == "window":
		for p: Dictionary in pool:
			if String(p.name) == "토빈":
				return int(p.id)
	if id == "wine":
		for b: Dictionary in t.buildings:
			if String(b.id) == "canteen":
				var crew: Array[Dictionary] = t.book.seated(int(b.uid), "day")
				if not crew.is_empty():
					return int(crew[0].id)
	var rest: Array[Dictionary] = pool.filter(func(p: Dictionary) -> bool: return not t.book.is_story(p))
	var from: Array[Dictionary] = rest if not rest.is_empty() else pool
	return int(from[absi(hash("%s:%d" % [id, t.day])) % from.size()].id)


# ── 고르기 전에 보이는 것 ─────────────────────────────

## 이 사람에게 할 수 있는 대답마다 얻고 잃는 것 (ChoiceFx) {대답: fx}. 단추 글 · 결과 · 테스트가 모두 이것을 봄
static func outcomes(run: RunState, id: String) -> Dictionary:
	var r: TerritoryRules = run.territory.rules
	var out: Dictionary = {}
	if TALKS.has(id):
		for a: String in ALIBIS:
			if a == alibi(run):
				out[a] = {"trust": 1, "suspicion": r.lie_trap_suspicion if (TALKS[id] as Dictionary).has("trap") else -r.lie_match_cut - cough(run)}
				continue
			out[a] = (r.lie_gifts[a] as Dictionary).duplicate()
			out[a]["suspicion"] = r.lie_slip_suspicion + (r.lie_door_suspicion if id == "window" and sees_back_door(run) else 0)
			out[a]["heard"] = 1
		if id == "mirror":
			out["buy"] = {"suspicion": -r.lie_react_cut, "gold": -r.lie_mirror_gold}
		return out
	match id:
		"march":
			return {"all": {"people": 4, "mood": r.refugee_mood, "suspicion": r.refugee_suspicion_all, "scale": int(r.refugee_scale.all)},
				"no_priest": {"people": 3, "suspicion": r.refugee_suspicion_some, "scale": int(r.refugee_scale.no_priest)},
				"away": {"mood": -r.refugee_mood, "scale": int(r.refugee_scale.away)}}
		"jonas":
			if String(run.field_flags.get(Flags.JONAS, "")) == "drank":
				return {"lied": {"people": 1, "who": "한나", "who_mood": r.lie_lied_mood},
					"truth": {"people": 1, "mood": r.lie_truth_mood, "suspicion": r.lie_truth_suspicion},
					"sent": {"suspicion": -r.lie_send_cut, "gold": -r.lie_send_gold}}
			return {"dream": {"people": 2, "suspicion": -r.lie_spared_cut},
				"known": {"people": 2, "plank": r.lie_known_plank, "who": "두 사람", "who_mood": r.lie_known_mood, "suspicion": r.lie_hint_suspicion}}
	var finds: Array = r.lie_take.get(id.get_slice(":", 0), [{}])  # 이야기마다 챙기는 물건이 다름
	var found: Dictionary = (finds[int(id.get_slice(":", 1)) % finds.size()] as Dictionary).duplicate()
	found["suspicion"] = r.lie_take_suspicion
	return {"soft": {"suspicion": -r.lie_react_cut - cough(run), "mood": r.lie_soft_mood, "scale": r.lie_soft_scale},
		"hard": {"suspicion": -r.lie_hard_cut - cough(run), "mood": r.lie_hard_mood, "scale": -r.lie_hard_scale},
		"take": found}


## 단추 글: 대답 + 다음 줄에 얻고 잃는 것
static func option_text(run: RunState, words: String, fx: Dictionary) -> String:
	return words + "\n" + ChoiceFx.text(fx, run.territory)


## 고른 대로 바뀌고 「 (…)」 글
static func settle(run: RunState, fx: Dictionary, why: String) -> String:
	var done: Dictionary = ChoiceFx.apply(run.territory, fx, why)
	return ChoiceFx.done_text(ChoiceFx.merged({"people": fx.people} if fx.has("people") else {}, done))


# ── 대답 ──────────────────────────────────────────────

static func _close(run: RunState) -> void:
	run.field_flags.erase(Flags.LIE + "open")


## 의심을 바꾸고 실제로 바뀐 만큼 (LateDays도 씀)
static func move(run: RunState, amount: int, why: String) -> int:
	return _sus(run, amount, why)


## 「마을의 믿음」 0 ~ 3 (내 말을 마을이 얼마나 믿나): 첫날 한 말과 같게 대답한 수 + 심부름으로 얻은 것
static func trust(run: RunState) -> int:
	var n: int = int(run.field_flags.get(Flags.LIE + "trust", 0))
	for id: String in TALK_ORDER:
		if alibi(run) != "" and String(run.field_flags.get(Flags.LIE + "said:" + id, "")) == alibi(run):
			n += 1
	return clampi(n, 0, TRUST_MAX)


static func add_trust(run: RunState) -> void:
	run.field_flags[Flags.LIE + "trust"] = int(run.field_flags.get(Flags.LIE + "trust", 0)) + 1


static func trust_text(run: RunState) -> String:
	return "마을의 믿음 %d/%d" % [trust(run), TRUST_MAX]


## 일지에 덧붙는 설명: 무엇이고 무엇이 좋은가
static func trust_help(run: RunState) -> String:
	var n: int = trust(run)
	var need: String = "이대로면 감찰 뒤 병사들 앞에서 마을이 나를 감싸 줍니다" if n >= TRUST_HOLD else "%d이 되면 감찰 뒤 병사들 앞에서 마을이 나를 감싸 줍니다" % TRUST_HOLD
	return "%s — 첫날 한 말을 똑같이 지킬 때마다 +1. %s." % [trust_text(run), need]


## 감찰 뒤 마을이 한목소리로 감싸 주는가: 둘 이상 믿게 했고, 식탁에서 말을 바꾸지 않음
static func trusted(run: RunState) -> bool:
	return trust(run) >= TRUST_HOLD and String(run.field_flags.get(Flags.AUDIT7 + "alibi", "")) != "broken"


static func lives(run: RunState, name: String) -> bool:
	return run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == name)


## 첫 움막이 영주 집에서 가까워 뒷문이 보이나 (2일 낮 토빈의 말이 달라짐)
static func sees_back_door(run: RunState) -> bool:
	var t: TerritoryLogic = run.territory
	for b: Dictionary in t.buildings:
		if String(b.id) == "hovel":  # 처음 지은 움막 = 토빈의 집
			return t.center_of(b).distance_to(t.castle_center()) < t.rules.lie_door_cells
	return false


## 칙령 「연습한 기침」: 핑계가 통할 때 의심이 더 내려가는 만큼
static func cough(run: RunState) -> int:
	return 0 if run.field_flags.has(Flags.ACT2_REVEAL) else roundi(run.spoils.edict_value("practiced_cough"))


## 가족 없이 행렬만 온 5일의 끝
static func end_march(run: RunState) -> void:
	_close(run)


static func _sus(run: RunState, amount: int, why: String) -> int:
	var before: int = run.territory.suspicion
	run.territory.secret.add(amount, why)
	return run.territory.suspicion - before


static func _note(run: RunState, line: String) -> String:
	run.territory.day_report.append(line)
	return line


## 물음에 핑계 하나로 대답함 → {ok, line}. 첫날 한 말과 같으면 넘어가고, 다르면 마을이 새 핑계에 맞춰 챙겨 주지만 의심 + · 남작이 그 말을 들음
static func answer_talk(run: RunState, id: String, pick: String) -> Dictionary:
	if not TALKS.has(id) or not ALIBI.has(pick) or not run.field_flags.has(Flags.LIE + "open"):
		return {}
	var fx: Dictionary = outcomes(run, id)[pick]
	var ok: bool = pick == alibi(run)
	run.field_flags[Flags.LIE + "said:" + id] = pick
	_close(run)
	if ok and (TALKS[id] as Dictionary).has("trap"):  # 말은 지켰지만 그 말 때문에 손거울이 나옴
		return {"ok": true, "line": _note(run, "%s: 첫날 한 말은 지켰지만, 손거울에 아무도 비치지 않았습니다. %s.%s" % [TALKS[id].todo, trust_text(run), settle(run, fx, "손거울")])}
	if ok:
		return {"ok": true, "line": _note(run, "%s: 첫날 한 말과 맞아 그대로 넘어갔습니다. %s.%s" % [TALKS[id].todo, trust_text(run), settle(run, fx, "말이 맞음")])}
	if not run.field_flags.has(Flags.ALIBI_SLIP):
		run.field_flags[Flags.ALIBI_SLIP] = id
	return {"ok": false, "line": _note(run, "%s: 첫날에는 「%s」고 하셨습니다. 두 말이 마을에 같이 돕니다.%s" % [TALKS[id].todo, said(run), settle(run, fx, "말이 어긋남")])}


## 거울을 하나 사서 검 (금화): 말하지 않고 넘어감
static func buy_mirror(run: RunState) -> String:
	if run.territory.gold < run.territory.rules.lie_mirror_gold or not run.field_flags.has(Flags.LIE + "open"):
		return ""
	var fx: Dictionary = outcomes(run, "mirror").buy
	run.field_flags[Flags.LIE + "said:mirror"] = "bought"
	_close(run)
	return _note(run, "거울 하나를 걸었습니다.%s 세바스: 「아가씨는 비치지 않으시니, 장식입니다.」" % settle(run, fx, "거울"))


## 어젯밤 일에 반응한 사람에게: soft 웃어넘김 (마을 기분 +) · hard 겁을 줌 (의심 많이 − · 마을 기분 −) · take 남은 물건을 챙김 (이야기마다 다름 · 의심 +)
static func answer_react(run: RunState, id: String, how: String) -> String:
	var row: Dictionary = react_row(id)
	if row.is_empty() or not run.field_flags.has(Flags.LIE + "open"):
		return ""
	var fx: Dictionary = outcomes(run, id)[how]
	_close(run)
	run.field_flags[Flags.LIE + "end:" + id.get_slice(":", 0)] = how
	return _note(run, "%s: %s%s" % [row.todo, {"soft": "웃어넘겼습니다.", "hard": "겁을 줘 조용해졌습니다.", "take": "이야기는 두고, 남은 물건만 챙겼습니다."}[how],
		settle(run, fx, {"soft": "웃어넘김", "hard": "겁을 줌", "take": "챙긴 물건"}[how])])


## 요나스의 가족 · 요나스에게. 마셨으면 lied · truth · sent, 살렸으면 dream · known. 결과 문장
static func answer_visit(run: RunState, how: String) -> String:
	var f: Dictionary = run.field_flags
	var t: TerritoryLogic = run.territory
	if not f.has(Flags.JONAS) or f.has(Flags.JONAS_END):
		return ""
	var fx: Dictionary = outcomes(run, "jonas")[how]
	f[Flags.JONAS_END] = how
	_close(run)
	match how:
		"lied":
			_join(t, ["한나"], "기다리는 사람이 있음", t.rules.lie_lied_mood)
			return _note(run, "한나와 딸 리제가 빈집에 들어갔습니다. 저녁마다 밥을 한 그릇 더 뜹니다. 그 한 그릇은 늘 남습니다.%s" % settle(run, fx, "한나"))
		"truth":
			_join(t, ["한나"], "그날 밤 이야기를 들음", 0)
			return _note(run, "한나에게 말했습니다. 한나는 떠나지 않았습니다. 밤새 장갑을 떠서 마을에 돌렸습니다. 모두 왼손부터 떴습니다.%s" % settle(run, fx, "한나가 뜬 장갑"))
		"sent":
			return _note(run, "한나와 리제에게 노자를 쥐여 보냈습니다. 묻는 사람도 함께 떠났습니다.%s" % settle(run, fx, "가족을 돌려보냄"))
		"known":
			_join(t, ["한나", "요나스"], "모닥불 옆에 앉아 준 사람", t.rules.lie_known_mood)
			return _note(run, "요나스의 가족이 마을에 자리를 잡았습니다. 요나스는 그 밤 일을 말하지 않는 대신, 영주 집 앞에 판자를 쌓아 두고 갔습니다.%s" % settle(run, fx, "요나스에게 말함"))
	_join(t, ["한나", "요나스"], "제일 따뜻한 집", 0)
	return _note(run, "요나스의 가족이 마을에 자리를 잡았습니다. 어디서나 이 마을 이야기를 좋게 합니다.%s" % settle(run, fx, "좋은 소문"))


## 2막 시험판의 시작: 요나스의 가족이 마을에 삶. lied면 한나에게 「못 봤어」라고 한 채 1막을 끝낸 것으로 (한나만)
static func settle_trial(run: RunState, lied: bool) -> void:
	if not lied:  # 시작값의 이야기 (jonas_end = dream): 살려 보낸 요나스가 가족과 와서 삶
		_join(run.territory, ["한나", "요나스"], "제일 따뜻한 집", 0)
		run.territory.book.assign_jobs()
		return
	run.field_flags[Flags.JONAS] = "drank"
	run.field_flags[Flags.JONAS_END] = "lied"
	_join(run.territory, ["한나"], "기다리는 사람이 있음", run.territory.rules.lie_lied_mood)


static func _join(t: TerritoryLogic, names: Array, memory: String, mood: int) -> void:
	var made: Array[Dictionary] = []
	for row: Dictionary in JONAS_PEOPLE:
		if names.has(String(row.name)):
			made.append(t.book.add(t.book.make("rescued", "human", row)))
	for p: Dictionary in made:
		if mood != 0:
			t.book.add_memory_text(p, "jonas", memory, mood, 9)
		for q: Dictionary in made:
			if q != p:
				(p.family as Array).append(int(q.id))
	if names.size() == 1 and not made.is_empty():
		t.book.add_log(made[0], "저녁밥을 두 그릇 펐다. 한 그릇은 덮어 두었다.")


## 해 질 녘까지 안 만난 사람: 말이 저절로 돎. 까닭이 적힌 한 줄 ("" = 없음)
static func miss(run: RunState) -> String:
	var f: Dictionary = run.field_flags
	if not f.has(Flags.LIE + "open"):
		return ""
	var id: String = String(f.get(Flags.LIE + "scene", ""))
	var r: TerritoryRules = run.territory.rules
	if id.begins_with("late:"):
		return _note(run, LateDays.miss(run, id.trim_prefix("late:")))
	var march: String = ""
	if run.territory.audit.refugee_due(run.territory.day):  # 대답이 없자 마을이 문을 엶
		march = "대답이 없자 토빈이 문을 열었습니다. %s " % " ".join(run.territory.audit.take_refugees("all"))
	if id == "march":
		_close(run)
		return _note(run, march.strip_edges())
	if march != "":
		_note(run, march.strip_edges())
	if id == "jonas":
		if String(f.get(Flags.JONAS, "")) != "drank":
			return "세 사람은 묻지 않고 짐을 풀었습니다. " + answer_visit(run, "dream")
		return "아무도 나오지 않는 문 앞에서, 두 사람은 해가 질 때까지 서 있었습니다. (의심 %+d) %s" % [_sus(run, r.lie_miss_suspicion, "문 앞의 두 사람"), answer_visit(run, "lied")]
	_close(run)
	var p: Dictionary = run.territory.book.by_id(int(f.get(Flags.LIE + "who", 0)))
	var who: String = BattleTypes.josa(String(p.get("name", "누군가")), "이", "가")
	if TALKS.has(id):
		f[Flags.LIE + "said:" + id] = "none"
		return _note(run, "%s 끝내 대답을 듣지 못했습니다. 우물가에서 제 나름의 답을 지어냅니다. (%s · 의심 %+d)" % [who, TALKS[id].todo, _sus(run, r.lie_miss_suspicion, "대답 안 함")])
	f[Flags.LIE + "end:" + id.get_slice(":", 0)] = "none"
	return _note(run, "%s 어젯밤 이야기를 해 질 녘까지 퍼뜨렸습니다. (%s · 의심 %+d)" % [who, react_row(id).get("todo", ""), _sus(run, r.lie_miss_suspicion, "어젯밤 이야기")])


# ── 7일 식탁 ──────────────────────────────────────────

## 남작의 첫 물음. 어긋난 말이 있었으면 두 말을 나란히
static func table_question(run: RunState) -> String:
	var other: String = slipped(run)
	if ALIBI.has(other) and other != alibi(run):
		return "이 마을은 말이 많더군요. 첫날 밤 영애께서는 「%s」. 그런데 며칠 뒤엔 「%s」. …어느 쪽입니까?" % [said(run), ALIBI[other].said]
	return "첫날 밤 영애께서는 「%s」. 마을 사람마다 똑같이 말하더군요. 그런데 그 밤, 이 집 뒷문이 열리는 걸 본 사람이 있습니다. …다시 묻지요. 어디 계셨습니까?" % said(run)


## 식탁에서 남작이 세어 온 목격자: [남작의 말, 돌아온 말] (놓친 적이 없으면 []). 낮에 어떻게 다뤘나에 따라 다름
static func table_witness(run: RunState) -> Array[String]:
	var seen: int = int(run.field_flags.get(Flags.LIE + "seen", 0))
	if seen <= 0:
		return []
	var out: Array[String] = ["숲길에서 「손」을 봤다는 사람이 벌써 %s이오. 서기관, 그것도 적으시오." % ["하나", "둘", "셋", "넷", "다섯", "여섯"][clampi(seen, 1, 6) - 1]]
	match String(run.field_flags.get(Flags.LIE + "end:witness", "none")):
		"soft":
			out.append("부엌에서 누가 킥킥 웃습니다. 「손만 있으면 설거지라도 시키지!」 오토의 펜이 멈춥니다. 웃긴 이야기는 장부에 칸이 없습니다.")
		"hard":
			out.append("부엌이 갑자기 조용해집니다. 접시 하나 부딪히지 않습니다. 오토가 고개를 들고, 그 조용함을 적습니다.")
		_:
			out.append("부엌에서 누가 말합니다. 「손톱이 길었대요.」 묻지도 않았는데, 아주 자세합니다.")
	return out


## 식탁의 대답: "same" 첫날 한 말 그대로 (vouch = 마을이 거듦) · "changed" 말을 바꿈 → {ok, vouch, suspicion}
static func answer_table(run: RunState, pick: String) -> Dictionary:
	var ok: bool = pick == (alibi(run) if ALIBI.has(alibi(run)) else "sick")
	var vouch: bool = ok and slipped(run) == ""
	run.field_flags[Flags.AUDIT7 + "alibi"] = "vouched" if vouch else "kept" if ok else "broken"
	run.territory.audit.result["alibi"] = ok
	run.territory.audit.rescore_dine()
	var moved: int = 0
	if not ok:
		moved = _sus(run, run.territory.rules.lie_table_suspicion, "식탁에서 말을 바꿈")
	elif vouch:
		moved = _sus(run, -run.territory.rules.lie_match_cut - cough(run), "마을이 거듦")
	return {"ok": ok, "vouch": vouch, "suspicion": moved}
