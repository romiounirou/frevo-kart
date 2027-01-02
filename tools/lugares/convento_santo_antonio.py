"""Convento e Igreja de Santo Antônio e Igreja da Ordem Terceira de São Francisco (a da Capela Dourada), na Rua do Imperador: contorno do mapa e fotos tiradas da própria rua, de 15 a 40 m.
Das fotos, com a escala presa à largura de 13 m que o mapa dá à frente da igreja (erro de até meio metro embaixo e um metro e meio no alto da torre): galilé de cinco arcos de pedra até 4,2 m, três janelas de 5,0 a 7,4 m, óculo a 9,2 m, cornija a 10,1 m, frontão de volutas a 14,4 m, cruz a 16,7 m; torre recuada do lado esquerdo, sineira de 15,4 a 20,5 m, bulbo oitavado amarelo em três andares até 27 m; casa dos terceiros com cinco vãos, sacada corrida a 5,3 m e platibanda a 10,9 m; ala dos frades com janelas a 4,8 e 7,7 m e beiral a 9,3 m.
Da Ordem Terceira as árvores escondem metade: são das fotos os cinco tramos, as sacadas, a portada de frontão partido e a cornija a 10,8 m; é estimado o alto do frontão (15,5 m). Estimados também: claustros, telhados, fundos, o lado norte acima do térreo."""
import math, numpy as np
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import X, Y, Z, MO, folha, barras, rasas, telhas_borda
from marcos_olinda import vao, ret, pano, rampa_moldada
from igrejas_olinda import PD, PA, MD, C1, C2, esc, uni, arc, arco, rel, costas, bl, varre, cornija, facetado, garrafa, cruzeta, agua, curva
from pedro_clerigos import rolo, leve, faces, face, sinos, quatro_aguas, meia_agua
NOME='Convento de Santo Antônio'; TEXTO='Convento franciscano de torre amarela; na igreja ao lado fica a Capela Dourada.'
LUGAR=(-8.062242,-34.877219); OLHA=109.
BR='#ece7da'; AM='#e8dbb9'; PE='#94816f'; PS='#685c52'; MP='#b5a698'; VD='#39776b'; VE='#2f5a50'; FE='#23282a'; TL='#dd9f86'; OU='#dcb655'; PI=math.pi
TX,TZ,TW=-7.2,-7.65,4.2      # eixo e largura da torre
def tre(m,a,b):
    """trecho de parede entre dois pontos da planta, da esquerda para a direita de quem olha de fora: referencial e comprimento"""
    dx,dz=b[0]-a[0],b[1]-a[1]; return m.com(rotY(math.atan2(-dz,dx)),((a[0]+b[0])/2,0,(a[1]+b[1])/2)),math.hypot(dx,dz)
def muro(m,a,b,H,filas=(),passo=3.,w=1.,col=BR,prim=1.5,fundo=True,y0=-3.):
    """lado de uma ala: parede, fileiras de janelas de guarnição de pedra, soco e beiral; fundo=True usa janelas rasas, mais leves"""
    q,L=tre(m,a,b)
    with q:
        if fundo: pano(m,ret(-L/2,y0,L/2,H),[],col,E=.3); filas and rasas(m,-L/2,L/2,filas,VE,PE,passo,w,prim,mat=PD)
        else:
            n=max(1,round((L-2*prim)/passo))+1; V=[vao(x,w,p,t,'r','v',em=0) for x in np.linspace(-L/2+prim,L/2-prim,n) for p,t in filas]; pano(m,ret(-L/2,y0,L/2,H),V,col,E=.36,fo=VD,em=0,peit=False)
            for v in V: leve(m,v,0.,PE,.18)
        if y0<0: bl(m,PD,-L/2,L/2,y0,.75,0,.06,cor(PE,1.12),'xXYZ')
        varre(m,PA,[(-L/2,H-.3),(L/2,H-.3)],C2,cor(col,.96),0.)
def vidro(m,c,z,px=2,py=4,col=VE): folha(m,c,z,col,0.,px,py)
def aro(m,v,z,e,col,mat=PD,p=.12,capa=True):
    """moldura de arco de pedra, com impostas"""
    c=v['c']; x0,y0,x1,y1=c.bounds; rel(m,mat,c.buffer(e,join_style='mitre',mitre_limit=1.5).difference(uni(c,box(-99,-99,99,y0))),z-.01,z+p,col)
    if capa: [bl(m,mat,min(a,b),max(a,b),y1-(x1-x0)/2-.1,y1-(x1-x0)/2+.06,z,z+p+.07,cor(col,1.1),'xXYyZ') for a,b in((x0-e-.06,x0),(x1,x1+e+.06))]
def oitao(m,P,col=BR): m.tris(PA,[P],col,[[(x,-y) for x,y,_ in P]])
# ------------------------------------------------------------------ igreja do convento
def _sobreverga(m,x,w,y,z,col):
    """verga quebrada em curva, com a concha no meio"""
    varre(m,PD,[(x-w/2-.28,y),(x-w/2+.1,y+.16),(x-.18,y+.5),(x,y+.56),(x+.18,y+.5),(x+w/2-.1,y+.16),(x+w/2+.28,y)],[(0,0),(.16,.02),(.2,.12),(0,.18)],col,z); rel(m,PD,Polygon(arc(x,y+.22,.24,0,315,8)),z,z+.14,cor(col,1.1)); [rolo(m,x+s*(w/2+.16),y+.02,.13,z,.16,col) for s in(-1,1)]
def _galile(m):
    """térreo de pedra com os cinco arcos, portas no meio e grades nas pontas"""
    V=[vao(x,1.56,.3 if i in(1,2,3) else .95,3.28,'c','n',porta=i in(1,2,3),em=0) for i,x in enumerate((-5.25,-2.62,0,2.62,5.25))]; pano(m,ret(-6.5,-3,6.5,3.95),V,PE,E=.5,mat=PD,em=0,peit=False)
    for i,v in enumerate(V):
        aro(m,v,0.,.2,cor(PE,1.12)); x=v['x']; c=v['c']; y=2.5; f=c.intersection(ret(-99,-9,99,y)); vidro(m,c.intersection(ret(-99,y,99,9)),-.34,2,1); bl(m,MD,x-.78,x+.78,y-.06,y+.06,-.36,-.24,VD,'yYZ')
        if v.get('porta'): folha(m,f,-.36,VD,1.,2,4); bl(m,MD,x-.03,x+.03,.3,y,-.36,-.28,cor(VD,.7),'xXZ')
        else: folha(m,f,-.4,VD,.35,2,3); barras(m,x-.74,x+.74,.95,3.2,-.16,'#3a6a60',.17,.022,(.02,.5),poly=c); bl(m,PD,x-.95,x+.95,.78,.95,0,.14,cor(PE,1.15),'xXYyZ')
    for x in(-6.24,-3.93,-1.31,1.31,3.93,6.24): bl(m,PD,x-.24,x+.24,-.5,3.5,0,.13,cor(PE,1.05),'xXZ'); bl(m,PD,x-.32,x+.32,-.5,.75,0,.2,cor(PE,.94),'xXYZ'); bl(m,PD,x-.32,x+.32,3.34,3.52,0,.2,cor(PE,1.12),'xXYyZ')
    cornija(m,PD,-6.5,6.5,-5.2,0.,3.72,esc(C1,.86),PE,'fde'); m.chapa(PD,box(-6.5,-5.2,6.5,0.),4.22,cor(PE,.9)); bl(m,PD,-6.3,6.3,-1,.3,0.,.8,'#a99a88','xXYZ'); bl(m,PD,-6.3,6.3,-1,.24,.8,1.25,'#a99a88','xXYZ')
def _frente(m):
    """corpo de cima: três janelas, óculo, cornija que sobe no meio, frontão de volutas, aletas e pináculos"""
    z=-.12; V=[vao(x,1.05,5.0,7.38,'r','v',em=0) for x in(-2.5,0,2.5)]; o=[Point(0,9.2).buffer(.56,5),Point(-2.5,8.95).buffer(.27,3),Point(2.5,8.95).buffer(.27,3)]; w=Polygon([(-4.1,4.2),(4.1,4.2),(4.1,9.7)]+arco(0,2.6,10.45,.35,7)[::-1]+[(-4.1,9.7)]).difference(uni(*o)); pano(m,w,V,BR,z=z,E=.45,fo=VD,em=0,peit=False)
    for v in V:
        x=v['x']; leve(m,v,z,PS,.2); _sobreverga(m,x,1.35,7.62,z,PS); rel(m,PD,Polygon([(x-.62,4.82),(x-.46,4.5),(x,4.36),(x+.46,4.5),(x+.62,4.82)]),z-.01,z+.12,PS)
    for g,r in zip(o,(.56,.27,.27)): rel(m,PD,g.buffer(.2 if r>.3 else .13,3).difference(g),z-.01,z+.14,PS); rel(m,MD,g.buffer(.02,2),z-.4,z-.3,'#23241f')
    for x,w_ in((-3.82,.56),(-1.28,.34),(1.28,.34),(3.82,.56)): bl(m,PD,x-w_/2,x+w_/2,4.2,9.55,z,z+.13,PS,'xXZ'); bl(m,PD,x-w_/2-.07,x+w_/2+.07,4.2,4.75,z,z+.2,cor(PS,.95),'xXYZ'); bl(m,PD,x-w_/2-.07,x+w_/2+.07,9.3,9.5,z,z+.2,cor(PS,1.1),'xXYyZ')
    P=[(-4.35,9.6),(-1.9,9.6)]+curva([(-1.5,9.75),(-.9,10.35),(0,10.55),(.9,10.35),(1.5,9.75)],3)+[(1.9,9.6),(4.35,9.6)]; varre(m,PD,P,esc(C1,.92),PS,z)
    D=curva([(3.45,10.05),(3.35,11.0),(2.6,11.65),(1.85,12.0),(1.5,12.7),(1.62,13.4),(1.15,13.95),(.5,14.1),(0,14.4)],3); g=Polygon([(x,y) for x,y in D]+[(-x,y) for x,y in D[::-1]]).buffer(0); rel(m,PA,g,z-.45,z,BR); costas(m,PA,g,z-.45,BR); rel(m,PD,g.difference(g.buffer(-.26)),z,z+.14,PS); C=[(-x,y) for x,y in D]+[(x,y) for x,y in D[::-1]][1:]; varre(m,PD,C,[(-.5,0),(.18,.02),(.24,.14),(-.5,.2)],PS,z)
    for s in(-1,1):
        rolo(m,s*2.55,10.95,.62,z,.24,PS); rolo(m,s*1.1,13.35,.42,z,.24,PS); garrafa(m,s*3.85,10.1,z-.1,2.6,.34,PS); garrafa(m,s*6.2,4.25,-.35,2.2,.3,PS)
        q=curva([(4.1,8.7),(4.35,7.9),(4.3,7.2),(4.75,6.5),(5.6,5.7),(6.15,4.9),(6.0,4.25)],3); g=Polygon([(s*x,y) for x,y in q]+[(s*4.1,4.25)]).buffer(0); rel(m,PA,g,z-.4,z,BR); costas(m,PA,g,z-.4,BR); rel(m,PD,g.difference(g.buffer(-.2)),z,z+.14,PS); Q=[(s*x,y) for x,y in q]; varre(m,PD,Q[::-1] if s<0 else Q,[(-.45,0),(.16,.02),(.2,.14),(-.45,.18)],PS,z); rolo(m,s*5.35,4.85,.5,z,.22,PS); rolo(m,s*4.55,7.9,.34,z,.22,PS)
    rel(m,PD,Polygon([(-.7,11.1),(.7,11.1),(.85,12.1),(0,12.9),(-.85,12.1)]),z,z+.1,cor(PS,1.15)); rel(m,PA,Polygon([(-.45,11.3),(.45,11.3),(.55,12.05),(0,12.55),(-.55,12.05)]),z+.09,z+.15,BR); cruzeta(m,0,14.45,z-.2,2.25,1.25,.2,PS,.66)
def _torre(m):
    """torre quadrada recuada, sineira com relógio no arco e bulbo de azulejo amarelo em três andares"""
    x,z,t=TX,TZ,TW/2
    for f in faces(m,x,z,TW,TW):
        k=f[0]
        with face(f):
            yb=-3. if k==0 else 6.; v=vao(0,1.5,16.45,19.85,'c','n',em=0); pano(m,ret(-t,yb,t,20.6),[v],BR,E=.5,em=0,peit=False); costas(m,PA,ret(-t,15.5,t,20.5).difference(v['c']),-.5,cor(BR,.72)); aro(m,v,0.,.22,PE); bl(m,PD,-.98,.98,16.27,16.45,0,.16,PE,'xXYyZ')
            for e in(-1,1): bl(m,PD,min(e*t,e*(t-.48)),max(e*t,e*(t-.48)),yb,20.5,0,.08,PE,'xXZ')
            rel(m,MO,Polygon(arc(0,19.1,.55,0,337.5,16)),-.3,-.16,'#e9e6dd'); rel(m,MD,Polygon(arc(0,19.1,.62,0,330,12)).difference(Polygon(arc(0,19.1,.52,0,330,12))),-.17,-.1,'#3a342e'); m.tubo(MD,[(0,19.1,-.13),(0,19.45,-.13)],.025,'#2a2622',4); m.tubo(MD,[(0,19.1,-.13),(.24,19.0,-.13)],.025,'#2a2622',4)
            if k in(0,1,3): vj=ret(-.45,11.2,.45,12.6); rel(m,PD,vj.buffer(.17,join_style='mitre').difference(vj),-.01,.1,PE); rel(m,MD,vj,0,.02,'#2f2a25')
    b=(x-t,x+t,z-t,z+t); cornija(m,PD,*b,15.1,esc(C2,1.25),PE); cornija(m,PD,*b,20.5,esc(C1,1.45),PE); m.chapa(PD,box(b[0],b[2],b[1],b[3]),21.34,cor(PE,.9)); q=box(x-1.6,z-1.6,x+1.6,z+1.6); m.chapa(MD,q,15.5,'#6d5f50'); m.chapa(PA,q,20.5,cor(BR,.7),baixo=True); sinos(m,x,18.6,z,.5,3.2)
    for a in(-1,1):
        for e in(-1,1): garrafa(m,x+a*1.95,21.34,z+e*1.95,2.7,.33,PS)
    c=(x,0,z); facetado(m,MO,[(1.62,21.3),(1.62,22.3)],c,BR,8,nervo=.06,nc=PE)
    for y,r,h in((22.3,1.72,1.25),(23.75,1.34,1.05),(25.0,.95,.95)): facetado(m,PD,[(r-.1,y-.02),(r+.16,y+.08),(r+.16,y+.2),(r-.05,y+.25)],c,PE,8); facetado(m,MO,[(r,y+.22),(r*.97,y+h*.55),(r*.80,y+h+.22)],c,OU,8,nervo=.05,nc='#f1e7cb'); [m.esfera(MO,(x+math.cos(a)*(r*.93),y+h*.55,z+math.sin(a)*(r*.93)),.13*r,'#f1e7cb',6,4) for a in np.arange(8)*PI/4+PI/8]
    m.torno(PD,[(.78,0),(.86,.1),(.5,.24),(.24,.3),(.34,.5),(.12,.78),(0,1.)],(x,26.1,z),PS,8); m.tubo('ferro',[(x,27.,z),(x,28.5,z)],.035,FE,5)
    with m.com(rotY(.7),(x,0,z)): m.perfil('ferro',Polygon([(-.7,27.9),(-.3,27.8),(.1,27.75),(.4,27.95),(.72,27.85),(.55,28.1),(.74,28.32),(.35,28.2),(0,28.1),(-.35,28.2),(-.68,28.35),(-.5,28.1)]),(0,0,-.02),X,Y,Z,.04,FE)
def _nave(m):
    """nave, capela-mor e corpos baixos atrás da igreja"""
    N=4.6; muro(m,(N,-.6),(N,-5.4),9.5,((6.0,7.6),),9.,1.5,'#e2d6bd',prim=2.4,fundo=False,y0=4.); muro(m,(-N,-48.4),(-N,-.6),9.5,((7.6,8.7),),5.,1.1,prim=3.,y0=6.); muro(m,(N,-39.),(N,-48.4),9.5,((6.,7.6),),4.,1.1)
    q,L=tre(m,(N,-.6),(N,-5.4))
    with q: telhas_borda(m,-L/2,L/2,9.36,.38,TL,cai=.17)
    quatro_aguas(m,-N,N,-48.4,-.5,9.52,2.35,TL,.35,mat_oit=PA,oit=BR); muro(m,(1.5,-48.4),(1.5,-67.4),7.6,((4.2,5.9),),4.2,1.1); muro(m,(1.5,-67.4),(-8.7,-67.4),7.6,((1.2,2.9),(4.2,5.9)),3.4,1.1); muro(m,(-8.7,-67.4),(-8.7,-48.4),7.6,((1.2,2.9),(4.2,5.9)),4.2,1.1); quatro_aguas(m,-8.7,1.5,-67.4,-48.3,7.62,2.5,TL,.35,tac=(5.,0.)); pano(m,ret(-8.7,7.,1.5,7.6),[],BR,z=-48.4,E=.2)
    oitao(m,[(-8.7,7.6,-48.3),(1.5,7.6,-48.3),(-3.6,10.1,-48.3)])
    with m.com(rotY(PI),(0,0,-48.4)): pano(m,ret(-4.6,-3,-1.5,9.5),[],BR,E=.2); pano(m,ret(-1.5,7.,4.6,9.5),[],BR,E=.2); oitao(m,[(-4.6,9.5,0),(4.6,9.5,0),(0,11.85,0)]); pano(m,ret(8.7,-3,10.6,6.4),[],BR,E=.2)
    muro(m,(-10.6,-48.4),(-10.6,-29.4),6.4,((1.2,2.9),(4.0,5.4)),4.,1.1); meia_agua(m,-10.6,-4.6,-48.4,-29.4,6.42,8.6,TL,.35)      # corpo baixo do lado esquerdo
    with m.com(rotY(PI),(0,0,-48.4)): oitao(m,[(4.6,6.4,0),(10.6,6.4,0),(4.6,8.6,0)]); pano(m,ret(4.6,-3,8.7,6.4),[],BR,E=.2)
    with m.com(rotY(PI),(0,0,-29.4)): pano(m,Polygon([(4.6,6.),(14.,6.),(14.,7.),(4.6,9.3)]),[],BR,E=.2)
    meia_agua(m,-14.,-4.6,-29.4,-5.5,7.0,9.3,TL,.0); meia_agua(m,-14.,-9.6,-5.6,-.2,7.0,8.08,TL,0.); muro(m,(-14.,-13.3),(-14.,-.2),7.,((3.9,5.9),),3.2,1.1); muro(m,(-9.55,-5.4),(-6.45,-5.4),8.2); pano(m,ret(4.5,-3,6.55,9.3),[],BR,z=-5.4,E=.2)
def _ala(m):
    """casa dos frades em volta do claustro do norte, com a ala comprida virada para a rua"""
    H=9.3; S=2.5; F=((4.0,5.5),(6.95,8.4)); q,L=tre(m,(6.5,-5.4),(29.3,-5.6))
    with q:
        V=[vao(x,1.0,a,b,'r','v',em=0) for x in np.arange(-L/2+1.5,L/2-7.,2.75) for a,b in F]+[vao(x,1.0,1.2,2.7,'r','v',em=0) for x in np.arange(-L/2+1.5,L/2-7.,5.5)]+[vao(x,1.25,a,b,'r','v',em=0) for x in(L/2-5.2,L/2-2.1) for a,b in((.15,2.75),(3.55,5.95),(6.95,8.4))]; pano(m,ret(-L/2,-3,L/2,H),V,BR,E=.36,fo=VD,em=0,peit=False); [leve(m,v,0.,PE,.19) for v in V]; bl(m,PD,-L/2,L/2,-3,.7,0,.06,cor(PE,1.1),'xXYZ'); varre(m,PA,[(-L/2,H-.3),(L/2,H-.3)],C2,BR,0.); bl(m,PD,L/2-.5,L/2,-1,H-.3,0,.07,PE,'xXZ'); telhas_borda(m,-L/2,L/2+.4,H-.14,.44,TL,cai=.14)
    q,L=tre(m,(29.3,-5.6),(29.3,-39.))
    with q: telhas_borda(m,-L/2-.4,L/2+.4,H-.14,.44,TL,passo=.28,cai=.14)
    muro(m,(29.3,-5.6),(29.3,-39.),H,((1.0,2.3),(4.0,5.3),(6.95,8.2)),2.9,.95,AM,prim=1.6,fundo=False); muro(m,(29.3,-39.),(4.6,-39.),H,((1.,2.4),(4.0,5.4),(6.95,8.3)),3.2,1.,AM)
    for a,b in(((18.2,-17.5),(4.6,-17.5)),((4.6,-27.4),(18.2,-27.4)),((18.2,-27.4),(18.2,-17.5))):
        muro(m,a,b,H,((4.0,5.4),(6.95,8.3)),3.2,1.); q,L=tre(m,a,b)
        with q: n=int(L/3.2); [(rel(m,MD,Polygon([(x-1.1,0),(x+1.1,0)]+arc(x,2.0,1.1,0,180,6)),0,.03,'#2a2622'),bl(m,PD,x-1.78,x-1.42,-1,2.2,0,.12,PE,'xXYZ')) for x in(np.arange(n)-(n-1)/2)*L/n]
    with m.com(rotY(PI/2)): quatro_aguas(m,5.4,17.5,0.,29.3,H+.02,S,TL,.42,tac=(0.,5.55)); quatro_aguas(m,27.4,39.,0.,23.75,H+.02,S,TL,.42)
    quatro_aguas(m,18.2,29.3,-39.,-11.45,H+.02,S,TL,.42,tac=(5.8,0.))
# ------------------------------------------------------------------ casa e igreja da Ordem Terceira
def _casa(m):
    """casa dos terceiros: arcos de grade e letreiros de pedra embaixo, sacada corrida em cima, platibanda"""
    a,b=(-24.8,17.3),(-9.2,12.5); H=10.2; q,L=tre(m,a,b)
    with q:
        p=(L-.9)/5; xs=[-L/2+.45+p*(i+.5) for i in range(5)]; V=[vao(x,1.3 if i<4 else 1.5,.95 if i<4 else .14,3.72,'c','n',porta=i==4,em=0) for i,x in enumerate(xs)]+[vao(x,1.25,5.3,8.1,'r','n',em=0) for x in xs]; pano(m,ret(-L/2,-3,L/2,H),V,BR,E=.42,em=0,peit=False)
        for i,v in enumerate(V):
            c=v['c']; x=v['x']
            if i<5: aro(m,v,0.,.24 if i<4 else .34,'#c9b894',PD,.12); vidro(m,c,-.34,2,4) if i<4 else folha(m,c,-.34,VE,1.,2,5); bl(m,PD,x-.78,x+.78,4.3,4.86,0,.1,cor(PE,.95),'xXYyZ'); i<4 and (barras(m,x-.62,x+.62,.95,3.66,-.12,FE,.15,.02,(.02,.4,.72),poly=c),bl(m,PD,x-.9,x+.9,.78,.95,0,.16,'#c9b894','xXYyZ'))
            else: vidro(m,c,-.32,2,5,VD); [bl(m,MD,x+e-.04,x+e+.04,5.3,8.1,-.32,-.22,VD,'xXZ') for e in(-.58,0,.58)]; leve(m,v,0.,'#cfc3ad',.2,MO); bl(m,MO,x-1.0,x+1.0,8.62,8.78,0,.26,'#d8cdb9','xXYyZ')
        bl(m,MO,-L/2+.25,L/2-.4,5.08,5.27,0,.82,'#cfc3ad','xXYyZ'); varre(m,MO,[(-L/2,4.9),(L/2,4.9)],C2,'#d8cdb9',0.); barras(m,-L/2+.3,L/2-.45,5.27,6.3,.76,FE,.17,.022,(.02,.5,1.))
        for s in(-L/2+.3,L/2-.45): m.tubo('ferro',[(s,6.3,0),(s,6.3,.76)],.03,FE,5); [m.tubo('ferro',[(s,5.27,d),(s,6.3,d)],.014,FE,4,False) for d in(.15,.35,.55)]
        xd=xs[4]; [bl(m,PD,u,v,-3,.8,0,.09,cor(PE,1.12),'xXYZ') for u,v in((-L/2,xd-1.12),(xd+1.12,L/2))]; bl(m,PD,xd-1.3,xd+1.3,-1,.14,0,.4,cor(PE,1.12),'xXYZ'); [bl(m,PA,min(e,e+d),max(e,e+d),.8,9.5,0,.08,BR,'xXZ') for e,d in((-L/2,.42),(L/2,-.42))]; varre(m,MO,[(-L/2,9.55),(L/2,9.55)],esc(C1,1.15),BR,0.); pano(m,ret(-L/2,10.1,L/2,10.75),[],BR,z=.02,E=.3); costas(m,PA,ret(-L/2,10.1,L/2,10.75),-.28,BR); bl(m,MO,-L/2-.05,L/2+.05,10.75,10.92,-.34,.1,BR,'xXYyzZ'); [garrafa(m,e,10.92,-.12,1.6,.28,PE) for e in(-L/2+.3,L/2-.3)]
    n=np.array([b[1]-a[1],a[0]-b[0]])/L; D=6.6; g=.33; P=Polygon([a,(-9.45,12.3),(-9.45,.1),(-27.6,.7),(-25.5,14.2)]); F=Polygon([a,b,tuple(np.array(b)+n*D),tuple(np.array(a)+n*D)]).buffer(.01).union(Polygon([a,tuple(np.array(a)+n*D),(a[0]-9,a[1]+9)])); agua(m,P.intersection(F),(a[0],9.75,a[1]),tuple(g*n),TL); agua(m,P.difference(F),(a[0],9.75+2*g*D,a[1]),tuple(-g*n),TL)      # telhado escondido pela platibanda
    q,L=tre(m,b,(-9.6,-5.4))
    with q:
        pano(m,ret(-L/2,-3,L/2,H),[],BR,E=.3); pano(m,ret(-L/2,10.1,L/2-5.,10.75),[],BR,z=.02,E=.3); costas(m,PA,ret(-L/2,10.1,L/2-5.,10.75),-.28,BR); bl(m,MO,-L/2,L/2-5.,10.75,10.92,-.34,.1,BR,'xXYyzZ'); varre(m,MO,[(-L/2,9.55),(L/2,9.55)],esc(C1,1.15),BR,0.); varre(m,MO,[(-L/2,4.9),(-L/2+7.5,4.9)],esc(C2,1.3),PS,0.); varre(m,MO,[(-L/2,4.2),(-L/2+7.5,4.2)],C2,PS,0.); bl(m,PD,-L/2,L/2,-3,.8,0,.07,cor(PE,1.12),'xXYZ')
        for x in(-1.5,3.5): c=ret(x-.55,5.6,x+.55,7.5); rel(m,PD,c.buffer(.2,join_style='mitre').difference(c),-.01,.12,PS); rel(m,MD,c,0,.03,'#39413a'); _sobreverga(m,x,1.3,7.75,0.,PS)
    muro(m,(-25.5,14.2),a,10.2); muro(m,(-14.,-.2),(-27.6,.4),9.75,((3.9,5.9),),3.2,1.1); muro(m,(-9.6,-.2),(-14,-.2),9.75)
def _terceiros(m):
    """igreja da Ordem Terceira: cinco tramos, portada de frontão partido, sacadas de ferro e frontão de curvas"""
    q,L=tre(m,(-43.4,15.1),(-25.5,14.1)); cl='#e4dfd4'; H=10.2
    with q:
        V=[vao(0,1.9,.3,3.6,'r','n',porta=True,em=0),vao(-2.75,1.15,.3,2.9,'a','n',porta=True,em=0),vao(2.75,1.15,.3,2.9,'a','n',porta=True,em=0),vao(0,1.45,5.5,8.2,'a','n',em=0),vao(-2.75,1.2,5.5,7.9,'r','n',em=0),vao(2.75,1.2,5.5,7.9,'r','n',em=0),vao(-6.3,1.0,4.7,6.7,'a','n',em=0),vao(6.3,1.0,4.7,6.7,'a','n',em=0),vao(-6.3,1.1,.3,2.7,'a','n',porta=True,em=0),vao(6.3,1.1,.3,2.7,'a','n',porta=True,em=0)]; pano(m,ret(-L/2,-3,L/2,H),V,cl,E=.42,em=0,peit=False)
        for v in V:
            x=v['x']; c=v['c']; y0,y1=v['a'],v['b']; w=v['w']; aro(m,v,0.,.22,MP,MO,.13,False)
            if v.get('porta'): folha(m,c,-.32,VE,1.,2,5)
            else: vidro(m,c,-.3,4,6,'#4a7f8c'); [bl(m,MD,x+e-.045,x+e+.045,y0,y1-.1,-.3,-.2,VD,'xXZ') for e in(-w/2+.05,0,w/2-.05)]; bl(m,MO,x-w/2-.45,x+w/2+.45,y0-.2,y0-.02,0,.62,MP,'xXYyZ'); barras(m,x-w/2-.4,x+w/2+.4,y0-.02,y0+.95,.56,FE,.15,.02,(.02,.5,1.)); [m.tubo('ferro',[(x+e*(w/2+.4),y0+.95,0),(x+e*(w/2+.4),y0+.95,.56)],.025,FE,4) for e in(-1,1)]
            k=w+.7; h=y1+.35; varre(m,MO,[(x-k/2,h),(x-k/2+.25,h+.1),(x-.3,h+.42),(x,h+.5),(x+.3,h+.42),(x+k/2-.25,h+.1),(x+k/2,h)],[(0,0),(.2,.02),(.26,.14),(0,.2)],MP,0.)
        for s in(-1,1): bl(m,MO,min(s*1.25,s*1.62),max(s*1.25,s*1.62),.3,3.95,0,.3,MP,'xXZ'); rolo(m,s*1.45,4.25,.3,0.,.34,MP); varre(m,MO,curva([(s*1.75,4.05),(s*1.35,4.5),(s*.8,4.75),(s*.45,4.6)][::s] if s<0 else [(.45,4.6),(.8,4.75),(1.35,4.5),(1.75,4.05)],3),[(0,0),(.34,.02),(.4,.16),(0,.24)],MP,0.)
        rel(m,MO,Polygon([(-.35,4.2),(.35,4.2),(.45,4.8),(0,5.2),(-.45,4.8)]),0,.22,MP)
        for x,w in((-8.5,.75),(-4.25,.75),(4.25,.75),(8.5,.75)): bl(m,MO,x-w/2,x+w/2,.9,9.7,0,.16,MP,'xXZ'); bl(m,MO,x-w/2-.1,x+w/2+.1,-.5,.95,0,.26,cor(MP,.9),'xXYZ'); bl(m,MO,x-w/2-.1,x+w/2+.1,9.3,9.55,0,.26,cor(MP,1.06),'xXYyZ')
        varre(m,MO,[(-L/2,9.95),(L/2,9.95)],esc(C1,1.45),MP,0.); bl(m,PD,-L/2,L/2,-3,.7,0,.1,PE,'xXYZ'); bl(m,PD,-4.,4.,-1,.3,.1,1.1,'#a99a88','xXYZ'); bl(m,PD,-4.3,4.3,-1,.24,1.1,1.5,'#a99a88','xXYZ')
        D=curva([(4.7,10.75),(4.6,11.6),(3.75,12.15),(3.0,12.6),(2.65,13.5),(2.75,14.2),(2.0,14.85),(1.0,15.2),(0,15.5)],3); g=Polygon([(x,y) for x,y in D]+[(-x,y) for x,y in D[::-1]]).buffer(0); rel(m,PA,g,-.45,0,cl); costas(m,PA,g,-.45,cl); rel(m,MO,g.difference(g.buffer(-.24)),0,.14,MP); varre(m,MO,[(-x,y) for x,y in D]+[(x,y) for x,y in D[::-1]][1:],[(-.5,0),(.18,.02),(.26,.16),(-.5,.22)],MP,0.); [(rolo(m,s*3.75,11.45,.55,0.,.24,MP),rolo(m,s*2.1,14.1,.45,0.,.24,MP),garrafa(m,s*8.4,10.8,-.2,2.3,.33,PE),garrafa(m,s*5.3,10.8,-.2,2.0,.3,PE)) for s in(-1,1)]
        o=Point(0,12.9).buffer(.6,4); rel(m,MO,o.buffer(.22,4).difference(o),0,.16,MP); rel(m,MD,o,0,.04,'#39413a'); cruzeta(m,0,15.5,-.2,1.9,1.1,.18,PE,.66)
    muro(m,(-27.6,0.5),(-27.6,-16.),9.9,((7.,8.6),),4.,1.2); muro(m,(-43.3,-16.),(-43.3,15.),9.9,((1.2,3.2),(7.,8.6)),4.4,1.2); muro(m,(-27.6,-16.),(-43.3,-16.),9.9); quatro_aguas(m,-43.3,-27.6,-16.,14.4,9.92,4.1,TL,.35,oit=BR)
    agua(m,Polygon([(-27.7,0.),(-24.7,0.),(-24.7,14.3),(-27.7,14.3)]),(-27.7,10.05,0),(-.05,0),TL)
    muro(m,(-31.,-26.3),(-41.3,-26.3),8.6,((1.2,3.2),(5.4,7.2)),3.4,1.2); muro(m,(-41.3,-26.3),(-41.3,-16.),8.6,((5.4,7.2),),4.,1.2); muro(m,(-31.,-16.),(-31.,-26.3),8.6); quatro_aguas(m,-41.3,-31.,-26.3,-15.9,8.62,3.1,TL,.35,tac=(5.,0.))
    muro(m,(-27.6,-13.3),(-14.,-13.3),7.,((3.9,5.9),),3.2,1.1); muro(m,(-10.6,-29.4),(-31.,-29.4),7.,((1.2,3.0),(4.2,5.9)),3.4,1.1); muro(m,(-31.,-29.4),(-31.,-26.3),7.)
    with m.com(rotY(PI/2)): quatro_aguas(m,13.3,29.4,-31.,-13.9,7.02,3.3,TL,.35,mat_oit=PA,oit=BR)
# ------------------------------------------------------------------ adros e muros da rua
def _grade(m,a,b,portao=None):
    """mureta branca, pilaretes e grade de ferro com lanças; portao=(x0,x1) abre a mureta"""
    q,L=tre(m,a,b)
    with q:
        g=[(-L/2,L/2)] if not portao else [(-L/2,portao[0]),(portao[1],L/2)]
        for x0,x1 in g: bl(m,PA,x0,x1,-1,1.05,-.17,.17,BR,'xXzZ'); bl(m,MO,x0-.04,x1+.04,1.05,1.18,-.22,.22,cor(BR,.94),'xXYyzZ'); barras(m,x0+.1,x1-.1,1.18,2.75,0.,FE,.19,.022,(.03,.84)); [m.torno('ferro',[(.07,0),(.07,1.75),(.14,1.82),(.05,2.0),(0,2.25)],(x,1.18,0),FE,6) for x in np.linspace(x0+.15,x1-.15,max(2,round((x1-x0)/3.))) ]
        if portao: x0,x1=portao; bl(m,PD,x0,x1,-1,.18,-.3,.3,'#a99a88','xXYzZ'); barras(m,x0,x1,.2,2.95,0.,FE,.15,.024,(.02,.35,.84,1.)); m.tubo('ferro',[(x,y,0) for x,y in arco((x0+x1)/2,x1-x0,2.95,.55,9)],.04,FE,5); [bl(m,PD,x-.2,x+.2,-1,1.18,-.22,.22,PE,'xXYzZ') for x in(x0-.2,x1+.2)]
def _adros(m):
    [m.chapa(PD,Polygon(P),.18,'#b3a594') for P in([(-9.5,-5.4),(-6.5,-5.4),(-6.5,0),(6.5,0),(6.5,6.6),(-9.2,12.3)],[(-43.3,15.),(-25.5,14.2),(-24.9,17.1),(-41.6,21.9)])]; _grade(m,(-9.2,12.4),(6.6,6.7),(-1.7,1.9)); _grade(m,(-41.4,21.9),(-24.9,17.2),(-1.9,1.9))
    for fora in(0,1):      # muro do adro, com o alto em volutas
        q,L=tre(m,*(((7.2,6.7),(7.2,0.)) if fora else ((6.5,0.),(6.5,6.7))))
        with q: g=Polygon([(-L/2,-3),(L/2,-3)]+([(L/2,6.5),(L/2-1.2,6.3),(L/2-2.6,5.4),(-L/2,4.5)] if not fora else [(L/2,4.5),(-L/2+2.6,5.4),(-L/2+1.2,6.3),(-L/2,6.5)])); rel(m,PA,g,-.35,0,BR); P=[(-L/2,4.5),(L/2-2.6,5.4),(L/2-1.2,6.3),(L/2,6.5)] if not fora else [(-L/2,6.5),(-L/2+1.2,6.3),(-L/2+2.6,5.4),(L/2,4.5)]; varre(m,MO,P,[(-.35,0),(.1,.02),(.16,.14),(-.35,.2)],PS,0.); varre(m,MO,[(a,b-.75) for a,b in P],[(0,0),(.1,.04),(.1,.14),(0,.18)],PS,0.)
    with m.com(t=(6.85,0,6.7)): bl(m,PA,-.35,.35,-3,6.5,-.1,.0,BR,'Z'); bl(m,MO,-.45,.45,6.5,6.68,-.5,.1,PS,'xXYyzZ')
    q,L=tre(m,(7.2,6.5),(29.7,-3.5))      # muro alto do jardim dos frades
    with q: bl(m,PA,-L/2,L/2,-3,3.0,-.3,0,BR,'xXzZ'); bl(m,MO,-L/2,L/2,3.0,3.14,-.36,.06,cor(BR,.9),'xXYyzZ'); barras(m,-L/2+.1,L/2-.1,3.14,3.5,-.15,FE,.3,.016,(.3,))
    muro(m,(29.3,-3.5),(29.3,-5.6),3.14); z=5.6      # cruzeiro de pedra diante da porta
    for h0,h1,w in((-.5,.35,1.9),(.35,.6,1.5),(.6,1.75,1.0),(1.75,1.95,1.3)): bl(m,PD,-.2-w/2,-.2+w/2,h0,h1,z-w/2,z+w/2,PE,'xXYyzZ')
    m.torno(PD,[(.3,0),(.32,.15),(.2,.3),(.17,2.6),(.28,2.75),(.28,2.9)],(-.2,1.95,z),PE,8); cruzeta(m,-.2,4.85,z,1.5,.95,.17,PS,.64)
def ergue(m):
    _galile(m); _frente(m); _torre(m); _nave(m); _ala(m); _casa(m); _terceiros(m); _adros(m)
