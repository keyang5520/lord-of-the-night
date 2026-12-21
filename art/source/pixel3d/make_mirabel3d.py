# 미라벨 3D 로우폴리 인형 → 도트 8방향 스프라이트
# 실행: blender --background --factory-startup --python make_mirabel3d.py
# 결과: mirabel3d_<방향>.png (52x52, 투명 배경) · mirabel3d_sheet_x5.png (미리보기) · compare_pixellab_x5.png (위 PixelLab, 아래 블렌더) · mirabel3d.blend
#
# 방식: 한 번 렌더에 (재질 번호 · 빛 세기 · 깊이)를 담아 EXR로 받고,
#       재질마다 3단 색 (어두움 · 중간 · 밝음)을 골라 칠한 뒤 외곽선을 그림.
#       빛은 카메라 기준 왼쪽 위 앞 고정, 캐릭터만 45도씩 돌림.

import bpy
import bmesh
import math
import os

import numpy as np

OUT = os.path.dirname(os.path.abspath(__file__))
FRAME = 52            # 한 칸 크기 (픽셀, PixelLab 판과 같게)
KEY_PX = 40           # 목표 키 (픽셀, 바보털 빼고)
UPSCALE = 5
ELEV = 25.0           # 카메라 내려다보는 각도 (도)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

root = bpy.data.objects.new("mirabel", None)
scene.collection.objects.link(root)

# ---------------------------------------------------------------------
# 재질 번호 (pass_index) · 팔레트 (어두움, 중간, 밝음)
# ---------------------------------------------------------------------
SKIN, HAIR, DRESS, SHAWL, EYE, SHOE, TRIM, GOLD, PATTERN = 1, 2, 3, 4, 5, 6, 7, 8, 9


def hx(s):
    s = s.lstrip("#")
    return [int(s[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]


PAL = {
    SKIN: ["#c58e8a", "#efc5b6", "#fde4d8"],
    HAIR: ["#5d5f75", "#9a9cb1", "#cfd1de", "#f3f4f9"],   # 머리만 4단 (윤기)
    DRESS: ["#140e13", "#261b22", "#3d2d36"],
    SHAWL: ["#46101b", "#7a1b27", "#a9343b"],
    EYE: ["#5a0c1c", "#d0203a", "#ff5a5a"],              # 위 줄 · 눈동자 · 반짝임
    GOLD: ["#8a4a1c", "#c9822e", "#efc062"],
    PATTERN: ["#a0402a", "#c86a32", "#e09a48"],          # 숄 무늬 (금빛 자수)
    SHOE: ["#0f0a0d", "#1e161b", "#33262e"],
    TRIM: ["#7a1b27", "#9a2a30", "#c2493f"],
}
OUTLINE = hx("#120a12")


# ---------------------------------------------------------------------
# 모양 도우미
# ---------------------------------------------------------------------
def link(ob, idx, smooth=True):
    scene.collection.objects.link(ob)
    ob.parent = root
    ob.pass_index = idx
    if smooth and ob.type == "MESH":
        for p in ob.data.polygons:
            p.use_smooth = True
    return ob


def from_bm(name, bm, idx, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return link(bpy.data.objects.new(name, me), idx, smooth)


def ball(name, x, y, z, r, idx, sx=1.0, sy=1.0, sz=1.0, seg=16):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2 + 2, radius=r)
    for v in bm.verts:
        v.co.x = v.co.x * sx + x
        v.co.y = v.co.y * sy + y
        v.co.z = v.co.z * sz + z
    return from_bm(name, bm, idx)


def cone(name, x, y, z0, z1, r0, r1, idx, seg=16, sy=1.0):
    bm = bmesh.new()
    rings = []
    for z, r in ((z0, r0), (z1, r1)):
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            ring.append(bm.verts.new((x + r * math.cos(a), y + r * math.sin(a) * sy, z)))
        rings.append(ring)
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    if r0 > 0:
        bm.faces.new(list(reversed(rings[0])))
    if r1 > 0:
        bm.faces.new(rings[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return from_bm(name, bm, idx)


def limb(name, p0, p1, r0, r1, idx, seg=10):
    """p0 → p1 사이 원뿔대 (팔 · 머리카락 가닥)."""
    import mathutils
    a = mathutils.Vector(p0)
    b = mathutils.Vector(p1)
    d = b - a
    q = mathutils.Vector((0, 0, 1)).rotation_difference(d.normalized())
    ob = cone(name, 0, 0, 0, d.length, r0, r1, idx, seg)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = q
    ob.location = a
    return ob


def slab(name, z0, z1, w0, d0, c0, w1, d1, c1, idx, x=0.0, smooth=False):
    """아래 (z0: 폭 w0, 두께 d0, 중심 y c0) → 위 (z1) 납작한 기둥. 뒷머리 · 옆머리."""
    bm = bmesh.new()
    v = []
    for z, w, d, c in ((z0, w0, d0, c0), (z1, w1, d1, c1)):
        for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            v.append(bm.verts.new((x + sx * w / 2, c + sy * d / 2, z)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((v[i], v[j], v[j + 4], v[i + 4]))
    bm.faces.new((v[3], v[2], v[1], v[0]))
    bm.faces.new((v[4], v[5], v[6], v[7]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    ob = from_bm(name, bm, idx, smooth)
    if smooth:
        sub = ob.modifiers.new("sub", "SUBSURF")
        sub.levels = sub.render_levels = 1
    return ob


# ---------------------------------------------------------------------
# 인형 (Z 위, 얼굴은 -Y 쪽, 키 약 1.25)
# ---------------------------------------------------------------------
# ---------------------------------------------------------------------
# 인형 (Z 위, 얼굴은 -Y 쪽). v2: 머리를 키우고 (2.5등신) 다리 · 부츠가 보이게
# ---------------------------------------------------------------------
# 부츠 · 다리 · 치마 · 몸
for s in (-1, 1):
    ball("boot_%d" % s, s * 0.058, -0.025, 0.035, 0.048, SHOE, sy=1.45, sz=0.75)
    cone("leg_%d" % s, s * 0.055, 0, 0.04, 0.2, 0.036, 0.04, SHOE, seg=8)
cone("skirt", 0, 0, 0.17, 0.52, 0.215, 0.11, DRESS, seg=20)
cone("skirt_hem", 0, 0, 0.155, 0.19, 0.225, 0.217, SHOE, seg=20)
ball("torso", 0, 0, 0.57, 0.115, DRESS, sy=0.85, sz=1.1)
cone("neck", 0, 0, 0.64, 0.74, 0.042, 0.04, SKIN, seg=10)
ball("collar", 0, -0.01, 0.66, 0.08, SKIN, sy=0.6, sz=0.32)

# 팔짱: 숄이 팔을 덮으므로 위팔은 숄 색, 팔뚝은 옷 색, 손은 크게
for s in (-1, 1):
    limb("upper_arm_%d" % s, (s * 0.14, 0.0, 0.66), (s * 0.16, -0.08, 0.52), 0.05, 0.048, SHAWL)
    ball("hand_%d" % s, s * 0.105, -0.16, 0.56, 0.04, SKIN)
limb("fore_arms", (-0.19, -0.10, 0.53), (0.19, -0.10, 0.53), 0.058, 0.058, DRESS)
for s in (-1, 1):
    ball("cuff_%d" % s, s * 0.17, -0.11, 0.53, 0.066, SHAWL, sx=0.6)

# 숄: 어깨에서 등 · 옆을 덮고 앞은 열림, 아래 끝에 금실 띠 + 술
seg = 24
bm = bmesh.new()
rings = []
open_half = math.radians(46)
SHAWL_RING = ((0.27, 0.29), (0.5, 0.235), (0.71, 0.15))
for z, r in SHAWL_RING:
    ring = []
    for i in range(seg + 1):
        a = -math.pi / 2 + open_half + (2 * math.pi - 2 * open_half) * i / seg
        ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a) * 0.95 + 0.01, z)))
    rings.append(ring)
for k in range(len(rings) - 1):
    for i in range(seg):
        bm.faces.new((rings[k][i], rings[k][i + 1], rings[k + 1][i + 1], rings[k + 1][i]))
shawl = from_bm("shawl", bm, SHAWL)
sol = shawl.modifiers.new("thick", "SOLIDIFY")
sol.thickness = 0.025
sol.offset = 1.0
# 금실 띠 (숄 아래 끝)
bm = bmesh.new()
rings = []
for z, r in ((0.27, 0.302), (0.31, 0.293)):
    ring = []
    for i in range(seg + 1):
        a = -math.pi / 2 + open_half + (2 * math.pi - 2 * open_half) * i / seg
        ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a) * 0.95 + 0.01, z)))
    rings.append(ring)
for i in range(seg):
    bm.faces.new((rings[0][i], rings[0][i + 1], rings[1][i + 1], rings[1][i]))
band = from_bm("shawl_gold", bm, GOLD)
band.modifiers.new("thick", "SOLIDIFY").thickness = 0.01
for i in range(0, seg + 1, 3):
    a = -math.pi / 2 + open_half + (2 * math.pi - 2 * open_half) * i / seg
    ball("tassel_%d" % i, 0.302 * math.cos(a), 0.302 * math.sin(a) * 0.95 + 0.01, 0.24, 0.022,
         TRIM, sz=1.7, seg=8)

# 머리 · 얼굴 (크게)
HZ = 0.92
HR = 0.24
ball("head", 0, 0, HZ, HR, SKIN, sz=0.95)
for s in (-1, 1):
    ball("eye_%d" % s, s * 0.085, -0.212, HZ - 0.03, 0.04, EYE, sx=0.9, sy=0.4, sz=1.3, seg=8)
    limb("ear_%d" % s, (s * 0.2, 0.0, HZ - 0.02), (s * 0.36, 0.03, HZ + 0.05), 0.045, 0.0, SKIN, seg=8)

# 머리카락: 뚜껑 + 앞머리 + 옆머리 가닥 + 뒷머리 가닥 + 바보털
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=22, v_segments=14, radius=HR + 0.03)
for v in bm.verts:
    v.co.z += HZ + 0.035
    v.co.y += 0.02
kill = [v for v in bm.verts if v.co.y < -0.07 and v.co.z < HZ + 0.06 and abs(v.co.x) < 0.2]
bmesh.ops.delete(bm, geom=kill, context="VERTS")
cap = from_bm("hair_cap", bm, HAIR)
cap.modifiers.new("thick", "SOLIDIFY").thickness = 0.02

for x, ztip, tilt in ((-0.16, HZ - 0.1, -0.03), (-0.075, HZ - 0.0, 0.0), (0.0, HZ + 0.02, 0.0),
                      (0.075, HZ - 0.01, 0.0), (0.16, HZ - 0.11, 0.03)):
    limb("bang_%.2f" % x, (x * 0.8, -0.2, HZ + 0.2), (x + tilt, -0.245, ztip), 0.055, 0.0, HAIR, seg=8)

# 옆머리: 어깨 앞으로 내려오는 가닥 두 개씩
for s in (-1, 1):
    slab("side_lock_a_%d" % s, 0.3, HZ + 0.03, 0.07, 0.05, -0.05, 0.08, 0.07, -0.05, HAIR,
         x=s * 0.2, smooth=True)
    slab("side_lock_b_%d" % s, 0.36, HZ + 0.03, 0.06, 0.05, 0.03, 0.08, 0.07, 0.02, HAIR,
         x=s * 0.235, smooth=True)
# 뒷머리: 가닥 다섯 개를 부채꼴로, 끝 높이를 엇갈리게
for j, (x, zb, wb) in enumerate(((-0.17, 0.26, 0.12), (-0.085, 0.19, 0.13), (0.0, 0.15, 0.14),
                                 (0.085, 0.2, 0.13), (0.17, 0.25, 0.12))):
    slab("back_lock_%d" % j, zb, HZ + 0.07, wb, 0.08, 0.3 - abs(x) * 0.3, 0.13, 0.2, 0.07, HAIR,
         x=x, smooth=True)
limb("ahoge", (0.0, 0.02, HZ + 0.28), (-0.08, -0.03, HZ + 0.38), 0.028, 0.0, HAIR, seg=6)

# ---------------------------------------------------------------------
# 한 장에 담는 재질: R = 재질 번호 / 16, G = 빛 (n·L), B = 깊이
# ---------------------------------------------------------------------
L = np.array([-0.55, -0.55, 0.65])
L = L / np.linalg.norm(L)
ov = bpy.data.materials.new("encode")
ov.use_nodes = True
nt = ov.node_tree
n = nt.nodes
k = nt.links
n.remove(n.get("Principled BSDF"))
geo = n.new("ShaderNodeNewGeometry")
dot = n.new("ShaderNodeVectorMath")
dot.operation = "DOT_PRODUCT"
dot.inputs[1].default_value = tuple(L)
k.new(geo.outputs["Normal"], dot.inputs[0])
oi = n.new("ShaderNodeObjectInfo")
idx = n.new("ShaderNodeMath")
idx.operation = "DIVIDE"
idx.inputs[1].default_value = 16.0
k.new(oi.outputs["Object Index"], idx.inputs[0])
camd = n.new("ShaderNodeCameraData")
comb = n.new("ShaderNodeCombineColor")
k.new(idx.outputs[0], comb.inputs[0])
tc = n.new("ShaderNodeTexCoord")


def mnode(op, a, b, eps=None):
    m = n.new("ShaderNodeMath")
    m.operation = op
    for sock, val in ((m.inputs[0], a), (m.inputs[1], b)):
        if isinstance(val, (int, float)):
            sock.default_value = val
        else:
            k.new(val, sock)
    if eps is not None:
        m.inputs[2].default_value = eps
    return m.outputs[0]


# 머리카락 결: 세로 물결 줄무늬 → 빛을 깎아 가닥 사이 어두운 선
wave = n.new("ShaderNodeTexWave")
wave.wave_type = "BANDS"
wave.bands_direction = "X"
wave.inputs["Scale"].default_value = 4.0
wave.inputs["Distortion"].default_value = 2.5
wave.inputs["Detail"].default_value = 1.0
k.new(tc.outputs["Object"], wave.inputs["Vector"])
stripe = mnode("GREATER_THAN", wave.outputs["Fac"], 0.84)
hairmask = mnode("COMPARE", oi.outputs["Object Index"], float(HAIR), 0.1)
light2 = mnode("SUBTRACT", dot.outputs["Value"], mnode("MULTIPLY", mnode("MULTIPLY", stripe, hairmask), 0.45))
# 숄 무늬: 점박이 노이즈 → G에 2를 더해 표시 (후처리에서 금빛 자수 색)
noise = n.new("ShaderNodeTexNoise")
noise.inputs["Scale"].default_value = 14.0
noise.inputs["Detail"].default_value = 1.0
k.new(tc.outputs["Object"], noise.inputs["Vector"])
pat = mnode("GREATER_THAN", noise.outputs["Fac"], 0.63)
shawlmask = mnode("COMPARE", oi.outputs["Object Index"], float(SHAWL), 0.1)
g = mnode("ADD", light2, mnode("MULTIPLY", mnode("MULTIPLY", pat, shawlmask), 2.0))
k.new(g, comb.inputs[1])
k.new(camd.outputs["View Z Depth"], comb.inputs[2])
em = n.new("ShaderNodeEmission")
k.new(comb.outputs[0], em.inputs["Color"])
k.new(em.outputs[0], n.get("Material Output").inputs["Surface"])
scene.view_layers[0].material_override = ov

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
scene.world = world

# 카메라: 정사영, 25도 내려다봄
cam_d = bpy.data.cameras.new("cam")
cam_d.type = "ORTHO"
px = (1.19 * math.cos(math.radians(ELEV)) + 0.25 * math.sin(math.radians(ELEV))) / KEY_PX
cam_d.ortho_scale = px * FRAME
cam = bpy.data.objects.new("cam", cam_d)
dist = 10.0
cz = 0.62
e = math.radians(ELEV)
cam.location = (0, -dist * math.cos(e), cz + dist * math.sin(e))
cam.rotation_euler = (math.pi / 2 - e, 0, 0)
scene.collection.objects.link(cam)
scene.camera = cam

scene.render.engine = "CYCLES"
scene.cycles.samples = 1
scene.cycles.use_adaptive_sampling = False
scene.cycles.use_denoising = False
scene.cycles.filter_width = 0.01
scene.render.film_transparent = True
scene.render.resolution_x = FRAME
scene.render.resolution_y = FRAME
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "OPEN_EXR"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.color_depth = "32"

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "mirabel3d.blend"))

# ---------------------------------------------------------------------
# 8방향 렌더 + 칠하기
# ---------------------------------------------------------------------
TONES = {i: np.array([hx(c) for c in PAL[i]], dtype=np.float32) for i in PAL}
DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]   # 0도 = 화면 쪽(남)을 봄, 오른쪽으로 돎


def paint(raw):
    h, w = raw.shape[:2]
    a = raw[:, :, 3] > 0.5
    mid = np.rint(raw[:, :, 0] * 16).astype(int)
    g = raw[:, :, 1]
    pat = g > 1.5
    light = np.clip(np.where(pat, g - 2.0, g), 0, 1)
    depth = raw[:, :, 2]
    mid[~a] = 0
    mat_line = mid.copy()          # 안쪽 선은 무늬 전 재질로
    mid[a & pat & (mid == SHAWL)] = PATTERN
    rgba = np.zeros((h, w, 4), dtype=np.float32)
    band3 = np.where(light < 0.28, 0, np.where(light < 0.74, 1, 2))
    band4 = np.where(light < 0.22, 0, np.where(light < 0.58, 1, np.where(light < 0.86, 2, 3)))
    for i, tones in TONES.items():
        m = a & (mid == i)
        b = band4 if len(tones) == 4 else band3
        rgba[m, :3] = tones[b[m]]
        rgba[m, 3] = 1
    # 눈: 눈동자 색 하나, 맨 윗줄은 진한 속눈썹 색
    eye = a & (mid == EYE)
    above = np.roll(eye, -1, axis=0)     # 그림 줄 0이 맨 아래
    rgba[eye, :3] = TONES[EYE][1]
    rgba[eye & ~above, :3] = TONES[EYE][0]
    mid = mat_line
    # 안쪽 선: 다른 재질과 맞닿고, 그쪽보다 뒤에 있으면 그 재질의 가장 어두운 색보다 더 어둡게
    inner = np.zeros((h, w), dtype=bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        qm = np.roll(mid, (dy, dx), axis=(0, 1))
        qd = np.roll(depth, (dy, dx), axis=(0, 1))
        qa = np.roll(a, (dy, dx), axis=(0, 1))
        inner |= a & qa & (qm != mid) & (depth > qd + 0.06) & (qm != EYE) & (mid != EYE)
    for i, tones in TONES.items():
        m = inner & (mid == i)
        rgba[m, :3] = tones[0] * 0.7
    # 바깥 외곽선: 투명 칸 중 4방향에 캐릭터가 있으면
    edge = np.zeros((h, w), dtype=bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        edge |= np.roll(a, (dy, dx), axis=(0, 1))
    edge &= ~a
    rgba[edge, :3] = OUTLINE
    rgba[edge, 3] = 1
    return rgba


def save_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.pixels[:] = arr.ravel()
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


frames = []
tmp = os.path.join(OUT, "_raw.exr")
for i, name in enumerate(DIRS):
    root.rotation_euler = (0, 0, math.radians(45 * i))
    scene.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(tmp)
    raw = np.array(im.pixels[:], dtype=np.float32).reshape(FRAME, FRAME, 4)
    bpy.data.images.remove(im)
    spr = paint(raw)
    frames.append(spr)
    save_png(spr, os.path.join(OUT, "mirabel3d_%s.png" % name))
os.remove(tmp)

# 미리보기 한 줄 (어두운 바탕, 5배 최근접 확대)
bgc = np.array(hx("#25222c") + [1.0], dtype=np.float32)
sheet = np.tile(bgc, (FRAME, FRAME * len(frames), 1))
for i, f in enumerate(frames):
    sub = sheet[:, i * FRAME:(i + 1) * FRAME]
    al = f[:, :, 3:4]
    sub[:] = f * al + sub * (1 - al)
big = np.repeat(np.repeat(sheet, UPSCALE, axis=0), UPSCALE, axis=1)
save_png(big, os.path.join(OUT, "mirabel3d_sheet_x5.png"))

# 키 확인 (남쪽 칸, 불투명 줄 수)
rows = np.where(frames[0][:, :, 3].max(axis=1) > 0)[0]
print("DONE height_px", rows.max() - rows.min() + 1)

# PixelLab 판과 나란히 (위 PixelLab, 아래 블렌더)
PL = os.path.join(OUT, "..", "pixellab", "mirabel_v2")
PL_NAMES = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
if os.path.isdir(PL):
    cmp_ = np.tile(bgc, (FRAME * 2, FRAME * len(frames), 1))
    for i, nm in enumerate(PL_NAMES):
        im = bpy.data.images.load(os.path.join(PL, nm + ".png"))
        pw, ph = im.size
        f = np.array(im.pixels[:], dtype=np.float32).reshape(ph, pw, 4)
        bpy.data.images.remove(im)
        f = f[:FRAME, :FRAME]
        sub = cmp_[FRAME:FRAME * 2, i * FRAME:i * FRAME + f.shape[1]][:f.shape[0]]
        al = f[:, :, 3:4]
        sub[:] = f * al + sub * (1 - al)
        sub2 = cmp_[:FRAME, i * FRAME:(i + 1) * FRAME]
        al = frames[i][:, :, 3:4]
        sub2[:] = frames[i] * al + sub2 * (1 - al)
    big = np.repeat(np.repeat(cmp_, UPSCALE, axis=0), UPSCALE, axis=1)
    save_png(big, os.path.join(OUT, "compare_pixellab_x5.png"))
