import numpy as np
from PIL import Image, ImageDraw
def R(*s): return np.array([[int(c[i:i+2],16) for i in (0,2,4)] for c in s],float)
TERRA=R('4a1f2e','7d3036','a8443c','cb6046','e48656','f6b47c')
TEAL=R('1d3547','27515f','34727a','4b9690','76b9a4','b4dfc0')
HONEY=R('4d3020','7a4d26','a9722f','cf9840','eac062','fbe49c')
SLATE=R('232a4d','344173','4a5f9a','6784ba','90aed3','c6ddec')
PLUM=R('341a44','55285f','7a3a78','a0528e','c67aa6','ecb0c6')
MOSS=R('1e3a33','2d5a44','438052','65a260','96c676','cfe7a0')
WOOD=R('38201f','5c3628','83502f','ab7140','cf9a5c','ecc88a')
DWOOD=R('2a1a20','452a29','623d30','83573c','a5764f','c79c6e')
STONE=R('44405a','68647c','8f8a98','b3adb0','d2cbc2','eee7d8')
BRICK=R('3f1f2c','6b2f34','93463d','b5644b','d28a66','ecb892')
PLASTER=R('8a6a5e','b59379','d9bd98','efdcb6','faf0d3','fffbe9')
GRASS=R('2d6a42','41864a','5aa150','76ba58','98cf66','c2e27e')
DIRT=R('7a5238','98693f','b88650','cfa265','e0b97d','f0d5a0')
LEAF=R('1d4a3c','2a6a44','3f8a4b','5fab50','8cca5c','c3e57c')
PINE=R('173c40','20574d','2e7558','459463','6db270','a8d389')
WATER=R('24557f','2f78a8','3f9ac4','62bcd6','98dbe2','dff7ee')
IRON=R('20212f','34384a','4f566b','737c90','a3adbb','d9e1e4')
CLOTHR=R('5a1830','8a2438','b83a44','d95c55','ef8f78','ffc9ae')
GOLDR=R('6b3d1c','a06522','d1932f','f0bd48','ffdf78','fff6c0')
PORT=R('2c1a5e','4a2b96','6f44c8','9a6be6','c6a0fa','f1e2ff')
def hs(x,y=0,s=0):
    n=(np.asarray(x,dtype=np.int64)*374761393+np.asarray(y,dtype=np.int64)*668265263+s*1442695041)&0xffffffff
    n=((n^(n>>13))*1274126177)&0xffffffff
    return n^(n>>16)
def noise(w,h,cell,seed):
    r=np.random.default_rng(seed);gw,gh=int(w/cell)+3,int(h/cell)+3
    g=r.random((gh,gw));y,x=np.mgrid[0:h,0:w]/cell
    x0=x.astype(int);y0=y.astype(int);fx=x-x0;fy=y-y0;fx=fx*fx*(3-2*fx);fy=fy*fy*(3-2*fy)
    return (g[y0,x0]*(1-fx)+g[y0,x0+1]*fx)*(1-fy)+(g[y0+1,x0]*(1-fx)+g[y0+1,x0+1]*fx)*fy
FIRE={(214.,84.,42.),(250.,166.,62.),(255.,240.,170.),(246.,140.,52.),(255.,222.,110.)}
class C:
    def __init__(s,w,h,up=0):   # up = 위로 더 쓰는 높이 (y가 음수인 자리)
        h+=up;s.w,s.h,s.up=w,h,up;s.a=np.zeros((h,w,4));s.Y,s.X=np.mgrid[0:h,0:w];s.Y=s.Y-up;s.und=[];s.tf=[];s.lt=np.zeros((h,w),bool);s.fx=[]
    # 마스크
    def rect(s,x,y,w,h): return (s.X>=x)&(s.X<x+w)&(s.Y>=y)&(s.Y<y+h)
    def ell(s,cx,cy,rx,ry=None):
        ry=rx if ry is None else ry
        return ((s.X+.5-cx)/rx)**2+((s.Y+.5-cy)/ry)**2<=1
    def poly(s,pts):
        im=Image.new('1',(s.w,s.h));ImageDraw.Draw(im).polygon([(p[0],p[1]+s.up) for p in pts],fill=1);return np.array(im)
    def line(s,pts,t=1):
        im=Image.new('1',(s.w,s.h));ImageDraw.Draw(im).line([(p[0],p[1]+s.up) for p in pts],fill=1,width=t);return np.array(im)
    def put(s,m,col,a=255):
        col=np.asarray(col,float);s.lt[m]=col.ndim==1 and tuple(col) in FIRE
        if col.ndim==1: s.a[m,:3]=col
        else: s.a[m,:3]=col[m]
        s.a[m,3]=a
    def idx(s,m,ramp,i):
        i=np.clip(np.broadcast_to(np.round(i),s.X.shape).astype(int),0,len(ramp)-1);s.put(m,ramp[i])
    def mul(s,m,f):
        m=m&(s.a[...,3]>0);s.a[m,:3]*=np.array(f)
    def tint(s,m,col,k):
        m=m&(s.a[...,3]>0);s.a[m,:3]=s.a[m,:3]*(1-k)+np.array(col)*k
    # 부품
    def planks(s,x,y,w,h,ramp=WOOD,pw=6,seed=0,base=2,horiz=False):
        m=s.rect(x,y,w,h);u=(s.Y-y) if horiz else (s.X-x);v=(s.X-x) if horiz else (s.Y-y)
        k=u%pw;b=u//pw;i=base+(hs(b,0,seed)%3==0)*1-(hs(b,1,seed)%4==0)*1
        i=np.where(k==0,i+1,i);i=np.where(k==pw-1,base-2,i)
        i=i-((hs(b,(v+hs(b,3,seed)%17)//7,seed)%4==0)&(k==2)&(v%7<5))*1
        L=(h if not horiz else w)
        j=hs(b,7,seed)%max(L-6,1)+3
        i=np.where((v==j)&(k<pw-1),base-1,i)
        s.idx(m,ramp,i);return m
    def stone(s,x,y,w,h,ramp=STONE,sz=8,seed=0,base=3,m=None):
        m=s.rect(x,y,w,h) if m is None else m
        row=(s.Y-y)//(sz*5//8);ry=(s.Y-y)%(sz*5//8);H=sz*5//8
        off=(hs(row,0,seed)%sz);ux=s.X-x+off;wv=sz+ (hs(row,2,seed)%3)
        col=ux//wv;k=ux%wv;t=hs(col,row,seed+5)%7
        i=base+(t==0)*1-(t==1)*1-(t==2)*1
        i=np.where(ry==0,i+1,i);i=np.where((k==0)&(ry>0),i+.5,i)
        i=np.where((ry==H-1)|(k==wv-1),base-2,i)
        i=np.where(((k==0)|(k==wv-2))&((ry==0)|(ry==H-2)),base-1,i)
        s.idx(m,ramp,i);return m
    def plaster(s,x,y,w,h,ramp=PLASTER,seed=0,m=None):
        m=s.rect(x,y,w,h) if m is None else m
        n=noise(s.w,s.h,5,seed+3);i=3.6+(n-.5)*1.3-((s.Y-y)/max(h,1))*.5
        s.idx(m,ramp,i);return m
    def beam(s,pts,t=3,ramp=DWOOD,i=2):
        m=s.line(pts,t);s.idx(m,ramp,i)
        up=np.roll(m,1,0);l=np.roll(m,1,1);e=m&(~up|~l)&~(~up&False)
        s.idx(m&~l,ramp,i+1.4);r=np.roll(m,-1,1);s.idx(m&~r,ramp,i-1)
    def ao(s,x,y,w,n=5,k=.45):   # 처마 그늘 (차가운 색)
        for j in range(n):
            f=1-k*(1-j/n);s.mul(s.rect(x,y+j,w,1),(f,f*1.01,min(1,f*1.12)))
    def roof(s,x0,x1,y0,y1,inset,ramp=TERRA,seed=0,rh=6,tw=7,p=1.7,thatch=False,fascia=True):
        """앞으로 내려오는 지붕: 처마가 살짝 벌어지고 둥근 기와"""
        t=(s.Y-y0)/max(y1-y0,1);ins=inset*(1-np.clip(t,0,1)**p)
        m=(s.Y>=y0)&(s.Y<=y1)&(s.X>=x0+ins)&(s.X<=x1-ins)
        c=(x0+x1)/2;u=(s.X-c)/np.maximum((x1-x0)/2-ins,1)
        i=s._tile(s.X+200,y1-s.Y,rh,tw,seed,thatch)+(t<.25)*.6-(u>.72)*1-(u>.35)*.4+(u<-.6)*.4-(t>.85)*.3
        s.idx(m,ramp,i)
        s.idx(m&~np.roll(m,1,1),ramp,4);s.idx(m&~np.roll(m,-1,1),ramp,1)
        rx0,rx1=int(x0+inset)-1,int(x1-inset)+1   # 마룻대
        r=s.rect(rx0,y0-2,rx1-rx0+1,4);s.idx(r,ramp,np.where(s.Y==y0-2,5,np.where(s.Y<y0+1,3.6,1)));s.idx(r&((s.X-rx0)%6==5),ramp,2)
        if fascia:
            f=s.rect(x0,y1+1,x1-x0+1,2);s.idx(f,DWOOD,np.where(s.Y==y1+1,3,1))
        return m
    def _tile(s,X,V,rh,tw,seed,thatch=False):
        row=V//rh;r=rh-1-V%rh;sx=X+(row%2)*(tw//2);k=sx%tw;id_=sx//tw;t=hs(id_,row,seed)%9
        if thatch:
            i=3+(hs(X,V//4,seed)%4==0)*1.-(hs(X,V//5,seed+1)%4==0)*1.;return np.where(r==0,i-1.2,np.where(r==rh-1,i+.5,i))
        i=3+(t==0)*1.-(t==1)*1.-(t==2)*.6
        i=np.where(r==0,i-1.6,i);i=np.where(r==1,i-.6,i);i=np.where((r==rh-2)&(k>0)&(k<tw-1),i+1,i)
        i=np.where((r==rh-1)&((k<=0)|(k>=tw-2)),1.2,i);i=np.where((r==rh-1)&(k>0)&(k<tw-2),i+.2,i);i=np.where((k==tw-1)&(r<rh-1),i-1,i)
        return i
    def gable(s,cx,yt,half,h,d,ramp=TERRA,face='plaster',seed=0,band=4,p=1.25,wall=None):
        """앞박공: 세모 벽 + 뒤로 물러나는 지붕 두 면 (깊이 d)"""
        v=np.abs(s.X+.5-cx);L=s.X+.5<cx
        # 처마 쪽이 살짝 벌어짐
        line=yt+h*np.clip(v/half,0,1)**(1/p)
        inx=v<=half
        slope=inx&(s.Y<line+band)&(s.Y>=line-d)
        tri=inx&(s.Y>=line+band-1)&(s.Y<yt+h)&(v<half-3)
        if isinstance(face,str) and face=='plaster': s.plaster(0,yt,1,h,m=tri,seed=seed)
        elif isinstance(face,str): s.stone(0,yt,1,1,m=tri,seed=seed)
        else:
            k=s.X%5;s.idx(tri,face,np.where(k==0,3,np.where(k==4,1,2)))
        s.mul(inx&(s.Y>=line+band-1)&(s.Y<line+band+3)&(v<half-3),(.68,.68,.78))
        w=(line-s.Y).astype(int)+200
        i=s._tile(w+400,(half-v).astype(int)+40,5,6,seed)
        i=np.where(L,i+.5,i-.9)
        s.idx(slope&(s.Y<line),ramp,i)
        b=slope&(s.Y>=line);bi=np.where(L,4.2,2.6)-(s.Y-line)/band*2.2;s.idx(b,DWOOD,bi+.4)
        rd=(v<1.5)&(s.Y>=yt-d-1)&(s.Y<yt+2);s.idx(rd,ramp,np.where(s.X+.5<cx,5,3))
        e=slope&~np.roll(slope,1,0)&(s.Y<line);s.idx(e,ramp,np.where(L,4.4,2.4))
        return tri
    def window(s,x,y,w=8,h=9,shut=None,box=True,arch=False,seed=0,ramp=WOOD):
        fr=s.rect(x-1,y-1,w+2,h+2)
        if arch: fr=(fr&(s.Y>=y+w//2-1))|(s.ell(x+w/2,y+w/2,w/2+1,w/2+1)&(s.Y<y+w//2))
        gl=s.rect(x,y,w,h)
        if arch: gl=(gl&(s.Y>=y+w//2))|(s.ell(x+w/2,y+w/2,w/2,w/2)&(s.Y<y+w//2))
        s.idx(fr,ramp,4)
        d=(s.X-x)+(s.Y-y);i=1.2+((s.Y-y)/h)*1.4;i=np.where((d%9>=2)&(d%9<=3)&(d<h+3),4,i)
        s.idx(gl,WATER,i);s.mul(gl&(s.Y==y),(.7,.7,.8));s.lt|=gl
        s.idx(gl&((s.X==x+w//2)|(s.Y==y+h//2)),ramp,3.4)
        if shut is not None:
            for sx in (x-5,x+w+1):
                m=s.rect(sx,y-1,4,h+2);s.idx(m,shut,np.where(s.X==sx,4,np.where((s.Y-y)%3==2,2,3)))
        s.idx(s.rect(x-2,y+h+1,w+4,1),ramp,4.5)
        if box:
            s.idx(s.rect(x-2,y+h+2,w+4,3),DWOOD,np.where(s.Y==y+h+2,3,1.4));s.blooms(x-2,y+h,w+4,seed)
    def blooms(s,x,y,w,seed=0,cols=None):
        cols=cols or [(238,92,104),(255,214,98),(250,240,228),(214,110,178)]
        for k in range(w):
            g=hs(k,0,seed)%3;s.idx(s.rect(x+k,y+(g==0),1,3-(g==0)),LEAF,2+hs(k,1,seed)%3)
        for k in range(0,w-1,3):
            q=int(hs(k,2,seed));s.put(s.rect(x+k+q%2,y-1+(q>>3)%2,2,2),cols[(q>>5)%len(cols)]);s.put(s.rect(x+k+q%2,y-1+(q>>3)%2,1,1),np.minimum(255,np.array(cols[(q>>5)%len(cols)])+40))
    def door(s,x,y,w=10,h=16,ramp=WOOD,arch=True,sur=STONE,knob=True):
        """y = 문턱"""
        o=s.rect(x-2,y-h-1,w+4,h+1);d=s.rect(x,y-h+1,w,h-1)
        if arch:
            r=w/2;o=(s.rect(x-2,y-h+int(r),w+4,h-int(r)))|(s.ell(x+r,y-h+r+1,r+2)&(s.Y<y-h+r+1));d=(s.rect(x,y-h+int(r)+1,w,h-int(r)-1))|(s.ell(x+r,y-h+r+1,r)&(s.Y<y-h+r+1))
        if sur is not None: s.idx(o,sur,np.where((s.Y+(s.X>x+w/2))%4==0,2,np.where(s.X<x+w/2,4.3,3.4)))
        k=(s.X-x)%3;s.idx(d,ramp,np.where(k==0,3.2,np.where(k==2,1,2.2)));s.mul(d&(s.Y<y-h+5),(.7,.7,.8))
        for q in (y-h//4-1,y-h*5//8-1): s.idx(s.rect(x,q,w*2//3,1),IRON,2)
        if knob: s.put(s.rect(x+w-3,y-h//2+1,2,2),GOLDR[4])
        s.idx(s.rect(x-3,y,w+6,2),STONE,np.where(s.Y==y,5,3))
    def chimney(s,x,y,w=8,h=14,ramp=BRICK):
        s.stone(x,y,w,h,ramp,sz=5,seed=x);s.mul(s.rect(x+w-2,y,2,h),(.75,.72,.82))
        s.idx(s.rect(x-1,y-2,w+2,3),STONE,np.where(s.Y==y-2,5,np.where(s.Y==y,2,3.5)));s.idx(s.rect(x+2,y-3,w-4,2),IRON,0);s.fx.append(['smoke',x+w/2,y-4,1.0])
    def clump(s,cx,cy,r,ramp,lv,m0=None):
        m=s.ell(cx,cy,r,r*.85)
        if m0 is not None:m&=m0
        s.idx(m,ramp,lv);s.idx(m&~s.ell(cx-.9,cy-1,r,r*.85),ramp,lv-1);s.idx(m&s.ell(cx-r*.4,cy-r*.45,r*.42,r*.34),ramp,lv+1)
    def bush(s,cx,cy,rx,ry,ramp=LEAF,seed=0,n=None,r=(2,3.4),flowers=None):
        g=np.random.default_rng(seed);n=n or int(rx*ry*.75);P=[]
        for _ in range(n):
            a=g.random()*6.283;q=g.random()**.5;P.append((cx+np.cos(a)*q*rx,cy+np.sin(a)*q*ry))
        P.sort(key=lambda p:-p[1]*1.0+g.random()*3)
        s.idx(s.ell(cx,cy,rx,ry),ramp,1)
        for x,y in P:
            l=1.9-((x-cx)/rx)*.75-((y-cy)/ry)*1.25+g.random()*.5;s.clump(x,y,g.uniform(*r),ramp,np.clip(l,.6,4))
        if flowers:
            for k in range(max(3,n//7)):
                x,y=P[int(g.integers(len(P)))];c=flowers[k%len(flowers)];s.put(s.rect(int(x),int(y),2,2),c);s.put(s.rect(int(x),int(y),1,1),np.minimum(255,np.array(c)+45))
    def ivy(s,pts,t=3,seed=0,ramp=LEAF,flowers=None):
        g=np.random.default_rng(seed)
        for (a,b),(c,d) in zip(pts,pts[1:]):
            n=int(max(abs(c-a),abs(d-b))*.8)+1
            for k in range(n):
                q=k/n;x=a+(c-a)*q+g.normal()*t*.5;y=b+(d-b)*q+g.normal()*t*.5
                s.clump(x,y,g.uniform(1.4,2.4),ramp,g.uniform(1.6,3.6),s.a[...,3]>0)
                if flowers and g.random()<.16:s.put(s.rect(int(x),int(y),2,2)&(s.a[...,3]>0),flowers[int(g.integers(len(flowers)))])
    def barrel(s,x,y,w=8,h=10):
        m=s.rect(x,y+1,w,h-2)|s.rect(x+1,y,w-2,h);u=(s.X-x)/w;s.idx(m,WOOD,3.4-np.abs(u-.3)*3.2);s.idx(m&((s.Y==y+3)|(s.Y==y+h-3)),IRON,3.2-np.abs(u-.3)*3)
        s.idx(s.ell(x+w/2,y+1,w/2-1,1.3),DWOOD,1)
    def crate(s,x,y,z=9):
        s.idx(s.rect(x,y,z,z),WOOD,2.2);s.idx(s.rect(x,y,z,2),WOOD,4.4);s.idx(s.rect(x,y+z-2,z,2),WOOD,3);s.idx(s.rect(x,y,2,z),WOOD,4);s.idx(s.rect(x+z-2,y,2,z),WOOD,2.6)
        s.idx(s.line([(x+2,y+z-3),(x+z-3,y+2)],1),WOOD,3.6);s.mul(s.rect(x,y+z-1,z,1),(.7,.7,.75))
    def sack(s,x,y,w=8,h=8):
        m=s.ell(x+w/2,y+h/2+1,w/2,h/2);s.idx(m,PLASTER,3.2-((s.X-x)/w)*1.6);s.idx(s.rect(x+w//2-1,y-1,3,2),PLASTER,2);s.idx(s.rect(x+w//2-1,y+1,3,1),WOOD,2)
    def pot(s,x,y,seed=0):
        s.idx(s.poly([(x,y+4),(x+8,y+4),(x+6,y+10),(x+2,y+10)]),BRICK,3.5-((s.X-x)/8)*1.8);s.idx(s.rect(x-1,y+3,10,2),BRICK,4);s.bush(x+4,y,5,4,seed=seed,r=(1.5,2.4),flowers=[(238,92,104),(255,190,200)])
    def logs(s,x,y,n=3,r=4):
        for row in range(n):
            for k in range(n-row):
                cx=x+r+row*r+k*2*r;cy=y-r-row*(r*1.7)
                s.idx(s.ell(cx,cy,r),DWOOD,1);s.idx(s.ell(cx-.3,cy-.3,r-1),WOOD,4.4);s.idx(s.ell(cx,cy,r-2),WOOD,3.4);s.idx(s.rect(int(cx)-1,int(cy)-1,1,1),WOOD,2)
    def lantern(s,x,y):
        s.idx(s.rect(x,y,5,7),IRON,1);s.put(s.rect(x+1,y+2,3,4),GOLDR[4]);s.put(s.rect(x+1,y+2,1,2),GOLDR[5]);s.lt|=s.rect(x+1,y+2,3,4);s.idx(s.rect(x+1,y-1,3,1),IRON,3)
    def fence(s,x,y,n,gap=8):
        for q in (y-7,y-3): s.idx(s.rect(x,q,(n-1)*gap+3,2),WOOD,np.where(s.Y==q,4.3,2))
        for k in range(n): s.idx(s.rect(x+k*gap,y-10,3,10),WOOD,np.where(s.X==x+k*gap,4.6,np.where(s.Y==y-10,5,2.6)))
    def sign(s,x,y,w,h,ramp=WOOD):
        s.idx(s.rect(x,y,w,h),ramp,np.where(s.Y==y,5,np.where(s.Y==y+h-1,2,4)));s.idx((s.rect(x,y,w,h))&((s.X==x)|(s.X==x+w-1)),ramp,2.4)
    def rw(s,x,y,r,ramp=WATER,cross=True):   # 둥근 창
        g=s.ell(x,y,r);s.idx(s.ell(x,y,r+1.1),WOOD,4);s.idx(g,ramp,2.6-(s.Y-y)/r*.7);s.lt|=g
        if cross: s.idx(g&((s.X==int(x))|(s.Y==int(y))),WOOD,3.5)
    def fire(s,x,y,r,m=None,fx=True):
        m=np.ones_like(s.lt) if m is None else m
        for k,c in ((1,(214,84,42)),(.68,(250,166,62)),(.38,(255,240,170))): s.put(s.ell(x,y+r*(1-k)*.5,r*k,r*k*.85)&m,c)
        if fx:s.fx.append(['glow',x,y,5.0])
    def light(s):   # 밤 창 불빛: 유리 · 등불 · 불만
        o=np.zeros_like(s.a);lum=s.a[...,:3].mean(-1);v=np.zeros_like(lum)
        for x in range(s.w):
            r=0
            for y in range(s.h):
                r=r+1 if s.lt[y,x] else 0;v[y,x]=r
        warm=np.array([(255,232,140),(255,214,104),(255,186,76),(246,150,58)],float);k=np.clip((v-1)//4,0,3).astype(int);col=warm[k]
        hot=np.zeros_like(s.lt)
        for f in FIRE: hot|=(np.abs(s.a[...,:3]-np.array(f)).sum(-1)<1)
        col=np.where((lum>190)[...,None]&~hot[...,None],np.array([255,246,196.]),col);col=np.where(hot[...,None],s.a[...,:3],col)
        o[...,:3]=col;o[...,3]=255;o[~(s.lt&(s.a[...,3]>200))]=0
        return Image.fromarray(o.astype(np.uint8),'RGBA')
    def found(s,x,y,w,h=6,seed=3): # 돌 밑단
        s.stone(x-1,y,w+2,h,sz=8,seed=seed,base=3);s.mul(s.rect(x-1,y+h-1,w+2,1),(.72,.72,.8))
    def tufts(s,*a,**k): s.tf.append((a,k))
    def _tufts(s,y,x0,x1,seed=0,n=8):   # 밑동 풀
        g=np.random.default_rng(seed)
        for _ in range(n):
            x=int(g.integers(x0,x1));h=int(g.integers(2,5))
            for k in (-1,0,1): s.idx(s.rect(x+k,y-h+abs(k),1,h-abs(k)),GRASS,g.uniform(1,4))
    def finish(s):
        """색 있는 외곽선: 옆 색을 어둡게"""
        op=s.a[...,3]>200;src=s.a.copy();best=np.zeros((s.h,s.w,3));n=np.zeros((s.h,s.w))
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
            o=np.roll(op,(dy,dx),(0,1));c=np.roll(src,(dy,dx),(0,1))
            if dy==1:o[0]=0
            if dy==-1:o[-1]=0
            if dx==1:o[:,0]=0
            if dx==-1:o[:,-1]=0
            m=o&~op;best[m]+=c[m,:3];n[m]+=1
        m=n>0;c=best[m]/n[m][:,None];s.a[m,:3]=c*np.array([.34,.30,.40])+np.array([10,6,16]);s.a[m,3]=255
        for m,col in s.und:
            m=m&(s.a[...,3]==0);s.a[m,:3]=col[m];s.a[m,3]=255
        for a,k in s.tf: s._tufts(*a,**k)
        return s
    def im(s): return Image.fromarray(np.clip(s.a,0,255).round().astype(np.uint8),'RGBA')
