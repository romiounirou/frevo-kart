"""Basílica de Nossa Senhora da Penha, na Praça Dom Vital: contorno e lugar do mapa; cúpula e torres lidas em fotos de rua tiradas de 220 a 490 m, do leste e do sudoeste (as casas do bairro escondem o resto).
Das fotos: tambor até 28,5 m, cúpula cinzenta de gomos com 6,3 m de raio até 35,3 m, lanterna rosada, cupulim e imagem dourados até 44,5 m; as duas torres finas de agulha ficam nos fundos, ao lado da capela-mor, com os eixos a 22 m um do outro e 22 m atrás do centro da cúpula, sineira a 28,6 m, andar dos óculos até 33,2 m e ponta a 42,3 m.
Estimados, a partir do que se escreve sobre ela (neorrenascença dos capuchinhos, de mestre vindo do Vêneto, igreja cor-de-rosa, ordem coríntia): a fachada, da qual o mapa só dá a largura e o ressalto do meio, as alturas da nave, os lados, o transepto e os fundos."""
import math, numpy as np, shapely.affinity as af
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import X, Y, Z, MO, folha
from marcos_olinda import vao, ret, pano, lado, nasce, rampa_moldada
from igrejas_olinda import PD, PA, MD, C1, C2, esc, uni, arc, rel, costas, bl, degraus_caixa, varre, cornija, facetado, agua, curva
from pedro_clerigos import rinca, rolo, faces, face, sinos, quatro_aguas, meia_agua, santo
NOME='Basílica da Penha'; TEXTO='Basílica dos frades capuchinhos, de cúpula alta, ao lado do Mercado de São José.'
LUGAR=(-8.068493,-34.878530); OLHA=27.
RO='#e9bfa6'; CR='#f5eee0'; PE='#b3a594'; CZ='#8b9093'; OU='#dba93c'; MA='#5b3a27'; TL='#dfa586'; PI=math.pi
W,B,A1=14.3,6.7,.6      # meia largura, meia largura do corpo do meio, piso
H1,H2,HN=9.4,17.25,10.4      # cornija da ordem menor, cornija da ordem gigante, paredes dos corredores
ZF,ZA,ZB,ZT=0.,-25.1,-39.5,-65.6      # fachada, começo e fim do transepto, fundos
TX,TZ,TW=11.1,-55.,4.2; CT='#f2e9d8'      # eixo, lugar e largura das torres
# ------------------------------------------------------------------ ordem coríntia
def capitel(m,x,y,z,r,h,col,a0=0.,a1=math.tau,n=8):
    """capitel coríntio: cesto, duas coroas de acanto, rolos de canto e ábaco; a0 e a1 limitam a volta, para pilastra e meia coluna"""
    m.torno(MO,[(r*.88,0),(r*.98,h*.05),(r*.90,h*.12),(r*.94,h*.55),(r*1.22,h*.86)],(x,y,z),cor(col,.90),10); k=round(n*(a1-a0)/math.tau)
    for j,(b,t,f) in enumerate(((.08,.46,0.),(.30,.74,.5))):
        for i in range(k):
            a=a0+(i+f)*math.tau/n; d=math.pi/n*.86; G=[]
            for e,u,q in((.98,b,1.),(1.12,b+(t-b)*.62,1.),(1.36,t,.66),(1.46,t-.07,.3)): G.append([(x+r*e*math.cos(a+s*d*q),y+h*u,z-r*e*math.sin(a+s*d*q)) for s in(-1,0,1)])
            m.grade(MO,np.array(G),cor(col,1.03 if j else .97))
    for i in range(4):
        a=PI/4+i*PI/2
        if a1-a0<6 and math.sin(a)>.1: continue
        m.esfera(MO,(x+r*1.52*math.cos(a),y+h*.80,z-r*1.52*math.sin(a)),(r*.24,h*.11,r*.24),col,6,4)
    bl(m,MO,x-r*1.5,x+r*1.5,y+h*.88,y+h,z-r*1.5,z+r*1.5,cor(col,1.04),'xXYyzZ')
def coluna(m,x,z,y0,y1,r,col,ped=0.,n=14):
    """coluna coríntia sobre pedestal"""
    if ped: y0=degraus_caixa(m,x-r*1.5,x+r*1.5,y0,z-r*1.5,z+r*1.5,col,[(.16,.10),(ped-.34,0),(.06,.05),(.12,.10)],MO,'xXYyZz')
    h=y1-y0; c=r*2.3; m.torno(MO,[(r*1.4,0),(r*1.42,r*.3),(r*1.12,r*.42),(r*1.25,r*.66),(r*1.02,r*.8),(r,h*.3),(r*.88,h-c)],(x,y0,z),col,n,duro=40); capitel(m,x,y1-c,z,r*.9,c,col)
def pilastra(m,x,w,y0,y1,z,col,e=.14,r=True,base=True):
    """pilastra lisa com base e capitel de folhas achatadas"""
    h=w*1.05; x0,x1=x-w/2,x+w/2; y=degraus_caixa(m,x0,x1,y0,z-.02,z+e,col,[(.18,.09),(.10,.04)],MO,'xXYZ') if base else y0; bl(m,MO,x0,x1,y,y1-h,z-.02,z+e,col,'xXZ'); m.quad(MO,(x0,y1-h,z+e),(x1,y1-h,z+e),(x1+.08,y1-.12,z+e+.10),(x0-.08,y1-.12,z+e+.10),cor(col,.90)); [m.quad(MO,*q,cor(col,.85)) for q in(((x0,y1-h,z),(x0,y1-h,z+e),(x0-.08,y1-.12,z+e+.10),(x0-.08,y1-.12,z)),((x1,y1-h,z+e),(x1,y1-h,z),(x1+.08,y1-.12,z),(x1+.08,y1-.12,z+e+.10)))]
    if r:
        for j,(b,t,k) in enumerate(((.02,.46,3),(.36,.80,2))):
            for i in range(k): a=x+(i-(k-1)/2)*w*.33; g=w*.15; yb=y1-h; zz=z+e+.02+.08*b; m.grade(MO,np.array([[(a+s*g*q,yb+h*u,zz+f) for s in(-1,0,1)] for u,q,f in((b,1.,0),(b+(t-b)*.65,1.,.06),(t,.7,.17),(t-.06,.3,.2))]),cor(col,1.03))
        [m.esfera(MO,(x+s*w*.5,y1-.12-h*.13,z+e+.1),(w*.13,h*.11,w*.13),col,6,4) for s in(-1,1)]
    bl(m,MO,x0-.12,x1+.12,y1-.13,y1,z-.02,z+e+.15,cor(col,1.04),'xXYyZ')
def dentes(m,x0,x1,y,z,col,p=.36):
    n=max(1,int((x1-x0)/p)); p=(x1-x0)/n
    for i in range(n): a=x0+(i+.5)*p; bl(m,MO,a-p*.28,a+p*.28,y-.17,y,z,z+.16,col,'xXyZ')
def entabl(m,x0,x1,zt,zf,y,k=1.,faces_='fde',dt='f',col=CR):
    """entablamento que dá a volta num corpo: arquitrave de duas faixas, friso, dentículos e cornija; mede 1,3k de alto"""
    F=''.join(dict(f='Z',d='X',e='x',t='z')[c] for c in faces_); bl(m,MO,x0-.04,x1+.04,y,y+.18*k,zt-.04,zf+.04,col,F+'y'); bl(m,MO,x0-.08,x1+.08,y+.18*k,y+.40*k,zt-.08,zf+.08,cor(col,.97),F+'Yy'); bl(m,PA,x0-.01,x1+.01,y+.40*k,y+.74*k,zt-.01,zf+.01,RO,F); cornija(m,MO,x0,x1,zt,zf,y+.72*k,esc(C1,k),col,faces_)
    for c in dt:
        if c=='f': dentes(m,x0,x1,y+.92*k,zf,col)
        elif c in 'de':
            with lado(m,1 if c=='d' else -1,x1 if c=='d' else x0,zf-zt,zf): dentes(m,-(zf-zt)/2,(zf-zt)/2,y+.92*k,0.,col)
def arquivolta(m,v,z,e=.24,col=CR,imp=True,rica=True):
    """moldura de arco com impostas e fecho; rica=False para os muitos vãos dos lados"""
    c=v['c']; x0,y0,x1,y1=c.bounds; x=(x0+x1)/2; y=nasce(v); r=(x1-x0)/2; n=11 if rica else 8; ar=lambda d:Polygon([(x-r-d,y0),(x+r+d,y0)]+arc(x,y,r+d,0,180,n,y1-y+d)); rel(m,MO,ar(e).difference(c),z-.01,z+.10,col)
    if rica: rel(m,MO,ar(e*.4).difference(c),z+.09,z+.15,cor(col,.96)); rel(m,MO,Polygon([(x-.11,y1-.05),(x+.11,y1-.05),(x+.18,y1+e+.1),(x-.18,y1+e+.1)]),z,z+.22,col)
    if imp: [bl(m,MO,min(x+s*r,x+s*(r+e+.08)),max(x+s*r,x+s*(r+e+.08)),y-.09,y+.07,z+.05,z+.19,col,'xXYyZ') for s in(-1,1)]
    if not v.get('porta'): bl(m,MO,x0-e-.12,x1+e+.12,y0-.18,y0,z-.01,z+.22,col,'xXYyZ')
def vidraca(m,v,z=-.24,col=CR):
    """janela de vidro com caixilho em cruz, mais leve que a folha completa"""
    c=v['c']; x0,y0,x1,y1=c.bounds; x=(x0+x1)/2; y=nasce(v); folha(m,c,z,col,0.,2,3); bl(m,MD,x-.04,x+.04,y0,y1,z,z+.08,col,'xXZ'); bl(m,MD,x0,x1,y-.05,y+.05,z,z+.09,col,'yYZ')
def balaus(m,x0,x1,y,h,z,col,passo=.3):
    """balaústres torneados de poucas faces"""
    n=max(1,int((x1-x0)/passo)); p=(x1-x0)/n
    for i in range(n): m.torno(MO,[(.05,0),(.045,h*.14),(.085,h*.36),(.035,h*.78),(.055,h)],(x0+(i+.5)*p,y,z),col,5,duro=60)
def porta(m,v,z,col=MA):
    """folhas almofadadas com bandeira de vidro no arco"""
    c=v['c']; x0,y0,x1,y1=c.bounds; y=nasce(v)-.1; folha(m,c.intersection(box(-99,-9,99,y)),z,col,1.,2,4); folha(m,c.intersection(box(-99,y,99,99)),z,'#353f45',0.,3,1); bl(m,MD,x0,x1,y-.08,y+.08,z,z+.1,col,'yYZ'); bl(m,MD,(x0+x1)/2-.04,(x0+x1)/2+.04,y0,y,z,z+.07,col,'xXZ')
def parede(m,L,H,n,k=.8,jan=(3.3,7.1),w=1.5,porta_em=(),pil=True,soco=1.2,dt=True,yb=-3.,res=(0,0)):
    """parede de um lado em n tramos: soco de pedra, pilastras, janelas em arco e entablamento"""
    p=(L-res[0]-res[1])/n; X0=-L/2+res[0]; V=[]
    for i in range(n): x=X0+(i+.5)*p; V+=[vao(x,1.7,.15,3.9,'c','n',porta=True,em=0)] if i in porta_em else []; V+=[vao(x,w,*(jan if i not in porta_em else (5.0,jan[1])),'c','n',em=0)]
    yt=H-1.3*k; pano(m,ret(-L/2,yb,L/2,yt+.05),V,RO,E=.42,fo=CR,em=0,peit=False)
    for v in V: arquivolta(m,v,0.,.2,rica=v.get('porta',False))
    for v in V: porta(m,v,-.2) if v.get('porta') else vidraca(m,v)
    q=sorted([-L/2]+[t for v in V if v.get('porta') for t in(v['x']-v['w']/2-.2,v['x']+v['w']/2+.2)]+[L/2]); [(bl(m,PD,a,b,yb,soco-.14,0,.14,PE,'xXYZ'),bl(m,PD,a,b,soco-.14,soco,0,.08,cor(PE,1.1),'xXYZ')) for a,b in zip(q[::2],q[1::2])]
    if pil: [pilastra(m,min(max(X0+i*p,-L/2+.35),L/2-.35),.62,soco,yt,0.,CR,.12,False) for i in range(n+1)]
    bl(m,MO,-L/2,L/2,yt,yt+.34*k,0,.06,CR,'xXyYZ'); varre(m,MO,[(-L/2,yt+.72*k),(L/2,yt+.72*k)],esc(C1,k),CR,0.); dt and dentes(m,-L/2,L/2,yt+.92*k,0.,CR,.8)
# ------------------------------------------------------------------ fachada
def _meio(m):
    """frente de templo: quatro colunas gigantes em pedestais, porta no meio, nichos e painéis entre elas, frontão com o medalhão da padroeira"""
    z=.35; zc=z+.44; xs=(-5.85,-2.55,2.55,5.85); yt=15.15; J=[vao(0,2.3,A1,6.1,'c','n',porta=True,em=0),vao(0,2.5,10.5,14.1,'c','n',em=0)]; pano(m,ret(-B,-3,B,yt+.1),J,RO,z=z,E=.55,em=0,peit=False); arquivolta(m,J[0],z,.28); porta(m,J[0],z-.3); arquivolta(m,J[1],z,.24); vidraca(m,J[1],z-.28)
    bl(m,MO,-1.75,1.75,6.85,7.2,z,z+.30,CR,'xXYyZ'); rel(m,PA,Polygon([(-1.7,7.2),(1.7,7.2),(0,8.0)]),z,z+.14,RO); rampa_moldada(m,(-1.9,7.18),(0,8.07),z+.1,CR,.62); rampa_moldada(m,(0,8.07),(1.9,7.18),z+.1,CR,.62)
    for s in(-1,1):
        x=s*4.2; n=Polygon([(x-.62,2.7),(x+.62,2.7)]+arc(x,5.3,.62,0,180,9)); rel(m,MO,Polygon([(x-.86,2.5),(x+.86,2.5)]+arc(x,5.3,.86,0,180,9)).difference(n),z-.01,z+.1,CR); rel(m,MO,n,z-.01,z+.02,cor(RO,.66)); bl(m,MO,x-.95,x+.95,2.42,2.7,z,z+.42,CR,'xXYyZ'); santo(m,x,2.7,z+.26,2.35,CR,MO); q=box(x-.85,10.7,x+.85,13.9); rel(m,MO,q.difference(q.buffer(-.16)),z-.01,z+.09,CR); [m.tubo(MO,[(x+t*.55,y-.22*(1-t*t),z+.06) for t in np.linspace(-1,1,6)],.07,CR,5) for y in(13.1,12.3)]; rel(m,MO,Polygon(arc(x,11.5,.32,0,324,10)),z,z+.12,CR)
    for t in((-5.3,-3.1),(-2.0,2.0),(3.1,5.3)): bl(m,MO,*t,H1-.98,H1-.62,z,z+.08,CR,'YyZ'); varre(m,MO,[(t[0],H1-.45),(t[1],H1-.45)],esc(C1,.72),CR,z,False)
    for x in xs: coluna(m,x,zc,A1,yt,.60,CR,2.1,16); bl(m,MO,x-.66,x+.66,A1,yt,z-.02,z+.06,CR,'xXZ')
    bl(m,PD,-B,B,-3,A1,z-.3,1.62,PE,'xXYZ'); [bl(m,PD,-B,B,-1,A1*(3-i)/4,1.62+.34*i,1.62+.34*(i+1),cor('#c4b8a8',1-.03*i),'xXYZ') for i in range(3)]
    zg=zc+.56; entabl(m,-B+.15,B-.15,-.5,zg,yt,1.61,'fde','f'); m.chapa(MO,box(-B+.15,-.8,B-.15,zg),H2,cor(CR,.9)); a=B+.5; h=a*.43; g=Polygon([(-a,H2-.02),(a,H2-.02),(0,H2+h)]); rel(m,PA,g,zg-.55,zg-.05,RO); costas(m,PA,g,zg-.55,RO); rampa_moldada(m,(-a-.3,H2-.05),(0,H2+h+.06),zg-.05,CR,1.7); rampa_moldada(m,(0,H2+h+.06),(a+.3,H2-.05),zg-.05,CR,1.7)
    zz=zg-.05; rel(m,MO,af.scale(Point(0,H2+1.2).buffer(1,5),.66,.82),zz,zz+.16,CR); rel(m,MO,af.scale(Point(0,H2+1.2).buffer(1,5),.47,.62),zz+.15,zz+.24,'#b9cbd6'); santo(m,0,H2+.7,zz+.24,.95,CR,MO)
    for s in(-1,1): m.tubo(MO,[(x,y,zz+.1) for x,y in curva([(s*.75,H2+.6),(s*1.6,H2+.45),(s*2.5,H2+.8),(s*3.5,H2+.52),(s*4.8,H2+.42)],3)],.10,CR,5); _imagem(m,s*(a-.15),H2+.32,zz-.3,2.1)
    bl(m,MO,-.46,.46,H2+h+.15,H2+h+.95,zz-.68,zz+.12,CR); m.tubo('ouro',[(0,H2+h+.9,zz-.28),(0,H2+h+2.9,zz-.28)],.08,OU,6); m.tubo('ouro',[(-.62,H2+h+2.25,zz-.28),(.62,H2+h+2.25,zz-.28)],.08,OU,6)
def _imagem(m,x,y,z,h):
    """imagem de santo sobre um dado, na ponta do frontão"""
    bl(m,MO,x-.36,x+.36,y-.3,y+.35,z-.36,z+.36,CR,'xXYzZ'); santo(m,x,y+.35,z,h,CR,MO)
def _asa(m,s):
    """ala baixa da fachada, na largura do corredor: porta, óculo, ordem menor e meio frontão"""
    v=vao(s*10.45,1.75,A1,4.9,'c','n',porta=True,em=0); o=Point(s*10.45,6.95).buffer(.62,4); w=Polygon([(s*B,-3),(s*W,-3),(s*W,HN),(s*B,12.75)]); v['c']=None; c=Polygon([(x+v['x'],y) for x,y in[(-.875,A1),(.875,A1)]+arc(0,4.9-.875,.875,0,180,11)]); v['c']=c; rel(m,PA,w.difference(uni(c,o)),-.5,0,RO); costas(m,PA,w,-.5,RO); arquivolta(m,v,0.,.26); porta(m,v,-.28); rel(m,MO,Point(s*10.45,6.95).buffer(.86,4).difference(o),-.01,.1,CR); rel(m,MD,o,-.32,-.25,'#2b343a')
    for x in(7.35,13.72): pilastra(m,s*x,.98,1.25,HN-1.35,0.,CR,.16)
    for a,b in((B,9.3),(11.6,W)): bl(m,PD,min(s*a,s*b),max(s*a,s*b),-3,1.11,0,.2,PE,'xXYZ'); bl(m,PD,min(s*a,s*b),max(s*a,s*b),1.11,1.25,0,.13,cor(PE,1.1),'xXYZ')
    x0,x1=min(s*B,s*W),max(s*B,s*W); bl(m,MO,x0,x1,HN-1.35,HN-.95,0,.08,CR,'xXyYZ'); varre(m,MO,[(x0,HN-.6),(x1,HN-.6)],esc(C1,1.03),CR,0.); dentes(m,x0,x1,HN-.4,0.,CR,.42); P=((s*(W+.35),HN-.02),(s*B,12.78)); P=P if s<0 else P[::-1]; rampa_moldada(m,*P,0.,CR,1.35); [bl(m,PD,s*10.45-1.5,s*10.45+1.5,-1,A1*(3-i)/3,.0+.32*i,.32*(i+1),cor('#c4b8a8',1-.03*i),'xXYZ') for i in range(3)]; _imagem(m,s*(W-.25),HN+.25,-.3,1.7)
def _torre(m,s):
    """torre fina do lado da capela-mor: fuste, sineira aberta entre colunelos, andar dos óculos e a agulha de oito faces"""
    x,z=s*TX,TZ
    for f in faces(m,x,z,TW,TW):
        with face(f):
            t=TW/2; v=vao(0,.95,15.,17.8,'c','n',em=0); pano(m,ret(-t,9.,t,21.1),[v],RO,E=.35,em=0,peit=False); arquivolta(m,v,0.,.18,CT,False,False); vidraca(m,v); [pilastra(m,e*(t-.36),.62,10.5,21.05,0.,CT,.1,False,False) for e in(-1,1)]; rel(m,MO,box(-.75,18.7,.75,20.2).difference(box(-.6,18.85,.6,20.05)),-.01,.05,CT)
        with m.com(rotY(f[0]*PI/2),(x,0,z)):
            with m.com(t=(0,0,1.98)): pano(m,ret(-1.98,22.3,1.98,24.5),[],CT,E=.3,mat=MO); rel(m,MO,box(-1.2,22.9,1.2,24.1).difference(box(-1.05,23.05,1.05,23.95)),-.01,.06,CT)
            with m.com(t=(0,0,1.9)):
                v=vao(0,1.6,24.75,27.75,'c','n',em=0); g=ret(-1.9,24.4,1.9,28.1); pano(m,g,[v],CT,E=.42,mat=MO,em=0); costas(m,MO,g.difference(v['c']),-.42,cor(CT,.8)); arquivolta(m,v,0.,.2,CT,True,False); [m.torno(MO,[(.19,0),(.19,.12),(.14,.2),(.13,2.75),(.2,2.95),(.2,3.1)],(e*1.5,24.85,.12),cor(CT,1.04),8) for e in(-1,1)]; bl(m,MO,-1.9,1.9,24.4,24.75,0,.3,CT,'xXYyZ')
            with m.com(t=(0,0,1.72)):
                o=Point(0,30.8).buffer(.66,4); g=ret(-1.72,28.6,1.72,32.7); rel(m,MO,g.difference(o),-.3,0,CT); rel(m,MD,o,-.25,-.16,'#2c2a28'); rel(m,MO,Point(0,30.8).buffer(.9,4).difference(o),-.01,.1,cor(CT,1.05)); [rel(m,MD,Polygon(arc(e*1.24,30.8,.17,0,315,8)),0,.03,'#3a3632') for e in(-1,1)]; [bl(m,MO,min(e*1.72,e*1.46),max(e*1.72,e*1.46),28.7,32.6,0,.08,cor(CT,1.05),'xXZ') for e in(-1,1)]; rel(m,MO,box(-.8,29.05,.8,29.65).difference(box(-.68,29.17,.68,29.53)),-.01,.05,CT)
    b=lambda r:(x-r,x+r,z-r,z+r); entabl(m,*b(TW/2),21.,.95,'fdte','',CT); m.chapa(MO,box(x-TW/2,z-TW/2,x+TW/2,z+TW/2),22.22,cor(CT,.9)); cornija(m,MO,*b(1.98),24.2,esc(C2,1.),CT); cornija(m,MO,*b(1.9),28.0,esc(C1,1.1),CT); m.chapa(MO,box(x-1.9,z-1.9,x+1.9,z+1.9),28.62,cor(CT,.9)); cornija(m,MO,*b(1.72),32.6,esc(C1,1.1),CT); m.chapa(MO,box(x-1.72,z-1.72,x+1.72,z+1.72),33.22,cor(CT,.9)); m.chapa(MD,box(x-1.6,z-1.6,x+1.6,z+1.6),24.5,'#6d5f50'); m.chapa(MO,box(x-1.6,z-1.6,x+1.6,z+1.6),28.05,cor(CT,.7),baixo=True); sinos(m,x,27.5,z,.52,2.9)
    c=(x,0,z); facetado(m,MO,[(1.72,33.2),(1.66,33.5),(.10,41.3)],c,'#e6e5de',8,duro=15,nervo=.05,nc='#f4f1e8'); m.esfera('ouro',(x,41.45,z),.2,OU,8,6); m.tubo('ouro',[(x,41.5,z),(x,42.7,z)],.04,OU,5); m.tubo('ouro',[(x-.28,42.25,z),(x+.28,42.25,z)],.04,OU,4)
    for a in(-1,1):
        for e in(-1,1): m.torno(MO,[(.17,0),(.17,.35),(.08,.45),(.16,.7),(.13,.9),(0,1.5)],(x+a*1.5,33.2,z+e*1.5),CT,7)
# ------------------------------------------------------------------ nave, transepto, cúpula e fundos
def _nave(m):
    N=7.25; la=ZF-ZA
    for s in(-1,1):
        with lado(m,s,s*W,la,ZF): parede(m,la,HN,6,porta_em=(2,) if s>0 else (3,))
        D=ZB-ZT
        with lado(m,s,s*W,D,ZB): parede(m,D,HN,6,porta_em=(4,) if s>0 else ())
        for z0,z1,n in((ZA,ZF-.2,5),(-58.,ZB,4)):
            d=z1-z0
            with lado(m,s,s*N,d,z1): V=[vao((i-(n-1)/2)*d/n,2.3,13.1,15.5,'c','n',em=0) for i in range(n)]; pano(m,ret(-d/2,10.,d/2,H2-.9),V,RO,E=.4,fo=CR,em=0,peit=False); [(arquivolta(m,v,0.,.2,CR,False,False),vidraca(m,v)) for v in V]; [pilastra(m,min(max((i-n/2)*d/n,-d/2+.3),d/2-.3),.5,11.,H2-.9,0.,CR,.1,False,False) for i in range(n+1)]; varre(m,MO,[(-d/2,H2-.72),(d/2,H2-.72)],esc(C1,1.24),CR,0.); bl(m,MO,-d/2,d/2,H2-.95,H2-.7,0,.07,CR,'yYZ')
        meia_agua(m,*((N,W) if s>0 else (-W,-N)),ZA,ZF-.45,*((12.5,HN+.02) if s>0 else (HN+.02,12.5)),TL,.3); agua(m,Polygon([(s*N,ZB),(s*(W+.3),ZB),(s*(W+.3),ZT-.3),(s*N,-58.)]),(s*N,12.5,0),(-s*(12.48-HN)/(W-N),0),TL)
    quatro_aguas(m,-N,N,ZA,.6,H2+.02,3.05,TL,.3); quatro_aguas(m,-N,N,-58.,ZB,H2+.02,3.05,TL,.3)
    with m.com(rotY(PI),(0,0,-58.)): pano(m,Polygon([(-N,10),(N,10),(N,H2),(0,H2+3.05),(-N,H2)]),[vao(0,2.2,13.,16.3,'c','g',em=0)],RO,E=.4,fo=CR,em=.2,fr=CR); rampa_moldada(m,(-N-.3,H2-.1),(0,H2+3.1),0.,CR,1.3); rampa_moldada(m,(0,H2+3.1),(N+.3,H2-.1),0.,CR,1.3); varre(m,MO,[(-N,H2-.72),(N,H2-.72)],esc(C1,1.),CR,0.)
    agua(m,Polygon([(-N,-58.),(N,-58.),(W+.3,ZT-.3),(-W-.3,ZT-.3)]),(0,HN+.02,ZT),(0,(12.48-HN)/(-58.-ZT)),TL)
    with m.com(rotY(PI),(0,0,ZT)): parede(m,2*W,HN,7,porta_em=(3,))
def _braco(m,s):
    """braço do transepto, com empena de pilastras; o da direita não passa do alinhamento da rua"""
    x0=7.25; x1=24. if s<0 else W; d=ZA-ZB; L=x1-x0; lx=(x1+x0)/2
    for k in((0,2) if s<0 else ()):      # paredes norte e sul do braço que sai
        with m.com(rotY(k*PI/2),(-(x1+W)/2,0,ZA if k==0 else ZB)): w=x1-W; pano(m,ret(-w/2,-3,w/2,H2-.9),[vao(0,1.6,3.3,7.1,'c','g',em=0),vao(0,2.2,12.9,15.3,'c','g',em=0)],RO,E=.4,fo=CR,em=.2,fr=CR); bl(m,PD,-w/2,w/2,-3,1.2,0,.14,PE,'xXYZ'); [pilastra(m,t*(w/2-.35),.62,1.2,HN-1.05,0.,CR,.12,False) for t in(-1,1)]; bl(m,MO,-w/2,w/2,HN-1.05,HN-.55,0,.08,CR,'yYZ'); varre(m,MO,[(-w/2,HN-.5),(w/2,HN-.5)],esc(C1,.85),CR,0.); [pilastra(m,t*(w/2-.35),.56,HN,H2-.9,0.,CR,.1,False) for t in(-1,1)]; varre(m,MO,[(-w/2,H2-.72),(w/2,H2-.72)],esc(C1,1.24),CR,0.)
    for z,q in((ZA,0),(ZB,PI)):
        with m.com(rotY(q),(s*(W+x0)/2,0,z)): w=W-x0; pano(m,ret(-w/2,10.,w/2,H2-.9),[],RO,E=.3); varre(m,MO,[(-w/2,H2-.72),(w/2,H2-.72)],esc(C1,1.24),CR,0.)
    with m.com(rotY(s*PI/2),(s*x1,0,(ZA+ZB)/2)):
        J=[vao(0,2.1,.3,5.6,'c','n',porta=True,em=0),vao(-4.6,1.5,3.3,7.1,'c','g',em=0),vao(4.6,1.5,3.3,7.1,'c','g',em=0),vao(0,2.5,11.6,15.3,'c','g',em=0),vao(-4.6,1.4,11.6,14.4,'c','g',em=0),vao(4.6,1.4,11.6,14.4,'c','g',em=0)]; pano(m,ret(-d/2,-3,d/2,H2-1.),J,RO,E=.45,fo=CR,em=0,peit=False); [arquivolta(m,v,0.,.24) for v in J]; porta(m,J[0],-.22); [bl(m,PD,a,b,-3,1.2,0,.14,PE,'xXYZ') for a,b in((-d/2,-1.35),(1.35,d/2))]
        for x in(-d/2+.5,-2.5,2.5,d/2-.5): pilastra(m,x,.86,1.2,HN-1.05,0.,CR,.16); pilastra(m,x,.78,HN+.2,H2-1.,0.,CR,.14)
        bl(m,MO,-d/2,d/2,HN-1.05,HN-.55,0,.1,CR,'xXyYZ'); bl(m,MO,-d/2,d/2,HN,HN+.2,0,.1,CR,'xXYZ'); varre(m,MO,[(-d/2,HN-.5),(d/2,HN-.5)],esc(C1,.85),CR,0.); bl(m,MO,-d/2,d/2,H2-1.02,H2-.6,0,.1,CR,'xXyYZ'); varre(m,MO,[(-d/2,H2-.6),(d/2,H2-.6)],esc(C1,1.05),CR,0.); dentes(m,-d/2,d/2,H2-.38,0.,CR,.42); g=Polygon([(-d/2-.2,H2-.05),(d/2+.2,H2-.05),(0,H2+3.05)]); rel(m,PA,g,-.35,0,RO); rampa_moldada(m,(-d/2-.5,H2-.05),(0,H2+3.16),0.,CR,1.4); rampa_moldada(m,(0,H2+3.16),(d/2+.5,H2-.05),0.,CR,1.4); rel(m,MO,Point(0,H2+1.2).buffer(.72,5).difference(Point(0,H2+1.2).buffer(.5,5)),0,.12,CR); rel(m,MD,Point(0,H2+1.2).buffer(.5,5),0,.04,'#26221f')
    zc=(ZA+ZB)/2
    with m.com(rotY(s*PI/2),(0,0,zc)): quatro_aguas(m,-d/2,d/2,6.5,x1-.3,H2+.02,3.05,TL,.25)
def _cupula(m):
    """base quadrada, tambor de dezesseis faces com janelas, cúpula de gomos, lanterna e a imagem dourada"""
    zc=(ZA+ZB)/2; c=(0,0,zc); a=7.25; yb=21.7
    for f in faces(m,0,zc,2*a,2*a):
        with face(f): pano(m,ret(-a,H2-.2,a,yb),[],RO,E=.3); [pilastra(m,t*(a-.45),.8,H2+.2,yb-.4,0.,CR,.1,False) for t in(-1,1)]; rel(m,MO,box(-2.6,H2+3.15,2.6,H2+3.85).difference(box(-2.42,H2+3.3,2.42,H2+3.7)),-.01,.06,CR)
    cornija(m,MO,-a,a,zc-a,zc+a,yb-.42,esc(C1,.85),CR); m.chapa(MO,box(-a,zc-a,a,zc+a),yb+.07,cor(CR,.88)); R=6.35; n=16
    facetado(m,MO,[(R+.45,yb),(R+.45,yb+.55),(R+.3,yb+.62),(R+.3,yb+.95),(R,yb+1.02)],c,CR,n,duro=15); w=R*math.tan(PI/n)
    for k in range(n):
        with m.com(rotY(k*math.tau/n),c):
            with m.com(t=(0,0,R)):
                v=vao(0,1.15,23.45,26.55,'c','n',em=0)
                if k%2==0: pano(m,ret(-w,yb+.9,w,27.6),[v],RO,E=.35,fo=CR,em=0,peit=False); arquivolta(m,v,0.,.18,CR,False,False); vidraca(m,v)
                else: pano(m,ret(-w,yb+.9,w,27.6),[],RO,E=.3); rel(m,MO,rinca(-.62,.62,23.5,26.7,.2).difference(rinca(-.48,.48,23.64,26.56,.18)),-.01,.06,CR)
                bl(m,MO,-w-.0,-w+.2,yb+1.,27.55,-.05,.13,CR,'XZ'); bl(m,MO,w-.2,w,yb+1.,27.55,-.05,.13,CR,'xZ')
    facetado(m,MO,[(R+.02,27.3),(R+.1,27.35),(R+.1,27.6),(R+.03,27.62),(R+.03,27.9),(R+.28,28.02),(R+.42,28.14),(R+.42,28.32),(R+.56,28.4),(R+.56,28.55),(R+.3,28.62)],c,CR,n,duro=15)
    facetado(m,MO,[(R+.3,28.55),(R+.34,29.1),(R+.22,30.1),(R-.25,31.3),(R-1.05,32.6),(R-2.1,33.8),(R-3.2,34.75),(R-4.1,35.35)],c,CZ,24,duro=40,nervo=.085,nc='#a9adae')
    facetado(m,MO,[(2.55,35.1),(2.6,35.5),(2.35,35.62),(2.2,36.0),(1.92,36.45)],c,CR,8,duro=25); L='#dcb391'
    for k in range(8):
        with m.com(rotY(k*PI/4),c):
            with m.com(t=(0,0,1.62)): q=1.62*math.tan(PI/8); v=vao(0,.62,36.9,39.3,'c','e',em=0); pano(m,ret(-q,36.35,q,39.75),[v],L,E=.24,em=0,mat=MO); rel(m,MO,v['c'].buffer(.1).difference(uni(v['c'],box(-9,0,9,36.9))),-.01,.05,cor(L,1.1))
        a=k*PI/4+PI/8; m.torno(MO,[(.15,36.4),(.13,36.6),(.11,39.2),(.18,39.45),(.18,39.6)],(math.cos(a)*1.86,0,zc+math.sin(a)*1.86),cor(L,1.08),7)
    facetado(m,MO,[(1.66,39.55),(1.95,39.6),(1.95,39.85),(2.12,39.98),(2.12,40.15),(1.75,40.25)],c,cor(L,1.06),8,duro=15); m.torno('ouro',[(1.72,40.2),(1.76,40.5),(1.62,41.1),(1.25,41.6),(.7,41.9),(.42,41.98),(.5,42.1),(.34,42.2),(.36,42.45)],c,OU,16,duro=40)
    santo(m,0,42.4,zc,1.95,OU,'ouro'); m.torno('ouro',[(.0,44.35),(.16,44.35),(.2,44.5),(.1,44.55),(0,44.7)],c,OU,7); [m.tubo('ouro',[(math.cos(t)*.42,43.95+math.sin(t)*.42,zc-.05),(math.cos(t)*.62,43.95+math.sin(t)*.62,zc-.05)],.025,OU,4,False) for t in np.linspace(0,PI,7)]
def ergue(m):
    _meio(m); _nave(m); _cupula(m)
    for s in(-1,1): _asa(m,s); _torre(m,s); _braco(m,s)
