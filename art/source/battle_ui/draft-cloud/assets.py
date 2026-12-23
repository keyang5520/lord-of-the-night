import sys; sys.path.append('/mnt/project-files/mockups/night-map/source')
from pix2 import pix
from ui import *
import os
D='/tmp/g/assets/pixel/battle/'
for s in('bg','skills','ally','ui'): os.makedirs(D+s,exist_ok=True)
for kd in('camp','wood'):
    for n in('night','lit'): pix(f'/tmp/b/w/{kd}_{n}.png',f'/tmp/b/w/{kd}_depth.png',D+f'bg/{kd}_{n}.png',10,56)
for kk,im in SK.items(): im.save(D+('ui/hand.png' if kk=='hand' else f'skills/dh_{kk}.png'))
for nm,i in(('브람','h_bram'),('브란','h_brann'),('세라','h_sera'),('엘린','h_elin'),('카스','h_kas')): FR[nm].crop((1,0,53,48)).save(D+f'ally/{i}.png')
def new(w,h): i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); d.fontmode='1'; return i,d
def drop(n,c,hi,ol=None):
    i,d=new(7,10); d.polygon([(3,0),(6,5),(0,5)],fill=c); d.ellipse([0,3,6,9],fill=c,outline=ol)
    if hi: d.point((2,5),fill=hi); d.point((2,6),fill=hi)
    i.save(D+f'ui/{n}.png')
drop('drop_on','#ff4d5e','#ffc0c4'); drop('drop_use','#ffd76b','#fff2c0'); drop('drop_off','#2c2338',None,'#4a3e5c')
def pip(n,c,ol=None):
    i,d=new(5,7); d.polygon([(2,0),(4,3),(0,3)],fill=c); d.ellipse([0,2,4,6],fill=c,outline=ol); i.save(D+f'ui/{n}.png')
pip('pip_on','#ff4d5e'); pip('pip_dim','#6a6078'); pip('pip_lack','#1a1424','#ff6478')
for n,c in(('star_on',GOLD),('star_off','#6a6078')):
    i,d=new(7,9); x,y=3,4; d.polygon([(x,y-4),(x+1,y-1),(x+3,y),(x+1,y+1),(x,y+4),(x-1,y+1),(x-3,y),(x-1,y-1)],fill=c); i.save(D+f'ui/{n}.png')
for n,c in(('eye_on',GOLD),('eye_off','#b9aecb')):
    i,d=new(15,11); d.polygon([(0,5),(7,0),(14,5),(7,10)],fill=c,outline=DARK); d.rectangle([6,3,8,7],fill=DARK); i.save(D+f'ui/{n}.png')
i,d=new(13,9); d.polygon([(0,4),(6,0),(12,4),(6,8)],fill=GOLD,outline=DARK); d.rectangle([5,3,6,5],fill=DARK); i.save(D+'ui/saw.png')
R=31
def medal(hot):
    i,d=new(2*R+1,2*R+1); cx=cy=R; C=lambda r,f:d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=f)
    C(R,DARK); C(R-1,SVD); d.arc([1,1,2*R-1,2*R-1],180,340,fill=SVH,width=2); C(R-3,DARK); C(R-4,'#2c2338'); C(R-9,DARK); C(R-10,'#54142a' if hot else '#221c2e'); d.chord([cx-R+11,cy-R+11,cx+R-11,cy+R-11],190,350,fill='#7c1f38' if hot else '#2e263c'); return i
medal(1).save(D+'ui/medal_on.png'); medal(0).save(D+'ui/medal_off.png')
for n,c in(('ring_red','#ff4d5e'),('ring_dim','#a83048'),('ring_gold',GOLD)):
    i,d=new(2*R+1,2*R+1); d.ellipse([4,4,2*R-4,2*R-4],fill=c); d.ellipse([9,9,2*R-9,2*R-9],fill=(0,0,0,0)); i.save(D+f'ui/{n}.png')
for n,c in(('glow_red','#ff3b52'),('glow_gold','#ffb040')):
    q=R+8; i,d=new(2*q+1,2*q+1)
    for y in range(2*q+1):
        for x in range(2*q+1):
            r=math.hypot(x-q,y-q)
            if R<r<=q and BM[y%4,x%4]<(1-(r-R)/8)*.8: i.putpixel((x,y),rgb(c)+(255,))
    i.save(D+f'ui/{n}.png')
# 모닥불: 돌 · 장작 + 불꽃 3장 (배경 픽셀 단위)
i,d=new(34,22)
for t in range(11):
    a=t*math.tau/11; x,y=17+13*math.cos(a),12+7.5*math.sin(a); c=('#8a8c98','#6e7080','#a09a94')[t%3]; d.ellipse([x-3,y-3,x+3,y+2],fill=c,outline='#2a2430'); d.point((x-1,y-2),fill='#c8c4c0')
for a,b,c in(((9,14),(24,9),'#5a3a26'),((10,9),(25,14),'#6e4a30')): d.line([a,b],fill='#241610',width=4); d.line([a,b],fill=c,width=2)
i.save(D+'ui/pit.png')
sheet_,sd=new(24*3,30)
for f in range(3):
    ox=f*24+12; sh=(-1,1,0)[f]; hh=(20,23,18)[f]
    for r_,c in((9,'#ff7a2c'),(6,'#ffb347'),(3,'#fff0b0')):
        t=hh*r_/9*1.05; b=26; sd.polygon([(ox-r_,b-2),(ox-r_*.55-sh,b-t*.55),(ox-1+sh*2,b-t),(ox+r_*.5+sh,b-t*.6),(ox+r_,b-2)],fill=c); sd.ellipse([ox-r_,b-r_*.7,ox+r_,b+r_*.35],fill=c)
sheet_.save(D+'ui/flame.png')
i,d=new(9,18); d.rectangle([4,8,5,17],fill='#6a4a30'); d.line([4,8,4,17],fill='#8a6440'); d.ellipse([1,1,7,8],fill='#ff9a3c'); d.ellipse([3,3,6,7],fill='#fff0b0'); d.point((4,0),fill='#ff7a2c'); i.save(D+'ui/torch.png')
i,d=new(27,10)
for s in(-1,1):
    ex,ey=13,5; d.polygon([(ex+s*3,ey+1),(ex+s*12,ey-5),(ex+s*10,ey+1),(ex+s*5,ey+3)],fill='#ff3b52'); d.point((ex+s*7,ey),fill='#ffe0e0')
i.save(D+'ui/eyes.png')
c=Image.new('RGB',(1200,1330),'#40364e')
for j,n in enumerate(('camp_night','wood_night','wood_lit')): c.paste(Image.open(D+f'bg/{n}.png').convert('RGB').resize((770,433)),(0,j*440))
y=0
for f in sorted(os.listdir(D+'ui')):
    im=Image.open(D+'ui/'+f); im=im.resize((im.width*2,im.height*2),0); c.paste(im,(800+(y//1300)*170,y%1300),im); y+=im.height+6
c.save('/tmp/b/o/z.png')
# 유닛 동그라미 (C-215, 캐릭터 그림이 오기 전까지): 작은 것 · 큰 것 (강한 몹) · 쓰러진 것
for n,c,hi,ol in(('ally','#6f9fd8','#a9cdf5','#1c2c4c'),('lit','#e0905c','#ffc08a','#4a2010'),('dark','#7c5a5c','#a07c78','#2a1820'),('tracker','#d8c07c','#fff0b8','#4a3a18'),('white','#ffffff','#ffffff','#6a6078')):
    for big,r in(('',9),('_big',12)):
        i,d=new(2*r+1,2*r+4); d.ellipse([0,2*r-4,2*r,2*r+3],fill=(8,8,16,200)); d.ellipse([0,0,2*r,2*r],fill=c,outline=ol); d.chord([2,2,2*r-2,2*r-2],190,350,fill=hi); d.ellipse([3,4,2*r-3,2*r-2],fill=c); i.save(D+f'ui/unit_{n}{big}.png')
i,d=new(19,12); d.ellipse([0,2,18,11],fill='#4a5068',outline='#22263a'); i.save(D+'ui/unit_down.png')
