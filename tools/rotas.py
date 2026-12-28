"""Traça os circuitos sobre a malha viária real (OpenStreetMap via Overture)."""
import json, math, sys, os, itertools, collections
import numpy as np, shapely, networkx as nx, pyarrow.parquet as pq
from scipy.ndimage import gaussian_filter1d
RAW=os.environ.get('RAW','raw')
LARG={'trunk':14,'primary':14,'secondary':12.5,'tertiary':12,'residential':10.5,'living_street':10,'pedestrian':10.5,'unclassified':10.5,'service':10,'unknown':10}
PISTAS={
 'recife_antigo':dict(nome='Marco Zero',bairro='Recife Antigo',voltas=3,fechado=True,origem=(-34.8718,-8.0630),
   pts=[(-34.87135,-8.06335),(-34.87045,-8.06080),(-34.87085,-8.06055),(-34.87120,-8.06165),(-34.87165,-8.06262),(-34.87375,-8.06235),(-34.87440,-8.06375),(-34.87385,-8.06560),(-34.87335,-8.06610),(-34.87215,-8.06540)]),
 'pontes':dict(nome='Pontes do Capibaribe',bairro='Boa Vista, Santo Antônio e Recife',voltas=2,fechado=True,origem=(-34.8765,-8.0620),
   pts=[(-34.88040,-8.06060),(-34.88160,-8.06215),(-34.88010,-8.06295),(-34.87855,-8.06370),(-34.87750,-8.06428),(-34.87500,-8.06390),(-34.87200,-8.06335),(-34.87165,-8.06262),(-34.87375,-8.06235),(-34.87560,-8.06195),(-34.87710,-8.06155),(-34.87850,-8.06125),(-34.87870,-8.06030),(-34.87990,-8.05965)]),
 'olinda':dict(nome='Ladeiras de Olinda',bairro='Cidade Alta',voltas=3,fechado=True,origem=(-34.8505,-8.0150),
   pts=[(-34.84850,-8.01660),(-34.84795,-8.01500),(-34.84765,-8.01340),(-34.84950,-8.01370),(-34.85130,-8.01290),(-34.85230,-8.01318),(-34.85320,-8.01260),(-34.85300,-8.01380),(-34.85275,-8.01480),(-34.85180,-8.01590),(-34.85070,-8.01660),(-34.84950,-8.01655)]),
 'boa_viagem':dict(nome='Orla de Boa Viagem',bairro='Boa Viagem',voltas=2,fechado=True,origem=(-34.8985,-8.1265),
   pts=[(-34.89690,-8.12340),(-34.89790,-8.12700),(-34.89990,-8.13190),(-34.90130,-8.13150),(-34.90040,-8.12850),(-34.89840,-8.12420),(-34.89750,-8.12190),(-34.89600,-8.12200)]),
 'travessia':dict(nome='Travessia Recife–Olinda',bairro='Do Marco Zero ao Alto da Sé',voltas=1,fechado=False,origem=(-34.8640,-8.0390),
   pts=[(-34.87165,-8.06410),(-34.87135,-8.06300),(-34.87030,-8.06030),(-34.86970,-8.05700),(-34.86985,-8.05480),(-34.87330,-8.05000),(-34.87700,-8.04650),(-34.85240,-8.02095),(-34.85000,-8.01930),(-34.84850,-8.01660),(-34.84765,-8.01340),(-34.84950,-8.01370),(-34.85080,-8.01300)]),
 'via_mangue':dict(nome='Via Mangue',bairro='Do Pina a Boa Viagem',voltas=1,fechado=False,origem=(-34.8940,-8.0990),larg=10.0,
   pts=[(-34.89190,-8.08140),(-34.89084,-8.08275),(-34.89033,-8.08483),(-34.89128,-8.08742),(-34.89146,-8.08810),(-34.88998,-8.09961),(-34.89177,-8.10520),(-34.89952,-8.10988),(-34.90067,-8.11528)]),
}
def proj(o):
    kx=111320*math.cos(math.radians(o[1])); ky=110574
    return lambda lo,la:((np.asarray(lo)-o[0])*kx,-(np.asarray(la)-o[1])*ky)   # x=leste, z=sul (Godot)
nome=lambda r:(r['names'] or {}).get('primary')
def carrega(tipo,box,cols=None):
    t=pq.read_table(f'{RAW}/{tipo}.parquet'); g=shapely.from_wkb(t['geometry'].to_numpy(zero_copy_only=False))
    m=shapely.intersects(g,box); return t.filter(m).to_pylist(),g[m]
def eh_ponte(r): return any('is_bridge' in f['values'] for f in (r['road_flags'] or []))
def mao_unica(r): return any(q.get('access_type')=='denied' and (q.get('when') or {}).get('heading')=='backward' for q in (r['access_restrictions'] or []))
def rota(k):
    P=PISTAS[k]; f=proj(P['origem']); lo,la=zip(*P['pts'])
    box=shapely.box(min(lo)-.004,min(la)-.004,max(lo)+.004,max(la)+.004)
    R,G=carrega('segment',box); g=nx.Graph()
    for r,l in zip(R,G):
        if r['subtype']!='road' or r['class'] in('footway','steps','cycleway','path','track'): continue
        c=shapely.get_coordinates(l); x,z=f(c[:,0],c[:,1]); key=[tuple(q) for q in np.round(c,6)]
        pen={'primary':1,'secondary':1,'tertiary':1,'trunk':1,'service':2.2,'unknown':1.8}.get(r['class'],1.05)
        for i in range(len(c)-1):
            d=math.hypot(x[i+1]-x[i],z[i+1]-z[i])
            g.add_edge(key[i],key[i+1],w=d*pen,nome=nome(r) or '',cls=r['class'],ponte=eh_ponte(r),mu=mao_unica(r))
    for n in g: g.nodes[n]['p']=np.array([float(v) for v in f(*n)])
    main=max(nx.connected_components(g),key=len); N=[n for n in main]; A=np.array([g.nodes[n]['p'] for n in N])
    W=[N[int(np.argmin(np.hypot(*(A-np.array([float(v) for v in f(*p)])).T)))] for p in P['pts']]
    seq=W+[W[0]] if P['fechado'] else W
    path=[seq[0]]
    for a,b in zip(seq,seq[1:]):
        if a!=b: path+=nx.shortest_path(g,a,b,'w')[1:]
    # remove pontas de ida e volta
    ch=True
    while ch:
        ch=False
        for i in range(1,len(path)-1):
            if path[i-1]==path[i+1]: del path[i:i+2]; ch=True; break
    X=np.array([g.nodes[n]['p'] for n in path]); E=[g.edges[a,b] for a,b in zip(path,path[1:])]
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(X,axis=0).T))]
    L=s[-1]; n=int(round(L/2)); t=np.linspace(0,L,n,endpoint=not P['fechado'])
    C=np.c_[np.interp(t,s,X[:,0]),np.interp(t,s,X[:,1])]
    ei=np.clip(np.searchsorted(s,t,'right')-1,0,len(E)-1)
    w=np.array([P.get('larg') or LARG[E[i]['cls']] for i in ei],float); mu=np.array([E[i]['mu'] for i in ei]); nm=[E[i]['nome'] for i in ei]; br=np.array([E[i]['ponte'] for i in ei])
    md='wrap' if P['fechado'] else 'nearest'
    C=np.c_[gaussian_filter1d(C[:,0],3.6,mode=md),gaussian_filter1d(C[:,1],3.6,mode=md)]
    # reamostra com passo uniforme
    Q=np.r_[C,C[:1]] if P['fechado'] else C; s2=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]
    L=s2[-1]; n=int(round(L/2)); t2=np.linspace(0,L,n,endpoint=not P['fechado'])
    C2=np.c_[np.interp(t2,s2,Q[:,0]),np.interp(t2,s2,Q[:,1])]; idx=np.clip(np.searchsorted(s2,t2,'right')-1,0,len(C)-1)
    # abre curvas fechadas demais: suaviza só onde o raio é menor que 10 m
    for _ in range(60):
        ext=np.r_[C2[-3:],C2,C2[:3]] if P['fechado'] else np.r_[[C2[0]]*3,C2,[C2[-1]]*3]
        d1=ext[4:-2]-ext[2:-4]; d1=(ext[4:-2]-ext[2:-4])/4; d2=(ext[4:-2]-2*ext[3:-3]+ext[2:-4])/4
        kp=np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])/np.maximum(np.hypot(*d1.T)**3,1e-6)
        if kp.max()<1/10: break
        m=gaussian_filter1d((kp>1/10.5).astype(float),3,mode=md); m=np.clip(m*4,0,1)[:,None]
        S=np.c_[gaussian_filter1d(C2[:,0],2.2,mode=md),gaussian_filter1d(C2[:,1],2.2,mode=md)]
        C2=C2*(1-m)+S*m
    Q=np.r_[C2,C2[:1]] if P['fechado'] else C2; s3=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; L=s3[-1]
    m3=int(round(L/2)); t3=np.linspace(0,L,m3,endpoint=not P['fechado']); C2=np.c_[np.interp(t3,s3,Q[:,0]),np.interp(t3,s3,Q[:,1])]
    j=np.clip(np.searchsorted(s3,t3,'right')-1,0,n-1); idx=idx[j]
    w=gaussian_filter1d(w[idx],7,mode=md); nm=[nm[i] for i in idx]; br=br[idx]; mu=mu[idx]
    for i in range(1,len(nm)):
        if not nm[i]: nm[i]=nm[i-1]
    if not nm[0]:
        nm[0]=next(q for q in nm if q)
        for i in range(1,len(nm)):
            if nm[i]: break
            nm[i]=nm[0]
    return dict(C=C2,w=w,nome=nm,ponte=br,mu=mu,L=L,f=f)
if __name__=='__main__':
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig,ax=plt.subplots(1,len(PISTAS),figsize=(26,7))
    for a,k in zip(ax,PISTAS):
        r=rota(k); C=r['C']; a.plot(C[:,0],C[:,1]); a.invert_yaxis(); a.set_aspect('equal'); a.plot(*C[0],'go'); a.plot(*C[15],'r.')
        T=np.unwrap(np.arctan2(*np.diff(C,axis=0).T)); curv=np.abs(np.diff(T))/2
        ruas=[(n,len(list(q))*2) for n,q in itertools.groupby(r['nome'])]
        sh=shapely.LineString(C); a.set_title(f"{k} {r['L']:.0f}m simples={sh.is_simple} Rmin={1/curv.max():.1f}")
        print(k,round(r['L']),'raio min',round(1/curv.max(),1),'ponte m',int(r['ponte'].sum()*2),ruas)
    plt.savefig(sys.argv[1],dpi=65)
