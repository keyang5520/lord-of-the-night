"""폐허 잔해 · 이정표 · 횃불 그림을 다시 뽑음 (C-210). 실행: python art/source/ruins/export.py [assets/pixel/td 폴더]"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from PIL import Image
from art import *
O = (sys.argv[1].rstrip('/') if len(sys.argv) > 1 else str(HERE.parents[2] / 'assets/pixel/td')) + '/'
def fit(im,w,h):
    im=im.crop(im.getbbox()); c=Image.new('RGBA',(w,h)); c.alpha_composite(im.crop((0,max(0,im.height-h),min(w,im.width),im.height)) if im.width>w or im.height>h else im,((w-min(w,im.width))//2,h-min(h,im.height))); return c
def join(w,h,parts):
    c=Image.new('RGBA',(w,h))
    for im,x,b in parts: c.alpha_composite(im,(x,h-b-im.height))
    return c
objs={}
objs['ruin_wall']=fit(wall(32,34,3,hole=True),32,40)
objs['ruin_wall2']=fit(wall(32,26,11),32,40)
objs['ruin_pillar']=join(32,44,[(rubble(26,14,4),3,0),(pillar(36,1),8,3)])
objs['ruin_rubble']=fit(rubble(32,22,1),32,28)
objs['signpost']=signpost()
for i in range(4): objs['torch_%d'%i]=torch(True,i)
objs['torch_off']=torch(False,0)
b={}
base=Image.open(HERE / 'ruin_base.png').convert('RGBA').crop((0,60,64,80))
px=base.load()
for x in range(64):          # 담 그림 자리만 비우고 흙바닥만 남김
    for y in range(20):
        r,g,bb,al=px[x,y]
        if y<4: px[x,y]=(0,0,0,0) if y<2 else (0x5a,0x3a,0x22,255) if y==2 else (217,164,103,255)
        elif not (r>g+20) : px[x,y]=(217,164,103,255) if 1<x<62 and y<17 else px[x,y]
def based(parts):
    return join(64,80,[(base,0,0)]+parts)
b['ruin_hall']=based([(wallv(44,4),3,8),(wall(56,40,9,hole=True),5,10),(rubble(40,18,3),4,2),(pillar(30,7),44,4)])
b['ruin_arch']=based([(arch(),(64-arch().width)//2,8),(rubble(30,16,1),4,2),(fallen(30,4),30,3)])
# 새 느낌 색 (tools/building_art/paint.gd STONE · DSTONE · WOOD · DIRT · OUT)
MAP={'3b2617':'1b1020','776f63':'5d5670','aaa08f':'8d86a0','b9af9e':'a29bb4','958c7d':'7d7692','d6cdbb':'b9b2c8','5f584f':'3a3148','52301b':'44222a','744627':'5a2c28','9c6338':'95583b','c48a50':'c07a48','3d8a2d':'1c5546','62b03c':'2f8a4c','94d454':'5fbe56','d9a467':'b57f5c','5a3a22':'44222a'}
def recolor(im):
    im=im.convert('RGBA');px=im.load();hx3=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4));m={hx3(a):hx3(b) for a,b in MAP.items()}
    for y in range(im.height):
        for x in range(im.width):
            r,g,b_,a=px[x,y]
            if (r,g,b_) in m: px[x,y]=m[(r,g,b_)]+(a,)
    return im
objs={k:recolor(v) for k,v in objs.items()};b={k:recolor(v) for k,v in b.items()}
for k,v in objs.items(): v.convert('RGBA').save(O+'objects/%s.png'%k)
for k,v in b.items(): v.convert('RGBA').save(O+'buildings/%s.png'%k)
