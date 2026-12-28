class_name PortraitArt
extends RefCounted
## 동료 카드 얼굴 (C-112): 24×24 도트, 얼굴에서 어깨까지. 그림 파일 없이 조합으로 그림
## (머리색 · 피부 · 옷 색 · 소품). 이름 있는 동료는 정해진 조합, 무작위 ★1~3은 id로 섞음 (같은 id = 늘 같은 얼굴).

const SIZE: int = 24
const SKINS: Array[Color] = [Color("f1c7a0"), Color("d9a27a"), Color("b07850"), Color("8a5a3c"), Color("c9c4d6")]
const HAIRS: Array[Color] = [Color("2b1d14"), Color("6b3e1f"), Color("b5833d"), Color("d8c27a"), Color("8a8a8a"), Color("7a2a1a"), Color("e8e4dc")]
const CLOTHES: Array[Color] = [Color("5a3d2b"), Color("3d5a3a"), Color("3a4a6b"), Color("6b3a3a"), Color("55506a"), Color("7a6a40"), Color("d8d2c4"), Color("2a2530")]
const EYE: Color = Color("1a1214")
## 소품: "" 없음 · helmet 투구 · hood 두건 · hat 챙 모자 · chef_hat 요리사 모자 · beard 수염 · wolf_ears 늑대 귀 · long 긴 머리 · glasses 안경
## 이름 있는 동료 · 모험가 · 명인: id → [피부, 머리, 옷, 소품, (옷 소품 색)]
const NAMED: Dictionary = {
	"blacksmith": [1, 1, 0, "beard"], "hunter": [0, 2, 1, "hood"], "tax_officer": [0, 0, 2, "hat"],
	"cook": [1, 5, 3, "chef_hat"], "wolf_child": [2, 4, 0, "wolf_ears"], "alchemist": [0, 4, 4, "glasses"],
	"priest": [0, 3, 6, "hood"], "guard_captain": [1, 0, 2, "helmet"], "mage": [4, 6, 4, "long"],
	"h_odo": [2, 0, 5, "hat"], "h_grey": [2, 4, 4, "wolf_ears"],
	"h_hargan": [3, 0, 3, "helmet"], "h_nia": [1, 5, 1, "hat"], "h_elo": [0, 3, 2, ""],
	"h_rhea": [4, 0, 7, "hood"], "h_ironclaw": [3, 4, 0, "wolf_ears"], "h_cecil": [0, 6, 6, "glasses"],
	"m_smith": [1, 6, 0, "beard"], "m_canteen": [0, 4, 6, "chef_hat"], "m_bakery": [0, 3, 6, "chef_hat"],
	"m_military": [1, 4, 2, "helmet"], "m_hospital": [0, 6, 6, "hood"], "m_mana": [4, 6, 4, "hood"],
}
## 직업 · 맞는 건물에 어울리는 소품 (무작위 조합에서 고름)
const JOB_PROPS: Dictionary = {
	"warrior": ["helmet", "beard", ""], "archer": ["hood", "hat", "long"], "buffer": ["hat", "long", ""],
	"assassin": ["hood", "hood", ""], "beast": ["wolf_ears"], "healer": ["hood", "glasses", "long"],
}
const BUILDING_PROPS: Dictionary = {
	"smithy": ["beard", "beard", ""], "smelter": ["beard", ""], "mine": ["helmet", "beard"], "quarry": ["helmet", "beard"],
	"canteen": ["chef_hat"], "bakery": ["chef_hat"], "smokehouse": ["chef_hat", "beard"], "farm": ["hat", "hat", ""],
	"mill": ["hat", ""], "hunting_lodge": ["hood", "hat"], "lumber_yard": ["beard", "hood", ""], "hospital": ["glasses", "hood"],
	"herb_hut": ["hood", "long"], "tax_office": ["glasses", "hat"], "military": ["helmet"], "training_yard": ["helmet", ""],
	"fishing_hut": ["hat", "beard"], "mana_plant": ["hood", "long"], "school": ["glasses", "long"],
}

static var _cache: Dictionary = {}


## 감독 얼굴: 이름 있는 동료 / 명인 (master id) / 무작위 (id · 맞는 건물로)
static func supervisor(id: String, master: String, fit: String) -> Texture2D:
	var key: String = master if master != "" else id
	if NAMED.has(key):
		return _named(key)
	return _mixed(id, Array(BUILDING_PROPS.get(fit, ["", "beard", "hood", "hat", "long"])))


## 그린 초상 (C-232): 이름 있는 동료 다섯 (하겐 · 브란 · 세라 · 카스 · 엘린), 336×360 · 투명 배경. 줄여 보이므로 LINEAR_WITH_MIPMAPS로 (is_drawn)
const DRAWN_PATH: String = "res://assets/portraits/companions/%s.png"


## 모험가 얼굴: 그린 초상 (named id) / 이름 있는 모험가 조합 / 무작위 (id · 직업으로)
static func hunter(id: String, named: String, job: String) -> Texture2D:
	if named != "" and ResourceLoader.exists(DRAWN_PATH % named):
		if not _cache.has("drawn:" + named):  # 쥐고 있어야 함: 그리는 함수 (상태창 무대)에서만 부르면 놓는 순간 그림이 지워져 흰 네모가 됨
			_cache["drawn:" + named] = load(DRAWN_PATH % named)
		return _cache["drawn:" + named]
	if NAMED.has(named):
		return _named(named)
	return _mixed(id, Array(JOB_PROPS.get(job, [""])))


## 그린 초상인가 (조합 얼굴 24×24보다 큼): 줄여 보이는 곳은 NEAREST 대신 LINEAR_WITH_MIPMAPS
static func is_drawn(tex: Texture2D) -> bool:
	return tex != null and tex.get_height() > SIZE * 2


## 그 그림에 맞는 필터 (그린 초상 = 부드럽게 줄임, 도트 = 또렷하게)
static func filter_for(tex: Texture2D) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if is_drawn(tex) else CanvasItem.TEXTURE_FILTER_NEAREST


static func _named(key: String) -> Texture2D:
	var p: Array = NAMED[key]
	return _make("named:" + key, SKINS[p[0]], HAIRS[p[1]], CLOTHES[p[2]], String(p[3]))


static func _mixed(id: String, props: Array) -> Texture2D:
	var h: int = absi(hash(id))
	return _make("mix:%s:%s" % [id, ",".join(props)], SKINS[h % 4], HAIRS[(h / 7) % HAIRS.size()], CLOTHES[(h / 61) % CLOTHES.size()],
		String(props[(h / 431) % props.size()]))


static func _make(key: String, skin: Color, hair: Color, cloth: Color, prop: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var img: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var shade: Color = skin.darkened(0.18)
	var cloth_dark: Color = cloth.darkened(0.3)
	# 어깨 · 옷
	_box(img, 4, 19, 16, 5, cloth)
	_box(img, 3, 20, 18, 4, cloth)
	_box(img, 9, 18, 6, 2, cloth_dark)  # 옷깃
	# 목 · 얼굴
	_box(img, 10, 16, 4, 3, shade)
	_box(img, 7, 7, 10, 10, skin)
	_box(img, 8, 16, 8, 1, skin)
	_px(img, 7, 7, Color(0, 0, 0, 0)); _px(img, 16, 7, Color(0, 0, 0, 0))
	_px(img, 7, 16, Color(0, 0, 0, 0)); _px(img, 16, 16, Color(0, 0, 0, 0))
	_box(img, 6, 11, 1, 2, shade); _box(img, 17, 11, 1, 2, shade)  # 귀
	# 눈 · 입
	_box(img, 9, 11, 2, 2, EYE); _box(img, 13, 11, 2, 2, EYE)
	_px(img, 9, 11, Color(1, 1, 1, 0.9)); _px(img, 13, 11, Color(1, 1, 1, 0.9))
	_box(img, 11, 14, 2, 1, shade.darkened(0.25))
	# 머리카락
	if prop != "helmet" and prop != "hood" and prop != "chef_hat":
		_box(img, 7, 4, 10, 3, hair)
		_box(img, 6, 5, 12, 3, hair)
		_box(img, 6, 8, 1, 3, hair); _box(img, 17, 8, 1, 3, hair)
		_box(img, 8, 7, 3, 1, hair)
	match prop:
		"long":
			_box(img, 5, 6, 2, 13, hair); _box(img, 17, 6, 2, 13, hair)
		"beard":
			_box(img, 8, 13, 8, 4, hair); _box(img, 9, 17, 6, 1, hair)
			_box(img, 11, 14, 2, 1, hair.darkened(0.35))
		"wolf_ears":
			_box(img, 6, 2, 2, 3, hair); _px(img, 6, 1, hair); _box(img, 16, 2, 2, 3, hair); _px(img, 17, 1, hair)
			_px(img, 7, 3, Color("e0a0a0")); _px(img, 16, 3, Color("e0a0a0"))
		"helmet":
			var steel: Color = Color("9aa0a8")
			_box(img, 6, 3, 12, 5, steel); _box(img, 5, 6, 14, 2, steel.darkened(0.2))
			_box(img, 11, 8, 2, 3, steel.darkened(0.1))
			_box(img, 6, 8, 1, 4, steel.darkened(0.2)); _box(img, 17, 8, 1, 4, steel.darkened(0.2))
		"hood":
			var cape: Color = cloth.lightened(0.08)
			_box(img, 6, 3, 12, 4, cape); _box(img, 5, 5, 2, 14, cape); _box(img, 17, 5, 2, 14, cape)
			_box(img, 7, 7, 10, 1, cape.darkened(0.25))
		"hat":
			var felt: Color = cloth.darkened(0.2)
			_box(img, 8, 1, 8, 4, felt); _box(img, 3, 5, 18, 2, felt)
			_box(img, 8, 4, 8, 1, Color("b04030"))
		"chef_hat":
			var white: Color = Color("f2efe8")
			_box(img, 7, 0, 10, 5, white); _box(img, 6, 1, 12, 3, white); _box(img, 7, 5, 10, 2, white.darkened(0.1))
			_box(img, 6, 7, 1, 3, hair); _box(img, 17, 7, 1, 3, hair)
		"glasses":
			var rim: Color = Color("c8a040")
			_box(img, 8, 10, 4, 1, rim); _box(img, 12, 10, 4, 1, rim)
			_px(img, 8, 11, rim); _px(img, 11, 11, rim); _px(img, 12, 11, rim); _px(img, 15, 11, rim)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _box(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, SIZE, SIZE)), c)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		img.set_pixel(x, y, c)
