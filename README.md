# Taxa Certa

**Quem compara, ganha.** Comparador independente de taxas, custos e rendimentos para quem investe no Brasil: o mesmo CDB, LCI ou LCA em várias plataformas, dólar, cartões, corretoras e conta remunerada, com o ganho líquido depois do imposto.

| | |
|---|---|
| 🌐 **Site no ar** | <https://taxa-certa-lp.vercel.app> |
| 📱 **App** | Abra o site no celular e toque em **Instalar app** (Android) ou **Compartilhar › Adicionar à Tela de Início** (iPhone) |
| 💻 **Código** | este repositório (`main` publica sozinho na Vercel) |

## O que o produto faz

- **Renda fixa**: o mesmo título, do mesmo emissor, pago com taxas diferentes em cada plataforma. Mostra o ranking e quanto fica com você depois do IR.
- **Renda variável**: Profit Pro grátis por corretora, corretagem, custódia, day trade (WIN/WDO) e cripto.
- **Dólar**: custo total com spread, IOF e tarifa, para gastar ou investir.
- **Cartões**: anuidade, pontos, sala VIP e benefícios de 16 cartões.
- **Conta remunerada**: quais contas rendem o saldo sozinhas.
- **Calculadora de metas** e **Dúvidas**: captação de leads com consentimento LGPD.
- **Selic e Copom ao vivo** direto da API do Banco Central.

## Arquitetura

```mermaid
flowchart LR
  V[Visitante<br/>site ou app] -->|HTTPS| VC[Vercel<br/>index.html + PWA]
  VC -->|ao vivo| BCB[API Banco Central<br/>Selic, CDI, IPCA]
  V -->|formulários| AS[Google Apps Script]
  AS --> PL[(Planilha<br/>Taxa Certa – Leads)]
  AS --> EM[E-mail de boas-vindas<br/>+ aviso interno]
  R[Robô de taxas<br/>seg/qua/sex 08:00] -->|lê| Y[Yubb<br/>CDB, LCI, LCA]
  R -->|commit| GH[GitHub main] -->|deploy automático| VC
```

## Estrutura do repositório

| Caminho | O que é |
|---|---|
| `index.html` | O site inteiro (HTML, CSS e JS num arquivo, sem build) |
| `sw.js`, `app/manifest.webmanifest`, `app/icons/` | App instalável (PWA): ícone, tela cheia, funciona sem internet com a última versão vista |
| `vercel.json` | Cabeçalhos de segurança (CSP com hash dos scripts, HSTS, etc.) |
| `leads/Code.gs` | Backend dos leads (Google Apps Script): grava na planilha e envia e-mails |
| `leads/COMO-CONFIGURAR.md` | Passo a passo para ligar leads e login com Google |
| `docs/ROBO-TAXAS.md` | Como funciona a atualização automática das taxas |
| `scripts/mkvercel.ps1` | Regenera o `vercel.json` depois de editar o `index.html` |
| `scripts/mkicons.ps1` | Gera os ícones PNG do app |

## De onde vêm os dados

| Área | Fonte | Atualização |
|---|---|---|
| Selic, CDI, IPCA 12m | API SGS do Banco Central (séries 432, 4389, 13522) | Ao vivo, a cada visita |
| Calendário do Copom | Banco Central | Manual, uma vez por ano |
| CDB, LCI, LCA | Taxas brutas publicadas pelas plataformas, reunidas no Yubb | Automática: seg, qua e sex |
| Cartões | Sites dos emissores e blogs especializados (07/12/2026) | Revisão manual mensal |
| Câmbio, Profit, cripto, conta remunerada, day trade | Sites das instituições (dez/2026) | Revisão manual mensal |
| CRI, CRA, corretagem de ações | **Ilustrativos** (sem fonte pública aberta) | — |

## Como rodar

Não há build. Abra `index.html` no navegador, ou publique a pasta em qualquer hospedagem estática. Depois de editar o `index.html`, rode `scripts/mkvercel.ps1` para atualizar os hashes da CSP; sem isso a Vercel bloqueia os scripts.

## Próximos passos

- Domínio próprio `taxacertaonline.com.br` (em registro) e e-mail no domínio.
- Fonte pública para CRI/CRA e corretagem.
- Publicar o app nas lojas (Google Play via Trusted Web Activity / PWABuilder).
- Monetização: afiliados das plataformas e ofertas exclusivas negociadas com bancos para a base de leads.

## Aviso

A Taxa Certa é uma ferramenta de comparação e educação financeira. Não é instituição financeira nem consultoria de valores mobiliários, e nada aqui é recomendação de investimento.
