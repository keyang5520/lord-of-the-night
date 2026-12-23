extends SceneTree
## 스킬 이펙트 (C-227): 영주 스킬 15 · 낚아채기 · 본모습을 실제 전투 화면에서 하나씩 써 봄 — 그림이 뜨고, 끝나면 남지 않는지
## 실행: Godot --headless --path . --script res://tests/ui_skill_fx.gd
## 화면도 찍기: --headless 없이, 끝에 `-- shot=<폴더 전체 경로> [only=dh_veil,snatch]` → 스킬마다 네 순간을 이어 붙인 PNG

const BATTLE: String = "res://scenes/battle/dark_battle.tscn"
## 스킬 → 뜨는 첫 그림 · 찍을 순간 (초)
const CASES: Dictionary = {
	"snatch": ["claw_4", [0.02, 0.08, 0.2, 0.4]],
	"dh_veil": ["veil", [0.15, 0.35, 0.55, 0.8]],
	"dh_mist": ["", [0.15, 0.6, 2.0, 5.0]],
	"dh_eclipse": ["", [0.2, 0.45, 1.0, 3.0]],
	"dh_snuff": ["snuff", [0.1, 0.22, 0.32, 0.5]],
	"dh_whisper": ["whisper", [0.15, 0.4, 0.7, 1.5]],
	"dh_puppet": ["", [0.2, 0.38, 1.0, 5.15]],
	"dh_tether": ["tether", [0.05, 0.15, 0.25, 0.45]],
	"dh_stroke": ["stroke", [0.05, 0.13, 0.25, 0.4]],
	"dh_mark": ["mark", [0.1, 0.25, 0.45, 1.5]],
	"dh_trail": ["trail", [0.1, 0.25, 0.45, 1.2]],
	"dh_fang": ["fang", [0.2, 0.25, 0.4, 0.6]],
	"dh_bless": ["bless", [0.15, 0.35, 0.6, 1.5]],
	"dh_dread": ["dread", [0.15, 0.4, 0.8, 1.5]],
	"dh_frenzy": ["", [0.2, 0.5, 1.2, 3.0]],
	"dh_oath": ["oath", [0.2, 0.45, 0.65, 0.95]],
	"true_form": ["", [0.4, 0.66, 0.85, 2.0]],
	"true_form_off": ["", [0.25, 0.5, 0.72, 1.2]],
	"true_form_hit": ["claw_4", [0.05, 0.15, 0.3, 6.8]],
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
	for sheet: String in DarkFxSheets.SHEETS:
		var tex: Texture2D = DarkHud.tex("fx/" + sheet)
		var made: Array = DarkFxSheets.SHEETS[sheet]
		if tex == null or tex.get_size() != Vector2(int(made[0]) * (made[4] as Array).size(), made[1]):
			_check(false, "%s: 그림 없음 · 크기 다름" % sheet)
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
	var logic: DarkBattleLogic = scene._logic
	var view: Node = scene._stage_view
	scene.set_process(false)
	for i in 25:  # 서로 다가설 때까지
		logic.step()
		view.advance(logic.dark.tick)
	logic.carried_blood = 10
	logic.snatch_cd = 0.0
	var foes: Array[DarkUnit] = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())
	for foe in foes:  # 이펙트만 보려고 안 쓰러지게
		foe.data = foe.data.duplicate()
		foe.data.max_hp = 9999
		foe.hp = 9999
	var dark: Array[DarkUnit] = foes.filter(func(u: DarkUnit) -> bool: return not logic.unit_lit(u))
	var lit: Array[DarkUnit] = foes.filter(func(u: DarkUnit) -> bool: return logic.unit_lit(u))
	if dark.is_empty():
		foes[0].pos = Vector2(330, 260)
		dark = [foes[0]]
		lit.erase(foes[0])
	scene._fx.clear()
	view.fx.clear()
	var ok: bool = false
	if id == "snatch":
		await _impact(scene, logic, view, dark[0])
		ok = logic.snatch(dark[0])
	elif id.begins_with("true_form"):
		logic.thirst_gauge = logic.thirst_max()
		ok = logic.use_true_form()
		_check(view.fx.form == "in" and view.fx.pace(0.016, 0.016) == ([0.0, 0.016] as Array[float]), "변신하는 동안 전투는 멈추고 그림만 흐름")
		if id == "true_form_off":
			for i in 40:
				view.advance(0.05)
			logic.true_form_left = 0.01
			logic.step()
			_check(view.fx.form == "off" and not view.fx.girl_shows(), "시간이 다 되면 풀리기 시작 (소녀는 아직)")
			for i in 5:  # 변신이 터질 때의 짧은 멈춤을 흘려보냄
				view.fx.pace(0.016, 0.016)
			_check(view.fx.pace(0.016, 0.016) == ([0.016, 0.016] as Array[float]), "풀리는 동안 전투는 계속 흐름")
			view.advance(0.75)
			_check(view.fx.girl_shows() and view._lord.act == "spent", "껍질이 깨지고 지친 소녀가 남음")
			logic.snatch_cd = 0.0
			logic.snatch(dark[0])
			_check(view.fx.form == "" and view._lord.act == "attack", "풀리는 도중 낚아채도 본모습으로 안 돌아감")
			view.fx.clear()
			view.fx._form_at = view.lord_at()
			view.fx._set_form("off")
		if id == "true_form_hit":
			for i in 40:
				view.advance(0.05)
			_check(view.fx.form == "on", "변신이 끝나면 밤의 여왕으로 서 있음")
			logic.snatch_cd = 0.0
			logic.snatch(dark[0])
			_check(view.fx.form == "hit", "본모습으로 낚아챔")
	else:
		var skill: SkillData = load("res://data/skills/%s.tres" % id)
		logic.lord_skills[2 if logic.lord_skills.size() > 2 else 0] = skill
		var spot := Vector2(-1, -1)
		var spot2 := Vector2(-1, -1)
		var target: DarkUnit = null
		match logic.skill_target_kind(skill):
			"spot":
				spot = Vector2(560, 280)
			"line":
				spot = dark[0].pos + Vector2(-150, 50)
				spot2 = dark[0].pos + Vector2(150, -50)
			"light":
				for foe in foes:
					if foe.torch_radius > 0.0:
						target = foe
			"enemy":
				target = dark[0] if id == "dh_fang" or lit.is_empty() else lit[0]
		if id == "dh_dread":
			for i in mini(3, foes.size()):
				foes[i].fleeing = true
		ok = logic.use_skill(skill, target, spot, spot2)
		if not ok:
			print("    ", logic.skill_block_reason(skill, target, spot))
	_check(ok, "%s: 씀" % id)
	var first: String = CASES[id][0]
	if first != "":
		_check(view.fx._shots.any(func(o: Dictionary) -> bool: return o.id == first), "%s: 「%s」 그림이 뜸" % [id, first])
	var strip: Image = Image.create(1152 * 2, 648 * 2, false, Image.FORMAT_RGB8) if out != "" else null
	var now: float = 0.0
	for i in 4:
		var goal: float = CASES[id][1][i]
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
		strip.save_png(out.path_join(id + ".png"))
	for i in 200:  # 스킬이 다 끝난 뒤
		for unit in logic.stage_units:
			unit.lured = 0.0
			unit.puppet = 0.0
			unit.marked = 0.0
			unit.shrouded = 0.0
			unit.rooted = 0.0  # 그사이 동료가 스스로 쓴 재주
			unit.pulling = 0.0
			unit.taunt_left = 0.0
			unit.grab_target = null
			unit.remove_status(BattleTypes.Status.STUN)
		logic.frenzy_left = 0.0
		logic.true_form_left = 0.0
		if view.fx.form == "on":
			view.fx._set_form("off")
		logic.eclipse_zones.clear()
		for zone in view.fx._zones:
			zone.zone.life = 0.0
		view.advance(0.05)
	var left: int = (0 if view.fx.form == "" else 1) + view.fx._reel.size() + view.fx._shots.size() + view.fx._flies.size() + view.fx._ghosts.size() + view.fx._zones.size()
	for unit: DarkUnit in view.fx._on:
		left += view.fx._on[unit].size()
	_check(left == 0, "%s: 끝나면 남은 그림 없음 (%d)" % [id, left])


## 낚아채기의 손맛 (C-227): 멈춤 · 흔들림 · 휘청임 · 참은 만큼 큰 손톱 · 소리. 피해는 규칙 그대로
func _impact(_scene: Node, logic: DarkBattleLogic, view: Node, foe: DarkUnit) -> void:
	var fx: RefCounted = view.fx
	for case: Array in [[0.0, "claw"], [0.4, "claw_2"], [0.7, "claw_3"], [1.0, "claw_4"]]:
		logic.snatch_cd = 0.0
		logic.snatch_wait = logic.dark.snatch_wait_seconds * float(case[0])
		var want: int = maxi(roundi(logic.snatch_damage(foe) * logic.snatch_wait_mult()), 1)
		var hp: int = foe.hp
		logic.snatch(foe)
		_check(hp - foe.hp == want, "피해는 그대로 (%d)" % want)
		_check(fx._shots.any(func(o: Dictionary) -> bool: return o.id == case[1]), "참은 정도 %d%% → %s" % [roundi(case[0] * 100), case[1]])
		_check(fx.pace(0.016, 0.016) == ([0.0, 0.0] as Array[float]), "맞는 순간 멈춤")
		var still: float = 0.016
		while fx.pace(0.016, 0.016)[0] <= 0.0:
			still += 0.016
		_check(still <= 0.066, "0.05초쯤 뒤에 다시 흐름 (%.3f)" % still)
		_check(fx.shake_offset().length() <= 4.0 * view.dot(), "흔들림은 약하게 (%.1f px)" % fx.shake_offset().length())
		view.advance(0.03)
		_check(fx.seen_pos(foe).distance_to(foe.pos) > 3.0, "적이 밀려 보임 (%.1f)" % fx.seen_pos(foe).distance_to(foe.pos))
		view.advance(1.0)
		_check(fx.seen_pos(foe) == foe.pos, "제자리로 돌아옴")
	_check(int(fx.sfx.played.get("claw", 0)) == 4 and int(fx.sfx.played.get("thud", 0)) == 4 and int(fx.sfx.played.get("drain", 0)) == 4, "소리: 할퀴기 · 닿음 · 피 얻기 (%s)" % fx.sfx.played)
	if fx.sfx.enabled:  # 창 모드: 소리 파일이 실제로 실리고 재생됨
		_check(fx.sfx._streams.size() == 5 and fx.sfx._players.any(func(p: AudioStreamPlayer) -> bool: return p.playing), "소리 파일 재생 중")
	logic.snatch_cd = 0.0
	logic.snatch_wait = logic.dark.snatch_wait_seconds
	fx.clear()
