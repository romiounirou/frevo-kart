// O mesmo serviço de códigos numa máquina sua, só com o Node (20 ou mais novo), sem instalar nada:
//   node em_casa.mjs [porta] [--tunel]
// Ele imita o pedacinho da Cloudflare de que o src/index.js precisa e ainda responde ao STUN (UDP 3478), que diz a cada aparelho qual é o endereço dele visto de fora.
// Com --tunel e o programa cloudflared instalado, a máquina ganha um endereço na internet sem conta e sem mexer no roteador; ele muda a cada vez, e vale enquanto isto estiver aberto.
// Sem --tunel, para o mundo alcançar esta máquina, a porta escolhida (TCP) e a 3478 (UDP) têm de estar abertas no roteador, e o endereço dela tem de ser público.
// As salas abertas ficam também num arquivo ao lado deste: se o serviço reiniciar, os códigos continuam valendo.
// Variáveis: PORTA_STUN, IP_STUN, STUN, TURN_URLS, TURN_SEGREDO (coturn com static-auth-secret), CARONA=nao, CERTIFICADO e CHAVE (arquivos, para https), SALAS (o arquivo das salas, ou nao).
import http from "node:http"; import https from "node:https"; import dgram from "node:dgram"; import { isIP } from "node:net"; import { createHash } from "node:crypto"; import { readFileSync, realpathSync, renameSync, writeFileSync } from "node:fs"; import { dirname, join } from "node:path"; import { pathToFileURL } from "node:url"; import { spawn } from "node:child_process";

// ---------------------------------------------------------------- WebSocket (RFC 6455): o bastante para o jogo e para navegadores
const MAIOR = 1 << 17;      // bytes numa mensagem; as do jogo não passam da metade
const ligadas = new Set();
/** O jogo dá sinal a cada 20 s. Quem calou há mais de 75 caiu sem se despedir (bateria, túnel, roteador) e, sem isto, ficaria "na sala" por horas.
 *  Conta o que chega, não o que sai: falar com um morto não o mantém vivo. Quem já foi desligado tem só um instante para soltar o fio. */
const varre = () => { const ag = Date.now(); for (const t of ligadas) if (ag - t.ouvi > (t.aberta ? 75e3 : 10e3)) t.fio.destroy(); };
class Tomada {
  constructor() { this.par = null; this.fio = null; this.anexo = null; this.marcas = []; this.dono = null; this.espera = []; this.aberta = true; this.ouvi = 0; }
  accept() { }
  serializeAttachment(x) { this.anexo = structuredClone(x); }
  deserializeAttachment() { return this.anexo; }
  send(x) { if (!this.aberta) throw new Error("fechada"); this.quadro(typeof x === "string" ? 1 : 2, typeof x === "string" ? Buffer.from(x) : Buffer.from(x.buffer ?? x, x.byteOffset ?? 0, x.byteLength)); }
  close(n = 1000, m = "") { if (!this.aberta) return; this.aberta = false; const b = Buffer.alloc(2 + Buffer.byteLength(m)); b.writeUInt16BE(n); b.write(m, 2); this.quadro(8, b); if (this.fio) this.fio.end(); else this.espera.push(null); }
  quadro(op, b) {
    const n = b.length; const h = n < 126 ? Buffer.from([0x80 | op, n]) : n < 65536 ? Buffer.from([0x80 | op, 126, n >> 8, n & 255]) : Buffer.concat([Buffer.from([0x80 | op, 127, 0, 0, 0, 0]), Buffer.from([n >>> 24, n >> 16 & 255, n >> 8 & 255, n & 255])]);
    const q = Buffer.concat([h, b]); if (!this.fio) this.espera.push(q); else if (this.fio.writableLength > 4 << 20) this.fio.destroy(); else this.fio.write(q);      // quem não lê o que recebe não enche a memória daqui
  }
  /** Liga esta ponta ao cabo de verdade. */
  liga(fio) {
    this.fio = fio; this.ouvi = Date.now(); for (const q of this.espera.splice(0)) if (q) fio.write(q); else fio.end();
    let r = Buffer.alloc(0); let partes = []; let tipo = 0; const sumiu = () => { if (this.foi) return; this.foi = true; this.aberta = false; this.dono?.saiu(this); };
    if (fio.destroyed) return sumiu();      // desistiu antes de a porta abrir
    ligadas.add(this); fio.on("close", () => { ligadas.delete(this); sumiu(); }); fio.on("error", sumiu); fio.on("end", () => { fio.end(); sumiu(); }); fio.on("data", (d) => {
      this.ouvi = Date.now(); r = Buffer.concat([r, d]);
      for (;;) {
        if (r.length < 2) return; const op = r[0] & 15; let n = r[1] & 127; let i = 2; if (!(r[1] & 128)) return fio.destroy();
        if (n === 126) { if (r.length < 4) return; n = r.readUInt16BE(2); i = 4; } else if (n === 127) { if (r.length < 10) return; n = Number(r.readBigUInt64BE(2)); i = 10; }
        if (n > MAIOR) return fio.destroy(); if (r.length < i + 4 + n) return; const k = r.subarray(i, i + 4); const b = Buffer.from(r.subarray(i + 4, i + 4 + n)); for (let j = 0; j < n; j++) b[j] ^= k[j & 3]; const fim = r[0] & 128; r = r.subarray(i + 4 + n);
        if (op === 8) { if (this.aberta) this.close(n >= 2 ? b.readUInt16BE(0) : 1000); fio.end(); sumiu(); return; } if (op === 9) { this.quadro(10, b); continue; } if (op === 10) continue;
        if (op) { tipo = op; partes = [b]; } else partes.push(b); if (!this.aberta || partes.length > 64 || partes.reduce((a, x) => a + x.length, 0) > MAIOR) return fio.destroy();
        if (!fim) continue; const t = Buffer.concat(partes); partes = [];
        this.dono?.chegou(this, tipo === 1 ? t.toString() : t.buffer.slice(t.byteOffset, t.byteOffset + t.length));
      }
    });
  }
}
globalThis.WebSocketPair = class { constructor() { const fora = new Tomada(); const dentro = new Tomada(); fora.par = dentro; this[0] = fora; this[1] = dentro; } };
globalThis.WebSocketRequestResponsePair = class { constructor(a, b) { this.a = a; this.b = b; } };
const Resposta = globalThis.Response; globalThis.Response = class extends Resposta { constructor(b, i) { if (i?.status === 101) { super(null, { status: 200 }); this.webSocket = i.webSocket; } else super(b, i); } };

// ---------------------------------------------------------------- Durable Object: um objeto por nome, com memória, despertador e ligações
class Gaveta {
  constructor(dono) { this.m = new Map(); this.dono = dono; this.d = null; this.hora = 0; }
  async get(k) { return structuredClone(this.m.get(k)); } async put(k, v) { this.m.set(k, structuredClone(v)); this.dono.mudou(); } async delete(k) { this.dono.mudou(); return this.m.delete(k); } async deleteAll() { this.m.clear(); this.dono.mudou(); }
  async list({ prefix = "", limit = 1000 } = {}) { return new Map([...this.m].filter(([k]) => k.startsWith(prefix)).slice(0, limit)); }
  async setAlarm(t) { this.hora = t; clearTimeout(this.d); this.d = setTimeout(() => this.dono.o.alarm().catch((e) => console.error("serviço:", e)), Math.max(0, t - Date.now())); this.d.unref(); } async deleteAlarm() { clearTimeout(this.d); }
}
class Objeto {
  constructor(Classe, env, mudou = () => { }) { this.mudou = mudou; this.ws = new Set(); this.storage = new Gaveta(this); this.auto = null; this.uso = 0; this.o = new Classe(this, env); }
  vazio() { return !this.uso && !this.ws.size && !this.storage.m.size; }
  abort() { for (const w of this.ws) w.fio?.destroy(); }
  setWebSocketAutoResponse(p) { this.auto = p; }
  acceptWebSocket(w, marcas = []) { w.marcas = marcas; w.dono = this; this.ws.add(w); }
  getWebSockets(m) { return [...this.ws].filter((w) => w.aberta && (m === undefined || w.marcas.includes(m))); }
  chegou(w, x) { if (!w.aberta) return; if (this.auto && x === this.auto.a) return w.send(this.auto.b); Promise.resolve(this.o.webSocketMessage(w, x)).catch((e) => console.error("serviço:", e)); }
  saiu(w) { this.ws.delete(w); Promise.resolve(this.o.webSocketClose(w, 1006, "", false)).catch((e) => console.error("serviço:", e)); }
}
/** Um teto por endereço, só na memória, que recomeça a cada minuto. Tem a cara do limitador da Cloudflare, e cheio() olha sem contar.
 *  O mesmo "que" não conta duas vezes: quem procura a própria sala repete o código, quem adivinha não. Quem vem desta máquina sem dizer de onde (um teste, outro túnel) não tem teto, porque contaria por todos. */
class Teto {
  constructor(n) { this.n = n; this.m = new Map(); setInterval(() => this.m.clear(), 60e3).unref(); }
  cheio(k) { return (this.m.get(k)?.size || 0) >= this.n; }
  async limit({ key, que }) { if (key.startsWith("127.")) return { success: true }; if (this.cheio(key)) return { success: false }; const l = this.m.get(key) || new Set(); l.add(que ?? l.size); this.m.set(key, l); return { success: true }; }
}
/** O caderno das salas. Vão o código, as chaves da sala e a lista das abertas a todos; nunca nomes nem endereços. Quando a última acaba, ele fica vazio. */
function caderno(objs, arq) {
  if (!arq || arq === "nao") return { mudou: () => { }, le: () => [] }; let t = null;
  const grava = () => { t = null; try { writeFileSync(`${arq}.novo`, JSON.stringify([...objs].filter(([, o]) => o.storage.m.size).map(([n, o]) => [n, [...o.storage.m], o.storage.hora])), { mode: 0o600 }); renameSync(`${arq}.novo`, arq); } catch (er) { console.error(`Não consegui guardar as salas em ${arq}: ${er.message}`); } };
  process.on("exit", () => { if (t) grava(); });
  return { mudou: () => { t ??= setTimeout(grava, 100); }, le: () => { try { const l = JSON.parse(readFileSync(arq, "utf8")); return Array.isArray(l) ? l.filter((x) => Array.isArray(x) && typeof x[0] === "string" && Array.isArray(x[1])) : []; } catch { return []; } } };
}
/** De onde vem o pedido. Por um túnel nesta máquina (cloudflared) quem diz é o cabeçalho que ele põe; de qualquer outro vizinho não vale, porque qualquer um o escreve. */
const deOnde = (r) => { const v = (r.socket.remoteAddress || "").replace("::ffff:", ""); const c = r.headers["cf-connecting-ip"] || ""; return (v.startsWith("127.") || v === "::1") && isIP(c) ? c : v; };
export async function serve(porta = 8787, extra = {}) {
  const { default: worker, Sala } = await import("./src/index.js"); const objs = new Map(); const e = process.env;
  const env = { STUN: e.STUN, TURN_URLS: e.TURN_URLS, TURN_SEGREDO: e.TURN_SEGREDO, TURN_CHAVE_ID: e.TURN_CHAVE_ID, TURN_CHAVE: e.TURN_CHAVE, CARONA: e.CARONA, PAGINA_DO_JOGO: e.PAGINA_DO_JOGO, LIMITE: new Teto(12), ERROS: new Teto(40), ...extra };      // por minuto: salas abertas e códigos errados
  const { mudou, ...papel } = caderno(objs, extra.SALAS ?? e.SALAS); for (const [n, m, hora] of papel.le()) { const o = new Objeto(Sala, env, mudou); o.storage.m = new Map(m); objs.set(n, o); if (hora) o.storage.setAlarm(Math.min(hora, Date.now() + 15 * 60e3)); }      // ninguém está ligado ainda: cada sala espera um quarto de hora pelos seus
  env.SALA = { idFromName: (n) => n, get: (n) => ({ fetch: async (r, i) => { if (!objs.has(n)) objs.set(n, new Objeto(Sala, env, mudou)); const o = objs.get(n); o.uso++; try { return await o.o.fetch(r instanceof Request ? r : new Request(r, i)); } finally { o.uso--; if (o.vazio()) objs.delete(n); } } }) };
  setInterval(() => { varre(); for (const [n, o] of objs) if (o.vazio()) objs.delete(n); }, 15e3).unref();
  const pedido = (r, ws) => new Request(`http://${r.headers.host || "casa"}${r.url}`, { headers: { ...Object.fromEntries(Object.entries(r.headers).filter(([k, v]) => typeof v === "string" && k !== "connection" && k !== "upgrade" && !k.startsWith("sec-"))), upgrade: ws ? r.headers.upgrade || "" : "", "cf-connecting-ip": deOnde(r) } });      // ws: só vale "upgrade" em quem o Node confirmou que é WebSocket; senão um pedido comum ocuparia um lugar na sala
  const atende = async (r, s) => { try { const x = await worker.fetch(pedido(r), env); s.writeHead(x.status, Object.fromEntries(x.headers)); s.end(Buffer.from(await x.arrayBuffer())); } catch (er) { console.error("serviço:", er); s.writeHead(500); s.end(); } };
  const srv = e.CERTIFICADO ? https.createServer({ cert: readFileSync(e.CERTIFICADO), key: readFileSync(e.CHAVE) }, atende) : http.createServer(atende);
  srv.on("upgrade", async (r, fio) => {
    fio.setNoDelay(true); fio.on("error", () => { });
    try {
      const x = await worker.fetch(pedido(r, true), env); if (!x.webSocket) return fio.end("HTTP/1.1 404 Not Found\r\n\r\n");
      fio.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${createHash("sha1").update(r.headers["sec-websocket-key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64")}\r\n\r\n`); x.webSocket.par.liga(fio);
    } catch (er) { console.error("serviço:", er); fio.destroy(); }
  });
  await new Promise((ok, ruim) => { srv.on("error", ruim); srv.listen(porta, "0.0.0.0", ok); }); return { srv, objs };
}
/** STUN: devolve a quem pergunta o endereço de onde a pergunta veio. */
export function stun(porta = 3478, ip = "0.0.0.0") {
  const s = dgram.createSocket("udp4"); s.on("error", (e) => console.error(`STUN na porta ${porta}: ${e.message}`));
  s.on("message", (b, d) => { if (!d.port || b.length < 20 || b.readUInt16BE(0) !== 1 || b.readUInt32BE(4) !== 0x2112A442) return; const r = Buffer.alloc(32); r.writeUInt16BE(0x0101, 0); r.writeUInt16BE(12, 2); b.copy(r, 4, 4, 20); r.writeUInt16BE(0x0020, 20); r.writeUInt16BE(8, 22); r[25] = 1; r.writeUInt16BE(d.port ^ 0x2112, 26); d.address.split(".").forEach((x, i) => { r[28 + i] = x ^ r[4 + i]; }); s.send(r, d.port, d.address); });
  s.bind(porta, ip); return s;
}
/** O cloudflared liga para fora e recebe por ali: serve atrás de qualquer roteador. Só o serviço passa pelo túnel; a corrida vai direto de um aparelho ao outro. */
function tunel(porta) {
  const p = spawn("cloudflared", ["tunnel", "--no-autoupdate", "--url", `http://127.0.0.1:${porta}`], { stdio: ["ignore", "pipe", "pipe"] }); let r = ""; let achou = "";
  const le = (d) => {
    if (achou) return; r = (r + d).slice(-4000); achou = r.match(/https:\/\/[a-z0-9-]+\.trycloudflare\.com/)?.[0] || ""; if (!achou) return;
    const c = { darwin: "pbcopy", win32: "clip" }[process.platform]; if (c) { const q = spawn(c); q.on("error", () => { }); q.stdin.on("error", () => { }); q.stdin.end(achou); }
    console.log(`\nEndereço do serviço: ${achou}${c ? " (já copiado)" : ""}\nNo jogo: Jogar em rede, Conferir a internet, Trocar o serviço, Colar. Depois abra uma sala e mande o convite: quem cola o convite não configura nada.\nEle vale enquanto esta janela estiver aberta.`);
  };
  p.stdout.on("data", le); p.stderr.on("data", le); p.on("error", (e) => console.error(e.code === "ENOENT" ? "Falta o cloudflared. No Mac: brew install cloudflared. Nos outros: https://github.com/cloudflare/cloudflared/releases" : `cloudflared: ${e.message}`));
  process.on("exit", () => p.kill()); p.on("exit", (n) => { console.error(achou ? "O túnel fechou. Abra de novo para ter outro endereço." : `O cloudflared não conseguiu abrir o túnel (${n}):\n${r.trim().split("\n").slice(-4).join("\n")}`); });
}
if (process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) {
  const a = process.argv.slice(2); const porta = +(a.find((x) => !x.startsWith("-")) || process.env.PORTA || 8787); const ps = +(process.env.PORTA_STUN || 3478); process.env.SALAS ??= join(dirname(realpathSync(process.argv[1])), `.salas-${porta}.json`); for (const s of ["SIGINT", "SIGTERM"]) process.on(s, () => process.exit(0)); await serve(porta); if (ps) stun(ps, process.env.IP_STUN || "0.0.0.0");
  console.log(`Serviço de códigos do Frevo Kart no ar: porta ${porta} (TCP)${ps ? ` e ${ps} (UDP)` : ""}`); if (a.includes("--tunel")) tunel(porta);
}
