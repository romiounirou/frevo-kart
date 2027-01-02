"""Estádio do Arruda: contorno do mapa; alturas e ritmo das nervuras tirados das fotos de rua do lado da avenida e do lado leste.
Das fotos: pórticos a cada dez metros, com o joelho perto de 12 m; as duas faixas brancas a 14 e a 20 m; a aba do anel de cima a uns 35 m, com o degrau da arquibancada aparecendo por baixo; muros brancos, pé dos pilares pintado de verde-oliva, cobogó e torre de escada no lado leste, torres de luz inclinadas.
Estimados: o lado norte, as arquibancadas vistas de cima, a arquibancada coberta do lado oeste (da foto só se vê a ponta do teto, a uns 24 m), o lugar de duas das quatro torres de luz e a posição exata do campo.
A avenida passa por baixo do anel de cima, como na vida real: vão livre de mais de 7 m, pilares a mais de 7,5 m do eixo, e cada fileira de pórticos é um contorno à parte (função contorno).
Tudo aqui está desenhado como no mapa: x para leste, z para o sul. d é a distância da aba para dentro; t, o rumo em volta do meio do campo."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point, box
from malha import *
from casario import X, Y, Z, MO
from igrejas_olinda import escorrido, bl
NOME='Estádio do Arruda'; TEXTO='O anel de cima é tão grande que a avenida passa por baixo dele.'
LUGAR=(-8.02681,-34.8912); OLHA=180
CO='#b9ae9c'; CE='#a79c8a'; CL='#cfc6b6'; BR='#efede6'; SJ='#8d877a'; BG='#cdb592'; OL='#666b5c'; ES='#37332d'; PI=math.pi; C=np.array([0.,-5.])
ABA=[(-36.,101.),(-18.3,106.6),(-.2,108.4),(18.4,107.9),(40.5,106.),(53.1,103.6),(60.7,100.),(71.5,92.9),(80.1,85.5),(88.8,73.2),(97.2,44.3),(98.6,27.1),(98.9,13.5),(97.8,-26.9),(91.6,-28.6),(90.2,-44.6),(87.7,-61.8),(84.3,-79.3),(76.7,-92.7),(66.6,-104.1),(52.4,-112.9),(33.8,-119.1),(31.1,-114.8),(13.1,-118.8),(4.2,-118.8),(-10.9,-117.),(-42.8,-110.3)]
OESTE=[(-57.4,91.8),(-63.8,85.9),(-75.9,68.2),(-86.3,46.1),(-91.,30.6),(-96.8,9.),(-97.2,-9.1),(-96.2,-33.1),(-91.1,-57.9),(-83.8,-74.4),(-76.3,-88.1),(-67.2,-100.)]; DENTRO=[(-40.4,75.),(-54.7,56.7),(-63.5,38.6),(-71.2,18.6),(-75.6,-22.2),(-71.3,-43.),(-62.8,-67.4),(-50.2,-86.5),(-46.,-92.)]
AV=np.array([(144.,81.7),(-33.,93.1),(-194.,105.)])      # eixo da avenida que passa por baixo
A0,A1=math.radians(-112.1),math.radians(108.8); N=42; TN=np.linspace(A0,A1,N+1); W0,W1=math.radians(120.9),math.radians(236.); NW=22; TW=np.linspace(W0,W1,NW+1)
def alisa(P,n=400,j=31):
    L=LineString(P); Q=np.array([L.interpolate(u).coords[0] for u in np.linspace(0,L.length,n)]); k=np.hanning(j); k/=k.sum(); h=j//2; Q=np.r_[2*Q[0]-Q[h:0:-1],Q,2*Q[-1]-Q[-2:-h-2:-1]]; return np.c_[np.convolve(Q[:,0],k,'valid'),np.convolve(Q[:,1],k,'valid')]
def polar(P,volta=0.):
    q=alisa(P)-C; a=np.unwrap(np.arctan2(q[:,1],q[:,0])); a-=2*PI*round((a.mean()-volta)/(2*PI)); o=np.argsort(a); return lambda t:np.interp(t,a[o],np.hypot(*q.T)[o])
RH=polar(ABA); RO=polar(OESTE,PI); RD=polar(DENTRO,PI)
def RF(t): return (np.abs(np.cos(t)/48.)**4+np.abs(np.sin(t)/62.5)**4)**-.25      # a mureta do campo
def pt(t,r): return C+np.array([math.cos(t),math.sin(t)])*r
def q_av(p):
    """distância com sinal até o eixo da avenida: positiva do lado sul"""
    a,b=(AV[0],AV[1]) if p[0]>-33 else (AV[1],AV[2]); u=(b-a)/np.hypot(*(b-a)); return float((p[0]-a[0])*u[1]-(p[1]-a[1])*u[0])
def RW(t):
    """face de fora da arquibancada do oeste, recuada na ponta que chega perto demais da avenida"""
    r=float(RO(t))
    while q_av(pt(t,r))>-8.: r-=.1
    return r
def acha(t,alvo,d0=-.6,d1=60.):
    """recuo d em que a nervura t está a `alvo` metros do eixo da avenida"""
    f=lambda d:q_av(pt(t,RH(t)-d))-alvo
    if f(d0)*f(d1)>0: return None
    for _ in range(40):
        h=(d0+d1)/2
        if f(d0)*f(h)<=0: d1=h
        else: d0=h
    return (d0+d1)/2
DP,DB=9.3,11.4      # recuo dos pilares e do fundo do anel de baixo
def rua(t):
    """(pilar de fora, pilar de dentro) da nervura t quando a avenida passa debaixo dela; None se não passa"""
    if q_av(pt(t,RH(t)-DP))<=-8.4: return None
    di=acha(t,-8.3); do=acha(t,8.6,-1.2); return (None if do is None else min(do,DP)),di
RUA=[rua(t) for t in TN]; BAIA=[RUA[i] is not None or RUA[i+1] is not None for i in range(N)]
def yl(t,d): f=RH(t)-RF(t); return 1.7+12.5*(f-d)/(f-DB)      # altura do anel de baixo
def yu(d): return 33.2-.6*d      # fundo do anel de cima
def tira(m,mat,t,R,S,col,v0=0.,lu=None):
    """faixa entre duas nervuras seguindo a linha S=[(d,y)...] (ou um par de linhas, uma por nervura). Subindo ou indo para dentro, a face olha para fora e para cima"""
    a,b=S if isinstance(S,tuple) else (S,S); l=(R(t[0])+R(t[1]))/2*abs(t[1]-t[0]) if lu is None else lu; v=v0; cs=col if isinstance(col,list) else [col]*(len(a)-1); u0=t[0]*100
    P=[(np.insert(pt(t[0],R(t[0])-p[0]),1,p[1]),np.insert(pt(t[1],R(t[1])-q[0]),1,q[1])) for p,q in zip(a,b)]
    for (A,B),(D,E),c in zip(P,P[1:],cs): h=np.linalg.norm(D-A); m.quad(mat,B,A,D,E,c,[(u0+l,v),(u0,v),(u0,v-h),(u0+l,v-h)]); v-=h
def placa(m,mat,t,R,poly,e,col):
    """chapa no plano da nervura, com as duas faces: contorno em (d,y)"""
    o=pt(t,R(t)); u=(-math.cos(t),0.,-math.sin(t)); w=np.array([math.sin(t),0.,-math.cos(t)])
    for s in(1,-1): m.perfil(mat,Polygon(poly) if not isinstance(poly,Polygon) else poly,(o[0],0.,o[1]),u,Y,w*s,e/2,col)
def peca(m,mat,t,R,d0,d1,y0,y1,e,col,faces='xXYyzZ'):
    p=pt(t,R(t)-(d0+d1)/2); m.caixa(mat,(p[0],(y0+y1)/2,p[1]),(e,y1-y0,abs(d1-d0)),col,rot=PI/2-t,faces=faces)
def degraus(d0,y0,d1,y1,n,sobe=True):
    """linha em degraus de (d0,y0) a (d1,y1): anda na horizontal e depois na vertical"""
    o=[(d0,y0)]
    for i in range(n): d=d0+(d1-d0)*(i+1)/n; o+=[(d,o[-1][1]),(d,y0+(y1-y0)*(i+1)/n)]
    return o
def manchas(n,c,a,b,sem):
    g=np.random.default_rng(sem); return [cor(c,(a+(b-a)*i/max(n-1,1))*(.93+.12*g.random())) for i in range(n)]
def listras(n,c,a,b,sem): return [cor(k,.72 if i%2==0 else 1.06) for i,k in enumerate(manchas(n,c,a,b,sem))]      # por baixo, o espelho do degrau pega luz e o piso fica na sombra
def anel_de_cima(m):
    for i in range(N):
        t=(TN[i],TN[i+1]); S=degraus(25.,yu(25.),.6,yu(.6),20); tira(m,'concreto',t,RH,S,listras(40,CO,.78,1.04,i))
        tira(m,'concreto',t,RH,[(.3,32.3),(.3,35.),(.65,35.),(.65,33.7)],[cor(CL,.96),CL,cor(CL,.9)]); tira(m,'concreto',t,RH,[(.6,yu(.6)),(.3,32.3)],cor(CO,.8)); tira(m,'concreto',t,RH,degraus(.65,33.7,25.,18.95,16),manchas(32,CL,1.,.92,i+70))
        tira(m,MO,t,RH,[(25.35,20.1),(25.35,17.9),(25.,17.9)],cor(BR,.93)); tira(m,MO,t,RH,[(25.,18.9),(25.,20.1),(25.35,20.1)],BR)
        tira(m,'concreto',t,RH,[(22.2,19.6),(11.2,19.6)],cor(CE,.72)); tira(m,'concreto',t,RH,[(11.2,20.),(22.,20.)],CE); tira(m,MO,t,RH,[(11.2,20.),(10.95,20.),(10.95,21.6),(11.25,21.6),(11.25,20.)],[cor(BR,.8),cor(BR,.93),BR,cor(BR,.8)])
        tira(m,'concreto',t,RH,[(15.6,13.),(15.6,19.6)],cor(CE,.5))
        if i%3==1:      # boca de acesso no meio da arquibancada
            a=(t[0]+t[1])/2; d=14.; y=33.7-(d-.65)*.606
            peca(m,'concreto',a,RH,d-1.,d+1.,y-.15,y+1.7,2.9,CL,'xXYZz'); peca(m,'vidro_escuro',a,RH,d-.8,d+1.05,y-.1,y+1.4,2.1,'#1d1b19','zZ')
def nervura(m,i):
    """pilar, mão do anel de cima e viga do anel de baixo, num plano só"""
    t=TN[i]; r=RUA[i]; L=lambda d:yl(t,d)-.55; cima=[(.35,yu(.35)),(.35,yu(.35)-.55),(10.5,25.),(10.65,13.),(12.1,13.),(12.15,23.6),(25.,yu(25.)-.9),(25.,yu(25.)+.3),(12.,yu(12.)+.3),(.35,yu(.35)+.3)]; placa(m,'concreto',t,RH,cima,.85,CO)
    if r is None:
        d1=38.; placa(m,'concreto',t,RH,[(8.8,-.6),(10.55,13.2),(12.15,13.9),(d1,L(d1)+.2),(d1,L(d1)-.7),(14.,L(14.)-1.3),(12.,11.),(10.1,-.6)],.85,CO); peca(m,'tinta',t,RH,8.45,10.2,-.5,1.35,1.45,OL,'xXYzZ'); placa(m,'tinta',t,RH,[(8.72,1.3),(9.02,3.6),(10.5,3.6),(10.3,1.3)],.91,OL); return
    do,di=r; fora=[(do-.7,-.6),(do-.7,12.2),(do-.2,12.8)] if do is not None else [(7.6,12.1),(7.6,13.1)]; d1=max(di+9.,38.)
    P=fora+[(DB+.7,13.9),(d1,L(d1)+.2),(d1,L(d1)-.7),(di+.55,L(di+.55)-1.1),(di+.55,-.6),(di-.55,-.6),(di-.55,L(di-.55)-1.1),(max(12.6,di-4. if di<16 else 12.6),L(12.6)-1.25)]+([(do+.7,10.9),(do+.7,-.6)] if do is not None else [])
    p=Polygon(P); placa(m,'concreto',t,RH,p if p.is_valid else p.buffer(0),1.1,CO); peca(m,'tinta',t,RH,di-.6,di+.6,-.5,3.3,1.2,OL,'xXYzZ')
    if do is not None: peca(m,'tinta',t,RH,do-.76,do+.76,-.5,2.3,1.22,OL,'xXYzZ')
def anel_de_baixo(m):
    for i in range(N):
        t=(TN[i],TN[i+1]); f=[RH(u)-RF(u) for u in t]; A,B=[degraus(DB,14.2,f[k],1.7,20) for k in(0,1)]; tira(m,'concreto',t,RH,(A,B),manchas(40,CL,.9,1.,i+140))
        av=BAIA[i]; aberta=av or TN[i]<math.radians(-27)
        if aberta:
            S=[degraus(38.,yl(u,38.)-.55,DB,13.65,20) for u in t]; tira(m,'concreto',t,RH,(S[0],S[1]),listras(40,CE,.55,.95,i+210)); tira(m,'concreto',t,RH,[(38.,-.3),(38.,yl(t[0],38.)-.3)],ES)
            tira(m,MO,t,RH,[(DB+.2,13.5),(10.95,13.9),(10.95,15.8),(11.3,15.8),(11.3,14.2)],[cor(BR,.75),cor(BR,.93),BR,cor(BR,.8)]); tira(m,'concreto',t,RH,[(DB+.2,13.5),(DB+.2,14.2)],CE)
        if av:
            di=[RUA[i+k][1] if RUA[i+k] is not None else DP+.6 for k in(0,1)]; do=[RUA[i+k][0] if RUA[i+k] is not None else DP for k in(0,1)]
            muro(m,t,di,3.2,i); tira(m,'concreto',t,RH,tuple([(d+.3,.06),(38.,.06)] for d in di),cor(ES,1.3))
            if do[0] is None or do[1] is None or RUA[i] is None or RUA[i+1] is None:      # onde a avenida corta a fileira de fora, uma viga funda segura as nervuras
                tira(m,'concreto',t,RH,[(DP+1.1,11.3),(DP-.5,11.3),(DP-.5,13.3),(DP+1.3,13.5)],[cor(CE,.7),CO,CL])
        elif aberta:
            muro(m,t,[9.75,9.75],3.4,i); tira(m,'concreto',t,RH,[(10.,.06),(38.,.06)],cor(ES,1.3)); tira(m,MO,t,RH,[(10.2,3.4),(10.45,5.4)],cor(BG,.98)); tira(m,'concreto',t,RH,[(10.5,5.4),(10.3,5.4),(10.36,5.9),(10.6,5.9)],CE); tira(m,MO,t,RH,[(10.55,5.9),(10.65,6.8),(10.95,6.8),(10.9,3.)],[cor(BG,1.03),CL,cor(BG,.6)]); tira(m,'concreto',t,RH,[(11.1,8.9),(10.5,8.9),(10.55,9.5),(11.1,9.5),(11.1,8.9)],[cor(CE,.7),CO,CO,CE])
        else:
            muro(m,t,[9.75,9.75],3.4,i); k=i%4; tira(m,MO,t,RH,[(10.2,3.4),(10.4,5.2)],cor(BG,.98) if k<2 else cor(BR,.95)); tira(m,'concreto',t,RH,[(10.5,5.2),(10.25,5.2),(10.3,5.7),(10.6,5.7)],CE); tira(m,MO,t,RH,[(10.45,5.7),(10.75,8.4),(11.1,8.4)],cor(BR,.97) if k else cor(BG,1.02))
            tira(m,'concreto',t,RH,[(13.5,8.4),(13.5,10.4)],cor(ES,.9)); tira(m,'concreto',t,RH,[(11.1,8.4),(13.5,8.4)],cor(CE,.7)); tira(m,'concreto',t,RH,[(13.5,10.4),(10.7,10.4),(10.8,11.)],[cor(CE,.55),CO]); tira(m,'cobogo',t,RH,[(10.95,11.),(11.25,16.6)],cor(CO,1.02)); tira(m,'concreto',t,RH,[(11.2,16.6),(10.95,16.6),(10.95,17.1),(15.6,17.1)],[CE,CO,cor(CE,.7)])
            a=(t[0]+t[1])/2; w=(t[1]-t[0])*.17
            for s in(-1,1): peca(m,'vidro_escuro',a+s*w,RH,10.3,10.8,6.3,7.3,1.5,'#2b2f30','Z'); peca(m,'concreto',a+s*w,RH,10.25,10.8,7.3,7.5,1.8,CE,'xXYyZ')
            if k==2: peca(m,'vidro_escuro',a,RH,10.75,11.2,13.2,14.4,1.9,'#3d474b','Z'); peca(m,MO,a,RH,10.7,11.2,13.05,13.2,2.2,BR,'xXYyZ')
def muro(m,t,d,h,i):
    """muro branco entre pilares, escorrido de chuva, com portão preto em alguns vãos"""
    a,b=pt(t[1],RH(t[1])-d[1]),pt(t[0],RH(t[0])-d[0]); P=np.array([b,a]); escorrido(m,P,-.5,h,BR,SJ,i+5,MO,.55,5,.5); m.b[(m.no,MO)][2][-1]*=3.; u=(b-a)/np.hypot(*(b-a)); w=np.array([-u[1],u[0]]); l=np.hypot(*(b-a))
    w=w if (pt((t[0]+t[1])/2,300)-a)@w>0 else -w; M=np.array([[u[0],0,w[0]],[0,1,0],[u[1],0,w[1]]])
    with m.com(M,(a[0],0,a[1])):
        bl(m,MO,0,l,h,h+.12,-.35,.06,cor(BR,.97),'xXYyZz'); bl(m,MO,0,l,-.5,.35,0,.05,cor(BR,.86),'YZ')
        if i%5==2: bl(m,'ferro',l*.2,l*.8,0,2.75,.02,.07,'#24272a','xXYZ'); [bl(m,'ferro',l*(.2+.1*k)-.03,l*(.2+.1*k)+.03,0,2.75,.07,.12,'#3a3f42') for k in range(7)]; bl(m,'concreto',l*.2-.3,l*.8+.3,2.75,3.1,-.02,.16,CL,'xXYyZ')
def topos(m):
    """as pontas da ferradura e os dois vãos que a separam da arquibancada coberta"""
    for t in(A0,A1): placa(m,'concreto',t,RH,[(.3,32.3),(.3,35.),(.65,35.),(25.35,20.1),(25.35,17.9),(25.,17.9)],.5,CL); f=RH(t)-RF(t); placa(m,'concreto',t,RH,[(DB,14.2),(f,1.7),(f,0),(36.,0),(36.,yl(t,36.)-1.),(DB,13.)],.4,CO)
    for a,b,ra,rb in((A1,W0,RH(A1)-20.5,96.),(W1,A0+2*PI,105.,RH(A0)-12.)):
        T=np.linspace(a,b,3); R=lambda u,a=a,b=b,ra=ra,rb=rb:np.interp(u,[a,b],[ra,rb])
        for k in range(2):
            t=(T[k],T[k+1]); S=[degraus(0.,10.4,R(u)-RF(u),1.7,16) for u in t]; tira(m,'concreto',t,R,(S[0],S[1]),manchas(32,CL,.9,1.,k+400)); tira(m,MO,t,R,[(-.05,-.5),(-.05,3.4)],BR); tira(m,'concreto',t,R,[(-.05,3.4),(-.05,11.5),(.3,11.5),(.3,10.3)],[CO,CL,CE])
            for u in((T[k]*3+T[k+1])/4,(T[k]+T[k+1]*3)/4): peca(m,'concreto',u,R,-.45,.1,-.5,10.9,.7,CO,'xXYZz')
def coberta(m):
    """arquibancada do lado oeste: fachada de andares, cadeiras e teto de concreto em balanço"""
    for j in range(NW):
        t=(TW[j],TW[j+1]); a=(t[0]+t[1])/2; g=[RW(u)-RD(u) for u in t]; f=[RW(u)-RF(u) for u in t]; S=[degraus(g[k],9.5,f[k],1.7,14) for k in(0,1)]; tira(m,'concreto',t,RW,(S[0],S[1]),manchas(28,CL,.9,1.,j+500))
        tira(m,MO,t,RW,([(4.,19.9),(4.,20.)],)*2,BR); S=[degraus(4.,19.6,g[k]-.3,10.9,15) for k in(0,1)]; tira(m,'concreto',t,RW,(S[0],S[1]),[cor('#7f8f98' if q%2==0 else CL,.96+.08*((q*7+j)%5)/4) for q in range(30)]); tira(m,MO,t,RW,([(g[0]-.3,10.9),(g[0]-.3,11.9),(g[0],11.9),(g[0],9.5)],[(g[1]-.3,10.9),(g[1]-.3,11.9),(g[1],11.9),(g[1],9.5)]),BR)
        tira(m,'concreto',t,RW,[(4.,19.6),(4.,23.6)],cor(CE,.9)); tira(m,MO,t,RW,[(17.5,23.9),(3.5,23.1),(-.1,23.1)],[cor(BR,.86),cor(BR,.8)]); tira(m,MO,t,RW,[(-.1,23.1),(-.1,24.3),(.3,24.3)],BR); tira(m,'concreto',t,RW,[(.3,24.),(18.6,24.7)],'#c3c0b6'); tira(m,MO,t,RW,[(18.6,25.),(18.6,23.85),(17.5,23.9)],[BR,cor(BR,.86)]); tira(m,MO,t,RW,[(.3,24.3),(.3,24.)],BR); tira(m,MO,t,RW,[(18.3,24.7),(18.3,25.),(18.6,25.)],BR)
        tira(m,MO,t,RW,[(0.,-.5),(0.,4.2)],cor(BR,.97))
        for y in(4.2,8.9,13.6,18.3):      # faixas de concreto e janelas corridas
            tira(m,'concreto',t,RW,[(.05,y),(-.12,y),(-.12,y+1.7),(.45,y+1.7)],[CE,CL,CO]); tira(m,'vidro_escuro',t,RW,[(.4,y+1.7),(.4,y+4.75)],'#3a454b'); tira(m,'concreto',t,RW,[(.45,y+4.7),(.05,y+4.7)],cor(CE,.8))
            for q in(.25,.5,.75): peca(m,MO,t[0]+(t[1]-t[0])*q,RW,.28,.42,y+1.7,y+4.7,.09,'#c9cccb','xXZ')
        peca(m,'ferro',a,RW,-.06,.2,0,2.5,1.9,'#30363a','xXYZ') if j%3==1 else peca(m,'vidro_escuro',a,RW,-.03,.2,2.2,3.2,4.6,'#2f383c','xXYyZ')
    for j,u in enumerate(TW): peca(m,'concreto',u,RW,-.45,.5,-.5,23.1,.75,CO,'xXYZz'); placa(m,MO,u,RW,[(.3,24.),(3.4,26.),(18.3,24.9),(18.3,24.6)],.35,BR); placa(m,'concreto',u,RW,[(3.6,23.1),(4.4,23.1),(4.4,14.),(3.6,14.)],.6,CO)
    for t in(W0,W1): g=RW(t)-RD(t); f=RW(t)-RF(t); placa(m,MO,t,RW,[(0.,-.5),(0.,23.1),(3.8,23.1),(3.8,20.7),(g,11.9),(g,9.5),(f,1.7),(f,-.5)],.5,cor(BR,.97)); [placa(m,'vidro_escuro',t,RW,[(1.2,y),(1.2,y+1.6),(3.2,y+1.6),(3.2,y)],.56,'#3a454b') for y in(6.,10.7,15.4,19.6)]
def campo(m):
    """gramado de 105 x 68 m, com as marcas da regra, traves e redes, fosso e casamatas"""
    T=np.linspace(0,2*PI,97); F=np.array([pt(t,RF(t)) for t in T]); g=Polygon(F); m.chapa('concreto',g,.05,'#a8a294'); m.chapa('grama',g.buffer(-3.6),.10,'#c9d8a8'); cx,cz=C
    for k in range(15): z0=cz-52.5+7*k; m.chapa('grama',box(cx-34,z0,cx+34,z0+7),.13,'#e3f0c4' if k%2 else '#bcd093')
    L=lambda p,f=False:m.chapa('tinta',LineString(p).buffer(.09,cap_style='square',join_style='mitre') if not f else p,.155,'#ffffff')
    L([(cx-34,cz-52.5),(cx+34,cz-52.5),(cx+34,cz+52.5),(cx-34,cz+52.5),(cx-34,cz-52.5)]); L([(cx-34,cz),(cx+34,cz)]); L(Point(cx,cz).buffer(9.24,40).difference(Point(cx,cz).buffer(9.06,40)),True); L(Point(cx,cz).buffer(.25),True)
    for s in(-1,1):
        zf=cz+s*52.5
        for w,p in((20.16,16.5),(9.16,5.5)): L([(cx-w,zf),(cx-w,zf-s*p),(cx+w,zf-s*p),(cx+w,zf)])
        L(Point(cx,zf-s*11).buffer(.25),True); arco=Point(cx,zf-s*11).buffer(9.24,40).difference(Point(cx,zf-s*11).buffer(9.06,40)); L(arco.difference(box(cx-30,min(zf,zf-s*16.5),cx+30,max(zf,zf-s*16.5))),True)
        with m.com(np.diag([1.,1.,float(s)]),(cx,.13,zf)):
            [m.tubo(MO,[(x,0,0),(x,2.44,0)],.07,'#ffffff',8) for x in(-3.73,3.73)]; m.tubo(MO,[(-3.8,2.5,0),(3.8,2.5,0)],.07,'#ffffff',8); [m.tubo(MO,[(x,2.44,0),(x,2.3,.9),(x,0,2.)],.03,'#dfe2e2',5,False) for x in(-3.73,3.73)]
            for x in np.arange(-3.6,3.7,.6): m.tubo(MO,[(x,2.44,.05),(x,2.3,.9),(x,.02,2.)],.012,'#f2f2f0',3,False)
            for y,z in((2.37,.45),(2.3,.9),(1.72,1.18),(1.15,1.45),(.58,1.72),(.05,1.98)): m.tubo(MO,[(-3.73,y,z),(3.73,y,z)],.012,'#f2f2f0',3,False)
        for x in(-34,34): m.tubo(MO,[(cx+x,.1,zf),(cx+x,1.7,zf)],.03,'#f2d34a',5)
    for i in range(96): a,b=F[i],F[i+1]; P=[(a[0],0,a[1]),(b[0],0,b[1])]; h=[(a[0],1.75,a[1]),(b[0],1.75,b[1])]; m.quad(MO,P[0],P[1],h[1],h[0],BR) if area2(np.array([C,a,b,C]))<0 else m.quad(MO,P[1],P[0],h[0],h[1],BR)
    for z in(-27.,13.):
        with m.com(rotY(PI/2),(-40.,.1,z)): bl(m,'concreto',-5,5,0,.3,-1.3,1.,CL,'xXYZz'); bl(m,MO,-5,5,.3,2.3,-1.3,-1.1,BR,'xXYZz'); bl(m,MO,-5,5,2.2,2.35,-1.3,.9,BR,'xXYyZz'); [bl(m,'tinta',x-.25,x+.25,.3,1.1,-.9,-.4,'#5f6f78','xXYZ') for x in np.arange(-4.5,4.6,.75)]
def escada(m,t):
    """torre de escada do lado leste: fuste de concreto e lances em ziguezague com peitoril branco"""
    p=pt(t,RH(t)-5.6)
    with m.com(rotY(PI/2-t),(p[0],0,p[1])):
        bl(m,'concreto',-2.3,2.3,-.5,18.,-1.9,-.4,CO,'xXYZz'); bl(m,'tinta',-2.34,2.34,-.5,3.,-1.94,-.36,OL,'xXYZz')
        for k in range(5):
            y0=1.+k*3.8; s=1 if k%2==0 else -1; a,b=(-4.2*s,y0),(4.2*s,y0+3.8); S=sorted((a,b))
            m.perfil('concreto',Polygon([(S[0][0],S[0][1]-.35),(S[1][0],S[1][1]-.35),(S[1][0],S[1][1]),(S[0][0],S[0][1])]),(0,0,-.3),X,Y,Z,1.9,CE); m.perfil('concreto',Polygon([(S[0][0],S[0][1]-.35),(S[1][0],S[1][1]-.35),(S[1][0],S[1][1]),(S[0][0],S[0][1])]),(0,0,1.6),X,Y,(0,0,-1.),1.9,CE)
            m.perfil(MO,Polygon([(S[0][0],S[0][1]-.45),(S[1][0],S[1][1]-.45),(S[1][0],S[1][1]+1.05),(S[0][0],S[0][1]+1.05)]),(0,0,1.6),X,Y,Z,.16,cor(BR,.97)); x=b[0]; bl(m,'concreto',min(x,x+1.5*s),max(x,x+1.5*s),b[1]-.35,b[1],-2.,1.7,CE,'xXYyZz'); bl(m,MO,min(x,x+1.55*s),max(x,x+1.55*s),b[1]-.45,b[1]+1.05,1.6,1.76,BR,'xXYyZz'); bl(m,MO,x+1.45*s-.08,x+1.45*s+.08,b[1]-.45,b[1]+1.05,-2.,1.7,BR,'xXYyZz')
ESCADAS=[math.radians(g) for g in(7.5,-16.,-38.)]
TORRES=[(96.4,71.7),(-83.,72.),(103.6,-53.6),(-86.,-88.)]; HT=46.
def torre(m,p):
    """torre de luz treliçada, inclinada para o campo, com o painel de refletores"""
    p=np.array(p); v=(C-p)/np.hypot(*(C-p)); e=math.atan2(v[0],v[1]); G='#a3a9aa'
    with m.com(rotY(e),(p[0],0,p[1])):
        q=lambda sx,sz,y:(sx*(1.35-.6*y/HT),y,sz*(1.35-.6*y/HT)+y*.13); n=13; m.caixa('concreto',(0,.3,0),(3.6,1.6,3.6),CL,faces='xXYzZ')
        for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1)): m.tubo(MO,[q(sx,sz,.9),q(sx,sz,HT)],[.13,.09],G,5,False)
        for k in range(n):
            y0,y1=.9+(HT-.9)*k/n,.9+(HT-.9)*(k+1)/n; V=[(-1,-1),(1,-1),(1,1),(-1,1)]
            for a,b in zip(V,V[1:]+V[:1]): m.tubo(MO,[q(*a,y1),q(*b,y1)],.05,G,3,False); m.tubo(MO,[q(*(a if k%2 else b),y0),q(*(b if k%2 else a),y1)],.05,G,3,False)
        with m.com(t=(0,HT,HT*.13)):
            bl(m,'ferro',-3.6,3.6,-.2,.0,-.9,.9,'#8d9496','xXYyZz')
            for r in range(5):
                for c in range(7): x=(c-3)*1.02; y=.15+r*.98; m.caixa('ferro',(x,y+.42,.25),(.86,.8,.4),'#3b4144',faces='xXYyz'); m.quad('vidro_simples',(x-.43,y+.02,.45),(x+.43,y+.02,.45),(x+.43,y+.82,.45),(x-.43,y+.82,.45),'#fffbe8')
            [m.tubo(MO,[(x,-.1,.0),(x,5.,.0)],.06,G,4,False) for x in(-3.5,0,3.5)]
def chao():
    """pé do estádio, sem a faixa da avenida e longe das ruas de serviço"""
    P=[pt(t,RH(t)-8.6) for t in np.linspace(A0,A1,160)]+[pt(t,np.interp(t,[A1,W0],[RH(A1)-20.5,96.])+.4) for t in np.linspace(A1,W0,5)[1:-1]]+[pt(t,RW(t)+.45) for t in np.linspace(W0,W1,80)]+[pt(t,np.interp(t,[W1,A0+2*PI],[105.,RH(A0)-12.])+.4) for t in np.linspace(W1,A0+2*PI,5)[1:-1]]
    u=AV; corta=LineString([tuple(q) for q in np.r_[[u[0]+(u[0]-u[1])],u,[u[2]+(u[2]-u[1])]]]).buffer(7.55); g=Polygon(P).buffer(0).difference(corta); return max(partes(g),key=lambda p:p.area)
def contorno(ps):
    o=[chao().simplify(.12)]
    for i,r in enumerate(RUA):
        if r is not None and r[0] is not None: p=pt(TN[i],RH(TN[i])-r[0]); q=box(-.65,-.8,.65,.8); o.append(shapely.affinity.translate(shapely.affinity.rotate(q,math.degrees(TN[i])-90,origin=(0,0)),p[0],p[1]))
    return o+[box(x-1.9,z-1.9,x+1.9,z+1.9) for x,z in TORRES]+[shapely.affinity.translate(shapely.affinity.rotate(box(-2.4,-2.,2.4,0.),math.degrees(t)-90,origin=(0,0)),*pt(t,RH(t)-5.6)) for t in ESCADAS]
def ergue(m):
    campo(m); anel_de_baixo(m); anel_de_cima(m); [nervura(m,i) for i in range(N+1)]; topos(m); coberta(m); [escada(m,t) for t in ESCADAS]; [torre(m,p) for p in TORRES]
