extends SceneTree
## 지도 능력 스위치 (C-205) 전 → 후 숫자 보기 (테스트가 아님): 하룻밤 전투 수 · 피 수입이 사냥 연쇄 (이동 0분 · 피 +10% × 연쇄)가
## 없어지면 얼마나 줄어드나. 밤 지도를 실제 길로 걸어 가장 가까운 전투 핀부터 싸움 (전투는 전부 이긴 것으로 치고 30분씩만 흐름 —
## 승패 · 돌아가기 판단은 안 봄, 걷는 시간과 연쇄만 재는 어림값). 피 = 그 핀 적들의 피 합 × 연쇄 보너스.
## 박쥐 정찰 · 그림자 걸음 · 피의 귀환 · 피 냄새 · 모험가 능력은 이 자동 플레이가 안 쓰므로 숫자에 안 들어감.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/map_ability_report.gd

const NIGHTS: int = 30


func _init() -> void:
	print("지도 능력 켬 → 끔 (각 %d밤 · 가까운 전투 핀부터 · 전부 이긴 것으로 침)" % NIGHTS)
	print("  밤    지도 능력  전투 수  그중 연쇄  피 (어림)  쓴 시간")
	for day in [2, 3, 4]:
		var rows: Array = []
		for on: bool in [true, false]:
			NightMapLogic.abilities_override = on
			rows.append(_measure(day))
			print("  %d일   %s        %5.2f    %5.2f     %6.1f    %4.0f분" % [day, "켬" if on else "끔", rows[-1][0], rows[-1][1], rows[-1][2], rows[-1][3]])
		print("        차이: 전투 %+.2f (%+.0f%%) · 피 %+.1f (%+.0f%%)" % [rows[1][0] - rows[0][0], 100.0 * (rows[1][0] / maxf(rows[0][0], 0.01) - 1.0),
				rows[1][2] - rows[0][2], 100.0 * (rows[1][2] / maxf(rows[0][2], 0.01) - 1.0)])
	NightMapLogic.abilities_override = null
	quit(0)


## [전투 수, 연쇄로 이어진 전투 수, 피, 쓴 분] 평균
func _measure(day: int) -> Array:
	var fights: int = 0
	var chained: int = 0
	var blood: float = 0.0
	var minutes: int = 0
	for seed_value in range(1, NIGHTS + 1):
		var run := RunState.new(load("res://data/run/stage1_field.tres"))
		run.rng.seed = seed_value * 31 + day
		run.start()
		run.opening.skip()
		run.prologue = false
		run.night_index = day - 1
		run.add_hunter(2, "archer", "브람", "h_bram")
		var night: NightMapLogic = run.make_night_map()
		night.rng.seed = seed_value * 17 + day
		night.no_fog = true
		night.battle_requested.connect(func(_r: Dictionary) -> void: pass)
		var guard: int = 0
		while not night.returned and not night.is_dawn() and guard < 40:
			guard += 1
			var best: String = ""
			var best_m: int = 99999
			for at: String in night.pins:
				var pin: Dictionary = night.pins[at]
				if at == night.site or not String(pin.get("kind", "")) in ["beast", "bandit", "patrol", "ruin"] or int(pin.get("index", 0)) != 0 or pin.has("guest") or pin.has("intro"):
					continue
				var m: int = int(night.route(night.site, at).minutes)
				if m >= 0 and m < best_m:
					best_m = m
					best = at
			if best == "":
				break
			var path: Array = night.route(night.site, best).path
			var stuck: bool = false
			for i in range(1, path.size()):
				var step: String = String(path[i])
				var pin_there: Dictionary = night.pin_at(step)
				var gain: float = _pin_blood(night, pin_there)
				if not night.can_move(step):
					stuck = true
					break
				night.move_to(step)
				if night.site != step:
					stuck = true
					break
				if not night.is_waiting_battle() and step == best:
					night.act("fight")
				if night.is_waiting_battle():
					fights += 1
					chained += 1 if night.chain > 0 else 0
					blood += gain * (1.0 + night.chain * night.rules.chain_blood_pct / 100.0)
					night.resolve_battle(BattleOutcome.Result.VICTORY)
				if night.returned or night.is_dawn():
					break
			if stuck:
				night.pins.erase(best)
		minutes += night.minutes
	return [float(fights) / NIGHTS, float(chained) / NIGHTS, blood / NIGHTS, float(minutes) / NIGHTS]


## 그 핀 첫 전투 적들의 피 합 (C-050 표)
func _pin_blood(night: NightMapLogic, pin: Dictionary) -> float:
	if pin.is_empty() or not night.is_battle_pin(pin):
		return 0.0
	var total: float = 0.0
	for id in night.pin_enemies(pin):
		var data: UnitData = load("res://data/enemies/%s.tres" % String(id)) as UnitData
		if data != null:
			total += data.reward_blood
	return total
