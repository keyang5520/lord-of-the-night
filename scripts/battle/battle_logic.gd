class_name BattleLogic
extends RefCounted
## 턴제 전투 규칙. 화면을 전혀 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
## 화면 쪽은 next_turn()으로 차례를 받고, attack()으로 행동을 넘긴다.

signal message(text: String)

var units: Array[BattleUnit] = []
var round_number: int = 0
var current: BattleUnit = null

var _queue: Array[BattleUnit] = []


func _init(p_units: Array[BattleUnit]) -> void:
	units = p_units


## 다음에 행동할 유닛을 돌려준다. 전투가 끝났으면 null.
func next_turn() -> BattleUnit:
	current = null
	if is_over():
		return null
	while current == null:
		if _queue.is_empty():
			_start_round()
		var candidate: BattleUnit = _queue.pop_front()
		if candidate.is_alive():
			current = candidate
	return current


func attack(attacker: BattleUnit, target: BattleUnit) -> int:
	var damage: int = maxi(attacker.data.attack - target.data.defense, 1)
	target.take_damage(damage)
	message.emit("%s의 공격! %s에게 %d 피해" % [attacker.get_display_name(), target.get_display_name(), damage])
	if not target.is_alive():
		message.emit("%s 쓰러짐" % target.get_display_name())
	return damage


## 적 AI: 지금은 살아 있는 상대 중 첫 번째를 때린다.
func choose_enemy_target(actor: BattleUnit) -> BattleUnit:
	for unit in units:
		if unit.team != actor.team and unit.is_alive():
			return unit
	return null


func is_over() -> bool:
	return not _team_alive(BattleUnit.Team.PLAYER) or not _team_alive(BattleUnit.Team.ENEMY)


## 이긴 팀. 아직 안 끝났으면 -1.
func get_winner() -> int:
	if not _team_alive(BattleUnit.Team.ENEMY):
		return BattleUnit.Team.PLAYER
	if not _team_alive(BattleUnit.Team.PLAYER):
		return BattleUnit.Team.ENEMY
	return -1


func _start_round() -> void:
	round_number += 1
	_queue.assign(units.filter(func(u: BattleUnit) -> bool: return u.is_alive()))
	_queue.sort_custom(_acts_before)
	message.emit("── %d라운드 ──" % round_number)


## 속도가 빠른 쪽이 먼저. 같으면 아군 먼저, 그다음은 목록 순서.
func _acts_before(a: BattleUnit, b: BattleUnit) -> bool:
	if a.data.speed != b.data.speed:
		return a.data.speed > b.data.speed
	if a.team != b.team:
		return a.team == BattleUnit.Team.PLAYER
	return units.find(a) < units.find(b)


func _team_alive(team: BattleUnit.Team) -> bool:
	for unit in units:
		if unit.team == team and unit.is_alive():
			return true
	return false
