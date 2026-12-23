# 전투 무대 배경 (동쪽 야영지): 576x324, 게임에서 2배. 밤 그림과 불빛 그림 두 장 + 깊이
import bpy
src=open('/mnt/project-files/mockups/night-map/source/scene_px2.py').read()
exec(src[:src.index("# ---- layout")])
PX=48.0
TH=math.radians(47); S=math.sin(TH)
def G(px,py): return ((px-288)/PX,(162-py)/(PX*S))
def scr(x,y): return (x*PX+288, 162-y*PX*S)
rnd=random.Random(5 if sys.argv[1]=='camp' else 23)
nz3=lambda x,y,z:noise.noise(Vector((x,y,z)))
def fbm(x,y): return nz3(x*.5,y*.5,1)*.6+nz3(x*1.4,y*1.4,2)*.3+nz3(x*4,y*4,4)*.12
KIND=sys.argv[1]; CAMP=KIND=='camp'
FIRE=G(387,146)
def field(px,py):  # 0 = 싸움터 안, 1 = 숲
    e=nz3(px*.018,py*.018,7)*16
    dx=max(0,52+e-px,px-(526+e)); dy=max(0,(52+e*.7)-py,py-(270+e*.6))
    return math.hypot(dx,dy)
def dirt(x,y):
    d=math.hypot((x-FIRE[0])/2.3,(y-FIRE[1])/1.9)+nz3(x*1.3,y*1.3,3)*.28
    v=max(0,min(1,(1.05-d)/.25)) if CAMP else 0
    # 오른쪽으로 나가는 길
    if x>FIRE[0] and not CAMP:
        t=abs(y-(FIRE[1]-.5+.5*math.sin(x*.7)))+nz3(x*2,y*2,9)*.2; v=.55*min(1,max(0,(.36-t)/.2))
    elif x>FIRE[0]:
        t=abs(y-(FIRE[1]-.35*math.sin((x-FIRE[0])*.8)))+nz3(x*2,y*2,8)*.16
        v=max(v,min(1,max(0,(.62-t)/.2)))
    # 왼쪽 오솔길
    t=abs(y-(FIRE[1]-.5+.5*math.sin(x*.7)))+nz3(x*2,y*2,9)*.2
    if x<FIRE[0]: v=max(v,.55*min(1,max(0,(.36-t)/.2)))
    return v
def height(x,y): return fbm(x,y)*.10
def mix(a,b,t): return tuple(a[i]*(1-t)+b[i]*t for i in range(4))
NX,NY=360,260; X0,X1,Y0,Y1=-7,7,-6,6.5
gr=[lin(c) for c in('#24402a','#35562f','#4f6c38')]; dr=[lin(c) for c in('#54412c','#735a3a','#8c7048')]
verts=[];cols=[];faces=[]
for j in range(NY+1):
    y=Y0+(Y1-Y0)*j/NY
    for i in range(NX+1):
        x=X0+(X1-X0)*i/NX; verts.append((x,y,height(x,y)))
        v=max(0,min(1,fbm(x*1.6+7,y*1.6)+.5))
        f=lambda p:mix(p[0],p[1],v*2) if v<.5 else mix(p[1],p[2],v*2-1)
        c=mix(f(gr),f(dr),dirt(x,y))
        q=math.hypot(x-FIRE[0],y-FIRE[1]); c=mix(c,lin('#1c1512'),.75*max(0,1-q/.55)) if CAMP else c
        cols.append(c)
for j in range(NY):
    for i in range(NX):
        a=j*(NX+1)+i; faces.append((a,a+1,a+NX+2,a+NX+1))
me=bpy.data.meshes.new('g'); me.from_pydata(verts,[],faces); ca=me.color_attributes.new('c','FLOAT_COLOR','POINT')
for i,c in enumerate(cols): ca.data[i].color=c
gm=bpy.data.materials.new('ground'); gm.use_nodes=True; nt=gm.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.95
att=nt.nodes.new('ShaderNodeAttribute'); att.attribute_name='c'; nt.links.new(att.outputs['Color'],b.inputs['Base Color'])
nz=nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=7; nz.inputs['Detail'].default_value=5
bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.55; bp.inputs['Distance'].default_value=.1
geo=nt.nodes.new('ShaderNodeNewGeometry'); nt.links.new(geo.outputs['Position'],nz.inputs['Vector']); nt.links.new(nz.outputs['Fac'],bp.inputs['Height']); nt.links.new(bp.outputs['Normal'],b.inputs['Normal'])
me.materials.append(gm)
for p in me.polygons: p.use_smooth=True
obj(me)
def put(m,x,y,z=0,rz=0,s=1,rx=0,ry=0):
    o=obj(m,(x,y,height(x,y)+z),(s,s,s),rz); o.rotation_euler=(rx,ry,rz); return o
trunk=mat('trunk','#3a281c')
def pine(col,col2):
    P=[cone(.13,.09,.55,7,trunk)]
    for i,(r,h,z) in enumerate(((.78,.95,.35),(.62,.85,.85),(.46,.75,1.32),(.28,.6,1.78))):
        P.append(cone(r,.03,h,11,mat(col if i%2 else col2,col if i%2 else col2,.9),z,.05))
    return P
def oak(col,col2):
    P=[cone(.16,.10,.9,7,trunk)]
    for n,(dx,dy,dz,r) in enumerate(((0,0,1.35,.58),(.42,.05,1.12,.42),(-.42,-.05,1.15,.44),(.1,-.3,1.02,.4),(-.1,.2,1.65,.4))):
        c=col if n%2 else col2; m=ico(r,2,mat(c,c,.95),.12,0)
        for v in m.vertices: v.co.x+=dx; v.co.y+=dy; v.co.z+=dz
        P.append(m)
    return P
TR=[pine('#24503a','#1d4232'),pine('#2c5a3c','#224a36'),pine('#1f463a','#285244')]; OK=[oak('#3a6a38','#2c5832'),oak('#4a6e34','#385e30')]
bush=[ico(.26,2,mat(c,c,.95),.2) for c in('#2c5630','#3c6634','#274a34')]
rock=[ico(.2,2,mat('rk'+c,c,.9),.25) for c in('#5a6480','#6e7894')]
stem=mat('stem','#8c7048')
placed=[]
py=-34.
while py<372:
    px=-30.
    while px<606:
        a,b_=px+rnd.uniform(-8,8),py+rnd.uniform(-6,6); px+=21
        f=field(a,b_)
        if f<9: continue
        if any(math.hypot(a-q[0],(b_-q[1])*1.4)<21 for q in placed): continue
        placed.append((a,b_)); x,y=G(a,b_)
        low=.72 if b_>262 else 1
        for m in rnd.choice(TR if rnd.random()<.7 else OK): put(m,x,y,-.03,rnd.random()*6,rnd.uniform(.8,1.12)*low)
    py+=13
# 숲 가장자리 덤불 · 풀 · 돌
for _ in range(900):
    a,b_=rnd.uniform(0,576),rnd.uniform(20,324); f=field(a,b_)
    if 0<f<16 and rnd.random()<.42:
        x,y=G(a,b_); put(rnd.choice(bush),x,y,.05,rnd.random()*6,rnd.uniform(.5,1.05))
tuft=[]
for c in('#4f7a3c','#3c6636','#6a8a44'):
    bm=bmesh.new()
    for k in range(6):
        a=k*1.05; r=.035
        p=Vector((math.cos(a)*r,math.sin(a)*r,0)); t=Vector((math.cos(a)*.085,math.sin(a)*.085,.17+.03*(k%3))); s=Vector((-math.sin(a),math.cos(a),0))*.022
        bm.faces.new([bm.verts.new(p-s),bm.verts.new(p+s),bm.verts.new(t)])
    tuft.append(mesh_from(bm,mat('tf'+c,c,.95)))
for _ in range(2600):
    a,b_=rnd.uniform(0,576),rnd.uniform(0,324); x,y=G(a,b_)
    if dirt(x,y)<.12 and nz3(x*.9,y*.9,12)>-.12: put(rnd.choice(tuft),x,y,0,rnd.random()*6,rnd.uniform(.7,1.3))
fl=[ico(.035,1,mat('fl'+c,c,.8)) for c in('#c8c0f0','#d88a9a','#e8d890')]
for cx_,cy_ in((120,92),(205,240),(268,78),(470,238),(96,206),(330,250)):
    for k in range(7):
        x,y=G(cx_+rnd.gauss(0,11),cy_+rnd.gauss(0,7)); put(fl[(cx_+k%4//3)%3],x,y,.12)
for a,b_,s in((84,170,1.2),(176,74,.9),(238,262,1.1),(500,84,1.),(440,262,.9),(92,182,.6),(508,92,.6),(512,214,1.3),(300,62,.7)):
    x,y=G(a,b_); o=put(rnd.choice(rock),x,y,.04,rnd.random()*6,s); o.scale=(s*1.2,s,s*.8)
# 그루터기 · 쓰러진 통나무
for a,b_ in((150,236),(222,92)):
    x,y=G(a,b_); put(cone(.17,.14,.18,9,trunk),x,y); put(cone(.13,.13,.02,9,stem),x,y,.18)
log=cone(.085,.075,.95,8,mat('log','#6a4a30')); lcap=cone(.065,.065,.02,8,stem)
def logat(a,b_,rz):
    x,y=G(a,b_); put(log,x-math.cos(rz)*.475,y-math.sin(rz)*.475,.09,rz,1,0,math.pi/2)
for a,b_,r in() if not CAMP else((352,150,1.2),(424,150,-1.15),(388,172,.05)): logat(a,b_,r)
# 천막 둘
def tent(a,b_,rz,s,c1,c2):
    x,y=G(a,b_); w,d_,h=.62,.8,1.0
    bm=bmesh.new(); V=[bm.verts.new(v) for v in((-w,-d_,0),(w,-d_,0),(w,d_,0),(-w,d_,0),(0,-d_*.96,h),(0,d_*.96,h))]
    for f in((0,4,5,3),(1,2,5,4),(2,3,5)): bm.faces.new([V[i] for i in f])
    bmesh.ops.subdivide_edges(bm,edges=bm.edges[:],cuts=3,use_grid_fill=True)
    for v in bm.verts:
        if 0.05<v.co.z<h*.95: v.co.x*=.88; v.co.z-=.03
    put(mesh_from(bm,mat(c1,c1,.95)),x,y,0,rz,s)
    bm=bmesh.new(); V=[bm.verts.new(v) for v in((-w*.93,-d_*.9,0),(w*.93,-d_*.9,0),(0,-d_*.9,h*.95))]; bm.faces.new(V); put(mesh_from(bm,mat('in','#140e14',1)),x,y,0,rz,s)
    bm=bmesh.new(); V=[bm.verts.new(v) for v in((-w,-d_*.98,0),(-w*.42,-d_*1.02,0),(0,-d_*.98,h))]; bm.faces.new(V); put(mesh_from(bm,mat(c2,c2,.95)),x,y,0,rz,s)
    for yy in(-d_,d_):
        dx,dy=-yy*math.sin(rz)*s,yy*math.cos(rz)*s; put(cone(.025,.02,1.12*s,6,trunk),x+dx,y+dy)
    for sx in(-1,1): 
        pass
if CAMP:
    tent(446,84,-.35,1.0,'#9a7a4c','#b8945c'); tent(340,76,.3,.92,'#7c4038','#9a5444')
    # 상자 · 통 · 무기 걸이
    crate=mat('crate','#8a6238'); band=mat('band','#4c3422'); iron=mat('iron','#9aa4b8',.4,0,.6)
    def cr(a,b_,rz,s,z=0):
        x,y=G(a,b_); put(box(.32,.32,.30,crate),x,y,z,rz,s)
        for dz in(.0,.25): put(box(.34,.34,.05,band),x,y,z+dz*s,rz,s)
    cr(486,140,.2,1.1); cr(503,150,-.3,.95); cr(492,141,.5,.8,.33)
    for a,b_ in((478,168),(490,176)):
        x,y=G(a,b_); put(cone(.14,.14,.36,10,crate),x,y); put(cone(.15,.15,.05,10,band),x,y,.08); put(cone(.15,.15,.05,10,band),x,y,.26)
    x,y=G(300,112)
    for dx in(-.35,.35): put(cone(.03,.03,.6,6,trunk),x+dx,y)
    put(box(.8,.04,.04,trunk),x,y,.5)
    for dx in(-.22,0,.22): put(box(.035,.03,.62,iron),x+dx,y-.07,.05,0,1,-.12)

else:
    for a,b_ in((452,96),(330,70),(486,190),(104,120)):
        x,y=G(a,b_); put(cone(.19,.15,.22,9,trunk),x,y); put(cone(.145,.145,.02,9,stem),x,y,.22)
    logat(410,240,.25); logat(150,88,-.2)
    for a,b_ in((470,92),(90,226),(355,262),(250,66)):
        for k in range(6):
            x,y=G(a+rnd.gauss(0,8),b_+rnd.gauss(0,5)); put(cone(.018,.018,.09,5,stem),x,y); put(cone(.06,.01,.06,8,mat('mush','#c85060',.7)),x,y,.08)
# ---- 카메라 · 빛
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=576/PX
co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
d=Vector((0,math.cos(TH),-math.sin(TH))); co.location=-d*30; co.rotation_euler=(math.pi/2-TH,0,0)
wo=bpy.data.worlds.new('w'); sc.world=wo; wo.use_nodes=True; bg=wo.node_tree.nodes['Background']
SUNS=[]
def sun(rx,ry,col,e,ang):
    l=bpy.data.lights.new('s','SUN'); l.color=lin(col)[:3]; l.energy=e; l.angle=math.radians(ang)
    o=bpy.data.objects.new('s',l); sc.collection.objects.link(o); o.rotation_euler=(math.radians(rx),math.radians(ry),0); SUNS.append(o)
sc.render.engine='CYCLES'; sc.cycles.samples=40; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4
sc.render.resolution_x=576; sc.render.resolution_y=324; sc.render.filter_size=.4
sc.view_settings.view_transform='AgX'; sc.view_settings.look='None'
def shot(name,suns,wc,ws,ex):
    global SUNS
    for o in SUNS: bpy.data.objects.remove(o)
    SUNS=[]
    for s in suns: sun(*s)
    bg.inputs['Color'].default_value=lin(wc); bg.inputs['Strength'].default_value=ws; sc.view_settings.exposure=ex
    sc.render.filepath=f'/tmp/b/w/{KIND}_'+name; bpy.ops.render.render(write_still=True)
shot('night.png',[(24,-42,'#a9c0ff',2.6,14),(-35,45,'#7a5cc8',.8,40)],'#4a5590',1.0,.55)
shot('lit.png',[(18,-20,'#ffdcb0',3.3,25),(-10,40,'#ffb880',1.0,40)],'#b09c90',1.0,.45)
ds=src[src.index("# 외곽선용"):].replace("/tmp/h/depth2.png","/tmp/b/w/"+KIND+"_depth.png"); exec(ds)
