// node imprime.js livro.html saida.pdf [pasta_png] : confere os blocos, imprime em 300 x 220 mm e, se pedido, fotografa cada página
const { chromium } = require('playwright'), path = require('path'), fs = require('fs');
(async () => {
  const b = await chromium.launch(), p = await b.newPage({ viewport: { width: 1134, height: 832 }, deviceScaleFactor: +(process.env.DPR || 1) });
  await p.goto('file://' + path.resolve(process.argv[2]), { waitUntil: 'load', timeout: 240000 });
  const falhas = await p.evaluate(async () => {
    await document.fonts.ready; const r = [];
    for (const i of document.images) { if (!i.complete) await new Promise(q => { i.onload = i.onerror = q; }); if (!i.naturalWidth) r.push('imagem quebrada ' + i.src); }
    document.querySelectorAll('.pg').forEach((g, n) => {
      const G = g.getBoundingClientRect(), T = [...g.querySelectorAll('.t')], F = [...g.querySelectorAll('.f')], R = e => e.getBoundingClientRect(), nome = e => (e.innerText || e.className).slice(0, 40).replace(/\n/g, ' ');
      const bate = (a, c) => Math.min(a.right, c.right) - Math.max(a.left, c.left) > 2 && Math.min(a.bottom, c.bottom) - Math.max(a.top, c.top) > 2;
      T.forEach((e, k) => { const a = R(e); if (a.bottom > G.bottom - 12 || a.right > G.right - 8 || a.left < G.left + 8 || a.top < G.top + 8) if (!e.dataset.livre) r.push(`p${n + 1} fora da página: ${nome(e)}`);
        if (e.scrollWidth > e.clientWidth + 2) r.push(`p${n + 1} texto mais largo que o bloco: ${nome(e)}`);
        T.slice(k + 1).forEach(o => { if (bate(a, R(o))) r.push(`p${n + 1} texto sobre texto: ${nome(e)} / ${nome(o)}`); });
        if (!e.dataset.sobre) F.forEach(o => { if (!o.dataset.fundo && bate(a, R(o))) r.push(`p${n + 1} texto sobre imagem: ${nome(e)}`); }); });
    }); return r; });
  falhas.forEach(f => console.log('AVISO', f)); console.log(falhas.length ? falhas.length + ' avisos' : 'Conferência sem avisos');
  if (process.argv[4]) { fs.mkdirSync(process.argv[4], { recursive: true }); const g = await p.$$('.pg'); for (let i = 0; i < g.length; i++) await g[i].screenshot({ path: `${process.argv[4]}/p${String(i + 1).padStart(3, '0')}.png` }); }
  await p.pdf({ path: process.argv[3], width: '300mm', height: '220mm', printBackground: true, preferCSSPageSize: true, timeout: 600000 }); await b.close();
})().catch(e => { console.error(e); process.exit(1); });
