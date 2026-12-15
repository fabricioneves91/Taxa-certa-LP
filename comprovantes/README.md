# Comprovantes das taxas publicadas

Esta pasta guarda, para cada atualização do site, **de onde veio cada taxa, quando foi lida e como estava publicada na fonte**. Ela existe para que, em caso de questionamento (de um banco, de um usuário ou na Justiça), o Taxa Certa consiga mostrar que exibiu uma taxa que a própria plataforma publicava naquele dia.

## O que tem em cada registro

Uma pasta por coleta, com o nome `AAAA-MM-DD`:

| Arquivo | O que prova |
|---|---|
| `fontes.md` | Lista legível: para cada título ou tarifa, a plataforma, o valor lido, a URL da fonte, a data e a hora da leitura e o link do arquivo no Internet Archive, quando houver |
| `fontes.json` | Os mesmos dados em formato de máquina, exatamente como foram extraídos das páginas |
| `capturas/*.png` | Fotos das páginas de origem no momento da leitura (data e hora no nome do arquivo) |
| `site-publicado.html` | O site exatamente como foi publicado com essas taxas |
| `MANIFESTO.txt` | O código SHA-256 de cada arquivo acima. Se alguém alterar um arquivo depois, o código deixa de bater |

## Por que isso tem valor de prova

1. **Data independente.** Cada registro entra no GitHub num commit com data e autor. O histórico do GitHub não é editável sem deixar rastro.
2. **Integridade.** O `MANIFESTO.txt` mostra que nenhum arquivo foi alterado depois da coleta.
3. **Terceiro neutro.** Sempre que a página de origem permite, o robô pede ao [Internet Archive (Wayback Machine)](https://web.archive.org) uma cópia da página. O link fica no `fontes.md`. Essa é a prova mais forte, porque quem guarda a cópia não é o Taxa Certa.
4. **Rastreabilidade.** O site mostra no rodapé a data da coleta, e esta pasta mostra a coleta daquela data.

## Limites (leia antes de precisar)

- Um registro feito por nós mesmos é **indício**, não prova plena. Em disputa séria, o caminho mais forte é uma **ata notarial** (um tabelião acessa a página e certifica o que viu) ou a cópia do Internet Archive.
- O Yubb é um agregador. A taxa vale como "publicada pela plataforma" porque o Yubb reproduz a oferta da distribuidora. Quando houver parceria, trocar por feed oficial das plataformas.
- Taxas mudam ao longo do dia. O site avisa que os valores são da data da coleta e podem ter mudado.
- Isto não substitui orientação jurídica. Antes de vender destaque patrocinado, vale um parecer de advogado.

## Como cada registro é feito

O robô de taxas (ver `docs/ROBO-TAXAS.md`), em cada execução:

1. Lê as fontes, salva as capturas de tela e grava `fontes.md` e `fontes.json`.
2. Pede a cópia ao Internet Archive para as páginas oficiais consultadas.
3. Atualiza o site e roda `scripts/registro.ps1`, que copia o site publicado e gera o `MANIFESTO.txt`.
4. Envia a pasta do dia ao GitHub junto com o site.

**Nunca apague nem edite um registro antigo.** Se houver erro, crie um novo registro explicando a correção.
