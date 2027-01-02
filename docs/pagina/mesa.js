// A mesa de som: o rádio, a orquestra por dentro, os sons de lugar, o kart e o narrador nos bairros (sons e números de tools/16_pagina.py, sons()).
window.FK.cada('mesa', () => {
const FK = window.FK, $ = FK.$, S = window.SONS, VOZ = FK.voz, MUS = FK.musica;
const botao = (nome, faz) => { const b = document.createElement('button'), s = document.createElement('span'); s.textContent = nome; b.append(s); b.onclick = () => faz(b); return b; };

// ---------------------------------------------------------------- rádio: as barras já vêm medidas, doze vezes por segundo
FK.cada('radio', () => {
  const EST = [
    ['frevo', 'Frevo', 'Toca no Recife Antigo, em Santo Antônio, em São José e no centro histórico de Olinda.'],
    ['maracatu', 'Maracatu', 'Chega quando você sobe o Alto José do Pinho ou entra no Pina e em Águas Compridas.'],
    ['ciranda', 'Ciranda', 'É a da beira-mar: Boa Viagem, Brasília Teimosa, Bairro Novo, Casa Caiada e Rio Doce.'],
    ['coco', 'Coco de roda', 'É de Amaro Branco e de Guadalupe, em Olinda.'],
    ['brega', 'Brega', 'Casa Amarela, Água Fria, Nova Descoberta, Ibura e Afogados.'],
    ['mangue', 'Mangue', 'Cabanga, Ilha do Leite, Joana Bezerra e Imbiribeira, com o rio do lado.'],
    ['noite', 'Choro', 'Poço da Panela, Apipucos e Casa Forte. De noite, a cidade inteira.'],
  ].filter(q => S.radio[q[0]]); if (!EST.length) { $('.radio').hidden = true; return; }
  const tela = $('#r_barras'), c = tela.getContext('2d'), N = 24; let qual = 0, vendo = false, rodando = false; const nivel = new Float32Array(N), teto = new Float32Array(N), L = S.letras;
  const quadro = t => { const d = S.radio[EST[qual][0]], i = Math.min(d.length / N - 2, t * 12), a = i | 0, f = i - a, r = []; for (let b = 0; b < N; b++) r.push((L.indexOf(d[a * N + b]) * (1 - f) + L.indexOf(d[a * N + N + b]) * f) / 91); return r; };
  function pinta() {
    const tocando = MUS.dono() && MUS.dono().parentElement === $('#r_botoes') && !MUS.som.paused, v = tocando ? quadro(MUS.som.currentTime) : null, W = tela.width, H = tela.height, w = W / N; c.clearRect(0, 0, W, H);
    for (let b = 0; b < N; b++) { const q = v ? v[b] : .05 + .03 * Math.sin(b * .9); nivel[b] += (q - nivel[b]) * (q > nivel[b] ? .6 : .18); teto[b] = Math.max(nivel[b], teto[b] - .012); const n = 13, cheio = Math.round(nivel[b] * n); for (let k = 0; k < n; k++) { c.fillStyle = k < cheio ? (k > 10 ? '#e4262c' : k > 7 ? '#ff8a1f' : '#ffd21a') : '#1c2b66'; c.fillRect(b * w + 4, H - 8 - (k + 1) * 14, w - 8, 10); } const y = H - 8 - Math.min(n, Math.ceil(teto[b] * n) + 1) * 14; c.fillStyle = '#fff'; c.fillRect(b * w + 4, y, w - 8, 3); }
    c.font = '46px "Lilita One","Arial Black",sans-serif'; c.fillStyle = '#fff'; c.textBaseline = 'top'; c.fillText(EST[qual][1], 18, 14); if (!tocando) { c.font = '700 22px Barlow,sans-serif'; c.fillStyle = '#c9d4f6'; c.fillText('Toque numa estação para ligar', 20, 64); }
    if (vendo && (tocando || teto.some((q, b) => q > nivel[b] + .01))) requestAnimationFrame(pinta); else rodando = false;
  }
  const liga = () => { if (!rodando && vendo) { rodando = true; requestAnimationFrame(pinta); } };
  const marca = () => { [...$('#r_botoes').children].forEach((b, i) => b.setAttribute('aria-pressed', i === qual)); $('#r_texto').textContent = EST[qual][2]; };
  $('#r_botoes').replaceChildren(...EST.map(([id, nome], i) => { const b = document.createElement('button'); b.textContent = nome; b.onclick = () => { qual = i; marca(); MUS.toca(b, 'radio_' + id, { volta: true, fim: liga }); setTimeout(liga, 30); }; return b; }));
  marca(); FK.visivel(tela, v => { vendo = v; liga(); }); if (document.fonts) document.fonts.ready.then(liga);
});

// ---------------------------------------------------------------- orquestra: os naipes começam juntos e seguem no mesmo relógio
FK.cada('orquestra', () => {
  const NA = [['metais', 'Metais'], ['palhetas', 'Palhetas'], ['tuba', 'Tuba'], ['caixa', 'Caixa'], ['pratos', 'Pratos']], liga = $('#n_toca'), rot = liga.firstChild, caixa = $('#n_botoes'); let ctx = null, sons = null, fontes = [], tocando = false; const vale = NA.map(() => true), ganho = [], ouvido = [];
  if (!S.naipes) { caixa.parentElement.hidden = true; return; }
  caixa.replaceChildren(...NA.map(([, nome], i) => { const b = document.createElement('button'), n = document.createElement('span'), l = document.createElement('i'), e = document.createElement('em'); n.textContent = nome; e.textContent = 'ligado'; b.append(n, l, e); b.setAttribute('aria-pressed', 'true'); b.onclick = () => { vale[i] = !vale[i]; b.setAttribute('aria-pressed', vale[i]); e.textContent = vale[i] ? 'ligado' : 'desligado'; if (ganho[i]) ganho[i].gain.setTargetAtTime(vale[i] ? 1 : 0, ctx.currentTime, .03); }; return b; }));
  const para = () => { fontes.forEach(f => { try { f.stop(); } catch (e) { /* já parou */ } }); fontes = []; tocando = false; rot.textContent = 'Tocar a orquestra'; delete liga.dataset.toca; [...caixa.children].forEach(b => b.style.setProperty('--v', 0)); };
  const nivel = () => { if (!tocando) return; ouvido.forEach((a, i) => { const d = new Uint8Array(a.fftSize); a.getByteTimeDomainData(d); let m = 0; for (const q of d) m = Math.max(m, Math.abs(q - 128)); caixa.children[i].style.setProperty('--v', Math.min(1, m / 74).toFixed(3)); }); requestAnimationFrame(nivel); };
  liga.onclick = async () => {
    if (tocando) { para(); return; } MUS.para(); tocando = true; liga.dataset.toca = ''; rot.textContent = 'Afinando…';
    try {
      ctx = ctx || new (window.AudioContext || window.webkitAudioContext)(); ctx.resume();
      if (!sons) sons = await Promise.all(NA.map(([id]) => fetch(`pagina/sons/mix_${id}.mp3`).then(r => r.arrayBuffer()).then(b => ctx.decodeAudioData(b))));
      if (!tocando) return; const t = ctx.currentTime + .08; fontes = sons.map((b, i) => { const f = ctx.createBufferSource(), g = ganho[i] = ctx.createGain(), a = ouvido[i] = ctx.createAnalyser(); a.fftSize = 512; f.buffer = b; f.loop = true; f.loopEnd = S.naipes || b.duration; g.gain.value = vale[i] ? 1 : 0; f.connect(g).connect(a).connect(ctx.destination); f.start(t); return f; }); rot.textContent = 'Parar a orquestra'; nivel();
    } catch (e) { para(); rot.textContent = 'O som não abriu. Tente de novo'; }
  };
  MUS.som.addEventListener('play', () => { if (tocando) para(); });
});

// ---------------------------------------------------------------- lugares: cada um liga e desliga, e vários tocam juntos
FK.cada('lugares', () => {
  const LA = [['amb_mar', 'Mar'], ['amb_rio', 'Rio'], ['amb_mangue', 'Mangue'], ['amb_aves', 'Parque'], ['amb_feira', 'Mercado'], ['amb_torcida', 'Estádio'], ['amb_rua', 'Avenida'], ['amb_grilos', 'Noite'], ['sino', 'Sino da igreja', 1], ['trem', 'Metrô', 1], ['navio', 'Navio no porto', 1], ['aviao', 'Avião', 1], ['galo', 'Galo', 1], ['coruja', 'Coruja', 1]];
  $('#l_botoes').replaceChildren(...LA.map(([id, nome, uma]) => { const som = new Audio(); som.preload = 'none'; som.src = `pagina/sons/${id}.mp3`; som.loop = !uma; let sobe = 0; const b = botao(nome, () => { const vai = som.paused || b.getAttribute('aria-pressed') !== 'true'; b.setAttribute('aria-pressed', vai); cancelAnimationFrame(sobe); if (vai) { if (uma) som.currentTime = 0; som.volume = uma ? .8 : 0; som.play().catch(() => b.setAttribute('aria-pressed', 'false')); } const anda = () => { const v = som.volume + (vai ? .03 : -.05); som.volume = Math.max(0, Math.min(.8, v)); if (!vai && som.volume === 0) som.pause(); else if (som.volume < .8 || !vai) sobe = requestAnimationFrame(anda); }; if (!uma || !vai) anda(); }); b.setAttribute('aria-pressed', 'false'); som.onended = () => b.setAttribute('aria-pressed', 'false'); return b; }));
});

// ---------------------------------------------------------------- volante: o motor sobe de giro com o acelerador
FK.cada('volante', () => {
  const r = $('#gas'); let ctx = null, f = null, g = null, pede = null, cai = 0;
  const abre = () => pede = pede || (async () => { ctx = new (window.AudioContext || window.webkitAudioContext)(); const b = await ctx.decodeAudioData(await (await fetch('pagina/sons/motor.mp3')).arrayBuffer()); f = ctx.createBufferSource(); f.buffer = b; f.loop = true; f.loopStart = 1.5; f.loopEnd = 2.5; g = ctx.createGain(); g.gain.value = 0; f.connect(g).connect(ctx.destination); f.start(0, 1.5); })();
  const gira = async () => { try { await abre(); } catch (e) { return; } const v = +r.value / 100, t = ctx.currentTime; ctx.resume(); f.playbackRate.setTargetAtTime(.55 + v * 1.5, t, .16); g.gain.setTargetAtTime(v > .01 ? .3 + v * .4 : 0, t, .12); };
  const solta = () => { cancelAnimationFrame(cai); const anda = () => { r.value = Math.max(0, r.value - 2.2); gira(); if (r.value > 0) cai = requestAnimationFrame(anda); }; anda(); };
  r.onpointerdown = () => cancelAnimationFrame(cai); r.oninput = gira; r.onchange = solta; r.onpointerup = solta;
  $('#v_botoes').replaceChildren(...[['buzina', 'Buzina'], ['turbo', 'Turbo'], ['pneu', 'Derrapagem'], ['moeda', 'Moeda'], ['rojao', 'Rojão'], ['sineta', 'Sineta'], ['latido', 'Latidão']].map(([id, nome]) => { const som = new Audio(); som.preload = 'none'; som.src = `pagina/sons/${id}.mp3`; return botao(nome, b => { som.currentTime = 0; som.volume = .85; b.dataset.toca = ''; som.onended = () => delete b.dataset.toca; som.play().catch(() => delete b.dataset.toca); }); }));
});

// ---------------------------------------------------------------- o narrador em cada bairro
FK.cada('bairros', () => {
  const l = $('#b_lista'), b = $('#b_ouvir'); l.replaceChildren(...Object.entries(S.bairros).sort((a, z) => a[1][4].localeCompare(z[1][4], 'pt')).map(([id, q]) => { const o = document.createElement('option'); o.value = id; o.textContent = q[4]; return o; })); l.value = S.bairros.casa_amarela ? 'casa_amarela' : l.value;
  const diz = toca => { const q = S.bairros[l.value]; $('#b_diz').textContent = q[3]; if (toca) FK.falaDe(b, 'bairros', l.value); }; l.onchange = () => diz(true); b.onclick = () => diz(true); diz(false);
});
});
