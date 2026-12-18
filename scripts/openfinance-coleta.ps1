<#
  Taxa Certa: coleta as taxas de renda fixa dos DADOS ABERTOS do Open Finance Brasil (sem login, custo zero).
  1. Lê o diretório oficial de participantes e acha quem publica
     opendata-investments/bank-fixed-incomes (CDB, RDB, LCI, LCA) e credit-fixed-incomes (CRI, CRA, debêntures).
     (CRI e CRA: o Open Finance só publica tarifas, não a taxa do título; por isso ficam de fora daqui.)
  2. Baixa todas as páginas de cada instituição.
  3. Guarda tudo, já normalizado, em <saida>\openfinance-bruto.json (uma linha por produto publicado).
  Uso: powershell -File scripts\openfinance-coleta.ps1 -Saida <pasta>
  Funciona no Windows PowerShell 5.1 e no PowerShell 7 (pwsh), inclusive no GitHub Actions.
#>
param([string]$Saida = (Join-Path $PSScriptRoot '..\dados'))
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
New-Item -ItemType Directory -Force $Saida | Out-Null

function Num($s) {
  $t = ("" + $s).Trim() -replace ",", "." -replace "[^0-9.eE+-]", ""
  $v = 0.0
  if ($t -and [double]::TryParse($t, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)) { return $v }
  return 0.0
}

function Get-Json([string]$url) {
  for ($t = 1; $t -le 3; $t++) {
    try {
      $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 40 -Headers @{ Accept = 'application/json' }
      # força UTF-8 (algumas instituições não mandam charset)
      $txt = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
      return $txt | ConvertFrom-Json
    } catch { if ($t -eq 3) { throw } ; Start-Sleep -Seconds (2 * $t) }
  }
}

Write-Host 'Lendo o diretório do Open Finance…'
$part = Get-Json 'https://data.directory.openbankingbrasil.org.br/participants'
$alvos = foreach ($o in $part) { foreach ($a in $o.AuthorisationServers) { foreach ($r in $a.ApiResources) {
  if ($r.ApiFamilyType -eq 'opendata-investments_bank-fixed-incomes') {
    foreach ($e in $r.ApiDiscoveryEndpoints) { [pscustomobject]@{ fam = ($r.ApiFamilyType -replace 'opendata-investments_', ''); marca = $a.CustomerFriendlyName; url = $e.ApiEndpoint } } } } } }
$alvos = $alvos | Sort-Object url -Unique
Write-Host ("{0} endereços" -f @($alvos).Count)

$linhas = New-Object System.Collections.Generic.List[object]
$falhas = @()
foreach ($a in $alvos) {
  $url = $a.url + '?page=1&page-size=1000'; $pag = 0
  try {
    while ($url -and $pag -lt 40) {
      $pag++
      $j = Get-Json $url
      foreach ($x in @($j.data)) {
        $idx = $x.index; if (-not $idx) { $idx = $x.indexer }
        $ir = $idx.issueRemunerationRate; if (-not $ir) { $ir = $idx.remunerationRate }
        $faixas = @($ir.prices | ForEach-Object { @{ f = $_.interval; v = (Num $_.value); p = (Num $_.operationRate) } })
        $cond = $x.investmentConditions
        $linhas.Add([pscustomobject]@{
          fam = $a.fam
          plataforma = $x.participant.brand
          plataformaCnpj = $x.participant.cnpjNumber
          emissor = $x.issuerInstitutionName
          emissorCnpj = $x.issuerInstitutionCnpjNumber
          tipo = $x.investmentType
          indexador = $idx.indexer
          min = (Num $ir.minimum)
          max = (Num $ir.maximum)
          faixas = $faixas
          aplicacaoMin = $cond.minimumAmount
          resgate = $cond.redemptionTerm
          prazo = $cond.expirationPeriod
          publico = $x.targetAudience
        })
      }
      $prox = $j.links.next
      if ($prox -and $prox -ne $url) { $url = $prox } else { $url = $null }
    }
  } catch { $falhas += ("{0} ({1}): {2}" -f $a.marca, $a.url, $_.Exception.Message) }
}
$res = [pscustomobject]@{ coletado = (Get-Date).ToUniversalTime().ToString('o'); enderecos = @($alvos).Count; falhas = $falhas; linhas = $linhas }
$res | ConvertTo-Json -Depth 6 -Compress | Out-File (Join-Path $Saida 'openfinance-bruto.json') -Encoding utf8
Write-Host ("{0} produtos, {1} falhas" -f $linhas.Count, $falhas.Count)
