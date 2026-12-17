# Leads e login do Taxa Certa: como ligar

Tempo total: uns 25 minutos. Custo: zero.

## Como funciona

```
Visitante preenche um formulário no site ou no app
        │  (POST com nome, e-mail, celular, produto…)
        ▼
Google Apps Script  (leads/Code.gs)
        ├─► grava uma linha na planilha "Taxa Certa – Leads"   ← o arquivo dos leads
        ├─► manda e-mail de boas-vindas ao visitante (pelo Gmail do Taxa Certa)
        ├─► manda aviso de "Novo lead" para você
        └─► toda segunda 7h salva um CSV em Drive › Taxa Certa › Leads (backups)
```

Os 3 formulários do site usam o mesmo caminho: **Oferta exclusiva** (com login Google opcional), **Calculadora de metas** e **Dúvidas**. A coluna "Tipo" da planilha diz de qual veio.

## O que você precisa criar

| Ferramenta | Para quê | Custo |
|---|---|---|
| Uma conta Gmail do Taxa Certa (`taxacerta.online@gmail.com`) | Dona da planilha, do script e do login Google. Os e-mails saem com esse remetente. | Grátis |
| Google Planilhas | Guardar os leads | Grátis |
| Google Apps Script | Receber o formulário e enviar e-mail | Grátis (até 100 e-mails por dia) |
| Google Cloud Console | Botão "Continuar com Google" | Grátis |

Use a conta nova em tudo abaixo, não o seu Gmail pessoal: assim o projeto pode ser passado adiante sem misturar dados.

## Passo 1: planilha e script

1. Entre no Gmail do Taxa Certa e abra <https://sheets.new>.
2. Dê o nome **Taxa Certa – Leads**.
3. Menu **Extensões › Apps Script**.
4. Apague o que estiver no editor e cole todo o conteúdo de `leads/Code.gs`. Salve (ícone de disquete).
5. Engrenagem **Configurações do projeto** › **Propriedades do script** › adicione:
   - `ADMIN_EMAIL` = o e-mail que deve receber o aviso de cada lead
   - `SITE_URL` = `https://taxa-certa-lp.vercel.app`
   - `GOOGLE_CLIENT_ID` = deixe para o passo 3
6. Volte ao editor, escolha a função **setup** na barra de cima e clique em **Executar**. O Google pede autorização: **Revisar permissões › escolha a conta › Avançado › Acessar Taxa Certa (não seguro) › Permitir**. É o aviso padrão para script próprio.
7. A aba **Leads** aparece na planilha com o cabeçalho preto.

## Passo 2: publicar como app da web

1. No Apps Script, **Implantar › Nova implantação**.
2. Engrenagem ao lado de "Selecionar tipo" › **App da Web**.
3. Descrição: `site`. **Executar como: Eu**. **Quem pode acessar: Qualquer pessoa**.
4. **Implantar** e copie a **URL do app da Web** (termina em `/exec`).
5. Abra essa URL no navegador: deve aparecer `{"ok":true,"servico":"Taxa Certa leads",...}`.
6. Mande essa URL para o Claude. Ela entra em `LEAD_ENDPOINT` no `index.html`.

Quando mudar o `Code.gs` depois, use **Implantar › Gerenciar implantações › editar (lápis) › Nova versão**. Assim a URL continua a mesma.

## Passo 3: login com Google (opcional, mas bom para o Demo Day)

1. Abra <https://console.cloud.google.com> com o Gmail do Taxa Certa e crie o projeto **Taxa Certa**.
2. **APIs e serviços › Tela de consentimento OAuth** (ou "Google Auth Platform"): tipo **Externo**, nome do app **Taxa Certa**, e-mail de suporte = Gmail do Taxa Certa. Escopos: nenhum extra (o botão só usa nome e e-mail). Publique o app (**Publicar app**).
3. **Credenciais › Criar credenciais › ID do cliente OAuth › Aplicativo da Web**.
4. Em **Origens JavaScript autorizadas** adicione:
   - `https://taxa-certa-lp.vercel.app`
   - o domínio próprio, quando houver (ex.: `https://taxacertaonline.com.br`)
5. Copie o **ID do cliente** (termina em `.apps.googleusercontent.com`).
6. Cole na propriedade `GOOGLE_CLIENT_ID` do Apps Script e mande o mesmo ID para o Claude, que coloca em `GOOGLE_CLIENT_ID` no `index.html`.

## Passo 4: IA do "Pergunte ao Taxa Certa" (Gemini e Groq, grátis)

O script tenta nesta ordem: **Gemini** (principal, ~500 perguntas por dia), **Groq** (reserva, a mais rápida, 100 por dia em cada modelo) e, se a chave antiga existir, **OpenRouter**. Basta uma chave para funcionar; com as duas, uma cobre a falha da outra.

1. **Gemini:** entre em aistudio.google.com com a conta do Taxa Certa › **Get API key** › **Create API key**. Não precisa de cartão: deixe o projeto no plano grátis (Free).
2. **Groq:** entre em console.groq.com (pode entrar com a mesma conta Google) › **API Keys** › **Create API Key**, com o nome "Taxa Certa site".
3. No Apps Script: **Configurações do projeto** (engrenagem) › **Propriedades do script** › **Adicionar propriedade**:
   - `GEMINI_API_KEY` = a chave do Google
   - `GROQ_API_KEY` = a chave da Groq (começa com `gsk_`)
4. Cole o `Code.gs` novo no editor, salve e publique em **Implantar › Gerenciar implantações › editar (lápis) › Nova versão**.
5. Teste no site: **Pergunte ao Taxa Certa** › "o que é CDI?". Se der erro, veja **Execuções** no Apps Script: a linha mostra qual serviço falhou e por quê.

Opcionais: `GEMINI_MODEL`, `GEMINI_LIMITE_DIA` (padrão 450), `GROQ_MODEL`, `GROQ_LIMITE_DIA` (padrão 90 por modelo). Para desligar a OpenRouter, apague a propriedade `OPENROUTER_API_KEY`. No plano grátis do Gemini, o Google pode usar as perguntas (anônimas) para melhorar os produtos dele; a Groq não usa.

## Onde ficam os leads

- **Planilha "Taxa Certa – Leads"**, aba **Leads**: uma linha por cadastro, com data, tipo, nome, e-mail, celular, produto, faixa de valor, meta, prazo, mensagem, se usou login Google, se veio do app instalado e a coluna **Status** (começa "Novo"; troque para "Contatado", "Convertido"…).
- **Drive › Taxa Certa › Leads (backups)**: um CSV por semana, para não depender só da planilha.
- **Caixa de entrada do ADMIN_EMAIL**: um aviso por lead.

Para exportar: na planilha, **Arquivo › Fazer download › .xlsx ou .csv**. Dá para ligar a planilha a um CRM depois (RD Station, HubSpot, Pipedrive) pelo próprio conector deles ou por Zapier/Make.

## Limites e cuidados

- Gmail grátis envia até **100 e-mails por dia** pelo Apps Script. Passou disso, o lead ainda é gravado; só o e-mail não sai. Com Google Workspace o limite sobe para 1.500/dia. Para volume maior, troque o envio por Brevo (300/dia grátis) ou Resend.
- **LGPD**: o site já pede consentimento antes de enviar. A planilha contém dados pessoais: compartilhe só com quem precisa, e apague a linha de quem pedir para sair.
- O script recusa o mesmo e-mail no mesmo formulário duas vezes em 1 minuto e neutraliza textos que começam com `=`, `+`, `-` ou `@` (proteção contra fórmula injetada na planilha).

## Testar

1. Abra o site, clique em **Quero a oferta exclusiva**, preencha com seu e-mail e envie.
2. Em segundos: linha nova na planilha, e-mail de boas-vindas na sua caixa e aviso no ADMIN_EMAIL.
3. Se nada chegar: Apps Script › **Execuções** mostra o erro de cada chamada.
