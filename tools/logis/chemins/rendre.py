import sys, os
sys.path[:0]=['../etape2','.']
from vues import *
v=dict(dist=95,pitch=36,fov=22,**at(0,10)); w=dict(dist=110,pitch=38,fov=26,**at(0,18))
VUES=[('thomas-j010',v),('sophie-j030',v),('sophie-j365',w)]
def rendre(suf,vues=VUES,res=(1500,1000)):
    run('ch'+suf,list(res),[dict(name=n+suf,show=show(n+suf),**q) for n,q in vues],ss=1.3,nolife=1)
if __name__=='__main__':
    for s in sys.argv[1:]: rendre(s)
