extends SceneTree
## 동료 재주 이펙트 (C-227 ②): 하겐 · 브란 · 세라 · 카스 · 엘린의 재주와 갈래를 실제 전투 화면에서 하나씩 써 봄 — 그림이 뜨고, 끝나면 남지 않는지
## 실행: Godot --headless --path . --script res://tests/ui_party_fx.gd
## 화면도 찍기: --headless 없이, 끝에 `-- shot=<폴더 전체 경로> [only=trap_a,grab]` → 재주마다 네 순간을 이어 붙인 PNG

const BATTLE: String = "res://scenes/battle/dark_battle.tscn"
## 재주 → [동료, 갈래, 떠야 하는 그림, 찍을 순간 (초)]
const CASES: Dictionary = {
	"arrow": ["하겐", "", ["pierce"], [0.03, 0.08, 0.16, 0.3]],
	"trap": ["하겐", "", ["trap_set"], [0.15, 0.4, 0.6, 1.2]],
	"snap": ["하겐", "", ["maw"], [0.1, 0.29, 0.6, 1.3]],
	"snap_a": ["하겐", "a", ["trap_snap", "trap_wolf"], [0.06, 0.2, 0.35, 0.6]],
	"snap_b": ["하겐", "b", ["maw", "trap_blast"], [0.1, 0.32, 0.5, 0.9]],
	"pull": ["브란", "", ["aegis_back", "aegis"], [0.12, 0.3, 0.7, 1.05]],
	"torch": ["세라", "", ["gather", "gale"], [0.05, 0.12, 0.3, 0.8]],
	"torch_b": ["세라", "b", ["gale", "expose"], [0.12, 0.3, 0.6, 0.9]],
	"douse": ["세라", "a", ["splash"], [0.06, 0.25, 0.4, 0.6]],
	"grab": ["카스", "", ["execute"], [0.1, 0.35, 0.86, 1.8]],
	"grab_a": ["카스", "a", ["execute"], [0.05, 0.2, 0.7, 1.1]],
	"grab_b": ["카스", "b", ["execute", "coins"], [0.12, 0.25, 0.45, 0.7]],
	"aid": ["엘린", "", ["rose_back", "rose"], [0.2, 0.5, 1.0, 1.7]],
	"revive": ["엘린", "b", ["revive"], [0.2, 0.4, 0.7, 1.0]],
	"incense": ["엘린", "", ["censer"], [0.2, 0.5, 1.0, 3.0]],
	"incense_a": ["엘린", "a", ["censer"], [0.3, 0.7, 1.5, 3.0]],
}

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "실패", text])
	if not ok:
		_failures += 1


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var out: String = ""
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			out = arg.trim_prefix("shot=")
		elif arg.begins_with("only="):
			only = arg.trim_prefix("only=").split(",")
	for id: String in CASES:
		if only.is_empty() or only.has(id):
			await _one(id, out)
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _one(id: String, out: String) -> void:
	root.get_node("GameState").selected_encounter = load("res://data/encounters/dark/test_party5.tres")
	change_scene_to_file(BATTLE)
	for i in 4:
		await process_frame
	var scene: Node = current_scene
	var logic: DarkBattleLogic = scene.battle
	var view: Node = scene.stage_view
	var fx: RefCounted = view.fx
	scene.set_process(false)
	for i in 20:
		logic.step()
		view.advance(logic.dark.tick)
	var who: DarkUnit = null
	for unit in logic.stage_units:
		unit.data = unit.data.duplicate()
		unit.data.max_hp = 9999
		unit.hp = 9999
		unit.talent_cd = 99.0  # 다른 재주가 끼어들지 않게
		unit.incense_cd = 99.0
		unit.attack_cd = 99.0
		if unit.is_ally() and unit.get_display_name() == CASES[id][0]:
			who = unit
	if who == null:  # 테스트 파티에 없는 세라: 한 명을 세라로 바꿔 끼움
		for unit in logic.stage_units:
			if unit.is_ally():
				who = unit
				who.data.display_name = CASES[id][0]
				who.talent = "torch_shot"
				who.ranged = true
				view._actors.clear()
				break
	who.talent_branch = CASES[id][1]
	var foes: Array[DarkUnit] = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	scene.skill_fx.clear()
	fx.clear()
	var foe: DarkUnit = foes[0]
	who.pos = Vector2(300, 260)
	foe.pos = Vector2(420, 290)
	view.advance(0.5)
	view.advance(0.5)
	fx.clear()
	match id.get_slice("_", 0):
		"arrow":
			logic.attack_with(who, who.data.basic_attack, foe)
		"trap":
			_check(logic.use_role(who, true), "%s: 씀" % id)
		"snap":
			logic.traps.append({"pos": foe.pos + Vector2(4, 0), "root": 2.0, "branch": who.talent_branch, "attack": 20})
			logic._spring_traps()
			_check(foe.rooted > 0.0, "%s: 밟음" % id)
		"pull":
			_check(logic.use_role(who, true) and who.pulling > 0.0, "%s: 씀" % id)
		"torch":
			_check(logic.use_role(who, true), "%s: 씀" % id)
		"douse":
			for one in foes:
				one.torch_off = 99.0
			_check(logic.use_role(who, true), "%s: 씀" % id)
		"grab":
			foe.fleeing = true
			foe.pos = Vector2(480, 300)
			_check(logic.use_role(who, true), "%s: 쫓기 시작" % id)
			var ghosts: int = 0
			for i in 60:
				if who.grab_target == null:
					break
				logic._act_ally(who, logic.dark.tick)
				view.advance(logic.dark.tick)
				ghosts = maxi(ghosts, fx._ghosts.size())
			_check(ghosts > 0, "%s: 쫓는 동안 잔상 (%d)" % [id, ghosts])
		"aid":
			who.hp = 9999
			for unit in logic.stage_units:
				if unit.is_ally() and unit != who:
					unit.hp = 3000
					unit.pos = Vector2(390, 250)
					break
			view.advance(0.6)
			_check(logic._first_aid(who), "%s: 씀" % id)
		"revive":
			for unit in logic.stage_units:
				if unit.is_ally() and unit != who:
					unit.hp = 0
					unit.pos = Vector2(390, 250)
					break
			view.advance(0.6)
			fx.clear()
			_check(logic._first_aid(who), "%s: 씀" % id)
		"incense":
			_check(logic._incense(who), "%s: 씀" % id)
	for sheet: String in CASES[id][2]:
		_check(fx._shots.any(func(o: Dictionary) -> bool: return o.id == sheet), "%s: 「%s」 그림이 뜸" % [id, sheet])
	var strip: Image = Image.create(1152 * 2, 648 * 2, false, Image.FORMAT_RGB8) if out != "" else null
	var now: float = 0.0
	for i in 4:
		var goal: float = CASES[id][3][i]
		while now < goal - 0.001:
			var dt: float = minf(1.0 / 60.0, goal - now)
			now += dt
			scene._accum += dt
			if scene._accum >= logic.dark.tick:
				scene._accum -= logic.dark.tick
				logic.step()
			view.advance(dt)
		scene._refresh()
		await process_frame
		await process_frame
		if strip != null:
			var shot: Image = root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			strip.blit_rect(shot, Rect2i(0, 0, 1152, 648), Vector2i(i % 2 * 1152, i / 2 * 648))
	if strip != null:
		strip.save_png(out.path_join("party_" + id + ".png"))
	for i in 120:
		for unit in logic.stage_units:
			unit.rooted = 0.0
			unit.pulling = 0.0
			unit.taunt_left = 0.0
			unit.grab_target = null
			unit.remove_status(BattleTypes.Status.STUN)
		logic.dark_zones.clear()
		for zone in fx._zones:
			zone.zone.life = 0.0
		view.advance(0.05)
	var left: int = fx._shots.size() + fx._flies.size() + fx._ghosts.size() + fx._zones.size() + fx._bound.size() + fx._new_traps.size()
	for unit: DarkUnit in fx._on:
		left += fx._on[unit].size()
	_check(left == 0, "%s: 끝나면 남은 그림 없음 (%d)" % [id, left])
