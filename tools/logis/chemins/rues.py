"""Essai B : les maisons au bord des chemins. Près d'un chemin, un bâtiment se range à son bord et lui fait face ;
plus loin, il ouvre son propre chemin, que d'autres borderont. Aucun quartier, aucune grille."""
import heapq, math, random, json
PLAZA=9.5; FRONT=10.3; G=0.5
def axes(r): c,s=math.cos(r[2]),math.sin(r[2]); return (c,-s),(s,c)
def coins(r,g=0.0):
    (ax,az),(bx,bz)=axes(r); hw,hd=r[3]/2+g,r[4]/2+g
    return [(r[0]+ax*u*hw+bx*v*hd,r[1]+az*u*hw+bz*v*hd) for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]
def touche(a,b,g=0.0):
    if math.hypot(a[0]-b[0],a[1]-b[1])>math.hypot(a[3],a[4])/2+math.hypot(b[3],b[4])/2+g: return False
    A,B=coins(a,g),coins(b)
    for r in (a,b):
        for ux,uz in axes(r):
            pa=[x*ux+z*uz for x,z in A]; pb=[x*ux+z*uz for x,z in B]
            if max(pa)<=min(pb)+1e-6 or max(pb)<=min(pa)+1e-6: return False
    return True
def dans(r,p,g):
    dx,dz=p[0]-r[0],p[1]-r[1]; (ax,az),(bx,bz)=axes(r)
    return abs(dx*ax+dz*az)<r[3]/2+g and abs(dx*bx+dz*bz)<r[4]/2+g
class Ville:
    def __init__(s,wall,avenues,seed=1):
        s.wall=wall; s.R=wall+2; s.rects=[]; s.net=[]; s.traits=[]; s.av=avenues; s.rnd=random.Random(seed)
        # un point du réseau : x, z, tangente, demi-largeur, distance à la place, côtés permis
        for k in range(150):
            a=math.tau*k/150; s.net.append((PLAZA*math.cos(a),PLAZA*math.sin(a),-math.sin(a),math.cos(a),0.55,0.0,'d'))
        for e in avenues:
            l=math.hypot(e[2]-e[0],e[3]-e[1]); n=max(1,round(l/0.45)); tx,tz=(e[2]-e[0])/l,(e[3]-e[1])/l
            for k in range(n):
                p=(e[0]+(e[2]-e[0])*k/n,e[1]+(e[3]-e[1])*k/n); r=math.hypot(*p)
                if PLAZA+0.4<r<wall-1.2: s.net.append((*p,tx,tz,1.0,(r-PLAZA)*0.8,'gd'))
    def libre(s,r,g=0.12):
        if any(not FRONT-0.05<=math.hypot(*c)<=s.wall-1.4 for c in coins(r)): return False
        (ax,az),(bx,bz)=axes(r)
        if any(math.hypot(r[0]+bx*v*r[4]/2+ax*u,r[1]+bz*v*r[4]/2+az*u)<FRONT-0.05 for v in(-1,1) for u in(-1,0,1)): return False
        if any(touche(r,o,g) for o in s.rects): return False
        rr=math.hypot(r[3],r[4])/2+1.3
        return not any(abs(p[0]-r[0])<rr and abs(p[1]-r[1])<rr and dans(r,p,p[4]+0.06) for p in s.net)
    def route(s,x,z,maxi=45):
        cell=lambda a,b:(round((a+s.R)/G),round((b+s.R)/G)); at=lambda c:(c[0]*G-s.R,c[1]*G-s.R)
        net={}
        for n,p in enumerate(s.net):
            c=cell(p[0],p[1])
            if c not in net or s.net[net[c]][5]>p[5]: net[c]=n
        memo={}
        def mur(c):
            if c not in memo:
                p=at(c); g=0
                if math.hypot(*p)>s.wall-1.6: g=9
                for o in s.rects:
                    if abs(o[0]-p[0])<5 and abs(o[1]-p[1])<5:
                        if dans(o,p,0.5): g=9; break
                        if dans(o,p,1.1): g=max(g,0.5)
                memo[c]=g
            return memo[c]
        dep=cell(x,z); dist={dep:0.0}; de={}; tas=[(0.0,dep)]; best=(1e9,None)
        vs=[(a,b,math.hypot(a,b)*G) for a in range(-2,3) for b in range(-2,3) if math.gcd(a,b)==1]
        while tas:
            d,c=heapq.heappop(tas)
            if d>dist[c]+1e-9: continue
            if d>=best[0] or d>maxi: break
            if c in net:
                t=d+0.5*s.net[net[c]][5]
                if t<best[0]: best=(t,c)
                continue
            for a,b,l in vs:
                n=(c[0]+a,c[1]+b); m=mur(n)
                if m>=9: continue
                nd=d+l*(1+m)
                if nd<dist.get(n,1e9): dist[n]=nd; de[n]=c; heapq.heappush(tas,(nd,n))
        if best[1] is None: return None
        ch=[best[1]]
        while ch[-1]!=dep: ch.append(de[ch[-1]])
        ch=ch[::-1]; pts=[(x,z)]+[at(c) for c in ch[1:-1]]+[s.net[net[ch[-1]]][:2]]
        for _ in range(80):
            q=pts[:]
            for k in range(1,len(pts)-1):
                m=((pts[k-1][0]+2*pts[k][0]+pts[k+1][0])/4,(pts[k-1][1]+2*pts[k][1]+pts[k+1][1])/4)
                if mur(cell(*m))<9: q[k]=m
            pts=q
        return best[0],pts,s.net[net[ch[-1]]][5]
    def trace(s,pts,d0,w,porte):
        """pts : de la porte au réseau."""
        rev=pts[::-1]; L=d0; s.traits.append(dict(pts=rev,w=w))
        for k in range(1,len(rev)):
            a,b=rev[k-1],rev[k]; l=math.hypot(b[0]-a[0],b[1]-a[1])
            if l<1e-6: continue
            n=max(1,round(l/0.45))
            for i in range(1,n+1):
                p=(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n); L+=l/n
                s.net.append((*p,(b[0]-a[0])/l,(b[1]-a[1])/l,0.4,L,'gd'))
    def poser(s,b,veut,portee=5.5):
        w,d=b['rect'][3],b['rect'][4]; best=None
        for p in s.net:
            dd=math.hypot(p[0]-veut[0],p[1]-veut[1])
            if dd>portee+d: continue
            for cote in (1,-1):
                nx,nz=-p[3]*cote,p[2]*cote           # du chemin vers la maison
                if p[6]=='d' and nx*p[0]+nz*p[1]<0: continue
                yaw=math.atan2(-nx,-nz)
                for recul in (0.15,0.45,0.8):
                    h=p[4]+recul+d/2; c=(p[0]+nx*h,p[1]+nz*h); e=math.hypot(c[0]-veut[0],c[1]-veut[1])
                    if e>portee or (best and e-0.9>=best[0]): continue
                    r=[c[0],c[1],yaw,w,d]
                    if not s.libre(r): continue
                    colle=any(touche(r,o,0.9) for o in s.rects)
                    v=e-(0.9 if colle else 0)
                    if not best or v<best[0]: best=(v,r)
        if best: s.rects.append(best[1]); return best[1]
        # Trop loin : il ouvre son chemin.
        for tour in range(90):
            ray=0.35*tour; a=s.rnd.random()*math.tau; c=(veut[0]+ray*math.cos(a)*0.5,veut[1]+ray*math.sin(a)*0.5)
            p=min(s.net,key=lambda q:math.hypot(q[0]-c[0],q[1]-c[1])+0.5*q[5])
            yaw=math.atan2(p[0]-c[0],p[1]-c[1])+s.rnd.uniform(-0.5,0.5)+s.rnd.choice((0,0.9,-0.9))
            r=[c[0],c[1],yaw,w,d]
            if not s.libre(r,0.2): continue
            s.rects.append(r); fx,fz=math.sin(yaw),math.cos(yaw)
            q=s.route(c[0]+fx*(d/2+0.75),c[1]+fz*(d/2+0.75))
            if not q: s.rects.pop(); continue
            s.trace(q[1],q[2],0.36,True); return r
        return None
def ville(city,seed=1):
    av=[list(e) for e in city['plan']['edges'] if e[5]==2]; v=Ville(city['plan']['wall'],av,seed); perdu=0
    for b in sorted(city['buildings'],key=lambda b:b['id']):
        r=v.poser(b,(b['rect'][0],b['rect'][1]))
        if not r: perdu+=1; b['perdu']=1; continue
        ow,od=b['rect'][3:5]; yard=b.get('yard'); (ax,az),_=axes(b['rect'])
        if yard:   # l'atelier : modèle d'un côté, cour de l'autre
            C=ow-yard[3]; sd=1 if (b['pol'][0]-b['rect'][0])*ax+(b['pol'][1]-b['rect'][1])*az>0 else -1; (nx,nz),_=axes(r)
            b['pol']=[r[0]+nx*sd*(ow-C)/2,r[1]+nz*sd*(ow-C)/2,r[2],math.hypot(r[0],r[1]),0,1]; b['yard']=[r[0]-nx*sd*C/2,r[1]-nz*sd*C/2,r[2],yard[3],yard[4]]
        else: b['pol']=[r[0],r[1],r[2],math.hypot(r[0],r[1]),0,1]
        b['rect']=r; cs=coins(r); b['box']=[min(c[0] for c in cs),min(c[1] for c in cs),max(c[0] for c in cs),max(c[1] for c in cs)]
    city['buildings']=[b for b in city['buildings'] if not b.pop('perdu',0)]
    edges=av[:]
    for t in v.traits:
        for a,b in zip(t['pts'],t['pts'][1:]): edges.append([round(a[0],3),round(a[1],3),round(b[0],3),round(b[1],3),t['w'],1])
    city['plan']['edges']=edges; city['plan']['fields']=[f for f in city['plan']['fields'] if not any(dans(r,f,2.5) for r in v.rects) and not any(math.hypot(f[0]-p[0],f[1]-p[1])<2.6 for p in v.net)]
    return city,perdu,len(v.traits)
