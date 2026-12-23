# 전투 화면 시안: 배경 576x324 x4 + HUD 768x432 x3 = 2304x1296
import math, numpy as np
from PIL import Image, ImageDraw, ImageFont
from skills import SK, BR_OF, NAME, COST
from prep import FR, U
F='/mnt/project-files/handoff/night-map/fonts/'; IC='/mnt/project-files/handoff/night-map/png/'
F9=ImageFont.truetype(F+'Galmuri9.ttf',10); B11=ImageFont.truetype(F+'Galmuri11-Bold.ttf',12); F14=ImageFont.truetype(F+'Galmuri14.ttf',15); BIG=ImageFont.truetype(F+'Galmuri11-Bold.ttf',24)
rgb=lambda c:tuple(int(c[i:i+2],16) for i in(1,3,5))
INK='#ece6f5'; SUB='#b9aecb'; DIM='#8a7fa0'; GOLD='#ffd76b'; SV='#c9d3e6'; SVH='#e9eef8'; SVD='#5c6480'; PANEL='#1e1729'; PANEL2='#2a2140'; DARK='#0b0812'; RED='#ff6478'; REDD='#a8202f'; CY='#8fe0ff'
BC={'장막':('#2b2a66','#3d3c8c','#8f8af0'),'송곳니':('#54142a','#7c1f38','#ff6a78'),'유혹':('#4c1c54','#6c2a74','#ff9ade'),'군림':('#54380f','#7a5418','#ffd45a')}
BM=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
NI=np.asarray(Image.open('/tmp/b/o/bg_night.png').convert('RGB')).astype('f4'); LI=np.asarray(Image.open('/tmp/b/o/bg_lit.png').convert('RGB')).astype('f4')
yy,xx=np.mgrid[0:324,0:576]; BAY=BM[yy%4,xx%4]
k=.52; ST=lambda x,y:(54+x*k,16+y*k)
def stage(o):
    w=np.zeros((324,576),'f4')
    for x,y,r in o['lights']:
        cx,cy=ST(x,y); R=r*k; q=np.hypot(xx-cx,yy-cy)/R+(BAY-.5)*.07
        w=np.maximum(w,np.select([q<.45,q<.75,q<1],[1,.8,.55],0))
    night=NI*np.array([1.05,1.02,1.12])
    vg=np.clip(np.maximum(np.abs(xx-288)/288-.72,(np.abs(yy-150)/174-.80))*1.6,0,.6); vg=np.floor(vg*5+BAY)/5
    night=night*(1-vg[...,None]*.8)
    a=night*(1-w[...,None])+np.clip(LI*np.array([1.18,1.08,.92])+6,0,255)*w[...,None]
    if o.get('dawn'):   # 새벽빛: 오른쪽에서 덮어 옴
        ex=54+(900-o['dawn'])*k+np.sin(yy*.09)*3; t=np.clip((xx-ex)/80+.06,0,1)*(xx>ex); t=np.floor(t*4+BAY)/4*.62
        a=a*(1-t[...,None])+(np.clip(LI*np.array([1.15,1.0,1.0])+38,0,255))*t[...,None]
    if o.get('aim'): a=a*np.array([.72,.66,.92])+np.array([6,0,16])
    im=Image.fromarray(np.clip(a,0,255).astype('u1')); d=ImageDraw.Draw(im); d.fontmode='1'
    for x,y,r in o['lights']:   # 빛의 끝: 규칙 (안 / 밖)이 보이게 점선
        cx,cy=ST(x,y); R=r*k; n=int(R*2*math.pi/5)
        for i in range(n):
            if i%2: continue
            t=i/n*2*math.pi; px,py=int(cx+R*math.cos(t)),int(cy+R*math.sin(t))
            if any(math.hypot(px-ST(a_,b_)[0],py-ST(a_,b_)[1])<r2*k-1 for a_,b_,r2 in o['lights'] if (a_,b_)!=(x,y)): continue
            d.rectangle([px,py,px+1,py],fill='#ffcf7a')
    for x,y,kind in o['flames']:
        cx,cy=map(int,ST(x,y))
        if kind=='fire':
            for r_,c in((9,'#ff7a2c'),(6,'#ffb347'),(3,'#fff0b0')): d.polygon([(cx-r_,cy),(cx-r_*.6,cy-r_*1.1),(cx-1,cy-r_*2.1),(cx+r_*.5,cy-r_*1.2),(cx+r_,cy)],fill=c); d.ellipse([cx-r_,cy-r_*.6,cx+r_,cy+r_*.5],fill=c)
            for ex_,ey in((-9,-22),(5,-28),(11,-17),(-3,-36),(16,-32)): d.rectangle([cx+ex_,cy+ey,cx+ex_,cy+ey],fill='#ffb347')
        else: d.line([(cx,cy+6),(cx,cy-3)],fill='#6a4a30',width=2); d.ellipse([cx-2,cy-8,cx+3,cy-2],fill='#ff9a3c'); d.point((cx,cy-5),fill='#fff0b0'); d.point((cx,cy-6),fill='#fff0b0')
    return im
def ring(d,cx,cy,r,c,w=1,seg=None):
    for a0,a1 in(seg or [(0,360)]): d.arc([cx-r,cy-r,cx+r,cy+r],a0,a1,fill=c,width=w)
def units(im,o):
    d=ImageDraw.Draw(im); d.fontmode='1'
    for u in sorted(o['units'],key=lambda u:u['y']):
        cx,cy=map(int,ST(u['x'],u['y'])); a=u.get('ally'); lit=u.get('lit'); r=u.get('r',9)
        c,hi,ol=('#6f9fd8','#a9cdf5','#1c2c4c') if a else (('#e0905c','#ffc08a','#4a2010') if lit else ('#7c5a5c','#a07c78','#2a1820'))
        d.ellipse([cx-r,cy+r-4,cx+r,cy+r+3],fill=(8,8,16)); 
        if u.get('down'): d.ellipse([cx-r,cy+2,cx+r,cy+r],fill='#4a5068',outline='#22263a'); continue
        d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=c,outline=ol); d.chord([cx-r+2,cy-r+2,cx+r-2,cy+r-2],190,350,fill=hi); d.ellipse([cx-r+3,cy-r+4,cx+r-3,cy+r-2],fill=c)
        m=u.get('mark')
        if m=='dark': ring(d,cx,cy,r+4,'#ff5a6c',1)
        if m=='hover':
            ring(d,cx,cy,r+5,'#ff5a6c',2,[(20,70),(110,160),(200,250),(290,340)])
        if m=='aim': ring(d,cx,cy,r+4,'#ffd76b',1); ring(d,cx,cy,r+6,'#ffd76b',1,[(35,55),(125,145),(215,235),(305,325)])
        if m=='saw':
            d.polygon([(cx-6,cy-r-15),(cx,cy-r-19),(cx+6,cy-r-15),(cx,cy-r-11)],fill='#ffd76b',outline=DARK); d.rectangle([cx-1,cy-r-16,cx,cy-r-14],fill=DARK)
        w=12 if r<11 else 16; y=cy-r-6
        d.rectangle([cx-w-1,y-1,cx+w+1,y+3],fill=DARK); d.rectangle([cx-w,y,cx-w+int(2*w*u['hp']),y+2],fill='#7bd08a' if a else '#e0384c')
        d.line([cx-w,y,cx-w+int(2*w*u['hp']),y],fill='#b4f0b8' if a else '#ff8090')
    if o.get('eyes'):
        ex,ey=map(int,ST(*o['eyes']))
        for s in(-1,1):
            d.polygon([(ex+s*3,ey+2),(ex+s*12,ey-4),(ex+s*10,ey+2),(ex+s*5,ey+4)],fill='#ff3b52'); d.point((ex+s*7,ey+1),fill='#ffe0e0')
    return im
def hud(o):
    img=Image.new('RGBA',(768,432)); d=ImageDraw.Draw(img); d.fontmode='1'
    def text(x,y,t,f=F9,c=INK,an='la',out=True): d.text((x,y),t,font=f,fill=c,anchor=an,stroke_width=1 if out else 0,stroke_fill=DARK)
    def pbox(x,y,w,h,fill,line,cut=2):
        x1,y1=x+w-1,y+h-1; d.polygon([(x+cut,y),(x1-cut,y),(x1,y+cut),(x1,y1-cut),(x1-cut,y1),(x+cut,y1),(x,y1-cut),(x,y+cut)],fill=fill,outline=line)
    def panel(x,y,w,h,line=SV):
        d.rectangle([x+2,y+3,x+w,y+h+1],fill=(5,3,10,170)); pbox(x,y,w,h,PANEL,DARK,3); pbox(x+1,y+1,w-2,h-2,PANEL,line,2)
        d.rectangle([x+3,y+3,x+w-4,y+3+max(2,h//3)],fill=PANEL2); d.line([x+3,y+h-3,x+w-4,y+h-3],fill='#120d1c')
        for cx,cy in((x+1,y+1),(x+w-2,y+1),(x+1,y+h-2),(x+w-2,y+h-2)): d.rectangle([cx-1,cy-1,cx+1,cy+1],fill=SVH,outline=None); d.point((cx,cy),fill='#a8202f')
    def bar(x,y,w,h,v,c,hi,bg='#120d1c',line=SVD):
        d.rectangle([x-1,y-1,x+w,y+h],fill=bg,outline=line); n=int((w)*v)
        if n>0: d.rectangle([x,y,x+n-1,y+h-1],fill=c); d.line([x,y,x+n-1,y],fill=hi)
    def key(x,y,t,on=True):
        bb=d.textbbox((0,0),t,font=F9); tw=bb[2]-bb[0]; w=tw+6; d.rectangle([x,y,x+w-1,y+12],fill=DARK); d.rectangle([x+1,y+1,x+w-2,y+11],fill='#e9eef8' if on else '#6a6478'); d.line([x+1,y+11,x+w-2,y+11],fill='#8a94ae' if on else '#3a3648'); d.text((x+3-bb[0],y+2-bb[1]),t,font=F9,fill='#1e1729'); return w
    def put(im,x,y,al=1,gray=False):
        if gray: g=im.convert('L').convert('RGBA'); g.putalpha(im.split()[3]); im=Image.blend(im,g,.85)
        if al<1: b=Image.new('RGBA',im.size,rgb(PANEL)+(255,)); b.putalpha(im.split()[3]); im=Image.blend(im,b,1-al); 
        img.paste(im,(int(x),int(y)),im)
    def glow(x0,y0,x1,y1,c,n=5):
        for i in range(n,0,-1):
            for yy_ in range(y0-i,y1+i+1):
                for xx_ in range(x0-i,x1+i+1):
                    if (xx_ in(x0-i,x1+i) or yy_ in(y0-i,y1+i)) and 0<=xx_<768 and 0<=yy_<432 and BM[yy_%4,xx_%4]<(1-i/(n+1))*.9: img.putpixel((xx_,yy_),rgb(c)+(255,))
    gl=lambda n:Image.open(IC+f'glyph_{n}.png').convert('RGBA')
    # ── 위 왼쪽: 어디 · 누구
    panel(8,6,150,34); m=Image.open(IC+'medal_battle.png').convert('RGBA'); put(m,13,10)
    text(43,10,o['place'],B11,INK); text(43,25,o['foe'],F9,SUB)
    # ── 위 가운데: 새벽까지
    s=o['left']; v=s/173; hot=s<20
    panel(268,5,232,30,'#ffb060' if hot else SV); put(gl('moon'),274,12); put(gl('sunrise'),478,12)
    x0,w=294,180; n=30
    for i in range(n):
        on=i/n>=1-v; bx=x0+i*6
        d.rectangle([bx,23,bx+4,28],fill=('#ff9a3c' if hot else '#8f7be0') if on else '#120d1c'); 
        if on: d.line([bx,23,bx+4,23],fill='#ffd8a0' if hot else '#c4b4ff')
    hx=int(x0+(1-v)*w); d.polygon([(hx-3,18),(hx+3,18),(hx,22)],fill=GOLD,outline=DARK)
    text(296,9,'새벽까지',F9,SUB); text(472,8,f'{s}초',B11,'#ffb060' if hot else INK,'ra')
    # ── 위 오른쪽: 목격자 + 조작 버튼
    es=o.get('esc',0); panel(582,6,178,20,'#ff6478' if es else SV)
    d.polygon([(589,16),(596,11),(603,16),(596,21)],fill=GOLD if es else '#b9aecb',outline=DARK); d.rectangle([595,14,597,17],fill=DARK)
    text(609,11,f'달아난 목격자 {es}',F9,RED if es else INK); text(754,11,f'의심 +{es*5}' if es else '의심 그대로',F9,RED if es else DIM,'ra')
    bx=760
    for t,kk,on in reversed([('자동','A',o.get('auto')),(('들어가라','F2',False)),('제압','',o.get('sub')),('','Space',False)]):
        if t=='': w=int(d.textlength('Space',font=F9))+25
        else: w=int(d.textlength(t,font=F9))+(int(d.textlength(kk,font=F9))+13 if kk else 0)+9
        bx-=w; pbox(bx,29,w-2,16,'#3b2f5c' if on else '#241c30',SVH if on else SVD,2)
        if t: text(bx+4,32,t,F9,INK if on else SUB,out=False)
        else: d.rectangle([bx+5,33,bx+6,40],fill=INK); d.rectangle([bx+9,33,bx+10,40],fill=INK); key(bx+14,31,'Space'); 
        if kk and t: key(bx+w-4-int(d.textlength(kk,font=F9))-6,31,kk)
    # ── 아래 왼쪽: 영주
    X,Y=6,364; full=o['thirst']>=1; lc='#ff6478' if o.get('exposed') else SV
    if full: glow(X+2,Y+2,X+56,Y+58,'#ff3b52',6)
    panel(X,Y,196,62,lc)
    pbox(X+4,Y-8,54,66,'#3a1020' if not full else '#7c1f38',lc,2)
    L=Image.open(U+f"assets/portraits/mirabel_{o['face']}.png").convert('RGBA').resize((56,60),Image.NEAREST).crop((3,0,53,60))
    if min(L.getpixel((0,0))[:3])<20 and L.getpixel((0,0))[3]>200: ImageDraw.floodfill(L,(0,0),(0,0,0,0))
    img.alpha_composite(L,(X+6,Y-5)); d.line([X+6,Y+56,X+55,Y+56],fill=lc)
    tx=X+64; text(tx,Y+5,'미라벨',F9,INK); text(X+189,Y+5,f"{o['hp']} / 186",F9,RED if o['hp']<70 else SUB,'ra')
    bar(tx+1,Y+18,124,6,o['hp']/186,'#d0344a','#ff8c98')
    b=o['blood']; nx=o.get('cost',0)
    for i in range(10):   # 지닌 피 = 방울 10
        x=tx+2+i*10.2; x=int(x); y=Y+29; c,hi=(('#ff4d5e','#ffc0c4') if i<b-nx else (('#ffd76b','#fff2c0') if i<b else ('#2c2338',None)))
        d.polygon([(x+3,y),(x+6,y+5),(x,y+5)],fill=c); d.ellipse([x,y+3,x+6,y+9],fill=c,outline=None if hi else '#4a3e5c')
        if hi: d.point((x+2,y+5),fill=hi); d.point((x+2,y+6),fill=hi)
    text(X+189,Y+28,str(b),B11,'#ff98a0','ra')
    if full:
        pbox(tx-1,Y+43,128,14,'#a8202f','#ffd76b',2); text(tx+54,Y+45,'본모습 드러내기',F9,'#fff2cc','ma'); key(tx+113,Y+45,'6')
    else:
        text(tx,Y+45,'갈증',F9,DIM); bar(tx+24,Y+48,74,4,o['thirst'],'#8c3ad0','#c88cff'); text(X+189,Y+45,f"{int(o['thirst']*100)}%",F9,SUB,'ra')
    # ── 아래 가운데: 아이템 · 스킬 1 2 (낚아채기) 3 4
    for i,(nm,q) in enumerate(o['items']):
        x,y=211,367+i*30; pbox(x,y,28,27,'#241c30',SVD,2); it=Image.open(U+f'assets/pixel/icons/{nm}.png').convert('RGBA'); put(it,x+14-it.width//2,y+13-it.height//2)
        text(x+26,y+16,str(q),F9,INK,'ra'); 
        if i==0: key(x-3,y-3,'Q')
    def slot(x,y,sk,i,st,val=None):
        face,hi,ed=BC[BR_OF[sk]]; aim=st=='aim'; off=st in('cd','low'); y-=5 if aim else 0
        if aim: glow(x,y,x+50,y+58,'#ffd76b',6)
        d.rectangle([x+2,y+3,x+52,y+61],fill=(5,3,10,170)); pbox(x,y,51,60,PANEL,DARK,3)
        pbox(x+1,y+1,49,58,face if not off else '#221c2e',GOLD if aim else (SV if not off else '#4a4458'),2)
        if not off: d.rectangle([x+3,y+3,x+47,y+18],fill=hi)
        d.rectangle([x+3,y+44,x+47,y+56],fill='#120d1c'); d.line([x+3,y+43,x+47,y+43],fill=ed if not off else '#3a3448')
        put(SK[sk],x+11,y+13,1 if not off else .5,off)
        if st=='cd':
            r=val[0]/val[1]; h_=int(40*r)
            for yy_ in range(y+43-h_,y+43):
                for xx_ in range(x+3,x+48):
                    p=img.getpixel((xx_,yy_)); img.putpixel((xx_,yy_),(p[0]//3,p[1]//3,p[2]//3+8,255))
            d.line([x+3,y+43-h_,x+47,y+43-h_],fill=SV); text(x+25,y+15,str(val[0]),BIG,INK,'ma')
        c=COST[sk]
        for j in range(c):   # 드는 피
            lack=st=='low' and j>=o['blood']; qx=x+45-j*6; qy=y+4; cc='#6a6078' if st=='cd' else ('#1a1424' if lack else '#ff4d5e')
            d.polygon([(qx,qy),(qx+2,qy+3),(qx-2,qy+3)],fill=cc); d.ellipse([qx-2,qy+2,qx+2,qy+6],fill=cc,outline='#ff6478' if lack else None)
        if c==0: text(x+47,y+3,'0',F9,SUB,'ra')
        nm={'tether':'올가미','snuff':'삼키기','dread':'돌아보지'}.get(sk,NAME[sk]); text(x+25,y+45,nm,F9,INK if not off else DIM,'ma',False)
        if st=='low': text(x+25,y+30,'피 부족',F9,RED,'ma')
        key(x-1,y-4,str(i),not off)
    cx,cy,R=384,394,31
    XS=[247,299,418,470]
    for i,(sk,st,val) in enumerate(o['skills']):
        if sk: slot(XS[i],366,sk,i+1,st,val)
    if o.get('nomedal'): return img
    # 낚아채기 메달
    cd=o.get('snatch_cd'); ch=o.get('charge',0)
    if not cd: 
        for r in range(R+7,R,-1):
            for a in range(0,720):
                px,py=int(cx+r*math.cos(a*math.pi/360)),int(cy+r*math.sin(a*math.pi/360))
                if 0<=py<432 and BM[py%4,px%4]<(1-(r-R)/8)*.8: img.putpixel((px,py),rgb('#ffb040' if ch else '#ff3b52')+(255,))
    C=lambda r,f,l=None:d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=f,outline=l)
    C(R,DARK); C(R-1,SVD); d.arc([cx-R+1,cy-R+1,cx+R-1,cy+R-1],180,340,fill=SVH,width=2); C(R-3,DARK); C(R-4,'#2c2338')
    d.pieslice([cx-R+4,cy-R+4,cx+R-4,cy+R-4],-90,-90+360*(1-(cd or 0)/3),fill='#c22a3a' if cd else '#ff4d5e')
    if ch: d.pieslice([cx-R+4,cy-R+4,cx+R-4,cy+R-4],-90,-90+360*ch,fill=GOLD)
    C(R-9,DARK); C(R-10,'#54142a' if not cd else '#221c2e'); d.chord([cx-R+11,cy-R+11,cx+R-11,cy+R-11],190,350,fill='#7c1f38' if not cd else '#2e263c')
    if cd: put(SK['hand'],cx-14,cy-17,.35,True); text(cx,cy-13,f'{cd}',BIG,INK,'ma')
    else:
        put(SK['hand'],cx-14,cy-20 if ch else cy-17)
        if ch: text(cx,cy+5,f'×{1+ch:.1f}',B11,GOLD,'ma')
    pbox(cx-23,cy+R-8,46,13,'#120d1c',GOLD if ch else (SV if not cd else SVD),2); text(cx,cy+R-6,'낚아채기',F9,INK if not cd else DIM,'ma',False)
    # ── 아래 오른쪽: 동료 카드
    CLS={'브람':('#2c4a34','#3e6846'),'브란':('#2a3f6c','#3c5890'),'세라':('#1e4c50','#2c6a6c'),'엘린':('#40385e','#5c5284'),'카스':('#3c2650','#58386e')}
    n=len(o['allies'])
    for i,(nm,hp,tal,tv,st) in enumerate(o['allies']):
        x=762-(n-i)*59; y=358; low=0<hp<.3; dn=hp<=0; ln='#ff6478' if low else ('#4a4458' if dn else SV)
        if low: glow(x,y,x+57,y+69,'#ff3b52',5)
        d.rectangle([x+2,y+3,x+59,y+72],fill=(5,3,10,170)); pbox(x,y,58,70,PANEL,DARK,3); f0,f1=CLS[nm] if not dn else('#1c1826','#262032')
        pbox(x+1,y+1,56,68,f0,ln,2); d.rectangle([x+3,y+3,x+54,y+22],fill=f1)
        if low: d.rectangle([x+3,y+3,x+54,y+40],fill='#5c1426')
        pr=FR[nm]; put(pr.crop((1,0,53,48)),x+3,y-7,.5 if dn else 1,dn)
        d.rectangle([x+3,y+41,x+54,y+66],fill='#120d1c'); d.line([x+2,y+41,x+55,y+41],fill=ln)
        text(x+6,y+37,nm,F9,INK if not dn else DIM)
        for j in range(st): 
            sx,sy=x+50-j*7,y+41; d.polygon([(sx,sy-4),(sx+1,sy-1),(sx+4,sy),(sx+1,sy+1),(sx,sy+4),(sx-1,sy+1),(sx-4,sy),(sx-1,sy-1)],fill=GOLD if not dn else '#6a6078',outline=None)
        if dn: text(x+29,y+53,'부상',F9,RED,'ma'); continue
        bar(x+5,y+49,48,4,hp,'#5fbf6c' if not low else '#e0384c','#b4f0b8' if not low else '#ff9098')
        rd=tv>=1; d.rectangle([x+3,y+56,x+54,y+66],fill='#1c4458' if rd else '#1a1424')
        if not rd: d.rectangle([x+3,y+56,x+3+int(51*tv),y+66],fill='#2c3a54')
        d.text((x+29,y+57),tal,font=F9,fill=CY if rd else DIM,anchor='ma')
    # ── 무대 위 글
    H=lambda x,y:tuple(v*4/3 for v in ST(x,y))
    for u in o['units']:
        if u.get('down'): continue
        x,y=H(u['x'],u['y']); text(x,y+(u.get('r',9)*4/3)+5,u['n'],F9,'#cfe2f8' if u.get('ally') else ('#ffdcc0' if u.get('lit') else '#c0a8b0'),'ma')
    for x,y,t,c,f in o.get('pops',[]): X_,Y_=H(x,y); text(X_,Y_,t,{'s':F9,'m':B11,'l':BIG}[f],c,'mm')
    if o.get('tip'):
        x,y,a,b_,c=o['tip']; X_,Y_=map(int,H(x,y)); w=max(int(d.textlength(a,font=B11)),int(d.textlength(b_,font=F9)))+16
        panel(X_-w//2,Y_-36,w,32,c); text(X_,Y_-32,a,B11,c,'ma'); text(X_,Y_-17,b_,F9,INK,'ma'); d.polygon([(X_-4,Y_-4),(X_+4,Y_-4),(X_,Y_+1)],fill=c,outline=DARK)
    if o.get('banner'):
        a,b_=o['banner']; w=int(max(d.textlength(a,font=B11),d.textlength(b_,font=F9)))+40; panel(384-w//2,46,w,34,GOLD); text(384,50,a,B11,GOLD,'ma'); text(384,65,b_,F9,INK,'ma')
    if o.get('hurt'):
        a=np.asarray(img).copy(); Y_,X_=np.mgrid[0:432,0:768]; q=np.maximum(np.abs(X_-384)/384,np.abs(Y_-216)/216); m=(BM[Y_%4,X_%4]<(q-.86)*5)&(a[...,3]==0); a[m]=(200,20,40,190); img=Image.fromarray(a)
    return img
def compose(o,name):
    im=units(stage(o),o).resize((2304,1296),0).convert('RGBA'); im.alpha_composite(hud(o).resize((2304,1296),0)); im.convert('RGB').save('/tmp/b/o/'+name); return im
U_=lambda n,x,y,hp,**kw:dict(n=n,x=x,y=y,hp=hp,**kw)
A=[('브람',.86,'덫 놓기',1,1),('브란',.62,'끌어내기',.45,2),('세라',1,'횃불 쏘기',1,1),('엘린',.74,'응급 처치',.7,1)]
IT=[('potion_small',2),('smoke_bomb',1)]
S1=dict(place='동쪽 야영지',foe='도적 무리 · 남은 적 5',left=104,face='smug',hp=186,blood=4,thirst=.46,items=IT,allies=A,charge=.6,
 lights=[(640,250,150),(812,150,95),(430,396,75)],flames=[(640,250,'fire'),(812,176,'t'),(430,396,'t')],eyes=(468,176),
 skills=[('veil','on',None),('whisper','on',None),('bless','cd',(5,9)),('frenzy','low',None)],
 units=[U_('브람',250,165,.86,ally=1),U_('엘린',130,290,.74,ally=1),U_('세라',215,385,1,ally=1),U_('브란',408,250,.62,ally=1),
 U_('칼잡이',466,232,.45,mark='hover'),U_('횃불잡이',560,320,1,lit=1),U_('도적 궁수',735,235,.8,lit=1),U_('두목',690,345,.9,lit=1,r=12),U_('추적자',805,150,1,lit=1)],
 tip=(466,176,'어둠 속 · 피해 58','참은 만큼 세졌어요 ×1.6','#ff8a98'))
S1['eyes']=(330,232)
S2=dict(S1,aim=1,charge=0,left=71,blood=6,cost=3,thirst=.72,eyes=None,tip=None,snatch_cd=1.4,
 skills=[('veil','on',None),('whisper','aim',None),('bless','on',None),('frenzy','on',None)],
 allies=[('브람',.55,'덫 놓기',.3,1),('브란',.18,'끌어내기',1,2),('세라',.8,'횃불 쏘기',.6,1),('엘린',0,'응급 처치',0,1)],
 units=[U_('브람',300,150,.55,ally=1),U_('엘린',150,300,0,ally=1,down=1),U_('세라',235,390,.8,ally=1),U_('브란',420,265,.18,ally=1),
 U_('칼잡이',505,225,.9,lit=1,mark='aim'),U_('횃불잡이',560,330,1,lit=1,mark='aim'),U_('도적 궁수',735,235,.8,lit=1,mark='aim'),U_('두목',690,345,.7,lit=1,r=12)],
 lights=[(640,250,150),(430,396,75)],flames=[(640,250,'fire'),(430,396,'t')],banner=('속삭임 · 꾀어낼 적을 클릭','시간이 30%로 흘러요 · Esc 취소'),pops=[(420,215,'-24','#ffb3a8','m')])
S2['foe']='도적 무리 · 남은 적 4'
S3=dict(S1,left=14,dawn=560,face='angry',hp=62,blood=8,thirst=1,charge=0,exposed=1,hurt=1,esc=1,snatch_cd=2.7,tip=None,eyes=(600,300),
 lights=[(640,250,150)],flames=[(640,250,'fire')],foe='도적 무리 · 남은 적 3',
 skills=[('veil','cd',(3,8)),('whisper','on',None),('bless','on',None),('frenzy','on',None)],
 allies=[('브람',.7,'덫 놓기',.8,1),('브란',.4,'끌어내기',.2,2),('세라',.66,'횃불 쏘기',1,1),('엘린',.5,'응급 처치',.5,1)],
 units=[U_('브람',470,150,.7,ally=1),U_('엘린',330,330,.5,ally=1),U_('세라',390,400,.66,ally=1),U_('브란',540,205,.4,ally=1),
 U_('횃불잡이',655,300,.3,lit=1),U_('도적 궁수',735,225,.8,lit=1,mark='saw'),U_('두목',700,350,.5,lit=1,r=12,mark='saw')],
 pops=[(598,238,'드러났다!','#ff6478','m'),(584,262,'-38','#ff98a0','m'),(735,165,'봤다!',GOLD,'m'),(706,282,'봤다!',GOLD,'m')])
if __name__=='__main__':
    for i,s in enumerate((S1,S2,S3)): compose(s,f'{i+1}.png')
