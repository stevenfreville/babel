from lib import *
NUIT=.93; ids=list(range(3,90,4)); TS=[3.5,4,4.5,5]; C=dict(t=NUIT,menace=.7,**at(0,4,24),dist=84,pitch=18,fov=54,strike="fire",ids=ids,lost=True)
run("sh",[1080,2340],[dict(name="chauffe",show=show("cent-20"),at=[3],**C),dict(name="f",at=TS,**C)])
