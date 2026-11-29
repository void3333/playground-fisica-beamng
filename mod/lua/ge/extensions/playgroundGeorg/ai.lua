-- Playground: IA dos veículos (participantes escolhidos individualmente, alvo, devolução do volante).
local M = {}
local OWNER = 'ia'
local function S() return extensions.playgroundGeorg_session end
local warned = {}

local MODES = {chase = 'perseguir', flee = 'fugir', follow = 'seguir', random = 'passear', traffic = 'trânsito', stop = 'parar'}
local NEEDS_ROADS = {random = true, traffic = true}

local function emit(data) guihooks.trigger('PlaygroundGeorgAI', data); S().emit() end

-- ids: lista de veículos participantes; targetId: alvo (padrão: carro do jogador).
function M.command(ids, mode, targetId)
  if not MODES[mode] then return emit({ok = false, note = 'Comportamento desconhecido.'}) end
  if type(ids) ~= 'table' or #ids == 0 then return emit({ok = false, note = 'Escolha pelo menos um participante.'}) end
  local player = be:getPlayerVehicleID(0)
  targetId = tonumber(targetId) or player
  local n = 0
  for i, id in ipairs(ids) do
    if i > 20 then break end
    id = tonumber(id)
    if id and getObjectByID(id) and id ~= targetId then
      local v = getObjectByID(id)
      v:queueLuaCommand("input.event('parkingbrake', 0, 1)")
      if S().setAI(OWNER, id, mode, (mode == 'chase' or mode == 'flee' or mode == 'follow') and targetId or nil) then n = n + 1 end
    end
  end
  local note = n .. ' participante(s) agora vão ' .. MODES[mode] .. '.'
  if NEEDS_ROADS[mode] then note = note .. ' Este comportamento precisa de estradas (ex.: Grade Gigante, West Coast).' end
  emit({ok = n > 0, note = n > 0 and note or 'Nenhum participante válido (o alvo não pode participar).'})
end

-- Devolve o volante: desliga a IA (solta acelerador, freio e freio de mão) dos veículos que o mod comandou.
function M.release(id)
  if id then
    id = tonumber(id)
    local v = id and getObjectByID(id)
    if v then v:queueLuaCommand('ai.setMode("disabled")'); v:queueLuaCommand("input.event('parkingbrake', 0, 1)") end
  else
    S().releaseAI(OWNER, true)
  end
  emit({ok = true, note = 'IA desligada. O volante é seu de novo.'})
end

-- Carro do jogador dirigindo sozinho (trânsito) e devolução manual.
function M.playerAI(mode)
  local v = getPlayerVehicle(0)
  if not v then return emit({ok = false, note = 'Entre em um veículo.'}) end
  if mode == 'off' then
    v:queueLuaCommand('ai.setMode("disabled")'); v:queueLuaCommand("input.event('parkingbrake', 0, 1)")
    S().releaseAI(OWNER, true)
    return emit({ok = true, note = 'IA do seu carro desligada. Acelere com as teclas normais.'})
  end
  if not MODES[mode] then return emit({ok = false, note = 'Modo inválido.'}) end
  S().setAI(OWNER, v:getID(), mode, nil)
  emit({ok = true, note = 'Seu carro está no modo ' .. MODES[mode] .. '. Toque em Devolver o volante para dirigir.'})
end

-- Vigia: a IA pode se desligar sozinha (ex.: sem estradas) e deixar o acelerador travado.
local timer = 0
function M.onUpdate(dtReal)
  timer = timer + (dtReal or 0)
  if timer < 1 then return end
  timer = 0
  for i = 0, be:getObjectCount() - 1 do
    local v = be:getObject(i)
    if v and S().aiOf(v:getID()) then
      v:queueLuaCommand("obj:queueGameEngineLua('playgroundGeorg_ai.report(' .. objectId .. ',' .. serialize(ai.mode) .. ')')")
    end
  end
end
function M.report(id, mode)
  local c = S().aiOf(id)
  if not c then return end
  if mode == 'disabled' then
    local v = getObjectByID(id)
    if v then v:queueLuaCommand('ai.setMode("disabled")') end -- zera acelerador e freio
    S().onAiModeChange(id, 'disabled')
    S().forgetAI(id)
    if c.mode ~= 'stop' and not warned[id] then
      warned[id] = true
      emit({ok = false, note = 'A IA do veículo ' .. id .. ' desligou sozinha (sem estradas por perto?). Ele foi parado com segurança.'})
    end
  end
end
function M.onClientEndMission() warned = {} end
function M.onInit() setExtensionUnloadMode(M, 'manual') end
M.dependencies = {'playgroundGeorg_session'}
return M
