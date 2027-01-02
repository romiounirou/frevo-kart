"""Largo da Ribeira, em Olinda: o Mercado da Ribeira e a ruína do Senado da Câmara, para a pista Ladeira da Sé (tools/ladeira_se.py).
Mesmo referencial de marcos_olinda.py: origem no chão, no meio da frente; x para a direita de quem olha, y para cima, z para fora.
Mercado: frente de 25,2 m e fundo de 16,4 m pelo contorno do mapa; a disposição (duas galerias em volta do pátio, muretas na rua, salão no fundo), as colunas, os arcos e as cores vêm de fotos de imprensa.
Com a câmera a 1,55 m do chão, a foto da ponta sul dá 4,0 m de parede, 5,4 m de largura para cada galeria e arco de 1,62 m. Estimados: a profundidade do salão e o lado de fora das galerias.
Senado: só há foto da placa de mármore em forma de estrela na parede caiada; a altura, a largura e o recorte da ruína são estimativa."""
import math, random, numpy as np, shapely, shapely.affinity
from shapely.geometry import Polygon, box, Point
from malha import *
from marcos import telhado
from marcos_olinda import X, Y, Z, MO, TL, vao, ret, nasce, pano, lado
from casario import anel, barras, folha, rasas
BRA='#f4f1e8'; VIN='#6e2a24'; TIJ='#a4543f'; PISO='#9a4436'
FREVO=('#e2332a','#f5c52a','#2456b8','#2f9b4a')
def sombrinha(m,p,r,rg,incl=(.0,.0),aberta=True):
    """sombrinha de frevo pendurada: oito gomos de quatro cores"""
    with m.com(rotX(incl[0])@rotZ(incl[1]),p):
        q=[(r*math.cos(a),0,r*math.sin(a)) for a in np.linspace(0,2*math.pi,9)]; k=rg.randrange(4)
        for i in range(8): m.tris('tecido',[[(0,r*.42,0),q[i+1],q[i]],[(0,r*.40,0),q[i],q[i+1]]],FREVO[(i+k)%4])
        m.tubo('madeira',[(0,r*.46,0),(0,-r*.75,0)],.012,'#d8b27a',5)
def quadro(m,x,y,z,w,h,c,s=1):
    """quadro de casario pintado, encostado na parede de lado (olhando para o pátio)"""
    m.caixa('plastico',(x,y,z),(.03,h,w),c[0],faces='xXyYzZ'); m.caixa('plastico',(x+s*.018,y,z),(.006,h*.72,w*.68),c[1],faces='xX')
def coluna(m,x,z,y0,y1,yp):
    """coluna redonda caiada sobre dado quadrado; y0 pé do dado, yp alto do dado, y1 alto do ábaco"""
    m.caixa('parede',(x,(y0+yp)/2,z),(.74,yp-y0,.74),BRA,faces='xXYzZ'); h=y1-yp
    m.torno(MO,[(.27,0),(.29,.05),(.27,.11),(.215,.15),(.205,h*.4),(.175,h-.44),(.205,h-.42),(.205,h-.38),(.178,h-.36),(.18,h-.24),(.24,h-.16),(.26,h-.12)],(x,yp,z),BRA,14); m.caixa(MO,(x,y1-.06,z),(.56,.12,.56),BRA,faces='xXyYzZ')
def ribeira(m):
    rg=random.Random(1693); L=25.2; h=L/2; wa=5.4; xi=h-wa; D=16.4; H=4.03; PT=.08; PG=.50; xc=xi+.40; xp=xi+2.95      # xi: beira do pátio; xc: eixo das colunas; xp: parede das lojas
    # pátio de paralelepípedo, com a entrada no meio
    m.quad('paralelo',(-xi,PT,.0),(xi,PT,.0),(xi,PT,-D),(-xi,PT,-D),'#ffffff',[(-xi,0),(xi,0),(xi,D),(-xi,D)]); m.caixa('pedra',(.60,PT-.55,.10),(4.3,1.1,.24),'#8b857a',faces='xXYZ')
    ZC=[-1.05-2.22*k for k in range(1,7)]
    for s in(-1,1):
        x0,x1=sorted((s*xi,s*h)); cx=s*(xi+1.44)
        # frente: arco de volta inteira com grade, friso liso em volta e imposta onde ele nasce
        V=[vao(cx,1.62,1.11,3.68,'c','n',em=.21,fr=BRA)]; pano(m,ret(x0,-1.6,x1,H),V,BRA,E=.42,arq=False); c=V[0]['c']; yn=nasce(V[0])
        for i in(-1,1): m.caixa(MO,(cx+i*.93,yn,.045),(.34,.13,.16),BRA,faces='xXYyZ'); m.caixa(MO,(cx+i*.81-i*.02,yn,-.2),(.05,.11,.40),BRA,faces='xXYyZ')
        barras(m,cx-.81,cx+.81,1.13,2.45,-.22,VIN,.135,.020,(.06,.5,.94)); [m.torno('ferro',[(.016,0),(.024,.03),(0,.11)],(cx-.81+.135*i,2.44,-.22),VIN,5) for i in range(1,12)]
        m.caixa('parede',((x0+x1)/2,.05,.03),(wa,1.5,.06),cor(BRA,.93),faces='xXYZ')
        # quina voltada para o pátio e o apoio do fundo
        xa,xb=sorted((s*xi,s*(xi+.62)))
        m.caixa('parede',((xa+xb)/2,(H-1.6)/2,-.73),(xb-xa,H+1.6,.66),BRA,faces='xXzZ'); m.caixa('parede',((xa+xb)/2,(H-.4)/2,-D+.38),(xb-xa,H+.4,.76),BRA,faces='xXzZ')
        for z in ZC: coluna(m,s*xc,z,-.2,3.42,1.40)
        # viga e frechal pintados de vinho, tesouras curtas da coluna até a parede, caibros aparentes
        m.caixa('madeira',(s*xc,3.53,-D/2-.2),(.20,.22,D-1.6),VIN,faces='xXyYzZ')
        for z in ZC: m.tubo('madeira',[(s*xc,3.58,z),(s*xp,3.86,z)],.075,VIN,4,False)
        for i in range(27): z=-.9-.57*i; m.tubo('madeira',[(s*(xi-.42),3.47,z),(s*xp,4.62,z)],.035,'#5a2620',4,False)
        # piso de ladrilho vermelho, um palmo e meio acima do pátio, com degrau
        xa,xb=sorted((s*(xi+.05),s*(xp+.05))); m.chapa('calcada',box(xa,-D+.5,xb,-.4),PG,PISO); m.quad('pedra',*[(s*(xi+.05),y,z) for y,z in ((-.2,-.5),(-.2,-D+.5),(PG,-D+.5),(PG,-.5))][::-s],PISO); m.caixa('calcada',(s*(xi-.22),(PG-.2)/2-.1,-D/2-.4),(.56,PG-.12,D-3.),cor(PISO,.92),faces='xXYzZ')
        # parede das lojas: portas de batente vinho com bandeira escura em meia-lua
        with m.com(rotY(-s*math.pi/2),(s*xp,0,-D/2)):      # aqui dentro x corre ao longo da galeria e z olha para o pátio
            k=[-5.95+1.7*i for i in range(8)]; PV=[vao(x,1.02,PG+.02,PG+2.15,'r','n',porta=True,fr=VIN,em=.13,mm='madeira') for x in k]+[vao(x,1.0,PG+2.42,PG+2.86,'a','n',fr='#3d2420',em=.05,mm='madeira') for x in k]
            pano(m,Polygon([(-D/2+.3,-.2),(D/2-.3,-.2),(D/2-.3,4.15),(D/2-1.7,4.72),(-D/2+1.7,4.72),(-D/2+.3,4.15)]),PV,BRA,E=.22,peit=False); m.quad('parede',(-D/2+.4,PG,-1.1),(D/2-.4,PG,-1.1),(D/2-.4,PG+3,-1.1),(-D/2+.4,PG+3,-1.1),'#2a211c')      # o escuro de dentro das lojas
            for i,x in enumerate(k):      # portas abertas, mostruário e quadros nas paredes
                for j in(-1,1):
                    if rg.random()<.7: m.caixa('madeira',(x+j*.62,PG+1.05,.24),(.05,2.05,.48),cor(VIN,rg.uniform(.8,1.1)),faces='xXzZ')
                for j in range(3): m.caixa('plastico',(x+.85+rg.uniform(-.12,.12),PG+1.0+j*.62,.02),(rg.uniform(.28,.46),rg.uniform(.34,.52),.04),rg.choice(['#2f7fb8','#e0a02c','#c8443a','#3f9a5c','#1f3550','#e7dcc2']),faces='xXyYZ')
                m.caixa('plastico',(x,PG+1.3,-.30),(.9,1.6,.04),rg.choice(['#7a5a3c','#8c3a34','#3a5f7c','#c9a86a']),faces='Z')
            for i,x in enumerate(k):      # tabuleiros com renda, bichos de barro e brinquedos
                if i%2==0:
                    x+=rg.uniform(-.3,.3); m.caixa('madeira',(x+.8,PG+.42,.95),(1.1,.84,.5),rg.choice(['#8fd0bf','#c9925a','#7a4a34','#f0ece0']),faces='xXYzZ')
                    for j in range(7): m.caixa('plastico',(x+.36+j*.15,PG+.94,.86+.18*(j%2)),(.10,rg.uniform(.12,.3),.10),rg.choice(['#e2332a','#f5c52a','#2456b8','#2f9b4a','#f2e6d0','#d86a9a','#1c1a18']),faces='xXYzZ')
        for i in range(3): sombrinha(m,(s*(xi+rg.uniform(.9,1.9)),rg.uniform(2.75,3.05),-2.2-4.6*i-rg.uniform(0,1.4)),.46,rg,(rg.uniform(-.5,.5),rg.uniform(-.5,.5)))
        # rede pendurada entre a quina e a primeira coluna
        cr=('#d9b98a','#8fb7a5')[s>0]; P=[(s*(xc+.55),3.0-1.15*math.sin(math.pi*t),-1.15-2.0*t) for t in np.linspace(0,1,9)]
        for a,b in zip(P,P[1:]): q=[(a[0]-.32,a[1]+.10,a[2]),(b[0]-.32,b[1]+.10,b[2]),(b[0]+.32,b[1]+.10,b[2]),(a[0]+.32,a[1]+.10,a[2])]; m.quad('tecido',*q,cr); m.quad('tecido',*q[::-1],cr)
        # lado de fora e fundo (sem foto: parede lisa)
        with lado(m,s,s*h,D): m.perfil('parede',ret(-D/2,-1.6,D/2,H),(0,0,-.3),X,Y,Z,.3,BRA); rasas(m,-D/2,D/2,((1.75,2.95),),VIN,BRA,3.1,.95)      # janelas estimadas
        m.quad('parede',(x1,-1.6,-D),(x0,-1.6,-D),(x0,H,-D),(x1,H,-D),BRA)
        with m.com(rotY(math.pi),(0,0,-D)): rasas(m,-x1,-x0,((1.75,2.95),),VIN,BRA,2.6,.95,1.2)
        telhado(m,box(x0,-D,x1,0),3.98,TL,.52,.46)
        a,b=sorted((s*(xi-.52),s*(h+.52))); m.caixa('madeira',((a+b)/2,3.88,.50),(b-a,.15,.05),VIN,faces='xXyYZ'); m.caixa('madeira',(s*(xi-.50),3.88,-D/2),(.05,.15,D+1.),VIN,faces='xXyYzZ')
    # muretas de rua com capa de tijolo
    for a,b in((-xi,-1.55),(2.75,xi)):
        m.caixa('parede',((a+b)/2,-.28,-.19),(b-a,2.62,.42),cor(BRA,.96),faces='xXzZ'); m.caixa('pedra',((a+b)/2,1.07,-.19),(b-a+.06,.09,.50),TIJ,faces='xXYyzZ')
    # salão do fundo: parede caiada, duas portas de arco abatido, beira-seveira e telhado de quatro águas
    B=6.6
    with m.com(np.eye(3),(0,0,-D)):
        V=[vao(x,1.42,PT+.32,PT+3.02,'a','m',porta=True,fr='#e8c9b4',em=.16,fo='#8c2f28') for x in(-2.25,2.25)]; pano(m,ret(-xi,-.6,xi,4.25),V,BRA,E=.4); m.caixa('pedra',(0,PT+.10,.5),(2*xi-.4,.42,1.),'#9a9080',faces='YZ')
        for i in range(int(2*xi/.24)): m.tubo('telha',[(-xi+.12+.24*i,4.30,-.05),(-xi+.12+.24*i,4.27,.20)],.085,cor(TL,.86+.1*(i%3)),5,False)
        for s in(-1,1): m.quad('parede',*[(s*xi,y,z) for y,z in ((-.6,0),(-.6,-B),(4.25,-B),(4.25,0))][::-s],BRA)
        with m.com(rotY(math.pi),(0,0,-B)): rasas(m,-xi,xi,((1.75,2.95),),VIN,'#e8c9b4',2.9,.95)
        for s in(-1,1):
            with lado(m,s,s*xi,B): rasas(m,-B/2,B/2,((1.75,2.95),),VIN,'#e8c9b4',2.6,.95)
        m.quad('parede',(xi,-.6,-B),(-xi,-.6,-B),(-xi,4.25,-B),(xi,4.25,-B),BRA); telhado(m,box(-xi,-B,xi,0),4.36,TL,.22,.62)
def senado(m):
    """parede grossa que sobrou do Senado da Câmara, com a estrela de mármore; altura, largura e recorte são estimativa"""
    rg=random.Random(1710); L=8.4; E=.72; topo=[(-4.2,2.55),(-3.75,3.2),(-3.1,3.35),(-2.55,3.95),(-1.7,4.15),(-.9,4.05),(-.2,4.45),(.7,4.5),(1.35,4.2),(2.1,4.25),(2.6,3.6),(3.25,3.4),(3.7,2.7),(4.2,2.3)]
    W=Polygon([(-4.2,-1.2),(4.2,-1.2)]+topo[::-1]); m.perfil('reboco',W,(0,0,-E),X,Y,Z,E,'#efece3'); m.perfil('reboco',shapely.affinity.scale(W,-1,1,origin=(0,0)),(0,0,-E),(-1,0,0),Y,(0,0,-1),.001,'#e2ddd0')
    for (xa,ya),(xb,yb) in zip(topo,topo[1:]): m.quad('pedra',(xa,ya+.01,.02),(xb,yb+.01,.02),(xb,yb+.05,-E-.02),(xa,ya+.05,-E-.02),'#b08a68')      # miolo de pedra e barro à mostra no alto
    for _ in range(9):      # reboco caído
        x,y=rg.uniform(-3.6,3.6),rg.uniform(1.9,3.6); q=Point(0,0).buffer(1,5); q=Polygon([(px*rg.uniform(.10,.34),py*rg.uniform(.08,.22)) for px,py in list(q.exterior.coords)[:-1]]).buffer(0); q=shapely.affinity.translate(q,x,y).intersection(W.buffer(-.08))
        if q.geom_type=='Polygon' and q.area>.01 and Point(0,2.35).distance(q)>1.0: m.perfil('pedra',q,(0,0,-.005),X,Y,Z,.012,rg.choice(['#a98464','#b9977a','#c9b49c']))
    e=Polygon([((.95 if i%2==0 else .38)*math.sin(i*math.pi/5),(.95 if i%2==0 else .38)*math.cos(i*math.pi/5)) for i in range(10)])
    m.perfil(MO,shapely.affinity.translate(e,0,2.35),(0,0,-.01),X,Y,Z,.05,'#cfd0cf'); [m.caixa('metal',(0,2.62-.10*i,.045),(w,.028,.006),'#9a9c9b',faces='Z') for i,w in enumerate((.26,.42,.34,.62,.60,.50,.40))]      # as linhas gravadas, sem o texto
    m.caixa('pedra',(0,.10,.55),(L+.6,.2,1.2),'#b3a994',faces='xXYZ'); [m.tubo('ferro',[(x,.2,1.05),(x,.95,1.05)],.03,'#23272b',6,True) for x in np.linspace(-4.2,4.2,7)]; m.tubo('ferro',[(-4.2,.86,1.05),(4.2,.86,1.05)],.02,'#23272b',5); m.tubo('ferro',[(-4.2,.55,1.05),(4.2,.55,1.05)],.014,'#23272b',5)
