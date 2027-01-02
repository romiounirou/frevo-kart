"""Peças das pistas de bairro: zoneamento, cinema, quartel, estações, abrigos, passarela e o shopping por dentro.
Posições e contornos vêm do mapa; fachadas, cores, alturas e o interior do shopping são estimativas."""
import math, numpy as np, shapely
from shapely.geometry import Polygon, Point, LineString
from malha import *; from marcos import *
CORRIDA=('caxanga','universitaria','apipucos','teimosa','agamenon')      # as cinco pistas da copa Bom de Corrida (1.3)
CORACAO=('santo_amaro','rosa_silva','novo_cais','treze_maio')      # com a ilha, a copa Coração do Recife (1.4)
NOVAS=('jaqueira','casa_forte','derby','bairro_novo')+CORRIDA+CORACAO
LOJAS=['SAPATARIA','LANCHONETE','ÓTICA','TECIDOS','PAPELARIA','DISCOS','CHAVEIRO','CALDO DE CANA','PADARIA','FARMÁCIA','LIVRARIA','BIJUTERIAS','ARMARINHO','RELOJOARIA','TAPIOCA','BRINQUEDOS','MODAS','CELULARES','COPIADORA','CAFÉ','BOLO DE ROLO','MERCADINHO','SALÃO','BANCA','SUCOS','CALÇADOS']
CASA=['#f4ead6','#f2d9a8','#e7b9a0','#dfe6da','#f0c98f','#cfe0e4','#f7f2e6','#e8c9b8','#d9c3a0']
COL=['#e8503a','#f2b632','#3f8fc9','#52a56b','#f08a3c','#d9668f','#f7f0df','#2fa6a0','#f4d35e']
TORRE=['#f3efe6','#e7e0d2','#d9d5cc','#c9b79c','#eae6de','#b99a80','#dfe3e4']
def zona(k,lo,la,A,d,rg):
    """-> estilo, andares, altura, cor, cor do detalhe, telhado"""
    if k in CORACAO: import novas14; return novas14.zona(k,lo,la,A,d,rg)
    if k=='casa_forte':
        poco=lo<-34.9222 and la<-8.0350
        if poco and A<520: nf=1 if rg.random()<.72 else 2; return 'colonial',nf,nf*3.6+.3,rg.choice(COL+CASA),'#fbf7ec','telha'
        if A>230 and rg.random()<(.22 if poco else .5): nf=rg.randint(9,26); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>150 and rg.random()<.45: nf=rg.choice([1,2,2]); return 'ecletico',nf,nf*4.1+.6,rg.choice(CASA),'#fdf8ec','telha'
        nf=rg.choice([1,1,2,2]); return 'centro',nf,nf*3.2+.4,rg.choice(CASA),'#f6f1e4','telha' if rg.random()<.75 else 'laje'
    if k=='jaqueira':
        if A>210 and rg.random()<.62: nf=rg.randint(12,33); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>160 and rg.random()<.4: nf=2; return 'ecletico',nf,8.6,rg.choice(CASA),'#fdf8ec','telha'
        nf=rg.choice([1,2,2,3]); return 'centro',nf,nf*3.3+.4,rg.choice(CASA),'#f6f1e4','laje' if rg.random()<.5 else 'telha'
    if k=='derby':
        if lo>-34.8868:        # começo da Boa Vista: prédios altos colados na calçada
            nf=rg.randint(8,15) if A>260 else rg.randint(4,9) if A>120 else rg.choice([2,3,4]); return 'centro',nf,nf*3.3+1.2,rg.choice(CASA+TORRE),'#f7f1e2','laje'
        if lo>-34.8965:
            if A>300 and rg.random()<.4: nf=rg.randint(7,16); return 'centro',nf,nf*3.2+1,rg.choice(TORRE+CASA),'#f7f1e2','laje'
            nf=rg.choice([1,2,2,3]); return ('ecletico',nf,nf*4.0+.6,rg.choice(CASA+COL[:3]),'#fdf8ec','telha') if rg.random()<.4 else ('centro',nf,nf*3.3+.5,rg.choice(CASA),'#f6f1e4','laje')
        nf=rg.choice([1,2,2]); return 'ecletico',nf,nf*4.1+.6,rg.choice(CASA),'#fdf8ec','telha'
    if k=='caxanga':       # comércio baixo e largo na avenida, casas e prédios médios atrás
        if A>900: nf=rg.choice([1,2,2]); return 'centro',nf,nf*4.2+1.2,rg.choice(TORRE+CASA[:3]),'#ffffff','laje'
        if A>230 and rg.random()<.3: nf=rg.randint(8,22); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>240: nf=rg.choice([2,3,4,4]); return 'centro',nf,nf*3.1+.6,rg.choice(CASA+TORRE),'#f7f1e2','laje'
        nf=rg.choice([1,1,2,2,3]); return 'centro',nf,nf*3.1+.4,rg.choice(CASA+COL[:5]),'#f6f1e4','telha' if rg.random()<.55 else 'laje'
    if k=='universitaria':
        campus=-34.9562<lo<-34.9463 and -8.0572<la<-8.0465
        if campus:
            if A>12000 and la>-8.0485: return 'centro',11,11*3.5+1.2,'#ece7da','#ffffff','laje'      # Hospital das Clínicas
            nf=rg.choice([2,3,3,4,5]) if A>900 else rg.choice([1,2,2]); return 'centro',nf,nf*3.5+.8,rg.choice(['#e9e4d8','#dcd8cd','#f1ede3','#cfd3d0','#d9b9a0']),'#ffffff','laje'
        if A>260 and rg.random()<.25: nf=rg.randint(5,14); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        nf=rg.choice([1,1,2,2,3]); return 'centro',nf,nf*3.1+.4,rg.choice(CASA+COL[:5]),'#f6f1e4','telha' if rg.random()<.6 else 'laje'
    if k=='apipucos':
        if A>300 and la<-8.0195 and rg.random()<.22: nf=rg.randint(8,20); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>600: nf=2; return 'centro',nf,8.4,rg.choice(CASA),'#ffffff','laje'
        nf=rg.choice([1,1,1,2,2,3]) if A<200 else 2; return 'colonial' if rg.random()<.45 else 'centro',nf,nf*3.2+.35,rg.choice(COL+CASA),'#fbf7ec','telha' if rg.random()<.72 else 'laje'
    if k=='teimosa':
        pina=la<-8.0871 and lo<-34.8800
        if pina and A>330 and rg.random()<.75: nf=rg.randint(18,38); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>500: nf=rg.choice([2,3,4]); return 'centro',nf,nf*3.3+.6,rg.choice(CASA),'#ffffff','laje'
        nf=rg.choice([1,2,2,2,3,3]); return 'colonial' if rg.random()<.3 and nf<3 else 'centro',nf,nf*2.95+.35,rg.choice(COL+COL+CASA),'#fbf7ec','telha' if rg.random()<.35 else 'laje'
    if k=='agamenon':
        if A>240 and rg.random()<(.62 if lo<-34.8905 else .4): nf=rg.randint(10,28); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
        if A>240: nf=rg.randint(3,9); return 'centro',nf,nf*3.25+1,rg.choice(CASA+TORRE),'#f7f1e2','laje'
        nf=rg.choice([1,2,2,3]); return ('ecletico',nf,nf*4.0+.6,rg.choice(CASA+COL[:3]),'#fdf8ec','telha') if rg.random()<.3 else ('centro',nf,nf*3.2+.5,rg.choice(CASA+COL[:4]),'#f6f1e4','laje')
    # Bairro Novo e Casa Caiada
    if A>240 and rg.random()<(.42 if lo>-34.8405 else .16): nf=rg.randint(6,17); return 'torre',nf,nf*2.95+3.6,rg.choice(TORRE),'#ffffff','laje'
    nf=rg.choice([1,1,2,2,3]); return 'centro',nf,nf*3.1+.4,rg.choice(CASA+COL[:4]),'#f6f1e4','telha' if rg.random()<.5 else 'laje'
def virada(m,mat,q,alvo,col,uv=None):
    """quadrilátero com a frente virada para o ponto alvo"""
    n=np.cross(np.subtract(q[1],q[0]),np.subtract(q[3],q[0])); c=np.mean(q,0)
    if n@(np.asarray(alvo,float)-c)<0: q=[q[1],q[0],q[3],q[2]]; uv=[uv[1],uv[0],uv[3],uv[2]] if uv else None
    m.quad(mat,*q,col,uv)
def _placa(m,txt,x,y,z,larg,h,fundo,letra='#ffffff'):
    """letreiro no referencial da aresta"""
    m.caixa('plastico',(x,y,z),(larg,h,.18),fundo,faces='xXYyZ'); a=min(h*.58,larg*.86/(1.04*len(txt)))
    with m.com(np.eye(3),(x,y-a*.5,z+.1)): texto(m,'emissivo_letra',txt,a,.05,letra)
def _frentes(p,f,minimo=6):
    """arestas que olham para a pista, da mais próxima para a mais distante"""
    L=[]
    for a,b in arestas(p.simplify(.8)):
        l=math.hypot(*(b-a)); e=(b-a)/l; ez=np.cross([e[0],0,e[1]],[0,1,0]); v=f((a+b)/2); d=math.hypot(*v)
        if l>minimo and (ez[0]*v[0]+ez[2]*v[1])/max(d,1e-6)>.35: L.append((d,a,b,l))
    return sorted(L,key=lambda q:q[0])
def cinema(m,p,f,y,rg):
    """Cinema São Luiz: térreo do edifício, com marquise, bilheteria e letreiro"""
    nf=13; H=nf*3.35+1.4; cp,cd='#e9dcc2','#fbf5e6'
    for a,b in arestas(p.simplify(.6)):
        with na_aresta(m,a,b,y): fachada(m,math.hypot(*(b-a)),H,nf,'centro',cp,cd,'#7a2f25',rg,-1.2)
    m.extrude('concreto',p,y+H,y+H+1.1,cd,mt='laje')
    for j,(d,a,b,l) in enumerate(_frentes(p,f,9)[:2]):
        w=min(l*.8,17); x=l/2
        with na_aresta(m,a,b,y):
            F=1.35; m.caixa('parede_nova',(x,2.9,F/2-.1),(w+.8,6.6,F+.1),'#5a1f1a',faces='xXYZ'); m.caixa('vidro_escuro',(x,1.75,F+.02),(w*.46,3.1,.08),'#5b4a35',faces='xXYZ')
            for q in range(5): m.caixa('metal',(x+(q-2)*w*.092,1.75,F+.08),(.09,3.1,.06),'#d8b45a',faces='xXZ')
            for s in(-1,1):
                for q in range(2):      # cartazes iluminados
                    c=['#e4574a','#2f7fb8','#f3bf3f','#58ab7b'][(q+(s>0)*2+j)%4]; xx=x+s*(w*.30+q*w*.115); m.caixa('metal',(xx,2.0,F+.04),(w*.10,2.5,.08),'#d8b45a',faces='xXYyZ'); m.caixa('emissivo_suave',(xx,2.0,F+.10),(w*.085,2.25,.03),c,faces='Z'); m.esfera('emissivo_suave',(xx,2.4,F+.11),(.28,.28,.03),'#fff4d8',10,6)
            m.caixa('concreto',(x,4.75,F+1.5),(w+1.4,.42,3.2),'#f3ead6'); m.caixa('emissivo_suave',(x,4.75,F+3.12),(w+1.3,.12,.03),'#ffd98a',faces='Z')
            for q in range(int(w/1.2)): m.esfera('lampada',(x-w/2+.6+q*1.2,4.5,F+2.4),.10,'#fff1c4',8,5)
            _placa(m,'CINEMA SÃO LUIZ',x,5.85,F+2.6,w*.92,1.6,'#8c1f1f','#ffe9b0')
def quartel(m,p,f,y,rg):
    """Quartel do Derby: dois pavimentos corridos, corpo central mais alto e portão em arco"""
    H=10.6; cp,cd='#efd9a0','#fffaf0'
    for a,b in arestas(p.simplify(.8)):
        with na_aresta(m,a,b,y): fachada(m,math.hypot(*(b-a)),H,2,'ecletico',cp,cd,'#2e4a63',rg,-1.)
    telhado(m,p,y+H,'#d9a58a',.3,.4)
    fr=_frentes(p,f,20)
    if not fr: return
    d,a,b,l=fr[0]; x=l/2
    with na_aresta(m,a,b,y):
        m.caixa('parede_nova',(x,7.6,.6),(13,15.2,2.6),cp); m.caixa('pedra',(x,15.3,.6),(13.8,.5,3.4),cd); m.caixa('pedra',(x,5.5,.6),(13.4,.35,3.1),cd)
        for s in(-1,1): m.caixa('pedra',(x+s*6.1,7.6,1.95),(1.0,15.2,.3),cd); m.caixa('pedra',(x+s*3.0,7.6,1.95),(.6,15.2,.2),cd)
        q=Polygon([(-2.1,0),(2.1,0),(2.1,2.9)]+[(2.1*math.cos(t),2.9+2.1*math.sin(t)) for t in np.linspace(0,math.pi,14)][1:]); m.perfil('esq_escura',q,(x,0,1.9),(1,0,0),(0,1,0),(0,0,1),.12,'#2e3b46')
        for xx in(-4.5,0,4.5): m.caixa('pedra',(x+xx,9.4,1.93),(1.9,3.2,.12),cd); m.caixa('vidro_escuro',(x+xx,9.4,2.0),(1.4,2.7,.06),'#7f95a1',faces='Z')
        q=Polygon([(-6.9,0),(6.9,0),(0,2.6)]); m.perfil('parede_nova',q,(x,15.5,-.6),(1,0,0),(0,1,0),(0,0,1),2.6,cd); m.tubo('metal',[(x,17.5,.6),(x,24,.6)],.09,'#e8ecef',8)
        m.caixa('tecido',(x+1.4,22.9,.6),(2.7,.9,.03),'#1d4fb8'); m.caixa('tecido',(x+1.4,22.0,.6),(2.7,.9,.03),'#ffffff')
        with m.com(np.eye(3),(x,12.7,2.0)): texto(m,'plastico','QUARTEL DO DERBY',.66,.14,'#2e3b46')
def capela(m,p,frente,y,H=6.4): igreja(m,p.minimum_rotated_rectangle,frente,y,H=H,torres=1,cp='#fbf8f0',cporta='#2b5f86')
def neogotica(m,p,frente,y):
    """Matriz de Casa Forte: nave clara, torre na frente, janelas ogivais e agulha"""
    r=p.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; mid=[(c[i]+c[(i+1)%4])/2 for i in range(4)]; L=[math.hypot(*(c[(i+1)%4]-c[i])) for i in range(4)]; k0=0 if L[0]<L[1] else 1
    f=min((k0,k0+2),key=lambda i:math.hypot(*(mid[i]-frente))); ct=np.asarray(r.centroid.coords[0]); ez=mid[f]-ct; ez/=math.hypot(*ez); W=min(L[f],17); prof=L[(f+1)%4]; ex=np.array([ez[1],-ez[0]]); cp,cd='#f6f0e2','#cdbb98'
    og=lambda w,h:Polygon([(-w,0),(w,0),(w,h)]+[(w*(1-t)*(1-.25*t),h+w*1.7*math.sin(t*math.pi/2)) for t in np.linspace(.12,1,8)]+[(-w*(1-t)*(1-.25*t),h+w*1.7*math.sin(t*math.pi/2)) for t in np.linspace(1,.12,8)][1:]+[(-w,h)]).buffer(0)
    with m.com(np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]],(mid[f][0],y,mid[f][1])):
        H=10.5; m.caixa('parede_nova',(0,H/2-.5,-prof/2),(W,H+1,prof),cp); q=Polygon([(-W/2-.4,0),(W/2+.4,0),(0,W*.55)]); m.perfil('telha',q,(0,H,-prof-.3),(1,0,0),(0,1,0),(0,0,1),prof,'#e2b49a'); m.perfil('parede_nova',Polygon([(-W/2,0),(W/2,0),(0,W*.55)]),(0,H,-.35),(1,0,0),(0,1,0),(0,0,1),.5,cp)
        t=W*.36; m.caixa('parede_nova',(0,10.5,.5),(t,21,t),cp)
        for s in(-1,1):
            m.caixa('pedra',(s*t/2,10.5,.5+t/2),(.6,21,.6),cd)
            for a_ in(-1,1): m.torno('pedra',[(.42,0),(.42,1.0),(.0,3.0)],(s*t/2,21,.5+a_*t/2),cd,4,a0=math.pi/4)
            m.caixa('parede_nova',(s*(W/2+.35),4,-.6),(.9,9,1.1),cd)
            m.perfil('vidro_escuro',og(.62,3.4),(s*W*.33,3.0,.06),(1,0,0),(0,1,0),(0,0,1),.12,'#4f6f8c'); m.perfil('pedra',og(.85,3.6).difference(og(.62,3.4)),(s*W*.33,2.85,.1),(1,0,0),(0,1,0),(0,0,1),.22,cd)
            for z in np.arange(-4,-prof+2,-4.6): m.caixa('pedra',(s*(W/2+.2),3.6,z+2.3),(.6,8.2,.7),cd); m.caixa('vidro_escuro',(s*(W/2+.02),5,z),(.1,3.8,1.1),'#4f6f8c'); m.caixa('pedra',(s*(W/2+.03),2.95,z),(.2,.25,1.5),cd)
        zf=.5+t/2
        m.perfil('madeira',og(1.15,2.7),(0,0,zf+.06),(1,0,0),(0,1,0),(0,0,1),.14,'#6b3f26'); m.perfil('pedra',og(1.5,2.9).difference(og(1.15,2.7)),(0,0,zf+.1),(1,0,0),(0,1,0),(0,0,1),.26,cd)
        for yy,h in((8.2,3.0),(15.2,3.4)): m.perfil('esq_escura' if yy>12 else 'vidro_escuro',og(.8,h*.55),(0,yy,zf+.05),(1,0,0),(0,1,0),(0,0,1),.1,'#3a3f45' if yy>12 else '#4f6f8c'); m.perfil('pedra',og(1.05,h*.6).difference(og(.8,h*.55)),(0,yy-.15,zf+.08),(1,0,0),(0,1,0),(0,0,1),.2,cd)
        for yy in(7.4,14.2,20.8): m.caixa('pedra',(0,yy,.5),(t+.7,.35,t+.7),cd)
        m.torno('pedra',[(t*.66,0),(t*.50,1.5),(0,11)],(0,21,.5),'#d9c9a6',8,a0=math.pi/8); m.caixa('metal',(0,32.6,.5),(.1,1.8,.1),'#e8ecef'); m.caixa('metal',(0,32.9,.5),(.8,.1,.1),'#e8ecef')
def estacao(m,p,y,nome_):
    """estação de ônibus no canteiro: plataforma alta, vidro e cobertura branca"""
    r=p.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; L=[math.hypot(*(c[(i+1)%4]-c[i])) for i in range(4)]; i=0 if L[0]>L[1] else 1; e=(c[(i+1)%4]-c[i])/L[i]; ln=min(L[i],70); w=min(L[(i+1)%4],4.4); ct=np.asarray(r.centroid.coords[0]); an=math.atan2(-e[1],e[0])
    if w<1.6: return
    with m.com(rotY(an),(ct[0],y,ct[1])):
        m.caixa('concreto',(0,.45,0),(ln,.9,w),'#d8d5cc'); m.caixa('tinta',(0,.91,0),(ln,.03,w*.92),'#c9ccce',faces='Y')
        k=max(2,round(ln/4.5))
        for q in range(k+1): x=-ln/2+.4+q*(ln-.8)/k; [m.tubo('metal',[(x,.9,s*(w/2-.25)),(x,3.7,s*(w/2-.25)),(x,4.15,s*(w/2+.45))],.09,'#f2f4f5',8) for s in(-1,1)]
        for s in(-1,1): m.caixa('vidro_simples',(0,2.1,s*(w/2-.2)),(ln-1,2.0,.04),'#a9cdd2',faces='zZ'); m.caixa('metal',(0,3.15,s*(w/2-.2)),(ln-1,.07,.08),'#dfe3e5')
        m.caixa('metal',(0,4.25,0),(ln+1.4,.2,w+1.4),'#f7f8f8'); m.caixa('plastico',(0,4.25,0),(ln+1.5,.08,w+1.5),'#1d74c4')
        for s,rt in((1,0),(-1,math.pi)):
            with m.com(rotY(rt),(0,0,0)): _placa(m,nome_.upper(),0,3.62,w/2+.05,min(ln*.5,9),.55,'#1d4fb8')
def abrigo(m,c,olha,y):
    """parada de ônibus com banco, cobertura e placa"""
    d=olha-c; an=math.atan2(d[0],d[1])
    with m.com(rotY(an),(c[0],y,c[1])):
        for x in(-1.9,1.9): m.tubo('metal',[(x,0,-.5),(x,2.6,-.5),(x,2.75,.7)],.05,'#5a646c',7)
        m.caixa('plastico',(0,2.72,.15),(4.4,.1,1.7),'#1d74c4'); m.caixa('vidro_simples',(0,1.35,-.52),(3.7,1.7,.03),'#a9cdd2',faces='zZ'); m.caixa('metal',(0,.5,-.2),(2.9,.07,.42),'#c9ced3')
        for x in(-1.2,1.2): m.caixa('metal',(x,.25,-.2),(.07,.5,.3),'#5a646c')
        m.caixa('emissivo_suave',(2.05,1.4,.1),(.09,1.7,1.0),'#f3bf3f'); m.tubo('metal',[(-2.7,0,.3),(-2.7,2.9,.3)],.04,'#8a9299',6); m.caixa('plastico',(-2.7,2.65,.3),(.62,.62,.05),'#1d4fb8')
def passarela(m,a,b,y,alt=5.9):
    e=(b-a)/math.hypot(*(b-a)); ln=math.hypot(*(b-a)); M_=(a+b)/2; an=math.atan2(-e[1],e[0]); y_=y+alt
    with m.com(rotY(an),(M_[0],y_,M_[1])):
        m.caixa('concreto',(0,0,0),(ln,.45,3.4),'#e9e6de'); m.caixa('metal',(0,3.1,0),(ln,.16,3.8),'#eef1f3')
        for s in(-1,1):
            m.caixa('vidro_simples',(0,1.5,s*1.6),(ln,2.5,.05),'#a9cdd2',faces='zZ')
            for t in np.linspace(-ln/2,ln/2,int(ln/3)+1): m.tubo('metal',[(t,0,s*1.62),(t,3.1,s*1.62)],.06,'#e6e9ec',6,False)
def massa_shopping(m,massa,y,H=15.5):
    for q in partes(massa):
        if q.area<25: continue
        q=q.simplify(.4); m.no=f'shopping_fora_{int(q.centroid.x//90)}_{int(q.centroid.y//90)}'; m.extrude('reboco',q,y-.6,y+H,'#f1ece0',mt='laje')
        g=q.buffer(.1,join_style='mitre'); m.extrude('vidro_escuro',g,y+.7,y+4.6,'#7d9aa6',tampa=False); m.extrude('concreto',q.buffer(.8,join_style='mitre'),y+4.8,y+5.4,'#ffffff',mt='laje',fundo=True); m.extrude('plastico',q.buffer(.16,join_style='mitre'),y+H-2.2,y+H-1.3,'#1d74c4',tampa=False)
def shopping(m,C,NR,D,hw,calc,yt,I,rg,nome_):
    """galeria por onde a pista passa: piso claro, vitrines, mezanino e claraboia com sombrinhas"""
    n=len(C); PR=4.2; P=lambda i,l,y:(C[i%n][0]+NR[i%n][0]*l,yt[i%n]+y,C[i%n][1]+NR[i%n][1]*l); W=lambda i:hw[i%n]+calc
    alto=lambda i:P(i,0,60); eixo=lambda i:P(i,0,3.)
    for i in I[:-1]:      # piso polido em faixas
        m.no=f'shopping_{i//24}'
        for j,(a,b) in enumerate(((-1,-.72),(-.72,-.30),(-.30,.30),(.30,.72),(.72,1))):
            c=['#d9cdb6','#f4efe4','#e9dfcb','#f4efe4','#d9cdb6'][j]; c=cor(c,.93 if (i//2+j)%2 else 1.); u=i*.5; dy=lambda t:.05+.03*(1-t*t)
            virada(m,'piso_marco',[P(i,a*hw[i],dy(a)),P(i+1,a*hw[(i+1)%n],dy(a)),P(i+1,b*hw[(i+1)%n],dy(b)),P(i,b*hw[i],dy(b))],alto(i),c,[(a*3,u),(a*3,u+.5),(b*3,u+.5),(b*3,u)])
        for s in(-1,1): virada(m,'piso_marco',[P(i,s*(hw[i]+.28),.185),P(i+1,s*(hw[(i+1)%n]+.28),.185),P(i+1,s*(W(i+1)+PR),.185),P(i,s*(W(i)+PR),.185)],alto(i),'#e4d9c4',[(0,i*.5),(0,i*.5+.5),(1.5,i*.5+.5),(1.5,i*.5)])
    M=I[::4]; nomes=LOJAS[:]; rg.shuffle(nomes); q_=0
    for a_,b_ in zip(M,M[1:]+[I[-1]]):
        if b_-a_<2: continue
        c_=(a_+b_)//2; m.no=f'shopping_{a_//24}'
        for s in(-1,1):
            wa,wb=s*(W(a_)+.25),s*(W(b_)+.25); fa,fb=s*(W(a_)+PR),s*(W(b_)+PR); tema=rg.choice(COL+['#ffffff','#23303b','#e9dfcb']); A=np.array(P(a_,wa,0)); B=np.array(P(b_,wb,0)); l=np.linalg.norm(B-A)
            if l<2.5: continue
            virada(m,'parede_nova',[P(a_,fa,.18),P(b_,fb,.18),P(b_,fb,4.4),P(a_,fa,4.4)],eixo(c_),cor(tema,1.)); virada(m,'emissivo_suave',[P(a_,wa,4.38),P(b_,wb,4.38),P(b_,fb,4.38),P(a_,fa,4.38)],P(c_,0,-9),'#fff6e2')
            virada(m,'parede_nova',[P(a_,wa,.18),P(a_,fa,.18),P(a_,fa,4.4),P(a_,wa,4.4)],P(b_,wa,2),'#f3efe6'); virada(m,'parede_nova',[P(b_,wb,.18),P(b_,fb,.18),P(b_,fb,4.4),P(b_,wb,4.4)],P(a_,wb,2),'#f3efe6')
            virada(m,'parede_nova',[P(a_,fa,4.9),P(b_,fb,4.9),P(b_,fb,9.6),P(a_,fa,9.6)],eixo(c_),'#efe7d8'); virada(m,'vidro_escuro',[P(a_,fa-s*.06,5.2),P(b_,fb-s*.06,5.2),P(b_,fb-s*.06,7.9),P(a_,fa-s*.06,7.9)],eixo(c_),cor(rg.choice(COL),.7))
            # mezanino, guarda-corpo e forro
            virada(m,'concreto',[P(a_,wa,4.4),P(b_,wb,4.4),P(b_,wb,4.95),P(a_,wa,4.95)],eixo(c_),'#ffffff'); virada(m,'piso_marco',[P(a_,wa,4.95),P(b_,wb,4.95),P(b_,fb,4.95),P(a_,fa,4.95)],alto(c_),'#efe6d4'); virada(m,'vidro_simples',[P(a_,wa,4.95),P(b_,wb,4.95),P(b_,wb,6.0),P(a_,wa,6.0)],eixo(c_),'#a9cdd2'); m.tubo('metal',[P(a_,wa,6.02),P(b_,wb,6.02)],.05,'#dfe3e5',6,False)
            ta,tb=s*max(1.5,W(a_)-3.2),s*max(1.5,W(b_)-3.2); virada(m,'reboco',[P(a_,ta,9.6),P(b_,tb,9.6),P(b_,fb,9.6),P(a_,fa,9.6)],eixo(c_),'#ffffff'); virada(m,'concreto',[P(a_,ta,9.6),P(b_,tb,9.6),P(b_,tb,10.5),P(a_,ta,10.5)],P(c_,0,10),'#ffffff'); virada(m,'laje',[P(a_,ta,10.5),P(b_,tb,10.5),P(b_,fb,10.5),P(a_,fa,10.5)],alto(c_),'#ffffff')
            virada(m,'emissivo_suave',[P(a_,ta+s*.9,9.58),P(b_,tb+s*.9,9.58),P(b_,tb+s*1.3,9.58),P(a_,ta+s*1.3,9.58)],P(c_,0,-9),'#fff3d6')
            m.torno('reboco',[(.42,.0),(.34,.3),(.30,9.3),(.42,9.6)],P(a_,wa+s*.1,0),'#ffffff',12)
            # letreiro e vitrine, no referencial da frente da loja
            ex=(B-A)/l; ez=np.cross(ex,[0,1,0]); O=A
            if ez@(np.array(P(c_,0,0))-A)<0: ex=-ex; ez=np.cross(ex,[0,1,0]); O=B
            with m.com(np.c_[ex,[0,1,0],ez],tuple(O)):
                nm=nomes[q_%len(nomes)]; q_+=1; _placa(m,nm,l/2,3.72,.02,l*.88,.92,rg.choice(['#b81d23','#1d4fb8','#1f7a45','#23303b','#c9622a','#6b2f86']))
                m.caixa('metal',(l/2,3.2,0),(l,.1,.1),'#cfd4d8'); porta=rg.random()<.3
                for x0,x1 in(((.4,l*.33),(l*.67,l-.4)) if porta else ((.4,l*.6),(l*.6+1.6,l-.3)) if l>5 else ((.4,l-.4),)):
                    if x1-x0>.4: m.caixa('vidro_simples',((x0+x1)/2,1.7,0),(x1-x0,3.0,.04),'#cfe6ea',faces='Z')
                for q in range(int(l/1.7)):      # mercadorias
                    x=.9+q*1.7; h=rg.uniform(.8,2.3); m.caixa('plastico',(x,.18+h/2,-rg.uniform(1.0,3.0)),(rg.uniform(.7,1.2),h,.6),rg.choice(COL),faces='xXYZ')
        if (a_//4)%2==0: m.caixa('metal',P(a_,0,10.35),(.22,.35,2*W(a_)-5.6),'#f4f5f6',math.atan2(-D[a_%n][1],D[a_%n][0]))
        m.quad('vidro_simples',P(a_,-W(a_)+3.2,10.45),P(b_,-W(b_)+3.2,10.45),P(b_,W(b_)-3.2,10.45),P(a_,W(a_)-3.2,10.45),'#dff0f3')
        for t in(-.45,0,.45):      # sombrinhas penduradas na claraboia
            c0=np.array(P(c_,t*hw[c_%n],0)); h=8.2+rg.uniform(-.5,.4); m.tubo('metal',[(c0[0],yt[c_%n]+10.4,c0[2]),(c0[0],yt[c_%n]+h,c0[2])],.012,'#dddddd',4,False)
            with m.com(rotY(rg.random()*6),(c0[0],yt[c_%n]+h-.7,c0[2])): sombrinha(m,.72)
    for i,sg in((I[0],-1),(I[-1],1)):      # portais de entrada e saída
        ez=np.array([D[i%n][0],0,D[i%n][1]])*sg; ex=np.cross([0,1,0],ez); w=2*(W(i)+PR); m.no=f'shopping_portal_{i}'
        with m.com(np.c_[ex,[0,1,0],ez],(C[i%n][0],yt[i%n],C[i%n][1])):
            m.caixa('reboco',(0,8.6,.1),(w+1,5.6,1.0),'#f7f3e9'); m.caixa('plastico',(0,5.75,.35),(w+1.2,.28,1.2),'#1d74c4')
            for s in(-1,1): m.caixa('reboco',(s*(w/2-(PR-.4)/2+.2),3.0,.1),(PR-.2,6.2,1.0),'#f7f3e9'); m.caixa('emissivo_suave',(s*(w/2-(PR-.4)/2+.2),2.8,.62),(PR-1.6,4.2,.04),['#f2b632','#3f8fc9'][s>0],faces='Z')
            with m.com(np.eye(3),(0,7.6,.66)): texto(m,'emissivo_letra',nome_,min(1.5,w*.8/(1.04*len(nome_))),.2,['#e4262c','#1d4fb8','#1fa34a','#f26a1b'])
            for x in np.linspace(-w*.4,w*.4,5):
                with m.com(np.eye(3),(x,11.5,.1)): sombrinha(m,.9)

def viaduto(G,nomes_,c0,alt=6.3):
    """rodovia que passa por cima da pista: tabuleiro com pilares junto do cruzamento e rampas de aterro. Traçado do mapa; altura e rampa estimadas."""
    m,tr,hw,B,fl,nome,CALC=G['m'],G['tr'],G['hw'],G['BASE'],G['fita_livre'],G['nome'],G['CALC']; sm=G['sm']; feitas=[]
    L=[g for r,g in zip(G['rs'],G['gs']) if nome(r) in nomes_ and g.geom_type=='LineString' and g.distance(Point(c0))<420]
    J=shapely.ops.linemerge(L); J=[g for g in getattr(J,'geoms',[J]) if g.length>150 and g.distance(Point(c0))<60]
    for v,g in enumerate(J):
        cx=g.intersection(G['anel']); s0=g.project(cx.centroid if not cx.is_empty else Point(c0)); a,b=max(0,s0-230),min(g.length,s0+230); N=int((b-a)/2)+1; S=np.linspace(a,b,N)
        Q=np.array([g.interpolate(t).coords[0][:2] for t in S]); d=np.gradient(Q,axis=0); d/=np.hypot(*d.T)[:,None]; Nq=np.c_[-d[:,1],d[:,0]]
        u=np.abs(S-s0); Y=B+.05+alt*(1-sm(45,215,u)); w=np.full(N,3.7); D_,I_=tr.query(Q); aereo=u<58
        w=np.where(aereo,w,np.minimum(w,D_-hw[I_]-CALC-.6)); 
        if (w[~aereo]<1.2).any(): k0=[i for i in range(N) if not aereo[i] and w[i]<1.2]; w[k0]=1.2
        fl('asfalto_rua',Q,Nq,Y,lambda i:[(-w[i],0),(w[i],0)],'#ffffff',lambda l,i,u_:(l,i*2.),f'viaduto{v}_t',inv=not G['GI'])
        for s in(-1,1):
            fl('concreto',Q,Nq,Y,lambda i,s=s:[(s*(w[i]+.18),.75),(s*(w[i]+.18),-1.2 if aereo[i] else B-1-Y[i])][::s],'#d9d4c8',lambda l,i,u_:(u_,i*2.),f'viaduto{v}_m{s}'); fl('concreto',Q,Nq,Y,lambda i,s=s:[(s*w[i],.75),(s*w[i],0)][::-s],'#cfcabd',lambda l,i,u_:(u_,i*2.),f'viaduto{v}_i{s}'); fl('concreto',Q,Nq,Y,lambda i,s=s:sorted([(s*(w[i]+.18),.75),(s*w[i],.75)]),'#e9e5da',lambda l,i,u_:(l,i*2.),f'viaduto{v}_c{s}',inv=not G['GI'])
        ia=[i for i in range(N) if aereo[i]]; fl('concreto',Q,Nq,Y,lambda i:[(-w[i]-.18,-1.2),(w[i]+.18,-1.2)],'#a9a498',lambda l,i,u_:(l,i*2.),f'viaduto{v}_f',ia[0],ia[-1],G['GI'])
        for i in range(ia[0],ia[-1]+1):
            if (i-ia[0])%9 or D_[i]<hw[I_[i]]+CALC+.9: continue
            m.no=f'viaduto{v}_p{i}'; m.caixa('concreto',(Q[i][0],Y[i]-1.45,Q[i][1]),(w[i]*1.7,.6,1.4),'#c9c4b8',math.atan2(-Nq[i][1],Nq[i][0]))
            for s in(-1,1): p=Q[i]+Nq[i]*s*1.7; m.torno('concreto',[(.5,0),(.5,Y[i]-1.6-B+.8)],(p[0],B-.8,p[1]),'#c4bfb2',12)
        feitas.append(LineString(Q).buffer(4.4))
    G['finais'].extend(feitas); print('viaduto',len(feitas),'pistas',flush=True); return feitas
