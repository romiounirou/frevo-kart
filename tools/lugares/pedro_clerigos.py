"""Concatedral de São Pedro dos Clérigos, no Pátio de São Pedro, levantada do contorno do mapa e de fotos de rua tiradas de 60 a 165 m, por cima dos telhados.
Das fotos: da cornija grande (17,1 m) para cima tudo (torres com cornija a 23,4 m, cúpulas a 30 m e cata-ventos a 32,6 m; frontão solto entre elas), a janela do último andar de cada tramo, a parede branca e o telhado da nave, as cores.
Estimados: os dois andares de baixo da frente e a portada (conhecida por texto: colunas geminadas, porta e janela ligadas por volutas, brasão com as chaves), o adro (o mapa só dá o contorno), os lados abaixo de 10 m e os fundos."""
import math, numpy as np
from shapely.geometry import Polygon, Point, box
from malha import *
from casario import X, Y, Z, MO, folha, barras, balaustres, telhas_borda
from marcos_olinda import vao, ret, pano, lado
from igrejas_olinda import PD, RB, PA, MD, C1, C2, esc, uni, arc, arco, bf, rel, costas, bl, cantaria, varre, cornija, voluta, facetado, pinhao, cruzeta, agua, curva, simet
NOME='Concatedral de São Pedro dos Clérigos'; TEXTO='Igreja barroca de torres altas e portada de pedra, no pátio que leva o seu nome.'
LUGAR=(-8.067251,-34.879114); OLHA=37.3
BR='#f2efe4'; PE='#a28268'; PC='#b6977d'; PS='#7b6655'; CZ='#5d5750'; MA='#4b3123'; TL='#e6ab88'; PI=math.pi
XT,LT,DT=6.3,5.3,5.0      # eixo, frente e fundo de cada torre
H1,H2=17.1,23.4; AD=.66      # cornija grande, cornija das torres e chão do adro
# ------------------------------------------------------------------ peças que servem às outras igrejas do centro
def rinca(x0,x1,y0,y1,r=.3):
    """pano de parede com os cantos comidos em curva"""
    return box(x0,y0,x1,y1).difference(uni(*[Point(x,y).buffer(r,4) for x in(x0,x1) for y in(y0,y1)]))
def guarnicao(m,v,z,col=PE,e=.24,sobre=.3,mat=PD,avental=True,claro=None):
    """guarnição de vão: moldura com orelhas, sobreverga curva e, na janela, peitoril com avental"""
    c=v['c']; x0,y0,x1,y1=c.bounds; x=(x0+x1)/2; cl=claro or cor(col,1.10); g=uni(c.buffer(e,join_style='mitre',mitre_limit=1.6),box(x0-e-.13,y1-.52,x1+e+.13,y1-.08)); corta=box(-99,-99,99,y0-(0 if v.get('porta') else e*.6))
    rel(m,mat,g.difference(uni(c,corta)),z-.01,z+.09,col); rel(m,mat,c.buffer(.07,join_style='mitre').difference(uni(c,corta)),z,z+.14,cl)
    if sobre: varre(m,mat,arco(x,x1-x0+2*e+.5,y1+e+.02,sobre*.7),[(0,-.10),(.10,-.10),(.12,0),(.26,.10),(.26,.17),(0,.22)],col,z)
    if not v.get('porta'):
        bl(m,mat,x0-e-.16,x1+e+.16,y0-.20,y0-.02,z-.02,z+.24,cl,'xXYyZ')
        if avental: rel(m,mat,Polygon([(x0-.12,y0-.18),(x0-.02,y0-.48),(x-.24,y0-.56),(x,y0-.72),(x+.24,y0-.56),(x1+.02,y0-.48),(x1+.12,y0-.18)][::-1]),z-.01,z+.10,col)
def rolo(m,x,y,r,z,p,col,k=1.25):
    """rolo de voluta pequeno, barato: disco, rebaixo e botão"""
    rel(m,PD,Polygon(arc(x,y,r,0,324,10) if r>.3 else arc(x,y,r,0,315,8)),z,z+p,col); r>.3 and rel(m,PD,Polygon(arc(x,y,r*.74,0,315,8)).difference(Polygon(arc(x,y,r*.46,0,315,8))),z+p-.005,z+p+r*.12,cor(col,k)); rel(m,PD,Polygon(arc(x,y,r*(.2 if r>.3 else .42),0,300,6)),z+p-.005,z+p+r*.16,cor(col,k))
def leve(m,v,z,col=PE,e=.17,mat=PD):
    """guarnição simples, para os muitos vãos dos lados: ombreiras, verga com capa e peitoril"""
    x0,y0,x1,y1=v['c'].bounds; cl=cor(col,1.08)
    for a,b in((x0-e,x0),(x1,x1+e)): bl(m,mat,a,b,y0,y1,z-.01,z+.09,col,'xXZ')
    bl(m,mat,x0-e-.05,x1+e+.05,y1,y1+e+.03,z-.01,z+.10,col,'xXyZ'); bl(m,mat,x0-e-.14,x1+e+.14,y1+e+.03,y1+e+.13,z-.01,z+.2,cl,'xXYyZ')
    if not v.get('porta'): bl(m,mat,x0-e-.1,x1+e+.1,y0-.16,y0,z-.01,z+.16,cl,'xXYyZ')
def plinto(m,x0,x1,zt,zf,y0,y1,col,p=.16,mat=PD,faces='xXYZ'): bl(m,mat,x0-p,x1+p,y0,y1-.14,zt,zf+p,col,faces); bl(m,mat,x0-p*.6,x1+p*.6,y1-.14,y1,zt,zf+p*.6,cor(col,1.06),faces)
def coluna(m,x,z,y0,y1,r,col,mat=PD,n=12,base=True,jon=True,canel=0):
    """coluna com base, fuste de leve barriga e capitel; jon põe os rolos, canel o número de filetes"""
    h=y1-y0; b=r*.55 if base else 0
    if base: bl(m,mat,x-r*1.45,x+r*1.45,y0,y0+b*.6,z-r*1.45,z+r*1.45,col,'xXYZz')
    m.torno(mat,([(r*1.35,b*.6),(r*1.4,b),(r*1.1,b*1.5),(r*1.2,b*1.9)] if base else [])+[(r,b*2.2),(r*1.02,h*.35),(r*.86,h-r*1.3),(r*.98,h-r*1.2),(r*.86,h-r*1.05),(r*.9,h-r*.8),(r*1.3,h-r*.35)],(x,y0,z),col,n,duro=40); bl(m,mat,x-r*1.5,x+r*1.5,y1-r*.38,y1,z-r*1.5,z+r*1.5,cor(col,1.06),'xXYyZz')
    if jon:
        for s in(-1,1): voluta(m,mat,x+s*r*1.15,y1-r*.72,r*.48,z+r*.95,.10,col,s,1.2,90)
    for i in range(canel): a=i*math.tau/canel; m.tubo(mat,[(x+math.cos(a)*r*1.0,y0+b*2.4,z+math.sin(a)*r*1.0),(x+math.cos(a)*r*.88,y1-r*1.4,z+math.sin(a)*r*.88)],r*.06,cor(col,1.08),3,False)
def sinos(m,x,y,z,r,viga,eixo=0):
    """sino de bronze pendurado de uma viga"""
    m.torno('bronze',[(r,0),(r*.98,r*.1),(r*.78,r*.4),(r*.62,r*.95),(r*.54,r*1.4),(r*.2,r*1.62),(0,r*1.64)],(x,y-r*1.64-.12,z),'#8a7a52',12); m.torno('bronze',[(0,.03),(r*.9,.03)],(x,y-r*1.64-.12,z),'#1c1912',12); m.caixa(MD,(x,y,z),(viga,.2,.2) if not eixo else (.2,.2,viga),'#4b3a2c')
def _beiral(m,x0,x1,z0,z1,y,lado_,col):
    """testeira e forro de um beiral, para o telhado não sumir de quem olha de baixo; lado_: e, d, t (atrás) ou f"""
    m.chapa(MD,box(x0,z0,x1,z1),y,'#5b4a3c',baixo=True); p,q=dict(d=((x1,z1),(x1,z0)),e=((x0,z0),(x0,z1)),t=((x1,z0),(x0,z0)),f=((x0,z1),(x1,z1)))[lado_]; m.quad('telha',(p[0],y-.09,p[1]),(q[0],y-.09,q[1]),(q[0],y+.03,q[1]),(p[0],y+.03,p[1]),cor(col,.62))
def quatro_aguas(m,x0,x1,z0,z1,y,sobe,col=TL,beira=.35,tac=(0.,0.),mat_oit=PA,oit=None):
    """telhado com a cumeeira no sentido do fundo (z0 atrás, z1 na frente); tac = comprimento da tacaniça (atrás, na frente), 0 deixa empena reta"""
    xc=(x0+x1)/2; w=(x1-x0)/2; g=sobe/w; b=beira; a0,a1=tac; zb,zf=z0-(b if a0 else 0),z1+(b if a1 else 0); k=lambda a:b*(a/w if a else 0)
    for s in(-1,1): agua(m,Polygon([(xc,zb+a0+(0 if not a0 else b)),(xc+s*(w+b),zb),(xc+s*(w+b),zf),(xc,zf-a1-(0 if not a1 else b))]),(xc+s*w,y,0),(-s*g,0),col)
    if b:
        e=y-g*b; _beiral(m,xc+w,xc+w+b,zb,zf,e,'d',col); _beiral(m,xc-w-b,xc-w,zb,zf,e,'e',col); a0 and _beiral(m,xc-w,xc+w,zb,zb+b,e,'t',col); a1 and _beiral(m,xc-w,xc+w,zf-b,zf,e,'f',col)
    for a,z,s in((a0,zb,1),(a1,zf,-1)):
        if a: h=sobe+g*b; agua(m,Polygon([(xc-w-b,z),(xc+w+b,z),(xc,z+s*(a+b))]),(xc,y-g*b,z),(0,s*h/(a+b)),col)
        elif oit: q=[(xc-w,y,z),(xc+w,y,z),(xc,y+sobe,z)][::1 if s<0 else -1]; m.tris(mat_oit,[q],oit,[[(u,-v) for u,v,_ in q]])
    m.tubo('telha',[(xc,y+sobe+.03,zb+a0+(b if a0 else 0)),(xc,y+sobe+.03,zf-a1-(b if a1 else 0))],.14,cor(col,.9),6)
    for a,z,s in((a0,zb,1),(a1,zf,-1)):
        if a:
            for t in(-1,1): m.tubo('telha',[(xc+t*(w+b),y-g*b+.03,z),(xc,y+sobe+.03,z+s*(a+b))],.12,cor(col,.9),5)
def meia_agua(m,x0,x1,z0,z1,y0,y1,col=TL,beira=.3):
    """telhado de uma água só, da altura y0 em x0 à altura y1 em x1 (a mais baixa tem a beira)"""
    g=(y1-y0)/(x1-x0); a,b=(x0-beira,x1) if g>0 else (x0,x1+beira); agua(m,box(a,z0,b,z1),(x0,y0,0),(g,0),col); beira and _beiral(m,*((a,x0) if g>0 else (x1,b)),z0,z1,min(y0,y1)-abs(g)*beira,'e' if g>0 else 'd',col)
# ------------------------------------------------------------------ torres
def faces(m,x,z,W,D): return [(k,(W,D)[k%2],m,(x,z),(D,W)[k%2]) for k in range(4)]
def face(f): k,w,m,(x,z),d=f; return m.com(rotY(k*PI/2),(x+math.sin(k*PI/2)*d/2,0,z+math.cos(k*PI/2)*d/2))
def _tronco(m,s):
    x,z=s*XT,-DT/2; fora=1 if s>0 else 3
    for f in faces(m,x,z,LT,DT):
        k,W=f[:2]
        if k not in(0,2,fora): continue
        with face(f):
            yb=-3. if k!=2 else 13.; J=[vao(0,1.3,10.75,12.75,'a','v',em=0)] if k!=2 else []
            if k==0: J+=[vao(0,1.5,AD,3.95,'a','m',porta=True,em=0),vao(0,1.35,5.95,8.45,'a','v',em=0)]
            if k==fora: J+=[vao(0,1.2,5.95,8.25,'a','v',em=0),vao(0,1.1,1.95,3.75,'r','v',em=0)]
            pano(m,ret(-W/2+.8,yb,W/2-.8,15.4),J,BR,z=-.14,E=.40,fo=MA,em=0,peit=False)
            for v in J: guarnicao(m,v,-.14,sobre=.42 if v.get('porta') else .3)
            if k!=2:      # filete de pedra que acompanha o pano, comido nos cantos
                for a,b in(((.95,5.05),(5.35,9.75),(10.0,14.95)) if k==0 else ((5.35,9.75),(10.0,14.95))): q=rinca(-W/2+.98,W/2-.98,a,b); rel(m,PD,box(-W/2+.8,a-.12,W/2-.8,b+.12).difference(uni(q,*[v['c'].buffer(.3) for v in J])),-.15,-.08,PE)
    for cx,cz,fa in((-s,1,'xXZ'),(s,1,'xXZ'),(s,-1,'xXz')): a=x+cx*(LT/2-.475); b=z+cz*(DT/2-.475); cantaria(m,a-.475,a+.475,-3. if cz>0 or True else 13.,15.35,b-.475,b+.475,PE,.55,int(cx*3+cz+s*10+40),.07,faces=fa)
    x0,x1,zt,zf=x-LT/2,x+LT/2,-DT,0.; plinto(m,x0,x1,zt,zf,-3.,1.55 if s else 0,PE,.13)
    bl(m,PD,x0-.05,x1+.05,15.3,15.72,zt-.05,zf+.05,PC,'xXZzy'); bl(m,PD,x0,x1,15.72,16.4,zt,zf,PE,'xXZz'); cornija(m,PD,x0,x1,zt,zf,15.66,esc(C2,.55),PC); cornija(m,PD,x0,x1,zt,zf,16.34,esc(C1,1.32),PE); m.chapa(PD,box(x0,zt,x1,zf),H1,PS)
def _sineira(m,s):
    x,z=s*XT,-DT/2; W0,D0=LT-.25,DT-.25
    for f in faces(m,x,z,W0,D0):
        k,W=f[:2]
        with face(f):
            v=vao(0,1.35,18.42,21.5,'c','n',em=0); w=ret(-W/2,H1,W/2,22.35); pano(m,w,[v],PE,z=-.12,E=.5,mat=PD,em=0); costas(m,PA,w.difference(v['c']),-.62,'#cfc9ba')
            g=uni(v['c'].buffer(.30,join_style='mitre'),box(-1.13,20.35,1.13,20.95),box(-1.07,18.2,1.07,18.75)); rel(m,PD,g.difference(uni(v['c'],box(-9,0,9,18.2))),-.13,.02,PC); rel(m,PD,v['c'].buffer(.08).difference(uni(v['c'],box(-9,0,9,18.3))),0,.07,PE)
            p=rinca(-W/2+.92,W/2-.92,17.55,22.15,.34).difference(uni(v['c'],g.buffer(.06),box(-1.3,17,1.3,18.2))); rel(m,RB,p,-.13,-.05,BR)
            rel(m,RB,box(-.675,18.0,.675,18.5),-.5,-.02,BR); bl(m,PD,-.95,.95,18.02,18.2,-.13,.20,PC,'xXYyZ'); rel(m,PD,Polygon([(-.85,18.02),(-.6,17.62),(0,17.38),(.6,17.62),(.85,18.02)]),-.13,.10,PE); rel(m,PD,Polygon([(-.2,21.72),(.2,21.72),(.26,22.3),(-.26,22.3)]),-.1,.16,PC)
    for cx in(-1,1):
        for cz in(-1,1): a=x+cx*(W0/2-.44); b=z+cz*(D0/2-.44); cantaria(m,a-.45,a+.45,H1,22.35,b-.45,b+.45,PE,.55,int(cx*3+cz+s*9+60),.07,faces='xXZz'); bl(m,PD,a-.52,a+.52,H1,H1+.5,b-.52,b+.52,PE,'xXYZz')
    x0,x1,zt,zf=x-W0/2,x+W0/2,z-D0/2,z+D0/2; bl(m,PD,x0-.04,x1+.04,22.3,22.7,zt-.04,zf+.04,PC,'xXZzy'); cornija(m,PD,x0,x1,zt,zf,22.66,esc(C1,1.28),PE); m.chapa(PD,box(x0,zt,x1,zf),H2,PS); m.chapa('madeira',box(x0+.3,zt+.3,x1-.3,zf-.3),17.3,'#7a6a58'); m.chapa(PA,box(x0+.3,zt+.3,x1-.3,zf-.3),22.3,'#b9b2a2',baixo=True)
    sinos(m,x,21.0,z+.9,.48,LT-1.1); sinos(m,x,20.9,z-1.0,.40,LT-1.1)
def _remate(m,s):
    """balaustrada, pináculos, tambor oitavado, cúpula em sino, coroa e cata-vento"""
    x,z=s*XT,-DT/2; W0,D0=LT-.15,DT-.15
    for f in faces(m,x,z,W0,D0):
        W=f[1]
        with face(f): balaustres(m,-W/2+.7,W/2-.7,H2+.14,.68,-.34,'#d9cfbd',.40); m.caixa(PD,(0,H2+.07,-.34),(W-1.2,.16,.34),PE,faces='YZz'); m.caixa(PD,(0,H2+.90,-.34),(W-1.2,.16,.36),PC,faces='YyZz')
    for cx in(-1,1):
        for cz in(-1,1): a=x+cx*(W0/2-.36); b=z+cz*(D0/2-.36); bl(m,PD,a-.34,a+.34,H2,H2+.92,b-.34,b+.34,PE,'xXZz'); bl(m,PD,a-.41,a+.41,H2+.92,H2+1.06,b-.41,b+.41,PC,'xXYyZz'); pinhao(m,a,H2+1.06,b,2.3,.30,CZ)
    c=(x,0,z); facetado(m,RB,[(1.74,H2),(1.74,H2+.5),(1.60,H2+.62),(1.60,27.15)],c,BR,8,duro=20); facetado(m,RB,[(1.60,27.1),(1.72,27.16),(1.78,27.3),(1.78,27.42),(1.64,27.46),(1.64,27.82),(1.80,27.92),(1.94,28.06),(1.94,28.2),(1.56,28.26)],c,'#e6e2d6',8,duro=15)
    for k in range(8):
        a=k*PI/4
        with m.com(rotY(a),(x,0,z)): p=rinca(-.42,.42,24.5,26.7,.14); rel(m,RB,box(-.55,24.35,.55,26.85).difference(p),1.58,1.645,'#e6e2d6')
    facetado(m,RB,[(1.50,28.24),(1.60,28.5),(1.58,28.85),(1.42,29.25),(1.12,29.6),(.74,29.86),(.40,30.0),(0,30.02)],c,'#eceae0',8,duro=40,nervo=.05,nc='#d8d4c6'); m.torno(PD,[(.42,0),(.44,.1),(.30,.2),(.36,.28)],(x,29.98,z),CZ,8)
    for k in range(8): a=k*PI/4; m.tubo('ferro',[(x+math.cos(a)*r,y,z+math.sin(a)*r) for r,y in((.34,30.25),(.50,30.55),(.48,30.85),(.28,31.08),(.06,31.16))],.045,'#2f2c29',4,False)
    m.esfera('ferro',(x,31.26,z),.15,'#2f2c29',8,6); m.tubo('ferro',[(x,31.2,z),(x,32.6,z)],.035,'#2f2c29',5)
    with m.com(rotY(.6),(x,0,z)): m.perfil('ferro',Polygon([(-.62,32.0),(-.30,31.92),(.10,31.86),(.34,32.06),(.62,31.98),(.5,32.2),(.66,32.42),(.36,32.3),(.12,32.2),(-.2,32.22),(-.3,32.44),(-.44,32.46),(-.40,32.3),(-.56,32.26),(-.42,32.16)]),(0,0,-.02),X,Y,Z,.04,'#3a3530'); m.tubo('ferro',[(-.3,31.7,0),(.3,31.7,0)],.025,'#2f2c29',4)
# ------------------------------------------------------------------ corpo do meio: portada, janelas e frontão
ZC=-.38      # o corpo do meio fica um pouco atrás das torres
def _meio(m):
    a=XT-LT/2; J=[vao(0,2.05,AD,4.75,'a','m',porta=True,em=0),vao(0,1.5,6.75,9.35,'a','v',em=0),vao(0,1.35,10.95,12.95,'a','v',em=0)]; pano(m,ret(-a,-3,a,15.4),J,BR,z=ZC,E=.45,fo=MA,em=0,peit=False); guarnicao(m,J[2],ZC,sobre=.3)
    for s in(-1,1): q=rinca(min(s*1.35,s*3.3),max(s*1.35,s*3.3),10.9,14.95,.32); rel(m,PD,box(min(s*1.2,s*3.62),10.7,max(s*1.2,s*3.62),15.1).difference(q),ZC-.01,ZC+.06,PE); [cantaria(m,min(s*(a-.02),s*(a-.5)),max(s*(a-.02),s*(a-.5)),-3,15.35,ZC-.1,ZC+.14,PE,.55,81+s,.07,faces='xXZ')]
    bl(m,PD,-a,a,15.3,15.72,ZC-.1,ZC+.07,PC,'Zy'); bl(m,PD,-a,a,15.72,16.4,ZC-.1,ZC+.02,PE,'Z'); varre(m,PD,[(-a,16.34),(a,16.34)],esc(C1,1.32),PE,ZC,False); m.chapa(PD,box(-a,-DT,a,ZC),H1,PS); _portada(m,J,ZC); _frontao(m,ZC-.12)
def _portada(m,J,z):
    """portada de pedra: pares de colunas em pedestais, entablamento, frontão partido em volutas e, em cima, a janela com as chaves e a tiara"""
    p,j=J[0]['c'],J[1]['c']; f=uni(box(-3.1,-1,3.1,6.15),simet(curva([(3.0,6.1),(2.75,6.7),(2.0,7.1),(1.72,7.8),(1.78,8.9),(1.62,9.6),(1.1,9.95),(.62,10.5),(0,10.72)],4))).difference(uni(p,j)); rel(m,PD,f,z-.02,z+.16,PE); guarnicao(m,J[0],z+.16,PC,.30,.0); guarnicao(m,J[1],z+.16,PC,.24,.0)
    for s in(-1,1):
        u=lambda x0,x1:(min(s*x0,s*x1),max(s*x0,s*x1)); x0,x1=u(1.42,3.06); bl(m,PD,x0,x1,-1,AD+.18,z,z+.95,PE,'xXYZ'); bl(m,PD,x0+.05,x1-.05,AD+.18,AD+1.18,z,z+.88,PC,'xXZ'); bl(m,PD,x0-.03,x1+.03,AD+1.18,AD+1.34,z,z+.98,PE,'xXYyZ')
        for xc in(1.83,2.65): q=rinca(xc-.28,xc+.28,AD+.3,AD+1.06,.09); rel(m,PD,q if s>0 else Polygon([(-a,b) for a,b in q.exterior.coords]),z+.87,z+.92,PE); coluna(m,s*xc,z+.55,AD+1.34,5.35,.245,PC,canel=0); m.torno(PD,[(.25,0),(.29,.05),(.29,.13),(.25,.18)],(s*xc,2.95,z+.55),PE,12); [m.tubo(PD,[(s*xc+math.cos(t*4.2+k*PI)*.235,3.15+t*.9,z+.55+math.sin(t*4.2+k*PI)*.235) for t in np.linspace(0,2.2,12)],.035,PE,4,False) for k in(0,1)]
        bl(m,PD,x0,x1,5.35,5.62,z,z+.86,PE,'xXyZ'); cornija(m,PD,x0,x1,z+.1,z+.84,5.56,esc(C1,.9),PC,'fde'); m.chapa(PD,box(x0,z,x1,z+.84),6.08,PE)
        c=arc(s*3.0,6.1,1.75,90,90+s*72,9,1.05); c=c[::-1] if s>0 else c; varre(m,PD,c if c[0][0]<c[-1][0] else c[::-1],[(0,-.16),(.34,-.16),(.34,-.04),(.48,.06),(.48,.14),(0,.2)],PE,z+.16); voluta(m,PD,s*1.32,6.55,.30,z+.16,.42,PC,s,1.5,90); voluta(m,PD,s*2.2,7.45,.36,z+.14,.16,PC,-s,1.5,90); voluta(m,PD,s*1.45,9.75,.30,z+.14,.16,PC,s,1.4,90); pinhao(m,s*2.78,7.12,z+.5,1.15,.20,PS)
        m.tubo(PD,curva([(s*1.95,8.2,0)[:2],(s*2.25,8.7),(s*2.1,9.2),(s*1.9,9.0)],4) and [(x,y,z+.2) for x,y in curva([(s*1.9,8.1),(s*2.2,8.6),(s*2.12,9.15),(s*1.86,9.3)],4)],.07,PC,5)
    bl(m,PD,-1.42,1.42,5.35,5.62,z,z+.34,PE,'yZ'); varre(m,PD,[(-1.42,5.56),(1.42,5.56)],esc(C1,.9),PC,z+.3,False)
    # brasão: escudo, chaves cruzadas e a tiara
    e=Polygon(curva([(0,9.55),(.5,9.75),(.62,10.3),(.56,10.85),(0,10.95),(-.56,10.85),(-.62,10.3),(-.5,9.75),(0,9.55)],4)); rel(m,PD,e,z+.1,z+.30,PC); rel(m,PD,e.buffer(-.08),z+.3,z+.34,PE)
    for s in(-1,1): m.tubo(PD,[(s*-.40,9.85,z+.38),(s*.36,10.62,z+.38)],.045,PC,5); m.torno(PD,[(.05,-.04),(.13,-.04),(.13,.04),(.05,.04)],(s*-.42,9.82,z+.38),PC,8); m.caixa(PD,(s*.30,10.72,z+.38),(.2,.13,.08),PC)
    m.torno(PD,[(.34,0),(.36,.08),(.30,.12),(.32,.3),(.27,.34),(.26,.5),(.20,.54),(.12,.72),(0,.8)],(0,10.92,z+.22),PC,10)
def santo(m,x,y,z,h,col,mat=PD):
    """imagem de pedra: túnica, manto, braços, cabeça e barrete"""
    k=h/1.7; m.torno(mat,[(.30*k,0),(.33*k,.05*k),(.25*k,.5*k),(.24*k,.95*k),(.29*k,1.22*k),(.20*k,1.36*k),(.08*k,1.42*k)],(x,y,z),col,9,esc=(1,.8)); m.esfera(mat,(x,y+1.53*k,z+.02*k),(.105*k,.14*k,.12*k),cor(col,1.08),8,6); m.torno(mat,[(.12*k,0),(.13*k,.06*k),(.05*k,.2*k),(0,.22*k)],(x,y+1.58*k,z),col,7)
    for s in(-1,1): m.tubo(mat,[(x+s*.25*k,y+1.22*k,z),(x+s*.36*k,y+.98*k,z+.10*k),(x+s*.20*k,y+(.9 if s>0 else 1.05)*k,z+.27*k)],[.085*k,.075*k,.05*k],col,6)
    m.grade(mat,np.array([[(x+u*.30*k,y+v*1.3*k,z+(.24-.1*abs(u)+.04*math.cos(u*9))*k*(1-.25*v)) for u in np.linspace(-1,1,9)] for v in(0,.35,.7,1)]),cor(col,.94))
def _frontao(m,z):
    """frontão estreito, solto das torres: nicho do padroeiro, panos brancos, volutas, pináculos e cruz"""
    R=curva([(3.28,17.05),(3.28,17.75),(3.0,18.35),(2.42,18.85),(2.12,19.6),(1.98,20.6),(1.96,21.6),(2.05,22.2)],3)+[(2.15,22.45),(2.15,22.95),(1.05,22.95)]+curva([(1.0,23.25),(.78,23.85),(.42,24.3),(0,24.5)],3); g=simet([(0,17.0),(3.28,17.05)]+R[1:]); n=Polygon([(-.58,19.0),(.58,19.0)]+arc(0,20.95,.58,0,180,11)); rel(m,PD,g.difference(n),z-.62,z,PE); costas(m,PD,g,z-.62,PS)
    with m.com(t=(0,0,z)): m.grade(PD,np.array([[(.58*math.cos(a),y,-.5*math.sin(a)) for a in np.linspace(0,PI,9)] for y in(19.0,20.95)]),'#8a7361',inv=True); m.grade(PD,np.array([[(.58*math.cos(a)*math.cos(b),20.95+.58*math.sin(b),-.5*math.sin(a)*math.cos(b)) for a in np.linspace(0,PI,9)] for b in np.linspace(0,PI/2,5)]),'#9a8370',inv=True)
    santo(m,0,19.12,z-.18,1.72,PC); rel(m,PD,n.buffer(.20,join_style='mitre').difference(n),z,z+.10,PC); bl(m,PD,-.95,.95,18.82,19.02,z-.5,z+.28,PC,'xXYyZ'); rel(m,PD,Polygon([(-.8,18.82),(-.5,18.45),(0,18.2),(.5,18.45),(.8,18.82)]),z,z+.12,PC); varre(m,PD,arco(0,1.9,21.72,.24),esc(C2,.8),PC,z)
    for s in(-1,1):
        q=Polygon([(x if s>0 else -x,y) for x,y in((1.02,19.1),(1.72,19.1),(1.62,20.2),(1.58,21.5),(1.62,22.1),(1.3,22.2),(1.02,21.7))]); rel(m,RB,q.buffer(.06),z-.01,z+.05,BR); q=Polygon([(x if s>0 else -x,y) for x,y in((.3,17.3),(2.5,17.3),(2.3,17.95),(1.7,18.3),(1.0,18.25),(.4,17.95))]); rel(m,RB,q.buffer(.06),z-.01,z+.05,BR)
        voluta(m,PD,s*2.72,18.02,.56,z-.02,.14,PC,s,1.7,90); voluta(m,PD,s*1.86,22.15,.26,z-.02,.14,PC,-s,1.3,-90); L=[(s*x,y) for x,y in R[4:20]]; L=L[::-1] if s>0 else L; varre(m,PD,L,[(-.3,-.02),(.10,-.02),(.10,.08),(-.3,.08)],PC,z)
        pinhao(m,s*3.02,17.9,z-.3,1.75,.24,CZ); pinhao(m,s*1.5,23.55,z-.3,1.7,.22,CZ)
    bl(m,PD,-2.15,2.15,22.35,22.5,z-.66,z+.05,PC,'xXyZz'); cornija(m,PD,-2.1,2.1,z-.62,z,22.86,esc(C1,1.0),PE); m.chapa(PD,box(-2.1,z-.62,2.1,z),23.44,PS); bl(m,PD,-2.1,2.1,22.4,22.95,z-.62,z+.0,PE,'xX'); q=Polygon(arc(0,23.4,1.02,0,180,13,1.05)); rel(m,PD,q,z-.5,z-.05,PE); costas(m,PD,q,z-.5,PS); varre(m,PD,arc(0,23.4,1.04,180,0,13,1.07),[(-.5,0),(.05,0),(.12,.08),(.12,.14),(-.5,.16)],PC,z-.05); bl(m,PD,-.26,.26,24.5,24.9,z-.55,z-.05,PE,'xXYZz'); cruzeta(m,0,24.9,z-.3,2.4,1.6,.17,CZ)
# ------------------------------------------------------------------ nave, capela-mor, corredores e fundos
def flanco(m,s,x,z0,z1,H,V,quina=True,soco=.95,cim=.9,yb=-3.,col=BR,pe=PE,fo=MA):
    """parede de um lado, de z1 (frente) até z0 (fundos): soco e quinas de pedra, vãos com guarnição e cimalha"""
    D=z1-z0
    with lado(m,s,s*x,D,z1):
        pano(m,ret(-D/2,yb,D/2,H),V,col,E=.38,fo=fo,em=0,peit=False)
        for v in V: leve(m,v,0.,pe)
        ps=sorted([-D/2]+[q for v in V if v.get('porta') for q in(v['x']-v['w']/2-.18,v['x']+v['w']/2+.18)]+[D/2])
        for a,b in zip(ps[::2],ps[1::2]): bl(m,PD,a,b,yb,soco,0,.09,pe,'xXYZ')
        if quina:
            for e in(-1,1): cantaria(m,min(e*(D/2-.7),e*D/2),max(e*(D/2-.7),e*D/2),soco,H-.1,0,.09,pe,.55,int(H*7+e+s*3+50),.07)
        if cim: bl(m,PD,-D/2,D/2,H-.5,H-.34,0,.07,pe,'yYZ'); varre(m,MO,[(-D/2,H-.34),(D/2,H-.34)],esc(C2,cim*1.3),'#e4ddcc',0.)
def _corpo(m):
    zn,zc,zs,zf=-25.,-52.,-52.,-72.4; W=9.05; D=zn*-1-DT
    for s in(-1,1):
        V=[vao(x*s*-1,1.25,a,b,'r','v',em=0) for x in(-7.,-2.4,2.3,7.) for a,b in((5.6,7.9),)]+[vao(0.,1.5,.12,3.2,'r','m',porta=True,em=0)]+[vao(x,1.0,10.7,12.3,'r','g',em=0) for x in(-6.2,0,6.2)]; flanco(m,s,W,zn,-DT,14.65,V)
        V=[vao(x,1.15,a,b,'r','v',em=0) for x in(-10.6,-6.3,-2.1,2.1,6.3,10.6) for a,b in((1.5,3.5),(5.4,7.3))]; V[4:6]=[vao(-2.1,1.35,.12,3.0,'r','m',porta=True,em=0),vao(-2.1,1.15,5.4,7.3,'r','v',em=0)]; flanco(m,s,W,zc,zn,8.9,V); flanco(m,s,5.6,zc,zn,12.3,[vao(x,1.1,10.1,11.5,'r','g',em=0) for x in(-9,-3,3,9)],False,0.,.9,8.4)
        V=[vao(x,1.2,a,b,'r','v',em=0) for x in(-7.4,-2.5,2.5,7.4) for a,b in((1.4,3.5),(5.7,7.8))]; flanco(m,s,W,zf,zs,10.2,V); meia_agua(m,*((5.6,W) if s>0 else (-W,-5.6)),zc-.1,zn+.1,*((10.1,8.95) if s>0 else (8.95,10.1)))
    quatro_aguas(m,-W,W,zn,-DT+.3,14.7,4.1,tac=(6.,0.)); quatro_aguas(m,-5.6,5.6,zc,zn+.6,12.35,2.1,oit='#e9e5d8'); m.quad(PA,(5.6,9.,zc),(-5.6,9.,zc),(-5.6,12.36,zc),(5.6,12.36,zc),'#e9e5d8'); quatro_aguas(m,-W,W,zf,zs,10.25,2.9,tac=(6.,6.))
    with m.com(rotY(PI),(0,0,zn)): pano(m,ret(-W,8.5,W,14.65),[vao(x,1.,9.6,11.4,'r','g',em=0) for x in(-7.3,7.3)],BR,E=.3,fo=MA,em=.14,fr='#d8cfbd',mat=PA); varre(m,MO,[(-W,14.31),(W,14.31)],esc(C2,1.17),'#e4ddcc',0.)
    with m.com(rotY(PI),(0,0,zf)):
        V=[vao(x,1.2,a,b,'r','v',em=0) for x in(-7.,-3.4,3.4,7.) for a,b in((1.4,3.5),(5.7,7.8))]+[vao(0,1.5,.12,3.2,'r','m',porta=True,em=0),vao(0,1.2,5.7,7.8,'r','v',em=0)]; pano(m,ret(-W,-3,W,10.2),V,BR,E=.38,fo=MA,em=0,peit=False); [leve(m,v,0.) for v in V]; [bl(m,PD,a,b,-3,.95,0,.09,PE,'xXYZ') for a,b in((-W,-.95),(.95,W))]; [cantaria(m,min(e*W,e*(W-.7)),max(e*W,e*(W-.7)),.95,10.1,0,.09,PE,.55,90+e,.07) for e in(-1,1)]; varre(m,MO,[(-W,9.86),(W,9.86)],esc(C2,1.17),'#e4ddcc',0.)
    with m.com(t=(0,0,zs)): pano(m,ret(-W,8.,W,10.2),[],BR,E=.3); varre(m,MO,[(-W,9.86),(W,9.86)],esc(C2,1.17),'#e4ddcc',0.)
# ------------------------------------------------------------------ adro
def _adro(m):
    """adro erguido quatro degraus, com mureta, pilares de pedra e gradil de ferro"""
    x0,x1,zf=-8.5,9.1,12.3; m.extrude(PD,box(x0,ZC-.2,x1,zf),-2.,AD,'#b9a891',tampa=False); m.chapa(PD,box(x0,ZC-.2,x1,zf),AD,'#cbbba6')
    for i in range(3): h=AD*(3-i)/4; bl(m,PD,-3.2-.0*i,3.2+.0*i,-1,h,zf+.38*i,zf+.38*(i+1),cor('#c3b199',1-.03*i),'xXYZ')
    def trecho(ax,az,bx,bz):
        L=math.hypot(bx-ax,bz-az); a=math.atan2(-(bz-az),bx-ax)
        with m.com(rotY(a),((ax+bx)/2,0,(az+bz)/2)): bl(m,PD,-L/2,L/2,AD-.1,AD+.55,-.16,.16,PE,'Zz'); bl(m,PD,-L/2,L/2,AD+.55,AD+.66,-.21,.21,PC,'yYZz'); barras(m,-L/2+.1,L/2-.1,AD+.66,AD+1.95,0.,'#23282a',.17,.022,(.06,.86)); [m.torno('ferro',[(.035,0),(.03,.03),(0,.16)],(x,AD+1.95,0),'#23282a',4) for x in np.arange(-L/2+.27,L/2-.2,.34)]
    P=[(x0+.2,ZC+1.2),(x0+.2,4.5),(x0+.2,8.4),(x0+.2,zf-.2),(-5.8,zf-.2),(-3.4,zf-.2)]; Q=[(x1-.2,z) for _,z in P[:4]]+[(6.2,zf-.2),(3.4,zf-.2)]
    for R in(P,Q):
        for a,b in zip(R,R[1:]): trecho(*a,*b) if R is P else trecho(*b,*a)
        for i,(x,z) in enumerate(R): k=.29 if i in(3,5) else .23; h=2.25 if i in(3,5) else 1.95; bl(m,PD,x-k,x+k,AD-.3,AD+h-.3,z-k,z+k,PE,'xXZz'); bl(m,PD,x-k-.09,x+k+.09,AD+h-.3,AD+h-.1,z-k-.09,z+k+.09,PC,'xXYyZz'); pinhao(m,x,AD+h-.1,z,.8 if i not in(3,5) else 1.05,.17 if i not in(3,5) else .21,PS)
def ergue(m):
    for s in(-1,1): _tronco(m,s); _sineira(m,s); _remate(m,s)
    _meio(m); _corpo(m); _adro(m)
