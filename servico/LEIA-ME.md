# O serviço de salas

É ele que deixa pessoas em casas diferentes jogarem juntas digitando cinco letras. Ele dá um código a cada sala, apresenta os aparelhos uns aos outros e sai do caminho: a corrida vai direto de um aparelho ao outro.

Com ele aparecem no jogo **Jogar agora** (um toque e a pessoa corre com quem estiver procurando), **Entrar com código** com cinco letras e a lista de salas abertas a qualquer pessoa.

Há três jeitos de jogar pela internet. Dá para trocar de um para outro quando quiser.

| Jeito | O que precisa | Serve para |
|---|---|---|
| Publicar na Cloudflare | Uma conta grátis e uns dez minutos, uma vez só | Todo mundo que tiver o jogo, a qualquer hora |
| Na sua máquina, com um comando | O Node e o cloudflared instalados | Uma noite de jogo com os amigos |
| Sem serviço nenhum | O roteador de quem abre a sala aceitar abrir uma porta (UPnP) | Salas por código de dez letras, sem **Jogar agora** e sem lista |

O terceiro o jogo tenta sozinho quando não há serviço: não há nada a fazer aqui.

## Publicar de graça na Cloudflare

Não precisa programar. Precisa de uma conta na [Cloudflare](https://dash.cloudflare.com/sign-up) e da sua conta no GitHub.

1. Aperte o botão. Ele pede para entrar nas duas contas, guarda uma cópia desta pasta no seu GitHub e publica. Não é preciso mudar nada nos campos.

   [![Publicar na Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/romiounirou/frevo-kart/tree/main/servico)

2. No fim aparece um endereço como `https://frevo-kart.ALGUMA-COISA.workers.dev`. O meio dele é o nome que você escolhe para a conta, e todo mundo vai ver: prefira o nome do jogo ao seu.
3. Abra o endereço no navegador. Tem de aparecer `"jogo":"frevokart"`.
4. Conte ao jogo. No repositório, edite `servico/endereco.json` e deixe assim:

   ```json
   {"servico": "https://frevo-kart.ALGUMA-COISA.workers.dev"}
   ```

   Todas as cópias do jogo leem este arquivo quando alguém abre **Jogar em rede**. Ninguém precisa baixar uma versão nova. O GitHub demora uns cinco minutos para mostrar a mudança.

Para experimentar antes num aparelho só: **Jogar em rede › Conferir a internet › Trocar o serviço**.

Quem prefere a linha de comando, com o Node 22.19 ou mais novo:

```bash
cd servico && npm install && npx wrangler login && npx wrangler deploy
```

### O desvio, para as redes difíceis

Em algumas redes (parte do 4G, escola, hotel, empresa) os aparelhos não conseguem se falar direto. Sem mais nada, os dados pegam carona no próprio serviço: funciona, mas demora mais e gasta a cota diária. Com um repassador (TURN), eles fazem um desvio curto.

Vale esperar para ver se alguém precisa. O repassador da Cloudflare tem 1.000 GB por mês de graça e cobra US$ 0,05 por GB depois disso, pode pedir cartão, e **não tem teto de gasto**: a Cloudflare avisa por e-mail quando a conta sobe (**Budget alerts**), mas não corta sozinha. Para parar, apague a chave no painel.

1. No painel da Cloudflare, abra **Realtime › TURN Server** e crie uma chave. Copie os dois valores na hora: o segredo só aparece uma vez.
2. Em **Workers & Pages › frevo-kart › Settings › Variables and Secrets**, aperte **Add** e crie dois segredos (tipo **Secret**):
   - `TURN_CHAVE_ID`: o número da chave;
   - `TURN_CHAVE`: o segredo.
3. Aperte **Deploy**. No jogo, **Conferir a internet** passa a mostrar que o desvio existe.

Essas duas chaves nunca entram no repositório.

## Na sua própria máquina

Precisa do [Node](https://nodejs.org) 20 ou mais novo e do [cloudflared](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/), que dá um endereço na internet sem conta e sem mexer no roteador. Depois é um comando só:

```bash
node servico/em_casa.mjs --tunel
```

Ele escreve um endereço `https://….trycloudflare.com` (no Mac e no Windows, já copiado). No jogo, abra **Jogar em rede › Conferir a internet › Trocar o serviço** e cole. Pronto: abra uma sala e mande o convite. O endereço vai dentro dele, e quem recebe só precisa colar.

O endereço muda a cada vez e vale enquanto a janela estiver aberta. A Cloudflare avisa que esses endereços são para testes. Se o serviço cair no meio de uma corrida, quem já está ligado direto continua correndo.

**Sem o cloudflared**, com portas abertas no roteador: abra a TCP 8787 e a UDP 3478 para esta máquina, rode `node servico/em_casa.mjs` e use `http://SEU-IP:8787`. Só funciona se o provedor der um endereço que se alcance de fora; muitos dividem um entre várias casas. Neste caso a conversa com o serviço anda aberta pela rede. Para fechar, aponte `CERTIFICADO` e `CHAVE` para os dois arquivos de um certificado, e o endereço passa a ser `https://`.

Neste jeito, com endereço que não muda, a máquina pode até reiniciar no meio da noite: as salas abertas ficam anotadas em `servico/.salas-8787.json`, e os códigos continuam valendo por quinze minutos.

**Quanto ele pesa.** Medido: 25 salas cheias ao mesmo tempo, com as 200 pessoas de carona, ocuparam 15% de um núcleo e 84 MB de memória. O limite é a internet de quem hospeda: cada sala cheia de carona pede até 1,2 Mbps de subida. Sem ninguém de carona, quase nada passa por ele.

Quem tiver um coturn pode usá-lo como desvio: `TURN_URLS=turn:endereco:3478?transport=udp TURN_SEGREDO=... node servico/em_casa.mjs`.

## Quanto cabe no plano grátis

São 100 mil pedidos por dia. A conta recomeça às 21h do Recife. Vinte recados que chegam ao serviço contam como um pedido.

| O que gasta | Quanto | Dá para |
|---|---|---|
| Abrir a sala e entrar nela | Um pedido por pessoa | Milhares de salas por dia |
| Sala cheia, conversa direta ou pelo desvio | Uns 75 pedidos por hora | Mais de mil horas de sala por dia |
| Carona no serviço | Uns 3 mil pedidos por hora de corrida para cada aparelho na carona, e outros 3 mil para quem cuida da sala | Umas 16 horas de corrida por dia com uma pessoa na carona, ou 11 com duas |

Passou da cota, o serviço para de dar códigos até a conta recomeçar. **Não há cobrança**, e as corridas que já vão direto não param.

Qualquer pessoa de má vontade pode gastar a cota de um dia de propósito, em uns 17 minutos. Se um dia acontecer, a defesa é pôr o serviço num domínio seu, com uma regra de limite por endereço no painel da Cloudflare.

## O que o serviço enxerga

- **Não guarda** nome, endereço nem histórico. De cada sala aberta ficam só o código, as chaves dela e, se for aberta a todos, o que aparece na lista. Quando a sala fecha, tudo se apaga.
- Ele vê de que endereço cada aparelho liga, usa isso só para conter exageros e mostra esse endereço só ao próprio aparelho.
- Os aparelhos trocam por ele os endereços de que precisam para se achar. Quem entra numa sala recebe o endereço de quem a abriu, e isso vale também para as abertas a qualquer pessoa.
- A lista de salas abertas mostra o piloto, o modo, a pista e quantas pessoas há. Nunca o nome digitado.
- Na corrida, os pacotes vão cifrados de um aparelho ao outro. A chave de cada par passa pelo serviço: protege de estranhos no caminho, não de quem mantém o serviço.
- Com o desvio ligado, qualquer pessoa que abra uma sala recebe uma senha dele, que vale três horas.

## Conferir

```bash
node servico/teste.mjs                                   # sobe o serviço aqui mesmo e testa
node servico/teste.mjs https://frevo-kart.….workers.dev  # testa o que está publicado
python3 testes/casas.py                                  # os roteadores de mentira (Linux, como root)
python3 testes/rede.py --internet                        # corridas inteiras pela internet de mentira
```
