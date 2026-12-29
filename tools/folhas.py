"""Folhagem desenhada: palma, ramo de mangueira, ramo de folha larga (castanhola), ramo miúdo e ramo florido, com transparência."""
import math, numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
def folha(d,p,ang,l,w,c,curva=.0,ponta=1.25,largo=.42,nerv=1.35):
    """folha com duas metades de tons diferentes, curva e nervura; largo = onde fica a parte mais larga (0 a 1)"""
    n=11; t=np.linspace(0,1,n); a=ang+curva*t; ds=l/(n-1); q=np.array(p,float)+np.c_[np.r_[0,np.cumsum(np.cos(a[:-1])*ds)],np.r_[0,np.cumsum(np.sin(a[:-1])*ds)]]
    e=math.log(.5)/math.log(largo); r=w*.5*np.sin(math.pi*np.clip(t,0,1)**e)**(1/ponta); nr=np.c_[-np.sin(a),np.cos(a)]
    A,B=q+nr*r[:,None],q-nr*r[:,None]; k1,k2=(1.10,.80) if math.sin(ang)<.3 else (.82,1.08)
    for L,k in((A,k1),(B,k2)): d.polygon([tuple(v) for v in np.r_[q,L[::-1]]],fill=tuple(int(min(255,x*k)) for x in c)+(255,))
    d.line([tuple(v) for v in q[:-1]],fill=tuple(int(min(255,x*nerv)) for x in c)+(255,),width=max(2,int(w*.055)))
def grava(im,f,tam,sangra):
    """reduz e espalha a cor das folhas para trás da transparência, para não nascer borda escura"""
    im=im.resize(tam,Image.LANCZOS); a=np.asarray(im); I=distance_transform_edt(a[...,3]<200,return_distances=False,return_indices=True); rgb=a[...,:3][I[0],I[1]]; Image.fromarray(np.dstack([rgb,a[...,3]])).save(f)
def tom(r,b,v=.16): k=1+r.uniform(-v,v); m=r.uniform(-.10,.14); return (b[0]*k*(1+m),b[1]*k,b[2]*k*(1-m))
def palma(f):
    S=2; im=Image.new('RGBA',(512*S,1024*S),(0,0,0,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(40); n=62
    for ordem in(0,1):
        for i in range(n):
            t=i/(n-1); y=(1000-t*905)*S; L=(math.sin(min(1.,t*1.02+.10)*2.75)**.8*.93+.07)*238*S
            for s in(-1,1):
                if r.random()<.05: continue
                if (i+(s>0))%2!=ordem: continue
                an=-(.42+.62*t+r.uniform(-.07,.07)); ang=an if s>0 else math.pi-an; b=(86,132,46) if r.random()>.08 else (142,140,62); folha(d,(256*S+s*4,y),ang,L*r.uniform(.9,1.05),r.uniform(9.5,13.5)*S,tom(r,b,.20),curva=s*r.uniform(.55,.95),ponta=1.7,largo=.30,nerv=1.22)
    d.polygon([(249*S,1024*S),(263*S,1024*S),(258*S,60*S),(254*S,60*S)],fill=(158,160,84,255)); grava(im,f,(512,1024),(70,108,40))
def ramo(f,tipo,semente):
    """ramos que saem do meio para fora, cada um com folhas ao longo e um buquê na ponta"""
    S=2; W=1024; im=Image.new('RGBA',(W*S,W*S),(0,0,0,0)); d=ImageDraw.Draw(im); r=np.random.default_rng(semente); c0=W*S/2; Q=[]
    nr=dict(tufo=17,larga=13,miuda=22,flor=17)[tipo]
    for i in range(nr*2):
        a=i*2.39996+r.uniform(-.25,.25); R=(r.uniform(.24,.375) if i<nr else r.uniform(.07,.22))*W*S; cur=r.uniform(-.5,.5); T=np.linspace(0,1,9); p=np.array([[c0+math.cos(a+cur*t)*R*t,c0+math.sin(a+cur*t)*R*t] for t in T]); Q.append((R,a+cur,p))
    Q.sort(key=lambda q:-q[0])
    for j,(R,a,p) in enumerate(Q):
        fr=.60+.55*(j/len(Q)); d.line([tuple(v) for v in p],fill=(int(92*fr),int(82*fr),int(52*fr),255),width=5*S,joint='curve'); pt=p[-1]
        if tipo in('tufo','flor'):
            for k in range(3,8):
                for s in(-1,1): folha(d,p[k],a+s*r.uniform(.7,1.15),r.uniform(62,92)*S,r.uniform(18,25)*S,tom(r,(70*fr,112*fr,44*fr)),curva=s*.35,largo=.45)
            novo=tipo=='tufo' and r.random()<.16
            for k in range(8): folha(d,pt,a+(k-3.5)*.46+r.uniform(-.12,.12),r.uniform(80,118)*S,r.uniform(21,28)*S,tom(r,(150*fr,104*fr,52*fr) if novo else (82*fr,130*fr,48*fr)),curva=(k-3.5)*.10,largo=.48)
            if tipo=='flor' and j>len(Q)*.35:
                for k in range(26): z=pt+r.normal(size=2)*26*S; h=r.uniform(11,18)*S; cf=tom(r,(238,238,238),.07); [d.ellipse([z[0]+math.cos(b)*h*.6-h*.5,z[1]+math.sin(b)*h*.6-h*.5,z[0]+math.cos(b)*h*.6+h*.5,z[1]+math.sin(b)*h*.6+h*.5],fill=tuple(int(min(255,v*r.uniform(.86,1.04))) for v in cf)+(254,)) for b in np.arange(0,6.28,1.257)]
        elif tipo=='larga':
            for k in range(9): v=r.random(); b=(172,66,34) if v<.025 else (150,136,44) if v<.07 else (74,122,46); folha(d,pt,a+(k-4)*.68+r.uniform(-.14,.14),r.uniform(112,158)*S,r.uniform(58,76)*S,tom(r,tuple(x*fr for x in b),.14),curva=r.uniform(-.2,.2),ponta=1.0,largo=.62,nerv=1.45)
        else:
            for k in range(2,9):
                for s in(-1,1):
                    b=a+s*r.uniform(.8,1.1); L=r.uniform(66,104)*S; q0=p[k]; u=np.array([math.cos(b),math.sin(b)])
                    for z in range(9):
                        for s2 in(-1,1): folha(d,q0+u*L*(z+.6)/9,b+s2*1.15,r.uniform(20,27)*S,8*S,tom(r,(86*fr,136*fr,52*fr)),largo=.5)
    grava(im,f,(W,W),dict(tufo=(56,88,36),larga=(60,94,38),miuda=(66,102,42),flor=(70,104,44))[tipo])
def tudo(D):
    palma(f'{D}/folha_palma.png')
    for q,(n,s) in dict(tufo=('folha_tufo',7),larga=('folha_larga',8),miuda=('folha_miuda',9),flor=('folha_flor',10)).items(): ramo(f'{D}/{n}.png',q,s)
