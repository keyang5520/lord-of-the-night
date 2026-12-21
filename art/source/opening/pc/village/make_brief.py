import json, math, random
W,H=320,180
def P(pts): return [[round(x/W,4),round(y/H,4)] for x,y in pts]
shapes=[]; add=lambda **k: shapes.append(k)
add(id="sky",plane="sky",box=[0,0,1,0.76],tone="#e0906a",form="flat")
add(id="sky2",plane="sky",box=[0,0,1,0.42],tone="#b87a8a",form="flat")
add(id="sky3",plane="sky",box=[0,0,1,0.2],tone="#5a6290",form="flat")
add(id="sun",plane="sky",outline=P([(266+12*math.cos(a/20*2*math.pi),98+12*math.sin(a/20*2*math.pi)) for a in range(20)]),tone="#ffe0a0",role="light",emis=110)
add(id="hills",plane="far",outline=P([(0,112),(60,100),(130,108),(200,98),(260,110),(320,102),(320,136),(0,136)]),tone="#6a7a6a",form="relief")
add(id="field",plane="mid",box=[0,128/H,1,52/H],tone="#4e6a38",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
add(id="path",plane="mid",outline=P([(152,136),(168,136),(200,180),(130,180)]),tone="#8a7050",form={"kind":"plane","pitch":70,"horizon":0.5},pattern="clumps")
# manor house: two storeys, red roof, chimney
wall="#8a7a6c"
add(id="manor",plane="mid",box=[120/W,84/H,80/W,52/H],tone=wall,form="flat",pattern={"kind":"courses","cell":0.02})
add(id="roof",plane="mid",outline=P([(112,86),(208,86),(186,56),(134,56)]),tone="#7a2a24",form={"kind":"plane","pitch":40},pattern={"kind":"tiles","cell":0.025})
add(id="chimney",plane="mid",box=[176/W,46/H,8/W,16/H],tone="#6a5a50",form="flat",pattern={"kind":"courses","cell":0.02})
add(id="door",plane="mid",outline=P([(153,136),(153,114),(160,108),(167,114),(167,136)]),tone="#120c0c",form="flat",role="opening")
add(id="doorleaf",plane="mid",box=[167/W,112/H,4/W,24/H],tone="#5a3a24",form="flat",pattern={"kind":"boards","cell":0.015})
for i,(x,y) in enumerate([(130,96),(182,96),(130,116),(182,116),(156,94)]):
    add(id=f"win{i}",plane="mid",box=[x/W,y/H,9/W,10/H],tone="#2a2228",form="flat",group="win")
# sebas beside door
add(id="sebas",plane="mid",outline=P([(142,136),(142,122),(143,119),(147,119),(148,122),(148,136)]),tone="#16121a",form="flat")
add(id="sebhead",plane="mid",outline=P([(143,119),(143,114),(147,114),(147,119)]),tone="#e0d4c4",form={"kind":"round","of":"sphere"})
add(id="collar",plane="mid",box=[143/W,119/H,4/W,2/H],tone="#f0f0f0",form="flat")
# huts with thatched roofs
r=random.Random(4)
for i,(x,y,w) in enumerate([(40,124,30),(76,130,26),(226,126,30)]):
    add(id=f"hut{i}",plane="mid",box=[x/W,(y-16)/H,w/W,16/H],tone="#8a6e4c",form="flat",pattern={"kind":"boards","cell":0.02},group="hut")
    add(id=f"thatch{i}",plane="mid",outline=P([(x-5,y-15),(x+w+5,y-15),(x+w/2,y-30)]),tone="#b09050",form={"kind":"plane","pitch":35},pattern="streaks",group="thatch")
    add(id=f"hdoor{i}",plane="mid",box=[(x+w/2-3)/W,(y-10)/H,6/W,10/H],tone="#2a1c14",form="flat",group="hdoor")
# well right
add(id="well",plane="play",box=[246/W,148/H,18/W,10/H],tone="#7a7a80",form={"kind":"round","of":"cylinder"},pattern={"kind":"courses","cell":0.02})
add(id="wpostL",plane="play",box=[247/W,134/H,2/W,14/H],tone="#5a3a24",form="flat",group="post")
add(id="wpostR",plane="play",box=[261/W,134/H,2/W,14/H],tone="#5a3a24",form="flat",group="post")
add(id="wroof",plane="play",outline=P([(243,136),(267,136),(255,128)]),tone="#6a2a24",form="flat")
# storehouse left
add(id="store",plane="play",box=[10/W,140/H,34/W,22/H],tone="#7a6046",form="flat",pattern={"kind":"boards","cell":0.02})
add(id="storeroof",plane="play",outline=P([(6,141),(48,141),(40,132),(14,132)]),tone="#5a4030",form={"kind":"plane","pitch":40},pattern="streaks")
# carriage stopped bottom right
add(id="coach",plane="play",outline=P([(268,170),(268,152),(271,148),(300,148),(303,152),(303,170)]),tone="#3a1c1e",form="flat",pattern={"kind":"boards","cell":0.015})
for wx in (274,297):
    add(id=f"cw{wx}",plane="play",outline=P([(wx+5*math.cos(a/12*2*math.pi),171+5*math.sin(a/12*2*math.pi)) for a in range(12)]),tone="#20140e",form={"kind":"round","of":"sphere"},group="wheel")
# fore: grass tufts / a tree at left edge
add(id="foreL",plane="fore",outline=P([(0,0),(18,0),(26,20),(16,34),(28,52),(14,70),(20,96),(8,120),(0,124)]),tone="#2a3020",form="relief",edge={"kind":"scallop","amp":0.02,"cell":0.04})
add(id="foreG",plane="fore",outline=P([(0,174),(40,170),(90,176),(140,172),(200,176),(260,172),(320,175),(320,180),(0,180)]),tone="#2a3a1e",form="relief",edge={"kind":"scallop","amp":0.01,"cell":0.02})
brief={"size":[W,H],"scene":[1,1],"planes":["mid","far"],"backdrop":True,"shapes":shapes,
 "light":{"key":{"azimuth":10,"elevation":20,"behind":False,"color":"#ffc890","intensity":1.0},
  "fill":{"near":0.42,"far":0.55},"haze":{"color":"#e0a890","from":0.15,"to":0.6},
  "lamps":[],"mirrors":[]},
 "motion":[],"regions":[{"name":"manor","box":[120/W,84/H,80/W,52/H],"shape":"manor"}]}
json.dump(brief,open("brief.json","w"),indent=1)
