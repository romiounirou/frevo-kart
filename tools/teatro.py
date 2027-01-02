"""Teatro de Santa Isabel, levantado do contorno do mapa e de fotos de rua dos dois lados e dos fundos.
Referencial: origem no chão, no meio da ponta do pórtico; x para a direita de quem olha a frente, y para cima, z para a praça (o prédio vai para z negativo).
Das fotos: dois andares de janelas em arco, nove tramos no corpo alto com duas fileiras de óculos, bloco dos fundos com 1 + 3 + 1 tramos, frontão liso e o lanternim na cumeeira.
Estimados: a frente do corpo alto, que as árvores da praça escondem, e a divisão do bloco da frente."""
import math, numpy as np, shapely, shapely.affinity
from shapely.geometry import Polygon, box, Point
from malha import *
from casario import X, Y, Z, MO, anel, cimalha, balaustres
from marcos_olinda import vao, ret, pano, lado, rampa_moldada
RO='#e7a59a'; CZ='#d6dcd8'; BR='#f4f1e8'; FO='#eceee8'; TL='#e6b79e'; PI=math.pi
H1,H2,H3,H4=6.95,14.0,17.15,20.3      # topo das cornijas: térreo, primeiro andar e as duas faixas de óculos
def faixa(m,L,y,h,p,vazios=(),col=CZ,a=None):
    """friso horizontal que para nas molduras dos arcos e nas portas"""
    xs=sorted([-L/2,L/2]+[q for x,r in vazios for q in(x-r,x+r)])
    for u,v in zip(xs[::2],xs[1::2]):
        if v-u>.06: m.caixa(MO,((u+v)/2,y,p/2-.01),(v-u,h,p),col,faces='xXYyZ')
def andares(m,L,vx,portas=(),pil=(),altas=(),yb=-3.):
    """uma face de dois andares: vx, os meios dos vãos; portas, quais descem até o chão no térreo; altas, quais do andar de cima são portas de terraço; pil, os meios das pilastras"""
    V=[vao(x,1.62,.30 if i in portas else 1.72,5.15,'c','m' if i in portas else 'g',porta=i in portas,ban=True) for i,x in enumerate(vx)]
    V+=[vao(x,1.56,7.12 if i in altas else 8.27,11.95,'c','g',porta=i in altas) for i,x in enumerate(vx)]
    pano(m,ret(-L/2,yb,L/2,H2-.1),V,RO,E=.34,fr=CZ,fo=FO,arq=True,em=.25,peit=False)
    faixa(m,L,1.58,.16,.12,[(x,.82) for i,x in enumerate(vx) if i in portas]); faixa(m,L,4.34,.22,.09,[(x,1.08) for x in vx]); faixa(m,L,6.02,.15,.10)
    faixa(m,L,8.16,.20,.13,[(x,.80) for i,x in enumerate(vx) if i in altas]); faixa(m,L,11.17,.22,.09,[(x,1.04) for x in vx]); faixa(m,L,13.18,.15,.10)
    cimalha(m,-L/2-.28,L/2+.28,6.54,CZ,1.2); cimalha(m,-L/2-.4,L/2+.4,13.44,CZ,1.65)
    for x in pil:
        for a,b in((yb,6.1),(6.95,13.25)):
            m.caixa(MO,(x,(a+b)/2,.07),(.98,b-a,.16),CZ,faces='xXZ'); m.caixa(MO,(x,b-.16,.10),(1.14,.3,.24),CZ,faces='xXYyZ')
            if a>0: m.caixa(MO,(x,a+.2,.10),(1.10,.4,.22),CZ,faces='xXYZ')
        m.caixa(MO,(x,.55,.12),(1.16,1.5,.26),CZ,faces='xXYZ')
def platibanda(m,L,y,h=1.0,n=None):
    """mureta com almofadas claras, como nas fotos"""
    m.caixa('parede',(0,y+h/2,-.16),(L,h,.32),RO,faces='xXZz'); m.caixa(MO,(0,y+h+.05,-.16),(L+.16,.14,.5),CZ,faces='xXYyZz'); n=n or max(3,int(L/3.2)); p=L/n
    for i in range(n): m.caixa(MO,(-L/2+(i+.5)*p,y+h*.47,.01),(p*.52,h*.62,.05),CZ,faces='xXYyZ')
def oculos(m,L,C,y0,y1):
    """faixa de parede com óculos ovais de verdade: fundo escuro, montante e moldura"""
    E=[shapely.affinity.scale(Point(x,y).buffer(1,5),.64,.43) for x,y in C]; m.perfil('parede',ret(-L/2,y0,L/2,y1).difference(shapely.union_all(E)) if E else ret(-L/2,y0,L/2,y1),(0,0,-.3),X,Y,Z,.3,RO)
    for (x,y),e in zip(C,E):
        m.quad('parede',(x-.7,y-.5,-.31),(x+.7,y-.5,-.31),(x+.7,y+.5,-.31),(x-.7,y+.5,-.31),'#1d1b19'); anel(m,MO,e,.13,-.01,.07,CZ); m.caixa('madeira',(x,y,-.2),(.07,.84,.06),FO,faces='xXZ'); m.caixa('madeira',(x,y,-.2),(1.26,.06,.06),FO,faces='yYZ')
def empena(m,L,z=0.):
    """ponta do corpo alto: faixa com três óculos e o frontão liso com cornija inclinada"""
    oculos(m,L,[(x,18.45) for x in(-7.1,0,7.1)],H2-.6,H4); cimalha(m,-L/2-.3,L/2+.3,H3-.42,CZ,1.2); cimalha(m,-L/2-.42,L/2+.42,H4-.56,CZ,1.65)
    a=L/2+.35; h=a*.43; m.perfil('parede',Polygon([(-a,H4-.02),(a,H4-.02),(0,H4+h)]),(0,0,-.32),X,Y,Z,.32,RO)
    for s in(-1,1): rampa_moldada(m,*(((s*-1)*0+(-a-.35),H4-.06),(0,H4+h+.09)) if s<0 else ((0,H4+h+.09),(a+.35,H4-.06)),0.,CZ,1.7)
    return a,h
def teatro(m,poly,frente,y):
    r=poly.minimum_rotated_rectangle; q=np.asarray(r.exterior.coords)[:4,:2]; mid=[(q[i]+q[(i+1)%4])/2 for i in range(4)]; Ls=[math.hypot(*(q[(i+1)%4]-q[i])) for i in range(4)]; s=0 if Ls[0]<Ls[1] else 1
    f=min((s,s+2),key=lambda i:math.hypot(*(mid[i]-frente))); ez=mid[f]-np.asarray(r.centroid.coords[0]); ez/=math.hypot(*ez); ex=np.array([ez[1],-ez[0]]); W,D=Ls[f],Ls[(f+1)%4]
    with m.com(np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]],(mid[f][0],y,mid[f][1])): predio(m,min(W-1.,29.8),D)
def predio(m,W,D):
    P=5.4; DF=9.4; DT=9.7; DC=D-P-DF-DT; WC=W-1.1      # fundo do pórtico, do bloco da frente, do bloco de trás e do corpo alto, que é um pouco mais estreito
    zf=-P; zc=zf-DF; zt=zc-DC
    # bloco da frente: cinco portas sob o pórtico, cinco janelas do terraço e uma janela de cada lado
    with m.com(t=(0,0,zf)):
        k=W/2-2.9; andares(m,W,[-k,-7.,-3.5,0.,3.5,7.,k],(1,2,3,4,5),(-W/2+.5,-9.1,9.1,W/2-.5),(1,2,3,4,5)); platibanda(m,W,H2)
        m.caixa('parede',(0,H2+1.3,-.24),(18.2,2.1,.5),RO,faces='xXZz'); m.caixa(MO,(0,H2+2.42,-.24),(18.7,.18,.8),CZ,faces='xXYyZz')
        g=Polygon([(-5.3,0),(5.3,0),(0,2.5)]); m.perfil('parede',g,(0,H2+2.5,-.45),X,Y,Z,.5,RO); m.perfil(MO,g.difference(g.buffer(-.28)),(0,H2+2.5,.04),X,Y,Z,.16,CZ); m.quad('parede',(5.3,H2+2.5,-.46),(-5.3,H2+2.5,-.46),(0,H2+5.,-.46),(0,H2+5.,-.46),RO)
        for x in(-W/2+.6,-8.5,-5.9,5.9,8.5,W/2-.6): yy=H2+(2.5 if abs(x)<9 else 1.1); m.torno(MO,[(.26,0),(.36,.2),(.15,.5),(.42,1.1),(.2,1.6),(0,2)],(x,yy,-.2),CZ,10)
    for i in(-1,1):
        with lado(m,i,i*W/2,DF,zf): andares(m,DF,(-1.75,1.75),pil=(-DF/2+.5,DF/2-.5)); platibanda(m,DF,H2)
        with lado(m,i,i*W/2,DT,zt): andares(m,DT,(-1.75,1.75),pil=(-DT/2+.5,DT/2-.5)); platibanda(m,DT,H2)
        p=DC/9.
        with lado(m,i,i*WC/2,DC,zc):
            vx=[(j-4)*p for j in range(9)]; andares(m,DC,vx,(2,3,4,5,6)); oculos(m,DC,[(x,h) for h in(15.35,18.45) for x in vx],H2-.1,H4); cimalha(m,-DC/2-.3,DC/2+.3,H3-.42,CZ,1.2); cimalha(m,-DC/2-.42,DC/2+.42,H4-.56,CZ,1.65); platibanda(m,DC,H4,.95)
    # fundos: 1 + 3 + 1 tramos, a porta no meio
    with m.com(rotY(PI),(0,0,-D)): andares(m,W,(-11.4,-4.4,0.,4.4,11.4),(2,),(-W/2+.5,-7.9,7.9,W/2-.5)); platibanda(m,W,H2)
    for z0,z1 in((zf,zc),(zt,-D)): m.chapa('concreto',box(-W/2+.3,z1+.3,W/2-.3,z0-.3),H2+.22,'#b9a79c')
    # corpo alto: as duas empenas e o telhado de duas águas, com o lanternim
    with m.com(t=(0,0,zc)): a,h=empena(m,WC)
    with m.com(rotY(PI),(0,0,zt)): empena(m,WC)
    yc=H4+h-.12; b=WC/2-.3; yb=yc-b*.43; c=math.hypot(b,yc-yb)
    for s in(-1,1): u=[(s*b,yb,zt+.1),(s*b,yb,zc-.1),(0,yc,zc-.1),(0,yc,zt+.1)]; v=[(zt,c),(zc,c),(zc,0),(zt,0)]; m.quad('telha',*(u[::-1] if s>0 else u),TL,v[::-1] if s>0 else v)
    m.tubo('telha',[(0,yc+.03,zt+.1),(0,yc+.03,zc-.1)],.15,cor(TL,.92),6); z=(zc+zt)/2
    m.caixa('madeira',(0,yc+.35,z),(2.5,1.9,7.4),'#7d5a4a',faces='xXzZ')
    for s in(-1,1): u=[(s*1.75,yc+1.18,z-4.1),(s*1.75,yc+1.18,z+4.1),(0,yc+1.85,z+4.1),(0,yc+1.85,z-4.1)]; v=[(-4.1,1.9),(4.1,1.9),(4.1,0),(-4.1,0)]; m.quad('telha',*(u[::-1] if s>0 else u),TL,v[::-1] if s>0 else v)
    for s in(-1,1): m.perfil('madeira',Polygon([(-1.75,0),(1.75,0),(0,.67)]),(0,yc+1.18,z+s*4.05),X,Y,Z if s>0 else -np.array(Z,float),.05,'#7d5a4a')
    portico(m,P)
def portico(m,P):
    """cinco arcos na frente e um de cada lado, com o terraço de balaústres em cima"""
    L=18.4
    def arcada(w,xs,e): pano(m,ret(-w/2,-.6,w/2,6.3),[vao(x,2.6,.0,4.95,'c','n') for x in xs],BR,E=.7,mat=MO,fr=CZ,arq=True,em=.2,peit=False); cimalha(m,-w/2-.25,w/2+.25,6.54,CZ,1.2); faixa(m,w,6.02,.15,.1); faixa(m,w,3.66,.2,.1,[(x,1.5) for x in xs])
    arcada(L,[(i-2)*3.5 for i in range(5)],0)
    for s in(-1,1):
        with lado(m,s,s*L/2,P): arcada(P,(0.,),0)
    for i in range(6): m.caixa(MO,((i-2.5)*3.5,3.,.05),(.5,6.,.14),CZ,faces='xXZ')
    m.caixa('concreto',(0,-.25,-P/2),(L-.2,.56,P),'#cfc8ba',faces='YxXZ'); m.quad(MO,(-L/2+.3,5.7,-P),(L/2-.3,5.7,-P),(L/2-.3,5.7,-.3),(-L/2+.3,5.7,-.3),'#e9e6dd'); m.caixa('concreto',(0,6.75,-P/2),(L-.1,.4,P),'#cfc8ba',faces='Y')
    for i in range(3): m.caixa('pedra',(0,-.06-.12*i,.2+.32*i),(L-.6+.5*i,.14,.34),'#d8d2c4',faces='xXYZ')
    with m.com(t=(0,0,-.25)): corrimao(m,L-.3,6)
    for s in(-1,1):
        with lado(m,s,s*(L/2-.25),P-.3,-.2): corrimao(m,P-.3,2)
def corrimao(m,w,n):
    y=6.95; m.caixa(MO,(0,y+.09,0),(w,.18,.34),CZ,faces='xXYzZ'); m.caixa(MO,(0,y+1.0,0),(w,.14,.38),CZ,faces='xXYyzZ')
    for i in range(n): m.caixa(MO,(-w/2+.25+i*(w-.5)/(n-1),y+.55,0),(.5,1.1,.42),CZ,faces='xXYzZ')
    for i in range(n-1): a=-w/2+.5+i*(w-.5)/(n-1); balaustres(m,a+.06,a+(w-.5)/(n-1)-.56,y+.18,.78,0,CZ,.42)
