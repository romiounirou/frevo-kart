"""Vida das ruas: carros, ônibus, motos, bancas, carrinhos de ambulante, bichos e pipas. Desenhos próprios, sem marca.
Rodar só estes modelos: python3 tools/03_modelos.py so=vida"""
import math, numpy as np
from shapely.geometry import Polygon
from malha import *; from marcos import texto, sombrinha
I3=np.eye(3)
def pneu(m,x,z,r=.31,l=.19):
    with m.com(rotZ(math.pi/2),(x,r,z)): m.torno('borracha',[(r*.6,-l/2),(r*.94,-l/2),(r,-l*.3),(r,l*.3),(r*.94,l/2),(r*.6,l/2)],(0,0,0),'#1b1b1d',14,duro=28); [m.torno('metal',[(r*.62,0),(r*.5,.02),(0,.03)] if s>0 else [(0,-.03),(r*.5,-.02),(r*.62,0)],(0,s*l*.44,0),'#c9ccd1',10) for s in(-1,1)]
def carro(m,loft,cor_,tipo):
    """frente para -z"""
    k=dict(hatch=(1.95,.60,1.00),seda=(2.2,.66,.98),perua=(2.15,.62,1.62)); L,y,_=k[tipo]
    S=[(-L,0,.52,.62,.15,.5),(-L+.10,0,.55,.76,.24,.42),(-L*.62,0,.60,.83,.31,.36),(-.5,0,.63,.85,.35,.34),(.6,0,.64,.85,.36,.34),(L*.7,0,.65,.84,.36,.36),(L-.10,0,.64,.78,.32,.42),(L,0,.60,.66,.20,.5)]
    loft(m,'lataria',S,cor_,18)
    f,t=(-.62,L-.35) if tipo!='seda' else (-.68,1.30); tf,tt=(-.02,t-.22) if tipo!='seda' else (.0,.92)      # base e teto da cabine
    B=[(-.74,f),(.74,f),(.74,t),(-.74,t)]; T=[(-.58,tf),(.58,tf),(.58,tt),(-.58,tt)]; yb,yt=.92,1.44
    P=[(x,yb,z) for x,z in B]; Q=[(x,yt,z) for x,z in T]
    for i in range(4):
        j=(i+1)%4; q=[P[i],P[j],Q[j],Q[i]]; n=np.cross(np.subtract(q[1],q[0]),np.subtract(q[3],q[0])); c=np.mean(q,0)-[0,1.1,(f+t)/2]
        if n@c<0: q=[q[1],q[0],q[3],q[2]]
        m.quad('vidro_escuro',*q,'#5a6b76')
        m.tubo('lataria',[P[i],Q[i]],[.055,.045],cor_,6,False)
    m.esfera('lataria',(0,yt,(tf+tt)/2),(.60,.07,(tt-tf)/2+.05),cor_,16,6,.45)
    for s in(-1,1):
        m.tubo('lataria',[(s*.755,.93,(f+t)/2),(s*.60,yt,(tf+tt)/2)],.035,cor_,6,False); m.esfera('farol',(s*.55,.62,-L+.07),(.16,.09,.07),'#fff6dc',9,6); m.esfera('emissivo_suave',(s*.60,.70,L-.05),(.12,.10,.06),'#c81d1d',9,6); m.esfera('lataria',(s*.92,.98,f+.25),(.09,.07,.05),cor_,8,5)
        for z in(-L*.63,L*.62): pneu(m,s*.75,z)
        m.caixa('plastico',(s*.80,.33,0),(.10,.12,L*.75),'#22252a')
    m.caixa('plastico',(0,.36,-L+.06),(1.25,.14,.10),'#22252a'); m.caixa('plastico',(0,.38,L-.05),(1.25,.14,.10),'#22252a'); m.caixa('plastico',(0,.52,L+.01),(.40,.12,.02),'#e8e8e4')
def onibus(m,cor_,faixa_,letreiro):
    R=lambda a,b,r:Polygon([(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),(a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)])
    m.extrude('lataria',R(1.26,5.6,.28),.38,3.02,cor_); m.extrude('lataria',R(1.275,5.615,.28),.95,1.22,faixa_,tampa=False); m.extrude('vidro_escuro',R(1.272,5.612,.28),1.42,2.45,'#4d5d68',tampa=False); m.extrude('plastico',R(1.275,5.615,.28),.38,.62,'#23262b',tampa=False)
    m.caixa('lataria',(0,3.12,1.0),(1.7,.22,2.6),'#e9ebec'); m.caixa('plastico',(0,2.70,-5.62),(1.9,.34,.05),'#15171b')
    with m.com(rotY(math.pi),(0,2.62,-5.65)): texto(m,'emissivo_letra',letreiro,.19,.02,'#ffb52e')
    for z in np.arange(-4.3,5.,1.45): [m.caixa('lataria',(s*1.28,1.94,z),(.02,1.04,.09),cor_) for s in(-1,1)]
    for z in(-4.1,.4): m.caixa('vidro_escuro',(1.285,1.45,z),(.02,1.9,.95),'#6d7f8b')
    for s in(-1,1):
        m.esfera('farol',(s*.88,.78,-5.60),(.2,.12,.05),'#fff6dc',9,6); m.caixa('emissivo_suave',(s*1.02,1.05,5.62),(.2,.42,.03),'#c81d1d'); m.tubo('plastico',[(s*1.2,2.6,-5.5),(s*1.42,2.45,-5.75),(s*1.42,2.1,-5.75)],[.03,.03,.07],'#15171b',6)
        for z in(-3.4,3.1): pneu(m,s*1.12,z,.48,.28)
def moto(m,c):
    for z in(-.62,.62): pneu(m,0,z,.29,.11)
    m.esfera('lataria',(0,.80,-.18),(.15,.15,.28),c,10,7); m.esfera('couro',(0,.80,.34),(.14,.07,.36),'#1d1d20',10,6); m.caixa('metal',(0,.42,.02),(.22,.30,.42),'#6d737a'); m.tubo('metal',[(0,.29,-.62),(0,.85,-.42),(0,1.02,-.36)],.035,'#c9ccd1',7); m.tubo('plastico',[(-.33,1.04,-.28),(0,1.02,-.38),(.33,1.04,-.28)],.022,'#1b1b1d',6); m.esfera('farol',(0,.88,-.50),(.09,.09,.06),'#fff6dc',8,6); m.tubo('metal',[(.14,.30,.1),(.16,.32,.75)],.045,'#c9ccd1',7); m.esfera('emissivo_suave',(0,.76,.70),(.06,.04,.04),'#c81d1d',7,5); m.tubo('metal',[(0,.4,.1),(-.22,.02,.16)],.015,'#888888',5)
def guarda(m,x,z,h,r,cs,y0=0):
    m.tubo('metal',[(x,y0,z),(x,h,z)],.025,'#dfe3e5',6)
    for i in range(8):
        a,b=i*math.pi/4,(i+1)*math.pi/4; A=(x+math.cos(a)*r,h-.28,z+math.sin(a)*r); B=(x+math.cos(b)*r,h-.28,z+math.sin(b)*r); P=(x,h+.12,z); m.tris('tecido',np.array([[P,B,A]]),cs[i%len(cs)]); m.quad('tecido',(A[0],A[1]-.16,A[2]),(B[0],B[1]-.16,B[2]),B,A,cs[i%len(cs)])
def ambulante(m,pessoa,nome,c,roupa,pele,chapeu,cab,fem):
    """carrinho virado para +z com vendedor atrás"""
    m.caixa('lataria',(0,.72,0),(1.5,.62,.75),c); m.caixa('metal',(0,1.05,0),(1.62,.05,.86),'#dfe3e5'); [pneu(m,s*.68,.1,.30,.08) for s in(-1,1)]; m.tubo('metal',[(-.8,.98,0),(-1.15,1.02,0)],.03,'#c9ccd1',6)
    with m.com(I3,(0,.66,.39)): texto(m,'plastico',nome,min(.26,1.35/(.98*len(nome))),.02,'#ffffff')
    guarda(m,.55,-.1,2.45,1.25,[c,'#ffffff'],.9)
    with m.com(rotY(math.pi),(0,0,-.85)): pessoa(m,roupa=roupa,baixo='#39404d',pele=pele,pose='andar',cabelo=cab,chapeu=chapeu,fem=fem)
def monta(prop,pessoa,loft,PELE):
    for i,(c,t) in enumerate((('#f2f3f4','hatch'),('#9aa1a8','seda'),('#c4262e','hatch'),('#1f3f73','perua'),('#23262b','seda'),('#e8c33a','hatch'))): prop(f'carro_{i}')(lambda m:carro(m,loft,c,t))
    prop('onibus_0')(lambda m:onibus(m,'#f4f5f6','#1d74c4','BOA VISTA')); prop('onibus_1')(lambda m:onibus(m,'#2f6fb4','#f2b632','CASA CAIADA')); prop('onibus_2')(lambda m:onibus(m,'#c9382e','#f4f5f6','CASA FORTE'))
    prop('moto_0')(lambda m:moto(m,'#c4262e')); prop('moto_1')(lambda m:moto(m,'#1f5fb0'))
    @prop('coco')
    def _(m):
        ambulante(m,pessoa,'COCO GELADO','#1fa34a','#ffffff',PELE[0],'palha','curto',False)
        for i in range(9): m.esfera('plastico',(-.55+(i%5)*.24,1.18+.18*(i>4),-.05+.18*(i%2)),(.125,.14,.125),['#5a9a38','#6aa83f'][i%2],8,6)
    @prop('milho')
    def _(m):
        ambulante(m,pessoa,'MILHO E PAMONHA','#f2a01e','#e4262c',PELE[1],None,'coque',True); m.torno('metal',[(.28,0),(.30,.34),(.27,.36),(0,.36)],(-.3,1.07,0),'#c9ccd1',14)
        for i in range(6): m.esfera('plastico',(.12+i*.10,1.13,.1),(.04,.05,.16),'#f6cf3a',7,5)
    @prop('queijo')
    def _(m):
        ambulante(m,pessoa,'QUEIJO COALHO','#1d74c4','#ffd21a',PELE[2],'bone','curto',False)
        for i in range(6): m.caixa('plastico',(-.5+i*.17,1.17,.05),(.09,.06,.30),'#fbeec2'); m.tubo('madeira',[(-.5+i*.17,1.17,.18),(-.5+i*.17,1.20,.44)],.010,'#d9b483',4)
    @prop('sorvete')
    def _(m):
        ambulante(m,pessoa,'PICOLÉ','#e85a9b','#17b6c4',PELE[3],'bone','longo',True); m.torno('lataria',[(.30,0),(.30,.20),(.24,.26),(0,.28)],(-.3,1.07,0),'#ffffff',14)
    @prop('banca')
    def _(m):      # banca de revistas
        m.caixa('lataria',(0,1.25,0),(3.2,2.5,1.9),'#2c7a52'); m.caixa('esq_escura',(0,1.35,.93),(2.8,2.0,.06),'#2b2d31'); m.caixa('lataria',(0,2.62,.45),(3.6,.14,3.0),'#f2f3f4'); m.caixa('plastico',(0,2.9,.98),(2.9,.44,.10),'#f2b632')
        with m.com(I3,(0,2.76,1.04)): texto(m,'plastico','REVISTAS',.27,.03,'#23303b')
        C=['#e4574a','#2f7fb8','#f3bf3f','#58ab7b','#f4efe2','#8e2fc4','#17b6c4']
        for r in range(3):
            for i in range(11): m.caixa('plastico',(-1.25+i*.25,.72+r*.55,1.0-.04*r),(.20,.42,.03),C[(i*3+r*2)%7])
        m.caixa('madeira',(0,.38,1.15),(2.7,.10,.45),'#8a5e34')
    @prop('orelhao')
    def _(m):      # telefone público em forma de concha
        m.tubo('metal',[(0,0,0),(0,1.35,0)],.05,'#8a9299',8); m.esfera('lataria',(0,1.75,0),(.46,.58,.46),'#1d74c4',18,12); m.esfera('esq_escura',(0,1.68,.20),(.36,.48,.34),'#0f2f55',14,10); m.caixa('plastico',(0,1.62,.42),(.22,.34,.20),'#e9ebec'); m.tubo('plastico',[(-.12,1.52,.52),(-.12,1.74,.52)],.035,'#1b1b1d',7)
    @prop('banco')
    def _(m):
        for x in(-.75,.75): m.caixa('concreto',(x,.22,0),(.14,.44,.46),'#d8d5cc')
        for z in(-.16,0,.16): m.caixa('madeira',(0,.47,z),(1.9,.05,.13),'#9a6a3c')
        for y in(.68,.86): m.caixa('madeira',(0,y,-.27),(1.9,.12,.04),'#9a6a3c')
        for x in(-.75,.75): m.tubo('ferro',[(x,.44,-.2),(x,.95,-.30)],.03,'#2b2d31',6)
    @prop('lixeira')
    def _(m): m.tubo('metal',[(0,0,0),(0,1.1,0)],.035,'#8a9299',7); m.torno('plastico',[(.15,0),(.21,.55),(.23,.57),(.19,.57)],(.22,.45,0),'#f26a1b',12); m.torno('plastico',[(.15,0),(.21,.55),(.23,.57),(.19,.57)],(-.22,.45,0),'#1f7a45',12)
    @prop('vaso')
    def _(m):
        m.torno('concreto',[(.34,0),(.46,.55),(.50,.58),(.50,.66),(.40,.66)],(0,0,0),'#d8d5cc',14)
        for i in range(9): a=i*.7; m.esfera('mata',(math.cos(a)*.22,.85+.12*(i%3),math.sin(a)*.22),(.24,.22,.24),'#ffffff',8,6); m.esfera('tecido_pop',(math.cos(a+.3)*.36,.98+.12*(i%3),math.sin(a+.3)*.36),.055,['#ff5fa2','#ffd21a','#ffffff'][i%3],6,4)
    @prop('caramelo')
    def _(m):      # o vira-lata caramelo, sentado
        c,d='#c98a45','#b57638'; m.esfera('pelo',(0,.34,.08),(.15,.24,.20),c,12,9); m.esfera('pelo',(0,.50,-.06),(.12,.17,.13),c,11,8); m.esfera('pelo',(0,.74,-.12),(.115,.11,.13),c,12,8); m.esfera('pelo',(0,.71,-.25),(.06,.055,.10),d,9,7); m.esfera('plastico',(0,.735,-.34),(.026,.022,.02),'#17100e',7,5); m.esfera('tecido_pop',(0,.66,-.29),(.03,.012,.05),'#e4748a',7,4)
        for s in(-1,1): m.esfera('pelo',(s*.105,.76,-.07),(.035,.10,.06),d,8,6); m.esfera('plastico',(s*.045,.775,-.225),(.018,.02,.014),'#17100e',7,5); m.tubo('pelo',[(s*.07,.42,-.12),(s*.075,.04,-.17)],[.045,.035],c,7); m.esfera('pelo',(s*.14,.13,.06),(.07,.10,.16),c,9,6); m.esfera('pelo',(s*.08,.03,-.20),(.04,.03,.06),d,7,5)
        m.tubo('pelo',[(0,.14,.24),(.12,.08,.40),(.26,.14,.46)],[.045,.035,.02],c,7); m.torno('tecido_pop',[(.118,0),(.122,.035)],(0,.60,-.08),'#e4262c',12)
    @prop('pipa')
    def _(m):
        P=[(0,.75,0),(.55,.15,0),(0,-.75,0),(-.55,.15,0)]; C=['#e4262c','#ffd21a','#1fa34a','#1f64d6']
        for i in range(4): m.tris('tecido',np.array([[(0,.15,0),P[i],P[(i+1)%4]]]),C[i])
        for i in range(9): y=-.9-.32*i; x=math.sin(i*.9)*.16; m.tris('tecido',np.array([[(x-.15,y+.09,0),(x+.15,y-.09,0),(x,y,.0)],[(x-.15,y-.09,0),(x+.15,y+.09,0),(x,y,0)]]),C[i%4])
        m.tubo('tecido',[(math.sin(i*.9)*.16 if i>=0 else 0,-.9-.32*i,0) for i in range(-1,9)],.010,'#ffffff',3,False)
    @prop('ave')
    def _(m):      # asas no plano xz: o shader bate conforme |x|
        m.esfera('plastico',(0,0,0),(.07,.06,.24),'#ffffff',8,6); m.esfera('plastico',(0,.03,-.25),(.045,.045,.07),'#ffffff',7,5); m.esfera('plastico',(0,.02,-.34),(.012,.012,.05),'#f2a01e',5,4)
        for s in(-1,1): m.tris('plastico',np.array([[(s*.04,.02,-.12),(s*.42,.02,-.16),(s*.04,.02,.12)],[(s*.42,.02,-.16),(s*.40,.02,.06),(s*.04,.02,.12)],[(s*.42,.02,-.16),(s*.88,.02,.10),(s*.40,.02,.06)]]),'#eef1f3')
        m.tris('plastico',np.array([[(0,.01,.18),(.10,.01,.38),(-.10,.01,.38)]]),'#dfe3e5')
    @prop('portico')
    def _(m):      # largada da Volta do Mangue
        w=6.4; CB=['#e4262c','#ffc713','#1f64d6','#1fa34a','#f26a1b']
        for s in(-1,1): [m.torno('tecido_pop',[(.36,0),(.44,.1),(.44,1.05),(.36,1.15)],(s*w,q*1.15,0),CB[q%5],16) for q in range(6)]
        m.caixa('plastico',(0,7.5,0),(2*w+1.4,1.6,.8),'#1d3f9e'); [m.caixa('plastico',(0,y,0),(2*w+1.6,.18,1.),'#ffc713') for y in(6.65,8.35)]
        for rt in(0,math.pi):
            with m.com(rotY(rt),(0,0,0)):
                with m.com(I3,(0,7.04,.42)): texto(m,'emissivo_letra','VOLTA DO MANGUE',.9,.1,'#ffffff')
        for i in range(24): [m.caixa('tinta',(-5.6+(i+.5)*11.2/24,.075,z*.45-.22),(11.2/24,.01,.45),'#ffffff' if (i+z)%2 else '#111111',faces='Y') for z in(0,1)]
    @prop('barreira_movel')
    def _(m):
        for x,c in((-.52,'#d23a2e'),(.52,'#f4f1ea')): m.perfil('plastico',Polygon([(-.30,0),(.30,0),(.24,.18),(.10,.42),(.08,.86),(-.08,.86),(-.10,.42),(-.24,.18)]),(x-.5,0,0),(0,0,1),(0,1,0),(1,0,0),1.0,c)
    @prop('seta')
    def _(m):      # placa de curva
        m.caixa('plastico',(0,.55,0),(2.2,.95,.08),'#ffc713'); 
        for x in(-.65,0,.65): m.perfil('plastico',Polygon([(.28,.38),(.02,.38),(-.22,0),(.02,-.38),(.28,-.38),(.04,0)]),(x,.55,.04),(1,0,0),(0,1,0),(0,0,1),.03,'#15171b')
        for x in(-.8,.8): m.tubo('metal',[(x,-.3,-.05),(x,.9,-.05)],.04,'#8a9299',6)
    A=dict(pose='andar')
    for i,d in enumerate([dict(roupa='#e4262c',baixo='#2b3a55',pele=PELE[0],cabelo='curto'),dict(roupa='#ffffff',baixo='s#6b7280',pele=PELE[1],chapeu='bone'),dict(roupa='#17b6c4',baixo='#39404d',pele=PELE[2],cabelo='black',fem=True,k=.95),dict(roupa='#f2a01e',baixo='s#2f5aa8',pele=PELE[3],cabelo='longo',fem=True,k=.94),dict(roupa='#8a9a5b',baixo='#8a7455',pele=PELE[0],cabelo='grisalho',chapeu='palha')]): prop(f'passante_{i}')(lambda m:pessoa(m,**d,**A))
