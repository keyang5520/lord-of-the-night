from lib import *
import os
os.makedirs('/tmp/w/new_mark',exist_ok=True)
def base(block=False):
    c=C(20,23);c.idx(c.rect(9,15,3,7),WOOD,np.where(c.X==9,4,2))
    c.idx(c.ell(10,9,8.5),WOOD,np.where(c.Y<8,4.4,2.6));c.idx(c.ell(10,9,6.8),PLASTER if not block else CLOTHR,4.3-(c.Y>12)*1.);return c
def tool(k,c):
    if k=='axe':
        c.idx(c.line([(7,13),(12,5)],2),WOOD,2);c.idx(c.poly([(9,4),(12,3),(15,6),(14,10),(11,7)]),IRON,np.where(c.X>=14,5,2.4))
    elif k=='pick':
        c.idx(c.line([(7,13),(12,6)],2),WOOD,2);c.idx(c.line([(6,5),(9,4),(12,5),(14,8),(14,11)],2),IRON,2.2);c.idx(c.rect(6,5,2,1)|c.rect(14,11,1,1),IRON,4)
    else:
        c.idx(c.line([(7,13),(11,8)],2),WOOD,2);c.idx(c.poly([(7,5),(11,3),(15,8),(11,10)]),IRON,np.where(c.X+c.Y<15,4,2.2))
for k in('axe','pick','hammer'):
    c=base();tool(k,c);c.finish().im().save(f'/tmp/w/new_mark/{k}.png')
