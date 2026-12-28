extends SceneTree
## 피 곡선 숫자 (C-050 ⑦, 숫자만 — 다시 맞추기는 C-048 달력 뒤). 실제 밤 지도 핀 놓기 × 적 피 표 (분류 × 영지 단계)로
## 「안전한 밤」(짐승 · 도적 · 유적 전투 핀만, 교회 · 보스 · 나그네 뺌) 수입과 위험한 피를 셈.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/blood_report.gd

const NIGHTS: int = 300


func _init() -> void:
	var br: BattleRules = load("res://data/battle/rules.tres")
	var tr: TerritoryRules = load("res://data/territory/rules.tres")
	var events: Array[NightEventData] = []
	var traveler: NightEventData = load("res://data/night_events/traveler.tres")
	print("피 곡선 (밤 지도 %d밤 평균, 검은 숲 4일 이후 무작위 핀)" % NIGHTS)
	print("  단계  안전한 밤(전투 핀 전부)  교회 핀  나그네 핀 나옴  나그네 마심  영주 식사  안전한 밤 − 식사")
	for stage in [1, 2, 3]:
		var safe: float = 0.0
		var church: float = 0.0
		var travelers: int = 0
		for i in NIGHTS:
			var night := NightMapLogic.new(load("res://data/field/maps/frontier.tres"), load("res://data/field/rules.tres"), 9)
			night.rng.seed = i * 7 + stage
			night.pins_maker.place_pins(events)
			for at: String in night.pins:
				var pin: Dictionary = night.pins[at]
				match String(pin.kind):
					"beast", "bandit", "ruin":
						for group in pin.battles:
							safe += _group_blood(String(group), stage, br)
					"church":
						for group in pin.battles:
							church += _group_blood(String(group), stage, br)
					"traveler":
						travelers += 1
		var drink: int = night_staged(traveler, stage)
		var meal: int = tr.meal_lord_by_stage[stage - 1]
		print("  %d     %5.1f                    %5.1f    %3d%%           %3d          %3d       %+5.1f" % [stage, safe / NIGHTS, church / NIGHTS, roundi(100.0 * travelers / NIGHTS), drink, meal, safe / NIGHTS - meal])
	print("  보스: %s · 승급 의식 %s · 영주 각성 %s" % [br.blood_boss, tr.stage_up.map(func(c: Dictionary) -> int: return int(c.blood)), tr.awaken_costs])
	print("  주의: 안전한 밤은 핀의 전투를 전부 이긴다고 친 위쪽 값 (실제로는 시간 안에 2~3곳). 06:00 손실 · 흡혈 보너스 · 칙령은 뺌")
	quit(0)


static func night_staged(ev: NightEventData, stage: int) -> int:
	var v: Variant = (ev.choices[0].effects as Dictionary).get("blood", 0)
	if v is Array:
		return int((v as Array)[clampi(stage - 1, 0, (v as Array).size() - 1)])
	return int(v)


static func _group_blood(group: String, stage: int, br: BattleRules) -> int:
	var total: int = 0
	for id in group.split("|", false):
		total += BattleOutcome.stage_blood(load("res://data/enemies/%s.tres" % id), stage, br)
	return total
