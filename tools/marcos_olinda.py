"""Marcos do circuito Ladeira da Sé, um por função, levantados de fotos de rua e do contorno do mapa.
Referencial de cada um: origem no chão, no meio da fachada principal; x para a direita de quem olha, y para cima, z para fora (o prédio vai para z negativo)."""
import math, random, numpy as np, shapely, shapely.affinity
from shapely.geometry import Polygon, box, Point, LineString
from malha import *
from marcos import telhado, texto
from casario import X, Y, Z, MO, contorno, folha, anel, cimalha, barras, balaustres, sacada_ferro, telhas_borda, pinha, rasas
TL='#f3dccb'      # telha de barro: a cor multiplica a textura
def vao(x,w,a,b,arco='c',f='v',**k): return dict(x=x,w=w,a=a,b=b,arco=arco,f=f,**k)
def ret(x0,y0,x1,y1): return box(min(x0,x1),min(y0,y1),max(x0,x1),max(y0,y1))
def nasce(v): return v['b']-min(v['w']/2,(v['b']-v['a'])*.6) if v['arco'] in 'ch' else v['b']-.17*v['w'] if v['arco']=='a' else v['b']      # altura em que o arco começa
def bandeira(m,v,z,cv,cr):
    """bandeira de meia-lua: vidro escuro, raios e meia argola de madeira pintada"""
    y=nasce(v); r=v['w']/2; q=v['c'].intersection(ret(-999,y,999,999)); folha(m,q,z-.02,cv,0.,1,1); m.caixa('madeira',(v['x'],y,z+.02),(v['w'],.08,.09),cr,faces='YyZ')
    for a in np.linspace(0,math.pi,7)[1:-1]: m.tubo('madeira',[(v['x']+math.cos(a)*r*.34,y+math.sin(a)*r*.34,z+.02),(v['x']+math.cos(a)*r*.97,y+math.sin(a)*r*.97,z+.02)],.017,cr,4,False)
    m.tubo('madeira',[(v['x']+math.cos(a)*r*.34,y+math.sin(a)*r*.34,z+.02) for a in np.linspace(0,math.pi,9)],.018,cr,4,False)
def pano(m,W,V,col,z=0.,E=.36,mat='parede',fr='#f5f3ec',fo='#2f6f86',arq=False,em=.15,peit=True):
    """parede W (contorno no plano da fachada) com os vãos recortados de verdade, molduras e folhas recuadas. arq: a moldura só acompanha o arco, a partir de onde ele nasce"""
    for v in V: v['c']=Polygon([(x+v['x'],y) for x,y in contorno(v['arco'],v['w'],v['a'],v['b'])]).buffer(0)
    m.perfil(mat,W.difference(shapely.union_all([v['c'] for v in V])) if V else W,(0,0,z-E),X,Y,Z,E,col)
    for v in V:
        c=v['c']; f=v['f']; cf=v.get('fr',fr); lf=v.get('fo',fo); zf=z-min(.24,E-.05); porta=v.get('porta',False); e=v.get('em',em); y=nasce(v)
        if e>0:
            corte=y-.02 if arq and v['arco'] in 'ch' else v['a'] if porta else None
            anel(m,v.get('mm',MO),c,e,z-.01,.075,cf,corta=corte); anel(m,v.get('mm',MO),c,.04,z-.01,.11,cf,corta=corte)
            if not porta and peit: m.caixa(v.get('mm',MO),(v['x'],v['a']-.06,z+.05),(v['w']+(.30 if arq else 2*e+.10),.12,.16),cf,faces='xXYyZ')
        if f=='n': continue
        x0,y0,x1,y1=c.bounds; m.quad('parede',(x0-.1,y0-.05,z-E-.03),(x1+.1,y0-.05,z-E-.03),(x1+.1,y1+.1,z-E-.03),(x0-.1,y1+.1,z-E-.03),'#1d1b19')      # fundo escuro: de longe o jogo esconde as folhas, e sem ele se veria o céu pela janela
        cj=c
        if v.get('ban'): bandeira(m,v,zf,'#39434a',v.get('cr',lf)); cj=c.intersection(ret(-999,-999,999,y))
        anel(m,'madeira',c,.06,zf-.01,.07,lf,False,v['a']+.001 if porta else None); yb=cj.bounds[3]; h=yb-v['a']; w=v['w']
        if f=='v': folha(m,cj,zf,lf,.35,2 if w>.72 else 1,2 if h>1.5 else 1)
        elif f=='m': folha(m,cj,zf,lf,1.,2 if w>.82 else 1,4 if h>1.9 else 2)
        elif f=='g': folha(m,cj,zf,lf,0.,2 if w>.7 else 1,3 if h>1.5 else 2)
        elif f=='vg':      # veneziana embaixo, vidraça em cima
            k=v['a']+h*.52; folha(m,cj.intersection(ret(-999,-999,999,k)),zf,lf,.35,2,1); folha(m,cj.intersection(ret(-999,k,999,999)),zf,lf,0.,4,2); m.caixa('madeira',(v['x'],k,zf+.02),(w,.07,.07),lf,faces='YyZ')
        elif f=='e': folha(m,cj,zf,'#14120f',0.,1,1)      # vão escuro
        if w>.72 and f not in 'e': m.caixa('madeira',(v['x'],(v['a']+yb)/2,zf+.03),(.06,h,.06),lf,faces='xXZ')
        if v.get('grade'): barras(m,v['x']-w/2,v['x']+w/2,v['a']+.03,v['b']-.03,z-.06,v['grade'],.13,.02,(0.,.5,1.),poly=c)
def lado(m,s,x,D,z=0.):
    """referencial de um lado do prédio: s=-1 o da esquerda, 1 o da direita. Lá dentro, x vai de -D/2 a D/2"""
    return m.com(rotY(s*math.pi/2),(x,0,z-D/2))
def rampa_moldada(m,a,b,z,col,k=1.,perf=((0,0),(.10,.02),(.10,.10),(.20,.16),(.20,.26),(0,.30))):
    """cornija inclinada de frontão, de a até b (pontos no plano da fachada), com perfil"""
    a,b=np.array(a,float),np.array(b,float); d=(b-a)/np.hypot(*(b-a)); n=np.array([-d[1],d[0]]) if d[0]>0 else np.array([d[1],-d[0]])
    P=[(z+p*k,q*k) for p,q in perf]
    for (z0,h0),(z1,h1) in zip(P,P[1:]):
        q=[(*(a+n*h0),z0),(*(b+n*h0),z0),(*(b+n*h1),z1),(*(a+n*h1),z1)]; m.quad(MO,*(q if d[0]>0 else q[::-1]),col)
def pilastra(m,x,w,a,b,col,z=0.,e=.10,cap=True):
    m.caixa(MO,(x,(a+b)/2,z+e/2),(w,b-a,e),col,faces='xXYZ')
    if cap: m.caixa(MO,(x,b-.10,z+e/2+.03),(w+.14,.20,e+.08),col,faces='xXYyZ'); m.caixa(MO,(x,b-.30,z+e/2+.01),(w+.08,.07,e+.04),col,faces='xXYyZ')
def bloco(m,x,w,a,b,z,e,col): m.caixa('pedra',(x,(a+b)/2,z+e/2),(w,b-a,e),col,faces='xXYyZ'); m.caixa('pedra',(x,b-.09,z+e/2+.03),(w+.12,.18,e+.10),cor(col,1.06),faces='xXYyZ')
# ------------------------------------------------------------------ Prefeitura (Palácio dos Governadores), Rua de São Bento
def prefeitura(m):
    """23,4 m de frente (mapa). Na pista ela sobe 15% (sy): 9,8 m até a platibanda e 11,9 no frontão, no meio das três medidas tiradas das fotos (platibanda de 8,5 a 10,3 m, frontão de 10,3 a 13,2). Corpo da frente com três janelas de lado e uma ala recuada para o sul, como na foto. Estimados: a ala, o lado do fundo e as águas do telhado"""
    k=23.4/34.4      # o desenho foi feito com 34,4 m de frente, em outra régua
    with m.com(np.eye(3)*k,(0,0,0)): palacio(m,9.6/k)
    with m.com(np.eye(3)*k,(-11.7-2.25,0,-14.2)): ala_palacio(m,4.6/k,6.8/k)      # na foto ela avança mais: aqui a rua, alargada para a corrida, passaria por dentro
def ala_palacio(m,L,D):
    F=.95; CW='#f3dfb2'; BR_='#f7f5ef'; AZ='#28586a'; PE='#8a8378'; FE='#c3c9cb'; y1=6.35; y2=6.86; t0=10.8; h=L/2
    def face(L,X_,porta=None):
        V=[vao(x,1.5,F+1.15,F+4.05,ban=1,f='vg') for x in X_ if x!=porta]+[vao(x,1.5,y2-.08,9.98,ban=1,porta=True,f='v') for x in X_]+([vao(porta,2.0,F,4.4,'r','m',porta=True)] if porta is not None else [])
        for v in V: v['cr']='#dfe8ea'
        pano(m,ret(-L/2,-6,L/2,t0+.1),V,CW,fr=BR_,fo=AZ,arq=True,em=.2); m.caixa('pedra',(0,F,.07),(L,.16,.16),PE,faces='xXYyZ'); cimalha(m,-L/2,L/2,y1,BR_,1.05); cimalha(m,-L/2-.05,L/2+.05,t0,BR_,1.9)
        m.perfil('parede',ret(-L/2,11.4,L/2,12.1),(0,0,-.32),X,Y,Z,.32,CW); m.caixa(MO,(0,12.15,-.16),(L+.1,.13,.46),BR_,faces='xXYyzZ'); [sacada_ferro(m,x,y2,1.9,BR_,FE,.5,.98) for x in X_]
    face(L,(.5,),.5)
    with lado(m,-1,-h,D): face(D,(-2.5,2.5))
    with lado(m,1,h,D): m.perfil('parede',ret(-D/2,-6,D/2,12.1),(0,0,-.32),X,Y,Z,.32,CW); rasas(m,-D/2,D/2,((F+1.15,F+4.05),(7.3,9.98)),AZ,BR_,3.6,1.5)
    with m.com(rotY(math.pi),(0,0,-D)): m.perfil('parede',ret(-L/2,-6,L/2,12.1),(0,0,-.32),X,Y,Z,.32,CW); rasas(m,-L/2,L/2,((F+1.15,F+4.05),(7.3,9.98)),AZ,BR_,3.4,1.5,1.2)
    telhado(m,box(-h+.4,-D+.4,h-.4,-.4),11.5,TL,.0,.36)
def palacio(m,D):
    L=34.4; h=L/2; F=.95; CW='#f3dfb2'; BR_='#f7f5ef'; AZ='#28586a'; PE='#8a8378'; PO='#a89880'; FE='#c3c9cb'; y1=6.35; y2=6.86; t0=10.8; t1=11.62; tp=12.5; x2=7.55
    JX=(-13.95,-10.25,10.25,13.95); JC=(-4.75,4.75)
    V=[vao(x,1.6,F+1.15,F+4.05,ban=1,f='vg') for x in JX+JC]+[vao(x,1.5,y2-.08,9.98,ban=1,porta=True,f='v') for x in JX+(-4.6,0,4.6)]+[vao(0,2.15,F,5.25,ban=1,porta=True,f='m',em=0)]
    for v in V: v['cr']='#dfe8ea'
    pano(m,ret(-h,-4,h,t0+.1),V,CW,fr=BR_,fo=AZ,arq=True,em=.2)
    # base: muro cor de creme até o friso de pedra, faixa branca acima dele
    for a,b in((-h,-1.95),(1.95,h)):
        m.caixa('pedra',((a+b)/2,F,.07),(b-a,.16,.16),PE,faces='xXYyZ'); m.caixa(MO,((a+b)/2,F+.38,.025),(b-a,.60,.05),BR_,faces='xXYZ')
        m.caixa('parede',((a+b)/2,F/2-2.05,.03),(b-a,F+4,.06),cor(CW,.97),faces='xXZ')
    # faixas na altura em que nascem os arcos, entalhes entre andares e cimalha
    for y,vs in((nasce(V[0]),V[:6]+[V[-1]]),(nasce(V[6]),V[6:13])):
        q=ret(-h,y-.08,h,y+.08).difference(shapely.union_all([ret(v['x']-v['w']/2-(.75 if v['w']>2 else .02),0,v['x']+v['w']/2+(.75 if v['w']>2 else .02),99) for v in vs])); m.perfil(MO,q,(0,0,-.01),X,Y,Z,.075,BR_)
    cimalha(m,-h-.02,h+.02,y1,BR_,1.05); m.caixa(MO,(0,y2-.09,.05),(L,.18,.22),BR_,faces='xXYyZ'); cimalha(m,-h-.05,h+.05,t0,BR_,2.3); m.caixa(MO,(0,t0-.22,.03),(L,.10,.10),BR_,faces='xXYyZ')
    # pilastras brancas com pé de pedra
    for x,w,g in((-h+.55,1.1,1.65),(-x2,.62,1.3),(x2,.62,1.3),(h-.55,1.1,1.65)):
        pilastra(m,x,w,F+.1,y1,BR_); pilastra(m,x,w,y2,t0-.02,BR_); bloco(m,x,w+.16,F-.02,F+g,0,.22,PE)
    # platibanda e frontão
    for a,b in((-h,-x2),(x2,h)):
        m.perfil('parede',ret(a,t1-.1,b,tp),(0,0,-.32),X,Y,Z,.32,CW); m.caixa(MO,((a+b)/2,tp+.05,-.16),(b-a+.1,.13,.46),BR_,faces='xXYyzZ'); [m.caixa(MO,(x,(t1+tp)/2,.02),(.62,tp-t1,.08),BR_,faces='xXYZ') for x in(a+.31,(a+b)/2,b-.31)]
    ap=(0,t1+3.5); T=Polygon([(-x2,t1-.02),(x2,t1-.02),(x2,t1+.10),ap,(-x2,t1+.10)]); m.perfil('parede',T,(0,0,-.32),X,Y,Z,.32,CW)
    for s in(-1,1): rampa_moldada(m,(s*(x2+.42),t1-.02),(0,ap[1]+.02),.0,BR_,1.7)
    m.torno(MO,[(.12,0),(.16,.1),(.07,.2),(.18,.42),(.10,.62),(0,.75)],(0,ap[1]+.45,-.1),BR_,8)
    # telhado: quatro águas atrás da platibanda e a água dupla que sai do frontão
    telhado(m,box(-h+.35,-D+.3,h-.35,-.36),t1-.35,TL,0.,.42)
    for s in(-1,1):
        a,b=(s*x2,t1+.02),(0,ap[1]-.05); lg=math.hypot(x2,b[1]-a[1]); q=[(a[0],a[1],-.33),(b[0],b[1],-.33),(b[0],b[1],-D/2),(a[0],a[1],-D/2)]; uv=[(0,lg),(0,0),(D/2,0),(D/2,lg)]
        m.quad('telha',*(q[::-1] if s>0 else q),TL,uv[::-1] if s>0 else uv)
    # portal: arco de pedra lavrada entre duas colunas que sustentam a sacada
    c=V[-1]['c']; anel(m,'pedra',c,.36,-.02,.16,PO,corta=F); anel(m,'pedra',c,.12,-.02,.24,cor(PO,1.06),corta=F)
    for s in(-1,1):
        x=s*1.78; m.caixa('pedra',(x,F+.12,.22),(.86,1.75,.62),cor(PO,.9),faces='xXYZ'); m.caixa('pedra',(x,F+1.02,.22),(.98,.14,.74),PO,faces='xXYyZ'); m.torno('pedra',[(.30,0),(.30,.12),(.235,.22),(.25,1.6),(.215,4.05),(.30,4.15),(.30,4.3)],(x,F+1.08,.24),PO,14); m.caixa('pedra',(x,F+5.52,.22),(.74,.30,.66),PO,faces='xXYyZ')
        m.caixa('pedra',(s*1.25,nasce(V[-1])+.02,.10),(.62,.16,.30),cor(PO,1.05),faces='xXYyZ')
    m.caixa('pedra',(0,F+5.62,.20),(4.3,.24,.52),PO,faces='xXYyZ')
    for i in range(5): m.caixa('pedra',(0,F-.19*i-2,.12+i*.31),(2.7+i*.06,4.,.33),cor(PO,.92-.02*(i%2)),faces='xXYZ')
    # sacadas de ferro claro: uma por janela nas pontas, uma corrida no meio
    for x in JX: sacada_ferro(m,x,y2,2.45,BR_,FE,.72,.98)
    sacada_ferro(m,0,y2,11.7,BR_,FE,.95,.98)
    for i,x in enumerate((-1.5,0,1.5)): m.tubo('metal',[(x,y2+.2,.85),(x*1.12,y2+3.1,1.75)],.025,'#d8dadb',6)
    # lados e fundo
    for s in(-1,1):
        with lado(m,s,s*h,D):
            JL=(D/2-3.1,D/2-7.0,D/2-10.9); VL=[vao(x,1.5,F+1.15,F+4.05,ban=1,f='vg') for x in JL]+[vao(x,1.5,y2-.08,9.98,ban=1,porta=True,f='v') for x in JL] if s<0 else []
            pano(m,ret(-D/2,-4,D/2,t0+.1),[dict(v,cr='#dfe8ea') for v in VL],CW,fr=BR_,fo=AZ,arq=True,em=.2); m.caixa('pedra',(0,F,.07),(D,.16,.16),PE,faces='xXYyZ'); cimalha(m,-D/2,D/2,y1,BR_,1.05); cimalha(m,-D/2,D/2+.02,t0,BR_,2.3); m.perfil('parede',ret(-D/2,t1-.1,D/2,tp),(0,0,-.32),X,Y,Z,.32,CW); m.caixa(MO,(0,tp+.05,-.16),(D,.13,.46),BR_,faces='xXYyzZ')
            if s<0: pilastra(m,D/2-.55,1.1,F+.1,y1,BR_); pilastra(m,D/2-.55,1.1,y2,t0-.02,BR_); bloco(m,D/2-.6,1.26,F-.02,F+1.65,0,.22,PE); [sacada_ferro(m,v['x'],y2,1.9,BR_,FE,.5,.98) for v in VL[3:]]
    m.quad('parede',(h,-4,-D),(-h,-4,-D),(-h,tp,-D),(h,tp,-D),CW)
    with lado(m,1,h,D): rasas(m,-D/2,D/2,((F+1.15,F+4.05),(7.3,9.98)),AZ,BR_,3.9,1.5,1.8)
    with m.com(rotY(math.pi),(0,0,-D)): rasas(m,-h,h,((F+1.15,F+4.05),(7.3,9.98)),AZ,BR_,4.1,1.5,1.9); cimalha(m,-h,h,y1,BR_,1.05); cimalha(m,-h,h,t0,BR_,2.3)
# ------------------------------------------------------------------ Mercado Eufrásio Barbosa, Largo do Varadouro
def galpao(m,x0,x1,z0,z1,yb,ab,col=TL,par='#e9e6dc',frente=True):
    """telhado de duas águas com a cumeeira para dentro do lote (perpendicular à fachada); ab = altura do beiral"""
    c=(x0+x1)/2; lg=math.hypot(c-x0,ab-yb)
    m.quad('telha',(x0,yb,z0),(c,ab,z0),(c,ab,z1),(x0,yb,z1),col,[(0,lg),(0,0),(z0-z1,0),(z0-z1,lg)]); m.quad('telha',(c,ab,z0),(x1,yb,z0),(x1,yb,z1),(c,ab,z1),col,[(0,0),(0,lg),(z0-z1,lg),(z0-z1,0)]); m.tubo('telha',[(c,ab+.03,z0),(c,ab+.03,z1)],.13,cor(col,.92),6)
    m.tris('parede',[[(x1,yb,z1),(x0,yb,z1),(c,ab,z1)]],par)
def comprido(m,x0,x1,z0,D,yb,incl,col=TL,par='#e9e6dc',oit=(1,1)):
    """telhado de duas águas com a cumeeira paralela à rua, atrás da platibanda"""
    c=D/2; yc=yb+c*incl; h=c*math.hypot(1,incl)
    m.quad('telha',(x0,yb,z0),(x1,yb,z0),(x1,yc,z0-c),(x0,yc,z0-c),col,[(x0,h),(x1,h),(x1,0),(x0,0)]); m.quad('telha',(x1,yb,z0-D),(x0,yb,z0-D),(x0,yc,z0-c),(x1,yc,z0-c),col,[(-x1,h),(-x0,h),(-x0,0),(-x1,0)]); m.tubo('telha',[(x0,yc+.03,z0-c),(x1,yc+.03,z0-c)],.13,cor(col,.92),6)
    for x,s,on in((x0,-1,oit[0]),(x1,1,oit[1])):
        if on: q=[(x,yb-7,z0),(x,yb,z0),(x,yc,z0-c),(x,yb,z0-D),(x,yb-7,z0-D)]; t=[[q[0],q[1],q[2]],[q[0],q[2],q[3]],[q[0],q[3],q[4]]]; m.tris('parede',[p if s>0 else p[::-1] for p in t] if False else [p[::-1] if s>0 else p for p in t],par)
def eufrasio(m):
    """121 m de frente, medidos no mapa e nas fotos de rua, de norte a sul: ala das arcadas (35,8 m), corpo do frontão (20,9), ala dos óculos (43,5) e três oitões (21,9). A frente dobra como no mapa. Alturas pelas fotos, com as portas de 2,85 a 3,55 m como régua. Estimados: fundos, lado norte e profundidade das alas"""
    BR_='#f6f5f0'; AZ='#78b8d8'; PT='#5a2a26'; CZ='#dcd8cc'
    N,J1,J2,J3,A,B,C=(-60.33,0.),(-24.56,-2.07),(-3.82,-.31),(39.79,0.),(44.13,.60),(52.70,-1.22),(60.64,-4.92)      # quinas da frente, no referencial do marco
    def ala(P,Q): dx,dz=Q[0]-P[0],Q[1]-P[1]; L=math.hypot(dx,dz); return L,m.com(np.array([[dx/L,0,-dz/L],[0,1,0],[dz/L,0,dx/L]]),(P[0],0,P[1]))
    def faixas(x0,x1,ys,z=0.,e=.09):
        for y,t in ys: m.caixa(MO,((x0+x1)/2,y,z+e/2-.01),(x1-x0,t,e),AZ,faces='xXYyZ')
    def pil(x,b,w=.36,z=0.,pe=1.1): m.caixa(MO,(x,b/2-.2,z+.05),(w,b+.4,.14),AZ,faces='xXYZ'); m.caixa(MO,(x,pe/2-.2,z+.08),(w+.16,pe+.4,.24),AZ,faces='xXYZ'); m.caixa(MO,(x,b-.07,z+.08),(w+.16,.15,.24),AZ,faces='xXYyZ')
    def pilha(X,y0,y1,w=.28):
        for x in X: m.caixa(MO,(x,(y0+y1)/2,.05),(w,y1-y0,.12),AZ,faces='xXYZ')
    porta=lambda x,w,b,e=.2:vao(x,w,.12,b,'c','m',porta=True,ban=1,cr='#6a3a3c',fo=PT,fr=AZ,em=e)
    barra=lambda x0,x1,h=.55,z=0.:m.caixa(MO,((x0+x1)/2,h/2-.2,z+.03),(x1-x0,h+.4,.08),AZ,faces='xXYZ')
    def lampiao(x,y,z=0.): m.tubo('ferro',[(x,y,z),(x,y+.18,z+.35),(x,y+.1,z+.5)],.018,'#1d2124',5); m.torno('lampada',[(.07,-.34),(.12,-.06),(.12,-.05)],(x,y+.06,z+.5),'#fff0cf',6); m.torno('ferro',[(.14,-.05),(.05,.07),(0,.11)],(x,y+.06,z+.5),'#1d2124',6)
    H=6.24; furos=lambda W,Q:W.difference(shapely.union_all(Q))
    def oculos(Q,cego=()):
        for q in Q: anel(m,MO,q,.17,-.01,.08,AZ); folha(m,q,-.22,'#15130f',0.,1,1)
        for q in cego: anel(m,MO,q,.17,-.01,.08,AZ)
    # A: arcada de catorze portas entre pilastras, com um óculo redondo em cima de cada uma
    L,q=ala(N,J1)
    with q:
        XA=[2.11,4.0,5.97,7.85,9.79,11.7,13.65,15.67,18.44,20.24,22.15,24.04,27.3]; P=[.2,5.05,10.8,16.96,25.4,29.2,L-.2]; G=[Point(x,4.07).buffer(.30,10) for x in XA+[32.75]]
        pano(m,furos(ret(0,-4,L,H),G),[porta(x,1.05,2.85,.24) for x in XA]+[porta(32.75,1.6,3.3)],BR_,fr=AZ,fo=PT); oculos(G)
        faixas(0,L,((3.64,.18),(4.60,.16),(6.16,.15))); cimalha(m,0,L,4.86,AZ,.8); barra(0,L)
        for x in P: pil(x,3.55)
        pilha([(a+b)/2+k*(b-a)/6 for a,b in zip(P,P[1:]) for k in(-1,1)]+P,5.24,6.1); comprido(m,0,L,-.05,9.4,6.02,.40,oit=(0,1)); lampiao(4.95,4.95); lampiao(29.3,4.95)
        # a quina norte é cortada, com uma porta grande, e a empena desse lado passa da platibanda
    k=2.3; L,q=ala((N[0]-k,N[1]-k),N)
    with q: pano(m,ret(0,-4,L,H),[porta(L/2,1.15,2.95)],BR_,fr=AZ,fo=PT); faixas(0,L,((3.64,.18),(4.60,.16),(6.16,.15))); cimalha(m,0,L,4.86,AZ,.8); barra(0,L); pil(.25,3.55); pil(L-.25,3.55)
    L,q=ala((N[0]-k,N[1]-k-9.4),(N[0]-k,N[1]-k))
    with q:
        pano(m,Polygon([(0,-4),(L,-4),(L,H),(L/2,8.25),(0,H)]),[porta(x,1.05,2.85) for x in(1.8,4.7,7.6)]+[vao(x,1.0,4.3,6.0,'c','g',fo='#3a2426',fr=AZ,em=.18) for x in(3.3,6.1)],BR_,fr=AZ,fo=PT); faixas(0,L,((3.64,.18),)); barra(0,L)
        for s in(-1,1): rampa_moldada(m,(L/2+s*(L/2+.05),H-.02),(L/2,8.27),0,AZ,.7)
    m.quad('telha',(N[0]-k,6.02,N[1]-k),(N[0],6.02,N[1]-.05),(N[0],7.9,N[1]-4.75),(N[0]-k,7.9,N[1]-k-4.7),TL,[(0,5),(2.3,5),(2.3,0),(0,0)]); m.quad('telha',(N[0],6.02,N[1]-9.45),(N[0]-k,6.02,N[1]-k-9.4),(N[0]-k,7.9,N[1]-k-4.7),(N[0],7.9,N[1]-4.75),TL,[(0,5),(2.3,5),(2.3,0),(0,0)])
    # B: corpo do frontão, um palmo à frente, com cinco janelas em escada sobre cinco portas
    L,q=ala(J1,J2)
    with q:
        c=L/2; z=.28; e0,e1=7.0,9.6; X5=[c+3.27*i for i in(-2,-1,0,1,2)]; W=Polygon([(0,-4),(L,-4),(L,e0),(c,e1),(0,e0)])
        pano(m,W,[porta(x,1.15 if i!=2 else 1.85,2.95 if i!=2 else 3.45,.24) for i,x in enumerate(X5)]+[vao(x,1.1,4.2,b,'c','g',fo='#3a2426',fr=AZ,em=.26) for x,b in zip(X5,(5.8,6.4,6.9,6.4,5.8))],BR_,z=z,E=.5,fr=AZ,fo=PT)
        for x,s in((0,-1),(L,1)): m.quad('parede',*([(x,-4,z-6),(x,-4,z),(x,e0,z),(x,e0,z-6)] if s<0 else [(x,-4,z),(x,-4,z-6),(x,e0,z-6),(x,e0,z)]),BR_)
        faixas(0,L,((3.78,.24),),z); barra(0,L,.55,z)
        for x in(.27,L-.27): pil(x,3.66,.46,z); m.caixa(MO,(x,5.35,z+.04),(.46,3.1,.12),AZ,faces='xXYZ')
        for s in(-1,1): rampa_moldada(m,(c+s*(c+.35),e0-.06),(c,e1+.05),z,BR_,1.3); rampa_moldada(m,(c+s*(c+.05),e0-.34),(c,e1-.27),z-.03,AZ,.45)
        for t,y,h in(('MERCADO',8.05,.44),('EUFRÁSIO BARBOSA',7.5,.34)):
            with m.com(np.eye(3),(c,y,z+.01)): texto(m,'metal_velho',t,h,.05,'#3b2a2a')
        galpao(m,0,L,z-.45,-32.,e0+.02,e1+.05); lampiao(1.2,5.0,z); lampiao(L-1.2,5.0,z); m.quad('parede',(0,-4,-32),(0,-4,-6),(0,e0,-6),(0,e0,-32),CZ); m.quad('parede',(L,-4,-6),(L,-4,-32),(L,e0,-32),(L,e0,-6),CZ); m.quad('parede',(L,-4,-32),(0,-4,-32),(0,e0,-32),(L,e0,-32),CZ)
    # C: a parede comprida, com óculos ovais, três portas e a platibanda de painéis
    oval=lambda x:shapely.affinity.scale(Point(x,2.6).buffer(1,10),.50,.28)
    L,q=ala(J2,J3)
    with q:
        G=[oval(x) for x in(2.42,5.55,11.13,14.29,23.76,27.31,30.15,40.8)]; pano(m,furos(ret(0,-4,L,H),G),[porta(8.37,1.5,3.4),porta(20.7,2.2,3.5),porta(33.77,1.7,3.45)],BR_,fr=AZ,fo=PT); oculos(G,[oval(x) for x in(17.59,37.46)])
        faixas(0,L,((4.72,.15),(5.32,.30),(6.17,.15))); cimalha(m,0,L,4.93,AZ,.55); barra(0,L,.65)
        for x in(16.25,18.74,22.47,24.96,42.8): pil(x,4.62,.32)
        pilha([.5+i*4.24 for i in range(11)],5.45,6.1); comprido(m,0,L,-.05,16.,5.9,.16); lampiao(12.7,5.05); lampiao(31.9,5.05)
        m.quad('parede',(L,-4,-16.05),(0,-4,-16.05),(0,5.9,-16.05),(L,5.9,-16.05),CZ)
        with m.com(rotY(math.pi),(0,0,-16.05)): rasas(m,-L,0,((2.9,4.3),),PT,BR_,4.3,1.5)
    # D: ponta sul, cinco portas entre pilastras e três oitões brancos atrás da platibanda, um para cada dobra da frente
    for i,(P,Q,n) in enumerate(((J3,A,1),(A,B,2),(B,C,2))):
        L,q=ala(P,Q)
        with q:
            t=L/n; pano(m,ret(0,-4,L,H),[porta(t*(j+.5),1.28,3.45,.25) for j in range(n)],BR_,fr=AZ,fo=PT); faixas(0,L,((4.72,.15),(5.32,.30),(6.17,.15))); cimalha(m,0,L,4.93,AZ,.55); barra(0,L)
            for j in range(n+1): x=min(max(j*t,.16),L-.16); pil(x,4.55,.32); pilha([x],5.45,6.1)
            c=L/2; T=Polygon([(.1,H-.3),(L-.1,H-.3),(L-.1,H+.05),(c,7.55),(.1,H+.05)]); m.perfil('parede',T,(0,0,-1.1),X,Y,Z,.3,BR_); galpao(m,.1,L-.1,-.85,-17.,H+.03,7.57)
            for s in(-1,1): rampa_moldada(m,(c+s*(c-.02),H+.03),(c,7.57),-.8,AZ,.5)
            m.quad('parede',(L,-4,-17),(0,-4,-17),(0,H,-17),(L,H,-17),CZ)
            with m.com(rotY(math.pi),(0,0,-17.)): rasas(m,-L,0,((2.9,4.2),),PT,BR_,3.4,1.2,1.0)
            if i==2:      # a empena do sul, branca, de janelinhas altas
                m.quad('parede',(L,-4,0),(L,-4,-17),(L,H,-17),(L,H,0),'#ebe8df')
                for z in(-4.5,-9.5,-14.): m.caixa('madeira',(L+.02,3.6,z),(.06,.7,1.0),'#3a2f2b',faces='XYyzZ')
            if i==1: lampiao(L/2,5.05)
# ------------------------------------------------------------------ peças de igreja: cornija que faz curva, voluta, brasão, cúpula de torre
def cornija_curva(m,pts,z,col,k=1.,mat='pedra',perf=((0,0),(.10,.03),(.10,.12),(.20,.20),(.34,.36),(.34,.48),(.42,.56),(.42,.66),(0,.72))):
    """cornija que acompanha uma linha qualquer da fachada (pontos x,y da esquerda para a direita)"""
    P=np.array(pts,float); G=np.array([[(x,y+q*k,z+p*k) for x,y in P] for p,q in perf]); m.grade(mat,G,col)
    for i,s in((0,-1),(-1,1)):
        t=[(P[i][0],P[i][1]+q*k,z+p*k) for p,q in perf]; c=(P[i][0],P[i][1]+.36*k,z)
        for a,b in zip(t,t[1:]): m.tris(mat,[[c,b,a] if s<0 else [c,a,b]],col)
def costas(m,mat,P,z,col):
    """o verso de uma parede recortada, para quem a vê por trás"""
    m.perfil(mat,shapely.affinity.scale(P,-1,1,origin=(0,0)),(0,0,z),(-1,0,0),Y,(0,0,-1),.01,col)
def voluta(m,x,y,r,z,col,s=1,mat='pedra',voltas=1.35,a0=math.pi/2,e=.085):
    """caracol de pedra: começa por fora, em a0, e enrola para dentro; s = lado para onde gira"""
    T=np.linspace(0,1,int(16*voltas)+2); m.tubo(mat,[(x+s*math.cos(a0+t*voltas*math.tau)*r*(1-.78*t),y+math.sin(a0+t*voltas*math.tau)*r*(1-.78*t),z) for t in T],e*r/.45+.03,col,6)
def cupula(m,c,r,h,col,mat='reboco',n=8,ner='#d9c27a'):
    """cúpula de gomos com nervuras e lanternim"""
    x,y,z=c; m.torno(mat,[(r*1.04,0),(r*1.05,h*.05)]+[(r*math.cos(a),h*(.05+.86*math.sin(a))) for a in np.linspace(0,1.36,8)]+[(r*.18,h*.94),(r*.16,h*1.04),(0,h*1.06)],c,col,n*2,duro=40)
    for i in range(n): a=i*math.tau/n; m.tubo('moldura',[(x+math.cos(a)*r*math.cos(b)*1.01,y+h*(.05+.86*math.sin(b)),z+math.sin(a)*r*math.cos(b)*1.01) for b in np.linspace(0,1.36,7)],.05*r/1.3+.02,ner,5,False)
    m.torno('pedra',[(r*.20,h*1.02),(r*.10,h*1.12),(r*.15,h*1.24),(0,h*1.36)],c,'#6f675a',8)
def cruz_ferro(m,x,y,z,h,col='#2b2a28'):
    m.tubo('ferro',[(x,y,z),(x,y+h,z)],.045,col,6); m.tubo('ferro',[(x-h*.30,y+h*.66,z),(x+h*.30,y+h*.66,z)],.04,col,6)
    for a,b in((0,h),(-h*.3,h*.66),(h*.3,h*.66)): m.esfera('ferro',(x+a,y+b,z),(.07,)*3,col,6,5)
def finial(m,x,y,z,h,col): m.torno('pedra',[(.26*h,0),(.26*h,.10*h),(.17*h,.14*h),(.12*h,.36*h),(.10*h,.44*h),(.19*h,.56*h),(.18*h,.66*h),(.08*h,.74*h),(.13*h,.84*h),(.09*h,.94*h),(0,h)],(x,y,z),col,8)
def moldura_pedra(m,c,e,z,p,col,corta=None): anel(m,'pedra',c,e,z,p,col,corta=corta); anel(m,'pedra',c,e*.35,z,p+.05,cor(col,1.05),corta=corta)
def ala(m,L,H,D,V,col,fr,fo,telha=TL,yb=-4.,incl=.42,beira=.45,fundo=True,oit=(1,1),em=.13,longe=False):
    """ala de convento: parede com janelas em z=0, telhado de duas águas com beiral e cachorrada simples"""
    pano(m,ret(-L/2,yb,L/2,H),V,col,fr=fr,fo=fo,em=em,peit=not longe)
    if longe: m.caixa(MO,(0,H-.12,.12),(L,.24,.26),fr,faces='yZ')
    else: cimalha(m,-L/2,L/2,H-.32,fr,.95); telhas_borda(m,-L/2,L/2,H-.02,beira+.06,telha)
    c=D/2; yf=H+.10-beira*incl; yc=H+.10+c*incl; h=(c+beira)*math.hypot(1,incl)
    for s in(1,-1):
        z0,z1=(beira,-c) if s>0 else (-D-beira,-c); a,b=(-L/2,L/2) if s>0 else (L/2,-L/2); m.quad('telha',(a,yf,z0),(b,yf,z0),(b,yc,z1),(a,yc,z1),telha,[(a*s,h),(b*s,h),(b*s,0),(a*s,0)])
    m.tubo('telha',[(-L/2,yc+.03,-c),(L/2,yc+.03,-c)],.13,cor(telha,.92),6)
    if fundo: m.quad('parede',(L/2,yb,-D),(-L/2,yb,-D),(-L/2,H+.1,-D),(L/2,H+.1,-D),col,[(0,-yb),(L,-yb),(L,-H),(0,-H)])
    R=sorted({(v['a'],v['b']) for v in V})
    if fundo and R:
        with m.com(rotY(math.pi),(0,0,-D)): rasas(m,-L/2,L/2,R,fo,fr,3.5,1.1,.8)
    for x,s,on in((-L/2,-1,oit[0]),(L/2,1,oit[1])):
        if on and R:
            with lado(m,s,x,D): rasas(m,-D/2,D/2,R,fo,fr,3.6,1.1,1.6)
        if on: q=[(x,yb,0),(x,yb,-D),(x,H+.1,-D),(x,yc,-c),(x,H+.1,0)]; m.tris('parede',[(p if s>0 else p[::-1]) for p in([q[0],q[1],q[2]],[q[0],q[2],q[4]],[q[4],q[2],q[3]])],col,[[(p[2],-p[1]) for p in (w if s>0 else w[::-1])] for w in([q[0],q[1],q[2]],[q[0],q[2],q[4]],[q[4],q[2],q[3]])])
# ------------------------------------------------------------------ Mosteiro de São Bento: a fachada que fecha a Rua de São Bento e as alas que se veem da avenida
def bento(m):
    """lado norte de 62 m (mapa): igreja de 13,6 m, torre de 4,6 m e a ala do mosteiro; 12,4 m na cornija, 18,3 m no frontão e 21,8 m na cruz da torre, por proporção de duas fotos (porta de 3,2 m). As alas do fundo e as janelas delas são estimativa"""
    BR_='#f0eee6'; PE='#c4aa7e'; ES='#625a4d'; VD='#41695b'; a=13.1; t=26.6; d=31.2; c=20.2
    # paredes, portas e janelas
    V=[vao(16.3,1.75,.15,3.55,'a','m',porta=True,em=0),vao(24.1,1.75,.15,3.55,'a','m',porta=True,em=0),vao(c,2.05,.15,3.95,'r','m',porta=True,em=0),vao(16.3,1.65,6.1,9.5,'r','g',em=0),vao(24.1,1.65,6.1,9.5,'r','g',em=0),vao(28.95,1.25,.15,2.85,'r','m',porta=True,em=0),vao(28.95,1.3,6.2,9.2,'r','g',em=0)]
    oc=Point(c,8.95).buffer(.98,16); yc=lambda x:11.55+.95*(lambda u:.5-.5*math.cos(math.pi*u))(min(1,max(0,(5.7-abs(x-c))/3.4))); lin=[(x,yc(x)) for x in np.linspace(a,t,41)]
    pano(m,Polygon([(a,-4),(d,-4),(d,11.6),(t,11.6)]+lin[::-1]).buffer(0).difference(oc),V,BR_,E=.6,fo=VD); folha(m,oc,-.4,'#1b1917',0.,1,1)
    for q in V[:2]:      # portas laterais: moldura de arco abatido com concha e tabela em cima
        x=q['x']; moldura_pedra(m,q['c'],.34,-.02,.14,PE,corta=.15); K=Polygon([(-1.35,0),(1.35,0),(1.2,.22),(.95,.30),(.62,.62),(.50,1.10),(.62,1.32),(-.62,1.32),(-.50,1.10),(-.62,.62),(-.95,.30),(-1.2,.22)]); m.perfil('pedra',K,(x,3.86,-.02),X,Y,Z,.10,PE); m.caixa('pedra',(x,5.22,.10),(1.55,.12,.24),PE,faces='xXYyZ'); [m.tubo('pedra',[(x,4.1,.10),(x+math.cos(b)*.36,4.1+math.sin(b)*.36,.12)],.045,cor(PE,1.05),5) for b in np.linspace(.35,2.8,6)]
    for q in V[3:5]+V[6:]:      # janelas de cima: moldura, verga com cornija, concha e avental
        x,w=q['x'],q['w']; moldura_pedra(m,q['c'],.27,-.02,.13,PE); cimalha(m,x-w/2-.52,x+w/2+.52,q['b']+.42,PE,.85,mat='pedra'); m.caixa('pedra',(x,q['a']-.30,.10),(w+.95,.16,.34),ES,faces='xXYyZ'); m.perfil('pedra',Polygon([(-.95,0),(.95,0),(.7,-.42),(.3,-.35),(0,-.62),(-.3,-.35),(-.7,-.42)]),(x,q['a']-.36,-.02),X,Y,Z,.09,PE)
        if q is not V[6]: [m.tubo('pedra',[(x,q['b']+.72,.10),(x+math.cos(b)*.62,q['b']+.72+math.sin(b)*.42,.14)],.06,PE,5) for b in np.linspace(.12,3.02,8)]
    q=V[5]; moldura_pedra(m,q['c'],.24,-.02,.12,PE,corta=.15); cimalha(m,28.95-1.2,28.95+1.2,3.35,ES,.8,mat='pedra')
    # portal: pilastras, entablamento e frontão curvo
    q=V[2]; moldura_pedra(m,q['c'],.30,-.02,.16,PE,corta=.15)
    for s in(-1,1): m.caixa('pedra',(c+s*1.62,2.35,.14),(.52,4.7,.34),PE,faces='xXYZ'); m.torno('pedra',[(.44,0),(.46,.25),(.36,.42),(.42,.62),(.34,.80),(.34,.9)],(c+s*1.62,.0,.18),cor(PE,.95),8); m.caixa('pedra',(c+s*1.62,4.62,.16),(.68,.20,.46),PE,faces='xXYyZ')
    m.caixa('pedra',(c,4.95,.14),(3.9,.50,.34),PE,faces='xXYyZ'); A=[(c+math.sin(u)*2.75,5.28+.95*math.cos(u*1.05)) for u in np.linspace(-1.1,1.1,15)]; A=[(c+(x-c)*2.35/(2.75*math.sin(1.1)),max(5.22,y)) for x,y in A]; m.perfil('pedra',Polygon(A+[(c+2.3,5.18),(c-2.3,5.18)]).buffer(0),(0,0,-.02),X,Y,Z,.26,cor(PE,1.03)); cornija_curva(m,A,.20,ES,.62)
    [m.tubo('pedra',[(c,5.35,.26),(c+math.cos(b)*.42,5.35+math.sin(b)*.42,.28)],.05,PE,5) for b in np.linspace(.3,2.84,6)]
    # óculo com raios de madeira e o quadro de pedra de pontas recortadas
    Q=shapely.union_all([Point(c,8.95).buffer(1.38,16),box(c-1.95,8.0,c+1.95,9.9).difference(shapely.union_all([Point(c+s*1.95,8.95+k*.0).buffer(.0001) for s in(-1,1) for k in(0,)])),Polygon([(c-1.15,10.75),(c+1.15,10.75),(c+.8,10.0),(c+.8,8),(c+.55,6.5),(c+1.6,6.15),(c-1.6,6.15),(c-.55,6.5),(c-.8,8),(c-.8,10.0)])]).difference(shapely.union_all([Point(c+s*1.35,y).buffer(r,10) for s in(-1,1) for y,r in((10.42,.46),(7.30,.62))]+[Point(c+s*2.05,8.95).buffer(.52,10) for s in(-1,1)])).difference(oc); m.perfil('pedra',Q,(0,0,-.02),X,Y,Z,.10,PE); moldura_pedra(m,oc,.26,-.02,.18,PE)
    for b in np.arange(24)*math.tau/24: m.tubo('madeira',[(c+math.cos(b)*.2,8.95+math.sin(b)*.2,-.2),(c+math.cos(b)*.96,8.95+math.sin(b)*.96,-.24)],.032,'#a98a55',4,False)
    m.torno('madeira',[(.24,0),(.16,.10),(0,.14)],(0,0,0),'#b0905a',10) if False else m.esfera('madeira',(c,8.95,-.18),(.22,.22,.12),'#b0905a',10,8)
    # pilastras de cantaria, com pé alto
    for x,w in((a+.75,1.5),(t+.35,1.15),(d-.5,1.0)): m.caixa('pedra',(x,5.6,.09),(w,12.,.22),PE,faces='xXYZ'); m.caixa('pedra',(x,1.0,.14),(w+.22,3.4,.34),cor(PE,.80),faces='xXYZ'); m.caixa('pedra',(x,2.75,.17),(w+.34,.20,.42),cor(PE,.92),faces='xXYyZ'); m.caixa('pedra',(x,11.2,.13),(w+.24,.30,.34),PE,faces='xXYyZ')
    # entablamento em curva e o da torre
    cornija_curva(m,lin,.06,cor(PE,.92),1.25); cornija_curva(m,[(t-.1,11.55),(d+.42,11.55)],.06,cor(PE,.92),1.25); cornija_curva(m,[(x,y+.72) for x,y in lin],.22,ES,.55)
    # frontão de volutas
    R=[(6.05,12.6),(6.05,13.05),(5.95,13.75),(5.55,14.35),(5.0,14.62),(4.5,14.55),(4.25,14.78),(3.98,15.3),(3.55,15.72),(3.05,15.86),(2.76,16.1),(2.66,16.6),(2.62,17.15),(2.2,17.55),(1.5,17.98),(.75,18.22),(0,18.3)]; B_=[(c+x,y) for x,y in R]+[(c-x,y) for x,y in R[::-1][1:]]
    base=[(x,yc(x)+.55) for x in np.linspace(c-6.05,c+6.05,31)]; costas(m,'parede',Polygon(base+B_).buffer(0),-.55,BR_); m.perfil('parede',Polygon(base+B_).buffer(0),(0,0,-.55),X,Y,Z,.6,BR_); m.perfil('pedra',LineString(B_).buffer(.17,cap_style='flat',join_style='round'),(0,0,-.60),X,Y,Z,.86,ES)
    for s in(-1,1):
        for x,y,r,a0 in((5.38,13.22,.58,.0),(4.42,14.12,.40,1.2),(3.30,15.30,.42,.9),(2.30,16.55,.40,.6)): voluta(m,c+s*x,y,r,.12,ES,s,a0=a0)
        finial(m,c+s*2.62,17.3,-.1,1.45,ES)
    finial(m,a+.75,12.75,-.2,2.5,ES); m.caixa('pedra',(a+.75,12.7,-.2),(1.3,.9,1.0),ES,faces='xXYzZ'); m.caixa('pedra',(c,18.45,-.1),(.7,.35,.6),ES,faces='xXYzZ'); m.caixa('pedra',(c,19.7,-.1),(.26,2.4,.24),ES,faces='xXYyzZ'); m.caixa('pedra',(c,20.1,-.1),(1.5,.26,.24),ES,faces='xXYyzZ')
    # brasão: escudo, mitra e folhagem em relevo
    E=[]; rg=random.Random(4)
    for i in range(22): b=i*math.tau/22+.07; r=.26+.10*(i%2); x,y=c+math.cos(b)*(1.12+.10*(i%3)),14.98+math.sin(b)*(1.52+.12*((i+1)%3)); E.append(Point(x,y).buffer(r,7).difference(Point(x+.04,y).buffer(r*.45,6)))
    m.perfil('pedra',shapely.union_all(E),(0,0,.04),X,Y,Z,.14,cor(PE,.94)); S_=shapely.affinity.scale(Point(c,14.85).buffer(1,16),.80,1.12); m.perfil('pedra',S_.difference(S_.buffer(-.14)),(0,0,.04),X,Y,Z,.20,PE); m.perfil('pedra',shapely.union_all([box(c-.09,14.0,c+.09,15.7),box(c-.5,14.75,c+.5,14.9),Point(c+.35,14.3).buffer(.2),Point(c-.36,15.3).buffer(.18),Point(c+.33,15.35).buffer(.16),Point(c-.34,14.35).buffer(.2)]),(0,0,.04),X,Y,Z,.12,PE); m.perfil('pedra',Polygon([(c-.42,16.05),(c+.42,16.05),(c+.36,16.5),(c,17.15),(c-.36,16.5)]),(0,0,.04),X,Y,Z,.20,PE)
    # torre: sineira de quatro arcos, cornija, coruchéus e cúpula
    tx=(t+d)/2; tw=d-t; y0,y1=12.35,16.3
    for i in range(4):
        with m.com(rotY(i*math.pi/2),(tx,0,-tw/2)):
            with m.com(np.eye(3),(0,0,tw/2)):
                v=vao(0,1.3,13.3,15.6,'c','n',em=0); pano(m,ret(-tw/2,y0-.6,tw/2,y1),[v],BR_,E=.5); moldura_pedra(m,v['c'],.26,-.02,.12,PE); m.caixa('pedra',(0,13.2,.08),(2.0,.18,.26),PE,faces='xXYyZ')
                for s in(-1,1): m.caixa('pedra',(s*(tw/2-.38),(y0+y1)/2,.05),(.76,y1-y0,.12),PE,faces='xXYZ')
                cornija_curva(m,[(-tw/2-.36,y1-.25),(tw/2+.36,y1-.25)],.0,ES,.92); cornija_curva(m,[(-tw/2-.40,11.55),(tw/2+.40,11.55)],.02,cor(PE,.92),1.2) if i else None
    m.caixa('pedra',(tx,y1+.38,-tw/2),(tw+.5,.12,tw+.5),ES,faces='Y'); m.torno('metal',[(.0,1.1),(.22,1.05),(.34,.6),(.42,.2),(.55,0)],(tx,14.0,-tw/2),'#6d5a34',12)
    for sx in(-1,1):
        for sz in(-1,1): finial(m,tx+sx*(tw/2-.2),y1+.35,-tw/2+sz*(tw/2-.2),1.65,ES)
    m.torno('reboco',[(1.95,0),(1.95,.75),(2.08,.80),(2.08,.95),(1.62,1.0),(1.60,1.95),(1.76,2.02),(1.76,2.16),(1.5,2.2)],(tx,y1+.35,-tw/2),'#e9e4d6',8,duro=20,a0=math.pi/8)
    for i in range(8): b=(i+.5)*math.tau/8; m.torno('moldura',[(.13,0),(.13,.95)],(tx+math.cos(b)*1.62,y1+1.35,-tw/2+math.sin(b)*1.62),'#d9c27a',6)
    cupula(m,(tx,y1+2.5,-tw/2),1.52,1.75,'#dcd8cb'); cruz_ferro(m,tx,y1+4.75,-tw/2,1.35)
    # corpo da nave e capela-mor
    with m.com(np.eye(3),((a+t)/2,0,-.6)): galpao(m,-(t-a)/2,(t-a)/2,0,-41,11.6,14.2)
    for x,s in((a+.02,-1),(t,1)): q=[(x,-4,-.6),(x,-4,-41.6),(x,11.7,-41.6),(x,11.7,-.6)]; m.quad('parede',*(q if s>0 else q[::-1]),BR_)
    m.quad('parede',(t,-4,-41.6),(a,-4,-41.6),(a,11.7,-41.6),(t,11.7,-41.6),BR_)
    with lado(m,1,t,41.,-.6): rasas(m,-20.5,20.5,((7.4,9.9),),VD,PE,6.2,1.35,4.)
    # alas do mosteiro
    def jan(L,H2=6.0,p=3.5,sac=()):
        n=int((L-1.6)/p); X_=[(i-(n-1)/2)*p for i in range(n)]; return [vao(x,1.05,1.9,3.25,'r','m') for x in X_]+[vao(x,1.15,H2,H2+2.0,'r','v') for x in X_]
    with m.com(np.eye(3),((-31+a)/2,0,-.25)): ala(m,a+31,9.7,10.5,jan(a+31),BR_,'#e6d9c0',VD,oit=(1,0),longe=True)
    with m.com(rotY(-math.pi/2),(-30.8,0,-31.6)): ala(m,41.6,9.4,10.,jan(41.6),BR_,'#e6d9c0',VD,oit=(1,1),longe=True)      # nascente
    with m.com(rotY(math.pi),(-11.4,0,-52.4)): ala(m,38.8,9.4,10.,jan(38.8),BR_,'#e6d9c0',VD,longe=True)      # sul, virada para a avenida
    with m.com(rotY(math.pi),(19.4,0,-63.7)): ala(m,23.,9.9,22.,jan(23.),BR_,'#e6d9c0',VD,longe=True)      # bloco atrás da capela-mor
    with m.com(rotY(math.pi),(-56.2,0,-25.8)): ala(m,50.4,8.2,10.4,jan(50.4,4.9),BR_,'#e6d9c0',VD,longe=True)      # braço que avança para o nascente
# ------------------------------------------------------------------ Igreja de São Sebastião, no pé da Rua Quinze de Novembro
def torre_sineira(m,tx,tz,tw,y0,y1,BR_,PE,ES,arco=(1.1,.9,2.6),cup=(1.0,1.5),dc='#8e8a80',ner='#7d786c',fin=1.2,quina=.55):
    """corpo quadrado da sineira com um arco em cada face, cornija, coruchéus nas quinas e cúpula de gomos"""
    for i in range(4):
        with m.com(rotY(i*math.pi/2),(tx,0,tz)):
            with m.com(np.eye(3),(0,0,tw/2)):
                v=vao(0,arco[0],y0+arco[1],y0+arco[2],'c','n',em=0); pano(m,ret(-tw/2,y0-.5,tw/2,y1),[v],BR_,E=.42); moldura_pedra(m,v['c'],.20,-.02,.10,PE); m.caixa('pedra',(0,v['a']-.08,.07),(arco[0]+.6,.15,.22),PE,faces='xXYyZ')
                for s in(-1,1): m.caixa('pedra',(s*(tw/2-quina/2),(y0+y1)/2,.04),(quina,y1-y0,.10),PE,faces='xXYZ')
                cornija_curva(m,[(-tw/2-.26,y1-.22),(tw/2+.26,y1-.22)],.0,ES,.70)
    y=y1+.29; m.caixa('pedra',(tx,y,tz),(tw+.4,.1,tw+.4),ES,faces='Y'); m.torno('metal',[(0,.95),(.18,.9),(.28,.5),(.35,.16),(.46,0)],(tx,y0+arco[2]-1.05,tz),'#6d5a34',12); yv=y0+arco[2]+.10; m.caixa('madeira',(tx,yv,tz),(tw-.3,.16,.16),'#4a3426',faces='yYzZ'); m.tubo('ferro',[(tx,yv,tz),(tx,yv-.24,tz)],.035,'#2a2523',6,False)      # o sino pende de uma viga, de parede a parede
    if fin:
        for sx in(-1,1):
            for sz in(-1,1): finial(m,tx+sx*(tw/2-.14),y,tz+sz*(tw/2-.14),fin,ES)
    r,h=cup; m.torno('reboco',[(r*1.12,0),(r*1.12,.42),(r*1.2,.46),(r*1.2,.58),(r,.62)],(tx,y,tz),cor(dc,1.08),8,duro=20,a0=math.pi/8); cupula(m,(tx,y+.6,tz),r,h,dc,ner=ner); return y+.6+h*1.3
def sebastiao(m):
    """11,2 m de frente e 14,9 de fundo (mapa); 8,6 m na cornija da torre, uns 15 m na cruz (proporção das fotos, com a porta de 3,5 m). Na pista ela sobe 10% (sy), porque a medida pela largura do mapa dá a cornija e o frontão mais altos. O remate do frontão e a sineira só aparecem de longe e em contraluz: desenho estimado"""
    BR_='#f2f0ea'; PE='#d8bd98'; ES='#8a8071'; VI='#6d1f27'; h=5.6; t=1.1; c=-2.35; D=14.9
    V=[vao(-2.9,1.35,.18,3.55,'c','m',porta=True,em=0,fo=VI),vao(-4.55,.95,4.95,6.85,'a','m',em=0,fo=VI),vao(-.62,.95,4.95,6.85,'a','m',em=0,fo=VI),vao(-2.72,.52,5.35,6.45,'c','n',em=0),vao(3.3,1.45,.1,3.0,'a','m',porta=True,em=0,fo=VI)]
    oc=Point(3.45,6.05).buffer(.66,14); yc=lambda x:7.35+.95*(.5-.5*math.cos(math.pi*min(1,max(0,(3.0-abs(x-c))/2.1)))); lin=[(x,yc(x)) for x in np.linspace(-h,t-.2,33)]
    pano(m,Polygon([(-h,-4),(h,-4),(h,8.0),(t-.2,8.0)]+lin[::-1]).buffer(0).difference(oc),V,BR_,E=.55,fo=VI); folha(m,oc,-.3,'#2b2526',0.,1,1); [m.caixa('madeira',(3.45,6.05,-.26),q,VI,faces='xXYyZ') for q in((1.3,.09,.07),(.09,1.3,.07))]
    [m.tubo('madeira',[(3.45,6.05,-.26),(3.45+math.cos(b)*.62,6.05+math.sin(b)*.62,-.26)],.022,VI,4,False) for b in(.785,2.356,3.927,5.498)]; moldura_pedra(m,oc,.20,-.02,.13,PE)
    q=V[0]; moldura_pedra(m,q['c'],.22,-.02,.14,PE,corta=.18); [m.caixa('pedra',(-2.9+s*.80,nasce(q),.07),(.34,.14,.24),PE,faces='xXYyZ') for s in(-1,1)]; m.caixa('madeira',(-2.9,nasce(q),-.2),(1.35,.09,.09),VI,faces='YyZ'); m.caixa('pedra',(-2.9,.0,.22),(2.1,.34,.5),ES,faces='xXYZ')
    for q in V[1:3]: moldura_pedra(m,q['c'],.17,-.02,.11,PE); m.caixa('pedra',(q['x'],q['a']-.13,.09),(1.55,.12,.24),PE,faces='xXYyZ'); barras(m,q['x']-.47,q['x']+.47,q['a']+.03,q['a']+.72,-.05,'#5a2a2c',.12,.02,(0.,1.))
    q=V[3]; moldura_pedra(m,q['c'],.10,-.02,.08,PE); m.perfil('reboco',q['c'],(0,0,-.34),X,Y,Z,.02,'#9fc0d2'); m.torno('ceramica',[(.13,0),(.15,.25),(.11,.5),(.06,.56),(.08,.68),(0,.78)],(-2.72,5.38,-.17),'#d9cbb0',8)
    q=V[4]; moldura_pedra(m,q['c'],.21,-.02,.12,PE,corta=.1); m.caixa('pedra',(3.3,3.28,.09),(.34,.36,.22),PE,faces='xXYyZ')
    # medalhão de quatro folhas com o jarro
    Q=lambda r:shapely.union_all([Point(-2.05+dx*r*.72,7.12+dy*r*.8).buffer(r*.62,8) for dx,dy in((1,0),(-1,0),(0,1),(0,-1))]); m.perfil('pedra',Q(.52).difference(Q(.44)),(0,0,-.01),X,Y,Z,.09,PE); m.torno('pedra',[(.05,0),(.12,.05),(.07,.12),(.17,.28),(.15,.38),(.05,.46),(0,.5)],(-2.05,6.88,.02),ES,8,esc=(1,.5))
    # pilastras de cantaria com pé, as duas da frente mais escuras de umidade
    for x,w,k in((-h+.28,.56,.80),(t,.72,.62),(h-.32,.64,1.)): m.caixa('pedra',(x,3.7,.08),(w,8.2,.20),cor(PE,k),faces='xXYZ'); m.caixa('pedra',(x,.05,.12),(w+.18,1.0,.32),cor(PE,k*.88),faces='xXYZ'); m.caixa('pedra',(x,.60,.14),(w+.26,.12,.38),cor(PE,k),faces='xXYyZ')
    cornija_curva(m,lin,.06,cor(ES,1.12),.92); cornija_curva(m,[(t-.3,7.75),(h+.28,7.75)],.06,cor(ES,1.12),1.0)
    # frontão ondulado, cruz e pináculos
    R=[(3.1,7.9),(3.1,8.35),(2.8,8.85),(2.35,9.0),(2.05,9.2),(1.85,9.75),(1.55,10.25),(1.1,10.45),(.95,10.75),(.6,11.0),(0,11.1)]; B_=[(c+x,y) for x,y in R]+[(c-x,y) for x,y in R[::-1][1:]]; base=[(x,yc(x)+.4) for x in np.linspace(c-3.1,c+3.1,21)]
    costas(m,'parede',Polygon(base+B_).buffer(0),-.5,BR_); m.perfil('parede',Polygon(base+B_).buffer(0),(0,0,-.5),X,Y,Z,.54,BR_); m.perfil('pedra',LineString(B_).buffer(.12,cap_style='flat'),(0,0,-.54),X,Y,Z,.70,ES)
    for s in(-1,1): [voluta(m,c+s*x,y,r,.08,ES,s,a0=a0) for x,y,r,a0 in((2.7,8.45,.32,0.),(1.75,9.75,.26,.6))]; finial(m,c+s*3.0,8.7,-.15,1.25,ES)
    m.caixa('pedra',(c,11.2,-.15),(.6,.35,.5),ES,faces='xXYzZ'); m.caixa('pedra',(c,12.0,-.15),(.16,1.4,.16),ES,faces='xXYyzZ'); m.caixa('pedra',(c,12.25,-.15),(.9,.16,.16),ES,faces='xXYyzZ')
    y=torre_sineira(m,(t+h)/2+.18,-2.25,h-t-.36,8.35,12.0,BR_,PE,ES,cup=(1.62,1.9)); cruz_ferro(m,(t+h)/2+.18,y-.15,-2.25,.95)
    # nave: parede lateral lisa, porta com verga e beira-seveira
    with lado(m,-1,-h,D):
        q=[vao(1.0,1.35,.35,3.05,'r','m',porta=True,em=0,fo=VI)]; pano(m,ret(-D/2,-4,D/2,7.0),q,BR_,E=.5); moldura_pedra(m,q[0]['c'],.26,-.02,.11,'#e9dfc8',corta=.35); m.caixa('pedra',(1.,3.42,.10),(2.2,.30,.22),'#e9dfc8',faces='xXYyZ'); cimalha(m,-.25,2.25,3.55,'#e9dfc8',.8,mat='pedra'); m.caixa('pedra',(1.,.0,.25),(2.2,.62,.55),ES,faces='xXYZ'); m.caixa('pedra',(D/2-.3,3.6,.05),(.6,8.,.12),cor(PE,.8),faces='xXYZ')
        for i in range(2): telhas_borda(m,-D/2,D/2-.3,6.86+i*.15,.14+i*.15,'#c9b49c',.16+i*.15,cai=.02)
        telhas_borda(m,-D/2,D/2-.3,7.17,.48,TL); m.quad('telha',(-D/2,7.17,.46),(D/2-.3,7.17,.46),(D/2-.3,9.3,-3.4),(-D/2,9.3,-3.4),TL,[(0,4.5),(D,4.5),(D,0),(0,0)])
    m.quad('telha',(t+.1,7.1,-.6),(t+.1,7.1,-D),(-2.2,9.3,-D),(-2.2,9.3,-.6),TL,[(0,4.2),(D,4.2),(D,0),(0,0)]); m.tubo('telha',[(-2.2,9.33,-.55),(-2.2,9.33,-D)],.13,cor(TL,.92),6)
    m.caixa('parede',(t/2+h/2,1.6,-D/2-2.2),(h-t,11.,D-4.6),BR_,faces='xXz'); telhado(m,box(t,-D,h,-4.4),7.0,TL,.3,.4); m.tris('parede',[[(t,-4,-D),(-h,-4,-D),(-h,7.1,-D)],[(t,-4,-D),(-h,7.1,-D),(t,7.1,-D)],[(t,7.1,-D),(-h,7.1,-D),(-2.2,9.25,-D)]],BR_)
    m.caixa('metal_velho',(-h-.06,1.7,-11.6),(.1,1.5,1.0),'#8b8f90',faces='xXYyzZ')
    # pé da torre: o lado de fora, com a quina de cantaria e a cornija dando a volta
    m.quad('parede',(h,-4,0),(h,-4,-4.6),(h,8.5,-4.6),(h,8.5,0),BR_); m.quad('parede',(h,7.,-4.6),(t,7.,-4.6),(t,8.5,-4.6),(h,8.5,-4.6),BR_); m.quad('parede',(t,7.,-4.6),(t,7.,0),(t,8.5,0),(t,8.5,-4.6),BR_); m.caixa('pedra',(h+.03,3.7,-.33),(.12,8.2,.66),PE,faces='XYzZ')
    with lado(m,1,h,4.6): cornija_curva(m,[(-2.3,7.75),(2.55,7.75)],.06,cor(ES,1.12),1.0)
# ------------------------------------------------------------------ Academia Santa Gertrudes, no largo da Misericórdia
def academia(m):
    """49,6 m de frente (mapa) e três andares: 4,1 m, 7,85 m e 11,1 m nas cornijas, 13,4 m no frontão do meio (porta de 3,2 m como régua). O fundo e as águas do telhado são estimativa"""
    L=49.6; h=L/2; D=22.; CR='#e6d7b4'; BR_='#f3ecda'; VD='#4fa98a'; SU='#cfc4a8'; y=(4.12,7.85,11.05)
    # tramos da ponta para o meio: (largura, desenho). 2 = duas janelas, 3 = janela larga com dois postigos estreitos, f = duas janelas com frontão ondulado em cima
    T=[(3.9,'3p'),(4.5,'f'),(4.5,'3'),(4.75,'2'),(4.75,'2')]; W=[]; x=-h; F_=[]; LIM=[-h]; mc=(L/2-sum(t[0] for t in T))
    V=[]; AV=[]
    def par(c,s,k,a,b,w,g=.98,av=True,f='vg',**q):
        for i in(-1,1): V.append(vao(c+i*g,w,a,b,'r',f,em=.0,**q)); av and AV.append((c+i*g,w,a))
    for s in(-1,1):
        x=-h
        for w,t in T:
            c=(x+w/2)*-s if s>0 else x+w/2; x+=w; LIM.append(x*(-s) if s>0 else x)
            for a,b,nv in((8.75,10.62,2),(4.98,7.35,1)):
                if t[0]=='3':
                    ww=1.22 if t=='3' else 1.05; V.append(vao(c,ww,a,b,'r','vg',em=0)); AV.append((c,ww+1.5,a)); [V.append(vao(c+i*(ww/2+.50),.42,a+.02,b,'r','vg',em=0)) for i in(-1,1)]
                else:
                    par(c,s,t,a,b,1.05)
                    if t=='f': F_.append(c) if nv==2 else None; [m.caixa(MO,(c+i*.98,b+.27,.012),(1.12,.34,.03),BR_,faces='xXYyZ') for i in(-1,1)]
            if t=='3' and s<0: V.append(vao(c,2.55,.05,3.25,'r','m',porta=True,em=0,fo='#4fae74'))      # portão da garagem, do lado da igreja
            elif t[0]=='3': V.append(vao(c,1.25,1.05,3.25,'r','vg',em=0))
            else: par(c,s,t,.98,3.28,1.02,av=False)
    # tramo do meio: porta larga, porta da sacada, janela e o letreiro no frontão
    V+=[vao(0,2.7,.12,3.05,'r','m',porta=True,em=0),vao(0,2.35,4.75,7.15,'r','vg',em=0),vao(0,2.15,8.75,10.35,'r','vg',em=0)]
    pano(m,ret(-h,-4,h,y[2]+.05),V,CR,fr=BR_,fo=VD,E=.34)
    for q in V:      # peitoril de cada janela
        if q['a']>.5: m.caixa(MO,(q['x'],q['a']-.05,.05),(q['w']+.16,.10,.14),SU,faces='xXYyZ')
    for a,w,b in AV: m.caixa(MO,(a,b-.34,.012),(w+.06,.36,.03),BR_,faces='xXYyZ')
    m.caixa('madeira',(0,2.42,-.14),(2.7,.09,.1),VD,faces='yYZ'); [m.caixa('madeira',(q,1.2,-.16),(.07,2.5,.09),VD,faces='xXZ') for q in(-.68,.68)]; folha(m,ret(-1.35,2.46,1.35,3.05),-.18,VD,0.,6,1); m.caixa(MO,(0,3.36,.03),(2.9,.42,.08),BR_,faces='xXYyZ')
    # cornijas entre os andares, com a sujeira de chuva em cima, base e pilastras dos tramos
    for i,q in enumerate(y): cimalha(m,-h-.02,h+.02,q-.24,cor(CR,.98),.72 if i<2 else .95); m.caixa(MO,(0,q-.42,.02),(L,.10,.07),CR,faces='xXYyZ'); m.caixa('pedra',(0,q+(.02 if i<2 else .09),.10),(L+.1,.03,.24),'#8f8672',faces='YZ')
    m.caixa('parede',(0,-1.65,.035),(L,4.9,.07),CR,faces='xXYZ')
    for q in sorted(set(round(v,2) for v in LIM+[-mc,mc])): m.caixa(MO,(min(h-.2,max(-h+.2,q)),5.4,.03),(.40,11.3,.07),CR,faces='xXZ')
    # platibanda em degraus, frontões ondulados perto das pontas e o do meio, mais alto
    def plat(a,b,t): m.perfil('parede',ret(a,y[2]-.05,b,t),(0,0,-.30),X,Y,Z,.30,CR); m.caixa(MO,((a+b)/2,t+.05,-.14),(b-a+.10,.11,.44),BR_,faces='xXYyzZ')
    for s in(-1,1):
        x=-h
        for w,t in T:
            a,b=(x,x+w) if s<0 else (-x-w,-x); x+=w; plat(a,b,{'3p':11.72,'f':11.85,'3':11.85,'2':12.02}[t])
    for c in F_:
        P=[(c+u*2.05,11.8+1.02*(math.cos(u*math.pi)*.5+.5)**.8) for u in np.linspace(1,-1,25)]; Q=Polygon(P+[(c-2.05,11.7),(c+2.05,11.7)]).buffer(0); m.perfil('parede',Q,(0,0,-.30),X,Y,Z,.32,CR); m.perfil(MO,LineString(P).buffer(.07,cap_style='flat'),(0,0,-.36),X,Y,Z,.46,BR_)
        for s in(-1,1): voluta(m,c+s*.52,12.18,.22,.06,BR_,s,MO,1.1,.4); m.tubo(MO,[(c+s*(.75+.5*t),12.12-.18*t+.08*math.sin(t*6),.05) for t in np.linspace(0,1,7)],.035,BR_,5)
        m.esfera(MO,(c,12.22,.03),(.24,.30,.10),BR_,9,6)
    P=[(2.2,12.0),(2.2,12.55),(1.78,12.62),(1.78,13.05)]+[(1.78*math.cos(u),13.05+.55*math.sin(u)) for u in np.linspace(.15,math.pi-.15,13)]+[(-1.78,13.05),(-1.78,12.62),(-2.2,12.55),(-2.2,12.0)]
    m.perfil('parede',Polygon(P+[(-2.2,11.),(2.2,11.)]).buffer(0),(0,0,-.32),X,Y,Z,.36,CR); m.perfil(MO,LineString(P).buffer(.08,cap_style='flat'),(0,0,-.38),X,Y,Z,.50,BR_)
    letras(m,'ACADEMIA',(0,12.62,.045),.42,'#8d9a8c'); m.caixa(MO,(0,12.36,.05),(1.9,.05,.05),BR_,faces='xXYyZ')      # escola não leva o nome real: fica só a primeira palavra do letreiro
    # frontãozinho da janela do meio e a sacada de balaústres quadrados sobre a porta
    for s in(-1,1): rampa_moldada(m,(s*1.75,10.86),(0,11.72),.04,BR_,.55)
    m.perfil(MO,Polygon([(-1.6,10.86),(1.6,10.86),(0,11.62)]),(0,0,-.01),X,Y,Z,.10,BR_); m.caixa(MO,(0,10.80,.09),(3.5,.12,.24),BR_,faces='xXYyZ'); [m.caixa(MO,(q,10.55,.04),(.12,.34,.09),BR_,faces='xXYyZ') for q in np.linspace(-1.05,1.05,9)]; [m.caixa(MO,(s*1.32,10.5,.06),(.26,.55,.20),BR_,faces='xXYyZ') for s in(-1,1)]
    m.caixa(MO,(0,8.42,.06),(2.9,.34,.12),BR_,faces='xXYyZ'); m.caixa(MO,(0,7.45,.06),(2.7,.30,.12),BR_,faces='xXYyZ')
    m.caixa(MO,(0,4.52,.58),(3.3,.22,1.16),CR,faces='xXYyZ'); m.caixa('pedra',(0,4.38,.58),(3.16,.06,1.06),'#8f8672',faces='xXyZ')
    for s in(-1,1): m.perfil(MO,Polygon([(0,4.40),(.95,4.40),(.90,4.22),(.35,4.02),(.22,3.62),(0,3.55)]),(s*1.42-.13,0,0),Z,Y,X,.26,CR); m.caixa(MO,(s*1.55,5.10,1.05),(.18,.95,.18),CR,faces='xXYzZ'); m.caixa(MO,(s*1.57,5.58,.58),(.14,.12,1.12),CR,faces='xXYyZ'); [m.caixa(MO,(s*1.57,5.08,q),(.10,.92,.10),CR,faces='xXzZ') for q in(.18,.40,.62,.84)]
    m.caixa(MO,(0,5.58,1.07),(3.28,.12,.16),CR,faces='xXYyzZ'); [m.caixa(MO,(q,5.08,1.07),(.12,.92,.10),CR,faces='xXzZ') for q in np.linspace(-1.35,1.35,12)]
    # lados e fundo
    for s in(-1,1):
        with lado(m,s,s*h,D): 
            q=[vao(i*3.6,1.05,a,b,'r','vg',em=0) for i in(-2,-1,0,1,2) for a,b in((.98,3.28),(4.98,7.35),(8.75,10.62))]; pano(m,ret(-D/2,-4,D/2,y[2]+.05),q,CR,fr=BR_,fo=VD); [cimalha(m,-D/2,D/2,k-.24,CR,.72) for k in y]; m.perfil('parede',ret(-D/2,y[2]-.05,D/2,11.85),(0,0,-.3),X,Y,Z,.3,CR); m.caixa(MO,(0,11.9,-.14),(D+.1,.11,.44),BR_,faces='xXYyzZ')
    with m.com(rotY(math.pi),(0,0,-D)): rasas(m,-h,h,((.98,3.28),(4.98,7.35),(8.75,10.62)),VD,BR_,3.6,1.05,1.7); [cimalha(m,-h,h,k-.24,CR,.72) for k in y]
    m.quad('parede',(h,-4,-D),(-h,-4,-D),(-h,11.6,-D),(h,11.6,-D),CR); telhado(m,box(-h+.35,-D+.1,-2.4,-.35),11.25,TL,.0,.36); telhado(m,box(2.4,-D+.1,h-.35,-.35),11.25,TL,.0,.36); telhado(m,box(-3.2,-D+.1,3.2,-.35),11.2,TL,.0,.30)
def letras(m,t,p,h,col,mat='metal'):
    """letreiro em relevo, centrado em p"""
    with m.com(np.eye(3),p): texto(m,mat,t,h,.05,col)
