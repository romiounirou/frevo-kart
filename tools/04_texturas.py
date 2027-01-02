"""Texturas procedurais repetíveis (cor, normal+rugosidade) feitas com numpy."""
import numpy as np, os, sys
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
from concurrent.futures import ProcessPoolExecutor
BASE=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'texturas')
# uso: 04_texturas.py            -> conjunto padrão 1024
#      04_texturas.py hd [pasta] -> conjunto em alta definição (asfalto 4096, demais 2048)
HD=len(sys.argv)>1 and sys.argv[1]=='hd'; PASTA=[a for a in sys.argv[2:] if not a.startswith('so=')]; D=(PASTA[0] if PASTA else BASE+'/hd') if HD else BASE
SO=[a[3:] for a in sys.argv if a.startswith('so=')]      # so=asfalto so=micro_pele ... gera só essas
N=2048 if HD else 1024; K=N/1024
def ruido(sem,b=2.0,n=None):
    n=n or N
    r=np.random.default_rng(sem); f=np.hypot(np.fft.fftfreq(n)[:,None],np.fft.fftfreq(n)[None])*n; f[0,0]=1; g=np.fft.fft2(r.normal(size=(n,n)))/f**(b/2+.0); g[0,0]=0; q=np.real(np.fft.ifft2(g)); return (q-q.min())/(q.max()-q.min())
def grv(nm,a,q):
    im=Image.fromarray(a.astype('u1')); im.save(f'{D}/{nm}.webp',quality=q,method=2) if HD else im.save(f'{D}/{nm}.png')
def salva(nm,c,h,r,forca=4.0,oc=1.0):
    c=np.clip(c,0,1); grv(nm+'_cor',c*255,88)
    forca=forca*K; gx=(np.roll(h,-1,1)-np.roll(h,1,1))*forca; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*forca; l=np.sqrt(gx*gx+gy*gy+1); n=np.stack([-gx/l*.5+.5,gy/l*.5+.5,1/l*.5+.5],-1)
    grv(nm+'_nor',n*255,92); 
    # mapa de rugosidade no canal R e oclusão de ambiente (cavidades em três escalas) no canal G
    H=(h-h.mean())/(h.std()+1e-6); ao=np.zeros_like(H)
    for e,p in((2.5*K,.10),(7*K,.10),(18*K,.07)): ao+=np.clip(gaussian_filter(H,e,mode='wrap')-H,0,3)*p*min(1.6,.6+forca/K/6)
    R=np.clip(r,0,1); G=np.clip(1-ao*oc,.15,1); grv(nm+'_rug',np.stack([R,G,(h-h.min())/(h.max()-h.min()+1e-9)],-1)*255,85)      # B: altura, para a paralaxe
mix=lambda a,b,t:np.asarray(a)*(1-t[...,None])+np.asarray(b)*t[...,None]
hexa=lambda h:np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
def voronoi(pts,n=None):
    n=n or N
    from scipy.spatial import cKDTree
    P=np.concatenate([pts+[i*n,j*n] for i in(-1,0,1) for j in(-1,0,1)]); ids=np.tile(np.arange(len(pts)),9); y,x=np.mgrid[:n,:n]; d,i=cKDTree(P).query(np.c_[x.ravel(),y.ravel()],k=2,workers=1); return d[:,0].reshape(n,n),d[:,1].reshape(n,n),ids[i[:,0]].reshape(n,n)
# ---- apoio dos materiais de rua: grão mineral, trincas, lascas e deformação do desenho ----
def passo(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def fino(sem,e): g=gaussian_filter(np.random.default_rng(sem).random((N,N)),e*K,mode='wrap'); return (g-g.mean())/(g.std()+1e-9)
def torce(sem,px,b=2.6): a,c=ruido(sem,b)-.5,ruido(sem+1,b)-.5; return a*px*K,c*px*K
def espalha(sem,b,largo): h=ruido(sem,b); h=h-gaussian_filter(h,largo*K,mode='wrap'); return (h-h.mean())/h.std()      # ruído sem as ondas compridas: as manchas ficam por igual, e num campo grande o ladrilho não se repete à vista
def trincas(sem,larg,corte=.55): q=np.abs(gaussian_filter(ruido(sem,2.9)+.006*fino(sem+50,5),1.2*K,mode='wrap')-.5); gy,gx=np.gradient(q); d=q/(np.hypot(gx,gy)+2e-4/K); return np.clip(1-d/(larg*K),0,1)*passo(corte,corte+.10,ruido(sem+1,2.8))      # d: distância em pixels até a linha
def mineral(sem,tons,pesos,e=1.15):      # granito: cristais de feldspato, quartzo e mica
    r=np.random.default_rng(sem); q=int(26000); d0,d1,i=voronoi(r.uniform(0,N,(q,2))); c=np.array([hexa(t) for t in tons])[r.choice(len(tons),q,p=pesos)]*r.uniform(.86,1.12,(q,1)); m=c[i]; return np.stack([gaussian_filter(m[...,k],.45*K*e,mode='wrap') for k in range(3)],-1)
def asfalto():      # brita aparente presa no betume, polida pelo pneu
    global N,K
    if HD: N,K=4096,4
    r=np.random.default_rng(4); q=15000; d0,d1,i=voronoi(r.uniform(0,N,(q,2))); beira=(d1-d0)/K; tam=r.uniform(.35,1.0,q)[i]; pedra_=passo(.5,3.4,beira*tam); fora=(r.random(q)<.56)[i]*pedra_
    b=ruido(2,2.4); c=ruido(3,3); g=fino(5,.55); tom=r.normal(.0,.040,q)[i]+(r.random(q)<.06)[i]*.10; quente=r.normal(0,.010,q)[i]; tr=trincas(6,1.1,.60)
    v=.125+.018*g+.05*(b-.5)+.045*(c-.5)+fora*(.085+tom); col=np.stack([v*1.03+quente*fora,v*1.0,v*.965-quente*fora],-1); po=passo(.45,.75,ruido(70,2.2))*(1-pedra_)*.35; col=mix(col,hexa('#6b6152'),po*.55); col*=(1-.70*tr)[...,None]
    h=fora*(.55+.45*tam)+.10*g+.5*b-1.1*tr; salva('asfalto',col,gaussian_filter(h,.5*K,mode='wrap'),.90-.20*fora+.05*b+.03*g,2.3)
def paralelo():   # granito cortado à mão: pedras de larguras diferentes, topo gasto, quinas lascadas e terra nas juntas
    r=np.random.default_rng(7); lin=14; y,x=np.mgrid[:N,:N].astype(float); a1,a2=torce(93,30); m1,m2=torce(97,7,1.9); yy=((y+a1+m1)/N*lin); li=np.floor(yy).astype(int); fy=yy-li; li%=lin; X=((x+a2+m2)/N)%1
    W=[]; ini=[]
    for q in range(lin):
        n=int(r.integers(8,11)); w=r.uniform(.72,1.35,n); w/=w.sum(); W.append(np.r_[0,np.cumsum(w)]); ini.append(r.random())
    cid=np.zeros((N,N),int); e=np.zeros((N,N)); base_id=0
    for q in range(lin):
        m=li==q; xx=(X[m]+ini[q])%1; k=np.clip(np.searchsorted(W[q],xx,side='right')-1,0,len(W[q])-2); e[m]=np.minimum(xx-W[q][k],W[q][k+1]-xx)*N; cid[m]=base_id+k; base_id+=len(W[q])-1
    enc=r.uniform(.0,3.2,base_id)[cid]*K; dx=e-enc*.6; dy=np.minimum(fy,1-fy)*N/lin-enc*.5; R=r.uniform(7,15,base_id)[cid]*K; qx=np.maximum(R-dx,0); qy=np.maximum(R-dy,0); d=np.where((dx<R)&(dy<R),R-np.hypot(qx,qy),np.minimum(dx,dy))
    lasca=passo(.50,.80,ruido(98,1.5))*6*K; d=d-1.6*K-lasca*np.exp(-np.clip(d,0,None)/(5*K)); t=passo(0,2.4*K,d); topo=1-np.exp(-np.clip(d,0,None)/(8.5*K))
    g=fino(99,.7); f=ruido(8,1.5); furo=passo(1.7,2.5,-fino(100,1.3)); tr=trincas(101,.8,.62); inc=(r.normal(0,1,base_id)[cid]*(fy-.5)+r.normal(0,1,base_id)[cid]*.25)*.16
    gra=mineral(102,['#8d8983','#b0aaa0','#6d6a66','#3b3937','#a08a78'],[.36,.24,.20,.12,.08]); tom=r.normal(1,.115,base_id)[cid]; tinta=np.array([hexa(q) for q in('#8f8b86','#9a8f80','#7b7d80','#a39482')])[r.choice(4,base_id,p=[.42,.24,.22,.12])][cid]
    col=(gra*.62+tinta*.38)*(tom*(.74+.42*f))[...,None]; gasto=passo(.55,1.,topo); col*=(.80+.24*gasto)[...,None]; col*=(1-.42*furo-.5*tr)[...,None]
    terra=mix(hexa('#4b4032'),hexa('#6f6250'),np.clip(f+.18*g,0,1))*(.82+.16*np.clip(g,-1.5,1.5))[...,None]; musgo=passo(.60,.74,ruido(103,2.1)); terra=mix(terra,hexa('#4a5226'),musgo*.6); suja=passo(.30,.0,topo)*.55*(.4+.8*f); col=mix(col,hexa('#5b5040'),np.clip(suja,0,.7)); col=terra*(1-t[...,None])+col*t[...,None]
    h=t*(.45+.85*topo+inc+r.uniform(-.10,.12,base_id)[cid])+.045*g-.10*furo*t-.12*tr*t+.16*f; salva('paralelo',col,h,.93-.24*gasto*t+.05*furo-.10*f*t,7.5)
def calcada():   # pedra portuguesa: calcário partido no martelo, juntas de areia, desgaste e sujeira
    r=np.random.default_rng(10); k=44; g=(np.stack(np.meshgrid(np.arange(k),np.arange(k)),-1).reshape(-1,2)+.5+r.uniform(-.30,.30,(k*k,2)))*N/k; d0,d1,i=voronoi(g); d=(d1-d0)/K+.8*fino(111,1.6); t=passo(1.2,3.6,d); topo=1-np.exp(-np.clip(d-1,0,None)/6)
    on=(r.random(len(g))<.07); tom=r.normal(1,.075,len(g)); cc=np.where(on[:,None],hexa('#47474a'),np.array([hexa(q) for q in('#d3ccbc','#c7bda9','#dad6cb','#bdb4a4')])[r.choice(4,len(g),p=[.4,.25,.2,.15])])*tom[:,None]; f=.5+.13*espalha(11,1.7,90); q=fino(112,.8); suj=passo(.9,2.9,espalha(113,2.3,55)); tr=trincas(114,.7,.6)
    col=cc[i]*(.84+.20*f+.035*q)[...,None]*(1-.35*tr)[...,None]; col=mix(col,hexa('#8a7f6e'),(1-topo)*.45); col=mix(col,col*hexa('#8f8472'),suj*.65); j=mix(hexa('#8b7f6b'),hexa('#5f574a'),f)*(.9+.10*np.clip(q,-1.5,1.5))[...,None]; col=j*(1-t[...,None])+col*t[...,None]
    inc=r.uniform(-.13,.13,len(g))[i]; salva('calcada',col,t*(.55+.45*topo+inc)+.05*q+.2*f,.90-.26*topo*t+.05*f,4.6)
def telha():   # telha canal de barro: capa e canal alternados, desalinhadas, com fuligem, limo e lascas
    y,x=np.mgrid[:N,:N]/N; r=np.random.default_rng(12); col_=np.floor(x*16).astype(int)%16; capa=(col_%2)==0; lin=6; des=np.where(capa,0,.5)+r.uniform(-.07,.07,16)[col_]; vy=y*lin+des+.10*(ruido(15,2.6)-.5); li=np.floor(vy).astype(int)%lin; v=vy-np.floor(vy); a1,_=torce(120,5); u=((x*N+a1)/N*16)%1
    arco=np.sqrt(np.clip(1-(2*u-1)**2,0,1)); hh=np.where(capa,.42+.58*arco,.40*(1-arco)); ident=li*16+col_; nT=lin*16; tom=r.normal(1,.13,nT)[ident]; tq=r.random(nT)[ident]; f=ruido(13,1.8); g=fino(14,.8); po=passo(1.6,2.6,-fino(121,1.4))
    base=np.where((tq<.62)[...,None],hexa('#b05f3f'),np.where((tq<.86)[...,None],hexa('#c4815c'),hexa('#8c4733'))); col=base*(tom*(.76+.42*f+.035*g))[...,None]; ponta=passo(.10,.0,v); sob=np.where(capa,passo(.06,.0,v)*.6,0); som=np.where(capa,.62+.38*arco**.6,.56+.30*(1-arco)); col*=(som*(1-.42*ponta))[...,None]
    fu=passo(.45,.78,ruido(122,2.2)+.18*np.where(capa,0,1)); col=mix(col,hexa('#3a342d'),fu*.55); lim=passo(.60,.72,ruido(123,1.7))*passo(.3,.9,fino(124,1.2)+.8); col=mix(col,hexa('#8f8f74'),lim*.42); col*=(1-.4*po)[...,None]
    salva('telha',col,hh*2.6+np.where(capa,.42,.2)*(1-v)*1.4-ponta*.25+.035*g-.08*po,.84+.05*g*.5+.06*fu,8)
def reboco():      # cal desempenada à mão, várias demãos: marcas da desempenadeira, fissuras e remendos
    f=ruido(16,2.2); g=fino(17,.7); y,x=np.mgrid[:N,:N]/N; a1,a2=torce(130,60); w=ruido(131,2.0); ar=np.sin(2*np.pi*(np.round(9)*x+np.round(5)*y)+16*(ruido(132,2.8)-.5))*passo(.35,.7,w); tr=trincas(133,.75,.52); m=passo(.58,.80,ruido(19,2.3)); re=passo(.655,.67,ruido(134,2.9)); po=passo(2.0,2.8,-fino(135,1.5))
    v=.90+.12*(f-.5)+.012*g+.012*ar-.10*m-.05*re-.30*tr-.16*po; c=np.stack([v,v*(.994-.012*m),v*(.978-.03*m)],-1); salva('reboco',c,.016*g+.10*ar+gaussian_filter(f,2.2*K,mode='wrap')*1.3+.22*re-.40*tr-.16*po,.90+.02*g-.06*m,2.5)
def azulejo():      # azulejo de fachada dos sobrados: 8x8 peças de 14 cm, desenho azul em quatro cantos, vidrado e rejunte
    r=np.random.default_rng(301); k=8; y,x=np.mgrid[:N,:N]/N*k; ix,iy=np.floor(x).astype(int),np.floor(y).astype(int); u,v=x-ix,y-iy; a,b=np.minimum(u,1-u),np.minimum(v,1-v); s=np.where((ix+iy)%2==0,1,0); cx,cy=u-.5,v-.5; R=np.hypot(cx,cy); A=np.arctan2(cy,cx)
    flor=passo(.03,-.01,R-(.17+.085*np.cos(4*A))); miolo=passo(.012,-.012,R-.055); q=np.hypot(a,b); canto=passo(.02,-.0,np.abs(q-.27)-.035)+passo(.015,-.005,q-.13); los=passo(.018,0,np.abs(np.abs(cx)+np.abs(cy)-.43)-.012); d=np.clip(flor*(1-miolo)+canto+los,0,1)
    tom=r.normal(1,.045,(k,k))[iy,ix]; borr=.82+.30*ruido(302,1.6); g=fino(303,.8); c=mix(hexa('#f0eee4'),hexa('#2f5fa6'),d*np.clip(borr,0,1)); c=c*(tom*(.97+.012*g))[...,None]; j=passo(.030,.014,np.minimum(a,b)); c=mix(c,hexa('#a59c8a'),j*.85); que=(r.random((k,k))<.05)[iy,ix]*passo(.60,.66,ruido(304,2.0)); c=mix(c,hexa('#b9a88e'),que)
    salva('azulejo',c,(1-j)*.5+.004*g+.05*d-.3*que+(r.normal(0,1,(k,k))[iy,ix]*cx+r.normal(0,1,(k,k))[iy,ix]*cy)*.05,.24+.55*j+.5*que+.05*ruido(305,2.0),3.)
def pedra():      # lioz e arenito dos portais: picotado do cinzel e poros
    f=ruido(20,1.8); g=fino(21,.8); pic=fino(136,2.3); por=passo(1.7,2.6,-fino(22,1.7)); vei=trincas(137,2.2,.5); m=passo(.55,.8,ruido(138,2.4)); v=.83+.22*(f-.5)+.022*g+.03*pic; c=np.stack([v,v*.975,v*.925],-1)*(1-.32*por-.10*vei)[...,None]; c=mix(c,c*hexa('#a39b8c'),m*.6); salva('pedra',c,f*1.2+.03*g+.10*pic-.4*por,.86+.03*g-.05*m,2.8)
def concreto():      # placas moldadas: junta, veio da forma, bolhas, escorrido e fissuras
    f=ruido(23,2.4); g=fino(24,.7); y,x=np.mgrid[:N,:N]/N; q=np.minimum(np.minimum((x*2)%1,1-(x*2)%1),np.minimum((y*2)%1,1-(y*2)%1)); j=passo(.008,.003,q); placa=np.random.default_rng(139).uniform(.93,1.05,(2,2))[(y*2).astype(int)%2,(x*2).astype(int)%2]
    vei=gaussian_filter(np.random.default_rng(140).random((N,N)),(1.2*K,60*K),mode='wrap'); vei=(vei-vei.mean())/vei.std(); esc=gaussian_filter(np.random.default_rng(141).random((N,N)),(90*K,3*K),mode='wrap'); esc=passo(.6,2.2,(esc-esc.mean())/esc.std()); bo=passo(2.3,2.9,-fino(142,1.9)); tr=trincas(143,.7,.6)
    v=(.76+.22*(f-.5)+.018*g+.012*vei-.10*esc)*placa*(1-.45*j)*(1-.45*bo)*(1-.40*tr); salva('concreto',np.stack([v,v*.985,v*.95],-1),f*.7+.05*g+.05*vei-1.2*j-.5*bo-.4*tr,.86+.03*g-.04*esc,3)
def areia():
    f=ruido(25,2.2);g=np.random.default_rng(26).random((N,N)); y,x=np.mgrid[:N,:N]/N; o=np.sin(2*np.pi*(y*14+1.2*ruido(27,2.8)*3)); col=mix(hexa('#e3cd9f'),hexa('#f3e6c4'),np.clip(f+.12*o+.12*(g-.5),0,1)); salva('areia',col,o*.35+f*2+.12*g,.93+0*g,3)
def grama():      # tufos secos pequenos e, no meio dos maiores, a terra
    f=espalha(28,1.9,90)*.10+.5;g=ruido(29,.35);s=espalha(131,2.1,60); col=mix(hexa('#33501f'),hexa('#7c9440'),np.clip(f*.7+g*.8-.3,0,1)); col=mix(col,hexa('#9a9148')*(.8+.4*g[...,None]),np.clip((s-.8)*1.3,0,1)*.42); col=mix(col,hexa('#8d6d45')*(.8+.4*g[...,None]),np.clip((s-1.9)*2.2,0,1)*.5); salva('grama',col,g*2+f,.92+0*g,4)
def lama():      # lama escura do mangue, com poças e raízes finas (pneumatóforos)
    f=.5+.14*espalha(40,2.0,90);g=ruido(41,.7);h=espalha(42,2.6,75); pc=np.clip((h-1.05)*3.2,0,1); col=mix(hexa('#3a3026'),hexa('#6b5a44'),np.clip(f*.9+.25*(g-.5),0,1)); fo=np.clip((ruido(43,1.0)-.63)*9,0,1); col=mix(col,hexa('#6f6a2c'),fo*.45); col=mix(col,hexa('#241f19'),pc*.7); salva('lama',col,f*2.2+g*.5-pc*.9,.82-.62*pc+.06*g,5)
def mata():      # copa do mangue vista de longe: tufos de folhas
    r=np.random.default_rng(44); d0,d1,i=voronoi((np.stack(np.meshgrid(np.arange(12),np.arange(12)),-1).reshape(-1,2)+.5+r.uniform(-.40,.40,(144,2)))*N/12); e0,e1,j=voronoi(r.uniform(0,N,(5200,2))); R0=N/12.2; t=np.clip(1-d0/R0*.95,0,1); fl=np.clip(1-e0/(N/72)*.8,0,1); tom=r.uniform(.84,1.10,144)[i]*r.uniform(.72,1.25,5200)[j]; col=mix(hexa('#1c3214'),hexa('#6d9138'),np.clip(t*.75+fl*.35-.1,0,1))*tom[...,None]; salva('mata',col,t*5+fl*1.6,.86-.12*fl,5)
def cimento():      # piso cimentado: manchas de água, limo, areia aparente e fissuras
    f=.5+.14*espalha(31,2.1,110); g=fino(32,.7); m=passo(1.0,2.8,espalha(33,2.4,80)); ag=np.random.default_rng(144).random((N,N)); ag=passo(1.6,2.4,(lambda q:(q-q.mean())/q.std())(gaussian_filter(ag,1.3*K,mode='wrap'))); tr=trincas(145,1.0,.55); mol=passo(.55,.95,espalha(146,2.6,110)); v=(.54+.20*(f-.5)+.022*g+.06*ag-.06*mol)*(1-.5*tr); c=np.stack([v,v*.965,v*.89],-1); c=mix(c,hexa('#5c5d3c')*(1+.05*g[...,None]),m*.42); salva('cimento',c,f+.035*g+.12*ag-.5*tr,.90-.05*mol,3)
def rocha():
    f=ruido(34,1.7);d0,d1,i=voronoi(np.random.default_rng(35).uniform(0,N,(60,2))); e=np.clip((d1-d0)/26/K,0,1); v=.42+.4*(f-.5); salva('rocha',np.stack([v*1.05,v*.93,v*.78],-1)*(.6+.4*e[...,None]),f*4+e*2,.55+.35*f,5)
def cais():
    y,x=np.mgrid[:N,:N]/N; l=np.floor(y*6); xx=x*3+.5*(l%2); u=np.minimum(xx%1,1-xx%1)/3; v=np.minimum((y*6)%1,1-(y*6)%1)/6; e=np.clip(np.minimum(u,v)/.008,0,1); r=np.random.default_rng(36).uniform(.75,1.08,(6,4))[l.astype(int),np.floor(xx).astype(int)%3]; f=ruido(37,1.7); c=hexa('#a39678')*(r*(.72+.5*f))[...,None]*(.45+.55*e[...,None]); salva('cais',c,e*2+f*2,.85-.1*f,4)
def madeira():
    y,x=np.mgrid[:N,:N]/N; f=ruido(38,1.6); r=np.sin(2*np.pi*(x*10+f*2.2)); v=.86+.09*r+.12*(f-.5); j=np.minimum((x*5)%1,1-(x*5)%1)<.02; salva('madeira',np.stack([v,v*.98,v*.95],-1)*(1-.5*j[...,None]),r*.3-j*2+f,.6+.15*f,3)
# ---- micro-relevos: materiais lisos dos karts, pilotos e mobiliário ----
def micro_couro():
    d0,d1,i=voronoi(np.random.default_rng(101).uniform(0,N,(2600,2))); e=np.clip((d1-d0)/(9*K),0,1); f=ruido(102,.8); v=.93+.07*e; salva('micro_couro',np.stack([v]*3,-1),e**.6*1.3+f*.5,.60-.16*e+.12*f,3)
def micro_tecido():
    y,x=np.mgrid[:N,:N]/N; u=np.sin(2*np.pi*x*64); w=np.sin(2*np.pi*y*64); t=np.where(((np.floor(x*64)+np.floor(y*64))%2)>0,np.abs(u),np.abs(w)); g=ruido(103,.5); v=.90+.10*t; salva('micro_tecido',np.stack([v]*3,-1),t*.9+g*.5,.80+.14*(1-t),3)
def micro_borracha():
    f=ruido(104,1.1); g=ruido(105,.3); p=np.clip((ruido(106,2.2)-.55)*4,0,1); v=.90+.10*f; c=mix(np.stack([v]*3,-1),hexa('#b8a88c'),p*.45); salva('micro_borracha',c,f*.7+g*.8,.74+.2*f+.1*p,2.5)
def micro_metal():
    r=np.random.default_rng(107); l=gaussian_filter(r.normal(size=(N,N)),(0.0,60*K),mode='wrap'); l=(l-l.min())/(l.max()-l.min()); risc=np.clip(1-np.abs(ruido(108,2.0)-.5)/.0025,0,1)*(ruido(109,2.6)>.58); m=ruido(110,2.4); v=.92+.08*l-.10*risc; salva('micro_metal',np.stack([v]*3,-1),l*.8-risc*.6,.22+.26*l+.22*np.clip(m-.45,0,1)*2+.25*risc,1.6)
def micro_pele():      # macia, de boneco: ondulação fina, poros rasos e um rosado que varia devagar. Células marcadas pareciam couro rachado no rosto de perto.
    r=np.random.default_rng(111); q=np.zeros((N,N)); p=r.integers(0,N,(3600,2)); np.add.at(q,(p[:,0],p[:,1]),r.uniform(.3,1.,3600)); e=1.8*K; poro=np.clip(gaussian_filter(q,e,mode='wrap')*2*np.pi*e*e,0,1.1); m=ruido(112,2.2); m-=m.mean(); f=.30*fino(113,3.4)+.08*fino(114,1.3)
    v=.967+.045*m-.016*poro; salva('micro_pele',np.stack([v,v*(.985-.02*m),v*(.975-.02*m)],-1),f-.34*poro,.572+.10*m+.06*poro,.50,.30)
def micro_fibra():      # madeira torneada: fibras de cima a baixo, com ondulação leve e poros compridos (o Tung usava a textura de couro)
    r=np.random.default_rng(119); g=lambda a,b:(lambda q:(q-q.mean())/q.std())(gaussian_filter(r.normal(size=(N,N)),(a*K,b*K),mode='wrap')); l=.50*g(80,1.8)+.80*g(150,7.)+.12*g(7,1.4)
    q=np.zeros((N,N)); p=r.integers(0,N,(2400,2)); np.add.at(q,(p[:,0],p[:,1]),r.uniform(.4,1,2400)); q=gaussian_filter(q,(15*K,1.1*K),mode='wrap'); poro=np.clip(q/np.percentile(q,99),0,1); y,x=np.mgrid[:N,:N]; c=[y,x+gaussian_filter(torce(120,52,2.9)[0],9*K,mode='wrap')]; l,poro=(map_coordinates(i,c,order=1,mode='grid-wrap') for i in(l,poro))
    v=.968+.020*l-.07*poro; salva('micro_fibra',np.stack([v,v*(.992+.006*l),v*(.980+.012*l)],-1),.30*l-.55*poro,.575+.045*l+.12*poro,1.1)
def micro_pintura():      # casca de laranja, poeira e riscos finos na lataria
    f=ruido(114,1.5); g=gaussian_filter(np.random.default_rng(115).normal(size=(N,N)),5*K,mode='wrap'); g=(g-g.min())/(g.max()-g.min()); m=ruido(116,2.5); p=np.clip((m-.52)*4,0,1); risc=np.clip(1-np.abs(ruido(117,1.9)-.5)/.0016,0,1)*(ruido(118,2.6)>.60); v=1-.05*p-.06*risc; salva('micro_pintura',np.stack([v,v*.995,v*.98],-1),g*1.1+f*.1-risc*.4,.16+.22*p+.07*f+.3*risc,1.1)
def micro_plastico():
    g=gaussian_filter(np.random.default_rng(119).normal(size=(N,N)),1.6*K,mode='wrap'); g=(g-g.min())/(g.max()-g.min()); m=ruido(120,2.4); v=.96+.04*m; salva('micro_plastico',np.stack([v]*3,-1),g*1.4,.30+.16*g+.18*np.clip(m-.4,0,1),1.6)
def fonte(t):
    for q in('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',):
        if os.path.exists(q): return ImageFont.truetype(q,t)
    import matplotlib; return ImageFont.truetype(os.path.join(matplotlib.get_data_path(),'fonts/ttf/DejaVuSans-Bold.ttf'),t)
def faixa():
    W,Hh=3072,256; im=Image.new('RGB',(W,Hh)); d=ImageDraw.Draw(im); q=[('RECIFE','#1d4fb8','#ffffff'),('FREVO KART','#ffcf1a','#1a2a6c'),('OLINDA','#d4212b','#ffffff'),('PERNAMBUCO','#168f45','#ffffff')]; w=W//4; ft=fonte(120)
    for i,(t,b,c) in enumerate(q):
        d.rectangle([i*w,0,i*w+w,Hh],fill=b)
        for k in range(0,w,64): d.polygon([(i*w+k,0),(i*w+k+64,0),(i*w+k+32,34)],fill=c); d.polygon([(i*w+k,Hh),(i*w+k+64,Hh),(i*w+k+32,Hh-34)],fill=c)
        f=ft
        while d.textlength(t,font=f)>w-50: f=fonte(f.size-6)
        d.text((i*w+w/2,Hh/2),t,font=f,fill=c,anchor='mm')
    im.save(f'{D}/faixa.png')
def folhas():
    """folhagem inteira em folhas.py"""
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import folhas as F; F.tudo(D)
from math import sin as math_sin
def gradil():
    im=Image.new('RGBA',(256,256),(20,24,28,0)); d=ImageDraw.Draw(im); c=(30,34,40,255)
    for x in range(16,256,32): d.rectangle([x-3,0,x+3,255],fill=c)
    for y in(40,128,216): d.rectangle([0,y-3,255,y+3],fill=c)
    for x in range(32,256,64):
        d.ellipse([x-24,60,x+24,108],outline=c,width=6); d.ellipse([x-24,148,x+24,196],outline=c,width=6)
    im.save(f'{D}/gradil.png')
def agua():
    h=ruido(41,2.4)*1.0+ruido(42,1.4)*.35; gx=(np.roll(h,-1,1)-np.roll(h,1,1))*26; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*26; l=np.sqrt(gx*gx+gy*gy+1); Image.fromarray((np.stack([-gx/l*.5+.5,gy/l*.5+.5,1/l*.5+.5],-1)*255).astype('u1')).save(f'{D}/agua_nor.png')
    a=ruido(43,1.5); b=ruido(44,2.2); c=ruido(45,.8); Image.fromarray((np.stack([a,b,c],-1)*255).astype('u1')).save(f'{D}/ruido.png')
def ruido_sh():      # ruído dos shaders já calculado: R = fbm de 5 oitavas, G = uma oitava, B = outra; 64 células por lado, repetível
    n=1024; y,x=np.mgrid[:n,:n]/n*64
    def oit(sem,f):
        q=np.random.default_rng(sem).random((64*f,64*f)); X,Y=x*f,y*f; i,j=np.floor(X).astype(int),np.floor(Y).astype(int); u,v=X-i,Y-j; u,v=(t**3*(t*(t*6-15)+10) for t in(u,v)); m=64*f; return (q[j%m,i%m]*(1-u)+q[j%m,(i+1)%m]*u)*(1-v)+(q[(j+1)%m,i%m]*(1-u)+q[(j+1)%m,(i+1)%m]*u)*v
    f=sum(.5**(k+1)*oit(300+k,2**k) for k in range(5)); Image.fromarray((np.stack([f,oit(310,1),oit(311,1)],-1)*255).clip(0,255).astype('u1')).save(f'{D}/ruido_sh.png')
def particulas():      # folha 4x1 de fumaça, gota, estrela, folha e respingo de farinha
    R=np.random.default_rng(200); n=256; y,x=np.mgrid[:n,:n]/n*2-1; r=np.hypot(x,y); Q=[]
    for k in range(4):
        f=ruido(201+k,2.3,n); g=ruido(211+k,1.4,n); a=np.clip(1.25-r*1.35-(f-.5)*1.5,0,1)**1.4*(.62+.55*g); a*=np.clip((1-r)*5,0,1); luz=np.clip(.78+.22*(-y*.8+x*.3)+(g-.5)*.35,0,1); Q.append(np.stack([luz]*3+[np.clip(a,0,1)],-1))
    Image.fromarray((np.concatenate(Q,1)*255).astype('u1')).save(f'{D}/part_fumaca.png')
    im=Image.new('RGBA',(1024,256),(255,255,255,0)); d=ImageDraw.Draw(im); import math
    p=[(128+math.sin(i*math.pi/5)*(112 if i%2==0 else 48),128-math.cos(i*math.pi/5)*(112 if i%2==0 else 48)) for i in range(10)]; d.polygon(p,fill=(255,255,255,255))
    d.rounded_rectangle((256+88,40,256+168,216),10,fill=(255,255,255,255)); d.polygon([(640,16),(700,128),(640,240),(580,128)],fill=(255,255,255,255)); d.line([(640,30),(640,226)],fill=(200,200,200,255),width=8)
    d.ellipse((768+96,60,768+160,196),fill=(255,255,255,255)); im.save(f'{D}/part_formas.png')
    f=ruido(230,2.0,512); Y,X=np.mgrid[:512,:512]/512*2-1; ang=np.arctan2(Y,X); rr=np.hypot(X,Y); bo=.46+.16*np.sin(ang*7+1)+.10*np.sin(ang*13+2)+.22*(f-.5)*2; a=np.clip((bo-rr)*9,0,1); 
    for _ in range(46): q=R.uniform(0,6.28); s=R.uniform(.55,.95); t=R.uniform(.015,.05); a=np.maximum(a,np.clip((t-np.hypot(X-np.cos(q)*s,Y-np.sin(q)*s))*60,0,1))
    Image.fromarray((np.stack([.93+.07*f,.92+.07*f,.88+.08*f,a],-1)*255).clip(0,255).astype('u1')).save(f'{D}/part_farinha.png')
if __name__=='__main__':
    os.makedirs(D,exist_ok=True); F=[f for f in [asfalto,paralelo,calcada,telha,reboco,azulejo,pedra,concreto,areia,grama,cimento,rocha,cais,madeira,lama,mata,micro_couro,micro_tecido,micro_borracha,micro_metal,micro_pele,micro_fibra,micro_pintura,micro_plastico]+([] if HD else [ruido_sh,faixa,folhas,gradil,agua,particulas]) if not SO or f.__name__ in SO]
    with ProcessPoolExecutor(3 if HD else 4) as e: [q.result() for q in [e.submit(f) for f in F]]
