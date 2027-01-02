{
const $ = s => document.querySelector(s);

// ---------------------------------------------------------------- pilotos: arquivo, nome, o que o narrador diz, cor
const PILOTOS = [
  ['passista', 'Passista', 'Passista! Ferveu!', '#d5232c'],
  ['amandinha', 'Amandinha', 'Amandinha! É na ponta do pé e no fundo do pedal!', '#1d5fd0'],
  ['mel', 'Mel Cabrita', 'Mel Cabrita! Língua pra fora e pé na tábua!', '#15803a'],
  ['passinho', 'MC Passinho', 'MC Passinho! Solta o brega funk, DJ!', '#e08a00'],
  ['governo', 'Zé do Governo', 'Zé do Governo! Ganhou a camisa e nunca mais tirou!', '#6a35a8'],
  ['boneco', 'Boneco Gigante', 'Boneco Gigante! Esse não cabe no retrovisor!', '#d5232c'],
  ['caranguejo', 'Caranguejo', 'Caranguejo! Hoje ele anda pra frente!', '#1d5fd0'],
  ['papangu', 'Papangu', 'Papangu! Quem será que está aí embaixo?', '#15803a'],
  ['ursa', 'La Ursa', 'La Ursa! Prepara o trocado, minha gente!', '#e08a00'],
  ['caboclo', 'Caboclo de Lança', 'Caboclo de Lança! Abre caminho!', '#6a35a8'],
  ['galo', 'Galo da Madrugada', 'Galo da Madrugada! Acordou a cidade inteira!', '#1d5fd0'],
  ['tubarao', 'Tubarão', 'Tubarão! Sai da água, minha gente!', '#d5232c'],
  ['quackbo', 'Quackbo', 'Quackbo! Missão dada é missão cumprida!', '#15803a'],
  ['sahur', 'Tung Tung Tung Sahur', 'Tung, tung, tung, Sahur! Esconde a janela!', '#1d5fd0'],
  ['capivara', 'Capivara do Capibaribe', 'Capivara do Capibaribe! Essa não se estressa com nada!', '#e08a00'],
  ['maestro', 'Maestro', 'Maestro! A orquestra já começou!', '#15803a'],
  ['boi', 'Bumba Meu Boi', 'Bumba Meu Boi! Abre a roda!', '#d5232c'],
  ['cangaceira', 'Cangaceira', 'Cangaceira! Quem viu, sai da frente!', '#6a35a8'],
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

// ---------------------------------------------------------------- o narrador: uma voz por vez
const som = new Audio(); let dono = null;
const cala = () => { if (dono) delete dono.dataset.toca; };
som.onended = som.onpause = cala;
function fala(botao, arquivo) {
  if (dono === botao && !som.paused) { som.pause(); return; }
  cala(); dono = botao; botao.dataset.toca = ''; som.src = `pagina/sons/${arquivo}.mp3`; som.play().catch(cala);
}
$('#grade').innerHTML = PILOTOS.map(([id, nome, , cor], i) => `<button style="background:${cor}" data-i="${i}"><img src="pagina/pilotos/${id}.webp" alt="" loading="lazy" width="300" height="300"><b>${nome}</b></button>`).join('');
$('#grade').onclick = e => { const b = e.target.closest('button'); if (!b) return; const p = PILOTOS[b.dataset.i]; const s = document.createElement('span'); s.textContent = p[2]; $('#fala').replaceChildren(s); fala(b, 'piloto_' + p[0]); };
$('#trilho').innerHTML = PISTAS.map(([id, nome, km, diz], i) => `<button data-i="${i}"><img src="pagina/pistas/${id}.jpg" alt="" loading="lazy" width="640" height="360"><span><b class="gorda">${nome}</b><small>${km}</small>${diz}</span></button>`).join('');
$('#trilho').onclick = e => { const b = e.target.closest('button'); if (b) fala(b, 'pista_' + PISTAS[b.dataset.i][0]); };
const risco = $('#onda i');
$('#ouvir').onclick = e => { fala(e.currentTarget, 'pista_ladeira_se'); requestAnimationFrame(segue); };
function segue() { const vai = dono === $('#ouvir') && !som.paused; risco.hidden = !vai; if (!vai) return; risco.style.left = `${(som.currentTime / (som.duration || 1)) * 100}%`; requestAnimationFrame(segue); }
const anda = d => $('#trilho').scrollBy({ left: d * Math.max(300, $('#trilho').clientWidth * .8), behavior: matchMedia('(prefers-reduced-motion:reduce)').matches ? 'auto' : 'smooth' });
$('#antes').onclick = () => anda(-1); $('#depois').onclick = () => anda(1);
$('#trilho').onkeydown = e => { if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') { e.preventDefault(); anda(e.key === 'ArrowRight' ? 1 : -1); } };

// ---------------------------------------------------------------- asfalto em cada horário
$('#barras').innerHTML = [['Manhã', 37], ['Meio-dia', 58], ['Tarde', 47], ['Pôr do sol', 39], ['Noite', 29]].map(([h, g]) => `<div>${h}<i style="width:${Math.round(g / 58 * 100)}%">${g} °C</i></div>`).join('');

// ---------------------------------------------------------------- perfil medido da Ladeira da Sé: altura a cada 20 m, desenhada no tamanho da tela para os nomes ficarem legíveis
const ALT = window.PERFIL || [];
const NOMES = [[90, 'Carmo', 1], [800, 'Alto da Sé, 57 m', 0], [1070, 'Misericórdia', 2], [1590, 'Prefeitura', 2], [2050, 'Varadouro', 0]];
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

// ---------------------------------------------------------------- procura de rua: a lista vem do mesmo arquivo que o jogo usa
const limpa = t => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
const R = window.RUAS, LUGAR = [], lista = $('#achadas'), busca = $('#busca'), mapa = $('#mapa');
for (let i = 0; R && i < R.ruas.length; i += 5) { const [n, b, m, x, z] = R.ruas.slice(i, i + 5); LUGAR.push({ nome: R.nomes[n], onde: `${R.bairros[b >> 1] || ''}${R.bairros[b >> 1] ? ', ' : ''}${b & 1 ? 'Olinda' : 'Recife'}`, m, x, z }); }
for (const r of LUGAR) { r.n = ' ' + limpa(r.nome); r.t = r.n + ' ' + limpa(r.onde); }
function acha(q) {
  const alvo = limpa(q), p = alvo.split(' ').filter(Boolean); if (!p.length) return [];
  return LUGAR.filter(r => p.every(w => r.t.includes(' ' + w))).map(r => [r.n === ' ' + alvo ? 0 : r.n.startsWith(' ' + alvo) ? 1 : r.n.includes(' ' + alvo) ? 2 : 3, -r.m, r]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).slice(0, 5).map(r => r[2]);
}
let achadas = [], qual = 0;
function mostra() {
  lista.replaceChildren(...achadas.map((r, i) => {
    const li = document.createElement('li'), b = document.createElement('button'), s = document.createElement('span'), n = document.createElement('b'), km = document.createElement('i');
    n.textContent = r.nome; s.append(n, r.onde); km.textContent = r.m < 1000 ? `${r.m} m` : `${(r.m / 1000).toFixed(1).replace('.', ',')} km`; b.append(s, km); b.setAttribute('aria-pressed', i === qual); b.onclick = () => { qual = i; mostra(); }; li.append(b); return li;
  }));
  if (!achadas.length) { const li = document.createElement('li'); li.textContent = limpa(busca.value) ? 'Não achei essa rua. Tente só uma parte do nome, como “aurora” ou “futuro”.' : 'Digite o nome da rua, ou só uma parte dele.'; lista.append(li); }
  centra();
}
// O mapa tem 2008 por 2598 pontos, com o meio em (900, 640) metros e 23.100 metros de altura.
function centra() {
  const img = mapa.querySelector('img'), alvo = $('#alvo'), L = mapa.clientWidth, A = mapa.clientHeight, H = L * 2598 / 2008, r = achadas[qual], e = H / 23100;
  const k = r ? 3.2 : A / H, x = r ? (r.x - 900) * e + L / 2 : L / 2, y = r ? (r.z - 640) * e + H / 2 : H / 2, prende = (v, t, j) => t * k <= j ? (j - t * k) / 2 : Math.min(0, Math.max(j - t * k, v));
  const tx = prende(L / 2 - x * k, L, L), ty = prende(A / 2 - y * k, H, A);
  img.style.transform = `translate(${tx}px,${ty}px) scale(${k})`; alvo.hidden = !r; alvo.style.left = `${tx + x * k}px`; alvo.style.top = `${ty + y * k}px`;
}
busca.oninput = () => { achadas = acha(busca.value); qual = 0; mostra(); };
achadas = acha(busca.value); mostra();
new ResizeObserver(centra).observe(mapa); new ResizeObserver(perfil).observe($('#perfil').parentElement);
}
