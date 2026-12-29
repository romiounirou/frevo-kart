"""Pontos famosos e elementos arquitetônicos, modelados por código."""
import math, numpy as np, shapely, shapely.ops, shapely.affinity
from shapely.geometry import Polygon, box, Point
from malha import *
BR='#f6f1e6'; PEDRA='#d9c39a'; VERDEF='#2f5d50'
def esquadria(m,x0,x1,y0,y1,z,col,porta,px=2,py=3,tipo=None):
    c=np.array([*cor(col),.35 if tipo=='veneziana' else 1.0 if porta else 0.0]); 
    m.add('esquadria',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(0,0,1)]*4,[(0,py),(px,py),(px,0),(0,0)],c,[0,1,2,0,2,3])
MO='moldura'      # argamassa pintada das molduras e cornijas; a 'pedra' fica para igrejas e portais de cantaria
def arco(ow,b,r,n=9):
    """contorno do vão: retângulo até b-r e meia elipse em cima, centrado em x=0"""
    return [(ow/2*math.cos(a),b-r+r*math.sin(a)) for a in np.linspace(0,math.pi,n)]
def vao_arco(m,xc,ow,a,b,r,cp,cd,ce,mat,fundo,e,porta):
    """fecha os cantos de um vão já recortado, formando o arco, e põe a moldura em volta"""
    P=arco(ow,b,r); q=len(P)//2
    for s in(P[:q+1]+[(ow/2,b)],[(-ow/2,b)]+P[q:]): m.perfil(mat,Polygon(s).buffer(0),(xc,0,fundo),(1,0,0),(0,1,0),(0,0,1),-fundo,cp)
    F=[(x*(ow/2+e)/(ow/2),b-r+(y-b+r)*(r+e)/r) for x,y in P]; m.perfil(MO,Polygon(F+P[::-1]).buffer(0),(xc,0,-.01),(1,0,0),(0,1,0),(0,0,1),.08,cd)
    for s in(-1,1): m.caixa(MO,(xc+s*(ow/2+e/2),(a+b-r)/2,.03),(e,b-r-a,.08),cd,faces='xXZ')
    m.caixa(MO,(xc,b+e*.7,.06),(e*1.3,e*1.8,.16),cd,faces='xXYyZ')      # pedra de fecho
    if not porta: m.caixa(MO,(xc,a-.05,.06),(ow+e*2.4,.1,.17),cd,faces='xXYyZ')
def moldura(m,x0,x1,y0,y1,col,e=.14,p=.07,mat='pedra',base=True):
    zc=p/2-.01
    m.caixa(mat,((x0-e/2),(y0+y1)/2,zc),(e,y1-y0,p),col,faces='xXZ'); m.caixa(mat,((x1+e/2),(y0+y1)/2,zc),(e,y1-y0,p),col,faces='xXZ')
    m.caixa(mat,((x0+x1)/2,y1+e*.6,zc+.02),(x1-x0+e*2.6,e*1.2,p+.05),col,faces='xXYyZ')
    if base: m.caixa(mat,((x0+x1)/2,y0-.05,zc+.03),(x1-x0+e*2.4,.1,p+.08),col,faces='xXYyZ')
def parede(m,L,faixas,col,fundo=-.17,y_base=None,mat='parede'):
    """faixas=[(y0,y1,[(xa,xb,ya,yb)])]; recorta vãos com profundidade real"""
    if y_base is not None: m.quad(mat,(0,y_base,0),(L,y_base,0),(L,faixas[0][0],0),(0,faixas[0][0],0),col,[(0,-y_base),(L,-y_base),(L,-faixas[0][0]),(0,-faixas[0][0])])
    q=lambda x0,x1,y0,y1:x1-x0>1e-3 and y1-y0>1e-3 and m.quad(mat,(x0,y0,0),(x1,y0,0),(x1,y1,0),(x0,y1,0),col,[(x0,-y0),(x1,-y0),(x1,-y1),(x0,-y1)])
    for y0,y1,vs in faixas:
        if not vs: q(0,L,y0,y1); continue
        x=0
        for xa,xb,ya,yb in vs:
            q(x,xa,y0,y1); q(xa,xb,y0,ya); q(xa,xb,yb,y1); x=xb; f=fundo; k=cor(col,.86)
            m.quad(mat,(xa,ya,0),(xa,ya,f),(xa,yb,f),(xa,yb,0),k); m.quad(mat,(xb,ya,f),(xb,ya,0),(xb,yb,0),(xb,yb,f),k)
            m.quad(mat,(xa,yb,f),(xb,yb,f),(xb,yb,0),(xa,yb,0),k); m.quad(mat,(xa,ya,0),(xb,ya,0),(xb,ya,f),(xa,ya,f),k)
        q(x,L,y0,y1)
def sacada(m,xc,y,larg,prof,col,ferro='#20262b'):
    m.caixa('pedra',(xc,y-.08,prof/2),(larg,.16,prof),col,faces='xXYyZ')
    h=.95; m.caixa('ferro',(xc,y+h,prof-.03),(larg,.05,.05),ferro); 
    for x in(xc-larg/2+.025,xc+larg/2-.025): m.caixa('ferro',(x,y+h,prof/2),(.05,.05,prof),ferro)
    n=max(3,int(larg/.16))
    c=np.array([*cor(ferro),1.])
    P=[(xc-larg/2,y,prof-.03),(xc+larg/2,y,prof-.03),(xc+larg/2,y+h,prof-.03),(xc-larg/2,y+h,prof-.03)]; m.add('gradil',P,[(0,0,1)]*4,[(0,h),(larg,h),(larg,0),(0,0)],c,[0,1,2,0,2,3])
    for x,s in((xc-larg/2+.02,-1),(xc+larg/2-.02,1)): m.add('gradil',[(x,y,0),(x,y,prof),(x,y+h,prof),(x,y+h,0)],[(s,0,0)]*4,[(0,h),(prof,h),(prof,0),(0,0)],c,[0,1,2,0,2,3])
LET=['#c8322b','#1f5fae','#f0b323','#2c8a57','#e8e4da','#20262e','#d96a24','#7a2f63']
def ar_cond(m,x,y):
    m.caixa('metal_velho',(x,y,.24),(.78,.52,.34),'#d9d7cf',faces='xXYyZ'); m.torno('ferro',[(.19,0),(.19,.02),(0,.021)],(0,0,0),'#3a3d40',10) if False else None
    m.caixa('ferro',(x-.09,y,.415),(.40,.40,.012),'#4a4e52',faces='Z'); m.caixa('ferro',(x,y-.30,.22),(.70,.05,.42),'#55524c',faces='xXYyZ')
def grade_ferro(m,x0,x1,y0,y1,col='#e6e3da'):
    c=np.array([*cor(col),1.]); m.add('gradil',[(x0,y0,.03),(x1,y0,.03),(x1,y1,.03),(x0,y1,.03)],[(0,0,1)]*4,[(0,y1-y0),(x1-x0,y1-y0),(x1-x0,0),(0,0)],c,[0,1,2,0,2,3])
NOMES=[]      # letreiros com nome, ligados só nas pistas de bairro
def letreiro_loja(m,xc,y,passo,rng,col):
    if not NOMES or passo<1.8: m.caixa('emissivo_suave',(xc,y,.185),(passo*.52,.16,.012),col,faces='Z'); return
    t=NOMES[int(abs(xc*131+y*977+m.T[1][0]*17+m.T[1][2]*29))%len(NOMES)] if getattr(m,'T',None) is not None else NOMES[int(abs(xc*131))%len(NOMES)]; h=min(.34,passo*.82/(1.04*len(t)))
    with m.com(np.eye(3),(xc,y-h/2,.19)): texto(m,'emissivo_letra',t,h,.03,col)
def frente_loja(m,xc,ow,a,b,passo,hf,cd,rng,det):
    """térreo comercial: vitrine ou porta de enrolar, letreiro e toldo ou marquise"""
    k=rng.random(); x0,x1=xc-ow/2,xc+ow/2; ce=rng.choice(LET)
    if k<.50: m.add('esquadria',[(x0,a,-.14),(x1,a,-.14),(x1,b,-.14),(x0,b,-.14)],[(0,0,1)]*4,[(0,b),(ow,b),(ow,a),(0,a)],np.array([*cor(rng.choice(['#a9a9a4','#8f979d','#b9b2a2',ce])),.75]),[0,1,2,0,2,3])
    else: esquadria(m,x0,x1,a,b,-.19,'#3b4046',False,3,1)
    if not det: return
    y=min(b+.38,hf-.2)
    if rng.random()<.72: m.caixa('plastico',(xc,y,.10),(passo*.9,.58,.16),ce,faces='xXYyZ'); letreiro_loja(m,xc,y,passo,rng,'#ffffff' if ce not in('#e8e4da','#f0b323') else '#20262e')
    if rng.random()<.40:
        t=cor(rng.choice(LET)); P=[(xc-passo*.45,b+.04,.05),(xc+passo*.45,b+.04,.05),(xc+passo*.45,b-.42,1.15),(xc-passo*.45,b-.42,1.15)]; m.quad('tecido',P[3],P[2],P[1],P[0],t); m.quad('tecido',(P[3][0],b-.62,1.15),(P[2][0],b-.62,1.15),P[2],P[3],t)
    else: m.caixa('concreto',(xc,hf-.05,.5),(passo,.13,1.0),cd,faces='xXYyZ')
AZULEJO=0.      # fração dos sobrados com a frente azulejada, ligada só no centro do Recife
def fachada(m,L,H,nf,est,cp,cd,ce,rng,yb,det=True):
    """fachada histórica: est 'colonial' | 'ecletico' | 'centro'"""
    passo={'colonial':2.3,'ecletico':2.5,'centro':2.8}[est]; hf=H/nf; nb=int((L-.5)/passo)
    if nb<1 and L>1.7: nb=1
    fx=[]; vaos=[]
    for f in range(nf):
        y=f*hf; vs=[]
        if nb:
            p=L/nb; ow=min(1.25 if est!='centro' else p*.72,p*.56 if est!='centro' else p*.74)
            for i in range(nb):
                xc=(i+.5)*p; pr=f==0 and (i%2==0 or nb<3) and est!='centro'; 
                if est=='centro' and f==0: a,b2,pr=0.02,hf*.78,True
                elif pr: a,b2=.02,min(hf*.8,2.75)
                elif f>0 and est!='centro': a,b2=.12,min(hf*.8,2.7)
                else: a,b2=(.95,min(hf*.82,2.6)) if hf>2.8 else (.8,hf-.35)
                vs.append((xc-ow/2,xc+ow/2,y+a,y+b2)); vaos.append((xc,ow,y+a,y+b2,f,pr))
        fx.append((y,y+hf,vs))
    mp='parede' if est!='centro' else 'parede_nova'; fu=-.2 if det else -.12
    if AZULEJO and est=='ecletico' and rng.random()<AZULEJO: mp='azulejo'; cp=rng.choice(['#ffffff','#fff3d2','#e4f3ea','#ffffff'])
    parede(m,L,fx,cp,y_base=yb,fundo=fu,mat=mp); redondo=rng.random()<(.55 if est=='ecletico' else .40); folhas=rng.random()<(.60 if est=='colonial' else .30)
    for xc,ow,a,b,f,pr in vaos:
        loja=est=='centro' and f==0
        if loja: frente_loja(m,xc,ow,a,b,L/nb,hf,cd,rng,det)
        else: esquadria(m,xc-ow/2,xc+ow/2,a,b,-.19 if det else -.11,ce,pr,2,4 if b-a>2 else 2,'veneziana' if folhas and not pr and est!='centro' and rng.random()<.55 else None)
        if est=='centro' and f>0 and det:
            m.caixa('concreto',(xc,a-.05,.06),(ow+.12,.09,.16),cd,faces='xXYyZ')
            if rng.random()<.38: ar_cond(m,xc+rng.uniform(-.3,.3)*ow,a-.42)
            if f==1 and rng.random()<.35: grade_ferro(m,xc-ow/2,xc+ow/2,a,b)
        if est!='centro' and det:
            if redondo: vao_arco(m,xc,ow,a,b,ow*(.16 if est=='colonial' else .46),cp,cd,ce,mp,fu,.15 if est=='colonial' else .2,pr)
            else: moldura(m,xc-ow/2,xc+ow/2,a,b,cd,e=.15 if est=='colonial' else .2,base=not pr,mat=MO)
            if est=='ecletico' and f>0 and not redondo:
                m.perfil(MO,Polygon([(-ow*.72,0),(ow*.72,0),(0,.36)]),(xc,b+.3,0),(1,0,0),(0,1,0),(0,0,1),.12,cd)
            if est=='colonial' and not pr and f==0 and rng.random()<.5:   # folhas abertas
                for s in(-1,1): m.caixa('madeira',(xc+s*(ow*.5+.17+ow*.24),(a+b)/2,.05),(ow*.46,b-a,.05),ce,faces='xXYyZ')
            if f>0 and hf>2.9 and (f==1 or rng.random()<.5): sacada(m,xc,a-.02,ow+.5,.55,cd)
    if est!='centro':
        k=.22 if est=='colonial' else .34
        for i,(dy,p) in enumerate(((0,.10),(.13,.2),(.26,k))): m.caixa(MO,(L/2,H-.32+dy,p/2),(L,.13,p),cd,faces='xXYyZ')
        for x in(.14,L-.14): m.caixa(MO,(x,H/2-.16,.04),(.28,H-.32,.08),cd,faces='xXZ')
        m.caixa(MO,(L/2,.22,.035),(L,.45,.07),cor(cd,.8),faces='xXYZ')
        if est=='ecletico':
            for f in range(1,nf): m.caixa(MO,(L/2,f*hf,.06),(L,.16,.12),cd,faces='xXYyZ')
            m.caixa('reboco',(L/2,H+.5,-.12),(L,1.0,.24),cp,faces='xXYzZ'); m.caixa(MO,(L/2,H+1.03,-.1),(L,.12,.36),cd,faces='xXYyzZ')
            if L>7: m.perfil(MO,Polygon([(-1.6,0),(1.6,0),(1.2,.5),(.5,.75),(0,1.15),(-.5,.75),(-1.2,.5)]),(L/2,H+1.09,-.2),(1,0,0),(0,1,0),(0,0,1),.22,cd)
            for i in range(int(L/2.5)+1): m.torno(MO,[(.12,0),(.17,.1),(.06,.2),(.16,.4),(.1,.55),(0,.68)],(min(L-.15,max(.15,i*2.5)),H+1.09,-.1),cd,8)
    else:
        for f in range(1,nf+1): m.caixa('concreto',(L/2,f*hf-.12,.09),(L,.24,.18),cd,faces='xXYyZ')
        if det and nf>3 and nb>1:      # prédio moderno do centro: lâminas verticais entre as janelas e painéis coloridos sob elas
            k=rng.random(); p=L/nb; pc=rng.choice(['#3f7f86','#c9803a','#8a9a5b','#b5523c','#5f7fa3'])
            if k<.62:
                for i in range(nb+1): m.caixa('concreto',(min(L-.08,max(.08,i*p)),(H+hf)/2,.22),(.14,H-hf,.44),cd,faces='xXZ')
            if k>.40:
                for f in range(1,nf):
                    for i in range(nb): m.caixa('parede_nova',((i+.5)*p,f*hf+.42,.025),(p*.74,.72,.05),pc,faces='Z')
def arestas(p):
    c=np.asarray(p.exterior.coords)[:,:2]
    if area2(c)>0: c=c[::-1]
    return [(a,b) for a,b in zip(c,c[1:]) if math.hypot(*(b-a))>.05]
def na_aresta(m,a,b,y):
    e=(b-a)/math.hypot(*(b-a)); ex=np.array([e[0],0,e[1]]); ez=np.cross(ex,[0,1,0]); return m.com(np.c_[ex,[0,1,0],ez],(a[0],y,a[1]))
def telhado(m,p,y,col,beiral=.45,incl=.5,mat='telha'):
    o=p.simplify(.25).buffer(beiral,join_style='mitre',mitre_limit=2)
    for o in partes(o):
        o=Polygon(o.exterior); r=shapely.length(shapely.maximum_inscribed_circle(o)); d=min(r*.96,5.5)
        i=o.buffer(-d,join_style='mitre',mitre_limit=4); h=d*incl; anel=o.difference(i); t=triang(anel)
        if len(t):
            q=t.reshape(-1,2); dist=shapely.distance(shapely.points(q),o.exterior); yy=np.where(dist>d*.5,h,0.).reshape(-1,3); P=np.stack([t[:,:,0],yy+y,t[:,:,1]],-1)
            n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); hz=n[:,[0,2]]; l=np.linalg.norm(hz,axis=1,keepdims=True); hz=np.where(l>1e-6,hz/np.maximum(l,1e-6),[1,0]); tg=np.c_[-hz[:,1],hz[:,0]]
            U=np.einsum('ijk,ik->ij',t,tg); V=np.einsum('ijk,ik->ij',t,hz)*math.hypot(1,incl); m.tris(mat,P,col,np.stack([U,V],-1))
        m.chapa(mat,i,y+h,col); m.chapa('madeira',o,y-.02,'#6b4a33',baixo=True)
        for a,b in arestas(o): m.quad('telha',(a[0],y-.12,a[1]),(b[0],y-.12,b[1]),(b[0],y+.03,b[1]),(a[0],y+.03,a[1]),cor(col,.75))
def cruz(m,c,h=1.4,col='#e9dcc0'): m.caixa('pedra',(c[0],c[1]+h/2,c[2]),(h*.1,h,h*.1),col); m.caixa('pedra',(c[0],c[1]+h*.68,c[2]),(h*.55,h*.1,h*.1),col)
def bulbo(m,c,r,col=BR,alto=1.0,mat='reboco'):
    m.torno(mat,[(r*1.1,0),(r*1.12,.12*r),(r*.95,.2*r),(r*.98,.5*r*alto),(r*.86,.9*r*alto),(r*.55,1.3*r*alto),(r*.32,1.6*r*alto),(r*.26,1.9*r*alto),(r*.1,2.2*r*alto),(0,2.5*r*alto)],c,col,16,duro=50)
def igreja(m,poly,frente,y,H=11,torres=2,cp=BR,cd=PEDRA,cporta='#2d5a3f',adro=True,k=1.0):
    """igreja barroca pernambucana: frontão em volutas, portada de arenito, torres com bulbo"""
    r=poly.minimum_rotated_rectangle; c=np.asarray(r.exterior.coords)[:4,:2]; mid=[(c[i]+c[(i+1)%4])/2 for i in range(4)]
    L=[math.hypot(*(c[(i+1)%4]-c[i])) for i in range(4)]; curto=0 if L[0]<L[1] else 1
    f=min((curto,curto+2),key=lambda i:math.hypot(*(mid[i]-frente))); ct=np.asarray(r.centroid.coords[0]); ez=mid[f]-ct; ez/=math.hypot(*ez); W=min(L[f],24); prof=L[(f+1)%4]
    ex=np.array([ez[1],-ez[0]]); M=np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]]; o=mid[f]
    with m.com(M,(o[0],y,o[1])):
        tw=W*.21 if torres else 0; nw=W-2*tw; hn=H*k
        m.caixa('reboco',(0,hn*.42,-prof/2-.3),(W*.98,hn*.84+2,prof-.6),cp,faces='xXz')
        with m.com(np.eye(3),(0,0,0)): telhado(m,box(-W*.49,-prof,W*.49,-.8),hn*.84+1,'#ecd0bc',.3,.55)
        for i in range(max(1,int(prof/5))):
            z=-(i+.7)*prof/max(1,int(prof/5))
            if z<-prof+1: break
            for s in(-1,1):
                with m.com(rotY(s*math.pi/2),(s*W*.49,0,z)): esquadria(m,-.6,.6,hn*.45,hn*.7,.03,'#e8e0cf',False,2,3); moldura(m,-.6,.6,hn*.45,hn*.7,cd)
        # corpo central com portas e janelas do coro
        with m.com(np.eye(3),(-nw/2,0,0)):
            n=3 if nw>7 else 1; p=nw/n; v1=[((i+.5)*p-(.95 if i==n//2 else .7),(i+.5)*p+(.95 if i==n//2 else .7),.02,hn*(.36 if i==n//2 else .3)) for i in range(n)]; v2=[((i+.5)*p-.65,(i+.5)*p+.65,hn*.52,hn*.76) for i in range(n)]
            parede(m,nw,[(0,hn*.46,v1),(hn*.46,hn,v2)],cp,y_base=-3,fundo=-.35)
            for j,v in enumerate(v1+v2):
                esquadria(m,*v,-.33,cporta if j<n else '#efe8d8',j<n,2,4); moldura(m,*v,cd,e=.24,p=.16,base=j>=n)
                if j<n: m.perfil('pedra',Polygon([(-1.3,0),(1.3,0),(1.0,.35),(.4,.45),(0,.95),(-.4,.45),(-1.0,.35)]),((v[0]+v[1])/2,v[3]+.35,0),(1,0,0),(0,1,0),(0,0,1),.2,cd)
        for yy,pp in((hn*.46,.18),(hn,.32)): m.caixa('pedra',(0,yy,pp/2),(W+.2,.34,pp),cd,faces='xXYyZ'); m.caixa('pedra',(0,yy+.22,pp*.7),(W+.35,.14,pp*1.4),cd,faces='xXYyZ')
        for x in(-nw/2,nw/2): m.caixa('pedra',(x,hn/2,.1),(.55,hn,.2),cd,faces='xXZ')
        # frontão em volutas
        a=nw/2; hh=nw*.5; t=np.linspace(0,1,14); e=[(a*(1-.42*u-.12*math.sin(u*math.pi*2)),hh*.55*u**1.2) for u in t]+[(a*.46*math.cos(u*math.pi/2)**.8,hh*(.55+.45*math.sin(u*math.pi/2))) for u in t[1:]]
        out=Polygon(e+[(-x,q) for x,q in e[::-1]]+[(-a,0),(a,0)]).buffer(0); m.perfil('reboco',out,(0,hn+.28,-.6),(1,0,0),(0,1,0),(0,0,1),.6,cp); m.perfil('pedra',out.difference(out.buffer(-.28)).difference(box(-99,-9,99,.05)),(0,hn+.28,-.1),(1,0,0),(0,1,0),(0,0,1),.26,cd)
        m.torno('pedra',[(.0,0),(hh*.17,0),(hh*.17,.12),(hh*.12,.16),(0,.16)],(0,hn+.28+hh*.5,0),cd,20) if False else m.perfil('pedra',Point(0,hh*.48).buffer(hh*.15).difference(Point(0,hh*.48).buffer(hh*.1)),(0,hn+.28,0),(1,0,0),(0,1,0),(0,0,1),.16,cd)
        cruz(m,(0,hn+hh+.2,-.3),1.9)
        for s in ([-1,1] if torres==2 else [1] if torres else []):
            x=s*(nw/2+tw/2); ht=hn*1.32; m.caixa('reboco',(x,(ht-3)/2,-tw/2),(tw,ht+3,tw),cp,faces='xXzZ')
            for sx in(-1,1): m.caixa('pedra',(x+sx*(tw/2-.2),ht/2,.05),(.45,ht,.12),cd,faces='xXZ')
            for q in range(4):
                with m.com(rotY(q*math.pi/2),(x,0,-tw/2)): m.perfil('esq_escura',shapely.union_all([box(-tw*.17,hn*1.06,tw*.17,hn*1.2),Point(0,hn*1.2).buffer(tw*.17)]),(0,0,tw/2-.02),(1,0,0),(0,1,0),(0,0,1),.05,'#15110d')
            esquadria(m,x-.45,x+.45,hn*.55,hn*.72,.03,'#efe8d8',False,2,3); moldura(m,x-.45,x+.45,hn*.55,hn*.72,cd)
            m.caixa('pedra',(x,ht,-tw/2),(tw+.6,.35,tw+.6),cd); bulbo(m,(x,ht+.17,-tw/2),tw*.43,cp)
            for sx in(-1,1):
                for sz in(-1,1): m.torno('pedra',[(.2,0),(.26,.15),(.1,.3),(.2,.6),(0,1.2)],(x+sx*tw*.45,ht+.17,-tw/2+sz*tw*.45),cd,8)
            cruz(m,(x,ht+tw*1.2,-tw/2),1.2)
        if adro: 
            for i in range(4): m.caixa('pedra',(0,-.3+i*.0-.15*i+.15,1.6+i*.35),(W*.7+i*.7,.3,.7),PEDRA)
def malakoff(m,poly,frente,y):
    c=np.asarray(poly.centroid.coords[0]); r=poly.minimum_rotated_rectangle; q=np.asarray(r.exterior.coords)[:4]; e=max((q[1]-q[0],q[2]-q[1]),key=lambda v:math.hypot(*v)); L=max(18,min(34,math.hypot(*e))); e/=math.hypot(*e); d=frente-c; ez=np.array([-e[1],e[0]]); ez=ez if ez@d>0 else -ez; ex=np.array([ez[1],-ez[0]])
    AM='#eedcb0'; CR='#f7ecd2'
    with m.com(np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]],(c[0],y,c[1])):
        H=9; m.caixa('reboco',(0,H/2-1,0),(L,H+2,11),AM)
        for f in range(4):
            with m.com(rotY(f*math.pi/2)):
                w,z=(L,5.5) if f%2==0 else (11,L/2)
                for i in range(int(w/3.2)):
                    x=(i-(int(w/3.2)-1)/2)*3.2
                    if f==0 and abs(x)<3.2: continue
                    for h0 in(.8,5): g=shapely.union_all([box(x-.6,h0,x+.6,h0+1.8),Point(x,h0+1.8).buffer(.6)]); m.perfil('esq_escura',g,(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.05,'#2a3a35'); m.perfil('pedra',g.buffer(.18).difference(g),(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.14,CR)
                for i in range(int(w/1.1)+1): m.caixa('reboco',(-w/2+i*1.1+.1,H+.45,z-.2),(.6,.9,.4),CR)
                m.caixa('pedra',(0,H-.1,z+.1),(w+.6,.35,.5),CR); m.caixa('pedra',(0,4.3,z+.05),(w+.2,.25,.25),CR)
        T=8.4; HT=20; m.caixa('reboco',(0,HT/2,1.6),(T,HT,T),AM)
        with m.com(np.eye(3),(0,0,1.6)):
            for f in range(4):
                with m.com(rotY(f*math.pi/2)):
                    z=T/2; g=shapely.union_all([box(-1.7,0,1.7,3.6),Point(0,3.6).buffer(1.7)]) if f==0 else shapely.union_all([box(-.8,11,.8,14),Point(0,14).buffer(.8)])
                    m.perfil('esq_escura',g,(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.06,'#1d1712'); m.perfil('pedra',g.buffer(.35).difference(g).difference(box(-9,-9,9,0)),(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.25,CR)
                    if f==0: g=shapely.union_all([box(-.8,7.6,.8,10),Point(0,10).buffer(.8)]); m.perfil('esq_escura',g,(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.06,'#1d1712'); m.perfil('pedra',g.buffer(.25).difference(g),(0,0,z-.02),(1,0,0),(0,1,0),(0,0,1),.2,CR)
                    m.perfil('emissivo_suave',Point(0,17.2).buffer(1.35),(0,0,z),(1,0,0),(0,1,0),(0,0,1),.08,'#fff8e4'); m.perfil('pedra',Point(0,17.2).buffer(1.65).difference(Point(0,17.2).buffer(1.3)),(0,0,z),(1,0,0),(0,1,0),(0,0,1),.18,'#8a5a33')
                    m.caixa('ferro',(0,17.6,z+.12),(.1,.9,.06),'#151515'); m.caixa('ferro',(.3,17.2,z+.12),(.65,.1,.06),'#151515')
                    for yy in(6.4,15.2,HT): m.caixa('pedra',(0,yy,z+.12),(T+.7,.32,.34),CR)
                    for i in range(7): m.caixa('reboco',(-T/2+.35+i*1.28,HT+.6,z-.15),(.7,.95,.45),CR)
            m.torno('reboco',[(3.1,0),(3.1,1.2),(3.3,1.25),(3.3,1.5),(3.1,1.6),(2.95,2.4),(2.4,3.4),(1.5,4.2),(.5,4.6),(0,4.7)],(0,HT,0),CR,24,duro=40); m.torno('metal',[(.3,0),(.15,.4),(.12,1.4),(.3,1.6),(0,2.2)],(0,HT+4.6,0),'#c9a24a',10)
def teatro(m,poly,frente,y):
    r=poly.minimum_rotated_rectangle; q=np.asarray(r.exterior.coords)[:4,:2]; mid=[(q[i]+q[(i+1)%4])/2 for i in range(4)]; Ls=[math.hypot(*(q[(i+1)%4]-q[i])) for i in range(4)]; s=0 if Ls[0]<Ls[1] else 1; f=min((s,s+2),key=lambda i:math.hypot(*(mid[i]-frente))); ct=np.asarray(r.centroid.coords[0]); ez=mid[f]-ct; ez/=math.hypot(*ez); W=Ls[f]; D=Ls[(f+1)%4]; ex=np.array([ez[1],-ez[0]]); RO='#e7a59a'; 
    with m.com(np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]],(mid[f][0],y,mid[f][1])):
        H=14; Wc=min(W*.62,24); m.caixa('reboco',(0,H/2-1,-D/2-4),(W-.5,H+2,D-8),RO); telhado(m,box(-W/2,-D,W/2,-8),H,'#e2c5b0',.4,.35)
        m.caixa('reboco',(0,H/2-1,-4),(Wc,H+2,8),RO)
        for i in range(5):
            x=(i-2)*Wc/5; 
            g=shapely.union_all([box(x-1.35,.02,x+1.35,3.6),Point(x,3.6).buffer(1.35)]); m.perfil('esq_escura',g,(0,0,.02),(1,0,0),(0,1,0),(0,0,1),.03,'#2b1d18'); m.perfil('pedra',g.buffer(.3).difference(g).difference(box(-99,-9,99,0)),(0,0,2.6),(1,0,0),(0,1,0),(0,0,1),.3,BR)
            esquadria(m,x-.8,x+.8,7,10.4,.04,BR,False,2,4); moldura(m,x-.8,x+.8,7,10.4,BR,e=.25,p=.18); sacada(m,x,6.9,2.4,.7,BR)
        for i in range(6): x=(i-2.5)*Wc/5; m.caixa('pedra',(x,2.75,2.7),(.75,5.5,.75),BR); m.caixa('pedra',(x,9.4,.12),(.5,7,.24),BR)
        m.caixa('pedra',(0,5.75,1.5),(Wc+1,.6,3.4),BR)
        for i in range(26): m.torno('pedra',[(.1,0),(.15,.25),(.07,.5),(.12,.8)],(-Wc/2+i*Wc/25,6.05,3),BR,6)
        m.caixa('pedra',(0,6.95,3),(Wc+.6,.16,.35),BR); m.caixa('pedra',(0,H,.25),(Wc+1.2,.6,1.2),BR); m.caixa('reboco',(0,H+.9,-.2),(Wc,1.4,.5),RO); m.perfil('pedra',Polygon([(-Wc*.28,0),(Wc*.28,0),(0,2.6)]),(0,H+1.6,-.4),(1,0,0),(0,1,0),(0,0,1),.5,BR)
        for x in(-Wc/2+.5,-Wc/6,Wc/6,Wc/2-.5): m.torno('pedra',[(.25,0),(.35,.2),(.15,.5),(.4,1.1),(.2,1.6),(0,2)],(x,H+1.6,0),BR,10)
        for sx in(-1,1):
            w=(W-Wc)/2-.6
            for i in range(max(1,int(w/3))):
                x=sx*(Wc/2+(i+.5)*w/max(1,int(w/3))+.3); 
                for y0,y1 in((1,4.4),(7,10.4)): esquadria(m,x-.7,x+.7,y0,y1,-7.96,BR,False,2,4); 
def caixa_dagua(m,c,y):
    """Caixa d'Água do Alto da Sé: caixa modernista de cobogós sobre pilotis"""
    W,D,H=22,7.5,24
    m.caixa('concreto',(c[0],y+2+H/2+1.8,c[1]),(W-.7,H-.6,D-.7),'#c9c6bd'); m.caixa('concreto',(c[0],y+4,c[1]),(W+.4,.5,D+.4),'#eceae3'); m.caixa('concreto',(c[0],y+4+H,c[1]),(W+.4,.7,D+.4),'#eceae3')
    for i in range(6):
        for s in(-1,1): m.caixa('concreto',(c[0]-W/2+1.2+i*(W-2.4)/5,y+2,c[1]+s*(D/2-.8)),(.35,4,1.1),'#eceae3')
    for q,(w,z) in enumerate(((W,D/2),(D,W/2),(W,D/2),(D,W/2))):
        with m.com(rotY(q*math.pi/2),(c[0],y+4.2,c[1])): m.quad('cobogo',(-w/2,0,z),(w/2,0,z),(w/2,H-.4,z),(-w/2,H-.4,z),'#f4f2ec')
    m.caixa('vidro_simples',(c[0]+W/2+1.8,y+H/2+3,c[1]),(3,H+4,3),'#9fd0dd'); 
def torre_cristal(m,c,y):
    """Coluna de Cristal, de Francisco Brennand, no Parque das Esculturas"""
    m.torno('ceramica',[(4.4,-1),(4.4,1),(3.6,1.4),(2.6,2),(2.1,4),(1.9,14),(1.8,22),(2.3,22.6),(2.3,23.2),(1.5,23.8)],(c[0],y,c[1]),'#7a5a3a',28,duro=40)
    for i in range(9): m.torno('ceramica',[(2.15-i*.02,0),(2.4-i*.02,.12),(2.15-i*.02,.24)],(c[0],y+4+i*2,c[1]),'#a5763f',24)
    m.torno('bronze',[(1.4,0),(2.4,.5),(2.7,1.4),(2.3,2.6),(1.5,3.6),(1.7,4.4),(1.1,5.6),(.5,6.6),(.2,7.8),(0,8.6)],(c[0],y+23.8,c[1]),'#3f8f78',22,duro=60)
    for i in range(12): a=i*math.pi/6; m.esfera('bronze',(c[0]+2.5*math.cos(a),y+24.7,c[1]+2.5*math.sin(a)),(.4,.8,.4),'#4aa58b',8,6)
def escultura(m,c,y,rng):
    h=rng.uniform(2.5,5); r=rng.uniform(.5,.9); col=rng.choice(['#7d4f2c','#5b6b52','#8c6a45','#355e59'])
    m.torno('ceramica',[(r*1.4,0),(r*1.4,.6),(r*.8,.8),(r,h*.4),(r*1.2,h*.6),(r*.6,h*.75)],(c[0],y,c[1]),col,14); m.esfera('ceramica',(c[0],y+h*.88,c[1]),(r*.9,h*.16,r*.9),col)
def farol(m,c,y):
    n=8
    for i in range(n): m.torno('reboco',[(3.2-i*.2,0),(3.0-i*.2,4.4)],(c[0],y+i*4.4,c[1]),'#fbfaf5' if i%2 else '#1c1d20',24)
    t=y+n*4.4; m.torno('concreto',[(1.6,0),(2.6,.5),(2.6,.9)],(c[0],t,c[1]),'#fbfaf5',24); m.torno('vidro_simples',[(1.2,0),(1.2,2)],(c[0],t+.9,c[1]),'#ffe9a8',16); m.torno('ferro',[(1.6,0),(1.2,.6),(.2,1.2),(0,1.8)],(c[0],t+2.9,c[1]),'#b3261e',16)
def galo(m,c,y,dir,vao,esc=1.0):
    """Galo gigante do carnaval, montado sobre a ponte: os karts passam entre as pernas"""
    ex=np.array([-dir[1],dir[0]]); ez=-np.asarray(dir); M=np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]]
    if np.linalg.det(M)<0: M[:,0]*=-1
    CO=['#e4262c','#ffc713','#1f64d6','#1fa34a','#f26a1b','#8e2fc4','#ff5fa2','#17b6c4']
    with m.com(M,(c[0],y,c[1])):
        g=vao/2+1.5
        for s in(-1,1):
            m.caixa('tecido_pop',(s*g,.8,0),(2.6,1.8,4.6),CO[2]); m.caixa('tecido_pop',(s*g,1.75,0),(2.9,.2,4.9),CO[1])
            m.tubo('plastico',[(s*g,1.7,0),(s*g*.96,5,-.5),(s*g*.62,9,.2)],[.62,.55,1.25],'#ffb01f',14)
            for q in(-.7,0,.7): m.tubo('plastico',[(s*g,2,0),(s*g+q*.7,2.1,1.5),(s*g+q*1.3,1.9,2.6)],[.36,.3,.08],'#ffb01f',10)
            m.tubo('plastico',[(s*g,2.2,0),(s*g,2.1,-1.6)],[.32,.1],'#ffb01f',8)
        # corpo: grade com faixas de retalhos coloridos
        def corpo(P): Q=P.copy(); k=(P[...,1]+5)/10; Q[...,2]+=np.sin(k*2.2)*2.2-.6; Q[...,0]*=1.05-.25*k; return Q
        n,mm=48,32; u=np.linspace(-math.pi,math.pi,n+1); v=np.linspace(-math.pi/2,math.pi/2,mm+1); U,V=np.meshgrid(u,v); P=np.stack([np.cos(V)*np.cos(U)*4.9,np.sin(V)*5.2,-np.cos(V)*np.sin(U)*5.6],-1); P=corpo(P)
        idx=((np.floor((U+math.pi)/(2*math.pi)*16)+np.floor((V+math.pi/2)/math.pi*12)*3)%8).astype(int); K=np.array([cor(q) for q in CO])[idx]; m.grade('tecido_pop',P+[0,13,0],K,np.stack([U*5,-V*5],-1))
        # peito, pescoço e cabeça
        for i in range(9): 
            k=i/8; m.torno('tecido_pop',[(3.3-1.7*k,0),(3.55-1.7*k,.35),(2.9-1.55*k,1.25)],(0,16+i*.82,1.6+k*1.6),CO[i%8],26,duro=60)
        m.esfera('tecido_pop',(0,24.2,3.7),(1.75,1.9,2.0),'#fff4d8',22,14)
        m.torno('plastico',[(0,0),(0,0)],(0,0,0),CO[0],3) if False else None
        with m.com(rotX(math.pi/2),(0,24,5.2)): m.torno('plastico',[(.85,0),(.7,.7),(.35,1.6),(0,2.3)],(0,0,0),'#ffb01f',16,duro=60)
        for s in(-1,1):
            m.esfera('plastico',(s*1.35,24.8,4.7),(.55,.62,.45),'#ffffff'); m.esfera('plastico',(s*1.52,24.85,5.05),(.28,.32,.22),'#101010',10,8); m.esfera('plastico',(s*.5,22.5,5.6),(.42,1.0,.36),CO[0])
        for i in range(6): a=-.6+i*.42; m.esfera('plastico',(0,26.2+math.sin(i*.7)*.7,5-i*.95),(.42,1.15,.75),CO[0])
        # asas
        for s in(-1,1):
            for i in range(9): 
                a=.2+i*.13; m.tubo('tecido_pop',[(s*4.4,14.5-i*.32,1.8-i*.35),(s*(5.7+i*.12),13-i*.55,-.4-i*.55),(s*(5.2+i*.1),11.2-i*.35,-2.6-i*.7)],[.62,.72,.1],CO[(i*3)%8],10)
        # cauda em leque
        for i in range(17):
            a=(i-8)/8*1.15; r=[0,.35,.7,1]; L=11-abs(i-8)*.35
            p=[(math.sin(a)*L*q*.95,13.2+math.cos(a)*L*(q-.25*q*q)*1.15+q*1.5,-4.2-q*4.2+q*q*1.4) for q in r]; m.tubo('tecido_pop',p,[.4,.85,.95,.12],CO[i%8],10)
        with m.com(np.eye(3),(0,26.6,3.6)): sombrinha(m,2.6)
def sombrinha(m,r=.55,cabo=True,mat='tecido_pop'):
    CO=['#e4262c','#ffd21a','#1f64d6','#1fa34a']
    n=8; h=r*.42
    for i in range(n):
        a=np.linspace(i,i+1,5)/n*2*math.pi; t=np.linspace(.02,1,6); T,A=np.meshgrid(t,a,indexing='ij'); s=1-.09*np.sin((A*n/(2*math.pi)-i)*math.pi)*T**3
        P=np.stack([np.cos(A)*T*r*s,h*(1-T**2)+r*.55,-np.sin(A)*T*r*s],-1); m.grade(mat,P,CO[i%4]); m.grade(mat,P-[0,.01,0],cor(CO[i%4],.8),inv=True)
    if cabo: m.tubo('madeira',[(0,-r*.55,0),(0,r*1.02,0)],r*.03,'#d9b483',6)
def caranguejo_mon(m,c,y,rot,esc=3.2):
    """Escultura do caranguejo na Rua da Aurora"""
    with m.com(rotY(rot)*esc,(c[0],y,c[1])):
        co='#c2402a'; m.caixa('concreto',(0,.12,0),(3.2,.3,2.4),'#cfcac0'); m.esfera('ceramica',(0,1.05,0),(1.05,.45,.75),co,22,12)
        for s in(-1,1):
            for i in range(4): z=-.5+i*.3; m.tubo('ceramica',[(s*.8,1,z),(s*1.4,1.45,z*1.5),(s*1.75,.3,z*2)],[.13,.11,.04],co,8)
            m.tubo('ceramica',[(s*.75,1.05,.5),(s*1.3,1.2,1.0),(s*1.0,1.5,1.5)],[.14,.15,.13],co,8); m.esfera('ceramica',(s*.95,1.65,1.75),(.26,.24,.45),co,12,8); m.esfera('ceramica',(s*.7,1.72,1.8),(.1,.14,.36),co,8,6)
            m.tubo('ceramica',[(s*.25,1.35,.6),(s*.28,1.7,.72)],.04,co,6); m.esfera('plastico',(s*.28,1.76,.72),.09,'#111111',8,6)
def portal_nassau(m,c,y,dir,vao):
    ex=np.array([-dir[1],dir[0]]); M=np.c_[[ex[0],0,ex[1]],[0,1,0],[-dir[0],0,-dir[1]]]
    if np.linalg.det(M)<0: M[:,0]*=-1
    with m.com(M,(c[0],y,c[1])):
        for s in(-1,1):
            x=s*(vao/2+1.4); m.caixa('pedra',(x,.7,0),(2.4,1.4,2.4),PEDRA); m.caixa('pedra',(x,3.6,0),(1.7,4.6,1.7),'#e6dcc4'); m.caixa('pedra',(x,6,0),(2.2,.4,2.2),PEDRA)
            m.torno('bronze',[(.75,0),(.6,.3),(.42,.9),(.5,1.5),(.62,2.1),(.35,2.5),(.2,2.65)],(x,6.2,0),'#4d6b5a',14,duro=60); m.esfera('bronze',(x,9.1,0),(.28,.36,.3),'#4d6b5a'); m.tubo('bronze',[(x-s*.45,8.3,0),(x-s*1.0,8.7,.5),(x-s*1.1,9.7,.6)],[.18,.14,.1],'#4d6b5a',8); m.tubo('bronze',[(x+s*.5,8.2,0),(x+s*.75,7.4,.3)],[.17,.12],'#4d6b5a',8)
def texto(m,mat,txt,h,prof,col,esp=0,fonte='DejaVu Sans'):
    """letras 3D centradas em x, base y=0, virado para +z"""
    from matplotlib.textpath import TextPath; from matplotlib.font_manager import FontProperties
    x=0; fp=FontProperties(family=fonte,weight='bold'); L=[]
    for ch in txt:
        if ch==' ': L.append((x,Polygon())); x+=38+esp; continue
        tp=TextPath((0,0),ch,size=100,prop=fp); a=TextPath((0,0),ch+'|',size=100,prop=fp).get_extents().x1-TextPath((0,0),'|',size=100,prop=fp).get_extents().x1
        g=Polygon()
        for q in tp.to_polygons(): 
            if len(q)>3: g=g.symmetric_difference(Polygon(q).buffer(0))
        L.append((x,g)); x+=max(a,28)+esp
    e=h/73; cs=col if isinstance(col,list) else [col]
    if h<.8:      # letreiro de loja: só a face da frente, com contorno mais simples (as laterais têm 5 cm e ninguém vê)
        for i,(dx,g) in enumerate(L):
            for p in partes(shapely.affinity.translate(shapely.affinity.scale(g.simplify(1.3),e,e,origin=(0,0)),(dx-x/2)*e,0)) if not g.is_empty else []:
                t=triang(p)
                if not len(t): continue
                q=t.reshape(-1,2); P=np.c_[q,np.full(len(q),prof/2)].reshape(-1,3,3); k=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0])[:,2]<0; P[k]=P[k][:,::-1]; m.tris(mat,P,cs[i%len(cs)],P[:,:,:2])
        return x*e
    for i,(dx,g) in enumerate(L):
        if not g.is_empty: m.perfil(mat,shapely.affinity.translate(shapely.affinity.scale(g.simplify(.4),e,e,origin=(0,0)),(dx-x/2)*e,0),(0,0,-prof/2),(1,0,0),(0,1,0),(0,0,1),prof,cs[i%len(cs)])
    return x*e
