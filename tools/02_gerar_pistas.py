"""Gera modelos/pista_*.glb e dados/pista_*.json a partir do mapa real. Uso: RAW=... python3 02_gerar_pistas.py <pista>"""
import sys, os, json, math, itertools, random, time, copy
import numpy as np, shapely, shapely.ops, shapely.affinity
from shapely.geometry import Polygon, box, Point, LineString
from shapely import STRtree
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d, gaussian_filter, map_coordinates
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from malha import *; from marcos import *; from torre import torre_cristal, molhe, escultura; from teatro import teatro; from acentos import acentua; import rotas, marcos as MARCOS, bairros as BA, ruas_vivas, retornos, novas14, ladeira_se as LSE, livre as MUNDO
k=sys.argv[1]; DEST=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T0=time.time()
P=rotas.PISTAS[k]; R=rotas.rota(k); f=R['f']; C=R['C']; n=len(C); hw=R['w']/2; fechado=P['fechado']; L=R['L']; nomes=R['nome']; ponte=R['ponte']
NB=k in BA.NOVAS; LS=k==LSE.K; OL=k=='olinda' or LS; BV=k in('boa_viagem','bairro_novo','teimosa'); TR=k=='travessia'; RE=k in('recife_antigo','ilha','pontes','derby','caxanga','universitaria','agamenon'); RV=k=='apipucos'; N3=k in BA.CORRIDA or k in('rosa_silva','ilha'); VM=k=='via_mangue'; PRAIA=k=='boa_viagem'; MARCOS.NOMES=BA.LOJAS; mu=R['mu']
R1=115 if TR else 165 if VM or N3 else 230; R2=520 if TR else 900 if VM or N3 else 1300
CALC=LSE.CALC if LS else 2.2; CE,CD=(.45,2.2) if VM else (CALC,CALC); m=Malha()   # calçada: esquerda (CE) e direita (CD)
md='wrap' if fechado else 'nearest'
if VM:      # as duas pistas reais ficam a ~8 m uma da outra: o eixo jogável encosta na calçada e deixa a Pista Leste livre
    w_=gaussian_filter1d(np.array(['Pista Oeste' in q for q in nomes],float),14,mode='nearest'); d_=np.gradient(C,axis=0); d_/=np.hypot(*d_.T)[:,None]; C=C+np.c_[-d_[:,1],d_[:,0]]*(.9*w_)[:,None]
ext=np.r_[C[-1:],C,C[:1]] if fechado else np.r_[2*C[:1]-C[1:2],C,2*C[-1:]-C[-2:-1]]
D=ext[2:]-ext[:-2]; D/=np.hypot(*D.T)[:,None]; NR=np.c_[-D[:,1],D[:,0]]      # direita
a=np.unwrap(np.arctan2(D[:,1],D[:,0])); curv=gaussian_filter1d(np.gradient(a)/2,3,mode='nearest')
anel=LineString(np.r_[C,C[:1]] if fechado else C); reg=anel.buffer(R1).simplify(4); reg=Polygon(reg.exterior) if not(TR or VM) else reg
reg2=anel.buffer(R2).simplify(20); reg2=Polygon(reg2.exterior)
kx=111320*math.cos(math.radians(P['origem'][1])); ky=110574; O=P['origem']
inv=lambda x,z:(O[0]+x/kx,O[1]-z/ky)
def g2l(g): return shapely.transform(g,lambda c:np.c_[(c[:,0]-O[0])*kx,-(c[:,1]-O[1])*ky])
def bx(rg): a,b,c,d=rg.bounds; p,q=inv(a,d),inv(c,b); return box(p[0],p[1],q[0],q[1])
nome=rotas.nome
def pega(t,rg): r,g=rotas.carrega(t,bx(rg)); return r,shapely.make_valid(g2l(g))
# ---- água e terra ----
rw,gw=pega('water',reg2); agua=[]
for r,g in zip(rw,gw):
    if r['class'] in('swimming_pool','fountain'): continue
    for p in partes(g): agua.append(p)
rs,gs=pega('segment',reg)
for r,g in zip(rw,gw):
    if g.geom_type in('LineString','MultiLineString') and r['class'] in('river','canal'): 
        if BV or TR: agua.append(g.buffer(7))
        if k in('caxanga','universitaria') and 'avou' in (nome(r) or ''): agua.append(g.buffer(4 if r['class']=='canal' else 3))
        if VM and r['class']=='canal' or VM and 'Jordão' in (nome(r) or ''): agua.append(g.buffer(6.5))
agua=shapely.union_all(agua); mar=shapely.union_all([p for r,g in zip(rw,gw) if r['class'] in('ocean','bay') for p in partes(g)] or [Polygon()])
rl,gl=pega('land',reg2); ru,gu=pega('land_use',reg)
praia=shapely.union_all([p for r,g in zip(rl,gl) if r['class']=='beach' for p in partes(g)] or [Polygon()])
verde=shapely.union_all([p for r,g in list(zip(rl,gl))+list(zip(ru,gu)) if r['class'] in('wood','scrub','park','grass','garden','wetland','nature_reserve') for p in partes(g)] or [Polygon()]).intersection(reg)
if OL or TR: verde=shapely.union_all([verde])
if k=='universitaria': verde=shapely.union_all([verde,Polygon(C).buffer(170) if len(C)>2 else verde]).intersection(reg)      # o campus é gramado, com árvores entre os prédios
tubo_pista=[]    # corredor da pista
for i in range(n-(0 if fechado else 1)):
    j=(i+1)%n; q=[C[i]-NR[i]*(hw[i]+CE),C[i]+NR[i]*(hw[i]+CD),C[j]+NR[j]*(hw[j]+CD),C[j]-NR[j]*(hw[j]+CE)]; tubo_pista.append(Polygon(q).buffer(.02))
corr=shapely.union_all(tubo_pista).buffer(.05); corrT=corr
if VM:
    ri,gi=pega('infrastructure',reg2); NOSSA=('Via Mangue - Pista Oeste','Viaduto Acesso Via Mangue','Ponte Governador Paulo Guerra'); inf=[(nome(r),g,r) for r,g in zip(ri,gi) if r['class']=='bridge' and g.geom_type=='LineString']
    nossa=[g for nn,g,r in inf if nn in NOSSA and max(Point(p).distance(anel) for p in g.coords)<9]; ponte=(shapely.distance(shapely.points(C),shapely.union_all(nossa))<3)|(np.arange(n)<150)
    UL=shapely.ops.linemerge([g for r,g in zip(rs,gs) if nome(r)=='Via Mangue - Pista Leste']); UL=max(getattr(UL,'geoms',[UL]),key=lambda q:q.length); cl=np.asarray(UL.coords)[:,:2]; cl=cl if cl[0][1]<cl[-1][1] else cl[::-1]; UL=LineString(cl)   # norte -> sul, como a nossa
    nl=int(UL.length/2); QL=np.array([UL.interpolate(t).coords[0][:2] for t in np.linspace(0,UL.length,nl)]); QL=np.c_[gaussian_filter1d(QL[:,0],3,mode='nearest'),gaussian_filter1d(QL[:,1],3,mode='nearest')]
    dl=np.gradient(QL,axis=0); dl/=np.hypot(*dl.T)[:,None]; NL=np.c_[-dl[:,1],dl[:,0]]; VT=retornos.Volta(lambda lo,la:((lo-O[0])*kx,-(la-O[1])*ky)); QL,wL=VT.alarga(QL,NL); sepL,idL=cKDTree(C).query(QL); hwL=np.clip(sepL-hw[idL]-CE-.35,3.0,3.8+1.3*wL); hwL=gaussian_filter1d(hwL,6,mode='nearest'); VT.rota(C,QL,NL,hw,hwL)
    pbL=[g for nn,g,r in inf if nn=='Via Mangue - Pista Leste']; ptL=shapely.distance(shapely.points(QL),shapely.union_all(pbL))<2.5
    corrL=shapely.union_all([Polygon([QL[i]-NL[i]*(hwL[i]+.45),QL[i]+NL[i]*(hwL[i]+.1),QL[i+1]+NL[i+1]*(hwL[i+1]+.1),QL[i+1]-NL[i+1]*(hwL[i+1]+.45)]).buffer(.03) for i in range(nl-1)]).difference(corr); corrT=shapely.union_all([corr,corrL,VT.corr])
    molhado=shapely.union_all([p for r,g in list(zip(rl,gl)) if r['class']=='wetland' for p in partes(g)]+[p for r,g in zip(rl,gl) if r['class']=='wood' and g.area>9000 for p in partes(g)]).difference(agua).buffer(0)
if BV: agua_vis=agua; dist_mar=lambda x,z:shapely.distance(mar_s,shapely.points(x,z))-shapely.distance(terra_s,shapely.points(x,z)); mar_s=mar.intersection(reg2).simplify(3); terra_s=reg2.difference(mar_s); shapely.prepare(mar_s); shapely.prepare(terra_s)
terra=reg.difference(agua)
if BV: terra=terra.union(mar_s.intersection(terra.buffer(38)).intersection(reg)).buffer(0)
# ---- relevo ----
Z=14; NN=2**Z
def dem_px(lo,la): return (lo+180)/360*NN*256,(1-np.arcsinh(np.tan(np.radians(la)))/math.pi)/2*NN*256
RAW=rotas.RAW; x0,z0,x1,z1=reg2.bounds; (loa,laa),(lob,lab)=inv(x0,z0),inv(x1,z1); pxa,pya=dem_px(loa,laa); pxb,pyb=dem_px(lob,lab); tx0,ty0,tx1,ty1=int(pxa//256),int(pya//256),int(pxb//256),int(pyb//256)
if OL or TR or RV:
    dem=np.zeros(((ty1-ty0+1)*256,(tx1-tx0+1)*256))
    for tx in range(tx0,tx1+1):
        for ty in range(ty0,ty1+1):
            q=f'{RAW}/dem/{tx}_{ty}.png'
            if os.path.exists(q): r,g,b=np.moveaxis(np.asarray(Image.open(q).convert('RGB')).astype(float),-1,0); dem[(ty-ty0)*256:(ty-ty0+1)*256,(tx-tx0)*256:(tx-tx0+1)*256]=r*256+g+b/256-32768
    dem=gaussian_filter(dem,3.2)
sm=lambda e0,e1,x:(lambda t:t*t*(3-2*t))(np.clip((x-e0)/(e1-e0),0,1))
BASE=2.2
def base(x,z):
    x=np.asarray(x,float); z=np.asarray(z,float)
    if OL or TR or RV:
        lo,la=O[0]+x/kx,O[1]-z/ky; px,py=dem_px(lo,la); h=map_coordinates(dem,[py-ty0*256-.5,px-tx0*256-.5],order=1,mode='nearest')*.92-2.5
        w=1. if RV else sm(-8.0205,-8.0185,la)*sm(-34.8575,-34.8555,lo); return BASE+np.maximum(h-BASE,0)*w
    if BV:
        d=dist_mar(x.ravel(),z.ravel()).reshape(x.shape); return np.clip(-.35+d*.055,-1.6,BASE)
    return np.full(x.shape,BASE)
if VM:      # manguezal: lama logo acima da linha d'água, em transição suave para a terra firme
    from PIL import ImageDraw
    GP=3.0; bx0,bz0,bx1,bz1=reg2.bounds; im=Image.new('L',(int((bx1-bx0)/GP)+2,int((bz1-bz0)/GP)+2),0); dr=ImageDraw.Draw(im)
    for q in partes(molhado):
        dr.polygon([((a_-bx0)/GP,(b_-bz0)/GP) for a_,b_,*_ in q.exterior.coords],fill=255)
        for h_ in q.interiors: dr.polygon([((a_-bx0)/GP,(b_-bz0)/GP) for a_,b_,*_ in h_.coords],fill=0)
    MW=gaussian_filter(np.asarray(im).astype(float)/255,1.2); mang=lambda x,z:map_coordinates(MW,[(np.asarray(z,float)-bz0)/GP-.5,(np.asarray(x,float)-bx0)/GP-.5],order=1,mode='nearest')
    def base(x,z): x=np.asarray(x,float); w=mang(x.ravel(),np.asarray(z,float).ravel()).reshape(x.shape); return BASE*(1-w)+.36*w
yb=base(C[:,0],C[:,1])
yt=gaussian_filter1d(yb,8,mode=md)
if OL or TR or RV:
    for _ in range(400):   # limita rampa a 17%
        g=np.diff(np.r_[yt,yt[:1]] if fechado else yt)/2
        if np.abs(g).max()<.17: break
        yt=gaussian_filter1d(yt,2.5,mode=md)
if BV: yt[:]=BASE
MK=None; TC=LSE.trechos(k,C)      # TC: pedaços de rua em comum com a Ladeira da Sé, que trazem de lá as casas, os muros e as praças
if LS: MK=LSE.Marcos(globals()); yt=LSE.perfil(R['sref']); base=MK.terreno(LSE.corrige(base,C,yt,reg2))      # altura medida da rua; o terreno em volta acompanha
if k in LSE.EMPRESTA: MK=LSE.Marcos(globals(),*LSE.empresta(k,C,yt,TC)); base=MK.terreno(base)
if VM:      # greide: pontes sobre rio e mangue baixas; viadutos altos onde cruzam ruas (R. Manoel de Brito, R. Maria Carolina e R. Antônio Falcão)
    ks=[0,120,250,371,434,500,548,823,905,1000,1240,1300,2126,2190,2700,2760,2804,2860,4263,4470,4550,4665,4760,4850,L]; kh=[5.4,5.8,7.2,7.0,5.2,2.2,0,0,4.9,4.6,1.2,0,0,1.7,1.7,.2,.2,1.7,1.7,1.9,5.6,5.6,3.0,.1,0]
    yt=gaussian_filter1d(BASE+np.interp(np.arange(n)*2.,ks,kh),9,mode='nearest')
runs=[]; i=0
pt=ponte.copy()
if N3: pt=np.zeros(n,bool) if BV else shapely.distance(agua,shapely.points(C))<4 if not agua.is_empty else pt&False
elif not(RE or TR or VM): pt[:]=False
for i in range(1,n-1):                   # fecha buracos curtos e descarta sobra
    pass
idx=[(v,list(q)) for v,q in itertools.groupby(range(n),key=lambda i:bool(pt[i]))]
for v,q in idx:
    if v and len(q)*2>(6 if N3 else 60): runs.append((max(q[0]-2,0),min(q[-1]+2,n-1)) if N3 else (q[0],q[-1]))
if not VM:
    for a0,b0 in runs: t=np.linspace(0,1,b0-a0+1); yt[a0:b0+1]+=(min(1.9,(b0-a0)*.036) if N3 else 1.9)*np.sin(t*math.pi)**2
yt+=.0
tr=cKDTree(C)
def pertinho(x,z):
    d,i=tr.query(np.c_[x,z]); q=np.c_[x,z]-C[i]; s=np.einsum('ij,ij->i',q,D[i]); lat=np.einsum('ij,ij->i',q,NR[i]); fr=np.clip(s/2,-1,1); j=(i+np.sign(fr).astype(int))%n if fechado else np.clip(i+np.sign(fr).astype(int),0,n-1); y=yt[i]+(yt[j]-yt[i])*np.abs(fr); return d,i,lat,y
if VM:
    yL=np.where(sepL<45,yt[idL],BASE+1.6*sm(0,40,np.arange(nl)*2.)); yL=gaussian_filter1d(yL,10,mode='nearest'); trL=cKDTree(QL); nap=np.zeros(n,bool)
    for a0,b0 in runs: nap[a0:b0+1]=True
    VT.altura(yt,yL)
def H(x,z):
    x=np.asarray(x,float); s=x.shape; x=x.ravel(); z=np.asarray(z,float).ravel(); b=base(x,z)
    if RE or NB and not BV and not RV: return b.reshape(s)
    if VM:
        d,i,lat,y=pertinho(x,z); w=(1-sm(hw[i]+CD+.8,hw[i]+CD+7,d))*~nap[i]; d2,i2=trL.query(np.c_[x,z]); w2=(1-sm(hwL[i2]+1.2,hwL[i2]+8,d2))*~ptL[i2]; h=b*(1-w)+y*w; return (h*(1-w2*(1-w))+yL[i2]*w2*(1-w)).reshape(s)
    d,i,lat,y=pertinho(x,z); w=1-sm(hw[i]+CALC+1,hw[i]+CALC+(16 if OL or TR or RV else 6),d); h=b*(1-w)+y*w; return (MK.mirante(h,i,lat,y,None if LS else d) if MK else h).reshape(s)
# ---- drapeado adaptativo ----
def celulas(rg,tam):
    a,b,c,d=rg.bounds; out=[]
    for x in np.arange(math.floor(a/tam)*tam,c,tam):
        for z in np.arange(math.floor(b/tam)*tam,d,tam): out.append((x,z,tam))
    return out
PLANO=RE or NB and not BV and not RV
def drapeia(mat,poly,col,dy,uvs=1,minimo=6.,tam=96.):
    pil=[(x,z,t,shapely.intersection(poly,box(x,z,x+t,z+t))) for x,z,t in celulas(poly,tam)] if not poly.is_empty else []
    while pil:
        x,z,t,g=pil.pop()
        if g.is_empty or g.area<.02: continue
        if not PLANO and t>minimo:
            u=np.linspace(0,1,7); X,Zz=np.meshgrid(x+u*t,z+u*t); h=H(X,Zz); U,V=np.meshgrid(u,u); bl=h[0,0]*(1-U)*(1-V)+h[0,-1]*U*(1-V)+h[-1,0]*(1-U)*V+h[-1,-1]*U*V
            if np.abs(h-bl).max()>.025:
                q=t/2; pil+=[(x+i*q,z+j*q,q,shapely.intersection(g,box(x+i*q,z+j*q,x+i*q+q,z+j*q+q))) for i in(0,1) for j in(0,1)]; continue
        m.no=f'chao_{int(x//192)}_{int(z//192)}'
        if g.area>t*t*.9999: T=np.array([[(x,z),(x,z+t),(x+t,z+t)],[(x,z),(x+t,z+t),(x+t,z)]])
        else: T=triang(g)
        if not len(T): continue
        Q=T.reshape(-1,2); y=H(Q[:,0],Q[:,1])+dy; e=.6; 
        if PLANO: N=np.tile([0,1.,0],(len(Q),1))
        else: N=np.c_[H(Q[:,0]-e,Q[:,1])-H(Q[:,0]+e,Q[:,1]),np.full(len(Q),2*e),H(Q[:,0],Q[:,1]-e)-H(Q[:,0],Q[:,1]+e)]; N/=np.linalg.norm(N,axis=1,keepdims=True)
        m.add(mat,np.c_[Q[:,0],y,Q[:,1]],N,Q*uvs,cor(col),np.arange(len(Q)))
# ---- ruas laterais ----
LR={'trunk':14,'primary':12,'secondary':11,'tertiary':9,'residential':7,'living_street':6.5,'pedestrian':7,'unclassified':7,'service':4.5,'unknown':5}
ruas=[];calc=[];decks=[];placas=[];mapa=[]
for r,g in zip(rs,gs):
    if r['subtype']!='road' or r['class'] not in LR or not g.intersects(reg): continue
    if any(set(q['values'])&{'is_tunnel','is_indoor'} for q in (r['road_flags'] or [])): continue
    if VM and (rotas.eh_ponte(r) and (nome(r) or '')[:3] in('Via','Via','Pon') or (nome(r) or '').startswith(('Via Mangue','Viaduto'))): continue
    w=LR[r['class']]/2; b=g.buffer(w,cap_style='round',join_style='round',quad_segs=4)
    if rotas.eh_ponte(r) and (RE or TR or RV): decks.append((g,w+1.6,nome(r))); 
    ruas.append(b); 
    if r['class'] not in('service','unknown'): calc.append(g.buffer(w+1.9,quad_segs=3))
    if r['class']!='service': mapa.append([[round(float(v),1) for v in q] for q in np.asarray(g.simplify(3).coords)])
ruas=shapely.union_all(ruas+([MK.largo] if MK else [])).intersection(reg); calc=shapely.union_all(calc+([MK.piso] if MK else [])).intersection(reg)
cheio=corr
if VM: cheio=shapely.union_all([tubo_pista[i] for i in range(n-1) if not nap[i]]+[Polygon([QL[i]-NL[i]*(hwL[i]+.45),QL[i]+NL[i]*(hwL[i]+.1),QL[i+1]+NL[i+1]*(hwL[i+1]+.1),QL[i+1]-NL[i+1]*(hwL[i+1]+.45)]).buffer(.03) for i in range(nl-1) if not ptL[i]]).buffer(.04)
so_terra=terra.difference(cheio)
RU=ruas.intersection(so_terra); CA=calc.difference(ruas).intersection(so_terra); resto=so_terra.difference(ruas).difference(calc)
PRA=resto.intersection(praia.buffer(40) if BV else praia); 
if BV: PRA=PRA.union(resto.intersection(mar_s)); PRA=PRA.intersection(resto)
resto=resto.difference(PRA)
if VM: LM=resto.intersection(molhado); resto=resto.difference(LM); drapeia('lama',LM,'#ffffff',.0,minimo=12.)
GR=resto.intersection(verde); CH=resto.difference(GR)
ALA=Polygon()
if k in('santo_amaro','treze_maio'): AR_,CAM_,ALA=novas14.alamedas(globals()); ALA=ALA.intersection(so_terra).difference(ruas); GR=GR.union(AR_.intersection(so_terra)).difference(ruas).difference(ALA) if k=='treze_maio' else GR.difference(ALA); CH=CH.difference(ALA).difference(GR); CA=CA.difference(ALA); shapely.prepare(ALA); drapeia('calcada',ALA,'#efe6d4',.06)
paral=OL or k=='recife_antigo'
BX=LSE.baixada(globals()) if LS else Polygon(); ALT=RU.intersection(box(-1e5,-1e5,1e5,-2150)) if TR else Polygon(); drapeia('paralelo' if OL else 'asfalto_rua',RU.difference(BX).difference(ALT),'#ffffff',.0); drapeia('paralelo',ALT,'#ffffff',.0) if TR else None; drapeia('asfalto_velho',RU.intersection(BX),'#ffffff',.0) if LS else None; drapeia('calcada',CA,'#ffffff' if not OL else '#e9dccb',.1)
drapeia('areia',PRA,'#ffffff',0.02); drapeia('grama',GR,'#ffffff',.04); drapeia('grama' if OL else 'cimento',CH.difference(BX),'#e6dcc0' if OL else '#ffffff',.03); drapeia('cimento',CH.intersection(BX),'#e9e4d8',.03) if LS else None
# ---- terra distante ----
if True:
    longe=reg2.difference(reg).difference(agua).simplify(6)
    if VM: lg=longe.intersection(molhado); longe=longe.difference(lg); drapeia('lama',lg,'#ffffff',-.05,minimo=96.,tam=192.)
    PL=PLANO; mm=H; drapeia('chao_longe',longe,'#ffffff',-.05,minimo=48.,tam=192.)
# cais
def muro_cais(g):
    for q in partes(g):
        for r in [q.exterior,*q.interiors]:
            c=np.asarray(r.segmentize(12).coords)[:,:2]; 
            if (area2(c)>0)==(r is q.exterior): c=c[::-1]
            M=shapely.points((c[:-1]+c[1:])/2); ok=(shapely.distance(M,agua)<.6)&(shapely.distance(M,reg.boundary)>1); y=H(c[:,0],c[:,1])+.12
            for i in np.nonzero(ok)[0]:
                if BV and praia.distance(M[i])<45: continue
                if VM and molhado.distance(M[i])<3: a_,b_=c[i],c[i+1]; m.no=f'margem_{int(a_[0]//192)}_{int(a_[1]//192)}'; u_=(b_-a_)/max(1e-6,math.hypot(*(b_-a_))); o_=np.array([u_[1],-u_[0]])*1.6; o_=o_ if agua.distance(Point((a_+b_)/2+o_))<agua.distance(Point((a_+b_)/2-o_))+1e-9 else -o_; q=[(a_[0]+o_[0],-.9,a_[1]+o_[1]),(b_[0]+o_[0],-.9,b_[1]+o_[1]),(b_[0],y[i+1]-.12,b_[1]),(a_[0],y[i]-.12,a_[1])]; m.quad('lama',*q,'#cfcfcf'); m.quad('lama',q[1],q[0],q[3],q[2],'#cfcfcf'); continue
                a_,b_=c[i],c[i+1]; m.no=f'cais_{int(a_[0]//192)}_{int(a_[1]//192)}'; m.quad('cais',(a_[0],-3,a_[1]),(b_[0],-3,b_[1]),(b_[0],y[i+1],b_[1]),(a_[0],y[i],a_[1]),'#ffffff')
if not BV: muro_cais(terra)
print(k,'terreno',round(time.time()-T0),'s',flush=True)
# ---- fita da pista ----
def ny(i): return yt[i%n] if fechado else yt[min(max(i,0),n-1)]
def fita(mat,perf,i0,i1,col,uvfn=None,pre='pista'):
    """perf(i)->[(lat,dy)...]; col cor ou fn(i)->(ncol,4)"""
    for s in range(i0,i1,48):
        I=np.arange(s,min(s+48,i1)+1); G=[];CC=[];U=[]
        for i in I:
            j=i%n if fechado else min(i,n-1); q=perf(j); G.append([(C[j][0]+NR[j][0]*l,yt[j]+d,C[j][1]+NR[j][1]*l) for l,d in q]); u=np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(q),axis=0).T))]+q[0][0]
            U.append([(uvfn(l,i,ui) if uvfn else (ui,i*2)) for (l,d),ui in zip(q,u)]); CC.append(col(j) if callable(col) else [cor(col)]*len(q))
        m.no=f'{pre}_{s//48}'; m.grade(mat,np.array(G),np.array(CC),np.array(U),inv=GI)
    
fim=n if fechado else n-1
# decide orientação da grade (normal p/ cima)
GI=False; t_=Malha(); 
def _teste():
    global m,GI; mm=m; m=t_; fita('x',lambda i:[(-1,0),(1,0)],0,2,'#ffffff'); N=np.concatenate(t_.b[next(iter(t_.b))][1]); m=mm; GI=bool(N[:,1].mean()<0)
_teste()
PAR_RUAS=('Rua do Apolo','Observatório','Bom Jesus','São Jorge','Vital de Oliveira','Alfândega','Marquês de Olinda')
par=np.array([1. if (OL and not(LS and ('Joaquim Nabuco' in nomes[i] or 'Sigismundo' in nomes[i])) or k=='santo_amaro' or (TR and C[i][1]<-2150) or (RE and any(q in nomes[i] for q in PAR_RUAS))) else 0. for i in range(n)]); par=gaussian_filter1d(par,2,mode=md)
kk=np.clip((np.abs(curv)-1/60)*60,0,1); kk=gaussian_filter1d(kk,3,mode=md)
nc=9
fita('pista',lambda i:[(t*hw[i],.03*(1-t*t)+.02) for t in np.linspace(-1,1,nc)],0,fim,lambda i:[(max(par[i],.3) if LS else par[i],kk[i],hw[i]/20,0. if mu[i] else 1.)]*nc,lambda l,i,u:(l,i*2.0))
for s in((-1,1) if not VM else (1,)):
    pf=lambda i,s=s:sorted([(s*hw[i],.0),(s*(hw[i]+.02),.15),(s*(hw[i]+.28),.16),(s*(hw[i]+.3),.16),(s*(hw[i]+CALC+.12),.17)],key=lambda q:q[0])
    fita('calcada_pista' if not VM else 'concreto',lambda i,s=s:sorted([(s*(hw[i]+.28),.16),(s*(hw[i]+CALC+.12),.17)],key=lambda q:q[0]),0,fim,'#d2ccc0' if not VM else '#cfcac0',lambda l,i,u:(abs(l)-0,i*2.0))
    fita('concreto',lambda i,s=s:sorted([(s*hw[i],.0),(s*(hw[i]+.02),.15),(s*(hw[i]+.28),.16)],key=lambda q:q[0]),0,fim,'#bdb7ab',lambda l,i,u:(u,i*2.0),'meiofio')   # meio-fio de granito
if VM:
    aberto=[bool(VT.vao.contains(Point(C[i]-NR[i]*(hw[i]+.28)))) for i in range(n)]
    for v_,q_ in itertools.groupby(range(n),key=lambda i:aberto[i]):
        q_=list(q_)
        if not v_ and len(q_)>1: fita('concreto',lambda i:[(-(hw[i]+.45),-.1),(-(hw[i]+.38),.86),(-(hw[i]+.2),.86),(-(hw[i]+.12),.3),(-hw[i],.02)],q_[0],q_[-1],'#dcd8ce',lambda l,i,u:(u,i*2.),f'mureta{q_[0]}')
# ---- pontes ----
def balaustre(m,xa,xb,h=1.0,col='#ece4d2'):
    pass
def fita_vert(mat,lat,y0,y1,i0,i1,col,fora):
    """parede ao longo da pista voltada para dentro (fora=-sinal) ou fora"""
    for i in range(i0,i1):
        a,b=i%n,(i+1)%n; A=C[a]+NR[a]*lat(a); B=C[b]+NR[b]*lat(b); 
        q=[(A[0],yt[a]+y0,A[1]),(B[0],yt[b]+y0,B[1]),(B[0],yt[b]+y1,B[1]),(A[0],yt[a]+y1,A[1])]
        if not fora: q=[q[1],q[0],q[3],q[2]]
        m.quad(mat,*q,col)
CORP={'Ponte Duarte Coelho':'#d8d3c6','Ponte Conde Maurício de Nassau':'#e8dcbf','Ponte Buarque de Macedo':'#dfd6c4','Ponte Princesa Isabel':'#d5cdbb'}
inst=[]; YINST=lambda i:float(yt[i])
def balaustrada(i0,i1,s,cl):
    lat=lambda i:s*(hw[i]+CALC-.12)
    for i in range(i0,i1):
        a,b=i%n,(i+1)%n; A=C[a]+NR[a]*lat(a); B=C[b]+NR[b]*lat(b); l=math.hypot(*(B-A)); an=math.atan2(-(B-A)[1],(B-A)[0]); mi=(A+B)/2; ym=(yt[a]+yt[b])/2+.16
        m.no=f'guarda_{i//48}_{s}'; m.caixa('pedra',(mi[0],ym+.98,mi[1]),(l+.06,.16,.34),cl,an); m.caixa('pedra',(mi[0],ym+.1,mi[1]),(l+.06,.2,.3),cl,an,faces='XxYzZ')
        for t in(.125,.375,.625,.875): p=A+(B-A)*t; m.torno('pedra',[(.07,0),(.11,.2),(.05,.42),(.08,.72)],(p[0],ym+.18,p[1]),cl,6)
        if i%4==0: m.caixa('pedra',(A[0],ym+.6,A[1]),(.46,1.2,.46),cl,an)
for a0,b0 in (runs if not VM else []):
    nb=nomes[(a0+b0)//2]; cl=CORP.get(nb,'#d9d3c5'); W=lambda i:hw[i]+CALC+.12
    m.no=f'ponte_{a0}'
    for s in(-1,1): fita_vert('concreto',lambda i,s=s:s*W(i),-1.5,.17,a0,b0,cl,s<0 if GI else s>0)
    for s in(-1,1): fita_vert('concreto',lambda i,s=s:s*W(i),-1.5,.17,a0,b0,cl,not(s<0 if GI else s>0))
    fita('concreto',lambda i:[(-W(i),-1.5),(W(i),-1.5)],a0,b0,cor(cl,.6)) if False else None
    nv=max(2,round((b0-a0)*2/24)) if (b0-a0)*2>44 else 1
    for q in range(1,nv):
        i=int(a0+(b0-a0)*q/nv); an=math.atan2(-D[i][1],D[i][0]); m.caixa('pedra',(C[i][0],(yt[i]-1.4-4)/2,C[i][1]),(2.2,yt[i]-1.4+4,W(i)*2-.8),cor(cl,.85),an)
        for s in(-1,1): p=C[i]+NR[i]*s*(W(i)-.3); m.torno('pedra',[(1.5,0),(1.5,yt[i]+2.4),(1.2,yt[i]+2.9),(0,yt[i]+3.3)],(p[0],-4,p[1]),cor(cl,.85),14)
    for q in range(nv):      # arcos
        i0_=a0+(b0-a0)*q/nv; i1_=a0+(b0-a0)*(q+1)/nv
        for s in(-1,1):
            u=np.linspace(0,1,13); I_=(i0_+(i1_-i0_)*u); Pp=np.array([C[int(round(v))]+NR[int(round(v))]*s*(W(int(round(v)))+.06) for v in I_]); y_=np.array([yt[int(round(v))] for v in I_]); hq=-1.45-1.5*np.abs(2*u-1)**2.2
            for j in range(12):
                q4=[(Pp[j][0],y_[j]+hq[j],Pp[j][1]),(Pp[j+1][0],y_[j+1]+hq[j+1],Pp[j+1][1]),(Pp[j+1][0],y_[j+1]-.3,Pp[j+1][1]),(Pp[j][0],y_[j]-.3,Pp[j][1])]; m.quad('concreto',*q4,cl); m.quad('concreto',q4[1],q4[0],q4[3],q4[2],cl)
    for s in(-1,1): balaustrada(a0,b0,s,cl)
    for i in range(a0+4,b0-2,14):
        for s in(-1,1): p=C[i]+NR[i]*s*(hw[i]+CALC-.55); inst.append(['poste_ponte',*p,yt[i]+.16,1,math.atan2(-NR[i][1]*-s,NR[i][0]*-s)])

# ---- Via Mangue: tabuleiros, Pista Leste, alças, Ponte Estaiada ----
def fita_livre(mat,Q,Nq,Y,perf,col,uvfn,pre,i0=0,i1=None,inv=None):
    i1=len(Q)-1 if i1 is None else i1
    for s in range(i0,i1,48):
        I=range(s,min(s+48,i1)+1); G=[];U=[];K=[]
        for i in I:
            q=perf(i); u=np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(q),axis=0).T))]; G.append([(Q[i][0]+Nq[i][0]*l,Y[i]+d,Q[i][1]+Nq[i][1]*l) for l,d in q]); U.append([uvfn(l,i,ui) for (l,d),ui in zip(q,u)]); K.append(col(i) if callable(col) else [cor(col)]*len(q))
        if len(G)<2: continue
        m.no=f'{pre}_{s//48}'; m.grade(mat,np.array(G),np.array(K),np.array(U),inv=GI if inv is None else inv)
def tabuleiro(Q,Nq,Y,hl,hr,i0,i1,pre,passo_p=12,esp=1.25):
    """caixão de concreto com vigas e pilares; hl/hr = meia largura à esquerda/direita"""
    fl=lambda f,i:f(i) if callable(f) else f
    fita_livre('concreto',Q,Nq,Y,lambda i:[(-fl(hl,i),-esp*.45),(-fl(hl,i)*.62,-esp),(fl(hr,i)*.62,-esp),(fl(hr,i),-esp*.45)],'#b9b4a8',lambda l,i,u:(u,i*2.),pre+'_f',i0,i1,not GI)
    fita_livre('concreto',Q,Nq,Y,lambda i:[(-fl(hl,i)-.001,-esp*.45),(-fl(hl,i),.02)],'#d9d4c8',lambda l,i,u:(u,i*2.),pre+'_e',i0,i1); fita_livre('concreto',Q,Nq,Y,lambda i:[(fl(hr,i),.02),(fl(hr,i)+.001,-esp*.45)],'#d9d4c8',lambda l,i,u:(u,i*2.),pre+'_d',i0,i1)
    for i in range(i0+5,i1-3,passo_p):
        w=(fl(hl,i)+fl(hr,i)); o=(fl(hr,i)-fl(hl,i))/2; c=Q[i]+Nq[i]*o; an=math.atan2(-Nq[i][1],Nq[i][0]); y1=Y[i]-esp; g0=float(H(c[0],c[1])); g0=g0 if terra.contains(Point(c)) else -4.
        if y1-max(g0,0)<.35: continue
        m.no=f'{pre}_p{i//48}'; m.caixa('concreto',(c[0],y1-.3,c[1]),(w*.8,.7,1.3),'#c9c4b8',an)
        for s in((-1,1) if w>6 else (0,)):
            p=c+Nq[i]*s*w*.26
            if ruas.distance(Point(p))<.4: continue
            m.torno('concreto',[(.55,0),(.55,y1-.6-(g0-.8))],(p[0],g0-.8,p[1]),'#c4bfb2',12)
def corrimao(Q,Nq,Y,lat,i0,i1,pre,base_=True,fora=None):
    """guarda-corpo metálico sobre mureta, no lado da calçada"""
    for i in range(i0,i1,2):
        j=min(i+2,i1); A=Q[i]+Nq[i]*lat(i); 
        if fora is not None and fora.distance(Point(A))<.3: continue
        B=Q[j]+Nq[j]*lat(j); l=math.hypot(*(B-A)); an=math.atan2(-(B-A)[1],(B-A)[0]); M_=(A+B)/2; ym=(Y[i]+Y[j])/2; m.no=f'{pre}_{i//48}'
        if base_: m.caixa('concreto',(M_[0],ym+.3,M_[1]),(l+.05,.42,.24),'#d9d4c8',an,faces='YzZ')
        for h_ in(.66,.88,1.12): m.tubo('metal',[(A[0],Y[i]+h_,A[1]),(B[0],Y[j]+h_,B[1])],.035 if h_<1 else .05,'#e6e9ec',6,False)
        m.caixa('metal',(A[0],Y[i]+.78,A[1]),(.07,.72,.07),'#cfd4d8',an,faces='xXzZ')
if VM:
    marca_=[]
    for a0,b0 in runs: tabuleiro(C,NR,yt,lambda i:hw[i]+CE,lambda i:hw[i]+CD+.12,a0,b0,'deck')
    corrimao(C,NR,yt,lambda i:hw[i]+CD-.05,0,n-1,'corrimao')
    # Pista Leste (sentido contrário), com o próprio tabuleiro
    fita_livre('pista',QL,NL,yL,lambda i:[(t*hwL[i],.02-.05*(abs(t)==1)) for t in np.linspace(-1,1,5)],lambda i:[(0,0,hwL[i]/20,0)]*5,lambda l,i,u:(l,i*2.),'leste')
    nj=lambda s:(lambda i:[(-(hwL[i]+.45),-.1),(-(hwL[i]+.38),.86),(-(hwL[i]+.2),.86),(-(hwL[i]+.12),.3),(-hwL[i],.02)] if s<0 else [(hwL[i],.02),(hwL[i]+.12,.3),(hwL[i]+.2,.86),(hwL[i]+.38,.86),(hwL[i]+.45,-.1)])
    fita_livre('concreto',QL,NL,yL,nj(-1),'#dcd8ce',lambda l,i,u:(u,i*2.),'leste_nj')
    for v,q in itertools.groupby(range(nl),key=lambda i:bool(ptL[i])):
        q=list(q)
        if v and len(q)>6: tabuleiro(QL,NL,yL,lambda i:hwL[i]+.45,lambda i:hwL[i]+(.45 if sepL[i]>14 else .1),q[0],q[-1],'deckL')
    for v,q in itertools.groupby(range(nl),key=lambda i:bool(sepL[i]>hw[idL[i]]+hwL[i]+1.5 and not VT.vao.contains(Point(QL[i]+NL[i]*(hwL[i]+.28))))):
        q=list(q)
        if v and len(q)>4: fita_livre('concreto',QL,NL,yL,nj(1),'#dcd8ce',lambda l,i,u:(u,i*2.),f'leste_nd{q[0]}',q[0],q[-1])
    # demais pontes, alças e viadutos do entorno
    VT.desenha(globals()); nalt=0; polD=[]
    for nn,g,r in sorted(inf,key=lambda q:-q[1].length):
        if g.length<30 or g.distance(anel)>R1 or nn=='Via Mangue - Pista Leste' or any(g.equals(q) for q in nossa) or 'Helicoidal' in (nn or '') or nn=='Passarela Riomar': continue
        if not nn and VT.corr.buffer(9).contains(g): continue      # os dois retornos têm desenho próprio
        w=10.5 if (nn or '').startswith('Ponte') else 7.2 if nn else 3.4
        if nn=='Viaduto Acesso Via Mangue' and max(Point(p).distance(anel) for p in g.coords)<34: w=4.6      # rampa de pedestres e bicicletas do mirante
        for t in getattr(g.difference(corrT.buffer(.6)),'geoms',[g.difference(corrT.buffer(.6))]):
            if t.geom_type!='LineString' or t.length<14: continue
            k_=max(3,int(t.length/2)); Q_=np.array([t.interpolate(v).coords[0][:2] for v in np.linspace(0,t.length,k_)]); Q_=np.c_[gaussian_filter1d(Q_[:,0],1.5,mode='nearest'),gaussian_filter1d(Q_[:,1],1.5,mode='nearest')]; T_=np.gradient(Q_,axis=0); T_/=np.maximum(np.hypot(*T_.T),1e-6)[:,None]; N_q=np.c_[-T_[:,1],T_[:,0]]
            dd,ii=tr.query(Q_); dL,iL=trL.query(Q_); a_=np.arange(k_)*2.; ext_=np.minimum(a_,a_[-1]-a_); livre_y=BASE+np.minimum(5.4 if 'Dom' in (nn or '') or w>10 else 2.2,ext_*.06); ref=np.where(dd<dL,yt[ii],yL[iL]); dm=np.minimum(dd,dL); pes=1-sm(14 if w>4 else 40,70,dm); Y_=gaussian_filter1d(livre_y*(1-pes)+ref*pes,5,mode='nearest')-.05
            nalt+=1; pr=f'alca{nalt}'; fita_livre('pista' if w>5 else 'cimento',Q_,N_q,Y_,lambda i:[(-w/2,0),(0,.03),(w/2,0)],lambda i:[(0,0,w/40,0)]*3 if w>5 else [(.75,.33,.28,1)]*3,lambda l,i,u:(l,i*2.),pr); tabuleiro(Q_,N_q,Y_,w/2+.3,w/2+.3,0,k_-1,pr+'d',14); polD.append(t.buffer(w/2+.3))
            for s in(-1,1): corrimao(Q_,N_q,Y_,lambda i,s=s:s*(w/2+.12),0,k_-1,pr+f'g{s}',True,corrT)
    corrT=shapely.union_all([corrT]+polD)
    # Ponte Estaiada: mirante central entre as duas rampas, mastro e 14 estais (7 por lado, vão de 97 m)
    pe=[p for r,g in zip(*pega('building',reg)) if nome(r)=='Ponte Estaiada' for p in partes(g)][0]; cp_=np.array(pe.centroid.coords[0]); ic=int(tr.query(cp_)[1]); ye=float(yt[ic]); u=D[ic]; v=NR[ic]; m.no='marco_estaiada'
    m.extrude('concreto',pe,ye-.9,ye+.12,'#e9e6de',mt='cimento',fundo=True); alt=38.; EST='#f4f3ee'
    e_=[(np.asarray(p.exterior.coords)[:,:2]-cp_)@u for p in [pe]][0]; vao=max(10.,(e_.max()-e_.min())/2-4.5); topo=np.array([cp_[0],ye+alt,cp_[1]])
    for s in(-1,1):
        b_=cp_+u*s*vao; p0=np.array([b_[0],-4,b_[1]]); 
        for a_ in np.linspace(0,1,1): 
            A=np.array([cp_[0]+u[0]*s*vao,ye,cp_[1]+u[1]*s*vao]); B=topo-[0,2.,0]+np.r_[u[0]*s*.7,0,u[1]*s*.7]; L_=np.linalg.norm(B-A)
            for q in range(10):      # perna em caixão, afinando
                t0,t1=q/10,(q+1)/10; P0,P1=A+(B-A)*t0,A+(B-A)*t1; w0,w1=2.6-1.5*t0,2.6-1.5*t1; f=lambda P,w_,a1,a2:tuple(P+np.array([u[0],0,u[1]])*a1*w_/2+np.array([v[0],0,v[1]])*a2*w_/2)
                for (a1,b1),(a2,b2) in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))):
                    qd=[f(P0,w0,a1,b1),f(P0,w0,a2,b2),f(P1,w1,a2,b2),f(P1,w1,a1,b1)]; cn=np.cross(np.subtract(qd[1],qd[0]),np.subtract(qd[3],qd[0])); mid=np.mean(qd,0)-(P0+P1)/2
                    if cn@mid<0: qd=[qd[1],qd[0],qd[3],qd[2]]
                    m.quad('reboco',*qd,EST)
        m.torno('concreto',[(2.3,0),(2.3,ye+3.2)],(b_[0],-4,b_[1]),'#cfcbc0',18)
    an=math.atan2(-u[1],u[0]); m.caixa('reboco',(topo[0],topo[1]+2.2,topo[2]),(3.1,9.2,1.7),EST,an); m.caixa('reboco',(cp_[0],ye+13,cp_[1]),(vao*1.25,1.1,1.1),EST,an); m.torno('lampada',[(.18,0),(.22,.35),(0,.5)],(topo[0],topo[1]+6.8,topo[2]),'#ff5540',8)
    Pd=[g for nn,g,r in inf if nn=='Viaduto Acesso Via Mangue' and not any(g.equals(q) for q in nossa) and max(Point(p).distance(anel) for p in g.coords)<34]
    for q in range(7):
        a_=(q-3)*97/7.; hq=topo[1]+5.6-abs(q-3)*1.55; j=int(np.clip(ic+a_/2,0,n-1)); p=C[j]+NR[j]*(-(hw[j]+.25) if (cp_-C[ic])@NR[ic]<0 else hw[j]+CD+.05)
        de=np.array([topo[0],hq,topo[2]])+np.r_[u[0],0,u[1]]*np.sign(a_)*1.2; m.tubo('metal',[de,(p[0],yt[j]+.4,p[1])],.085,'#f3f1e6',7,False); m.torno('concreto',[(.22,0),(.16,.9)],(p[0],yt[j]+.05,p[1]),'#d9d4c8',8)
        if Pd:
            r_=Pd[0].interpolate(Pd[0].project(Point(cp_+u*a_))); r_=np.array(r_.coords[0][:2]); r_=r_+(r_-cp_)/max(1e-6,math.hypot(*(r_-cp_)))*2.3; m.tubo('metal',[de,(r_[0],yt[j]+.4,r_[1])],.085,'#f3f1e6',7,False)
    # rampa helicoidal do RioMar
    rh=[g for nn,g,r in inf if 'Helicoidal' in (nn or '')]; 
    if rh:
        big=max(rh,key=lambda q:q.length); hc=np.array(big.centroid.coords[0]); hc=np.asarray(shapely.minimum_bounding_circle(big).centroid.coords[0]); rr_=float(shapely.minimum_bounding_radius(big)); y1=float(yt[int(tr.query(hc)[1])]); vt=max(1,round((y1-BASE)/3.2)); k_=int(vt*24)+1; tt=np.linspace(0,vt*2*math.pi,k_); Q_=hc+np.c_[np.cos(tt),np.sin(tt)]*rr_; N_q=np.c_[np.cos(tt),np.sin(tt)]; Y_=np.linspace(BASE+.1,y1,k_)
        fita_livre('cimento',Q_,N_q,Y_,lambda i:[(-1.5,0),(1.5,0)],lambda i:[(.75,.33,.28,1)]*2,lambda l,i,u:(l,i*2.),'helice'); fita_livre('concreto',Q_,N_q,Y_,lambda i:[(-1.5,-.35),(1.5,-.35)],'#c9c4b8',lambda l,i,u:(l,i*2.),'heliceb',inv=not GI)
        for s in(-1,1): corrimao(Q_,N_q,Y_,lambda i,s=s:s*1.5,0,k_-1,f'heliceg{s}')
        m.no='helice_mastro'; m.torno('concreto',[(.8,0),(.8,y1-BASE+1.6)],(hc[0],BASE,hc[1]),'#d9d4c8',16)
        for i in range(0,k_-1,6): m.tubo('concreto',[(hc[0],Y_[i]-.5,hc[1]),(Q_[i][0],Y_[i]-.4,Q_[i][1])],.16,'#c9c4b8',6,False)
    # Passarela RioMar
    pr_=[g for nn,g,r in inf if nn=='Passarela Riomar']
    if pr_:
        c=np.asarray(max(pr_,key=lambda q:q.length).coords)[:,:2]; e=(c[-1]-c[0])/math.hypot(*(c[-1]-c[0])); i=int(tr.query((c[0]+c[-1])/2)[1]); a_=c[0]-e*5; b_=c[-1]+e*5; ln=math.hypot(*(b_-a_)); an=math.atan2(-e[1],e[0]); M_=(a_+b_)/2; y_=yt[i]+6.; m.no='marco_passarela'
        m.caixa('concreto',(M_[0],y_,M_[1]),(ln,.45,3.4),'#e9e6de',an); m.caixa('metal',(M_[0],y_+3.1,M_[1]),(ln,.14,3.8),'#eef1f3',an); q_=np.array([-e[1],e[0]])
        for s in(-1,1):
            m.caixa('vidro_simples',(M_[0]+q_[0]*s*1.6,y_+.95,M_[1]+q_[1]*s*1.6),(ln,1.2,.05),'#a9cdd2',an)
            for t in np.linspace(0,ln,int(ln/3)+1): p=a_+e*t+q_*s*1.62; m.tubo('metal',[(p[0],y_,p[1]),(p[0],y_+3.1,p[1])],.06,'#e6e9ec',7,False)
            for t in(1.2,ln-1.2): p=a_+e*t+q_*s*.9; m.torno('concreto',[(.38,0),(.38,y_-BASE+.5)],(p[0],BASE-.5,p[1]),'#cfcbc0',12)
        for t in(0,ln): p=a_+e*(t-1.6 if t==0 else t+1.6); m.caixa('vidro_simples',(p[0],(BASE+y_+3.2)/2,p[1]),(3,y_+3.4-BASE,3.2),'#b7d6dc',an); m.caixa('concreto',(p[0],y_+3.35,p[1]),(3.3,.25,3.5),'#e9e6de',an)
naponte=np.zeros(n,bool)
for a0,b0 in runs: naponte[a0:b0+1]=True
# pontes vizinhas
if VM: decks=[]
bw=shapely.union_all([g.buffer(w,cap_style='flat') for g,w,_ in decks] or [Polygon()]).intersection(agua.buffer(3)).intersection(reg2).difference(corr.buffer(.4)); m.no='pontes_vizinhas'
for p in partes(bw):
    if p.area<60: continue
    m.extrude('concreto',p.simplify(.3),1.4,3.0,'#d6cfc0',mt='asfalto_rua',fundo=True); bd=p.boundary.difference(terra.buffer(2.5))
    for l in getattr(bd,'geoms',[bd]):
        if l.length<8 or l.geom_type!='LineString': continue
        c=np.asarray(l.simplify(.5).segmentize(6).coords)[:,:2]
        for a_,b_ in zip(c,c[1:]):
            an=math.atan2(-(b_-a_)[1],(b_-a_)[0]); mi=(a_+b_)/2; ln=math.hypot(*(b_-a_)); m.caixa('concreto',(mi[0],3.95,mi[1]),(ln,.18,.3),'#e4dccb',an); m.caixa('concreto',(a_[0],3.5,a_[1]),(.4,1.0,.4),'#e4dccb',an)
            for t in np.arange(.5,ln,.9): q=a_+(b_-a_)*t/ln; m.caixa('concreto',(q[0],3.45,q[1]),(.14,.9,.14),'#e4dccb',an,faces='xXzZ')
        for t in np.arange(12,l.length-6,26): q=l.interpolate(t); m.caixa('pedra',(q.x,-1,q.y),(2.4,5,2.4),'#bfb8a6')
for g,w,nn in decks:                                   # treliças de ferro da Ponte da Boa Vista
    if nn and 'Boa Vista' in nn and g.length>40:
        c=np.asarray(g.coords)[:,:2]; a_,b_=c[0],c[-1]; e=(b_-a_)/math.hypot(*(b_-a_)); q=np.array([-e[1],e[0]]); ln=math.hypot(*(b_-a_)); N_=int(ln/4)
        for s in(-1,1):
            for j in range(N_):
                A=a_+e*j*4+q*s*(w-.4); B=a_+e*(j+1)*4+q*s*(w-.4); 
                for y_ in(3.4,7.2): m.tubo('ferro',[(A[0],y_,A[1]),(B[0],y_,B[1])],.14,'#6f8f8a',4,False)
                m.tubo('ferro',[(A[0],3.4,A[1]),(B[0],7.2,B[1])],.09,'#6f8f8a',4,False); m.tubo('ferro',[(A[0],7.2,A[1]),(B[0],3.4,B[1])],.09,'#6f8f8a',4,False); m.tubo('ferro',[(A[0],3.2,A[1]),(A[0],7.2,A[1])],.1,'#6f8f8a',4,False)
# ---- prédios ----
rb,gb=pega('building',reg2); PAL_OL=['#e8503a','#f2b632','#3f8fc9','#52a56b','#f08a3c','#d9668f','#f7f0df','#7a5fb0','#2fa6a0','#f4d35e','#c94f4f','#f3e3c3','#5fb3d9','#ee7f6d','#a8c957']
PAL_RE=['#f1d9a6','#e9b9a0','#f4efe2','#cfd9cf','#e8c46a','#d88f78','#b9cfd6','#efe3cc','#d9b98a','#c98a6b','#a9c4b0','#f0c98f']; PAL_AU=['#e4574a','#f3bf3f','#4d94cf','#f0ead9','#58ab7b','#ef8f4c','#d670a0','#7fb7d9','#f7d774']
PAL_BV=['#f6f4ef','#efe9dc','#e4e6e6','#d9cbb5','#f3efe6','#c7b49a','#dfe5ea','#b88f74']; PAL_CE=['#efe5cf','#e6d9bd','#f2eee4','#dccdb0','#d8d8d0','#e9d2b0']
POR=['#2f6b4f','#1f4e8c','#7a2f25','#8a5a2b','#2b7f83','#3c3a5a','#a33a2a']; cent=shapely.centroid(gb); d_an=shapely.distance(gb,anel); ordem=np.argsort(d_an)
VARD=[]       # varandas com gente: x, y, z, para onde olha, meia largura
ALTOS=[]      # contorno e altura do topo, para a sombra na pista
VAZIO=(corrT if VM else corr).buffer(.12 if not VM else .8); CSS=[LSE.Casas(globals(),q) for q in([None] if LS else TC)]; VAZIO=shapely.union_all([VAZIO,MK.vazio]+[q.vazio for q in CSS]) if MK else VAZIO; especiais={}; marcos=[]; tel=['#f3dccb','#e2c5b0','#fff0e2','#d6b8a2','#ecd0bc']
def rgn(i): return random.Random(i)
def terra_de(c): lo,la=inv(*c); return lo,la
def zona(c,A,d,rg):
    """-> estilo, andares, altura, cor, cor detalhe, telhado"""
    lo,la=terra_de(c)
    if NB: return BA.zona(k,lo,la,A,d,rg)
    if OL or (TR and la>-8.0205 and lo>-34.8575):
        nf=1 if rg.random()<.5 or A<45 else 2; H_=nf*rg.uniform(3.3,3.9)+.3; return 'colonial',nf,H_,rg.choice(PAL_OL),'#fbf7ec' if rg.random()<.8 else '#e8c06a','telha'
    if BV:
        if A>170 and A<1500 and rg.random()<(.86 if d<140 else .6): return 'torre',(q:=rg.randint(12,29)),q*2.95+3.6,rg.choice(PAL_BV),'#ffffff','laje'
        nf=rg.choice([1,2,2,3,4]) if A>90 else rg.choice([1,2]); return 'centro',nf,nf*3.3+.6,rg.choice(PAL_BV),'#ffffff','laje'
    if VM:
        if la<-8.1005 or lo>-34.8868:      # Boa Viagem: quadras de prédios altos
            if 170<A<1500 and rg.random()<.62: return 'torre',(q:=rg.randint(10,27)),q*2.95+3.6,rg.choice(PAL_BV),'#ffffff','laje'
            nf=rg.choice([1,2,2,3,4]) if A>90 else rg.choice([1,2]); return 'centro',nf,nf*3.3+.6,rg.choice(PAL_BV),'#ffffff','laje' if rg.random()<.6 else 'telha'
        if A>900: return 'centro',2,8.2,rg.choice(PAL_BV),'#ffffff','laje'
        if A>260: nf=rg.choice([2,3,4,4]); return 'centro',nf,nf*3.0+.5,rg.choice(PAL_CE),'#ffffff','laje'
        nf=rg.choice([1,1,2,2,3]); return 'centro',nf,nf*3.0+.3,rg.choice(PAL_OL+PAL_CE*2),'#f6f1e4','telha' if rg.random()<.55 else 'laje'
    if RE or (TR and la<-8.0525):
        ilha=lo>-34.8752
        if ilha:
            if lo>-34.8708 and la>-8.0620 or (A>1500 and lo>-34.8716): return 'ecletico',2,rg.uniform(8,10),rg.choice(PAL_RE),'#f4ead2','telha'
            if la>-8.0600 and A>700 : nf=rg.randint(4,11); return 'centro',nf,nf*3.4+1,rg.choice(PAL_CE),'#ffffff','laje'
            nf=rg.choice([2,3,3,3,4]) if A>60 else 2; return 'ecletico',nf,nf*rg.uniform(3.9,4.3)+.6,rg.choice(PAL_RE),'#fbf5e6','telha'
        if lo<-34.8790 and any(np.hypot(*(np.array(c)-np.array(q)).T)<70 for q in AURORA): nf=rg.choice([2,3,3]); return 'ecletico',nf,nf*4.0+.6,rg.choice(PAL_AU),'#fdf8ec','telha'
        if A>420 or rg.random()<.22: nf=rg.randint(6,14) if A>200 else rg.randint(4,7); return 'centro',nf,nf*3.25+1.2,rg.choice(PAL_CE),'#f7f1e2','laje'
        nf=rg.choice([2,3,3,4]); return 'ecletico',nf,nf*3.9+.5,rg.choice(PAL_RE+PAL_AU[:4]),'#fbf5e6','telha'
    if A>350 and rg.random()<.25: nf=rg.randint(6,16); return 'centro',nf,nf*3.1+1,rg.choice(PAL_BV),'#ffffff','laje'
    nf=rg.choice([1,1,2,2,3]); return 'centro' if A>180 else 'colonial',nf,nf*3.3+.4,rg.choice(PAL_OL+PAL_CE*2),'#f6f1e4','telha' if A<260 else 'laje'
def real(rj,z_):
    """usa andares/altura do próprio mapa quando existem"""
    est,nf,Hh,cp,cd,rf=z_; f_,h_=rj['num_floors'],rj['height']
    if not f_ and not h_: return z_
    nf=int(f_) if f_ else max(1,round(h_/3.1)); nf=min(nf,48)
    if nf>=8: est='torre' if (BV or VM or TR) else 'centro'
    elif nf>3 and est=='colonial': est='centro'
    a_={'colonial':3.6,'ecletico':4.0,'centro':3.3,'torre':2.95}[est]; Hh=nf*a_+(3.6 if est=='torre' else .6)
    if h_ and h_>Hh: Hh=float(h_)
    return est,nf,Hh,cp,cd,'laje' if nf>4 else rf
AURORA=[C[i] for i in range(0,n,8) if 'Aurora' in nomes[i]]
def marca(nm,txt,c): marcos.append([nm,txt,float(c[0]),float(c[1])])
loc=lambda lo,la:np.array([(lo-O[0])*kx,-(la-O[1])*ky])
def perto(c): return C[tr.query(c)[1]]
def afasta(p,folga,maximo=6.):
    """recua um marco cuja escadaria ou pórtico entraria na rua"""
    c=np.asarray(p.centroid.coords[0]); v=c-perto(c); v/=max(1e-6,math.hypot(*v)); q=p; s=0.
    while corr.distance(q)<folga and s<maximo: s+=.4; q=shapely.affinity.translate(p,*(v*s))
    return q
def torre(p,y,nf,cp,cd,rg,det,forte=False):
    """prédio residencial de praia: garagem no embasamento, pastilha, varandas, cobertura com casa de máquinas e caixa d'água"""
    q=p.simplify(.6); q=q if q.geom_type=='Polygon' and len(q.exterior.coords)>3 else p; AN=2.95; pe=3.6 if nf<9 or forte else 6.4; alt=nf*AN; st=.35+.1*rg.randint(0,3); st=min(st,.55); cc=cor(cd,.92)
    miolo=q.buffer(-1.6,join_style='mitre'); e=arestas(q); T_=y+pe
    # embasamento
    if det and not miolo.is_empty:
        m.extrude('concreto',miolo,y-1,y+3.1,'#6f6c66',tampa=False); m.extrude('concreto',q,y+3.0,y+3.5,cd,mt='laje',fundo=True)
        for a_,b_ in e:
            l=math.hypot(*(b_-a_)); 
            if l<1.2: continue
            with na_aresta(m,a_,b_,y):
                k=max(1,int(l/5.2))
                for i_ in range(k+1): m.caixa('parede_nova',(min(l-.3,max(.3,i_*l/k)),1.0,-.3),(.55,4.0,.55),cp,faces='xXzZ')
                if l>6:
                    for i_ in range(k):
                        xa=(i_+.5)*l/k; w_=l/k-.75; t_=rg.random()
                        if t_<.34: m.caixa('metal_velho',(xa,1.25,-.32),(w_,2.5,.06),'#d6d3ca',faces='zZ')
                        elif t_<.62: esquadria(m,xa-w_/2,xa+w_/2,.05,2.9,-.4,'#2c3136',False,max(2,int(w_/1.1)),1)
                        else: m.caixa('parede_nova',(xa,.55,-.32),(w_,1.3,.16),cp,faces='xXYzZ'); grade_ferro(m,xa-w_/2,xa+w_/2,1.2,2.4,'#f2f0ea') if False else None
        if pe>4:   # pavimento de garagem com venezianas de concreto
            m.extrude('concreto',q.buffer(-.25,join_style='mitre'),y+3.4,y+pe,'#4b4a47',tampa=False)
            for a_,b_ in e:
                l=math.hypot(*(b_-a_))
                if l<1.: continue
                with na_aresta(m,a_,b_,y+3.5):
                    m.caixa('parede_nova',(l/2,.42,-.06),(l,.85,.12),cp,faces='xXYzZ')
                    for r_ in range(4): m.caixa('concreto',(l/2,1.15+r_*.42,-.10),(l,.09,.26),cd,faces='YyZ')
            m.extrude('concreto',q.buffer(.10,join_style='mitre'),y+pe-.25,y+pe+.05,cd,mt='laje',fundo=True)
    else: m.extrude('fachada',q,y-1,y+pe,(*cc,.05),tampa=False)
    m.extrude('fachada',q,T_,T_+alt,(*cor(cp),st),tampa=False); m.extrude('concreto',q.buffer(.12,join_style='mitre'),T_+alt-.1,T_+alt+1.1,cd,mt='laje')
    tp=rg.choice(['vidro','vidro','alvenaria','alvenaria']); reen=rg.random()<.5
    mk=sorted(e,key=lambda ab:-math.hypot(*(ab[1]-ab[0])))[:4 if forte else 3 if det else 2]
    for a_,b_ in mk:
        l=math.hypot(*(b_-a_))
        if l<5: continue
        nv=1 if forte or l<15 else 2 if l<34 else 3; w=l*.94 if forte else min(l*.82/nv,rg.uniform(4.2,7.2)); pr=1.15 if forte else 1.5
        with na_aresta(m,a_,b_,T_):
            for iv in range(nv):
                x=l*(iv+.5)/nv
                if det:   # pano recuado escuro com portas de correr atrás de cada varanda
                    for f_ in range(nf): esquadria(m,x-w/2+.25,x+w/2-.25,f_*AN+.12,f_*AN+2.45,.03,'#cfd2d2' if tp=='vidro' else '#3c4146',False,max(2,int(w/1.3)),1)
                if not forte:
                    for s_ in (-1,1): m.caixa('parede_nova',(x+s_*w/2,alt/2,pr*.38),(.22,alt,pr*.76),cp if tp!='alvenaria' else cd,faces='xXYyZ')
                for f_ in range(nf):
                    yy=f_*AN; m.caixa('concreto',(x,yy+.02,pr/2),(w,.2,pr),cd,faces='xXYyZ')
                    if forte: m.caixa('parede_nova',(x,yy+.55,pr-.06),(w,.95,.10),cp,faces='xXYzZ')
                    elif tp=='vidro': m.caixa('vidro_simples',(x,yy+.62,pr-.05),(w-.05,.95,.03),'#9fc4c4',faces='zZ'); m.caixa('metal',(x,yy+1.12,pr-.05),(w,.05,.06),'#d9dcdc',faces='YyzZ')
                    elif tp=='alvenaria': m.caixa('parede_nova',(x,yy+.56,pr-.07),(w,.9,.13),cor(cp,.97),faces='xXYzZ'); m.caixa('metal',(x,yy+1.10,pr-.07),(w,.05,.06),'#c9cccc',faces='YyzZ')
                    elif det: grade_ferro_z(m,x-w/2,x+w/2,yy+.1,yy+1.1,pr-.04)
                    if det and f_<9 and w>2.4 and rg.random()<.16: e_=(b_-a_)/l; n_=np.array([-e_[1],e_[0]]); p_=a_+e_*x+n_*pr*.45; VARD.append([p_[0],T_+yy+.12,p_[1],math.atan2(n_[0],n_[1]),w/2-.55])
                    if det and rg.random()<.16: ar_cond_z(m,x+rg.uniform(-.3,.3)*w,yy+.45,.35)
    i=q.buffer(-2.6,join_style='mitre')
    for z_ in sorted(partes(i),key=lambda t:-t.area)[:1]:
        if z_.area<9: continue
        if rg.random()<.5 and z_.area>90 and not forte: m.extrude('fachada',z_,T_+alt+1.,T_+alt+4.2,(*cor(cp),.05),mt='laje')      # cobertura
        c=z_.representative_point(); y_=T_+alt+(1. if True else 0); m.caixa('parede_nova',(c.x,y_+3.0,c.y),(5.2,6.0,3.8),cp); m.caixa('concreto',(c.x,y_+6.05,c.y),(5.7,.22,4.3),cd); m.torno('ferro',[(.06,0),(.02,5)],(c.x+1.8,y_+6.1,c.y),'#c94f3a',6)
def grade_ferro_z(m,x0,x1,y0,y1,z):
    c=np.array([*cor('#dcdad2'),1.]); m.add('gradil',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(0,0,1)]*4,[(0,y1-y0),(x1-x0,y1-y0),(x1-x0,0),(0,0)],c,[0,1,2,0,2,3])
def ar_cond_z(m,x,y,z): m.caixa('metal_velho',(x,y,z),(.78,.55,.32),'#dcdad3',faces='xXYyZ'); m.caixa('ferro',(x-.09,y,z+.165),(.40,.40,.012),'#4a4e52',faces='Z')
def caixa_agua_azul(c,y): m.torno('plastico',[(.62,0),(.78,.75),(.84,.78),(.84,.86),(.3,1.02),(0,1.05)],(c.x,y,c.y),'#2d6fc4',14)
ESP=[]
def registra(lo,la,tipo,nm,txt,raio=25): ESP.append([loc(lo,la),tipo,nm,txt,raio,False])
if RE and not NB or TR:
    registra(-34.87081,-8.06078,'malakoff','Torre Malakoff','Antigo portão do Arsenal da Marinha, erguido entre 1853 e 1855.',22)
    registra(-34.87366,-8.06420,'igreja2','Igreja Madre de Deus','Templo barroco dos padres oratorianos, ao lado da Alfândega.',26)
    registra(-34.87820,-8.06070,'teatro','Teatro de Santa Isabel','Teatro neoclássico inaugurado em 1850.',22)
    registra(-34.87762,-8.06005,'palacio','Palácio do Campo das Princesas','Sede do governo de Pernambuco.',22)
    registra(-34.87885,-8.06418,'igreja2','Matriz de Santo Antônio','Igreja barroca no fim da Avenida Guararapes.',22)
if OL or TR:
    registra(-34.84919,-8.01742,'igreja2','Igreja do Carmo','Igreja carmelita do século XVI, no alto da praça.',18); registra(-34.84743,-8.0139,'igreja1','Convento de São Francisco','Primeiro convento franciscano do Brasil, de 1585.',20)
    registra(-34.84905,-8.0139,'igreja2s','Catedral da Sé','A igreja-mãe de Olinda, no topo da colina.',18); registra(-34.84999,-8.01348,'caixa',"Caixa d'Água da Sé",'Marco modernista dos anos 1930, com fachada de cobogós.',14)
    registra(-34.85224,-8.01301,'igreja1','Igreja da Misericórdia','Do adro se vê Recife inteiro ao fundo.',14); registra(-34.85357,-8.01192,'igreja1','Igreja do Amparo','Dá nome à rua mais colorida da Cidade Alta.',14); registra(-34.8513,-8.01688,'igreja2','Igreja de São Pedro','Na Praça João Alfredo, ao pé da ladeira.',14); registra(-34.84796,-8.01267,'igreja1','Igreja da Graça','Antigo colégio dos jesuítas.',25); registra(-34.85151,-8.01177,'igreja1','Igreja da Conceição','',16)
if MK:
    for q in MK.itens: q['txt']=q.get('txt') if LS else next((e[3] for e in ESP if e[2]==q.get('nome')),q.get('txt'))
    ESP[:]=[e for e in ESP if e[2] not in [q.get('nome') for q in MK.itens]]      # estes têm modelo próprio
if VM: registra(-34.89457,-8.08613,'riomar','Shopping do Pina','Aberto em 2012 à beira da Bacia do Pina, ao lado do manguezal.',40)
if PRAIA: registra(-34.89812,-8.12348,'holiday','Edifício Holiday','Prédio em curva dos anos 1950, ícone de Boa Viagem.',14)
if k=='jaqueira': registra(-34.90538,-8.03762,'capela','Capela da Jaqueira','Capela colonial do século XVIII, dentro do parque.',12)
if k=='casa_forte':
    registra(-34.91835,-8.03306,'neogotica','Matriz de Casa Forte','Igreja neogótica consagrada em 1911, no alto da praça.',14); registra(-34.92543,-8.03675,'capela','Igreja de Nossa Senhora da Saúde','A capela que o Poço da Panela ganhou em 1772.',12)
if k=='derby':
    registra(-34.88206,-8.06208,'cinema','Cinema São Luiz','Cinema de rua inaugurado em 1952, à beira do Capibaribe.',14); registra(-34.90105,-8.05680,'quartel','Quartel do Derby','Inaugurado em outubro de 1924, onde antes ficava um mercado.',14)
    registra(-34.88454,-8.06052,'estacao','','Rua do Hospício',10); registra(-34.89054,-8.05734,'estacao','','Soledade',10); registra(-34.89885,-8.05670,'estacao','','Derby',10)
if k=='caxanga':
    registra(-34.93773,-8.04056,'igreja1','Igreja da Iputinga','A matriz do bairro, na beira da Caxangá.',14)
    for q in((-34.92200,-8.05000),(-34.92880,-8.04620),(-34.93350,-8.04360),(-34.93930,-8.04040)): registra(*q,'estacao','','Caxangá',10)
if k=='apipucos': registra(-34.93455,-8.02082,'igreja1','Igreja de Nossa Senhora das Dores','No alto da praça, de costas para o açude.',14)
if k=='treze_maio': registra(-34.88257,-8.05871,'direito','Faculdade de Direito do Recife','Palácio de 1912, com cúpula e torre do relógio.',14); registra(-34.88062,-8.05852,'palacio','Assembleia Legislativa','A casa das leis de Pernambuco, na beira do parque.',14); registra(-34.88234,-8.05750,'palacio','Câmara Municipal do Recife','O casarão dos vereadores, ao lado do parque.',14); registra(-34.87941,-8.05790,'palacio','Ginásio Pernambucano','Um dos colégios mais antigos do país.',14)
if k=='rosa_silva': registra(-34.90538,-8.03762,'capela','Capela da Jaqueira','Capela colonial do século XVIII, dentro do parque.',12)
if k=='santo_amaro': registra(-34.8850,-8.0495,'capela14','Capela central','De onde partem as alamedas.',45)
if k=='agamenon': registra(-34.89885,-8.05670,'estacao','','Derby',10); registra(-34.89473,-8.05258,'igreja2','Igreja da Capunga','Templo batista de colunas brancas, perto do Parque Amorim.',14)
MALL=Polygon(); IM=[]; massa=Polygon()
if k=='bairro_novo':
    MALL=shapely.union_all([p for r,g in zip(rb,gb) if 'Patteo' in (nome(r) or '') for p in partes(g)]); IM=[i for i in range(n) if nomes[i]==P['atalho_nome'] and MALL.buffer(1).contains(Point(C[i]))]; IM=list(range(IM[0],IM[-1]+1)); eixo_=LineString(C[IM[0]:IM[-1]+1]); lm_=float(hw[IM].max())+CALC+4.35
    massa=MALL.union(eixo_.buffer(lm_+.9,cap_style='flat')).difference(eixo_.buffer(lm_,cap_style='flat')).difference(corr.buffer(.3)).buffer(0); BA.massa_shopping(m,massa,BASE); BA.shopping(m,C,NR,D,hw,CALC,yt,IM,random.Random(5),'SHOPPING DE CASA CAIADA'); ALTOS.append((MALL,BASE+15.5)); marca('Shopping de Casa Caiada','A pista corta o prédio. O contorno é real; as lojas e o nome são do jogo.',C[IM[len(IM)//2]])
GB=shapely.STRtree(gb)
for e in ESP:
    j=GB.query(Point(e[0]).buffer(e[4]),'intersects'); j=[q for q in j if gb[q].area>120]
    if not j: continue
    j=min(j,key=lambda q:gb[q].distance(Point(e[0]))*4+shapely.distance(cent[q],Point(e[0]))); 
    if d_an[j]<R1+(120 if not VM else 400): especiais[j]=e; e[0]=np.array(cent[j].coords[0])
MARCOS.AZULEJO=.20 if k in('recife_antigo','ilha','pontes','derby') else .08 if k=='travessia' else 0.
finais=[MALL.buffer(.5)] if IM else []; cnt=dict(det=0,med=0,longe=0); LIMD=9 if TR else 22 if VM else 14 if N3 else 26      # nas pistas da 1.3 o detalhe caro fica só no que encosta na calçada
LV=MUNDO.Livre(globals()) if k in MUNDO.LIVRES else None      # mundo aberto: fachada também nas ruas em que a corrida não passa
for j in ordem:
    g=gb[j]; A=g.area; d=d_an[j]
    if A<14 or d>R2 or (d>R1 and A<95) or (d>R1+350 and A<330): continue
    if TR and d>R1 and A<260: continue
    p=max(partes(g),key=lambda q:q.area,default=None)
    if p is None: continue
    p=Polygon(p.exterior)
    c=np.asarray(p.centroid.coords[0]); rg=rgn(rb[j]['id'])
    if MK and MK.fora(p): continue
    if d<R1:
        q=[t for t in partes(p.difference(VAZIO)) if t.area>16]
        if not q: continue
        p=max(q,key=lambda t:t.area)
    if k=='novo_cais' and Polygon(C).buffer(-hw.max()).contains(Point(c)): continue      # o quarteirão das torres novas
    if k=='santo_amaro' and AR_.contains(Point(c)) and j not in especiais: m.no=f'ossuario_{j}'; novas14.ossuario(m,p,BASE); finais.append(p); continue
    if VM and nome(rb[j])=='Ponte Estaiada' or IM and 'Patteo' in (nome(rb[j]) or ''): continue
    if j in especiais:
        e=especiais[j]; t=e[1]; y=float(H(*c)); m.no=f'marco_{t}_{j}'; fr=perto(c); mar_=p.buffer(-.1)
        if e[2] and d<(170 if t in('holiday','caixa','igreja2s','teatro','palacio') else 75): marca(e[2],e[3],c)
        finais.append(p.buffer(.5)); 
        rr=p.minimum_rotated_rectangle
        if t.startswith('igreja'):
            c4=np.asarray(rr.exterior.coords)[:4]; l1,l2=math.hypot(*(c4[1]-c4[0])),math.hypot(*(c4[2]-c4[1])); W=min(l1,l2); Lg=max(l1,l2)
            if rr.area>1.35*p.area or W>19 or W<8 or Lg>45:            # convento/claustro: igreja na ponta voltada à rua, resto em alas
                fr2=np.asarray(shapely.ops.nearest_points(p,Point(fr))[0].coords[0]) if hasattr(shapely,'ops') else fr
                dv=(fr-c)/max(1e-6,math.hypot(*(fr-c))); w,l=13.5,32.; aresta=min(((c4[(i+1)%4]-c4[i]) for i in range(4)),key=lambda v:-abs(v@dv)/math.hypot(*v)); u=aresta/math.hypot(*aresta); u=u if u@dv>0 else -u; v=np.array([-u[1],u[0]]); 
                s=max((np.asarray(p.exterior.coords)-c)@u); top=c+u*(s+.2); ig=Polygon([top+v*w/2,top-v*w/2,top-v*w/2-u*l,top+v*w/2-u*l]); 
                if ig.intersects(VAZIO): sh=ig.intersection(VAZIO).area/w+2; ig=shapely.affinity.translate(ig,*(-u*min(sh,18)))
                ala=p.difference(ig.buffer(.3))
                for q in partes(ala):
                    if q.area>30: m.extrude('fachada',q,y-3,y+7.5,(*cor(BR),.85),tampa=False); telhado(m,q,y+7.5,tel[0],voltas=5)
                alvo=ig; frente=top+u*30
                finais.append(ig.buffer(.6))
            else: alvo=rr; frente=fr
            alvo=afasta(alvo,1.1,3.); igreja(m,alvo,frente,y,H=11.5 if t!='igreja2s' else 14,torres=2 if '2' in t else 1,cp='#f7f3e8' if t!='igreja2s' else '#f3ead2')
        elif t=='capela': BA.capela(m,p,fr,y)
        elif t=='direito': novas14.direito(m,p,y,loc(-34.8820,-8.0583)); ALTOS.append((p,y+17))
        elif t=='capela14': novas14.capela(m,p,y,fr)
        elif t=='neogotica': BA.neogotica(m,p,loc(-34.9193,-8.0346),y)
        elif t=='cinema': BA.cinema(m,p,lambda q:perto(q)-q,y,rg); ALTOS.append((p,y+45))
        elif t=='quartel': BA.quartel(m,p,lambda q:perto(q)-q,y,rg); ALTOS.append((p,y+12))
        elif t=='estacao': BA.estacao(m,p,y,e[3])
        elif t=='malakoff': malakoff(m,p,fr,y)
        elif t=='teatro': teatro(m,afasta(p,3.4),fr,y)
        elif t=='caixa': q_=afasta(Polygon([(c[0]-11.3,c[1]-4),(c[0]+14.4,c[1]-4),(c[0]+14.4,c[1]+4),(c[0]-11.3,c[1]+4)]),1.5,14.); b_=q_.bounds; caixa_dagua(m,np.array([b_[0]+11.3,b_[1]+4]),y); finais.append(q_.buffer(.4))      # no mapa ela encosta na rua: recua até liberar a calçada
        elif t=='holiday': torre(p,y,17,'#ded9cc','#f2efe8',rg,True,True)
        elif t=='riomar':
            marca(e[2],e[3],perto(c)); q=p.simplify(1.); hr_=float(rb[j]['height'] or 24)*.62; m.extrude('reboco',q,y-1,y+hr_,'#efece4',mt='laje'); m.extrude('vidro_escuro',q.buffer(.12,join_style='mitre'),y+.6,y+5.2,'#6f8f99',tampa=False); m.extrude('vidro_escuro',q.buffer(.12,join_style='mitre'),y+hr_-6.5,y+hr_-3.2,'#6f8f99',tampa=False); m.extrude('concreto',q.buffer(.7,join_style='mitre'),y+5.2,y+5.9,'#ffffff',mt='laje',fundo=True)
            for a_,b_ in arestas(q):
                l=math.hypot(*(b_-a_))
                for t_ in np.arange(4,l-2,8): p_=a_+(b_-a_)*t_/l; m.caixa('reboco',(p_[0],y+(hr_+5)/2,p_[1]),(.5,hr_-6,.9),'#d8d3c6',math.atan2(-(b_-a_)[1],(b_-a_)[0]))
            i_=q.buffer(-14)
            for q_ in partes(i_)[:1]: m.extrude('reboco',q_,y+hr_,y+hr_+5,'#e4dfd2',mt='laje')
        elif t=='palacio':
            for a_,b_ in arestas(p.simplify(.8)):
                l=math.hypot(*(b_-a_)); 
                if l>.3:
                    with na_aresta(m,a_,b_,y+.2): fachada(m,l,11.5,2,'ecletico','#f3efe4','#ffffff','#3a5f7d',rg,-1.2)
            telhado(m,p,y+11.7,'#8f8f8b',.3,.3)
        cnt['det']+=1; continue
    finais.append(p) if d<R1 else None
    cs14=novas14.caso(k,*inv(*c))
    if cs14 and len(cs14)!=6: m.no=f'marco_{cs14[0]}_{j}'; ALTOS.append((p,BASE+novas14.especial(m,cs14,p,BASE,rg))); cnt['det']+=1; continue
    est,nf,Hh,cp,cd,rf=cs14 or real(rb[j],zona(c,A,d,rg)); en_=MK.encosta(c) if MK else None; nf,Hh=(1,min(Hh,3.3)) if en_ is not None and en_<75 else (nf,Hh); ALTOS.append((p,float(H(*c))+Hh)) if d<220 else None
    ps=p.simplify(.35 if d<40 else .9); ps=ps if ps.geom_type=='Polygon' and ps.is_valid and len(ps.exterior.coords)>3 else p
    cs=np.asarray(ps.exterior.coords)[:,:2]; hs=H(cs[:,0],cs[:,1]); y=float(hs.mean()); yb_=float(hs.min())-.6
    if RE and agua.contains(cent[j]): yb_=-3.
    cx,cz=int(c[0]//(130 if d<60 else 260)),int(c[1]//(130 if d<60 else 260))
    if d>R1:
        m.no=f'longe_{int(c[0]//600)}_{int(c[1]//600)}'; q=p.simplify(1.8); q=q if q.geom_type=='Polygon' and len(q.exterior.coords)>3 else p
        m.extrude('fachada',q,yb_,y+Hh,(*cor(cp),{'colonial':.85,'ecletico':.75,'centro':.25,'torre':.45}[est]),mt='telha_longe' if rf=='telha' else 'laje_longe'); cnt['longe']+=1; continue
    m.no=f'predio_{cx}_{cz}'
    lim=LIMD
    if est=='torre': torre(ps,y,nf,cp,cd,rg,d<(48 if N3 else 75)); cnt['det']+=1; continue
    # aresta que olha para a rua define o nível do térreo
    E_=arestas(ps); melhor=[]
    for a_,b_ in E_:
        l=math.hypot(*(b_-a_)); mi=(a_+b_)/2; nrm=np.array([-(b_-a_)[1],(b_-a_)[0]])/l; dd,ii=tr.query(mi); vi=C[ii]-mi; nrm=np.array([ (b_-a_)[1], -(b_-a_)[0]])/l
        ex=np.array([(b_-a_)[0]/l,0,(b_-a_)[1]/l]); ez=np.cross(ex,[0,1,0]); fc=(ez[0]*vi[0]+ez[2]*vi[1])/max(dd,1e-6); melhor.append((dd-hw[ii]-CALC,fc,l,mi))
    frente=[(dd,mi) for dd,fc,l,mi in melhor if fc>.45 and dd<lim and l>1.2]
    if frente: mi=min(frente,key=lambda q:q[0])[1]; y=float(H(*mi))+.14
    por=rg.choice(POR); usou=False
    if not frente and LV: LV.paredes(m,m.no,ps,E_,yb_,y,Hh,nf,est,cp,cd,por,rb[j]['id']); cnt['med']+=1
    elif not frente:
        m.extrude('fachada',ps,yb_,y+Hh,(*cor(cp),{'colonial':.85,'ecletico':.75,'centro':.25}[est]),tampa=False); cnt['med']+=1
    else:
        cnt['det']+=1
        for (a_,b_),(dd,fc,l,mi) in zip(E_,melhor):
            if fc>.0 and dd<lim+8 and l>.4:
                with na_aresta(m,a_,b_,y): fachada(m,l,Hh,nf,est,cp,cd,por,rg,yb_-y,det=dd<(6 if TR or N3 else 14))
            elif LV: LV.paredes(m,m.no,ps,[(a_,b_)],yb_,y,Hh,nf,est,cp,cd,por,rb[j]['id'])
            else: m.quad('fachada',(a_[0],yb_,a_[1]),(b_[0],yb_,b_[1]),(b_[0],y+Hh,b_[1]),(a_[0],y+Hh,a_[1]),(*cor(cp),{'colonial':.85,'ecletico':.75,'centro':.25}[est]),[(0,0),(l,0),(l,-(y+Hh-yb_)),(0,-(y+Hh-yb_))])
    if rf=='telha': telhado(m,ps,y+Hh,rg.choice(tel),.5 if est=='colonial' else .12 if frente and est=='ecletico' else .35)
    else:
        m.extrude('concreto',ps,y+Hh,y+Hh+.55,cd,mt='laje'); 
        if rg.random()<.6 and ps.area>40: q=ps.representative_point(); caixa_agua_azul(q,y+Hh+.5)
print(k,'prédios',cnt,round(time.time()-T0),'s',flush=True)
if k=='novo_cais': novas14.cais_antes(globals(),torre)
for q in CSS: q.ergue()
if MK: MK.ergue()
if LS: LSE.placas_de_rampa(globals())
F=STRtree(finais); 
def livre(p,r): return len(F.query(Point(p),'dwithin',r))==0
# ---- barreiras, público, postes ----
publico=[]; rr=random.Random(7); CB=['#e4262c','#ffc713','#1f64d6','#1fa34a','#f26a1b']
bar=np.zeros((n,2),int)
for i in range(n):
    for q,s in enumerate((-1,1)): bar[i,q]=0 if naponte[i] else int(livre(C[i]+NR[i]*s*(hw[i]+CALC+.4),.55))
for q in(0,1):
    for i in range(1,n-1):
        if bar[i-1,q] and bar[i+1,q]: bar[i,q]=1
for q,s in enumerate((-1,1)):
    for i in range(fim):
        b_=(i+1)%n
        if VM or not(bar[i,q] or bar[b_,q]) or naponte[i]: continue
        la_=lambda j:s*(hw[j]+CALC-.18); A=C[i]+NR[i]*la_(i); B=C[b_]+NR[b_]*la_(b_); an=math.atan2(-(B-A)[1],(B-A)[0]); l=math.hypot(*(B-A)); y0,y1=yt[i]+.17,yt[b_]+.17; m.no=f'barreira_{i//48}'
        if k=='santo_amaro':      # no cemitério, só um murinho caiado
            c_=(A+B)/2; m.caixa('parede_nova',(c_[0],(y0+y1)/2+.3,c_[1]),(l+.06,.6,.24),'#f4f0e6',an,faces='YzZ'); continue
        h=.95; u0,u1=i*2/12,(i*2+2)/12; c_=(1,1,1,1)
        for inv_ in(0,1):
            e_=np.array([(B-A)[1],0,-(B-A)[0]])/l*.05*(1 if inv_ else -1); q4=[(A[0]+e_[0],y0+.12,A[1]+e_[2]),(B[0]+e_[0],y1+.12,B[1]+e_[2]),(B[0]+e_[0],y1+h,B[1]+e_[2]),(A[0]+e_[0],y0+h,A[1]+e_[2])]; uv=[(u0,1),(u1,1),(u1,0),(u0,0)]
            if not inv_: q4=[q4[1],q4[0],q4[3],q4[2]]; uv=[(1-u1,1),(1-u0,1),(1-u0,0),(1-u1,0)]
            v=np.cross(np.subtract(q4[1],q4[0]),np.subtract(q4[3],q4[0])); m.quad('faixa',*q4,c_,uv)
        m.tubo('ferro',[(A[0],y0+h,A[1]),(B[0],y1+h,B[1])],.045,'#d7dbe0',6,False); m.tubo('ferro',[(A[0],y0-.1,A[1]),(A[0],y0+h,A[1])],.04,'#d7dbe0',6,False)
        for _ in range(0 if k=='santo_amaro' else 3 if (not TR and (i%(120 if BV else 105 if N3 else 60)<34)) or (TR and i%200<30) else 0):
            p=A+(B-A)*rr.random()+NR[i]*s*rr.uniform(.6,2.6)
            if livre(p,.45) and terra.contains(Point(p)): publico.append([round(float(p[0]),2),round(float(H(*p)) if not RE else BASE,2)+.08,round(float(p[1]),2),round(math.atan2(*( -NR[i]*s)),2)])
inst2=[]
passo=13; jatem=[(q[1],q[2]) for q in inst if q[0].startswith('poste')] if CSS else []
for i in range(6,n-6,passo):
    s=1 if (i//passo)%2 else -1; p=C[i]+NR[i]*s*(hw[i]+CALC+(-.45))
    if any(math.hypot(a-p[0],b-p[1])<17 for a,b in jatem): continue      # a tabela já tem o poste de verdade ali
    if VM:
        if i%2==0 and not aberto[i]: p=C[i]-NR[i]*(hw[i]+.28); inst+=[['poste',float(p[0]),float(p[1]),float(yt[i]+.8),1,math.atan2(-NR[i][1]*q_,NR[i][0]*q_)] for q_ in(1,-1)]
        continue
    if i in IM: continue
    if not naponte[i]: inst.append(['poste_colonial' if (OL or (RE and par[i]>.5)) else 'poste',float(p[0]),float(p[1]),float(yt[i]+.16),1,math.atan2(-NR[i][1]*-s,NR[i][0]*-s)])
# ---- árvores reais do OSM ----
arv=[]; pts=[]
for r,g in zip(rl,gl):
    if r['class']=='tree' and g.geom_type=='Point': pts.append((g.x,g.y,nome(r)))
    if r['class']=='tree_row' and g.geom_type=='LineString':
        for t in np.arange(0,g.length,8): q=g.interpolate(t); pts.append((q.x,q.y,None))
for g in partes(GR):
    if g.area>150:
        a,b,c_,d_=g.bounds; q=int(min(g.area/(75 if OL else 140),400))
        for _ in range(q):
            p=(rr.uniform(a,c_),rr.uniform(b,d_)); 
            if g.contains(Point(p)): pts.append((*p,'mata'))
if OL:
    for _ in range(2600):
        p=(rr.uniform(*np.array(reg.bounds)[[0,2]]),rr.uniform(*np.array(reg.bounds)[[1,3]]))
        if CH.contains(Point(p)): pts.append((*p,'mata'))
if BV:
    for i in range(0,n,4):
        if 'Boa Viagem' in nomes[i] or 'Beira Mar' in nomes[i]:
            for _ in range(2):
                p=C[i]+NR[i]*(-1)*rr.uniform(hw[i]+(5 if PRAIA else 3.4),hw[i]+(22 if PRAIA else 12))*(1 if D[i][1]>0 else -1); 
                if terra_s.contains(Point(p)): pts.append((*p,'coco'))
if VM:      # manguezal: árvores de raiz-escora perto da pista, dossel contínuo ao fundo
    LMt=shapely.union_all([terra,longe,lg]).intersection(molhado); LMp=LMt.intersection(shapely.union_all([anel,UL]).buffer(78)).difference(corrT.buffer(3.2)); shapely.prepare(LMp); na=0
    a,b,c_,d_=LMp.bounds; passo_=3.9; gx,gz=np.meshgrid(np.arange(a,c_,passo_),np.arange(b,d_,passo_)); jr=np.random.default_rng(12); gx=gx.ravel()+jr.uniform(-1.7,1.7,gx.size); gz=gz.ravel()+jr.uniform(-1.7,1.7,gz.size); ok=shapely.contains_xy(LMp,gx,gz); gx,gz=gx[ok],gz[ok]; dd=np.minimum(tr.query(np.c_[gx,gz])[0],trL.query(np.c_[gx,gz])[0]); ok=jr.random(len(gx))<np.where(dd<34,.95,.42); hs_=H(gx,gz)
    for x,z,h_ in zip(gx[ok],gz[ok],hs_[ok]):
        inst.append(['mangue_a' if jr.random()<.55 else 'mangue_b',float(x),float(z),float(h_)-.1,float(jr.uniform(.72,1.25)),float(jr.uniform(0,6.28))]); na+=1
    G_=7.; bx=LMt.bounds; X_,Z_=np.meshgrid(np.arange(bx[0]-14,bx[2]+14,G_),np.arange(bx[1]-14,bx[3]+14,G_)); im=Image.new('L',(X_.shape[1],X_.shape[0]),0); dr=ImageDraw.Draw(im)
    for q in partes(LMt):
        dr.polygon([((a_-bx[0]+14)/G_,(b_-bx[1]+14)/G_) for a_,b_,*_ in q.exterior.coords],fill=255)
        for h_ in q.interiors: dr.polygon([((a_-bx[0]+14)/G_,(b_-bx[1]+14)/G_) for a_,b_,*_ in h_.coords],fill=0)
    mk_=gaussian_filter(np.asarray(im)/255.,.55); dd=np.minimum(tr.query(np.c_[X_.ravel(),Z_.ravel()])[0],trL.query(np.c_[X_.ravel(),Z_.ravel()])[0]).reshape(X_.shape); rz=gaussian_filter(jr.normal(size=X_.shape),1.)*2.4+gaussian_filter(jr.normal(size=X_.shape),4)*9; XX=X_+jr.uniform(-1.8,1.8,X_.shape); ZZ=Z_+jr.uniform(-1.8,1.8,X_.shape)
    f_=sm(.30,.85,mk_)*sm(54,72,dd); YY=-1.+f_*(6.6+np.clip(rz,-2,2.6)); tom=np.clip(.85+gaussian_filter(jr.normal(size=X_.shape),1.2)*.5+(YY-5)*.05,.5,1.25); K=np.stack([tom*.82,tom*.98,tom*.72,np.ones_like(tom)],-1)
    for a_ in range(0,X_.shape[0]-1,32):
        for b_ in range(0,X_.shape[1]-1,32):
            s1,s2=slice(a_,a_+33),slice(b_,b_+33)
            if YY[s1,s2].max()<.4: continue
            m.no=f'dossel_{a_}_{b_}'; P_g=np.stack([XX[s1,s2],YY[s1,s2],ZZ[s1,s2]],-1); m.grade('mata',P_g,K[s1,s2],np.stack([XX[s1,s2],ZZ[s1,s2]],-1)*1.,inv=True)
    print('mangue',na,'árvores',flush=True)
tr_ok=(corrT if VM else corr).buffer(1.3); shapely.prepare(tr_ok); usados=[]
visao=[]   # corredor sem árvores entre a pista e cada marco, para ele ser visto de quem corre
for j,e in especiais.items():
    d_,i_=tr.query(e[0]); 
    if d_<150: visao.append(shapely.MultiPoint([C[(i_+q)%n if fechado else min(max(i_+q,0),n-1)] for q in(-32,-14,0,6)]+[tuple(q) for q in np.asarray(gb[j].minimum_rotated_rectangle.exterior.coords)[:4]]).convex_hull.buffer(2))
visao=shapely.union_all(visao+([MK.visao] if MK else [])); shapely.prepare(visao)
if k in('universitaria','agamenon','caxanga'):      # arborização das calçadas e, no campus, dos gramados
    pts=list(pts); ra_=random.Random(41)
    for i in range(0,n,9 if k=='universitaria' else 13):
        if naponte[i]: continue
        for q in(1,-1):
            if ra_.random()<(.25 if k=='universitaria' else .5): continue
            c_=C[i]+NR[i]*q*(hw[i]+CALC+ra_.uniform(2.6,5.0)); 
            if not ruas.contains(Point(c_)): pts.append((c_[0],c_[1],''))
    if k=='universitaria':
        a0,b0,a1,b1=Polygon(C).buffer(60).bounds; gr_=GR.buffer(-3); shapely.prepare(gr_)
        for _ in range(2600):
            c_=(ra_.uniform(a0,a1),ra_.uniform(b0,b1))
            if gr_.contains(Point(c_)) and tr.query(c_)[0]<150: pts.append((c_[0],c_[1],''))
for x,z,nn in pts:
    p=Point(x,z)
    if not reg.contains(p) or tr_ok.contains(p) or not livre((x,z),1.2 if nn!='mata' else 2) or agua.contains(p): continue
    if nn=='mata' and (ruas.contains(p)): continue
    if nn!='Baobá' and visao.contains(p) or MK and MK.praca.contains(p): continue
    d=float(tr.query((x,z))[0]); lo,la=inv(x,z)
    if BV: t='coqueiro' if k=='teimosa' or nn=='coco' or lo>-34.8935-(abs(la)-8.118)*.5 or rr.random()<.35 else 'arvore'
    elif OL: t=rr.choice(['arvore','arvore','mangueira','coqueiro','coqueiro'])
    elif RE and -34.8792<lo<-34.8764 and -8.0615<la<-8.0594: t=rr.choice(['imperial','imperial','arvore'])
    else: t=rr.choice(['arvore','arvore','mangueira','coqueiro'])
    if nn=='Baobá': t='baoba'; marca('Baobá','Árvore africana centenária, tombada na cidade.',(x,z)) if d<60 else None
    inst.append([t,x,z,float(H(x,z)),rr.uniform(.8,1.25),rr.uniform(0,6.28)])
if MK: MK.mata()
# ---- cenografia de cada pista ----
def P_(s): return int(round(s/2))%n if fechado else min(max(int(round(s/2)),0),n-1)
def fio(i,h,estilo,sag=.9):
    A=C[i]-NR[i]*(hw[i]+CALC-.1); B=C[i]+NR[i]*(hw[i]+CALC-.1); N_=26; m.no=f'enfeite_{i//48}'; w=2*(hw[i]+CALC)
    p=[(A+(B-A)*t,yt[i]+h-sag*4*t*(1-t)) for t in np.linspace(0,1,N_+1)]; m.tubo('ferro',[(q[0],y,q[1]) for q,y in p],.018,'#333333',4,False)
    for s in(0,-1): q=p[s][0]; m.tubo('madeira',[(q[0],yt[i],q[1]),(q[0],yt[i]+h+.15,q[1])],.07,'#f3ead6',8)
    if estilo=='fitas':
        for a_ in range(N_):
            (q0,y0),(q1,y1)=p[a_],p[a_+1]; c_=CB[(a_+i)%5]; lo_=.62; mid=(q0+q1)/2+D[i]*rr.uniform(-.12,.12); m.tris('bandeirinha',np.array([[(q0[0],y0,q0[1]),(mid[0],(y0+y1)/2-lo_,mid[1]),(q1[0],y1,q1[1])]]),c_,[[(0,0),(.5,1),(1,0)]])
    else:
        for a_ in range(3,N_-1,5):
            q,y=p[a_]; 
            with m.com(rotY(rr.random()*6)@rotX(rr.uniform(-.25,.25)),(q[0],y-.85,q[1])): sombrinha(m,.62)
FEST={'ladeira_se':('São Bento','Bernardo','Ladeira da Sé'),'santo_amaro':(),'rosa_silva':(),'novo_cais':(),'treze_maio':('Hospício','Princesa Isabel'),'ilha':('Apolo','Barbosa','Brum'),'recife_antigo':('Bom Jesus','Marquês','Barbosa','São Jorge','Vital'),'pontes':('Guararapes','Bom Jesus','Barbosa','Marquês','Primeiro'),'olinda':('Amparo','Prudente','Bispo','Saldanha','Francisco'),'boa_viagem':(),'travessia':('Bispo','Francisco','Liberdade','Militar'),'via_mangue':(),'jaqueira':('Tito Rosas','Malaquias'),'casa_forte':('Casa Forte','Jerônimo','Poço','Araguaya','Bittencourt'),'derby':('Aurora','Derby'),'bairro_novo':('Tertuliano','Lundgren'),'caxanga':('Maurício de Nassau',),'universitaria':(),'apipucos':('Mandacaru','Apipucos'),'teimosa':('Badejo','Golfinho','Delfim','Dagoberto','Oficinas'),'agamenon':()}[k]
for i in range(8,n-8,9 if not TR else 12):
    if any(q in nomes[i] for q in FEST) and not naponte[i]: fio(i,6.6,'sombrinhas' if 'Bom Jesus' in nomes[i] or ('Amparo' in nomes[i] and i%2) else 'fitas')
def portico(i,txt,cores,xadrez=True):
    ex=np.array([NR[i][0],0,NR[i][1]]); ez=np.array([-D[i][0],0,-D[i][1]]); w=hw[i]+(CE+CD)/2-(.35 if not VM else .15); m.no=f'portico_{i}'; o_=C[i]+NR[i]*(CD-CE)/2
    with m.com(np.c_[ex,[0,1,0],ez],(o_[0],yt[i],o_[1])):
        for s in(-1,1):
            for q in range(6): m.torno('tecido_pop',[(.42,0),(.5,.1),(.5,1.05),(.42,1.15)],(s*w,q*1.15,0),CB[q%5],18)
        m.caixa('plastico',(0,7.5,0),(2*w+1.6,1.7,.9),cores[0]); m.caixa('plastico',(0,6.6,0),(2*w+1.8,.18,1.1),cores[1]); m.caixa('plastico',(0,8.4,0),(2*w+1.8,.18,1.1),cores[1])
        for s,rt in((1,0),(-1,math.pi)):
            with m.com(rotY(rt),(0,0,0)):
                with m.com(np.eye(3),(0,7.02,.5)): texto(m,'emissivo_letra',txt,.95,.12,'#ffffff')
        for s in(-1,1):
            with m.com(np.eye(3),(s*w,8.6,0)): sombrinha(m,1.1)
        if xadrez:
            N_=int(2*hw[i]/.55)
            for a_ in range(N_):
                for b_ in range(3): x=-hw[i]-(CD-CE)/2+(a_+.5)*2*hw[i]/N_; m.quad('tinta',(x-hw[i]/N_,.062,b_*.55+.27-.8),(x+hw[i]/N_,.062,b_*.55+.27-.8),(x+hw[i]/N_,.062,b_*.55-.28-.8),(x-hw[i]/N_,.062,b_*.55-.28-.8),'#f4f4f4' if (a_+b_)%2 else '#141414')
S0=0 if fechado else 30.; SF=S0 if fechado else L-60
portico(P_(S0),'LARGADA' if not fechado else P['nome'].upper(),['#1d4fb8','#ffd21a'])
if not fechado: portico(P_(SF),'CHEGADA',['#c8202b','#ffd21a'])
rng=random.Random(3)
def placa_letras(txt,c,y,olha,h,cores):
    d=olha-c; an=math.atan2(d[0],d[1]); m.no='letreiro_'+txt
    with m.com(rotY(an),(c[0],y,c[1])): w=texto(m,'plastico',txt,h,h*.28,cores); m.caixa('concreto',(0,-.2,0),(w+1.2,.5,h*.6),'#e8e4da')
CORES_LETRA=['#e4262c','#ffc713','#1fa34a','#1f64d6','#f26a1b','#8e2fc4']
def letreiro(txt,s0,tam=2.0,recuo=3.0):
    """letras de praça no primeiro canto livre a partir de s0 metros"""
    for t_ in(tam,tam*.8,tam*.6):
        mt=len(txt)*t_*.40+.7      # meia largura do letreiro, que fica de frente para quem vem
        for s_ in range(0,int(L),6):
            i=P_(s0+s_)
            for q in(1,-1):
                c_=C[i]+NR[i]*q*(hw[i]+CALC+max(recuo,mt+.6))
                if not naponte[i] and terra.contains(Point(c_)) and livre(c_,mt+.3) and ruas.distance(Point(c_))>1 and tr.query(c_)[0]>hw[i]+mt: placa_letras(txt,c_,float(H(*c_))+.4,C[i-14],t_,CORES_LETRA); return
    print('letreiro sem lugar',txt)
if RE and not NB or TR:
    y=BASE; tc=loc(-34.86945,-8.06458) if False else loc(-34.86985,-8.06330)
    mole=shapely.ops.nearest_points(terra.union(longe).difference(box(-1e5,-1e5,loc(-34.8703,0)[0],1e5)),Point(tc))[0]; tc=np.array(mole.coords[0])+np.array([6,0]); rg2=copy.deepcopy(rng)
    for lv_,rg_ in((False,rng),(True,rg2)):      # a versão leve (celular) usa os mesmos sorteios
        m.no='marco_cristal'+'_leve'*lv_; torre_cristal(m,tc,BASE,lv_); molhe(m,longe.union(terra),terra,BASE,lv_)
        for q in range(16):
            p=tc+np.array([rg_.uniform(-3,5),(q-8)*6.5+rg_.uniform(-2,2)])
            if abs(p[1]-tc[1])>5 and longe.union(terra).contains(Point(p)): escultura(m,p,BASE,rg_,lv_)
    mz=loc(-34.87095,-8.06325); i=tr.query(mz)[1]; marca('Marco Zero','Praça Rio Branco: daqui se medem as distâncias de Pernambuco.',C[i]); marca('Parque das Esculturas','Obras de Francisco Brennand sobre os arrecifes.',C[(i+22)%n])
    s=np.sign((mz-C[i])@NR[i]); cz_=C[i]+NR[i]*s*(hw[i]+CALC+13); m.no='marco_zero'   # rosa dos ventos no piso
    for q,(r_,c_) in enumerate(((11,'#e9dfc8'),(10.6,'#23507f'),(9.8,'#f3ecd9'),(4.2,'#c43a2d'),(3.7,'#f3ecd9'))): m.chapa('piso_marco',Point(cz_).buffer(r_,quad_segs=20),BASE+.2+q*.012,c_)
    for a_ in range(16):
        t=a_*math.pi/8; r_=9.4 if a_%4==0 else 7.5 if a_%2==0 else 5.4; u=np.array([math.sin(t),-math.cos(t)]); v=np.array([-u[1],u[0]])
        for sg,c_ in((1,'#1c3f6e' if a_%2==0 else '#c9962e'),(-1,'#e0a63a' if a_%2==0 else '#7d2a20')): m.chapa('piso_marco',Polygon([cz_,cz_+v*sg*1.0+u*1.6,cz_+u*r_]).buffer(0),BASE+.27+.004*(a_%4),c_)
    m.torno('pedra',[(.9,0),(.9,.25),(.55,.35),(.5,1.5),(.7,1.6),(0,1.7)],(cz_[0],BASE+.28,cz_[1]),'#cdbf9f',20)
    letreiro('RECIFE',i*2+18,2.3)
    for t in(('Paço do Frevo','Museu dedicado ao frevo, patrimônio da humanidade.',-34.8717,-8.0614),('Rua do Bom Jesus','Abrigou a Kahal Zur Israel, primeira sinagoga das Américas.',-34.87135,-8.06205),('Cais do Sertão','Museu do sertão nordestino e de Luiz Gonzaga.',-34.87005,-8.0600),('Forte do Brum','Forte do século XVII que guardava a entrada do porto.',-34.8712,-8.0540)):
        q=loc(t[2],t[3]); 
        if tr.query(q)[0]<70: marca(t[0],t[1],q)
if k=='pontes':
    for nm_ in('Ponte Duarte Coelho','Ponte Conde Maurício de Nassau','Ponte Buarque de Macedo','Ponte Princesa Isabel'):
        I=[i for i in range(n) if nomes[i]==nm_]; mi=I[len(I)//2]
        if 'Duarte' in nm_: m.no='marco_galo'; galo(m,C[mi],yt[mi]+.1,D[mi],2*hw[mi]); marca('Galo gigante','No Carnaval, a escultura do Galo toma conta da Ponte Duarte Coelho.',C[mi])
        elif 'Nassau' in nm_:
            for q in(I[3],I[-4]): m.no=f'marco_portal_{q}'; portal_nassau(m,C[q],yt[q]+.1,D[q],2*hw[q])
            marca('Ponte Maurício de Nassau','Fica no lugar da ponte aberta em 1644 pelos holandeses.',C[mi])
    marca('Rua da Aurora','Casario colorido voltado para o nascer do sol, à beira do Capibaribe.',C[4])
    q=loc(-34.8813,-8.06205); marca('Cinema São Luiz','Cinema de rua inaugurado em 1952.',q)
    I=[i for i in range(n) if 'Aurora' in nomes[i]]; i=I[len(I)*3//4]; s=1 if agua.distance(Point(C[i]+NR[i]*14))<agua.distance(Point(C[i]-NR[i]*14)) else -1; p=C[i]+NR[i]*s*(hw[i]+CALC+3.2); m.no='marco_caranguejo'; caranguejo_mon(m,p,BASE,math.atan2(*(C[i]-p)),1.6)
if OL or TR:
    q=loc(-34.8493,-8.0108); m.no='marco_farol'; farol(m,q,float(H(*q))-.5)
    for t in(('Rua do Amparo','Ateliês, museus e casario colonial porta com porta.',-34.8534,-8.0128),('Quatro Cantos','O encontro de ladeiras mais disputado do Carnaval.',-34.85285,-8.0142),('Alto da Sé','Mirante com vista para o mar e para o Recife.',-34.8506,-8.0133),('Casa dos Bonecos Gigantes','Lar dos bonecos que desfilam pelas ladeiras.',-34.85091,-8.01287)):
        q=loc(t[2],t[3]); 
        if tr.query(q)[0]<50: marca(t[0],t[1],q)
    if OL:
        letreiro('OLINDA',L-70,2.3)
if k=='bairro_novo':
    I=[i for i in range(n) if 'Beira Mar' in nomes[i]]; marca('Orla de Olinda','Bairro Novo e Casa Caiada de frente para o mar.',C[I[len(I)//3]])
    for j,i in enumerate(I[::3]):
        s=1 if NR[i][0]>0 else -1; w=hw[i]+CALC
        for _ in range(2):
            p=C[i]+NR[i]*s*rr.uniform(w+3,w+34)+D[i]*rr.uniform(-3,3)
            if praia.contains(Point(p)): inst.append(['guarda_sol',float(p[0]),float(p[1]),float(H(*p)),1,rr.uniform(0,6.28)])
        if j%13==4:
            p=C[i]+NR[i]*s*(w+4)
            if terra.contains(Point(p)): inst.append(['quiosque',float(p[0]),float(p[1]),float(H(*p)),1,math.atan2(-NR[i][1]*-s,NR[i][0]*-s)])
    letreiro('BAIRRO NOVO',I[len(I)//4]*2,2.0)
if k=='derby':
    marca('Avenida Conde da Boa Vista','A avenida do comércio e dos ônibus, da Aurora ao Derby.',C[P_(900)]); marca('Praça do Derby','Jardim histórico, com o coreto e o lago.',loc(-34.8991,-8.0567))
    g=max([q for q in pega('infrastructure',reg)[1][[nome(r)=='Passarela Shopping Boa Vista' for r in pega('infrastructure',reg)[0]]]],key=lambda q:q.length); c_=np.asarray(g.coords)[:,:2] if g.geom_type=='LineString' else np.asarray(g.minimum_rotated_rectangle.exterior.coords)[[0,2]]; c0=c_.mean(0); i=int(tr.query(c0)[1]); m.no='marco_passarela'; BA.passarela(m,C[i]-NR[i]*(hw[i]+CALC+7),C[i]+NR[i]*(hw[i]+CALC+7),BASE)
if k=='casa_forte':
    marca('Praça de Casa Forte','Jardim público projetado por Roberto Burle Marx.',loc(-34.9193,-8.0345)); marca('Poço da Panela','Casario antigo à beira do Capibaribe.',loc(-34.9252,-8.0372))
    for r,g in zip(rw,gw):      # vitórias-régias nos tanques da praça
        if 'Vitória Régia' in (nome(r) or ''):
            for q in partes(g):
                a,b,c_,d_=q.bounds; m.no='vitorias_regias'
                for _ in range(int(min(60,q.area/9))):
                    p=Point(rr.uniform(a,c_),rr.uniform(b,d_)); u=rr.uniform(.5,1.0)
                    if q.buffer(-u).contains(p): m.torno('plastico',[(0,.0),(u,.0),(u*1.02,.12)],(p.x,.06,p.y),rr.choice(['#4f8f3f','#5f9f4a','#3f7f3a']),14)
if k=='jaqueira': marca('Parque da Jaqueira','O parque de sete hectares onde a Zona Norte caminha e corre.',loc(-34.9048,-8.0369)); marca('Parque da Tamarineira','Área verde do antigo hospital, com árvores centenárias.',loc(-34.9022,-8.0340)); marca('Beira do Capibaribe','A Avenida Rui Barbosa corre junto do rio.',C[P_(150)])
if k=='caxanga':
    marca('Avenida Caxangá','Quase seis quilômetros em linha reta, a avenida mais conhecida da Zona Oeste.',C[P_(700)]); marca('Parque de Exposições do Cordeiro','Todo ano vira a feira de animais mais antiga da cidade.',loc(-34.9251,-8.0447)); marca('Hospital Getúlio Vargas','No começo da avenida, no Cordeiro.',loc(-34.9224,-8.0515)); marca('Canal do Cavouco','Nasce no campus da universidade e cruza a Caxangá.',loc(-34.9309,-8.0450)); marca('Viaduto da Caxangá','A BR-101 passa por cima da avenida.',loc(-34.9420,-8.0389)); letreiro('CAXANGÁ',300)
    VD_=shapely.union_all(BA.viaduto(globals(),('Viaduto da Caxangá','Rodovia Governador Mário Covas'),loc(-34.9420,-8.0389))); shapely.prepare(VD_); inst=[q for q in inst if not VD_.contains(Point(q[1],q[2]))]; F=STRtree(finais)
if k=='universitaria':
    marca('Universidade Federal de Pernambuco','O campus é uma cidade dentro da cidade, com lago, riacho e mata.',loc(-34.9507,-8.0520)); marca('Hospital das Clínicas','A torre que se vê do campus inteiro.',loc(-34.94624,-8.04748)); marca('Lago do Cavouco','Espelho d’água entre as árvores do campus.',loc(-34.9526,-8.0477)); marca('Centro de Artes e Comunicação','Onde se estuda música, teatro, dança e cinema.',loc(-34.95408,-8.05119)); letreiro('CAMPUS',260)
if k=='apipucos':
    marca('Açude de Apipucos','A pista atravessa a água pela ponte.',C[(runs[0][0]+runs[0][1])//2] if runs else C[60]); marca('Parque da Macaxeira','No lugar da antiga fábrica de tecidos.',loc(-34.9323,-8.0155)); marca('Alto do Mandacaru','As casas sobem o morro dos dois lados da rua.',loc(-34.9282,-8.0220)); letreiro('APIPUCOS',L-230)
if k=='teimosa':
    I=[i for i in range(n) if 'Formosa' in nomes[i]]; marca('Orla de Brasília Teimosa','O bairro que resistiu e ficou de frente para o mar.',C[I[len(I)//2]]); marca('Buraco da Véia','A piscina natural preferida de quem mora aqui.',loc(-34.8766,-8.0800)); marca('Colônia dos pescadores','As jangadas saem daqui antes do sol.',loc(-34.8808,-8.0890))
    for j,i in enumerate(I[::3]):
        s=1 if NR[i][0]>0 else -1; w=hw[i]+CALC
        for _ in range(2):
            p=C[i]+NR[i]*s*rr.uniform(w+3,w+22)+D[i]*rr.uniform(-3,3)
            if (praia.buffer(12).contains(Point(p)) or mar_s.distance(Point(p))<14) and not mar_s.contains(Point(p)) and livre(p,2): inst.append(['guarda_sol',float(p[0]),float(p[1]),float(H(*p)),1,rr.uniform(0,6.28)])
        if j%12==4:
            p=C[i]+NR[i]*s*(w+4)
            if terra.contains(Point(p)) and livre(p,3): inst.append(['quiosque',float(p[0]),float(p[1]),float(H(*p)),1,math.atan2(-NR[i][1]*-s,NR[i][0]*-s)])
        if j%20==9: p=C[i]+NR[i]*s*(w+1.4); inst.append(['placa_tubarao',float(p[0]),float(p[1]),float(H(*p)),1,math.atan2(-D[i][0],-D[i][1])])
    letreiro('TEIMOSA',60,2.0,2.6)
if k=='agamenon':
    marca('Avenida Agamenon Magalhães','A avenida corre dos dois lados do canal Derby–Tacaruna.',C[P_(500)]); marca('Praça do Derby','Jardim histórico, com o coreto e o lago.',loc(-34.8991,-8.0567)); marca('Hospital da Restauração','O maior pronto-socorro da cidade.',loc(-34.8978,-8.0537)); marca('Parque Amorim','A praça que liga o canal à Boa Vista.',loc(-34.8950,-8.0520)); marca('Viaduto João de Barros','Onde a avenida se despede e volta pelo outro lado.',loc(-34.8900,-8.0451)); letreiro('AGAMENON',120)
if k=='santo_amaro': novas14.cemiterio(globals(),AR_,CAM_,ALA)
if k=='novo_cais':
    marca('Cais José Estelita','A orla da Bacia do Pina, entre o Centro e Boa Viagem.',C[P_(260)]); marca('Galpões do pátio','Os velhos armazéns, restaurados, na beira da avenida.',C[P_(170)]); novas14.cais_depois(globals()); novas14.arvoredo(globals(),GR,12.5,48,['coqueiro','arvore','imperial','coqueiro','arvore'],16,(.75,1.1),160)
if k=='treze_maio': novas14.gradil_parque(globals(),AR_); novas14.arvoredo(globals(),AR_,8.6,75,['mangueira','arvore','mangueira','arvore','imperial'],13); marca('Parque 13 de Maio','O parque mais antigo do Centro, com alamedas e árvores enormes.',loc(-34.8815,-8.0578)); letreiro('13 DE MAIO',40,1.8)
if k in('jaqueira','casa_forte','universitaria','apipucos'): novas14.arvoredo(globals(),GR,8.4,60,['mangueira','arvore','mangueira','arvore'],15,(.85,1.3),420)
if k in('rosa_silva','treze_maio','ilha','jaqueira','casa_forte','derby','bairro_novo'): novas14.arborizada(globals())
if k=='rosa_silva': novas14.arvoredo(globals(),GR,7.6,55,['mangueira','arvore','mangueira'],14,(.8,1.2),500); marca('Avenida Rosa e Silva','Casarões, edifícios e árvores das Graças à Jaqueira.',C[P_(500)]); marca('Parque da Jaqueira','A chegada, na beira do parque.',loc(-34.9048,-8.0369))
if k=='ilha':
    marca('Porto Digital','Os casarões do Recife Antigo viraram um polo de tecnologia.',loc(-34.8738,-8.0596)); marca('Armazéns do Porto','Os antigos galpões do cais, hoje abertos ao público.',C[P_(1850)]); i=int(tr.query(loc(-34.87095,-8.06325))[1]); marca('Marco Zero','Praça Rio Branco: daqui se medem as distâncias de Pernambuco.',C[i])
    for nm_,tx_ in(('Ponte Buarque de Macedo','Liga a ilha ao bairro de Santo Antônio.'),('Ponte Doze de Setembro','A antiga Ponte Giratória ficava aqui.')):
        I=[i for i in range(n) if nomes[i]==nm_]; marca(nm_,tx_,C[I[len(I)//2]]) if I else None
if NB:      # paradas de ônibus nos pontos do mapa
    ri_,gi_=pega('infrastructure',reg); feito=[]
    for r,g in zip(ri_,gi_):
        if r['class']!='bus_stop' or g.geom_type!='Point': continue
        d_,i=tr.query((g.x,g.y)); i=int(i)
        if d_>hw[i]+14 or i in IM or any(min(abs(i-q),n-abs(i-q))<14 for q in feito): continue
        s=1 if (np.array([g.x,g.y])-C[i])@NR[i]>0 else -1; p=C[i]+NR[i]*s*(hw[i]+CALC+1.0)
        if livre(p,1.5) and terra.contains(Point(p)): feito.append(i); m.no=f'abrigo_{i}'; BA.abrigo(m,p,C[i],float(H(*p))+.1)
    print('abrigos',len(feito),flush=True)
if PRAIA:
    rf,gf=[],[]
    for r,g in zip(rl,gl):
        if r['class']=='reef':
            for p in partes(g.intersection(reg2)): m.no='recifes'; m.extrude('rocha',p.simplify(1.5),-1.5,.22,'#5b5146')
    ig=loc(-34.9006,-8.1320); p=np.array(shapely.centroid(Point(ig)).coords[0]); i=tr.query(p)[1]; 
    pl=[ (dx,dz) for dx in range(-60,61,6) for dz in range(-60,61,6) if livre(ig+[dx,dz],11) and corr.distance(Point(ig+[dx,dz]))>12]; q=min(pl,key=lambda v:math.hypot(*v)) if pl else (0,0); c_=ig+np.array(q); fr=perto(c_); u=(fr-c_)/math.hypot(*(fr-c_)); v=np.array([-u[1],u[0]]); m.no='marco_igrejinha'
    igreja(m,Polygon([c_+u*8+v*5,c_+u*8-v*5,c_-u*8-v*5,c_-u*8+v*5]),fr,BASE,H=7.5,torres=1,cp='#fbf8f0'); marca('Igrejinha de Boa Viagem','A capela que deu nome ao bairro.',c_)
    marca('Praia de Boa Viagem','Os arrecifes que afloram na maré baixa deram nome à cidade.',C[P_(420)])
    I=[i for i in range(n) if 'Avenida Boa Viagem' in nomes[i]]
    for j,i in enumerate(I[::3]):
        s=-1 if mar_s.distance(Point(C[i]-NR[i]*30))<mar_s.distance(Point(C[i]+NR[i]*30)) else 1; w=hw[i]+CALC
        md_=mar_s.distance(Point(C[i])); 
        for _ in range(3):
            p=C[i]+NR[i]*s*rr.uniform(w+12,max(w+14,md_-6))+D[i]*rr.uniform(-3,3); inst.append(['guarda_sol',float(p[0]),float(p[1]),float(H(*p)),1,rr.uniform(0,6.28)])
        if j%14==5: p=C[i]+NR[i]*s*(w+5); inst.append(['quiosque',float(p[0]),float(p[1]),float(H(*p)),1,math.atan2(-NR[i][1]*-s,NR[i][0]*-s)])
        if j%20==9: p=C[i]+NR[i]*s*(w+1.4); inst.append(['placa_tubarao',float(p[0]),float(p[1]),float(H(*p)),1,math.atan2(-D[i][0],-D[i][1])])
if VM:
    marca('Ponte Estaiada','Catorze estais, sete de cada lado, num trecho de 97 metros.',C[ic])
    for t in(('Via Mangue','Cerca de dois quilômetros de pista correm em elevados sobre o mangue.',2330),('Rio Pina','A Via Mangue cruza o rio que separa o shopping do antigo aeroclube.',1080),('Parque Eduardo Campos','Parque aberto no terreno do antigo Aeroclube do Pina.',1560),('Parque dos Manguezais','Área protegida entre os rios Pina e Jordão, no meio da cidade.',3300),('Rua Antônio Falcão','Os viadutos passam por cima da rua e do canal.',4600)): marca(t[0],t[1],C[int(t[2]/2)])
    def pordico_verde(i,txt):
        w=hw[i]+CD; ex=np.array([NR[i][0],0,NR[i][1]]); ez=np.array([-D[i][0],0,-D[i][1]]); m.no=f'placa_verde_{i}'
        with m.com(np.c_[ex,[0,1,0],ez],(C[i][0],yt[i],C[i][1])):
            m.tubo('metal',[(w+.3,-1,0),(w+.3,6.6,0)],.16,'#c9ced3',10); m.tubo('metal',[(w+.3,6.5,0),(-hw[i]*.6,6.5,0)],.12,'#c9ced3',8); m.tubo('metal',[(w+.3,5.4,0),(-hw[i]*.6,5.4,0)],.12,'#c9ced3',8)
            m.caixa('plastico',(0,6.0,.16),(6.2,2.1,.08),'#0b6b3a'); m.caixa('plastico',(0,6.0,.12),(6.35,2.25,.06),'#ffffff')
            for q,t in enumerate(txt):
                with m.com(np.eye(3),(0,6.28-q*.82,.21)): texto(m,'plastico',t,.46,.03,'#ffffff')
    pordico_verde(700,['BOA VIAGEM','IMBIRIBEIRA']); pordico_verde(1290,['BOA VIAGEM','VIA MANGUE'])
if TR:
    for t in(('Ponte do Limoeiro','Liga a ilha do Recife a Santo Amaro.',-34.8735,-8.0497),('Avenida Cruz Cabugá','Homenagem ao líder da Revolução Pernambucana de 1817.',-34.8755,-8.0420),('Mercado Eufrásio Barbosa','Antiga alfândega e fábrica, na entrada de Olinda.',-34.8533,-8.0200)):
        q=loc(t[2],t[3]); marca(t[0],t[1],q) if tr.query(q)[0]<150 else None
# ---- placas de rua ----
borda=corr.buffer(.3).boundary; visto=[]; DIRR=NR
for r,g in zip(rs,gs):
    nn=nome(r)
    if r['subtype']!='road' or not nn or r['class'] in('footway','steps','cycleway','path','service'): continue
    x=g.intersection(borda)
    for q in ([x] if x.geom_type=='Point' else [t for t in getattr(x,'geoms',[]) if t.geom_type=='Point']):
        i=int(tr.query((q.x,q.y))[1]); 
        if VM and (naponte[i] or 'Via Mangue' in nn or 'Viaduto' in nn): continue
        if nomes[i]==nn or any(v==nn and abs(i-j)<25 for v,j in visto) or any(abs(i-j)<5 for v,j in visto): continue
        visto.append((nn,i)); s=float(np.sign((np.array([q.x,q.y])-C[i])@NR[i])); 
        p=C[(i-3)%n]+NR[(i-3)%n]*s*(hw[i]+CALC-.4); placas.append([nn,round(float(p[0]),2),round(float(yt[(i-3)%n]),2)+.16,round(float(p[1]),2),round(math.atan2(-D[i][0],-D[i][1]),3)])
vida=ruas_vivas.vida(globals())
# ---- itens, turbos e obstáculos ----
def livre_s(s,ds): return all(min(abs(s-q),L-abs(s-q) if fechado else 1e9)>ds for q in ocup)
ocup=[S0] if fechado else [S0,SF]; caixas=[];turbos=[];moedas=[];pocas=[];lomb=[]
Lu=L if fechado else SF-S0; nq=max(4,round(Lu/360))
for q in range(nq): s=S0+Lu*(q+.45)/nq; caixas.append(round(s,1)); ocup.append(s)
reto=[i for i in range(n) if kk[i]<.05]
for q in range(max(4,round(Lu/300))):
    for _ in range(80):
        i=rng.choice(reto); s=i*2.
        if livre_s(s,45) and all(kk[(i+j)%n]<.1 for j in range(0,14)) and (fechado or S0+60<s<SF-30): turbos.append([s,round(rng.uniform(-.5,.5)*hw[i],2)]); ocup.append(s); break
for q in range(max(5,round(Lu/190))):
    for _ in range(80):
        i=rng.choice(range(n)); s=i*2.
        if livre_s(s,26) and (fechado or S0+60<s<SF-30): moedas.append([s,round(rng.uniform(-.55,.55)*hw[i],2),rng.choice([5,6,7])]); ocup.append(s); break
for q in range(max(3,round(Lu/420))):
    for _ in range(80):
        i=rng.choice(reto); s=i*2.
        if livre_s(s,30) and not naponte[i] and (fechado or S0+60<s<SF-30): (pocas if rng.random()<.6 or OL else lomb).append([s,round(rng.uniform(-.5,.5)*hw[i],2)]); ocup.append(s); break
mm_agua=[[[round(float(v),1) for v in c] for c in p.exterior.coords] for p in partes(agua.intersection(reg2).simplify(6)) if p.area>300]
furos=[[[round(float(v),1) for v in c] for c in h.coords] for p in partes(agua.intersection(reg2).simplify(6)) for h in p.interiors if Polygon(h).area>300]
mk=[]
for nm_,tx,x,z in marcos:
    d,i=tr.query((x,z)); mk.append(dict(nome=nm_,texto=tx,s=round(i*2*L/(2*n),1),x=round(x,1),z=round(z,1)))
# minimiza repetidos
vis=set(); mk=[q for q in mk if q['texto'] and not(q['nome'] in vis or vis.add(q['nome']))]
ruas_idx=[]; 
for i in range(n):
    if not ruas_idx or ruas_idx[-1][1]!=nomes[i]: ruas_idx.append([i,nomes[i]])
def sombras():
    """para cada horário, três letras por passo de 4 m (esquerda, centro, direita): 1 = a rua está na sombra de um prédio"""
    T_=STRtree([q[0] for q in ALTOS]); R_={}; ps=max(1,round(4/(L/n)))
    for nm,(el,az) in dict(manha=(36,-80),meio=(57,15),tarde=(24,100),por=(9.5,104)).items():
        el={('olinda','manha'):43}.get((k,nm),el)
        u=np.array([-math.sin(math.radians(az)),math.cos(math.radians(az))]); tg=math.tan(math.radians(el)); P0=[]; Y0=[]
        for i in range(0,n,ps):
            for f in(-.55,0,.55): P0.append(C[i]+NR[i]*hw[i]*f); Y0.append(yt[i]+.5)
        P0=np.array(P0); Y0=np.array(Y0); al=min(220.,70/tg); li=shapely.linestrings(np.stack([P0,P0+u*al],1)); a_,b_=T_.query(li,'intersects'); so=np.zeros(len(P0),int)
        if len(a_):
            po=shapely.points(P0[a_]); it=shapely.intersection(li[a_],np.array([ALTOS[q][0] for q in b_],object)); t_=shapely.distance(po,it); top=np.array([ALTOS[q][1] for q in b_]); ok=top-Y0[a_]>t_*tg; so[a_[ok]]=1
        R_[nm]=''.join(map(str,so)); print('  sombra',nm,round(100*so.mean()),'%',flush=True)
    return R_
J=dict(id=k,passo_sombra=max(1,round(4/(L/n))),sombra=sombras(),nome=P['nome'],bairro=P['bairro'],voltas=P['voltas'],calc=[CE,CD],fechado=fechado,comprimento=round(L,1),largada=S0,chegada=round(SF,1),passo=L/(n if fechado else n-1),
  x=[round(float(v),2) for v in C[:,0]],y=[round(float(v)+.04,3) for v in yt],z=[round(float(v),2) for v in C[:,1]],hw=[round(float(v),2) for v in hw],par=[round(float(v),2) for v in par],ruas=[[i,acentua(q)] for i,q in ruas_idx],
  caixas=caixas,turbos=turbos,moedas=moedas,pocas=pocas,lombadas=lomb,placas=[[acentua(q[0]),*q[1:]] for q in placas],marcos=mk,publico=publico,inst=[[q[0]]+[round(float(v),2) for v in q[1:]] for q in inst],mapa=mapa,varandas=[[round(float(v),2) for v in q] for q in VARD if tr.query((q[0],q[2]))[0]<85],vida=vida,agua=mm_agua,ilhas=furos)
os.makedirs(f'{DEST}/dados',exist_ok=True); json.dump(J,open(f'{DEST}/dados/pista_{k}.json','w'),ensure_ascii=False,separators=(',',':'))
nt=m.grava(f'{DEST}/modelos/pista_{k}.glb'); print(k,'OK',nt,'triângulos',round(os.path.getsize(f'{DEST}/modelos/pista_{k}.glb')/1e6,1),'MB',len(publico),'público',len(inst),'instâncias',len(placas),'placas',len(mk),'marcos',round(time.time()-T0),'s')
if VM: VT.dados(globals())
if LV: LV.grava()
