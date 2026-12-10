from lib import *
base=json.load(open(show("village"),encoding="utf-8")); T=.34
W={"villa":(2,2),"palace":(2,2)}
sh=[]
for t in ("garden","house","brickHouse","villa","palace"):
    w,d=W.get(t,(1,1))
    json.dump(dict(base,radius=9,floors=0,floorSite=None,embellish=3,buildings=[{"id":6,"type":t,"i":3,"j":5,"w":w,"d":d,"state":"built"}]),open(show("solo-"+t),"w"))
    sh.append(dict(name=t,show=show("solo-"+t),t=T,x=(3+(w-1)/2)*2.5,z=(5+(d-1)/2)*2.5,y=.75 if w==1 else 1.2,dist=15 if w==1 else 26,pitch=33,fov=20,wait=40))
run("solo",[1200,900],sh,nolife=1)
sheet("solo",["garden","house","brickHouse","villa","palace"],cols=5,w=480)
