import sys
from PIL import Image,ImageDraw
def sheet(files,out,scale=3,w=1500,bg=(120,168,72)):
    ims=[(f.split('/')[-1][:-4],Image.open(f).convert('RGBA')) for f in files]
    rows=[];x=0;row=[]
    for n,i in ims:
        iw=i.width*scale+12
        if x+iw>w: rows.append(row);row=[];x=0
        row.append((n,i,x));x+=iw
    rows.append(row)
    H=sum(max(i.height for _,i,_ in r)*scale+18 for r in rows)
    o=Image.new('RGB',(w,H),bg);d=ImageDraw.Draw(o);y=0
    for r in rows:
        h=max(i.height for _,i,_ in r)*scale
        for n,i,x in r:
            b=i.resize((i.width*scale,i.height*scale),0);o.paste(b,(x,y+h-b.height),b);d.text((x+2,y+h+3),n,fill=(0,0,0))
        y+=h+18
    o.save(out)
if __name__=='__main__': sheet(sys.argv[2:],sys.argv[1])
