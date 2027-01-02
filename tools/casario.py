"""Casario levantado casa por casa. Cada linha da tabela é uma fachada medida em fotos de rua: largura, altura, cores, cada porta e janela no lugar.
Formato (uma casa por linha, medidas em metros, s = metro da pista, alturas contadas a partir da rua em frente ao ponto lido):
  lado s0 s1 tipo campo=valor …  | vão ; vão ; …  | extra ; extra ; …
muro: nivel=1 deixa o alto na horizontal; gradil=altura põe grade de ferro em cima, e com tubos=2, guarda-corpo de canos. ab=x0,z0,x1,z1 põe a fachada nas duas pontas do mapa (e aí o s de cada vão conta da ponta esquerda). casa: recuo=metros atrás da linha, cim=cor da cimalha, gs=cor do ferro das sacadas, laje=1 põe terraço no lugar do telhado. solto=1: linha a mais, fora da conta de buracos e sobras (as paredes que dão para uma rua do lado)
tipo: casa, muro, vao (abertura: rua, praça ou vista), marco (prédio com modelo próprio, em nome=), coisa (árvore, banco, barraca…, em nome=)
vão: T s largura y0 y1 [arco] [folha] [marcas]
  T: P porta, J janela, V porta de sacada, G garagem, O óculo, N nicho (vão cego)
  arco: r reto, a abatido, c pleno, o ogiva, h ferradura.  folha: m almofada, v veneziana, g vidro, x vidro com grade, f grade de ferro, e enrolar, t tábuas, n nada
  marcas: s sacada de ferro, b bandeira, c cornija em cima, p frontãozinho, - sem moldura, fc=cor da moldura, fo=cor da folha, gr=cor da grade"""
import math, re, numpy as np, shapely, shapely.affinity, shapely.ops
from shapely.geometry import Polygon, box, Point, LineString
from malha import *
MO='moldura'; X,Y,Z=(1,0,0),(0,1,0),(0,0,1)
ARCOS='racoh'; FOLHAS='mvgxfetn'
MATS=dict(tijolo='pedra')      # nome na tabela -> material, quando muda
def hexa(s): return s if s.startswith('#') else '#'+s
def le(linha):
    """uma linha da tabela -> dicionário"""
    P=[q.strip() for q in linha.split('|')]; c=P[0].split(); d=dict(lado=c[0],s0=float(c[1]),s1=float(c[2]),tipo=c[3],vaos=[],extras=[],linha=linha)
    assert d['lado'] in 'de' and d['s1']>d['s0'] and d['tipo'] in('casa','muro','vao','marco','coisa'),linha
    for q in c[4:]: k,v=q.split('=',1); d[k]=v
    for q in (P[1].split(';') if len(P)>1 else []):
        t=q.split()
        if not t: continue
        v=dict(t=t[0],s=float(t[1]),w=float(t[2]),y0=float(t[3]),y1=float(t[4]),arco='r',folha=dict(P='m',J='v',V='m',G='e',O='n',N='n')[t[0]],m=set())
        for r in t[5:]:
            if '=' in r: k,w=r.split('=',1); v[k]=w
            elif r=='-': v['m'].add('-')
            elif len(r)==1 and r in ARCOS and r!='r' and v['arco']=='r' and r!='c': v['arco']=r
            elif r in('ac','cc'): v['arco']='c'
            elif r=='r': pass
            elif len(r)==1 and r in FOLHAS: v['folha']=r
            elif len(r)==1: v['m'].add(r)
            else: raise ValueError('marca desconhecida %r em %s'%(r,linha))
        assert v['y1']>v['y0'] and .15<v['w']<9,linha
        d['vaos'].append(v)
    for q in (P[2].split(';') if len(P)>2 else []):
        if q.split(): d['extras'].append(q.split())
    return d
def tabela(arq): return [le(l) for l in open(arq,encoding='utf8') if l.strip() and not l.startswith('#')]
def contorno(t,w,a,b,n=8):
    """contorno do vão, centrado em x=0"""
    h=w/2
    if t=='r': return [(-h,a),(h,a),(h,b),(-h,b)]
    if t=='a': f=min(.17*w,(b-a)*.4); R=(h*h+f*f)/(2*f); q=math.asin(h/R); arc=[(R*math.sin(u),b-R+R*math.cos(u)) for u in np.linspace(q,-q,n+1)]
    elif t=='c': f=min(h,(b-a)*.6); arc=[(h*math.cos(u),b-f+f*math.sin(u)) for u in np.linspace(0,math.pi,n+3)]
    elif t=='o': f=min(.9*w,(b-a)*.6); q=[(-h+w*math.cos(u),f*math.sin(u)/math.sin(math.pi/3)) for u in np.linspace(0,math.pi/3,n//2+2)]; arc=[(x,b-f+y) for x,y in q]+[(-x,b-f+y) for x,y in q[::-1][1:]]
    elif t=='h': r=w*.60; q=math.acos(h/r); arc=[(r*math.cos(u),b-r+r*math.sin(u)) for u in np.linspace(-q,math.pi+q,n+6)]
    return [(-h,a),(h,a)]+arc
def folha(m,poly,z,col,alfa,px,py):
    """pano de porta ou janela no formato do vão; alfa escolhe o desenho no material: 1 almofadas, .35 veneziana, .75 enrolar, 0 vidro"""
    t=triang(poly)
    if len(t)==0: return
    x0,y0,x1,y1=poly.bounds; q=t[:,::-1].reshape(-1,2); P=np.c_[q,np.full(len(q),z)]; uv=np.c_[(q[:,0]-x0)/max(x1-x0,1e-3)*px,(y1-q[:,1])/max(y1-y0,1e-3)*py]
    m.add('esquadria',P,np.tile([0,0,1.],(len(P),1)),uv,np.array([*cor(col),alfa]),np.arange(len(P)))
def anel(m,mat,poly,e,z,p,col,fora=True,corta=None):
    """moldura que acompanha o contorno; `corta` tira a peça de baixo das portas"""
    r=poly.buffer(e,join_style='mitre',mitre_limit=2.2).difference(poly) if fora else poly.difference(poly.buffer(-e,join_style='mitre',mitre_limit=2.2))
    if corta is not None: r=r.difference(box(-99,-99,99,corta))
    m.perfil(mat,r,(0,0,z),X,Y,Z,p,col)
CIM=[(0,0),(.05,0),(.05,.05),(.08,.09),(.15,.115),(.15,.17),(.20,.20),(.245,.265),(.245,.315),(0,.34)]      # perfil da cimalha (z, y)
def rasas(m,a,b,linhas,col,fr,passo=3.5,w=1.05,margem=1.5,alfa=.35,e=.12,mat=MO,fora=()):
    """janelas rasas por cima de uma parede pronta (plano z=0, de x=a até x=b), para os lados que nenhuma foto mostra: é estimativa. linhas=[(peitoril, verga)]; fora=[(x0,x1)] são trechos sem janela"""
    L=b-a-2*margem; n=max(1,int(L/passo+1e-6)+1); c=(a+b)/2
    for i in range(n):
        x=c+(i-(n-1)/2)*passo
        if any(u-w/2<x<v+w/2 for u,v in fora): continue
        for y0,y1 in linhas:
            m.add('esquadria',[(x-w/2,y0,.03),(x+w/2,y0,.03),(x+w/2,y1,.03),(x-w/2,y1,.03)],[(0,0,1)]*4,[(0,2 if y1-y0>1.5 else 1),(2,2 if y1-y0>1.5 else 1),(2,0),(0,0)],np.array([*cor(col),alfa]),[0,1,2,0,2,3])
            for s in(-1,1): m.caixa(mat,(x+s*(w+e)/2,(y0+y1)/2,.035),(e,y1-y0,.09),fr,faces='xXZ')
            m.caixa(mat,(x,y1+e*.6,.045),(w+e*2.4,e*1.2,.12),fr,faces='xXYyZ'); m.caixa(mat,(x,y0-.05,.06),(w+e*2.4,.1,.15),fr,faces='xXYyZ')
def cimalha(m,x0,x1,y,col,k=1.0,z=0.,mat=MO,perf=CIM,pontas=True):
    P=[(z+a*k,y+b*k) for a,b in perf]
    for (za,ya),(zb,yb) in zip(P,P[1:]): m.quad(mat,(x0,ya,za),(x1,ya,za),(x1,yb,zb),(x0,yb,zb),col)
    if pontas:
        t=triang(Polygon([(a-z,b) for a,b in P]).buffer(0)).reshape(-1,2)
        for x,s in((x0,-1),(x1,1)): Q=np.c_[np.full(len(t),x),t[:,1],t[:,0]+z].reshape(-1,3,3); m.tris(mat,Q if s<0 else Q[:,::-1],col)
def barras(m,x0,x1,y0,y1,z,col,passo=.115,esp=.018,trav=(.0,.5,1.),mat='ferro',poly=None):
    """grade de ferro de verdade: barras verticais e travessas; com poly, as barras param no arco"""
    n=max(2,int(round((x1-x0)/passo)))
    for i in range(1,n):
        x=x0+(x1-x0)*i/n; t=y1
        if poly is not None:
            g=LineString([(x,y0),(x,y1+1)]).intersection(poly)
            if g.is_empty: continue
            t=g.bounds[3]
        m.caixa(mat,(x,(y0+t)/2,z),(esp,t-y0,esp),col,faces='xXZ')
    for k in trav:
        y=y0+(y1-y0)*k; a,b=x0,x1
        if poly is not None:
            g=LineString([(x0-1,y-.02 if k==1 else y+.001),(x1+1,y-.02 if k==1 else y+.001)]).intersection(poly)
            if g.is_empty: continue
            a,b=g.bounds[0],g.bounds[2]
        m.caixa(mat,((a+b)/2,y,z),(b-a,esp*1.5,esp*1.3),col,faces='YyZ')
def balaustres(m,x0,x1,y,h,z,col,passo=.24):
    n=max(1,int((x1-x0)/passo)); r=.055
    for i in range(n): m.torno(MO,[(r*.8,0),(r*.8,h*.10),(r*.5,h*.16),(r*1.25,h*.40),(r*.45,h*.76),(r*.8,h*.86),(r*.8,h)],(x0+(i+.5)*(x1-x0)/n,y,z),col,6)
def sacada_ferro(m,xc,y,w,col,ferro='#20262b',prof=.62,h=1.0,pedra=MO):
    """laje com cimalha, dois cachorros e guarda-corpo de ferro com barriga"""
    m.caixa(pedra,(xc,y-.07,prof/2),(w,.13,prof),col,faces='xXYyZ'); m.caixa(pedra,(xc,y-.16,prof*.46),(w-.10,.07,prof*.9),col,faces='xXyZ')
    for s in(-1,1): m.perfil(pedra,Polygon([(0,0),(.40,0),(.34,-.12),(.13,-.20),(.08,-.36),(0,-.40)]),(xc+s*(w/2-.22)-.07,y-.19,0),Z,Y,X,.14,col)
    b=lambda a,c,e=.03:m.tubo('ferro',[a,c],e,ferro,5,False)
    z=prof-.05; x0,x1=xc-w/2+.04,xc+w/2-.04
    for yy,e in((h,.024),(.09,.016),(h-.14,.013)): b((x0,y+yy,z),(x1,y+yy,z),e); b((x0,y+yy,0),(x0,y+yy,z),e); b((x1,y+yy,0),(x1,y+yy,z),e)
    n=max(3,int((x1-x0)/.125))
    for i in range(n+1): x=x0+(x1-x0)*i/n; m.caixa('ferro',(x,y+h/2,z),(.017,h,.017),ferro,faces='xXZz')
    for x in(x0,x1):
        for i in range(1,4): m.caixa('ferro',(x,y+h/2,z*i/4),(.017,h,.017),ferro,faces='xXZz')
def telhas_borda(m,x0,x1,y,z,col,prof=.34,passo=.205,cai=.17):
    """a ponta das telhas de capa e canal, uma a uma, na beira do telhado"""
    n=max(2,int((x1-x0)/passo)); k=6; u=np.arange(n*k+1)/k; xs=x0+(x1-x0)*u/n; f=np.abs(np.cos(math.pi*u)); on=.075*f
    a=np.c_[xs,y+on,np.full(len(xs),z)]; b=np.c_[xs,y+on+cai,np.full(len(xs),z-prof)]; m.grade('telha',np.stack([a,b]),col,uv=np.stack([np.c_[xs,np.zeros(len(xs))],np.c_[xs,np.full(len(xs),-prof)]]))
    c=np.c_[xs,y+on-.03,np.full(len(xs),z)]; m.grade('telha',np.stack([c,a]),cor(col,.72),uv=np.stack([np.c_[xs,np.zeros(len(xs))],np.c_[xs,np.full(len(xs),-.03)]]))
def aguas(m,L,H,D,col,frente=.0,tras=.35,incl=.46,lado=.0,cume=None):
    """telhado de duas águas com a cumeeira paralela à rua; frente = quanto avança sobre a calçada"""
    c=D*.48 if cume is None else cume; hc=H+(c)*incl; yf=H-frente*incl; yt=hc-(D-c+tras)*incl; hp=math.hypot(1,incl); a,b=-lado,L+lado
    m.quad('telha',(a,yf,frente),(b,yf,frente),(b,hc,-c),(a,hc,-c),col,[(a,(frente+c)*hp),(b,(frente+c)*hp),(b,0),(a,0)])
    m.quad('telha',(b,yt,-D-tras),(a,yt,-D-tras),(a,hc,-c),(b,hc,-c),col,[(-b,(D-c+tras)*hp),(-a,(D-c+tras)*hp),(-a,0),(-b,0)])
    m.tubo('telha',[(a,hc+.02,-c),(b,hc+.02,-c)],.12,cor(col,.92),6,True)
    if frente>.05: m.quad('madeira',(b,yf-.04,frente-.02),(a,yf-.04,frente-.02),(a,H-.04,0),(b,H-.04,0),'#7a5a40')
    return hc,c
def oitoes(m,L,H,hc,c,D,yb,col,esq=True,dir=True):
    """paredes dos lados e do fundo, com a empena do telhado"""
    F=[(0,yb),(0,H),(-c,hc-.06),(-D,H),(-D,yb)]; t=triang(Polygon(F))
    for x,s,on in((0,-1,esq),(L,1,dir)):
        if not on: continue
        q=t.reshape(-1,2); P=np.c_[np.full(len(q),x),q[:,1],q[:,0]].reshape(-1,3,3); uv=np.stack([q[:,0]*s,-q[:,1]],-1).reshape(-1,3,2)
        n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0])[:,0]; troca=n*s<0; P[troca]=P[troca][:,::-1]; uv[troca]=uv[troca][:,::-1]; m.tris('parede',P,col,uv)
    m.quad('parede',(L,yb,-D),(0,yb,-D),(0,H,-D),(L,H,-D),col,[(0,-yb),(L,-yb),(L,-H),(0,-H)])
def degrau(m,x0,x1,yr,yp,col='#b9ad98',prof=.30):
    """soleira e degraus entre a calçada e a porta"""
    n=min(4,max(1,math.ceil((yp-yr)/.19))) if yp-yr>.10 else 0
    for i in range(n): h=yp-(i)*(yp-yr)/n; m.caixa('cimento',((x0+x1)/2,(h+yr)/2-.25,prof*(i+.5)-.0),(x1-x0+.16+i*.1,h-yr+.5,prof),col,faces='xXYZ')
def topo_poly(t,L,h,cx=None):
    """contorno da platibanda, com a base em y=0; cx = onde fica o enfeite do meio"""
    M=L/2 if cx is None else min(max(cx,L*.2),L*.8)
    if t in('reta','balaustre'): return Polygon([(0,0),(L,0),(L,h),(0,h)])
    if t=='curva': a=min(L*.27,M-.15,L-M-.15); q=[(M+a*math.cos(u),h*.55+h*.45*math.sin(u)) for u in np.linspace(0,math.pi,15)]; return Polygon([(0,0),(L,0),(L,h*.55)]+q+[(0,h*.55)])
    if t=='onda': return Polygon([(0,0),(L,0),(L,h)]+[(L*(1-u),h*(.62+.38*abs(math.cos(math.pi*u))**1.6)) for u in np.linspace(.04,.96,23)]+[(0,h)])
    if t=='degraus': return Polygon([(0,0),(L,0),(L,h*.35),(L*.80,h*.35),(L*.80,h*.68),(L*.64,h*.68),(L*.64,h),(L*.36,h),(L*.36,h*.68),(L*.20,h*.68),(L*.20,h*.35),(0,h*.35)])
    if t=='frontao': return Polygon([(0,0),(L,0),(L/2,h)])
    if t=='centro': w=min(L*.24,1.5,M-.12,L-M-.12); return Polygon([(0,0),(L,0),(L,h*.52),(M+w,h*.52),(M+w,h*.66)]+[(M+w*.92*math.cos(u),h*.66+h*.34*math.sin(u)) for u in np.linspace(0,math.pi,11)]+[(M-w,h*.66),(M-w,h*.52),(0,h*.52)]).buffer(0)
    if t=='volutas': a=L/2; u=np.linspace(0,1,12); e=[(a*(1-.45*k-.10*math.sin(k*math.pi*2)),h*.60*k**1.25) for k in u]+[(a*.45*math.cos(k*math.pi/2)**.8,h*(.60+.40*math.sin(k*math.pi/2))) for k in u[1:]]; return Polygon([(a+x,y) for x,y in e]+[(a-x,y) for x,y in e[::-1]]).buffer(0)
    raise ValueError('topo desconhecido: '+t)
def pinha(m,x,y,z,col,k=1.0): m.torno(MO,[(.13*k,0),(.13*k,.08*k),(.07*k,.12*k),(.05*k,.17*k),(.15*k,.32*k),(.13*k,.46*k),(.05*k,.58*k),(0,.66*k)],(x,y,z),col,8)
def num(d,k,p): v=d.get(k); return p if v is None else float(v)
def casa(m,d,L,rua,XS,rng,yb=-3.0,viz=(True,True)):
    """ergue uma linha da tabela. Plano local: x da esquerda para a direita de quem olha a fachada, y=0 na rua em frente ao meio da casa, z para a rua.
    rua=(altura da calçada em x=0, em x=L); XS(s) -> (x, altura da rua em s); yb = até onde a parede desce; viz = o lado aparece?"""
    p=num(d,'p',0.); cw=hexa(d.get('cor','e9e2d2')); fr=hexa(d.get('fri','f4f1e8')); fo=hexa(d.get('fol','5a4636')); mat=MATS.get(d.get('mat','parede'),d.get('mat','parede')); r=lambda x:rua[0]+(rua[1]-rua[0])*x/L; incl=(rua[1]-rua[0])/L
    H=num(d,'h',5.)-p; D=num(d,'fundo',9.5); tp=(d.get('top','beiral')+'::').split(':'); tt=tp[0]; ht=float(tp[1] or dict(beiral=1).get(tt,.8)); telha=hexa(d.get('telha','f3dccb')); E=.26
    # ---- vãos: do metro da pista para o plano da fachada; as vergas do mesmo andar ficam na mesma linha
    V=[]
    for v in d['vaos']: x,yr=XS(v['s']); q=dict(v,x=min(max(x,v['w']/2+.12),L-v['w']/2-.12),y0=v['y0']-p+yr,y1=v['y1']-p+yr); V.append(q)
    for g in('y1','y0'):
        for v in V:
            if g=='y0' and v['t'] in 'PG': continue
            par=[w[g] for w in V if abs(w[g]-v[g])<.24 and w['t']!='O' and (g=='y1' or w['t'] not in 'PG')]
            if v['t']!='O' and par: v['_'+g]=float(np.median(par))
        for v in V: v[g]=v.pop('_'+g,v[g])
    for v in V:
        if v['t']=='P' and v['y0']-r(v['x'])<.75: v['y0']=max(r(v['x']-v['w']/2),r(v['x']+v['w']/2))+.12
        if v['t']=='G' and v['y0']-r(v['x'])<.9: v['y0']=r(v['x'])+.04
        v['y1']=min(max(v['y1'],v['y0']+.3),H-.10 if tt!='empena' else H+9); v['c']=Polygon([(x+v['x'],y) for x,y in contorno(v['arco'],v['w'],v['y0'],v['y1'])]).buffer(0)
    # ---- parede da frente, com os vãos recortados
    if tt=='empena': W=Polygon([(0,yb),(L,yb),(L,H),(L/2,H+ht),(0,H)])
    else: W=box(0,yb,L,H)
    furos=[v['c'] for v in V if v['t']!='N']; w=W
    if furos: w=w.difference(shapely.union_all(furos))
    m.perfil(mat,w,(0,0,-E),X,Y,Z,E,cw)
    if furos: q=[v['c'].bounds for v in V if v['t']!='N']; x0,y0,x1,y1=min(b[0] for b in q)-.2,min(b[1] for b in q)-.1,max(b[2] for b in q)+.2,min(H,max(b[3] for b in q)+.3); m.quad('parede',(x0,y0,-.95),(x1,y0,-.95),(x1,y1,-.95),(x0,y1,-.95),'#1d1b19')      # fundo escuro: de longe o jogo esconde as folhas, e sem ele se veria o céu pela janela
    # ---- barra da base, acompanhando a ladeira, interrompida nas portas
    if d.get('bas','-')!='-':
        b=(d['bas']+':').split(':'); hb=float(b[1] or .55); q=Polygon([(0,r(0)-.4),(L,r(L)-.4),(L,r(L)+hb),(0,r(0)+hb)])
        for v in V:
            if v['y0']<r(v['x'])+hb: q=q.difference(v['c'].buffer(.16 if '-' not in v['m'] else .01,join_style='mitre'))
        m.perfil(MO,q,(0,0,-.01),X,Y,Z,.045,hexa(b[0]))
    ph=H-(.0 if tt=='beiral' else .02)
    if d.get('pil','0')!='0':
        lp=float(d['pil']) if float(d['pil'])<1 else .30
        for x in(lp/2,L-lp/2): m.perfil(MO,Polygon([(x-lp/2,r(x)-.4),(x+lp/2,r(x)-.4),(x+lp/2,ph),(x-lp/2,ph)]),(0,0,-.01),X,Y,Z,.075,fr); m.caixa(MO,(x,ph-.16,.05),(lp+.08,.12,.12),fr,faces='xXYyZ')
    # ---- portas e janelas
    gs=hexa(d.get('gs','20262b'))
    for v in V:
        x,a,b,w=v['x'],v['y0'],v['y1'],v['w']; c=v['c']; k=v['t']; cf=hexa(v.get('fc',d.get('fri','f4f1e8'))); lf=hexa(v.get('fo',d.get('fol','5a4636'))); gr=hexa(v.get('gr',d.get('gra','23272b'))); porta=k in 'PGV'; f=v['folha']; z=-.17; em=.13 if k!='G' else .16
        if k=='O': anel(m,MO,c,.09,-.01,.06,cf); folha(m,c,-.20,'#171411',0.,1,1); barras(m,x-w/2,x+w/2,a,b,-.10,cf,.12,.02,(.5,),MO,c); continue
        if '-' not in v['m']:
            anel(m,MO,c,em,-.01,.065,cf,corta=a if porta else None); anel(m,MO,c,.035,-.01,.095,cf,corta=a if porta else None)
            if k=='J': m.caixa(MO,(x,a-em*.55,.055),(w+em*2+.10,em*.75,.15),cor(cf,.97),faces='xXYyZ')
            if 'c' in v['m']: cimalha(m,x-w/2-em-.10,x+w/2+em+.10,b+em+.04,cf,.55)
            if 'p' in v['m']: q=Polygon([(-w/2-em-.12,0),(w/2+em+.12,0),(0,.42+.10*w)]); m.perfil(MO,q.difference(q.buffer(-.09)),(x,b+em+.05,-.01),X,Y,Z,.11,cf); m.perfil(MO,q,(x,b+em+.05,-.01),X,Y,Z,.045,cw)
        if k=='N': m.perfil(MO,c,(0,0,-.01),X,Y,Z,.02,lf); continue
        if k=='P' and r(x)<a-.02: degrau(m,x-w/2,x+w/2,min(r(x-w/2),r(x+w/2)),a)
        cj=c; yb_=b
        if 'b' in v['m'] and b-a>1.7:      # bandeira: vidro em cima, com raios de madeira
            hb=max(.42,min(.62,(b-a)*.2)) if v['arco'] in 'ra' else w*.5; yt=b-hb; ban=c.intersection(box(-99,yt,99,99)); cj=c.intersection(box(-99,-99,99,yt)); folha(m,ban,z-.02,'#d8d2c4',0.,1,1); m.caixa('madeira',(x,yt,z+.03),(w,.07,.08),lf,faces='YyZ'); yb_=yt
            for q in(-.25,0.,.25): m.tubo('madeira',[(x,yt,z+.02),(x+q*w*1.4,b-.03-abs(q)*hb*.5,z+.02)],.016,lf,4,False)
        cont=f in 'mvgxt'
        if cont: anel(m,'madeira',c,.055,z-.01,.07,cor(lf,.92),False,None if k=='J' else a+.001)
        if f=='m': folha(m,cj,z,lf,1.,2 if w>.82 else 1,4 if yb_-a>1.9 else 2)
        elif f=='v': folha(m,cj,z,lf,.35,2 if w>.72 else 1,2 if yb_-a>1.5 else 1)
        elif f=='t':
            folha(m,cj,z,lf,1.,max(2,round(w/.17)),1)
        elif f=='e': folha(m,cj,z+.02,lf,.75,w,yb_-a)
        elif f in 'gx': folha(m,cj,z-.01,lf,0.,2 if w>.7 else 1,3 if yb_-a>1.5 else 2)
        elif f=='f': folha(m,cj,z-.55,'#15130f',0.,1,1)
        if cont and w>.72 and f!='t': m.caixa('madeira',(x,(a+yb_)/2,z+.025),(.055,yb_-a,.05),cor(lf,.95),faces='xXZ')
        if f in 'xf': barras(m,x-w/2,x+w/2,a+.02,b-.02,-.07 if f=='x' else -.10,gr,.12 if f=='x' else .13,.02,(0.,.33,.67,1.) if f=='f' else (0.,.5,1.),poly=c)
        if 's' in v['m']: sacada_ferro(m,x,a-.02,min(w+.62,L),fr if mat!='pedra' else '#b8a888',gs)
    # ---- faixas, medalhões e outros enfeites
    for q in d['extras']: extra(m,q,d,L,H,p,r,XS,fr,cw,fo)
    # ---- coroamento e telhado
    lat=hexa(d.get('lat','')) if d.get('lat') else tuple(.35*a+.65*b for a,b in zip(cor(cw),(.86,.83,.76)))
    if tt=='beiral':
        n=int(ht)
        if n>=2:      # beira-seveira: fiadas de telha saindo da parede
            for i in range(n-1): telhas_borda(m,0,L,H-.19+i*.13,.12+i*.11,cor(telha,.98),.12+i*.11,cai=.02); m.caixa(MO,(L/2,H-.11+i*.13,.05+i*.055),(L,.05,.10+i*.11),cor(fr,.96),faces='yYZ')
        else: cimalha(m,0,L,H-.30,fr,.88)
        av=.44; hc,c=aguas(m,L,H+.12,D,telha,av); telhas_borda(m,0,L,H+.12-av*.46+.0,av+.05,telha); oitoes(m,L,H+.10,hc,c,D,yb,lat,*viz)
    elif tt=='empena':
        hc=H+ht; D2=D; t=[(0,H,L/2,hc,-1),(L/2,hc,L,H,1)]; b_=.22
        for xa,ya,xb,yb2,s in t:
            k=(yb2-ya)/(xb-xa); xo,yo=(xa-b_,ya-b_*k) if s<0 else (xb+b_,yb2+b_*k); xi,yi=(xb,yb2) if s<0 else (xa,ya); A,B=((xo,yo),(xi,yi)) if s<0 else ((xi,yi),(xo,yo)); lg=math.hypot(xi-xo,yi-yo)
            u=[(0,0 if s>0 else lg),(0,lg if s>0 else 0),(D2+.3,lg if s>0 else 0),(D2+.3,0 if s>0 else lg)]; m.quad('telha',(A[0],A[1]+.08,.24),(B[0],B[1]+.08,.24),(B[0],B[1]+.08,-D2),(A[0],A[1]+.08,-D2),telha,u)
            m.quad('telha',(A[0],A[1]-.04,.24),(B[0],B[1]-.04,.24),(B[0],B[1]+.09,.24),(A[0],A[1]+.09,.24),cor(telha,.78))
        m.tubo('telha',[(L/2,hc+.10,.24),(L/2,hc+.10,-D2)],.12,cor(telha,.92),6); oitoes(m,L,H,H,D/2,D,yb,lat,*viz)
        m.perfil('parede',Polygon([(0,H),(L,H),(L/2,hc)]),(0,0,-D-.02),X,Y,(0,0,1),.02,lat)
    else:
        cimalha(m,0,L,H-.02,hexa(d['cim']) if d.get('cim') else fr); T=topo_poly(tt,L,ht,XS(float(d['topc']))[0] if d.get('topc') else None); y0=H+.30
        if tt=='balaustre':
            m.caixa(MO,(L/2,y0+.06,-.10),(L,.12,.24),fr,faces='xXYzZ'); np_=max(2,int(round(L/2.4))+1); xs=np.linspace(.16,L-.16,np_)
            for x in xs: m.caixa('parede',(x,y0+ht/2,-.10),(.30,ht,.26),cw,faces='xXYzZ')
            for a_,b_ in zip(xs,xs[1:]): balaustres(m,a_+.16,b_-.16,y0+.12,ht-.24,-.10,fr)
            m.caixa(MO,(L/2,y0+ht-.05,-.10),(L+.06,.11,.32),fr,faces='xXYyzZ')
        else:
            m.perfil('parede' if mat in('parede','azulejo') else mat,T,(0,y0,-.22),X,Y,Z,.22,cw); cp=T.buffer(.075,join_style='mitre',mitre_limit=1.6).difference(T).difference(box(-9,-9,L+9,.02)).intersection(box(-.08,-1,L+.08,99)); m.perfil(MO,cp,(0,y0-.01,-.25),X,Y,Z,.33,fr)
            i_=T.buffer(-.16,join_style='mitre')
            if d.get('alm','1')!='0' and ht>.45:      # painéis em relevo na platibanda
                n=max(1,int(round(L/2.6))) if tt in('reta','onda') else 1
                for i in range(n):
                    q=i_.intersection(box(L*i/n+.10,0,L*(i+1)/n-.10,99))
                    for q in partes(q):
                        if q.area>.12: anel(m,MO,shapely.affinity.translate(q,0,y0),.045,-.005,.03,fr,False)
        if d.get('pin','0')!='0':
            for x in(.16,L-.16): pinha(m,x,y0+(ht if tt in('reta','onda','balaustre') else T.intersection(LineString([(x,-1),(x,99)])).bounds[3])+.06,-.10,fr,float(d['pin']) if float(d['pin'])>.3 else 1.)
        if d.get('laje'): m.quad('cimento',(0,H+.04,0),(L,H+.04,0),(L,H+.04,-D),(0,H+.04,-D),'#a39c8c'); oitoes(m,L,H+.32,H+.38,D/2,D,yb,lat,*viz)      # terraço no lugar do telhado
        else: hc,c=aguas(m,L-.1,H-.05,D,telha,-.22); oitoes(m,L,H+.02,hc,c,D,yb,lat,*viz)
        for x,s in((0,-1),(L,1)):      # lados da platibanda
            if viz[0 if s<0 else 1]:
                hs=T.intersection(LineString([(max(.01,min(L-.01,x)),-1),(max(.01,min(L-.01,x)),99)])).bounds
                hs=(hs[3] if len(hs)==4 and hs[3]==hs[3] else 0)+.32
                a_=[(x,H,-.24),(x,H,.0),(x,H+hs,.0),(x,H+hs,-.24)]; m.quad('parede',*(a_ if s<0 else a_[::-1]),cw)
    if d.get('lamb'):      # lambrequim: renda de madeira na beira do telhado
        lc=hexa(d['lamb']); n=max(3,int(L/.32)); q=shapely.union_all([box(0,-.12,L,0)]+[Point((i+.5)*L/n,-.12).buffer(L/n*.48,8).difference(Point((i+.5)*L/n,-.13).buffer(L/n*.2,6)) for i in range(n)]); m.perfil('madeira',q,(0,H-.06,.46),X,Y,Z,.025,lc)
    k=rng.random(); em=lambda x,y:H+ht*(1-abs(2*x/L-1)) if tt=='empena' else y      # em telhado de empena a cumeeira vai da frente para o fundo
    if k<.16:      # caixa d'água azul no telhado
        x=L*(.3+.4*rng.random())
        if D>4.5: m.torno('plastico',[(.52,-.3),(.52,0),(.60,.55),(.60,.62),(.45,.70),(0,.74)],(x,em(x,H+D*.16),-D*.38),'#2f6fb0',12)
    elif k<.34: x=L*(.2+.6*rng.random()); antena(m,x,em(x,H+D*.40*.46),-D*.36)
def antena(m,x,y,z):
    m.tubo('ferro',[(x,y-.6,z),(x,y+1.5,z)],.018,'#8b8d8f',5); m.tubo('ferro',[(x-.55,y+1.35,z),(x+.55,y+1.35,z)],.010,'#9a9c9e',4)
    for i in range(7): q=x-.5+i/6; m.tubo('ferro',[(q,y+1.35,z-.30+.02*i),(q,y+1.35,z+.30-.02*i)],.007,'#9a9c9e',4,False)
def extra(m,q,d,L,H,p,r,XS,fr,cw,fo):
    """faixa y esp cor · medalhao s y raio · lampiao s y · placa s larg y alt cor · toldo s larg y prof cor · tubo s · numero s y · sacada s larg y tipo(ferro|balaustre|alv) prof · pil s larg cor · caixa s y · azulejo s larg y0 y1 · marquise s larg y prof · loja s larg y0 y1 · bar s larg y0 y1 · losango s y meia-altura cor · jardineira s larg y · mural s larg y alt tema semente cor-de-fundo (murais.py)"""
    k=q[0]; f=lambda i,pd=None:float(q[i]) if len(q)>i else pd; h=lambda i,pd:hexa(q[i]) if len(q)>i else pd
    if k=='faixa': y=f(1)-p; e=f(2,.12); m.caixa(MO,(L/2,y,.04),(L,e,.10),h(3,fr),faces='xXYyZ'); return
    x,yr=XS(f(1)); x=min(max(x,.1),L-.1); Yp=lambda v:v-p+yr
    if k=='medalhao': y=Yp(f(2)); R=f(3,.35); m.perfil(MO,Point(0,0).buffer(R,10).difference(Point(0,0).buffer(R*.72,10)),(x,y,-.01),X,Y,Z,.10,h(4,fr)); m.torno(MO,[(R*.55,0),(R*.42,.05),(0,.09)],(0,0,0),h(4,fr),10) if False else m.perfil(MO,Point(0,0).buffer(R*.45,8),(x,y,-.01),X,Y,Z,.06,h(4,fr))
    elif k=='lampiao':
        y=Yp(f(2)); m.tubo('ferro',[(x,y-.15,.0),(x,y+.12,.30),(x,y+.10,.46)],.016,'#1d2124',5); m.torno('lampada',[(.07,-.32),(.11,-.06),(.11,-.05)],(x,y+.06,.46),'#fff0cf',6); m.torno('ferro',[(.13,-.05),(.05,.06),(0,.10)],(x,y+.06,.46),'#1d2124',6)
    elif k=='placa': y0=Yp(f(3)); hh=f(4,.5); m.caixa('plastico',(x,y0+hh/2,.07),(f(2),hh,.10),h(5,'#e8e4da'),faces='xXYyZ')
    elif k=='toldo': w=f(2); y=Yp(f(3)); pr=f(4,1.); c=h(5,'#c8322b'); m.quad('tecido',(x-w/2,y-pr*.35,pr),(x+w/2,y-pr*.35,pr),(x+w/2,y,.03),(x-w/2,y,.03),c); m.quad('tecido',(x-w/2,y-pr*.35-.2,pr),(x+w/2,y-pr*.35-.2,pr),(x+w/2,y-pr*.35,pr),(x-w/2,y-pr*.35,pr),c)
    elif k=='tubo': m.tubo('plastico',[(x,r(x)+.05,.06),(x,H-.1,.06)],.045,h(2,'#d8d4c8'),6,False)
    elif k=='numero': y=Yp(f(2,2.2)); m.caixa('ceramica',(x,y,.012),(.26,.17,.024),'#1e4f9a',faces='xXYyZ'); m.caixa('plastico',(x,y,.026),(.16,.09,.004),'#f3f1ea',faces='Z')
    elif k=='caixa': y=Yp(f(2,1.6)); m.caixa('metal_velho',(x,y,.07),(.34,.46,.14),'#a9aaa6',faces='xXYyZ'); m.tubo('plastico',[(x,y+.22,.06),(x,H-.2,.06)],.02,'#b9b7b0',5,False)
    elif k=='sacada':
        w=min(f(2),L); y=Yp(f(3)); t=q[4] if len(q)>4 else 'ferro'; pr=f(5,.7)
        if t=='ferro': sacada_ferro(m,min(max(x,w/2),L-w/2),y,w,fr,hexa(d.get('gs','20262b')),pr)
        else:
            x=min(max(x,w/2),L-w/2); m.caixa(MO,(x,y-.08,pr/2),(w,.16,pr),fr,faces='xXYyZ')
            if t=='alv': m.caixa('parede',(x,y+.45,pr-.06),(w,.90,.12),cw,faces='xXYzZ'); [m.caixa('parede',(x+s*(w/2-.06),y+.45,pr/2),(.12,.90,pr),cw,faces='xXYZ') for s in(-1,1)]; m.caixa(MO,(x,y+.93,pr-.06),(w+.06,.08,.20),fr,faces='xXYyzZ')
            else: balaustres(m,x-w/2+.12,x+w/2-.12,y,.82,pr-.09,fr,.2); m.caixa(MO,(x,y+.87,pr-.09),(w+.04,.10,.20),fr,faces='xXYyzZ'); [m.caixa(MO,(x+s*(w/2-.08),y+.43,pr/2),(.16,.86,pr),fr,faces='xXYZ') for s in(-1,1)]
    elif k=='pil': w=f(2,.3); m.perfil(MO,Polygon([(x-w/2,r(x)-.4),(x+w/2,r(x)-.4),(x+w/2,H-.02),(x-w/2,H-.02)]),(0,0,-.01),X,Y,Z,.075,h(3,fr))
    elif k=='azulejo': w=f(2); y0,y1=Yp(f(3)),Yp(f(4)); m.quad('azulejo',(x-w/2,y0,.02),(x+w/2,y0,.02),(x+w/2,y1,.02),(x-w/2,y1,.02),h(5,'#ffffff'))
    elif k=='marquise': w=min(f(2),L); y=Yp(f(3)); pr=f(4,1.2); m.caixa('concreto',(min(max(x,w/2),L-w/2),y,pr/2),(w,.16,pr),h(5,fr),faces='xXYyZ')
    elif k=='loja':      # o que se vê pela porta aberta de uma loja de artesanato: panos e roupas pendurados, prateleira e balcão
        w=f(2); y0,y1=Yp(f(3)),Yp(f(4)); rg=__import__('random').Random(int(f(1)*10)); C_=['#c8402e','#f2b632','#2fb0a6','#e8e0cf','#7a55a8','#3d7cc4','#e0527c','#58a848','#d98a3a']
        for z_,n in((-.86,max(4,int(w/.34))),(-.55,max(2,int(w/.7)))):
            for i in range(n): a=x-w/2+(i+.5)*w/n+rg.uniform(-.05,.05); l_=rg.uniform(.13,.24); t_=y1-rg.uniform(.30,.55); b_=max(y0+.55,t_-rg.uniform(.5,1.5)); m.quad('tecido',(a-l_,b_,z_),(a+l_,b_,z_),(a+l_*.9,t_,z_-.03),(a-l_*.9,t_,z_-.03),rg.choice(C_))
        m.caixa('madeira',(x+w*.12,y0+.42,-.62),(w*.62,.84,.34),'#6b4a30',faces='xXYZ')
        for i in range(max(3,int(w/.4))): a=x+w*.12-w*.28+i*w*.56/max(2,int(w/.4)-1); m.caixa('ceramica',(a,y0+.84+.09,-.60),(.16,.18,.16),rg.choice(C_),faces='xXYZ')
    elif k=='bar':      # por dentro do bar: prateleira de garrafas, balcão, mesa e bancos de plástico
        w=f(2); y0,y1=Yp(f(3)),Yp(f(4)); rg=__import__('random').Random(int(f(1)*10)); C_=['#2f6b3a','#6b3a1f','#c8902f','#d8d4c4','#9c2f2a']
        for h_ in(1.25,1.65): m.caixa('madeira',(x,y0+h_,-.84),(w*.92,.04,.18),'#5a3f2a',faces='XYyZ')
        for i in range(int(w/.17)):
            for h_ in(1.27,1.67):
                if y0+h_+.3<y1 and rg.random()<.85: m.caixa('ceramica',(x-w*.44+i*w*.88/max(1,int(w/.17)-1),y0+h_+.13,-.84),(.075,rg.uniform(.20,.27),.075),rg.choice(C_),faces='xXYZ')
        t_=rg.choice(['#e2b62c','#c8302b','#eeeae0']); a=x+rg.uniform(-.2,.2)*w; m.caixa('plastico',(a,y0+.72,-.42),(.62,.04,.5),t_,faces='xXYyZ'); m.caixa('plastico',(a,y0+.35,-.42),(.10,.70,.10),t_,faces='xXZ')
        for s_ in(-1,1): m.caixa('plastico',(a+s_*.52,y0+.42,-.44),(.34,.05,.34),t_,faces='xXYyZ'); m.caixa('plastico',(a+s_*.68,y0+.62,-.44),(.04,.40,.34),t_,faces='xXYZ'); m.caixa('plastico',(a+s_*.52,y0+.2,-.44),(.24,.42,.24),t_,faces='xXZ')
    elif k=='losango': y=Yp(f(2)); R=f(3,.4); m.perfil(MO,Polygon([(0,-R),(R*.72,0),(0,R),(-R*.72,0)]),(x,y,-.01),X,Y,Z,.05,h(4,fr))
    elif k=='jardineira':
        w=f(2); y=Yp(f(3)); n=max(1,int(round(w/1.15)))
        for i in range(n): c=x-w/2+(i+.5)*w/n; m.caixa('reboco',(c,y+.09,.02),(w/n-.16,.18,.20),'#b9502f',faces='xXYyZ'); m.caixa('grama',(c,y+.24,.02),(w/n-.22,.14,.15),'#7f9a4a',faces='xXYZ')
    elif k=='mural':
        import murais
        w=f(2); inc=(r(L)-r(0))/L if d['tipo']=='muro' and not(d.get('reto') or d.get('nivel')) else 0.; furos=[(a-v['w']/2,v['y0']-p+b,a+v['w']/2,v['y1']-p+b) for v in d['vaos'] for a,b in[XS(v['s'])]]; murais.mural(m,x-w/2,Yp(f(3)),w,f(4),q[5] if len(q)>5 else 'grafite',int(f(6,1)),inc,furos,hexa(q[7]) if len(q)>7 else None)
    else: raise ValueError('extra desconhecido: '+k)
def muro(m,d,L,rua,XS,rng,yb=-3.0):
    """muro de frente de lote: acompanha a ladeira em lances, com capa, portões e o que passa por cima"""
    p=num(d,'p',0.); cw=hexa(d.get('cor','e9e2d2')); fr=hexa(d.get('fri',d.get('cor','e9e2d2'))); fo=hexa(d.get('fol','5a4636')); mat=MATS.get(d.get('mat','parede'),d.get('mat','parede')); H=num(d,'h',2.4)-p; r=lambda x:rua[0]+(rua[1]-rua[0])*x/L; inc=abs(rua[1]-rua[0])/L; E=.22
    plano=bool(d.get('reto') or d.get('nivel')); n=1 if inc<.05 or plano else max(1,int(round(L/ (3.4 if inc<.15 else 2.2)))); xs=np.linspace(0,L,n+1); topo=[]
    if plano: h=(r(0)+r(L))/2+H; topo=[(0,h),(L,h)]
    elif d.get('rampa','0')!='0' or n==1: topo=[(0,r(0)+H),(L,r(L)+H)]
    else:
        for a,b in zip(xs,xs[1:]): h=(r(a)+r(b))/2+H; topo+=[(a,h),(b,h)]
    W=Polygon([(0,yb),(L,yb)]+topo[::-1]).buffer(0); V=[]
    for v in d['vaos']:
        x,yr=XS(v['s']); x=min(max(x,v['w']/2+.05),L-v['w']/2-.05); a=v['y0']-p+yr; b=v['y1']-p+yr
        if v['t'] in 'PG' and a-r(x)<.6: a=max(r(x-v['w']/2),r(x+v['w']/2))+.04
        V.append(dict(v,x=x,y0=a,y1=max(b,a+.4),c=Polygon([(q+x,y) for q,y in contorno(v['arco'],v['w'],a,max(b,a+.4))]).buffer(0)))
    w=W.difference(shapely.union_all([v['c'] for v in V])) if V else W; m.perfil(mat,w,(0,0,-E),X,Y,Z,E,cw); alto=lambda x:float(np.interp(x,[a for a,_ in topo],[b for _,b in topo])); m.quad(mat,(L,yb,-E),(0,yb,-E),(0,topo[0][1]-.02,-E),(L,topo[-1][1]-.02,-E),cw)
    if d.get('cap','1')!='0':
        c=hexa(d['cap']) if len(d.get('cap','1'))>2 else cor(fr,.96)
        for (xa,ya),(xb,yb2) in zip(topo[::2],topo[1::2]):
            m.quad(MO,(xa,ya-.02,.05),(xb,yb2-.02,.05),(xb,yb2+.07,.05),(xa,ya+.07,.05),c); m.quad(MO,(xa,ya+.07,.05),(xb,yb2+.07,.05),(xb,yb2+.07,-E-.05),(xa,ya+.07,-E-.05),c); m.quad(MO,(xb,yb2-.02,-E-.05),(xa,ya-.02,-E-.05),(xa,ya+.07,-E-.05),(xb,yb2+.07,-E-.05),c)
            for x,y,s in((xa,ya,-1),(xb,yb2,1)): q=[(x,y-.02,-E-.05),(x,y-.02,.05),(x,y+.07,.05),(x,y+.07,-E-.05)]; m.quad(MO,*(q if s<0 else q[::-1]),c)
    if d.get('bas','-')!='-': b=(d['bas']+':').split(':'); hb=float(b[1] or .5); q=Polygon([(0,r(0)-.4),(L,r(L)-.4),(L,r(L)+hb),(0,r(0)+hb)]); q=q.difference(shapely.union_all([v['c'].buffer(.02) for v in V])) if V else q; m.perfil(MO,q,(0,0,-.01),X,Y,Z,.04,hexa(b[0]))
    for v in V:
        x,a,b,w=v['x'],v['y0'],v['y1'],v['w']; c=v['c']; f=v['folha']; lf=hexa(v.get('fo',d.get('fol','5a4636'))); cf=hexa(v.get('fc',d.get('fri','f4f1e8')))
        if '-' not in v['m']: anel(m,MO,c,.11,-.01,.06,cf,corta=a if v['t'] in 'PG' else None)
        if f in 'xf': barras(m,x-w/2,x+w/2,a+.05,b-.03,-.10,hexa(v.get('gr',d.get('gra','23272b'))),.125,.022,(0.,.5,1.),poly=c)
        elif f=='e': folha(m,c,-.12,lf,.75,w,b-a)
        elif f!='n': folha(m,c,-.12,lf,.35 if f=='v' else 1.,max(1,round(w/.55)) if f!='t' else max(2,round(w/.17)),3 if f!='t' else 1)
        if v['t']=='P' and r(x)<a-.02: degrau(m,x-w/2,x+w/2,min(r(x-w/2),r(x+w/2)),a)
    for q in d['extras']:
        if q[0]=='lampiao':      # lampião mais alto que o muro: sobe num ferro fino preso à parede
            x,yr=XS(float(q[1])); x=min(max(x,.1),L-.1); y=float(q[2])-p+yr; t=alto(x)
            if y-.05>t: m.tubo('ferro',[(x,t-.55,.09),(x,y+.06,.09)],.028,'#1d2124',6)
        extra(m,q,d,L,H,p,r,XS,fr,cw,fo)
    if d.get('gradil') and d.get('tubos'):      # guarda-corpo de canos: montantes e travessas que acompanham a ladeira
        hg=float(d['gradil']); c=hexa(d.get('gra','a9b0b2')); k=max(1,int(round(L/1.9))); nt=int(d['tubos'])
        for i in range(k+1): x=min(max(L*i/k,.04),L-.04); m.tubo('metal',[(x,alto(x)-.05,-E/2),(x,alto(x)+hg,-E/2)],.028,c,6,True)
        for i in range(nt):
            y=hg*(1-i/(nt+.0)) if nt>1 else hg
            for (xa,ya),(xb,yb2) in zip(topo[::2],topo[1::2]): m.tubo('metal',[(xa,ya+y,-E/2),(xb,yb2+y,-E/2)],.028,c,6,False)
    elif d.get('gradil'):      # grade de ferro por cima do muro baixo
        hg=float(d['gradil']); c=hexa(d.get('gra','23272b')); k=max(1,int(L/2.6))
        for i in range(k+1): x=min(max(L*i/k,.15),L-.15); m.caixa(mat,(x,alto(x)+hg/2,-E/2),(.30,hg+.1,.28),cw,faces='xXYzZ')
        for a,b in zip(np.linspace(0,L,k+1),np.linspace(0,L,k+1)[1:]): h=max(alto(a),alto(b)); barras(m,a+.15,b-.15,h+.05,h+hg-.05,-E/2,c,.13,.02,(0.,1.))
