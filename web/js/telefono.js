// Il telefono del giocatore: entra nella stanza, guarda in segreto il proprio personaggio, risponde al Narratore
// di notte, dichiara, accusa e vota di giorno. Le regole girano sulla TV: qui arrivano lo stato pubblico e,
// velati, i segreti di questo giocatore (personaggio, informazioni ricevute, la domanda del momento).
import { creaRete, RADICE, vela, svela } from './rete.js';
import { sbloccaAudio, suona } from './suoni.js';

const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const SUFF = q.get('rete') ? '&rete=' + q.get('rete') : '';
let rete = null;
let codice = (q.get('s') || '').toUpperCase().replace(/[^A-Z]/g, '');
let uid = '';
let nome = localStorage.getItem('bc_nome') || '';
let foto = localStorage.getItem('bc_foto') || '';
let slot = -1;
let S = null;            // stato pubblico mandato dalla TV
let mio = null;          // i miei segreti
let io = -1;             // il mio posto nella partita
let scelte = [];         // opzioni toccate per la domanda corrente
let domandaVista = -1;
let inviata = -1;        // id della domanda a cui ho già risposto
let scheda = 'io';       // io | piazza | azioni
let azione = null;       // azione del giorno in preparazione {tipo, passo, dati}
let nascosto = true;     // il personaggio è coperto finché non lo tocchi
let pagNote = 0;
let noteViste = Number(sessionStorage.getItem('bc_note') || 0);
let ultimaFase = '';
let P = {};              // dati dei personaggi (data/personaggi.json)
let AI = null;           // tutorial, regole, eventi (data/aiuto.json)
let ORD = {};            // ordine della notte per copione
let aiuto = { sez: 'tutorial', pag: 0, sel: '' };
let sospetti = {};       // appunti personali della notte
let segVelato = '';      // i miei segreti (velati) letti da labels/<posto>
let ascoltoSeg = -1;
let staccaSeg = null;

const TIPI = { cittadino: 'Cittadino', forestiero: 'Forestiero', scagnozzo: 'Scagnozzo', demone: 'Demone' };
const FASI = { rivela: 'Personaggi', notte: 'Notte', alba: 'Alba', giorno: 'Giorno', accuse: 'Accuse', voto: 'Votazione', crepuscolo: 'Crepuscolo', fine: 'Fine' };
const FRASI = { demone: 'è il Demone', scagnozzo: 'è uno Scagnozzo', male: 'è Malvagio', forestiero: 'è un Forestiero', in_gioco: 'è in gioco' };

function esc(s) { return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function gett(id) { return `img/gettoni/${id || '_vuoto'}.webp`; }
function ritr(id) { return id ? `img/ritratti/${id}.webp` : 'img/gettoni/_vuoto.webp'; }
function descr(id) { return AI?.descr?.[id] || P[id]?.abilita || ''; }
function seDich(id) { return AI?.se_dich?.[id] || ''; }
function nomeP(id) { return P[id]?.nome || id; }
function chiave() { return uid + ':' + codice; }
function testata() {
  const g = S && S.giorno ? ` <span class="tenue">· ${FASI[S.fase] || ''} ${S.giorno || ''}</span>` : '';
  return `<div class="testata"><h1>Blood on the Clocktower${g}</h1><div class="chi">${esc(nome)}</div></div>`;
}
function atto(k, v) {
  if (!rete || slot < 0) return Promise.resolve();
  return rete.push(`${RADICE}/${codice}/acts`, { s: slot, k, v: String(v ?? ''), t: Date.now() });
}
function vibra(ms = 120) { if (navigator.vibrate) { try { navigator.vibrate(ms); } catch (e) { /* ok */ } } }

// ------------------------------------------------------------------ selfie
// ritagliato quadrato e rimpicciolito (160 pixel, JPEG): sulla TV compare in un cerchio sull'angolo del personaggio
function selfieHtml() {
  return `<div class="selfie-riga"><label class="selfie">${foto ? `<img src="${foto}" alt="">` : '<span>FATTI UN SELFIE</span>'}<input type="file" accept="image/*" capture="user" id="scatto" hidden></label>
    <p class="tenue">${foto ? 'Tocca la foto per rifarla.' : 'La tua faccia comparirà sulla TV accanto al tuo personaggio, così tutti sanno chi è chi.'}</p></div>`;
}
function legaSelfie(poi) {
  const f = app.querySelector('#scatto');
  if (f) f.onchange = (e) => scatta(e.target.files[0], poi);
}
async function scatta(file, poi) {
  if (!file) return;
  try {
    const url = URL.createObjectURL(file);
    const im = new Image();
    await new Promise((ok, ko) => { im.onload = ok; im.onerror = ko; im.src = url; });
    const lato = Math.min(im.naturalWidth, im.naturalHeight);
    const c = document.createElement('canvas');
    c.width = c.height = 160;
    c.getContext('2d').drawImage(im, (im.naturalWidth - lato) / 2, (im.naturalHeight - lato) / 2, lato, lato, 0, 0, 160, 160);
    foto = c.toDataURL('image/jpeg', 0.75);
    URL.revokeObjectURL(url);
    try { localStorage.setItem('bc_foto', foto); } catch (e) { /* ok */ }
    if (slot >= 0 && rete) rete.set(`${RADICE}/${codice}/seats/${slot}/foto`, foto).catch(() => {});
  } catch (e) { /* foto illeggibile: resta quella di prima */ }
  poi();
}
function datiPosto() { return foto ? { uid, name: nome, foto } : { uid, name: nome }; }

// ------------------------------------------------------------------ ingresso
function schermataCodice(msg = '') {
  app.innerHTML = `${testata()}<div class="ingresso">
    <img class="cop" src="img/scene/copertina.webp" alt="">
    <div class="box"><h2>Entra a Ravenswood Bluff</h2>
    <p>Scrivi il codice di 4 lettere che vedi sulla TV.</p>
    <input id="cod" maxlength="4" placeholder="CODICE" autocapitalize="characters" autocomplete="off">
    <button class="grande" id="vai">ENTRA</button>${msg ? `<p class="male">${esc(msg)}</p>` : ''}</div>
    <div class="box"><h2>Sei il tavolo?</h2><p>Apri il gioco sulla TV, sull'iPad o sul computer che tutti vedono.</p>
    <a class="bottone" href="./${q.get('rete') ? '?rete=' + esc(q.get('rete')) : ''}">APRI IL TAVOLO</a></div></div>`;
  const i = app.querySelector('#cod');
  const vai = () => {
    const c = i.value.toUpperCase().replace(/[^A-Z]/g, '');
    if (c.length === 4) location.search = '?s=' + c + SUFF;
  };
  app.querySelector('#vai').onclick = vai;
  i.onkeydown = (e) => { if (e.key === 'Enter') vai(); };
}

function schermataNome(msg = '') {
  app.innerHTML = `${testata()}<div class="ingresso"><img class="cop" src="img/scene/taverna.webp" alt="">
    <div class="box"><h2>Come ti chiami?</h2><p>Il nome comparirà sulla piazza della TV.</p>
    <input id="nome" maxlength="12" placeholder="Il tuo nome" value="${esc(nome)}" autocomplete="off">${selfieHtml()}
    <button class="grande" id="entra">ENTRA</button>${msg ? `<p class="male">${esc(msg)}</p>` : ''}</div></div>`;
  const i = app.querySelector('#nome');
  i.oninput = () => { nome = i.value.slice(0, 12); };
  legaSelfie(() => schermataNome());
  const entra = async () => {
    const n = i.value.trim().slice(0, 12);
    if (!n) return;
    nome = n;
    localStorage.setItem('bc_nome', nome);
    sbloccaAudio();
    await siediti();
  };
  app.querySelector('#entra').onclick = entra;
  i.onkeydown = (e) => { if (e.key === 'Enter') entra(); };
}

async function siediti() {
  const attuali = (await rete.get(`${RADICE}/${codice}/seats`)) || {};
  for (let i = 0; i < 15; i++) {
    if (attuali[i]?.uid === uid) { slot = i; await rete.set(`${RADICE}/${codice}/seats/${i}`, datiPosto()); disegna(); return; }
  }
  for (let i = 0; i < 15; i++) {
    if (attuali[i]) continue;
    try {
      await rete.set(`${RADICE}/${codice}/seats/${i}`, datiPosto());
      slot = i;
      rete.set(`${RADICE}/${codice}/members/${uid}`, true).catch(() => {});
      disegna();
      return;
    } catch (e) { /* posto appena preso: provo il successivo */ }
  }
  schermataNome('Il tavolo è al completo (15 giocatori).');
}

// ------------------------------------------------------------------ sala d'attesa
function sala() {
  document.body.className = '';
  const capo = S.capo === slot;
  const o = S.opz || {};
  const n = (S.g || []).length;
  let h = `${testata()}<div class="sala">
    <div class="box"><h2>Giocatori: ${n}${n < 5 ? ' <span class="tenue">(minimo 5)</span>' : ''}</h2>
    <div class="elenco">${(S.g || []).map((p) => `<div class="${p.s === slot ? 'oro' : ''}">${esc(p.n)}${p.b ? ' <span class="tenue">(finto)</span>' : ''}</div>`).join('')}</div>${selfieHtml()}</div>`;
  if (capo) {
    const C = { tb: 'Trouble Brewing', bmr: 'Bad Moon Rising', sv: 'Sects & Violets' };
    h += `<div class="box"><h3>Copione</h3><div class="cop">${['tb', 'bmr', 'sv'].map((e) => `<button data-k="ed" data-v="${e}" class="${o.ed === e ? 'si' : ''}"><img src="img/scene/cop_${e}.webp" alt="">${C[e]}</button>`).join('')}</div></div>
      <div class="box"><div class="riga"><span>Giocatori finti: <b>${o.finti}</b></span><span><button class="piccolo" data-k="finti" data-v="-">-</button> <button class="piccolo" data-k="finti" data-v="+">+</button></span></div>
      <div class="riga"><span>Discussione: <b>${o.durata} min</b></span><span><button class="piccolo" data-k="durata" data-v="-">-</button> <button class="piccolo" data-k="durata" data-v="+">+</button></span></div>
      <div class="riga"><span>Voce del Narratore: <b>${o.voce ? 'sì' : 'no'}</b></span><button class="piccolo" data-k="voce">CAMBIA</button></div></div>
      <button class="grande" data-k="via" ${S.ok ? '' : 'disabled'}>INIZIA LA PARTITA</button>`;
  } else {
    const c = (S.g || []).find((p) => p.s === S.capo);
    h += `<div class="box centro"><h2>Sei dentro</h2><p>Quando ci siete tutti, ${c ? esc(c.n) : 'il tavolo'} fa partire la partita. Tieni il telefono lontano dagli sguardi: il tuo personaggio è segreto.</p></div>`;
  }
  h += '<button class="chiaro" id="aiutosala">TUTORIAL, REGOLE E PERSONAGGI</button></div>';
  if (scheda === 'aiuto') h = `${testata()}<div class="principale">${aiutoHtml()}</div><button class="grande chiaro" id="chiudiaiuto">TORNA ALLA SALA</button>`;
  app.innerHTML = h;
  legaSelfie(() => disegna());
  app.querySelectorAll('[data-k]').forEach((b) => { b.onclick = () => { suona('tocca'); atto(b.dataset.k, b.dataset.v || ''); }; });
  const as = app.querySelector('#aiutosala'); if (as) as.onclick = () => { scheda = 'aiuto'; sala(); };
  const ca = app.querySelector('#chiudiaiuto'); if (ca) ca.onclick = () => { scheda = 'io'; sala(); };
  collegaAiuto(app);
}

// ------------------------------------------------------------------ partita
function inviaAzione(dati) {
  suona('carta');
  atto('a', vela(JSON.stringify(dati), chiave()));
  azione = null;
  disegna();
}

function rispondi(d, c) {
  inviata = d.id;
  suona('carta');
  atto('r', vela(JSON.stringify({ q: d.id, c }), chiave())).catch(() => { inviata = -1; disegna(); });
  disegna();
}

function faseHtml() {
  let x = '';
  if (S.fase === 'giorno' || S.fase === 'accuse') {
    const t = S.tempo >= 0 ? `${Math.floor(S.tempo / 60)}:${String(S.tempo % 60).padStart(2, '0')}` : '';
    x = S.fase === 'giorno' ? `discussione · ${t}` : `accuse · ${t} · servono ${S.serve} voti`;
  } else if (S.fase === 'notte') x = 'tieni gli occhi sul telefono';
  const GUIDA = {
    rivela: 'Guarda il tuo personaggio coprendo lo schermo, poi tocca HO VISTO.',
    notte: 'Aspetta: quando tocca a te il telefono vibra e ti fa una domanda.',
    alba: 'Il Narratore annuncia sulla TV chi è morto stanotte.',
    giorno: 'Discutete a voce. Dichiararti (in AZIONI) rende credibili le tue informazioni, ma ti espone al Demone.',
    accuse: 'In AZIONI › ACCUSA puoi accusare un giocatore (una volta al giorno).',
    voto: 'Vota SÌ o NO quando il telefono te lo chiede.',
    crepuscolo: 'Il sole tramonta: si giustizia chi è sul patibolo.',
  };
  const g = scheda === 'aiuto' ? '' : (GUIDA[S.fase] || '');
  return `<div class="fase box"><span class="t">${esc(FASI[S.fase] || '')} ${S.giorno || ''}</span><span class="x">${esc(x)}</span></div>${g ? `<div class="guida">${esc(g)}</div>` : ''}`;
}

// il mio personaggio (coperto finché non lo tocco)
function ioHtml() {
  if (!mio) return '<div class="box centro">Partita in corso: segui dalla TV, entrerai nella prossima.</div>';
  const all = mio.all === 'male' ? '<span class="male">Malvagio</span>' : '<span class="bene">Buono</span>';
  const extra = mio.extra ? `<p class="abil tenue">Abilità presa dal Filosofo: ${esc(nomeP(mio.extra))}</p>` : '';
  let h = `<div class="io ${nascosto ? 'velato' : ''}" id="tocca-io">`;
  if (nascosto) h += `<img class="gett" src="${gett('_vuoto')}" alt=""><p class="tenue centro">Tocca la pietra per vedere il tuo personaggio (copri lo schermo).</p>`;
  else h += `<div class="carta"><img class="ritr" src="${ritr(mio.r)}" alt=""><div class="dx"><div class="nome">${esc(mio.nome)}</div><div class="all">${esc(TIPI[mio.tipo] || '')} · ${all}</div>
    <p class="abil">${esc(descr(mio.r) || mio.abil)}</p></div></div>${extra}`;
  h += '</div>';
  h += noteHtml();
  return h;
}

let vistaNote = 'info';
// ciò che sai sui personaggi dichiarati in piazza: consigli e contraddizioni
function dichiarati() {
  const out = [];
  S.g.forEach((p, i) => {
    if (i === io || !p.d) return;
    const r = [];
    const stessi = S.g.map((q, j) => ({ q, j })).filter((x) => x.j !== i && x.q.d === p.d);
    if ((mio?.soci || []).includes(i)) r.push('È un tuo alleato Malvagio: sta bluffando, aiutalo a essere creduto.');
    else if ((mio?.bluff || []).includes(p.d)) r.push('Questo personaggio non è in gioco (è uno dei tuoi bluff): sta mentendo.');
    if (p.d === mio?.r) {
      r.push(mio.all === 'bene' ? `È il tuo stesso personaggio: mente${(S.copione || []).includes('drunk') ? ', a meno che l\'Ubriacone non sia tu senza saperlo' : ''}.` : 'Dice di essere ciò che sei tu.');
    }
    const altri = stessi.filter((x) => x.j !== io).map((x) => x.q.n);
    if (altri.length) r.push(`Anche ${altri.join(', ')} dice di esserlo: almeno uno mente.`);
    r.push(seDich(p.d));
    out.push({ i, p, testo: r.join(' ') });
  });
  return out;
}

function noteHtml() {
  const note = (mio?.note || []).slice().reverse();
  const dic = dichiarati();
  if (!note.length && !dic.length) return '';
  if (vistaNote === 'info' && !note.length) vistaNote = 'dich';
  if (vistaNote === 'dich' && !dic.length) vistaNote = 'info';
  const linguette = `<div class="linguette"><button class="piccolo ${vistaNote === 'info' ? 'sel' : ''}" id="vn-info" ${note.length ? '' : 'disabled'}>COSA SAI (${note.length})</button><button class="piccolo ${vistaNote === 'dich' ? 'sel' : ''}" id="vn-dich" ${dic.length ? '' : 'disabled'}>DICHIARATI (${dic.length})</button></div>`;
  if (vistaNote === 'dich') {
    const per = 2;
    const pagine = Math.max(1, Math.ceil(dic.length / per));
    pagNote = Math.min(pagNote, pagine - 1);
    let h = `<div class="box note">${linguette}${dic.slice(pagNote * per, pagNote * per + per).map((d) => `<div class="n dich"><img src="${ritr(d.p.d)}" alt=""><div><b>${esc(d.p.n)}</b> dice di essere <b>${esc(nomeP(d.p.d))}</b>${d.p.v ? '' : ' (morto)'}<br>${esc(d.testo)}</div></div>`).join('')}`;
    if (pagine > 1) h += `<div class="pagine"><button class="piccolo" id="np" ${pagNote <= 0 ? 'disabled' : ''}>INDIETRO</button><span class="tenue">${pagNote + 1} / ${pagine}</span><button class="piccolo" id="nn" ${pagNote >= pagine - 1 ? 'disabled' : ''}>AVANTI</button></div>`;
    return h + '</div>';
  }
  const per = 3;
  const pagine = Math.max(1, Math.ceil(note.length / per));
  pagNote = Math.min(pagNote, pagine - 1);
  const nuove = note.length - noteViste;
  const vis = note.slice(pagNote * per, pagNote * per + per);
  let h = `<div class="box note">${linguette}${vis.map((n, k) => `<div class="n ${pagNote === 0 && k < nuove ? 'nuova' : ''}">${esc(n)}</div>`).join('')}`;
  if (pagine > 1) h += `<div class="pagine"><button class="piccolo" id="np" ${pagNote <= 0 ? 'disabled' : ''}>PIÙ RECENTI</button><span class="tenue">${pagNote + 1} / ${pagine}</span><button class="piccolo" id="nn" ${pagNote >= pagine - 1 ? 'disabled' : ''}>PRECEDENTI</button></div>`;
  h += '</div>';
  return h;
}

function piazzaHtml() {
  return `${notiziaHtml()}<div class="piazza">${S.g.map((p, i) => {
    const c = ['g'];
    if (!p.v) c.push('morto');
    if (i === io) c.push('me');
    if (S.blocco && S.blocco.p === i) c.push('blocco');
    const stato = [];
    if (p.d) stato.push(nomeP(p.d));
    if (!p.v) stato.push(p.f ? 'morto, 1 voto' : 'morto');
    if ((S.nominati || []).includes(i)) stato.push('accusato');
    return `<div class="${c.join(' ')}"><img src="${p.d ? ritr(p.d) : gett('_vuoto')}" alt=""><div class="n">${esc(p.n)}<small>${esc(stato.join(' · '))}</small></div></div>`;
  }).join('')}</div>`;
}

// l'ultima cosa annunciata dal Narratore sulla TV
function notiziaHtml() {
  const n = S.narra || {};
  if (!n.testo) return '';
  return `<div class="box notizia"><b>${esc(n.titolo || 'Il Narratore')}</b> ${esc(n.testo)}</div>`;
}
let pagCron = 0;
function cronacaHtml() {
  const l = (S.log || []).slice().reverse();
  const per = 7;
  const pagine = Math.max(1, Math.ceil(l.length / per));
  pagCron = Math.min(pagCron, pagine - 1);
  let h = `${notiziaHtml()}<div class="box note cronaca"><h3>Cronaca pubblica: ciò che è successo in piazza</h3>${l.slice(pagCron * per, pagCron * per + per).map((x) => `<div class="n">${esc(x)}</div>`).join('') || '<p class="tenue">Ancora nulla.</p>'}`;
  if (pagine > 1) h += `<div class="pagine"><button class="piccolo" id="cp" ${pagCron <= 0 ? 'disabled' : ''}>PIÙ RECENTI</button><span class="tenue">${pagCron + 1} / ${pagine}</span><button class="piccolo" id="cn" ${pagCron >= pagine - 1 ? 'disabled' : ''}>PRECEDENTI</button></div>`;
  return h + '</div>';
}

// ------------------------------------------------------------------ domande del Narratore
function domandaHtml(d) {
  if (d.tipo === 'voto') {
    const b = S.g[d.accusato];
    const si = scelte[0] === 'si'; const no = scelte[0] === 'no';
    const dich = b?.d ? `<div class="ruolo">dice di essere <b>${esc(nomeP(b.d))}</b></div><p class="pot">${esc(descr(b.d))}</p>` : '<p class="pot tenue">Non si è dichiarato.</p>';
    return `<div class="box voto"><h2>Votazione</h2><div class="accusato"><img src="${ritr(b?.d)}" alt=""><div><div class="chi">${esc(b?.n || '')}</div>${dich}</div></div>
      <p class="centro">${esc(d.testo)}</p>
      <div class="bott"><button class="si ${si ? 'scelta' : ''}" data-s="si">SÌ</button><button class="${no ? 'scelta' : ''}" data-s="no">NO</button></div>
      <button class="grande" id="conferma" ${scelte.length ? '' : 'disabled'}>CONFERMA IL VOTO</button></div>`;
  }
  if (d.tipo === 'visto') {
    return `<div class="box io"><h2>${esc(d.titolo)}</h2>${ioHtmlGrande()}<button class="grande" data-ok="1">HO VISTO</button></div>`;
  }
  let classe = 'nomi';
  if (d.tipo === 'personaggio') classe = 'pers';
  else if (d.tipo === 'sino') classe = 'sino';
  else if (d.opz.length <= 4) classe = 'nomi due';
  let h = `<div class="box domanda"><h2>${esc(d.titolo)}</h2><p class="t">${esc(d.testo)}</p>`;
  if (d.tipo === 'personaggio' && scelte.length === 1) h += anteprima(scelte[0]);
  h += `<div class="scelte ${classe}">`;
  for (const o of d.opz) {
    const sc = scelte.includes(String(o.k)) ? ' scelta' : '';
    if (d.tipo === 'personaggio') h += `<button class="opz${sc}" data-s="${esc(o.k)}"><img src="${ritr(o.k)}" alt="">${esc(nomeP(o.k))}</button>`;
    else {
      const morto = d.tipo === 'giocatori' && S.g[Number(o.k)] && !S.g[Number(o.k)].v;
      h += `<button class="opz${sc}${morto ? ' morto' : ''}" data-s="${esc(o.k)}">${esc(o.t)}</button>`;
    }
  }
  h += '</div>';
  const pronto = scelte.length >= d.min && scelte.length <= d.max;
  const quante = d.max > 1 ? ` (${scelte.length} / ${d.max})` : '';
  const testoBott = d.min === 0 && scelte.length === 0 ? 'NESSUNO' : 'CONFERMA' + quante;
  h += `<button class="grande" id="conferma" ${pronto ? '' : 'disabled'}>${testoBott}</button></div>`;
  return h;
}

function anteprima(id) {
  if (!P[id]) return '';
  return `<div class="anteprima"><img src="${ritr(id)}" alt=""><div><b>${esc(nomeP(id))}</b> <span class="tenue">${esc(TIPI[P[id].tipo])}</span><br>${esc(descr(id))}</div></div>`;
}

function ioHtmlGrande() {
  if (!mio) return '';
  const all = mio.all === 'male' ? '<span class="male">Malvagio</span>' : '<span class="bene">Buono</span>';
  return `<img class="ritr-grande" src="${ritr(mio.r)}" alt=""><div class="nome">${esc(mio.nome)}</div><div class="all">${esc(TIPI[mio.tipo] || '')} · ${all}</div><p class="spiega">${esc(descr(mio.r) || mio.abil)}</p>${consigli()}`;
}

// due righe per orientarsi, secondo il tipo di personaggio
function consigli() {
  if (!mio) return '';
  const t = {
    cittadino: 'Sei Buono. Condividi ciò che scopri (magari non subito) e aiuta il villaggio a giustiziare il Demone.',
    forestiero: 'Sei Buono, ma la tua abilità può danneggiare il villaggio: decidi tu quando rivelarti.',
    scagnozzo: 'Sei Malvagio: proteggi il Demone, semina dubbi e fingi di essere un personaggio Buono (dichiaralo dal telefono).',
    demone: 'Sei il Demone: di notte uccidi, di giorno fingi di essere Buono. Usa i bluff che il Narratore ti ha dato.',
  };
  return `<p class="tenue centro" style="font-size:15px">${esc(t[mio.tipo] || '')}</p>`;
}

// ------------------------------------------------------------------ notte senza domande
function notteHtml() {
  const vivi = S.g.map((p, i) => ({ p, i })).filter((x) => x.i !== io);
  return `<div class="notte-box"><div class="grosso">È notte a Ravenswood Bluff</div>
    <p>Tieni gli occhi sul telefono: il Narratore ti chiamerà qui se devi agire. Intanto puoi annotare i tuoi sospetti (restano solo su questo telefono).</p>
    <div class="sospetti">${vivi.map((x) => `<button data-sosp="${x.i}" class="${sospetti[x.i] ? 's' + sospetti[x.i] : ''}">${esc(x.p.n)}</button>`).join('')}</div></div>`;
}

// ------------------------------------------------------------------ azioni del giorno
function azioniHtml() {
  const vivo = io >= 0 && S.g[io].v;
  const giorno = ['giorno', 'accuse'].includes(S.fase);
  if (azione) return azioneHtml();
  const capo = S.capo === slot;
  let h = '<div class="box"><h3>Azioni pubbliche</h3><p class="tenue" style="font-size:15px">Tutti le vedono sulla TV. Chiunque può bluffare: solo il vero personaggio ha effetto.</p></div><div class="azioni">';
  h += `<button data-az="dichiara" ${giorno ? '' : 'disabled'}>DICHIARA UN PERSONAGGIO</button>`;
  const puoAccusare = vivo && S.fase === 'accuse' && !(S.hanno || []).includes(io);
  h += `<button data-az="nomina" ${puoAccusare ? '' : 'disabled'}>ACCUSA</button>`;
  h += `<button data-az="giustiziere" ${giorno && vivo ? '' : 'disabled'}>GIUSTIZIERE: COLPISCI</button>`;
  h += `<button data-az="pettegolo" ${giorno && vivo ? '' : 'disabled'}>PETTEGOLEZZO</button>`;
  if (S.ed === 'sv' && S.giorno === 1) h += `<button class="largo" data-az="giocoliere" ${giorno && vivo ? '' : 'disabled'}>GIOCOLIERE: INDOVINA I PERSONAGGI</button>`;
  if (mio?.az?.includes('artista')) h += `<button class="largo" data-az="artista" ${giorno ? '' : 'disabled'}>ARTISTA: DOMANDA PRIVATA</button>`;
  if (mio?.az?.includes('savant')) h += `<button class="largo" data-az="savant" ${giorno ? '' : 'disabled'}>SAVANT: VISITA IL NARRATORE</button>`;
  h += '</div>';
  if (capo && giorno) {
    h += `<div class="box"><h3>Comandi del tavolo</h3><div class="azioni">
      ${S.fase === 'giorno' ? '<button data-tav="accuse">APRI LE ACCUSE</button>' : ''}<button data-tav="fine">CHIUDI IL GIORNO</button>
      <button data-tav="piu">+1 MINUTO</button><button data-tav="pausa">${S.pausa ? 'RIPRENDI' : 'PAUSA'}</button></div></div>`;
  }
  if (!giorno) h += '<div class="box centro tenue">Le azioni pubbliche si usano di giorno.</div>';
  return h;
}

function scegliGiocatoreHtml(titolo, testo, filtro) {
  return `<div class="box domanda"><h2>${esc(titolo)}</h2><p class="t">${esc(testo)}</p><div class="scelte nomi">${S.g.map((p, i) => filtro(p, i)
    ? `<button class="opz${p.v ? '' : ' morto'}" data-ag="${i}">${esc(p.n)}</button>` : '').join('')}</div><button class="grande chiaro" id="annulla">ANNULLA</button></div>`;
}
function scegliPersonaggioHtml(titolo, testo, ids) {
  const sel = azione?.anteprima || '';
  return `<div class="box domanda"><h2>${esc(titolo)}</h2><p class="t">${esc(sel ? 'Tocca di nuovo il ritratto (o CONFERMA) per scegliere.' : testo)}</p>${sel ? anteprima(sel) : ''}<div class="scelte pers">${ids.map((id) =>
    `<button class="opz${id === sel ? ' scelta' : ''}" data-ap="${id}"><img src="${ritr(id)}" alt="">${esc(nomeP(id))}</button>`).join('')}</div>
    <div class="riga">${sel ? `<button class="grande" id="confpers">CONFERMA</button>` : ''}<button class="grande chiaro" id="annulla">ANNULLA</button></div></div>`;
}
function scegliFraseHtml(titolo) {
  return `<div class="box domanda"><h2>${esc(titolo)}</h2><p class="t">Che cosa vuoi affermare?</p><div class="scelte nomi due">${Object.keys(FRASI).map((k) =>
    `<button class="opz" data-af="${k}">... ${esc(FRASI[k])}</button>`).join('')}</div><button class="grande chiaro" id="annulla">ANNULLA</button></div>`;
}

function azioneHtml() {
  const a = azione;
  const copione = S.copione || [];
  switch (a.tipo) {
    case 'dichiara': return scegliPersonaggioHtml('Dichiara un personaggio', 'Scegli il personaggio che sostieni di essere: comparirà sulla TV accanto al tuo nome.', copione);
    case 'nomina': return scegliGiocatoreHtml('Accusa', 'Chi accusi? Poi tutti votano: se i voti bastano, va sul patibolo.', (p, i) => !(S.nominati || []).includes(i));
    case 'giustiziere': return scegliGiocatoreHtml('Giustiziere', 'Scegli pubblicamente un giocatore: se sei il vero Giustiziere e lui è il Demone, muore.', (p, i) => i !== io && p.v);
    case 'pettegolo':
    case 'artista':
      if (a.passo === 0) return scegliFraseHtml(a.tipo === 'artista' ? 'Domanda dell\'Artista' : 'Pettegolezzo');
      if (a.frase === 'in_gioco') return scegliPersonaggioHtml(a.tipo === 'artista' ? 'Artista' : 'Pettegolezzo', 'Quale personaggio è in gioco?', copione);
      return scegliGiocatoreHtml(a.tipo === 'artista' ? 'Artista' : 'Pettegolezzo', 'Di chi parli?', () => true);
    case 'giocoliere': {
      if (a.passo === 'p') return scegliPersonaggioHtml('Giocoliere', `Che personaggio è ${S.g[a.gioc].n}?`, copione);
      const fatte = a.coppie.map(([g, r]) => `${S.g[g].n}: ${nomeP(r)}`).join(' · ');
      return `<div class="box domanda"><h2>Giocoliere</h2><p class="t">Scegli fino a 5 giocatori e indovinane il personaggio. ${esc(fatte)}</p><div class="scelte nomi">${S.g.map((p, i) =>
        i !== io && !a.coppie.some(([g]) => g === i) ? `<button class="opz" data-ag="${i}">${esc(p.n)}</button>` : '').join('')}</div>
        <button class="grande" id="fatto" ${a.coppie.length ? '' : 'disabled'}>ANNUNCIA (${a.coppie.length} / 5)</button><button class="grande chiaro" id="annulla">ANNULLA</button></div>`;
    }
    default: return '';
  }
}

function sceltaAzioneGiocatore(i) {
  const a = azione;
  if (a.tipo === 'nomina') return inviaAzione({ a: 'nomina', b: i });
  if (a.tipo === 'giustiziere') return inviaAzione({ a: 'giustiziere', v: [i] });
  if (a.tipo === 'pettegolo' || a.tipo === 'artista') return inviaAzione({ a: a.tipo, v: [a.frase, String(i)] });
  if (a.tipo === 'giocoliere') { a.gioc = i; a.passo = 'p'; disegna(); }
}
function sceltaAzionePersonaggio(id) {
  const a = azione;
  if (a.anteprima !== id) { a.anteprima = id; disegna(); return; }
  a.anteprima = '';
  if (a.tipo === 'dichiara') return inviaAzione({ a: 'dichiara', v: [id] });
  if (a.tipo === 'pettegolo' || a.tipo === 'artista') return inviaAzione({ a: a.tipo, v: ['in_gioco', id] });
  if (a.tipo === 'giocoliere') {
    a.coppie.push([a.gioc, id]); a.passo = 'g';
    if (a.coppie.length >= 5) return finisciGiocoliere();
    disegna();
  }
}
function finisciGiocoliere() {
  const v = [];
  for (const [g, r] of azione.coppie) v.push(String(g), r);
  inviaAzione({ a: 'giocoliere', v });
}

// ------------------------------------------------------------------ fine partita
function fineHtml() {
  const bene = S.vince === 'bene';
  document.body.className = bene ? 'fine-bene' : 'fine-male';
  let h = `<div class="box fine centro"><h2 style="font-size:30px">${bene ? 'Vince il Bene!' : 'Vince il Male!'}</h2><p>${esc(S.motivo || '')}</p></div>
    <div class="box fine"><div class="ruoli">${S.g.map((p, i) => {
    const r = S.ruoli?.[i];
    if (!r) return '';
    return `<div class="fr"><img src="${ritr(r.r)}" alt=""><span><b>${esc(p.n)}</b><br><span class="${r.m ? 'male' : 'bene'}">${esc(nomeP(r.r))}</span></span></div>`;
  }).join('')}</div></div>`;
  if (S.capo === slot) h += '<button class="grande" id="ancora">NUOVA PARTITA</button>';
  return h;
}

// ------------------------------------------------------------------ disegno
function partita() {
  const d = mio?.d && mio.d.id !== undefined && mio.d.id !== inviata ? mio.d : null;
  if (d && d.id !== domandaVista) {
    domandaVista = d.id;
    scelte = [];
    suona(d.tipo === 'voto' ? 'voto' : 'turno');
    vibra(d.tipo === 'voto' ? 200 : 140);
  }
  const notte = S.fase === 'notte';
  document.body.className = notte ? 'notte' : (['giorno', 'accuse', 'voto'].includes(S.fase) ? 'giorno' : '');
  const nuove = (mio?.note || []).length - noteViste;
  let corpo = '';
  if (S.fase === 'fine') corpo = fineHtml();
  else if (d) corpo = domandaHtml(d);
  else if (inviata >= 0 && mio?.d && mio.d.id === inviata) corpo = `<div class="box centro"><h2>Scelta inviata</h2><p class="tenue">Il Narratore prende nota.</p></div>${scheda === 'io' ? ioHtml() : ''}`;
  else if (notte && scheda !== 'io') corpo = notteHtml();
  else if (scheda === 'aiuto') corpo = aiutoHtml();
  else if (scheda === 'cronaca') corpo = cronacaHtml();
  else if (scheda === 'piazza') corpo = piazzaHtml();
  else if (scheda === 'azioni') corpo = azioniHtml();
  else corpo = ioHtml();
  let h = `${testata()}${S.fase !== 'fine' ? faseHtml() : ''}<div class="principale">${corpo}</div>`;
  if (S.fase !== 'fine' && !(d && d.tipo === 'visto')) {
    h += `<div class="piede"><button data-tab="io" class="${scheda === 'io' ? 'su' : ''}">IO${nuove > 0 ? `<span class="badge">${nuove}</span>` : ''}</button>
      <button data-tab="piazza" class="${scheda === 'piazza' ? 'su' : ''}">${notte ? 'APPUNTI' : 'PIAZZA'}</button>
      <button data-tab="cronaca" class="${scheda === 'cronaca' ? 'su' : ''}">DIARIO</button>
      <button data-tab="azioni" class="${scheda === 'azioni' ? 'su' : ''}" ${notte ? 'disabled' : ''}>AZIONI</button>
      <button data-tab="aiuto" class="${scheda === 'aiuto' ? 'su' : ''}">AIUTO</button></div>`;
  }
  app.innerHTML = h;
  collega(d);
}

function collega(d) {
  app.querySelectorAll('[data-s]').forEach((b) => {
    b.onclick = () => {
      const k = b.dataset.s;
      suona('tocca');
      if (d.max > 1) {
        if (scelte.includes(k)) scelte = scelte.filter((x) => x !== k);
        else if (scelte.length < d.max) scelte.push(k);
      } else scelte = scelte[0] === k && d.min === 0 ? [] : [k];
      partita();
    };
  });
  const conf = app.querySelector('#conferma');
  if (conf) conf.onclick = () => rispondi(d, scelte);
  const ok = app.querySelector('[data-ok]');
  if (ok) ok.onclick = () => { nascosto = true; rispondi(d, ['ok']); };
  app.querySelectorAll('[data-tab]').forEach((b) => { b.onclick = () => { suona('tocca'); scheda = b.dataset.tab; azione = null; if (scheda === 'io') { noteViste = (mio?.note || []).length; sessionStorage.setItem('bc_note', noteViste); } partita(); }; });
  const ti = app.querySelector('#tocca-io');
  if (ti) ti.onclick = () => { nascosto = !nascosto; noteViste = (mio?.note || []).length; sessionStorage.setItem('bc_note', noteViste); partita(); };
  const np = app.querySelector('#np'); if (np) np.onclick = (e) => { e.stopPropagation(); pagNote--; partita(); };
  const nn = app.querySelector('#nn'); if (nn) nn.onclick = (e) => { e.stopPropagation(); pagNote++; partita(); };
  const vi = app.querySelector('#vn-info'); if (vi) vi.onclick = (e) => { e.stopPropagation(); vistaNote = 'info'; pagNote = 0; partita(); };
  const vd = app.querySelector('#vn-dich'); if (vd) vd.onclick = (e) => { e.stopPropagation(); vistaNote = 'dich'; pagNote = 0; partita(); };
  const cp = app.querySelector('#cp'); if (cp) cp.onclick = () => { pagCron--; partita(); };
  const cn = app.querySelector('#cn'); if (cn) cn.onclick = () => { pagCron++; partita(); };
  app.querySelectorAll('[data-sosp]').forEach((b) => {
    b.onclick = () => { const k = b.dataset.sosp; sospetti[k] = ((sospetti[k] || 0) + 1) % 3; localStorage.setItem('bc_sosp_' + codice, JSON.stringify(sospetti)); suona('tocca'); partita(); };
  });
  app.querySelectorAll('[data-az]').forEach((b) => {
    b.onclick = () => {
      suona('tocca');
      const t = b.dataset.az;
      if (t === 'savant') { inviaAzione({ a: 'savant', v: [] }); return; }
      azione = { tipo: t, passo: 0, coppie: [] };
      partita();
    };
  });
  app.querySelectorAll('[data-tav]').forEach((b) => { b.onclick = () => { suona('tocca'); atto('tavolo', b.dataset.tav); }; });
  app.querySelectorAll('[data-ag]').forEach((b) => { b.onclick = () => sceltaAzioneGiocatore(Number(b.dataset.ag)); });
  app.querySelectorAll('[data-ap]').forEach((b) => { b.onclick = () => sceltaAzionePersonaggio(b.dataset.ap); });
  app.querySelectorAll('[data-af]').forEach((b) => { b.onclick = () => { azione.frase = b.dataset.af; azione.passo = 1; partita(); }; });
  const an = app.querySelector('#annulla'); if (an) an.onclick = () => { azione = null; partita(); };
  const fa = app.querySelector('#fatto'); if (fa) fa.onclick = () => finisciGiocoliere();
  const cfp = app.querySelector('#confpers'); if (cfp) cfp.onclick = () => sceltaAzionePersonaggio(azione.anteprima);
  const anc = app.querySelector('#ancora'); if (anc) anc.onclick = () => atto('ancora', '');
  collegaAiuto(app);
}

// ------------------------------------------------------------------ aiuto: tutorial, regole, personaggi, notte, eventi
const SEZ_AIUTO = [['tutorial', 'Tutorial'], ['regole', 'Regole'], ['personaggi', 'Personaggi'], ['notte', 'Notte'], ['eventi', 'Eventi']];
function aiutoHtml() {
  if (!AI) return '<div class="box centro">Aiuto non disponibile.</div>';
  let h = `<div class="aiuto-tab">${SEZ_AIUTO.map(([k, t]) => `<button class="piccolo ${aiuto.sez === k ? 'su' : ''}" data-sez="${k}">${t}</button>`).join('')}</div>`;
  let pagine = 1;
  let corpo = '';
  const ed = S?.ed || S?.opz?.ed || 'tb';
  switch (aiuto.sez) {
    case 'tutorial': {
      pagine = AI.tutorial.length;
      const p = AI.tutorial[Math.min(aiuto.pag, pagine - 1)];
      corpo = `<div class="box pagina"><img class="ill" src="img/scene/${p.img}.webp" alt=""><h2>${esc(p.titolo)}</h2><p>${esc(p.testo)}</p></div>`;
      break;
    }
    case 'regole': {
      pagine = AI.regole.length;
      const r = AI.regole[Math.min(aiuto.pag, pagine - 1)];
      corpo = `<div class="box pagina"><h2>${esc(r.titolo)}</h2><ul>${r.punti.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></div>`;
      break;
    }
    case 'eventi': {
      pagine = AI.eventi.length;
      const e = AI.eventi[Math.min(aiuto.pag, pagine - 1)];
      corpo = `<div class="box pagina"><img class="ill" src="img/scene/${e.img}.webp" alt=""><h2>${esc(e.titolo)}</h2><p>${esc(e.testo)}</p></div>`;
      break;
    }
    case 'personaggi': {
      const ids = Object.values(P).filter((p) => p.ed === ed).map((p) => p.id);
      if (aiuto.sel && P[aiuto.sel]) {
        const p = P[aiuto.sel];
        corpo = `<div class="box pagina pers"><img class="ritr-grande" src="${ritr(p.id)}" alt=""><h2>${esc(p.nome)} <span class="tenue">(${esc(p.en)})</span></h2>
          <p class="tenue">${esc(TIPI[p.tipo])} · ${['cittadino', 'forestiero'].includes(p.tipo) ? 'Buono' : 'Malvagio'}</p>
          <p>${esc(descr(p.id))}</p><p class="tenue">${esc(seDich(p.id))}</p><button class="grande chiaro" id="indietro">TUTTI I PERSONAGGI</button></div>`;
      } else {
        corpo = `<div class="scelte pers">${ids.map((id) => `<button class="opz" data-info="${id}"><img src="${ritr(id)}" alt="">${esc(nomeP(id))}</button>`).join('')}</div>`;
      }
      break;
    }
    case 'notte': {
      const voce = (id) => id === 'minion_info' ? 'Gli Scagnozzi si riconoscono' : id === 'demon_info' ? 'Il Demone conosce Scagnozzi e bluff' : nomeP(id);
      const o = ORD[ed] || { prima: [], altre: [] };
      corpo = `<div class="box pagina notte-ord"><h3>Prima notte</h3><p>${o.prima.map((id, i) => `${i + 1}. ${esc(voce(id))}`).join(' · ')}</p>
        <h3>Altre notti</h3><p>${o.altre.map((id, i) => `${i + 1}. ${esc(voce(id))}`).join(' · ')}</p></div>`;
      break;
    }
    default: break;
  }
  h += corpo;
  if (pagine > 1) h += `<div class="pagine"><button class="piccolo" id="ap" ${aiuto.pag <= 0 ? 'disabled' : ''}>INDIETRO</button><span class="tenue">${aiuto.pag + 1} / ${pagine}</span><button class="piccolo" id="an" ${aiuto.pag >= pagine - 1 ? 'disabled' : ''}>AVANTI</button></div>`;
  return h;
}
function collegaAiuto(root) {
  root.querySelectorAll('[data-sez]').forEach((b) => { b.onclick = () => { suona('tocca'); aiuto = { sez: b.dataset.sez, pag: 0, sel: '' }; disegna(); }; });
  root.querySelectorAll('[data-info]').forEach((b) => { b.onclick = () => { suona('tocca'); aiuto.sel = b.dataset.info; disegna(); }; });
  const ap = root.querySelector('#ap'); if (ap) ap.onclick = () => { aiuto.pag--; disegna(); };
  const an = root.querySelector('#an'); if (an) an.onclick = () => { aiuto.pag++; disegna(); };
  const ind = root.querySelector('#indietro'); if (ind) ind.onclick = () => { aiuto.sel = ''; disegna(); };
}

function disegna() {
  if (!S) { app.innerHTML = `${testata()}<div class="ingresso"><div class="box centro">Collegamento al tavolo...</div></div>`; return; }
  if (slot < 0) { if (!app.querySelector('#nome')) schermataNome(); return; }
  if (S.fase === 'sala') { sala(); return; }
  if (!S.g) { app.innerHTML = `${testata()}<div class="ingresso"><div class="box centro">Il tavolo si sta preparando...</div></div>`; return; }
  io = S.g.findIndex((p) => p.s === slot && !p.b);
  if (io !== ascoltoSeg) {
    if (staccaSeg) { try { staccaSeg(); } catch (e) { /* ok */ } }
    segVelato = '';
    ascoltoSeg = io;
    if (io >= 0) staccaSeg = rete.on(`${RADICE}/${codice}/labels/${io}`, (v) => { segVelato = typeof v === 'string' ? v : ''; disegna(); });
  }
  mio = null;
  if (io >= 0 && segVelato) {
    try { mio = JSON.parse(svela(segVelato, chiave())); } catch (e) { mio = null; }
  }
  if (mio && mio.d && Object.keys(mio.d).length === 0) mio.d = null;
  if (S.fase !== ultimaFase) {
    if (S.fase === 'notte') { suona('notte'); scheda = 'io'; azione = null; }
    if (S.fase === 'fine') suona('fine');
    if (S.fase === 'accuse') suona('voto');
    ultimaFase = S.fase;
  }
  const n = (mio?.note || []).length;
  if (n > noteViste && S.fase !== 'notte') vibra(60);
  partita();
}

// ------------------------------------------------------------------ avvio
async function avvia() {
  try {
    const dati = await (await fetch('data/personaggi.json')).json();
    P = Object.fromEntries(dati.personaggi.map((p) => [p.id, p]));
    ORD = dati.ordine;
  } catch (e) { P = {}; }
  try { AI = await (await fetch('data/aiuto.json')).json(); } catch (e) { AI = null; }
  if (codice.length !== 4) { schermataCodice(); return; }
  try { sospetti = JSON.parse(localStorage.getItem('bc_sosp_' + codice) || '{}'); } catch (e) { sospetti = {}; }
  disegna();
  try {
    rete = creaRete();
    uid = await rete.init();
  } catch (e) {
    schermataCodice('Non riesco a collegarmi: controlla la connessione e riprova.');
    return;
  }
  const host = await rete.get(`${RADICE}/${codice}/host`).catch(() => null);
  if (!host) { codice = ''; schermataCodice('Stanza non trovata: controlla il codice sulla TV.'); return; }
  rete.on(`${RADICE}/${codice}/seats`, (v) => {
    const posti = v || {};
    let trovato = -1;
    for (const k of Object.keys(posti)) if (posti[k]?.uid === uid) trovato = Number(k);
    if (trovato >= 0 && nome === '') nome = posti[trovato].name || '';
    if (trovato !== slot) { slot = trovato; disegna(); }
  });
  rete.on(`${RADICE}/${codice}/game`, (v) => {
    try { S = typeof v === 'string' ? JSON.parse(v) : null; } catch (e) { S = null; }
    if (!S) S = { fase: 'sala', g: [] };
    disegna();
  });
  document.addEventListener('pointerdown', sbloccaAudio, { once: true });
}
avvia();
