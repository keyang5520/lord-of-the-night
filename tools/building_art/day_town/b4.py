from h import *
import re
SRC=open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'b2.py'),encoding='utf-8').read()
def vary(name,reps):
    """b2의 1단계 그림 코드에서 일부만 바꿔 윗 단계를 만듦 (마당 · 앞부분은 그대로)"""
    m=re.search(r'def %s\(\):\n(.*?)(?=^def |^ALL|^# ──)'%name,SRC,re.S|re.M);body=m.group(0)
    for a,b in reps:
        if isinstance(a,tuple):
            i=body.index(a[0]);j=body.index(a[1],i);body=body[:i]+b.strip()+'\n'+body[j:]
        else:
            assert a in body,(name,a);body=body.replace(a,b,1)
    ns=dict(globals());exec(body,ns);return ns[name]()
def house_up(v,lv):
    c=C(72,86,up=[0,0,20,44][lv]);rf=[TERRA,TEAL,HONEY][v];sh=[TEAL,TERRA,MOSS][v];b=82;dr=[WOOD,CLOTHR,TEAL][v]
    gx=[25,46,25][v];ox=[46,13,46][v]
    if lv==2:
        c.chimney(50 if v!=1 else 12,-14,8,20);wall(c,9,54,30,55,'p',v);wall(c,9,54,55,b-5,'s',v+1);c.found(9,b-6,54,6,seed=v);c.roof(4,67,-2,28,9,rf,seed=v)
        wall(c,gx-14,29,26,55,'p',v+4);wall(c,gx-14,29,55,b-1,'s',v+2);c.gable(gx+.5,2,20,24,12,rf,seed=v+2);c.rw(gx+.5,19.5,3);c.ao(gx-13,27,27,4,.35)
        wins(c,35,(gx-9,gx+2),7,10);c.window(ox+2,36,8,10,shut=sh,box=True,seed=v);c.window(ox+2,62,8,10,shut=sh,seed=v+4)
    else:
        wall(c,9,54,4,30,'p',v);wall(c,9,54,30,56,'p',v+3);wall(c,9,54,56,b-5,'s',v+1);c.found(9,b-6,54,6,seed=v)
        c.chimney(50 if v!=1 else 12,-38,8,20);c.roof(4,67,-26,2,9,rf,seed=v);dormer(c,ox+6,-24,rf,2)
        wall(c,gx-14,29,0,30,'p',v+4);wall(c,gx-14,29,30,56,'p',v+6);wall(c,gx-14,29,56,b-1,'s',v+2);c.gable(gx+.5,-24,20,24,12,rf,seed=v+2);c.rw(gx+.5,-6.5,3);c.ao(gx-13,0,27,4,.35)
        wins(c,8,(gx-9,gx+2),7,10);c.window(ox+2,9,8,10,shut=sh,seed=v+2);c.window(ox+2,62,8,10,shut=sh,seed=v+4);c.window(ox+2,35,8,10,shut=sh,seed=v)
        c.window(gx-8,36,16,12,box=False);bar(c,gx-16,51,33,3,WOOD)
        for x in range(gx-15,gx+17,4): c.idx(c.rect(x,45,2,6),WOOD,3.8)
        bar(c,gx-16,43,33,2,WOOD);c.blooms(gx-14,41,29,v)
    c.door(gx-4,b-1,10,19,dr);c.lantern(gx+9,63);c.lantern(gx-13,63)
    side=[10,62,62][v];c.ivy([(side,78),(side,50),(side+(4 if side<30 else -4),36)],4,seed=v,flowers=[(250,190,205)] if v!=1 else None)
    c.bush([57,10,58][v],b-4,7,5,seed=v+3,flowers=YL);c.bush([8,62,9][v],b-3,5,4,seed=v+8,flowers=PK if lv==3 else None);c.tufts(b+1,4,66,v,9);return c.finish()
def hovel_up(lv):
    c=C(40,48,up=[0,0,16,32][lv]);b=45
    if lv==2:
        c.chimney(28,-5,6,14);wall(c,6,28,22,b-4,'w',2);c.found(6,b-5,28,5);c.gable(20,2,18,24,10,HONEY,face=WOOD,seed=3);c.rw(20.5,19.5,2.6);c.door(9,b-1,9,15);c.window(23,29,7,8)
    else:
        c.chimney(28,-22,6,14);wall(c,6,28,4,24,'p',2);wall(c,6,28,24,b-1,'s',3);c.gable(20,-20,18,26,10,HONEY,seed=3);c.rw(20.5,-2.5,2.6);wins(c,9,(10,23),7,8);c.door(9,b-1,9,15,CLOTHR);c.window(23,29,7,8);c.ivy([(33,40),(33,26),(30,18)],3,seed=2)
    c.bush(5,b-3,4,4,seed=1,flowers=WH);c.barrel(31,b-8,7,9);c.tufts(b+1,3,36,3,6);return c.finish()
def dorm(lv):
    c=C(104,112,up=[0,0,24,52][lv]);b=107;f=[0,0,1,2][lv];T=47-26*f
    c.chimney(18,T-41,9,22);c.chimney(78,T-41,9,22)
    wall(c,9,86,T,73,'p',2);
    for k in range(f+1): c.beam([(9,T+26*(k+1)-1),(94,T+26*(k+1)-1)],3)
    wall(c,9,86,73,b-6,'p' if lv==2 else 's',4);c.roof(3,100,T-31,T-3,10,SLATE,seed=2);c.found(9,b-7,86,8,seed=1)
    for x in (16,78):
        for k in range(f+1): c.window(x,T+7+26*k,9,11,box=k<f or lv==2,seed=x+k)
        c.window(x,80,9,12,seed=x)
    wall(c,33,39,T-6,76,'p',6);c.stone(34,76,36,b-76,STONE,8,seed=8);c.gable(52.5,T-29,27,26,14,SLATE,seed=5)
    for k in range(1,f+1): c.beam([(33,T+26*k-1),(72,T+26*k-1)],3)
    c.beam([(33,75),(72,75)],3)
    for k in range(f+1): wins(c,T+5+26*k,(41,55),9,12)
    c.rw(52.5,T-10,3.4,cross=False);c.door(45,b-1,14,23);c.lantern(37,84);c.lantern(63,84)
    if lv==3:
        dormer(c,20,T-30,SLATE,3);dormer(c,85,T-30,SLATE,4);bar(c,35,T+46,35,3,WOOD)
        for x in range(36,70,4): c.idx(c.rect(x,T+40,2,6),WOOD,3.8)
        bar(c,35,T+38,35,2,WOOD)
    c.ivy([(94,100),(93,78),(88,T+30),(91,T+8)],4,seed=4,flowers=WH);c.barrel(82,b-11);c.crate(91,b-9,9);c.bush(9,b-3,7,5,seed=2,flowers=[(238,92,104)]);c.bush(27,b-2,6,4,seed=5);c.tufts(b+1,6,98,3,12);return c.finish()
def canteen_up(lv):
    top2='''
    c.chimney(64,-18,9,24);wall(c,11,64,22,45,'p',6,posts=(31,52));wall(c,11,64,45,b,'p',7,posts=(42,));c.roof(5,80,-8,19,9,TERRA,seed=5);wins(c,27,(18,39,60),8,10)
    c.found(11,b-5,64,7,seed=3);c.door(18,b+1,14,21,WOOD);wins(c,53,(47,60),9,9)
    awn(c,42,46,8)
'''
    top3='''
    c.chimney(66,-46,9,24);c.chimney(12,-46,9,24);wall(c,11,64,-4,22,'p',6,posts=(31,52));wall(c,11,64,22,45,'p',7,posts=(31,52));wall(c,11,64,45,b,'s',7);c.roof(5,80,-36,-7,9,TERRA,seed=5);dormer(c,24,-37,TERRA,2);dormer(c,62,-37,TERRA,4)
    wall(c,29,28,-10,45,'p',9);c.gable(43,-40,21,34,14,TERRA,seed=3);c.rw(43.5,-15.5,3.4);wins(c,0,(33,45),8,11);wins(c,27,(33,45),8,11);wins(c,1,(16,63),7,10,box=False);wins(c,28,(16,63),7,9,box=False)
    c.found(11,b-5,64,7,seed=3);c.door(18,b+1,14,22,CLOTHR);wins(c,54,(47,60),9,9);awn(c,40,46,8);c.lantern(35,54)
'''
    return vary('canteen',[('C(108,112)','C(108,112,up=%d)'%(26 if lv==2 else 58)),(('c.chimney(64','    # 간판'),'    '+(top2 if lv==2 else top3).strip()),('c.tufts(109',"c.bush(100,106,5,4,seed=8,flowers=YL);c.tufts(109")])
def tax_up(lv):
    c=C(74,98,up=[0,0,24,66][lv]);b=92;k=[0,0,24,24][lv];T=44-k
    if lv==3:
        # 시계탑
        wall(c,24,26,-36,10,'s',7);c.roof(19,54,-58,-38,14,TEAL,seed=4,p=1.4);c.idx(c.rect(36,-61,2,5),GOLDR,3);c.idx(c.ell(37,-61,2.3),GOLDR,4.4)
        c.idx(c.ell(37,-26,7),GOLDR,3);c.idx(c.ell(37,-26,5.6),PLASTER,4.6);c.lt|=c.ell(37,-26,5.6);c.idx(c.rect(37,-30,1,5)|c.rect(37,-26,4,1),DWOOD,1)
    wall(c,8,56,T,68,'s',5);wall(c,8,56,68,b-1,'s',6);c.found(8,b-7,56,8,seed=1);bar(c,7,67,58,3)
    c.roof(3,70,T-30,T-2,8,TEAL,seed=4);c.plaster(20,T-4,33,14,seed=2);wall(c,19,35,T,44,'p',3)
    c.gable(36.5,T-32,26,28,12,TEAL,seed=2);y=T-12;c.idx(c.ell(36.5,y,6),GOLDR,2);c.idx(c.ell(36.2,y-.3,5),GOLDR,4);c.idx(c.rect(36,y-4,1,8),GOLDR,2)
    wins(c,T+6,(25,39),8,11);wins(c,T+8,(11,56),6,12,arch=True,box=False)
    c.stone(18,46,37,6,STONE,37,seed=2,base=4)
    for x in (19,48): c.idx(c.rect(x,52,6,b-58),STONE,5-(c.X-x)*.55);c.idx(c.rect(x-1,52,8,2)|c.rect(x-1,b-9,8,3),STONE,4.6)
    c.door(30,b-4,13,26,CLOTHR);c.window(10,73,6,10,arch=True,box=False);c.window(57,73,6,10,arch=True,box=False)
    if lv==3: banner(c,10,48,7,16,TEAL);banner(c,57,48,7,16,TEAL)
    for q,w in enumerate((30,38)): c.idx(c.rect(37-w//2,b-4+q*3,w,3),STONE,np.where(c.Y==b-4+q*3,5,3.2))
    c.crate(58,b-7,9);c.put(c.rect(60,b-9,5,2),GOLDR[4]);c.sack(50,b-4,7,7) if lv==3 else None;c.bush(8,b-2,6,4,seed=4,flowers=YL);c.tufts(b+3,4,70,5,9);return c.finish()
def smithy_up(lv):
    m2='''
    c.stone(15,-16,14,34,STONE,7,seed=2);c.idx(c.rect(13,-18,18,3),STONE,np.where(c.Y==-18,5,3));c.fx.append(['smoke',22,-20,1.0]);c.chimney(80,22,9,24)
    wall(c,8,56,34,62,'p',4,posts=(27,45));c.stone(8,62,56,b-62,STONE,10,seed=3);c.roof(2,68,4,32,9,SLATE,seed=4)
    c.gable(25,12,19,22,10,SLATE,seed=6);wins(c,42,(14,33,51),8,11);c.door(18,b-1,14,23,WOOD);wins(c,70,(41,53),8,11,box=False)
'''
    m3='''
    wall(c,8,56,6,34,'p',4,posts=(27,45));wall(c,8,56,34,62,'s',4);c.stone(8,62,56,b-62,STONE,10,seed=3);c.roof(2,68,-26,4,9,SLATE,seed=4)
    c.gable(36,-26,25,34,14,SLATE,seed=6);c.idx(c.ell(36,-3,6),IRON,2);c.idx(c.rect(33,-6,7,3)|c.rect(35,-3,3,5),IRON,5)
    c.stone(60,-34,18,90,BRICK,8,seed=2);c.mul(c.rect(73,-34,5,90),(.76,.74,.82));bar(c,57,-38,24,5);c.idx(c.rect(61,-39,16,2),IRON,0);c.fx.append(['smoke',69,-40,1.4])
    for y in (-14,12): c.idx(c.rect(60,y,18,3),IRON,np.where(c.Y==y,4.4,2.4))
    wins(c,13,(14,33,49),8,11);wins(c,42,(14,33,49),8,11);c.door(18,b-1,14,23,WOOD);wins(c,70,(41,53),8,11,box=False)
    wall(c,67,32,24,46,'p',8);c.roof(61,104,0,22,7,SLATE,seed=7);wins(c,28,(72,85),8,10)
'''
    return vary('smithy',[('C(106,118)','C(106,118,up=%d)'%(24 if lv==2 else 44)),(('c.stone(15,6','    # 화덕'),'    '+(m2 if lv==2 else m3).strip()),('    for x in (65,97)',"    c.sign(38,87,20,9);c.idx(c.rect(42,90,12,2)|c.rect(45,92,5,3),IRON,1);c.fx.append(['glow',83,93,8.0])\n    for x in (65,97)")]) 
def kiln_up(lv):
    def dome(c,cx,b,rx,ry,top,seed,chim=True):
        if chim: c.stone(int(cx)-5,top,10,int(b-2*ry*.62-top)+14,BRICK,6,seed=1);c.idx(c.rect(int(cx)-7,top-2,14,4),BRICK,np.where(c.Y==top-2,5,3));c.fx.append(['smoke',cx,top-4,1.0])
        d=c.ell(cx,b-ry*.72,rx,ry)&(c.Y<b);c.stone(0,0,1,1,BRICK,8,seed=seed,m=d);u=(c.X-cx)/rx;v=(c.Y-b+ry*.8)/ry;c.a[d,:3]*=np.clip(1.16-u*.42-v*.3,.6,1.28)[d][:,None]
        y=int(b-ry*1.1);q=d&(c.Y>=y)&(c.Y<y+3);c.idx(q,IRON,np.where(c.Y==y,4,2)-u*1.2)
        r=rx*.36;a=(c.ell(cx,b-r,r+3.5,r+3.5)&(c.Y<b));h=c.ell(cx,b-r+1,r,r)&(c.Y<b);c.idx(a,STONE,np.where((c.X+c.Y)%5==0,2,4));c.idx(h,IRON,0);c.fire(cx,b-3,r*.8,h)
    c=C(74,92,up=[0,0,22,54][lv]);b=84;apron(c,2,68,70,22,4)
    if lv==2:
        wall(c,8,34,30,b-1,'s',4);wall(c,8,34,30,54,'p',3);c.roof(3,47,4,28,7,TERRA,seed=5);wins(c,36,(13,28),8,10);c.door(13,b-1,12,20);dome(c,48,b,23,30,-8,3)
    else:
        wall(c,12,50,10,36,'p',3,posts=(35,));wall(c,12,50,36,b-1,'s',4);c.stone(8,-38,11,60,BRICK,6,seed=1);bar(c,6,-41,15,4,BRICK);c.stone(55,-38,11,60,BRICK,6,seed=4);bar(c,53,-41,15,4,BRICK);c.fx+= [['smoke',13,-43,1.],['smoke',60,-43,1.]]
        c.roof(6,67,-20,8,8,TERRA,seed=5);c.gable(37,-22,20,28,10,TERRA,seed=3);c.rw(37.5,-3.5,3.2);wins(c,16,(18,32,47),8,11);dome(c,21,b,19,25,0,3,False);dome(c,53,b,19,25,0,6,False)
    for r in range(3):
        for k in range(3-r): x=(54 if lv==2 else 28)+k*6+r*3;y=89-r*4;c.idx(c.rect(x,y-4,6,4),BRICK,np.where(c.Y==y-4,5,np.where(c.X==x+5,2,3.6)))
    c.logs(4,89,2,3.4);c.tufts(90,4,70,6,7);return c.finish()
def farm_up(lv):
    t2='''
    c.planks(6,18,46,b-18,CLOTHR,5,seed=2,base=3);c.roof(1,57,-12,18,7,DWOOD,seed=3);c.gable(29,-16,25,34,12,DWOOD,face=CLOTHR,seed=2);c.ao(8,20,42,4,.3)
    c.idx(c.rect(22,-1,14,11),PLASTER,4.4);c.idx(c.rect(24,1,10,8),DWOOD,.8);c.idx(c.rect(24,5,10,4),HONEY,4);c.idx(c.rect(16,26,26,b-26),PLASTER,4.4);c.planks(18,28,22,b-28,CLOTHR,4,seed=4,base=2);c.idx(c.line([(18,28),(39,53)],2)|c.line([(39,28),(18,53)],2),PLASTER,4);c.found(6,b-4,46,5,seed=3)
    silo(60,18,-4);silo(80,17,8)
'''
    t3='''
    c.planks(6,4,46,b-4,CLOTHR,5,seed=2,base=3);c.roof(1,57,-30,4,7,DWOOD,seed=3);c.gable(29,-38,26,42,12,DWOOD,face=CLOTHR,seed=2);c.ao(8,6,42,4,.3)
    c.idx(c.rect(28,-58,2,20),IRON,3);c.idx(c.rect(23,-51,12,1),IRON,3);c.idx(c.ell(29,-58,3.4),GOLDR,4);c.idx(c.poly([(32,-60),(36,-58),(32,-56)]),GOLDR,3)
    c.window(21,-15,16,11,box=True);c.idx(c.rect(14,20,30,b-20),PLASTER,4.4);c.planks(16,22,26,b-22,CLOTHR,4,seed=4,base=2);c.idx(c.line([(16,22),(41,53)],2)|c.line([(41,22),(16,53)],2)|c.rect(28,22,2,32),PLASTER,4);c.lantern(8,26);c.lantern(46,26);c.found(6,b-4,46,5,seed=3)
    silo(54,17,-22);wall(c,72,26,24,b-1,'p',5);c.gable(85,2,18,26,10,HONEY,seed=6);c.door(76,b-1,9,16);c.window(88,33,7,9)
'''
    silo='''    def silo(x,w,y):
        m=c.rect(x,y,w,54-y);c.stone(x,y,w,54-y,STONE,8,seed=x,base=4);c.a[m,:3]*=np.clip(1.16-(c.X-x)/w*.5,.6,1.2)[m][:,None];c.roof(x-3,x+w+2,y-14,y-1,w/2,TERRA,seed=2,rh=5,tw=5,p=1.3)
        c.idx(c.rect(x,y+14,w,2),IRON,3)
'''
    return vary('farm',[('C(104,116)','C(104,116,up=%d)'%(30 if lv==2 else 64)),(('b=54   #','    # 허수아비'),'b=54\n'+silo+'    '+(t2 if lv==2 else t3).strip())])
def yard_up(lv):
    b2='''
    wall(c,16,100,-4,22,'s',4);c.roof(10,121,-26,-6,10,SLATE,seed=5,fascia=True);wins(c,1,(26,44,80,98),9,11);wall(c,54,25,-10,22,'p',3);c.gable(66,-32,22,24,12,SLATE,seed=3);swords(66,-15);c.door(59,20,14,24,SLATE)
'''
    b3='''
    wall(c,16,100,-26,-3,'p',4,posts=(36,92));wall(c,16,100,-3,22,'s',4);c.roof(12,119,-47,-28,10,SLATE,seed=5);wins(c,-22,(26,42,82,98),9,10);wins(c,3,(28,44,80,96),9,11,box=False)
    spire(c,3,19,-26,24,23,SLATE,3,fin='flag');spire(c,110,19,-26,24,23,SLATE,5,fin='flag')
    for x in (9,116): c.window(x,-20,7,12,arch=True,box=False);banner(c,x-1,-3,9,18)
    wall(c,53,27,-28,22,'s',3);c.gable(66,-50,24,25,12,SLATE,seed=3);swords(66,-32);c.window(61,-21,11,13,arch=True);c.door(58,20,16,23,SLATE);c.lantern(50,0);c.lantern(78,0)
'''
    sw='''    def swords(x,y):
        c.idx(c.line([(x-7,y-7),(x+6,y+6)],2)|c.line([(x+6,y-7),(x-7,y+6)],2),IRON,4.4);c.idx(c.ell(x,y+.5,3),GOLDR,4);c.idx(c.rect(x-8,y+6,3,2)|c.rect(x+5,y+6,3,2),WOOD,2)
'''
    return vary('yard',[('C(132,116)','C(132,116,up=%d)'%(46 if lv==2 else 64)),('    apron(',sw+'    '+(b2 if lv==2 else b3).strip()+'\n    apron('),('apron(c,2,8,128,104,8)',"c.und_=0;k=noise(c.w,c.h,5,8);q=np.minimum(np.minimum(c.X-2,129-c.X),np.minimum(c.Y-21,111-c.Y))>k*6-1;c.idx(q,DIRT,2.9+(noise(c.w,c.h,5,17)-.5)*1.7)"),('c.fence(6,18,8);c.fence(72,18,8)','c.fence(6,26,1)')])
def shop_up(lv):
    u2='''
    wall(c,10,56,22,48,'p',5,posts=(27,45));c.plaster(10,48,56,b-54,seed=4);c.roof(3,73,-8,20,8,TEAL,seed=3);c.gable(38,-10,25,30,14,TEAL,seed=6);c.rw(38.5,11,3.6);wins(c,27,(15,34,52),8,11)
'''
    u3='''
    c.chimney(58,-40,8,20);wall(c,10,56,-6,21,'p',5,posts=(27,45));wall(c,10,56,21,48,'p',6,posts=(27,45));c.plaster(10,48,56,b-54,seed=4);c.roof(3,73,-34,-8,8,TEAL,seed=3)
    wall(c,23,31,-10,48,'p',8);c.gable(38,-40,23,34,14,TEAL,seed=6);c.rw(38.5,-15.5,3.6);wins(c,-1,(28,41),8,12);wins(c,26,(28,41),8,11);wins(c,0,(14,55),7,11);wins(c,27,(14,55),7,10)
'''
    return vary('shop',[('C(78,100)','C(78,100,up=%d)'%(20 if lv==2 else 48)),(('c.plaster(10,48','    for x in (10,63)'),'    '.join(['',(u2 if lv==2 else u3).strip()])),('c.window(33,32,10,11,box=True,seed=3);','')]+([('c.pot(14,b-9,5)','c.pot(14,b-9,5);c.lantern(5,58);c.sack(56,b-6,8,8)')] if lv==3 else []))
def lumber_up(lv):
    a='''
    wall(c,10,54,10,36,'w',4);c.roof(4,69,-16,8,7,HONEY,seed=2,rh=5,tw=9);wins(c,16,(17,48),8,10);c.idx(c.rect(31,14,13,20),WOOD,4.4);c.idx(c.rect(33,16,9,18),DWOOD,.7);c.logs(33,34,1,3)
    c.idx(c.rect(10,36,54,b-36),DWOOD,.6)
    for x in (9,61): c.idx(c.rect(x,36,4,b-36),WOOD,np.where(c.X==x,4,2.6))
    bar(c,7,34,60,4,WOOD)
'''
    d='''
    wall(c,10,54,12,36,'w',4);wall(c,10,54,-14,12,'p',4,posts=(28,43));c.roof(4,69,-42,-16,7,HONEY,seed=2);c.gable(37,-44,24,30,12,HONEY,seed=5);c.rw(37.5,-23,3.4);wins(c,-8,(15,33,51),8,10);wins(c,18,(17,48),8,9,box=False);c.idx(c.rect(31,14,13,20),WOOD,4.4);c.idx(c.rect(33,16,9,18),DWOOD,.7);c.logs(33,34,1,3)
    c.idx(c.rect(10,36,54,b-36),DWOOD,.6)
    for x in (9,61): c.idx(c.rect(x,36,4,b-36),WOOD,np.where(c.X==x,4,2.6))
    bar(c,7,34,60,4,WOOD)
'''
    return vary('lumber',[('C(74,92)','C(74,92,up=%d)'%(20 if lv==2 else 52)),('shed(c,6,68,14,34,b,HONEY,2)',(a if lv==2 else d).strip())])
def sawmill_up(lv):
    a='''
    wall(c,10,54,14,40,'p',4,posts=(28,43));c.idx(c.rect(10,40,54,b-40),DWOOD,.6);c.idx(c.rect(61,40,4,b-40),WOOD,2.8);c.roof(4,69,-14,12,7,TERRA,seed=5);wins(c,20,(15,33,51),8,10);bar(c,7,39,60,4,WOOD)
'''
    d='''
    c.chimney(56,-46,9,20);wall(c,10,54,-14,12,'p',4,posts=(28,43));wall(c,10,54,12,40,'w',4);c.idx(c.rect(10,40,54,b-40),DWOOD,.6);c.idx(c.rect(61,40,4,b-40),WOOD,2.8);c.roof(4,69,-42,-16,7,TERRA,seed=5);c.gable(30,-44,22,30,12,TERRA,seed=3);c.rw(30.5,-23,3.4);wins(c,-8,(15,33,51),8,10);wins(c,19,(15,33,51),8,10,box=False);bar(c,7,39,60,4,WOOD)
'''
    return vary('sawmill',[('C(74,96)','C(74,96,up=%d)'%(18 if lv==2 else 52)),('shed(c,6,68,18,40,b,TERRA,5)',(a if lv==2 else d).strip()),('c.tufts(95',"c.fx.append(['spin',14,72,10.0]);c.tufts(95")])
def quarry_up(lv):
    crane='''
    for x,l in ((58,3.4),(62,2)): c.idx(c.rect(x,-18,4,66),WOOD,l)
    c.idx(c.line([(24,-20),(66,-20)],4),WOOD,3.4);c.idx(c.line([(24,-22),(66,-22)],1),WOOD,5);c.idx(c.line([(59,-2),(44,-18)],3),WOOD,2.6);c.idx(c.rect(28,-18,1,14),PLASTER,2);c.idx(c.rect(21,-5,16,11),STONE,np.where(c.Y<-2,4.9,3));c.idx(c.rect(21,-5,1,11)|c.rect(28,-5,1,11),DWOOD,2)
'''
    hut='''
    c.idx(c.poly([(6,62),(8,8),(22,-10),(52,-12),(66,10),(68,62)]),STONE,3.1+(noise(c.w,c.h,5,8)-.5)*1.3);c.idx(c.poly([(8,8),(22,-10),(52,-12),(60,0),(40,2),(22,10)]),STONE,4.5)
    for y in (12,24): c.idx(c.rect(9,y,46,2),STONE,1.4);c.idx(c.rect(9,y+2,46,1),STONE,4.6)
'''
    office='''
    wall(c,6,28,40,64,'p',3);wall(c,6,28,64,86,'s',3);c.roof(1,39,16,38,7,SLATE,seed=4);dormer(c,20,14,SLATE,2);wins(c,46,(10,22),7,9);c.door(9,85,10,17);c.window(22,70,7,8,box=False);c.lantern(30,68)
'''
    s=crane.replace('-18','-48').replace('-20','-50').replace('-22','-52').replace('-2)','-32)').replace('(21,-5','(21,-35').replace('(28,-5','(28,-35').replace('c.Y<-2','c.Y<-32').replace('66),WOOD,l','96),WOOD,l') if lv==3 else crane
    r=[('C(74,92)','C(74,92,up=%d)'%(26 if lv==2 else 56)),('    for (pts,l)',(('    '+hut.strip()+'\n') if lv==3 else '')+'    for (pts,l)'),('    for x,y,z in ((6,78','    '+s.strip()+'\n    for x,y,z in ((6,78')]
    if lv==3: r+=[('    c.tufts(90','    '+office.strip()+'\n    c.tufts(90')]
    return vary('quarry',r)
def fish_up(lv):
    a='''
    c.planks(8,42,42,34,WOOD,5,seed=3,base=3);wall(c,8,42,18,44,'p',3,posts=(28,));c.roof(2,56,-10,16,8,TEAL,seed=3);c.door(14,76,12,20,WOOD);c.window(33,54,9,10,seed=3);wins(c,24,(15,35),8,10);c.sign(27,45,18,6)
'''
    d='''
    c.chimney(40,-42,8,20);c.planks(8,42,42,34,WOOD,5,seed=3,base=3);wall(c,8,42,18,44,'p',3,posts=(28,));wall(c,8,42,-8,18,'p',5,posts=(28,));c.roof(2,56,-36,-10,8,TEAL,seed=3);c.gable(28,-38,22,30,12,TEAL,seed=4);c.rw(28.5,-17,3.4);wins(c,-2,(15,35),8,10);wins(c,24,(15,35),8,10);c.door(14,76,12,20,WOOD);c.window(33,54,9,10,seed=3);c.sign(27,45,18,6)
    wall(c,54,24,36,76,'w',6);c.roof(49,83,14,34,7,TEAL,seed=6);wins(c,44,(58,68),7,10,box=False)
'''
    return vary('fishing',[('C(118,146)','C(118,146,up=%d)'%(20 if lv==2 else 50)),('noise(118,146,9,3)','noise(c.w,c.h,9,3)'),('noise(118,146,4,5)','noise(c.w,c.h,4,5)'),(('c.planks(8,42','    for k in range(9)'),'    '+(a if lv==2 else d).strip())]+([('c.barrel(52,65,8,10)','c.lantern(50,58);c.barrel(70,66,8,10)')] if lv==3 else []))
def herb_up(lv):   # 2레벨부터 병원
    c=C(74,90,up=[0,0,26,52][lv]);b=85;T=[0,0,20,-6][lv]
    c.chimney(52,T-38,8,20);wall(c,10,54,T,T+26,'p',2)
    if lv==3: wall(c,10,54,20,46,'p',4)
    wall(c,10,54,46,b-5,'s',3);c.roof(4,69,T-28,T-2,9,MOSS,seed=3);c.found(10,b-6,54,7)
    wall(c,23,29,T-4,46,'p',5);c.gable(37,T-28,21,26,12,MOSS,seed=3)
    c.idx(c.ell(37.5,T-7,5),PLASTER,5);c.idx(c.ell(37.5,T-6,2.6)|c.poly([(35,T-6),(37.5,T-12),(40,T-6)]),CLOTHR,3)
    for y in ((T+6,) if lv==2 else (T+6,26)): wins(c,y,(28,40),8,11);wins(c,y,(14,53),7,11)
    if lv==3: dormer(c,17,T-28,MOSS,2)
    bar(c,24,58,28,4,WOOD);c.idx(c.rect(25,62,2,b-62)|c.rect(49,62,2,b-62),WOOD,3);c.door(31,b-1,13,20,WOOD);wins(c,60,(13,54),7,11);c.lantern(20,62) if lv==3 else None
    c.ivy([(62,80),(63,50),(61,T+10)],4,seed=2,flowers=WH);c.bush(9,b-3,7,5,seed=3,flowers=[(214,110,178)]);c.bush(64,b-2,6,4,seed=6,flowers=WH);c.tufts(b+1,4,70,2,6);return c.finish()
def well_up(lv):
    c=C(40,54,up=[0,0,14,30][lv])
    if lv==2:
        for x in (6,30): c.stone(x,12,5,30,STONE,5,seed=x,base=4)
        c.roof(2,37,-10,10,15,SLATE,seed=2,rh=4,tw=6,p=1.3);c.idx(c.rect(10,20,21,3),WOOD,3.4);c.idx(c.rect(31,19,6,2)|c.rect(36,19,2,6),IRON,4);c.idx(c.rect(19,22,1,9),PLASTER,2);ro=STONE
    else:
        for x in (5,31): c.idx(c.rect(x,4,4,38),PLASTER,5-(c.X-x)*.8);bar(c,x-1,2,6,3,GOLDR)
        d=c.ell(20,2,18,20)&(c.Y<2);u=(c.X-20)/18;c.idx(d,SLATE,3.8-u*1.7-(np.abs(((c.X-20)/np.sqrt(np.clip(1-((c.Y-2)/20)**2,.05,1)))%6)<1.2)*1.1);bar(c,1,1,38,4,GOLDR);c.idx(c.rect(19,-25,2,8),GOLDR,3);c.idx(c.ell(20,-25,2.6),GOLDR,4.5)
        c.idx(c.rect(17,18,6,16),WATER,4.4-(c.X%3==0)*1);c.idx(c.ell(20,17,5,2.4),PLASTER,4.5)
    m=c.ell(20,45,15,7)|c.rect(5,38,30,7);c.stone(5,38,1,1,STONE if lv==2 else PLASTER,7,seed=3,base=4,m=m);c.a[m,:3]*=np.clip(1.12-(c.X-20)/15*.25,.7,1.2)[m][:,None];c.idx(c.ell(20,38,15,5),STONE,4.6);c.idx(c.ell(20,38.5,12,3.6),WATER,1.9-(c.X-20)/12+(lv==3)*1.5);c.idx(c.rect(13,38,7,1),WATER,4.6)
    if lv==2: c.idx(c.rect(16,30,7,6),WOOD,np.where(c.Y==30,5,3))
    else: c.idx(c.rect(17,30,6,8),WATER,4.6-(c.X%3==0)*1)
    c.bush(35,49,4,3,seed=3,flowers=YL);c.bush(6,50,4,3,seed=5,flowers=RS) if lv==3 else None;c.tufts(53,4,34,4,6);return c.finish()
def smoke_(lv):
    c=C(74,96,up=[0,0,24,48][lv]);b=90
    if lv==1:
        c.chimney(50,20,10,24);c.stone(9,54,54,b-54,STONE,9,seed=4);c.ao(9,54,54);c.roof(3,69,30,52,8,WOOD,seed=3,rh=5,tw=9)
    elif lv==2:
        c.chimney(33,-20,10,24);wall(c,9,54,28,54,'w',3);c.stone(9,54,54,b-54,STONE,9,seed=4);c.roof(3,69,2,26,8,WOOD,seed=3,rh=5,tw=9);wins(c,34,(15,33,50),8,9,box=False)
    else:
        for x in (12,33,54): c.chimney(x,-44,8,26)
        wall(c,9,54,4,28,'p',3,posts=(28,43));wall(c,9,54,28,54,'w',5);c.stone(9,54,54,b-54,STONE,9,seed=4);c.roof(3,69,-22,2,8,WOOD,seed=3,rh=5,tw=9);wins(c,9,(15,33,51),8,10);wins(c,34,(15,33,51),8,9,box=False)
    c.idx(c.rect(17,60,32,b-60),WOOD,4.2);h=c.rect(19,62,28,b-64);c.idx(h,DWOOD,.4);c.idx(c.rect(19,65,28,1),WOOD,3)
    for k in range(4): x=22+k*6;c.idx(c.rect(x+1,66,1,2),PLASTER,2);c.idx(c.ell(x+1.5,71,2.5,4),BRICK,3-(k%2)*.7);c.idx(c.rect(x+1,75,1,2),PLASTER,4)
    c.fire(33,b-5,6,h);c.door(52,b-1,9,18);c.logs(5,b+1,3,3.2);c.barrel(63,b-9,8,10);c.bush(8,b-16,1,1,seed=2,n=1);c.tufts(b+2,4,70,7,7);return c.finish()
def gallows(lv):
    c=C(40,62,up=[0,0,14,44][lv]);b=57;t=[0,8,-8,-28][lv]
    R0=DWOOD if lv<3 else IRON
    if lv==3: c.stone(4,40,32,b-40,STONE,7,seed=3);bar(c,2,38,36,4)
    else: c.planks(4,44,32,b-44,WOOD,5,seed=3,base=2);bar(c,2,42,36,4,WOOD)
    c.idx(c.rect(8,t,4,42-t),DWOOD,np.where(c.X==8,4.4,2.6));c.idx(c.rect(6,t,27,4),DWOOD,np.where(c.Y==t,4.8,2.8));c.idx(c.line([(11,t+13),(20,t+4)],2),DWOOD,3.4)
    if lv>=2: c.idx(c.rect(29,t,4,42-t),DWOOD,np.where(c.X==29,4,2)) if lv==3 else None;c.idx(c.rect(6,t+14,8,2),IRON,3)
    c.idx(c.rect(21,t+4,1,10),HONEY,4);c.idx(c.ell(21.5,t+18,4,5)&~c.ell(21.5,t+18,2.4,3.4),HONEY,3.8)
    if lv==3: c.idx(c.ell(20,t-5,4,3.4),IRON,1);c.idx(c.poly([(13,t-8),(18,t-5),(16,t-2)])|c.poly([(28,t-8),(23,t-5),(25,t-2)]),IRON,1);c.put(c.rect(18,t-6,1,1)|c.rect(22,t-6,1,1),(230,70,70));banner(c,13,44,13,12,CLOTHR,False)
    for k in range(3 if lv>1 else 2): c.idx(c.rect(28+k*3,46+k*4,8,3),WOOD if lv<3 else STONE,np.where(c.Y==46+k*4,4.8,2.6))
    c.bush(5,b-1,4,3,seed=3);c.tufts(b+2,4,34,5,7);return c.finish()
