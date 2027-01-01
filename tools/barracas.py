"""Barracas do Alto da Sé e das praças do Carmo, medidas nas fotos de rua: artesanato (toldo de quatro águas, beirada a 2,2 m e ponta a 3,1 m), tapioca (toldo amarelo de beirada reta e balcão), mesa com guarda-sol e o carrinho de toldo azul.
python3 tools/barracas.py grava modelos/obj_tenda_*.glb.  Origem no chão, no meio da peça; z para quem passa na rua."""
import math, os, sys, random, numpy as np
from shapely.geometry import Polygon, box, Point
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from malha import *
X=(1,0,0); Y=(0,1,0); Z=(0,0,1); TP='tecido_pop'; ME='metal'; PL='plastico'; MD='madeira'
CORES=['#e4483a','#f4c22b','#2f8fd0','#3aa86a','#f08a2c','#8a4fb0','#f2efe6','#d6457f','#1f6f7a']
def vela(m,L,col,y0,y1,aba=.16,bico=0,mat=TP):
    """toldo de quatro águas com a lona um pouco caída entre a ponta e os cantos; L: meia largura (x, z); aba: a franja que pende da beirada; bico: gomos da franja"""
    lx,lz=L; n=8; k=[(-lx,lz),(lx,lz),(lx,-lz),(-lx,-lz)]; h=lambda t:y0+(y1-y0)*(t**1.25)
    for a in range(4):
        p,q=np.array(k[a]),np.array(k[(a+1)%4]); G=[]
        for i in range(n+1):
            t=i/n; r=1-t; G.append([[(p+(q-p)*j/6)[0]*r,h(t)-.045*math.sin(math.pi*j/6)*r*(1-r)*4,(p+(q-p)*j/6)[1]*r] for j in range(7)])
        G=np.array(G); m.grade(mat,G,cor(col,1.0 if a%2==0 else .93)); m.grade(mat,G+[0,-.012,0],cor(col,.62),inv=True)
        w=float(np.hypot(*(q-p))); g=max(1,round(w/.24)) if bico else 1; ex=np.array([(q-p)[0]/w,0,(q-p)[1]/w]); nz=np.array([-ex[2],0,ex[0]])*-1
        f=Polygon([(0,.01),(w,.01)]+[pt for i in range(g,0,-1) for pt in((w*i/g,-aba+(.06 if bico else 0)),(w*(i-.5)/g,-aba),)]+[(0,-aba+(.06 if bico else 0))]) if bico else box(0,-aba,w,.01)
        o=np.array([p[0],y0,p[1]]); t=triang(f).reshape(-1,2); P=o+t[:,[0]]*ex+t[:,[1]]*np.array(Y); n_=np.cross(P[1]-P[0],P[2]-P[0]); fora=np.dot(n_,nz)>0
        P=P.reshape(-1,3,3); a_,b_=(P,P[:,::-1]) if fora else (P[:,::-1],P); m.tris(mat,a_+nz*.006,cor(col,.95)); m.tris(mat,b_-nz*.006,cor(col,.6))
def esteios(m,lx,lz,y,col='#c9cdce',r=.022):
    for x in(-lx,lx):
        for z in(-lz,lz): m.tubo(ME,[(x,0,z),(x,y,z)],r,col,6,False)
    for z in(-lz,lz): m.tubo(ME,[(-lx,y-.02,z),(lx,y-.02,z)],r*.8,col,5,False)
    for x in(-lx,lx): m.tubo(ME,[(x,y-.02,-lz),(x,y-.02,lz)],r*.8,col,5,False)
CAMISA=Polygon([(-.17,0),(.17,0),(.17,.40),(.27,.33),(.33,.44),(.17,.58),(.07,.58),(.0,.545),(-.07,.58),(-.17,.58),(-.33,.44),(-.27,.33),(-.17,.40)])
def camisa(m,o,ex,ez,col,k=1.,estampa=None):
    m.perfil(TP,CAMISA if k==1 else Polygon([(x*k,y*k) for x,y in CAMISA.exterior.coords]),o,ex,Y,ez,.02,col)
    if estampa: m.perfil(TP,Point(0,.30*k).buffer(.085*k,3),np.add(o,np.multiply(ez,.021)),ex,Y,ez,.002,estampa)
def banquinho(m,x,z,col='#f1f1ec'):
    m.caixa(PL,(x,.44,z),(.34,.035,.34),col)
    for a in(-1,1):
        for b in(-1,1): m.tubo(PL,[(x+a*.17,0,z+b*.17),(x+a*.13,.43,z+b*.13)],.017,col,5,False)
def cadeira(m,x,z,ang,col):
    """cadeira de plástico de braço"""
    with m.com(np.array([[math.cos(ang),0,math.sin(ang)],[0,1,0],[-math.sin(ang),0,math.cos(ang)]]),(x,0,z)):
        m.caixa(PL,(0,.42,0),(.44,.03,.42),col)
        for a in(-1,1):
            for b,to in((1,.60),(-1,.80)): m.tubo(PL,[(a*.25,0,b*.23),(a*.225,.42,b*.19),(a*.225,to,b*.20)],.02,col,5,False)
            m.caixa(PL,(a*.24,.61,.0),(.05,.025,.44),col)
        for i in range(5): m.caixa(PL,(-.16+.08*i,.63,-.215),(.05,.36,.02),cor(col,.96))
        m.caixa(PL,(0,.83,-.215),(.44,.07,.03),col)
def arte(m,col,sem=0):
    """barraca de artesanato: camisas penduradas de um lado, prateleiras de um lado, redes e colares nos outros, banca forrada embaixo"""
    rg=random.Random(sem); L=1.0; esteios(m,L,L,2.24); vela(m,(1.32,1.32),col,2.22,3.02,.13); m.torno(TP,[(.0,3.02),(.10,3.0),(.03,3.12),(0,3.16)][::-1] if False else [(.10,2.98),(.05,3.08),(0,3.15)],(0,0,0),cor(col,.9),8)
    pano=['#7b2f2a','#27506b','#b8860b','#3e5b3a'][sem%4]; m.caixa(TP,(0,.44,-.05),(1.72,.88,1.62),pano,faces='xXzZ'); m.caixa(MD,(0,.90,-.05),(1.86,.045,1.76),'#8f6a45')
    for k in range(3): m.caixa(TP,(-.55+.55*k,.45,.765),(.40,.62,.012),CORES[(sem+k*2)%9],faces='xXyYZ')      # panos estampados na frente da banca
    for i in range(16):      # miudezas: caixinhas, potes e bonecos de barro
        x=-.80+1.6*(i%8)/7+rg.uniform(-.03,.03); z=.60-.34*(i//8)+rg.uniform(-.04,.04); c=CORES[rg.randrange(9)]; h=rg.uniform(.08,.24)
        if i%3: m.caixa(PL,(x,.922+h/2,z),(rg.uniform(.09,.16),h,rg.uniform(.08,.13)),c,rot=rg.uniform(-.4,.4),faces='xXYzZ')
        else: m.torno('reboco',[(.035,0),(.075,h*.45),(.05,h*.8),(.055,h),(0,h)],(x,.922,z),rg.choice(['#b5623a','#8d4a2c','#c98a5a',c]),8)
    for i in range(5):      # camisas na beirada da rua
        if i in(1+sem%3,): continue
        camisa(m,(-.86+.43*i,1.58,1.03),X,Z,CORES[(sem*2+i*4)%9],.66,CORES[(sem+i*5+3)%9])
    with m.com(rotY(math.pi/2),(0,0,0)):      # lado direito de quem olha: redes dobradas e cangas compridas
        for i in range(6): m.caixa(TP,(-.80+.32*i,1.50,1.0),(.26,1.24,.045),CORES[(sem+i*2+1)%9],faces='xXzZy'); m.caixa(TP,(-.80+.32*i,1.5-.40+.27*(i%3),1.0),(.265,.12,.055),CORES[(sem+i*3+4)%9],faces='xXzZ')
    with m.com(rotY(-math.pi/2),(0,0,0)):      # lado esquerdo: três prateleiras com quadrinhos e caixas
        for y in(1.18,1.50,1.82): m.caixa(MD,(0,y,.93),(1.8,.025,.22),'#a57c50',faces='xXYyZ')
        for y in(1.18,1.50,1.82):
            for i in range(7): h=rg.uniform(.12,.24); m.caixa(PL,(-.76+.25*i,y+.013+h/2,.95),(.17,h,.05+.08*(i%2)),CORES[rg.randrange(9)],faces='xXYzZ')
    for i in range(9): x=-.8+.2*i; c=CORES[(sem+i)%9]; m.tubo(PL,[(x-.05,2.1,-1.0),(x-.035,1.74,-1.0),(x,1.64,-1.0),(x+.035,1.74,-1.0),(x+.05,2.1,-1.0)],.012,c,5,False)      # colares atrás
    banquinho(m,1.42,.55)
def tapioca(m,col='#dfae1c'):
    """barraquinha de tapioca: toldo amarelo de beirada reta, balcão pintado, fogareiro, bacias e isopor"""
    esteios(m,.98,.84,2.12,'#e9e6da',.026); vela(m,(1.16,1.02),col,2.12,2.66,.27); B=cor(col,.97)
    for z,c in((.985,'#c8402c'),(-.985,'#c8402c')): m.caixa(TP,(0,1.985,z*1.0455),(1.5,.05,.008),c)      # a tarja da beirada, sem nome nem marca
    m.caixa(MD,(0,.46,.52),(1.78,.90,.62),B,faces='xXzZ'); m.caixa(MD,(0,.93,.52),(1.90,.05,.74),'#f3ead0'); m.caixa(MD,(0,.80,.837),(1.80,.10,.02),'#c8402c',faces='xXyYZ')
    for x in(-.60,0,.60): m.perfil(MD,box(x-.24,.14,x+.24,.68).difference(box(x-.20,.18,x+.20,.64)),(0,0,.83),X,Y,Z,.012,cor(col,.78))
    m.caixa(ME,(-.52,1.0,.50),(.58,.10,.46),'#4a4d50'); 
    for x in(-.66,-.38): m.torno(ME,[(.0,.0),(.13,.0),(.135,.025),(.125,.03),(0,.012)],(x,1.055,.50),'#26282a',16); m.torno('reboco',[(0,0),(.10,0),(.10,.012),(0,.014)],(x,1.072,.50),'#f7f3ea',14)
    for x,c,r in((.02,'#f2f2ee',.13),(.32,'#4aa3d8',.12),(.60,'#e8e4d8',.14)): m.torno(PL,[(r*.7,0),(r,.10),(r*1.03,.11),(r*.93,.10),(0,.07)],(x,.957,.56),c,16)
    m.torno('reboco',[(.09,0),(.06,.045),(0,.06)],(.02,1.03,.56),'#fbfaf5',12); m.torno('reboco',[(.085,0),(.05,.04),(0,.05)],(.60,1.03,.56),'#f1e2b0',12)
    m.caixa(PL,(.74,.20,-.42),(.52,.40,.38),'#f6f6f2'); m.caixa(PL,(.74,.42,-.42),(.56,.05,.42),'#e8eaea'); m.torno(ME,[(.15,0),(.15,.38),(.10,.47),(.05,.50),(.05,.56),(0,.56)],(-.70,0,-.45),'#3f76b0',14)
    banquinho(m,.05,-.40,'#c8402c')
def mesa(m,col,cad):
    """mesa de plástico com guarda-sol e quatro cadeiras"""
    m.caixa(PL,(0,.71,0),(.80,.035,.80),'#f1f0ea'); m.tubo(ME,[(0,0,0),(0,2.42,0)],.022,'#dfe1e0',7,False); m.torno('concreto',[(.24,0),(.22,.09),(0,.09)],(0,0,0),'#a9a59b',12)
    for a in(-1,1):
        for b in(-1,1): m.tubo(PL,[(a*.36,0,b*.36),(a*.33,.70,b*.33)],.022,'#f1f0ea',5,False)
    n=8
    for i in range(n):
        a0,a1=i*math.tau/n,(i+1)*math.tau/n; c=cor(col,1. if i%2 else .86); R=1.12; q=lambda a,r,y:(math.cos(a)*r,y,-math.sin(a)*r); am=(a0+a1)/2
        G=np.array([[q(a0,R*t,2.46-.42*t**1.5),q(am,R*t*.965,2.455-.42*t**1.5),q(a1,R*t,2.46-.42*t**1.5)] for t in(1,.66,.33,.0)]); m.grade(TP,G,c); m.grade(TP,G+[0,-.012,0],cor(col,.55),inv=True)
        e=np.array([[q(a0,R,2.04),q(am,R*.965,2.035),q(a1,R,2.04)],[q(a0,R*1.005,1.93),q(am,R*.975,1.91),q(a1,R*1.005,1.93)]]); m.grade(TP,e[::-1],cor(col,.95)); m.grade(TP,e[::-1]*[.99,1,.99],cor(col,.55),inv=True)
    for k in range(4): a=k*math.pi/2+.35; cadeira(m,math.sin(a)*.78,math.cos(a)*.78,a+math.pi,cad)
    m.torno('vidro_escuro',[(.032,0),(.034,.13),(.013,.19),(.013,.24),(0,.24)],(.14,.728,.1),'#3b2a18',9); m.torno(PL,[(.03,0),(.036,.10),(.03,.1),(0,.02)],(-.12,.728,-.08),'#e9f0f2',9)
PECAS=dict(tenda_verde=lambda m:arte(m,'#1a6640',1),tenda_verde_b=lambda m:arte(m,'#1d6c45',2),tenda_azul=lambda m:arte(m,'#2560ad',3),tenda_clara=lambda m:arte(m,'#e9e1cf',4),tenda_tapioca=tapioca,mesa_sol=lambda m:mesa(m,'#7f2a58','#5d2760'))
def qual(cor_,rg):
    """a peça que mais parece com a cor anotada na tabela"""
    c=np.array(cor(cor_)); P=dict(tenda_verde=(.12,.48,.29),tenda_azul=(.18,.48,.80),tenda_clara=(.90,.86,.78),tenda_tapioca=(.91,.73,.16),mesa_sol=(.60,.20,.35)); n=min(P,key=lambda k:float(np.abs(c-P[k]).sum())); return 'tenda_verde_b' if n=='tenda_verde' and rg.random()<.5 else n
if __name__=='__main__':
    R=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'modelos')
    for k_,f_ in PECAS.items(): m_=Malha(); m_.no=k_; f_(m_); print(k_,m_.grava(os.path.join(R,f'obj_{k_}.glb')),'triângulos')
