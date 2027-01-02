from b4 import *;from mk import mk
S={}
for l in (2,3):
    for v,n in enumerate(('house','house_b','house_c')): S[f'{n}_{l}']=lambda v=v,l=l:house_up(v,l)
    for n,f in dict(hovel=hovel_up,dormitory=dorm,canteen=canteen_up,tax_office=tax_up,smithy=smithy_up,brick_kiln=kiln_up,farm=farm_up,training_yard=yard_up,shop=shop_up,lumber_yard=lumber_up,sawmill=sawmill_up,quarry=quarry_up,fishing_hut=fish_up,herb_hut=herb_up,well=well_up).items(): S[f'{n}_{l}']=lambda f=f,l=l:f(l)
for l in (1,2,3):
    for n,f in dict(smokehouse=smoke_,gallows=gallows).items(): S[n+('' if l==1 else f'_{l}')]=lambda f=f,l=l:f(l)
if __name__=='__main__':
    import traceback
    k=sorted(S);G={}
    for a in k:
        try: S[a]();G[a]=S[a]
        except Exception as e: print(a,repr(e));traceback.print_exc(limit=-2)
    k=list(G);h=len(k)//2
    mk({a:G[a] for a in k[:h]},'/tmp/w/sh/a.png');mk({a:G[a] for a in k[h:]},'/tmp/w/sh/b.png')
