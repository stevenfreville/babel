from vues import *
import json
D=os.environ["RENDUS_DIR"]+"/cites/"
c=json.load(open(D+"etats.json",encoding="utf-8"))
B={ (b["type"],b.get("home",0),b["state"],b.get("progress")):b for b in c["buildings"]}
def done(b):
    d=json.loads(json.dumps(c))
    for x in d["buildings"]:
        if x["id"]==b["id"]: x["state"]="built"; x.pop("progress",None); x["palm"]=True
    f=D+f'fini-{b["id"]}.json'; json.dump(d,open(f,"w",encoding="utf-8")); return f
sh=[]
for ty,h in (("market",0),("fountain",0),("statue",0),("palace",5)):
    b=B[(ty,h,"site",.5)]
    sh.append(dict(name=ty+'-site',show=show('etats'),bsite=[b["i"],b["j"],b["w"],b["d"]],wait=200))
    b=B[(ty,h,"site",.9)]
    sh.append(dict(name=ty+'-brique',show=show('etats'),fin=b["id"],wait=160))
    sh.append(dict(name=ty+'-fini',show=show('etats'),fin=b["id"],lay=done(b),wait=330))
run('d',[824,1500],sh,ss=1.5,nolife=1)
sheet('d',[s['name'] for s in sh],cols=6,w=400,out='d.jpg')
