extends SceneTree
## 2막의 보이는 것 (docs/changes/act2-start.md): 장면마다 배경과 말하는 사람의 초상이 있음 · 장치의 소품 그림 · 전투 이름 줄이기 · 나서는 사람이 앞으로.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_look.gd

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _go() -> void:
	await process_frame
	_test_scenes()
	_test_props()
	_test_names()
	_test_bodies()
	await _test_step_in()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _has_face(slot: String) -> bool:
	return Portraits.texture(Portraits.face_of(slot.get_slice("/", 0), slot.get_slice("/", 1) if slot.contains("/") else "")) != null


func _test_scenes() -> void:
	print("[장면의 배경과 초상]")
	var no_bg: PackedStringArray = []
	var no_face: Dictionary = {}
	for id: String in Act2Plan.SCENES:
		for page: Dictionary in Act2Plan.SCENES[id].pages:
			if not StoryArt.has(String(page.bg)) or not ResourceLoader.exists(String(StoryArt.BACKS[page.bg][0])):
				no_bg.append("%s: %s" % [id, page.bg])
			var seen: Array = [String(page.right)]
			for one: Variant in (page.left if page.left is Array else [page.left]):  # 왼쪽은 조건 목록일 수 있음: [[사람, 조건], …]
				seen.append(String((one as Array)[0]) if one is Array else String(one))
			for row: Array in page.lines:
				seen.append(String(row[0]) + ("/" + String(row[2]) if row.size() > 2 and String(row[2]) != "" else ""))
			for slot: String in seen:
				if slot != "" and not _has_face(slot):
					no_face["%s: %s" % [id, slot]] = true
	_check(no_bg.is_empty(), "장면마다 배경 그림이 있음 %s" % ", ".join(no_bg))
	_check(no_face.is_empty(), "선 사람 · 말하는 사람마다 초상이 있음 %s" % str(no_face.keys()))


func _test_props() -> void:
	print("[장치의 소품]")
	for id: String in ["a2_bell_frame", "a2_bell", "a2_white_lamp", "a2_scent", "a2_pillar", "a2_mirror", "a2_mirror_big", "lantern", "a2_lamp_west", "a2_lamp_south", "a2_lamp_north", "a2_good_steel", "a2_good_soul_ash"]:
		_check(DarkHud.tex("props/" + id) != null, "%s 그림" % id)


func _test_bodies() -> void:
	print("[2막 사람의 그림 · 요새 무대]")
	for id: String in ["h_grey", "h_rowan", "h_hargan"]:
		_check(PixelArt.hunter({"named": id}) != null and ResourceLoader.exists("res://assets/pixel/characters/walk/%s.png" % id), "%s: 영지를 걷는 그림" % id)
		_check(RunState.MATE_LOOKS[id] == id and DarkHud.tex("foe/" + id) != null, "%s: 전투 그림" % id)
	_check(DarkHud.tex("foe/isolde") != null, "이졸데의 전투 그림")
	for id: String in ["fort_gate", "fort_mirror", "fort_lamp"]:
		_check(DarkHud.tex("bg/%s_night" % id) != null and DarkHud.tex("bg/%s_lit" % id) != null, "%s 배경 두 장" % id)
	_check(FrontierCards.read_cost("강철 8 · 금화 70 · 빛바랜 경전 4") == {"steel": 8, "gold": 70, "faded_scripture": 4}, "값을 그림으로 읽음")


func _test_names() -> void:
	print("[전투 이름 줄이기]")
	var long: String = "13일 밤 · 유적 해골 2, 은도끼 수도사, 마을 사제, 망령 수도원장 오도"
	_check(DarkHud.fit_names("13일 밤 · 들개 2", 206.0) == "13일 밤 · 들개 2", "칸에 들면 그대로")
	var short: String = DarkHud.fit_names(long, 206.0, "망령 수도원장 오도")
	_check(DarkHud.text_width(short) <= 206.0, "길면 칸에 맞게 줄임 (%s)" % short)
	_check(short.begins_with("13일 밤 · 망령 수도원장 오도") and short.contains("외 "), "강한 적의 이름은 남음")
	_check(short.ends_with("외 4") or short.contains(", "), "줄인 수를 셈")


func _test_step_in() -> void:
	print("[말하는 사람이 앞으로]")
	var script := StoryScript.new()
	script.id = "act2_test"
	script.pages = [{"bg": "ward", "left": "evern/evern_bed", "right": "mirabel", "lines": [
		{"who": "", "kind": "narr", "text": "병동."}, {"who": "h_elin", "left": "h_elin", "kind": "say", "text": "제 환자예요."}, {"who": "evern", "left": "evern", "kind": "say", "text": "안녕하세요."}]}]
	var scene := StoryScene.new()
	scene.setup(script)
	root.add_child(scene)
	for i in 3:
		await process_frame
	_check(scene._left == "evern/evern_bed", "처음에는 병동 옷의 에버른")
	scene._next()
	_check(scene._left == "h_elin" and scene._right == "mirabel", "엘린이 말하면 왼쪽에 나섬")
	scene._next()
	_check(scene._left == "evern/evern_bed", "에버른이 다시 나서도 병동 옷 그대로")
	scene.free()
