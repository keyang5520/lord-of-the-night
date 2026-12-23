import sys; sys.path.insert(0,'/mnt/project-files/mockups/night-map/source')
from pix2 import pix
for n in('night','lit'): pix(f'/tmp/b/w/{n}.png','/tmp/b/w/depth.png',f'/tmp/b/o/bg_{n}.png',10,56)
from PIL import Image
a=[Image.open(f'/tmp/b/o/bg_{n}.png').resize((1152,648),0) for n in('night','lit')]
c=Image.new('RGB',(1152,1300)); c.paste(a[0],(0,0)); c.paste(a[1],(0,652)); c.save('/tmp/b/o/chk.png')
