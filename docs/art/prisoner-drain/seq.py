# 장면 순서: drain_scene.gd의 묶음과 같은 이름 · 같은 장 수
from scene import *
def splat(c,k):     # 화면에 튄 피 (k = 0 ~ 1 흘러내림)
    r=np.random.default_rng(9); d=[];e=[]
    for x,y,R in((70,48,17),(112,86,7),(36,96,9),(506,176,19),(470,206,8),(540,130,8),(150,30,5),(446,30,6),(90,190,6),(528,60,5)):
        n=26; an=np.linspace(0,2*math.pi,n,endpoint=False); q=np.c_[np.cos(an),np.sin(an)]*(R*np.where(np.arange(n)%2,r.uniform(.62,.9,n),r.uniform(.72,1.18,n)))[:,None]+(x,y); d.append(spline(q)); e.append(spline((q-(x,y))*.55+(x-R*.15,y-R*.2)))
        for _ in range(int(R*.7)): a=r.uniform(0,6.28); u=R*r.uniform(1.2,2.2); d.append(spline([(x+u*math.cos(a)+w*math.cos(b),y+u*math.sin(a)+w*math.sin(b)) for b,w in((0,1.5),(1.57,1.2),(3.14,1.5),(4.7,1.2))]))
        if R>7: d.append(stroke_poly([(x+R*.2,y+R*.5),(x+R*.25,y+R+22*k*R/17),(x+R*.22,y+R+38*k*R/17+3)],[R*.4,R*.18+1,R*.26+1]))
    z=list(CAM); CAM[:]=[1.,288.,120.,0.,0.]; m=cover(d); m2=cover(e); CAM[:]=z
    c=c*(1-m[...,None])+rgb('5e0a16')*m[...,None]; mi=np.roll(m,(1,1),(0,1))*m*(m>.9); c=c*(1-mi[...,None])+rgb('9c1220')*mi[...,None]; return c*(1-m2[...,None]*.9)+rgb('c42630')*m2[...,None]*.9
def dim(a,f): 
    l=a.mean(-1,keepdims=True); return a*f+(l*np.array([.35,.22,.42]))*(1-f)*f
def B(rise,fl,gl=0.,lit=1.,z=1.): return('b',rise,fl,gl,lit,z)
def F(e,sx=0,sy=0,sp=-1,f=1.,**k): return('f',e,sx,sy,sp,f,k)
def G(e,sx,**k): return F(e,sx,tilt=k.pop('tilt',-4),turn=k.pop('turn',5),**k)          # 겁: 고개를 칼에서 돌리고 눈만 칼을 봄
def Z(e,sx,sy,**k): return F(e,sx,sy,tilt=k.pop('tilt',5),turn=k.pop('turn',-4),z=k.pop('z',1.03),**k)   # 비명: 고개가 반대로 젖혀지고 가까워짐
PARTS=[
 ('RAISE',[B(0,0),B(.22,1),B(.55,2),B(.83,3),B(.96,0),B(1,1)]),
 ('GLINT',[B(1,2,.12),B(1,3,.4),B(1,0,.7),B(1,1,1.),B(1,2,1.),B(1,3)]),
 ('FEAR',[G(0,0,look=(1,2),wide=.62,tilt=-2,turn=2,z=.95),G(0,0,look=(-2,1),wide=.9,tilt=-3,turn=4,z=.955),G(0,.6,quiv=1,z=.96),G(.05,-.6,quiv=2,tear=.3,z=.965),G(.02,.7,quiv=3,tear=.45,z=.97),G(.08,-.7,quiv=4,tear=.6,z=.975,look=(-3.6,.6)),G(.03,.6,quiv=5,tear=.75,z=.98,look=(-3.6,.6)),G(.1,-.6,quiv=6,tear=.85,z=.985)]),
 ('SCREAM',[F(.45,0,0,tilt=0,turn=1,tear=.9,look=(-2.4,0),z=1.),Z(.88,1.5,-1.5,tear=.95,look=(-1.8,-.4),blood=.45,run=0),Z(1.,-2,1,tear=1,look=(-1.5,-.5),blood=.9,run=.1,sp=0.),Z(1.05,1.5,0,tear=1,look=(-1.5,-.5),blood=1.1,run=.25,sp=.12),Z(.97,-1.5,-1,tear=1,look=(-1.3,-.6),blood=1.15,run=.4,sp=.25,tilt=4.4),Z(1.06,1.5,1,tear=1,look=(-1.5,-.6),blood=1.2,run=.55,sp=.38,tilt=5.5),Z(.98,-1,-.5,tear=1,look=(-1.4,-.7),blood=1.2,run=.7,sp=.5,tilt=4.6),Z(1.05,1,.5,tear=1,look=(-1.5,-.7),blood=1.2,run=.8,sp=.62,tilt=5.4)]),
 ('LAST',[Z(.85,0,0,tear=1,look=(-1,-1.5),blood=1.2,run=.85,sp=.7,f=.85),Z(.62,0,2,tear=1,look=(-.5,-2.6),blood=1.2,run=.9,limp=.35,sp=.78,f=.66,tilt=7),Z(.45,0,4,tear=1,look=(0,-3.4),blood=1.2,run=.95,limp=.6,sp=.85,f=.48,tilt=9),Z(.38,0,6,tear=1,look=(0,-3.6),blood=1.2,run=1,limp=.7,sp=.9,f=.3,tilt=10),Z(.36,0,7,tear=1,look=(0,-3.6),blood=1.2,run=1,limp=.72,sp=.95,f=.15,tilt=10.5),Z(.36,0,7,tear=1,look=(0,-3.6),blood=1.2,run=1,limp=.72,sp=1.,f=.05,tilt=10.5)])]
def draw(s):
    CAM[:]=[1.,288.,120.,0.,0.]
    if s[0]=='b': return butler(s[1],s[2],s[3],s[4]).clip(0,255)
    _,e,sx,sy,sp,f,k=s; a=man(e,sx,sy,**k)
    if sp>=0: a=splat(a,sp)
    return dim(a,f).clip(0,255)
def palette(fr,n=128):   # 모든 장이 같이 쓰는 색
    q=np.concatenate([f[::3,::3].reshape(-1,3) for f in fr]); u,c=np.unique((q//4).astype(int),axis=0,return_counts=True); u=u*4.+2; w=c**.45; W_=np.array([1.,1.15,.95])
    r=np.random.default_rng(1); P=u[r.choice(len(u),1,p=w/w.sum())]; d=((u-P[0])**2).sum(1)
    for _ in range(n-1): i=r.choice(len(u),p=d*w/(d*w).sum()); P=np.vstack([P,u[i]]); d=np.minimum(d,((u-u[i])**2).sum(1))
    for _ in range(12):
        k=((u[:,None]-P[None])**2).sum(-1).argmin(1)
        for j in range(n):
            m=k==j
            if m.any(): P[j]=(u[m]*w[m,None]).sum(0)/w[m].sum()
    return P.round()
def snapP(a,P):
    q=(a//2).astype(int); u,inv=np.unique(q.reshape(-1,3),axis=0,return_inverse=True); k=np.concatenate([((x[:,None]*2.+1-P[None])**2).sum(-1).argmin(1) for x in np.array_split(u,8)]); return P[k][inv.ravel()].reshape(H,W,3).astype(np.uint8)
