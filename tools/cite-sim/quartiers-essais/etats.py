# Une cité où chaque type passe par tous ses états, côte à côte devant la tour.
import json, math
D="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/rendu/cites/"
base=json.load(open(D+"sophie-j030.json",encoding="utf-8"))
Y=0.62
types=[("house",1,1,1,1),("brickHouse",1,1,1,2),("brickHouse",1.3,1,1,3),("villa",.76,2,2,4),("palace",.76,2,2,5),("garden",1.36,1,1,0),("market",1,1,1,0),("fountain",1,1,1,0),("statue",1,1,1,0)]
dims={"house":(4.2,3.6),"garden":(3.6,3.6),"market":(4.2,2.4),"fountain":(3,3),"statue":(2.4,2.4)}
states=[dict(state="built"),dict(state="site",progress=.1),dict(state="site",progress=.5),dict(state="site",progress=.9),dict(state="built",hp=1,hpMax=4),dict(state="ruin",struck="fire")]
c=dict(base); c["buildings"]=[]; c["floorTag"]=None; c["floors"]=3
n=1
for s,st in enumerate(states):
    for t,(ty,fit,w,d,home) in enumerate(types):
        off=(t-4)*5.0; fwd=14+s*5.2
        x=math.cos(Y)*off+math.sin(Y)*fwd; z=-math.sin(Y)*off+math.cos(Y)*fwd
        key="house" if home else ty
        W,H=dims[key]; n+=1
        b=dict(id=n,i=1000+n,j=1000+n,type=ty,fit=fit,w=w,d=d,pol=[x,z,Y,math.hypot(x,z),0,1],rect=[x,z,Y,W,H],box=[x-W/2,z-H/2,x+W/2,z+H/2],**st)
        if home: b["home"]=home
        c["buildings"].append(b)
c["plan"]=dict(c["plan"],wall=60,edges=[],fields=[]); c["radius"]=23
json.dump(c,open(D+"etats.json","w",encoding="utf-8"))
