# La même cité (thomas, jour 57) aux 12 étapes : ce que chaque étape change à l'écran d'accueil.
import sys; sys.path.insert(0,'C:/Users/Steven-PC/WebstormProjects/calamities/tools/rendus')
from lib import *
from PIL import Image, ImageChops
import numpy as np
F=[0,1,3,7,12,16,22,30,45,60,80,100]
for nom,c in (('petite','thomas-j011'),('grande','thomas-j057')):
    shots=[]
    for k,f in enumerate(F):
        clean(c,out=f'm{k}',etape=k,embellish=0,floorSite=None)
        shots.append(dict(name=f'm{k:02d}',show=show(f'm{k}'),t=T,home=[.12,.19],wait=70))
    run('mes-'+nom,[432,936],shots,ss=1.5)
    a=[np.asarray(Image.open(f'{D}/vues/mes-{nom}/m{k:02d}.png').convert('RGB')).astype(int) for k in range(12)]
    print(nom,[f'{F[k]}: {100*(abs(a[k]-a[k-1]).max(2)>28).mean():.0f}%' for k in range(1,12)])
