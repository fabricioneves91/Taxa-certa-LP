# Robô de taxas: como as taxas se mantêm atualizadas

## Resumo

| O quê | Como | Quando |
|---|---|---|
| Selic, CDI, IPCA | O site consulta a API do Banco Central a cada visita; o robô atualiza o valor de reserva | Sempre, e o robô nas segundas e quartas |
| CDB, LCI, LCA | O robô (agente de IA do Claude) lê o Yubb no Chrome e atualiza `index.html` | Segunda e quarta, 06:30 |
| Conta remunerada, dólar, cripto, corretagem, cartões, Profit, day trade | O robô confere a página oficial de cada plataforma e troca só o que mudou | Segunda e quarta, 06:30 |
| Copom | O robô confere o calendário do BC e acrescenta reuniões novas | Quando houver |

Duas vezes por semana equilibra taxas atualizadas com o consumo do plano do Claude. As taxas de renda fixa costumam mudar pouco de um dia para o outro.

Em cada execução o robô também guarda os **comprovantes** das fontes em `comprovantes/AAAA-MM-DD` (capturas de tela, dados extraídos, links do Internet Archive e hash SHA-256 de tudo). Ver `comprovantes/README.md`.

Depois de editar, o robô regenera o `vercel.json`, testa o site, publica no GitHub (a Vercel atualiza em segundos) e no artifact, confere o site no ar e escreve um relatório curto.

## Por que a tarefa roda no computador e não na nuvem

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

## Evolução recomendada (depois do Demo Day)

- **Parceria de dados**: pedir ao Yubb (ou às plataformas) um feed/API oficial. Com isso o robô passa para o GitHub Actions e roda na nuvem sem depender do PC.
- **Separar dados do código**: mover `OF` (renda fixa) e `CD` (cartões) para `data/*.json`. O robô passaria a editar só o JSON.
- **Histórico**: com os `fontes.json` de cada registro, dá para mostrar um gráfico de evolução das taxas.
