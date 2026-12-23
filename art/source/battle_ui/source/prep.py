from PIL import Image, ImageDraw
import numpy as np
U='/mnt/user-data/uploads/lord-of-thenight/'
def cut(n,box,size):
    im=Image.open(U+'art/source/chat/friend/'+n+'.png').convert('RGB')
    w,h=im.size; f=im.copy()
    for p in((0,0),(w-1,0),(0,h//3),(w-1,h//3),(w//2,2)): 
        if min(f.getpixel(p))>235: ImageDraw.floodfill(f,p,(255,0,255),thresh=42)
    a=np.asarray(f); m=~((a[...,0]==255)&(a[...,1]==0)&(a[...,2]==255))
    im.putalpha(Image.fromarray((m*255).astype('u1')))
    k=864/300; c=im.crop([int(v*k) for v in box])
    r=np.asarray(c).astype('f4'); al=r[...,3:]/255
    pm=Image.fromarray((r[...,:3]*al).astype('u1')).resize(size,Image.LANCZOS); am=np.asarray(Image.fromarray((al[...,0]*255).astype('u1')).resize(size,Image.BOX)).astype('f4')/255
    o=np.clip(np.asarray(pm).astype('f4')/np.maximum(am[...,None],.05)*1.12,0,255)
    q=Image.fromarray(o.astype('u1')).quantize(40,dither=0).convert('RGB'); q.putalpha(Image.fromarray(((am>.55)*255).astype('u1'))); return q
W,H=54,50
B={'브란':(78,18,208,138),'브람':(86,22,216,142),'세라':(84,40,214,160),'엘린':(82,24,212,144),'카스':(68,28,198,148)}
FR={k:cut(k,v,(W,H)) for k,v in B.items()}
if __name__=='__main__':
    print([Image.open(U+f'assets/portraits/mirabel_{k}.png').size for k in('smug','angry','laugh')])
    c=Image.new('RGB',(5*56+140,64),'#3a2f5c')
    for i,k in enumerate(FR): c.paste(FR[k],(i*56,2),FR[k])
    c.paste(Image.open(U+'assets/portraits/mirabel_smug.png').convert('RGB').resize((64,64),0),(284,0))
    c.resize((c.width*3,c.height*3),0).save('/tmp/b/o/pr.png')
