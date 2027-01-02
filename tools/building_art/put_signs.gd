extends SceneTree
## 새 건물 그림에 지붕 명패를 박아 게임 폴더에 넣기: godot --headless --path . --script tools/building_art/put_signs.gd -- <그림 폴더> [넣을 폴더]
## <그림 폴더> = day_town/out.py가 만든 것 (buildings/ · lights/). 명패 자리 = signs.gd의 PLACES. 밤 불빛은 명패에 가린 창만큼 지움.

const SIGNS: GDScript = preload("signs.gd")
const PAINT: GDScript = preload("paint.gd")


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var to: String = args[1] if args.size() > 1 else ProjectSettings.globalize_path("res://assets/pixel/td")
	var signs: RefCounted = SIGNS.new(PAINT)
	var count: int = 0
	for dir: String in ["buildings", "lights"]:
		for file: String in DirAccess.get_files_at(args[0] + "/" + dir):
			if not file.ends_with(".png"):
				continue
			var img: Image = Image.load_from_file("%s/%s/%s" % [args[0], dir, file])
			img.convert(Image.FORMAT_RGBA8)
			var id: String = file.trim_suffix(".png")
			var spot: Rect2i = SIGNS.spot(id)
			if spot.has_area():
				if dir == "lights":
					img.fill_rect(spot, Color.TRANSPARENT)
				else:
					var plaque: Image = signs.call("plaque", id)
					plaque.convert(Image.FORMAT_RGBA8)
					img.blend_rect(plaque, Rect2i(0, 0, 24, 24), spot.position)
					count += 1
			img.save_png("%s/%s/%s" % [to, dir, file])
	print("명패 %d장" % count)
	quit()
