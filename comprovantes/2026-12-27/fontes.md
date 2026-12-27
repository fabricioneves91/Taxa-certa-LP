# Registro de 27/12/2026

**Resumo:** renda fixa atualizada só com o Open Finance (35 de 44 endereços responderam). O comparador público ficou preso na verificação anti-robô e não foi usado. Com a regra de 3 ou mais plataformas: CDB 14 emissores, LCI 3 e LCA 4 (54 títulos). O último registro publicado (18/12) somava as duas fontes e tinha mais emissores, entre eles BMG, Pine, C6 e PagBank, que hoje não passaram na regra. Mudaram também: dólar PTAX, condição dos 105% do Mercado Pago, custos de day trade da Clear e seis cartões (C6, Nubank, Santander Unlimited, XP, Caixa e Safra Visa Infinite). CRI e CRA seguem como exemplo.

**Endereços do Open Finance que falharam:**

- Banco do Nordeste do Brasil S.A. (https://api.openfinance.bnb.gov.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O servidor remoto retornou um erro: (504) Tempo Limite de Gateway.
- Banco PAN (https://api-openbanking.bancopan.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O servidor remoto retornou um erro: (403) Proibido.
- ASA Sociedade Credito Fina Invest. S.A. (https://api-opf.asa.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O nome remoto não pôde ser resolvido: 'api.banco.com.br'
- Midway S.A. (https://api-opf.midway.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O servidor remoto retornou um erro: (403) Proibido.
- Banco XP S.A. (Rico) (https://banking-openfinance.xpi.com.br/rico/open-banking/opendata-investments/v1/bank-fixed-incomes): O nome remoto não pôde ser resolvido: 'banking-openfinance-rico.xpi.com.br'
- Citibank Distribuidora De TVM (https://obbr.745.cipbanfico.com/open-banking/opendata-investments/v1/bank-fixed-incomes): A conexão subjacente estava fechada: Erro inesperado em um envio.
- Banco BRB (https://obk.brb.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): JSON primitivo inválido: .
- Banco Guanabara (https://openbanking.bancoguanabara.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O servidor remoto retornou um erro: (503) Servidor Não Disponível.
- Banco do Brasil (https://opendata.api.bb.com.br/open-banking/opendata-investments/v1/bank-fixed-incomes): O servidor remoto retornou um erro: (404) Não Localizado.

## Selic, CDI, IPCA e dólar (valores de reserva)

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Selic meta | Banco Central do Brasil | 27/01/2027: 13.75 | https://api.bcb.gov.br/dados/serie/bcdata.sgs.432/dados/ultimos/8?formato=json | 27/12/2026 16:27 (Brasília) |  |  | confirmado |
| CDI anualizado | Banco Central do Brasil | 23/12/2026: 13.65 | https://api.bcb.gov.br/dados/serie/bcdata.sgs.4389/dados/ultimos/8?formato=json | 27/12/2026 16:27 (Brasília) |  |  | confirmado |
| IPCA 12 meses | Banco Central do Brasil | 01/11/2026: 4.82 | https://api.bcb.gov.br/dados/serie/bcdata.sgs.13522/dados/ultimos/8?formato=json | 27/12/2026 16:27 (Brasília) |  |  | confirmado |
| Dólar PTAX venda | Banco Central do Brasil | 15/12/2026: 5.7868; 16/12/2026: 5.7691; 17/12/2026: 5.7256; 18/12/2026: 5.6807; 21/12/2026: 5.6759; 22/12/2026: 5.6635; 23/12/2026: 5.6568; 24/12/2026: 5.6779 | https://api.bcb.gov.br/dados/serie/bcdata.sgs.1/dados/ultimos/8?formato=json | 27/12/2026 16:27 (Brasília) |  |  | mudou: R$ 5,7868 (15/12) -> R$ 5,6779 (24/12), -0,83% contra 17/12 |

## Renda fixa

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| CDB, LCI e LCA (Open Finance) | 35 de 44 endereços | 27.046 produtos; 54 títulos com 3+ plataformas (CDB 14 emissores, LCI 3, LCA 4) | https://openfinancebrasil.org.br/ | 27/12/2026 16:35 (Brasília) |  |  | coletado e publicado; prova em openfinance-bruto.json e ofertas.json |
| CDB, LCI e LCA (comparador público) | Yubb |  | https://yubb.com.br/investimentos/renda-fixa | 27/12/2026 16:29 (Brasília) | capturas/2026-12-27_1629_rendafixa_comparador-verificacao.jpg |  | falhou: página presa na verificação anti-robô, não contornada |
| CDB Safra novos clientes | Safra | 110 | https://www.safra.com.br/lp/cdb-novas-contas.htm | 27/12/2026 16:33 (Brasília) |  |  | confirmado; campanha termina em 31/12/2026 |

## CRI e CRA

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| todos |  |  |  |  |  |  | sem fonte hoje: busca na web não achou papel com a mesma taxa publicada em 3+ plataformas; seguem como exemplo |

## Conta remunerada

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Rendimento do saldo | Mercado Pago | 100% do CDI; 105% para quem movimenta ao menos R$ 1 mil por mês entre a conta e o Cofrinho | https://www.mercadopago.com.br/blog/rendimento-saldo-conta-mercado-pago | 27/12/2026 16:32 (Brasília) | capturas/2026-12-27_1643_conta_mercado-pago.jpg | https://web.archive.org/web/20261227194919/https://www.mercadopago.com.br/blog/rendimento-saldo-conta-mercado-pago | percentual confirmado; mudou o texto da condição dos 105% |
| Rendimento do saldo | PicPay | 102 | https://www.picpay.com/pt-br/pf | 27/12/2026 16:39 (Brasília) |  |  | confirmado |
| Rendimento do saldo | Nubank | 100 | https://nubank.com.br/nu/conta | 27/12/2026 16:36 (Brasília) |  |  | percentual confirmado; a regra dos 30 dias não aparecia no trecho lido |
| Inter, XP, BTG, Santander, Bradesco, BB, Safra |  |  |  |  |  |  | sem fonte hoje; mantido |

## Dólar

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Global Account | Inter | spread até 0,99%; IOF 3,5% | https://ajuda.inter.co/global-account/qual-a-cotacao-utilizada-na-cobranca-do-cartao-global-de-credito-em-dolar-tem-iof | 27/12/2026 16:38 (Brasília) |  |  | confirmado |
| ARQ, Wise, BTG, XP, Nubank, Mercado Pago, Santander, Bradesco, BB, Safra; IOF de 1,1% para investir |  |  |  |  |  |  | sem fonte hoje; mantido |

## Cripto

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Taxa por ordem (até R$ 10 mil em 30 dias) | Mercado Bitcoin | 0,30% maker / 0,70% taker | https://www.mercadobitcoin.com.br/taxas-contas-limites/ | 27/12/2026 16:32 (Brasília) |  |  | confirmado |
| BTG (Mynt), Nubank, Mercado Pago, Inter, demais |  |  |  |  |  |  | sem fonte hoje; mantido |

## Profit

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Profit Pro / Profit Trader Clear | Clear | R$ 160,00/mês / R$ 89,90/mês fora da isenção | https://corretora.clear.com.br/custos/ | 27/12/2026 16:37 (Brasília) |  |  | confirmado |
| Mínimo para isenção | Genial | 10 minicontratos por mês com RLP | https://www.genialinvestimentos.com.br/trader/plataformas/profit/ | 27/12/2026 16:33 (Brasília) |  |  | confirmado |
| Mínimo para isenção | Inter | página do blog, sem data, fala em 1 minicontrato com RLP e R$ 119,00 sem isenção | https://blog.inter.co/como-contratar-profit-pro/ | 27/12/2026 16:32 (Brasília) |  |  | divergente do site (20); página sem data, valor mantido |
| Rico, XP, BTG, Toro (mínimo de 4), Ágora |  |  |  |  |  |  | sem fonte hoje; mantido |

## Day trade

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Corretagem em minicontratos e contratos cheios; zeragem | Clear | corretagem R$ 0,00; zeragem de WIN e WDO R$ 20,00 por contrato; ações 0,5% + R$ 25,21, mínimo R$ 50 | https://corretora.clear.com.br/custos/ | 27/12/2026 16:37 (Brasília) | capturas/2026-12-27_1642_daytrade_clear-custos.jpg | https://web.archive.org/web/20261227194638/https://corretora.clear.com.br/custos/ | mudou: antes "Não informado" |
| Corretagem | Toro | zero em todas as operações | https://www.toroinvestimentos.com.br/corretagem-zero/cm/ | 27/12/2026 16:36 (Brasília) |  |  | confirmado |
| XP, BTG, Genial, CM Capital, Ágora, Rico; emolumentos B3 |  |  |  |  |  |  | sem fonte hoje; mantido |

## Corretagem de ações

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Ações | Clear | R$ 0,00 | https://corretora.clear.com.br/custos/ | 27/12/2026 16:37 (Brasília) |  |  | confirmado |
| Demais corretoras |  |  |  |  |  |  | sem fonte hoje; mantido |

## Cartões

| Item | Plataforma | Valor | Fonte | Lido em | Captura | Internet Archive | Situação |
|---|---|---|---|---|---|---|---|
| Carbon Mastercard Black | C6 Bank | 2,5 a 3,5 pontos/US$; anuidade R$ 98/mês; isenção com R$ 8 mil/mês, R$ 50 mil em renda fixa C6 ou R$ 1 milhão; 4 acessos VIP/ano | https://www.c6bank.com.br/cartao-c6-carbon-mastercard-black/ | 27/12/2026 16:34 (Brasília) | capturas/2026-12-27_1642_cartoes_c6-carbon.jpg | https://web.archive.org/web/20261227194435/https://www.c6bank.com.br/cartao-c6-carbon-mastercard-black/ | mudou: anuidade, isenção e sala VIP |
| Ultravioleta | Nubank | 2,2 pontos/US$; R$ 89/mês; isenção acima de R$ 8 mil em gastos ou R$ 50 mil guardados; saldo de pontos não expira; 4 visitas/ano | https://nubank.com.br/ultravioleta | 27/12/2026 16:33 (Brasília) | capturas/2026-12-27_1644_cartoes_nubank-ultravioleta.jpg | https://web.archive.org/web/20261227194507/https://nubank.com.br/ultravioleta | mudou: isenção (era R$ 5 mil) e validade dos pontos |
| Unlimited | Santander | 12 x R$ 183,33; isenção com R$ 30 mil por fatura ou R$ 5 milhões investidos; até 3,6 pontos/US$ | https://www.santander.com.br/cartao-de-credito/unlimited | 27/12/2026 16:36 (Brasília) | capturas/2026-12-27_1644_cartoes_santander-unlimited.jpg | indisponível | mudou: regra de isenção por fatura |
| Visa Infinite | XP | até 3 pontos/US$; anuidade zero; 4 acessos VIP por ano | https://www.xpi.com.br/produtos/cartao-de-credito/ | 27/12/2026 16:40 (Brasília) | capturas/2026-12-27_1644_cartoes_xp-visa-infinite.jpg | https://web.archive.org/web/20261227194555/https://www.xpi.com.br/produtos/cartao-de-credito/ | mudou: sala VIP |
| Visa Infinite | Caixa | 2,3 / 3,2 pontos/US$; 12 x R$ 69,00; cashback 50% a partir de R$ 4 mil e 100% a partir de R$ 8 mil; 2 acessos VIP/ano | https://www.caixa.gov.br/voce/cartoes/credito/infinite/Paginas/default.aspx | 27/12/2026 16:42 (Brasília) | capturas/2026-12-27_1642_cartoes_caixa-visa-infinite.jpg | indisponível | mudou: faixa de 100% e sala VIP |
| Visa Infinite | Safra | 2 ou 2,5 pontos/US$ no Brasil (2,5 com fatura a partir de R$ 20 mil); 3 no exterior; pontos não expiram | https://www.safra.com.br/cartoes/ | 27/12/2026 16:40 (Brasília) | capturas/2026-12-27_1643_cartoes_safra-visa-infinite.jpg | https://web.archive.org/web/20261227194625/https://www.safra.com.br/cartoes/ | mudou: pontuação detalhada |
| Outros 10 cartões |  |  |  |  |  |  | sem fonte hoje; mantido |
