from lib import *
NUIT=.93; ids=list(range(3,90,4))
TS=[2.5,3,3.5,4,4.5,5,5.5,6,7]
run("sw",[1920,1080],[dict(name="chauffe",show=show("cent-20"),t=NUIT,menace=.7,**at(-14,0,18),dist=80,pitch=17,fov=42,strike="fire",at=[3],ids=ids,lost=True),
  dict(name="f",t=NUIT,menace=.7,**at(-14,0,18),dist=80,pitch=17,fov=42,strike="fire",at=TS,ids=ids,lost=True)])
run("sm",[1080,1920],[dict(name="chauffe",show=show("cent-15"),t=NUIT,menace=.7,**at(0,2,10),dist=74,pitch=20,fov=54,strike="fire",at=[3],ids=ids,lost=True),
  dict(name="f",t=NUIT,menace=.7,**at(0,2,10),dist=74,pitch=20,fov=54,strike="fire",at=TS,ids=ids,lost=True)])
from PIL import Image
w=[Image.open(f"{D}/vues/sw/f-{t:.1f}.png").convert("RGB").resize((640,360)) for t in TS]
m=[Image.open(f"{D}/vues/sm/f-{t:.1f}.png").convert("RGB").resize((280,498)) for t in TS]
s=Image.new("RGB",(280*9,360*3+498))
for k,i in enumerate(w): s.paste(i,(k%3*640,k//3*360))
for k,i in enumerate(m): s.paste(i,(k*280,1080))
s.save(D+"/s.jpg",quality=86)
# B : nuit en haut, jour au pied
import numpy as np
for a in ("bw",):
    n=np.asarray(Image.open(f"{D}/vues/{a}/nuit.png").convert("RGB")).astype(float); j=np.asarray(Image.open(f"{D}/vues/{a}/jour.png").convert("RGB")).astype(float)
    y=np.linspace(0,1,n.shape[0]); k=np.clip((y-.30)/.42,0,1); k=(k*k*(3-2*k))[:,None,None]
    # mélange en lumière linéaire : le milieu reste un crépuscule, pas un gris
    l=lambda v:(v/255)**2.2
    o=(l(n)*(1-k)+l(j)*k)**(1/2.2)*255
    Image.fromarray(o.clip(0,255).astype("uint8")).save(f"{D}/vues/{a}/mele.png")
    Image.open(f"{D}/vues/{a}/mele.png").resize((560,1400)).save(D+"/s2.jpg",quality=88)
