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

/** Abrir a URL do app no navegador mostra se ele está no ar. */
function doGet() {
  return resposta({ ok: true, servico: 'Taxa Certa leads', planilha: planilha().getName() });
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
