# 손과 팔: 뼈대(마디 길이 · 굵기)에서 윤곽을 만들고, 그 안에서만 빛과 그늘을 칠함
from ink import *
SK,LT,HI,RS='9c5b36','c98c5b','eec594','67301b'
PAL={'lit':(LT,HI,'8a4c2c'),'mid':(SK,LT,'5a2716'),'dim':('8a4c2c','bd7d4d','4a2012'),'glove':('c9a27a','f0dcb8','7a4a34')}
def closed(P,n=7):
    P=np.array(P,float); N=len(P); o=[]; t=np.linspace(0,1,n,endpoint=False)[:,None]
    for i in range(N):
        a,b,c,d=(P[(i+k)%N] for k in(-1,0,1,2)); o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return [tuple(p) for p in np.vstack(o)]
def grow(P,e):
    P=np.array(P,float); g=np.roll(P,-1,0)-np.roll(P,1,0); n=np.c_[g[:,1],-g[:,0]]/(np.hypot(*g.T)[:,None]+1e-6)
    x,y=P.T; area=(x*np.roll(y,-1)-np.roll(x,-1)*y).sum(); n*=1 if area>0 else -1
    return [tuple(p) for p in P+n*e]
def blob(c,P,col,edge=8,amp=1.0,smooth=True):
    q=closed(P) if smooth else P
    if edge: c.poly(grow(q,edge),K,amp,40)
    if col: c.poly(q,col,amp*.7,40)
    return q
def digit(c,b,ang,L,w,bend=(0,0),pal='lit',lit=-1,edge=7,crease=True,nail=False,dark=.24,tip=.62):
    # 손가락 하나. ang: 위가 0, 오른쪽이 +, 도. L: 마디 길이 3개
    A,B,D=PAL[pal]; J=[np.array(b,float)]; a=math.radians(ang); As=[]
    for i,l in enumerate(L):
        if i: a+=math.radians(bend[i-1])
        J.append(J[-1]+np.array([math.sin(a),-math.cos(a)])*l); As.append(a)
    st=[];  # (자리, 방향, 굵기)
    n=len(L); W=[1,.93,1.0,.86,.93,.86]
    for i in range(n):
        q=1-.09*i
        st+=[(J[i],As[i] if i==0 else (As[i-1]+As[i])/2,w*q*W[min(2*i,5)]),((J[i]+J[i+1])/2,As[i],w*q*(.9 if i<n-1 else .88))]
    e=np.array([math.sin(a),-math.cos(a)]); st.append((J[-1]-e*w*.1,a,w*tip))
    r=[p+np.array([math.cos(t),math.sin(t)])*q/2 for p,t,q in st]; l=[p-np.array([math.cos(t),math.sin(t)])*q/2 for p,t,q in st]
    q=blob(c,r+[J[-1]+e*w*.16]+l[::-1],A,edge)
    c.clip(q)
    far=[p-lit*np.array([math.cos(t),math.sin(t)])*z*.8 for p,t,z in st]; f2=[p-lit*np.array([math.cos(t),math.sin(t)])*z*(.5-dark*1.0) for p,t,z in st]
    near=[p+lit*np.array([math.cos(t),math.sin(t)])*z*.8 for p,t,z in st]; n2=[p+lit*np.array([math.cos(t),math.sin(t)])*z*(.1 if i%2 else .2) for i,(p,t,z) in enumerate(st)]
    c.poly([tuple(p) for p in near+n2[::-1]],B,1,40); f3=[p-lit*np.array([math.cos(t),math.sin(t)])*z*(.32-dark*.75) for p,t,z in st]
    c.poly([tuple(p) for p in far+f3[::-1]],D,1,40)
    f4=[p-lit*np.array([math.cos(t),math.sin(t)])*z*(.27 if i%2 else .37) for i,(p,t,z) in enumerate(st)]; c.poly([tuple(p) for p in far+f4[::-1]],K,1,40)
    if crease:
        for i in range(1,n):
            t=(As[i-1]+As[i])/2; u=np.array([math.cos(t),math.sin(t)]); v=np.array([math.sin(t),-math.cos(t)]); z=w*(1-.09*i)
            c.ink([tuple(J[i]-u*z*.44+v*2),tuple(J[i]-v*3),tuple(J[i]+u*z*.4+v*2)],[1,w*.1,1.5]); c.ink([tuple(J[i]-u*z*.2+v*w*.17),tuple(J[i]+u*z*.3+v*w*.2)],[1,2.4])
    if nail:
        u=np.array([math.cos(a),math.sin(a)]); p=J[-1]; z=w*.24; N=[p+e*w*.04-u*z,p+e*w*.1,p+e*w*.04+u*z,p-e*w*.34+u*z*.9,p-e*w*.34-u*z*.9]; c.poly([tuple(x) for x in N],B,.5); c.ink([tuple(N[4]),tuple(p-e*w*.42),tuple(N[3])],[1,3,1])
    c.unclip(); return J
def shackle(c,y0=112,w=54,pal=True):   # 손목 쇠고랑: 손목을 감싸는 휜 띠
    P=[(-w-12,y0),(0,y0+13),(w+12,y0),(w+15,y0+36),(w+10,y0+74),(0,y0+88),(-w-10,y0+74),(-w-15,y0+36)]
    q=blob(c,P,'4b4652',9); c.clip(q); c.poly([(w*.25,y0-20),(w+40,y0-20),(w+40,y0+110),(w*.1,y0+110),(w*.35,y0+50)],K,2); c.hatch([(w*.25,y0+10),(w*.3,y0+45),(w*.1,y0+85)],(-1,.05),6,24,6)
    c.ink([(-w-8,y0+12),(-w*.4,y0+24),(w*.1,y0+25)],[4,9,1],'8a8596' if pal else '6a5560'); c.ink([(-w-8,y0+66),(-w*.4,y0+76),(w*.1,y0+77)],[3,6,1],'b06a38'); c.unclip()
    for u in(-w*.62,-w*.05): c.poly([(u-8,y0+48),(u-3,y0+40),(u+6,y0+42),(u+8,y0+51),(u+1,y0+58)],K,.4); c.ink([(u-3,y0+47),(u+3,y0+45)],[3,2],'d98a4e')
def palm(c,pal,lit=-1):
    A,B,D=PAL[pal]; P=[(-46,140),(-58,86),(-82,30),(-88,-22),(-70,-62),(-26,-84),(24,-90),(66,-72),(84,-30),(100,8),(92,56),(58,98),(46,140)]
    q=blob(c,P,None,9); return P,A,B,D
def open_hand(c,x,y,k,rot,m,pal='lit',cuff=True,relax=0):
    # 손바닥이 보이는 손. 엄지는 +x 쪽 (얼굴 쪽)
    c.at(x,y,k,rot,k*m); s=-1 if m>0 else 1; P,A,B,D=palm(c,pal)
    J=digit(c,(74,34),58,[70,54,38],54,(-26,-22),pal,s,tip=.6)
    F=[((-64,-34),-40,[60,42,30],38,(16,24)),((56,-58),25,[72,50,34],45,(-14,-30)),((-26,-60),-18,[80,54,34],45,(12,26)),((16,-66),3,[86,60,36],47,(4,-20))]
    if relax<0: F=[((-64,-34),-46,[56,40,28],38,(26,40)),((56,-58),30,[66,48,32],45,(-24,-44)),((-26,-60),-22,[74,50,32],45,(20,40)),((16,-66),5,[80,56,34],47,(-10,-36))]
    for b,a,L,w,bd in F: digit(c,b,a,L,w,bd,pal,s)
    q=closed(P); c.poly(q,A,1,40); c.clip(q)
    lx=-1 if s<0 else 1
    # 새끼 쪽 두덩 · 손가락 뿌리 · 엄지 두덩
    c.poly([(-100,-40),(-66,-54),(-52,-10),(-46,50),(-40,110),(-50,150),(-110,150)],B if s<0 else D,2)
    c.poly([(-60,-58),(-26,-78),(24,-84),(62,-68),(56,-46),(18,-54),(-24,-50),(-56,-36)],B if s<0 else A,2)
    c.poly([(28,16),(56,-6),(86,0),(90,40),(60,84),(34,104),(22,64)],B if s>0 else A,2)
    c.poly([(104,-10),(108,70),(60,150),(34,150),(40,112),(70,78),(88,40)],D if s<0 else B,2)
    for a,b in(((-24,-44),(-34,20)),((14,-46),(6,-10))): c.ink([a,b],[1,5],D)
    # 오목한 가운데 그늘
    c.poly([(-22,-22),(20,-30),(44,-18),(18,6),(4,44),(6,104),(-6,140),(-22,90),(-26,30)],D,2); c.poly([(18,-22),(42,-18),(20,4),(8,40),(10,96),(4,120),(-6,70),(-2,14)],K,2); c.hatch([(6,0),(-4,40),(-4,96)],(-1,.12),6,24,5)
    c.ink([(-86,-14),(-40,-22),(4,-40),(26,-64)],[2,7,6,1]); c.ink([(-58,24),(-20,0),(30,-22),(66,-24)],[1,6,8,2]); c.ink([(66,-26),(26,-4),(8,46),(14,118)],[2,8,9,2]); c.ink([(-44,112),(-10,122),(34,112)],[1,5,1])
    c.unclip()
    for x0,y0,x1,y1 in((-46,-54,-50,-72),(-5,-66,-6,-86),(38,-64,42,-84)): c.ink([(x0,y0),(x1,y1)],[2,8])   # 손가락 사이
    for a,b,d in(((-82,-32),(-62,-26),(-44,-44)),((-44,-54),(-26,-46),(-6,-58)),((-4,-62),(16,-54),(37,-62)),((38,-58),(56,-46),(78,-52))): c.ink([a,b,d],[1,4.5,1])
    c.ink([(66,-26),(82,4),(96,16)],[2,6,2])
    if cuff: shackle(c,118,56,s<0)
    c.end()
def clenched(c,x,y,k,rot,m,pal='dim'):
    # 움켜쥔 주먹을 손바닥 쪽에서 봄: 접힌 손가락 넷 위로 엄지가 가로지름
    c.at(x,y,k,rot,k*m); s=-1 if m>0 else 1; A,B,D=PAL[pal]
    P=[(-46,140),(-60,84),(-86,30),(-92,-24),(-60,-40),(20,-40),(78,-36),(98,4),(92,56),(60,98),(46,140)]
    q=blob(c,P,A,9); c.clip(q); c.poly([(-110,-40),(-60,-30),(-50,30),(-36,90),(-44,150),(-120,150)],D if s>0 else B,2); c.poly([(30,30),(64,14),(100,14),(92,60),(58,98),(40,120),(24,80)],B if s>0 else D,2)
    c.poly([(-70,-14),(24,-16),(24,30),(6,60),(4,130),(-12,130),(-16,60),(-50,24)],K,2); c.hatch([(-50,24),(-16,60),(-12,120)],(-.9,.5),7,24,5.5); c.ink([(-44,112),(-10,122),(34,112)],[1,5,1]); c.unclip()
    for xx,top,w in((-66,-78,42),(60,-98,47),(-26,-100,46),(18,-110,48)):
        h=w/2; G=[(xx-h*.86,-2),(xx-h,-40),(xx-h*.96,top+22),(xx-h*.5,top),(xx+h*.5,top),(xx+h*.96,top+22),(xx+h,-40),(xx+h*.86,-2),(xx,14)]
        q=blob(c,G,A,7); c.clip(q); u=xx-s*h
        c.poly([(xx+s*h*1.4,top-20),(xx+s*h*.1,top-20),(xx+s*h*.25,top+30),(xx+s*h*.05,-30),(xx+s*h*.3,20),(xx+s*h*1.4,20)],B,1.2)
        c.poly([(u-s*6,top-10),(xx-s*h*.55,top+6),(xx-s*h*.7,-40),(xx-s*h*.45,20),(u-s*6,20)],K,1.2); c.poly([(xx-40,-14),(xx,-20),(xx+40,-14),(xx+40,30),(xx-40,30)],D,1.5)
        c.ink([(xx-h,-44),(xx,-38),(xx+h,-45)],[1,5,1]); c.ink([(xx-h*.5,top+20),(xx,top+16),(xx+h*.5,top+21)],[0,3.5,0]); c.unclip()
    digit(c,(92,52),-22,[52,58,46],52,(-48,-22),pal,s,tip=.62,nail=True)
    shackle(c,118,56,False); c.end()
def grip(c,x,y,k,rot,pal='mid'):
    # 옷깃을 움켜쥔 손을 손등 쪽에서 봄: 엄지가 위, 손가락은 왼쪽으로 접혀 옷 속으로
    A,B,D=PAL[pal]; c.at(x,y,k,rot)
    digit(c,(20,-58),-78,[62,46],48,(-16,),pal,1)
    for yy,L,w,a in((66,(38,24),36,-88),(32,(48,28),42,-90),(-8,(56,30),45,-94),(-46,(52,30),44,-98)):
        J=digit(c,(-34,yy),a,list(L),w,(-46,),pal,1,crease=False,tip=.7)
        c.ink([(J[1][0]+10,J[1][1]-w*.34),(J[1][0]+3,J[1][1]),(J[1][0]+9,J[1][1]+w*.3)],[1,4.5,1])
    # 손등: 왼쪽 끝이 손가락 뼈마디 넷으로 울퉁불퉁
    P=[(150,118),(134,30),(96,-36),(36,-70),(-20,-74),(-50,-62),(-56,-44),(-42,-27),(-60,-8),(-43,13),(-56,32),(-38,50),(-46,66),(-30,88),(24,120),(84,172)]
    q=blob(c,P,A,8); c.clip(q); c.poly([(-70,-90),(20,-90),(90,-60),(70,-28),(20,-34),(-20,-22),(-70,-30)],B,2); c.poly([(-70,56),(-10,62),(50,60),(90,30),(110,-10),(170,20),(170,120),(110,200),(-80,130)],D,2); c.poly([(-60,84),(10,96),(66,104),(110,70),(126,20),(180,20),(170,160),(100,210),(-60,140)],K,2); c.hatch([(-30,90),(20,98),(66,104),(110,70),(124,30)],(-.35,-1),14,28,6)
    for yy in(-44,-8,32): c.poly([(-60,yy-14),(-34,yy-15),(-22,yy-4),(-30,yy+4),(-60,yy+4)],B,1); c.ink([(-26,yy-14),(-16,yy-1),(-28,yy+13)],[1,5,1])
    for a,b,d in(((-26,-28),(20,-22),(66,6)),((-26,14),(20,16),(60,34))): c.ink([a,b,d],[7,4,0],D)
    c.unclip(); c.at(118,146,1,-.74); shackle(c,-22,62,True); c.end()
    c.end()
def arm(c,sh,el,wr,ws,pal,lit=-1,seed=0):
    # 어깨 → 팔꿈치 → 손목을 한 덩어리로. ws: 어깨 · 위팔 · 팔꿈치 · 아래팔 · 손목 굵기
    A,B,D=PAL[pal]; sh,el,wr=(np.array(p,float) for p in(sh,el,wr)); u=(el-sh)/np.hypot(*(el-sh)); v=(wr-el)/np.hypot(*(wr-el)); N=lambda d:np.array([-d[1],d[0]])
    s=np.sign(u[0]*v[1]-u[1]*v[0])   # 접힌 쪽
    out,inn=[],[]
    for p,d,w,o,i in [(sh,u,ws[0],1,1),(sh+(el-sh)*.45,u,ws[1],.94,1.12),(sh+(el-sh)*.8,u,ws[1]*.9,1,1)]: out.append(p-s*N(d)*w/2*o); inn.append(p+s*N(d)*w/2*i)
    d=(u-v); d/=np.hypot(*d); out.append(el+d*ws[2]*.50-v*ws[2]*.05); inn.append(el-d*ws[2]*.46)
    for t,w,o,i in((.24,ws[3],1.08,1.05),(.55,(ws[3]*.6+ws[4]*.4),1,1),(1,ws[4],1,1)): p=el+(wr-el)*t; out.append(p-s*N(v)*w/2*o); inn.append(p+s*N(v)*w/2*i)
    q=blob(c,[tuple(p) for p in out+inn[::-1]],A,10); c.clip(q); O=np.array(out); I=np.array(inn); M=(O+I)/2
    lo,hi=(O,I) if (O[3]-I[3])[1]>0 else (I,O)      # 아래쪽이 그늘
    e=spl(M+(lo-M)*.30); c.poly([tuple(p) for p in spl(M+(lo-M)*1.5)]+[tuple(p) for p in e[::-1]],D,2,40)
    e=spl(M+(lo-M)*np.array([.75,.6,.5,.42,.62,.6,.55])[:,None]); c.poly([tuple(p) for p in spl(M+(lo-M)*1.5)]+[tuple(p) for p in e[::-1]],K,2,40)
    for i in range(3,len(e)-6,7):   # 드문드문한 빗금
        n=(hi[min(6,i//9)]-lo[min(6,i//9)]); n/=np.hypot(*n); g=e[i+3]-e[i]; c.hatch([tuple(e[i]),tuple(e[i+4])],tuple(n+g/np.hypot(*g)*.5),2,26,7)
    b=spl(M+(hi-M)*np.array([.5,.25,.4,.5,.2,.35,.3])[:,None]); c.poly([tuple(p) for p in spl(M+(hi-M)*1.5)]+[tuple(p) for p in b[::-1]],B,2,40)
    x=inn[3]; c.ink([tuple(x-d*4),tuple(x+d*ws[2]*.2),tuple(x+d*ws[2]*.36+u*8)],[9,7,0])      # 접힌 주름
    c.ink([tuple(el+d*ws[2]*.26+N(d)*26),tuple(el+d*ws[2]*.36),tuple(el+d*ws[2]*.24-N(d)*24)],[0,6,0]); c.ink([tuple(el+(wr-el)*.22+s*N(v)*ws[3]*.02),tuple(el+(wr-el)*.5+s*N(v)*2),tuple(el+(wr-el)*.8+s*N(v)*5)],[0,6,0])
    c.unclip()
def knife_hand(c,x,y,k,rot):
    # 칼자루를 쥔 장갑 손: 손가락 넷이 왼쪽 손등에서 오른쪽으로 감기고, 엄지는 뒤에서 넘어와 검지 위를 누름
    A,B,D=PAL['glove']; c.at(x,y,k,rot)
    back=[(-64,-62),(-104,-34),(-122,20),(-116,84),(-84,140),(-62,186),(66,186),(96,136),(116,70),(112,0),(80,-46),(0,-60)]
    q=blob(c,back,A,9); c.clip(q); c.poly([(20,-70),(130,-70),(140,200),(50,200),(70,120),(56,20)],D,2); c.poly([(76,-60),(140,-60),(140,200),(78,200),(94,120),(86,20)],K,2); c.hatch([(86,20),(94,120),(80,186)],(-1,.1),6,24,6); c.poly([(-130,-30),(-90,-60),(-96,20),(-88,90),(-60,150),(-140,150)],B,2)
    c.ink([(-40,186),(-52,160),(-74,136)],[8,5,0]); c.ink([(-6,186),(-10,164),(-22,150)],[7,4,0]); c.ink([(30,186),(34,166),(28,148)],[7,4,0]); c.unclip()
    for bx,yy,a,L,w,bd in((-58,122,86,[52,48,22],45,(12,34)),(-74,80,87,[62,58,26],52,(10,32)),(-82,30,88,[66,64,28],56,(8,30)),(-74,-24,89,[62,60,26],54,(6,28))):
        J=digit(c,(bx,yy),a,L,w,bd,'glove',-1,crease=False,tip=.72)
        c.ink([(J[1][0]-7,J[1][1]-w*.2),(J[1][0]+1,J[1][1]-w*.02),(J[1][0]-5,J[1][1]+w*.2)],[1,5,1]); c.ink([(J[1][0]+8,J[1][1]-w*.12),(J[1][0]+13,J[1][1]+w*.1)],[3,1]); c.ink([(J[2][0]-4,J[2][1]-w*.16),(J[2][0]+3,J[2][1]+w*.12)],[4,1])
    digit(c,(98,120),6,[104,54,46],50,(-54,-26),'glove',-1,crease=False,tip=.66); c.poly([(60,86),(84,100),(104,92),(136,70),(140,160),(100,190),(78,184)],K,2); c.hatch([(78,96),(104,90),(122,78)],(-.1,-1),7,30,6)
    c.ink([(92,-2),(78,12),(80,26)],[1,5,1])
    c.end()
