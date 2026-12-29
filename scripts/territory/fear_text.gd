class_name FearText
## 「공포」 글: 안쪽 값 (TerritoryLogic.rule_scale, + 자애 / − 공포)의 부호를 뒤집어 보여 줌 → 보이는 숫자는 + 가 더 무서운 영주.
## 부호를 뒤집는 곳은 여기 하나 (shown). 규칙 · 저장 · 단계 표는 안쪽 값 그대로 씀.


## 안쪽 값 → 보이는 숫자
static func shown(inner: int) -> int:
	return -inner


## 안쪽 값 (또는 안쪽 변화량) → "+12" · "−5" · "0"
static func num(inner: int) -> String:
	var n: int = shown(inner)
	return "0" if n == 0 else ("+%d" if n > 0 else "−%d") % absi(n)


## "공포 +12"
static func gauge(inner: int) -> String:
	return "공포 " + num(inner)


## 새벽 한 줄 · 결산 창이 알아보는 앞 글자 (TerritoryLogic.scale_line이 씀)
const LINE_HEAD: String = "공포 "


## 그 단계의 보이는 범위: "+10 ~ +19" (rules.scale_stages의 stage)
static func stage_range(rules: TerritoryRules, stage: int) -> String:
	var rows: Array[Dictionary] = rules.scale_stages
	for i in rows.size():
		if int(rows[i].stage) == stage:
			var top: int = int(rows[i + 1].min) - 1 if i + 1 < rows.size() else 100
			return "%s ~ %s" % [num(top), num(int(rows[i].min))]
	return ""
