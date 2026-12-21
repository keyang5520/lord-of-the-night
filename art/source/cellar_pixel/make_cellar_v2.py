# 지하실 (영주 집 아래) 픽셀아트 스타일 시안 2 — 세밀하게
# 실행: blender --background --factory-startup --python make_cellar_v2.py
# 결과: cellar_v2_lowres.png · cellar_v2_pixel.png (외곽선 · 팔레트 · 3배 최근접 확대) · cellar_v2.blend
# 1칸 = 1m, 방 16 x 10칸 (C-154). +Y가 안쪽 벽, y=0이 화면 앞.

import bpy
import math
import os
import random

import numpy as np

OUT = os.path.dirname(os.path.abspath(__file__))
RES_X, RES_Y = 512, 320
UPSCALE = 3
PALETTE = 56          # 팔레트 색 수
SAMPLES = 160
random.seed(11)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# =====================================================================
# 재질: 기본색 + 때 (노이즈) + 나뭇결 (선택)
# =====================================================================
_mats = {}


def _sock(socks, ident):
    for s in socks:
        if s.identifier == ident:
            return s
    raise KeyError(ident)


def mat(name, rgb, emit=0.0, rough=0.85, metal=0.0, grime=0.45, gscale=7.0, wood=False):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    n = nt.nodes
    bsdf = n.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    dark = (rgb[0] * 0.45, rgb[1] * 0.45, rgb[2] * 0.55)
    geo = n.new("ShaderNodeNewGeometry")
    noise = n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = gscale
    noise.inputs["Detail"].default_value = 3.0
    nt.links.new(geo.outputs["Position"], noise.inputs["Vector"])
    mr = n.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 0.42
    mr.inputs["From Max"].default_value = 0.68
    mr.clamp = True
    nt.links.new(noise.outputs["Fac"], mr.inputs["Value"])
    mul = n.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = grime
    nt.links.new(mr.outputs["Result"], mul.inputs[0])
    mix = n.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    _sock(mix.inputs, "A_Color").default_value = (*rgb, 1)
    _sock(mix.inputs, "B_Color").default_value = (*dark, 1)
    nt.links.new(mul.outputs[0], _sock(mix.inputs, "Factor_Float"))
    col_out = _sock(mix.outputs, "Result_Color")
    if wood:
        wave = n.new("ShaderNodeTexWave")
        wave.inputs["Scale"].default_value = 2.2
        wave.inputs["Distortion"].default_value = 7.0
        wave.inputs["Detail"].default_value = 2.0
        nt.links.new(geo.outputs["Position"], wave.inputs["Vector"])
        mr2 = n.new("ShaderNodeMapRange")
        mr2.inputs["From Min"].default_value = 0.55
        mr2.inputs["From Max"].default_value = 0.9
        mr2.inputs["To Max"].default_value = 0.6
        mr2.clamp = True
        nt.links.new(wave.outputs["Fac"], mr2.inputs["Value"])
        mix2 = n.new("ShaderNodeMix")
        mix2.data_type = "RGBA"
        nt.links.new(col_out, _sock(mix2.inputs, "A_Color"))
        _sock(mix2.inputs, "B_Color").default_value = (rgb[0] * 0.5, rgb[1] * 0.45, rgb[2] * 0.45, 1)
        nt.links.new(mr2.outputs["Result"], _sock(mix2.inputs, "Factor_Float"))
        col_out = _sock(mix2.outputs, "Result_Color")
    nt.links.new(col_out, bsdf.inputs["Base Color"])
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit
    _mats[name] = m
    return m


def flat(name, rgb, emit=0.0, rough=0.85, metal=0.0):
    return mat(name, rgb, emit, rough, metal, grime=0.0)


def jit(rgb, amt):
    f = 1.0 + random.uniform(-amt, amt)
    return tuple(max(0.0, min(1.0, c * f)) for c in rgb)


# =====================================================================
# 도형
# =====================================================================
_cube = None


def _unit_cube():
    global _cube
    if _cube is None:
        bpy.ops.mesh.primitive_cube_add(size=1.0)
        o = bpy.context.active_object
        _cube = o.data
        bpy.data.objects.remove(o)
    return _cube


def box(name, x0, y0, z0, x1, y1, z1, m, rz=0.0, rx=0.0, ry=0.0):
    me = _unit_cube().copy()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    o.location = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    o.scale = (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))
    o.rotation_euler = (rx, ry, rz)
    scene.collection.objects.link(o)
    return o


def cbox(name, cx, cy, cz, sx, sy, sz, m, rz=0.0, rx=0.0, ry=0.0):
    return box(name, cx - sx / 2, cy - sy / 2, cz - sz / 2, cx + sx / 2, cy + sy / 2, cz + sz / 2, m, rz, rx, ry)


def cyl(name, x, y, z0, z1, r, m, verts=10, rx=0.0, ry=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=z1 - z0, location=(x, y, (z0 + z1) / 2),
                                        rotation=(rx, ry, 0))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    return o


def ball(name, x, y, z, r, m, seg=10, sx=1.0, sy=1.0, sz=1.0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(4, seg // 2), radius=r, location=(x, y, z))
    o = bpy.context.active_object
    o.name = name
    o.scale = (sx, sy, sz)
    o.data.materials.append(m)
    return o


def cone(name, x, y, z0, z1, r0, r1, m, verts=10):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r0, radius2=r1, depth=z1 - z0, location=(x, y, (z0 + z1) / 2))
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(m)
    return o


def plight(name, x, y, z, rgb, watts, radius=0.12):
    ld = bpy.data.lights.new(name, "POINT")
    ld.color = rgb
    ld.energy = watts
    ld.shadow_soft_size = radius
    o = bpy.data.objects.new(name, ld)
    o.location = (x, y, z)
    scene.collection.objects.link(o)
    return o


def join(prefix):
    objs = [o for o in scene.objects if o.type == "MESH" and o.name.startswith(prefix)]
    if len(objs) < 2:
        return
    with bpy.context.temp_override(active_object=objs[0], selected_editable_objects=objs, selected_objects=objs):
        bpy.ops.object.join()


# =====================================================================
# 팔레트
# =====================================================================
W, D, H = 16, 10, 3.0
STONE = (0.085, 0.10, 0.13)
STONE_B = (0.07, 0.08, 0.11)
GROUT = (0.04, 0.045, 0.06)
BRICK = (0.22, 0.17, 0.16)
MORTAR = (0.06, 0.05, 0.06)
WOOD = (0.30, 0.15, 0.07)
WOOD_D = (0.13, 0.065, 0.035)
IRON = (0.10, 0.10, 0.12)
GOLD = (0.80, 0.58, 0.18)
FIRE = (1.0, 0.45, 0.08)
VOID = (0.004, 0.004, 0.008)

M_GROUT = flat("grout", GROUT)
M_MORTAR = flat("mortar", MORTAR)
M_VOID = flat("void", VOID)
M_IRON = mat("iron", IRON, rough=0.45, metal=0.85, grime=0.5)
M_GOLD = flat("gold", GOLD, rough=0.3, metal=1.0)
M_WOOD = mat("wood", WOOD, wood=True)
M_WOOD_D = mat("wood_d", WOOD_D, wood=True)
M_FIRE = flat("fire", FIRE, emit=45.0)
M_FIRE_CORE = flat("fire_core", (1.0, 0.9, 0.5), emit=70.0)
M_CAP = mat("cap", (0.10, 0.09, 0.11))
M_SHADOW = flat("shadow", (0.01, 0.01, 0.02))

# =====================================================================
# 바닥: 1m 칸 = 테두리 돌 + 안쪽 판 + 마름모 무늬, 금 · 때 · 이끼
# =====================================================================
box("fl_grout", -0.6, -0.6, -0.2, W + 0.6, D + 0.6, 0.0, M_GROUT)
f_rim = [mat(f"floor_rim_{i}", jit(STONE, 0.15)) for i in range(4)]
f_in = [mat(f"floor_in_{i}", jit(STONE_B, 0.15)) for i in range(4)]
f_dia = mat("floor_dia", (0.12, 0.13, 0.16))
f_crack = flat("floor_crack", (0.015, 0.015, 0.02))
for ix in range(W):
    for iy in range(D):
        h = random.uniform(0.05, 0.065)
        box("fl_rim", ix + 0.035, iy + 0.035, 0.0, ix + 0.965, iy + 0.965, h, random.choice(f_rim))
        if random.random() < 0.08:
            continue  # 안쪽 판이 빠진 칸
        box("fl_in", ix + 0.14, iy + 0.14, 0.0, ix + 0.86, iy + 0.86, h + 0.012, random.choice(f_in))
        if (ix + iy) % 3 == 0:
            cbox("fl_dia", ix + 0.5, iy + 0.5, h + 0.015, 0.28, 0.28, 0.01, f_dia, rz=math.radians(45))
        if random.random() < 0.18:  # 금
            a = random.uniform(0, math.pi)
            cbox("fl_crk", ix + random.uniform(0.3, 0.7), iy + random.uniform(0.3, 0.7), h + 0.02,
                 random.uniform(0.25, 0.55), 0.03, 0.01, f_crack, rz=a)
# 이끼 · 물웅덩이 (청록 반사)
M_MOSS = [mat(f"moss_{i}", jit((0.06, 0.20, 0.11), 0.25), grime=0.6, gscale=14) for i in range(3)]
for i in range(70):
    x = random.uniform(0.1, 15.5)
    y = random.choice([random.uniform(8.8, 9.95), random.uniform(0.05, 1.4), random.uniform(0.05, 9.9)])
    if 12.8 < x and y < 4.2:
        continue
    s = random.uniform(0.08, 0.28)
    box("moss", x, y, 0.0, x + s, y + s * random.uniform(0.5, 1.2), 0.085, random.choice(M_MOSS))
M_WATER = flat("water", (0.02, 0.05, 0.07), rough=0.05)
for k, (px_, py_, pr_) in enumerate([(6.6, 1.9, 0.45), (7.2, 1.7, 0.38), (7.0, 2.25, 0.3), (10.3, 5.6, 0.32), (10.6, 5.4, 0.22)]):
    cyl("water", px_, py_, 0.0, 0.085, pr_, M_WATER, verts=12)
# 바닥 종이 · 뼈 · 쥐
M_PAPER = mat("paper", (0.70, 0.64, 0.50), grime=0.5)
for i in range(7):
    cbox("paper", random.uniform(6.5, 11.5), random.uniform(5.5, 7.8), 0.09, 0.22, 0.3, 0.006, M_PAPER,
         rz=random.uniform(0, 3))
M_BONE = mat("bone", (0.72, 0.68, 0.58), grime=0.4)

# =====================================================================
# 벽 (벽돌 하나하나 · 빠진 벽돌 · 물 얼룩 · 이끼)
# =====================================================================
B_MATS = [mat(f"brick_{i}", jit(BRICK, 0.25), grime=0.55, gscale=9) for i in range(8)]
ROW = 0.25
ROWS = int(H / ROW)


def broken(bx, z):
    if 12.2 <= bx <= 15.4:
        top = 0.4 + 0.7 * abs(math.sin(bx * 2.1)) + (0.0 if (bx < 12.9 or bx > 14.9) else -0.35)
        return z > top
    return False


def wall_x(yface, xa, xb, skip=None):
    for r in range(ROWS):
        z = r * ROW
        x = xa - (0.25 if r % 2 else 0.0)
        while x < xb:
            b0, b1 = max(x, xa), min(x + 0.5, xb)
            x += 0.5
            if skip and skip(b0, z):
                continue
            if random.random() < 0.035:
                continue  # 빠진 벽돌 (뒤 모르타르가 보임)
            out = random.uniform(0.0, 0.05)
            box("brick", b0 + 0.02, yface - out, z + 0.02, b1 - 0.02, yface + 0.1, z + ROW - 0.02, random.choice(B_MATS))


def wall_y(xface, sign, ya, yb, skip=None):
    for r in range(ROWS):
        z = r * ROW
        y = ya - (0.25 if r % 2 else 0.0)
        while y < yb:
            b0, b1 = max(y, ya), min(y + 0.5, yb)
            y += 0.5
            if skip and skip(b0, z):
                continue
            out = random.uniform(0.0, 0.04) * sign
            box("brick", min(xface, xface + out - 0.1 * sign), b0 + 0.02, z + 0.02,
                max(xface, xface + out - 0.1 * sign), b1 - 0.02, z + ROW - 0.02, random.choice(B_MATS))


box("wall_back_core", -0.7, D + 0.04, 0.0, W + 0.7, D + 0.7, H, M_MORTAR)
wall_x(D, -0.6, W + 0.6, skip=broken)
box("hole_dark", 12.2, D + 0.05, 0.3, 15.4, D + 0.68, H, M_VOID)
box("wall_left_core", -0.7, -0.7, 0.0, -0.06, D + 0.7, H, M_MORTAR)
wall_y(0.0, 1, -0.6, D + 0.05)
box("wall_right_core", W + 0.06, -0.7, 0.0, W + 0.7, D + 0.7, H, M_MORTAR)
wall_y(W, -1, -0.6, D + 0.05)
# 물 얼룩 줄기 · 벽 아래 이끼
M_STAIN = flat("stain", (0.05, 0.05, 0.05))
for i in range(9):
    x = random.uniform(0.3, 11.8)
    box("stain", x, D - 0.07, random.uniform(0.6, 1.4), x + random.uniform(0.08, 0.18), D - 0.06, H - 0.1, M_STAIN)
for i in range(30):
    x = random.uniform(-0.5, 12.0)
    box("wmoss", x, D - 0.08, 0.0, x + random.uniform(0.15, 0.5), D - 0.04, random.uniform(0.1, 0.45),
        random.choice(M_MOSS))
# 벽 위: 천장 나무 테 · 들보 끝
box("cap_back", -0.7, D + 0.04, H, W + 0.7, D + 0.75, H + 0.18, M_WOOD_D)
box("cap_left", -0.75, -0.8, H, -0.02, D + 0.75, H + 0.18, M_WOOD_D)
box("cap_right", W + 0.02, -0.8, H, W + 0.75, D + 0.75, H + 0.18, M_WOOD_D)
for x in range(0, W + 1, 2):
    box("joist_end", x - 0.12, D - 0.15, H - 0.25, x + 0.12, D + 0.1, H, M_WOOD_D)
box("front_lip", -0.75, -0.8, 0.0, W + 0.75, -0.06, 0.4, M_CAP)

# 높은 창 (감옥 위, 쇠창살) — 청록 달빛
M_WIN = flat("window_glow", (0.25, 0.9, 0.85), emit=14.0)
box("win_glow", 1.7, D + 0.06, 2.2, 3.1, D + 0.1, 2.75, M_WIN)
box("win_frame", 1.6, D - 0.06, 2.1, 3.2, D + 0.05, 2.2, M_CAP)
box("win_frame", 1.6, D - 0.06, 2.75, 3.2, D + 0.05, 2.85, M_CAP)
for k in range(5):
    x = 1.82 + k * 0.28
    box("win_bar", x - 0.025, D - 0.05, 2.2, x + 0.025, D + 0.02, 2.75, M_IRON)
plight("win_light", 2.4, D - 0.6, 2.5, (0.3, 1.0, 0.9), 220.0, radius=0.4)

# =====================================================================
# 횃불 (노랑)
# =====================================================================
TORCH = [(4.3, "b"), (7.0, "b"), (10.95, "b"), (6.0, "r"), (1.8, "l"), (7.5, "l")]
for i, (t, side) in enumerate(TORCH):
    if side == "b":
        px, py, lx, ly = t, D - 0.16, t, D - 0.55
    elif side == "r":
        px, py, lx, ly = W - 0.16, t, W - 0.55, t
    else:
        px, py, lx, ly = 0.16, t, 0.55, t
    box("torch_plate", px - 0.1, py - 0.04, 1.4, px + 0.1, py + 0.12, 1.75, M_IRON)
    cyl("torch_stick", px, py, 1.5, 2.0, 0.05, M_WOOD_D, verts=6)
    cyl("torch_cup", px, py, 1.9, 2.02, 0.09, M_IRON, verts=8)
    cone("torch_flame", px, py, 2.0, 2.4, 0.11, 0.0, M_FIRE, verts=6)
    ball("torch_core", px, py, 2.07, 0.06, M_FIRE_CORE, seg=6)
    plight(f"torch_light_{i}", lx, ly, 2.05, (1.0, 0.6, 0.2), 115.0, radius=0.15)

# =====================================================================
# 감옥 (왼쪽 위): 짚 · 사슬 · 수감자 3 · 뼈 · 양동이 · 핏자국
# =====================================================================
JX1, JY0 = 5.0, 3.0
M_BAR = flat("bars", (0.09, 0.09, 0.11), rough=0.35, metal=0.9)
M_STRAW = [mat(f"straw_{i}", jit((0.36, 0.27, 0.10), 0.2), grime=0.5, gscale=20) for i in range(3)]
for i in range(60):
    x = random.uniform(0.1, 4.6)
    y = random.uniform(3.3, 9.5)
    cbox("straw", x, y, 0.08, random.uniform(0.15, 0.4), 0.035, 0.02, random.choice(M_STRAW), rz=random.uniform(0, 3))
for (cx_, cy_, r_) in [(1.1, 8.6, 0.6), (3.7, 4.0, 0.5)]:
    cyl("strawbed", cx_, cy_, 0.0, 0.11, r_, mat("strawbed", (0.17, 0.12, 0.05), grime=0.6, gscale=18), verts=7)
M_BLOOD = flat("blood", (0.18, 0.01, 0.02), rough=0.2)
cyl("blood", 2.7, 6.2, 0.0, 0.086, 0.35, M_BLOOD, verts=9)
cyl("blood", 3.0, 6.5, 0.0, 0.086, 0.18, M_BLOOD, verts=7)
# 앞 창살 + 문
for i in range(27):
    x = 0.12 + i * 0.185
    if x > JX1:
        break
    box("bar", x - 0.03, JY0 - 0.03, 0.0, x + 0.03, JY0 + 0.03, 2.0, M_BAR)
for z0, z1 in [(1.92, 2.05), (1.0, 1.08), (0.0, 0.12)]:
    box("bar_rail", 0.0, JY0 - 0.06, z0, JX1, JY0 + 0.06, z1, M_BAR)
    box("bar_rail", JX1 - 0.06, JY0, z0, JX1 + 0.06, D, z1, M_BAR)
for i in range(40):
    y = JY0 + i * 0.185
    if y > D:
        break
    box("bar", JX1 - 0.03, y - 0.03, 0.0, JX1 + 0.03, y + 0.03, 2.0, M_BAR)
box("jail_post", JX1 - 0.1, JY0 - 0.1, 0.0, JX1 + 0.1, JY0 + 0.1, 2.15, M_IRON)
box("jail_door_frame", 3.0, JY0 - 0.08, 0.0, 3.08, JY0 + 0.08, 2.05, M_IRON)
box("jail_door_frame", 4.0, JY0 - 0.08, 0.0, 4.08, JY0 + 0.08, 2.05, M_IRON)
box("jail_lock", 3.82, JY0 - 0.16, 0.92, 4.0, JY0 - 0.04, 1.12, M_GOLD)
# 벽 사슬
M_CHAIN = flat("chain", (0.18, 0.18, 0.2), rough=0.35, metal=0.9)


def chain(x, y, z_top, n, dx=0.0, dy=0.0):
    for k in range(n):
        ball("chain", x + dx * k + (0.03 if k % 2 else -0.03), y + dy * k, z_top - k * 0.13, 0.045, M_CHAIN, seg=6,
             sx=0.7 if k % 2 else 1.0)


for cx_ in (0.9, 2.2, 3.6):
    box("shackle_plate", cx_ - 0.1, D - 0.06, 1.6, cx_ + 0.1, D, 1.8, M_IRON)
    chain(cx_, D - 0.08, 1.6, 7)
    box("shackle", cx_ - 0.12, D - 0.16, 0.66, cx_ + 0.12, D - 0.06, 0.74, M_IRON)

# =====================================================================
# 사람 (도형이지만 옷 · 머리 · 팔)
# =====================================================================
M_SKIN = mat("skin", (0.78, 0.58, 0.46), grime=0.15)
M_PALE = mat("pale", (0.92, 0.88, 0.88), grime=0.05)


def shadow(x, y, r):
    cyl("shadow", x, y, 0.086, 0.09, r, M_SHADOW, verts=14)


def prisoner_stand(x, y, cloth, hair):
    shadow(x, y, 0.34)
    mc = mat(f"rag_{cloth}", cloth, grime=0.7, gscale=12)
    cyl("pr_leg", x - 0.08, y, 0.08, 0.6, 0.07, mat("rag_pants", (0.22, 0.18, 0.14), grime=0.6))
    cyl("pr_leg", x + 0.08, y, 0.08, 0.6, 0.07, mat("rag_pants", (0.22, 0.18, 0.14), grime=0.6))
    cyl("pr_body", x, y, 0.55, 1.15, 0.2, mc, verts=8)
    # 팔은 위로 (사슬에 묶임)
    box("pr_arm", x - 0.28, y + 0.02, 1.0, x - 0.18, y + 0.12, 1.55, M_SKIN, ry=0.25)
    box("pr_arm", x + 0.18, y + 0.02, 1.0, x + 0.28, y + 0.12, 1.55, M_SKIN, ry=-0.25)
    ball("pr_head", x, y, 1.33, 0.16, M_SKIN, seg=10)
    ball("pr_hair", x, y + 0.04, 1.39, 0.165, mat(f"hair_{hair}", hair, grime=0.3), seg=10, sz=0.8)


def prisoner_sit(x, y, cloth, hair):
    shadow(x, y, 0.38)
    mc = mat(f"rag_{cloth}", cloth, grime=0.7, gscale=12)
    box("ps_knees", x - 0.2, y - 0.4, 0.08, x + 0.2, y - 0.05, 0.42, mat("rag_pants", (0.22, 0.18, 0.14)))
    cyl("ps_body", x, y + 0.05, 0.08, 0.75, 0.21, mc, verts=8)
    box("ps_arms", x - 0.22, y - 0.38, 0.38, x + 0.22, y - 0.25, 0.48, M_SKIN)
    ball("ps_head", x, y - 0.05, 0.88, 0.16, M_SKIN, seg=10)
    ball("ps_hair", x, y - 0.0, 0.94, 0.17, mat(f"hair_{hair}", hair, grime=0.3), seg=10, sz=0.8)


def prisoner_lie(x, y, cloth):
    shadow(x, y, 0.5)
    mc = mat(f"rag_{cloth}", cloth, grime=0.7, gscale=12)
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.18, depth=0.95, location=(x, y, 0.25),
                                        rotation=(0, math.radians(90), 0.2))
    o = bpy.context.active_object
    o.name = "pl_body"
    o.data.materials.append(mc)
    ball("pl_head", x - 0.62, y - 0.12, 0.25, 0.15, M_SKIN, seg=10)
    box("pl_blanket", x - 0.3, y - 0.25, 0.12, x + 0.55, y + 0.3, 0.42, mat("blanket", (0.25, 0.10, 0.08), grime=0.6),
        rz=0.2)


prisoner_stand(2.2, D - 0.55, (0.42, 0.30, 0.18), (0.18, 0.12, 0.08))
prisoner_sit(3.7, 6.3, (0.40, 0.42, 0.45), (0.45, 0.22, 0.08))
prisoner_lie(1.3, 4.5, (0.30, 0.33, 0.28))
box("bone", 0.5, 6.3, 0.08, 1.0, 6.38, 0.14, M_BONE, rz=0.6)
box("bone", 0.7, 6.0, 0.08, 1.05, 6.07, 0.13, M_BONE, rz=-0.4)
ball("skull", 0.45, 5.8, 0.18, 0.12, M_BONE, seg=8)
cyl("bucket", 4.5, 3.5, 0.08, 0.45, 0.17, M_WOOD, verts=10)
cyl("bucket_band", 4.5, 3.5, 0.33, 0.37, 0.175, M_IRON, verts=10)
cyl("bowl", 3.3, 3.5, 0.08, 0.15, 0.12, M_WOOD, verts=8)

# =====================================================================
# 책장 (감옥 오른쪽) · 연구 게시판 · 연구대 (관 뚜껑) · 양탄자 · 세바스
# =====================================================================
BOOK_COLS = [(0.45, 0.06, 0.05), (0.08, 0.25, 0.18), (0.10, 0.12, 0.30), (0.50, 0.38, 0.12), (0.28, 0.08, 0.25),
             (0.55, 0.50, 0.40)]
M_BOOKS = [mat(f"book_{i}", c, grime=0.3) for i, c in enumerate(BOOK_COLS)]
SX0, SX1 = 5.25, 6.75
box("shelf_back", SX0, D - 0.1, 0.0, SX1, D - 0.02, 2.3, M_WOOD_D)
box("shelf_side", SX0, D - 0.5, 0.0, SX0 + 0.08, D - 0.02, 2.3, M_WOOD)
box("shelf_side", SX1 - 0.08, D - 0.5, 0.0, SX1, D - 0.02, 2.3, M_WOOD)
for k, z in enumerate([0.05, 0.6, 1.15, 1.7, 2.25]):
    box("shelf_board", SX0, D - 0.5, z, SX1, D - 0.02, z + 0.06, M_WOOD)
    if z > 2.0:
        continue
    x = SX0 + 0.1
    while x < SX1 - 0.15:
        w = random.uniform(0.06, 0.13)
        hgt = random.uniform(0.3, 0.46)
        if random.random() < 0.12:
            # 병 · 해골 단지
            cyl("jar", x + 0.08, D - 0.28, z + 0.06, z + 0.3, 0.08,
                flat("jar_glow", (0.2, 0.9, 0.7), emit=2.5) if random.random() < 0.5 else M_BONE, verts=8)
            x += 0.2
            continue
        lean = random.uniform(-0.15, 0.15) if random.random() < 0.2 else 0.0
        box("book", x, D - 0.45, z + 0.06, x + w, D - 0.1, z + 0.06 + hgt, random.choice(M_BOOKS), ry=lean)
        x += w + 0.01

# 연구 게시판 (벽 위: 종이 · 붉은 실)
DX, DY = 8.5, D - 0.95
box("board", 7.4, D - 0.06, 1.35, 9.6, D - 0.01, 2.55, mat("cork", (0.35, 0.24, 0.13), grime=0.5, gscale=16))
box("board_frame", 7.33, D - 0.08, 1.3, 9.67, D - 0.04, 1.36, M_WOOD_D)
box("board_frame", 7.33, D - 0.08, 2.52, 9.67, D - 0.04, 2.6, M_WOOD_D)
pins = []
for i in range(9):
    px_ = random.uniform(7.6, 9.4)
    pz_ = random.uniform(1.5, 2.4)
    pins.append((px_, pz_))
    box("note", px_ - 0.13, D - 0.08, pz_ - 0.17, px_ + 0.13, D - 0.06, pz_ + 0.12, M_PAPER, ry=random.uniform(-0.2, 0.2))
    cbox("pin", px_, D - 0.1, pz_ + 0.08, 0.04, 0.03, 0.04, flat("pin", (0.8, 0.1, 0.1)))
M_STRING = flat("string", (0.75, 0.05, 0.06), emit=0.5)
for a, b in [(0, 3), (3, 5), (1, 6), (6, 8), (2, 4)]:
    (x0_, z0_), (x1_, z1_) = pins[a], pins[b]
    L = math.hypot(x1_ - x0_, z1_ - z0_)
    ang = math.atan2(z1_ - z0_, x1_ - x0_)
    cbox("string", (x0_ + x1_) / 2, D - 0.11, (z0_ + z1_) / 2 + 0.08, L, 0.01, 0.018, M_STRING, ry=-ang)

# 양탄자
M_RUG = mat("rug", (0.30, 0.04, 0.06), grime=0.4, gscale=10)
box("rug", 7.0, 6.2, 0.0, 10.0, 8.9, 0.095, M_RUG)
for (a, b) in [(6.35, 6.45), (8.65, 8.75)]:
    box("rug_stripe", 7.1, a, 0.0, 9.9, b, 0.1, M_GOLD)
for (a, b) in [(7.1, 7.2), (9.8, 9.9)]:
    box("rug_stripe", a, 6.35, 0.0, b, 8.75, 0.1, M_GOLD)
cbox("rug_dia", 8.5, 7.55, 0.1, 0.7, 0.7, 0.01, flat("rug_dia", (0.55, 0.40, 0.12)), rz=math.radians(45))
for k in range(12):
    box("rug_fringe", 7.05 + k * 0.25, 6.12, 0.0, 7.1 + k * 0.25, 6.22, 0.1, M_PAPER)

# 연구대 = 관 뚜껑 (육각 판) + 다리
M_LID = mat("coffin_lid", (0.24, 0.05, 0.06), rough=0.5, grime=0.35, wood=True)
lid_top = 0.92
box("lid", DX - 1.35, DY - 0.42, lid_top - 0.1, DX + 1.25, DY + 0.42, lid_top, M_LID)
for sgn in (-1, 1):
    cbox("lid_taper", DX - 1.42, DY + sgn * 0.27, lid_top - 0.05, 0.3, 0.22, 0.1, M_LID, rz=sgn * 0.6)
    cbox("lid_taper", DX + 1.3, DY + sgn * 0.3, lid_top - 0.05, 0.22, 0.18, 0.1, M_LID, rz=-sgn * 0.5)
box("lid_trim", DX - 1.35, DY - 0.45, lid_top - 0.02, DX + 1.25, DY - 0.4, lid_top + 0.02, M_GOLD)
box("lid_trim", DX - 1.35, DY + 0.4, lid_top - 0.02, DX + 1.25, DY + 0.45, lid_top + 0.02, M_GOLD)
box("lid_cross", DX + 0.75, DY - 0.05, lid_top, DX + 0.83, DY + 0.35, lid_top + 0.02, M_GOLD)
box("lid_cross", DX + 0.62, DY + 0.12, lid_top, DX + 0.96, DY + 0.2, lid_top + 0.02, M_GOLD)
for lx in (DX - 1.15, DX + 1.05):
    for ly in (DY - 0.32, DY + 0.32):
        box("desk_leg", lx - 0.07, ly - 0.07, 0.0, lx + 0.07, ly + 0.07, lid_top - 0.1, M_WOOD_D)
box("desk_brace", DX - 1.15, DY - 0.03, 0.25, DX + 1.05, DY + 0.03, 0.32, M_WOOD_D)
# 책상 위
T = lid_top
box("open_book", DX - 1.1, DY - 0.3, T, DX - 0.55, DY + 0.05, T + 0.04, M_PAPER, rz=0.1)
box("open_book_spine", DX - 0.85, DY - 0.32, T, DX - 0.8, DY + 0.07, T + 0.05, M_BOOKS[0], rz=0.1)
for k in range(3):
    box("stack_book", DX - 0.45, DY + 0.05, T + k * 0.07, DX - 0.1, DY + 0.33, T + k * 0.07 + 0.065,
        M_BOOKS[(k + 2) % len(M_BOOKS)], rz=random.uniform(-0.15, 0.15))
cyl("flask", DX + 0.15, DY + 0.18, T, T + 0.16, 0.09, flat("potion_g", (0.2, 0.95, 0.55), emit=5.0), verts=8)
cyl("flask_neck", DX + 0.15, DY + 0.18, T + 0.16, T + 0.28, 0.03, flat("glass", (0.5, 0.6, 0.6), rough=0.1), verts=6)
cyl("flask2", DX + 0.42, DY + 0.25, T, T + 0.2, 0.05, flat("potion_p", (0.75, 0.25, 1.0), emit=5.0), verts=8)
box("sinew", DX + 0.25, DY - 0.32, T, DX + 0.65, DY - 0.2, T + 0.03, mat("sinew", (0.55, 0.22, 0.2), grime=0.3))
ball("skull_desk", DX + 1.0, DY + 0.15, T + 0.12, 0.12, M_BONE, seg=8)
cyl("candle", DX + 1.0, DY + 0.15, T + 0.22, T + 0.38, 0.03, flat("wax", (0.92, 0.88, 0.75)), verts=6)
cone("candle_fl", DX + 1.0, DY + 0.15, T + 0.38, T + 0.48, 0.03, 0.0, M_FIRE, verts=5)
plight("candle_light", DX + 0.95, DY - 0.2, T + 0.6, (1.0, 0.62, 0.3), 22.0, radius=0.05)
plight("flask_light", DX + 0.25, DY - 0.15, T + 0.35, (0.2, 1.0, 0.6), 6.0, radius=0.05)
# 의자
box("chair_seat", DX - 0.32, DY - 1.0, 0.45, DX + 0.28, DY - 0.5, 0.52, M_WOOD)
box("chair_back", DX - 0.32, DY - 1.06, 0.45, DX + 0.28, DY - 0.98, 1.05, M_WOOD)
for lx in (DX - 0.28, DX + 0.24):
    for ly in (DY - 0.96, DY - 0.54):
        box("chair_leg", lx - 0.03, ly - 0.03, 0.0, lx + 0.03, ly + 0.03, 0.45, M_WOOD_D)
# 관 몸통 (벽에 기대 세움, 뚜껑 없음 = 안쪽 빨간 천이 보임)
cb = box("coffin_body", 10.15, D - 0.5, 0.0, 10.85, D - 0.18, 2.0, mat("coffin_body", (0.13, 0.03, 0.04), wood=True),
         rx=-0.1)
box("coffin_inner", 10.25, D - 0.56, 0.12, 10.75, D - 0.5, 1.88, flat("coffin_silk", (0.45, 0.02, 0.05), rough=0.3),
    rx=-0.1)


# 세바스 (연미복 · 회색 머리 · 수염 · 책)
def sebas(x, y):
    shadow(x, y, 0.36)
    M_SUIT = mat("suit", (0.035, 0.035, 0.05), grime=0.2)
    cyl("sb_leg", x - 0.08, y, 0.08, 0.7, 0.075, M_SUIT, verts=8)
    cyl("sb_leg", x + 0.08, y, 0.08, 0.7, 0.075, M_SUIT, verts=8)
    cyl("sb_coat", x, y, 0.62, 1.3, 0.2, M_SUIT, verts=10)
    box("sb_tail", x - 0.14, y + 0.08, 0.35, x + 0.14, y + 0.2, 0.75, M_SUIT)
    box("sb_shirt", x - 0.07, y - 0.21, 0.95, x + 0.07, y - 0.15, 1.3, flat("shirt", (0.9, 0.9, 0.88)))
    box("sb_tie", x - 0.04, y - 0.23, 1.2, x + 0.04, y - 0.2, 1.27, flat("tie", (0.5, 0.05, 0.08)))
    box("sb_arm", x - 0.29, y - 0.15, 0.95, x - 0.19, y + 0.05, 1.28, M_SUIT, rx=0.6)
    box("sb_arm", x + 0.19, y - 0.15, 0.95, x + 0.29, y + 0.05, 1.28, M_SUIT, rx=0.6)
    box("sb_book", x - 0.2, y - 0.42, 1.0, x + 0.2, y - 0.3, 1.18, M_BOOKS[2], rx=0.5)
    box("sb_glove", x - 0.25, y - 0.4, 1.0, x - 0.17, y - 0.32, 1.08, flat("glove", (0.95, 0.95, 0.95)))
    box("sb_glove", x + 0.17, y - 0.4, 1.0, x + 0.25, y - 0.32, 1.08, flat("glove", (0.95, 0.95, 0.95)))
    ball("sb_head", x, y, 1.48, 0.16, M_PALE, seg=10)
    ball("sb_hair", x, y + 0.05, 1.55, 0.165, mat("grey_hair", (0.62, 0.62, 0.66), grime=0.2), seg=10, sz=0.7)
    box("sb_mous", x - 0.09, y - 0.17, 1.4, x + 0.09, y - 0.13, 1.44, flat("grey_hair_f", (0.7, 0.7, 0.72)))


sebas(DX + 0.55, DY - 1.05)

# 연금 선반 (관 몸통 오른쪽, 청록 · 보라 병)
box("alch_shelf", 11.0, D - 0.45, 0.0, 12.05, D - 0.05, 1.6, M_WOOD_D)
for z in (0.55, 1.05, 1.55):
    box("alch_board", 11.0, D - 0.5, z, 12.05, D - 0.05, z + 0.05, M_WOOD)
    for k in range(4):
        c = random.choice([(0.2, 0.95, 0.8), (0.7, 0.3, 1.0), (0.95, 0.75, 0.2), (0.3, 0.9, 0.4)])
        r = random.uniform(0.05, 0.08)
        cyl("alch_bottle", 11.15 + k * 0.25, D - 0.27, z + 0.05, z + 0.05 + random.uniform(0.15, 0.3), r,
            flat(f"potion_{c}", c, emit=4.0), verts=8)
plight("alch_light", 11.5, D - 0.9, 1.2, (0.35, 1.0, 0.85), 18.0, radius=0.2)
# 말린 약초 (천장에 매달림)
for k in range(5):
    x = 10.9 + k * 0.28
    box("herb_string", x - 0.005, D - 0.3, 2.3, x + 0.005, D - 0.28, H, M_WOOD_D)
    cone("herb", x, D - 0.29, 2.0, 2.3, 0.0, 0.08, mat("herb", jit((0.15, 0.25, 0.08), 0.3), grime=0.5), verts=6)

# =====================================================================
# 무너진 벽 · 잔해 (보라 빛)
# =====================================================================
M_ROCK = [mat(f"rock_{i}", jit((0.20, 0.19, 0.23), 0.25), grime=0.6, gscale=10) for i in range(4)]
for i in range(30):
    x = random.uniform(12.25, 15.6)
    y = random.uniform(7.8, 9.9)
    r = random.uniform(0.12, 0.36)
    o = ball("rubble", x, y, r * 0.45, r, random.choice(M_ROCK), seg=6,
             sy=random.uniform(0.7, 1.1), sz=random.uniform(0.5, 0.8))
    o.rotation_euler = (random.random(), random.random(), random.random())
for i in range(16):
    x = random.uniform(11.9, 15.6)
    y = random.uniform(6.8, 9.8)
    cbox("rubble_brick", x, y, 0.12, 0.45, 0.22, 0.22, random.choice(B_MATS),
         rz=random.uniform(0, 3), rx=random.uniform(-0.4, 0.4))
box("plank_fallen", 12.4, 7.3, 0.05, 14.7, 7.55, 0.16, M_WOOD, rz=0.35)
box("plank_fallen", 13.6, 8.2, 0.1, 15.3, 8.42, 0.5, M_WOOD, rz=-0.5, ry=0.3)
M_PURPLE = flat("crack_glow", (0.55, 0.2, 1.0), emit=3.0)
box("hole_glow", 13.2, D + 0.55, 0.3, 14.6, D + 0.6, 1.2, M_PURPLE)
plight("crack_light", 13.9, D - 0.3, 1.0, (0.55, 0.25, 1.0), 140.0, radius=0.5)
# 벽 틈 거미줄 대신 매달린 사슬
for x in (12.6, 15.0):
    chain(x, D - 0.4, H - 0.1, 8)

# =====================================================================
# 계단 (오른쪽 아래, 안쪽으로 올라감 = 영주 집)
# =====================================================================
ST0, ST1 = 13.0, W - 0.02
M_STEP = [mat(f"step_{i}", jit((0.24, 0.21, 0.20), 0.12), grime=0.5) for i in range(3)]
M_EDGE = mat("step_edge", (0.34, 0.29, 0.25), grime=0.4)
for i in range(7):
    y0 = 0.1 + i * 0.45
    z = 0.22 + i * 0.27
    box("step", ST0, y0, 0.0, ST1, 4.0, z, M_STEP[i % 3])
    box("step_edge", ST0, y0, z - 0.04, ST1, y0 + 0.06, z + 0.012, M_EDGE)
box("stair_passage", ST0, 3.25, 2.1, ST1, 4.05, 3.0, M_VOID)
box("stair_arch", ST0 - 0.3, 3.1, 0.0, ST0, 4.05, H, M_CAP)
box("stair_arch_top", ST0 - 0.3, 3.1, 2.75, ST1, 3.3, H, M_WOOD_D)
box("stair_side", ST0 - 0.22, 0.1, 0.0, ST0, 3.1, 0.55, M_CAP)
for k in range(4):
    y = 0.4 + k * 0.85
    box("rail_post", ST0 - 0.14, y - 0.04, 0.55, ST0 - 0.06, y + 0.04, 0.55 + 0.35 + k * 0.33, M_IRON)
box("rail_top", ST0 - 0.15, 0.3, 0.95, ST0 - 0.05, 3.1, 1.05, M_IRON, rx=math.atan(1.0 / 2.6))
plight("stair_glow", 14.5, 3.4, 2.5, (1.0, 0.7, 0.4), 90.0, radius=0.3)
cyl("stair_candle", 13.25, 0.35, 0.55, 0.72, 0.035, flat("wax", (0.92, 0.88, 0.75)), verts=6)
cone("stair_candle_fl", 13.25, 0.35, 0.72, 0.82, 0.03, 0.0, M_FIRE, verts=5)
plight("stair_candle_l", 13.3, 0.1, 0.95, (1.0, 0.6, 0.3), 12.0, radius=0.05)

# =====================================================================
# 소품: 통 · 상자 · 자루 · 포도주 시렁 · 쥐
# =====================================================================
for (bx, by) in [(5.9, 0.55), (6.62, 0.5), (6.25, 1.05), (0.55, 0.55)]:
    cyl("barrel", bx, by, 0.05, 0.9, 0.32, M_WOOD, verts=14)
    for z in (0.18, 0.7):
        cyl("barrel_band", bx, by, z, z + 0.06, 0.33, M_IRON, verts=14)
    cyl("barrel_lid", bx, by, 0.9, 0.92, 0.29, M_WOOD_D, verts=14)
M_CRATE = mat("crate", (0.34, 0.21, 0.10), wood=True)
for (x0_, y0_, s, z0_) in [(10.5, 0.25, 0.8, 0.0), (10.65, 0.4, 0.55, 0.8), (11.4, 0.3, 0.6, 0.0), (1.3, 0.25, 0.65, 0.0)]:
    box("crate", x0_, y0_, z0_, x0_ + s, y0_ + s, z0_ + s, M_CRATE)
    box("crate_slat", x0_ - 0.01, y0_ - 0.02, z0_ + s * 0.45, x0_ + s + 0.01, y0_ + 0.01, z0_ + s * 0.55, M_WOOD_D)
    box("crate_slat", x0_ - 0.01, y0_ - 0.02, z0_, x0_ + s * 0.12, y0_ + 0.01, z0_ + s, M_WOOD_D)
    box("crate_slat", x0_ + s * 0.88, y0_ - 0.02, z0_, x0_ + s + 0.01, y0_ + 0.01, z0_ + s, M_WOOD_D)
M_SACK = mat("sack", (0.45, 0.38, 0.25), grime=0.6, gscale=14)
for (sx_, sy_) in [(2.4, 0.45), (2.85, 0.55), (2.6, 0.95)]:
    ball("sack", sx_, sy_, 0.28, 0.3, M_SACK, seg=10, sz=0.95)
    cyl("sack_tie", sx_, sy_, 0.52, 0.62, 0.08, M_SACK, verts=6)
# 포도주 시렁 (「약용 포도주 저장고」)
box("wine_rack", 3.6, 0.05, 0.0, 5.0, 0.55, 1.3, M_WOOD_D)
for r_ in range(3):
    for c_ in range(4):
        bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.07, depth=0.5,
                                            location=(3.78 + c_ * 0.32, 0.3, 0.25 + r_ * 0.4), rotation=(math.radians(90), 0, 0))
        o = bpy.context.active_object
        o.name = "wine_bottle"
        o.data.materials.append(flat("bottle", (0.20, 0.02, 0.05), rough=0.1))
# 쥐
M_RAT = mat("rat", (0.22, 0.2, 0.2), grime=0.2)
for (rx_, ry_) in [(5.6, 4.2), (12.2, 5.1)]:
    ball("rat", rx_, ry_, 0.15, 0.12, M_RAT, seg=8, sx=1.6, sz=0.8)
    box("rat_tail", rx_ + 0.15, ry_ - 0.01, 0.09, rx_ + 0.45, ry_ + 0.01, 0.11, flat("tail", (0.6, 0.4, 0.4)), rz=0.3)

# 미라벨 (흰 머리 · 붉은 드레스 · 리본 · 빨간 눈)
MX, MY = 11.2, 4.4
shadow(MX, MY, 0.5)
plight("mira_key", MX - 0.6, MY - 1.2, 1.6, (1.0, 0.75, 0.6), 18.0, radius=0.3)
M_DRESS = mat("dress", (0.50, 0.03, 0.07), grime=0.25)
M_DRESS_D = flat("dress_d", (0.06, 0.01, 0.02))
cone("mi_skirt", MX, MY, 0.08, 0.8, 0.42, 0.15, M_DRESS, verts=14)
cyl("mi_hem", MX, MY, 0.08, 0.15, 0.43, M_DRESS_D, verts=14)
cyl("mi_body", MX, MY, 0.78, 1.1, 0.14, M_DRESS_D, verts=10)
box("mi_collar", MX - 0.12, MY - 0.15, 1.05, MX + 0.12, MY - 0.1, 1.12, flat("lace", (0.95, 0.93, 0.92)))
box("mi_arm", MX - 0.24, MY - 0.06, 0.75, MX - 0.14, MY + 0.04, 1.08, M_DRESS_D, ry=0.15)
box("mi_arm", MX + 0.14, MY - 0.06, 0.75, MX + 0.24, MY + 0.04, 1.08, M_DRESS_D, ry=-0.15)
ball("mi_head", MX, MY, 1.3, 0.17, M_PALE, seg=12)
M_HAIR_W = mat("hair_white", (0.93, 0.93, 0.97), grime=0.08)
ball("mi_hair", MX, MY + 0.05, 1.35, 0.19, M_HAIR_W, seg=12, sz=0.9)
box("mi_hair_long", MX - 0.21, MY + 0.06, 0.55, MX + 0.21, MY + 0.2, 1.36, M_HAIR_W)
box("mi_bangs", MX - 0.16, MY - 0.17, 1.38, MX + 0.16, MY - 0.08, 1.48, M_HAIR_W)
for s in (-1, 1):
    cbox("mi_bow", MX + s * 0.12, MY + 0.02, 1.55, 0.14, 0.05, 0.1, flat("bow", (0.6, 0.02, 0.06)), ry=s * 0.4)
for ex in (MX - 0.065, MX + 0.065):
    cbox("mi_eye", ex, MY - 0.165, 1.3, 0.05, 0.02, 0.035, flat("eye", (1.0, 0.05, 0.08), emit=10.0))

# =====================================================================
# 앞쪽 실루엣 (천장 들보 · 매달린 사슬 · 랜턴) — 참고 그림의 앞 가림 구도
# =====================================================================
M_BEAM = flat("beam", (0.03, 0.025, 0.03))
box("beam_front", -0.8, -1.8, 0.0, W + 0.8, -1.3, 0.55, M_BEAM)
for x in (2.0, 7.5, 13.0):
    box("beam_front_post", x - 0.15, -1.7, 0.55, x + 0.15, -1.4, 0.75, M_BEAM)
box("beam_top", -0.8, 8.2, 3.95, W + 0.8, 8.55, 4.25, M_BEAM)
for x in (3.5, 9.0, 14.5):
    box("beam_top_cross", x - 0.18, 7.9, 3.95, x + 0.18, D + 0.7, 4.25, M_BEAM)
for x, n in ((1.2, 6), (5.8, 4), (11.8, 5)):
    chain(x, 8.38, 3.9, n)
# 매달린 랜턴 (노랑)
LX_, LY_ = 6.7, 8.38
chain(LX_, LY_, 3.9, 4)
box("lantern_cage", LX_ - 0.13, LY_ - 0.13, 3.05, LX_ + 0.13, LY_ + 0.13, 3.38, M_IRON)
box("lantern_glow", LX_ - 0.1, LY_ - 0.14, 3.09, LX_ + 0.1, LY_ + 0.14, 3.34, flat("lantern", (1.0, 0.8, 0.35), emit=12.0))
plight("lantern_light", LX_, LY_ - 0.25, 3.0, (1.0, 0.72, 0.3), 60.0, radius=0.1)

# =====================================================================
# 바닥 보라 마법진 (연구 흔적) · 안개
# =====================================================================
M_RUNE = flat("rune", (0.5, 0.15, 1.0), emit=1.0)
RX, RY, RR = 8.3, 3.6, 1.05
for k in range(32):
    a = k / 32 * math.tau
    if k % 4 == 3:
        continue
    cbox("rune", RX + RR * math.cos(a), RY + RR * math.sin(a), 0.09, 0.2, 0.035, 0.008, M_RUNE, rz=a + math.pi / 2)
for k in range(0):
    a = k / 5 * math.tau + 0.3
    b = (k + 2) / 5 * math.tau + 0.3
    x0_, y0_ = RX + RR * 0.85 * math.cos(a), RY + RR * 0.85 * math.sin(a)
    x1_, y1_ = RX + RR * 0.85 * math.cos(b), RY + RR * 0.85 * math.sin(b)
    cbox("rune", (x0_ + x1_) / 2, (y0_ + y1_) / 2, 0.09, math.hypot(x1_ - x0_, y1_ - y0_), 0.025, 0.008, M_RUNE,
         rz=math.atan2(y1_ - y0_, x1_ - x0_))
plight("rune_light", RX, RY, 0.4, (0.6, 0.3, 1.0), 25.0, radius=0.8)

vol = bpy.data.materials.new("haze")
vol.use_nodes = True
vn = vol.node_tree.nodes
vn.remove(vn.get("Principled BSDF"))
pv = vn.new("ShaderNodeVolumePrincipled")
pv.inputs["Density"].default_value = 0.035
pv.inputs["Color"].default_value = (0.6, 0.7, 1.0, 1)
vol.node_tree.links.new(pv.outputs["Volume"], vn.get("Material Output").inputs["Volume"])
haze = box("haze", -0.5, -0.5, 0.0, W + 0.5, D, 3.2, vol)

# 같은 종류는 하나로 합침 (외곽선이 칸마다 생기지 않게 · 빠르게)
for p in ["fl_", "brick", "moss", "wmoss", "straw", "bar", "chain", "stain", "rune", "book", "note", "pin", "string",
          "rubble", "step", "paper", "rug_", "herb", "wine_bottle", "joist", "win_"]:
    join(p)

# =====================================================================
# 빛 · 세계 · 카메라
# =====================================================================
world = bpy.data.worlds.new("cellar_world")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.03, 0.035, 0.11, 1.0)
bg.inputs["Strength"].default_value = 1.0
scene.world = world
sun_d = bpy.data.lights.new("cold_fill", "SUN")
sun_d.color = (0.5, 0.45, 1.0)
sun_d.energy = 0.25
sun = bpy.data.objects.new("cold_fill", sun_d)
sun.rotation_euler = (math.radians(30), 0, math.radians(210))
scene.collection.objects.link(sun)

cam_d = bpy.data.cameras.new("cam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 17.0
cam = bpy.data.objects.new("cam", cam_d)
tilt = math.radians(50)
dist = 40.0
cx, cy, cz = W / 2, D / 2 - 0.3, H / 2
cam.location = (cx, cy - dist * math.sin(tilt), cz + dist * math.cos(tilt))
cam.rotation_euler = (tilt, 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam

scene.render.engine = "CYCLES"
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.cycles.filter_width = 0.01
scene.cycles.max_bounces = 4
scene.render.resolution_x = RES_X
scene.render.resolution_y = RES_Y
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.view_settings.exposure = 0.12
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGB"
scene.render.image_settings.color_depth = "8"

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "cellar_v2.blend"))

low_path = os.path.join(OUT, "cellar_v2_lowres.png")
scene.render.filepath = low_path
bpy.ops.render.render(write_still=True)

# =====================================================================
# 깊이 · 물체 번호 한 장 더 (외곽선용): 빨강 = 카메라 거리, 초록 = 물체 번호
# =====================================================================
haze.hide_render = True
ov = bpy.data.materials.new("depth_id")
ov.use_nodes = True
on = ov.node_tree.nodes
ol = ov.node_tree.links
on.remove(on.get("Principled BSDF"))
camd = on.new("ShaderNodeCameraData")
div = on.new("ShaderNodeMath")
div.operation = "DIVIDE"
div.inputs[1].default_value = 70.0
ol.new(camd.outputs["View Z Depth"], div.inputs[0])
oi = on.new("ShaderNodeObjectInfo")
comb = on.new("ShaderNodeCombineColor")
ol.new(div.outputs[0], comb.inputs[0])
ol.new(oi.outputs["Random"], comb.inputs[1])
em = on.new("ShaderNodeEmission")
ol.new(comb.outputs[0], em.inputs["Color"])
ol.new(em.outputs[0], on.get("Material Output").inputs["Surface"])
scene.view_layers[0].material_override = ov
bg.inputs["Color"].default_value = (1, 1, 1, 1)
scene.cycles.samples = 1
scene.cycles.use_denoising = False
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.0
scene.render.image_settings.color_depth = "16"
id_path = os.path.join(OUT, "_depth_id.png")
scene.render.filepath = id_path
bpy.ops.render.render(write_still=True)


# =====================================================================
# 후처리: 외곽선 (앞 물체 쪽 픽셀을 어둡게) → 팔레트 (k-평균) → 최근접 확대
# =====================================================================
def load(path):
    im = bpy.data.images.load(path)
    w, h = im.size
    a = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
    return a, w, h


col, w, h = load(low_path)
did, _, _ = load(id_path)
depth = did[:, :, 0]
oid = did[:, :, 1]
rgb = col[:, :, :3].copy()

edge = np.zeros((h, w), dtype=bool)
for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
    qd = np.roll(depth, (dy, dx), axis=(0, 1))
    qi = np.roll(oid, (dy, dx), axis=(0, 1))
    differ = (np.abs(oid - qi) > 0.002) | (np.abs(depth - qd) > 0.012)
    edge |= differ & (depth < qd - 0.0005)
edge[0, :] = edge[-1, :] = False
edge[:, 0] = edge[:, -1] = False
# 빛나는 것 (불 · 병)은 외곽선을 덜
lum = rgb.mean(axis=2)
bright = lum > 0.75
line = rgb * 0.32 + np.array([0.01, 0.0, 0.03], dtype=np.float32)
rgb = np.where((edge & ~bright)[:, :, None], line, rgb)

# 그림자는 푸르게, 밝은 곳은 그대로
lum = rgb.mean(axis=2, keepdims=True)
t = np.clip((0.3 - lum) / 0.3, 0, 1) * 0.35
rgb = rgb * (1 - t) + rgb * np.array([0.8, 0.9, 1.35], dtype=np.float32) * t
# 비네트
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
d2 = ((xx / w - 0.5) / 0.68) ** 2 + ((yy / h - 0.5) / 0.62) ** 2
rgb = np.clip(rgb * np.clip(1.12 - d2, 0.45, 1.0)[:, :, None], 0, 1)

# k-평균 팔레트
flatpx = rgb.reshape(-1, 3)
rng = np.random.default_rng(3)
cent = flatpx[rng.choice(len(flatpx), PALETTE, replace=False)].copy()
for it in range(12):
    dist2 = ((flatpx[:, None, :] - cent[None, :, :]) ** 2).sum(axis=2)
    lab = dist2.argmin(axis=1)
    for k in range(PALETTE):
        sel = flatpx[lab == k]
        if len(sel):
            cent[k] = sel.mean(axis=0)
rgb = cent[lab].reshape(h, w, 3)

outpx = np.ones((h, w, 4), dtype=np.float32)
outpx[:, :, :3] = rgb
big = np.repeat(np.repeat(outpx, UPSCALE, axis=0), UPSCALE, axis=1)
img = bpy.data.images.new("cellar_v2_pixel", w * UPSCALE, h * UPSCALE, alpha=False)
img.pixels[:] = big.ravel()
img.filepath_raw = os.path.join(OUT, "cellar_v2_pixel.png")
img.file_format = "PNG"
img.save()
os.remove(id_path)
print("DONE", w, h, "edges", int(edge.sum()))


