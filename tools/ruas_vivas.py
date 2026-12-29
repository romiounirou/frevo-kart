"""Mobiliário, muros, fiação, carros parados, trânsito e calçadas de passeio. Recebe o estado do gerador de pistas (G) e devolve os dados da vida das ruas."""
import math, random, numpy as np, shapely
from shapely.geometry import Point, LineString
from shapely.ops import linemerge
from scipy.spatial import cKDTree
from malha import *; from marcos import texto, cor, partes
MUROS=['#e8dcc2','#d98a5a','#7fa7b8','#e9c46a','#b9c7a4','#c96f5a','#efe9dc','#8fb4a2','#d9b9a0']
FRASES=['FREVO','MARACATU','CIRANDA','CAVALO-MARINHO','COCO DE RODA','VIVA O MANGUE','CAFÉ COM TAPIOCA','OXENTE!','ARRETADO','VISSE?','CARNAVAL É AQUI']
def vida(G):
    k,n,C,NR,D,hw,CALC,yt,H,m=[G[q] for q in('k','n','C','NR','D','hw','CALC','yt','H','m')]; livre,terra,ruas,naponte,bar,inst,publico,agua,GR,PRA,tr,corr,IM=[G[q] for q in('livre','terra','ruas','naponte','bar','inst','publico','agua','GR','PRA','tr','corr','IM')]
    OL,VM,TR,BV,NB,RE,BASE=[G[q] for q in('OL','VM','TR','BV','NB','RE','BASE')]; rg=random.Random(31); IMs=set(IM); fim=n if G['fechado'] else n-1
    terra_=terra; shapely.prepare(terra_); shapely.prepare(ruas); shapely.prepare(GR); shapely.prepare(PRA); y_=lambda p:BASE if RE else float(H(*p))
    longe_=lambda p,i,f:tr.query(p)[0]>hw[i]+CALC+f
    out=dict(passeio=[],transito=[],filas=[])
    if VM: vag=[]
    # ---- mobiliário e ambulantes atrás da grade ----
    ocup=[]; prox=[0,0]; TIPOS=(['coco','queijo','milho','sorvete','banca','orelhao','banco','lixeira','lixeira','vaso','vaso','caramelo','caramelo','moto_0','moto_1','banco'] if not OL else ['coco','queijo','milho','sorvete','banco','lixeira','vaso','vaso','caramelo','caramelo'])
    if k=='santo_amaro': TIPOS=['vaso','vaso','banco','vaso','caramelo']
    if k=='novo_cais': TIPOS+=['banco','banco','vaso','vaso']
    if BV: TIPOS+=['coco','coco','queijo','sorvete']
    LARG=dict(coco=1.3,queijo=1.3,milho=1.3,sorvete=1.3,banca=2.1,banco=1.1,vaso=.6,caramelo=.5,moto_0=1.,moto_1=1.,orelhao=.6,lixeira=.5)
    arv=cKDTree(np.array([[q[1],q[2]] for q in inst])) if inst else None; passo=(26 if TR else 13 if k=='derby' else 17)//2
    for q,s in enumerate((-1,1)):
        i=8+q*3
        while i<n-8:
            i+=rg.randint(passo-3,passo+4)
            if i>=n-8: break
            if VM or naponte[i] or not bar[i,q] or i in IMs: continue
            t=rg.choice(TIPOS); r=LARG[t]; p=C[i]+NR[i]*s*(hw[i]+CALC+.35+r+(.5 if t=='banca' else 0)); P=Point(p)
            if not livre(p,r+.1) or not terra_.contains(P) or ruas.contains(P) or not longe_(p,i,r*.8) or arv is not None and arv.query(p)[0]<r+.5: continue
            f=-NR[i]*s; an=math.atan2(f[0],f[1]); an+=rg.uniform(-.5,.5) if t=='caramelo' else 0; an+=math.pi if t=='caramelo' else 0
            inst.append([t,float(p[0]),float(p[1]),y_(p)+.1,1.0 if t!='caramelo' else rg.uniform(.9,1.1),an]); ocup.append((p[0],p[1],r))
    if ocup:
        T=cKDTree(np.array([(a,b) for a,b,_ in ocup])); d,j=T.query(np.array([[a,c] for a,_,c,_ in publico])) if publico else ([],[])
        publico[:]=[u for u,dd,jj in zip(publico,d,j) if dd>ocup[jj][2]+.35]
    # ---- calçadas livres para gente andando ----
    if not VM:
        for q,s in enumerate((-1,1)):
            ini=None
            for i in range(4,n-3):
                ok=False
                if i<n-4 and i not in IMs and not naponte[i] and bar[i,q]:
                    p=C[i]+NR[i]*s*(hw[i]+CALC+3.0); ok=livre(p,.45) and terra_.contains(Point(p)) and longe_(p,i,2.4) and not any(math.hypot(p[0]-a,p[1]-b)<c+.5 for a,b,c in ocup)
                if ok and ini is None: ini=i
                if not ok and ini is not None:
                    if i-ini>=8: out['passeio'].append([ini,i-1,s*(CALC+3.0)])
                    ini=None
    # ---- muros pintados fecham os vazios entre as casas ----
    if NB and k not in('novo_cais','santo_amaro'):
        for q,s in enumerate((-1,1)):
            i=6
            def pode(i):
                if i in IMs or naponte[i] or not bar[i,q]: return False
                p=C[i]+NR[i]*s*(hw[i]+CALC+4.3); P=Point(p); return not G['visao'].contains(P) and livre(p,.4) and terra_.contains(P) and not ruas.buffer(0).contains(P) and not GR.contains(P) and not PRA.contains(P) and longe_(p,i,3.9)
            ok=[pode(i) for i in range(n)]
            while i<n-8:
                if not ok[i]: i+=1; continue
                j=i
                while j<n-8 and ok[j] and j-i<rg.randint(9,22): j+=1
                if j-i>=4:
                    c=rg.choice(MUROS); h=rg.uniform(1.9,2.6); L=[C[a]+NR[a]*s*(hw[a]+CALC+4.3) for a in range(i,j+1)]; m.no=f'muro_{i//48}_{q}'; u=0
                    for a,b in zip(L,L[1:]):
                        l=math.hypot(*(b-a)); 
                        if l<.2 or l>4: continue
                        A,B=(a,b) if s<0 else (b,a); y0,y1=y_(A)-.3,y_(B)-.3; hh=h+.3; nn=np.array([(B-A)[1],0,-(B-A)[0]]); q4=[(A[0],y0,A[1]),(B[0],y1,B[1]),(B[0],y1+hh,B[1]),(A[0],y0+hh,A[1])]; v=np.cross(np.subtract(q4[1],q4[0]),np.subtract(q4[3],q4[0])); al=-NR[i]*s
                        if v[0]*al[0]+v[2]*al[1]<0: q4=[q4[1],q4[0],q4[3],q4[2]]
                        m.quad('parede',*q4,c); m.quad('parede',q4[1],q4[0],q4[3],q4[2],c); an=math.atan2(-(b-a)[1],(b-a)[0]); mm=(a+b)/2; m.caixa('concreto',(mm[0],y_(mm)+h+.04,mm[1]),(l+.1,.1,.26),'#efeae0',an,faces='YxXzZ')
                    if j-i>=6 and rg.random()<.75:      # mural pintado
                        w=(i+j)//2; e=L[-1]-L[0]; l=math.hypot(*e); p=C[w]+NR[w]*s*(hw[w]+CALC+4.3); ez=-NR[w]*s; ex=np.array([ez[1],-ez[0]]); t=rg.choice(FRASES); a=min(1.15,l*.62/(1.04*len(t))); cs=rg.sample(['#e4262c','#1f64d6','#1fa34a','#ffc713','#8e2fc4','#ff5fa2'],4); reto=float(np.abs((np.array(L)-p)@ez).max())
                        if reto<.12:
                            with m.com(np.c_[[ex[0],0,ex[1]],[0,1,0],[ez[0],0,ez[1]]],(p[0],y_(p),p[1])):
                                for z_ in range(4): m.caixa('tinta',(0,.35+z_*.10,.012),(l*.8,.09,.012),cs[z_],faces='Z')
                                texto(m,'tinta',t,a,.02,cs)
                i=j+rg.randint(1,3)
    # ---- fiação entre os postes do mesmo lado ----
    if (NB or TR or k=='pontes' or BV) and not VM and k not in('santo_amaro','novo_cais'):      # no Novo Cais a rede é enterrada
        PO={-1:[],1:[]}
        for t,x,z,y,_,_ in [q for q in inst if q[0]=='poste']: d_,i=tr.query((x,z)); PO[1 if (np.array([x,z])-C[i])@NR[i]>0 else -1].append((int(i),x,y,z))
        for s,L in PO.items():
            for (i,xa,ya,za),(j,xb,yb,zb) in zip(L,L[1:]):
                l=math.hypot(xb-xa,zb-za)
                if l>62 or i in IMs or j in IMs: continue
                m.no=f'fios_{i//48}'
                for h,of,sg in((7.4,0,.55),(7.05,.10,.7),(6.7,-.06,.85)):
                    P=[(xa+(xb-xa)*t+of,ya+h+(yb-ya)*t-sg*4*t*(1-t),za+(zb-za)*t+of) for t in np.linspace(0,1,7)]; m.tubo('ferro',P,.022,'#1d1f22',3,False)
    # ---- carros parados e trânsito das ruas em volta ----
    if not OL:
        LR=G['LR']; cor_ja=corr.buffer(3.2); shapely.prepare(cor_ja); por={}
        for r,g in zip(G['rs'],G['gs']):
            if r['subtype']!='road' or r['class'] not in LR or r['class'] in('service','pedestrian','unknown') or not g.intersects(G['reg']): continue
            if VM and (G['nome'](r) or '').startswith(('Via Mangue','Viaduto','Ponte')) or G['rotas'].eh_ponte(r): continue
            por.setdefault((G['nome'](r) or str(r['id']) if 'id' in r else G['nome'](r),r['class']),[]).append(g)
        nc=0; est=[]
        for (nm,cl),L in por.items():
            g=shapely.union_all(L).intersection(G['reg']); g=linemerge(g) if g.geom_type=='MultiLineString' else g; w=LR[cl]
            for ln in ([g] if g.geom_type=='LineString' else [q for q in getattr(g,'geoms',[]) if q.geom_type=='LineString']):
                f=ln.difference(corr.buffer(2.4))
                for p in ([f] if f.geom_type=='LineString' else [q for q in getattr(f,'geoms',[]) if q.geom_type=='LineString']):
                    if p.length<26: continue
                    ds=tr.query(np.array([p.interpolate(t).coords[0][:2] for t in np.arange(0,p.length,12)]))[0]
                    if ds.min()>95: continue
                    q=shapely.segmentize(p.simplify(.6),9); c=np.asarray(q.coords)[:,:2]; e0,e1=[tr.query(c[t])[0] for t in(0,-1)]
                    if p.length>150 and cl in('primary','secondary','tertiary','trunk','residential','unclassified') and all(terra_.buffer(1).contains(Point(v)) for v in c[::6]): out['transito'].append(dict(w=w,lat=0. if p.distance(corr)<w/2+2.2 else round(w*.25,2),p=[[round(float(a),1),round(y_((a,b))+.03,2),round(float(b),1)] for a,b in c]))
                    elif min(e0,e1)<30:      # rua fechada pela corrida: fila de carros esperando
                        v=c if e0<e1 else c[::-1]; ln2=LineString(v); 
                        for t in range(rg.randint(1,3)):
                            a=3.4+t*5.4
                            if a+3>ln2.length: break
                            p0=np.array(ln2.interpolate(a).coords[0]); p1=np.array(ln2.interpolate(a+2).coords[0]); dr=(p0-p1)/2; lat=np.array([-dr[1],dr[0]])*(w*.24 if w>6 else 0); est.append((p0+lat,dr))
                    if cl in('residential','tertiary','unclassified') and w>=7:
                        for a in np.arange(9,p.length-8,6.2):
                            if rg.random()<.62: continue
                            p0=np.array(p.interpolate(a).coords[0][:2]); p1=np.array(p.interpolate(a+1).coords[0][:2]); dr=p1-p0; lat=np.array([-dr[1],dr[0]])*(w/2-1.05)*rg.choice((-1,1)); est.append((p0+lat,dr))
        ja=[]
        for p,dr in est:
            d_=tr.query(p)[0]
            if d_>70 or cor_ja.contains(Point(p)) or not livre(p,1.15) or not terra_.contains(Point(p)) or any(math.hypot(p[0]-a,p[1]-b)<4.9 for a,b in ja): continue
            ja.append((p[0],p[1])); inst.append([f'carro_{rg.randint(0,5)}',float(p[0]),float(p[1]),y_(p)+.02,1.0,math.atan2(-dr[0],-dr[1])]); nc+=1
        out['transito'].sort(key=lambda q:-len(q['p'])*(1 if q['lat'] else 3)); out['transito']=out['transito'][:26]
    print('vida: mobiliário',len(ocup),'carros parados',0 if OL else nc,'trânsito',len(out['transito']),'passeios',len(out['passeio']),flush=True); out.pop('filas'); return out
