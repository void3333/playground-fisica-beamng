# Notas técnicas — Playground 1.0

Jogo de referência: BeamNG.drive 0.40.6.0 (build 312033), Angular 1.5.8 na interface CEF, GE Lua em LuaJIT.

## Módulos (todos no pacote `playground_georg.zip`)

| Responsabilidade (briefing §10) | Arquivo | Extensão GE |
|---|---|---|
| Interface, presets e configurações | `ui/modules/apps/PlaygroundGeorg/app.html`, `app.js`, `app.json` | — |
| Biblioteca de experiências (dados) | `ui/.../data/experiencias.json` | — |
| Manual (dados) | `ui/.../data/manual.json` | — |
| Comunicação com Lua | `app.js` → `call()` (chamada protegida `if mod and mod.fn then … end`) e eventos `PlaygroundGeorg*` via `guihooks.trigger` | — |
| Ciclo da sessão, persistência de efeitos, segurança e diagnóstico (FPS) | `lua/ge/extensions/playgroundGeorg/session.lua` | `playgroundGeorg_session` |
| Geração de objetos, catálogo e experiências automatizadas | `.../scenes.lua`, `.../catalog.lua` | `playgroundGeorg_scenes`, `playgroundGeorg_catalog` |
| Controle de veículos, ambiente e forças | `.../powers.lua` | `playgroundGeorg_powers` |
| Controle de IA | `.../ai.lua` | `playgroundGeorg_ai` |
| Missões (0.4) e carregamento dos módulos | `lua/ge/extensions/playgroundGeorgLab.lua` | `playgroundGeorgLab` (dependências: todos acima) |
| Gerador procedural de caos | `app.js` (Park–Miller determinístico, igual ao `rng` de `scenes.lua`) | — |
| Persistência local | `localStorage`: `playgroundGeorg.records.v1` (0.4, preservado), `.expRecords.v1`, `.layout.v1`, `.chaos.v1`, `.settings.v1` | — |

Todas as extensões usam `setExtensionUnloadMode(M, 'manual')` e sobrevivem à troca de mapa; o registro é zerado em `onClientEndMission`.

## APIs nativas usadas (encontradas no código do jogo)

- Criar e remover: `core_vehicles.spawnNewVehicle(model, {pos, rot, cling, autoEnterVehicle=false, vehicleName})`, `veh:delete()`, `core_vehicles.getModelList(true)` com `model.preview`, `model.aggregates.Source` (oficial × mod), `model.Type`.
- Forças: `veh:applyClusterVelocityScaleAdd(refNode, escala, x, y, z)`, como em `core/funstuff.lua` (escala 0 define a velocidade; 1 soma). Rotação: `thrusters.applyAccel(vec3(0,0,0), dt, nil, angular)` no Lua do veículo.
- Freio de mão: `input.event('parkingbrake', 0, 1)`, como em `editor/.../veCrashTester.lua`.
- Campos: `obj:setPlanets({x,y,z,raio,massa})` no veículo, `obj:setPlanets({})` para limpar; ímã e atração/repulsão usam `gameplay_forceField`.
- Congelar: `core_vehicleBridge.executeAction(veh, 'setFreeze', bool)`.
- Universo: `core_environment.setGravity/getGravity`, `simTimeAuthority.set/get/pause/getPause`.
- Atrito: cópia de `core_environment.groundModels[n].cdata` com atrito escalado, aplicada por `be:setGroundModel(n, gm)` e restaurada reenviando o original.
- IA: `ai.setMode('chase'|'flee'|'follow'|'random'|'traffic'|'stop'|'disabled')`, `ai.setTargetObjectID(id)`.
- Espaço livre e chão: `castRayStatic`, `be:getSurfaceHeightBelow`. Prévia no mundo: `debugDrawer:drawSphere`.
- Atalhos: `core_input_bindings.bindings`, preferindo o dispositivo de teclado.
- Teleporte e “Jogar de novo”: `spawn.safeTeleport(veh, pos, rot, ..., resetVehicle=true)`.

## Fluxo de uma cena

`prepare(spec)` valida a ficha (tipos e limites), resolve o material (pedido ou substituto instalado), calcula o arranjo com as dimensões reais medidas (`SIZES`), testa obstáculos e chão e estima tempo de montagem e custo. Emite `preview`.
`build(confirmado)` cria um objeto a cada 0,12 s de **relógio real**; uma falha remove tudo o que já foi criado.
`settling` espera 1,2 s de **simulação** e captura a linha de base.
`ready` → `launch()` aplica gravidade, tempo e atrito (com dono), desliga a IA do carro do jogador, solta o freio de mão, lança e inicia o efeito.
`running` mede em tempo de simulação (a pausa congela o placar) → `done`, que solta todos os efeitos e devolve gravidade, tempo e atrito se ainda forem do mod.
`replay`, `clear` e `cancel`/`abort` removem só os objetos com dono `cena`.

**Dono das alterações.** Gravidade e tempo guardam `{original, aplicado}` por dono (`cena`, `poder`, missão). Só restauram se o valor atual ainda é o que o mod aplicou, preservando mudanças posteriores feitas fora do mod. “Restaurar Universo” é diferente de propósito: aplica Terra e 1× sempre.

## Medições na máquina-alvo (Grade Pequena, janela em segundo plano limitada a 30 FPS)

| Cenário | Custo do quadro (sem o limitador) |
|---|---|
| Só o carro do jogador | 3,7 ms |
| + 10 barris | 4,5 ms |
| + 3 / 6 / 9 / 12 carros | 5,9 / 6,8 / 8,4 / 9,8 ms |

Tempo de criação: props 115–660 ms (o primeiro de cada modelo é o mais caro); carros 0,9–2,1 s (o jogo trava nesse instante); cerca de 75 MB de RAM por carro.
Padrões escolhidos: limite de 24 objetos do mod; confirmação acima de 16 objetos, de 6 carros ou de 288 km/h; modo desempenho com 12 objetos.

Velocidade pedida × atingida (Covet, Grade Pequena):

| Pedida | 0,5 s | 2 s |
|---|---|---|
| 288 | 287 | 263 |
| 500 | 499 | 440 |
| 1000 | 998 | 781 |
| 2000 | 1993 | 1299 |
| 5000 | 4972 | 1472 (o carro decola a ~199 m) |

Nenhum erro de instabilidade no log.

## Armadilhas encontradas e tratadas

- **Freio de mão:** vem puxado no carro parado. Sem soltá-lo, um lançamento a 50 km/h para em ~16 m.
- **IA sem estradas:** `random` e `traffic` se desligam sozinhas (`warningAIDisabled`) sem soltar o acelerador. O mod consulta o modo real da IA a cada segundo e envia `setMode('disabled')`.
- **`onAiModeChange`:** não dispara nesse desligamento interno.
- **Zip atualizado com o jogo aberto:** o jogo mantém o índice antigo e `ui/apps.lua:129` falha (`appData` nil), tirando o painel até remontar o mod ou reiniciar. O instalador exige o jogo fechado para atualizar.
- **Registro de cópia descompactada no `db.json`:** com o jogo aberto, o BeamNG apaga um zip novo com o mesmo nome (`modmanager.lua` 1310). O instalador remove só esse registro órfão, com backup.
- **Angular 1.5.8:** `input[type=range]` entrega texto (erro `numfmt`); `ng-model` dentro de `ng-if` cria cópias locais (usamos o objeto `f`); funções em `ng-repeat` não podem criar objetos novos a cada ciclo (`infdig`).
- **Minimapa:** é desenhado numa camada acima da interface (`.minimap-container-wrapper`), então o painel desvia dele em vez de usar z-index.
- **PowerShell 5.1:** `Compress-Archive` grava `\` nos zips (o empacotador usa `ZipArchive` com `/`); `ConvertTo-Json` escapa `'` como `'`.

## Ferramenta de teste no jogo

O BeamNG 0.40.6 traz um servidor MCP local (`lua/ge/extensions/mcp/`). Com o jogo aberto, o console (`~`) e `extensions.load('mcp_server')`, ele atende em `http://127.0.0.1:29292/mcp` com `run_lua`, `ui_eval`, `screenshot_image`, `load_level` e outras funções. Foi o que permitiu verificar as experiências dentro da partida. Ele **não** faz parte do mod.
