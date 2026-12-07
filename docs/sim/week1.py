# draft/early-game.md 7장: 1~7일 인구 · 면접 · 집 · 모닥불 · 7일 장부 (하루 단위, 대략). 실행 예: python3 -c "from week1 import avg; print(avg('new','good','always',cooldown=3,bedcap=2,taxk=2))"
# 1~7일 하루 단위 시뮬레이션: 인구 · 면접 · 집 · 모닥불 · 식량 · 7일 장부 (draft/early-game.md 정할 것 2 · 3 · 4)
import random, statistics as st

def run(rules="now", play="good", bonfire="always", seed=0, cooldown=0, bedcap=4, taxk=0):
    R=random.Random(seed)
    # 사람: 성별 리스트, 짝 여부는 couples 수로
    M,F=2,3; couples=1 if True else 0   # 한스·그레타 부부 + 남1 여2
    kids=[]                       # 태어난 날
    beds=2                        # 시작 움막(지금) / 오두막(추천)
    cheap_crib = 1 if rules=="now" else 0      # 움막 아이 칸
    start_home_kids = 1 if rules=="now" else 2 # 시작 집 아이 칸
    couple_houses=[("start",start_home_kids)]  # (종류, 아이 칸)
    dorm_beds=0
    wood,stone,plank,brick,gold=35,20,0,0,40
    food=30.0; sat=70.0; fatigue=0.0; blood=9
    gold_spent_tax=False; tax_office=False
    log=[]; fam_share=0.4
    for day in range(1,8):
        adults=M+F
        # ---- 면접 (아침)
        if rules=="now":
            n=[0,5,6,8][day] if day<=3 else R.randint(2,4)+(1 if day>=4 else 0)
        else:
            empty=max(0,beds-adults)
            base=[0,2,3,4][day] if day<=3 else R.randint(2,4)
            n=base+min(bedcap,empty//2)+(1 if sat>=60 else 0)+(1 if day==1 else 0)   # 1일 늦은 지원자
        # 받는 사람: 성별 반반 근처, 가족 지원자는 짝으로 옴
        new_couples=0; m=f=0
        k=n
        while k>0:
            if k>=2 and R.random()<fam_share: new_couples+=1; m+=1; f+=1; k-=2
            else:
                if R.random()<0.5: m+=1
                else: f+=1
                k-=1
        M+=m; F+=f; adults=M+F
        if play=="good":  # 면접에서 짝 맞춰 집에 넣음
            couples=min(M,F)
        else:
            couples=min(couples+new_couples, min(M,F))
        # ---- 낮: 일하는 시간
        lit = (bonfire=="always") or (bonfire=="days13" and day<=3)
        hours = 12 if (lit and day<=3) else 16    # 4일부터 저녁은 세바스가 (모닥불도 일 끝남)
        if lit and day>=4: hours=12
        workers=adults
        food_need = 1.6*adults + 1.3*len(kids)
        food_rate = 0.5*hours/16*16/16          # 식량 일 1명 하루 8인분 (16시간 기준)
        per_food = 8*hours/16
        food_workers = min(workers-1, int(food_need/per_food+0.999)) if day>1 or play=="good" else 2
        if play=="lazy": food_workers=max(1,int(food_workers*0.7))
        cook=1
        rest=workers-food_workers-cook-(1 if tax_office else 0)
        build=max(1,int(rest*0.35)); gather=max(0,rest-build)
        chop=gather*0.65; mine=gather*0.35
        if day>=2: proc=min(2,gather); chop-=proc*0.65; mine-=proc*0.35
        else: proc=0
        wood+=chop*2.1*hours; stone+=mine*1.7*hours
        wood=min(wood,60+ (60 if day>=3 else 0)); stone=min(stone,60)
        if day>=2:
            pl=min(proc*0.5*hours*0.6, wood/2); wood-=2*pl; plank+=pl
            br=min(proc*0.5*hours*0.4, stone/2); stone-=2*br; brick+=br
        food+= food_workers*per_food - food_need + (20 if day==1 else 0)   # 1일 첫 수확 덤
        food=max(food,0)
        # ---- 짓기 (잘함: 침대 = 어른 + 내일 예상 · 대충: 어른의 70%)
        if day==1: wood-=34; stone-=10; gold-=10; beds+=4; couple_houses+= [("house",2),("house",2)]
        if day==2: wood-=10+10+6; stone-=9; gold-=20      # 벌목장 · 식재창고 · 사냥막 수리 · 채석장
        target = adults+ (6 if day<3 else 3) if play=="good" else int(adults*0.7)
        while beds<target:
            want_couple = len(couple_houses) < couples and play=="good"
            if want_couple:
                if rules=="new" or plank>=2:
                    if plank>=2 and wood>=6 and stone>=2: wood-=6; stone-=2; plank-=2; beds+=2; couple_houses.append(("house",2)); continue
                if wood>=4: wood-=4; beds+=2; couple_houses.append(("hovel",cheap_crib)); continue
                break
            else:
                dp = 4 if rules=="now" else 0
                if day>=2 and wood>=12 and stone>=6 and plank>=dp: wood-=12; stone-=6; plank-=dp; beds+=8; continue
                if wood>=4: wood-=4; beds+=2; couple_houses.append(("hovel",cheap_crib)); continue
                break
        if day==4 and plank>=5 and brick>=8: plank-=5; brick-=8; tax_office=True
        # ---- 금화
        if day==1: gold+=10                 # 폐허 잔해
        if day==3: gold+=20                 # 루카 ✔ (수상하지 않은 영지)
        if day==4: gold+=30                 # 영주 집 지하실
        if tax_office and day>=5: gold+=adults
        # ---- 상태
        housed = min(beds, adults)
        homeless = adults-housed
        short = food<=0
        sat = 65 if not short else 40
        if lit: fatigue = 28 + 30*homeless/max(1,adults)
        else: fatigue = 36 + 30*homeless/max(1,adults)
        # ---- 밤: 아이
        births=0
        occupied = couple_houses[:couples] if play=="good" else couple_houses[:min(couples,len(couple_houses))]
        newc=[]
        for i,(kind,crib) in enumerate(occupied):
            have = sum(1 for d,h in kids if h==i)
            last = max([d for d,h in kids if h==i], default=-99)
            if day-last<=cooldown: continue
            if have<crib and not short and R.random()<(1.0 if (day==1 and i==0) else 0.8):
                kids.append((day,i)); births+=1
        if play=="lazy" and lit:   # 모닥불에서 짝이 생김 (짝 없는 사람 4명당 한 쌍)
            singles=adults-2*couples; couples=min(min(M,F),couples+singles//4)
        blood = blood-3 if blood>=3 else 0
        log.append(dict(day=day,n=n,adults=adults,kids=len(kids),pop=adults+len(kids),beds=beds,couples=couples,
                        births=births,food=round(food),wood=round(wood),gold=round(gold),fat=round(fatigue),sat=sat,
                        housed=round(100*(housed+len(kids))/(adults+len(kids)))))
    d7=log[-1]
    ledger={"영지민 40↑":d7["pop"]>=40,"집 70%↑":d7["housed"]>=70,"포만55·피로45":d7["sat"]>=55 and d7["fat"]<=45,"세금":d7["gold"]>=(50 if taxk==0 else taxk*d7["pop"])}
    return log,ledger

def avg(rules,play,bonfire,N=200,**kw):
    pops=[];golds=[];hs=[];oks=[];d3=[];kids=[]
    for s in range(N):
        log,led=run(rules,play,bonfire,s,**kw)
        pops.append(log[-1]["pop"]); golds.append(log[-1]["gold"]); hs.append(log[-1]["housed"]); d3.append(log[2]["pop"]); kids.append(log[-1]["kids"])
        oks.append(sum(led.values()))
    return dict(d3=st.mean(d3),pop=st.mean(pops),kids=st.mean(kids),gold=st.mean(golds),housed=st.mean(hs),ok=st.mean(oks))

