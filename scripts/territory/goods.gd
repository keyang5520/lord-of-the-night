class_name Goods
extends RefCounted
## 자원 · 재료 · 아이템의 이름표

const NAMES: Dictionary = {"blood": "피", "gold": "금화", "wood": "나무", "stone": "돌", "steel": "강철", "tool": "도구", "ore": "철광석", "food": "음식", "plank": "판자", "brick": "벽돌"}
## 영지 자원 6종 (resources.md 1장, 2026-12-04): 변수 이름 → 화면 이름
## 마법 재료 8 + 가공 2 (C-112 ②, 상한 있는 재고 자원 · 자원 바 「마법」 묶음)
const MAGIC_NAMES: Dictionary = {"beast_sinew": "짐승 힘줄", "ledger_scrap": "장부 쪽지", "faded_scripture": "빛바랜 경전", "ore_husk": "광물 껍질", "moon_herb": "월광초", "shadow_silk": "그림자 비단", "moon_fang": "달의 송곳니", "soul_ash": "영혼 재",
	"votive_wax": "봉헌 촛농", "mana_ore": "마석 원석", "rune_stone": "룬 돌", "alch_oil": "연금 기름", "mana_stone": "마석", "arcane_ink": "마법 잉크", "realm_mark": "경계의 표식"}


## 이름 (자원·아이템): "나무", "가죽"
static func title(key: String) -> String:
	if NAMES.has(key):
		return NAMES[key]
	const INGREDIENT_NAMES: Dictionary = {"grain": "곡식", "fish": "생선", "meat": "고기", "fruit": "과일", "flour": "밀가루", "smoked": "훈제 고기", "bread": "빵"}
	if INGREDIENT_NAMES.has(key):
		return INGREDIENT_NAMES[key]
	if MAGIC_NAMES.has(key):
		return MAGIC_NAMES[key]
	var path: String = "res://data/items/%s.tres" % key
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key
