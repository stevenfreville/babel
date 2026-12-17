import sys, json, time, os
sys.path[:0]=['../etape2','.']
from vues import *
from sentiers import sentiers
D=os.environ["RENDUS_DIR"]+"/cites/"
sh=[]
for n in ('thomas-j010','sophie-j030','sophie-j365'):
    c=json.load(open(D+n+'.json',encoding='utf-8')); t=time.time()
    e,sans=sentiers(c); c['plan']['edges']=e; print(n,len(e),'sans chemin',len(sans),round(time.time()-t,1),'s')
    json.dump(c,open(D+n+'-A.json','w',encoding='utf-8'))
v=dict(dist=95,pitch=36,fov=22,**at(0,10))
w=dict(dist=110,pitch=38,fov=26,**at(0,18))
run('ch1',[1500,1000],[dict(name='j10',show=show('thomas-j010'),**v),dict(name='j10A',show=show('thomas-j010-A'),**v),
 dict(name='j30',show=show('sophie-j030'),**v),dict(name='j30A',show=show('sophie-j030-A'),**v),
 dict(name='j365',show=show('sophie-j365'),**w),dict(name='j365A',show=show('sophie-j365-A'),**w)],ss=1.3,nolife=1)
sheet('ch1',['j10','j10A','j30','j30A','j365','j365A'],cols=2,w=1000,out='ch1.jpg')
