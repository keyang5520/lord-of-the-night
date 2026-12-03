HM1,HM2,HM3,AT2,AT3,BA2,BA3=2.0,1.7,1.4,19,25,26,32
# 지역별 전투 난이도 (뺄셈 방어 공식, 파티 5명, 평균 행동 2번/라운드)
def hit(atk,mult,df): raw=atk*mult; return max(raw-df, raw*0.2)
R={1:dict(L=3,gear=(3,1),en=dict(n=3,hp=95*HM1,atk=14,df=1.5)),
   2:dict(L=7,gear=(6+2,2),en=dict(n=3.5,hp=180*HM2,atk=AT2,df=4.5)),
   3:dict(L=11,gear=(10+3,3),en=dict(n=4,hp=250*HM3,atk=AT3,df=7))}
B={1:dict(hp=800,atk=20,df=4,ap=3,adds=2,addhp=75,addatk=12),
   2:dict(hp=1500,atk=BA2,df=6,ap=3,adds=2,addhp=150,addatk=21),
   3:dict(hp=2600,atk=BA3,df=10,ap=4,adds=2,addhp=230,addatk=28)}
for r,c in R.items():
    L=c['L']; ga,ar=c['gear']; e=c['en']
    lord_atk=20+2*(L-1)+ga; comp_atk=15+1.5*(L-1)+ga
    party=[lord_atk]+[comp_atk]*4
    dmg=sum(2*hit(a,1.15,e['df']) for a in party)
    php=150+12*(L-1)+ (100+8*(L-1))*4
    pdef=(3+(L-1)/2+ar + 4*(2+(L-1)/3+ar))/5
    tot=e['n']*e['hp']; rounds=tot/dmg
    edmg=e['n']*0.6*2*hit(e['atk'],1.1,pdef)   # 평균 60%가 살아 있음
    lost=edmg*rounds
    print(f"[{r}단계 일반 Lv{L}] 파티 딜/라운드 {dmg:.0f} · 적 HP {tot:.0f} → {rounds:.1f}라운드 · 받는 피해 {lost:.0f} ({lost/php*100:.0f}% of 파티 HP {php})")
    b=B[r]; tot=b['hp']+b['adds']*b['addhp']
    bdmg=sum(2*hit(a,1.15,b['df']) for a in party)*0.85
    rounds=tot/bdmg
    bed=(b['ap']*hit(b['atk'],1.2,pdef)+b['adds']*0.5*2*hit(b['addatk'],1.1,pdef))
    print(f"   보스: HP {tot} → {rounds:.1f}라운드 · 받는 피해 {bed*rounds:.0f} ({bed*rounds/php*100:.0f}%)")
