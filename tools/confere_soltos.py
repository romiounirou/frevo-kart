#!/usr/bin/env python3
"""tools/confere_soltos.py [pista ...] [--m=3] : procura o que flutua. Peças encostadas umas nas outras formam um conjunto, e todo conjunto tem de tocar o chão.
Mostra cada conjunto solto: onde está, o tamanho, a altura do chão e a distância da rua. Sem nomes, confere todas as pistas; --m é o tamanho mínimo, em decímetros.
Não olha o que é repetido pelo jogo (árvores, postes, barracas), só o que está esculpido na pista."""
import json,os,struct,sys
import numpy as np,shapely
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
B=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); CT={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}; MODELO={'retornos':'via_mangue'}
CHAO=('chao','pista','meiofio','cais'); CEU=('longe','fio','ave','nuvem','heli','aviao','balao','bandeir')      # onde se pisa, e o que não entra na conta
FOLGA=.45; PERTO=.9      # a que distância duas peças ainda se encostam (o fundo escuro das janelas fica a uns 40 cm da parede) e quanto falta para pisar no chão
def le(arq):
    b=open(arq,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=memoryview(b)[28+n:]
    def ac(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=np.dtype('<'+CT[a['componentType']]); c=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); p=v.get('byteStride') or t.itemsize*c
        if p==t.itemsize*c: return np.frombuffer(d,t,a['count']*c,o).reshape(-1,c)
        r=np.frombuffer(d,'u1',p*(a['count']-1)+t.itemsize*c,o); return r[np.arange(a['count'])[:,None]*p+np.arange(t.itemsize*c)].copy().view(t).reshape(-1,c)
    for no in j['nodes']:
        if 'mesh' not in no: continue
        T=np.array(no.get('translation',(0,0,0)),float)
        for p in j['meshes'][no['mesh']]['primitives']: yield no['name'],j['materials'][p['material']]['name'] if 'material' in p else '',ac(p['attributes']['POSITION'])[:,:3].astype(float)+T,ac(p['indices']).reshape(-1,3).astype(np.int64)
def pedacos(P,I):
    """caixas dos pedaços ligados e o ponto mais baixo de cada um"""
    c=np.round((P-P.min(0))*500).astype(np.int64); m=c.max(0)+1; _,k=np.unique((c[:,0]*m[1]+c[:,1])*m[2]+c[:,2],return_inverse=True); J=k[I]; n=k.max()+1; e=np.r_[J[:,[0,1]],J[:,[1,2]]]; _,r=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),shape=(n,n)),directed=False)
    u,q=np.unique(r[k[I].ravel()],return_inverse=True); q=q.ravel(); V=P[I.ravel()]; A=np.full((len(u),3),1e9); Z=-A; np.minimum.at(A,q,V); np.maximum.at(Z,q,V); o=np.lexsort((V[:,1],q)); pri=np.r_[True,q[o][1:]!=q[o][:-1]]; return A,Z,V[o[pri]],q[::3]
def casinhas(T,q,c0,lado=.42):
    """em que casinhas de FOLGA cada peça tem superfície: corta ao meio os triângulos com lado maior que 'lado' e anota onde caem as pontas. Sai sem repetição, num número só por par de casinha e peça"""
    K=[]
    def anota(V,q): c=((V-c0)/FOLGA).astype(np.int64); K.append(np.unique((((c[:,0]<<TY)|c[:,1])<<TZ|c[:,2])<<TQ|q))
    T=T.astype(np.float32)
    while len(T):
        d=T[:,[1,2,0]]-T; e=(d*d).sum(2); m=e.max(1)>lado*lado; f=~m
        if f.any(): anota(T[f].reshape(-1,3),np.repeat(q[f],3))
        T=T[m]; q=q[m]; i=e[m].argmax(1); r=np.arange(len(T)); a,b,c=T[r,i],T[r,(i+1)%3],T[r,(i+2)%3]; h=(a+b)/2; T=np.r_[np.stack([a,h,c],1),np.stack([h,b,c],1)]; q=np.r_[q,q]
    return np.unique(np.concatenate(K)) if K else np.zeros(0,np.int64)
TY,TZ,TQ=10,15,20      # bits da altura, do z e do número da peça: cabe um mapa de 14 km, 460 m de altura e um milhão de peças
def confere(k,minimo,alcance=45.):
    J=json.load(open(f'{B}/dados/pista_{k}.json')); rua=cKDTree(np.c_[J['x'],J['z']]); A=[];Z=[];F=[];N=[];chao=[];nq=0; K=[]; c0=np.array([min(J['x']),min(J['y']),min(J['z'])],np.float32)-[2000,90,2000]
    for no,mat,P,I in le(f'{B}/modelos/pista_{MODELO.get(k,k)}.glb'):
        if no.startswith(CHAO): chao.append(P[I].astype(np.float32)); continue
        if no.startswith(CEU) or len(I)==0: continue
        a,z,f,q=pedacos(P,I); dq=np.full(len(a),9e9); np.minimum.at(dq,q,rua.query(P[:,[0,2]])[0][I].min(1)); fica=dq<alcance      # a peça inteira, se alguma ponta dela está perto da rua
        if not fica.any(): continue
        I=I[fica[q]]; q=(np.cumsum(fica)-1)[q[fica[q]]]; a,z,f=a[fica],z[fica],f[fica]; K.append(casinhas(P[I],q+nq,c0))
        A.append(a); Z.append(z); F.append(f); N+=[(no,mat)]*len(a); nq+=len(a)
    A,Z,F=map(np.concatenate,(A,Z,F)); T=np.concatenate(chao).astype(float); T=T[np.abs(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])[:,1])>1e-6]; T=T[rua.query(T[:,:,[0,2]].mean(1))[0]<alcance+15]
    ta=shapely.STRtree(shapely.polygons(T[:,:,[0,2]])); i,t=ta.query(shapely.points(F[:,[0,2]]),'intersects'); a,b,c=T[t,0],T[t,1],T[t,2]; n=np.cross(b-a,c-a); y=a[:,1]-(n[:,0]*(F[i,0]-a[:,0])+n[:,2]*(F[i,2]-a[:,2]))/n[:,1]; alto=np.full(len(A),9e9); np.minimum.at(alto,i,np.abs(F[i,1]-y)); sob=np.full(len(A),9e9); m=y<F[i,1]+.05; np.minimum.at(sob,i[m],(F[i,1]-y)[m])
    pisa=(alto<PERTO)|(sob>8e9)      # ou pisa, ou está fora do terreno desenhado (sob a rua, no mar)
    K=np.unique(np.concatenate(K)); Q=K&((1<<TQ)-1); x,y,z=K>>(TQ+TZ+TY),K>>(TQ+TZ)&((1<<TY)-1),K>>TQ&((1<<TZ)-1); del K; L=[]
    for a in(0,1):      # quem cai na mesma casa de duas casinhas de lado se encosta; a grade é deslocada de todos os jeitos, para nenhum par de vizinhas ficar separado
        for b in(0,1):
            for c in(0,1):
                u=np.sort((((((x+a)>>1)<<TY)|((y+b)>>1))<<TZ|((z+c)>>1))<<TQ|Q); v=u&((1<<TQ)-1); u>>=TQ; m=(u[1:]==u[:-1])&(v[1:]!=v[:-1]); L.append(np.unique(v[:-1][m]<<TQ|v[1:][m]))
    L=np.unique(np.concatenate(L)); _,g=connected_components(coo_matrix((np.ones(len(L)),(L>>TQ,L&((1<<TQ)-1))),shape=(len(A),len(A))),directed=False); ok=np.zeros(g.max()+1,bool); ok[g[pisa]]=True; R=[]
    for q in np.unique(g[~ok[g]]):
        s=np.where(g==q)[0]; a,z=A[s].min(0),Z[s].max(0); t=(z-a).max()
        if t<minimo: continue
        c=(a+z)/2; d=float(rua.query(c[[0,2]])[0])
        if d>alcance-12: continue      # perto do limite, a peça perde as vizinhas que ficaram de fora
        R.append((d,t,float(sob[s].min()),c.round(1).tolist(),sorted({N[v] for v in s})[:4],len(s)))
    print(f'SOLTOS {k}:','NENHUM' if not R else len(R),f'({len(A)} peças)',flush=True)
    for d,t,h,c,n,q in sorted(R)[:40]: print(f'    a {d:.0f} m da rua, {t:.1f} m de tamanho, {h:.1f} m acima do chão, em {c}:',', '.join(f'{x}/{y}' for x,y in n),f'({q} peças)')
    return len(R)
if __name__=='__main__':
    m=next((float(a[4:])/10 for a in sys.argv[1:] if a.startswith('--m=')),.3); L=[a for a in sys.argv[1:] if not a.startswith('--')] or sorted(f[6:-5] for f in os.listdir(f'{B}/dados') if f.startswith('pista_') and f.endswith('.json'))
    sys.exit(1 if sum(confere(k,m) for k in L) else 0)
