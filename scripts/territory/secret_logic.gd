class_name SecretLogic
extends RefCounted
## 정체와 의심 · 제국 감찰 (residents.md 10장, day-events.md 8장, day-play.md 12장, C-020). TerritoryLogic이 들고 있고, 화면을 모른다.
## 의심 값은 TerritoryLogic.suspicion (영지 하나 0~100). 100이 되면 (C-050):
##   8일 전엔 처음 한 번 「공공연한 비밀」 영지민 회의 → 60, 게이지 이름이 「소문」. 그 뒤 8일 전엔 99에서 멈춤
##   8일부터는 그날 밤이 **교단의 진격** (hunters_tonight). 진 뒤 3일은 99에서 멈춤

const TABLE_PATH: String = "res://data/territory/secret.tres"

## 공공연한 비밀 회의를 했음 → 게이지 이름 「소문」 (게이지는 계속)
var open_secret: bool = false
## 오늘 밤 사냥꾼이 옴 (의심 100, 8일부터) · 이 날까지는 안 옴 (진 뒤 쉬는 날) · 지금까지 온 횟수 · 예고를 한 날
var hunters_tonight: bool = false
var hunters_rest_until: int = 0
var hunters_count: int = 0
var hunters_warned_day: int = -1
## 우물을 처음 지음 (의심 −5 한 번)
var well_done: bool = false
## 영주의 동상 의심 −10을 받았나 (C-044, 한 번만)
var statue_done: bool = false
## 의심을 이미 올린 건물 uid (🦇 뱀파이어 건물 · 교수대)
var counted: Dictionary = {}
## 오늘 의심 사건 {id, minute, person: 영지민 id (0 = 없음), done}. 없으면 {}
var event: Dictionary = {}
var event_day: int = -1
var last_event: String = ""
## 세바스 핑계가 먹힌 날 (C-132 공범 줄): 그날 하루 끝에 영지민 하나가 일지에 그 핑계를 따라 함. 0 = 없음
var accomplice_day: int = 0
## 공범 줄 (C-132, story/act1.md): 핑계를 들은 영지민이 일지에 스스로 믿기로 한 한 줄
const ACCOMPLICE_LINES: Array[String] = [
	"영주님 창에 또 불이 켜졌다. 책을 읽으시는 거겠지. 우리는 그렇게 정했다.",
	"아가씨는 몸이 약하셔서 낮에 못 나오신다. 누가 물으면 그렇게 말하기로 했다.",
	"밤에 성 쪽에서 비명 같은 게 들렸다. 부엉이였다. 다들 부엉이라고 했다.",
	"세바스 어르신 말씀이 맞다. 귀한 집 아가씨는 원래 창백하시다.",
	"옆집 사람이 영주님 이야기를 꺼내려다 말았다. 요즘 그런 일이 잦다.",
	"영주님이 우리를 먹여 살리신다. 밤에 뭘 하시든 그건 영주님 일이다.",
	"교회 사람이 뭘 물었다. 햇빛 병이라고 했다. 내가 말해 놓고도 그럴듯했다.",
	"아이가 영주님 이가 뾰족하다고 했다. 잘못 본 거라고 일러 줬다.",
	"닭이 또 한 마리 없어졌다. 여우 짓이다. 여우 짓이어야 한다.",
	"오늘도 아무 일 없었다. 아무 일도 없었다고, 다들 그렇게 말한다.",
]
## 제국 서기 출신이 알려 준 질문 ("" = 없음)
var clerk_hint: String = ""
## 감찰 통과 뒤 정한 영지 이름
var estate_name: String = ""
## 3일 아침 30명 칭찬을 받았나
var crowd_paid: bool = false
## 의심 내역 (C-057): 오늘 들어온 의심 출처 → 합. 하루 끝 새벽 소식 한 줄 「의심 42 → 47 · 성장 +3 …」
var ledger: Dictionary = {}
var ledger_from: int = 0
## 교단의 진격 (C-057): 의심 100이 된 다음 날 밤 (-1 = 없음). 그때까지 의심 100에서 멈춤
var crusade_day: int = -1
## 교회 헌금한 날 · 마녀 재판 {offer_day, person, day (재판 날), done} · 재판 횟수 · 마지막 재판 날 · 60↑ 처음 된 날
var tithe_day: int = -1
var trial: Dictionary = {}
var trials_done: int = 0
var last_trial_day: int = -100
var high_seen_day: int = -1
## 성녀 영주 「마을이 감싸 줌」 (C-157): 의심 100이 되는 날 한 번 → 90. 썼나
var embraced: bool = false
## 가짜 뱀파이어 사냥: 한 날들 · 다음 날 내릴 값
var fake_hunt_days: Array[int] = []
var fake_hunt_pending: int = 0
## 의심 10구간 (C-161): 지난 새벽 구간 (-1 = 아직) · 남작의 보고서 ("" 아직 · "audit" 감찰 전에 감 · "flag" ⚑ +1 기다림 · "done") · 최후통첩을 했나
var band_seen: int = -1
var baron_report: String = ""
var ultimatum_done: bool = false
## 늑대 거래 (60↑, 서재): 한 날 · 고른 것 ("sight" 서 영지 시야 · "ally" 늑대 지원, 그날 밤) · 늑대 굴 피난을 썼나 (런에 한 번)
var wolf_day: int = -100
var wolf_pick: String = ""
var wolf_den_used: bool = false
## 늑대 거래 첫 제안 (C-162 구간 사건, 60~69)을 받아들였나 · 받은 뒤 거래를 했나 (첫 거래는 피 반)
var wolf_offered: bool = false
var wolf_traded: bool = false
## 현상 수배서 조각 (80↑ 현상금 사냥꾼을 잡으면 1): 의심이 내려가도 남음
var bounty_scraps: int = 0
var table: SecretTable
var _t: WeakRef


func _init(territory: TerritoryLogic) -> void:
	_t = weakref(territory)
	table = load(TABLE_PATH)


func _terr() -> TerritoryLogic:
	return _t.get_ref()


## 보고 · 화면 사건 기록에 한 줄
func _say(line: String) -> void:
	var t: TerritoryLogic = _terr()
	t._day_report.append(line)
	t.events.append(line)


# ── 의심 ──────────────────────────────────────────────

## 의심 더하기 (빼기는 음수), source = 새벽 내역에 쓸 출처 (C-057). 100에 닿으면: 8일 전 처음이면 공공연한 비밀 → 60,
## 8일부터는 **다음 날 밤 교단의 진격** 예고 (그때까지 100에서 멈춤), 그 밖 (8일 전 두 번째 · 진 뒤 쉬는 날)은 99에서 멈춤
func add(amount: int, source: String = "기타") -> void:
	var t: TerritoryLogic = _terr()
	if amount == 0:
		return
	if crusade_pending() or hunters_tonight:
		return  # 교단이 오기로 함: 100에서 멈춤
	if amount > 0 and t.edict_tag_level("shadow") >= 2:
		amount = maxi(roundi(amount * 0.8), 1)  # 칙령 그림자 태그 2장: 의심 오르는 양 −20% (C-047)
	if amount > 0:
		var gain: float = float(scale_effect("sus_gain", 0.0))  # 통치 저울 (C-157): 얼어붙은 −50% · 공포의 길 −30% · 보통 −10%
		if gain != 0.0:
			amount = maxi(roundi(amount * (1.0 + gain)), 1)
	var before: int = t.suspicion
	t.suspicion = clampi(t.suspicion + amount, 0, 100)
	ledger[source] = int(ledger.get(source, 0)) + (t.suspicion - before)
	if t.suspicion >= t.rules.suspicion_stages[1] and high_seen_day < 0:
		high_seen_day = t.day  # 60↑ 처음 (다음 날 새벽 마녀 재판 제안)
	if t.suspicion < 100:
		return
	if not embraced and scale_effect("embrace", 0) > 0:  # 성녀 영주: 마을이 한 번 감싸 줌 (C-157)
		embraced = true
		t.suspicion = int(scale_effect("embrace", 90))
		ledger[source] = int(ledger.get(source, 0)) + (t.suspicion - before)
		_say("세바스: 아가씨, 마을 사람들이 교회 사람들 앞에서 입을 모아 영주님을 감쌌습니다. (의심 → %d, 한 번뿐)" % t.suspicion)
		return
	if t.day >= t.rules.hunters_from_day and t.day > hunters_rest_until:
		crusade_day = t.day + 1
		_say("세바스: 아가씨, 교단이 움직였습니다. **내일 밤** 도착합니다. (교단의 진격%s)" % (" — 방어 시설을 손보시죠" if t.defense_ready() else ""))  # C-305
	elif not open_secret and t.day < t.rules.hunters_from_day:
		_become_open()
	else:
		t.suspicion = 99


## 교단이 오기로 했나 (예고된 뒤 그 밤까지)
func crusade_pending() -> bool:
	return crusade_day >= 0 and crusade_day >= _terr().day


## 교단 도착까지 남은 게임 시간 (분, 그날 밤 18:00 기준). 예고가 없으면 -1
func crusade_minutes_left() -> int:
	var t: TerritoryLogic = _terr()
	if not crusade_pending():
		return -1
	return maxi((crusade_day - t.day) * 24 * 60 + 12 * 60 - t.minute, 0)


# ── 통치 저울 (C-157, residents.md 10-2장) ─────────────

## 단계 −3 ~ +3: 얼어붙은 마을 · 공포의 길 · 엄격 · 보통 · 고마움 · 자애의 길 · 성녀 영주
func scale_stage() -> int:
	return int(scale_data().get("stage", 0))


## 지금 단계 표 한 줄 (rules.scale_stages)
func scale_data(value: int = 999) -> Dictionary:
	var t: TerritoryLogic = _terr()
	var v: int = t.rule_scale if value == 999 else value
	var found: Dictionary = {}
	for row: Dictionary in t.rules.scale_stages:
		if v >= int(row.min):
			found = row
	return found


## 군림 태그 2장 (C-297)이 키우는 저울 효과 → 이로운 쪽 부호 (생산 · 의심 덜 오름 · 사혈 · 세금 · 핑계)
const SCALE_BOOST: Dictionary = {"eff": 1.0, "sus_gain": -1.0, "donation": 1.0, "tax": 1.0, "excuse": 1.0}


## 지금 단계의 효과 값 (없으면 fallback). 군림 2장이면 이로운 값만 ×1.5
func scale_effect(key: String, fallback: Variant = null) -> Variant:
	var value: Variant = scale_data().get(key, fallback)
	if SCALE_BOOST.has(key) and value != null and float(value) * float(SCALE_BOOST[key]) > 0.0 and _terr().edict_tag_level("dominion") >= 2:
		return float(value) * _terr().rules.edict_dominion2_scale
	return value


func scale_name() -> String:
	return "공포" if scale_stage() <= -2 else ("자애" if scale_stage() >= 2 else "보통")  # 새 이야기: 이름은 셋만 (안쪽 단계 · 효과는 그대로)


## 이웃 단계까지 남은 값 (서재 · 막대 툴팁): "엄격까지 −6 · 고마움까지 +25" (끝 단계면 한쪽만)
func scale_next_text() -> String:
	var t: TerritoryLogic = _terr()
	var rows: Array[Dictionary] = t.rules.scale_stages
	var parts: PackedStringArray = []
	var fear: int = 0
	var love: int = 0
	for row: Dictionary in rows:
		if int(row.stage) == -1:
			fear = int(row.min) - 1
		elif int(row.stage) == 2:
			love = int(row.min)
	if t.rule_scale > fear:
		parts.append("공포까지 %+d" % (fear - t.rule_scale))
	if t.rule_scale < love:
		parts.append("자애까지 %+d" % (love - t.rule_scale))
	return " · ".join(parts)


## 단계 효과 글 (영지 화면 막대 · 서재 마우스 올림)
const SCALE_TEXT: Dictionary = {
	-3: "효율 −10% · 의심 오름 −50% · 면접 지원자 −1 · 떠나지 못함 · 밀고 ×2 · 기분 최대 70 · 혼잣말 없음 · 장부소 금화 · 사혈 피 +15% · 청원 없음 · 상인 값 −20%",
	-2: "겁먹은 영지민 효율 +10% · 의심 오름 −30% · 떠나지 못함 · 밀고 (「원망」 1명당 5% → 의심 +10, 떠남) · 장부소 금화 · 사혈 피 +10% · 상인 값 −20%",
	-1: "창가의 눈빛 4 → 5시간 · 근무 끝 1시간 일찍 · 포로 설득 +10%p",
	0: "「눈에 안 띄는 영주」 의심 오름 −10%",
	1: "세바스 [둘러댄다] 성공 +10%p · 떠나기 기준 3 → 4일 · 치료소에서 사혈 받은 사람 기분 +2 더",
	2: "의심 하루 −8 · 「경애」 영지민 (기분 70↑) 효율 +5% · 의심 사건에 안 낌 · 면접 지원자 +1 · 사혈을 받아도 기분 안 상함 · 진격 민병 2칸 (「경애」 수까지)",
	3: "자애의 길 + 의심 100이 되는 날 한 번 「마을이 감싸 줌」 → 90 · 마녀 재판 못 함 · 스스로 사혈을 받으러 옴 (병원 자리 +2, 기분 +2) · 민병 3칸",
}


func scale_text(stage: int = 99) -> String:
	return String(SCALE_TEXT.get(scale_stage() if stage == 99 else stage, ""))


## 교단의 진격 (C-057): 공포의 길 이하이고 태도 「원망」 영지민이 있으면 밀고자가 문을 엶 (C-158)
func informant_at_gate() -> bool:
	var t: TerritoryLogic = _terr()
	return scale_stage() <= -2 and t.book.people.any(func(p: Dictionary) -> bool: return t.book.attitude(p) == "grudge")


## 교단의 진격 민병 칸: 저울 단계 칸 (자애의 길 2 · 성녀 영주 3)을 태도 「경애」 영지민 수까지 (C-158 민병 후보)
func militia_count() -> int:
	var slots: int = int(scale_effect("militia", 0))
	return mini(slots, _terr().book.with_attitude("adore").size()) if slots > 0 else 0


## 의심 내역 · 서재에 붙이는 통치 저울 단계 이름
func path_name() -> String:
	return scale_name()


func _become_open() -> void:
	open_secret = true
	event = {}
	for line in table.open_secret_lines:
		_say(line)
	var book: ResidentBook = _terr().book
	for p in book.people:
		book.add_log(p, table.open_secret_log)
	_terr().suspicion = _terr().rules.open_secret_reset


## 게이지 이름: 공공연한 비밀 회의 전 「의심」, 뒤 「소문」 (C-050)
func gauge_name() -> String:
	return "소문" if open_secret else "의심"


## 교단의 진격이 끝남 (HuntersLogic.apply_result): 의심 · 쉬는 날 · 횟수
func hunters_done(held_all: bool, suspicion_after: int) -> void:
	var t: TerritoryLogic = _terr()
	hunters_tonight = false
	crusade_day = -1
	hunters_count += 1
	t.suspicion = suspicion_after
	if not held_all:
		hunters_rest_until = t.day + t.rules.hunters_rest_days


## 의심 단계 (C-057): 0 평온 0~29 · 1 소문 30~59 · 2 감시 60~79 · 3 수배 80~99 · 4 발각 100
const STAGE_NAMES: Array[String] = ["평온", "소문", "감시", "수배", "발각"]


func stage() -> int:
	var v: int = _terr().suspicion
	var bounds: PackedInt32Array = _terr().rules.suspicion_stages
	for i in bounds.size():
		if v < bounds[i]:
			return i
	return bounds.size()


## 10 ~ 29는 「곁눈질」: 단계 규칙은 평온과 같지만 구간 표 (shut · applicants)로 벌써 표가 남
func stage_name() -> String:
	return "곁눈질" if stage() == 0 and _terr().suspicion >= 10 else STAGE_NAMES[stage()]


const SHUT_SAY: PackedStringArray = ["「몸이 안 좋아서요.」 창문 틈으로 이쪽을 보고 있습니다.", "「오늘은 해가 너무 밝아서요.」 핑계까지 옮았습니다.", "대답 대신 빗장 거는 소리가 두 번 났습니다."]


## 새벽: 의심이 10을 넘으면 문을 걸어 잠그고 그날 일하러 안 나오는 사람 (구간 표 shut)
func shut_in(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var pool: Array[Dictionary] = t.book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle" and int(p.work) != 0 and not bool(p.get("down", false)))
	for i in mini(int(band_effect("shut", 0)), maxi(pool.size() - 1, 0)):  # 하나뿐인 일꾼은 안 숨음
		var p: Dictionary = pool.pop_at(t.rng.randi_range(0, pool.size() - 1))
		p["shut_day"] = t.day
		lines.append("%s 오늘 문을 걸어 잠갔습니다. %s (의심 %d · 하루 일 안 함)" % [BattleTypes.josa(String(p.name), "이", "가"), SHUT_SAY[(t.day + i) % SHUT_SAY.size()], t.suspicion])


# ── 의심 10구간 (C-161, residents.md 10장) ─────────────

## 구간 0~10: 의심 ÷ 10 (0~9 → 0, … 90~99 → 9, 100 → 10). 「공공연한 비밀」 뒤 이름이 「소문」이어도 같음
func band(value: int = -1) -> int:
	return clampi((_terr().suspicion if value < 0 else value) / 10, 0, 10)


## 구간 표 한 줄 (rules.suspicion_bands). 100 (발각)은 빈 줄 → 90~99 줄 (100은 교단 규칙이 따로)
func band_data(b: int = -1) -> Dictionary:
	var rows: Array[Dictionary] = _terr().rules.suspicion_bands
	var i: int = band() if b < 0 else b
	return rows[mini(i, rows.size() - 1)] if not rows.is_empty() else {}


func band_effect(key: String, fallback: Variant = 0) -> Variant:
	return band_data().get(key, fallback)


## 구간마다 이웃 영지 4곳 (가안 — 툴팁 · 새벽 한 줄). 영지민 줄은 band_people_text가 표에서 만듦
const BAND_REALMS: Array[String] = [
	"남작령 장날 물건 +1",
	"남작령 장날 물건 +1",
	"—",
	"장날 값 +10%",
	"장날 +10% · 남작의 끄나풀 (동 첫 전투 적 +1, 잡으면 의심 −5)",
	"끄나풀",
	"남작군 ⚑ 2칸 · 수도원 교회 핀 · 늑대 거래 (서재) · 끄나풀",
	"⚑ 2칸 · 남작의 보고서 · 수도원 적 +1레벨 · 늑대 거래",
	"현상 수배서 (4영지 첫 전투에 현상금 사냥꾼) · 수도원 순찰대 · 늑대 굴 피난",
	"수배서 · 남작의 최후통첩 · 수도원의 종 (밤마다 순찰대 +1)",
	"1~7일 공공연한 비밀 · 8일부터 다음 날 밤 교단의 진격",
]
## 구간에 들어선 날 새벽 한 줄 뒤에 붙는 말 (가안)
const BAND_NEWS: Array[String] = [
	"마을 사람들이 영주님을 칭찬합니다",
	"웃으며 인사하고, 돌아서서 문을 잠급니다",
	"새로 온 사람에게 이 마을은 어떠냐고 물으면 잠깐 말이 없습니다",
	"장날 값이 오릅니다 · 신앙심 깊은 사람들이 기도 시간을 늘립니다",
	"남작이 경계에 끄나풀을 둡니다",
	"마을이 불안해합니다",
	"수도원 교회 핀이 섭니다 · 늑대인간이 거래를 제안할 수 있어요",
	"남작이 보고서를 씁니다 · 수도원 적이 강해집니다 · 짐 싸는 집이 생깁니다",
	"현상 수배서가 붙었습니다 · 늑대 굴에 숨을 수 있어요",
	"수도원의 종이 웁니다 · 드워프는 금화만 받습니다",
	"모두가 압니다",
]


## 영지민 줄 (표에서): "기분 −5 · 모두 효율 −10% · 기분 30↓ 하루 10% 떠남 · 지원자 −1"
func band_people_text(b: int = -1) -> String:
	var r: TerritoryRules = _terr().rules
	var d: Dictionary = band_data(b)
	var parts: PackedStringArray = []
	if int(d.get("mood", 0)) != 0:
		parts.append("기분 %+d" % int(d.mood))
	if float(d.get("eff_pious", 0.0)) != 0.0:
		parts.append("신앙심 효율 %d%%" % roundi(float(d.eff_pious) * 100))
	if float(d.get("eff_all", 0.0)) != 0.0:
		parts.append("모두 효율 %d%%" % roundi(float(d.eff_all) * 100))
	if float(d.get("leave", 0.0)) > 0.0:
		parts.append("기분 %d↓ 하루 %d%% 떠남%s" % [r.band_leave_mood, roundi(float(d.leave) * 100), " (최대 %d)" % int(d.leave_max) if int(d.get("leave_max", 0)) > 0 else ""])
	if int(d.get("shut", 0)) > 0:
		parts.append("하루 %d명 문을 잠그고 안 나옴" % int(d.shut))
	if int(d.get("applicants", 0)) != 0:
		parts.append("지원자 %+d" % int(d.applicants))
	return " · ".join(parts) if not parts.is_empty() else "변화 없음"


## 게이지 툴팁: 지금 구간 효과 (영지민 · 영지 4곳) + 다음 구간까지
func band_tooltip() -> String:
	var t: TerritoryLogic = _terr()
	var b: int = band()
	var lines: PackedStringArray = ["%s %d / 100 · %s · 구간 %s" % [gauge_name(), t.suspicion, stage_name(), "100" if b >= 10 else "%d~%d" % [b * 10, b * 10 + 9]]]
	lines.append("영지민: " + band_people_text())
	lines.append("이웃 영지: " + BAND_REALMS[b])
	if b < 10:
		lines.append("다음 구간 (%d)까지 +%d" % [(b + 1) * 10, (b + 1) * 10 - t.suspicion])
	if b > 0:
		lines.append("아래 구간까지 −%d" % (t.suspicion - (b * 10 - 1)))
	return "\n".join(lines)


## 그 밤 이웃 영지에 걸리는 의심 효과 한 줄 (밤 지도 영지 정보 아래). 없으면 ""
static func band_realm_line(value: int, realm: String, fr: FieldRules, tr: TerritoryRules) -> String:
	var parts: PackedStringArray = []
	match realm:
		"east":
			if value >= tr.spy_from:
				parts.append("첫 전투에 남작의 끄나풀")
		"south":
			if value >= fr.south_level_from:
				parts.append("수도원 적 +%d레벨" % fr.south_level)
			if value >= fr.bell_from:
				parts.append("종 — 순찰대 +1")
		"west":
			if value >= tr.wolf_trade_from:
				parts.append("늑대인간이 말을 섞음 (늑대 거래)")
		"north":
			if value >= fr.tribute_steel_block_from:
				parts.append("드워프는 금화 공물만")
	if value >= tr.bounty_from:
		parts.append("현상금 사냥꾼")
	if parts.is_empty():
		return ""
	return "의심 %d↑ — %s" % [value / 10 * 10, " · ".join(parts)]


## 새벽 (daily): 구간 떠남 (C-161). 공포의 길↓ (저울 −50↓)은 「떠나지 못함」이라 밀고 규칙이 대신 · 「경애」 · 「숭배」 (저울 +50↑)는 안 떠남
func _band_leave(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var chance: float = float(band_effect("leave", 0.0))
	if chance <= 0.0 or scale_stage() <= -2:
		return
	var most: int = int(band_effect("leave_max", 0))
	var gone: int = 0
	for p in t.book.people.duplicate():
		if most > 0 and gone >= most:
			break
		if t.book.by_id(int(p.id)).is_empty():  # 앞 가족과 같이 이미 떠남
			continue
		var m: int = t.book.mood(p)
		if m > r.band_leave_mood or t.book.band_exempt(p, m) or t.rng.randf() >= chance:
			continue
		var going: Array[Dictionary] = [p]
		for id: int in p.get("family", []):
			var other: Dictionary = t.book.by_id(id)
			if not other.is_empty():
				going.append(other)
		for q in going:
			t.book.remove(q)
		gone += 1
		report.append("%s 밤사이 짐을 싸서 떠났습니다. (의심 %d↑ · 기분 %d↓)" % [String(p.name) + " 가족이" if going.size() > 1 else BattleTypes.josa(String(p.name), "이", "가"), band() * 10, r.band_leave_mood])


## 새벽 (daily): 구간이 바뀐 날 한 줄 · 남작의 보고서 (70↑ 한 번) · 최후통첩 (90↑ 처음 한 번)
func _band_dawn(report: Array[String], before: int) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var b: int = band()
	if band_seen >= 0 and b != band_seen:
		report.append("%s %d → %d · %s — %s" % [gauge_name(), before, t.suspicion, stage_name(), BAND_NEWS[b]])
	band_seen = b
	if baron_report == "" and t.suspicion >= r.baron_report_from and t.day >= r.band_event_from_day:  # 구간 사건 「남작의 보고서」 (C-162): 선택 없음, 1~3일엔 안 감
		var said: String = "세바스: 남작이 제국에 편지를 썼습니다. 길고 정성스럽게."
		if t.audit.result.is_empty() and t.day < r.audit_day:
			baron_report = "audit"
			report.append("%s 감찰관이 의심을 더 깐깐히 볼 겁니다. (남작의 보고서 · 감찰 의심 기준 %d → %d)" % [said, r.audit_suspicion, audit_suspicion_limit()])
		else:
			baron_report = "flag"
			report.append("%s 남작군이 한 칸 더 다가옵니다. (남작의 보고서)" % said)
	if not ultimatum_done and t.suspicion >= r.ultimatum_from and t.suspicion < 100:
		ultimatum_done = true
		for p in t.book.people:
			t.book.add_memory_text(p, "ultimatum", "남작이 영주를 넘기라 했다", -r.ultimatum_mood, r.ultimatum_days)
		report.append("남작의 최후통첩이 마을에 퍼졌습니다. 「영주를 넘기면 영지는 봐주겠다.」 (모두 기분 −%d · %d일)" % [r.ultimatum_mood, r.ultimatum_days])


## 감찰 질문 「의심」 판정 기준: 남작의 보고서가 감찰 전에 갔으면 −10 (C-161)
func audit_suspicion_limit() -> int:
	var r: TerritoryRules = _terr().rules
	return r.audit_suspicion - (r.baron_report_audit if baron_report == "audit" else 0)


## 남작의 보고서가 감찰 뒤에 감: ⚑ +1칸을 런이 가져감 (RunState._baron_dawn). 가져갔으면 true
func take_baron_flag_report() -> bool:
	if baron_report != "flag":
		return false
	baron_report = "done"
	return true


## 늑대 거래 (60↑, 서재, 3일에 한 번): 못 하는 이유 ("" = 됨)
func wolf_trade_block() -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if t.suspicion < r.wolf_trade_from:
		return "의심 %d↑부터" % r.wolf_trade_from
	if not wolf_offered:
		return "늑대인간이 아직 제안하지 않음 (의심 60~69 사건)"
	if t.day - wolf_day < r.wolf_trade_every:
		return "%d일에 한 번" % r.wolf_trade_every
	if t.blood < wolf_trade_cost():
		return "피 %d 필요" % wolf_trade_cost()
	return ""


## 늑대 거래 피: 첫 제안을 받은 뒤 첫 거래는 wolf_trade_first_blood (C-162)
func wolf_trade_cost() -> int:
	var r: TerritoryRules = _terr().rules
	return r.wolf_trade_first_blood if not wolf_traded else r.wolf_trade_blood


## pick: "sight" 그 밤 서 영지 시야 +1칸 · "ally" 그 밤 서 영지 전투 한 번 늑대 1마리 지원
func wolf_trade(pick: String) -> String:
	var t: TerritoryLogic = _terr()
	if wolf_trade_block() != "" or not pick in ["sight", "ally"]:
		return ""
	var cost: int = wolf_trade_cost()
	t.blood -= cost
	wolf_traded = true
	wolf_day = t.day
	wolf_pick = pick
	return "은갈기 부족과 피 %d를 나눴습니다. %s" % [cost,"오늘 밤 서쪽 숲길을 늑대들이 알려 줍니다 (서 영지 시야 +1칸)" if pick == "sight" else "오늘 밤 서쪽 전투 한 번에 늑대 한 마리가 함께합니다"]


## 오늘 밤 늑대 거래 ("" = 없음)
func wolf_tonight() -> String:
	return wolf_pick if wolf_day == _terr().day else ""


## 늑대 굴 피난 (80↑, 런에 한 번): 예고된 교단의 진격을 하루 미룸. 못 하는 이유 ("" = 됨)
func wolf_den_block() -> String:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if wolf_den_used:
		return "이미 썼음 (한 번뿐)"
	if t.suspicion < r.wolf_den_from:
		return "의심 %d↑부터" % r.wolf_den_from
	if not crusade_pending():
		return "예고된 교단의 진격이 없음"
	if t.blood < r.wolf_den_blood:
		return "피 %d 필요" % r.wolf_den_blood
	return ""


func wolf_den() -> String:
	var t: TerritoryLogic = _terr()
	if wolf_den_block() != "":
		return ""
	t.blood -= t.rules.wolf_den_blood
	wolf_den_used = true
	crusade_day += 1
	hunters_tonight = false  # 오늘 밤이었으면 내일 밤으로
	return "은갈기 부족의 굴에 하룻밤 숨었습니다. 교단의 진격이 하루 늦어집니다 (%d일 밤)." % crusade_day


## 현상 수배서 조각 태우기 (서재): 3개 → 의심 −15. 못 하는 이유 ("" = 됨)
func burn_scraps_block() -> String:
	var r: TerritoryRules = _terr().rules
	if bounty_scraps < r.bounty_scraps_burn:
		return "조각 %d/%d" % [bounty_scraps, r.bounty_scraps_burn]
	return ""


func burn_scraps() -> String:
	var t: TerritoryLogic = _terr()
	if burn_scraps_block() != "":
		return ""
	bounty_scraps -= t.rules.bounty_scraps_burn
	var before: int = t.suspicion
	add(-t.rules.bounty_burn_value, "수배서")
	return "현상 수배서 조각을 벽난로에 태웠습니다. 얼굴 그림이 먼저 말려 들어갑니다. (의심 %+d)" % (t.suspicion - before)


## 밤에 잡은 끄나풀 · 현상금 사냥꾼 (RunState가 밤 끝에 부름): 끄나풀 → 의심 −5 · 사냥꾼 → 금화 + · 조각 1
func night_catches(spies: int, hunters: int, notes: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if spies > 0:
		var before: int = t.suspicion
		add(-r.spy_value * spies, "끄나풀")
		notes.append("남작의 끄나풀을 붙잡았습니다. 수첩에 적힌 건 아무도 못 읽게 됐습니다. (의심 %+d)" % (t.suspicion - before))
	if hunters > 0:
		t.gold += r.bounty_gold * hunters
		bounty_scraps += hunters
		notes.append("현상금 사냥꾼의 품에서 금화 %d과 수배서 조각 %d장이 나왔습니다. (조각 %d/%d — 서재에서 태우기)" % [r.bounty_gold * hunters, hunters, bounty_scraps, r.bounty_scraps_burn])


## 지금 의심 단계의 소문 한 줄 (광장 축제 대화, C-068). 없으면 ""
func rumor_line() -> String:
	var lines: PackedStringArray = _rumors()
	return lines[_terr().rng.randi_range(0, lines.size() - 1)] if not lines.is_empty() else ""


## 소문 줄 (표는 3단계: 평온 · 소문 · 감시 이상)
func _rumors() -> PackedStringArray:
	return table.rumors[mini(stage(), table.rumors.size() - 1)] if not table.rumors.is_empty() else PackedStringArray()


## 하루 끝 (advance_day): 성장 (영지민 ÷ 20) · 밀고 (공포의 길 · 얼어붙은 마을 ×2) · 하루 감소 (자애의 길 −8) → 새벽 소식 의심 내역 한 줄 (C-057 · C-157)
func daily(report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var heads: float = 0.0  # 밤의 장원 사람은 절반 (C-188)
	for p in t.book.people:
		heads += t.book.suspicion_share(p)
	add(floori(heads / r.suspicion_growth_per), "성장")
	var inform: float = float(scale_effect("inform", 0.0))
	if inform > 0.0:  # 밀고: 태도 「원망」 영지민마다 5% (얼어붙은 마을 ×2) → 의심 +10, 그 사람 떠남 (C-158)
		for p in t.book.people.duplicate():
			if t.book.attitude(p) == "grudge" and t.rng.randf() < r.informant_chance * inform * t.book.suspicion_share(p):
				add(r.informant_value, "밀고")
				report.append("%s 교회에 영주님 이야기를 일러바치고 영지를 떠났습니다. (%s · 밀고)" % [BattleTypes.josa(String(p.name), "이", "가"), scale_name()])
				t.book.remove(p)
	_band_leave(report)  # 의심 구간 떠남 (C-161): 밀고 다음 (공포의 길↓은 밀고만)
	t.band_events.daily(report)  # 구간 사건 (C-162): 헌금 약속 기한 · 밀정 단서 / 기한 · 유인했는데 안 나감
	add(-int(scale_effect("sus_decay", r.suspicion_decay)), "하루")
	var total: int = 0
	for key: String in ledger:
		total += int(ledger[key])
	report.append(ledger_line())
	ledger.clear()
	ledger_from = t.suspicion
	_band_dawn(report, t.suspicion - total)  # 구간이 바뀐 날 한 줄 · 남작의 보고서 · 최후통첩 (C-161)
	if accomplice_day > 0 and not t.book.people.is_empty():  # 공범 줄 (C-132): 세바스의 핑계를 영지민이 따라 함
		accomplice_day = 0
		t.book.add_log(t.book.people[t.rng.randi_range(0, t.book.people.size() - 1)], ACCOMPLICE_LINES[t.rng.randi_range(0, ACCOMPLICE_LINES.size() - 1)])
	var lines: PackedStringArray = _rumors()
	if not lines.is_empty() and not t.book.people.is_empty():
		var line: String = lines[t.rng.randi_range(0, lines.size() - 1)]
		t.book.add_log(t.book.people[t.rng.randi_range(0, t.book.people.size() - 1)], line)
		report.append("영지민들 사이 소문: 「%s」" % line)


## 새벽 소식 의심 내역: "의심 42 → 47 (소문) · 성장 +3 · 나그네 +10 · 헌금 −10 · 하루 −3"
func ledger_line() -> String:
	var t: TerritoryLogic = _terr()
	var parts: PackedStringArray = []
	for key: String in ledger:
		if int(ledger[key]) != 0:
			parts.append("%s %+d" % [key, int(ledger[key])])
	var path: String = path_name()
	var total: int = 0
	for key: String in ledger:
		total += int(ledger[key])
	var gain: float = float(scale_effect("sus_gain", 0.0))
	if gain != 0.0:  # 통치 저울 단계가 오르는 양을 줄였으면 보이게 (C-157)
		path += ": 오름 %d%%" % roundi(gain * 100)
	return "%s %d → %d (%s%s)%s" % [gauge_name(), t.suspicion - total, t.suspicion, stage_name(), " · " + path if path != "" else "", " · " + " · ".join(parts) if not parts.is_empty() else ""]


# ── 의심 내리기 (C-057) ─────────────────────────────

## 교회 헌금 (영주 집 → 서재, 하루 1번, 2일부터): 단계별 금화 → −10. 못 하는 이유 ("" = 됨)
func tithe_cost() -> int:
	var t: TerritoryLogic = _terr()
	var costs: PackedInt32Array = t.rules.tithe_gold
	var cost: int = costs[clampi(stage(), 0, costs.size() - 1)]
	if t.band_events != null and t.band_events.promise_until >= t.day:  # 안부 편지 [헌금 약속] (C-162): 다음 헌금 1번 값 −50%
		cost = roundi(cost * t.rules.band_promise_cut)
	return cost


func tithe_block_reason() -> String:
	var t: TerritoryLogic = _terr()
	if t.day < t.rules.tithe_from_day:
		return "%d일부터" % t.rules.tithe_from_day
	if tithe_day == t.day:
		return "오늘은 이미 냄"
	if crusade_pending():
		return "교단이 이미 움직였음"
	if t.gold < tithe_cost():
		return "금화 %d 필요" % tithe_cost()
	return ""


func pay_tithe() -> String:
	var t: TerritoryLogic = _terr()
	if tithe_block_reason() != "":
		return ""
	var cost: int = tithe_cost()
	t.wages.tag("spent", "헌금")
	t.gold -= cost
	tithe_day = t.day
	t.band_events.promise_until = -1  # 약속한 헌금을 냄 (C-162)
	var before: int = t.suspicion
	add(-t.rules.tithe_value, "헌금")
	return "교회에 금화 %d을 헌금했습니다. 신부님이 영주님의 신앙심을 칭찬했습니다. (의심 %+d)" % [cost, t.suspicion - before]


## 마녀 재판: 60↑가 처음 된 다음 날 새벽부터 제안 (7일에 1번). 재판할 수 있나
func trial_open() -> bool:
	var t: TerritoryLogic = _terr()
	return trial_block() == "" and high_seen_day >= 0 and t.day > high_seen_day and t.day - last_trial_day >= t.rules.trial_every and trial.is_empty() and not t.book.people.is_empty()


## 마녀 재판을 못 여는 이유 (통치 저울, C-157): 성녀 영주면 「영지민들이 따르지 않아요」. "" = 막힌 것 없음
func trial_block() -> String:
	return "영지민들이 따르지 않아요" if bool(scale_effect("no_trial", false)) else ""


## 마녀 재판 제안을 띄울 때인가 (막힌 것과 상관없이 — 서재가 회색 버튼으로 보여 줌)
func trial_due() -> bool:
	var t: TerritoryLogic = _terr()
	return high_seen_day >= 0 and t.day > high_seen_day and t.day - last_trial_day >= t.rules.trial_every and trial.is_empty() and not t.book.people.is_empty()


## 재판할 영지민 고름 → 오늘 18:00 우물 앞에서 (trial_minute)
func schedule_trial(person_id: int) -> String:
	var t: TerritoryLogic = _terr()
	var p: Dictionary = t.book.by_id(person_id)
	if not trial_open() or p.is_empty():
		return ""
	trial = {"person": person_id, "day": t.day}
	return "세바스: 오늘 저녁 우물 앞에서 %s의 재판을 열겠습니다. 마을 사람들이 모일 겁니다." % p.name


## 18:00 재판 (TerritoryLogic 낮 시계가 부름): −30 (수다쟁이 · 신앙심 −40, 세 번째부터 절반), 그 사람 떠남 (가족이 있으면 같이), 저울 −15 (C-157), 모두 기분 −5 (3일)
func run_trial(force: bool = false) -> Array[String]:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var lines: Array[String] = []
	if trial.is_empty() or int(trial.day) != t.day or (t.minute < r.trial_minute and not force):
		return lines
	var p: Dictionary = t.book.by_id(int(trial.person))
	trial = {}
	if p.is_empty():
		return lines
	var value: int = r.trial_value_gossip if t.book.has_trait(p, "chatty") or t.book.has_trait(p, "pious") else r.trial_value
	if trials_done >= 2:
		value = value / 2
	trials_done += 1
	last_trial_day = t.day
	var before: int = t.suspicion
	add(-value, "마녀 재판")
	var going: Array[Dictionary] = [p]
	for id: int in p.get("family", []):  # 가족이 있으면 같이 떠남 (없을 수도 있음, C-062)
		var other: Dictionary = t.book.by_id(id)
		if not other.is_empty():
			going.append(other)
	for q in going:
		t.book.remove(q)
	t.add_scale(-r.scale_trial, "마녀 재판")
	for q in t.book.people:
		t.book.add_memory_text(q, "witch_trial", "마녀 재판을 봄", -r.trial_mood, r.trial_mood_days)
	lines.append("18:00 우물 앞 마녀 재판: %s 마을을 떠났습니다. (의심 %+d · 저울 −%d · 모두 기분 −%d)" % [String(p.name) + " 가족이" if going.size() > 1 else BattleTypes.josa(String(p.name), "이", "가"), t.suspicion - before, r.scale_trial, r.trial_mood])
	return lines


## 가짜 뱀파이어 사냥 (밤 ⚔ 짐승 핀을 이긴 뒤): 할 수 있나 · 하기 (다음 날 새벽 −20, 수배 −10)
func fake_hunt_open() -> bool:
	var t: TerritoryLogic = _terr()
	var recent: int = fake_hunt_days.filter(func(d: int) -> bool: return t.day - d < t.rules.trial_every).size()
	return t.suspicion >= t.rules.fake_hunt_from and not fake_hunt_days.has(t.day) and recent < t.rules.fake_hunt_per_week


func fake_hunt() -> bool:
	var t: TerritoryLogic = _terr()
	if not fake_hunt_open():
		return false
	fake_hunt_days.append(t.day)
	fake_hunt_pending = t.rules.fake_hunt_value_wanted if stage() >= 3 else t.rules.fake_hunt_value
	return true


## 건물이 다 지어짐 (_on_completed): 우물 처음 −5 · 🦇 뱀파이어 건물 +5 · 교수대 +5 (한 채마다 한 번)
func on_built(b: Dictionary, report: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	if b.id == "well" and not well_done:
		well_done = true
		add(-r.suspicion_well, "우물")
		report.append("평범한 동네 우물이 생겼습니다. 아주 평범한. (의심 −%d)" % r.suspicion_well)
	elif b.id == "lord_statue" and not statue_done:
		statue_done = true
		add(-r.suspicion_lord_statue, "영주의 동상")
		report.append("광장에 영주님의 동상이 섰습니다. 「이렇게 인자한 얼굴이 뱀파이어일 리가.」 (의심 −%d)" % r.suspicion_lord_statue)
	elif counted.has(b.uid):
		return
	elif data.upkeep_blood > 0 or data.upkeep_kin > 0:
		counted[b.uid] = true
		add(r.suspicion_vampire_building, "건물")
		report.append("영지민들이 %s 쪽을 힐끔거립니다. (의심 +%d)" % [data.display_name, r.suspicion_vampire_building])
	elif b.id == "gallows":
		counted[b.uid] = true
		add(r.suspicion_gallows, "교수대")
		report.append("평범한 영지에도 교수대는 있습니다. 대개는. (의심 +%d)" % r.suspicion_gallows)


# ── 의심 사건 (day-events.md 8장) ─────────────────────

## 오늘 나올 수 있는 사건 id
func possible_events() -> Array[String]:
	var t: TerritoryLogic = _terr()
	var list: Array[String] = ["window"]
	if not t.book.people.is_empty():
		list.append("noise")
	if t.day >= 3:
		list.append("wine")
	if t.count_built("canteen") > 0 and not _pious().is_empty():
		list.append("garlic_soup")
	if t.book.population() >= t.rules.secret_mirror_population:
		list.append("mirror")
	return list


func _pious() -> Array[Dictionary]:
	var book: ResidentBook = _terr().book
	return book.people.filter(func(p: Dictionary) -> bool: return book.has_trait(p, "pious"))


## 새벽 (start_day): 3일 아침 30명 칭찬 · 오늘 의심 사건 정하기 (창문의 그림자는 2일 고정, 그 뒤 하루 50%)
func morning(lines: Array[String]) -> void:
	var t: TerritoryLogic = _terr()
	var r: TerritoryRules = t.rules
	if t.first_days and t.day == r.inspection_day and not crowd_paid and t.book.population() >= r.crowd_population:
		crowd_paid = true
		t.gold += r.crowd_gold
		lines.append(table.crowd_line)
	event = {}
	event_day = t.day
	if fake_hunt_pending > 0:  # 어젯밤 가짜 뱀파이어 사냥 (C-057)
		var v: int = fake_hunt_pending
		fake_hunt_pending = 0
		var before: int = t.suspicion
		add(-v, "가짜 뱀파이어")
		lines.append("마을에 「뱀파이어의 시체」 소문이 돕니다. 영주님이 잡으셨다고. (의심 %+d)" % (t.suspicion - before))
	if crusade_day == t.day:  # 교단의 진격: 오늘 밤 (C-057)
		hunters_tonight = true
		lines.append("세바스: 오늘 밤입니다. 교단이 국경을 넘었습니다. (교단의 진격 — 18:00에 [성을 지킨다])")
	elif crusade_pending():
		lines.append("세바스: 교단 도착까지 하루. %s" % ("방어 시설을 손보시죠." if t.defense_ready() else "함정에 쓸 판자와 강철을 챙겨 두시죠."))  # C-305
	# 수배 단계 경고 (80↑): 하루 한 번
	if t.suspicion >= r.hunters_warn and t.day >= r.hunters_from_day - 1 and hunters_warned_day != t.day and not hunters_tonight and not crusade_pending():
		hunters_warned_day = t.day
		lines.append("세바스: 국경 너머 교회에서 아가씨 이야기를 한다더군요. (%s %d · %s — 100이 되면 다음 날 밤 교단이 옵니다)" % [gauge_name(), t.suspicion, stage_name()])
	if trial_open():
		lines.append("세바스: 마을이 술렁입니다. 마녀 재판을 열면 의심을 크게 덜 수 있습니다. (영주 집 → 서재, 7일에 한 번)")
	var id: String = ""
	var chances: PackedFloat32Array = r.secret_event_chances
	var band_ev: BandEvents = t.band_events
	band_ev.begin_day()
	# 하루 0~1개 자리 (C-162): 2일 창문의 그림자 → 예고된 순회 수사 → 확률이 맞은 날 구간 사건 (후보가 있으면) → 옛 의심 사건
	if band_ev.forced(lines):
		return
	elif t.day > r.secret_window_day and (r.random_day_windows) and t.rng.randf() < chances[clampi(stage(), 0, chances.size() - 1)]:
		if band_ev.pick(lines):
			return
		var list: Array[String] = possible_events()
		if list.size() > 1:
			list.erase(last_event)
		id = list[t.rng.randi_range(0, list.size() - 1)]
	if id == "":
		return
	var person: int = 0
	var village: float = t.edict_set.value2("accomplice_village")  # 칙령 「공범의 마을」: 기분 70↑도 안 낌 (C-297)
	var calm: Callable = func(q: Dictionary) -> bool:  # 태도 숭배 · 경애는 의심 사건에 안 낌 (C-158)
		return not t.book.attitude(q) in ["worship", "adore"] and (village <= 0.0 or t.book.mood(q) < village)
	match id:
		"wine":
			var owners: Array = t.book.people.filter(func(p: Dictionary) -> bool: return p.job in ResidentBook.OWNER_JOBS)
			var pool: Array = (owners if not owners.is_empty() else t.book.people).filter(calm)
			if not pool.is_empty():
				person = int(pool[t.rng.randi_range(0, pool.size() - 1)].id)
		"garlic_soup":
			var pious: Array = _pious().filter(calm)
			person = int(pious[0].id) if not pious.is_empty() else 0
	if person == 0:  # 입막음할 사람: 성 가까이 사는 영지민 중 아무나
		var pool: Array = t.book.people.filter(calm)
		if not pool.is_empty():
			person = int(pool[t.rng.randi_range(0, pool.size() - 1)].id)
	event = {"id": id, "minute": t.rng.randi_range(r.secret_event_from, r.secret_event_to), "person": person, "done": false}


## 지금 띄울 사건 (시각이 지났고 아직 안 고름): 표 한 줄 + {person_name}. 없으면 {}
func due_event() -> Dictionary:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or event_day != t.day or t.minute < int(event.minute) or open_secret:
		return {}
	var data: Dictionary = event_data(String(event.id)).duplicate()
	var p: Dictionary = t.book.by_id(int(event.person))
	data.person_name = String(p.name) if not p.is_empty() else ""
	return data


func event_data(id: String) -> Dictionary:
	for e: Dictionary in table.events:
		if e.id == id:
			return e
	return {}


## 고를 수 없는 이유 ("" = 고를 수 있음). 세바스 핑계 3선택 (C-057): excuse 둘러댐 · ignore 못 본 척 · hush 입막음
func choice_block_reason(choice: String) -> String:
	if not choice in ["excuse", "ignore", "hush"]:
		return "없는 선택"
	if choice == "hush" and _terr().book.by_id(int(event.get("person", 0))).is_empty():
		return "입을 막을 사람이 없음"
	return ""


## 이 사건의 원래 의심 값. 지금 사건의 영지민이 태도 「눈치」면 −1 (못 본 척해 줌, C-158)
func event_base(id: String = "") -> int:
	var t: TerritoryLogic = _terr()
	var base: int = int(t.rules.secret_event_base.get(id if id != "" else String(event.get("id", "")), 5))
	if (id == "" or id == String(event.get("id", ""))) and not event.is_empty():
		var p: Dictionary = t.book.by_id(int(event.get("person", 0)))
		if not p.is_empty() and t.book.attitude(p) == "wary":
			base = maxi(base - 1, 0)
	return base


## [둘러댐] 성공 확률: 단계별 (평온 80 · 소문 65 · 감시 50 · 수배 35%), 칙령 「세바스의 입담」 +20%p
func excuse_chance() -> float:
	var t: TerritoryLogic = _terr()
	var list: PackedFloat32Array = t.rules.excuse_success
	var c: float = list[clampi(stage(), 0, list.size() - 1)]
	if t.has_edict("sebas_wit"):
		c += t.rules.excuse_wit_bonus
	c += float(scale_effect("excuse", 0.0))  # 통치 저울 고마움 +10%p (C-157)
	return clampf(c, 0.0, 1.0)


## 사건에 답함. 결과 문장
func answer_event(choice: String) -> String:
	var t: TerritoryLogic = _terr()
	if event.is_empty() or bool(event.done) or choice_block_reason(choice) != "":
		return ""
	var id: String = String(event.id)
	var book: ResidentBook = t.book
	var p: Dictionary = book.by_id(int(event.person))
	var before: int = t.suspicion
	var base: int = event_base(id)
	var how: String = ""
	match choice:
		"excuse":
			if t.rng.randf() < excuse_chance():
				add(-t.rules.excuse_success_value, "핑계")
				how = "세바스가 그럴듯하게 둘러댔습니다"
				accomplice_day = t.day
			else:
				add(roundi(base * t.rules.excuse_fail_mult), "의심 사건")
				how = "둘러댄 말이 오히려 의심을 샀습니다"
		"ignore":
			add(base, "의심 사건")
			how = "못 본 척했습니다"
		"hush":
			t.add_scale(-t.rules.scale_hush, "입을 막음")
			book.add_memory_text(p, "hushed", "입막음 당함", -t.rules.hush_mood, 3)
			how = "%s의 입을 막았습니다 (저울 −%d · 기분 −%d)" % [p.name, t.rules.scale_hush, t.rules.hush_mood]
	event.done = true
	last_event = id
	var data: Dictionary = event_data(id)
	var line: String = "%s → %s (의심 %+d)" % [data.get("text", ""), how, t.suspicion - before]
	t._day_report.append(line)
	return line


# ── 감찰 (day-play.md 12장) ──────────────────────────

## 집이 있는 영지민
func housed_count() -> int:
	var book: ResidentBook = _terr().book
	return book.people.filter(func(p: Dictionary) -> bool: return int(p.home) != 0).size()


func set_estate_name(text: String) -> void:
	estate_name = text.strip_edges().left(16)


## 면접 지원자 수 변화: 7일 감찰 결과 (AuditLogic)
func applicant_change(day: int) -> int:
	return _terr().audit.applicant_change(day)


## 제국 서기 출신을 받음: 질문 하나를 미리 알려 줌. 문장
func give_clerk_hint() -> String:
	var t: TerritoryLogic = _terr()
	if table.questions.is_empty():
		return ""
	clerk_hint = String(table.questions[t.rng.randi_range(0, table.questions.size() - 1)].q)
	return "서기 출신이 귀띔합니다: 감찰관 오토는 %s (취향: %s)" % ["꼭 「%s」 하고 묻는답니다" % clerk_hint, AuditLogic.TASTE_TEXT.get(t.audit.taste, "?")]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	return {"ledger": ledger.duplicate(), "ledger_from": ledger_from, "crusade_day": crusade_day, "tithe_day": tithe_day, "trial": trial.duplicate(), "trials_done": trials_done, "last_trial_day": last_trial_day,
		"high_seen_day": high_seen_day, "fake_hunt_days": fake_hunt_days.duplicate(), "fake_hunt_pending": fake_hunt_pending,
		"open_secret": open_secret, "hunters_tonight": hunters_tonight, "hunters_rest_until": hunters_rest_until, "hunters_count": hunters_count, "hunters_warned_day": hunters_warned_day, "well_done": well_done, "statue_done": statue_done, "counted": counted.keys(), "event": event.duplicate(), "event_day": event_day,
		"last_event": last_event, "clerk_hint": clerk_hint, "estate_name": estate_name, "crowd_paid": crowd_paid, "accomplice_day": accomplice_day, "embraced": embraced,
		"band_seen": band_seen, "baron_report": baron_report, "ultimatum_done": ultimatum_done, "wolf_day": wolf_day, "wolf_pick": wolf_pick, "wolf_den_used": wolf_den_used, "wolf_offered": wolf_offered, "wolf_traded": wolf_traded, "bounty_scraps": bounty_scraps}


func load_dict(d: Dictionary) -> void:
	open_secret = bool(d.get("open_secret", false))
	for key: String in d.get("ledger", {}):
		ledger[key] = int(d.ledger[key])
	ledger_from = int(d.get("ledger_from", 0))
	crusade_day = int(d.get("crusade_day", -1))
	tithe_day = int(d.get("tithe_day", -1))
	var tr: Dictionary = d.get("trial", {})
	trial = {} if tr.is_empty() else {"person": int(tr.person), "day": int(tr.day)}
	trials_done = int(d.get("trials_done", 0))
	last_trial_day = int(d.get("last_trial_day", -100))
	high_seen_day = int(d.get("high_seen_day", -1))
	for x in d.get("fake_hunt_days", []):
		fake_hunt_days.append(int(x))
	fake_hunt_pending = int(d.get("fake_hunt_pending", 0))
	accomplice_day = int(d.get("accomplice_day", 0))
	embraced = bool(d.get("embraced", false))
	band_seen = int(d.get("band_seen", -1))
	baron_report = String(d.get("baron_report", ""))
	ultimatum_done = bool(d.get("ultimatum_done", false))
	wolf_day = int(d.get("wolf_day", -100))
	wolf_pick = String(d.get("wolf_pick", ""))
	wolf_den_used = bool(d.get("wolf_den_used", false))
	wolf_offered = bool(d.get("wolf_offered", false))
	wolf_traded = bool(d.get("wolf_traded", false))
	bounty_scraps = int(d.get("bounty_scraps", 0))
	hunters_tonight = bool(d.get("hunters_tonight", false))
	hunters_rest_until = int(d.get("hunters_rest_until", 0))
	hunters_count = int(d.get("hunters_count", 0))
	hunters_warned_day = int(d.get("hunters_warned_day", -1))
	well_done = bool(d.get("well_done", false))
	statue_done = bool(d.get("statue_done", false))
	for key in d.get("counted", []):
		counted[int(key)] = true
	var e: Dictionary = d.get("event", {})
	event = {} if e.is_empty() else {"id": String(e.id), "minute": int(e.minute), "person": int(e.get("person", 0)), "done": bool(e.get("done", false))}
	event_day = int(d.get("event_day", -1))
	last_event = String(d.get("last_event", ""))
	clerk_hint = String(d.get("clerk_hint", ""))
	# 옛 저장의 "inspection" (3일 예비 점검, C-087에서 없앰)은 무시
	estate_name = String(d.get("estate_name", ""))
	crowd_paid = bool(d.get("crowd_paid", false))
