# C-334 비용 인상: docs/data/buildings.csv · research.csv · territory_rules.gd · territory_logic.gd · wage_ledger.gd 를 고친다.
# 쓰는 법 (저장소 맨 위에서): python apply_costs.py   → 그다음 tools/csv_to_tres.gd
import csv, io, sys
B = {  # 건설비: 건물 → 바뀌는 칸
 "house": dict(wood=10, stone=6), "dormitory": dict(wood=14, stone=12), "big_house": dict(gold=100, plank=14, brick=16),
 "tax_office": dict(gold=20, plank=8, brick=12), "barracks_rest": dict(gold=30, plank=8, brick=9),
 "hunting_lodge": dict(gold=15, wood=16, stone=6), "fishing_hut": dict(gold=10, wood=10, stone=6),
 "mine": dict(gold=50, wood=15, stone=12, plank=10), "hospital": dict(gold=50, plank=15, brick=15),
 "plaza": dict(gold=40, brick=22), "stable": dict(gold=70, wood=15, stone=12, plank=9),
 "mill": dict(gold=20, plank=6, brick=8), "herb_hut": dict(gold=30, wood=9, stone=12),
 "bathhouse": dict(gold=40, plank=12, brick=16), "tavern": dict(gold=40, wood=15, stone=12),
 "smelter": dict(gold=50, plank=12, brick=16), "mana_grinder": dict(gold=50, stone=15, brick=9),
 "alchemy_lab": dict(gold=50, plank=9, brick=11), "bakery": dict(gold=30, plank=9, brick=8),
 "shop": dict(gold=30, wood=20, stone=22, plank=6), "training_yard": dict(gold=40, wood=20, stone=26, plank=6),
}
R = {  # 연구: 칸 → 새 재료 전부
 "ledger": "gold:10|wood:10|ledger_scrap:4", "millstone": "gold:10|stone:10|beast_sinew:5",
 "store_mid": "gold:10|wood:20|stone:20", "farming": "stone:6", "forage": "wood:12|stone:6",
 "fishing": "gold:10|wood:12|stone:8|beast_sinew:3", "mine_shaft": "gold:20|plank:8|beast_sinew:5|ledger_scrap:5|realm_mark:1",
 "care": "gold:20|plank:6|brick:6|herb:6|faded_scripture:5|realm_mark:1", "tavern": "gold:20|plank:8|ledger_scrap:6|beast_sinew:4",
 "trade": "gold:30|plank:8|ledger_scrap:10|realm_mark:1", "oven": "gold:20|brick:8|beast_sinew:8",
 "home_expand_1": "wood:10|stone:8", "home_improve_1": "gold:10|wood:12|stone:16", "mass_housing": "gold:15|wood:16|stone:20",
 "home_improve_2": "gold:30|plank:12|brick:10", "inn_1": "gold:30|plank:12|brick:10",
 "blood_jar": "gold:10|stone:20|brick:6", "blood_altar": "gold:20|brick:8|beast_sinew:5|ledger_scrap:5",
 "cellar_expand": "gold:40|wood:30|stone:40|brick:10",
 "store_big": "gold:50|plank:20|brick:20", "trapping": "gold:40|wood:20|stone:10|beast_sinew:8",
 "bellows": "gold:50|brick:10|ledger_scrap:7|beast_sinew:5", "temper": "gold:50|brick:10|beast_sinew:5|ledger_scrap:5",
 "checkup": "gold:50|plank:8|faded_scripture:10", "guestroom": "gold:50|plank:15|ledger_scrap:10", "sparring": "gold:50|plank:15|beast_sinew:8|ledger_scrap:5",
 "smelting": "gold:60|brick:15|ore_husk:12|rune_stone:2", "healing_prayer": "gold:60|plank:12|faded_scripture:13|soul_ash:3",
 "horses": "gold:60|plank:12|beast_sinew:13|moon_herb:3|moon_fang:1", "steel_forge": "gold:70|brick:15|ore_husk:13",
 "mana_cut": "gold:80|brick:15|ore_husk:13|mana_ore:5", "alchemy": "gold:80|brick:15|ledger_scrap:13|alch_oil:5",
 "moon_hunt": "gold:100|plank:15|beast_sinew:13|moon_herb:4|votive_wax:2", "rune_etch": "gold:80|rune_stone:3|soul_ash:2",
 "mana": "gold:120|steel:4|mana_ore:5|rune_stone:4|alch_oil:2",
 "masonry": "gold:50|stone:40|brick:15", "inn_2": "gold:50|plank:20|brick:18", "fine_home": "gold:80|plank:22|brick:25", "luxury": "gold:80|plank:15|brick:25",
 "blood_jar_2": "gold:50|stone:35|brick:20", "blood_altar_2": "gold:60|soul_ash:3|faded_scripture:6",
 "ash_furnace": "gold:40|ore_husk:5|brick:16", "ash_furnace_2": "gold:60|ore_husk:8|brick:24",
 "noble": "gold:120|plank:20|steel:4", "blood_jar_3": "gold:100|brick:30|steel:6", "blood_altar_3": "gold:120|moon_fang:2|votive_wax:3",
 "ash_furnace_3": "gold:100|steel:5|soul_ash:3", "deep_vein": "gold:100|ore_husk:8|steel:5", "bloodletter": "gold:100|faded_scripture:8|herb:10", "full_moon_hunt": "gold:120|beast_sinew:8|moon_herb:4",
}
H = {'woodwork': 4, 'kiln': 8, 'ledger': 8, 'millstone': 8, 'store_mid': 8, 'store_big': 16, 'mine_shaft': 12, 'care': 12, 'tavern': 12, 'trade': 12, 'oven': 12, 'farming': 2, 'forage': 8, 'fishing': 12, 'trapping': 16, 'bellows': 16, 'checkup': 16, 'guestroom': 16, 'sparring': 16, 'smelting': 20, 'healing_prayer': 20, 'horses': 20, 'mana_cut': 24, 'alchemy': 24, 'moon_hunt': 24, 'home_expand_1': 6, 'home_improve_1': 8, 'mass_housing': 8, 'home_improve_2': 12, 'inn_1': 12, 'masonry': 16, 'inn_2': 16, 'fine_home': 20, 'luxury': 20, 'noble': 32, 'blood_jar': 6, 'blood_altar': 8, 'blood_jar_2': 20, 'blood_altar_2': 20, 'ash_furnace': 20, 'ash_furnace_2': 24, 'blood_jar_3': 32, 'blood_altar_3': 32, 'ash_furnace_3': 32, 'temper': 20, 'steel_forge': 24, 'rune_etch': 28, 'cellar_expand': 12, 'deep_vein': 32, 'bloodletter': 32, 'full_moon_hunt': 32}  # 연구 시간 (시간)
def table(path, edit):
    raw = open(path, encoding="utf-8", newline="").read()
    nl = "\r\n" if "\r\n" in raw else "\n"
    rd = csv.DictReader(io.StringIO(raw)); rows = list(rd)
    left = edit(rows)
    if left: sys.exit("없는 id: %s" % left)
    out = io.StringIO(); w = csv.DictWriter(out, rd.fieldnames, lineterminator=nl); w.writeheader(); w.writerows(rows)
    open(path, "w", encoding="utf-8", newline="").write(out.getvalue())
def eb(rows):
    seen = set()
    for r in rows:
        if r["id"] in B:
            seen.add(r["id"])
            for k, v in B[r["id"]].items(): r["cost_" + k] = str(v)
    return set(B) - seen
def er(rows):
    seen = set()
    for r in rows:
        if r["id"] in R: seen.add(r["id"]); r["cost"] = R[r["id"]]
        if r["id"] in H: seen.add(r["id"]); r["hours"] = str(H[r["id"]])
    return (set(R) | set(H)) - seen
def swap(path, pairs):
    raw = open(path, encoding="utf-8", newline="").read(); crlf = "\r\n" in raw; s = raw.replace("\r\n", "\n")
    for a, b in pairs:
        if s.count(a) != 1: sys.exit("%s: 바꿀 곳이 %d개: %s" % (path, s.count(a), a[:60]))
        s = s.replace(a, b)
    open(path, "w", encoding="utf-8", newline="").write(s.replace("\n", "\r\n") if crlf else s)
table("docs/data/buildings.csv", eb); table("docs/data/research.csv", er)
swap("scripts/territory/territory_rules.gd", [
 ("## 업그레이드 비용 배율 (건설비 ×): 2레벨 1.5, 3레벨 2.5. 3레벨은 영지 2단계부터\n@export var upgrade_cost_mult: Array[float] = [1.5, 2.5]",
  "## 업그레이드 비용 배율 (건설비 ×): 2레벨 2, 3레벨 3.5 (C-334, 임시). 3레벨은 영지 2단계부터\n@export var upgrade_cost_mult: Array[float] = [2.0, 3.5]\n## 업그레이드마다 드는 금화 최소 (C-334, 임시): 2레벨 · 3레벨. 비용을 따로 정한 건물 (upgrade_costs)은 빼고\n@export var upgrade_gold_min: Array[int] = [20, 60]"),
 ('[{"plank": 8, "stone": 22, "gold": 50}, {"plank": 14, "brick": 19, "gold": 120}]', '[{"plank": 12, "stone": 32, "gold": 80}, {"plank": 22, "brick": 30, "gold": 180}]'),
 ('[{"wood": 2, "plank": 2}, {"plank": 2, "brick": 4}]', '[{"wood": 4, "plank": 4}, {"plank": 5, "brick": 8, "gold": 10}]'),
 ('[{"plank": 3, "brick": 4}, {"plank": 6, "brick": 8, "steel": 1, "gold": 30}]', '[{"plank": 6, "brick": 7, "gold": 15}, {"plank": 12, "brick": 15, "steel": 2, "gold": 50}]'),
 ('[{"plank": 5, "brick": 4}, {"plank": 8, "brick": 10, "steel": 2, "gold": 40}]', '[{"plank": 10, "brick": 8, "gold": 25}, {"plank": 16, "brick": 18, "steel": 3, "gold": 80}]'),
 ('[{"gold": 100, "plank": 12, "brick": 15, "steel": 4}, {"gold": 150, "plank": 15, "brick": 20, "steel": 6}]', '[{"gold": 150, "plank": 20, "brick": 24, "steel": 5}, {"gold": 250, "plank": 28, "brick": 35, "steel": 8}]'),
 ('[{"plank": 12, "brick": 16, "gold": 60}, {"plank": 20, "brick": 27, "gold": 120, "steel": 4}]', '[{"plank": 18, "brick": 24, "gold": 90}, {"plank": 30, "brick": 40, "gold": 180, "steel": 6}]'),
 ('[{"brick": 30, "gold": 40}, {"brick": 50, "gold": 100}]', '[{"brick": 40, "gold": 80}, {"brick": 70, "gold": 180}]'),
])
swap("scripts/territory/territory_logic.gd", [
 ("	var off: int = int(quest_board.discounts.get(String(b.id), 0))  # 의뢰 보상 「업그레이드 할인」 (C-114)\n	if off > 0:\n		for key: String in cost:\n			cost[key] = ceili(int(cost[key]) * (100 - off) / 100.0)\n	return cost",
  "	cost[\"gold\"] = maxi(int(cost.get(\"gold\", 0)), rules.upgrade_gold_min[level - 1])  # 업그레이드마다 금화 (C-334)\n	var off: int = int(quest_board.discounts.get(String(b.id), 0))  # 의뢰 보상 「업그레이드 할인」 (C-114)\n	if off > 0:\n		for key: String in cost:\n			cost[key] = ceili(int(cost[key]) * (100 - off) / 100.0)\n	return cost"),
])
swap("scripts/territory/wage_ledger.gd", [
 ("		return _terr().rules.wage_common if realm_pays(on_day if on_day >= 0 else _terr().day + 1) else 0", "		return star_wage(p) if realm_pays(on_day if on_day >= 0 else _terr().day + 1) else 0  # ★마다 (C-317 · C-334)"),
 ("	return r.wage_common if rule != \"cut\"", "	return star_wage(p) if rule != \"cut\""),
])
print("됨")
