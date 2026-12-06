"""본 분지 지도 만들기 (territory.md 1장, day-play.md 3장 기둥 ②) → data/territory/home_basin.tres

실행: python tools/make_home_basin.py   (프로젝트 폴더에서)
칸 글자: . 빈 땅  F 숲  R 바위  C 성(4×4)  H 약초밭  M 버섯 동굴 P 포탈(2×2)
폐허 (day-play.md 9-1): 칸 글자 대신 ruins 목록. 폐허 자리는 빈 땅으로 비워 둠 (수리하면 그 건물이 섬)
"""
import os
import random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
random.seed(7)
W = H = 20
g = [['.'] * W for _ in range(H)]
# 가장자리일수록 숲·바위가 많게 (약 30%)
for y in range(H):
    for x in range(W):
        edge = min(x, y, W - 1 - x, H - 1 - y)
        p = 0.55 if edge < 2 else (0.3 if edge < 4 else 0.12)
        if random.random() < p:
            g[y][x] = 'F' if random.random() < 0.7 else 'R'
for y in range(8, 12):
    for x in range(8, 12):
        g[y][x] = 'C'
for y in range(7, 13):      # 성 둘레 1칸은 비워 둠
    for x in range(7, 13):
        if g[y][x] != 'C':
            g[y][x] = '.'
# 포탈 2×2 (성 서쪽 옆, screens.md ⑱ 2026-12-04)
for x, y in [(6, 9), (7, 9), (6, 10), (7, 10)]:
    g[y][x] = 'P'
# 약초밭 4칸 (동쪽 숲 가장자리), 버섯 동굴 1칸 (북서쪽 바위 틈)
for x, y in [(15, 3), (16, 3), (15, 4), (16, 4)]:
    g[y][x] = 'H'
g[2][1] = 'M'
# 폐허: id, 이름, 수리하면 될 건물(크기), x, y, 수리 비용(buildings.md 2-3, 2026-12-04 나무·돌·철), 뒤지기 보상(뒤질 때마다 하나씩)
RUINS = [
    ('ruin_house_a', '무너진 주거지', 'house', (2, 2), 4, 9, {'wood': 4}, [{'gold': 10}]),
    ('ruin_house_b', '무너진 주거지', 'house', (2, 2), 13, 13, {'wood': 4}, [{'potion_small': 1}]),
    ('ruin_smithy', '옛 대장간', 'smithy', (3, 3), 11, 3, {'gold': 10, 'stone': 15, 'wood': 5}, [{'iron': 2, 'whetstone': 1}]),
    ('ruin_lodge', '무너진 사냥꾼 오두막', 'hunting_lodge', (2, 2), 3, 14, {'wood': 6}, [{'hide': 2, 'meat': 2}]),
    ('ruin_well', '말라붙은 우물', 'well', (1, 1), 10, 14, {'stone': 10}, [{'gold_ring': 1}]),
    ('ruin_gate', '무너진 성문', 'castle_gate', (2, 1), 9, 13, {'wood': 10, 'stone': 15}, [{'gold': 5}]),
    ('cellar', '성 지하 창고', '', (0, 0), -1, -1, {}, [{'blood_pouch': 1, 'gold': 30}, {'old_map_piece': 1}]),
]
for _id, _name, _b, (w, h), x0, y0, *_ in RUINS:
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            g[y][x] = '.'
rows = [''.join(r) for r in g]


def gd_dict(d):
    return '{' + ', '.join('"%s": %s' % (k, ('"%s"' % v) if isinstance(v, str) else v) for k, v in d.items()) + '}'


ruin_text = ', '.join(
    '{"id": "%s", "name": "%s", "building": "%s", "x": %d, "y": %d, "repair_cost": %s, "loot": [%s]}'
    % (rid, name, b, x, y, gd_dict(cost), ', '.join(gd_dict(l) for l in loot))
    for rid, name, b, _size, x, y, cost, loot in RUINS)
lines = ['[gd_resource type="Resource" script_class="TerritoryMapData" format=3]', '',
         '[ext_resource type="Script" path="res://scripts/territory/territory_map_data.gd" id="1_s"]', '',
         '[resource]', 'script = ExtResource("1_s")', 'id = "home_basin"', 'display_name = "본 분지"',
         'rows = PackedStringArray(%s)' % ', '.join('"%s"' % r for r in rows),
         'ruins = Array[Dictionary]([%s])' % ruin_text]
out = os.path.join(ROOT, 'data', 'territory', 'home_basin.tres')
with open(out, 'w', encoding='utf-8', newline='\n') as f:
    f.write('\n'.join(lines) + '\n')
print('\n'.join(rows))
