from b1 import *
def dormitory():
    c=C(104,112);b=107
    c.chimney(18,6,9,22);c.chimney(78,6,9,22)
    c.roof(3,100,16,44,10,SLATE,seed=2)
    c.plaster(9,47,86,54,seed=2);c.ao(9,47,86,6)
    for x in (9,31,70,92): c.beam([(x+1,47),(x+1,100)],3)
    c.beam([(9,73),(94,73)],3);c.found(9,b-7,86,8,seed=1)
    for x in (16,78): c.window(x,54,9,11,box=False,shut=None);c.window(x,80,9,12,seed=x)
    c.plaster(34,40,36,60,seed=6);c.stone(34,76,36,b-76,STONE,8,seed=8)
    for x in (33,69): c.beam([(x+1,42),(x+1,76)],3)
    c.gable(52.5,18,27,26,14,SLATE,seed=5);c.beam([(33,75),(72,75)],3)
    c.window(41,52,9,12,seed=3);c.window(55,52,9,12,seed=5)
    c.rw(52.5,37,3.4,cross=False)
    c.door(45,b-1,14,23,WOOD);c.lantern(37,84);c.lantern(63,84)
    c.ivy([(94,100),(93,78),(88,60)],4,seed=4,flowers=[(250,240,228)])
    c.barrel(82,b-11);c.crate(91,b-9,9);c.bush(9,b-3,7,5,seed=2,flowers=[(238,92,104)]);c.bush(27,b-2,6,4,seed=5)
    c.tufts(b+1,6,98,3,12);return c.finish()
def carpenter():
    c=C(74,108);b=103
    # 오른쪽 열린 작업 헛간
    c.idx(c.rect(40,62,27,b-62),DWOOD,.6);c.planks(42,76,22,22,DWOOD,5,seed=2,base=1)
    for x in (39,66): c.idx(c.rect(x,58,4,b-58),WOOD,np.where(c.X==x,4,np.where(c.X==x+3,1,2.6)))
    c.roof(35,72,42,60,5,MOSS,seed=3)
    c.idx(c.rect(44,88,22,3),WOOD,np.where(c.Y==88,5,3));c.idx(c.rect(46,91,3,10)|c.rect(61,91,3,10),WOOD,2.4);c.idx(c.rect(48,85,14,3),WOOD,4.5)
    c.idx(c.line([(46,70),(52,64)],2),IRON,4);c.idx(c.rect(56,66,2,9),WOOD,3);c.idx(c.rect(54,66,6,3),IRON,4)
    # 본채 (좁고 높은 박공)
    c.planks(7,52,34,b-58,WOOD,5,seed=1,base=3);c.ao(7,54,34,4);c.found(7,b-7,34,8,seed=2)
    c.plaster(9,40,30,26,seed=3)
    for x in (7,38): c.beam([(x+1,42),(x+1,b-7)],3)
    c.beam([(7,66),(40,66)],3)
    c.gable(24,14,23,30,14,MOSS,seed=1)
    c.window(14,50,8,10,box=True,seed=1);c.window(27,50,8,10,box=True,seed=2)
    c.door(17,b-1,13,20,WOOD);c.sign(4,72,11,9);c.idx(c.rect(8,74,2,6),WOOD,1);c.idx(c.rect(6,74,6,2),IRON,2)
    c.idx(c.rect(23,24,2,8),WOOD,2)
    c.logs(42,b,2,3.4);c.bush(6,b-2,5,4,seed=4,flowers=[(255,214,98)])
    c.tufts(b+1,4,70,7,10);return c.finish()
def guild():
    """사냥꾼 길드 3단계: 돌탑 + 초록 지붕 본채"""
    c=C(76,148);b=143
    c.stone(46,46,23,b-46,STONE,8,seed=2);c.mul(c.rect(63,46,6,b-46),(.76,.76,.86));c.roof(41,74,10,45,14,MOSS,seed=6,p=1.4)
    c.idx(c.rect(57,2,2,8),GOLDR,3);c.idx(c.ell(58,3,2.3),GOLDR,4);c.ao(46,48,23,5)
    c.window(53,58,8,13,arch=True,box=False);c.window(53,88,8,13,arch=True,box=False);c.idx(c.rect(45,79,25,3),GOLDR,np.where(c.Y==79,4,2))
    c.stone(8,84,42,b-84,STONE,9,seed=4);c.plaster(8,60,42,28,seed=5)
    for x in (8,28,47): c.beam([(x+1,62),(x+1,86)],3)
    c.beam([(7,86),(51,86)],4);c.gable(29,28,28,34,16,MOSS,seed=2,band=5)
    c.window(14,68,8,11,box=True,seed=1);c.window(36,68,8,11,box=True,seed=3)
    # 뿔 장식
    c.idx(c.ell(29,52,4,5),PLASTER,3.4);c.idx(c.line([(26,49),(21,46),(20,40)],2)|c.line([(32,49),(37,46),(38,40)],2)|c.line([(21,46),(17,44)],2)|c.line([(37,46),(41,44)],2),DWOOD,1)
    c.door(20,b-1,17,26,MOSS);c.lantern(12,112);c.lantern(41,112)
    for x in (11,42): c.idx(c.poly([(x,90),(x+6,90),(x+6,106),(x+3,103),(x,106)]),MOSS,np.where(c.X==x,4,2.4));c.put(c.rect(x+2,94,2,4),GOLDR[4])
    c.ivy([(68,b-2),(67,120),(62,106)],4,seed=3);c.barrel(54,b-10);c.crate(62,b-9,9);c.bush(7,b-3,6,5,seed=8,flowers=[(255,214,98)])
    c.tufts(b+1,4,72,4,10);return c.finish()
def storehouse():
    c=C(76,104);b=99
    c.planks(8,48,58,b-56,WOOD,6,seed=4,base=3);c.ao(8,48,58,6);c.found(8,b-8,58,9,seed=6)
    c.roof(2,73,18,46,9,TERRA,seed=8)
    c.planks(16,42,42,b-50,WOOD,6,seed=6,base=3)
    c.gable(37,16,27,30,14,TERRA,face=WOOD,seed=3);c.ao(17,48,41,4,.3)
    c.idx(c.rect(31,34,12,12),WOOD,4.6);c.idx(c.rect(32,35,10,10),DWOOD,.7);c.sack(34,38,7,7)
    c.idx(c.rect(36,24,2,8),WOOD,4);c.idx(c.rect(36,30,1,5),PLASTER,1)
    # 큰 문
    c.idx(c.rect(21,58,32,b-58),WOOD,4.6);c.planks(23,60,28,b-60,DWOOD,5,seed=9,base=3)
    for x in (23,38): c.idx((c.line([(x,61),(x+12,b-2)],2)|c.line([(x+12,61),(x,b-2)],2)|c.rect(x,60,13,2)|c.rect(x,b-3,13,2)),WOOD,4)
    c.idx(c.rect(36,60,2,b-60),DWOOD,0);c.idx(c.rect(33,78,8,2),IRON,4)
    c.crate(58,b-11,11);c.crate(60,b-20,9);c.sack(8,b-9,9,9);c.sack(14,b-7,8,8);c.tufts(b+1,4,72,9,10);return c.finish()
def canteen():
    c=C(108,112);b=70
    apron(c,2,60,100,48,3)
    c.chimney(64,6,9,24);c.roof(5,80,16,42,9,TERRA,seed=5)
    c.plaster(11,45,64,24,seed=6);c.ao(11,45,64,5)
    for x in (11,42,72): c.beam([(x+1,45),(x+1,b)],3)
    c.found(11,b-5,64,7,seed=3);c.door(18,b+1,14,21,WOOD);c.window(47,50,9,10,seed=3);c.window(60,50,9,10,seed=4)
    # 줄무늬 차양
    for k in range(8):
        m=c.poly([(40+k*4,44),(44+k*4,44),(45+k*4,49),(40+k*4,49)]);c.idx(m,CLOTHR if k%2 else PLASTER,np.where(c.Y<46,4.4,3.3))
    # 간판
    c.idx(c.rect(89,48,3,38),WOOD,np.where(c.X==89,4,2));c.sign(79,36,24,17);c.idx(c.ell(91,45,7,4),BRICK,3);c.idx(c.rect(84,42,14,2),PLASTER,4);c.idx(c.rect(88,38,1,3)|c.rect(92,37,1,4),PLASTER,4)
    # 긴 식탁
    for y in (78,93):
        c.mul(c.rect(13,y+6,54,4),(.72,.7,.78));c.idx(c.rect(12,y,54,7),WOOD,np.where(c.Y==y,5,np.where(c.Y==y+6,1.6,3.6-((c.X//9)%3==0)*.6)));c.idx(c.rect(15,y+7,3,4)|c.rect(60,y+7,3,4),DWOOD,2)
        for k in range(6):
            x=16+k*8;c.idx(c.ell(x+2,y+2.5,3,1.9),PLASTER,4.4);c.idx(c.ell(x+2,y+2.5,1.8,1.),[BRICK,GOLDR,LEAF][k%3],3.5)
    c.idx(c.rect(80,96,18,4),DWOOD,1);c.put(c.ell(89,97,8,3),(246,140,52));c.put(c.ell(89,98,5,2),(255,222,110))
    c.idx(c.ell(89,89,9,7),IRON,2.6-(c.X-89)/9);c.idx(c.ell(89,84,8,2.6),BRICK,4);c.idx(c.ell(87,84,3,1),GOLDR,4);c.idx(c.ell(89,83,9,3)&~c.ell(89,84,8,2.6),IRON,4)
    c.bush(7,b+2,6,5,seed=4,flowers=[(238,92,104)]);c.pot(76,b-6,3);c.tufts(109,6,100,4,8);return c.finish()
def smithy():
    c=C(106,118);b=100
    apron(c,2,86,100,28,5,STONE)
    c.stone(15,6,14,34,STONE,7,seed=2);c.idx(c.rect(13,4,18,3),STONE,np.where(c.Y==4,5,3));c.idx(c.rect(18,3,8,2),IRON,0)
    c.stone(8,58,56,b-58,STONE,10,seed=3);c.ao(8,58,56,6);c.roof(2,68,28,56,9,SLATE,seed=4)
    c.gable(25,36,19,22,10,SLATE,face='stone',seed=6)
    c.door(18,b-1,14,23,WOOD);c.window(41,70,8,11,box=False);c.window(53,70,8,11,box=False)
    c.sign(38,87,20,9);c.idx(c.rect(42,90,12,2)|c.rect(45,92,5,3),IRON,1)
    # 화덕 헛간
    c.idx(c.rect(67,60,32,b-58),DWOOD,.5)
    c.stone(70,74,26,b-70,BRICK,7,seed=5);o=c.ell(83,90,9,9)&(c.Y<97);c.idx(o,IRON,0);c.put(c.ell(83,93,7,6)&o,(214,84,42));c.put(c.ell(83,94,5,4)&o,(250,166,62));c.put(c.ell(83,95,3,2.5)&o,(255,240,170))
    for x in (65,97): c.idx(c.rect(x,58,4,b-52),WOOD,np.where(c.X==x,4,np.where(c.X==x+3,1,2.6)))
    c.roof(61,104,42,58,5,WOOD,seed=9,rh=5,tw=9)
    # 모루 · 물통 · 무기걸이
    c.idx(c.rect(74,106,10,6),DWOOD,2.5);c.idx(c.poly([(68,100),(88,100),(85,104),(81,106),(76,106),(73,103)]),IRON,np.where(c.Y<102,5,3))
    c.barrel(91,b-1,9,11);c.idx(c.ell(95.5,b,3.5,1.3),WATER,4)
    c.idx(c.rect(10,98,26,3),WOOD,np.where(c.Y==98,4.5,2));c.idx(c.rect(10,98,3,14)|c.rect(33,98,3,14),WOOD,2.6)
    for x in (16,21,26): c.idx(c.rect(x,93,2,15),IRON,np.where(c.X==x,5,3));c.idx(c.rect(x-1,104,4,1),GOLDR,3)
    c.ivy([(10,98),(10,80),(14,64)],4,seed=7);c.tufts(115,6,98,4,8);return c.finish()
def kiln():
    c=C(74,92);b=82
    apron(c,2,70,68,20,4)
    c.stone(30,4,11,22,BRICK,6,seed=1);c.idx(c.rect(28,2,15,4),BRICK,np.where(c.Y==2,5,3))
    dome=c.ell(36,56,29,36)&(c.Y<b);c.stone(0,0,1,1,BRICK,9,seed=3,m=dome)
    u=(c.X-36)/29;v=(c.Y-50)/36;sh=np.clip(1.16-u*.42-v*.3,.6,1.28);c.a[dome,:3]*=sh[dome][:,None]
    for y in (40,60): m=dome&(c.Y>=y)&(c.Y<y+3);c.idx(m,IRON,np.where(c.Y==y,4,2)-u*1.2)
    a=(c.ell(36,70,13,13)|c.rect(23,70,27,14))&(c.Y<b);i=(c.ell(36,71,9,9)|c.rect(27,71,19,12))&(c.Y<b)
    c.idx(a,STONE,np.where((c.X+c.Y)%5==0,2,4));c.idx(i,IRON,0);c.put(c.ell(36,80,8,7)&i,(214,84,42));c.put(c.ell(36,81,6,4.5)&i,(250,166,62));c.put(c.ell(36,82,3.5,3)&i,(255,240,170))
    for r in range(3):
        for k in range(3-r): x=54+k*6+r*3;y=86-r*4;c.idx(c.rect(x,y-4,6,4),BRICK,np.where(c.Y==y-4,5,np.where(c.X==x+5,2,3.6)))
    c.logs(4,88,2,3.4);c.tufts(90,4,70,6,7);return c.finish()
def portal():
    c=C(84,106);cx=42
    for k,(w,y) in enumerate(((58,92),(68,97),(78,102))): c.stone(cx-w//2,y,w,6,STONE,11,seed=k,base=3);c.idx(c.rect(cx-w//2,y,w,1),STONE,5)
    o=(c.ell(cx,38,30)&(c.Y<38))|c.rect(12,38,60,54);i=(c.ell(cx,38,20)&(c.Y<38))|c.rect(22,38,40,54)
    c.stone(0,0,1,1,STONE,9,seed=4,m=o&~i)
    ang=np.arctan2(38-c.Y-.5,c.X+.5-cx);d=np.hypot(c.X+.5-cx,c.Y+.5-38);ring=o&~i&(c.Y<38);k=((ang+6.28)/.33).astype(int);fr=((ang+6.28)/.33)%1
    c.idx(ring,STONE,np.where(fr<.12,1,3.6-(k%3==0)*.8+(d>28)*.9-(c.X>cx)*.5-(d<21.5)*1.4))
    for y in (36,64): c.idx(c.rect(10,y,14,4)|c.rect(60,y,14,4),STONE,np.where(c.Y==y,5,2.6))
    dx=(c.X+.5-cx)/20;dy=(c.Y+.5-52)/36;rr=np.hypot(dx,dy);sw=np.sin(rr*9-np.arctan2(dy,dx)*2);n=noise(c.w,c.h,6,4)
    c.idx(i,PORT,1.4+rr*.4+(1-np.clip(rr,0,1))*2.2+sw*.75+(n-.5));c.mul(i&((c.Y<22)|(c.X<24)),(.75,.7,.9))
    g=np.random.default_rng(3)
    for _ in range(14): x=int(cx+g.uniform(-16,16));y=int(g.uniform(28,88));c.put(c.rect(x,y,1,2)&i,PORT[5])
    for y in (46,56,76): c.put(c.rect(15,y,3,5)|c.rect(66,y,3,5),PORT[4])
    c.idx(c.poly([(38,4),(46,4),(44,16),(40,16)]),STONE,np.where(c.X<42,5,3.4));c.put(c.rect(41,8,3,4),PORT[4])
    c.ivy([(12,92),(13,70),(18,50),(16,30)],5,seed=3,flowers=[(214,160,250)]);c.ivy([(71,92),(70,78)],4,seed=5)
    c.bush(8,101,6,4,seed=2,flowers=[(198,160,250)]);c.tufts(106,6,78,4,9);return c.finish()
def tax():
    c=C(74,98);b=92
    c.stone(8,44,56,b-50,STONE,10,seed=5,base=4);c.ao(8,44,56,6);c.found(8,b-7,56,8,seed=1)
    c.roof(3,70,14,42,8,TEAL,seed=4);c.plaster(20,40,33,14,seed=2);c.gable(36.5,12,26,28,12,TEAL,face='plaster',seed=2)
    c.idx(c.ell(36.5,32,6),GOLDR,2);c.idx(c.ell(36.2,31.7,5),GOLDR,4);c.idx(c.rect(36,28,1,8),GOLDR,2)
    c.stone(18,46,37,6,STONE,37,seed=2,base=4)
    for x in (19,48): c.idx(c.rect(x,52,6,b-58),STONE,5-(c.X-x)*.55);c.idx(c.rect(x-1,52,8,2)|c.rect(x-1,b-9,8,3),STONE,4.6)
    c.door(30,b-4,13,25,CLOTHR);c.window(10,60,7,12,arch=True,box=False);c.window(57,60,6,12,arch=True,box=False)
    for k,w in enumerate((30,38)): c.idx(c.rect(37-w//2,b-4+k*3,w,3),STONE,np.where(c.Y==b-4+k*3,5,3.2))
    c.crate(58,b-7,9);c.put(c.rect(60,b-9,5,2),GOLDR[4]);c.bush(8,b-2,6,4,seed=4,flowers=[(255,214,98)]);c.tufts(b+3,4,70,5,9);return c.finish()
def well():
    c=C(40,54)
    for x in (7,30): c.idx(c.rect(x,18,3,26),WOOD,np.where(c.X==x,4,2))
    c.idx(c.rect(8,22,24,2),WOOD,3);c.idx(c.rect(19,23,1,10),PLASTER,2);c.idx(c.rect(16,31,7,6),WOOD,np.where(c.Y==31,5,3));c.idx(c.rect(16,33,7,1),IRON,3)
    c.roof(3,36,5,17,6,TERRA,seed=2,rh=4,tw=6)
    m=c.ell(20,45,15,7)|c.rect(5,38,30,7);c.stone(5,38,1,1,STONE,7,seed=3,base=4,m=m)
    c.a[m,:3]*=np.clip(1.12-(c.X-20)/15*.25,.7,1.2)[m][:,None];c.idx(c.ell(20,38,15,5),STONE,4.6);c.idx(c.ell(20,38.5,12,3.6),WATER,1.6-(c.X-20)/12);c.idx(c.rect(13,38,7,1),WATER,4)
    c.idx(c.rect(16,30,7,6),WOOD,np.where(c.Y==30,5,3))
    c.bush(35,49,4,3,seed=3,flowers=[(255,214,98)]);c.tufts(53,4,34,4,6);return c.finish()
def farm():
    c=C(104,116)
    apron(c,2,54,98,60,2,BRICK*.0+R('4f3029','6a4232','7e5039','93623f','a87448','c08d58'))
    for y in range(60,110,8):
        c.idx(c.rect(6,y,90,2),DIRT,.2);c.idx(c.rect(6,y+2,90,3),DIRT,1.4)
        for x in range(7,50,4):
            h=9+int(hs(x,y)%3);c.idx(c.rect(x,y-h+2,1,h),HONEY,2.6);c.idx(c.rect(x-1,y-h,3,5),HONEY,np.where(c.X==x-1,5,np.where(c.X==x,4,2.6)));c.idx(c.rect(x+1,y-3,1,3),LEAF,3)
        for x in range(57,95,9): c.bush(x+1,y-1,4,3,seed=x*y,r=(1.4,2.2));c.idx(c.ell(x+.5,y-1.6,1.6,1.2),LEAF,4.6)
    b=54   # 헛간
    c.planks(6,30,42,b-30,CLOTHR,5,seed=2,base=3);c.roof(2,53,12,30,7,DWOOD,seed=3);c.gable(27,8,22,24,10,DWOOD,face=CLOTHR,seed=2)
    c.ao(8,32,40,4,.3);c.idx(c.rect(21,18,13,10),PLASTER,4.4);c.idx(c.rect(23,20,9,7),DWOOD,.8);c.idx(c.rect(23,24,9,3),HONEY,4)
    c.idx(c.rect(17,35,20,b-35),PLASTER,4.4);c.planks(19,37,16,b-37,CLOTHR,4,seed=4,base=2);c.idx(c.line([(19,37),(34,53)],2)|c.line([(34,37),(19,53)],2),PLASTER,4);c.found(6,b-4,42,5,seed=3)
    # 사일로
    m=c.rect(60,16,20,38);c.stone(60,16,20,38,STONE,8,seed=6,base=4);c.a[m,:3]*=np.clip(1.16-(c.X-60)/20*.5,.6,1.2)[m][:,None];c.roof(57,82,4,17,9,TERRA,seed=2,rh=5,tw=5,p=1.3)
    for k in (0,1): c.idx(c.rect(84+k*3,44-k*5,13-k*6,6+k*5),HONEY,np.where((c.Y%4)==0,2,4))
    # 허수아비
    c.idx(c.rect(52,66,2,20),WOOD,2.5);c.idx(c.rect(45,71,16,2),WOOD,3);c.idx(c.rect(48,70,10,9),SLATE,np.where(c.X<50,4,2.6));c.idx(c.ell(53,65,4),HONEY,4.4);c.idx(c.rect(47,62,12,2)|c.rect(50,58,6,4),WOOD,3.4)
    c.fence(3,115,13);c.tufts(116,4,98,4,7);return c.finish()
def yard():
    c=C(132,116)
    apron(c,2,8,128,104,8);m=c.ell(66,74,46,22);ring=m&~c.ell(66,74,44,20.5);n=noise(c.w,c.h,4,3);c.idx(m,DIRT,3.8+(n-.5)*1.6);c.idx(ring&(n>.24),PLASTER,4.4)
    c.fence(6,18,8);c.fence(72,18,8);c.fence(6,113,6);c.fence(84,113,6)
    for x in (34,80):
        c.mul(c.ell(x+6,47,9,3),(.72,.7,.78));c.idx(c.rect(x-2,32,4,15),WOOD,np.where(c.X<x,4,2));c.idx(c.rect(x-12,23,25,3),WOOD,np.where(c.Y==23,5,3))
        c.idx(c.ell(x,28,8,9),HONEY,4.2-(c.X-x+8)/16*2.2);c.idx(c.rect(x-8,26,16,1)|c.rect(x-7,32,15,1),WOOD,2);c.put(c.ell(x,29,4),PLASTER[4]);c.put(c.ell(x,29,2.8),CLOTHR[3]);c.put(c.ell(x,29,1.3),PLASTER[5])
        c.idx(c.ell(x,15,5.5),PLASTER,4-(c.X-x+5)/10*1.6);c.idx(c.ell(x,11,6,2.6),IRON,4-(c.X-x+5)/10*2);c.put(c.rect(x-3,15,1,2)|c.rect(x+2,15,1,2),DWOOD[0])
    for x in (100,124): c.idx(c.rect(x,22,3,26),WOOD,np.where(c.X==x,4,2))
    for y in (26,38): c.idx(c.rect(100,y,27,3),WOOD,np.where(c.Y==y,5,2.6))
    for k,x in enumerate((105,109,113)): c.idx(c.rect(x,18,2,28),IRON if k%2 else WOOD,np.where(c.X==x,5,3));c.idx(c.rect(x-1,38,4,1),GOLDR,3)
    c.idx(c.ell(120,34,5),SLATE,3);c.idx(c.ell(120,34,2),GOLDR,4);c.idx(c.ell(120,34,5)&~c.ell(120,34,4),IRON,4)
    c.barrel(6,40);c.bush(6,108,5,4,seed=1,flowers=[(250,240,228)]);c.bush(127,109,5,4,seed=2);return c.finish()
def shop():
    c=C(78,100);b=94
    apron(c,2,82,74,16,3,STONE)
    c.plaster(10,48,56,b-54,seed=4);c.roof(3,73,20,46,8,TEAL,seed=3);c.ao(10,48,56,4);c.gable(38,16,25,30,14,TEAL,seed=6)
    for x in (10,63): c.beam([(x+1,48),(x+1,b-6)],3)
    c.window(33,32,10,11,box=True,seed=3);c.idx(c.rect(13,64,50,16),DWOOD,.5)
    for k,x in enumerate(range(15,60,6)): c.idx(c.rect(x,67,3,5),[PORT,WATER,CLOTHR,GOLDR][k%4],3.4);c.idx(c.rect(x-1,72,6,1),WOOD,3)
    for k in range(10):
        m=c.poly([(8+k*6,52),(14+k*6,52),(14.5+k*6,62),(7.5+k*6,62)])|(c.ell(11+k*6,62,3.1,3)&(c.Y>=62));c.idx(m,CLOTHR if k%2==0 else PLASTER,4.4-(c.Y-52)/12*1.8)
    c.idx(c.rect(9,78,58,12),WOOD,np.where(c.Y==78,5,np.where((c.X-9)%8==7,1.6,3)));c.found(9,b-5,58,5,seed=2)
    for k in range(5): c.idx(c.ell(15+k*4,76.5,2.4),CLOTHR,4-(k%2))
    for k in range(3): c.idx(c.ell(37+k*5,77,3,2),GOLDR,3.4)
    for k in range(4): c.idx(c.ell(53+k*3.4,76,2),LEAF,4)
    c.idx(c.rect(66,46,10,2),WOOD,3);c.idx(c.ell(73,54,5),GOLDR,2);c.idx(c.ell(72.6,53.6,4),GOLDR,4.2);c.idx(c.rect(72,51,1,6),GOLDR,2)
    c.crate(3,b-8,10);c.barrel(66,b-9);c.pot(14,b-9,5);c.tufts(99,4,72,4,6);return c.finish()
def shed(c,x0,x1,y0,y1,b,ramp=WOOD,seed=1):
    c.idx(c.rect(x0+4,y1,x1-x0-8,b-y1),DWOOD,.6)
    for x in (x0+3,x1-6): c.idx(c.rect(x,y1,4,b-y1),WOOD,np.where(c.X==x,4,np.where(c.X==x+3,1,2.6)))
    c.roof(x0,x1,y0,y1,6,ramp,seed=seed,rh=5,tw=9)
def lumber():
    c=C(74,92);apron(c,2,50,70,40,6);b=66
    shed(c,6,68,14,34,b,HONEY,2)
    for y in range(44,64,5): c.idx(c.rect(14,y,46,4),WOOD,np.where(c.Y==y,5,np.where(c.Y==y+3,1.4,3.4)))
    c.logs(7,82,3,4.6);c.idx(c.rect(48,70,14,10),DWOOD,3-(c.X-48)/14*2);c.idx(c.ell(55,70,7,3),WOOD,4.6);c.idx(c.ell(55,70,4,1.6),WOOD,3.4)
    c.idx(c.line([(56,69),(66,56)],2),WOOD,4);c.idx(c.poly([(52,60),(59,61),(58,69),(54,67)]),IRON,4.4)
    for k in range(14): c.put(c.rect(40+int(hs(k)%28),80+int(hs(k,3)%7),2,1),HONEY[4])
    c.tufts(90,4,70,6,8);return c.finish()
def sawmill():
    c=C(74,96);apron(c,2,58,70,36,7);b=80
    shed(c,6,68,18,40,b,TERRA,5);c.planks(10,40,22,b-40,WOOD,5,seed=3,base=3)
    c.idx(c.ell(46,64,10),IRON,4);c.idx(c.ell(46,64,8.6),IRON,3);c.idx(c.ell(46,64,3),IRON,1);c.idx(c.rect(33,64,30,6),WOOD,np.where(c.Y==64,5,3));c.idx(c.rect(35,70,3,10)|c.rect(57,70,3,10),WOOD,2.4)
    d=np.hypot(c.X-14,c.Y-72);a=np.arctan2(c.Y-72,c.X-14);w=(d<16)&((d>12.5)|(np.abs(np.sin(a*4))<.22)|(d<3));c.idx(w,WOOD,3.4-(c.Y-72)/16)
    for y in range(83,92,4): c.idx(c.rect(44,y,24,3),WOOD,np.where(c.Y==y,5,2.6))
    c.tufts(95,4,70,6,8);return c.finish()
def quarry():
    c=C(74,92);apron(c,2,50,70,40,6,STONE*.0+R('5b5560','777078','918a8e','aaa3a2','c2bbb4','ddd6ca'))
    for (pts,l) in (([(6,62),(8,30),(20,14),(38,8),(56,16),(66,34),(68,62)],3.2),([(8,30),(20,14),(38,8),(56,16),(60,24),(40,22),(22,28)],4.5),([(56,16),(66,34),(68,62),(54,62),(52,28)],2)):
        m=c.poly(pts);c.idx(m,STONE,l+(noise(c.w,c.h,5,4)-.5)*1.3)
    for y in (34,46,58): c.idx(c.rect(10,y,44,2)&c.poly([(6,62),(8,30),(60,24),(68,62)]),STONE,1.3);c.idx(c.rect(10,y+2,44,1),STONE,4.6)
    for x,y in ((22,36),(38,36),(30,48),(46,48),(18,48)): c.idx(c.rect(x,y,1,10),STONE,1.4)
    c.bush(14,26,6,4,seed=2);c.bush(52,15,6,4,seed=6);c.ivy([(62,32),(64,48)],3,seed=2)
    for x,y,z in ((6,78,11),(15,82,10),(10,71,10),(54,82,9)): c.idx(c.rect(x,y-6,z,8),STONE,np.where(c.Y<y-3,4.8,3));c.idx(c.rect(x+z-2,y-3,2,5),STONE,1.8)
    c.idx(c.poly([(28,66),(52,66),(48,80),(32,80)]),WOOD,np.where(c.Y<68,4.6,2.8));c.idx(c.ell(40,65,10,4),STONE,4)
    for x in (34,46): c.idx(c.ell(x,82,4),IRON,2.4);c.idx(c.ell(x,82,1.5),IRON,4)
    c.tufts(90,4,70,6,7);return c.finish()
def fishing():
    c=C(118,146)
    n=noise(118,146,9,3);pond=((c.X-60)/(52+n*5))**2+((c.Y-100)/(38+n*5))**2<1;bank=((c.X-60)/(56+n*5))**2+((c.Y-100)/(42+n*5))**2<1
    c.idx(bank,DIRT,2.6+(n-.5)*2);d=((c.X-60)/52)**2+((c.Y-100)/38)**2;c.idx(pond,WATER,3.3-(1-np.clip(d,0,1))*2.2+(noise(118,146,4,5)-.5)*.9);c.idx(pond&np.roll(~pond,3,0),WATER,1)
    g=np.random.default_rng(5)
    for _ in range(18): x,y=int(g.uniform(20,96)),int(g.uniform(76,130));c.idx(c.rect(x,y,int(g.integers(4,10)),1)&pond,WATER,4.6)
    for x,y in ((30,122),(88,92),(94,112),(70,128)): c.idx(c.ell(x,y,5,2.6),LEAF,3.4);c.idx(c.ell(x-1,y-.6,3,1.3),LEAF,4.4);c.put(c.rect(x,y-2,2,2),(250,190,215))
    c.planks(8,42,42,34,WOOD,5,seed=3,base=3);c.ao(8,42,42,5);c.roof(2,56,16,40,8,TEAL,seed=3);c.door(14,76,12,20,WOOD);c.window(33,52,9,10,seed=3);c.sign(26,44,18,6)
    for k in range(9): c.idx(c.rect(4+k*8,76,7,13),WOOD,np.where(c.Y==76,4.6,np.where(c.X==4+k*8,4.3,3.2)))
    c.mul(c.rect(4,87,72,2),(.7,.7,.75))
    for x in (10,40,68): c.idx(c.rect(x,88,3,9),DWOOD,2)
    c.idx(c.poly([(52,106),(86,102),(80,114),(58,116)]),WOOD,2.4);c.idx(c.poly([(54,105),(84,102),(79,108),(60,110)]),WOOD,4);c.idx(c.poly([(59,105),(80,103),(77,107),(62,108)]),DWOOD,1);c.idx(c.line([(62,104),(50,96)],2),WOOD,4)
    for x in (76,108): c.idx(c.rect(x,38,3,36),WOOD,np.where(c.X==x,4,2))
    c.idx(c.rect(76,42,34,1),PLASTER,2)
    for k in range(4): c.idx(c.ell(83+k*7,49,2.3,5),WATER,4-(k%2));c.idx(c.poly([(81+k*7,57),(86+k*7,57),(83+k*7,53)]),WATER,2.6)
    c.barrel(52,65,8,10);c.bush(110,132,7,6,seed=3,flowers=[(255,214,98)]);c.bush(8,130,7,6,seed=4);c.tufts(144,10,108,3,8)
    for x in (16,20,100,104): c.idx(c.rect(x,112-(x%3)*2,1,14),LEAF,3);c.idx(c.rect(x-1,109-(x%3)*2,3,5),WOOD,2)
    return c.finish()
def flowerbed():
    c=C(20,22);c.stone(1,12,18,8,STONE,6,seed=2,base=4);c.idx(c.rect(3,11,14,5),DWOOD,1);c.bush(10,9,8,5,seed=4,r=(1.3,2.1),flowers=[(238,92,104),(255,214,98),(250,240,228),(214,110,178)]);return c.finish()
def herb():
    c=C(74,90);b=85;c.chimney(50,8,8,20);c.plaster(10,46,54,b-52,seed=2);c.roof(4,69,18,44,9,MOSS,seed=3);c.ao(10,46,54);c.found(10,b-6,54,7)
    for x in (10,61): c.beam([(x+1,46),(x+1,b-6)],3)
    c.gable(37,20,21,26,12,MOSS,seed=3);c.door(31,b-1,12,20,WOOD);c.window(15,58,8,10);c.window(51,58,8,10);c.ivy([(60,80),(62,50),(54,38)],5,seed=2,flowers=[(250,240,228)]);c.bush(9,b-3,7,5,seed=3,flowers=[(214,110,178)]);return c.finish()
# ── 폐허 · 돌 ──
def broken(c,m,seed,top,sz=9,base=3.2):
    e=noise(c.w,1,5,seed)[0]*8;m=m&(c.Y>=top+e[None,:]+((c.X//5)%3==0)*3);c.stone(0,0,1,1,STONE,sz,seed=seed,base=base,m=m);return m
def ruin(k):
    c=C(72,84);b=80;apron(c,3,b-22,66,24,k,GRASS);fl=[(250,240,228),(255,214,98)]
    if k==0:
        broken(c,c.rect(6,0,15,b-4),1,22);broken(c,c.rect(52,0,13,b-2),2,34);broken(c,c.rect(18,0,38,b-10),3,54);c.mul(c.rect(60,20,5,60),(.76,.76,.85))
        for x,y,z in ((24,72,12),(38,75,10),(30,66,9),(48,70,9)): c.idx(c.rect(x,y-4,z,8),STONE,np.where(c.Y<y-1,4.8,3))
    elif k==1:
        a=broken(c,c.rect(6,0,60,b-5),4,30);hole=c.ell(28,56,9)&(c.Y<56)|c.rect(19,56,18,18);c.idx(hole,DWOOD,.4);c.idx(c.ell(28,56,11.5)&~c.ell(28,56,9)&(c.Y<57),STONE,4.6);broken(c,c.rect(40,0,26,b-3),6,46)
    else:
        o=(c.ell(36,36,30,26)&~c.ell(36,38,20,18)&(c.Y<38)&(c.X<56))|c.rect(6,36,11,b-40);broken(c,o,2,4,7);broken(c,c.rect(54,0,11,b-4),5,42);broken(c,c.rect(6,0,58,b-1),7,66)
        c.idx(c.rect(36,72,18,9),STONE,4.5-(c.Y-72)/9*2.6);c.idx(c.ell(54,76.5,3,4.5),STONE,4.6)
    c.ivy([(9,b-5),(10,50),(14,38)],6,seed=k,flowers=fl);c.ivy([(62,b-5),(60,58)],5,seed=k+3);c.bush(8,b-3,7,5,seed=k,flowers=fl);c.bush(62,b-2,7,5,seed=k+4);c.bush(40,b-1,5,3,seed=k+6,flowers=[(214,110,178)]);c.tufts(b+2,5,66,k,12);return c.finish()
def ruinobj(k):
    c=C(36,46);b=43
    if k==0: broken(c,c.rect(3,0,30,b),3,14,8);c.ivy([(8,b),(10,24)],5,seed=1)
    elif k==1: broken(c,c.rect(3,0,16,b),5,8,8);broken(c,c.rect(3,0,30,b),6,26,8);c.ivy([(28,b),(24,30)],5,seed=3,flowers=[(250,240,228)])
    elif k==2:
        c.idx(c.rect(6,b-6,24,7),STONE,np.where(c.Y==b-6,5,3));m=c.rect(10,6,16,b-12)&(c.Y>6+(c.X%5)*1.3);c.idx(m,STONE,4.8-(c.X-10)/16*3-((c.X-10)%4==3)*1.1);c.ivy([(12,b-4),(14,28),(20,18)],4,seed=2)
    else:
        for x,y,z in ((4,36,13),(16,38,14),(10,29,13),(21,31,9)): c.idx(c.rect(x,y-4,z,9),STONE,np.where(c.Y<y-1,4.8,3));c.idx(c.rect(x+z-2,y-1,2,6),STONE,1.6)
        c.bush(6,b-3,5,4,seed=3)
    c.tufts(b+2,4,33,k,8);return c.finish()
def rock():
    c=C(38,34);n=noise(38,34,5,2)
    for pts,l in (([(3,29),(3,18),(9,8),(20,4),(30,10),(35,20),(34,29)],3),([(3,18),(9,8),(20,4),(28,9),(20,15),(9,18)],4.6),([(20,15),(28,9),(35,20),(34,29),(23,29)],1.9),([(9,10),(19,5),(22,8),(13,13)],5)): c.idx(c.poly(pts),STONE,l+(n-.5)*.9)
    for k in range(6): c.clump(6+k*2.4,16-k*1.5,2.2,LEAF,2.5+k%2,c.a[...,3]>0)
    c.tufts(32,3,34,2,9);return c.finish()
def signpost():
    c=C(44,50);c.idx(c.rect(20,4,4,44),WOOD,np.where(c.X==20,4.4,np.where(c.X==23,1.4,3)))
    for y,pts in ((10,[(6,10),(34,10),(40,15),(34,20),(6,20)]),(24,[(38,24),(10,24),(4,29),(10,34),(38,34)])): c.idx(c.poly(pts),WOOD,np.where(c.Y<=y,5,np.where(c.Y>=y+9,1.8,3.6)));c.idx(c.rect(13,y+4,16,2),DWOOD,1)
    c.bush(14,46,5,3,seed=2,flowers=[(255,214,98)]);c.tufts(49,8,38,3,8);return c.finish()
ALL={'dormitory':dormitory,'carpenter_2':carpenter,'hunters_guild_3':guild,'storehouse_2':storehouse,'canteen':canteen,'smithy':smithy,'brick_kiln':kiln,'portal_lit':portal,'tax_office':tax,'well':well,'farm':farm,'training_yard':yard,'shop':shop,'lumber_yard':lumber,'sawmill':sawmill,'quarry':quarry,'fishing_hut':fishing,'flowerbed':flowerbed,'herb_hut':herb,'ruin':lambda:ruin(1),'ruin_hall':lambda:ruin(0),'ruin_arch':lambda:ruin(2),'house':house,'house_b':lambda:house(1),'house_c':lambda:house(2),'hovel':hovel,'castle_board':castle}
OBJ={'tree':tree,'tree_b':lambda:tree(9,fruit=(226,78,70)),'tree_c':lambda:tree(14),'tree2':pine,'ruin_wall':lambda:ruinobj(0),'ruin_wall2':lambda:ruinobj(1),'ruin_pillar':lambda:ruinobj(2),'ruin_rubble':lambda:ruinobj(3),'rock':rock,'signpost':signpost}
