"""Parque Dona Lindu, em Boa Viagem: contorno do mapa, alturas e posições tiradas de fotos de rua feitas da avenida.
Das fotos: o teatro tem perto de 19 m no lado da praça e desce em curva para o sul; a galeria, 9 m; a marquise, uns 5; os mastros de luz, 40. A boca de cena vermelha se abre para a praça, com a entrada de tampo mais alto ao lado, e debaixo da marquise há dois blocos escuros e um claro.
Estimados: o lado do teatro virado para o parque (portas de serviço), a entrada da galeria, os tampos e o desenho do piso.
Os caminhos do parque passam por baixo da marquise, como na vida real: ali o vão é de 3,8 m, não há pilar a menos de 5,5 m do eixo, e o contorno (função contorno) fica aberto.
Tudo aqui está desenhado como no mapa: x para leste, z para o sul."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, LineString, MultiLineString, Point, box
from malha import *
from casario import X, Y, Z, MO
from igrejas_olinda import escorrido, curva, bl
NOME='Parque Dona Lindu'; TEXTO='Teatro e galeria de curvas brancas, de frente para o mar.'
LUGAR=(-8.14146,-34.90398); OLHA=110
BR='#f6f6f2'; SJ='#c9c8bd'; VM='#b3202a'; VE='#7d141c'; CO='#d9d6cc'; EC='#171a1d'; PI=math.pi
TEATRO=[(-28.9,26.2),(-34.1,38.2),(-35.2,44.4),(-34.8,50.6),(-32.7,56.7),(-29.5,61.6),(-25.8,65.2),(-21.4,68.),(-15.5,70.),(-8.3,70.5),(-2.6,69.4),(4.,66.1),(9.1,61.3),(12.4,56.1),(14.2,50.5),(14.6,46.7),(14.2,41.2),(12.6,36.2),(9.,30.2),(4.,25.9),(-2.8,23.9),(-11.5,24.9)]
GALERIA=[(27.1,-39.9),(31.4,-38.8),(35.1,-38.6),(38.4,-39.2),(44.8,-42.2),(49.2,-46.9),(51.1,-50.5),(52.2,-53.4),(52.6,-56.8),(52.7,-61.4),(50.3,-67.5),(45.6,-73.),(41.7,-75.1),(37.8,-76.4),(33.8,-76.6),(28.,-75.6),(22.2,-72.8),(17.2,-68.1),(14.9,-62.4),(14.5,-57.2),(15.4,-53.2),(18.5,-46.8)]
CT,CG=(-10.4,46.1),(33.7,-57.8)      # os meios dos dois volumes
LESTE=[(-10.4,27.),(-13.,20.1),(-15.3,9.7),(-15.,1.8),(-13.2,-6.7),(-9.7,-17.),(-3.2,-26.4),(4.5,-32.5),(14.6,-36.9),(27.1,-39.9),(30.,-41.)]; OESTE=[(-24.,27.),(-24.2,19.2),(-26.5,10.4),(-27.4,3.4),(-27.9,-2.5),(-27.7,-12.5),(-26.6,-21.1),(-24.7,-28.7)]; BICO=[(-16.6,-52.),(-4.5,-33.1),(6.6,-41.4),(18.5,-46.8),(24.,-48.)]
CAMINHOS=[[(-27.9,-24.),(-29.5,-6.),(-28.6,6.5),(-26.1,18.9),(-30.9,22.9),(-35.8,31.2),(-39.8,42.2),(-39.3,50.3),(-35.8,59.8),(-20.6,77.)],[(27.7,52.2),(16.4,46.4),(16.6,42.7),(14.4,35.),(12.4,31.2),(8.9,27.3),(4.9,24.2),(.6,22.4),(-3.8,21.9),(-10.8,22.4),(-26.1,18.9)],
    [(13.1,-72.6),(10.6,-58.2),(10.4,-52.3),(11.7,-43.7),(13.,-41.5),(16.9,-37.5),(20.6,-36.1),(26.4,-35.5),(32.1,-35.7),(40.2,-38.),(46.,-41.2),(63.,-36.1),(33.9,33.4)],[(48.,-87.2),(36.7,-86.),(17.2,-76.),(13.1,-72.6)]]
EIXO=MultiLineString(CAMINHOS)      # os caminhos de pedestre do mapa que encostam nos prédios
MASTROS=[(2.,-1.6),(21.,29.5),(43.,-31.)]
def raios(pts,c,n=180):
    """o raio do volume em cada rumo: o contorno do mapa alisado, sempre convexo e a mais de 2,6 m do eixo dos caminhos"""
    t=np.linspace(-PI,PI,n,endpoint=False); k=np.hanning(13); k/=k.sum(); alisa=lambda v:np.convolve(np.r_[v[-6:],v,v[:6]],k,'valid')
    def mede(g): return np.array([LineString([c,(c[0]+60*math.cos(a),c[1]+60*math.sin(a))]).intersection(g).length for a in t])
    faz=lambda r:Polygon(np.c_[c[0]+r*np.cos(t),c[1]+r*np.sin(t)]); g=faz(alisa(mede(Polygon(pts)))); q=np.asarray(g.exterior.coords)
    for l in CAMINHOS:
        for a,b in zip(np.array(l),np.array(l)[1:]):      # cada trecho do caminho corta o volume por uma reta, se o corte for pequeno
            u=(b-a)/np.hypot(*(b-a)); v=np.array([-u[1],u[0]]); v=v if (np.array(c)-a)@v>0 else -v; falta=2.75-((q-a)@v).min()
            if 0<falta<2.6 and g.distance(LineString([a,b]))<4: o=a+v*2.75; g=g.intersection(Polygon([o-u*99,o+u*99,o+u*99+v*99,o-u*99+v*99]))
    return (lambda r:lambda a:np.interp((np.asarray(a)+PI)%(2*PI)-PI,np.r_[t,PI],np.r_[r,r[0]]))(alisa(mede(g.buffer(-11).buffer(11,quad_segs=24))))
RT,RG=raios(TEATRO,CT),raios(GALERIA,CG)
def volta(c,R,a0=0.,a1=2*PI,n=180,d=0.): a=np.linspace(a0,a1,n+1); r=R(a)-d; return np.c_[c[0]+r*np.cos(a),c[1]+r*np.sin(a)]
def roda(c,R,d=0.): return Polygon(volta(c,R,n=120,d=d)[:-1])
_q=np.polyfit([21,26,32,38,44,50,56,61,66,71],[19.3,19.5,19.3,18.2,16.3,13.8,11.1,8.9,6.9,5.2],5)
def alto_t(z): return np.polyval(_q,np.clip(z,21,71))      # a beira do teatro: alta na praça, desce em curva para o sul
def alto_g(z): return 9.+0*np.asarray(z,float)
def miuda(m,mat,k): m.b[(m.no,mat)][2][-1]*=k      # textura mais fina na última peça: numa parede lisa e enorme, o desenho do reboco se repetiria
def face(m,c,R,a,y=0.,d=0.): r=float(R(a))-d; return m.com(rotY(PI/2-a),(c[0]+r*math.cos(a),y,c[1]+r*math.sin(a)))      # referencial colado na parede curva: z sai dela
def arco_y(m,mat,c,R,a0,a1,d0,d1,y,col,n=24,baixo=False):
    """tira horizontal que acompanha a curva, entre dois recuos"""
    A,B=volta(c,R,a0,a1,n,d0),volta(c,R,a0,a1,n,d1); f=lambda q:np.c_[q[:,0],np.broadcast_to(y(q[:,1]) if callable(y) else y,len(q)),q[:,1]]; m.grade(mat,np.stack([f(A),f(B)]),col,np.stack([A,B]),inv=baixo)
def pele(m,mat,c,R,a0,a1,y0,y1,col,d=0.,n=24,dentro=False):
    """tira vertical lisa da parede curva; y1 pode ser função de z"""
    A=volta(c,R,a0,a1,n,d); L=np.r_[0,np.cumsum(np.hypot(*np.diff(A,axis=0).T))]; f=lambda y:np.c_[A[:,0],np.broadcast_to(y(A[:,1]) if callable(y) else y,len(A)),A[:,1]]; P=np.stack([f(y1),f(y0)]); m.grade(mat,P,col,np.stack([np.c_[L,-P[0,:,1]],np.c_[L,-P[1,:,1]]]),inv=dentro)
def volume(m,c,R,alto,vaos,sem):
    """parede branca inteira, com as chuvas escorridas de cima, a beira grossa e a laje curva da coberta. vaos=[(a0,a1,y0,y1,recuo)] em ângulo"""
    def tira(a0,a1,y0,y1,k):
        n=max(2,int((a1-a0)*float(R((a0+a1)/2))/.9)); P=volta(c,R,a0,a1,n); L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; escorrido(m,P,y0,(lambda u:float(y1(np.interp(u,L,P[:,1])))) if callable(y1) else y1,BR,SJ,sem+k,MO,.45,6,.42); miuda(m,MO,4.)
    V=sorted(vaos); a=V[0][0]
    for i,(a0,a1,y0,y1,e) in enumerate(V):
        if y0>-.5: tira(a0,a1,-1.,y0,i*9+1)
        tira(a0,a1,y1,alto,i*9+2); b=V[(i+1)%len(V)][0]+(2*PI if i+1==len(V) else 0); tira(a1,b,-1.,alto,i*9+3); arco_y(m,MO,c,R,a0,a1,0,e,y1,cor(BR,.86),baixo=True)
        if y0>-.5: arco_y(m,MO,c,R,a0,a1,0,e,y0,BR)
        for q,s in((a0,1),(a1,-1)):
            A,B=volta(c,R,q,q,1)[0],volta(c,R,q,q,1,e)[0]; u=[(A[0],max(y0,-1),A[1]),(B[0],max(y0,-1),B[1]),(B[0],y1,B[1]),(A[0],y1,A[1])]; m.quad(MO,*(u[::-1] if s>0 else u),cor(BR,.9))
    arco_y(m,MO,c,R,0,2*PI,0,.4,alto,BR,150); pele(m,MO,c,R,0,2*PI,lambda z:alto(z)-.7,alto,cor(BR,.92),.4,150,True); pele(m,'concreto',c,R,0,2*PI,-1.,.10,'#bcbab0',-.03,150)      # a beira grossa e o pé manchado
    g=roda(c,R,.38); z0,z1=g.bounds[1]+.02,g.bounds[3]-.02; zs=np.linspace(z0,z1,26); E=[LineString([(-99,z),(99,z)]).intersection(g).bounds for z in zs]; P=np.array([[(e[0],float(alto(z))-.55,z),(e[2],float(alto(z))-.55,z)] for e,z in zip(E,zs)]); m.grade(MO,P,'#c6c5bc',P[:,:,[0,2]]*4,inv=True)
def teatro(m):
    b0,b1=math.radians(-69.),math.radians(-38.); p0,p1=math.radians(-121.),math.radians(-77.); s0,s1=math.radians(168.),math.radians(178.)
    volume(m,CT,RT,alto_t,[(p0,p1,-1.,5.1,.5),(b0,b1,1.9,6.6,.4),(s0,s1,-1.,4.6,.35)],3)
    pele(m,'tinta',CT,RT,b0,b1,1.9,6.6,VM,.4,18); pele(m,'tinta',CT,RT,p0,p1,-1.,5.1,VM,.5,20); pele(m,'metal',CT,RT,s0,s1,-1.,4.6,'#8d9194',.35,6)
    for i in range(1,8):
        with face(m,CT,RT,b0+(b1-b0)*i/8,0,.4): bl(m,'tinta',-.05,.05,1.9,6.6,-.02,.05,VE)
    with face(m,CT,RT,(b0+b1)/2,0,.4): bl(m,'tinta',-.02,.02,1.95,6.55,0,.09,'#2b0a0d')
    for i in range(5):      # as portas de vidro da entrada, na parede vermelha
        with face(m,CT,RT,p0+(p1-p0)*(i+1)/6,0,.5):
            bl(m,'vidro_escuro',-1.2,1.2,.02,2.9,.02,.07,'#26313a'); [bl(m,'metal',x-.035,x+.035,0,2.98,.03,.12,'#dfe3e4') for x in(-1.2,0,1.2)]; bl(m,'metal',-1.23,1.23,2.9,2.99,.03,.13,'#dfe3e4','xXYyZ')
    for i in range(1,4):
        with face(m,CT,RT,s0+(s1-s0)*i/4,0,.35): bl(m,'metal',-.03,.03,0,4.6,0,.04,'#5f6366')
    for g in(95.,128.,205.):      # saídas de emergência do lado do parque
        with face(m,CT,RT,math.radians(g)): bl(m,'metal',-1.05,1.05,0,2.35,-.1,.03,'#9da2a4','xXYZ'); bl(m,'ferro',-.02,.02,.02,2.3,0,.045,'#4a4f52'); bl(m,MO,-1.35,1.35,2.5,2.66,-.2,1.1,BR,'xXYyZ')
def galeria(m):
    a0,a1=math.radians(112.),math.radians(147.); volume(m,CG,RG,alto_g,[(a0,a1,-1.,3.3,.45)],41); pele(m,'vidro_escuro',CG,RG,a0,a1,-1.,3.3,'#1d262c',.45,14)
    for i in range(1,9):
        with face(m,CG,RG,a0+(a1-a0)*i/9,0,.45): bl(m,'metal',-.035,.035,0,3.3,0,.09,'#dfe3e4')
    for g in(-20.,-75.):
        with face(m,CG,RG,math.radians(g)): bl(m,'metal',-1.05,1.05,0,2.35,-.1,.03,'#9da2a4','xXYZ'); bl(m,'ferro',-.02,.02,.02,2.3,0,.045,'#4a4f52'); bl(m,MO,-1.35,1.35,2.5,2.66,-.2,1.1,BR,'xXYyZ')
    with m.com(t=(CG[0]+4,8.45,CG[1]-5)): m.torno(MO,[(3.2,0),(3.2,.45),(2.9,.55)],(0,0,0),BR,20); m.torno('vidro_escuro',[(2.9,.5),(2.2,.95),(0,1.2)],(0,0,0),'#39464e',20)      # claraboia
L_=np.array(curva(LESTE,7)); D_=np.diff(L_,axis=0); S_=np.r_[0,np.cumsum(np.hypot(*D_.T))]
def beira(s,d):
    """ponto da beira leste da marquise, a s metros do começo, d para dentro"""
    i=min(np.searchsorted(S_,s,'right')-1,len(D_)-1); u=D_[i]/np.hypot(*D_[i]); p=L_[i]+u*(s-S_[i]); return p[0]+u[1]*d,p[1]-u[0]*d
def onde(z): return float(np.interp(-z,-L_[:,1],S_))      # metro da beira que fica nesta latitude
def bloco(z0,z1,d0,d1): s=np.linspace(onde(z0),onde(z1),9); return Polygon([beira(a,d0) for a in s]+[beira(a,d1) for a in s[::-1]])
TAMPO=Polygon(list(map(tuple,L_))+BICO[::-1]+[tuple(p) for p in curva(OESTE,5)[::-1]]).buffer(0).difference(roda(CT,RT,.05)).difference(roda(CG,RG,.05)); TAMPO=max(partes(TAMPO),key=lambda p:p.area)
ALTO=max(partes(TAMPO.intersection(box(-60,10.6,20,60))),key=lambda p:p.area); BAIXO=max(partes(TAMPO.difference(box(-60,10.6,20,60))),key=lambda p:p.area)
PORTAL=box(-21.4,10.6,-15.9,12.9); BLOCOS=[(bloco(4.6,-3.4,1.1,6.2),EC),(bloco(-15.7,-26.2,1.1,7.4),EC),(bloco(-26.6,-32.3,1.1,7.4),BR)]
def pilares():
    P=[beira(s,d) for d in(1.7,10.4) for s in np.arange(onde(8.),S_[-1]-6,7.8)]+[(-20.,-41.),(-14.,-41.),(-17.2,-47.)]; cheio=shapely.union_all([b for b,_ in BLOCOS]+[PORTAL]).buffer(.6); return [p for p in P if EIXO.distance(Point(p))>5.9 and not cheio.contains(Point(p)) and BAIXO.buffer(-.5).contains(Point(p))]
PILARES=pilares()
def marquise(m):
    for g,a,b,mi in((BAIXO,3.8,4.95,.5),(ALTO,5.1,6.2,.45)):
        m.extrude(MO,g,a+.22,b,BR); m.chapa(MO,g,a+.22,cor(BR,.97),baixo=True); d=g.buffer(-mi); m.extrude(MO,d,a,a+.23,cor(BR,.9),tampa=False); m.chapa('tinta' if g is ALTO else MO,d,a,VM if g is ALTO else '#ecebe4',baixo=True); m.extrude('laje',g.buffer(-.3),b-.1,b+.04,'#d2d0c6')
    for x,z in [(x,z) for x in np.arange(-26.,26.,3.6) for z in np.arange(-48.,9.,3.6)]:      # luminárias no teto, para quem passa por baixo
        if BAIXO.buffer(-1.2).contains(Point(x,z)): m.torno('vidro_simples',[(0,-.05),(.20,-.05),(.24,0)],(x,3.8,z),'#fff6dc',8); m.torno('metal',[(.24,-.03),(.30,-.03),(.30,0)],(x,3.8,z),'#c9cccd',8)
    for g,c in BLOCOS:
        claro=c==BR; m.extrude(MO if claro else 'vidro_escuro',g,-.5,3.81,c,tampa=False); q=np.asarray(g.exterior.coords)[:-1]
        if area2(np.r_[q,q[:1]])<0: q=q[::-1]      # de dentro para fora
        for a,b in zip(q,np.roll(q,-1,0)):
            l=math.hypot(*(b-a)); n=max(1,round(l/1.5)); e=math.atan2(-(b-a)[1],(b-a)[0])
            for i in range(n):
                p=a+(b-a)*i/n
                if not claro: m.caixa('metal',(p[0],1.9,p[1]),(.08,3.8,.12),'#3a4146',rot=e,faces='xXzZ')
            if not claro: c_=(a+b)/2; [m.caixa('metal',(c_[0],y,c_[1]),(l,.1,.14),'#3a4146',rot=e,faces='yYzZ') for y in(.05,2.6)]
        if claro:
            for s in(.3,.7): p=beira(onde(-26.6)+(onde(-32.3)-onde(-26.6))*s,1.1); u=beira(onde(-26.6)+(onde(-32.3)-onde(-26.6))*s,0.); m.caixa('metal',(p[0],1.15,p[1]),(1.,2.3,.1),'#9da2a4',rot=math.atan2(u[0]-p[0],u[1]-p[1]),faces='xXYzZ')
    for x,z in PILARES: m.torno(MO,[(.3,-.5),(.3,3.81)],(x,0,z),BR,14)
    x0,z0,x1,z1=PORTAL.bounds; m.extrude('tinta',box(x0,z0+.3,x1,z1),-.5,5.12,VM,tampa=False); m.extrude(MO,box(x0-.15,z0,x1+.45,z0+.42),-.5,5.12,BR,tampa=False)
    bl(m,'vidro_escuro',-20.5,-16.9,0,2.7,z1-.02,z1+.05,'#26313a'); [bl(m,'metal',x-.035,x+.035,0,2.75,z1,z1+.1,'#dfe3e4') for x in(-20.5,-19.3,-18.1,-16.9)]
def praca(m):
    """piso de concreto em placas, entre os dois volumes, com um banco corrido do lado da avenida"""
    g=Polygon([(-13.,16.5),(-16.,4.),(-14.,-8.),(-9.,-19.),(2.,-31.),(14.,-36.),(45.,-38.),(59.,-34.),(31.5,31.5),(24.,46.),(17.,42.),(6.,24.)]).difference(EIXO.buffer(3.75)).difference(shapely.union_all([roda(CT,RT),roda(CG,RG)]).buffer(.05)); g=max(partes(g),key=lambda p:p.area).simplify(.15)
    m.extrude('concreto',g,-.4,.02,'#9b978c'); a=math.atan2(-69.5,29.1); u=np.array([math.cos(a),math.sin(a)]); v=np.array([-u[1],u[0]]); k=0
    for i in range(-18,19):
        for j in range(-14,15):
            p=u*i*5.+v*j*5.; q=Polygon([p+u*s+v*t for s,t in((.04,.04),(4.96,.04),(4.96,4.96),(.04,4.96))]).intersection(g.buffer(-.1)); k+=1
            if q.area>.3: m.chapa('concreto',q,.06,cor(CO,.94+.05*((k*7)%5)/4))
def bancos():
    a,b=np.array((33.9,33.4)),np.array((63.,-36.1)); L=np.hypot(*(b-a)); u=(b-a)/L; v=np.array([u[1],-u[0]]); v=v if v[0]<0 else -v; return [Polygon([a+u*s+v*t for s,t in((c,4.6),(c+11,4.6),(c+11,5.2),(c,5.2))]) for c in(6.,23.,40.)]
def mastro(m,x,z):
    """mastro de luz de 40 m, com a coroa de refletores e o para-raios"""
    m.torno('concreto',[(.75,-.3),(.75,.5),(.6,.6)],(x,0,z),'#b9b6ac',12); m.torno(MO,[(.44,.55),(.38,12.),(.27,26.),(.17,38.8)],(x,0,z),'#a9afb1',10); m.torno('metal',[(.9,38.2),(1.0,38.3),(1.0,38.5),(.2,38.6)],(x,0,z),'#8d9496',12); m.tubo('metal',[(x,38.6,z),(x,40.6,z)],.04,'#8d9496',5)
    for i in range(8):
        with m.com(rotY(i*PI/4),(x,38.9,z)): m.caixa('ferro',(0,.1,1.0),(.62,.5,.3),'#3b4144',faces='xXYyzZ'); m.quad('vidro_simples',(-.27,-.1,1.16),(.27,-.1,1.16),(.27,.3,1.16),(-.27,.3,1.16),'#fffbe8')
def contorno(ps): return [roda(CT,RT).simplify(.08),roda(CG,RG).simplify(.08)]+[b.buffer(0) for b,_ in BLOCOS]+[PORTAL]+[box(x-.4,z-.4,x+.4,z+.4) for x,z in PILARES]+[box(x-.7,z-.7,x+.7,z+.7) for x,z in MASTROS]+bancos()
def ergue(m):
    with m.com(rotY(math.radians(OLHA-180)),(0,0,0)):
        teatro(m); galeria(m); marquise(m); praca(m); [mastro(m,*p) for p in MASTROS]
        for b in bancos(): m.extrude('concreto',b,-.3,.46,'#e6e3da'); m.extrude('concreto',b.buffer(.12,join_style='mitre'),.40,.50,'#efede6')
