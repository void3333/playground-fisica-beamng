param([ValidateSet('instalar', 'desinstalar', 'voltar')][string]$Acao = 'instalar', [switch]$Silencioso)
# Instalador do Playground: Física para BeamNG.drive (não precisa de administrador).
# - Encontra a pasta de usuário do BeamNG (%LOCALAPPDATA%\BeamNG\BeamNG.drive\current).
# - Guarda a versão anterior em ...\BeamNG.drive\playground_georg_backups\<data> (fora de mods, para não carregar duas cópias).
# - Garante uma única cópia ativa: playground_georg.zip em mods\.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
# Mensagens em pt / en / es, pelo idioma do Windows.
$ui = (Get-UICulture).Name.ToLower()
$lang = if ($ui.StartsWith('pt')) { 'pt' } elseif ($ui.StartsWith('es')) { 'es' } else { 'en' }
$M = @{
  pt = @{ title = '  PLAYGROUND: FÍSICA  —  instalador para BeamNG.drive'; nouser = 'Não encontrei a pasta de usuário do BeamNG em {0}. Abra o jogo uma vez e tente de novo.'; mods = 'Pasta de mods: {0}'; open = 'Aviso: o BeamNG está aberto. Depois de instalar, reinicie o jogo para garantir que só a nova versão esteja ativa.'; unp = 'Há uma cópia descompactada (de desenvolvimento) em mods\unpacked\playground_georg.'; unpask = 'Mover essa cópia para o backup, para ficar só uma cópia ativa?'; two = 'Atenção: com duas cópias ativas o jogo pode carregar a versão errada.'; saved = 'Versão anterior guardada em: {0}'; dbopen1 = 'O jogo está aberto e ainda lembra de uma cópia descompactada antiga do Playground.'; dbopen2 = 'Feche o BeamNG.drive e rode o instalador de novo (senão o jogo apaga o zip novo).'; dbfix = 'Registro antigo da cópia descompactada removido de mods\db.json (backup guardado).'; closeun = 'Feche o BeamNG.drive antes de desinstalar ou voltar de versão.'; enter = 'Pressione Enter para fechar'; nozip = 'playground_georg.zip não está ao lado do instalador.'; closeup = 'Para ATUALIZAR, feche o BeamNG.drive primeiro e rode o instalador de novo.'; bad = 'A cópia não conferiu. Tente de novo.'; ok = 'Instalado com sucesso!'; how = 'No jogo: Modo livre → Esc → Aplicativos de interface → Editar → Adicionar → "Playground: Física". Idioma do painel: 🌐 na tela inicial.'; un = 'Playground removido de mods (o backup ficou guardado). Reinicie o jogo.'; rest = 'Restaurando o backup de {0}.'; restold = 'Nenhum backup encontrado; instalando a versão 0.4.0 incluída.'; none = 'Não há versão anterior para restaurar.'; back = 'Versão anterior restaurada. Reinicie o jogo.'; yn = '[S/n]' }
  en = @{ title = '  PLAYGROUND: FÍSICA  —  installer for BeamNG.drive'; nouser = 'Could not find the BeamNG user folder in {0}. Open the game once and try again.'; mods = 'Mods folder: {0}'; open = 'Note: BeamNG is open. After installing, restart the game so only the new version is active.'; unp = 'There is an unpacked (development) copy in mods\unpacked\playground_georg.'; unpask = 'Move that copy to the backup so only one copy is active?'; two = 'Warning: with two active copies the game may load the wrong version.'; saved = 'Previous version saved in: {0}'; dbopen1 = 'The game is open and still remembers an old unpacked copy of Playground.'; dbopen2 = 'Close BeamNG.drive and run the installer again (otherwise the game deletes the new zip).'; dbfix = 'Removed the old unpacked-copy entry from mods\db.json (backup kept).'; closeun = 'Close BeamNG.drive before uninstalling or rolling back.'; enter = 'Press Enter to close'; nozip = 'playground_georg.zip is not next to the installer.'; closeup = 'To UPDATE, close BeamNG.drive first and run the installer again.'; bad = 'The copy did not verify. Try again.'; ok = 'Installed successfully!'; how = 'In game: Free Roam → Esc → UI Apps → Edit → Add → "Playground: Física". Panel language: 🌐 on the home screen.'; un = 'Playground removed from mods (backup kept). Restart the game.'; rest = 'Restoring the backup from {0}.'; restold = 'No backup found; installing the included version 0.4.0.'; none = 'There is no previous version to restore.'; back = 'Previous version restored. Restart the game.'; yn = '[Y/n]' }
  es = @{ title = '  PLAYGROUND: FÍSICA  —  instalador para BeamNG.drive'; nouser = 'No encontré la carpeta de usuario de BeamNG en {0}. Abre el juego una vez e inténtalo otra vez.'; mods = 'Carpeta de mods: {0}'; open = 'Aviso: BeamNG está abierto. Después de instalar, reinicia el juego para que solo la versión nueva esté activa.'; unp = 'Hay una copia descomprimida (de desarrollo) en mods\unpacked\playground_georg.'; unpask = '¿Mover esa copia al respaldo para dejar una sola copia activa?'; two = 'Atención: con dos copias activas el juego puede cargar la versión equivocada.'; saved = 'Versión anterior guardada en: {0}'; dbopen1 = 'El juego está abierto y todavía recuerda una copia descomprimida antigua de Playground.'; dbopen2 = 'Cierra BeamNG.drive y ejecuta el instalador otra vez (si no, el juego borra el zip nuevo).'; dbfix = 'Se quitó el registro antiguo de la copia descomprimida de mods\db.json (respaldo guardado).'; closeun = 'Cierra BeamNG.drive antes de desinstalar o volver de versión.'; enter = 'Pulsa Enter para cerrar'; nozip = 'playground_georg.zip no está junto al instalador.'; closeup = 'Para ACTUALIZAR, cierra BeamNG.drive primero y ejecuta el instalador otra vez.'; bad = 'La copia no coincidió. Inténtalo otra vez.'; ok = '¡Instalado con éxito!'; how = 'En el juego: Modo libre → Esc → Aplicaciones de interfaz → Editar → Agregar → "Playground: Física". Idioma del panel: 🌐 en la pantalla de inicio.'; un = 'Playground quitado de mods (el respaldo quedó guardado). Reinicia el juego.'; rest = 'Restaurando el respaldo de {0}.'; restold = 'No hay respaldo; instalando la versión 0.4.0 incluida.'; none = 'No hay versión anterior para restaurar.'; back = 'Versión anterior restaurada. Reinicia el juego.'; yn = '[S/n]' }
}[$lang]
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Ask($q) { if ($Silencioso) { return $true }; $r = Read-Host "$q $($M.yn)"; return ($r -eq '' -or $r -match '^[sSyY]') }

Say ''; Say $M.title 'Yellow'; Say ''
$base = Join-Path $env:LOCALAPPDATA 'BeamNG\BeamNG.drive'
$user = Join-Path $base 'current'
if (-not (Test-Path $user)) {
  # Instalações antigas usam uma pasta por versão (ex.: 0.32); pega a mais recente.
  $cand = Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d+\.\d+' } | Sort-Object { [version]($_.Name -replace '[^\d.]', '') } -Descending | Select-Object -First 1
  if ($cand) { $user = $cand.FullName }
}
if (-not (Test-Path $user)) { Say ($M.nouser -f $base) 'Red'; exit 2 }
$mods = Join-Path $user 'mods'
New-Item -ItemType Directory -Force -Path $mods | Out-Null
$zipDest = Join-Path $mods 'playground_georg.zip'
$unpacked = Join-Path $mods 'unpacked\playground_georg'
$backups = Join-Path $base 'playground_georg_backups'
Say ($M.mods -f $mods)
if (Get-Process -Name 'BeamNG.drive*' -ErrorAction SilentlyContinue) { Say $M.open 'Yellow' }

function Backup-Current {
  $stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
  $dest = Join-Path $backups $stamp
  $moved = $false
  if (Test-Path $zipDest) { New-Item -ItemType Directory -Force -Path $dest | Out-Null; Move-Item $zipDest (Join-Path $dest 'playground_georg.zip'); $moved = $true }
  if (Test-Path $unpacked) {
    Say $M.unp 'Yellow'
    if (Ask $M.unpask) {
      New-Item -ItemType Directory -Force -Path $dest | Out-Null
      Move-Item $unpacked (Join-Path $dest 'unpacked_playground_georg'); $moved = $true
    } else { Say $M.two 'Red' }
  }
  if ($moved) { Say ($M.saved -f $dest) 'Cyan' }
}

# O BeamNG lembra quando o mod foi descompactado (mods\db.json). Com o jogo aberto, ele APAGA um zip novo com o
# mesmo nome ("You have a unpacked version... Need to be Packed before update"). Com o jogo fechado, limpamos só
# esse registro órfão (com backup do db.json) para o zip ser aceito na próxima abertura.
function Fix-ModDb {
  $db = Join-Path $mods 'db.json'
  if (-not (Test-Path $db)) { return $true }
  $raw = Get-Content $db -Raw -Encoding UTF8
  $json = $raw | ConvertFrom-Json
  $entry = $json.mods.playground_georg
  if (-not $entry -or -not $entry.unpackedPath) { return $true }
  if (Test-Path $unpacked) { return $true } # ainda existe: Backup-Current decide
  if (Get-Process -Name 'BeamNG.drive*' -ErrorAction SilentlyContinue) {
    Say $M.dbopen1 'Yellow'
    Say $M.dbopen2 'Yellow'
    return $false
  }
  $stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
  New-Item -ItemType Directory -Force -Path (Join-Path $backups $stamp) | Out-Null
  Copy-Item $db (Join-Path $backups "$stamp\db.json")
  $json.mods.PSObject.Properties.Remove('playground_georg')
  [IO.File]::WriteAllText($db, ($json | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding($false)))
  Say $M.dbfix 'Cyan'
  return $true
}

if ($Acao -ne 'instalar' -and (Get-Process -Name 'BeamNG.drive*' -ErrorAction SilentlyContinue)) {
  Say $M.closeun 'Yellow'
  if (-not $Silencioso) { Read-Host $M.enter | Out-Null }
  exit 7
}

switch ($Acao) {
  'instalar' {
    $src = Join-Path $here 'playground_georg.zip'
    if (-not (Test-Path $src)) { Say $M.nozip 'Red'; exit 3 }
    # Trocar um zip já montado com o jogo aberto deixa o jogo lendo o índice antigo (app.json ilegível).
    if ((Test-Path $zipDest) -and (Get-Process -Name 'BeamNG.drive*' -ErrorAction SilentlyContinue)) {
      Say $M.closeup 'Yellow'
      if (-not $Silencioso) { Read-Host $M.enter | Out-Null }
      exit 7
    }
    Backup-Current
    if (-not (Fix-ModDb)) { if (-not $Silencioso) { Read-Host $M.enter | Out-Null }; exit 6 }
    Copy-Item $src $zipDest -Force
    if ((Get-FileHash $src).Hash -ne (Get-FileHash $zipDest).Hash) { Say $M.bad 'Red'; exit 4 }
    Say $M.ok 'Green'
    Say $M.how
  }
  'desinstalar' {
    Backup-Current
    Say $M.un 'Green'
  }
  'voltar' {
    $last = Get-ChildItem $backups -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Where-Object { Test-Path (Join-Path $_.FullName 'playground_georg.zip') } | Select-Object -First 1
    $alt = Join-Path $here 'reversao-0.4.0\playground_georg.zip'
    if ($last) { $src = Join-Path $last.FullName 'playground_georg.zip'; Say ($M.rest -f $last.Name) }
    elseif (Test-Path $alt) { $src = $alt; Say $M.restold }
    else { Say $M.none 'Red'; exit 5 }
    $tmp = Join-Path $env:TEMP 'playground_georg_restore.zip'; Copy-Item $src $tmp -Force
    Backup-Current
    if (-not (Fix-ModDb)) { exit 6 }
    Copy-Item $tmp $zipDest -Force
    Say $M.back 'Green'
  }
}
Say ''
if (-not $Silencioso) { Read-Host $M.enter | Out-Null }
