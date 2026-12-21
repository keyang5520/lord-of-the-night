# 지하실 (영주 집 아래) 픽셀아트 스타일 시안
# 실행: blender --background --python make_cellar.py
# 결과: cellar_lowres.png (원본 해상도) · cellar_pixel.png (최근접 4배 확대) · cellar.blend
# 1칸 = 1m, 방 16 x 10칸 (C-154). 위쪽(+Y)이 안쪽 벽, 아래쪽(y=0)이 화면 앞.

import bpy
import math
import os
import random

import numpy as np

OUT = os.path.dirname(os.path.abspath(__file__))
RES_X, RES_Y = 400, 250      # 픽셀아트 원본 해상도
UPSCALE = 4                  # 최근접 확대 배율
POSTER_LEVELS = 22           # 채널당 색 단계 (픽셀아트 느낌)
random.seed(7)

# ---------- 장면 비우기 ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------- 재질 ----------
_mats = {}


def mat(name, rgb, emit=0.0, rough=0.9, metal=0.0):
    key = (name, rgb, emit)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    _mats[key] = m
    return m


def jitter(rgb, amt):
    f = 1.0 + random.uniform(-amt, amt)
    return tuple(max(0.0, min(1.0, c * f)) for c in rgb)


# ---------- 도형 ----------
_unit = None


def unit_cube():
    global _unit
    if _unit is None:
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        o = bpy.context.active_object
        _unit = o.data
        _unit.materials.append(None)  # 재질 칸 하나 (오브젝트마다 다른 재질)
        bpy.data.objects.remove(o)
    return _unit


def box(name, x0, y0, z0, x1, y1, z1, material, rot_z=0.0, rot_x=0.0, rot_y=0.0):
    o = bpy.data.objects.new(name, unit_cube())
    o.location = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    o.scale = (x1 - x0, y1 - y0, z1 - z0)
    o.rotation_euler = (rot_x, rot_y, rot_z)
    scene.collection.objects.link(o)
    # 공유 메시라 재질은 오브젝트 쪽에 붙임
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = material
    return o


def cyl(name, x, y, z0, z1, r, material, verts=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=z1 - z0,
                                        location=(x, y, (z0 + z1) / 2))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def ball(name, x, y, z, r, material, seg=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2 + 1, radius=r,
                                         location=(x, y, z))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def cone(name, x, y, z0, z1, r0, r1, material, verts=8):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r0, radius2=r1, depth=z1 - z0,
                                    location=(x, y, (z0 + z1) / 2))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(material)
    return o


def point_light(name, x, y, z, rgb, watts, radius=0.1):
    ld = bpy.data.lights.new(name, "POINT")
    ld.color = rgb
    ld.energy = watts
    ld.shadow_soft_size = radius
    o = bpy.data.objects.new(name, ld)
    o.location = (x, y, z)
    scene.collection.objects.link(o)
    return o


# ---------- 팔레트 ----------
STONE = (0.10, 0.11, 0.14)
STONE_ALT = (0.085, 0.09, 0.12)
STONE_DARK = (0.09, 0.085, 0.10)
BRICK = (0.26, 0.22, 0.22)
MORTAR = (0.05, 0.045, 0.06)
WOOD = (0.28, 0.14, 0.07)
WOOD_DARK = (0.14, 0.07, 0.04)
IRON = (0.12, 0.12, 0.14)
FIRE = (1.0, 0.45, 0.08)
COFFIN = (0.22, 0.05, 0.06)
GOLD = (0.75, 0.55, 0.18)
CLOTH_RAG = (0.35, 0.30, 0.22)
SKIN = (0.80, 0.62, 0.50)
SKIN_PALE = (0.90, 0.86, 0.85)
HAIR_WHITE = (0.92, 0.92, 0.95)
DRESS_RED = (0.45, 0.03, 0.06)
SUIT = (0.05, 0.05, 0.07)
STRAW = (0.30, 0.22, 0.09)
MOSS = (0.08, 0.20, 0.12)
WATER = (0.05, 0.08, 0.16)

W, D, H = 16, 10, 2.9  # 방 크기 · 벽 높이

# ---------- 바닥 ----------
box("floor_base", -0.5, -0.5, -0.2, W + 0.5, D + 0.5, 0.0, mat("mortar", MORTAR))
floor_mats = [mat(f"floor_{i}", jitter(STONE, 0.18)) for i in range(5)]
crack_mat = mat("floor_crack", STONE_DARK)
floor_alt = [mat(f"floor_alt_{i}", jitter(STONE_ALT, 0.15)) for i in range(4)]
for ix in range(W):
    for iy in range(D):
        pool = floor_mats if (ix + iy) % 2 == 0 else floor_alt   # 체커 무늬
        if random.random() < 0.06:
            # 깨진 칸: 조각 셋
            box(f"tile_{ix}_{iy}_a", ix + 0.03, iy + 0.03, 0.0, ix + 0.5, iy + 0.6, 0.05, random.choice(pool))
            box(f"tile_{ix}_{iy}_b", ix + 0.55, iy + 0.03, 0.0, ix + 0.97, iy + 0.45, 0.04, random.choice(pool))
            box(f"tile_{ix}_{iy}_c", ix + 0.2, iy + 0.66, 0.0, ix + 0.97, iy + 0.97, 0.03, crack_mat)
            continue
        h = random.uniform(0.055, 0.07)
        box(f"tile_{ix}_{iy}", ix + 0.03, iy + 0.03, 0.0, ix + 0.97, iy + 0.97, h, random.choice(pool))

# 물웅덩이 · 이끼
for k, (px_, py_, pr_) in enumerate([(6.8, 1.8, 0.5), (7.4, 1.6, 0.4), (7.2, 2.1, 0.35), (10.1, 5.5, 0.35)]):
    cyl(f"puddle_{k}", px_, py_, 0.0, 0.08, pr_, mat("water", WATER, rough=0.05), verts=10)
for i in range(18):
    x = random.uniform(0.2, 15.5)
    y = random.choice([random.uniform(9.0, 9.9), random.uniform(0.1, 0.8)])
    s = random.uniform(0.15, 0.4)
    box(f"moss_{i}", x, y, 0.0, x + s, y + s * 0.7, 0.1, mat("moss", MOSS))

# ---------- 벽 (벽돌) ----------
brick_mats = [mat(f"brick_{i}", jitter(BRICK, 0.22)) for i in range(6)]
ROW_H = 0.26
rows = int(H / ROW_H)


def brick_wall_x(y0, y1, x_from, x_to, z_from=0.0, rows_n=rows, skip=None):
    """y 방향 두께 y0..y1, x 방향으로 벽돌을 쌓음"""
    for r in range(rows_n):
        z = z_from + r * ROW_H
        off = 0.25 if r % 2 else 0.0
        x = x_from - off
        while x < x_to:
            bx0, bx1 = max(x, x_from), min(x + 0.5, x_to)
            if skip and skip(bx0, z):
                x += 0.5
                continue
            depth = random.uniform(-0.03, 0.03)
            box(f"brick", bx0 + 0.02, y0 + depth, z + 0.02, bx1 - 0.02, y1, z + ROW_H - 0.02,
                random.choice(brick_mats))
            x += 0.5


def brick_wall_y(x0, x1, y_from, y_to, rows_n=rows, skip=None):
    for r in range(rows_n):
        z = r * ROW_H
        off = 0.25 if r % 2 else 0.0
        y = y_from - off
        while y < y_to:
            by0, by1 = max(y, y_from), min(y + 0.5, y_to)
            if skip and skip(by0, z):
                y += 0.5
                continue
            box("brick", x0, by0 + 0.02, z + 0.02, x1, by1 - 0.02, z + ROW_H - 0.02,
                random.choice(brick_mats))
            y += 0.5


box("wall_back_core", -0.5, D + 0.05, 0.0, W + 0.5, D + 0.6, H, mat("mortar", MORTAR))


# 무너진 벽: x 12.2..15.6 부분은 위쪽이 들쭉날쭉 무너짐
def broken(bx, z):
    if 12.2 <= bx <= 15.4:
        top = 0.5 + 0.6 * abs(math.sin(bx * 2.3)) + (0.0 if bx < 13 or bx > 14.8 else -0.3)
        return z > top
    return False


brick_wall_x(D, D + 0.08, -0.5, W + 0.5, skip=broken)
# 무너진 자리 뒤는 어두운 굴
box("hole_dark", 12.2, D + 0.06, 0.4, 15.4, D + 0.62, H, mat("void", (0.005, 0.005, 0.01)))
box("hole_cover", 12.0, D + 0.6, 0.0, 15.6, D + 2.0, H, mat("void", (0.005, 0.005, 0.01)))

# 옆벽 (위에서 보면 띠로 보임)
box("wall_left_core", -0.6, -0.5, 0.0, -0.05, D + 0.6, H, mat("mortar", MORTAR))
brick_wall_y(-0.12, -0.02, -0.5, D + 0.05)
box("wall_right_core", W + 0.05, -0.5, 0.0, W + 0.6, D + 0.6, H, mat("mortar", MORTAR))
brick_wall_y(W + 0.02, W + 0.12, -0.5, D + 0.05,
             )
# 벽 윗면 (돌 띠)
cap = mat("wall_cap", (0.13, 0.12, 0.15))
box("cap_back", -0.6, D + 0.05, H, W + 0.6, D + 0.65, H + 0.12, cap)
box("cap_left", -0.6, -0.6, H, -0.02, D + 0.65, H + 0.12, cap)
box("cap_right", W + 0.02, -0.6, H, W + 0.6, D + 0.65, H + 0.12, cap)
# 앞 낮은 턱 (화면 아래 테두리)
box("front_lip", -0.6, -0.6, 0.0, W + 0.6, -0.05, 0.35, cap)

# ---------- 횃불 ----------
TORCHES = [(2.6, D), (6.4, D), (11.3, D), (W, 5.5), (0.0, 1.8)]
bracket = mat("iron", IRON, rough=0.5, metal=0.8)
fire = mat("fire", FIRE, emit=40.0)
fire_core = mat("fire_core", (1.0, 0.85, 0.4), emit=60.0)
for i, (tx, ty) in enumerate(TORCHES):
    if ty == D:
        px, py = tx, D - 0.15
    elif tx == W:
        px, py = W - 0.15, ty
    else:
        px, py = 0.15, ty
    box(f"torch_bracket_{i}", px - 0.06, py - 0.06, 1.45, px + 0.06, py + 0.06, 1.75, bracket)
    cyl(f"torch_stick_{i}", px, py, 1.55, 1.95, 0.05, mat("wood_dark", WOOD_DARK))
    cone(f"torch_flame_{i}", px, py, 1.95, 2.3, 0.11, 0.0, fire, verts=6)
    ball(f"torch_core_{i}", px, py, 2.0, 0.06, fire_core, seg=6)
    lx = px if ty != D else px
    ly = py - 0.35 if ty == D else py
    lx = px - 0.35 if tx == W else (px + 0.35 if tx == 0.0 else lx)
    point_light(f"torch_light_{i}", lx, ly, 2.0, (1.0, 0.5, 0.18), 190.0, radius=0.15)

# ---------- 감옥 (왼쪽 위, 철창) ----------
JX0, JX1, JY0 = 0.0, 5.0, 3.0
iron = mat("bars", (0.10, 0.10, 0.12), rough=0.4, metal=0.9)
# 감옥 바닥 짚
for i in range(10):
    x = random.uniform(0.3, 4.4)
    y = random.uniform(3.4, 9.4)
    box(f"straw_{i}", x, y, 0.06, x + random.uniform(0.3, 0.7), y + random.uniform(0.2, 0.4), 0.13,
        mat("straw", jitter(STRAW, 0.2)))
# 앞쪽 창살 (y = JY0) — 문 자리는 x 3.0..4.0
for i in range(26):
    x = JX0 + 0.1 + i * 0.19
    if x > JX1:
        break
    box(f"bar_front_{i}", x - 0.03, JY0 - 0.03, 0.0, x + 0.03, JY0 + 0.03, 1.9, iron)
box("bar_front_top", JX0, JY0 - 0.05, 1.85, JX1, JY0 + 0.05, 1.98, iron)
box("bar_front_mid", JX0, JY0 - 0.04, 0.95, JX1, JY0 + 0.04, 1.03, iron)
box("bar_front_low", JX0, JY0 - 0.05, 0.0, JX1, JY0 + 0.05, 0.12, iron)
# 문 (금테 자물쇠)
box("jail_lock", 3.45, JY0 - 0.12, 0.9, 3.65, JY0 + 0.0, 1.1, mat("gold", GOLD, rough=0.3, metal=1.0))
# 오른쪽 창살 (x = JX1)
for i in range(40):
    y = JY0 + i * 0.19
    if y > D:
        break
    box(f"bar_side_{i}", JX1 - 0.03, y - 0.03, 0.0, JX1 + 0.03, y + 0.03, 1.9, iron)
box("bar_side_top", JX1 - 0.05, JY0, 1.85, JX1 + 0.05, D, 1.98, iron)
box("bar_side_mid", JX1 - 0.04, JY0, 0.95, JX1 + 0.04, D, 1.03, iron)

# 벽 사슬 (토빈이 묶였던 자리 포함)
chain = mat("chain", (0.16, 0.16, 0.18), rough=0.4, metal=0.9)
for cx in (1.0, 2.6, 4.0):
    for k in range(6):
        ball(f"chain_{cx}_{k}", cx + (0.04 if k % 2 else -0.04), D - 0.06, 1.7 - k * 0.17, 0.05, chain, seg=6)
    box(f"shackle_{cx}", cx - 0.12, D - 0.12, 0.65, cx + 0.12, D - 0.02, 0.75, chain)


def person(name, x, y, body_rgb, head_rgb, hair_rgb=None, h=1.0, r=0.2, sit=False):
    """도형 사람: 몸 (원기둥) + 머리 (구)"""
    h *= 1.5
    r *= 1.4
    body_top = h * (0.55 if sit else 0.75)
    cyl(f"{name}_body", x, y, 0.08, body_top, r, mat(f"{name}_body", body_rgb), verts=10)
    ball(f"{name}_head", x, y, body_top + r * 0.9, r * 0.8, mat(f"{name}_head", head_rgb), seg=10)
    if hair_rgb:
        ball(f"{name}_hair", x, y + 0.04, body_top + r * 1.05, r * 0.85, mat(f"{name}_hair", hair_rgb), seg=10)
    # 발밑 그림자 대신 짙은 원판
    cyl(f"{name}_shadow", x, y, 0.09, 0.1, r * 1.3, mat("shadow", (0.02, 0.02, 0.03)), verts=12)


# 수감자 3 (자리 3)
person("prisoner_1", 1.3, 8.4, (0.38, 0.22, 0.12), SKIN, h=0.95)
person("prisoner_2", 3.3, 7.6, (0.55, 0.52, 0.48), SKIN, (0.20, 0.17, 0.15), h=1.0)
person("prisoner_3", 2.2, 5.0, (0.30, 0.32, 0.36), SKIN, (0.35, 0.18, 0.08), h=0.85, sit=True)
# 양동이 · 뼈
cyl("bucket", 4.3, 3.6, 0.08, 0.4, 0.16, mat("wood", WOOD))
box("bone_1", 0.6, 4.0, 0.08, 1.1, 4.1, 0.14, mat("bone", (0.75, 0.70, 0.60)), rot_z=0.5)
ball("skull", 0.5, 3.6, 0.2, 0.11, mat("bone", (0.75, 0.70, 0.60)), seg=8)

# ---------- 연구대 (관 뚜껑 책상) ----------
DX, DY = 8.5, D - 0.9
lid = mat("coffin_lid", COFFIN, rough=0.6)
trim = mat("gold", GOLD, rough=0.3, metal=1.0)
# 관 뚜껑 모양 (육각 판) — 넓은 판 두 개로 근사
box("desk_lid", DX - 1.4, DY - 0.45, 0.85, DX + 1.4, DY + 0.45, 0.97, lid)
box("desk_lid_head", DX - 1.55, DY - 0.32, 0.85, DX - 1.35, DY + 0.32, 0.97, lid)
box("desk_lid_trim", DX - 1.35, DY - 0.47, 0.96, DX + 1.35, DY - 0.42, 0.99, trim)
box("desk_cross_v", DX + 0.7, DY - 0.05, 0.97, DX + 0.78, DY + 0.35, 1.0, trim)
box("desk_cross_h", DX + 0.58, DY + 0.12, 0.97, DX + 0.9, DY + 0.2, 1.0, trim)
for lx in (DX - 1.2, DX + 1.2):
    for ly in (DY - 0.35, DY + 0.35):
        box("desk_leg", lx - 0.06, ly - 0.06, 0.0, lx + 0.06, ly + 0.06, 0.85, mat("wood_dark", WOOD_DARK))
# 책상 위: 책 · 플라스크 · 촛불 · 힘줄
box("book_1", DX - 1.1, DY - 0.25, 0.97, DX - 0.6, DY + 0.1, 1.06, mat("paper", (0.80, 0.74, 0.58)))
box("book_2", DX - 0.5, DY + 0.05, 0.97, DX - 0.1, DY + 0.35, 1.12, mat("book_red", (0.40, 0.06, 0.05)))
box("book_3", DX - 0.5, DY + 0.05, 1.12, DX - 0.15, DY + 0.32, 1.18, mat("book_green", (0.08, 0.22, 0.14)))
cyl("flask", DX + 0.2, DY + 0.1, 0.97, 1.2, 0.08, mat("potion", (0.15, 0.85, 0.45), emit=4.0))
box("sinew", DX + 0.3, DY - 0.3, 0.97, DX + 0.65, DY - 0.18, 1.01, mat("sinew", (0.55, 0.25, 0.22)))
cyl("candle", DX + 1.1, DY + 0.2, 0.97, 1.15, 0.04, mat("wax", (0.9, 0.85, 0.7)))
cone("candle_flame", DX + 1.1, DY + 0.2, 1.15, 1.25, 0.03, 0.0, fire, verts=5)
point_light("candle_light", DX + 1.1, DY - 0.1, 1.35, (1.0, 0.6, 0.3), 25.0, radius=0.05)
# 의자
box("chair_seat", DX - 0.3, DY - 1.0, 0.45, DX + 0.3, DY - 0.5, 0.52, mat("wood", WOOD))
box("chair_back", DX - 0.3, DY - 1.05, 0.45, DX + 0.3, DY - 0.98, 1.0, mat("wood", WOOD))
# 관 몸통 (벽에 기대 세움, 그림자 쪽)
body = box("coffin_body", 10.3, D - 0.45, 0.0, 11.0, D - 0.15, 1.9, mat("coffin_body", (0.12, 0.03, 0.04), rough=0.7),
           rot_x=-0.12)
# 세바스 (연구대 앞, 검은 연미복)
person("sebas", 9.4, DY - 1.1, SUIT, SKIN_PALE, (0.55, 0.55, 0.58), h=1.15, r=0.2)

# ---------- 무너진 벽 잔해 ----------
rock_mats = [mat(f"rock_{i}", jitter((0.24, 0.23, 0.26), 0.25)) for i in range(4)]
for i in range(22):
    x = random.uniform(12.3, 15.4)
    y = random.uniform(8.0, 9.8)
    r = random.uniform(0.15, 0.38)
    o = ball(f"rubble_{i}", x, y, r * 0.5, r, random.choice(rock_mats), seg=6)
    o.scale = (1.0, random.uniform(0.7, 1.1), random.uniform(0.5, 0.8))
    o.rotation_euler = (random.random(), random.random(), random.random())
box("plank_fallen", 12.5, 7.6, 0.05, 14.6, 7.85, 0.15, mat("wood", WOOD), rot_z=0.35)

# ---------- 계단 (오른쪽 아래, 동쪽 벽으로 올라감) ----------
step_mat = [mat(f"step_{i}", jitter((0.17, 0.15, 0.15), 0.12)) for i in range(3)]
SX0, SX1 = 13.0, W - 0.02
for i in range(7):
    y0 = 0.1 + i * 0.45
    z = 0.22 + i * 0.27
    box(f"step_{i}", SX0, y0, 0.0, SX1, 4.0, z, step_mat[i % 3])
    box(f"step_edge_{i}", SX0, y0, z - 0.04, SX1, y0 + 0.05, z + 0.01, mat("step_edge", (0.36, 0.31, 0.27)))
# 계단 꼭대기: 영주 집으로 올라가는 어두운 통로
box("stair_passage", SX0, 3.25, 2.1, SX1, 4.05, 2.95, mat("void", (0.005, 0.005, 0.01)))
box("stair_arch_l", SX0 - 0.25, 3.15, 0.0, SX0, 4.0, 2.95, cap)
# 계단 옆 낮은 돌 난간
box("stair_side", SX0 - 0.2, 0.1, 0.0, SX0, 3.2, 0.5, cap)


# ---------- 소품 ----------
for i, (bx, by) in enumerate([(6.0, 0.7), (6.8, 0.6), (0.7, 0.6)]):
    cyl(f"barrel_{i}", bx, by, 0.05, 0.85, 0.32, mat("wood", WOOD), verts=12)
    cyl(f"barrel_band_{i}", bx, by, 0.6, 0.66, 0.335, bracket, verts=12)
    cyl(f"barrel_band2_{i}", bx, by, 0.22, 0.28, 0.335, bracket, verts=12)
box("crate_1", 10.6, 0.3, 0.0, 11.4, 1.1, 0.7, mat("wood_crate", (0.32, 0.20, 0.10)))
box("crate_2", 10.8, 0.5, 0.7, 11.3, 1.0, 1.1, mat("wood_crate", (0.32, 0.20, 0.10)))
box("crate_3", 1.4, 0.3, 0.0, 2.0, 0.9, 0.55, mat("wood_crate", (0.32, 0.20, 0.10)))
# 와인 선반 (「약용 포도주 저장고」 위장)
box("shelf", 5.6, D - 0.4, 0.0, 6.0, D - 0.05, 1.4, mat("wood_dark", WOOD_DARK))
for k in range(3):
    for j in range(2):
        cyl(f"bottle_{k}_{j}", 5.8, D - 0.22 - j * 0.0, 0.25 + k * 0.45, 0.5 + k * 0.45, 0.06,
            mat("bottle", (0.15, 0.03, 0.05), rough=0.1))

# 미라벨 (흰 머리 · 붉은 드레스) — 방 가운데
cone("mirabel_dress", 11.4, 4.0, 0.08, 1.05, 0.42, 0.13, mat("dress", DRESS_RED), verts=10)
ball("mirabel_head", 11.4, 4.0, 1.27, 0.22, mat("mira_skin", SKIN_PALE), seg=10)
ball("mirabel_hair", 11.4, 4.06, 1.31, 0.25, mat("mira_hair", HAIR_WHITE), seg=10)
box("mirabel_hair_long", 11.2, 4.16, 0.6, 11.6, 4.28, 1.3, mat("mira_hair", HAIR_WHITE))
cyl("mirabel_shadow", 11.4, 4.0, 0.09, 0.1, 0.5, mat("shadow", (0.02, 0.02, 0.03)), verts=12)
for ex in (11.33, 11.47):
    ball("mirabel_eye", ex, 3.8, 1.29, 0.03, mat("eye", (1.0, 0.05, 0.05), emit=8.0), seg=6)

# ---------- 빛 · 세계 ----------
world = bpy.data.worlds.new("cellar_world")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.014, 0.024, 0.075, 1.0)
bg.inputs["Strength"].default_value = 1.0
scene.world = world

# 차가운 달빛 (무너진 벽 틈 · 위에서)
sun_d = bpy.data.lights.new("cold_fill", "SUN")
sun_d.color = (0.45, 0.55, 1.0)
sun_d.energy = 0.12
sun_d.angle = math.radians(8)
sun = bpy.data.objects.new("cold_fill", sun_d)
sun.rotation_euler = (math.radians(35), 0, math.radians(200))
scene.collection.objects.link(sun)
# 무너진 벽 틈 사이 푸른 빛
point_light("crack_glow", 13.8, D - 0.6, 1.2, (0.35, 0.5, 1.0), 60.0, radius=0.6)
# 계단 위에서 내려오는 빛
point_light("stair_glow", 14.5, 3.0, 2.4, (0.9, 0.65, 0.4), 35.0, radius=0.3)

# ---------- 카메라 (3/4 탑뷰, 정사영) ----------
cam_d = bpy.data.cameras.new("cam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 17.4
cam = bpy.data.objects.new("cam", cam_d)
tilt = math.radians(48)  # 세로에서 기운 각도 (클수록 벽 앞면이 더 보임)
dist = 40.0
cx, cy, cz = W / 2, D / 2, H / 2  # 앞 턱과 안쪽 벽 꼭대기의 가운데를 겨눔
cam.location = (cx, cy - dist * math.sin(tilt), cz + dist * math.cos(tilt))
cam.rotation_euler = (tilt, 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam

# ---------- 렌더 ----------
scene.render.engine = "CYCLES"
scene.cycles.samples = 96
scene.cycles.use_denoising = True
scene.cycles.filter_width = 0.01   # 안티에일리어싱 끔 = 또렷한 픽셀
scene.cycles.max_bounces = 4
scene.render.resolution_x = RES_X
scene.render.resolution_y = RES_Y
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.view_settings.exposure = 0.2
scene.view_settings.gamma = 1.0
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
low_path = os.path.join(OUT, "cellar_lowres.png")
scene.render.filepath = low_path
bpy.ops.render.render(write_still=True)

# ---------- 픽셀아트 후처리: 색 단계 줄이기 + 최근접 확대 ----------
img = bpy.data.images.load(low_path)
w, h = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
rgb = px[:, :, :3]
# 그림자를 살짝 푸르게 (어두운 곳일수록)
lum = rgb.mean(axis=2, keepdims=True)
cool = np.array([0.85, 0.92, 1.25], dtype=np.float32)
rgb = rgb * (1 - np.clip(0.35 - lum, 0, 0.35) / 0.35 * 0.4) + rgb * cool * (np.clip(0.35 - lum, 0, 0.35) / 0.35 * 0.4)
# 가장자리를 어둡게 (비네트)
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
d2 = ((xx / w - 0.5) / 0.62) ** 2 + ((yy / h - 0.5) / 0.6) ** 2
rgb = rgb * np.clip(1.15 - d2, 0.35, 1.0)[:, :, None]
rgb = np.clip(rgb, 0, 1)
rgb = np.round(rgb * (POSTER_LEVELS - 1)) / (POSTER_LEVELS - 1)
px[:, :, :3] = rgb
px[:, :, 3] = 1.0
big = np.repeat(np.repeat(px, UPSCALE, axis=0), UPSCALE, axis=1)
out = bpy.data.images.new("cellar_pixel", w * UPSCALE, h * UPSCALE, alpha=False)
out.pixels[:] = big.ravel()
out.filepath_raw = os.path.join(OUT, "cellar_pixel.png")
out.file_format = "PNG"
out.save()

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "cellar.blend"))
print("DONE", w, h)




