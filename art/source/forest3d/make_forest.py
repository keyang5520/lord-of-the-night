# 밤 숲길 3D 도트 배경 시안 (사진 참고: 곧은 소나무 숲, 가운데 두 갈래 흙길, 청록 · 초록 빛, 안개)
# 실행: blender --background --factory-startup --python make_forest.py
# 결과: forest_lowres.png (렌더) · forest_pixel.png (외곽선 · 팔레트) · forest_pixel_x3.png · forest.blend
import bpy, math, os, random
import numpy as np

OUT = os.path.dirname(os.path.abspath(__file__))
RES_X, RES_Y = 320, 180
PALETTE = 40
SAMPLES = 96
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = scene.collection

_mats = {}
def mat(name, rgb, emit=0.0, rough=0.9, noise=0.35, nscale=6.0, dark=0.5, stretch_z=1.0):
    if name in _mats: return _mats[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; n = nt.nodes
    b = n.get("Principled BSDF"); b.inputs["Roughness"].default_value = rough
    geo = n.new("ShaderNodeNewGeometry")
    mp = n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1, 1, 1.0 / stretch_z)
    nt.links.new(geo.outputs["Position"], mp.inputs["Vector"])
    tx = n.new("ShaderNodeTexNoise"); tx.inputs["Scale"].default_value = nscale; tx.inputs["Detail"].default_value = 3
    nt.links.new(mp.outputs["Vector"], tx.inputs["Vector"])
    mr = n.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = 0.4; mr.inputs["From Max"].default_value = 0.65; mr.clamp = True
    nt.links.new(tx.outputs["Fac"], mr.inputs["Value"])
    mul = n.new("ShaderNodeMath"); mul.operation = "MULTIPLY"; mul.inputs[1].default_value = noise
    nt.links.new(mr.outputs["Result"], mul.inputs[0])
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
    ins = {s.identifier: s for s in mix.inputs}
    ins["A_Color"].default_value = (*rgb, 1); ins["B_Color"].default_value = (rgb[0]*dark, rgb[1]*dark, rgb[2]*dark, 1)
    nt.links.new(mul.outputs[0], ins["Factor_Float"])
    out = [s for s in mix.outputs if s.identifier == "Result_Color"][0]
    nt.links.new(out, b.inputs["Base Color"])
    if emit:
        b.inputs["Emission Color"].default_value = (*rgb, 1); b.inputs["Emission Strength"].default_value = emit
    _mats[name] = m; return m

def link(o, m):
    o.data.materials.append(m); col.objects.link(o); return o

def mesh_obj(name, verts, faces, m):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    return link(bpy.data.objects.new(name, me), m)

def cyl(name, x, y, r, h, m, seg=8, z0=0.0, taper=0.85):
    vs = []; fs = []
    for k in (0, 1):
        rr = r * (1 if k == 0 else taper)
        for i in range(seg):
            a = 2 * math.pi * i / seg
            vs.append((x + rr * math.cos(a), y + rr * math.sin(a), z0 + h * k))
    for i in range(seg):
        j = (i + 1) % seg
        fs.append((i, j, seg + j, seg + i))
    return mesh_obj(name, vs, fs, m)

def cone(name, x, y, z, r, h, m, seg=7, lean=(0, 0)):
    vs = [(x + r * math.cos(2*math.pi*i/seg), y + r * math.sin(2*math.pi*i/seg), z) for i in range(seg)]
    vs.append((x + lean[0], y + lean[1], z + h))
    fs = [(i, (i + 1) % seg, seg) for i in range(seg)]
    return mesh_obj(name, vs, fs, m)

# ── 재질
bark = mat("bark", (0.16, 0.08, 0.07), noise=0.5, nscale=14, stretch_z=8)
bark_far = mat("bark_far", (0.07, 0.09, 0.10), noise=0.3, nscale=10, stretch_z=8)
needles = mat("needles", (0.05, 0.12, 0.08), noise=0.5, nscale=4)
grass = mat("grass", (0.22, 0.62, 0.14), noise=0.55, nscale=5)
grass2 = mat("grass2", (0.14, 0.46, 0.16), noise=0.55, nscale=5)
soil = mat("soil", (0.13, 0.12, 0.11), noise=0.5, nscale=9)
ground = mat("ground", (0.10, 0.28, 0.10), noise=0.5, nscale=3)

# ── 땅 (넓은 판) + 두 갈래 흙길 + 가운데 풀 띠
mesh_obj("ground", [(-40, -5, 0), (40, -5, 0), (40, 90, 0), (-40, 90, 0)], [(0, 1, 2, 3)], ground)
def strip(name, xs0, xs1, y0, y1, m, z=0.01, n=24, wob=0.0):
    vs = []; fs = []
    for i in range(n + 1):
        t = i / n; y = y0 + (y1 - y0) * t
        a = xs0[0] + (xs1[0] - xs0[0]) * t + wob * math.sin(t * 9 + len(name))
        b = xs0[1] + (xs1[1] - xs0[1]) * t + wob * math.sin(t * 9 + len(name))
        vs += [(a, y, z), (b, y, z)]
        if i: fs.append((2*i-2, 2*i-1, 2*i+1, 2*i))
    return mesh_obj(name, vs, fs, m)
# 길은 앞(넓게)에서 안쪽(좁게)으로, 가운데 x=0. 왼쪽 바퀴 자국 · 가운데 풀 · 오른쪽 바퀴 자국
strip("rutL", (-1.9, -0.75), (-0.32, -0.1), 0, 40, soil, wob=0.25)
strip("midgrass", (-0.8, 0.6), (-0.12, 0.1), 0, 40, grass, z=0.012, wob=0.25)
strip("rutR", (0.6, 1.8), (0.1, 0.3), 0, 40, soil, wob=0.25)

# ── 소나무: 곧은 줄기, 꼭대기에만 잎 (화면 위로 잘림)
def pine(i, x, y, far=False):
    r = random.uniform(0.16, 0.3) * (0.8 if far else 1)
    h = random.uniform(16, 24)
    cyl(f"trunk{i}", x, y, r, h, bark_far if far else bark, seg=7 if not far else 5)
    for k in range(3):
        zc = h * random.uniform(0.7, 0.95)
        cone(f"crown{i}_{k}", x + random.uniform(-1, 1), y + random.uniform(-1, 1), zc, random.uniform(1.5, 2.8), random.uniform(2.5, 4), needles)
n = 0
for y in np.arange(2.0, 70.0, 1.6):
    for side in (-1, 1):
        for _ in range(2):
            x = side * random.uniform(3.6 + y * 0.05, 14 + y * 0.3)
            pine(n, x, y + random.uniform(-0.7, 0.7), far=y > 30); n += 1
# 길 끝 너머 숲 (길을 막는 안쪽 줄기)
for _ in range(30):
    pine(n, random.uniform(-6, 6), random.uniform(44, 70), far=True); n += 1

# ── 풀 덤불: 가는 원뿔을 길 양옆에 촘촘히
g = 0
for _ in range(2600):
    y = random.uniform(0.2, 36)
    edge = 1.9 - y * 0.042
    side = random.choice((-1, 1))
    x = side * (edge + random.expovariate(1 / (2.0 + y * 0.1)))
    if abs(x) > 12: continue
    hh = random.uniform(0.35, 0.9) * (1.4 if abs(x) > edge + 1 else 1)
    cone(f"g{g}", x, y, 0, random.uniform(0.08, 0.22), hh, random.choice((grass, grass2)), seg=3, lean=(random.uniform(-0.15, 0.15), random.uniform(-0.1, 0.1))); g += 1
# 가운데 풀 띠 위 작은 풀
for _ in range(260):
    y = random.uniform(0.3, 30); x = random.uniform(-0.7, 0.55) * (1 - y / 45)
    cone(f"g{g}", x, y, 0, 0.05, random.uniform(0.12, 0.3), grass, seg=3); g += 1

# ── 빛: 달빛(뒤 위) + 청록 하늘 + 안개
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
bg = world.node_tree.nodes.get("Background"); bg.inputs["Color"].default_value = (0.05, 0.12, 0.25, 1); bg.inputs["Strength"].default_value = 1.0
sun = bpy.data.lights.new("moon", "SUN"); sun.energy = 2.2; sun.color = (0.55, 0.8, 1.0); sun.angle = math.radians(3)
so = bpy.data.objects.new("moon", sun); so.rotation_euler = (math.radians(-60), math.radians(10), 0); col.objects.link(so)
# 길 위 은은한 초록빛 (사진의 빛 고임)
for (x, y, e, c) in ((0, 10, 200, (0.4, 1.0, 0.5)), (0, 26, 500, (0.4, 0.9, 0.8)), (-5, 8, 300, (0.5, 1.0, 0.4)), (5, 8, 300, (0.5, 1.0, 0.4))):
    pl = bpy.data.lights.new(f"pool{y}", "POINT"); pl.energy = e; pl.color = c; pl.shadow_soft_size = 3
    po = bpy.data.objects.new(f"pool{y}", pl); po.location = (x, y, 6); col.objects.link(po)
# 안개 (부피)
bpy.ops.mesh.primitive_cube_add(size=1); haze = bpy.context.active_object; haze.name = "haze"
haze.scale = (80, 140, 14); haze.location = (0, 50, 6)
hm = bpy.data.materials.new("haze"); hm.use_nodes = True
hn = hm.node_tree.nodes; hn.remove(hn.get("Principled BSDF"))
vs = hn.new("ShaderNodeVolumeScatter"); vs.inputs["Density"].default_value = 0.025; vs.inputs["Color"].default_value = (0.6, 0.85, 0.9, 1)
hm.node_tree.links.new(vs.outputs[0], hn.get("Material Output").inputs["Volume"])
haze.data.materials.append(hm)

# ── 카메라: 눈높이, 길 끝을 향해
cd = bpy.data.cameras.new("cam"); cd.lens = 24
cam = bpy.data.objects.new("cam", cd); cam.location = (0, -3.0, 1.7); cam.rotation_euler = (math.radians(84), 0, 0)
col.objects.link(cam); scene.camera = cam

scene.render.engine = "CYCLES"; scene.cycles.samples = SAMPLES; scene.cycles.use_denoising = True
scene.cycles.filter_width = 0.01; scene.cycles.max_bounces = 4
scene.render.resolution_x = RES_X; scene.render.resolution_y = RES_Y; scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"; scene.view_settings.exposure = 0.4
scene.render.image_settings.file_format = "PNG"; scene.render.image_settings.color_mode = "RGB"; scene.render.image_settings.color_depth = "8"
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "forest.blend"))
low = os.path.join(OUT, "forest_lowres.png"); scene.render.filepath = low
bpy.ops.render.render(write_still=True)

# ── 깊이 · 물체 번호 (외곽선용)
haze.hide_render = True
ov = bpy.data.materials.new("did"); ov.use_nodes = True
on = ov.node_tree.nodes; ol = ov.node_tree.links; on.remove(on.get("Principled BSDF"))
camd = on.new("ShaderNodeCameraData"); dv = on.new("ShaderNodeMath"); dv.operation = "DIVIDE"; dv.inputs[1].default_value = 90.0
ol.new(camd.outputs["View Z Depth"], dv.inputs[0])
oi = on.new("ShaderNodeObjectInfo"); cc = on.new("ShaderNodeCombineColor")
ol.new(dv.outputs[0], cc.inputs[0]); ol.new(oi.outputs["Random"], cc.inputs[1])
em = on.new("ShaderNodeEmission"); ol.new(cc.outputs[0], em.inputs["Color"]); ol.new(em.outputs[0], on.get("Material Output").inputs["Surface"])
scene.view_layers[0].material_override = ov
bg.inputs["Color"].default_value = (1, 1, 1, 1)
scene.cycles.samples = 1; scene.cycles.use_denoising = False; scene.view_settings.exposure = 0
scene.render.image_settings.color_depth = "16"
idp = os.path.join(OUT, "_did.png"); scene.render.filepath = idp
bpy.ops.render.render(write_still=True)

def load(p):
    im = bpy.data.images.load(p); w, h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4), w, h
c, w, h = load(low); d, _, _ = load(idp)
depth = d[:, :, 0]; oid = d[:, :, 1]; rgb = c[:, :, :3].copy()
edge = np.zeros((h, w), bool)
for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
    qd = np.roll(depth, (dy, dx), (0, 1)); qi = np.roll(oid, (dy, dx), (0, 1))
    edge |= (np.abs(depth - qd) > 0.03) & (depth < qd - 0.0005)
edge[[0, -1], :] = False; edge[:, [0, -1]] = False
near = depth < 0.25  # 가까운 것만 외곽선 (먼 숲은 안개에 묻힘)
rgb = np.where((edge & near)[:, :, None], rgb * 0.45, rgb)
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
d2 = ((xx / w - 0.5) / 0.7) ** 2 + ((yy / h - 0.55) / 0.65) ** 2
rgb = np.clip(rgb * np.clip(1.15 - d2, 0.35, 1.0)[:, :, None], 0, 1)
fp = rgb.reshape(-1, 3); rng = np.random.default_rng(3)
cent = fp[rng.choice(len(fp), PALETTE, replace=False)].copy()
for _ in range(14):
    lab = ((fp[:, None, :] - cent[None]) ** 2).sum(2).argmin(1)
    for k in range(PALETTE):
        s = fp[lab == k]
        if len(s): cent[k] = s.mean(0)
rgb = cent[lab].reshape(h, w, 3)
def save(arr, name, up):
    o = np.ones((arr.shape[0], arr.shape[1], 4), np.float32); o[:, :, :3] = arr
    o = np.repeat(np.repeat(o, up, 0), up, 1)
    im = bpy.data.images.new(name, o.shape[1], o.shape[0], alpha=False); im.pixels[:] = o.ravel()
    im.filepath_raw = os.path.join(OUT, name + ".png"); im.file_format = "PNG"; im.save()
save(rgb, "forest_pixel", 1); save(rgb, "forest_pixel_x3", 3)
os.remove(idp)
print("DONE", w, h, "trees", n, "grass", g)
