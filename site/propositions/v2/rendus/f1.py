from lib import *
import sys
T=.34; NUIT=.93
# La cité d'empire avec ses palais, embellie jusqu'au 30e étage : seule la tour change (le record ne se perd pas).
c=json.load(open(show("cent"),encoding="utf-8"))
for f in range(3,31):
    json.dump(dict(c,floors=f,embellish=6),open(f"{D}/cites/a-{f:02d}.json","w"))
def seq(size,cam):
    return [dict(name=f"{f:02d}",show=f"{D}/cites/a-{f:02d}.json",t=T,nomist=True,wait=12,**cam) for f in range(3,31)]
what=sys.argv[1]
if what=="a":
    run("aw",[1920,1080],seq(0,dict(**at(-17,0,22),dist=88,pitch=15,fov=40)),nolife=1)
if what=="am":
    run("am",[1080,1920],seq(0,dict(**at(0,0,8),dist=92,pitch=17,fov=54)),nolife=1)
if what=="b":
    P=[0,3,6,10,15,20,30,45,60,80,100]
    run("bw",[1440,3600],[dict(name="nuit",show=show("cent"),t=NUIT,**at(-19,0,79),dist=280,pitch=10,fov=42,proj=P),
                          dict(name="jour",t=T,**at(-19,0,79),dist=280,pitch=10,fov=42)])
    run("bm",[1000,3800],[dict(name="nuit",show=show("cent"),t=NUIT,**at(-9,0,79),dist=280,pitch=10,fov=42,proj=P)])
    st={3:"village",6:"village-7",10:"bourg-10",15:"bourg-15",20:"ville-20",30:"ville-30",45:"empire-45",60:"empire-60",80:"cent-80",100:"cent"}
    for f in (6,):
        v=json.load(open(show("village"),encoding="utf-8")); json.dump(dict(v,floors=6,embellish=2),open(show("village-7"),"w"))
    run("bp",[1600,1000],[dict(name=f"{f:03d}",show=show(n),t=T,**at(0,5,6),dist=60,pitch=30,fov=42) for f,n in st.items()],nolife=1)
if what=="c":
    ids=list(range(3,60,6))
    run("cw",[1920,1200],[
     dict(name="heros",show=show("cent-15"),t=T,**at(0,4,9),dist=66,pitch=25,fov=42),
     dict(name="avant",show=show("village"),t=T,**at(0,5,6),dist=60,pitch=28,fov=42),
     dict(name="apres",show=show("cent"),t=T,**at(0,5,6),dist=60,pitch=28,fov=42),
     dict(name="jardins",t=T,**at(1,19,0.5),dist=15,pitch=38,fov=40,yaw=10),
     dict(name="palais",t=T,**at(-7,8,2.5),dist=21,pitch=22,fov=40,yaw=-22),
     dict(name="porte",t=T,x=0,y=1.5,z=24,dist=23,pitch=20,fov=42,yaw=-28),
     dict(name="ateliers",t=T,x=-12,y=1,z=-9,dist=24,pitch=36,fov=40,yaw=-100),
     dict(name="villa",show=show("empire-45"),t=T,x=4,y=1,z=20,dist=17,pitch=32,fov=40,yaw=10),
     dict(name="nuit",show=show("cent-20"),t=NUIT,**at(0,5,7),dist=62,pitch=25,fov=42),
     dict(name="nuit-pres",t=NUIT,**at(3,15,1),dist=26,pitch=28,fov=42),
     dict(name="sommet",show=show("cent-20"),t=T,site=[.15,.3],x=0,z=0,y=36.5,dist=13,pitch=24,fov=44,wait=160),
     dict(name="frappe",show=show("cent-20"),t=NUIT,menace=.7,**at(-10,0,16),dist=74,pitch=17,fov=42,strike="fire",at=[1.6,2.0,2.4,2.8,3.2,3.8],ids=ids,lost=True),
    ])
    run("cm",[1080,1920],[
     dict(name="heros",show=show("cent-15"),t=T,**at(0,4,8),dist=70,pitch=24,fov=54),
     dict(name="nuit",show=show("cent-15"),t=NUIT,**at(0,4,8),dist=70,pitch=24,fov=54),
     dict(name="frappe",show=show("cent-15"),t=NUIT,menace=.7,**at(0,2,10),dist=74,pitch=20,fov=54,strike="fire",at=[1.6,2.0,2.4,2.8,3.2,3.8],ids=ids,lost=True),
    ])
