"""Sintetiza todos os efeitos e as músicas originais (frevo, maracatu, ciranda). Uso: python3 05_sons.py [nomes...]"""
import numpy as np, os, sys, wave, subprocess, tempfile
from concurrent.futures import ProcessPoolExecutor
D=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'sons'); os.makedirs(D,exist_ok=True); SR=32000
def filt(x,lo=0,hi=1e9,q=2):
    f=np.fft.rfftfreq(len(x),1/SR); X=np.fft.rfft(x); g=np.ones_like(f)
    if lo: g*=1/np.sqrt(1+(lo/np.maximum(f,1e-3))**(2*q))
    if hi<1e8: g*=1/np.sqrt(1+(f/hi)**(2*q))
    return np.fft.irfft(X*g,len(x))
T=lambda d:np.arange(int(SR*d))/SR
def ruido(d,s=0): return np.random.default_rng(s).normal(size=int(SR*d))
def grava(n,x,q=4,ganho=.89):
    x=np.asarray(x,float); x=x/max(1e-9,np.abs(x).max())*ganho; ch=1 if x.ndim==1 else 2
    with tempfile.NamedTemporaryFile(suffix='.wav',delete=False) as t: nm=t.name
    with wave.open(nm,'wb') as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',nm,'-c:a','libvorbis','-q:a',str(q),f'{D}/{n}.ogg'],check=True); os.unlink(nm)
env=lambda t,a,d:np.minimum(t/a,1)*np.exp(-t/d)
def varre(d,f0,f1,k=1.): t=T(d); f=f0*(f1/f0)**((t/d)**k); return np.sin(2*np.pi*np.cumsum(f)/SR),t
def fx():
    F={}
    t=T(.22); F['bipe']=np.sign(np.sin(2*np.pi*620*t))*.3*env(t,.004,.09)+np.sin(2*np.pi*620*t)*env(t,.004,.1)
    t=T(.75); F['largou']=sum(np.sin(2*np.pi*f*t)+.3*np.sin(4*np.pi*f*t) for f in(880,1108,1318))*env(t,.004,.28)
    s,t=varre(.9,90,520,.6); F['turbo']=filt(ruido(.9,1),300,5200)*env(t,.03,.32)*.8+np.tanh(s*3)*.35*env(t,.02,.3)
    t=T(.5); F['choque']=filt(ruido(.5,2),60,2600)*np.exp(-t/.07)+np.sin(2*np.pi*70*t*np.exp(-t*2))*np.exp(-t/.13)*1.6+sum(np.sin(2*np.pi*f*t) for f in(523,811,1290))*.12*np.exp(-t/.09)
    t=T(.55); n=[784,988,1175,1568]; F['caixa']=sum(np.where(t>i*.055,np.sin(2*np.pi*f*(t-i*.055))*np.exp(-np.maximum(t-i*.055,0)/.11),0) for i,f in enumerate(n))+filt(ruido(.55,3),3000)*.15*np.exp(-t/.05)
    t=T(.4); F['moeda']=np.where(t<.07,np.sin(2*np.pi*1319*t),np.sin(2*np.pi*1976*t)+.25*np.sin(2*np.pi*3952*t))*np.exp(-t/.12)
    t=T(.09); F['item']=np.sin(2*np.pi*980*t)*env(t,.002,.022)+.4*np.sin(2*np.pi*1960*t)*env(t,.002,.012)
    t=T(.7); F['agua']=filt(ruido(.7,4),350,3600)*env(t,.012,.17)+filt(ruido(.7,5),1500,7000)*.4*env(t,.08,.2)
    s,t=varre(.28,260,760,.7); F['pulo']=s*env(t,.005,.12)
    s,t=varre(.6,420,1260); F['escudo']=(s+.4*np.sin(2*np.pi*1260*t+4*np.sin(2*np.pi*7*t)))*env(t,.05,.25)
    s,t=varre(.55,1500,240); F['escudo_quebra']=s*np.exp(-t/.14)*.7+filt(ruido(.55,6),1800)*np.exp(-t/.09)
    def canto():        # galo cantando: fonte rica em harmônicos com contorno de altura
        x=[]; 
        for d,a,b,c in((.16,520,760,.9),(.13,760,700,.7),(.2,700,980,1.),(.62,1010,560,1.)):
            t=T(d); f=np.linspace(a,b,len(t))*(1+.018*np.sin(2*np.pi*31*t)); p=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(h*p)/h**.7 for h in range(1,9)); y*=np.minimum(t/.02,1)*np.minimum((d-t)/.04,1)*c; x+=[y,np.zeros(int(SR*.02))]
        return filt(np.concatenate(x),500,5200)
    F['galo']=canto()
    t=T(1.5); F['trovao']=filt(ruido(1.5,7),25,420)*env(t,.006,.45)*2+filt(ruido(1.5,8),900,6000)*np.exp(-t/.05)
    s,t=varre(.25,520,190); F['solta']=s*env(t,.004,.09)+filt(ruido(.25,9),400,2500)*.2*np.exp(-t/.04)
    s,t=varre(.45,300,1250,.5); F['lanca']=filt(ruido(.45,10),700,5000)*env(t,.02,.12)+s*.45*env(t,.01,.14)
    t=T(.95); f=np.linspace(700,190,len(t))*(1+.25*np.sin(2*np.pi*9*t)); F['batida']=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.4)*.6+filt(ruido(.95,11),80,2200)*np.exp(-t/.08)*1.2
    def arp(ns,d,dur): 
        t=T(d*len(ns)+dur); x=np.zeros(len(t))
        for i,m in enumerate(ns): y=metal(mid(m),d*1.6 if i<len(ns)-1 else dur,.8); a=int(i*d*SR); x[a:a+len(y)]+=y[:len(x)-a]
        return x
    F['volta']=arp([72,76,79,84],.09,.45); F['vitoria']=arp([67,72,76,79,76,79,84],.13,1.2); F['derrota']=arp([67,65,63,62,60],.19,.8)
    t=T(.35); F['faisca']=filt(ruido(.35,12),2600,11000)*env(t,.004,.09)+np.sin(2*np.pi*1480*t)*.4*env(t,.003,.08)
    s,t=varre(.5,440,1760,.8); F['manobra']=(s+.5*np.sin(2*np.pi*2*np.cumsum(440*4**((t/.5)**.8))/SR))*env(t,.01,.2)
    t=T(.3); F['pouso']=np.sin(2*np.pi*85*t*np.exp(-t*3))*np.exp(-t/.07)+filt(ruido(.3,13),200,1600)*.5*np.exp(-t/.04)
    t=T(.06); F['clique']=np.sin(2*np.pi*1500*t)*env(t,.001,.012)
    # laços: comprimento inteiro de ciclos -> emenda perfeita
    d=1.; t=T(d); p=2*np.pi*62*t; am=1+.35*np.sin(2*np.pi*31*t); r=filt(ruido(d,14),90,900); F['motor']=np.tanh((sum(np.sin(h*p+h*h*.7)/h**.85 for h in range(1,14))*am+.35*r)*.9)
    r=filt(ruido(d,15),900,3800); F['pneu']=r*.8+sum(np.sin(2*np.pi*f*t+3*np.sin(2*np.pi*11*t)) for f in(1130,1510))*.35
    for n,x in F.items(): grava(n,x,3)
    return 'efeitos '+str(len(F))
def golpes():      # brega funk do MC Passinho e sineta da escola
    F={}; d16=.085; n=int(SR*(32*d16+.5)); x=np.zeros(n)
    def poe(y,p,v): i=int(p*d16*SR); x[i:i+len(y)]+=y[:n-i]*v
    t=T(.20); bumbo=np.sin(2*np.pi*(52*t+7*(1-np.exp(-t/.022))*.5))*np.exp(-t/.075)+filt(ruido(.20,41),1500,6000)*.25*np.exp(-t/.004)
    t=T(.13); lata=(sum(np.sin(2*np.pi*f*t) for f in(782,1240,1893,2710))*.28+filt(ruido(.13,42),2200,9000)*.8)*np.exp(-t/.032)
    t=T(.05); chia=filt(ruido(.05,43),6500)*np.exp(-t/.012)
    for i in range(32):
        if i%16 in(0,3,6,8,11,14): poe(bumbo,i,1.25)
        if i%16 in(3,6,11,14) or i in(29,31): poe(lata,i,.75)
        if i%2==0: poe(chia,i,.35)
    for p,m in((0,69),(3,72),(6,76),(8,74),(11,72),(14,69),(16,67),(19,72),(22,76),(24,79),(27,76),(30,74)):
        t=T(.20); f=mid(m); y=np.tanh(2.2*(np.sin(2*np.pi*f*t)+.5*np.sin(4*np.pi*f*t)+.33*np.sin(6*np.pi*f*t)))*np.exp(-t/.085); poe(y,p,.36); poe(y,p+1.5,.12); t=T(.22); g=mid(m-36); poe(np.tanh(2*np.sin(2*np.pi*g*t))*np.exp(-t/.12),p,.55)
    F['passinho']=np.tanh(x*.8)
    t=T(1.35); am=.35+.65*np.abs(np.sin(2*np.pi*11.5*t))**.5; F['sineta']=(sum(np.sin(2*np.pi*f*t)*a for f,a in((1410,1),(2230,.7),(3380,.5),(4720,.3)))*am+filt(ruido(1.35,44),3000)*.12*am)*np.minimum(t/.01,1)*np.where(t>.95,np.exp(-(t-.95)/.11),1)
    for k,y in F.items(): grava(k,y,4)
    return 'golpes '+str(len(F))
def rua():      # cena viva: o que tomba, late, voa e estoura
    F={}; bate=lambda t,f,d:np.sin(2*np.pi*f*t*np.exp(-t*2.5))*np.exp(-t/d)
    t=T(.45); F['tomba_plastico']=sum(np.where(t>a,bate(np.maximum(t-a,0),f,.045)*g,0) for a,f,g in((0,310,1),(.13,365,.5),(.23,340,.3)))+filt(ruido(.45,21),700,3800)*np.exp(-t/.030)*.9
    t=T(.6); F['tomba_madeira']=sum(np.where(t>a,(bate(np.maximum(t-a,0),f,.05)+.6*bate(np.maximum(t-a,0),f*2.63,.03))*g,0) for a,f,g in((0,190,1),(.09,240,.7),(.17,215,.55),(.30,265,.3)))+filt(ruido(.6,22),500,4200)*np.exp(-t/.05)*.8
    t=T(.35); F['tomba_coco']=bate(t,420,.05)+.5*bate(t,900,.025)+np.where(t>.12,bate(np.maximum(t-.12,0),460,.04)*.45,0)
    t=T(.4); f=np.linspace(260,150,len(t)); F['bola']=np.sin(2*np.pi*np.cumsum(f)/SR+1.5*np.sin(2*np.pi*95*t)*np.exp(-t/.05))*np.exp(-t/.10)
    t=T(1.1); F['alfaia']=np.sin(2*np.pi*(62*t+9*(1-np.exp(-t/.03))*.09))*np.exp(-t/.30)*1.3+filt(ruido(1.1,23),120,1400)*np.exp(-t/.025)*.8
    def au(f0,d,s):
        t=T(d); f=f0*(1+.55*np.sin(np.pi*np.minimum(t/d*1.15,1))); p=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(h*p)*np.exp(-((h*f0-1050)/900)**2) for h in range(1,12)); return (y+.9*filt(ruido(d,s),600,3200)*.6)*np.minimum(t/.012,1)*np.minimum((d-t)/.05,1)
    F['latido']=np.concatenate([au(330,.15,24),np.zeros(int(.10*SR)),au(350,.13,25),np.zeros(int(.26*SR)),au(320,.17,26)])
    t=T(1.5); F['revoada']=filt(ruido(1.5,27),350,3600)*(.25+.75*np.clip(np.sin(2*np.pi*13*t*(1-.12*t)),0,1)**2)*np.minimum(t/.03,1)*np.exp(-t/.45)+.4*filt(ruido(1.5,28),700,5200)*np.clip(np.sin(2*np.pi*16.5*t+1),0,1)**2*np.exp(-t/.35)
    t=T(2.0); a=.55; F['rojao']=np.where(t<a,filt(ruido(2.,29),1400,6000)*.16*np.minimum(t/.1,1)+np.sin(2*np.pi*np.cumsum(np.linspace(700,2300,len(t)))/SR)*.05,0)+np.where(t>a,(filt(ruido(2.,30),30,700)*2.6*np.exp(-np.maximum(t-a,0)/.16)+filt(ruido(2.,31),1500,9000)*.35*np.exp(-np.maximum(t-a,0)/.5)*(np.random.default_rng(5).random(len(t))>.55)),0)
    t=T(.7); g=((t<.16)|(t>.26)).astype(float); g=np.convolve(g,np.ones(400)/400,'same'); F['buzina']=np.tanh(sum(np.sin(2*np.pi*f*h*t)/h for f in(392,494) for h in(1,2,3,4,5)))*g*np.minimum((.7-t)/.05,1)*np.minimum(t/.01,1)
    for n,x in F.items(): grava(n,x,3)
    return 'rua '+str(len(F))
mid=lambda m:440*2**((m-69)/12)
# ---------- instrumentos ----------
def metal(f,d,v=1.,br=1.,vib=.004):
    t=T(d+.09); a=np.minimum(t/.018,1)*np.where(t>d,np.exp(-(t-d)/.028),1)*(.78+.22*np.exp(-t/.09)); ph=2*np.pi*f*t+vib*f/5.5*np.sin(2*np.pi*5.5*t)*np.clip((t-.15)*4,0,1); x=np.zeros(len(t)); b=.35+.65*np.minimum(t/.05,1)*np.exp(-t/1.2)
    for h in range(1,15):
        if f*h>11000: break
        x+=np.sin(h*ph)*np.exp(-(h-1)*(.30/br)/np.maximum(b,.1))*(1. if h%2 else .85)
    return x*a*v
def palheta(f,d,v=1.):
    t=T(d+.07); a=np.minimum(t/.025,1)*np.where(t>d,np.exp(-(t-d)/.025),1); p=2*np.pi*f*t+.02*np.sin(2*np.pi*5*t)*np.clip(t*4,0,1); return (sum(np.sin(h*p)/h**1.3 for h in(1,2,3,4,5,7))+.02*filt(ruido(d+.07,3)[:len(t)],1500))*a*v*.8
def corda(f,d,v=1.,br=.5,s=1):
    n=int(SR*d); N=max(2,int(SR/f)); r=np.random.default_rng(s).uniform(-1,1,N); r=np.convolve(np.r_[r,r],[br,1-br],'same')[:N]; out=np.empty(n); b=r.copy(); i=0
    while i<n: k=min(N,n-i); out[i:i+k]=b[:k]; b=.4985*(b+np.roll(b,1)); i+=N
    return out*v*np.minimum(1,(n-np.arange(n))/(SR*.01))
def guitarra(f,d,v=1.):
    x=corda(f,d,1,.4)+corda(f*1.4983,d,.8,.4,2)+corda(f*2,d,.6,.4,3); return filt(np.tanh(x*7),110,3600)*v*.5
def tuba(f,d,v=1.): t=T(d+.09); a=np.minimum(t/.02,1)*np.exp(-np.minimum(t,d)/.7)*np.exp(-np.maximum(t-d,0)/.02); return (np.sin(2*np.pi*f*t)+.55*np.sin(4*np.pi*f*t)+.28*np.sin(6*np.pi*f*t)+.1*np.sin(8*np.pi*f*t))*a*v
_C={}
def perc(n):
    if n in _C: return _C[n]
    if n=='surdo': t=T(.5); x=np.sin(2*np.pi*(58*t+9*(1-np.exp(-t/.03))*.12))*np.exp(-t/.17)+filt(ruido(.5,20),200,1500)*.15*np.exp(-t/.012)
    elif n=='surdo2': t=T(.3); x=np.sin(2*np.pi*(86*t))*np.exp(-t/.07)
    elif n=='caixa': t=T(.2); x=filt(ruido(.2,21),1300,9000)*np.exp(-t/.05)+.6*np.sin(2*np.pi*190*t)*np.exp(-t/.03)
    elif n=='fantasma': t=T(.09); x=filt(ruido(.09,22),1800,9000)*np.exp(-t/.02)*.5
    elif n=='rufo': t=T(.2); x=filt(ruido(.2,23),1500,9000)*(.6+.4*np.sign(np.sin(2*np.pi*31*t)))*np.minimum(t/.04,1)*np.exp(-t/.12)*.8
    elif n=='prato': t=T(1.1); x=filt(ruido(1.1,24),4500)*np.exp(-t/.3)
    elif n=='pandeiro': t=T(.12); x=filt(ruido(.12,25),5000)*np.exp(-t/.03)*.7+np.sin(2*np.pi*220*t)*np.exp(-t/.02)*.3
    elif n=='ganza': t=T(.08); x=filt(ruido(.08,26),6000)*np.minimum(t/.012,1)*np.exp(-t/.022)
    elif n=='gongue_g': t=T(.4); x=sum(np.sin(2*np.pi*f*t)*a for f,a in((415,1),(640,.6),(1120,.35)))*np.exp(-t/.11)
    elif n=='gongue_a': t=T(.35); x=sum(np.sin(2*np.pi*f*t)*a for f,a in((622,1),(955,.6),(1660,.35)))*np.exp(-t/.09)
    elif n=='alfaia': t=T(.55); x=np.tanh(2*np.sin(2*np.pi*(66*t+.55*(1-np.exp(-t/.025)))))*np.exp(-t/.15)+filt(ruido(.55,27),150,1100)*.35*np.exp(-t/.02)
    elif n=='alfaia2': t=T(.3); x=np.sin(2*np.pi*(92*t+.4*(1-np.exp(-t/.02))))*np.exp(-t/.08)+filt(ruido(.3,28),300,2200)*.5*np.exp(-t/.012)
    elif n=='triang': t=T(.5); x=sum(np.sin(2*np.pi*f*t) for f in(3900,5230,7710))*np.exp(-t/.14)*.4
    elif n=='triang_f': t=T(.06); x=sum(np.sin(2*np.pi*f*t) for f in(3900,5230,7710))*np.exp(-t/.015)*.4
    _C[n]=x; return x
class Faixa:
    def __init__(s,bpm,comp): s.d16=60/bpm/4; s.n=int(comp*16*s.d16*SR); s.x=np.zeros((s.n,2))      # comp compassos 4/4 (16 semicolcheias)
    def poe(s,y,p16,v=1.,pan=0.,hum=0):
        i=int(p16*s.d16*SR)+hum; k=np.arange(i,i+len(y))%s.n; e=math_pan(pan); np.add.at(s.x[:,0],k,y*v*e[0]); np.add.at(s.x[:,1],k,y*v*e[1])      # dobra no laço
    def frase(s,inst,notas,p0,v=1.,pan=0.,oit=0,leg=.86):
        p=p0
        for m,d in notas:
            if m is not None:
                y=inst(mid(m+oit),d*s.d16*leg); s.poe(y,p,v,pan)
            p+=d
        return p
    def bate(s,n,pad,v,pan,comp0,comp1):
        L=len(pad)
        for c in range(comp0,comp1):
            for i in range(16):
                a=pad[(c*16+i)%L]
                if a!='.': s.poe(perc(n),c*16+i,v*(1. if a=='X' else .55),pan,int(np.random.default_rng(c*16+i).integers(0,60)))
    def fim(s,sala=.22):
        x=s.x; r=np.zeros_like(x)
        for dl,g in((.031,.5),(.047,.4),(.071,.33),(.103,.25),(.149,.18),(.211,.12)): r+=np.roll(x[:,::-1],int(dl*SR),0)*g
        x=x+sala*np.stack([filt(r[:,0],250,4200),filt(r[:,1],250,4200)],1); x/=np.percentile(np.abs(x),99.7); return np.tanh(x*.9)
def math_pan(p): a=(p+1)*np.pi/4; return np.cos(a)*1.3,np.sin(a)*1.3
_=None
def frevo(bpm=152):
    """Frevo de rua original, em ré menor: metais em pergunta e palhetas em resposta"""
    F=Faixa(bpm,32); 
    A=[(74,1),(77,1),(81,1),(77,1),(76,2),(74,1),(73,1),(74,2),(69,2),(_,1),(69,1),(70,1),(71,1), (72,1),(75,1),(79,1),(75,1),(74,2),(72,1),(71,1),(72,2),(67,2),(_,1),(67,1),(68,1),(69,1),
       (70,1),(74,1),(79,1),(74,1),(82,2),(81,1),(79,1),(77,2),(76,1),(74,1),(73,1),(74,1),(76,1),(73,1), (74,3),(81,1),(_,2),(81,2),(86,2),(_,2),(74,1),(_,3)]
    A2=A[:-8]+[(74,3),(77,1),(_,2),(76,2),(74,2),(_,6)]
    B=[(81,3),(79,1),(77,2),(76,2),(77,1),(79,1),(81,1),(82,1),(81,2),(77,2), (79,3),(77,1),(76,2),(74,2),(76,1),(77,1),(79,1),(81,1),(79,2),(76,2),
       (77,3),(76,1),(74,2),(72,2),(70,1),(72,1),(74,1),(76,1),(77,2),(74,2), (73,2),(76,2),(79,2),(82,2),(81,1),(80,1),(81,1),(_,1),(81,2),(_,2)]
    resp=[(_,8),(86,1),(84,1),(82,1),(81,1),(79,1),(77,1),(76,1),(74,1)]
    for r,(c0,m,v) in enumerate(((0,A,1),(4,A2,1),(8,B,1),(12,B[:-11]+[(73,2),(74,2),(76,2),(79,2),(74,2),(_,6)],1),(16,A,1),(20,A2,1),(24,B,1),(28,B,1))):
        F.frase(metal,m,c0*16,.55,-.25); F.frase(metal,m,c0*16,.34,.3,-12 if m is not B else -5 if False else -12)
        if c0>=16: F.frase(palheta,m,c0*16,.35,.5,12)
        elif c0<8:
            for q in(1,3): F.frase(palheta,resp,(c0+q)*16,.42,.5,0)
    H={0:(38,45,(62,65,69)),1:(36,43,(60,63,67)),2:(43,38,(62,67,70)),3:(45,38,(61,64,69))}; HB={0:(41,48,(65,69,72)),1:(36,43,(64,67,72)),2:(46,41,(62,65,70)),3:(45,40,(61,64,67))}
    for c in range(32):
        b,q,ac=(HB if (c//8)%2 else H)[c%4]
        if c%8==7: b,q,ac=45,38,(62,65,69)
        for p,n in((0,b),(4,q),(8,b),(12,q)): F.poe(tuba(mid(n),F.d16*2.6),c*16+p,.95,0)
        for p in(2,6,10,14) if c%4!=3 else (2,3,6,10,11,14):
            for n in ac: F.poe(metal(mid(n),F.d16*.8,1,.7),c*16+p,.13,.15)
    F.bate('surdo','....X.......X...',.95,0,0,32); F.bate('surdo2','X.......X.......',.7,0,0,32); F.bate('caixa','X..x..x.X..x.xx.',.42,.1,0,32); F.bate('fantasma','.xx.xx.x.xx.x..x',.5,.1,0,32); F.bate('pandeiro','x.X.x.X.x.X.x.X.',.34,-.5,0,32)
    for c in(0,8,16,24): F.poe(perc('prato'),c*16,.5,.3)
    for c in(7,15,23,31): [F.poe(perc('rufo'),c*16+p,.5,.1) for p in(8,10,12,14)]
    return F.fim()
def mangue(bpm=104):
    """Baque de maracatu com guitarra suja, original, em mi menor"""
    F=Faixa(bpm,24); R=[(40,3),(40,1),(_,2),(43,2),(45,2),(43,1),(40,1),(_,1),(38,1),(40,2)]; R2=[(40,3),(40,1),(_,2),(47,2),(45,2),(46,1),(45,1),(43,1),(40,1),(38,2)]
    M=[(76,3),(74,1),(71,4),(_,2),(69,1),(71,1),(74,2),(71,2), (69,3),(67,1),(64,4),(_,4),(64,1),(67,1),(69,2), (71,3),(74,1),(76,4),(_,2),(79,1),(78,1),(76,2),(74,2), (71,2),(69,2),(67,2),(66,2),(64,6),(_,2)]
    for c in range(24):
        r=R if c%2==0 else R2; 
        if c>=4 or True: F.frase(tuba,r,c*16,1.0,0,-12 if False else 0,.9)
        if 4<=c<12 or c>=16: F.frase(guitarra,r,c*16,.42,-.45,12,.8); F.frase(guitarra,r,c*16,.34,.45,0,.8)
        if 12<=c<16:
            for p in(2,6,7,10,14): [F.poe(corda(mid(n),.22,1,.5,n),c*16+p,.3,.3) for n in((64,67,71) if c%2==0 else (62,66,69))]
    for c0 in(8,16,20): F.frase(metal,M,c0*16,.42,-.1); F.frase(palheta,M,c0*16,.25,.35,-12 if c0==8 else 0)
    F.bate('alfaia','X..X..X...X.X...',1.1,-.15,0,24); F.bate('alfaia2','..x..x.xx..x..xx',.8,.25,0,24); F.bate('gongue_g','X..X....X...X...',.34,.4,0,24); F.bate('gongue_a','.....X.X..X...X.',.3,.4,0,24); F.bate('caixa','x..x..X.x.x.X.x.',.34,.05,4,24); F.bate('fantasma','xxxxxxxxxxxxxxxx',.45,.05,0,24); F.bate('ganza','xxXxxxXxxxXxxxXx',.4,-.5,0,24)
    for c in(4,8,16): F.poe(perc('prato'),c*16,.45,-.3)
    return F.fim()
def ciranda(bpm=112):
    """Ciranda praieira original, em sol maior"""
    F=Faixa(bpm,24); A=[(67,4),(71,2),(74,2),(76,3),(74,1),(71,4), (72,4),(74,2),(72,2),(71,8), (69,4),(71,2),(72,2),(74,3),(72,1),(69,4), (71,2),(69,2),(67,2),(66,2),(67,8)]; B=[(79,4),(78,2),(76,2),(74,4),(71,4),(76,4),(74,2),(72,2),(71,8),(72,3),(74,1),(76,2),(74,2),(72,4),(69,4),(74,3),(72,1),(71,2),(69,2),(67,8)]
    AC=[(43,(59,62,67)),(48,(60,64,67)),(38,(57,60,66)),(43,(59,62,67))]; 
    for i,c0 in enumerate(range(0,24,4)):
        m=A if i in(0,1,3) else B; F.frase(palheta,m,c0*16,.5,-.2); 
        if i>0: F.frase(metal,m,c0*16,.3,.25,-12 if m is B else 0)
        for c in range(4):
            b,ac=AC[c]; b2=AC[c if c!=1 else 0][0]
            for p,n in((0,b),(6,b+7 if b<45 else b-5),(8,b),(14,b2)): F.poe(tuba(mid(n),F.d16*3),(c0+c)*16+p,.8,0)
            for p in(0,3,4,6,8,11,12,14): [F.poe(corda(mid(n+12),.4,1,.5,n+p),(c0+c)*16+p+j*.12,.26,.45 if p%2 else .3) for j,n in enumerate(ac)]
    F.bate('surdo','X.......x.......',1.05,0,0,24); F.bate('surdo2','....x.x.....x.x.',.6,0,0,24); F.bate('caixa','..x...x...x...x.',.2,.1,0,24); F.bate('ganza','XxxxXxxxXxxxXxxx',.45,-.4,0,24); F.bate('triang','....X.......X...',.26,.5,0,24); F.bate('triang_f','x.x...x.x.x...x.',.3,.5,0,24)
    return F.fim(.32)
def menu():
    return frevo(118)
MUS=dict(musica_frevo=frevo,musica_mangue=mangue,musica_ciranda=ciranda,musica_menu=menu)
def faz(n): 
    if n=='fx': return fx()
    if n=='rua': return rua()
    if n=='golpes': return golpes()
    x=MUS[n](); grava(n,x,5,.8); return n+f' {len(x)/SR:.1f}s'
if __name__=='__main__':
    with ProcessPoolExecutor(3) as e: print(*e.map(faz,sys.argv[1:] or ['musica_frevo','musica_mangue','musica_ciranda','musica_menu','fx','rua','golpes']),sep='\n')
