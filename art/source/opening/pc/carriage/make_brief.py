import json, math, random
W,H=320,180
def P(pts): return [[round(x/W,4),round(y/H,4)] for x,y in pts]
shapes=[]; add=lambda **k: shapes.append(k)
add(id="sky",plane="sky",box=[0,0,1,0.8],tone="#141a34",form="flat")
# distant fire glow on left horizon
add(id="glow",plane="far",outline=P([(0,70),(30,74),(60,84),(90,98),(110,112),(0,112)]),tone="#6a2418",form="flat",unlit=True)
import math as m
outer=[(262+12*m.cos(t),34+12*m.sin(t)) for t in [m.pi*0.35+i*(m.pi*1.3)/12 for i in range(13)]]
inner=[(267+10*m.cos(t),31+10*m.sin(t)) for t in [m.pi*1.65-i*(m.pi*1.3)/12 for i in range(13)]]
add(id="moon",plane="sky",outline=P(outer+inner),tone="#e8e4d0",role="light",emis=100)
r0=random.Random(9)
for i in range(12):
    add(id=f"star{i}",plane="sky",box=[r0.uniform(0.15,0.95),r0.uniform(0.03,0.4),1/W,1/H],tone="#c8ccf0",role="light",emis=90,group="star")
# hills far
add(id="hills",plane="far",outline=P([(0,112),(50,100),(110,108),(170,96),(240,104),(320,94),(320,140),(0,140)]),tone="#1c2034",form="relief")
# pine line mid
r=random.Random(5); pts=[(0,140)]; x=0
while x<320:
    h=r.uniform(18,34); w=r.uniform(10,16)
    pts+=[(x,124),(x+w/2,124-h),(x+w,124)]; x+=w*0.8
pts+=[(320,124),(320,140)]
add(id="pines",plane="mid",outline=P(pts),tone="#10142a",form="relief",edge={"kind":"scallop","amp":0.01,"cell":0.03})
# road
add(id="road",plane="play",box=[0,138/H,1,42/H],tone="#3a2e2a",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
add(id="verge",plane="play",box=[0,134/H,1,6/H],tone="#1a1c20",form="relief")
cx=118
# carriage body
body=[(cx,138),(cx,112),(cx+4,106),(cx+50,106),(cx+54,112),(cx+54,138)]
add(id="coach",plane="play",outline=P(body),tone="#2a1416",form={"kind":"round","of":"cylinderX"},pattern={"kind":"boards","cell":0.02})
add(id="roof",plane="play",outline=P([(cx-3,108),(cx+2,102),(cx+52,102),(cx+57,108)]),tone="#140a0c",form="flat")
add(id="win",plane="play",box=[(cx+8)/W,114/H,12/W,10/H],tone="#ffb050",role="light",emis=115)
add(id="win2",plane="play",box=[(cx+32)/W,114/H,12/W,10/H],tone="#3a2428",form="flat")
add(id="trim",plane="play",box=[cx/W,128/H,54/W,2/H],tone="#a08040",form="flat")
for wx in (cx+10,cx+44):
    add(id=f"wheel{wx}",plane="play",outline=P([(wx+9*math.cos(a/14*2*math.pi),140+9*math.sin(a/14*2*math.pi)) for a in range(14)]),tone="#20140e",form={"kind":"round","of":"sphere"},group="wheel")
    add(id=f"hub{wx}",plane="play",box=[(wx-1.5)/W,138.5/H,3/W,3/H],tone="#a08040",form="flat",group="hub")
# coachman seat and driver (Sebas): tall thin, white hair
add(id="seat",plane="play",box=[(cx+54)/W,108/H,10/W,5/H],tone="#140a0c",form="flat")
add(id="sebas",plane="play",outline=P([(cx+56,110),(cx+56,98),(cx+57,95),(cx+61,95),(cx+62,98),(cx+63,110)]),tone="#16121a",form="flat")
add(id="hair",plane="play",outline=P([(cx+56.5,95),(cx+57,90),(cx+61,90),(cx+61.5,95)]),tone="#d8d4cc",form={"kind":"round","of":"sphere"})
add(id="reins",plane="play",outline=P([(cx+62,102),(cx+92,114),(cx+92,115),(cx+62,103)]),tone="#6a5040",form="flat")
add(id="lamp",plane="play",box=[(cx+52)/W,98/H,3/W,4/H],tone="#ffc060",role="light",emis=120)
# two horses galloping right
def horse(x,y,ph):
    return [(x,y),(x+2,y-8),(x+8,y-12),(x+22,y-12),(x+26,y-16),(x+30,y-24),(x+35,y-22),(x+34,y-18),(x+30,y-14),(x+30,y-6),
            (x+33+ph,y+8),(x+31+ph,y+8),(x+26,y-2),(x+20,y),(x+12,y),(x+6,y+8-ph),(x+4,y+8-ph),(x+4,y),(x-2,y+6),(x-4,y+5)]
for i,hx in enumerate((cx+66,cx+96)):
    add(id=f"horse{i}",plane="play",outline=P(horse(hx,130,3 if i else -2)),tone="#141014",form={"kind":"round","of":"cylinderX"},group="horse")
# fore: roadside trees passing, dark blur
add(id="foreL",plane="fore",outline=P([(0,30),(16,60),(10,64),(24,100),(16,104),(30,180),(0,180)]),tone="#06060c",form="relief",edge={"kind":"scallop","amp":0.015,"cell":0.04})
add(id="foreR",plane="fore",outline=P([(320,150),(300,160),(296,180),(320,180)]),tone="#06060c",form="relief")
brief={"size":[W,H],"scene":[1,1],"planes":["mid","far"],"backdrop":True,"shapes":shapes,
 "light":{"key":{"azimuth":60,"elevation":40,"behind":True,"color":"#9aa8e0","intensity":0.8},
  "fill":{"near":0.3,"far":0.42},"haze":{"color":"#2a3050","from":0.2,"to":0.6},
  "lamps":[{"x":(cx+14)/W,"y":119/H,"radius":0.12,"color":"#ffb050","plane":"play"},{"x":(cx+53)/W,"y":100/H,"radius":0.12,"color":"#ffc060","plane":"play"},{"x":0.08,"y":0.58,"radius":0.4,"color":"#c04820","plane":"far"}],"mirrors":[]},
 "motion":[],"regions":[{"name":"coach","box":[cx/W,106/H,54/W,32/H],"shape":"coach"}]}
json.dump(brief,open("brief.json","w"),indent=1)
