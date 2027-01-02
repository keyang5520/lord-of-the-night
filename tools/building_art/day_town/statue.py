from b2 import *
SSTONE=R('3d3d52','63647c','8b8ea3','b2b6c2','d4d8da','f3f3ea')
SILV=R('2c3557','51658e','8199bd','b0c6da','d9e8ef','ffffff')
GOLD=R('6e3a1e','a86222','d8962e','f3c04c','ffe084','fffbd0')
ROSE=[(226,62,84),(255,120,130),(200,40,70)]
def part(c,m,ramp,base=3,amp=2.2,ring=True,i=None):
    if ring:
        o=np.zeros_like(m)
        for d,a in ((1,0),(-1,0),(1,1),(-1,1)): o|=np.roll(m,d,a)
        o&=~m&(c.a[...,3]>0);c.idx(o,ramp,.4)
    xs=c.X[m];x0,x1=xs.min(),xs.max()
    u=(c.X-x0)/max(x1-x0,1);k=base+amp*(.42-u)
    if i is not None:k=k+i
    c.idx(m,ramp,k)
    up=m&~np.roll(m,1,0);c.idx(up,ramp,k+.9)
def lord(c,cx,F,P,eye=None):
    """미라벨 동상: 긴 머리 · 오른쪽 땋음 · 뾰족 귀 · 숄 · 프릴 드레스 · 양산"""
    X,Y=c.X+.5-cx,c.Y-F      # 발밑 = 0
    # 뒷머리
    t=np.clip((Y+56)/36,0,1);w=12+4*t+np.sin(Y*.45)*.8
    m=(np.abs(X)<w)&(Y>=-56)&(Y<-18+(np.abs((X+30)%6-3)))
    part(c,m,P,1.9,1.4,i=np.where(((X+40)%5)<1,-.9,0))
    # 치마: 종 모양 + 세로 주름 + 프릴 두 줄
    t=np.clip((Y+32)/32,0,1);w=5.5+15*t**.72
    hem=np.abs(((X+60)%6)-3)*.5
    m=(np.abs(X)<w)&(Y>=-32)&(Y<-1+hem-.6)
    u=X/np.maximum(w,1);f=np.cos(u*9.5)*.9*np.minimum(t*2,1)
    part(c,m,P,2.9,2.0,i=f)
    for y0 in (-5,-14):
        s=np.abs(((X+60)%6)-3)*.6;fr=m&(Y>=y0-s*.2)&(Y<y0+2.5+s)
        c.idx(fr,P,3.9-u*1.3-(((X+60)%6)<1)*1.3);c.idx(m&(Y>=y0+2.5+s)&(Y<y0+3.5+s),P,.9)
    # 앞치마 리본 · 허리
    part(c,(np.abs(X)<6)&(Y>=-42)&(Y<-31),P,2.6,1.6)
    c.idx((np.abs(X)<6)&(Y==-32),P,1)
    # 양산 대 + 든 팔 (보는 쪽 왼쪽)
    sh=c.line([(cx-19,F-30),(cx-19,F-78)],2);part(c,sh,P,3,1)
    c.idx(c.rect(int(cx-20),F-30,3,2),P,4)
    # 숄
    m=(np.abs(X)<7+np.clip((Y+46)*.62,0,9))&(Y>=-46)&(Y<-33+np.abs(X)*.18)
    part(c,m,P,2.7,2.3,i=np.where((c.X+c.Y)%6<1,.8,0)+np.where((c.X-c.Y)%6<1,-.6,0))
    ts=m&~np.roll(m,-1,0)
    for k in range(-14,15,3):
        q=ts&(c.X==int(cx)+k)
        if q.any():
            y=int(c.Y[q].max());c.idx(c.rect(int(cx)+k,y+1,2,3),P,np.where(c.Y==y+1,4.4,2.6))
    arm=c.line([(cx-9,F-39),(cx-15,F-40),(cx-19,F-47)],5);part(c,arm,P,3.3,1.4)
    part(c,c.ell(cx-18.5,F-48,3),P,4.4,1)
    # 가슴에 얹은 손 + 장미
    arm=c.line([(cx+10,F-38),(cx+9,F-33),(cx+1,F-34)],4);part(c,arm,P,3,1.4)
    part(c,c.ell(cx-.5,F-35,2.6,2.2),P,4.5,1)
    for d in (-1,1): part(c,c.poly([(cx,F-43),(cx+d*6,F-46),(cx+d*6,F-40)]),P,4 if d<0 else 3.2,1)
    c.idx(c.rect(int(cx)-1,F-44,3,3),P,5)
    # 귀
    for d in (-1,1):
        part(c,c.poly([(cx+d*9,F-58),(cx+d*16,F-62),(cx+d*14.5,F-56),(cx+d*9,F-53)]),P,3.9 if d<0 else 3,1)
    # 얼굴
    face=c.ell(cx,F-56,10,9);part(c,face,P,4.5,.9)
    c.mul(face&(Y>-49),(.9,.9,.95))
    for d in (-1,1):    # 감은 듯 웃는 눈 (반달)
        ex=int(cx)+(-7 if d<0 else 3)
        c.idx(c.rect(ex+1,F-57,2,1)|c.rect(ex,F-56,1,1)|c.rect(ex+3,F-56,1,1)|c.rect(ex-(d<0),F-55,1,1)|c.rect(ex+3+(d>0),F-55,1,1),P,.2)
        c.idx(c.rect(ex+(d>0)*2,F-53,2,1),P,3)
    c.idx(c.rect(int(cx)-2,F-51,4,1),P,.9);c.idx(c.rect(int(cx)-3,F-52,1,1)|c.rect(int(cx)+2,F-52,1,1),P,.9)
    # 앞머리
    top=c.ell(cx,F-60,12,10);zig=-61.5+np.abs(((X+62)%8)-4)*.9
    b=top&(Y<zig+ (np.abs(X)>8)*9)
    part(c,b,P,3.2,2.0,i=np.where(((X+62)%8)<1,-1,0))
    hl=b&(Y>=-66+np.abs(X)*.25)&(Y<-64+np.abs(X)*.25)&(X<7);c.idx(hl,P,5)
    c.idx(c.line([(cx,F-69),(cx+1,F-73),(cx+4,F-74),(cx+5,F-72)],2),P,3.6)
    # 옆머리 · 땋은 머리
    part(c,c.poly([(cx-12,F-60),(cx-9,F-60),(cx-9,F-50),(cx-11,F-41),(cx-13,F-50)]),P,3.8,1.4)
    for k in range(6):
        part(c,c.ell(cx+12+(k%2)*.8,F-52+k*4.2,2.9-k*.12,2.5),P,3.9-k*.1,2)
    c.idx(c.rect(int(cx)+11,F-28,4,2),P,1)
    # 양산: 둥근 천 + 물결 끝 + 살
    px,py=cx-15,F-78;q=c.X+.5-px;r=c.Y-py
    dome=(q/21)**2+((r-4)/17)**2<=1
    sc=np.abs(((q+42)%10.5)-5.25)*.5
    m=dome&(r<4-sc*.9+1.4)
    rib=np.abs(q)/21;seg=np.floor((q/np.sqrt(np.clip(1-((r-4)/17)**2,.05,1))+21)/8.4)
    part(c,m,P,3.1,2.4,i=np.where(seg%2==0,.5,-.5))
    e=m&~np.roll(m,-1,0);c.idx(e,P,4.6);c.idx(np.roll(e,-1,0)&m,P,1.6)
    c.idx(c.rect(int(px)-1,py-17,2,5),P,4)
def garden(c,b,seed=1):
    w=c.w
    m=c.ell(w/2,b-9,w/2-3,10)|c.rect(8,b-9,w-16,9)
    # 낮은 돌 단 둘 + 꽃 울타리
    c.stone(5,b-9,w-10,9,STONE,11,seed=seed,base=3);c.idx(c.rect(4,b-11,w-8,3),STONE,np.where(c.Y==b-11,5,np.where(c.Y==b-9,2,4)))
    c.stone(15,b-18,w-30,8,STONE,10,seed=seed+3,base=3.2);c.idx(c.rect(14,b-20,w-28,3),STONE,np.where(c.Y==b-20,5,np.where(c.Y==b-18,2,4)))
def plinth(c,x,y,w,h,seed=2,plaque=True,gold=False):
    c.stone(x,y,w,h,STONE,10,seed=seed,base=3.3);c.mul(c.rect(x+w-5,y,5,h),(.78,.76,.86));c.idx(c.rect(x,y,2,h),STONE,4.6)
    c.idx(c.rect(x-3,y-4,w+6,4),STONE,np.where(c.Y==y-4,5,np.where(c.Y==y-1,2,4)));c.ao(x,y,w,3,.35)
    c.idx(c.rect(x-2,y+h-3,w+4,3),STONE,np.where(c.Y==y+h-3,4.8,2.6))
    if gold: c.idx(c.rect(x-3,y-2,w+6,1),GOLDR,3.5)
def plaque(c,cx,y):
    c.idx(c.rect(cx-10,y,20,9),GOLDR,np.where(c.Y==y,5,np.where(c.Y==y+8,1,3.2-(c.X-cx)/14)))
    for k,(a,w) in enumerate(((-7,14),(-5,10))): c.idx(c.rect(cx+a,y+3+k*2,w,1),GOLDR,.6)
def front(c,b,seed=0):
    for x,s in ((9,1),(c.w-10,2)): c.bush(x,b-10,8,7,seed=s+seed,flowers=ROSE)
    c.bush(22,b-4,7,4,seed=5+seed,r=(1.5,2.6),flowers=ROSE+[(250,240,228)]);c.bush(c.w-23,b-4,7,4,seed=6+seed,r=(1.5,2.6),flowers=ROSE+[(250,240,228)])
    c.tufts(b+1,4,c.w-4,9+seed,14)
def moon(c,cx,cy,r,ramp):
    c.idx(c.ell(cx,cy,r+2),STONE,1.2);c.idx(c.ell(cx,cy,r+1),SLATE,1.4);c.idx(c.ell(cx,cy,r)&~c.ell(cx+r*.5,cy-r*.3,r*.8),ramp,4.3)
def L1():
    c=C(96,148);b=143;garden(c,b);plinth(c,26,b-44,44,25);plaque(c,48,b-36)
    lord(c,50,b-47,SSTONE);c.ivy([(68,b-20),(67,b-36)],3,seed=3);front(c,b);return c.finish()
def lampost(c,x,y):
    c.idx(c.rect(x,y-32,3,32),IRON,np.where(c.X==x,3.4,1.6));c.idx(c.rect(x-2,y-3,7,3),IRON,2.4);c.lantern(x-1,y-40);c.idx(c.rect(x-2,y-42,7,2),IRON,2.6)
def L2():
    c=C(96,172);b=167;garden(c,b,4);plinth(c,23,b-44,50,25);plaque(c,48,b-36)
    plinth(c,30,b-68,36,21,seed=7);moon(c,48,b-58,6,SILV)
    lampost(c,12,b-10);lampost(c,81,b-10)
    lord(c,50,b-71,SILV);c.ivy([(71,b-20),(70,b-38)],3,seed=5,flowers=ROSE);front(c,b,3);return c.finish()
def col(c,x,b,h):
    c.idx(c.rect(x,b-h,9,h),PLASTER,np.choose(((c.X-x)%3).clip(0,2),[5,4.2,3])-((c.X-x)/9)*1.6)
    for y in (b-h-3,b-3): c.idx(c.rect(x-2,y,13,4),STONE,np.where(c.Y==y,5,np.where(c.Y==y+3,2,4)))
    m=c.rect(x-1,b-h+5,11,30)&~((c.Y>b-h+29)&(np.abs(c.X-x-4)<(c.Y-(b-h+29))))
    c.idx(m,CLOTHR,3-((c.X-x)/10)*1.4+np.cos((c.X-x)*1.3)*.5);c.idx(m&(c.Y==b-h+5),GOLDR,4);c.idx(c.ell(x+4.5,b-h+15,3)&~c.ell(x+6,b-h+14,2.4),GOLDR,4)
    y=b-h-3;c.idx(c.poly([(x-2,y-5),(x+10,y-5),(x+7,y),(x+1,y)]),GOLDR,3.6-((c.X-x)/10)*2)
    f=c.ell(x+4.5,y-9,4.2,6.5)|c.poly([(x+2,y-12),(x+5,y-20),(x+8,y-10)]);c.put(f,(238,104,44));c.put(c.ell(x+4.5,y-8,2.9,4.6),(255,178,58));c.put(c.ell(x+4.5,y-7,1.5,2.7),(255,242,170))
def L3():
    c=C(96,196);b=191;garden(c,b,8);col(c,7,b-10,78);col(c,80,b-10,78)
    plinth(c,24,b-44,48,25,gold=True);plaque(c,48,b-36);plinth(c,29,b-92,38,45,seed=9,gold=True)
    moon(c,48,b-76,8,GOLDR)
    c.ivy([(30,b-52),(40,b-56),(56,b-56),(66,b-52)],3,seed=3,flowers=ROSE)
    lord(c,50,b-95,GOLD);front(c,b,6);return c.finish()
def knight():
    """장식 조각상: 검을 짚은 기사"""
    c=C(36,68);b=63;P=SSTONE
    c.stone(5,b-15,26,15,STONE,8,seed=2,base=3.2);c.mul(c.rect(27,b-15,4,15),(.78,.76,.86));c.idx(c.rect(3,b-18,30,4),STONE,np.where(c.Y==b-18,5,np.where(c.Y==b-15,2,4)))
    F=b-18;cx=18
    part(c,c.poly([(cx-9,F-28),(cx+9,F-28),(cx+12,F-1),(cx-12,F-1)]),P,2,1.5,i=np.cos(c.X*1.1)*.5)
    for d in (-4,4): part(c,c.rect(cx+d-3,F-13,6,13),P,3.2,1.6)
    part(c,c.rect(cx-7,F-29,14,18),P,3.3,2);c.idx(c.rect(cx-7,F-15,14,2),P,1)
    for d in (-1,1): part(c,c.ell(cx+d*8,F-26,4,4),P,3.8 if d<0 else 3,1.6);part(c,c.line([(cx+d*8,F-23),(cx+d*6,F-18),(cx+d,F-18)],4),P,3.4,1)
    part(c,c.rect(cx-1,F-17,3,17),P,4.4,1.6);part(c,c.rect(cx-5,F-19,11,2),P,4,1)
    h=c.ell(cx,F-35,7,7);part(c,h,P,3.5,2.2);c.idx(c.rect(cx-5,F-36,11,2),P,.3);c.idx(c.rect(cx,F-36,1,7),P,1)
    part(c,c.line([(cx,F-42),(cx+6,F-43),(cx+8,F-38)],3),P,4,1.4)
    c.ivy([(7,b-3),(8,b-14),(11,b-20)],3,seed=2);c.bush(28,b-2,5,4,seed=3,flowers=ROSE);c.tufts(b+1,3,33,3,6);return c.finish()
S={'lord_statue':L1,'lord_statue_2':L2,'lord_statue_3':L3,'statue':knight}
if __name__=='__main__':
    W=Image.new('RGB',(1420,820),(96,172,86));x=10
    for n,f in S.items():
        im=f().im();im.save(f'/tmp/w/new/{n}.png');k=im.resize((im.width*4,im.height*4),0);W.paste(k,(x,810-k.height),k);x+=k.width+5
    W.save('/tmp/w/st2.png')
