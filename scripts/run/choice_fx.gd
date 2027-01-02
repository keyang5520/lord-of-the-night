class_name ChoiceFx
extends RefCounted
## 낮에 고르는 것 하나의 효과 (세바스의 심부름 · 낮 사람의 물음 · 문 앞의 손님): 단추에 보이는 말과 실제로 바뀌는 것을 같은 사전에서 만듦.
## fx: suspicion · scale (안쪽 저울, 화면에는 부호를 뒤집어 「공포」) · satiety · fatigue · mood (모두) · 자원 이름 = 바로 바뀜 (apply).
##   people 영지민 · who_mood + who (그 사람 기분) · trust 마을의 믿음 · heard 남작의 귀에 들어감 · flag 남작군 깃발 · hunted 끌려가는 피난민 · drop / soft + soft_hp / finale 그 밤의 적 = 부른 쪽이 함 (night 그 글)

const MOOD_DAYS: int = 3
## 이보다 길면 얻음 · 잃음 · 공포를 줄마다 (고르기 단추 폭)
const ONE_LINE: int = 38
## 바로 바뀌지 않고 부른 쪽 · 밤이 하는 것
const LATER: Array[String] = ["people", "who_mood", "who", "trust", "heard", "flag", "hunted", "drop", "soft", "soft_hp", "finale", "night"]
## 많을수록 나쁜 것
const WORSE: Array[String] = ["suspicion", "fatigue", "heard", "flag", "hunted"]


## 두 효과를 더함 (한 일 + 안 한 일의 뒤탈)
static func merged(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	for key: String in b:
		out[key] = int(out[key]) + int(b[key]) if b[key] is int and out.has(key) else b[key]
	return out


## 바로 바뀌는 것을 하고, 실제로 바뀐 만큼
static func apply(t: TerritoryLogic, fx: Dictionary, why: String) -> Dictionary:
	var done: Dictionary = {}
	for key: String in fx:
		if LATER.has(key):
			continue
		var n: int = int(fx[key])
		match key:
			"suspicion":
				var before: int = t.suspicion
				t.secret.add(n, why)
				done[key] = t.suspicion - before
			"scale":
				done[key] = t.add_scale(n, why)
			"satiety", "fatigue":
				for p: Dictionary in t.book.people:
					p[key] = clampi(int(p[key]) + n, 0, 100)
				done[key] = n
			"mood":
				for p: Dictionary in t.book.people:
					t.book.add_memory_text(p, "choice:" + why, why, n, MOOD_DAYS)
				done[key] = n
			_:
				var had: int = t.amount_of(key)
				t.gain(key, maxi(n, -had))  # 모자라면 있는 만큼만
				done[key] = t.amount_of(key) - had
	return done


## 실제로 오르는 의심 (저울 · 그림자 칙령이 줄인 뒤, SecretLogic.add와 같은 셈)
static func worry(t: TerritoryLogic, amount: int) -> int:
	if amount <= 0 or t == null:
		return amount
	var n: int = amount
	if t.edict_tag_level("shadow") >= 2:
		n = maxi(roundi(n * 0.8), 1)
	var gain: float = float(t.secret.scale_effect("sus_gain", 0.0))
	return maxi(roundi(n * (1.0 + gain)), 1) if gain != 0.0 else n


# ── 글 ───────────────────────────────────────────────

static func _word(key: String, fx: Dictionary) -> String:
	var n: int = int(fx[key]) if fx[key] is int else 0
	match key:
		"suspicion":
			return "의심 %+d" % n
		"scale":
			return FearText.gauge(n)
		"satiety":
			return "모두 포만 %+d" % n
		"fatigue":
			return "모두 피로 %+d" % n
		"mood":
			return "모두 기분 %+d" % n
		"people":
			return "영지민 %+d" % n
		"who_mood":
			return "%s 기분 %+d" % [fx.get("who", "그 사람"), n]
		"trust":
			return "마을의 믿음 %+d (%d부터 마을이 감싸 줌)" % [n, LieThread.TRUST_HOLD]
		"heard":
			return "두 말이 남작의 귀에 들어감"
		"flag":
			return "남작군 깃발이 하루 멈춤" if n < 0 else "남작군 깃발 +%d칸" % n
		"hunted":
			return "피난민이 끌려갈 수 있음"
		"night":
			return String(fx[key])
		"who", "drop", "soft", "soft_hp", "finale":
			return ""
	return "%s %+d" % [Goods.title(key), n]


static func _good(key: String, fx: Dictionary) -> bool:
	return key == "night" or (int(fx[key]) < 0) == WORSE.has(key)


## 단추 아래에 붙는 한 줄: 「얻음 … / 잃음 …」 (없는 쪽은 안 적음). 공포는 어느 길이냐에 따라 좋고 나쁨이 달라 맨 뒤에 따로
static func text(fx: Dictionary, t: TerritoryLogic = null) -> String:
	var show: Dictionary = fx.duplicate()
	if show.has("suspicion"):
		show.suspicion = worry(t, int(show.suspicion))
	var good: PackedStringArray = []
	var bad: PackedStringArray = []
	for key: String in show:
		var word: String = _word(key, show)
		if key == "scale" or word == "" or (show[key] is int and int(show[key]) == 0):
			continue
		if _good(key, show):
			good.append(word)
		else:
			bad.append(word)
	var out: PackedStringArray = []
	if not good.is_empty():
		out.append("얻음 " + " · ".join(good))
	if not bad.is_empty():
		out.append("잃음 " + " · ".join(bad))
	if out.is_empty():
		out.append("얻는 것도 잃는 것도 없음")
	if int(show.get("scale", 0)) != 0:
		out.append(_word("scale", show))
	var line: String = " / ".join(out)
	return (line if line.length() <= ONE_LINE else "\n".join(out)).replace("-", "−")


## 끝난 뒤의 「(금화 +40 · 의심 +7)」 ("" = 바뀐 것 없음)
static func done_text(done: Dictionary) -> String:
	var words: PackedStringArray = []
	for key: String in done:
		var word: String = _word(key, done)
		if word != "" and not (done[key] is int and int(done[key]) == 0):
			words.append(word)
	return (" (%s)" % " · ".join(words)).replace("-", "−") if not words.is_empty() else ""


# ── 어느 쪽이 무조건 나은가 (테스트가 봄) ────────────────────

## 많을수록 좋게 부호를 맞춘 값. 공포는 길마다 달라 뺌
static func worth(fx: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in fx:
		match key:
			"scale", "who", "soft_hp", "night":
				pass
			"drop", "finale":
				out["%s:%s" % [key, fx[key]]] = 1
			"soft":
				out["soft:%s" % fx[key]] = roundi((1.0 - float(fx.get("soft_hp", 1.0))) * 100.0)
			_:
				out[key] = int(fx[key]) * (-1 if WORSE.has(key) else 1)
	return out


## a가 b보다 모든 면에서 같거나 낫나 (공포 빼고)
static func beats(a: Dictionary, b: Dictionary) -> bool:
	var x: Dictionary = worth(a)
	var y: Dictionary = worth(b)
	for key: String in merged(x, y):
		if int(x.get(key, 0)) < int(y.get(key, 0)):
			return false
	return true


## 다른 하나보다 나을 것이 없는 선택지들 ({이름: fx} → 이름들). 비어 있어야 고민이 됨
static func pointless(options: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for name: String in options:
		if options.keys().any(func(other: String) -> bool: return other != name and beats(options[other], options[name])):
			out.append(name)
	return out
