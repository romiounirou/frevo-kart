# Frevo Kart: guia para quem mexe no projeto

Corrida de kart em Godot 4.6 (Forward+, Vulkan) pelas ruas reais do Recife e de Olinda. Textos do jogo, do repositório e das respostas em português do Brasil. Visão geral, comandos e tabelas: `LEIA-ME.md`.

## Regras da direção do jogo
- **Livro de arte:** mudou algo que se vê ou se sente? Antes do commit, rode `livro/atualiza.sh "título curto" "o que mudou e por quê"` (aceita imagens no fim) e inclua `livro/` no commit. Só entra o que aconteceu de verdade.
- **O Quackbo não muda.** Ele vem de `tools/fontes/quackbo.glb` e é a régua de qualidade dos outros pilotos.
- **Amandinha** é bailarina, ruiva e de olhos castanhos. **Mel Cabrita** é uma maltês branca de pelo comprido. A **capivara** é fofinha. **MC Passinho** dança brega funk; **Zé do Governo** veste a camisa do governo, com o nome e a bandeira de Pernambuco e sem logotipo de gestão. Fotos enviadas pelo autor servem só de referência e não entram no repositório nem no livro.
- **Carreira** (`scripts/carreira.gd`): oito pilotos ficam sempre abertos (Passista, Amandinha, Mel, MC Passinho, Zé do Governo, Boneco, Caranguejo e Papangu); os outros dez e o mundo aberto (duelo do capítulo 7, `CAP_LIVRE`) se conquistam nos duelos. Peça nova precisa de modelo em `tools/pecas.py`, miniatura em `texturas/pecas` e um jeito de ser liberada.
- **Narração:** todas as vozes são da ElevenLabs e estão anotadas em `dados/voz.json`: o narrador e o elenco (Passista, menino, La Ursa, coro e as três vozes das frases rápidas). Fala nova: acrescente em `tools/09_narracao.py`, dê o jeito dela em `TONS`, gere e confira por reconhecimento de fala. As vozes prontas do serviço dizem "djia" e fecham o E de Recife; as criadas para o jogo, não. Som gerado no plano grátis não entra no repositório nem nos pacotes: a licença dele não permite uso comercial. A chave fica fora do repositório e do jogo, que só leva os sons prontos. Sem `dados/voz.json`, as ferramentas narram com o Kokoro e o sotaque de `tools/sotaque.py`.
- Shopping, loja e empresa não levam nome real.
- **La Ursa** segue a foto de referência do autor: máscara de papel machê, olhos caídos e separados, bocarra, corpo felpudo.
- Ruas, prédios e marcos o mais fiéis possível. O que for estimado deve ser dito como estimativa.
- Interface no estilo atual (placas inclinadas, `scripts/des.gd`). A seleção de pistas segue a do Titã Clash.
- Mãos no volante enquanto dirige; só largam na comemoração, na tacada e nas manobras. O taco fica na mão do Tung Tung Tung Sahur. Sol sem ofuscar a pista.
- Nada de personagens, nomes ou desenhos da Nintendo. Nenhum dado pessoal do autor no jogo, nos textos ou nos commits.

- **Nada pode ficar no caminho dos karts.** Depois de gerar qualquer pista, `python3 tools/confere_rua.py` tem de dizer LIVRE em todas.
- **Nada pode flutuar.** Depois de gerar qualquer pista, `python3 tools/confere_soltos.py pista` tem de dizer NENHUM.
- **Mundo aberto** (`scripts/mundo.gd`, `tools/livre.py`): regenerou `treze_maio` ou `recife_antigo`? Rode `python3 tools/linha.py treze_maio recife_antigo` e `python3 tools/livre_vivo.py` (calçadas, rodas, rampas e barracas), importe (os dois `livre_*.glb` ficam sem níveis de detalhe no `.import`) e passe os testes `livre` e `vivo`. Quem anda, dança e corre racha está em `scripts/mundo_vivo.gd`, `rotas.gd` e `vida.gd`; o mapa, em `mapa_grande.gd`.
- **Conquista nova** entra em `Conquistas.LISTA`, em `dados/conquistas_lojas.json` (três lojas) e precisa de alguém que a conte. Teste: `conquistas`.
- **Abertura** (`scripts/abertura.gd`): o som manda no tempo. Mudou um tempo? Só em `tools/12_abertura.py`. Fotos por instante: `testes/abertura.tscn -- --em=3,13`. Vídeo: `tools/filme_abertura.sh saida.mp4`.
- **Novo Cais** é o projeto pronto, com uma única torre em obras. No **cemitério**, nada de plateia, ambulante, letreiro ou nome em túmulo.

## Corra na sua rua
- **Peças:** `scripts/cidade.gd` lê `dados/cidade.bin` e procura por nome; `tracado.gd` acha a volta ou, na rua sem saída, a corrida de ponta a ponta; `obra.gd` ergue relevo, rua, casas e monumentos em outras linhas de execução; `quarteirao.gd` cuida das beiras; `tela_rua.gd` e `mapa_cidade.gd` são o mapa.
- **A mesma rua em todos os aparelhos:** pela rede só vão os números das esquinas. Sorteio, só a partir do número da casa ou da quadra; o que sai de várias linhas de execução se junta em ordem fixa, nunca na de chegada. Mudou a rua que sai? Some um em `Rede.PROTOCOLO`.
- **Monumentos** (`tools/15_marcos.py`): saem das pistas prontas. Refez um marco numa pista? Rode, importe e fotografe: `testes/rua.tscn -- --nomes="rua da aurora" --s=marcos --saida=pasta`. Nenhum pode passar por cima da rua: o teste `rua` confere.
- **Relevo:** sai de satélite e está acertado em Olinda pelas alturas da pista Ladeira da Sé. Mexeu nele? Confira a inclinação com o teste `rua` nas ladeiras conhecidas (Sé, Misericórdia, Alto José do Pinho).
- **Testes:** `cidade`, `rua`, `mapa` e, para todas as ruas da busca, `testes/todas_ruas.gd` em quatro partes (comandos no arquivo).

## Jogo em rede
- **Peças:** `scripts/rede.gd` é a sala; `corrida_rede.gd`, a corrida; `tomada.gd`, o fio (ENet, em outra linha de execução). Cada aparelho manda só nos seus karts; quem cuida da sala é o juiz da ordem, dos tempos e do placar.
- `k.humano` é quem joga neste aparelho; `k.pessoa` é gente em qualquer aparelho; `k.remoto` mora em outro.
- Item, arma ou efeito novo entra **no fim** das listas de `corrida_rede.gd` (`ITENS`, `ARMAS`, `TEMPOS`), e frase nova no fim de `Rede.FALAS`. O que acontece uma vez só vira um fato (`diz([...])` de um lado, `fato()` do outro). Mudou o formato de alguma mensagem? Some um em `Rede.PROTOCOLO`.
- **Nada do que chega da rede é usado sem conferência:** `Crivo`, `Rede._confere*()`, `CorridaRede.vale()` e `pode()`. Comparar tipos diferentes interrompe a função no meio, e procurar um número numa lista de textos faz o motor reclamar.
- **Ritmo:** os retratos dos karts saem trinta vezes por segundo, menos para quem está longe (`PERTO`) e quando a rede de alguém faz fila (`_regula()`, em `corrida_rede.gd`). O que é grande vai espremido (`Crivo.espreme`): uma lista inteira para oito pessoas enche uma linha fraca por um segundo.
- **Diário da ligação** (`scripts/diario.gd`): nenhum nome, código de sala ou endereço entra nele.
- Tudo o que tem entrega garantida vai no mesmo canal, na ordem em que saiu. Uma mensagem de corrida leva o número dela, e a de corrida passada é descartada.
- **Quem sai da tela antes da largada** fica `ausente` na ficha: não conta em `todos_prontos()`, entra na grade como quem caiu (a máquina guia) e recebe a rua quando volta (`_ficou`, `_saiu_ou_voltou()`). Correndo, o silêncio basta. Quem volta com a rua ainda montando só recebe o kart quando avisa que ela apareceu (`_carreguei()`): entregar antes faz o kart pular para a largada na tela dos outros. O lugar deste aparelho na grade é `Rede.meu_kart`; o campo `dono` muda quando a sala muda de mãos.
- **Internet:** `tunel.gd` leva os pacotes cifrados por um de três caminhos (direto, desvio, carona); `stun.gd`, `turno.gd` e `porteiro.gd` (UPnP e o código de dez letras) acham o caminho; `posto.gd` fala com o serviço de `servico/`; `carteiro.gd` envia sem segurar a tela; `sonda.gd` testa a conexão da casa. O túnel guarda o que é garantido até o recibo chegar e o manda de novo assim que o caminho responde (`_guarda()`, `_repete()`): por isso ele lê os cabeçalhos do ENet. `resgate.gd` junta de novo quem se perdeu e escolhe quem passa a cuidar da sala.
- O endereço do serviço está em `servico/endereco.json`, lido na hora. O convite também o leva. Sem serviço, o jogo pede ao roteador que abra uma porta, e **sempre pergunta antes**.
- **Sala aberta a qualquer pessoa** (`Rede.publica()`): sem nomes digitados, só frases prontas (`sons/falas`, geradas por `tools/09_narracao.py --rapidas`), e a sala anda sozinha.
- Mudou `servico/`? `node servico/teste.mjs` e o mesmo teste contra `npx wrangler dev --local`. O que muda ali muda para todas as versões já instaladas.
- **Testes:** `python3 testes/linhas.py` e `testes/compila.tscn` a cada edição. Mexeu em corrida, kart, item ou placar? `python3 testes/rede.py --tudo` (onze minutos) e `testes/telas_rede.tscn`. Mexeu no fio? Também `testes/rede.py --internet` (quinze), `testes/casas.py` (sem nada, os 81 pares; com `--caso`, `muda`, `muda_dono`, `upnp`, `turno_cai`, `pisca`, `tls`, `endereco` e `entupido`), `testes/lixo.gd` e `testes/fio.gd`. Mexeu na sala ou no resgate? `testes/maratona.py --varia` e de novo com `--carga`. Cada caso novo entra em `TUDO` ou em `LONGE`, com o que tem de ser verdade no fim. Fotos do painel: `testes/rede.py --fotos pasta --so espera,assiste`.
- Mexeu em `tomada.gd` ou em algo que roda em outra linha de execução? Repita a bateria no motor empacotado: `tools/pacote_teste.sh pasta` e `testes/rede.py --tudo --pronto pasta`. Nunca corte um aparelho com `peer_disconnect_now()` ou `reset()`: o jogo empacotado fecha sozinho. Use `Tomada._corta()`.
- O que já funciona, quanto custa e o que falta provar na rua: `docs/online.md`.

## Como trabalhar
- **Uma pista desenhada por vez.** Sem placa de vídeo, cada uma gasta de 8 a 10 GB de memória. Menus e vitrine são leves, e testes sem tela podem rodar juntos.
- Script com `class_name` novo, modelo ou textura nova: `godot --headless --import` antes de rodar.
- Os nós dos karts têm nome fixo (`piloto`, `cabeca`, `braco_e/d`, `ante_e/d`, `mao_e/d`, `volante`): `scripts/kart.gd` e `scripts/gesto.gd` animam por eles. O taco do Sahur faz parte de `mao_d`.
- Mudou um `tools/*.py`? Gere de novo e faça commit dos dois.
- **Teste do aparelho** (`scripts/teste_aparelho.gd`, em Opções, Vídeo): corre um trecho em cada qualidade, mede e escolhe. Teste: `aparelho`.
- Calor no celular: `Jogo.teto()` decide os quadros, `Jogo.ajusta_calor()` os degraus e `corrida.esfria()` a imagem. Efeito novo no celular tem de passar por eles. Teste: `controles.tscn -- --toque --so_calor`; custo: `desempenho.tscn -- --movel --compara`.
- **Ícone:** `testes/icone.tscn` fotografa o kart e o pneu, e `tools/icone.py` monta tudo e escreve `icone.png` e `icones/` (Android em três camadas, Mac, lojas). Nunca edite esses arquivos à mão. Trocar o ícone não muda `config/version`: aparelhos com versões diferentes não entram na mesma sala.
- Android usa o renderizador Mobile: shader ou luz nova tem de ser vista também com `--rendering-method mobile`. A chave de assinatura (`*.keystore`, `*.senha`) nunca entra no repositório. Aqui, sem placa de vídeo, ponha `GALLIVM_PERF=nopt` antes do comando: sem isso o desenhista de mentira perde a luz do sol em alguns materiais.
- **Nada de granulado:** sem grão de filme e sem amostra sorteada por ponto em borrão ou sombra. A sombra sai da tabela `SOMBRA`/`SOMBRA_CEL` (`scripts/jogo.gd`). Textura nova: `python3 tools/confere_texturas.py`. Comparação: `testes/granulado.tscn` e `testes/granulado.py`.
- **Shaders prontos:** o pacote só leva prontos os que estão em `materiais/codigo/`. Material de outro jeito ou shader novo? Rode os dois passos de `testes/materiais.tscn` (comandos no arquivo). Prova: `tools/simula_celular.sh pasta` e `testes/shaders_prontos.py pasta`. Exportar pede desenhista de verdade (`xvfb-run` com Vulkan), nunca `--headless`. Os que só o celular usa se chamam `cel_*`. O Mac não leva shaders prontos: `Jogo.monta_shaders()` os monta na primeira vez, e `GODOT_MTL_SHADER_LOAD_STRATEGY=lazy`, no `Info.plist` (`export_presets.cfg`), faz o motor compilar só os usados.
- **Impasses do motor:** `Jogo._acorda_motor()` vem antes da primeira rua, e o jogo só fecha por `Jogo.sai()`, nunca por `get_tree().quit()`. Material de partícula só vai para o nó depois de pronto. Testes: `testes/saida.py` e `testes/laco.tscn`. Teste sem tela que cai com saída 134 logo no começo, com a pilha dentro de `AudioServer`, é uma corrida do próprio motor: ele apaga o volume antigo de um som dois quadros depois da troca, e sem tela dois quadros duram menos que uma pausa da linha do som. Repita o teste; no jogo desenhado, dois quadros são dezenas de milissegundos, e o encontro é muito improvável.
- **Painel e telas:** nada de `draw_circle`, `draw_arc` ou `draw_polygon` em algo refeito a cada quadro; use `Des.disco`, `anel`, `tri` e `leque`. O painel é feito de partes, e cada uma só se redesenha quando muda. A fonte dos títulos é um campo de distância já desenhado: letra que ainda não existe no jogo entra em `preload`, em `fontes/titulo.ttf.import`.
- **Pista importada:** `tools/importa_pista.gd` separa dos prédios os frisos, grades e letreiros (`miudo_*`, `medio_*`, `letra_*`), e `pista.gd _alcances()` decide de que distância somem. Quanto pesa cada família: `desempenho.tscn -- --grupos --movel --toque --q=0`. Quanto custa o script: `--passo`.
- Arquivos do repositório com menos de 100 MB. Pacotes prontos ficam fora dele, em `../entrega/`.

## Refazer pilotos
```bash
python3 tools/03_modelos.py ursa sahur --rascunho
```
Sem `--rascunho` sai a versão final. Precisa de `scikit-image` e `meshoptimizer`. Meta de 70 a 150 mil triângulos por kart; o número sai na tela. Depois: importar, olhar de perto (`testes/vitrine.tscn`), refazer os retratos (`testes/retratos.tscn`) e, se aparecer, o postal da pista.

## Antes de entregar
1. `interface`, `carreira`, `placar` e `especiais` (têm de dizer PASSOU), `jogador`, `derrapagem` e `volta` em cada pista alterada. Comandos em `LEIA-ME.md`. Antes de mandar um pacote, os mesmos também no motor empacotado (`tools/pacote_teste.sh`).
2. Olhe as imagens. Teste verde não diz se está bonito.
3. Mudou controle, item, modo, pista ou opção? Atualize `LEIA-ME.md` e a página Ajuda (`scripts/menu.gd`).
