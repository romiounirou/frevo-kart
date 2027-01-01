"""Mapa geral de Recife e Olinda para a seleção de pistas: terra, água e todos os circuitos num só plano. Uso: RAW=... python3 08_mapa_geral.py"""
import os, sys, json, math, numpy as np, shapely
from shapely.geometry import box
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import rotas
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B=(-34.962,-8.142,-34.832,-7.985); O=(-34.89,-8.065)
kx=111320*math.cos(math.radians(O[1])); ky=110574; quad=box(*B)
def xy(lo,la): return ((lo-O[0])*kx,-(la-O[1])*ky)
r,g=rotas.carrega('water',quad); pol=[]
for q,p in zip(r,g):
    if q['class'] in('swimming_pool','fountain','pond','reservoir'): continue
    p=shapely.make_valid(p).intersection(quad)
    if p.geom_type in('LineString','MultiLineString'): continue
    pol.append(p)
def pol_de(g): return [p for p in ([g] if g.geom_type=='Polygon' else getattr(g,'geoms',[])) if p.geom_type=='Polygon']
a=shapely.union_all(pol); a=shapely.transform(a,lambda c:np.c_[(c[:,0]-O[0])*kx,-(c[:,1]-O[1])*ky]); q=shapely.transform(quad,lambda c:np.c_[(c[:,0]-O[0])*kx,-(c[:,1]-O[1])*ky])
a=a.buffer(10).buffer(-10); t=q.difference(a).buffer(-12).buffer(12).simplify(14)
terra=[]
for p in sorted(pol_de(t),key=lambda p:-p.area):
    if p.area<25000: continue
    terra.append([[round(x),round(z)] for x,z in p.exterior.coords[:-1]])
lagos=[[[round(x),round(z)] for x,z in p.exterior.coords[:-1]] for p in sorted(pol_de(a.simplify(14)),key=lambda p:-p.area) if 9000<p.area]
furos=[[[round(x),round(z)] for x,z in i.coords[:-1]] for p in pol_de(t) for i in p.interiors if shapely.Polygon(i).area>9000]
cir={}; lad={}      # ladeiras: [desnível em metros, maior inclinação em %], só onde a rua sobe de verdade
for k in [*rotas.PISTAS,'retornos']:
    J=json.load(open(f'{R}/dados/pista_{k}.json')); o=rotas.PISTAS['via_mangue' if k=='retornos' else k]['origem']; k2=111320*math.cos(math.radians(o[1])); X=J['x'];Z=J['z']; s=10 if len(X)>2000 else 5
    c=[list(map(round,xy(o[0]+x/k2,o[1]-z/ky))) for x,z in zip(X[::s],Z[::s])]
    if J['fechado']: c.append(c[0])
    y=np.array(J['y']); q_=max(1,round(4/J['passo'])); g_=np.abs(np.roll(y,-q_)-y)/(q_*J['passo']); g_=g_ if J['fechado'] else g_[:-q_]
    if np.ptp(y)>12: lad[k]=[int(round(float(np.ptp(y)))),int(round(float(g_.max())*100))]
    cir[k]=c
b=q.bounds; json.dump({'caixa':[round(v) for v in b],'terra':terra,'furos':furos,'circuitos':cir,'ladeiras':lad},open(f'{R}/dados/mapa_geral.json','w'),separators=(',',':'))
print(lad); print(len(terra),len(furos),sum(map(len,terra)),b)
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as pl
f=pl.figure(figsize=(6,8)); ax=f.gca(); ax.set_facecolor('#4af')
for p in terra: ax.fill(*zip(*p),'#9c7')
for p in furos: ax.fill(*zip(*p),'#4af')
for k,c in cir.items(): ax.plot(*zip(*c),lw=2,label=k)
ax.set_aspect(1); ax.invert_yaxis(); ax.legend(); 
if len(sys.argv)>1: f.savefig(sys.argv[1])
