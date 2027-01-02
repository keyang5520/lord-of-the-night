from lib import *
def apron(c,x,y,w,h,seed=0,ramp=DIRT):
    """발밑 다진 흙 (가장자리 들쭉날쭉)"""
    n=noise(c.w,c.h,5,seed);d=np.minimum(np.minimum(c.X-x,x+w-1-c.X),np.minimum(c.Y-y,y+h-1-c.Y))
    m=d>n*6-1;i=np.clip(np.round(2.9+(noise(c.w,c.h,5,seed+9)-.5)*1.7-(d<n*6+1)*1.1),0,5).astype(int);c.und.append((m,ramp[i]))
def house(v=0):
    c=C(72,86);rf=[TERRA,TEAL,HONEY][v];sh=[TEAL,TERRA,MOSS][v];b=82
    c.chimney(50,8,8,20)
    c.roof(4,67,18,48,9,rf,seed=v)
    c.plaster(9,51,54,26,seed=v);c.ao(9,51,54)
    for x in (9,60): c.beam([(x+1,51),(x+1,76)],3)
    c.beam([(9,63),(62,63)],2)
    c.found(9,b-6,54,6,seed=v)
    # 앞으로 나온 박공
    gx=[25,46,25][v]
    c.plaster(gx-14,46,29,32,seed=v+4)
    for x in (gx-14,gx+13): c.beam([(x+1,46),(x+1,77)],3)
    c.found(gx-14,b-6,29,7,seed=v+2)
    c.gable(gx+.5,24,20,24,12,rf,seed=v+2)
    c.rw(gx+.5,40.5,3)
    c.ao(gx-13,48,27,4,.35)
    c.door(gx-4,b-1,10,18,[WOOD,CLOTHR,TEAL][v])
    wx=[46,16,46][v];c.window(wx,59,8,9,shut=sh,seed=v)
    c.lantern(gx+9,63)
    side=[(10,62),(62,62),(62,62)][v][0]
    c.ivy([(side,78),(side,60),(side+(4 if side<30 else -4),50)],4,seed=v,flowers=[(250,190,205)] if v!=1 else None)
    c.bush([57,10,58][v],b-4,7,5,seed=v+3,flowers=[(255,214,98),(250,240,228)])
    c.bush([8,62,9][v],b-3,5,4,seed=v+8)
    c.tufts(b+1,4,66,v,9);return c.finish()
def hovel():
    c=C(40,48);b=45
    c.planks(6,26,27,17,DWOOD,5,seed=2,base=3);c.ao(6,26,27,4)
    c.roof(2,37,9,27,10,HONEY,thatch=True,seed=4,p=1.4,fascia=False)
    for x in range(3,37,2): c.idx(c.rect(x,27,1,1+x*7%3),HONEY,2+x%3)
    c.door(11,b-1,9,14,WOOD,arch=False,sur=None);c.window(24,32,6,6,box=False)
    c.barrel(29,35,7,9);c.bush(5,b-3,4,4,seed=1,flowers=[(250,240,228)]);c.tufts(b+1,3,36,3,6);return c.finish()
def tree(seed=3,ramp=LEAF,fruit=None,w=52,h=66):
    c=C(w,h);g=np.random.default_rng(seed);cx=w/2
    c.idx(c.poly([(cx-4,38),(cx+3,38),(cx+5,h-4),(cx+8,h-2),(cx-8,h-2),(cx-5,h-5)]),DWOOD,3.4-(c.X-cx+5)/10*2.4)
    c.mul(c.rect(0,38,w,8),(.6,.6,.7))
    for x,y,rx,ry in ((cx-11,34,12,10),(cx+12,33,12,10),(cx,38,14,9),(cx-6,20,14,12),(cx+8,21,13,12),(cx,13,12,10)):
        lift=(26-y)/26
        P=[]
        for _ in range(int(rx*ry*.55)):
            a=g.random()*6.283;q=g.random()**.5;P.append((x+np.cos(a)*q*rx,y+np.sin(a)*q*ry))
        P.sort(key=lambda p:-p[1]+g.random()*4);c.idx(c.ell(x,y,rx,ry),ramp,.7)
        for px,py in P:
            l=1.95+lift*.8-((px-x)/rx)*1.05-((py-y)/ry)*1.75-(px-cx)/w*1.+g.random()*.5;c.clump(px,py,g.uniform(2.2,3.6),ramp,np.clip(l,.5,4.3))
    if fruit:
        for _ in range(7):
            x,y=int(cx+g.uniform(-16,16)),int(g.uniform(12,40));c.put(c.rect(x,y,3,3),np.array(fruit)*.75);c.put(c.rect(x,y,2,2),fruit);c.put(c.rect(x,y,1,1),(255,220,190))
    c.tufts(h-1,int(cx-9),int(cx+10),seed,6);return c.finish()
def pine(seed=5,w=48,h=72):
    c=C(w,h);g=np.random.default_rng(seed);cx=w/2
    c.idx(c.rect(int(cx)-3,h-14,7,12),DWOOD,3.2-(c.X-cx+3)/7*2);c.mul(c.rect(0,h-14,w,5),(.55,.55,.65))
    for top,bot,hw in ((38,62,21),(26,50,18),(14,37,14),(3,24,9)):
        P=[]
        for _ in range(int(hw*(bot-top)*.5)):
            t=g.random()**.7;x=cx+g.uniform(-1,1)*hw*t;P.append((x,top+(bot-top)*t+abs(x-cx)*.08,t))
        P.sort(key=lambda p:-p[1]+g.random()*3)
        c.idx(c.poly([(cx,top),(cx-hw+2,bot),(cx+hw-2,bot)]),PINE,.8)
        for x,y,t in P:
            u=(x-cx)/hw;l=2.9-u*1.1-t*1.3+g.random()*.6+(t>.9)*.6;c.clump(x,y,g.uniform(1.6,2.9),PINE,np.clip(l,.5,4.2))
    c.tufts(h-1,int(cx-8),int(cx+9),seed,5);return c.finish()
def castle(board=True):
    """영주 집 2단계 (의뢰 게시판 붙은 것) 128×172"""
    c=C(140,172);b=166;ox=6
    c.stone(ox+92,18,10,40,STONE,7,seed=9);c.idx(c.rect(ox+90,16,14,3),STONE,np.where(c.Y==16,5,3))   # 굴뚝
    # 탑
    c.stone(ox+4,46,38,b-50,STONE,9,seed=1,base=3);u=(c.X-ox-4)/38
    c.mul(c.rect(ox+34,46,8,b-50),(.74,.74,.84));c.tint(c.rect(ox+4,46,5,b-50),(255,240,205),.22)
    c.roof(ox-1,ox+47,12,44,19,PLUM,seed=3,p=1.5);c.idx(c.rect(ox+22,0,2,12),IRON,3);c.idx(c.poly([(ox+24,1),(ox+35,4),(ox+24,8)]),CLOTHR,3.4)
    c.ao(ox+4,47,38,6)
    c.window(ox+18,58,10,16,arch=True,box=False);c.window(ox+18,98,10,16,arch=True,box=True,seed=4)
    c.idx(c.rect(ox+3,88,40,3),STONE,np.where(c.Y==88,5,2.5))
    # 본채
    c.roof(ox+36,ox+126,36,66,8,PLUM,seed=5)
    c.plaster(ox+42,69,80,40,seed=3)
    c.stone(ox+42,106,80,b-110,STONE,9,seed=6);c.ao(ox+42,69,80,6)
    for x in (43,118): c.beam([(ox+x,69),(ox+x,106)],4)
    c.gable(ox+80,26,42,52,16,PLUM,seed=2,band=5)
    c.plaster(ox+46,77,68,28,seed=5);c.ao(ox+46,77,68,3,.3)
    for x in (46,62,79,97,113): c.beam([(ox+x,76),(ox+x,106)],4)
    c.beam([(ox+48,104),(ox+61,90)],2);c.beam([(ox+112,104),(ox+99,90)],2)
    c.beam([(ox+44,76),(ox+116,76)],3);c.beam([(ox+41,106),(ox+122,106)],4)
    c.idx(c.ell(ox+80,57,9),WOOD,4.2);c.idx(c.ell(ox+80,57,7.3),PORT,3-(c.Y-50)/8);c.lt|=c.ell(ox+80,57,7.3);c.idx((c.rect(ox+79,50,2,15)|c.rect(ox+73,56,15,2))&c.ell(ox+80,57,8),WOOD,3.4)
    c.window(ox+66,84,10,14,box=True,seed=1);c.window(ox+84,84,10,14,box=True,seed=2)
    # 현관
    c.door(ox+56,b-5,20,32,WOOD);c.lantern(ox+47,122);c.lantern(ox+81,122)
    for k,(w,y) in enumerate(((30,b-5),(38,b-2),(46,b+1))): c.idx(c.rect(ox+66-w//2,y,w,3),STONE,np.where(c.Y==y,5,3.2))
    c.idx(c.rect(ox+60,b-5,12,9),CLOTHR,np.where((c.X==ox+60)|(c.X==ox+71),4.4,2.7))
    c.found(ox+4,b-8,38,8,seed=4)
    if board:
        # 의뢰 게시판 (지금과 같은 자리)
        for x in (92,119): c.idx(c.rect(ox+x,122,3,b-120),DWOOD,np.where(c.X==ox+x,4,2))
        c.planks(ox+92,124,30,26,WOOD,6,seed=3,base=3,horiz=True);c.roof(ox+88,ox+125,114,121,4,TERRA,seed=7,rh=4,tw=5,fascia=False)
        for k,(x,y,w,h) in enumerate(((95,127,6,8),(104,126,7,9),(114,128,6,7),(97,138,7,8),(107,138,6,9),(115,138,5,7))): c.idx(c.rect(ox+x,y,w,h),PLASTER,np.where((c.Y-y)%3==2,2,4.4));c.put(c.rect(ox+x+w//2,y,1,1),(216,70,70))
    else:
        c.window(ox+100,122,10,14,seed=7);c.bush(ox+104,b-4,9,6,seed=9,flowers=[(238,92,104),(250,190,205)])
    c.ivy([(ox+6,b-6),(ox+7,130),(ox+12,112),(ox+6,96)],6,seed=5,flowers=[(214,110,178),(250,190,205)]);c.ivy([(ox+40,b-6),(ox+39,140)],3,seed=6)
    c.pot(ox+44,b-12,1);c.pot(ox+80,b-12,2);c.bush(ox+6,b,8,5,seed=3,flowers=[(238,92,104)])
    c.tufts(b+3,ox,ox+126,5,14);return c.finish()
