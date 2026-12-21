# 달빛 숲 3D 도트 배경 시안 (사진 참고: 파란 달빛, 높은 소나무 실루엣, 안개, 오른쪽 아래 통나무 더미)
# 실행: blender --background --factory-startup --python make_moonwood.py
# 결과: moonwood_lowres.png · moonwood_pixel.png · moonwood_pixel_x3.png · moonwood.blend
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
bark = mat("bark", (0.06, 0.06, 0.09), noise=0.5, nscale=14, stretch_z=8)
needles = mat("needles", (0.03, 0.05, 0.07), noise=0.4, nscale=4)
ground = mat("ground", (0.10, 0.11, 0.13), noise=0.6, nscale=4)
log = mat("log", (0.20, 0.17, 0.15), noise=0.5, nscale=10, stretch_z=0.2)
logend = mat("logend", (0.30, 0.25, 0.20), noise=0.5, nscale=18, dark=0.55)
rock = mat("rock", (0.16, 0.16, 0.18), noise=0.5, nscale=6)
moonm = mat("moon", (1.0, 0.98, 0.9), emit=40.0, noise=0.0)

mesh_obj("ground", [(-60, -5, 0), (60, -5, 0), (60, 120, 0), (-60, 120, 0)], [(0, 1, 2, 3)], ground)

# ── 소나무: 높이 오르는 줄기 + 위쪽에 들쭉날쭉한 잎 덩어리 (가지 끝마다 납작한 원뿔)
def pine(i, x, y, h, r, lean=0.0):
    cyl(f"trunk{i}", x, y, r, h, bark, seg=6, taper=0.6)
    top_x = x + lean * h
    for k in range(random.randint(4, 7)):
        z = h * random.uniform(0.55, 1.0)
        ang = random.uniform(0, 2 * math.pi); reach = random.uniform(0.6, 2.6)
        cx = x + lean * z + math.cos(ang) * reach; cy = y + math.sin(ang) * reach * 0.5
        cone(f"crown{i}_{k}", cx, cy, z - 0.3, random.uniform(1.2, 2.8), random.uniform(0.6, 1.1), needles, seg=7, lean=(random.uniform(-0.6, 0.6), random.uniform(-0.3, 0.3)))
n = 0
# 앞줄 큰 나무 (화면 양옆을 막음), 가운데는 비워 달이 보이게
for x, y in ((-9, 6), (-6.5, 9), (-4, 12), (7, 7), (9.5, 10), (6, 14), (11, 5), (-11, 4), (-2.2, 20)):
    pine(n, x + random.uniform(-0.5, 0.5), y, random.uniform(22, 30), random.uniform(0.25, 0.4), random.uniform(-0.02, 0.02)); n += 1
# 뒤 숲 (안개에 묻히는 많은 줄기)
for _ in range(160):
    y = random.uniform(16, 70); x = random.uniform(-30, 30)
    if abs(x) < 5.5: continue
    pine(n, x, y, random.uniform(16, 26), random.uniform(0.12, 0.25)); n += 1
# 잎 없는 가는 나무 몇 그루 (사진 가운데 마른 가지)
for _ in range(6):
    x = random.uniform(-3, 3); y = random.uniform(22, 30)
    cyl(f"bare{n}", x, y, 0.08, random.uniform(10, 14), bark, seg=4, taper=0.3)
    for k in range(5):
        z = random.uniform(5, 11); a = random.uniform(-1, 1)
        cyl(f"twig{n}_{k}", x, y, 0.03, 3, bark, seg=3, z0=z, taper=0.2).rotation_euler = (0, a, 0)
    n += 1

# ── 통나무 더미 (오른쪽 아래): 축이 비스듬히 안쪽으로, 가까운 끝면(밝은 나이테)이 카메라 쪽
def log_cyl(name, p0, d, r, length, seg=10):
    dx, dy = d; ln = math.hypot(dx, dy); dx /= ln; dy /= ln
    ux, uy = -dy, dx  # 축에 수직인 수평 방향
    ring = lambda base: [(base[0] + ux * r * math.cos(2*math.pi*i/seg), base[1] + uy * r * math.cos(2*math.pi*i/seg), base[2] + r * math.sin(2*math.pi*i/seg)) for i in range(seg)]
    p1 = (p0[0] + dx * length, p0[1] + dy * length, p0[2])
    vs = ring(p0) + ring(p1)
    fs = [(i, (i+1) % seg, seg + (i+1) % seg, seg + i) for i in range(seg)]
    mesh_obj(name, vs, fs, log)
    mesh_obj(name + "_end", ring((p0[0] - dx*0.01, p0[1] - dy*0.01, p0[2])), [tuple(range(seg))], logend)
rows = [(5, 0.3), (4, 0.29), (3, 0.28), (2, 0.27), (1, 0.26)]
d = (1.0, 0.75)
for ri, (cnt, r) in enumerate(rows):
    for ci in range(cnt):
        # 줄마다 축에 수직으로 늘어섬 (오른쪽 → 바깥), 위 줄은 사이에 얹힘
        off = (ci + ri * 0.5) * 0.6
        bx = 2.4 + off * 0.6 + random.uniform(-0.04, 0.04); by = 3.0 - off * 0.8 + random.uniform(-0.15, 0.15)
        log_cyl(f"log{ri}_{ci}", (bx, by, r + ri * 0.5), d, r, random.uniform(4.0, 5.0))
# 왼쪽 아래 그루터기 · 바위
cyl("stump", -2.2, 2.4, 0.5, 0.7, log, seg=9, taper=0.95)
mesh_obj("stumptop", [(-2.2 + 0.475*math.cos(2*math.pi*i/9), 2.4 + 0.475*math.sin(2*math.pi*i/9), 0.7) for i in range(9)], [tuple(range(9))], logend)
for _ in range(6):
    cone(f"rock{_}", random.uniform(-5, -1), random.uniform(2, 6), 0, random.uniform(0.2, 0.5), random.uniform(0.15, 0.35), rock, seg=5)

# ── 달 (뒤 하늘의 빛나는 원판) + 빛
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
bg = world.node_tree.nodes.get("Background"); bg.inputs["Color"].default_value = (0.05, 0.12, 0.42, 1); bg.inputs["Strength"].default_value = 1.6
moon_obj = mesh_obj("moondisk", [(0.6 + 2.6*math.cos(2*math.pi*i/16), 95, 30 + 2.6*math.sin(2*math.pi*i/16)) for i in range(16)], [tuple(range(16))], moonm)
sun = bpy.data.lights.new("moon", "SUN"); sun.energy = 1.6; sun.color = (0.55, 0.7, 1.0); sun.angle = math.radians(2)
so = bpy.data.objects.new("moonlight", sun); so.rotation_euler = (math.radians(-70), 0, math.radians(8)); col.objects.link(so)
fill = bpy.data.lights.new("fill", "AREA"); fill.energy = 120; fill.color = (0.5, 0.65, 1.0); fill.size = 8
fo = bpy.data.objects.new("fill", fill); fo.location = (2, -4, 6); fo.rotation_euler = (math.radians(70), 0, 0); col.objects.link(fo)
# 안개
bpy.ops.mesh.primitive_cube_add(size=1); haze = bpy.context.active_object; haze.name = "haze"
haze.scale = (90, 70, 16); haze.location = (0, 32, 7)
hm = bpy.data.materials.new("haze"); hm.use_nodes = True
hn = hm.node_tree.nodes; hn.remove(hn.get("Principled BSDF"))
vs = hn.new("ShaderNodeVolumeScatter"); vs.inputs["Density"].default_value = 0.03; vs.inputs["Color"].default_value = (0.55, 0.7, 1.0, 1)
hm.node_tree.links.new(vs.outputs[0], hn.get("Material Output").inputs["Volume"])
haze.data.materials.append(hm)

# ── 카메라: 낮게, 조금 올려다봄
cd = bpy.data.cameras.new("cam"); cd.lens = 22
cam = bpy.data.objects.new("cam", cd); cam.location = (0, -4.0, 1.5); cam.rotation_euler = (math.radians(96), 0, 0)
col.objects.link(cam); scene.camera = cam

scene.render.engine = "CYCLES"; scene.cycles.samples = SAMPLES; scene.cycles.use_denoising = True
scene.cycles.filter_width = 0.01; scene.cycles.max_bounces = 4
scene.render.resolution_x = RES_X; scene.render.resolution_y = RES_Y; scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"; scene.view_settings.exposure = 0.6
scene.render.image_settings.file_format = "PNG"; scene.render.image_settings.color_mode = "RGB"; scene.render.image_settings.color_depth = "8"
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "moonwood.blend"))
low = os.path.join(OUT, "moonwood_lowres.png"); scene.render.filepath = low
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
lumc = rgb.mean(axis=2)
glow = np.zeros_like(lumc); src = np.clip(lumc - 0.85, 0, None)
for r_ in (2, 4, 7):
    acc = np.zeros_like(lumc)
    for dy in range(-r_, r_ + 1, max(1, r_ // 2)):
        for dx in range(-r_, r_ + 1, max(1, r_ // 2)):
            acc += np.roll(src, (dy, dx), (0, 1))
    glow += acc / acc.size * lumc.size * 0 + acc / ((2 * r_ // max(1, r_ // 2) + 1) ** 2)
rgb = np.clip(rgb + glow[:, :, None] * np.array([0.6, 0.75, 1.0], np.float32) * 1.5, 0, 1)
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
save(rgb, "moonwood_pixel", 1); save(rgb, "moonwood_pixel_x3", 3)
os.remove(idp)
print("DONE", w, h, "trees", n)
