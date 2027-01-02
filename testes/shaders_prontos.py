"""Shaders prontos: abre o jogo empacotado com a pasta de dados vazia, como na primeira vez num aparelho, e diz quais shaders ainda foram montados na hora.
Uso: python3 testes/shaders_prontos.py /pasta/do/pacote [caso…]      (a pasta tem FrevoKart.x86_64 e FrevoKart.pck; para imitar o celular: tools/simula_celular.sh)
Cada um que falta para a tela na primeira corrida, e montar um deles com o motor ocupado pode travar o jogo para sempre. Faltou algum? Rode testes/materiais.tscn e exporte de novo."""
import collections,json,os,re,shutil,signal,subprocess,sys,tempfile,time
from concurrent.futures import ThreadPoolExecutor
CASOS={
'olinda':'--pista=olinda --auto --q=0 --foto=25','via_mangue':'--pista=via_mangue --auto --q=1 --hora=noite --foto=25','santo_amaro':'--pista=santo_amaro --auto --q=0 --hora=noite --foto=20',
'novo_cais':'--pista=novo_cais --auto --q=3 --hora=noite --foto=15','boa_viagem':'--pista=boa_viagem --auto --q=2 --foto=15','ilha':'--pista=ilha --auto --q=0 --foto=20','batalha':'--pista=recife_antigo --auto --modo=batalha --q=0 --foto=30',
'livre':'--pista=recife_antigo --auto --modo=livre --q=0 --foto=15','livre_parque':'--pista=treze_maio --auto --modo=livre --q=1 --foto=15','dupla':'--pista=olinda --auto --dois --q=0 --foto=15',
'ladeira_se':'--pista=ladeira_se --auto --q=0 --foto=20','rua':'--pista=rua --rua=rua+do+amparo+olinda --auto --q=0 --foto=15','rua_ponta':'--pista=rua --rua=rua+beethoven --auto --q=1 --hora=noite --foto=12','rua_marco':'--pista=rua --rua=rua+da+aurora --auto --q=0 --hora=noite --foto=12','menu':'--tela=pilotos --fotomenu=@/menu.png','garagem':'--tela=garagem --fotomenu=@/garagem.png',
'cidade':'--pista=cidade --auto --modo=livre --lugar=rua+da+aurora --q=0 --foto=15','cidade_noite':'--pista=cidade --auto --modo=livre --lugar=avenida+boa+viagem --hora=noite --q=1 --foto=15'}
PESADOS=('novo_cais','boa_viagem','cidade','cidade_noite')      # Ultra, Alta e a cidade inteira: gigas cada um sem placa de vídeo, então um por vez
def roda(pasta,nome,arg):
    d=tempfile.mkdtemp(prefix='shaders_'); u=f'{d}/godot/app_userdata/Frevo Kart'; os.makedirs(u); json.dump(dict(viu_abertura=True,qualidade=0,musica=0,efeitos=0,narracao=0),open(u+'/frevo_kart.json','w')); t0=time.time()
    cmd=['xvfb-run','-a','-s','-screen 0 640x360x24',os.path.join(os.path.abspath(pasta),'FrevoKart.x86_64'),'--audio-driver','Dummy','--resolution','160x90','--verbose','--','--toque']+[a.replace('@',d).replace('+',' ') for a in arg.split()]+([f'--saida={d}'] if '--foto=' in arg else [])
    r=subprocess.Popen(cmd,cwd=pasta,env=dict(os.environ,XDG_DATA_HOME=d),stdout=subprocess.PIPE,stderr=subprocess.STDOUT,start_new_session=True)
    try: s=r.communicate(timeout=480 if nome in PESADOS else 240)[0].decode('utf8','replace'); fim='' if r.returncode==0 else f' SAIU COM {r.returncode}'
    except subprocess.TimeoutExpired: os.killpg(r.pid,signal.SIGKILL); s=r.communicate()[0].decode('utf8','replace'); fim=' NÃO TERMINOU'
    foto=any(f.endswith(('.jpg','.png')) for f in os.listdir(d)); shutil.rmtree(d,ignore_errors=True); f=sorted(set(re.findall(r'Shader cache miss for (\w+)/[0-9a-f]{64}/([0-9a-f]{40})',s))); k=len(re.findall('Loading cache for shader',s)); m=re.search(r'montada ms=(\d+)',s)
    return nome,f,k,(fim or ('' if foto else ' SEM FOTO')),time.time()-t0,(int(m[1])/1000 if m else 0)
if __name__=='__main__':
    pasta=sys.argv[1]; so=sys.argv[2:] or list(CASOS); ruim=collections.Counter(); mal=0
    for lote,n in (([x for x in so if x not in PESADOS],3),([x for x in so if x in PESADOS],1)):
        with ThreadPoolExecutor(n) as ex:
            for nome,f,k,fim,t,m in ex.map(lambda x:roda(pasta,x,CASOS[x]),lote):
                print(f'  {nome:13s} {k:4d} variantes lidas prontas, {len(f)} shaders montados na hora{fim}   ({t:.0f} s{", rua pronta em %.1f s"%m if m else ""})',flush=True); mal+=bool(fim)
                for x in f: ruim[x]+=1; print('      falta',x[0],x[1][:10])
    print('SHADERS PRONTOS: '+('PASSOU' if not ruim and not mal else f'FALHOU: {len(ruim)} fora do pacote, {mal} casos sem fim'))
