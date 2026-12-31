// O mesmo serviço de códigos numa máquina sua, só com o Node (20 ou mais novo), sem instalar nada:
//   node em_casa.mjs [porta]
// Ele imita o pedacinho da Cloudflare de que o src/index.js precisa e ainda responde ao STUN (UDP 3478), que diz a cada aparelho qual é o endereço dele visto de fora.
// Para o mundo alcançar esta máquina, a porta escolhida (TCP) e a 3478 (UDP) têm de estar abertas no roteador, e o endereço dela tem de ser público.
// Variáveis: PORTA_STUN, IP_STUN, STUN, TURN_URLS, TURN_SEGREDO (coturn com static-auth-secret), CARONA=nao, CERTIFICADO e CHAVE (arquivos, para https).
import http from "node:http"; import https from "node:https"; import dgram from "node:dgram"; import { createHash } from "node:crypto"; import { readFileSync, realpathSync } from "node:fs"; import { pathToFileURL } from "node:url";

// ---------------------------------------------------------------- WebSocket (RFC 6455): o bastante para o jogo e para navegadores
class Tomada {
  constructor() { this.par = null; this.fio = null; this.anexo = null; this.marcas = []; this.dono = null; this.espera = []; this.aberta = true; }
  accept() { }
  serializeAttachment(x) { this.anexo = structuredClone(x); }
  deserializeAttachment() { return this.anexo; }
  send(x) { if (!this.aberta) throw new Error("fechada"); this.quadro(typeof x === "string" ? 1 : 2, typeof x === "string" ? Buffer.from(x) : Buffer.from(x.buffer ?? x, x.byteOffset ?? 0, x.byteLength)); }
  close(n = 1000, m = "") { if (!this.aberta) return; this.aberta = false; const b = Buffer.alloc(2 + Buffer.byteLength(m)); b.writeUInt16BE(n); b.write(m, 2); this.quadro(8, b); if (this.fio) this.fio.end(); else this.espera.push(null); }
  quadro(op, b) {
    const n = b.length; const h = n < 126 ? Buffer.from([0x80 | op, n]) : n < 65536 ? Buffer.from([0x80 | op, 126, n >> 8, n & 255]) : Buffer.concat([Buffer.from([0x80 | op, 127, 0, 0, 0, 0]), Buffer.from([n >>> 24, n >> 16 & 255, n >> 8 & 255, n & 255])]);
    const q = Buffer.concat([h, b]); if (this.fio) this.fio.write(q); else this.espera.push(q);
  }
  /** Liga esta ponta ao cabo de verdade. */
  liga(fio) {
    this.fio = fio; for (const q of this.espera.splice(0)) if (q) fio.write(q); else fio.end();
    let r = Buffer.alloc(0); let partes = []; let tipo = 0; const sumiu = () => { if (this.foi) return; this.foi = true; this.aberta = false; this.dono?.saiu(this); };
    fio.on("close", sumiu); fio.on("error", sumiu); fio.on("data", (d) => {
      r = Buffer.concat([r, d]);
      for (;;) {
        if (r.length < 2) return; const op = r[0] & 15; let n = r[1] & 127; let i = 2; if (!(r[1] & 128)) return fio.destroy();
        if (n === 126) { if (r.length < 4) return; n = r.readUInt16BE(2); i = 4; } else if (n === 127) { if (r.length < 10) return; n = Number(r.readBigUInt64BE(2)); i = 10; }
        if (n > 1 << 20) return fio.destroy(); if (r.length < i + 4 + n) return; const k = r.subarray(i, i + 4); const b = Buffer.from(r.subarray(i + 4, i + 4 + n)); for (let j = 0; j < n; j++) b[j] ^= k[j & 3]; const fim = r[0] & 128; r = r.subarray(i + 4 + n);
        if (op === 8) { if (this.aberta) this.close(n >= 2 ? b.readUInt16BE(0) : 1000); fio.end(); sumiu(); return; } if (op === 9) { this.quadro(10, b); continue; } if (op === 10) continue;
        if (op) { tipo = op; partes = [b]; } else partes.push(b); if (!fim) continue; const t = Buffer.concat(partes); partes = [];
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
  constructor(dono) { this.m = new Map(); this.dono = dono; this.d = null; }
  async get(k) { return structuredClone(this.m.get(k)); } async put(k, v) { this.m.set(k, structuredClone(v)); } async delete(k) { return this.m.delete(k); } async deleteAll() { this.m.clear(); }
  async list({ prefix = "", limit = 1000 } = {}) { return new Map([...this.m].filter(([k]) => k.startsWith(prefix)).slice(0, limit)); }
  async setAlarm(t) { clearTimeout(this.d); this.d = setTimeout(() => this.dono.o.alarm(), Math.max(0, t - Date.now())); this.d.unref(); } async deleteAlarm() { clearTimeout(this.d); }
}
class Objeto {
  constructor(Classe, env) { this.ws = new Set(); this.storage = new Gaveta(this); this.auto = null; this.fila = Promise.resolve(); this.o = new Classe(this, env); }
  setWebSocketAutoResponse(p) { this.auto = p; }
  acceptWebSocket(w, marcas = []) { w.marcas = marcas; w.dono = this; this.ws.add(w); }
  getWebSockets(m) { return [...this.ws].filter((w) => w.aberta && (m === undefined || w.marcas.includes(m))); }
  chegou(w, x) { if (this.auto && x === this.auto.a) return w.send(this.auto.b); Promise.resolve(this.o.webSocketMessage(w, x)).catch((e) => console.error("serviço:", e)); }
  saiu(w) { this.ws.delete(w); Promise.resolve(this.o.webSocketClose(w, 1006, "", false)).catch((e) => console.error("serviço:", e)); }
}
export async function serve(porta = 8787, extra = {}) {
  const { default: worker, Sala } = await import("./src/index.js"); const objs = new Map(); const e = process.env;
  const env = { STUN: e.STUN, TURN_URLS: e.TURN_URLS, TURN_SEGREDO: e.TURN_SEGREDO, TURN_CHAVE_ID: e.TURN_CHAVE_ID, TURN_CHAVE: e.TURN_CHAVE, CARONA: e.CARONA, PAGINA_DO_JOGO: e.PAGINA_DO_JOGO, ...extra };
  env.SALA = { idFromName: (n) => n, get: (n) => ({ fetch: async (r, i) => { if (!objs.has(n)) objs.set(n, new Objeto(Sala, env)); const o = objs.get(n); const x = await o.o.fetch(r instanceof Request ? r : new Request(r, i)); if (!o.ws.size && !o.storage.m.size) objs.delete(n); return x; } }) };
  setInterval(() => { for (const [n, o] of objs) if (!o.ws.size && !o.storage.m.size) objs.delete(n); }, 60e3).unref();
  const pedido = (r) => new Request(`http://${r.headers.host || "casa"}${r.url}`, { headers: { ...Object.fromEntries(Object.entries(r.headers).filter(([k, v]) => typeof v === "string" && k !== "connection" && k !== "upgrade" && !k.startsWith("sec-"))), upgrade: r.headers.upgrade || "", "cf-connecting-ip": (r.socket.remoteAddress || "").replace("::ffff:", "") } });
  const atende = async (r, s) => { try { const x = await worker.fetch(pedido(r), env); s.writeHead(x.status, Object.fromEntries(x.headers)); s.end(Buffer.from(await x.arrayBuffer())); } catch (er) { console.error("serviço:", er); s.writeHead(500); s.end(); } };
  const srv = e.CERTIFICADO ? https.createServer({ cert: readFileSync(e.CERTIFICADO), key: readFileSync(e.CHAVE) }, atende) : http.createServer(atende);
  srv.on("upgrade", async (r, fio) => {
    fio.setNoDelay(true); fio.on("error", () => { });
    try {
      const x = await worker.fetch(pedido(r), env); if (!x.webSocket) return fio.end("HTTP/1.1 404 Not Found\r\n\r\n");
      fio.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${createHash("sha1").update(r.headers["sec-websocket-key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest("base64")}\r\n\r\n`); x.webSocket.par.liga(fio);
    } catch (er) { console.error("serviço:", er); fio.destroy(); }
  });
  await new Promise((ok, ruim) => { srv.on("error", ruim); srv.listen(porta, "0.0.0.0", ok); }); return { srv, objs };
}
/** STUN: devolve a quem pergunta o endereço de onde a pergunta veio. */
export function stun(porta = 3478, ip = "0.0.0.0") {
  const s = dgram.createSocket("udp4"); s.on("error", (e) => console.error(`STUN na porta ${porta}: ${e.message}`));
  s.on("message", (b, d) => { if (b.length < 20 || b.readUInt16BE(0) !== 1 || b.readUInt32BE(4) !== 0x2112A442) return; const r = Buffer.alloc(32); r.writeUInt16BE(0x0101, 0); r.writeUInt16BE(12, 2); b.copy(r, 4, 4, 20); r.writeUInt16BE(0x0020, 20); r.writeUInt16BE(8, 22); r[25] = 1; r.writeUInt16BE(d.port ^ 0x2112, 26); d.address.split(".").forEach((x, i) => { r[28 + i] = x ^ r[4 + i]; }); s.send(r, d.port, d.address); });
  s.bind(porta, ip); return s;
}
if (process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) {
  const porta = +(process.argv[2] || process.env.PORTA || 8787); const ps = +(process.env.PORTA_STUN || 3478); await serve(porta); if (ps) stun(ps, process.env.IP_STUN || "0.0.0.0");
  console.log(`Serviço de códigos do Frevo Kart no ar: porta ${porta} (TCP)${ps ? ` e ${ps} (UDP)` : ""}`);
}
