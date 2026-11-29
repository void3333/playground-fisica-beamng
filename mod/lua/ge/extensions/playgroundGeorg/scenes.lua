-- Playground: motor de cenas (experiências com objetos reais).
-- Fases: idle -> preview -> building -> settling -> ready -> running -> done | cancelled | failed
local M = {}
local logTag = 'playgroundGeorg'
local OWNER = 'cena'

-- Dimensões reais (largura, comprimento, altura em metros) medidas no BeamNG.drive 0.40.6.0 com a
-- configuração padrão de cada modelo. Usadas na prévia antes de qualquer objeto existir.
local SIZES = {
  trafficbarrel = {0.76, 0.76, 1.10}, cones = {0.30, 0.30, 0.47}, barrels = {0.59, 0.51, 0.85},
  cardboard_box = {0.62, 0.94, 0.62}, woodcrate = {1.00, 2.00, 1.00}, haybale = {1.17, 1.96, 1.02},
  tirestacks = {0.65, 0.54, 1.23}, blockwall = {2.36, 0.18, 2.36}, marble_block = {3.00, 3.10, 1.77},
  metal_box = {1.00, 1.00, 1.00}, piano = {1.52, 0.59, 1.31}, fridge = {0.66, 0.58, 1.46}, tv = {0.58, 0.47, 0.53},
  couch = {1.20, 0.82, 0.89}, mattress = {1.98, 2.12, 0.28}, woodplanks = {1.00, 3.00, 1.00},
  flipramp = {0.54, 4.40, 1.37}, metal_ramp = {3.00, 10.25, 1.25}, kickplate = {14.0, 7.5, 2.0},
  ball = {1.90, 2.00, 2.00}, cannon = {2.00, 5.22, 2.18}, christmas_tree = {1.90, 1.81, 3.33},
  porta_potty = {1.16, 1.25, 2.38}, trashbin = {0.50, 0.42, 1.11}, dino = {1.53, 1.86, 2.28}, sawhorse = {0.83, 0.85, 0.99},
  tirewall = {5.39, 1.37, 1.52}, wall = {10.4, 0.60, 4.38}, barrier = {3.00, 0.80, 1.10}, barrier_plastic = {1.96, 0.63, 1.06},
  bollard = {0.90, 0.86, 3.92}, crowdbarrier = {2.60, 0.80, 1.13}, steel_coil = {1.31, 1.68, 1.68}, rocks = {1.04, 0.97, 0.91},
  large_tire = {1.74, 1.74, 0.65}, tube = {0.30, 0.30, 1.08}, tub = {0.70, 1.40, 0.61}, chair = {0.51, 0.70, 0.93},
  shipping_container = {2.44, 12.19, 3.16}, trampoline = {10.43, 12.0, 2.0},
  covet = {1.90, 3.92, 1.33}, pessima = {1.96, 4.53, 1.36}, etk800 = {2.02, 4.67, 1.39}, pickup = {2.30, 4.96, 1.72},
  van = {2.40, 5.51, 2.05}, citybus = {3.11, 12.63, 2.99}, us_semi = {2.79, 7.81, 3.49}, autobello = {1.50, 3.49, 1.44},
  vivace = {2.02, 4.35, 1.44}, wigeon = {1.48, 2.78, 1.52}, atv = {1.52, 3.17, 1.48}, roamer = {2.20, 5.02, 1.78},
  midsize = {2.02, 4.82, 1.41}, bx = {1.90, 4.40, 1.27}, dumptruck = {5.31, 9.48, 4.58}
}
-- Tempo de criação medido (ms) e custo por quadro aproximado (ms) para estimar cenas pesadas.
local CAR_TYPES = {Car = true, Truck = true, Bus = true, ['Heavy Machinery'] = true, Automation = true}

local scene = nil      -- estado atual
local last = {phase = 'idle'}

local function S() return extensions.playgroundGeorg_session end
local function emit(data)
  last = data
  guihooks.trigger('PlaygroundGeorgScene', data)
end
local function round1(x) return math.floor(x * 10 + 0.5) / 10 end
local function num(v, a, b, d) v = tonumber(v); if not v or v ~= v then return d end; if v < a then return a end; if v > b then return b end; return v end

-- Gerador determinístico (Park–Miller): idêntico em LuaJIT e Lua 5.3.
local function rng(seed)
  local state = math.floor(num(seed, 1, 2147483646, 12345))
  return function()
    state = (state * 48271) % 2147483647
    return state / 2147483647
  end
end

local function modelExists(key)
  if type(key) ~= 'string' or key == '' then return false end
  local m = core_vehicles.getModel(key)
  return m ~= nil and next(m) ~= nil
end
local function modelType(key)
  local m = core_vehicles.getModel(key)
  return m and m.model and m.model.Type or 'Prop'
end
local function sizeOf(key)
  local s = SIZES[key]
  if s then return s[1], s[2], s[3] end
  return 1.5, 1.5, 1.5
end
M.SIZES = SIZES

-- Escolhe o material: o pedido ou o primeiro substituto existente nesta instalação.
local function resolveMaterial(spec)
  local wanted = spec.material
  if modelExists(wanted) then return wanted, nil end
  for _, alt in ipairs(spec.substitutes or {}) do
    if modelExists(alt) then return alt, 'O material ' .. tostring(wanted) .. ' não está instalado; usando ' .. alt .. '.' end
  end
  return nil, 'Nenhum material desta experiência está instalado (' .. tostring(wanted) .. ').'
end

-- Layout em coordenadas locais: f (frente), s (direita), h (altura), yaw (radianos, 0 = mesma direção do carro).
local function layoutPoints(spec, w, l, h)
  local pts = {}
  local n = math.floor(num(spec.count, 1, 60, 1))
  local gap = num(spec.spacing, 0, 20, 0.3)
  local dist = num(spec.distance, 3, 200, 20)
  local p = spec.pattern
  if p == 'triangle' then
    local row, placed = 0, 0
    while placed < n do
      for j = 0, row do
        if placed >= n then break end
        pts[#pts + 1] = {f = dist + row * (l + gap * 0.8), s = (j - row / 2) * (w + gap), h = 0, yaw = 0}
        placed = placed + 1
      end
      row = row + 1
    end
  elseif p == 'line' then
    for i = 0, n - 1 do pts[#pts + 1] = {f = dist + i * (l + gap), s = 0, h = 0, yaw = 0} end
  elseif p == 'grid' or p == 'stack' then
    local cols = p == 'stack' and 1 or math.floor(num(spec.cols, 1, 12, 3))
    local i = 0
    local level = 0
    while i < n do
      for c = 0, cols - 1 do
        if i >= n then break end
        local offset = (level % 2 == 1 and cols > 1) and 0.5 or 0
        local sc = c - (cols - 1) / 2 + offset
        if not (offset > 0 and c == cols - 1) then
          pts[#pts + 1] = {f = dist, s = sc * (w + 0.04), h = level * (h + 0.03), yaw = 0, air = level > 0}
          i = i + 1
        end
      end
      level = level + 1
    end
  elseif p == 'ring' then
    local radius = num(spec.radius, 3, 60, 12)
    for i = 0, n - 1 do
      local a = (i / n) * 2 * math.pi
      pts[#pts + 1] = {f = dist + math.cos(a) * radius, s = math.sin(a) * radius, h = 0, yaw = a + math.pi}
    end
  elseif p == 'rain' or p == 'scatter' then
    local radius = num(spec.radius, 0, 60, 8)
    local rand = rng(spec.seed or 7)
    local height = p == 'rain' and num(spec.height, 2, 120, 25) or 0
    for i = 0, n - 1 do
      local a, r = rand() * 2 * math.pi, math.sqrt(rand()) * radius
      -- Na chuva cada objeto nasce inclinado (determinístico pela seed) para girar ao cair.
      local tilt = p == 'rain' and {x = rand() - 0.5, y = rand() - 0.5} or nil
      pts[#pts + 1] = {f = dist + math.cos(a) * r, s = math.sin(a) * r, h = height + (p == 'rain' and i * (h + 1.5) or 0),
        yaw = rand() * 2 * math.pi, air = p == 'rain', tilt = tilt}
    end
  elseif p == 'pair' then
    local half = (l + gap) / 2
    pts[#pts + 1] = {f = dist - half, s = 0, h = 0, yaw = 0}
    pts[#pts + 1] = {f = dist + half, s = 0, h = 0, yaw = math.pi}
  else -- single
    for i = 0, n - 1 do pts[#pts + 1] = {f = dist + i * (l + gap), s = 0, h = num(spec.height, 0, 120, 0), yaw = num(spec.yaw, -7, 7, 0), air = (spec.height or 0) > 0} end
  end
  return pts
end
M.layoutPoints = layoutPoints

local function worldPoint(origin, d, r, pt)
  return vec3(origin.x + d.x * pt.f + r.x * pt.s, origin.y + d.y * pt.f + r.y * pt.s, origin.z)
end
local function yawDir(d, r, yaw)
  local c, s = math.cos(yaw), math.sin(yaw)
  return vec3(d.x * c + r.x * s, d.y * c + r.y * s, 0)
end

-- Validação da especificação vinda da interface (nunca confiar nos valores).
local PATTERNS = {triangle = true, line = true, grid = true, stack = true, ring = true, rain = true, scatter = true, pair = true, single = true, none = true}
local EFFECTS = {vortex = true, repel = true, tornado = true, shockwave = true, freeze = true, catapult = true, rocket = true, hover = true,
  brake = true, magnet = true}
local MEASURES = {knocked = true, moved = true, peak = true, distance = true, gathered = true, flipped = true, gap = true, survive = true, objectPeak = true, speed = true}
local function sanitize(raw)
  if type(raw) ~= 'table' then return nil, 'Cena inválida.' end
  local spec = {
    id = tostring(raw.id or 'livre'):sub(1, 60), name = tostring(raw.name or 'Experiência'):sub(1, 80),
    pattern = PATTERNS[raw.pattern] and raw.pattern or 'none',
    material = type(raw.material) == 'string' and raw.material:sub(1, 64) or nil,
    config = type(raw.config) == 'string' and raw.config:sub(1, 64) or nil,
    substitutes = {}, count = math.floor(num(raw.count, 0, 60, 0)),
    spacing = num(raw.spacing, 0, 20, 0.3), distance = num(raw.distance, 3, 200, 20), cols = num(raw.cols, 1, 12, 3),
    radius = num(raw.radius, 0, 60, 8), height = num(raw.height, 0, 120, 0), seed = math.floor(num(raw.seed, 1, 2147483646, 7)),
    yaw = num(raw.yaw, -7, 7, 0),
    gravity = raw.gravity ~= nil and num(raw.gravity, -30, 10, -9.81) or nil,
    time = raw.time ~= nil and num(raw.time, 0.01, 1, 1) or nil,
    friction = raw.friction ~= nil and num(raw.friction, 0.05, 3, 1) or nil,
    effect = EFFECTS[raw.effect] and raw.effect or nil, effectDelay = num(raw.effectDelay, 0, 30, 0),
    effectPower = num(raw.effectPower, 0.1, 3, 1),
    measure = MEASURES[raw.measure] and raw.measure or 'moved', goal = num(raw.goal, 0, 100000, 0),
    duration = num(raw.duration, 2, 120, 12), mode = raw.mode == 'prepare' and 'prepare' or 'execute',
    unit = type(raw.unit) == 'string' and raw.unit:sub(1, 12) or nil, lowerIsBetter = raw.lowerIsBetter == true,
  }
  if type(raw.substitutes) == 'table' then
    for i, s in ipairs(raw.substitutes) do if i <= 6 and type(s) == 'string' then spec.substitutes[#spec.substitutes + 1] = s:sub(1, 64) end end
  end
  if type(raw.launch) == 'table' then
    spec.launch = {speed = num(raw.launch.speed, 0, 5000, 40), up = num(raw.launch.up, -60, 80, 0),
      target = raw.launch.target == 'objects' and 'objects' or 'player'}
    local cap = S().settings.experimental and 5000 or 288
    if spec.launch.speed > cap then spec.launch.speed = cap; spec.capped = true end
  end
  if type(raw.ai) == 'table' then
    local modes = {chase = true, flee = true, follow = true, stop = true}
    spec.ai = {mode = modes[raw.ai.mode] and raw.ai.mode or 'chase'}
  end
  if spec.pattern == 'none' then spec.count = 0 end
  return spec
end
M.sanitize = sanitize

-- Prévia -------------------------------------------------------------------------------------------------
local function playerPose()
  local car = getPlayerVehicle(0)
  if not car then return nil end
  local d = car:getDirectionVector(); d = vec3(d.x, d.y, 0)
  local len = math.sqrt(d.x * d.x + d.y * d.y)
  if len < 0.01 then d = vec3(0, 1, 0) else d = vec3(d.x / len, d.y / len, 0) end
  return car, vec3(car:getPosition()), d, vec3(d.y, -d.x, 0)
end

function M.prepare(raw)
  if scene and (scene.phase == 'building' or scene.phase == 'settling' or scene.phase == 'running') then emit(last); return end
  if scene and scene.objects and #scene.objects > 0 then M.clear(true) end
  local spec, err = sanitize(raw)
  if not spec then emit({phase = 'failed', note = err}); return end
  if not scenetree.theLevelInfo then emit({phase = 'failed', note = 'Entre no modo livre em um mapa.'}); return end
  local car, origin, d, r = playerPose()
  if not car then emit({phase = 'failed', note = 'Entre em um veículo para montar a experiência.'}); return end

  local notes, warnings = {}, {}
  local material = nil
  if spec.count > 0 then
    local note
    material, note = resolveMaterial(spec)
    if not material then emit({phase = 'failed', id = spec.id, note = note}); return end
    if note then notes[#notes + 1] = note end
  end
  local w, l, h = sizeOf(material)
  local pts = spec.count > 0 and layoutPoints(spec, w, l, h) or {}
  local isCar = material and CAR_TYPES[modelType(material)] or false
  local limit = S().objectLimit()
  if #pts > limit then
    emit({phase = 'failed', id = spec.id, note = 'A cena pede ' .. #pts .. ' objetos e o limite atual é ' .. limit .. '. Aumente o limite em Ajustes ou reduza a quantidade.'})
    return
  end
  if S().count(nil) + #pts > limit then
    warnings[#warnings + 1] = 'Já existem ' .. S().count(nil) .. ' objetos do mod; limpe a caixa de brinquedos antes.'
  end

  -- Espaço livre: raios estáticos ao longo do corredor e altura do chão de cada ponto.
  local far = 0
  for _, pt in ipairs(pts) do far = math.max(far, pt.f + l) end
  local eye = vec3(origin.x, origin.y, origin.z + 0.8)
  local blocked = false
  if far > 0 and castRayStatic then
    for _, side in ipairs({-1, 0, 1}) do
      local width = 0
      for _, pt in ipairs(pts) do width = math.max(width, math.abs(pt.s) + w / 2) end
      local start = eye + r * (side * math.min(width, 6))
      local hit = castRayStatic(start, d, far + 2)
      if hit and hit < far + 1 then blocked = round1(hit); break end
    end
  end
  if blocked then
    emit({phase = 'failed', id = spec.id, note = 'Sem espaço à frente: há um obstáculo a ' .. blocked .. ' m e a cena precisa de ' .. round1(far + 1) .. ' m. Vire o carro para uma área aberta e prepare de novo.'})
    return
  end
  local world = {}
  for i, pt in ipairs(pts) do
    local wp = worldPoint(origin, d, r, pt)
    local ground = be:getSurfaceHeightBelow(vec3(wp.x, wp.y, origin.z + 4 + pt.h))
    if not ground or ground < origin.z - 6 or ground > origin.z + 4 then
      emit({phase = 'failed', id = spec.id, note = 'O chão do ponto ' .. i .. ' é irregular ou está fora do mapa. Procure uma área plana (ex.: Grade, Pequena, Pura).'})
      return
    end
    wp.z = ground + pt.h + (pt.air and 0.05 or 0)
    local upv = vec3(0, 0, 1)
    if pt.tilt then upv = vec3(pt.tilt.x * 1.6, pt.tilt.y * 1.6, 1):normalized() end
    world[i] = {pos = wp, dir = yawDir(d, r, pt.yaw), up = upv, air = pt.air}
  end

  local cars = isCar and #pts or 0
  local props = #pts - cars
  local buildSeconds = round1(cars * 1.3 + props * 0.16 + (#pts > 0 and 0.4 or 0))
  local frameCost = round1(cars * 0.5 + props * 0.05)
  local heavy = cars > 6 or #pts > S().settings.heavyThreshold + 4 or (spec.launch and spec.launch.speed > 288)
  if spec.capped then warnings[#warnings + 1] = 'Velocidade limitada a 288 km/h; ative o modo experimental em Ajustes para ir além.' end
  if spec.ai then notes[#notes + 1] = 'Os participantes usam a IA do jogo. Em mapas sem estradas, apenas perseguir, fugir e seguir funcionam.' end

  scene = {phase = 'preview', spec = spec, material = material, points = world, origin = origin, dir = d, right = r,
    startRot = quatFromDir(d, vec3(0, 0, 1)), playerId = car:getID(), objects = {}, heavy = heavy, notes = notes, warnings = warnings,
    size = {w, l, h}}
  local local2d = {}
  for i, pt in ipairs(pts) do local2d[i] = {f = round1(pt.f), s = round1(pt.s), h = round1(pt.h)} end
  emit({phase = 'preview', id = spec.id, name = spec.name, material = material, count = #pts, cars = cars, points = local2d,
    size = {w, l, h}, buildSeconds = buildSeconds, frameCost = frameCost, heavy = heavy, notes = notes, warnings = warnings,
    far = round1(far), mode = spec.mode, measure = spec.measure, goal = spec.goal, unit = spec.unit})
end

-- Montagem ---------------------------------------------------------------------------------------------------
local function fail(note)
  local s = scene
  if s then S().cancelTasks(OWNER); S().removeOwner(OWNER); S().releaseEffects(OWNER) end
  scene = s and {phase = 'failed', spec = s.spec, objects = {}} or nil
  emit({phase = 'failed', id = s and s.spec.id, note = note})
end

local function afterBuild()
  local s = scene
  s.phase = 'settling'
  emit({phase = 'settling', id = s.spec.id, count = #s.objects})
  S().after(OWNER, 1.2, function()
    if scene ~= s then return end
    M.capture()
    if s.spec.mode == 'execute' then M.launch() end
  end, 'sim')
end

function M.build(confirmed)
  local s = scene
  if not s or s.phase ~= 'preview' then emit(last); return end
  if s.heavy and not confirmed then
    emit({phase = 'preview', id = s.spec.id, needsConfirm = true, note = 'Cena pesada: confirme para montar.', heavy = true,
      count = #s.points, material = s.material, notes = s.notes, warnings = s.warnings})
    return
  end
  local car = getPlayerVehicle(0)
  if not car or car:getID() ~= s.playerId then fail('O veículo mudou depois da prévia. Prepare de novo.'); return end
  s.phase = 'building'
  s.objects = {}
  local i = 0
  local total = #s.points
  if total == 0 then afterBuild(); return end
  local function step()
    if scene ~= s or s.phase ~= 'building' then return end
    i = i + 1
    local pt = s.points[i]
    local veh, vid = S().spawn(OWNER, s.material, {config = s.spec.config, pos = pt.pos, rot = quatFromDir(pt.dir, pt.up or vec3(0, 0, 1)), cling = not pt.air, label = s.material})
    if not veh then
      local why = vid == 'limit' and 'O limite de objetos foi atingido.' or ('O jogo não conseguiu criar ' .. tostring(s.material) .. '.')
      fail('Montagem interrompida no objeto ' .. i .. ' de ' .. total .. '. ' .. why .. ' Nada ficou para trás.')
      return
    end
    s.objects[#s.objects + 1] = {id = vid}
    emit({phase = 'building', id = s.spec.id, built = i, total = total, material = s.material})
    if i >= total then afterBuild() else S().after(OWNER, 0.12, step, 'real') end
  end
  emit({phase = 'building', id = s.spec.id, built = 0, total = total, material = s.material})
  S().after(OWNER, 0.05, step, 'real')
end

-- Linha de base: posições e orientação depois que os objetos se acomodam.
function M.capture()
  local s = scene
  if not s then return end
  for _, o in ipairs(s.objects) do
    local v = getObjectByID(o.id)
    if v then
      local p = v:getPosition()
      o.base = vec3(p.x, p.y, p.z); o.peak = 0; o.removed = false
    else o.removed = true end
  end
  local car = getObjectByID(s.playerId)
  if car then s.carBase = vec3(car:getPosition()) end
  s.phase = 'ready'; s.elapsed = 0; s.peak = 0; s.minGap = nil; s.caughtAt = nil; s.samples = {}; s.maxSpeed = 0
  if s.spec.ai then
    for _, o in ipairs(s.objects) do S().setAI(OWNER, o.id, s.spec.ai.mode, s.playerId) end
  end
  emit({phase = 'ready', id = s.spec.id, mode = s.spec.mode, count = #s.objects, measure = s.spec.measure, goal = s.spec.goal})
end

-- Ações e efeitos ---------------------------------------------------------------------------------------------
local function addVel(v, x, y, z) v:applyClusterVelocityScaleAdd(v:getRefNodeId(), 1, x, y, z) end
local function center(s) return s.origin + s.dir * s.spec.distance end

local function startEffect(s)
  local e, power = s.spec.effect, s.spec.effectPower
  if not e then return end
  local c = center(s)
  if e == 'vortex' or e == 'repel' then
    local mass = (e == 'vortex' and 3e13 or -6e13) * power
    for _, o in ipairs(s.objects) do S().setPlanet(OWNER, o.id, c.x, c.y, c.z + 1, 5, mass) end
  elseif e == 'tornado' then
    S().during(OWNER, s.spec.duration, function(dt)
      for _, o in ipairs(s.objects) do
        local v = getObjectByID(o.id)
        if v then
          local p = v:getPosition()
          local rx, ry = p.x - c.x, p.y - c.y
          local dist = math.sqrt(rx * rx + ry * ry)
          if dist < 30 and v:getVelocity():length() < 30 then
            local k = dt * 9 * power
            local tx, ty = -ry / math.max(dist, 0.5), rx / math.max(dist, 0.5)
            local lift = p.z - c.z < 18 and 11 or 0
            addVel(v, (tx * 1.0 - rx / math.max(dist, 0.5) * 0.35) * k, (ty * 1.0 - ry / math.max(dist, 0.5) * 0.35) * k, lift * dt * power)
          end
        end
      end
    end)
  elseif e == 'shockwave' then
    local car = getObjectByID(s.playerId)
    local src = car and car:getPosition() or c
    for _, o in ipairs(s.objects) do
      local v = getObjectByID(o.id)
      if v then
        local p = v:getPosition()
        local rel = p - src
        local dist = math.max(rel:length(), 0.5)
        if dist < 40 then
          local k = 22 * power * (1 - dist / 40)
          addVel(v, rel.x / dist * k, rel.y / dist * k, k * 0.6)
        end
      end
    end
  elseif e == 'freeze' then
    for _, o in ipairs(s.objects) do S().freeze(OWNER, o.id, true) end
  elseif e == 'catapult' then
    local sp = (s.spec.launch and s.spec.launch.speed or 40) / 3.6
    local up = s.spec.launch and s.spec.launch.up or 10
    for _, o in ipairs(s.objects) do
      local v = getObjectByID(o.id)
      if v then addVel(v, s.dir.x * sp, s.dir.y * sp, up) end
    end
  elseif e == 'rocket' then
    local car = getObjectByID(s.playerId)
    if car then
      car:queueLuaCommand("input.event('parkingbrake', 0, 1)")
      S().during(OWNER, 3, function(dt)
        local v = getObjectByID(s.playerId)
        if v then local f = v:getDirectionVector(); local a = 25 * power * dt; addVel(v, f.x * a, f.y * a, f.z * a) end
      end)
    end
  elseif e == 'hover' then
    local car = getObjectByID(s.playerId)
    if car then car:queueLuaCommand("input.event('parkingbrake', 0, 1)") end
    S().during(OWNER, s.spec.duration, function(dt)
      local v = getObjectByID(s.playerId)
      if v then addVel(v, 0, 0, -core_environment.getGravity() * dt) end
    end)
  elseif e == 'brake' then
    -- Freio total + freio de mão, como a criança faria; mede a derrapagem até parar.
    local v = getObjectByID(s.playerId)
    if v then v:queueLuaCommand("input.event('brake', 1, 1); input.event('parkingbrake', 1, 1)") end
    s.brakeFrom = v and vec3(v:getPosition()) or nil
    S().after(OWNER, s.spec.duration - s.spec.effectDelay - 0.1, function()
      local o = getObjectByID(s.playerId)
      if o then o:queueLuaCommand("input.event('brake', 0, 1)") end
    end)
  elseif e == 'magnet' then
    local ff = gameplay_forceField
    if not ff then extensions.load('gameplay_forceField'); ff = gameplay_forceField end
    if ff then
      if ff.isActive() then ff.deactivate(true) end
      ff.setForceMultiplier(-0.5 * power); ff.activate(); S().forceFieldOwned = true
      s.magnet = true
    end
  end
end

function M.launch()
  local s = scene
  if not s or s.phase ~= 'ready' then emit(last); return end
  local car = getObjectByID(s.playerId)
  if not car then M.finish('O carro do jogador sumiu.'); return end
  s.phase = 'running'; s.elapsed = 0
  if s.spec.gravity then S().setGravity(OWNER, s.spec.gravity) end
  if s.spec.time then S().setTime(OWNER, s.spec.time) end
  if s.spec.friction then S().setGroundFriction(OWNER, s.spec.friction) end
  -- Se a IA estiver dirigindo o carro do jogador (ex.: trânsito ligado antes), ela seguraria o lançamento.
  car:queueLuaCommand("if ai and ai.mode ~= 'disabled' then ai.setMode('disabled') end")
  local L = s.spec.launch
  if L and L.target == 'player' then
    car:queueLuaCommand("input.event('parkingbrake', 0, 1)")
    local sp = L.speed / 3.6
    car:applyClusterVelocityScaleAdd(car:getRefNodeId(), 0, s.dir.x * sp, s.dir.y * sp, L.up)
    s.requested = L.speed
  end
  if s.spec.effectDelay > 0 then S().after(OWNER, s.spec.effectDelay, function() if scene == s and s.phase == 'running' then startEffect(s) end end, 'sim')
  else startEffect(s) end
  emit({phase = 'running', id = s.spec.id, left = s.spec.duration, value = 0, requested = s.requested})
end

-- Medição ----------------------------------------------------------------------------------------------------
local function evaluate(s)
  local knocked, moved, maxMoved, gathered, flipped, present, objPeak = 0, 0, 0, 0, 0, 0, 0
  local c = center(s)
  for _, o in ipairs(s.objects) do
    local v = (not o.removed) and getObjectByID(o.id) or nil
    if v and o.base then
      present = present + 1
      local p = v:getPosition()
      local dx, dy = p.x - o.base.x, p.y - o.base.y
      local m = math.sqrt(dx * dx + dy * dy)
      local up = v:getDirectionVectorUp().z
      if up < 0.8 or m > 0.75 then knocked = knocked + 1 end
      if up < 0.3 then flipped = flipped + 1 end
      moved = moved + m; maxMoved = math.max(maxMoved, m)
      local cx, cy = p.x - c.x, p.y - c.y
      if math.sqrt(cx * cx + cy * cy) < 6 then gathered = gathered + 1 end
      o.peak = math.max(o.peak or 0, p.z - o.base.z)
      objPeak = math.max(objPeak, o.peak)
    end
  end
  return {knocked = knocked, moved = round1(moved), maxMoved = round1(maxMoved), gathered = gathered, flipped = flipped,
    present = present, removed = #s.objects - present, objectPeak = round1(objPeak)}
end

local function metric(s, ev)
  local m = s.spec.measure
  if m == 'knocked' then return ev.knocked, 'objetos' end
  if m == 'moved' then return ev.moved, 'm' end
  if m == 'gathered' then return ev.gathered, 'objetos' end
  if m == 'flipped' then return ev.flipped, 'capotados' end
  if m == 'objectPeak' then return ev.objectPeak, 'm' end
  if m == 'peak' then return round1(s.peak), 'm' end
  if m == 'distance' then return round1(s.distance or 0), 'm' end
  if m == 'speed' then return math.floor((s.maxSpeed or 0) * 3.6 + 0.5), 'km/h' end
  if m == 'gap' then return round1(s.gap or 0), 'm' end
  if m == 'survive' then return round1(s.caughtAt or s.elapsed), 's' end
  return 0, ''
end

local function stopMagnet(s)
  if s and s.magnet then
    s.magnet = nil
    if gameplay_forceField and gameplay_forceField.isActive() then gameplay_forceField.deactivate(true) end
    S().forceFieldOwned = nil
  end
end

function M.finish(note)
  local s = scene
  if not s or (s.phase ~= 'running' and s.phase ~= 'ready') then return end
  local ev = evaluate(s)
  local value, unit = metric(s, ev)
  s.phase = 'done'
  stopMagnet(s)
  S().cancelTasks(OWNER)
  S().releasePlanets(OWNER); S().releaseFrozen(OWNER)
  S().releaseGravity(OWNER); S().releaseTime(OWNER); S().releaseGround(OWNER)
  -- Participantes de IA param no fim, sem tocar no carro do jogador.
  for _, o in ipairs(s.objects) do local v = getObjectByID(o.id); if v and S().aiOf(o.id) then v:queueLuaCommand('ai.setMode("disabled")') end end
  S().releaseAI(OWNER, true)
  local goal = s.spec.goal
  local reached = goal > 0 and (s.spec.lowerIsBetter and value <= goal or (not s.spec.lowerIsBetter and value >= goal)) or false
  local car = getObjectByID(s.playerId)
  emit({phase = 'done', id = s.spec.id, value = value, unit = s.spec.unit or unit, goal = goal, reached = reached, details = ev,
    requested = s.requested, achieved = s.maxSpeed and math.floor(s.maxSpeed * 3.6 + 0.5) or nil, note = note,
    samples = s.samples, playerPresent = car ~= nil})
end

function M.onUpdate(dtReal, dtSim)
  local s = scene
  if not s then return end
  if s.phase == 'preview' and debugDrawer and ColorF then
    local ok = pcall(function()
      local col = ColorF(1, 0.6, 0.15, 0.45)
      for _, pt in ipairs(s.points) do debugDrawer:drawSphere(pt.pos + vec3(0, 0, s.size[3] * 0.5), math.max(0.25, math.min(s.size[1], s.size[2]) * 0.5), col) end
    end)
    if not ok then s.noDraw = true end
    return
  end
  if s.phase ~= 'running' and s.phase ~= 'ready' then return end
  local car = getObjectByID(s.playerId)
  if not car then M.finish('O carro do jogador sumiu.'); return end
  local p = car:getPosition()
  if s.carBase then
    local dx, dy = p.x - s.carBase.x, p.y - s.carBase.y
    s.distance = math.sqrt(dx * dx + dy * dy)
    s.peak = math.max(s.peak or 0, p.z - s.carBase.z)
  end
  local speed = car:getVelocity():length()
  if s.phase == 'ready' then
    -- No modo "Prepare para mim" a medição começa quando a criança arranca.
    if speed > 2 then s.phase = 'running'; s.elapsed = 0; emit({phase = 'running', id = s.spec.id, left = s.spec.duration, value = 0}) end
    return
  end
  s.maxSpeed = math.max(s.maxSpeed or 0, speed)
  s.elapsed = s.elapsed + (dtSim or 0)
  if s.spec.ai then
    local nearest = nil
    for _, o in ipairs(s.objects) do
      local v = getObjectByID(o.id)
      if v then local g = (v:getPosition() - p):length(); nearest = nearest and math.min(nearest, g) or g end
    end
    s.gap = nearest or 0
    if s.spec.measure == 'survive' and nearest and nearest < 3.2 and not s.caughtAt then s.caughtAt = s.elapsed end
  end
  s.uiTime = (s.uiTime or 0) + (dtReal or 0)
  if s.uiTime >= 0.15 then
    s.uiTime = 0
    local ev = evaluate(s)
    local value = metric(s, ev)
    if #s.samples < 60 then s.samples[#s.samples + 1] = value end
    emit({phase = 'running', id = s.spec.id, left = round1(math.max(0, s.spec.duration - s.elapsed)), value = value, details = ev,
      requested = s.requested, speedKmh = math.floor(speed * 3.6 + 0.5), paused = simTimeAuthority.getPause()})
  end
  if s.elapsed >= s.spec.duration or (s.spec.measure == 'survive' and s.caughtAt) then M.finish() end
end

-- Repetir, limpar, cancelar -----------------------------------------------------------------------------------
function M.replay()
  local s = scene
  if not s or (s.phase ~= 'done' and s.phase ~= 'ready') then emit(last); return end
  local car = getObjectByID(s.playerId)
  if not car then emit({phase = 'failed', note = 'O carro original não existe mais. Prepare de novo.'}); return end
  S().cancelTasks(OWNER); S().releaseEffects(OWNER); S().removeOwner(OWNER)
  -- Volta à largada e conserta o carro (como o reset do jogo), apenas neste pedido explícito.
  if spawn and spawn.safeTeleport then
    spawn.safeTeleport(car, s.origin, s.startRot, true, nil, false, nil, true)
  end
  s.phase = 'preview'; s.objects = {}; s.samples = {}
  M.build(true)
end

function M.clear(silent)
  local s = scene
  stopMagnet(s)
  S().cancelTasks(OWNER)
  S().releaseEffects(OWNER)
  local n = S().removeOwner(OWNER)
  scene = nil
  if not silent then emit({phase = 'idle', removed = n, note = n > 0 and ('Removidos ' .. n .. ' objetos da cena.') or nil, id = s and s.spec.id}) end
  return n
end

function M.abort(reason)
  if not scene then return end
  local id = scene.spec and scene.spec.id
  local n = M.clear(true)
  emit({phase = 'cancelled', id = id, removed = n, note = reason or 'Experiência encerrada.'})
end
function M.cancel() M.abort('Experiência encerrada. Objetos da cena removidos e ajustes restaurados.') end
function M.status() guihooks.trigger('PlaygroundGeorgScene', last) end
function M.sizes() return SIZES end

function M.onVehicleDestroyed(vid)
  local s = scene
  if not s then return end
  for _, o in ipairs(s.objects or {}) do if o.id == vid then o.removed = true end end
end
function M.onVehicleSwitched()
  local s = scene
  if s and s.phase == 'running' then M.finish('Veículo trocado durante a tentativa.') end
end
function M.onVehicleResetted(vid)
  local s = scene
  if s and s.phase == 'running' and vid == s.playerId then M.finish('Carro reiniciado durante a tentativa.') end
end
function M.onClientEndMission()
  if scene then scene = nil; emit({phase = 'cancelled', note = 'Mapa trocado: a cena foi encerrada.'}) end
end
function M.onInit() setExtensionUnloadMode(M, 'manual') end
M.dependencies = {'playgroundGeorg_session'}
return M
