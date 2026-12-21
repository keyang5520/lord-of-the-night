import json, math, random
random.seed(3)
W,H=320,180
def P(pts): return [[round(x/W,4),round(y/H,4)] for x,y in pts]
def crenel(x0,x1,ytop,step=6,merl=4,depth=4):
    pts=[]; x=x0
    while x<x1:
        pts+= [(x,ytop),(x+merl,ytop),(x+merl,ytop+depth),(min(x+step,x1),ytop+depth)]
        x+=step
    return pts
shapes=[]
add=lambda **k: shapes.append(k)
add(id="sky",plane="sky",box=[0,0,1,0.84],tone="#2a0c1c",form="flat")
# far hills
add(id="hills",plane="far",outline=P([(0,128),(40,116),(90,122),(150,112),(220,120),(270,110),(320,116),(320,152),(0,152)]),tone="#24141c",form="relief")
# smoke column (big, billowing)
sm=[]
for i in range(24):
    a=math.pi*2*i/24; r=1+0.25*math.sin(i*2.7)
    sm.append((160+math.cos(a)*70*r, 34+math.sin(a)*26*r))
add(id="smoke",plane="far",outline=P(sm),tone="#2a1c22",form="relief",edge={"kind":"scallop","amp":0.03,"cell":0.07})
stone="#363040"
# keep body with crenellated top
keep=[(118,152)]+[(118,66)]+crenel(118,202,62)+[(202,66),(202,152)]
add(id="keep",plane="mid",outline=P(keep),tone=stone,form="relief",pattern={"kind":"courses","cell":0.028},edge={"kind":"chip","amp":0.008,"cell":0.03})
for side,x in (("L",94),("R",202)):
    t=[(x,152),(x,78)]+crenel(x,x+24,74,6,4,4)+[(x+24,78),(x+24,152)]
    add(id="tower"+side,plane="mid",outline=P(t),tone="#302a38",form={"kind":"round","of":"cylinder"},pattern={"kind":"courses","cell":0.028})
    # conical roof collapsed? broken top
spire=[(146,66),(146,36)]+crenel(146,174,32,7,4,4)+[(174,36),(174,66)]
add(id="spire",plane="mid",outline=P(spire),tone="#342e3c",form={"kind":"round","of":"cylinder"},pattern={"kind":"courses","cell":0.028})
# gate arch (broken open)
gate=[(149,152),(149,128)]+[(160+11*math.cos(math.pi*(1-i/8)),128-11*math.sin(math.pi*(1-i/8))) for i in range(9)]+[(171,152)]
add(id="gate",plane="mid",outline=P(gate),tone="#ff8a30",role="light",emis=95)
# windows (arched slits)
for i,(x,y) in enumerate([(130,82),(150,80),(170,80),(188,84),(104,98),(212,98),(158,46)]):
    add(id=f"win{i}",plane="mid",box=[x/W,y/H,4/W,8/H],tone="#ffa040",role="light",emis=115)
# flames: tongues
def flame(cx,base,w,h,seed):
    r=random.Random(seed); pts=[(cx-w/2,base)]
    n=5
    for k in range(n):
        x0=cx-w/2+w*k/n; x1=cx-w/2+w*(k+1)/n
        tip=h*(0.55+0.45*r.random())*(1-abs((k+0.5)/n-0.5))
        pts+=[((x0+x1)/2+r.uniform(-1.5,1.5),base-tip),(x1,base-h*0.15)]
    pts.append((cx+w/2,base)); return pts
for i,(cx,base,w,h) in enumerate([(106,76,26,26),(214,76,26,24),(160,34,30,30),(128,64,16,14),(192,64,16,12)]):
    add(id=f"fire{i}",plane="mid",outline=P(flame(cx,base,w,h,i)),tone="#ff6a1a",role="light",emis=125)
    add(id=f"core{i}",plane="mid",outline=P(flame(cx,base,w*0.5,h*0.55,i+10)),tone="#ffc040",role="light",emis=130)
# ground
add(id="ground",plane="play",box=[0,0.84,1,0.16],tone="#22181c",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
# road to gate
add(id="road",plane="play",outline=P([(150,151),(170,151),(196,180),(124,180)]),tone="#3a2c28",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
# knights: silhouettes with spears
for n in range(6):
    kx=224+n*11-(n%2)*4; ky=152+(n%2)*6
    body=[(kx,ky),(kx,ky-12),(kx+1,ky-15),(kx+1,ky-19),(kx+2,ky-21),(kx+5,ky-21),(kx+6,ky-19),(kx+6,ky-15),(kx+7,ky-12),(kx+7,ky),(kx+5,ky),(kx+4,ky-5),(kx+3,ky-5),(kx+2,ky)]
    add(id=f"knight{n}",plane="play",outline=P(body),tone="#d0d8ea",form={"kind":"round","of":"cylinder"},group="knight")
    add(id=f"spear{n}",plane="play",outline=P([(kx-2,ky+1),(kx-1,ky+1),(kx-4,ky-34),(kx-5,ky-34)]),tone="#6a5a48",form="flat",group="spear")
    add(id=f"tip{n}",plane="play",outline=P([(kx-5,ky-34),(kx-4,ky-34),(kx-4.5,ky-39)]),tone="#d8dce8",form="flat",group="tip")
# knight in gate, back view, red cape
add(id="gk",plane="mid",outline=P([(156,151),(156,138),(157,135),(157,129),(158,127),(162,127),(163,129),(163,135),(164,138),(164,151)]),tone="#c8ccd8",form={"kind":"round","of":"cylinder"})
add(id="cape",plane="mid",outline=P([(156,136),(164,136),(165,150),(155,150)]),tone="#7a1418",form="flat")
add(id="gspear",plane="mid",outline=P([(166,151),(167,151),(170,113),(169,113)]),tone="#d8dce8",form="flat")
# guide with lantern on the back path
add(id="guide",plane="play",outline=P([(62,152),(62,140),(63,136),(64,132),(67,131),(69,133),(69,140),(70,152)]),tone="#0c080c",form="flat")
add(id="lantern",plane="play",box=[72/W,138/H,3/W,4/H],tone="#ffc060",role="light",emis=120)
# fore trees left
tl=[(0,20),(14,30),(10,38),(26,52),(18,58),(34,78),(24,84),(40,110),(30,116),(46,150),(38,156),(52,180),(0,180)]
add(id="treesL",plane="fore",outline=P(tl),tone="#120a10",form="relief",edge={"kind":"scallop","amp":0.015,"cell":0.04})
tr=[(320,60),(306,74),(312,80),(296,104),(304,108),(290,140),(298,146),(284,180),(320,180)]
add(id="treesR",plane="fore",outline=P(tr),tone="#120a10",form="relief",edge={"kind":"scallop","amp":0.015,"cell":0.04})
brief={"size":[W,H],"scene":[1,1],"planes":["mid","far"],"backdrop":True,"shapes":shapes,
 "light":{"key":{"azimuth":90,"elevation":35,"behind":True,"color":"#ff7a3a","intensity":0.9},
  "fill":{"near":0.32,"far":0.42},"haze":{"color":"#5a2028","from":0.2,"to":0.6},
  "lamps":[{"x":0.5,"y":0.3,"radius":0.45,"color":"#ff8030","plane":"mid"},{"x":0.5,"y":0.78,"radius":0.25,"color":"#ff9a40","plane":"mid"},{"x":0.23,"y":0.78,"radius":0.1,"color":"#ffc060","plane":"play"}],"mirrors":[]},
 "motion":[],
 "regions":[{"name":"keep","box":[118/W,66/H,84/W,86/H],"shape":"keep"}]}
json.dump(brief,open("brief.json","w"),indent=1)
