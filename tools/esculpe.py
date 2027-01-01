"""Escultura em volume contínuo: junta formas com emendas macias, pinta, calcula o sombreamento das dobras e devolve malha para o Malha."""
import numpy as np
from skimage.measure import marching_cubes
from malha import cor
V=lambda *a:np.array(a,float)
def lin(h,k=1.0): return np.array(cor(h,k)[:3],float)
# ---- formas: cada uma devolve a distância com sinal para P (n,3)
def elip(c,r,R=None):
    c=np.asarray(c,float); r=np.broadcast_to(np.asarray(r,float),3)
    def f(P):
        q=P-c
        if R is not None: q=q@R
        k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/(r*r),axis=1); return np.where(k1>1e-9,k0*(k0-1)/np.maximum(k1,1e-9),-r.min())
    return f
def tubo(pts,r):
    """cadeia de cones arredondados com raio variável"""
    p=np.asarray(pts,float); r=np.atleast_1d(np.asarray(r,float)); r=raios(r,len(p)) if len(r) not in(1,len(p)) else np.broadcast_to(r,len(p))
    def f(P):
        d=np.full(len(P),9.)
        for a,b,ra,rb in zip(p[:-1],p[1:],r[:-1],r[1:]):
            v=b-a; L=max(v@v,1e-12); t=np.clip((P-a)@v/L,0,1); d=np.minimum(d,np.linalg.norm(P-a-t[:,None]*v,axis=1)-(ra+(rb-ra)*t))
        return d
    return f
def curva(pts,n=20):
    """Catmull-Rom pelos pontos"""
    p=np.asarray(pts,float); q=np.r_[2*p[:1]-p[1:2],p,2*p[-1:]-p[-2:-1]]; o=[]
    for i in range(len(p)-1):
        a,b,c,d=q[i:i+4]
        for t in np.linspace(0,1,max(2,n//(len(p)-1)+1))[:None if i==len(p)-2 else -1]: o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o)
def raios(r,n): r=np.atleast_1d(np.asarray(r,float)); return np.interp(np.linspace(0,1,n),np.linspace(0,1,len(r)),r)
def fio(pts,r,n=14): c=curva(pts,n); return tubo(c,raios(r,len(c)))
def caixa(c,t,r=.01,R=None):
    c=np.asarray(c,float); b=np.asarray(t,float)/2-r
    def f(P):
        q=P-c
        if R is not None: q=q@R
        q=np.abs(q)-b; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
    return f
def toro(c,R_,r,eixo=1,esc=(1,1)):
    c=np.asarray(c,float); o=[i for i in range(3) if i!=eixo]
    def f(P): q=P-c; l=np.hypot(q[:,o[0]]/esc[0],q[:,o[1]]/esc[1]); return np.hypot((l-R_)*min(esc),q[:,eixo])-r
    return f
def torno(perfil,c=(0,0,0),esc=(1,1)):
    """sólido de revolução em torno de y, com o perfil (raio,y) fechado no eixo"""
    p=np.asarray(perfil,float); c=np.asarray(c,float)
    p=np.r_[[[0,p[0,1]]],p,[[0,p[-1,1]]]]
    def f(P):
        q=P-c; r=np.hypot(q[:,0]/esc[0],q[:,2]/esc[1]); X=np.c_[r,q[:,1]]; d=np.full(len(P),9.); s=np.zeros(len(P),bool)
        for a,b in zip(p[:-1],p[1:]):
            v=b-a; L=v@v
            if L<1e-12: continue
            if not(a[0]==0 and b[0]==0): t=np.clip((X-a)@v/L,0,1); d=np.minimum(d,np.linalg.norm(X-a-t[:,None]*v,axis=1))
            m=(a[1]>X[:,1])!=(b[1]>X[:,1]); 
            if a[1]!=b[1]: s^=m&(X[:,0]<a[0]+(X[:,1]-a[1])*(b[0]-a[0])/(b[1]-a[1]))
        return np.where(s,-d,d)*min(min(esc),1)
    return f
def plano(n,o): n=np.asarray(n,float); n=n/np.linalg.norm(n); o=np.asarray(o,float); return lambda P:(P-o)@n        # dentro = lado oposto ao vetor
class Esp:
    def __init__(s,f): s.f=f
    def __call__(s,P): return s.f(np.c_[np.abs(P[:,0]),P[:,1:]])
    def tudo(s,P,pinta=False): return s.f.tudo(np.c_[np.abs(P[:,0]),P[:,1:]],pinta)
def esp(f): return Esp(f) if hasattr(f,'tudo') else (lambda P:f(np.c_[np.abs(P[:,0]),P[:,1:]]))            # espelha: descreva só o lado x>0
def ambos(f): return lambda P:np.minimum(f(P),f(P*[-1,1,1]))
def cheia(f,e): return lambda P:np.abs(f(P))-e                            # casca
def inter(*fs): return lambda P:np.max([f(P) for f in fs],0)
def une(*fs): return lambda P:np.min([f(P) for f in fs],0)
def tira(f,g): return lambda P:np.maximum(f(P),-g(P))
def infla(f,e): return lambda P:f(P)-e
def desl(f,g): return lambda P:f(P)-g(P)                                  # relevo
def gira(f,R,o=(0,0,0)): o=np.asarray(o,float); return lambda P:f((P-o)@R+o)
# ---- ruído
_g=np.random.default_rng(7).random((32,32,32)).astype('f4')
def ruido(P,e):
    q=np.asarray(P)*e+100; i=np.floor(q).astype(int); f=q-i; f=f*f*(3-2*f); r=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): r=r+_g[(i[:,0]+a)%32,(i[:,1]+b)%32,(i[:,2]+c)%32]*np.where(a,f[:,0],1-f[:,0])*np.where(b,f[:,1],1-f[:,1])*np.where(c,f[:,2],1-f[:,2])
    return r*2-1
def fbm(P,e,n=3): return sum(ruido(P,e*2.03**k)*.5**k for k in range(n))/(2-.5**(n-1))
passo=lambda x,a,b:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
mistura=lambda a,b,t:a*(1-t[:,None])+b*t[:,None]
class Vol:
    """massa única: une formas com raio de emenda k; a cor vem da forma mais próxima, com borda m"""
    def __init__(s,f,c): s.o=[('+',f,0,c,.004)]
    def u(s,f,k=.03,c=None,m=.004): s.o.append(('+',f,k,c,m)); return s
    def s(s,f,k=.02,c=None,m=.004): s.o.append(('-',f,k,c,m)); return s
    def i(s,f,k=.01): s.o.append(('i',f,k,None,0)); return s
    def r(s,g): s.o.append(('r',g,0,None,0)); return s                       # relevo: g(P) para fora
    def t(s,g): s.o.append(('t',g,0,None,0)); return s                       # pintura: g(P,C) -> C
    def __call__(s,P): return s.tudo(P)[0]
    def tudo(s,P,pinta=False):
        d=None; C=None
        for op,f,k,c,m in s.o:
            if op=='r': d=d-f(P); continue
            if op=='t':
                if pinta: C=f(P,C)
                continue
            e=f(P)
            if d is None:
                d=e
                if pinta: C=np.tile(lin(c),(len(P),1)) if isinstance(c,(str,tuple)) else c(P)
                continue
            if op=='-': e=-e
            if op=='+':
                if k>0: h=np.clip(.5+.5*(d-e)/k,0,1); n=e*h+d*(1-h)-k*h*(1-h)
                else: n=np.minimum(d,e)
                w=passo(d-e,-m,m) if pinta and c is not None else None
            else:
                if k>0: h=np.clip(.5-.5*(d-e)/k,0,1); n=e*h+d*(1-h)+k*h*(1-h)
                else: n=np.maximum(d,e)
                w=passo(e-d,-m,m) if pinta and c is not None else None
            if w is not None: C=mistura(C,lin(c)[None] if isinstance(c,(str,tuple)) else c(P),w)
            d=n
        return d,C
def grad(f,P,e=.0012):
    G=np.zeros_like(P)
    for k in range(3): D=np.zeros(3); D[k]=e; G[:,k]=f(P+D)-f(P-D)
    return G/np.maximum(np.linalg.norm(G,axis=1,keepdims=True),1e-9)
class Cena:
    """peças de um nó; o sombreamento de uma leva em conta as outras"""
    def __init__(s,m,h=.008): s.m=m; s.P=[]; s.h=h; s.fundo=.50 if m.no=='piloto' else .12      # tronco e pernas também ficam de pé, na dança e na abertura: a sombra funda de quem está sentado virava mancha preta na roupa
    def p(s,mat,f,c=None,h=None,liso=2,ao=1.0,brilho=None,alvo=None): s.P.append((mat,f,c,h or s.h,liso,ao)); return s
    def faz(s,ao=True):
        F=[q[1] for q in s.P]; tot=0
        for mat,f,c,h,liso,fa in s.P:
            v=hasattr(f,'tudo'); P,I=malha(f,h)
            if len(P)==0: continue
            pinta=(lambda Q:f.tudo(Q,True)[1]) if v and c is None else (lambda Q:np.tile(lin(c),(len(Q),1))) if isinstance(c,(str,tuple)) else c
            C=pinta(P)
            for _ in range(liso if not isinstance(c,(str,tuple)) else 0):      # borda de tinta nítida: divide só os triângulos onde a cor muda
                P,I,C=refina(f,P,I,C,pinta)
            N=grad(f,P); O=np.ones(len(P))
            if ao:
                for e,w in((.012,.30),(.030,.32),(.065,.30)):
                    d=np.min([g(P+N*e) for g in F],0); O-=w*np.clip(1-d/e,0,1)
            if mat=='pele': fa=fa*.55
            C=np.clip(C*(1-fa*(1-np.clip(O,s.fundo,1)))[:,None]**([.60,1.0,1.10] if mat=='pele' else [.92,1.0,1.03]),0,1)      # a sombra das dobras puxa para o quente
            P,I,N,C=enxuga(P,I,N,C,mat)
            # projeção em caixa para a microtextura
            fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); ax=np.abs(fn).argmax(1); K=I*3+ax[:,None]; u,iv=np.unique(K,return_inverse=True); q=u//3; a=u%3; X=P[q]
            uv=np.where((a==0)[:,None],X[:,[2,1]],np.where((a==1)[:,None],X[:,[0,2]],X[:,[0,1]])); s.m.add(mat,X,N[q],uv,C[q],iv.reshape(-1,3)); tot+=len(I)
        return tot
ALVO=.20; ERRO=.0016
def enxuga(P,I,N,C,mat):
    """tira triângulos onde a forma e a tinta são lisas; guarda bordas de cor e dobras"""
    import meshoptimizer as mo, ctypes as ct
    from meshoptimizer.simplifier import lib      # o pacote não declara os tipos: sem isto o erro (float) não passa
    z,pt=ct.c_size_t,ct.c_void_p; lib.meshopt_simplifyWithAttributes.argtypes=[pt,pt,z,pt,z,z,pt,z,pt,z,pt,z,ct.c_float,ct.c_uint,pt]; lib.meshopt_simplifyWithAttributes.restype=z
    if len(I)<700: return P,I,N,C
    A=np.ascontiguousarray(np.c_[C[:,:3],N].astype('f4')); i=np.ascontiguousarray(I.reshape(-1).astype('u4')); o=np.zeros(len(i),'u4'); p=np.ascontiguousarray(P.astype('f4'))
    E=np.r_[I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]; k=np.abs(C[E[:,0],:3]-C[E[:,1],:3]).max(1)>(.05 if mat=='olho' else .16 if mat not in('madeira','toco','palha','pelo') else 9.); L=np.zeros(len(P),'u1'); L[E[k].ravel()]=1
    n=mo.simplify_with_attributes(o,i,p,A,np.array([PC]*3+[PN]*3,'f4'),vertex_lock=L,target_index_count=int(len(i)*ALVO)//3*3,target_error=ERRO,options=mo.SIMPLIFY_ERROR_ABSOLUTE)
    u,iv=np.unique(o[:n],return_inverse=True); return P[u],iv.reshape(-1,3),N[u],C[u]
PC=.010; PN=.0022
LIM=1.1      # metade da caixa de busca; aumente para peças compridas
def limites(f):
    g=np.linspace(-LIM,LIM,int(56*LIM/1.1)); G=np.stack(np.meshgrid(g,g,g,indexing='ij'),-1).reshape(-1,3); d=f(G); s=d<(g[1]-g[0])*.95; Q=G[s]; e=g[1]-g[0]
    return Q.min(0)-e,Q.max(0)+e
def malha(f,h):
    a,b=limites(f); n=np.maximum(np.ceil((b-a)/h).astype(int)+1,4); X=[a[k]+np.arange(n[k])*h for k in range(3)]
    # avalia grosso e só refina perto da superfície
    B=4; nb=(n+B-1)//B; cx=[a[k]+(np.arange(nb[k])+.5)*B*h-h*.5 for k in range(3)]; G=np.stack(np.meshgrid(*cx,indexing='ij'),-1).reshape(-1,3); d=f(G); D=np.repeat(np.repeat(np.repeat(d.reshape(nb),B,0),B,1),B,2)[:n[0],:n[1],:n[2]].astype('f8').copy()
    M=np.abs(D)<B*h*1.9; ix=np.argwhere(M); 
    for i in range(0,len(ix),400000): q=ix[i:i+400000]; D[q[:,0],q[:,1],q[:,2]]=f(a+q*h)
    if D.min()>=0 or D.max()<=0: return np.zeros((0,3)),np.zeros((0,3),int)
    P,I,_,_=marching_cubes(D,0,spacing=(h,h,h)); P=P+a
    for _ in range(2): N=grad(f,P); P=P-N*np.clip(f(P),-h*.5,h*.5)[:,None]
    t=P[I]; A=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1); I=I[A>1e-10]
    t=P[I]; fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); s=(fn*grad(f,t.mean(1))).sum(1); I=I[:,::-1] if np.median(np.sign(s))<0 else I
    return P,I
def refina(f,P,I,C,pinta,lim=.24):
    E=np.sort(np.r_[I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]],1); u,iv=np.unique(E,axis=0,return_inverse=True); iv=iv.reshape(3,-1).T; mk=np.abs(C[u[:,0]]-C[u[:,1]]).max(1)>lim
    if not mk.any(): return P,I,C
    Q=P[u[mk]].mean(1); Q=Q-grad(f,Q)*np.clip(f(Q),-.004,.004)[:,None]; id=np.full(len(u),-1); id[mk]=len(P)+np.arange(mk.sum()); e=id[iv]; n=(e>=0).sum(1); o=[I[n==0]]
    t=I[n==3]; m=e[n==3]; o+=[np.c_[t[:,0],m[:,0],m[:,2]],np.c_[m[:,0],t[:,1],m[:,1]],np.c_[m[:,2],m[:,1],t[:,2]],m]
    for k in range(3):      # um lado marcado
        s=(n==1)&(e[:,k]>=0); a,b,c=I[s,k],I[s,(k+1)%3],I[s,(k+2)%3]; q=e[s,k]; o+=[np.c_[a,q,c],np.c_[q,b,c]]
        s=(n==2)&(e[:,k]<0); a,b,c=I[s,k],I[s,(k+1)%3],I[s,(k+2)%3]; q1=e[s,(k+1)%3]; q2=e[s,(k+2)%3]; o+=[np.c_[a,b,q1],np.c_[a,q1,q2],np.c_[q2,q1,c]]
    P=np.r_[P,Q]; return P,np.concatenate(o),np.r_[C,pinta(Q)]
