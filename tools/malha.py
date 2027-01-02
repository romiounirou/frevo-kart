"""Construtor de malhas: acumula geometria por (nó, material) e grava .glb para o Godot."""
import json, struct, math
import numpy as np, shapely
from shapely.geometry import Polygon
LISOS=('parede','parede_nova','parede_torre','reboco','concreto','cimento','tinta','pedra','cais','moldura','laje','tijolo')      # texturas que se repetem e não têm lado certo
def desvira(mat,P,U,N,I,todas=False):
    """O Godot guarda a base de cada canto (tangente, binormal, normal) como um giro, e perto de meia volta a conta perde a normal: a parede aparece preta, iluminada ao contrário. Textura espelhada em parede em pé cai bem aí. Troca o lado da textura nas peças em que isso resolve. Devolve (UV, m² trocados)."""
    if not (todas or mat in LISOS) or len(P)==0: return U,0.0
    I=np.asarray(I).reshape(-1,3).astype('i8'); Q=np.asarray(P,'f8'); V=np.asarray(U,'f8'); a=Q[I[:,0]]; e1=Q[I[:,1]]-a; e2=Q[I[:,2]]-a; d1=V[I[:,1]]-V[I[:,0]]; d2=V[I[:,2]]-V[I[:,0]]; det=d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0]
    n=np.cross(e1,e2); ar=np.linalg.norm(n,axis=1); n/=np.maximum(ar,1e-12)[:,None]; t=(e1*d2[:,1:]-e2*d1[:,1:])*np.sign(det)[:,None]; t/=np.maximum(np.linalg.norm(t,axis=1),1e-12)[:,None]
    s=t[:,0]+np.cross(n,t)[:,1]; vale=(np.abs(det)>1e-12)&(ar>1e-7); k=np.where(vale,((n[:,2]+s<-.9995)*1.0-(n[:,2]-s<-.9995))*ar*.5,0.0)      # o traço da base chega a -1 na meia volta; trocar o lado da textura inverte s
    if not (k>0).any(): return U,0.0
    g=np.arange(len(Q))      # peças ligadas pelos cantos trocam juntas
    while True:
        h=g.copy(); np.minimum.at(h,I.ravel(),np.repeat(g[I].min(1),3))
        if (h==g).all(): break
        g=h
    s=np.bincount(g[I[:,0]],k,len(Q)); troca=s[g]>0
    if not troca.any(): return U,0.0
    U=np.array(U); U[troca,0]*=-1; return U,float(s[s>0].sum())
def cor(h,k=1.0):
    if not isinstance(h,str): return h
    h=h.lstrip('#'); return tuple(min(1,int(h[i:i+2],16)/255*k) for i in(0,2,4))
class Malha:
    def __init__(s): s.b={}; s.no='geral'; s.T=None
    def add(s,mat,P,N,UV,C,I):
        P=np.asarray(P,float).reshape(-1,3); N=np.asarray(N,float).reshape(-1,3)
        if len(P)==0: return
        if s.T is not None:
            M,t=s.T; P=P@M.T+t; N=N@np.linalg.inv(M)
            N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
            if np.linalg.det(M)<0: I=np.asarray(I).reshape(-1,3)[:,::-1]
        C=np.asarray(C,float)
        if C.ndim==1: C=np.tile(C,(len(P),1))
        if C.shape[1]==3: C=np.c_[C,np.ones(len(P))]
        d=s.b.setdefault((s.no,mat),[[],[],[],[],[],0])
        d[0].append(P.astype('f4'));d[1].append(N.astype('f4'));d[2].append(np.asarray(UV,'f4').reshape(-1,2));d[3].append((np.clip(C,0,1)*255+.5).astype('u1'))
        d[4].append(np.asarray(I,'u4').ravel()+d[5]); d[5]+=len(P)
    # ---- primitivas ----
    def quad(s,mat,a,b,c,d,col,uv=None):
        """a,b,c,d anti-horário visto de fora"""
        a,b,c,d=map(np.asarray,(a,b,c,d)); n=np.cross(b-a,d-a); l=np.linalg.norm(n)
        if l<1e-9: n=np.cross(c-b,d-b); l=np.linalg.norm(n)
        if l<1e-9: return
        if uv is None: uv=[(0,np.linalg.norm(d-a)),(np.linalg.norm(b-a),np.linalg.norm(d-a)),(np.linalg.norm(b-a),0),(0,0)]
        s.add(mat,[a,b,c,d],[n/l]*4,uv,cor(col),[0,1,2,0,2,3])
    def tris(s,mat,P,col,uv=None,suave=False):
        """P: (n,3,3)"""
        P=np.asarray(P,float); 
        if len(P)==0: return
        N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); l=np.linalg.norm(N,axis=1); ok=l>1e-9; P=P[ok]; N=N[ok]/l[ok][:,None]
        if uv is None: uv=P[:,:,[0,2]]
        else: uv=np.asarray(uv)[ok]
        s.add(mat,P.reshape(-1,3),np.repeat(N,3,0),uv.reshape(-1,2),cor(col),np.arange(len(P)*3))
    def caixa(s,mat,c,t,col,rot=0,base=True,faces='xXyYzZ'):
        """c=centro, t=tamanho, rot em torno de Y"""
        x,y,z=np.asarray(t)/2; cs,sn=math.cos(rot),math.sin(rot)
        f=lambda q:(c[0]+q[0]*cs+q[2]*sn,c[1]+q[1],c[2]-q[0]*sn+q[2]*cs)
        F={'Z':[(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],'z':[(x,-y,-z),(-x,-y,-z),(-x,y,-z),(x,y,-z)],'X':[(x,-y,z),(x,-y,-z),(x,y,-z),(x,y,z)],'x':[(-x,-y,-z),(-x,-y,z),(-x,y,z),(-x,y,-z)],'Y':[(-x,y,z),(x,y,z),(x,y,-z),(-x,y,-z)],'y':[(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z)]}
        for k in faces:
            if k=='y' and not base: continue
            s.quad(mat,*[f(q) for q in F[k]],col)
    def torno(s,mat,perfil,c,col,n=16,ang=2*math.pi,a0=0,esc=(1,1),duro=30):
        """perfil [(raio,y)...] de baixo para cima; quinas acima de `duro` graus ficam vivas"""
        p=np.asarray(perfil,float); D=np.diff(p,axis=0); L=np.maximum(np.hypot(*D.T),1e-9); nn=np.c_[D[:,1],-D[:,0]]/L[:,None]
        V=[];Nn=[];vs=np.r_[0,np.cumsum(L)]; rows=[]
        for i in range(len(p)-1):
            for j,k in((i,i-1),(i+1,i+1)):
                m=nn[i]
                if 0<=k<len(nn) and np.dot(nn[i],nn[k])>math.cos(math.radians(duro)): m=nn[i]+nn[k]; m=m/np.linalg.norm(m)
                rows.append((p[j],m,vs[j]))
        a=a0+np.linspace(0,ang,n+1); ca,sa=np.cos(a),np.sin(a); P=[];N=[];U=[];I=[]
        for q,(pt,m,v) in enumerate(rows):
            P.append(np.c_[c[0]+pt[0]*ca*esc[0],np.full(n+1,c[1]+pt[1]),c[2]-pt[0]*sa*esc[1]]); N.append(np.c_[m[0]*ca/esc[0],np.full(n+1,m[1]),-m[0]*sa/esc[1]]); U.append(np.c_[a*max(p[:,0].max(),.1),np.full(n+1,-v)])
        for i in range(0,len(rows),2):
            for j in range(n):
                A=i*(n+1)+j; I+=[A,A+1,A+n+2,A,A+n+2,A+n+1]
        N=np.concatenate(N); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9); s.add(mat,np.concatenate(P),N,np.concatenate(U),cor(col),I)
    def esfera(s,mat,c,r,col,n=16,m=10,e=1.0,f=None):
        """superelipsoide; e<1 fica mais quadrada; f(P)->P deforma"""
        r=np.broadcast_to(np.asarray(r,float),3); u=np.linspace(-math.pi,math.pi,n+1); v=np.linspace(-math.pi/2,math.pi/2,m+1); U,V=np.meshgrid(u,v)
        g=lambda w,q:np.sign(w)*np.abs(w)**q
        P=np.stack([g(np.cos(V),e)*g(np.cos(U),e)*r[0],g(np.sin(V),e)*r[1],-g(np.cos(V),e)*g(np.sin(U),e)*r[2]],-1)
        if f is not None: P=f(P)
        s.grade(mat,P+np.asarray(c),col,uv=np.stack([U*r[0],-V*r[1]],-1))
    def grade(s,mat,P,col,uv=None,inv=False):
        """malha suave a partir de grade (m,n,3)"""
        m,n=P.shape[:2]; i=np.arange((m-1)*n).reshape(m-1,n)[:,:-1].ravel()
        I=np.stack([i,i+1,i+n+1,i,i+n+1,i+n],-1).reshape(-1,3)
        if inv: I=I[:,::-1]
        Q=P.reshape(-1,3); N=np.zeros_like(Q); fn=np.cross(Q[I[:,1]]-Q[I[:,0]],Q[I[:,2]]-Q[I[:,0]])
        for k in range(3): np.add.at(N,I[:,k],fn)
        # costura fechada
        N=N.reshape(m,n,3)
        if np.allclose(P[:,0],P[:,-1],atol=1e-5): t=N[:,0]+N[:,-1]; N[:,0]=t; N[:,-1]=t
        for e in(0,-1):
            if np.allclose(P[e],P[e,0],atol=1e-5): N[e]=N[e].sum(0)
        N=N.reshape(-1,3); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
        if uv is None: uv=np.stack(np.meshgrid(np.arange(n),np.arange(m)),-1)
        c=cor(col); c=np.asarray(c)
        s.add(mat,Q,N,uv,c.reshape(-1,c.shape[-1]) if c.ndim==3 else c,I)
    def tubo(s,mat,pts,r,col,n=8,tampa=True):
        p=np.asarray(pts,float); r=np.broadcast_to(np.asarray(r,float),len(p)); T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)
        up=np.array([0,1.,0]) if abs(T[0][1])<.9 else np.array([1.,0,0]); u=np.cross(up,T[0]);u/=np.linalg.norm(u); G=[]; a=np.linspace(0,2*math.pi,n+1); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
        for i in range(len(p)):
            u=u-T[i]*np.dot(u,T[i]); u/=np.linalg.norm(u); w=np.cross(T[i],u); G.append(p[i]+r[i]*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*w))
        G=np.array(G); uv=np.stack([np.tile(a*r.mean(),(len(p),1)),np.tile(L[:,None],(1,n+1))],-1); s.grade(mat,G,col,uv)
        if tampa:
            for k,o in((0,1),(-1,0)):
                q=G[k][:-1]; t=[(p[k],q[(j+o)%n],q[(j+1-o)%n]) for j in range(n)]; s.tris(mat,np.array(t),col)
    def extrude(s,mat,poly,y0,y1,col,tampa=True,fundo=False,mt=None,uvv=0):
        """prisma vertical a partir de polígono (x,z)"""
        for p in partes(poly):
            for r,ext in [(p.exterior,1)]+[(q,0) for q in p.interiors]:
                c=np.asarray(r.coords)[:,:2]; 
                if (area2(c)>0)==bool(ext): c=c[::-1]      # exterior horário em (x,z) => normal p/ fora
                u=0
                for a,b in zip(c,c[1:]):
                    l=math.hypot(*(b-a)); s.quad(mat,(a[0],y0,a[1]),(b[0],y0,b[1]),(b[0],y1,b[1]),(a[0],y1,a[1]),col,[(u,0),(u+l,0),(u+l,-(y1-y0)),(u,-(y1-y0))]); u+=l
            if tampa: s.chapa(mt or mat,p,y1,col)
            if fundo: s.chapa(mt or mat,p,y0,col,baixo=True)
    def chapa(s,mat,poly,y,col,baixo=False,uv=None):
        t=triang(poly)
        if len(t)==0: return
        P=np.zeros((len(t),3,3)); P[:,:,0]=t[:,:,0]; P[:,:,2]=t[:,:,1]; P[:,:,1]=y(t[:,:,0],t[:,:,1]) if callable(y) else y
        if baixo: P=P[:,::-1]
        s.tris(mat,P,col,uv(P) if uv else None)
    def perfil(s,mat,poly2,o,ex,ey,ez,prof,col):
        """extruda contorno 2D (u,v) no plano (ex,ey) com profundidade ao longo de ez (normal p/ fora)"""
        o,ex,ey,ez=(np.asarray(q,float) for q in(o,ex,ey,ez)); f=lambda c,w:o+c[:,[0]]*ex+c[:,[1]]*ey+w*ez
        dir=np.dot(np.cross(ex,ey),ez)>0
        for p in partes(poly2):
            t=triang(p); 
            if len(t):
                q=t.reshape(-1,2); A=f(q,prof).reshape(-1,3,3); 
                s.tris(mat,A[:,::-1] if dir else A,col,q.reshape(-1,3,2)[:,::-1]*[1,-1] if dir else q.reshape(-1,3,2)*[1,-1])
            for r,ext in [(p.exterior,1)]+[(q,0) for q in p.interiors]:
                c=np.asarray(r.coords)[:,:2]
                if (area2(c)>0)!=bool(ext): c=c[::-1]
                if not dir: c=c[::-1]
                A=f(c,0);B=f(c,prof)
                for i in range(len(c)-1): s.quad(mat,A[i],A[i+1],B[i+1],B[i],col)
    def com(s,M=None,t=(0,0,0)):
        return _T(s,np.eye(3) if M is None else np.asarray(M,float),np.asarray(t,float))
    def grava(s,arq,mats=None):
        nos={}; bv=[];ac=[];ms=[];mi={};blob=bytearray()
        def put(a,alvo,tipo,ct,mm=False,norm=False,passo=0):
            while len(blob)%4: blob.append(0)
            bv.append(dict(buffer=0,byteOffset=len(blob),byteLength=a.nbytes,target=alvo)); blob.extend(a.tobytes()); d=dict(bufferView=len(bv)-1,componentType=ct,count=len(a) if a.ndim>1 else a.size,type=tipo)
            if passo: bv[-1]['byteStride']=passo
            if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
            if norm: d['normalized']=True
            ac.append(d); return len(ac)-1
        nt=0
        for (no,mat),(P,N,U,C,I,_) in s.b.items():
            P,N,U,C,I=map(np.concatenate,(P,N,U,C,I)); nt+=len(I)//3; U=desvira(mat,P,U,N,I)[0].astype('f4')
            if mat not in mi: mi[mat]=len(ms); ms.append(dict(name=mat,pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.8),doubleSided=mat.startswith(('folha','tecido','gradil'))))
            nos.setdefault(no,[]).append(dict(attributes=dict(POSITION=put(P,34962,'VEC3',5126,True),NORMAL=put(np.c_[np.round(np.clip(N,-1,1)*127),np.zeros(len(N))].astype('i1'),34962,'VEC3',5120,norm=True,passo=4),TEXCOORD_0=put(U,34962,'VEC2',5126),COLOR_0=put(C,34962,'VEC4',5121,norm=True)),indices=put(I.astype('u2'),34963,'SCALAR',5123) if len(P)<65535 else put(I.astype('u4'),34963,'SCALAR',5125),material=mi[mat]))
        nodes=[];meshes=[];piv=getattr(s,'pivos',{})
        for no,pr in nos.items():
            meshes.append(dict(name=no,primitives=pr)); d=dict(name=no,mesh=len(meshes)-1)
            if no in piv: d['translation']=[float(v) for v in piv[no]]
            nodes.append(d)
        g=dict(asset=dict(version='2.0',generator='frevo-kart'),extensionsUsed=['KHR_mesh_quantization'],scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=ms,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(blob))])
        j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); blob+=b'\0'*(-len(blob)%4)
        with open(arq,'wb') as f: f.write(struct.pack('<III',0x46546C67,2,28+len(j)+len(blob))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(blob),0x004E4942)+blob)
        return nt
class _T:
    def __init__(s,m,M,t): s.m,s.M,s.t=m,M,t
    def __enter__(s):
        s.v=s.m.T
        if s.v is None: s.m.T=(s.M,s.t)
        else: s.m.T=(s.v[0]@s.M,s.v[0]@s.t+s.v[1])
        return s.m
    def __exit__(s,*a): s.m.T=s.v
def rotY(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rotX(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def rotZ(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def area2(c): return float(np.sum(c[:-1,0]*c[1:,1]-c[1:,0]*c[:-1,1]))
def partes(g):
    if g is None or g.is_empty: return []
    if g.geom_type=='Polygon': return [g] if g.area>1e-4 else []
    return [p for q in getattr(g,'geoms',[]) for p in partes(q)]
def triang(poly):
    """triângulos (n,3,2) com normal para +Y quando mapeados em (x,z)"""
    out=[]
    for p in partes(poly):
        if len(p.interiors)==0 and len(p.exterior.coords)==4: t=np.asarray(p.exterior.coords)[None,:3,:2]
        else:
            q=shapely.constrained_delaunay_triangles(p); t=[np.asarray(k.exterior.coords)[:3,:2] for k in q.geoms]; 
            if not t: continue
            t=np.array(t)
        a=(t[:,1,0]-t[:,0,0])*(t[:,2,1]-t[:,0,1])-(t[:,2,0]-t[:,0,0])*(t[:,1,1]-t[:,0,1]); t=t.copy(); t[a>0]=t[a>0][:,::-1]; out.append(t)
    return np.concatenate(out) if out else np.zeros((0,3,2))
