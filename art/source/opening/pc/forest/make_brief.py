import json, random
W,H=320,180
def P(pts): return [[round(x/W,4),round(y/H,4)] for x,y in pts]
shapes=[]; add=lambda **k: shapes.append(k)
add(id="sky",plane="sky",box=[0,0,1,0.9],tone="#3a4648",form="flat")
def pine(x,base,h,w):
    # tiered conifer silhouette
    pts=[(x-1,base),(x-1,base-h*0.15)]
    tiers=5
    for t in range(tiers):
        y0=base-h*0.15-(h*0.85)*t/tiers; y1=base-h*0.15-(h*0.85)*(t+1)/tiers
        ww=w*(1-t/tiers*0.8)
        pts+=[(x-ww/2,y0),(x-ww*0.3,y1+2)]
    pts.append((x,base-h))
    for t in reversed(range(tiers)):
        y0=base-h*0.15-(h*0.85)*t/tiers; y1=base-h*0.15-(h*0.85)*(t+1)/tiers
        ww=w*(1-t/tiers*0.8)
        pts+=[(x+ww*0.3,y1+2),(x+ww/2,y0)]
    pts+=[(x+1,base-h*0.15),(x+1,base)]
    return pts
rows=[("far",112,(30,58),(10,16),"#5e6c68",9,14,[]),("mid",134,(56,96),(18,30),"#33403e",4,24,[]),("play",172,(120,190),(36,54),"#121a1a",2,0,[-6,30,62,262,296,330])]
for name,base,hr,wr,tone,seed,step,xs in rows:
    r=random.Random(seed); i=0
    if not xs:
        x=-10; xs=[]
        while x<335: xs.append(x); x+=r.uniform(step*0.5,step*1.5)
    for x in xs:
        add(id=f"{name}{i}",plane=name,outline=P(pine(x+r.uniform(-3,3),base+r.uniform(-2,2),r.uniform(*hr),r.uniform(*wr))),tone=tone,form="relief",group=name+"pine",edge={"kind":"wobble","amp":0.008,"cell":0.025})
        i+=1
add(id="farfloor",plane="far",box=[0,108/H,1,8/H],tone="#56635f",form="flat")
add(id="midfloor",plane="mid",box=[0,130/H,1,10/H],tone="#2c3836",form="flat")
# fog bands (translucent-looking pale flats)
add(id="fog1",plane="far",outline=P([(0,104),(80,100),(170,106),(250,98),(320,103),(320,116),(0,116)]),tone="#9aa8a4",form="flat",unlit=True)
add(id="fog2",plane="mid",outline=P([(0,128),(60,124),(150,130),(230,122),(320,127),(320,140),(0,140)]),tone="#7a8884",form="flat",unlit=True)
# road
add(id="road",plane="play",outline=P([(0,160),(320,156),(320,180),(0,180)]),tone="#1c2220",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
# carriage lantern passing on the road (tiny warm light + dark carriage silhouette)
add(id="cart",plane="play",outline=P([(140,164),(140,150),(143,147),(168,147),(171,150),(171,164)]),tone="#0e1010",form="flat")
add(id="lantern",plane="play",box=[172/W,147/H,3/W,4/H],tone="#ffc060",role="light",emis=125)
import math
for wx in (146,164):
    add(id=f"wh{wx}",plane="play",outline=P([(wx+5*math.cos(a/10*2*math.pi),165+5*math.sin(a/10*2*math.pi)) for a in range(10)]),tone="#0a0c0c",form="flat",group="wheel")
add(id="horse",plane="play",outline=P([(176,166),(176,158),(180,155),(190,155),(193,150),(197,148),(199,151),(196,156),(196,166),(194,166),(193,160),(181,160),(180,166)]),tone="#0a0c0c",form="flat")
brief={"size":[W,H],"scene":[1,1],"planes":["mid","far"],"backdrop":True,"shapes":shapes,
 "light":{"key":{"azimuth":100,"elevation":45,"behind":True,"color":"#a8c0c8","intensity":0.6},
  "fill":{"near":0.3,"far":0.5},"haze":{"color":"#7a8a88","from":0.15,"to":0.7},
  "lamps":[{"x":174/W,"y":150/H,"radius":0.22,"color":"#ffb050","plane":"play"}],"mirrors":[]},
 "motion":[],"regions":[]}
json.dump(brief,open("brief.json","w"),indent=1)
