class_name FieldLogic
extends RefCounted
## 필드 한 밤의 규칙 (field.md, field-play.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 사용 흐름 (화면 쪽):
##   try_move(dir) / walk_path(target) — 한 칸 걸을 때마다 시간 +3분, 수풀 조우
##   interact() — 앞 칸이나 선 칸의 지점 조사 (채집·줍기·길 잃은 사람·성 입구)
##   field_attack() — 앞 칸의 적을 때려 전투 (등 뒤면 기습)
##   use_ability(1~3) — 어둠 걸음 · 박쥐 변신 · 피 냄새 (field-play.md 5장)
##   interact_options() → 선택지가 여럿이면 화면이 고르게 하고 interact(id)
##   tick(delta) — 실시간: 순찰·시야·추격 (부딪히면 기습당함)
##   battle_requested 신호 → 전투 화면 → resolve_battle(결과)

signal message(text: String)
signal changed
## {enemies: Array[String], enemy_level: int, initiative: Initiative, field_enemy: FieldEnemy or null}
signal battle_requested(request: Dictionary)

## 전투 시작 방식 (field-play.md 3-2)
enum Initiative { PLAYER_FIRST, ENEMY_FIRST, AMBUSH }

## 적이 영주를 봤을 때 한 줄 대사 (field-play.md 3-1). 대사 다듬기는 writer 몫
const ALERT_LINES: Dictionary = {
	"bandit": "야, 거기 창백한 놈! 지갑 내놔!",
	"priest": "악마여! …성수, 성수가 어디…",
	"silver_monk": "흡혈귀다! 은도끼를 가져와라!",
	"wolf": "(으르렁)",
	"sigil_wolf": "(낮게 으르렁… 목의 인장이 빛난다)",
}

const WALKABLE: String = ".\"="
const BLOCKS_SIGHT: String = "T#"
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

var map: FieldMapData
var rules: FieldRules
## 몇째 날 밤인가 (구역이 열리는 날과 비교)
var day: int = 1
var player: Vector2i = Vector2i.ZERO
var facing: Vector2i = Vector2i(0, -1)
## 밤 시작(18:00)부터 흐른 분
var minutes: int = 0
var enemies: Array[FieldEnemy] = []
## 이 밤에 쓴 지점 id (채집·길 잃은 사람은 밤마다 다시 생김)
var used_points: Dictionary = {}
## 1막 동안 한 번만 주울 수 있는 지점 중 이미 주운 것 (런이 넘겨줌, 줍으면 여기에 더함)
var collected_once: Dictionary = {}
## 이 밤에 얻은 것: 아이템 id(또는 material·gold·residents) → 수
var loot: Dictionary = {}
## 파티 평균 레벨 (약한 적 즉시 처치 판정)
var party_level: float = 1.0
## 적 시야를 줄임 (칸): 리라가 사냥막에 있으면 1 (buildings.md 7-2)
var sight_penalty: int = 0
## 적 시야 배율: 사냥막 2레벨 0.9 (day-play.md 3장)
var sight_scale: float = 1.0
## 오늘 밤 파티의 유닛 id (동료 능력 지점)
var party_ids: Array[String] = []
## 1막 동안 남는 필드 상태 (런이 넘겨줌): "tower:<id>" 박쥐 탑 활성화, "open:<id>" 동료 능력으로 연 길
var flags: Dictionary = {}
## 영주 HP를 써야 할 양 (최대 HP %의 합, 런이 적용하고 0으로)
var lord_hp_cost_pct: int = 0
## 어둠 걸음 남은 시간·재사용 대기 (초)
var dark_walk_timer: float = 0.0
var dark_walk_cooldown: float = 0.0
## 피 냄새 남은 시간 (초)
var scent_timer: float = 0.0
## 이 밤에 보인 숨은 물건 (피 냄새·멀리 보기)
var revealed: Dictionary = {}
## 리라의 멀리 보기를 했나 (지도에 정예·숨은 적 표시)
var scouted: bool = false
## 성으로 돌아왔는가 (밤 끝)
var returned: bool = false
## 06:00 이후 햇빛 피해를 몇 번 받았나 (런이 영주 HP에 적용)
var sun_hits: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _brush_steps: int = 0
## 전투 화면으로 넘어가 있는 동안 필드를 멈춘다
var _waiting_battle: Dictionary = {}


func _init(p_map: FieldMapData, p_rules: FieldRules = null, p_day: int = 1) -> void:
	map = p_map
	rules = p_rules if p_rules != null else FieldRules.new()
	day = p_day
	player = map.start
	for patrol in map.patrols:
		if not _zone_open(_zone_by_id(patrol.zone)):
			continue
		# days: 이 날들에만 나오는 무리 (보름달 보스)
		if patrol.has("days") and not (patrol.days as Array).has(day):
			continue
		var enemy := FieldEnemy.new()
		enemy.id = patrol.id
		var ids: Array[String] = []
		for enemy_id in String(patrol.group).split("|", false):
			ids.append(enemy_id)
		enemy.group = ids
		enemy.zone_id = patrol.zone
		enemy.path = FieldEnemy.expand_path(patrol.path)
		enemy.pos = enemy.path[0]
		enemy.sight = patrol.get("sight", rules.sight_length)
		enemy.level = patrol.get("level", 0)
		if enemy.path.size() > 1:
			enemy.facing = _dir_to(enemy.path[0], enemy.path[1])
		enemies.append(enemy)


# ── 조회 ──────────────────────────────────────────────

## 지금 시각 "21:30"
func clock_text() -> String:
	var total: int = (rules.night_start + minutes) % (24 * 60)
	return "%02d:%02d" % [total / 60, total % 60]


func is_dawn() -> bool:
	return minutes >= rules.night_length


func is_waiting_battle() -> bool:
	return not _waiting_battle.is_empty()


func can_walk(pos: Vector2i) -> bool:
	return WALKABLE.contains(_tile(pos)) and _zone_open(map.zone_at(pos))


func enemy_at(pos: Vector2i) -> FieldEnemy:
	for enemy in enemies:
		if enemy.alive and enemy.pos == pos:
			return enemy
	return null


## 이 칸의 지점 (없으면 {}). 이미 쓴 지점은 빼고
func point_at(pos: Vector2i) -> Dictionary:
	for point in map.points:
		if point.pos != pos or used_points.has(point.id) or (point.once and collected_once.has(point.id)):
			continue
		if point.kind == "hidden" and not revealed.has(point.id):
			continue
		return point
	return {}


## 지도에 보여 줄 숨은 물건 (보인 것만)
func is_revealed(point_id: String) -> bool:
	return revealed.has(point_id)


## 지도 글자 (동료 능력으로 연 칸은 길)
func _tile(pos: Vector2i) -> String:
	if flags.has("tile:%d,%d" % [pos.x, pos.y]):
		return "."
	return map.tile(pos)


func in_brush(pos: Vector2i) -> bool:
	return _tile(pos) == "\""


## 이 적이 지금 영주를 보는가: 시야 부채꼴 안 + 가리는 것 없음 + 둘 다 수풀 밖
func sees_player(enemy: FieldEnemy) -> bool:
	if not enemy.alive or in_brush(player) or in_brush(enemy.pos) or dark_walk_timer > 0.0:
		return false
	var to_player: Vector2 = Vector2(player - enemy.pos)
	if to_player.length() > enemy.sight * sight_scale - sight_penalty + 0.5 or to_player == Vector2.ZERO:
		return false
	var angle: float = rad_to_deg(Vector2(enemy.facing).angle_to(to_player))
	if absf(angle) > rules.sight_angle_deg / 2.0 + 0.1:
		return false
	return _clear_line(enemy.pos, player)


## 영주가 이 적의 등 뒤(시야 반대쪽 90°)에 있는가 (field-play.md 3-2 기습)
func is_behind(enemy: FieldEnemy) -> bool:
	var from_enemy: Vector2 = Vector2(player - enemy.pos)
	if from_enemy == Vector2.ZERO:
		return false
	var angle: float = rad_to_deg(Vector2(-enemy.facing).angle_to(from_enemy))
	return absf(angle) <= 45.1


# ── 영주 행동 ─────────────────────────────────────────

## 한 칸 걷기 (8방향). 대각선은 양옆이 막혀 있으면 못 감. 걸으면 true
func try_move(dir: Vector2i) -> bool:
	if returned or is_waiting_battle() or dir == Vector2i.ZERO:
		return false
	facing = dir
	var target: Vector2i = player + dir
	if not can_walk(target) or enemy_at(target) != null:
		changed.emit()
		return false
	if dir.x != 0 and dir.y != 0 and (not can_walk(player + Vector2i(dir.x, 0)) or not can_walk(player + Vector2i(0, dir.y))):
		changed.emit()
		return false
	player = target
	_spend(rules.minutes_per_tile)
	_check_brush()
	changed.emit()
	return true


## 클릭한 곳까지의 길 (8방향 BFS). 못 가면 빈 배열. 시작 칸은 빼고 도착 칸은 포함
func find_path(target: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if target == player:
		return result
	var came: Dictionary = {player: player}
	var queue: Array[Vector2i] = [player]
	var goal_open: bool = can_walk(target)
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == target or (not goal_open and _chebyshev(cur, target) == 1):
			while cur != player:
				result.push_front(cur)
				cur = came[cur]
			return result
		for dir in DIRS:
			var next: Vector2i = cur + dir
			if came.has(next) or not can_walk(next):
				continue
			if dir.x != 0 and dir.y != 0 and (not can_walk(cur + Vector2i(dir.x, 0)) or not can_walk(cur + Vector2i(0, dir.y))):
				continue
			came[next] = cur
			queue.append(next)
	return result


## 조사할 지점 (앞 칸, 없으면 선 칸)
func focus_point() -> Dictionary:
	var point: Dictionary = point_at(player + facing)
	return point if not point.is_empty() else point_at(player)


## 지금 조사하면 고를 수 있는 것: [{id, label, enabled, reason}]. 하나뿐이면 화면은 바로 interact()
func interact_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var point: Dictionary = focus_point()
	match point.get("kind", ""):
		"":
			pass
		"exit":
			options.append({"id": "home", "label": "성으로 귀환", "enabled": true, "reason": ""})
			if _tower_active():
				options.append({"id": "to_tower", "label": "박쥐 탑으로 날아가기 (+%d분)" % rules.tower_minutes, "enabled": true, "reason": ""})
		"tower":
			if not _tower_active():
				options.append({"id": "activate", "label": "박쥐 탑 활성화", "enabled": true, "reason": ""})
			else:
				options.append({"id": "tower_home", "label": "성으로 순간 이동 (+%d분, 귀환)" % rules.tower_minutes, "enabled": true, "reason": ""})
		"ability":
			var who: String = _companion_name(point.companion)
			var ready: bool = party_ids.has(point.companion)
			options.append({"id": "ability", "label": "%s: %s" % [who, point.label], "enabled": ready,
				"reason": "" if ready else "%s 파티에 있어야 함" % BattleTypes.josa(who, "이", "가")})
		_:
			options.append({"id": "", "label": "조사", "enabled": true, "reason": ""})
	return options


## 앞 칸(없으면 선 칸)의 지점을 조사한다. option은 interact_options()의 id (비우면 첫 번째). 한 일을 문장으로 (없으면 "")
func interact(option: String = "") -> String:
	if returned or is_waiting_battle():
		return ""
	var point: Dictionary = focus_point()
	if point.is_empty():
		return ""
	var options: Array[Dictionary] = interact_options()
	if option == "" and not options.is_empty():
		option = options[0].id
	var text: String = ""
	match point.kind:
		"exit":
			if option == "to_tower":
				var tower: Dictionary = _point_by_kind("tower")
				player = tower.pos + Vector2i(0, 1)
				_spend(rules.tower_minutes)
				text = "박쥐 떼가 되어 박쥐 탑으로 날아갔다."
			else:
				returned = true
				text = "성으로 돌아왔다." + (" (새벽 손실 %d%%)" % roundi(rules.dawn_loss_ratio * 100) if is_dawn() else "")
		"tower":
			if option == "activate":
				flags["tower:" + point.id] = true
				text = "박쥐 탑이 깨어났다. 이제 성과 탑 사이를 날아다닐 수 있다."
			else:
				_spend(rules.tower_minutes)
				returned = true
				text = "박쥐 떼가 되어 성으로 날아왔다."
		"hidden":
			_add_loot(point.item, point.amount)
			collected_once[point.id] = true
			text = "숨겨진 것을 찾았다: %s +%d" % [_item_name(point.item), point.amount]
		"bat":
			text = "박쥐 변신 지점이다. (능력 2로 날아갈 수 있다)"
		"ability":
			if not party_ids.has(point.companion):
				text = "%s 있으면… %s" % [BattleTypes.josa(_companion_name(point.companion), "이", "가"), point.get("text", "")]
				if point.effect == "none":
					text = point.get("text", "")
			else:
				text = _use_companion_point(point)
		"gather":
			_add_loot(point.item, point.amount)
			used_points[point.id] = true
			_spend(point.minutes)
			text = "채집: %s +%d" % [_item_name(point.item), point.amount]
		"drop":
			_add_loot(point.item, point.amount)
			collected_once[point.id] = true
			text = "주웠다: %s +%d" % [_item_name(point.item), point.amount]
		"lost":
			_add_loot("residents", point.amount)
			used_points[point.id] = true
			_spend(point.minutes)
			text = "길 잃은 사람을 성으로 보냈다 (내일 주민 +%d)" % point.amount
	message.emit(text)
	changed.emit()
	return text


func _use_companion_point(point: Dictionary) -> String:
	_spend(point.get("minutes", 0))
	if point.once:
		collected_once[point.id] = true
	match point.effect:
		"open":
			for tile: Vector2i in point.tiles:
				flags["tile:%d,%d" % [tile.x, tile.y]] = true
		"loot":
			_add_loot(point.item, point.amount)
			if point.get("bonus", "") != "":
				_add_loot(point.bonus, 1)
		"scout":
			scouted = true
			used_points[point.id] = true
			for p in map.points:
				if p.kind == "hidden":
					revealed[p.id] = true
	return point.get("text", "")


# ── 영주 능력 (field-play.md 5장) ─────────────────────────

## 1 어둠 걸음 · 2 박쥐 변신 · 3 피 냄새. 쓰면 결과 문장, 못 쓰면 이유 문장
func use_ability(index: int) -> String:
	if returned or is_waiting_battle():
		return ""
	var text: String = ""
	match index:
		1:
			if dark_walk_cooldown > 0.0:
				return _fail("어둠 걸음: %d초 뒤에 다시" % ceili(dark_walk_cooldown))
			dark_walk_timer = rules.dark_walk_seconds
			dark_walk_cooldown = rules.dark_walk_cooldown
			lord_hp_cost_pct += rules.dark_walk_hp_pct
			text = "어둠 걸음: %d초 동안 적 눈에 띄지 않는다 (최대 HP %d%%)" % [rules.dark_walk_seconds, rules.dark_walk_hp_pct]
		2:
			var bat: Dictionary = {}
			for pos: Vector2i in [player, player + facing]:
				var point: Dictionary = point_at(pos)
				if point.get("kind", "") == "bat":
					bat = point
			if bat.is_empty():
				return _fail("박쥐 변신: 표시된 지점에서만 (작은 박쥐 무늬)")
			if not can_walk(bat.to) or enemy_at(bat.to) != null:
				return _fail("박쥐 변신: 내려앉을 곳이 막혀 있다")
			player = bat.to
			_spend(rules.bat_minutes)
			text = "박쥐 떼로 흩어져 건너편에 내려앉았다. (+%d분)" % rules.bat_minutes
		3:
			scent_timer = rules.scent_seconds
			_spend(rules.scent_minutes)
			var found: int = 0
			for point in map.points:
				if (point.kind == "hidden" or point.kind == "lost") and _chebyshev(point.pos, player) <= rules.scent_radius:
					if point.kind == "hidden" and not (point.once and collected_once.has(point.id)):
						revealed[point.id] = true
						found += 1
			text = "피 냄새… 근처에 숨은 것 %d개" % found
	message.emit(text)
	changed.emit()
	return text


func _fail(text: String) -> String:
	message.emit(text)
	return text


## 피 냄새가 퍼져 있는 동안 길 잃은 사람도 표시 (화면용)
func scent_active() -> bool:
	return scent_timer > 0.0


func _tower_active() -> bool:
	var tower: Dictionary = _point_by_kind("tower")
	return not tower.is_empty() and flags.has("tower:" + tower.id)


func _point_by_kind(kind: String) -> Dictionary:
	for point in map.points:
		if point.kind == kind:
			return point
	return {}


func _companion_name(unit_id: String) -> String:
	var path: String = "res://data/units/%s.tres" % unit_id
	if ResourceLoader.exists(path):
		return (load(path) as UnitData).display_name
	return {"wolf_child": "루", "mage": "니엘", "priest": "아벨", "alchemist": "오스릭", "guard_captain": "가렛"}.get(unit_id, unit_id)


## 앞 칸의 적을 필드 공격. 등 뒤면 기습, 약하면 즉시 처치. 공격했으면 true
func field_attack() -> bool:
	if returned or is_waiting_battle():
		return false
	var enemy: FieldEnemy = enemy_at(player + facing)
	if enemy == null:
		return false
	var behind: bool = enemy.state != FieldEnemy.State.CHASE and is_behind(enemy)
	if _instant_kill(enemy):
		return true
	_request_battle(enemy.group, _enemy_level(enemy), Initiative.AMBUSH if behind else Initiative.PLAYER_FIRST, enemy)
	return true


## 전투가 끝난 뒤: 이기면 그 무리는 이 밤 동안 사라지고, 시간이 흐른다
func resolve_battle(result: BattleLogic.Result) -> void:
	var enemy: FieldEnemy = _waiting_battle.get("field_enemy")
	_waiting_battle = {}
	match result:
		BattleLogic.Result.VICTORY:
			if enemy != null:
				enemy.alive = false
			_spend(rules.minutes_battle)
		BattleLogic.Result.FLED:
			if enemy != null:
				_reset_enemy(enemy)
				enemy.calm_timer = rules.lose_sight_seconds
			_spend(rules.minutes_fled)
	changed.emit()


# ── 실시간: 적 ────────────────────────────────────────

func tick(delta: float) -> void:
	if returned or is_waiting_battle():
		return
	dark_walk_timer = maxf(dark_walk_timer - delta, 0.0)
	dark_walk_cooldown = maxf(dark_walk_cooldown - delta, 0.0)
	scent_timer = maxf(scent_timer - delta, 0.0)
	for enemy in enemies:
		if not enemy.alive:
			continue
		enemy.calm_timer = maxf(enemy.calm_timer - delta, 0.0)
		if enemy.calm_timer <= 0.0 and sees_player(enemy):
			if enemy.state != FieldEnemy.State.CHASE:
				message.emit("! %s" % ALERT_LINES.get(enemy.leader_id(), "!"))
			enemy.state = FieldEnemy.State.CHASE
			enemy.lost_timer = 0.0
		elif enemy.state == FieldEnemy.State.CHASE:
			enemy.lost_timer += delta
			if enemy.lost_timer >= rules.lose_sight_seconds:
				enemy.state = FieldEnemy.State.RETURN
		enemy.step_timer += delta
		var step_time: float = rules.chase_step_seconds if enemy.state == FieldEnemy.State.CHASE else rules.patrol_step_seconds
		while enemy.step_timer >= step_time and not is_waiting_battle():
			enemy.step_timer -= step_time
			_enemy_step(enemy)
	changed.emit()


func _enemy_step(enemy: FieldEnemy) -> void:
	match enemy.state:
		FieldEnemy.State.CHASE:
			if _chebyshev(enemy.pos, player) <= 1:
				enemy.facing = _dir_to(enemy.pos, player)
				# 부딪혀 옴 → 기습당함 (적 턴부터)
				_request_battle(enemy.group, _enemy_level(enemy), Initiative.ENEMY_FIRST, enemy)
				return
			_enemy_move_toward(enemy, player)
		FieldEnemy.State.RETURN:
			var home: Vector2i = enemy.path[enemy.path_index]
			if enemy.pos == home:
				enemy.state = FieldEnemy.State.PATROL
			else:
				_enemy_move_toward(enemy, home)
		FieldEnemy.State.PATROL:
			if enemy.path.size() < 2:
				return
			var next_index: int = enemy.path_index + enemy.path_dir
			if next_index < 0 or next_index >= enemy.path.size():
				enemy.path_dir = -enemy.path_dir
				next_index = enemy.path_index + enemy.path_dir
			var next: Vector2i = enemy.path[next_index]
			if next == player or enemy_at(next) != null:
				enemy.facing = _dir_to(enemy.pos, next)
				return
			enemy.facing = _dir_to(enemy.pos, next)
			enemy.pos = next
			enemy.path_index = next_index


func _enemy_move_toward(enemy: FieldEnemy, target: Vector2i) -> void:
	var best: Vector2i = enemy.pos
	var best_dist: int = _chebyshev(enemy.pos, target) * 10 + (enemy.pos - target).length_squared()
	for dir in DIRS:
		var next: Vector2i = enemy.pos + dir
		if not can_walk(next) or next == player or enemy_at(next) != null:
			continue
		var dist: int = _chebyshev(next, target) * 10 + (next - target).length_squared()
		if dist < best_dist:
			best = next
			best_dist = dist
	if best != enemy.pos:
		enemy.facing = _dir_to(enemy.pos, best)
		enemy.pos = best


func _reset_enemy(enemy: FieldEnemy) -> void:
	enemy.state = FieldEnemy.State.RETURN
	enemy.lost_timer = 0.0


# ── 내부 ──────────────────────────────────────────────

func _request_battle(group: Array[String], level: int, initiative: Initiative, enemy: FieldEnemy) -> void:
	_waiting_battle = {"enemies": group, "enemy_level": level, "initiative": initiative, "field_enemy": enemy}
	var how: String = {Initiative.AMBUSH: "등 뒤에서 덮쳤다!", Initiative.PLAYER_FIRST: "먼저 공격했다!",
		Initiative.ENEMY_FIRST: "적이 덮쳐 왔다!"}[initiative]
	message.emit(how)
	battle_requested.emit(_waiting_battle)


## 약한 적 즉시 처치 (field-play.md 3-3): 적 레벨이 파티 평균보다 5 이상 낮고 정예·보스·영입 대상이 아니면
func _instant_kill(enemy: FieldEnemy) -> bool:
	var level: int = _enemy_level(enemy)
	if party_level - level < rules.instant_kill_level_gap:
		return false
	for enemy_id in enemy.group:
		var data: UnitData = load("res://data/enemies/%s.tres" % enemy_id)
		if data == null or data.tier != BattleTypes.Tier.NORMAL or enemy_id == "bandit_accountant":
			return false
		_add_loot("blood", data.reward_blood)
		_add_loot("gold", data.reward_gold)
		_add_loot("exp", floori(data.reward_exp * 0.5))
	enemy.alive = false
	_spend(rules.minutes_instant_kill)
	message.emit("한 방에 쓰러뜨렸다! (경험치 절반)")
	changed.emit()
	return true


## 전투 전리품을 이 밤의 전리품에 (이겼을 때). reward_items는 "가죽 1" 같은 이름 문자열
func add_battle_loot(logic: BattleLogic) -> void:
	if logic.get_result() != BattleLogic.Result.VICTORY:
		return
	_add_loot("blood", logic.get_blood_to_storage())
	_add_loot("gold", logic.get_reward_gold())
	for entry in logic.get_reward_items():
		var parts: PackedStringArray = entry.rsplit(" ", true, 1)
		var item_id: String = _item_id_by_name(parts[0])
		if item_id != "":
			_add_loot(item_id, int(parts[1]) if parts.size() == 2 else 1)


static var _name_to_id: Dictionary = {}


## 아이템 이름 → id (enemies.csv의 reward_items가 이름으로 적혀 있어서). "포션"은 하급 회복약
static func _item_id_by_name(item_name: String) -> String:
	if _name_to_id.is_empty():
		_name_to_id["포션"] = "potion_small"
		for file_name in DirAccess.get_files_at("res://data/items/"):
			var path: String = "res://data/items/" + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var item: ItemData = load(path)
				_name_to_id[item.display_name] = item.id
	return _name_to_id.get(item_name, "")


func _check_brush() -> void:
	if not in_brush(player):
		return
	var zone: Dictionary = map.zone_at(player)
	var table: String = zone.get("encounters", "")
	if table == "":
		return
	_brush_steps += 1
	if _brush_steps % rules.brush_steps != 0 or rng.randf() >= rules.brush_chance:
		return
	var options: PackedStringArray = table.split(";", false)
	var ids: Array[String] = []
	for enemy_id in options[rng.randi_range(0, options.size() - 1)].split("|", false):
		ids.append(enemy_id)
	# 수풀 조우: 보통은 아군부터, 정예가 섞이면 적부터 (field-play.md 3-2)
	var elite: bool = ids.any(func(i: String) -> bool:
		var data: UnitData = load("res://data/enemies/%s.tres" % i)
		return data != null and data.tier != BattleTypes.Tier.NORMAL)
	message.emit("수풀에서 무언가 튀어나왔다!")
	_request_battle(ids, zone.get("enemy_level", 1), Initiative.ENEMY_FIRST if elite else Initiative.PLAYER_FIRST, null)


func _spend(amount: int) -> void:
	var before: int = minutes
	minutes += amount
	if before < rules.warn_minutes and minutes >= rules.warn_minutes:
		message.emit("새벽이 다가옵니다… (04:00)")
	if before < rules.strong_warn_minutes and minutes >= rules.strong_warn_minutes:
		message.emit("곧 해가 뜬다! (05:30)")
	# 06:00이 되는 순간 1번, 그 뒤 10분마다 1번
	var ticks: int = _sun_ticks_at(minutes) - _sun_ticks_at(before)
	if ticks > 0:
		sun_hits += ticks
		message.emit("햇빛이 살을 태운다! (영주 최대 HP %d%% × %d)" % [rules.sun_damage_pct, ticks])


func _sun_ticks_at(at_minutes: int) -> int:
	if at_minutes < rules.night_length:
		return 0
	return (at_minutes - rules.night_length) / rules.sun_damage_every + 1


func _add_loot(item: String, amount: int) -> void:
	if amount != 0:
		loot[item] = loot.get(item, 0) + amount


func _item_name(item: String) -> String:
	match item:
		"material":
			return "자재"
		"gold":
			return "금화"
		"residents":
			return "주민"
	var data: ItemData = load("res://data/items/%s.tres" % item) if ResourceLoader.exists("res://data/items/%s.tres" % item) else null
	return data.display_name if data != null else item


func _zone_by_id(zone_id: String) -> Dictionary:
	for zone in map.zones:
		if zone.id == zone_id:
			return zone
	return {}


func _zone_open(zone: Dictionary) -> bool:
	return zone.is_empty() or int(zone.unlock_day) <= day


## 무리에 적 레벨이 따로 있으면 그것 (보스), 아니면 구역의 적 레벨
func _enemy_level(enemy: FieldEnemy) -> int:
	return enemy.level if enemy.level > 0 else _zone_level(enemy.zone_id)


func _zone_level(zone_id: String) -> int:
	return int(_zone_by_id(zone_id).get("enemy_level", 1))


func _clear_line(from: Vector2i, to: Vector2i) -> bool:
	var steps: int = _chebyshev(from, to)
	for i in range(1, steps):
		var p: Vector2 = Vector2(from).lerp(Vector2(to), float(i) / steps)
		if BLOCKS_SIGHT.contains(_tile(Vector2i(roundi(p.x), roundi(p.y)))):
			return false
	return true


static func _chebyshev(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _dir_to(from: Vector2i, to: Vector2i) -> Vector2i:
	return Vector2i(signi(to.x - from.x), signi(to.y - from.y))
