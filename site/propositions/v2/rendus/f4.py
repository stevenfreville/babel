from lib import *
import sys
# La ville qui pousse : même caméra, la tour monte et la cité passe du village à l'empire.
T=.34; NUIT=.93; EMB=[3,6,10,15,20,30,45,60,80,100]
PAS=[(3,"village"),(5,"village"),(7,"bourg"),(9,"bourg"),(11,"ville"),(13,"ville"),(15,"empire"),(17,"empire"),(19,"cent"),(22,"cent")]
for f,n in PAS:
    c=json.load(open(show(n),encoding="utf-8")); json.dump(dict(c,floors=f,embellish=sum(f>=e for e in EMB)),open(show(f"g-{f:02d}"),"w"))
def seq(cam,pas=PAS): return [dict(name=f"{f:02d}",show=show(f"g-{f:02d}"),t=T,nomist=True,wait=14,proj=[0,3,30],**cam) for f,_ in pas]
CW=dict(**at(-15,0,18),dist=78,pitch=16,fov=40); CM=dict(**at(0,0,27),dist=106,pitch=14,fov=54)
w=sys.argv[1]
if w=="essai":
    run("gm",[1080,2340],seq(CM,[PAS[0],PAS[-1]]),nolife=1); run("gw",[1920,1080],seq(CW,[PAS[0],PAS[-1]]),nolife=1)
if w=="tout":
    run("gm",[1080,2340],seq(CM),nolife=1); run("gw",[1920,1080],seq(CW),nolife=1)
if w=="autres":
    run("ow",[1920,1080],[
     dict(name="sommet",show=show("cent-20"),t=T,site=[.15,.3],**at(-5.5,0,36.5),dist=17,pitch=17,fov=44,wait=160),
     dict(name="ville",show=show("cent-30"),t=T,**at(-14,4,11),dist=58,pitch=20,fov=42),
     dict(name="nuit",show=show("cent-20"),t=NUIT,**at(-15,3,16),dist=70,pitch=18,fov=42),
     dict(name="rue",show=show("cent-30"),t=T,x=0,y=8,z=22,dist=27,pitch=14,fov=46,yaw=-28)])
    run("om",[1080,2340],[
     dict(name="sommet",show=show("cent-20"),t=T,site=[.15,.3],x=0,z=0,y=39,dist=26,pitch=17,fov=54,wait=160),
     dict(name="ville",show=show("cent-20"),t=T,**at(0,4,22),dist=80,pitch=18,fov=54),
     dict(name="nuit",show=show("cent-20"),t=NUIT,**at(0,4,24),dist=84,pitch=18,fov=54),
     dict(name="rue",show=show("cent-30"),t=T,x=0,y=8,z=22,dist=30,pitch=14,fov=54,yaw=-28),
     dict(name="jardins",show=show("cent-20"),t=T,**at(1,19,6),dist=34,pitch=24,fov=54,yaw=10)])
