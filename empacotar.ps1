# Gera os pacotes instaláveis do Playground (BeamNG.drive).
#   dist\playground_georg.zip                 -> versão atual (pasta mod\)
#   dist\reversao-0.4.0\playground_georg.zip   -> versão 0.4.0 para voltar atrás (pasta versoes\0.4.0\)
#   dist\Instalador-Playground\                -> instalador (.cmd + .ps1 + zip) e, se possível, .exe
# O nome do zip não muda entre versões (regra do repositório BeamNG): a atualização substitui a anterior.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$root = $PSScriptRoot
$dist = Join-Path $root 'dist'

function New-ModZip([string]$source, [string]$zipPath) {
  if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
  New-Item -ItemType Directory -Force -Path (Split-Path $zipPath) | Out-Null
  $src = (Resolve-Path $source).Path.TrimEnd('\')
  $fs = [IO.File]::Open($zipPath, 'CreateNew')
  $zip = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  try {
    Get-ChildItem -LiteralPath $src -Recurse -File | Sort-Object FullName | ForEach-Object {
      # Caminhos internos com '/' e sem a pasta raiz: lua/..., ui/... (o jogo monta o zip na raiz do VFS).
      $rel = $_.FullName.Substring($src.Length + 1).Replace('\', '/')
      [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
  } finally { $zip.Dispose(); $fs.Close() }
  # Conferência da raiz interna
  $check = [IO.Compression.ZipFile]::OpenRead($zipPath)
  try {
    $names = $check.Entries | ForEach-Object FullName
    if ($names | Where-Object { $_ -match '\\' }) { throw "Zip com barra invertida: $zipPath" }
    if (-not ($names -contains 'ui/modules/apps/PlaygroundGeorg/app.json')) { throw "Raiz interna errada em $zipPath" }
    if (-not ($names -contains 'lua/ge/extensions/playgroundGeorgLab.lua')) { throw "Extensão ausente em $zipPath" }
    $bad = $names | Where-Object { $_ -notmatch '^(lua|ui)/' }
    if ($bad) { throw "Arquivo fora de lua/ ou ui/: $($bad -join ', ')" }
    Write-Host ("  {0}: {1} arquivos, {2:N0} KB" -f (Split-Path $zipPath -Leaf), $names.Count, ((Get-Item $zipPath).Length / 1KB))
  } finally { $check.Dispose() }
}

Write-Host 'Empacotando...'
$version = (Get-Content (Join-Path $root 'mod\ui\modules\apps\PlaygroundGeorg\app.json') -Raw | ConvertFrom-Json).version
New-ModZip (Join-Path $root 'mod') (Join-Path $dist 'playground_georg.zip')
New-ModZip (Join-Path $root 'versoes\0.4.0') (Join-Path $dist 'reversao-0.4.0\playground_georg.zip')

# Instalador
$inst = Join-Path $dist 'Instalador-Playground'
if (Test-Path $inst) { Remove-Item $inst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $inst | Out-Null
Copy-Item (Join-Path $dist 'playground_georg.zip') $inst
New-Item -ItemType Directory -Force -Path (Join-Path $inst 'reversao-0.4.0') | Out-Null
Copy-Item (Join-Path $dist 'reversao-0.4.0\playground_georg.zip') (Join-Path $inst 'reversao-0.4.0')
foreach ($f in 'instalar.ps1', 'Instalar Playground.cmd', 'Desinstalar Playground.cmd', 'Voltar versao anterior.cmd', 'LEIA-ME.txt') {
  Copy-Item (Join-Path $root "instalador\$f") $inst
}
$exeOk = $false
$iexpress = Join-Path $env:WINDIR 'System32\iexpress.exe'
if (Test-Path $iexpress) {
  $exe = Join-Path $dist 'InstalarPlayground.exe'
  if (Test-Path $exe) { Remove-Item $exe -Force }
  $files = @('instalar.ps1', 'Instalar Playground.cmd', 'playground_georg.zip')
  $sed = @"
[Version]
Class=IEXPRESS
SEDVersion=3
[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=1
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=0
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=
DisplayLicense=
FinishMessage=
TargetName=$exe
FriendlyName=Playground: Física $version (BeamNG.drive)
AppLaunched=cmd /c "Instalar Playground.cmd"
PostInstallCmd=<None>
AdminQuietInstCmd=
UserQuietInstCmd=
SourceFiles=SourceFiles
[Strings]
FILE0="instalar.ps1"
FILE1="Instalar Playground.cmd"
FILE2="playground_georg.zip"
[SourceFiles]
SourceFiles0=$inst\
[SourceFiles0]
%FILE0%=
%FILE1%=
%FILE2%=
"@
  $sedPath = Join-Path $env:TEMP 'playground_georg.sed'
  [IO.File]::WriteAllText($sedPath, $sed, [Text.Encoding]::Default)
  $p = Start-Process $iexpress -ArgumentList '/N', '/Q', $sedPath -Wait -PassThru
  if (Test-Path $exe) { $exeOk = $true; Write-Host "  InstalarPlayground.exe: $([int]((Get-Item $exe).Length / 1KB)) KB" }
}
$zipName = Join-Path $dist "Playground-$version-instalador.zip"
if (Test-Path $zipName) { Remove-Item $zipName -Force }
[IO.Compression.ZipFile]::CreateFromDirectory($inst, $zipName)
Write-Host "Pronto: versão $version em $dist (exe: $exeOk)."
