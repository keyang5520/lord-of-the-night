from b2 import *
PK=[(238,92,104),(250,240,228)];YL=[(255,214,98),(250,240,228)];VI=[(214,110,178),(250,190,205)];WH=[(250,240,228)];RS=[(226,62,84),(255,120,130)]
def wall(c,x,w,yt,yb,k='p',seed=0,posts=(),ramp=None,rail=True):
    if k=='p':
        c.plaster(x,yt,w,yb-yt,seed=seed)
        for q in (x,*posts,x+w-3): c.beam([(q+1,yt),(q+1,yb-1)],3)
        if rail: c.beam([(x,yb-1),(x+w-1,yb-1)],3)
    elif k=='w': c.planks(x,yt,w,yb-yt,ramp or WOOD,5,seed=seed,base=3)
    else:
        c.stone(x,yt,w,yb-yt,ramp if ramp is not None else STONE,9,seed=seed,base=3);c.mul(c.rect(x+w-4,yt,4,yb-yt),(.8,.79,.87))
    c.ao(x,yt,w,4)
def spire(c,x,w,yt,b,rh,ramp,seed=0,k='s',over=5,fin='gold',wr=None):
    """탑 + 뾰족 지붕"""
    wall(c,x,w,yt,b,k,seed,ramp=wr,rail=False);c.mul(c.rect(x+w*3//4,yt,w-w*3//4,b-yt),(.86,.85,.92));c.tint(c.rect(x,yt,3,b-yt),(255,240,205),.2)
    c.roof(x-over,x+w+over-1,yt-rh,yt-2,(w+2*over)/2-2.5,ramp,seed=seed,p=1.4);c.ao(x,yt,w,5)
    cx=x+w//2
    if fin=='gold': c.idx(c.rect(cx-1,yt-rh-8,2,8),GOLDR,3);c.idx(c.ell(cx,yt-rh-8,2.3),GOLDR,4.4)
    elif fin=='flag': c.idx(c.rect(cx-1,yt-rh-13,2,13),IRON,3);c.idx(c.poly([(cx+1,yt-rh-13),(cx+12,yt-rh-10),(cx+1,yt-rh-6)]),CLOTHR,3.4)
def dormer(c,cx,yt,ramp,seed=0,w=5,h=6):
    c.plaster(cx-w//2-2,yt+6,w+5,h+6,seed=seed);c.gable(cx+.5,yt,w//2+6,9,6,ramp,seed=seed,band=3);c.window(cx-w//2,yt+9,w,h,box=False)
def wins(c,y,xs,w=8,h=10,**k):
    for x in xs: c.window(x,y,w,h,seed=x,**k)
def bay(c,cx,yt,half,h,yb,ramp,k='p',seed=0,d=12,ground=None,gk='s'):
    """앞으로 나온 박공 몸채 (벽 + 세모 지붕)"""
    x=int(cx-half+6);w=int(half*2-11);g=ground or yb
    wall(c,x,w,yt+h-2,g,k,seed,rail=ground is not None)
    if ground: wall(c,x,w,g,yb,gk,seed+2)
    c.gable(cx,yt,half,h,d,ramp,seed=seed,face='plaster' if k=='p' else ('s' if k=='s' else WOOD))
    c.ao(x+1,yt+h,w-2,4,.3)
def steps(c,cx,y,ws,ramp=STONE):
    for k,w in enumerate(ws): c.idx(c.rect(cx-w//2,y+k*3,w,3),ramp,np.where(c.Y==y+k*3,5,3.2))
def awn(c,x,y,n,w=4,h=6,ramp=CLOTHR):
    for k in range(n):
        m=c.rect(x+k*w,y,w,h)|(c.ell(x+k*w+w/2,y+h,w/2+.1,2)&(c.Y>=y+h));c.idx(m,ramp if k%2==0 else PLASTER,4.5-(c.Y-y)/h*1.7)
    c.mul(c.rect(x,y+h+2,n*w,2),(.72,.7,.8))
def flag(c,x,y,h=14,ramp=CLOTHR):
    c.idx(c.rect(x,y,2,h),WOOD,3);c.idx(c.rect(x+2,y+1,8,9)&~((c.Y>y+7)&(np.abs(c.X-x-5.5)<1.6)),ramp,3.6-(c.X-x)/10);c.put(c.rect(x+5,y+4,2,2),GOLDR[4]);c.idx(c.ell(x+1,y-1,1.8),GOLDR,4.3)
def banner(c,x,y,w,h,ramp=CLOTHR,moon=True):
    m=c.rect(x,y,w,h)&~((c.Y>y+h-4)&(np.abs(c.X+.5-x-w/2)<(c.Y-(y+h-4))));c.idx(m,ramp,3.3-(c.X-x)/w*1.3);c.idx(c.rect(x-1,y-1,w+2,2),GOLDR,3.4)
    if moon: c.idx(c.ell(x+w/2,y+h*.4,2.8)&~c.ell(x+w/2+1.5,y+h*.4-1,2.3),GOLDR,4.3)
def moon(c,x,y,r,bg=PORT):
    c.idx(c.ell(x,y,r+1.4),GOLDR,3);c.idx(c.ell(x,y,r),bg,1.2);m=c.ell(x,y,r*.8)&~c.ell(x+r*.36,y-r*.2,r*.66);c.idx(m,GOLDR,4.5);c.lt|=m
def mug(c,x,y):
    c.idx(c.rect(x,y,6,7),HONEY,4.2-(c.X-x)*.3);c.idx(c.rect(x,y-1,6,2),PLASTER,5);c.idx((c.rect(x+6,y+1,2,4))&~c.rect(x+6,y+2,1,2),HONEY,2.6)
def steam(c,pts):
    for x,y,r in pts: m=c.ell(x,y,r)&(c.a[...,3]==0);c.put(m,(246,250,246),150)
def W(h=0,w=74,b=81): return C(w,b+5,up=h)
def bar(c,x,y,w,h=5,ramp=STONE): c.idx(c.rect(x,y,w,h),ramp,np.where(c.Y==y,5,np.where(c.Y==y+h-1,1.8,3.4)))
