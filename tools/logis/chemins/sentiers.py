"""Essai A : des sentiers nés des bâtiments. Chaque porte rejoint le sentier le plus proche, d'abord bâti, d'abord desservi."""
import heapq, math
PLAZA=9.5; G=0.5
def carre(b, gx=0.0):
    x,z,y,w,d=b['rect']; c,s=math.cos(y),math.sin(y)
    return x,z,c,s,w/2+gx,d/2+gx
def dedans(r,px,pz):
    x,z,c,s,hw,hd=r; dx,dz=px-x,pz-z
    return abs(dx*c-dz*s)<=hw and abs(dx*s+dz*c)<=hd     # axe x : (c,-s) ; axe z : (s,c)
def sentiers(city, ordre='id', marge=0.45, avenues=True):
    wall=city['plan']['wall']; R=wall+2; N=int(2*R/G)+1
    at=lambda i,j:(-R+i*G,-R+j*G); cell=lambda x,z:(round((x+R)/G),round((z+R)/G))
    bs=sorted([b for b in city['buildings']],key=(lambda b:b['id']) if ordre=='id' else (lambda b:math.hypot(*b['rect'][:2])))
    plein=set(); pres={}
    for b in bs:
        x,z,c,s,hw,hd=carre(b); rr=math.hypot(hw,hd)+1.4
        gros=carre(b,marge); doux=carre(b,1.1)
        i0,j0=cell(x-rr,z-rr); i1,j1=cell(x+rr,z+rr)
        for i in range(i0,i1+1):
            for j in range(j0,j1+1):
                p=at(i,j)
                if dedans(gros,*p): plein.add((i,j))
                elif dedans(doux,*p): pres[(i,j)]=0.5
    av=[e for e in city['plan']['edges'] if e[5]==2] if avenues else []
    net={}; node={}
    def pose(i,j,d,p):
        if (i,j) not in net or net[(i,j)]>d: net[(i,j)]=d; node[(i,j)]=p
    for k in range(160):
        a=math.tau*k/160; p=(PLAZA*math.cos(a),PLAZA*math.sin(a)); pose(*cell(*p),0.0,p)
    for e in av:
        n=max(1,int(math.hypot(e[2]-e[0],e[3]-e[1])/0.3))
        for k in range(n+1):
            p=(e[0]+(e[2]-e[0])*k/n,e[1]+(e[3]-e[1])*k/n)
            if math.hypot(*p)<wall-1: pose(*cell(*p),max(0,math.hypot(*p)-PLAZA)*0.8,p)
    voisins=[(a,b,math.hypot(a,b)*G) for a in range(-2,3) for b in range(-2,3) if math.gcd(a,b)==1]
    def route(x,z,maxi=40):
        s0=cell(x,z); best=(1e9,None); dist={s0:0.0}; de={}; tas=[(0.0,s0)]
        while tas:
            d,c=heapq.heappop(tas)
            if d>dist[c]+1e-9: continue
            if d>=best[0] or d>maxi: break
            if c in net:
                t=d+0.5*net[c]
                if t<best[0]: best=(t,c)
                continue
            for a,b,l in voisins:
                n=(c[0]+a,c[1]+b); p=at(*n); r=math.hypot(*p)
                if n in plein or r>wall-1.5: continue
                if abs(a)==2 or abs(b)==2:
                    if (c[0]+(a>0)-(a<0) if abs(a)==2 else c[0], c[1]+(b>0)-(b<0) if abs(b)==2 else c[1]) in plein: continue
                nd=d+l*(1+pres.get(n,0))
                if nd<dist.get(n,1e9): dist[n]=nd; de[n]=c; heapq.heappush(tas,(nd,n))
        if best[1] is None: return None
        ch=[best[1]]
        while ch[-1]!=s0: ch.append(de[ch[-1]])
        return best[0],ch[::-1]
    traits=[]; sans=[]
    for b in bs:
        x,z,y,w,d=b['rect']; opts=[]
        for f in (0,math.pi):
            fx,fz=math.sin(y+f),math.cos(y+f); seuil=(x+fx*(d/2+0.05),z+fz*(d/2+0.05)); dehors=None
            for pas in (0.5,0.75,1.0):
                q=(x+fx*(d/2+pas),z+fz*(d/2+pas))
                if cell(*q) not in plein: dehors=q; break
            if not dehors or math.hypot(*dehors)>wall-1.5: continue
            r=route(*dehors)
            if r: opts.append((r[0]+(0.6 if f else 0),f,seuil,dehors,r[1]))
        if not opts: sans.append(b['id']); continue
        _,f,seuil,dehors,ch=min(opts)
        if f:
            ny=math.atan2(math.sin(y+f),math.cos(y+f)); b['rect'][2]=ny; b['pol'][2]=ny
        pts=[seuil]+[at(*c) for c in ch[:-1]]+[node[ch[-1]]]
        for _ in range(60):
            neuf=pts[:]
            for k in range(1,len(pts)-1):
                q=((pts[k-1][0]+pts[k+1][0])/2,(pts[k-1][1]+pts[k+1][1])/2); q=((q[0]+pts[k][0])/2,(q[1]+pts[k][1])/2)
                if k==1 or cell(*q) not in plein: neuf[k]=q
            pts=neuf
        d0=net[ch[-1]]; L=0
        rev=pts[::-1]
        for k in range(len(rev)):
            if k: L+=math.hypot(rev[k][0]-rev[k-1][0],rev[k][1]-rev[k-1][1])
            pose(*cell(*rev[k]),d0+L,rev[k])
        traits.append(dict(pts=rev,id=b['id'],a=node[ch[-1]],n=1))
    # La largeur suit le passage : chaque sentier compte ceux qui s'y accrochent plus loin.
    for t in traits[::-1]:
        for o in traits:
            if o is t: continue
            for k,p in enumerate(o['pts']):
                if k and math.hypot(p[0]-t['a'][0],p[1]-t['a'][1])<1e-6:
                    o.setdefault('acc',[]).append((k,t)); break
    def poids(t,k,vu=()):
        return 1+sum(poids(u,0,vu+(id(t),)) for kk,u in t.get('acc',[]) if kk>=k and id(u) not in vu)
    edges=[list(e) for e in av]
    for t in traits:
        for k in range(len(t['pts'])-1):
            a,b=t['pts'][k],t['pts'][k+1]; n=poids(t,k+1); w=0.26+0.05*min(n-1,4)
            edges.append([round(a[0],3),round(a[1],3),round(b[0],3),round(b[1],3),round(w,3),1])
    return edges,sans
