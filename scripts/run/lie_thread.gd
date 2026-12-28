class_name LieThread
extends RefCounted
## 「거짓말 한 줄기」 (새 이야기): 1일 저녁 고른 핑계 하나가 2 · 3 · 6일 낮 사람들의 입에서 돌아오고, 7일 식탁에서 남작이 되물음.
## 4일 밤의 나그네 (요나스)는 5일 낮에 가족으로 (마셨으면) 또는 제 발로 (살렸으면) 찾아옴. 그 밖의 날엔 어젯밤 나쁜 짓에 한 사람이 반응함.
## 하루 많아야 하나. 저절로 창이 뜨지 않고 지도에서 그 사람을 누름. 화면은 LieUi · LieScenes. 숫자는 TerritoryRules lie_*.
## 상태는 모두 RunState.field_flags (저장 · 밤 지도가 그대로 봄): alibi 고른 핑계 · alibi_slip 말이 어긋난 장면 / jonas "drank" · "sipped" · "spared" · jonas_day 그 밤 · jonas_end 끝맺음 /
## (어젯밤 한 짓은 NightMemo) lie:day 오늘 정한 날 · lie:scene 오늘 사람 · lie:who 그 영지민 · lie:open 아직 안 만남 / lie:said:<장면> 대답한 핑계 / lie:seen 놓친 목격자 합 · lie:end:<종류> 그 이야기를 어떻게 다뤘나 (soft · hard · none) · lie:lit_day 불빛 이야기를 들은 날

const ALIBIS: PackedStringArray = ["sick", "pray", "sleep"]
## 핑계: 고르는 말 · 남이 옮기는 말 (남작이 글자 그대로 되물음) · 세바스의 한마디
const ALIBI: Dictionary = {
	"sick": {"pick": "「열이 나서 누워 있었다고 해.」", "said": "열이 나서 누워 있었다", "sebas": "열이라. 손부터 녹이셔야겠습니다. 얼음장이라서요."},
	"pray": {"pick": "「밤새 기도했다고 해.」", "said": "밤새 기도했다", "sebas": "기도라. 들으시는 쪽이 놀라시겠군요."},
	"sleep": {"pick": "「일찍 잠들었다고 해.」", "said": "일찍 잠들었다", "sebas": "해 뜰 때부터 세시면, 거짓말도 아니지요."},
}
## 정해진 사람들의 물음 (차례대로 하나씩). hole = 핑계마다 어긋나 보이는 구석 · answers = 핑계마다 맞는 대답
const TALKS: Dictionary = {
	"window": {"todo": "토빈의 식은 죽", "bubble": "영주님, 그 죽 말인데요…",
		"hole": {
			"sick": "영주님! 열이 나셨다면서요. 문 앞에 죽을 갖다 놨는데, 아침까지 그대로던데요. 창가엔 서 계시던데.",
			"pray": "영주님! 밤새 기도하셨다면서요. 방해될까 봐 문 앞에 죽만 놓고 갔는데, 아침까지 그대로던데요. 방에 촛불도 없고.",
			"sleep": "영주님! 일찍 주무셨다면서요. 깨시면 드시라고 문 앞에 죽을 놨는데, 아침까지 그대로던데요. 창가엔 서 계시던데."},
		"answers": {"sick": "「열에 들떠서… 창문을 열고 있었어. 죽은 못 봤고.」", "pray": "「기도할 땐 불을 끄고 창가에 서. 배고픔도 바치는 거야.」", "sleep": "「내가 자다가 걷는 버릇이 있어. 죽은 못 봤네.」"},
		"fine": "아… 그러셨구나. 오늘은 더 묽게 끓일게요! 마을에도 그렇게 말해 둘게요. 제가 말은 잘 옮기거든요.",
		"slip": "어…? 세바스 님은 어젯밤 「%s」고 하시던데. 제가 잘못 들었나 봐요. 제가… 말은 잘 옮기는데."},
	"wine": {"todo": "잔을 핥아 본 사람", "bubble": "쇠 맛이 났는데…",
		"hole": {"": "설거지하다가 영주님 잔을 핥아 봤어요. 아니, 닦다가요. 닦다가 혀가. …쇠 맛이 나던데요."},
		"answers": {"sick": "「약이야. 쇳가루를 타서 먹으면 열이 내린대.」", "pray": "「제단에 올렸던 포도주야. 오래 두면 그래.」", "sleep": "「잠 오라고 마시는 술이야. 아주 비싸.」"},
		"fine": "어쩐지! 핥고 나서 힘이 펄펄 나더라고요. 어제 접시를 세 번씩 닦았어요. …한 번 더 핥으면 안 되겠지요?",
		"slip": "어… 첫날 밤엔 「%s」고 하셨다면서요. 그거랑은 상관없는 잔인가요? 아니, 아니에요. 접시나 닦을게요."},
	"mirror": {"todo": "거울을 찾는 사람", "bubble": "못 자국만 열두 개야…",
		"hole": {"": "집 안을 쓸다가 봤는데요. 거울이 하나도 없어요. 하나도요. 벽에 못 자국만 열두 개예요."},
		"answers": {"sick": "「앓는 얼굴은 안 보기로 했어. 다 나으면 걸게.」", "pray": "「기도하는 집이잖아. 거울은 사치야.」", "sleep": "「자다 깨서 눈이 마주치면 무섭잖아. 그래서 떼었어.」"},
		"fine": "아, 저희 할머니도 그러셨어요. 못 자국은 제가 메워 놓을게요. 열두 개 다요.",
		"slip": "그런가요…? 첫날 밤 「%s」는 얘기랑은 어째 다른 분 같아서요. 제가 사람을 잘 못 알아봐요."},
}
const TRUST_MAX: int = 3
## 움막 창에서 뒷문이 보일 때 (2일): 첫마디가 하나 더. 어긋나면 의심이 더 큼
const BACK_DOOR: String = "아, 그리고요. 저희 움막 창에서 영주 집 뒷문이 바로 보이더라고요. 새벽에 문이 열리던데… 맨발이셨어요."
## 정해진 날의 차례
const TALK_ORDER: PackedStringArray = ["window", "wine", "mirror"]
## 어젯밤 나쁜 짓의 반응: 사람의 말 → 웃어넘김 (soft) · 겁을 줌 (hard, 저울 −)
const REACTS: Dictionary = {
	"witness": [
		{"todo": "떨면서 온 손님 이야기", "bubble": "손만 나왔대, 손만…", "say": "큰길에서 온 사람이 우물가에서 떨고 있어요. 어젯밤 그늘에서 손이 나와서 옆 사람을 데려갔대요. 손만요.",
			"soft": "「손만? 나머지는 많이 부끄러웠나 보네.」", "soft_end": "우물가에서 웃음이 터집니다. 떨던 사람만 웃지 않습니다.",
			"hard": "「세바스, 그 손님께 차를 한 잔 대접해.」", "hard_end": "차는 식을 때까지 식탁에 있었습니다. 손님은 그 전에 떠났다고 합니다. 짐은 두고."},
		{"todo": "발이 떠오른 이야기", "bubble": "사람이 위로 떨어졌대…", "say": "어젯밤 도망쳐 온 사람이 그래요. 동료가 떨어졌대요. 위로요. 사람이 위로도 떨어지나요, 영주님?",
			"soft": "「술은 뭐든 거꾸로 보이게 해. 나도 콜록, 한 모금에 천장을 걸었어.」", "soft_end": "모두 고개를 끄덕입니다. 천장 이야기는 농담인 줄 압니다.",
			"hard": "「그 말, 한 번 더 하면 직접 확인하게 될 거야.」", "hard_end": "그 뒤로 우물가에서는 날씨 이야기만 합니다."},
		{"todo": "문을 두 번 잠그는 사람", "bubble": "두 번 잠갔는지 봐야지.", "say": "어젯밤 숲에서 살아 온 사람이 마을 문을 두 번 잠그고 있어요. 뭐가 따라왔냐고 물었더니, 따라온 게 아니라 여기 산대요.",
			"soft": "「그럼 문은 안에서 잠가야겠네. 나도 무서우니까.」", "soft_end": "그 사람이 미라벨의 방문까지 두 번 잠가 줍니다. 고맙다고 해야 했습니다.",
			"hard": "「열쇠는 세바스가 갖고 있을 거야. 전부.」", "hard_end": "그날 밤, 마을에서 문을 잠그는 소리가 하나도 나지 않습니다."},
	],
	"drank": [
		{"todo": "주인 없는 주전자", "bubble": "물이 아직 따뜻했는데.", "say": "숲길 모닥불에 주전자만 남아 있었어요. 물이 아직 따뜻하던데. 주인이 급한 일이 있었나 봐요.",
			"soft": "「찾으러 올지도 모르니까, 선반에 올려 둬.」", "soft_end": "주전자는 부엌 선반에 올라갔습니다. 매일 누군가 닦아 둡니다. 아무도 찾으러 오지 않습니다.",
			"hard": "「주인 없는 물건이야. 묻어.」", "hard_end": "주전자를 묻은 자리에, 누가 꽃을 꽂아 두었습니다."},
		{"todo": "신발 한 켤레", "bubble": "신발만 있더라고…", "say": "길가에 신발 한 켤레가 가지런히 놓여 있었어요. 영주님, 숲에서 신발을 벗을 일이 뭐가 있을까요?",
			"soft": "「발이 아팠나 보지. 맞는 사람 있으면 신어.」", "soft_end": "신발은 누구 발에도 맞지 않습니다. 다들 신어 보지도 않고 그렇게 말합니다.",
			"hard": "「그런 걸 세고 다닐 시간에 나무를 세.」", "hard_end": "그날 벤 나무는 여느 날보다 많습니다. 아무도 숲 쪽을 보지 않았습니다."},
	],
}
## 불빛 속에서 여러 번 낚아챈 밤 (목격자는 놓치지 않음): 멀리서 본 빛 이야기
const LIT: Array[Dictionary] = [
	{"todo": "횃불을 세던 사람", "bubble": "하나씩 꺼지더라니까…", "say": "잠이 안 와서 숲 쪽 횃불을 셌거든요. 하나씩 꺼지더라고요. 바람도 없었는데. 꺼지기 전마다 그림자가 하나 더 있었고요.",
		"soft": "「나도 잠이 안 올 땐 세. 양으로 세 봐, 안 꺼지니까.」", "soft_end": "그날 밤부터 그 사람은 양을 셉니다. 가끔 한 마리가 모자란다고 합니다.",
		"hard": "「그림자를 세는 사람은, 그림자도 그 사람을 세.」", "hard_end": "그 집 창문에 판자가 붙었습니다. 안에서 못질한 것입니다."},
	{"todo": "지붕만 한 손 이야기", "bubble": "손이 지붕만 했어.", "say": "어젯밤 언덕에 불빛이 번쩍하더니, 구름에 손 그림자가 비쳤어요. 지붕만 했어요. 손톱도 있었고요.",
		"soft": "「세바스가 새 그림자놀이를 배웠거든. 토끼는 아직 연습 중이야.」", "soft_end": "저녁에 아이들이 세바스를 찾아옵니다. 세바스는 토끼를 만듭니다. 아주 무서운 토끼입니다.",
		"hard": "「그래서, 그 손이 너를 가리켰어?」", "hard_end": "그 사람은 해가 질 때마다 두 손을 주머니에 넣습니다."},
]
## 정해진 물음의 날에도 어젯밤이 묻어남: 첫마디 앞에 붙는 말 (놓친 목격자 · 불빛)
const LEAD: Dictionary = {
	"witness": "그보다 영주님, 새벽에 웬 사람이 신발도 없이 뛰어왔어요. 숲에 손이 있대요. 빵을 줬더니 울더라고요.",
	"lit": "그보다 영주님, 어젯밤 숲 쪽 횃불이 하나씩 꺼지던데 보셨어요? 세다가 잠들었어요.",
}
## 그 이야기가 끝난 뒤에도 하루 종일 도는 말풍선
const GOSSIP: Dictionary = {
	"witness": ["손만 나왔대.", "문 잠갔어? 두 번?", "못 들은 걸로 하자."],
	"drank": ["그 모닥불, 누가 껐대?", "신발은 왜 벗었을까.", "오늘은 숲에 안 가."],
	"lit": ["횃불이 또 꺼졌대.", "구름에 손이 비쳤다니까.", "바람도 없었는데."],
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
	return String(run.field_flags.get("alibi", ""))


## 남이 옮기는 그 말. 안 고른 옛 저장은 앓아누움 (늘 하던 기침)
static func said(run: RunState) -> String:
	return String(ALIBI[alibi(run) if ALIBI.has(alibi(run)) else "sick"].said)


## 나갈 때 핑계를 고를 차례인가: 아직 안 골랐고 감찰 전. 1일 저녁 한 번
static func alibi_due(run: RunState) -> bool:
	return on(run) and alibi(run) == "" and run.territory.day < run.territory.rules.audit_day and run.territory.audit.result.is_empty()


static func pick_alibi(run: RunState, id: String) -> String:
	if not ALIBI.has(id) or alibi(run) != "":
		return ""
	run.field_flags["alibi"] = id
	return "내가 한 말 (%d일 밤): 「%s」. 세바스: 「%s」" % [run.territory.day, ALIBI[id].said, ALIBI[id].sebas]


## 말이 어긋난 장면에서 한 말 ("" = 어긋난 적 없음): 그 핑계 id
static func slipped(run: RunState) -> String:
	var at: String = String(run.field_flags.get("alibi_slip", ""))
	return String(run.field_flags.get("lie:said:" + at, "")) if at != "" else ""


## 일지에 남는 「내가 한 말」: 언제나 다시 볼 수 있음
static func journal(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not on(run):
		return out
	if alibi(run) != "":
		out.append("첫날 밤에는 「%s」  — %s" % [said(run), trust_text(run)])
	for id: String in TALK_ORDER:
		var a: String = String(run.field_flags.get("lie:said:" + id, ""))
		if ALIBI.has(a):
			out.append("%s: %s%s" % [TALKS[id].todo, TALKS[id].answers[a], "" if a == alibi(run) else "  — 첫날 한 말과 어긋남"])
	match String(run.field_flags.get("jonas_end", "")):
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
	var drunk: int = int(f.get("lie:drunk", 0)) + (1 if String(f.get("jonas", "")) == "drank" else 0)
	var kept: String = {"vouched": "식탁에서도 지켰다", "kept": "식탁에서 겨우 지켰다", "broken": "식탁에서 바꿨다"}.get(String(f.get("audit7:alibi", "")), "")
	var out: PackedStringArray = ["내가 한 말: 「%s」%s · %s" % [said(run), " (%s)" % kept if kept != "" else "", trust_text(run)],
		"마신 나그네 %s · 놓친 목격자 %d명" % ["%d명" % drunk if drunk > 0 else "없음", int(f.get("lie:seen", 0))]]
	var end: String = {"lied": "한나는 아직 밥을 한 그릇 더 뜬다", "truth": "한나는 장갑의 나머지 한 짝을 떠 주었다", "sent": "한나와 리제는 남쪽에서 기다린다", "dream": "요나스는 좋은 꿈을 꾸었다", "known": "요나스는 평생 꿈이라고 하기로 했다"}.get(String(f.get("jonas_end", "")), "")
	if end != "":
		out.append(end)
	return out


# ── 오늘의 사람 ───────────────────────────────────────

## 오늘 만날 사람 {id, kind: talk · visit · react, who 영지민 id (visit = 0), todo, bubble}. 없으면 {}. 하루의 첫 물음에 정해 둠
static func today(run: RunState) -> Dictionary:
	if not on(run) or run.territory.day < 2:
		return {}
	var f: Dictionary = run.field_flags
	if int(f.get("lie:day", 0)) != run.territory.day:
		if f.has("lie:open"):  # 어제 해 질 녘을 그냥 지나간 판 (바로 새벽으로 넘김)
			miss(run)
		_plan(run)
	if not f.has("lie:open"):
		return {}
	var id: String = String(f.get("lie:scene", ""))
	var out: Dictionary = {"id": id, "kind": "talk", "who": int(f.get("lie:who", 0))}
	if TALKS.has(id):
		out.merge({"todo": TALKS[id].todo, "bubble": TALKS[id].bubble})
	elif id.begins_with("late:"):
		var late: Dictionary = LateDays.ROWS[id.trim_prefix("late:")]
		out.merge({"kind": "visit", "who": 0, "todo": late.todo, "bubble": late.bubble}, true)
	elif id.begins_with("jonas"):
		var drank: bool = String(f.get("jonas", "")) == "drank"
		out.merge({"kind": "visit", "who": 0, "todo": "문 앞의 두 사람" if drank else "문 앞의 세 사람", "bubble": "아빠, 여기 있어?" if drank else "여기 맞지? 제일 따뜻한 집."}, true)
	else:
		var row: Dictionary = react_row(id)
		if row.is_empty():
			return {}
		out.merge({"kind": "react", "todo": row.todo, "bubble": row.bubble}, true)
	if out.kind != "visit" and run.territory.book.by_id(int(out.who)).is_empty():  # 그 사람이 떠났으면 다른 사람이
		f["lie:who"] = _pick_person(run, id)
		out.who = int(f["lie:who"])
		if int(out.who) == 0:
			return {}
	return out


static func react_row(id: String) -> Dictionary:
	var kind: String = id.get_slice(":", 0)
	var list: Array = LIT if kind == "lit" else REACTS.get(kind, [])
	var i: int = int(id.get_slice(":", 1))
	return list[i] if i < list.size() else {}


## 오늘 하나를 정함: 요나스 → (감찰 전 밀린 물음) → 어젯밤 나쁜 짓 → 정해진 물음
static func _plan(run: RunState) -> void:
	var f: Dictionary = run.field_flags
	var t: TerritoryLogic = run.territory
	f["lie:day"] = t.day
	for key: String in ["lie:open", "lie:scene", "lie:who"]:
		f.erase(key)
	f["lie:seen"] = int(f.get("lie:seen", 0)) + NightMemo.count(f, t.day - 1, NightMemo.WITNESS)  # 7일 식탁 · 1막 완료 화면이 셈
	f["lie:drunk"] = int(f.get("lie:drunk", 0)) + NightMemo.count(f, t.day - 1, NightMemo.DRANK)
	var talk: String = _next_talk(run)
	var id: String = ""
	if f.has("jonas") and not f.has("jonas_end") and t.day > int(f.get("jonas_day", 0)):
		id = "jonas"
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
	var at_door: bool = id == "jonas" or id.begins_with("late:")
	var who: int = 0 if at_door else _pick_person(run, id)
	if not at_door and who == 0:
		return
	f["lie:scene"] = id
	f["lie:who"] = who
	f["lie:open"] = true


## 아직 안 지나간 정해진 물음 (그날이 됐고 감찰 전). 없으면 ""
static func _next_talk(run: RunState) -> String:
	var t: TerritoryLogic = run.territory
	if alibi(run) == "" or t.day > t.rules.audit_day or not t.audit.result.is_empty():
		return ""
	for id: String in TALK_ORDER:
		if t.day >= int(t.rules.lie_days[id]) and not run.field_flags.has("lie:said:" + id):
			return id
	return ""


## 어젯밤 무엇을 남겼나: "witness" 놓친 목격자 · "drank" 마신 나그네 · "lit" 불빛 속 낚아채기를 여러 번 · "" 조용함
static func last_kind(run: RunState) -> String:
	var yesterday: int = run.territory.day - 1
	var worst: String = NightMemo.worst(run.field_flags, yesterday)
	if worst != "":
		return worst
	return "lit" if NightMemo.count(run.field_flags, yesterday, NightMemo.LIT) >= run.territory.rules.lie_lit_from else ""


## 어젯밤 한 짓 → 반응 하나 ("witness:1"). 같은 말이 이어지지 않게 차례로. 불빛 이야기는 며칠에 한 번만
static func _react_id(run: RunState) -> String:
	var kind: String = last_kind(run)
	var f: Dictionary = run.field_flags
	if kind == "" or (kind == "lit" and run.territory.day - int(f.get("lie:lit_day", -9)) < run.territory.rules.lie_lit_gap):
		return ""
	if kind == "lit":
		f["lie:lit_day"] = run.territory.day
	var n: int = int(f.get("lie:n:" + kind, 0))
	f["lie:n:" + kind] = n + 1
	return "%s:%d" % [kind, n % (LIT if kind == "lit" else REACTS[kind] as Array).size()]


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
	var rest: Array[Dictionary] = pool.filter(func(p: Dictionary) -> bool: return not String(p.name) in ["토빈", "한나", "요나스"])
	var from: Array[Dictionary] = rest if not rest.is_empty() else pool
	return int(from[absi(hash("%s:%d" % [id, t.day])) % from.size()].id)


# ── 대답 ──────────────────────────────────────────────

static func _close(run: RunState) -> void:
	run.field_flags.erase("lie:open")


## 의심을 바꾸고 실제로 바뀐 만큼 (LateDays도 씀)
static func move(run: RunState, amount: int, why: String) -> int:
	return _sus(run, amount, why)


## 「마을이 믿는 말」 0 ~ 3: 첫날 한 말과 같게 대답한 수 + 심부름으로 얻은 것
static func trust(run: RunState) -> int:
	var n: int = int(run.field_flags.get("lie:trust", 0))
	for id: String in TALK_ORDER:
		if alibi(run) != "" and String(run.field_flags.get("lie:said:" + id, "")) == alibi(run):
			n += 1
	return clampi(n, 0, TRUST_MAX)


static func add_trust(run: RunState) -> void:
	run.field_flags["lie:trust"] = int(run.field_flags.get("lie:trust", 0)) + 1


static func trust_text(run: RunState) -> String:
	return "마을이 믿는 말 %d/%d" % [trust(run), TRUST_MAX]


## 감찰 뒤 마을이 한목소리로 감싸 주는가: 둘 이상 믿게 했고, 식탁에서 말을 바꾸지 않음
static func trusted(run: RunState) -> bool:
	return trust(run) >= 2 and String(run.field_flags.get("audit7:alibi", "")) != "broken"


static func lives(run: RunState, name: String) -> bool:
	return run.territory.book.people.any(func(p: Dictionary) -> bool: return String(p.get("name", "")) == name)


## 첫 움막이 영주 집에서 가까워 뒷문이 보이나 (2일 낮 토빈의 말이 달라짐)
static func sees_back_door(run: RunState) -> bool:
	var t: TerritoryLogic = run.territory
	for b: Dictionary in t.buildings:
		if String(b.id) == "hovel":  # 처음 지은 움막 = 토빈의 집
			return t.center_of(b).distance_to(t.castle_center()) < t.rules.lie_door_cells
	return false


static func _sus(run: RunState, amount: int, why: String) -> int:
	var before: int = run.territory.suspicion
	run.territory.secret.add(amount, why)
	return run.territory.suspicion - before


static func _note(run: RunState, line: String) -> String:
	run.territory._day_report.append(line)
	return line


## 물음에 핑계 하나로 대답함 → {ok, line}. 첫날 한 말과 같으면 넘어가고, 다르면 의심 + · 남작이 그 말을 들음
static func answer_talk(run: RunState, id: String, pick: String) -> Dictionary:
	if not TALKS.has(id) or not ALIBI.has(pick) or not run.field_flags.has("lie:open"):
		return {}
	var r: TerritoryRules = run.territory.rules
	var ok: bool = pick == alibi(run)
	run.field_flags["lie:said:" + id] = pick
	_close(run)
	if ok:
		var down: int = _sus(run, -r.lie_match_cut, "말이 맞음")
		return {"ok": true, "line": _note(run, "%s: 첫날 한 말과 맞아 그대로 넘어갔습니다. (%s%s)" % [TALKS[id].todo, trust_text(run), " · 의심 %+d" % down if down != 0 else ""])}
	var worse: int = r.lie_door_suspicion if id == "window" and sees_back_door(run) else 0
	if not run.field_flags.has("alibi_slip"):
		run.field_flags["alibi_slip"] = id
	return {"ok": false, "line": _note(run, "%s: 첫날에는 「%s」고 하셨습니다. 두 말이 마을에 같이 돕니다. (의심 %+d)" % [TALKS[id].todo, said(run), _sus(run, r.lie_slip_suspicion + worse, "말이 어긋남")])}


## 거울을 하나 사서 검 (금화): 말하지 않고 넘어감
static func buy_mirror(run: RunState) -> String:
	var t: TerritoryLogic = run.territory
	if t.gold < t.rules.lie_mirror_gold or not run.field_flags.has("lie:open"):
		return ""
	t.gold -= t.rules.lie_mirror_gold
	run.field_flags["lie:said:mirror"] = "bought"
	_close(run)
	return _note(run, "거울 하나를 걸었습니다. (금화 −%d · 의심 %+d) 세바스: 「아가씨는 비치지 않으시니, 장식입니다.」" % [t.rules.lie_mirror_gold, _sus(run, -r_cut(t), "거울")])


static func r_cut(t: TerritoryLogic) -> int:
	return t.rules.lie_react_cut


## 어젯밤 일에 반응한 사람에게: soft 웃어넘김 (의심 조금 −) · hard 겁을 줌 (의심 많이 − · 저울 −)
static func answer_react(run: RunState, id: String, hard: bool) -> String:
	var row: Dictionary = react_row(id)
	if row.is_empty() or not run.field_flags.has("lie:open"):
		return ""
	var t: TerritoryLogic = run.territory
	_close(run)
	run.field_flags["lie:end:" + id.get_slice(":", 0)] = "hard" if hard else "soft"
	if hard:
		t.add_scale(-t.rules.lie_hard_scale, "입을 다물게 함")
		return _note(run, "%s: 겁을 줘 조용해졌습니다. (의심 %+d · 저울 −%d)" % [row.todo, _sus(run, -t.rules.lie_hard_cut, "겁을 줌"), t.rules.lie_hard_scale])
	return _note(run, "%s: 웃어넘겼습니다. (의심 %+d)" % [row.todo, _sus(run, -t.rules.lie_react_cut, "웃어넘김")])


## 요나스의 가족 · 요나스에게. 마셨으면 lied · truth · sent, 살렸으면 dream · known. 결과 문장
static func answer_visit(run: RunState, how: String) -> String:
	var f: Dictionary = run.field_flags
	var t: TerritoryLogic = run.territory
	if not f.has("jonas") or f.has("jonas_end"):
		return ""
	f["jonas_end"] = how
	_close(run)
	match how:
		"lied":
			_join(t, ["한나"], "기다리는 사람이 있음", 0)
			return _note(run, "한나와 딸 리제가 빈집에 들어갔습니다. 저녁마다 밥을 한 그릇 더 뜹니다. (영지민 +1)")
		"truth":
			_join(t, ["한나"], "그날 밤 이야기를 들음", 0)
			return _note(run, "한나에게 말했습니다. 한나는 장갑 한 짝을 두고 갔고, 떠나지는 않았습니다. (영지민 +1 · 의심 %+d)" % _sus(run, t.rules.lie_truth_suspicion, "한나에게 말함"))
		"sent":
			t.gold = maxi(t.gold - t.rules.lie_send_gold, 0)
			t.add_scale(-t.rules.lie_hard_scale, "가족을 돌려보냄")
			return _note(run, "한나와 리제에게 노자를 쥐여 보냈습니다. (금화 −%d · 저울 −%d)" % [t.rules.lie_send_gold, t.rules.lie_hard_scale])
		"known":
			_join(t, ["한나", "요나스"], "모닥불 옆에 앉아 준 사람", t.rules.lie_known_mood)
			return _note(run, "요나스의 가족이 마을에 자리를 잡았습니다. 요나스는 그 밤 일을 아무에게도 말하지 않습니다. (영지민 +2 · 의심 %+d · 두 사람 기분 +%d)" % [_sus(run, t.rules.lie_hint_suspicion, "요나스에게 말함"), t.rules.lie_known_mood])
	f["jonas_end"] = "dream"
	_join(t, ["한나", "요나스"], "제일 따뜻한 집", 0)
	return _note(run, "요나스의 가족이 마을에 자리를 잡았습니다. 어디서나 이 마을 이야기를 좋게 합니다. (영지민 +2 · 의심 %+d)" % _sus(run, -t.rules.lie_spared_cut, "좋은 소문"))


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
				p.family.append(int(q.id))
	if names.size() == 1 and not made.is_empty():
		t.book.add_log(made[0], "저녁밥을 두 그릇 펐다. 한 그릇은 덮어 두었다.")


## 해 질 녘까지 안 만난 사람: 말이 저절로 돎. 까닭이 적힌 한 줄 ("" = 없음)
static func miss(run: RunState) -> String:
	var f: Dictionary = run.field_flags
	if not f.has("lie:open"):
		return ""
	var id: String = String(f.get("lie:scene", ""))
	var r: TerritoryRules = run.territory.rules
	if id.begins_with("late:"):
		return _note(run, LateDays.miss(run, id.trim_prefix("late:")))
	if id == "jonas":
		if String(f.get("jonas", "")) != "drank":
			return "세 사람은 묻지 않고 짐을 풀었습니다. " + answer_visit(run, "dream")
		return "아무도 나오지 않는 문 앞에서, 두 사람은 해가 질 때까지 서 있었습니다. (의심 %+d) %s" % [_sus(run, r.lie_miss_suspicion, "문 앞의 두 사람"), answer_visit(run, "lied")]
	_close(run)
	var p: Dictionary = run.territory.book.by_id(int(f.get("lie:who", 0)))
	var who: String = BattleTypes.josa(String(p.get("name", "누군가")), "이", "가")
	if TALKS.has(id):
		f["lie:said:" + id] = "none"
		return _note(run, "%s 끝내 대답을 듣지 못했습니다. 우물가에서 제 나름의 답을 지어냅니다. (%s · 의심 %+d)" % [who, TALKS[id].todo, _sus(run, r.lie_miss_suspicion, "대답 안 함")])
	f["lie:end:" + id.get_slice(":", 0)] = "none"
	return _note(run, "%s 어젯밤 이야기를 해 질 녘까지 퍼뜨렸습니다. (%s · 의심 %+d)" % [who, react_row(id).get("todo", ""), _sus(run, r.lie_miss_suspicion, "어젯밤 이야기")])


# ── 밤: 나그네 (4일 밤 고정) ───────────────────────────

## 이 밤 요나스가 앉아 있는 자리 ("" = 없음). 4일 밤 못 만나면 5 · 6일 밤에도 나가는 길목에
static func jonas_site(flags: Dictionary, night_day: int, rules: FieldRules) -> String:
	return "" if flags.has("jonas") else String(rules.jonas_sites.get(night_day, ""))


# ── 7일 식탁 ──────────────────────────────────────────

## 남작의 첫 물음. 어긋난 말이 있었으면 두 말을 나란히
static func table_question(run: RunState) -> String:
	var other: String = slipped(run)
	if ALIBI.has(other) and other != alibi(run):
		return "이 마을은 말이 많더군요. 첫날 밤 영애께서는 「%s」. 그런데 며칠 뒤엔 「%s」. …어느 쪽입니까?" % [said(run), ALIBI[other].said]
	return "첫날 밤 영애께서는 「%s」. 마을 사람마다 똑같이 말하더군요. 그런데 그 밤, 이 집 뒷문이 열리는 걸 본 사람이 있습니다. …다시 묻지요. 어디 계셨습니까?" % said(run)


## 식탁에서 남작이 세어 온 목격자: [남작의 말, 돌아온 말] (놓친 적이 없으면 []). 낮에 어떻게 다뤘나에 따라 다름
static func table_witness(run: RunState) -> Array[String]:
	var seen: int = int(run.field_flags.get("lie:seen", 0))
	if seen <= 0:
		return []
	var out: Array[String] = ["숲길에서 「손」을 봤다는 사람이 벌써 %s이오. 서기관, 그것도 적으시오." % ["하나", "둘", "셋", "넷", "다섯", "여섯"][clampi(seen, 1, 6) - 1]]
	match String(run.field_flags.get("lie:end:witness", "none")):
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
	run.field_flags["audit7:alibi"] = "vouched" if vouch else "kept" if ok else "broken"
	run.territory.audit.result["alibi"] = ok
	run.territory.audit.rescore_dine()
	var moved: int = 0
	if not ok:
		moved = _sus(run, run.territory.rules.lie_table_suspicion, "식탁에서 말을 바꿈")
	elif vouch:
		moved = _sus(run, -run.territory.rules.lie_match_cut, "마을이 거듦")
	return {"ok": ok, "vouch": vouch, "suspicion": moved}
