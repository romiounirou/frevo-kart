// Frevo Kart: o serviço de códigos.
// Ele dá um código de cinco letras a cada sala e apresenta os aparelhos uns aos outros. Depois disso a corrida vai direto de um aparelho ao outro
// e ele fica parado, sem gastar nada. Só quando nenhum caminho direto existe é que os dados da corrida passam por aqui ("carona").
// Roda no plano grátis da Cloudflare (um Worker e um Durable Object por sala) e também em qualquer máquina com Node: em_casa.mjs.
// Não guarda nome, endereço nem histórico de ninguém: quando a sala fecha, tudo se apaga.

const LETRAS = "BCDFGHJKMNPQRSTVWXZ23456789";      // sem vogais (não forma palavra) e sem o que se confunde: 0/O, 1/I/L
const MAX = 10;                                    // oito na sala e mais dois, para o jogo poder dizer "está cheia"
const SEM_DONO = 15 * 60e3;                        // por quanto tempo uma sala espera quem cuidava dela, ou alguém que assuma
const FIM = { naoachei: 4404, encerrada: 4410, cheia: 4409, versao: 4426, muitas: 4429, viva: 4423, trocou: 4412, outra: 4413 };
const sorteia = (n) => Array.from(crypto.getRandomValues(new Uint8Array(n)), (x) => LETRAS[x % LETRAS.length]).join("");
const hex = (b) => Array.from(new Uint8Array(b), (x) => x.toString(16).padStart(2, "0")).join("");
const json = (x, s = 200) => new Response(JSON.stringify(x), { status: s, headers: { "content-type": "application/json; charset=utf-8", "access-control-allow-origin": "*", "cache-control": "no-store" } });
const codigo = (x) => { const c = (x || "").toUpperCase().replace(/[^A-Z0-9]/g, ""); return c.length === 5 && [...c].every((l) => LETRAS.includes(l)) ? c : ""; };

export default {
  async fetch(req, env) {
    const u = new URL(req.url); const p = u.pathname.split("/").filter(Boolean); const ws = (req.headers.get("upgrade") || "").toLowerCase() === "websocket";
    if (p[0] === "salas") return vitrine(env).fetch("https://sala/lista");
    if (p[0] === "sala" && ws) {
      if (p[1] !== "nova") { const c = codigo(p[1]); return c ? env.SALA.get(env.SALA.idFromName(c)).fetch(req) : recusa(FIM.naoachei, "Esse código não existe. Confira as cinco letras."); }
      if (!(await cabe(req, env))) return recusa(FIM.muitas, "Muitas salas abertas em pouco tempo. Espere um minuto.");
      for (let i = 0; i < 6; i++) {      // sorteia até achar um código sem sala
        const c = sorteia(5); u.pathname = "/sala/" + c; u.searchParams.set("nova", c); const r = await env.SALA.get(env.SALA.idFromName(c)).fetch(new Request(u, req)); if (r.status !== 409) return r;
      }
      return recusa(FIM.muitas, "O serviço está lotado. Tente de novo daqui a pouco.");
    }
    if (p.length === 0) return json({ jogo: "frevokart", servico: 1, turn: !!(env.TURN_CHAVE_ID || env.TURN_URLS) });
    const c = codigo(p[0] === "sala" ? p[1] : p[0]); return c ? convite(c, env) : json({ erro: "não achei" }, 404);
  },
};
const vitrine = (env) => env.SALA.get(env.SALA.idFromName("vitrine"));
/** Um mesmo endereço não abre salas sem parar. Sem o limitador configurado, passa. */
async function cabe(req, env) { try { return env.LIMITE ? (await env.LIMITE.limit({ key: req.headers.get("cf-connecting-ip") || "casa" })).success : true; } catch { return true; } }
/** O WebSocket é aceito e fechado logo em seguida com o motivo: recusado antes disso, o jogo só saberia que "não deu". */
function recusa(n, m) { const [fora, dentro] = Object.values(new WebSocketPair()); dentro.accept(); dentro.close(n, m); return new Response(null, { status: 101, webSocket: fora }); }
/** O que vê quem abre o convite no navegador. */
function convite(c, env) {
  const jogo = /^https:\/\/[^"<>\s]+$/.test(env.PAGINA_DO_JOGO || "") ? `<p><a href="${env.PAGINA_DO_JOGO}">Ainda não tem o jogo?</a></p>` : "";
  return new Response(`<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Frevo Kart: sala ${c}</title>
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:linear-gradient(160deg,#ffb52e,#e8402a 55%,#5a1a6e);color:#fff;font:600 18px/1.5 system-ui,sans-serif;text-align:center}main{padding:24px}h1{font-size:22px;margin:0}
b{display:block;margin:18px 0;font:900 64px/1 system-ui;letter-spacing:.14em;text-indent:.14em;text-shadow:0 4px 0 #0003}button{font:700 18px system-ui;border:0;border-radius:12px;padding:12px 26px;background:#fff;color:#5a1a6e}a{color:#fff}</style>
<main><h1>Você foi chamado para correr no Frevo Kart</h1><b>${c}</b><button onclick="navigator.clipboard.writeText('${c}').then(()=>this.textContent='Copiado')">Copiar o código</button><p>No jogo: Jogar em rede, Entrar com código.</p>${jogo}</main></html>`, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } });
}

/** Uma sala. O número 1 é quem abriu; os outros só falam com ele. Entre uma mensagem e outra o objeto dorme, e a ligação continua aberta. */
export class Sala {
  constructor(ctx, env) {
    this.ctx = ctx; this.env = env; this.gasto = new Map();
    if (ctx.setWebSocketAutoResponse) ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("p", "q"));      // o "ainda estou aqui" é respondido sem acordar ninguém
  }
  async fetch(req) {
    const u = new URL(req.url); if (u.pathname === "/lista") return json({ salas: await this.lista() });
    if (u.pathname === "/poe") { await this.poe(await req.json()); return json({}); }
    const q = Object.fromEntries(u.searchParams); let s = await this.ctx.storage.get("s"); let id = 0;
    if (q.nova) {
      if (s) return new Response(null, { status: 409 });
      s = { c: q.nova, k: hex(crypto.getRandomValues(new Uint8Array(24))), h: hex(crypto.getRandomValues(new Uint8Array(16))), ha: [], prox: 2, vez: 1, v: `${q.v || ""}`.slice(0, 16), p: `${q.p || ""}`.slice(0, 8), nasceu: Date.now(), dono: 0 }; id = 1;
    } else if (!s) return recusa(FIM.naoachei, "Não achei uma sala com esse código. Ela pode ter sido encerrada.");
    else if (q.p !== s.p || q.v !== s.v) return recusa(FIM.versao, `A sala está na versão ${s.v} do jogo e este aparelho, na ${`${q.v || "?"}`.slice(0, 16)}. Deixem os dois iguais.`.slice(0, 120));
    else if (q.segredo && +q.id >= 1 && +q.id < s.prox && q.segredo === await this.segredo(s, +q.id)) id = +q.id;      // caiu e voltou para o mesmo lugar
    else if (q.segredo && +q.id === 1) return recusa(FIM.trocou, "Outra pessoa assumiu a sala.");      // era o dono até cair, e já não é: melhor saber do que entrar como convidado sem querer
    else if (q.herda) {      // quem abriu a sala sumiu, e outra pessoa assume
      const nao = () => (s && s.ha.includes(q.herda) ? recusa(FIM.trocou, "Outra pessoa assumiu a sala.") : recusa(FIM.naoachei, "Não achei uma sala com esse código. Ela pode ter sido encerrada."));
      if (q.herda !== s.h) return nao(); if (await this.vivo(1)) return recusa(FIM.viva, "Quem abriu a sala continua nela.");
      s = await this.ctx.storage.get("s"); if (!s || q.herda !== s.h) return nao();      // enquanto se perguntava, outra pessoa pode ter assumido
      id = 1; s.vez++; s.ha = [s.h, ...s.ha].slice(0, 8); s.h = hex(crypto.getRandomValues(new Uint8Array(16)));      // o segredo e a herança antigos deixam de valer
      for (const w of this.ctx.getWebSockets("1")) this.fecha(w, FIM.trocou, "Outra pessoa assumiu a sala.");
    } else { if (this.ctx.getWebSockets().filter((w) => this.de(w) > 1).length >= MAX) return recusa(FIM.cheia, "A sala está cheia."); id = s.prox++; }
    for (const w of this.ctx.getWebSockets(`${id}`)) this.fecha(w, FIM.outra, "Entrou de novo por outra ligação.");
    if (id === 1) s.dono = Date.now();
    await this.ctx.storage.put("s", s); await this.ctx.storage.setAlarm(Date.now() + 6 * 3600e3);
    const [fora, dentro] = Object.values(new WebSocketPair()); this.ctx.acceptWebSocket(dentro, [`${id}`]); dentro.serializeAttachment({ id });
    dentro.send(JSON.stringify({ t: "sala", c: s.c, id, s: await this.segredo(s, id), ...(id === 1 ? { h: s.h } : {}), stun: this.stun(), turn: await this.turn(), carona: this.env.CARONA !== "nao", ve: (req.headers.get("cf-connecting-ip") || "").slice(0, 45) }));
    if (id === 1) this.outros((w) => w.send('{"t":"dono"}')); return new Response(null, { status: 101, webSocket: fora });
  }
  de(w) { return (w.deserializeAttachment() || {}).id || 0; }
  fecha(w, n, m) { try { w.serializeAttachment({ id: 0 }); w.close(n, m); } catch { /* já tinha caído */ } }
  outros(f) { for (const w of this.ctx.getWebSockets()) if (this.de(w) > 1) try { f(w); } catch { /* idem */ } }
  async segredo(s, id) { const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(s.k), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]); return hex(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(id === 1 ? `dono ${s.vez}` : `${id}`))).slice(0, 32); }
  /** Alguém com este número está mesmo aí? Uma ligação cortada de repente continua "aberta" por minutos, então se pergunta. Quem se despede enquanto isso já não está. */
  async vivo(id) {
    const w = this.ctx.getWebSockets(`${id}`).find((x) => this.de(x) === id); if (!w) return false;
    this.pulso = id; try { w.send('{"t":"vivo?"}'); } catch { return false; }
    for (let i = 0; i < 20 && this.pulso && this.de(w) === id; i++) await new Promise((r) => setTimeout(r, 100));
    return !this.pulso;
  }
  /** Freio: cada ligação tem uma cota por segundo de recados e de bytes de carona. */
  freia(id, recados, bytes) {
    const ag = Date.now(); const g = this.gasto.get(id) || { t: ag, r: 60, b: 200000 }; const d = (ag - g.t) / 1000; g.t = ag; g.r = Math.min(60, g.r + d * 12) - recados; g.b = Math.min(200000, g.b + d * 60000) - bytes; this.gasto.set(id, g);
    if (g.r < 0) g.r = 0; else if (g.b < 0) g.b = 0; else return false; return true;
  }
  async webSocketMessage(w, m) {
    const id = this.de(w); if (!id) return;
    if (typeof m !== "string") return this.carona(id, m);
    if (m === "p") return w.send("q"); if (m.length > 6000 || this.freia(id, 1, 0)) return;
    let d; try { d = JSON.parse(m); } catch { return; } if (!d || typeof d !== "object") return;
    if (d.t === "vivo") { if (this.pulso === id) this.pulso = 0; }
    else if (d.t === "para") { const a = id === 1 ? +d.a : 1; if (!d.d || typeof d.d !== "object") return; for (const x of this.ctx.getWebSockets(`${a}`)) if (this.de(x) === a && a !== id) x.send(JSON.stringify({ t: "vem", de: id, d: d.d })); }
    else if (d.t === "mostra" && id === 1) { const s = await this.ctx.storage.get("s"); if (s) await vitrine(this.env).fetch("https://sala/poe", { method: "POST", body: JSON.stringify({ c: s.c, v: s.v, p: s.p, d: d.d }) }); }
    else if (d.t === "tira" && id === 1) for (const x of this.ctx.getWebSockets(`${+d.a}`)) { if (+d.a > 1) this.fecha(x, FIM.encerrada, "Você saiu da sala."); }
    else if (d.t === "fecha" && id === 1) await this.acaba("A sala foi encerrada.");
    else if (d.t === "tchau") { this.fecha(w, 1000, ""); this.avisa(id); if (id === 1) await this.ctx.storage.setAlarm(Date.now() + SEM_DONO); }      // quem abriu saiu: alguém da sala ainda pode assumir
  }
  /** Pacotes de corrida: [destino, tamanho, bytes] em fila. Cada destinatário recebe os seus num só envio, com o remetente no lugar do destino. */
  carona(id, m) {
    if (this.env.CARONA === "nao" || m.byteLength > 65000 || this.freia(id, 0, m.byteLength)) return;
    const b = new Uint8Array(m); const v = new DataView(m); const l = new Map(); let i = 0;
    while (i + 4 <= b.length) { const a = id === 1 ? v.getUint16(i, true) : 1; const n = v.getUint16(i + 2, true); if (i + 4 + n > b.length) break; v.setUint16(i, id, true); if (a !== id) l.set(a, [...(l.get(a) || []), b.subarray(i, i + 4 + n)]); i += 4 + n; }
    for (const [a, ps] of l) for (const w of this.ctx.getWebSockets(`${a}`)) {
      if (this.de(w) !== a) continue; const r = new Uint8Array(ps.reduce((s, x) => s + x.length, 0)); let k = 0; for (const x of ps) { r.set(x, k); k += x.length; }
      try { w.send(r); } catch { /* caiu agora */ }
    }
  }
  avisa(id) { for (const w of this.ctx.getWebSockets("1")) if (this.de(w) === 1 && id > 1) try { w.send(JSON.stringify({ t: "sai", id })); } catch { /* caiu agora */ } }
  async webSocketClose(w) { const id = this.de(w); if (!id) return; w.serializeAttachment({ id: 0 }); try { w.close(1000, ""); } catch { /* já fechada */ } this.avisa(id); if (id === 1) await this.ctx.storage.setAlarm(Date.now() + SEM_DONO); }
  async webSocketError(w) { await this.webSocketClose(w); }
  async acaba(m) {
    const s = await this.ctx.storage.get("s"); for (const w of this.ctx.getWebSockets()) this.fecha(w, FIM.encerrada, m);
    if (s) await vitrine(this.env).fetch("https://sala/poe", { method: "POST", body: JSON.stringify({ c: s.c, d: null }) }); await this.ctx.storage.deleteAll(); await this.ctx.storage.deleteAlarm();
  }
  /** Sala sem dono há um quarto de hora: apaga. */
  async alarm() { if (this.ctx.getWebSockets("1").some((w) => this.de(w) === 1)) return this.ctx.storage.setAlarm(Date.now() + 6 * 3600e3); await this.acaba("A sala foi encerrada."); }

  // ---- os endereços de apoio
  stun() { return (this.env.STUN || "stun.cloudflare.com:3478,stun.l.google.com:19302,stun.cloudflare.com:443").split(",").map((x) => x.trim()).filter(Boolean); }
  /** Uma senha de duas horas para o repassador (TURN): da Cloudflare, com a chave guardada em segredo, ou de um coturn próprio. */
  async turn() {
    const e = this.env; if (this.senhas && Date.now() < this.senhas.ate) return this.senhas.l; let l = [];
    try {
      if (e.TURN_CHAVE_ID && e.TURN_CHAVE) {
        const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${e.TURN_CHAVE_ID}/credentials/generate-ice-servers`, { method: "POST", headers: { authorization: `Bearer ${e.TURN_CHAVE}`, "content-type": "application/json" }, body: '{"ttl":14400}' });
        if (r.ok) for (const s of [(await r.json()).iceServers].flat()) for (const x of [s.urls].flat()) if (s.username && !/:53(\?|$)/.test(x)) l.push([x, s.username, s.credential]);
      } else if (e.TURN_URLS && e.TURN_SEGREDO) {
        const n = `${Math.floor(Date.now() / 1000) + 14400}`; const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(e.TURN_SEGREDO), { name: "HMAC", hash: "SHA-1" }, false, ["sign"]);
        const c = btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(n))))); for (const x of e.TURN_URLS.split(",")) l.push([x.trim(), n, c]);
      }
    } catch { l = []; }
    const peso = (x) => (/^turn:.*udp|^turn:[^?]*$/.test(x[0]) ? 0 : /^turns:.*:443/.test(x[0]) ? 1 : /^turns:/.test(x[0]) ? 2 : 3); l.sort((a, b) => peso(a) - peso(b)); this.senhas = { l, ate: Date.now() + (l.length ? 7200e3 : 60e3) }; return l;
  }

  // ---- a vitrine: salas abertas a qualquer pessoa. Vai o piloto, nunca o nome digitado: assim ninguém precisa vigiar o que os outros escrevem
  async lista() { const ag = Date.now(); const r = []; for (const [k, x] of await this.ctx.storage.list({ prefix: "v:", limit: 200 })) { if (ag - x.t > 150e3) await this.ctx.storage.delete(k); else if (r.length < 60) { const { t, ...y } = x; r.push({ ...y, ha: Math.round((ag - x.t) / 1000) }); } } return r; }
  async poe({ c, v, p, d }) {
    if (!codigo(c)) return; if (!d) return this.ctx.storage.delete("v:" + c); const t = (x) => `${x ?? ""}`.replace(/[^\w.-]/g, "").slice(0, 24);
    await this.ctx.storage.put("v:" + c, { c, v, p, piloto: t(d.piloto), modo: t(d.modo), pista: t(d.pista), fase: d.fase === "corrida" ? "corrida" : "sala", gente: Math.min(8, Math.max(1, +d.gente || 1)), t: Date.now() });
  }
}
