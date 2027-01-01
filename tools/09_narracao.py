"""Narração do Frevo Kart: na voz da ElevenLabs anotada em dados/voz.json (tools/voz.py) ou, sem ela, com o Kokoro (modelo aberto, licença Apache 2.0) e o sotaque do Recife de tools/sotaque.py.
Uso: python3 tools/09_narracao.py [nomes…]                            com a voz da ElevenLabs
     python3 tools/09_narracao.py /pasta/do/kokoro [saida] [nomes…]   com o Kokoro
A pasta do Kokoro precisa de kokoro-v1.0.onnx e voices-v1.0.bin, de github.com/thewh1teagle/kokoro-onnx (model-files-v1.0).
Precisa de: pip install kokoro-onnx soundfile scipy (ou elevenlabs). Cada fala vira sons/narra/<nome>.ogg; variações terminam em _1, _2…
Com --rapidas saem as frases prontas que os pilotos dizem uns aos outros em rede: sons/falas/<voz>_<número>.ogg, na ordem de Rede.FALAS (sempre com o Kokoro)."""
import sys,os,numpy as np,soundfile as sf
from scipy.signal import fftconvolve,butter,sosfilt
FALAS={
# apresentação
'titulo':["Frevo Kart!"],
'pista_recife_antigo':["Marco Zero, Recife Antigo! Aqui a cidade começou, e aqui a corrida vai começar!"],
'pista_pontes':["Pontes do Capibaribe! Muita ponte, muita curva e o rio só olhando!"],
'pista_via_mangue':["Via Mangue! Pé no fundo, que aqui é ponta a ponta!"],
'pista_boa_viagem':["Orla de Boa Viagem! Sol, vento e coqueiro. Só não vale parar pra tomar banho!"],
'pista_olinda':["Ladeiras de Olinda! Sobe, desce, e segura o freio de mão!"],
'pista_travessia':["Travessia Recife, Olinda! Do Marco Zero ao Alto da Sé, sem escala!"],
'pista_jaqueira':["Volta da Jaqueira! Uma volta no parque, só que voando!"],
'pista_casa_forte':["Casa Forte e Poço da Panela! Rua estreita, sombra boa e nada de cochilo!"],
'pista_derby':["Do Cinema São Luiz à Praça do Dérbi! Segura, que a Conde da Boa Vista é nossa!"],
'pista_retornos':["Volta do Mangue! Dois retornos, três voltas e muito caranguejo olhando!"],
'pista_bairro_novo':["Bairro Novo e Casa Caiada! Hoje a corrida passa por dentro do shopping!"],
'pista_caxanga':["Avenida Caxangá! É reta que não acaba mais. Pé no fundo e fé no freio!"],
'pista_agamenon':["Avenida Agamenon! Vai por um lado do canal e volta pelo outro. Hoje não tem engarrafamento!"],
'pista_universitaria':["Cidade Universitária! Hoje a prova é prática, e vale nota!"],
'pista_apipucos':["Açude de Apipucos! Atravessa a água, desce a Avenida Norte e sobe o morro!"],
'pista_teimosa':["Brasília Teimosa! O mar de um lado, o povo do outro. E aqui ninguém desiste!"],
'pista_santo_amaro':["Alamedas de Santo Amaro! Silêncio, minha gente. Só o motor pode falar!"],
'pista_rosa_silva':["Rosa e Silva até a Jaqueira! Sombra de mangueira e pé no fundo!"],
'pista_novo_cais':["Novo Cais! De um lado as torres, do outro a maré. Quem chega primeiro na praça?"],
'pista_treze_maio':["Parque Treze de Maio! Hoje o passeio no parque é de kart!"],
'pista_ilha':["Ilha do Porto Digital! Tem ponte, tem porto e tem casarão. Conexão rápida é a nossa!"],
'pista_ladeira_se':["Ladeira da Sé! Sobe com fé, que a descida da Misericórdia não tem misericórdia!"],
'piloto_passista':["Passista! Ferveu!"],'piloto_amandinha':["Amandinha! É na ponta do pé e no fundo do pedal!"],'piloto_passinho':["Eme cê Passinho! Solta o brega funk, dê jota!"],'piloto_governo':["Zé do Governo! Ganhou a camisa e nunca mais tirou!"],'passinho':["Olha o passinho!","Todo mundo dançando!"],'gazeou':["Tocou a sineta! Gazeou a aula!","Sumiu! Ninguém pega!"],
'piloto_mel':["Mel Cabrita! Língua pra fora e pé na tábua!"],'pirueta':["Olha a pirueta!","Rodopiou bonito!"],
'piloto_capivara':["Capivara do Capibaribe! Essa não se estressa com nada!"],'piloto_maestro':["Maestro! A orquestra já começou!"],'piloto_boi':["Bumba Meu Boi! Abre a roda!"],'piloto_cangaceira':["Cangaceira! Quem viu, sai da frente!"],
'liberou':["Tem novidade na garagem!","Olha o que você ganhou!"],'piloto_novo':["Chegou gente nova na corrida!"],'duelo':["É duelo! Só vocês dois na rua!"],'capitulo':["Capítulo vencido! A carreira continua!"],'trancado':["Esse aí ainda não chegou!"],'piloto_caboclo':["Caboclo de Lança! Abre caminho!"],'piloto_boneco':["Boneco Gigante! Esse não cabe no retrovisor!"],
'piloto_ursa':["La Ursa! Prepara o trocado, minha gente!"],'piloto_galo':["Galo da Madrugada! Acordou a cidade inteira!"],'piloto_tubarao':["Tubarão! Sai da água, minha gente!"],
'piloto_caranguejo':["Caranguejo! Hoje ele anda pra frente!"],'piloto_papangu':["Papangu! Quem será que está aí embaixo?"],'piloto_quackbo':["Quackbo! Missão dada é missão cumprida!"],'piloto_sahur':["Tung, tung, tung, Sahur! Esconde a janela!"],
# largada
'tres':["Três!"],'dois':["Dois!"],'um':["Um!"],'vai':["É hoje! Valeu!","Vai, vai, vai!","Simbora!"],
'largada_turbo':["Que largada, meu amigo!","Saiu feito rojão!"],'afogou':["Eita, afogou o motor!","Calma, que o motor não é liquidificador!"],
# corrida
'lider':["Assumiu a ponta!","É o novo líder!","Passou todo mundo!"],'perdeu':["Perdeu a ponta! Reage!","Olha pra trás não, que já passaram!"],
'ultima':["Última volta! Agora é tudo ou nada!","Última volta! Segura o coração!"],'reta_final':["Está chegando! Está chegando!"],
'grudados':["Estão roda com roda!","Que briga boa, visse!"],'virada':["Que recuperação! Oxente!","De trás pra frente, que coisa linda!"],
'derrapou':["Que curva linda!","Derrapou bonito!","Arretado!"],'acertou':["Na mosca!","Acertou em cheio!","Toma!"],'levou':["Eita, pegou!","Oxe, de onde veio isso?","Rodou feito carrapeta!"],
'boneco':["Olha o boneco no meio da rua!"],'escudo':["A sombrinha segurou!"],'galo':["Olha o Galo da Madrugada!"],'toro':["Toró! Abre a sombrinha!"],'tubarao':["Tubarão na pista! Sai da frente!"],'melamela':["Mela, mela! Ninguém enxerga nada!"],
'esquentou':["O motor está fervendo! Procura uma sombra!"],'tapete':["Que manobra!","Voou bonito!"],'por_do_sol':["Olha esse pôr do sol, minha gente!"],
'combo':["Está pegando fogo!","Que sequência!"],'rival':["Olha o rival na sua cola!"],
'pirangueiro':["A La Ursa quer dinheiro, quem não dá é pirangueiro!"],
# fim
'venceu':["Venceu! É campeão das ruas do Recife!","Cruzou em primeiro! Pode chamar a orquestra!"],'podio':["Subiu no pódio! Muito bem!","Está no pódio, visse!"],'perdeu_fim':["Não foi dessa vez, mas foi bonito!","Na próxima você pega!"],
'recorde':["Novo recorde da pista!"],'eliminado':["Está fora!","Mais um que ficou no caminho!"],'copa':["É campeão! A taça é nossa!"],'foto':["Foi no detalhe! Quase um empate!"],
}
RAPIDAS=["Oxe!","Eita!","Bora!","Toma!","Valeu!","Foi mal!","Arretado!","Peraí!"]      # a mesma ordem de FALAS em scripts/rede.gd; a altura de cada piloto está em VOZES, em scripts/som.gd
# As falas que o reconhecedor de fala entendeu melhor noutro ritmo ou com o R mais raspado (x); as outras saem a 1,12 com o R soprado.
JEITO={n:(v,r) for (v,r),l in {(1.0,'h'):'pista_via_mangue piloto_cangaceira piloto_quackbo escudo levou_3', (1.06,'h'):'pista_recife_antigo pista_casa_forte pista_bairro_novo pista_agamenon pista_apipucos pista_teimosa pista_rosa_silva gazeou_1 gazeou_2 piloto_mel piloto_maestro liberou_1 piloto_galo perdeu_1 virada_2 derrapou_3 toro tapete_1 tapete_2 por_do_sol podio_1 copa', (1.06,'x'):'largada_turbo_1 afogou_1 melamela pirangueiro', (1.12,'x'):'piloto_sahur lider_2 venceu_1'}.items() for n in l.split()}
VOZES={'dora':'pf_dora','alex':'pm_alex','santa':'pm_santa'}
def trata(x,sr,eco=.13):
    x=x-x.mean(); i=np.flatnonzero(np.abs(x)>.012); x=x[max(0,i[0]-int(.02*sr)):i[-1]+int(.09*sr)]
    x=sosfilt(butter(2,110,'hp',fs=sr,output='sos'),x); x=x+.55*sosfilt(butter(1,[2300,6500],'bp',fs=sr,output='sos'),x)      # presença de locutor
    e=np.sqrt(np.maximum(fftconvolve(x**2,np.ones(int(.012*sr))/int(.012*sr),'same'),1e-9)); x=x*np.minimum(1,(.10/e))**.55*1.9                  # compressor
    rg=np.random.default_rng(3); n=int(.55*sr); r=rg.standard_normal(n)*np.exp(-np.arange(n)/sr*9); r[:int(.02*sr)]=0; r=sosfilt(butter(1,[350,3800],'bp',fs=sr,output='sos'),r); r/=np.sqrt((r**2).sum())
    x=np.r_[x,np.zeros(int(.4*sr))]; y=np.tanh((x+eco*fftconvolve(x,r)[:len(x)])*1.15); return (y/np.abs(y).max()*.89).astype('f4')
def kokoro(pasta):
    """função (frase, voz, ritmo, R) -> (som, taxa): o Kokoro com o sotaque do Recife (tools/sotaque.py)"""
    from kokoro_onnx import Kokoro
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from sotaque import recife
    k=Kokoro(f'{pasta}/kokoro-v1.0.onnx',f'{pasta}/voices-v1.0.bin'); return lambda t,v,vel=1.,r='h':k.create(recife(k.tokenizer.phonemize(t,'pt-br')).replace('h',r),voice=v,speed=vel,is_phonemes=True)
def narrador(pasta=''):
    """função (frases, ritmos) -> [(som, taxa)] na voz do narrador: Kokoro se houver a pasta dele; senão, a voz anotada da ElevenLabs.
    Com a voz anotada no modo "sotaque", a fala do Kokoro passa pela troca de timbre da ElevenLabs. Ritmos: uma lista de (ritmo, R), uma por frase."""
    sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import voz; a=voz.anotada(); so=bool(a) and a.get('modo')=='sotaque'
    if so and not pasta: sys.exit('A voz anotada só troca o timbre: passe também a pasta do Kokoro, de onde vêm a fala e o sotaque.')
    if pasta:
        k=kokoro(pasta); fala=lambda L,J:(k(t,os.environ.get('VOZ','pm_alex'),*j) for t,j in zip(L,J))
        return (lambda L,J:voz.troca(a['voz'],[voz.melodia(*q) for q in fala(L,J)])) if so else fala
    if not a: sys.exit('Nenhuma voz anotada: escolha uma com tools/voz.py ou passe a pasta do Kokoro.')
    n=voz.Narrador(); return lambda L,J:n.falas(L)
if __name__=='__main__':
    if '--rapidas' in sys.argv:
        sys.argv.remove('--rapidas'); sai=sys.argv[2] if len(sys.argv)>2 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','sons','falas'); os.makedirs(sai,exist_ok=True); k=kokoro(sys.argv[1])
        for v,nome in VOZES.items():
            for i,t in enumerate(RAPIDAS): x,sr=k(t,nome); y=trata(x,sr,.05); sf.write(f'{sai}/{v}_{i}.ogg',y,sr,format='OGG',subtype='VORBIS'); print(v,t,'%.2f s'%(len(y)/sr))
        sys.exit()
    pa=sys.argv[1] if len(sys.argv)>1 and os.path.isdir(sys.argv[1]) else ''; resto=sys.argv[2:] if pa else sys.argv[1:]; sai=resto.pop(0) if pa and resto else os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','sons','narra'); os.makedirs(sai,exist_ok=True)
    F=[(f"{n}{'_%d'%(i+1) if len(l)>1 else ''}",t) for n,l in FALAS.items() if not resto or n in resto for i,t in enumerate(l)]; T=0
    V=narrador(pa)([t for _,t in F],[JEITO.get(n,(1.12,'h')) for n,_ in F])
    for (n,_),(x,sr) in zip(F,V): y=trata(x,sr); T+=len(y)/sr; sf.write(f'{sai}/{n}.ogg',y,sr,format='OGG',subtype='VORBIS')
    print('falas prontas:',len(F),'segundos:',round(T))
