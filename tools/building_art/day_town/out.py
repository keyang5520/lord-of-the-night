"""모두 그려서 저장: python3 out.py <나올 폴더>  (buildings · lights · objects · fallen · fx.txt)"""
import os,sys,json
from b5 import *
import b2,t3,t4,statue
D=sys.argv[1]
ALLB={**b2.ALL,**t3.S,**t4.S,**B,**{k:v for k,v in statue.S.items()}}
OO={**b2.OBJ,**O}
for d in('buildings','lights','objects','fallen'): os.makedirs(f'{D}/{d}',exist_ok=True)
FX=['canteen','bakery','smelter','brick_kiln','smokehouse','smithy','sawmill']
EX={'smithy':[['smoke',22,2,1.0],['glow',83,93,8.0]],'brick_kiln':[['smoke',35.5,0,1.0],['glow',36,79,6.0]],'sawmill':[['spin',14,72,10.0]]}
L=[];n=0
for k,f in ALLB.items():
    c=f();c.im().save(f'{D}/buildings/{k}.png');n+=1
    if k.startswith('lord_statue'):   # 횃불 · 등불
        a=c.a;c.lt=(a[...,0]>235)&(a[...,1]>95)&(a[...,2]<175)&(a[...,3]>200)&((np.abs(c.X-c.w/2)>28)) if k!='lord_statue' else c.lt&False
    if k.startswith('portal_lit'): c.lt[:]=False
    if c.lt.any() and not k.startswith(('well','fountain')): c.light().save(f'{D}/lights/{k}.png')
    base=k[:-2] if k[-2:] in('_2','_3') else k
    if base in FX:
        seen=[];fx=[x for x in c.fx if x[0]!='smoke' or True]+(EX.get(k,[]))
        if base=='sawmill': fx=[x for x in fx if x[0]=='spin' or k=='sawmill_3']
        if base=='canteen': fx=[x for x in fx if x[0]=='smoke']
        if base=='smithy' and k!='smithy': fx=[x for x in fx if x[0]!='glow' or x[3]==8.0]
        L.append(f'\t"{k}": ['+', '.join(f'["{t}", {x/c.w:.3f}, {(y+c.up)/c.h:.3f}, {r}]' for t,x,y,r in fx)+'],')
for k,f in OO.items(): c=f();(c.im() if k!='wall' else c.im()).save(f'{D}/objects/{k}.png');n+=1
for k,f in F.items(): f().im().save(f'{D}/fallen/{k}.png');n+=1
open(f'{D}/fx.txt','w',encoding='utf-8').write('\n'.join(sorted(L)));print(n,len(os.listdir(D+'/lights')))
