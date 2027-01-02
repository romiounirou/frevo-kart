// Página de lançamento do Frevo Kart: logo, capa, pilotos, pistas, hora do dia e bastidores. O mapa está em mapa_vivo.js; os sons, em mesa.js.
window.FK = {};
{
const $ = s => document.querySelector(s), FK = window.FK;
const calmo = matchMedia('(prefers-reduced-motion:reduce)').matches;
const cada = (nome, faz) => { try { faz(); } catch (e) { console.error(nome, e); } };      // uma parte com defeito não apaga as outras
const espera = []; FK.visivel = (el, faz) => { const o = new IntersectionObserver(v => faz(v[v.length - 1].isIntersecting), { rootMargin: '80px' }); o.observe(el); espera.push(o); };
FK.$ = $; FK.calmo = calmo; FK.cada = cada;

// ---------------------------------------------------------------- pilotos: arquivo, nome, o que o narrador diz, cor, golpe especial, [velocidade, aceleração, manobra, peso]
const PILOTOS = [
  ['passista', 'Passista', 'Passista! Ferveu!', '#d5232c', 'Passo de frevo', 'turbo longo, com escudo.', [3, 4, 5, 2]],
  ['amandinha', 'Amandinha', 'Amandinha! É na ponta do pé e no fundo do pedal!', '#1d5fd0', 'Pirueta', 'gira na ponta, solta pétalas e sai com turbo.', [4, 4, 5, 1]],
  ['mel', 'Mel Cabrita', 'Mel Cabrita! Língua pra fora e pé na tábua!', '#15803a', 'Latidão', 'quem está em volta leva um susto, e ela dispara.', [3, 5, 4, 1]],
  ['passinho', 'MC Passinho', 'MC Passinho! Solta o brega funk, DJ!', '#c56a00', 'Solta o passinho', 'quem está perto dança sem querer e perde velocidade.', [4, 5, 4, 1]],
  ['governo', 'Zé do Governo', 'Zé do Governo! Ganhou a camisa e nunca mais tirou!', '#6a35a8', 'Gazeou a aula', 'toca a sineta, voa caderno, e nada pega nele por uns segundos.', [3, 4, 4, 3]],
  ['boneco', 'Boneco Gigante', 'Boneco Gigante! Esse não cabe no retrovisor!', '#d5232c', 'Gigante de Olinda', 'cresce por seis segundos e derruba quem encostar.', [5, 1, 2, 5]],
  ['caranguejo', 'Caranguejo', 'Caranguejo! Hoje ele anda pra frente!', '#1d5fd0', 'Corda de caranguejo', 'três caranguejos de uma vez.', [2, 5, 5, 1]],
  ['papangu', 'Papangu', 'Papangu! Quem será que está aí embaixo?', '#15803a', 'Mela-mela geral', 'suja a tela de quem está à frente e ganha embalo.', [3, 3, 4, 3]],
  ['ursa', 'La Ursa', 'La Ursa! Prepara o trocado, minha gente!', '#c56a00', 'Quem não dá é pirangueiro', 'joga punhados de moedas nos rivais.', [4, 2, 3, 5]],
  ['caboclo', 'Caboclo de Lança', 'Caboclo de Lança! Abre caminho!', '#6a35a8', 'Investida da lança', 'uma arrancada que atropela.', [4, 3, 3, 4]],
  ['galo', 'Galo da Madrugada', 'Galo da Madrugada! Acordou a cidade inteira!', '#1d5fd0', 'Canto do Galo', 'fica invencível e empurra todo mundo em volta.', [3, 5, 3, 3]],
  ['tubarao', 'Tubarão', 'Tubarão! Sai da água, minha gente!', '#d5232c', 'Ataque do tubarão', 'solta um tubarão atrás do líder.', [5, 2, 3, 4]],
  ['quackbo', 'Quackbo', 'Quackbo! Missão dada é missão cumprida!', '#15803a', 'Rajada de coco', 'seis cocos em sequência.', [4, 4, 2, 4]],
  ['sahur', 'Tung Tung Tung Sahur', 'Tung, tung, tung, Sahur! Esconde a janela!', '#1d5fd0', 'Tacada', 'três giros do taco, que derrubam quem estiver ao alcance.', [5, 3, 2, 3]],
  ['capivara', 'Capivara do Capibaribe', 'Capivara do Capibaribe! Essa não se estressa com nada!', '#c56a00', 'Banho de rio', 'chama o toró, fica protegida e acelera na água.', [2, 4, 4, 4]],
  ['maestro', 'Maestro', 'Maestro! A orquestra já começou!', '#15803a', 'Marcação do compasso', 'faz os rivais perderem o ritmo.', [4, 3, 4, 3]],
  ['boi', 'Bumba Meu Boi', 'Bumba Meu Boi! Abre a roda!', '#d5232c', 'Arrasta-boi', 'vira gigante e arranca de cabeça baixa.', [4, 2, 2, 5]],
  ['cangaceira', 'Cangaceira', 'Cangaceira! Quem viu, sai da frente!', '#6a35a8', 'Emboscada', 'cinco cocos seguidos, para todo lado.', [5, 3, 4, 2]],
];

// ---------------------------------------------------------------- pistas: arquivo, nome, extensão e voltas, o que o narrador diz
const PISTAS = [
  ['ladeira_se', 'Ladeira da Sé', '2,8 km, 2 voltas', 'Sobe com fé, que a descida da Misericórdia não tem misericórdia!'],
  ['recife_antigo', 'Marco Zero', '1,8 km, 3 voltas', 'Aqui a cidade começou, e aqui a corrida vai começar!'],
  ['boa_viagem', 'Orla de Boa Viagem', '2,7 km, 2 voltas', 'Sol, vento e coqueiro. Só não vale parar pra tomar banho!'],
  ['olinda', 'Ladeiras de Olinda', '2,0 km, 3 voltas', 'Sobe, desce, e segura o freio de mão!'],
  ['pontes', 'Pontes do Capibaribe', '2,7 km, 2 voltas', 'Muita ponte, muita curva e o rio só olhando!'],
  ['travessia', 'Travessia Recife–Olinda', '7,9 km, ponta a ponta', 'Do Marco Zero ao Alto da Sé, sem escala!'],
  ['via_mangue', 'Via Mangue', '4,9 km, ponta a ponta', 'Pé no fundo, do começo ao fim!'],
  ['retornos', 'Volta do Mangue', '1,7 km, 3 voltas', 'Dois retornos, três voltas e muito caranguejo olhando!'],
  ['jaqueira', 'Volta da Jaqueira', '2,3 km, 2 voltas', 'Uma volta no parque, só que voando!'],
  ['casa_forte', 'Casa Forte e Poço', '3,2 km, 2 voltas', 'Rua estreita, sombra boa e nada de cochilo!'],
  ['derby', 'Boa Vista ao Derby', '2,8 km, ponta a ponta', 'Segura, que a Conde da Boa Vista é nossa!'],
  ['bairro_novo', 'Bairro Novo e Casa Caiada', '2,9 km, 2 voltas', 'Hoje a corrida passa por dentro do shopping!'],
  ['caxanga', 'Avenida Caxangá', '6,2 km, 1 volta', 'É reta que não acaba mais. Pé no fundo e fé no freio!'],
  ['agamenon', 'Avenida Agamenon', '3,2 km, 2 voltas', 'Vai por um lado do canal e volta pelo outro. Hoje não tem engarrafamento!'],
  ['universitaria', 'Cidade Universitária', '3,6 km, 2 voltas', 'Hoje a prova é prática, e vale nota!'],
  ['apipucos', 'Açude de Apipucos', '2,6 km, 3 voltas', 'Atravessa a água, desce a Avenida Norte e sobe o morro!'],
  ['teimosa', 'Brasília Teimosa', '3,5 km, 2 voltas', 'O mar de um lado, o povo do outro. E aqui ninguém desiste!'],
  ['ilha', 'Ilha do Porto Digital', '2,8 km, 2 voltas', 'Tem ponte, tem porto e tem casarão. Conexão rápida é a nossa!'],
  ['treze_maio', 'Parque 13 de Maio', '1,5 km, 2 voltas', 'Hoje o passeio no parque é de kart!'],
  ['rosa_silva', 'Rosa e Silva', '2,5 km, ponta a ponta', 'Sombra de mangueira e pé no fundo!'],
  ['novo_cais', 'Novo Cais', '1,4 km, 3 voltas', 'De um lado as torres, do outro a maré. Quem chega primeiro na praça?'],
  ['santo_amaro', 'Alamedas de Santo Amaro', '1,1 km, 3 voltas', 'Silêncio, minha gente. Só o motor pode falar!'],
];
FK.PISTAS = PISTAS;

// ---------------------------------------------------------------- linhas do mapa: cada sinal guarda um número (tools/16_pagina.py, risca())
const M = window.MAPA, NUM = new Uint8Array(128); if (M) [...M.letras].forEach((c, i) => { NUM[c.charCodeAt(0)] = i; });
FK.num = s => i => NUM[s.charCodeAt(i)];
FK.linhas = (s, comClasse) => {
  const r = []; let i = 0; const le = () => NUM[s.charCodeAt(i++)];
  while (i < s.length) {
    const classe = comClasse ? le() : 0, n = le(), p = new Float32Array(n * 2); let x = le() * 92 + le(), z = le() * 92 + le(); p[0] = x; p[1] = z;
    for (let k = 1; k < n; k++) { x += le() - 45; z += le() - 45; p[k * 2] = x; p[k * 2 + 1] = z; }
    const a = r[r.length - 1];
    if (a && a.c === classe && a.p[a.p.length - 2] === p[0] && a.p[a.p.length - 1] === p[1]) { const j = new Float32Array(a.p.length + p.length - 2); j.set(a.p); j.set(p.subarray(2), a.p.length); a.p = j; }
    else r.push({ c: classe, p });
  }
  for (const l of r) for (let k = 0; k < l.p.length; k += 2) { l.p[k] = l.p[k] * M.passo + M.x0; l.p[k + 1] = l.p[k + 1] * M.passo + M.z0; }
  return r;
};

// ---------------------------------------------------------------- vozes e músicas: uma de cada vez em cada canal
const canal = () => {
  const som = new Audio(); let dono = null, ate = 0, aoParar = null; som.preload = 'none';
  const cala = () => { if (dono) { delete dono.dataset.toca; dono = null; } const f = aoParar; aoParar = null; if (f) f(); };
  som.onended = cala; som.onpause = cala;
  const vigia = () => { if (som.paused || !ate) return; if (som.currentTime >= ate) { som.pause(); return; } requestAnimationFrame(vigia); };
  return { som, para: () => som.pause(), dono: () => dono, toca(botao, arquivo, o = {}) {
    if (dono && dono === botao && !som.paused) { som.pause(); return false; }
    cala(); dono = botao; if (botao) botao.dataset.toca = ''; aoParar = o.fim || null; ate = o.ate || 0; som.loop = !!o.volta; som.volume = o.volume ?? 1;
    const novo = `pagina/sons/${arquivo}.mp3`; if (!som.src.endsWith(novo)) som.src = novo;
    const vai = () => { som.currentTime = o.de || 0; }; if (som.readyState > 0) vai(); else if (o.de) som.addEventListener('loadedmetadata', vai, { once: true });
    som.play().then(() => { if (ate) requestAnimationFrame(vigia); }).catch(cala); return true;
  } };
};
const VOZ = FK.voz = canal(), MUS = FK.musica = canal();
const fala = (botao, arquivo) => VOZ.toca(botao, arquivo);
FK.falaDe = (botao, lista, id) => { const q = window.SONS && window.SONS[lista] && window.SONS[lista][id]; if (!q) return false; VOZ.toca(botao, q[0], { de: q[1], ate: q[2] }); return q[3] || ''; };

// ---------------------------------------------------------------- a logo, com as letras e a sombrinha do jogo
let nlogo = 0;
function logo(el, linha) {      // linha: as duas palavras lado a lado, com a sombrinha na frente, para o topo da página
  const L = window.LOGO; if (!L || !el) return; const letras = linha ? L.letras.map(q => q[6] < 5 ? q : [q[0], q[1] + 276, q[2] - 118, ...q.slice(3)]) : L.letras, meio = linha ? '-22 100) scale(.78' : L.meio.join(' '), u = 'l' + (++nlogo), g = (i, x, y, r, dentro) => `<g transform="translate(${x} ${y})"><g class="chega" style="--i:${i}"><g class="letra" style="--i:${i}"><g transform="rotate(${(r * 57.3).toFixed(1)})">${dentro}</g></g></g></g>`;
  const camada = (ini, fim, faz) => letras.slice(ini, fim).map(([, x, y, cor, fora, r, i], k) => g(i, x, y, r, faz(`#${u}${ini + k}`, cor, fora))).join(''), cont = (id, cor, w) => `<use href="${id}" fill="${cor}" stroke="${cor}" stroke-width="${w}" stroke-linejoin="round"/>`;
  const palavra = (ini, fim) => `<g transform="translate(7 10)" opacity=".55">${camada(ini, fim, id => cont(id, '#0a1030', 25))}</g>` + camada(ini, fim, id => cont(id, '#0a1030', 25)) + camada(ini, fim, (id, cor, fora) => cont(id, fora, 17) + cont(id, '#0a1030', 6) + `<use href="${id}" fill="${cor}"/>`);
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg'); svg.setAttribute('viewBox', linha ? '-92 34 804 142' : '34 8 560 288'); svg.setAttribute('aria-hidden', 'true'); if (linha) svg.setAttribute('class', 'parada');
  svg.innerHTML = `<defs>${L.letras.map((q, i) => `<path id="${u}${i}" d="${q[0]}"/>`).join('')}<radialGradient id="${u}s" cx=".36" cy=".3" r=".85"><stop offset="0" stop-color="#fff" stop-opacity=".34"/><stop offset=".45" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#0a1030" stop-opacity=".42"/></radialGradient></defs>`
    + `<g transform="translate(${meio})"><g class="roda"><path d="${L.fora}" fill="#0a1030"/><path d="${L.aro}" fill="#fff"/>${L.gomos.map(([d, cor], i) => `<path d="${d}" fill="${cor}"/><path d="M0 0L${(80 * Math.cos(i * Math.PI / 4)).toFixed(1)} ${(80 * Math.sin(i * Math.PI / 4)).toFixed(1)}" stroke="#0a1030" stroke-opacity=".5" stroke-width="2.5"/>`).join('')}</g><circle r="76" fill="url(#${u}s)"/><circle r="9" fill="#0a1030"/><circle r="5.5" fill="#fff"/></g>`
    + palavra(0, 5) + palavra(5, 9);
  el.append(svg);
}
cada('logo', () => { logo($('.marca'), true); logo($('#logo')); logo($('#logo2')); });

// ---------------------------------------------------------------- capa: bandeirolas no vento e papel picado
cada('confete', () => {
  const tela = $('#confete'), c = tela.getContext('2d'), CORES = ['#e4262c', '#ffd21a', '#1f64d6', '#1fa34a', '#fff']; let W = 0, H = 0, e = 1, vendo = true, ant = 0, rodando = false; const P = [];
  const sorte = (a, b) => a + Math.random() * (b - a), nova = topo => ({ x: sorte(-.05, 1.05), y: topo ? -.04 : Math.random(), v: sorte(.035, .085), l: sorte(5, 10), g: sorte(0, 6.3), w: sorte(1.4, 4.2), f: sorte(0, 6.3), cor: CORES[Math.random() * 5 | 0] });
  const mede = () => { e = Math.min(2, devicePixelRatio || 1); W = tela.clientWidth; H = tela.clientHeight; tela.width = W * e; tela.height = H * e; desenha(ant); };
  function desenha(t) {
    c.setTransform(e, 0, 0, e, 0, 0); c.clearRect(0, 0, W, H); const k = Math.min(1, Math.max(.62, W / 1300));
    for (let f = 0; f < 2; f++) {      // duas cordas, com as bandeirinhas presas nelas
      const xa = -20 + f * W * .42, xb = W * (.62 + f * .45), n = Math.round((xb - xa) / (34 * k)), fl = (54 + f * 22) * k, ponto = u => [xa + (xb - xa) * u, -6 + Math.sin(u * Math.PI) * fl + Math.sin(t * 1.6 + u * 11) * 1.8];
      c.beginPath(); for (let i = 0; i <= 40; i++) c.lineTo(...ponto(i / 40)); c.strokeStyle = '#0a1030aa'; c.lineWidth = 1.5; c.stroke();
      for (let i = 0; i < n; i++) { const [x, y] = ponto((i + .5) / n), s = 13 * k; c.fillStyle = CORES[i % 4]; c.beginPath(); c.moveTo(x - s, y); c.lineTo(x + s, y); c.lineTo(x + Math.sin(t * 2.2 + i) * 2.6, y + s * 1.95); c.fill(); }
    }
    for (const p of P) { const x = (p.x + Math.sin(t * .8 + p.f) * .012) * W, y = p.y * H, q = Math.cos(t * p.w + p.g); c.save(); c.translate(x, y); c.rotate(p.g + t * .7); c.fillStyle = p.cor; c.fillRect(-p.l / 2, -p.l * .32 * q, p.l, p.l * .64 * q); c.restore(); }
  }
  function anda(ms) {
    if (!vendo || calmo || document.hidden) { rodando = false; return; }
    const t = ms / 1000, d = Math.min(.05, t - ant), festa = MUS.dono() === $('#frevo'); ant = t;
    for (const p of P) { p.y += p.v * d * (festa ? 1.9 : 1); if (p.y > 1.04) Object.assign(p, nova(true)); }
    if (festa && P.length < 150) P.push(nova(true)); else if (!festa && P.length > 46) P.pop();
    desenha(t); requestAnimationFrame(anda);
  }
  const liga = () => { if (!rodando && vendo && !calmo) { rodando = true; requestAnimationFrame(t => { ant = t / 1000; anda(t); }); } };
  if (!calmo) for (let i = 0; i < 46; i++) P.push(nova());
  new ResizeObserver(mede).observe(tela); FK.visivel(tela, v => { vendo = v; liga(); }); document.addEventListener('visibilitychange', liga); mede(); liga();
});
cada('capa', () => {
  const f = $('#filme'), b = $('#para').firstChild, mostra = () => { b.textContent = f.paused ? 'Passar o filme' : 'Parar o filme'; }; let quer = !calmo;
  if (calmo) { f.autoplay = false; f.pause(); }
  f.onplay = f.onpause = mostra; $('#para').onclick = () => { quer = f.paused; quer ? f.play().catch(() => {}) : f.pause(); }; mostra();
  FK.visivel(f, v => { if (!quer) return; v ? f.play().catch(() => {}) : f.pause(); });
  const t = $('#frevo').firstChild; $('#frevo').onclick = e => { if (MUS.toca(e.currentTarget, 'radio_frevo', { volta: true, fim: () => { t.textContent = 'Tocar o frevo'; } })) t.textContent = 'Parar o frevo'; };
});
cada('topo', () => {      // a seção que está na tela fica marcada no alto
  const a = [...document.querySelectorAll('.topo nav a')], alvo = new Map(a.map(x => [$(x.hash), x])), vendo = new Set();
  const o = new IntersectionObserver(v => { for (const q of v) q.isIntersecting ? vendo.add(q.target) : vendo.delete(q.target); const s = [...alvo.keys()].filter(x => vendo.has(x)).pop(); a.forEach(x => x.removeAttribute('aria-current')); if (s) alvo.get(s).setAttribute('aria-current', 'true'); }, { rootMargin: '-45% 0px -50%' }); for (const s of alvo.keys()) if (s) o.observe(s);
});

// ---------------------------------------------------------------- girar com o dedo: uma folha com 24 vistas, em seis colunas
function Giro(caixa) {
  const tela = caixa.querySelector('canvas'), c = tela.getContext('2d'), N = 24, COL = 6; let im = null, q = 0, vel = 0, solto = true, x0 = null, vendo = false, ant = 0, rodando = false, mexeu = false, ultimo = -1;
  const pinta = () => { const i = ((Math.round(q) % N) + N) % N; if (!im || !im.complete || !im.naturalWidth || i === ultimo) return; ultimo = i; const w = im.naturalWidth / COL, h = im.naturalHeight / (N / COL); c.clearRect(0, 0, tela.width, tela.height); c.imageSmoothingQuality = 'high'; c.drawImage(im, i % COL * w, (i / COL | 0) * h, w, h, 0, 0, tela.width, tela.height); };
  function anda(ms) {
    const d = Math.min(.05, (ms - ant) / 1000); ant = ms; const sozinho = solto && !mexeu && !calmo;
    if (sozinho) vel = 5.5; else if (solto) vel *= Math.exp(-3.2 * d);
    if (solto) q += vel * d; pinta(); if (vendo && (sozinho || !solto || Math.abs(vel) > .3)) requestAnimationFrame(anda); else rodando = false;
  }
  const liga = () => { if (!rodando && vendo) { rodando = true; requestAnimationFrame(t => { ant = t; anda(t); }); } };
  caixa.onpointerdown = e => { x0 = e.clientX; solto = false; mexeu = true; vel = 0; caixa.setPointerCapture(e.pointerId); liga(); };
  caixa.onpointermove = e => { if (x0 === null) return; const d = (e.clientX - x0) / caixa.clientWidth * N * 1.1; x0 = e.clientX; q -= d; vel = vel * .6 - d * 24; };
  caixa.onpointerup = caixa.onpointercancel = () => { x0 = null; solto = true; liga(); };
  tela.onkeydown = e => { const d = { ArrowLeft: 1, ArrowRight: -1 }[e.key]; if (d) { e.preventDefault(); mexeu = true; vel = 0; q = Math.round(q) + d; pinta(); } };
  FK.visivel(caixa, v => { vendo = v; liga(); });
  return (src, alt, reserva) => { tela.setAttribute('aria-label', alt + '. Setas giram.'); const n = new Image(); n.onload = () => { im = n; ultimo = -1; mexeu = false; pinta(); liga(); }; if (reserva) n.onerror = () => { const r = new Image(); r.onload = () => { c.clearRect(0, 0, tela.width, tela.height); const k = Math.min(tela.width / r.width, tela.height / r.height); c.drawImage(r, (tela.width - r.width * k) / 2, tela.height - r.height * k, r.width * k, r.height * k); }; r.src = reserva; }; n.src = src; };
}
cada('pilotos', () => {
  const mostra = Giro($('#g_piloto')), grade = $('#grade'); let qual = 0;
  grade.innerHTML = PILOTOS.map(([id, nome, , cor], i) => `<button style="background:${cor}" data-i="${i}" aria-label="${nome}" title="${nome}"><img src="pagina/pilotos/${id}.webp" alt="" loading="lazy" width="380" height="380"></button>`).join('');
  function escolhe(i) {
    qual = i; const [id, nome, diz, cor, golpe, faz, at] = PILOTOS[i]; $('#palco').style.setProperty('--c', cor); $('#p_nome').textContent = nome; $('#p_diz').textContent = `“${diz}”`;
    const b = document.createElement('b'); b.textContent = golpe; $('#p_golpe').replaceChildren('Golpe especial: ', b, `, ${faz}`); $('#p_forca').innerHTML = ['Velocidade', 'Aceleração', 'Manobra', 'Peso'].map((n, k) => `${n}<i style="--v:${at[k]}" role="img" aria-label="${at[k]} de 5"></i>`).join('');
    [...grade.children].forEach((x, k) => x.setAttribute('aria-pressed', k === i)); mostra(`pagina/giro/${id}.webp`, nome + ' no kart', `pagina/pilotos/${id}.webp`);
  }
  grade.onclick = e => { const b = e.target.closest('button'); if (!b) return; escolhe(+b.dataset.i); fala($('#p_ouvir'), 'piloto_' + PILOTOS[qual][0]); };
  $('#p_ouvir').onclick = e => fala(e.currentTarget, 'piloto_' + PILOTOS[qual][0]); escolhe(0);
});

// ---------------------------------------------------------------- tiras que rolam de lado: setas na tela e no teclado
function rola(trilho, antes, depois) {
  const anda = d => trilho.scrollBy({ left: d * Math.max(300, trilho.clientWidth * .8), behavior: calmo ? 'auto' : 'smooth' });
  $(antes).onclick = () => anda(-1); $(depois).onclick = () => anda(1);
  trilho.onkeydown = e => { if (e.target === trilho && (e.key === 'ArrowRight' || e.key === 'ArrowLeft')) { e.preventDefault(); anda(e.key === 'ArrowRight' ? 1 : -1); } };
}

// ---------------------------------------------------------------- pistas, cada uma com o seu desenho
cada('pistas', () => {
  const trilho = $('#trilho');
  const risco = id => { if (!M || !M.pistas[id]) return ''; const p = FK.linhas(M.pistas[id])[0].p; let a = 1e9, b = 1e9, d = -1e9, f = -1e9; for (let i = 0; i < p.length; i += 2) { a = Math.min(a, p[i]); d = Math.max(d, p[i]); b = Math.min(b, p[i + 1]); f = Math.max(f, p[i + 1]); } const k = Math.min(68 / (d - a), 50 / (f - b)), ox = 42 - (a + d) / 2 * k, oy = 33 - (b + f) / 2 * k; let s = ''; for (let i = 0; i < p.length; i += 2) s += `${(p[i] * k + ox).toFixed(1)},${(p[i + 1] * k + oy).toFixed(1)} `; return `<svg viewBox="0 0 84 66" aria-hidden="true"><polyline points="${s}" fill="none" stroke="#ffd21a" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/></svg>`; };
  trilho.innerHTML = PISTAS.map(([id, nome, km, diz], i) => `<div data-i="${i}"><button class="fala"><img src="pagina/pistas/${id}.jpg" alt="" loading="lazy" width="720" height="405"><span><b class="gorda">${nome}</b><small>${km}</small>${diz}</span></button>${risco(id)}<button class="ver">Ver no mapa</button></div>`).join('');
  trilho.onclick = e => { const b = e.target.closest('button'); if (!b) return; const i = b.parentElement.dataset.i; if (b.className === 'fala') fala(b.parentElement, 'pista_' + PISTAS[i][0]); else if (FK.vePista) { FK.vePista(PISTAS[i]); $('#rua').scrollIntoView({ behavior: calmo ? 'auto' : 'smooth' }); } };
  rola(trilho, '#antes', '#depois');
});

// ---------------------------------------------------------------- o passeio pela cidade: uma foto por bairro, o narrador que chega lá e a rua no mapa
const PASSEIO = [['orla', 'Avenida Boa Viagem', 'Boa Viagem', 'Recife'], ['saudade', 'Rua da Saudade', 'Boa Vista', 'Recife'], ['mocidade', 'Rua da Mocidade', 'Morro da Conceição', 'Recife'], ['amparo', 'Rua do Amparo', 'Amparo', 'Olinda'],
  ['chagas', 'Avenida Chagas Ferreira', 'Passarinho', 'Recife'], ['cravo', 'Rua do Cravo', 'Rio Doce', 'Olinda'], ['moxoto', 'Rua Rio Moxotó', 'Ibura', 'Recife']];
cada('passeio', () => {
  const t = $('#passeio'), chave = b => b.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/ /g, '_');
  t.innerHTML = PASSEIO.map(([id, rua, bairro, cidade], i) => `<div data-i="${i}"><button class="fala"><img src="pagina/bairros/${id}.jpg" alt="Kart na ${rua}" loading="lazy" width="960" height="540"><span><b class="gorda">${bairro}</b><small>${rua}, ${cidade}</small></span></button><button class="ver">Ver no mapa</button></div>`).join('');
  t.onclick = e => { const b = e.target.closest('button'); if (!b) return; const q = PASSEIO[b.parentElement.dataset.i]; if (b.className === 'fala') FK.falaDe(b.parentElement, 'bairros', chave(q[2])); else if (FK.procura) { FK.procura(q[1], q[2]); $('#rua').scrollIntoView({ behavior: calmo ? 'auto' : 'smooth' }); } };
  rola(t, '#b_antes', '#b_depois');
});

// ---------------------------------------------------------------- controles com paradas marcadas: hora do dia e etapas
function marcas(caixa, nomes, vai) { caixa.replaceChildren(...nomes.map((n, i) => { const b = document.createElement('button'); b.textContent = n; b.onclick = () => vai(i); return b; })); return i => [...caixa.children].forEach((b, k) => b.setAttribute('aria-pressed', k === i)); }
cada('hora', () => {
  const HORAS = [
    ['manha', 'Manhã', 37, 'Pneu e motor no ponto. É a hora de bater recorde.'],
    ['dia', 'Meio-dia', 58, 'O asfalto frita. O pneu amolece, e o motor perde força se não respirar na sombra.'],
    ['tarde', 'Tarde', 47, 'Ainda quente. Um caldo de cana esfria o motor na hora.'],
    ['por', 'Pôr do sol', 39, 'O chão esfria devagar, e a rua fica dourada.'],
    ['noite', 'Noite', 29, 'Pneu frio escorrega nas primeiras curvas. Depois, a cidade é sua.'],
  ];
  const ceus = $('#ceus'), r = $('#hora');
  ceus.replaceChildren(...HORAS.map(([id, nome], i) => { const im = new Image(); im.alt = i ? '' : 'A mesma rua em cinco horários'; im.loading = 'lazy'; im.width = 1600; im.height = 900; im.src = `pagina/horas/${id}.jpg`; return im; }));
  const marca = marcas($('#marcas'), HORAS.map(h => h[1]), i => { r.value = i; mostra(); });
  function mostra() { const i = +r.value, [, nome, g, t] = HORAS[i]; [...ceus.children].forEach((im, k) => im.classList.toggle('vale', k === i)); $('#grau').textContent = g + ' °C'; $('#h_nome').textContent = nome; $('#h_texto').textContent = t; r.setAttribute('aria-valuetext', nome); marca(i); }
  r.oninput = mostra; mostra();
});
cada('etapas', () => {
  const E = [
    ['mapa', 'Mapa', 'Tudo começa em linhas: o eixo da rua e o contorno de cada casa, tirados do mapa aberto da cidade.'],
    ['malha', 'Malha', 'As linhas ganham altura. O satélite dá o relevo e o tamanho dos prédios, e cada parede vira triângulos.'],
    ['barro', 'Volumes', 'Sem cor nenhuma, dá para ver se a ladeira é mesmo ladeira e se a esquina é a esquina certa.'],
    ['cor', 'Cores', 'Entram reboco, telha, pedra, asfalto e as fachadas. Ainda sem sol nem sombra.'],
    ['pronto', 'Corrida', 'Por fim, a luz, a sombra, o vento nas folhas, a plateia e os karts.'],
  ];
  const fotos = $('#e_fotos'), r = $('#etapa');
  fotos.replaceChildren(...E.map(([id, n]) => { const im = new Image(); im.alt = `Etapa: ${n}`; im.loading = 'lazy'; im.src = `pagina/etapas/${id}.jpg`; return im; }));
  const marca = marcas($('#e_marcas'), E.map(e => e[1]), i => { const de = +r.value, t0 = performance.now(); if (calmo) { r.value = i * 100; mostra(); return; } const anda = t => { const u = Math.min(1, (t - t0) / 700); r.value = de + (i * 100 - de) * (u * u * (3 - 2 * u)); mostra(); if (u < 1) requestAnimationFrame(anda); }; requestAnimationFrame(anda); });
  function mostra() { const v = +r.value / 100, i = Math.round(v); [...fotos.children].forEach((im, k) => { im.style.opacity = k === 0 ? 1 : Math.max(0, Math.min(1, v - k + 1)); }); const t = E[i]; if ($('#e_texto').textContent !== t[2]) $('#e_texto').textContent = t[2]; r.setAttribute('aria-valuetext', t[1]); marca(i); }
  r.oninput = mostra; mostra();
});

// ---------------------------------------------------------------- perfil medido da Ladeira da Sé: altura a cada 20 m, desenhada no tamanho da tela para os nomes ficarem legíveis
cada('perfil', () => {
  const ALT = window.PERFIL || [], NOMES = [[90, 'Carmo', 1], [800, 'Alto da Sé, 57 m', 0], [1070, 'Misericórdia', 2], [1590, 'Prefeitura', 2], [2050, 'Varadouro', 0]];
  function perfil() {
    const svg = $('#perfil'), W = svg.getBoundingClientRect().width; if (!W || !ALT.length) return;
    const curto = W < 640, vezes = curto ? 12 : 6, k = W / 20 / (ALT.length - 1), letra = curto ? 15 : Math.min(26, W / 44), r = curto ? 5 : 9, base = letra * 2.2 + 57.3 * k * vezes, H = base + (curto ? 24 : 50);
    const px = m => m * k, py = a => base - a * k * vezes, p = ALT.map((a, i) => `${px(i * 20).toFixed(1)},${py(a).toFixed(1)}`).join(' ');
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`); svg.style.height = H + 'px'; $('#vezes').textContent = curto ? 'doze' : 'seis';
    svg.innerHTML = `<polygon points="0,${H} ${p} ${W},${H}" fill="#1d5fd0"/><polyline points="${p}" fill="none" stroke="#ffd21a" stroke-width="${curto ? 4 : 7}" stroke-linejoin="round"/>` + NOMES.filter(n => !curto || n[1] !== 'Prefeitura').map(([m, t, lado]) => {
      const x = px(m), y = py(ALT[Math.round(m / 20)]);      // lado: 0 em cima, 1 em cima começando no ponto, 2 à direita
      return `<circle cx="${x}" cy="${y}" r="${r}" fill="#e4262c" stroke="#fff" stroke-width="${r / 2.2}"/><text x="${lado === 2 ? x + r * 2 : lado ? x - r : x}" y="${lado === 2 ? y + 1 : y - r * 2.2}" text-anchor="${lado ? 'start' : 'middle'}" font-size="${letra}" fill="currentColor">${t}</text>`;
    }).join('');
  }
  new ResizeObserver(perfil).observe($('#perfil').parentElement);
});
cada('voz', () => {
  const risco = $('#onda i'), b = $('#ouvir'), segue = () => { const vai = VOZ.dono() === b && !VOZ.som.paused; risco.hidden = !vai; if (!vai) return; risco.style.left = `${(VOZ.som.currentTime / (VOZ.som.duration || 1)) * 100}%`; requestAnimationFrame(segue); };
  b.onclick = () => { if (fala(b, 'pista_ladeira_se')) setTimeout(segue, 60); };
});
cada('comparar', () => document.querySelectorAll('.antes').forEach(q => { const r = q.querySelector('input'), v = () => q.style.setProperty('--v', r.value + '%'); r.oninput = v; v(); }));

// ---------------------------------------------------------------- páginas do livro de arte e monumentos para girar
const LIVRO = ['Capa do livro de arte', 'Os vinte e dois circuitos num mapa só', 'O traçado da Ladeira da Sé, com o perfil da subida', 'De que é feito um paralelepípedo do jogo', 'Amandinha de vários ângulos', 'As peças para montar o kart', 'O mapa com todas as ruas do jogo', 'Os catorze monumentos novos, em maquete', 'O desenho do som de cada bairro', 'Oito vozes comparadas numa frase'];
cada('livro', () => {
  const p = $('#paginas'); p.replaceChildren(...LIVRO.map((t, i) => { const im = new Image(); im.alt = t; im.loading = 'lazy'; im.width = 1205; im.height = 884; im.src = `pagina/livro/${i + 1}.jpg`; return im; }));
  p.onkeydown = e => { const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (d) { e.preventDefault(); p.scrollBy({ left: d * p.clientWidth * .7, behavior: calmo ? 'auto' : 'smooth' }); } };
});
cada('monumentos', () => {
  if (M) $('#n_lug').textContent = M.lugares.length;
  const caixa = $('#marcos'), mostra = Giro($('#g_marco')), L = (window.MARCOS_GIRO || []).map(id => (M ? M.lugares : []).find(l => l[0] === id)).filter(Boolean); if (!L.length) { $('#g_marco').hidden = true; return; }
  const escolhe = i => { const [id, nome, texto] = L[i], b = document.createElement('b'); b.className = 'gorda'; b.textContent = nome; $('#m_texto').replaceChildren(b, texto); [...caixa.children].forEach((x, k) => x.setAttribute('aria-pressed', k === i)); mostra(`pagina/marcos/${id}.webp`, nome); };
  caixa.replaceChildren(...L.map(([, nome], i) => { const b = document.createElement('button'), s = document.createElement('span'); s.textContent = nome; b.append(s); b.onclick = () => escolhe(i); return b; })); escolhe(0);
});
}
