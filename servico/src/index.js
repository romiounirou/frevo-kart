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
const num = (x) => `${x || ""}`.replace(/[^\d.]/g, "").slice(0, 12);      // versão só tem número e ponto: ela aparece na tela de quem não a escreveu
const espera = (ms) => new Promise((r) => setTimeout(r, ms));
const desvio = (e) => !!((e.TURN_CHAVE_ID && e.TURN_CHAVE) || (e.TURN_URLS && e.TURN_SEGREDO));      // há repassador (TURN) configurado?

export default {
  async fetch(req, env) {
    const u = new URL(req.url); const p = u.pathname.split("/").filter(Boolean); const ws = (req.headers.get("upgrade") || "").toLowerCase() === "websocket";
    if (p[0] === "salas") return vitrine(env).fetch("https://sala/lista");
    if (p[0] === "sala" && ws) {
      const quem = rede(req.headers.get("cf-connecting-ip") || "casa");
      if (p[1] !== "nova") {
        const c = codigo(p[1]); if (!c) return recusa(FIM.naoachei, "Esse código não existe. Confira as cinco letras.");
        if (env.ERROS?.cheio(quem)) return recusa(FIM.muitas, "Muitos códigos que não existem em pouco tempo. Espere um minuto.");      // só em casa: na Cloudflare, quem segura a adivinhação é a cota do dia
        u.searchParams.delete("nova");      // só o sorteio aqui embaixo abre sala: ninguém escolhe o código nem se apresenta com o de outra
        const r = await env.SALA.get(env.SALA.idFromName(c)).fetch(new Request(u, req)); if (r.status !== 400) return r;
        const [n, m] = await r.json(); if (n === FIM.naoachei) env.ERROS?.limit({ key: quem, que: c }); return recusa(n, m);
      }
      if (!(await cabe(env, quem))) return recusa(FIM.muitas, "Muitas salas abertas em pouco tempo. Espere um minuto.");
      for (let i = 0; i < 6; i++) {      // sorteia até achar um código sem sala
        const c = sorteia(5); u.pathname = "/sala/" + c; u.searchParams.set("nova", c); const r = await env.SALA.get(env.SALA.idFromName(c)).fetch(new Request(u, req)); if (r.status !== 409) return r;
      }
      return recusa(FIM.muitas, "O serviço está lotado. Tente de novo daqui a pouco.");
    }
    if (p.length === 0) return json({ jogo: "frevokart", servico: 1, turn: desvio(env) });
    const c = codigo(p[0] === "sala" ? p[1] : p[0]); return c ? convite(c, env) : json({ erro: "não achei" }, 404);
  },
};
const vitrine = (env) => env.SALA.get(env.SALA.idFromName("vitrine"));
/** Um mesmo endereço não abre salas sem parar. Sem o limitador configurado, passa. */
async function cabe(env, quem) { try { return env.LIMITE ? (await env.LIMITE.limit({ key: quem })).success : true; } catch { return true; } }
/** De quem é o pedido, para contar. No IPv6 vale a rede (/64): dentro dela cada aparelho troca de endereço à vontade. */
const rede = (ip) => { if (!ip.includes(":") || ip.includes(".")) return ip; const [a, b = []] = ip.split("::").map((x) => (x ? x.split(":") : [])); return [...a, ...Array(Math.max(0, 8 - a.length - b.length)).fill("0"), ...b].slice(0, 4).join(":"); };
/** O WebSocket é aceito e fechado logo em seguida com o motivo: recusado antes disso, o jogo só saberia que "não deu".
 *  Isso é trabalho do Worker, que não paga por tempo: aceito dentro do objeto, um cliente que nunca respondesse ao fim o deixaria acordado, e cobrado, o dia inteiro. */
function recusa(n, m) { const [fora, dentro] = Object.values(new WebSocketPair()); dentro.accept(); dentro.close(n, m); return new Response(null, { status: 101, webSocket: fora }); }
/** O "não" do objeto para o Worker. */
const nega = (n, m) => new Response(JSON.stringify([n, m]), { status: 400 });
/** O que vê quem abre o convite no navegador. */
function convite(c, env) {
  const jogo = /^https:\/\/[^"<>\s]+$/.test(env.PAGINA_DO_JOGO || "") ? `<p><a href="${env.PAGINA_DO_JOGO}">Ainda não tem o jogo?</a></p>` : "";
  return new Response(`<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Frevo Kart: sala ${c}</title>
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:linear-gradient(160deg,#ffb52e,#e8402a 55%,#5a1a6e);color:#fff;font:600 18px/1.5 system-ui,sans-serif;text-align:center}main{padding:24px}h1{font-size:22px;margin:0}
b{display:block;margin:18px 0;font:900 64px/1 system-ui;letter-spacing:.14em;text-indent:.14em;text-shadow:0 4px 0 #0003}button{font:700 18px system-ui;border:0;border-radius:12px;padding:12px 26px;background:#fff;color:#5a1a6e}a{color:#fff}</style>
<main><h1>Você foi chamado para correr no Frevo Kart</h1><b>${c}</b><button onclick="copia(this)">Copiar o convite</button><p>No jogo: Jogar em rede, Entrar com código, Colar.</p>${jogo}</main>
<script>function copia(b){const t=document.createElement("textarea");t.value=location.href;document.body.append(t);t.select();const foi=document.execCommand("copy");t.remove();if(!foi&&navigator.clipboard)navigator.clipboard.writeText(location.href);b.textContent="Copiado"}</script></html>`, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" } });
}

/** Uma sala. O número 1 é quem abriu; os outros só falam com ele. Entre uma mensagem e outra o objeto dorme, e a ligação continua aberta. */
export class Sala {
  constructor(ctx, env) {
    this.ctx = ctx; this.env = env; this.gasto = new Map(); this.sinais = 0;      // sinais: quantas vezes o dono mostrou que está aí
    if (ctx.setWebSocketAutoResponse) ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("p", "q"));      // o "ainda estou aqui" é respondido sem acordar ninguém
  }
  async fetch(req) {
    const u = new URL(req.url); if (u.pathname === "/lista") return json({ salas: await this.lista() });
    if (u.pathname === "/poe") { await this.poe(await req.json()); return json({}); }
    const q = Object.fromEntries(u.searchParams); const le = () => this.ctx.storage.get("s"); let s = await le(); const vez = s?.vez; let id = 0; let seg = "";      // seg: o segredo com que a pessoa volta ao seu lugar
    const sumiu = () => nega(FIM.naoachei, "Não achei uma sala com esse código. Ela pode ter sido encerrada."); const trocou = () => nega(FIM.trocou, "Outra pessoa assumiu a sala.");
    if (q.nova) {
      if (s) return new Response(null, { status: 409 });
      const n = +q.prox; const prox = Number.isInteger(n) && n >= 2 && n <= 60000 ? n : 2;      // quem reabre uma sala que o serviço esqueceu diz de que número seguir: os antigos ainda valem entre os aparelhos
      s = { c: q.nova, k: hex(crypto.getRandomValues(new Uint8Array(24))), h: hex(crypto.getRandomValues(new Uint8Array(16))), ha: [], prox, vez: 1, v: num(q.v), p: num(q.p), nasceu: Date.now() }; id = 1;
      this.ctx.storage.put("s", s); seg = await this.segredo(s, 1);
    } else if (!s) return sumiu();
    else if (num(q.p) !== s.p || num(q.v) !== s.v) return nega(FIM.versao, `A sala está na versão ${s.v} do jogo e este aparelho, na ${num(q.v) || "?"}. Deixem os dois iguais.`);
    else if (q.segredo && q.segredo === await this.segredo(s, +q.id) && (s = await le()) && (+q.id > 1 || s.vez === vez)) { id = +q.id; seg = q.segredo; if (id === 1) this.sinais++; }      // caiu e voltou para o mesmo lugar. Se alguém perguntava pelo dono, está respondido
    else if (q.segredo && +q.id === 1) return trocou();      // era o dono até cair, e já não é: melhor saber do que entrar como convidado sem querer
    else if (q.herda) {      // quem abriu a sala sumiu, e outra pessoa assume
      for (;;) {      // a cada pergunta se confere tudo de novo: enquanto se esperava, alguém pode ter assumido
        if (!s) return sumiu(); if (q.herda !== s.h && q.herda !== s.ha[0]) return s.ha.includes(q.herda) ? trocou() : sumiu();      // ha[0], a chave anterior, ainda serve: quem assumiu com ela pode ter caído antes de receber a nova, e a sala ficaria sem herdeiro
        const h = s.h; seg = await this.segredo({ ...s, vez: s.vez + 1 }, 1);
        if (await this.vivo()) return q.herda === h ? nega(FIM.viva, "Quem abriu a sala continua nela.") : trocou();
        s = await le(); if (s?.h === h) break;
      }
      id = 1; s.vez++; s.ha = [s.h, ...s.ha].slice(0, 8); s.h = hex(crypto.getRandomValues(new Uint8Array(16))); this.ctx.storage.put("s", s);      // o segredo do dono antigo deixa de valer
      for (const w of this.ctx.getWebSockets("1")) if (this.de(w) === 1) this.fecha(w, FIM.trocou, "Outra pessoa assumiu a sala.");
    } else {
      s = await le(); if (!s) return sumiu(); const l = this.ctx.getWebSockets().map((w) => [w, w.deserializeAttachment() || {}]).filter((x) => x[1].id > 1); const cheia = l.length >= MAX;
      const ag = Date.now(); const sinal = (w, x) => Math.max(x.t, +(this.ctx.getWebSocketAutoResponseTimestamp?.(w) || 0));      // a hora do último "ainda estou aqui"
      const sobra = cheia && l.filter(([w, x]) => (!x.fala && ag - x.t > 5000) || ag - sinal(w, x) > 75e3).sort((a, b) => a[1].t - b[1].t)[0];      // o jogo fala assim que entra e dá sinal a cada 20 s: quem só ocupa lugar, ou caiu sem se despedir, dá a vez
      if ((cheia && !sobra) || s.prox > 65535) return nega(FIM.cheia, "A sala está cheia."); if (sobra) this.despede(sobra[0], FIM.cheia, "A sala está cheia.");      // 65535: o número viaja em 16 bits
      id = s.prox++; this.ctx.storage.put("s", s); seg = await this.segredo(s, id);
    }
    // daqui até "sala" não se espera por nada: ninguém se mete no meio, e ela é sempre a primeira mensagem
    for (const w of this.ctx.getWebSockets(`${id}`)) if (this.de(w) === id) this.fecha(w, FIM.outra, "Entrou de novo por outra ligação.");
    const [fora, dentro] = Object.values(new WebSocketPair()); this.ctx.acceptWebSocket(dentro, [`${id}`]); dentro.serializeAttachment({ id, t: Date.now() });
    dentro.send(JSON.stringify({ t: "sala", c: s.c, id, s: seg, ...(id === 1 ? { h: s.h } : this.quem(1) ? {} : { so: true }), stun: this.stun(), turn: desvio(this.env), carona: this.env.CARONA !== "nao", ve: (req.headers.get("cf-connecting-ip") || "").slice(0, 45) }));
    if (id === 1) { this.outros((w) => w.send('{"t":"dono"}')); await this.ctx.storage.setAlarm(Date.now() + 6 * 3600e3); }      // só o dono adia o despertador: sala sem ele acaba, mesmo que entre gente
    return new Response(null, { status: 101, webSocket: fora });
  }
  de(w) { return (w.deserializeAttachment() || {}).id || 0; }
  quem(id) { return this.ctx.getWebSockets(`${id}`).find((w) => this.de(w) === id); }
  fecha(w, n, m) { try { w.serializeAttachment({ id: 0 }); w.close(n, m); } catch { /* já tinha caído */ } }
  outros(f) { for (const w of this.ctx.getWebSockets()) if (this.de(w) > 1) try { f(w); } catch { /* idem */ } }
  async segredo(s, id) { const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(s.k), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]); return hex(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(id === 1 ? `dono ${s.vez}` : `${id}`))).slice(0, 32); }
  /** O dono está mesmo aí? Uma ligação cortada de repente continua "aberta" por minutos, então se pergunta. Quem se despede enquanto isso já não está. */
  async vivo() {
    const w = this.quem(1); if (!w) return false; const n = this.sinais; try { w.send('{"t":"vivo?"}'); } catch { return false; }
    for (let i = 0; i < 20 && this.sinais === n && this.de(w) === 1; i++) await espera(100);
    return this.sinais !== n;
  }
  /** Freio: cada ligação tem uma cota por segundo de recados e de bytes de carona; o dono, que fala com todos, tem seis. O que é recusado não gasta a cota: passa o que cabe, em vez de nada.
   *  Quem insiste é desligado. Se nem assim se cala (id 0), a sala recomeça e os outros voltam sozinhos aos seus lugares: a Cloudflare entrega, e cobra, tudo o que chega até o outro lado aceitar o fim. */
  freia(w, id, recados, bytes) {
    const k = id === 1 ? 6 : 1; const ag = Date.now(); const g = this.gasto.get(id) || { t: ag, r: 60 * k, b: 200000 * k, x: 0 }; const d = (ag - g.t) / 1000; this.gasto.set(id, g);
    g.t = ag; g.r = Math.min(60 * k, g.r + d * 12 * k); g.b = Math.min(200000 * k, g.b + d * 60000 * k); g.x = Math.max(0, g.x - d * 5);
    if (g.r >= recados && g.b >= bytes) { g.r -= recados; g.b -= bytes; return false; }
    if (++g.x > 600) { if (id) this.despede(w, FIM.muitas, "Mensagens demais."); else this.ctx.abort("Mensagens demais."); } return true;
  }
  async webSocketMessage(w, m) {
    const id = this.de(w); if (!id) return void this.freia(w, 0, 1, 0);
    if (typeof m !== "string") return this.carona(w, id, m);
    if (m === "p") return w.send("q"); const freou = this.freia(w, id, 1, 0);
    if (id === 1 && m.length < 40 && m.includes('"vivo"')) this.sinais++;      // conta mesmo freado: um dono ocupado não pode passar por ausente
    if (freou || m.length > 6000) return;
    let d; try { d = JSON.parse(m); } catch { return; } if (!d || typeof d !== "object") return;
    if (d.t === "para") {
      const a = id === 1 ? +d.a : 1; if (!d.d || typeof d.d !== "object") return; const eu = w.deserializeAttachment(); if (!eu.fala) w.serializeAttachment({ ...eu, fala: 1 });
      const x = a !== id && this.quem(a); if (x) try { x.send(JSON.stringify({ t: "vem", de: id, d: d.d })); } catch { /* caiu agora */ }
    } else if (d.t === "turn" && this.quem(1)) {      // a senha só sai para quem pede, de cinco em cinco segundos e com o dono na sala: o que passa pelo repassador tem conta
      const eu = w.deserializeAttachment(); if (Date.now() - (eu.pediu || 0) < 5000) return; w.serializeAttachment({ ...eu, pediu: Date.now() });
      const l = await this.turn(); try { w.send(JSON.stringify({ t: "turn", l })); } catch { /* caiu enquanto esperava */ }
    } else if (d.t === "mostra" && id === 1) {      // cada notícia gasta um pedido e uma gravação: sai uma a cada dois segundos, com o que houver de mais novo
      const ja = this.nova; this.nova = { d: d.d }; if (ja) return; await espera(Math.max(0, (this.mostrou || 0) + 2000 - Date.now()));
      const s = await this.ctx.storage.get("s"); const x = this.nova; this.nova = null; this.mostrou = Date.now(); if (s && x) await vitrine(this.env).fetch("https://sala/poe", { method: "POST", body: JSON.stringify({ c: s.c, v: s.v, p: s.p, d: x.d }) });
    }
    else if (d.t === "tira" && id === 1) for (const x of this.ctx.getWebSockets(`${+d.a}`)) { if (+d.a > 1) this.fecha(x, FIM.encerrada, "Você saiu da sala."); }
    else if (d.t === "fecha" && id === 1) await this.acaba("A sala foi encerrada.");
    else if (d.t === "tchau") await this.despede(w);      // quem abriu saiu: alguém da sala ainda pode assumir
  }
  /** Pacotes de corrida: [destino, tamanho, bytes] em fila. Cada destinatário recebe os seus num só envio, com o remetente no lugar do destino. */
  carona(w, id, m) {
    if (this.freia(w, id, 0, Math.max(id === 1 ? 4800 : 800, m.byteLength)) || m.byteLength > 65000 || this.env.CARONA === "nao") return;      // mensagem miúda paga como média: a cota do dia conta quantas são, não o tamanho
    const b = new Uint8Array(m); const v = new DataView(m); const l = new Map(); let i = 0;
    while (i + 4 <= b.length) { const a = id === 1 ? v.getUint16(i, true) : 1; const n = v.getUint16(i + 2, true); if (i + 4 + n > b.length) break; v.setUint16(i, id, true); if (a !== id) { if (!l.has(a)) l.set(a, []); l.get(a).push(b.subarray(i, i + 4 + n)); } i += 4 + n; }
    for (const [a, ps] of l) for (const w of this.ctx.getWebSockets(`${a}`)) {
      if (this.de(w) !== a) continue; const r = new Uint8Array(ps.reduce((s, x) => s + x.length, 0)); let k = 0; for (const x of ps) { r.set(x, k); k += x.length; }
      try { w.send(r); } catch { /* caiu agora */ }
    }
  }
  avisa(id) { for (const w of this.ctx.getWebSockets("1")) if (this.de(w) === 1 && id > 1) try { w.send(JSON.stringify({ t: "sai", id })); } catch { /* caiu agora */ } }
  /** Alguém saiu, por vontade própria ou não. Se era o dono, a sala passa a esperar por quem a assuma. */
  async despede(w, n = 1000, m = "") { const id = this.de(w); if (!id) return; this.fecha(w, n, m); this.avisa(id); if (id === 1) { this.outros((x) => x.send('{"t":"foi"}')); await this.ctx.storage.setAlarm(Date.now() + SEM_DONO); } }
  async webSocketClose(w) { await this.despede(w); }
  async webSocketError(w) { await this.despede(w); }
  async acaba(m) {
    this.nova = null; const s = await this.ctx.storage.get("s"); for (const w of this.ctx.getWebSockets()) this.fecha(w, FIM.encerrada, m);
    await this.ctx.storage.deleteAll(); await this.ctx.storage.deleteAlarm(); if (s) await vitrine(this.env).fetch("https://sala/poe", { method: "POST", body: JSON.stringify({ c: s.c, d: null }) });
  }
  /** Sala sem dono há um quarto de hora: apaga. */
  async alarm() { if (this.quem(1)) return this.ctx.storage.setAlarm(Date.now() + 6 * 3600e3); await this.acaba("A sala foi encerrada."); }

  // ---- os endereços de apoio
  stun() { return (this.env.STUN || "stun.cloudflare.com:3478,stun.l.google.com:19302,stun.cloudflare.com:443").split(",").map((x) => x.trim()).filter(Boolean); }
  /** Senha de três horas para o repassador (TURN). Fica uma hora na memória, então quem a recebe tem pelo menos duas; se não veio, só se tenta de novo daqui a um minuto. */
  turn() {
    const ag = Date.now(); if (this.senhas && ag < this.senhas.ate) return this.senhas.l;
    const s = this.senhas = { ate: ag + 60e3 }; s.l = this.busca().then((l) => { if (l.length) s.ate = ag + 3600e3; return l; }); return s.l;
  }
  /** Da Cloudflare, com a chave guardada em segredo, ou de um coturn próprio. */
  async busca() {
    const e = this.env; let l = [];
    try {
      if (e.TURN_CHAVE_ID && e.TURN_CHAVE) {
        const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${e.TURN_CHAVE_ID}/credentials/generate-ice-servers`, { method: "POST", signal: AbortSignal.timeout(2500), headers: { authorization: `Bearer ${e.TURN_CHAVE}`, "content-type": "application/json" }, body: '{"ttl":10800}' });
        if (r.ok) for (const s of [(await r.json()).iceServers].flat()) for (const x of [s.urls].flat()) if (s.username && !/:53(\?|$)/.test(x)) l.push([x, s.username, s.credential]);
      } else if (e.TURN_URLS && e.TURN_SEGREDO) {
        const n = `${Math.floor(Date.now() / 1000) + 10800}`; const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(e.TURN_SEGREDO), { name: "HMAC", hash: "SHA-1" }, false, ["sign"]);
        const c = btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.sign("HMAC", k, new TextEncoder().encode(n))))); for (const x of e.TURN_URLS.split(",")) l.push([x.trim(), n, c]);
      }
    } catch { l = []; }
    const peso = (x) => (/^turn:.*udp|^turn:[^?]*$/.test(x[0]) ? 0 : /^turns:.*:443/.test(x[0]) ? 1 : /^turns:/.test(x[0]) ? 2 : 3); return l.sort((a, b) => peso(a) - peso(b));
  }

  // ---- a vitrine: salas abertas a qualquer pessoa. Vai o piloto, nunca o nome digitado: assim ninguém precisa vigiar o que os outros escrevem
  /** Primeiro quem ainda espera gente e tem vaga; dentro de cada grupo, sorteio, para nenhuma sala esconder as outras. */
  async lista() {
    const ag = Date.now(); const r = [];
    for (const [k, x] of await this.ctx.storage.list({ prefix: "v:", limit: 200 })) { if (ag - x.t > 150e3) { await this.ctx.storage.delete(k); continue; } const { t, ...y } = x; r.push([(y.fase === "sala" && y.gente < 8 ? 0 : 1) + Math.random(), { ...y, ha: Math.round((ag - t) / 1000) }]); }
    return r.sort((a, b) => a[0] - b[0]).slice(0, 60).map((x) => x[1]);
  }
  async poe({ c, v, p, d }) {
    c = codigo(c); if (!c) return; if (!d) return this.ctx.storage.delete("v:" + c); const t = (x) => (typeof x === "string" ? x : "").replace(/[^\w.-]/g, "").slice(0, 24);
    await this.ctx.storage.put("v:" + c, { c, v, p, piloto: t(d.piloto), modo: t(d.modo), pista: t(d.pista), fase: d.fase === "corrida" ? "corrida" : "sala", gente: Math.min(8, Math.max(1, Number.isInteger(d.gente) ? d.gente : 1)), t: Date.now() });
  }
}
