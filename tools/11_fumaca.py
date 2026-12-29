"""tools/11_fumaca.py : fumaça, poeira e fogo das partículas do kart -> texturas/part_fumaca_viva.png e part_fogo.png
Um simulador de fluido em 2D (campo de velocidade sem divergência, resolvido por Fourier) solta quatro baforadas diferentes e guarda 16 quadros de cada, em 8x8.
Fumaça: R e G = inclinação da superfície (para a luz do sol), B = sombra própria, A = densidade. Fogo: cor de corpo quente com transparência."""
import os,numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter
D=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'texturas'); n=192; Q=128
ky,kx=np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n,indexing='ij'); k2=kx*kx+ky*ky; k2[0,0]=1; Y,X=np.mgrid[:n,:n].astype(float)
def livre(u,v):
    U,V=np.fft.fft2(u),np.fft.fft2(v); d=(kx*U+ky*V)/k2; return np.fft.ifft2(U-kx*d).real,np.fft.ifft2(V-ky*d).real
def leva(f,u,v,dt): return map_coordinates(f,[Y-v*dt,X-u*dt],order=1,mode='nearest')
def redemoinho(u,v,e):      # devolve os rolinhos que a conta grossa apaga
    w=np.gradient(v,axis=1)-np.gradient(u,axis=0); gy,gx=np.gradient(np.abs(w)); l=np.hypot(gx,gy)+1e-5; return u+e*gy/l*w,v-e*gx/l*w
def baforada(sem,passos,fogo=False):
    R=np.random.default_rng(sem); N=lambda s:(lambda q:(q-q.mean())/q.std())(gaussian_filter(R.standard_normal((n,n)),s,mode='wrap')); c=n/2; r=np.hypot(X-c,Y-c*(1.0 if not fogo else 1.25)); d=np.clip(1.9-r/(n*(.155 if not fogo else .125))-.30*N(9)-.22*N(4)-.10*N(2),0,1); T=d.copy(); a=np.arctan2(Y-c,X-c)
    pe=np.exp(-(r/(n*.17))**2); u=N(13)*2.2+N(6)*2.6; v=N(13)*2.2+N(6)*2.6; o=[]
    for i in range(passos*7):
        if i%7==0: o.append((d.copy(),T.copy()))
        u,v=redemoinho(u,v,.34); v=v-T*(1.9 if fogo else .55); u,v=livre(u,v); u,v=leva(u,u,v,.16)*.985,leva(v,u,v,.16)*.985
        d=leva(d,u,v,.16); T=leva(T,u,v,.16)*(.984 if not fogo else .981); d=gaussian_filter(d,.22)*(.9990 if not fogo else .990)
    return o
borda=np.clip((1-np.hypot((X-n/2)/(n/2),(Y-n/2)/(n/2)))*6,0,1)
def red(a): return np.asarray(Image.fromarray(a.astype('f4')).resize((Q,Q),Image.LANCZOS))
F=np.zeros((Q*8,Q*8,4))
for b in range(4):
    for i,(d,_) in enumerate(baforada(40+b,16)):
        d=d*borda; g=gaussian_filter(d,1.3)*.6+gaussian_filter(d,5)*1.5; gy,gx=np.gradient(g); nx,ny=-gx*13,gy*13; l=np.sqrt(nx*nx+ny*ny+1); som=np.clip(1-.62*gaussian_filter(np.roll(d,-5,0),6)-.30*(d-gaussian_filter(d,4)),.25,1); al=(1-np.exp(-d*2.2))*(1-.25*i/15)
        k=b*16+i; y,x=(k//8)*Q,(k%8)*Q; F[y:y+Q,x:x+Q]=np.stack([red(nx/l*.5+.5),red(ny/l*.5+.5),red(som),red(al)],-1)
Image.fromarray((np.clip(F,0,1)*255+.5).astype('u1')).save(f'{D}/part_fumaca_viva.png')
P=np.array([[0,0,0,0],[.22,.05,.02,.28],[.62,.10,.02,.62],[1.0,.33,.04,.85],[1.0,.66,.16,.95],[1.0,.92,.58,1.0],[.96,.98,1.0,1.0]]); G=np.zeros((Q*4,Q*8,4))
for b in range(4):
    for i,(d,T) in enumerate(baforada(70+b,8,True)):
        h=np.clip(T*1.25,0,1)*borda; q=np.stack([np.interp(h,np.linspace(0,1,7),P[:,j]) for j in range(4)],-1); y,x=b*Q,i*Q; G[y:y+Q,x:x+Q]=np.stack([red(q[...,j]) for j in range(4)],-1)
Image.fromarray((np.clip(G,0,1)*255+.5).astype('u1')).save(f'{D}/part_fogo.png'); print('pronto')
