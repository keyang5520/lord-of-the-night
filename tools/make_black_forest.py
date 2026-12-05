"""검은 숲 지도 만들기 (field-map-01.md) → data/field/black_forest.tres

실행: python tools/make_black_forest.py   (프로젝트 폴더에서)
글자 지도를 사각형·길로 깔고, 구역·지점·보스를 붙여 FieldMapData 리소스로 쓴다.
만든 뒤 data/field/black_forest.tres를 손으로 고쳐도 된다 (다시 돌리면 덮어씀).

칸 글자: . 길·땅  " 수풀  T 나무  # 벽·건물  ~ 물  = 다리
"""
import os

W = H = 60
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
grid = [['T'] * W for _ in range(H)]


def fill(x0, y0, x1, y1, ch):
    for y in range(max(y0, 0), min(y1, H - 1) + 1):
        for x in range(max(x0, 0), min(x1, W - 1) + 1):
            grid[y][x] = ch


def path(points, width=1, ch='.'):
    """꺾이는 점들을 가로·세로로 이어 길을 깐다"""
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if x0 == x1:
            fill(x0 - width // 2, min(y0, y1), x0 + width // 2, max(y0, y1), ch)
        elif y0 == y1:
            fill(min(x0, x1), y0 - width // 2, max(x0, x1), y0 + width // 2, ch)
        else:
            path([(x0, y0), (x0, y1), (x1, y1)], width, ch)


# ── 지형 ────────────────────────────────────────────
# 성 (남쪽 가운데) 앞 공터
fill(26, 55, 34, 59, '#')
fill(27, 51, 33, 54, '.')
# 숲길: 성 → 북쪽 갈림길 (30, 30), 넓은 공터 몇 곳
path([(30, 51), (30, 30)], width=3)
fill(24, 40, 36, 44, '.')          # 숲길 공터 (늑대 순찰)
fill(25, 28, 35, 33, '.')          # 갈림길
# 동쪽: 도적 야영지
path([(35, 31), (40, 31)], width=3)
fill(38, 24, 50, 38, '.')
fill(41, 27, 47, 29, '#')          # 야영지 천막
fill(48, 33, 49, 34, '#')          # 망루
# 동쪽 끝: 들판 가는 길 (2단계에 열림)
path([(50, 31), (59, 31)], width=3)
# 서쪽: 묘지 야영지
path([(25, 31), (17, 31), (17, 34)], width=3)
fill(4, 30, 16, 40, '.')
for x in range(5, 16, 3):          # 무덤
    for y in (32, 35, 38):
        grid[y][x] = '#'
# 북서쪽: 무너진 예배당 (무너진 다리 = 강 + 박쥐 변신 지점)
path([(30, 28), (30, 26), (18, 26), (18, 22)], width=3)
fill(0, 21, 59, 21, '~')            # 숲을 가로지르는 개울
fill(29, 21, 31, 21, '=')
fill(5, 12, 17, 20, '.')
fill(8, 13, 14, 17, '#')            # 예배당 건물
fill(10, 18, 12, 18, '.')           # 예배당 입구
path([(18, 22), (18, 20), (16, 20)], width=1)
fill(17, 21, 19, 21, '~')           # 무너진 다리 (박쥐 변신으로 건넘, field-map-01.md 6장 3일)
# 서쪽 먼 길: 묘지 야영지에서 북쪽으로 올라가 옛 다리로 개울을 건넘 (걸어서도 예배당에 갈 수 있게, 박쥐 변신은 지름길)
path([(4, 30), (4, 22)], width=3)
path([(4, 20), (6, 20)], width=3)
fill(0, 21, 59, 21, '~')            # 길이 덮은 개울을 다시 긋고
fill(3, 21, 5, 21, '=')             # 옛 다리
fill(29, 21, 31, 21, '=')
# 북쪽: 늑대 굴 (수풀). 금 간 바위 지름길은 볼크 능력 (지금은 막힘)
path([(30, 20), (30, 15)], width=3)
fill(21, 2, 41, 14, '"')
fill(29, 5, 33, 8, '.')             # 굴 안쪽 공터 (보스 자리)
fill(29, 16, 31, 16, '#')           # 금 간 바위 (볼크 능력이 있어야 지나감 = 지름길)
# 북서쪽 끝: 박쥐 탑. 예배당 북쪽에서 올라가는 먼 길 (늑대 굴 3시간 루트)
path([(21, 8), (8, 8), (8, 5)], width=3)
path([(11, 12), (11, 9)], width=3)
fill(3, 1, 9, 6, '.')
fill(5, 2, 7, 3, '#')               # 탑
# 서쪽 끝: 마녀의 늪 (C-016). 예배당과 묘지 야영지 사이, 서쪽 먼 길(x 3~5)에서 나무 다리로 들어가는 늪 공터
fill(6, 24, 17, 27, '~')            # 늪물
fill(8, 24, 16, 27, '.')            # 공터
fill(6, 26, 7, 26, '=')             # 늪 나무 다리
fill(11, 24, 13, 25, '#')           # 마녀의 집 (문은 아래 (12, 26))
grid[27][9] = '~'
grid[24][16] = '~'

# ── 풀숲 (2026-12-04: 순찰 적을 없애고 구역마다 풀숲 조우로) ─────────
# 지점(채집·줍기)이 풀숲 안에 있으면 그걸 줍기 위해 풀숲을 지나가야 한다. 동료 능력 지점·박쥐 지점은 피함
def brush(x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if grid[y][x] == '.':
                grid[y][x] = '"'


# 숲길: 공터 양옆 (가운데 길은 그대로), 북쪽으로 가는 길 한 토막, 갈림길 서·동쪽
brush(24, 40, 28, 44)
brush(32, 40, 36, 44)
brush(29, 34, 31, 38)
brush(25, 28, 28, 33)
brush(32, 32, 35, 33)
# 도적 야영지: 서쪽 울타리 길과 남쪽 (안쪽 천막 앞마당은 그대로)
brush(39, 24, 40, 38)
brush(41, 36, 50, 38)
# 무너진 예배당: 건물 앞 마당 두 줄
brush(5, 19, 17, 20)
# 묘지 야영지: 북쪽·남쪽 무덤 줄
brush(4, 30, 16, 31)
brush(4, 39, 16, 40)
# 박쥐 탑: 탑 앞과 탑으로 가는 길 한 토막
brush(3, 5, 9, 6)
brush(12, 7, 17, 9)

rows = [''.join(r) for r in grid]

# ── 구역 (field-map-01.md 2장) ─────────────────────────
# rect = (x, y, w, h). enemy_level은 enemies.md 2-1 (밸런스 1차 결과를 출발점으로)
# encounters: 풀숲 조우 후보 (";"로 후보, "|"로 한 무리). 2026-12-04 옛 순찰 무리를 그대로 옮김 (같은 무리가 여럿이면 후보도 여러 번 = 더 자주)
zones = [
    dict(id='forest_road', name='숲길', rect=(22, 22, 17, 33), enemy_level=1, unlock_day=1,
         encounters='wolf;wolf|wolf;wolf|wolf'),
    dict(id='bandit_camp', name='도적 야영지', rect=(36, 23, 16, 17), enemy_level=1, unlock_day=2,
         encounters='bandit|bandit_archer;bandit|bandit'),
    dict(id='chapel', name='무너진 예배당', rect=(3, 11, 20, 13), enemy_level=3, unlock_day=3,
         encounters='bandit|priest'),
    dict(id='graveyard', name='묘지 야영지', rect=(3, 28, 20, 14), enemy_level=5, unlock_day=4,
         encounters='silver_monk|priest;silver_monk'),
    dict(id='wolf_den', name='늑대 굴', rect=(20, 1, 23, 20), enemy_level=6, unlock_day=4,
         encounters='wolf|wolf;wolf|wolf|wolf;wolf|sigil_wolf'),
    dict(id='bat_tower', name='박쥐 탑', rect=(2, 0, 18, 10), enemy_level=5, unlock_day=4,
         encounters='wolf|wolf'),
    dict(id='field_road', name='들판 가는 길', rect=(52, 28, 8, 7), enemy_level=1, unlock_day=9, encounters=''),
    # C-016: 3일 밤에 열림 (예배당과 같이). 집 둘레 6칸은 수풀 조우 없음 (witch.tres safe_radius)
    dict(id='witch_swamp', name='마녀의 늪', rect=(6, 24, 12, 4), enemy_level=3, unlock_day=3, encounters=''),
]

# ── 지점 (field-map-01.md 4장) ─────────────────────────
points = [dict(id='exit', kind='exit', pos=(30, 51), item='', amount=0, minutes=0, once=False)]
for i, (x, y) in enumerate([(28, 46), (32, 47), (26, 42), (34, 42), (28, 36), (32, 35)]):
    points.append(dict(id='wood_%d' % i, kind='gather', pos=(x, y), item='wood', amount=4, minutes=10, once=False))
for i, (x, y) in enumerate([(29, 38), (31, 44), (6, 31), (14, 39)]):
    points.append(dict(id='herb_%d' % i, kind='gather', pos=(x, y), item='herb', amount=1, minutes=10, once=False))
for i, (x, y) in enumerate([(8, 34), (11, 37)]):
    points.append(dict(id='bone_%d' % i, kind='gather', pos=(x, y), item='bone', amount=1, minutes=10, once=False))
drops = [((33, 49), 'potion_small', 1), ((25, 30), 'gold', 20), ((44, 36), 'hide', 2), ((15, 19), 'whetstone', 1),
         ((6, 19), 'potion_small', 1), ((10, 39), 'gold', 20), ((24, 12), 'hide', 2), ((4, 4), 'potion_small', 1)]
for i, (pos, item, amount) in enumerate(drops):
    points.append(dict(id='drop_%d' % i, kind='drop', pos=pos, item=item, amount=amount, minutes=0, once=True))
for i, pos in enumerate([(30, 31), (46, 37), (16, 35), (11, 19), (30, 15)]):
    points.append(dict(id='lost_%d' % i, kind='lost', pos=pos, item='residents', amount=2, minutes=10, once=False))
# 숨은 물건 5 (피 냄새·리라 종탑으로 보임, 1막에 한 번)
hidden = [((6, 14), 'gold_ring', 1), ((48, 25), 'temper_stone', 1), ((25, 4), 'wolf_tooth', 1),
          ((13, 40), 'silver_shard', 2), ((16, 14), 'old_rosary', 1)]
for i, (pos, item, amount) in enumerate(hidden):
    points.append(dict(id='hidden_%d' % i, kind='hidden', pos=pos, item=item, amount=amount, minutes=0, once=True))
# 박쥐 변신 지점: 무너진 다리 양쪽 (to = 날아가는 곳)
points.append(dict(id='bat_bridge_s', kind='bat', pos=(18, 23), item='', amount=0, minutes=10, once=False, to=(18, 20)))
points.append(dict(id='bat_bridge_n', kind='bat', pos=(18, 20), item='', amount=0, minutes=10, once=False, to=(18, 23)))
# 박쥐 탑: 처음 조사하면 활성화, 그다음부터 성 ↔ 탑 순간 이동 (+30분)
points.append(dict(id='bat_tower', kind='tower', pos=(6, 4), item='', amount=0, minutes=30, once=False))
# 동료 능력 지점 (field-map-01.md 4장): companion = 동료 id, effect = open(길 열기)/loot/scout/none
points += [
    dict(id='rock_shortcut', kind='ability', pos=(30, 16), item='', amount=0, minutes=10, once=True,
         companion='blacksmith', label='바위 부수기', effect='open', tiles=[(29, 16), (30, 16), (31, 16)],
         text='볼크가 망치로 바위를 부쉈다. 늑대 굴 지름길이 열렸다!'),
    dict(id='camp_safe', kind='ability', pos=(44, 30), item='gold', amount=50, minutes=10, once=True,
         companion='cook', label='자물쇠 따기', effect='loot', bonus='temper_stone',
         text='마르타가 식칼 끝으로 금고를 열었다. "주방 찬장이 더 어렵습니다."'),
    dict(id='bell_tower', kind='ability', pos=(11, 12), item='', amount=0, minutes=10, once=False,
         companion='hunter', label='멀리 보기', effect='scout',
         text='리라가 종탑에 올라 숲을 내려다본다. 숨은 것들의 위치가 보인다.'),
    dict(id='den_tracks', kind='ability', pos=(26, 10), item='', amount=0, minutes=10, once=True,
         companion='wolf_child', label='냄새 추적', effect='none', text='작은 맨발 자국이 늑대 발자국과 섞여 있다…'),
    dict(id='seal_door', kind='ability', pos=(11, 18), item='', amount=0, minutes=0, once=False,
         companion='mage', label='마법 장벽 해제', effect='none', text='빛나는 문양이 지하로 가는 길을 막고 있다. (3단계 이후)'),
]

# 마녀의 집 (C-016): 문 앞에서 조사 → 상점 · 의뢰 · 이야기
points.append(dict(id='witch_hut', kind='witch', pos=(12, 26), item='', amount=0, minutes=0, once=False))
# 마녀의 부탁 1단계 「잃어버린 책장」: 예배당 마당 (부탁을 받고 영지 2단계부터 보임)
for i, pos in enumerate([(5, 16), (17, 16), (8, 18)]):
    points.append(dict(id='witch_page_%d' % i, kind='witch_page', pos=pos, item='', amount=0, minutes=0, once=False))

# ── 보스 (field-map-01.md 3장) ─────────────────────────
# 순찰 적은 2026-12-04에 없앰. 보스만 정해진 자리에 서 있고, 앞에서 조사하면 전투
bosses = [
    # 보름달 밤에만: 늑대 굴 가장 안쪽 (enemies.md, 적 레벨은 밸런스 1차의 4)
    dict(id='ash_fang', group='wolf|ash_fang|wolf', pos=(31, 6), zone='wolf_den', days=[8], level=4),
    # 마녀의 부탁 2단계 「묘지의 이름」: 마녀 사냥 명부를 가진 수도사들 (그 단계일 때만)
    dict(id='witch_hunters', group='silver_monk|silver_monk|priest', pos=(12, 36), zone='graveyard', witch_step=2, level=7),
]


# ── .tres 쓰기 ──────────────────────────────────────
def v2(p):
    return 'Vector2i(%d, %d)' % p


def val(v):
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, int):
        return str(v)
    if isinstance(v, str):
        # .tres 문자열 안의 \ 와 " 는 이스케이프 (대사에 따옴표가 들어감)
        return '"%s"' % v.replace('\\', '\\\\').replace('"', '\\"')
    if isinstance(v, tuple) and len(v) == 2:
        return v2(v)
    if isinstance(v, tuple) and len(v) == 4:
        return 'Rect2i(%d, %d, %d, %d)' % v
    if isinstance(v, list):
        return '[%s]' % ', '.join(val(x) for x in v)
    raise TypeError(v)


def dict_list(items):
    return 'Array[Dictionary]([%s])' % ', '.join(
        '{%s}' % ', '.join('"%s": %s' % (k, val(v)) for k, v in d.items()) for d in items)


for row in rows:
    assert len(row) == W
lines = [
    '[gd_resource type="Resource" script_class="FieldMapData" format=3]', '',
    '[ext_resource type="Script" path="res://scripts/field/field_map_data.gd" id="1_s"]', '',
    '[resource]', 'script = ExtResource("1_s")',
    'id = "black_forest"', 'display_name = "검은 숲"',
    'rows = PackedStringArray(%s)' % ', '.join('"%s"' % r.replace('"', '\\"') for r in rows),
    'start = %s' % v2((30, 50)),
    'zones = ' + dict_list(zones),
    'points = ' + dict_list(points),
    'bosses = ' + dict_list(bosses),
]
out = os.path.join(ROOT, 'data', 'field', 'black_forest.tres')
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, 'w', encoding='utf-8', newline='\n') as f:
    f.write('\n'.join(lines) + '\n')
print('\n'.join(rows))
print('written', out)
