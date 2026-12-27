# 컷신 20장을 그림: python3 frames.py 나갈폴더   (1920×1080 jpg, 30초쯤)
import os,sys
os.environ['DARK']='1'
from multiprocessing import Pool
from sebas import butler
from fear import fear
from scream import scream
G1,G2,G3=(700,480),(700,500),(850,470)
F=[(butler,dict(dy=d,seed=40+i%2),G1) for i,d in enumerate((560,300,90,-14))]              # 0 ~ 3 칼을 듦
F+=[(butler,dict(g=g,seed=40+i%2),G1) for i,g in enumerate((.02,.4,.8,None))]               # 4 ~ 7 날의 빛
F+=[(fear,dict(sway=q,o=o,seed=20+i),G2) for i,(q,o) in enumerate((((0,0,0),1),((6,-3,.012),.88),((-5,3,-.01),1.08),((4,4,.006),.94)))]  # 8 ~ 11 겁
F+=[(scream,dict(blood=b,o=o,sway=q,seed=80+i),G3) for i,(b,o,q) in enumerate(((0,.62,(0,14,.03)),(1,1.02,(-6,-8,-.02)),(2,1.06,(6,-4,0)),(3,1.0,(-4,3,-.01)),(3,1.05,(5,-3,.01))))]  # 12 ~ 16 비명
F+=[(scream,dict(blood=3,o=o,limp=l,seed=90+i),G3) for i,(o,l) in enumerate(((.84,.3),(.66,.7),(.58,1)))]  # 17 ~ 19 끊김
def one(i): f,k,g=F[i]; f(**k).out(f'{sys.argv[1]}/{i:02d}.jpg',g)
if __name__=='__main__':
    os.makedirs(sys.argv[1],exist_ok=True); Pool().map(one,range(len(F)),1)
