# Robô de taxas: como as taxas se mantêm atualizadas

## Resumo

| O quê | Como | Quando |
|---|---|---|
| Selic, CDI, IPCA | O próprio site consulta a API do Banco Central a cada visita | Sempre |
| CDB, LCI, LCA | Tarefa agendada do Claude (desktop) lê o Yubb no Chrome, edita `index.html`, publica no GitHub e a Vercel atualiza o site | Seg, qua e sex, 08:00 |
| Cartões, câmbio, Profit, cripto, conta remunerada, day trade | Revisão manual com o Claude (pedir "revise as taxas de cartões") | 1x por mês |
| Copom | Ajuste manual da lista `COP` quando o BC publicar o calendário do ano seguinte | 1x por ano (~junho) |

## Por que a tarefa roda no computador e não na nuvem

O Yubb, que reúne as taxas publicadas pelas plataformas, bloqueia requisições automáticas vindas de servidores (teste de 14/12/2026: HTTP 403). Lido pelo navegador, ele funciona. Por isso a coleta roda como **tarefa agendada no app Claude do computador**, usando o Chrome onde o GitHub já está logado.

Requisitos para ela rodar:

1. Computador ligado (ou acordado) às 08:00 de segunda, quarta e sexta.
2. App Claude aberto e Chrome com a extensão Claude in Chrome conectada.
3. Se o PC estiver desligado, a execução fica pendente e roda quando ele ligar.

A tarefa se chama **"Taxa Certa: atualizar taxas de renda fixa (seg/qua/sex)"** e aparece em *Tarefas agendadas* no app. Dá para rodar na hora com **Run now**.

## O que a tarefa faz em cada execução

1. Abre o Yubb e consulta CDB, LCI e LCA para 6, 12, 24 e 36 meses, filtrando por plataforma e por emissor.
2. Para cada título já listado no site, troca as taxas pelas de hoje. Título que sumiu é trocado por outro do mesmo tipo.
3. Atualiza a data da coleta no rodapé e regenera o `vercel.json`.
4. Testa o site localmente (sem erro de JavaScript, rankings preenchidos).
5. Envia `index.html` e `vercel.json` ao GitHub; a Vercel publica em segundos.
6. Confere o site no ar e escreve um relatório curto com as maiores mudanças.

Regra principal: **nunca inventa taxa**. Se a coleta falhar, não publica nada e diz o que falhou.

## Evolução recomendada (depois do Demo Day)

- **Parceria de dados**: pedir ao Yubb (ou às plataformas) um feed/API oficial. Com isso o robô passa para o GitHub Actions e roda na nuvem sem depender do PC.
- **Separar dados do código**: mover `OF` (renda fixa) e `CD` (cartões) para `data/*.json`. O robô passaria a editar só o JSON.
- **Histórico**: guardar cada coleta em `data/historico/AAAA-MM-DD.json` para mostrar gráfico de evolução das taxas.
