# Robô de taxas: como as taxas se mantêm atualizadas

## Resumo

| O quê | Como | Quando |
|---|---|---|
| Selic, CDI, IPCA | O site consulta a API do Banco Central a cada visita; o robô atualiza o valor de reserva | Sempre + dias úteis às 07:00 |
| CDB, LCI, LCA | O robô (agente de IA do Claude) lê o Yubb no Chrome e atualiza `index.html` | Todo dia útil, 07:00 |
| Conta remunerada, dólar, cripto, corretagem | O robô confere a página oficial de cada plataforma e troca só o que mudou | Seg, qua e sex |
| Cartões, Profit, day trade | Idem | Ter e qui |
| Copom | O robô confere o calendário do BC e acrescenta reuniões novas | Quando houver |

Depois de editar, o robô regenera o `vercel.json`, testa o site, publica no GitHub (a Vercel atualiza em segundos) e no artifact, confere o site no ar e escreve um relatório curto.

## Por que a tarefa roda no computador e não na nuvem

O Yubb, que reúne as taxas publicadas pelas plataformas, bloqueia requisições automáticas vindas de servidores (teste de 14/12/2026: HTTP 403). Lido pelo navegador, ele funciona. Por isso a coleta roda como **tarefa agendada no app Claude do computador**, usando o Chrome onde o GitHub já está logado.

Requisitos para ela rodar:

1. Computador ligado (ou acordado) às 07:00 dos dias úteis.
2. App Claude aberto e Chrome com a extensão Claude in Chrome conectada.
3. Se o PC estiver desligado, a execução fica pendente e roda quando ele ligar.

A tarefa se chama **"Taxa Certa: varredura diária das taxas de todas as abas"** e aparece em *Tarefas agendadas* no app. Dá para rodar na hora com **Run now**.

## Regras do robô

- **Nunca inventa taxa.** Só entra número lido no dia numa fonte pública. Fonte fora do ar = valor antigo mantido e avisado no relatório.
- Se a renda fixa falhar, não publica nada.
- Não mexe em layout, textos, Raio-X, métricas, leads nem no app.
- CRI e CRA seguem ilustrativos até haver fonte pública de cotação.

## Evolução recomendada (depois do Demo Day)

- **Parceria de dados**: pedir ao Yubb (ou às plataformas) um feed/API oficial. Com isso o robô passa para o GitHub Actions e roda na nuvem sem depender do PC.
- **Separar dados do código**: mover `OF` (renda fixa) e `CD` (cartões) para `data/*.json`. O robô passaria a editar só o JSON.
- **Histórico**: guardar cada coleta em `data/historico/AAAA-MM-DD.json` para mostrar gráfico de evolução das taxas.
