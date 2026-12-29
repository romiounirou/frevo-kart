"""Cenário próprio das pistas da Copa Coração do Recife (1.4): cemitério, parque, cais e avenida.
Traçados, alamedas, água e contornos vêm do mapa; alturas e cores foram estimadas por fotos de rua abertas (Mapillary, CC BY-SA)."""
from shapely.ops import unary_union
import math, random, numpy as np, shapely
from shapely.geometry import Polygon, Point, LineString
from malha import *; from marcos import *
import rotas
from cemiterio import ogiva
PISTAS=('santo_amaro','rosa_silva','novo_cais','treze_maio')
CASA=['#f4ead6','#f2d9a8','#e7b9a0','#dfe6da','#f0c98f','#cfe0e4','#f7f2e6','#e8c9b8','#d9c3a0']; COL=['#e8503a','#f2b632','#3f8fc9','#52a56b','#f08a3c','#d9668f']
TORRE=['#f3efe6','#e7e0d2','#d9d5cc','#c9b79c','#eae6de','#b99a80','#dfe3e4','#f6f4ef']
PASTILHA=[('#f7f5f0','#2f4fae'),('#f7f5f0','#ffffff'),('#f4f1ea','#c23c3a'),('#6b5a52','#f4f1ea'),('#f7f5f0','#7fa3b5'),('#efe8da','#3f7f86'),('#f7f5f0','#8f979c'),('#e9ded0','#7a4a3a'),('#dfe7ea','#ffffff')]      # pares vistos na Rosa e Silva: branco com azul, com vermelho, com cinza...
def zona(k,lo,la,A,d,rg):
    C=rg.choice
    if k=='rosa_silva':      # Graças, Aflitos e Jaqueira: torres residenciais entre casarões
        if A>230 and rg.random()<.60: nf=rg.randint(11,30); cp,cd=C(PASTILHA); return 'torre',nf,nf*2.95+3.6,cp,cd,'laje'
        if A>170 and rg.random()<.45: nf=2; return 'ecletico',nf,8.8,C(CASA),'#fdf8ec','telha'
        nf=C([1,2,2,3]) if A<700 else C([2,3,4]); return 'centro',nf,nf*3.3+.5,C(CASA),'#f6f1e4','laje' if rg.random()<.5 else 'telha'
    if k=='treze_maio':      # Boa Vista e Santo Amaro: sobrados, repartições e edifícios dos anos 1950 a 1970
        if A>900: nf=C([2,2,3,4]); return 'ecletico' if rg.random()<.35 else 'centro',nf,nf*4.1+1,C(CASA+TORRE[:3]),'#fbf5e6','laje'
        if A>280: nf=rg.randint(6,15); return 'centro',nf,nf*3.2+1,C(TORRE+CASA[:3]),'#f7f1e2','laje'
        nf=C([2,2,3]); return 'ecletico',nf,nf*3.9+.6,C(CASA+COL[:3]),'#fdf8ec','telha'
    if k=='novo_cais':       # São José: armazéns da antiga ferrovia e casario da Avenida Sul
        if A>900: return 'ecletico',1,8.5,C(['#d8a27c','#c98a6b','#e6d9bd','#d9b98a']),'#efe3cc','telha'
        if A>300: nf=C([2,3,4]); return 'centro',nf,nf*3.5+.6,C(CASA),'#f7f1e2','laje'
        nf=C([1,2,2,3]); return 'ecletico',nf,nf*3.8+.5,C(CASA+COL),'#fbf5e6','telha'
    if A>1500: nf=C([2,3,4]); return 'centro',nf,nf*3.6+1,C(TORRE),'#ffffff','laje'      # Santo Amaro
    if A>260 and rg.random()<.3: nf=rg.randint(5,14); return 'centro',nf,nf*3.2+1,C(TORRE),'#f7f1e2','laje'
    nf=C([1,1,2,2]); return 'ecletico' if rg.random()<.3 else 'centro',nf,nf*3.4+.4,C(CASA+COL[:4]),'#f6f1e4','telha' if rg.random()<.6 else 'laje'
def alamedas(G):
    """caminhos de pedestre do mapa dentro do parque ou do cemitério -> polígono, já sem a pista"""
    k=G['k']; ar=shapely.union_all([p for r,g in zip(G['ru'],G['gu']) if rotas.nome(r) in('Cemitério de Santo Amaro','Parque Treze de Maio') for p in partes(g)] or [Polygon()])
    L=[g for r,g in zip(G['rs'],G['gs']) if r['subtype']=='road' and r['class'] in('footway','path','pedestrian','service')]
    cam=shapely.union_all([g.intersection(ar) for g in L]) if L and not ar.is_empty else LineString()
    return ar,cam,cam.buffer(2.3 if k=='santo_amaro' else 1.7,quad_segs=3).intersection(ar)
def capela(m,p,y,alvo):
    """capela central: neogótica, planta em cruz sobre o contorno do mapa, com pináculos e agulha"""
    r=p.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; ct=np.asarray(p.centroid.coords[0]); u=(c[1]-c[0])/math.hypot(*(c[1]-c[0])); W=max(9.,min(16.,min(math.hypot(*(c[1]-c[0])),math.hypot(*(c[2]-c[1]))))); L=W*.36; cp,cd='#f3efe4','#ddd5c3'; H=7.4
    with m.com(np.c_[[u[0],0,u[1]],[0,1,0],[-u[1],0,u[0]]] if np.linalg.det(np.c_[[u[0],0,u[1]],[0,1,0],[-u[1],0,u[0]]])>0 else np.c_[[-u[0],0,-u[1]],[0,1,0],[-u[1],0,u[0]]],(ct[0],y,ct[1])):
        for q in range(3): m.caixa('pedra',(0,.12+.16*q,0),(W+2.4-.7*q,.2,W+2.4-.7*q),'#cfc8b8',faces='xXYzZ')
        for q in range(4):
            with m.com(rotY(q*math.pi/2),(0,.5,0)):
                m.caixa('parede_nova',(0,H/2,W/4),(L,H,W/2),cp,faces='xXZ'); m.perfil('parede_nova',Polygon([(-L/2,0),(L/2,0),(0,L*.72)]),(0,H,W/2-.35),(1,0,0),(0,1,0),(0,0,1),.45,cp)
                for s in(-1,1):
                    a=[(0,H+L*.70,0),(0,H+L*.70,W/2),(s*(L/2+.2),H-.12,W/2),(s*(L/2+.2),H-.12,0)]; a=a if s>0 else a[::-1]; m.quad('moldura',*a,'#c9b9a2')
                    m.caixa('moldura',(s*L/2,H*.52,W/2),(.62,H*1.04,.62),cd,faces='xXzZ'); m.torno('moldura',[(.46,0),(.40,.25),(.30,.35),(0,2.6)],(s*L/2,H*1.04,W/2),cd,4,a0=math.pi/4)
                    m.perfil('vidro_escuro',ogiva(.42,2.5),(s*(L/2+.03),2.0,W*.33),(0,0,-s),(0,1,0),(s,0,0),.05,'#40607c'); m.perfil('moldura',ogiva(.62,2.62).difference(ogiva(.42,2.5)),(s*(L/2+.02),1.9,W*.33),(0,0,-s),(0,1,0),(s,0,0),.14,cd)
                w_=L*.26; m.perfil('madeira',ogiva(w_,2.6),(0,0,W/2+.06),(1,0,0),(0,1,0),(0,0,1),.08,'#5b3a26'); m.perfil('moldura',ogiva(w_+.28,2.75).difference(ogiva(w_,2.6)),(0,0,W/2+.05),(1,0,0),(0,1,0),(0,0,1),.24,cd)
                ro=Point(0,0).buffer(.62,quad_segs=6); m.perfil('vidro_escuro',ro,(0,H-.2,W/2+.08),(1,0,0),(0,1,0),(0,0,1),.05,'#40607c'); m.perfil('moldura',ro.buffer(.2).difference(ro),(0,H-.2,W/2+.07),(1,0,0),(0,1,0),(0,0,1),.14,cd)
                m.caixa('metal',(0,H+L*.72+.8,W/2-.1),(.09,1.5,.09),'#e8ecef'); m.caixa('metal',(0,H+L*.72+1.05,W/2-.1),(.7,.09,.09),'#e8ecef')
        m.caixa('parede_nova',(0,H+1.6,0),(L*.9,4.4,L*.9),cp,faces='xXzZ'); m.caixa('moldura',(0,H+3.8,0),(L*1.02,.28,L*1.02),cd)
        for a in(-1,1):
            for b in(-1,1): m.torno('moldura',[(.34,0),(.28,.2),(0,2.0)],(a*L*.45,H+3.9,b*L*.45),cd,4,a0=math.pi/4)
        m.torno('moldura',[(L*.52,0),(L*.34,1.4),(0,8.2)],(0,H+3.9,0),'#d9cfbb',8,a0=math.pi/8); m.caixa('metal',(0,H+12.7,0),(.1,1.6,.1),'#e8ecef'); m.caixa('metal',(0,H+12.95,0),(.8,.1,.1),'#e8ecef')
def cemiterio(G,ar,cam,al):
    """muros, portão, fileiras de túmulos ao longo das alamedas, palmeiras-imperiais e capela"""
    m,C,NR,D,hw,CALC,tr,H,inst,livre,corr,n,BASE,marca,loc=[G[q] for q in('m','C','NR','D','hw','CALC','tr','H','inst','livre','corr','n','BASE','marca','loc')]; rg=random.Random(1851)
    pol=max(partes(ar),key=lambda q:q.area); mur=pol.buffer(-.4)
    portao=C[tr.query(loc(-34.88368,-8.05050))[1]]
    for a,b in zip(*(lambda c:(c[:-1],c[1:]))(np.asarray(mur.exterior.segmentize(6).coords)[:,:2])):      # muro caiado
        mi=(a+b)/2; l=math.hypot(*(b-a))
        if l<.3 or math.hypot(*(mi-portao))<7.5 or corr.distance(Point(mi))<.9: continue
        an=math.atan2(-(b-a)[1],(b-a)[0]); m.no=f'muro_{int(mi[0]//130)}_{int(mi[1]//130)}'; m.caixa('parede_nova',(mi[0],BASE+1.35,mi[1]),(l+.05,2.7,.28),'#efe9da',an,faces='zZ'); m.caixa('moldura',(mi[0],BASE+2.76,mi[1]),(l+.05,.16,.46),'#ffffff',an,faces='YzZ')
        if rg.random()<.5: m.caixa('moldura',(a[0],BASE+1.5,a[1]),(.5,3.0,.5),'#ffffff',an,faces='xXYzZ')
    # túmulos: a fila da frente olha para a alameda, com mausoléus; atrás, carneiras em grade
    dentro=mur.buffer(-1.4).difference(al.buffer(.5)).difference(corr.buffer(.7)); shapely.prepare(dentro); ocup=[]; postos=[]
    linhas=[(LineString(np.r_[C,C[:1]]),lambda i=0:0)]; Lk=[np.asarray(q.coords)[:,:2] for q in (cam.geoms if hasattr(cam,'geoms') else [cam]) if q.geom_type=='LineString']
    def tenta(p,t,an,r):
        if not dentro.contains(Point(p)) or not livre(p,r): return False
        c=(int(p[0]//4),int(p[1]//4))
        for a in(-1,0,1):
            for b in(-1,0,1):
                for q in grade.get((c[0]+a,c[1]+b),()):
                    if math.hypot(p[0]-q[0],p[1]-q[1])<r+q[2]: return False
        if not dentro.buffer(0).contains(Point(p).buffer(r*.8)): return False
        grade.setdefault(c,[]).append((p[0],p[1],r)); inst.append([t,float(p[0]),float(p[1]),BASE+.03,1.0,an]); return True
    grade={}
    for i in range(0,n):      # à beira da pista
        for s in(-1,1):
            for q,af in enumerate((2.3,5.6,8.6,11.6,14.6)):
                u=rg.random(); t=('mausoleu_%d'%rg.randrange(3) if u<.62 else 'anjo' if u<.70 else 'tumulo_%d'%rg.randrange(3)) if q==0 else ('mausoleu_%d'%rg.randrange(3) if u<.10 else 'tumulo_%d'%rg.randrange(3)); r=1.55 if t[0]=='m' else 1.0
                p=C[i]+NR[i]*s*(hw[i]+CALC+af); f=-NR[i]*s; tenta(p,t,math.atan2(f[0],f[1]),r)
    for c in Lk:              # à beira das outras alamedas, mais espaçado
        l=LineString(c)
        for t_ in np.arange(1.5,l.length-1,3.1):
            p0=np.array(l.interpolate(t_).coords[0][:2]); p1=np.array(l.interpolate(min(l.length,t_+.5)).coords[0][:2]); d=p1-p0; d=d/max(1e-6,math.hypot(*d)); nr=np.array([-d[1],d[0]])
            if tr.query(p0)[0]>120: continue
            for s in(-1,1):
                for q,af in enumerate((4.3,7.4)): u=rg.random(); t='mausoleu_%d'%rg.randrange(3) if u<(.4 if q==0 else .1) else 'tumulo_%d'%rg.randrange(3); f=-nr*s; tenta(p0+nr*s*af,t,math.atan2(f[0],f[1]),1.55 if t[0]=='m' else 1.0)
    for i in range(0,n,9):      # palmeiras-imperiais em fila dupla
        for s in(-1,1):
            p=C[i]+NR[i]*s*(hw[i]+CALC+.55)
            if pol.contains(Point(p)) and al.distance(Point(p))>1.: inst.append(['imperial',float(p[0]),float(p[1]),BASE,rg.uniform(.78,.98),rg.uniform(0,6.28)])
    # portão
    i=int(tr.query(portao)[1]); marca('Cemitério de Santo Amaro','Aberto em 1851, com alamedas que se encontram na capela.',C[i]); marca('Capela neogótica','No centro do cemitério, de onde partem as alamedas.',loc(-34.88495,-8.04948))
    mu=min((np.asarray(shapely.ops.nearest_points(pol.exterior,Point(loc(-34.88358,-8.05048)))[0].coords[0]) for _ in(0,)),key=lambda q:0); c4=np.asarray(pol.minimum_rotated_rectangle.exterior.coords)[:4,:2]; e=min(((c4[(q+1)%4]-c4[q],c4[q]) for q in range(4)),key=lambda v:abs(v[0][0]*(mu-v[1])[1]-v[0][1]*(mu-v[1])[0])/math.hypot(*v[0]))[0]; e=e/math.hypot(*e); an=math.atan2(-e[1],e[0]); m.no='marco_portao'
    if corr.distance(Point(mu))>5.5:
        with m.com(rotY(an),(mu[0],BASE,mu[1])):
            for s in(-1,1):
                m.caixa('moldura',(s*3.4,3.0,0),(1.7,6.0,1.7),'#f4efe2',faces='xXYzZ'); m.caixa('moldura',(s*3.4,6.15,0),(2.1,.35,2.1),'#ffffff'); m.torno('moldura',[(.5,0),(.62,.5),(.3,1.1),(0,1.7)],(s*3.4,6.3,0),'#ffffff',12); m.caixa('ferro',(s*1.35,1.9,0),(2.2,3.6,.08),'#24302c',faces='zZ') if False else None
                for x in np.arange(.35,2.5,.27): m.tubo('ferro',[(s*x,.1,0),(s*x,3.2+.5*(1-x/2.6),0)],.03,'#24302c',5)
            m.perfil('moldura',Polygon([(-4.4,0),(4.4,0),(4.4,.7),(1.8,1.0),(0,2.4),(-1.8,1.0),(-4.4,.7)]),(0,6.4,-.4),(1,0,0),(0,1,0),(0,0,1),.8,'#f4efe2'); m.caixa('metal',(0,9.5,0),(.14,1.6,.14),'#e8ecef'); m.caixa('metal',(0,9.75,0),(.9,.13,.13),'#e8ecef')
    print('cemitério',sum(1 for q in inst if q[0][:3] in('tum','mau','anj')),'túmulos',flush=True)
def estadio(m,p,y):
    """Aflitos: gramado, arquibancada baixa em degraus vermelhos e brancos e quatro torres de luz"""
    r=p.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; a=0 if math.hypot(*(c[1]-c[0]))>math.hypot(*(c[2]-c[1])) else 1; u=c[a+1]-c[a]; Lg=math.hypot(*u); W=math.hypot(*(c[(a+2)%4]-c[a+1])); an=math.atan2(-u[1],u[0]); ct=np.asarray(p.centroid.coords[0]); k=9
    el=lambda f:shapely.affinity.scale(p.simplify(1.),f,f,origin='centroid')
    m.extrude('grama',el(.60),y,y+.12,'#ffffff',mt='grama'); m.extrude('parede_nova',p.simplify(1.),y-.5,y+7.2,'#f4f1ea',tampa=False)
    for q in range(k): f0=1-.40*q/k; f1=1-.40*(q+1)/k; h=7.0-6.2*q/k; an_=el(f0).difference(el(f1)); m.extrude('concreto',an_,h+y-.75,h+y,'#c8202b' if q%2 else '#f4f1ea')
    m.extrude('plastico',p.simplify(1.).buffer(.08),y+5.6,y+6.6,'#c8202b',tampa=False)
    with m.com(rotY(an),(ct[0],y,ct[1])):
        for x in(-1,1):
            for z in(-1,1):
                b=(x*(Lg*.46),0,z*(W*.46)); m.tubo('metal',[b,(b[0],30,b[2])],[.55,.3],'#d5d9dc',8); m.caixa('metal',(b[0],31,b[2]),(5,3,.5),'#8a9299',math.atan2(-b[0],-b[2])); m.caixa('farol',(b[0]-x*.3,31,b[2]-z*.3),(4.4,2.5,.3),'#fffbe8',math.atan2(-b[0],-b[2]))
# ---------- peças refeitas a partir das fotos de rua de 2021 a 2026 ----------
TAP='#7a3340'      # tapume de chapa vinho das obras do Novo Cais
def _trecho(G,s,i0,i1,af,passo=3):
    """pontos à beira da pista, do lado s, com afastamento af; quebra onde há rua, água ou prédio"""
    C,NR,hw,CALC,n,tr,terra,ruas=[G[q] for q in('C','NR','hw','CALC','n','tr','terra','ruas')]; F=G['F']; blo=[]
    for i in range(i0,i1+1,passo):
        j=i%n; p=C[j]+NR[j]*s*(hw[j]+CALC+af); P=Point(p); ok=terra.contains(P) and not ruas.contains(P) and tr.query(p)[0]>hw[j]+CALC*.9+min(af,.4) and len(F.query(P,'dwithin',.5))==0
        if ok and blo and blo[-1]: blo[-1].append((p,j))
        elif ok: blo.append([(p,j)])
        else: blo.append([])
    return [b for b in blo if len(b)>1]
def _paineis(b): return zip(b[:-1],b[1:])
def tapume(G,s,i0,i1,h=3.3,cor_=TAP,af=1.1):
    m,BASE=G['m'],G['BASE']
    for b in _trecho(G,s,i0,i1,af):
        for (A,i),(B,_) in _paineis(b):
            l=math.hypot(*(B-A)); an=math.atan2(-(B-A)[1],(B-A)[0]); c=(A+B)/2; m.no=f'tapume_{i//60}'; m.caixa('metal_velho',(c[0],BASE+h/2+.1,c[1]),(l+.02,h,.06),cor_,an,faces='zZY')
            for y in(.55,1.35,2.15,2.95): m.caixa('metal_velho',(c[0],BASE+y+.1,c[1]),(l+.02,.13,.17),'#8d4350' if cor_==TAP else cor_,an,faces='YyzZ')
            m.caixa('concreto',(A[0],BASE+h/2+.15,A[1]),(.16,h+.1,.2),'#5f2731' if cor_==TAP else cor_,an,faces='xXzZ')
def grade_muro(G,s,i0,i1,cor_='#1f63b5',mureta='#b9ab95',h=1.75,af=.9):
    """grade de ferro sobre mureta de pedra, como a do Parque 13 de Maio"""
    m,BASE=G['m'],G['BASE']; k=m.__dict__
    for b in _trecho(G,s,i0,i1,af,2):
        for (A,i),(B,_) in _paineis(b): _grade(m,A,B,BASE,i,cor_,mureta,h)
def _grade(m,A,B,y,i,cor_,mureta,h=1.75):
    d=B-A; l=math.hypot(*d); an=math.atan2(-d[1],d[0]); c=(A+B)/2; m.no=f'gradeado_{i//60}'
    if mureta: m.caixa('pedra',(c[0],y+.33,c[1]),(l+.02,.66,.34),mureta,an,faces='YzZ')
    y0=y+(.66 if mureta else .1)
    for q in(.15,h-.25): m.caixa('ferro',(c[0],y0+q,c[1]),(l,.05,.05),cor_,an,faces='YyzZ')
    k=max(2,int(l/.24))
    for t in range(k): p=A+d*(t+.5)/k; m.caixa('ferro',(p[0],y0+h/2,p[1]),(.035,h,.035),cor_,an,faces='xXzZ')
    m.caixa('ferro',(A[0],y0+h/2+.05,A[1]),(.1,h+.1,.1),cor_,an,faces='xXYzZ')
def tela_verde(G,s,i0,i1):
    m,BASE=G['m'],G['BASE']; cc=np.array([*cor('#2f6b4a'),1.])
    for b in _trecho(G,s,i0,i1,1.2):
        for (A,i),(B,_) in _paineis(b):
            l=math.hypot(*(B-A)); m.no=f'tela_{i//60}'; m.tubo('ferro',[(A[0],BASE,A[1]),(A[0],BASE+2.6,A[1])],.045,'#245a3c',5,False)
            for y in(.15,.9,1.7,2.5): m.tubo('ferro',[(A[0],BASE+y,A[1]),(B[0],BASE+y,B[1])],.016,'#2f6b4a',3,False)
            for q in range(1,8): p=A+(B-A)*q/8; m.tubo('ferro',[(p[0],BASE+.1,p[1]),(p[0],BASE+2.5,p[1])],.010,'#2f6b4a',3,False)
def obra(m,p,y,nf,rg,an):
    """prédio em obras: pilares, lajes, escoras, tela laranja e guindaste"""
    q=p.minimum_rotated_rectangle; c=np.asarray(q.exterior.coords)[:4,:2]; ct=c.mean(0); a=0 if math.hypot(*(c[1]-c[0]))>math.hypot(*(c[2]-c[1])) else 1; u=c[a+1]-c[a]; L=math.hypot(*u); W=math.hypot(*(c[(a+2)%4]-c[a+1])); A=3.1
    with m.com(rotY(math.atan2(-u[1],u[0])),(ct[0],y,ct[1])):
        nx,nz=max(3,int(L/6)),max(3,int(W/6))
        for f in range(nf+1):
            m.caixa('concreto',(0,f*A+.12,0),(L,.26,W),'#a9a59c')
            if f<nf:
                for i in range(nx+1):
                    for j in range(nz+1):
                        if 0<i<nx and 0<j<nz and (i+j)%2: continue
                        m.caixa('concreto',(-L/2+.4+(L-.8)*i/nx,f*A+A/2,-W/2+.4+(W-.8)*j/nz),(.5,A,.5),'#9b978e',faces='xXzZ')
                if f: 
                    for s in(-1,1): m.caixa('plastico',(0,f*A+.65,s*(W/2+.03)),(L,.75,.04),'#d8632c' if (f+s)%3 else '#c9a23a',faces='zZ')
        for i in range(nx*2): x=-L/2+.4+(L-.8)*i/(nx*2-1); m.tubo('ferro',[(x,nf*A,(-1)**i*W*.42),(x,nf*A+1.9+rg.random(),(-1)**i*W*.42)],.05,'#8a4b2e',4,False)
        m.caixa('madeira',(L*.2,nf*A+.9,0),(L*.4,1.5,W*.7),'#c79a55',faces='xXzZ')
        for i in range(0,nx): m.caixa('ferro',(-L/2+L*(i+.5)/nx,A*.5+.2,W/2+1.1),(.06,A*nf*.9,.06),'#c7b13a',faces='xXzZ') if False else None
        H=nf*A+24; x0,z0=L/2+3.2,-W/2-1       # guindaste
        for q0 in(-1,1):
            for q1 in(-1,1): m.tubo('metal',[(x0+q0*.75,0,z0+q1*.75),(x0+q0*.75,H,z0+q1*.75)],.09,'#e8b41c',4,False)
        for t in range(int(H/3)): s=(-1)**t; m.tubo('metal',[(x0-.75*s,t*3,z0-.75),(x0+.75*s,t*3+3,z0-.75)],.05,'#e8b41c',3,False); m.tubo('metal',[(x0-.75*s,t*3,z0+.75),(x0+.75*s,t*3+3,z0+.75)],.05,'#e8b41c',3,False)
        with m.com(rotY(rg.uniform(0,6.28)),(x0,H,z0)):
            m.caixa('plastico',(1.2,.6,0),(1.6,1.9,1.5),'#f2efe6')
            for z in(-.5,.5): m.tubo('metal',[(-11,1.2,z),(34,1.2,z)],.08,'#e8b41c',4,False)
            m.tubo('metal',[(-11,2.7,0),(34,2.2,0)],.08,'#e8b41c',4,False)
            for t in range(30): x=-11+t*1.5; m.tubo('metal',[(x,1.2,-.5 if t%2 else .5),(x+.75,2.6,0),(x+1.5,1.2,.5 if t%2 else -.5)],.035,'#e8b41c',3,False)
            m.caixa('concreto',(-9.5,.2,0),(2.6,2.0,1.4),'#8f8b82'); m.tubo('metal',[(0,1.2,0),(0,6.5,0)],.15,'#e8b41c',5); m.tubo('ferro',[(0,6.4,0),(24,2.3,0)],.03,'#333333',3,False); m.tubo('ferro',[(0,6.4,0),(-10,2.7,0)],.03,'#333333',3,False); m.tubo('ferro',[(26,1.2,0),(26,-9,0)],.025,'#333333',3,False)
def armazens(G,i0,i1,s):
    """fila de galpões de duas águas do antigo pátio, já restaurados, com o oitão virado para a avenida"""
    m,C,NR,D,hw,CALC,BASE,finais,corr=[G[q] for q in('m','C','NR','D','hw','CALC','BASE','finais','corr')]; k=0; i=i0
    while i<i1:
        w=17; c=C[i]+NR[i]*s*(hw[i]+CALC+5+14); u=D[i]; v=NR[i]*s; p=Polygon([c+u*x*w/2+v*z*14 for x,z in((-1,-1),(1,-1),(1,1),(-1,1))]); i+=int(w/2)+1
        if p.buffer(1).intersects(corr) or not G['terra'].contains(p) or p.intersects(G['ruas']): continue
        m.no=f'galpao_{k}'; k+=1; finais.append(p); M=np.c_[[u[0],0,u[1]],[0,1,0],[-v[0],0,-v[1]]]; M=M if np.linalg.det(M)>0 else np.c_[[-u[0],0,-u[1]],[0,1,0],[-v[0],0,-v[1]]]
        with m.com(M,(c[0],BASE,c[1])):
            m.caixa('cimento',(0,2.9,0),(w-.2,5.8,28),'#efe3c8',faces='xXzZ')
            for q in(-14,13.7): m.perfil('cimento',Polygon([(-w/2+.1,0),(w/2-.1,0),(0,3.9)]),(0,5.8,q),(1,0,0),(0,1,0),(0,0,1),.3,'#efe3c8')
            for x in np.linspace(-w/2+.3,w/2-.3,6): m.caixa('concreto',(x,2.9,14.08),(.32,5.8,.3),'#8f8b81',faces='xXZ')
            m.caixa('concreto',(0,5.75,14.1),(w,.35,.3),'#8f8b81',faces='yYZ'); m.caixa('madeira',(0,1.9,14.05),(4.2,3.8,.12),'#5d4a3a',faces='Z')
            for q in(-1,1): a=[(0,9.85,-14.5),(0,9.85,14.5),(q*(w/2+.35),5.65,14.5),(q*(w/2+.35),5.65,-14.5)]; m.quad('telha',*(a if q>0 else a[::-1]),'#ffffff')
def orla(G,i0,i1):
    """mureta com pilares verde-água, luminárias de globo e guarda-corpo em X, à beira da Bacia do Pina"""
    m,C,NR,hw,CALC,BASE,agua,inst,n,terra=[G[q] for q in('m','C','NR','hw','CALC','BASE','agua','inst','n','terra')]; ant=None; rg=random.Random(9)
    for i in range(i0,i1,4):
        ok=False
        for af in np.arange(1.2,26,.8):
            if agua.distance(Point(C[i]+NR[i]*(hw[i]+CALC+af+1.4)))<=0: ok=True; break
        if not ok: ant=None; continue
        p=C[i]+NR[i]*(hw[i]+CALC+af); m.no=f'orla_{i//60}'
        if ant is not None and math.hypot(*(p-ant))<14:
            d=p-ant; l=math.hypot(*d); an=math.atan2(-d[1],d[0]); c=(p+ant)/2
            for y,cc in((.35,'#e8eeea'),(1.05,'#e8eeea')): m.caixa('madeira',(c[0],BASE+y,c[1]),(l,.10,.12),cc,an,faces='YyzZ')
            for q in range(3):
                a,b=ant+d*q/3,ant+d*(q+1)/3; m.tubo('madeira',[(a[0],BASE+.35,a[1]),(b[0],BASE+1.05,b[1])],.035,'#f2efe6',4,False); m.tubo('madeira',[(a[0],BASE+1.05,a[1]),(b[0],BASE+.35,b[1])],.035,'#f2efe6',4,False)
        ant=p; m.caixa('parede_nova',(p[0],BASE+.62,p[1]),(.62,1.25,.62),'#2f8a86',faces='xXzZ'); m.caixa('moldura',(p[0],BASE+1.3,p[1]),(.78,.16,.78),'#f3f1ea')
        if (i-i0)//4%2==0: m.tubo('ferro',[(p[0],BASE+1.35,p[1]),(p[0],BASE+4.4,p[1])],.065,'#23262b',7); m.esfera('emissivo_letra',(p[0],BASE+4.68,p[1]),(.24,.30,.24),'#ffc46a',9,7)
        elif af>6: q=C[i]+NR[i]*(hw[i]+CALC+af*.5); inst.append(['coqueiro' if rg.random()<.6 else 'arvore',float(q[0]),float(q[1]),BASE,rg.uniform(.6,.95),rg.uniform(0,6.28)])
def moldura_corpo(p,l,w,u,v,r=5.):
    q=Polygon([p+u*x*(l/2-r)+v*y*(w/2-r) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]); return q.buffer(r,quad_segs=4)
def torre_vidro(G,q,y,nf,escuro,laje,quina=False,varanda=True):
    """torre de vidro com lajes corridas e cantos redondos, embasamento de lojas aberto para a calçada"""
    m=G['m']; A=3.05; pe=9.2; emb=q.buffer(3.2,quad_segs=3)
    m.extrude('vidro_escuro',emb.buffer(-1.2),y,y+pe-.4,'#5d7480',tampa=False); m.extrude('moldura',emb,y+pe-.9,y+pe,'#f3f1ea',mt='laje',fundo=True); m.extrude('moldura',emb.buffer(-.5),y+4.3,y+4.7,'#f3f1ea',fundo=True)
    c=np.asarray(emb.buffer(-.7).exterior.segmentize(6.5).coords)[:-1,:2]
    for p in c[::1]: m.caixa('concreto',(p[0],y+pe/2,p[1]),(.5,pe,.5),'#e4e0d6',faces='xXzZ')
    cv=np.asarray(emb.buffer(-1.05).exterior.segmentize(3.2).coords)[:-1,:2]; LJ=['#c79a5e','#d8c49a','#c9ae7c','#a9bcc4']      # vitrines: interior claro atrás do vidro, porta e letreiro sem nome
    for i,(a_,b_) in enumerate(zip(cv,np.roll(cv,-1,0))):
        L=math.hypot(*(b_-a_)); an=math.atan2(-(b_-a_)[1],(b_-a_)[0]); p=(a_+b_)/2
        if L<1.6 or i%5==4: continue
        m.caixa('emissivo_suave',(p[0],y+2.05,p[1]),(L*.86,3.1,.10),LJ[i//3%4],an,faces='zZ'); m.caixa('esq_escura',(p[0],y+1.0,p[1]),(L*.86,.10,.16),'#2b3136',an,faces='zZyY'); m.caixa('moldura',(p[0],y+3.95,p[1]),(L*.9,.5,.16),['#2f5a63','#8a3b3b','#39434c','#b98a55'][i//3%4],an,faces='zZyY')
    for g in partes(emb.difference(q.buffer(1.4))): m.extrude('grama',g,y+pe,y+pe+.35,'#ffffff',mt='grama')
    H=nf*A; m.extrude('fachada',q,y+pe,y+pe+H,(*cor(escuro),.97),tampa=False)
    for f_ in range(1,nf+1):
        ab=q.buffer(1.25 if varanda else .35,quad_segs=3); m.extrude('concreto',ab.simplify(.05),y+pe+f_*A-.16,y+pe+f_*A+.08,laje,fundo=True)
        if varanda and f_<nf: m.extrude('vidro_simples',ab.buffer(-.08).simplify(.05),y+pe+f_*A+.08,y+pe+f_*A+1.1,'#8fb0b8',tampa=False)
    m.extrude('fachada',q.buffer(-3.5),y+pe+H,y+pe+H+5,(*cor(laje),.05),mt='laje'); return y+pe+H+5
def cais_antes(G,torre):
    """o Novo Cais como nas perspectivas do projeto; uma única torre fica em obras"""
    C,NR,D,hw,ALTOS,BASE,finais=[G[q] for q in('C','NR','D','hw','ALTOS','BASE','finais')]; m=G['m']; mi=Polygon(C).buffer(-13.5); rg=random.Random(37); VD=G['VARD']; G['marca'](*('Novo Cais','Torres de vidro, térreo aberto e nada de muro, como no projeto.',C[95]))
    for k,(s,nf,l,w,cv,lj) in enumerate(((62,-13,34,24,'',''),(122,38,36,24,'#4d6470','#e9ecec'),(184,40,32,23,'#3f4a54','#cfd3d2'),(246,36,36,22,'#5a7886','#f0efe9'),(308,38,32,24,'#39434c','#bfc4c4'),(368,34,34,24,'#4f6a74','#e9ecec'),(500,11,34,24,'#6d8894','#f4f3ee'),(566,12,52,20,'#5f8fae','#cfe0ea'))):
        i=s//2; l_=LineString([C[i]-NR[i]*9,C[i]-NR[i]*190]).intersection(mi); l_=min(partes(l_) if l_.geom_type!='LineString' and False else getattr(l_,'geoms',[l_]),key=lambda q:q.distance(Point(C[i]))); d=min(l_.length/2,46); ct=C[i]-NR[i]*(hw[i]+7+d); u,v=D[i],NR[i]; q=moldura_corpo(ct,l,min(w,l_.length-9),u,v)
        if not mi.contains(q.buffer(2.5)) or any(q.buffer(6).intersects(f) for f in finais): print('torre sem lugar',s,round(l_.length)); continue
        m.no=f'torre_cais_{k}'; finais.append(q.buffer(3.4))
        if nf<0:
            obra(m,q,BASE,-nf,rg,0); ALTOS.append((q,BASE-nf*3.1)); cerca=np.asarray(q.buffer(4.6).simplify(1).exterior.segmentize(4).coords)[:,:2]; m.no='tapume_obra'
            for a,b in zip(cerca[:-1],cerca[1:]):
                L=math.hypot(*(b-a)); an=math.atan2(-(b-a)[1],(b-a)[0]); c=(a+b)/2; m.caixa('metal_velho',(c[0],BASE+1.7,c[1]),(L+.05,3.2,.07),TAP,an,faces='zZY'); [m.caixa('metal_velho',(c[0],BASE+y_,c[1]),(L+.05,.13,.18),'#8d4350',an,faces='YyzZ') for y_ in(.6,1.5,2.4,3.1)]
            finais[-1]=q.buffer(5.2); G['marca']('A última torre','Só esta ainda está em obras, com guindaste e tudo.',ct); continue
        baixo=nf<20; alt=torre_vidro(G,q,BASE,nf,cv,lj,varanda=not baixo or s==500); ALTOS.append((q,alt))
        if s==500:      # escritório baixo com a grande aba no topo
            ab=q.buffer(3.4); m.extrude('moldura',ab,alt-1.2,alt-.5,'#e7dfd0',fundo=True)
        if not baixo:
            c=np.asarray(q.buffer(.62).exterior.coords)[:,:2]
            for a,b in zip(c[:-1],c[1:]):
                L=math.hypot(*(b-a))
                if L<9: continue
                e=(b-a)/L; nn=np.array([e[1],-e[0]]); nn=nn if Point((a+b)/2+nn).distance(q)>Point((a+b)/2-nn).distance(q) else -nn
                for f_ in range(1,9):
                    for x in np.arange(3,L-2,5.5):
                        if rg.random()<.20: p=a+e*x; VD.append([p[0],BASE+9.2+f_*3.05+.08,p[1],math.atan2(nn[0],nn[1]),2.2])
    armazens(G,64,108,1)
def cais_depois(G):
    m,C,NR,D,hw,CALC,BASE,agua,inst,n,terra,tr=[G[q] for q in('m','C','NR','D','hw','CALC','BASE','agua','inst','n','terra','tr')]; livre=G['livre']; ruas=G['ruas']; corr=G['corr']; orla(G,108,316); rg=random.Random(12); mi=Polygon(C).buffer(-hw.max()-CALC-.3)
    # chão do Novo Cais: calçada clara com faixas, jardins e nada de muro
    m.no='chao_novo_cais'
    for i0,i1 in((14,206),(236,316)):
        for i in range(i0,i1,6):
            a=C[i]-NR[i]*(hw[i]+CALC+.1); b=C[min(i+6,i1)]-NR[min(i+6,i1)]*(hw[i]+CALC+.1); p=Polygon([a,b,b-NR[i]*6.5,a-NR[i]*6.5]).buffer(0).intersection(mi)
            for q in partes(p): m.chapa('calcada',q,BASE+.12,'#efe9dc' if (i//6)%2 else '#dcd0bd')
    for i in range(14,316,5):
        if 206<i<236: continue
        p=C[i]-NR[i]*(hw[i]+CALC+4.6)
        if livre(p,1.4) and mi.contains(Point(p)): inst.append(['imperial' if i%15 else 'arvore',float(p[0]),float(p[1]),BASE,rg.uniform(.55,.72) if i%15 else .9,rg.uniform(0,6.28)])
    # praça cívica no eixo da Avenida Dantas Barreto
    ic=221; a=C[ic]-NR[ic]*(hw[ic]+CALC); u,v=D[ic],-NR[ic]; F=60; m.no='praca_civica'; pr=Polygon([a+u*x+v*y for x,y in((-27,0),(27,0),(24,F),(-24,F))]).intersection(mi); m.chapa('calcada',pr,BASE+.13,'#efe6d8')
    for k in range(-6,7):
        for sg in(-1,1):
            f=LineString([a+u*(k*9)-v*2,a+u*(k*9+sg*F*.7)+v*F]).buffer(.45,cap_style='flat').intersection(pr)
            for q in partes(f): m.chapa('calcada',q,BASE+.145+.004*(sg>0),'#b98d78')
    ce=a+v*27; [m.chapa('piso_marco',Point(ce).buffer(r,quad_segs=16),BASE+.16+.01*q,c) for q,(r,c) in enumerate(((9,'#c9a48c'),(8.2,'#f3ecdf'),(5,'#b0705a'),(4.4,'#f3ecdf')))]
    m.torno('pedra',[(2.4,0),(2.4,.5),(1.6,.6),(0,.62)],(ce[0],BASE+.18,ce[1]),'#d8d0c0',20)
    for q in range(3): t=np.linspace(0,math.pi*1.55,18); an=q*2.1; m.tubo('bronze',[(ce[0]+math.cos(an)*math.cos(z+an)*1.9,BASE+2.9+math.sin(z+an)*1.9,ce[1]+math.sin(an)*math.cos(z+an)*1.9) for z in t],.17,'#8a3b2a',8)
    G['marca']('Praça do Novo Cais','A praça cívica que liga a Avenida Dantas Barreto à beira da água.',ce); G['finais'].append(Point(ce).buffer(3))
    for x in(-25,-17,17,25):
        for y in np.arange(5,F-4,8): p=a+u*x*.96+v*y; mi.contains(Point(p)) and tr.query(p)[0]>hw[0]+4 and inst.append(['imperial' if abs(x)>20 else 'arvore',float(p[0]),float(p[1]),BASE,.62 if abs(x)>20 else .75,rg.uniform(0,6.28)])
    # jardins entre as torres: gramado, caminhos claros e árvores, sem muro nenhum
    torres=unary_union([f for f in G['finais'] if f.geom_type=='Polygon' and f.area>60]); jd=mi.buffer(-7.5).difference(torres.buffer(4.5)).difference(pr.buffer(2)).difference(ruas.buffer(2)); m.no='jardins_cais'; rj=random.Random(5)
    for g in partes(jd.buffer(-1).buffer(1)):
        if g.area<40: continue
        x0,z0,x1,z1=g.bounds; cam=[LineString([(x,z0-5),(x+22,z1+5)]).buffer(1.3) for x in np.arange(x0-20,x1,27)]+[LineString([(x0-5,z),(x1+5,z-16)]).buffer(1.3) for z in np.arange(z0,z1+20,31)]; can=g.difference(unary_union(cam))
        for q in partes(can): 
            q=q.buffer(-.8).buffer(.8)
            for q in partes(q): q.area>8 and m.chapa('grama',q,BASE+.16,'#f4ffe8')
        for q in partes(g.intersection(unary_union(cam))): m.chapa('calcada',q,BASE+.13,'#efe4d0')
        for _ in range(int(g.area/75)):
            p=np.array([rj.uniform(x0,x1),rj.uniform(z0,z1)])
            if can.buffer(-1.2).contains(Point(p)) and livre(p,1.2) and all(math.hypot(p[0]-v[1],p[1]-v[2])>5 for v in inst[-60:]): inst.append([rj.choice(['arvore','arvore','imperial','coqueiro','mangueira']),float(p[0]),float(p[1]),BASE+.1,rj.uniform(.55,.95),rj.uniform(0,6.28)])
    # Parque da Orla, do lado da água
    agu=G['agua']; esp=[]
    for i in range(108,316,3):
        for af in np.arange(5,34,1.5):
            p=C[i]+NR[i]*(hw[i]+CALC+af); r=min(agu.distance(Point(p)),af-.6)-1.5
            if r>2.5 and terra.contains(Point(p)) and not ruas.intersects(Point(p).buffer(r)): esp.append((r,i,p))
    us=[]
    def lugar(rm,i0,i1):
        c=[q for q in esp if i0<=q[1]<=i1 and q[0]>=rm and all(math.hypot(*(q[2]-w))>rm+z+1 for w,z in us)]
        if not c: return None
        q=max(c,key=lambda q:q[0]); us.append((q[2],rm)); return q[2]
    for nm,(c1,c2) in enumerate((('#2f8fd0','#8fd0f0'),('#3f9f4a','#a8d86a'),('#f2b632','#f7dc8a'))):      # Praça da Infância: água, plantas e vento
        p=lugar(4.2,110,300)
        if p is None: continue
        m.no=f'infancia_{nm}'; m.chapa('borracha',Point(p).buffer(4.1,quad_segs=12),BASE+.14,c1); m.chapa('borracha',Point(p+[1,.6]).buffer(2.2,quad_segs=10),BASE+.155,c2)
        with m.com(rotY(nm),(p[0],BASE+.15,p[1])):
            if nm==0: [m.tubo('plastico',[(math.sin(t)*2,0,math.cos(t)*2),(math.sin(t)*2,2.4,math.cos(t)*2),(math.sin(t)*.9,2.7,math.cos(t)*.9)],.09,'#2f8fd0',7) for t in(0,2.1,4.2)]; m.torno('plastico',[(0,2.9),(1.3,2.6),(1.35,2.5)],(0,0,0),'#ffffff',14)
            elif nm==1: m.caixa('madeira',(0,1.4,0),(2,.15,2),'#b98a55'); [m.tubo('madeira',[(x,0,z),(x,2.9,z)],.08,'#8a6238',6) for x in(-.9,.9) for z in(-.9,.9)]; m.torno('plastico',[(1.7,2.9),(0,4.1)],(0,0,0),'#4fae5a',4,a0=math.pi/4); m.quad('plastico',(-.5,1.5,1),(.5,1.5,1),(.5,.15,3.4),(-.5,.15,3.4),'#f08a3c')
            else: [(m.tubo('metal',[(x,0,0),(x,3.4+.5*x,0)],.07,'#ffffff',6),m.torno('plastico',[(0,0),(.55,.25),(.6,.3)],(x,3.4+.5*x,0),'#e4572e' if x else '#2f8fd0',8)) for x in(-1.8,0,1.8)]
    p=lugar(4.5,110,310)
    if p is not None:      # academia ao ar livre
        m.no='academia'; m.chapa('borracha',Point(p).buffer(4.3,quad_segs=10),BASE+.14,'#4b5a66')
        for x in(-2.4,0,2.4): m.tubo('metal',[(p[0]+x,BASE,p[1]-1),(p[0]+x,BASE+2.3+.15*x,p[1]-1),(p[0]+x,BASE+2.3+.15*x,p[1]+1),(p[0]+x,BASE,p[1]+1)],.05,'#f2b632',6)
        G['marca']('Parque da Orla','Praça da Infância, parque dos cachorros e academia na beira da Bacia do Pina.',p)
    p=lugar(5.0,110,310)
    if p is not None:      # parque dos cachorros
        m.no='parcao'; c=np.asarray(Point(p).buffer(4.8,quad_segs=4).exterior.coords)[:,:2]; [_grade(m,a_,b_,BASE,0,'#2f8a86',None,1.0) for a_,b_ in zip(c[:-1],c[1:])]
        for x,r in((-1.8,.5),(0,.7),(1.8,.9)): m.tubo('plastico',[(p[0]+x,BASE,p[1]),(p[0]+x,BASE+r,p[1])],.06,'#f2b632',5); m.caixa('plastico',(p[0]+x,BASE+r,p[1]),(.06,.08,1.6),'#e4572e')
    for q in range(26):
        p=lugar(1.9,110,314)
        if p is None: break
        inst.append([rg.choice(['imperial','coqueiro','arvore','coqueiro']),float(p[0]),float(p[1]),BASE,rg.uniform(.6,.95),rg.uniform(0,6.28)])
    # Parque da Memória Ferroviária, do outro lado da avenida de dentro
    m.no='ferrovia'; k=0
    for i in range(448,650,4):
        p=C[i]+NR[i]*(hw[i]+CALC+4.5)
        if terra.contains(Point(p)) and livre(p,2) and not ruas.contains(Point(p)): inst.append([rg.choice(['arvore','mangueira','arvore','imperial']),float(p[0]),float(p[1]),BASE,rg.uniform(.7,1.05),rg.uniform(0,6.28)])
    for i in(470,480,489,498,560,569):
        c=C[i]+NR[i]*(hw[i]+CALC+11); u=D[i]; q=Polygon([c+u*x*8+NR[i]*y*2.2 for x,y in((-1,-1),(1,-1),(1,1),(-1,1))])
        if q.intersects(ruas) or not terra.contains(q) or len(G['F'].query(q,'dwithin',.5)): continue
        vagao(m,c,BASE,math.atan2(-u[1],u[0]),k); k+=1
    for i in(520,):
        c=C[i]+NR[i]*(hw[i]+CALC+13)
        if livre(c,4) and terra.contains(Point(c)):
            m.no='caixa_dagua'; [m.tubo('ferro',[(c[0]+x*2,BASE,c[1]+z*2),(c[0]+x*1.5,BASE+9,c[1]+z*1.5)],.16,'#6b3a2c',6) for x in(-1,1) for z in(-1,1)]; m.torno('ferro',[(0,8.8),(1.6,9),(2.5,9.8),(2.5,13),(2.7,13.1),(0,14.4)],(c[0],BASE,c[1]),'#8a4b36',18); G['marca']('Parque da Memória Ferroviária','Vagões, galpões e a caixa d’água da segunda ferrovia do Brasil.',c)
def vagao(m,c,y,an,k):
    """vagão restaurado (ou a locomotiva, no primeiro lugar) sobre um trecho de trilho"""
    with m.com(rotY(an),(c[0],y,c[1])):
        m.no=f'vagao_{k}'; m.caixa('concreto',(0,.12,0),(17.5,.2,3.2),'#8d857a')
        for z in(-.75,.75): m.caixa('ferro',(0,.3,z),(17.5,.14,.09),'#6a6f74')
        for x in(-5.4,-3.8,3.8,5.4):
            for z in(-.75,.75):
                with m.com(rotX(math.pi/2),(x,.82,z)): m.torno('ferro',[(0,-.07),(.47,-.07),(.47,.07),(0,.07)],(0,0,0),'#2b2d30',14)
        m.caixa('ferro',(0,1.35,0),(14.4,.35,2.5),'#33363a')
        if k==0:
            with m.com(np.array([[0,1,0],[-1,0,0],[0,0,1.]]),(-6.6,2.7,0)): m.torno('lataria',[(0,0),(1.05,0),(1.12,.2),(1.12,8.4),(0,8.4)],(0,0,0),'#1f3a2c',20) if False else None
            m.tubo('lataria',[(-6.4,2.65,0),(2.6,2.65,0)],1.1,'#1f3a2c',18); m.caixa('lataria',(4.6,3.0,0),(3.8,3.1,2.6),'#1f3a2c'); m.caixa('lataria',(4.6,4.65,0),(4.4,.18,3.0),'#7a1f1f'); m.torno('ferro',[(.28,3.6),(.28,4.7),(.46,5.0),(.46,5.15)],(-5.2,0,0),'#222222',12); m.torno('ouro',[(.4,3.6),(.4,4.1),(.2,4.4),(0,4.45)],(-1.8,0,0),'#c9962e',12); m.caixa('vidro_escuro',(4.6,3.6,1.31),(1.8,1.0,.05),'#40525c'); m.caixa('vidro_escuro',(4.6,3.6,-1.31),(1.8,1.0,.05),'#40525c')
        else:
            cc=['#7a2f25','#2f5a4a','#8a6a2f','#2f4a6b','#7a2f25'][k%5]; m.caixa('madeira',(0,2.85,0),(13.8,2.7,2.7),cc); m.perfil('laje',Polygon([(-1.5,0),(1.5,0),(1.0,.42),(0,.55),(-1.0,.42)]),(-7.1,4.2,0),(0,0,1),(0,1,0),(-1,0,0) if False else (1,0,0),14.2,'#8f9396')
            for x in np.arange(-5.5,5.6,2.2):
                for z in(-1.37,1.37): m.caixa('vidro_escuro',(x,3.2,z),(1.3,1.1,.05),'#3f4c54'); m.caixa('moldura',(x,2.55,z),(1.5,.1,.1),'#e8dcc0')
def ossuario(m,p,y):
    """prédio baixo de gavetas dentro do cemitério: branco, com nichos fechados, sem nomes"""
    import marcos as MC
    p=p.simplify(.6); m.extrude('parede_nova',p,y-.6,y+3.7,'#f1ece0',tampa=False); m.extrude('moldura',p.buffer(.25,join_style='mitre'),y+3.7,y+4.05,'#ffffff',mt='laje',fundo=True)
    for a,b in MC.arestas(p):
        l=math.hypot(*(b-a)); k=int(l/1.15)
        if k<2 or l>90: continue
        with MC.na_aresta(m,a,b,y):
            for i in range(k):
                for j in range(3): m.caixa('moldura',(l*(i+.5)/k,.75+j*1.05,.03),(.92,.82,.08),'#dcd5c6' if (i+j)%4 else '#cfd8d2',faces='xXYyZ')
def direito(m,p,y,frente):
    """Faculdade de Direito: dois pavimentos creme sobre arcos, cantos mais altos, cúpula cinza, frontão e a torre do relógio"""
    import marcos as MC; rg=random.Random(1912); p=p.simplify(.8); cp,cd='#ecdfb4','#fbf6e6'; H=15.5
    for a,b in MC.arestas(p):
        l=math.hypot(*(b-a))
        if l>.4:
            with MC.na_aresta(m,a,b,y+.3): MC.fachada(m,l,H,2,'ecletico',cp,cd,'#7a6a52',rg,-1.4)
    m.extrude('pedra',p.buffer(.35,join_style='mitre'),y-1,y+1.1,'#cfc5ad'); m.extrude('moldura',p.buffer(.55,join_style='mitre'),y+H+.1,y+H+.7,cd); m.extrude('parede_nova',p.buffer(.1,join_style='mitre'),y+H+.7,y+H+2.1,cp,mt='laje')
    r=p.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; ct=c.mean(0); L=[(math.hypot(*(c[(i+1)%4]-c[i])),c[i],c[(i+1)%4]) for i in range(4)]; fr=min(L,key=lambda q:math.hypot(*((q[1]+q[2])/2-frente))+(0 if q[0]>30 else 99)); md=(fr[1]+fr[2])/2; f=md-ct; f=f/math.hypot(*f); an=math.atan2(f[0],f[1])
    for q in c:
        z=q+(ct-q)/math.hypot(*(ct-q))*6
        if p.contains(Point(z)):
            with m.com(rotY(an),(z[0],y+H+2,z[1])): m.caixa('parede_nova',(0,1.4,0),(8.5,2.8,8.5),cp,faces='xXzZ'); m.torno('laje',[(5.9,0),(5.4,1.4),(3.6,2.6),(0,2.9)],(0,2.8,0),'#7d858a',4,a0=math.pi/4)
    z=ct+f*max(0,(math.hypot(*(md-ct))-12)); z=z if p.contains(Point(z)) else np.asarray(p.representative_point().coords[0])
    with m.com(rotY(an),(z[0],y+H+1.4,z[1])):
        m.torno('parede_nova',[(6.4,0),(6.4,3.0),(6.8,3.2),(6.8,3.6)],(0,0,0),cp,24); m.torno('laje',[(6.5,3.6),(6.2,5.4),(5.0,7.5),(3.0,8.9),(1.2,9.4),(1.2,10.6),(0,11.6)],(0,0,0),'#8b949a',24,duro=70)
        for q in range(8): a=q*math.pi/4; m.caixa('vidro_escuro',(math.sin(a)*6.42,1.6,math.cos(a)*6.42),(1.3,2.0,.1),'#4a5a66',a,faces='Z')
    z=ct-f*max(0,(math.hypot(*(md-ct))-6)); z=z if p.contains(Point(z)) else ct
    with m.com(rotY(an),(z[0],y,z[1])):
        m.caixa('parede_nova',(0,14.5,0),(6.4,29,6.4),cp,faces='xXzZ'); m.caixa('moldura',(0,21,0),(7.0,.5,7.0),cd); m.caixa('moldura',(0,29,0),(7.4,.7,7.4),cd); m.torno('laje',[(4.6,0),(3.4,2.4),(2.0,4.0),(1.5,4.2),(1.5,6.4),(0,10)],(0,29.3,0),'#8b949a',8,a0=math.pi/8)
        for q in range(4):
            with m.com(rotY(q*math.pi/2),(0,0,0)): m.perfil('moldura',Point(0,0).buffer(1.55,quad_segs=8),(0,25.4,3.2),(1,0,0),(0,1,0),(0,0,1),.12,'#ffffff'); m.caixa('ferro',(0,25.8,3.36),(.12,1.0,.04),'#222222'); m.caixa('ferro',(.35,25.4,3.36),(.75,.11,.04),'#222222'); m.perfil('vidro_escuro',ogiva(.7,2.6),(0,16.8,3.21),(1,0,0),(0,1,0),(0,0,1),.06,'#4a5a66')
# prédios que dá para reconhecer nas fotos de rua: (longitude, latitude) do centro no mapa -> como são
CASOS=dict(ilha={(-34.873488,-8.065872):('laminas',17),(-34.87306,-8.065677):('faixas',4,'#a9a498','#5c7a80',.55),(-34.873303,-8.062195):('faixas',11,'#eef1f2','#3f86b8',.52),(-34.872392,-8.065772):('porto',),(-34.871917,-8.064865):('porto',),(-34.871455,-8.063986):('porto',),(-34.87289,-8.066498):('porto',),(-34.871342,-8.062567):('porto',)},
 rosa_silva={(-34.896649,-8.049403):('ecletico',2,9.2,'#efbf68','#fdf4dc','telha'),(-34.9006,-8.038403):('ecletico',2,8.6,'#eec4bf','#fbf3ee','telha'),(-34.896246,-8.04953):('ecletico',2,9.4,'#b9ad9c','#f0eadd','telha'),(-34.896199,-8.049329):('torre',26,80.,'#6b5a52','#f4f1ea','laje'),(-34.900395,-8.03871):('torre',9,30.,'#f6f2ea','#cf3b3a','laje'),(-34.900229,-8.038123):('torre',19,60.,'#f7f5f0','#2f4fae','laje'),(-34.900871,-8.038121):('torre',14,45.,'#f7f5f0','#dfe3e6','laje')})
def caso(k,lo,la):
    for (a,b),v in CASOS.get(k,{}).items():
        if abs(a-lo)<4e-5 and abs(b-la)<4e-5: return v
def especial(m,v,p,y,rg):
    """desenha o prédio reconhecido e devolve a altura"""
    q=p.simplify(.9); q=q if q.geom_type=='Polygon' and len(q.exterior.coords)>3 else p; A=arestas(q)
    if v[0]=='faixas':      # faixas corridas de vidro e de parede, com brises finos
        _,nf,cp,vd,vao=v; H=3.5; m.extrude('vidro_escuro',q.buffer(-.9),y-1,y+4.2,'#3c4a50',tampa=False)
        for a,b in A:
            l=math.hypot(*(b-a)); 
            with na_aresta(m,a,b,y): [m.caixa('concreto',(x,2.1,-.5),(.6,4.2,.6),cp,faces='xXzZ') for x in np.linspace(.5,l-.5,max(2,int(l/6.5)+1))]
        for f_ in range(nf):
            y0=y+4.2+f_*H; m.extrude('concreto',q,y0,y0+H*(1-vao),cp,fundo=f_==0); m.extrude('fachada',q.buffer(-.28,join_style='mitre'),y0+H*(1-vao),y0+H,(*cor(vd),.97),tampa=False)
        yt=y+4.2+nf*H; m.extrude('concreto',q.buffer(.25,join_style='mitre'),yt,yt+1.3,cp,mt='laje',fundo=True); n_=q.buffer(-4)
        for g in partes(n_)[:1]: m.extrude('concreto',g,yt+1.3,yt+4.6,cp,mt='laje')
        return yt+1.3-y
    if v[0]=='laminas':     # torre de concreto: empenas quase cegas com janelinhas quadradas, lados em grelha
        nf=v[1]; H=nf*3.05; m.extrude('concreto',q.buffer(-.35,join_style='mitre'),y-1,y+H,'#cfc7b6',mt='laje'); L=max(math.hypot(*(b-a)) for a,b in A)
        for a,b in A:
            l=math.hypot(*(b-a))
            if l<2: continue
            with na_aresta(m,a,b,y):
                if l>L*.72:
                    k=max(3,int(l/3.3))
                    for i in range(k+1): m.caixa('concreto',(i*l/k,H/2+1.5,.05),(.35,H-3,.8),'#ddd5c2',faces='xXZ')
                    for f_ in range(1,nf): m.caixa('concreto',(l/2,f_*3.05+.55,-.02),(l,1.25,.55),'#e6dfcd',faces='YyZ'); m.quad('fachada',(0,f_*3.05+1.15,-.22),(l,f_*3.05+1.15,-.22),(l,f_*3.05+3.05,-.22),(0,f_*3.05+3.05,-.22),(.20,.27,.30,.97))
                else:
                    m.caixa('concreto',(l/2,H/2+.6,.15),(l+.7,H+1.8,1.0),'#aaa595',faces='xXYZ')
                    for f_ in range(1,nf):
                        for x in(l/2-1.6,l/2+1.6): m.caixa('vidro_escuro',(x+(.3 if f_%2 else -.3),f_*3.05+1.6,.66),(.95,.95,.06),'#2a3338',faces='Z'); m.caixa('concreto',(x+(.3 if f_%2 else -.3),f_*3.05+1.05,.70),(1.15,.10,.16),'#c4bdac',faces='YyxXZ')
        return H+1
    # armazém do porto: parede comprida, almofadas, portões e frontões curvos
    H=8.4; cp='#ded6c6'; m.extrude('parede_nova',q,y-1,y+H,cp,tampa=False)
    for a,b in A:
        l=math.hypot(*(b-a))
        if l<4: continue
        with na_aresta(m,a,b,y):
            m.caixa('moldura',(l/2,.45,.05),(l,.9,.16),'#b9b0a0',faces='YZxX'); m.caixa('moldura',(l/2,H+.12,.10),(l+.3,.34,.42),'#efe9dc',faces='YyZxX'); k=max(1,int(round(l/7.2)))
            for i in range(k+1): m.caixa('moldura',(min(l-.25,max(.25,i*l/k)),H/2,.06),(.5,H,.2),'#ebe4d6',faces='xXZ')
            for i in range(k):
                x=(i+.5)*l/k; w=l/k
                if i%4==1 and l>9: m.caixa('metal_velho',(x,2.0,.03),(min(3.6,w-1.4),4.0,.10),['#4a6a78','#7a4a38','#4f6a4f'][i//4%3],faces='ZxXY'); m.caixa('moldura',(x,4.15,.10),(min(4.1,w-1),.3,.24),'#efe9dc',faces='YyZxX')
                else:
                    c=[(x+math.cos(t)*w*.33,3.6+math.sin(t)*1.75) for t in np.linspace(math.pi/8,2*math.pi+math.pi/8,9)]
                    for (x0,y0),(x1,y1) in zip(c[:-1],c[1:]): m.tubo('moldura',[(x0,y0,.05),(x1,y1,.05)],.09,'#f3eee2',4,False)
                    m.caixa('esq_escura',(x,6.7,.03),(1.5,.85,.06),'#39434a',faces='Z')
                if i%4==1: 
                    tt=np.linspace(0,math.pi,9); P=[(x+math.cos(t)*w*.62,H+.25+math.sin(t)*1.9) for t in tt]
                    for (x0,y0),(x1,y1) in zip(P[:-1],P[1:]): m.quad('parede_nova',(x1,H,.12),(x0,H,.12),(x0,y0,.12),(x1,y1,.12),cor('#efe9dc'))
                    for (x0,y0),(x1,y1) in zip(P[:-1],P[1:]): m.tubo('moldura',[(x0,y0,.1),(x1,y1,.1)],.16,'#fbf7ee',5,False)
    telhado(m,q,y+H,'#8f9396',.2,.26,'laje'); return H+1
def arborizada(G):
    """árvores de calçada, atrás da grade, onde cabe o tronco"""
    C,NR,hw,CALC,n,livre,ruas,terra,inst,BASE=[G[q] for q in('C','NR','hw','CALC','n','livre','ruas','terra','inst','BASE')]; rg=random.Random(21); k=0; T=dict(rosa_silva=['mangueira','arvore','arvore','mangueira'],treze_maio=['arvore'],ilha=['arvore','arvore','coqueiro'],jaqueira=['mangueira','arvore','arvore'],casa_forte=['mangueira','arvore','mangueira'],derby=['arvore','arvore','imperial'],bairro_novo=['arvore','coqueiro','arvore']).get(G['k']); ja=[(q[1],q[2]) for q in inst if q[0] in('arvore','mangueira','imperial','coqueiro')]
    for s in(-1,1):
        i=6
        while i<n-6:
            i+=1; p=C[i]+NR[i]*s*(hw[i]+CALC+rg.uniform(1.0,1.5)); P=Point(p)
            if G['tr'].query(p)[0]<hw[i]+CALC+.8 or not livre(p,.75) or ruas.contains(P) or G['agua'].distance(P)<2 or not terra.contains(P) or not G['naponte'][i]==0 or G['visao'].contains(P) or any(math.hypot(p[0]-a,p[1]-b)<8.5 for a,b in ja): continue
            t_=rg.choice(T); inst.append([t_,float(p[0]),float(p[1]),BASE,rg.uniform(.85,1.15),rg.uniform(0,6.28)]); ja.append(tuple(p)); k+=1; i+=rg.randint(3,9 if G['k']=='rosa_silva' or G['k']=='casa_forte' else 16)
    print('árvores de calçada',k,flush=True)
def arvoredo(G,area,passo,ate,tipos,sem,esc=(.8,1.25),max_=900):
    """fecha um parque de árvores grandes, como nas fotos: grade solta de copas que se encostam, fora das alamedas e da rua"""
    inst,tr,livre,ruas,ALA,H=[G[q] for q in('inst','tr','livre','ruas','ALA','H')]; rg=random.Random(sem); k=0; ja=[(q[1],q[2]) for q in inst if q[0] in('arvore','mangueira','imperial','coqueiro','baoba')]
    for q in partes(area):
        x0,z0,x1,z1=q.bounds
        for x in np.arange(x0,x1,passo):
            for z in np.arange(z0,z1,passo):
                p=(x+rg.uniform(-.34,.34)*passo,z+rg.uniform(-.34,.34)*passo); P=Point(p); d,i=tr.query(p)
                if d>ate or d<G['hw'][i]+G['CALC']+2.6 or k>=max_ or not q.contains(P) or not livre(p,1.1) or ruas.contains(P) or ALA.distance(P)<1.1 or any(math.hypot(p[0]-a,p[1]-b)<passo*.62 for a,b in ja): continue
                if G['visao'].contains(P): continue
                t_=rg.choice(tipos); inst.append([t_,float(p[0]),float(p[1]),float(H(*p)) if not G['RE'] else G['BASE'],rg.uniform(*esc)*(.8 if t_=='imperial' else 1),rg.uniform(0,6.28)]); ja.append(p); k+=1
    print('arvoredo',k,flush=True)
def gradil_parque(G,ar):
    """a grade azul em volta do Parque 13 de Maio, atrás da calçada; do lado da João de Barros os mourões são coloridos, como nas fotos"""
    m,ruas,ALA,BASE,C,NR,hw,CALC,n=[G[q] for q in('m','ruas','ALA','BASE','C','NR','hw','CALC','n')]; k=0; arb=ar.buffer(4)
    for s in(-1,1):
        P=[C[i%n]+NR[i%n]*s*(hw[i%n]+CALC+4.4) for i in range(0,n+2,2)]
        for i,(A,B) in enumerate(zip(P[:-1],P[1:])):
            l=LineString([A,B])
            if l.length<.8 or l.length>7 or not arb.contains(l) or l.intersects(ruas) or l.distance(ALA)<.4 or not G['livre'](tuple((A+B)/2),.3): continue
            _grade(m,A,B,BASE,k*3,'#1f63b5','#b9ab95')
            if 230<i*4<470: c=['#3f9f4a','#e87a2a','#1f63b5','#d9c23a'][k%4]; m.caixa('parede_nova',(A[0],BASE+1.25,A[1]),(.34,2.5,.34),c,math.atan2(-(B-A)[1],(B-A)[0]),faces='xXzZY')
            k+=1
    print('gradil',k,flush=True)
