// O mapa do jogo, para andar com o dedo: 11.150 ruas, água, verde, relevo, as 22 pistas e os lugares famosos (dados de tools/16_pagina.py, mapa()).
window.FK.cada('mapa', () => {
const FK = window.FK, $ = FK.$, M = window.MAPA, R = window.RUAS, caixa = $('#mapa'), tela = caixa.querySelector('canvas'), c = tela.getContext('2d'), N = M.letras.length;
const limites = { x0: -11700, z0: -11600, x1: 12400, z1: 12300 };      // as duas cidades e um pouco em volta; além disso os dados do mapa rareiam

// ---------------------------------------------------------------- relevo: altura em meios metros, guardada só onde muda
const rel = M.relevo, ALT = new Float32Array(rel.nx * rel.nz); { const v = FK.num(rel.v); let k = 0, a = 0; for (let i = 0; i < rel.v.length; i++) { const q = v(i); if (q > 45) for (let j = 45; j < q; j++) ALT[k++] = a / 2; else { a += q - 22; ALT[k++] = a / 2; } } }
function altura(x, z) { const u = Math.max(0, Math.min(rel.nx - 1.001, (x - M.x0) / rel.passo - .5)), w = Math.max(0, Math.min(rel.nz - 1.001, (z - M.z0) / rel.passo - .5)), i = u | 0, j = w | 0, a = u - i, b = w - j, k = j * rel.nx + i; return (ALT[k] * (1 - a) + ALT[k + 1] * a) * (1 - b) + (ALT[k + rel.nx] * (1 - a) + ALT[k + rel.nx + 1] * a) * b; }
const chao = document.createElement('canvas'); chao.width = rel.nx; chao.height = rel.nz; { const q = chao.getContext('2d'), im = q.createImageData(rel.nx, rel.nz);
  for (let j = 0; j < rel.nz; j++) for (let i = 0; i < rel.nx; i++) { const k = j * rel.nx + i, h = ALT[k], dx = (ALT[k + (i < rel.nx - 1 ? 1 : 0)] - h) / rel.passo, dz = (ALT[k + (j < rel.nz - 1 ? rel.nx : 0)] - h) / rel.passo, luz = 1 + Math.max(-.42, Math.min(.5, (dx + dz) * 3.4)), t = Math.min(1, Math.max(0, h - 3) / 95), o = k * 4; im.data[o] = (23 + 66 * t) * luz; im.data[o + 1] = (48 + 58 * t) * luz; im.data[o + 2] = (122 + 62 * t) * luz; im.data[o + 3] = 255; } q.putImageData(im, 0, 0); }
const aneis = s => { const p = new Path2D(); for (const a of s ? s.split(' ') : []) for (const l of FK.linhas(a)) { for (let i = 0; i < l.p.length; i += 2) i ? p.lineTo(l.p[i], l.p[i + 1]) : p.moveTo(l.p[0], l.p[1]); } return p; };
const CHAO = [['verde', '#1f7a4c', .62], ['mangue', '#1f8f74', .8], ['areia', '#f0d592', 1], ['agua', '#2f7bea', 1]].map(([k, cor, a]) => [aneis(M.chao[k]), cor, a]);

// ---------------------------------------------------------------- ruas em quadrados de 2 km: só se desenha o que a janela mostra
const RUAS = M.ruas.split(' ').map(s => FK.linhas(s, true)), LADO = 2048, quadros = new Map();
for (const r of RUAS) for (const l of r) for (let a = 0; a < l.p.length - 2; a += 24) {
  const f = Math.min(l.p.length, a + 26), g = l.c < 2 ? 0 : l.c < 4 ? 1 : l.c === 15 ? 3 : 2, ch = `${Math.floor(l.p[a] / LADO)},${Math.floor(l.p[a + 1] / LADO)}`; let q = quadros.get(ch); if (!q) quadros.set(ch, q = { g: [0, 1, 2, 3].map(() => new Path2D()), x0: 1e9, z0: 1e9, x1: -1e9, z1: -1e9 });
  for (let i = a; i < f; i += 2) { const x = l.p[i], z = l.p[i + 1]; i === a ? q.g[g].moveTo(x, z) : q.g[g].lineTo(x, z); q.x0 = Math.min(q.x0, x); q.x1 = Math.max(q.x1, x); q.z0 = Math.min(q.z0, z); q.z1 = Math.max(q.z1, z); }
}
const trajeto = ls => { const p = new Path2D(); for (const l of ls) for (let i = 0; i < l.p.length; i += 2) i ? p.lineTo(l.p[i], l.p[i + 1]) : p.moveTo(l.p[0], l.p[1]); return p; };
const PISTAS = {}; for (const id in M.pistas) PISTAS[id] = FK.linhas(M.pistas[id]); const todas = trajeto(Object.values(PISTAS).flat());
const LUGARES = M.lugares.map(([id, nome, texto, x, z]) => ({ id, nome, texto, x, z })), ROT = Object.entries(M.rotulos).map(([b, [x, z, n]]) => ({ nome: R.bairros[b], x, z, n })).filter(q => q.nome).sort((a, b) => b.n - a.n);

// ---------------------------------------------------------------- desenho
const cam = { x: 900, z: -600, k: .03 }; let W = 0, H = 0, e = 1, sujo = false, alvo = null, kart = null, voo = null;
const kMin = () => Math.max(W / (limites.x1 - limites.x0), H / (limites.z1 - limites.z0)), prende = () => { cam.k = Math.max(kMin(), Math.min(1.6, cam.k)); const mx = W / 2 / cam.k, mz = H / 2 / cam.k, f = (v, a, b, m) => b - a < 2 * m ? (a + b) / 2 : Math.max(a + m, Math.min(b - m, v)); cam.x = f(cam.x, limites.x0, limites.x1, mx); cam.z = f(cam.z, limites.z0, limites.z1, mz); };
const suja = () => { if (!sujo) { sujo = true; requestAnimationFrame(desenha); } };
const px = (x, z) => [(x - cam.x) * cam.k + W / 2, (z - cam.z) * cam.k + H / 2];
function texto(t, x, y, tam, cor = '#fff', al = 'center') { c.font = `700 ${tam}px Barlow,system-ui,sans-serif`; c.textAlign = al; c.textBaseline = 'middle'; c.lineWidth = tam * .34; c.lineJoin = 'round'; c.strokeStyle = '#0a1030d9'; c.strokeText(t, x, y); c.fillStyle = cor; c.fillText(t, x, y); return c.measureText(t).width; }
// o que não muda com o kart (chão, ruas e pistas) fica pronto numa tela à parte, com sobra em volta: arrastar é só deslizar essa tela
const fundo = document.createElement('canvas'), d = fundo.getContext('2d'), SOBRA = 150, feito = { x: 0, z: 0, k: 0 }; let nitido = 0;
function base() {
  const k = cam.k, L = W + 2 * SOBRA, A = H + 2 * SOBRA, perto = Math.min(1, Math.max(0, (k - .03) / .1)); Object.assign(feito, cam); if (fundo.width !== Math.round(L * e) || fundo.height !== Math.round(A * e)) { fundo.width = Math.round(L * e); fundo.height = Math.round(A * e); }
  d.setTransform(1, 0, 0, 1, 0, 0); d.fillStyle = '#173078'; d.fillRect(0, 0, fundo.width, fundo.height); d.setTransform(e * k, 0, 0, e * k, e * (L / 2 - cam.x * k), e * (A / 2 - cam.z * k)); d.imageSmoothingEnabled = true; d.drawImage(chao, M.x0, M.z0, rel.nx * rel.passo, rel.nz * rel.passo);
  for (const [p, cor, a] of CHAO) { d.globalAlpha = a; d.fillStyle = cor; d.fill(p, 'evenodd'); } d.globalAlpha = 1; d.lineJoin = 'round'; d.lineCap = 'round';
  const a = [cam.x - L / 2 / k, cam.z - A / 2 / k, cam.x + L / 2 / k, cam.z + A / 2 / k], v = [...quadros.values()].filter(q => q.x0 < a[2] && q.x1 > a[0] && q.z0 < a[3] && q.z1 > a[1]);
  for (const [g, cor, m, w, al] of [[3, '#f3d9a0', .5, 4, .8], [2, '#a9bbf7', .5, 7.5, .42 + perto * .5], [1, '#d6e0ff', .8, 11, .8 + perto * .2], [0, '#fff', 1.3, 17, 1]]) { d.globalAlpha = al; d.strokeStyle = cor; d.lineWidth = Math.max(m / k, w); for (const q of v) d.stroke(q.g[g]); } d.globalAlpha = 1;
  const w = Math.max(3, Math.min(11, 15 * k)); for (const [cor, q] of [['#0a1030b0', w + 3], ['#ff8a1f', w]]) { d.strokeStyle = cor; d.lineWidth = q / k; d.stroke(todas); }
}
function desenha() {
  sujo = false; if (!W) return; const k = cam.k, r = k / (feito.k || 1e-9), dx = (feito.x - cam.x) * k, dz = (feito.z - cam.z) * k; clearTimeout(nitido);
  if (r < .7 || r > 1.45 || Math.abs(dx) > (W / 2 + SOBRA) * r - W / 2 || Math.abs(dz) > (H / 2 + SOBRA) * r - H / 2) base(); else if (r !== 1) nitido = setTimeout(() => { base(); suja(); }, 130);
  const q = k / feito.k, L = (W + 2 * SOBRA) * q, A = (H + 2 * SOBRA) * q; c.setTransform(e, 0, 0, e, 0, 0); c.drawImage(fundo, W / 2 + (feito.x - cam.x) * k - L / 2, H / 2 + (feito.z - cam.z) * k - A / 2, L, A);
  c.setTransform(e * k, 0, 0, e * k, e * (W / 2 - cam.x * k), e * (H / 2 - cam.z * k)); c.lineJoin = 'round'; c.lineCap = 'round'; const risca = (p, cor, w) => { c.strokeStyle = cor; c.lineWidth = w / k; c.stroke(p); };
  if (alvo) { const q = Math.max(6, Math.min(16, 17 * k)); risca(alvo.p, '#0a1030', q + 8); risca(alvo.p, '#fff', q + 4); risca(alvo.p, '#ffd21a', q); }
  c.setTransform(e, 0, 0, e, 0, 0); const ocupado = [], cabe = (x, y, l, h) => { if (x - l / 2 < 2 || x + l / 2 > W - 2 || y < 8 || y > H - 8) return false; for (const o of ocupado) if (Math.abs(o[0] - x) < (o[2] + l) / 2 + 5 && Math.abs(o[1] - y) < (o[3] + h) / 2 + 2) return false; ocupado.push([x, y, l, h]); return true; };
  if (kart) { const [x, y] = px(kart.x, kart.z); ocupado.push([x, y, 46, 46]); }
  for (const l of LUGARES) { const [x, y] = px(l.x, l.z); if (x < -9 || y < -9 || x > W + 9 || y > H + 9) continue; const r = Math.min(9, 4 + k * 34); c.beginPath(); c.arc(x, y, r + 2, 0, 7); c.fillStyle = '#fff'; c.fill(); ['#e4262c', '#ffd21a', '#1f64d6', '#1fa34a'].forEach((cor, i) => { c.beginPath(); c.moveTo(x, y); c.arc(x, y, r, i * Math.PI / 2 - .6, (i + 1) * Math.PI / 2 - .6); c.fillStyle = cor; c.fill(); }); l.sx = x; l.sy = y; l.q = r; ocupado.push([x, y, r * 2, r * 2]); }
  if (k > .16) for (const l of LUGARES) { if (l.sx === undefined) continue; const [x, y] = px(l.x, l.z); c.font = '700 14px Barlow,system-ui,sans-serif'; const s = c.measureText(l.nome).width; if (x > -s && x < W + s && cabe(x, y + l.q + 12, s, 15)) texto(l.nome, x, y + l.q + 12, 14, '#ffe680'); }
  if (k > .028 && k < .75) { const tam = k < .05 ? 13 : 15; for (const q of ROT.slice(0, k < .05 ? 22 : 999)) { const [x, y] = px(q.x, q.z); c.font = `700 ${tam}px Barlow,system-ui,sans-serif`; if (x > 0 && y > 0 && x < W && y < H && cabe(x, y, c.measureText(q.nome).width, tam)) texto(q.nome, x, y, tam, '#e9efff'); } }
  if (kart) { const [x, y] = px(kart.x, kart.z); carro(x, y, kart.a); }
}
function carro(x, y, a) {      // o kart visto de cima
  const r = (bx, by, w, h, cor, q = 2) => { c.fillStyle = cor; c.beginPath(); c.roundRect(bx - w / 2, by - h / 2, w, h, q); c.fill(); }; c.save(); c.translate(x, y); c.beginPath(); c.arc(0, 0, 23, 0, 7); c.fillStyle = '#0a103066'; c.fill(); c.rotate(a); c.scale(1.12, 1.12);
  for (const [u, v] of [[11, -9], [11, 9], [-10, -10], [-10, 10]]) r(u, v, 9, 6, '#0a1030'); r(0, 0, 28, 11, '#e4262c', 5); r(12, 0, 8, 8, '#ffd21a', 4); r(-13, 0, 4, 20, '#ffd21a', 1); r(-2, -7, 14, 4, '#ffd21a'); r(-2, 7, 14, 4, '#ffd21a'); c.beginPath(); c.arc(-2, 0, 5.4, 0, 7); c.fillStyle = '#5b2f1a'; c.fill(); c.lineWidth = 1.5; c.strokeStyle = '#fff'; c.stroke(); c.restore();
}

// ---------------------------------------------------------------- andar pelo mapa
function voa(x, z, k, t = 1000) { if (FK.calmo || !W) { Object.assign(cam, { x, z, k }); voo = null; prende(); suja(); return; }
  const de = { ...cam }, t0 = performance.now(), d = Math.hypot(x - cam.x, z - cam.z), alto = Math.min(Math.log(de.k), Math.log(k), Math.log(Math.min(W, H) / Math.max(1, d * 1.5))), meu = voo = {};
  const anda = ms => { if (voo !== meu) return; const u = Math.min(1, (ms - t0) / t), s = u * u * (3 - 2 * u), la = Math.log(de.k) * (1 - s) + Math.log(k) * s, baixa = Math.sin(Math.PI * u) ** 2 * Math.max(0, Math.min(Math.log(de.k), Math.log(k)) - alto); Object.assign(cam, { x: de.x + (x - de.x) * s, z: de.z + (z - de.z) * s, k: Math.exp(la - baixa) }); prende(); suja(); if (u < 1) requestAnimationFrame(anda); else voo = null; }; requestAnimationFrame(anda); }
const zoom = (f, x = W / 2, y = H / 2) => { voo = null; const mx = cam.x + (x - W / 2) / cam.k, mz = cam.z + (y - H / 2) / cam.k; cam.k = Math.max(kMin(), Math.min(1.6, cam.k * f)); cam.x = mx - (x - W / 2) / cam.k; cam.z = mz - (y - H / 2) / cam.k; prende(); suja(); };
const dedos = new Map(); let andou = 0, seguindo = false;
tela.onpointerdown = ev => { tela.setPointerCapture(ev.pointerId); dedos.set(ev.pointerId, [ev.offsetX, ev.offsetY]); if (dedos.size === 1) andou = 0; voo = null; };
tela.onpointermove = ev => { const a = dedos.get(ev.pointerId); if (!a) return; const b = [ev.offsetX, ev.offsetY];
  if (dedos.size === 1) { cam.x -= (b[0] - a[0]) / cam.k; cam.z -= (b[1] - a[1]) / cam.k; andou += Math.hypot(b[0] - a[0], b[1] - a[1]); if (andou > 6) seguindo = false; prende(); suja(); }
  else if (dedos.size === 2) { const o = [...dedos].find(q => q[0] !== ev.pointerId)[1], da = Math.hypot(a[0] - o[0], a[1] - o[1]), db = Math.hypot(b[0] - o[0], b[1] - o[1]); andou = 99; seguindo = false; if (da > 8) zoom(db / da, (b[0] + o[0]) / 2, (b[1] + o[1]) / 2); cam.x -= (b[0] - a[0]) / 2 / cam.k; cam.z -= (b[1] - a[1]) / 2 / cam.k; prende(); suja(); }
  dedos.set(ev.pointerId, b); };
tela.onpointerup = ev => { const um = dedos.size === 1; dedos.delete(ev.pointerId); if (um && andou < 6) toca(ev.offsetX, ev.offsetY); }; tela.onpointercancel = ev => dedos.delete(ev.pointerId);
tela.ondblclick = ev => zoom(2, ev.offsetX, ev.offsetY); tela.addEventListener('wheel', ev => { if (!ev.ctrlKey && !ev.metaKey && document.activeElement !== tela) return; ev.preventDefault(); zoom(Math.exp(-ev.deltaY * (ev.ctrlKey ? .01 : .0016)), ev.offsetX, ev.offsetY); }, { passive: false });
tela.onkeydown = ev => { const q = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[ev.key]; if (q) { cam.x += q[0] * 90 / cam.k; cam.z += q[1] * 90 / cam.k; voo = null; seguindo = false; prende(); suja(); } else if (ev.key === '+' || ev.key === '=') zoom(1.5); else if (ev.key === '-') zoom(1 / 1.5); else return; ev.preventDefault(); };
$('#perto').onclick = () => zoom(1.8); $('#longe').onclick = () => zoom(1 / 1.8); $('#tudo').onclick = () => { seguindo = false; voa(900, -600, kMin()); };
function toca(x, y) {
  const l = LUGARES.filter(q => q.sx !== undefined).map(q => [Math.hypot(q.sx - x, q.sy - y), q]).sort((a, b) => a[0] - b[0])[0]; if (l && l[0] < 20) { veLugar(l[1]); return; }
  const mx = cam.x + (x - W / 2) / cam.k, mz = cam.z + (y - H / 2) / cam.k; let melhor = 26 / cam.k, qual = -1;
  for (let i = 0; i < RUAS.length - 1; i++) for (const t of RUAS[i]) { const p = t.p; if (t.c === 15) continue; for (let j = 2; j < p.length; j += 2) { const ax = p[j - 2], az = p[j - 1]; if (Math.min(ax, p[j]) - melhor > mx || Math.max(ax, p[j]) + melhor < mx || Math.min(az, p[j + 1]) - melhor > mz || Math.max(az, p[j + 1]) + melhor < mz) continue; const ux = p[j] - ax, uz = p[j + 1] - az, u = Math.max(0, Math.min(1, ((mx - ax) * ux + (mz - az) * uz) / (ux * ux + uz * uz || 1))), d = Math.hypot(ax + ux * u - mx, az + uz * u - mz); if (d < melhor) { melhor = d; qual = i; } } }
  if (qual >= 0) { const r = LUGAR[qual]; busca.value = r.nome; achadas = [r, ...acha(r.nome).filter(q => q !== r)].slice(0, 4); vale = 0; lista(); veRua(r); }
}

// ---------------------------------------------------------------- a ficha: nome, ladeiras e o kart correndo
const perfil = $('#f_perfil'); let corre = null, P = null, ouve = () => {};
const comprido = p => { let s = 0; for (let i = 2; i < p.length; i += 2) s += Math.hypot(p[i] - p[i - 2], p[i + 1] - p[i - 1]); return s; }, doAvesso = p => { const q = []; for (let i = p.length - 2; i >= 0; i -= 2) q.push(p[i], p[i + 1]); return q; };
function emenda(ls) {      // junta os pedaços da rua que se encostam, sempre pelo mais reto, e devolve o maior caminho
  const R = ls.map(l => Array.from(l.p)).filter(p => p.length > 3).sort((a, b) => comprido(b) - comprido(a)), livre = R.map(() => true); let maior = null, c0 = 0;
  const segue = p => { for (;;) { const n = p.length, x = p[n - 2], z = p[n - 1], ux = x - p[n - 4], uz = z - p[n - 3], u = Math.hypot(ux, uz) || 1; let melhor = 0, qual = -1, vem = null;
    R.forEach((r, i) => { if (!livre[i]) return; for (const q of [r, doAvesso(r)]) { const gx = q[0] - x, gz = q[1] - z, v = Math.hypot(gx, gz); if (v > 25) continue; const vx = q[2] - q[0], vz = q[3] - q[1], k = (ux * vx + uz * vz) / u / (Math.hypot(vx, vz) || 1);      // um vão curto é um pedacinho que ficou no nome do bairro vizinho
        if (v < 1 ? k < .2 : k < .8 || (gx * ux + gz * uz) / u / v < .8) continue; const nota = k + (v < 1 ? 2 : 1 - v / 50); if (nota > melhor) { melhor = nota; qual = i; vem = q; } } });
    if (qual < 0) return p; livre[qual] = false; p = p.concat(Math.hypot(vem[0] - x, vem[1] - z) < 1 ? vem.slice(2) : vem); } };
  R.forEach((r, i) => { if (!livre[i]) return; livre[i] = false; const p = doAvesso(segue(doAvesso(segue(r)))), c = comprido(p); if (c > c0) { c0 = c; maior = p; } }); return maior;
}
function caminho(ls) {      // o maior caminho da rua, com a distância e a altura a cada dez metros
  const m = emenda(ls); if (!m) return null; const c0 = comprido(m);
  const n = Math.max(8, Math.min(600, Math.round(c0 / 10))), x = [], z = []; let s = 0, j = 2, seg = Math.hypot(m[2] - m[0], m[3] - m[1]); for (let i = 0; i <= n; i++) { const t = c0 * i / n; while (t > s + seg && j < m.length - 2) { s += seg; j += 2; seg = Math.hypot(m[j] - m[j - 2], m[j + 1] - m[j - 1]); } const u = seg ? Math.min(1, (t - s) / seg) : 0; x.push(m[j - 2] + (m[j] - m[j - 2]) * u); z.push(m[j - 1] + (m[j + 1] - m[j - 1]) * u); }
  const cru = x.map((q, i) => altura(q, z[i])), d = c0 / n, r = Math.max(1, Math.round(30 / d)), h = cru.map((_, i) => { let a = 0, b = 0; for (let q = -r; q <= r; q++) { const k = Math.max(0, Math.min(n, i + q)), w = r + 1 - Math.abs(q); a += cru[k] * w; b += w; } return a / b; });
  return { c: c0, n, d, x, z, h, lo: Math.min(...h), hi: Math.max(...h) };
}
function ladeira(p) { const sobe = p.hi - p.lo, j = Math.max(1, Math.round(60 / p.d)); let g = 0; for (let i = j; i <= p.n; i++) g = Math.max(g, Math.abs(p.h[i] - p.h[i - j]) / (j * p.d)); return sobe < 5 ? 'plana' : `${Math.round(sobe)} m de desnível${g >= .03 ? `, com ladeira de até ${Math.round(g * 100)}%` : ''}`; }
function risco() {      // perfil da rua, com o kart em cima
  if (!P) return; perfil.style.height = P.hi - P.lo < 5 ? '66px' : ''; const L = perfil.clientWidth, A = perfil.clientHeight; if (!L) return; const e0 = Math.max(12, P.hi - P.lo), y = h => A - 16 - (h - P.lo) / e0 * Math.max(20, A - 60), x = i => i / P.n * L; let s = ''; for (let i = 0; i <= P.n; i++) s += `${x(i).toFixed(1)},${y(P.h[i]).toFixed(1)} `;
  perfil.setAttribute('viewBox', `0 0 ${L} ${A}`); const ih = P.h.indexOf(P.hi), tx = Math.max(34, Math.min(L - 34, x(ih)));
  perfil.innerHTML = `<polygon points="0,${A} ${s}${L},${A}" fill="#1d5fd0"/><polyline points="${s}" fill="none" stroke="#ffd21a" stroke-width="4" stroke-linejoin="round"/>${P.hi - P.lo < 5 ? '' : `<text x="${tx}" y="${y(P.hi) - 14}" text-anchor="middle" font-size="18" fill="#fff">${Math.round(P.hi)} m</text>`}<g id="f_kart"><rect x="-13" y="-13" width="26" height="8" rx="4" fill="#e4262c"/><circle cx="-2" cy="-16" r="5" fill="#5b2f1a" stroke="#fff" stroke-width="1.5"/><circle cx="-9" cy="-5" r="5" fill="#0a1030" stroke="#fff" stroke-width="1.5"/><circle cx="9" cy="-5" r="5" fill="#0a1030" stroke="#fff" stroke-width="1.5"/></g>`;
  perfil.setAttribute('aria-label', `Perfil da rua: de ${Math.round(P.lo)} a ${Math.round(P.hi)} metros de altura`); poe(corre ? corre.u : 0);
}
function poe(u) { const t = Math.max(0, Math.min(.9999, u)) * P.n, i = t | 0, f = t - i, j = Math.min(P.n, i + 1), a = Math.max(0, i - 1), b = Math.min(P.n, i + 2); kart = { x: P.x[i] + (P.x[j] - P.x[i]) * f, z: P.z[i] + (P.z[j] - P.z[i]) * f, a: Math.atan2(P.z[b] - P.z[a], P.x[b] - P.x[a]) };
  const g = perfil.querySelector('#f_kart'); if (g) { const L = perfil.clientWidth, A = perfil.clientHeight, e0 = Math.max(12, P.hi - P.lo), y = h => A - 16 - (h - P.lo) / e0 * Math.max(20, A - 60), an = Math.atan2(y(P.h[b]) - y(P.h[a]), (b - a) / P.n * L) * 57.3; g.setAttribute('transform', `translate(${(t / P.n * L).toFixed(1)} ${(y(P.h[i] + (P.h[j] - P.h[i]) * f) - 1).toFixed(1)}) rotate(${an.toFixed(1)})`); } suja(); }
let vendo = false; function larga(espera_ = 0) {
  if (!P) return; const meu = corre = { u: 0 }; poe(0); if (FK.calmo) return; const T = Math.max(3.2, Math.min(13, P.c / 70)) * 1000; let t0 = null, feito = 0;
  const anda = ms => { if (corre !== meu) return; if (t0 === null) t0 = ms; const d = Math.min(50, ms - t0); t0 = ms; if (vendo) feito += d; const u = Math.max(0, Math.min(1, (feito - espera_) / T)); meu.u = u < .5 ? 2 * u * u * .5 + u * .5 : 1 - ((1 - u) * .5 + 2 * (1 - u) * (1 - u) * .5); poe(meu.u); if (seguindo && !voo) { cam.x += (kart.x - cam.x) * .12; cam.z += (kart.z - cam.z) * .12; prende(); } if (u < 1) requestAnimationFrame(anda); }; requestAnimationFrame(anda);
}
function ficha(nome, onde, ls, aoOuvir, rotulo, k) {
  alvo = ls ? { p: trajeto(ls) } : null; P = ls ? caminho(ls) : null; $('#f_nome').textContent = nome; $('#f_onde').textContent = onde + (P ? `. ${ladeira(P)}.`.replace(/\. (.)/, (_, q) => '. ' + q.toUpperCase()) : ''); perfil.style.display = P ? '' : 'none'; $('#f_corre').style.display = P ? '' : 'none'; $('#f_ouvir').hidden = !aoOuvir; $('#f_ouvir').firstChild.textContent = rotulo || 'Ouvir'; ouve = aoOuvir || (() => {}); kart = null; corre = null;
  if (P) { let a = 1e9, b = 1e9, d = -1e9, f = -1e9; for (const l of ls) for (let i = 0; i < l.p.length; i += 2) { a = Math.min(a, l.p[i]); d = Math.max(d, l.p[i]); b = Math.min(b, l.p[i + 1]); f = Math.max(f, l.p[i + 1]); } const kk = k || Math.max(.05, Math.min(.62, .74 * W / Math.max(60, d - a), .74 * H / Math.max(60, f - b))); seguindo = (d - a) * kk > W || (f - b) * kk > H; seguindo ? voa(P.x[0], P.z[0], kk) : voa((a + d) / 2, (b + f) / 2, kk); risco(); larga(700); }
}
const chave = t => limpa(t).replace(/ /g, '_');
function veRua(r) { const km = r.m < 1000 ? `${r.m} m` : `${(r.m / 1000).toFixed(1).replace('.', ',')} km`; ficha(r.nome, `${r.onde}, ${km}`, RUAS[r.i].filter(l => l.c !== 15).length ? RUAS[r.i] : null, r.bairro && window.SONS && window.SONS.bairros[chave(r.bairro)] ? b => FK.falaDe(b, 'bairros', chave(r.bairro)) : null, 'Ouvir o bairro'); }
function veLugar(l) { busca.value = ''; achadas = []; lista(); ficha(l.nome, l.texto, null, window.SONS && window.SONS.lugares[l.id] ? b => FK.falaDe(b, 'lugares', l.id) : null, 'Ouvir o narrador'); voa(l.x, l.z, Math.max(cam.k, .3)); }
FK.vePista = ([id, nome, km]) => { if (!W) mede(); busca.value = ''; achadas = []; lista(); ficha(nome, km, PISTAS[id], b => FK.voz.toca(b, 'pista_' + id), 'Ouvir a apresentação'); };
FK.procura = (rua, bairro) => { if (!W) mede(); const r = LUGAR.find(r => r.nome === rua && r.bairro === bairro); busca.value = rua; achadas = acha(rua).filter(q => q !== r); if (r) achadas.unshift(r); achadas.length = Math.min(4, achadas.length); vale = 0; lista(); if (achadas.length) veRua(achadas[0]); };
$('#f_ouvir').onclick = ev => ouve(ev.currentTarget); $('#f_corre').onclick = () => larga();

// ---------------------------------------------------------------- procura de rua: a lista vem do mesmo arquivo que o jogo usa
const limpa = t => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim(), LUGAR = [], busca = $('#busca'), ul = $('#achadas');
for (let i = 0; i < R.ruas.length; i += 5) { const [n, b, m, x, z] = R.ruas.slice(i, i + 5), bairro = R.bairros[b >> 1] || ''; LUGAR.push({ i: i / 5, nome: R.nomes[n], bairro, onde: `${bairro}${bairro ? ', ' : ''}${b & 1 ? 'Olinda' : 'Recife'}`, m, x, z }); }
for (const r of LUGAR) { r.n = ' ' + limpa(r.nome); r.t = r.n + ' ' + limpa(r.onde); }
function acha(q) { const a = limpa(q), p = a.split(' ').filter(Boolean); if (!p.length) return []; return LUGAR.filter(r => p.every(w => r.t.includes(' ' + w))).map(r => [r.n === ' ' + a ? 0 : r.n.startsWith(' ' + a) ? 1 : r.n.includes(' ' + a) ? 2 : 3, -r.m, r]).sort((x, y) => x[0] - y[0] || x[1] - y[1]).slice(0, 4).map(r => r[2]); }
let achadas = [], vale = 0;
function lista() {
  ul.replaceChildren(...achadas.map((r, i) => { const li = document.createElement('li'), b = document.createElement('button'), s = document.createElement('span'), n = document.createElement('b'), km = document.createElement('i'); n.textContent = r.nome; s.append(n, r.onde); km.textContent = r.m < 1000 ? `${r.m} m` : `${(r.m / 1000).toFixed(1).replace('.', ',')} km`; b.append(s, km); b.setAttribute('aria-pressed', i === vale); b.onclick = () => { vale = i; lista(); ul.children[i].firstChild.focus({ preventScroll: true }); veRua(r); }; li.append(b); return li; }));
  if (!achadas.length) { const li = document.createElement('li'); li.textContent = limpa(busca.value) ? 'Não achei essa rua. Tente só uma parte do nome, como “aurora” ou “futuro”.' : 'Digite o nome da rua, ou só uma parte dele.'; ul.append(li); }
}
let pressa = 0; busca.oninput = () => { achadas = acha(busca.value); vale = 0; lista(); clearTimeout(pressa); pressa = setTimeout(() => { if (achadas.length) veRua(achadas[0]); }, 350); };
function mede() { const a = !W; e = Math.min(2, devicePixelRatio || 1); W = tela.clientWidth; H = tela.clientHeight; tela.width = W * e; tela.height = H * e; feito.k = 0; if (a && W) { prende(); achadas = acha(busca.value); lista(); if (achadas.length) { const t = FK.calmo; FK.calmo = true; veRua(achadas[0]); FK.calmo = t; if (!t) larga(500); } } prende(); suja(); }
new ResizeObserver(() => { mede(); risco(); }).observe(tela); FK.visivel(tela, v => { vendo = v; if (v) suja(); }); mede(); if (document.fonts) document.fonts.ready.then(suja);
});
