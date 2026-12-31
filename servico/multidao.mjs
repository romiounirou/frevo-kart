// Uma multidão de mentira toca em "Jogar agora": node multidao.mjs [pessoas] [em quantos segundos] [semente]
// Cada pessoa segue as mesmas regras do jogo (scripts/rede.gd: joga_agora, _boas, _tenta_sala, junta, _anda_sozinha), contra o serviço de verdade.
// Só a corrida e o caminho entre os aparelhos são de mentira: entrar numa sala leva de 0,5 a 2 s, e uma corrida dura CORRIDA segundos.
import { setTimeout as dorme } from "node:timers/promises";
const [N = 40, EM = 10, semente = 1, DURA = 75] = process.argv.slice(2).map(Number); const { serve } = await import("./em_casa.mjs"); const casa = await serve(0, { SALAS: "nao" }); const url = `http://127.0.0.1:${casa.srv.address().port}`;
let sm = semente * 2654435761 >>> 0; const acaso = () => { sm = (sm + 0x6d2b79f5) >>> 0; let t = sm; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const MAX = 8, TENTA = 5, ESPERA = [4, 7, 10, 15, 20], ANDA = { primeira: 40, outra: 25, chegou: 12, prontos: 5 }, CORRIDA = 100;
const t0 = Date.now(); const ag = () => (Date.now() - t0) / 1000; const conta = { pedidos: 0, ligacoes: 0, recusas: {}, tentativas: [] }; const embaralha = (l) => { for (let i = l.length - 1; i > 0; i--) { const j = Math.floor(acaso() * (i + 1)); [l[i], l[j]] = [l[j], l[i]]; } return l; };
class Pessoa {
  constructor(n) { this.n = n; this.fui = new Set(); this.ws = null; this.papel = ""; this.nj = 0; this.tj = 0; this.gente = new Map(); this.fase = "sala"; this.larga = 0; this.num = 0; this.acompanhada = null; this.so = 0; this.trocas = 0; }
  async joga() { this.toque = ag(); await this.busca(); }
  async lista() { conta.pedidos++; await dorme(60 + acaso() * 240); try { return (await (await fetch(url + "/salas")).json()).salas; } catch { return null; } }
  boas(l) { return embaralha(l.filter((s) => s.gente < MAX && !this.fui.has(s.c))).sort((a, b) => (a.fase !== b.fase ? (a.fase === "sala" ? -1 : 1) : b.gente - a.gente)); }
  async busca() { this.papel = "busca"; const l = this.boas(await this.lista() || []); if (this.papel !== "busca") return; if (l.length && this.fui.size < TENTA) return this.tenta(l[0].c); await this.abre(); }
  liga(onde, diz) {
    conta.ligacoes++; const ws = new WebSocket(`${url.replace("http", "ws")}/sala/${onde}?p=2&v=1.9`); this.ws = ws; ws.onerror = () => { };
    ws.onmessage = (e) => { if (ws !== this.ws || typeof e.data !== "string" || e.data === "q") return; const m = JSON.parse(e.data); if (m.t === "vivo?") return ws.send('{"t":"vivo"}'); diz(m); };
    ws.onclose = (e) => { if (ws === this.ws) this.caiu(e.code); }; return ws;
  }
  larga_fio(tchau = "") { const w = this.ws; this.ws = null; if (!w) return; if (tchau && w.readyState === 1) w.send(JSON.stringify({ t: tchau })); setTimeout(() => w.close(), 50); }
  caiu(n) { conta.recusas[n] = (conta.recusas[n] || 0) + 1; this.ws = null; clearTimeout(this.prazo); this.so_agora(); this.busca(); }
  tenta(c) {
    this.fui.add(c); this.papel = "tenta"; this.trocas++; this.prazo = setTimeout(() => { this.larga_fio("tchau"); this.caiu("prazo"); }, 12e3);
    this.liga(c, (m) => {
      if (m.t === "sala") setTimeout(() => { if (this.papel === "tenta" && this.ws?.readyState === 1) this.ws.send(JSON.stringify({ t: "para", a: 1, d: { bate: this.n } })); }, 500 + acaso() * 1500);
      else if (m.t === "vem" && m.d.sim) { clearTimeout(this.prazo); this.papel = "convidado"; this.dono = m.d.sim; this.com(); }
      else if (m.t === "vem" && m.d.nao) { this.larga_fio("tchau"); this.caiu("cheia"); }
      else if (m.t === "vem" && m.d.larga) this.correu ??= ag();
    });
  }
  async abre() {
    this.papel = "dono"; this.gente = new Map(); this.fase = "sala"; this.larga = 0; this.tj = 0; this.mostrei = ""; this.cod = "";
    this.liga("nova", (m) => {
      if (m.t === "sala") this.cod = m.c;
      else if (m.t === "vem" && m.d.bate) { const sim = this.papel === "dono" && this.gente.size + 1 < MAX; if (sim) { this.gente.set(m.de, m.d.bate); this.com(); if (this.larga) this.larga = Math.max(this.larga, ag() + ANDA.chegou); } this.ws.send(JSON.stringify({ t: "para", a: m.de, d: sim ? { sim: this.n } : { nao: 1 } })); }
      else if (m.t === "sai") this.gente.delete(m.id);
    });
  }
  com() { this.acompanhada ??= ag() - this.toque; }
  so_agora() { this.papel = ""; }
  passo(d) {      // uma vez por segundo, como _olha_sala()
    if (this.papel !== "dono" || !this.cod || this.ws?.readyState !== 1) return; const n = this.gente.size + 1;
    if (this.fase === "corrida" && ag() > this.acaba) { this.fase = "sala"; this.larga = 0; this.num++; }
    if (this.fase === "sala" && n > 1) { this.larga ||= ag() + (this.num ? ANDA.outra : ANDA.primeira); if (ag() >= this.larga) { this.fase = "corrida"; this.acaba = ag() + CORRIDA; this.correu ??= ag(); for (const i of this.gente.keys()) this.ws.send(JSON.stringify({ t: "para", a: i, d: { larga: 1 } })); } } else this.larga = 0;
    const v = JSON.stringify({ gente: n, fase: this.fase }); if (v !== this.mostrei) { this.mostrei = v; this.ws.send(JSON.stringify({ t: "mostra", d: { piloto: "ursa", modo: "rapida", pista: "olinda", gente: n, fase: this.fase } })); }
    if (n > 1 || this.fase !== "sala") { this.tj = 0; return; }
    this.tj += d; if (this.tj < ESPERA[Math.min(this.nj, 4)]) return; this.tj = 0; this.nj++;
    this.lista().then((l) => { if (!l || this.papel !== "dono" || this.gente.size || this.fase !== "sala") return; this.fui = new Set([this.cod]); const b = this.boas(l).filter((s) => s.fase === "sala" && (s.gente > 1 || s.c < this.cod)); if (b.length) { this.larga_fio("fecha"); this.tenta(b[0].c); } });
  }
}
const P = Array.from({ length: N }, (_, i) => new Pessoa(i + 1)); for (const p of P) setTimeout(() => p.joga(), acaso() * EM * 1000); const passa = setInterval(() => P.forEach((p) => p.passo(1)), 1000);
const foto = () => { const s = P.filter((p) => p.papel === "dono"); return `${s.length} salas [${s.map((p) => p.gente.size + 1).sort((a, b) => b - a).join(" ")}], sozinhas ${s.filter((p) => !p.gente.size).length}, procurando ${P.filter((p) => ["busca", "tenta"].includes(p.papel)).length}`; };
for (const x of [5, 10, 15, 20, 30, 45, 60, 90, 120].filter((x) => x <= DURA)) { await dorme(Math.max(0, x * 1000 - (Date.now() - t0))); console.log(`${String(x).padStart(4)} s: ${foto()}`); }
clearInterval(passa); const l = P.map((p) => p.acompanhada ?? Infinity).sort((a, b) => a - b); const q = (x) => l[Math.min(l.length - 1, Math.floor(l.length * x))].toFixed(1); const c = P.map((p) => (p.correu ?? Infinity) - p.toque).sort((a, b) => a - b);
console.log(`${N} pessoas em ${EM} s: companhia em ${q(.5)} s (metade), ${q(.9)} s (90%), ${q(.999)} s (última); sem companhia ${l.filter((x) => x === Infinity).length}`);
console.log(`na rua em ${c[Math.floor(N / 2)].toFixed(1)} s (metade), ${c[N - 1].toFixed(1)} s (última); trocas de sala por pessoa ${(P.reduce((s, p) => s + p.trocas, 0) / N).toFixed(1)}, no pior caso ${Math.max(...P.map((p) => p.trocas))}; pedidos por pessoa ${((conta.pedidos + conta.ligacoes) / N).toFixed(1)}; recusas ${JSON.stringify(conta.recusas)}`);
process.exit(0);
