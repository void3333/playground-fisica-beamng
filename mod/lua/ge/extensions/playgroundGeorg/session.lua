-- Playground: registro da sessão.
-- Guarda tudo o que o mod cria ou altera (objetos, gravidade, tempo, atrito, IA, campos, congelamentos,
-- tarefas agendadas) para que Encerrar/Emergência desfaçam só o que o mod ainda controla.
local M = {}
local logTag = 'playgroundGeorg'

local VERSION = '1.0.0'
local owned = {}        -- vid -> {owner=, model=, config=, name=}
local ownedCount = 0
local tasks = {}        -- {owner=, clock='sim'|'real', left=, every=, fn=, frame=, duration=}
local gravityOwners = {} -- owner -> {original=, applied=}
local timeOwners = {}    -- owner -> {original=, applied=}
local aiChanges = {}     -- vid -> {mode=, owner=}
local aiModes = {}       -- vid -> último modo informado pelo jogo
local frozen = {}        -- vid -> owner
local planets = {}       -- vid -> owner
local groundOwner = nil  -- {owner=, factor=}
local spawnSeq = 0
local fpsAcc, fpsFrames, fps = 0, 0, nil

M.settings = {maxObjects = 24, perfMode = false, maxImpulse = 30, maxSpeedKmh = 288, experimental = false, heavyThreshold = 12}

local function clamp(x, a, b) x = tonumber(x); if not x or x ~= x then return nil end; if x < a then return a end; if x > b then return b end; return x end
M.clamp = clamp

local function vehicleById(id) if not id then return nil end; return getObjectByID(id) end
M.vehicleById = vehicleById

local function emit()
  local list = {}
  for vid, o in pairs(owned) do list[#list + 1] = {id = vid, model = o.model, owner = o.owner, name = o.label} end
  table.sort(list, function(a, b) return a.id < b.id end)
  local ai = 0; for _ in pairs(aiChanges) do ai = ai + 1 end
  local fz = 0; for _ in pairs(frozen) do fz = fz + 1 end
  local pl = 0; for _ in pairs(planets) do pl = pl + 1 end
  local gOwned = next(gravityOwners) ~= nil
  local tOwned = next(timeOwners) ~= nil
  guihooks.trigger('PlaygroundGeorgSession', {
    version = VERSION, objects = list, count = ownedCount, tasks = #tasks, ai = ai, frozen = fz, fields = pl,
    ground = groundOwner and groundOwner.factor or nil, gravityOwned = gOwned, timeOwned = tOwned,
    gravity = core_environment.getGravity(), time = simTimeAuthority.get(), paused = simTimeAuthority.getPause(),
    fps = fps and math.floor(fps + 0.5) or nil, settings = M.settings,
    level = getCurrentLevelIdentifier and getCurrentLevelIdentifier() or nil,
    player = be:getPlayerVehicleID(0)
  })
end
M.emit = emit
function M.status() emit() end

-- Configurações -----------------------------------------------------------------------------------
function M.configure(s)
  if type(s) ~= 'table' then return end
  local st = M.settings
  if s.maxObjects ~= nil then st.maxObjects = clamp(s.maxObjects, 1, 60) or st.maxObjects end
  if s.perfMode ~= nil then st.perfMode = s.perfMode == true end
  if s.maxImpulse ~= nil then st.maxImpulse = clamp(s.maxImpulse, 1, 60) or st.maxImpulse end
  if s.experimental ~= nil then st.experimental = s.experimental == true end
  if s.heavyThreshold ~= nil then st.heavyThreshold = clamp(s.heavyThreshold, 2, 60) or st.heavyThreshold end
  st.maxSpeedKmh = st.experimental and 5000 or 288
  emit()
end
function M.objectLimit()
  local st = M.settings
  return st.perfMode and math.min(st.maxObjects, 12) or st.maxObjects
end

-- Gravidade e tempo com dono -------------------------------------------------------------------------
function M.setGravity(owner, g)
  g = clamp(g, -30, 10); if not g then return false end
  if not scenetree.theLevelInfo then return false end
  if not gravityOwners[owner] then gravityOwners[owner] = {original = core_environment.getGravity()} end
  core_environment.setGravity(g)
  gravityOwners[owner].applied = core_environment.getGravity()
  return math.abs(gravityOwners[owner].applied - g) < 0.01
end
function M.releaseGravity(owner)
  local o = gravityOwners[owner]; gravityOwners[owner] = nil
  if o and o.applied and scenetree.theLevelInfo and math.abs(core_environment.getGravity() - o.applied) < 0.01 then
    core_environment.setGravity(o.original)
  end
end
function M.setTime(owner, rate)
  rate = clamp(rate, 0.01, 1); if not rate then return false end
  if not timeOwners[owner] then timeOwners[owner] = {original = simTimeAuthority.get()} end
  simTimeAuthority.set(rate)
  timeOwners[owner].applied = rate
  return true
end
function M.releaseTime(owner)
  local o = timeOwners[owner]; timeOwners[owner] = nil
  if o and o.applied and math.abs(simTimeAuthority.get() - o.applied) < 0.001 then simTimeAuthority.set(o.original) end
end
-- Restaurar Universo (ferramenta livre): valores terrestres explícitos, independentemente do valor anterior.
function M.earthDefaults()
  gravityOwners, timeOwners = {}, {}
  if scenetree.theLevelInfo then core_environment.setGravity(-9.81) end
  simTimeAuthority.set(1)
  emit()
end

-- Atrito do solo (Sabonete / Superaderência) ----------------------------------------------------------
local gmFields = {'roughnessCoefficient', 'defaultDepth', 'staticFrictionCoefficient', 'slidingFrictionCoefficient',
  'hydrodynamicFriction', 'stribeckVelocity', 'strength', 'collisiontype', 'fluidDensity', 'flowConsistencyIndex',
  'flowBehaviorIndex', 'dragAnisotropy', 'skidMarks', 'shearStrength'}
local function submitGround(factor)
  local gms = core_environment and core_environment.groundModels
  if not gms or not ground_model then return false end
  for name, entry in pairs(gms) do
    local src = entry.cdata
    if src then
      local gm = ground_model()
      for _, f in ipairs(gmFields) do gm[f] = src[f] end
      if factor then
        gm.staticFrictionCoefficient = src.staticFrictionCoefficient * factor
        gm.slidingFrictionCoefficient = src.slidingFrictionCoefficient * factor
      end
      be:setGroundModel(name, gm)
    end
  end
  return true
end
function M.setGroundFriction(owner, factor)
  factor = clamp(factor, 0.05, 3); if not factor then return false end
  if not submitGround(factor) then return false end
  groundOwner = {owner = owner, factor = factor}
  emit(); return true
end
function M.releaseGround(owner)
  if groundOwner and (owner == nil or groundOwner.owner == owner) then
    submitGround(nil); groundOwner = nil
  end
end

-- Tarefas agendadas -----------------------------------------------------------------------------------
-- clock 'sim' para física (para com pausa), 'real' para montagem (não depende da pausa).
function M.after(owner, seconds, fn, clock)
  local t = {owner = owner, left = seconds or 0, fn = fn, clock = clock or 'sim'}
  tasks[#tasks + 1] = t; return t
end
function M.every(owner, seconds, fn, clock)
  local t = {owner = owner, left = seconds, every = seconds, fn = fn, clock = clock or 'sim'}
  tasks[#tasks + 1] = t; return t
end
-- Força contínua: fn(dtSim) a cada quadro durante 'duration' segundos de simulação.
function M.during(owner, duration, frameFn, doneFn)
  local t = {owner = owner, left = duration, frame = frameFn, fn = doneFn, clock = 'sim'}
  tasks[#tasks + 1] = t; return t
end
function M.cancelTasks(owner)
  for i = #tasks, 1, -1 do
    if owner == nil or tasks[i].owner == owner then tasks[i].cancelled = true; table.remove(tasks, i) end
  end
end
function M.taskCount(owner)
  local n = 0
  for _, t in ipairs(tasks) do if owner == nil or t.owner == owner then n = n + 1 end end
  return n
end

-- Objetos -------------------------------------------------------------------------------------------
function M.count(owner)
  if owner == nil then return ownedCount end
  local n = 0; for _, o in pairs(owned) do if o.owner == owner then n = n + 1 end end
  return n
end
function M.isOwned(vid) return owned[vid] ~= nil end
function M.ownedBy(owner)
  local ids = {}
  for vid, o in pairs(owned) do if owner == nil or o.owner == owner then ids[#ids + 1] = vid end end
  table.sort(ids); return ids
end
function M.info(vid) return owned[vid] end

-- opts: config, pos (vec3), rot (quat), cling (bool), label
function M.spawn(owner, model, opts)
  opts = opts or {}
  if ownedCount >= M.objectLimit() then return nil, 'limit' end
  if type(model) ~= 'string' or not core_vehicles.getModel(model) or not next(core_vehicles.getModel(model)) then return nil, 'missing' end
  spawnSeq = spawnSeq + 1
  local spawnOpts = {autoEnterVehicle = false, vehicleName = 'pgGeorg_' .. spawnSeq, pos = opts.pos, rot = opts.rot,
    cling = opts.cling ~= false, licenseText = 'PLAY'}
  if opts.config then spawnOpts.config = opts.config end
  local ok, veh = pcall(core_vehicles.spawnNewVehicle, model, spawnOpts)
  if not ok or not veh then
    log('W', logTag, 'spawn failed: ' .. tostring(model) .. ' ' .. tostring(veh))
    return nil, 'failed'
  end
  local vid = veh:getID()
  owned[vid] = {owner = owner, model = model, config = opts.config, label = opts.label or model}
  ownedCount = ownedCount + 1
  return veh, vid
end

local function unfreeze(vid)
  local v = vehicleById(vid)
  if v and core_vehicleBridge then core_vehicleBridge.executeAction(v, 'setFreeze', false) end
  frozen[vid] = nil
end
local function clearPlanets(vid)
  local v = vehicleById(vid)
  if v then v:queueLuaCommand('obj:setPlanets({})') end
  planets[vid] = nil
end

function M.remove(vid)
  if not owned[vid] then return false end
  frozen[vid], planets[vid], aiChanges[vid] = nil, nil, nil
  owned[vid] = nil; ownedCount = ownedCount - 1
  local v = vehicleById(vid)
  if v then v:delete() end
  return true
end
function M.removeOwner(owner)
  local n = 0
  for _, vid in ipairs(M.ownedBy(owner)) do if M.remove(vid) then n = n + 1 end end
  return n
end

-- Congelamento individual --------------------------------------------------------------------------------
function M.freeze(owner, vid, on)
  local v = vehicleById(vid); if not v or not core_vehicleBridge then return false end
  core_vehicleBridge.executeAction(v, 'setFreeze', on == true)
  if on then frozen[vid] = owner else frozen[vid] = nil end
  return true
end
function M.releaseFrozen(owner)
  for vid, o in pairs(frozen) do if owner == nil or o == owner then unfreeze(vid) end end
end

-- Campos (planetas) -----------------------------------------------------------------------------------
function M.setPlanet(owner, vid, x, y, z, radius, mass)
  local v = vehicleById(vid); if not v then return false end
  v:queueLuaCommand(string.format('obj:setPlanets({%f,%f,%f,%d,%f})', x, y, z, math.floor(radius), mass))
  planets[vid] = owner
  return true
end
function M.releasePlanets(owner)
  for vid, o in pairs(planets) do if owner == nil or o == owner then clearPlanets(vid) end end
end

-- IA -------------------------------------------------------------------------------------------------
function M.setAI(owner, vid, mode, targetId)
  local v = vehicleById(vid); if not v then return false end
  local allowed = {chase = true, flee = true, follow = true, random = true, traffic = true, stop = true, span = true}
  if not allowed[mode] then return false end
  if targetId then v:queueLuaCommand('ai.setTargetObjectID(' .. math.floor(targetId) .. ')') end
  v:queueLuaCommand('ai.setMode("' .. mode .. '")')
  aiChanges[vid] = {mode = mode, owner = owner}
  aiModes[vid] = mode
  return true
end
-- Devolve o volante: o modo 'disabled' solta acelerador, freio e freio de mão e restaura o câmbio.
function M.releaseAI(owner, force)
  for vid, c in pairs(aiChanges) do
    if owner == nil or c.owner == owner then
      local v = vehicleById(vid)
      local current = aiModes[vid]
      -- Só devolve se o modo atual ainda é o que o mod definiu (ou se a IA parou sozinha).
      if v and (force or current == c.mode or current == 'disabled' or current == nil) then
        v:queueLuaCommand('ai.setMode("disabled")')
        v:queueLuaCommand("input.event('parkingbrake', 0, 1)")
      end
      aiChanges[vid] = nil
    end
  end
end
function M.aiOf(vid) return aiChanges[vid] end
function M.forgetAI(vid) aiChanges[vid] = nil end

-- Liberação ------------------------------------------------------------------------------------------
-- Interrompe efeitos e agendamentos de um dono (ou todos) e restaura o que o mod ainda controla.
function M.releaseEffects(owner)
  M.cancelTasks(owner)
  M.releasePlanets(owner)
  M.releaseFrozen(owner)
  M.releaseAI(owner)
  M.releaseGround(owner)
  if owner == nil then
    for o in pairs(gravityOwners) do M.releaseGravity(o) end
    for o in pairs(timeOwners) do M.releaseTime(o) end
    if gameplay_forceField and gameplay_forceField.isActive and gameplay_forceField.isActive() and M.forceFieldOwned then
      gameplay_forceField.deactivate(true)
    end
    M.forceFieldOwned = nil
  else
    M.releaseGravity(owner); M.releaseTime(owner)
  end
end
function M.emergency()
  if extensions.playgroundGeorg_scenes then extensions.playgroundGeorg_scenes.abort('Parada de emergência.') end
  if extensions.playgroundGeorgLab then extensions.playgroundGeorgLab.cancel() end
  M.releaseEffects(nil)
  emit()
  return true
end
function M.cleanAll()
  M.emergency()
  local n = M.removeOwner(nil)
  emit()
  return n
end

-- Atalhos reais (respeitam teclas personalizadas): teclado primeiro, depois mouse/controle.
function M.keys(actions)
  local out = {}
  local b = core_input_bindings
  if type(actions) ~= 'table' or not b or not b.bindings then guihooks.trigger('PlaygroundGeorgKeys', out); return end
  local wanted = {}
  for _, a in ipairs(actions) do if type(a) == 'string' then wanted[a] = true end end
  for pass = 1, 2 do
    for _, device in ipairs(b.bindings) do
      local dn = tostring(device.devname or ''):lower()
      local isKb = dn:find('keyboard') ~= nil
      if (pass == 1 and isKb) or (pass == 2 and not isKb) then
        for _, binding in ipairs(device.contents and device.contents.bindings or {}) do
          if wanted[binding.action] and not out[binding.action] then
            out[binding.action] = (isKb and '' or (dn:find('mouse') and 'mouse: ' or (dn .. ': '))) .. tostring(binding.control)
          end
        end
      end
    end
  end
  guihooks.trigger('PlaygroundGeorgKeys', out)
end

-- Ganchos do jogo ------------------------------------------------------------------------------------
function M.onUpdate(dtReal, dtSim)
  fpsAcc, fpsFrames = fpsAcc + (dtReal or 0), fpsFrames + 1
  if fpsAcc >= 1 then fps = fpsFrames / fpsAcc; fpsAcc, fpsFrames = 0, 0 end
  if #tasks == 0 then return end
  local i = 1
  while i <= #tasks do
    local t = tasks[i]
    local dt = t.clock == 'real' and (dtReal or 0) or (dtSim or 0)
    t.left = t.left - dt
    local fire = false
    if t.frame then
      if dt > 0 then
        local ok, err = pcall(t.frame, dt)
        if not ok then log('E', logTag, 'frame task: ' .. tostring(err)); t.left = -1; t.fn = nil end
      end
      if t.left <= 0 then fire = true end
    elseif t.left <= 0 then fire = true end
    if fire and not t.cancelled then
      if t.every then t.left = t.left + t.every else table.remove(tasks, i); i = i - 1 end
      if t.fn then
        local ok, err = pcall(t.fn)
        if not ok then log('E', logTag, 'task: ' .. tostring(err)) end
      end
    end
    i = i + 1
  end
end
function M.onAiModeChange(vid, mode) aiModes[vid] = mode end
function M.onVehicleDestroyed(vid)
  if owned[vid] then owned[vid] = nil; ownedCount = ownedCount - 1 end
  frozen[vid], planets[vid], aiChanges[vid], aiModes[vid] = nil, nil, nil, nil
end
-- Troca de mapa: o jogo já apaga os objetos e recarrega o ambiente; só esquecemos o registro.
function M.onClientEndMission()
  M.cancelTasks(nil)
  owned, ownedCount = {}, 0
  gravityOwners, timeOwners, aiChanges, aiModes, frozen, planets = {}, {}, {}, {}, {}, {}
  groundOwner = nil; M.forceFieldOwned = nil
end
function M.onExtensionUnloaded() M.releaseEffects(nil) end
function M.onInit() setExtensionUnloadMode(M, 'manual') end

M.VERSION = VERSION
return M
