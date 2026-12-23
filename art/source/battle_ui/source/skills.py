# 스킬 아이콘 15개: 도형을 크게 그려 28x28 도트로 줄임 (직접 그림, 외부 그림 없음)
from PIL import Image, ImageDraw
import math
N=28; K=12
def h(c): return tuple(int(c[i:i+2],16) for i in(1,3,5))+(255,)
class C:
    def __init__(s): s.im=Image.new('RGBA',(N*K,N*K)); s.d=ImageDraw.Draw(s.im)
    def p(s,pts,c): s.d.polygon([(x*K,y*K) for x,y in pts],fill=h(c))
    def e(s,x,y,r,c,ry=None): ry=ry or r; s.d.ellipse([(x-r)*K,(y-ry)*K,(x+r)*K,(y+ry)*K],fill=h(c) if c else (0,0,0,0))
    def l(s,pts,c,w): 
        s.d.line([(x*K,y*K) for x,y in pts],fill=h(c),width=int(w*K),joint='curve')
        for x,y in pts: s.e(x,y,w/2,c)
    def a(s,x,y,r,a0,a1,c,w): s.l([(x+r*math.cos(math.radians(a0+(a1-a0)*i/24)),y+r*math.sin(math.radians(a0+(a1-a0)*i/24))) for i in range(25)],c,w)
    def out(s,ol='#120c1c'):
        o=s.im.crop((0,0,N*K,N*K)).resize((N,N),Image.NEAREST); q=o.copy()
        for y in range(N):
            for x in range(N):
                if o.getpixel((x,y))[3]==0 and any(0<=x+a<N and 0<=y+b<N and o.getpixel((x+a,y+b))[3] for a,b in((1,0),(-1,0),(0,1),(0,-1))): q.putpixel((x,y),h(ol))
        return q
W='#fff7e0'; S='#c9bfd8'; R='#ff4d5e'; RD='#a8202f'; G='#ffd45a'; GD='#c4862a'; P='#c59bff'; PD='#6f45b8'; V='#8f8af0'; VD='#4a46a8'; M='#ff8ad0'; MD='#b0408c'; O='#ff9a3c'; BR='#8a5a34'
def bat(c,x,y,s,a,b):
    c.p([(x-7*s,y-3*s),(x-4*s,y-1.6*s),(x-1.6*s,y-1*s),(x-1.6*s,y-3.4*s),(x-.5*s,y-2*s),(x+.5*s,y-2*s),(x+1.6*s,y-3.4*s),(x+1.6*s,y-1*s),(x+4*s,y-1.6*s),(x+7*s,y-3*s),(x+6.2*s,y+2.6*s),(x+4.4*s,y+1.2*s),(x+3*s,y+3*s),(x+1.5*s,y+1.8*s),(x,y+4*s),(x-1.5*s,y+1.8*s),(x-3*s,y+3*s),(x-4.4*s,y+1.2*s),(x-6.2*s,y+2.6*s)],a)
    c.p([(x-6.4*s,y-2.3*s),(x-3.6*s,y-.9*s),(x-4.4*s,y+.2*s)],b); c.p([(x+6.4*s,y-2.3*s),(x+3.6*s,y-.9*s),(x+4.4*s,y+.2*s)],b)
def drop(c,x,y,s,a=R,b=RD):
    c.p([(x,y-5*s),(x+2.9*s,y+.2*s),(x-2.9*s,y+.2*s)],a); c.e(x,y+1.4*s,3.2*s,a); c.a(x,y+1.4*s,2.4*s,10,110,b,.9*s); c.e(x-1.2*s,y+.6*s,.8*s,W)
def flame(c,x,y,s,a=O,b=G,w=W):
    c.p([(x,y-7*s),(x+2.4*s,y-3*s),(x+4*s,y-4*s),(x+4.6*s,y+1*s),(x-4.6*s,y+1*s),(x-3.6*s,y-3.4*s),(x-1.6*s,y-2.4*s)],a); c.e(x,y+1*s,4.6*s,a)
    c.p([(x,y-3*s),(x+2.6*s,y+1.6*s),(x-2.6*s,y+1.6*s)],b); c.e(x,y+2*s,2.7*s,b); c.e(x,y+2.8*s,1.4*s,w)
def person(c,x,y,s,a,b): c.e(x,y-3*s,2.3*s,a); c.p([(x-3.4*s,y+5*s),(x-3*s,y+.6*s),(x-1.4*s,y-.4*s),(x+1.4*s,y-.4*s),(x+3*s,y+.6*s),(x+3.4*s,y+5*s)],a); c.p([(x+.8*s,y+5*s),(x+1*s,y),(x+3*s,y+.6*s),(x+3.4*s,y+5*s)],b)
def eye(c,x,y,s,a=R): c.p([(x-6*s,y),(x-2.5*s,y-3*s),(x+2.5*s,y-3*s),(x+6*s,y),(x+2.5*s,y+3*s),(x-2.5*s,y+3*s)],W); c.e(x,y,2.5*s,a); c.e(x,y,1*s,'#120c1c',2.2*s)
def hand(c,x,y,a,b):
    for dx,dy in((-4.5,-5),(-1.5,-7.5),(1.6,-7),(4.4,-4.6)): c.l([(x+dx*.6,y),(x+dx,y+dy)],a,2.1)
    c.l([(x+3,y+3),(x+6.6,y)],a,2.1); c.e(x,y+2,4.2,a); c.a(x,y+2,3.2,20,120,b,1.4)
def make():
    I={}
    c=C(); bat(c,14,10,1.75,V,'#c4c0ff'); c.e(12.6,9.6,.7,R); c.e(15.5,9.6,.7,R); bat(c,7.4,21.4,.95,VD,V); bat(c,20.8,22,.9,VD,V); I['veil']=c.out()
    c=C(); c.l([(12,15),(5,25)],BR,2.6); flame(c,14,10,1.1); c.a(14.5,14,10.5,-60,60,V,2.2); c.a(14.5,14,10.5,120,230,V,2.2); c.p([(20,22),(24.5,17),(25,24)],V); I['snuff']=c.out()
    c=C()
    for y,x0,x1,k in((7,8,21,S),(12,4,17,V),(12,20,24,V),(17,7,24,S),(22,4,11,V),(22,14,21,V)): c.l([(x0+(x1-x0)*i/20,y+1.3*math.sin((x0+(x1-x0)*i/20)*.75)) for i in range(21)],k,2.4)
    I['mist']=c.out()
    c=C(); c.e(14,14,10.5,G); c.e(14,14,8.8,W); c.e(17,12.4,9.6,'#2c2860'); c.e(18,11,1,V); c.e(21,15,.9,V); c.e(15,17,.9,V); I['eclipse']=c.out()
    c=C(); c.p([(2.5,24),(17,8),(25.5,2.5),(20,11),(5,25.6)],R); c.p([(4,24.6),(18,10),(25,3),(19,11.4)],W); c.l([(5,9),(10,5)],RD,1.4); c.l([(17,24),(22.5,19)],RD,1.4); I['stroke']=c.out()
    c=C(); c.a(14,14,9.5,0,360,R,2); c.l([(14,2.5),(14,7)],R,2);c.l([(14,21),(14,25.5)],R,2);c.l([(2.5,14),(7,14)],R,2);c.l([(21,14),(25.5,14)],R,2); drop(c,14,14.6,1.05); I['mark']=c.out()
    c=C(); c.p([(3,6),(25,6),(23,10),(14,11.4),(5,10)],RD); c.p([(6,9),(11.6,10.6),(9.2,20.5)],W); c.p([(22,9),(16.4,10.6),(18.8,20.5)],W); c.p([(9.3,10.4),(11.6,10.6),(9.2,20.5)],S); c.p([(19.6,10.2),(22,9),(18.8,20.5)],S); drop(c,14,21.6,.8); c.l([(3.6,6),(24.4,6)],R,1.6); I['fang']=c.out()
    c=C()
    for x,y,s in((22,5,.62),(15.5,10,.8),(8,17.5,1.1)): drop(c,x,y,s)
    c.l([(16,24),(23,17)],RD,1.8); c.l([(21,25),(25,21)],RD,1.8); I['trail']=c.out()
    c=C(); c.p([(3,4),(21,4),(21,15),(13,15),(8,21),(8.6,15),(3,15)],M); c.p([(5,6),(19,6),(19,7.6),(5,7.6)],'#ffd0ee')
    for x in(7,12,17): c.e(x,10.6,1.3,'#4a1440')
    c.a(20,20,3.4,-50,70,P,1.6); c.a(20,20,6.6,-45,60,P,1.6); I['whisper']=c.out()
    c=C(); c.a(16,10,6.8,0,360,P,2.4); c.a(16,10,6.8,190,300,'#ecdcff',1.4); c.l([(11,15.4),(8,19),(9.5,22.4),(4,25)],P,2.4); person(c,16,10.4,.95,M,MD); I['tether']=c.out()
    c=C(); c.l([(5,4.5),(23,4.5)],BR,2.6); c.l([(14,2),(14,7)],BR,2.4)
    for x0,x1,y in((6,9.6,15.5),(22,18.4,15.5),(14,14,9)): c.l([(x0,5),(x1,y)],S,1.0)
    person(c,14,15.8,1.25,M,MD); c.l([(10.6,17),(8.4,14)],M,1.9); c.l([(17.4,17),(19.6,14)],M,1.9); I['puppet']=c.out()
    c=C(); c.p([(14,2.5),(24,6),(23,16),(14,25.5),(5,16),(4,6)],G); c.p([(14,5),(21.8,7.6),(21,15.2),(14,22.4),(7,15.2),(6.2,7.6)],RD); c.p([(14,5),(21.8,7.6),(21,15.2),(14,22.4)],'#d8364a'); drop(c,14,14.4,1.25,W,S); I['bless']=c.out()
    c=C(); c.p([(5,5),(23,5),(21.6,11),(17.4,15),(10.6,15),(6.4,11)],G); c.p([(17,5),(23,5),(21.6,11),(17.4,15),(15,15)],GD); c.p([(6.8,6.6),(21.2,6.6),(20.4,9.6),(7.6,9.6)],R); c.l([(14,15),(14,21)],G,2.6); c.p([(8,24.5),(20,24.5),(17,20.6),(11,20.6)],G); drop(c,14,2.8,.55) ; I['oath']=c.out()
    c=C(); eye(c,14,10.5,1.75); c.l([(5,3.6),(12,5.6)],G,2); c.l([(23,3.6),(16,5.6)],G,2)
    for x in(8,14,20): c.l([(x,18.5),(x,24)],G if x==14 else GD,2)
    I['dread']=c.out()
    c=C(); c.e(14,13,10.4,R); c.a(14,13,9,20,130,RD,2.4); c.e(10,8.6,2,'#ff98a0'); c.e(18,15,1.5,RD); c.e(12,16.4,1.1,RD); bat(c,14,19,1.75,'#3a2a5e',PD); I['frenzy']=c.out()
    c=C(); hand(c,14,14.5,W,S)
    for dx,dy in((-4.5,-5),(-1.5,-7.5),(1.6,-7),(4.4,-4.6)): c.p([(14+dx-1,14.5+dy),(14+dx+1,14.5+dy),(14+dx*1.25,14.5+dy-3.6)],R)
    I['hand']=c.out()
    # 태도 · 조작 작은 그림은 ui에서
    return I
BR_OF=dict(veil='장막',snuff='장막',mist='장막',eclipse='장막',stroke='송곳니',mark='송곳니',fang='송곳니',trail='송곳니',whisper='유혹',tether='유혹',puppet='유혹',bless='군림',oath='군림',dread='군림',frenzy='군림')
NAME=dict(veil='박쥐 장막',snuff='불씨 삼키기',mist='밤안개',eclipse='달 가리기',stroke='한 획',mark='피의 표식',fang='남김없이',trail='붉은 자국',whisper='속삭임',tether='그림자 올가미',puppet='꼭두각시',bless='피의 가호',oath='서약의 잔',dread='돌아보지 마',frenzy='붉은 밤')
COST=dict(veil=2,snuff=0,mist=3,eclipse=4,stroke=2,mark=1,fang=1,trail=2,whisper=3,tether=2,puppet=4,bless=3,oath=0,dread=2,frenzy=5)
SK=make()
if __name__=='__main__':
    im=Image.new('RGB',(8*34,68),'#2a2140')
    for i,(k,v) in enumerate(SK.items()): im.paste(v,(3+i%8*34,3+i//8*34),v)
    im.resize((im.width*5,im.height*5),0).save('/tmp/b/o/sk.png')
