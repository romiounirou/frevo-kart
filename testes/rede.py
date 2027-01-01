#!/usr/bin/env python3
"""Abre várias cópias do jogo, sem tela, numa mesma sala, e confere se todas viram a mesma corrida.

    python3 testes/rede.py                         três jogos, corrida curta
    python3 testes/rede.py --modo batalha --gente 4 --atraso 80 --treme 30 --perde 3
    python3 testes/rede.py --caso cai              alguém some no meio da corrida
    python3 testes/rede.py --caso dono_cai         some quem abriu a sala, e outra pessoa assume
    python3 testes/rede.py --tudo                  a bateria inteira, de três em três (uns cinco minutos)
    python3 testes/rede.py --tudo --pronto pasta   a mesma bateria com o jogo empacotado (antes: tools/pacote_teste.sh pasta)

--atraso, --treme (ms) e --perde (%) passam o tráfego por uma rede ruim de mentira.

Pela internet (Linux, como root, com node e coturn: testes/internet.py e testes/casas.py explicam): cada jogo numa casa de mentira, com o seu roteador,
e todos se achando pelo código da sala.

    python3 testes/rede.py --internet              a bateria pela internet (uns sete minutos)
    python3 testes/rede.py --gente 3 --casas fibra:porta,4g:cgnat,wifi_ruim:cone
    python3 testes/rede.py --gente 3 --casas fibra:porta,=0,4g:cgnat --mexe "2:muda:fibra:cone;1:corta:6"

--casas: acesso:roteador de cada pessoa, na ordem; =0 é "na mesma casa da pessoa 0". --mexe, aos seis segundos de corrida: muda (troca de rede), corta (segundos sem
sinal), para (segundos com o jogo parado, como no celular com outro aplicativo na frente), nuvem:morre, nuvem:pisca e nuvem:esquece (o serviço de códigos cai de vez, cai e volta, ou volta sem lembrar das salas).
Com codigo@ na frente, acontece assim que a sala ganha o código, e não na corrida; com saiu@, no instante em que o aparelho sai da tela.
"""
import argparse, asyncio, json, os, random, signal, subprocess, sys, tempfile, time, bisect, math

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QUEM = ["mel", "passinho", "governo", "quackbo", "amandinha", "sahur", "ursa", "boi"]
NOME = ["Ana", "Biu", "Cida", "Duda", "Elza", "Fred", "Gil", "Hugo"]
ruim = 0
def diz(certo, o):
    global ruim; ruim += not certo; print(("ok      " if certo else "FALHOU  ") + o)

class Ruim(asyncio.DatagramProtocol):
    """Um lado do caminho: recebe dos convidados e entrega ao dono por uma porta diferente para cada um."""
    def __init__(s, alvo, a): s.alvo, s.a, s.ida, s.n, s.seg, s.t0 = alvo, a, {}, 0, {}, time.time()
    def connection_made(s, t): s.t = t
    def soma(s, b, sobe): k = int(time.time()); v = s.seg.setdefault(k, [0, 0]); v[sobe] += len(b) + 28; s.n += 1      # 28: cabeçalhos de IP e UDP, que também passam pela rede
    def talvez(s, f):
        if s.a.apaga:      # a rede some por uns segundos no meio da corrida
            q, d = map(float, s.a.apaga.split(":")); k = time.time() - s.t0
            if q <= k < q + d: return
        if random.random() * 100 < s.a.perde: return
        asyncio.get_event_loop().call_later(max(0, s.a.atraso / 2 + random.uniform(0, s.a.treme)) / 1000, f)
    def datagram_received(s, b, de):
        s.soma(b, 1)
        if de not in s.ida: s.ida[de] = None; asyncio.ensure_future(s.abre(de, b)); return
        if s.ida[de]: s.talvez(lambda: s.ida[de].sendto(b))
    async def abre(s, de, b):
        dono = s
        class Volta(asyncio.DatagramProtocol):
            def datagram_received(v, x, _): dono.soma(x, 0); dono.talvez(lambda: dono.t.sendto(x, de))
        t, _ = await asyncio.get_event_loop().create_datagram_endpoint(Volta, remote_addr=s.alvo); s.ida[de] = t; t.sendto(b)

def erro_de_posicao(D, et):
    """Onde cada aparelho desenhou o kart dos outros, comparado com onde ele estava de verdade no aparelho do dono."""
    e, ev, el = [], [], []
    for i, dono in enumerate(D):
        for k in range(8):
            v = [(f[0], q) for f in dono["fotos"] if f[2] == et for q in f[1] if q[0] == k and q[1]]
            if len(v) < 10: continue
            T = [x[0] for x in v]
            for j, outro in enumerate(D):
                if i == j: continue
                for f in outro["fotos"]:
                    if f[2] != et: continue      # cada etapa tem o seu relógio
                    for q in f[1]:
                        if q[0] != k or q[1] or f[0] < T[0] or f[0] > T[-1]: continue
                        n = min(max(bisect.bisect(T, f[0]), 1), len(T) - 1); a, b = v[n - 1], v[n]
                        if b[0] - a[0] > .2: continue
                        g = (f[0] - a[0]) / max(1e-6, b[0] - a[0]); x = a[1][2] + (b[1][2] - a[1][2]) * g; z = a[1][3] + (b[1][3] - a[1][3]) * g
                        e.append(math.hypot(q[2] - x, q[3] - z)); el.append(q[5] == a[1][5])
    return e, el

def pulos(d, et, limite=45.0):
    """Quantas vezes, na tela deste aparelho, um kart sumiu de um lugar e apareceu longe dali."""
    onde, n = {}, 0
    for t, karts, e in d["fotos"]:
        if e != et: continue
        for q in karts:
            a = onde.get(q[0]); onde[q[0]] = (t, q[2], q[3])
            if a and math.hypot(q[2] - a[1], q[3] - a[2]) > limite + 40 * max(0.0, t - a[0]): n += 1
    return n

TUDO = {
    "limpa": "--gente 3 --metros 350 --todos conversa",
    "coladas": "--gente 4 --metros 170 --etapas 4 --limite 150",
    "ruim": "--gente 3 --metros 350 --atraso 80 --treme 30 --perde 3 --movel",
    "ladeira": "--gente 4 --pista ladeira_se --metros 1500 --atraso 40 --treme 15 --perde 1 --limite 260",      # sobe a Sé, salta na quina da Misericórdia e desce: no ar, todos têm de ver o kart no mesmo lugar
    "rua": "--gente 3 --metros 600 --todos rua=rua_do_futuro --limite 120",      # a rua escolhida no mapa: cada aparelho recebe só os números das esquinas e ergue a sua
    "rua_volta": "--gente 3 --metros 900 --caso reabre --todos rua=rua_do_amparo_olinda,traco=1 --limite 130",      # o jogo que fechou volta e tem de achar a mesma rua
    "rua_ponta": "--gente 3 --metros 0 --todos rua=rua_beethoven --atraso 50 --treme 20 --perde 1 --limite 200",      # rua sem saída: larga no fundo dela, corre uma vez só e chega do outro lado do bairro
    "rua_menu": "--gente 3 --metros 250 --caso menu --todos mapa=rua_do_futuro --etapas 2 --limite 130",      # escolhida pelo mapa, a partir da sala
    "golpes": "--gente 2 --metros 900 --golpes --atraso 60 --treme 20 --perde 2",
    "copa": "--gente 2 --modo copa --metros 250 --etapas 2 --maquina 0",
    "eliminacao": "--gente 2 --modo eliminacao --vez 2.5",
    "batalha": "--gente 2 --modo batalha --vez 22 --golpes",
    "moedas": "--gente 2 --modo moedas --vez 16",
    "cai": "--gente 3 --metros 350 --caso cai",
    "some": "--gente 2 --metros 250 --caso some",      # com dois é que o pacote antigo fechava sozinho
    "larga": "--gente 3 --metros 350 --caso larga",
    "dono_cai": "--gente 3 --metros 450 --caso dono_cai",
    "fecha": "--gente 3 --metros 450 --caso fecha",
    "dono_some": "--gente 3 --metros 300 --caso dono_some --limite 100",
    "dono_sala": "--gente 3 --metros 250 --caso dono_sala --limite 100",
    "dono_morre": "--gente 3 --metros 250 --caso dono_morre --limite 100",      # o jogo de quem abriu a sala morre na espera: os outros não podem esperar por ele como por quem foi mandar o convite
    "dono_fim": "--gente 3 --metros 200 --caso dono_fim --etapas 2 --limite 120",
    "dois_donos": "--gente 4 --metros 700 --caso dois_donos --limite 110",
    "sozinho": "--gente 2 --metros 350 --caso dono_cai",
    "queda": "--gente 3 --metros 700 --caso queda --atraso 20 --apaga 15:9 --limite 100",
    "reabre": "--gente 3 --metros 900 --caso reabre --limite 110",
    "reabre_do_zero": "--gente 3 --metros 900 --caso reabre --do_zero --limite 110",      # sem usar a sala guardada: o aparelho é reconhecido, e o lugar, o kart e o piloto são os dele
    "dono_elim": "--gente 3 --modo eliminacao --vez 4 --caso dono_cai",
    "para": "--gente 3 --metros 700 --mexe 1:para:4;2:para:12 --limite 110",
    "congela": "--gente 3 --metros 900 --todos congela=Biu:6:14 --limite 110",      # outro aplicativo na frente: o jogo para e a rede segue viva
    "convida": "--gente 3 --metros 300 --todos congela_sala=22 --limite 110",      # quem abriu a sala foi mandar o convite, e os amigos bateram antes de ele voltar
    "saiu_pronto": "--gente 3 --metros 900 --todos pausa=Biu:pronto:24 --limite 110",      # confirmou, foi ver uma mensagem e a corrida começou: os outros não esperam, e o kart é dele quando voltar
    "saiu_carga": "--gente 3 --metros 900 --todos pausa=Biu:carga:22 --limite 110",
    "saiu_montada": "--gente 3 --metros 900 --trava 9 --todos pausa=Biu:montada:18 --limite 110",
    "volta_montando": "--gente 3 --metros 900 --todos pausa=Biu:carga:16,demora=Biu:8 --limite 110",      # voltou para a sala com a corrida andando, e a rua dele ainda leva oito segundos para aparecer
    "volta_justo": "--gente 3 --metros 900 --atraso 80 --todos pausa=Biu:carga:2,justo=Biu --mexe saiu@1:para:18 --limite 110",      # o sistema congelou o jogo inteiro; na volta, a rua aparece entre a apresentação à sala e a resposta dela
    "atrasado": "--gente 2 --metros 350 --caso atrasado",
    "versao": "--gente 2 --metros 250 --caso versao",
    "malcriado": "--gente 4 --metros 500 --caso malcriado --golpes",      # alguém manda milhares de mensagens tortas, e a corrida dos outros não pode sentir
    "dono_malcriado": "--gente 3 --metros 400 --caso dono_malcriado",      # e se for quem cuida da sala, ninguém pode cair por causa dele
    "trava": "--gente 3 --metros 300 --trava 18",
    "expulso": "--gente 3 --metros 250 --caso expulso",
    "apagao": "--gente 2 --metros 500 --atraso 30 --apaga 13:5",
    "procura": "--gente 2 --metros 250 --caso procura",
    "menu": "--gente 3 --metros 250 --caso menu --etapas 2 --limite 100",
    "ocioso": "--gente 3 --metros 300 --caso ocioso --limite 110",      # alguém larga o celular na mesa: a máquina guia por ele e a corrida acaba
    "pressa": "--gente 3 --modo copa --metros 220 --etapas 3 --maquina 0 --todos pressa --limite 120",
    "malcriado_luta": "--gente 3 --modo batalha --vez 20 --caso malcriado --golpes",
}
DONO = {"dono_cai": "--cai=5", "fecha": "--larga=5", "dono_some": "--some", "dono_sala": "--sala_larga", "dono_morre": "--sala_morre", "dono_fim": "--fim_larga", "dois_donos": "--cai=5", "dono_para": ""}      # quem abriu a sala vai embora, e ela continua
SOME = ("cai", "larga", "some", "malcriado", "expulso")      # casos em que o último convidado vai embora: na corrida, pelo menu ou enquanto a rua dele ainda carrega. O malcriado fica, mas o que ele vê não interessa
LONGE = {
    "amigos": "--gente 4 --metros 450 --casas fibra:porta,4g:cgnat,wifi_ruim:cone,cabo:linux",
    "duros": "--gente 4 --metros 450 --casas cabo:simetrico,4g:cgnat_mau,fibra:sem_udp,wifi_ruim:porta",
    "carona": "--gente 3 --metros 400 --casas cabo:simetrico,fibra:sem_udp,4g:cgnat_mau --sem_turn",
    "familia": "--gente 4 --metros 400 --casas fibra:porta,=0,4g:cgnat,=2",      # duas casas com duas pessoas cada
    "fracos": "--gente 3 --metros 400 --casas 4g:cgnat,4g_fraco:cgnat,3g:porta --limite 110",
    "l_dono_cai": "--gente 3 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso dono_cai --limite 120",
    "l_dono_morre": "--gente 3 --metros 250 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso dono_morre --limite 120",
    "l_fecha": "--gente 3 --metros 500 --casas fibra:simetrico,4g:cgnat,fibra:porta --caso fecha --limite 120",
    "l_dono_sala": "--gente 3 --metros 250 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso dono_sala --limite 120",
    "sai_do_wifi": "--gente 3 --metros 800 --casas fibra:porta,fibra:cone,cabo:linux --mexe 1:muda:4g:cgnat --limite 110",
    "dono_sai_do_wifi": "--gente 3 --metros 800 --casas fibra:porta,fibra:cone,cabo:linux --mexe 0:muda:4g:cgnat --limite 110",
    "l_queda": "--gente 3 --metros 900 --casas fibra:porta,fibra:cone,4g:cgnat --caso queda --mexe 1:corta:9;2:corta:9 --limite 120",
    "l_pisca": "--gente 4 --metros 900 --casas fibra:porta,4g:cgnat_mau,fibra:simetrico,wifi_ruim:cone --caso pisca --mexe 1:corta:5;2:corta:3.5 --limite 120",      # elevador, túnel: menos tempo do que a sala espera, então ninguém pode cair
    "l_reabre": "--gente 3 --metros 900 --casas fibra:porta,fibra:cone,4g:cgnat --caso reabre --limite 120",
    "l_atrasado": "--gente 2 --metros 450 --casas fibra:porta,fibra:cone --caso atrasado --limite 110",
    "cheia": "--gente 8 --metros 500 --etapas 2 --casas fibra:porta,4g:cgnat,wifi_ruim:cone,cabo:linux,fibra:simetrico,4g:cgnat,fibra:aberto,cabo:sem_udp --limite 170",
    "dono_fraco": "--gente 8 --metros 700 --casas adsl:porta,fibra:cone,4g:cgnat,cabo:linux,fibra:porta,wifi_ruim:cone,fibra:aberto,cabo:cone --limite 200",      # quem abriu a sala tem 450 kbit/s de subida, e oito pessoas pediriam 900
    "dono_3g": "--gente 7 --metros 600 --casas 3g:porta,fibra:cone,4g:cgnat,cabo:linux,wifi_ruim:cone,fibra:aberto,cabo:cone --folga 2 --limite 200",      # meio segundo de ida e volta: os karts aparecem fora do lugar, mas todos entram, ninguém cai e o placar é um só
    "chuva": "--gente 4 --metros 600 --casas fibra:porta,chuva:cone,fibra:cone,4g:cgnat --ritmo 18 --folga 2 --limite 130",      # perda sem fila: falar menos não adianta nada, então o ritmo não pode ficar no chão
    "piora": "--gente 4 --metros 900 --casas fibra:porta,fibra:cone,cabo:linux,4g:cgnat --mexe 1:muda:3g:cgnat --folga 2 --limite 140",      # no meio da corrida, um celular sai do Wi-Fi e cai no 3G: o caminho ficou mais longo, e isso não é fila
    "servico_cai": "--gente 3 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --mexe nuvem:morre --etapas 2 --limite 130",
    "servico_pisca": "--gente 3 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --mexe nuvem:pisca --etapas 2 --limite 130",
    "servico_esquece": "--gente 3 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --mexe nuvem:esquece --etapas 2 --limite 130",
    "servico_e_dono": "--gente 4 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone,fibra:linux --caso dono_cai --mexe nuvem:pisca --etapas 2 --limite 140",      # o serviço reinicia no instante em que quem cuida da sala some
    "zap": "--gente 3 --metros 300 --casas 4g:cgnat,fibra:cone,wifi_ruim:porta --mexe codigo@0:para:25 --limite 110",      # quem abriu a sala saiu do jogo para mandar o código, e os amigos entraram antes de ele voltar
    "l_para": "--gente 3 --metros 700 --casas fibra:porta,4g:cgnat,fibra:cone --mexe 1:para:4;2:para:12 --limite 110",
    "l_congela": "--gente 3 --metros 900 --casas fibra:porta,4g:cgnat,fibra:cone --todos congela=Biu:6:14 --limite 120",
    "l_dono_congela": "--gente 3 --metros 900 --casas 4g:cgnat,fibra:porta,wifi_ruim:cone --caso dono_para --todos congela=Ana:6:20 --limite 120",
    "l_saiu_pronto": "--gente 4 --metros 900 --casas fibra:porta,4g:cgnat,wifi_ruim:cone,fibra:simetrico --todos pausa=Biu:pronto:24 --limite 120",
    "l_dono_saiu_carga": "--gente 3 --metros 900 --casas 4g:cgnat,fibra:porta,wifi_ruim:cone --caso dono_para --todos pausa=Ana:carga:26 --limite 130",      # quem cuida da sala saiu da tela com a rua carregando: alguém assume sem esperar por ele como por um celular lento
    "l_volta_justo": "--gente 4 --metros 900 --casas fibra:porta,4g:cgnat,wifi_ruim:cone,fibra:simetrico --todos pausa=Biu:carga:2,justo=Biu --mexe saiu@1:para:18 --limite 120",
    "convida_longe": "--gente 3 --metros 300 --casas 4g:cgnat,fibra:cone,wifi_ruim:porta --todos congela_sala=25 --limite 120",
    "l_dono_para": "--gente 3 --metros 900 --casas 4g:cgnat,fibra:porta,wifi_ruim:cone --caso dono_para --mexe 0:para:18 --limite 120",
    # só a rede de casa, sem serviço nenhum, mas com cada aparelho no seu endereço: é aqui que se vê a sala ser procurada e achada de verdade
    "casa": "--gente 3 --metros 350 --casas fibra:porta,=0,=0 --acesso casa",
    "casa_dono_cai": "--gente 3 --metros 600 --casas fibra:porta,=0,=0 --acesso casa --caso dono_cai --limite 110",
    "casa_dono_para": "--gente 3 --metros 900 --casas fibra:porta,=0,=0 --acesso casa --caso dono_para --mexe 0:para:16 --limite 110",
    "casa_dono_congela": "--gente 3 --metros 900 --casas fibra:porta,=0,=0 --acesso casa --caso dono_para --todos congela=Ana:6:20 --limite 110",
    "casa_dono_saiu_carga": "--gente 3 --metros 900 --casas fibra:porta,=0,=0 --acesso casa --caso dono_para --todos pausa=Ana:carga:26 --limite 120",
    "casa_larga_so": "--gente 3 --metros 900 --casas fibra:porta,=0,=0 --acesso casa --caso dono_para --todos pausa=Ana:montada:16,tarda=11 --limite 120",      # quem abriu a sala volta, se vê só e larga; a sala, que já está com outra pessoa, ainda esperava
    "casa_para": "--gente 3 --metros 700 --casas fibra:porta,=0,=0 --acesso casa --mexe 1:para:4;2:para:12 --limite 110",
    # pela internet sem serviço nenhum: o roteador de quem abre a sala abre uma porta, e o código de dez letras diz onde ela fica
    "porta": "--gente 4 --metros 450 --casas fibra:porta+upnp,4g:cgnat_mau,fibra:simetrico,cabo:linux --acesso porta",
    "porta_dono_cai": "--gente 3 --metros 700 --casas fibra:porta+upnp,4g:cgnat,fibra:cone+upnp --acesso porta --caso dono_cai --limite 120",      # só uma das outras duas tem porta: é ela que assume
    "porta_fecha": "--gente 3 --metros 600 --casas fibra:porta+upnp,4g:cgnat,fibra:cone+upnp --acesso porta --caso fecha --limite 120",
    "porta_dono_para": "--gente 3 --metros 900 --casas fibra:porta+upnp,4g:cgnat,fibra:cone+upnp --acesso porta --caso dono_para --mexe 0:para:18 --limite 120",
    "porta_queda": "--gente 3 --metros 900 --casas fibra:porta+upnp,fibra:cone,4g:cgnat --acesso porta --caso queda --mexe 1:corta:9;2:corta:9 --limite 120",
    "porta_muda": "--gente 3 --metros 900 --casas fibra:porta+upnp,fibra:cone,cabo:linux --acesso porta --mexe 1:muda:4g:cgnat --limite 120",
    "praca": "--gente 3 --metros 350 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --acesso todos --todos conversa",
    "agora": "--gente 3 --metros 300 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --acesso todos --todos agora,pede=santo_amaro;derby;jaqueira --etapas 2 --limite 200",      # três desconhecidos tocam em "Jogar agora" ao mesmo tempo
    "convite": "--gente 3 --metros 600 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso dono_cai --todos convite --limite 120",      # só quem abriu a sala conhece o serviço: os outros o recebem no convite, e a sala tem de continuar sem ele
    "l_expulso": "--gente 3 --metros 250 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso expulso",
    "l_menu": "--gente 3 --metros 250 --casas fibra:porta,4g:cgnat,wifi_ruim:cone --caso menu --etapas 2 --limite 120",
}
def bateria(so, extra, TUDO=TUDO):
    """Três salas por vez, e no máximo onze jogos abertos: mais do que isso disputa o processador e estraga a medida."""
    pesa = lambda n: int(TUDO[n].split("--gente ")[1].split()[0]) if "--gente " in TUDO[n] else 2
    fila = [n for n in TUDO if not so or n in so]; anda = {}; mal = []; porta = 24810; t0 = time.time()
    while fila or anda:
        while fila and len(anda) < 3 and (not anda or sum(map(pesa, anda)) + min(map(pesa, fila)) <= 11):
            n = next(n for n in fila if not anda or sum(map(pesa, anda)) + pesa(n) <= 11); fila.remove(n); f = tempfile.NamedTemporaryFile("w+", suffix=f"_{n}.txt", delete=False); anda[n] = (subprocess.Popen([sys.executable, os.path.abspath(__file__), *TUDO[n].split(), *extra, "--porta", str(porta)], stdout=f, stderr=subprocess.STDOUT), f); porta = porta + 1000 if porta < 60000 else 25810
        for n, (p, f) in list(anda.items()):
            if p.poll() is None: continue
            f.seek(0); txt = f.read(); del anda[n]; print(f"== {n}: {txt.strip().splitlines()[-1]}", flush=True)
            for l in txt.splitlines():
                if l.startswith("FALHOU") or "erro de posição" in l: print("     " + l.strip(), flush=True)
            if p.returncode: mal.append(n); print(f"     tudo em {f.name}", flush=True)
        time.sleep(.2)
    print("BATERIA DA REDE:", "PASSOU" if not mal else "FALHOU em " + ", ".join(mal), f"em {time.time() - t0:.0f} s"); sys.exit(len(mal) > 0)

async def main():
    p = argparse.ArgumentParser(); A = p.add_argument
    A("--gente", type=int, default=3); A("--modo", default="rapida"); A("--pista", default="santo_amaro"); A("--metros", default="450"); A("--atraso", type=float, default=0); A("--treme", type=float, default=0); A("--perde", type=float, default=0)
    A("--etapas", type=int, default=1); A("--caso", default=""); A("--porta", type=int, default=24810); A("--limite", type=int, default=85); A("--vez", default="4"); A("--maquina", default="1"); A("--golpes", action="store_true"); A("--mudo", action="store_true"); A("--pronto"); A("--do_zero", action="store_true"); A("--movel", action="store_true"); A("--fotos"); A("--apaga", default=""); A("--trava", default=""); A("--so"); A("--meus", type=int, default=0); A("--qual", default="1"); A("--tudo", nargs="*")
    A("--internet", nargs="*"); A("--casas"); A("--mexe", default=""); A("--sem_turn", action="store_true"); A("--sem_carona", action="store_true"); A("--acesso", default="codigo"); A("--todos", default=""); A("--folga", type=float, default=1.0); A("--ritmo", type=float, default=0)      # ritmo: quantas notícias por segundo, em média, quem cuida da sala tem de mandar a cada um. folga: quantas vezes o limite do lugar dos karts, numa rede em que ele não se alcança

    a = p.parse_args()
    if a.tudo is not None or a.internet is not None: bateria(a.tudo or a.internet, ["--pronto", os.path.abspath(a.pronto)] if a.pronto else [], TUDO if a.tudo is not None else LONGE)
    pasta = tempfile.mkdtemp(prefix="rede_"); P = []; pr = None; t0 = time.time(); porta = a.porta
    if a.atraso or a.treme or a.perde or a.apaga: porta = a.porta + 500; _, pr = await asyncio.get_event_loop().create_datagram_endpoint(lambda: Ruim(("127.0.0.1", a.porta), a), local_addr=("127.0.0.1", porta))
    aps = []; net = nuv = None; mexe = [((x.split("@")[0] if "@" in x else "marca"), x.split("@")[-1].split(":")) for x in a.mexe.split(";") if x]; gasto = []
    if a.casas:      # a internet de mentira: cada jogo na sua casa
        sys.path.insert(0, AQUI + "/testes"); from casas import Nuvem, SERVICO, espera; from internet import Internet
        cs = a.casas.split(","); cs += [cs[-1]] * (a.gente + (a.caso == "atrasado") - len(cs)); net = Internet(); nuv = Nuvem(net, not a.sem_turn, not a.sem_carona); onde = []
        for c in cs: onde.append(onde[int(c[1:])] if c[0] == "=" else net.casa(*c.split(":")))
        aps = [net.aparelho(f"g{i}", c) for i, c in enumerate(onde)]; net.liga()
    nome = lambda i: NOME[a.gente - 1 if a.caso == "reabre" and i >= a.gente else i]      # o jogo que fechou e abriu de novo é da mesma pessoa
    def abre(i, *mais, saida=""):
        u = [f"--papel={'convidado' if i else 'dono'}", f"--porta={porta if i else a.porta}", f"--modo={a.modo}", f"--corre={a.pista}", f"--quantos={a.gente}", f"--metros={a.metros}", f"--quem={QUEM[i]}", f"--nome={NOME[i]}", f"--etapas={a.etapas}", f"--maquina={a.maquina}", f"--diario={pasta}/{i}.json", *mais]
        if a.modo not in ("rapida", "copa"): u.append(f"--vez={a.vez}")
        if mexe: u.append("--marca=6")
        u.append(f"--procura_em={a.porta + 1}")      # cada sala de teste com a sua porta de procura
        if a.caso == "menu": u.append("--menu")
        if a.caso == "ocioso" and i == a.gente - 1: u.append("--ocioso")
        u += ["--" + x for x in a.todos.split(",") if x] + ([f"--junto={t0 + 9:.2f}"] if "agora" in a.todos else [])      # todos tocam no botão no mesmo instante: cada um abre uma sala, e as salas vazias têm de virar uma só
        if a.golpes: u.append("--golpes")
        if a.movel and i: u.append("--movel")      # os convidados simulam a 60 passos por segundo, como no celular
        tela = ["--headless"]; amb = {**os.environ, **({} if a.fotos and i == 0 else {"XDG_DATA_HOME": f"{pasta}/casa{i}"})}; dentro = lambda c: c
        if a.casas:
            u += {"casa": ["--acesso=casa"], "porta": ["--acesso=codigo", "--porta_aberta"]}.get(a.acesso, [f"--acesso={a.acesso}", f"--servico={SERVICO}"]) + ([] if a.acesso == "casa" else [f"--codigo_em={pasta}/codigo.txt"]) + (["--anuncia"] if i == 0 else ["--procura"] if a.acesso == "casa" else []); dentro = aps[i if i < len(aps) else a.gente - 1].dentro
            for v in ("HTTP_PROXY", "HTTPS_PROXY", "http_proxy", "https_proxy"): amb.pop(v, None)
        if a.fotos and i == 0: os.makedirs(a.fotos, exist_ok=True); u += [f"--fotos={os.path.abspath(a.fotos)}", f"--metros={a.meus or a.metros}", f"--qual={a.qual}"] + ([f"--so={a.so}"] if a.so else []); tela = ["--rendering-driver", "vulkan", "--resolution", "1280x720"]      # o dono termina antes, para se ver a plateia
        f = open(f"{pasta}/{saida or i}.txt", "w"); P.append(subprocess.Popen(dentro((["xvfb-run", "-a", "-s", "-screen 0 1280x720x24"] if a.fotos and i == 0 else []) + ([os.path.join(a.pronto, "teste.x86_64")] if a.pronto else ["godot", "--path", AQUI, "res://testes/rede.tscn"]) + [*tela, "--audio-driver", "Dummy", "--", *u]), stdout=f, stderr=subprocess.STDOUT, start_new_session=True, env=amb))      # cada aparelho com o seu progresso guardado
    abre(0, *([DONO[a.caso]] if DONO.get(a.caso) else ["--malcriado"] if a.caso == "dono_malcriado" else [f"--tira={NOME[a.gente - 1]}"] if a.caso == "expulso" else []), *(["--anuncia"] if a.caso in ("procura", "queda", "reabre") or a.caso in DONO or a.mexe or "congela=" in a.todos or "pausa=" in a.todos else [])); await asyncio.sleep(.5)
    for i in range(1, a.gente): abre(i, *(["--cai_dono=17"] if a.caso == "dois_donos" else ["--cai=5"] if a.caso == "reabre" and i == a.gente - 1 else [f"--herdeiro={a.gente - 2}"] if a.caso in ("dono_sala", "dono_morre", "dono_fim") else []), *([f"--trava={a.trava}"] if a.trava and i == a.gente - 1 else []), *(["--insiste"] if a.caso == "expulso" and i == a.gente - 1 else [f"--{a.caso}=5"] if a.caso in SOME and i == a.gente - 1 else ["--procura"] if a.caso == "procura" else []))
    if a.caso == "atrasado": abre(a.gente, "--chega=14")
    if a.caso == "versao": abre(a.gente, "--versao=0.1")
    while any(q.poll() is None for q in (P[:-1] if a.caso == "malcriado" else P)) and time.time() - t0 < a.limite:
        await asyncio.sleep(.25)
        if aps and (not gasto or time.time() - gasto[-1][0] >= 1): gasto.append((time.time(), [(x.casa.sobe.bytes, x.casa.desce.bytes) for x in aps]))
        for g, m in mexe[:]:
            i = 0 if m[0] == "nuvem" else int(m[0])
            if {"codigo": ": código", "saiu": ": saiu da tela"}.get(g, ": marca") not in open(f"{pasta}/{i}.txt").read(): continue
            mexe.remove((g, m)); print(f"        aos {time.time() - t0:.0f} s, {' '.join(m[1:])} em {m[0] if m[0] == 'nuvem' else nome(i)}")
            if m[1] == "muda": aps[i].muda(net.casa(*m[2:]))
            elif m[1] == "corta": aps[i].corta(float(m[2]))
            elif m[1] == "para": os.kill(P[i].pid, signal.SIGSTOP); asyncio.get_event_loop().call_later(float(m[2]), os.kill, P[i].pid, signal.SIGCONT)
            elif m[1] == "morre": nuv.cai()
            elif m[1] in ("pisca", "esquece"): nuv.cai(m[1] == "esquece"); asyncio.get_event_loop().call_later(4, nuv.sobe)
        if a.caso == "reabre" and len(P) == a.gente and P[-1].poll() is not None: await asyncio.sleep(1.5); abre(a.gente - 1, "--volta=zero" if a.do_zero else "--volta", f"--diario={pasta}/volta.json", saida="volta")      # o jogo que fechou sozinho é aberto de novo
    if a.caso == "malcriado" and P[-1].poll() is None: os.killpg(P[-1].pid, signal.SIGKILL); P[-1].wait()
    for i, q in enumerate(P):
        if q.poll() is None: diz(False, f"{nome(i)} não terminou em {a.limite} s"); os.killpg(q.pid, signal.SIGKILL)      # com tela, o jogo é filho do xvfb-run: cai a família inteira
    if net: nuv.fecha(); net.fecha()
    for i, q in enumerate(P):
        if q.returncode and not (a.caso in ("cai", "some", "reabre") and i == a.gente - 1 or a.caso in ("dono_cai", "dono_some", "dois_donos") and i == 0 or a.caso == "malcriado" and i == a.gente - 1 or a.caso == "dono_malcriado" and i == 0 or a.caso == "dois_donos" and q.returncode == -signal.SIGKILL): diz(q.returncode == -signal.SIGKILL, f"{nome(i)} quebrou (código {q.returncode})")      # os que o próprio teste desliga não contam
    D = []
    if a.caso == "reabre": P.pop()      # daqui em diante, o que vale é o jogo que voltou
    for i in range(len(P)):
        arq = "volta" if a.caso == "reabre" and i == a.gente - 1 else i; txt = open(f"{pasta}/{arq}.txt").read(); erros = [l for l in txt.splitlines() if "SCRIPT ERROR" in l or "malcriado" not in a.caso and ("USER ERROR" in l or l.startswith("ERROR"))]      # as mensagens tortas que o próprio motor recusa ficam escritas no diário, e isso está certo
        if a.caso == "malcriado" and i == a.gente - 1 or a.caso == "dono_malcriado" and i == 0: erros = []
        if not a.mudo: print("\n".join("   " + l for l in txt.splitlines() if l.startswith(NOME[i] + " ")))
        erros = [l for l in erros if "leaked" not in l and "still in use" not in l and "RID" not in l and "Orphan" not in l]
        if a.pronto: erros = [l for l in erros if not ("'tree_exited'" in l and "callable" in l)]      # o motor 4.6.3 empacotado diz isto ao fechar e reabrir uma sala até num projeto vazio; a ligação que sobra é a mesma e segue valendo
        diz(not erros, f"{NOME[i]}: sem erro de script" + ("" if not erros else f" ({len(erros)}: {erros[0][:150]})"))
        D.append(json.load(open(f"{pasta}/{arq}.json")) if os.path.exists(f"{pasta}/{arq}.json") else None)
    foram = 2 if a.caso == "dois_donos" else 1 if a.caso in DONO else 0; ev = lambda i, x: any(x in e[1] for e in (D[i] or {"eventos": []})["eventos"]); fica = a.caso == "dono_para"; vivos = [i for i in range(0 if fica else min(foram, 1), a.gente) if D[i] and not (a.caso in SOME and i == a.gente - 1) and not (a.caso == "dois_donos" and ev(i, "saiu da tomada"))]
    if a.caso in DONO:
        quem = [i for i in range(1, a.gente) if ev(i, "cuido da sala")]; diz(len(quem) == foram, f"assumiu a sala: {', '.join(NOME[i] for i in quem) or 'ninguém'}")
        diz(ev(quem[0], ("saiu" if a.caso in ("fecha", "dono_sala", "dono_fim") else "caiu") + ". Agora a sala é sua") if quem else False, "quem assumiu soube por quê"); diz(all(ev(i, "cuida da sala agora") or i in quem for i in vivos), "os outros souberam quem cuida da sala agora")
        if a.caso == "dono_morre" and quem and D[0]: h = lambda i, x: D[i]["hora"] + next(e[0] for e in D[i]["eventos"] if x in e[1]); q = h(quem[0], "cuido da sala") - h(0, "o jogo fechou"); diz(q < 15, f"a sala ficou {q:.1f} s sem ninguém cuidando dela")
    elif a.caso == "queda": diz(all(ev(i, "Você voltou para a sala") for i in range(1, a.gente)), "os que caíram voltaram para a mesma sala")
    elif a.caso == "pisca": diz(not any(ev(i, "caiu") or ev(i, "virou: ") for i in range(a.gente)), "a rede piscou e ninguém caiu")
    elif a.caso == "reabre": 
        diz(ev(a.gente - 1, "de volta à sala como " + (D[0] or {}).get("eu_era", {}).get(NOME[a.gente - 1], "")), "o jogo que fechou voltou para a sala, com o mesmo piloto"); diz(all((D[i] or {}).get("lugares") == a.gente for i in range(a.gente)), f"e ocupa um lugar só ({[(x or {}).get('lugares') for x in D]})")
    elif a.caso == "versao":
        diz(any("versão" in e[1] for e in (D[-1] or {"eventos": []})["eventos"]), "a versão diferente foi recusada com explicação")
    if "pausa=" in a.todos:      # quem saiu da tela não segura a largada
        i = NOME.index(a.todos.split("pausa=")[1].split(":")[0]); h = lambda j, x: D[j]["hora"] + next(e[0] for e in D[j]["eventos"] if x in e[1]); foi, veio = h(i, "saiu da tela"), h(i, "voltou à tela"); lar = max(D[j]["hora"] + D[j].get("larga", 999) for j in range(a.gente) if j != i)
        diz(ev(i, "o volante é meu"), f"{NOME[i]} recebeu o volante de volta")
        if "tarda=" not in a.todos: diz(lar < veio, f"os outros largaram sem esperar: a largada foi marcada {lar - foi:.1f} s depois que {NOME[i]} saiu da tela, e a volta foi aos {veio - foi:.1f} s")
    if a.caso == "expulso": e = [x[1] for x in (D[-1] or {"eventos": []})["eventos"]]; diz(sum("tirou você" in x for x in e if x.startswith("caiu")) == 3 and sum("tirou você" in x for x in e if x.startswith("de novo")) == 2, "quem foi tirado da sala não entra de novo, e sabe por quê")
    if a.caso == "ocioso": diz(ev(a.gente - 1, "a máquina guia"), "quem largou os comandos foi levado pela máquina até o fim")
    if "conversa" in a.todos: diz(all(x and (len(x["ouvi"]) >= (1 if a.acesso == "todos" else a.gente - 1)) for x in D), f"todos ouviram as frases uns dos outros ({[sum((x or {}).get('ouvi', {}).values()) for x in D]})")
    if "agora" in a.todos: s = [sum(e[1].startswith("sala ") for e in (x or {"eventos": []})["eventos"]) for x in D]; diz(all(ev(i, "a sala voltou sozinha") for i in range(a.gente)) and sum(s) > a.gente, f"os três se acharam e a sala andou sozinha (salas por onde cada um passou: {s})")
    if "pede=" in a.todos: ru = [(x or {}).get("ruas", []) for x in D]; quer = {e[1][6:] for x in D for e in (x or {"eventos": []})["eventos"] if e[1].startswith("pediu ")}; diz(len({json.dumps(r) for r in ru}) == 1 and len(ru[0]) == a.etapas and all(p in a.todos and q for p, q in ru[0]), f"a pista saiu dos pedidos, a mesma para todos ({ru[0]}; pediram {sorted(quer)})")
    if "rua=" in a.todos or "mapa=" in a.todos:
        ru = [(D[i] or {}).get("ruas", []) for i in vivos]; quer = a.todos.split("=")[1].split(",")[0].split("_"); diz(all(ru) and all(r == ru[0] for r in ru) and all(x[0] == "rua" and len(x) > 2 for x in ru[0]), f"a mesma rua, igual em tudo, nos {len(ru)} aparelhos ({[x[2:4] for x in ru[0]] if ru and ru[0] else ru})")
        diz(bool(ru and ru[0]) and all(p in ru[0][0][2].lower() for p in quer[:3]), "e é a rua que foi pedida")
    if "nuvem:" in a.mexe:
        cod = {(D[i] or {}).get("codigo", "") for i in vivos}; era = open(f"{pasta}/codigo.txt").read().strip(); fim = cod.pop() if len(cod) == 1 else ""; diz(len(fim) == 5 and (fim != era if "esquece" in a.mexe else fim == era), f"o código da sala é um só, e {'mudou, porque o serviço a esqueceu' if 'esquece' in a.mexe else 'continua o mesmo'} ({era}, {fim or cod})")
    if a.caso == "menu": av = [x for i in vivos for x in D[i]["avisos"]]; diz(not av, "o caminho pelos botões funcionou do título ao resultado" + (": " + "; ".join(av) if av else ""))
    if a.caso == "dono_malcriado": diz(all(any("rua montada" in e[1] for e in (D[i] or {"eventos": []})["eventos"]) for i in range(1, a.gente)), "os convidados correram, apesar de tudo")
    elif len(D):
        diz(len(vivos) == a.gente - (0 if fica else foram) - (a.caso in SOME) and all(len(D[i]["placares"]) == a.etapas for i in vivos), f"todos viram {a.etapas} placar(es)")
        if vivos and all(D[i]["placares"] for i in vivos):
            for n in range(a.etapas):
                T = [D[i]["placares"][n] for i in vivos if len(D[i]["placares"]) > n]; diz(all(t == T[0] for t in T), f"o placar {n + 1} é o mesmo nos {len(T)} aparelhos"); tm = [q[1] for q in T[0]]
                if a.modo in ("rapida", "copa"): diz(all(x <= y for x, y in zip(tm, tm[1:])), "os tempos crescem do primeiro ao último")
            # o malcriado troca de nome sem parar, então com ele só se comparam os números. Quem vai embora leva a taça consigo: o aparelho que voltou tarde e já achou a sala vazia não conta aqui
            cheia = max(D[i].get("lugares", 0) for i in vivos); tac = [D[i].get("tacas", {}) for i in vivos if D[i].get("lugares", 0) == cheia]; tac = [sorted(t.values()) for t in tac] if "malcriado" in a.caso else tac; so_gente = sum(1 for T in D[vivos[0]]["placares"] if T and T[0][5]); diz(all(t == tac[0] for t in tac) and (foram or a.caso in SOME or a.caso in ("queda", "reabre", "atrasado") or a.gente < 2 or sum(tac[0].values()) == so_gente), f"as taças da sala são as mesmas em todos ({tac[0] or 'nenhuma'})")
            cq = [D[i].get("conquistas", {}) for i in vivos]
            if not foram and not a.mexe and a.caso in ("", "queda") and a.gente > 1: diz(all(q.get("redes") == a.etapas for q in cq) and sum(q.get("vitorias", 0) for q in cq) == so_gente and (a.gente < 8 or all(q.get("cheias") for q in cq)) and (a.caso != "queda" or all(cq[i].get("voltas") for i in range(1, len(cq)))), f"cada corrida contou para as conquistas de quem correu ({[list(q.values()) for q in cq]})")
            if a.modo == "copa": diz(all(D[i]["pontos"] == D[vivos[0]]["pontos"] for i in vivos), "os pontos da copa são os mesmos")
        e, el = [], []
        for n in range(a.etapas): x, y = erro_de_posicao([D[i] for i in vivos], n); e += x; el += y
        e.sort(); lug = sum(el) / len(el) if el else 1
        if e: print(f"        erro de posição: mediana {e[len(e) // 2]:.2f} m, 95% abaixo de {e[int(len(e) * .95)]:.2f} m, 99% de {e[int(len(e) * .99)]:.2f} m, pior {e[-1]:.2f} m; ordem igual em {lug * 100:.0f}% das vezes; saltos {[D[i].get('saltos') for i in vivos]}"); diz(e[len(e) // 2] < .6 * a.folga and e[int(len(e) * .95)] < 3.0 * a.folga, "os karts dos outros andam no lugar certo")
        # quem não parou nem caiu não pode ver kart nenhum pular; quem voltou vê todos irem para o lugar de uma vez, e isso está certo
        parou = {int(m.split(":")[0]) for m in a.mexe.split(";") if m[:1].isdigit()} | {NOME.index(x.split("=")[1].split(":")[0]) for x in a.todos.split(",") if x.startswith(("pausa=", "congela="))} | ({a.gente - 1} if a.caso == "reabre" else set())
        pu = {nome(i): sum(pulos(D[i], n) for n in range(a.etapas)) for i in vivos if i not in parou}
        if pu and not a.apaga and "malcriado" not in a.caso: diz(not any(pu.values()), f"nenhum kart pulou na tela de quem ficou ({pu})")
        if (a.caso in ("queda", "reabre", "pisca") or "pausa=" in a.todos) and vivos and D[vivos[0]]["placares"]: diz(sum(q[5] for q in D[vivos[0]]["placares"][0]) == a.gente, "no placar, quem voltou é gente de novo")
        md = [D[i].get("medida", "") for i in vivos]
        if md and md[0]: print(f"        medidor de {nome(vivos[0])}: {md[0]}" + (f"\n        medidor de {nome(vivos[-1])}: {md[-1]}" if len(md) > 1 else ""))
        for i in vivos:
            f = D[i].get("filas", {})
            if f: print(f"        fila (metade do tempo e 95%, em ms) e notícias por segundo (média) de quem {nome(i)} atende: " + "; ".join(f"{w} {sorted(x)[len(x) // 2]:.0f} e {sorted(x)[int(len(x) * .95)]:.0f}, {sum(y) / len(y):.0f}/s" for w, (x, y) in f.items()))
        if a.ritmo: f = D[vivos[0]].get("filas", {}); m = {w: sum(y) / len(y) for w, (x, y) in f.items() if y}; diz(bool(m) and min(m.values()) >= a.ritmo, f"o ritmo não fica no chão por causa da perda (notícias por segundo, em média: {({w: round(v) for w, v in m.items()})})")
        if a.caso == "" and a.gente > 1 and not a.mexe and not a.todos: diz(all(" ms" in m and "?" not in m for m in md), "o medidor da rede fala em todos os aparelhos")
    if len(gasto) > 12:      # quanto da franquia de cada um a corrida gasta
        for i, x in enumerate(aps):
            v = sorted(((b[1][i][0] - c[1][i][0] + b[1][i][1] - c[1][i][1]) / (b[0] - c[0]) / 1024, (b[1][i][0] - c[1][i][0]) / (b[0] - c[0]) / 1024) for c, b in zip(gasto, gasto[1:]) if b[1][i][0] >= c[1][i][0])[-10:]
            if v: print(f"        {nome(i)} ({cs[i]}): {sum(q[0] for q in v) / len(v):.1f} KB/s na corrida, {sum(q[1] for q in v) / len(v):.1f} subindo; {sum(q[0] for q in v) / len(v) * 180 / 1024:.1f} MB em três minutos")
    if pr:      # os dez segundos mais cheios são a corrida; o resto é sala e carga
        g = sorted(pr.seg.values(), key=sum)[-10:]; n = max(1, a.gente - 1); m = [sum(x[i] for x in g) / len(g) / 1024 for i in (0, 1)]; print(f"        tráfego na corrida: o dono manda {m[0]:.1f} KB/s e recebe {m[1]:.1f} KB/s; por convidado, {m[0] / n:.1f} descendo e {m[1] / n:.1f} subindo")
    print("REDE:", "PASSOU" if ruim == 0 else f"FALHOU ({ruim})", f"em {time.time() - t0:.0f} s; diários em {pasta}"); sys.exit(ruim > 0)
asyncio.run(main())
