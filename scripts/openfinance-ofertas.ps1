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
  [string]$Html = '',
  [string]$Yubb = '',   # opcional: yubb.json coletado no navegador (taxas publicadas pelas plataformas); somado ao Open Finance   # se informado, grava as ofertas no index.html (entre /*OFD-INICIO*/ e /*OFD-FIM*/)
  [hashtable]$Limite = @{ CDB = 50; LCI = 20; LCA = 20 },
  [int]$MinPlataformas = 3   # REGRA DO SITE (mudada pelo Fabricio em 18/12/2026): título só entra com 3 ou mais distribuidores (ver docs/ROBO-TAXAS.md)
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
# Chave do emissor, igual nas duas fontes (o Yubb não informa CNPJ)
$ALIAS = [ordered]@{
  'c6' = 'c6'; 'pine' = 'pine'; 'paulista' = 'paulista'; 'brb|brasilia' = 'brb'; 'pagbank|pagseguro' = 'pagbank'; 'banco ?seguro' = 'bancoseguro'
  'btg' = 'btg'; '\bxp\b' = 'xp'; '\binter\b' = 'inter'; 'original' = 'original'; 'bmg' = 'bmg'; 'bs2' = 'bs2'; 'daycoval' = 'daycoval'; '\babc\b' = 'abc'
  'sofisa' = 'sofisa'; 'agibank|agiplan' = 'agibank'; 'omni' = 'omni'; 'mercantil' = 'mercantil'; 'digimais' = 'digimais'; 'luso' = 'luso'; '\bbv\b|votorantim' = 'bv'
  'voiter|indusval' = 'voiter'; 'fibra' = 'fibra'; 'semear' = 'semear'; 'rodobens' = 'rodobens'; '\bpan\b' = 'pan'; 'bari' = 'bari'; 'neon' = 'neon'
  'nu pagamentos|nubank|nu financeira' = 'nubank'; 'mercado (livre|credito|pago)' = 'mercadolivre'; 'modal' = 'modal'; 'haitong' = 'haitong'
  'bdmg|desenvolvimento de minas' = 'bdmg'; 'santander' = 'santander'; 'safra' = 'safra'; 'caixa geral' = 'caixageral'; 'caixa economica|^caixa$' = 'caixa'
  'bradesco' = 'bradesco'; 'topazio' = 'topazio'; 'facta' = 'facta'; 'rendimento' = 'rendimento'; 'triangulo|tribanco' = 'tribanco'; 'parana banco' = 'paranabanco'
  'senff' = 'senff'; 'sicredi' = 'sicredi'; 'arbi' = 'arbi'; 'bbm' = 'bbm'; 'alfa' = 'alfa'; 'banco industrial|industrial do brasil' = 'industrial'; 'rci' = 'rci'; 'realize' = 'realize'
}
function Chave-Emissor([string]$s) {
  $k = ("" + $s).ToLower().Normalize([Text.NormalizationForm]::FormD) -replace '\p{Mn}', '' -replace '[^a-z0-9 ]', ' ' -replace '\s+', ' '
  foreach ($a in $ALIAS.Keys) { if ($k -match $a) { return $ALIAS[$a] } }
  return ($k -replace '^(banco|bco) ', '' -replace ' (s a|sa|ltda|cfi|scfi)( .*)?$', '').Trim()
}
$NOME_YUBB = @{ paulista = 'Banco Paulista'; pine = 'Banco Pine'; original = 'Banco Original'; inter = 'Banco Inter'; brb = 'BRB'; pagbank = 'PagBank'; c6 = 'Banco C6'; bmg = 'Banco BMG'; bs2 = 'Banco BS2'; daycoval = 'Banco Daycoval'; abc = 'Banco ABC Brasil'; sofisa = 'Banco Sofisa'; bv = 'Banco BV'; btg = 'Banco BTG Pactual'; xp = 'Banco XP'; mercadolivre = 'Mercado Crédito (Mercado Livre)'; nubank = 'Nu Pagamentos (Nubank)'; paranabanco = 'Paraná Banco'; luso = 'Banco Luso Brasileiro'; bari = 'Banco Bari'; omni = 'Omni Banco'; digimais = 'Banco Digimais'; realize = 'Realize Financeira'; mercantil = 'Banco Mercantil'; agibank = 'Agibank'; neon = 'Neon'; voiter = 'Banco Voiter'; bdmg = 'BDMG'; caruana = 'Caruana Financeira'; industrial = 'Banco Industrial do Brasil'; bbm = 'Banco BOCOM BBM' }
$PLAT_YUBB = @{ 'xp investimentos' = 'XP'; 'btg pactual' = 'BTG'; 'banco inter' = 'Inter'; 'nu invest' = 'Nu Invest'; 'órama' = 'Órama'; 'orama' = 'Órama'; 'ágora investimentos' = 'Ágora'; 'guide investimentos' = 'Guide'; 'nova futura investimentos' = 'Nova Futura'; 'pine online' = 'Pine Online'; 'rico' = 'Rico'; 'genial investimentos' = 'Genial'; 'warren' = 'Warren'; 'avenue' = 'Avenue'; 'c6 bank' = 'C6 Bank'; 'banco pan' = 'Pan'; 'mercado pago' = 'Mercado Pago'; 'pagbank' = 'PagBank' }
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
  $ckO = Chave-Emissor $x.emissor
  $em = if ($NOME_YUBB.ContainsKey($ckO)) { $NOME_YUBB[$ckO] } else { Nome-Emissor $x.emissor }
  $chave = "{0}|{1}|{2}|{3}" -f $x.tipo, (Chave-Emissor $x.emissor), $idx, $x.prazo
  if (-not $titulos.ContainsKey($chave)) { $titulos[$chave] = @{ tipo = $x.tipo; em = $em; idx = $idx; prazo = "" + $x.prazo; taxas = @{}; fontes = @{} } }
  $titulos[$chave].fontes['o'] = 1
  $t = $titulos[$chave]
  if (-not $t.taxas.ContainsKey($pl)) { $t.taxas[$pl] = New-Object System.Collections.ArrayList }
  [void]$t.taxas[$pl].Add($v)
}
# Yubb: taxa publicada hoje por cada plataforma (substitui o Open Finance quando a mesma plataforma aparece nas duas fontes)
$quandoY = ''
if ($Yubb) {
  $y = [IO.File]::ReadAllText($Yubb, [Text.Encoding]::UTF8) | ConvertFrom-Json
  $dia = [DateTime]::Parse($y.coletado, $inv, [Globalization.DateTimeStyles]::RoundtripKind).ToUniversalTime().AddHours(-3)
  $quandoY = $dia.ToString('dd/MM/yyyy \à\s HH:mm', $inv)
  $yt = @{}
  foreach ($r in $y.rows) {
    $tipo = ("" + $r[0]).ToUpper(); $emY = "" + $r[3]; $dist = ("" + $r[4]).Trim(); $vb = "" + $r[5]; $venc = "" + $r[6]; $min = "" + $r[7]
    if (-not $emY -or -not $dist -or -not $venc) { continue }
    if ($emY -match $BLOQUEADOS) { continue }
    if ($min) { $mv = [double]::Parse(($min -replace '\.', '' -replace ',', '.'), $inv); if ($mv -gt 50000) { continue } }
    $txt = $vb.Substring([Math]::Min($vb.Length, $emY.Length)).Trim()
    if ($txt -match '^([\d.,]+)%\s*CDI') { $idx = 'CDI'; $v = $matches[1] }
    elseif ($txt -match '^Prefixado\s*([\d.,]+)%') { $idx = 'PRE'; $v = $matches[1] }
    elseif ($txt -match '^IPCA\s*\+\s*([\d.,]+)%') { $idx = 'IPCA'; $v = $matches[1] }
    else { continue }
    $v = [double]::Parse(($v -replace ',', '.'), $inv)
    $lim = ($TETO[$tipo])[$idx]; if ($v -lt $lim[0] -or $v -gt $lim[1]) { continue }
    $dias = ([DateTime]::ParseExact($venc, 'dd/MM/yyyy', $inv) - $dia.Date).Days
    $pz = if ($dias -le 360) { '1_360' } elseif ($dias -le 1080) { '361_1080' } else { '1081+' }
    $ck = Chave-Emissor $emY
    $chave = "{0}|{1}|{2}|{3}" -f $tipo, $ck, $idx, $pz
    $nm = if ($NOME_YUBB.ContainsKey($ck)) { $NOME_YUBB[$ck] } else { $emY }
    if (-not $titulos.ContainsKey($chave)) { $titulos[$chave] = @{ tipo = $tipo; em = $nm; idx = $idx; prazo = $pz; taxas = @{}; fontes = @{} } }
    $pk = $dist.ToLower(); $pl = if ($PLAT_YUBB.ContainsKey($pk)) { $PLAT_YUBB[$pk] } else { Nome-Plataforma $dist }
    if (-not $yt.ContainsKey($chave)) { $yt[$chave] = @{} }
    if (-not $yt[$chave].ContainsKey($pl)) { $yt[$chave][$pl] = New-Object System.Collections.ArrayList }
    [void]$yt[$chave][$pl].Add([Math]::Round($v, 2))
  }
}
# Uma plataforma pode publicar vários produtos do mesmo título (campanhas, valores mínimos diferentes): fica a mediana deles.
foreach ($t in $titulos.Values) { foreach ($p in @($t.taxas.Keys)) { $l = @($t.taxas[$p] | Sort-Object); $t.taxas[$p] = $l[[int][Math]::Floor($l.Count / 2)] } }
if ($Yubb) { foreach ($c in $yt.Keys) { $t = $titulos[$c]; foreach ($p in $yt[$c].Keys) { $l = @($yt[$c][$p] | Sort-Object); $t.taxas[$p] = $l[[int][Math]::Floor($l.Count / 2)]; $t.fontes['y'] = 1 } } }
if ($env:TC_VER) { foreach ($c in ($titulos.Keys | Sort-Object)) { if ($c -match $env:TC_VER) { Write-Host ("VER " + $c + " -> " + (($titulos[$c].taxas.GetEnumerator() | ForEach-Object { $_.Key + "=" + $_.Value }) -join " ")) } } }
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
    Sort-Object { $_.anual } -Descending |
    # Variedade: primeiro o maior título de cada emissor, depois o 2º de cada um, e assim por diante (a vitrine não fica só com um banco)
    ForEach-Object -Begin { $n = @{} } -Process { $n[$_.em] = 1 + [int]$n[$_.em]; $_.rodada = $n[$_.em]; $_ } |
    Sort-Object { $_.rodada }, { - $_.anual } | Select-Object -First $Limite[$tipo]
}
$sel = @($sel | Sort-Object { @{ CDB = 0; LCI = 1; LCA = 2 }[$_.tipo] }, { $_.rodada }, { - $_.anual })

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
  [ordered]@{ id = $id; tipo = $t.tipo; em = ($t.em + @{ CDI = ''; PRE = ' · prefixado'; IPCA = ' · IPCA' }[$t.idx]); venc = $PRAZO[$t.prazo][1]; tag = $PRAZO[$t.prazo][0]; dias = $PRAZO[$t.prazo][2]; idx = $t.idx; f = (@($t.fontes.Keys | Sort-Object -Descending) -join ''); r = @($P | ForEach-Object { if ($t.taxas.ContainsKey($_)) { $t.taxas[$_] } else { $null } }) }
}
$res = [ordered]@{
  fonte = 'Open Finance Brasil (dados abertos de investimentos: bank-fixed-incomes)'
  coletado = $b.coletado; quando = $quando; quandoY = $quandoY; enderecos = $b.enderecos; falhas = @($b.falhas).Count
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
