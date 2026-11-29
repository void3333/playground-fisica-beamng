-- Playground: caixa de brinquedos. Descobre veículos e objetos reais (oficiais e de mods ativos),
-- gera, duplica e remove apenas o que o mod criou.
local M = {}
local OWNER = 'caixa'

-- Categorias do briefing. Os props oficiais são classificados pela chave do modelo; o restante pelo tipo.
local PROP_CATEGORY = {
  flipramp = 'rampas', metal_ramp = 'rampas', kickplate = 'rampas', large_angletester = 'rampas', large_tilt = 'rampas',
  large_crusher = 'prensas', roof_crush_tester = 'prensas',
  cannon = 'canhoes', large_cannon = 'canhoes',
  barrier = 'barreiras', barrier_plastic = 'barreiras', blockwall = 'barreiras', bollard = 'barreiras', crowdbarrier = 'barreiras',
  delineator = 'barreiras', gate = 'barreiras', tirewall = 'barreiras', wall = 'barreiras', anticut = 'barreiras',
  rallytape = 'barreiras', spikestrip = 'barreiras', rallyflags = 'barreiras', rallysigns = 'barreiras', roadsigns = 'barreiras',
  large_hamster_wheel = 'maquinas', large_roller = 'maquinas', large_spinner = 'maquinas', testroller = 'maquinas',
  weightpad = 'maquinas', flail = 'maquinas', rollover = 'maquinas', trampoline = 'maquinas', suspensionbridge = 'maquinas',
  large_bridge = 'maquinas', inflated_mat = 'maquinas', pressure_ball = 'maquinas',
  ball = 'especiais', dino = 'especiais', unicycle = 'especiais', large_tire = 'especiais', christmas_tree = 'especiais',
}
local CATEGORY_NAMES = {
  carros = 'Carros', caminhoes = 'Caminhões', onibus = 'Ônibus', reboques = 'Reboques', rampas = 'Rampas', prensas = 'Prensas',
  canhoes = 'Canhões', barreiras = 'Barreiras', destrutiveis = 'Objetos destrutíveis', maquinas = 'Máquinas',
  especiais = 'Objetos especiais', mods = 'Conteúdo de mods'
}
M.CATEGORY_NAMES = CATEGORY_NAMES

local function S() return extensions.playgroundGeorg_session end

local function sourceOf(model)
  local agg = model.aggregates and model.aggregates.Source
  if type(agg) == 'table' then
    for k in pairs(agg) do if k == 'BeamNG - Official' then return 'oficial' end end
    return 'mod'
  end
  if model.Source == 'BeamNG - Official' then return 'oficial' end
  return model.Source and 'mod' or 'oficial'
end

local function categoryOf(key, model, source)
  if source == 'mod' then return 'mods' end
  local t = model.Type
  if t == 'Prop' or t == 'Debug' then return PROP_CATEGORY[key] or 'destrutiveis' end
  if t == 'Trailer' then return 'reboques' end
  if model['Body Style'] == 'Bus' or key == 'citybus' then return 'onibus' end
  if t == 'Truck' or t == 'Heavy Machinery' then return 'caminhoes' end
  return 'carros'
end
M.categoryOf = categoryOf

local cache = nil
-- Constrói a lista a partir de core_vehicles (mesma fonte do seletor de veículos do jogo).
function M.scan()
  local list = core_vehicles.getModelList(true)
  local items, counts, keys = {}, {}, {}
  for _, model in ipairs(list and list.models or {}) do
    local key = model.key
    if type(key) == 'string' and model.Type ~= 'Unknown' then
      local source = sourceOf(model)
      local cat = categoryOf(key, model, source)
      local name = model.Name
      if type(name) ~= 'string' or name:find('vehiclesData%.') then name = key end
      items[#items + 1] = {key = key, name = name, brand = model.Brand, type = model.Type, category = cat, source = source,
        preview = model.preview, defaultConfig = model.default_pc}
      counts[cat] = (counts[cat] or 0) + 1
      keys[#keys + 1] = key
    end
  end
  table.sort(items, function(a, b) return a.name:lower() < b.name:lower() end)
  table.sort(keys)
  -- Impressão digital simples do conteúdo: muda quando um modelo é instalado ou removido.
  local h = 5381
  local s = table.concat(keys, ',')
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  cache = {items = items, counts = counts, fingerprint = string.format('%08x', h), total = #items, categories = CATEGORY_NAMES}
  return cache
end

function M.list()
  local data = cache or M.scan()
  guihooks.trigger('PlaygroundGeorgCatalog', data)
end
function M.refresh() cache = nil; M.list() end

local function spawnPose(distance)
  local car = getPlayerVehicle(0)
  if not car then
    local pos = core_camera and core_camera.getPosition and core_camera.getPosition()
    return pos, nil
  end
  local d = car:getDirectionVector(); d = vec3(d.x, d.y, 0):normalized()
  local p = car:getPosition() + d * (distance or 8)
  local ground = be:getSurfaceHeightBelow(vec3(p.x, p.y, p.z + 4))
  if ground then p.z = ground end
  return p, quatFromDir(d, vec3(0, 0, 1))
end

local function report(ok, note, extra)
  local data = {ok = ok, note = note, objects = S().ownedBy(nil)}
  if extra then for k, v in pairs(extra) do data[k] = v end end
  guihooks.trigger('PlaygroundGeorgToybox', data)
  S().emit()
end

function M.spawn(key, config, distance)
  if type(key) ~= 'string' then return report(false, 'Escolha um item.') end
  if not scenetree.theLevelInfo then return report(false, 'Entre em um mapa no modo livre.') end
  local pos, rot = spawnPose(tonumber(distance) or 8)
  local veh, vid = S().spawn(OWNER, key, {config = config, pos = pos, rot = rot, label = key})
  if not veh then
    local why = vid == 'limit' and ('Limite de ' .. S().objectLimit() .. ' objetos do mod atingido. Remova algo ou aumente o limite em Ajustes.')
      or vid == 'missing' and 'Este item não está disponível nesta instalação.' or 'O jogo não conseguiu criar este item.'
    return report(false, why)
  end
  report(true, 'Criado: ' .. key .. ' (nº ' .. vid .. ').', {last = vid})
end

-- Duplica um objeto do mod ou o veículo atual (cópia ao lado, fica registrada como objeto do mod).
function M.duplicate(vid)
  vid = tonumber(vid)
  local src = vid and getObjectByID(vid) or getPlayerVehicle(0)
  if not src then return report(false, 'Nada para duplicar.') end
  local key = src.JBeam or (src.getJBeamFilename and src:getJBeamFilename())
  local info = vid and S().info(vid)
  local d = src:getDirectionVector(); d = vec3(d.x, d.y, 0):normalized()
  local side = vec3(d.y, -d.x, 0)
  local oobb = src:getSpawnWorldOOBB()
  local half = oobb and oobb:getHalfExtents() or vec3(1, 1, 1)
  local p = src:getPosition() + side * (math.max(half.x, half.y) * 2 + 1.5)
  local ground = be:getSurfaceHeightBelow(vec3(p.x, p.y, p.z + 4))
  if ground then p.z = ground end
  local veh, newId = S().spawn(OWNER, key, {config = info and info.config or src.partConfig, pos = p, rot = quatFromDir(d, vec3(0, 0, 1)), label = key})
  if not veh then return report(false, newId == 'limit' and 'Limite de objetos atingido.' or 'Não foi possível duplicar.') end
  report(true, 'Cópia criada ao lado (nº ' .. newId .. ').', {last = newId})
end

function M.remove(vid)
  vid = tonumber(vid)
  if not vid or not S().isOwned(vid) then return report(false, 'Só removo objetos criados pelo mod. Seus carros ficam intactos.') end
  S().remove(vid)
  report(true, 'Removido.')
end
function M.removeAll()
  local n = S().removeOwner(OWNER)
  report(true, n .. ' itens da caixa de brinquedos removidos.')
end

-- Veículos presentes no mapa (para escolher participantes da IA e alvos).
function M.vehicles()
  local out = {}
  local player = be:getPlayerVehicleID(0)
  for i = 0, be:getObjectCount() - 1 do
    local v = be:getObject(i)
    if v then
      local id = v:getID()
      local key = v.JBeam or (v.getJBeamFilename and v:getJBeamFilename()) or '?'
      local m = core_vehicles.getModel(key)
      local t = m and m.model and m.model.Type or '?'
      out[#out + 1] = {id = id, model = key, type = t, player = id == player, owned = S().isOwned(id),
        drivable = t ~= 'Prop' and t ~= 'Trailer' and t ~= 'Debug'}
    end
  end
  guihooks.trigger('PlaygroundGeorgVehicles', {list = out, player = player})
end

function M.onClientStartMission() cache = nil end
function M.onModActivated() cache = nil end
function M.onModDeactivated() cache = nil end
function M.onInit() setExtensionUnloadMode(M, 'manual') end
M.dependencies = {'playgroundGeorg_session'}
return M
