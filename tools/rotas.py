"""Traça os circuitos sobre a malha viária real (OpenStreetMap via Overture)."""
import json, math, sys, os, itertools, collections
import numpy as np, shapely, networkx as nx, pyarrow.parquet as pq
from scipy.ndimage import gaussian_filter1d
RAW=os.environ.get('RAW','raw')
LARG={'trunk':14,'primary':14,'secondary':12.5,'tertiary':12,'residential':10.5,'living_street':10,'pedestrian':10.5,'unclassified':10.5,'service':10,'unknown':10,'galeria':13,'footway':9}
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
 'jaqueira':dict(nome='Volta da Jaqueira',bairro='Jaqueira e Tamarineira',voltas=2,fechado=True,origem=(-34.9045,-8.0365),
   pts=[(-34.90600,-8.03690),(-34.90500,-8.03850),(-34.90400,-8.03990),(-34.90180,-8.03877),(-34.90055,-8.03812),(-34.90160,-8.03690),(-34.90255,-8.03465),(-34.90350,-8.03320),(-34.90500,-8.03365),(-34.90670,-8.03370),(-34.90830,-8.03475),(-34.90850,-8.03455),(-34.90690,-8.03575)]),
 'casa_forte':dict(nome='Casa Forte e Poço',bairro='Casa Forte e Poço da Panela',voltas=2,fechado=True,origem=(-34.9220,-8.0360),
   pts=[(-34.91960,-8.03490),(-34.91850,-8.03330),(-34.91930,-8.03285),(-34.92005,-8.03255),(-34.92080,-8.03345),(-34.92200,-8.03370),(-34.92380,-8.03225),(-34.92450,-8.03260),(-34.92530,-8.03280),(-34.92500,-8.03400),(-34.92480,-8.03540),(-34.92520,-8.03630),(-34.92540,-8.03730),(-34.92450,-8.03800),(-34.92320,-8.03900),(-34.92150,-8.03985),(-34.92050,-8.04085),(-34.92000,-8.03900),(-34.91940,-8.03760),(-34.91990,-8.03640)]),
 'derby':dict(nome='Boa Vista ao Derby',bairro='Do Cinema São Luiz à Praça do Derby',voltas=1,fechado=False,origem=(-34.8895,-8.0590),
   pts=[(-34.88000,-8.05990),(-34.88170,-8.06190),(-34.88600,-8.05980),(-34.89000,-8.05750),(-34.89480,-8.05590),(-34.89800,-8.05660),(-34.89950,-8.05660),(-34.90020,-8.05725),(-34.90083,-8.05735),(-34.90083,-8.05600)]),
 'caxanga':dict(nome='Avenida Caxangá',bairro='Cordeiro e Iputinga',voltas=1,fechado=True,origem=(-34.9310,-8.0430),
   pts=[(-34.92300,-8.04930),(-34.94130,-8.03920),(-34.94180,-8.03760),(-34.94130,-8.03500),(-34.93800,-8.03600),(-34.93400,-8.03740),(-34.93050,-8.03870),(-34.92700,-8.04060),(-34.92340,-8.04280),(-34.92260,-8.04450),(-34.92180,-8.04620),(-34.92080,-8.04850),(-34.92060,-8.05040)]),
 'universitaria':dict(nome='Cidade Universitária',bairro='Campus da UFPE, na Várzea',voltas=2,fechado=True,origem=(-34.9510,-8.0510),
   pts=[(-34.94770,-8.05000),(-34.94700,-8.04880),(-34.94680,-8.04640),(-34.95000,-8.04640),(-34.95370,-8.04640),(-34.95460,-8.04950),(-34.95540,-8.05250),(-34.95620,-8.05520),(-34.95360,-8.05500),(-34.95180,-8.05520),(-34.95010,-8.05520),(-34.94900,-8.05360),(-34.94790,-8.05210)]),
 'apipucos':dict(nome='Açude de Apipucos',bairro='Apipucos e Macaxeira',voltas=3,fechado=True,origem=(-34.9310,-8.0190),
   pts=[(-34.93410,-8.02120),(-34.93360,-8.01980),(-34.93310,-8.01850),(-34.93200,-8.01740),(-34.93060,-8.01625),(-34.92950,-8.01690),(-34.92780,-8.01880),(-34.92620,-8.02050),(-34.92720,-8.02140),(-34.92820,-8.02200),(-34.92950,-8.02170),(-34.93090,-8.02150),(-34.93160,-8.02200),(-34.93250,-8.02160)]),
 'teimosa':dict(nome='Brasília Teimosa',bairro='Entre o Pina e o mar',voltas=2,fechado=True,origem=(-34.8810,-8.0850),
   pts=[(-34.87990,-8.08870),(-34.87680,-8.08060),(-34.87900,-8.08150),(-34.88090,-8.08220),(-34.88290,-8.08340),(-34.88330,-8.08430),(-34.88430,-8.08490),(-34.88480,-8.08440),(-34.88560,-8.08520),(-34.88600,-8.08500),(-34.88450,-8.08760),(-34.88240,-8.08980),(-34.88160,-8.08900)]),
 'agamenon':dict(nome='Avenida Agamenon',bairro='Derby, Espinheiro e Boa Vista',voltas=2,fechado=True,origem=(-34.8940,-8.0505),
   pts=[(-34.89800,-8.05550),(-34.89620,-8.05280),(-34.89350,-8.04900),(-34.89120,-8.04600),(-34.89010,-8.04480),(-34.88960,-8.04580),(-34.89150,-8.04720),(-34.89400,-8.05080),(-34.89600,-8.05370),(-34.89755,-8.05600),(-34.89755,-8.05680),(-34.89810,-8.05670)]),
 'bairro_novo':dict(nome='Bairro Novo e Casa Caiada',bairro='Olinda, à beira-mar',voltas=2,fechado=True,origem=(-34.8405,-7.9970),atalho_nome='Shopping de Casa Caiada',atalho=[(-34.84230,-7.99240),(-34.84190,-7.99290),(-34.84150,-7.99322),(-34.84100,-7.99345),(-34.84085,-7.99400),(-34.84050,-7.99432),(-34.84008,-7.99435)],
   pts=[(-34.83930,-8.00150),(-34.83880,-7.99800),(-34.83865,-7.99500),(-34.83870,-7.99250),(-34.84020,-7.99190),(-34.84200,-7.99155),(-34.84230,-7.99240),(-34.84085,-7.99400),(-34.84008,-7.99435),(-34.83940,-7.99500),(-34.83960,-7.99800),(-34.84030,-8.00220)]),
 'santo_amaro':dict(nome='Alamedas de Santo Amaro',bairro='Cemitério de Santo Amaro',voltas=3,fechado=True,origem=(-34.8848,-8.0493),larg=8.6,passeios='Alameda de Santo Amaro',
   pts=[(-34.88373,-8.05046),(-34.88430,-8.05050),(-34.88525,-8.05055),(-34.88580,-8.05058),(-34.88602,-8.04960),(-34.88620,-8.04870),(-34.88612,-8.04856),(-34.88535,-8.04754),(-34.88512,-8.04870),(-34.88502,-8.04933),(-34.88484,-8.04933),(-34.88435,-8.04945),(-34.88340,-8.04938),(-34.88291,-8.04932)]),
 'rosa_silva':dict(nome='Rosa e Silva',bairro='Do Entroncamento à Jaqueira',voltas=1,fechado=False,origem=(-34.9010,-8.0425),
   pts=[(-34.89710,-8.04980),(-34.89700,-8.04600),(-34.89800,-8.04250),(-34.89900,-8.04050),(-34.90020,-8.03820),(-34.90160,-8.03640),(-34.90490,-8.03850),(-34.90700,-8.03560)]),
 'novo_cais':dict(nome='Novo Cais',bairro='Cais José Estelita, em São José',voltas=3,fechado=True,origem=(-34.8865,-8.0752),
   pts=[(-34.88880,-8.07662),(-34.88800,-8.07590),(-34.88650,-8.07520),(-34.88560,-8.07502),(-34.88370,-8.07435),(-34.88375,-8.07375),(-34.88510,-8.07390),(-34.88620,-8.07430),(-34.88800,-8.07490),(-34.88890,-8.07560),(-34.88940,-8.07640)]),
 'treze_maio':dict(nome='Parque 13 de Maio',bairro='Santo Amaro e Boa Vista',voltas=2,fechado=True,origem=(-34.8818,-8.0573),larg=9.0,passeios='Parque 13 de Maio',
   pts=[(-34.88112,-8.05876),(-34.88030,-8.05740),(-34.87965,-8.05675),(-34.88030,-8.05655),(-34.88095,-8.05650),(-34.88140,-8.05600),(-34.88142,-8.05575),(-34.88200,-8.05542),(-34.88235,-8.05570),(-34.88256,-8.05660),(-34.88220,-8.05693),(-34.88200,-8.05720),(-34.88285,-8.05778),(-34.88335,-8.05900),(-34.88300,-8.05925),(-34.88260,-8.05958),(-34.88172,-8.05842)]),
 'ilha':dict(nome='Ilha do Porto Digital',bairro='Recife Antigo e Santo Antônio',voltas=2,fechado=True,origem=(-34.8740,-8.0628),
   pts=[(-34.87270,-8.05900),(-34.87330,-8.06080),(-34.87375,-8.06220),(-34.87500,-8.06205),(-34.87650,-8.06160),(-34.87640,-8.06300),(-34.87630,-8.06400),(-34.87615,-8.06550),(-34.87600,-8.06680),(-34.87480,-8.06800),(-34.87355,-8.06650),(-34.87250,-8.06540),(-34.87190,-8.06430),(-34.87145,-8.06300),(-34.87145,-8.06265),(-34.87200,-8.06235),(-34.87255,-8.06205),(-34.87245,-8.06170),(-34.87195,-8.06090),(-34.87190,-8.06030),(-34.87170,-8.05920)]),
 # Carmo, São Pedro, ladeira da Sé, Alto da Sé, ladeira da Misericórdia, Ribeira, São Bento, 15 de Novembro, Varadouro e a avenida de volta. `desvio` leva o eixo do mapa para o meio das casas; `larg` é a largura por metro (ladeira_se.py)
 'ladeira_se':dict(nome='Ladeira da Sé',bairro='Carmo, Sé e Varadouro',voltas=2,fechado=True,origem=(-34.8510,-8.0165),
   desvio=[(0,0),(1020,0),(1056,1.9),(1160,1.9),(1190,1.2),(1340,1.2),(1370,.2),(1410,.6),(1440,1.4),(1520,1.3),(1550,0),(1610,0),(1650,.6),(1700,1.6),(1790,1.6),(1830,0),(2752,0)],
   larg=[(0,10.4),(230,10.4),(256,9.6),(300,9.4),(660,9.4),(690,10.2),(980,10.2),(1012,9.4),(1180,9.4),(1350,9.4),(1375,9.0),(1600,9.0),(1630,9.6),(1800,9.8),(1840,12.0),(1950,12.4),(1985,13.4),(2655,13.4),(2690,11.4),(2752,10.6)],
   pts=[(-34.84895,-8.01705),(-34.84990,-8.01665),(-34.85095,-8.01665),(-34.85110,-8.01640),(-34.85040,-8.01530),(-34.84970,-8.01400),(-34.85080,-8.01330),(-34.85200,-8.01315),(-34.85240,-8.01400),(-34.85287,-8.01496),(-34.85278,-8.01568),(-34.85255,-8.01613),(-34.85229,-8.01749),(-34.85222,-8.01826),(-34.85290,-8.01880),(-34.85383,-8.01949),(-34.85300,-8.02010),(-34.85200,-8.02060),(-34.85080,-8.02010),(-34.84950,-8.01870),(-34.84860,-8.01760)]),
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
        if r['subtype']!='road' or r['class'] in(('steps','cycleway','path','track') if P.get('passeios') else ('footway','steps','cycleway','path','track')): continue
        c=shapely.get_coordinates(l); x,z=f(c[:,0],c[:,1]); key=[tuple(q) for q in np.round(c,6)]
        pen={'primary':1,'secondary':1,'tertiary':1,'trunk':1,'service':2.2,'unknown':1.8}.get(r['class'],1.05)
        for i in range(len(c)-1):
            d=math.hypot(x[i+1]-x[i],z[i+1]-z[i])
            g.add_edge(key[i],key[i+1],w=d*pen,nome=nome(r) or (P.get('passeios','') if r['class']=='footway' else ''),cls=r['class'],ponte=eh_ponte(r),mu=mao_unica(r))
    if 'atalho' in P:      # trecho fora das ruas: a galeria do shopping
        c=[tuple(q) for q in P['atalho']]; K=np.array(list(g.nodes)); kx=math.cos(math.radians(P['origem'][1])); pr=lambda q:tuple(K[int(np.argmin(np.hypot((K[:,0]-q[0])*kx,K[:,1]-q[1])))]); c=[pr(c[0])]+c[1:-1]+[pr(c[-1])]
        for a_,b_ in zip(c,c[1:]): g.add_edge(a_,b_,w=.01,nome=P['atalho_nome'],cls='galeria',ponte=False,mu=False)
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
    lg=P.get('larg'); w=np.array([(0 if isinstance(lg,list) else lg) or LARG[E[i]['cls']] for i in ei],float); mu=np.array([E[i]['mu'] for i in ei]); nm=[E[i]['nome'] for i in ei]; br=np.array([E[i]['ponte'] for i in ei])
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
    sref=np.arange(len(C2))*(L/(len(C2)-(0 if P['fechado'] else 1)))      # metro da rota antes do desvio: é nele que as tabelas de casas foram medidas
    if 'desvio' in P:
        q=np.r_[C2[-1:],C2,C2[:1]]; d=q[2:]-q[:-2]; d/=np.hypot(*d.T)[:,None]; C2=C2+np.c_[-d[:,1],d[:,0]]*gaussian_filter1d(np.interp(sref,*zip(*P['desvio'])),4,mode=md)[:,None]
        Q=np.r_[C2,C2[:1]]; s4=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; velho=np.r_[sref,L]; L=s4[-1]; m4=int(round(L/2)); t4=np.linspace(0,L,m4,endpoint=False); C2=np.c_[np.interp(t4,s4,Q[:,0]),np.interp(t4,s4,Q[:,1])]; sref=np.interp(t4,s4,velho)
        j=np.clip(np.searchsorted(s4,t4,'right')-1,0,len(nm)-1); nm=[nm[i] for i in j]; br=br[j]; mu=mu[j]; w=w[j]
    if isinstance(lg,list): w=gaussian_filter1d(np.interp(sref,*zip(*lg)),4,mode=md)
    return dict(C=C2,w=w,nome=nm,ponte=br,mu=mu,L=L,f=f,sref=sref)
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
