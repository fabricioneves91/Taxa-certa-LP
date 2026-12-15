/* Painel gerencial do Taxa Certa.
   Lê os números agregados do Apps Script (a mesma planilha dos leads): GET ?painel=CHAVE&dias=7|30|90.
   A chave fica só neste navegador (localStorage). "Ver demonstração" usa dados de exemplo gerados aqui. */
(() => {
'use strict';
const API = 'https://script.google.com/macros/s/AKfycbxIs3w8LYv_3jh5bGooXNADhvC6Sq7Cqcsn_GZ6mlHEyUzZS2NUY09v5y9wMWBfBzVowA/exec';
const $ = s => document.querySelector(s);
const NF = new Intl.NumberFormat('pt-BR');
const n = v => NF.format(Math.round(v || 0));
const pc = (v, d = 1) => (v * 100).toLocaleString('pt-BR', { minimumFractionDigits: d, maximumFractionDigits: d }) + '%';
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const MES = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];
const dLabel = k => { const [, m, d] = k.split('-'); return `${+d} ${MES[m - 1]}`; };
const SEC = { 'renda-fixa': 'Renda fixa', 'renda-variavel': 'Renda variável', dolar: 'Dólar', cartoes: 'Cartões', conta: 'Conta remunerada', calculadora: 'Calculadora de metas', entenda: 'Entenda', duvidas: 'Dúvidas' };
const TIPO = { 'Oferta exclusiva': 'Ofertas exclusivas', 'Calculadora de metas': 'Calculadora de metas', 'Dúvida': 'Dúvidas' };
const store = { get: k => { try { return localStorage.getItem(k); } catch (e) { return null; } }, set: (k, v) => { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch (e) {} } };

let dias = 30, demo = false, data = null;

/* ---------- entrada ---------- */
function show(dash) {
  $('#login').hidden = dash; $('#dash').hidden = !dash; $('#tools').hidden = !dash; $('#mode').hidden = !dash;
  const m = $('#mode'); m.textContent = demo ? 'Demonstração' : 'Dados reais'; m.classList.toggle('demo', demo);
}
async function load(force) {
  const btn = $('#reload'); btn.classList.add('spin');
  try {
    if (demo) data = fake(dias);
    else {
      const k = store.get('tc-painel');
      const r = await fetch(`${API}?painel=${encodeURIComponent(k)}&dias=${dias}${force ? '&novo=1' : ''}`, { credentials: 'omit', referrerPolicy: 'no-referrer' });
      const j = await r.json();
      if (!j.ok) { store.set('tc-painel', null); show(false); $('#lgErr').textContent = 'Chave inválida. Confira e tente de novo.'; return false; }
      data = j;
    }
    render(); show(true); return true;
  } catch (e) {
    if (!data) { show(false); $('#lgErr').textContent = 'Não foi possível carregar agora. Verifique a conexão.'; }
    return false;
  } finally { btn.classList.remove('spin'); }
}
$('#lgForm').addEventListener('submit', async e => {
  e.preventDefault(); const k = $('#key').value.trim(); if (!k) return;
  $('#lgErr').textContent = ''; $('#lgBtn').disabled = true; demo = false; store.set('tc-painel', k);
  await load(true); $('#lgBtn').disabled = false;
});
$('#demo').addEventListener('click', () => { demo = true; load(); });
$('#out').addEventListener('click', () => { store.set('tc-painel', null); demo = false; data = null; $('#key').value = ''; show(false); });
$('#reload').addEventListener('click', () => load(true));
for (const b of document.querySelectorAll('.seg button')) b.addEventListener('click', () => {
  dias = +b.dataset.d; for (const x of document.querySelectorAll('.seg button')) x.setAttribute('aria-pressed', x === b); load();
});
$('#csv').addEventListener('click', () => {
  if (!data) return;
  const cab = ['Dia', 'Visitas', 'Visitantes únicos', 'Sessões', 'Cliques', 'Raio-X', 'Leads'];
  const lin = data.serie.map(s => [s.d, s.visitas, s.visitantes, s.sessoes, s.cliques, s.raiox, s.leads].join(';'));
  const blob = new Blob(['﻿' + [cab.join(';')].concat(lin).join('\r\n')], { type: 'text/csv;charset=utf-8' });
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = `taxa-certa-metricas-${dias}d${demo ? '-demo' : ''}.csv`; a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 2000);
});

/* ---------- desenho ---------- */
function render() {
  const k = data.kpi, a = k.anterior || {}, S = data.serie;
  const g = new Date(data.gerado);
  $('#when').textContent = `Últimos ${data.dias} dias, comparados aos ${data.dias} dias anteriores · atualizado em ${g.toLocaleDateString('pt-BR')} às ${g.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit' })}`;
  const delta = (v, p) => { if (!p) return v ? '<span class="dl up">novo</span>' : ''; const d = (v - p) / p; return `<span class="dl ${d >= 0 ? 'up' : 'dn'}">${d >= 0 ? '▲' : '▼'} ${pc(Math.abs(d), 0)}</span>`; };
  const convA = a.visitantes ? a.leads / a.visitantes : 0;
  const tiles = [
    ['Visitantes únicos', n(k.visitantes), `${delta(k.visitantes, a.visitantes)} ${n(k.novos)} novos`, S.map(s => s.visitantes), '#8b72ff', 1],
    ['Visitas', n(k.visitas), `${delta(k.visitas, a.visitas)} ${n(k.visitas / data.dias)} por dia`, S.map(s => s.visitas), '#4aa3ff'],
    ['Cliques', n(k.cliques), `${delta(k.cliques, a.cliques)} ${(k.sessoes ? k.cliques / k.sessoes : 0).toLocaleString('pt-BR', { maximumFractionDigits: 1 })} por visita`, S.map(s => s.cliques), '#b9acff'],
    ['Raio-X feitos', n(k.raiox), `${delta(k.raiox, a.raiox)} ${pc(k.sessoes ? (data.funil[2] || [0, 0])[1] / k.sessoes : 0)} das visitas`, S.map(s => s.raiox), '#3fd08b'],
    ['Leads', n(k.leads), `${delta(k.leads, a.leads)} ${n(k.instalou)} instalaram o app`, S.map(s => s.leads), '#ff9f43'],
    ['Conversão em lead', pc(k.conversao), `${convA ? delta(k.conversao, convA) : ''} leads ÷ visitantes`, S.map(s => s.visitantes ? s.leads / s.visitantes : 0), '#ff9f43']
  ];
  $('#kpis').innerHTML = tiles.map(t => `<div class="kpi${t[5] ? ' hero' : ''}"><span>${t[0]}</span><b>${t[1]}</b><small>${t[2]}</small>${spark(t[3], t[4])}</div>`).join('');

  chart('#chVis', S, [['visitas', '#4aa3ff', 'Visitas', 'area'], ['visitantes', '#8b72ff', 'Visitantes únicos', 'line']]);
  chart('#chLead', S, [['raiox', '#3fd08b', 'Raio-X feitos', 'bar'], ['leads', '#ff9f43', 'Leads', 'bar']]);

  const F = data.funil, f0 = F[0][1] || 1;
  $('#funT').textContent = `${pc(F[0][1] ? F[3][1] / F[0][1] : 0)} das visitas viram lead`;
  $('#funil').innerHTML = `<div class="fn">${F.map((f, i) => `<div><p><span>${esc(f[0])}</span><b>${n(f[1])}${i ? `<small>${pc(F[i - 1][1] ? f[1] / F[i - 1][1] : 0, 0)} da etapa anterior</small>` : ''}</b></p><i style="width:${Math.max(1.5, f[1] / f0 * 100).toFixed(1)}%"></i></div>`).join('')}</div>`;

  bars('#cliques', data.cliques, '');
  bars('#secoes', data.secoes.map(([s, v]) => [SEC[s] || s, v]), 'c2');
  bars('#lTipo', data.leadsTipo.map(([s, v]) => [TIPO[s] || s, v]), 'c4', 'Nenhum lead no período.');
  bars('#orig', data.origens, 'c3');
  donut('#dev', data.dispositivos);
}
function bars(sel, L, cls, vazio = 'Sem dados no período.') {
  const el = $(sel); if (!L || !L.length) { el.innerHTML = `<p class="empty">${vazio}</p>`; return; }
  const mx = Math.max(...L.map(x => x[1])) || 1, tot = L.reduce((t, x) => t + x[1], 0) || 1;
  el.innerHTML = `<ul class="bl ${cls}">${L.map(([t, v]) => `<li><span title="${esc(t)}">${esc(t)}</span><b>${n(v)} <span class="mute">· ${pc(v / tot, 0)}</span></b><i><em style="width:${(v / mx * 100).toFixed(1)}%"></em></i></li>`).join('')}</ul>`;
}
function donut(sel, L) {
  const el = $(sel); if (!L || !L.length) { el.innerHTML = '<p class="empty">Sem dados no período.</p>'; return; }
  const C = ['#8b72ff', '#4aa3ff', '#3fd08b', '#ff9f43'], tot = L.reduce((t, x) => t + x[1], 0) || 1, R = 42, P = 2 * Math.PI * R;
  let off = 0;
  const arcs = L.map(([, v], i) => { const len = v / tot * P; const s = `<circle cx="55" cy="55" r="${R}" fill="none" stroke="${C[i % 4]}" stroke-width="16" stroke-dasharray="${Math.max(0, len - 2).toFixed(2)} ${P.toFixed(2)}" stroke-dashoffset="${(-off).toFixed(2)}"/>`; off += len; return s; }).join('');
  el.innerHTML = `<div class="donut"><svg viewBox="0 0 110 110" aria-hidden="true"><circle cx="55" cy="55" r="${R}" fill="none" stroke="#ffffff0d" stroke-width="16"/>${arcs}</svg><ul>${L.map(([t, v], i) => `<li><i style="background:${C[i % 4]}"></i>${esc(t)}<b>${pc(v / tot, 0)}</b></li>`).join('')}</ul></div>`;
}
function spark(v, c) {
  const W = 120, H = 34, mx = Math.max(...v, 0) || 1, st = v.length > 1 ? W / (v.length - 1) : W;
  const pts = v.map((y, i) => [i * st, H - 2 - y / mx * (H - 6)]);
  const d = pts.map((p, i) => (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join('');
  return `<svg viewBox="0 0 ${W} ${H}" preserveAspectRatio="none" aria-hidden="true"><path d="${d}L${W} ${H}L0 ${H}Z" fill="${c}" opacity=".13"/><path d="${d}" fill="none" stroke="${c}" stroke-width="1.6" vector-effect="non-scaling-stroke"/></svg>`;
}
/* gráfico de linhas, área ou barras com dica ao passar o mouse */
function chart(sel, S, series) {
  const el = $(sel), W = Math.max(280, el.clientWidth || 600), H = el.clientHeight || 250, L = 38, B = 24, T = 8, Rr = 6;
  const iw = W - L - Rr, ih = H - T - B, N = S.length;
  const mx0 = Math.max(1, ...S.flatMap(s => series.map(x => s[x[0]])));
  const step = niceStep(mx0 / 4), mx = Math.ceil(mx0 / step) * step;
  const X = i => L + (N > 1 ? i * iw / (N - 1) : iw / 2), Y = v => T + ih - v / mx * ih;
  const bw = Math.max(2, Math.min(18, iw / N / (series.length + 1.2)));
  const XB = i => L + (i + .5) * iw / N;
  const isBar = series[0][3] === 'bar';
  let svg = '';
  for (let v = 0; v <= mx; v += step) svg += `<line class="gl" x1="${L}" x2="${W - Rr}" y1="${Y(v)}" y2="${Y(v)}"/><text class="ax" x="${L - 8}" y="${Y(v) + 4}" text-anchor="end">${n(v)}</text>`;
  const every = Math.ceil(N / Math.max(2, Math.floor(iw / 70)));
  S.forEach((s, i) => { if (i % every === 0 || i === N - 1) svg += `<text class="ax" x="${isBar ? XB(i) : X(i)}" y="${H - 6}" text-anchor="middle">${dLabel(s.d)}</text>`; });
  series.forEach(([key, c, , kind], si) => {
    if (kind === 'bar') {
      S.forEach((s, i) => { const h = s[key] / mx * ih; if (h > 0) svg += `<rect x="${(XB(i) - series.length * bw / 2 + si * bw).toFixed(1)}" y="${(T + ih - h).toFixed(1)}" width="${(bw - 1).toFixed(1)}" height="${h.toFixed(1)}" rx="2" fill="${c}"/>`; });
    } else {
      const d = S.map((s, i) => (i ? 'L' : 'M') + X(i).toFixed(1) + ' ' + Y(s[key]).toFixed(1)).join('');
      if (kind === 'area') svg += `<defs><linearGradient id="g${sel.slice(1)}${si}" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="${c}" stop-opacity=".35"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></linearGradient></defs><path d="${d}L${X(N - 1)} ${T + ih}L${X(0)} ${T + ih}Z" fill="url(#g${sel.slice(1)}${si})"/>`;
      svg += `<path d="${d}" fill="none" stroke="${c}" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>`;
    }
  });
  svg += `<line class="hov" id="${sel.slice(1)}H" x1="0" x2="0" y1="${T}" y2="${T + ih}" visibility="hidden"/>`;
  el.innerHTML = `<svg viewBox="0 0 ${W} ${H}" role="img" aria-label="${esc(series.map(s => s[2]).join(' e '))} por dia">${svg}</svg>`;
  const sv = el.firstChild, hl = sv.querySelector('.hov'), tip = $('#tip');
  sv.onpointermove = e => {
    const r = sv.getBoundingClientRect(), x = (e.clientX - r.left) * W / r.width;
    const i = Math.max(0, Math.min(N - 1, isBar ? Math.floor((x - L) / iw * N) : Math.round((x - L) / iw * (N - 1))));
    const xx = isBar ? XB(i) : X(i); hl.setAttribute('x1', xx); hl.setAttribute('x2', xx); hl.setAttribute('visibility', 'visible');
    tip.innerHTML = `<b>${dLabel(S[i].d)}</b>` + series.map(([key, c, t]) => `<div><i style="background:${c}"></i>${t}: <b style="display:inline">${n(S[i][key])}</b></div>`).join('');
    tip.hidden = false; const tw = tip.offsetWidth;
    tip.style.left = Math.min(innerWidth - tw - 8, e.clientX + 14) + 'px'; tip.style.top = (e.clientY - 12 - tip.offsetHeight) + 'px';
  };
  sv.onpointerleave = () => { hl.setAttribute('visibility', 'hidden'); tip.hidden = true; };
}
function niceStep(v) { const p = 10 ** Math.floor(Math.log10(v || 1)), f = v / p; return (f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10) * p; }
let rt = 0; addEventListener('resize', () => { clearTimeout(rt); rt = setTimeout(() => { if (data && !$('#dash').hidden) render(); }, 150); });

/* ---------- dados de exemplo (demonstração) ---------- */
function fake(d) {
  let s = 42; const r = () => (s = s * 16807 % 2147483647) / 2147483647;
  const hoje = new Date(), fmt = x => x.toISOString().slice(0, 10), serie = [];
  let tv = 0, tl = 0, tr = 0, tc = 0, tvis = 0;
  for (let i = d - 1; i >= 0; i--) {
    const dt = new Date(hoje.getTime() - i * 864e5), wk = [0, 6].includes(dt.getDay()) ? .72 : 1;
    const base = (60 + (d - i) / d * 120) * wk * (.85 + r() * .3);
    const visitantes = Math.round(base), visitas = Math.round(base * (1.25 + r() * .2)), sessoes = Math.round(visitas * .96);
    const cliques = Math.round(visitas * (3.1 + r())), raiox = Math.round(visitas * (.11 + r() * .05)), leads = Math.round(visitas * (.035 + r() * .02));
    serie.push({ d: fmt(dt), visitantes, sessoes, visitas, cliques, raiox, leads });
    tv += visitantes; tvis += visitas; tl += leads; tr += raiox; tc += cliques;
  }
  const ses = Math.round(tvis * .96), uniq = Math.round(tv * .78);
  return {
    ok: true, gerado: new Date().toISOString(), dias: d,
    kpi: { visitantes: uniq, novos: Math.round(uniq * .71), sessoes: ses, visitas: tvis, cliques: tc, raiox: tr, leads: tl, instalou: Math.round(tl * .4), sessoesApp: Math.round(ses * .06), conversao: tl / uniq,
      anterior: { visitantes: Math.round(uniq * .74), visitas: Math.round(tvis * .7), cliques: Math.round(tc * .66), raiox: Math.round(tr * .58), leads: Math.round(tl * .62) } },
    serie,
    cliques: [['Raio-X: abrir', .19], ['CDB', .14], ['Quero a oferta exclusiva', .11], ['Renda fixa', .09], ['LCI', .08], ['Dólar', .07], ['Raio-X: ver no comparador', .06], ['Cartões', .05], ['Instalar o app Taxa Certa', .04], ['Calculadora de metas', .04]].map(([t, p]) => [t, Math.round(tc * p)]),
    secoes: [['renda-fixa', .41], ['dolar', .14], ['calculadora', .12], ['cartoes', .1], ['renda-variavel', .09], ['conta', .07], ['entenda', .05], ['duvidas', .02]].map(([t, p]) => [t, Math.round(ses * 1.6 * p)]),
    dispositivos: [['Celular', Math.round(ses * .68)], ['Computador', Math.round(ses * .27)], ['Tablet', Math.round(ses * .05)]],
    origens: [['Direto', .38], ['instagram', .24], ['google.com', .17], ['whatsapp', .12], ['linkedin.com', .06], ['youtube.com', .03]].map(([t, p]) => [t, Math.round(ses * p)]),
    leadsTipo: [['Oferta exclusiva', Math.round(tl * .58)], ['Calculadora de metas', Math.round(tl * .31)], ['Dúvida', Math.round(tl * .11)]],
    funil: [['Visitas', ses], ['Interagiram', Math.round(ses * .64)], ['Fizeram o Raio-X', Math.round(tr * .93)], ['Viraram lead', tl]]
  };
}

/* abre direto se a chave já está salva neste navegador */
if (store.get('tc-painel')) load(); else show(false);
})();
