"""Linha de corrida (menor curvatura) e velocidade de referência para a IA -> grava 'linha' e 'raio' no JSON."""
import json,glob,os,sys,numpy as np
D=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'dados')
for a in [f'{D}/pista_{k}.json' for k in sys.argv[1:]] or sorted(glob.glob(D+'/pista_*.json')):
    J=json.load(open(a)); C=np.c_[J['x'],J['z']]; n=len(C); hw=np.array(J['hw'])-1.5; F=J['fechado']
    r=lambda A,k:np.roll(A,k,0) if F else (np.r_[A[:1].repeat(k,0),A[:-k]] if k>0 else np.r_[A[-k:],A[-1:].repeat(-k,0)])
    T=r(C,-1)-r(C,1); T/=np.maximum(np.hypot(*T.T),1e-6)[:,None]; N=np.c_[-T[:,1],T[:,0]]; o=np.zeros(n)
    for passo in(16,8,4,2,1):
        for _ in range(500):
            P=C+N*o[:,None]; M=(r(P,passo)+r(P,-passo))/2; o=np.clip(o+.5*np.einsum('ij,ij->i',M-P,N),-hw,hw)
    P=C+N*o[:,None]; k=4; A,B=r(P,k),r(P,-k); a1,b1,c1=np.hypot(*(P-A).T),np.hypot(*(B-P).T),np.hypot(*(B-A).T); ar=np.abs((P-A)[:,0]*(B-A)[:,1]-(P-A)[:,1]*(B-A)[:,0])/2; R=a1*b1*c1/np.maximum(4*ar,1e-3); R=np.clip(R,5,400)
    if not F: R[:12]=400; R[-12:]=400
    J['linha']=[round(float(v),2) for v in o]; J['raio']=[round(float(v),1) for v in R]; json.dump(J,open(a,'w'),ensure_ascii=False,separators=(',',':')); print(os.path.basename(a),'raio mínimo da linha',R.min().round(1),'média',np.median(R))
