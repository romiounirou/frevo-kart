"""Sombras leves dos karts: funde cada kart numa malha só, de uns 2.500 triângulos, um pouco encolhida, e grava modelos/sombra_<piloto>.glb.
Um kart completo tem umas 40 superfícies, e cada uma era redesenhada em cada nível da sombra do sol."""
import json, struct, os, sys, numpy as np, fast_simplification
R=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'modelos'); ALVO=2500
TP={5126:('f4',1),5123:('u2',65535),5122:('i2',32767),5125:('u4',1),5121:('u1',255),5120:('i1',127)}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def le(f):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; J=json.loads(b[20:20+n]); return J,b[28+n:]
def acc(J,B,i):
    a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; t,m=TP[a['componentType']]; k=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride') or k*np.dtype(t).itemsize
    raw=np.frombuffer(B,'u1',count=st*(a['count']-1)+k*np.dtype(t).itemsize,offset=o); x=np.stack([np.ndarray((a['count'],),'<'+t,raw.data,q*np.dtype(t).itemsize,(st,)) for q in range(k)],-1); return x/m if a.get('normalized') else x
def mat(n):
    if 'matrix' in n: return np.array(n['matrix']).reshape(4,4).T
    x,y,z,w=n.get('rotation',[0,0,0,1]); Q=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); M=np.eye(4); M[:3,:3]=Q*np.array(n.get('scale',[1,1,1])); M[:3,3]=n.get('translation',[0,0,0]); return M
def faz(pid):
    J,B=le(f'{R}/kart_{pid}.glb'); V=[];F=[];o=0
    def anda(i,M):
        nonlocal o
        n=J['nodes'][i]; M=M@mat(n)
        if 'mesh' in n:
            for p in J['meshes'][n['mesh']]['primitives']:
                v=acc(J,B,p['attributes']['POSITION']).astype(float); f=acc(J,B,p['indices']).astype(np.int64).reshape(-1,3); V.append(v@M[:3,:3].T+M[:3,3]); F.append(f+o); o+=len(v)
        for c in n.get('children',[]): anda(c,M)
    for i in J['scenes'][J.get('scene',0)]['nodes']: anda(i,np.eye(4))
    v=np.concatenate(V); f=np.concatenate(F); k,inv=np.unique(np.round(v/.004).astype(int),axis=0,return_inverse=True); v2=np.zeros((len(k),3)); np.add.at(v2,inv.ravel(),v); v2/=np.bincount(inv.ravel())[:,None]; f=inv.ravel()[f]; f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]
    v,f=fast_simplification.simplify(v2.astype('f4'),f.astype('i4'),target_count=ALVO,agg=9); fn=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); vn=np.zeros_like(v); [np.add.at(vn,f[:,q],fn) for q in range(3)]; vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-9; v=(v-vn*.022).astype('<f4'); ix=f.astype('<u2').ravel()
    pb=v.tobytes(); ib=ix.tobytes(); ib+=b'\0'*(-len(ib)%4); G={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"name":"sombra","mesh":0}],"meshes":[{"name":"sombra","primitives":[{"attributes":{"POSITION":0},"indices":1}]}],"buffers":[{"byteLength":len(pb)+len(ib)}],"bufferViews":[{"buffer":0,"byteOffset":0,"byteLength":len(pb),"target":34962},{"buffer":0,"byteOffset":len(pb),"byteLength":len(ix)*2,"target":34963}],"accessors":[{"bufferView":0,"componentType":5126,"count":len(v),"type":"VEC3","min":v.min(0).tolist(),"max":v.max(0).tolist()},{"bufferView":1,"componentType":5123,"count":len(ix),"type":"SCALAR"}]}
    j=json.dumps(G).encode(); j+=b' '*(-len(j)%4); c=pb+ib; open(f'{R}/sombra_{pid}.glb','wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(c))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(c),b'BIN\0')+c); print(pid,len(f),'triângulos')
for p in sys.argv[1:] or sorted(x[5:-4] for x in os.listdir(R) if x.startswith('kart_') and x.endswith('.glb')): faz(p)
