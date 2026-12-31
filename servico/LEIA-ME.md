# O serviço de códigos

É ele que deixa pessoas em casas diferentes jogarem juntas digitando cinco letras. Ele dá um código a cada sala, apresenta os aparelhos uns aos outros e sai do caminho: a corrida vai direto de um aparelho ao outro.

Sem ele o jogo funciona do mesmo jeito na rede local. Com ele, aparecem **Entrar com código** e a lista de salas abertas.

Ele não guarda nome, endereço nem histórico de ninguém. Quando a sala fecha, tudo se apaga.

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

O da Cloudflare tem 1.000 GB por mês de graça e cobra US$ 0,05 por GB depois disso. Pode pedir cartão.

1. No painel da Cloudflare, abra **Realtime › TURN Server** e crie uma chave. Copie os dois valores na hora: o segredo só aparece uma vez.
2. Em **Workers & Pages › frevo-kart › Settings › Variables and Secrets**, aperte **Add** e crie dois segredos (tipo **Secret**):
   - `TURN_CHAVE_ID`: o número da chave;
   - `TURN_CHAVE`: o segredo.
3. Aperte **Deploy**. No jogo, **Conferir a internet** passa a mostrar que o desvio existe.

Essas duas chaves nunca entram no repositório.

## Na sua própria máquina

Precisa só do [Node](https://nodejs.org) 20 ou mais novo, sem instalar mais nada:

```bash
node servico/em_casa.mjs
```

Falta o mundo alcançar esta máquina. Há dois jeitos.

**Com um túnel, sem mexer no roteador.** Instale o [cloudflared](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/) e, em outra janela:

```bash
cloudflared tunnel --url http://localhost:8787
```

Ele mostra um endereço `https://….trycloudflare.com`. É esse que vai em **Trocar o serviço** ou no `endereco.json`. Não precisa de conta. Serve para jogar com os amigos: o endereço muda a cada vez que o túnel é aberto, e a Cloudflare avisa que é para testes.

**Com portas abertas no roteador.** Abra a TCP 8787 e a UDP 3478 para esta máquina e use `http://SEU-IP:8787`. Só funciona se o provedor der um endereço que se alcance de fora; muitos dividem um entre várias casas.

A sala vive enquanto a máquina estiver ligada. Se o serviço cair no meio de uma corrida, quem já está ligado direto continua correndo.

Quem tiver um coturn pode usá-lo como desvio: `TURN_URLS=turn:endereco:3478?transport=udp TURN_SEGREDO=... node servico/em_casa.mjs`.

## Quanto cabe no plano grátis

Conta minha, com os limites publicados pela Cloudflare em dezembro de 2026 (100 mil pedidos por dia).

| O que gasta | Quanto | Dá para |
|---|---|---|
| Abrir a sala e entrar nela | Um pedido por pessoa | Milhares de salas por dia |
| Sala cheia, conversa direta ou pelo desvio | Uns 75 pedidos por hora | Mais de mil horas de sala por dia |
| Convidado de carona no serviço | Uns 6 mil pedidos por hora | Umas 15 horas de convidado por dia |

Passou da cota, o serviço para de dar códigos até o dia virar. As corridas que já vão direto não param.

## Conferir

```bash
node servico/teste.mjs                                   # sobe o serviço aqui mesmo e testa
node servico/teste.mjs https://frevo-kart.….workers.dev  # testa o que está publicado
python3 testes/casas.py                                  # os roteadores de mentira (Linux, como root)
python3 testes/rede.py --internet                        # corridas inteiras pela internet de mentira
```
