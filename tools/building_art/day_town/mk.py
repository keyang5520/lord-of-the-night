import sys,os
from sheet import sheet
import importlib
def mk(spec,out,light=False):
    os.makedirs('/tmp/w/n3',exist_ok=True);F=[]
    for n,f in spec.items():
        c=f();c.im().save(f'/tmp/w/n3/{n}.png');F.append(f'/tmp/w/n3/{n}.png')
    sheet(F,out,3,1500)
