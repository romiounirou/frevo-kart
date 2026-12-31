# Frevo Kart: guia para quem mexe no projeto

Corrida de kart em Godot 4.6 (Forward+, Vulkan) pelas ruas reais do Recife e de Olinda. Textos do jogo, do repositório e das respostas em português do Brasil. Visão geral, comandos e tabelas: `LEIA-ME.md`.

## Regras da direção do jogo
- **Livro de arte:** mudou algo que se vê ou se sente? Antes do commit, rode `livro/atualiza.sh "título curto" "o que mudou e por quê"` (aceita imagens no fim) e inclua `livro/` no commit. Só entra o que aconteceu de verdade.
- **O Quackbo não muda.** Ele vem de `tools/fontes/quackbo.glb` e é a régua de qualidade dos outros pilotos.
- **Amandinha** é bailarina, ruiva e de olhos castanhos. **Mel Cabrita** é uma maltês branca de pelo comprido. A **capivara** é fofinha. **MC Passinho** dança brega funk; **Zé do Governo** veste a camisa do governo, com o nome e a bandeira de Pernambuco e sem logotipo de gestão. Fotos enviadas pelo autor servem só de referência e não entram no repositório nem no livro.
- **Carreira** (`scripts/carreira.gd`): oito pilotos ficam sempre abertos (Passista, Amandinha, Mel, MC Passinho, Zé do Governo, Boneco, Caranguejo e Papangu); os outros dez e o mundo aberto (duelo do capítulo 7, `CAP_LIVRE`) se conquistam nos duelos. Peça nova precisa de modelo em `tools/pecas.py`, miniatura em `texturas/pecas` e um jeito de ser liberada.
- Shopping, loja e empresa não levam nome real.
- **La Ursa** segue a foto de referência do autor: máscara de papel machê, olhos caídos e separados, bocarra, corpo felpudo.
- Ruas, prédios e marcos o mais fiéis possível. O que for estimado deve ser dito como estimativa.
- Interface no estilo atual (placas inclinadas, `scripts/des.gd`). A seleção de pistas segue a do Titã Clash.
- Mãos no volante enquanto dirige; só largam na comemoração, na tacada e nas manobras. O taco fica na mão do Tung Tung Tung Sahur. Sol sem ofuscar a pista.
- Nada de personagens, nomes ou desenhos da Nintendo. Nenhum dado pessoal do autor no jogo, nos textos ou nos commits.

- **Nada pode ficar no caminho dos karts.** Depois de gerar qualquer pista, `python3 tools/confere_rua.py` tem de dizer LIVRE em todas.
- **Mundo aberto** (`scripts/mundo.gd`, `tools/livre.py`): regenerou `treze_maio` ou `recife_antigo`? Rode `python3 tools/linha.py treze_maio recife_antigo` e `python3 tools/livre_vivo.py` (calçadas, rodas, rampas e barracas), importe (os dois `livre_*.glb` ficam sem níveis de detalhe no `.import`) e passe os testes `livre` e `vivo`. Quem anda, dança e corre racha está em `scripts/mundo_vivo.gd`, `rotas.gd` e `vida.gd`; o mapa, em `mapa_grande.gd`.
- **Conquista nova** entra em `Conquistas.LISTA`, em `dados/conquistas_lojas.json` (três lojas) e precisa de alguém que a conte. Teste: `conquistas`.
- **Abertura** (`scripts/abertura.gd`): o som manda no tempo. Mudou um tempo? Só em `tools/12_abertura.py`. Fotos por instante: `testes/abertura.tscn -- --em=3,13`. Vídeo: `tools/filme_abertura.sh saida.mp4`.
- **Novo Cais** é o projeto pronto, com uma única torre em obras. No **cemitério**, nada de plateia, ambulante, letreiro ou nome em túmulo.

## Jogo em rede
- `scripts/rede.gd` é a sala, `corrida_rede.gd` a corrida, `tomada.gd` o fio (UDP). Cada aparelho manda só nos seus karts; quem abriu a sala é o juiz da ordem, dos tempos e do placar.
- `k.humano` é quem joga neste aparelho; `k.pessoa` é gente em qualquer aparelho; `k.remoto` mora em outro.
- Item, arma ou efeito novo entra **no fim** das listas de `corrida_rede.gd` (`ITENS`, `ARMAS`, `TEMPOS`). O que acontece uma vez só vira um fato (`diz([...])` de um lado, `fato()` do outro). Mudou o formato de alguma mensagem? Some um em `Rede.PROTOCOLO`.
- Nada do que chega da rede é usado sem conferência: `Rede._confere()` e `CorridaRede.pode()`.
- Mexeu em corrida, kart, item ou placar? `python3 testes/rede.py --tudo` (uns cinco minutos) e `testes/telas_rede.tscn`. Fotos do painel: `testes/rede.py --fotos pasta --so espera,assiste`.
- Mexeu em `tomada.gd` ou em algo que roda em outra linha de execução? Repita a bateria no motor empacotado: `tools/pacote_teste.sh pasta` e `testes/rede.py --tudo --pronto pasta`. Nunca corte um aparelho com `peer_disconnect_now()` ou `reset()`: o jogo empacotado fecha sozinho. Use `Tomada._corta()`.
- Jogo pela internet: ainda é só o plano em `docs/online.md`.

## Como trabalhar
- **Uma pista desenhada por vez.** Sem placa de vídeo, cada uma gasta de 8 a 10 GB de memória. Menus e vitrine são leves, e testes sem tela podem rodar juntos.
- Script com `class_name` novo, modelo ou textura nova: `godot --headless --import` antes de rodar.
- Os nós dos karts têm nome fixo (`piloto`, `cabeca`, `braco_e/d`, `ante_e/d`, `mao_e/d`, `volante`): `scripts/kart.gd` e `scripts/gesto.gd` animam por eles. O taco do Sahur faz parte de `mao_d`.
- Mudou um `tools/*.py`? Gere de novo e faça commit dos dois.
- Calor no celular: `Jogo.teto()` decide os quadros, `Jogo.ajusta_calor()` os degraus e `corrida.esfria()` a imagem. Efeito novo no celular tem de passar por eles. Teste: `controles.tscn -- --toque --so_calor`; custo: `desempenho.tscn -- --movel --compara`.
- Android usa o renderizador Mobile: shader ou luz nova tem de ser vista também com `--rendering-method mobile`. A chave de assinatura (`*.keystore`, `*.senha`) nunca entra no repositório.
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
