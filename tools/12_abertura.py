"""Som da abertura "A rua é da gente": música que ganha um instrumento por personagem, falas e ruídos, tudo numa faixa só, para nada sair do tempo.
Uso: python3 tools/12_abertura.py /pasta/do/kokoro      grava sons/abertura.ogg e dados/abertura.json (planos e legendas, que o jogo lê).
Precisa do mesmo que 05_sons.py e 09_narracao.py. Com uma voz anotada em dados/voz.json (tools/voz.py), a cena inteira fala com a ElevenLabs:
o narrador e a La Ursa com a fala do Kokoro no timbre dela, que é como o sotaque do Recife se mantém, e os outros direto nas vozes prontas."""
import importlib.util,json,os,subprocess,sys,numpy as np
A=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(A)
def mod(n): s=importlib.util.spec_from_file_location('m_'+n[:2],f'{A}/{n}.py'); m=importlib.util.module_from_spec(s); s.loader.exec_module(m); return m
S5=mod('05_sons'); N=mod('09_narracao'); SR=S5.SR; mid=S5.mid; _=None
BPM=152; C=60/BPM*4; M0=15.0; comp=lambda c:M0+c*C        # compasso de 4 tempos; a música nasce em M0, com o ronco
PLANOS=dict(calor=0,chave=8.0,ronco=14.2,boa_vista=comp(4),jaqueira=comp(8),olinda=comp(11),pontes=comp(17),pedagio=comp(23),taco=comp(29),largada=comp(34),titulo=comp(39),fim=comp(39)+6.6); FIM=PLANOS['fim']; n=int((FIM+1.0)*SR); X=np.zeros((n,2))
def poe(y,t,v=1.,pan=0.):
    i=int(t*SR); y=np.asarray(y,float); y=y[:max(0,n-i)]
    if y.ndim==1: e=S5.math_pan(pan); X[i:i+len(y),0]+=y*v*e[0]*.75; X[i:i+len(y),1]+=y*v*e[1]*.75
    else: X[i:i+len(y)]+=y*v
def le(arq):
    b=subprocess.run(['ffmpeg','-loglevel','error','-i',arq,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout; return np.frombuffer(b,'f4').astype(float)
som=lambda k:le(f'{R}/sons/{k}.ogg')
def tom(y,k): return np.interp(np.arange(0,len(y)-1,k),np.arange(len(y)),y)
# ------------------------------------------------ música
class F(S5.Faixa):
    def __init__(s): super().__init__(BPM,44); s.g=1.
f=F(); c16=lambda c,p=0:c*16+p
A_=[(74,1),(77,1),(81,1),(77,1),(76,2),(74,1),(73,1),(74,2),(69,2),(_,1),(69,1),(70,1),(71,1), (72,1),(75,1),(79,1),(75,1),(74,2),(72,1),(71,1),(72,2),(67,2),(_,1),(67,1),(68,1),(69,1),
    (70,1),(74,1),(79,1),(74,1),(82,2),(81,1),(79,1),(77,2),(76,1),(74,1),(73,1),(74,1),(76,1),(73,1), (74,3),(81,1),(_,2),(81,2),(86,2),(_,2),(74,1),(_,3)]
B_=[(81,3),(79,1),(77,2),(76,2),(77,1),(79,1),(81,1),(82,1),(81,2),(77,2), (79,3),(77,1),(76,2),(74,2),(76,1),(77,1),(79,1),(81,1),(79,2),(76,2),
    (77,3),(76,1),(74,2),(72,2),(70,1),(72,1),(74,1),(76,1),(77,2),(74,2), (73,2),(76,2),(79,2),(82,2),(81,1),(80,1),(81,1),(_,1),(81,2),(_,2)]
AC={0:(38,45,(62,65,69)),1:(36,43,(60,63,67)),2:(43,38,(62,67,70)),3:(45,38,(61,64,69))}; BC={0:(41,48,(65,69,72)),1:(36,43,(64,67,72)),2:(46,41,(62,65,70)),3:(45,40,(61,64,67))}
def baixo(c,H,q,v=.95):
    b,k,_a=H[q]
    for p,m in((0,b),(4,k),(8,b),(12,k)): f.poe(S5.tuba(mid(m),f.d16*2.6),c16(c,p),v,0)
def base(c,H,q,v=.13):
    for p in(2,6,10,14): [f.poe(S5.metal(mid(m),f.d16*.8,1,.7),c16(c,p),v,.15) for m in H[q][2]]
# o ronco vira batida: só a caixa
f.bate('caixa','X..x..x.X..x.xx.',.42,.1,0,23); f.bate('fantasma','.xx.xx.x.xx.x..x',.45,.1,1,23)
# Amandinha: sineta e palhetas de caixinha de música; MC Passinho: o grave
sino=som('sineta'); f.bate('triang_f','X.x.x.x.X.x.x.x.',.30,.5,4,23)
for p,m in enumerate((86,_,89,_,93,_,89,_,88,_,86,_,85,_,86,_)):
    if m: f.poe(S5.corda(mid(m),.5,1,.5,m),c16(4,p),.34,-.3); f.poe(S5.corda(mid(m),.5,1,.5,m),c16(5,p),.34,.3)
f.bate('surdo','X..X..X.X..X..X.',.95,0,6,8); f.bate('surdo','....X.......X...',.95,0,8,23); f.bate('surdo2','X.......X.......',.7,0,8,23)
for c in(6,7): baixo(c,AC,0,.8)
# Jaqueira: pandeiro e palheta, passo leve
f.bate('pandeiro','x.X.x.X.x.X.x.X.',.34,-.5,8,23); f.frase(S5.palheta,A_[:26],c16(8),.45,.2)
for c in(8,9,10): baixo(c,AC,(c-8)%4,.75)
# Olinda: um metal por porta
f.frase(S5.metal,A_,c16(11),.30,-.45,-12)
for c in range(11,17): baixo(c,AC,(c-11)%4)
f.frase(S5.metal,A_[13:26],c16(12),.40,.4); f.frase(S5.metal,A_[26:],c16(13),.42,-.2); f.frase(S5.palheta,A_[26:],c16(13),.30,.5,12); f.frase(S5.metal,A_[:26],c16(15),.50,-.2); f.frase(S5.metal,A_[:26],c16(15),.30,.3,-12)
for c in(13,14,15,16): base(c,AC,(c-11)%4)
# pontes e mangue: o ritmo dobra
f.frase(S5.metal,B_,c16(17),.55,-.25); f.frase(S5.metal,B_,c16(17),.34,.3,-12); f.frase(S5.palheta,B_,c16(17),.35,.5,12); f.frase(S5.metal,A_[:26],c16(21),.55,-.25); f.frase(S5.metal,A_[:26],c16(21),.34,.3,-12)
for c in range(17,23): H=BC if c<21 else AC; baixo(c,H,(c-17)%4); base(c,H,(c-17)%4)
f.bate('ganza','xxXxxxXxxxXxxxXx',.40,-.5,17,23); f.bate('alfaia','X..X..X...X.X...',.7,-.15,17,23)
for c in(11,17,21): f.poe(S5.perc('prato'),c16(c),.5,.3)
for p in(8,9,10,11,12,13,14,15): f.poe(S5.perc('rufo'),c16(10,p),.22+.03*(p-8),.1); f.poe(S5.perc('rufo'),c16(16,p),.25+.04*(p-8),.1)
# pedágio: só o triângulo
f.bate('triang','X.......X.......',.30,.4,23,29); f.bate('triang_f','..x.x.x...x.x.x.',.26,.4,23,28)
# largada: o frevo inteiro, com todo mundo que chegou
f.frase(S5.metal,A_,c16(34),.60,-.25); f.frase(S5.metal,A_,c16(34),.38,.3,-12); f.frase(S5.palheta,A_,c16(34),.38,.5,12); f.frase(S5.metal,[(81,1),(83,1),(85,1),(86,1)]*4,c16(38),.42,-.1)
for c in range(34,39): baixo(c,AC,(c-34)%4,1.05); base(c,AC,(c-34)%4,.16)
for k,p,v,a in(('surdo','....X.......X...',1.0,0),('surdo2','X.......X.......',.75,0),('caixa','X..x..x.X..x.xx.',.46,.1),('fantasma','.xx.xx.x.xx.x..x',.5,.1),('pandeiro','x.X.x.X.x.X.x.X.',.36,-.5),('triang_f','X.x.x.x.X.x.x.x.',.26,.5),('alfaia','X..X..X...X.X...',.8,-.15),('ganza','xxXxxxXxxxXxxxXx',.40,-.5)): f.bate(k,p,v,a,34,39)
for c in(34,36,38,39): f.poe(S5.perc('prato'),c16(c),.55,.3)
for p in range(16): f.poe(S5.perc('rufo'),c16(38,p),.2+.03*p,.1)
# acorde final, em ré maior: a rua abre
for m,v in((38,1.),(50,.5),(62,.42),(66,.40),(69,.40),(74,.46),(78,.36),(81,.36),(86,.34)): f.poe((S5.tuba if m<50 else S5.metal)(mid(m),2.7),c16(39),v,(m%5-2)*.2)
f.poe(S5.perc('surdo'),c16(39),1.3); f.poe(S5.perc('alfaia'),c16(39),1.1)
y=f.fim(.30); i0=int(M0*SR); k=min(len(y),n-i0); X[i0:i0+k]+=y[:k]*.42
# silêncio de verdade depois do sino
# ------------------------------------------------ ruídos
rg=np.random.default_rng(5); t=np.arange(int(16.5*SR))/SR; vento=S5.filt(rg.normal(size=len(t)),120,620)*(.55+.45*np.sin(t*.55+1)**2); vento/=np.abs(vento).max(); agua=S5.filt(rg.normal(size=len(t)),500,2600)*np.clip(np.sin(t*1.15),0,1)**3; agua/=np.abs(agua).max(); q=np.clip((15.6-t)/1.6,0,1)*np.minimum(t/.8,1); poe(vento*q,0,.20,-.2); poe(agua*q,0,.10,.4)
def gaivota(d=.42):
    t=np.arange(int(d*SR))/SR; f0=1900-900*t/d+260*np.sin(t*38); p=2*np.pi*np.cumsum(f0)/SR; return (np.sin(p)+.5*np.sin(2*p)+.25*np.sin(3*p))*np.sin(np.pi*t/d)**.7
for a,v,p in((3.9,.05,.7),(4.45,.045,.6),(5.0,.035,.5),(10.9,.03,-.7)): poe(S5.filt(gaivota(),900,6000),a,v,p)
P=PLANOS; lata=som('tomba_plastico'); mad=som('tomba_madeira')
for a,v in((8.35,.35),(9.05,.42),(9.75,.55)): poe(tom(lata,1.9),a,v,-.2)
poe(tom(som('choque'),2.0),9.8,.20,.1); pano=S5.filt(rg.normal(size=int(.9*SR)),300,5200)*np.sin(np.linspace(0,np.pi,int(.9*SR)))**2*(1+.8*np.sin(np.arange(int(.9*SR))/SR*70)); poe(pano/np.abs(pano).max(),10.75,.34,.1)
for a,v in((12.55,.30),(12.68,.22),(14.32,.5)): poe(tom(som('moeda'),1.7)[:int(.18*SR)],a,v,.1)          # o metal da chave
mo=som('motor'); mo=np.tile(mo,4); d=int(3.4*SR); r=np.interp(np.arange(d)/SR,[0,.18,.5,1.1,2.0,3.4],[.5,.7,1.9,1.3,1.6,1.1]); ro=np.interp(np.cumsum(r)%(len(mo)-2),np.arange(len(mo)),mo); e=np.interp(np.arange(d)/SR,[0,.05,.25,.6,2.2,3.4],[0,.5,1,.75,.45,0]); poe(ro*e,14.45,.9); poe(som('rojao'),14.66,.55); poe(som('revoada'),14.95,.8,.2)
poe(tom(som('manobra'),1.0),P['boa_vista']+3.1*.8,.35); poe(sino,P['boa_vista']+.02,.5,-.3); poe(som('passinho'),comp(6),.45,.1)
lat=som('latido'); poe(lat,comp(9),.85,-.2); poe(som('agua'),comp(8)+.55,.5,.4)
for a,v in((0,.7),(.8,.5)): poe(tom(som('solta'),1.0),comp(12)+a,v*.6,.2)
bz=som('buzina'); poe(bz,comp(17)+.1,.45,-.3); poe(som('agua'),comp(18)+.45,.75,.2); poe(som('lanca'),comp(19)+.8,.5); poe(som('pneu')[:int(1.0*SR)],comp(22)+.2,.4)
# pedágio
pn=som('pneu'); [poe(pn[:int(.8*SR)]*np.linspace(1,0,int(.8*SR)),P['pedagio']+a,.30,p) for a,p in((.0,-.5),(.12,.4),(.25,.0))]
for a in(3.0,3.4,3.75,4.05,4.3,4.5): poe(som('moeda'),P['pedagio']+a,.42,rg.uniform(-.5,.5))
def quack():
    d=.34; t=np.arange(int(d*SR))/SR; f0=205-70*t/d; s=np.sign(np.sin(2*np.pi*np.cumsum(f0)/SR))*.6+S5.filt(rg.normal(size=len(t)),500,3000)*.15; o=sum(S5.filt(s,c*.82,c*1.18,3)*g for c,g in((1150,1.),(1750,.8),(2900,.35))); return o/np.abs(o).max()*np.minimum(t/.012,1)*np.clip((d-t)/.09,0,1)
Q=P['pedagio']+6.55; poe(quack(),Q,.80)
# o taco
for i in range(3): poe(mad,P['taco']+.7+i*1.15,1.0); poe(S5.perc('alfaia'),P['taco']+.7+i*1.15,.9); poe(som('moeda')[:int(.3*SR)],P['taco']+.86+i*1.15,.22,.4)
SN=P['taco']+4.75; tn=np.arange(int(3*SR))/SR; poe(sum(np.sin(2*np.pi*fr*tn)*a*np.exp(-tn/dc) for fr,a,dc in((523,1,1.1),(1046,.6,.8),(1318,.45,.6),(1571,.4,.5),(2093,.3,.35)))*.5,SN,.55); GL=P['taco']+5.85; poe(som('galo'),GL,.95)
# largada
for a,p in((0,-.4),(.1,.3),(.22,0)): L=int(5.5*SR); y=np.interp(np.cumsum(np.interp(np.arange(L)/SR,[0,.4,2.2,5.5],[.8+a,1.5,2.2,1.6])*(1+a*.3))%(len(mo)-2),np.arange(len(mo)),mo); poe(y*np.interp(np.arange(L)/SR,[0,.1,2.4,5.5],[0,1,.8,0]),P['largada']+a*.6,.34,p)
poe(som('largou'),P['largada'],.4); poe(som('turbo'),P['largada']+.15,.5); poe(som('rojao'),P['largada']+2.6,.35,-.4); poe(som('rojao'),P['largada']+3.7,.35,.4); poe(som('rojao'),P['titulo']+.1,.45); LT=P['titulo']+4.6; poe(lat[:int(.45*SR)] if len(lat)>SR*.45 else lat,LT,.9)
# ------------------------------------------------ falas
K=N.kokoro(sys.argv[1]); LEG=[]; EL={}
if os.path.exists(f'{R}/dados/voz.json'):
    sys.path.insert(0,A); import voz as V; E=V.elenco(); nota=V.anotada(); so=nota.get('modo')=='sotaque'; diz=lambda v,t:(V.diz(v,V.REC+t)[0],44100)
    T=[('Tem dia que o Recife para.',.90,1.15,-.5),('Quarenta graus. Nem o vento quer trabalhar.',.93,1.2,-.3),('Só que no Recife, ninguém fica parado por muito tempo.',1.0,1.3,1.2)]
    EL=dict(zip([t[0] for t in T],V.troca(nota['voz'],[V.melodia(*K(t,'pm_alex',v),ab,sb) for t,v,ab,sb in T]) if so else V.Narrador().falas([t[0] for t in T],['[warm storyteller, slow, amused] ']*2+['[smiling, building up to the race] '])))
    EL['A La Ursa quer dinheiro.']=V.troca(E['ursa'],[K('A La Ursa quer dinheiro.','pm_santa',.95/.90)])[0] if so else diz(E['ursa'],'[growling, slow, theatrical] A La Ursa quer dinheiro.')
    EL['Só um pouquinho...']=(V.diz(E['menino'],'[little boy, soft voice, hopeful, clear diction] Só um pouquinho...')[0],44100); EL['Frevo Kart!']=diz(nota['voz'],'[shouting, excited carnival announcer] Frevo Kárti!'); EL['Simbora, que hoje a ladeira é nossa!']=diz(E['passista'],'[joyful, calling the crowd to dance] Simbora, que hoje a ladeira é nossa!')
def fala(quem,txt,t,voz='pm_alex',vel=1.0,k=1.0,v=.85,eco=.10,pan=0.,leg=None):
    if txt in EL: k={'Menino':1.18,'La Ursa':.90 if so else 1.0}.get(quem,1.0)      # estas vozes já nascem na altura de cada um
    x,sr=EL[txt] if txt in EL else K(txt,voz,vel/k); y=N.trata(x,sr,eco); y=np.interp(np.arange(0,len(y)-1,k*sr/SR),np.arange(len(y)),y); a,b=int(t*SR),min(n,int(t*SR)+len(y))
    X[a:b]*=(1-.45*np.minimum(1,np.minimum(np.arange(b-a),np.arange(b-a)[::-1])/(.12*SR)))[:,None]; poe(y,t,v,pan); LEG.append([round(t,2),round(t+max(1.5,len(y)/SR-.35),2),quem,leg or txt]); return len(y)/SR
fala('','Tem dia que o Recife para.',1.3,vel=.92,leg='Tem dia que o Recife para.'); fala('','Quarenta graus. Nem o vento quer trabalhar.',3.7,vel=.95)
fala('Menino','Só um pouquinho...',12.95,'pf_dora',.92,1.30,.62,.05)
fala('Passista','Simbora, que hoje a ladeira é nossa!',comp(13)+.55,'pf_dora',1.12,1.05,1.0)
fala('La Ursa','A La Ursa quer dinheiro.',P['pedagio']+1.0,'pm_santa',.95,.80,1.0,.16)
LEG.append([round(Q,2),round(Q+.9,2),'Quackbo','Quack.'])
PR=P['pedagio']+7.75
if EL:      # a rua inteira no mesmo compasso: a primeira voz puxa, e cada uma das outras entra no instante em que as sílabas dela mais coincidem com as da primeira
    Y=[N.trata(diz(v,'[shouting, mocking someone in the street] Pirangueiro!')[0],44100,.10) for v in E['coro']]; Y=[y[:int(np.flatnonzero(np.abs(y)>.05)[-1])] for y in Y]
    def compasso(y): q=np.interp(np.arange(0,len(y)-1,441),np.arange(len(y)),np.sqrt(np.convolve(y**2,np.ones(1323)/1323,'same'))); return np.maximum(np.diff(q,prepend=0),0)      # onde cada sílaba começa, a cada 10 ms
    L=compasso(Y[0]); M=int(.05*SR); U=[]
    for y in Y:
        b=None
        for k in np.arange(.84,1.181,.02):
            z=np.interp(np.arange(0,len(y)-1,k*44100/SR),np.arange(len(y)),y); c=compasso(np.interp(np.arange(0,len(z)-1,SR/44100),np.arange(len(z)),z)); r=np.correlate(np.r_[np.zeros(12),L,np.zeros(len(c))],c,'valid')[:25]/np.sqrt((c**2).sum()*(L**2).sum()); d=int(r.argmax())
            if b is None or r[d]>b[0]: b=(r[d],z,(d-12)*.01,k)
        U.append(b)
    for (r,z,dt,k),(pn_,v) in zip(U,((0,.66),(-.45,.36),(.5,.34),(.2,.30),(-.75,.26),(.75,.26),(-.25,.24),(.35,.24))): print('coro: encaixe %.2f, entra %+.2f s, altura %.2f'%(r,dt,k)); poe(z,PR+dt,v,pn_)
else:
    for i,(voz,k,dt,pn_) in enumerate((('pm_alex',1.0,0,-.3),('pf_dora',1.0,.02,.4),('pm_santa',.86,.035,-.6),('pf_dora',1.22,.01,.6),('pm_alex',.9,.05,.2),('pf_dora',1.1,.045,-.5),('pm_alex',1.12,.03,.7),('pm_santa',1.05,.06,0))):
        x,sr=K('Pirangueiro!',voz,1.05/k); y=N.trata(x,sr,.3); poe(np.interp(np.arange(0,len(y)-1,k*sr/SR),np.arange(len(y)),y),PR+dt,.36,pn_)
LEG.append([round(PR,2),round(PR+1.5,2),'Todo mundo','PIRANGUEIRO!'])
fala('','Só que no Recife, ninguém fica parado por muito tempo.',P['largada']+2.2,vel=1.0,v=1.05,leg='Só que no Recife ninguém fica parado por muito tempo.')
fala('','Frevo Kart!',P['titulo']+1.6,vel=1.0,v=1.0)
LEG=[l for l in LEG if l[3]!='Frevo Kart!']
X=np.tanh(X*1.05); pico=np.abs(X).max(); S5.grava('abertura',X[:int((FIM+.9)*SR)],3,.90)
LEG.sort(key=lambda l:l[0])
for l,q in zip(LEG,LEG[1:]): l[1]=round(min(l[1],q[0]-.25),2)      # uma legenda some antes de a outra aparecer
json.dump(dict(compasso=round(C,5),inicio=M0,planos={k:round(v,3) for k,v in P.items()},falas=LEG,batidas=[round(P['taco']+.7+i*1.15,3) for i in range(3)],sino=round(SN,3),galo=round(GL,3),quack=round(Q,3),coro=round(PR,3),latido=round(LT,3),moedas=[round(P['pedagio']+a,2) for a in(3.0,3.4,3.75,4.05,4.3,4.5)]),open(f'{R}/dados/abertura.json','w'),ensure_ascii=False,indent=1)
print('abertura.ogg',round(FIM,1),'s',round(os.path.getsize(f'{R}/sons/abertura.ogg')/1e6,2),'MB','pico',round(pico,2)); print(P); print(*LEG,sep='\n')
