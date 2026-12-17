import sys; sys.path.insert(0,'C:/Users/Steven-PC/WebstormProjects/calamities/tools/rendus')
from lib import *
import shutil
MAP=[(0,'thomas-j001'),(1,'thomas-j001'),(3,'thomas-j003'),(7,"thomas-j007"),(12,"thomas-j014"),(16,"thomas-j020"),(22,"thomas-j033"),(30,'thomas-j057'),(45,'thomas-j105'),(60,'thomas-j180'),(80,'thomas-j300'),(100,'sophie-j210')]
if __name__=='__main__':
    for k,(f,src) in enumerate(MAP):
        shutil.copy(f'{D}/jours/{src}.json',f'{D}/cites/{src}.json')
        clean(src,out=f'p{f:03d}',embellish=0,floors=f,floorSite=None)
    shots=[dict(name=f'p{f:03d}',show=show(f'p{f:03d}'),t=T,home=[.12,.19],wait=60) for f,_ in MAP]
    run('nu',[720,1560],shots,ss=1.5)
    print(sheet('nu',[s['name'] for s in shots],cols=6,w=360,out='nu.jpg'))
