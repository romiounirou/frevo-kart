"""O som de cada lugar na cidade aberta: mar, rio, mangue, passarinho, grilo, avenida, feira e torcida (laços), e sino, navio, avião, metrô e coruja (uma vez só).
Os sons gravados vêm do gerador de efeitos da ElevenLabs, pedidos com o texto de PEDIDOS; os grilos são sintetizados aqui. Uso: 19_ambiente.py pasta [nomes…]
Na pasta ficam os originais, nome_tomada.mp3: o que já está lá não se pede de novo. A chave vem de ELEVENLABS_API_KEY (veja tools/voz.py). Precisa de numpy, soundfile e ffmpeg."""
import os,subprocess,sys
import numpy as np, soundfile as sf
SR=44100; AQUI=os.path.dirname(os.path.abspath(__file__)); SAI=os.path.join(AQUI,'..','sons')
# nome: (tomada escolhida, segundos, laço, influência do texto, pedido)
PEDIDOS={
'mar':(2,20,1,.5,"Ocean waves breaking gently on a sandy beach, continuous surf, stereo field recording"),
'rio':(2,18,1,.5,"Water lapping against a wooden pier on a calm river, gentle, close"),
'mangue':(2,18,1,.5,"Tropical swamp at night, many frogs and insects, water dripping, field recording"),
'aves':(2,20,1,.5,"Tropical birds singing in trees at dawn, lively park, field recording"),
'rua':(2,20,1,.5,"City street ambience in a warm tropical city by day, cars and buses passing at a distance, soft continuous rumble, no sirens, no music, no voices"),
'feira':(1,18,1,.45,"Busy open-air food market in northeastern Brazil, crowd chatter in the distance, unintelligible voices, crates and bags, no music, no clear words"),
'torcida':(2,16,1,.5,"Soccer stadium crowd cheering and singing, continuous roar of thousands of people, distant"),
'sino':(2,8,0,.5,"Church bells ringing from a colonial church tower, slow tolling bell, bronze, outdoor"),
'navio':(1,6,0,.6,"Deep cargo ship horn, one long blast far away across a harbor, natural reverb"),
'aviao':(3,10,0,.4,"Airplane passing over, distant jet engine, fixed-wing aircraft, real recording"),
'trem':(1,8,0,.5,"Electric commuter train passing on an elevated track, short horn, wheels clacking on rails, fading away"),
'coruja':(1,6,0,.5,"Single owl hooting twice at night, soft")}
def pede(arq,d,laco,p,t):
    from elevenlabs.client import ElevenLabs
    open(arq,'wb').write(b''.join(ElevenLabs(api_key=os.environ['ELEVENLABS_API_KEY']).text_to_sound_effects.convert(text=t,duration_seconds=d,loop=bool(laco),prompt_influence=p,output_format='mp3_44100_128',model_id='eleven_text_to_sound_v2')))
def le(a): return np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',a,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,'f4').reshape(-1,2).astype(float)
def passa_alta(x,f):
    X=np.fft.rfft(x,axis=0); F=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*(1/np.sqrt(1+(f/np.maximum(F,1e-3))**6))[:,None],len(x),axis=0)
def volume(x):      # sonoridade integrada, em LUFS, medida pelo ffmpeg
    e=subprocess.run(['ffmpeg','-hide_banner','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-af','ebur128','-f','null','-'],input=x.astype('f4').tobytes(),capture_output=True).stderr.decode(); return float(e.rsplit('I:',1)[1].split()[0])
def macio(x,teto=.9): return np.where(np.abs(x)>.7*teto,np.sign(x)*(.7*teto+.3*teto*np.tanh((np.abs(x)-.7*teto)/(.3*teto))),x)      # segura só o que passaria do teto
def fecha(x,s=.8):      # o fim entra por cima do começo: a emenda some
    n=int(s*SR); w=np.linspace(0,1,n)[:,None]; y=x[:-n].copy(); y[:n]=y[:n]*np.sqrt(w)+x[-n:]*np.sqrt(1-w); return y
def grilos(D=18.0):
    """Noite quente: cada grilo tem nota, ritmo e lugar próprios, e um coro miúdo ao longe. Tudo se repete na duração, então o laço fecha sozinho."""
    N=int(SR*D); t=np.arange(N)/SR; rg=np.random.default_rng(7); E=np.zeros((N,2))
    for f,ritmo,pulsos,taxa,vol,pan,ini in [(4350,.72,4,31,.085,-.7,.1),(4620,.58,3,36,.065,.65,.33),(3980,.95,5,27,.05,.2,.5),(5050,.46,2,42,.035,-.25,.05),(4480,1.3,6,30,.03,.9,.8),(4150,.66,4,33,.022,-.95,.44),(5400,.36,2,48,.016,.45,.2)]:
        n=int(round(D/ritmo)); y=np.zeros(N)
        for i in range(n):
            o=(ini+i*D/n+rg.normal(0,.012))%D; v=vol*rg.uniform(.75,1.0)
            for p in range(pulsos):
                L=int(SR*.62/taxa); k=(int((o+p/taxa)*SR)+np.arange(L))%N; u=np.arange(L)/SR; g=np.sin(np.pi*np.arange(L)/L)**1.5; y[k]+=v*(.7+.3*p/pulsos)*g*(np.sin(2*np.pi*(f+rg.normal(0,6))*u)+.18*np.sin(2*np.pi*2*f*u))
        E+=y[:,None]*np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)])
    def faixa(lo,hi,s):
        X=np.zeros(N//2+1,complex); F=np.fft.rfftfreq(N,1/SR); m=(F>lo)&(F<hi); X[m]=np.exp(2j*np.pi*np.random.default_rng(s).random(m.sum()))*np.exp(-((F[m]-(lo+hi)/2)/((hi-lo)/3.2))**2); y=np.fft.irfft(X,N); return y/np.abs(y).max()
    r=1+.25*np.sin(2*np.pi*t*3/D)+.15*np.sin(2*np.pi*t*7/D+1)
    for c in (0,1): E[:,c]+=faixa(3900,5600,10+c)*.030*r+faixa(90,520,20+c)*.020*(1+.3*np.sin(2*np.pi*t*2/D+c))+faixa(5800,8200,30+c)*.008
    return E
def faz(n,pasta):
    if n=='grilos': x=grilos(); laco=1; alvo=-24.
    else:
        k,d,laco,p,t=PEDIDOS[n]; a=f'{pasta}/{n}_{k}.mp3'
        if not os.path.exists(a): pede(a,d,laco,p,t)
        x=passa_alta(le(a),38); alvo=-18. if laco else -15.
        if laco: x=fecha(x)
        else:
            e=np.abs(x).max(1); i=np.nonzero(e>e.max()*.012)[0]; x=x[max(0,i[0]-400):i[-1]+1]; f=int(.5*SR); x[-f:]*=(np.linspace(1,0,f)**1.5)[:,None]
    for _ in range(2): x=macio(x*10**((alvo-volume(x))/20))
    a=f'{SAI}/{"amb_" if laco else ""}{n}.ogg'; sf.write(a,x,SR,format='OGG',subtype='VORBIS'); print(n.ljust(9),'%.1f s'%(len(x)/SR),'%.1f LUFS'%volume(x),'pico %.2f'%np.abs(x).max(),'emenda %.4f'%(np.abs(x[0]-x[-1]).max() if laco else 0),os.path.getsize(a)//1024,'KB')
if __name__=='__main__':
    for n in sys.argv[2:] or ['grilos',*PEDIDOS]: faz(n,sys.argv[1])
