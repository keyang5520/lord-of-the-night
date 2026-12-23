from ui import *
import ui
o=dict(S1); im=Image.new('RGBA',(768,432),(18,13,28,255)); d=ImageDraw.Draw(im); d.fontmode='1'
def T(x,y,t,f=F9,c=INK,an='la'): d.text((x,y),t,font=f,fill=c,anchor=an)
ord_={'장막':['veil','snuff','mist','eclipse'],'송곳니':['stroke','mark','fang','trail'],'유혹':['whisper','tether','puppet'],'군림':['bless','oath','dread','frenzy']}
sub={'장막':'불을 끄고 어둠을 만든다','송곳니':'직접 벤다','유혹':'적을 꾀어낸다','군림':'동료를 부린다'}
XS=[247,299,418,470]
def grab(h,box,x,y): c=h.crop(box); im.alpha_composite(c,(x,y))
T(16,10,'스킬 15개 · 갈래마다 바탕색이 달라요',B11,GOLD)
for g,(b,l) in enumerate(ord_.items()):
    gx=16+(g%2)*250; gy=30+(g//2)*92
    d.rectangle([gx,gy+2,gx+4,gy+10],fill=BC[b][2]); T(gx+9,gy+1,b,B11,BC[b][2]); T(gx+14+int(d.textlength(b,font=B11)),gy+2,sub[b],F9,SUB)
    for j,k_ in enumerate(l):
        h=hud(dict(o,items=[],nomedal=1,skills=[(None,0,0)]*j+[(k_,'on',None)],blood=10)); grab(h,(XS[j]-1,362,XS[j]+53,430),gx+j*57,gy+16)
T(530,10,'스킬 칸 상태',B11,GOLD)
SS=[('veil','on',None),('whisper','aim',None),('bless','cd',(5,9)),('bless','low',None)]
for j,t in enumerate(('쓸 수 있음','조준 중','재사용 대기','피 부족')):
    h=hud(dict(o,blood=2,items=[],nomedal=1,skills=[(None,0,0)]*j+[SS[j]])); a=7 if j==1 else 1; grab(h,(XS[j]-a,354 if j==1 else 362,XS[j]+(58 if j==1 else 53),430),530+j*58-(a-1),38 if j==1 else 46); T(556+j*58,116,t,F9,SUB,'ma')
T(530,138,'낚아채기 (적을 클릭)',B11,GOLD)
for j,(t,kw) in enumerate((('대기 3초',dict(snatch_cd=1.4,charge=0)),('바로 쓸 수 있음',dict(charge=0)),('참아서 세짐',dict(charge=.6)))):
    h=hud(dict(o,skills=[],**kw)); grab(h,(345,354,424,432),526+j*76,154); T(566+j*76,235,t,F9,SUB,'ma')
T(16,220,'동료 칸 상태',B11,GOLD)
for j,(t,al) in enumerate((('평소',('브람',.86,'덫 놓기',.5,1)),('재주 준비됨',('세라',1,'횃불 쏘기',1,2)),('위험 (30% 아래)',('브란',.18,'끌어내기',.4,2)),('부상',('엘린',0,'응급 처치',0,1)),('카스',('카스',.7,'붙잡기',.6,3)))):
    h=hud(dict(o,allies=[al])); grab(h,(696,345,768,432),16+j*82,238); T(16+j*82+36,328,t,F9,SUB,'ma')
T(16,350,'영주 칸',B11,GOLD)
for j,(t,kw) in enumerate((('평소',dict()),('조준 중: 쓸 피가 노랗게',dict(blood=6,cost=3)),('갈증이 가득: 본모습 단추',dict(thirst=1,blood=8,hp=62,face='angry',exposed=1)))):
    h=hud(dict(o,items=[],skills=[],nomedal=1,**kw)); grab(h,(0,350,210,432),80+j*224,338); T(80+j*224+104,419,t,F9,SUB,'ma')
im.convert('RGB').resize((2304,1296),0).save('/tmp/b/o/4.png')
