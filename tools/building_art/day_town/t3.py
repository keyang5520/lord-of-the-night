from b3 import *;from mk import mk
S={}
for n,f in dict(carpenter=carp,storehouse=store).items(): S[n]=lambda f=f:f(1);S[n+'_3']=lambda f=f:f(3)
S['hunters_guild']=lambda:guild12(1);S['hunters_guild_2']=lambda:guild12(2)
for n,f in dict(bakery=bakery,mill_body=mill,hunting_lodge=lodge,forager_hut=forager,mine=mine,smelter=smelt,tavern=tavern,bathhouse=bath).items():
    for l in (1,2,3): S[n+('' if l==1 else f'_{l}')]=lambda f=f,l=l:f(l)
for l in (1,2,3): S['mill'+('' if l==1 else f'_{l}')]=lambda l=l:mill(l,True)
if __name__=='__main__':
    k=list(S);mk({a:S[a] for a in k[:15]},'/tmp/w/sh/a.png');mk({a:S[a] for a in k[15:]},'/tmp/w/sh/b.png')
