# 실행: python3 docs/sim/playthrough.py  (C-025 3장)
# 1~3일 추천 플레이 시뮬레이션 (C-023 시작 자원 + C-024 식당 + C-025 새 지도 제안)
# 1시간 단위. 걷기는 평균 거리로 셈 (가까운 채집 띠 18칸, 짐 1.5분/칸, 빈손 1분/칸)
import json, math
D=18
CHOP=3/((40+D*2.5)/60)      # 한 번 = 한 짐(나무 3), 시간당
MINE=3/((60+D*2.5)/60)      # 바위 한 번 = 돌 3
PLANK=1/((30+6)/60)         # 벌목장 1명: 판자 / 시간 (원료 가지러 가는 시간 포함)
BRICK=1/((40+6)/60)
FISH=1/1.5; MEAT=1/(100/60)
COST={"garden2":{"wood":6},"garden":{"wood":6},"repair_house":{"wood":4},"canteen":{"gold":10,"wood":20,"stone":10},
 "hovel":{"wood":4},"house":{"wood":6,"stone":2,"plank":2},"fishing_hut":{"wood":8},"pantry":{"wood":10,"stone":4},
 "lumber_yard":{"gold":10,"wood":5,"stone":5},"quarry":{"gold":10,"wood":10},"repair_lodge":{"wood":6},
 "dormitory":{"wood":12,"stone":6,"plank":4},"storehouse":{"wood":15,"stone":5}}
BEDS={"repair_house":2,"hovel":2,"house":2,"dormitory":8}
res={"wood":35,"stone":20,"gold":40,"plank":0,"brick":0}
# 계획: (날, 시, 건물) — 돈이 모자라면 될 때까지 미룸
plan=[(1,6,"garden"),(1,7,"repair_house"),(1,7,"repair_house"),(1,8,"canteen"),
      (1,12,"fishing_hut"),(1,16,"hovel"),(1,19,"hovel"),
      (2,6,"lumber_yard"),(2,7,"pantry"),(2,8,"repair_lodge"),(2,9,"hovel"),(2,10,"quarry"),(2,12,"house"),(2,15,"house"),(2,18,"hovel"),
      (3,6,"garden"),(3,7,"dormitory"),(3,10,"house"),(3,13,"fishing_hut"),(3,15,"hovel")]
# 일 배치 (어른 수에 맞춰): 날 → {일: 명}
jobs={1:{"build":2,"chop":2,"mine":1,"garden":2,"bush":1,"cook":1},
      2:{"build":3,"chop":2,"mine":2,"garden":2,"fish":1,"lodge":1,"bush":1,"cook":1,"lumber":1,"idle":1},
      3:{"build":3,"chop":3,"mine":2,"garden":4,"fish":2,"lodge":1,"bush":1,"cook":1,"lumber":1,"quarry":1,"idle":3}}
interviews={1:4,2:6,3:8}
EAT_AT=50; DISH={"bread":30,"porridge":20,"fish":25,"meat":30}
stock={"bread":30,"porridge":0,"fish":0,"meat":0}; ing={"grain":0,"fish":0,"meat":0,"fruit":0}
people=[70.0]*5; kids=[]; beds=2; built=[]; pending=list(plan)
garden_prog=0; bush=6; bush_back=None; canteen_ok=False; has={}
couples_by_beds=lambda b:b//2
timeline=[]; series=[]
for day in (1,2,3):
    people+=[50.0]*interviews[day]
    J=jobs[day]
    for hour in range(6,30):
        awake=hour<22; t=(day,hour)
        # 짓기: 순서대로, 낼 수 있으면 주문 → 1시간 뒤 완공 (재료 나르기 + 10초)
        if awake:
            for p in list(pending):
                d,h,b=p
                if (day,hour)<(d,h): break
                c=COST[b]
                if all(res.get(k,0)>=v for k,v in c.items()):
                    for k,v in c.items(): res[k]-=v
                    pending.remove(p); built.append((day,hour+1,b))
                    timeline.append({"day":day,"hour":hour,"what":b})
                else: break
            for (d,h,b) in built:
                if (d,h)==(day,hour):
                    has[b]=has.get(b,0)+1
                    beds+=BEDS.get(b,0)
                    if b=="canteen": canteen_ok=True
            # 생산 (창고 상한: 나무 · 돌 60, 판자 · 벽돌 30)
            res["wood"]=min(60,res["wood"]+J.get("chop",0)*CHOP)
            res["stone"]=min(60,res["stone"]+J.get("mine",0)*MINE)
            if has.get("lumber_yard"):
                n=min(J.get("lumber",0)*PLANK, res["wood"]/2); res["wood"]-=2*n; res["plank"]+=n
            if has.get("quarry"):
                n=min(J.get("quarry",0)*BRICK, res["stone"]/2); res["stone"]-=2*n; res["brick"]+=n
            if has.get("garden"):
                garden_prog+=60
                if garden_prog>=780: ing["grain"]+=5*min(J.get("garden",0),2*has.get("garden",0)); garden_prog-=780
            if has.get("fishing_hut"): ing["fish"]+=J.get("fish",0)*FISH
            if has.get("repair_lodge"): ing["meat"]+=J.get("lodge",0)*MEAT
            if J.get("bush") and bush>0:
                n=min(bush,3); ing["fruit"]+=3*n; bush-=n; bush_back=day+2
            if bush==0 and bush_back and day>=bush_back: bush=6
            if canteen_ok:
                for _ in range(2):
                    if ing["meat"]>=1: ing["meat"]-=1; stock["meat"]+=1
                    elif ing["fish"]>=1: ing["fish"]-=1; stock["fish"]+=1
                    elif ing["grain"]>=1: ing["grain"]-=1; stock["porridge"]+=2
        # 먹기
        allp=people+kids
        for i,s in enumerate(allp):
            s-=2 if awake else 1
            if awake and s<EAT_AT:
                best=max((k for k in stock if stock[k]>=1),key=lambda k:DISH[k],default=None)
                if best: stock[best]-=1; s+=DISH[best]
                elif ing["fruit"]>=1: ing["fruit"]-=1; s+=15
            s=max(0,min(100,s))
            if i<len(people): people[i]=s
            else: kids[i-len(people)]=s
        if hour in (6,10,14,18,22):
            series.append({"t":f"{day}일 {hour:02d}시","wood":round(res["wood"]),"stone":round(res["stone"]),
              "plank":round(res["plank"]),"brick":round(res["brick"]),"food":round(sum(stock.values())+ing["fruit"]),
              "pop":len(people)+len(kids),"beds":beds,"sat":round(sum(people)/len(people))})
    # 밤: 아이 (짝 맞는 집 수 × 0.8, 대략)
    pairs=min(couples_by_beds(beds-0), len(people)//2)
    houses_kids=has.get("repair_house",0)+has.get("house",0)+1  # 시작 움막 포함, 공동숙소 제외
    kids+=[50.0]*round(min(houses_kids,pairs)*0.8)
print(json.dumps({"series":series,"timeline":timeline,"left":{k:round(v) for k,v in res.items()},"pending":pending,"rates":{"chop":round(CHOP,2),"mine":round(MINE,2)}},ensure_ascii=False,indent=0))
