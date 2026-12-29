"""Céus HDR de cada circuito -> texturas/ceus/<pista>.hdr
Dispersão de Rayleigh, Mie e ozônio integrada ao longo do raio + nuvens volumétricas com ruído 3D procedural.
Projeção: largura = azimute (360 graus), altura = elevação (topo 90, base -4 graus). Uso: 07_ceus.py [pista ...]"""
import numpy as np, math, os, sys
from numba import njit, prange
D=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'texturas','ceus'); os.makedirs(D,exist_ok=True)
W,H=3072,768; EL0,EL1=math.radians(90),math.radians(-4)
# elevação e azimute iguais aos de scripts/pista.gd (CLIMA); tom = cor do céu desejada no horizonte e no topo
P=dict(recife_antigo=dict(el=24,az=100,cob=.44,sem=3,mie=1.6,ar=2.1,exp=12,nuv=1.0),boa_viagem=dict(el=57,az=60,cob=.41,sem=8,mie=.7,exp=7.5,nuv=1.0),olinda=dict(el=43,az=72,cob=.43,sem=12,mie=.8,exp=8.5,nuv=1.0),
  via_mangue=dict(el=36,az=78,cob=.36,sem=21,mie=1.0,ar=1.1,exp=9,nuv=1.0),travessia=dict(el=9.5,az=104,cob=.45,sem=33,mie=2.0,ar=3.3,exp=24,nuv=1.0),pontes=dict(el=32,az=-120,cob=.36,sem=41,mie=1.0,exp=.9,ar=1.3,nuv=.8,noite=1))
RE,RA=6371e3,6471e3; BR=np.array([5.8e-6,13.5e-6,33.1e-6]); BM=4.0e-6; BO=np.array([.65e-6,1.881e-6,.085e-6])
@njit(fastmath=True,cache=True)
def rede(n,sem):
    np.random.seed(sem); return np.random.random((n,n,n)).astype(np.float32)
@njit(fastmath=True,cache=True)
def amostra(g,x,y,z):
    n=g.shape[0]; xi=math.floor(x); yi=math.floor(y); zi=math.floor(z); fx=x-xi; fy=y-yi; fz=z-zi; fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy); fz=fz*fz*(3-2*fz)
    a=int(xi)%n; b=int(yi)%n; c=int(zi)%n; a1=(a+1)%n; b1=(b+1)%n; c1=(c+1)%n
    return ((g[a,b,c]*(1-fx)+g[a1,b,c]*fx)*(1-fy)+(g[a,b1,c]*(1-fx)+g[a1,b1,c]*fx)*fy)*(1-fz)+((g[a,b,c1]*(1-fx)+g[a1,b,c1]*fx)*(1-fy)+(g[a,b1,c1]*(1-fx)+g[a1,b1,c1]*fx)*fy)*fz
@njit(fastmath=True,cache=True)
def dens(g,x,y,z,cob,fino):
    h=(y-1100)/1500
    if h<=0 or h>=1: return 0.0
    s=1/2600.
    b=amostra(g,x*s,y*s*1.2,z*s)*.54+amostra(g,x*s*2.1+7,y*s*2.5,z*s*2.1)*.27+amostra(g,x*s*4.3,y*s*4.9+3,z*s*4.3)*.19; m=amostra(g,x*s*.23+31,5.5,z*s*.23)
    pf=min(1.0,h*7)*(1-max(0.0,(h-.25)/.75)**1.4); d=b*.86+m*.26-(.842-cob*.72)+(pf-1)*.55
    if d<=-.12: return 0.0
    if fino:
        e=amostra(g,x*s*9.7,y*s*10.3,z*s*9.7)*.5+amostra(g,x*s*21.,y*s*22.,z*s*21.)*.3+amostra(g,x*s*47.,y*s*47.,z*s*47.)*.2; d-=(1-abs(2*e-1))*.115
    return max(0.0,min(1.0,d*5.5))
@njit(fastmath=True,cache=True)
def prof(hh,cz):
    """profundidade óptica até o topo da atmosfera: (rayleigh, mie, ozônio)"""
    r=RE+hh; b=r*cz; q=b*b-(r*r-RA*RA); t=-b+math.sqrt(q); n=14; a=0.;m=0.;o=0.; u0=0.
    if cz<0 and b*b-(r*r-RE*RE)>0: return 1e9,1e9,1e9
    for i in range(n):
        u1=((i+1)/n)**2*t; u=(u0+u1)*.5; d=u1-u0; u0=u1; h=math.sqrt(r*r+u*u+2*b*u)-RE; a+=math.exp(-h/8000)*d; m+=math.exp(-h/1200)*d; o+=max(0.,1-abs(h-25000)/15000)*d
    return a,m,o
@njit(fastmath=True,parallel=True,cache=True)
def ceu(W,H,sx,sy,sz,g,cob,mie,exp,nuv,BR,BO):
    I=np.zeros((H,W,4),np.float32); bm=BM*mie
    a,m,o=prof(1500.,sy); Ts=np.empty(3)
    for c in range(3): Ts[c]=math.exp(-(BR[c]*a+bm*1.1*m+BO[c]*o))*20*exp/12
    for j in prange(H):
        el=EL0+(EL1-EL0)*(j+.5)/H
        for i in range(W):
            az=(i+.5)/W*2*math.pi-math.pi; dy=max(math.sin(el),.0008); ce=math.sqrt(1-dy*dy); dx=math.sin(az)*ce; dz=-math.cos(az)*ce; mu=dx*sx+dy*sy+dz*sz
            # atmosfera
            r=RE+20.; b=r*dy; t=-b+math.sqrt(b*b-(r*r-RA*RA)); n=26; od=0.;om=0.;oo=0.; R0=np.zeros(3); M0=np.zeros(3); u0=0.; MS=np.zeros(3)
            for k in range(n):
                u1=((k+1)/n)**2.2*t; u=(u0+u1)*.5; d=u1-u0; u0=u1; rr=math.sqrt(r*r+u*u+2*b*u); h=rr-RE; er=math.exp(-h/8000)*d; em=math.exp(-h/1200)*d; eo=max(0.,1-abs(h-25000)/15000)*d; od+=er; om+=em; oo+=eo
                cs=(r*sy+u*mu)/rr; la,lm,lo=prof(h,cs)
                for c in range(3):
                    tv=math.exp(-(BR[c]*od+bm*1.1*om+BO[c]*oo)); ts=math.exp(-min(80.,BR[c]*la+bm*1.1*lm+BO[c]*lo)); R0[c]+=er*tv*ts; M0[c]+=em*tv*ts; MS[c]+=(er*BR[c]+em*bm)*tv*(.055*max(.05,sy+.12))
            pr=.0596831*(1+mu*mu); gg=.78; pm=.1193662*(1-gg*gg)*(1+mu*mu)/((2+gg*gg)*(1+gg*gg-2*gg*mu)**1.5); L=np.empty(3)
            for c in range(3): L[c]=20*exp/12*(R0[c]*BR[c]*pr+M0[c]*bm*pm+MS[c])
            # nuvens
            T=1.; C=np.zeros(3)
            if dy>.012:
                cu=RE*dy; t0=-cu+math.sqrt(cu*cu+2*RE*1100.); t1=-cu+math.sqrt(cu*cu+2*RE*2600.); n=int(44+60*(1-dy)); dt=(t1-t0)/n; jit=((i*0.7548776+j*0.5698402)%1.)
                f1=.0795775*(1-.6)/max(.02,(1+.6-2*math.sqrt(.6)*mu))**1.5; f2=.0795775*(1-.06)/(1+.06+2*math.sqrt(.06)*mu)**1.5; fase=(f1*.62+f2*.38)*9.0+.32
                if t0<60000:
                    for k in range(n):
                        t=t0+(k+jit)*dt; h=20+t*dy+t*t/(2*RE); x=dx*t; z=dz*t; q=dens(g,x,h,z,cob,True)
                        if q<=0: continue
                        s=0.; l=0.
                        for w in range(6): p=(70.,170.,330.,560.,900.,1500.)[w]; dl=p-l; l=p; s+=dens(g,x+sx*(p-dl*.5),h+sy*(p-dl*.5),z+sz*(p-dl*.5),cob,w<2)*dl
                        ex=q*.0075*nuv*dt; be=max(math.exp(-s*.0068),.32*math.exp(-s*.0017)); po=1-.55*math.exp(-q*8-s*.004); alt=(h-1100)/1500; a=1-math.exp(-ex)
                        for c in range(3): C[c]+=T*a*(Ts[c]*be*po*fase*.165+(L[c]*.35+Ts[c]*.012+(.16,.21,.30)[c]*exp/12*.9*(.35+.75*max(sy,.12)))*(.42+.58*alt))
                        T*=1-a
                        if T<.01: break
                    ae=1-math.exp(-t0/21000.); 
                    for c in range(3): C[c]=C[c]*(1-ae)+L[c]*(1-T)*ae
            for c in range(3): I[j,i,c]=L[c]*T+C[c]
            I[j,i,3]=T
    return I
def rgbe(arq,I):
    m=I.max(-1); e=np.where(m>1e-9,np.ceil(np.log2(np.maximum(m,1e-9))),-128); f=np.where(m>1e-9,256/2.**e,0); O=np.zeros(I.shape[:2]+(4,),np.uint8); O[...,:3]=np.clip(I*f[...,None],0,255); O[...,3]=np.where(m>1e-9,e+128,0)
    with open(arq,'wb') as a:
        a.write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n'%(I.shape[0],I.shape[1]))
        for l in O:      # RLE por canal
            a.write(bytes((2,2,I.shape[1]>>8,I.shape[1]&255)))
            for c in range(4):
                v=l[:,c].tobytes()
                for i in range(0,len(v),128): b=v[i:i+128]; a.write(bytes((len(b),))+b)
if __name__=='__main__':
    for k in(sys.argv[1:] or P):
        p=P[k]; el,az=math.radians(p['el']),math.radians(p['az']); g=rede(64,p['sem']); I=ceu(W,H,-math.sin(az)*math.cos(el),math.sin(el),math.cos(az)*math.cos(el),g,p['cob'],p['mie'],float(p['exp']),p['nuv'],BR*p.get('ar',1),BO*p.get('ar',1))
        A=I[...,:3]; 
        if p.get('noite'): L=A.mean(-1,keepdims=True); A=(A*.45+L*np.array([.42,.55,1.0])*.75); q=np.linspace(94,0,H)[:,None,None]-4; A=A*np.array([.80,.92,1.12])+np.array([.20,.10,.05])*np.exp(-np.maximum(q,0)/7.)*.55+np.array([.012,.016,.040])      # clarão da cidade no horizonte
        if p.get('noite') and os.path.exists(f'{D}/../../tools/astros/via_lactea.npy'):      # Via Láctea real (10_estrelas.py), atrás das nuvens
            from PIL import Image
            V=np.load(f'{D}/../../tools/astros/via_lactea.npy').astype('f4'); V=np.stack([np.asarray(Image.fromarray(V[...,c]).resize((W,H),Image.BICUBIC)) for c in range(3)],-1); A=A+np.maximum(V,0)*np.array([.95,1.0,1.18])*2.2*(I[...,3:]**1.6)
        # guarda a luminância média para o jogo equilibrar luz de céu e sol
        lum=float((A*[.2126,.7152,.0722]).sum(-1)[:int(H*.9)].mean()); rgbe(f'{D}/{k}.hdr',np.maximum(A,0)); np.save(f'{D}/../../.godot/ceu_{k}.npy',I[::4,::4]) if os.path.isdir(f'{D}/../../.godot') else 0; print(k,'luminância média',round(lum,3),'horizonte',np.round(A[int(H*.93)].mean(0),2),'topo',np.round(A[40].mean(0),2),flush=True)
