"""Torre de Cristal e esculturas de Francisco Brennand, no Parque das Esculturas (molhe do porto do Recife).

De onde vêm as medidas: fotos livres do Wikimedia Commons, usadas só para olhar e medir (nenhuma entra no jogo).
  norte: "Torre de Cristal - Parque de Esculturas Francisco Brennand", A. Júnior, CC BY 2.0 (a mesma do Titã Clash)
  oeste: "Crystal column sculture in Recife, Brazil", CC0, tirada do Marco Zero
Altura: 32 m (https://pt.wikipedia.org/wiki/Parque_das_Esculturas_Francisco_Brennand), contados aqui do piso à ponta do mastro. Com ela, as
câmeras das duas fotos foram calibradas juntas (sobra de 1 a 2 px), e os vãos da treliça, contornados nas fotos, foram levados para o
cilindro (ângulo, altura).
As duas fotos concordam onde se cruzam. É ESTIMATIVA: o lado do mar aberto (190 a 280 graus), que nenhuma foto mostra; as portas do sul
e do leste; e a medida das esculturas. A ordem delas ao longo do molhe segue a foto do oeste, mas quem escolhe o lugar exato de cada uma
é o gerador das pistas (uma vaga a cada 6,5 m).

Uso no gerador: torre_cristal(m,c,y,leve=False), molhe(m,terra,feita,y,leve) e depois escultura(m,c,y,rng,leve=False).
A pista leva as duas versões: o nó marco_cristal (computador) e o marco_cristal_leve, com um quinto dos triângulos (celular); quem escolhe é
scripts/pista.gd.
Refaz texturas/azulejo_torre.png (metade azulejo, metade tijolo, em cinza: a cor vem dos vértices) e diz a cor do material:
  python3 tools/torre.py --textura
"""
import math, os, sys
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, box
from shapely.affinity import translate
from shapely.ops import unary_union
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from malha import *
# ângulo em graus: 0 = norte (a porta da foto), 90 = oeste (Recife Antigo), 180 = sul, 270 = mar aberto. Altura em metros acima do piso.
VAOS='''B -9,26.86 -7,26.92 41,27.25 45,27.22 57,27 62,26.94 102,26.89 104,26.87 105,25.75 96,25.31 81,24.92 68,24.65 64,24.63 60,24.7 45,25.05 27,25.4 12,25.78 0,26.24
G 1,19.21 0,19.34 15,19.9 42,20.67 66,21.22 81,21.43 90,21.49 99,21.48 105,21.41 111,21.27 111,20.88 84,20.05 66,19.61 57,19.44 48,19.34 21,19.21 10,19.12 5,19.13
I -9,17.9 -9,18.08 -3,18.37 3,18.56 12,18.73 42,18.96 70,19.03 69,18.91 51,18.31 39,17.99 27,17.79 12,17.66 3,17.65 -3,17.73
L 16,16.42 16,16.67 19,17.03 25,17.35 43,17.7 64,17.93 80,18.03 94,18.05 103,18.01 133,17.75 147,17.48 148,17.19 139,16.93 124,16.65 103,16.4 88,16.15 70,15.72 52,15.16 47,15.07 44,15.06 40,15.14 28,15.57 22,15.86
R -55,10.35 -55,10.51 -49,10.79 -34,11.23 -22,11.46 22,12.15 37,12.24 61,12.13 68,12.03 77,11.81 86,11.39 86,10.83 80,10.49 71,10.22 4,8.91 -4,8.87 -14,8.91 -28,9.07 -37,9.25 -49,9.73
U 12,7.4 3,7.38 0,7.43 -2,7.52 -2,7.73 4,8.22 16,8.61 40,9.13 60,9.78 106,10.3 127,10.49 158,10.64 162,10.61 173,10.43 176,10.26 169,10.02 100,9.16 88,8.91 76,8.58 43,7.88
A -49,27.2 -37,27.03 -32,26.32 -28,26.03 -19,25.75 1,25.22 22,24.84 32,24.49 34,24.27 33,24.02 29,23.82 21,23.62 10,23.49 -10,23.33 -22,23.32 -31,23.38 -38,23.52 -45,23.69 -51,24.01 -61,25.46 -62,25.94 -53,27.19
C 68,23.73 66,23.52 61,23.38 56,23.33 50,23.37 47,23.47 46,23.61 47,23.81 50,23.97 54,24.08 60,24.11 64,24.06 67,23.92
F 11,20.29 9,20.27 7,20.29 6,20.47 11,21.36 16,21.54 21,21.59 28,21.6 35,21.5 37,21.37 37,21.22 28,20.8
K -15,17.49 -8,17.44 -4,17.34 -1,17.16 -1,17 -3,16.82 -8,16.72 -14,16.67 -24,16.74 -32,17.06 -32,17.22 -29,17.38 -21,17.49
P 63,14.38 57,14.39 55,14.49 70,15.14 81,15.45 95,15.72 112,15.9 129,15.99 170,16.02 174,15.98 176,15.45 174,15.36 130,15.15 96,14.79
Q 104,12.18 97,12.12 90,12.18 60,13.12 56,13.53 62,13.98 74,14.29 105,14.61 124,14.74 154,14.81 175,14.77 179,14.62 180,14.21 178,14.11 151,13.19 118,12.52
Y 118,10.64 110,10.64 106,10.71 105,10.79 107,11.14 112,11.55 122,11.91 137,12.25 154,12.52 161,12.54 166,12.45 175,12.11 173,11.25 157,10.92
Z -21,6.88 -13,6.96 14,6.82 30,6.64 43,6.44 55,6.2 56,5.6 16,5.6 17,6.2 5,6.5 -8,6.72
X 46,6.8 56.6,6.57 73.8,6.42 92.6,6.36 110.7,6.42 126.2,6.54 134.7,6.75 114.4,6.64 96.2,6.58 77.7,6.61 61.3,6.7
W 146,9.1 157,9.05 165,8.82 172,8.11 171,7.72 164,7.49 152,7.24 132,6.99 113,6.85 95,6.78 76,6.81 60,6.92 45,7.11 37,7.34 37,7.48 40,7.58 73,8.07 112,8.93 126,9.06
D 126,25.64 132,26.14 133,26.83 140,26.92 160,26.95 166,26.91 170,26.79 174,25.53 171,24.63 161,23.51 151,23.15 140,22.94 126,22.86 109,22.94 98,23.22 91,23.61 89,24.14 92,24.7 100,24.96 114,25.29
N -64,12.75 -70,13.43 -70,13.87 -65,15.08 -61,15.39 -47,16.15 -39,16.31 -32,16.36 -23,16.36 -15,16.28 -8,16.13 15,15.2 45,14.25 48,14.06 47,13.8 38,13.27 31,13.02 6,12.34 -8,12.06 -20,11.96 -32,11.91 -45,11.89 -52,11.93 -62,12.2 -65,12.45
E -70,20.79 -65,21.16 -57,21.39 -49,21.51 -38,21.58 -28,21.57 -20,21.48 -15,21.36 -11,20.84 -13,20.4 -23,19.64 -27,18.51 -49,16.95 -56,16.65 -60,16.72 -67,18.1 -70,20.1
H 100,19.29 107,19.79 117,20.19 131,20.49 149,20.71 167,20.79 183,20.67 193,20.29 197,19.69 193,19.09 184,18.71 170,18.43 149,18.22 132,18.26 119,18.39 107,18.64 100,18.94
T -76,8.2 -64,8.54 -53,8.71 -40,8.78 -29,8.73 -23,8.59 -17,8.29 -16,7.89 -17,7.61 -22,7.41 -30,7.29 -58,7.3 -75,7.38 -87,7.49 -93,7.75 -87,7.99
AA -41,6.72 -31,6.62 -7,6.18 -7,5.6 -104,5.6 -104,6.2 -92,6.5 -76,6.66 -58,6.74
DD 133,5.6 136,6.2 142,6.4 152,6.56 168,6.62 186,6.58 197,6.4 203,6.2 205,5.6
b1 203,27.54 206,27.6 238,27.6 241,27.54 219,24.22 213,24.08 211,24.13 206,24.6 202,25.6
b2 254,27.55 257,27.6 274,27.6 277,27.54 277,25.2 273,24.11 264,23.42 250,23.16 236,23.25 229,23.72 249,26.6
b3 203,21.28 210,21.51 225,21.54 238,21.4 243,20.91 226,19.2 217,18.51 212,18.39 209,18.43 206,18.81 206,20.2
b4 254,21.28 263,21.47 266,21.45 273,21.28 276,20.5 275,19.3 270,18.19 260,17.51 245,17.11 232,17.21 228,17.71 245,19.8
b5 192,16.37 200,16.49 210,16.36 219,15.91 219,15.38 213,15.22 204,15.16 201,15.19 195,15.34 190,15.79
b6 260,16.89 269,16.96 270,16.92 275,16 274,14.7 266,13.59 253,12.93 250,12.89 241,12.86 231,13.31 229,15.2 233,15.99 245,16.61
b7 194,14.72 196,14.77 204,14.84 214,14.72 221,14.21 219,13.2 222,12.51 230,12.09 236,11.49 230,10.93 217,10.72 214,10.75 203,11.12 196,12 192,13.3 192,14.2
b8 248,12.16 250,12.22 259,12.28 263,12.25 272,11.89 277,11.09 276,10 270,9.21 258,8.8 255,8.77 243,8.9 238,9.49 243,10.3 251,11.01
b9 192,9.78 200,10.09 214,10.09 226,9.78 230,9.21 225,8.39 212,7.61 203,7.33 200,7.3 193,7.52 190,8.4
b10 235,8.16 238,8.2 248,8.19 255,7.68 250,7.13 235,6.9 222,6.96 217,7.15
b11 198,17.58 204,17.88 206,17.91 209,17.9 214,17.78 218,17.39 214,17.03 206,16.91 203,16.94 199,17.12'''
# raio de fora da treliça (ela ondula): silhueta lida em quatro ângulos, altura,raio
SILHUETA='''8 6,1.34 6.9,1.33 7.8,1.16 9.1,1.09 9.9,.92 10.2,.9 10.9,.91 11.7,1.06 12.4,1.07 13.4,.95 13.9,.92 15.2,.97 16.7,1.08 17.8,1.07 18.7,1.15 19.9,1.05 22.8,1.04 24.1,.95 25.3,1.06 28,1.03
95.5 6,1.44 6.4,1.4 7,1.18 7.4,1.11 7.8,1.12 8.4,1.26 8.7,1.3 8.9,1.27 9.4,1.11 9.6,1.09 10.3,1.16 10.8,1.17 11.8,1.13 13,1.02 13.6,.99 14.2,1.01 14.8,1.1 16.1,1.11 17.1,1.11 18.3,1.19 19.5,1.19 21.1,1.04 21.9,1.11 28,1.13
188 6,1.25 7,1.2 8.2,1.2 10,1.1 11.1,1.11 12.1,1.03 13.2,1.08 14.1,1.06 16.5,1.13 17.8,1.08 18.7,1.14 19.8,1.03 22.9,1.13 25.5,1.1 28,1.12
279.6 6,1.17 6.7,1.13 7.3,1.18 8.1,1.14 9,1.17 10.6,.96 11,.94 11.3,.96 12.3,1.12 13.2,1.06 14.6,1.11 16.6,1.1 18.4,1.19 19.4,1.1 20.4,1.07 23.1,1.1 24.7,1.15 28,1.18'''
R0=1.1*math.pi/180; UP=np.array([0,1.,0])      # R0: metros de arco por grau, para triangular em medida de verdade
_le=lambda t:[(l.split()[0],np.array([[float(v) for v in p.split(',')] for p in l.split()[1:]])) for l in t.split('\n')]
_SIL=_le(SILHUETA); _AZ=np.array([float(a) for a,_ in _SIL])
_lis=lambda x:(lambda k:k*k*(3-2*k))(np.clip(x,0,1))
def _mist(a,b,k): k=np.clip(np.asarray(k,float),0,1)[...,None]; return np.asarray(a,float)*(1-k)+np.asarray(b,float)*k
def _cil(t,r,h): t,r,h=np.broadcast_arrays(np.radians(np.asarray(t,float)),np.asarray(r,float),np.asarray(h,float)); return np.stack([-r*np.sin(t),h,-r*np.cos(t)],-1)
def _ru(t,h,nt,ph,s):
    """ruído liso em volta do cilindro, de -1 a 1: nt manchas por volta, ph metros de altura cada"""
    G=np.random.default_rng(s).uniform(-1,1,(nt,64)); a=(np.asarray(t,float)%360)/360*nt; b=np.asarray(h,float)/ph%62; i=np.floor(a).astype(int); j=np.floor(b).astype(int); u,v=_lis(a-i),_lis(b-j); i%=nt; k=(i+1)%nt
    return (G[i,j]*(1-u)+G[k,j]*u)*(1-v)+(G[i,j+1]*(1-u)+G[k,j+1]*u)*v
def _raio(t,h):
    """raio de fora da treliça em qualquer ângulo: as quatro silhuetas ligadas em volta, sempre folgado do fuste"""
    t,h=np.broadcast_arrays(np.asarray(t,float)%360,np.asarray(h,float)); V=np.stack([np.interp(h,s[:,0],s[:,1]) for _,s in _SIL]); k=np.searchsorted(_AZ,t,side='right')-1; a,b=_AZ[k%4],_AZ[(k+1)%4]; w=_lis(((t-a)%360)/((b-a)%360))
    g=lambda i:np.take_along_axis(V,(i%4)[None],0)[0]; return np.maximum(g(k)*(1-w)+g(k+1)*w,1.05)
def _normal(t,h):
    P=lambda a,b:_cil(a,_raio(a,b),b); n=np.cross(P(t+2,h)-P(t-2,h),P(t,h+.1)-P(t,h-.1)); return n/np.linalg.norm(n,axis=-1,keepdims=True)
def _patina(t,h):
    """chapa cinza com pátina verde e azulada, escorridos, e a parte de baixo creme"""
    t=np.asarray(t,float); h=np.asarray(h,float); c=_mist((.56,.635,.655),(.39,.465,.515),.42+1.1*_ru(t,h,7,2.6,1)); c=_mist(c,(.46,.62,.58),1.0*_ru(t,h,5,4.5,2)-.1); c=_mist(c,(.32,.375,.40),.9*_ru(t,h,40,3.2,3)-.22)
    v=(t+180)%360-180; v=_lis((v+80)/12)*_lis((2-v)/12)*_lis((h-6.75)/.2); return _mist(c,(.89,.875,.78),_lis((8.9-h)/1.7)*(1-.8*v))
def _tri(m,mat,P,C,dupla=False):
    """triângulos facetados com cor por triângulo (n,3) ou por ponto (n,3,3)"""
    P=np.asarray(P,float).reshape(-1,3,3); C=np.asarray(C,float); C=np.repeat(np.broadcast_to(C,(len(P),3))[:,None],3,1) if C.ndim<3 else C
    if dupla: P=np.concatenate([P,P[:,::-1]]); C=np.concatenate([C,C[:,::-1]])
    n=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); l=np.linalg.norm(n,axis=1); k=l>1e-9; P,C,n=P[k],C[k],n[k]/l[k][:,None]; m.add(mat,P.reshape(-1,3),np.repeat(n,3,0),(P[:,:,[0,1]]+P[:,:,[2,2]]*[1,0]).reshape(-1,2)*[1,-1],C.reshape(-1,3),np.arange(len(P)*3))
def _placas(m,mat,az,w,Q,C,uv=None):
    """retângulos (u0,u1,v0,v1) na face que olha para az, a w metros do eixo; u cresce para a direita de quem olha"""
    Q=np.asarray(Q,float).reshape(-1,4); n=len(Q); o=_cil(az,1,0); e=_cil(az+90,1,0); u=Q[:,[0,1,1,0]]; v=Q[:,[2,2,3,3]]; C=np.asarray(C,float); C=np.broadcast_to(C,(n,3))[:,None].repeat(4,1) if C.ndim<3 else C
    m.add(mat,(o*w+u[...,None]*e+v[...,None]*UP).reshape(-1,3),np.tile(o,(4*n,1)),(np.stack([u,-v],-1) if uv is None else uv).reshape(-1,2),C.reshape(-1,3),np.arange(n)[:,None]*4+[0,1,2,0,2,3])
def _roda(m,mat,perf,cols,n,ton=0,s=0):
    """torneado de baixo para cima, com cor por ponto do perfil e tom próprio em cada peça"""
    p=np.asarray(perf,float); K=np.broadcast_to(np.asarray(cols,float),(len(p),3)); g=np.random.default_rng(s); a=np.arange(n+1)*360/n
    for i in range(len(p)-1):
        d=p[i+1]-p[i]; l=math.hypot(*d); f=1+ton*g.uniform(-1,1,n)
        if l<1e-6: continue
        t=np.stack([a[:-1],a[1:],a[1:],a[:-1]],1); q=np.array([i,i,i+1,i+1]); N=_cil(t,d[1]/l,0); N[...,1]=-d[0]/l
        m.add(mat,_cil(t,p[q,0],p[q,1]).reshape(-1,3),N.reshape(-1,3),np.stack([np.radians(t)*max(p[:,0].max(),.1),np.broadcast_to(-p[q,1]+p[q,0]*.5,t.shape)],-1).reshape(-1,2),(K[q][None]*f[:,None,None]).reshape(-1,3),np.arange(n)[:,None]*4+[0,1,2,0,2,3])
def _curva(P,n):
    """curva lisa que passa pelos pontos (Catmull-Rom)"""
    P=np.asarray(P,float); E=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); t=np.linspace(0,len(P)-1-1e-9,n); i=t.astype(int); u=(t-i)[:,None]; a,b,c,d=E[i],E[i+1],E[i+2],E[i+3]
    return .5*(2*b+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3)
AZULEJO='azulejo_torre'      # textura com rejunte (textura()), clara e escura em cinza: a cor vem dos vértices, que já guardam a média
def textura(arq,n=512):
    """azulejo do fuste (metade de cima, 16 x 4 peças de 9 x 20 cm) e tijolo da base (metade de baixo, fiada alta e fiada baixa, 1,71 m de largura), em cinza"""
    from PIL import Image
    g=np.random.default_rng(3); T=np.zeros((n,n,3)); y,x=np.mgrid[0:n,0:n]+.5
    def ruido(p,s):
        z=np.random.default_rng(s).uniform(-1,1,(p,p)); u=np.arange(n)*p/n; a=u.astype(int); f=_lis(u-a); b=(a+1)%p; k=z[a]*(1-f[:,None])+z[b]*f[:,None]; return k[:,a]*(1-f)+k[:,b]*f
    R=.5*ruido(16,1)+.3*ruido(64,2)+.35*g.uniform(-1,1,(n,n))
    def peca(x0,x1,y0,y1,tom,junta):
        # uma peça entre as juntas: tom próprio, canto macio, luz na beira de cima
        X=(x-x0)%n; w=x1-x0; d=np.minimum(np.minimum(X,w-X),np.minimum(y-y0,y1-y0-(y-y0))); d=np.where((X<w)&(y>y0)&(y<y1),d,-9); a=np.clip(d-junta,0,1)[...,None]; return a,tom*(1+.10*(1-_lis((y-y0)/14))[...,None]+.09*R[...,None])
    T[:]=(.92+.07*R)[...,None]; q=n//2
    for i in range(16):
        for j in range(4): a,c=peca(i*n/16,(i+1)*n/16,j*q/4,(j+1)*q/4,np.clip(.385+.035*g.normal(),.30,.48)*(1+.05*g.uniform(-1,1,3)),1.5); T=np.where((y<q)[...,None],T*(1-a)+c*a,T)
    b=np.zeros((n,n,3)); b[:]=(.68+.07*R)[...,None]; yy=q
    for k,h in enumerate((47,81,47,81)):
        c=np.cumsum(np.r_[g.uniform(0,90),g.uniform(.8,1.2,5)]); c=c[0]+(c-c[0])*n/(c[-1]-c[0])
        for i in range(5): a,o=peca(c[i],c[i+1],yy,yy+h,np.clip(.47+.02*g.normal(),.445,.495)*(1+.025*g.uniform(-1,1,3)),1.1); b=b*(1-a)+o*a
        yy+=h
    lin=lambda v:np.where(v<=.04045,v/12.92,((v+.055)/1.055)**2.4); m1,m2=lin(np.clip(T[:q],0,1)).mean(),lin(np.clip(b[q:],0,1)).mean(); T[q:]=b[q:]*(m1/m2)**(1/2.2); m1=lin(np.clip(T,0,1)).mean()
    Image.fromarray((np.clip(T,0,1)*255+.5).astype('u1')).save(arq,optimize=True); return float(1.055*(1/m1)**(1/2.4)-.055)     # cor do material que devolve a média 1
# ---- a torre, de baixo para cima ----
MARROM=np.array([.36,.29,.232]); CREME=(.92,.905,.82); ESCURO=(.10,.10,.105)
def _base(m,leve):
    """bloco de cerâmica marrom: 5,56 m de lado e 3,84 m de altura, fiada alta e fiada baixa se alternando, porta com moldura clara e grade"""
    w,H=2.78,3.84; g=np.random.default_rng(11); D=.75,H*5/9
    for az in(0,90,180,270):
        porta=az<180; Q=[(-w,w,-1,0)]; f=H/9; U=np.array([-w,-1.76,-D[0],D[0],1.76,w]) if not leve else np.array([-w,w])
        for i in range(9): Q+=[(a,b,i*f,(i+1)*f) for a,b in zip(U,U[1:]) if not(porta and a==-D[0] and i<5)]
        if leve: Q=[Q[0]]+[(-w,w,i*f,min(i+2,9)*f) for i in range(0,9,2)]
        Q=np.array(Q,float); u=Q[:,[0,1,1,0]]; v=Q[:,[2,2,3,3]]; C=MARROM*(1+.10*_ru(u*12,v+az,30,1.1,12)[...,None])*(.66+.34*_lis(v/1.1+.3))[...,None]; k=np.round(Q[:,2]/f).astype(int)
        uv=np.stack([u/1.707+(k*.37+az*.013)[:,None],.5+.25*(k%2)[:,None]+(Q[:,3]-Q[:,2])[:,None]/f*.25*np.array([1,1,0,0])],-1); _placas(m,AZULEJO,az,w,Q,C,uv)
        if porta:
            d,h=D
            if leve: _placas(m,'moldura',az,w+.06,[(-d,d,0,h)],[CREME]); _placas(m,'moldura',az,w+.12,[(-d+.2,d-.2,0,h-.2)],[(.22,.23,.225)]); continue
            _placas(m,'moldura',az,w+.05,[(-d,-d+.2,0,h),(d-.2,d,0,h),(-d+.2,d-.2,h-.2,h)],[CREME]*3); _placas(m,'moldura',az,w-.16,[(-d+.2,d-.2,0,h-.2)],[ESCURO])
            for s in(-1,1): _placas(m,'moldura',az+90*s,d,[(-s*w-.05,-s*w,0,h) if s>0 else (w,w+.05,0,h)],[CREME]); _placas(m,'moldura',az-90*s,-(d-.2),[(s*w-.16,s*w+.05,0,h-.2) if s>0 else (-w-.05,-w+.16,0,h-.2)],[np.array(CREME)*.8])
            b=.05; n=7; x=np.linspace(-d+.2,d-.2,n+1); y=np.linspace(.04,h-.2,14); _placas(m,'moldura',az,w-.10,[(q-b/2,q+b/2,0,h-.2) for q in x[1:-1]]+[(-d+.2,d-.2,q-b/2,q+b/2) for q in y],[(.46,.485,.45)])
    m.add('moldura',[(-w,H,w),(w,H,w),(w,H,-w),(-w,H,-w)],[UP]*4,[(-w,w),(w,w),(w,-w),(-w,-w)],np.array([.40,.36,.31]),[0,1,2,0,2,3])
    # painel claro da face sul, só visto de lado na foto oeste (estimativa)
    _placas(m,'moldura',180,w+.06,[(-2.3,2.3,3.1,3.7),(-2.3,2.3,2.45,3.1)]+([] if leve else [(-2.3,-1.95,0,2.45),(-.45,.45,0,2.45),(1.95,2.3,0,2.45)]),[(.82,.81,.75),(.42,.49,.55)]+([] if leve else [CREME]*3))
    if leve: return
    for az,u,e in((0,-2.15,1),(0,2.0,1),(90,-2.15,1),(90,.1,.8),(90,2.4,1),(180,-1.9,1),(180,1.9,1),(270,0,1)):       # refletores deitados na beira
        with m.com(rotY(math.radians(az)),(0,H,0)): m.caixa('moldura',(-u,.07,-w+.32),(.42*e,.14,.34),(.16,.16,.17),base=False)
    with m.com(rotY(math.radians(-14)),(0,H,0)): m.caixa('moldura',(0,.23,-w+.75),(.46,.46,.2),(.09,.09,.1),base=False); m.quad('moldura',(.16,.12,-w+.62),(-.16,.12,-w+.62),(-.16,.4,-w+.62),(.16,.4,-w+.62),(.62,.64,.64))
def _pecas(m,r,H,n,volta,cor1,cor2,som,s,leve):
    """cilindro de azulejo: cada quadro pega duas peças por duas da textura e tem um leve bamboleio que quebra o brilho; volta = repetições da textura em redor"""
    g=np.random.default_rng(s); a=np.arange(n+1)*360/n-180; T,B=np.meshgrid(a[:-1],np.arange(len(H)-1)); T=T.ravel(); B=B.ravel(); k=len(T); t=T[:,None]+np.array([0,1,1,0])*360/n; h=np.stack([H[B],H[B],H[B+1],H[B+1]],1)
    b=0 if leve else 1.6; N=_cil(t+b*g.uniform(-1,1,(k,1)),1,0); N[...,1]=math.radians(b)*g.uniform(-1,1,(k,1)); C=_mist(cor1,cor2,g.uniform(0,1,k))*g.uniform(.93,1.07,(k,1)); C=C[:,None]*som(t,h)[...,None]
    q=np.round((H[1:]-H[:-1])/.205/2) if leve else np.ones(len(H)-1); v=.25*g.integers(0,2,k)*(not leve); uv=np.stack([(t+180)/360*volta+(g.integers(0,16,k)/16)[:,None],v[:,None]+.25*np.maximum(q[B],1)[:,None]*np.array([1,1,0,0])],-1)
    m.add(AZULEJO,_cil(t,r,h).reshape(-1,3),N.reshape(-1,3),uv.reshape(-1,2),C.reshape(-1,3),np.arange(k)[:,None]*4+[0,1,2,0,2,3])
def _tambor(m,leve):
    """tambor de azulejo azul e anel creme com abas, placa de bronze"""
    n=14 if leve else 48; H=np.array([3.84,4.66,5.04]) if leve else np.linspace(3.84,5.04,4); _pecas(m,1.34,H,n,6,(.17,.215,.375),(.205,.235,.315),lambda t,h:np.where(h>5,.55,.8+.2*_lis((h-3.8)/.7)),5,leve)
    c=np.array(CREME); s=np.array([.30,.30,.28]); P=[(1.33,5.03),(1.475,5.03),(1.475,5.09),(1.40,5.12),(1.37,5.20),(1.37,5.47),(1.37,5.75),(1.37,5.98),(1.40,6.08),(1.475,6.12),(1.475,6.18),(1.0,6.2)]; C=[s,s,c,c,c*.98,c,c*.97,c*.86,c*.62,c*.6,c,c*.9]
    if leve: P=[P[i] for i in(0,1,2,7,9,10,11)]; C=[C[i] for i in(0,1,2,7,9,10,11)]
    _roda(m,'moldura',P,C,14 if leve else 32,.05,6)
    t=np.linspace(30,61,2 if leve else 5); T=np.stack([t[:-1],t[1:],t[1:],t[:-1]],1); h=np.array([5.33,5.33,5.86,5.86]); m.add('moldura',_cil(T,1.485 if leve else 1.42,h).reshape(-1,3),_cil(T,1,0).reshape(-1,3),np.stack([T*R0,np.broadcast_to(-h,T.shape)],-1).reshape(-1,2),np.array([.20,.29,.265]),np.arange(len(T))[:,None]*4+[0,1,2,0,2,3])
def _contornos(leve):
    o=[]
    for n,p in _le(VAOS):
        p=p+(p[:,1:]>26.8)*[0,1.6]       # os de cima seguem abertos para dentro da coroa
        for _ in range(0 if leve else 2): q=np.roll(p,-1,0); p=np.stack([p*.75+q*.25,p*.25+q*.75],1).reshape(-1,2)      # amacia as quinas do traçado
        g=Polygon(p*[R0,1]).buffer(0).simplify(.05 if leve else .012); o+=[translate(g,d*360*R0) for d in(-1,0,1)]
    return unary_union(o)
SECOES=(6.17,21.68),(22.68,27.9)
def _trelica(m,V,leve):
    """as duas camisas vazadas em volta do fuste, com espessura: fora, dentro e a parede de cada vão"""
    pa,ph,es=(30,2.6,0) if leve else (18,1.1,.06); g=np.random.default_rng(21); mat='moldura'
    for h0,h1 in SECOES:
        folha=box(-172*R0,h0,188*R0,h1).difference(V); T=np.arange(-172,188.1,pa); H=np.linspace(h0,h1,round((h1-h0)/ph)+1)
        for a,b in zip(T,T[1:]):
            for c,d in zip(H,H[1:]):
                f=1+.09*g.uniform(-1,1)
                for p in partes(folha.intersection(box(a*R0,c,b*R0,d))):
                    q=triang(p); A,B=q[:,1]-q[:,0],q[:,2]-q[:,0]; s=A[:,0]*B[:,1]-A[:,1]*B[:,0]; q=np.where((s<0)[:,None,None],q[:,::-1],q); X,I=np.unique(np.round(q.reshape(-1,2),6),axis=0,return_inverse=True); I=I.reshape(-1,3); t,h=X[:,0]/R0,X[:,1]; r=_raio(t,h); N=_normal(t,h); C=_patina(t,h)*f; uv=X*[1,-1]
                    m.add(mat,_cil(t,r,h),N,uv,C,I)
                    if not es: continue
                    m.add(mat,_cil(t,r-es,h),-N,uv,C*.42,I[:,::-1]); p=shapely.geometry.polygon.orient(p,1.)
                    for an in(p.exterior,*p.interiors):
                        k=np.asarray(an.coords)[:,:2]; A,B=k[:-1],k[1:]; n=lambda x,z:(abs(A[:,x]-z)<1e-6)&(abs(B[:,x]-z)<1e-6); fora=~(n(0,a*R0)|n(0,b*R0)|n(1,c)|n(1,d))|(n(1,c)&(c==22.68))|(n(1,d)&(d==h1)); A,B=A[fora],B[fora]
                        if len(A)==0: continue
                        f2=lambda Z,e:_cil(Z[:,0]/R0,_raio(Z[:,0]/R0,Z[:,1])-e,Z[:,1]); Q=np.stack([f2(A,0),f2(A,es),f2(B,es),f2(B,0)],1); w=np.cross(Q[:,1]-Q[:,0],Q[:,3]-Q[:,0]); l=np.linalg.norm(w,axis=1); w=w/np.maximum(l,1e-9)[:,None]; K=np.stack([_patina(Z[:,0]/R0,Z[:,1])*e for Z,e in((A,1.12),(A,.8),(B,.8),(B,1.12))],1)
                        u=np.r_[0,np.cumsum(l/es)][:-1]; m.add(mat,Q.reshape(-1,3),np.repeat(w,4,0),np.stack([np.stack([u,u,u+l/es,u+l/es],1),np.tile([0,es,es,0],(len(A),1))],-1).reshape(-1,2),K.reshape(-1,3),np.arange(len(A))[:,None]*4+[0,1,2,0,2,3])
def _fuste(m,V,leve):
    """cilindro de azulejo escuro, mais escuro onde a treliça o cobre"""
    for k,(h0,h1) in enumerate(SECOES):
        cheio=box(-560*R0,h0-1,560*R0,h1+2).difference(V); ph=.82 if leve else .41
        _pecas(m,.94,np.linspace(h0,h1+.1,round((h1-h0)/ph)+1),12 if leve else 32,4,(.195,.215,.30),(.24,.262,.30),lambda t,h:.42+.58*_lis(shapely.distance(shapely.points(t*R0,h),cheio)/.42),31+k,leve)
def _gola(m,leve):
    """o anel de cima, recolhido entre as duas camisas"""
    n=12 if leve else 26; c=np.array([.62,.685,.655]); e=np.array([.20,.22,.22]); p=np.array([.52,.57,.57])
    _roda(m,'moldura',[(.965,21.66),(.965,22.2),(.965,22.66)],[c*.95,c,c*.55],n,.05,41)
    _roda(m,'moldura',[(1.06,21.56),(1.145,21.60),(1.145,21.69),(.95,21.71)],[p*.8,p,p*1.1,p],n,.04,42); _roda(m,'moldura',[(.95,22.65),(1.15,22.65),(1.15,22.74),(1.05,22.80)],[e,e,p,p],n,.04,43)
COBRA=np.array([(-.12,0,.27),(.15,-.01,.265),(.36,-.06,.25),(.58,-.08,.235),(.80,.02,.215),(.96,.10,.195),(1.12,.115,.17),(1.24,.10,.15),(1.35,.10,.15),(1.45,.105,.11)])      # fora, altura, raio do corpo
def _cobra(m,az,h,r0,leve,s):
    """serpente de bronze: corpo ondulado, crista no dorso, boca aberta e língua"""
    o=_cil(az,1,0); l=_cil(az+90,1,0); g=np.random.default_rng(s); X=lambda q:o*(r0+np.asarray(q)[...,[0]])+UP*(h+np.asarray(q)[...,[1]]); n=5 if leve else 8; c0=_mist((.26,.375,.395),(.32,.335,.32),g.uniform(0,.8)); mat='moldura'
    def corpo(q,k,n):
        P=_curva(q,k); f=(1+.16*g.uniform(-1,1,(k,n+1,1))); f[:,-1]=f[:,0]; a=np.linspace(0,2*np.pi,n+1); f*=(.80+.25*np.sin(a+.0))[None,:,None]; m.tubo(mat,X(P[:,:2]),P[:,2],np.broadcast_to(c0,(k,n+1,3))*f,n,False); return P
    corpo(COBRA,6 if leve else 13,n); corpo([(1.27,.12,.12),(1.42,.17,.145),(1.57,.215,.13),(1.71,.245,.10),(1.82,.26,.062),(1.88,.262,.012)],3 if leve else 6,4 if leve else 7); corpo([(1.27,.08,.12),(1.40,.025,.13),(1.50,-.05,.115),(1.59,-.13,.09),(1.67,-.205,.055),(1.71,-.24,.012)],3 if leve else 5,4 if leve else 7)
    q=X([(1.48,.095),(1.48,.055),(1.86,.075)]); _tri(m,mat,q,c0*.8,True)
    if leve: return
    for u in np.linspace(.56,1.0,6): a=np.interp(u,COBRA[:,0],COBRA[:,1])+np.interp(u,COBRA[:,0],COBRA[:,2]); _tri(m,mat,X([(u-.055,a-.02),(u+.055,a-.02),(u-.02,a+.045)]),c0*.9,True)
    for e in(-1,1): m.esfera(mat,X([(1.50,.32)])[0]+l*e*.075,.03,c0*1.3,6,4)
MIOLO=np.array([(26.5,1.13),(27,1.28),(27.6,1.40),(28.1,1.42),(28.6,1.33),(29.2,1.13),(29.8,.87),(30.3,.62),(30.7,.37),(30.95,.14)])     # altura, raio do miolo da coroa
CLARAS=(0,30.0),(-45,29.4),(-20,28.9),(50,29.9),(100,28.8),(160,28.9),(98,30.5),(235,29.3)      # escamas que brilham como vidro nas fotos (ângulo, altura)
def _coroa(m,leve):
    """a flor: escamas de metal sobrepostas, lisas e estufadas, cada uma com a beira em dedos que se abrem; mastro na ponta"""
    g=np.random.default_rng(51); R=lambda h:np.interp(h,MIOLO[:,0],MIOLO[:,1]); mat='moldura'; es=np.array([.15,.16,.175]); q4=np.array([0,1,2,0,2,3])
    M=MIOLO[::2] if leve else MIOLO; _roda(m,mat,[(.9,26.45)]+[(r-.05,h) for h,r in M],[es*.7]*(len(M)+1),8 if leve else 16,.1,52)
    F=((26.42,.85,11),(27.05,.95,10),(27.65,1.0,10),(28.25,.95,10),(28.8,.85,9),(29.3,.75,8),(29.75,.65,7),(30.15,.55,5),(30.5,.5,4)) if not leve else ((26.48,1.2,7),(27.5,1.2,7),(28.4,1.1,7),(29.2,1.0,6),(29.9,.9,5),(30.4,.65,3))
    K=np.array([(0,.5),(0,0),(.30,.22),(.5,.52),(.43,.80),(.20,.96),(0,1),(-.20,.96),(-.43,.80),(-.5,.52),(-.30,.22)] if not leve else [(0,.5),(0,0),(.5,.5),(.25,1),(-.25,1),(-.5,.5)]); u,v=K.T; k=len(K); I=np.array([(0,q,q%(k-1)+1) for q in range(1,k)])
    for i,(hb,L,n) in enumerate(F):
        for j in range(n):
            a=360*(j+.5*(i%2))/n+g.uniform(-7,7); w=2*math.pi*R(hb+L*.5)/n*1.3*g.uniform(.9,1.15); e=g.uniform(.9,1.12); ab=g.uniform(.07,.21)*(1 if i<7 else .7)*(1.6 if leve else 1)
            def X(u,v,d=0.): u,v=np.broadcast_arrays(np.asarray(u,float),np.asarray(v,float)); h=hb+L*e*v; r=R(h)+.02+ab*np.maximum(v,0)**1.6+d-.10*(u/.5)**2*(v>.05); return _cil(a+np.degrees(u*w/np.maximum(r,.25)),r,h)
            claro=any(((a-A+180)%360-180)**2/20**2+(hb+L*.55-H)**2/.36**2<1 for A,H in CLARAS); c=_mist((.38,.425,.455),(.245,.27,.29),g.uniform(0,1))*(1 if i>1 else .82); c=_mist(c,(.29,.24,.21),g.uniform(0,.55)*(i<(2 if leve else 3))*_lis(1-abs((a-65+180)%360-180)/85)); c=np.array([.50,.575,.63]) if claro else c*g.uniform(.85,1.2)
            P=X(u,v,.05*(np.arange(k)==0)); N=np.cross(X(u+.03,v)-X(u-.03,v),X(u,v+.03)-X(u,v-.03)); N/=np.linalg.norm(N,axis=1,keepdims=True); m.add(mat,P,N,np.stack([P[:,0]+P[:,2],-P[:,1]],-1),c*np.where(np.arange(k)==0,1.15,.50+.48*v)[:,None],I)
            for q in np.linspace(-1,1,3 if leve else 9):       # os dedos da beira: sobem, afinam e viram para fora
                b=q*.46; v0=1-.52*abs(q)**2.2; d=(.2 if leve else .105)/w; s=g.uniform(-.05,.05); co=g.uniform(.11,.22)*(1 if i<7 else .75)/L; Q=X([b-d*.5,b+d*.5,b*1.15+s+d*.22,b*1.15+s-d*.22],[v0-.05,v0-.05,v0+co*.65,v0+co*.65]); Q[2:]+=_cil(a+np.degrees(b*w/R(hb+L)),co*L*.6,0)
                _tri(m,mat,Q[[0,1,2]] if leve else Q[q4],c*g.choice([.7,.95,1.3]),True)
    m.tubo(mat,[(0,30.85,0),(0,32,0)],.03 if not leve else .035,(.62,.62,.60),4 if not leve else 3,False)
    if not leve: m.caixa(mat,(-.09,31.55,0),(.12,.24,.12),(.62,.30,.24)); m.tubo(mat,[(-.16,31.2,0),(.16,31.2,0)],.012,(.5,.5,.5),3,False)
def torre_cristal(m,c,y,leve=False):
    """Torre de Cristal em c=(x,z), com o piso em y. leve=True guarda a silhueta com um sexto dos triângulos"""
    m.torre=(float(c[0]),float(c[1])); V=_contornos(leve)
    with m.com(None,(c[0],y,c[1])):
        _base(m,leve); _tambor(m,leve); _fuste(m,V,leve); _trelica(m,V,leve); _gola(m,leve); _coroa(m,leve)
        for i in range(4): _cobra(m,90*i,5.66,1.34,leve,61+i); _cobra(m,90*i,22.17,.93,leve,71+i)
# ---- as esculturas do molhe ----
# lugar na fila do gerador (de 6,5 em 6,5 m, do norte para o sul, com a torre no 8) -> peça que a foto oeste mostra mais perto dali
FILA={0:'passaros',1:'ovos',2:'pilar',3:'pilar',4:'pilar',5:'muro',6:'marcos',7:'guardias',9:'garrafa',10:'castelo',11:'ovos',12:'totem',13:'totem',14:'passaros',15:'pilar'}
TOM=dict(e=(.33,.225,.205),l=(.62,.40,.27),n=(.47,.315,.235),t=(.46,.36,.28),c=(.74,.66,.56),p=(.70,.745,.73),b=(.33,.205,.185),a=(.80,.62,.30),m=(.50,.325,.22),z=(.42,.40,.33),g=(.50,.495,.42),q=(.58,.555,.44),v=(.20,.30,.265),k=(.55,.39,.265),s=(.40,.31,.25),f=(.27,.205,.18))
GUARDIA='.19 0 e .225 .06 e .225 .52 n .205 .545 c .23 .57 l .235 1.0 n .225 1.03 c .245 1.1 e .24 1.22 e .205 1.26 c .22 1.3 t .215 1.49 t .195 1.52 c .215 1.56 l .21 1.81 l .19 1.84 c .21 1.88 l .205 2.17 n .195 2.2 c .235 2.32 e .235 2.42 e .2 2.54 p .135 2.66 p .1 2.8 p .092 2.92 p'
POTE='.15 0 m .165 .16 a .165 .19 c .125 .2 b .15 .24 a .24 .36 a .25 .38 m .25 .51 m .235 .53 a .22 .66 a .205 .67 z .19 .75 z .185 .76 a .11 .95 a .05 1.08 a'
GARRAFA='.27 0 l .2 .32 l .22 .5 l .3 .74 l .12 .75 b .15 .8 n .21 1.15 n .2 1.25 n .13 1.6 n .1 1.75 n .115 1.78 e .115 1.86 e 0 1.87 e'
TORREAO='.2 0 s .2 .55 s .165 .58 f .19 .62 s .185 1.35 s .16 1.38 f .19 1.42 s .18 1.8 s .15 1.98 c .06 2.1 s 0 2.12 s'
TOTEM='.3 0 f .34 .22 f .26 .5 f .33 .85 e .3 1.05 c .24 1.2 f .35 1.55 n .3 1.85 f .22 2.05 c .3 2.35 e .22 2.65 f .24 2.85 c .15 3.05 f .19 3.3 c .1 3.55 n .02 3.8 n'
def _torno(m,perf,n,s,leve,p=(0,0,0),passo=3,var=0.):
    v=perf.split(); f=1+var*np.random.default_rng(s).uniform(-1,1,len(v)//3); q=[(float(a)*k,float(b),TOM[c]) for a,b,c,k in zip(v[::3],v[1::3],v[2::3],f)]; q=q[:1]+q[1:-1:passo]+q[-1:] if leve else q
    with m.com(None,p): _roda(m,'ceramica',[k[:2] for k in q],[k[2] for k in q],6 if leve else n,.07,s)
def _bloco(m,p,t,c,mat='moldura'): m.caixa(mat,(p[0],p[1]+t[1]/2,p[2]),t,TOM[c] if isinstance(c,str) else c,base=False)
def _corpo(m,mat,q,c,n,k,leve):
    """tubo liso por pontos (x,y,z,raio)"""
    P=_curva(q,max(4,k//3) if leve else k); m.tubo(mat,P[:,:3],np.maximum(P[:,3],.004),c,5 if leve else n,False)
def _guardias(m,leve,s):
    # duas colunas de anéis esmaltados, gargalo prateado e cabeça de ave virada para o norte
    for x,z,e in((-.6,-.2,1.),(1.4,.25,.95)):
        _bloco(m,(x,0,z),(.95,.5,.95),'q'); _bloco(m,(x,.5,z),(.62,.09,.62),'e')
        with m.com(np.eye(3)*e,(x,.59,z)): _torno(m,GUARDIA,12,s+int(x*9),leve); _corpo(m,'ceramica',[(0,2.86,0,.095),(0,3.0,0,.10),(0,3.07,-.08,.095),(0,3.06,-.18,.07),(0,3.03,-.30,.04),(0,3.01,-.40,.008)],TOM['b'],7,8,leve)
def _serpentina(m,leve,s):
    # a coluna marrom que serpenteia e o pote amarelo com o pássaro em cima, no mesmo muro baixo
    _bloco(m,(0,0,0),(1.2,.58,2.1),'q'); y=.58; D=[(0,.42),(.22,.34),(.62,.28),(1.05,.25),(1.25,.24),(1.42,.17),(1.58,.17),(1.79,.21),(2.06,.18),(2.3,.15),(2.5,.205),(2.7,.16),(2.88,.205),(3.08,.15),(3.33,.01)]; Z=[0,0,0,-.01,-.02,.03,.02,0,.03,-.02,-.05,-.09,-.04,-.15,-.31]
    _corpo(m,'ceramica',[(.09*math.sin(2.6*h) if h<3 else .05,y+h,.45+z,r) for (h,r),z in zip(D,Z)],TOM['s'],8,30,leve)
    with m.com(None,(0,y,-.5)): _roda(m,'moldura',[(.29,0),(.28,.36),(.225,.37),(.22,.74),(0,.75)],[TOM['g']]*5,6 if leve else 12,.05,s)
    _torno(m,POTE,13,s+1,leve,(0,y+.74,-.5),2); _ave(m,(0,y+.74+1.04,-.5),.45,(.74,.60,.40),leve)
def _ave(m,p,e,c,leve,giro=0.):
    # pássaro pousado: cauda, corpo, pescoço e bico num volume só
    with m.com(rotY(giro)*e,p): _corpo(m,'ceramica',[(0,.33,.46,.015),(0,.27,.30,.07),(0,.20,.10,.155),(0,.20,-.08,.165),(0,.31,-.21,.115),(0,.44,-.25,.07),(0,.52,-.28,.075),(0,.52,-.37,.04),(0,.49,-.46,.006)],c,7,11,leve)
def _muro(m,leve,s):
    # o pilar mais perto da torre e, logo depois, o muro da serpentina e do pote
    with m.com(None,(0,0,-2.2)): _pilar(m,leve,s)
    with m.com(None,(0,0,1.7)): _serpentina(m,leve,s)
def _marcos(m,leve,s):
    # pedestais brancos com um ovo e um pássaro
    for q,z in enumerate((-1.1,1.1)):
        with m.com(None,(0,0,z)): _roda(m,'moldura',[(.21,0),(.20,.8),(.26,.84),(.26,.92),(0,.93)],[(.80,.79,.73)]*5,6 if leve else 12,.03,s+q)
    m.esfera('ceramica',(0,1.2,-1.1),(.2,.29,.2),TOM['v'],*((5,4) if leve else (9,6))); _ave(m,(0,.93,1.1),.7,(.27,.36,.35),leve,.8)
def _garrafa(m,leve,s): _bloco(m,(0,0,0),(.8,.95,.8),(.42,.36,.28)); _torno(m,GARRAFA,12,s,leve,(0,.95,0),2)
def _castelo(m,leve,s):
    # feixe de colunas com cúpula e agulha
    _bloco(m,(0,0,0),(1.1,.5,1.1),'q'); _bloco(m,(0,.5,0),(.9,.62,.9),'s')
    for q,(x,z,e) in enumerate(((0,-.2,1.05),(.12,.22,1.),(-.24,.12,.85))): 
        if leve and q>1: break
        with m.com(np.diag([1,e,1]),(x,1.1,z)): _torno(m,TORREAO,8,s+q,leve,passo=2)
    m.tubo('moldura',[(0,3.25,-.2),(0,4.0,-.2)],[.035,.006],TOM['f'],3,False)
def _totem(m,leve,s):
    # um trecho da mesa comprida, com dois totens
    y=1.62+.05*(s%3); _bloco(m,(0,y-.45,0),(1.5,.45,4.5),(.56,.56,.49)); _bloco(m,(0,0,-1.6),(1.1,y-.45,.4),'g'); _bloco(m,(0,0,1.6),(1.1,y-.45,.4),'g')
    for q,z in enumerate((-1.45,1.45)):
        with m.com(np.diag([1,(1.,.93,.86,.97)[(s+q)%4],1]),(0,y,z)): _torno(m,TOTEM,9,s+q,leve,(0,0,0),2,.22)
def _pilar(m,leve,s):
    # pilar de azulejo miúdo, 7,4 m, mais largo até quase a metade, com um pássaro em cima (foto antiga)
    C=np.array([.37,.405,.365]); g=np.random.default_rng(s); H=np.linspace(0,7.38,10) if not leve else np.array([0,3.28,7.38])
    for h0,h1 in zip(H,H[1:]):
        w=.43 if h0<3.2 else .40
        for az in(0,90,180,270): n=round((h1-h0)/.205); u=g.integers(0,16)/16; _placas(m,AZULEJO,az,w,[(-w,w,h0,h1)],[C*g.uniform(.92,1.08)],np.array([[(u,.125*n if not leve else .5),(u+w*2/1.44,.125*n if not leve else .5),(u+w*2/1.44,0),(u,0)]]))
    for w,h in((.43,3.28),(.40,7.38)): m.add('moldura',[(-w,h,w),(w,h,w),(w,h,-w),(-w,h,-w)],[UP]*4,[(-w,w),(w,w),(w,-w),(-w,-w)],C*.9,[0,1,2,0,2,3])
    _ave(m,(0,7.38,0),.9,TOM['v'],leve,1.2)
def _ovos(m,leve,s):
    # ovos verdes entre as pedras, um deles aberto
    n=(6,4) if leve else (11,7); v=np.array(TOM['v'])
    for x,z,r,h in((-.2,-1.0,.30,.42),(.35,.95,.40,.30)): m.esfera('ceramica',(x,h-.04,z),(r,h,r*1.05),v,*n)
    P=lambda P:P+(P[...,[1]]>.12)*np.array([0,1,0])*(-.10*np.cos(np.arctan2(P[...,[2]],P[...,[0]])*6)*(P[...,[1]]>.3)); m.esfera('ceramica',(0,.62,0),(.42,.60,.42),v*1.1,*n)
    m.esfera('ceramica',(-.24,.70,-.02),(.21,.36,.27),v*.25,*n)
    for q in range(3 if leve else 6): a=q*2.4+s; m.esfera('moldura',(.9*math.cos(a),.08,1.5*math.sin(a)),(.42,.24,.34),(.55,.49,.42),5,3)
def _passaros(m,leve,s):
    for q,(x,z,e) in enumerate(((0,-.7,1.),(.25,.6,1.05),(-1.3,.1,.95))):
        if leve and q>1: break
        _bloco(m,(x,0,z),(.74,.95*e,.74),'k'); _ave(m,(x,.95*e,z),1.05*e,(.27,.36,.35),leve,.5*q-.3)
def _peca(m,c,y,h,r,leve=False):
    """h (2,5 a 5) e r (0,5 a 0,9) são os sorteios do gerador: viram tamanho (mais ou menos 6 %) e giro"""
    t=getattr(m,'torre',None); k=int(round((c[1]-t[1])/6.5))+8 if t else int(h*100)%16; s=int(round(h*100))
    with m.com(rotY((r-.7)*1.1)*(.94+.048*(h-2.5)),(c[0],y,c[1])): globals()['_'+FILA.get(k,'ovos')](m,leve,s)
def escultura(m,c,y,rng,leve=False):
    """uma peça do Parque das Esculturas em c=(x,z); chame torre_cristal antes, porque a peça depende do lugar em relação à torre.
    Gasta os mesmos três sorteios da versão antiga de marcos.py, para o resto do mapa não mudar"""
    h=float(rng.uniform(2.5,5)); r=float(rng.uniform(.5,.9)); rng.choice(['','','','']); _peca(m,c,y,h,r,leve)
# ---- o molhe ----
def _faixa(m,mat,V,tom,g,var=.0):
    """tira de quadrados facetados: V[i,k] = ponto i ao longo do molhe, ponto k do perfil (de dentro para fora); tom por k; var clareia e escurece cada pedra"""
    n,k=V.shape[:2]; a=np.r_[0,np.cumsum(np.linalg.norm(np.diff(V[:,0],axis=0),axis=1))]; b=np.r_[0,np.cumsum(np.linalg.norm(np.diff(V,axis=1),axis=2).mean(0))]; U=np.stack(np.broadcast_arrays(a[:,None],b[None]),-1)
    I=np.arange(n*k).reshape(n,k); q=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4); T=np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]]); P=V.reshape(-1,3)[T]; N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); l=np.linalg.norm(N,axis=1); o=l>1e-6; T,P,N=T[o],P[o],N[o]/l[o][:,None]
    C=np.asarray(tom,float)[T%k].mean(1)*(1+var*g.uniform(-1,1,(len(T),1))); m.add(mat,P.reshape(-1,3),np.repeat(N,3,0),U.reshape(-1,2)[T].reshape(-1,2),np.repeat(np.clip(C,0,1),3,0),np.arange(len(T)*3))
_CUBO=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)],float)/2; _LADOS=np.array([[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]])
def _pedras(m,mat,P,tam,tom,g):
    """blocos de granito soltos, cada um com tamanho, giro e tom próprios"""
    n=len(P); V=_CUBO*(1+g.uniform(-.32,.32,(n,8,3)))*(np.asarray(tam)*g.uniform(.65,1.25,(n,3)))[:,None]; a,b=g.uniform(0,2*math.pi,n),g.uniform(-.5,.5,n); ca,sa,cb,sb=np.cos(a),np.sin(a),np.cos(b),np.sin(b); o=np.zeros(n)
    R=np.stack([np.stack([ca,-sa*cb,sa*sb],1),np.stack([sa,ca*cb,-ca*sb],1),np.stack([o,sb,cb],1)],1)[:,[0,2,1]][:,:,[0,2,1]]; V=np.einsum('nij,nkj->nki',R,V)+np.asarray(P)[:,None]
    Q=V[:,_LADOS].reshape(-1,4,3); N=np.cross(Q[:,2]-Q[:,0],Q[:,3]-Q[:,1]); N/=np.linalg.norm(N,axis=1,keepdims=True); C=np.repeat(np.asarray(tom)*g.uniform(.72,1.3,(n,1)),24,0); u=np.array([[0,0],[1,0],[1,1],[0,1]])*1.2
    m.add(mat,Q.reshape(-1,3),np.repeat(N,4,0),(u[None]+g.uniform(0,3,(len(Q),1,2))).reshape(-1,2),np.clip(C,0,1),np.arange(len(Q))[:,None]*4+[0,1,2,0,2,3])
def molhe(m,terra,feita,y,leve=False):
    """o molhe de pedra que segura o parque, como nas duas fotos: do lado do porto, paredão escuro com pedras na linha da água; do lado do mar, o
    enrocamento, mais alto que o piso. terra = polígono do molhe; feita = terra que já tem muro de cais. Chame depois de torre_cristal"""
    t=Point(m.torre); g=np.random.default_rng(11); W=t.buffer(430,quad_segs=5); dentro=W.buffer(-3); junto=t.buffer(140)
    for p in partes(terra.intersection(W)):
        if p.distance(t)>1: continue
        q=np.asarray(shapely.geometry.polygon.orient(p,1).exterior.coords)[:,:2]; d=np.diff(q,axis=0); M=shapely.points((q[1:]+q[:-1])/2); vale=shapely.contains(dentro,M)&(shapely.distance(M,feita)>.5); L=np.where(vale,np.where(d[:,1]<0,-1,1),0)      # -1 porto (oeste), 1 mar
        r=int(np.nonzero(L==0)[0][0]) if (L==0).any() else 0; q=np.r_[np.roll(q[:-1],-r,0),q[r:r+1]]; L=np.roll(L,-r); c=np.r_[0,np.nonzero(np.diff(L))[0]+1,len(L)]
        for a,b in zip(c[:-1],c[1:]):
            if L[a]==0: continue
            linha=LineString(q[a:b+1])
            for parte,passo in((linha.intersection(junto),5 if leve else 1.6),(linha.difference(junto),8 if leve else 5)):
                for l in getattr(parte,'geoms',[parte]):
                    if l.is_empty or l.length<1: continue
                    e=np.asarray(l.segmentize(passo).coords)[:,:2]; u=np.gradient(e,axis=0); u/=np.linalg.norm(u,axis=1,keepdims=True); f=np.c_[u[:,1],-u[:,0]]      # para fora
                    def perfil(K,s=1.):
                        K=np.asarray(K,float); j=g.uniform(-1,1,(len(e),len(K),2))*K[:,2:]*s; w=K[:,0]+j[...,0]; h=K[:,1]+j[...,1]; return np.stack([e[:,None,0]+f[:,None,0]*w,h,e[:,None,1]+f[:,None,1]*w],-1)
                    if L[a]<0:
                        _faixa(m,'cais',perfil([(-.6,y-.1,0,0),(-.6,y+.25,0,0),(0,y+.25,0,0),(.2,.5,0,0)][1 if leve else 0:]),([(.52,.48,.42)]*2+[(.44,.40,.35),(.34,.30,.26)])[1 if leve else 0:],g)
                        _faixa(m,'rocha',perfil([(.05,1.0,0,.3),(1.2,.85,.45,.45),(2.7,.35,.6,.35),(4.6,-.6,.5,.1)]),[(.46,.42,.37),(.44,.40,.35),(.30,.27,.24),(.18,.17,.16)],g,.3)
                    else: _faixa(m,'rocha',perfil([(-7.5,y-.15,.6,0),(-6.1,y+.45,.7,.3),(-4.1,y+1.1,.7,.5),(-1.9,y+.95,.7,.5),(.7,y-.3,.7,.5),(3.6,-.6,.6,.1)]),[(.50,.49,.48),(.52,.51,.51),(.56,.55,.55),(.50,.50,.51),(.38,.37,.36),(.20,.19,.18)],g,.3)
                    if L[a]>0 and not leve and parte.distance(t)<100:
                        for w,h in((-6.2,.35),(-4.8,.95),(-3.2,1.25),(-1.5,.9),(.2,.15)):
                            k=np.arange(.6,l.length,1.35); c_=np.array([l.interpolate(v).coords[0] for v in k+g.uniform(-.5,.5,len(k))]); i=np.abs(k[:,None]/passo-np.arange(len(e))).argmin(1); w_=w+g.uniform(-.6,.6,len(k)); _pedras(m,'rocha',np.c_[c_[:,0]+f[i,0]*w_,y+h+g.uniform(-.3,.35,len(k)),c_[:,1]+f[i,1]*w_],(1.7,1.15,1.4),(.52,.51,.51),g)
if __name__=='__main__':
    A=[a for a in sys.argv[1:] if not a.startswith('--')]
    if '--textura' in sys.argv: print('cor do material:',round(textura(A[0] if A else os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','texturas','azulejo_torre.png')),3))
    else: raise SystemExit(__doc__)
