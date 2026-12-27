# 도트 붓: 부드러운 곡선을 4배로 칠한 뒤 줄이고, 명암은 '단계 수'를 쌓아 또렷한 덩어리로 끊음
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, math
W,H,S=576,240,4
def rgb(h): return np.array([int(h[i:i+2],16) for i in(0,2,4)],np.float32)
def spline(P,closed=True,n=10):
    P=[np.array(p,float) for p in P];N=len(P);o=[]
    for i in range(N if closed else N-1):
        a,b,c,d=(P[(i+k)%N] if closed else P[min(max(i+k,0),N-1)] for k in(-1,0,1,2))
        t=np.linspace(0,1,n,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not closed:o.append(P[-1][None])
    return np.vstack(o)
CAM=[1.,288.,120.,0.,0.]   # 확대 · 중심 · 흔들림 (그림을 늘리지 않고 다시 그림)
def cover(polys):
    im=Image.new('L',(W*S,H*S));d=ImageDraw.Draw(im)
    for p in polys: d.polygon([(((float(x)-CAM[1])*CAM[0]+CAM[1]+CAM[3])*S,((float(y)-CAM[2])*CAM[0]+CAM[2]+CAM[4])*S) for x,y in p],fill=255)
    return np.asarray(im.reduce(S),np.float32)/255
def shape(P,curve=True): return cover([spline(P) if curve else P])
def ell(x,y,rx,ry,rot=0):
    t=np.linspace(0,2*math.pi,48);c,s=math.cos(rot),math.sin(rot)
    return cover([np.c_[x+rx*np.cos(t)*c-ry*np.sin(t)*s,y+rx*np.cos(t)*s+ry*np.sin(t)*c]])
def stroke_poly(P,w,curve=True):   # w: 굵기 목록 (끝이 가늘어짐)
    q=spline(P,False) if curve and len(P)>2 else np.array([np.array(P[0])*(1-t)+np.array(P[-1])*t for t in np.linspace(0,1,12)])
    g=np.gradient(q,axis=0);n=np.c_[-g[:,1],g[:,0]]/(np.hypot(*g.T)[:,None]+1e-6)
    r=np.interp(np.linspace(0,1,len(q)),np.linspace(0,1,len(w)),w)[:,None]/2
    return np.vstack([q+n*r,(q-n*r)[::-1]])
def stroke(P,w,curve=True): return cover([stroke_poly(P,w,curve)])
def strokes(L): return cover([stroke_poly(P,w) for P,w in L])
def blur(m,r):
    if r<=0:return m
    return np.asarray(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)),np.float32)/255
YY,XX=np.mgrid[0:H,0:W].astype(np.float32)
class Tone:   # 한 재질의 명암: 숫자를 쌓고 마지막에 단계로 끊음
    def __init__(s,base): s.t=np.zeros((H,W),np.float32)+base
    def add(s,m,k,b=0): s.t+=blur(m,b)*k; return s
    def ramp(s,cols):
        i=np.clip(np.rint(s.t),0,len(cols)-1).astype(int); return np.array([rgb(c) for c in cols])[i]
class Can:
    def __init__(s,c): s.a=np.zeros((H,W,3),np.float32)+rgb(c)
    def lay(s,m,col): 
        c=rgb(col) if isinstance(col,str) else col; m=m[...,None]; s.a=s.a*(1-m)+c*m
def snap(a,cols):  # 정해진 색으로만
    P=np.array([rgb(c) for c in cols]); d=((a[:,:,None]-P[None,None])**2*np.array([1.,1.3,.9])).sum(-1); return P[d.argmin(-1)].astype(np.uint8)
