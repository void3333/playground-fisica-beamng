# Roda todos os testes automatizados do Playground (fora do jogo).
# Requer: work/ui-test (playwright-core + Brave) e work/lua-test (fengari) dois níveis acima deste projeto.
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
Push-Location $root
$falhas = 0
try {
  Write-Host '1/4 Dados das experiências e do manual (JSON)...'
  node -e "const fs=require('fs');const p='outputs/beamng-playground/mod/ui/modules/apps/PlaygroundGeorg/data/';const d=JSON.parse(fs.readFileSync(p+'experiencias.json','utf8'));const ids=new Set();const req=['id','nome','mecanica','dificuldade','duracaoMin','objetivo','descricao','materiais','mapa','passos','comandos','resultado','variacoes','requisitos','modos'];for(const e of d.experiencias){for(const k of req){if(e[k]===undefined)throw new Error(e.id+' sem '+k)}if(ids.has(e.id))throw new Error('id repetido '+e.id);ids.add(e.id);if(!/^pg-\d{3,4}$/.test(e.id))throw new Error('id fora do padrão '+e.id);if(e.dificuldade<1||e.dificuldade>5)throw new Error('dificuldade '+e.id);if((e.modos.prepare||e.modos.execute)&&!e.cena&&!e.missao)throw new Error(e.id+' promete automação sem cena')}if(d.experiencias.length<50)throw new Error('menos de 50');JSON.parse(fs.readFileSync(p+'manual.json','utf8'));console.log('JSON_OK '+d.experiencias.length+' experiências')"
  if ($LASTEXITCODE -ne 0) { $falhas++ }
  Write-Host '2/4 Painel Angular (Angular do jogo + ponte simulada)...'
  node work/ui-test/check.cjs
  if ($LASTEXITCODE -ne 0) { $falhas++ }
  Write-Host '3/4 Missões (Lua)...'
  $o = & '.\work\lua-test\node_modules\.bin\fengari.cmd' work/lab-check.lua 2>&1; $o
  if (-not ($o -match 'PLAYGROUND_LUA_OK')) { $falhas++ }
  Write-Host '4/4 Sessão e motor de cenas (Lua)...'
  $o = & '.\work\lua-test\node_modules\.bin\fengari.cmd' work/scene-check.lua 2>&1; $o
  if (-not ($o -match 'PLAYGROUND_SCENES_OK')) { $falhas++ }
} finally { Pop-Location }
if ($falhas -gt 0) { Write-Host "FALHARAM $falhas grupo(s) de testes." -ForegroundColor Red; exit 1 }
Write-Host 'Todos os testes automatizados passaram.' -ForegroundColor Green
