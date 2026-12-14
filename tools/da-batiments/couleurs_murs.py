"""Couleur propre des murs de chaque modèle (texture, sans la lumière), pour l'audit de docs/da-batiments.md.

  python tools/da-batiments/couleurs_murs.py
Affiche : teinte, clarté L, saturation C, angle de teinte, écart de clarté. Le ΔE avec la tour se calcule en Lab.
"""
import sys,json,struct,numpy as np,os
from PIL import Image
R_=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0,os.path.join(R_,"tools"))
from harmonize_texture import to_lab,to_rgb
M=os.path.join(R_,"game","models","")
def glb(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); return j,b[20+n+8:]
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(j,bn,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); t=CT[a['componentType']]; n=NC[a['type']]
    st=v.get('byteStride') or np.dtype(t).itemsize*n
    raw=np.frombuffer(bn,np.uint8,count=st*(a['count']-1)+np.dtype(t).itemsize*n,offset=o)
    idx=(np.arange(a['count'])[:,None]*st+np.arange(np.dtype(t).itemsize*n)[None]).ravel()
    return raw[idx].view(t).reshape(a['count'],n)
def hexa(l): c=(to_rgb(np.array(l,float)[None,None])[0,0]*255+.5).astype(int); return '#%02x%02x%02x'%tuple(c)
def measure(glbf,tex,node=None):
    j,bn=glb(M+glbf); im=np.asarray(Image.open(M+tex).convert('RGB')).astype(float)/255; H,W=im.shape[:2]
    S=[];A=[]
    for me in j['meshes']:
        if node and me['name']!=node: continue
        for pr in me['primitives']:
            if 'TEXCOORD_0' not in pr['attributes']: continue
            mn=j['materials'][pr['material']]['name'] if 'material' in pr else ''
            if 'vide' in mn or 'lamp' in mn or 'fen' in mn: continue
            v=acc(j,bn,pr['attributes']['POSITION']); uv=acc(j,bn,pr['attributes']['TEXCOORD_0']); f=acc(j,bn,pr['indices']).reshape(-1,3).astype(int)
            n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); ar=np.linalg.norm(n,axis=1)/2; ny=n[:,1]/np.maximum(2*ar,1e-9)
            k=np.abs(ny)<0.5 # murs
            rng=np.random.default_rng(0); ids=rng.choice(np.where(k)[0],20000,p=ar[k]/ar[k].sum())
            r=rng.random((20000,2)); fl=r.sum(1)>1; r[fl]=1-r[fl]; w=np.c_[1-r.sum(1),r]
            p=(uv[f[ids]]*w[...,None]).sum(1); x=np.clip((p[:,0]*W).astype(int),0,W-1); y=np.clip((p[:,1]*H).astype(int),0,H-1)
            S.append(to_lab(im[y,x]))
    S=np.concatenate(S); lo=np.percentile(S[:,0],60); hi=np.percentile(S[:,0],95); m=np.median(S[(S[:,0]>=lo)&(S[:,0]<=hi)],0); C=np.hypot(m[1],m[2]); q=np.percentile(S[:,0],[10,90])
    return hexa(m),round(m[0]),round(C),round(np.degrees(np.arctan2(m[2],m[1]))%360),round(q[1]-q[0])
R=[('Maison','maison-desert.glb','maison-desert_maison_desert.png'),('Maison de brique','maison-brique.glb','maison-brique_maison_brique.png'),('Villa','villa.glb','villa_villa.png'),('Palais','palais.glb','palais_palais.png'),
('Scierie','scierie-scie.glb','scierie-scie_scierie_scie.png'),('Four','four.glb','four_four.png'),('Carrière','carriere-fosse.glb','carriere-fosse_fosse.png'),('Ruine terre','ruine.glb','ruine_ruine.png'),('Ruine brique','ruine-brique.glb','ruine-brique_ruine_brique.png'),('Ruine marbre','ruine-marbre.glb','ruine-marbre_ruine_marbre.png'),('Échafaudage','chantier.glb','chantier_chantier.png')]
o=[]
for n,g,t in R:
    r=measure(g,t); o.append((n,)+r); print(n,r)
j,_=glb(M+'tower.glb'); names=[m['name'] for m in j['meshes']]
for nn in names:
    if nn=="tambour_0": r=measure('tower.glb',f'tower_mur_0.png',nn); o.append(('Tour '+nn,)+r); print(nn,r)
L=lambda h: to_lab(np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])[None,None])[0,0]
for r in o: print(f"{r[0]:18s} écart avec la tour : {np.linalg.norm(L(r[1])-L(o[-1][1])):.0f}")
