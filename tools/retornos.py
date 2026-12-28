"""Volta do Mangue: circuito fechado na Via Mangue, indo por uma mão e voltando pela outra, pelos dois retornos reais do canteiro.
Traçado e posição dos retornos vêm do mapa; a largura jogável da Pista Leste e das alças foi aumentada para caberem oito karts."""
import json, math, os, random, numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
SUL=[(-34.89177,-8.1052),(-34.89179,-8.10527),(-34.8918,-8.10534),(-34.8918,-8.10538),(-34.89178,-8.10542),(-34.89174,-8.10544),(-34.89168,-8.10545),(-34.89156,-8.10542)]
NORTE=[(-34.88946,-8.0998),(-34.88968,-8.09962),(-34.8902,-8.09914),(-34.89024,-8.09912),(-34.89029,-8.09913),(-34.89033,-8.09917),(-34.89035,-8.09924),(-34.89034,-8.09927),(-34.88998,-8.09961)]
HA=3.9; CE,CD=.45,2.2
def _abre(C,raio):
    """suaviza só onde a curva é mais fechada que o raio pedido (circuito fechado)"""
    for _ in range(80):
        e=np.r_[C[-3:],C,C[:3]]; d1=(e[4:-2]-e[2:-4])/4; d2=(e[4:-2]-2*e[3:-3]+e[2:-4])/4; k=np.abs(d1[:,0]*d2[:,1]-d1[:,1]*d2[:,0])/np.maximum(np.hypot(*d1.T)**3,1e-6)
        if k.max()<1/raio: break
        w=np.clip(gaussian_filter1d((k>1/(raio+.5)).astype(float),3,mode='wrap')*4,0,1)[:,None]; C=C*(1-w)+np.c_[gaussian_filter1d(C[:,0],2.2,mode='wrap'),gaussian_filter1d(C[:,1],2.2,mode='wrap')]*w
    return C
def _passo(C,p=2.):
    Q=np.r_[C,C[:1]]; s=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; n=int(round(s[-1]/p)); t=np.linspace(0,s[-1],n,endpoint=False); return np.c_[np.interp(t,s,Q[:,0]),np.interp(t,s,Q[:,1])],s[-1]
class Volta:
    def __init__(v,loc): v.sul=np.array([loc(*q) for q in SUL]); v.norte=np.array([loc(*q) for q in NORTE])
    def alarga(v,QL,NL):
        """afasta a Pista Leste do canteiro entre os retornos; devolve o eixo e a janela (0 a 1)"""
        T=cKDTree(QL); a,b=sorted((int(T.query(v.norte[0])[1]),int(T.query(v.sul[-1])[1]))); i=np.arange(len(QL)); w=np.clip((i-(a-26))/20.,0,1)*np.clip(((b+26)-i)/20.,0,1); w=gaussian_filter1d(w*w*(3-2*w),4,mode='nearest'); v.a,v.b=a,b; return QL-NL*(1.9*w)[:,None],w
    def rota(v,C,QL,NL,hw,hwL):
        T=cKDTree(C); iN,iS=int(T.query(v.norte[-1])[1]),int(T.query(v.sul[0])[1]); O=QL+NL*.875      # leste: eixo puxado para o canteiro, onde a mureta é mais estreita
        P=np.r_[C[iN+3:iS-2],v.sul[1:-1],O[v.a+3:v.b-2][::-1],v.norte[1:-1]]; k=np.r_[np.zeros(iS-iN-5),np.ones(len(v.sul)-2),np.full(v.b-v.a-5,2),np.ones(len(v.norte)-2)]
        P,_=_passo(P,1.); P=np.c_[gaussian_filter1d(P[:,0],3,mode='wrap'),gaussian_filter1d(P[:,1],3,mode='wrap')]; P,_=_passo(P,2.); P=_abre(P,10.5); P,v.L=_passo(P,2.); v.C=P; v.n=len(P)
        e=np.r_[P[-1:],P,P[:1]]; D=e[2:]-e[:-2]; D/=np.hypot(*D.T)[:,None]; v.D=D; v.NR=np.c_[-D[:,1],D[:,0]]
        dC,iC=T.query(P); dO,iO=cKDTree(O).query(P); v.dC,v.iC,v.dO,v.iO=dC,iC,dO,iO; v.lado=np.where(np.minimum(dC,dO)>1.1,1,np.where(dC<dO,0,2)); h=np.where(v.lado==0,hw[iC],np.where(v.lado==2,hwL[iO]-.775,HA)); v.hw=gaussian_filter1d(h,5,mode='wrap')
        j=np.nonzero(v.lado==1)[0]; q=[Polygon([P[i]-v.NR[i]*(v.hw[i]+CE),P[i]+v.NR[i]*(v.hw[i]+1.65+.45),P[(i+1)%v.n]+v.NR[(i+1)%v.n]*(v.hw[(i+1)%v.n]+1.65+.45),P[(i+1)%v.n]-v.NR[(i+1)%v.n]*(v.hw[(i+1)%v.n]+CE)]).buffer(.03) for i in j]
        v.vao=shapely.union_all([Polygon([P[i]-v.NR[i]*(v.hw[i]-.1),P[i]+v.NR[i]*(v.hw[i]+1.5),P[(i+1)%v.n]+v.NR[(i+1)%v.n]*(v.hw[(i+1)%v.n]+1.5),P[(i+1)%v.n]-v.NR[(i+1)%v.n]*(v.hw[(i+1)%v.n]-.1)]).buffer(.03) for i in range(v.n)]); v.corr=shapely.union_all(q); shapely.prepare(v.vao); return v
    def altura(v,yt,yL):
        w=np.where(v.lado==1,0,1.); y=np.where(v.lado==0,yt[v.iC],yL[v.iO]); i=np.arange(v.n*3); W=np.tile(w,3)>0; v.y=gaussian_filter1d(np.interp(i,i[W],np.tile(y,3)[W])[v.n:2*v.n],4,mode='wrap'); 
    def desenha(v,G):
        """as duas alças: tabuleiro, asfalto e muretas"""
        fl,tab=G['fita_livre'],G['tabuleiro']; fixo=shapely.union_all([G['corr'],G['corrL']]).buffer(-.1); shapely.prepare(fixo); i=0; R=np.roll
        z=int(np.nonzero(v.lado==0)[0][len(np.nonzero(v.lado==0)[0])//2]); Q,N,Y,h,l=[R(a,-z,0) for a in(v.C,v.NR,v.y,v.hw,v.lado)]
        J=np.nonzero(l==1)[0]; g=np.split(J,np.nonzero(np.diff(J)>1)[0]+1)
        an_=np.unwrap(np.arctan2(R(v.D,-z,0)[:,1],R(v.D,-z,0)[:,0])); zeb=np.clip((np.abs(gaussian_filter1d(np.gradient(an_)/2,3))-.045)*30,0,.7)*np.array([0. if fixo.contains(Point(Q[i]+N[i]*(h[i]+1.))) else 1. for i in range(v.n)]); zeb=gaussian_filter1d(zeb,1.5)
        for q,I in enumerate(g):
            a,b=max(I[0]-3,0),min(I[-1]+4,v.n-1); fl('pista',Q,N,Y,lambda i:[(t,.028) for t in np.linspace(-h[i],h[i]+1.65,5)],lambda i:[(0,zeb[i],h[i]/20,0)]*5,lambda l_,i,u:(l_,i*2.),f'retorno{q}',a,b); tab(Q,N,Y-.03,lambda i:h[i]+.45,lambda i:h[i]+2.1,a,b,f'retorno{q}d')
            for s in(-1,1):
                la=(lambda i:-h[i]) if s<0 else (lambda i:h[i]+1.65); ok=[not fixo.contains(Point(Q[i]+N[i]*(la(i)+s*.25))) for i in range(a,b+1)]
                for i in range(a,b):
                    if not(ok[i-a] and ok[i-a+1]): continue
                    A,B=Q[i]+N[i]*(la(i)+s*.25),Q[i+1]+N[i+1]*(la(i+1)+s*.25); d=B-A; ln=math.hypot(*d); mm=(A+B)/2; m=G['m']; m.no=f'retorno{q}_m'; m.caixa('concreto',(mm[0],(Y[i]+Y[i+1])/2+.4,mm[1]),(ln+.06,.95,.34),['#dcd8ce','#d23a2e'][(i//2)%2] if s>0 else '#dcd8ce',math.atan2(-d[1],d[0]))
    def dados(v,G):
        """grava dados/pista_retornos.json, com o mesmo cenário da Via Mangue"""
        J=dict(G['J']); C,NR,D,hw,n=v.C,v.NR,v.D,v.hw,v.n; rg=random.Random(3); a=np.unwrap(np.arctan2(D[:,1],D[:,0])); kk=np.abs(gaussian_filter1d(np.gradient(a)/2,3,mode='nearest')); L=v.L
        reta=[i for i in range(n) if kk[i:i+16].max(initial=0)<.012 and v.lado[i]==0]; S0=float(reta[len(reta)//3]*2); o=[S0]; livre=lambda s,d:all(min(abs(s-q),L-abs(s-q))>d for q in o)
        def sorteia(k,ds,cond,fz):
            r=[]
            for _ in range(k):
                for _ in range(200):
                    i=rg.randrange(n)
                    if cond(i) and livre(i*2.,ds): r.append(fz(i)); o.append(i*2.); break
            return r
        caixas=[]
        for q in range(4): s=round((S0+L*(q+.45)/4)%L,1); caixas.append(s); o.append(s)
        lat=lambda i:round(rg.uniform(-.5,.5)*hw[i],2); liso=lambda i:kk[i]<.012
        turbos=sorteia(5,40,lambda i:kk[i:i+14].max(initial=0)<.015,lambda i:[i*2.,lat(i)]); moedas=sorteia(7,24,lambda i:True,lambda i:[i*2.,lat(i),rg.choice([5,6,7])]); pocas=sorteia(3,26,liso,lambda i:[i*2.,lat(i)])
        velho={q:G[q] for q in('C','NR','hw','yt','n','L','k')}; G.update(C=C,NR=NR,hw=hw,yt=v.y,n=n,L=L,k='via_mangue'); somb=G['sombras'](); G.update(velho)
        T=cKDTree(C); pe=[p for p in J['inst'] if T.query((p[1],p[2]))[0]<620]; an=lambda i:math.atan2(-D[i][0],-D[i][1])
        i=int(S0/2); c=C[i]+NR[i]*(CD-CE)/2; pe.append(['portico',round(float(c[0]),2),round(float(c[1]),2),round(float(v.y[i]),2),1.,round(an(i),2)])
        pub=[]
        fixo=shapely.union_all([G['corr'],G['corrL']]).buffer(.6); shapely.prepare(fixo)
        for q in range(0,n):      # barreiras móveis fecham a pista que segue reta; setas por fora da curva
            fora=C[q]+NR[q]*(hw[q]+1.9)
            if min(abs(q-w) for w in np.nonzero(v.lado==1)[0])<=14 and shapely.union_all([G['corr'],G['corrL']]).buffer(-.5).contains(Point(fora)): pe.append(['barreira_movel',round(float(fora[0]),2),round(float(fora[1]),2),round(float(v.y[q])+.02,2),1.,round(math.atan2(-NR[q][0],-NR[q][1]),2)])
            if v.lado[q]==1 and q%5==0 and kk[q]>.03: c=C[q]+NR[q]*(hw[q]+2.4); pe.append(['seta',round(float(c[0]),2),round(float(c[1]),2),round(float(v.y[q])+.8,2),1.,round(math.atan2(-NR[q][0],-NR[q][1]),2)])
        nomes=np.array(['Via Mangue, Pista Oeste','Retorno','Via Mangue, Pista Leste'])[v.lado]; ru=[]
        for i in range(n):
            if not ru or ru[-1][1]!=nomes[i]: ru.append([i,str(nomes[i])])
        r2=lambda A,d=2:[round(float(x),d) for x in A]; mk=[]
        for q in J['marcos']:
            d,i=T.query((q['x'],q['z']))
            if d<420: mk.append({**q,'s':round(i*2.,1)})
        J.update(id='retornos',nome='Volta do Mangue',bairro='Via Mangue, entre dois retornos',voltas=3,fechado=True,comprimento=round(L,1),largada=S0,chegada=S0,passo=L/n,passo_sombra=2,sombra=somb,x=r2(C[:,0]),y=[round(float(q)+.04,3) for q in v.y],z=r2(C[:,1]),hw=r2(hw),par=[0.]*n,ruas=ru,caixas=caixas,turbos=turbos,moedas=moedas,pocas=pocas,lombadas=[],placas=[p for p in J['placas'] if T.query((p[1],p[3]))[0]<200],marcos=mk,publico=pub,inst=pe)
        json.dump(J,open(f"{G['DEST']}/dados/pista_retornos.json",'w'),ensure_ascii=False,separators=(',',':')); print('retornos OK',round(L),'m',n,'pontos, alça',int((v.lado==1).sum())*2,'m',flush=True)
