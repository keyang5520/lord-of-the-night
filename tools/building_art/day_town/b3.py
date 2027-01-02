from h import *
def carp(lv):
    c=C(74,108,up=28 if lv==3 else 0);b=103
    hy=48 if lv==1 else 42
    if lv==3:
        wall(c,40,26,36,62,'p',3);c.roof(36,72,12,35,7,MOSS,seed=6);wins(c,43,(49,),8,10)
    c.idx(c.rect(40,62,27,b-62),DWOOD,.6);c.planks(42,78,22,b-79,DWOOD,5,seed=2,base=1)
    for x in (39,66): c.idx(c.rect(x,60,4,b-60),WOOD,np.where(c.X==x,4,np.where(c.X==x+3,1,2.6)))
    c.roof(35,72,48 if lv==3 else 44,62,4,MOSS,seed=3)
    c.idx(c.rect(44,88,22,3),WOOD,np.where(c.Y==88,5,3));c.idx(c.rect(46,91,3,10)|c.rect(61,91,3,10),WOOD,2.4);c.idx(c.rect(48,85,14,3),WOOD,4.5)
    c.idx(c.line([(46,72),(52,66)],2),IRON,4);c.idx(c.rect(56,68,2,9),WOOD,3);c.idx(c.rect(54,68,6,3),IRON,4)
    if lv==1:
        wall(c,7,34,64,b-6,'w',1);c.found(7,b-6,34,7,seed=2);c.gable(24,42,23,26,14,MOSS,face=WOOD,seed=1);c.rw(24.5,62.5,3.4);c.door(11,b-1,12,19);c.window(28,82,7,8,box=False)
    else:
        wall(c,7,34,40,62,'p',3);wall(c,7,34,62,82,'p',5);wall(c,7,34,82,b-1,'s',2)
        c.gable(24,12,23,30,14,MOSS,seed=1);wins(c,44,(14,27));wins(c,66,(14,27),8,9,box=False);c.door(17,b-1,13,18)
        c.idx(c.rect(22,-22,3,36),WOOD,3);c.idx(c.rect(22,-22,34,3),WOOD,np.where(c.Y==-22,5,3));c.idx(c.line([(24,-8),(36,-20)],2),WOOD,2);c.idx(c.rect(52,-19,1,18),PLASTER,2);c.logs(46,8,1,3.4);c.idx(c.rect(45,1,16,7),WOOD,np.where(c.Y%3==0,5,3))
    c.sign(3,70,11,9);c.idx(c.rect(7,72,2,6),WOOD,1);c.idx(c.rect(5,72,6,2),IRON,2)
    c.logs(42,b,2,3.4);c.bush(6,b-2,5,4,seed=4,flowers=YL);c.tufts(b+1,4,70,7,10);return c.finish()
def store(lv):
    c=C(76,104,up=38 if lv==3 else 0);b=99
    if lv==1:
        wall(c,10,54,62,b-6,'w',4);c.found(10,b-7,54,8,seed=6);c.gable(37,30,32,34,14,TERRA,face=WOOD,seed=3);c.ao(11,65,52,3,.3)
        c.idx(c.rect(31,46,12,11),WOOD,4.6);c.idx(c.rect(32,47,10,9),DWOOD,.7);c.sack(33,49,8,7)
        c.idx(c.rect(24,68,26,b-68),WOOD,4.6);c.planks(26,70,22,b-70,DWOOD,5,seed=9,base=3)
        for x in (26,37): c.idx(c.line([(x,71),(x+10,b-2)],2)|c.rect(x,70,11,2)|c.rect(x,b-3,11,2),WOOD,4)
        c.idx(c.rect(36,70,2,b-70),DWOOD,0)
    else:
        wall(c,8,58,14,46,'p',7,posts=(28,42));wall(c,8,58,46,b-8,'s',4);c.found(8,b-8,58,9,seed=6);c.roof(2,73,-16,12,9,TERRA,seed=8)
        wall(c,18,38,8,46,'w',6);c.gable(37,-22,25,30,14,TERRA,face=WOOD,seed=3);c.ao(19,10,36,4,.3)
        wins(c,24,(11,56),6,9,box=False)
        c.idx(c.rect(29,16,17,20),WOOD,4.6);c.idx(c.rect(31,18,13,18),DWOOD,.7);c.crate(32,27,9);c.idx(c.rect(36,-10,3,20),WOOD,4);c.idx(c.rect(37,8,1,10),PLASTER,1)
        c.idx(c.rect(21,54,32,b-54),WOOD,4.6);c.planks(23,56,28,b-56,DWOOD,5,seed=9,base=3)
        for x in (23,38): c.idx((c.line([(x,57),(x+12,b-2)],2)|c.line([(x+12,57),(x,b-2)],2)|c.rect(x,56,13,2)|c.rect(x,b-3,13,2)),WOOD,4)
        c.idx(c.rect(36,56,2,b-56),DWOOD,0);c.idx(c.rect(33,78,8,2),IRON,4);c.crate(61,b-29,8);c.ivy([(10,b-8),(10,70),(13,54)],4,seed=3)
    c.crate(58,b-11,11);c.crate(60,b-20,9);c.sack(8,b-9,9,9);c.sack(14,b-7,8,8);c.tufts(b+1,4,72,9,10);return c.finish()
def horns(c,x,y):
    c.idx(c.ell(x,y+3,4,5),PLASTER,3.4);c.idx(c.line([(x-3,y),(x-8,y-3),(x-9,y-9)],2)|c.line([(x+3,y),(x+8,y-3),(x+9,y-9)],2)|c.line([(x-8,y-3),(x-12,y-5)],2)|c.line([(x+8,y-3),(x+12,y-5)],2),DWOOD,1);c.put(c.rect(x-3,y+2,2,2)|c.rect(x+1,y+2,2,2),DWOOD[0])
def guild12(lv):
    c=C(76,104,up=22 if lv==2 else 0);b=99
    if lv==1:
        wall(c,10,54,66,b,'s',4);wall(c,10,54,54,68,'p',5,posts=(28,43));c.gable(37,18,34,40,14,MOSS,seed=2,band=5);horns(c,37,46)
        wins(c,74,(15,51),8,10,box=False);c.door(29,b-1,16,25,MOSS);c.lantern(22,78);c.lantern(48,78)
        for x in (4,61): flag(c,x,54,18,MOSS)
    else:
        wall(c,10,54,64,b,'s',4);wall(c,10,54,34,64,'p',5,posts=(28,43));c.beam([(9,64),(65,64)],4);c.gable(37,-4,34,40,14,MOSS,seed=2,band=5);horns(c,37,24)
        wins(c,43,(15,34,51),8,11);wins(c,74,(15,51),8,10,box=False);c.door(29,b-1,16,27,MOSS);c.lantern(22,78);c.lantern(48,78);banner(c,12,68,0+1,1,MOSS,False)
        for x in (4,61): flag(c,x,46,18,MOSS)
        c.ivy([(63,b-2),(62,76),(58,66)],4,seed=3)
    c.barrel(60,b-10);c.bush(8,b-3,6,5,seed=8,flowers=YL);c.tufts(b+1,4,72,4,10);return c.finish()
def oven(c,x,b,r=12,seed=1):
    m=(c.ell(x,b-r,r,r+2)|c.rect(x-r,b-r,2*r,r))&(c.Y<b);c.stone(0,0,1,1,BRICK,7,seed=seed,m=m);c.mul(m&(c.X>x+r*.5),(.8,.78,.86))
    h=(c.ell(x,b-7,r*.55,6))&(c.Y<b-2);c.idx(c.ell(x,b-7,r*.55+2,8)&(c.Y<b-1),STONE,4);c.idx(h,IRON,0);c.fire(x,b-6,5,h)
def pretzel(c,x,y):
    c.idx(c.ell(x,y,6,5),WOOD,4.4);m=(c.ell(x-2,y-.5,2.6,2.6)&~c.ell(x-2,y-.5,1.2,1.2))|(c.ell(x+2,y-.5,2.6,2.6)&~c.ell(x+2,y-.5,1.2,1.2))|c.line([(x-3,y+2),(x+2,y+2)]);c.idx(m,BRICK,2.4)
def bread(c,x,y,n=4):
    for k in range(n): c.idx(c.ell(x+k*5,y,2.8,2),HONEY,3.9-(k%2)*.7);c.put(c.rect(int(x+k*5)-1,int(y)-1,1,1),HONEY[5])
def bakery(lv):
    c=C(74,100,up=[0,0,18,40][lv]);b=95
    if lv==1:
        c.chimney(14,14,9,24);wall(c,8,44,50,b-5,'p',2);c.found(8,b-6,44,7);c.roof(2,57,22,48,8,HONEY,seed=4)
        c.door(12,b-1,12,19);c.window(33,66,11,11,box=False);awn(c,28,57,6);bar(c,29,79,20,3,WOOD);bread(c,32,77.5);top=57
    elif lv==2:
        c.chimney(14,-6,9,24);wall(c,8,50,28,58,'p',2,posts=(32,));wall(c,8,50,58,b-5,'s',3);c.found(8,b-6,50,7);c.roof(2,63,0,26,8,HONEY,seed=4);dormer(c,34,-2,HONEY,3)
        wins(c,36,(15,43),9,11);c.door(12,b-1,12,21);c.window(33,70,14,11,box=False);awn(c,28,60,7);bar(c,29,83,24,3,WOOD);bread(c,32,81.5,5)
    else:
        c.chimney(9,-28,9,26);wall(c,8,58,10,42,'p',2,posts=());wall(c,8,58,42,b-5,'s',3);c.found(8,b-6,58,7);c.roof(2,71,-22,8,8,HONEY,seed=4)
        wall(c,20,34,10,42,'p',6);c.gable(37,-26,24,34,14,HONEY,seed=5);c.rw(37.5,-3.5,3.4);c.beam([(7,42),(66,42)],4);wins(c,20,(26,39),8,11);wins(c,20,(11,56),6,10,box=False)
        c.door(12,b-1,13,25);c.window(31,60,18,18,box=False);c.idx(c.rect(40,60,1,18),WOOD,3.4);awn(c,26,48,8);bar(c,28,81,26,3,WOOD);bread(c,31,79.5,5);bread(c,33,73,4);pretzel(c,18,58)
    oven(c,62,b,11,4);c.fx.append(['smoke',62,b-26,.8]);c.idx(c.rect(60,b-28,5,6),BRICK,3);
    if lv<3: c.idx(c.rect(50,54 if lv==1 else 60,12,2),WOOD,3);pretzel(c,59,62 if lv==1 else 67)
    c.sack(25,b-8,8,8);c.pot(3,b-9,2);c.tufts(b+1,4,70,3,9);return c.finish()
def mill(lv,sails=False):
    H=[0,124,148,172][lv];c=C(74,H);b=H-6;hy=[0,48,48,50][lv];cx=37
    rf=[0,HONEY,HONEY,TERRA][lv]
    t0=hy+10;tp=[0,16,16,15][lv];bt=[0,24,25,20][lv]
    if lv==1: base=b
    else: base=b-24
    t=np.clip((c.Y-t0)/max(base-t0,1),0,1);w=tp+(bt-tp)*t;m=(np.abs(c.X+.5-cx)<w)&(c.Y>=t0)&(c.Y<(base if lv>1 else b))
    u=(c.X+.5-cx)/w
    if lv==1:
        c.plaster(0,t0,1,base-t0,m=m,seed=2);lo=m&(c.Y>b-26+noise(c.w,c.h,4,3)*8);c.stone(0,0,1,1,STONE,8,seed=3,m=lo)
    else:
        c.plaster(0,t0,1,base-t0,m=m,seed=2)
        if lv==3:
            for y in (t0+26,base-16): c.idx(m&(c.Y>=y)&(c.Y<y+3),TERRA,np.where(c.Y==y,4.6,3)-u)
    c.a[m,:3]*=np.clip(1.02-np.clip(u,-.3,1)*.3,.68,1.06)[m][:,None]
    c.ao(0,t0,74,6)
    if lv>1:
        wall(c,8,58,b-28,b,'s',5);c.roof(3,70,b-42,b-30,6,rf,seed=7,rh=5)
        m2=m&(c.Y<b-30);  # 몸통이 지붕 앞
        c.plaster(0,t0,1,base-t0,m=m2&(c.Y>=b-46),seed=2);c.a[m2&(c.Y>=b-46),:3]*=np.clip(1.02-np.clip(u,-.3,1)*.3,.68,1.06)[m2&(c.Y>=b-46)][:,None]
        wins(c,b-20,(13,53),8,9)
    c.roof(cx-tp-7,cx+tp+6,8,t0-2,tp+4,rf,seed=3,rh=6,tw=6,p=1.35)
    c.idx(c.rect(cx-1,2,2,8),GOLDR,3);c.idx(c.ell(cx,3,2.2),GOLDR,4.4)
    c.idx(c.ell(cx,hy,5),DWOOD,2.4);c.idx(c.ell(cx,hy,3.4),DWOOD,1)
    for y in ([t0+20] if lv<3 else [t0+10,t0+36]): c.window(cx-4,y,8,10,seed=y)
    c.door(cx-6,b-1,12,19 if lv<3 else 21)
    if lv>1: c.lantern(cx+10,b-20)
    c.sack(53,b-9,10,10);c.sack(60,b-7,8,8);c.sack(56,b-15,8,8) if lv>1 else None;c.bush(8 if lv>1 else 12,b-3,6,5,seed=4,flowers=YL);c.ivy([(cx-bt+2 if lv==1 else 10,b-4),(cx-bt+4 if lv==1 else 11,b-26)],4,seed=3)
    if sails:
        L=[0,26,26,30][lv]
        for i in range(4):
            a=np.pi/4+i*np.pi/2;d=np.array([np.cos(a),np.sin(a)]);s=np.array([-d[1],d[0]]);h=np.array([cx,hy])
            c.idx(c.poly([tuple(h+d*8+s*1),tuple(h+d*L+s*1),tuple(h+d*L+s*7),tuple(h+d*8+s*7)]),PLASTER,4.5);
            for k in range(10,L,5): c.idx(c.line([tuple(h+d*k+s*1),tuple(h+d*k+s*7)]),PLASTER,2)
            c.idx(c.line([tuple(h),tuple(h+d*L)],2),DWOOD,2.4)
        c.idx(c.ell(cx,hy,3.4),DWOOD,3.6)
    c.tufts(b+1,6,68,4,9);return c.finish()
def lodge(lv):
    c=C(74,100,up=[0,0,22,46][lv]);b=95
    def logw(x,w,y0,y1):
        for y in range(y0,y1,5): c.idx(c.rect(x,y,w,5),WOOD,np.where(c.Y==y,4.4,np.where(c.Y==y+4,1,3-((c.X*7+y*3)%23<2)*1)))
        for y in range(y0,y1,5):
            for q in (x-1,x+w-3): c.idx(c.ell(q+2,y+2.5,2.6,2.5),WOOD,4.6);c.idx(c.rect(q+1,y+2,2,1),WOOD,2.4)
        c.ao(x,y0,w,5)
    if lv==1:
        logw(8,48,62,b-5);c.found(8,b-6,48,7);c.roof(2,61,34,60,8,DWOOD,seed=2);c.gable(32,34,22,26,10,DWOOD,face=WOOD,seed=4);horns(c,32,53);c.door(13,b-1,13,20);c.window(37,70,10,10)
    elif lv==2:
        wall(c,8,50,38,64,'p',3,posts=(32,));logw(8,50,64,b-5);c.found(8,b-6,50,7);c.roof(2,63,8,36,8,DWOOD,seed=2);c.gable(33,8,23,28,10,DWOOD,seed=4);horns(c,33,30);wins(c,45,(15,43),8,10);c.door(13,b-1,13,22);c.window(38,71,11,10,box=False)
    else:
        spire(c,46,22,-4,b,34,DWOOD,5);c.window(53,6,7,12,arch=True,box=False);c.window(53,40,7,12,arch=True,box=False)
        wall(c,8,44,34,64,'p',3,posts=(28,));logw(8,44,64,b-5);c.found(8,b-6,44,7);c.gable(30,-10,29,46,14,DWOOD,seed=4);horns(c,30,22);wins(c,42,(14,38),8,11);c.door(13,b-1,13,23);c.window(35,71,10,10,box=False);banner(c,52,60,11,20,MOSS)
    c.idx(c.rect(60,70,2,b-70)|c.rect(70,70,2,b-70)|c.rect(58,69,15,2),WOOD,np.where(c.Y<71,4.6,2.8))   # 가죽 말리는 틀
    c.idx(c.poly([(62,72),(70,72),(69,80),(71,87),(66,90),(61,87),(63,80)]),HONEY,3-(c.X-62)/8)
    c.logs(26,b,2,3.2);c.bush(6,b-3,5,4,seed=3,flowers=WH);c.tufts(b+1,4,70,8,9);return c.finish()
def forager(lv):
    c=C(74,96,up=[0,0,20,44][lv]);b=91;rf=MOSS
    if lv<3:
        dy=0 if lv==1 else -20
        if lv==2: wall(c,12,46,36,66,'p',3)
        wall(c,12,46,58 if lv==1 else 64,b-5,'w',2);c.found(12,b-6,46,7)
        c.roof(3,67,22+dy,58+dy,25,LEAF,thatch=True,seed=4,p=1.5,fascia=False);g=np.random.default_rng(3)
        for _ in range(60):
            y=g.uniform(26,57);q=(y-22)/36;x=35+g.uniform(-1,1)*(7+25*q**1.5);c.clump(x,y+dy,g.uniform(2,3.2),LEAF,np.clip(3.4-(x-35)/26-g.random(),1,4.4),c.a[...,3]>0)
        for x in range(6,66,6): q=x*7%5;c.put(c.rect(x,55+dy-q%3,2,2),[(238,92,104),(255,214,98),(250,240,228)][q%3])
        if lv==2: wins(c,46,(19,43),8,10)
        c.door(17,b-1,12,19);c.window(38,69 if lv==1 else 70,10,9)
    else:
        spire(c,8,24,2,b,36,MOSS,3,k='p');c.window(16,12,8,12,arch=True);c.window(16,42,8,12,arch=True);wall(c,8,24,66,b,'s',4);c.door(14,b-1,12,19)
        wall(c,32,34,34,64,'p',5);wall(c,32,34,64,b-1,'w',6);c.roof(28,71,8,33,7,MOSS,seed=5);dormer(c,50,6,MOSS,2);wins(c,42,(38,52),8,11)
        m=c.rect(38,70,24,17);c.idx(c.rect(36,68,28,21),WOOD,4.4);c.idx(m,WATER,2.4);c.lt|=m
        for x in (45,53): c.idx(c.rect(x,70,2,17),WOOD,3.6)
        for x in (41,49,57): c.bush(x,84,3,3,seed=x,r=(1.2,2),flowers=RS)
    for k,x in enumerate((6,30,40)):   # 과일 바구니
        c.idx(c.poly([(x,b-5),(x+10,b-5),(x+8,b+1),(x+2,b+1)]),HONEY,np.where(c.Y%2==0,3.6,2))
        for q in range(3): c.put(c.ell(x+2.5+q*2.6,b-6-(q==1),1.9),[(226,70,70),(150,90,210),(250,196,70)][k])
    c.bush(63,b-7,8,8,seed=7,flowers=[(226,62,84)]);c.tufts(b+1,4,70,8,9);return c.finish()
def rail(c,x0,x1,y):
    for x in range(x0,x1,5): c.idx(c.rect(x,y-1,3,5),DWOOD,2.4)
    c.idx(c.rect(x0,y,x1-x0,1)|c.rect(x0,y+3,x1-x0,1),IRON,4)
def cart(c,x,b,ramp=STONE):
    c.idx(c.ell(x+8,b-12,8,4),ramp,3.6);c.put(c.rect(x+4,b-14,2,2)|c.rect(x+10,b-13,2,2),(236,150,90));c.idx(c.poly([(x,b-12),(x+17,b-12),(x+14,b-3),(x+3,b-3)]),WOOD,np.where(c.Y<b-10,4.6,2.8));
    for q in (x+4,x+13): c.idx(c.ell(q,b-2,3),IRON,2.4);c.idx(c.ell(q,b-2,1.2),IRON,4)
def mine(lv):
    c=C(74,98,up=[0,0,28,60][lv]);b=93;apron(c,2,b-20,70,24,6)
    def rock(pts,l,s=5): m=c.poly(pts);c.idx(m,STONE,l+(noise(c.w,c.h,5,s)-.5)*1.3);return m
    rock([(4,b-4),(6,56),(16,34),(32,24),(50,26),(64,42),(70,64),(70,b-4)],3);rock([(6,56),(16,34),(32,24),(50,26),(56,34),(38,42),(20,48)],4.4,4);rock([(56,34),(64,42),(70,64),(70,b-4),(58,b-4),(54,52)],1.9,3)
    for (x,y) in ((12,62),(18,56),(60,58)): c.idx(c.line([(x,y),(x+5,y+6),(x+3,y+12)]),STONE,1.2)
    # 입구
    c.idx(c.rect(22,56,30,b-58),IRON,0);c.idx(c.rect(26,60,22,b-62),IRON,.0)
    for x in (20,49): c.idx(c.rect(x,54,5,b-55),WOOD,np.where(c.X==x,4.6,np.where(c.X==x+4,1.2,3)))
    bar(c,16,50,42,6,WOOD);c.idx(c.line([(25,63),(31,56)],2)|c.line([(48,63),(42,56)],2),WOOD,3)
    c.lantern(14,60);c.lantern(54,60)
    for k in range(7): y=b-26+k*4;w=6+k*1;c.idx(c.rect(37-w,y,2*w,2),DWOOD,2.6)
    c.idx(c.line([(33,b-28),(28,b)])|c.line([(40,b-28),(45,b)]),IRON,4)
    for x,y in ((10,46),(62,78)):
        for dx,dy in ((0,0),(3,2),(5,-1)): c.put(c.rect(x+dx,y+dy,2,2),(236,140,84))
    if lv>=2:   # 권양탑
        t=-22 if lv==2 else -44
        for (x0,x1) in ((24,32),(50,42)): c.idx(c.line([(x0,30),(x1,t+8)],3),WOOD,3 if x0<30 else 2)
        for k in range(3 if lv==2 else 4): y=24-k*13;c.idx(c.rect(26+k*2,y,22-k*4,2),WOOD,3.6);c.idx(c.line([(27+k*2,y),(46-k*2,y-12)]),WOOD,2.4)
        c.idx(c.ell(37,t+6,8)&~c.ell(37,t+6,6),IRON,3.6);c.idx((c.rect(36,t-1,2,14)|c.rect(30,t+5,14,2)),IRON,3);c.idx(c.rect(37,t+12,1,38),PLASTER,1.6);c.roof(24,50,t-10 if lv==3 else t-3,t if lv==3 else t+2,8,TERRA,seed=3,rh=4,tw=5,fascia=False) if lv==3 else None
        bar(c,18,28,38,4,WOOD)
    if lv==3:
        wall(c,46,24,40,66,'p',4);c.roof(41,73,20,39,6,TERRA,seed=6);wins(c,47,(50,60),6,9,box=False);bar(c,44,66,28,3,WOOD);c.idx(c.line([(66,69),(60,78)],2),WOOD,2)
    c.bush(14,40,6,4,seed=2);c.ivy([(60,40),(66,60)],3,seed=2) if lv<3 else None;cart(c,54,b);c.bush(7,b-3,6,4,seed=6);c.tufts(b+2,4,70,6,8);return c.finish()
def smelt(lv):
    c=C(74,112,up=[0,0,18,46][lv]);b=107;apron(c,2,b-18,70,22,4,STONE)
    top=[0,18,-4,-32][lv]
    wall(c,7,36,68 if lv==1 else 46,b-1,'s',3);
    if lv>1: wall(c,7,36,46,72,'p',4)
    rt={1:42,2:20,3:16}[lv];c.fx.append(['smoke',53,top-4,1.3])
    if lv>1: c.chimney(12,rt-14,8,20)
    c.roof(2,48,rt,66 if lv==1 else 44,7,SLATE,seed=5)
    if lv==3: dormer(c,25,18,SLATE,3)
    t=np.clip((c.Y-top)/(b-top),0,1);w=9+7*t**1.3;m=(np.abs(c.X+.5-53)<w)&(c.Y>=top)&(c.Y<b);u=(c.X+.5-53)/w
    c.stone(0,0,1,1,BRICK,8,seed=6,m=m);c.a[m,:3]*=np.clip(1.08-u*.25,.7,1.2)[m][:,None]
    bar(c,42,top-3,23,5,STONE);c.idx(c.rect(46,top-4,15,2),IRON,0)
    for y in range(top+18,b-36,22): c.idx(m&(c.Y>=y)&(c.Y<y+3),IRON,np.where(c.Y==y,4.4,2.6)-u)
    a=(c.ell(53,b-16,10)|c.rect(43,b-16,20,14))&(c.Y<b-3);h=(c.ell(53,b-15,7)|c.rect(46,b-15,14,12))&(c.Y<b-3);c.idx(a,STONE,np.where((c.X+c.Y)%5==0,2,4));c.idx(h,IRON,0);c.fire(53,b-9,8,h)
    if lv==3: h2=c.ell(53,b-52,5);c.idx(c.ell(53,b-52,6.6),STONE,4);c.idx(h2,IRON,0);c.fire(53,b-51,5,h2)
    c.door(12,b-1,13,22);c.window(31,86,7,9,box=False)
    if lv>1: wins(c,53,(13,29),8,10)
    c.put(c.poly([(44,b-4),(50,b-4),(36,b+1),(30,b+1)]),(250,166,62))
    for k in range(3): c.idx(c.rect(4+k*8,b-2,7,4),IRON,np.where(c.Y==b-2,5,3.2))
    c.idx(c.rect(8,b-6,7,4),IRON,np.where(c.Y==b-6,5,3.4));c.sack(65,b-8,8,9);c.tufts(b+2,4,70,6,7);return c.finish()
def tavern(lv):
    c=C(76,104,up=[0,0,22,52][lv]);b=99
    if lv==1:
        c.chimney(52,8,9,22);wall(c,9,56,46,b-26,'p',2,posts=(27,45));wall(c,9,56,b-26,b-1,'w',3);c.found(9,b-5,56,6);c.roof(3,71,18,44,8,CLOTHR,seed=5);dormer(c,37,16,CLOTHR,3);wins(c,54,(14,33,52),8,10)
        c.door(30,b-1,15,21);wins(c,80,(13,53),8,9,box=False)
    elif lv==2:
        c.chimney(54,-14,9,22);wall(c,9,56,24,49,'p',2,posts=(27,45));wall(c,9,56,49,b-26,'p',7,posts=(27,45));wall(c,9,56,b-26,b-1,'s',3);c.roof(3,71,-6,22,8,CLOTHR,seed=5);dormer(c,24,-8,CLOTHR,3);dormer(c,48,-8,CLOTHR,4);wins(c,31,(14,33,52),8,10);wins(c,56,(14,33,52),8,10,box=False)
        c.door(30,b-1,15,22);wins(c,80,(13,53),8,9,box=False)
    else:
        c.chimney(56,-36,9,24);wall(c,9,56,6,42,'p',2,posts=());wall(c,9,56,42,70,'p',7,posts=(27,45));wall(c,9,56,70,b-1,'s',3);c.roof(3,71,-28,4,8,CLOTHR,seed=5)
        wall(c,18,38,8,42,'p',8);c.gable(37,-36,26,42,14,CLOTHR,seed=6);c.rw(37.5,-8.5,4);wins(c,18,(24,42),8,12);wins(c,20,(11,57),5,10,box=False)
        bar(c,12,62,50,3,WOOD)
        for x in range(14,61,5): c.idx(c.rect(x,55,2,8),WOOD,3.6)
        bar(c,12,54,50,2,WOOD);wins(c,46,(16,33,50),8,8,box=False);c.blooms(14,52,46,5)
        c.door(29,b-1,17,25);wins(c,78,(13,53),8,11,box=False);c.lantern(22,78);c.lantern(48,78)
    y=68 if lv<3 else 70
    c.idx(c.rect(62,y-4,11,2),IRON,3);c.sign(63,y-1,11,13);mug(c,65,y+3)
    c.barrel(5,b-11,9,12);c.barrel(14,b-9,8,10);c.barrel(60,b-10,9,11);c.tufts(b+1,4,72,7,8);return c.finish()
def tub(c,x,y,rx=13,ry=6,rim=WOOD):
    m=c.ell(x,y+6,rx,ry)|c.rect(int(x-rx),int(y),int(rx*2),6);c.idx(m,rim,np.where(c.X%4==0,2,3.4)-(c.X-x)/rx*.8);c.idx(c.ell(x,y,rx,ry),rim,4.6);w=c.ell(x,y+.3,rx-2,ry-1.6);c.idx(w,WATER,3.6);c.idx(c.rect(int(x-5),int(y)-1,7,1),WATER,5);c.idx(c.rect(int(x),int(y)+2,5,1),WATER,5)
def wave(c,x,y):
    c.sign(x,y,22,12,PLASTER);
    for k in (0,1): c.idx(c.line([(x+3,y+5+k*3),(x+6,y+3+k*3),(x+10,y+6+k*3),(x+14,y+3+k*3),(x+18,y+5+k*3)],1),WATER,1.5)
def bath(lv):
    c=C(76,94,up=[0,0,22,46][lv]);b=89;apron(c,2,b-16,72,20,5,STONE)
    if lv==1:
        wall(c,9,58,52,b-5,'p',3,posts=(26,));c.found(9,b-8,58,9);c.roof(3,72,24,50,8,TEAL,seed=6);wave(c,26,32);c.door(12,b-1,12,20,TEAL);wins(c,62,(33,50),9,9,box=False)
    elif lv==2:
        c.chimney(56,-16,9,20);wall(c,9,58,30,58,'p',3,posts=(26,46));wall(c,9,58,58,b-1,'s',5);c.roof(3,72,2,28,8,TEAL,seed=6);wave(c,26,10);wins(c,38,(14,33,53),8,10);c.door(12,b-1,13,22,TEAL);wins(c,66,(34,52),8,10,arch=True,box=False)
    else:
        for x in (8,52): spire(c,x,16,10,b,22,TEAL,x,wr=PLASTER);c.window(x+5,20,6,11,arch=True,box=False);c.window(x+5,46,6,11,arch=True,box=False)
        wall(c,22,32,22,b,'s',5,ramp=PLASTER)
        d=c.ell(38,20,22,25)&(c.Y<20);u=(c.X-38)/22;c.idx(d,TEAL,3.6-u*1.6-(np.abs(((c.X-38)/np.sqrt(np.clip(1-((c.Y-20)/25)**2,.05,1)))%7)<1.2)*1.1-(c.Y>16)*.8);bar(c,15,19,47,4,GOLDR)
        c.idx(c.rect(37,-12,2,8),GOLDR,3);c.idx(c.ell(38,-13,3),GOLDR,4.4);wave(c,27,26);wins(c,44,(26,42),8,12,arch=True,box=False)
        for x in (22,50): c.idx(c.rect(x,62,4,b-62),STONE,5-(c.X-x)*.7)
        c.door(31,b-1,14,24,TEAL)
    c.pot(3,b-9,4);tub(c,56,b-5,13,5.5);steam(c,((52,b-17,3),(58,b-21,4),(53,b-27,3)));c.fx.append(['smoke',55,b-10,.9]);c.tufts(b+3,4,70,7,6);return c.finish()
