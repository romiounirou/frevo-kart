"""Palácio da Justiça, na Praça da República: contorno do mapa, alturas e ritmo dos vãos tirados de fotos de rua da frente, do lado da avenida e de longe.
Referencial: origem no chão, no meio do pórtico, na linha de onde saem os dois torreões; x para a direita de quem olha a frente, y para cima, z para a praça.
Das fotos: embasamento de pedra e amarelo até 4,4 m, ordem gigante branca até 16,2, cornija a 19,2, frontões a uns 22,5, grupos de estátuas a 26 e a cúpula branca de quatro águas a 40 m; quatro colunas aos pares, cinco tramos em cada ala, três em cada pavilhão da ponta; coberta metálica clara por trás da platibanda.
Estimados: a fachada dos fundos, que nenhuma foto mostra, a planta exata do tambor da cúpula e o desenho das estátuas."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, box, Point
from malha import *
from casario import X, Y, Z, MO, anel, folha, barras, contorno as contorno_
from marcos_olinda import vao, ret, pano, lado, letras
from igrejas_olinda import bl, rel
NOME='Palácio da Justiça'; TEXTO='Colunas e cúpula branca de frente para a Praça da República.'
LUGAR=(-8.06164,-34.87765); OLHA=13.3; FR=np.array([4.45,-16.2])      # meio do pórtico no mapa, a partir de LUGAR
AM='#d9b56a'; AE='#c49d50'; BR='#d6d3c9'; BS='#c4c0b4'; PD='#a2968a'; CR='#d8d2bf'; ZN='#a3adb4'; PI=math.pi
PL,SO,CB,CT,CO=1.5,4.4,14.9,16.2,19.2      # topo da pedra, do embasamento, do fuste, do capitel e da cornija
XP,XA,XT,XR=44.3,29.6,15.6,7.; ZA,ZP,ZT,ZV,ZF=-3.9,-2.9,1.4,.1,-32.      # meias larguras: pavilhão, ala, torreão, pórtico; e as linhas de fachada
PE=[(-XP,ZP),(-XA,ZP),(-XA,ZA),(-XT,ZA),(-XT,ZT),(-XR,ZT),(-XR,ZA),(XR,ZA),(XR,ZT),(XT,ZT),(XT,ZA),(XA,ZA),(XA,ZP),(XP,ZP),(XP,ZF),(-XP,ZF)]
ALTO=[q for q in PE if abs(q[0])!=XR]; ALTO=ALTO[:5]+[(-XR,ZT),(-XR,ZV),(XR,ZV),(XR,ZT)]+ALTO[5:]
def miras(P):
    P=np.array(P,float); u=np.roll(P,-1,0)-P; u/=np.hypot(*u.T)[:,None]; n=np.c_[-u[:,1],u[:,0]]; a=np.roll(n,1,0); return P,(a+n)/(1+(a*n).sum(1))[:,None]
def volta(m,mat,P,perf,col):
    """moldura que dá a volta no prédio inteiro, com os cantos em meia-esquadria; perf=[(saliência, altura)...] de baixo para cima"""
    P,M=miras(P); f=lambda i,a,y:(P[i][0]+M[i][0]*a,y,P[i][1]+M[i][1]*a); n=len(P)
    for (a,y),(b,w) in zip(perf,perf[1:]):
        for i in range(n): j=(i+1)%n; m.quad(mat,f(i,a,y),f(j,a,y),f(j,b,w),f(i,b,w),col)
def fila(m,mat,P,passo,t,y0,y1,z0,z1,col,faces='xXyZ'):
    """peças iguais em fila por toda a volta: dentículos e modilhões"""
    P=np.array(P,float)
    for a,b in zip(P,np.roll(P,-1,0)):
        l=np.hypot(*(b-a)); u=(b-a)/l; k=int((l-.1)/passo); e=math.atan2(-u[1],u[0])
        with m.com(rotY(e),(a[0],0,a[1])): [bl(m,mat,l/2+(i-(k-1)/2)*passo-t/2,l/2+(i-(k-1)/2)*passo+t/2,y0,y1,z0,z1,col,faces) for i in range(k)]
def folha_acanto(m,p,u,n,w,h,b,col):
    p,u,n=(np.array(q,float) for q in(p,u,n)); m.grade(MO,np.array([[p+u*w*k*s/2+n*(o*b+(.04 if s==0 else 0))+np.array([0,h*y,0]) for s in(-1,0,1)] for k,o,y in((.7,.05,0),(1.,.12,.5),(.9,.45,.88),(.4,1.,.95))]),col)
def balaustres(m,x0,x1,y,h,z,col,passo=.3):
    n=max(1,int((x1-x0)/passo)); [m.torno(MO,[(.07,0),(.09,h*.36),(.035,h*.76),(.07,h)],(x0+(i+.5)*(x1-x0)/n,y,z),col,4) for i in range(n)]
def capitel(m,x,w,z,e=.34,y=CB,h=CT-CB,rico=True):
    """capitel coríntio de pilastra: duas ordens de folhas, rolos nos cantos e ábaco"""
    if not rico: bl(m,MO,x-w/2-.05,x+w/2+.05,y-.1,y,z,z+e+.06,BR,'xXYyZ'); bl(m,MO,x-w/2-.06,x+w/2+.06,y+h*.3,y+h*.6,z,z+e+.1,BS,'xXYyZ'); bl(m,MO,x-w*.46,x+w*.46,y,y+h-.18,z,z+e,BS,'xXZ'); bl(m,MO,x-w/2-.16,x+w/2+.16,y+h-.24,y+h,z,z+e+.2,BR,'xXyZ'); return
    bl(m,MO,x-w/2-.05,x+w/2+.05,y-.1,y,z,z+e+.06,BR,'xXYyZ'); bl(m,MO,x-w*.44,x+w*.44,y,y+h-.18,z,z+e*.9,BS,'xXZ')
    for i in(-1,0,1): folha_acanto(m,(x+i*w*.33,y,z+e*.9),X,Z,w*.34,h*.42,.20,BR)
    for i in(-.5,.5): folha_acanto(m,(x+i*w*.42,y+h*.22,z+e*.9),X,Z,w*.34,h*.48,.24,BR)
    for s in(-1,1): m.torno(MO,[(.15,0),(.18,.13),(.12,.24)],(x+s*w*.5,y+h*.64,z+e+.10),BR,7)
    bl(m,MO,x-w/2-.16,x+w/2+.16,y+h-.18,y+h,z,z+e+.2,BR,'xXyZ')
def pilastra(m,x,w=1.3,z=0.,e=.34,y0=SO,rico=True):
    bl(m,MO,x-w/2-.16,x+w/2+.16,y0,y0+.42,z,z+e+.18,BR,'xXYZ'); bl(m,MO,x-w/2-.09,x+w/2+.09,y0+.42,y0+.62,z,z+e+.11,BR,'xXYZ'); bl(m,MO,x-w/2,x+w/2,y0+.62,CB,z,z+e,BR,'xXZ'); capitel(m,x,w,z,e,rico=rico)
def pilar(m,a,b,z=0.,e=.3): bl(m,MO,a-.1,b+.1,SO,SO+.5,z,z+e+.14,BR,'xXYZ'); [bl(m,MO,a,b,SO+.5+1.13*k,SO+.5+1.13*(k+1),z,z+e,cor(BR,(1.,.965,1.015,.98)[(k+int(a*3))%4]),'xXZ') for k in range(10)]
def trofeu(m,x,z=.3):
    """enfeite pendurado, com a mísula amarela embaixo"""
    bl(m,MO,x-.5,x+.5,13.0,13.18,z,z+.3,AE,'xXYyZ'); bl(m,MO,x-.34,x+.34,12.78,13.,z,z+.2,AE,'xXyZ'); [m.esfera(MO,(x+a,y,z+.1),(r,q,.17),BR,5,4) for a,y,r,q in((0,13.6,.34,.42),(0,14.3,.26,.4),(-.36,13.95,.12,.5),(.36,13.95,.12,.5),(0,15.,.12,.5))]
def enfeites(m,x,rico=True):
    """o que há em volta das janelas de um tramo: impostas, chave, almofada com guirlandas, peitoris e o painel do alto"""
    if rico:
        for s in(-1,1): bl(m,MO,x+s*.86-.16,x+s*.86+.16,7.72,7.94,0,.17,BR,'xXYyZ')
        bl(m,MO,x-.16,x+.16,8.42,9.2,0,.24,BR,'xXYyZ')
    bl(m,MO,x-.5,x+.5,9.5,11.15,0,.05,BR,'xXYZ'); bl(m,MO,x-.86,x+.86,11.62,11.84,0,.3,AM,'xXYyZ'); bl(m,MO,x-.8,x+.8,11.46,11.62,0,.18,AE,'xXyZ'); bl(m,MO,x-.68,x+.68,14.78,15.95,0,.06,AE,'xXYyZ'); bl(m,MO,x-.52,x+.52,14.93,15.8,.06,.09,AM,'xXYyZ')
    if not rico: return
    bl(m,MO,x-.66,x+.66,5.36,5.56,0,.2,BR,'xXYyZ')
    if rico!='meio': balaustres(m,x-.6,x+.6,SO+.1,.86,.085,BR,.42); bl(m,MO,x-.22,x+.22,15.15,15.6,.09,.17,BR,'xXYyZ')
    for s in(-1,1): m.torno(MO,[(.03,9.8),(.14,10.1),(.05,10.4),(.16,10.75),(.05,11.02),(.12,11.25)],(x+s*.66,0,.05),BR,4)
def parede(m,L,vx,pil=(),pilares=(),trof=(),rico=True):
    """pano de dois andares: fundo amarelo nos tramos, pilastras e pilares brancos por cima"""
    if not rico:      # fundos: as mesmas janelas, mais simples
        bl(m,'reboco',-L/2,L/2,SO-.3,CT+.2,-.3,0,AM,'Z')
        for x in vx:
            for a,b in((5.6,8.4),(11.9,14.3)): folha(m,ret(x-.62,a,x+.62,b),.03,CR,0.,2,3); [bl(m,MO,x+s*.72-.1,x+s*.72+.1,a,b+.2,0,.12,AE,'xXZ') for s in(-1,1)]; bl(m,MO,x-.62,x+.62,b,b+.2,0,.12,AE,'yZ'); bl(m,MO,x-.03,x+.03,a,b,.02,.07,CR,'xXZ')
            bl(m,MO,x-.95,x+.95,5.42,5.6,0,.24,BR,'xXYyZ'); enfeites(m,x,False)
        [pilastra(m,x,rico=False) for x in pil]; [pilar(m,a,b) for a,b in pilares]; return
    V=[vao(x,1.24,5.6,8.4,'c','g',fr=AM) for x in vx]+[vao(x,1.2,11.9,14.3,'r','g',fr=AM) for x in vx]; pano(m,ret(-L/2,SO-.3,L/2,CT+.2),V,AM,E=.34,mat='reboco',fr=AM,fo=CR,arq=True,em=0,peit=False)
    for x in vx: anel(m,MO,vao_(x,1.24,5.6,8.4,'c'),.2,-.01,.1,AE,corta=7.6); anel(m,MO,ret(x-.6,11.9,x+.6,14.3),.2,-.01,.1,AE)
    [enfeites(m,x,rico) for x in vx]; [pilastra(m,x) for x in pil]; [pilar(m,a,b) for a,b in pilares]; [trofeu(m,x) for x in trof]
def vao_(x,w,a,b,t): return Polygon([(x+u,y) for u,y in contorno_(t,w,a,b,4)])
def soco(m,L,jan,z=0.):
    """janelinhas do embasamento, com grade e moldura"""
    for x in jan: bl(m,MO,x-.68,x+.68,2.22,3.32,z+.2,z+.27,AE,'xXYyZ'); bl(m,'vidro_escuro',x-.5,x+.5,2.36,3.18,z+.2,z+.28,'#2a2724','Z'); barras(m,x-.5,x+.5,2.36,3.18,z+.29,'#26282a',.25,.035,(.5,))
def tri(m,a,h,y,z,e,col,mat='parede'): m.perfil(mat,Polygon([(-a,y),(a,y),(0,y+h)]),(0,0,z-e),X,Y,Z,e,col)
def frontao(m,a,h,y=CO,fundo=5.):
    """frontão da largura 2a, com o tímpano amarelo, a cornija inclinada de dentículos e as duas águas atrás"""
    tri(m,a-.5,h*(a-.5)/a,y-.1,.25,.5,BR,MO); tri(m,(a-.5)*.62,h*.62*(a-.5)/a,y+.42,.28,.05,AM,MO); d=math.hypot(a+.95,h+.1); q=math.atan2(h+.1,a+.95)
    for s in(-1,1):
        with m.com(np.array([[1,0,0],[0,1,0],[0,0,1.]])@rotZ(s*-q),(s*(a+.95)/2,y+(h+.1)/2,0)):
            bl(m,MO,-d/2,d/2,-.05,.22,-.3,.5,BR,'xXyZ'); bl(m,MO,-d/2,d/2,.22,.5,-.3,1.0,BR,'xXyZ'); bl(m,MO,-d/2,d/2,.5,.66,-fundo,1.12,BS,'xXYyZz'); k=int(d/.9); [bl(m,MO,-d/2+(i+.5)*d/k-.14,-d/2+(i+.5)*d/k+.14,.0,.24,.4,.92,BR,'xXyZ') for i in range(k)]
    m.quad(MO,(a,y-.1,-fundo),(-a,y-.1,-fundo),(0,y+h,-fundo),(0,y+h,-fundo),BS)
def coluna(m,x,z):
    bl(m,MO,x-.88,x+.88,4.95,5.2,z-.88,z+.88,BR,'xXYZz'); m.torno(MO,[(.86,5.2),(.92,5.3),(.86,5.42),(.77,5.47),(.81,5.56),(.75,5.66),(.71,5.72)],(x,0,z),BR,16); m.torno(MO,[(.71,5.7),(.715,8.),(.685,11.),(.6,CB-.1),(.66,CB-.1),(.66,CB)],(x,0,z),BR,16); m.torno(MO,[(.57,CB),(.6,CT-.4),(.78,CT-.18)],(x,0,z),BS,14)
    for k in range(8):
        for d,y,h,w,b in((0,CB,.58,.46,.2),(.5,CB+.3,.66,.46,.24)): a=(k+d)*PI/4; n=(math.cos(a),0,math.sin(a)); folha_acanto(m,(x+n[0]*.57,y,z+n[2]*.57),(n[2],0,-n[0]),n,w,h,b,BR)
    for a,b in((1,1),(1,-1),(-1,1),(-1,-1)): m.torno(MO,[(0,0),(.16,0),(.18,.12),(.16,.24),(0,.24)],(x+a*.68,CT-.46,z+b*.68),BR,7)
    bl(m,MO,x-.88,x+.88,CT-.18,CT,z-.88,z+.88,BR,'xXyZz')
def portico(m):
    """escadaria, pedestais, colunas aos pares e, no fundo, três portas com frontão e três janelas em arco"""
    for k in range(14): y=(k+1)*.18; z=3.-k*.33; w=8.4+.33*(3-k) if k<4 else XR-.02; bl(m,'pedra',-w,w,y-.2 if k else -.6,y,z-.36 if k<13 else ZA,z,cor('#b5a99c',.95+.05*(k%2)),'xXYZ')
    for k in range(4): z=3.-k*.33; w=8.4+.33*(3-k); bl(m,'pedra',-w,w,-.5,(k+1)*.18,ZT,z-.3,'#b5a99c','xX')
    for s in(-1,1):
        x0,x1=sorted((s*.95,s*5.05)); c=(x0+x1)/2; bl(m,MO,x0,x1,.2,4.55,-1.95,.6,AM,'xXZz'); bl(m,MO,x0-.1,x1+.1,4.55,4.95,-2.05,.72,AE,'xXYyZz'); bl(m,MO,x0-.06,x1+.06,.2,2.,-2.,.66,AM,'xXYZz')
        g=ret(c-1.6,2.85,c+1.6,4.05); rel(m,MO,g,.6,.64,BR); rel(m,MO,g.buffer(-.16).difference(g.buffer(-.24)).difference(Point(c,3.45).buffer(.42)),.64,.68,AE); rel(m,MO,Point(c,3.45).buffer(.42,12).difference(Point(c,3.45).buffer(.32,12)),.64,.69,AE)
        for t in(-1,1):
            with lado(m,t,c+t*2.05,2.55,.6): rel(m,MO,ret(-.9,2.85,.9,4.05),0,.04,BR); rel(m,MO,ret(-.74,3.01,.74,3.89).difference(ret(-.66,3.09,.66,3.81)),.04,.08,AE)
        for x in(s*1.98,s*4.02): coluna(m,x,-.66)
    with m.com(t=(0,0,ZA)):
        V=[vao(x,1.75,2.52,8.,'r','m',porta=True,fo='#4a4038') for x in(-4.9,0.,4.9)]+[vao(x,1.6,12.,15.3,'c','g') for x in(-4.9,0.,4.9)]; pano(m,ret(-XR,2.,XR,CT+.2),V,AM,E=.4,mat='reboco',fr=AE,fo=CR,arq=True,em=.3,peit=False)
        for x in(-4.9,0.,4.9):
            m.perfil(MO,Polygon([(x-1.5,8.75),(x+1.5,8.75),(x,9.75)]),(0,0,0),X,Y,Z,.16,BR); m.perfil(MO,Polygon([(x-1.75,8.7),(x+1.75,8.7),(x,9.95)]).difference(Polygon([(x-1.2,8.92),(x+1.2,8.92),(x,9.62)])),(0,0,0),X,Y,Z,.34,AM); bl(m,MO,x-1.65,x+1.65,8.45,8.72,0,.36,AE,'xXYyZ')
            bl(m,MO,x-.75,x+.75,10.1,11.,0,.06,BR,'xXYZ'); bl(m,MO,x-1.15,x+1.15,11.5,11.8,0,.34,AM,'xXYyZ'); bl(m,MO,x-.2,x+.2,15.2,15.95,0,.25,BR,'xXYyZ'); [bl(m,MO,x+s*1.08-.22,x+s*1.08+.22,14.28,14.52,0,.2,BR,'xXYyZ') for s in(-1,1)]
            rel(m,'ferro',ret(x-.8,6.5,x+.8,7.95).difference(Point(x,7.2).buffer(.48,8)),-.16,-.13,'#4f4338'); m.quad('vidro_escuro',(x-.8,6.5,-.17),(x+.8,6.5,-.17),(x+.8,7.95,-.17),(x-.8,7.95,-.17),'#3a3a36'); [bl(m,'ferro',x+s*.42-.22,x+s*.42+.22,y,y+.9,-.17,-.1,'#5a4c3e','xXYyZ') for s in(-1,1) for y in(2.9,4.1,5.3)]
        for x in(-6.55,-2.5,2.5,6.55): bl(m,MO,x-.5,x+.5,2.5,SO+.1,0,.4,BR,'xXYZ'); pilastra(m,x,.9 if abs(x)>6 else 1.0,0.,.28)
    m.quad(MO,(-XR,CT,ZA),(XR,CT,ZA),(XR,CT,ZV-.1),(-XR,CT,ZV-.1),BS); [bl(m,MO,a,b,CT-.02,CT+.02,ZA+.5,-1.5,AM,'y') for a,b in((-6.2,-3.9),(-3.1,3.1),(3.9,6.2))]; bl(m,MO,-XR,XR,CT,CT+.7,-1.25,ZV-.05,BR,'yz')
    with m.com(t=(0,0,ZV)): letras(m,'PALÁCIO DA JUSTIÇA',(0,17.06,.28),.52,AE,MO)
def torreao(m,s):
    """torreão ao lado do pórtico: janela em arco, sacada amarela sobre consolos e o bloco do alto, com as estátuas"""
    c=s*(XR+XT)/2; W=XT-XR
    with m.com(t=(c,0,ZT)):
        pano(m,ret(-W/2,SO-.3,W/2,CT+.2),[vao(0,1.6,5.7,9.5,'c','g'),vao(0,1.35,12.72,15.1,'r','g')],BR,E=.34,mat=MO,fr=AM,fo=CR,arq=True,em=.38,peit=False); [pilar(m,a,b,0,.32) for a,b in((-W/2,-W/2+2.35),(W/2-2.35,W/2))]; [trofeu(m,x,.32) for x in(-2.75,2.75)]
        for t in(-1,1): bl(m,MO,t*1.06-.3,t*1.06+.3,8.55,8.8,0,.26,BR,'xXYyZ'); bl(m,MO,t*1.06-.25,t*1.06+.25,5.5,8.55,0,.14,AM,'xXZ'); m.perfil(MO,Polygon([(0,0),(.95,0),(.95,-.35),(.62,-.55),(.42,-1.1),(.3,-1.6),(0,-1.75)]),(t*1.12-.24,12.3,0),Z,Y,X,.48,BR); bl(m,MO,t*1.12-.3,t*1.12+.3,10.35,10.6,0,.4,BR,'xXYyZ')
        bl(m,MO,-.2,.2,9.35,10.3,0,.34,BR,'xXYyZ'); bl(m,MO,-.95,.95,5.42,5.62,0,.24,BR,'xXYyZ'); balaustres(m,-.85,.85,SO+.1,.92,.1,BR,.3); bl(m,MO,-1.75,1.75,12.3,12.62,0,1.15,AM,'xXYyZ'); bl(m,MO,-1.62,1.62,12.12,12.3,0,1.,AE,'xXyZ'); bl(m,MO,-1.7,1.7,13.5,13.66,.9,1.12,AM,'xXYyZz'); [bl(m,MO,x-.17,x+.17,12.62,13.5,.9,1.12,AM,'xXZz') for x in(-1.52,1.52)]; balaustres(m,-1.35,1.35,12.62,.88,1.01,AE,.3); [bl(m,MO,t*1.6-.08,t*1.6+.08,12.62,13.66,0,.95,AM,'xXYZ') for t in(-1,1)]; bl(m,MO,-1.1,1.1,15.3,15.6,0,.24,AE,'xXYyZ')
    with lado(m,s,s*XT,ZT-ZA,ZT): lateral(m,ZT-ZA)
    with lado(m,-s,s*XR,ZT-ZA,ZT): lateral(m,ZT-ZA,2.)
    h=22.1; x0,x1=c-W/2+.5,c+W/2-.5; bl(m,MO,x0,x1,CO-.1,h-.5,-4.6,ZT-.45,BR,'xXZz'); bl(m,MO,x0-.12,x1+.12,CO,CO+.5,-4.7,ZT-.33,BR,'xXYZz'); bl(m,MO,x0-.2,x1+.2,h-.5,h-.2,-4.8,ZT-.25,BR,'xXyYZz'); bl(m,MO,x0-.08,x1+.08,h-.2,h,-4.7,ZT-.37,BS,'xXYZz')
    bl(m,MO,c-2.4,c+2.4,CO+.75,h-.8,ZT-.46,ZT-.41,AM,'xXYyZ')
    for t in(-1,1):
        with lado(m,t,c+t*(W/2-.5),4.6,ZT-.5): bl(m,MO,-1.5,1.5,CO+.75,h-.8,0,.05,AM,'xXYyZ')
    estatuas(m,c,h,-.9)
def lateral(m,D,y0=SO):
    """lado do torreão: painel amarelo alto com a falsa janela branca"""
    bl(m,MO,-D/2,D/2,y0,CT+.2,-.3,0,BR,'Z'); [bl(m,MO,a,b,SO,CT,0,.3,BR,'xXYZ') for a,b in((-D/2,-D/2+1.25),(D/2-1.25,D/2))]; bl(m,MO,-1.45,1.45,SO+.3,CT,0,.04,AM,'xXYZ'); bl(m,MO,-1.15,1.15,12.9,13.15,0,.42,AM,'xXYyZ'); bl(m,MO,-1.05,1.05,12.6,12.9,0,.22,AE,'xXyZ')
    rel(m,MO,ret(-.95,7.4,.95,12.6).difference(ret(-.68,7.7,.68,12.3)),.04,.16,AE); bl(m,MO,-.62,.62,7.75,12.25,.04,.08,BR,'xXYyZ'); bl(m,MO,-1.1,1.1,7.1,7.35,0,.32,AM,'xXYyZ')
def figura(m,x,y,z,h,col,senta=False):
    """figura de manto: sentada, as pernas dobram para a frente"""
    k=h/2.9 if not senta else h/2.1
    if senta: m.esfera(MO,(x,y+.55*k,z+.15*k),(.46*k,.55*k,.62*k),col,8,5); m.torno(MO,[(.40*k,0),(.34*k,.45*k),(.27*k,.85*k),(.10*k,1.0*k)],(x,y+.8*k,z-.1*k),col,8); t=y+1.95*k; zc=z-.06*k
    else: m.torno(MO,[(.5*k,0),(.42*k,.7*k),(.33*k,1.45*k),(.38*k,2.05*k),(.3*k,2.3*k),(.1*k,2.42*k)],(x,y,z),col,9); t=y+2.68*k; zc=z
    m.esfera(MO,(x,t,zc),(.19*k,.25*k,.21*k),col,7,5)
    for s in(-1,1): q=t-.45*k; m.tubo(MO,[(x+s*.28*k,q,zc),(x+s*.5*k,q-.42*k,zc+.15*k),(x+s*.30*k,q-.62*k,zc+.42*k)],[.11*k,.1*k,.07*k],col,5)
def estatuas(m,x,y,z):
    bl(m,MO,x-2.,x+2.,y,y+.45,z-1.,z+1.1,BR,'xXYZz'); bl(m,MO,x-.75,x+.75,y+.45,y+1.2,z-.9,z+.3,BR,'xXYZz'); figura(m,x,y+1.2,z-.25,3.1,'#eceae3'); figura(m,x-1.15,y+.45,z+.35,2.1,'#e6e4dc',True); figura(m,x+1.15,y+.45,z+.35,2.1,'#e6e4dc',True)
def cupula(m):
    """tambor quadrado com janelas e a cúpula de quatro águas curvas, com um óculo de arco em cada face"""
    a=7.8; cz=-16.5; S=[(-a,cz+a),(a,cz+a),(a,cz-a),(-a,cz-a)]; H=np.array([(8.45,28.5),(8.5,29.6),(8.38,30.8),(8.05,32.2),(7.5,33.6),(6.7,35.1),(5.6,36.7),(4.5,37.9),(3.75,38.5)]); V=[vao(x,1.3,22.3,25.,'r','g') for x in(-4.6,0.,4.6)]
    for r,(x,z) in((0,(0,cz+a)),(PI/2,(a,cz)),(PI,(0,cz-a)),(-PI/2,(-a,cz))):
        with m.com(rotY(r),(x,0,z)):
            pano(m,ret(-a,CO-.3,a,27.2),V,BR,E=.34,mat=MO,fr=BS,fo=CR,em=.22,peit=True); [bl(m,MO,x0-.55,x0+.55,20.9,26.4,0,.22,BR,'xXZ') for x0 in(-7.25,-2.3,2.3,7.25)]; [bl(m,MO,x0-.7,x0+.7,25.9,26.4,0,.34,BR,'xXYyZ') for x0 in(-7.25,-2.3,2.3,7.25)]; [bl(m,MO,x0-.8,x0+.8,21.1,21.7,0,.06,AM,'xXYyZ') for x0 in(-4.6,0.,4.6)]
        with m.com(rotY(r),(0,0,cz)):
            n=9; P=np.array([[(h*u,y,h) for u in np.linspace(-1,1,n)] for h,y in H]); m.grade(MO,P,'#ccd0d0',np.array([[(h*u*2,-y*2) for u in np.linspace(-1,1,n)] for h,y in H])); m.tubo(MO,[(h+.02,y,h+.02) for h,y in H],.26,BR,8)
            g=Point(0,29.9).buffer(2.75,12).union(ret(-2.75,28.5,2.75,29.9)).intersection(ret(-9,28.5,9,40)); f=Point(0,29.9).buffer(2.,12).intersection(ret(-9,29.9,9,40)).union(ret(-2.,29.1,2.,29.9)); m.perfil(MO,g.difference(f),(0,0,6.4),X,Y,Z,2.75,BR); anel(m,MO,f,.22,9.14,.14,BS); m.quad('vidro_escuro',(-2,29.1,8.95),(2,29.1,8.95),(2,31.9,8.95),(-2,31.9,8.95),'#4a565c'); m.perfil(MO,g.difference(f).buffer(-.02),(0,0,6.5),X,Y,Z,.02,BR)
            for x0 in(-1.3,-.65,0,.65,1.3): bl(m,MO,x0-.04,x0+.04,29.1,29.9+math.sqrt(max(4-x0*x0,0)),8.95,9.05,BR,'xXZ')
            [bl(m,MO,-2,2,y-.04,y+.04,8.95,9.05,BR,'YyZ') for y in(29.9,30.8)]
    volta(m,MO,S,[(.05,20.3),(.3,20.4),(.3,20.8),(.05,20.9)],BR); volta(m,MO,S,[(.05,26.4),(.25,26.5),(.25,27.),(.4,27.1),(.4,27.35),(.95,27.5),(.95,27.85),(1.1,28.),(1.1,28.2),(.6,28.5),(.4,28.52)],BR); fila(m,MO,S,.6,.26,27.1,27.35,.38,.62,BR)
    b=3.75; Q=[(-b,cz+b),(b,cz+b),(b,cz-b),(-b,cz-b)]; volta(m,MO,Q,[(-.05,38.3),(.35,38.45),(.35,38.8),(.1,38.95),(.1,39.3),(.3,39.45),(.3,39.75),(-.2,39.85),(-2.2,40.05)],BR); bl(m,MO,-1.56,1.56,39.9,40.06,cz-1.56,cz+1.56,BS,'Y'); m.tubo('ferro',[(0,40.,cz),(0,43.,cz)],.05,'#6d7376',5)
def telhados(m):
    m.chapa('laje',Polygon(ALTO),CO+.2,'#bdb9ae')
    for s in(-1,1):      # coberta metálica clara das alas, atrás da platibanda
        x0,x1=sorted((s*9.2,s*42.4)); g=Polygon([(-5.9,CO+.2),(-7.7,24.1),(-29.6,23.6),(-30.9,CO+.2)]); m.perfil(MO,g,(x0,0,0),Z,Y,X,x1-x0,ZN); m.perfil(MO,g,(x0+.02,0,0),Z,Y,(-1,0,0),.02,ZN)
        for x in np.arange(x0+.6,x1,2.4):
            for (za,ya),(zb,yb) in(((-5.9,CO+.2),(-7.7,24.1)),((-7.7,24.1),(-29.6,23.6)),((-29.6,23.6),(-30.9,CO+.2))): m.tubo(MO,[(x,ya,za),(x,yb,zb)],.07,cor(ZN,.9),4,False)
        with lado(m,s,s*42.4,22.,-7.6): [bl(m,MO,x-.05,x+.05,CO+.2,23.5,0,.07,cor(ZN,.88),'xXZ') for x in np.arange(-10.6,10.7,2.1)]
    P=[(-XP,ZP),(-XA,ZP),(-XA,ZA),(-XT,ZA),(-XT,-5.2),(XT,-5.2),(XT,ZA),(XA,ZA),(XA,ZP),(XP,ZP),(XP,ZF),(-XP,ZF)]; volta(m,MO,P,[(-.5,CO),(-.5,CO+.25),(-.58,CO+.3),(-.58,CO+1.05),(-.42,CO+1.12),(-.42,CO+1.3),(-.95,CO+1.32),(-.95,CO+.15)],BS); fila(m,MO,P,2.9,.5,CO+.1,CO+1.2,-.62,-.44,BR,'xXZ')
    bl(m,MO,-XR-.3,XR+.3,CO-.05,CO+1.1,-1.6,-.5,BR,'Zz'); bl(m,MO,-XR-.3,XR+.3,CO+1.1,CO+1.32,-1.7,-.38,BS,'YyZz'); [bl(m,MO,x-.75,x+.75,CO+.3,CO+.95,-.5,-.45,AM,'xXYyZ') for x in(-5.,-2.5,0.,2.5,5.)]
def grade_da_rua(m,s):
    """mureta com grade de ferro na frente das alas, do torreão até a esquina, com canteiro dentro"""
    a,b=sorted((s*(XT+.3),s*(XP+.2))); z=ZT+.1; bl(m,'pedra',a,b,-.5,.42,z-.16,z+.16,'#b9b2a4','xXYZz'); barras(m,a,b,.42,1.95,z,'#868b8c',.3,.034,(.06,.9)); [bl(m,'ferro',x-.06,x+.06,.42,2.15,z-.06,z+.06,'#7b8081','xXYZz') for x in np.linspace(a,b,10)]
    with lado(m,s,s*(XP+.2),ZT-ZP,ZT+.1): bl(m,'pedra',-2.2,2.2,-.5,.42,-.16,.16,'#b9b2a4','YZz'); barras(m,-2.2,2.2,.42,1.95,0,'#868b8c',.3,.034,(.06,.9))
def corpo(m):
    for s in(-1,1):
        L=XA-XT; p=L/5; W=XP-XA; w=2.85
        with m.com(t=(s*(XA+XT)/2,0,ZA)): vx=[(i-2)*p for i in range(5)]; parede(m,L,vx,[(i-1.5)*p for i in range(4)]+[-L/2+.4,L/2-.4]); soco(m,L,vx)
        with m.com(t=(s*(XP+XA)/2,0,ZP)): parede(m,W,(-w,0,w),(-w/2,w/2),((-W/2,-w-.72),(w+.72,W/2)),(-w-1.5,w+1.5)); soco(m,W,(-w,0,w)); frontao(m,W/2,3.2)
        D=ZP-ZF
        with lado(m,s,s*XP,D,ZP): parede(m,D,(-9.1,-3.,0,3.,9.1),(-1.5,1.5),((-D/2,-9.95),(-8.25,-3.75),(3.75,8.25),(9.95,D/2)),(-5.4,5.4),'meio'); soco(m,D,(-12.3,-9.1,-6.,-3.,0,3.,6.,9.1,12.3)); frontao(m,6.7,3.1)
        bl(m,MO,s*XA-.02,s*XA+.02,SO,CT+.1,ZA,ZP,BR,'xX'); bl(m,MO,min(s*XA,s*(XA-.3)),max(s*XA,s*(XA-.3)),SO,CT,ZA,ZA+.5,BR,'xXZ')
    with m.com(rotY(PI),(0,0,ZF)):
        p=3.1; n=19; vx=[(i-9)*p for i in range(n)]; L=2*XA
        with m.com(): parede(m,L,vx,[(i-8.5)*p for i in range(n-1)],(),(),False); soco(m,L,vx[::2])
        for s in(-1,1):
            with m.com(t=(s*(XP+XA)/2,0,0)): parede(m,XP-XA,(-w,0,w),(-w/2,w/2),((-7.35,-w-.72),(w+.72,7.35)),(),False); soco(m,XP-XA,(-w,0,w))
        for x in(-15.5,0.,15.5): bl(m,'madeira',x-1.,x+1.,0,2.15,.24,.3,'#5b5048','xXYZ'); bl(m,MO,x-1.3,x+1.3,2.15,2.45,.1,.5,AE,'xXYyZ')
    volta(m,'pedra',PE,[(.42,-.6),(.42,.5),(.3,.6),(.3,PL-.1),(.22,PL),(.1,PL)],PD)
    for k in range(4): y0=PL+.6*k; volta(m,MO,PE,[(.1,y0),(.2,y0+.05),(.2,y0+.53),(.1,y0+.58),(.1,y0+.6)],cor(AM,1.-.02*(k%2)))
    volta(m,MO,PE,[(.1,PL+2.38),(.26,PL+2.45),(.26,PL+2.55),(.5,PL+2.68),(.5,PL+2.82),(.0,SO)],AE)
    volta(m,MO,ALTO,[(.0,CT),(.3,CT),(.3,CT+.34),(.36,CT+.36),(.36,CT+.74),(.5,CT+.84),(.28,CT+.86),(.28,CT+1.6),(.42,CT+1.66),(.42,CT+2.),(.62,CT+2.04),(.62,CT+2.3),(1.15,CT+2.36),(1.15,CT+2.68),(1.3,CT+2.82),(1.3,CT+2.96),(.2,CO+.02)],BR); fila(m,MO,ALTO,.8,.4,CT+1.7,CT+2.0,.4,.6,BR,'xXZ'); fila(m,MO,ALTO,1.2,.38,CT+2.06,CT+2.36,.6,1.08,BR)
def contorno(ps):
    e=math.radians(OLHA); ez=np.array([math.sin(e),-math.cos(e)]); ex=np.array([ez[1],-ez[0]]); return [Polygon([FR+ex*x+ez*z for x,z in((-XP-.4,ZF-.4),(-XP-.4,ZT+.4),(XP+.05,ZT+.4),(XP+.05,ZF-.4))])]
def ergue(m):
    e=math.radians(OLHA); ez=np.array([math.sin(e),-math.cos(e)]); ex=np.array([ez[1],-ez[0]])
    with m.com(t=(float(FR@ex),0,float(FR@ez))): corpo(m); portico(m); [torreao(m,s) for s in(-1,1)]; cupula(m); telhados(m); [grade_da_rua(m,s) for s in(-1,1)]
