# draft/early-game.md 10장: 인구를 막 늘리면 식량이 따라오는가 (1~10일, 하루 단위, 대략)
# 인구를 막 늘리면 식량이 따라오는가 (1~10일, 하루 단위)
# 공급: 건물 칸 · 시간 지연 · 연못 상한 / 수요: 새로 온 사람 · 아기 (일 안 함)
import random, statistics as st
POR=1.7                      # 한 사람 하루 인분 (포만 −40 ÷ 평균 음식 +23)
def run(style, mech, seed=0, days=10):
    R=random.Random(seed)
    adults=5; kids=[]; food=30.0; sat=70
    gardens=0; fish=0; lodge=0; bush=True
    pending=[]                # (완공 날, 종류)
    post=[]                   # 산후 휴식 (일 못 하는 엄마) 끝나는 날
    couples_homes=1; log=[]; starve_days=0; left=0
    for day in range(1,days+1):
        # 아침: 면접 + 지은 것 완공
        for p in [p for p in pending if p[0]<=day]:
            pending.remove(p)
            if p[1]=="garden": gardens+=1
            if p[1]=="fish": fish+=1
            if p[1]=="lodge": lodge+=1
        base=[0,2,3,4][day] if day<=3 else R.randint(2,4)
        n=base+2+(1 if sat>=60 else 0)+(1 if day==1 else 0)
        if sat<40 and mech.get("rumor"): n=max(0,n-2)          # 굶는다는 소문
        if style=="balanced" and food < POR*(adults+len(kids)): n=min(n,2)   # 먹을 게 모자라면 덜 받음
        adults+=n
        # 낮: 일손
        bonfire = style=="growth" or (style=="balanced" and day%2==0)
        hours=12 if bonfire else 16
        moms=sum(1 for e in post if e>=day)
        workers=adults-moms
        demand=POR*(adults+len(kids))
        cap_slots=gardens*2+fish+lodge
        food_workers=min(cap_slots, max(0,workers-3))
        prod=0
        prod+= min(gardens*2,food_workers)*10*(hours/16 if hours<16 else 1)   # 텃밭 1명 하루 귀리죽 10인분
        fw=max(0,food_workers-gardens*2)
        fish_out=min(fish,fw)*10.7*hours/16; fw-=min(fish,fw)
        if mech.get("pond_cap"): fish_out=min(fish_out,12)
        prod+=fish_out+min(lodge,fw)*9.6*hours/16
        prod+= 5 if bush else 0
        if day==1: prod+=20                      # 싹 튼 씨앗 첫 수확
        if mech.get('harsh') and log and log[-1]['short']: prod*=0.8   # 어제 굶음 → 오늘 일 효율 70%
        food+=prod-demand
        short = food<0
        if short: food=0; starve_days+=1; sat=max(20,sat-25)
        else: sat=min(70,sat+10)
        # 짓기: 균형 = 내일 수요를 내다보고 식량 건물 먼저 / 인구 몰빵 = 모자랄 때만 (그것도 하루 늦게 돎)
        need_next=POR*(adults+len(kids)+5)
        if style=="balanced":
            while prod+ (len([p for p in pending])*12) < need_next*1.1:
                kind="garden" if gardens<=fish+lodge+1 else ("fish" if fish<(1 if mech.get("pond_cap") else 3) else "lodge")
                pending.append((day+1,kind)); prod+=12
        else:
            if food < demand: pending.append((day+1,"garden"))
        # 밤: 아이
        couples_homes=min(adults//2, couples_homes+ (n//2))
        if not short and sat>=50:
            births=sum(1 for _ in range(couples_homes) if R.random()<(0.95 if bonfire else 0.8)*0.4)  # 출산 쉼 3밤 → 평균 0.4
            for _ in range(births):
                kids.append(day)
                if mech.get("postpartum"): post.append(day+2)
        lim=2 if mech.get('harsh') else 3
        if starve_days>=lim:
            go=max(1,adults//(8 if mech.get('harsh') else 10)); adults-=go; left+=go; starve_days=0
        kids=[k for k in kids if day-k<7]+[]  # 7일 뒤 어른 (10일 안이면 1일생만 8일에 어른)
        log.append(dict(day=day,pop=adults+len(kids),kids=len(kids),food=round(food),short=short,sat=sat,gardens=gardens,fish=fish,lodge=lodge))
    return log,left

def summary(style,mech,N=300):
    shorts=[];pops=[];lefts=[];first=[]
    for s in range(N):
        log,left=run(style,mech,s)
        sd=[r["day"] for r in log if r["short"]]
        shorts.append(len(sd)); pops.append(log[-1]["pop"]); lefts.append(left); first.append(sd[0] if sd else 99)
    fs=[f for f in first if f<99]
    return st.mean(pops), st.mean(shorts), (st.median(fs) if fs else None), sum(1 for f in first if f<99)/N, st.mean(lefts)

