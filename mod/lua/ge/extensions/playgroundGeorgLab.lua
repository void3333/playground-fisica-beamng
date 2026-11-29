-- GE Lua: missões de veículo único com placar no tempo simulado. Também carrega os módulos do Playground.
local M = {}
M.dependencies = {'playgroundGeorg_session', 'playgroundGeorg_scenes', 'playgroundGeorg_catalog', 'playgroundGeorg_powers', 'playgroundGeorg_ai'}
-- O freio de mão vem puxado no carro parado; sem soltá-lo o carro trava a ~16 m (visto no jogo 0.40.6).
-- A IA do carro (se ligada) também seguraria a largada; desligá-la devolve o volante.
local RELEASE = "if ai and ai.mode ~= 'disabled' then ai.setMode('disabled') end; input.event('parkingbrake', 0, 1); "
local definitions = {
  moon = {duration = 10, gravity = -1.62},
  brakes = {duration = 9, launch = RELEASE .. 'thrusters.applyVelocity(obj:getDirectionVector()*14,0.3)'},
  lift = {duration = 10, gravity = 3}
}
local run
local last = {phase = 'idle'}
local function emit(data)
  last = data
  guihooks.trigger('PlaygroundGeorgLab', data)
end
local function rounded(x) return math.floor(x * 10 + 0.5) / 10 end
local function releaseGravity()
  if run and run.ownedGravity and scenetree.theLevelInfo and
      math.abs(core_environment.getGravity() - run.ownedGravity) < 0.01 then
    core_environment.setGravity(run.originalGravity)
  end
end
local function endRun(reason)
  if not run then return end
  local r = run
  releaseGravity()
  run = nil
  local value = rounded(r.kind == 'brakes' and r.distance or r.peak)
  local goal = r.kind == 'brakes' and 40 or (r.kind == 'lift' and 12 or 10)
  emit({phase = reason and 'cancelled' or 'done', kind = r.kind, value = value,
    errorM = rounded(math.abs(value - goal)), note = reason, samples = r.samples})
end
function M.status() guihooks.trigger('PlaygroundGeorgLab', last) end
function M.start(kind, liftSpeed)
  if run or not definitions[kind] then M.status() return end
  local car = getPlayerVehicle(0)
  if not car or not scenetree.theLevelInfo then
    emit({phase='cancelled', note='Entre no modo livre com um carro.'}) return
  end
  if simTimeAuthority.getPause() or car:getVelocity():length() > 1 then
    emit({phase='cancelled', note='Despause e pare o carro para começar.'}) return
  end
  local def = definitions[kind]
  run = {kind=kind, id=car:getID(), origin=vec3(car:getPosition()), originalGravity=core_environment.getGravity(),
    peak=0, distance=0, elapsed=0, uiTime=0, acted=false, slowTime=0, samples={0}, nextSample=0.20}
  if def.gravity then
    run.ownedGravity = def.gravity
    core_environment.setGravity(def.gravity)
    if math.abs(core_environment.getGravity() - def.gravity) > 0.01 then
      endRun('O mapa bloqueou a mudança de gravidade.') return
    end
  end
  if kind == 'moon' then
    local speeds = {[5]=true,[6]=true,[7]=true}
    local speed = speeds[liftSpeed] and liftSpeed or 6
    car:queueLuaCommand(RELEASE .. 'thrusters.applyVelocity(vec3(0,0,' .. speed .. '),0.16)')
  elseif def.launch then car:queueLuaCommand(def.launch) end
  emit({phase='running', kind=kind, value=0, left=def.duration, acted=false})
end
function M.action()
  local car = getPlayerVehicle(0)
  if not run or run.acted or not car or car:getID() ~= run.id then return end
  if run.kind == 'brakes' then
    car:queueLuaCommand('thrusters.applyVelocity(vec3(0,0,0),0.25)')
  elseif run.kind == 'lift' then
    if math.abs(core_environment.getGravity() - run.ownedGravity) < 0.01 then
      run.ownedGravity = -9.81
      core_environment.setGravity(run.ownedGravity)
    end
  else return end
  run.acted = true
end
function M.cancel() endRun('Tentativa encerrada.') end
function M.onUpdate(dtReal, dtSim)
  if not run then return end
  local car = getPlayerVehicle(0)
  if not car or car:getID() ~= run.id then endRun('Veículo trocado.') return end
  local r = run
  local offset = car:getPosition() - r.origin
  r.distance = math.sqrt(offset.x * offset.x + offset.y * offset.y)
  r.peak = math.max(r.peak, offset.z)
  r.elapsed = r.elapsed + dtSim
  if r.elapsed >= r.nextSample and #r.samples < 52 then
    table.insert(r.samples, rounded(r.kind == 'brakes' and r.distance or math.max(0, offset.z)))
    r.nextSample = r.elapsed + 0.20
  end
  local limit = definitions[r.kind].duration
  if r.kind == 'brakes' and r.acted and car:getVelocity():length() < 0.6 then
    r.slowTime = r.slowTime + dtSim
  else r.slowTime = 0 end
  if r.slowTime >= 0.35 or r.elapsed >= limit then
    if r.kind == 'brakes' and r.slowTime < 0.35 then endRun('Tempo esgotado antes da parada.')
    elseif r.kind == 'lift' and not r.acted then endRun('Tempo esgotado. Tente soltar mais cedo.')
    else endRun() end
    return
  end
  r.uiTime = r.uiTime + dtReal
  if r.uiTime >= 0.12 then
    r.uiTime = 0
    emit({phase='running', kind=r.kind, left=rounded(limit-r.elapsed), acted=r.acted,
      value=rounded(r.kind == 'brakes' and r.distance or r.peak)})
  end
end
function M.onVehicleResetted(id) if run and run.id == id then endRun('Veículo reiniciado.') end end
function M.onVehicleSwitched() if run then endRun('Veículo trocado.') end end
function M.onClientEndMission() if run then endRun('Mapa trocado.') end end
M.onExtensionUnloaded = M.cancel
function M.onInit() if setExtensionUnloadMode then setExtensionUnloadMode(M, 'manual') end end
return M
