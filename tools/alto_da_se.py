"""Quatro marcos do Alto da Sé, em Olinda: a Catedral da Sé, a caixa d'água modernista, o observatório e o Museu de Arte Sacra.
Referencial de cada função: origem no chão, no meio da fachada principal; x para a direita de quem olha, y para cima, z para fora. Metros."""
import math, numpy as np, shapely, shapely.affinity, shapely.ops
from shapely.geometry import Polygon, LineString, Point, box
from malha import *
from casario import contorno, folha, rasas
X,Y,Z=(1,0,0),(0,1,0),(0,0,1); PI=math.pi
# ---- cor e manchas -------------------------------------------------------------------------------------------------
def _h(i,j,s): v=np.sin(i*127.1+j*311.7+s*74.7)*43758.5453; return v-np.floor(v)
def ruido(x,y,s=0):
    """ruído suave de 0 a 1, sempre o mesmo para o mesmo ponto"""
    x,y=np.asarray(x,float),np.asarray(y,float); i,j=np.floor(x),np.floor(y); u,v=x-i,y-j; u,v=u*u*(3-2*u),v*v*(3-2*v)
    return (_h(i,j,s)*(1-u)+_h(i+1,j,s)*u)*(1-v)+(_h(i,j+1,s)*(1-u)+_h(i+1,j+1,s)*u)*v
def passo(a,b,x): t=np.clip((np.asarray(x,float)-a)/(b-a),0,1); return t*t*(3-2*t)
def tinta(a,b,t): t=np.clip(np.asarray(t,float),0,1)[...,None]; return np.array(cor(a))*(1-t)+np.array(cor(b))*t
# ---- peças de parede -----------------------------------------------------------------------------------------------
def lado(m,q,x,z):
    """referencial de uma fachada: f frente, d direita, t trás, e esquerda; (x,z) é o meio dela em planta"""
    return m.com(rotY(dict(f=0,d=PI/2,t=PI,e=-PI/2)[q]),(x,0,z))
def jamba(m,mat,poly,z0,z1,col,corta=None):
    """as faces de dentro de um vão, de z1 (frente) a z0 (fundo); corta: não faz a peça de baixo"""
    c=np.asarray(shapely.geometry.polygon.orient(poly).exterior.coords)[:,:2]
    for a,b in zip(c,c[1:]):
        if corta is not None and a[1]<corta and b[1]<corta: continue
        m.quad(mat,(*a,z1),(*b,z1),(*b,z0),(*a,z0),col)
def forma(t,xc,w,a,b,n=8): return Polygon([(x+xc,y) for x,y in contorno(t,w,a,b,n)]).buffer(0)
def anel(m,mat,poly,e,z,p,col,corta=None):
    r=poly.buffer(e,join_style='mitre',mitre_limit=2.2).difference(poly)
    if corta is not None: r=r.difference(box(-99,-99,99,corta))
    m.perfil(mat,r,(0,0,z),X,Y,Z,p,col)
def parede(m,poly,vaos,col,z=0.,mat='parede'):
    """parede lisa em z, com os vãos recortados"""
    p=poly.difference(shapely.union_all(vaos)) if vaos else poly; t=triang(p)
    if len(t): q=t[:,::-1].reshape(-1,2); m.add(mat,np.c_[q,np.full(len(q),z)],np.tile([0,0,1.],(len(q),1)),np.c_[q[:,0],-q[:,1]],cor(col),np.arange(len(q)))
def muro(m,a,b,y0,y1,col,mat='parede'):
    """pano vertical de a até b em planta (x,z), da esquerda para a direita de quem olha de fora; y1 pode ser (alto em a, alto em b)"""
    ya,yb=(y1,y1) if np.isscalar(y1) else y1; L=math.hypot(b[0]-a[0],b[1]-a[1]); m.quad(mat,(a[0],y0,a[1]),(b[0],y0,b[1]),(b[0],yb,b[1]),(a[0],ya,a[1]),col,[(0,-y0),(L,-y0),(L,-yb),(0,-ya)])
def corre(m,mat,P,perf,y,col,fecha=False,tampas=False):
    """perfil [(saída, altura)…] corrido por um caminho em planta [(x,z)…], cantos em meia-esquadria; de fora se vê o caminho da esquerda para a direita. col pode ser uma lista, uma cor por trecho do perfil"""
    P=[np.array(p,float) for p in P]; n=len(P); seg=n if fecha else n-1; D=[(P[(i+1)%n]-P[i]) for i in range(seg)]; Nn=[np.array([-d[1],d[0]])/np.hypot(*d) for d in D]; O=[]
    for i in range(n):
        a=Nn[(i-1)%seg] if fecha or i>0 else None; b=Nn[i%seg] if fecha or i<seg else None; a=b if a is None else a; b=a if b is None else b; O.append((a+b)/(1+a@b))
    for k,((a0,b0),(a1,b1)) in enumerate(zip(perf,perf[1:])):
        c=col[k] if isinstance(col,list) else col
        for i in range(seg):
            j=(i+1)%n; q=[P[i]+a0*O[i],P[j]+a0*O[j],P[j]+a1*O[j],P[i]+a1*O[i]]; m.quad(mat,*[(p[0],y+h,p[1]) for p,h in zip(q,(b0,b0,b1,b1))],c)
    if tampas and not fecha:
        t=triang(Polygon(perf).buffer(0)).reshape(-1,2)
        for i,s in((0,1),(n-1,-1)): Q=np.stack([P[i][0]+t[:,0]*O[i][0],y+t[:,1],P[i][1]+t[:,0]*O[i][1]],-1).reshape(-1,3,3); m.tris(mat,Q[:,::s],col[len(col)//2] if isinstance(col,list) else col)
def quadra(cx,cz,hx,hz=None): hz=hx if hz is None else hz; return [(cx-hx,cz+hz),(cx+hx,cz+hz),(cx+hx,cz-hz),(cx-hx,cz-hz)]      # retângulo em planta, na ordem que `corre` pede
def tronco(m,mat,c,r0,r1,y0,y1,col,n=4,a0=PI/4,topo=False):
    """tronco de pirâmide de faces planas; r = raio até a quina; col pode ser uma função da face"""
    a=a0+np.arange(n+1)*2*PI/n
    for i in range(n):
        p=lambda r,y,q:(c[0]+r*math.cos(q),y,c[1]-r*math.sin(q)); m.quad(mat,p(r0,y0,a[i]),p(r0,y0,a[i+1]),p(r1,y1,a[i+1]),p(r1,y1,a[i]),col(i) if callable(col) else col)
    if topo and r1>.01: m.chapa(mat,Polygon([(c[0]+r1*math.cos(q),c[1]-r1*math.sin(q)) for q in a[:-1]]),y1,col(0) if callable(col) else col)
# ---- telhados ------------------------------------------------------------------------------------------------------
TELHA='#d9a98c'
def agua(m,a,b,c,d,col=TELHA,s=0,gx=1.9,gy=1.5,var=.30):
    """água de telhado: a-b é a beira (da esquerda para a direita de quem olha), c-d a cumeeira; a cor varia de telha queimada a telha nova"""
    a,b,c,d=(np.array(q,float) for q in(a,b,c,d)); e=(b-a)/np.linalg.norm(b-a); n=np.cross(b-a,d-a) if np.linalg.norm(np.cross(b-a,d-a))>1e-6 else np.cross(b-a,c-a); n/=np.linalg.norm(n); up=np.cross(n,e); H=max((d-a)@up,(c-a)@up)
    nu=max(1,round(max(np.linalg.norm(b-a),np.linalg.norm(c-d))/gx)); nv=max(1,round(H/gy)); u,v=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1)); u,v=u[...,None],v[...,None]
    P=(a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v; Q=P.reshape(-1,3); U=(Q-a)@e; V=H-(Q-a)@up; k=ruido(U*.23+s*7.3,V*.31+s*3.1,s)*.65+ruido(U*.9,V*1.1,s+5)*.35
    C=np.array(cor(col))*(1.04-var*passo(.75,.25,k)*1.6)[:,None]*(1-np.array([.0,.05,.09])*passo(.4,.8,k)[:,None]); i=np.arange(nv*(nu+1)).reshape(nv,nu+1)[:,:-1].ravel(); w=nu+1
    I=np.stack([i,i+1,i+w+1,i,i+w+1,i+w],-1).reshape(-1,3); A=np.linalg.norm(np.cross(Q[I[:,1]]-Q[I[:,0]],Q[I[:,2]]-Q[I[:,0]]),axis=1); m.add('telha',Q,np.tile(n,(len(Q),1)),np.c_[U,V],C,I[A>1e-6])
def fiada(m,a,b,linhas,col,passo_=.24,k=3,mat='telha',ma=0.,mb=0.):
    """fileira de telhas na beira, de a até b (da esquerda para a direita de quem olha de fora). linhas = [(saída, altura, onda)…]; ma, mb = 1 nos cantos em esquadria"""
    a,b=np.array(a,float),np.array(b,float); L=np.linalg.norm(b-a); e=(b-a)/L; o=np.cross(e,Y); o/=np.linalg.norm(o); n=max(2,round(L/passo_)); u=np.arange(n*k+1)/k; f=np.abs(np.sin(PI*u)); R=[]
    for sa,al,on in linhas: A,B=a-e*sa*ma,b+e*sa*mb; R.append(A+(B-A)*(u/n)[:,None]+o*sa+np.array(Y)*(al+on*f)[:,None])
    R=np.array(R); D=np.r_[0,np.cumsum(np.linalg.norm(np.diff(R[:,0],axis=0),axis=1))]; m.grade(mat,R,col,uv=np.stack([np.tile(u*L/n,(len(R),1)),np.tile(D[:,None],(1,len(u)))],-1))
def beira(m,a,b,col=TELHA,sai=.45,n=2,ma=0.,mb=0.,passo_=.25,alt=.13,k=3):
    """beira-seveira: n fiadas de telha saindo da parede e, em cima, a ponta das telhas de capa. a e b no alto da parede; o telhado começa em (saída sai, altura n*alt+.05)"""
    for i in range(n): s0,s1=sai*i/(n+.6),sai*(i+1)/(n+.6); fiada(m,a,b,[(s0,i*alt,0.),(s1,i*alt,.065),(s1,(i+1)*alt,0.)],cor(col,.78 if i%2 else .88),passo_,2,ma=ma,mb=mb)
    h=n*alt; fiada(m,a,b,[(sai*n/(n+.6),h,0.),(sai,h+.005,.06),(sai,h+.055,.075)],cor(col,.92),passo_,k,ma=ma,mb=mb)
def cume(m,pts,r=.13,col=TELHA): m.tubo('telha',pts,r,cor(col,.93),6,True)
# ---- cantaria ------------------------------------------------------------------------------------------------------
def pinaculo(m,c,y,h,col,k=1.):
    """pináculo de pedra: dado, capinha, dado menor, pirâmide esguia e bola"""
    l=h*.285*k; x,z=c; m.caixa('pedra',(x,y+h*.12,z),(l,h*.24,l),col,faces='xXzZ'); m.caixa('pedra',(x,y+h*.262,z),(l*1.30,h*.045,l*1.30),cor(col,.78)); m.caixa('pedra',(x,y+h*.325,z),(l*.86,h*.08,l*.86),col,faces='xXzZ')
    a=l*.475; m.chapa('pedra',box(x-a,z-a,x+a,z+a),y+h*.362,cor(col,.7),baixo=True); tronco(m,'pedra',(x,z),a*1.414,l*.11,y+h*.362,y+h*.935,col); m.esfera('pedra',(x,y+h*.955,z),h*.050,cor(col,.8),6,4)
def silhar(m,x0,x1,y0,y1,z,claro,cores,s,fiada_=.58,junta=.035,mat='pedra',divide=.55,quina=0):
    """quina de pedra aparelhada: pedras soltas sobre o fundo rebocado, cada uma com o seu tom; quina: lado (-1 ou 1) em que encontra as pedras da face vizinha"""
    rng=np.random.default_rng(s); y=y0; F=z-.022; x0,x1=x0-.044*(quina<0),x1+.044*(quina>0); a,b=x0-.01+.032*(quina<0),x1+.01-.032*(quina>0); m.quad(mat,(a,y0-.01,F),(b,y0-.01,F),(b,y1,F),(a,y1,F),claro)
    while y<y1-.12:
        h=min(fiada_*rng.uniform(.78,1.2),y1-y); h=y1-y if y1-y-h<.25 else h; n=1 if rng.random()>divide else 2; c=[x0,x1] if n==1 else [x0,x0+(x1-x0)*rng.uniform(.36,.64),x1]
        for a,b in zip(c,c[1:]):
            j=junta/2; q=np.array(cor(cores[rng.integers(len(cores))]))*rng.uniform(.86,1.12); u,v=a+j*(not(quina<0 and a==x0)),b-j*(not(quina>0 and b==x1)); m.quad(mat,(u,y+j,z),(v,y+j,z),(v,y+h-j,z),(u,y+h-j,z),tuple(q))
        y+=h
# ====================================================================================================================
# CATEDRAL DA SÉ
# ====================================================================================================================
BR='#ece8de'; CT='#dca970'; CTE='#be8c56'; PE='#5d5548'; PC='#8d7f68'; VIN='#7d3a34'
PEDRAS=['#76685b','#8a7a69','#574d45','#a08d75','#81725f','#655a50','#ad9670']
CRUZEIRO=(-26.,.78,49.1,43.)      # pé do cruzeiro no referencial da Sé (x,y,z) e giro em graus: fica do outro lado da rua, na praça; None desliga
def cruzeiro(m):
    """cruzeiro de pedra da praça: 6,5 m de alto, pedestal de 2,28 m de lado e 2,24 m de alto, fuste de 0,30 m, braços de 2,4 m; tudo medido em duas fotos ajustadas, só o lado de trás é estimado"""
    a,b,c='#8d806c','#6c6253','#7a6f5f'; r=math.sqrt(2)/2
    P=[(0,2.28,b),(.21,2.26,b),(.21,2.12,a),(.42,2.20,a),(.64,2.10,a),(.86,1.88,c),(1.03,1.77,c),(1.08,2.10,b),(1.21,2.17,b),(1.26,2.08,b),(1.26,1.48,a),(1.43,1.47,a),(1.66,1.31,a),(1.66,1.25,b),(1.74,1.23,b),(1.74,.95,a),(1.82,.90,a),(1.92,.60,c),(2.07,.49,c),(2.11,.64,b),(2.24,.62,b),(2.24,.31,c),(5.62,.28,b)]
    tronco(m,'pedra',(0,0),2.9*r,2.9*r,-2.3,0.,b,topo=True)
    for (y0,l0,_),(y1,l1,k) in zip(P,P[1:]):
        if y1-y0>.001: tronco(m,'pedra',(0,0),l0*r,l1*r,y0,y1,k)
        elif l1<l0: m.chapa('pedra',box(-l0/2,-l0/2,l0/2,l0/2).difference(box(-l1/2+.01,-l1/2+.01,l1/2-.01,l1/2-.01)),y0,cor(k,1.06))
    m.caixa('pedra',(0,5.775,0),(2.4,.31,.31),cor(b,1.04)); tronco(m,'pedra',(0,0),.29*r,.29*r,5.93,6.21,b); m.caixa('pedra',(0,6.365,0),(.76,.31,.33),b)
def _mofo(s,forte,y0,y1,limpo=None,fx=1.):
    """densidade do mofo em cada ponto da parede (0 a 1): riscos de chuva, quase fechados em y1 e sumindo até y0; abaixo de `limpo` a parede foi repintada"""
    def f(x,y):
        n=ruido(x*2.1*fx+s*3.7,y*.30+s,s)*.34+ruido(x*5.6*fx+s,y*1.25,s+3)*.30+ruido(x*12.*fx+s,y*3.1,s+5)*.20+ruido(x*.9+9,y*.8+s,s+8)*.16; d=n+forte*(.42*passo(y0,y1,y)-.02)
        return d if limpo is None else np.where(y<limpo,0,d)
    return f
def manchado(m,poly,z,dens,niveis,px=.3,py=.42,base=('reboco',BR),fino=.05):
    """parede com manchas recortadas: niveis=[(limiar, material, cor)…] do mais claro ao mais escuro, tirados da densidade dens(x,y); base=None desenha só as manchas"""
    x0,y0,x1,y1=poly.bounds; xs=np.linspace(x0,x1,max(2,round((x1-x0)/px))+1); ys=np.linspace(y0,y1,max(2,round((y1-y0)/py))+1); V=dens(*np.meshgrid(xs,ys)); R=[(poly,*base)] if base else []
    for lim,mat,c in niveis:
        W=V-lim; C=[]
        for j in range(len(ys)-1):
            for i in range(len(xs)-1):
                q=[(xs[i],ys[j],W[j,i]),(xs[i+1],ys[j],W[j,i+1]),(xs[i+1],ys[j+1],W[j+1,i+1]),(xs[i],ys[j+1],W[j+1,i])]; p=[]
                if max(k[2] for k in q)<=0: continue
                for a,b in zip(q,q[1:]+q[:1]):
                    if a[2]>0: p.append(a[:2])
                    if (a[2]>0)!=(b[2]>0): t=a[2]/(a[2]-b[2]); p.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
                if len(p)>2: C.append(Polygon(p))
        if not C: continue
        D=shapely.unary_union(C).buffer(.004,join_style='mitre').simplify(fino).buffer(0); D=shapely.union_all([g for g in partes(D) if g.area>.02]); R.append((D,mat,c))
    for i,(g,mat,c) in enumerate(R):
        g=g.intersection(poly) if i or not base else g
        if i+1<len(R): g=g.difference(R[i+1][0])
        t=triang(g)
        if len(t): q=t[:,::-1].reshape(-1,2); m.add(mat,np.c_[q,np.full(len(q),z)],np.tile([0,0,1.],(len(q),1)),np.c_[q[:,0],-q[:,1]],cor(c),np.arange(len(q)))
def _torre(m,esq):
    """uma das torres, cada uma com as suas medidas (a da direita é maior, mais funda e tem a sineira recuada): corpo, sineira vazada por quatro arcos, agulha de oito faces e quatro pináculos"""
    s=11 if esq else 23; fora='e' if esq else 'd'; dentro='d' if esq else 'e'; cx,hx,hz=(-13.12,3.18,3.25) if esq else (12.93,3.33,3.75); cz=-hz; R=dict(f=(cx,0.),d=(cx+hx,cz),t=(cx,-2*hz),e=(cx-hx,cz))
    def fim(x,k,ya,yb_): p=[(x,ya,.094),(x,ya,.04),(x,yb_,.04),(x,yb_,.094)]; m.quad('pedra',*(p if k>0 else p[::-1]),'#5b5349')      # fecha a ponta das pedras nas quinas de trás
    # corpo
    for q in 'fdte':
        h=hx if q in 'ft' else hz; qi=h-1.12; yb=-4. if q in('f',fora) else (9.0 if q==dentro else 6.4); fr=q=='f'
        with lado(m,q,*R[q]):
            V=[]
            for a,b,cl in(((2.72,3.97,True),(8.30,9.46,False)) if fr else ()):
                x=-.73 if esq else .76; v=box(x-.12,a,x+.12,b); V.append(v); jamba(m,'moldura',v,-.45,0.,CT if cl else PC); m.quad('esq_escura',(x-.12,a,-.45),(x+.12,a,-.45),(x+.12,b,-.45),(x-.12,b,-.45),'#1a1714'); w=box(x-.30,a-.19,x+.30,b+.19); m.perfil('moldura',w.difference(v),(0,0,0),X,Y,Z,.05,CT if cl else PC)
            pw=box(-qi-.01,yb,qi+.01,13.2); pw=pw.difference(shapely.union_all(V)) if V else pw
            if esq and q==fora:      # cicatriz em forma de gota no reboco do lado da rua
                gt=shapely.union_all([Point(.93,9.08).buffer(.60,5),Point(.84,7.60).buffer(.14,3)]).convex_hull; pw=pw.difference(gt); jamba(m,'moldura',gt,-.13,0.,'#6a5f54'); parede(m,gt,[],'#a39382',-.13,'reboco')
            if fr: manchado(m,pw,0.,_mofo(s,.50,.5,14.5,1.95),[(.640,'reboco','#a8a49b'),(.690,'cimento','#dad8d2' if esq else '#efede8')],.18,.27,fino=.035)
            elif q==fora: manchado(m,pw,0.,_mofo(s+1,.62 if esq else .55,7.4 if esq else 2.,14.,None,1.),[(.60,'reboco','#aaa59b'),(.645,'cimento','#b4afa6' if esq else '#c9c5bc')],.20 if esq else .26,.30 if esq else .40,fino=.04 if esq else .06)
            elif q==dentro: manchado(m,pw,0.,_mofo(s+2,.98,8.,14.),[(.58,'reboco','#8f8a80'),(.63,'cimento','#87827a')],.24,.34,fino=.05)
            else: parede(m,pw,[],'#a8a398',0.,'reboco')
            for k in(-1,1):      # quinas: fundo amarelo, pedra escura à vista
                a,b=sorted((k*qi,k*(h+.05))); m.perfil('moldura',box(a,yb,b,13.2),(0,0,-.02),X,Y,Z,.07,CT)
                if fr or q==fora: e0,e1=sorted((k*(qi+.27),k*(h+.05)) if esq else (k*(qi+.21),k*(h-.30))); silhar(m,e0,e1,1.95,13.16,.094,'#b39c7c' if esq else '#5a5046',PEDRAS if esq else PEDRAS[:3]+['#7d6d52','#3f3932'],s*7+k+ord(q),.60 if esq else .46,.03 if esq else -.004,quina=k*esq)
                else: silhar(m,min(a,b)+.08,max(a,b)-.02,max(yb,7.5),13.16,.094,'#6a5f50',['#5b5349','#4d463d','#6a6053'],s*5+k+ord(q),.8); fim(k*(h+.03),k,max(yb,7.5),13.16)
                if yb<0: m.perfil('moldura',box(a-.07,yb,b+.07,.42),(0,0,0),X,Y,Z,.14,CT); m.perfil('moldura',box(a-.035,.42,b+.035,.54),(0,0,0),X,Y,Z,.10,CTE)
    corre(m,'pedra',quadra(cx,cz,hx,hz),[(0,-.06),(.10,-.04),(.13,.03),(.24,.10),(.30,.15),(.30,.22),(-.80,.38)],13.15,[PE,'#6b5f4e','#5d5346',PE,'#4d463c','#4a443b'],True)
    # sineira: quatro arcos em paredes de mais de um metro; na da direita a luz passa de lado a lado, a da esquerda é fechada atrás
    bx,bz,Hx,Hz,la,ya,y1=(-13.25,-3.18,2.94,3.08,1.56,16.80,17.16) if esq else (13.06,-3.95,3.175,3.45,1.47,16.70,17.34); R=dict(f=(bx,bz+Hz),d=(bx+Hx,bz),t=(bx,bz-Hz),e=(bx-Hx,bz)); y0,pr,IN=13.4,1.15 if esq else 1.05,'#4a3c2d'
    for q in 'fdte':
        H=Hx if q in 'ft' else Hz; qi=H-.98
        with lado(m,q,*R[q]):
            v=forma('c',(.14 if q=='f' else 0.) if esq else (.15 if q=='e' else 0.),la+.04*(q=='e'),y0-.02,ya,9); jamba(m,'moldura',v,-pr,0.,cor(CTE,.86),y0+.05); anel(m,'moldura',v,.25,0.,.06,CT,y0-.02)
            if esq and q in 'dt': parede(m,v,[],'#1f1914',-pr+.03,'esq_escura')
            with m.com(rotY(PI),(0,0,-pr)): w=box(pr-H,y0,H-pr,y1); parede(m,shapely.affinity.scale(w if esq and q in 'dt' else w.difference(v),-1,1,origin=(0,0)),[],IN,0.,'reboco')
            pw=box(-qi-.01,y0,qi+.01,y1).difference(v); parede(m,pw,[],'#c3beb3',0.,'reboco') if q=='t' else manchado(m,pw,0.,_mofo(s+40+ord(q)%5,.60,y0+2.1,y0-.4),[(.655,'reboco','#a39e94'),(.70,'cimento','#d2cec5')],.20,.24,fino=.045)
            for k in(-1,1):
                a,b=sorted((k*qi,k*(H+.05))); m.perfil('moldura',box(a,y0,b,y1),(0,0,-.02),X,Y,Z,.07,CT)
                if esq and q!='t': silhar(m,*sorted((k*(qi+.33),k*(H+.05))),y0+.05,y1-.22,.094,'#b39c7c',PEDRAS[1:5],s*3+k+ord(q),.52,quina=0 if (q,k) in(('d',1),('e',-1)) else k); (q,k) in(('d',1),('e',-1)) and fim(k*(H+.05),k,y0+.05,y1-.22)
                elif q!='t': manchado(m,box(a,y0,b,y0+1.3),.072,_mofo(s+70+k+ord(q)%7,.80,y0+1.5,y0-.2),[(.60,'moldura','#8f7a55'),(.68,'pedra','#5b5244')],.17,.20,None,.03)
    m.chapa('concreto',box(bx-Hx,bz-Hz,bx+Hx,bz+Hz),13.52,'#6b6256'); m.chapa('reboco',box(bx-Hx+pr,bz-Hz+pr,bx+Hx-pr,bz+Hz-pr),y1,'#3a2f25',baixo=True); Q=quadra(bx,bz,Hx,Hz)
    fr,lb,lt,S=(.53,.75,.98,.40) if esq else (.61,.77,1.02,.45)      # fim do friso, lábio de baixo, lábio de cima e saída da cornija
    corre(m,'moldura',Q,[(-.04,0),(.05,0),(.05,.15),(.09,.16),(.09,.20),(.05,.21),(.05,fr),(.12,fr+.03),(.20,fr+.08),(S-.07,lb-.04),(S-.07,lb)],y1,[CTE,CT,CTE,CT,CTE,CT,CTE,CT,CTE,CT],True); corre(m,'pedra',Q,[(S-.07,lb),(S-.03,lb+.02),(S-.03,lt-.07),(S,lt-.06),(S,lt),(-.6,lt+.09)],y1,['#4a443b','#6b6152','#3f3a33','#4f4940','#5a544b'],True)
    y=y1+lt+.09; m.chapa('concreto',box(bx-Hx+.6,bz-Hz+.6,bx+Hx-.6,bz+Hz-.6),y,'#77746e')
    if esq:      # travessas claras dentro da sineira
        for a,b in(((-.78,15.1),(.78,15.1)),((-.05,13.6),(-.05,15.1)),((-.7,13.6),(-.05,15.0)),((.75,13.6),(0.,15.05))): m.tubo('ferro',[(bx+.14+a[0],a[1],bz+Hz-.75),(bx+.14+b[0],b[1],bz+Hz-.75)],.022,'#a9b0b4',4,False)
    # agulha de oito faces
    ax,az,yl,yb=(-13.32,-3.15,18.76,24.16) if esq else (13.22,-4.08,19.22,24.55); q8=PI/8; rq=1/math.cos(q8); ap=2.59; tronco(m,'reboco',(ax,az),(ap-.10)*rq,(ap-.10)*rq,y,yl-.05,'#97979a',8,q8); tronco(m,'reboco',(ax,az),(ap-.10)*rq,ap*rq,yl-.05,yl,'#85837f',8,q8)
    r0,r1=ap*rq,.27; ap1=.27/rq; L=math.hypot(yb-yl,ap-ap1); w0,w1=r0*math.sin(q8),r1*math.sin(q8); up=np.array([0,(yb-yl)/L,-(ap-ap1)/L]); M0=np.c_[[1,0,0],up,np.cross([1,0,0],up)]
    for i in range(8):
        with m.com(rotY(i*PI/4),(ax,0,az)):
            with m.com(M0,(0,yl,ap)): manchado(m,Polygon([(-w0,0),(w0,0),(w1,L),(-w1,L)]),0.,lambda x,y,i=i:ruido(x*1.5+i*3.3,y*.5+i*7.+s,s)*.42+ruido(x*3.9+i,y*1.5,s+i)*.34+ruido(x*8.+i,y*3.4,s+2)*.24+(.02 if esq else .07),[(.50,'reboco','#a6a6a6' if esq else '#77777a'),(.58,'reboco','#8d8d8f' if esq else '#606063')],.24,.34,('reboco','#bdbcb8' if esq else '#8f8e8c'),.05)
        g=i*PI/4+q8; m.tubo('reboco',[(ax+r0*math.sin(g),yl+.02,az+r0*math.cos(g)),(ax+r1*math.sin(g),yb,az+r1*math.cos(g))],[.045,.025],'#8f8f90' if i%2 else '#6d6c6b',4,False)
    m.torno('pedra',[(.27,yb-.02),(.34,yb),(.34,yb+.08),(.23,yb+.11),(.12,yb+.27),(.11,yb+.34)],(ax,0,az),'#8d8a83',10); m.esfera('pedra',(ax,yb+.52,az),.235,'#a5a39c',10,7)
    px,pz,dx,dz=(-13.30,-3.12,2.73,2.80) if esq else (13.15,-4.03,2.97,3.23)
    for i,(u,v) in enumerate(((-1,1),(1,1),(1,-1),(-1,-1))): pinaculo(m,(px+u*dx,pz+v*dz),y-.08,2.45 if esq else 2.565,['#7d6d58','#85745c','#6f6351','#786a56'][i],.78)
def _almofada(m,x,y,w,h,z):
    """almofada de oito lados das portas da Sé: moldura em relevo e, no meio, a ponta de diamante estreita e alta"""
    o=[(-.5,-.28),(-.28,-.5),(.28,-.5),(.5,-.28),(.5,.28),(.28,.5),(-.28,.5),(-.5,.28)]; P=lambda k,q:[(x+a*w*k,y+b*h*k,z+q) for a,b in o]
    for (k0,z0),(k1,z1),c in(((1.,0.),(.93,.045),1.08),((.93,.045),(.85,.04),.95),((.85,.04),(.78,.004),.74)):
        A,B=P(k0,z0),P(k1,z1)
        for i in range(8): m.quad('madeira',A[i],A[(i+1)%8],B[(i+1)%8],B[i],cor(VIN,c))
    _diamante(m,[(x+a*w,y+b*h) for a,b in((0,-.37),(.21,-.26),(.21,.26),(0,.37),(-.21,.26),(-.21,-.26))],z)
def _diamante(m,A,z):
    """ponta de diamante: tronco de base A (contorno anti-horário)"""
    n=len(A); c=np.mean(A,0); B=[c+(np.array(p)-c)*(.45,.66) for p in A]
    for i in range(n): k=(i+1)%n; m.quad('madeira',(*A[i],z+.002),(*A[k],z+.002),(*B[k],z+.075),(*B[i],z+.075),cor(VIN,1.08))
    m.tris('madeira',np.array([[(*B[0],z+.075),(*B[i],z+.075),(*B[i+1],z+.075)] for i in range(1,n-1)]),cor(VIN,1.06))
def _portada(m):
    """portada de pedra: porta em arco, dois pares de colunas jônicas sobre pedestais, entablamento ressaltado"""
    w=3.12; v=forma('c',0,w,-.02,5.06,14); jamba(m,'moldura',v,-.42,.12,CT,.05); parede(m,box(-3.35,-.4,3.35,5.36),[v],CT,.12,'moldura')
    for x in(-3.35,3.35): s=1 if x>0 else -1; m.quad('moldura',*[(x,y,z) for y,z in(((-.4,.12),(-.4,0),(5.36,0),(5.36,.12)) if s>0 else ((-.4,0),(-.4,.12),(5.36,.12),(5.36,0)))],CT)
    ar=forma('c',0,w,3.5-.001,5.06,14); r=ar.buffer(.30,join_style='mitre').difference(ar).intersection(box(-9,3.5,9,9)); m.perfil('moldura',r,(0,0,.11),X,Y,Z,.035,CT); r=ar.buffer(.30,join_style='mitre').difference(ar.buffer(.22,join_style='mitre')).intersection(box(-9,3.5,9,9)); m.perfil('moldura',r,(0,0,.145),X,Y,Z,.022,CTE)
    for s in(-1,1): m.caixa('moldura',(s*1.70,3.42,.16),(.34,.16,.14),CT,faces='xXYyZ')
    # folhas vermelhas com almofadas de oito lados
    parede(m,forma('c',0,w,.0,5.06,14),[],VIN,-.285,'madeira'); m.caixa('madeira',(0,2.52,-.26),(.10,5.04,.07),cor(VIN,.82),faces='xXZ')
    for s in(-1,1):
        for y in(.98,2.36): _almofada(m,s*.745,y,.93,1.23,-.285)
        a=np.linspace(0,1.352,8); C=[(.40,3.25),(1.08,3.25),(1.24,3.40),*[(1.28*math.cos(t),3.5+1.28*math.sin(t)) for t in a],(.28,3.40)]; q=Polygon([(s*x,y) for x,y in C]); m.perfil('madeira',q.difference(q.buffer(-.07,join_style='mitre')),(0,0,-.29),X,Y,Z,.05,cor(VIN,1.10)); parede(m,q.buffer(-.07,join_style='mitre').difference(q.buffer(-.115,join_style='mitre')),[],cor(VIN,.66),-.263,'madeira')      # a de cima segue o arco
        D=[(s*x,y) for x,y in((.76,3.45),(1.02,3.66),(.98,4.02),(.82,4.32),(.62,4.46),(.47,4.30),(.47,3.68))]; _diamante(m,D[::s],-.285)
    m.caixa('cimento',(0,-.02,.28),(3.5,.14,.62),'#a39b8e',faces='xXYZ')
    # pedestais e colunas
    for s in(-1,1):
        cx=s*2.515; m.caixa('moldura',(cx,.39,.40),(1.40,1.58,.78),CT,faces='xXZ'); m.caixa('moldura',(cx,-.10,.42),(1.60,.56,.90),CT,faces='xXYZ'); m.caixa('moldura',(cx,1.18,.42),(1.56,.14,.88),CTE,faces='xXYyZ')
        for x in(2.15,2.88):
            c=(s*x,1.25,.44); a=.235
            m.caixa('moldura',(c[0],1.30,c[2]),(.62,.10,.62),CT,faces='xXYzZ'); m.torno('moldura',[(.31,.10),(.32,.14),(.29,.19),(.245,.22),(.235,.26),(.235,1.12),(.255,1.14),(.255,1.21),(.232,1.23),(.205,3.42),(.235,3.44),(.235,3.51),(.20,3.53),(.20,3.72)],c,CT,12)
            for u in(-1,1):
                with m.com(rotX(PI/2),(c[0]+u*.235,5.02,c[2]-.20)): m.torno('moldura',[(.135,0),(.135,.46),(.08,.46),(.08,.43),(0,.45)],(0,0,0),CT,7)
            m.caixa('moldura',(c[0],5.10,c[2]),(.44,.13,.44),CTE,faces='xXyzZ'); m.caixa('moldura',(c[0],5.255,c[2]),(.72,.19,.58),CT,faces='xXyzZ')
    # entablamento
    P=[(-3.36,0),(-3.36,.76),(-1.68,.76),(-1.68,.24),(1.68,.24),(1.68,.76),(3.36,.76),(3.36,0)]; y=5.35
    for a,b,z in((-3.36,-1.68,.76),(1.68,3.36,.76),(-1.68,1.68,.24)): m.chapa('moldura',box(a,.0 if z>.5 else .12,b,z),y,CTE,baixo=True)
    corre(m,'moldura',P,[(0,0),(0,.13),(.025,.13),(.025,.26),(.06,.28),(.06,.32),(.01,.33),(.01,.62),(.06,.66),(.12,.70),(.15,.76),(.28,.79),(.28,.85)],y,[CT,CTE,CT,CTE,CT,CTE,CT,CT,CTE,CT,CTE,CT])
    corre(m,'pedra',P,[(.28,.85),(.31,.86),(.31,.91),(.02,.97)],y,['#7d6f59','#5f5547','#6b6050']); q=Polygon([(a,b) for a,b in P]); m.chapa('pedra',q.buffer(.03,join_style='mitre'),y+.955,'#6b6050')
def _frente(m):
    """corpo central: parede, portas, janelas, pilastras, entablamento, ático com frontão e óculo, aletas"""
    pt=[box(s*7.3-.975,-.02,s*7.3+.975,3.3) for s in(-1,1)]; ja=[box(s*7.3-.655,6.32,s*7.3+.655,7.98) for s in(-1,1)]; po=box(-3.3,-.5,3.3,5.3)
    XE,XD=-9.93,9.59; parede(m,box(XE-.02,-4,XD+.02,8.1),pt+ja+[po],BR)      # XE, XD: onde a frente encontra as torres
    for v in pt:
        x=(v.bounds[0]+v.bounds[2])/2; jamba(m,'moldura',v,-.34,0,CT,.0); anel(m,'moldura',v,.33,0,.08,CT,-.3); anel(m,'moldura',v,.07,.08,.03,CTE,0.); parede(m,v,[],VIN,-.255,'madeira'); m.caixa('madeira',(x,1.64,-.225),(.08,3.28,.06),cor(VIN,.8),faces='xXZ')
        m.caixa('moldura',(x,3.85,.05),(2.62,.44,.12),CT,faces='xXyZ'); corre(m,'moldura',[(x-1.33,0),(x-1.33,.10),(x+1.33,.10),(x+1.33,0)],[(0,0),(.05,.04),(.08,.10),(.22,.14),(.22,.19)],4.05,[CTE,CT,CTE,CT]); corre(m,'pedra',[(x-1.33,0),(x-1.33,.10),(x+1.33,.10),(x+1.33,0)],[(.22,.19),(.24,.20),(.24,.24),(-.05,.30)],4.05,['#8a7a60','#7d6f59','#83745c']); m.caixa('cimento',(x,-.02,.12),(2.2,.12,.34),'#a39b8e',faces='xXYZ')
        for k in(-1,1):
            for y in(.60,1.62,2.64): _almofada(m,x+k*.49,y,.66,.82,-.255)
    for v in ja: x=(v.bounds[0]+v.bounds[2])/2; jamba(m,'moldura',v,-.30,0,CT); anel(m,'moldura',v,.24,0,.06,CT); parede(m,v,[],'#4a4038',-.28,'madeira'); _trelica(m,v,-.255,'#6d5f52',.20,.035)
    # pilastras
    for s in(-1,1):
        x=s*4.33; m.perfil('moldura',box(x-.6,.5,x+.6,7.66),(0,0,-.01),X,Y,Z,.15,CT); silhar(m,x-.34 if s>0 else x-.42,x+.44 if s>0 else x+.34,1.9 if s>0 else 2.2,7.1,.184,'#b3885a',['#c79c6c','#bb9468','#cfa271','#b48e66','#c49a72'],31+s,.55,.012,divide=.3)
        P=[(x-.6,0),(x-.6,.14),(x+.6,.14),(x+.6,0)]; corre(m,'moldura',P,[(.17,-1.),(.17,.40),(.10,.46),(.10,.53),(0,.58)],0,[CT,CTE,CT,CTE]); corre(m,'moldura',P,[(0,0),(.05,.03),(.05,.08),(.02,.10),(.02,.22),(.08,.28),(.14,.30),(.14,.41)],7.64,[CTE,CT,CTE,CT,CTE,CTE,CT])
    # entablamento de torre a torre, com ressaltos nas pilastras
    P=[(XE,0.)]; [P.extend([(x-.6,.0),(x-.6,.14),(x+.6,.14),(x+.6,.0)]) for x in(-4.33,4.33)]; P.append((XD,0.))
    corre(m,'moldura',P,[(.05,0),(.05,.28),(.10,.31),(.10,.36),(.045,.38),(.045,.80),(.10,.84),(.16,.92),(.32,.98),(.32,1.02)],8.03,[CT,CTE,CT,CTE,CT,CTE,CT,CTE,CT]); corre(m,'pedra',P,[(.32,1.02),(.38,1.04),(.38,1.14),(-.02,1.22)],8.03,['#6b6152','#4e483f','#625a4d']); t=Polygon([(0,0),(.05,0),(.05,.28),(.10,.31),(.10,.36),(.045,.38),(.045,.80),(.10,.84),(.16,.92),(.32,.98),(.32,1.02),(.38,1.04),(.38,1.14),(0,1.22)]); m.perfil('moldura',t,(XE,8.03,0),Z,Y,(-1,0,0),.004,CT); m.perfil('moldura',t,(XD,8.03,0),Z,Y,X,.004,CT)
    m.quad('moldura',(XE,8.03,0),(XD,8.03,0),(XD,8.03,.05),(XE,8.03,.05),CTE)
    # ático: pano branco com o óculo, pilastras, frontão
    F=lambda x:15.14-.68*abs(x); oc=Point(0,11.9).buffer(1.18,14); T=Polygon([(-4.9,9.2),(4.9,9.2),(4.9,13.1),(3.7,13.1),(0,15.2),(-3.7,13.1),(-4.9,13.1)]); parede(m,T,[oc],BR); m.perfil('moldura',Point(0,11.9).buffer(1.47,14).difference(oc),(0,0,0),X,Y,Z,.09,CT)
    with m.com(rotX(PI/2),(0,11.9,0)): m.torno('moldura',[(1.18,.02),(1.02,-.10),(.69,-.42)],(0,0,0),cor(CT,.90),28); m.torno('moldura',[(1.24,.09),(1.24,.12),(1.18,.12),(1.18,.09)],(0,0,0),CTE,28)
    parede(m,Point(0,11.9).buffer(.70,14),[],'#2a2624',-.42,'esq_escura'); [m.caixa('madeira',(x,11.9,-.40),(.03,2*math.sqrt(max(.01,.69**2-x*x)),.03),'#5b5148',faces='Z') for x in np.linspace(-.52,.52,6)]
    for s in(-1,1):
        x=s*4.33; m.perfil('moldura',box(x-.6,9.55,x+.6,12.62),(0,0,-.01),X,Y,Z,.15,CT); silhar(m,x-.02 if s<0 else x-.46,x+.46 if s<0 else x+.18,10.25 if s<0 else 10.1,11.75,.184,CT,['#8f7d68','#a48d72','#837360'],51+s,.5,.06 if s<0 else .02,divide=0.)
        P=[(-4.93,-1.05),(-4.93,.14),(-3.73,.14),(-3.73,0)] if s<0 else [(3.73,0),(3.73,.14),(4.93,.14),(4.93,-1.05)]; corre(m,'pedra',P,[(.10,0),(.10,.30),(.04,.36),(0,.38)],9.2,['#5f574b','#6b6152','#7a6e5c'])
        corre(m,'moldura',P,[(0,0),(.05,.03),(.05,.09),(.0,.11),(.0,.40),(.06,.46),(.12,.54),(.30,.60),(.30,.68)],12.62,[CTE,CT,CTE,CT,CTE,CT,CTE,CT]); corre(m,'pedra',P,[(.30,.68),(.38,.71),(.38,.92),(0,1.02)],12.62,['#625849','#544d43','#5d564b']); m.chapa('pedra',box(3.6 if s>0 else -4.93,-1.05,4.93 if s>0 else -3.6,.14),13.62,'#5d564b')
        a,b=((-4.93,-1.05),(-4.93,.0)) if s<0 else ((4.93,0.),(4.93,-1.05)); muro(m,a,b,9.2,12.66,cor(CT,.92),'moldura')
        pinaculo(m,(x+s*.06,-.30),13.60,2.14,'#8a7a62',.86)
    C=np.array([[1,0,0],[0,0,1],[0,1,0.]])      # empena: o mesmo `corre`, com a planta deitada no plano da fachada
    ag=math.atan(.68); L=[(-3.74,F(3.74)-.0),(0,15.14),(3.74,F(3.74)-.0)]; ca=math.cos(ag)
    with m.com(C): corre(m,'moldura',L,[(1.0*ca,.44),(.92*ca,.42),(.86*ca,.34),(.70*ca,.33),(.70*ca,.17),(.40*ca,.15),(.36*ca,.11),(.06*ca,.10),(.0,.07),(.0,.0)],0,[CTE,CT,CT,CTE,CT,CTE,CT,CTE,CT]); corre(m,'pedra',L,[(1.26*ca,-1.15),(1.26*ca,.50),(1.03*ca,.50),(1.0*ca,.44)],0,['#7f7c74','#575045','#4e483f'])
    m.caixa('pedra',(0,16.42,-.34),(.56,.44,.56),'#7a6f5e'); m.caixa('pedra',(0,16.66,-.34),(.66,.08,.66),'#5b5347'); m.caixa('madeira',(0,17.62,-.34),(.17,1.9,.17),'#4b443b',faces='xXYzZ'); m.caixa('madeira',(0,18.08,-.34),(1.38,.18,.15),'#4b443b')
    # aletas entre o ático e as torres
    for s in(-1,1):
        xt=-XE if s<0 else XD; A=[(4.93,9.2),(xt,9.2),(xt,9.68),(8.2,10.02),(6.6,10.42),(4.93,10.72)]; A=[(s*x,y) for x,y in A]; manchado(m,Polygon(A).buffer(0),-.06,_mofo(60+s,.66 if s>0 else .45,8.9,10.8),[(.60,'reboco','#aaa69c'),(.645,'cimento','#dad6cd')],.22,.17,fino=.04); K=sorted(A[2:])
        for (xa,ya),(xb,yb) in zip(K,K[1:]): m.quad('pedra',(xa,ya,.0),(xb,yb,.0),(xb,yb,-.66),(xa,ya,-.66),'#6e685e'); m.quad('pedra',(xa,ya-.07,.0),(xb,yb-.07,.0),(xb,yb,.0),(xa,ya,.0),'#5b554c'); m.quad('pedra',(xa,ya-.07,-.06),(xb,yb-.07,-.06),(xb,yb-.07,.0),(xa,ya-.07,.0),'#4a453d')
def _naves(m):
    """naves, capela-mor, bloco do fundo e telhados, medidos na foto do alto"""
    ZT={-1:-6.5,1:-7.5}; XT={-1:-9.94,1:9.60}; zf=-45.3; zn=-35.; W=16.2; yb=-4.; cz='#e2ddd2'; y=lambda x:10.65-.30*(abs(x)-5.1); xb=W+.42; yr=y(xb)      # naves laterais: uma água, de 10,65 m na nave a 7,13 m na beira
    # lado norte (junto da rua), com as duas janelinhas do fundo, e lado sul
    muro(m,(-W,zf),(-W,ZT[-1]),yb,yr-.29,BR); muro(m,(W,ZT[1]),(W,zf),yb,yr-.03,cz)
    for z in(-42.7,-39.2):
        with lado(m,'e',-W,z): m.perfil('moldura',box(-.52,.68,.52,2.12).difference(box(-.38,.82,.38,1.98)),(0,0,0),X,Y,Z,.05,BR); parede(m,box(-.38,.82,.38,1.98),[],VIN,.035,'madeira'); m.caixa('madeira',(0,1.4,.045),(.05,1.16,.03),cor(VIN,.8),faces='xXZ')
    with lado(m,'t',0,zf): parede(m,Polygon([(8.2,yb),(W,yb),(W,y(W)-.02),(8.2,y(8.2)-.02)]),[],cz)
    for s in(-1,1):
        zt,xt=ZT[s],XT[s]; a,b=((-xb,zf-.25),(-xb,zt)) if s<0 else ((xb,zt),(xb,zf-.25)); c=5.1*s; agua(m,(a[0],yr,a[1]),(b[0],yr,b[1]),(c,10.65,b[1]),(c,10.65,a[1]),TELHA,3+s)
        g=[(xt,zt),(xt,-.62),(-5.0,-.62),(-5.0,zt)] if s<0 else [(xt,-.62),(xt,zt),(5.0,zt),(5.0,-.62)]; agua(m,*[(x_,y(x_),z_) for x_,z_ in g],TELHA,8+s); cume(m,[(5.14*s,10.68,-.7),(5.14*s,10.68,zf)],.08)
    beira(m,(-W,yr-.31,zf-.25),(-W,yr-.31,ZT[-1]),TELHA,.42,2,0,0,.30); beira(m,(W,yr-.05,ZT[1]),(W,yr-.05,zf-.25),TELHA,.42,0,0,0,.52,.26,2)
    # nave central
    J=(-33.1,-26.2,-19.4,-12.5,-5.6); zm=(zn-.9)/2; L_=(-.9-zn)/2
    for s in(-1,1):
        with lado(m,'e' if s<0 else 'd',5.1*s,zm):
            V=[box(-s*(z-zm)-.32,11.0,-s*(z-zm)+.32,12.35) for z in J]; parede(m,box(-L_,10.3,L_,13.02),V,cz)
            for v in V: jamba(m,'moldura',v,-.3,0,CT); anel(m,'moldura',v,.15,0,.04,CT); parede(m,v,[],'#2a2622',-.29,'esq_escura')
        a,b=((-5.66,zn+.1),(-5.66,-.95)) if s<0 else ((5.66,-.95),(5.66,zn+.1)); agua(m,(a[0],13.05,a[1]),(b[0],13.05,b[1]),(0,16.32,b[1]),(0,16.32,a[1]),TELHA,14+s); c=5.1*s; beira(m,(c,13.0,a[1]),(c,13.0,b[1]),TELHA,.56,0,0,0,.32 if s<0 else .55,.26,2)
        # parapeito inclinado no fim da nave
        m.perfil('pedra',Polygon([(0,16.42),(5.75*s,13.05),(5.75*s,13.55),(0,16.98)]).buffer(0),(0,0,zn-.35),X,Y,Z,.6,'#8f8a80'); m.perfil('pedra',Polygon([(0,16.42),(5.75*s,13.05),(5.75*s,13.55),(0,16.98)]).buffer(0),(0,0,zn-.34),X,Y,(0,0,-1),.01,'#857f74'); m.perfil('reboco',Polygon([(0,10.5),(5.1*s,10.5),(5.1*s,13.45),(0,16.5)]).buffer(0),(0,0,zn-.2),X,Y,(0,0,-1),.08,cz); m.caixa('moldura',(5.2*s,12.0,zn-.05),(.9,3.2,.7),CT); pinaculo(m,(5.2*s,zn-.05),13.55,1.0,'#8a7a62',1.15)
    cume(m,[(0,16.36,-1.05),(0,16.36,zn+.25)],.15)
    # capela-mor, que entra no telhado do bloco do fundo, e o lanternim
    x0,x1,z0,z1=-8.2,W,-55.7,zf; e=.5; X0,X1,Z0,Z1=x0-e,x1+e,z0-e,z1+e; d=(Z1-Z0)/2; yt=10.72; hc=yt+d*.42; za=(Z0+Z1)/2; hk=hc+.04
    for s in(-1,1): a,b=((-6.4,za),(-6.4,zn-.3)) if s<0 else ((6.4,zn-.3),(6.4,za)); agua(m,(a[0],10.62,a[1]),(b[0],10.62,b[1]),(0,hk,b[1]),(0,hk,a[1]),TELHA,21+s)
    cume(m,[(0,hk+.03,zn-.4),(0,hk+.03,za)]); m.torno('reboco',[(.95,12.4),(.95,14.9),(1.12,14.98),(1.12,15.1),(.8,15.25),(.42,15.62),(.16,15.8),(.12,16.1),(0,16.15)],(0,0,-40.),'#dcd9d1',12)
    # bloco do fundo, de quatro águas
    muro(m,(x0,z0),(x0,z1),yb,yt-.03,BR); muro(m,(x1,z1),(x1,z0),yb,yt-.03,cz); muro(m,(x1,z0),(x0,z0),yb,yt-.03,cz); muro(m,(x0,z1),(x1,z1),6.8,yt-.03,cz)
    agua(m,(X0,yt,Z1),(X1,yt,Z1),(X1-d,hc,za),(X0+d,hc,za),TELHA,31); agua(m,(X1,yt,Z0),(X0,yt,Z0),(X0+d,hc,za),(X1-d,hc,za),TELHA,32); agua(m,(X0,yt,Z0),(X0,yt,Z1),(X0+d,hc,za),(X0+d,hc,za),TELHA,33); agua(m,(X1,yt,Z1),(X1,yt,Z0),(X1-d,hc,za),(X1-d,hc,za),TELHA,34)
    cume(m,[(X0+d,hc+.03,za),(X1-d,hc+.03,za)]); [cume(m,[(x_,yt+.03,z_),(xr,hc+.03,za)]) for x_,z_,xr in((X0,Z0,X0+d),(X0,Z1,X0+d),(X1,Z0,X1-d),(X1,Z1,X1-d))]
    P=quadra((x0+x1)/2,(z0+z1)/2,(x1-x0)/2,(z1-z0)/2)
    for p,q in zip(P,P[1:]+P[:1]): beira(m,(p[0],yt-.05,p[1]),(q[0],yt-.05,q[1]),TELHA,e,0,1,1,.42 if p[0]==x0 and q[0]==x0 else .6,.2,2)
def _trelica(m,poly,z,col,p,e,mat='madeira'):
    """treliça de ripas em xadrez diagonal, só a face da frente, recortada em poly"""
    x0,y0,x1,y1=poly.bounds; H=y1-y0; F=[]
    for s in(-1,1):
        for c in np.arange(x0-H,x1+H,p*1.414): F.append((LineString([(c,y0-.01),(c+s*(H+.02),y1+.01)]).buffer(e/2,cap_style='flat').intersection(poly),z+(.004 if s>0 else 0)))
    for f,zz in F:
        t=triang(f)
        if len(t): q=t[:,::-1].reshape(-1,2); m.add(mat,np.c_[q,np.full(len(q),zz)],np.tile([0,0,1.],(len(q),1)),np.c_[q[:,0],-q[:,1]],cor(col),np.arange(len(q)))
def _pilar(m,x,z,yc,y0,pn='',yp=0.):
    """pilar do adro, de 43 cm: dado de pedra, colarinho, pescoço fino e bola achatada; yc = altura do centro da bola; pn = faces com o painel rebaixado, que começa em yp"""
    a,b='#83776a','#6f6457'; t=yc-.47; g=.215; m.caixa('pedra',(x,(y0+t-.10)/2,z),(2*g,t-.10-y0,2*g),a,faces=''.join(k for k in'xXzZ' if k not in pn)); m.caixa('pedra',(x,t-.05,z),(.50,.10,.50),b); m.torno('pedra',[(.20,0),(.15,.06),(.09,.14),(.085,.21),(.13,.28),(.18,.32)],(x,t,z),a,7); m.esfera('pedra',(x,yc,z),(.24,.19,.24),b,10,6)
    for k in pn:
        q,u,v=dict(Z=('f',0,g),z=('t',0,-g),X=('d',g,0),x=('e',-g,0))[k]; r=box(-.145,yp,.145,t-.19)
        with lado(m,q,x+u,z+v): parede(m,box(-g,y0,g,t-.10),[r],a,0.,'pedra'); jamba(m,'pedra',r,-.024,0.,cor(a,.8)); parede(m,r,[],cor(a,.93),-.024,'pedra')
def _mureta(m,P,y0,y1,cb='#e4dfd3',capa='#7d7263',e=.36,h=.17,dentro=-.8):
    """mureta caiada com capa de pedra por um caminho em planta; y0 = até onde desce do lado de fora"""
    g=e/2; corre(m,'reboco',P,[(g,y0),(g,y1-h)],0,cb); corre(m,'pedra',P,[(g-.02,y1-h),(g+.05,y1-h),(g+.05,y1),(-g-.05,y1),(-g-.05,y1-h),(-g+.02,y1-h)],0,[cor(capa,.6),cor(capa,.68),capa,cor(capa,.8),cor(capa,.6)]); corre(m,'reboco',P,[(-g,y1-h),(-g,dentro)],0,cb)
def _adro(m):
    """adro de pedra: piso que cai 0,4 m até a escada, muretas caiadas com capa, dez pilares com bolas, soleiras, degraus e o terreirinho da direita"""
    Q=[(-16.1,.55,1.82),(-15.82,6.77,1.78),(-15.7,10.6,1.81),(-15.46,16.62,1.80),(-1.77,16.52,1.48),(3.9,16.40,1.47),(16.1,16.7,1.55),(15.85,10.55,1.58),(15.85,6.6,1.50),(15.5,.62,1.48)]      # x, z e centro da bola, triangulados
    H=lambda x,z:-.19*(1-z/16.6)+np.interp(x,[-15.5,-9.,-1.8,3.9,10.,16.1],[-.22,-.42,-.58,-.66,-.50,-.36])*z/16.6
    piso=Polygon([(-16.1,0),(-15.82,6.77),(-15.7,10.6),(-15.46,16.6),(-1.77,16.5),(3.9,16.4),(16.1,16.65),(15.85,10.55),(15.85,6.6),(15.5,.62),(15.5,0)]); XS=[-17,-9.,-1.8,3.9,10.,17.]
    for a,b in zip(XS,XS[1:]):
        for c,d in((0,5.5),(5.5,11.),(11.,17.)): m.chapa('cais',piso.intersection(box(a,c,b,d)),H,'#8f96b0')
    for i,(x,z,yc) in enumerate(Q): _pilar(m,x,z,yc,-5. if i in(5,6) else -4.,('x','x','x','xZ','XZ','xZ','Z','','','')[i],float(H(x,z))+.10)
    for i,j,ya,yb in((0,1,1.08,1.10),(2,3,1.13,1.12),(3,4,1.11,.87),(5,6,.80,.86),(6,7,.86,.90),(8,9,.84,.80)):
        a,b=np.array(Q[i][:2]),np.array(Q[j][:2]); L=np.hypot(*(b-a)); d=(b-a)/L; k=(yb-ya)/L
        with m.com(np.c_[[d[0],k,d[1]],[0,1,0],[-d[1],0,d[0]]],(a[0],ya,a[1])): _mureta(m,[(.2,0),(L-.2,0)],-6. if i>4 else -5.,0.,dentro=-1.8)
    # rodapé escuro da fachada, soleiras das três portas e passagem da esquerda
    m.caixa('pedra',(0,-.46,.075),(32.7,.90,.20),'#61584c',faces='xXYZ'); m.extrude('pedra',Polygon([(-1.70,0),(-1.70,.86),(-1.74,1.10),(-1.5,1.42),(-1.1,1.60),(1.1,1.60),(1.5,1.42),(1.74,1.10),(1.70,.86),(1.70,0)]),-.8,-.035,'#857b6f')
    for s in(-1,1): m.extrude('pedra',Polygon([(s*7.3+u,v) for u,v in((-1.4,0),(-1.4,.22),(-1.1,.46),(1.1,.46),(1.4,.22),(1.4,0))]),-.8,-.045,'#857b6f')
    q=Polygon([(-15.4,-.14),(-16.1,-.16),(-16.9,-.32),(-16.9,-4.),(-15.4,-4.)]); m.perfil('pedra',q,(0,0,6.98),X,Y,Z,3.41,'#837c71'); m.perfil('pedra',q,(0,0,6.98),X,Y,(0,0,-1),.004,'#837c71')
    # escada entre os dois pilares da frente, abrindo para baixo (os dois últimos degraus só aparecem se o chão for mais baixo que o real)
    E=[(-2.21,4.45,16.95,-.66),(-2.46,4.74,17.30,-.85),(-2.62,5.12,17.65,-1.05),(-2.80,5.42,18.00,-1.24),(-2.95,5.70,18.35,-1.43),(-3.10,5.95,18.70,-1.62)]
    for i,(a,b,z,y) in enumerate(E): m.extrude('pedra',Polygon([(a+.10,16.25),(b-.35,16.25),(b,z),(a,z)]),y-(.21 if i<5 else 2.),y,['#62584d','#6a5f54','#5c5349'][i%3])
    # terreirinho: muro alto com portão, piso e parapeito curvo
    K=[(28.,1.0),(28.15,3.1),(27.5,5.3),(26.2,7.3),(24.3,9.2),(22.,10.6),(19.4,11.35),(16.2,10.95)]; m.chapa('calcada',Polygon([(15.5,.0),(16.2,-2.27),(21.7,-.35),(28.,.9)]+K[1:]+[(15.85,10.7),(15.85,6.6),(15.5,.62)]).buffer(0),-.27,'#b5ab9a')
    _mureta(m,[(16.05,10.85)]+K[::-1],-5.,.70,e=.30)
    for a,b in(((16.2,-2.27),(21.55,-.35)),((23.75,.05),(28.,.9))):
        a,b=np.array(a),np.array(b); d=(b-a)/np.hypot(*(b-a)); nn=np.array([-d[1],d[0]])*.17; L=np.hypot(*(b-a)); M=np.c_[[d[0],0,d[1]],[0,1,0],[nn[0]/.17,0,nn[1]/.17]]
        with m.com(M,(a[0],0,a[1])): manchado(m,box(0,-5.,L,2.4),.17,_mofo(77,.45,.4,2.8),[(.62,'reboco','#cdc8bd')],.45,.45,fino=.06); m.caixa('reboco',(L/2,2.43,0),(L+.06,.08,.46),'#c9c4b8'); m.quad('reboco',(L,-5,-.17),(0,-5,-.17),(0,2.4,-.17),(L,2.4,-.17),'#dedacf'); [m.quad('reboco',*q,'#dedacf') for q in(((L,-5,.17),(L,-5,-.17),(L,2.4,-.17),(L,2.4,.17)),((0,-5,-.17),(0,-5,.17),(0,2.4,.17),(0,2.4,-.17)))]
    a,b=np.array((21.55,-.35)),np.array((23.75,.05)); muro(m,b,a,-5.,-.27,'#cfcabd','reboco')
    for i in range(1,15): p=a+(b-a)*i/15; m.caixa('ferro',(p[0],1.0,p[1]),(.03,2.4,.03),'#4c3a32',faces='xXzZ')
    for y_ in(.0,1.1,2.1): m.tubo('ferro',[(a[0],y_,a[1]),(b[0],y_,b[1])],.025,'#4c3a32',4,False)
def se(m):
    """Catedral da Sé: 32,8 m de frente (torres de 6,5 e 6,8 m), 55,7 m de fundo, cruz a 18,6 m e bolas das agulhas a 24,9 m, medidas em 7 fotos; estimados: fundos, lado sul, ressaltos menores e o que desce abaixo do adro"""
    _torre(m,True); _torre(m,False); _frente(m); _portada(m); _naves(m); _adro(m)
    if CRUZEIRO:
        g=math.radians(CRUZEIRO[3]); c_,s_=math.cos(g),math.sin(g)
        with m.com(np.c_[[c_,0,s_],[0,1,0],[-s_,0,c_]],CRUZEIRO[:3]): cruzeiro(m)
# ====================================================================================================================
# CAIXA D'ÁGUA
# ====================================================================================================================
def caixa_dagua(m):
    """Caixa d'água: lâmina de 15,0 x 6,0 m e 20,3 m de alto sobre pilotis de 4,7 m (25 m no total, proporção medida em 3 fotos); torre do elevador 2,6 x 3,0 m, 26,6 m; estimados: miolo do térreo, escada interna e fundo do elevador"""
    W,E,y0=15.0,6.0,4.7; h=W/2; BC='#eae6de'; BS='#d3cec3'; FU='#988b81'; T=y0+20.3; C=[3.35,6.56,9.70,12.78,15.86,18.96,20.3]; MB=.34; vg=.30; rec=.16
    def grelha(x0,x1,ya,yb,nx,ny,fu=FU):
        """painel de cobogó: fundo recuado com os furinhos do material e malha branca de geometria"""
        dx,dy=(x1-x0)/nx,(yb-ya)/ny; u=nx*9*.42; v=ny*8*.42; m.quad('cobogo',(x0,ya,-rec),(x1,ya,-rec),(x1,yb,-rec),(x0,yb,-rec),fu,[(0,v),(u,v),(u,0),(0,0)]); e=.08; f=.085
        for i in range(1,nx): x=x0+dx*i; m.caixa('reboco',(x,(ya+yb)/2,-rec+f/2),(e,yb-ya,f),BC,faces='xXZ')
        for j in range(1,ny): y=ya+dy*j; m.caixa('reboco',((x0+x1)/2,y,-rec+f/2-.008),(x1-x0,e,f),BC,faces='YyZ')
    def moldado(Q):
        for (a,b,c,d) in Q:
            v=box(a,b,c,d); jamba(m,'reboco',v,-rec,0,BS)
    # frente (leste, para a Sé): peitoril, galeria aberta, cinco faixas de cobogó e a faixa fina
    F=[];
    with lado(m,'f',0,0):
        for k in range(5): F.append((-h+MB,y0+C[k]+(0 if k else .0),h-MB,y0+C[k+1]-vg))
        t=(2*h-2*MB-2*.35)/3; Tt=[(-h+MB+i*(t+.35),y0+C[5],-h+MB+i*(t+.35)+t,T-.30) for i in range(3)]
        gal=(-h+MB,y0+1.52,h-MB,y0+C[0]-.38); parede(m,box(-h,y0,h,T),[box(*q) for q in F+Tt+[gal]],BC,0.,'reboco'); moldado(F+Tt); [grelha(*[q[i] for i in(0,2,1,3)],25,5) for q in F]; [grelha(*[q[i] for i in(0,2,1,3)],8,2) for q in Tt]
        a,b,c,d=gal; jamba(m,'concreto',box(*gal),-1.4,0,BS); parede(m,box(a,b,c,d),[],'#2b2826',-1.4,'concreto')
        for i in range(4): x=-h+.95+i*(2*h-1.9)/3; m.caixa('concreto',(x,(b+d)/2,-.42),(.72,d-b,.62),BC,faces='xXZ')
        for i in range(3): x=-h+.95+(i+.5)*(2*h-1.9)/3; m.caixa('concreto',(x-1.35,(b+d)/2,-1.0),(1.1,d-b,.8),BS,faces='xXZ')
    # fundo (oeste, para o museu): seis faixas e a faixa fina
    with lado(m,'t',0,-E):
        F=[(-h+MB,y0+(C[k-1] if k else .62),h-MB,y0+C[k]-vg) for k in range(6)]; parede(m,box(-h,y0,h,T),[box(*q) for q in F+Tt],BC,0.,'reboco'); moldado(F+Tt); [grelha(*[q[i] for i in(0,2,1,3)],25,5) for q in F]; [grelha(*[q[i] for i in(0,2,1,3)],8,1,'#4b4641') for q in Tt]
    # pontas cegas, manchadas
    for q,x,s in(('e',-h,5),('d',h,9)):
        with lado(m,q,x,-E/2): manchado(m,box(-E/2,y0,E/2,T),0.,_mofo(s,.40,y0-2,T,None,.8),[(.63,'reboco','#d2cdc3'),(.73,'reboco','#bab5ab')],.42,.6,('reboco',BC),.09)
    # platibanda oca e terraço
    b=.28; an=box(-h,-E,h,0).difference(box(-h+b,-E+b,h-b,-b)); m.chapa('reboco',an,T,'#cfcabf'); m.chapa('laje',box(-h+b,-E+b,h-b,-b),T-1.3,'#a8685c'); I=[(-h+b,-b),(h-b,-b),(h-b,-E+b),(-h+b,-E+b)]
    for p,q in zip(I,I[1:]+I[:1]): m.quad('concreto',(q[0],T-1.3,q[1]),(p[0],T-1.3,p[1]),(p[0],T,p[1]),(q[0],T,q[1]),BC)
    m.caixa('concreto',(-1.5,T-.75,-2.6),(1.7,1.1,1.7),BS,faces='xXYzZ')
    for s in((-.28,-.16),(.28,-.16),(0,.32)): m.tubo('ferro',[(-1.5+s[0],T-.2,-2.6+s[1]),(-1.5,T+2.7,-2.6)],.03,'#6c4a42',4,False)
    for i in range(6): k=i/6; r=1-k; y=T-.2+2.9*k; p=[(-1.5+a*r,y,-2.6+c*r) for a,c in((-.28,-.16),(.28,-.16),(0,.32))]; [m.tubo('ferro',[p[j],p[(j+1)%3]],.016,'#6c4a42',3,False) for j in range(3)]
    for x,z,t_ in((2.2,-1.6,2.2),(3.0,-3.4,1.7),(4.4,-1.2,1.9)): m.tubo('ferro',[(x,T-1.3,z),(x,T+t_,z)],.03,'#c9ccce',5); m.caixa('plastico',(x,T+t_-.45,z),(.16,.9,.12),'#dcdedf')
    # laje de baixo e pilotis
    m.quad('concreto',(-h,y0,-E),(h,y0,-E),(h,y0,0),(-h,y0,0),'#c4a79e'); XP=[-h+.95+i*(2*h-1.9)/3 for i in range(4)]
    for x in XP:
        for z in(-.60,-E+.60): m.caixa('reboco',(x,(y0-4)/2,z),(.72,y0+4,.72),'#dedacf',faces='xXzZ')
        m.caixa('concreto',(x,y0-.20,-E/2),(.42,.40,E-1.9),BS,faces='xXy')
    # térreo: piso, miolo recuado, mureta e guarda-corpo, escada junto à ponta da rua
    m.chapa('cimento',box(-h,-E,h,0),.12,'#a9a398'); [muro(m,a,b_,-4,.12,'#b5afa4','cimento') for a,b_ in(((-h,0),(h,0)),((h,0),(h,-E)),((h,-E),(-h,-E)),((-h,-E),(-h,0)))]
    m.caixa('parede_nova',(2.6,y0/2,-3.1),(6.4,y0,2.9),'#d8d2c6',faces='xXzZ');
    for x in(.6,2.7,4.8): m.quad('esq_escura',(x-.5,.14,-1.62),(x+.5,.14,-1.62),(x+.5,2.5,-1.62),(x-.5,2.5,-1.62),'#2a2826')
    n=16
    for i in range(n): x=-1.55-(i+1)*.27; y=.12+(i+1)*(y0-.12)/n; m.caixa('concreto',(x+.135,y-.10,-2.2),(.28,.20,1.5),'#cfc9be');
    m.perfil('concreto',Polygon([(-1.55,.12),(-1.15,.12),(-1.55-n*.27+.1,y0-.02),(-1.55-n*.27-.1,y0-.02),(-1.55-n*.27-.1,y0-.36)]).buffer(0),(0,0,-2.0),X,Y,Z,.10,'#b9b3a8'); m.perfil('concreto',Polygon([(-1.55,.12),(-1.15,.12),(-1.55-n*.27+.1,y0-.02),(-1.55-n*.27-.1,y0-.02),(-1.55-n*.27-.1,y0-.36)]).buffer(0),(0,0,-2.0),X,Y,(0,0,-1),.004,'#b9b3a8')
    for z in(-.08,):
        for i in range(3):
            a_,b_=XP[i]+.36,XP[i+1]-.36; m.caixa('reboco',((a_+b_)/2,.42,-.60),(b_-a_,.62,.16),'#dcd7cc',faces='xXYzZ'); m.caixa('reboco',((a_+b_)/2,.42,-E+.60),(b_-a_,.62,.16),'#dcd7cc',faces='xXYzZ')
            for y_ in(.95,1.22): m.tubo('ferro',[(a_,y_,-.60),(b_,y_,-.60)],.022,'#8b9094',4,False); m.tubo('ferro',[(a_,y_,-E+.60),(b_,y_,-E+.60)],.022,'#8b9094',4,False)
            for k in(1,2,3): x=a_+(b_-a_)*k/4; m.caixa('ferro',(x,.98,-.60),(.035,.52,.035),'#8b9094',faces='xXzZ'); m.caixa('ferro',(x,.98,-E+.60),(.035,.52,.035),'#8b9094',faces='xXzZ')
    _elevador(m,h,y0,T)
def _elevador(m,h,y0,T):
    """torre do elevador panorâmico: vidro verde, montantes escuros, contraventamento, passarelas em três níveis e escada em ziguezague"""
    x0,x1,z1,z0=h+3.2,h+5.8,-1.2,-4.2; H=T+1.6; F='#262e36'; V='#358077'; VE='#0f3130'; cx,cz=(x0+x1)/2,(z0+z1)/2; hx,hz=(x1-x0)/2,(z1-z0)/2
    for x in(x0,x1):
        for z in(z0,z1): m.caixa('ferro',(x,(H-4)/2,z),(.24,H+4,.24),F,faces='xXzZ')
    nv=9; Yv=np.linspace(.3,H-1.9,nv+1)
    for q,x,z,L in(('f',cx,z1,hx),('t',cx,z0,hx),('d',x1,cz,hz),('e',x0,cz,hz)):
        with lado(m,q,x,z):
            esc=q=='e'; yv=H-5.95; m.quad('vidro_simples',(-L,.3,-.05),(L,.3,-.05),(L,yv,-.05),(-L,yv,-.05),V if not esc else '#6d8f8c'); m.quad('vidro_escuro',(-L,yv,-.04),(L,yv,-.04),(L,H-.1,-.04),(-L,H-.1,-.04),'#1d5652')
            for i,y in enumerate(Yv):
                m.caixa('ferro',(0,y,-.05),(2*L,.17 if i%2 else .11,.12),F,faces='YyzZ')
                if i<nv:
                    y2=Yv[i+1]; ym=(y+y2)/2; m.caixa('ferro',(0,ym,-.05),(2*L,.06,.07),F,faces='YyzZ')
                    for s in(-1,1): d=np.array([2*L,s*(y2-y)]); l=np.hypot(*d); nn=np.array([-d[1],d[0]])/l*.045; a=np.array([-L,y if s>0 else y2]); b=a+d; [m.quad('ferro',*[(p_[0],p_[1],-.11+.0*s) for p_ in o_],F) for o_ in((a-nn,b-nn,b+nn,a+nn),(b-nn,a-nn,a+nn,b+nn))]
            for k in(-.33,.33): m.caixa('ferro',(k*2*L*.5,(H)/2,-.05),(.07,H-.3,.08),F,faces='xXzZ')
            if esc:
                for ya,yb_ in((.3,y0+9.6),(T-3.1,H-1.55)): m.quad('plastico',(-L+.1,ya,.03),(L-.1,ya,.03),(L-.1,yb_,.03),(-L+.1,yb_,.03),'#9fb2b4'); [m.quad('ferro',(-L+.1,y,.055),(L-.1,y,.055),(L-.1,y+.07,.055),(-L+.1,y+.07,.055),'#5d6b6e') for y in np.arange(ya+1.6,yb_-.3,1.9)]
            m.quad('ferro',(-L-.12,H-1.5,.05),(L+.12,H-1.5,.05),(L+.12,H,.05),(-L-.12,H,.05),VE if not esc else F)
    m.caixa('ferro',(cx,H+.02,cz),(2*hx+.30,.12,2*hz+.30),F); m.quad('esq_escura',(x0,H-5.95,z0),(x1,H-5.95,z0),(x1,H-5.95,z1),(x0,H-5.95,z1),'#123233'); m.caixa('cimento',(cx,-1.9,cz),(2*hx+.5,4.4,2*hz+.5),'#a9a398',faces='xXYzZ')
    # passarelas: piso, viga funda, guarda-corpo
    NV=[y0+17.15,y0+14.1,y0+11.05]; P='#33393b'; za,zb=-1.05,-4.35
    for i,y in enumerate(NV):
        xa,xb=h,x0+(-.12 if i<2 else -.1); xf=xb if i<2 else xb-1.1; m.caixa('ferro',((xa+xf)/2,y-.09,(za+zb)/2),(xf-xa,.18,za-zb),'#59636b',faces='xXYzZ'); m.quad('ferro',(xa,y-.18,zb),(xf,y-.18,zb),(xf,y-.18,za),(xa,y-.18,za),'#2b3136'); [m.caixa('ferro',((xa+xf)/2,y-.27,z),(xf-xa,.20,.12),P,faces='xXyzZ') for z in(za-.12,(za+zb)/2,zb+.12)]
        for z in(za-.06,zb+.06):
            for k in range(5): m.tubo('ferro',[(xa,y+.22+.21*k,z),(xf,y+.22+.21*k,z)],.022 if k==4 else .012,P,4,False)
            for k in range(4): x=xa+.05+(xf-xa-.1)*k/3; m.caixa('ferro',(x,y+.53,z),(.045,1.06,.045),P,faces='xXzZ')
    for ya,yb_ in((NV[0]-.18,NV[1]),(NV[1]-.18,NV[2])):      # lances da escada: descem da frente da passarela para o fundo da de baixo
        zf,zt=za-.10,zb+.10; a_,b_=h+1.45,x0-.16
        for x_ in(a_,b_): m.perfil('ferro',Polygon([(-zf,ya-.42),(-zt,yb_-.30),(-zt,yb_+.06),(-zf,ya-.06)]).buffer(0),(x_-.03,0,0),(0,0,-1),Y,X,.06,'#565f64'); m.perfil('ferro',Polygon([(-zf,ya-.42),(-zt,yb_-.30),(-zt,yb_+.06),(-zf,ya-.06)]).buffer(0),(x_-.03,0,0),(0,0,-1),Y,(-1,0,0),.004,'#6d787d')
        m.quad('ferro',(a_,yb_-.22,zt),(b_,yb_-.22,zt),(b_,ya-.34,zf),(a_,ya-.34,zf),'#1c2022'); n=14
        for i in range(n): t=(i+.5)/n; m.caixa('ferro',((a_+b_)/2,ya+(yb_-ya)*t-.12,zf+(zt-zf)*t),(b_-a_-.06,.20,abs(zt-zf)/n+.02),'#454c4e',faces='YyZz')
        m.tubo('ferro',[(a_,ya+.80,zf),(a_,yb_+.95,zt)],.022,P,4,False)
# ====================================================================================================================
# OBSERVATÓRIO
# ====================================================================================================================
def observatorio(m,gramado=True):
    """Observatório: torre cilíndrica de 6,2 m de diâmetro, cornija de 9,0 a 10,1 m e cúpula de 5,5 m de diâmetro com o topo a 13,2 m (medido em 4 fotos com a câmera ajustada); estimados: a quarta janela e a volta completa do gramado, que na foto antiga é uma faixa curva (gramado=False deixa só a torre)"""
    R=3.08; c=(0,-R); O=(0,0,-R); rad=math.radians; OC='#d9b16b'; OC2='#e7cc95'; ES='#453f33'; BRj='#ece7da'; CR='#ddd3b8'; AZ='#33698f'; YC=8.93; n=48
    cil=lambda u,y,r:np.stack([c[0]+r*np.sin(np.asarray(u)/R),np.asarray(y,float)+0*np.asarray(u),c[1]+r*np.cos(np.asarray(u)/R)],-1)
    V=lambda a,w,y0,y1:shapely.affinity.translate(Polygon(contorno('c',w,y0,y1,8)).buffer(0),a*R,0)
    ESC=[(-36,.034,1.3,.8),(88,.046,-.2,1.),(147,.040,-.2,.85),(33.5,.030,.2,.75),(-102,.032,7.4,.8),(63,.026,6.2,.55),(112,.05,7.9,.5),(-160,.04,3.,.8)]      # escorridos: ângulo a partir da porta, meia largura, até que altura descem, força
    def risco(a,y): return sum(f*np.where((d:=np.abs((a-rad(g)+PI)%(2*PI)-PI))<w*1.02,np.where(d<w*.5,1.,.30+.55*ruido(y*1.1+g,a*9.,7)),0.)*passo(ye-.6,ye+1.4,y)*(.50+.30*passo(ye,YC,y)+.35*ruido(y*.8+g,a*0+g,3)) for g,w,ye,f in ESC)
    def dens(k):
        """divide os trechos compridos na horizontal, para a peça curvar com a torre"""
        k=[tuple(q[:2]) for q in k]; o=[]
        for (x0,y0),(x1,y1) in zip(k,k[1:]): n_=max(1,math.ceil(abs(x1-x0)/.32)); o+=[(x0+(x1-x0)*i/n_,y0+(y1-y0)*i/n_) for i in range(n_)]
        return o
    def rel(p_,r0,r1,mat,col):
        """relevo que acompanha a curva da torre: contorno (ao longo da parede, altura), de r0 a r1"""
        for p in partes(p_):
            p=Polygon(dens(p.exterior.coords),[dens(k.coords) for k in p.interiors]); t=triang(p)[:,::-1].reshape(-1,2); a=t[:,0]/R; m.add(mat,cil(t[:,0],t[:,1],r1),np.c_[np.sin(a),0*a,np.cos(a)],np.c_[t[:,0],-t[:,1]],cor(col),np.arange(len(t))); p=shapely.geometry.polygon.orient(p)
            for k in [p.exterior]+list(p.interiors):
                k=np.asarray(k.coords)[:,:2]
                for a_,b_ in zip(k,k[1:]): m.quad(mat,cil(*a_,r0),cil(*b_,r0),cil(*b_,r1),cil(*a_,r1),cor(col,.9))
    # corpo, com os vãos recortados no plano desenrolado e a pintura desbotada em manchas
    JA=[rad(g) for g in(-66,28,112,202)]; W=[V(a,1.10,5.28,6.98) for a in JA]; pt=V(0,.95,.06,2.42); ocu=Point(rad(-95.6)*R,1.52).buffer(.235,5); vaos=W+[pt,ocu]; fur=shapely.union_all([shapely.affinity.translate(v,2*PI*R*s,0) for v in vaos for s in(-1,0,1)])
    us=set(np.round(np.linspace(-PI,PI,n+1),4))
    for g,w,_,_ in ESC:
        a=(rad(g)+PI)%(2*PI)-PI; us={u for u in us if not a-w-.05<u<a+w+.05 or abs(abs(u)-PI)<1e-3}|{round(a+w*k,4) for k in(-1.25,-1.,-.5,.5,1.,1.25)}
    us=np.array(sorted(us))*R; ys=np.r_[-4.,-.2,.5,1.3,2.2,3.1,4.,4.9,5.8,6.7,7.5,8.2,YC+.05]; T=[]
    for u0,u1 in zip(us,us[1:]):
        for y0,y1 in zip(ys,ys[1:]): q=box(u0,y0,u1,y1); T.append((triang(q.difference(fur) if q.intersects(fur) else q),(u0+u1)/2))
    for t,um in [k for k in T if len(k[0])]:
        q=t[:,::-1].reshape(-1,2); a=q[:,0]/R; b=tinta(OC,OC2,passo(.42,.66,ruido(a*2.6+3,q[:,1]*.42,9)*.6+ruido(a*7.,q[:,1]*.9,4)*.4)); s=risco(np.full(len(a),um/R),q[:,1]); g=passo(.50,.80,ruido(a*11.,q[:,1]*.35,5))*passo(YC-1.5,YC,q[:,1])*.75; k=np.clip(np.maximum(s*(.55+.45*passo(3.,YC,q[:,1])),g),0,.92)[:,None]; b=b*(1-k)+np.array(cor(ES))*k; d=(passo(.9,-.1,q[:,1])*(.25+.35*ruido(a*5,q[:,1]*2,2)))[:,None]
        m.add('reboco',cil(q[:,0],q[:,1],R),np.c_[np.sin(a),0*a,np.cos(a)],np.c_[q[:,0],-q[:,1]],b*(1-d)+np.array(cor('#9b8763'))*d,np.arange(len(q)))
    # janelas: filete branco, embrasure aberta para fora, folhas azuis de veneziana com vidros e bandeira em arco
    def no_plano(a,x,y,z): return (c[0]+x*math.cos(a)+z*math.sin(a),y,c[1]-x*math.sin(a)+z*math.cos(a))
    def embocadura(a,fo,fi,z,mat,col,ri=.02,base=True):
        meio=lambda f_:[p for a_,b_ in zip(f_,f_[1:]+f_[:1]) for p in([a_] if abs(b_[1]-a_[1])>1e-6 or abs(b_[0]-a_[0])<.5 else [(a_[0]+(b_[0]-a_[0])*i/4,a_[1]) for i in range(4)])]; fo,fi=meio(fo),meio(fi)
        for (p,q),(r,s) in zip(zip(fo,fo[1:]+fo[:1]),zip(fi,fi[1:]+fi[:1])):
            if base or max(p[1],q[1])>.07: m.quad(mat,cil(a*R+p[0],p[1],R+ri),cil(a*R+q[0],q[1],R+ri),no_plano(a,*s,z),no_plano(a,*r,z),col)
    for a,v in zip(JA,W):
        rel(v.buffer(.05,join_style='mitre',mitre_limit=2).difference(v),R-.02,R+.02,'moldura',BRj); fi=contorno('c',.60,5.48,6.68,8); embocadura(a,contorno('c',1.10,5.28,6.98,8),fi,R-.36,'moldura',BRj); rel(box(a*R-.62,5.17,a*R+.62,5.25),R-.02,R+.07,'moldura','#cdbd97')
        with m.com(rotY(a),(c[0]+(R-.36)*math.sin(a),0,c[1]+(R-.36)*math.cos(a))):
            folha(m,box(-.30,5.48,.30,6.00),0.,AZ,.35,2,1); folha(m,box(-.30,6.00,.30,6.37),0.,AZ,0.,2,2); parede(m,Polygon(fi).intersection(box(-9,6.37,9,9)),[],'#39434b',0.,'esq_escura'); m.caixa('madeira',(0,5.925,.02),(.045,.89,.04),cor(AZ,.8),faces='xXZ'); m.caixa('madeira',(0,6.385,.02),(.60,.05,.05),cor(AZ,.8),faces='YyZ')
            for g in(rad(55),rad(125)): m.tubo('madeira',[(0,6.38,.012),(.28*math.cos(g),6.38+.28*math.sin(g),.012)],.014,cor(AZ,.7),4,False)
    # óculo cego
    k=[p for p in ocu.exterior.coords][:-1][::-1]; f=[(x-rad(-95.6)*R,y) for x,y in k]; f=f if area2(np.array(f+f[:1]))>0 else f[::-1]; embocadura(rad(-95.6),f,f,R-.14,'reboco',OC); a=rad(-95.6)
    with m.com(rotY(a),(c[0]+(R-.14)*math.sin(a),0,c[1]+(R-.14)*math.cos(a))): parede(m,Polygon(f),[],'#7d5524',0.,'reboco')
    # porta: pilastras, impostas e arco brancos; folhas azuis de almofadas e bandeira
    f=contorno('c',.95,.06,2.42,8); embocadura(0,f,f,R-.30,'moldura',BRj,-.02,False); fora=V(0,1.50,-.6,2.695); sem=box(-9,-.6,9,0); rel(fora.difference(pt).difference(sem).difference(box(-.475,-1,.475,.06)),R-.02,R+.055,'moldura',BRj); rel(fora.difference(V(0,1.36,-.6,2.625)).intersection(box(-9,1.99,9,9)),R,R+.095,'moldura',BRj)
    for s in(-1,1): a_,b_=sorted((s*.45,s*.83)); rel(box(a_,1.86,b_,1.93),R,R+.10,'moldura','#d9d3c4'); rel(box(a_-.02*(s<0),1.93,b_+.02*(s>0),1.99),R,R+.135,'moldura',BRj); a_,b_=sorted((s*.45,s*.775)); rel(box(a_,0.,b_,.30),R,R+.085,'moldura','#d9d3c4')
    with m.com(None,(0,0,-.30)):
        folha(m,box(-.475,.06,.475,1.86),0.,AZ,1.,2,4); parede(m,Polygon(f).intersection(box(-9,1.86,9,9)),[],'#26313a',0.,'esq_escura'); m.caixa('madeira',(0,.96,.02),(.05,1.80,.05),cor(AZ,.78),faces='xXZ'); m.caixa('madeira',(0,1.90,.02),(.95,.09,.07),cor(AZ,.85),faces='YyZ')
        for x in(-.24,0,.24): m.caixa('madeira',(x,1.94+.22,.012),(.028,.44,.02),cor(AZ,.7),faces='xXZ')
        m.quad('cimento',(-.475,.06,.30),(.475,.06,.30),(.475,.06,0),(-.475,.06,0),'#b0a898')
    m.caixa('cimento',(0,.0,.10),(1.5,.12,.42),'#a9a195',faces='xXYZ')
    # cornija: toro, friso ocre, golas e a borda, escurecidos pela chuva
    pe=[(3.10,YC),(3.17,8.95),(3.25,9.01),(3.30,9.09),(3.31,9.15),(3.29,9.21),(3.24,9.25),(3.11,9.30),(3.11,9.53),(3.18,9.55),(3.18,9.59),(3.23,9.60),(3.30,9.65),(3.37,9.71),(3.39,9.76),(3.43,9.77),(3.45,9.80),(3.45,10.00),(3.41,10.05),(2.75,10.09)]
    def cf(a,y,r):
        s=np.clip(risco(a,np.full_like(a,YC)),0,1); k=ruido(a*7.,y*5+0*a,3)*.6+ruido(a*23.,y*9+0*a,6)*.4; topo=y>=9.765 or 9.14<=y<=9.31; b=np.tile(cor(OC if 9.29<y<9.54 else CR),(len(a),1)); e=np.clip((.52+.42*passo(.35,.62,k)) if topo else passo(.50,.80,k)*.55,0,.93); e=np.clip(np.maximum(e,s*1.1),0,.93)[:,None]; return b*(1-e)+np.array(cor(ES))*e
    a=np.linspace(0,2*PI,n+1); az=np.arctan2(np.cos(a),-np.sin(a)); m.torno('moldura',pe,O,np.concatenate([cf(az,y,r) for p,q in zip(pe,pe[1:]) for r,y in(p,q)]),n,duro=48)
    # cúpula: saia, meia esfera de gomos com as costuras, e a trapeira de duas nervuras
    rc=2.74; ye=10.50; G=40; m.torno('metal_velho',[(2.82,10.08),(2.82,10.34),(2.78,10.37)],O,'#a9b0b4',n); el=np.linspace(0,PI/2,9); pr=[(rc,-.16)]+[(rc*math.cos(e_),rc*math.sin(e_)) for e_ in el]; A=np.arange(G+1)*2*PI/G; P=lambda r,y,t:np.array([c[0]+r*math.sin(t),ye+y,c[1]+r*math.cos(t)])
    for i in range(G):
        k=float(.93+.16*_h(i,3,1)); tm=(A[i]+A[i+1])/2
        q=np.array([P(r,y,A[i+j]) for r,y in pr for j in(0,1)]); N=np.array([(r/rc*math.sin(tm),max(y,0)/rc,r/rc*math.cos(tm)) for r,y in pr for _ in(0,1)]); m.add('metal_velho',q,N,np.array([(j*.43,-y) for _,y in pr for j in(0,1)]),cor('#939da4',k),[v for h_ in range(0,2*len(pr)-2,2) for v in(h_,h_+1,h_+3,h_,h_+3,h_+2)])
        e=.026 if i%2 else .015
        for (r0,y0),(r1,y1) in zip(pr[:-2],pr[1:-1]): g=np.array([math.cos(A[i]),0,-math.sin(A[i])])*e; h=lambda r,y:P(r*1.0085,y*1.0085,A[i]); m.quad('metal_velho',h(r0,y0)-g,h(r0,y0)+g,h(r1,y1)+g,h(r1,y1)-g,'#4d565e' if i%2 else '#838d94')
    with m.com(rotY(rad(77)),(c[0],ye,c[1])):
        for x in(-.41,.41): r=math.sqrt(rc*rc-x*x)+.04; m.tubo('metal_velho',[(x,r*math.sin(t),r*math.cos(t)) for t in np.linspace(-.06,PI*.62,13)],.055,'#3b4146',4,False)
        r=rc+.045; e_=np.linspace(-.04,PI*.60,11)
        for t0,t1 in zip(e_,e_[1:]): m.quad('metal_velho',(-.40,r*math.sin(t0),r*math.cos(t0)),(.40,r*math.sin(t0),r*math.cos(t0)),(.40,r*math.sin(t1),r*math.cos(t1)),(-.40,r*math.sin(t1),r*math.cos(t1)),'#8d979e')
    a=rad(125.5); m.torno('ferro',[(.19,10.04),(.19,10.44),(.0,10.47)],(c[0]+3.07*math.sin(a),0,c[1]+3.07*math.cos(a)),'#25262a',10)
    # calçada, gramado redondo e mureta de blocos brancos sobre base escura, com a passagem da porta
    if not gramado: return
    g=Point(*c); r1,r2=3.75,6.0; pas=box(-.95,0,.95,20); an=lambda a_,b_:g.buffer(b_,12).difference(g.buffer(a_,12)); m.chapa('calcada',an(R-.1,r1),.035,'#c3b9a8'); m.chapa('calcada',an(r1,r2).intersection(pas),.035,'#c3b9a8'); m.chapa('grama',an(r1,r2).difference(pas),.06,'#a3c074')
    m.extrude('reboco',an(r1,r1+.12).difference(pas),-.3,.13,'#dcd7ca'); m.extrude('reboco',an(r2,r2+.42).difference(pas),.20,.38,'#e4dfd2'); m.extrude('cimento',an(r2+.07,r2+.33).difference(pas),-4.,.20,'#7a746a',tampa=False); m.extrude('cimento',an(r2,r2+.42).intersection(pas),-4.,.05,'#b5ad9f')
# ====================================================================================================================
# MUSEU DE ARTE SACRA
# ====================================================================================================================
def _sacada(m,x,y,w,lam,VI):
    """sacada rasa: laje de pedra com moldura, guarda-corpo de treliça de madeira"""
    p=.40; m.caixa('pedra',(x,y-.05,p/2),(w,.11,p),'#8f8474',faces='xXYyZ'); m.caixa('pedra',(x,y-.15,p*.42),(w-.10,.10,p*.84),'#7f7566',faces='xXyZ'); m.caixa('pedra',(x,y-.23,p*.30),(w-.22,.08,p*.60),'#746a5c',faces='xXyZ'); h=1.02; z=p-.05; a=w/2-.03
    t,u=lam; q=t+[x,y+.10]; m.add('madeira',np.c_[q,u+z],np.tile([0,0,1.],(len(q),1)),np.c_[q[:,0],-q[:,1]],cor(VI,1.25),np.arange(len(q)))
    m.caixa('madeira',(x,y+h,z-.01),(w+.10,.09,.17),VI,faces='xXYyZ'); m.caixa('madeira',(x,y+h-.10,z),(w-.02,.05,.07),cor(VI,.9),faces='yZ'); m.caixa('madeira',(x,y+.06,z),(w-.02,.11,.07),VI,faces='YZ')
    for s in(-1,1): m.caixa('madeira',(x+s*a,y+h/2,z),(.08,h,.08),VI,faces='xXZ'); m.quad('madeira',*[(x+s*(a+.03),yy,zz) for yy,zz in(((y,z-.04),(y,0),(y+h,0),(y+h,z-.04)) if s>0 else ((y,0),(y,z-.04),(y+h,z-.04),(y+h,0)))],cor(VI,.85)); m.caixa('madeira',(x+s*(a+.02),y+h,z/2),(.10,.09,z),VI,faces='xXYy')
    m.quad('madeira',(x-a,y+.02,z-.03),(x+a,y+.02,z-.03),(x+a,y+h,z-.03),(x-a,y+h,z-.03),cor(VI,.42))
def _telhadinho(m,x0,x1,z0,z1,y,e,col,s,bicos=True,cb=None):
    """quatro águas com beira-seveira de três fiadas e os cantos arrebitados"""
    n=3; al=.13; P=[(x0,z1),(x1,z1),(x1,z0),(x0,z0)]
    for a,b in zip(P,P[1:]+P[:1]): beira(m,(a[0],y,a[1]),(b[0],y,b[1]),cor(col,.72) if cb is None else cb,e,n,1,1,.24,al)
    yt=y+n*al+.05; X0,X1,Z0,Z1=x0-e,x1+e,z0-e,z1+e; d=min(X1-X0,Z1-Z0)/2; hc=yt+d*.52; cx,cz=(X0+X1)/2,(Z0+Z1)/2; lx=X1-X0>Z1-Z0; A,B=((X0+d,cz),(X1-d,cz)) if lx else ((cx,Z1-d),(cx,Z0+d)); pt=lambda q:(q[0],hc,q[1])
    if lx: F=[((X0,Z1),(X1,Z1),B,A),((X1,Z1),(X1,Z0),B,B),((X1,Z0),(X0,Z0),A,B),((X0,Z0),(X0,Z1),A,A)]
    else: F=[((X0,Z1),(X1,Z1),A,A),((X1,Z1),(X1,Z0),B,A),((X1,Z0),(X0,Z0),B,B),((X0,Z0),(X0,Z1),A,B)]
    for i,(a,b,c,d_) in enumerate(F): agua(m,(a[0],yt,a[1]),(b[0],yt,b[1]),pt(c),pt(d_),col,s+i)
    for (x,z) in((X0,Z1),(X1,Z1),(X1,Z0),(X0,Z0)):
        q=min((A,B),key=lambda k:math.hypot(k[0]-x,k[1]-z)); cume(m,[(x,yt+.05,z),(q[0],hc+.03,q[1])],.10,col); u=np.array([x-q[0],z-q[1]]); u/=np.hypot(*u)
        if bicos: m.tubo('telha',[(x-u[0]*.30,yt+.10,z-u[1]*.30),(x+u[0]*.08,yt+.13,z+u[1]*.08),(x+u[0]*.24,yt+.25,z+u[1]*.24),(x+u[0]*.31,yt+.44,z+u[1]*.31)],[.14,.13,.09,.02],cor(col,.62),6,False)
    if math.hypot(A[0]-B[0],A[1]-B[1])>.1: cume(m,[pt(A),pt(B)],.12,col)
def museu(m):
    """Museu de Arte Sacra: 40,6 m de frente, 16,1 m de fundo, beiral a 8,5 m e duas torres-mirante de três andares com beiral a 12,3 m (vãos medidos em 5 fotos de rua); estimados: fundos, corpo baixo de trás e as águas entre as torres"""
    PA='#ece5d5'; PD='#cdaf9a'; VI='#47211e'; VP='#411c1d'; yb=-4.; xe,xd=-20.3,20.3; t1=(-20.3,-15.47); t2=(-9.82,-5.63); hm,he,ht=8.5,9.2,12.3; D=13.8; TM='#c79a7f'; TB='#9a8278'
    lam=[]; r=box(-.95,0,.95,.84)      # treliça das sacadas, feita uma vez e repetida
    for s in(-1,1):
        for c in np.arange(-.95-.84,.95+.84,.145):
            t=triang(LineString([(c,-.01),(c+s*.86,.85)]).buffer(.017,cap_style='flat').intersection(r))
            if len(t): lam.append(np.c_[t[:,::-1].reshape(-1,2),np.full(len(t)*3,.003*s)])
    lam=np.concatenate(lam); lam=(lam[:,:2],lam[:,2])
    # ---- frente
    W=shapely.union_all([box(xe,yb,xd,hm+.02),box(xe,yb,t1[1],ht+.02),box(t1[1]-.01,yb,t2[0]+.01,he+.02),box(*[t2[0],yb,t2[1],ht+.02])]); V=[]; bal=[-17.90,-14.49,-11.0,-7.90,-4.55,-1.08,2.37,5.81,8.97,12.18,15.50,18.45]
    def vao(xc,w,a,b,e,porta,al,px,py,arco='r',prof=.34,sol=0.):
        v=forma(arco,xc,w,a,b,14); V.append(v); jamba(m,'pedra',v,-prof,.0,PD,a+.01 if sol else None); r_=v.buffer(e,join_style='mitre',mitre_limit=2.2).difference(v); r_=r_.difference(box(-99,-99,99,a)) if porta else r_; m.perfil('pedra',r_,(0,0,-.0),X,Y,Z,.045,PD); folha(m,v,-prof+.02,VP,al,px,py)
        if arco=='r': m.caixa('madeira',(xc,(a+b)/2,-prof+.045),(.07,b-a,.05),cor(VI,.9),faces='xXZ')
        if sol: m.caixa('cimento',(xc,a-.16,.10),(w+2*e+.1,.34,.44),'#a79f90',faces='xXYZ'); m.quad('cimento',(xc-w/2,a+.01,-.12),(xc+w/2,a+.01,-.12),(xc+w/2,a+.01,-prof),(xc-w/2,a+.01,-prof),'#a79f90')
    for x in bal: vao(x,1.25,4.35,6.71,.22,True,1.,2,4)
    for x in(-17.88,-7.72): vao(x,1.22,8.68,11.16,.22,True,1.,2,4)
    for x,w,a,b,e in((-17.85,1.29,1.04,2.75,.23),(-7.94,1.25,1.15,2.82,.23),(-4.60,1.22,1.33,2.72,.22),(-2.35,1.22,1.33,2.72,.22)): vao(x,w,a,b,e,False,1.,2,2)
    for x,w,a,b,e in((-12.95,1.55,.18,2.76,.23),(2.30,1.40,.18,2.80,.22),(15.58,1.32,.10,2.74,.21)): vao(x,w,a,b,e,True,1.,2,4,sol=.2)
    vao(6.95,2.45,.18,3.55,.32,True,1.,4,4,'c',.42,.2); parede(m,W,V,PA)
    for x in bal: _sacada(m,x,4.32,2.0,lam,VI)
    for x in(-17.88,-7.72): _sacada(m,x,8.65,2.0,lam,VI)
    with m.com(None,(7.25,7.24,0)):      # brasão de pedra, sem desenho legível
        m.perfil('pedra',Polygon([(-.24,.16),(-.27,-.05),(-.16,-.22),(0,-.30),(.16,-.22),(.27,-.05),(.24,.16),(.12,.20),(0,.31),(-.12,.20)]),(0,0,0),X,Y,Z,.08,'#8f8470'); m.perfil('pedra',Polygon([(-.14,.09),(-.15,-.06),(0,-.18),(.15,-.06),(.14,.09)]),(0,0,.07),X,Y,Z,.05,'#a69a83')
    # ---- lado esquerdo (rua lateral), com a empena
    zc,hc=-8.45,12.8; zb,hb=-13.2,10.7; G=Polygon([(zb,yb),(0,yb),(0,ht),(-4.8,ht),(-4.8,11.2),(zc,hc),(zb,hb)]); JL=[(-3.10,-1.95,9.45,11.25,.30),(-4.55,-3.35,4.45,7.15,.25),(-9.95,-9.05,9.6,10.9,.24),(-7.65,-6.75,9.6,10.9,.24),(-9.10,-8.05,5.5,7.15,.24)]
    with lado(m,'e',xe,0):
        v=[box(a,c,b,d) for a,b,c,d,e in JL]; parede(m,G,v,PA)
        for q,(a,b,c,d,e) in zip(v,JL): jamba(m,'pedra',q,-.32,0,PD); m.perfil('pedra',q.buffer(e,join_style='mitre').difference(q),(0,0,0),X,Y,Z,.045,PD); folha(m,q,-.30,VP,1.,2,3)
    # ---- outros lados: torres, fundo e lado direito
    for (a,b) in(t1,t2):
        for q,x,z in(('d',b,-2.4),('e',a,-2.4),('t',(a+b)/2,-4.8)):
            if a==xe and q=='e': continue
            with lado(m,q,x,z): L=2.4 if q!='t' else (b-a)/2; parede(m,box(-L,8.2,L,ht+.02),[],PA)
        _telhadinho(m,a,b,-4.8,0.,ht,.52,TM,40+int(a),cb=TB)
    with lado(m,'d',xd,0):
        v=box(5.4,4.35,6.65,6.71); jamba(m,'pedra',v,-.34,0,PD); parede(m,box(0,yb,D,hm+.02),[v],PA); m.perfil('pedra',v.buffer(.22,join_style='mitre').difference(v).difference(box(-9,-9,99,4.35)),(0,0,0),X,Y,Z,.045,PD); folha(m,v,-.32,VP,1.,2,4); _sacada(m,6.02,4.32,2.0,lam,VI)
    muro(m,(xd,-D),(-5.6,-D),yb,hm+.32,PA); muro(m,(-5.6,zb),(xe,zb),yb,hb,PA); muro(m,(-5.6,-D),(-5.6,zb),yb,hm+.02,PA)
    with m.com(rotY(math.pi),(0,0,-D)): rasas(m,-xd,5.6,((5.75,7.5),),VP,PD,3.9,1.1,1.8,1.); rasas(m,-xd,-9.6,((1.2,3.1),),VP,PD,3.9,1.1,1.6,1.)      # janelas do fundo: estimativa
    with m.com(rotY(math.pi),(0,0,zb)): rasas(m,5.6,-xe,((1.2,3.1),(5.3,7.2)),VP,PD,3.6,1.1,1.6,1.)
    with lado(m,'d',-5.63,0): parede(m,Polygon([(4.8,8.2),(-zb,8.2),(-zb,hb),(-zc,hc),(4.8,11.2)]),[],PA)
    # ---- beirais e telhado do corpo principal, com a tacaniça da direita
    e=.52; yt=hm+3*.13+.05; X1=xd+e; Z1,Z0=e,-D-e; d=(Z1-Z0)/2; inc=.45; yc_=yt+d*inc; zm=(Z0+Z1)/2; xl=t2[1]
    beira(m,(xl,hm,0),(xd,hm,0),TB,e,3,0,1); beira(m,(xd,hm,0),(xd,hm,-D),TB,e,3,1,1); beira(m,(xd,hm,-D),(-5.6,hm,-D),TB,e,1,1,0,.6,.39,2)
    agua(m,(xl,yt,Z1),(X1,yt,Z1),(X1-d,yc_,zm),(xl,yc_,zm),TM,51); agua(m,(X1,yt,Z1),(X1,yt,Z0),(X1-d,yc_,zm),(X1-d,yc_,zm),TM,52); agua(m,(X1,yt,Z0),(xl,yt,Z0),(xl,yc_,zm),(X1-d,yc_,zm),TM,53)
    cume(m,[(xl,yc_+.04,zm),(X1-d,yc_+.04,zm)],.14,TM); cume(m,[(X1,yt+.05,Z1),(X1-d,yc_+.04,zm)],.12,TM); cume(m,[(X1,yt+.05,Z0),(X1-d,yc_+.04,zm)],.12,TM)
    for z,s in((Z1,1),(Z0,-1)): u=np.array([1,s])/1.414; m.tubo('telha',[(X1-u[0]*.30,yt+.10,z-u[1]*.30),(X1+u[0]*.08,yt+.13,z+u[1]*.08),(X1+u[0]*.24,yt+.25,z+u[1]*.24),(X1+u[0]*.31,yt+.44,z+u[1]*.31)],[.14,.13,.09,.02],cor(TM,.62),6,False)
    # ---- entre as torres e a ala esquerda, de duas águas com a empena no lado
    ye=he+3*.13+.05; beira(m,(t1[1],he,0),(t2[0],he,0),TB,e,3,0,0); k=(hc-ye)/(e-zc); agua(m,(t1[1],ye,e),(t2[0],ye,e),(t2[0],hc,zc),(t1[1],hc,zc),TM,61)
    for a,b,i in((xe-.10,t1[1],62),(t2[0],xl+.02,63)): agua(m,(a,11.2+.06,-4.8),(b,11.2+.06,-4.8),(b,hc+.02,zc),(a,hc+.02,zc),TM,i)
    q=(hc-hb)/(zc-zb); agua(m,(xl+.02,hb-.42*q+.05,zb-.42),(xe-.10,hb-.42*q+.05,zb-.42),(xe-.10,hc+.05,zc),(xl+.02,hc+.05,zc),TM,64); cume(m,[(xe-.12,hc+.08,zc),(xl+.04,hc+.08,zc)],.14,TM)
    zp,yp=zb-.42,hb-.42*q+.05
    with lado(m,'e',xe,0):
        for L_ in([(zp,yp),(zc,hc+.05)],[(zc,hc+.02),(-4.8,11.26)]): m.perfil('telha',Polygon(L_+[(x_,y_-.13) for x_,y_ in L_[::-1]]),(0,0,-.01),X,Y,Z,.11,'#6d4a3c')
    for x,y_,s,i_ in((xl,hm,-1,inc),(t1[1],he,-1,k),(t2[0],he,1,k)):      # pontas dos beirais que morrem nas torres
        q=[(0,y_),*[p for i in range(3) for p in((e*(i+1)/3.6,y_+i*.13),(e*(i+1)/3.6,y_+(i+1)*.13))],(e-.02,y_+.40),(e-.02,y_+.43),(0,y_+.43+(e-.02)*i_)]; m.perfil('reboco',Polygon(q).buffer(0),(x,0,0),Z,Y,(s,0,0),.03,PA)
    m.perfil('reboco',Polygon([(-.62,hm-.2),(0,hm-.2),(0,hm),(e/1.6,hm),(e/1.6,hm+.39),(e-.02,hm+.40),(e-.02,hm+.43),(-.62,hm+.43+(e+.60)*inc)]).buffer(0),(xl,0,-D),(0,0,-1),Y,(-1,0,0),.03,PA)
    # ---- corpo baixo do fundo (estimado)
    xa,xb,zf=-4.,9.,-16.1; muro(m,(xb,zf),(xa,zf),yb,4.0,PA); muro(m,(xa,zf),(xa,-D),yb,(4.0,5.3),PA); muro(m,(xb,-D),(xb,zf),yb,(5.3,4.0),PA); agua(m,(xb+.3,3.9,zf-.4),(xa-.3,3.9,zf-.4),(xa-.3,5.35,-D+.01),(xb+.3,5.35,-D+.01),TM,71)
