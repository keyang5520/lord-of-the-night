"""첫 저녁 식사 확인용 그림만 만듦 (최종 그림은 dinner_people.lua · dinner_room.lua). 저장소 맨 위에서: python art/source/story_art/src/dinner_preview.py"""
from PIL import Image,ImageDraw,ImageFont
R='art/source/story_art/';P=R+'preview/'
op=lambda n:Image.open(R+'dinner_'+n+'.png').convert('RGBA')
S={n:op(n+'_sheet') for n in 'mirabel tobin hans greta elsie bram sebas fire candle dusk'.split()}
room,table,dishes,beam,shade=[op(n) for n in ('room','table','dishes','sunbeam','shade')]
def cell(n,k,w,h): return S[n].crop((k*w,0,k*w+w,h))
SEAT={'mirabel':(66,3),'tobin':(196,0),'hans':(246,5),'greta':(352,2),'elsie':(398,1),'bram':(302,4)}
def alpha(i,a): i=i.copy();i.putalpha(i.getchannel('A').point(lambda v:int(v*a)));return i
def scene(f,dusk=0,bram=None):
    g=room.copy()
    def put(i,x,y): g.alpha_composite(i,(x,y))
    if dusk: put(cell('dusk',dusk,94,98),124,52)
    put(cell('fire',f%8,64,56),496,142)
    put(cell('sebas',(f//2+2)%8,64,96),22,123)
    put(table,0,0)
    for n,(x,o) in SEAT.items(): put(cell(n,bram if n=='bram' and bram is not None else (f//2+o)%8,80,64),x,136)
    if dusk<5: put(alpha(beam,1-dusk/5),0,0)
    put(dishes,0,0)
    if dusk: put(alpha(shade,dusk/5),0,0)
    if dusk: put(cell('fire',f%8,64,56),496,142)
    for i,(x,y) in enumerate(((160,187),(267,191),(358,185))): put(cell('candle',(f+i*3)%8,40,40),x-20,y-30)
    return g.convert('RGB').resize((1152,648),0)
def box(g,who,text):
    g=g.convert('RGBA');o=Image.new('RGBA',g.size);d=ImageDraw.Draw(o);x,y=161,499
    d.rectangle((x,y,x+829,y+104),(20,16,28,240),(120,116,140,255),2)
    f=ImageFont.truetype('C:/Windows/Fonts/malgun.ttf',19);d.text((x+22,y+12),who,(214,178,104),f);d.text((x+22,y+44),'「%s」'%text,(236,230,220),f)
    return Image.alpha_composite(g,o).convert('RGB')
def gif(name,fr,ms,key=None):   # 색표: key가 같은 장끼리 하나 (어두워지는 단계마다 따로 → 색이 밀려나지 않음)
    key=key or [0]*len(fr);pal={}
    for k in set(key):
        f=[i for i,q in zip(fr,key) if q==k];s=Image.new('RGB',(1152,648*2));s.paste(f[0],(0,0));s.paste(f[-1],(0,648));pal[k]=s.quantize(255,dither=0)
    q=[i.quantize(palette=pal[k],dither=0) for i,k in zip(fr,key)];q[0].save(P+name,save_all=True,append_images=q[1:],duration=ms,loop=0)
scene(0).save(P+'dinner_all.png')
box(scene(0),'토빈','지붕 있는 데서 먹는 밥이 얼마 만인지요!').save(P+'dinner_all_talk.png')
box(scene(4,0,13),'브람','…개가 셋 있었소. 이제 이름만 남았지.').save(P+'dinner_bram_bowls.png')
box(scene(2,5),'미라벨','앉아라. 다 먹고 가자.').save(P+'dinner_howl.png')
a=scene(4,0,13);z=[a.crop((590,260,770,400)),a.crop((236,96,452,300)),scene(0).crop((130,250,310,430))]
c=Image.new('RGB',(1620,560),(18,12,16));x=0
for i in z: i=i.resize((540,i.height*540//i.width),0);c.paste(i,(x,0));x+=540
c.save(P+'dinner_zoom.png')
gif('dinner_all.gif',[scene(f) for f in range(16)],110)
B=[None]*6+[8,8,9,9]+[10]*3+[11+k//3 for k in range(24)]
gif('dinner_bram_bowls.gif',[scene(f,0,b) for f,b in enumerate(B)],110)
D=[0]*8+[1,1,2,2,3,3,4,4]+[5]*20
gif('dinner_howl.gif',[scene(f,d) for f,d in enumerate(D)],110,D)
