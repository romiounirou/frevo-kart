"""tools/reduz_ceus.py pasta [largura]: reduz os céus .hdr (Radiance RGBE) no lugar, para o pacote do Android.
O limite de tamanho do importador do Godot não serve: ele não sabe reduzir RGBE9995 e devolve uma imagem toda preta."""
import sys,glob,numpy as np
from fractions import Fraction
def le(f):
    b=open(f,'rb').read(); i=b.index(b'\n\n')+2; j=b.index(b'\n',i); t=b[i:j].split(); h,w=int(t[1]),int(t[3]); d=np.frombuffer(b,np.uint8,offset=j+1); p=0
    if len(d)==h*w*4: o=d.reshape(h,w,4)
    else:
        o=np.empty((h,w,4),np.uint8); d=d.tobytes()
        for y in range(h):
            assert d[p]==2 and d[p+1]==2; p+=4
            for c in range(4):
                x=0; l=bytearray()
                while len(l)<w:
                    n=d[p]; p+=1
                    if n>128: l+=bytes([d[p]])*(n-128); p+=1
                    else: l+=d[p:p+n]; p+=n
                o[y,:,c]=np.frombuffer(bytes(l),np.uint8)
    e=o[...,3].astype(int); return o[...,:3].astype('f4')*np.where(e>0,np.ldexp(1.0,e-136),0)[...,None].astype('f4')
def grava(f,a):
    m=np.maximum(a.max(-1),1e-32); k,e=np.frexp(m); s=k*256/m; o=np.empty(a.shape[:2]+(4,),np.uint8); o[...,:3]=np.clip(a*s[...,None],0,255); o[...,3]=np.clip(e+128,0,255)
    open(f,'wb').write(b'#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n'%a.shape[:2]+o.tobytes())
if __name__=='__main__':
    L=int(sys.argv[2]) if len(sys.argv)>2 else 2048
    for f in sorted(glob.glob(sys.argv[1]+'/*.hdr')):
        a=le(f); h,w=a.shape[:2]; q=Fraction(L,w); n,k=q.numerator,q.denominator
        if q<1: a=a.repeat(n,0).repeat(n,1); H,W=a.shape[0]//k,a.shape[1]//k; a=a[:H*k,:W*k].reshape(H,k,W,k,3).mean((1,3)); grava(f,a)
        print(f.split('/')[-1],(w,h),'->',a.shape[1::-1],'média %.3f'%le(f).mean())
