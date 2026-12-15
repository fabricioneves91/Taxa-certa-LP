/**
 * Taxa Certa: recebe os cadastros do site, grava na planilha e manda os e-mails.
 *
 * Onde fica: um Google Apps Script (em script.google.com) que grava na planilha "Taxa Certa – Leads",
 * no Google Drive da conta Gmail do Taxa Certa. Passo a passo em leads/COMO-CONFIGURAR.md.
 *
 * O que chega do site (POST, corpo JSON em text/plain):
 *   tipo: "oferta" | "calculadora" | "duvida"
 *   nome, email, celular?, produto?, faixa?, meta?, prazo?, mensagem?,
 *   consentimento_lgpd, google_credential?, pagina, origem, app, enviado_em
 *
 * Propriedades do script (Configurações do projeto > Propriedades do script):
 *   ADMIN_EMAIL       e-mail que recebe o aviso de cada lead novo (ex.: o Gmail do Taxa Certa)
 *   GOOGLE_CLIENT_ID  o mesmo ID colocado no site, para conferir o login com Google (opcional)
 *   SITE_URL          https://taxa-certa-lp.vercel.app
 *   PAINEL_KEY        chave longa e aleatória que abre o painel gerencial (/painel). Sem ela, o painel fica fechado.
 *
 * Também recebe { tipo: "eventos" }: lotes de métricas anônimas do site (visitas, abas, cliques, Raio-X),
 * gravados na aba "Eventos". Nenhum dado pessoal entra nessa aba.
 */

const ABA = 'Leads';
// ID da planilha "Taxa Certa – Leads" (o trecho entre /d/ e /edit no endereço dela). Permite rodar o script fora da planilha.
const PLANILHA_ID = '1bkgHuVamwkbNVm3Au5W8CHm6MbynNCX5yQX0ge2Ya3w';
const COLUNAS = ['Recebido em', 'Tipo', 'Nome', 'E-mail', 'Celular', 'Produto', 'Faixa de valor',
  'Meta', 'Prazo', 'Mensagem', 'Login Google', 'Página', 'Veio do app', 'Origem', 'Consentimento LGPD', 'Status'];
const TIPOS = { oferta: 'Oferta exclusiva', calculadora: 'Calculadora de metas', duvida: 'Dúvida' };

function doPost(e) {
  try {
    const d = JSON.parse((e && e.postData && e.postData.contents) || '{}');
    if (d.tipo === 'eventos') { registraEventos(d); return resposta({ ok: true }); }
    const tipo = String(d.tipo || '');
    const nome = limpa(d.nome, 80);
    const email = limpa(d.email, 120).toLowerCase();
    if (!TIPOS[tipo]) return resposta({ ok: false, erro: 'tipo inválido' });
    if (nome.length < 2 || !/^[^@\s<>]+@[^@\s<>]+\.[a-z]{2,}$/i.test(email)) return resposta({ ok: false, erro: 'dados inválidos' });
    if (d.consentimento_lgpd !== true) return resposta({ ok: false, erro: 'sem consentimento' });

    // trava simples contra envios repetidos: o mesmo e-mail e tipo só uma vez por minuto
    const cache = CacheService.getScriptCache(), chave = 'l:' + tipo + ':' + email;
    if (cache.get(chave)) return resposta({ ok: true, repetido: true });
    cache.put(chave, '1', 60);

    const google = confereGoogle(d.google_credential, email);
    const linha = [new Date(), TIPOS[tipo], nome, email, limpa(d.celular, 20), limpa(d.produto, 40), limpa(d.faixa, 40),
      limpa(d.meta, 60), limpa(d.prazo, 40), limpa(d.mensagem, 1500), google, limpa(d.pagina, 40),
      d.app === true ? 'Sim' : 'Não', limpa(d.origem, 80), 'Sim', 'Novo'].map(seguro);

    const trava = LockService.getScriptLock();
    trava.waitLock(10000);
    try { aba().appendRow(linha); } finally { trava.releaseLock(); }

    try { emailBoasVindas(tipo, nome, email, d); } catch (x) { console.warn('e-mail ao lead falhou', x); }
    try { avisoInterno(tipo, linha); } catch (x) { console.warn('aviso interno falhou', x); }
    return resposta({ ok: true });
  } catch (x) {
    console.error(x);
    return resposta({ ok: false, erro: 'falha interna' });
  }
}

/** Abrir a URL do app no navegador mostra se ele está no ar.
 *  ?painel=CHAVE&dias=30 devolve os números agregados do painel gerencial (sem dados pessoais).
 *  A chave fica em Propriedades do script > PAINEL_KEY. */
function doGet(e) {
  const p = (e && e.parameter) || {};
  if (p.painel !== undefined) {
    const chave = prop('PAINEL_KEY');
    if (!chave || String(p.painel) !== chave) return resposta({ ok: false, erro: 'chave inválida' });
    const dias = [7, 30, 90].indexOf(Number(p.dias)) >= 0 ? Number(p.dias) : 30;
    const cache = CacheService.getScriptCache(), k = 'painel:' + dias;
    const pronto = p.novo ? null : cache.get(k);
    if (pronto) return ContentService.createTextOutput(pronto).setMimeType(ContentService.MimeType.JSON);
    const json = JSON.stringify(painelDados(dias));
    try { cache.put(k, json, 300); } catch (x) {}
    return ContentService.createTextOutput(json).setMimeType(ContentService.MimeType.JSON);
  }
  return resposta({ ok: true, servico: 'Taxa Certa leads', planilha: planilha().getName() });
}

/* ---------- métricas do site (aba Eventos) ---------- */

const ABA_EV = 'Eventos';
const COL_EV = ['Data', 'Visitante', 'Visita', 'Evento', 'Alvo', 'Seção', 'Dispositivo', 'Origem', 'Veio do app'];
const EVENTOS = { visita: 1, aba: 1, clique: 1, raiox: 1, lead: 1, instalou: 1 };

/** Recebe um lote de eventos anônimos do site e grava de uma vez. */
function registraEventos(d) {
  const id = /^[a-z0-9]{8,24}$/;
  const vid = String(d.vid || ''), sid = String(d.sid || '');
  if (!id.test(vid) || !id.test(sid) || !Array.isArray(d.evs)) return;
  const dev = ['Celular', 'Tablet', 'Computador'].indexOf(d.dev) >= 0 ? d.dev : 'Outro';
  const ref = limpa(d.ref, 40) || 'Direto', app = d.app === true ? 'Sim' : 'Não', agora = Date.now();
  const linhas = d.evs.slice(0, 40).filter(x => x && EVENTOS[x.ev]).map(x => {
    let t = Number(x.t); if (!(t > agora - 864e5 && t < agora + 6e4)) t = agora;
    return [new Date(t), vid, sid, x.ev, limpa(x.alvo, 60), limpa(x.sec, 30), dev, ref, app].map(seguro);
  });
  if (!linhas.length) return;
  const trava = LockService.getScriptLock();
  trava.waitLock(10000);
  try { const a = abaEv(); a.getRange(a.getLastRow() + 1, 1, linhas.length, COL_EV.length).setValues(linhas); }
  finally { trava.releaseLock(); }
}

function abaEv() {
  const ss = planilha();
  let a = ss.getSheetByName(ABA_EV);
  if (!a) {
    a = ss.insertSheet(ABA_EV);
    a.getRange(1, 1, 1, COL_EV.length).setValues([COL_EV]).setFontWeight('bold').setBackground('#0c0c10').setFontColor('#ffffff');
    a.setFrozenRows(1);
  }
  return a;
}

/** Soma os eventos e os leads do período e do período anterior, dia a dia. */
function painelDados(dias) {
  const tz = 'America/Sao_Paulo', fmt = d => Utilities.formatDate(d, tz, 'yyyy-MM-dd'), agora = new Date();
  const dia = i => fmt(new Date(agora.getTime() - i * 864e5));
  const chaves = []; for (let i = dias - 1; i >= 0; i--) chaves.push(dia(i));
  const ini = chaves[0], iniAnt = dia(2 * dias - 1);
  const S = {}; chaves.forEach(k => S[k] = { d: k, vis: {}, ses: {}, visitas: 0, cliques: 0, raiox: 0, leads: 0 });
  const ant = { vis: {}, visitas: 0, cliques: 0, raiox: 0, leads: 0 };
  const conta = (o, k, n) => { o[k] = (o[k] || 0) + (n || 1); };
  const cliques = {}, abas = {}, devS = {}, refS = {}, primeira = {}, sesInter = {}, sesRx = {}, sesApp = {};
  let instalou = 0;

  const ev = abaEv().getDataRange().getValues();
  for (let i = 1; i < ev.length; i++) {
    const r = ev[i], dt = r[0] instanceof Date ? r[0] : new Date(r[0]);
    if (isNaN(dt)) continue;
    const k = fmt(dt), vid = r[1], sid = r[2], tipo = r[3];
    if (!primeira[vid] || k < primeira[vid]) primeira[vid] = k;
    if (k >= iniAnt && k < ini) {
      ant.vis[vid] = 1;
      if (tipo === 'visita') ant.visitas++; else if (tipo === 'clique') ant.cliques++; else if (tipo === 'raiox') ant.raiox++;
      continue;
    }
    const s = S[k]; if (!s) continue;
    s.vis[vid] = 1; s.ses[sid] = 1;
    if (!devS[sid]) devS[sid] = r[6];
    if (!refS[sid]) refS[sid] = r[7];
    if (r[8] === 'Sim') sesApp[sid] = 1;
    if (tipo === 'visita') s.visitas++;
    else if (tipo === 'clique') { s.cliques++; sesInter[sid] = 1; conta(cliques, r[4] || '(sem rótulo)'); }
    else if (tipo === 'aba') conta(abas, r[4]);
    else if (tipo === 'raiox') { s.raiox++; sesRx[sid] = 1; sesInter[sid] = 1; }
    else if (tipo === 'instalou') instalou++;
  }

  const leadsTipo = {}, ld = aba().getDataRange().getValues();
  for (let i = 1; i < ld.length; i++) {
    const r = ld[i], dt = r[0] instanceof Date ? r[0] : new Date(r[0]);
    if (isNaN(dt) || r[15] === 'Teste') continue;
    const k = fmt(dt);
    if (k >= iniAnt && k < ini) { ant.leads++; continue; }
    if (S[k]) { S[k].leads++; conta(leadsTipo, r[1]); }
  }

  const visT = {}, sesT = {};
  const serie = chaves.map(k => {
    const s = S[k]; Object.assign(visT, s.vis); Object.assign(sesT, s.ses);
    return { d: k, visitantes: Object.keys(s.vis).length, sessoes: Object.keys(s.ses).length, visitas: s.visitas, cliques: s.cliques, raiox: s.raiox, leads: s.leads };
  });
  const soma = c => serie.reduce((t, s) => t + s[c], 0);
  const visitantes = Object.keys(visT).length, sessoes = Object.keys(sesT).length, leads = soma('leads');
  const novos = Object.keys(visT).filter(v => primeira[v] >= ini).length;
  const top = (o, n) => Object.keys(o).map(k => [k, o[k]]).sort((a, b) => b[1] - a[1]).slice(0, n);
  const porSessao = o => { const c = {}; Object.keys(o).forEach(s => conta(c, o[s] || 'Outro')); return top(c, 8); };

  return {
    ok: true, gerado: new Date().toISOString(), dias,
    kpi: {
      visitantes, novos, sessoes, visitas: soma('visitas'), cliques: soma('cliques'), raiox: soma('raiox'), leads, instalou,
      sessoesApp: Object.keys(sesApp).length,
      conversao: visitantes ? leads / visitantes : 0,
      anterior: { visitantes: Object.keys(ant.vis).length, visitas: ant.visitas, cliques: ant.cliques, raiox: ant.raiox, leads: ant.leads }
    },
    serie,
    cliques: top(cliques, 12),
    secoes: top(abas, 10),
    dispositivos: porSessao(devS),
    origens: porSessao(refS),
    leadsTipo: top(leadsTipo, 6),
    funil: [['Visitas', sessoes], ['Interagiram', Object.keys(sesInter).length], ['Fizeram o Raio-X', Object.keys(sesRx).length], ['Viraram lead', leads]]
  };
}

/** Rode uma vez pelo editor: cria a aba, o cabeçalho e o backup semanal. */
function setup() {
  const a = aba();
  a.getRange(1, 1, 1, COLUNAS.length).setValues([COLUNAS]).setFontWeight('bold').setBackground('#0c0c10').setFontColor('#ffffff');
  a.setFrozenRows(1);
  a.setColumnWidth(10, 320);
  ScriptApp.getProjectTriggers().filter(t => t.getHandlerFunction() === 'backupSemanal').forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('backupSemanal').timeBased().onWeekDay(ScriptApp.WeekDay.MONDAY).atHour(7).create();
  pasta(); // cria a pasta de backups já na primeira vez
  return 'ok';
}

/** Toda segunda 7h: salva uma cópia CSV da aba Leads na pasta "Taxa Certa/Leads (backups)" do Drive. */
function backupSemanal() {
  const v = aba().getDataRange().getDisplayValues();
  const csv = v.map(l => l.map(c => '"' + String(c).replace(/"/g, '""') + '"').join(',')).join('\r\n');
  const nome = 'leads-' + Utilities.formatDate(new Date(), 'America/Sao_Paulo', 'yyyy-MM-dd') + '.csv';
  pasta().createFile(nome, '﻿' + csv, MimeType.CSV);
}

/* ---------- e-mails ---------- */

function emailBoasVindas(tipo, nome, email, d) {
  const first = nome.split(' ')[0];
  const site = prop('SITE_URL') || 'https://taxa-certa-lp.vercel.app';
  const textos = {
    oferta: ['Você está na lista de ofertas exclusivas',
      'Quando um banco abrir um lote de <b>' + esc(d.produto || 'renda fixa') + '</b> acima da tabela, você fica sabendo primeiro, por aqui e no WhatsApp.'],
    calculadora: ['Sua calculadora de metas está liberada',
      'Meta: <b>' + esc(d.meta || '') + '</b>, prazo: <b>' + esc(d.prazo || '') + '</b>. Abra a calculadora quando quiser:'],
    duvida: ['Recebemos sua pergunta',
      'Respondemos por este e-mail em até 2 dias úteis. Sua mensagem:<br><i style="color:#6c707a">' + esc(String(d.mensagem || '').slice(0, 500)) + '</i>']
  };
  const t = textos[tipo];
  const html =
    '<div style="font-family:Inter,Arial,sans-serif;background:#e6e8ec;padding:24px">' +
    '<div style="max-width:520px;margin:auto;background:#fff;border-radius:24px;overflow:hidden">' +
    '<div style="background:#0c0c10;padding:22px 26px;color:#fff;font-size:18px;font-weight:600">Taxa <span style="color:#8b72ff">Certa</span></div>' +
    '<div style="padding:26px;color:#0c0c10;font-size:15px;line-height:1.55">' +
    '<h2 style="font-weight:500;margin:0 0 12px">' + t[0] + ', ' + esc(first) + '.</h2><p>' + t[1] + '</p>' +
    '<p><a href="' + site + (tipo === 'calculadora' ? '/#calculadora' : '/') + '" style="display:inline-block;background:#6b4eff;color:#fff;text-decoration:none;padding:12px 20px;border-radius:999px;font-weight:600">Abrir o Taxa Certa</a></p>' +
    '<p style="font-size:12px;color:#6c707a;margin-top:24px">Você recebeu este e-mail porque se cadastrou em ' + site.replace('https://', '') +
    '. Para sair da lista, responda com "SAIR". A Taxa Certa é uma ferramenta de comparação e educação financeira e não faz recomendação de investimento.</p>' +
    '</div></div></div>';
  MailApp.sendEmail({ to: email, subject: t[0] + ' | Taxa Certa', htmlBody: html, name: 'Taxa Certa', replyTo: prop('ADMIN_EMAIL') || undefined });
}

function avisoInterno(tipo, linha) {
  const admin = prop('ADMIN_EMAIL');
  if (!admin) return;
  const corpo = COLUNAS.map((c, i) => c + ': ' + linha[i]).join('\n') + '\n\nPlanilha: ' + planilha().getUrl();
  MailApp.sendEmail(admin, 'Novo lead (' + TIPOS[tipo] + '): ' + linha[2], corpo, { name: 'Taxa Certa site' });
}

/* ---------- apoio ---------- */

function confereGoogle(cred, email) {
  if (!cred) return 'Não';
  try {
    const r = UrlFetchApp.fetch('https://oauth2.googleapis.com/tokeninfo?id_token=' + encodeURIComponent(cred), { muteHttpExceptions: true });
    if (r.getResponseCode() !== 200) return 'Token inválido';
    const p = JSON.parse(r.getContentText()), cid = prop('GOOGLE_CLIENT_ID');
    if (cid && p.aud !== cid) return 'Token de outro site';
    return String(p.email).toLowerCase() === email && String(p.email_verified) === 'true' ? 'Sim (verificado)' : 'Sim (e-mail diferente)';
  } catch (x) { return 'Não conferido'; }
}

function aba() {
  const ss = planilha();
  return ss.getSheetByName(ABA) || ss.insertSheet(ABA);
}

function pasta() {
  const raiz = acha(DriveApp.getRootFolder(), 'Taxa Certa');
  return acha(raiz, 'Leads (backups)');
}
function acha(mae, nome) {
  const it = mae.getFoldersByName(nome);
  return it.hasNext() ? it.next() : mae.createFolder(nome);
}

const planilha = () => SpreadsheetApp.getActive() || SpreadsheetApp.openById(prop('PLANILHA_ID') || PLANILHA_ID);
// valores padrão; uma Propriedade do script com o mesmo nome tem prioridade
const PADRAO = { ADMIN_EMAIL: 'taxacerta.online@gmail.com', SITE_URL: 'https://taxa-certa-lp.vercel.app' };
const prop = k => PropertiesService.getScriptProperties().getProperty(k) || PADRAO[k] || '';
const limpa = (v, n) => String(v == null ? '' : v).replace(/[\u0000-\u001f]/g, ' ').trim().slice(0, n);
const seguro = v => (typeof v === 'string' && /^[=+\-@]/.test(v) ? "'" + v : v); // evita fórmula injetada na planilha
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const resposta = o => ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
