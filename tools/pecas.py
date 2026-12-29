"""Peças da garagem: carrocerias, rodas e enfeites -> modelos/pecas/*.glb.  Uso: cd tools && python3 pecas.py [nomes…]
As cores de pintura saem marcadas (vermelho, verde e azul puros) e o jogo troca pelas da pintura escolhida (scripts/garagem.gd)."""
import sys,os,math,random,numpy as np
ARG=sys.argv[1:]; sys.argv=['x','so=pecas']      # não gera karts nem itens ao importar
import importlib.util
sp=importlib.util.spec_from_file_location('modelos03',os.path.join(os.path.dirname(os.path.abspath(__file__)),'03_modelos.py')); M3=importlib.util.module_from_spec(sp)
try: sp.loader.exec_module(M3)
except SystemExit: pass
from malha import *; from esculpe import curva,raios; from shapely.geometry import Polygon,Point; V=lambda *a:np.array(a,float)
loft,coluna,sombrinha,CO=M3.loft,M3.coluna,M3.sombrinha,M3.CO
C1,C2,C3='#ff0000','#00ff00','#0000ff'; CRO='#d6d9de'; FE='#26272b'; MD='#b98350'; ME='#7d5230'
D=os.path.join(M3.DEST,'pecas'); os.makedirs(D,exist_ok=True); P={}
def peca(f): P[f.__name__]=f; return f
# ---- partes comuns
def eixos(m,mat='metal',c='#8b9098',r=.035):
    for s in(-1,1): m.tubo(mat,[(s*.30,.3,-.72),(s*.66,.27,-.72)],r,c,8); m.tubo(mat,[(s*.30,.33,.72),(s*.62,.31,.72)],r*1.25,c,8)
def banco(m,cor_=C2,couro='#26242a'):
    m.esfera('couro',(0,.47,.18),(.31,.09,.28),couro,18,10,.7)
    with m.com(rotX(.22),(0,.73,.46)): m.esfera('couro',(0,0,0),(.30,.33,.09),couro,18,12,.7); m.esfera('lataria',(0,.02,.05),(.315,.35,.08),cor_,18,12,.7)
def motor(m):
    m.caixa('metal',(0,.52,.82),(.36,.2,.3),'#7d828a')
    for i in range(5): m.caixa('ferro',(0,.63,.71+i*.055),(.4,.05,.02),'#2b2d31')
    m.torno('metal',[(.09,0),(.11,.03),(.11,.09),(.07,.13),(0,.14)],(0,.66,.83),'#d9b23c',14)
def canos(m,x=.32):
    for s in(-1,1): m.tubo('metal',[(s*(x-.05),.5,.78),(s*(x-.02),.52,1.0),(s*(x-.01),.6,1.18),(s*x,.66,1.28)],[.07,.07,.075,.09],CRO,12); m.tubo('ferro',[(s*x,.655,1.27),(s*x,.665,1.285)],.07,'#111111',12)
def faro(m,x,y,z,r=.09,aro=CRO):
    with m.com(rotX(-math.pi/2),(x,y,z)): m.torno('metal',[(r*.55,-.10),(r*1.02,-.03),(r*1.12,.0),(r*1.05,.022),(r*.95,.022)],(0,0,0),aro,20); m.torno('farol',[(r*.95,.018),(r*.7,.038),(0,.050)],(0,0,0),'#fff6d8',20)
def lant(m,x,y,z,r=.05): m.esfera('lanterna',(x,y,z),(r,r,r*.5),'#ff2a1a',12,8)
def tab(m,mat,x0,x1,y,z0,z1,e,c): m.caixa(mat,((x0+x1)/2,y,(z0+z1)/2),(abs(x1-x0),e,abs(z1-z0)),c)
# ---- carrocerias
@peca
def corpo_rua(m):
    M3.kart_chassi(m,C1,C2,C3,False)
@peca
def corpo_rolima(m):
    """carrinho de rolimã crescido: tábuas, caixote de feira e corda"""
    for i,x in enumerate((-.30,-.15,0,.15,.30)): tab(m,'madeira',x-.068,x+.068,.345,-1.10+.05*abs(i-2),1.0-.03*(i%2),.045,('#c08a55','#b57d49','#cb9660')[i%3])
    for z,l in((-.72,.60),(.72,.58)): tab(m,'madeira',-l,l,.300,z-.07,z+.07,.06,ME)
    for s in(-1,1):
        tab(m,'lataria',s*.375,s*.425,.41,-.92,.90,.16,C1); tab(m,'madeira',s*.36,s*.44,.505,-.92,.90,.03,ME)
        for z in(-.8,-.3,.2,.7): m.esfera('metal',(s*.430,.42,z),(.012,.018,.018),'#c9ccd2',8,6)
        m.tubo('palha',[(s*.40,.50,-.86),(s*.32,.62,-.70),(s*.10,.66,-.52)],.014,'#d9b36a',6)
    with m.com(rotX(-.55),(0,.42,-1.02)): tab(m,'lataria',-.36,.36,0,-.16,.16,.035,C2); m.perfil('tinta',Point(0,0).buffer(.10),(0,.019,0),(1,0,0),(0,0,-1),(0,1,0),.008,C3)
    tab(m,'madeira',-.05,.05,.395,-1.0,-.2,.05,ME)
    # caixote de feira como encosto
    for k in range(4): tab(m,'madeira',-.30,.30,.50+k*.115,.49+k*.022,.515+k*.022,.095,('#d0a068','#c4935a')[k%2])
    for s in(-1,1): m.tubo('madeira',[(s*.27,.36,.52),(s*.27,.92,.62)],.022,ME,6)
    m.esfera('tecido_pop',(0,.455,.18),(.29,.07,.27),C2,18,10,.7)
    m.caixa('madeira',(0,.50,.82),(.50,.26,.30),'#caa06a')
    for y in(.44,.52,.60): m.caixa('madeira',(0,y,.985),(.52,.05,.02),'#b88a52')
    motor_=m; canos(m,.36); faro(m,-.24,.52,-1.0,.075); faro(m,.24,.52,-1.0,.075); lant(m,-.30,.44,1.01); lant(m,.30,.44,1.01); m.tubo('madeira',[(.47,.34,.12),(.52,.70,.02)],[.022,.016],ME,8); eixos(m,'madeira',ME,.030)
@peca
def corpo_buggy(m):
    """buggy de praia: banheira de fibra, para-lamas soltos e santantônio cromado"""
    loft(m,'lataria',[(-1.06,0,.42,.20,.07,.7),(-.95,0,.42,.34,.12,.7),(-.70,0,.44,.40,.14,.65),(-.40,0,.40,.43,.15,.6),(0,0,.33,.47,.15,.5),(.45,0,.34,.48,.16,.5),(.85,0,.40,.42,.16,.6),(1.02,0,.42,.32,.10,.7)],C1,26)
    loft(m,'lataria',[(-1.0,0,.515,.10,.02,1),(-.7,0,.575,.13,.02,1),(-.42,0,.545,.15,.02,1)],C2,14)
    for s in(-1,1):
        a=np.linspace(-.35,math.pi*.92,14)
        for x,z,r,w in((.66,-.72,.34,.13),(.67,.72,.385,.17)): m.grade('lataria',np.array([[(s*(x-w),.27+math.sin(q)*r*.94,z-math.cos(q)*r) for q in a],[(s*(x-w*.5),.27+math.sin(q)*r*1.05,z-math.cos(q)*r*1.05) for q in a],[(s*(x+w*.5),.27+math.sin(q)*r*1.05,z-math.cos(q)*r*1.05) for q in a],[(s*(x+w),.27+math.sin(q)*r*.94,z-math.cos(q)*r) for q in a]]),C2); m.grade('lataria',np.array([[(s*(x+w),.27+math.sin(q)*r*.94,z-math.cos(q)*r) for q in a],[(s*(x+w*.5),.27+math.sin(q)*r*1.0,z-math.cos(q)*r) for q in a],[(s*(x-w*.5),.27+math.sin(q)*r*1.0,z-math.cos(q)*r) for q in a],[(s*(x-w),.27+math.sin(q)*r*.94,z-math.cos(q)*r) for q in a]]),C2)
        m.tubo('metal',[(s*.34,.40,.62),(s*.36,.95,.60),(s*.30,1.22,.57),(0,1.27,.56)],.026,CRO,10); m.tubo('metal',[(s*.32,1.10,.585),(s*.34,.52,1.02)],.020,CRO,8); m.tubo('metal',[(s*.50,.30,-.42),(s*.56,.28,0),(s*.50,.30,.42)],.030,CRO,8)
        m.tubo('metal',[(s*.22,.50,-.94),(s*.25,.63,-.98)],.016,CRO,8); faro(m,s*.25,.665,-.98,.085); lant(m,s*.28,.46,1.02)
        for k in range(3): m.caixa('lataria',(s*.20,.40,1.0-.0*k),(.02,.02,.02),C3)
    m.tubo('metal',[(-.40,.30,-1.08),(-.38,.44,-1.16),(.38,.44,-1.16),(.40,.30,-1.08)],.026,CRO,10); m.perfil('tinta',Point(0,0).buffer(.12),(0,.588,-.66),(1,0,0),(0,.10,-.99),(0,.99,.10),.010,C3)
    eixos(m); banco(m); motor(m); canos(m)
@peca
def corpo_jangada(m):
    """jangada de seis paus, com bancos e cabos"""
    for i,x in enumerate((-.42,-.255,-.085,.085,.255,.42)):
        z0=-1.20+.10*abs(i-2.5); L=[(x,.34+.05,z0),(x,.34,z0+.18),(x,.33,0),(x,.34,1.02-.03*abs(i-2.5))]; m.tubo('madeira',L,[.050,.082,.086,.080],('#d8b98a','#cdaa78')[i%2],12); m.tubo('lataria',[(x,.392,z0-.004),(x,.350,z0+.15)],[.054,.085],(C1,C2)[i%2],12)
    for z in(-.62,.05,.66): m.tubo('madeira',[(-.50,.435,z),(.50,.435,z)],.026,ME,8); [m.tubo('palha',[(x-.03,.40,z-.03),(x,.468,z),(x+.03,.40,z+.03)],.010,'#e3cb95',5) for x in(-.34,-.17,0,.17,.34)]
    tab(m,'lataria',-.40,.40,.50,-.90,-.66,.03,C1); m.perfil('tinta',Point(0,0).buffer(.085),(0,.518,-.78),(1,0,0),(0,0,-1),(0,1,0),.006,C3)
    for s in(-1,1): m.tubo('madeira',[(s*.34,.42,-.88),(s*.34,.50,-.88)],.022,ME,6); m.tubo('madeira',[(s*.34,.42,-.68),(s*.34,.50,-.68)],.022,ME,6); faro(m,s*.30,.58,-.90,.070,'#d9b23c'); lant(m,s*.34,.46,1.04)
    tab(m,'lataria',-.32,.32,.455,.02,.38,.05,C2)
    with m.com(rotX(.22),(0,.72,.46)): tab(m,'lataria',-.30,.30,0,-.02,.02,.50,C1); tab(m,'madeira',-.32,.32,.26,-.03,.03,.04,ME)
    m.torno('palha',[(.0,0),(.17,0),(.19,.10),(.17,.20),(.16,.20),(.15,.03)],(0,.42,.84),'#c89a55',18); m.tubo('palha',[(math.cos(a)*.10,.60,.84+math.sin(a)*.10) for a in np.linspace(0,6.28,16)],.030,'#e3cb95',6); canos(m,.40); eixos(m)
@peca
def corpo_besouro(m):
    """compacto de rabo redondo, para-lamas gordos e cromados"""
    loft(m,'lataria',[(-1.10,0,.36,.18,.10,.9),(-1.0,0,.40,.29,.17,.85),(-.75,0,.43,.34,.20,.8),(-.45,0,.41,.38,.17,.7),(0,0,.33,.44,.14,.55),(.45,0,.35,.45,.17,.6),(.78,0,.44,.40,.24,.8),(1.0,0,.42,.32,.20,.85),(1.14,0,.38,.18,.10,.9)],C1,28)
    for s in(-1,1):
        loft(m,'lataria',[(-1.10,s*.56,.33,.08,.08,.9),(-1.0,s*.58,.42,.14,.14,.9),(-.76,s*.60,.50,.16,.115,.85),(-.50,s*.57,.42,.13,.10,.85),(-.36,s*.53,.32,.07,.04,.9)],C2,20); loft(m,'lataria',[(.32,s*.53,.32,.07,.04,.9),(.48,s*.57,.45,.14,.10,.85),(.74,s*.60,.56,.18,.10,.85),(1.0,s*.57,.46,.15,.13,.9),(1.12,s*.54,.36,.08,.08,.9)],C2,20)
        tab(m,'ferro',s*.44,s*.66,.24,-.40,.36,.03,'#1d1e22'); m.tubo('metal',[(s*.66,.262,-.40),(s*.66,.262,.36)],.012,CRO,6); faro(m,s*.52,.50,-1.06,.095); lant(m,s*.56,.50,1.13,.055); m.tubo('metal',[(s*.40,.44,-.40),(s*.46,.42,0),(s*.45,.46,.42)],.012,CRO,6)
    for z,y0 in((-1.20,.30),(1.24,.32)): m.tubo('metal',[(-.60,y0,z*.90),(-.42,y0,z),(.42,y0,z),(.60,y0,z*.90)],.034,CRO,10); [m.tubo('metal',[(s*.24,y0-.08,z*1.005),(s*.24,y0+.10,z*1.005)],.024,CRO,8) for s in(-1,1)]
    m.tubo('metal',[(0,.555,-1.00),(0,.632,-.75),(0,.585,-.44)],.010,CRO,6); m.perfil('tinta',Point(0,0).buffer(.11),(0,.640,-.74),(1,0,0),(0,0,-1),(0,1,0),.010,C3)
    for i in range(6): a=(i-2.5)*.10; m.caixa('ferro',(a,.60,.98),(.030,.02,.16),'#1a1b1f')
    eixos(m); banco(m,C2,'#7a4a2a')
    for s in(-1,1): m.tubo('metal',[(s*.14,.24,1.05),(s*.14,.24,1.30)],.034,CRO,10); m.tubo('ferro',[(s*.14,.24,1.29),(s*.14,.24,1.305)],.026,'#111111',10)
@peca
def corpo_flecha(m):
    """monoposto baixo, com bico fino, asa dianteira e caixas laterais"""
    loft(m,'lataria',[(-1.34,0,.26,.05,.03,.9),(-1.15,0,.28,.10,.06,.8),(-.85,0,.34,.17,.12,.75),(-.50,0,.38,.27,.17,.7),(-.10,0,.33,.31,.13,.6),(.45,0,.32,.33,.15,.6),(.85,0,.40,.26,.18,.7),(1.12,0,.42,.12,.10,.8)],C1,26)
    loft(m,'lataria',[(-1.10,0,.335,.03,.012,1),(-.85,0,.455,.05,.014,1),(-.5,0,.545,.07,.014,1)],C2,12)
    for s in(-1,1):
        loft(m,'lataria',[(-.34,s*.46,.32,.13,.11,.45),(-.10,s*.47,.33,.17,.13,.45),(.36,s*.45,.32,.15,.12,.55),(.70,s*.34,.32,.06,.07,.7)],C2,18); m.caixa('ferro',(s*.46,.33,-.352),(.20,.15,.02),'#0e0f12'); tab(m,'lataria',s*.10,s*.60,.20,-1.36,-1.14,.018,C2); tab(m,'lataria',s*.16,s*.60,.245,-1.24,-1.10,.014,C1); m.perfil('lataria',Polygon([(-.15,0),(.13,0),(.13,.11),(-.05,.13)]),(s*.60,.17,-1.24),(0,0,1),(0,1,0),(s,0,0),.016,C3)
        m.tubo('metal',[(s*.14,.40,-.62),(s*.62,.30,-.72)],.016,'#8b9098',6); m.tubo('metal',[(s*.14,.30,-.86),(s*.62,.26,-.72)],.016,'#8b9098',6); m.esfera('farol',(s*.07,.36,-1.08),(.03,.022,.05),'#fff6d8',10,6); m.tubo('metal',[(s*.10,.46,1.0),(s*.10,.50,1.26)],[.045,.055],CRO,12); m.tubo('ferro',[(s*.10,.50,1.25),(s*.10,.502,1.268)],.043,'#111111',12)
    lant(m,0,.36,1.16,.045); loft(m,'lataria',[(.50,0,.90,.10,.12,.8),(.62,0,.86,.13,.17,.75),(.90,0,.70,.09,.15,.8),(1.10,0,.54,.03,.05,1)],C1,18); m.esfera('ferro',(0,.93,.495),(.07,.075,.02),'#0e0f12',14,8); m.perfil('tinta',Point(0,0).buffer(.085),(0,.520,-.72),(1,0,0),(0,.36,-.93),(0,.93,.36),.010,C3); eixos(m); banco(m,C1)
# ---- rodas: nós d (dianteira) e t (traseira), centradas na origem, eixo em x
def par(m,f):
    for no,r,l in(('d',.25,.22),('t',.29,.30)):
        m.no=no
        with m.com(rotZ(math.pi/2)): f(r,l)
def _k(c): return np.array(cor(c)[:4] if len(cor(c))>3 else [*cor(c),1.],float)
def malha_cor(m,mat,P,cor_,inv=False,uv=None):
    """grade com cor por vértice: cor_ é uma matriz (linhas, colunas) de cores em texto"""
    U={c:_k(c) for c in set(np.asarray(cor_).ravel())}; K=np.array([[U[c] for c in l] for l in cor_]); m.grade(mat,P,K,uv,inv)
def pneu(m,r,l,perf=.62,c='#1b1b1d',faixa=None,banda='rua'):
    """pneu com ombro redondo, sulcos de verdade e filetes na lateral"""
    NA=dict(rua=80,cravo=60,liso=80,neon=80)[banda]; y=np.array([-.5,-.5,-.505,-.505,-.5,-.5,-.47,-.40,-.31,-.29,-.12,-.09,.09,.12,.29,.31,.40,.47,.5,.5,.505,.505,.5,.5])*l; rr=np.array([perf,.68,.70,.84,.86,.90,.955,.985,.995,1,1,1,1,1,1,.995,.985,.955,.90,.86,.84,.70,.68,perf])*r
    G=[]; KK=[]; a=np.linspace(0,2*math.pi,NA+1)
    for q in range(len(y)):
        R=np.full(NA+1,rr[q]); u=abs(y[q])/l; esq=y[q]<0; j=np.arange(NA+1)%NA; k=[c]*(NA+1)
        if banda=='rua':
            if .08<u<.13: R-=r*.045 if u<.10 else 0
            elif u>.28 and u<.48: R-=r*.05*((j+(2 if esq else 0))%4==0)
            else: R-=r*.03*((j+1)%8==0)*(u<.13)
        elif banda=='cravo':
            if u<.30: R-=r*.085*(((j+(3 if esq else 0))%6)>=3)*(u>.05)+r*.085*(u<.05)
            elif u<.48: R-=r*.085*(((j+(0 if esq else 3))%6)>=3); R+=r*.02
        elif banda=='neon':
            if .08<u<.13: R-=r*.03
            elif u<.42: R-=r*.022*(((j+int(u*20)*(1 if esq else -1))%8)==0)
        else: R-=r*.02*(.08<u<.10)
        if faixa and .69*r<rr[q]<.845*r: k=[faixa]*(NA+1)
        elif u<.48: k=['#0b0b0c' if R[z]<rr[q]-r*.018 else '#26262a' for z in range(NA+1)]
        G.append(np.stack([np.cos(a)*R,np.full(NA+1,y[q]),-np.sin(a)*R],-1)); KK.append(k)
    malha_cor(m,'borracha',np.array(G),KK,uv=np.stack([np.tile(a*r,(len(y),1)),np.tile(np.r_[0,np.cumsum(np.hypot(np.diff(y),np.diff(rr)))][:,None],(1,NA+1))],-1))
def disco(m,r,l,s,L,mat,c,n=40): m.torno(mat,L if s>0 else [(q,-y) for q,y in L[::-1]],(0,s*l*.44,0),c,n,duro=25)
def aro(m,r,l,s,perf,c=CRO):      # borda polida entre o pneu e a calota
    disco(m,r,l,s,[(r*(perf+.015),.045*l),(r*perf,.10*l),(r*(perf-.05),.09*l),(r*(perf-.09),-.10*l)],'metal',c)
def porcas(m,r,l,s,n,R,c=C2,t=.020):
    for i in range(n): a=i*2*math.pi/n+.3; m.torno('metal',[(t,0),(t,.012),(t*.7,.020),(0,.021)] if s>0 else [(0,-.021),(t*.7,-.020),(t,-.012),(t,0)],(math.cos(a)*r*R,s*l*.47,-math.sin(a)*r*R),c,6,duro=20)
@peca
def roda_branca(m):
    """faixa branca de passeio, calota cromada em degraus e filete na cor do kart"""
    def f(r,l):
        pneu(m,r,l,.62,faixa='#f7f3e8')
        for s in(-1,1):
            aro(m,r,l,s,.64); disco(m,r,l,s,[(r*.56,-.02),(r*.52,.030),(r*.47,.040),(r*.44,.026)],'metal','#eef0f4'); disco(m,r,l,s,[(r*.44,.026),(r*.36,.030),(r*.34,.032)],'lataria',C1); disco(m,r,l,s,[(r*.34,.032),(r*.30,.052),(r*.22,.066),(r*.12,.075),(0,.078)],'metal','#eef0f4')
            for i in range(12): a=i*math.pi/6; m.esfera('metal',(math.cos(a)*r*.50,s*(l*.44+.036),-math.sin(a)*r*.50),(.012,.006,.012),'#ffffff',8,6)
    par(m,f)
@peca
def roda_cravo(m):
    """pneu de lama com cravos desencontrados, aro de aço com seis furos e trava colorida"""
    def f(r,l):
        pneu(m,r*1.02,l*1.10,.56,banda='cravo')
        for s in(-1,1):
            disco(m,r,l*1.08,s,[(r*.60,.012),(r*.56,.034),(r*.52,.034),(r*.49,.020)],'lataria',C1); disco(m,r,l,s,[(r*.50,.02),(r*.44,-.025),(r*.22,-.010),(r*.20,.012),(0,.014)],'ferro','#3f434b')
            for i in range(6):
                a=i*math.pi/3; m.torno('ferro',[(.034,0),(.030,.008),(0,.004)] if s>0 else [(0,-.004),(.030,-.008),(.034,0)],(math.cos(a)*r*.34,s*(l*.44-.012),-math.sin(a)*r*.34),'#0b0c0e',14)
            for i in range(12): a=(i+.5)*math.pi/6; m.esfera('metal',(math.cos(a)*r*.545,s*(l*1.08*.44+.036),-math.sin(a)*r*.545),(.010,.006,.010),'#d6d9de',8,5)
            porcas(m,r,l,s,5,.13,C2,.017); m.torno('metal',[(r*.09,0),(r*.08,.03),(0,.035)] if s>0 else [(0,-.035),(r*.08,-.03),(r*.09,0)],(0,s*l*.46,0),CRO,20)
    par(m,f)
@peca
def roda_sombrinha(m):
    """calota de sombrinha de frevo: oito gomos abaulados, varetas e ponteira dourada"""
    G4=[C1,C2,C3,'#f6f3ea']
    def f(r,l):
        pneu(m,r,l,.72,banda='liso')
        for s in(-1,1):
            aro(m,r,l,s,.735,'#eebd3a')
            for i in range(8):
                a0=i*math.pi/4; P=[]
                for q in np.linspace(0,1,8):
                    L=[]
                    for w in np.linspace(0,1,7): b=a0+w*math.pi/4; ab=math.sin(w*math.pi); R=r*.69*q*(1-.075*ab*q*q); h=.085*math.cos(q*1.45)-.012*ab*q; L.append((math.cos(b)*R,s*(l*.415+h),-math.sin(b)*R))
                    P.append(L)
                m.grade('tecido_pop',np.array(P),G4[i%4],inv=s>0)
                m.tubo('ouro',[(math.cos(a0)*r*.69*q,s*(l*.415+.085*math.cos(q*1.45)+.002),-math.sin(a0)*r*.69*q) for q in np.linspace(.04,1,8)],.0045,'#f0c750',6); m.esfera('ouro',(math.cos(a0)*r*.70,s*(l*.415+.012),-math.sin(a0)*r*.70),(.010,.010,.010),'#f0c750',8,6)
            m.torno('ouro',[(.030,.0),(.034,.008),(.018,.018),(.012,.034),(.016,.042),(0,.056)] if s>0 else [(0,-.056),(.016,-.042),(.012,-.034),(.018,-.018),(.034,-.008),(.030,0)],(0,s*(l*.415+.080),0),'#eebd3a',18)
    par(m,f)
@peca
def roda_carroca(m):
    """roda de carroça: raios torneados, aro de ferro rebitado e cubo pintado"""
    def f(r,l):
        w=l*.66; m.torno('ferro',[(r*.93,-w*.46),(r*.99,-w/2),(r,-w*.46),(r,w*.46),(r*.99,w/2),(r*.93,w*.46)],(0,0,0),'#565a62',48,duro=60)
        m.torno('madeira',[(r*.93,w*.45),(r*.91,w*.49),(r*.78,w*.49),(r*.755,w*.44),(r*.755,-w*.44),(r*.78,-w*.49),(r*.91,-w*.49),(r*.93,-w*.45)],(0,0,0),MD,48,duro=50)
        for s in(-1,1): m.torno('lataria',[(r*.875,s*w*.497),(r*.83,s*w*.497)][::s],(0,0,0),C1,48)
        for i in range(10):
            a=i*math.pi/5; e=V(math.cos(a),0,math.sin(a)); q=[.14,.24,.30,.36,.52,.66,.70,.74,.79]; rr=[.026,.022,.026,.020,.0185,.020,.026,.021,.025]; m.tubo('madeira',[e*r*x for x in q],rr,'#c99a63',12)
            for s in(-1,1): b=a+math.pi/10; m.esfera('metal',(math.cos(b)*r*.845,s*w*.49,math.sin(b)*r*.845),(.012,.007,.012),'#aeb3bb',8,6)
        for i in range(16): a=(i+.5)*math.pi/8; m.esfera('metal',(math.cos(a)*r*.998,0,math.sin(a)*r*.998),(.014,.014,.014),'#9aa0a8',8,6)
        L=[(0,-w*.80),(r*.10,-w*.79),(r*.12,-w*.70),(r*.17,-w*.66),(r*.18,-w*.52),(r*.24,-w*.40),(r*.27,0),(r*.24,w*.40),(r*.18,w*.52),(r*.17,w*.66),(r*.12,w*.70),(r*.10,w*.79),(0,w*.80)]; m.torno('madeira',L[3:10],(0,0,0),ME,32)
        for s in(-1,1): m.torno('lataria',[(r*.176,.50*w),(r*.186,.55*w),(r*.176,.67*w),(r*.12,.71*w)] if s>0 else [(r*.12,-.71*w),(r*.176,-.67*w),(r*.186,-.55*w),(r*.176,-.50*w)],(0,0,0),C2,32); m.torno('ouro',[(r*.12,.70*w),(r*.10,.80*w),(0,.82*w)] if s>0 else [(0,-.82*w),(r*.10,-.80*w),(r*.12,-.70*w)],(0,0,0),'#eebd3a',24)
    par(m,f)
@peca
def roda_neon(m):
    """perfil baixo, dez raios finos e um anel que acende"""
    def f(r,l):
        pneu(m,r,l,.80,'#141518',banda='neon')
        for s in(-1,1):
            aro(m,r,l,s,.82,'#2a2c31'); m.torno('lampada',[(r*.745,.0),(r*.752,.012),(r*.715,.016),(r*.705,.0)] if s>0 else [(r*.705,-.0),(r*.715,-.016),(r*.752,-.012),(r*.745,0)],(0,s*l*.40,0),C2,48); disco(m,r,l,s,[(r*.80,-.03),(r*.74,-.05),(0,-.05)],'ferro','#0d0e11')
            for i in range(5):
                a=i*2*math.pi/5
                for q in(-1,1):
                    P=[(math.cos(a+q*k*.17)*r*x,s*(l*.44+.030-.048*x),-math.sin(a+q*k*.17)*r*x) for x,k in((.10,.25),(.26,.35),(.45,.62),(.62,.88),(.745,1))]; m.tubo('lataria',P,[.026,.021,.016,.014,.017],C1,10)
            m.torno('metal',[(r*.20,-.01),(r*.19,.018),(r*.13,.030),(0,.032)] if s>0 else [(0,-.032),(r*.13,-.030),(r*.19,-.018),(r*.20,.01)],(0,s*l*.45,0),'#c9ccd3',30); m.esfera('lampada',(0,s*(l*.45+.030),0),(.022,.008,.022),C2,14,8)
    par(m,f)
# ---- enfeites traseiros
def hastes(m,x=.26,y=1.0,z=1.02):
    """dois braços cromados curvos, com sapata e parafuso"""
    for s in(-1,1):
        m.tubo('metal',curva([(s*x*.8,.56,.92),(s*x*.92,.66,1.02),(s*x,(y+.7)/2,z+.02),(s*x,y,z)],16),.018,CRO,12); m.torno('metal',[(.040,0),(.040,.012),(.026,.020),(.020,.030)],(s*x*.8,.555,.92),'#aeb3bb',18); m.esfera('metal',(s*x,y,z),(.028,.014,.028),CRO,14,8)
def placa_(m,mat,f,nu,nv,cor_,inv=False):
    """superfície f(u,v) com espessura zero, dos dois lados; cor_(u,v) devolve a cor"""
    U=np.linspace(0,1,nu); W=np.linspace(0,1,nv); G=np.array([[f(u,v) for u in U] for v in W]); K=[[cor_(u,v) for u in U] for v in W]
    for i in(inv,not inv): malha_cor(m,mat,G,K,i)
@peca
def asa_aerofolio(m):
    """dois planos com perfil de asa, aba dourada nas pontas e placas laterais recortadas"""
    hastes(m,.24,.945)
    def plano(y,z,c,ang,L,cor1,cor2):
        a=np.linspace(0,2*math.pi,25); X=np.linspace(-L,L,41); G=[];K=[]
        for x in X:
            k=1-.10*(x/L)**2; u=np.cos(a); esp=.17*np.sin(a)*np.sqrt(np.clip((1-u)/2,0,1))*1.15; p=np.stack([(u)*c/2*k,esp*c*k-.03*c*(1-u*u)],-1); G.append([(x,y+q[1]*math.cos(ang)-q[0]*math.sin(ang)*-1,z+q[0]*math.cos(ang)) for q in p]); K.append([cor2 if abs(abs(x)-L*.62)<L*.085 else cor1]*25)
        malha_cor(m,'lataria',np.array(G),K)
    plano(.965,1.04,.27,.12,.56,C1,C2); plano(1.055,1.155,.13,.42,.56,C2,C2)
    for s in(-1,1):
        q=Polygon([(-.17,-.09),(.12,-.12),(.20,-.05),(.205,.15),(.13,.16),(-.02,.07),(-.17,.05)]).buffer(-.02).buffer(.02,quad_segs=6); m.perfil('lataria',q,(s*.565-.0*s,.985,1.04),(0,0,1),(0,1,0),(s,0,0),.012,C2); m.perfil('lataria',q,(s*.565,.985,1.04),(0,0,1),(0,1,0),(-s,0,0),.012,C2)
        m.tubo('metal',[(p[0]*0+s*.565,.985+p[1],1.04+p[0]) for p in np.asarray(q.exterior.coords)],.012,CRO,8); m.esfera('lanterna',(s*.44,.985,1.155),(.05,.012,.012),'#ff2a1a',12,8)
    lant(m,0,.965,1.185,.045)
@peca
def asa_sombrinha(m):
    """sombrinha de frevo aberta, com varetas, bico e babado"""
    m.tubo('metal',curva([(0,.56,.92),(0,.72,1.0),(0,.90,1.045)],10),.018,CRO,12); G4=[C1,C2,C3,'#f8f5ec']
    with m.com(rotX(.50),(0,.86,1.02)):
        m.tubo('metal',[(0,-.10,0),(0,.40,0)],.011,'#e8ebef',10); R=.50; ALT=.27; h=lambda q:.40-ALT*(1-math.cos(q*1.32))/(1-math.cos(1.32))
        for i in range(8):
            a0=i*math.pi/4
            def f(u,v,a0=a0): b=a0+u*math.pi/4; ab=math.sin(u*math.pi); r_=R*v*(1-.085*ab*v**2); return (math.cos(b)*r_,h(v)-.022*ab*v,math.sin(b)*r_)
            placa_(m,'tecido_pop',f,9,12,lambda u,v,i=i:G4[i%4]); W=lambda u:f(u,1.)
            B=np.array([[V(*W(u))*[k,1,k]+V(0,-d+.010*math.sin(u*math.pi*8)*d/.05,0) for u in np.linspace(0,1,17)] for k,d in((1.0,0),(1.012,.022),(1.0,.050))])
            for iv in(False,True): m.grade('tecido_pop',B,G4[(i+1)%4],inv=iv)
            m.tubo('metal',[V(math.cos(a0)*R*v,h(v)-.008,math.sin(a0)*R*v) for v in np.linspace(.02,1,10)],.0055,'#dfe3e8',6); m.tubo('metal',[(0,.13,0),(math.cos(a0)*R*.52,h(.52)-.01,math.sin(a0)*R*.52)],.0045,'#c9ccd2',6); m.esfera('ouro',(math.cos(a0)*R*1.005,h(1)-.004,math.sin(a0)*R*1.005),(.014,.014,.014),'#eebd3a',10,8)
        m.torno('ouro',[(.034,.390),(.036,.402),(.014,.420),(.018,.446),(.010,.470),(0,.492)],(0,0,0),'#eebd3a',18); m.torno('metal',[(.022,.11),(.022,.15)],(0,0,0),CRO,14)
@peca
def asa_estandarte(m):
    """estandarte de bloco: pano pesado, moldura bordada em ouro, sombrinha em relevo, franja e pingentes"""
    ZP=1.055; m.tubo('madeira',[(0,.56,.97),(0,1.00,1.01),(0,1.50,1.045)],.019,ME,14); m.tubo('ouro',[(-.355,1.405,ZP),(.355,1.405,ZP)],.014,'#eebd3a',12); L=.31; ALT=.54
    for s in(-1,1): m.torno('ouro',[(.0,-.034),(.020,-.026),(.028,0),(.018,.024),(.0,.044)],(s*.365,1.400,ZP),'#eebd3a',16); m.tubo('tecido_pop',curva([(s*.365,1.37,ZP),(s*.372,1.24,ZP+.01),(s*.360,1.13,ZP+.02)],8),.008,C2,8); m.torno('tecido_pop',[(.0,.05),(.016,.04),(.024,.0),(.030,-.09),(.0,-.092)][::-1],(s*.360,1.11,ZP+.02),C2,16); m.torno('ouro',[(.024,-.012),(.027,0),(.024,.012)],(s*.360,1.125,ZP+.02),'#eebd3a',16)
    m.torno('ouro',[(.024,0),(.034,.02),(.016,.045),(.036,.085),(.030,.115),(0,.165)],(0,1.495,1.045),'#eebd3a',20); [m.torno('ouro',[(.019,-.015),(.026,0),(.019,.015)],(0,y,.97+(y-.56)*.08),'#eebd3a',16) for y in(.70,.90)]
    barra=lambda x:ALT+.085*abs(math.cos(x/L*math.pi*1.5))**.8-.02; onda=lambda x,t:.020*math.sin(x*17+t*1.6)*(t*.8+.2)+.020*t*t
    P=lambda x,t:(x,1.405-t*barra(x),ZP+.018+onda(x,t))
    def tinta(u,v): x=(u*2-1)*L; b=min(L-abs(x),v*barra(x),(1-v)*barra(x)); return C2 if b<.042 else C1
    placa_(m,'tecido_pop',lambda u,v:P((u*2-1)*L,v),57,45,tinta)
    for d in(.045,.062):      # bordado
        for s in(-1,1): m.tubo('ouro',[V(*P(s*(L-d),t))+[0,0,.006] for t in np.linspace(d/.5,1-d/.5,16)],.0045 if d<.05 else .003,'#f0c750',6)
        for t0 in(0,1): m.tubo('ouro',[V(*P(x,d/barra(x) if t0==0 else 1-d/barra(x)))+[0,0,.006] for x in np.linspace(-L+d,L-d,41)],.0045 if d<.05 else .003,'#f0c750',6)
    c=V(0,1.175,ZP+.045); G4=[C3,'#f8f5ec',C2,'#f8f5ec',C3,'#f8f5ec']      # sombrinha bordada em relevo
    for i in range(6):
        a0,a1=math.pi*i/6,math.pi*(i+1)/6
        m.grade('tecido_pop',np.array([[c+V(math.cos(a0+(a1-a0)*w)*.165*q*(1-.08*math.sin(w*math.pi)*q),math.sin(a0+(a1-a0)*w)*.135*q*(1-.08*math.sin(w*math.pi)*q),.022*math.sqrt(max(0,1-q*q))+.004) for w in np.linspace(1,0,6)] for q in np.linspace(0,1,7)]),G4[i])
        m.tubo('ouro',[c+V(math.cos(a0)*.165*q,math.sin(a0)*.135*q,.024*math.sqrt(max(0,1-q*q))+.006) for q in np.linspace(0,1,7)],.0038,'#f0c750',6)
    m.tubo('ouro',[c+V(math.cos(a)*.165*(1-.05*abs(math.sin(a*6))),math.sin(a)*.135*(1-.05*abs(math.sin(a*6))),.007) for a in np.linspace(0,math.pi,37)],.0048,'#f0c750',6); m.tubo('ouro',[c+V(-.165+.33*q,-.0+.012*abs(math.sin(q*math.pi*6)),.007) for q in np.linspace(0,1,37)],.0045,'#f0c750',6)
    m.tubo('ouro',curva([c+V(0,0,.01),c+V(0,-.10,.01),c+V(.012,-.135,.01),c+V(.036,-.135,.01),c+V(.040,-.112,.01)],14),.0065,'#f0c750',8)
    for s in(-1,1): e=Polygon([(math.sin(i*math.pi/5)*(.030 if i%2==0 else .013),math.cos(i*math.pi/5)*(.030 if i%2==0 else .013)) for i in range(10)]); m.perfil('ouro',e,V(*P(s*.185,.30*1.5))+[0,0,.004],(1,0,0),(0,1,0),(0,0,1),.008,'#f0c750')
    for q in np.linspace(-L+.004,L-.004,46): p0=V(*P(q,1)); m.tubo('ouro',[p0+[0,.006,0],p0+[.004*math.sin(q*60),-.030,.004],p0+[.008*math.sin(q*60),-.062,.006]],[.0062,.0055,.0030],'#eebd3a',5)
@peca
def asa_prancha(m):
    """longboard atravessado no rack, com faixas, longarina, deck de borracha e três quilhas"""
    hastes(m,.27,.90,1.0); Lg=.80
    def larg(t): return .195*max(0.,1-abs(t)**2.6)**.5*(1-.10*t)
    with m.com(rotX(.62),(0,.985,1.02)):
        m.tubo('metal',[(-.40,-.085,-.10),(.40,-.085,-.10)],.016,CRO,12); m.tubo('metal',[(-.40,-.085,.10),(.40,-.085,.10)],.016,CRO,12)
        T=np.sin(np.linspace(-math.pi/2,math.pi/2,57)); a=np.linspace(0,2*math.pi,33); G=[];K=[]
        for t in T:
            w=max(larg(t),.0015); e=.030*(max(0.,1-abs(t)**4))**.5+.002; ro=.075*abs(t)**2.4; L=[];k=[]
            for q in a:
                x_,y_=math.copysign(abs(math.cos(q))**.85,math.cos(q)),math.copysign(abs(math.sin(q))**.75,math.sin(q)); L.append((t*Lg,ro+y_*e,-x_*w)); d=y_>.12
                if d: k.append(C3 if abs(t+.52)<.035 or abs(t+.40)<.020 else C2 if abs(t+.46)<.10 or t>.80 else '#f8f4ea' if abs(x_)<.80 else C1)
                else: k.append(C1)
            G.append(L);K.append(k)
        malha_cor(m,'lataria',np.array(G),K); m.tubo('madeira',[(t*Lg,.075*abs(t)**2.4+.0315*(max(0.,1-abs(t)**4))**.5,0) for t in np.linspace(-.97,.97,40)],.0045,ME,6)
        for z in np.linspace(-.105,.105,8): m.caixa('borracha',(.50,.0385,z),(.20,.010,.020),'#26272b')
        for z,l_ in((0,.13),(-.095,.09),(.095,.09)):
            q=Polygon([(0,0),(l_,0),(l_*1.20,l_*1.05),(l_*.85,l_*.80),(l_*.35,l_*.40)]).buffer(.004); m.perfil('plastico',q,(.50,-.012,z-.005),(1,0,0),(0,-1,0),(0,0,1),.010,C2)
        for s in(-1,1): m.tubo('borracha',[(s*.27,-.088,-.205),(s*.27,.0,-.216),(s*.27,.040,-.17),(s*.27,.046,0),(s*.27,.040,.17),(s*.27,.0,.216),(s*.27,-.088,.205)],.011,'#17181b',8); m.caixa('metal',(s*.27,.050,.075),(.040,.014,.032),CRO)
        m.perfil('lataria',Point(0,0).buffer(.060),(0,.034,0),(1,0,0),(0,0,-1),(0,1,0),.004,C3); e=Polygon([(math.sin(i*math.pi/5)*(.046 if i%2==0 else .020),math.cos(i*math.pi/5)*(.046 if i%2==0 else .020)) for i in range(10)]); m.perfil('lataria',e,(0,.0385,0),(1,0,0),(0,0,-1),(0,1,0),.003,C2)
@peca
def asa_radiola(m):
    """paredão: caixa de graves, caixa de cornetas em cima, cantoneiras, luzes e alças"""
    def falante(x,y,z,r,k,luz=True):
        with m.com(rotX(k*math.pi/2),(x,y,z)):
            m.torno('metal',[(r*1.10,-.004),(r*1.12,.008),(r*1.02,.016),(r*.95,.010)],(0,0,0),CRO,26); m.torno('borracha',[(r*.96,.010),(r*.88,.024),(r*.79,.010)],(0,0,0),'#1b1c20',26); m.torno('plastico',[(r*.79,.010),(r*.55,-.018),(r*.32,-.040)],(0,0,0),'#3a3d45',26); m.torno('ouro',[(r*.34,-.040),(r*.30,-.012),(r*.18,.004),(0,.010)],(0,0,0),'#eebd3a',20)
            if luz: m.torno('lampada',[(r*1.155,-.002),(r*1.165,.009),(r*1.125,.010)],(0,0,0),C2,26)
            for i in range(8): a=i*math.pi/4; m.esfera('metal',(math.cos(a)*r*1.05,.014,math.sin(a)*r*1.05),(.008,.005,.008),'#8b9098',8,5)
    m.tubo('metal',[(-.36,.575,.98),(.36,.575,.98)],.020,CRO,12)
    for y,h,w,d in((.775,.185,.47,.155),(1.065,.098,.40,.135)):
        m.esfera('lataria',(0,y,1.0),(w,h,d),C1,40,16,.16)
        for k in(-1,1): m.esfera('ferro',(0,y,1.0+k*(d-.004)),(w*.94,h*.88,.008),'#141519',40,12,.16); m.tubo('metal',[(sx*w*.945*a_,y+h*.89*b_,1.0+k*(d+.004)) for sx in(1,) for a_,b_ in((-.96,-1),(.96,-1),(1,-.92),(1,.92),(.96,1),(-.96,1),(-1,.92),(-1,-.92),(-.96,-1))],.007,CRO,8)
        for sx in(-1,1):
            for sy in(-1,1):
                for k in(-1,1): m.esfera('metal',(sx*(w-.022),y+sy*(h-.022),1.0+k*(d-.022)),(.034,.034,.034),CRO,14,10,.5)
    for k in(-1,1):
        for s in(-1,1): falante(s*.245,.775,1.0+k*.158,.142,k)
        falante(0,1.065,1.0+k*.138,.066,k,False)
        for s in(-1,1):
            with m.com(rotX(k*math.pi/2),(s*.235,1.065,1.0+k*.136)): m.torno('metal',[(.030,.0),(.034,.004)],(0,0,0),CRO,20); m.esfera('ferro',(0,.004,0),(.105,.006,.052),'#0c0d10',28,8,.35); m.esfera('lataria',(0,.002,0),(.116,.006,.062),C2,28,8,.35); m.esfera('metal',(0,.010,0),(.020,.010,.020),'#d6d9de',12,8)
        for i in range(9): m.esfera('lampada',((i-4)*.044,.968,1.0+k*.152),(.012,.010,.008),(C1,C2,C3)[i%3],10,8)
    for s in(-1,1): m.tubo('metal',curva([(s*.472,.70,1.0),(s*.510,.72,1.0),(s*.515,.80,1.0),(s*.472,.84,1.0)],12),.011,CRO,10); m.esfera('lataria',(s*.28,1.18,1.0),(.05,.018,.05),C2,16,8); m.esfera('lampada',(s*.28,1.20,1.0),(.034,.034,.034),C2,16,12)
@peca
def asa_vela(m):
    """vela de jangada enfunada: panos costurados, faixas, amarras e flâmula"""
    ma=curva([(-.30,.58,.96),(-.30,1.05,1.00),(-.285,1.62,1.05)],16); m.tubo('madeira',ma,raios([.025,.021,.012],len(ma)),'#a9713f',14); bo=curva([(-.32,.80,1.0),(0,.775,1.10),(.40,.86,1.13)],14); m.tubo('madeira',bo,raios([.017,.015,.010],len(bo)),'#a9713f',12)
    def f(u,v):      # v: 0 embaixo, 1 no tope; u: 0 no mastro
        base=V(-.285+.66*u,.815+.030*u+.02*math.sin(u*math.pi),1.02+.10*u); topo=V(-.283,1.585,1.052); mas=V(-.297,.815,.985)*(1-v)+topo*v; esc=V(.372,.845,1.12)*(1-v)+topo*v; e=.055*math.sin(v*math.pi)*(1-v*.3); p=mas*(1-u)+esc*u; p[0]+=e*u*1.2; p[1]+=(-.03*math.sin(u*math.pi))*(1-v); p[2]+=.150*math.sin(u**.8*math.pi)*math.sin(min(1,v*1.15+.12)*math.pi)**.7; return tuple(p)
    placa_(m,'tecido',f,25,49,lambda u,v:C1 if .10<v<.24 else C2 if .27<v<.33 else C3 if v>.80 else '#f7f1e1')
    for v in(.10,.24,.27,.33,.45,.57,.69,.80): m.tubo('tecido',[V(*f(u,v))+[0,0,.0035] for u in np.linspace(0,1,14)],.0028,'#cdbf9c',5)
    for q in(0,1): m.tubo('palha',[f(q,v) for v in np.linspace(0,1,24)],.0075,'#e3cb95',7)
    m.tubo('palha',[f(u,0) for u in np.linspace(0,1,14)],.0075,'#e3cb95',7)
    for v in np.linspace(.04,.94,11): p=V(*f(0,v)); m.tubo('palha',[p+[math.cos(a)*.030-.012,.004*a-.012,math.sin(a)*.030-.004] for a in np.linspace(0,6.6,12)],.006,'#d9b36a',6)
    for u in np.linspace(.1,.95,7): p=V(*f(u,0)); i=bo[np.argmin(np.abs(bo[:,0]-p[0]))]; m.tubo('palha',[p+[0,.01,.004],(p+i)/2+[.004,0,.022],i+[0,-.014,.004],i+[0,.0,-.018],p+[0,.008,-.004]],.005,'#d9b36a',6)
    m.tubo('palha',[f(1,0),(.40,.70,1.08),(.34,.57,1.0)],.006,'#d9b36a',6); c=V(*f(.40,.52)); e=Polygon([(math.sin(i*math.pi/8)*(.085 if i%2==0 else .042),math.cos(i*math.pi/8)*(.085 if i%2==0 else .042)) for i in range(16)]); n_=np.cross(V(*f(.45,.52))-c,V(*f(.40,.57))-c); n_/=np.linalg.norm(n_); ex=np.cross([0,1,0],n_); ex/=np.linalg.norm(ex)
    for s in(-1,1): m.perfil('tecido_pop',e,c+n_*s*.012,ex*s,np.cross(n_,ex),n_*s,.006,C2); m.perfil('tecido_pop',Point(0,0).buffer(.036),c+n_*s*.018,ex*s,np.cross(n_,ex),n_*s,.004,C1)
    placa_(m,'tecido_pop',lambda u,v:(-.285+.24*u,1.615-.035*u-(v*(1-u)+.5*u)*.085+.012*math.sin(u*7),1.055+.03*math.sin(u*6)),13,4,lambda u,v:C2); m.esfera('ouro',(-.285,1.635,1.05),(.018,.022,.018),'#eebd3a',12,8)
@peca
def asa_alfaia(m):
    """alfaia de maracatu na garupa: bojo pintado, aros de madeira, cordas trançadas, pele e baquetas"""
    for s in(-1,1): m.tubo('metal',curva([(s*.20,.56,.92),(s*.20,.66,1.02),(s*.20,.76,1.22)],14),.018,CRO,12); m.tubo('metal',[(s*.20,.70,.86),(s*.20,.735,1.03),(s*.20,.80,1.21)],.016,CRO,12)
    with m.com(rotZ(math.pi/2),(0,.985,1.03)):
        m.torno('lataria',[(.222,-.25),(.228,-.10),(.230,0),(.228,.10),(.222,.25)],(0,0,0),C1,56)
        for y in(-.095,.095): m.torno('lataria',[(.2285,y-.022),(.2325,y-.018),(.2325,y+.018),(.2285,y+.022)],(0,0,0),C2,56)
        for i in range(10):      # losangos pintados no bojo
            a=i*2*math.pi/10; e=V(math.cos(a),0,math.sin(a)); u=V(-math.sin(a),0,math.cos(a)); m.perfil('lataria',Polygon([(0,.060),(.040,0),(0,-.060),(-.040,0)]),e*.2275,u,(0,-1,0),e,.006,C3)
        for s in(-1,1):
            A=[(.222,.205),(.246,.208),(.254,.222),(.254,.262),(.246,.276),(.214,.276),(.208,.262)]; m.torno('madeira',A if s>0 else [(r_,-y_) for r_,y_ in A[::-1]],(0,0,0),'#c48a52',56,duro=50); m.torno('tecido',[(.212,.262),(.12,.266),(0,.267)] if s>0 else [(0,-.267),(.12,-.266),(.212,-.262)],(0,0,0),'#f3e8cf',48); m.torno('tecido',[(.170,.2655),(.158,.2662)] if s>0 else [(.158,-.2662),(.170,-.2655)],(0,0,0),C1,48)
            for i in range(24): a=i*math.pi/12; m.esfera('ouro',(math.cos(a)*.2545,s*.242,math.sin(a)*.2545),(.007,.007,.007),'#eebd3a',8,6)
            for i in range(8): a=i*math.pi/4; e=V(math.cos(a),0,math.sin(a)); m.torno('tecido_pop',[(.020,-.002),(.020,.001)] if s>0 else [(.020,-.001),(.020,.002)],e*.10+V(0,s*.2675,0),(C1,C2,C3,C2)[i%4],16)
        N=12
        for i in range(N):
            a=i*2*math.pi/N; b=a+math.pi/N; d=a+2*math.pi/N; p=lambda q,y,r_=.248:V(math.cos(q)*r_,y,math.sin(q)*r_)
            m.tubo('palha',[p(a,-.27,.256),p(a,-.205,.258),p((a+b)/2,-.10,.243),p(b,0,.238),p((b+d)/2,.10,.243),p(d,.205,.258),p(d,.27,.256)],.0095,'#f0e2bd',8); m.tubo('palha',[p(a,.205,.259),p((a+b)/2,.10,.247),p(b,0,.243),p((b+d)/2,-.10,.247),p(d,-.205,.259)],.0095,'#e6d3a2',8); m.torno('couro',[(.018,-.024),(.022,0),(.018,.024)],p(b,0,.241),'#6b3f22',12)
    for s in(-1,1):
        q=[(s*.07-.27,1.262,.965),(s*.07,1.258,1.03),(s*.07+.25,1.252,1.10)]; m.tubo('madeira',q,[.012,.015,.017],'#d9a566',12); m.esfera('tecido',q[0],(.036,.036,.036),'#f8f3e6',18,12); m.torno('tecido_pop',[(.0165,-.012),(.0165,.012)],q[0],C1,14)
    for x in(-.10,.10): m.tubo('couro',[(x,1.225,.96),(x,1.285,1.03),(x,1.225,1.12)],.010,'#4a2c1a',8)
if __name__=='__main__':
    for n,f in P.items():
        if ARG and n not in ARG: continue
        m=M3.novo(); m.no='chassi' if n.startswith('corpo') else 'peca'; f(m)
        if n.startswith('corpo') and n!='corpo_rua': m.no='chassi'; coluna(m,C1,C2)
        if n.startswith('corpo'):
            for k in [k for k in m.b if k[0]=='volante' or (isinstance(k,tuple) and 'volante' in k)]: del m.b[k]
        m.pivos={k:v for k,v in m.pivos.items() if k!='volante'}; m.grava(f'{D}/{n}.glb'); print(n,sum(len(np.concatenate(b[4]))//3 for b in m.b.values()),'triângulos',{k[0] for k in m.b})
