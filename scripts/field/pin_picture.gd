class_name PinPicture
extends Control
## 밤 핀 창의 장면 그림: 그 땅의 밤 배경 위에 있는 도트를 늘어놓음. 로직 없음. 선택지 카드의 그림도 여기서

const WIDE := Vector2(576, 176)
const SMALL := Vector2(300, 112)
## 땅 → 배경 그림과 잘라 쓸 왼쪽 위
const LANDS: Dictionary = {"west": ["wood_night", Vector2(144, 88)], "north": ["snow_night", Vector2(120, 130)], "south": ["cloister_night", Vector2(130, 92)], "east": ["post_night", Vector2(60, 92)]}
## 장면 → [그림, 가로 0~1, 발 세로 0~1, 배율, 뒤집기, 누움]. 미라벨은 늘 왼쪽
const SCENES: Dictionary = {
	"gather_west": [["td/objects/tree", 0.9, 0.72, 2.0], ["village/mushroom", 0.52, 0.8, 2.0], ["icons/herb", 0.64, 0.9, 2.5], ["icons/herb", 0.76, 0.78, 2.5], ["village/whide", 0.42, 0.7, 2.0]],
	"gather_east": [["village/gsacks", 0.56, 0.84, 2.0], ["battle/props/a2_good_grain", 0.7, 0.9, 3.0], ["battle/props/a2_good_grain", 0.78, 0.8, 3.0], ["village/goods", 0.9, 0.78, 2.0]],
	"gather_south": [["village/grave", 0.5, 0.76, 2.5], ["cellar/rubble", 0.88, 0.9, 1.5], ["village/candle_stand", 0.6, 0.74, 2.0], ["battle/props/a2_good_faded_scripture", 0.7, 0.92, 2.5]],
	"gather_north": [["village/ore", 0.54, 0.88, 2.5], ["village/ore", 0.7, 0.78, 2.0], ["village/mine_cart", 0.86, 0.9, 2.5]],
	"treasure": [["cellar/rubble", 0.86, 0.86, 1.5], ["night_map/pins/chest", 0.58, 0.9, 4.0]],
	"twig": [["td/objects/ruin_pillar", 0.84, 0.86, 2.0], ["td/objects/ruin_rubble", 0.42, 0.72, 2.0], ["night_map/pins/chest", 0.6, 0.9, 3.0]],
	"box": [["village/goods", 0.8, 0.8, 2.0], ["night_map/pins/chest", 0.56, 0.9, 3.0]],
	"clue": [["td/objects/signpost", 0.8, 0.8, 2.0], ["icons/old_map_piece", 0.55, 0.92, 2.5]],
	"spring": [["td/objects/rock", 0.86, 0.72, 2.0], ["night_map/pins/spring", 0.62, 0.92, 4.0]],
	"altar": [["village/candle_stand", 0.42, 0.8, 2.0], ["cellar/altar1", 0.62, 0.94, 1.5], ["village/candle_stand", 0.82, 0.8, 2.0]],
	"peddler": [["village/map_seller", 0.62, 0.9, 1.75], ["village/people/gob_a", 0.44, 0.94, 2.5], ["characters/mule", 0.86, 0.94, 2.5, true]],
	"black_cart": [["cellar/cart", 0.64, 0.92, 2.0, true]],
	"rescue_wait": [["cellar/jail_front", 0.66, 0.9, 1.5]],
	"scout": [["td/objects/rock", 0.6, 0.9, 2.5], ["td/objects/rock", 0.8, 0.78, 2.0]],
	"convoy": [["cellar/baron_cart", 0.8, 0.84, 1.5], ["characters/prisoners/rags1", 0.44, 0.94, 3.0, true], ["characters/prisoners/rags3", 0.54, 0.92, 3.0, true], ["characters/prisoners/rags5", 0.64, 0.95, 3.0, true]],
	"breath": [["village/bonfire", 0.54, 0.94, 2.0], ["village/wlog", 0.7, 0.94, 2.0]],
	"traveler": [["village/bonfire", 0.56, 0.94, 2.0], ["village/wlog", 0.74, 0.96, 2.0], ["characters/residents/farmer", 0.74, 0.9, 3.0, true]],
	"traveler_jonas": [["village/bonfire", 0.56, 0.94, 2.0], ["village/wlog", 0.74, 0.96, 2.0], ["characters/jonas", 0.74, 0.9, 3.0, true]],
	"lost_person": [["td/objects/tree2", 0.92, 0.8, 2.0], ["characters/residents/elder", 0.52, 0.94, 3.0, true], ["characters/residents/girl", 0.64, 0.95, 3.0, true], ["characters/residents/boy", 0.75, 0.93, 3.0, true]],
	"church_patrol": [["enemies/silver_monk", 0.56, 0.92, 2.5, true], ["enemies/priest", 0.7, 0.94, 2.5, true], ["enemies/silver_monk", 0.84, 0.9, 2.5, true], ["cellar/torch", 0.63, 0.7, 2.0], ["cellar/torch", 0.77, 0.7, 2.0]],
	"wolf_carcass": [["td/objects/tree", 0.9, 0.76, 2.0], ["enemies/wolf", 0.6, 0.92, 3.5, false, true]],
	"abandoned_wagon": [["cellar/baron_cart", 0.64, 0.92, 1.75], ["cellar/bundle", 0.42, 0.95, 1.5]],
	"wounded_bandit": [["td/objects/rock", 0.76, 0.84, 2.0], ["enemies/bandit", 0.58, 0.94, 3.0, true]],
	"grave_robber": [["village/grave", 0.5, 0.78, 2.5], ["enemies/bandit", 0.64, 0.94, 2.75, true], ["village/grave", 0.8, 0.8, 2.5], ["battle/props/lantern", 0.74, 0.94, 2.0]],
	"hunter_trap": [["night_map/pins/trap", 0.5, 0.92, 3.0], ["night_map/pins/trap", 0.72, 0.84, 3.0], ["td/objects/tree", 0.92, 0.78, 2.0]],
	"sq_n_trapped_wolf": [["night_map/pins/trap", 0.6, 0.97, 3.0], ["village/people/were_a", 0.6, 0.93, 2.5, true]],
	"sq_n_relic": [["characters/residents/elder", 0.56, 0.94, 3.0, true], ["night_map/pins/chest_open", 0.7, 0.94, 2.5]],
	"sq_n_miner": [["village/people/dwarf_a", 0.58, 0.94, 2.5, true], ["village/mine_cart", 0.78, 0.9, 2.5]],
	"sq_n_serfs": [["characters/prisoners/rags1", 0.46, 0.94, 3.0], ["characters/prisoners/rags2", 0.55, 0.92, 3.0], ["characters/residents/girl", 0.64, 0.95, 3.0, true], ["enemies/bandit", 0.8, 0.94, 2.75, true]],
	"sq_n_outrider": [["cellar/varg_horse_cart", 0.64, 0.92, 2.0, true]],
	"people": [["characters/residents/farmer", 0.56, 0.94, 3.0, true], ["characters/residents/herbwife", 0.67, 0.92, 3.0, true]],
	"": [["td/objects/signpost", 0.68, 0.88, 2.0]],
}

var scene: String = ""
var land: String = "west"


func _init(p_scene: String, p_land: String, wide: bool) -> void:
	name = "PinPicture"
	scene = p_scene
	land = p_land if LANDS.has(p_land) else "west"
	custom_minimum_size = WIDE if wide else SMALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = true


## 이 핀의 장면 이름
static func scene_of(pin: Dictionary, realm: String) -> String:
	var event: String = String(pin.get("event", ""))
	if event != "" and SCENES.has(event):
		return event
	var kind: String = String(pin.get("kind", ""))
	match kind:
		"gather":
			return "gather_" + (realm if LANDS.has(realm) else "west")
		"twig_small", "twig_good", "twig_great":
			return "twig"
		"trap_box":
			return "box"
		"clue", "side":
			return "clue"
		"village_task", "abduct":
			return "people"
	return kind if SCENES.has(kind) else ("people" if pin.has("village_after") or pin.has("road_after") or pin.has("land_after") else "")


static func art(path: String) -> Texture2D:
	return PixelArt.texture(path.get_base_dir(), path.get_file())


func _draw() -> void:
	backdrop(self, land, size)
	var k: float = size.y / WIDE.y
	for it: Array in SCENES.get(scene, SCENES[""]):
		sprite(self, art(String(it[0])), Vector2(size.x * float(it[1]), size.y * float(it[2])), float(it[3]) * k, it.size() > 4 and bool(it[4]), it.size() > 5 and bool(it[5]))
	lord(self, Vector2(size.x * 0.2, size.y * 0.95), 3.0 * k)
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a4468"), false, 2.0)


static func backdrop(c: CanvasItem, land_id: String, box: Vector2) -> void:
	var row: Array = LANDS[land_id]
	var tex: Texture2D = PixelArt.texture("battle/bg", String(row[0]))
	if tex == null:
		c.draw_rect(Rect2(Vector2.ZERO, box), Color("1c1a3a"))
		return
	c.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, box), Rect2(row[1], box / 2.0))
	c.draw_rect(Rect2(Vector2.ZERO, box), Color(0.55, 0.5, 0.85, 0.10))  # 사람 · 물건이 떠 보이게 살짝 달빛


static func sprite(c: CanvasItem, tex: Texture2D, foot: Vector2, k: float, flip: bool = false, lying: bool = false) -> void:
	if tex == null:
		return
	var s: Vector2 = Vector2(tex.get_size()) * k
	c.draw_set_transform(Vector2(foot.x, foot.y - 1.0), 0.0, Vector2(1.0, 0.28))  # 발밑 그림자
	c.draw_circle(Vector2.ZERO, s.x * 0.42, Color(0, 0, 0, 0.35))
	c.draw_set_transform(foot.round(), 0.0, Vector2(-1.0 if flip else 1.0, -1.0 if lying else 1.0))
	c.draw_texture_rect(tex, Rect2(Vector2(-s.x / 2.0, 0.0 if lying else -s.y).round(), s), false)
	c.draw_set_transform(Vector2.ZERO)


static func lord(c: CanvasItem, foot: Vector2, k: float) -> void:
	sprite(c, PixelArt.character("lord"), foot, k)


# ── 선택지 카드의 그림 ─────────────────────────────────

const CARD_ART: Dictionary = {"open": "night_map/pins/chest", "inspect_box": "night_map/pins/chest", "spring": "night_map/pins/spring", "altar": "icons/thick_blood", "buy": "icons/potion_small",
	"plan": "icons/orders", "scout": "icons/bat_whistle", "free": "night_map/pins/knot", "drink": "icons/blood", "cart": "icons/lunchbox", "search": "icons/old_map_piece", "side_search": "icons/old_map_piece",
	"breath": "village/bonfire", "pass": "night_map/icons/glyph_moon", "leave": "night_map/icons/glyph_moon", "miner_give": "icons/servants", "miner_keep": "icons/gold"}


const ITEM_ART: Dictionary = {"ledger_scrap": "icons/orders", "rune_stone": "icons/dwarf_ingot"}


## 선택지 하나의 그림. 글 사건은 그 선택이 하는 일에서 고름
static func card_art(option: String, fx: Dictionary = {}, label: String = "") -> Texture2D:
	var verb: String = option.get_slice(":", 0)
	if verb == "gather":
		var item: String = option.get_slice(":", 1)
		if ITEM_ART.has(item):
			return art(String(ITEM_ART[item]))
		var own: Texture2D = PixelArt.texture("battle/props", "a2_good_" + item)
		return own if own != null else BuildingPanel.res_icon(item)
	if verb == "choice":
		var file: String = "night_map/icons/glyph_moon" if label.contains("간다") else ("icons/fog_incense" if label.begins_with("숨") else "night_map/icons/glyph_people")
		if fx.has("battle"):
			file = "night_map/icons/glyph_battle"
		elif fx.has("captive"):
			file = "night_map/pins/knot"
		elif fx.has("residents"):
			file = "icons/servants"
		elif fx.has("gold"):
			file = "icons/gold"
		elif fx.has("blood"):
			file = "icons/blood"
		elif fx.has("jonas"):
			file = "icons/wood"
		elif fx.has("side") and String(fx.side).ends_with(":start"):
			file = "night_map/icons/glyph_side"
		return art(file)
	return art(String(CARD_ART.get(verb, "night_map/icons/glyph_side")))


static var _big: Dictionary = {}


## 도트를 안 뭉개고 정수배로 키운 그림 (단추 그림은 커지지 않으므로)
static func big(tex: Texture2D, tall: int = 48) -> Texture2D:
	if tex == null:
		return null
	if not _big.has(tex):
		var image: Image = tex.get_image()
		if image.is_compressed():
			image.decompress()
		var k: int = maxi(floori(float(tall) / maxi(image.get_height(), image.get_width() / 2)), 1)
		image.resize(image.get_width() * k, image.get_height() * k, Image.INTERPOLATE_NEAREST)
		_big[tex] = ImageTexture.create_from_image(image)
	return _big[tex]
