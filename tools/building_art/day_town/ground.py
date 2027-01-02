import json,sys,re
from b2 import *
N=int(sys.argv[1]);OUT=sys.argv[2]
j=json.load(open(f'/tmp/w/now{N}/map.json'));MW,MH=j['size'];P=16;W,H=MW*P,MH*P
Y,X=np.mgrid[0:H,0:W]
def bl(m,r):
    from PIL import ImageFilter
    return np.array(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)))/255.
# 풀: 큰 얼룩 셋 + 잔 풀결
g=noise(W,H,110,1)*.5+noise(W,H,44,2)*.32+noise(W,H,15,3)*.18
i=np.where(g>.60,3,np.where(g>.36,2,2)).astype(float);edge=(g>.595)&(g<.605)
img=GRASS[i.astype(int)].copy()
mid=(GRASS[2]+GRASS[3])/2;img[(g>.5)&(g<=.60)]=mid;img[g<.38]=(GRASS[1]*.45+GRASS[2]*.55)
rng=np.random.default_rng(4)
def px(x,y,c):
    if 0<=x<W and 0<=y<H: img[y,x]=c
grassmask=np.ones((H,W),bool)
# 길: 영주 집 → 갈림길 (구불구불, 가장자리에 풀이 파고듦)
tr=np.zeros((MH,MW))
for x,y in j['trail']:
    if 0<=x<MW and 0<=y<MH: tr[y,x]=1
rd=bl(np.kron(tr,np.ones((P,P))),9)+(noise(W,H,9,7)-.5)*.34+(noise(W,H,26,8)-.5)*.22
# 문 앞 닳은 흙
cx0,cy0,cw,ch=[int(v) for v in re.findall(r'\d+',j['castle'])]
door=np.zeros((H,W))
for k,x,y,w,h,t,tw,th,b in j['items']:
    if k=='building' and b not in('flowerbed','fishing_hut','farm','portal','training_yard'):
        cx,by=(x+w/2)*P,(y+h)*P
        door=np.maximum(door,1.05-np.hypot((X-cx)/(w*P*.50),(Y-by+2)/15)*.8)
door=door+(noise(W,H,8,11)-.5)*.5
road=(rd>.42)|(door>.5);rim=((rd>.34)|(door>.38))&~road
di=2.9+(noise(W,H,12,12)-.5)*2.3+(noise(W,H,4,13)-.5)*1.1
img[rim]=GRASS[1]*.5+DIRT[1]*.5;img[road]=DIRT[np.clip(np.round(di),1,4).astype(int)][road]
up=road&~np.roll(road,2,0);img[up]=DIRT[1]
# 영주 집 앞 돌 광장 (2단계부터): 둥근 포석, 틈에 풀
ccx,ccy=(cx0+cw/2)*P,(cy0+ch)*P-38
if N==9:
    dx,dy=(X-ccx)/190,(Y-ccy)/112;d=np.hypot(dx,dy)+(noise(W,H,10,15)-.5)*.10;pl=d<1
    R_=np.hypot(dx,dy)*112;ring=(R_//9).astype(int);a=(np.arctan2(dy,dx)+np.pi)/(2*np.pi);cnt=np.maximum(6,(ring*9+4)*2*np.pi/15).astype(int);u=(a*cnt+(ring%2)*.5)
    sid=hs(u.astype(int)%cnt,ring,3);fu=u%1;fr=R_%9
    joint=(fr<1.1)|(fu<.085);warm=R('6d6472','8c8288','b0a6a4','cbc1b6','ded5c6','efe8d8')
    si=2.9+((sid%5)==0)*1.-((sid%5)==1)*.9+(fr>7.4)*.0+((fr>7.2)&(Y<ccy)|((fr<2.2)&(Y>=ccy)))*.9
    img[pl]=warm[np.clip(np.round(si),0,5).astype(int)][pl]
    gj=noise(W,H,7,19)+np.hypot(dx,dy)*.45;img[pl&joint]=warm[1];img[pl&joint&(gj>.86)]=GRASS[1]*.6+warm[1]*.4
    miss=pl&(d>.88)&(sid%4==0);img[miss]=GRASS[2];img[miss&joint]=GRASS[1];road&=~pl;rim&=~pl
else: pl=np.zeros((H,W),bool)
free=~(road|pl|rim)
# 풀포기 · 꽃 · 자갈
land=np.array([[c not in '0N' for c in r] for r in j['rows']])
for _ in range(9000):
    x,y=int(rng.integers(2,W-3)),int(rng.integers(3,H-2))
    if not free[y,x]: continue
    k=rng.random();l=g[y,x]
    if k<.62:
        c=GRASS[4] if l>.5 else GRASS[3];c2=GRASS[1]
        px(x,y,c);px(x,y-1,c);px(x-1,y-1,c);px(x+2,y,c);px(x+2,y-1,c);px(x+1,y,c2);px(x,y+1,c2);px(x+2,y+1,c2)
    elif k<.92: px(x,y,GRASS[1]);px(x+1,y,GRASS[1]);px(x+2,y-1,GRASS[1])
fl=[(250,244,230),(255,218,104),(240,128,150),(196,150,240)]
for _ in range(150):   # 꽃무리
    cx,cy=rng.integers(20,W-20),rng.integers(20,H-20);c=np.array(fl[int(rng.integers(4))])
    for _ in range(int(rng.integers(3,9))):
        x,y=int(cx+rng.normal()*9),int(cy+rng.normal()*6)
        if 2<x<W-3 and 2<y<H-3 and free[y,x]: px(x,y+2,GRASS[1]);px(x,y+1,GRASS[1]);px(x-1,y,c);px(x+1,y,c);px(x,y-1,c);px(x,y+1,c*.85);px(x,y,(255,226,120) if c[2]>120 else (214,130,50))
for _ in range(1100):
    x,y=int(rng.integers(2,W-3)),int(rng.integers(3,H-2))
    if road[y,x]: px(x,y,DIRT[5]);px(x+1,y,DIRT[4]);px(x,y+1,DIRT[1]);px(x+1,y+1,DIRT[1])
for _ in range(6000):   # 길 가장자리 풀
    x,y=int(rng.integers(2,W-3)),int(rng.integers(4,H-2))
    if rim[y,x]:
        for q in range(-1,2): c=GRASS[int(rng.integers(2,5))];px(x+q,y,c);px(x+q,y-1,c)if q else px(x,y-2,c)
# 그림자: 해는 왼쪽 앞, 그림자는 오른쪽 뒤로
sh=np.zeros((H,W))
def art(t,b,x,y):
    n=t.split('/')[-1][:-4];D='/tmp/w/new/'
    try: return Image.open(D+n+'.png')
    except FileNotFoundError: return Image.open('/tmp/w/repo/'+t[6:])
for k,x,y,w,h,t,tw,th,b in j['items']:
    im=np.array(art(t,b,x,y).convert('RGBA'))[...,3]>200;ih,iw=im.shape
    obj=k=='object';cx=(x+w/2)*P;base=(y*P+P*1.9) if obj else (y+h)*P
    if b in('farm','training_yard','fishing_hut'): continue
    ys,xs=np.nonzero(im);hgt=ih-1-ys
    dep=0 if obj else 10
    for s_ in (0,.5):
        gx=(cx-iw/2+xs+hgt*.42+s_).astype(int);gy=(base-3-dep*.4-hgt*.26-s_).astype(int);ok=(gx>=0)&(gx<W)&(gy>=0)&(gy<H);sh[gy[ok],gx[ok]]=1
    e=((X-cx)/(iw*.5))**2+((Y-base+2)/(4 if obj else 5))**2<1;sh[e]=1
sh=(bl(sh,1.2)>.42)
img[sh]=img[sh]*np.array([.62,.68,.78])+np.array([2,5,12])
# 구름 사이 햇빛: 아주 넓게 따뜻하게/서늘하게
lt=noise(W,H,230,21);img=img*(1+((lt-.5)*.16)[...,None]*np.array([1.2,1.,.4]))
Image.fromarray(np.clip(img,0,255).astype(np.uint8)).save(OUT)
