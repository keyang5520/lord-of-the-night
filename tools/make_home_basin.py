"""본 분지 지도 만들기 (territory.md 1장, day-play.md 3장 기둥 ②) → data/territory/home_basin.tres

실행: python tools/make_home_basin.py   (프로젝트 폴더에서)
칸 글자: . 빈 땅  F 숲  R 바위  C 성(4×4)  H 약초밭  M 버섯 동굴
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
# 약초밭 4칸 (동쪽 숲 가장자리), 버섯 동굴 1칸 (북서쪽 바위 틈)
for x, y in [(15, 3), (16, 3), (15, 4), (16, 4)]:
    g[y][x] = 'H'
g[2][1] = 'M'
rows = [''.join(r) for r in g]
lines = ['[gd_resource type="Resource" script_class="TerritoryMapData" format=3]', '',
         '[ext_resource type="Script" path="res://scripts/territory/territory_map_data.gd" id="1_s"]', '',
         '[resource]', 'script = ExtResource("1_s")', 'id = "home_basin"', 'display_name = "본 분지"',
         'rows = PackedStringArray(%s)' % ', '.join('"%s"' % r for r in rows)]
out = os.path.join(ROOT, 'data', 'territory', 'home_basin.tres')
with open(out, 'w', encoding='utf-8', newline='\n') as f:
    f.write('\n'.join(lines) + '\n')
print('\n'.join(rows))
