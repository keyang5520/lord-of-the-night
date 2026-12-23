# 밤 지도 도트 아이콘: 글자 그림 → PNG + .aseprite (직접 그림, 외부 그림 없음)
import struct, zlib, os, sys
from PIL import Image
PAL={'.':None,'w':'#fff7e0','s':'#c9bfd8','k':'#150f22','g':'#ffd45a','G':'#c4862a','r':'#ff4d5e','R':'#a8202f',
     'b':'#8a5a34','B':'#54331f','n':'#7ee08a','N':'#2f8a4e','c':'#8fd8ff','C':'#3f7fd0','p':'#c59bff','P':'#6f45b8','o':'#ff9a3c'}
def rgba(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))+(255,)
def glyph(txt,outline=True):
    rows=txt.strip().split('\n'); h=len(rows); w=max(map(len,rows)); n=max(w,h)+2
    n=max(n,16 if max(w,h)<=14 else 20)
    im=Image.new('RGBA',(n,n)); ox,oy=(n-w)//2,(n-h)//2
    for y,row in enumerate(rows):
        for x,ch in enumerate(row):
            if PAL[ch]: im.putpixel((x+ox,y+oy),rgba(PAL[ch]))
    if outline:
        o=im.copy()
        for y in range(n):
            for x in range(n):
                if im.getpixel((x,y))[3]==0 and any(0<=x+a<n and 0<=y+b<n and im.getpixel((x+a,y+b))[3] for a,b in ((1,0),(-1,0),(0,1),(0,-1))):
                    o.putpixel((x,y),rgba(PAL['k']))
        im=o
    return im
G={}
G['battle']='''
ww..........ww
www........www
wwws......swww
.wwws....swww.
..wwws..swww..
...wwwsswww...
....wwwwww....
.....wwww.....
....wwwwww....
.g.wwws.swww.g
..ggws....wggG
..bgg.....ggb.
.bB.GG...GG.Bb
bB..........Bb
'''
G['elite']='''
....wwwwww....
..wwwwwwwwww..
.wwwwwwwwwwww.
.wwwwwwwwwwwws
.ww...ww...wws
.ww.r.ww.r.wws
.ww...ww...wws
.wwwwwkkwwwwws
..wwwwkkwwwws.
...wwwwwwwws..
...wkwkwkwks..
...wkwkwkwks..
....ssssss....
'''
G['gather']='''
.........nnnn.
.......nnnnnnn
.....nnnnnnnNn
....nnnnnnNNnn
...nnnnnNNnnnn
...nnnNNnnnnn.
...nNNnnnnnn..
...NNnnnnn....
..bN.nnn......
.bb...........
bb............
b.............
'''
G['treasure']='''
..bbbbbbbbbb..
.bgbbbbbbbbgb.
bbgbbbbbbbbgbb
bbgbbbbbbbbgbb
GGgGGGggGGGgGG
BBgBBgwwgBBgBB
bbgbbgkkgbbgbb
bbgbbbggbbbgbb
bbgbbbbbbbbgbb
BBGBBBBBBBBGBB
'''
G['mystery']='''
...wwwwww...
..wwwwwwww..
.www....www.
.ww.....www.
........www.
.......www..
.....wwww...
....www.....
....www.....
............
....www.....
....www.....
'''
G['people']='''
....wwww....
...wwwwww...
...wwwwww...
...wwwwww...
....wwww....
.....ss.....
..wwwwwwww..
.wwwwwwwwww.
wwwwwwwwwwww
wwwwwwwwwwww
wwwwwwwwwwww
'''
G['patrol']='''
ssssssssssss
swwwwwggwwws
swwwwwggwwws
swwggggggwws
swwggggggwws
swwwwwggwwws
.swwwwggwws.
.swwwwggwws.
..swwwwwws..
...swwwws...
.....ss.....
'''
G['rest']='''
......o.......
.....oo.......
.....ooo..o...
..o.oogoo.oo..
..ooooggoooo..
.oooggggggoo..
.ooggwwwggooo.
.ooggwwwwggoo.
..ooggwwggoo..
...ooooooo....
.bb........bb.
..BbbbbbbbbB..
..bbBBBBBBbb..
.bB........Bb.
'''
G['ruin']='''
..ss..........
.wwwws...ws...
.wwwwwsswwws..
..wswsw.sws...
..wswsw.......
..wswsw....ws.
..wswsw...wws.
..wswsw...wws.
..wswsw...wws.
.wwwwwww..wws.
sssssssssssssss
'''
G['church']='''
.....gg.....
.....gg.....
...gggggg...
.....gg.....
....wwww....
...wwwwww...
..wwwwwwww..
.swwwwwwwws.
..wwwwwwww..
..wwwkkwww..
..wwkkkkww..
..wwkkkkww..
'''
G['side']='''
......gg......
......gg......
.....gggg.....
.....gwgg.....
gggggwwggggggg
.gggwwggggggg.
..gggggggggg..
...gggggggg...
...gggggggG...
..gggG..GggG..
..ggG....Ggg..
.gG........Gg.
'''
G['done']='''
............nn
...........nnn
..........nnn.
.........nnn..
nn......nnn...
nnn....nnn....
.nnn..nnn.....
..nnnnnn......
...nnnn.......
....nn........
'''
G['base']='''
....pppppp....
..ppPPPPPPpp..
.pPPppppppPPp.
.pPpPPPPPPpPp.
pPpPppppppPpPp
pPpPpwwwwpPpPp
pPpPpwwwwpPpPp
pPpPpwwwwpPpPp
pPpPpwwwwpPpPp
pPpPpwwwwpPpPp
ssssssssssssss
ssssssssssssss
'''
G['wolf']='''
.w..............w.
.ww............ww.
.wsw..........wsw.
.wsswwwwwwwwwwssw.
.wwwwwwwwwwwwwwww.
..wwwwwwwwwwwwww..
..wwkkwwwwwwkkww..
.wwwkrwwwwwwrkwww.
wwwwwwwwwwwwwwwwww
.swwwwwwsswwwwwws.
..swwwwwsswwwwws..
...swwwwwwwwwws...
.....wwwkkwww.....
......wwkkww......
.......wwww.......
'''
G['helm']='''
.......rr.......
......rrrr......
.....rrRRrr.....
.....ssssss.....
...sswwwwwwss...
..swwwwwwwwwws..
..swwwwggwwwws..
..swkkkggkkkws..
..swkkkggkkkws..
..swwwwggwwwws..
..swwkwggwkwws..
..swwkwggwkwws..
...swkwggwkws...
....ssssssss....
'''
G['mitre']='''
.......gg.......
......wggw......
.....wwggww.....
....wwwggwww....
...wwwwggwwww...
..wwwwwggwwwww..
..wggggggggggw..
..wggggggggggw..
..wwwwwggwwwww..
..wwwwwggwwwww..
..wwwwwggwwwww..
..GGGGGGGGGGGG..
..PP........PP..
..PP........PP..
'''
G['hammer']='''
..ssssssssss....
.swwwwwwwwwwsss.
.swwwwwwwwwwwws.
.swwwwwwwwwwwws.
.swwwwwwwwwwsss.
..ssssbbssss....
......bbB.......
......bbB.......
......bbB.......
......bbB.......
......bbB.......
......GgG.......
'''
G['crown']='''
g...gg...g
gg.gggg.gg
ggggrrgggg
gggggggggg
GGGGGGGGGG
'''
G['drop']='''
....rr....
....rr....
...rrrr...
..rrrrrr..
.rrwrrrrr.
.rwwrrrrr.
.rwrrrrrR.
.rrrrrrRR.
..rrrRRR..
'''
G['bag']='''
....bbbb....
...b....b...
..bbbbbbbb..
.bbbbbbbbbb.
.bBBBBBBBBb.
.bbbbggbbbb.
.bbbbggbbbb.
.bbbbbbbbbb.
..BBBBBBBB..
'''
G['moon']='''
....gggg....
..ggg.......
.ggg........
.gg.........
gggg........
ggg.........
ggg.........
gggg........
.gggg.....g.
.ggggg...gg.
..gggggggg..
....gggg....
'''
G['sunrise']='''
.....gg.....
.g...gg...g.
..g......g..
....oooo....
gg.oggggo.gg
..oggggggo..
..ogwwwwgo..
oooooooooooo
.GG.GGGG.GG.
'''
G['home']='''
w..w........w..w
wwww........wwww
.ww....rr....ww.
.ww...rrrr...ww.
.ww..rrrrrr..ww.
.wwwrrrrrrrrwww.
.wwwwwwwwwwwwww.
.wggwwwwwwwwggw.
.wggwwbbbbwwggw.
.wwwwbbbbbbwwww.
.wwwwbbbgbbwwww.
.wwwwbbbbbbwwww.
ssssssssssssssss
'''
G['menu']='''
wwwwwwwwwwww
wwwwwwwwwwww
............
wwwwwwwwwwww
wwwwwwwwwwww
............
wwwwwwwwwwww
wwwwwwwwwwww
'''
G['book']='''
..bbbbbbbbbb..
.bwwwwbbwwwwb.
.bwkkwbbwkkwb.
.bwwwwbbwwwwb.
.bwkkwbbwkkwb.
.bwwwwbbwwwwb.
.bwkkwbbwwwwb.
.bwwwwbbwwwwb.
.bbbbbggbbbbb.
.....BggB.....
'''
G['scroll']='''
..GGGGGGGGGG..
.GgggggggggggG
..wwwwwwwwwwGG
..wkkkkkkkww..
..wwwwwwwwww..
..wkkkkkwwww..
..wwwwwwwwww..
..wkkkkkkkww..
..wwwwwwwwww..
GGgggggggggg..
.GGGGGGGGGG...
'''
ICONS={k:glyph(v) for k,v in G.items()}

# ── 메달: 모양 + 색 둘 다로 종류를 나눔 ──
def shape(n,kind,inset):
    c=(n-1)/2; R=n/2-inset
    pts=set()
    for y in range(n):
        for x in range(n):
            dx,dy=abs(x-c),abs(y-c)
            if kind=='circle': ok=(dx*dx+dy*dy)<=R*R
            elif kind=='diamond': ok=dx+dy<=R*1.32 and max(dx,dy)<=R
            elif kind=='square': ok=max(dx,dy)<=R*.9 and dx+dy<=R*1.62
            elif kind=='hex': ok=dy<=R*.92 and dx*.866+dy*.5<=R*.9
            if ok: pts.add((x,y))
    return pts
def medal(kind,face,hi,rim,ic,n=24):
    im=Image.new('RGBA',(n,n+2))
    def fill(p,col,dy=0):
        for x,y in p: im.putpixel((x,y+dy),rgba(col))
    fill(shape(n,kind,0),'#05030a',2); fill(shape(n,kind,0),PAL['k']); fill(shape(n,kind,1),rim); fill(shape(n,kind,3),PAL['k'])
    inner=shape(n,kind,4); fill(inner,face); fill({(x,y) for x,y in inner if y<n*.42},hi)
    g=ICONS[ic]; im.alpha_composite(g,((n-g.width)//2,(n-g.height)//2))
    return im
MEDALS={ # 이름: (모양, 바탕, 윗빛, 테, 그림, 크기)
 'battle':('circle','#b01e34','#d0364a','#ffb0b0','battle',24),
 'elite':('diamond','#c4561a','#e07428','#ffe08a','elite',28),
 'patrol':('diamond','#8a5a14','#a87420','#ffd27a','patrol',28),
 'gather':('square','#1f7a46','#2e9a5c','#b8f0c4','gather',24),
 'treasure':('square','#8a6410','#b08418','#ffe27a','treasure',24),
 'rest':('square','#34406a','#465488','#b8c8ff','rest',24),
 'mystery':('circle','#2456b0','#3670d0','#bfe0ff','mystery',24),
 'people':('circle','#14747c','#20929a','#b0f4f0','people',24),
 'ruin':('circle','#4c4664','#635c80','#d0c8e4','ruin',24),
 'church':('circle','#5c3c94','#7552b4','#dcc8ff','church',24),
 'side':('square','#4a4a68','#606084','#e8ecff','side',24),
 'done':('circle','#34323e','#413e4e','#77728a','done',24),
 'base':('hex','#3a2470','#52349a','#ffd45a','base',28),
 'base_locked':('hex','#34323e','#413e4e','#8a849a','base',28),
 'lord_west':('circle','#1c6a3c','#2a8a50','#ffd45a','wolf',34),
 'lord_east':('circle','#8a5a14','#aa761c','#ffd45a','helm',34),
 'lord_south':('circle','#502c96','#6c40b8','#ffd45a','mitre',34),
 'lord_north':('circle','#2a5890','#3a74b4','#ffd45a','hammer',34),
 'strong_west':('diamond','#9a1c30','#bc2c42','#d8d0ec','wolf',34),
 'strong_east':('diamond','#9a1c30','#bc2c42','#d8d0ec','helm',34),
 'strong_south':('diamond','#9a1c30','#bc2c42','#d8d0ec','mitre',34),
 'strong_north':('diamond','#9a1c30','#bc2c42','#d8d0ec','hammer',34),
}
M={k:medal(s,f,h,r,ic,n) for k,(s,f,h,r,ic,n) in MEDALS.items()}

# ── .aseprite 쓰기 (RGBA, 아이콘 하나 = 프레임 하나, 태그 = 이름) ──
def chunk(t,data): return struct.pack('<IH',len(data)+6,t)+data
def string(s): b=s.encode(); return struct.pack('<H',len(b))+b
def aseprite(path,items):
    W=max(i.width for i in items.values()); H=max(i.height for i in items.values()); frames=b''
    for n,(name,im) in enumerate(items.items()):
        chunks=[]
        if n==0:
            chunks.append(chunk(0x2004,struct.pack('<HHHHHHB3x',3,0,0,0,0,0,255)+string('icon')))
            tags=struct.pack('<H8x',len(items))
            for i,t in enumerate(items): tags+=struct.pack('<HHBH6x3xx',i,i,0,0)+string(t)
            chunks.append(chunk(0x2018,tags))
        cel=struct.pack('<HhhBHh5x',0,(W-im.width)//2,(H-im.height)//2,255,2,0)+struct.pack('<HH',im.width,im.height)+zlib.compress(im.tobytes())
        chunks.append(chunk(0x2005,cel)); body=b''.join(chunks)
        frames+=struct.pack('<IHHH2xI',len(body)+16,0xF1FA,len(chunks),100,len(chunks))+body
    head=struct.pack('<IHHHHHIHIIB3xHBBhhHH84x',128+len(frames),0xA5E0,len(items),W,H,32,1,100,0,0,0,0,1,1,0,0,16,16)
    assert len(head)==128
    open(path,'wb').write(head+frames)
if __name__=='__main__':
    out=sys.argv[1]; os.makedirs(out+'/png',exist_ok=True)
    for k,v in ICONS.items(): v.save(f'{out}/png/glyph_{k}.png')
    for k,v in M.items(): v.save(f'{out}/png/medal_{k}.png')
    aseprite(out+'/night_medals.aseprite',M); aseprite(out+'/night_glyphs.aseprite',ICONS)
    W=1200; sheet=Image.new('RGB',(W,((len(M)+5)//6)*150+((len(ICONS)+7)//8)*120+20),'#1b1830')
    for i,(k,v) in enumerate(M.items()):
        b=v.resize((v.width*3,v.height*3),Image.NEAREST); x,y=(i%6)*200+100,(i//6)*150+65; sheet.paste(b,(x-b.width//2,y-b.height//2),b)
        sheet.paste(v,(x+66,y-12),v)
    y0=((len(M)+5)//6)*150+10
    for i,(k,v) in enumerate(ICONS.items()):
        b=v.resize((v.width*4,v.height*4),Image.NEAREST); x,y=(i%8)*150+75,y0+(i//8)*120+55; sheet.paste(b,(x-b.width//2,y-b.height//2),b)
    sheet.save(out+'/아이콘_모음.png')
