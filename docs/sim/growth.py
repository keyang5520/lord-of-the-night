# 실행: python3 -c "import growth; growth.CAP=4; o=growth.summ('balanced',base=0.08)"
# 옛 초안 early-game 10장 (2026-12-29에 지움): 지원자 = 인구 × 기본률 × 매력(행복 · 포만), 굶주림 · 산후 · 연못 (1~14일, 하루 단위, 대략)
import random, statistics as st
POR=1.7
CAP=99
def sat_mult(s):  return 0 if s<50 else (0.7 if s<60 else (1.0 if s<70 else 1.3))
def hap_mult(h):  return 0.5 if h<40 else (1.0 if h<60 else (1.5 if h<70 else 2.0))
def run(style, base=0.08, floor13=2, pond="stock", seed=0, days=14):
    R=random.Random(seed)
    A=5; kids=[]; food=30.0; sat=70.0; hap=55.0
    gardens=0; huts=0; lodge=0; pending=[]; post=[]; skip=0; left=0; stock=40.0
    couples=1; houses=1; beds=2; log=[]; prev_short=False
    for day in range(1,days+1):
        for p in [p for p in pending if p[0]<=day]:
            pending.remove(p); k=p[1]
            if k=="garden": gardens+=1
            elif k=="hut": huts+=1
            elif k=="lodge": lodge+=1
            elif k=="house": houses+=1; beds+=2
            elif k=="dorm": beds+=8
        pop=A+len(kids)
        # ---- 지원자
        m=sat_mult(sat)*hap_mult(hap)
        exp=pop*base*m
        n=int(exp)+(1 if R.random()<exp-int(exp) else 0)
        n=min(n,CAP)
        if day<=3 and sat>=50: n=max(n,floor13+(1 if day==1 else 0))   # 1~3일 보장 (1일 늦은 지원자 포함)
        if style=="balanced" and food+0.1 < POR*(pop+n): n=max(0,min(n, int(food/POR)-pop))  # 먹일 수 없으면 덜 받음
        A+=n; couples=min(houses, couples+ (n//2 if style!="lazy" else n//4))
        pop=A+len(kids)
        # ---- 일손
        moms=sum(1 for e in post if e>=day)
        eff=0.5 if prev_short else 1.0
        stopped = int(A*max(0,(0.3-min(sat,30)/100))*0) if False else (int(A*0.3) if sat<30 else 0)
        workers=max(0,(A-moms-stopped))*eff
        bonfire = style=="growth" or (style=="balanced" and day%2==0) or (style=="lazy" and day%3==0)
        hours=12 if bonfire else 16
        slots=gardens*2+huts+lodge
        fw=min(slots, max(0,workers-3))
        g=min(gardens*2,fw); fw-=g
        h=min(huts,fw); fw-=h
        l=min(lodge,fw)
        fish_try=h*10.7*hours/16
        if pond=="stock":
            catch=min(fish_try, stock) * (1 if stock>=10 else 0.5); stock=min(40, stock-catch+10)
        elif pond=="dim":
            catch=sum(10.7*hours/16*[1,0.7,0.4,0.2][i] for i in range(int(h)))
        else: catch=fish_try
        prod=g*10*(hours/16)+catch+l*9.6*hours/16+5+(20 if day==1 else 0)
        demand=POR*pop
        food+=prod-demand
        short=food<0
        r=1 if not short else max(0,(prod+food+demand)/demand) if demand else 1
        if short: food=0
        sat = 68 if not short else max(10, 68-(1-r)*80)
        # ---- 행복
        housed=min(beds,A)/max(1,A)
        hap=50+(8 if housed>=0.9 else (0 if housed>=0.7 else -10))+(5 if gardens and (huts or lodge) else 0)+(3 if bonfire else 0)+(4 if style=="balanced" else 0)-(15 if short else 0)
        # ---- 굶주림 · 떠남
        if short: skip+=1
        else: skip=0
        starving=int(A*(1-r)) if short else 0
        if skip==2: go=sum(1 for _ in range(starving) if R.random()<0.5); A-=go; left+=go
        if skip>=3: A-=starving; left+=starving; skip=0
        prev_short=short
        # ---- 짓기
        need=POR*(A+len(kids)+3)
        if style=="balanced":
            planned=prod
            while planned<need*1.15:
                kind="garden" if gardens<=huts+lodge+1 else ("hut" if huts<2 else "lodge"); pending.append((day+1,kind)); planned+=12
            while beds+sum(2 for p in pending if p[1]=="house")<A+3: pending.append((day+1,"house")); beds+=0; break
            if beds<A+3: pending.append((day+1,"house"))
        elif style=="growth":
            if food<demand: pending.append((day+1,"garden"))
            if beds<A+4: pending.append((day+1,"house")); pending.append((day+1,"house"))
        else:
            if food<demand*0.5: pending.append((day+2,"garden"))
            if beds<A*0.7: pending.append((day+1,"dorm"))
        # ---- 밤: 아이
        if not short and sat>=50:
            for c in range(min(couples,houses)):
                if R.random()<(0.95 if bonfire else 0.8)*(1/4):   # 출산 쉼 3밤 → 4밤에 한 번 꼴
                    kids.append(day); post.append(day+3)
        kids=[k for k in kids if day-k<7]; grown=0
        log.append(dict(day=day,n=n,pop=A+len(kids),adults=A,sat=round(sat),hap=round(hap),short=short))
    return log,left

def summ(style,N=300,**kw):
    out={}
    for s in range(N):
        log,left=run(style,seed=s,**kw)
        for r in log:
            d=out.setdefault(r["day"],{"pop":[],"n":[],"short":[],"hap":[]})
            d["pop"].append(r["pop"]); d["n"].append(r["n"]); d["short"].append(r["short"]); d["hap"].append(r["hap"])
        out.setdefault("left",[]).append(left)
    return out
