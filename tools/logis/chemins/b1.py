import time, json
from rendre import *
from rues import ville
D=os.environ["RENDUS_DIR"]+"/cites/"
for n in ('thomas-j010','sophie-j030','sophie-j365'):
    c=json.load(open(D+n+'.json',encoding='utf-8')); t=time.time(); c,p,nb=ville(c); print(n,'perdus',p,'chemins',nb,round(time.time()-t,1),'s'); json.dump(c,open(D+n+'-B.json','w',encoding='utf-8'))
rendre('-B')
from PIL import Image
P='../etape2/rendu/vues/ch-B/'; ims=[Image.open(P+n+'-B.png').convert('RGB').resize((1200,800)) for n,_ in VUES]
s=Image.new('RGB',(1200,2400)); [s.paste(i,(0,800*k)) for k,i in enumerate(ims)]; s.save('B.jpg',quality=88)
