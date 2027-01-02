# Conquistas nas lojas

O jogo tem uma lista só de conquistas, em `scripts/conquistas.gd`. Ela funciona sem internet e em qualquer aparelho. O arquivo `scripts/lojas.gd` repassa cada conquista à loja, quando o componente dela está no pacote. Sem componente, o jogo segue igual.

Os códigos de cada loja ficam em `dados/conquistas_lojas.json`. Código vazio quer dizer que aquela conquista ainda não foi ligada naquela loja, e nada é enviado.

| Loja | Componente | O que cadastrar | O que escrever no arquivo |
|---|---|---|---|
| Steam | [GodotSteam](https://godotsteam.com) para Godot 4 | Em Steamworks, Conquistas: o nome da API de cada uma | Já preenchido com o nome em maiúsculas (`PRIMEIRA_VITORIA`); cadastre igual ou troque aqui |
| Game Center | [godot-ios-plugins, gamecenter](https://github.com/godot-sdk-integrations/godot-ios-plugins) | Em App Store Connect, Game Center: o Achievement ID | Já preenchido com `frevokart.primeira_vitoria`; cadastre igual ou troque aqui |
| Play Games | [godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services) 3 | No Play Console, Serviços de jogos: a conquista | O código que o Play Console gera, do tipo `CgkI...` |

## Passo a passo

1. Abra a conta de desenvolvedor da loja e crie o jogo nela.
2. Cadastre as 45 conquistas com o nome e o texto de `scripts/conquistas.gd`. As marcadas como secretas (último valor `true`) entram como ocultas.
3. No Play Games, as que pedem **cinco ou mais** são do tipo incremental, com o mesmo número de etapas. As outras são comuns.
4. Instale o componente na pasta `addons/` (Steam e Android) ou `ios/plugins/` (iPhone) e ligue-o na exportação.
5. Escreva os códigos em `dados/conquistas_lojas.json`.
6. Exporte. Ao abrir, o jogo entra na loja sozinho e manda de novo tudo o que a pessoa já tinha feito.

No Mac, o componente do Game Center acima não serve: ele é só para iPhone e iPad. Para o Mac da App Store será preciso um componente próprio, ligado em `Lojas.inicia()` com o mesmo contrato.

## Conteúdo feito com IA: o que declarar

Parte do que vai no jogo foi feita com IA durante o desenvolvimento. Nada é gerado com o jogo rodando.

- **Vozes:** sintéticas, da ElevenLabs, geradas em plano pago.
- **Quackbo:** modelo 3D feito em Gemini Nano Banana e Hyper3D.
- **Ruas, personagens, músicas e textos:** saem de código escrito com um assistente de IA.

| Loja | O que ela pede (consulta em 01/01/2027) |
|---|---|
| Steam | No [questionário de conteúdo](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), marque o uso de IA **pré-gerado** e descreva os três itens acima. Arte, som e texto entram na conta. Não marque o gerado ao vivo |
| Google Play | A [política de conteúdo gerado por IA](https://support.google.com/googleplay/android-developer/answer/14094294) trata de aplicativos que geram conteúdo enquanto rodam, e este não gera. Para imagens e vídeos da página da loja feitos com IA existe uma [declaração à parte](https://support.google.com/googleplay/android-developer/answer/17262077) no Play Console |

Texto que dá para colar na Steam: "As vozes do jogo são sintéticas, criadas com a ElevenLabs durante o desenvolvimento. O modelo 3D do Quackbo foi feito com ferramentas de IA. Ruas, personagens, músicas e textos saem de código escrito com assistência de IA. Nada é gerado enquanto se joga."

As regras mudam. Releia as páginas no dia de publicar.

## Teste

`godot --headless --fixed-fps 60 res://testes/conquistas.tscn` confere a lista, os códigos e o que seria enviado a cada loja, com componentes de mentira. Falar com as lojas de verdade depende das contas e ainda não foi testado.
