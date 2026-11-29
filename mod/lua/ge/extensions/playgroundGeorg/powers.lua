-- Playground: superpoderes e controle do universo aplicados pelo motor (GE), registrados na sessão.
local M = {}
local OWNER = 'poder'
local function S() return extensions.playgroundGeorg_session end
local saved = nil -- ponto de teletransporte

local function emit(data) guihooks.trigger('PlaygroundGeorgPower', data); S().emit() end
local function target(vid)
  vid = tonumber(vid)
  if vid then return getObjectByID(vid) end
  return getPlayerVehicle(0)
end
local function flatDir(v)
  local d = v:getDirectionVector()
  local len = math.sqrt(d.x * d.x + d.y * d.y)
  if len < 0.01 then return vec3(0, 1, 0) end
  return vec3(d.x / len, d.y / len, 0)
end
local function addVel(v, x, y, z) v:applyClusterVelocityScaleAdd(v:getRefNodeId(), 1, x, y, z) end
local function setVel(v, x, y, z) v:applyClusterVelocityScaleAdd(v:getRefNodeId(), 0, x, y, z) end
local function release(v) v:queueLuaCommand("input.event('parkingbrake', 0, 1)") end

local DIRS = {front = true, back = true, up = true, down = true, left = true, right = true}
local function dirVector(v, dir)
  local f = flatDir(v)
  if dir == 'front' then return f end
  if dir == 'back' then return vec3(-f.x, -f.y, 0) end
  if dir == 'up' then return vec3(0, 0, 1) end
  if dir == 'down' then return vec3(0, 0, -1) end
  if dir == 'left' then return vec3(-f.y, f.x, 0) end
  return vec3(f.y, -f.x, 0)
end

-- Empurrão curto: soma velocidade (m/s), limitado pelo ajuste de força máxima.
function M.impulse(dir, strength, vid)
  local v = target(vid)
  if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  if not DIRS[dir] then return emit({ok = false, note = 'Direção inválida.'}) end
  local n = S().clamp(strength, 1, S().settings.maxImpulse)
  if not n then return emit({ok = false, note = 'Força inválida.'}) end
  local d = dirVector(v, dir)
  release(v)
  addVel(v, d.x * n, d.y * n, d.z * n)
  emit({ok = true, note = 'Empurrão de ' .. n .. ' m/s aplicado.'})
end

-- Velocidade-alvo: pede, depois mede a velocidade atingida em 0,5 s e 2 s de simulação.
function M.setSpeed(kmh, vid)
  local v = target(vid)
  if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  local cap = S().settings.experimental and 5000 or 288
  local n = S().clamp(kmh, 0, 5000)
  if not n then return emit({ok = false, note = 'Velocidade inválida.'}) end
  if n > cap then return emit({ok = false, note = 'Acima de 288 km/h só no modo experimental (Ajustes).', requested = n}) end
  local id = v:getID()
  local d = flatDir(v)
  release(v)
  setVel(v, d.x * n / 3.6, d.y * n / 3.6, 0)
  local report = {kind = 'speed', requested = n}
  emit({ok = true, kind = 'speed', requested = n, note = 'Velocidade solicitada: ' .. n .. ' km/h. Medindo…'})
  S().after(OWNER, 0.5, function()
    local o = getObjectByID(id); if not o then return end
    report.achieved05 = math.floor(o:getVelocity():length() * 3.6 + 0.5)
    emit({ok = true, kind = 'speed', requested = n, achieved05 = report.achieved05, note = 'Atingido em 0,5 s: ' .. report.achieved05 .. ' km/h.'})
  end)
  S().after(OWNER, 2.0, function()
    local o = getObjectByID(id); if not o then return end
    report.achieved2 = math.floor(o:getVelocity():length() * 3.6 + 0.5)
    emit({ok = true, kind = 'speed', requested = n, achieved05 = report.achieved05, achieved2 = report.achieved2,
      note = 'Pedido ' .. n .. ' km/h · atingido ' .. tostring(report.achieved05) .. ' km/h em 0,5 s · ' .. report.achieved2 .. ' km/h após 2 s.'})
  end)
end

function M.stop(vid)
  local v = target(vid)
  if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  S().cancelTasks(OWNER)
  setVel(v, 0, 0, 0)
  emit({ok = true, note = 'Carro parado.'})
end

-- Forças contínuas (hiperaceleração, foguete, voo) ----------------------------------------------------------
local function continuous(name, seconds, vid, fn)
  local v = target(vid)
  if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  local id = v:getID()
  release(v)
  S().during(OWNER, seconds, function(dt)
    local o = getObjectByID(id)
    if o then fn(o, dt) end
  end, function() emit({ok = true, note = name .. ' terminou.'}) end)
  emit({ok = true, note = name .. ' ligado por ' .. seconds .. ' s de simulação.'})
end
function M.hyper(vid) continuous('Hiperaceleração', 2.5, vid, function(o, dt) local f = o:getDirectionVector(); addVel(o, f.x * 15 * dt, f.y * 15 * dt, f.z * 15 * dt) end) end
function M.rocket(vid) continuous('Foguete', 3, vid, function(o, dt) local f = o:getDirectionVector(); addVel(o, f.x * 25 * dt, f.y * 25 * dt, f.z * 25 * dt + 2 * dt) end) end
function M.fly(vid) continuous('Carro voador', 12, vid, function(o, dt) addVel(o, 0, 0, -core_environment.getGravity() * 1.02 * dt) end) end
function M.spin(vid)
  local v = target(vid); if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  release(v); addVel(v, 0, 0, 9)
  v:queueLuaCommand('thrusters.applyAccel(vec3(0,0,0), 1.2, nil, vec3(4,0,18))')
  emit({ok = true, note = 'Rotação descontrolada: o carro sobe e gira.'})
end
function M.eject(vid)
  local v = target(vid); if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  release(v); addVel(v, 0, 0, 35)
  emit({ok = true, note = 'Ejetado para o céu (35 m/s para cima).'})
end
function M.fragile(vid)
  local v = target(vid); if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  v:queueLuaCommand('beamstate.breakAllBreakgroups()')
  emit({ok = true, note = 'Peças soltas! Use Restaurar carro (R no teclado) para consertar.'})
end

-- Congelamento individual ------------------------------------------------------------------------------------
function M.freeze(on, vid)
  local v = target(vid); if not v then return emit({ok = false, note = 'Escolha um veículo.'}) end
  S().freeze(OWNER, v:getID(), on == true)
  emit({ok = true, note = on and 'Veículo congelado no lugar.' or 'Veículo descongelado.'})
end

-- Teletransporte -------------------------------------------------------------------------------------------
function M.savePoint()
  local v = target(); if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  local d = flatDir(v)
  saved = {pos = vec3(v:getPosition()), rot = quatFromDir(d, vec3(0, 0, 1))}
  emit({ok = true, note = 'Ponto salvo. Use Teletransportar para voltar aqui.', saved = true})
end
function M.teleport()
  local v = target(); if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  if not saved then return emit({ok = false, note = 'Salve um ponto primeiro.'}) end
  spawn.safeTeleport(v, saved.pos, saved.rot, true, nil, false, nil, false)
  emit({ok = true, note = 'Teletransportado ao ponto salvo.'})
end
function M.onClientEndMission() saved = nil end

-- Campos e ondas ------------------------------------------------------------------------------------------
-- Atração/repulsão entre veículos: usa o campo de força nativo do jogo (radial Fun Stuff).
function M.forceField(mode)
  local ff = gameplay_forceField
  if not ff then extensions.load('gameplay_forceField'); ff = gameplay_forceField end
  if not ff then return emit({ok = false, note = 'Campo de força indisponível nesta versão.'}) end
  if mode == 'off' then
    if ff.isActive() then ff.deactivate(true) end
    S().forceFieldOwned = nil
    return emit({ok = true, note = 'Campo desligado.'})
  end
  if not getPlayerVehicle(0) then return emit({ok = false, note = 'Entre em um veículo.'}) end
  if ff.isActive() then ff.deactivate(true) end
  ff.setForceMultiplier(mode == 'attract' and -0.5 or 1)
  ff.activate()
  S().forceFieldOwned = true
  emit({ok = true, note = mode == 'attract' and 'Atração ligada: os outros veículos vêm até você.' or 'Repulsão ligada: os outros veículos são empurrados.'})
end
function M.shockwave(strength)
  local car = getPlayerVehicle(0); if not car then return emit({ok = false, note = 'Entre em um veículo.'}) end
  local k0 = S().clamp(strength, 5, 40) or 20
  local c = car:getPosition()
  local n = 0
  for i = 0, be:getObjectCount() - 1 do
    local v = be:getObject(i)
    if v and v:getID() ~= car:getID() then
      local rel = v:getPosition() - c
      local dist = math.max(rel:length(), 0.5)
      if dist < 40 then
        local k = k0 * (1 - dist / 40)
        release(v); addVel(v, rel.x / dist * k, rel.y / dist * k, k * 0.6); n = n + 1
      end
    end
  end
  emit({ok = true, note = 'Onda de choque atingiu ' .. n .. ' veículos num raio de 40 m.'})
end

-- Universo ---------------------------------------------------------------------------------------------------
function M.gravity(g)
  if not S().setGravity(OWNER, g) then return emit({ok = false, note = 'O mapa não aceitou a gravidade.'}) end
  emit({ok = true, note = 'Gravidade: ' .. core_environment.getGravity() .. ' m/s².'})
end
function M.time(rate)
  if not S().setTime(OWNER, rate) then return emit({ok = false, note = 'Tempo inválido (0,01 a 1).'}) end
  emit({ok = true, note = 'Tempo da simulação: ' .. simTimeAuthority.get() .. '×.'})
end
function M.pause(on)
  simTimeAuthority.pause(on == true)
  emit({ok = true, note = on and 'Física congelada. Toque em Continuar para soltar.' or 'Física em movimento.'})
end
function M.friction(factor)
  if factor == nil or tonumber(factor) == 1 then S().releaseGround(OWNER); return emit({ok = true, note = 'Aderência normal.'}) end
  if not S().setGroundFriction(OWNER, factor) then return emit({ok = false, note = 'Não foi possível mudar o atrito.'}) end
  emit({ok = true, note = 'Atrito do chão ×' .. factor .. ' para todos os veículos.'})
end
-- Restaurar Universo da ferramenta livre: Terra e tempo 1× (não depende do valor anterior).
function M.earth()
  S().releaseGround(OWNER)
  S().earthDefaults()
  emit({ok = true, note = 'Gravidade terrestre (-9,81 m/s²) e tempo normal (1×).'})
end

-- Presets temáticos do briefing --------------------------------------------------------------------------------
local PRESETS = {
  foguete = function() M.rocket() end,
  ovni = function() M.gravity(0); M.impulse('up', 6) end,
  heroi = function() M.gravity(-4); M.impulse('up', 10); M.impulse('front', 15) end,
  sabonete = function() M.friction(0.15); M.impulse('front', 10) end,
  pipoca = function() M.impulse('up', 20) end,
  meteorito = function() M.gravity(-25); M.impulse('up', 18) end,
  tornado = function() M.spin() end,
  luz = function() if S().settings.experimental then M.setSpeed(1000) else emit({ok = false, note = 'Velocidade da Luz pede o modo experimental (Ajustes). Mesmo assim, o máximo testado é 5.000 km/h — longe da luz!'}) end end,
  papel = function() M.fragile() end,
}
function M.preset(name)
  local fn = PRESETS[name]
  if not fn then return emit({ok = false, note = 'Modo desconhecido.'}) end
  fn()
end

function M.onInit() setExtensionUnloadMode(M, 'manual') end
M.dependencies = {'playgroundGeorg_session'}
return M
