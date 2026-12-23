# 새로 그린 도트 (폐허 조각 · 이정표 · 횃불 · 덤불 …) — 게임 그림(td/buildings/ruin.png)의 색을 그대로 씀
from PIL import Image, ImageDraw
import random, math
def hx(s,a=255): return (int(s[0:2],16),int(s[2:4],16),int(s[4:6],16),a)
OUT=hx('3b2617'); MOR=hx('776f63'); BR=hx('aaa08f'); BR2=hx('b9af9e'); BR3=hx('958c7d'); HI=hx('d6cdbb'); DK=hx('5f584f')
G1,G2,G3=hx('3d8a2d'),hx('62b03c'),hx('94d454')
W1,W2,W3,W4=hx('52301b'),hx('744627'),hx('9c6338'),hx('c48a50')
def new(w,h): return Image.new('RGBA',(w,h),(0,0,0,0))
def outline(im,col=OUT):
    w,h=im.size; o=new(w+2,h+2); o.paste(im,(1,1)); s=o.load(); r=o.copy(); d=r.load()
    for y in range(h+2):
        for x in range(w+2):
            if s[x,y][3]==0 and any(0<=x+a<w+2 and 0<=y+b<h+2 and s[x+a,y+b][3]>0 for a,b in((1,0),(-1,0),(0,1),(0,-1))): d[x,y]=col
    return r
def leaf(p,x,y,rg,W,H,n=5):
    for _ in range(n):
        a=x+rg.randint(-2,2);b=y+rg.randint(-2,2)
        for i,j,c in((0,0,G2),(1,0,G1),(0,1,G1),(-1,0,G2),(0,-1,G3)):
            if 0<=a+i<W and 0<=b+j<H and p[a+i,b+j][3]>0:p[a+i,b+j]=c
def bricks(im,rg,mask):
    p=im.load();w,h=im.size
    tone={}
    for y in range(h):
        for x in range(w):
            if not mask(x,y): continue
            row=(h-1-y)//6; ry=(h-1-y)%6; off=(row%2)*5; bx=(x+off)//10; rx=(x+off)%10
            t=tone.setdefault((row,bx),rg.choice([BR,BR,BR2,BR3]))
            p[x,y]=MOR if ry==0 or rx==0 else (HI if ry==5 and rx<8 and t!=BR3 else t)
def wall(w,h,seed,lo=.35,ivy=6,hole=False):
    rg=random.Random(seed); prof=[];cur=rg.uniform(lo,1)*h
    x=0
    while x<w:
        run=rg.choice([4,5,5,8,10]);cur=max(h*lo*.7,min(h,cur+rg.choice([-12,-6,-6,6,6,11])))
        for _ in range(run):prof.append(int(cur));x+=1
    im=new(w,h)
    hx0=rg.randint(8,max(9,w-22)) if hole else -99
    bricks(im,rg,lambda x,y:h-y<=prof[x])
    p=im.load()
    for x in range(w):
        y=h-prof[x]
        for k in range(3):
            if y+k<h: p[x,y+k]=HI if k<2 else BR2
        for y in range(h-3,h): p[x,y]=DK if y==h-1 else MOR
    if hole:
        for y in range(h-15,h-4):
            for x in range(hx0,hx0+9):
                if 0<=x<w and (y>h-13 or 2<=x-hx0<=6) and h-y<=prof[x]: p[x,y]=hx('3a2f35')
    for _ in range(ivy):
        x=rg.randrange(w);leaf(p,x,h-prof[x]+rg.randint(1,max(2,prof[x]-3)),rg,w,h,6)
    return outline(im)
def wallv(h,seed):  # 세로로 놓인 담: 윗면 + 앞면
    rg=random.Random(seed);w=13;im=new(w,h);p=im.load()
    jag=[rg.randint(0,3) for _ in range(w)]
    for x in range(w):
        for y in range(jag[x],h):
            face=y>=h-14
            p[x,y]=(MOR if (h-y)%6==0 or (x+((h-y)//6%2)*5)%10==0 else BR) if face else (MOR if y%9==0 or (x==6 and (y//9)%2) else HI if x<11 else BR2)
        p[x,h-1]=DK
    y=rg.randint(10,max(11,h-30))
    for yy in range(y,y+7):   # 이 빠진 곳
        for x in range(rg.randint(5,8),w): 
            if yy<h-15:p[x,yy]=BR3 if yy>y+4 else MOR
    for _ in range(5):leaf(p,rg.randrange(w),rg.randrange(4,h),rg,w,h,6)
    return outline(im)
def pillar(h,seed):
    rg=random.Random(seed);w=14;im=new(w,h);p=im.load()
    j=[rg.randint(0,5) for _ in range(w)]
    for y in range(h):
        for x in range(w):
            base=y>=h-6
            if not base and not(2<=x<=11):continue
            if y<j[x]:continue
            p[x,y]=(HI if y==h-6 else BR if y<h-1 else DK) if base else (HI if x in(3,4) else BR2 if x in(5,6,7) else MOR if x in(8,) else BR if x<10 else BR3)
            if not base and y%11==0:p[x,y]=MOR
    leaf(p,4,h-9,rg,w,h,7)
    return outline(im)
def fallen(w,seed):
    rg=random.Random(seed);h=12;im=new(w,h);p=im.load()
    for x in range(w):
        for y in range(h):
            if (x<2 and y<rg.randint(0,4)):continue
            p[x,y]=HI if y<3 else BR2 if y<6 else BR if y<9 else BR3 if y<11 else DK
            if x%13==0:p[x,y]=MOR
    d=ImageDraw.Draw(im);d.ellipse((w-8,0,w-1,h-1),fill=HI);d.ellipse((w-6,3,w-3,h-4),fill=BR3)
    for _ in range(3):leaf(p,rg.randrange(w-10),rg.randrange(h),rg,w,h,6)
    return outline(im)
def rubble(w,h,seed,n=9):
    rg=random.Random(seed);im=new(w,h);d=ImageDraw.Draw(im);it=[]
    for _ in range(n):
        s=rg.randint(4,9);cx=rg.gauss(w/2,w/5);k=1-abs(cx-w/2)/(w/2)
        it.append((h-2-rg.random()*(h-8)*max(0,k),cx,s))
    for y,x,s in sorted(it):
        x=max(1,min(w-s-2,int(x-s/2)));y=int(y);t=max(3,int(s*.75));y0=max(1,y-t)
        d.rectangle((x-1,y0-1,x+s+1,y0+t+1),fill=OUT)
        d.rectangle((x,y0,x+s,y0+t),fill=BR);d.line((x,y0,x+s-1,y0),fill=HI);d.line((x,y0+1,x+s//2,y0+1),fill=BR2);d.line((x,y0+t,x+s,y0+t),fill=MOR);d.line((x+s,y0,x+s,y0+t),fill=BR3)
        im.putpixel((x-1,y0-1),(0,0,0,0)) if im.getpixel((x-1,y0-1))==OUT else 0
    p=im.load()
    for _ in range(3):leaf(p,rg.randrange(w),rg.randrange(h//2,h),rg,w,h,5)
    return im
def arch(seed=3):  # 무너진 아치 (옛 성문 자리)
    w,h=78,70;rg=random.Random(seed);im=new(w,h)
    def m(x,y):
        cx,cy=39,34;r=math.hypot(x-cx,y-cy)
        if y>=34: return x<16 or x>=62 
        if x<16: return y>8+ (x*7%5)
        if x>=62: return y>24+(x*5%7)
        if 23<=r<=36 and x<46+(y%5): return True
        return False
    bricks(im,rg,m);p=im.load()
    for x in range(w):
        for y in range(h):
            if p[x,y][3] and (y==0 or not p[x,y-1][3]):
                for k in range(2):
                    if y+k<h and p[x,y+k][3]:p[x,y+k]=HI
            if y==h-1 and p[x,y][3]:p[x,y]=DK
    for _ in range(12):
        x,y=rg.choice([rg.randint(0,15),rg.randint(62,77),rg.randint(14,44)]),rg.randint(4,66);leaf(p,x,y,rg,w,h,7)
    return outline(im)
def bush(seed,dry=False):
    rg=random.Random(seed);w,h=20,14;im=new(w,h);d=ImageDraw.Draw(im)
    a,b,c=(hx('7d7a35'),hx('a39a48'),hx('c4bb63')) if dry else (hx('2c5a20'),hx('427f2a'),hx('5fa938'))
    for x,y,r in((5,9,4),(13,9,5),(9,6,5)):d.ellipse((x-r,y-r,x+r,y+r-1),fill=a)
    for x,y,r in((5,8,3),(13,8,3),(9,5,3)):d.ellipse((x-r,y-r,x+r-1,y+r-2),fill=b)
    for _ in range(9):im.putpixel((rg.randint(4,14),rg.randint(3,8)),c)
    return outline(im,hx('272212'))
def stump():
    im=new(16,13);d=ImageDraw.Draw(im);d.rectangle((3,4,12,11),fill=W2);d.line((4,5,4,10),fill=W3);d.line((11,5,11,11),fill=W1);d.point([(2,11),(13,11),(1,12),(14,12)],fill=W2);d.ellipse((2,0,13,6),fill=W4);d.ellipse((5,2,10,4),outline=W3)
    return outline(im)
def deadtree(seed):
    rg=random.Random(seed);im=new(44,60);d=ImageDraw.Draw(im)
    def br(x,y,a,l,w):
        x2,y2=x+math.cos(a)*l,y+math.sin(a)*l
        d.line((x,y,x2,y2),fill=hx('6b5647'),width=w)
        if w>1:d.line((x-1,y,x2-1,y2),fill=hx('8f7763'),width=1)
        if l>6:
            for s in(-1,1):br(x2,y2,a+s*rg.uniform(.3,.8),l*rg.uniform(.55,.75),max(1,w-2))
    br(22,58,-1.57,18,6);d.polygon([(16,59),(20,52),(25,52),(29,59)],fill=hx('6b5647'))
    return outline(im,hx('2d1b11'))
F=None
def signpost():
    im=new(38,46);d=ImageDraw.Draw(im)
    d.rectangle((17,2,20,44),fill=W2);d.line((17,2,17,44),fill=W3);d.line((20,3,20,44),fill=W1);d.rectangle((16,0,21,2),fill=W3)
    def board(y,l,r,dirn,col):
        pts=[(l,y),(r,y),(r+4,y+4),(r,y+8),(l,y+8)] if dirn>0 else [(l,y),(r,y),(r,y+8),(l,y+8),(l-4,y+4)]
        d.polygon(pts,fill=W3,outline=W1);d.line((l+1,y+1,r-1,y+1),fill=W4)
        d.rectangle((l+3,y+3,l+3+3,y+5),fill=col);d.line((l+9,y+4,r-3,y+4),fill=W1)
    board(5,6,30,-1,hx('8fb6e0'));board(15,8,31,1,hx('f1c94f'));board(25,8,30,-1,hx('d8504a'))
    d.ellipse((12,41,25,45),fill=BR3);d.rectangle((13,42,15,43),fill=HI);d.rectangle((21,42,23,43),fill=BR2)
    return outline(im)
def torch(lit,f=0):
    im=new(16,46);d=ImageDraw.Draw(im)
    d.rectangle((7,16,9,44),fill=W2);d.line((7,16,7,44),fill=W3);d.rectangle((5,14,11,18),fill=hx('4a4552'));d.line((5,14,11,14),fill=hx('8a8494'));d.rectangle((6,24,10,25),fill=W1);d.rectangle((5,43,11,45),fill=BR3)
    im=outline(im);d=ImageDraw.Draw(im)
    if lit:
        dx=[0,1,-1,0][f%4];dh=[0,-2,1,-1][f%4]
        d.polygon([(4,14),(5,8),(8+dx,1+dh+2),(11,7),(13,14)],fill=hx('e2582a'));d.polygon([(6,14),(7,9),(8+dx,5+dh+1),(10,9),(11,14)],fill=hx('f9a63a'));d.polygon([(7,14),(8,10),(10,14)],fill=hx('fff0b0'))
    else: d.rectangle((6,12,10,14),fill=hx('3a2f35'))
    return im
def grave(seed):
    im=new(12,15);d=ImageDraw.Draw(im);d.rounded_rectangle((1,0,10,14),4,fill=BR);d.rectangle((1,8,10,14),fill=BR);d.line((2,1,8,1),fill=HI);d.line((2,2,2,13),fill=HI);d.line((5,4,5,9),fill=DK);d.line((3,6,7,6),fill=DK);d.rectangle((1,13,10,14),fill=G1)
    return outline(im)
