<#
  Publica uma nova versão do Emissor3D.

  Antes: compile em Release no Delphi (com a versão já alterada no projeto).
  Uso:
    .\instalador\publicar.ps1 -Versao 2.3 -Novidades "Relatório de vendas", "Correções na calculadora"
  Depois: git add, commit e push. Em 1-2 minutos o site e o aviso de atualização estão no ar.
#>
param(
  [Parameter(Mandatory = $true)][string]$Versao,
  [string[]]$Novidades = @()
)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$exe = Join-Path $raiz 'src\Win32\Release\uProjectEmissor3D.exe'
$docs = Join-Path $raiz 'docs'
$utf8 = New-Object System.Text.UTF8Encoding $false

if ($Versao -notmatch '^\d+\.\d+(\.\d+)?$') { throw "Versão inválida: $Versao (use 2.3 ou 2.3.1)" }
if (-not (Test-Path $exe)) { throw "Executável Release não encontrado: $exe. Compile em Release no Delphi." }

# A versão do .exe precisa bater, senão o app nunca para de pedir atualização
$partes = @($Versao.Split('.')) + @('0', '0', '0')
$esperada = ($partes[0..3]) -join '.'
$atual = (Get-Item $exe).VersionInfo.FileVersion
if ($atual -ne $esperada) {
  throw "O executável está na versão $atual, mas você pediu $Versao. Ajuste a versão no Delphi (Project > Options > Version Info) e compile de novo."
}

# Localiza o compilador do Inno Setup
$iscc = $null
$chaves = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
foreach ($k in Get-ItemProperty $chaves -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Inno Setup*' }) {
  $c = Join-Path $k.InstallLocation 'ISCC.exe'
  if (Test-Path $c) { $iscc = $c; break }
}
if (-not $iscc) { throw 'Inno Setup 6 não encontrado. Instale em https://jrsoftware.org/isdl.php' }

Write-Host "Gerando instalador $Versao..." -ForegroundColor Cyan
& $iscc /Q "/DAppVersao=$Versao" (Join-Path $PSScriptRoot 'Emissor3D.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC falhou ($LASTEXITCODE)" }

$nome = "Emissor3D-Setup-$Versao.exe"
$setup = Join-Path $raiz "saida\$nome"
$pastaDownload = Join-Path $docs 'download'
New-Item -ItemType Directory -Force $pastaDownload | Out-Null
# Mantém só a versão atual no site
Get-ChildItem $pastaDownload -File | Where-Object { $_.Name -ne $nome } | Remove-Item
Copy-Item $setup (Join-Path $pastaDownload $nome) -Force

$hash = (Get-FileHash $setup -Algorithm SHA256).Hash
$tamanho = (Get-Item $setup).Length
$ptbr = [Globalization.CultureInfo]::GetCultureInfo('pt-BR')
$tamanhoTxt = ($tamanho / 1MB).ToString('0.0', $ptbr) + ' MB'

$info = [ordered]@{
  versao    = $Versao
  data      = (Get-Date -Format 'yyyy-MM-dd')
  url       = "https://claytonmi.github.io/Emissor3D/download/$nome"
  sha256    = $hash.ToLower()
  tamanho   = $tamanho
  novidades = @($Novidades)
}
[IO.File]::WriteAllText((Join-Path $docs 'versao.json'), ($info | ConvertTo-Json -Depth 3), $utf8)

# Atualiza versão, link, tamanho e hash no site
$index = Join-Path $docs 'index.html'
$html = [IO.File]::ReadAllText($index, $utf8)
$html = [regex]::Replace($html, 'download/Emissor3D-Setup-[0-9.]+\.exe', "download/$nome")
$html = [regex]::Replace($html, '(<(span|code) data-campo="versao">)[^<]*(</\2>)', "`${1}$Versao`${3}")
$html = [regex]::Replace($html, '(<(span|code) data-campo="tamanho">)[^<]*(</\2>)', "`${1}$tamanhoTxt`${3}")
$html = [regex]::Replace($html, '(<(span|code) data-campo="sha256">)[^<]*(</\2>)', "`${1}$hash`${3}")
[IO.File]::WriteAllText($index, $html, $utf8)

Write-Host ''
Write-Host "Pronto: $nome ($tamanhoTxt)" -ForegroundColor Green
Write-Host "SHA-256: $hash"
Write-Host "Agora: git add -A; git commit -m `"Versão $Versao`"; git push"
