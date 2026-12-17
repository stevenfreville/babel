import sys; sys.path.insert(0,'C:/Users/Steven-PC/WebstormProjects/calamities/tools/rendus')
from lib import *
from cites12 import MAP
for k,(f,src) in enumerate(MAP): clean(f'p{f:03d}',out=f'q{f:03d}',etape=k)
run('fin',[1080,2340],[dict(name=f'e{f:03d}',show=show(f'q{f:03d}'),t=T,home=[.12,.19],wait=90) for f,_ in MAP],ss=1.3)
P=[]
for f,w in ((16,17.7),(30,24.5),(60,31.3)):
    k=[a for a,_ in MAP].index(f)
    clean(f'p{f:03d}',out=f'h{f:03d}',etape=k,floors=3)
    P.append(dict(name=f'h{f:03d}',show=show(f'h{f:03d}'),t=.42,nomist=True,x=0,z=0,y=0,dist=2*(w+19)/(2*math.tan(math.radians(20))),pitch=88.5,fov=40,yaw=0,wait=60))
run('plans',[1080,1080],P,ss=1.5)
print(sheet('fin',[f'e{f:03d}' for f,_ in MAP],cols=6,w=360,out='fin.jpg')); print(sheet('plans',[p['name'] for p in P],cols=3,w=700,out='plans.jpg'))
