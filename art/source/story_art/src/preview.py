"""확인용 그림만 만듦 (최종 그림은 Aseprite Lua). 저장소 맨 위에서: python art/source/story_art/src/preview.py 낮화면.png
낮화면.png = 영지 1일 낮을 1152x648로 찍은 것 (없으면 낮 그림은 건너뜀)"""
import sys, os
from PIL import Image, ImageChops, ImageDraw, ImageFont
R='art/source/story_art/';P=R+'preview/';RGBA='RGBA'
op=lambda p:Image.open(p).convert(RGBA)
def tint(i,k):
    a=i.getchannel('A');c=ImageChops.multiply(i.convert('RGB'),Image.new('RGB',i.size,tuple(int(255*v) for v in k)));c.putalpha(a);return c
def x2(i,n=2): return i.resize((i.width*n,i.height*n),0)
def gif(name,frames,ms,focus=None):
    # 색표 하나를 같이 씀 (장마다 색이 떨리지 않게)
    s=Image.new('RGB',(frames[0].width,frames[0].height*4))
    for k in range(4): s.paste(frames[k*(len(frames)-1)//3].convert('RGB'),(0,k*frames[0].height))
    if focus: # 작은 물건의 색이 색표에서 밀려나지 않게 그 자리를 크게 넣음
        n=len(frames);f=[frames[k].crop(focus).resize((frames[0].width,frames[0].height*2),0).convert('RGB') for k in (n//4,n//2,n*2//3,n-1)]
        t=Image.new('RGB',(s.width,s.height+f[0].height*4));t.paste(s,(0,0))
        for k,i in enumerate(f): t.paste(i,(0,s.height+k*i.height))
        s=t
    pal=s.quantize(255,dither=0);q=[f.convert('RGB').quantize(palette=pal,dither=0) for f in frames]
    q[0].save(P+name,save_all=True,append_images=q[1:],duration=ms,loop=0)
# ── 낮
if len(sys.argv)>1:
    g=op(sys.argv[1]);DAY=(.725,.76,.94)   # 그 화면의 낮 색조 (영주 집 그림과 화면을 견줘 잰 값)
    def put(f,x,y): i=x2(tint(op(f),DAY));g.alpha_composite(i,(x,y-i.height))
    put(R+'kennel_empty.png',536,432);put(R+'trap_big_day.png',712,432)
    g.save(P+'day.png')
    x2(g.crop((320,140,900,460))).save(P+'day_zoom.png')
# ── 숲 전투
night,lit=op('assets/pixel/battle/bg/wood_night.png'),op('assets/pixel/battle/bg/wood_lit.png')
m=Image.new('L',(576,324),50);d=ImageDraw.Draw(m)
for k in range(5): d.ellipse((300-190+k*26,165-95+k*13,300+190-k*26,165+95-k*13),fill=70+k*18)
wood=x2(Image.composite(lit,night,m));DARK=(.8,.83,.96)
B,F=op(R+'trap_big_back_sheet.png'),op(R+'trap_big_front_sheet.png')
T=(88,88);tc=lambda im,k:im.crop((k*176,0,k*176+176,120))
wolf=op('art/source/battle_dot/enemy_night/ash_fang_sheet.png');shade=op('assets/pixel/battle/hero/shadow.png')
def fig(sheet,k,w,h,flip):
    i=sheet.crop((k*w,0,k*w+w,h));return tint(i.transpose(0) if flip else i,DARK)
hero={n:op(f'art/source/battle_dot/hero_night/{n}_sheet.png') for n in ('mirabel','bram')}
AT=(600,360) # 덫 자리 (화면)
def battle(trap,wf,wx,hf=0,bf=0):
    o=wood.copy()
    for n,x,y,k in (('bram',300,300,bf),('mirabel',400,430,hf)):
        o.alpha_composite(shade,(x-30,y-9));o.alpha_composite(fig(hero[n],k,144,116,False),(x-54,y-108))
    p=(AT[0]-T[0],AT[1]-T[1])
    if trap is not None: o.alpha_composite(tint(tc(B,trap),DARK),p)
    if wf is not None: o.alpha_composite(fig(wolf,wf,212,160,True),(int(wx)-119,AT[1]+2-150))
    if trap is not None: o.alpha_composite(tint(tc(F,trap),DARK),p)
    return o
WX=AT[0]+26   # 왼쪽을 보는 송곳니의 발 기준점: 앞발이 발판에 오게
w=battle(12,20,860);small=op('art/source/battle_fx/party/trap_on.png').crop((192,0,240,32))
w.alpha_composite(tint(small,DARK),(470-24,362-20));w.save(P+'battle_wait.png')  # 왼쪽 작은 것 = 지금 있는 보통 덫;battle(24,29,WX).save(P+'battle_hold.png')
x2(battle(24,29,WX).crop((420,200,800,420)),3).save(P+'battle_hold_zoom.png')
fr,ms=[],[];CROP=(250,150,930,470)
def add(t,*a): fr.append(battle(*a).crop(CROP));ms.append(t)
SET=[60,45,60,70,90,90,60,100]
for i in range(8): add(SET[i],i,None,0,i,i)
for i in range(8): add(120,8+i,None,0,i,i)
for i in range(16): add(100,8+(i//2)%8,20+i%8,990-(990-WX)*(i+1)/16,i//2%8,i//2%8)
for i,t in enumerate([40,35,60,60,60,70,80]): add(t,16+i,[27,28,28,29,29,30,30][i],WX+[0,0,0,-3,3,2,0][i],i,i)
for r in range(3):
    for i in range(6): add(120,23+i,[0,8,9,28,29,30][i],WX+[0,1,2,1,-1,-1][i],i,i)
for i,t in enumerate([90,50,60,70,70,90,900]): add(t,29+i,[28,8,9,10,11,0,1][i],WX+[0,0,2,4,6,6,6][i],i,i)
gif('battle_trap.gif',fr,ms,(260,130,450,260))
# ── 지하
bg,L,A=op(R+'cellar_bg.png'),op(R+'cellar_light_sheet.png'),op(R+'oath_lamp_sheet.png');LX=[115,202,288,374,461]
FONT=next((f for f in ('assets/fonts/Galmuri11-Bold.ttf','C:/Windows/Fonts/malgun.ttf') if os.path.exists(f)))
def cellar(states,text=True):
    o=bg.copy()
    for i,(f,g) in enumerate(states):
        if g>0: l=L.crop((i*576,0,i*576+576,324));l.putalpha(l.getchannel('A').point(lambda v:int(v*min(g,1))));o.alpha_composite(l)
    for i,(f,g) in enumerate(states): o.alpha_composite(A.crop((f*72,0,f*72+72,136)),(LX[i]-36,36))
    o=x2(o)
    if text: ImageDraw.Draw(o).text((576,544),'영주 집 지하. 꺼져 있던 등 하나가 저절로 켜진다.',font=ImageFont.truetype(FONT,24),fill='#a79fb8',anchor='ma')
    return o
OFF=(0,0)
for n in (0,1,5): cellar([(8+(i*3)%8,1) if i<n else OFF for i in range(5)],n==1).save(P+f'cellar_{n}.png')
IG=[(120,.10),(110,.05),(100,.35),(90,.2),(110,.8),(170,1),(200,.95)]
fr,ms=[],[]
def seq(before):
    fr.append(cellar([(8,1)]*before+[OFF]*(5-before)));ms.append(500)
    for i,(t,g) in enumerate(IG): fr.append(cellar([(8+(i+j*3)%8,1) for j in range(before)]+[(1+i,g)]+[OFF]*(4-before)));ms.append(t)
    for r in range(16): fr.append(cellar([(8+(7+r+j*3)%8,1) for j in range(before)]+[(8+r%8,[1,1,1,.93,1,1,1,.95][r%8])]+[OFF]*(4-before)));ms.append(140)
half=lambda l:[f.resize((576,324),0) for f in l]
seq(0);gif('cellar_first_lamp.gif',fr,ms);fr,ms=[],[];seq(4);gif('cellar_fifth_lamp.gif',fr,ms)
