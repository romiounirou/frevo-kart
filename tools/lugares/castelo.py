"""Castelo da Várzea, o museu de estilo Tudor no meio da mata: dos dois prédios, do torreão do portão e do caminho do jardim só o contorno do mapa é medido.
Nenhuma foto de rua chega perto dele, por causa das palmeiras. Estimados, a partir do que se conhece do prédio: tijolo aparente com molduras de pedra clara, ameias, torres redondas e quadradas, janelas de montantes e a porta em ogiva; as alturas (muros de 10 m, torre maior de 21 m, com guaritas até 26), o número de janelas e a posição das torres que o contorno não entrega. A ponta oeste do contorno é um arco de 10 m de raio: ali está a torre redonda grande.
Tudo aqui está desenhado como no mapa: x para leste, z para o sul. A entrada fica onde o caminho do jardim encosta no castelo."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point, box
from malha import *
from casario import X, Y, Z, MO, anel, contorno as arco_de
from igrejas_olinda import bl, rel, facetado
from marcos_olinda import ret
from marcos import telhado
NOME='Castelo da Várzea'; TEXTO='Torres, ameias e tijolo aparente no meio da mata.'
LUGAR=(-8.06592,-34.96382); OLHA=59
TJ='#dd9582'; TE='#c98473'; PC='#dccfb6'; PE='#c4b69d'; VI='#39464e'; TL='#b98c7c'; PI=math.pi
CASTELO=[(-51.8,-5.4),(-24.1,-.9),(-17.,-5.),(24.6,5.5),(27.4,.1),(17.,-17.1),(6.8,-14.4),(-.5,-15.9),(-3.2,-23.8),(-10.5,-33.5),(-69.1,-40.3),(-77.1,-40.9),(-84.2,-35.4),(-85.4,-27.5),(-80.6,-21.5),(-73.2,-19.7),(-59.,-14.1)]
GALERIA=[(77.1,62.4),(86.,21.2),(71.3,18.1),(69.4,26.8),(49.4,22.6),(42.4,55.)]; PORTAO=[(24.2,11.8),(28.9,12.3),(29.4,8.1),(24.7,7.5)]
VIA=LineString([(45.4,-60.1),(17.5,-45.5),(-3.5,-35.6),(-29.1,-38.1),(-54.1,-46.3),(-66.5,-69.3)])      # o caminho de serviço que passa rente ao fundo
RB,RC=(-75.3,-30.3),10.2
def limpo(P): g=Polygon(P).buffer(0).difference(VIA.buffer(2.95)); return max(partes(g),key=lambda p:p.area)
def horario(P):
    """pontos na ordem em que o lado de fora fica à direita de quem anda, sem repetir o primeiro"""
    c=np.asarray(P.exterior.coords if isinstance(P,Polygon) else list(P)+[P[0]],float)[:,:2]; c=c if area2(c)<0 else c[::-1]; return c[:-1]
def miras(P): u=np.roll(P,-1,0)-P; u/=np.hypot(*u.T)[:,None]; n=np.c_[-u[:,1],u[:,0]]; a=np.roll(n,1,0); return (a+n)/np.maximum(1+(a*n).sum(1),.3)[:,None]
def volta(m,mat,P,perf,col):
    """moldura que dá a volta no prédio; perf=[(saliência, altura)...] de baixo para cima"""
    M=miras(P); f=lambda i,a,y:(P[i][0]+M[i][0]*a,y,P[i][1]+M[i][1]*a); n=len(P)
    for (a,y),(b,w) in zip(perf,perf[1:]):
        for i in range(n): j=(i+1)%n; m.quad(mat,f(i,a,y),f(j,a,y),f(j,b,w),f(i,b,w),col)
def face(m,a,b): u=(b-a)/np.hypot(*(b-a)); return m.com(np.array([[u[0],0,-u[1]],[0,1,0],[u[1],0,u[0]]]),(a[0],0,a[1]))      # x corre pela parede, z sai dela
def ameias(m,l,y,z=0.,e=.5,h=1.,w=1.05,vao=.75,col=TJ):
    """dentes de tijolo com capa de pedra clara"""
    n=max(1,int((l+vao)/(w+vao))); p=(l-n*w)/max(n,1)
    for i in range(n): x=p/2+i*(w+p); bl(m,'cais',x,x+w,y,y+h,z-e,z,col,'xXZz'); bl(m,'pedra',x-.06,x+w+.06,y+h,y+h+.16,z-e-.06,z+.06,PC,'xXYyZz')
def janela(m,x,y0,y1,w,n=2,z=0.,verga=True):
    """janela Tudor: moldura de pedra, montantes, travessa e pingadeira"""
    g=ret(x-w/2,y0,x+w/2,y1); anel(m,'pedra',g,.2,z-.01,.14,PC); m.quad('vidro_escuro',(x-w/2,y0,z+.02),(x+w/2,y0,z+.02),(x+w/2,y1,z+.02),(x-w/2,y1,z+.02),VI); t=y0+(y1-y0)*.62
    for i in range(1,n): bl(m,'pedra',x-w/2+w*i/n-.05,x-w/2+w*i/n+.05,y0,y1,z+.02,z+.1,PC,'xXZ')
    bl(m,'pedra',x-w/2,x+w/2,t-.05,t+.05,z+.02,z+.1,PC,'yYZ'); bl(m,'pedra',x-w/2-.3,x+w/2+.3,y0-.34,y0-.2,z,z+.24,PE,'xXYyZ')
    if verga: bl(m,'pedra',x-w/2-.42,x+w/2+.42,y1+.24,y1+.4,z,z+.26,PC,'xXYyZ'); [bl(m,'pedra',x+s*(w/2+.34)-.08,x+s*(w/2+.34)+.08,y1-.35,y1+.24,z,z+.2,PC,'xXyZ') for s in(-1,1)]
def ogiva(x,w,a,b,n=3): return Polygon([(x+p[0],p[1]) for p in arco_de('o',w,a,b,n)])
def seteira(m,x,y0,y1,w=.62,z=0.):
    g=ogiva(x,w,y0,y1); anel(m,'pedra',g,.18,z-.01,.13,PC); t=triang(g); q=t[:,::-1].reshape(-1,2); m.add('vidro_escuro',np.c_[q,np.full(len(q),z+.02)],np.tile([0,0,1.],(len(q),1)),q,cor(VI),np.arange(len(q)))
def porta(m,x,w,h,z=0.):
    """porta em ogiva de madeira, com arquivoltas de pedra e degraus"""
    for e,p in((.75,.18),(.5,.30),(.25,.42)): anel(m,'pedra',ogiva(x,w,0,h,6),e,z-.01,p,PC if e!=.5 else PE,corta=0.)
    g=ogiva(x,w,0,h,6); t=triang(g); q=t[:,::-1].reshape(-1,2); m.add('madeira',np.c_[q,np.full(len(q),z+.03)],np.tile([0,0,1.],(len(q),1)),q[:,::-1],cor('#6b4630'),np.arange(len(q)))
    bl(m,'ferro',x-.03,x+.03,0,h*.97,z+.03,z+.08,'#2c2622','xXZ'); [bl(m,'ferro',x-w*.46,x+w*.46,y-.06,y+.06,z+.03,z+.09,'#37302b','yYZ') for y in(h*.16,h*.38,h*.58)]; [bl(m,'pedra',x-w/2-.9-.3*k,x+w/2+.9+.3*k,-.4,.12*(2-k),z,z+.5+.4*k,PE,'xXYZ') for k in range(2)]
def muros(m,P,h,passo=5.4,andares=2,base=True,contra=True,pula=(),alto=None):
    """corpo de tijolo sobre o contorno P: embasamento e cordões de pedra, janelas entre contrafortes, parapeito e ameias. pula: lados sem janela nem ameia; alto: bloco mais alto, que dispensa as ameias dos lados que ele continua"""
    P=horario(P); n=len(P)
    for i in range(n):
        a,b=P[i],P[(i+1)%n]; l=float(np.hypot(*(b-a)))
        with face(m,a,b):
            bl(m,'cais',0,l,-.6,h,-.4,0,TJ,'Z')
            if i in pula: continue
            if alto is None or alto.distance(Point((a+b)/2))>.4: ameias(m,l,h+.9); bl(m,'cais',0,l,h,h+.9,-.5,0,TE,'z')
            if l<3.2: continue
            k=max(1,round(l/passo)); q=l/k
            for j in range(k):
                x=(j+.5)*q
                if andares==2: janela(m,x,h-4.1,h-1.5,2.1 if q>4.4 else 1.3,3 if q>4.4 else 2); seteira(m,x,1.9,4.2,.9)
                elif andares==1: janela(m,x,h-3.2,h-1.2,1.5,2)
                if contra and j: bl(m,'cais',j*q-.45,j*q+.45,-.6,h*.55,0,.42,TE,'xXZ'); m.quad('pedra',(j*q-.5,h*.55,.46),(j*q+.5,h*.55,.46),(j*q+.5,h*.55+.8,0),(j*q-.5,h*.55+.8,0),PC)
    if base: volta(m,'pedra',P,[(.3,-.6),(.3,1.),(.06,1.25),(0,1.25)],PE)
    for y in((h*.5,) if andares==2 else ()): volta(m,'pedra',P,[(0,y-.14),(.14,y-.08),(.14,y+.08),(0,y+.14)],PC)
    volta(m,'pedra',P,[(0,h-.5),(.2,h-.3),(.2,h-.1),(.0,h)],PC); volta(m,'cais',P,[(0,h),(0,h+.9)],TE); volta(m,'pedra',P,[(0,h+.9),(-.5,h+.9)],PE); m.chapa('laje',Polygon(P),h+.05,'#a79f93')
def redonda(m,c,r,h,n=20,jan=2,teto=None,aba=.55):
    """torre redonda com mísulas, parapeito saliente, ameias e seteiras; teto: altura do cone de telha"""
    m.torno('cais',[(r,-.6),(r,h)],(c[0],0,c[1]),TJ,n); m.torno('pedra',[(r+.3,-.6),(r+.3,1.),(r+.02,1.3)],(c[0],0,c[1]),PE,n); R=r+aba; k=max(8,int(2*PI*R/1.15))
    for y in np.arange(4.9,h-2.,4.6): m.torno('pedra',[(r,y-.14),(r+.13,y-.07),(r+.13,y+.07),(r,y+.14)],(c[0],0,c[1]),PC,n)
    m.torno('pedra',[(r,h-.55),(r+.06,h-.3),(R,h),(R,h+.14)],(c[0],0,c[1]),PC,n); m.torno('cais',[(R,h+.14),(R,h+1.05)],(c[0],0,c[1]),TE,n); m.torno('pedra',[(R,h+1.05),(R-.42,h+1.05)],(c[0],0,c[1]),PE,n); m.torno('cais',[(R-.42,h+1.05),(R-.42,h+.1),(0,h+.1)],(c[0],0,c[1]),TE,n)
    for i in range(k):
        a=2*PI*i/k
        with m.com(rotY(PI/2-a),(c[0]+r*math.cos(a),0,c[1]+r*math.sin(a))): bl(m,'pedra',-.16,.16,h-.75,h-.05,0,aba,PE,'xXyZ')
    d=max(6,int(2*PI*R/1.85))
    for i in range(d):
        a=2*PI*i/d; w=2*PI*R/d*.58
        with m.com(rotY(PI/2-a),(c[0]+R*math.cos(a),0,c[1]+R*math.sin(a))): bl(m,'cais',-w/2,w/2,h+1.05,h+1.95,-.42,0,TJ,'xXZz'); bl(m,'pedra',-w/2-.05,w/2+.05,h+1.95,h+2.1,-.47,.05,PC,'xXYyZz')
    g=max(4,int(2*PI*r/(3.1 if r<5 else 5.3)))
    for y0 in np.linspace(2.,h-4.2,jan):
        for i in range(g):
            a=2*PI*(i+.5*(int(y0)%2))/g
            with m.com(rotY(PI/2-a),(c[0]+r*math.cos(a),0,c[1]+r*math.sin(a))): seteira(m,0,y0,y0+(2.1 if r<5 else 2.7),.5 if r<5 else .9,.03 if r<5 else .1)
    if teto: m.torno('telha',[(r-.1,h+.9),(r*.52,h+.9+teto*.45),(0,h+.9+teto)],(c[0],0,c[1]),TL,n); m.torno('pedra',[(.16,h+.8+teto),(.1,h+1.3+teto),(.2,h+1.5+teto),(0,h+2.+teto)],(c[0],0,c[1]),PC,6)
def quadrada(m,c,w,h,rumo=0.,andares=3,cantos=True,bandeira=False):
    """torre quadrada com janelas em todos os andares e, se pedido, guaritas oitavadas nos cantos"""
    M=rotY(rumo); t=w/2
    with m.com(M,(c[0],0,c[1])):
        for r in range(4):
            with m.com(rotY(r*PI/2),(0,0,0)):
                with m.com(t=(-t,0,t)):
                    bl(m,'cais',0,w,-.6,h,-.4,0,TJ,'Z'); bl(m,'cais',-.35,w+.35,h,h+.95,-.1,.35,TE,'Z'); ameias(m,w+.1,h+.95,.35); bl(m,'cais',0,w,h+.1,h+.95,-.15,-.1,TE,'z'); bl(m,'pedra',-.35,w+.35,h+.9,h+.95,-.15,.35,PE,'Y')
                    for k in range(int(w/.95)): bl(m,'pedra',.3+k*.95,.62+k*.95,h-.7,h,0,.35,PE,'xXyZ')
                    bl(m,'pedra',-.3,w+.3,-.6,1.1,0,.3,PE,'xXYZ')
                    for k in range(andares): y=2.+(h-3.)*k/andares; janela(m,w/2,y+.6,y+.6+min(2.6,(h-3)/andares-1.7),min(1.9,w*.34),2) if k else seteira(m,w/2,2.,4.4,.8); bl(m,'pedra',-.12,w+.12,y+(h-3)/andares-.35,y+(h-3)/andares-.15,0,.12,PC,'xXYyZ')
        m.caixa('laje',(0,h+.05,0),(w,.1,w),'#a79f93',faces='Y'); m.caixa('pedra',(0,h-.02,0),(w+.7,.06,w+.7),PE,faces='y')
        if cantos:
            for a,b in((1,1),(1,-1),(-1,1),(-1,-1)):
                p=(a*t,0,b*t); facetado(m,'cais',[(.12,h-4.6),(.95,h-3.2),(.95,h+2.6)],p,TJ,8); facetado(m,'pedra',[(.95,h-.1),(1.08,h),(1.08,h+.2),(.95,h+.3)],p,PC,8); facetado(m,'pedra',[(.95,h+2.5),(1.15,h+2.7),(1.15,h+2.95),(1.0,h+2.95)],p,PC,8); facetado(m,'telha',[(1.05,h+2.9),(.1,h+5.2),(0,h+5.3)],p,TL,8)
        if bandeira: m.tubo('ferro',[(0,h,0),(0,h+7.5,0)],.07,'#8b8f90',6); P=np.array([[(.1+.35*i,h+7.2-.95*j+.1*math.sin(i*1.3),.16*math.sin(i*1.5)) for i in range(7)] for j in range(3)]); m.grade('tinta',P,'#7c2f35',inv=True); m.grade('tinta',P-[0,0,.01],'#7c2f35')
def castelo(m):
    g=limpo(CASTELO); P=horario(g); muros(m,P,9.6,pula=[i for i in range(len(P)) if Point((P[i]+P[(i+1)%len(P)])/2).distance(Point(RB))<11.5]); redonda(m,RB,RC,14.2,40,3,aba=.0)
    redonda(m,RB,5.,18.4,24,1,5.2); sala=Polygon([(-63.,-35.6),(-15.,-30.),(-15.5,-11.),(-50.,-11.8),(-58.,-17.5)]); muros(m,sala,13.4,passo=4.6,andares=1,base=False,contra=False); telhado(m,sala.buffer(-1.1),13.5,TL,.1,.62)
    a,b=np.array((27.4,.1)),np.array((17.,-17.1)); u=(b-a)/np.hypot(*(b-a)); n=np.array([-u[1],u[0]]); n=n if n[0]>0 else -n; c=(a+b)/2
    with m.com(np.array([[n[1],0,n[0]],[0,1,0],[-n[0],0,n[1]]]),(c[0],0,c[1])):
        bl(m,'cais',-4.6,4.6,-.6,12.2,-1.5,.35,TE,'xXZz'); bl(m,'pedra',-4.75,4.75,11.5,11.8,-1.6,.5,PC,'xXYyZz'); ameias_(m,-4.6,4.6,12.2,.35); porta(m,0,3.5,5.6,.35); janela(m,0,7.5,10.6,3.6,4,.35); [seteira(m,x,7.8,10.2,.7,.35) for x in(-3.3,3.3)]
        bl(m,'pedra',-.9,.9,6.55,7.0,.35,.6,PC,'xXYyZ')
    for s in(-1,1): p=c+u*s*5.3-n*.55; oitava(m,p,1.75,15.2)
    quadrada(m,(11.5,-5.2),7.6,21.,math.atan2(n[0],n[1]),4,True,True); quadrada(m,(-20.4,-7.6),7.,16.2,0.14,3,False); redonda(m,(-11.2,-28.4),3.,15.,16,3,4.2); redonda(m,(-53.,-9.6),3.2,13.6,16,2); oitava(m,(23.,2.1),1.9,13.)
    telhado(m,Polygon([(-10.,-4.6),(4.,-1.2),(4.,-12.5),(-8.,-14.)]),9.7,TL,.1,.55)
def ameias_(m,a,b,y,z):
    with m.com(t=(a,0,0)): ameias(m,b-a,y,z)
def oitava(m,p,r,h):
    """torreão oitavado de entrada, com seteiras, coroa de ameias e cordões claros"""
    c=(p[0],0,p[1]); facetado(m,'pedra',[(r+.25,-.6),(r+.25,1.),(r,1.25)],c,PE,8); facetado(m,'cais',[(r,-.6),(r,h)],c,TJ,8); [facetado(m,'pedra',[(r,y-.12),(r+.12,y-.06),(r+.12,y+.06),(r,y+.12)],c,PC,8) for y in np.arange(4.8,h-1.5,4.8)]; facetado(m,'pedra',[(r,h-.5),(r+.35,h),(r+.35,h+.15)],c,PC,8); facetado(m,'cais',[(r+.35,h+.15),(r+.35,h+.9),(r-.05,h+.9),(r-.05,h+.1),(0,h+.1)],c,TE,8)
    for k in range(8):
        a=k*PI/4
        with m.com(rotY(a+PI/2),(p[0],0,p[1])): w=r*.62; bl(m,'cais',-w/2,w/2,h+.9,h+1.75,r-.05,r+.35,TJ,'xXZz'); bl(m,'pedra',-w/2-.05,w/2+.05,h+1.75,h+1.9,r-.1,r+.4,PC,'xXYyZz'); [seteira(m,0,y,y+1.9,.42,r) for y in np.arange(2.4,h-3.,4.8)]
def galeria(m):
    """o prédio do sudeste: salão alto com contrafortes, a entrada no recorte do norte e um bloco mais alto na quina"""
    b=horario([(86.,21.2),(71.3,18.1),(69.9,24.6),(68.8,29.4),(83.5,32.6)]); muros(m,[GALERIA[0],(83.5,32.77)]+GALERIA[1:],10.4,passo=5.2,alto=Polygon(b)); muros(m,b,14.,passo=4.9,andares=1,base=False,contra=False); telhado(m,Polygon([(47.,51.),(74.5,57.),(79.,36.),(66.,33.2),(64.5,29.),(52.,26.4)]),10.5,TL,.1,.6)
    p,q=np.array((49.4,22.6)),np.array((69.4,26.8)); u=(q-p)/np.hypot(*(q-p)); n=np.array([u[1],-u[0]]); c=p+(q-p)*.48; M=np.array([[-u[0],0,n[0]],[0,1,0],[-u[1],0,n[1]]])
    with m.com(M,(c[0],0,c[1])): bl(m,'cais',-4.,4.,-.6,13.2,-1.2,.3,TE,'xXZz'); bl(m,'pedra',-4.15,4.15,12.5,12.8,-1.3,.45,PC,'xXYyZz'); ameias_(m,-4.,4.,13.2,.3); porta(m,0,3.2,5.2,.3); janela(m,0,7.4,10.8,3.,3,.3)
    for s in(-1,1): oitava(m,c+u*s*4.7-n*.7,1.6,15.4)
    redonda(m,(45.9,52.),2.9,13.4,16,2); redonda(m,(75.2,58.9),2.9,13.4,16,2); redonda(m,(83.,23.6),2.6,17.6,14,3,3.8)
def portao(m): P=np.array(PORTAO); c=P.mean(0); quadrada(m,c,4.1,10.6,.1,2,False)
def contorno(ps): return [limpo(CASTELO).buffer(.35,join_style='mitre').difference(VIA.buffer(2.6)).buffer(0),Polygon(GALERIA).buffer(.35,join_style='mitre'),Polygon(PORTAO).buffer(.3,join_style='mitre')]
def ergue(m):
    with m.com(rotY(math.radians(OLHA-180)),(0,0,0)): castelo(m); galeria(m); portao(m)
    for u in m.b[(m.no,'cais')][2]: u*=4.      # fiadas miúdas, de tijolo
