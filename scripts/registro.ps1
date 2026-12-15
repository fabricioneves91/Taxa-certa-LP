# Fecha o registro de uma coleta em comprovantes/AAAA-MM-DD:
# copia o site como foi publicado e grava o SHA-256 de cada arquivo da pasta.
# Uso: powershell -File scripts\registro.ps1 -Dir "<pasta do projeto>" [-Data 2026-12-15]
param([Parameter(Mandatory=$true)][string]$Dir,[string]$Data=(Get-Date -Format 'yyyy-MM-dd'))
$ErrorActionPreference='Stop'
$pasta=Join-Path $Dir "comprovantes\$Data"
New-Item -ItemType Directory -Force $pasta | Out-Null
Copy-Item (Join-Path $Dir 'index.html') (Join-Path $pasta 'site-publicado.html') -Force
$linhas=@(
 "Manifesto do registro $Data",
 "Fechado em (UTC): $((Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss'))",
 "Algoritmo: SHA-256. Qualquer alteracao posterior em um arquivo muda o hash.",
 "O commit no GitHub que adicionou esta pasta registra data e autor de forma independente.",
 ""
)
Get-ChildItem $pasta -File -Recurse | Where-Object { $_.Name -ne 'MANIFESTO.txt' } | Sort-Object FullName | ForEach-Object {
  $rel=$_.FullName.Substring($pasta.Length+1).Replace('\','/')
  $h=(Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()
  $linhas+="$h  $rel"
}
$utf8=New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllLines((Join-Path $pasta 'MANIFESTO.txt'),$linhas,$utf8)
Write-Output "ok: $(($linhas.Count)-5) arquivos em comprovantes/$Data"
