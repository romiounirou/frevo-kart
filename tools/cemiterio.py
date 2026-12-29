"""Peças do Cemitério de Santo Amaro: túmulos, mausoléus, anjos e velas. Desenhos genéricos, sem nome, data nem retrato: nenhum túmulo real é reproduzido."""
import math, numpy as np
from shapely.geometry import Polygon
from malha import *
B='#efebe0'; B2='#ddd6c6'; M='#f7f5ef'; CZ='#b9b4a8'
def cruz(m,x,y,z,h=.6,c=B): m.caixa('moldura',(x,y+h/2,z),(h*.16,h,h*.14),c); m.caixa('moldura',(x,y+h*.68,z),(h*.62,h*.16,h*.14),c)
def ogiva(w,h): return Polygon([(-w,0),(w,0),(w,h)]+[(w*(1-t)*(1-.25*t),h+w*1.7*math.sin(t*math.pi/2)) for t in np.linspace(.12,1,6)]+[(-w*(1-t)*(1-.25*t),h+w*1.7*math.sin(t*math.pi/2)) for t in np.linspace(1,.12,6)][1:]+[(-w,h)]).buffer(0)
def vela(m,x,y,z): m.tubo('plastico',[(x,y,z),(x,y+.13,z)],.03,'#fff6dc',6); m.esfera('emissivo_letra',(x,y+.17,z),(.022,.045,.022),'#ffb84a',6,5)
def flores(m,x,y,z,r=.13,cs=('#ff5fa2','#ffd21a','#ffffff')):
    m.torno('ceramica',[(.05,0),(.09,.12),(.07,.2)],(x,y,z),'#7d8f98',8)
    for i in range(6): a=i*1.05; m.esfera('tecido_pop',(x+math.cos(a)*r*.6,y+.27+.03*(i%2),z+math.sin(a)*r*.6),.05,cs[i%len(cs)],6,4)
def monta(prop):
    """frente para +z"""
    P=lambda m,mat,pol,o,prof,c: m.perfil(mat,pol,o,(1,0,0),(0,1,0),(0,0,1),prof,c)
    @prop('tumulo_0')
    def _(m):      # carneira caiada com cruz na cabeceira
        m.caixa('concreto',(0,.10,0),(1.25,.2,2.3),CZ,faces='xXYzZ'); m.caixa('moldura',(0,.45,0),(1.0,.5,2.0),B,faces='xXYzZ'); m.caixa('moldura',(0,.74,0),(1.12,.09,2.1),M,faces='xXYyzZ'); cruz(m,0,.78,-.85,.85,M); flores(m,.28,.78,.6); vela(m,-.3,.78,.7)
    @prop('tumulo_1')
    def _(m):      # mármore com lápide em arco
        m.caixa('concreto',(0,.08,0),(1.3,.16,2.35),CZ,faces='xXYzZ'); m.caixa('pedra',(0,.30,.1),(1.05,.3,1.95),'#d3d0ca',faces='xXYzZ'); P(m,'moldura',Polygon([(-.5,0),(.5,0),(.5,.85)]+[(.5*math.cos(a),.85+.35*math.sin(a)) for a in np.linspace(.2,math.pi-.2,8)]+[(-.5,.85)]),(0,.16,-1.05),.16,M); P(m,'metal_velho',Polygon([(-.3,.4),(.3,.4),(.3,.8),(-.3,.8)]),(0,.16,-.89),.02,'#8f8a78'); flores(m,0,.45,.5,.15,('#ffffff','#ff8a3c'))
    @prop('tumulo_2')
    def _(m):      # túmulo azulejado, comum no Recife
        m.caixa('azulejo',(0,.42,0),(1.05,.84,2.1),'#ffffff',faces='xXzZ'); m.caixa('moldura',(0,.88,0),(1.2,.1,2.25),M,faces='xXYyzZ'); m.caixa('azulejo',(0,1.25,-.95),(1.05,.7,.2),'#ffffff',faces='xXYzZ'); m.caixa('moldura',(0,1.63,-.95),(1.15,.08,.3),M,faces='xXYyzZ'); cruz(m,0,1.66,-.95,.6,M); vela(m,.3,.93,.6); vela(m,-.25,.93,.72)
    @prop('anjo')
    def _(m):      # figura alada sobre pedestal, sem retrato
        m.caixa('pedra',(0,.2,0),(1.5,.4,1.5),'#cfcabd',faces='xXYzZ'); m.caixa('moldura',(0,.95,0),(.9,1.1,.9),M,faces='xXYzZ'); m.caixa('moldura',(0,1.56,0),(1.08,.14,1.08),B,faces='xXYyzZ')
        m.torno('moldura',[(.34,0),(.30,.2),(.21,.75),(.23,1.05),(.19,1.25),(.08,1.36)],(0,1.62,0),M,14,duro=60); m.esfera('moldura',(0,3.1,.02),(.115,.14,.12),M,11,8); m.esfera('moldura',(0,3.15,-.03),(.13,.13,.12),B,10,7)
        for s in(-1,1):
            m.tubo('moldura',[(s*.20,2.82,0),(s*.26,2.55,.12),(s*.05,2.62,.26)],[.065,.055,.04],M,8)
            P(m,'moldura',Polygon([(s*.05,2.35),(s*.22,2.0),(s*.55,1.95),(s*.72,2.5),(s*.74,3.05),(s*.52,3.3),(s*.3,3.1)]).buffer(0),(0,0,-.2),.07,B)
    @prop('mausoleu_0')
    def _(m):      # capelinha de duas águas
        m.caixa('concreto',(0,.12,0),(2.5,.24,2.9),CZ,faces='xXYzZ'); m.caixa('parede_nova',(0,1.55,0),(2.1,2.7,2.5),B,faces='xXzZ'); P(m,'parede_nova',Polygon([(-1.05,0),(1.05,0),(0,.95)]),(0,2.9,-1.25),2.5,B)
        for s in(-1,1): m.quad('moldura',*([(0,3.98,-1.45),(0,3.98,1.45),(s*1.28,2.83,1.45),(s*1.28,2.83,-1.45)] if s>0 else [(s*1.28,2.83,-1.45),(s*1.28,2.83,1.45),(0,3.98,1.45),(0,3.98,-1.45)]),B2); m.caixa('moldura',(s*.95,1.55,1.28),(.22,2.7,.12),M,faces='xXZ')
        P(m,'ferro',ogiva(.42,1.35),(0,.24,1.26),.04,'#2f3a35'); P(m,'moldura',ogiva(.56,1.42).difference(ogiva(.42,1.35)),(0,.24,1.25),.12,M); cruz(m,0,3.95,1.2,.8,M); vela(m,.55,.24,1.4); flores(m,-.62,.24,1.38)
    @prop('mausoleu_1')
    def _(m):      # neogótico, com pináculos
        m.caixa('concreto',(0,.15,0),(2.7,.3,2.9),CZ,faces='xXYzZ'); m.caixa('moldura',(0,1.9,0),(2.1,3.2,2.3),B2,faces='xXYzZ'); P(m,'moldura',Polygon([(-1.05,0),(1.05,0),(0,1.7)]),(0,3.5,.95),.22,B); m.torno('moldura',[(1.05,0),(.5,.9),(0,2.5)],(0,3.5,-.1),B2,4,a0=math.pi/4)
        for x in(-1.05,1.05):
            for z in(-1.1,1.1): m.caixa('moldura',(x,2.0,z),(.3,3.6,.3),B,faces='xXzZ'); m.torno('moldura',[(.22,0),(.18,.1),(0,1.0)],(x,3.8,z),B,4,a0=math.pi/4)
        P(m,'ferro',ogiva(.40,1.6),(0,.3,1.16),.04,'#23302d'); P(m,'moldura',ogiva(.55,1.68).difference(ogiva(.40,1.6)),(0,.3,1.15),.14,M); P(m,'vidro_escuro',ogiva(.2,.3),(0,3.75,1.17),.03,'#4f6f8c'); cruz(m,0,5.15,1.06,.7,M)
    @prop('mausoleu_2')
    def _(m):      # neoclássico, com colunas e frontão
        m.caixa('pedra',(0,.2,0),(2.9,.4,3.2),'#cfcabd',faces='xXYzZ'); m.caixa('moldura',(0,1.75,-.25),(2.3,2.7,2.3),M,faces='xXzZ'); m.caixa('moldura',(0,3.25,0),(2.75,.34,3.0),B,faces='xXYyzZ'); P(m,'moldura',Polygon([(-1.4,0),(1.4,0),(0,.75)]),(0,3.42,-1.5),3.0,B)
        for x in(-1.05,-.45,.45,1.05): m.torno('moldura',[(.17,0),(.17,.1),(.13,.14),(.115,2.3),(.17,2.45),(.17,2.6)],(x,.42,1.2),M,10,duro=50)
        m.caixa('bronze',(0,1.4,.92),(.75,2.0,.05),'#4a5a4c',faces='xXYZ'); vela(m,.75,.4,1.42); flores(m,-.78,.4,1.4)
