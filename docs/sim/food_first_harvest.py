# C-027 1장: 첫 텃밭 첫 수확 4시간일 때. 실행: python3 docs/sim/food_first_harvest.py
# C-024 1~3일 식량 시뮬레이션: 배고프면(포만감 < 50) 알아서 먹음 · 식당 요리사가 재료로 조리
import random
EAT_AT=50
DISH={"bread":30,"porridge":20,"fish":25,"meat":30}   # 1인분 포만감
RAW={"fruit":15,"fish":20,"meat":20,"grain":5}
P=dict(fish_min=90,meat_min=100,garden_per_worker=5,garden_cycle=780,bush_fruit=3)

def run(scen, start_bread=40, seed=1, canteen_at=None):
    random.seed(seed)
    people=[70.0]*5; kids=[]
    stock={"bread":start_bread,"porridge":0,"fish":0,"meat":0}
    ing={"grain":0,"fish":0,"meat":0,"fruit":0}
    garden={}; bush=6; bush_back=None
    stat={"raw":0,"sick":0,"miss":0}; first_raw=None; first_miss=None
    interviews={1:4,2:6,3:8}; births={1:3,2:5,3:0}
    sat_1800=None
    for day in (1,2,3):
        people+= [50.0]*interviews[day]
        for hour in range(6,30):
            awake = hour<22
            h=(day,hour)
            if awake:
                for kind,t0,w in scen:
                    if h<t0: continue
                    if kind=="fish": ing["fish"]+=w*60/P["fish_min"]
                    if kind=="lodge": ing["meat"]+=w*60/P["meat_min"]
                    if kind=="garden":
                        g=garden.get(t0,0)+60
                        cyc=300 if not garden.get(("first",t0)) and t0==(1,7) else P["garden_cycle"]
                        if g>=cyc: ing["grain"]+=P["garden_per_worker"]*w; g-=cyc; garden[("first",t0)]=1
                        garden[t0]=g
                    if kind=="bush" and bush>0:
                        n=min(bush,3*w); ing["fruit"]+=n*P["bush_fruit"]; bush-=n; bush_back=(day+2)
                if bush==0 and bush_back and day>=bush_back: bush=6
                # 요리사: 식당이 있으면 한 시간에 2번 조리 (30분)
                if canteen_at and h>=canteen_at:
                    for _ in range(2):
                        if ing["meat"]>=1: ing["meat"]-=1; stock["meat"]+=1
                        elif ing["fish"]>=1: ing["fish"]-=1; stock["fish"]+=1
                        elif ing["grain"]>=1: ing["grain"]-=1; stock["porridge"]+=2
            everyone=people+kids
            for i,s in enumerate(everyone):
                s-= 2 if awake else 1
                if awake and s<EAT_AT:
                    best=max((k for k in stock if stock[k]>=1), key=lambda k:DISH[k], default=None)
                    if best: stock[best]-=1; s+=DISH[best]
                    elif ing["fruit"]>=1: ing["fruit"]-=1; s+=RAW["fruit"]
                    else:
                        raw=next((k for k in ("meat","fish","grain") if ing[k]>=1),None)
                        if raw:
                            ing[raw]-=1; s+=RAW[raw]; stat["raw"]+=1
                            first_raw=first_raw or f"{day}일 {hour:02d}시"
                            if raw!="grain" and random.random()<0.3: stat["sick"]+=1
                        else:
                            stat["miss"]+=1; first_miss=first_miss or f"{day}일 {hour:02d}시"
                s=max(0,min(100,s))
                if i<len(people): people[i]=s
                else: kids[i-len(people)]=s
            if day==3 and hour==18: sat_1800=sum(people)/len(people)
        kids+=[50.0]*births[day]
    left=sum(v for v in stock.values())
    return first_raw, first_miss, stat, sat_1800, left

scens={
 "아무것도 안 함 (식당도 없음)":([],None),
 "덤불만":([("bush",(1,7),1)],None),
 "식당 1일 10시 + 텃밭 (2명)":([("garden",(1,7),2)],(1,10)),
 "식당 1일 10시 + 낚시터 (1명)":([("fish",(1,8),1)],(1,10)),
 "식당 없이 낚시터 · 덤불 (날것)":([("fish",(1,8),1),("bush",(1,7),1)],None),
 "잘했을 때: 식당 + 텃밭 + 덤불 + 1일 오후 낚시 + 2일 사냥막":([("garden",(1,7),2),("bush",(1,7),1),("fish",(1,13),1),("lodge",(2,9),1)],(1,10)),
 "잘했을 때 + 2일 낚시터 하나 더":([("garden",(1,7),2),("bush",(1,7),1),("fish",(1,13),1),("lodge",(2,9),1),("fish",(2,9),1)],(1,10)),
}
for b in (30,):
  print(f"== 시작 빵 {b}인분 (포만감 50 아래면 먹음)")
  for name,(sc,ct) in scens.items():
    r,m,st,sat,left=run(sc,b,canteen_at=ct)
    print(f"  {name:48s} 처음 날것 {r or '-':8s} 처음 굶음 {m or '-':8s} 날것 {st['raw']:3d}끼(배탈 {st['sick']:2d}) 굶은 끼 {st['miss']:3d} | 3일 18시 포만 {sat:4.0f} | 남은 음식 {left:4.0f}")
