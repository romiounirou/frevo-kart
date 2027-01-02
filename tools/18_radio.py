"""Rádio do kart: sintetiza as músicas da cidade aberta (maracatu, coco, brega e noite), a mesa de mixagem do frevo e os trechos da página.
Uso: python3 18_radio.py [maracatu] [coco] [brega] [noite] [mesa] [trechos]      sem nada, faz tudo, em uns três minutos. Depois: importar no Godot e rodar 16_pagina.py, que mede os trechos"""
import importlib.util, os, re, shutil, subprocess, sys, tempfile
import numpy as np
from scipy.ndimage import minimum_filter1d
AQUI=os.path.dirname(os.path.abspath(__file__)); _e=importlib.util.spec_from_file_location('sons',AQUI+'/05_sons.py'); S=importlib.util.module_from_spec(_e); _e.loader.exec_module(S)
SR,filt,mid=S.SR,S.filt,S.mid; PAG=os.path.dirname(AQUI)+'/docs/pagina/sons'; ALVO=-10.2; TETO=-2.3      # LUFS (a média das quatro de antes é -9,95) e dBTP antes do vorbis
tau=2*np.pi
# ---------- medidas ----------
def pesa(f):
    """filtro K da norma BS.1770, pelo módulo"""
    z=np.exp(-1j*tau*np.minimum(f,23999)/48000); q=lambda b,a:np.abs((b[0]+b[1]*z+b[2]*z*z)/(a[0]+a[1]*z+a[2]*z*z))
    return q((1.53512485958697,-2.69169618940638,1.19839281085285),(1,-1.69065929318241,.73248077421585))*q((1,-2,1),(1,-1.99004745483398,.99007225036621))
def lufs(x):
    """sonoridade integrada, com os dois portões da norma, lendo a música em laço"""
    X=np.fft.rfft(x,axis=0)*pesa(np.fft.rfftfreq(len(x),1/SR))[:,None]; y=(np.fft.irfft(X,len(x),axis=0)**2).sum(1); p=SR//10; m=len(y)//p; b=y[:m*p].reshape(m,p).mean(1); q=sum(np.roll(b,-i) for i in range(4))/4
    q=q[q>10**((-70+.691)/10)]; return -70. if not len(q) else -.691+10*np.log10(q[q>q.mean()/10].mean())
# ---------- tratamento em laço ----------
def tom(x,*p):
    """equaliza por pontos (Hz, dB) ligados em escala de oitavas; não mexe na fase e fecha em laço"""
    f=np.log2(np.maximum(np.fft.rfftfreq(len(x),1/SR),1)); g=10**(np.interp(f,np.log2([a for a,_ in p]),[b for _,b in p])/20); return np.fft.irfft((np.fft.rfft(x,axis=0).T*g).T,len(x),axis=0)
def aperta(x,lim,razao=2.,at=.012,sol=.14,joelho=8.):
    """compressor: o medidor dá duas voltas no laço, para a segunda já começar como a primeira termina"""
    b=32; m=-(-len(x)//b); e=10*np.log10(np.array([(q**2).mean() for q in np.array_split((np.pad(x,((0,m*b-len(x)),(0,0)),'wrap')**2).mean(1)**.5,m)])+1e-9); o=e-lim
    a=np.where(o>joelho/2,o,np.where(o<-joelho/2,0,(o+joelho/2)**2/(2*joelho)))*(1-1/razao); ka,ks=np.exp(-b/SR/at),np.exp(-b/SR/sol); g=np.empty(m); v=0.
    for volta in(0,1):
        for i,w in enumerate(a.tolist()): k=ka if w>v else ks; v=w+(v-w)*k; g[i]=v
    return x*10**(-np.interp(np.arange(len(x)),np.arange(-1,m+1)*b+b/2,np.r_[g[-1],g,g[0]])/20)[:,None]
def doma(x,c): return x/(1+(np.abs(x)/c)**4)**.25      # só mexe perto do teto: pico solto de tambor não pode mandar no volume da música inteira
def sobe(x,u=4): X=np.fft.rfft(x,axis=0); return np.fft.irfft(X,len(x)*u,axis=0)*u
def desce(x,u=4): n=len(x)//u; return np.fft.irfft(np.fft.rfft(x,axis=0)[:n//2+1],n,axis=0)/u
def satura(x,k=1.,u=4): return desce(np.tanh(sobe(x,u)*k)/k,u) if u>1 else np.tanh(x*k)/k      # dobra a onda com quatro vezes mais amostras, para não chiar
def limita(x,teto,u=4):
    """segura os picos entre amostras: olha à frente, abaixa o volume sem dobrar a onda e solta devagar"""
    b=16; p=np.abs(sobe(x,u) if u>1 else x).max(1).reshape(-1,u*b).max(1); g=np.minimum(1,teto/np.maximum(p,1e-9)); g=minimum_filter1d(g,9,mode='wrap'); v=1.; k=1-np.exp(-b/SR/.09); o=np.empty(len(g))
    for volta in(0,1):
        for i,w in enumerate(g.tolist()): v=min(w,v+(1-v)*k); o[i]=v
    j=np.hanning(9)[1:-1]; o=np.convolve(np.r_[o[-3:],o,o[:3]],j/j.sum(),'valid'); return x*np.interp(np.arange(len(x)),np.arange(-1,len(o)+1)*b+b/2,np.r_[o[-1],o,o[0]])[:,None]
def sala(n,t60,pre=.012,brilho=.5,sem=1):
    """resposta de uma sala inventada: primeiras batidas nas paredes e cauda em que os agudos morrem antes"""
    r=np.random.default_rng(sem); m=min(n,int(SR*(t60*1.15+pre))); t=np.arange(m)/SR; h=np.zeros((m,2))
    for c in(0,1):
        w=r.normal(size=m); h[:,c]=sum(filt(w,lo,hi)*10**(-3*t/(t60*q)) for lo,hi,q in((90,350,1.1),(350,2200,1.),(2200,6000,.35+.5*brilho),(6000,12000,.15+.4*brilho)))*np.minimum(t/.02,1)**.5
        for k in range(14): i=int(SR*(.006+.055*r.random()**1.3)); h[i:i+1,c]+=r.choice((-1,1))*12*(1-i/SR/.07)
    h=np.roll(h,int(pre*SR),0); h[:int(pre*SR)]=0; h/=np.sqrt((h**2).sum(0)); return np.pad(h,((0,n-m),(0,0)))
def repete(x,am,ps=((3,.26),(6,.13),(9,.06))): return x+sum(np.roll(x[:,::-1] if k%2==0 else x,p*am,0)*g for k,(p,g) in enumerate(ps))      # eco no tempo da música, de um lado para o outro
def ecoa(x,h): return np.fft.irfft(np.fft.rfft(x,axis=0)*np.fft.rfft(h,axis=0),len(x),axis=0)
def coral(x,fundo=.0028,base=.011,voltas=(41,53),mistura=.7):
    """chorus estéreo: duas cópias que atrasam e adiantam, com um número inteiro de voltas no laço"""
    n=len(x); i=np.arange(n); o=x.copy(); m=x.mean(1)
    for c in(0,1):
        for q,f in enumerate(voltas): a=(base*(1+.35*q)+fundo*np.sin(tau*(f*i/n+.25*c+.5*q)))*SR; j=np.floor(a).astype(int); w=a-j; o[:,c]+=mistura*((1-w)*m[(i-j)%n]+w*m[(i-j-1)%n])*(.75 if q else 1)
    return o
# ---------- partitura ----------
NOTA=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11); TIPO={'':(0,4,7),'m':(0,3,7),'7':(0,4,7,10),'m7':(0,3,7,10),'7M':(0,4,7,11),'6':(0,4,7,9),'m6':(0,3,7,9),'ø':(0,3,6,10),'°':(0,3,6,9),'5':(0,7),'9':(0,4,7,2),'m9':(0,3,7,2)}
def classe(s): return (NOTA[s[0]]+s.count('#')-s.count('b'))%12
def le(txt):
    """'E5:3> D5:1 -:4 | ...' vira [(nota ou None, semicolcheias, marcas)]; cada compasso tem de somar 16. Marcas: > forte, . curta, _ ligada na próxima, ~ chega escorregando"""
    L=[]
    for c in txt.split('|'):
        t=[re.fullmatch(r'(-|[A-G][#b]?)(\d?):(\d+)([>._~]*)',q).groups() for q in c.split()]; assert sum(int(d) for _,_,d,_ in t)==16,(c,sum(int(d) for _,_,d,_ in t)); L+=[(None if a=='-' else classe(a)+12*int(o)+12+(12 if a=='B#' else -12 if a=='Cb' else 0),int(d),q) for a,o,d,q in t]
    return L
def cifras(txt):
    """'Am | D7/F# G7' vira um acorde por pedaço igual de compasso: (semicolcheia, tamanho, baixo, fundamental, notas)"""
    L=[]
    for c,k in enumerate(txt.split('|')):
        q=k.split(); assert len(q) in(1,2,4),k
        for i,a in enumerate(q): f,_,b=a.partition('/'); z=re.match(r'[A-G][#b]?',f).group(); r=classe(z); L.append((c*16+i*16//len(q),16//len(q),classe(b) if b else r,r,tuple((r+x)%12 for x in TIPO[f[len(z):]])))
    return L
class Mesa:
    """laço de compassos com um canal por instrumento; o que passa do fim continua no começo. am = amostras por semicolcheia; tr = semitons acima do que está escrito"""
    def __init__(s,am,comp,harm,suingue=(0,0,0,0),sem=1,tr=0): s.am,s.comp,s.n,s.c,s.r,s.tr=am,comp,am*16*comp,{},np.random.default_rng(sem),tr; s.sw=(*suingue,suingue[0]); s.cor=[]; s.h=[(p,d,(b+tr)%12,(f+tr)%12,tuple((x+tr)%12 for x in ns)) for p,d,b,f,ns in cifras(harm)]; s.mel=[]; assert sum(a[1] for a in s.h)==comp*16
    def onde(s,p,solto=.004): return int(round((p+np.interp(p%4,range(5),s.sw))*s.am+s.r.normal()*solto*SR))
    def acorde(s,p): p%=s.comp*16; return next(a for a in s.h if a[0]<=p<a[0]+a[1])
    def poe(s,k,y,i,v=1.,pan=0.):
        c=s.c.setdefault(k,np.zeros((s.n,2),'f4')); y=np.asarray(y)*v; i%=s.n; e=np.array(S.math_pan(pan))/1.3; y=y[:,None]*e if y.ndim==1 else y
        while len(y): m=min(len(y),s.n-i); c[i:i+m]+=y[:m]; y=y[m:]; i=0
    def bate(s,k,som,pads,c0=0,v=1.,pan=0.,solto=.004,din=None):
        """toca desenhos de 16 casas, um por compasso; som: letra -> função(r, força); X forte, x médio, o de leve"""
        for c,pad in enumerate(pads):
            assert len(pad)==16,pad
            for i,a in enumerate(pad):
                if a=='F': s.poe(k,som(s.r,'o',.42*v),s.onde((c0+c)*16+i,.002)-int(.027*SR),1,pan); a='X'      # F: pancada forte com apojatura
                if a!='.': p=(c0+c)*16+i; f=(1. if a.isupper() else .66 if a!='o' else .36)*(1+.07*s.r.normal())*(1 if i%2==0 else .94)*(din(c+i/16) if din else 1); s.poe(k,som(s.r,a,min(f,1.25)),s.onde(p,solto),v,pan+.04*s.r.normal())
    def canta(s,k,inst,notas,c0=0,v=1.,pan=0.,gente=1,abre=.18,oit=0,tempo=0.):
        """frases de sopro, arco ou teclado; gente = quantos tocam juntos, cada um com a sua folga e a sua afinação"""
        L=le(notas) if isinstance(notas,str) else notas; p=c0*16; fr=[]; at=[]
        for m,d,q in L:
            if m is not None: m+=oit+s.tr; at.append((p,d,m,q)); s.mel.append((k,p,d,m))
            elif at and d>1: fr.append(at); at=[]
            p+=d
        if at: fr.append(at)
        for f in fr:
            for g in range(gente): a=s.r.normal(0,.045) if gente>1 else 0; i,y=toca(s,inst,f,a); s.poe(k,y,i+int((tempo+(abs(s.r.normal(0,.007)) if g else 0))*SR),v/gente**.6,pan+(abre*(2*g/(gente-1)-1) if gente>1 else 0))
    def dedilha(s,k,inst,notas,c0=0,v=1.,pan=0.,oit=0,gate=1.1,solto=.006):
        """melodia de corda dedilhada: '>' forte, '.' abafada, '~' chega escorregando de um tom abaixo"""
        p=c0*16
        for m,d,q in le(notas):
            if m is not None: m+=oit+s.tr; s.mel.append((k,p,d,m)); f=(.95 if '>' in q else .78 if p%4==0 else .68)*(1+.06*s.r.normal()); t=d*s.am/SR*(.5 if '.' in q else gate); s.poe(k,inst(s.r,mid(m),t,f),s.onde(p,solto),v,pan)
            p+=d
    def forma(s,p,grave=40,lo=55,hi=68):
        """desenho da mão esquerda: baixo da cifra, baixo de alternância (a quinta) e as notas do acorde na região do meio"""
        _,_,b,f,ns=s.acorde(p); g=next(m for m in range(grave,grave+12) if m%12==b); q=ns[2] if len(ns)>2 and ns[2]!=b else f; return [g,min((m for m in range(grave,grave+19) if m%12==q and m!=g),key=lambda m:abs(m-g))]+[m for m in range(lo,hi+1) if m%12 in ns]
    def ponteia(s,k,inst,pads,c0=0,v=1.,pan=0.,som=.9,grave=40,lo=55,hi=68,solto=.005,rola=.009,bx=1.):
        """acompanhamento: 0 e 1 são os baixos, 2 a 7 as cordas de cima, x e X o acorde puxado de uma vez (X forte), '.' deixa soar"""
        for c,pad in enumerate(pads):
            assert len(pad)==16,pad
            for i,a in enumerate(pad):
                if a in '.': continue
                p=(c0+c)*16+i; F=s.forma(p,grave,lo,hi); L=F[-4:] if a in 'xX' else [F[min(int(a),len(F)-1)]]; f=(.9 if a=='X' else .72 if a=='x' else .85*bx if a in '01' else .70)*(1.06 if i%4==0 else .97)*(1+.06*s.r.normal()); t=s.onde(p,solto)
                resto=s.acorde(p); d=min(som,((resto[0]+resto[1]-p%(s.comp*16))*s.am/SR)*1.02)
                for j,m in enumerate(L): s.cor.append((k,p,max(1,int(d*SR/s.am+.5)),m)); s.poe(k,inst(s.r,mid(m),d,f*(.85 if len(L)>1 else 1)*(1+.03*s.r.normal())),t+int(j*rola*SR*s.r.uniform(.7,1.3)),v,pan+(.03*(j-1.5) if len(L)>1 else 0))
    def anda(s,k,inst,pads,c0=0,v=1.,faixa=(31,43),gate=.92,solto=.005):
        """baixo: R baixo da cifra, 3, 5 e 7 notas do acorde, 8 oitava, a passagem de meio tom e d de um tom para o acorde seguinte; cada letra dura até a próxima ou até '-'"""
        ult=None; J=[((c0+c)*16+i,a) for c,pad in enumerate(pads) for i,a in enumerate(pad) if a!='.']; fim=(c0+len(pads))*16; assert all(len(q)==16 for q in pads)
        for (p,a),(q,_) in zip(J,J[1:]+[(fim,'-')]):
            if a=='-': continue
            _,_,b,f,ns=s.acorde(p); b2=s.acorde(q)[2]; c=dict(R=b,r=b)
            n=b if a in 'Rr8' else ns[1] if a=='3' else ns[2] if a=='5' else ns[-1] if a=='7' else (b2+((-1 if a=='a' else -2) if ((b2-(ult or 36))%12)<6 else (1 if a=='a' else 2)))%12
            op=[m for m in range(faixa[0],faixa[1]+13) if m%12==n and (m<=faixa[1] or a=='8')]; m=max(op) if a=='8' else min(op,key=lambda m:(abs(m-(ult if ult is not None and a not in 'R' else sum(faixa)/2)),m)); ult=m if a!='8' else ult
            s.mel.append((k,p,q-p,m)); s.poe(k,inst(s.r,mid(m),(q-p)*s.am/SR*gate,(1. if a=='R' else .86)*(1+.05*s.r.normal())),s.onde(p,solto),v)
    def confere(s):
        """nenhuma nota de melodia ou de baixo pode ficar a meio tom de uma nota do acorde em tempo forte"""
        ruim=[]; fortes=0
        for k,p,d,m in s.mel:
            for b in range(-(-p//4)*4,p+d,4):
                _,_,bx,_,ns=s.acorde(b); fortes+=1; pc=m%12
                if pc not in ns and pc!=bx and ({(pc+1)%12,(pc-1)%12}&{*ns,bx}): ruim.append((k,b//16,b%16,m))
        return fortes,ruim
    def fecha(s,mix,eco,brilho=(),cola=(-17,1.8),empurra=1.,alvo=ALVO,pico=.19,cede=None):
        """equilibra os canais pela sonoridade, põe a sala e aperta tudo até o volume das outras músicas. mix: canal -> (LU, quanto vai à sala, pontos de tom...); cede: (solistas, quem abaixa enquanto eles cantam, dB)"""
        seco=np.zeros((s.n,2)); vai=np.zeros((s.n,2)); assert set(mix)==set(s.c),set(mix)^set(s.c)
        for k,(lu,sl,*eq) in mix.items(): x=s.c[k].astype(float); x=tom(x,*eq) if eq else x; s.c[k]=doma(x*10**((lu-20-lufs(x))/20),pico).astype('f4')
        if cede:
            b=320; e=np.array([q.mean() for q in np.array_split((sum(s.c[k] for k in cede[0])**2).mean(1),s.n//b)])**.5; w=np.hanning(25); e=ecoa(np.minimum(e/np.percentile(e,70)/.7,1)[:,None],np.roll(np.pad(w/w.sum(),(0,len(e)-25)),-12)[:,None])[:,0]; e=10**(-cede[2]*np.interp(np.arange(s.n),(np.arange(-1,len(e)+1)+.5)*s.n/len(e),np.r_[e[-1],e,e[0]])/20)
            for k in cede[1]: s.c[k]=(s.c[k]*e[:,None]).astype('f4')
        for k,(_,sl,*_) in mix.items(): seco+=s.c[k]; vai+=s.c[k]*float(sl)
        x=seco+ecoa(vai,eco); x=tom(x,*brilho) if brilho else x; x*=10**((-20-lufs(x))/20); x=aperta(x,cola[0]-6,cola[1]); g=10**((alvo-lufs(x))/20)
        for u in(1,1,1,4,4): s.antes=x*g; y=limita(satura(x*g,empurra,u),10**(TETO/20),u); s.medida=alvo-lufs(y); g*=10**(s.medida*1.25/20)
        return y
def toca(s,inst,ns,desafina=0.):
    """uma frase vira duas curvas, a altura em semitons e a força, e o instrumento canta por cima delas"""
    j=inst.jeito; r=s.r; A,RE,LIG,GATE=j.get('at',.025),j.get('re',.05),j.get('lig',.016),j.get('gate',.9); vr,vd,vt=j.get('vib',(5.4,.15,.25)); p0=ns[0][0]; n=int((ns[-1][0]+ns[-1][1]-p0+1)*s.am+(RE*3+.06)*SR); base=s.onde(p0,0)
    ini=[s.onde(p,j.get('solto',.006))-base+int(.02*SR) for p,*_ in ns]; P=np.full(n,float(ns[0][2])); E=np.zeros(n); V=np.zeros(n); med=np.mean([q[2] for q in ns]); lg=False
    for k,(p,d,m,q) in enumerate(ns):
        a=max(0,ini[k]); prox=ini[k+1] if k+1<len(ns) else None; dur=d*s.am; liga='_' in q or ('.' not in q and '>' not in q and prox is not None and d<=2 and abs(ns[k+1][2]-m)<=4 and '>' not in ns[k+1][3] and r.random()<j.get('liga',.4)) and prox is not None and ns[k+1][0]==p+d
        fim=prox+int(A*.8*SR) if liga and prox else a+int(dur*(.45 if '.' in q else GATE if d>2 else GATE-.06)); w=j.get('forca',.72)*(1.18 if '>' in q else 1)*(1.07 if p%4==0 else 1.04 if d>=3 else .9 if d==1 else .97)*(1+.011*(m-med))*(1+.05*r.normal())*(.94+.1*np.sin(np.pi*(k+.5)/len(ns)))
        t=np.arange(n-a)/SR; ds=(fim-a)/SR; P[a:]=m+desafina+.03*r.normal()
        if not lg: P[a:]+=j.get('arr',-.3)*np.exp(-t/.022)*r.uniform(.5,1.2)
        if '~' in q and k: P[a:]+=(ns[k-1][2]-m)*np.clip(1-t/.11,0,1)**1.3
        if ds>.3: V[a:]=vd*np.clip((t-vt)/.3,0,1)*np.clip((ds+.05-t)/.06,0,1)*np.sin(tau*vr*(1+.03*r.normal())*t+r.uniform(0,1))
        sobe_=np.sin(np.pi/2*np.minimum(t/(A*(.7 if '>' in q else 1)),1))**2; corpo=(1+j.get('bafo',.2)*np.exp(-t/.05))*(1-j.get('cai',.12)*np.clip(t/max(ds,.1),0,1))*(1+(.07*np.sin(np.pi*np.clip(t/ds,0,1)) if ds>.5 else 0)); E[a:]=np.maximum(E[a:]*1.,w*sobe_*corpo*np.where(t>ds,np.cos(np.pi/2*np.clip((t-ds)/RE,0,1))**2,1)); lg=liga
    z=np.hanning(max(3,int(LIG*SR)|1)); P=np.convolve(np.pad(P,len(z)//2,'edge'),z/z.sum(),'valid'); dr=np.interp(np.arange(n),np.arange(0,n+SR//6,SR//6),r.normal(0,j.get('treme',.025),len(range(0,n+SR//6,SR//6))))
    return base-int((.02+A*.3)*SR),inst(r,mid(P+V+dr),E)      # quem ataca devagar entra um pouco antes, como faz o músico
# ---------- percussão: cada pancada é única, com ruído e afinação próprios ----------
def chia(r,n,lo,hi=1e9): y=filt(r.normal(size=n),lo,hi); return y/(y.std()+1e-12)
def fecho(n,ms=15): i=np.arange(n); return np.minimum((n-i)/(ms*SR/1000),1)*np.minimum((i+1)/16,1)      # nem começo nem fim em degrau
def sinos(t,partes,r=None,des=.0): return sum(a*np.sin(tau*f*(1+(des*r.normal() if des else 0))*t+k*1.7)*np.exp(-t/d) for k,(f,a,d) in enumerate(partes))
def pele(r,v,f,d=.8,cai=.3,tq=.02,vida=.25,som=(150,1300,.014,.5),est=(1500,5000,.004,.12),sat=1.4):
    """tambor de couro: a nota cai logo depois da pancada, os modos de cima morrem antes, e por cima vêm a maçaneta e o estalo"""
    n=int(SR*d); t=np.arange(n)/SR; ph=tau*np.cumsum(f*(1+cai*(.45+.55*v)*np.exp(-t/tq)+.02*np.exp(-t/.13)))/SR
    x=sum(a*v**e*np.sin(q*ph+.6*k)*np.exp(-t/(vida*u)) for k,(q,a,u,e) in enumerate(((1,.8,1,0),(1.51,.50,.55,.3),(1.99,.46,.45,.4),(2.45,.32,.36,.6),(2.92,.24,.28,.8),(3.6,.17,.21,1.),(4.3,.11,.16,1.2))))
    x=np.tanh(x*sat)/np.tanh(sat)+chia(r,n,som[0],som[1])*som[3]*np.exp(-t/som[2])*(.4+.6*v)+chia(r,n,est[0],est[1])*est[3]*v*v*np.exp(-t/est[2]); return x*v*np.minimum(t/.0007,1)*fecho(n,30)
def turma(r,v,f,gente=3,abre=.5,solto=.007,**k):
    """vários tambores batendo quase juntos: o grave vem de um só, para não se cancelar, e os outros abrem o couro no estéreo"""
    x=pele(r,v,f*(1+.003*r.normal()),**k); y=np.zeros((len(x)+int(SR*.03),2)); y[:len(x)]=x[:,None]
    for g in range(1,gente): x=filt(pele(r,v*(1+.10*r.normal()),f*(1+.03*(g-gente/2)+.006*r.normal()),**k),f*2.1); i=int(min(.028,abs(r.normal(0,solto)))*SR); y[i:i+len(x)]+=x[:,None]*np.array(S.math_pan(abre*(1 if g%2 else -1)))*.62
    return y
def marcante(r,a,v): return turma(r,v,61.7,3,.45,cai=.30,tq=.026,vida=.30 if a!='o' else .12,d=.95,som=(180,950,.020,.85),est=(1400,4200,.005,.22),sat=2.1)
def meiao(r,a,v): return turma(r,v,92.5,2,.5,cai=.28,tq=.020,vida=.20 if a!='o' else .09,d=.7,som=(240,1500,.015,.80),est=(1700,5200,.0045,.28),sat=1.9)
def repique(r,a,v): return turma(r,v,123.5,2,.4,.004,cai=.22,tq=.014,vida=.13 if a!='o' else .06,d=.45,som=(320,2200,.012,.80),est=(2200,6500,.004,.34),sat=1.6)
def zabumba(r,a,v): return pele(r,v,73.4 if a!='m' else 82.4,d=.6,cai=.34,tq=.022,vida=.21 if a!='m' else .07,som=(190,1200,.014,.70),est=(1300,4000,.0045,.20),sat=2.)
def bacalhau(r,a,v): n=int(SR*.14); t=np.arange(n)/SR; return (sinos(t,((345,.6,.028),(610,.4,.018),(980,.25,.011)),r,.01)+chia(r,n,1400,7500)*.42*np.exp(-t/.011)+chia(r,n,500,2000)*.3*np.exp(-t/.006))*v*fecho(n)
def caixa(r,a,v):
    """caixa de guerra: couro, esteira e estalo; 'r' é o rufo, feito de quiques"""
    if a in 'rR':
        n=int(SR*.26); y=np.zeros(n); q,f=0.,v
        while q<.155: z=caixa(r,'x',f*.62); i=int(q*SR); y[i:i+len(z)]+=z[:n-i]; q+=.020+.005*r.random(); f*=.93
        return y*fecho(n,40)
    n=int(SR*(.12+.16*v)); t=np.arange(n)/SR; g=1+.05*np.exp(-t/.01); x=sinos(t*g,((186,.75,.050),(279,.42,.036),(398,.30,.026),(561,.18,.017)),r,.008)
    return (x*.62*v**.3+chia(r,n,1700,9000)*.36*(np.minimum(t/.0015,1)*np.exp(-t/(.028+.050*v))+.10*np.exp(-t/.10)*v)+chia(r,n,850,3000)*.42*v*np.exp(-t/.0055))*v*fecho(n)
def gongue(r,a,v):
    """ferro grosso de duas bocas: G grave, A aguda"""
    n=int(SR*.55); t=np.arange(n)/SR; f=370 if a in 'Gg' else 494
    return (sinos(t,[(f*q*(1+.0015*r.normal()),w*v**e,d) for q,w,d,e in((1,.75,.110,0),(1.483,.50,.095,.1),(2.07,.70,.085,.2),(2.74,.55,.072,.3),(3.61,.48,.060,.5),(4.76,.36,.048,.7),(6.13,.26,.036,.9),(7.9,.17,.026,1.1))])+chia(r,n,2200,8000)*.35*v*np.exp(-t/.0035))*v*fecho(n,40)
def chocalho(r,v,at,dec,graos,lo,hi,d=.2):
    """contas e sementes: uma chuva de choquinhos ao acaso, e não um chiado liso"""
    n=int(SR*d); t=np.arange(n)/SR; e=np.minimum(t/at,1)**1.6*np.exp(-np.maximum(t-at,0)/dec); g=(r.random(n)<np.minimum(graos*e/SR,.9))*r.uniform(.35,1,n)*r.choice((-1,1),n)*e**.5
    y=filt(g,lo,hi); y/=np.sqrt((y**2).sum()/(SR*(dec+at*.5)))+1e-9; return np.tanh(y*.55)/.55*v*fecho(n)
def abe(r,a,v): return chocalho(r,v,.022,.040,5200,2600,9500,.24) if a=='X' else chocalho(r,v*.8,.010,.020,3600,3400,11000,.13)
def ganza(r,a,v): return chocalho(r,v,.014 if a=='X' else .009,.024 if a=='X' else .015,7500,4800,13500,.14)
def pandeiro(r,a,v):
    """T polegar, S tapa, J platinela com força, j platinela de leve"""
    n=int(SR*(.42 if a=='T' else .24)); t=np.arange(n)/SR; x=np.zeros(n); J=[(f,g,d) for f,g,d in zip(r.uniform(4200,13400,22),r.uniform(.25,1,22),r.uniform(.015,.06,22))]      # platinelas: outras a cada toque, senão viram um apito fixo
    for q,g in((0,1),(.011+.004*r.random(),.55),(.026+.008*r.random(),.28)): u=np.maximum(t-q,0); x+=np.where(t>=q,sinos(u,J),0)*g
    x=x*.13*dict(T=.45,S=.8,J=1.15,j=.75)[a]+chia(r,n,5200,13500)*.16*np.minimum(t/.002,1)*np.exp(-t/.030)*dict(T=.4,S=.8,J=1.1,j=.7)[a]
    if a=='T': x+=pele(r,1,98,.42,.20,.016,.16,(200,1000,.008,.35),(1200,3500,.003,.08),1.3)*.95
    if a=='S': x+=sinos(t,((232,.55,.030),(415,.45,.020),(690,.35,.014)),r,.01)+chia(r,n,900,6000)*.85*np.exp(-t/.009)
    return x*v*fecho(n,30)
def palmas(r,a,v,gente=6):
    """uma roda de gente batendo palma com a mão em concha"""
    n=int(SR*.22); t=np.arange(n)/SR; y=np.zeros((n,2))
    for g in range(gente):
        i=int(abs(r.normal(0,.009 if a=='X' else .012))*SR); f=r.uniform(780,1500); z=chia(r,n,f*.72,f*1.5)*np.exp(-t/r.uniform(.008,.013))+chia(r,n,1500,5200)*.45*np.exp(-t/.0045)+chia(r,n,500,2500)*.05*np.exp(-t/.045); y[i:]+=(z*r.uniform(.7,1.1))[:n-i,None]*np.array(S.math_pan(.85*(2*g/(gente-1)-1)))/1.3
    return y/gente**.6*v*fecho(n)[:,None]
def pisada(r,a,v,gente=3):
    """o trupé: tamanco no tablado. X calcanhar, x ponta, o arrasto"""
    n=int(SR*.26); t=np.arange(n)/SR; y=np.zeros((n,2)); b,k=(110,1.) if a=='X' else (147,1.28)
    for g in range(gente):
        i=int(abs(r.normal(0,.006))*SR); m=1+.05*r.normal(); z=sinos(t,((b*m,1.0,.050),(b*2.3*m,.45,.026),(430*k*m,.50,.020),(705*k*m,.42,.014),(1130*k*m,.30,.010),(1890*k*m,.20,.006)),r,.012)+chia(r,n,1500,6500)*.35*np.exp(-t/.0028)+(chia(r,n,700,3800)*.10*np.exp(-t/.05) if a=='o' else 0); y[i:]+=z[:n-i,None]*np.array(S.math_pan(.5*(g-1)))/1.3
    return y/gente**.7*v*fecho(n,25)[:,None]
def apito(r,d,v=1.): n=int(SR*d); t=np.arange(n)/SR; f=2380*(1-.10*np.exp(-t/.012))*(1+.012*np.sin(tau*38*t)); p=tau*np.cumsum(f)/SR; return (np.sin(p)+.5*np.sin(1.127*p)+.10*np.sin(2*p)+.05*chia(r,n,1800,6000))*(.62+.38*np.sin(tau*38*t))*np.minimum(t/.01,1)*fecho(n,35)*v
# bateria eletrônica
def bumbo(r,a,v): n=int(SR*.42); t=np.arange(n)/SR; return (np.tanh(1.5*np.sin(tau*np.cumsum(50+120*np.exp(-t/.018)+55*np.exp(-t/.06))/SR))*np.exp(-t/(.16 if a=='X' else .10))+chia(r,n,1800,6000)*.22*np.exp(-t/.0025))*v*np.minimum(t/.0006,1)*fecho(n,40)
def caixa_e(r,a,v): n=int(SR*.30); t=np.arange(n)/SR; return (np.sin(tau*(188*t+1.6*(1-np.exp(-t/.011))))*.75*np.exp(-t/.055)+np.sin(tau*(331*t+1.1*(1-np.exp(-t/.008))))*.42*np.exp(-t/.034)+chia(r,n,1500,8500)*.46*np.exp(-t/(.085 if a=='X' else .045))+chia(r,n,700,2600)*.35*np.exp(-t/.007))*v*fecho(n,40)
def palma_e(r,a,v): n=int(SR*.30); t=np.arange(n)/SR; return chia(r,n,850,3600)*(sum(np.where(t>=q,np.exp(-np.maximum(t-q,0)/.0075),0) for q in(0,.008,.0155))*.75+np.where(t>=.023,np.exp(-np.maximum(t-.023,0)/.070),0))*v*fecho(n,40)
def chimbal(r,a,v):
    """seis ondas quadradas desafinadas entre si, como nas baterias de ritmo; A é o aberto"""
    n=int(SR*(.34 if a=='A' else .09)); t=np.arange(n)/SR; m=sum(np.sign(np.sin(tau*f*1.35*t+k)) for k,f in enumerate((205.3,304.4,369.6,522.7,540.,800.))); return filt(m*.22+chia(r,n,6000)*.30,6800,14500)*np.exp(-t/(.11 if a=='A' else .022 if a=='X' else .014))*v*fecho(n,12)
def tom_e(r,a,v,dec=.15,cai=.75):
    """tom eletrônico, do agudo ao grave: A M G"""
    f=dict(A=196,M=147,G=98)[a.upper()] if dec>.1 else dict(A=392,G=247)[a.upper()]; n=int(SR*dec*3); t=np.arange(n)/SR; return (np.sin(tau*np.cumsum(f*(1+cai*np.exp(-t/.035)))/SR)*np.exp(-t/dec)+chia(r,n,900,4200)*.18*np.exp(-t/.006))*v*fecho(n,40)
def bongo(r,a,v): return tom_e(r,a,v,.055,.12)
def cincerro(r,a,v): n=int(SR*.22); t=np.arange(n)/SR; return filt(np.sign(np.sin(tau*587*t))*.5+np.sign(np.sin(tau*845*t))*.5,520,4200)*(.7*np.exp(-t/.018)+.3*np.exp(-t/.075))*v*fecho(n,30)
def prato(r,d=1.6,v=1.): n=int(SR*d); t=np.arange(n)/SR; w=sinos(t,[(q,.05,d*.22) for q in np.random.default_rng(5).uniform(2600,12500,40)]); return (chia(r,n,3200,14000)*.55+w)*(np.exp(-t/(d*.2))*.75+.25*np.exp(-t/.03))*np.minimum(t/.002,1)*v*fecho(n,80)
# escovinha
def varre(r,d,v,sobe=.45): n=int(SR*d); t=np.linspace(0,1,n); e=np.where(t<sobe,np.sin(np.pi/2*np.minimum(t/sobe,1))**1.6,np.cos(np.pi/2*np.clip((t-sobe)/(1-sobe),0,1)).clip(0)**1.4); return chia(r,n,900,7800)*(1+.35*chia(r,n,8,45)*.5)*e*v
def escova(r,a,v): n=int(SR*.24); t=np.arange(n)/SR; return (chia(r,n,1100,8500)*np.minimum(t/.003,1)*(np.exp(-t/.030)+.12*np.exp(-t/.09))*.5+sinos(t,((192,.50,.045),(296,.26,.030)),r,.01)*.6)*v*fecho(n,30)
def pezinho(r,a,v): n=int(SR*.10); t=np.arange(n)/SR; return chia(r,n,5200,13000)*np.minimum(t/.002,1)*np.exp(-t/.016)*v*fecho(n)
# ---------- cordas dedilhadas ----------
def pinica(r,f,d,v=1.,p=.18,ine=4e-5,mole=2600,vida=1.1,seca=1100,hmax=70,unha=.08,solta=.04,corpo=()):
    """corda por modos: p é o ponto do toque, mole a maciez do dedo, vida e seca quanto duram os graves e os agudos"""
    n=int(SR*(d+solta*5)); t=np.arange(n)/SR; x=np.zeros(n); f=f*(1+.0006*r.normal()); p=p*(1+.08*r.normal())
    for h in range(1,hmax):
        q=f*h*np.sqrt(1+ine*h*h); a=np.sin(np.pi*h*p)/h**.95*np.exp(-q/(mole*(.55+.6*v)))
        if q>12500: break
        if abs(a)<.0015: continue
        u=vida*(110/f)**.35/(1+(q/seca)**1.2); m=min(n,int(u*7.5*SR)+64); w=t[:m]; x[:m]+=a*(np.cos(tau*q*w+.35*h)+(.35*np.cos(tau*q*1.0007*w+1.1) if h<7 else 0))*np.exp(-w/u)
    x*=np.minimum(t/.0012,1)*np.where(t>d,np.exp(-(t-d)/solta),1); m=min(n,int(.03*SR)); x[:m]+=chia(r,m,1400,6000)*unha*v*np.exp(-t[:m]/.0035)
    for q,a,u in corpo: m=min(n,int(u*6*SR)); x[:m]+=a*v*np.sin(tau*q*t[:m])*np.exp(-t[:m]/u)
    return x*v*fecho(n,12)
def violao(r,f,d,v=1.): return pinica(r,f,d,v,.20,3e-5,2300,1.25,950,unha=.07,corpo=((104,.16,.045),(208,.10,.030)))
def viola(r,f,d,v=1.):
    """viola de dez cordas: cada par soa quase junto, e os graves com a oitava"""
    a=pinica(r,f,d,v,.13,3e-5,4300,1.5,2100,unha=.13,corpo=((130,.08,.03),(255,.07,.02))); b=pinica(r,f*(2 if f<190 else 1.0023),d,v*.75,.11,3e-5,4700,1.3,2200,unha=.10); i=int(SR*r.uniform(.003,.008)); y=np.zeros(max(len(a),len(b)+i)); y[:len(a)]+=a; y[i:i+len(b)]+=b; return y
def limpa(r,f,d,v=1.): return pinica(r,f,d,v,.14,2e-5,4200,2.0,2600,unha=.06,solta=.03)
def contrabaixo(r,f,d,v=1.): x=pinica(r,f,d,v,.26,6e-5,720,1.15,420,40,unha=.03,solta=.05,corpo=((92,.20,.05),)); return np.tanh(x*1.3)/1.3
def baixo(r,f,d,v=1.): n=int(SR*(d+.06)); t=np.arange(n)/SR; p=tau*f*t-.9*np.exp(-t/.012); return np.tanh(1.5*(np.sin(p)+(.42*np.sin(2*p)+.20*np.sin(3*p))*(.35+.65*np.exp(-t/.16))+.07*np.sin(4*p)*np.exp(-t/.07)))*(.72*np.exp(-t/.55)+.28)*np.minimum(t/.005,1)*np.where(t>d,np.exp(-(t-d)/.014),1)*v*fecho(n,8)
def tuba(r,f,d,v=1.):
    """tuba de cortejo; a de 05_sons.py dá um estalo quando solta a nota"""
    n=int(SR*(d+.08)); t=np.arange(n)/SR; e=np.sin(np.pi/2*np.minimum(t/.013,1))**2*(.76+.24*np.exp(-t/.11))*np.where(t>d,np.cos(np.pi/2*np.clip((t-d)/.055,0,1))**2,1); p=tau*f*(t+.0006*np.exp(-t/.02)); b=(.55+.45*v)*(.8+.2*np.exp(-t/.07))
    return (sum(a*b**h*np.sin((h+1)*p+.7*h) for h,a in enumerate((1,.66,.44,.27,.16,.10,.06,.035)))+chia(r,n,300,1800)*.018)*e*v*fecho(n,8)
# ---------- sopros, arco e teclado: soma de harmônicos que muda com a força ----------
def soma(r,f,e,peso,H,teto=12500,passo=96):
    n=len(f); i=np.arange(n); k=np.arange(0,n+passo,passo); q=np.interp(k,i,f); w=np.interp(k,i,e); ph=tau*np.cumsum(f)/SR; x=np.zeros(n); fase=np.random.default_rng(9).uniform(-1.2,1.2,H+1)
    for h in range(1,H+1):
        g=w*peso(h,h*q,w)*np.clip((teto-h*q)/1500,0,1)
        if g.max()>2e-4: x+=np.interp(i,k,g)*np.sin(h*ph+fase[h])
    return x
def trompete(r,f,e): return soma(r,f,e,lambda h,q,w:q/(q+140)/np.sqrt(1+(q/(430+1950*w**1.35))**5.4)*(1+.25*np.exp(-((q-1250)/420)**2)),30)+chia(r,len(f),1500,7000)*.008*e
def trombone(r,f,e): return soma(r,f,e,lambda h,q,w:q/(q+80)/np.sqrt(1+(q/(300+1250*w**1.3))**5.)*(1+.35*np.exp(-((q-620)/220)**2)),40,9000)+chia(r,len(f),700,4000)*.010*e
def rabeca(r,f,e):
    """arco: dente de serra com o corpo da rabeca por cima, tremor de mão e resina"""
    n=len(f); k=np.arange(0,n+400,400); tr=1+.07*np.interp(np.arange(n),k,r.normal(size=len(k))); x=soma(r,f*(1+.0012*np.interp(np.arange(n),k,r.normal(size=len(k)))),e*tr,lambda h,q,w:h**-.92/np.sqrt(1+(q/(1500+3800*w))**4)*(.55+1.1*np.exp(-((q-300)/70)**2)+1.25*np.exp(-((q-510)/95)**2)+.8*np.exp(-((q-1050)/260)**2)+1.1*np.exp(-((q-2650)/700)**2)),48)
    return x+chia(r,n,2200,8500)*(.018*e+.05*np.clip(np.gradient(e)*SR*.02,0,1)*e)
def clarinete(r,f,e): return soma(r,f,e,lambda h,q,w:(1 if h%2 else np.clip(.05+.022*h+(q/h/900)**2*.35,0,.7))/h**.85/np.sqrt(1+(q/(900+1900*w))**3.6),26)+chia(r,len(f),1200,6000)*.006*e
def flauta(r,f,e):
    p=(0,1,.42,.20,.085,.05,.025,.015); return soma(r,f,e,lambda h,q,w:p[h]*(.45+.85*w)**(h-1),7)+(chia(r,len(f),900,2600)*.030+chia(r,len(f),2600,8000)*.020)*e**.7
def orgao(r,f,e):
    """órgão de teclado: as barras puxadas e o vibrato do próprio aparelho, que já entra com a nota"""
    x=0; ph=tau*np.cumsum(f)/SR
    for q,a in((.5,.18),(1,1),(1.5,.08),(2,.62),(3,.38),(4,.24),(5,.08),(6,.11),(8,.07)): x=x+a*np.sin(q*ph+q)*np.clip((12500-q*f)/1500,0,1)
    return np.tanh(x*e*.55)+chia(r,len(f),1800,5200)*.05*np.clip(np.gradient(e)*SR*.006,0,1)
trompete.jeito=dict(at=.026,re=.040,lig=.012,gate=.90,vib=(5.3,.13,.28),arr=-.45,liga=.12,bafo=.22,forca=.74)
trombone.jeito=dict(at=.032,re=.050,lig=.030,gate=.90,vib=(5.0,.10,.32),arr=-.40,liga=.12,bafo=.18,forca=.72)
rabeca.jeito=dict(at=.026,re=.040,lig=.022,gate=.97,vib=(5.6,.10,.22),arr=-.32,liga=.35,bafo=.30,cai=.05,treme=.035,forca=.72)
clarinete.jeito=dict(at=.034,re=.055,lig=.016,gate=.95,vib=(5.0,.10,.30),arr=-.18,liga=.75,bafo=.05,cai=.06,forca=.66)
flauta.jeito=dict(at=.040,re=.060,lig=.016,gate=.95,vib=(5.2,.20,.22),arr=-.15,liga=.70,bafo=.08,cai=.05,forca=.70)
orgao.jeito=dict(at=.007,re=.030,lig=.010,gate=.95,vib=(6.2,.20,.0),arr=0,liga=.0,bafo=0,cai=0,treme=0,forca=.75,solto=.005)
def cama(s,k,pads,c0=0,v=1.,lo=55,hi=70,pan=.5,at=.14):
    """colchão de cordas de teclado: três serras desafinadas por nota, abertas no estéreo; cada letra é um ataque do acorde, '-' cala"""
    J=[((c0+c)*16+i,a) for c,pad in enumerate(pads) for i,a in enumerate(pad) if a!='.']
    for (p,a),(q,_) in zip(J,J[1:]+[((c0+len(pads))*16,'-')]):
        if a=='-': continue
        d=(q-p)*s.am/SR; n=int(SR*(d+.35)); t=np.arange(n)/SR; e=np.minimum(t/at,1)**1.5*np.where(t>d,np.exp(-(t-d)/.09),1)*fecho(n,30)
        for m in s.forma(p,40,lo,hi)[2:]:
            s.cor.append((k,p,q-p,m))
            for g,w in((-1,1.004),(0,1.),(1,.9965)): f=mid(m)*w; y=sum(np.sin(tau*h*f*t+h*g+s.r.uniform(0,6))/h/np.sqrt(1+(h*f/1500)**3) for h in range(1,min(18,int(7000/f)))); s.poe(k,y*e*.3,s.onde(p),v,g*pan)
# ---------- as músicas ----------
def maracatu():
    """Maracatu de baque virado, escrito em lá menor e tocado em si menor, a nota das alfaias: o apito chama, trompetes perguntam, trombones respondem, as alfaias conversam sozinhas e tudo volta junto"""
    M=Mesa(5120,26,'Am | Am | Am | G Am Am Am | D | Am | Am | C G | F G | Am | C | G/B | Am | Em | F | C/E | Dm | E7 | Am | Am | Am | Am | Am | D | F G | Am',(0,.03,-.04,-.10),21,2)
    T1='''-:16 | -:12 A4:1 C5:1 D5:2 | E5:5> D5:1 E5:2 G5:3> E5:1 D5:2 C5:2 | D5:3 C5:1 A4:4 -:8 | -:16 | -:12 A4:1 C5:1 D5:2 | E5:5> D5:1 E5:2 A5:3> G5:1 E5:2 D5:2 | G5:3 E5:1 D5:2 C5:2 D5:6 -:2 | -:16 | -:7 A4:3> -:2 G4:1 B4:1 D5:2
        | E5:3> G5:3 E5:2 C5:2 D5:2 E5:4 | D5:3> B4:3 D5:2 G5:6 -:2 | C5:3> E5:3 A5:2 G5:2 E5:2 D5:2 C5:2 | D5:3 C5:1 B4:6 -:2 B4:1 C5:1 D5:2 | C5:3> F5:3 A5:2 G5:2 A5:2 F5:2 E5:2 | G5:3> E5:3 C5:2 E5:6 -:2 | F5:3> D5:3 F5:2 A5:2 G5:2 F5:2 E5:2 | E5:3> D5:1 B4:2 G#4:4 -:2 E5:1. -:1 E5:2>
        | -:16 | -:16 | -:16 | -:12 A4:1 C5:1 D5:2 | E5:5> D5:1 E5:2 G5:3> A5:1 G5:2 E5:2 | F#5:3> E5:1 D5:2 A4:2 D5:3> E5:1 F#5:2 A5:2 | A5:3> G5:1 F5:2 C5:2 B4:3> D5:1 G5:2 B5:2 | A5:2.> E5:2. A5:2.> -:1 A5:3> -:6'''
    T2='''-:16 | -:12 A4:1 C5:1 D5:2 | E5:5> D5:1 E5:2 G5:3> E5:1 D5:2 C5:2 | D5:3 C5:1 A4:4 -:8 | -:16 | -:12 A4:1 C5:1 D5:2 | C5:5> B4:1 C5:2 E5:3> D5:1 C5:2 B4:2 | E5:3 C5:1 G4:2 G4:2 B4:6 -:2 | -:16 | -:7 E4:3> -:2 G4:1 B4:1 D5:2
        | C5:3> E5:3 C5:2 G4:2 B4:2 C5:4 | B4:3> G4:3 B4:2 D5:6 -:2 | A4:3> C5:3 E5:2 E5:2 C5:2 A4:4 | B4:3 A4:1 G4:6 -:2 G4:1 A4:1 B4:2 | A4:3> C5:3 F5:2 D5:2 F5:2 C5:2 C5:2 | E5:3> C5:3 G4:2 C5:6 -:2 | D5:3> A4:3 D5:2 F5:2 E5:2 D5:2 C5:2 | B4:3> B4:1 G#4:2 E4:4 -:2 B4:1. -:1 B4:2>
        | -:16 | -:16 | -:16 | -:12 A4:1 C5:1 D5:2 | C5:5> B4:1 C5:2 E5:3> E5:1 E5:2 C5:2 | D5:3> C5:1 A4:2 F#4:2 A4:3> C5:1 D5:2 F#5:2 | F5:3> E5:1 C5:2 A4:2 G4:3> B4:1 D5:2 G5:2 | E5:2.> C5:2. E5:2.> -:1 E5:3> -:6'''
    B1='''-:16 | -:16 | -:16 | -:10 A3:2 C4:2 D4:2 | F#4:3> E4:1 D4:2 A3:2 D4:3> E4:1 F#4:2 D4:2 | E4:3 C4:1 A3:6 -:6 | -:16 | -:10 G3:2 A3:2 B3:2 | C4:3> D4:1 C4:2 A3:2 B3:3> C4:1 D4:2 E4:2 | A3:2. C4:2. E4:2. -:1 A3:3> -:6
        | C4:6 B3:2 C4:4 G3:4 | D4:6 -:2 B3:2 D4:2 E4:2 D4:2 | C4:6 B3:2 A3:4 E3:4 | G3:4 B3:2 D4:2 E4:4 D4:2 B3:2 | A3:6 C4:2 D4:4 C4:4 | C4:6 -:2 G3:2 C4:2 E4:2 D4:2 | D4:6 C4:2 A3:4 D4:4 | B3:6 D4:4 -:2 E4:1. -:1 E4:2>
        | -:16 | -:16 | -:16 | -:16 | A3:2. A3:2. C4:2. -:1 E4:3> D4:2 C4:2 A3:2 | A3:2. A3:2. D4:2. -:1 F#4:3> E4:2 D4:2 A3:2 | C4:2. C4:2. A3:2. -:1 D4:3> B3:2 D4:2 G3:2 | C4:2.> A3:2. C4:2.> -:1 C4:3> -:6'''
    B2='''-:16 | -:16 | -:16 | -:10 A3:2 C4:2 D4:2 | D4:3> C4:1 A3:2 F#3:2 A3:3> C4:1 D4:2 A3:2 | C4:3 A3:1 E3:6 -:6 | -:16 | -:10 G3:2 A3:2 B3:2 | A3:3> B3:1 A3:2 F3:2 G3:3> A3:1 B3:2 B3:2 | A3:2. C4:2. E4:2. -:1 E3:3> -:6
        | E3:8 E3:4 C3:4 | G3:6 -:2 G3:4 B3:4 | E3:8 C3:8 | E3:8 G3:8 | F3:8 A3:4 F3:4 | E3:8 E3:4 G3:4 | F3:8 F3:8 | G#3:6 B3:4 -:2 G#3:1. -:1 G#3:2>
        | -:16 | -:16 | -:16 | -:16 | E3:2. E3:2. A3:2. -:1 C4:3> B3:2 A3:2 E3:2 | F#3:2. F#3:2. A3:2. -:1 D4:3> C4:2 A3:2 F#3:2 | A3:2. A3:2. F3:2. -:1 B3:3> G3:2 B3:2 D3:2 | A3:2.> E3:2. A3:2.> -:1 A3:3> -:6'''
    M.canta('trompetes',trompete,T1,0,1,-.24,3,.16); M.canta('trompetes',trompete,T2,0,.8,.22,1); M.canta('trombones',trombone,B1,0,1,.30,2,.14); M.canta('trombones',trombone,B2,0,.9,-.12,1)
    a,b,c=('R...R..5...R..5.','R...R..5...R..3.','R..R..5.R..R..5.'); M.anda('tuba',tuba,['R...........R...','R...R..5.R.R....']+[a,b,a,a,a,'R...R..RR..R..5.','R...R..RR..R..5.','R.R.R..R----R...']+[c]*7+['R..R..5-----R.R.'],0,1,(35,46)); M.anda('tuba',tuba,['R.R.R..5...R..5.']*2+['R.R.R..RR..R..5.','R.R.R..R--------'],22,1,(35,46))
    m1,m2,m3='X...x..X...X..x.','X...x..X...X..X.','X..x..X.X.x.X...'; n1,n2='..x..x..xX..x..x','..X.xx..xX.xx.xx'; r1,r2,r3='x.xxX.x.x.xxX.x.','xxx.X.xxx.x.XxXx','x.xxX.xxxXxxX.XX'; c1,c2='XooxXoXooxXooXox','XooXooXoXoXoXrXr'; g='G.G.A..G.A.G..A.'; e1,e2='X.xxX.xxX.xxX.xx','xoXoxoXoxoXoxoXo'
    M.bate('marcante',marcante,['X.......X..X..X.','X..X..X.X.X.X...']+[m1,m2,m1,m3,m1,m2,m1,'X.X.X..X..x.X.X.']+[m2,m1,m2,m1,m2,m1,m2,'X..X..X.....X.X.']+['X..X..X.X...X...','X...............','X..X..X.....X.X.','X.X.X..X..X.X...']+[m1,m2,m1,'X.X.X..X........'],0,1,0,.003)
    M.bate('meiao',meiao,['............x.X.','..x..x..X.X.Xxx.']+[n1,n1,n2,n1,n1,n2,n1,'X.X.X..X.xX.xX.x']+[n2,n1]*3+[n2,'X..X..X..xX.X.X.']+['................','..X..X..X.X.....','X..X..X.XxX.X.X.','X.XxX.xX.xXxXxXx']+[n2,n1,n2,'X.X.X..X....x.xx'],0,1,.12)
    M.bate('repique',repique,['................','........x.xxX.xx']+[r1,r1,r2,r1,r1,r2,r1,'X.X.X..X.xxXxxXx']+[r2,r1,r2,r3]*2+['................','........x.xxFxXx','...xF..xF.xxXxXx','xxXxxXxxXxXxFXFX']+[r2,r1,r3,'X.X.X..X..xxXxXX'],0,1,-.22)
    din=lambda c:.72+.34*c/2 if c<2 else .8 if 18<=c<20 else .72+.42*(c-20)/2 if 20<=c<22 else 1.
    for q,pn in((c1,.20),(c1,-.24)): M.bate('caixa',caixa,['..o...o.X.o.X.or','XooXooXoXrXrrrrr']+[q,q,q,c2,q,q,q,'X.X.X..Xo.XooXrr']+[q,c2]*4+['....o.......o..r','....X..r....X..r','X..X..X.r.r.X.X.','rrrrrrrrXoXoFoFr']+[q,q,c2,'X.X.X..X..r.rrrr'],0,1,pn,.005,din)
    M.bate('gongue',gongue,[g]*26,0,1,.34,.003,lambda c:1.1 if 18<=c<22 else 1); M.bate('abe',abe,['........X.xxX.xx',e1]+[e1]*8+[e2]*8+['................','........X.xxX.xx',e1,'xxxxxxxxXxXxXxXx']+[e1]*4,0,1,-.42,.005)
    for p,d in((16,1.4),(19,1.2),(22,5),(326,1.4),(329,1.2),(332,1.2),(336,6)): M.poe('apito',apito(M.r,d*M.am/SR),M.onde(p),1,.1)
    return M,M.fecha(dict(marcante=(-6.5,.09,(250,0),(500,-4),(1300,-4),(2600,0)),meiao=(-10,.12,(280,0),(550,-4),(1400,-4),(2800,0)),repique=(-14.5,.14,(300,0),(600,-4),(1500,-4),(3000,0)),caixa=(-16.5,.14,(150,-6),(250,0),(6000,0),(12000,-3)),gongue=(-19.5,.18),abe=(-22,.14,(1500,-9),(3000,0),(9000,-1)),apito=(-21,.35),trompetes=(-5,.20,(180,-12),(320,0),(2600,0),(6000,-2)),trombones=(-7.5,.18,(90,-9),(160,0),(4000,0)),tuba=(-12,.06,(35,-9),(55,0))),sala(M.n,1.5,.018,.45,3),((28,-14),(40,-1),(60,0),(200,0),(320,-1),(900,0),(3000,0),(9000,0),(15000,-3)),cede=(('trompetes','trombones'),('marcante','meiao','repique','caixa','gongue','abe'),2.5))
def coco():
    """Coco de roda em ré, com a sétima abaixada do sertão: pandeiro e ganzá chamam, a rabeca puxa, a viola responde, e no meio fica só o trupé com as palmas"""
    M=Mesa(4320,30,'D | D | D | D | D | C D | D | C D | D | C D | D | C D | G | D | C | D | G | D | Em A | D | D | D | D | D | D | C D | D | C D | G D | C D',(0,.04,-.03,-.07),8)
    A1='D5:2> D5:1 C5:1 A4:2 C5:1 B4:1 A4:2> F#4:1 G4:1 A4:4 | G4:2> G4:1 A4:1 C5:2 B4:1 A4:1 F#4:2> A4:1 G4:1 F#4:1 E4:1 D4:2'; Z=' | '.join(['-:16']*3)
    R1=f'''{Z} | -:12 A4:1 B4:1 C5:2 | {A1} | D4:1 F#4:1 A4:2 D5:2 D5:1 E5:1 F#5:2> E5:1 D5:1 C5:2 A4:2 | C5:2> B4:1 A4:1 G4:2 A4:1 B4:1 A4:3 F#4:1 D4:4
        | D5:2> D5:1 C5:1 A4:2 C5:1 B4:1 A4:1 B4:1 C5:1 A4:1 D5:4 | E5:2> E5:1 D5:1 C5:2 B4:1 G4:1 A4:2> D5:1 C5:1 A4:4 | F#5:2> F#5:1 G#5:1 A5:2 F#5:1 D5:1 E5:2> F#5:1 E5:1 D5:2 A4:2 | G5:2> E5:1 D5:1 C5:2 D5:1 E5:1 D5:2. A4:2. D5:2. -:2
        | D5:6 E5:2~ D5:4 B4:4 | A4:10 -:2 A4:2 B4:2 | C5:6 D5:2 E5:4~ D5:2 C5:2 | D5:10~ -:2 E5:2 F#5:2 | G5:6~ F#5:2 E5:4 D5:4 | F#5:6 E5:2 D5:4 A4:4 | B4:4 D5:2 E5:2 C#5:4 E5:4 | D5:6> -:2 D5:1. -:1 D5:1. -:1 D5:2.> -:2
        | {Z} | -:12 A4:1 B4:1 C5:2 | {A1} | F#5:2> F#5:1 G#5:1 A5:2 F#5:1 D5:1 E5:2> F#5:1 E5:1 D5:2 C5:2 | E5:2> D5:1 C5:1 G4:2 C5:1 D5:1 D5:2 C5:1 A4:1 F#4:4 | B4:2> B4:1 D5:1 G5:2 F#5:1 E5:1 F#5:2> E5:1 D5:1 A4:4 | E5:1 D5:1 C5:1 D5:1 E5:2> C5:2 D5:2.> -:1 D5:1. -:2 D5:2.>'''
    R2=f'''F#4:2> F#4:1 A4:1 F#4:2 A4:1 G4:1 F#4:1 G4:1 A4:1 F#4:1 F#4:4 | C5:2> C5:1 B4:1 G4:2 G4:1 E4:1 F#4:2> A4:1 A4:1 F#4:4 | D5:2> D5:1 E5:1 F#5:2 D5:1 A4:1 C5:2> D5:1 C5:1 A4:2 F#4:2 | E5:2> C5:1 B4:1 G4:2 B4:1 C5:1 A4:2. F#4:2. A4:2. -:2
        | G4:8 G4:8 | F#4:10 -:6 | G4:8 G4:8 | A4:10 -:6 | B4:6 A4:2 G4:8 | A4:8 F#4:8 | G4:8 A4:8 | A4:6> -:2 F#4:1. -:1 F#4:1. -:1 F#4:2.> -:2
        | {Z} | -:16 | F#4:2> F#4:1 A4:1 F#4:2 A4:1 G4:1 F#4:2> D4:1 E4:1 F#4:4 | E4:2> E4:1 F#4:1 G4:2 G4:1 F#4:1 D4:2> F#4:1 E4:1 D4:1 C4:1 D4:2 | D5:2> D5:1 E5:1 F#5:2 D5:1 A4:1 C5:2> D5:1 C5:1 A4:2 A4:2 | C5:2> B4:1 G4:1 E4:2 G4:1 A4:1 F#4:2 A4:1 F#4:1 D4:4 | G4:2> G4:1 B4:1 B4:2 D5:1 C5:1 D5:2> C5:1 A4:1 F#4:4 | C5:1 B4:1 G4:1 B4:1 C5:2> G4:2 A4:2.> -:1 F#4:1. -:2 A4:2.>'''
    V1='-:16 | -:4 F#4:1 G4:1 A4:2 D5:2> C5:1 A4:1 F#4:2 A4:2 | -:16 | -:4 A4:1 B4:1 C5:2 D5:1 E5:1 F#5:2> D5:2 A4:2 | -:8 G4:1 A4:1 B4:2 D5:2 B4:2 | -:8 F#4:1 A4:1 D5:2> C5:1 A4:1 F#4:2 | -:16 | D5:2> A4:1 F#4:1 D4:2 -:2 D5:1. -:1 D5:1. -:1 D5:2.> -:2'
    V2='-:16 | -:4 D4:1 E4:1 F#4:2 A4:2> A4:1 F#4:1 D4:2 F#4:2 | -:16 | -:4 F#4:1 G4:1 A4:2 A4:1 C5:1 D5:2> A4:2 F#4:2 | -:8 D4:1 F#4:1 G4:2 B4:2 G4:2 | -:8 D4:1 F#4:1 A4:2> A4:1 F#4:1 D4:2 | -:16 | A4:2> F#4:1 D4:1 A3:2 -:2 A4:1. -:1 A4:1. -:1 A4:2.> -:2'
    M.canta('rabeca',rabeca,R1,0,1,-.12); M.canta('rabeca',rabeca,R2,8,.62,.18); M.canta('pifano',flauta,' | '.join(R1.replace('\n','').split('|')[24:]),24,1,.30,oit=12); [M.dedilha('resposta',viola,t,12,v,pn) for t,v,pn in((V1,1,.42),(V2,.8,.30))]
    a,b,c='0232423202324342','0242324203424232','0232523203425232'; M.ponteia('viola',viola,[a,b,a,c]+[a,b,a,c]*2+[b,a,b,a,b,a,b,'0.0...0.X.X.X...'],0,1,.36,.5,50,57,74); M.ponteia('viola',viola,[a,c,b,c,a,'0232....X..X..X.'],24,1,.36,.5,50,57,74)
    M.anda('baixo',contrabaixo,['R..R..5.R..R..5.']*3+['R..R..5.R.5.3.5.']+['R..R..5.R..R..5.','R..R..5.R..R..5.','R..R..5.R..5..3.','R..R..5.R..R.5.R']*2+['R..R..5.R..5..3.','R..R..5.R..R..5.']*3+['R..R..5.R..R..3.','R..R..--R.R.R.--'],0,1,(33,45)); M.anda('baixo',contrabaixo,['R..R..5.R..R..5.']*3+['R..R..5.R..R.5.R','R..R..5.R..R..5.','R...R...R..R..R.'],24,1,(33,45))
    z1,z2,z3,z4='X..x..m.X..x..m.','X..x..m.X.xx..mx','X..X..m.x.mX..m.','X..x..mxX.xX.xX.'; h1,h2='..x...x...x...x.','..x...x..xx...xx'; p1,p2,p3='TjJjTjSjTjJTjjSj','TjjTjjSjTjSTjJSj','TjJTjjSjTjJjTSSj'; f1='X.xX.xX.X.xX.xX.'; pa,pb='X..X..X.X..X..X.','....X.......X...'; ga='xoXoxoXoxoXoxoXo'
    M.bate('zabumba',zabumba,['X...............','X..x..m.X..x..m.',z1,z4]+[z1,z2,z1,z4]*2+[z3,z1,z3,z2,z3,z1,z2,'X..X..m.X.X.X...']+['X...............','........X..X..X.','X..X..X.........','X..X..X.X.X.X.X.']+[z1,z2,z3,z4,z2,'X...X...X..X..X.'],0,1,0,.003); M.bate('bacalhau',bacalhau,['................',h1,h1,h2]+[h1,h2]*7+[h1,'X..X..X.X.X.X...']+['................']*3+['........x.x.xxxx']+[h1,h2,h1,h2,h1,'X...X...X..X..X.'],0,1,.08)
    M.bate('pandeiro',pandeiro,['TjJTjSJjTjSTjSSj',p1,p2,p3]+[p1,p2,p1,p3]*4+['................','........TjSjTSSj','................','SjjSjjSjSjSjSSSS']+[p1,p2,p1,p3,p2,'TjJjSjJjS..S..S.'],0,1,-.34); M.bate('ganza',ganza,['....xoXoxoXoxoXo']+[ga]*18+['xoXoxoXoX.X.X...']+[ga]*9+['xoXoxoXoX..X..X.'],0,1,.5)
    M.bate('palmas',palmas,['................',pb,pa,pa]+[pa]*8+[pb]*7+['X..X..X.X.X.X...']+[pa,pa,pb,'X..X..X.X.X.X.X.']+[pa]*5+['X...X...X..X..X.'],0,1,0,.006); M.bate('trupe',pisada,['................','................',f1,f1]+[f1]*8+['................']*6+['........X.xX.xX.','X..X..X.X.X.X...']+['X.xxX.xxX.xxX.X.','X.xX.xX.xxX.X.X.','xxXxxXxxXxxXxXxX','X.xX.xX.X.X.xxxx']+[f1]*5+['X...X...X..X..X.'],0,1,0,.004,lambda c:1.15+.1*(c-20)/4 if 20<=c<24 else .42)
    return M,M.fecha(dict(rabeca=(-4.5,.18,(170,-14),(240,0),(3200,0),(7000,-3)),pifano=(-11.5,.26,(300,-9),(700,0),(5000,0)),resposta=(-7,.16,(110,-9),(180,0)),viola=(-15,.13,(90,-8),(160,0),(2500,0),(5000,1)),baixo=(-10.5,.05,(38,-10),(60,0),(700,0),(2500,-4)),zabumba=(-8.5,.08,(38,-9),(60,0)),bacalhau=(-20.5,.14),pandeiro=(-14,.10,(5000,0),(9000,-2)),ganza=(-22.5,.10,(3000,-9),(5000,0),(10000,-2)),palmas=(-17.5,.20),trupe=(-11.5,.15)),sala(M.n,.95,.010,.45,5),((28,-14),(42,-1),(60,0),(9000,0),(15000,-3)),cede=(('rabeca','resposta'),('zabumba','bacalhau','pandeiro','ganza','palmas','trupe','viola'),1.5))
def brega():
    """Brega dançante em mi menor: a guitarra com chorus abre, o órgão canta a saudade, o refrão ganha cordas de teclado, a bateria eletrônica quebra sozinha e a guitarra devolve a melodia"""
    M=Mesa(3750,32,'Em | C | Am | B7 | Em | Em | Am | Am | D | D7 | G | B7 | C | D | Bm | Em | Am | D | G | B7 | Em | Em | Em | B7 | Em | Em | Am | Am | D | G | C | B7',(0,0,0,0),5); Z=' | '.join(['-:16']*4)
    G0='E5:2> D5:1 B4:2 G4:1 B4:2 E5:2> F#5:1 G5:2 F#5:1 E5:2 | E5:2> D5:1 C5:2 G4:1 C5:2 E5:2> F#5:1 G5:2 E5:1 C5:2 | C5:2> B4:1 A4:2 E4:1 A4:2 C5:2> D5:1 E5:2 D5:1 C5:2 | B4:2> A4:1 F#4:2 D#4:1 F#4:2 B4:2> C#5:1 D#5:2 F#5:1 B5:2'
    G1='-:2 B4:1 B4:1 B4:2> C5:1 B4:1 G4:2 B4:1 E5:1 G5:2> F#5:2 | E5:3> D5:1 B4:4 -:2 G4:1 A4:1 B4:2 D5:2 | C5:2> C5:1 D5:1 E5:2 C5:2 A4:2 C5:1 E5:1 A5:2> G5:2 | E5:6> -:2 C5:1 D5:1 E5:2 G5:2 F#5:2 | F#5:3> E5:1 D5:2 F#5:2 A5:3> G5:1 F#5:2 D5:2 | B4:2 D5:2 G5:4> G5:1 F#5:1 D5:1 B4:1 G4:4 | E5:3> G5:1 E5:2 C5:2 G4:2 C5:2 E5:2 G5:2 | F#5:3> D#5:1 B4:2 A4:2 F#4:4 B4:4'
    G2='-:2 G4:1 G4:1 G4:2> A4:1 G4:1 E4:2 G4:1 B4:1 B4:2> A4:2 | G4:3> F#4:1 G4:4 -:2 E4:1 F#4:1 G4:2 B4:2 | A4:2> A4:1 B4:1 C5:2 A4:2 E4:2 A4:1 C5:1 C5:2> B4:2 | C5:6> -:2 A4:1 B4:1 C5:2 E5:2 D5:2 | D5:3> C5:1 A4:2 D5:2 F#5:3> E5:1 D5:2 A4:2 | G4:2 B4:2 B4:4> B4:1 A4:1 B4:1 G4:1 D4:4 | C5:3> E5:1 C5:2 G4:2 E4:2 G4:2 C5:2 E5:2 | D#5:3> B4:1 F#4:2 F#4:2 D#4:4 F#4:4'
    O1='-:16 | -:16 | -:16 | -:12 F#4:2 A4:2 | B4:6> C5:1 B4:1 G4:4 A4:2 B4:2 | E5:8> -:4 D5:2 C5:2 | C5:6> D5:1 C5:1 A4:4 C5:2 D5:2 | E5:8> -:4 E5:2 F#5:2 | F#5:6> E5:2 D5:4 A4:4 | C5:6> B4:2 A4:4 -:2 A4:1 B4:1 | B4:4 D5:4 G5:6> F#5:2 | F#5:4> D#5:4 B4:6 -:2 | G5:3> G5:1 E5:2 G5:2 A5:4> G5:4 | F#5:3> F#5:1 D5:2 F#5:2 A5:4> F#5:4 | D5:3> D5:1 B4:2 D5:2 F#5:4> E5:2 D5:2 | E5:8> -:4 G5:2 E5:2 | C5:3> C5:1 A4:2 C5:2 E5:4> C5:4 | D5:3> D5:1 A4:2 D5:2 F#5:4> A5:4 | B5:6> A5:2 G5:4 D5:4 | F#5:3> A5:1 F#5:2 D#5:2 B4:4 -:4'
    O2=' | '.join([Z,Z,Z])+' | E5:3> E5:1 C5:2 E5:2 E5:4> E5:4 | D5:3> D5:1 A4:2 D5:2 F#5:4> D5:4 | B4:3> B4:1 F#4:2 B4:2 D5:4> B4:4 | B4:8> -:4 E5:2 B4:2 | A4:3> A4:1 E4:2 A4:2 C5:4> A4:4 | A4:3> A4:1 F#4:2 A4:2 D5:4> F#5:4 | G5:6> F#5:2 D5:4 B4:4 | D#5:3> F#5:1 D#5:2 B4:2 F#4:4 -:4'
    O3='-:8 A4:4 D5:4 | D5:8> B4:4 D5:4 | C5:8> E5:4 C5:4 | B4:4 D#5:4 F#5:6> -:2'
    M.canta('orgao',orgao,O1,0,1,-.08); M.canta('orgao',orgao,O2,0,.6,.10); M.canta('orgao',orgao,O3,28,.7,-.08); M.dedilha('guitarra',limpa,G0,0,1,.22,0,1.5); M.dedilha('guitarra',limpa,G1,24,1,.22,0,1.4); M.dedilha('guitarra',limpa,G2,24,.75,.10,0,1.4)
    R1='-:16 | -:8 B5:1 G5:1 E5:1 D5:1 E5:4 | -:16 | -:8 A5:1 E5:1 C5:1 B4:1 C5:2 E5:2 | -:16 | -:12 F#5:1 D5:1 C5:1 A4:1 | -:16 | -:12 B4:1 D#5:1 F#5:1 A5:1 | -:16 | -:16 | -:16 | -:8 E5:1 G5:1 B5:1 G5:1 E5:4 | -:16 | -:16 | -:16 | -:10 F#5:1 A5:1 B5:4'; M.dedilha('guitarra',limpa,R1,4,.8,.30,0,1.4)
    a,b,c='0.2.3.4.1.4.3.2.','0.2.4.3.1.3.4.3.','0.23423.1.34234.'; x='..x...x...x...x.'; M.ponteia('base',limpa,[x]*4+[a,b]*4+[c]*7+['0.23423.X...X...'],0,1,-.52,.55,45,57,72); M.ponteia('base',limpa,[a,b,a,b]+[c]*3+['0.23423.X.X.X...'],24,1,-.52,.55,45,57,72)
    cama(M,'cama',['X...............']*4,0,.7); cama(M,'cama',['X...............']*8,12); cama(M,'cama',['X...............']*8,24,.8)
    r,q,w='R..R..5.R..R..5.','R..R..5.R..5..a.','R..R8.5.R..R8.5.'; M.anda('baixo',baixo,[r,r,r,q]+[r,q]*4+[w,w,w,'R..R8.5.R..5..3.']*2,0,1,(33,45),.86); M.anda('baixo',baixo,['R..R..8.5..3.R..','R..R..8.5.3.R.--']+[r,q]*3+['R..R8.5.R..R8.5.','R..R8.5.R.R.5.a.'],22,1,(33,45),.86)
    k1,k2,k3='X.....x.X.X.....','X.....x.X.X....x','X...X...X...X...'; s1,s2='....X.......X...','....X..x....X..x'; h1,h2='X.x.X.x.X.x.X.x.','xxAxxxAxxxAxxxAx'; z='................'
    M.bate('bumbo',bumbo,[k1,k2,k1,'X.....x.X...X.x.']+[k1,k2]*4+[k3,'X...X...X...X.x.']*4+['X..X..X...X.X...','X..X..X.........',k3,'X...X...X.X.X.X.']+[k1,k2]*2+[k3,k3,k3,'X...X...X..X..X.'],0,1,0,.001); M.bate('caixa',caixa_e,[s1,s2,s1,'....X..x.xX.XxXX']+[s1,s2]*3+[s1,'....X..x.X..XXxX']+[s1,s2]*3+[s1,'....X..x.xX.XXXX']+['....X..x....X...','....X...........','....X.......X..x','x.x.x.x.xxxxXXXX']+[s1,s2]*3+[s1,'....X..X..X.XxXX'],0,1,0,.0015,lambda c:.6+.5*(c-23) if 23<=c<24 else 1)
    M.bate('palma',palma_e,[s1]*8+[s1,s1,'..X...X...X...X.',s1],12,1,0,.002); M.bate('palma',palma_e,[s1]*4,28,1,0,.002); M.bate('chimbal',chimbal,[h1,h1,h1,'X.x.X.x.X.x.X.A.']+[h1,h1,h1,'X.x.X.x.X.x.A.x.']*2+[h2]*8+['X.x.X.x.X.x.X.x.',z,'x.A.x.A.x.A.x.A.',z]+[h1,h1,h1,'X.x.X.x.X.x.A.x.']+[h2]*4,0,1,.28,.0015)
    b1,b2='a.aga.g.a.aga.gg','a.aga.gAa.aga.gG'; M.bate('bongo',bongo,[b1,b2]*6+[z]*8+['A.agA.g.A.agA.gg','A.agA.gGA.aGA.GG','a.aAg.aAa.gAaAgG','A.aAg.aAA.gAAAGG']+[b1,b2]*4,0,1,-.34,.003); M.bate('tom',tom_e,['..............GG','........A.AM.MGG',z,'A.A.M.M.AAMMGGGG'],20,1,.1,.002); M.bate('tom',tom_e,['............AMGG'],31,1,.1,.002); M.bate('tom',tom_e,['..........A.M.GG'],11,.8,.1,.002); M.bate('sino',cincerro,['X.x.X.x.X.x.X.x.']*8,12,.6,.42,.002); M.bate('sino',cincerro,['X.x.X.xxX.x.X.xx']*4,20,1,.42,.002)
    for c,v in((0,.7),(4,.7),(12,1),(16,.6),(24,1),(28,.6)): M.poe('prato',prato(M.r,1.9),M.onde(c*16,0),v,-.3)
    y=prato(M.r,1.7)[::-1]*np.linspace(0,1,int(SR*1.7))**1.5; M.poe('prato',y,24*16*M.am-len(y),.8,.1)
    for k,m in(('guitarra',.75),('base',.8)): M.c[k]=coral(M.c[k].astype(float),mistura=m)
    M.c['guitarra']=repete(M.c['guitarra'],M.am); M.c['orgao']=repete(coral(M.c['orgao'].astype(float),.0016,.009,(37,45),.35),M.am,((4,.16),(8,.07)))
    return M,M.fecha(dict(orgao=(-4.5,.14,(150,-8),(260,0),(3500,0),(8000,-4)),guitarra=(-5.5,.14,(130,-10),(220,0),(2500,1),(6000,0)),base=(-15,.14,(120,-10),(240,-1),(2500,1)),cama=(-18,.20,(150,-10),(300,0),(4000,-2)),baixo=(-8.5,0,(36,-14),(52,-5),(80,0)),bumbo=(-9.5,.02,(36,-12),(52,-4),(80,0)),caixa=(-12,.12),palma=(-17,.20),chimbal=(-22,.05),bongo=(-18,.12),tom=(-10,.16),sino=(-22,.14),prato=(-20,.10)),sala(M.n,1.15,.014,.6,7),((28,-14),(40,-1),(56,0),(9000,0),(15000,-3)),cede=(('orgao','guitarra'),('base','cama','caixa','palma','chimbal','bongo'),1.5))
def noite():
    """Choro-canção de beira de rio, em sol menor: o violão abre, o clarinete conta, a flauta responde em maior, e os dois terminam juntos sobre contrabaixo e escovinha"""
    M=Mesa(5760,24,'Gm | Gm/F | Eb7M | D7 | Gm | D7/F# | Fm6 | C7/E | Cm7/Eb | Bb/D G7/B | Aø | D7 | Eb7M | F7 | Bb/D | B° | Cm7 | F7 | Bb Eb7M | Aø D7 | Gm | D7/F# | Cm6/Eb D7 | Gm',(0,.05,-.02,-.05),13); Z=' | '.join(['-:16']*3)
    C=f'''{Z} | -:10 D4:1 F#4:1 A4:1 C5:1 Eb5:1 D5:1 | Bb4:5> A4:1 Bb4:2 D5:3 C5:1 Bb4:2 G4:2 | A4:3> Bb4:1 A4:2 F#4:2 C5:5 Bb4:1 A4:2 | Ab4:5> G4:1 Ab4:2 D5:3 C5:1 Ab4:2 F4:2 | G4:3> Ab4:1 G4:2 E4:2 Bb4:6 -:2 | Eb5:5> D5:1 Eb5:2 G5:3 F5:1 Eb5:2 C5:2 | D5:3> Eb5:1 D5:2 Bb4:2 F5:4 D5:2 B4:2 | C5:5> B4:1 C5:2 Eb5:3 D5:1 C5:2 A4:2 | A4:3> Bb4:1 A4:1 G4:1 F#4:2 D5:6 -:2
        | Bb3:6 D4:2 G4:8 | C4:6 Eb4:2 A3:8 | Bb3:6 D4:2 F4:8 | D4:6 F4:2 B3:8 | Eb4:6 D4:2 C4:8 | A3:6 C4:2 Eb4:4 C4:4 | D4:8 Bb3:8 | C4:8 D4:1> F#4:1 A4:1 C5:1 D5:1> Eb5:1 C5:1 A4:1 | Bb4:5> A4:1 Bb4:2 D5:3 C5:1 Bb4:2 G4:2 | A4:3> Bb4:1 A4:2 F#4:2 C5:5 Bb4:1 A4:2 | G4:3> A4:1 C5:2 Eb5:2 D5:2 C5:1 A4:1 F#4:2 A4:2 | G4:10> -:6'''
    F=' | '.join([Z]*4)+''' | G5:6> F5:1 G5:1 Bb5:4 G5:2 F5:2 | A5:6> G5:1 F5:1 C5:6 -:2 | F5:6> Eb5:1 F5:1 Bb5:4 F5:2 D5:2 | Ab5:6> G5:1 F5:1 D5:4 F5:2 Ab5:2 | G5:6> F5:1 Eb5:1 C5:4 Eb5:2 G5:2 | F5:2 A5:2 C6:5> Bb5:1 A5:2 F5:2 Eb5:2 | D5:4 F5:4 G5:4 Bb5:4 | A5:4> G5:2 Eb5:2 D5:2. -:6 | D5:5 C5:1 D5:2 G5:3 F5:1 D5:2 Bb4:2 | F#5:3 G5:1 F#5:2 D5:2 A5:5 G5:1 F#5:2 | Eb5:3 F5:1 G5:2 C6:2 A5:4 F#5:2 C5:2 | Bb5:2 A5:2 G5:6 -:6'''
    V='Bb4:3> A4:1 G4:4 D5:4 Bb4:4 | Bb4:3> C5:1 D5:4 G5:4 F5:4 | G5:3> F5:1 Eb5:2 D5:2 Bb4:4 D5:4 | C5:3> Bb4:1 A4:2 F#4:2 -:8'
    B=f'''{Z} | -:16 | -:16 | -:12 D3:1 C3:1 A2:1 F#2:1 | -:16 | -:12 G2:1 Bb2:1 C3:1 D3:1 | -:16 | -:12 B2:1 D3:1 B2:1 G2:1 | -:16 | -:8 D2:2 F#2:1 A2:1 C3:1 A2:1 C3:1 D3:1 | {Z} | -:12 B2:1 D3:1 F3:1 D3:1 | -:16 | -:12 F2:1 A2:1 C3:1 A2:1 | -:16 | -:16 | -:16 | -:12 A2:1 C3:1 D3:1 D3:1 | -:16 | -:6 G2:2 Bb2:1 D3:1 G3:2 F3:1 D3:1 Bb2:1 A2:1'''
    M.canta('clarinete',clarinete,C,0,1,-.16); M.canta('flauta',flauta,F,0,1,.20); M.dedilha('solo',violao,V,0,1,.05,0,1.5); M.dedilha('violao',violao,B,0,1.05,.12,0,1.05)
    a,b,c,d='0..x..x.1..x..x.','0..x..x.1.2.3.4.','0.2.3.4.1.4.3.2.','0..23.4.1..43.2.'; M.ponteia('violao',violao,[c,d,c,'0.2.3.4.1...x...']+[a,'0..x..x.1..x....',a,'0..x..x.1..x....',a,'0..x..x.1..x....',b,'0..x..x.........']+[d,c,d,'0..23.4.1..4....',d,'0..23.4.1..4....','0.2.3.4.0.4.3.2.','0..x..x.X.......']+[a,'0..x..x.1..x....','0..x..x.0..x..x.','0..x............'],0,.9,.12,1.5,40,55,68,.007,.011)
    e,g='R.......5...R.5.','R.......5...5.a.'; M.anda('contrabaixo',contrabaixo,['R.......5...R...','R.......5...3...','R.......5...R...',g]+[e,g,e,g,e,'R.....5.R...5.a.',e,g]+[e,g]*3+['R.....5.R...5.a.','R.......R.-.....']+[e,g,'R.....5.R...5.a.','R.......5...-...'],0,1,(31,43),.96,.006)
    for p in range(0,24*16,4): M.poe('vassoura',varre(M.r,4.3*M.am/SR,(1 if p%8==0 else .72)*(1+.08*M.r.normal()),.4),M.onde(p,.008),1,.3 if p%8==0 else -.25)
    t1,t2='....X..o....X...','....X.......X.oo'; M.bate('escova',escova,[t1,t1,t1,'....X..o....X.oo']+[t1,t2,t1,t1]*3+[t1,t2,t1,'....X...X.......']+[t1,t2,t1,'....X..o....o...'],0,1,-.1,.006); M.bate('pezinho',pezinho,['....X.......X...']*24,0,1,.3,.004)
    return M,M.fecha(dict(clarinete=(-6.5,.26,(120,-9),(200,0),(4000,0),(8000,-4)),flauta=(-6.5,.28,(200,-12),(350,0),(5000,0),(9000,-4)),solo=(-7.5,.20,(70,-6),(140,0),(3500,2)),violao=(-9,.17,(60,-8),(95,-1),(200,-1),(400,0),(3000,2)),contrabaixo=(-9,.05,(36,-13),(50,-4),(75,0),(900,0)),vassoura=(-21,.10),escova=(-18,.16),pezinho=(-25,.08)),sala(M.n,1.7,.020,.4,11),((28,-14),(40,-1),(58,0),(9000,0),(15000,-3)),(-17,2.))
# ---------- para a página de lançamento ----------
def mp3(nome,x):
    os.makedirs(PAG,exist_ok=True); x=np.asarray(x)/.95      # o codificador tira 5% do volume nesta taxa; aqui se devolvem
    subprocess.run(['ffmpeg','-v','error','-y','-threads','1','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libmp3lame','-b:a','96k',f'{PAG}/{nome}.mp3'],input=np.asarray(x,'<f4').tobytes(),check=True)
def abre(arq): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-threads','1','-i',arq,'-f','f32le','-ac','2','-ar',str(SR),'-'],check=True,capture_output=True).stdout,'<f4').reshape(-1,2).astype(float)
def mesa():
    """o frevo de hoje em cinco pistas que somadas dão a música: cada instrumento toca na sua, e a sala e o aperto de Faixa.fim se repartem na mesma proporção"""
    FAM=dict(metal='metais',palheta='palhetas',tuba='tuba',surdo='caixa',surdo2='caixa',caixa='caixa',fantasma='caixa',rufo='caixa'); certo=S.frevo(); velho={n:getattr(S,n) for n in('metal','palheta','tuba','perc','Faixa')}; quem=['']; L={}
    def marca(n): return lambda *a,**k:(quem.__setitem__(0,FAM.get(a[0] if n=='perc' else n,'pratos')),velho[n](*a,**k))[1]      # anota quem acabou de tocar
    class Pistas(velho['Faixa']):
        def poe(s,*a,**k): s.x=L.setdefault(quem[0],np.zeros((s.n,2))); super().poe(*a,**k)
        def fim(s,sala=.22):
            for k,x in L.items(): r=sum(np.roll(x[:,::-1],int(dl*SR),0)*g for dl,g in((.031,.5),(.047,.4),(.071,.33),(.103,.25),(.149,.18),(.211,.12))); L[k]=x+sala*np.stack([filt(r[:,c],250,4200) for c in(0,1)],1)
            t=sum(L.values()); p=np.percentile(np.abs(t),99.7); g=np.where(np.abs(t)>1e-9,np.tanh(t/p*.9)/np.where(np.abs(t)>1e-9,t,1),.9/p); return {k:x*g for k,x in L.items()}
    try: [setattr(S,n,marca(n)) for n in('metal','palheta','tuba','perc')]; S.Faixa=Pistas; P=S.frevo()
    finally: [setattr(S,n,f) for n,f in velho.items()]
    e=np.abs(sum(P.values())-certo).max(); assert e<1e-9,f'a soma das pistas não bate com a música: {e}'; v=.8/np.abs(certo).max()      # o mesmo volume que grava() dá à música
    for k,x in P.items(): mp3('mix_'+k,x*v)
    hoje=abre(S.D+'/musica_frevo.ogg'); r=lambda a:10*np.log10((hoje**2).mean()/((hoje-a[:len(hoje)])**2).mean()); return f'mesa do frevo: {len(certo)/SR:.2f} s, soma igual à síntese (erro {e:.0e}); contra musica_frevo.ogg, {r(certo*v):.1f} dB de acerto (o resto é do vorbis) e {r(sum(abre(f"{PAG}/mix_{k}.mp3") for k in P)):.1f} dB já em mp3'
TRECHO=dict(maracatu=(5.75,26),coco=(7.75,30),brega=(0,32),noite=(3.6,24),frevo=(0,32),ciranda=(4,24),mangue=(8,24))      # compasso em que o trecho começa, e quantos a música tem
def trechos(seg=20,entra=.35,sai=1.8):
    """vinte segundos de cada música do rádio, com entrada e saída suaves e todas no mesmo volume"""
    n=int(seg*SR); t=np.arange(n)/SR; e=np.sin(np.pi/2*np.clip(t/entra,0,1))**2*np.sin(np.pi/2*np.clip((seg-t)/sai,0,1))**2
    for k,(c,tot) in TRECHO.items():
        if os.path.exists(a:=f'{S.D}/musica_{k}.ogg'): x=abre(a); i=int(c/tot*len(x)-entra*.8*SR); y=x[np.arange(i,i+n)%len(x)]*e[:,None]; mp3('radio_'+k,y*10**((-12-lufs(y))/20))
    return 'trechos da página: '+', '.join(TRECHO)
def grava(nome,x,teto=-1.25):
    """grava como as outras músicas e confere o arquivo pronto: a compressão levanta alguns picos, e cada um que passa do teto se abaixa só ali, sem tirar volume do resto. O arquivo do jogo só troca no fim"""
    T=10**(teto/20); b=32; casa=S.D
    with tempfile.TemporaryDirectory() as S.D:
        for _ in range(6):
            S.grava(nome,x,5,np.abs(x).max()); p=np.abs(sobe(abre(f'{S.D}/{nome}.ogg'))).max(1); p=np.pad(p,(0,-len(p)%(4*b))).reshape(-1,4*b).max(1)
            if p.max()<=T: break
            g=minimum_filter1d(np.minimum(1,T*.985/p.clip(1e-9)),13,mode='wrap'); j=np.hanning(13)[1:-1]; g=np.convolve(np.r_[g[-5:],g,g[:5]],j/j.sum(),'valid'); x=x*np.interp(np.arange(len(x)),np.arange(-1,len(g)+1)*b+b/2,np.r_[g[-1],g,g[0]])[:,None]
        shutil.move(f'{S.D}/{nome}.ogg',f'{casa}/{nome}.ogg')
    S.D=casa; return 20*np.log10(p.max())
def faz(n):
    if n in('mesa','trechos'): return globals()[n]()
    M,x=globals()[n](); f,ruim=M.confere(); assert not ruim,f'nota a meio tom do acorde em tempo forte: {ruim}'; p=grava('musica_'+n,x); return f'musica_{n}: {len(x)/SR:.2f} s, {15*SR/M.am:.1f} bpm, {lufs(abre(f"{S.D}/musica_{n}.ogg")):.1f} LUFS, pico {p:.1f} dBTP, {f} tempos fortes conferidos'
if __name__=='__main__':
    for n in sys.argv[1:] or ['maracatu','coco','brega','noite','mesa','trechos']: print(faz(n),flush=True)
