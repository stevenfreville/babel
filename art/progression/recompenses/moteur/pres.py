import sys; sys.path.insert(0,'C:/Users/Steven-PC/WebstormProjects/calamities/tools/rendus')
from lib import *
from cites12 import MAP
for k,(f,src) in enumerate(MAP): clean(f'p{f:03d}',out=f'q{f:03d}',etape=k)
A=[]
for f in (7,22,60): A.append(dict(name=f'f{f:03d}',show=show(f'q{f:03d}'),t=T,**at(0,8.4,1.0),dist=17,pitch=24,fov=40,yaw=-12,wait=60))
for f,w in ((7,17.7),(22,24.5),(60,31.3)): A.append(dict(name=f'g{f:03d}',show=show(f'q{f:03d}'),t=T,**at(0,w+1,1.2),dist=24,pitch=24,fov=40,yaw=-14,wait=60))
A.append(dict(name='t100',show=show('q100'),t=T,**at(0,0,16),dist=44,pitch=12,fov=40,yaw=0,wait=60))
run('pres',[960,960],A,ss=1.5)
print(sheet('pres',[a['name'] for a in A],cols=4,w=560,out='pres.jpg'))
