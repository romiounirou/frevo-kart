"""Confere se há alguma coisa de pé dentro da rua: placas, postes, mobiliário e qualquer peça do cenário entre 35 cm e 3 m do asfalto.
Uso: python3 tools/confere_rua.py [pista ...]   -> termina com erro se achar algo"""
import json,sys,os,struct,collections,numpy as np
from scipy.spatial import cKDTree
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); MODELO={'retornos':'via_mangue'}; FOLGA=.15
# raio de cada peça no chão; o que pode ficar na rua fica fora da lista
RAIO=dict(poste=.15,poste_colonial=.2,poste_ponte=.2,poste_duplo=.2,jarro_amarelo=.6,placa=.06,placa_tubarao=.1,banca=1.2,orelhao=.4,lixeira=.3,banco=.5,vaso=.4,coqueiro=.25,arvore=.35,mangueira=.4,imperial=.3,baoba=1.5,caramelo=.3,queijo=.7,coco=.7,milho=.7,sorvete=.7,tenda_verde=1.35,tenda_verde_b=1.35,tenda_azul=1.35,tenda_clara=1.35,tenda_tapioca=1.2,mesa_sol=1.15)
ALTO=('enfeite','fios','portico','largada','galeria')      # passa por cima de propósito
def le(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
    def ac(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:'f4',5125:'u4',5123:'u2'}[a['componentType']]; k={'VEC3':3,'SCALAR':1}[a['type']]; return np.frombuffer(d,t,a['count']*k,v['byteOffset']).reshape(-1,k)
    for no in j['nodes']:
        for p in j['meshes'][no['mesh']]['primitives']: yield no['name'],j['materials'][p['material']]['name'],ac(p['attributes']['POSITION'])+np.array(no.get('translation',[0,0,0])),ac(p['indices']).reshape(-1,3)
def confere(k):
    J=json.load(open(f'{R}/dados/pista_{k}.json')); C=np.c_[J['x'],J['z']]; y=np.array(J['y']); hw=np.array(J['hw']); n=len(C); F=J['fechado']
    q=np.concatenate([C[:-1]+(C[1:]-C[:-1])*t for t in(0,.25,.5,.75)]); idx=np.tile(np.arange(n-1),4)
    if F: q=np.r_[q,[C[-1]+(C[0]-C[-1])*t for t in(.25,.5,.75)]]; idx=np.r_[idx,[n-1]*3]
    T=cKDTree(q); achou=[]
    def dentro(P,r=0.): d,i=T.query(P); return hw[idx[i]]-d+r,idx[i]
    for nm,x,yy,z,a in J['placas']:
        e,i=dentro([x,z],.06+FOLGA)
        if e>0 and abs(yy-y[i])<3: achou.append(('placa de rua',nm,int(i*J['passo']),round(float(e),2)))
    for q_ in J['inst']:
        if q_[0] in RAIO:
            e,i=dentro([q_[1],q_[2]],RAIO[q_[0]]+FOLGA*.5)
            if e>0 and abs(q_[3]-y[i])<3: achou.append(('peça',q_[0],int(i*J['passo']),round(float(e),2)))
    g=collections.defaultdict(list)
    for no,mat,P,I in le(f'{R}/modelos/pista_{MODELO.get(k,k)}.glb'):
        if mat in('pista','agua','bandeirinha'): continue
        A=P[I]; w=np.linalg.norm(A.max(1)-A.min(1),axis=1); S=[A.mean(1)]+[A[:,v]*.9+A.mean(1)*.1 for v in range(3)]
        for v in range(3): S+=[A[:,v]*(1-t)+A[:,(v+1)%3]*t for t in(.25,.5,.75)]
        S=np.stack(S,1); d,i=T.query(S[:,:,[0,2]].reshape(-1,2),distance_upper_bound=16); ok=np.isfinite(d); i=np.where(ok,i,0); ii=idx[i]; h=S[:,:,1].reshape(-1)-y[ii]; ru=ok&(d<hw[ii]-.25)&(h>.35)&(h<2.6)
        for q_ in np.where(ru)[0]: g[no.split('_')[0]+'/'+mat].append((int(ii[q_]*J['passo']),round(float(hw[ii[q_]]-d[q_]),2)))
        # peças grandes: corta cada triângulo em várias alturas e percorre o corte inteiro (um paredão pode atravessar a rua sem ter nenhum ponto de amostra nela)
        gr=np.where(w>.9)[0]
        if len(gr):
            B=A[gr]; c=B.mean(1); d0,i0=T.query(c[:,[0,2]]); q_=d0<w[gr]+12; B=B[q_]; y0=y[idx[i0[q_]]]
            for al in(.7,1.4,2.3,3.2,4.4):
                Y=B[:,:,1]-(y0+al)[:,None]; mx=(Y.max(1)>0)&(Y.min(1)<0); D=B[mx]; Yd=Y[mx]
                if not len(D): continue
                pt=[]
                for v in range(3):
                    a1,a2=Yd[:,v],Yd[:,(v+1)%3]; cr=(a1*a2)<0; z=np.where(cr,a1/np.where(cr,a1-a2,1),np.nan); pt.append(D[:,v]+(D[:,(v+1)%3]-D[:,v])*z[:,None])
                pt=np.stack(pt,1); val=~np.isnan(pt[:,:,0]); e2=val.sum(1)==2; pt=pt[e2]; val=val[e2]; o=np.argsort(~val,1,kind='stable')[:,:2]; s0=pt[np.arange(len(pt)),o[:,0]]; s1=pt[np.arange(len(pt)),o[:,1]]; ls=np.linalg.norm(s1-s0,axis=1); m_=np.maximum(2,np.ceil(ls/.35).astype(int)+1)
                if not len(m_): continue
                rp=np.repeat(np.arange(len(m_)),m_); of=np.concatenate([np.linspace(0,1,u) for u in m_]); X=s0[rp]+(s1[rp]-s0[rp])*of[:,None]; d,i=T.query(X[:,[0,2]],distance_upper_bound=16); ok=np.isfinite(d); i=np.where(ok,i,0); ii=idx[i]; h=X[:,1]-y[ii]; ru=ok&(d<hw[ii]-.25)&(h>.35)&(h<(2.6 if al<2.5 else 4.6)); nn_=no.split('_')[0]
                if al>2.5 and (nn_ in ALTO or mat in('ferro','bandeirinha')): continue
                for q2 in np.where(ru)[0]: g[nn_+'/'+mat+('' if al<2.5 else ' (alto)')].append((int(ii[q2]*J['passo']),round(float(hw[ii[q2]]-d[q2]),2)))
    for a,l in g.items():
        s=sorted(set(v[0] for v in l)); achou.append(('cenário',a,(s[:6],len(s)),max(v[1] for v in l)))
    return achou
if __name__=='__main__':
    ks=sys.argv[1:] or sorted(f[6:-5] for f in os.listdir(R+'/dados') if f.startswith('pista_')); ruim=0
    for k in ks:
        l=confere(k); ruim+=len(l); print(f'RUA {k}:','LIVRE' if not l else f'{len(l)} no caminho',flush=True)
        for a in l: print('   ',*a)
    sys.exit(1 if ruim else 0)
