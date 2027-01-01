"""Voz do narrador na ElevenLabs: procura, cria ou anota uma voz, e fala com ela.
Uso:
  python3 tools/voz.py --saldo                         quantos caracteres ainda há no mês
  python3 tools/voz.py --procura northeast              vozes da biblioteca em português, com o código e o dono de cada uma
  python3 tools/voz.py --desenha pasta [homem|mulher]  três amostras de voz do Recife em pasta/, com o código de cada uma
  python3 tools/voz.py --guarda codigo "Nome"          guarda a amostra escolhida na conta e anota a voz em dados/voz.json
  python3 tools/voz.py --usa codigo "Nome" [dono]      anota uma voz que já existe (com o dono, põe antes a da biblioteca na conta)
  python3 tools/voz.py --sotaque codigo "Nome" [dono]  anota a voz no modo "sotaque": a fala é a do Kokoro com o sotaque do Recife, e a ElevenLabs troca só o timbre
  python3 tools/voz.py --prova saida.mp3               fala a frase de amostra com a voz anotada
Com a voz anotada, 09_narracao.py e 12_abertura.py passam a narrar com ela; sem isso, narram com o Kokoro.
Por que dois modos: a voz direta interpreta melhor, mas as vozes prontas dizem "djia" e fecham o E de Recife; o modo "sotaque" mantém o D seco, o E aberto e o S chiado.
A chave vem de ELEVENLABS_API_KEY ou do arquivo .env da raiz, que nunca entra no repositório nem no jogo: o jogo leva só os sons prontos.
Vozes da biblioteca, vozes criadas e uso comercial pedem plano pago. Precisa de: pip install elevenlabs, e do ffmpeg."""
import base64,hashlib,json,os,subprocess,sys
import numpy as np
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); ANOTA=os.path.join(R,'dados','voz.json')
MODELO='eleven_v4'; DESENHO='eleven_ttv_v4'; TROCA='eleven_voice_changer_v2'
# vozes prontas da ElevenLabs, que todo plano tem, para os personagens da abertura; o "elenco" de dados/voz.json troca as que quiser
ELENCO=dict(menino='FGY2WhTYpPnrIDTdsKH5',passista='cgSgspJ2msm6clMCkdW9',ursa='N2lVS1w4EtoT3dr4eOWO',coro=('pqHfZKP75CvOlQylNhV4','SOYHLrjzK2X1ezoPC6cr','cgSgspJ2msm6clMCkdW9','FGY2WhTYpPnrIDTdsKH5'))
# o que marca a fala do Recife: vogal aberta antes da sílaba forte, S chiado no fim da sílaba, T e D secos antes de I
SOTAQUE=("Native Brazilian Portuguese speaker, born and raised in Recife, Pernambuco, Northeast Brazil, with a strong and unmistakable Recife accent (sotaque pernambucano, recifense): "
 "open vowels before the stressed syllable, S at the end of a syllable pronounced like SH, hard dental T and D before I (never 'tch' or 'dj'), soft breathy R and the sing-song melody of Northeastern speech. Not a São Paulo or Rio accent. ")
QUEM=dict(homem="Man in his forties, warm and slightly raspy voice, street carnival announcer calling a kart race: playful, excited, close to the crowd, fast but with crystal clear diction. Perfect studio recording, no background noise.",
 mulher="Woman in her thirties, warm, bright and slightly husky voice, street carnival announcer calling a kart race: playful, excited, close to the crowd, fast but with crystal clear diction. Perfect studio recording, no background noise.")
AMOSTRA="É hoje, minha gente! Marco Zero, Recife Antigo! Três, dois, um... simbora! Assumiu a ponta! Que briga boa, visse! Eita, afogou o motor! Oxe, de onde veio isso? Venceu! É campeão das ruas do Recife!"
def cliente():
    if not os.environ.get('ELEVENLABS_API_KEY'):      # na máquina de quem mexe no jogo, a chave mora no .env da raiz
        arq=os.path.join(R,'.env')
        if os.path.exists(arq):
            for l in open(arq,encoding='utf-8'):
                k,_,v=l.strip().partition('=')
                if k=='ELEVENLABS_API_KEY' and v.strip(): os.environ[k]=v.strip().strip('"\'')
    if not os.environ.get('ELEVENLABS_API_KEY'): sys.exit('Falta a chave: ponha ELEVENLABS_API_KEY no arquivo .env da raiz do projeto.')
    from elevenlabs import ElevenLabs
    return ElevenLabs()
def anotada(): return json.load(open(ANOTA,encoding='utf-8')) if os.path.exists(ANOTA) else None
def elenco(): return {**ELENCO,**((anotada() or {}).get('elenco') or {})}
def anota(voz,nome,modo='direto'): json.dump({**(anotada() or {}),**dict(voz=voz,nome=nome,modelo=MODELO,modo=modo)},open(ANOTA,'w',encoding='utf-8'),ensure_ascii=False,indent=1); print('voz anotada:',nome,'(modo %s)'%modo)
REC='[strong Recife accent, Northeastern Brazil] '; TOM='[excited carnival announcer] '      # o sotaque vai em todo pedido; o jeito muda com a fala
_C=None
def _guarda(*k):
    """o som bruto fica guardado fora do projeto: gerar de novo a mesma fala não gasta a cota"""
    p=os.environ.get('VOZ_GUARDA') or os.path.expanduser('~/.cache/frevo-kart/voz'); os.makedirs(p,exist_ok=True); return os.path.join(p,hashlib.sha256(json.dumps(k).encode()).hexdigest()[:20])
def _c():
    global _C; _C=_C or cliente(); return _C
def _le(a): return np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',a,'-ac','1','-ar','44100','-f','f32le','-'],capture_output=True,check=True).stdout,'f4').astype(float)
def diz(voz,txt,modelo=MODELO,tomada=0):
    """a ElevenLabs fala o texto: (som a 44100, letras, começo e fim de cada letra)"""
    a=_guarda(voz,modelo,txt,*([tomada] if tomada else []))
    if not os.path.exists(a+'.json'):
        from elevenlabs import VoiceSettings
        r=_c().text_to_speech.convert_with_timestamps(voice_id=voz,text=txt,model_id=modelo,language_code='pt',output_format='mp3_44100_128',voice_settings=VoiceSettings(stability=.4,similarity_boost=.75),**(dict(seed=tomada) if tomada else {}))
        with open(a+'.mp3','wb') as f: f.write(base64.b64decode(r.audio_base_64))
        q=r.alignment; json.dump([q.characters,q.character_start_times_seconds,q.character_end_times_seconds],open(a+'.json','w'))
    return _le(a+'.mp3'),*json.load(open(a+'.json'))
def melodia(x,sr,abre=1.3,sobe=1.2):
    """abre a melodia da fala (afasta cada nota da média) e sobe ou desce o tom, em semitons; sem o pacote praat-parselmouth, devolve como veio"""
    try: import parselmouth
    except ImportError: return x,sr
    from parselmouth.praat import call
    s=parselmouth.Sound(np.asarray(x,float),sr); m=call(s,'To Manipulation',.01,60,400); p=call(m,'Extract pitch tier'); n=call(p,'Get number of points')
    if n<3: return x,sr
    T=[call(p,'Get time from index',i+1) for i in range(n)]; F=np.array([call(p,'Get value at index',i+1) for i in range(n)]); md=np.median(F); q=call('Create PitchTier','n',0,s.duration)
    for t,v in zip(T,np.clip(12*np.log2(F/md),-9,9)*abre+sobe): call(q,'Add point',t,float(md*2**(v/12)))
    call([m,q],'Replace pitch tier'); return call(m,'Get resynthesis (overlap-add)').values[0],sr
def troca(voz,L,pausa=.7,ate=55.):
    """troca só o timbre: L = [(som, taxa)], tudo na mesma taxa; devolve [(som, 44100)] com a mesma fala, o mesmo tempo e o mesmo sotaque"""
    import io,soundfile as sf
    G=[[]]; R=[]
    for x,sr in L:
        if G[-1] and sum(len(q)/sr+pausa for q in G[-1])+len(x)/sr>ate: G.append([])
        G[-1].append(np.asarray(x,float))
    for g in G:
        P=[]; X=[np.zeros(int(.3*sr))]; t=len(X[0])
        for x in g: P.append((t/sr,(t+len(x))/sr)); X+=[x,np.zeros(int(pausa*sr))]; t+=len(x)+int(pausa*sr)
        y=np.concatenate(X); y/=np.abs(y).max()/.8; f=io.BytesIO(); sf.write(f,y,sr,format='WAV',subtype='PCM_16'); a=_guarda(voz,TROCA,hashlib.sha256(f.getvalue()).hexdigest())
        if not os.path.exists(a+'.mp3'):
            f.seek(0); f.name='fala.wav'; b=b''.join(_c().speech_to_speech.convert(voice_id=voz,audio=f,model_id=TROCA,output_format='mp3_44100_128'))
            with open(a+'.mp3','wb') as h: h.write(b)
        z=_le(a+'.mp3'); R+=[(z[max(0,int((u-.12)*44100)):int((v+.3)*44100)],44100) for u,v in P]
    return R
def pausas(x,curta=.06,sr=44100):
    """os silêncios de dentro de uma fala, [(começo, fim)] em segundos, e a força do som a cada 10 ms"""
    q=sr//100; e=np.sqrt(np.maximum(np.convolve(x**2,np.ones(q)/q,'same'),0))[::q]; c=np.r_[0,(e<np.sort(e)[int(len(e)*.95)]*.026).astype(int),0]; d=np.diff(c); P=[[-.3,.02]]
    for a,b in zip(np.flatnonzero(d==1)*.01,np.flatnonzero(d==-1)*.01):
        if a-P[-1][1]<.10: P[-1][1]=max(P[-1][1],b)      # um estalo no meio do silêncio não o divide
        else: P.append([a,b])
    return [q for q in P if q[1]-q[0]>=curta],e
def cortes(P,e,U):
    """onde cada frase começa: uma pausa para cada começo marcado em U, na ordem, preferindo as longas e próximas; se não houver pausa por perto, o ponto mais quieto.
    As marcas de tempo das letras chegam atrasadas, todas quase pelo mesmo tanto: por isso testa o atraso do pedido inteiro e fica com o que encaixa melhor."""
    m=None
    for lag in np.arange(-.1,.501,.05):
        B=[]
        for u in U:
            v=u-lag; k=int(max(0,v-.12)*100); w=e[k:int((v+.12)*100)+1]; livre=(k+int(np.argmin(w)))*.01 if len(w) else max(0,v)
            B.append([(min(z-y,.6)-1.2*abs(z-v),(y+z)/2) for y,z in P if abs(z-v)<.6]+[(-.35,livre)])
        M=[[(q,t,None) for q,t in B[0]]]
        for L in B[1:]: M.append([max(((a[0]+q,t,k) for k,a in enumerate(M[-1]) if t-a[1]>.3),default=(-1e9,t,0)) for q,t in L])
        k=max(range(len(M[-1])),key=lambda k:M[-1][k][0]); t=M[-1][k][0]-.15*abs(lag)
        if m is None or t>m[0]:
            C=[]
            for L in M[::-1]: C.append(L[k][1]); k=L[k][2]
            m=(t,C[::-1])
    return m[1]
class Narrador:
    """Fala com a voz anotada em dados/voz.json, no modo direto. As frases do mesmo jeito vão juntas no mesmo pedido, porque sozinhas saem com menos embalo, e são
    separadas pelo tempo de cada letra, que a ElevenLabs devolve."""
    def __init__(s,voz=None,modelo=None): v=anotada() or {}; s.voz=voz or v.get('voz'); s.modelo=modelo or v.get('modelo',MODELO)
    def falas(s,L,jeitos=None,junto=420,sotaque=REC,tomadas=None):
        """L = frases, na ordem; jeitos = a marca de cada uma ("[whispering] "), ou nada; tomadas = o número da tomada escolhida para as que vão sozinhas, ou 0; devolve [(som, taxa)] na mesma ordem"""
        G=[]; aberto={}; R=[None]*len(L)
        for i,f in enumerate(L):
            j=jeitos[i] if jeitos else TOM; n=tomadas[i] if tomadas else 0; g=aberto.get(j)
            if n: G.append((j,[i],n)); continue
            if g is None or sum(len(L[k])+2 for k in g[1])+len(f)>junto: g=aberto[j]=(j,[],0); G.append(g)
            g[1].append(i)
        for j,g,n in G:
            tom=sotaque+j; x,c,a,b=diz(s.voz,tom+'\n\n'.join(L[k] for k in g),s.modelo,n); tudo=''.join(c); i=np.cumsum([0]+[len(q) for q in c]); p=len(tom); T=[]
            for k in g:
                f=L[k]; p=tudo.index(f,p); u=int(np.searchsorted(i,p,'right'))-1; w=int(np.searchsorted(i,p+len(f)-1,'right'))-1; T.append((a[u],b[w])); p+=len(f)
            C=[max(0,int(q*44100)) for q in cortes(*pausas(x),[u for u,_ in T])]+[len(x)]      # a primeira também: em texto curto o modelo às vezes lê a marca em voz alta
            for k,i0,i1 in zip(g,C[:-1],C[1:]): R[k]=(x[i0:i1],44100)
        return R
def procura(c,termo):
    r=c.voices.get_shared(search=termo,language='pt',page_size=40)
    for v in r.voices: print(v.voice_id,v.public_owner_id,'|',v.name,'|',v.gender,v.accent or '','|',(v.description or '').replace('\n',' ')[:110])
def saldo(c): s=c.user.subscription.get(); return s.tier,s.character_count,s.character_limit
def desenha(c,pasta,quem='homem',texto=AMOSTRA,semente=None):
    os.makedirs(pasta,exist_ok=True); r=c.text_to_voice.design(model_id=DESENHO,voice_description=SOTAQUE+QUEM[quem],text=texto,**({} if semente is None else {'seed':semente})); l=[]
    for i,p in enumerate(r.previews):
        arq=f'{pasta}/{quem}_{i+1}.mp3'; open(arq,'wb').write(base64.b64decode(p.audio_base_64)); l.append(dict(arquivo=os.path.basename(arq),codigo=p.generated_voice_id,segundos=round(p.duration_secs,2),quem=quem))
    return l
if __name__=='__main__':
    a=sys.argv[1:]; c=cliente()
    if a[:1]==['--desenha']:
        antes=saldo(c)[1]; l=desenha(c,a[1],a[2] if len(a)>2 else 'homem'); arq=f'{a[1]}/amostras.json'; tudo=json.load(open(arq)) if os.path.exists(arq) else []; json.dump(tudo+l,open(arq,'w'),indent=1)
        for x in l: print(x['arquivo'],x['segundos'],'s',x['codigo'])
        t=saldo(c); print('gastou',t[1]-antes,'caracteres; usados',t[1],'de',t[2])
    elif a[:1]==['--guarda']:
        v=c.text_to_voice.create(voice_name=a[2],voice_description=(SOTAQUE+QUEM['homem'])[:1000],generated_voice_id=a[1]); anota(v.voice_id,a[2])
    elif a[:1]==['--procura']: procura(c,a[1])
    elif a[:1] in(['--usa'],['--sotaque']): anota(c.voices.share(a[3],a[1],new_name=a[2]).voice_id if len(a)>3 else a[1],a[2],'sotaque' if a[0]=='--sotaque' else 'direto')
    elif a[:1]==['--prova']:
        n=Narrador(); x,*_=diz(n.voz,REC+TOM+AMOSTRA,n.modelo); subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar','44100','-ac','1','-i','-','-b:a','128k',a[1]],input=x.astype('f4').tobytes(),check=True); print('amostra em',a[1])
    else: print('plano %s: %d de %d caracteres usados no mês'%saldo(c))
