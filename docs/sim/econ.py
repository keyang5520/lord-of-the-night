# 1막 32일 경제·성장 시뮬레이션 (문서 수치 그대로)
import math
def region(d): return 1 if d<=8 else (2 if d<=16 else 3)
battles=lambda d: 2 if d<=3 else 6
enemies=lambda d: 1.5 if d<=3 else {1:3,2:3.5,3:4}[region(d)]
blood_per={1:12,2:22,3:35}; exp_per={1:10,2:18,3:28}; gold_per={1:5,2:10,3:15}
lost_people={1:2,2:4,3:1.5}

def run(exp_k=20, blood_scale=1.0, verbose=False):
    pop=10; gold=50; blood=0; food=20; mat=40
    exp=0; lvl=1; cum_need=lambda L: exp_k*L*(L-1)//2
    vaults=0; houses=1; lodges=0; farms=0; works=0; taxes=0
    log=[]
    for d in range(1,33):
        r=region(d)
        nb=battles(d); ne=nb*enemies(d)
        # 밤
        b=ne*blood_per[r]*blood_scale; g=ne*gold_per[r]+ (30 if d>3 else 10)
        e=ne*exp_per[r]; meat=ne*(0.5 if r==1 else 0.25)
        m=9+(3 if r>1 else 0)
        exp+=e
        while lvl<15 and exp>=cum_need(lvl+1): lvl+=1
        cap=50+100*vaults
        blood=min(cap,blood+b); gold+=g; food+=meat*3; mat+=m
        new=lost_people[r]+(7 if d==15 else 0)
        # 낮
        pop_cap=10+10*houses
        pop=min(pop_cap,pop+2+new)
        gold+=pop*1 if taxes else 0
        if vaults: blood=min(cap,blood+2*pop//10)
        food+=10*lodges+15*farms - (pop+5)
        mat+=10*works
        # 짓기 (단순 규칙)
        def build(cg,cm):
            nonlocal gold,mat
            if gold>=cg and mat>=cm: gold-=cg; mat-=cm; return True
            return False
        if not taxes and build(0,25): taxes=1
        if not vaults and build(10,30): vaults=1
        if lodges<1 and build(0,15): lodges+=1
        if pop>=pop_cap-4: 
            if build(0,10): houses+=1
        if r>=2 and farms<2 and build(0,20): farms+=1
        if r>=2 and works<2 and build(10,10): works+=1
        if r>=2 and vaults<2 and blood>=cap-10 and build(10,30): vaults+=1
        if r>=3 and vaults<3 and blood>=cap-10 and build(10,30): vaults+=1
        log.append((d,r,round(pop),round(gold),round(blood),cap,round(food),round(mat),lvl,round(exp)))
    return log
if __name__=='__main__':
    import sys
    k=int(sys.argv[1]) if len(sys.argv)>1 else 20
    bs=float(sys.argv[2]) if len(sys.argv)>2 else 1.0
    print("day reg pop gold blood cap food mat lvl exp")
    for row in run(k,bs):
        if row[0] in (1,3,4,6,8,10,12,14,16,20,24,28,32): print(*row)
