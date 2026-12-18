<#
  Taxa Certa: transforma a coleta do Open Finance (openfinance-bruto.json) nas ofertas do comparador.
  Regras:
  - Só pessoa física (PESSOA_NATURAL); tipos CDB, LCI e LCA; indexadores CDI/DI, prefixado e IPCA.
  - Taxa de cada linha = "taxa mais praticada": a faixa com a maior fatia de operações (operationRate).
    Sem faixa preenchida, usa a taxa máxima informada.
  - Um "título" = mesmo tipo + mesmo emissor (CNPJ) + mesmo indexador + mesma faixa de prazo.
    Só títulos com resgate no vencimento. Se a plataforma publica vários produtos do mesmo título, fica a mediana das taxas.
  - REGRA: só entra título com 4 ou mais plataformas distribuindo (para o investidor ver a diferença entre elas).
    Meta: 10 ou mais emissores por produto. Dos que passam, ficam os de maior taxa: até 50 CDB, 20 LCI e 20 LCA.
  - Filtro de plausibilidade: promoções para poucos clientes (ex.: "200% do CDI até R$ 5 mil") e erros de digitação ficam de fora.
    Tetos: CDB até 125% do CDI, 17,5% a.a. ou IPCA + 9%; LCI e LCA até 110% do CDI, 14,5% a.a. ou IPCA + 7,5%.
  - Plataformas de private banking ficam de fora (aplicação mínima alta).
  Saída: <saida>\ofertas.json e, com -Html, o bloco OFD dentro do index.html.
  Uso: powershell -File scripts\openfinance-ofertas.ps1 -Bruto <arquivo> -Saida <pasta> -Html index.html
#>
param(
  [string]$Bruto = (Join-Path $PSScriptRoot '..\dados\openfinance-bruto.json'),
  [string]$Saida = (Join-Path $PSScriptRoot '..\dados'),
  [string]$Html = '',   # se informado, grava as ofertas no index.html (entre /*OFD-INICIO*/ e /*OFD-FIM*/)
  [hashtable]$Limite = @{ CDB = 50; LCI = 20; LCA = 20 },
  [int]$MinPlataformas = 4   # REGRA DO SITE: título só entra com 4 ou mais distribuidores (ver docs/ROBO-TAXAS.md)
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$inv = [Globalization.CultureInfo]::InvariantCulture

# CDI e IPCA 12 meses do Banco Central, só para ordenar indexadores diferentes na mesma régua.
function Ultimo-SGS($serie, $padrao) {
  try { $j = Invoke-RestMethod "https://api.bcb.gov.br/dados/serie/bcdata.sgs.$serie/dados/ultimos/5?formato=json" -TimeoutSec 20; return [double]::Parse($j[-1].valor, $inv) } catch { return $padrao }
}
$cdiDia = Ultimo-SGS 12 0.0517   # CDI diário (% ao dia)
$cdi = [Math]::Round(([Math]::Pow(1 + $cdiDia / 100, 252) - 1) * 100, 2)
$ipca = Ultimo-SGS 13522 4.63

$b = [IO.File]::ReadAllText($Bruto, [Text.Encoding]::UTF8) | ConvertFrom-Json

$NOMES = @{
  'xp' = 'XP'; 'rico' = 'Rico'; 'clear' = 'Clear'; 'montebravo' = 'Monte Bravo'; 'azimut' = 'Azimut'; 'whg' = 'WHG'
  'itau' = 'Itaú'; 'itaú' = 'Itaú'; 'itaú unibanco s.a.' = 'Itaú'; 'itau unibanco s.a.' = 'Itaú'; 'itaú unibanco s.a' = 'Itaú'; 'itau unibanco s a' = 'Itaú'; 'itau unibanco s.a' = 'Itaú'; 'íon' = 'Íon (Itaú)'
  'banco safra s/a' = 'Safra'; 'pagseguro internet instituição de pagamento s.a' = 'PagBank'; 'picpay servicos s.a' = 'PicPay'
  'mercado pago' = 'Mercado Pago'; 'banco bradesco' = 'Bradesco'; 'banco do brasil s/a' = 'Banco do Brasil'; 'stone pagamentos s.a.' = 'Stone'
  'banco bmg sa' = 'BMG'; 'banco bv' = 'BV'; 'banco digital next' = 'next'; 'caixa' = 'Caixa'; 'citi' = 'Citi'; 'sisprime' = 'Sisprime'
  'banco do nordeste do brasil s.a.' = 'Banco do Nordeste'; 'banco santander' = 'Santander'; 'inter dtvm' = 'Inter'; 'btg banking' = 'BTG'; 'btg investimentos' = 'BTG'
  'ágora investimentos' = 'Ágora'; 'nubank' = 'Nubank'; 'neon' = 'Neon'; 'sicoob' = 'Sicoob'; 'sicredi' = 'Sicredi'; 'unicred' = 'Unicred'; 'banrisul' = 'Banrisul'
  'banco mercantil' = 'Mercantil'; 'banco digio' = 'Digio'; 'uber conta by digio' = 'Digio'; 'infinitepay' = 'InfinitePay'
}
$TETO = @{
  CDB = @{ CDI = @(60, 125); PRE = @(5, 17.5); IPCA = @(0.5, 9) }
  LCI = @{ CDI = @(60, 110); PRE = @(5, 14.5); IPCA = @(0.5, 7.5) }
  LCA = @{ CDI = @(60, 110); PRE = @(5, 14.5); IPCA = @(0.5, 7.5) }
}
$EMISSOR = @{
  'Pine - Banco Pine' = 'Banco Pine'; 'Bancoseguro' = 'BancoSeguro (PagBank)'; 'Safrabm' = 'Banco Safra'
  'BRB Bco de Brasilia' = 'BRB'; 'Neon Financeira' = 'Neon'
  'Stone Sociedade de Crédito, Financiamento e Investimento' = 'Stone'; 'Mercado Crédito Scfi (Mercado Livre)' = 'Mercado Crédito (Mercado Livre)'
}
$FORA = 'private|organiza'   # private banking (aplicação mínima alta) e marcas genéricas
# Emissores em liquidação pelo Banco Central (alguns distribuidores ainda publicam taxas antigas): nunca entram.
# Conferir de tempos em tempos em https://www.bcb.gov.br/estabilidadefinanceira/regimesespeciais
$BLOQUEADOS = 'master|will financeira|will bank|letsbank'

function Nome-Plataforma([string]$s) {
  $k = ("" + $s).Trim().ToLower(); if ($NOMES.ContainsKey($k)) { return $NOMES[$k] }
  return (Get-Culture).TextInfo.ToTitleCase($k)
}
function Nome-Emissor([string]$s) {
  $t = ("" + $s).Trim() -replace '\s+', ' '
  $t = $t -replace '(?i)[\s,]+(s[\./]?a\.?|s/a|ltda\.?|sociedade anonima|s\.a\.?)$', ''
  $t = $t -replace '(?i)[\s,]+(s[\./]?a\.?|s/a)$', ''
  $t = (Get-Culture).TextInfo.ToTitleCase($t.ToLower())
  $t = $t -replace '\bDe\b', 'de' -replace '\bDo\b', 'do' -replace '\bDa\b', 'da' -replace '\bE\b', 'e' -replace '\bBtg\b', 'BTG' -replace '\bBmg\b', 'BMG' -replace '\bBv\b', 'BV' -replace '\bBs2\b', 'BS2' -replace '\bAbc\b', 'ABC' -replace '\bBrb\b', 'BRB' -replace '\bXp\b', 'XP' -replace '\bC6\b', 'C6' -replace '\bBnp\b', 'BNP' -replace '\bCcb\b', 'CCB' -replace '\bBri\b', 'BRI' -replace '\bNbc\b', 'NBC'
  $t = $t.Trim() -replace '^(.+?) - (Banco .+)$', '$2' -replace '^Bco ', 'Banco '
  if ($EMISSOR.ContainsKey($t)) { return $EMISSOR[$t] }
  $t = $t -replace '(?i)\s+(S/A|S\.A\.?|SA)\b.*$', '' -replace '(?i)\s+Ltda\b.*$', '' -replace '(?i)\s+(Credito|Crédito)\s+(Financiamento|e)\b.*$', '' -replace '\s+-\s*$', ''
  $t = $t -replace '^Banco Santander \(Brasil\)$', 'Santander' -replace '^Pagbank$', 'PagBank' -replace '^Neon Financeira$', 'Neon' -replace '^Banco de Brasilia$', 'BRB'
  $t = $t -replace '\bBdmg\b', 'BDMG' -replace '\bRpw\b', 'RPW' -replace '\bXcmg\b', 'XCMG' -replace '\bABC-Brasil\b', 'ABC Brasil' -replace '^Br Partners', 'BR Partners'
  $t = $t -replace '^Nu Pagamentos$', 'Nu Pagamentos (Nubank)' -replace '^Cloudwalk$', 'CloudWalk (InfinitePay)' -replace '^Banco Bari de .*$', 'Banco Bari' -replace '^Confed .*Unicred.*$', 'Unicred do Brasil' -replace '\s+Cfi$', '' -replace 'Economica', 'Econômica' -replace '\bTriangulo\b', 'Triângulo' -replace '\bTopazio\b', 'Topázio'
  return $t.Trim()
}
# faixa de prazo do Open Finance -> [faixa mostrada, prazo usado na simulação, dias]
$PRAZO = @{ '1_360' = @('até 1 ano', '1 ano', 365); '361_1080' = @('1 a 3 anos', '2 anos', 730); '1081+' = @('acima de 3 anos', '3 anos', 1095) }

$titulos = @{}
foreach ($x in $b.linhas) {
  if ($x.publico -ne 'PESSOA_NATURAL') { continue }
  if ($x.tipo -notin 'CDB', 'LCI', 'LCA') { continue }
  $idx = switch ($x.indexador) { 'CDI' { 'CDI' } 'DI' { 'CDI' } 'PRE_FIXADO' { 'PRE' } 'IPCA' { 'IPCA' } default { $null } }
  if (-not $idx) { continue }
  if (-not $PRAZO.ContainsKey("" + $x.prazo)) { continue }
  if ($x.resgate -ne 'DATA_VENCIMENTO') { continue }   # só resgate no vencimento: liquidez diária é outro produto
  if (("" + $x.plataforma) -match $FORA) { continue }
  if (("" + $x.emissor) -match $BLOQUEADOS) { continue }
  # taxa mais praticada
  $f = @($x.faixas | Where-Object { $_.v -gt 0 -and $_.p -gt 0 } | Sort-Object { $_.p } -Descending)
  $v = if ($f.Count) { $f[0].v } elseif ($x.max -gt 0) { $x.max } else { 0 }
  if ($v -le 0) { continue }
  # as instituições informam em fração (1,025 = 102,5% do CDI; 0,145 = 14,5% a.a.); algumas já em %
  if ($idx -eq 'CDI') { if ($v -lt 5) { $v = $v * 100 } } elseif ($v -lt 1) { $v = $v * 100 }
  $lim = ($TETO[[string]$x.tipo])[[string]$idx]
  if ($v -lt $lim[0] -or $v -gt $lim[1]) { continue }
  $v = [Math]::Round($v, 2)
  $pl = Nome-Plataforma $x.plataforma
  $em = Nome-Emissor $x.emissor
  $chave = "{0}|{1}|{2}|{3}" -f $x.tipo, $x.emissorCnpj, $idx, $x.prazo
  if (-not $titulos.ContainsKey($chave)) { $titulos[$chave] = @{ tipo = $x.tipo; em = $em; cnpj = $x.emissorCnpj; idx = $idx; prazo = "" + $x.prazo; taxas = @{} } }
  $t = $titulos[$chave]
  if (-not $t.taxas.ContainsKey($pl)) { $t.taxas[$pl] = New-Object System.Collections.ArrayList }
  [void]$t.taxas[$pl].Add($v)
}
# Uma plataforma pode publicar vários produtos do mesmo título (campanhas, valores mínimos diferentes): fica a mediana deles.
foreach ($t in $titulos.Values) { foreach ($p in @($t.taxas.Keys)) { $l = @($t.taxas[$p] | Sort-Object); $t.taxas[$p] = $l[[int][Math]::Floor($l.Count / 2)] } }
# Valor muito longe dos outros distribuidores do mesmo título (provável erro de cadastro, ex.: IPCA + 1% contra IPCA + 8%) sai.
foreach ($t in $titulos.Values) {
  if ($t.taxas.Count -lt 3) { continue }
  $vs = @($t.taxas.Values | Sort-Object); $med = $vs[[int][Math]::Floor($vs.Count / 2)]
  $tol = @{ CDI = 20; PRE = 3; IPCA = 2.5 }[$t.idx]
  foreach ($p in @($t.taxas.Keys)) { if ([Math]::Abs($t.taxas[$p] - $med) -gt $tol) { $t.taxas.Remove($p) } }
}

function Anual($idx, $v) { switch ($idx) { 'CDI' { $cdi * $v / 100 } 'PRE' { $v } 'IPCA' { ((1 + $ipca / 100) * (1 + $v / 100) - 1) * 100 } } }
$sel = foreach ($tipo in $Limite.Keys) {
  $titulos.Values | Where-Object { $_.tipo -eq $tipo -and $_.taxas.Count -ge $MinPlataformas } |
    ForEach-Object { $_.melhor = ($_.taxas.Values | Measure-Object -Maximum).Maximum; $_.anual = Anual $_.idx $_.melhor; $_ } |
    Sort-Object { $_.anual } -Descending | Select-Object -First $Limite[$tipo]
}
$sel = @($sel | Sort-Object { @{ CDB = 0; LCI = 1; LCA = 2 }[$_.tipo] }, { - $_.anual })

# plataformas: as que aparecem na seleção, das que têm mais títulos para as que têm menos
$cont = @{}; foreach ($t in $sel) { foreach ($p in $t.taxas.Keys) { $cont[$p] = 1 + [int]$cont[$p] } }
$P = @($cont.GetEnumerator() | Sort-Object @{ e = { $_.Value }; Descending = $true }, @{ e = { $_.Key } } | ForEach-Object { $_.Key })

$agora = [DateTime]::Parse($b.coletado, $inv, [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime().AddHours(-3)
$quando = $agora.ToString('dd/MM/yyyy \à\s HH:mm', $inv)
$usados = @{}
$OF = foreach ($t in $sel) {
  $slug = ($t.em.ToLower() -replace '[áàâã]', 'a' -replace '[éê]', 'e' -replace 'í', 'i' -replace '[óôõ]', 'o' -replace 'ú', 'u' -replace 'ç', 'c' -replace '[^a-z0-9]+', '-').Trim('-')
  $id = "of-{0}-{1}-{2}-{3}" -f $t.tipo.ToLower(), $slug, $t.idx.ToLower(), $PRAZO[$t.prazo][2]
  while ($usados.ContainsKey($id)) { $id += 'x' } ; $usados[$id] = 1
  [ordered]@{ id = $id; tipo = $t.tipo; em = ($t.em + @{ CDI = ''; PRE = ' · prefixado'; IPCA = ' · IPCA' }[$t.idx]); venc = $PRAZO[$t.prazo][1]; tag = $PRAZO[$t.prazo][0]; dias = $PRAZO[$t.prazo][2]; idx = $t.idx; r = @($P | ForEach-Object { if ($t.taxas.ContainsKey($_)) { $t.taxas[$_] } else { $null } }) }
}
$res = [ordered]@{
  fonte = 'Open Finance Brasil (dados abertos de investimentos: bank-fixed-incomes)'
  coletado = $b.coletado; quando = $quando; enderecos = $b.enderecos; falhas = @($b.falhas).Count
  cdi = $cdi; ipca = $ipca; P = $P; OF = @($OF)
}
$json = $res | ConvertTo-Json -Depth 6 -Compress
New-Item -ItemType Directory -Force $Saida | Out-Null
$utf8 = New-Object Text.UTF8Encoding($false)
[IO.File]::WriteAllText((Join-Path $Saida 'ofertas.json'), $json, $utf8)
if ($Html) {
  $h = [IO.File]::ReadAllText($Html, [Text.Encoding]::UTF8)
  $ini = $h.IndexOf('/*OFD-INICIO*/'); $fim = $h.IndexOf('/*OFD-FIM*/')
  if ($ini -lt 0 -or $fim -lt $ini) { throw "Marcadores /*OFD-INICIO*/ e /*OFD-FIM*/ não encontrados em $Html" }
  if (@($OF).Count -lt 15) { throw "Poucas ofertas (" + @($OF).Count + "): index.html não foi alterado." }
  $h = $h.Substring(0, $ini) + '/*OFD-INICIO*/const OFD=' + ($json -replace '</', '<\/') + ';' + $h.Substring($fim)
  [IO.File]::WriteAllText($Html, $h, $utf8)
  Write-Host "index.html atualizado."
}
$em = @($sel | Group-Object { $_.tipo } | ForEach-Object { "$($_.Name): $(@($_.Group | ForEach-Object { $_.em } | Sort-Object -Unique).Count) emissores" }) -join ", "
Write-Host "Emissores com $MinPlataformas+ plataformas -> $em (meta: 10 por produto)"
Write-Host ("{0} títulos ({1}), {2} plataformas, coletado em {3}" -f @($OF).Count, (($sel | Group-Object tipo | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', '), $P.Count, $quando)
