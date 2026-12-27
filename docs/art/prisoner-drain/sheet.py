# 34장을 그려 한 장으로 붙임: python3 sheet.py 나갈파일.png  (한 장 576×240, 가로 6장, 1 ~ 2분)
import sys, os
from multiprocessing import Pool
from seq import *
if __name__=='__main__':
    S_=[s for _,p in PARTS for s in p]
    with Pool(4) as p: fr=p.map(draw,S_,chunksize=1)
    i=[0,5,9,12,17,20,24,28,30]; P=palette([fr[j] for j in i if j<len(fr)]); fr=[snapP(f,P) for f in fr]
    n=0
    for nm,p in PARTS: print(nm,n,len(p)); n+=len(p)
    rows=-(-n//6); O=np.zeros((rows*H,6*W,3),np.uint8)
    for j,f in enumerate(fr): O[j//6*H:j//6*H+H,j%6*W:j%6*W+W]=f
    Image.fromarray(O).save(sys.argv[1]); print(O.shape,os.path.getsize(sys.argv[1]))
