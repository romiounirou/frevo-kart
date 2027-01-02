"""Antiga Fábrica Tacaruna, levantada do contorno do mapa e de seis fotos da avenida, com a câmera acertada pela posição da chaminé e pela linha do chão.
Das fotos: a torre de 17 m de frente no meio da fachada (tramos a cada 5 m, cornija a 17,4 m), o andar alto recuado uns 8 m e com 24,5 m, o frontão de arco com o óculo, as alturas e os vãos dos três andares, a ala esquerda de 14,6 m que vai até o fim do contorno e a chaminé redonda sobre pé quadrado, com uns 52 m.
Estimados: a ala direita, que as árvores escondem (só o alto do muro aparece, perto de 10 m), o anexo do fim da ala esquerda, os fundos, as pontas, os lados da torre e os telhados. As paredes estão como nas fotos: caiação velha, vãos escuros e manchas de chuva; sem as pichações.
Desenho: x pela fachada, com zero na quina perto da chaminé e negativo para a esquerda de quem olha; z para a avenida."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, Point
from malha import *
from casario import X, Y, Z, MO, anel, contorno as arco_de
from igrejas_olinda import bl, escorrido
from marcos_olinda import ret
NOME='Antiga Fábrica Tacaruna'; TEXTO='A chaminé se vê de longe, no caminho entre Recife e Olinda.'
LUGAR=(-8.03517,-34.87228); OLHA=136
CL='#c8c3b6'; BR='#d2cdc0'; CZ='#99948a'; ES='#7b766d'; PE='#a59f92'; VA='#1f1d1b'; FE='#57514a'; TL='#8f7c72'; PI=math.pi
O=(-15.51,0,10.74); FU=-27.2      # a quina do mapa no desenho e a linha dos fundos
T0,T1,XT=-44.,-27.,-35.5; HT,HA,HE,HD,HX=17.4,24.5,14.6,10.,6.2      # torre; alturas: torre, andar alto, ala esquerda, ala direita e anexo
CH=(7.22,.44); HC=52.
def arco(x,w,a,b,n=4): return Polygon([(x+u,y) for u,y in arco_de('a',w,a,b,n)])
def chuva(m,L,y,sem,n,z=.012,a=(1.,3.6),col=CL,sujo='#77736a',V=()):
    """riscos escuros que descem de uma cornija ou de um peitoril e somem na cor da parede; param antes dos vãos V"""
    r=np.random.default_rng(sem); c0,c1=cor(col),cor(sujo)
    for x in r.uniform(.2,L-.5,n):
        w=r.uniform(.08,.34); h=min([r.uniform(*a)]+[y-v[3]-.3 for v in V if v[3]<y and abs(x+w/2-v[0])<v[1]/2+w/2+.2]); k=r.uniform(.35,.95); t=np.array(c0)*(1-k)+np.array(c1)*k; m.add('parede',[(x,y-h,z),(x+w,y-h,z),(x+w,y,z),(x,y,z)],[Z]*4,[(x,h-y),(x+w,h-y),(x+w,-y),(x,-y)],[c0,c0,t,t],[0,1,2,0,2,3])
def face(m,L,H,V,col=CL,E=.55,sem=1,y0=-.6):
    """parede de 0 a L com os vãos abertos de verdade, em arco abatido: V=[(meio, largura, base, topo)]"""
    F=[arco(*v) for v in V]; g=ret(0,y0,L,H); m.perfil('parede',g.difference(shapely.union_all(F)) if F else g,(0,0,-E),X,Y,Z,E,col)
    for (x,w,a,b),f in zip(V,F):
        u=x-w/2; v=x+w/2; m.quad(MO,(u,a,.02-E),(v,a,.02-E),(v,b,.02-E),(u,b,.02-E),VA); bl(m,MO,x-.035,x+.035,a,b-.03,.03-E,.1-E,FE,'xXZ'); [bl(m,MO,u,v,y-.03,y+.03,.03-E,.1-E,FE,'yYZ') for y in np.linspace(a,b-.25,4)[1:]]
        anel(m,MO,f,.15,-.01,.05,BR,corta=a)
        if a>.3: bl(m,'pedra',u-.16,v+.16,a-.2,a,0,.17,PE,'xXYyZ')
    N=sorted({(a,b) for _,_,a,b in V if a>.3}); B=[(u[1]+.25,v[0]-.24) for u,v in zip(N,N[1:])]+[(N[-1][1]+.25 if N else max(y0,0.),H-.72)]
    for i,(a,b) in enumerate(B): escorrido(m,[(L,.011),(0,.011)],a,b,col,'#6a665e',sem*3+i,'parede',.55,4,.62)      # a caiação encardida entre uma fileira de janelas e outra
    for i,(x,w,a,b) in enumerate(V):
        if a>.3 and (i*7+sem)%3:
            with m.com(t=(x-w/2-.1,0,0)): chuva(m,w+.2,a-.2,sem*31+i,2,a=(.4,1.5 if a>2 else .5))
def corda(m,L,y,h,p,col=BR,mat=MO): bl(m,mat,-p,L+p,y,y+h,0,p,col,'xXYyZ')
def remate(m,L,H,alto=.72):
    """cornija e platibanda do alto de um corpo"""
    corda(m,L,H-alto-.16,.16,.16,CZ); corda(m,L,H-alto,.2,.34,BR); corda(m,L,H-.12,.16,.12,ES); chuva(m,L,H-.12,int(L*13)%97,int(L*.7),.02,(.2,.5),BR,'#77736a')
def bloco(m,x0,x1,z0,z1,H,V,col=CL,sem=1,faces=(0,1,2,3),extra=None,capa=True):
    """corpo retangular; V: vãos da frente, da direita, dos fundos e da esquerda, cada lista medida da esquerda de quem olha"""
    for i,(o,a) in enumerate((((x0,z1),0),((x1,z1),PI/2),((x1,z0),PI),((x0,z0),-PI/2))):
        if i not in faces: continue
        L=(x1-x0) if i%2==0 else (z1-z0)
        with m.com(rotY(a),(o[0],0,o[1])):
            face(m,L,H,V[i],col,sem=sem+i*11); remate(m,L,H); corda(m,L,-.6,1.0,.07,ES,'pedra')
            if extra: extra(m,L,i)
    if capa: m.caixa('laje',((x0+x1)/2,H-.9,(z0+z1)/2),(x1-x0-.6,.1,z1-z0-.6),'#a39d91',faces='Y')
    for a,b,c,d,f in((x0,x1,z1-.55,z1,'z'),(x0,x1,z0,z0+.55,'Z'),(x0,x0+.55,z0,z1,'X'),(x1-.55,x1,z0,z1,'x')): bl(m,'parede',a,b,H-.95,H+.02,c,d,ES,f+'Y')      # avesso da platibanda
def fila(xs,w,a,b): return [(x,w,a,b) for x in xs]
def telhas(m,x0,x1,z0,z1,y,h,n):
    """n duas-águas paralelas à fachada, escondidas atrás da platibanda"""
    p=(z1-z0)/n
    for i in range(n):
        a=z0+i*p; b=a+p; c=(a+b)/2; l=math.hypot(p/2,h); uv=[(0,l),(x1-x0,l),(x1-x0,0),(0,0)]; m.quad('telha',(x0,y,b),(x1,y,b),(x1,y+h,c),(x0,y+h,c),TL,uv); m.quad('telha',(x1,y,a),(x0,y,a),(x0,y+h,c),(x1,y+h,c),TL,uv)
        for x,s in((x0,-1),(x1,1)): P=[(x,y,a),(x,y,b),(x,y+h,c)]; m.tris('parede',np.array([P if s<0 else P[::-1]],float),CZ)
        m.tubo('telha',[(x0-.1,y+h+.02,c),(x1+.1,y+h+.02,c)],.14,cor(TL,.85),6)
def frontao(m):
    """frontão de arco no prumo da fachada, com o óculo e as volutas dos lados"""
    y=HT-.1; q=[(-3.3,y),(3.3,y),(3.15,y+.35),(2.75,y+.75),(2.5,y+1.5),(2.4,y+2.7)]+[(2.4*math.cos(a),y+2.75+2.15*math.sin(a)) for a in np.linspace(.12,PI-.12,13)]; q+=[(-2.4,y+2.7),(-2.5,y+1.5),(-2.75,y+.75),(-3.15,y+.35)]; g=Polygon(q); o=Point(0,y+2.35).buffer(.92,5); f=g.difference(o)
    m.perfil('parede',f,(0,0,-.6),X,Y,Z,.6,BR); m.perfil('parede',f,(0,0,-.58),X,Y,(0,0,-1.),.02,CZ); m.quad(MO,(-1,y+1.35,-.5),(1,y+1.35,-.5),(1,y+3.35,-.5),(-1,y+3.35,-.5),VA); [bl(m,MO,a-.03,a+.03,y+1.45,y+3.25,-.48,-.42,FE,'xXZ') for a in(-.32,.32)]; [bl(m,MO,-.9,.9,y+b-.03,y+b+.03,-.48,-.42,FE,'yYZ') for b in(2.05,2.65)]
    anel(m,MO,o,.2,-.01,.1,BR); c=Point(0,y+2.75).buffer(1.62,8).intersection(ret(-3,y+2.9,3,y+6)); anel(m,MO,c,.16,-.01,.12,CZ,corta=y+2.95); anel(m,MO,Polygon([(a*.9,y+2.75+(b-y-2.75)*.95) for a,b in q[6:19]]+[(-2.1,y+2.8),(2.1,y+2.8)]),.3,-.01,.16,BR,corta=y+2.85)
    for a in np.linspace(.35,PI-.35,9): m.quad(MO,*[(r*math.cos(t),y+2.75+r*math.sin(t),.012) for r,t in((1.05,a-.05),(1.05,a+.05),(1.5,a+.05),(1.5,a-.05))][::-1],ES)
    bl(m,'pedra',-.28,.28,y+4.75,y+5.25,-.5,.12,CZ,'xXYZz')
def torre(m):
    """o corpo do meio: três andares no prumo da rua e o andar alto recuado, mais escuro"""
    L=T1-T0; B=[L/2-5.05,L/2,L/2+5.05]; F=fila((B[0],B[2]),2.1,.8,4.4)+[(B[1],2.5,0.,4.55)]+fila(B,2.1,6.55,10.2)+fila(B,2.1,12.8,15.35); R=fila(B,2.1,.8,4.4)+fila(B,2.1,6.55,10.2)+fila(B,2.1,12.8,15.35)
    def extra(m,L,i):
        corda(m,L,11.5,.14,.1,CZ); corda(m,L,12.45,.12,.1,CZ); corda(m,L,5.35,.12,.08,CZ)
        if i in(0,2): [bl(m,MO,x-1.2,x+1.2,11.75,12.35,0,.05,BR,'xXYyZ') for x in B]; [bl(m,MO,x,x+.75,.4,HT-.85,0,.1,CL,'xXZ') for x in(0.,L-.75)]
    bloco(m,T0,T1,FU-.3,.5,HT,(F,fila([14.+4.9*i for i in range(-2,3)],2.1,12.8,15.35),R,[]),sem=3,extra=extra)
    with m.com(t=(XT,0,.5)): frontao(m)
    a,b,z0,z1=T0,T1,-19.5,-7.6; y=HT-.95; l=z1-z0
    for i,(o,r) in enumerate((((a,z1),0),((b,z1),PI/2),((b,z0),PI),((a,z0),-PI/2))):
        w=(b-a) if i%2==0 else l
        with m.com(rotY(r),(o[0],0,o[1])):
            V=fila((w/2-4.9,w/2+4.9),1.6,20.1,21.8) if i%2==0 else fila((w/2-2.9,w/2+2.9),1.5,20.1,21.8); face(m,w,HA,V,CZ,.4,61+i,y); corda(m,w,22.5,.16,.14,ES); corda(m,w,HA-.5,.3,.3,ES); corda(m,w,HA-.1,.22,.16,'#77726a'); corda(m,w,19.2,.14,.1,PE); chuva(m,w,HA-.5,71+i,int(w*2.2),.016,(.5,2.6),CZ,'#5d5951',V)
            [bl(m,MO,x,x+.6,19.34,22.5,0,.12,CZ,'xXZ') for x in(0,w-.6)+((w/2-3.2,w/2+2.6) if i%2==0 else ())]; [bl(m,MO,w/2+(k-.5)*w/7-.5,w/2+(k-.5)*w/7+.5,22.85,23.75,0,.06,PE,'xXYyZ') for k in range(-3,5) if abs((k-.5)*w/7)<w/2-.6]
    m.caixa('laje',((a+b)/2,HA-.35,(z0+z1)/2),(b-a-.3,.1,l-.3),'#8f897e',faces='Y'); [bl(m,'parede',*q,ES,f+'Y') for q,f in(((a,b,HA-.4,HA+.1,z1-.35,z1),'z'),((a,b,HA-.4,HA+.1,z0,z0+.35),'Z'),((a,a+.35,HA-.4,HA+.1,z0,z1),'X'),((b-.35,b,HA-.4,HA+.1,z0,z1),'x'))]
def alas(m):
    L=T0+90.4; B=[2.05+4.65*i for i in range(10)]; A=[(.7,3.2),(5.75,8.25),(10.65,13.15)]; V=[(L-x,w,a,b) for a,b in A for x,w,a,b in fila(B,1.9,a,b)]; D=-FU; C=[D/2+(i-2)*4.9 for i in range(5)]
    def e3(m,L,i): corda(m,L,10.2,.16,.1,CZ); corda(m,L,5.2,.12,.07,CZ)
    bloco(m,-90.4,T0,FU,0.,HE,(V,[],[(L-x,w,a,b) for x,w,a,b in V],[v for a,b in A[1:] for v in fila(C,1.9,a if a>6 else 7.,b if a>6 else 8.9)]),sem=5,faces=(0,2,3),extra=e3,capa=False); telhas(m,-90.1,T0,FU+.4,-.4,HE-1.1,1.55,2)
    L=-T1; B=[2.5+5.1*i for i in range(5)]; V=[v for a,b in A[:2] for v in fila(B,1.9,a,b)]; W=[v for a,b in A[:2] for v in fila([L-x for x in B],1.9,a,b)]
    bloco(m,T1,0.,FU,0.,HD,(V,[v for a,b in A[:2] for v in fila(C,1.9,a,b)],W,[]),sem=9,faces=(0,1,2),extra=lambda m,L,i:corda(m,L,5.2,.12,.07,CZ),capa=False); telhas(m,T1,-.3,FU+.4,-.4,HD-1.1,1.5,2)
    L=16.7; B=[L/2-5.,L/2,L/2+5.]; bloco(m,-107.1,-90.4,FU,0.,HX,(fila(B,1.9,.7,3.6),[],fila(B,1.9,.7,3.6),fila(C,1.9,.7,3.6)),sem=13,faces=(0,2,3),capa=False); telhas(m,-106.8,-90.4,FU+.4,-.4,HX-1.1,1.5,2)
def chamine(m):
    """pé quadrado com almofadas, no rumo do mapa, e o fuste redondo que afina até a coroa"""
    with m.com(rotY(-math.radians(180-OLHA)),(CH[0],0,CH[1])):
        for i in range(4):
            with m.com(rotY(i*PI/2),(0,0,0)), m.com(t=(-2.4,0,2.4)):
                bl(m,'parede',0,4.8,-.6,8.3,-.4,0,CL,'Z'); bl(m,'pedra',-.18,4.98,-.6,.9,0,.18,ES,'xXYZ'); bl(m,MO,-.16,4.96,7.55,7.75,0,.16,CZ,'xXYyZ'); bl(m,MO,-.34,5.14,8.3,8.62,-.5,.34,BR,'xXYyZ'); bl(m,MO,-.2,5.,8.1,8.3,0,.2,CZ,'xXyZ'); anel(m,MO,ret(.9,1.7,3.9,6.9),.18,-.01,.07,BR); chuva(m,4.8,7.5,91+i,7); chuva(m,4.8,8.28,95+i,5,.16,(.2,.6),CZ)
        m.caixa(MO,(0,8.66,0),(5.3,.1,5.3),ES,faces='Y')
    n=26; ny=46; r=np.random.default_rng(8); H=np.linspace(8.66,HC-2.9,ny); R=np.interp(H,[8.66,9.3,24.,HC-2.9],[2.42,2.3,2.02,1.5]); A=-np.linspace(0,2*PI,n+1)+PI/2; c0,c1=np.array(cor(CL)[:3]),np.array(cor('#77736b')[:3]); K=r.random((ny,n)); K=(K+np.roll(K,1,1)+np.roll(K,1,0)+np.roll(K,-1,0)+np.roll(K,2,0))/5; K=np.clip((K-.47)*5.,0,1)*.8; K=np.maximum(K,(np.clip((H-(HC-10.))/7.,0,1)[:,None]*.75)*(.6+.4*r.random((ny,n)))); K=np.c_[K,K[:,:1]]; C=c0*(1-K)[:,:,None]+c1*K[:,:,None]
    P=np.stack([CH[0]+R[:,None]*np.cos(A),np.repeat(H[:,None],n+1,1),CH[1]+R[:,None]*np.sin(A)],-1); U=np.stack([np.repeat(np.linspace(0,14.,n+1)[None],ny,0),np.repeat(-H[:,None],n+1,1)],-1); m.grade('parede',P,C,U)
    c=(CH[0],0,CH[1]); y=HC-2.9; m.torno(MO,[(1.48,y-.1),(1.68,y),(1.68,y+.22),(1.5,y+.3)],c,CZ,n); m.torno(MO,[(1.5,y+.3),(1.52,y+1.1),(1.62,y+1.2),(1.95,y+1.65),(1.95,y+1.8)],c,ES,n); m.torno(MO,[(1.95,y+1.8),(2.05,y+1.86),(2.05,y+2.3),(1.9,y+2.4),(1.82,y+2.9),(1.45,y+2.9)],c,CZ,n); m.torno(MO,[(1.45,y+2.9),(1.4,y+1.8),(0,y+1.8)],c,VA,n)
    for i in range(20):
        a=i*PI/10
        with m.com(rotY(a),c): bl(m,MO,-.13,.13,y+1.12,y+1.62,1.5,1.93,BR,'xXyZ')
    for a in np.linspace(0,2*PI,4,False)+.5: m.tubo('ferro',[(CH[0]+1.7*math.cos(a),y+2.85,CH[1]+1.7*math.sin(a)),(CH[0]+1.7*math.cos(a),y+4.1,CH[1]+1.7*math.sin(a))],.04,'#4c4843',4)
def ergue(m):
    with m.com(t=O): alas(m); torre(m); chamine(m)
