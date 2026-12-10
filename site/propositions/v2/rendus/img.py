from PIL import Image
import os
D="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/348830385817/scratchpad/vues"; O="C:/Users/Steven-PC/WebstormProjects/calamities/site/propositions/v2/img"
def save(src,name,w,q=58,box=None):
    im=Image.open(f"{D}/{src}.png").convert("RGB")
    if box: im=im.crop([int(round(v)) for v in (box[0]*im.width,box[1]*im.height,box[2]*im.width,box[3]*im.height)])
    if im.width>w: im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS)
    im.save(f"{O}/{name}.webp",quality=q+18,method=6)
# A : la même cité, 3 à 30 étages. Seule la bande de droite change : on ne charge qu'elle par étage.
os.makedirs(O+"/a",exist_ok=True)
save("aw/12","a/fond-l",1920,60); save("am/12","a/fond-m",1080,55)
for f in range(3,31):
    save(f"aw/{f:02d}",f"a/l{f:02d}",1000,50,(.55,0,1,1)); save(f"am/{f:02d}",f"a/m{f:02d}",760,46)
save("bw/mele","tour-100",1440,60); save("bw/nuit","tour-100-nuit",1440,55); save("bw/jour","tour-100-jour",1440,55)
for f in (3,6,10,15,20,30,45,60,80,100): save(f"bp/{f:03d}",f"etage-{f:03d}",1440,55)
for n in ("heros","avant","apres","jardins","palais","porte","ateliers","villa","sommet","nuit","nuit-pres"): save(f"cw/{n}",n,1600,56)
save("sw/f-4.0","frappe",1600,56); save("sm/f-4.0","frappe-m",900,54); save("cm/heros","heros-m",900,54); save("cm/nuit","nuit-m",900,54)
for n in ("garden","house","brickHouse","villa","palace"): save("solo/"+n,"solo-"+n,900,60,(.2,.16,.86,.86))
save("cw/sommet","solo-etage",900,60,(.3,.28,.72,.98))
save("bw/jour","tour-colonne",760,58,(.42,.03,1,.94))
ph=Image.open("C:/Users/Steven-PC/WebstormProjects/calamities/art/store/final/src/focus.jpg").convert("RGB"); ph.resize((540,1200),Image.LANCZOS).save(O+"/ecran-focus.webp",quality=82,method=6)
t=0
for r,_,fs in os.walk(O):
    for f in fs: t+=os.path.getsize(f"{r}/{f}")
print(t/1e6,"Mo", sum(os.path.getsize(f"{O}/a/l{f:02d}.webp") for f in range(3,31))/1e6, sum(os.path.getsize(f"{O}/a/m{f:02d}.webp") for f in range(3,31))/1e6)
