// Coleta CDB, LCI e LCA do comparador público Yubb (https://yubb.com.br/investimentos/renda-fixa).
// Como usar (robô ou pessoa): abrir essa página no Chrome, rodar este código no console da página
// e esperar window.__y.fim ficar preenchido (cerca de 1 a 2 minutos, ~550 consultas, 4 de cada vez).
// Depois chamar copiarYubb(): aparece um botão amarelo "COPIAR DADOS"; um clique copia o JSON,
// que deve ser salvo como yubb.json e passado ao scripts\openfinance-ofertas.ps1 com -Yubb.
// Usa só as páginas públicas do Yubb (as mesmas que qualquer visitante vê), sem login e sem API interna.
(() => {
  const inst = [...document.querySelectorAll('input[name="institutions[]"]')].map(i => i.value);
  // fora: empresas de debêntures (terminam em -sa), Tesouro e as corretoras (que são distribuidoras, não emissoras)
  const skip = /-sa$|tesouro-nacional|consessionaria|cesp$|^(agora-investimentos|guide-investimentos|nova-futura-investimentos|nu-invest|orama|pine-online|xp-investimentos|btg-pactual|rnx|ourinvest|fator)$/;
  const iss = inst.filter(s => !skip.test(s));
  const jobs = [];
  for (const t of ['cdb', 'lci', 'lca']) for (const m of [12, 24, 36]) for (const s of iss) jobs.push([t, m, s]);
  window.__y = { rows: [], done: 0, total: jobs.length, err: 0, start: Date.now() };
  const one = async ([t, m, s]) => {
    for (let k = 0; k < 3; k++) {
      try {
        const r = await fetch(`/investimentos/renda-fixa?investment_type=${t}&months=${m}&principal=5000.0&sort_by=net_return&institutions[]=${s}`, { credentials: 'omit' });
        if (r.status !== 200) { await new Promise(z => setTimeout(z, 1500)); continue; }
        const d = new DOMParser().parseFromString(await r.text(), 'text/html');
        for (const a of d.querySelectorAll('article')) {
          const x = a.textContent.replace(/\s+/g, ' ');
          const g = re => (x.match(re) || [])[1];
          window.__y.rows.push([t, m, s,
            g(/Emissor\s*(.+?)\s*Investir agora/), g(/Distribuidor\s*(.+?)\s*Emissor/),
            g(/Valor bruto\s*(.+?)\s+por\s/), g(/Prazo de resgate\s*(\d\d\/\d\d\/\d{4})/),
            g(/Investimento mínimo\s*R\$\s*([\d.,]+)/)]);
        }
        return;
      } catch (e) { await new Promise(z => setTimeout(z, 1500)); }
    }
    window.__y.err++;
  };
  (async () => {
    let i = 0;
    const w = async () => { while (i < jobs.length) { await one(jobs[i++]); window.__y.done++; await new Promise(z => setTimeout(z, 150)); } };
    await Promise.all([w(), w(), w(), w()]);
    window.__y.fim = Date.now();
  })();
  window.copiarYubb = () => {
    const y = window.__y, seen = new Set();
    const rows = y.rows.filter(r => { const k = [r[0], r[3], r[4], r[5], r[6]].join('|'); if (seen.has(k)) return false; seen.add(k); return true; });
    const body = JSON.stringify({ fonte: 'Yubb (yubb.com.br/investimentos/renda-fixa), taxas publicadas pelas plataformas', coletado: new Date(y.start).toISOString(), consultas: y.total, falhas: y.err, rows });
    const b = document.createElement('button');
    b.textContent = 'COPIAR DADOS';
    b.style.cssText = 'position:fixed;top:120px;left:20px;z-index:99999;padding:20px;font-size:20px;background:#ff0;';
    b.onclick = async () => { await navigator.clipboard.writeText(body); b.textContent = 'COPIADO ' + body.length; setTimeout(() => b.remove(), 3000); };
    document.body.appendChild(b);
    return rows.length;
  };
  return { emissores: iss.length, consultas: jobs.length };
})();
