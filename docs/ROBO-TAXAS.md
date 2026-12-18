# Robô de taxas: como as taxas se mantêm atualizadas

## Resumo

| O quê | Como | Quando |
|---|---|---|
| Selic, CDI, IPCA | O site consulta a API do Banco Central a cada visita; o robô atualiza o valor de reserva | Sempre, e o robô nas segundas e quartas |
| CDB, LCI, LCA | Dados abertos do Open Finance Brasil: `scripts/openfinance-coleta.ps1` coleta e `scripts/openfinance-ofertas.ps1` filtra e grava no `index.html` | Segunda e quarta, 06:30 |
| Conta remunerada, dólar, cripto, corretagem, cartões, Profit, day trade | O robô confere a página oficial de cada plataforma e troca só o que mudou | Segunda e quarta, 06:30 |
| Copom | O robô confere o calendário do BC e acrescenta reuniões novas | Quando houver |

Duas vezes por semana equilibra taxas atualizadas com o consumo do plano do Claude. As taxas de renda fixa costumam mudar pouco de um dia para o outro.

Em cada execução o robô também guarda os **comprovantes** das fontes em `comprovantes/AAAA-MM-DD` (capturas de tela, dados extraídos, links do Internet Archive e hash SHA-256 de tudo). Ver `comprovantes/README.md`.

Depois de editar, o robô regenera o `vercel.json`, testa o site, publica no GitHub (a Vercel atualiza em segundos) e no artifact, confere o site no ar e escreve um relatório curto.

## REGRA DA ABA RENDA FIXA (definida pelo Fabricio; mudada para 3 plataformas em 18/12/2026; vale sempre)

- Todo título (mesmo emissor, tipo, indexador e prazo) só entra no ranking se tiver **3 ou mais plataformas distribuindo**. Título com 1 ou 2 distribuidores fica de fora. (Era 4 até 18/12/2026; baixou para 3 porque a vitrine de CDB ficou pobre.) O motivo é que o investidor precisa ver a diferença de taxa entre elas.
- CDB é a principal vitrine: **mais de 10 emissores diferentes**, com os populares que o investidor reconhece (BMG, Pine, C6, PagBank, BRB, Banco Paulista, Crefisa…). Pode passar de 15 ofertas. A lista mostra primeiro o maior título de cada emissor, depois os seguintes, para variar os bancos.
- Meta geral: **pelo menos 10 emissores diferentes por produto** (CDB, LCI, LCA, CRI, CRA), cada um com 4 ou mais distribuidores.
- Se a fonte não der 10 emissores, não se baixa a régua: o site mostra o que houver e o relatório diz quantos faltaram.
- No script: parâmetro `-MinPlataformas 3` (padrão) de `openfinance-ofertas.ps1`.
- Fontes: CDB, LCI e LCA pelos dados abertos do Open Finance **somados ao Yubb** (desde 18/12/2026, a pedido do Fabricio); CRI e CRA pelo Yubb e outras fontes públicas, da forma mais fidedigna possível. Em 18/12/2026 o Yubb não lista CRI nem CRA, então eles seguem como exemplo.

## REGRA: SEM NOME DE COMPARADORES NO SITE (do Fabricio, 18/12/2026, vale sempre)

- O site, o README e qualquer texto público **nunca citam o nome de comparadores ou agregadores** usados como fonte (ex.: Yubb). Texto padrão: "taxas publicadas pelas próprias plataformas em comparadores públicos de investimentos".
- Podem ser citadas as fontes oficiais (Banco Central, Open Finance Brasil, B3) e os sites das próprias plataformas.
- Conferência antes de publicar: `grep -i yubb index.html README.md` tem de dar zero.
- Atenção: os termos de uso do Yubb proíbem coleta automática (scraping) sem autorização por escrito.

## Yubb somado ao Open Finance (desde 18/12/2026)

O Open Finance sozinho dava poucos emissores com 4+ plataformas. O Yubb mostra as taxas que BTG, Ágora, Guide, Nova Futura, Nu Invest, Órama, Inter, XP, Pine Online e Bari publicam hoje.

1. **Coleta**: abrir https://yubb.com.br/investimentos/renda-fixa no Chrome e rodar `scripts/yubb-coleta.js` no console da página. São cerca de 550 consultas às páginas públicas (CDB, LCI e LCA × 12, 24 e 36 meses × cada emissor), 4 de cada vez, em 1 a 2 minutos. Quando `window.__y.fim` estiver preenchido, chamar `copiarYubb()`, clicar no botão amarelo e salvar a área de transferência como `yubb.json`. O Chrome não deixa a página mandar dados direto para o computador; por isso o botão.
2. **Junção**: `openfinance-ofertas.ps1 ... -Yubb yubb.json`. O emissor é reconhecido pelo nome nas duas fontes (`$ALIAS`, porque o Yubb não traz CNPJ). Se a mesma plataforma aparece nas duas, vale a taxa do Yubb, que é a do dia. Ficam fora aplicações mínimas acima de R$ 50 mil.
3. No site, cada título diz de qual fonte veio (campo `f`: y = Yubb, o = Open Finance).
4. Resultado de 18/12/2026: **CDB 19 emissores, LCI 4, LCA 6**, todos com 4+ plataformas. Banco Paulista (só Guide e BTG), C6 (BTG, Nova Futura e Itaú), BRB (só Itaú) e Sofisa (só Itaú) **não chegam a 4 plataformas** nas fontes públicas, então ficam fora pela regra.

## Renda fixa pelo Open Finance (desde 17/12/2026)

As instituições do Open Finance Brasil são obrigadas a publicar, em APIs abertas e sem login, os investimentos de renda fixa bancária que distribuem (CDB, RDB, LCI e LCA). Cada produto traz plataforma, emissor, indexador, faixa de prazo, aplicação mínima e a distribuição das taxas das operações feitas (4 faixas, com a fatia de cada uma).

Como o site usa esses dados:

1. **Coleta** (`openfinance-coleta.ps1`): lê o diretório público de participantes, consulta os 44 endereços "bank-fixed-incomes" e grava `openfinance-bruto.json` (cerca de 27 mil produtos). Custo: R$ 0.
2. **Filtro** (`openfinance-ofertas.ps1`):
   - só pessoa física, só resgate no vencimento, só CDB, LCI e LCA com CDI, prefixado ou IPCA;
   - taxa de cada produto = **taxa mais praticada** (a faixa com a maior fatia das operações);
   - se a plataforma publica vários produtos do mesmo título, fica a mediana;
   - tetos de plausibilidade (CDB até 125% do CDI, 17,5% a.a. ou IPCA + 9%; LCI e LCA até 110% do CDI, 14,5% a.a. ou IPCA + 7,5%) para tirar promoções de poucos clientes e erros de digitação;
   - fora: private banking e emissores em liquidação no Banco Central (`$BLOQUEADOS`);
   - "título" = tipo + emissor (CNPJ) + indexador + faixa de prazo (até 1 ano, 1 a 3 anos, acima de 3 anos; a simulação usa 1, 2 e 3 anos);
   - valor muito longe dos outros distribuidores do mesmo título sai (provável erro de cadastro);
   - só títulos com 4 ou mais plataformas (regra acima); dos que passam, ficam os de maior taxa, até 50 CDB, 20 LCI e 20 LCA.
   - Coleta de 17/12/2026: com a regra, sobram 3 emissores em CDB, 2 em LCI e 4 em LCA. Boa parte dos distribuidores do Open Finance é do grupo XP (XP, Rico, Monte Bravo, Azimut, WHG), e muitas plataformas (Inter, Nu Invest, Órama, Banco do Brasil) não publicam ou falharam.
3. **Site**: o script grava o bloco `OFD` no `index.html` (entre `/*OFD-INICIO*/` e `/*OFD-FIM*/`) e `dados/ofertas.json`. O site mostra "taxa mais praticada ... coletada em DD/MM/AAAA às HH:MM".

Limites honestos: a taxa é a mais praticada nas operações informadas, não a da prateleira no minuto; o prazo é por faixa, não o vencimento exato; algumas instituições falham na coleta (ex.: Banco do Brasil, PAN, Rico) e aparecem no relatório. CRI e CRA não têm taxa no Open Finance (só custódia), por isso seguem ilustrativos até haver fonte pública legítima (a API oficial de desenvolvedores da ANBIMA é o caminho).

Para rodar à mão (PowerShell, na pasta do projeto):

```powershell
powershell -ExecutionPolicy Bypass -File scripts\openfinance-coleta.ps1 -Saida comprovantes\AAAA-MM-DD
powershell -ExecutionPolicy Bypass -File scripts\openfinance-ofertas.ps1 -Bruto comprovantes\AAAA-MM-DD\openfinance-bruto.json -Saida dados -Html index.html
```

## Por que a tarefa roda no computador e não na nuvem

(Histórico: valia para o Yubb. Com o Open Finance a coleta da renda fixa já poderia rodar no GitHub Actions, porque as APIs são públicas; as demais abas ainda precisam do navegador.)

O Yubb, que reúne as taxas publicadas pelas plataformas, bloqueia requisições automáticas vindas de servidores (teste de 14/12/2026: HTTP 403). Lido pelo navegador, ele funciona. Por isso a coleta roda como **tarefa agendada no app Claude do computador**, usando o Chrome onde o GitHub já está logado.

Requisitos para ela rodar:

1. Computador ligado (ou acordado) às 06:30 de segunda e quarta.
2. App Claude aberto e Chrome com a extensão Claude in Chrome conectada.
3. Se o PC estiver desligado, a execução fica pendente e roda quando ele ligar.

A tarefa se chama **"Taxa Certa: varredura das taxas (seg e qua)"** e aparece em *Tarefas agendadas* no app. Dá para rodar na hora com **Run now**.

## Regras do robô

- **Nunca inventa taxa.** Só entra número lido no dia numa fonte pública, e todo número que entra tem comprovante. Fonte fora do ar = valor antigo mantido e avisado no relatório.
- Se a renda fixa falhar, não publica o site.
- Não mexe em layout, textos, Raio-X, métricas, leads nem no app.
- CRI e CRA seguem ilustrativos até haver fonte pública de cotação.
- Nunca editar à mão o bloco `OFD` do `index.html`.

## Evolução recomendada (depois do Demo Day)

- **Parceria de dados**: pedir ao Yubb (ou às plataformas) um feed/API oficial. Com isso o robô passa para o GitHub Actions e roda na nuvem sem depender do PC.
- **Separar dados do código**: mover `OF` (renda fixa) e `CD` (cartões) para `data/*.json`. O robô passaria a editar só o JSON.
- **Histórico**: com os `fontes.json` de cada registro, dá para mostrar um gráfico de evolução das taxas.
