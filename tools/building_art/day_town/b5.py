from h import *
def board(c,x,y,w,h,ramp):
    """의뢰 게시판: 지붕까지 x,y,w,h 안에"""
    for q in (x+3,x+w-6): c.idx(c.rect(q,y+8,3,h-8),DWOOD,np.where(c.X==q,4,2))
    ph=min(int(h*.62),28);c.planks(x+2,y+6,w-4,ph,WOOD,6,seed=3,base=3,horiz=True);c.roof(x,x+w-1,y,y+5,3,ramp,seed=7,rh=4,tw=5,fascia=False)
    n=(w-8)//9
    for r in range(2):
        for k in range(n):
            q=(k*3+r*5)%3;a,b2,ww,hh=x+5+k*((w-10)//n),y+9+r*(ph//2-1)+q%2,6+q%2,min(ph//2-4,7)+q%2;c.idx(c.rect(a,b2,ww,hh),PLASTER,np.where((c.Y-b2)%3==2,2,4.4));c.put(c.rect(a+ww//2,b2,1,1),(216,70,70))
def batfin(c,x,y):
    """지붕 꼭대기 박쥐 (날개 끝이 뾰족하고 아래가 물결)"""
    cx=x+1;c.idx(c.rect(x,y+4,2,7),IRON,2)
    w=c.poly([(cx-1,y+2),(cx-5,y-2),(cx-12,y-4),(cx-11,y+4),(cx-8,y+2),(cx-6,y+5),(cx-3,y+3),(cx-1,y+6)])|c.poly([(cx,y+2),(cx+4,y-2),(cx+11,y-4),(cx+10,y+4),(cx+7,y+2),(cx+5,y+5),(cx+2,y+3),(cx,y+6)])
    c.idx(w,IRON,np.where(c.X<cx,2.4,1.4));c.idx(c.ell(cx,y+2,2.6,3),IRON,1);c.idx(c.rect(cx-2,y-3,1,3)|c.rect(cx+1,y-3,1,3),IRON,1);c.put(c.rect(cx-2,y+1,1,1)|c.rect(cx+1,y+1,1,1),(240,90,100))
def manor(bd):
    """1단계 큰 집. 창 · 문 · 게시판 자리는 house_life.gd · BOARD_BOX의 숫자 그대로"""
    c=C(96,140);b=134
    c.chimney(70,16,10,24);wall(c,8,80,84,b-8,'p',3,posts=(31,62));c.found(8,b-10,80,11,seed=4)
    c.roof(1,94,32,82,9,PLUM,seed=5);dormer(c,16,42,PLUM,1) if False else None
    wall(c,31,34,80,b-10,'p',6);c.stone(31,b-34,34,35,STONE,8,seed=8);c.gable(48,22,26,62,14,PLUM,seed=2,band=5);batfin(c,47,6)
    c.rw(48.5,66.5,5);c.ao(32,85,32,4,.3)
    for x in (17,67): c.window(x,92,12,13,box=True,seed=x)
    c.door(40,126,16,27,WOOD);c.idx(c.rect(47,104,1,22),DWOOD,0);c.lantern(32,104);c.lantern(60,104) if not bd else c.lantern(59,90)
    steps(c,48,127,(26,34,42));c.idx(c.rect(43,127,10,9),CLOTHR,np.where((c.X==43)|(c.X==52),4.4,2.7))
    c.ivy([(10,b-4),(10,112),(13,92)],4,seed=5,flowers=VI);c.pot(20,b-9,1)
    if bd: board(c,62,102,32,37,PLUM)
    else: c.pot(70,b-9,2);c.bush(86,b-3,7,5,seed=6,flowers=PK)
    c.bush(7,b-2,6,4,seed=3,flowers=[(238,92,104)]);c.tufts(b+3,2,92,5,10);return c.finish()
def castle3(bd):
    """3단계 밤의 성 144×244"""
    NS=R('2b2a4a','464873','6b6f9b','8f94b8','b4b9d2','dde0ea');V=PLUM
    c=C(144,244);b=236
    def tw(x,w,yt,bt,rh,s,over=5,fin='gold'):
        c.stone(x,yt,w,bt-yt,NS,9,seed=s,base=3);c.mul(c.rect(x+w*3//4,yt,w-w*3//4,bt-yt),(.78,.77,.88));c.tint(c.rect(x,yt,3,bt-yt),(235,235,255),.25);c.roof(x-over,x+w+over-1,yt-rh,yt-2,(w+2*over)/2-2.5,V,seed=s,p=1.35);c.ao(x,yt,w,6)
        cx=x+w//2;c.idx(c.rect(cx-1,yt-rh-8,2,8),GOLDR,3);c.idx(c.ell(cx,yt-rh-8,2.6),GOLDR,4.4)
    # 뒤쪽 작은 탑 둘과 가운데 큰 탑
    tw(30,20,94,150,50,3);tw(94,20,94,150,50,4);tw(50,44,72,190,58,5,6)
    wins(c,82,(57,77),9,15,arch=True,box=False)
    # 몸채
    c.stone(28,128,88,b-128,NS,10,seed=7);c.ao(28,128,88,6)
    for x in range(28,116,10): c.idx(c.rect(x,122,7,8),NS,np.where(c.Y==122,5,3.4))
    for x,s in ((6,8),(106,9)):
        tw(x,32,118,b,58,s);wins(c,130,(x+5,x+18),9,18,arch=True,box=False);bar(c,x-2,160,36,4,NS)
        if not(bd and x>50): banner(c,x+9,170,14,36);c.window(x+12,212,9,13,arch=True,box=False)
        else: banner(c,x+9,166,14,26,moon=True)
        bar(c,x-2,b-8,36,9,NS)
    # 가운데 박공과 달 창
    c.stone(50,140,44,b-140,NS,9,seed=11);c.gable(72,98,34,54,14,V,face='s',seed=6,band=5);moon(c,72,138,11)
    c.idx(c.rect(71,76,2,8),GOLDR,3);c.idx(c.ell(72,76,2.6),GOLDR,4.4)
    wins(c,166,(37,97),9,18,arch=True,box=True)
    c.idx(c.rect(54,160,36,3),GOLDR,np.where(c.Y==160,4.4,2.4));banner(c,58,165,8,16,moon=False);banner(c,78,165,8,16,moon=False)
    c.door(59,b-9,26,44,WOOD);c.idx(c.rect(71,196,1,31),DWOOD,0);c.lantern(51,196);c.lantern(88,196)
    steps(c,72,b-9,(40,50,60,70));c.idx(c.rect(64,b-9,16,13),CLOTHR,np.where((c.X==64)|(c.X==79),4.4,2.7));c.idx(c.rect(65,b-9,1,13)|c.rect(78,b-9,1,13),GOLDR,3.6)
    c.ivy([(8,b-4),(9,212),(13,190),(9,172)],6,seed=5,flowers=VI);c.ivy([(40,b-6),(39,206),(43,192)],4,seed=8,flowers=VI)
    c.pot(36,b-7,1)
    if bd: board(c,98,198,45,45,V)
    else: c.pot(99,b-7,2);c.ivy([(136,b-4),(134,210),(130,186)],5,seed=4,flowers=VI);c.bush(136,b-1,8,6,seed=6,flowers=RS)
    c.bush(8,b-1,8,6,seed=3,flowers=RS);c.tufts(b+5,2,140,5,12);return c.finish()
def portal_(broken):
    c=C(84,106);cx=42
    for k,(w,y) in enumerate(((58,92),(68,97),(78,102))): c.stone(cx-w//2,y,w,6,STONE,11,seed=k,base=3);c.idx(c.rect(cx-w//2,y,w,1),STONE,5)
    o=(c.ell(cx,38,30)&(c.Y<38))|c.rect(12,38,60,54);i=(c.ell(cx,38,20)&(c.Y<38))|c.rect(22,38,40,54);g=np.random.default_rng(3)
    if broken: cut=(c.X+noise(c.w,c.h,5,4)*7>46+ (c.Y-6)*.55)&(c.Y<50);o&=~cut;i&=~((c.X>46+(c.Y-6)*.55)&(c.Y<46))
    c.stone(0,0,1,1,STONE,9,seed=4,m=o&~i)
    ang=np.arctan2(38-c.Y-.5,c.X+.5-cx);d=np.hypot(c.X+.5-cx,c.Y+.5-38);ring=o&~i&(c.Y<38);k=((ang+6.28)/.33).astype(int);fr=((ang+6.28)/.33)%1
    c.idx(ring,STONE,np.where(fr<.12,1,3.6-(k%3==0)*.8+(d>28)*.9-(c.X>cx)*.5-(d<21.5)*1.4))
    for y in (36,64):
        c.idx(c.rect(10,y,14,4),STONE,np.where(c.Y==y,5,2.6))
        if not(broken and y<50): c.idx(c.rect(60,y,14,4),STONE,np.where(c.Y==y,5,2.6))
    if not broken:   # 꺼진 포탈: 어두운 보랏빛 유리
        c.idx(i,PORT,.5+(noise(c.w,c.h,8,4)-.3)*1.1);c.mul(i,(.62,.62,.72));c.tint(i&(((c.X+c.Y)%17)<3),(120,104,170),.18);c.mul(i&((c.Y<22)|(c.X<24)),(.75,.7,.9))
        c.idx(c.poly([(38,4),(46,4),(44,16),(40,16)]),STONE,np.where(c.X<42,5,3.4));c.put(c.rect(41,8,3,4),PORT[1])
        for y in (46,56,76): c.put(c.rect(15,y,3,5)|c.rect(66,y,3,5),PORT[1])
    else:
        c.idx(i&(c.Y>60),GRASS,1.2+noise(c.w,c.h,5,3)*1.6) if False else None
        for y in (56,76): c.put(c.rect(15,y,3,5),PORT[1])
        c.idx(c.line([(16,70),(20,76),(17,84)])|c.line([(64,58),(68,66),(65,72)]),STONE,1)
        for x,y,z in ((50,82,15),(62,86,14),(44,90,11),(56,92,13),(28,88,10),(70,98,10)): c.idx(c.rect(x,y,z,8),STONE,np.where(c.Y<y+3,4.9,3));c.idx(c.rect(x+z-2,y+2,2,6),STONE,1.7);c.put(c.rect(x+4,y+4,2,2),PORT[2]) if z>13 else None
    c.ivy([(12,92),(13,70),(18,50),(16,30)],5,seed=3,flowers=[(214,160,250)]);c.ivy([(71,92),(70,78)],4,seed=5);c.ivy([(20,26),(34,12)],3,seed=8) if broken else None
    c.bush(8,101,6,4,seed=2,flowers=[(198,160,250)]);c.tufts(106,6,78,4,9);return c.finish()
def plaza():
    c=C(104,128);cx,cy=52,82;X=c.X+.5-cx;Y_=(c.Y+.5-cy)*1.18;d=np.hypot(X,Y_)
    wm=R('6d6472','8c8288','b0a6a4','cbc1b6','ded5c6','efe8d8');ring=(d//8).astype(int);a=(np.arctan2(Y_,X)+np.pi)/(2*np.pi);cnt=np.maximum(6,(ring*8+4)*2*np.pi/13).astype(int);u=a*cnt+(ring%2)*.5;s=hs(u.astype(int)%cnt,ring,3);m=d<49+noise(c.w,c.h,5,3)*3
    i=2.9+(s%5==0)-(s%5==1)*.9;i=np.where((d%8<1.1)|(u%1<.09),1,i);i=np.where((ring==4)&(d%8>=1.1)&(u%1>=.09),i-1,i);c.idx(m,wm,i)
    c.idx(c.ell(cx,cy,13,11),STONE,np.where(c.ell(cx,cy,11,9.2),0,4));c.blooms(0,0,0) if False else None
    c.bush(cx,cy-1,11,8,seed=5,r=(1.5,2.6),flowers=[(238,92,104),(255,214,98),(250,240,228),(214,110,178)])
    c.idx(c.rect(cx-1,16,3,cy-18),WOOD,np.where(c.X==cx-1,4.6,2.6))   # 리본 기둥
    for k,(x,y,r) in enumerate(((14,66,CLOTHR),(30,76,GOLDR),(74,76,PLUM),(90,66,TEAL))):
        pts=[(cx,20),((cx+x)/2+(cx-x)*.12,(20+y)/2+6),(x,y)];c.idx(c.line(pts,3),r,3.6);c.idx(c.line([(p[0]-1,p[1]) for p in pts],1),r,5)
    c.idx(c.ell(cx+.5,17,6,3),LEAF,3);c.blooms(cx-5,15,11,4);c.idx(c.ell(cx+.5,10,4),GOLDR,4-(c.X-cx)/3)
    # 깃발 줄과 벤치 · 화분
    for x in (6,96): c.idx(c.rect(x,40,3,34),WOOD,np.where(c.X==x,4.4,2.4));c.idx(c.ell(x+1.5,39,2.6),GOLDR,4)
    for s0,x0 in ((1,8),(-1,96)):
        for k in range(5):
            x=x0+s0*(k*8+4);y=42-k*3+abs(k-2)*-1+4;c.idx(c.poly([(x-3,y),(x+3,y),(x,y+7)]),[CLOTHR,GOLDR,TEAL,PLASTER,PLUM][k],3.8)
    for x in (16,70): bar(c,x,112,18,3,WOOD);c.idx(c.rect(x+1,115,2,4)|c.rect(x+15,115,2,4),WOOD,2);c.idx(c.rect(x,106,18,3),WOOD,np.where(c.Y==106,4.6,3))
    c.pot(8,100,2);c.pot(88,100,4);c.tufts(126,16,88,4,8);return c.finish()
def fountain():
    c=C(72,90);cx=36
    def bowl(y,rx,ry,h,s): m=c.ell(cx,y+h,rx,ry)|c.rect(cx-rx,y,rx*2,h);c.stone(0,0,1,1,STONE,9,seed=s,base=4,m=m);c.a[m,:3]*=np.clip(1.1-(c.X-cx)/rx*.25,.7,1.2)[m][:,None];c.idx(c.ell(cx,y,rx,ry),STONE,4.8);w=c.ell(cx,y+.5,rx-3,ry-2);c.idx(w,WATER,3.4-((c.Y-y)/ry<-.3)*1.4);return w
    w=bowl(66,32,12,9,3)
    for x,y in ((16,64),(50,66),(28,73),(44,61),(22,69)): c.idx(c.rect(x,y,7,1)&w,WATER,5)
    c.stone(30,38,12,28,STONE,6,seed=5,base=4);c.mul(c.rect(38,38,4,28),(.78,.77,.86))
    for s0 in (-1,1):
        for k in (0,3,6): x=cx+s0*(13+k)-(s0<0)*1;c.idx(c.rect(int(x),38+k//3,2,30-k),WATER,4.6-(c.Y%4==0)*1.2)
    bowl(36,18,6,3,6);c.stone(33,20,6,14,STONE,5,seed=2,base=4);bowl(20,9,3.4,1,8)
    c.idx(c.rect(35,8,2,12),WATER,5)
    for s0 in (-1,1): c.idx(c.line([(cx,8),(cx+s0*4,6),(cx+s0*8,11),(cx+s0*9,18)],2),WATER,4.6)
    c.idx(c.ell(cx,7,2.5),WATER,5);c.bush(6,82,6,4,seed=3,flowers=RS);c.bush(66,83,6,4,seed=5,flowers=YL);c.tufts(88,8,64,3,8);return c.finish()
def bloodf():
    c=C(40,58);cx=20;BL=R('3c0d1c','6c1526','a3202f','cf3a40','ea6a5e','ffb8a0')
    def bowl(y,rx,ry,h,s): m=c.ell(cx,y+h,rx,ry)|c.rect(cx-rx,y,rx*2,h);c.stone(0,0,1,1,SLATE_,6,seed=s,base=3.4,m=m);c.a[m,:3]*=np.clip(1.1-(c.X-cx)/rx*.25,.7,1.2)[m][:,None];c.idx(c.ell(cx,y,rx,ry),SLATE_,4.6);w=c.ell(cx,y+.5,rx-2.5,ry-1.7);c.idx(w,BL,2.6);c.idx(c.rect(cx-rx//2,int(y),rx//2,1)&w,BL,4.4)
    SLATE_=R('3a3550','5a5474','857f9a','aaa4ba','cdc8d6','efeaf0')
    bowl(43,17,7,6,3);c.idx(c.rect(17,22,6,20),SLATE_,4-(c.X-17)*.4)
    for x in (10,28): c.idx(c.rect(x,24,2,19),BL,3.4-(c.Y%5==0)*1)
    bowl(22,11,4,2,5);batfin(c,19,6);c.idx(c.rect(19,13,2,9),BL,4)
    c.bush(5,54,4,3,seed=3,flowers=RS);c.bush(35,54,4,3,seed=4,flowers=RS);c.tufts(57,6,34,3,5);return c.finish()
def graveyard():
    c=C(72,80);b=76;c.idx(c.rect(4,18,64,b-20),GRASS,1.7+(noise(c.w,c.h,7,3)-.5)*1.6);c.idx(c.rect(31,44,10,b-46),DIRT,3+(noise(c.w,c.h,4,3)-.5)*1.6)
    for x in range(4,68,7): c.idx(c.rect(x,8,2,12),IRON,np.where(c.Y<10,4,2));c.idx(c.rect(x-1,9,4,1),IRON,4)
    c.idx(c.rect(4,12,64,1)|c.rect(4,18,64,1),IRON,2.6)
    for r in range(3):
        for k in range(4):
            x=8+k*16;y=36+r*16
            if r==2 and k in(1,2): continue
            c.idx(c.rect(x-1,y,12,5),DIRT,2.2);q=(k+r)%3
            if q==0: m=(c.ell(x+5,y-7,4.5)&(c.Y<y-6))|c.rect(x+1,y-7,9,8)
            elif q==1: m=c.rect(x+4,y-13,3,14)|c.rect(x+1,y-10,9,3)
            else: m=c.rect(x+1,y-9,9,10)
            c.idx(m,STONE,4.4-(c.X-x)*.25);c.idx(c.rect(x+3,y-5,5,1)|c.rect(x+3,y-3,5,1),STONE,2) if q!=1 else None
            if (k*3+r)%2==0: c.put(c.rect(x+1,y+1,2,2),(238,92,104));c.put(c.rect(x+4,y+2,2,2),(255,214,98))
    c.idx(c.rect(4,b-6,26,2)|c.rect(42,b-6,26,2),IRON,2.6)
    for x in (*range(4,30,6),*range(44,70,6)): c.idx(c.rect(x,b-11,2,11),IRON,np.where(c.Y<b-9,4,2))
    for x in (27,41): c.stone(x,b-15,6,15,STONE,5,seed=x,base=4);bar(c,x-1,b-17,8,3)
    c.bush(64,26,7,7,seed=3,ramp=PINE);c.bush(8,b-2,5,3,seed=5,flowers=WH);c.lantern(28,b-24);c.tufts(b+1,4,70,4,8);return c.finish()
# ── 소품 (크기는 옛 그림 그대로: 코드가 크기로 놓음) ──
def bell(k):
    c=C(36,48)
    for x in (5,27): c.idx(c.rect(x,14,4,30),WOOD,np.where(c.X==x,4.4,np.where(c.X==x+3,1.4,3)));c.stone(x-2,41,8,5,STONE,5,seed=x,base=4)
    c.roof(1,34,3,13,8,TERRA,seed=3,rh=4,tw=6);bar(c,5,16,26,2,WOOD);s=[0,-3,3][k];cx=18+s*.6
    m=(c.ell(cx,24,5,5)&(c.Y<25))|c.poly([(cx-5,24),(cx+4,24),(cx+7+s*.3,33-max(s,0)*.5),(cx-7+s*.3,33+min(s,0)*.5)]);c.idx(m,GOLDR,4.3-(c.X-cx+6)/12*2.6);c.idx(c.rect(int(cx-7+s*.3),32,14,2),GOLDR,np.where(c.Y==32,4.6,2))
    c.idx(c.rect(int(18+s),35,2,6),PLASTER,np.where(c.Y%2==0,4,2));c.tufts(47,3,33,4,5);return c.finish()
def torch(k):
    c=C(18,48);c.idx(c.rect(7,17,4,27),WOOD,np.where(c.X==7,4.2,np.where(c.X==10,1.4,3)));c.idx(c.rect(6,25,6,2)|c.rect(6,34,6,2),IRON,3);c.idx(c.rect(5,13,8,5),IRON,np.where(c.Y==13,4,2.2));c.stone(4,43,10,4,STONE,5,seed=2,base=4)
    if k is not None:
        h=[0,2,-2,1][k];s=[0,1,0,-1][k];c.put(c.poly([(4,12),(13,12),(13,7),(9+s,0+max(-h,0)),(5,6)]),(214,84,42));c.put(c.poly([(6,12),(11,12),(11,8),(9+s,4-h//2),(6,8)]),(250,166,62));c.put(c.rect(7,9,3,3),(255,240,170))
    else: c.idx(c.rect(6,11,6,2),IRON,.5)
    return c.finish()
def wallp():
    c=C(16,26);c.stone(0,0,16,26,STONE,8,seed=2,base=3);c.idx(c.rect(0,0,16,2),STONE,5);c.mul(c.rect(0,8,16,3),(.8,.79,.87));c.mul(c.rect(0,24,16,2),(.7,.7,.8));return c
def f_cart():
    c=C(40,28);c.idx(c.poly([(2,20),(6,8),(28,10),(31,20)]),WOOD,np.where((c.X+c.Y)%6==0,1.6,3));c.idx(c.line([(5,8),(28,10)],2),WOOD,4.6);c.idx(c.line([(2,20),(12,25)],2),WOOD,2.4);d=np.hypot(c.X-31,c.Y-18);a=np.arctan2(c.Y-18,c.X-31);c.idx(d<8,DWOOD,.6);c.idx((d<8)&((d>5.6)|(np.abs(np.sin(a*3))<.3)|(d<2)),WOOD,4.8-(c.Y-10)/9);c.ivy([(6,18),(14,12)],3,seed=2);c.tufts(27,2,38,3,9);return c.finish()
def f_fence():
    c=C(48,20);c.idx(c.rect(2,7,25,2)|c.rect(2,13,25,2),WOOD,3.6)
    for x in (4,12,20): c.idx(c.rect(x,2,4,16),WOOD,np.where(c.X==x,4.6,2.8))
    c.idx(c.line([(31,16),(40,4)],3)|c.line([(33,5),(43,16)],3),WOOD,3);c.tufts(19,2,46,4,9);return c.finish()
def f_house():
    c=C(80,56);n=noise(80,56,5,3);c.und.append(((c.ell(40,28,34,22)&(n>.25)),DIRT[np.clip(np.round(1.4+n*2),0,5).astype(int)]))
    g=np.random.default_rng(4)
    for x0,y0,x1,y1 in ((3,3,30,3),(46,3,74,3),(3,48,28,48),(54,48,74,48),(3,12,3,42),(70,12,70,40)):
        L=max(abs(x1-x0),abs(y1-y0));k=0
        while k<L:
            q=k/L;x,y=int(x0+(x1-x0)*q),int(y0+(y1-y0)*q);z=8+int(g.integers(0,3));c.idx(c.rect(x,y-1,z,7),STONE,np.where(c.Y<y+2,4.7,3));c.idx(c.rect(x+z-2,y+1,2,5),STONE,1.8);k+=10 if y0==y1 else 9
    for p,l in (((24,14,42,30),3),((58,18,20,38),3.6),((46,40,66,36),3)): c.idx(c.line([p[:2],p[2:]],5),DWOOD,1.6);c.idx(c.line([(p[0],p[1]-1),(p[2],p[3]-1)],3),WOOD,l)
    c.ivy([(5,40),(8,48),(20,50)],4,seed=3,flowers=WH);c.bush(66,14,5,4,seed=6);c.bush(14,20,4,3,seed=4,flowers=YL)
    c.tufts(34,12,30,3,6);c.tufts(46,34,54,6,6);return c.finish()
def f_pot():
    c=C(22,14);c.idx(c.ell(7,8,5.4,5),BRICK,3.6-(c.X-3)/8);c.idx(c.rect(4,1,7,2),BRICK,4.4);c.idx(c.poly([(13,12),(18,7),(20,12)]),BRICK,2.4);c.tufts(13,2,20,3,4);return c.finish()
def f_weed(k):
    c=C(24,16);c.tufts(15,2,22,k,14);c.tufts(13,5,19,k+3,7)
    c.finish();g=np.random.default_rng(k)
    for _ in range(4): x,y=int(g.uniform(3,20)),int(g.uniform(6,12));c.put(c.rect(x,y,2,2),[(250,240,228),(255,214,98)][k%2])
    return c
def f_well():
    c=C(32,32);m=c.ell(15,23,12,6)|c.rect(3,14,24,9);c.stone(0,0,1,1,STONE,7,seed=3,base=3.4,m=m);c.idx(c.ell(15,14,12,5),STONE,4.6);c.idx(c.ell(15,14.5,9,3.4),IRON,0);c.a[c.rect(20,8,8,5)]=0;c.idx(c.line([(5,9),(24,16)],3),WOOD,3.4);c.idx(c.rect(24,24,7,6),STONE,np.where(c.Y<26,4.8,3));c.ivy([(5,26),(6,16)],3,seed=2);c.tufts(31,2,30,3,8);return c.finish()
def qboard():
    c=C(40,60);board(c,2,10,36,46,TERRA);c.bush(5,55,4,3,seed=3,flowers=YL);c.tufts(58,4,36,3,5);return c.finish()
B={'quest_board':qboard,'manor':lambda:manor(0),'manor_board':lambda:manor(1),'castle':lambda:castle(False),'castle_board':castle,'castle_3':lambda:castle3(0),'castle_3_board':lambda:castle3(1),'portal':lambda:portal_(0),'portal_broken':lambda:portal_(1),'plaza':plaza,'fountain':fountain,'donor_fountain':bloodf,'graveyard':graveyard}
O={**{f'gate_bell_{k}':lambda k=k:bell(k) for k in range(3)},**{f'torch_{k}':lambda k=k:torch(k) for k in range(4)},'torch_off':lambda:torch(None),'wall':wallp}
F={'cart':f_cart,'fence':f_fence,'house':f_house,'pot':f_pot,'weed1':lambda:f_weed(1),'weed2':lambda:f_weed(2),'well':f_well}
if __name__=='__main__':
    from mk import mk
    mk(B,'/tmp/w/sh/a.png');mk({**O,**{'f_'+k:v for k,v in F.items()}},'/tmp/w/sh/b.png')
    import t4;mk({k:t4.S[k] for k in('canteen_3','tax_office_3','training_yard_2','training_yard_3','gallows_3','lumber_yard_2')},'/tmp/w/sh/c.png')
