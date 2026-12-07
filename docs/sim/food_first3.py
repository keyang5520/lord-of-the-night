# 1~3일 식량 시뮬레이션 (C-023). 실행: python3 docs/sim/food_first3.py
# 1~3일 식량 시뮬 (1시간 단위). 06:00 면접 → 07:00 · 18:00 식사 → 22:00 취침
import math
def run(start, scen, scale, prod, label, verbose=False):
    eat_adult, eat_child, eat_comp = scale
    food = start; sat = 70.0; log=[]; short=None
    adults=5; kids=0; comps=0
    interviews={1:4,2:6,3:8}; births={1:3,2:5,3:0}   # 잘했을 때 기준 아이
    garden_prog={}  # 텃밭 id -> 진행분
    bush_ready=6; bush_day=None
    for day in (1,2,3):
        adults += interviews[day]
        if day==2: comps+=1
        if day==3: comps+=1
        for hour in range(6,22):
            t=(day,hour)
            # 생산 (이 시간에 일한 몫)
            for kind,start_t,workers in scen:
                if (day,hour) < start_t: continue
                if kind=="fish": food += workers*60/prod["fish"]
                if kind=="lodge": food += workers*60/prod["lodge"]
                if kind=="garden":
                    g=garden_prog.setdefault(start_t,0)+60
                    if g>=prod["garden_cycle"]:
                        food += prod["garden_yield"](workers); g-=prod["garden_cycle"]
                    garden_prog[start_t]=g
                if kind=="bush" and bush_ready>0:
                    n=min(bush_ready, workers*3); food+=n*prod["bush"]; bush_ready-=n; bush_day=day
            if bush_ready==0 and bush_day and day>=bush_day+2: bush_ready=6
            if hour in (7,18):
                need=(adults*eat_adult+kids*eat_child+comps*eat_comp)/2
                if food>=need: food-=need; sat+=30
                else:
                    if short is None: short=f"{day}일 {hour:02d}:00"
                    frac=food/need if need else 0; food=0; sat+=30*frac
            sat-=2
        sat-=8
        kids += births[day]
        log.append(f"{day}일 밤 남은 식량 {food:5.1f}")
    return short, log, food

old=dict(fish=60,lodge=50,garden_cycle=780,garden_yield=lambda w:4,bush=1)
new=dict(fish=90,lodge=75,garden_cycle=780,garden_yield=lambda w:10*w,bush=3)
scens={
 "아무것도 안 함":[],
 "덤불만 (식량 1명)":[("bush",(1,7),1)],
 "첫 결정 텃밭 (2명)":[("garden",(1,7),2)],
 "첫 결정 낚시터 (1명)":[("fish",(1,8),1)],
 "첫 결정 벌목장 + 덤불 → 2일 낚시터":[("bush",(1,7),1),("fish",(2,9),1)],
 "잘했을 때: 텃밭+덤불 → 낚시 1일 오후 → 사냥막 2일":[("garden",(1,7),2),("bush",(1,7),1),("fish",(1,13),1),("lodge",(2,9),1)],
}
for name,(start,scale,prod) in {"지금 값 (식량 30 · 0.5/일)":(30,(0.5,0.25,1.0),old),
                               "추천 (식량 24 · 1끼=1)":(24,(2,1,4),new)}.items():
    print("==",name)
    for s,sc in scens.items():
        short,log,f=run(start,sc,scale,prod,s)
        print(f"  {s:42s} 처음 모자람: {short or '없음':10s} | "+" · ".join(log))
print()
for st in (30,36,40):
    print("== 1끼=1, 시작 식량",st)
    for s,sc in scens.items():
        short,log,f=run(st,sc,(2,1,4),new,s)
        print(f"  {s:42s} 처음 모자람: {short or '없음':10s} | "+" · ".join(log))
