# 밤 지도 한 장 (C-053 ①): 검은 숲(1지대) · 들판/유적(2지대) · 광산/드워프 국경(3지대)을 이어 붙인 data/field/maps/frontier.tres 를 만든다.
# 실행: python tools/make_frontier.py  (Godot 없이. 다시 돌리면 덮어씀)
# 좌표는 지도 안 0~1. 성은 아래 가운데, 위로 갈수록 먼 지대. tier = 지대 (적 레벨 · 열리는 날)

ZONES = [
    # 1지대 (적 레벨 1~4)
    ("forest_road", "숲길", 1, "wolf;wolf|wolf;wolf|wolf"),
    ("bandit_camp", "도적 야영지", 2, "bandit|bandit_archer;bandit|bandit"),
    ("chapel", "무너진 예배당", 3, "bandit|priest"),
    ("graveyard", "묘지 야영지", 4, "silver_monk|priest;silver_monk"),
    ("wolf_den", "늑대 굴", 4, "wolf|wolf;wolf|wolf|wolf;wolf|sigil_wolf"),
    ("watch_ruin", "버려진 망루", 3, "wolf|wolf;wolf|wolf|wolf"),
    # 2지대 (5~8)
    ("plains", "들판", 5, "wolf|wolf|wolf;bandit_raider|bandit_archer|bandit"),
    ("ruins", "마을 유적", 6, "ruin_skeleton|ruin_skeleton;ruin_skeleton|ruin_golem;bandit|priest|bandit"),
    ("crypt", "지하 묘소", 7, "ruin_skeleton|ruin_skeleton|ruin_skeleton;ruin_golem|ruin_skeleton"),
    ("bandit_fort", "도적 초소", 7, "bandit_raider|powder_bandit|bandit;bandit|bandit_archer|powder_bandit"),
    ("wild_edge", "늑대인간 숲 가장자리", 8, "were_scout|wolf;were_scout|wolf|wolf"),
    # 3지대 (9~12)
    ("mine", "광산", 9, "dwarf_shield|dwarf_gunner;turret|dwarf_shield"),
    ("dwarf_border", "드워프 국경", 10, "dwarf_shield|dwarf_gunner;dwarf_shield|dwarf_shield|dwarf_gunner"),
    ("dwarf_keep", "국경 요새", 12, "dwarf_shield|dwarf_shield|dwarf_gunner|turret"),
]

# (id, name, x, y, zone, pins, unlock_day, role, tier)
SITES = [
    # 1지대 = 옛 검은 숲 (자리 · 길 그대로, 아래 띠로 옮김)
    ("castle", "성 · 입구", 0.50, 0.97, "forest_road", "", 0, "castle", 1),
    ("path_a", "숲길 A", 0.36, 0.89, "forest_road", "beast|gather|traveler|event", 1, "", 1),
    ("path_b", "숲길 B", 0.62, 0.89, "forest_road", "beast|gather|traveler|event", 1, "", 1),
    ("herb_grove", "약초 숲", 0.84, 0.86, "forest_road", "gather|treasure|spring", 1, "", 1),
    ("crossroads", "갈림길", 0.42, 0.81, "forest_road", "traveler|event|lost", 1, "", 1),
    ("field_road", "들판 가는 길", 0.88, 0.77, "forest_road", "traveler|event|peddler", 1, "", 1),
    ("bandit_camp", "도적 야영지", 0.64, 0.76, "bandit_camp", "bandit", 2, "", 1),
    ("chapel", "무너진 예배당", 0.14, 0.77, "chapel", "ruin|treasure", 3, "", 1),
    ("graveyard", "묘지 야영지", 0.34, 0.71, "graveyard", "church|event|grave", 4, "", 1),
    ("wolf_den", "늑대 굴", 0.66, 0.65, "wolf_den", "beast|boss", 4, "", 1),
    ("bat_tower", "버려진 망루", 0.14, 0.64, "watch_ruin", "", 4, "outpost", 1),
    # 2지대: 들판 · 마을 유적 (9일부터)
    ("plains_gate", "들판 어귀", 0.84, 0.57, "plains", "beast|caravan|traveler", 9, "", 2),
    ("windmill", "부서진 풍차", 0.62, 0.52, "plains", "gather|event|wolfpack", 9, "", 2),
    ("old_village", "마을 유적", 0.40, 0.53, "ruins", "ruin|treasure|convoy", 9, "", 2),
    ("moon_altar", "달빛 제단", 0.22, 0.52, "plains", "altar|event", 9, "", 2),
    ("crypt", "지하 묘소", 0.12, 0.43, "crypt", "ruin|grave", 10, "", 2),
    ("blood_spring", "피의 샘", 0.50, 0.44, "plains", "spring|event", 9, "", 2),
    ("bandit_fort", "도적 초소", 0.74, 0.43, "bandit_fort", "", 10, "outpost", 2),
    ("wild_edge", "늑대인간 숲 가장자리", 0.94, 0.44, "wild_edge", "beast|trap", 11, "", 2),
    ("plains_cross", "들판 갈림길", 0.34, 0.38, "plains", "traveler|event|wanted", 10, "", 2),
    # 3지대: 광산 · 드워프 국경 (16일부터)
    ("mine_gate", "광산 입구", 0.22, 0.30, "mine", "gather|beast|wanted", 16, "", 3),
    ("deep_mine", "깊은 갱도", 0.10, 0.20, "mine", "ruin|treasure", 16, "", 3),
    ("dwarf_barracks", "드워프 초병 막사", 0.42, 0.28, "dwarf_border", "", 16, "outpost", 3),
    ("scout_ridge", "국경 능선", 0.58, 0.31, "dwarf_border", "scout", 16, "", 3),
    ("dwarf_depot", "보급 창고", 0.72, 0.24, "dwarf_border", "depot", 16, "", 3),
    ("dwarf_village", "드워프 마을", 0.88, 0.17, "dwarf_border", "abduct", 17, "", 3),
    ("dwarf_workshop", "드워프 공방", 0.56, 0.15, "dwarf_border", "workshop", 18, "", 3),
    ("border_post", "드워프 국경 초소", 0.34, 0.12, "dwarf_keep", "", 18, "outpost", 3),
    ("border_keep", "국경 사령관 요새", 0.50, 0.04, "dwarf_keep", "boss", 19, "", 3),
]

# (a, b, minutes, extra)  extra: "bat" 박쥐 지름길 · "volk" 볼크 길 뚫기
ROADS = [
    # 1지대 (옛 검은 숲 그대로) — 성에서 세 갈래 줄기 (서: 예배당 · 가운데: 갈림길 · 동: 숲길 B)
    ("castle", "path_a", 30, ""), ("castle", "path_b", 30, ""), ("path_a", "path_b", 30, ""),
    ("path_a", "crossroads", 30, ""), ("path_b", "herb_grove", 30, ""), ("path_b", "wolf_den", 60, "volk"),
    ("crossroads", "bandit_camp", 60, ""), ("crossroads", "chapel", 90, ""), ("crossroads", "field_road", 60, ""),
    ("bandit_camp", "graveyard", 60, ""), ("chapel", "graveyard", 60, ""), ("chapel", "bat_tower", 120, ""),
    ("graveyard", "wolf_den", 90, ""), ("wolf_den", "bat_tower", 60, ""),
    ("castle", "chapel", 120, "bat"), ("herb_grove", "wolf_den", 90, "bat"),
    # 1 → 2지대: 동쪽 줄기(들판 가는 길) · 서쪽 줄기(버려진 망루)
    ("field_road", "plains_gate", 60, ""), ("bat_tower", "moon_altar", 60, ""), ("wolf_den", "windmill", 60, ""),
    # 2지대
    ("plains_gate", "windmill", 60, ""), ("plains_gate", "wild_edge", 60, ""), ("plains_gate", "bandit_fort", 60, ""),
    ("windmill", "blood_spring", 60, ""), ("windmill", "old_village", 60, ""), ("old_village", "moon_altar", 60, ""),
    ("old_village", "blood_spring", 30, ""), ("moon_altar", "crypt", 60, ""), ("blood_spring", "plains_cross", 60, ""),
    ("crypt", "plains_cross", 60, ""), ("bandit_fort", "blood_spring", 60, ""), ("wild_edge", "bandit_fort", 60, ""),
    ("bandit_fort", "windmill", 30, "bat"),
    # 2 → 3지대: 서쪽(광산) · 가운데(막사) 줄기
    ("plains_cross", "mine_gate", 60, ""), ("plains_cross", "dwarf_barracks", 60, ""), ("bandit_fort", "scout_ridge", 90, ""),
    # 3지대
    ("mine_gate", "deep_mine", 60, ""), ("mine_gate", "dwarf_barracks", 60, ""), ("dwarf_barracks", "scout_ridge", 30, ""),
    ("scout_ridge", "dwarf_depot", 60, ""), ("dwarf_depot", "dwarf_village", 60, ""), ("scout_ridge", "dwarf_workshop", 60, ""),
    ("dwarf_barracks", "border_post", 60, ""), ("dwarf_workshop", "border_post", 60, ""), ("dwarf_workshop", "border_keep", 60, ""),
    ("border_post", "border_keep", 60, ""), ("deep_mine", "border_post", 90, "volk"),
    ("dwarf_village", "dwarf_workshop", 60, "bat"),
]

# 보름 보스 (C-058 RunPlan.boss_groups가 덮어씀). 첫 줄이 기본
BOSSES = [("wolf_den", "wolf|ash_fang|wolf", 4)]

# 초소 4종 (C-053): 자리 → {kind, guard: 지키는 무리, level, rage: 분노, reward}
OUTPOSTS = {
    "bat_tower": ("watchtower", "wolf|wolf|wolf", 3, 0, "gold:20"),
    "bandit_fort": ("bandit_post", "bandit_raider|bandit_archer|powder_bandit", 7, 0, "gold:60"),
    "dwarf_barracks": ("dwarf_barracks", "dwarf_shield|dwarf_gunner", 10, 10, "steel:15"),
    "border_post": ("dwarf_post", "dwarf_shield|dwarf_shield|dwarf_gunner|turret", 12, 30, "blueprint:1"),
}

TUTORIAL = """tutorial = {
1: [{
"battles": ["wolf"],
"kind": "beast",
"lessons": [1],
"level": 1,
"site": "path_a"
}, {
"battles": ["wolf|wolf"],
"kind": "beast",
"lessons": [2],
"level": 1,
"site": "path_b"
}],
2: [{
"battles": ["bandit|wolf", "bandit|bandit_archer"],
"kind": "bandit",
"lessons": [3, 4],
"level": 1,
"site": "bandit_camp"
}, {
"kind": "gather",
"site": "herb_grove"
}, {
"event": "lost_person",
"kind": "event",
"site": "path_a"
}],
3: [{
"battles": ["bandit|priest|bandit_accountant", "wolf|wolf|bandit|priest"],
"enemy_first": [false, true],
"kind": "ruin",
"lessons": [5, 6],
"level": 1,
"site": "chapel"
}, {
"kind": "traveler",
"site": "path_b"
}, {
"fog": true,
"kind": "treasure",
"site": "herb_grove"
}]
}"""


def q(s):
    return '"' + s.replace('"', '\\"') + '"'


def main():
    out = ['[gd_resource type="Resource" script_class="NightMapData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/field/night_map_data.gd" id="1_s"]', "", "[resource]",
           'script = ExtResource("1_s")', 'id = "frontier"', 'display_name = "밤의 땅"']
    zs = []
    for zid, name, lv, enc in ZONES:
        zs.append('{\n"encounters": %s,\n"enemy_level": %d,\n"id": %s,\n"name": %s\n}' % (q(enc), lv, q(zid), q(name)))
    out.append("zones = Array[Dictionary]([" + ", ".join(zs) + "])")
    ss = []
    for sid, name, x, y, zone, pins, day, role, tier in SITES:
        extra = ""
        if sid in OUTPOSTS:
            kind, guard, lv, rage, reward = OUTPOSTS[sid]
            extra = ',\n"outpost": {"kind": %s, "guard": %s, "level": %d, "rage": %d, "reward": %s}' % (q(kind), q(guard), lv, rage, q(reward))
        ss.append('{\n"id": %s,\n"name": %s,\n"pins": %s,\n"pos": Vector2(%.2f, %.2f),\n"role": %s,\n"tier": %d,\n"unlock_day": %d,\n"zone": %s%s\n}'
                  % (q(sid), q(name), q(pins), x, y, q(role), tier, day, q(zone), extra))
    out.append("sites = Array[Dictionary]([" + ", ".join(ss) + "])")
    rs = []
    for a, b, m, extra in ROADS:
        e = ""
        if extra == "bat":
            e = ',\n"bat": true'
        elif extra == "volk":
            e = ',\n"block": "volk"'
        rs.append('{\n"a": %s,\n"b": %s%s,\n"minutes": %d\n}' % (q(a), q(b), e, m))
    out.append("roads = Array[Dictionary]([" + ", ".join(rs) + "])")
    bs = ['{\n"group": %s,\n"level": %d,\n"site": %s\n}' % (q(g), lv, q(s)) for s, g, lv in BOSSES]
    out.append("bosses = Array[Dictionary]([" + ", ".join(bs) + "])")
    out.append(TUTORIAL)
    ids = {s[0] for s in SITES}
    for a, b, *_ in ROADS:
        assert a in ids and b in ids, (a, b)
    with open("data/field/maps/frontier.tres", "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")
    print("frontier.tres: 자리 %d · 길 %d · 구역 %d" % (len(SITES), len(ROADS), len(ZONES)))


if __name__ == "__main__":
    main()
