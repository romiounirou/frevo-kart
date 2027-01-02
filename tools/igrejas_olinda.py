"""Três igrejas de Olinda para a pista "Ladeira da Sé": Carmo, São Pedro e Misericórdia.
Referencial de cada uma: origem no chão, no meio da fachada; x para a direita de quem olha, y para cima, z para fora; metros reais.
As medidas foram lidas em fotos retificadas pelos pontos de fuga, com a escala presa à largura do contorno no mapa."""
import math, random, numpy as np, shapely, shapely.affinity as af
from shapely.geometry import Polygon, LineString, Point, box
from malha import *
from casario import contorno, folha, anel, cimalha, barras, telhas_borda, rasas, X, Y, Z, MO
PD='pedra'; RB='reboco'; PA='parede'; MD='madeira'; TE='#d9a98c'
ESP=np.diag([-1.,1.,1.]); EU=np.eye(3)
# ------------------------------------------------------------------ desenho no plano
def uni(*g): return shapely.union_all([q for q in g if q is not None])
def arc(cx,cy,r,a0,a1,n=10,ry=None): return [(cx+r*math.cos(t),cy+(r if ry is None else ry)*math.sin(t)) for t in np.radians(np.linspace(a0,a1,n))]
def esp(L): return [(-x,y) for x,y in L[::-1]]
def simet(R): return Polygon(R+esp(R)).buffer(0)      # contorno inteiro a partir da metade direita, de baixo para cima
def curva(P,n=5):
    """linha lisa que passa pelos pontos lidos da foto"""
    P=np.asarray(P,float); Q=np.r_[[2*P[0]-P[1]],P,[2*P[-1]-P[-2]]]; o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]; o+=[tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)) for t in np.arange(n)/n]
    return o+[tuple(P[-1])]
def bf(g,e): return g.buffer(e,quad_segs=2).simplify(.006)
def fita(P,w): return LineString(P).buffer(w,cap_style='flat',join_style='round',quad_segs=2)
def quadri(cx,cy,a,b=None,k=.52): b=b or a; return uni(*[Point(cx+u*a*(1-k),cy+v*b*(1-k)).buffer(a*k,4) for u,v in((1,0),(-1,0),(0,1),(0,-1))],box(cx-a*.4,cy-b*.4,cx+a*.4,cy+b*.4))
def _R(w,f): return (w*w/4+f*f)/(2*f)
def abat(xc,w,y0,y1,f,n=9):
    """vão de verga abatida: y1 é o topo no meio, f a flecha"""
    R=_R(w,f); a=math.degrees(math.asin(w/2/R)); return Polygon([(xc-w/2,y0),(xc+w/2,y0)]+arc(xc,y1-R,R,90-a,90+a,n)).buffer(0)
def arco(xc,w,y,f,n=11):
    """linha em arco abatido, da esquerda para a direita: pontas em y, meio em y+f"""
    R=_R(w,f); a=math.degrees(math.asin(w/2/R)); return arc(xc,y+f-R,R,90+a,90-a,n)
def chanfro(x0,x1,y0,y1,c): return Polygon([(x0+c,y0),(x1-c,y0),(x1,y0+c),(x1,y1-c),(x1-c,y1),(x0+c,y1),(x0,y1-c),(x0,y0+c)])
# ------------------------------------------------------------------ peças
def rel(m,mat,g,z0,z1,col): m.perfil(mat,g,(0,0,z0),X,Y,Z,z1-z0,col)
def costas(m,mat,g,z,col):
    """a face de trás de uma parede"""
    q=triang(g).reshape(-1,2); m.tris(mat,np.c_[q,np.full(len(q),z)].reshape(-1,3,3),col,(q*[-1,-1]).reshape(-1,3,2))
def bl(m,mat,x0,x1,y0,y1,z0,z1,col,faces='xXYZ',o=None):
    """bloco pelos limites; a textura corre com a posição, sem repetir o mesmo canto"""
    u,v=(x0,-y1) if o is None else o; h,w,d=y1-y0,x1-x0,z1-z0
    F=dict(Z=((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1),w,h),z=((x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0),w,h),X=((x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1),d,h),x=((x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0),d,h),Y=((x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0),w,d),y=((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1),w,d))
    for f in faces: a,b,c,e,l,t=F[f]; m.quad(mat,a,b,c,e,col,[(u,v+t),(u+l,v+t),(u+l,v),(u,v)])
def cantaria(m,x0,x1,y0,y1,z0,z1,col,alt=.5,sem=1,var=.12,esc=0.,faces='xXZ',mat=PD):
    """pilastra ou quina de pedra aparelhada, fiada por fiada, cada pedra com o seu tom; esc = parte de pedras enegrecidas"""
    rg=random.Random(sem); r2=random.Random(sem+977); n=max(1,round((y1-y0)/alt))
    for i in range(n): k=1+rg.uniform(-var,var)-(rg.random()<esc)*.24; t=r2.uniform(-1,1)*.05; c=cor(col,k); bl(m,mat,x0,x1,y0+(y1-y0)*i/n,y0+(y1-y0)*(i+1)/n,z0,z1,(c[0]*(1+t*.4),c[1],c[2]*(1-t*1.8)),faces,(rg.uniform(0,2.4),rg.uniform(0,2.4)))
def degraus_caixa(m,x0,x1,y,z0,z1,col,L,mat=PD,faces='xXYyZ'):
    """pilha de tabuleiros de larguras diferentes (capitéis, bases, golas): L=[(altura, saliência)…] de baixo para cima"""
    for h,p in L: bl(m,mat,x0-p,x1+p,y,y+h,z0,z1+p,col,faces); y+=h
    return y
def varre(m,mat,P,perf,col,z=0.,pontas=True):
    """moldura de perfil [(avanço, altura)…] que corre por uma curva no plano da fachada, da esquerda para a direita"""
    P=np.asarray(P,float); d=np.diff(P,axis=0); l=np.hypot(*d.T); d/=l[:,None]; n=np.c_[-d[:,1],d[:,0]]; N=np.r_[n[:1],n[:-1]+n[1:],n[-1:]]; N/=np.hypot(*N.T)[:,None]
    if len(n)>1: N[1:-1]/=np.maximum((n[1:]*N[1:-1]).sum(1),.45)[:,None]
    u=np.r_[0,np.cumsum(l)]; S=[np.c_[P+N*b,np.full(len(P),z+a)] for a,b in perf]; v=np.r_[0,np.cumsum([math.hypot(c-a,e-b) for (a,b),(c,e) in zip(perf,perf[1:])])]
    for j in range(len(perf)-1):
        for i in range(len(P)-1): m.quad(mat,S[j][i],S[j][i+1],S[j+1][i+1],S[j+1][i],col,[(u[i],-v[j]),(u[i+1],-v[j]),(u[i+1],-v[j+1]),(u[i],-v[j+1])])
    if pontas:
        t=triang(Polygon(perf).buffer(0)).reshape(-1,2)
        for i,s in((0,-1),(-1,1)):
            Q=np.c_[P[i]+N[i]*t[:,[1]],z+t[:,0]].reshape(-1,3,3); k=np.cross(Q[:,1]-Q[:,0],Q[:,2]-Q[:,0])[:,:2]@d[i]*s<0; Q[k]=Q[k][:,::-1]; m.tris(mat,Q,col,t.reshape(-1,3,2))
def cornija(m,mat,x0,x1,zt,zf,y,perf,col,faces='fdte'):
    """cornija moldada que dá a volta num corpo de planta retangular, com os cantos em meia-esquadria"""
    q=lambda a,b:[(x0-a,y+b,zf+a),(x1+a,y+b,zf+a),(x1+a,y+b,zt-a),(x0-a,y+b,zt-a)]
    for (a,b),(c,d) in zip(perf,perf[1:]):
        A,B=q(a,b),q(c,d)
        for i,f in enumerate('fdte'):
            if f in faces: j=(i+1)%4; m.quad(mat,A[i],A[j],B[j],B[i],col)
C1=[(0,0),(.07,0),(.07,.09),(.11,.13),(.11,.20),(.24,.30),(.34,.36),(.34,.45),(.38,.47),(.38,.53),(0,.58)]      # cornija grande
C2=[(0,0),(.05,0),(.05,.07),(.13,.14),(.18,.17),(.18,.24),(0,.27)]                                      # cornija miúda
def esc(P,k,ky=None): return [(a*k,b*(ky or k)) for a,b in P]
def voluta(m,mat,x,y,r,z,p,col,s=1,n=1.6,a0=90,disco=True,k=.9):
    """rolo de voluta: o disco e, em relevo, a espiral"""
    if disco: rel(m,mat,Point(x,y).buffer(r,4),z,z+p,col)
    q=[(x+s*r*(.90-.78*t)*math.cos(math.radians(a0)+2*math.pi*n*t),y+r*(.90-.78*t)*math.sin(math.radians(a0)+2*math.pi*n*t)) for t in np.linspace(0,1,int(9*n)+1)]
    rel(m,mat,LineString(q).buffer(r*.10,quad_segs=1),z+p-.01,z+p+r*.14,cor(col,k))
def facetado(m,mat,perf,c,col,n=8,duro=35,nervo=0.,nc=None):
    """corpo de n gomos planos (tambor e cúpula oitavada): perf (distância da face ao eixo, y) de baixo para cima; nervo = grossura das quinas em relevo"""
    p=np.asarray(perf,float); D=np.diff(p,axis=0); L=np.maximum(np.hypot(*D.T),1e-9); nn=np.c_[D[:,1],-D[:,0]]/L[:,None]; vs=np.r_[0,np.cumsum(L)]; h=math.pi/n; R=[]
    for i in range(len(nn)):
        for j,k in((i,i-1),(i+1,i+1)):
            q=nn[i]
            if 0<=k<len(nn) and nn[i]@nn[k]>math.cos(math.radians(duro)): q=nn[i]+nn[k]; q=q/np.linalg.norm(q)
            R.append((p[j],q,vs[j]))
    for k in range(n):
        a=k*2*h; e=np.array([math.cos(a),0,-math.sin(a)]); t=np.array([-math.sin(a),0,-math.cos(a)]); P=[];N=[];U=[];I=[]
        for (r,y),q,v in R:
            for s in(-1,1): P.append(np.asarray(c)+e*r+t*(s*r*math.tan(h))+[0,y,0]); N.append(e*q[0]+np.array([0,q[1],0])); U.append((s*r*math.tan(h)+k*1.7,-v))
        for i in range(0,len(R),2): A=i*2; I+=[A,A+1,A+3,A,A+3,A+2]
        m.add(mat,P,N,U,cor(col),I)
        if nervo: b=a+h; m.tubo(mat,[(c[0]+r/math.cos(h)*math.cos(b),c[1]+y,c[2]-r/math.cos(h)*math.sin(b)) for r,y in perf],nervo,nc or col,4,False)
def agulha(m,x,y,z,b,h,col,mat=PD,bola=1.):
    """pináculo: gola, agulha de quatro faces e a bolinha da ponta; b = largura do pé, h = altura toda"""
    r=b*.115*bola; H=h-r*1.7; q=b*.5
    for (a,c),(d,e) in zip(((q,0),(q*.92,h*.05),(q*.62,h*.13),(q*.62,h*.16)),((q*.92,h*.05),(q*.62,h*.13),(q*.62,h*.16),(q*.13,H))):
        for k in range(4):
            u,v=[(1,1),(1,-1),(-1,-1),(-1,1)][k],[(1,-1),(-1,-1),(-1,1),(1,1)][k]; m.quad(mat,(x+u[0]*a,y+c,z+u[1]*a),(x+v[0]*a,y+c,z+v[1]*a),(x+v[0]*d,y+e,z+v[1]*d),(x+u[0]*d,y+e,z+u[1]*d),col)
    if bola: m.esfera(mat,(x,y+h-r,z),r,col,6,4)
def pinhao(m,x,y,z,h,r,col,mat=PD,pe=True,n=8):
    """pinha de pedra das igrejas: plinto, bojo, colo, segundo bojo e ponta"""
    if pe: bl(m,mat,x-r*1.05,x+r*1.05,y,y+h*.13,z-r*1.05,z+r*1.05,col,'xXYzZ'); y+=h*.13; h*=.87
    m.torno(mat,[(r*.72,0),(r*.52,.05*h),(r*.46,.10*h),(r*.95,.24*h),(r,.32*h),(r*.62,.46*h),(r*.40,.52*h),(r*.36,.58*h),(r*.72,.68*h),(r*.66,.76*h),(r*.30,.82*h),(r*.34,.87*h),(r*.22,.94*h),(0,h)],(x,y,z),col,n)
def sino(m,x,y,z,r,h,col='#3d5a50'):
    m.torno('metal_velho',[(r,0),(r*.99,h*.05),(r*.80,h*.18),(r*.64,h*.42),(r*.56,h*.72),(r*.46,h*.86),(r*.22,h*.93),(0,h*.95)],(x,y,z),col,12); m.torno('metal_velho',[(0,.02),(r*.9,.02)],(x,y,z),'#16150f',12)
    m.caixa(MD,(x,y+h+.10,z),(r*2.9,.18,.20),'#4b3a2c',faces='yYzZ'); m.caixa('ferro',(x,y+h*.97,z),(.08,.12,.08),'#2a2c2c',faces='xXzZ')
def almofada(m,x0,x1,y0,y1,z,col,h=.05,b=.10,mat=MD,moldura=.05):
    """almofada em relevo com a sua moldura; b grande = ponta de diamante"""
    if moldura: q=box(x0-moldura,y0-moldura,x1+moldura,y1+moldura); rel(m,mat,q.difference(box(x0,y0,x1,y1)),z-.005,z+.03,cor(col,1.12))
    b=min(b,(x1-x0)*.48,(y1-y0)*.48); A=[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)]; B=[(x0+b,y0+b,z+h),(x1-b,y0+b,z+h),(x1-b,y1-b,z+h),(x0+b,y1-b,z+h)]
    for i in range(4): j=(i+1)%4; m.quad(mat,A[i],A[j],B[j],B[i],cor(col,(.82,.95,1.12,.95)[i]))
    m.quad(mat,*B,col)
def agua(m,g,p0,gr,col=TE,baixo=None):
    """uma água de telhado sobre o polígono g (x,z): passa por p0 e sobe na direção gr (inclinação em x e em z); devolve a altura em (x,z)"""
    G=math.hypot(*gr); k=math.hypot(1,G)/G; e=(-gr[1]/G,gr[0]/G); y=lambda x,z:p0[1]+gr[0]*(x-p0[0])+gr[1]*(z-p0[2])
    m.chapa('telha',g,y,col,uv=lambda P:np.stack([P[...,0]*e[0]+P[...,2]*e[1],-P[...,1]*k],-1))
    if baixo: m.chapa(MD,g,lambda x,z:y(x,z)-.07,baixo,baixo=True)
    return y
def lado_e(m,x0,z0=0.): return m.com(rotY(-math.pi/2),(x0,0,z0))      # face esquerda: o x do plano cresce para a frente
def lado_d(m,x0,z0=0.): return m.com(rotY(math.pi/2),(x0,0,z0))       # face direita: o x do plano cresce para trás
def cruzeta(m,x,y,z,h,l,e,col,yb=.68,hb=None,mat=PD,ez=None):
    """cruz de haste quadrada: altura h, braços l de ponta a ponta na fração yb da altura"""
    ez=ez or e; hb=hb or e; bl(m,mat,x-e/2,x+e/2,y,y+h,z-ez/2,z+ez/2,col,'xXYzZ'); y1=y+h*yb
    for a,b in((x-l/2,x-e/2),(x+e/2,x+l/2)): bl(m,mat,a,b,y1-hb/2,y1+hb/2,z-ez/2,z+ez/2,col,'xXYyzZ')
def garrafa(m,x,y,z,h,r,col,mat=PD,n=9):
    """pinha de um bojo só, de gargalo comprido, sobre um pé quadrado"""
    bl(m,mat,x-r*.95,x+r*.95,y,y+.09*h,z-r*.95,z+r*.95,col,'xXYzZ'); m.torno(mat,[(r*.62,.09*h),(r*.50,.13*h),(r*.86,.22*h),(r,.32*h),(r*.90,.42*h),(r*.56,.55*h),(r*.36,.68*h),(r*.28,.80*h),(r*.36,.84*h),(r*.24,.92*h),(0,h)],(x,y,z),cor(col,.96),n)
def escorrido(m,P,y0,y1,col,sujo,sem=1,mat=RB,du=.17,ny=7,f=.9):
    """pano de muro velho ao longo da linha P (x,z), de y0 a y1 (número ou função do comprimento): a chuva escorre de cima e deixa riscos escuros; a cor vai nos vértices"""
    P=np.asarray(P,float); L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; rg=np.random.default_rng(sem); s=[0.]
    while s[-1]<L[-1]: s.append(s[-1]+du*rg.uniform(.5,1.6))
    s=np.array(s[:-1]); s=np.sort(np.r_[L,s[[np.abs(L-u).min()>.05 for u in s]]]); n=len(s); x,z=np.interp(s,L,P[:,0]),np.interp(s,L,P[:,1]); Y1=np.array([y1(u) if callable(y1) else y1 for u in s]); c0,c1=np.array(cor(col)[:3]),np.array(cor(sujo)[:3])
    onda=.5+.5*np.sin(s*1.7+sem)*np.sin(s*.61+2.*sem); risco=np.clip(rg.beta(.9,.9,n)*.75+onda*.45,0,1); comp=.20+rg.random(n)**1.6*2.2*(.35+onda); Q=np.zeros((ny,n,3)); C=np.zeros((ny,n,3)); U=np.zeros((ny,n,2))
    for j,v in enumerate(np.linspace(0,1,ny)**1.25):
        y=Y1+(y0-Y1)*v; h=Y1-y; k=risco*np.clip(1.25-h/comp,0,1)**.8; k=np.maximum(k,rg.random(n)**5*.7); k=np.maximum(k,np.clip(1-(y-y0)/.6,0,1)*.35*rg.random(n)); k=np.maximum(k,(.55+.45*rg.random(n))*(j==0)); Q[j]=np.c_[x,y,z]; C[j]=c0*(1-f*k)[:,None]+c1*(f*k)[:,None]; U[j]=np.c_[s,-y]
    m.grade(mat,Q,C,U)
def descasca(m,P,y0,y1,sem=1,claro='#d3d4cb',escuro='#3b3c36',fc=(.07,.34,.30),fe=(.46,.12,.04),mat=RB,e=.036,pe=.0045):
    """muro velho ao longo da linha P (x,z): ilhas de cal que ainda não caiu (claro) e de bolor (escuro), recortadas de um ruído; fc e fe = parte da parede que cada uma toma no alto, no meio e no pé; y1 pode ser função do comprimento"""
    P=np.asarray(P,float); d=np.diff(P,axis=0); l=np.hypot(*d.T); L=np.r_[0,np.cumsum(l)]; rg=np.random.default_rng(sem); Y=y1 if callable(y1) else lambda u:y1+0*u; H=float(Y(0.))-y0; nu,nv=int(L[-1]/e),int(H/e)
    def ruido(b,sv):
        g=np.hypot(np.fft.fftfreq(nv)[:,None]*sv,np.fft.fftfreq(nu)[None]); g[0,0]=1; r=np.fft.ifft2(np.fft.fft2(rg.standard_normal((nv,nu)))/g**b).real; o=np.empty(r.size); o[np.argsort(r,axis=None)]=np.linspace(0,1,r.size); return o.reshape(nv,nu)
    v=(np.arange(nv)+.5)/nv
    for f,b,sv,c,z in((fc,.92,1.3,claro,.008),(fe,.86,4.5,escuro,.014)):
        M=ruido(b,sv)>1-np.interp(v,(0,.45,1),f)[:,None]; C=[]
        for j in range(nv):      # linha por linha: cada trecho cheio vira uma caixa
            q=np.flatnonzero(np.diff(np.r_[0,M[j].astype(int),0])); C+=[box(u0*e,j*e,u1*e,(j+1)*e) for u0,u1 in zip(q[::2],q[1::2])]
        G=shapely.union_all(C).simplify(e*.72)
        for i in range(len(d)):
            t=d[i]/l[i]; n=np.array([t[1],-t[0]]); K=G.intersection(box(L[i],0,L[i+1],H)); K=uni(*[k for k in getattr(K,'geoms',[K]) if k.area>pe and k.geom_type=='Polygon'])
            if K.is_empty: continue
            q=triang(K).reshape(-1,2); k=rg.uniform(.94,1.05); Q=np.c_[P[i,0]+t[0]*(q[:,0]-L[i])+n[0]*z,Y(q[:,0])-q[:,1],P[i,1]+t[1]*(q[:,0]-L[i])+n[1]*z].reshape(-1,3,3); s=np.cross(Q[:,1]-Q[:,0],Q[:,2]-Q[:,0])[:,[0,2]]@n<0; U=np.c_[q[:,0],q[:,1]].reshape(-1,3,2); Q[s]=Q[s][:,::-1]; U[s]=U[s][:,::-1]; m.tris(mat,Q,cor(c,k),U)
def beira(m,x0,x1,y,z,col=TE,prof=.36,passo=.205,cai=.15,fundo=.3,k=4,luz=True):
    """a ponta das telhas de capa e canal na beira do telhado, com a massa escura por baixo e o forro (fundo = largura dele)"""
    n=max(2,int((x1-x0)/passo)); u=np.arange(n*k+1)/k; xs=x0+(x1-x0)*u/n; on=.075*np.abs(np.cos(math.pi*u)); o=np.ones(len(xs)); a=np.c_[xs,y+on,z*o]; b=np.c_[xs,y+on*.9+cai,(z-prof)*o]; c=np.c_[xs,y+on-.035,z*o]; tx=lambda q,v:np.c_[q[:,0],v*o[:len(q)]]
    m.grade('telha',np.stack([a,b]),col,uv=np.stack([tx(a,0),tx(b,-prof)])); m.grade('telha',np.stack([c,a]),cor(col,.60),uv=np.stack([tx(c,0),tx(a,-.03)]))
    i=slice(None,None,max(1,k//2)); d=c[i]-[0,.0,.014]; e=np.c_[d[:,0],np.full(len(d),y-.07),d[:,2]]; m.grade(MO,np.stack([e,d]),'#40302a',uv=np.stack([tx(e,.1),tx(d,0)]))
    if fundo: m.quad(MD,(x0,y-.07,z-fundo),(x1,y-.07,z-fundo),(x1,y-.07,z-.014),(x0,y-.07,z-.014),'#43342b')
# ------------------------------------------------------------------ Carmo
def carmo(m,chao=None,portao=False):
    # Fachada 22,8 m (duas torres de 5,1 x 6,4 m e corpo de 12,6 m), 56 m de fundo; cornija a 13,1 m, frontão a 17,4 m, cruz a 19 m, torres a 18,2 m e remates a 22,9 m; cumeeira da nave a 15,9 m, beira do convento a 9,8 m. Estimados: fundos, lado direito em parte e a rampa da escadaria (chao(x,z) = altura do terreno em relação à soleira, se quiser que cruzeiro e degraus o sigam); portao=True liga o portãozinho da direita, fora do contorno.
    BR='#f3f0e4'; PE='#cba56a'; PS='#85704c'; VI='#4d2527'
    for s in(-1,1): _torre_carmo(m,s,BR,PE,PS)
    _corpo_carmo(m,BR,PE,PS,VI); _nave_carmo(m,BR,PE,PS,VI); _portada_carmo(m,PE,PS); _adro_carmo(m,chao)
    if portao: _portao_carmo(m,BR)
def obelisco(m,x,y,z,b,hb,h,col,esc,mat=PD):
    """obelisco: dado com capa, agulha de quatro faces e a bolinha; b = largura do dado, hb = altura do dado, h = altura toda"""
    k=b*.5; bl(m,mat,x-k,x+k,y,y+hb*.66,z-k,z+k,col,'xXZz'); A=b*.60; B=b*.40; y1=y+hb*.66; N=[(1,1),(1,-1),(-1,-1),(-1,1)]
    r=max(.05,b*.115); q=b*.36; t=b*.085; H=[(k,y1),(A,y1+hb*.12),(A,y1+hb*.24),(q,y+hb),(t,y+h-1.7*r)]
    for i in range(4):
        a,c=N[i],N[(i+1)%4]
        for j,((d,e),(f,g)) in enumerate(zip(H,H[1:])): m.quad(mat,(x+a[0]*d,e,z+a[1]*d),(x+c[0]*d,e,z+c[1]*d),(x+c[0]*f,g,z+c[1]*f),(x+a[0]*f,g,z+a[1]*f),esc if j in(1,2) else cor(col,(1,.97,1,.97)[i]))
    m.esfera(mat,(x,y+h-r,z),r,esc,6,3)
def urna(m,x,y,z,h,r,col,mat=PD,n=7): m.torno(mat,[(r*.8,0),(r*.8,.12*h),(r*.45,.2*h),(r*.95,.42*h),(r,.55*h),(r*.7,.78*h),(r*.25,.94*h),(0,h)],(x,y,z),col,n)
def esplaiada(m,x,y0,y1,w,z,col,vw=.42,vh=1.25,d=.85):
    """janelinha de moldura chanfrada para dentro, com o vão estreito no fundo"""
    o=box(x-w/2,y0,x+w/2,y1); i=box(x-w/2+.17,y0+.17,x+w/2-.17,y1-.17); rel(m,PD,o.difference(i),z-.01,z+.05,col); a=i.bounds; c=(y0+y1)/2+.05; b=(x-vw/2,c-vh/2,x+vw/2,c+vh/2); A=[(a[0],a[1],z+.05),(a[2],a[1],z+.05),(a[2],a[3],z+.05),(a[0],a[3],z+.05)]; B=[(b[0],b[1],z-d),(b[2],b[1],z-d),(b[2],b[3],z-d),(b[0],b[3],z-d)]
    for k in range(4): j=(k+1)%4; m.quad(PD,A[k],A[j],B[j],B[k],cor(col,(.98,.86,.70,.92)[k]))
    m.quad(RB,*B,'#17130f'); return i
def _torre_carmo(m,s,BR,PE,PS):
    x0,x1=(6.3,11.4) if s>0 else (-11.4,-6.3); zf,zt=0.,-6.4; xc,zc=(x0+x1)/2,(zf+zt)/2; r=.10; u0=.14
    F=(('f',0.,2.55,3.2,1.20),('o',s*math.pi/2,3.2,2.55,1.15),('i',-s*math.pi/2,3.2,2.55,1.15),('t',math.pi,2.55,3.2,1.20))      # frente, lado de fora, lado de dentro, trás
    for k,(n,a,W,D,Q) in enumerate(F):
        with m.com(rotY(a),(xc,0,zc)):
            yb={'f':-4,'o':-4,'i':12.6,'t':9.4}[n]; J=[]; P=D-r
            if n=='f': J=[esplaiada(m,.03,1.40,4.05,1.66,P,cor(PE,.93)),esplaiada(m,.03,8.10,10.50,1.66,P,cor(PE,.93))]
            if n=='o' and s>0: J=[esplaiada(m,u,9.8,11.7,.95,P,'#ece6d6',.32,1.45,.8) for u in(-1.28,1.28)]
            w=box(-W+.02,yb,W-.02,13.45); rel(m,PA,w.difference(uni(*J)) if J else w,P-.4,P,BR)
            if n=='o' and s<0: g=Polygon(contorno('c',3.3,5.2,12.0)); rel(m,PA,bf(g,.14).difference(g),P-.01,P+.04,BR); g=Polygon(contorno('c',1.9,5.2,10.4)); rel(m,PA,bf(g,.08).difference(g),P-.01,P+.03,BR)      # arcos cegos do lado do convento
            # andar dos sinos, recuado: um arco na frente, dois nos lados
            Pu=D-u0-.06; A=[Polygon(contorno('c',1.35,13.72,16.50))] if n in 'ft' else [af.translate(Polygon(contorno('c',.78 if s>0 else .92,13.86,16.42)),u,0) for u in((-1.28,1.28) if s>0 else (-1.05,1.05))]
            w=box(-W+u0+.02,13.5,W-u0-.02,17.2); rel(m,PA,w.difference(uni(*A)),Pu-.55,Pu,BR); costas(m,RB,box(-W+.7,13.5,W-.7,17.2).difference(uni(*A)),Pu-.55,'#8a8272')
            for g in A:
                b=g.bounds; h=(b[2]-b[0])/2; c=(b[0]+b[2])/2
                if n in 'ft': rel(m,PD,bf(g,.11).difference(g).difference(box(-9,0,9,13.72)),Pu-.01,Pu+.04,PE)
                for t in(-1,1): bl(m,PD,c+t*(h+.05)-.13,c+t*(h+.05)+.13,b[3]-h-.08,b[3]-h+.02,Pu-.40,Pu+.07,PE,'xXYyZ')
            if n=='o' and s>0: cantaria(m,-.50,.50,13.7,17.1,Pu-.02,Pu+.05,PE,.68,70,.05,0,'xXZ')
            # quinas de cantaria, pedestais e o capitel de rolos
            for t in(-1,1):
                a0,b0=(-W,-W+Q) if t<0 else (W-Q,W); fc='XZ' if t<0 else 'xZ'; e=.07 if s<0 else .03; cantaria(m,a0,b0,max(yb,1.60),13.20,D-.25,D,PE,.58,int(100+10*k+t+s*3),.055,e,fc); a1,b1=(a0+u0,b0) if t<0 else (a0,b0-u0); cantaria(m,a1,b1,13.75,17.1,D-u0-.25,D-u0,PE,.56,int(200+10*k+t+s*3),.055,e,fc)
                if yb<0: bl(m,PD,a0-.27,b0+.27,-4,1.24,D-.2,D+.27,PE,'xXZY'); degraus_caixa(m,a0,b0,1.24,D-.2,D,PE,[(.10,.20),(.12,.24),(.06,.12),(.08,.15)],PD)
                bl(m,PD,a0-.03,b0+.03,13.18,13.28,D-.2,D+.03,PS,'xXyZ')
                for u in(a0+.13,b0-.05) if t<0 else (a0+.05,b0-.13): m.tubo(PD,[(u,13.50,D-.25),(u,13.50,D+.20)],.20,cor(PE,.94),7); m.tubo(PD,[(u,13.50,D+.19),(u,13.50,D+.23)],.085,PS,5)
    CM=[(0,0),(.05,0),(.05,.07),(.09,.10),(.09,.22),(.16,.28),(.16,.33)]; cornija(m,PD,x0,x1,zt,zf,13.34,CM,PE); cornija(m,PD,x0,x1,zt,zf,13.67,[(.16,0),(.27,.03),(.27,.12),(-.2,.20)],PS)
    # entablamento alto, terraço, caixa com cantos de pedra, cúpula, remate e obeliscos
    G=(x0+u0,x1-u0,zt+u0,zf-u0); cornija(m,PD,*G,17.03,[(0,0),(.04,0),(.04,.16),(.08,.20),(.08,.26),(.01,.28),(.01,.56),(.07,.60),(.07,.68),(.13,.76)],PE); cornija(m,PD,*G,17.79,[(.13,0),(.22,.12),(.22,.19),(.27,.22),(.27,.33),(-.5,.42)],PS); m.chapa('cimento',box(x0+.2,zt+.2,x1-.2,zf-.2),18.19,'#9a917f')
    m.chapa(RB,box(x0+.4,zt+.4,x1-.4,zf-.4),13.72,'#7d7566'); m.chapa(RB,box(x0+.4,zt+.4,x1-.4,zf-.4),17.1,'#57503f',baixo=True)
    if s<0: sino(m,xc,14.35,zf-.80,.52,1.0,'#5f8a78')
    b=1.93; bl(m,RB,xc-b,xc+b,18.15,18.84,zc-b,zc+b,'#ece7d9','xXZz'); bl(m,PD,xc-b-.08,xc+b+.08,18.82,18.94,zc-b-.08,zc+b+.08,PE,'xXyZz'); bl(m,PD,xc-b-.13,xc+b+.13,18.94,19.08,zc-b-.13,zc+b+.13,PS,'xXYyZz')
    m.torno(RB,[(1.76,0),(1.76,.10),(1.72,.12),(1.72,.50)]+[(1.72*math.cos(t),.50+1.78*math.sin(t)) for t in np.radians((15,30,45,60,75))]+[(0,2.28)],(xc,19.06,zc),'#e6e1d3',18)
    bl(m,PD,xc-.36,xc+.36,21.26,21.50,zc-.36,zc+.36,PE,'xXYzZ'); obelisco(m,xc,21.50,zc,.50,.42,1.42,PE,PS)
    for a in(-1,1):
        for c in(-1,1): obelisco(m,xc+a*2.05,18.18,zc+c*2.70,.76,.98,2.95,PE,PS); x,z=xc+a*1.74,zc+c*1.74; bl(m,PD,x-.23,x+.23,18.15,18.84,z-.23,z+.23,PE,'xXZz'); obelisco(m,x,19.07,z,.42,.36,1.58,PE,PS)
def _corpo_carmo(m,BR,PE,PS,VI):
    CL='#e2c795'
    pt=Polygon(contorno('c',3.24,0,5.42)); jn=[box(s*3.68-.715,8.03,s*3.68+.715,9.92) for s in(-1,1)]; ni=Polygon(contorno('c',.84,8.10,10.25))
    F=simet([(4.60,13.0),(4.42,13.40),(4.55,13.70),(4.62,13.95),(4.62,14.30)]+curva([(4.62,14.30),(4.50,14.68),(4.30,15.06),(4.07,15.34),(3.65,15.74)],2)[1:]+curva([(3.65,15.74),(3.47,15.53),(3.27,15.39),(2.90,15.27),(2.64,15.32),(2.42,15.51),(2.25,15.82),(2.20,16.10),(2.25,16.39)],2)[1:]+curva([(2.24,16.40),(2.07,16.33),(1.75,16.31),(1.42,16.34),(1.10,16.50),(1.00,16.76)],2)+[(1.09,16.98),(1.05,17.18),(.92,17.32),(.76,17.37),(.58,17.33),(.42,17.18),(.42,17.36),(0,17.36)])
    rel(m,PA,box(-6.38,-4,6.38,13.4).difference(box(-5.7,12.9,5.7,14)).difference(uni(pt,*jn,ni)),-.62,0,BR); costas(m,RB,box(-6.35,12.5,6.35,12.9),-.62,'#d8d2c2')
    # ---- portal: colunas sobre pedestais, arco e o entablamento com ressaltos
    rel(m,PD,box(-6.35,-4,6.35,.16),-.01,.62,cor(PE,.82)); rel(m,PD,box(-2.55,0,2.55,5.90).difference(bf(pt,.33)),-.01,.05,cor(PE,1.02))
    for s in(-1,1):
        for x in(4.70,2.83):
            x*=s; bl(m,PD,x-.36,x+.36,.16,.92,0,.72,PE,'xXZ'); bl(m,PD,x-.41,x+.41,.92,1.04,0,.77,cor(PE,.85),'xXYyZ'); rel(m,PD,box(x-.27,1.0,x+.27,5.9),-.01,.06,PE); _coluna(m,x,1.04,5.90,.42,.215,PE)
        a,b=sorted((s*5.10,s*5.75)); cantaria(m,a,b,1.04,5.62,0,.13,PE,.62,31+s,.07,0); bl(m,PD,a-.05,b+.05,.16,1.04,0,.24,PE); degraus_caixa(m,a,b,5.60,0,.13,PE,[(.07,.03),(.08,.0),(.08,.06),(.09,.10)],PD)
    ENT=[(.10,.02,1.),(.10,.05,.96),(.24,.0,1.),(.07,.10,.9),(.10,.22,.8)]
    def ent(x0,x1,zf):
        y=5.90
        for h,p,k in ENT: bl(m,PD,x0-p,x1+p,y,y+h,0,zf+p,cor(PE,k),'xXyZ'); y+=h
        bl(m,PD,x0-.36,x1+.36,y,y+.12,0,zf+.36,PS,'xXYyZ'); return y+.12
    ent(-5.86,5.86,.16)
    for s in(-1,1):
        for x in(4.70,2.83): y=ent(s*x-.30,s*x+.30,.56); obelisco(m,s*x,y-.02,.42,.48,.52,1.28,cor(PE,.95),PS)
    # arco da porta, impostas e a pilastrinha com obelisco
    rel(m,PD,bf(pt,.36).difference(pt).difference(box(-9,-9,9,3.86)),-.02,.14,PE); g=bf(pt,.36).difference(bf(pt,.27)).difference(box(-9,-9,9,3.86)); rel(m,PD,g,.13,.18,cor(PE,.88)); rel(m,PD,Polygon([(-.17,5.36),(.17,5.36),(.24,5.90),(-.24,5.90)]),0,.27,cor(PE,.95))
    for s in(-1,1): a,b=sorted((s*1.62,s*2.33)); bl(m,PD,a,b,.16,3.72,-.02,.14,PE); [bl(m,PD,a+.13+.25*k,a+.33+.25*k,1.2,3.5,.14,.17,cor(PE,1.05),'xXYyZ') for k in(0,1)]; bl(m,PD,a-.06,b+.06,.16,1.0,-.02,.22,PE); degraus_caixa(m,a,b,3.70,-.45,.14,PE,[(.08,.04),(.08,.09),(.12,.14)],PD); obelisco(m,s*2.12,3.97,.12,.24,.22,.78,PE,PS)
    # folhas em ponta de diamante com cordões e a bandeira rendada
    rel(m,MD,pt,-.52,-.44,VI); m.caixa(MD,(0,1.95,-.40),(.16,3.6,.10),cor(VI,1.25),faces='xXZ'); m.caixa(MD,(0,3.86,-.38),(3.24,.20,.14),cor(VI,1.25),faces='yYZ')
    for s in(-1,1):
        for a,b in((.55,1.95),(2.20,3.50)): almofada(m,min(s*.32,s*1.38),max(s*.32,s*1.38),a,b,-.44,VI,.13,.45,moldura=.08)
        g=Polygon(arc(0,3.80,1.42,0,90,7)+[(0,3.98),(1.42,3.98)]).buffer(0); g=Polygon([(.20,4.05)]+[(1.36*math.cos(t),3.80+1.36*math.sin(t)) for t in np.radians(np.linspace(78,11,7))]).buffer(0); g=g if s>0 else af.scale(g,-1,1,origin=(0,0)); rel(m,MD,g.difference(g.buffer(-.07)),-.45,-.39,cor(VI,1.3)); c=g.centroid; almofada(m,c.x-.30,c.x+.30,c.y-.24,c.y+.24,-.44,VI,.10,.24,moldura=.04)
    # ---- janelas e nicho
    for s,v in zip((-1,1),jn):
        x=s*3.68; rel(m,PD,box(x-1.06,7.70,x+1.06,10.24).difference(v),-.01,.08,PE); rel(m,PD,box(x-.90,7.86,x+.90,10.10).difference(v),-.01,.13,cor(PE,1.06)); _frontaozinho(m,x,10.24,1.27,11.30,.83,PE,PS); rel(m,MD,v,-.36,-.30,'#38241f')
        for t in(-1,1): [almofada(m,x+min(t*.10,t*.60),x+max(t*.10,t*.60),a,a+.42,-.30,'#38241f',.05,.12,moldura=.03) for a in(8.14,8.74,9.34)]
        m.caixa(MD,(x,8.97,-.28),(.07,1.85,.05),'#2a1a16',faces='xXZ')
    rel(m,PD,box(-.875,7.06,.875,10.46).difference(ni),-.01,.10,PE); i=box(-.62,7.26,.62,10.40); rel(m,PD,bf(ni,.14).difference(ni).difference(box(-9,0,9,8.10)),.09,.15,CL); rel(m,PD,box(-.875,7.06,.875,10.46).difference(i),.09,.14,cor(PE,1.06)); _frontaozinho(m,0,10.46,1.08,11.62,.76,PE,PS)
    rel(m,PD,ni,-.45,-.40,cor(PE,.78)); [rel(m,PD,Polygon([(0,9.84),(.40*math.cos(t-.13),9.84+.40*math.sin(t-.13)),(.40*math.cos(t+.13),9.84+.40*math.sin(t+.13))]),-.41,-.33,CL) for t in np.radians(np.linspace(12,168,7))]; bl(m,PD,-.42,.42,9.76,9.84,-.45,.13,CL,'yYZ')
    m.esfera(PD,(0,7.84,.06),(.40,.40,.26),CL,12,8); m.torno(RB,[(.21,0),(.24,.06),(.19,.35),(.21,.62),(.24,.86),(.20,1.02),(.08,1.10)],(0,8.18,-.10),'#efe9da',9,esc=(1,.72)); m.esfera(RB,(0,9.38,-.08),(.095,.125,.10),'#efe6d3',7,5); m.torno(RB,[(.10,0),(.11,.16),(.06,.30)],(-.17,8.92,.05),'#e7dfcc',6); m.esfera(RB,(-.17,9.30,.05),.07,'#efe6d3',6,4)
    # ---- pilastras de cima, cornija e gárgulas
    for s in(-1,1):
        a,b=sorted((s*5.05,s*5.72)); cantaria(m,a,b,6.6,11.88,0,.12,PE,.60,61+s,.08,.05); degraus_caixa(m,a,b,11.86,0,.12,PE,[(.07,.03),(.08,.0),(.08,.06),(.09,.10)],PD)
        m.tubo(PD,[(s*6.08,12.02,.0),(s*6.08,12.10,.92)],[.13,.17],cor(PE,.72),8); m.tubo(PD,[(s*6.08,12.10,.90),(s*6.08,12.11,.99)],.20,PS,8); m.tubo(PD,[(s*6.08,12.11,.98),(s*6.08,12.11,1.0)],.10,'#1d1812',6)
    G=(-5.79,5.79,-.3,.12); cornija(m,PD,*G,12.16,[(0,0),(.03,0),(.03,.10),(.08,.13),(.08,.20),(.02,.22),(.02,.46),(.09,.51),(.09,.58),(.16,.62)],PE,'fde'); cornija(m,PD,*G,12.78,[(.16,0),(.30,.10),(.30,.17),(.40,.20),(.40,.30),(-.62,.36)],PS,'fde'); m.chapa(PD,box(-6.15,-.55,6.15,-.29),13.08,PS)
    # ---- frontão de volutas
    lv=uni(*[Point(s*4.08,14.0).buffer(.55,5) for s in(-1,1)]); D=bf(F,-.33); FR=F.difference(D).difference(box(-4.02,12,4.02,13.9)).difference(box(-5,12,5,13.06)); rel(m,PA,F.difference(box(-9,0,9,12.9)),-.50,-.05,BR); rel(m,PD,uni(FR,lv).difference(box(-9,0,9,13.0)),-.54,.03,PE); costas(m,RB,F.difference(box(-9,0,9,12.9)),-.54,'#cdc6b4')
    g=bf(F,-.05).difference(bf(F,-.12)).intersection(FR).difference(lv); rel(m,PD,g,.02,.075,cor(PE,.82)); rel(m,PD,bf(F,-.23).difference(bf(F,-.29)).intersection(FR).difference(lv),.02,.06,cor(PE,1.05))
    for s in(-1,1):
        c=Point(s*4.08,14.0); rel(m,PD,c.buffer(.52,5).difference(c.buffer(.40,5)),.02,.09,cor(PE,.92)); m.esfera(PD,(s*4.08,14.0,.0),(.36,.36,.12),cor(PE,1.05),12,6); voluta(m,PD,s*.76,17.04,.33,.0,.09,PE,s,1.7,90,k=.72); bl(m,PD,s*4.08-.55,s*4.08+.55,13.06,13.46,-.4,.06,cor(PE,.9),'xXYZ')
        urna(m,s*1.93,16.62,-.25,.80,.17,PS); bl(m,PD,s*1.93-.20,s*1.93+.20,16.30,16.64,-.45,-.05,cor(PE,.8),'xXYZz'); urna(m,s*.76,17.35,-.25,.36,.10,PS)
        b=.34; bl(m,PD,s*5.3-b,s*5.3+b,13.06,13.66,-.2-b,.10+b*.5,PE,'xXZz'); bl(m,PD,s*5.3-b-.05,s*5.3+b+.05,13.64,13.74,-.25-b,.15+b*.5,PS,'xXYyZz'); obelisco(m,s*5.3,13.72,-.12,.50,.68,2.40,PE,PS)
    for a,b,h in((.42,17.30,.10),(.34,17.40,.20),(.20,17.60,.14)): bl(m,PD,-a,a,b,b+h,-.52+(.42-a)*.6,.06-(.42-a)*.6,cor(PE,.85),'xXYyZz')
    cruzeta(m,0,17.70,-.23,1.30,.82,.16,cor(PE,.72),.74,.20,PD,.16)
def _coluna(m,x,y0,y1,z,r,col):
    """coluna jônica: base ática, fuste com anel, capitel de dois rolos e ábaco"""
    h=y1-y0; bl(m,PD,x-r*1.5,x+r*1.5,y0,y0+.10,z-r*1.5,z+r*1.5,col,'xXYZz'); m.torno(PD,[(r*1.42,.10),(r*1.46,.15),(r*1.36,.20),(r*1.16,.23),(r*1.26,.28),(r*1.10,.32),(r,.36),(r*1.0,1.46),(r*1.12,1.50),(r*1.12,1.58),(r*.99,1.62),(r*.86,h-.50),(r*.98,h-.47),(r*.98,h-.43),(r*.86,h-.40),(r*1.15,h-.28),(r*1.25,h-.20)],(x,y0,z),col,12)
    for s in(-1,1): u=x+s*r*1.22; m.tubo(PD,[(u,y1-.26,z-r*1.15),(u,y1-.26,z+r*1.20)],.125,cor(col,.94),8); m.tubo(PD,[(u,y1-.26,z+r*1.18),(u,y1-.26,z+r*1.36)],.055,cor(col,.75),6)
    bl(m,PD,x-r*1.62,x+r*1.62,y1-.14,y1,z-r*1.45,z+r*1.45,col,'xXYyZz')
def _frontaozinho(m,x,y,w,yt,xp,PE,PS):
    """cornija, frontãozinho côncavo de duas volutas e as três pinhas"""
    varre(m,PD,[(x-w+.13,y),(x+w-.13,y)],[(0,0),(.12,0),(.12,.05),(.17,.10),(.20,.13),(.20,.20)],PE,.0); varre(m,PD,[(x-w,y+.20),(x+w,y+.20)],[(.20,0),(.27,.03),(.27,.09),(0,.13)],PS,0)
    y+=.30; h=yt-y; R=curva([(w-.10,y),(w*.62,y+h*.14),(w*.42,y+h*.36),(w*.30,y+h*.66),(w*.27,y+h*.98)],3); g=af.translate(simet(R),x,0); rel(m,PD,g,-.01,.10,PE); rel(m,PD,g.difference(g.buffer(-.09,quad_segs=2)),.09,.16,cor(PE,.88)); m.esfera(PD,(x,y+h*.34,.12),(.16,.13,.06),cor(PE,.92),8,4)
    for s in(-1,1): voluta(m,PD,x+s*.21,yt-.10,.15,.09,.08,PE,s,1.3,k=.72); bl(m,PD,x+s*xp-.10,x+s*xp+.10,y-.05,y+h*.42,.0,.20,PE,'xXYZ'); urna(m,x+s*xp,y+h*.42,.10,.52,.105,cor(PE,.8))
    bl(m,PD,x-.16,x+.16,yt-.06,yt+.05,0,.20,PS,'xXYyZ'); urna(m,x,yt+.04,.10,.50,.13,cor(PE,.8))
def _nave_carmo(m,BR,PE,PS,VI):
    AL='#efede4'; yc=15.9; gl,gz=.4176,.0105; ye=lambda x,z:yc+gl*x+gz*(z+1); gd=.469; yd=lambda x,z:yc-gd*x+gz*(z+1); zA,zB,zC=-6.5,-35.5,-55.8; H=('telha',.16,cor(TE,.92),6)
    # telhado: água da esquerda (desce até a beira do convento, com o canto de trás em tacaniça) e água da direita
    agua(m,Polygon([(0,-.52),(-6.2,-.52),(-6.2,zA),(-11.42,zA),(-11.42,-7.75),(-14.55,-7.75),(-13.34,zC-.3),(-6.5,-49.),(-6.5,zB-.25),(0,zB-.25)]),(0,yc,-1.),(gl,gz)); agua(m,Polygon([(0,-.52),(0,zB-.25),(11.75,zB-.25),(11.75,zA),(6.2,zA),(6.2,-.52)]),(0,yc,-1.),(-gd,gz)); m.tubo(H[0],[(0,yc+.04,-.52),(0,ye(0,zB)+.04,zB-.25)],*H[1:])
    # parede da direita: vãos em arco no alto, janelinhas e pilastras de pedra
    with lado_d(m,11.4):
        V=[af.translate(Polygon(contorno('c',2.0,8.15,10.1)),u,0) for u in(9.9,15.4,21.4)]; J=[box(u-.5,8.15,u+.5,8.9) for u in(12.6,18.3)]; yt=lambda u:yd(11.4,-u)-.05; rel(m,PA,Polygon([(6.3,-4),(-zB,-4),(-zB,yt(-zB)),(6.3,yt(6.3))]).difference(uni(*V,*J)),-.45,0,AL)
        for v in V: rel(m,PA,bf(v,.12).difference(v),-.01,.04,AL); rel(m,RB,v,-.44,-.40,'#2a2a2c')
        for j in J: rel(m,RB,j,-.44,-.40,'#2a2520')
        for u,y1 in((12.5,6.95),(18.3,6.95),(24.4,10.2),(34.6,10.2)): cantaria(m,u-.6,u+.6,1.5,y1,0,.14,PE,1.1,int(u*10),.05); bl(m,PD,u-.8,u+.8,-4,1.5,0,.28,PE)
        cimalha(m,6.4,24.0,7.0,AL,.7,mat=PD)
    m.quad('telha',(11.75,yd(11.75,zA)-.09,zA),(11.75,yd(11.75,zB)-.09,zB-.25),(11.75,yd(11.75,zB),zB-.25),(11.75,yd(11.75,zA),zA),cor(TE,.8))
    # frente recuada do convento, com a janela em arco, e o pano que a liga à torre
    bl(m,PA,-11.45,-11.2,-4,ye(-11.4,-7.5)-.06,-8.1,-6.2,AL,'x',(0,-ye(-11.4,-7.5)))
    v=af.translate(Polygon(contorno('c',1.24,6.95,9.40)),-12.74,0); q=lambda x:ye(x,-8.)-.05; rel(m,PA,Polygon([(-14.2,-4),(-6.2,-4),(-6.2,q(-6.2)),(-14.2,q(-14.2))]).difference(v),-8.45,-8.0,AL); rel(m,PD,bf(v,.26).difference(v),-8.01,-7.93,PE); rel(m,MD,v,-8.42,-8.38,'#5a2a28'); rel(m,RB,bf(v,-.05).difference(box(-20,0,0,8.80)),-8.39,-8.36,'#33383a'); m.caixa(MD,(-12.74,7.87,-8.36),(.05,1.84,.04),'#3c1b1a',faces='xXZ'); rel(m,MO,box(-14.2,6.22,-12.75,6.32),-8.01,-7.95,'#d2ccbd')
    m.quad('telha',(-14.55,ye(-14.55,-7.75)-.10,-7.74),(-11.42,ye(-11.42,-7.75)-.10,-7.74),(-11.42,ye(-11.42,-7.75)+.02,-7.74),(-14.55,ye(-14.55,-7.75)+.02,-7.74),cor(TE,.75))
    # lado do convento, que corre 1,4 grau aberto: janelinhas altas, faixa e os três arcos do térreo
    L=47.8; yb=ye(-14.2,-8.)-.06
    with m.com(rotY(-math.pi/2-.0251),(-14.2,0,-8.0)):
        ws=(3.4,7.7,11.9,16.0,20.1,24.4,28.9,34.8,37.5,40.0,45.0); J=[box(-w-.34,7.4 if i not in(3,7,8) else 6.5,-w+.34,8.62) for i,w in enumerate(ws)]; A=[af.translate(Polygon(contorno('c',2.1,-.6,5.0)),-w,0) for w in ws[1:4]]; K=[box(-w-.5,2.0,-w+.5,3.6) for w in(24.4,30.,35.6,41.)]
        rel(m,PA,box(-L,-4,0,yb).difference(uni(*J,*A,*K)),-.45,0,AL); cimalha(m,-L,0,5.62,AL,.6)
        for j in J: b=j.bounds; rel(m,MO,box(b[0]-.12,b[1]-.12,b[2]+.12,b[1]),-.01,.07,'#d8d2c4'); rel(m,MD,j,-.34,-.30,'#54302c'); m.caixa(MD,((b[0]+b[2])/2,(b[1]+b[3])/2,-.28),(.06,b[3]-b[1],.04),'#e2dccd',faces='xXZ')
        for a in A: rel(m,PA,bf(a,.14).difference(a),-.01,.05,AL); folha(m,a.intersection(box(-99,-1,0,3.7)),-.32,VI,1.,2,3); rel(m,RB,a.intersection(box(-99,3.82,0,9)),-.40,-.34,'#2b2624'); b=a.bounds; bl(m,MO,b[0],b[2],3.7,3.82,-.45,-.22,'#e2dccd','YyZ')
        for k in K: rel(m,MD,k,-.34,-.30,'#54302c')
        telhas_borda(m,-L-.3,.25,yb+.02,.34,TE,passo=.80,cai=.15)
    # fundos: oitão da nave, os telhados mais baixos e as paredes
    with m.com(rotY(math.pi),(0,0,zB)): rel(m,PA,Polygon([(-11.4,-4),(0,-4),(6.5,11.),(6.5,ye(-6.5,zB)-.04),(0,ye(0,zB)-.04),(-11.4,yd(11.4,zB)-.04)]),-.02,0,AL)
    xr,yr=.5,12.6; agua(m,box(xr,-47.4,6.35,zB),(xr,yr,0),(-.479,0)); agua(m,box(-2.6,-47.4,xr,zB),(xr,yr,0),(.484,0)); m.tubo(H[0],[(xr,yr+.04,zB),(xr,yr+.04,-47.4)],*H[1:]); ya=ye(-6.5,-49.); s2=(ya-11.1)/3.9; agua(m,Polygon([(-6.5,zB),(-6.5,-49.),(-2.6,-52.7),(-2.6,zB)]),(-6.5,ya,0),(-s2,0)); m.tubo(H[0],[(-6.5,ya+.04,zB),(-6.5,ya+.04,-49.)],*H[1:])
    g3=(ya-9.72)/7.1; agua(m,Polygon([(-13.34,zC-.3),(-6.5,-49.),(-2.6,-52.7),(-2.6,zC-.3)]),(0,ya,-49.),(0,g3)); m.tubo(H[0],[(-6.5,ya+.04,-49.),(-13.34,ye(-13.34,zC-.3)+.04,zC-.3)],*H[1:]); agua(m,box(-2.6,zC-.3,6.2,-47.4),(-2.6,9.75,0),(-.16,0))
    with lado_d(m,6.1): rel(m,PA,box(-zB,-4,47.2,9.72),-.02,0,AL)
    with lado_d(m,5.9): rel(m,PA,box(47.2,-4,-zC,8.3),-.02,0,AL)
    with lado_d(m,-2.6): rel(m,PA,Polygon([(47.2,9.6),(-zC,9.6),(52.7,11.05),(47.2,11.05)]),-.02,0,AL)
    with m.com(rotY(math.pi),(0,0,-47.2)): rel(m,PA,Polygon([(-6.1,8),(2.6,8),(2.6,11.05),(-xr,yr-.04),(-6.1,9.75)]),-.02,0,AL); rel(m,PA,box(-6.1,-4,-5.85,8.05),-.02,0,AL)
    with m.com(rotY(math.pi),(0,0,zC)): J=[box(u-.45,6.6,u+.45,7.9) for u in(-3.2,1.5,6.,10.5)]; rel(m,PA,Polygon([(-5.9,-4),(13.0,-4),(13.0,9.7),(2.6,9.7),(-5.9,8.3)]),-.02,0,AL); [rel(m,MD,j,-.01,.02,'#54302c') for j in J]
def _portada_carmo(m,PE,PS):
    # muro branco do convento com a portada: 5,7 m de frente, 6,6 m de altura, solto, com vão de 1,63 x 3,45 m
    MU='#efede4'; z=-.65; xc=-14.80; v=box(xc-.815,-.05,xc+.815,3.45); W=box(-17.13,-4,-11.38,6.45).difference(v); rel(m,PA,W,z-.60,z,MU); costas(m,PA,W,z-.60,MU); yt=6.40; a,b=-17.25,-11.38
    m.quad('telha',(a,yt,z+.16),(b,yt,z+.16),(b,yt+.28,z-.30),(a,yt+.28,z-.30),TE,[(0,.6),(5.9,.6),(5.9,0),(0,0)]); m.quad('telha',(b,yt,z-.76),(a,yt,z-.76),(a,yt+.28,z-.30),(b,yt+.28,z-.30),TE,[(0,.6),(5.9,.6),(5.9,0),(0,0)]); telhas_borda(m,a,b,6.44,z,TE,prof=.20,passo=.32,cai=.08); m.tubo('telha',[(a,yt+.29,z-.30),(b,yt+.29,z-.30)],.09,cor(TE,.95),6)
    for s in(-1,1):
        a,b=sorted((xc+s*.815,xc+s*1.175)); bl(m,PD,a,b,.32,3.10,z-.3,z+.12,PE); bl(m,PD,a+.09,b-.09,.5,2.95,z+.12,z+.15,cor(PE,.86),'xXYyZ'); bl(m,PD,a-.05,b+.05,-.6,.34,z-.3,z+.18,PE); degraus_caixa(m,a,b,3.08,z-.3,z+.12,PE,[(.10,.04),(.12,.0),(.07,.06),(.09,.11)],PD)
        x=xc+s*1.93; bl(m,PD,x-.34,x+.34,-.8,.92,z,z+.62,PE,'xXZ'); bl(m,PD,x-.40,x+.40,.90,1.04,z,z+.68,cor(PE,.88),'xXYyZ'); _coluna(m,x,1.04,4.58,z+.33,.19,PE)
    y=3.46
    for h,p,q,k in((.14,1.24,.13,1.),(.14,1.27,.17,.95),(.12,1.33,.23,.88),(.32,1.18,.12,1.),(.08,1.30,.20,.92),(.14,1.46,.34,.85),(.12,1.60,.46,.72)): bl(m,PD,xc-p,xc+p,y,y+h,z,z+q,cor(PE,k),'xXYyZ'); y+=h
    for s in(-1,1):
        q=[(xc+s*a,b) for a,b in((1.58,y-.02),(1.30,y+.36),(.96,y+.68),(.60,y+.88),(.46,y+.93))]; q=q if s<0 else q[::-1]; varre(m,PD,q,[(0,-.16),(.20,-.16),(.20,-.08),(.32,.02),(.36,.08),(.36,.16),(0,.20)],PE,z)
    sh=af.translate(simet([(.10,y+.02),(.32,y+.10),(.44,y+.34),(.40,y+.70),(.46,y+.92),(.36,y+1.02)]),xc,0); rel(m,PD,sh,z,z+.26,cor(PE,1.05)); rel(m,PD,af.scale(sh,.62,.62,origin=(xc,y+.5)),z+.25,z+.32,cor(PE,.85)); m.torno(PD,[(.26,0),(.30,.05),(.24,.12),(.30,.26),(.24,.34),(.12,.42),(.05,.46),(.07,.52),(0,.60)],(xc,y+.98,z+.14),PE,9,esc=(1,.5))
    for s in(-1,1): voluta(m,PD,xc+s*.42,y+1.22,.15,z+.06,.12,PE,s,1.3)
def _adro_carmo(m,chao):
    # cruzeiro (4,5 m) e escadaria larga de 8 m de largura que desce uns 3,8 m entre z=8 e z=36 (rampa estimada pelas fotos)
    E1,E2='#7f6c52','#665640'; g=chao or (lambda x,z:float(np.interp(z,(0,8,13,17.5,26,36),(0,-.25,-.45,-1.0,-2.3,-3.9))))
    n=21
    for i in range(n+1):
        z1=12.6+(36.-12.6)*i/n; z0=z1-(36.-12.6)/n if i else 8.0; y=g(.5,z0+.15)+.03; k=1-.05*((i*7)%3); bl(m,PD,-3.6,4.6,y-4.,y,z0,z1,cor(E2,k),'xXZ',(i*.7,-y)); bl(m,PD,-3.66,4.66,y-.07,y+.005,z0-.02,z1+.05,cor(E1,k),'xXYyZ',(i*.7,i*1.3))
    x,z=.3,17.5; y=g(x,z)-.1; bl(m,PD,x-1.0,x+1.0,y-2.5,y+.12,z-1.0,z+1.0,E2,'xXYZz'); y+=.12
    for i,(a,h) in enumerate(((.76,.18),(.62,.12),(.50,.80),(.56,.08),(.62,.34),(.52,.10),(.36,.14),(.25,.24),(.36,.12),(.26,.12))):
        bl(m,PD,x-a,x+a,y,y+h,z-a,z+a,cor((E1,E2)[i%2],1.05-.04*(i%3)),'xXYyZz')
        if i==2:
            for f in range(4):
                with m.com(rotY(f*math.pi/2),(x,0,z)): bl(m,RB,-.38,.38,y+.10,y+.70,.49,.515,'#b7ab94','xXYyZ')
        y+=h
    cruzeta(m,x,y,z,2.40,1.0,.20,E1,.83,.21,PD,.20); bl(m,PD,x-.14,x+.14,y+2.22,y+2.46,z-.14,z+.14,E2,'xXYyZz')
def _portao_carmo(m,BR):
    # portãozinho branco à direita, com frontão recortado, e o muro que o liga à torre (medidas pela foto aérea)
    MU='#edeae1'; z=-7.5; p=box(21.15,-.1,22.25,2.8); W=Polygon([(19.6,-4),(23.8,-4),(23.8,4.2),(23.3,4.35),(22.9,4.75),(22.6,5.3),(22.1,5.55),(21.7,5.95),(21.3,5.55),(20.8,5.3),(20.5,4.75),(20.1,4.35),(19.6,4.2)]); rel(m,PA,W.difference(p),z-.5,z,MU); costas(m,PA,W.difference(p),z-.5,MU); folha(m,p,z-.2,'#6b4a35',1.,2,3); rel(m,MO,W.difference(W.buffer(-.14,join_style='mitre')).difference(box(0,-9,40,4.0)),z-.01,z+.06,'#d9d2c2'); m.esfera(MO,(21.7,6.15,z-.25),.2,'#d9d2c2',8,6)
    for x in(19.75,23.65): m.esfera(MO,(x,4.45,z-.25),.18,'#d9d2c2',8,6)
    rel(m,PA,box(11.3,-4,19.6,2.6),z-.4,z,MU); costas(m,PA,box(11.3,-4,19.6,2.6),z-.4,MU); bl(m,MO,11.3,19.6,2.58,2.70,z-.45,z+.05,'#b7ab95','YZyz')
# ------------------------------------------------------------------ Misericórdia
CF=np.array([.29,2.29,22.03])      # de onde foi tirada a foto de frente: o que fica recuado foi medido no plano da fachada e cresce a partir dali
def recua(m,d): k=1+d/CF[2]; return m.com(np.eye(3)*k,tuple(CF*(1-k)))
def misericordia(m,asa_e=True,asa_d=True,adro=True,muro=True):
    # Nave 11 m de frente (cornija a 9,8 m, frontão a 15,5 m, cruz a 17,2 m); torre 4,3 x 4,3 m, 0,8 m atrás da nave, com 20,2 m; alas de 8,4 m (esquerda, 1,7 m atrás) e 8,3 m (direita, 0,8 m atrás); 27 m de fundo. Estimados: fundos, forro da sineira e telhados.
    BR='#efede4'; PE='#a08561'; PB='#8b7859'; PS='#5f5547'; CZ='#7b6f5b'; VD='#43564b'; PN='#5c5449'; rg=random.Random(4); E=.5; f=lambda s,a,b:(min(s*a,s*b),max(s*a,s*b))
    # ---- parede da frente, com a porta e as duas janelas recortadas
    porta=box(-1.06,.45,1.07,4.01); jn=simet([(.62,5.12),(.62,7.64),(.58,7.78),(.46,7.86),(.30,7.85),(.15,7.80)]); js=[af.translate(jn,s*2.98,0) for s in(-1,1)]
    rel(m,PA,box(-5.45,-4,5.42,9.1).difference(uni(porta,*js)),-E,0,BR); [rel(m,PD,c.difference(bf(c,-.045)),z,0,cor(CZ,.9)) for c,z in((porta,-.33),(js[0],-.25),(js[1],-.25))]
    # ---- quinas de pedra, que dobram para os lados, e os pedestais
    for a,b,i,q in((-5.5,-4.5,12,.14),(4.5,5.47,13,.08)):
        cantaria(m,a,b,1.5,9.03,-.95,.16,PE,.52,i,.09,q*.6); cantaria(m,a-.13,b+.13,-2.,1.22,-.95,.29,PE,.62,i+20,.10,.3); degraus_caixa(m,a,b,1.22,-.95,.16,PS,[(.07,.17),(.12,.12),(.09,.05)])
    # ---- porta: ombreiras com pedestal, verga de orelhas, friso, cornija e as duas volutas do frontão aberto
    for s in(-1,1):
        bl(m,PD,*f(s,1.23,1.42),1.2,4.02,-.01,.10,CZ); bl(m,PD,*f(s,1.06,1.24),1.2,4.02,-.01,.16,cor(CZ,1.12)); bl(m,PD,*f(s,1.05,1.46),-.2,1.10,-.01,.22,CZ); bl(m,PD,*f(s,1.02,1.51),1.10,1.24,-.01,.27,PS,'xXYyZ')
    rel(m,PD,box(-1.42,4.01,1.42,4.41),-.01,.10,CZ); rel(m,PD,box(-1.24,4.01,1.24,4.20),.09,.16,cor(CZ,1.12)); rel(m,PD,box(-1.47,4.10,1.47,4.41).difference(box(-1.33,4,1.33,4.30)),.0,.15,cor(CZ,1.05)); rel(m,PD,box(-1.42,4.41,1.42,4.70),-.01,.12,cor(PE,.95))
    cimalha(m,-1.55,1.55,4.64,PS,1.15,0,PD); cimalha(m,-1.72,1.72,4.86,PS,.50,.14,PD)
    for s in(1,-1):
        with m.com(np.diag([s,1.,1.]),(0,0,0)):
            q=curva([(1.88,5.06),(1.62,5.10),(1.40,5.20),(1.20,5.38),(1.04,5.60),(.92,5.76),(.74,5.81)],3); rel(m,PD,uni(fita(q,.10),Polygon(q+[(1.05,5.05)])),0,.30,PS); voluta(m,PD,.72,5.56,.26,0,.35,PS,-1,1.4)
    rel(m,MD,porta,-.40,-.32,VD); m.caixa(MD,(0,2.2,-.29),(.09,3.5,.07),cor(VD,.85),faces='xXZ')
    for s in(-1,1):
        for a,b in((.66,1.34),(1.48,2.12),(2.24,2.90)): almofada(m,*f(s,.19,.80),a,b,-.32,VD,.06,.17)
        m.caixa(MD,(s*.53,3.03,-.30),(.96,.07,.05),cor(VD,1.12),faces='yYZ'); almofada(m,*f(s,.19,.80),3.16,3.84,-.32,VD,.03,.04); almofada(m,*f(s,.30,.70),3.36,3.62,-.29,VD,.08,.10,moldura=0)
    for i,(w,z) in enumerate(((1.65,.40),(1.95,.78),(2.25,1.14))): bl(m,PD,-w,w,-.4,.45-.15*i,0,z,cor(PS,1.1))
    # ---- janelas da nave: moldura de ombros redondos, pilastrinhas, peitoril, soleira, concha com folhas e a folha envidraçada
    for x,c in zip((-2.98,2.98),js):
        t=lambda g:af.translate(g,x,0); G=t(uni(box(-.90,6.02,.90,7.75),box(-.55,7.3,.55,7.75).buffer(.35,4))); rel(m,PD,G.difference(c),-.01,.11,CZ); rel(m,PD,G.difference(bf(G,-.08)).difference(box(-9,0,9,6.03)),.10,.15,cor(CZ,1.05)); rel(m,PD,t(jn.buffer(.10,join_style='mitre')).difference(c),.10,.17,cor(CZ,1.15))
        for s in(-1,1): bl(m,PD,*sorted((x+s*.60,x+s*.97)),5.08,5.96,-.01,.15,CZ,'xXZ'); almofada(m,*sorted((x+s*.68,x+s*.90)),5.20,5.84,.15,CZ,.035,.11,PD,0)
        bl(m,PD,x-1.02,x+1.02,5.95,6.07,-.01,.21,PS,'xXYyZ'); cimalha(m,x-1.0,x+1.0,4.80,PS,1.12,0,PD)
        rel(m,PD,t(uni(Point(0,8.28).buffer(.25,4),box(-.58,8.02,.58,8.13))),-.01,.10,PS)
        for i,w in enumerate(np.radians((20,48,76,104,132,160))): m.tubo(PD,[(x+.03*math.cos(w),8.10,.10),(x+.25*math.cos(w),8.18+.34*math.sin(w),.08)],[.02,.055],cor(CZ,.95+.12*(i%2)),4)
        for s in(-1,1):
            for w in np.radians((8,38,68)): m.tubo(PD,[(x+s*.32,8.09,.08),(x+s*(.32+.28*math.cos(w)),8.10+.30*math.sin(w),.07)],[.06,.03],PS,4)
        rel(m,MD,c,-.31,-.25,VD); m.caixa(MD,(x,6.35,-.23),(.09,2.3,.05),cor(VD,.9),faces='xXZ'); m.caixa(MD,(x,6.04,-.22),(1.2,.10,.06),cor(VD,.9),faces='yYZ'); m.caixa(MD,(x,7.42,-.22),(1.2,.08,.06),cor(VD,.9),faces='yYZ')
        for s in(-1,1): a,b=sorted((x+s*.09,x+s*.55)); folha(m,box(a,6.12,b,7.34),-.235,'#586a5e',0.,2,5); almofada(m,a+.03,b-.02,5.22,5.92,-.25,VD,.03,.06,moldura=.03)
        folha(m,box(x-.55,7.50,x+.55,7.72),-.235,'#586a5e',0.,4,1)
    rel(m,PD,af.translate(simet([(.05,4.56),(.15,4.64),(.20,4.80)]),-2.86,0),0,.12,PS)
    # ---- brasão: escudo de folhas enroladas e coroa de lóbulos com a cruz
    with m.com(np.eye(3),(-.04,-.06,0)):
        sh=simet([(.07,5.84),(.15,5.95),(.22,6.10),(.34,6.28),(.42,6.50),(.41,6.80),(.45,7.03),(.55,7.22),(.40,7.20)]); rel(m,PD,sh,-.01,.09,PN); m.esfera(PD,(0,6.68,.07),(.31,.44,.10),'#8f8369',10,6); m.esfera(PD,(0,5.96,.08),(.10,.13,.07),'#8f8369',7,4); rel(m,PD,box(-.44,7.14,.44,7.24),0,.17,PN)
        for s in(-1,1):
            for u,v,r in((.50,6.64,.09),(.46,6.46,.08),(.39,6.30,.075),(.31,6.15,.07),(.23,6.03,.06)): m.esfera(PD,(s*u,v,.05),(r,r*.72,.07),cor(PN,1.15),6,3)
            voluta(m,PD,s*.50,7.13,.10,0,.13,PN,-s,1.0); q=curva([(s*.42,7.24),(s*.55,7.50),(s*.44,7.71),(s*.20,7.77),(0,7.85)],2); m.tubo(PD,[(a,b,.15) for a,b in q],.045,cor(PN,1.1),5,False)
            for a,b in q[1:-1:2]: m.esfera(PD,(a,b,.19),.05,cor(PN,1.2),5,3)
        cr=simet([(.38,7.22),(.44,7.36),(.55,7.48),(.56,7.60),(.48,7.72),(.34,7.77),(.21,7.73),(.10,7.81)]); rel(m,PD,cr,-.01,.13,PN); m.tubo(PD,[(0,7.24,.17),(0,7.52,.20),(0,7.81,.15)],.045,cor(PN,1.1),5,False); m.esfera(PD,(0,7.88,.08),.075,PN,7,4); rel(m,PD,uni(box(-.035,7.90,.035,8.10),box(-.105,7.97,.105,8.04)),.03,.11,PN)
        for u,v in((-.11,8.005),(.11,8.005),(0,8.11)): m.esfera(PD,(u,v,.07),.042,PN,5,3)
    # ---- entablamento da nave: arquitrave, friso de pedras de tons diferentes e a coroa enegrecida, que dobram para os lados
    x0,x1,zf=-5.5,5.47,.16; cornija(m,PD,x0,x1,-.95,zf,9.03,[(0,0),(.035,0),(.035,.15),(0,.20)],cor(PS,1.25),'fdte'); x=x0-.005
    while x<x1: l=min(rg.uniform(.45,1.1),x1+.005-x); l=x1+.005-x if x1+.005-x-l<.3 else l; bl(m,PD,x,x+l,9.23,9.50,0,zf+.005,cor('#ab9069' if rg.random()<.74 else '#83704f',rg.uniform(.92,1.10)),'Z',(rg.uniform(0,2),rg.uniform(0,2))); x+=l
    bl(m,PD,x0-.005,x1+.005,9.23,9.50,-.95,zf,cor(PE,.92),'xX'); cornija(m,PD,x0,x1,-.95,zf,9.48,[(0,0),(.03,.02),(.05,.08),(.12,.15),(.22,.19),(.27,.20),(.27,.28),(-.72,.36)],cor(PS,.92),'fdte')
    # ---- frontão de volutas
    R=[(4.30,9.80),(4.46,10.0)]+curva([(4.56,10.14),(4.66,10.48),(4.67,10.78),(4.57,11.05),(4.34,11.35),(4.03,11.58),(3.65,11.70),(3.30,11.72)],3)+curva([(3.30,12.05),(3.10,12.04),(2.80,12.16),(2.57,12.39),(2.42,12.70),(2.48,13.00),(2.63,13.26)],3)+curva([(2.50,13.30),(2.22,13.50),(2.03,13.78),(1.88,14.0),(1.70,14.13),(1.39,14.18)],3)+curva([(1.39,14.34),(1.18,14.35),(.95,14.42),(.78,14.56)],2)+curva([(.74,14.62),(.74,14.92),(.62,15.06)],2)+curva([(.56,15.10),(.50,15.30),(.32,15.45),(0,15.52)],3)[:-1]+[(0,15.52)]
    F=simet(R); D=F.buffer(-.20,join_style='mitre',mitre_limit=1.5); FR=F.difference(D).difference(box(-4.2,9,4.2,10.0)); ZF=-.06; CF_='#bdb29b'
    rel(m,PA,D.union(box(-4.2,9.8,4.2,10.1)).intersection(F),ZF-.40,ZF,BR); rel(m,MO,FR,ZF-.48,ZF+.10,CF_); costas(m,RB,F,ZF-.48,'#d9d4c6')
    for s in(-1,1): voluta(m,MO,s*4.20,10.52,.36,ZF,.10,CF_,s,1.5,0); _pinha_mise(m,s*1.11,14.32,ZF-.18,.99,.15,PN,7,.18); _pinha_mise(m,s*4.97,9.78,.14,2.09,.24,PN,9,.21)
    q=uni(*[af.scale(Point(u,v).buffer(1,6),a,b) for u,v,a,b in((0,12.98,.40,.36),(0,12.12,.40,.34),(.56,12.56,.40,.32),(-.56,12.56,.40,.32))],box(-.5,12.3,.5,12.8)); rel(m,MO,q.difference(q.buffer(-.13)),ZF-.01,ZF+.08,'#a99d86'); rel(m,PA,q.buffer(-.13),ZF-.01,ZF+.02,BR)
    bl(m,PD,-.27,.27,15.46,15.66,ZF-.42,ZF+.06,PN,'xXYzZ'); cruzeta(m,0,15.6,ZF-.18,1.65,.84,.14,'#453f36',.806,.16)
    with recua(m,.80): _torre_mise(m,BR,PE,PB,PS,CZ,VD,PN)
    # ---- nave: lados, fundo e telhado de duas águas; capela-mor mais baixa atrás
    with lado_d(m,5.45): rel(m,PA,box(.3,-4,18.4,9.4),-.02,0,BR)
    with lado_e(m,-5.5): rel(m,PA,box(-18.4,-4,-4.9,9.4),-.02,0,BR)
    yn=9.42; i_=.42; g=[box(-5.8,-18.6,0,-.42),box(0,-18.6,5.8,-.42)]; agua(m,g[0].difference(box(-9.4,-5.02,-4.66,1)),(0,yn+5.5*i_,0),(i_,0)); agua(m,g[1],(0,yn+5.5*i_,0),(-i_,0)); m.tubo('telha',[(0,yn+5.5*i_+.03,-.45),(0,yn+5.5*i_+.03,-18.6)],.13,cor(TE,.92),6,False)
    with lado_d(m,5.45): beira(m,.95,5.05,yn-.33*i_-.03,.36); beira(m,5.05,18.6,yn-.33*i_-.03,.36,passo=1.2,k=2); cimalha(m,.95,18.2,yn-.42,BR,.8)
    with m.com(rotY(math.pi),(0,0,-18.4)): rel(m,PA,Polygon([(-5.45,-4),(5.5,-4),(5.5,yn),(0,yn+5.5*i_),(-5.45,yn)]),-.02,0,BR)
    for x0,x1,z0,z1,h in((-2.7,3.6,-24.,-18.4,8.4),(-.4,1.7,-26.8,-24.,5.2)):
        c=(x0+x1)/2; w=(x1-x0)/2; bl(m,PA,x0,x1,-4,h,z0,z1,BR,'xXz')
        for s in(-1,1): agua(m,box(min(c,c+s*(w+.3)),z0-.3,max(c,c+s*(w+.3)),z1),(c,h+w*.45,0),(-s*.45,0))
        with m.com(rotY(math.pi),(0,0,z0)): rel(m,PA,Polygon([(-x1,h),(-x0,h),(-c,h+w*.45)]),-.02,0,BR)
    # janelas dos lados e da capela-mor, que nenhuma foto mostra: estimadas
    for l_,x,a,b in((lado_d,5.45,13.9,18.4),(lado_e,-5.5,-18.4,-7.4),(lado_d,3.6,18.4,24.),(lado_e,-2.7,-24.,-18.4)):
        with l_(m,x): rasas(m,a,b,((5.0,6.8),),VD,PE,3.6,1.1,1.5)
    if asa_e: _ala_esquerda(m,BR,CZ,VD)
    if asa_d: _ala_direita(m,BR,CZ,VD)
    if adro: _adro(m,PS,asa_d)
    if muro: _muro_alto(m,adro)
def _pinha_mise(m,x,y,z,h,r,col,n=9,pe=.2):
    """pinha da fachada: plinto, bojo, vaso que abre para cima e o botão da ponta"""
    a=pe*h; h-=a; bl(m,PD,x-r*.95,x+r*.95,y,y+a,z-r*.95,z+r*.95,col,'xXYzZ'); m.torno(PD,[(r*.62,0),(r*.52,.07*h),(r*.90,.20*h),(r,.30*h),(r*.70,.40*h),(r*.40,.49*h),(r*.52,.60*h),(r*.76,.70*h),(r*.70,.745*h),(r*.42,.77*h),(r*.58,.85*h),(r*.34,.94*h),(0,h)],(x,y+a,z),col,n)
def _torre_mise(m,BR,PE,PB,PS,CZ,VD,PN):
    """torre: corpo com duas janelas e óculo, cornija, sineira de quatro faces e a cúpula oitavada (medidas no plano da fachada; recua() a põe no lugar)"""
    jt=box(-6.94,4.97,-5.84,6.41); jb=box(-6.95,1.25,-6.0,2.69); oc=Point(-6.38,8.22).buffer(.23,6); rel(m,PA,uni(box(-8.5,-4,-5.2,10.05),box(-5.5,8.9,-4.45,10.05)).difference(uni(jt,jb,oc)),-.5,0,BR)
    cantaria(m,-8.62,-7.65,1.5,10.0,-.90,.16,PE,.52,11,.09,.08); cantaria(m,-8.75,-7.52,-4,1.22,-.95,.29,PE,.62,31,.10,.3); degraus_caixa(m,-8.62,-7.65,1.22,-.90,.16,PS,[(.07,.17),(.12,.12),(.09,.05)])
    for q,v in((jt,'v'),(jb,'t')):
        x0,y0,x1,y1=q.bounds; rel(m,PD,box(x0-.22,y0-.2,x1+.22,y1+.2).difference(q),-.01,.07,cor(CZ,.82)); rel(m,PD,q.difference(q.buffer(-.03)),-.25,0,cor(CZ,.7))
        if v=='v': rel(m,MD,q,-.30,-.24,'#6d776c'); [folha(m,box(a,y0+.10,a+.42,y1-.10),-.23,'#8d968a',0.,1,3) for a in(x0+.09,x1-.51)]
        else: folha(m,q,-.24,VD,.35,2,1)
    anel(m,PD,oc,.05,-.01,.03,CZ); rel(m,RB,oc,-.42,-.40,'#1d1a16'); xt,zt=-6.475,-2.05
    with lado_e(m,-8.5): rel(m,PA,box(-4.1,-4,0,10.05),-.02,0,BR); cantaria(m,-4.1,-3.2,5,10.0,0,.12,PE,.52,42,.13,.2)
    with lado_d(m,-4.45): rel(m,PA,box(0,8.9,4.1,10.05),-.02,0,BR)
    with m.com(rotY(math.pi),(0,0,-4.1)): rel(m,PA,box(4.45,-4,8.5,10.05),-.02,0,BR)
    cornija(m,PD,-8.55,-4.42,-4.1,.02,9.98,[(0,0),(.12,0),(.12,.08),(.22,.18),(.30,.22),(.30,.34),(-.3,.42)],PS)
    for k in range(4):
        with m.com(rotY([0,-math.pi/2,math.pi/2,math.pi][k]),(xt,0,zt)): _sineira_mise(m,k,BR,PB,PS,cor(CZ,1.05))
    sino(m,xt,11.2,-.56,.50,.95,'#33453f')
    with m.com(rotY(-math.pi/2),(-8.0,0,zt)): sino(m,0,11.2,0,.46,.90,'#33453f')
    m.chapa(PD,box(xt-2.055,zt-2.055,xt+2.055,zt+2.055),15.345,'#6f6553'); xc=-6.42; zc=(xc,15.33,zt); facetado(m,MO,[(1.80,0),(1.80,.09),(1.73,.15),(1.62,.32),(1.55,.48)],zc,'#bdb6a6'); facetado(m,RB,[(1.52,.46),(1.52,2.02)],zc,'#d3cec0',nervo=.09,nc='#8f856f'); facetado(m,MO,[(1.52,1.94),(1.59,2.0),(1.59,2.10),(1.70,2.20),(1.70,2.32),(1.54,2.40)],zc,'#7d725e')
    facetado(m,RB,[(1.54,2.38)]+[(1.54*math.cos(a)**.90,2.39+1.76*math.sin(a)) for a in np.radians((14,28,42,56,70,81))]+[(.10,4.15)],zc,'#aaa598',nervo=.055,nc='#8f8875'); m.torno(MO,[(.24,0),(.26,.06),(.17,.09),(.15,.15),(0,.19)],(xc,19.44,zt),'#766c5b',7)
    for k in range(4):
        with m.com(rotY(k*math.pi/2),(xc,0,zt)): o=af.scale(Point(0,16.62).buffer(1,5),.28,.24); rel(m,MO,bf(o,.09).difference(o),1.51,1.59,'#8f856f'); rel(m,RB,o,1.51,1.54,'#1b1814')
    for sx in(-1,1):
        for sz in(-1,1): garrafa(m,xt+sx*1.74,15.36,zt+sz*1.74,1.77,.26,PN)
def _sineira_mise(m,k,BR,PE,PS,CZ):
    """uma face da sineira: pilastras de pedra, pano branco recuado com o vão do sino e o entablamento que sobe em arco"""
    h=2.075; a=1.15; v=Polygon([(-.60,10.68),(.60,10.68),(.60,12.72)]+curva([(.60,12.72),(.52,12.95),(.34,13.12),(.14,13.22),(0,13.40)],2)[1:]+esp(curva([(.60,12.72),(.52,12.95),(.34,13.12),(.14,13.22),(0,13.40)],2)[:-1])).buffer(0)
    rel(m,PA,box(-a-.02,10.3,a+.02,15.05).difference(v),h-.60,h-.14,BR); costas(m,RB,box(-1.5,10.3,1.5,15.05).difference(v),h-.60,'#5d564b')
    for s in(-1,1):      # cada pilastra dá a sua face da frente e a que olha para o vão; a de fora é da face vizinha
        q='xZ' if s>0 else 'XZ'; b=(min(s*a,s*h),max(s*a,s*h)); cantaria(m,*b,10.62,13.24,h-.5,h,PE,.52,50+k*3+s,.14,.30,q); degraus_caixa(m,*b,10.38,h-.5,h,PS,[(.14,.07),(.10,.03)],faces=q+'Y'); degraus_caixa(m,*b,13.24,h-.5,h,PS,[(.08,.04),(.08,.07),(.10,.10)],faces=q+'y')
    # entablamento: reto sobre as pilastras, em arco sobre o vão
    P=[(-h-.0,13.50),(-a,13.50)]+arc(0,13.50,a,180,0,13,.80)[1:-1]+[(a,13.50),(h+.0,13.50)]; bn=Polygon([(-h,13.5),(-a,13.5)]+arc(0,13.50,a,180,0,13,.80)[1:-1]+[(a,13.5),(h,13.5),(h,15.05),(-h,15.05)]).buffer(0); rel(m,PD,bn,h-.5,h-.02,cor(PE,.90))
    varre(m,PD,P,[(-.02,0),(.05,0),(.05,.18),(.09,.22),(.09,.33),(.22,.42),(.30,.46),(.30,.55),(-.02,.62)],cor(PS,1.05),h,False)
    rel(m,PD,Polygon(arc(0,13.50,a,180,0,13,.80)+arc(0,13.50,a-.16,0,180,13,.66)),h-.2,h-.03,'#b09a72')
    cimalha(m,-h-.02,h+.02,15.0,PS,1.05,h-.02,PD,pontas=False)
    # moldura do vão
    rel(m,PD,v.buffer(.26,join_style='mitre',mitre_limit=1.6).difference(v).difference(box(-9,0,9,10.68)),h-.15,h-.06,CZ); rel(m,PD,uni(Polygon([(-.16,13.62),(.16,13.62),(.05,13.92),(0,14.12),(-.05,13.92)]),Point(0,13.72).buffer(.13,4)),h-.15,h-.03,PS)
    for s in(-1,1): bl(m,PD,min(s*.58,s*1.02),max(s*.58,s*1.02),12.62,12.78,h-.3,h-.02,CZ,'xXYyZ')
    bl(m,PD,-.95,.95,10.52,10.68,h-.60,h-.02,CZ,'xXYZ')
    if k==0: m.chapa(RB,box(-1.9,-1.9,1.9,1.9),10.55,'#6b6355'); m.chapa(RB,box(-1.9,-1.9,1.9,1.9),14.4,'#4a4439',baixo=True)
def _ala_esquerda(m,BR,CZ,VD):
    # Ala à esquerda da torre: 6,4 m de frente, 1,7 m atrás da nave, com o telhado de uma água caindo da torre (9 a 6,4 m), e o bloco baixo da porta (2 m de frente, 4,9 m de altura).
    FR='#5b5a53'; SJ='#727a70'
    with m.com(rotY(-.04),(-8.86,0,-1.72)):      # daqui em diante x conta para a esquerda a partir da torre
        V=[(-4.46,4.94,-3.26,6.39,'v'),(-1.70,4.90,-.64,6.34,'v'),(-1.60,1.50,-.64,2.90,'t')]; T=[(.08,9.06),(-.3,8.87),(-1.35,8.30),(-2.5,7.80),(-3.6,7.46),(-4.7,7.14),(-5.6,6.79),(-6.38,6.42)]; pt=box(-7.58,0,-6.08,3.12)
        W=uni(Polygon([(.1,-6)]+[(x,y-.09) for x,y in T]+[(-6.38,-6)]),Polygon([(-6.3,-6),(-6.3,4.90),(-8.44,4.80),(-8.44,-6)])); rel(m,PA,W.difference(uni(pt,*[box(*v[:4]) for v in V])),-.42,0,BR)
        for a,b,c,d,t in V:
            q=box(a,b,c,d); rel(m,PD,box(a-.24,b-.27,c+.22,d+.25).difference(q),-.01,.07,FR); rel(m,PD,q.difference(q.buffer(-.035)),-.24,0,cor(FR,.8))
            if t=='v': rel(m,MD,q,-.30,-.25,cor(SJ,.9)); [folha(m,box(u,b+.08,u+(c-a)/2-.11,d-.08),-.24,SJ,0.,1,3) for u in(a+.08,(a+c)/2+.03)]
            else: folha(m,q,-.24,cor(VD,.9),.35,2,1)
        rel(m,PD,box(-7.82,-.3,-5.84,3.34).difference(pt),-.01,.08,FR); rel(m,PD,pt.difference(box(-7.54,-1,-6.12,3.08)),-.22,0,cor(FR,.8)); rel(m,MD,pt,-.28,-.22,'#5f6b66'); [m.caixa(MD,(-7.58+1.5*i/6,1.55,-.215),(.025,3.0,.02),'#3a4340',faces='xXZ') for i in range(1,6)]; m.caixa(MD,(-6.83,1.9,-.21),(1.44,.10,.04),'#55605b',faces='yYZ'); bl(m,PD,-8.0,-5.7,-.4,.05,0,.32,CZ)
        m.esfera(PD,(-6.82,4.16,.06),(.24,.17,.15),'#6f6353',8,4); bl(m,PD,-7.04,-6.60,4.0,4.10,-.01,.17,'#5c5145','xXyZ')      # a luminária de pedra sobre a porta
        # telhado: a água que cai da torre, a beira da frente em telha e o beiral da esquerda com o forro escuro
        for (x1,y1),(x0,y0) in zip(T,T[1:]):
            i=(y1-y0)/(x1-x0); e=.5 if x0<-6 else 0; w=[(x0-e,y0-e*i),(x1,y1)]; agua(m,box(x0-e,-7.2,x1,.10),(x1,y1,0),(i,0)); m.quad('telha',(w[0][0],w[0][1]-.10,.10),(w[1][0],w[1][1]-.10,.10),(*w[1],.10),(*w[0],.10),cor(TE,.62)); m.quad(MD,(w[0][0],w[0][1]-.10,-.0),(w[1][0],w[1][1]-.10,-.0),(w[1][0],w[1][1]-.10,.10),(w[0][0],w[0][1]-.10,.10),'#43342b')
        with lado_e(m,-6.38): rel(m,PA,box(-7,3.,-.03,6.36),-.02,0,'#e7dfba'); beira(m,-7.2,.10,6.13,.50,fundo=.5,cai=.14)
        with lado_d(m,.08): rel(m,PA,box(3.,-4,7.,8.98),-.02,0,BR)
        with m.com(rotY(math.pi),(0,0,-7.)): rel(m,PA,af.scale(Polygon([(.1,-4)]+[(x,y-.09) for x,y in T]+[(-6.38,-4)]),-1,1,origin=(0,0)),-.02,0,BR)
        m.chapa('cimento',Polygon([(-8.44,-6),(-6.38,-6),(-6.38,-.35),(-8.44,-.35)]),4.62,'#8f8878'); costas(m,PA,box(-8.44,4.6,-6.38,4.8),-.42,BR); escorrido(m,[(-8.44,0),(-8.44,-6)],-5.,4.80,'#e6e2d7','#4d4c46',21,f=.75,ny=6,du=.4)
        with m.com(rotY(math.pi),(0,0,-6.)): rel(m,PA,box(6.36,-4,8.44,4.62),-.02,0,BR)
        # bloco branco mais alto, atrás (visto só na foto aérea: estimado)
        bl(m,PA,-5.2,-.2,-4,10.0,-17.,-11.4,BR,'xXzZ'); m.chapa('cimento',box(-5.2,-17,-.2,-11.4),9.75,'#9a9484'); [(rel(m,PD,box(a-.16,7.1,a+1.26,9.1).difference(box(a,7.3,a+1.1,8.9)),-11.41,-11.33,'#e9e6dc'),folha(m,box(a,7.3,a+1.1,8.9),-11.38,SJ,0.,2,3)) for a in(-4.4,-2.1)]
        for l_,x,u,v in((lado_e,-5.2,-17.,-11.4),(lado_d,-.2,11.4,17.)):
            with l_(m,x): rasas(m,u,v,((3.0,4.6),(7.3,8.9)),SJ,'#e9e6dc',2.6,1.1,1.3)
        with m.com(rotY(math.pi),(0,0,-17.)): rasas(m,.2,5.2,((3.0,4.6),(7.3,8.9)),SJ,'#e9e6dc',2.4,1.1,1.3)
        with m.com(rotY(math.pi),(0,0,-7.)): rasas(m,.1,6.38,((1.5,2.9),(4.3,5.6)),SJ,FR,2.6,1.0,1.6)
def _muro_alto(m,adro):
    # Muro branco do pátio, à esquerda: 8,5 m de comprimento em diagonal para trás, 3,8 m acima do adro; e o muro baixo da rampa.
    P=[(-17.33,-2.3),(-19.3,-3.12),(-21.47,-4.07),(-22.7,-4.98),(-24.05,-6.05),(-24.3,-11.5)]; escorrido(m,P,-7.,3.5,'#cbccc4','#5a5951',8,f=.84,ny=12,du=.22); descasca(m,P,-3.,3.47,5,'#dddfd8','#55554d',(.10,.22,.26),(.26,.05,.06),e=.055,pe=.011); g=LineString(P[:-1]+[(-24.3,-11.5)]); q=g.buffer(-.34,single_sided=True,join_style='mitre'); q=q if q.centroid.x>g.centroid.x or q.centroid.y<g.centroid.y else g.buffer(.34,single_sided=True,join_style='mitre')
    m.extrude(PA,bf(q,.035),3.48,3.74,'#dedbd0'); m.extrude(MO,bf(q,.045),3.73,3.80,'#5f5c53'); m.extrude(PA,q.difference(g.buffer(.03)),-4,3.5,'#d6d3c8',False)
def _ala_direita(m,BR,CZ,VD):
    # Ala à direita da nave: 8,3 m de frente, 0,8 m atrás dela, beira de telha a 8,8 m, uma janela de sacada com gradil de ferro e três mísulas de pedra.
    x0,x1,z,h=5.45,13.8,-.78,8.76; v=box(9.08,4.98,10.34,7.22); PM='#8d8168'; rel(m,PA,box(x0,-4,x1,h).difference(v),z-.45,z,BR)
    rel(m,PD,box(8.82,4.92,10.60,7.47).difference(v),z-.01,z+.09,PM); rel(m,PD,v.difference(box(9.12,4,10.30,7.18)),z-.25,z,cor(PM,.85)); rel(m,MD,v,z-.32,z-.26,VD); m.caixa(MD,(9.71,6.05,z-.24),(.08,2.1,.05),cor(VD,.85),faces='xXZ')
    for a in(9.15,9.79): folha(m,box(a,6.26,a+.48,7.06),z-.25,'#586a5e',0.,1,2); almofada(m,a+.02,a+.46,5.10,6.08,z-.26,VD,.03,.07,moldura=.03)
    for a in(8.88,9.71,10.52): bl(m,PD,a-.11,a+.11,4.55,4.93,z,z+.34,'#a89772','xXyYZ')
    zz=z+.42; fr='#2b2f30'; n=9; a0,a1=8.70,10.72
    for i in range(n+1): a=a0+(a1-a0)*i/n; m.tubo('ferro',[(a,4.94,zz-.06),(a,5.14,zz+.07),(a,5.46,zz+.03),(a,6.08,zz-.04)],.011,fr,3,False)
    for y,q in((4.95,-.06),(6.08,-.04)): m.tubo('ferro',[(a0,y,z),(a0,y,zz+q),(a1,y,zz+q),(a1,y,z)],.02,fr,4,False)
    cimalha(m,x0,x1,h-.58,'#f6f4ec',1.3,z); cimalha(m,x0,x1,h-.23,'#f6f4ec',.8,z+.18); beira(m,x0,x1+.12,h+.05,z+.46); i_=.36
    xb=x1+.12; c=(x0+xb)/2; w=c-x0; za=z+.12; zb=z-13.4; y0=h+.19; yc=y0+w*i_; agua(m,Polygon([(x0,za),(xb,za),(c,za-w)]),(0,y0,za),(0,-i_)); agua(m,Polygon([(x0,zb),(xb,zb),(c,zb+w)]),(0,y0,zb),(0,i_)); agua(m,Polygon([(x0,za),(c,za-w),(c,zb+w),(x0,zb)]),(x0,y0,0),(i_,0)); agua(m,Polygon([(xb,za),(c,za-w),(c,zb+w),(xb,zb)]),(xb,y0,0),(-i_,0))
    for q in([(c,yc+.03,za-w),(c,yc+.03,zb+w)],[(xb,y0+.03,za),(c,yc+.03,za-w)],[(x0,y0+.03,za),(c,yc+.03,za-w)],[(xb,y0+.03,zb),(c,yc+.03,zb+w)]): m.tubo('telha',q,.12,cor(TE,.92),6,False)
    with lado_d(m,x1,0): rel(m,PA,box(-z,-4,-z+13,h+.17),-.02,0,BR); rasas(m,-z,-z+13,((1.3,2.9),(5.1,7.0)),VD,PM,3.9,1.1,1.9)      # janelas estimadas
    with m.com(rotY(math.pi),(0,0,z-13.)): rel(m,PA,box(-x1,-4,-x0,h+.28),-.02,0,BR); rasas(m,-x1,-x0,((1.3,2.9),(5.1,7.0)),VD,PM,3.4,1.1,1.6)
def _adro(m,PS,asa_d):
    # Adro no nível da soleira, com o muro de arrimo que acompanha a rua (z de 3,9 m na ponta direita a 1,4 m no canto redondo da esquerda, x -18,7), o patamar e os degraus diante da nave e a mureta da direita.
    L=[(-3.12,3.94),(-6.,3.78),(-9.5,3.5),(-12.,3.27),(-13.8,3.08),(-15.3,2.88),(-16.5,2.62),(-17.5,2.33),(-18.15,2.05),(-18.55,1.75),(-18.72,1.42)]; HM=.72; l=LineString(L); g=l.buffer(.42,single_sided=True,join_style='mitre'); g=g if g.centroid.y<l.centroid.y else l.buffer(-.42,single_sided=True,join_style='mitre')
    A=Polygon([(-3.12,-.3),(-3.12,3.6)]+[(a,b-.12) for a,b in L[1:-1]]+[(-18.6,1.4),(-21.1,-3.8),(-19.3,-3.0),(-17.3,-2.1),(-8.8,-1.7),(-8.8,-.7),(-5.5,-.7),(-5.5,-.3)]).buffer(0); xr=-18.4; yr=lambda x,z=0:np.minimum(0.,(x-xr)*.34); m.chapa('calcada',A.intersection(box(xr,-9,9,9)),0.,'#b9b09f'); m.chapa('calcada',A.intersection(box(-99,-9,xr,9)),yr,'#b9b09f')
    R=[(-18.72,1.42),(-19.9,-1.1),(-21.25,-3.98)]; escorrido(m,R,-7.,lambda u:.10+yr(-18.72-.43*u),'#a9a89c','#2c2d29',17,f=.92,du=.2)      # mureta da rampa (estimada)
    for a,b in zip(R,R[1:]): p,q=[[(x+k*.27,yr(x)+.10,z-k*.13) for k in(0,1)] for x,z in(a,b)]; m.quad(MO,q[0],p[0],p[1],q[1],'#6b675d'); m.quad(MO,(p[1][0],-1.6,p[1][2]),(q[1][0],-1.6,q[1][2]),q[1],p[1],'#6b675d')
    escorrido(m,L,-3.4,HM,'#a3a297','#262723',3,f=.93,ny=14,du=.12); descasca(m,L,-3.35,HM-.02,9); descasca(m,R,-3.4,lambda u:.08+yr(-18.72-.43*u),12,e=.042)      # reboco branco comido pela água, quase preto em cima
    for a,b in zip(L,L[1:]): m.quad(RB,(b[0],-7,b[1]),(a[0],-7,a[1]),(a[0],-3.4,a[1]),(b[0],-3.4,b[1]),'#8f8c81')
    m.extrude(RB,g.difference(l.buffer(.04)),0.,HM,'#a5a195',False); m.extrude(MO,bf(g,.05),HM-.02,HM+.06,'#4b483f')
    bl(m,RB,-3.56,-3.12,-4,HM,2.95,3.94,'#d9d5c9','Xz'); m.caixa(MO,(-3.34,HM+.03,3.42),(.54,.10,1.05),'#8d887b',faces='xXYzZ')
    with m.com(rotY(-.245),(-16.62,-.25,2.60)): o=box(-.33,-.03,.33,.03).buffer(.32,4); rel(m,PD,o,-.06,.05,'#5a5149'); rel(m,PD,o.buffer(.07,3).difference(o),-.06,.075,'#8d887b')      # placa oval, lisa
    # patamar da nave e degraus até a rua
    C='#a3967f'; m.extrude(PD,box(-3.12,-.3,5.95,3.3),-5,-.05,C,mt='calcada')
    for i in range(3): m.extrude(PD,box(-3.12,3.2,5.95,3.68+.37*i),-5,-.36-.31*i,cor(C,.96-.04*(i%2)))
    if asa_d: escorrido(m,[(13.8,.22),(5.95,.22)],-4,.34,'#c9c6ba','#3a3934',31,du=.26,ny=6); m.extrude(MO,box(5.95,-.8,13.8,.25),.30,.38,'#77736a'); bl(m,RB,5.95,13.8,-4,.34,-.8,.2,'#b9b5a8','xX')
# ------------------------------------------------------------------ São Pedro
def pedro(m,zmax=5.4):
    # Fachada 13,5 m, corpo de 44 m de fundo; cornija a 8,9 m (9,8 m no meio), frontão a 14 m, cruz a 16 m, torre a 17,9 m; escadaria de 13 degraus (2,5 m) até z=zmax (na foto uns 6,7 m, encurtada para a rua caber). Estimados: lado esquerdo, fundos e o anexo atrás da torre.
    BR='#efece2'; BG='#aa967b'; BE='#9f8a6d'; CH='#857259'; VD='#1e3a3b'; E=1.66; ES=.55
    LB=curva([(0,9.84),(.9,9.82),(1.75,9.73),(2.45,9.60),(3.0,9.47),(3.45,9.34),(3.75,9.21),(3.95,9.07),(4.08,8.92)],2); LA=[(E-x,y) for x,y in LB[::-1]]+[(E+x,y) for x,y in LB[1:]]      # lábio da cornija em asa de cesto
    FL=curva([(0,9.06),(.9,9.04),(1.6,9.0),(2.2,8.93),(3.0,8.78),(3.4,8.66),(3.7,8.53),(3.88,8.40),(4.0,8.28)],2); FL=[(E-x,y+.08) for x,y in FL[::-1]]+[(E+x,y+.08) for x,y in FL[1:]]
    # ---- parede da frente
    jt=af.translate(Polygon(contorno('c',.97,9.62,11.85)),-4.64,0); qt=quadri(-4.71,6.72,.385,.405); pt=abat(E,2.0,0,4.2,.2); qm=quadri(E,8.36,.48); jn=[abat(E+s*3.0,1.2,5.28,7.93,.12) for s in(-1,1)]
    W=uni(box(-6.67,-4,-2.6,13.2),Polygon([(-2.6,-4),(6.0,-4)]+[(x,y-.1) for x,y in LA[::-1]]+[(-2.6,8.8)]),box(5.7,-4,6.75,8.8)); rel(m,PA,W.difference(uni(jt,qt,pt,qm,*jn)),-ES,0,BR)
    # ---- barrado de chapisco e soleira
    for a,b in((-6.0,-3.4),(-2.6,E-1.7),(E+1.7,6.0)): rel(m,RB,box(a,0,b,1.21),-.01,.045,CH)
    rel(m,PD,box(-3.4,-.07,6.0,.0),-.01,.11,'#5f5547'); rel(m,PD,box(-3.4,-.13,6.0,-.07),-.01,.075,'#6d6252'); rel(m,RB,box(-3.4,-.25,6.06,-.13),-.01,.03,'#a9aca1'); rel(m,RB,box(-3.4,-.75,6.06,-.25),-.01,.045,'#8f8a7c')
    # ---- pilastras, pedestais e cunhal
    for i,(a,b) in enumerate(((-6.67,-6.02),(-3.36,-2.73),(6.06,6.75))):
        p,q=a-(.10,.13,.14)[i],b+(.10,.16,0)[i]; rel(m,MO,box(a,1.5,b,8.56),-.01,.08,BG); rel(m,MO,box(p,-4,q,1.36),-.01,.16,BG); degraus_caixa(m,p,q,1.36,0,.16,BE,[(.05,.05),(.06,.02)],MO); degraus_caixa(m,a,b,1.47,0,.08,BE,[(.06,.06),(.06,.03)],MO)
        if i<2: a,b=(-6.60,-5.96) if i==0 else (-3.33,-2.66); rel(m,MO,box(a,8.85,b,9.45),-.01,.12,BG); a,b=(-6.52,-6.02) if i==0 else (-3.26,-2.75); rel(m,MO,box(a,9.45,b,12.5),-.01,.08,BG); degraus_caixa(m,a,b,12.47,0,.08,BE,[(.06,.03),(.05,.08),(.07,.12),(.08,.16)],MO)
    rel(m,MO,box(-6.02,5.05,-3.36,5.24),-.01,.04,BG)
    with lado_d(m,6.75): rel(m,MO,box(-.08,1.5,.62,8.56),-.01,.06,BG); rel(m,MO,box(-.16,-4,.76,1.36),-.01,.14,BG); degraus_caixa(m,-.16,.76,1.36,0,.14,BE,[(.05,.05),(.06,.02)],MO); rel(m,PD,box(-.21,-.13,.80,0),-.01,.19,'#8d7d64')
    # ---- cornijas: reta na torre e no cunhal, em arco sobre a nave
    CP=[(0,0),(.04,0),(.04,.05),(.08,.08),(.08,.12),(.17,.18),(.22,.205),(.22,.25),(.27,.27),(.27,.33),(0,.37)]; FI=[(0,0),(.05,.02),(.08,.05),(.08,.08),(0,.12)]
    varre(m,MO,[(x,y-.33) for x,y in LA],CP,BE,0,False); varre(m,MO,FL,FI,BE,0,False); re=lambda P,d,f,k=1:[(a+(d if i<len(P)-1 else f),b*k) for i,(a,b) in enumerate(P)]
    cornija(m,MO,-6.67,-2.73,-4.4,0,8.53,re(CP,.06,-.3),BE); cornija(m,MO,-6.67,-2.73,-4.4,0,8.21,re(FI,.08,.0,1.4),BE,'fed')
    cornija(m,MO,6.06,6.75,-29.,0,8.53,re(CP,.06,-.35),BE,'fde'); cornija(m,MO,6.06,6.75,-29.,0,8.21,re(FI,.08,.0,1.4),BE,'fde')
    # ---- quadrifólios em funil
    for q,k in((qm,1.),(qt,.8)):
        for e,p in((.22*k,.05),(.13*k,.09),(.05,.13)): rel(m,MO,bf(q,e).difference(q),-.01,p,BE)
        rel(m,RB,q.difference(bf(q,-.03)),-ES,.03,'#a3957c'); rel(m,RB,q,-ES,-ES+.03,'#2b251e')
    # ---- janelas, brasão e portal
    for s,v in zip((-1,1),jn): _janela_pedro(m,E+s*3.0,v,BG,BE,VD)
    _brasao_pedro(m,E,'#b09a78'); _portal_pedro(m,E,pt,BG,BE,VD)
    # ---- frontão de volutas
    R=[(4.0,8.75),(4.0,9.63)]+[(3.88+.38*math.cos(t),9.98+.38*math.sin(t)) for t in np.radians((-50,-25))]+curva([(4.27,10.0),(4.30,10.5),(4.09,11.05),(3.77,11.58),(3.72,11.80),(3.83,11.96),(3.79,12.08),(3.67,12.12),(3.55,12.08),(3.50,11.96),(3.47,11.80)],2)+curva([(3.44,11.80),(3.28,11.86),(2.95,11.97),(2.62,12.0),(2.38,11.88),(2.30,11.72)],2)+curva([(2.26,11.72),(1.95,11.85),(1.57,12.13),(1.33,12.50),(1.23,12.95),(1.28,13.18),(1.47,13.30),(1.48,13.45)],2)+[(1.42,13.55),(.95,13.57)]+[(x,13.57+.32*(1-(x/.95)**2)) for x in(.75,.5,.25)]+[(0,13.89)]
    F=af.translate(simet(R),E,0); lv=af.translate(uni(*[Point(s*3.88,9.98).buffer(.39,4) for s in(-1,1)]),E,0); base=Polygon([(E-4.6,8.6),(E+4.6,8.6)]+[(x,y+.0) for x,y in LA[::-1]]); FR=F.difference(bf(F,-.36)).difference(uni(base,box(E-3.52,8.6,E+3.52,10.4),box(E-4.2,8.6,E+4.2,9.62),box(E-.93,13.1,E+.93,14.2)).difference(lv)); FR=max(partes(FR),key=lambda q:q.area) if False else FR
    PN=F.difference(base); rel(m,PA,PN,-.45,0,BR); rel(m,MO,uni(FR,lv).difference(base),-.47,.06,BE); costas(m,RB,uni(FR,lv,PN),-.47,'#e6dfcd')
    for a,b in((-.085,-.14),(-.22,-.275)): rel(m,MO,bf(F,a).difference(bf(F,b)).intersection(FR).difference(lv),.05,.085,cor(BE,1.12))
    for s in(-1,1):
        for x,y,r,n,k in((3.88,9.97,.34,2.1,1),(2.57,11.70,.27,1.8,-1),(3.66,11.96,.15,1.2,-1),(1.33,13.35,.14,1.2,1)): voluta(m,MO,E+s*x,y,r,.06,.04,BE,s*k,n,90,k=1.12)
        a,b=sorted((E+s*.93,E+s*1.53)); degraus_caixa(m,a,b,13.50,-.45,0,BE,[(.07,.04),(.07,.08),(.08,.13),(.05,.10)],MO); pinhao(m,E+s*1.26,13.77,-.22,.60,.15,BE,MO,True,7)
    varre(m,MO,arco(E,1.96,13.55,.26,9),[(0,0),(.05,0),(.05,.07),(.11,.13),(.14,.16),(.14,.22),(-.47,.25)],BE,0)
    degraus_caixa(m,E-.21,E+.15,14.02,-.40,.05,BE,[(.08,.08),(.08,.04),(.10,.0)],MO); cruzeta(m,E-.03,14.24,-.05,1.76,1.16,.19,'#b3a083',.725,.20,MO,.19)
    # ---- pinha grande do cunhal
    zp=-.34; bl(m,MO,6.02,6.58,8.85,9.30,zp-.28,zp+.28,BE,'xXYzZ'); m.torno(MO,[(.26,9.30),(.20,9.42),(.17,9.60),(.16,9.80),(.24,9.86),(.31,10.0),(.32,10.10),(.27,10.24),(.15,10.34),(.14,10.44),(.17,10.60),(.18,10.68),(.12,10.72),(.13,10.78),(.08,10.86),(0,10.90)],(6.30,0,zp),BE,9)
    # ---- torre
    _torre_pedro(m,jt,BR,BG,BE,VD)
    # ---- nave: lados, platibanda, telhado; corpo do fundo e anexo
    yt=11.9; gr=.42; X1=6.50; zf=-29.
    with lado_d(m,6.75):
        J=[abat(u,.95,6.2,7.8,.10) for u in(3.1,8.2)]; rel(m,PA,box(.5,-4,-zf,8.8).difference(uni(*J)),-.45,0,BR)
        for v,u in zip(J,(3.1,8.2)): rel(m,MO,v.buffer(.22,join_style='mitre').difference(v),-.01,.06,BE); cimalha(m,u-.78,u+.78,5.82,BE,.6,0); folha(m,v,-.28,VD,.35,2,1)
    cornija(m,MO,5.9,X1,zf,-.62,9.66,[(0,0),(.05,0),(.05,.05),(.09,.09),(.14,.12),(.14,.20),(-.12,.24)],BE,'fde'); bl(m,PA,5.9,X1,8.7,9.7,zf,-.62,BR,'XZz',(0,-9.7))
    with lado_e(m,-2.73): rel(m,PA,box(zf,-4,-4.3,10.0),-.3,0,BR); telhas_borda(m,zf-.2,-4.4,10.0,.24,TE,passo=.41,cai=.10)
    agua(m,box(E,zf-.2,X1-.02,-.62),(E,yt,0),(-gr,0)); agua(m,box(-2.97,zf-.2,E,-.62).difference(box(-9,-4.42,-2.70,1)),(E,yt,0),(gr,0)); m.tubo('telha',[(E,yt+.03,-.64),(E,yt+.03,zf-.2)],.13,cor(TE,.92),6,False)
    rel(m,PA,Polygon([(-2.7,8.7),(X1,8.7),(X1,yt-gr*(X1-E)-.02),(E,yt-.02),(-2.7,yt-gr*(E+2.7)-.02)]),-.74,-.50,BR)
    fundo=lambda x0,x1,h,k: rel(m,PA,Polygon([(-x1,-4),(-x0,-4),(-x0,h),(-E,k),(-x1,h)]),-.02,0,BR)
    with m.com(rotY(math.pi),(0,0,zf)): fundo(-2.73,6.75,9.8,yt-.03)
    a,b,hb=-1.9,5.4,9.2; kb=hb+gr*(b-E); bl(m,PA,a,b,-4,hb,-44.,zf,BR,'xX'); agua(m,box(E,-44.25,b+.25,zf),(E,kb,0),(-gr,0)); agua(m,box(a-.25,-44.25,E,zf),(E,kb,0),(gr,0))
    with m.com(rotY(math.pi),(0,0,-44.)): fundo(a,b,hb,kb-.02)
    with lado_d(m,b):
        for u in(33.,40.): o=Point(u,7.2).buffer(.5,3); rel(m,MO,bf(o,.14).difference(o),-.01,.06,BE); rel(m,RB,o,-.01,.02,'#3a4140')
    bl(m,PA,-6.6,-2.7,-4,4.7,zf,-4.35,BR,'xz'); m.chapa('cimento',box(-6.6,zf,-2.7,-4.35),4.45,'#b3aa98'); bl(m,MO,-6.68,-6.35,4.7,4.82,zf-.05,-4.3,BE,'xXYzZ')
    _escada_pedro(m,E,zmax)
def _janela_pedro(m,x,v,BG,BE,VD):
    """janela alta: ombreiras com pé de balaústre, sobreverga de pontas, peitoril, grade rendada e folhas de vidro"""
    rel(m,MO,box(x-.85,5.78,x+.85,7.98).union(abat(x,1.7,7.8,8.04,.10)).difference(v),-.01,.07,BG); rel(m,MO,box(x-.72,5.78,x+.72,7.86).union(abat(x,1.44,7.7,8.0,.10)).difference(v),-.01,.12,BE)
    varre(m,MO,arco(x,1.84,7.88,.23,9),[(0,0),(.05,0),(.05,.04),(.12,.10),(.17,.12),(.17,.18),(0,.21)],BE,.03)
    for s in(-1,1):
        bl(m,MO,x+s*.76-.13,x+s*.76+.13,5.26,5.84,-.05,.05,BG,'xXZ'); m.torno(MO,[(.13,0),(.13,.05),(.08,.10),(.135,.24),(.12,.34),(.075,.44),(.12,.51),(.12,.57)],(x+s*.76,5.26,.05),BG,8)
    degraus_caixa(m,x-.90,x+.90,5.00,0,.03,BE,[(.06,.02),(.05,.07),(.05,.12),(.08,.17)],MO)
    z=-.24; w=.60; rel(m,MD,v,z-.12,z-.05,VD); m.caixa(MD,(x,6.15,z-.02),(.09,1.7,.06),VD,faces='xXZ'); m.caixa(MD,(x,6.99,z-.01),(1.2,.10,.08),VD,faces='yYZ')
    for s in(-1,1): a,b=sorted((x+s*.055,x+s*(w-.03))); folha(m,box(a,5.32,b,6.93),z-.04,VD,0.,2,4)
    folha(m,box(x-w+.03,7.05,x+w-.03,7.77),z-.04,VD,0.,4,2)
    m.quad('gradil',(x-w,5.32,-.07),(x+w,5.32,-.07),(x+w,6.06,-.07),(x-w,6.06,-.07),'#ffffff',[(0,2),(3.2,2),(3.2,0),(0,0)])
    for y in(5.33,6.07): m.caixa('ferro',(x,y,-.07),(1.2,.035,.05),'#1f2427',faces='yYZ')
def _brasao_pedro(m,x,col):
    sh=af.translate(simet([(.10,5.42),(.28,5.50),(.33,5.66),(.50,5.90),(.56,6.08),(.66,6.28),(.72,6.50),(.66,6.78),(.45,6.76),(.30,6.84)]),x,0); rel(m,PD,sh,-.01,.05,cor(col,.92)); i=af.scale(sh,.62,.62,origin=(x,6.23)); rel(m,PA,i,.03,.07,'#e9e2d2')
    L=LineString(np.asarray(sh.exterior.coords)[:,:2]); n=20
    for k in range(n):
        p=L.interpolate((k+.5)/n,normalized=True); r=.09 if k%2 else .07; d=np.array([x-p.x,6.23-p.y]); d/=np.hypot(*d); m.esfera(PD,(p.x+d[0]*.05,p.y+d[1]*.05,.055),(r,r,r*.8),cor(col,1.08 if k%2 else .95),6,3)
    for s in(-1,1):
        a=math.radians(90-s*42); u=np.array([math.cos(a),math.sin(a)]); w=np.array([-u[1],u[0]]); o=np.array([x,6.34]); q=[o-u*.42-w*.028,o+u*.42-w*.028,o+u*.42+w*.028,o-u*.42+w*.028]; rel(m,PD,Polygon(q),.06,.115,col); t=o+u*.34; rel(m,PD,Polygon([t,t+u*.10,t+u*.10+w*.15*s,t+w*.15*s]).buffer(0),.06,.11,col); e=Point(*(o-u*.47)).buffer(.085,2); rel(m,PD,e.difference(Point(*(o-u*.47)).buffer(.04,2)),.06,.11,col); voluta(m,PD,x+s*.47,6.68,.12,.04,.06,col,s,1.1)
    m.torno(PD,[(.25,0),(.29,.05),(.24,.09),(.27,.18),(.22,.24),(.23,.31),(.26,.34),(.18,.38),(.15,.46),(.07,.52),(0,.54)],(x,6.78,.03),col,9,esc=(1,.42)); m.esfera(PD,(x,7.36,.04),.055,col,6,4); cruzeta(m,x,7.40,.04,.22,.20,.05,col,.62)
def _portal_pedro(m,x,v,BG,BE,VD):
    """portal: pilastras caneladas de capitel folhado, aletas, arquivolta de faixas e a cornija que se arqueia no meio"""
    CL='#d8ccb4'
    for s in(-1,1):
        with m.com(np.diag([s,1.,1.]),(x,0,0)):
            rel(m,MO,box(1.0,.54,1.36,3.52),-.01,.07,BG); [bl(m,MO,1.055+.095*k,1.055+.095*k+.055,.66,3.46,.07,.115,BG,'xXYyZ') for k in range(3)]
            rel(m,MO,Polygon([(1.42,.54),(1.72,.54),(1.72,.98),(1.66,1.08),(1.585,1.20),(1.57,1.45),(1.55,3.55),(1.42,3.55)]),-.01,.06,BG); rel(m,PA,box(1.45,.70,1.545,3.40),.05,.075,CL)
            bl(m,MO,.94,1.39,-.02,.47,0,.16,BG); bl(m,MO,1.39,1.78,-.02,.47,0,.12,BG); degraus_caixa(m,.98,1.38,.47,0,.13,BE,[(.045,.05),(.04,.02)],MO); degraus_caixa(m,1.40,1.74,.47,0,.09,BE,[(.045,.05),(.04,.02)],MO)
            for u,z in((1.165,.16),(1.585,.12)): q=chanfro(u-.13,u+.13,.07,.42,.05); rel(m,MO,q,z-.01,z+.012,CL); m.esfera(MO,(u,.245,z+.012),(.085,.115,.035),BE,8,3)
            # capitel folhado
            degraus_caixa(m,1.0,1.36,3.48,0,.08,BE,[(.05,.03)],MO); m.perfil(MO,Polygon([(1.01,3.53),(1.35,3.53),(1.41,3.97),(.95,3.97)]),(0,0,-.01),X,Y,Z,.12,BG); bl(m,MO,.93,1.43,3.97,4.06,0,.18,BE,'xXYyZ')
            for k,u in enumerate((1.06,1.18,1.30)): m.esfera(MO,(u,3.67,.11),(.055,.13,.05),cor(BE,1.06),6,4); m.esfera(MO,(u+(k-1)*.03,3.84,.12),(.05,.09,.05),cor(BG,1.05),6,4)
            for u,t in((1.0,1),(1.36,-1)): voluta(m,MO,u,3.90,.075,.10,.07,BE,t,1.1)
            # aleta de folhagem do lado de fora
            rel(m,MO,Polygon([(1.42,3.45),(1.56,3.41),(1.64,3.50),(1.60,3.70),(1.66,3.90),(1.76,4.12),(1.80,4.27),(1.70,4.36),(1.42,4.36)]),-.01,.09,BG); voluta(m,MO,1.70,4.24,.10,.04,.09,BE,1,1.2); voluta(m,MO,1.57,3.51,.07,.04,.08,BE,-1,1.0); m.esfera(MO,(1.58,3.90,.10),(.06,.17,.05),BE,6,4)
            bl(m,MO,1.0,1.44,4.06,4.54,0,.12,BG,'xXYZ')
    R=_R(2.0,.2); c=Point(x,4.2-R)
    for i,(r0,r1,p) in enumerate(((0,.09,.07),(.09,.20,.11),(.20,.32,.15))): rel(m,MO,c.buffer(R+r1,32).difference(c.buffer(R+r0,32)).intersection(box(x-1.0,3.5,x+1.0,5)),-.01,p,(BE,BG,BE)[i])
    rel(m,MO,Polygon([(x-1.45,4.38)]+arco(x,2.7,4.38,.12,9)+[(x+1.45,4.38),(x+1.45,4.56)]+arco(x,2.7,4.54,.16,9)[::-1]+[(x-1.45,4.56)]).buffer(0),-.01,.11,BG)
    P=[(x-1.75,4.46),(x-1.36,4.46)]+arco(x,2.72,4.46,.20,11)[1:-1]+[(x+1.36,4.46),(x+1.75,4.46)]; varre(m,MO,P,[(0,0),(.05,0),(.05,.05),(.10,.10),(.14,.12),(.14,.16),(.23,.24),(.28,.265),(.28,.34),(0,.39)],BE,0)
    # folhas de almofadas de cantos cortados
    rel(m,MD,v,-.34,-.27,VD); m.caixa(MD,(x,2.05,-.24),(.12,4.1,.07),cor(VD,1.15),faces='xXZ')
    for s in(-1,1):
        for a,b in((3.16,3.80),(1.45,2.98),(.36,1.26)):
            q=chanfro(x+s*.51-.33,x+s*.51+.33,a-.09,b+.09,.13); rel(m,MD,q.difference(q.buffer(-.06,join_style='mitre')),-.28,-.225,cor(VD,1.3)); i=q.buffer(-.12,join_style='mitre'); rel(m,MD,i,-.28,-.235,VD); [bl(m,MD,x+s*.51+u-.035,x+s*.51+u+.035,a+.10,b-.10,-.24,-.205,cor(VD,1.2),'xXYyZ') for u in(-.11,0,.11)]
        for y in(.18,1.355,3.07): m.caixa(MD,(x+s*.53,y,-.255),(.82,.05,.04),cor(VD,1.25),faces='yYZ')
def _torre_pedro(m,jt,BR,BG,BE,VD):
    x0,x1,zt=-6.67,-2.73,-4.4; xc,zc=(x0+x1)/2,zt/2
    for f,x,u0,u1,jan in((lado_e,x0,zt,0.,True),(lado_d,x1,0.,-zt,False)):
        with f(m,x):
            j=af.translate(jt,(u0+u1)/2+4.64,0) if jan else None; rel(m,PA,box(u0,-4 if jan else 8.7,u1,13.2).difference(j) if jan else box(u0,8.7,u1,13.2),-.45,0,BR)
            for s,a in((0,u0),(1,u1)):
                q=lambda w,y0,y1: box(a if s==0 else a-w,y0,a+w if s==0 else a,y1)
                if jan: rel(m,MO,q(.62,1.5,8.56),-.01,.08,BG); rel(m,MO,q(.78,-4,1.45),-.01,.16,BG)
                rel(m,MO,q(.62,8.85,9.45),-.01,.10,BG); rel(m,MO,q(.55,9.45,12.5),-.01,.06,BG); b=q(.55,0,1).bounds; degraus_caixa(m,b[0],b[2],12.47,0,.06,BE,[(.06,.03),(.05,.08),(.07,.12),(.08,.16)],MO)
            if jan: rel(m,RB,box(u0+.7,0,u1-.7,1.21),-.01,.045,'#857259'); rel(m,MO,box(u0+.62,5.05,u1-.62,5.24),-.01,.04,BG); _janela_torre(m,j,BE,VD)
    with m.com(rotY(math.pi),(0,0,zt)): rel(m,PA,box(-x1,4.4,-x0,13.2),-.02,0,BR)
    _janela_torre(m,jt,BE,VD)
    cornija(m,MO,x0,x1,zt,0,12.73,[(0,0),(.09,0),(.09,.05),(.14,.09),(.14,.14),(0,.17)],BE); cornija(m,MO,x0,x1,zt,0,13.02,[(0,0),(.08,0),(.08,.06),(.13,.11),(.13,.15),(.22,.21),(.27,.23),(.27,.31),(-.2,.35)],BE); m.chapa('cimento',box(x0-.1,zt-.1,x1+.1,.1),13.33,'#a89c86')
    for sx in(-1,1):
        for sz in(-1,1): m.torno(MO,[(.20,0),(.20,.30),(.15,.36),(.17,.42),(.30,.56),(.34,.66),(.29,.72),(.15,.77),(.12,.90),(.10,1.02),(.14,1.06),(.10,1.12),(.13,1.20),(.12,1.26),(0,1.34)],(xc+sx*1.66,13.33,zc+sz*1.86),BE,8)
    c=(xc+.04,0,zc); BC='#e6e0d1'; CC='#c4b79c'
    facetado(m,RB,[(1.76,13.3),(1.76,14.06)],c,BC,nervo=.07,nc=BE); facetado(m,MO,[(1.76,14.02),(1.84,14.06),(1.84,14.12),(1.98,14.24),(1.98,14.33),(1.74,14.40)],c,BE)
    facetado(m,RB,[(1.76,14.38),(1.50,14.54),(1.31,14.74),(1.19,14.98),(1.13,15.18)],c,BC,nervo=.05,nc='#d8cfbb'); facetado(m,RB,[(1.13,15.18),(1.11,15.80)],c,BC,nervo=.075,nc='#d8cfbb'); facetado(m,MO,[(1.11,15.74),(1.18,15.78),(1.18,15.84),(1.27,15.90),(1.27,15.98),(1.08,16.03)],c,CC)
    facetado(m,RB,[(1.10,16.0),(1.10,16.24),(1.02,16.50),(.86,16.77),(.67,16.98),(.47,17.16),(.33,17.24)],c,BC,duro=40,nervo=.05,nc='#d8cfbb'); facetado(m,MO,[(.29,17.20),(.27,17.40),(.35,17.45),(.35,17.52),(.16,17.76),(0,17.92)],c,'#d5cbb6')
    o=Point(0,15.46).buffer(.17,3)
    with m.com(None,(c[0],0,c[2])): rel(m,MO,bf(o,.06).difference(o),1.08,1.17,CC); rel(m,RB,o,1.08,1.13,'#1b1814')
def _janela_torre(m,j,BE,VD):
    x0,y0,x1,y1=j.bounds; xc=(x0+x1)/2; rel(m,MO,uni(j.buffer(.17,join_style='mitre'),Polygon([(xc-.13,y1+.12),(xc+.13,y1+.12),(xc,y1+.32)])).difference(j),-.01,.06,BE)
    for s in(-1,1): bl(m,MO,xc+s*.57-.13,xc+s*.57+.13,11.26,11.36,0,.10,BE,'xXYyZ')
    folha(m,j,-.30,VD,.35,1,2)
def _escada_pedro(m,E,zm):
    """patamar com degrau de soleira, três degraus que dobram até o cunhal e dez largos, com mureta à esquerda e terraço à direita"""
    Z1=.41*zm; t=(zm-Z1)/12; ho=.178; y0=-.22; xe=-3.45; TR='#94876f'; ES='#665b4b'; pa=box(E-1.5,0,E+1.5,.62); m.extrude(PD,pa,-.6,-.25,ES,False); m.extrude(PD,pa.buffer(.04,join_style='mitre'),-.26,-.20,TR)
    for k in range(1,14):
        y=y0-ho*k; z=Z1+t*(k-1)
        if k<4: d=.36*(k-1); q=[(xe,-.3),(xe,z),(4.85+d,z),(6.02+d,.12 if k<3 else .30),(6.02+d,-.3)]
        else: q=[(xe,.2),(xe,z),(6.35,z),(6.75,z-.10),(6.95,z-.34),(6.95,.2)]
        g=Polygon(q); m.extrude(PD,g,-4,y-.05,cor(ES,1-.06*(k%2)),False); m.extrude(PD,g.buffer(.045,join_style='mitre'),y-.065,y,cor(TR,1-.06*(k%3)))
    # mureta que desce com os degraus
    q=Polygon([(.12,-4),(zm+.25,-4),(zm+.25,y0-ho*13+.35),(zm-.1,y0-ho*13+.62),(Z1+.15,.16),(.12,.16)]); MU='#cfc3a6'; cp=LineString([(.12,.16),(Z1+.15,.16),(zm-.1,y0-ho*13+.62),(zm+.30,y0-ho*13+.35)]).buffer(.05,cap_style='flat',join_style='mitre')
    for ez,xx in((X,xe-.32),((-1,0,0),xe)): m.perfil(PA,q,(xx,0,0),Z,Y,ez,.32,MU); m.perfil(MO,cp,(xx+(-.05 if ez is X else .05),0,0),Z,Y,ez,.42,'#a3967c')
    # terraço da direita, no nível do quarto degrau
    zt=Z1+3*t; bl(m,PA,6.95,8.3,-4,y0-ho*4+.02,-1.2,zt-.3,'#b9ab8c','XYZz')
