extends SceneTree
## 영지 화면 찍기 (창을 띄워 그림): --script shot.gd -- <출력.png>
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	change_scene_to_file(gs.run_scene())
	for i in 20:
		await process_frame
	var scene: Control = current_scene
	for i in 6:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.pressed = true
		root.push_input(e)
		await process_frame
		e = e.duplicate()
		e.pressed = false
		root.push_input(e)
		for k in 5:
			await process_frame
	if "_cutscene" in scene and is_instance_valid(scene._cutscene):
		scene._cutscene.queue_free()
	scene._minute = 720.0
	scene._sky_minute = -1.0
	for n in ["_talk", "_report_box"]:
		if n in scene and is_instance_valid(scene.get(n)) and scene.get(n) is CanvasItem:
			scene.get(n).visible = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 1:  # 둘째 값 "x,y" = 그 칸을 가운데로
		var xy: PackedStringArray = args[1].split(",")
		scene._grid.focus_cell(Vector2(float(xy[0]), float(xy[1])))
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
