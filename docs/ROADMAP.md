# Taxa Certa: roadmap

Atualizado em 15/12/2026. Prioridade pela regra do curso: primeiro o que prova demanda, depois o que gera receita, por último o que escala.

## ✅ Feito (até o Demo Day, 18/12/2026)

- [x] Site comparador com 8 abas (renda fixa, renda variável, dólar, cartões, conta remunerada, calculadora, entenda, dúvidas)
- [x] Selic, CDI e IPCA ao vivo pela API do Banco Central
- [x] App instalável (PWA) com ícone, atalhos e funcionamento offline básico
- [x] GitHub e Vercel com deploy automático e cabeçalhos de segurança (CSP)
- [x] Leads em planilha Google, com e-mail de boas-vindas, aviso interno e backup semanal em CSV
- [x] **Raio-X da carteira**: nota de 0 a 100 e quanto a pessoa deixa na mesa
- [x] **Métricas anônimas e painel gerencial** (`/painel`) para patrocinadores
- [x] **Robô de taxas** (agente de IA agendado): varre todas as abas às segundas e quartas, com comprovantes das fontes
- [x] Capa e prévia do link para redes sociais
- [x] Plano de negócio (este repositório, `docs/PLANO-DE-NEGOCIO.md`)

## 🔜 Próximos 30 dias: provar demanda

- [ ] Registrar o domínio `taxacertaonline.com.br` e apontar para a Vercel
- [ ] Login com Google nos cadastros (o código já está pronto; falta o ID do Google Cloud)
- [ ] Vídeo de 60 a 90 s e 10 vídeos curtos de conteúdo puxando para o Raio-X
- [ ] Botão "compartilhar meu Raio-X" com imagem gerada (efeito viral)
- [ ] Meta: 5 mil visitas, 500 Raio-X e 150 leads no mês

## 📈 60 a 90 dias: gerar receita

- [ ] Cadastro nos programas de afiliados das corretoras comparadas; botão "abrir conta" com link rastreado
- [ ] Alerta de taxa por e-mail e WhatsApp ("o CDB que você tem passou a pagar mais na plataforma X")
- [ ] Newsletter semanal automática com as melhores taxas, escrita pelo robô
- [ ] CRI e CRA com cotação real (hoje são ilustrativos)
- [ ] Primeira conversa com 3 bancos médios usando o painel gerencial

## 🚀 6 a 12 meses: escalar

- [ ] Raio-X por foto ou print do extrato, lido por IA
- [ ] Plano Pro (alertas ilimitados e acompanhamento da carteira)
- [ ] Feeds oficiais de taxas via parcerias, em vez de coleta pública
- [ ] Banco de dados próprio para métricas e leads. Hoje o Apps Script gratuito aguenta alguns milhares de visitas por dia: 90 minutos de execução por dia e cerca de 1 milhão de linhas por planilha
- [ ] App nas lojas (Play Store via TWA; App Store depois)
- [ ] Parecer jurídico sobre CVM e LGPD antes do destaque patrocinado em escala

## Limites técnicos para acompanhar

| Componente | Limite do plano gratuito | Quando agir |
|---|---|---|
| Vercel Hobby | Uso pessoal e não comercial | Ao começar a faturar, passar para o Pro (US$ 20/mês) |
| Apps Script | ~90 min de execução por dia e 100 e-mails por dia (Gmail gratuito) | Acima de cerca de 2 mil visitas ou 100 leads por dia |
| Planilha Google | 10 milhões de células | Arquivar a aba Eventos por mês |
