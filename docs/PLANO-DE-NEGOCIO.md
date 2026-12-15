# Taxa Certa: plano de negócio

> Versão de 15/12/2026, preparada para o Demo Day do treinamento Fique F*da em I.A. (Paradigma).
> Os números marcados como **hipótese** são estimativas para conferir com dados reais à medida que o produto rodar. O painel gerencial (`/painel`) é a fonte para isso.

## 1. O problema

- **O mesmo título paga taxas diferentes em cada plataforma.** Exemplo da tabela do site em 14/12/2026: o CDB de 2 anos do Banco Original paga 104,5% do CDI no BTG e 115% na Nu Invest. Com R$ 50 mil, isso dá cerca de R$ 1.400 a mais em 2 anos, já sem IR.
- **Ninguém compara por você.** O app de cada banco ou corretora mostra só a própria prateleira. Comparar exige abrir várias contas, entender % do CDI, prefixado e IPCA+, e fazer a conta do imposto.
- **Muita gente ainda está parada.** A poupança continua sendo o investimento mais comum: 22% da população tem poupança ([ANBIMA, Raio X do Investidor, 9ª edição](https://www.anbima.com.br/pt_br/noticias/anbima-lanca-a-nona-edicao-do-raio-x-do-investidor-brasileiro-36-da-populacao-aplica-em-produtos-financeiros.htm)). Com a Selic alta, a diferença para um CDB ou LCI bem escolhido é grande.

## 2. A solução (o que já está no ar)

| Recurso | O que faz |
|---|---|
| Comparador de renda fixa | O mesmo CDB, LCI, LCA, CRI ou CRA em 10 plataformas, com o ganho líquido em reais |
| **Raio-X da carteira** | A pessoa informa o que tem; recebe uma nota de 0 a 100 e quanto deixa na mesa por ano |
| Outras abas | Renda variável e day trade, dólar, cartões, conta remunerada, calculadora de metas, conteúdo educativo |
| App (PWA) | Instala no celular direto do site, sem loja |
| Robô de taxas (agente de IA) | Varre as fontes públicas às segundas e quartas, guarda comprovantes e atualiza o site |
| Leads | Três formulários gravam numa planilha, com e-mail automático de boas-vindas e aviso interno |
| Painel gerencial | Visitas por dia, cliques, seções, dispositivos, origens, funil e leads, para mostrar a patrocinadores |

## 3. Mercado

| Nível | Tamanho | Base |
|---|---|---|
| **TAM**: brasileiros com renda fixa | ~105 milhões de CPFs no fim de 2025 | [B3](https://borainvestir.b3.com.br/tipos-de-investimentos/etfs-crescem-24-em-numero-de-investidores-em-2025-renda-fixa-ganha-15/) (inclui conta remunerada e aplicação automática) |
| **SAM**: quem investe de fato | ~60,6 milhões de pessoas (36% da população) | [ANBIMA, Raio X 9ª edição](https://www.anbima.com.br/pt_br/noticias/anbima-lanca-a-nona-edicao-do-raio-x-do-investidor-brasileiro-36-da-populacao-aplica-em-produtos-financeiros.htm) |
| **SOM** em 24 meses | 100 mil usuários ativos por mês | **hipótese**: 0,16% do SAM, via conteúdo orgânico e indicação |

Sinal de demanda: 23,2 milhões de brasileiros que não investem disseram que pretendem começar em 2026 (mesma pesquisa da ANBIMA).

## 4. Concorrência

| Alternativa | Ponto forte | Onde o Taxa Certa ganha |
|---|---|---|
| Apps de bancos e corretoras | Já têm o cliente e a conta aberta | Só mostram a própria prateleira; o Taxa Certa compara entre elas |
| Buscadores de investimento (ex.: Yubb) | Catálogo amplo, marca antiga | O Taxa Certa compara o **mesmo título** entre plataformas e entrega o ganho líquido e o Raio-X em linguagem simples. O Yubb ganha por negócio gerado ([fonte, 2016–2019](https://www.dci.com.br/financas/empreendedor-cria-buscador-de-investimentos-e-cresce-20-ao-mes/)), o que valida o modelo |
| Planilhas e influenciadores | Confiança pessoal | São manuais, desatualizam rápido e não fazem a conta para o seu caso |

## 5. Modelo de receita

1. **Afiliação por conta aberta**: as plataformas pagam por cliente novo encaminhado (CPA).
2. **Lead qualificado**: bancos médios pagam por contato de investidor com perfil e faixa de valor declarados, com consentimento LGPD.
3. **Destaque patrocinado**: o banco paga para aparecer como "oferta exclusiva", sempre separado e marcado. **A ordem da comparação nunca é vendida.**
4. **Futuro, plano Pro**: alertas de taxa por WhatsApp, Raio-X por foto do extrato e acompanhamento da carteira.

### Cenário de receita mensal (hipóteses para ajustar)

| Variável | Conservador | Base | Otimista |
|---|---|---|---|
| Visitas por mês | 20 mil | 60 mil | 150 mil |
| Clique para abrir conta | 2% | 3% | 4% |
| Conversão em conta aberta | 15% | 20% | 25% |
| CPA médio (**a confirmar com programas de afiliados**) | R$ 40 | R$ 60 | R$ 80 |
| **Receita de afiliação** | **R$ 2,4 mil** | **R$ 21,6 mil** | **R$ 120 mil** |
| Leads por mês (3% das visitas) × R$ 5 | R$ 3 mil | R$ 9 mil | R$ 22,5 mil |
| **Total por mês** | **R$ 5,4 mil** | **R$ 30,6 mil** | **R$ 142,5 mil** |

Conta: visitas × clique × conversão × CPA. Exemplo do cenário base: 60.000 × 3% × 20% × R$ 60 = R$ 21.600.

## 6. Custos

| Item | Custo hoje |
|---|---|
| Hospedagem (Vercel, plano gratuito) | R$ 0 |
| Leads, e-mail e métricas (Google Apps Script e Planilhas) | R$ 0 |
| Domínio `taxacertaonline.com.br` | cerca de R$ 40 por ano |
| Assinatura do Claude (robô de taxas e desenvolvimento) | já paga pelo fundador |

O custo de atender mais um usuário é praticamente zero até o limite das cotas gratuitas. Ver os limites no roadmap.

## 7. Métricas que importam (do painel)

- Visitantes únicos e visitas por dia, e de onde vêm.
- Taxa de Raio-X (visitas que fazem o Raio-X): mede se a proposta de valor engaja.
- Conversão em lead e, depois, em conta aberta: é o que paga a conta.
- Retorno: visitantes que voltam (a fazer).

## 8. Riscos e cuidados

| Risco | Como tratamos |
|---|---|
| Regulatório (CVM): parecer recomendação ou consultoria | Aviso claro em todo o site; comparação factual de taxas públicas; o Raio-X é simulação educativa |
| Dados errados ou velhos, ou contestação de um banco | Robô duas vezes por semana, data da coleta visível, CRI e CRA marcados como exemplo e pasta `comprovantes/` com captura, Internet Archive e hash de cada taxa publicada |
| LGPD | Consentimento explícito no cadastro; métricas anônimas sem cookies de terceiros; "Não rastrear" respeitado |
| Termos de uso das fontes | Só dados públicos; com escala, trocar por parcerias e feeds oficiais das plataformas |
| Dependência de cotas gratuitas | Migrar métricas e leads para um banco de dados quando passar de alguns milhares de visitas por dia |

## 9. Go-to-market

1. **Conteúdo curto** (Reels, TikTok e Shorts) com o gancho "seu CDB rende 90% do CDI? Veja quanto você perde", sempre levando ao Raio-X.
2. **O Raio-X como isca**: o resultado é compartilhável e termina em "quero alerta de taxa melhor" (lead).
3. **Parcerias com bancos médios**, mostrando o painel gerencial com audiência e conversão reais.
4. **SEO**: páginas por produto e emissor ("CDB Banco X 2 anos: onde rende mais").
