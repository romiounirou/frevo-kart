"""Palcos da abertura: um pedaço curto de cada circuito, para a cena abrir rápido e pesar pouco.
Uso: python3 tools/13_palcos.py      lê modelos/pista_*.glb e dados/pista_*.json; grava modelos/abre_*.glb e dados/abre_*.json
Cada palco: circuito, pontos da rua (s) de onde a câmera olha, alcance do detalhe e alcance do resto, em metros."""
import json,os,struct,sys,numpy as np
from collections import defaultdict
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PALCOS={'aurora':('pontes',[8,30,52],36,95),'jaqueira':('jaqueira',[96,112,128],46,120),'olinda':('olinda',[1170,1200,1230,1260,1290],38,110),'mangue':('via_mangue',[3290,3310],36,120),'praia':('boa_viagem',[405,420],40,120)}
MIUDO=('fach','enfeite','muro','fios','meiofio','gradil','corrimao','esquadria','varanda','marca')
FORA=('barreira','alca')      # contenções de corrida não entram na cena
CT={5120:'i1',5121:'u1',5122:'i2',5123:'u2',5125:'u4',5126:'f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def abre(f): d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; return json.loads(d[20:20+n]),d[28+n:]
def le(g,b,i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; dt=np.dtype('<'+CT[a['componentType']]); c=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); p=v.get('byteStride') or dt.itemsize*c
    if p==dt.itemsize*c: return np.frombuffer(b,dt,a['count']*c,o).reshape(-1,c)
    r=np.frombuffer(b,'u1',p*(a['count']-1)+dt.itemsize*c,o); ix=np.arange(a['count'])[:,None]*p+np.arange(dt.itemsize*c); return r[ix].copy().view(dt).reshape(-1,c)
def faz(nome):
    k,ss,rd,rl=PALCOS[nome]; g,b=abre(f'{R}/modelos/pista_{k}.glb'); J=json.load(open(f'{R}/dados/pista_{k}.json')); q=J['passo'] if not J['fechado'] else J['comprimento']/len(J['x'])
    C=np.array([(J['x'][int(s/q)],J['z'][int(s/q)]) for s in ss]); N=len(J['x'])
    dist=lambda P:np.sqrt(((P[:,None,:]-C[None])**2).sum(2)).min(1)
    blob=bytearray(); bv=[];ac=[];meshes=[];nodes=[];usa={};mats=[];tri=0; por=defaultdict(int)
    def put(a,ref,alvo,mm=False):
        while len(blob)%4: blob.append(0)
        d={q:ref[q] for q in('componentType','type','normalized') if q in ref}; d.update(bufferView=len(bv),count=len(a)); v=dict(buffer=0,byteOffset=len(blob),byteLength=a.nbytes,target=alvo)
        if alvo==34962 and a.dtype.itemsize*a.shape[1]!=NC[ref['type']]*np.dtype(CT[ref['componentType']]).itemsize or 'byteStride' in g['bufferViews'][ref['bufferView']]: v['byteStride']=a.dtype.itemsize*a.shape[1]
        if mm: d['min']=a.min(0).tolist(); d['max']=a.max(0).tolist()
        bv.append(v); blob.extend(a.tobytes()); ac.append(d); return len(ac)-1
    for no in g['nodes']:
        n=no['name']; tp=n.split('_')[0].rstrip('0123456789L')
        if n.startswith(FORA): continue
        T=np.array(no.get('translation',(0,0,0)),float); pr=[]
        for p in g['meshes'][no['mesh']]['primitives']:
            P=le(g,b,p['attributes']['POSITION']); I=le(g,b,p['indices']).reshape(-1,3); X=P[I][:,:,[0,2]]+T[[0,2]]; c=X.mean(1); d=dist(c); tam=np.abs(X-c[:,None]).max((1,2)); lim=rd if n.startswith(MIUDO) else rl; ok=d-tam*(tp in('chao','pista'))<lim
            if tp in('longe','leste'): ok[:]=True
            if not ok.any(): continue
            I=I[ok]; u,inv=np.unique(I,return_inverse=True); at={}
            for a,i in p['attributes'].items():
                A=le(g,b,i)[u]; rf=g['accessors'][i]
                if rf['componentType'] in(5120,5121) and A.shape[1]==3: A=np.c_[A,np.zeros(len(A),A.dtype)]
                at[a]=put(np.ascontiguousarray(A),rf,34962,a=='POSITION')
            ix=inv.reshape(-1,1).astype('<u2' if len(u)<65536 else '<u4'); m=p['material']
            if m not in usa: usa[m]=len(mats); mats.append(g['materials'][m])
            pr.append(dict(attributes=at,indices=put(ix,dict(componentType=5123 if len(u)<65536 else 5125,type='SCALAR',bufferView=g['accessors'][p['indices']]['bufferView']),34963),material=usa[m])); tri+=len(I); por[tp]+=len(I)
        if pr: d=dict(name=n,mesh=len(meshes)); meshes.append(dict(name=n,primitives=pr)); nodes.append(d); 
        if pr and T.any(): nodes[-1]['translation']=T.tolist()
    for v in bv:
        if v['target']==34963: v.pop('byteStride',None)
    G=dict(asset=g['asset'],extensionsUsed=g.get('extensionsUsed',[]),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=mats,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(blob)+(-len(blob)%4))]); j=json.dumps(G,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); blob+=b'\0'*(-len(blob)%4)
    a=f'{R}/modelos/abre_{nome}.glb'; open(a,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(blob))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(blob),0x004E4942)+blob)
    perto=lambda L,ix,iz,lim:[q for q in L if min(np.hypot(float(q[ix])-C[:,0],float(q[iz])-C[:,1]))<lim]
    J['inst']=perto(J['inst'],1,2,130); J['publico']=perto(J['publico'],0,2,60)
    for q in('caixas','turbos','moedas','pocas','lombadas','placas','marcos','varandas'): J[q]=[]
    J['sombra']={}; J['mapa']=''
    json.dump(J,open(f'{R}/dados/abre_{nome}.json','w'),ensure_ascii=False,separators=(',',':')); print(nome,round(os.path.getsize(a)/1e6,1),'MB',tri,'triângulos',len(J['inst']),'instâncias',round(os.path.getsize(f'{R}/dados/abre_{nome}.json')/1e3),'KB',sorted(por.items(),key=lambda t:-t[1])[:9],flush=True)
if __name__=='__main__':
    for n in sys.argv[1:] or PALCOS: faz(n)
