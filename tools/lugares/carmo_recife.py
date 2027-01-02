"""Basílica do Carmo do Recife com o convento ao lado, num modelo só: contorno do mapa e fotos de rua do pátio, retificadas no plano da fachada com a escala presa à largura do mapa (29,2 m).
Das fotos: toda a frente (cornija a 16,1 m, blocos a 24,1 m, sineira até 32 m, frontão de volutas a 31 m, cruz a 35 m, ponta da torre a 46,6 m), vãos, nichos, brasão, e as três fileiras de janelinhas do convento, com beiral a 13,4 m.
Estimados: nave, corredores e capela-mor atrás da frente, lado norte do convento, claustro e alas dos fundos; a torre tem na lateral o mesmo desenho da frente."""
import math, numpy as np, shapely.affinity as af
from shapely.geometry import Polygon, Point, LineString, box
from malha import *
from casario import X, Y, Z, MO, folha, barras, rasas, telhas_borda
from marcos_olinda import vao, ret, pano, lado
from igrejas_olinda import PD, RB, PA, MD, C1, C2, esc, uni, arc, arco, rel, costas, bl, cantaria, degraus_caixa, varre, cornija, voluta, facetado, pinhao, garrafa, agua, curva, simet
from pedro_clerigos import rinca, rolo, leve, faces, face, sinos, quatro_aguas, meia_agua, flanco, santo
NOME='Basílica do Carmo'; TEXTO='Basílica barroca da padroeira do Recife, com o convento carmelita ao lado.'
LUGAR=(-8.065997,-34.879762); OLHA=84.1
BR='#efe9dc'; PE='#b8a58f'; PM='#85776a'; PS='#52483f'; PN='#a98c76'; OU='#ad9062'; MA='#3e3a33'; TL='#dfa586'; PI=math.pi
XT,LT,DT=11.25,7.0,7.0; A=XT-LT/2; ZC=-.22      # eixo, frente e fundo dos blocos das pontas; meia largura e recuo do corpo do meio
ZP=ZC-.05
def esp_(g,s): return g if s>0 else af.scale(g,-1,1,origin=(0,0))
def oculo(m,w,x,y,rx,ry,z,e,col,parede=BR,E=.45,grade=True):
    """parede w com um óculo aberto de verdade: fundo escuro, grade e aro de pedra; devolve o furo"""
    o=af.scale(Point(x,y).buffer(1,5),rx,ry); rel(m,PA,w.difference(o),z-E,z,parede); m.quad(MD,(x-rx,y-ry,z-E+.02),(x+rx,y-ry,z-E+.02),(x+rx,y+ry,z-E+.02),(x-rx,y+ry,z-E+.02),'#1a1815')
    rel(m,PD,af.scale(Point(x,y).buffer(1,5),rx+e,ry+e).difference(o),z-.02,z+.13,col)
    if grade: barras(m,x-rx,x+rx,y-ry,y+ry,z-.2,'#4a453d',.2,.03,(.5,),poly=o)
    return o
def pilar(m,xc,w,z,y0,y1,col,sem,e=.16,pede=True,cap=PS,var=.07):
    """pilastra de cantaria com pedestal, base, gola e capitel"""
    x0,x1=xc-w/2,xc+w/2; y=y0
    if pede: bl(m,PD,x0-.14,x1+.14,-3.,1.05,z-.02,z+e+.16,cor(col,.92),'xXYZ'); y=degraus_caixa(m,x0,x1,1.05,z-.02,z+e,col,[(.14,.12),(.12,.06)],faces='xXYZ')
    cantaria(m,x0,x1,y,y1-.95,z-.02,z+e,col,.9,sem,var,faces='xXZ'); degraus_caixa(m,x0,x1,y1-.95,z-.02,z+e,cap if cap else col,[(.10,.07),(.35,0),(.12,.06),(.16,.12),(.22,.17)])
# ------------------------------------------------------------------ blocos das pontas e torre
def _bloco(m,s):
    """bloco de uma ponta até os 24,1 m: arco com portão, janela de sacada, cornija grande e o andar do óculo"""
    x=s*XT; z=-DT/2; fora=1 if s>0 else 3
    for f in faces(m,x,z,LT,DT):
        k,W=f[:2]
        with face(f):
            if k in(0,fora):
                v=vao(0,1.55,9.3,13.05,'a','vg',em=0); J=[v]+([vao(0,3.15,.04,5.85,'c','n',porta=True,em=0)] if k==0 else [vao(0,1.3,3.6,5.9,'a','v',em=0)]); pano(m,ret(-W/2+.5,-3,W/2-.5,14.95),J,BR,z=-.14,E=.5,fo=MA,em=0,peit=False); janelao(m,v,-.14)
                if k==0:
                    c=J[1]['c']; m.quad(MD,(-1.7,-.1,-.62),(1.7,-.1,-.62),(1.7,6.,-.62),(-1.7,6.,-.62),'#1c1a17'); barras(m,-1.57,1.57,.05,5.8,-.36,'#2b2e2e',.17,.024,(.02,.36,.66),poly=c); m.caixa('ferro',(0,2.,-.36),(.07,4.1,.07),'#2b2e2e',faces='xXZ'); r=c.buffer(.42).difference(uni(c,box(-9,-9,9,.0))); rel(m,PD,r,-.15,-.02,PE); rel(m,PD,c.buffer(.16).difference(uni(c,box(-9,-9,9,.0))),-.05,.05,cor(PE,1.08))
                    for t in(-1,1): bl(m,PD,min(t*1.55,t*2.12),max(t*1.55,t*2.12),4.02,4.28,-.15,.16,cor(PE,1.05)); bl(m,PD,min(t*1.55,t*2.08),max(t*1.55,t*2.08),0,.5,-.15,.06,PE,'xXYZ')
                else: leve(m,J[1],-.14,PM)
                for t in(-1,1): pilar(m,t*(W/2-.62),1.24,-.14,0,14.95,PE,int(s*5+k*3+t+30))
            # andar do óculo
            oculo(m,ret(-W/2+.5,16.05 if k!=2 else 15.,W/2-.5,23.7),0,19.55,.86,.86,-.14,.30,PM); [pilar(m,t*(W/2-.55),1.0,-.14,16.1,23.75,PM,int(s*7+k*3+t+70),.15,False,PS,.13) for t in(-1,1)]; [bl(m,PD,min(t*(W/2+.03),t*(W/2-1.12)),max(t*(W/2+.03),t*(W/2-1.12)),16.1,17.0,-.14,.10,PM,'xXYZ') for t in(-1,1)]
    x0,x1=x-LT/2,x+LT/2; bl(m,PD,x0-.02,x1+.02,14.9,15.3,-DT,.04,PM,'xXZzy'); cornija(m,PD,x0,x1,-DT,0.,15.28,esc(C1,1.42),PS); m.chapa(PD,box(x0,-DT,x1,0),16.1,PS); bl(m,PD,x0+.02,x1-.02,23.5,23.72,-DT+.02,-.02,PM,'xXZzy'); cornija(m,PD,x0,x1,-DT,0.,23.68,esc(C2,1.6),PS); m.chapa(PD,box(x0,-DT,x1,0),24.11,cor(PS,1.1))
def janelao(m,v,z,ferro=True):
    """janela de sacada: guarnição escura, verga de rolos e concha, guarda-corpo de ferro"""
    c=v['c']; x0,y0,x1,y1=c.bounds; x=(x0+x1)/2; e=.36; b=box(-99,-99,99,y0); rel(m,PD,c.buffer(e,join_style='mitre',mitre_limit=1.6).difference(uni(c,b)),z-.01,z+.12,PM); rel(m,PD,c.buffer(.12,join_style='mitre').difference(uni(c,b)),z,z+.18,cor(PM,1.15))
    L=[(x0-.78,y1+.62),(x0-.56,y1+.32),(x0-.2,y1+.30)]+arco(x,x1-x0+.2,y1+.34,.30,7)+[(x1+.2,y1+.30),(x1+.56,y1+.32),(x1+.78,y1+.62)]; varre(m,PD,L,[(0,-.16),(.16,-.16),(.20,-.02),(.38,.10),(.38,.18),(0,.26)],PS,z)
    for s in(-1,1): rolo(m,x+s*(x1-x0)*.5+s*.66,y1+.86,.17,z,.26,PS); rel(m,PD,Polygon([(x+s*(x1-x0)/2+s*.1,y0+.1),(x+s*(x1-x0)/2+s*.1,y1-.1),(x+s*(x1-x0)/2+s*.24,y1-.1),(x+s*(x1-x0)/2+s*.24,y0+.1)]),z+.1,z+.16,cor(PM,.9))
    rel(m,PD,Polygon([(x-.34,y1+.72),(x+.34,y1+.72)]+arc(x,y1+.92,.38,0,180,7)),z-.01,z+.24,PS); m.esfera(PD,(x,y1+1.42,z+.1),.12,PS,6,4)
    if ferro: barras(m,x0-.05,x1+.05,y0+.02,y0+.92,z+.14,'#2b2e2e',.13,.018,(0.,.12,1.))
    bl(m,PD,x0-e-.18,x1+e+.18,y0-.24,y0-.02,z-.02,z+.36,PM,'xXYyZ')
def _campanario(m):
    """sineira, andar do óculo oval e o bulbo"""
    x,z=-XT,-DT/2; W0=LT-.3; q=box(-9,0,9,26.02)
    for f in faces(m,x,z,W0,W0):
        k,W=f[:2]
        with face(f):
            v=vao(0,1.55,26.05,30.05,'c','n',em=0); w=ret(-W/2+.4,24.05,W/2-.4,30.5); pano(m,w,[v],BR,z=-.14,E=.5,em=0); costas(m,PA,w.difference(v['c']),-.64,'#cbc4b4'); rel(m,PD,v['c'].buffer(.34).difference(uni(v['c'],q)),-.15,0,PS); rel(m,PD,v['c'].buffer(.12).difference(uni(v['c'],q)),-.05,.07,PM)
            bl(m,PD,-1.42,1.42,25.84,26.05,-.15,.24,PS); rel(m,PA,Polygon([(-1.2,25.84),(-1.3,25.0),(1.3,25.0),(1.2,25.84)][::-1]),-.15,-.02,cor(BR,.93)); [bl(m,PD,min(t*.78,t*1.2),max(t*.78,t*1.2),28.7,28.92,-.15,.1,PS) for t in(-1,1)]
            for t in(-1,1): pilar(m,t*(W/2-.44),.9,-.14,24.1,30.5,PS,int(k*3+t+120),.17,False,cor(PS,.9),.12)
            # pedestal e andar de cima
            with m.com(t=(0,0,-.35)): a=W/2-.35; rel(m,PD,box(-a,32.,a,33.55),-.4,0,PS); rel(m,RB,box(-1.2,32.15,1.2,33.05),-.01,.06,BR); bl(m,PD,-a-.06,a+.06,33.4,33.62,-.4,.12,cor(PS,.88))
            with m.com(t=(0,0,-.95)):
                g=simet(curva([(2.55,33.5),(2.42,34.0),(2.02,34.7),(1.95,35.5),(2.05,36.3),(2.25,37.0)],2)); i=simet(curva([(1.5,33.75),(1.32,34.4),(1.22,35.2),(1.24,35.9),(1.0,36.5),(.55,36.85),(0,36.95)],2)); o=oculo(m,g,0,35.35,.48,.84,0.,.17,PS,PS,.5,False); rel(m,RB,i.difference(o.buffer(.16)),-.01,.07,BR); varre(m,PD,curva([(-2.3,36.85),(-1.5,36.85),(-.8,37.15),(0,37.3),(.8,37.15),(1.5,36.85),(2.3,36.85)],2),[(0,0),(.1,0),(.14,.12),(.34,.26),(.34,.38),(0,.46)],cor(PS,.9),0.)
                for t in(-1,1): rolo(m,t*2.2,34.05,.34,-.2,.28,PS)
            with m.com(t=(0,0,-1.5)): rel(m,PD,simet(curva([(2.0,37.3),(1.8,37.9),(1.5,38.7),(1.42,39.5),(1.5,40.0)],2)),-.5,0,cor(PS,1.15)); rel(m,RB,simet([(1.0,37.9),(.8,38.9),(.75,39.5)]),-.01,.05,cor(BR,.9))
    x0,x1,zt,zf=x-W0/2,x+W0/2,z-W0/2,z+W0/2; bl(m,PD,x0-.03,x1+.03,30.42,30.85,zt-.03,zf+.03,PM,'xXZzy'); cornija(m,PD,x0,x1,zt,zf,30.8,esc(C1,2.05),cor(PS,.9)); m.chapa(PD,box(x0,zt,x1,zf),31.99,PS); m.chapa(PD,box(x0+.4,zt+.4,x1-.4,zf-.4),33.56,PS); m.chapa(PD,box(x-2.3,z-2.3,x+2.3,z+2.3),37.3,PS); m.chapa(MD,box(x0+.4,zt+.4,x1-.4,zf-.4),24.2,'#6d5f50'); m.chapa(PA,box(x0+.4,zt+.4,x1-.4,zf-.4),30.4,'#a9a292',baixo=True)
    sinos(m,x,29.4,z+1.5,.62,W0-1.3); sinos(m,x,29.4,z-1.5,.55,W0-1.3)
    for a in(-1,1):
        for b in(-1,1): X0,Z0=x+a*(W0/2-.42),z+b*(W0/2-.42); bl(m,PD,X0-.36,X0+.36,33.5,33.95,Z0-.36,Z0+.36,PS,'xXYzZ'); pinhao(m,X0,33.95,Z0,3.3,.40,cor(PS,.9),n=7); bl(m,PD,x+a*1.95-.24,x+a*1.95+.24,37.3,37.75,z+b*1.95-.24,z+b*1.95+.24,PS,'xXYzZ'); pinhao(m,x+a*1.95,37.75,z+b*1.95,2.3,.24,cor(PS,.9),n=6)
    c=(x,0,z); facetado(m,PD,[(1.62,39.95),(1.78,40.1),(1.78,40.28),(1.5,40.36)],c,cor(PS,1.1),8,duro=15); facetado(m,RB,[(1.42,40.34),(1.55,40.7),(1.58,41.2),(1.46,41.8),(1.2,42.35),(.92,42.75),(.84,43.0)],c,'#8f8d85',8,duro=40,nervo=.07,nc='#b9b5aa'); facetado(m,PD,[(.84,42.98),(1.04,43.14),(1.04,43.3),(.62,43.42),(.5,43.5)],c,PS,8,duro=15); facetado(m,RB,[(.46,43.46),(.58,43.75),(.56,44.1),(.36,44.5),(.16,44.75)],c,'#a29f95',8,duro=40,nervo=.04,nc='#c2beb3')
    m.torno(PD,[(.16,44.7),(.22,44.85),(.12,45.0),(.10,45.3),(.21,45.5),(.20,45.65),(.08,45.85),(.06,46.3),(0,46.6)],c,'#3d3731',8)
# ------------------------------------------------------------------ corpo do meio
def portal(m,v,z,e,y,fl,w,k,col=PE):
    """porta de pedra: ombreiras largas com almofada comprida, verga curva e cornija"""
    c=v['c']; x0,y0,x1,y1=c.bounds; x=(x0+x1)/2; b=box(-99,-99,99,0); g=uni(c.buffer(e,join_style='mitre',mitre_limit=1.5),Polygon([(x-w/2+.2,y1-.25),(x+w/2-.2,y1-.25)]+arco(x,w-.4,y+.05,fl)[::-1])).difference(uni(c,b)); rel(m,PD,g,z-.01,z+.16,col); rel(m,PD,c.buffer(.16,join_style='mitre').difference(uni(c,b)),z,z+.24,cor(col,1.08)); varre(m,PD,arco(x,w,y,fl),esc(C1,k),PM,z+.05)
    for s in(-1,1): h=x1-x0; q=s*(h/2+e*.66); rel(m,PD,rinca(x+q-e*.17,x+q+e*.17,1.2,y1-.5,.08),z+.15,z+.21,cor(col,.9)); bl(m,PD,min(x+s*h/2,x+s*(h/2+e+.1)),max(x+s*h/2,x+s*(h/2+e+.1)),-3,.75,z-.01,z+.3,cor(col,.94),'xXYZ'); rolo(m,x+s*(h/2+e+.02),y1-.1,.24,z,.26,PM); m.tubo(PD,[(x+s*(h/2+e+.08),y1-.35,z+.1),(x+s*(h/2+e+.14),y1-1.1,z+.1),(x+s*(h/2+e),y1-1.9,z+.08)],[.13,.1,.05],PM,5)
    yb=y1*.73; zf=z-.22; folha(m,c.intersection(box(-99,0,99,yb)),zf,MA,1.,2,4); folha(m,c.intersection(box(-99,yb,99,99)),zf,'#323a40',0.,3,1); bl(m,MD,x0,x1,yb-.07,yb+.07,zf,zf+.1,MA,'yYZ'); bl(m,MD,x-.04,x+.04,0,yb,zf,zf+.07,MA,'xXZ')
def concheado(m,x,z,s,col=PN):
    """ornato de rolos e folhas entre as portas"""
    m.tubo(PD,[(x+s*a,y,z+.08) for a,y in curva([(.05,.95),(-.28,1.35),(-.30,1.9),(.02,2.35),(.28,2.8),(.16,3.3),(0,3.95)],4)],[.15,.15,.14,.13,.13,.12,.12,.11,.11,.10,.10,.09,.09,.08,.08,.07,.07,.06,.06,.05,.05,.04,.04,.03,.02][:25],col,6)
    rolo(m,x,.85,.44,z,.16,col); rolo(m,x+s*.22,2.6,.26,z,.16,cor(col,1.08)); rolo(m,x-s*.18,1.75,.24,z,.16,cor(col,1.08)); rel(m,PD,Polygon([(x-.18,.3),(x+.18,.3),(x+.42,.55),(x-.42,.55)][::-1]),z-.01,z+.16,col); m.esfera(PD,(x+s*.1,3.3,z+.12),(.16,.24,.12),col,6,4)
def nicho(m,x,z):
    """nicho de santo entre as janelas, com colunelos, concha e o postigo gradeado em cima"""
    n=Polygon([(x-.62,9.55),(x+.62,9.55)]+arc(x,11.75,.62,0,180,9)); g=Polygon([(x+a,y) for a,y in curva([(1.05,9.3),(1.02,10.2),(1.16,11.0),(.98,11.7),(1.22,12.2),(.86,12.65),(.52,12.9),(.78,13.2),(.82,13.8),(.5,14.3),(0,14.62)],3)]+[(x-a,y) for a,y in curva([(1.05,9.3),(1.02,10.2),(1.16,11.0),(.98,11.7),(1.22,12.2),(.86,12.65),(.52,12.9),(.78,13.2),(.82,13.8),(.5,14.3),(0,14.62)],3)[::-1]]).buffer(0); o=af.scale(Point(x,13.58).buffer(1,4),.42,.48)
    rel(m,PD,g.difference(uni(n,o)),z-.01,z+.20,PN); rel(m,PD,n,z-.02,z+.02,'#6b574a'); rel(m,PD,o,z-.02,z+.03,'#24201c'); barras(m,x-.42,x+.42,13.1,14.06,z+.1,'#3a3630',.16,.025,(.5,),poly=o)
    for s in(-1,1): m.torno(PD,[(.13,0),(.13,.08),(.09,.14),(.11,.7),(.08,1.7),(.13,1.82),(.13,1.95)],(x+s*.84,9.6,z+.26),cor(PN,1.15),8); rolo(m,x+s*1.0,12.25,.24,z+.1,.18,PN); rolo(m,x+s*.66,13.1,.2,z+.1,.16,PN)
    varre(m,PD,arc(x,11.62,.86,180,0,11,.95),[(0,-.02),(.24,-.02),(.34,.08),(.34,.16),(0,.2)],cor(PN,1.1),z+.1); bl(m,PD,x-1.08,x+1.08,9.28,9.6,z-.02,z+.46,cor(PN,1.05)); rel(m,PD,Polygon(arc(x,14.5,.3,0,180,7)),z,z+.26,PM); m.esfera(PD,(x,14.9,z+.1),.13,PM,6,4); santo(m,x,9.6,z+.24,1.95,'#d9d2c4')
def brasao(m,z,x=0.,y=14.95):
    """escudo carmelita com rolos, anjinhos e coroa, em pedra dourada"""
    R=curva([(0,.1),(.5,.25),(.95,.75),(1.25,1.3),(1.85,1.75),(1.62,2.15),(1.9,2.6),(1.35,2.85),(1.0,2.95),(.5,3.1),(0,3.1)],3); e=Polygon([(x+a,y+b) for a,b in R]+[(x-a,y+b) for a,b in R[::-1]]).buffer(0); rel(m,PD,e,z-.01,z+.16,OU); E=Polygon([(x+a,y+b) for a,b in curva([(0,.55),(.45,.8),(.72,1.35),(.75,2.0),(.6,2.55),(0,2.68),(-.6,2.55),(-.75,2.0),(-.72,1.35),(-.45,.8),(0,.55)],3)]); rel(m,PD,E.difference(E.buffer(-.12)),z+.15,z+.34,cor(OU,1.15)); rel(m,PD,E.buffer(-.1),z+.15,z+.24,'#d3c3a0'); rel(m,PD,Polygon([(x-.48,y+1.2),(x+.48,y+1.2),(x,y+1.95)]),z+.2,z+.30,OU)
    for s in(-1,1): rolo(m,x+s*1.45,y+2.45,.36,z+.1,.2,OU); rolo(m,x+s*1.2,y+1.45,.34,z+.1,.2,OU); rolo(m,x+s*.72,y+.55,.3,z+.1,.2,OU); rolo(m,x+s*.62,y+2.95,.3,z+.1,.22,cor(OU,.9)); m.esfera(PD,(x+s*1.72,y+2.05,z+.25),.15,cor(OU,1.15),6,5); m.tubo(PD,[(x+s*t,y+b,z+.2) for t,b in((.62,3.35),(.92,3.75),(.7,4.15),(.1,4.3))],.10,cor(OU,.72),5)
    bl(m,PD,x-.75,x+.75,y+3.2,y+3.42,z,z+.34,cor(OU,.85)); m.tubo(PD,[(x,y+3.4,z+.3),(x,y+4.3,z+.24)],.08,cor(OU,.72),5); m.esfera(PD,(x,y+4.4,z+.2),.13,cor(OU,.8),6,4); bl(m,PD,x-.03,x+.03,y+4.5,y+4.85,z+.17,z+.23,cor(OU,.7)); bl(m,PD,x-.14,x+.14,y+4.64,y+4.7,z+.17,z+.23,cor(OU,.7))
CURVA=curva([(5.5,16.95),(4.3,17.15),(3.2,17.65),(2.1,18.5),(1.3,19.35),(.95,19.5)],4)      # por onde corre a cornija do frontão, metade direita
def _centro(m):
    z=ZC; W=simet([(A+.05,-3),(A+.05,17.2)]+[(x,y+.25) for x,y in CURVA]); J=[vao(0,2.65,0.,6.1,'a','n',porta=True,em=0)]+[vao(s*5.05,2.2,0.,5.1,'a','n',porta=True,em=0) for s in(-1,1)]+[vao(x,1.6,9.3,13.3,'a','vg',em=0) for x in(-5.05,0,5.05)]; pano(m,W,J,BR,z=z,E=.5,fo=MA,em=0,peit=False)
    portal(m,J[0],z,.72,6.72,.34,5.0,1.1); [portal(m,v,z,.60,5.42,.30,3.95,.98) for v in J[1:3]]; [janelao(m,v,z) for v in J[3:]]; [concheado(m,s*2.55,z,-s) for s in(-1,1)]; [nicho(m,s*2.52,z) for s in(-1,1)]; brasao(m,z); varre(m,PD,[(-6.35,8.98),(6.35,8.98)],[(0,0),(.16,.02),(.22,.12),(.46,.16),(.46,.30),(0,.31)],PM,z); bl(m,PA,-6.3,6.3,8.45,8.98,z-.01,z+.05,cor(BR,.90),'xXyZ')
    for s in(-1,1):      # volta da cornija grande e o dado de onde nasce a curva
        x0,x1=min(s*A,s*5.75),max(s*A,s*5.75); bl(m,PD,x0,x1,14.9,15.3,z-.1,z+.10,PM,'xXZy'); cornija(m,PD,x0,x1,z-.2,z+.06,15.28,esc(C1,1.42),PS,'fde'); m.chapa(PD,box(x0,z-.2,x1,z+.06),16.1,PS); bl(m,PD,x0,x1,16.1,17.0,z-.1,z+.12,PM,'xXZ')
    P=[(-A,16.95)]+[(-x,y) for x,y in CURVA]+CURVA[::-1]+[(A,16.95)]; varre(m,PD,P,[(0,0),(.14,0),(.14,.34),(.20,.38),(.20,.80),(.34,.92),(.34,1.08),(.66,1.38),(.66,1.60),(-.6,1.78)],PS,z)
    frontao(m,z-.12)
def frontao(m,z):
    """frontão de volutas: fundo branco, rolos de pedra escura em três andares, nicho da padroeira, medalhão, pináculos e cruz"""
    S=curva([(7.62,18.7),(7.72,20.3),(7.5,21.9),(6.95,23.05),(6.2,23.62),(5.4,23.8),(4.75,23.5),(4.42,23.2)],3)+curva([(4.32,23.6),(4.38,24.4),(4.48,25.15)],2)+[(4.5,25.5),(2.55,25.5)]+curva([(2.5,25.95),(2.2,26.4),(2.02,27.0),(2.08,27.7),(2.48,28.1),(2.5,28.7),(2.1,29.1),(2.3,29.5)],3)+curva([(2.2,30.05),(1.4,30.5),(0,30.75)],3); g=simet([(7.62,18.3)]+S); b=simet([(7.7,0),(7.7,18.75)]+[(x,y+1.78) for x,y in CURVA]); g=g.difference(b.buffer(-.15)).buffer(0); rel(m,RB,g,z-.7,z,BR); costas(m,PD,g,z-.7,'#8b8375'); q=simet
    P1=curva([(1.32,29.6),(1.34,28.4),(1.32,27.2),(1.45,26.2),(1.85,25.2),(2.15,24.2),(2.45,23.3),(3.1,22.6),(4.1,22.2),(5.1,22.15),(5.75,22.45),(6.0,22.95)],3)
    for s in(-1,1):
        C=Point(5.62,20.35); D1=Polygon(P1+[(6.0,40),(1.32,40)]).intersection(g); D2=Polygon(curva([(1.72,22.9),(2.3,22.35),(3.2,21.95),(4.3,21.7),(4.85,21.75),(4.35,21.0),(3.95,20.55),(3.45,20.5),(2.7,21.25),(2.0,22.0),(1.72,22.9)],3)).buffer(0); D3=g.intersection(box(4.9,18,9,30)).difference(uni(C.buffer(1.62,5),Polygon(P1+[(6.4,40),(1.3,40)]),Polygon([(4.9,18),(5.6,18),(6.0,22.95),(4.9,22.9)])))
        for d in(D1,D2,D3): rel(m,PD,esp_(d,s),z-.02,z+.16,PS)
        L=[(s*x,y) for x,y in P1[:-1]]; m.tubo(PD,[(x,y,z+.17) for x,y in L],.075,PM,5); voluta(m,PD,s*5.62,20.35,1.28,z-.01,.20,PS,s,2.3,90,k=1.35); voluta(m,PD,s*3.35,24.35,.78,z+.1,.16,PS,-s,1.8,90,k=1.35); rolo(m,s*6.35,22.75,.5,z+.1,.16,PS); rolo(m,s*2.12,28.4,.36,z+.1,.18,PS); rolo(m,s*2.2,26.1,.3,z+.1,.18,PS); m.tubo(PD,[(s*x,y,z+.15) for x,y in curva([(2.2,22.1),(3.2,21.8),(4.2,21.5),(3.7,20.9),(3.1,21.1)],4)],.06,PM,5)
        bl(m,PD,min(s*2.5,s*4.6),max(s*2.5,s*4.6),25.32,25.6,z-.75,z+.32,cor(PS,.9),'xXYyzZ'); pinhao(m,s*3.42,25.6,z-.2,1.95,.26,cor(PS,.8),n=6); garrafa(m,s*6.5,23.55,z-.25,.9,.22,PS); pinhao(m,s*1.68,30.35,z-.25,1.85,.25,cor(PS,.8),n=6); m.tubo(PD,[(s*5.62+s*1.46*math.cos(t),20.35+1.46*math.sin(t),z+.1) for t in np.linspace(-.6,3.6,16)],.055,PM,4,False)
    # cornija arqueada do alto, medalhão e cruz
    varre(m,PD,curva([(-2.55,29.45),(-1.9,29.75),(-1.0,30.12),(0,30.25),(1.0,30.12),(1.9,29.75),(2.55,29.45)],3),[(-.7,-.16),(.10,-.16),(.14,0),(.34,.16),(.34,.34),(.44,.42),(.44,.54),(-.7,.62)],cor(PS,.9),z); o=Point(0,28.3); rel(m,PD,o.buffer(.88,5).difference(o.buffer(.42,4)),z,z+.14,PS); rel(m,PD,o.buffer(.70,5).difference(o.buffer(.52,4)),z+.1,z+.2,PM); rel(m,RB,Polygon(arc(0,28.95,1.2,0,180,11,.72)).difference(o.buffer(.9)),z-.01,z+.03,cor(BR,.8))
    bl(m,PD,-.42,.42,30.7,31.15,z-.55,z+.15,PS); m.torno(PD,[(.34,0),(.38,.1),(.18,.22),(.16,.4)],(0,31.1,z-.2),PS,8); k='#3b352f'; m.tubo('ferro',[(0,31.3,z-.2),(0,34.95,z-.2)],.11,k,6); m.tubo('ferro',[(-.95,33.8,z-.2),(.95,33.8,z-.2)],.10,k,6); [m.esfera('ferro',(a,b,z-.2),.16,k,6,5) for a,b in((-.95,33.8),(.95,33.8),(0,34.95))]; [m.tubo('ferro',[(math.cos(t)*.1,33.8+math.sin(t)*.1,z-.2),(math.cos(t)*.62,33.8+math.sin(t)*.62,z-.2)],[.05,.02],k,4) for t in np.arange(8)*PI/4+PI/8]
    # nicho da padroeira sobre o supedâneo esculpido
    n=Polygon([(-.78,23.05),(.78,23.05)]+arc(0,25.15,.78,0,180,11)); c=q(curva([(1.5,21.15),(1.62,21.9),(1.38,22.6),(1.5,23.0),(1.3,23.9),(1.42,24.9),(1.2,25.7),(.85,26.35),(.5,26.75),(0,27.1)],3)); rel(m,PD,c.difference(n),z-.02,z+.36,PS); rel(m,PD,n,z-.02,z+.03,'#2c2621'); varre(m,PD,arc(0,25.05,1.05,180,0,11,1.1),[(0,0),(.5,0),(.6,.1),(.6,.18),(0,.24)],PM,z); bl(m,PD,-1.5,1.5,22.85,23.07,z,z+.62,PM); bl(m,PD,-1.62,1.62,21.1,21.32,z,z+.55,PM); [rolo(m,s*.95,22.1,.4,z+.34,.14,PS) for s in(-1,1)]; rel(m,PD,Polygon(arc(0,22.15,.42,0,360,13)),z+.3,z+.5,PM); [m.torno(PD,[(.13,0),(.1,.1),(.11,.9),(.09,1.9),(.14,2.05)],(s*.98,23.07,z+.42),PM,8) for s in(-1,1)]; santo(m,0,23.07,z+.32,2.05,'#ded7c9'); m.esfera(PD,(0,27.25,z+.15),.18,PS,6,5)
# ------------------------------------------------------------------ corpo da igreja
def _corpo(m):
    """nave alta, corredores mais baixos e a capela-mor: atrás da fachada tudo é estimativa"""
    W,N=14.55,9.3; zf,zn,zt=-DT,-34.,-63.7; cz='#ddd5c4'
    for s in(-1,1):
        V=[vao(x,1.2,a,b,'r','v',em=0) for x in(-10.6,-6.4,-2.1,2.1,6.4,10.6) for a,b in((5.2,7.2),(9.6,11.8))]; V[4:4]=[vao(0.,1.5,0.,3.2,'r','m',porta=True,em=0)] if s<0 else []; flanco(m,s,W-.05,zn,zf,13.3,V,cim=1.,pe=PM,fo=MA,col=BR); flanco(m,s,N,zn,zf,18.2,[vao(x,1.3,16.,17.3,'r','g',em=0) for x in(-9,-4.5,0,4.5,9)],False,0.,.9,12.5,BR,PM,MA); flanco(m,s,N+.05,zt,zn,13.,[vao(x,1.2,a,b,'r','v',em=0) for x in(-11,-5.5,0,5.5,11) for a,b in((3.4,5.4),(8.6,10.8))],pe=PM,fo=MA,col=BR); meia_agua(m,*((N,W) if s>0 else (-W,-N)),zn-.05,zf+.1,*((15.9,13.35) if s>0 else (13.35,15.9)),TL)
        with m.com(rotY(PI),(0,0,zn)): a,b=(N,W-.05) if s<0 else (-W+.05,-N); pano(m,Polygon([(a,-3),(b,-3),(b,13.3),(b,13.35),(a,15.9),(a,-3)]) if s<0 else Polygon([(a,-3),(b,-3),(b,15.9),(a,13.35)]),[vao((a+b)/2,1.2,8.6,10.8,'r','v',em=0)],BR,E=.3,fo=MA,em=.14,fr=PM)
    quatro_aguas(m,-N,N,zn,zf+.5,18.25,3.7,TL,oit=cz); m.quad(PA,(N,12.5,zn),(-N,12.5,zn),(-N,18.26,zn),(N,18.26,zn),cz); m.quad(PA,(-N,14.,zf),(N,14.,zf),(N,21.9,zf),(-N,21.9,zf),cz) if False else None; quatro_aguas(m,-N-.05,N+.05,zt,zn+.2,13.05,3.3,TL,tac=(6.5,0.))
    with m.com(rotY(PI),(0,0,zt)): V=[vao(x,1.2,a,b,'r','v',em=0) for x in(-6.2,-2.1,2.1,6.2) for a,b in((3.4,5.4),(8.6,10.8))]; pano(m,ret(-N-.05,-3,N+.05,13.),V,BR,E=.38,fo=MA,em=0,peit=False); [leve(m,v,0.,PM) for v in V]; varre(m,PD,[(-N,12.66),(N,12.66)],esc(C2,1.17),'#e0d8c8',0.); bl(m,PD,-N,N,-3,.95,0,.09,PM,'xXYZ')
    # costas da fachada, acima dos telhados
    m.quad(PA,(A,15.,-.9),(-A,15.,-.9),(-A,18.6,-.9),(A,18.6,-.9),cz); m.chapa(PD,box(-A,zf+.4,A,-.4),18.55,cor(PS,1.2)); m.quad(PA,(A,15.,zf),(-A,15.,zf),(-A,18.56,zf),(A,18.56,zf),cz)
# ------------------------------------------------------------------ convento
L3=((10.3,12.0),(6.2,7.85),(3.05,4.0))
def borda(m,x0,x1,y,z,col=TL):
    """ponta das telhas: a testeira e o forro do beiral"""
    m.quad('telha',(x0,y-.22,z),(x1,y-.22,z),(x1,y-.06,z),(x0,y-.06,z),cor(col,.62)); m.quad(MD,(x0,y-.22,0),(x1,y-.22,0),(x1,y-.22,z),(x0,y-.22,z),'#4a3a2f')
def parede_conv(m,x0,x1,prim,H=13.4,D=None,alto=True):
    """fachada de três fileiras de janelinhas com guarnição de pedra, soco escuro e beiral"""
    V=[vao(x,1.15,a,b,'r','v' if j<2 else 'g',em=0) for x in np.arange(prim,x1-.9,3.55) for j,(a,b) in enumerate(L3)]; pano(m,ret(x0,-3,x1,H),V,BR,E=.34,fo='#57493c',em=0,peit=False)
    for v in V: leve(m,v,0.,'#9a8873',.19)
    bl(m,PD,x0,x1,-3,2.25,0,.07,'#a39a8a','xXYZ'); varre(m,PA,[(x0,H-.34),(x1,H-.34)],esc(C2,1.2),'#e2dccd',0.); borda(m,x0,x1,H+.02,.44)
def _convento(m):
    x0,x1,d,zt,H=LT/2+XT,75.5,11.55,-53.4,13.4; b=.42; g=.47; cz='#e0d9ca'; zm=-d/2; xm=x1-d/2; yc=H+.05+g*d/2; yb=lambda x,z:0
    parede_conv(m,x0,x1,15.95)
    with lado(m,1,x1,-zt): parede_conv(m,zt/2*-1*-1,-zt/2,zt/2+1.9)
    with m.com(rotY(PI),(0,0,zt)): pano(m,ret(-x1,-3,-x1+d,H),[],BR,E=.3); rasas(m,-x1,-x1+d,L3[:2],'#57493c','#9a8873',3.6,1.15,1.5,mat=PD)
    with m.com(rotY(PI),(0,0,-d)): a0,a1=-x1+d,-x0; pano(m,ret(a0,-3,a1,H),[],BR,E=.3); rasas(m,a0,a1,L3[:2],'#57493c','#9a8873',4.3,1.15,1.5,mat=PD); _arcada(m,a0,a1)
    with lado(m,-1,x1-d,-zt-d,-d): w=(-zt-d)/2; pano(m,ret(-w,-3,w,H),[],BR,E=.3); rasas(m,-w,w,L3[:2],'#57493c','#9a8873',4.3,1.15,1.5,mat=PD); _arcada(m,-w,w)
    y=H+.05; agua(m,Polygon([(x0,b),(x1+b,b),(xm,zm),(x0,zm)]),(0,y,0),(0,-g),TL); agua(m,Polygon([(x0,zm),(xm,zm),(x1-d-b,-d-b),(x0,-d-b)]),(0,y,-d),(0,g),TL); agua(m,Polygon([(x1+b,b),(xm,zm),(xm,zt+d/2),(x1+b,zt-b)]),(x1,y,0),(-g,0),TL); agua(m,Polygon([(xm,zm),(x1-d-b,-d-b),(x1-d-b,zt-b),(xm,zt+d/2)]),(x1-d,y,0),(g,0),TL); agua(m,Polygon([(x1+b,zt-b),(x1-d-b,zt-b),(xm,zt+d/2)]),(0,y,zt),(0,g),TL)
    c=cor(TL,.9); m.tubo('telha',[(x0,yc+.03,zm),(xm,yc+.03,zm),(xm,yc+.03,zt+d/2)],.14,c,6); [m.tubo('telha',[(xm,yc+.03,q),(x1+t*(d/2+b)-d/2,y-g*b+.03,w)],.12,c,5) for q,w,t in((zm,b,1),(zt+d/2,zt-b,1),(zt+d/2,zt-b,-1))]
    # claustro encostado na igreja e alas baixas dos fundos
    def caixa(a,c0,z0,z1,h,sobe,tac=(0,0),lados='ftde'):
        for k,(o,f,L) in dict(f=((a+c0)/2,(0,z1),c0-a),t=((a+c0)/2,(PI,z0),c0-a),d=(c0,(PI/2,(z0+z1)/2),z1-z0),e=(a,(-PI/2,(z0+z1)/2),z1-z0)).items():
            if k not in lados: continue
            with m.com(rotY(f[0]),(o,0,f[1])): pano(m,ret(-L/2,-3,L/2,h),[],BR,E=.3); rasas(m,-L/2,L/2,((1.4,3.3),(5.,6.9)) if h>7 else ((1.4,3.2),),'#57493c','#9a8873',4.3,1.15,1.3,mat=PD); bl(m,PD,-L/2,L/2,-3,.8,0,.06,'#a39a8a','Z'+'Y'); varre(m,PA,[(-L/2,h-.3),(L/2,h-.3)],C2,'#e2dccd',0.)
        quatro_aguas(m,a,c0,z0,z1,h+.02,sobe,TL,tac=tac,oit=cz)
    caixa(14.6,17.9,-34.1,-11.6,7.2,1.0,lados='d'); caixa(9.35,17.8,-46.,-34.1,9.2,2.2,(0,0),'d'); caixa(9.1,27.4,-62.6,-46.,9.2,3.6,(4.,4.),'ftd'); caixa(27.4,31.4,-61.,-54.,6.,1.1,(0,0),'ft')
    with m.com(rotY(PI/2),(0,0,0)): caixa(55.5,63.2,31.4,64.,8.6,2.1,(3.,3.),'fdet')
def _arcada(m,x0,x1):
    """arcos rasos do claustro no pé da ala"""
    n=int((x1-x0)/3.6); p=(x1-x0)/n
    for i in range(n): x=x0+(i+.5)*p; c=Polygon([(x-1.15,0),(x+1.15,0)]+arc(x,2.2,1.15,0,180,7)); rel(m,MD,c,0,.03,'#2a2622'); bl(m,PD,x-p/2-.18,x-p/2+.18,-1,2.3,0,.12,'#9a8873','xXYZ')
def ergue(m):
    for s in(-1,1): _bloco(m,s)
    _campanario(m); _centro(m); _corpo(m); _convento(m)
