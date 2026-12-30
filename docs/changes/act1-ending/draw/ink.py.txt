# 잉크 붓: 검은 바탕에 빛 조각을 얹고, 굵기가 변하는 선과 빗금으로 다듬음
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, math, random
W,H,S=1920,1080,2
K='0b0607'
def rgb(h): return tuple(int(h[i:i+2],16) for i in(0,2,4))
class C:
    def __init__(s,seed=1,bg=K):
        s.im=Image.new('RGB',(W*S,H*S),rgb(bg)); s.d=ImageDraw.Draw(s.im); s.seed=seed; s.r=random.Random(seed); s.M=[(1,0,0,0,1,0)]; s.st=[]; s.warp=None
    # 자리 옮기기
    def at(s,x,y,k=1,rot=0,kx=None): 
        c,n=math.cos(rot),math.sin(rot); kx=kx or k; A,B,X,D,E,Y=s.M[-1]; p=(kx*c,-k*n,x,kx*n,k*c,y); s.M.append((A*p[0]+B*p[3],A*p[1]+B*p[4],A*p[2]+B*p[5]+X,D*p[0]+E*p[3],D*p[1]+E*p[4],D*p[2]+E*p[5]+Y)); s.k=abs(k)
    def end(s): s.M.pop()
    def T(s,P): 
        a,b,c,d,e,f=s.M[-1]; P=P if s.warp is None else [s.warp(x,y) for x,y in P]; return [(a*x+b*y+c,d*x+e*y+f) for x,y in P]
    def rough(s,P,amp,step=26,close=True):
        o=[];n=len(P)
        for i in range(n if close else n-1):
            (x,y),(u,v)=P[i],P[(i+1)%n]; L=math.hypot(u-x,v-y)+1e-6; m=max(1,int(L/step)); nx,ny=-(v-y)/L,(u-x)/L
            for j in range(m):
                t=j/m; q=s.r.uniform(-amp,amp) if j else s.r.uniform(-amp,amp)*.3; o.append((x+(u-x)*t+nx*q,y+(v-y)*t+ny*q))
        if not close:o.append(P[-1])
        return o
    def raw(s,P,col): s.d.polygon([(x*S,y*S) for x,y in P],fill=rgb(col))
    def poly(s,P,col=K,amp=2.2,step=26): s.raw(s.rough(s.T(P),amp,step),col)
    def ink(s,P,w,col=K,curve=True,amp=.9):
        q=np.array(s.T(P),float)
        if curve and len(q)>2: q=spl(q)
        else:
            q=np.vstack([np.linspace(q[i],q[i+1],8,endpoint=False) for i in range(len(q)-1)]+[q[-1:]])
        g=np.gradient(q,axis=0); n=np.c_[-g[:,1],g[:,0]]/(np.hypot(*g.T)[:,None]+1e-6)
        r=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w)/2
        a=r+np.array([s.r.uniform(-amp,amp)*min(1,x/2) for x in r]); b=r+np.array([s.r.uniform(-amp,amp)*min(1,x/2) for x in r])
        s.raw([tuple(p) for p in np.vstack([q+n*a[:,None],(q-n*b[:,None])[::-1]])],col)
    def hatch(s,E,d,n,l,w,col=K,jit=.35):   # 선 E를 따라 방향 d로 삐치는 빗금
        E=np.array(E,float); seg=np.hypot(*np.diff(E,axis=0).T); cum=np.r_[0,np.cumsum(seg)]
        for i in range(n):
            t=(i+s.r.uniform(.1,.9))/n*cum[-1]; x=np.interp(t,cum,E[:,0]); y=np.interp(t,cum,E[:,1])
            L=l*s.r.uniform(.45,1.25); a=s.r.uniform(-jit,jit)*.5; dx=d[0]*math.cos(a)-d[1]*math.sin(a); dy=d[0]*math.sin(a)+d[1]*math.cos(a)
            s.ink([(x-dx*4,y-dy*4),(x+dx*L*.5,y+dy*L*.5),(x+dx*L,y+dy*L)],[w*s.r.uniform(.7,1.2),w*.6,0],col,False,.5)
    def clip(s,P):   # 이 모양 안에만 그리기
        m=Image.new('L',s.im.size,0); ImageDraw.Draw(m).polygon([(x*S,y*S) for x,y in s.T(P)],fill=255); s.st.append((s.im,m)); s.im=s.im.copy(); s.d=ImageDraw.Draw(s.im)
    def unclip(s): 
        im,m=s.st.pop(); im.paste(s.im,(0,0),m); s.im=im; s.d=ImageDraw.Draw(im)
    def limb(s,P,w,col,lit=None,dark=K,edge=9,side=1,sh=.42,curve=False,ticks=()):
        # 팔다리 · 손가락: 검은 윤곽 → 살색 → 그늘 → 밝은 모서리
        k=np.array(P[-1],float)-np.array(P[-2],float); k/=np.hypot(*k); P=list(P)+[tuple(np.array(P[-1])+k*w[-1]*.38)]; w=list(w)+[w[-1]*.5]
        s.ink(P,[x+edge*2 for x in w],K,curve,1.2); s.ink(P,w,col,curve,.8)
        q=np.array(P,float); g=np.gradient(q,axis=0); n=np.c_[-g[:,1],g[:,0]]/(np.hypot(*g.T)[:,None]+1e-6); r=np.array(w)[:,None]/2
        if lit: s.ink([tuple(p) for p in q-side*n*r*.42],[x*.44 for x in w],lit,curve,1.2)
        s.ink([tuple(p) for p in q+side*n*r*(1-sh)],[x*sh for x in w],dark,curve,1.6)
        m2=(q[:-1]+q[1:])/2; nn=(n[:-1]+n[1:])/2; rr=(r[:-1]+r[1:])/2
        for i in range(len(m2)):
            k=q[i+1]-q[i]; L=np.hypot(*k); s.hatch([tuple(q[i]+side*n[i]*r[i]*(1-2*sh)),tuple(q[i+1]+side*n[i+1]*r[i+1]*(1-2*sh))],tuple(-side*nn[i]),max(2,int(L/15)),float(rr[i][0])*.55,max(2.5,float(rr[i][0])*.13),dark)
        for t in ticks:
            x,y=(np.interp(t,np.linspace(0,1,len(q)),q[:,i]) for i in(0,1)); a=n[min(len(q)-1,int(t*(len(q)-1)+.5))]; m=np.interp(t,np.linspace(0,1,len(w)),w)/2
            for o in(-1,1):
                k=np.array(P[-1],float)-np.array(P[0],float); k/=np.hypot(*k); s.ink([(x-a[0]*m*.7+k[0]*o*4,y-a[1]*m*.7+k[1]*o*4),(x+k[0]*o*7,y+k[1]*o*7),(x+a[0]*m*.5+k[0]*o*4,y+a[1]*m*.5+k[1]*o*4)],[1,3.4,1],K,True,.4)
    def out(s,path,glow=(960,540),seed=3,vig=1.0):
        im=s.im.resize((W,H),Image.LANCZOS); a=np.asarray(im,np.float32); rn=np.random.RandomState(seed)
        def noise(n,b): 
            z=Image.fromarray((rn.rand(H//n+2,W//n+2)*255).astype(np.uint8)).resize((W,H),Image.BICUBIC).filter(ImageFilter.GaussianBlur(b)); z=np.asarray(z,np.float32); return (z-z.mean())/z.std()
        if DARK: a=a*.82+a.mean(-1,keepdims=True)*np.array([.17,.14,.13])
        lum=a.max(-1); g=noise(1,.7); m=noise(5,2); L=noise(60,20)
        k=1+.045*g+.035*m+.06*L
        Y,X=np.mgrid[0:H,0:W]; D=np.hypot((X-glow[0])/1150,(Y-glow[1])/760); k*=np.clip((.98 if DARK else 1.12)-(.62 if DARK else .42)*vig*np.clip(D-.2,0,2),.2,1.12)
        a=a*k[...,None]
        wear=(g*.6+m*.9)>2.35; a[wear&(lum>50)]*=.55   # 인쇄가 벗겨진 점
        im=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); im.save(path,**({'quality':90,'subsampling':0} if path.endswith('jpg') else {}))
def spl(P,n=9):
    N=len(P);o=[]
    for i in range(N-1):
        a,b,c,d=(P[min(max(i+k,0),N-1)] for k in(-1,0,1,2)); t=np.linspace(0,1,n,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o.append(P[-1][None]); return np.vstack(o)
WCOL=['a8431c','842c14','5a1b0e','360f0a','1c0807']
import os
DARK=os.environ.get('DARK')
if DARK: WCOL=['7c3018','5c2010','3c130c','220b08','130706']
def wall(c,lx,ly,seed=5,rot=-.05,size=1.0,gain=1.0):   # 판화처럼 찍힌 벽돌
    if DARK: gain*=.66
    c.r=random.Random(seed*7); r=random.Random(seed); c.at(960,540,1,rot); bh=92*size; y=-760; row=0
    while y<760:
        x=-1250-r.uniform(0,120)
        while x<1250:
            w=r.uniform(120,235)*size; px,py=c.T([(x+w/2,y+bh/2)])[0]
            D=math.hypot((px-lx)/1.25,py-ly)/(430*gain)+r.uniform(-.28,.28); i=int(D*1.7)
            if i<5 and r.random()>.05:
                g=7*size; P=[(x+g+r.uniform(-4,6),y+g+r.uniform(-4,6)),(x+w-g+r.uniform(-6,4),y+g+r.uniform(-4,6)),(x+w-g+r.uniform(-6,4),y+bh-g+r.uniform(-6,4)),(x+g+r.uniform(-4,6),y+bh-g+r.uniform(-6,4))]
                if r.random()<.45:  # 깨진 모서리
                    k=r.randrange(4); a=P[k];b=P[k-1];d=P[(k+1)%4]; f=r.uniform(.12,.35); P[k:k+1]=[(a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f),(a[0]+(d[0]-a[0])*f*.7,a[1]+(d[1]-a[1])*f*.7)]
                c.poly(P,WCOL[max(0,i)],3,18)
                if i<4:
                    e=WCOL[max(0,i)+1]
                    for _ in range(r.randrange(2,6)):  # 긁힌 자국
                        a=x+r.uniform(.1,.8)*w;b=y+r.uniform(.2,.8)*bh;L=r.uniform(15,60); c.ink([(a,b),(a+L*.5,b+r.uniform(-5,5)),(a+L,b+r.uniform(-8,8))],[0,r.uniform(2,6),0],r.choice([e,K,e]))
                    if r.random()<.6: c.hatch([(x+w*.55,y+bh-g),(x+w-g,y+bh-g),(x+w-g,y+bh*.4)],(-.6,-.8),r.randrange(4,9),26,5)
                    if r.random()<.5:   # 크게 닳은 자리
                        a=x+r.choice([0,w]); b=y+r.choice([g,bh-g]); u=1 if a==x else -1; v=1 if b<y+bh/2 else -1; f=r.uniform(.2,.55)*w; h=r.uniform(.3,.75)*bh
                        c.poly([(a,b),(a+u*f,b),(a+u*f*.7,b+v*h*.25),(a+u*f*.45,b+v*h*.3),(a+u*f*.35,b+v*h*.7),(a,b+v*h)],K,4,12); c.hatch([(a+u*f*.9,b),(a+u*f*.45,b+v*h*.4),(a,b+v*h)],(u*.7,v*.7),r.randrange(4,9),18,4.5)
                    if r.random()<.22:
                        a=x+r.uniform(.2,.7)*w; c.ink([(a,y),(a+r.uniform(-14,14),y+bh*.4),(a+r.uniform(-20,20),y+bh*.7),(a+r.uniform(-30,30),y+bh)],[7,5,3,1],K,False)
            x+=w
        y+=bh; row+=1
    c.end(); c.r=random.Random(c.seed)   # 벽은 늘 같고 인물 선만 떨림
def splat(c,x,y,R,col='a50f0c',lite='d8301c',seed=0,run=0,dirn=None):
    r=random.Random(seed); P=[]; n=r.randrange(13,19)
    for i in range(n*2):
        a=i/(n*2)*2*math.pi; q=R*(r.uniform(.95,1.75) if i%2 else r.uniform(.5,.72))
        if dirn is not None: q*=1+.9*max(0,math.cos(a-dirn))**3
        P.append((x+math.cos(a)*q,y+math.sin(a)*q*.9))
    c.poly(P,col,1.5,12)
    if R>14: c.ink([(x-R*.4,y-R*.2),(x-R*.1,y-R*.42),(x+R*.25,y-R*.3)],[0,R*.16,0],lite)
    for _ in range(int(6+R/6)):
        a=r.uniform(0,6.28) if dirn is None else r.gauss(dirn,.45); d=R*r.uniform(1.7,4.2); q=R*r.uniform(.05,.2)+1.5; u,v=x+math.cos(a)*d,y+math.sin(a)*d
        c.ink([(u-math.cos(a)*q*2.2,v-math.sin(a)*q*2.2),(u,v),(u+math.cos(a)*q,v+math.sin(a)*q)],[0,q*1.8,q*.8],col,False)
    if run:
        for o in(-.25,.3): 
            L=run*r.uniform(.5,1); c.ink([(x+R*o,y),(x+R*o+2,y+L*.6),(x+R*o,y+L)],[R*.3,R*.13,R*.22],col)
def spray(c,x,y,ang,L,n,sz,spread=.16,bend=0,seed=0,col='a50f0c',lite='d8301c',drip=0):   # 칼끝에서 뿌려진 핏줄기
    r=random.Random(seed)
    for i in range(n):
        t=r.random()**.75; a=ang+r.gauss(0,spread)*(.35+t)+bend*t; d=L*t; u,v=x+math.cos(a)*d,y+math.sin(a)*d; q=sz*r.uniform(.25,1)*(1-.55*t); l=q*r.uniform(1.5,6); e=a+bend*.5
        P=[(u-math.cos(e)*l,v-math.sin(e)*l),(u,v),(u+math.cos(e)*q*.9,v+math.sin(e)*q*.9)]
        c.ink(P,[0,q*1.15,q*.6],col,False,1.2)
        if q>sz*.6: c.ink([(u-math.cos(e)*l*.5,v-math.sin(e)*l*.5-q*.15),(u,v-q*.2)],[0,q*.2],lite,False,.3)
        if drip and r.random()<.3: 
            m=drip*r.uniform(.3,1); c.ink([(u,v),(u+1,v+m*.6),(u,v+m)],[q*.6,q*.28,q*.45],col)
def slash(c,P,w,col='a50f0c',lite='d8301c',seed=0,drip=0,n=16):
    r=random.Random(seed); c.ink(P,w,col,True,3); q=spl(np.array(P,float)); m=max(w)
    for _ in range(n):
        i=r.randrange(2,len(q)-2); k=q[i+1]-q[i-1]; k/=np.hypot(*k)+1e-6; s=r.choice([-1,1]); d=r.uniform(.35,1.5)*m; z=m*r.uniform(.06,.24); u,v=q[i][0]-k[1]*d*s,q[i][1]+k[0]*d*s
        c.ink([(u-k[0]*z*4,v-k[1]*z*4),(u,v),(u+k[0]*z,v+k[1]*z)],[0,z*1.3,z*.5],col,False)
    c.ink([tuple(p+np.array([0,-m*.13])) for p in q[len(q)//4:len(q)*3//4:4]],[0,m*.1,m*.03,m*.08,0],lite)
    for _ in range(drip and 4): 
        i=r.randrange(len(q)//5,len(q)*4//5); L=drip*r.uniform(.4,1); u,v=q[i]; c.ink([(u,v),(u+2,v+L*.5),(u,v+L)],[m*.38,m*.13,m*.22],col)
def chain(c,A,B,sag,n,sz,col='54566a',lit='b8764a'):
    for i in range(n):
        t=(i+.5)/n; x=A[0]+(B[0]-A[0])*t; y=A[1]+(B[1]-A[1])*t+sag*4*t*(1-t); a=math.atan2(B[1]-A[1]+sag*4*(1-2*t),B[0]-A[0]); c.at(x,y,1,a)
        L=math.hypot(B[0]-A[0],B[1]-A[1])/n*.72
        if i%2: c.ink([(-L,0),(L,0)],[sz*.75+8]*2,K,False); c.ink([(-L*.9,0),(L*.9,0)],[sz*.42]*2,col,False); c.ink([(-L*.7,-sz*.1),(L*.6,-sz*.1)],[0,sz*.16,0],lit,False)
        else:
            def el(a,b): return [(math.cos(t)*a,math.sin(t)*b) for t in np.linspace(0,6.28,15)[:-1]]
            c.poly(el(L+5,sz*.75+5),K); c.poly(el(L,sz*.75),col); c.ink([(-L*.85,-sz*.2),(-L*.3,-sz*.6),(L*.5,-sz*.55)],[2,sz*.2,1],lit); c.poly(el(L*.58,sz*.36),K)
        c.end()
