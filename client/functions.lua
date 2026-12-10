--[[
    Vyron Core (Vyron-core) - Funciones y Utilidades del Cliente
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.PlayerData = VyronCore.PlayerData or {}
VyronCore.Functions = VyronCore.Functions or {}
VyronCore.ServerCallbacks = VyronCore.ServerCallbacks or {}
VyronCore.ClientCallbacks = VyronCore.ClientCallbacks or {}

-- Acceso público al núcleo desde cliente
exports('GetCoreObject', function()
    return VyronCore
end)

-- ============================================================================
-- SISTEMA DE CALLBACKS (CLIENTE <-> SERVIDOR)
-- ============================================================================

---Registra un callback en cliente que puede ser invocado desde servidor
---@param name string
---@param cb function
function VyronCore.Functions.CreateClientCallback(name, cb)
    VyronCore.ClientCallbacks[name] = cb
end

---Invoca un callback del servidor (soporta callback asíncrono o retorno síncrono con await)
---@param name string
---@param ... any
---@return any
function VyronCore.Functions.TriggerCallback(name, ...)
    local cb = nil
    local args = { ... }

    if VyronCore.Shared.IsFunction(args[1]) then
        cb = args[1]
        table.remove(args, 1)
    end

    VyronCore.ServerCallbacks[name] = {
        callback = cb,
        promise = promise.new()
    }

    TriggerServerEvent('VyronCore:Server:TriggerCallback', name, table.unpack(args))

    if cb == nil then
        Citizen.Await(VyronCore.ServerCallbacks[name].promise)
        local value = VyronCore.ServerCallbacks[name].promise.value
        VyronCore.ServerCallbacks[name] = nil
        return value
    end
end

---Envía un volcado de depuración al servidor
---@param tbl any
---@param indent? number
function VyronCore.Debug(tbl, indent)
    TriggerServerEvent('VyronCore:Server:Debug', tbl, indent, GetInvokingResource() or 'Vyron-core')
end

-- ============================================================================
-- JUGADOR Y NOTIFICACIONES (CONECTADO A VYRON_LIB)
-- ============================================================================

---Obtiene los datos del jugador local
---@param cb? fun(PlayerData: table)
---@return table
function VyronCore.Functions.GetPlayerData(cb)
    if not cb then return VyronCore.PlayerData end
    cb(VyronCore.PlayerData)
end

---Obtiene las coordenadas vector4 (x, y, z, heading) de una entidad
---@param entity number
---@return vector4
function VyronCore.Functions.GetCoords(entity)
    local coords = GetEntityCoords(entity)
    return vector4(coords.x, coords.y, coords.z, GetEntityHeading(entity))
end

---Devuelve el nombre completo del personaje activo
---@return string
function VyronCore.Functions.GetName()
    local charinfo = VyronCore.PlayerData.charinfo
    if not charinfo then return GetPlayerName(PlayerId()) end
    return ('%s %s'):format(charinfo.firstname or '', charinfo.lastname or '')
end

---Comprueba si el jugador posee uno o varios ítems en su inventario
---@param items string|string[]
---@param amount? number
---@return boolean
function VyronCore.Functions.HasItem(items, amount)
    if GetResourceState('Vyron_inventory') == 'started' then
        return exports['Vyron_inventory']:HasItem(items, amount)
    end

    amount = tonumber(amount) or 1
    local itemList = VyronCore.PlayerData.items or {}

    if type(items) == 'string' then
        local target = items:lower()
        for _, v in pairs(itemList) do
            if v.name == target and (v.amount or 0) >= amount then
                return true
            end
        end
        return false
    elseif type(items) == 'table' then
        for _, reqItem in pairs(items) do
            local target = reqItem:lower()
            local found = false
            for _, v in pairs(itemList) do
                if v.name == target and (v.amount or 0) >= amount then
                    found = true
                    break
                end
            end
            if not found then return false end
        end
        return true
    end

    return false
end

---Envía una notificación usando la interfaz nativa de Vyron_lib
---@param text string|table
---@param texttype? 'info'|'success'|'error'|'warning'|'default'
---@param length? number
function VyronCore.Functions.Notify(text, texttype, length)
    local payload = type(text) == 'table' and text or {
        title = (VyronConfig.Server and VyronConfig.Server.name) or 'Vyron Core',
        description = text,
        type = texttype or 'info',
        duration = length or (VyronConfig.Notify and VyronConfig.Notify.duration) or 4500
    }

    if vyron and vyron.notify then
        vyron.notify(payload)
    elseif GetResourceState('Vyron_lib') == 'started' then
        exports['Vyron_lib']:notify(payload)
    end
end

---Ejecuta una barra de progreso usando Vyron_lib (si está disponible)
function VyronCore.Functions.Progressbar(name, label, duration, useWhileDead, canCancel, disableControls, animation, prop, propTwo, onFinish, onCancel)
    if vyron and vyron.progressBar then
        local ok = vyron.progressBar({
            duration = duration,
            label = label,
            useWhileDead = useWhileDead,
            canCancel = canCancel,
            disable = disableControls,
            anim = animation,
            prop = prop
        })
        if ok then
            if onFinish then onFinish() end
        else
            if onCancel then onCancel() end
        end
    elseif GetResourceState('Vyron_lib') == 'started' and exports['Vyron_lib'].progressBar then
        local ok = exports['Vyron_lib']:progressBar({
            duration = duration,
            label = label,
            useWhileDead = useWhileDead,
            canCancel = canCancel,
            disable = disableControls,
            anim = animation,
            prop = prop
        })
        if ok then
            if onFinish then onFinish() end
        else
            if onCancel then onCancel() end
        end
    else
        Wait(duration or 1000)
        if onFinish then onFinish() end
    end
end

-- ============================================================================
-- ANIMACIONES, MODELOS Y UTILIDADES DE PED
-- ============================================================================
function VyronCore.Functions.RequestAnimDict(animDict, timeout)
    timeout = timeout or 5000
    if HasAnimDictLoaded(animDict) then return true, animDict end
    if not DoesAnimDictExist(animDict) then
        print(('^1[Vyron-core] El diccionario de animaciones no existe: %s^0'):format(tostring(animDict)))
        return false, animDict
    end

    RequestAnimDict(animDict)
    local deadline = GetGameTimer() + timeout
    while not HasAnimDictLoaded(animDict) and deadline > GetGameTimer() do
        Wait(0)
    end
    return HasAnimDictLoaded(animDict), animDict
end

function VyronCore.Functions.PlayAnim(animDict, animName, upperbodyOnly, duration)
    if type(animDict) ~= 'string' or type(animName) ~= 'string' then return false end
    local loaded = VyronCore.Functions.RequestAnimDict(animDict)
    if not loaded then return false end

    local flags = upperbodyOnly and 16 or 0
    local runTime = duration or -1
    if runTime == -1 then flags = 49 end

    local ped = PlayerPedId()
    TaskPlayAnim(ped, animDict, animName, 8.0, 8.0, runTime, flags, 0, true, true, true)
    Wait(10)

    local animDuration = GetAnimDuration(animDict, animName)
    if animDuration == 0 then return false end

    local fullMs = animDuration * 1000
    local waitMs = duration and math.min(duration, fullMs) or fullMs
    Wait(waitMs)
    RemoveAnimDict(animDict)
    return animDuration
end

function VyronCore.Functions.LoadAnimSet(animSet, timeout)
    timeout = timeout or 5000
    if HasAnimSetLoaded(animSet) then return true, animSet end
    RequestAnimSet(animSet)
    local deadline = GetGameTimer() + timeout
    while not HasAnimSetLoaded(animSet) and deadline > GetGameTimer() do
        Wait(0)
    end
    return HasAnimSetLoaded(animSet), animSet
end

function VyronCore.Functions.LookAtEntity(entity, timeout, speed)
    if not DoesEntityExist(entity) or type(entity) ~= 'number' then return end
    speed = math.min(type(speed) == 'number' and speed or 2.0, 5.0)
    timeout = math.min(type(timeout) == 'number' and timeout or 2000, 5000)

    local ped = PlayerPedId()
    local playerPos = GetEntityCoords(ped)
    local targetPos = GetEntityCoords(entity)
    local targetHeading = GetHeadingFromVector_2d(targetPos.x - playerPos.x, targetPos.y - playerPos.y)
    local endTime = GetGameTimer() + timeout

    while endTime > GetGameTimer() do
        local currentHeading = GetEntityHeading(ped)
        local diff = targetHeading - currentHeading
        if 2.0 > math.abs(diff) then break end
        if -180.0 > diff then diff += 360.0 elseif diff > 180.0 then diff -= 360.0 end

        local turnSpeed = speed + (2.5 - speed) * (1.0 - math.abs(diff) / 180.0)
        SetEntityHeading(ped, diff > 0 and (currentHeading + turnSpeed) or (currentHeading - turnSpeed))
        Wait(0)
    end
    SetEntityHeading(ped, targetHeading)
end



function VyronCore.Functions.AttachProp(ped, model, boneId, x, y, z, xR, yR, zR, vertex)
    local modelHash = type(model) == 'string' and joaat(model) or model
    local bone = GetPedBoneIndex(ped, boneId)
    VyronCore.Functions.LoadModel(modelHash)
    local prop = CreateObject(modelHash, 1.0, 1.0, 1.0, true, true, false)
    AttachEntityToEntity(prop, ped, bone, x, y, z, xR, yR, zR, true, true, false, true, not vertex and 2 or 0, true)
    SetModelAsNoLongerNeeded(modelHash)
    return prop
end

-- ============================================================================
-- CONSULTAS DE MUNDO Y ENTIDADES CERCANAS
-- ============================================================================

function VyronCore.Functions.GetVehicles()
    return GetGamePool('CVehicle')
end
function VyronCore.Functions.GetObjects()
return GetGamePool('CObject')
end
function VyronCore.Functions.GetPlayers()
return GetActivePlayers()
end
function VyronCore.Functions.GetPlayersFromCoords(coords, distance)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
distance = distance or 5.0
local closePlayers = {}
for _, player in ipairs(GetActivePlayers()) do
if #(GetEntityCoords(GetPlayerPed(player)) - coords) <= distance then
closePlayers[#closePlayers + 1] = player
end
end
return closePlayers
end
function VyronCore.Functions.GetClosestPlayer(coords)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
local closestPlayers = VyronCore.Functions.GetPlayersFromCoords(coords)
local closestDistance, closestPlayer = -1, -1
for i = 1, #closestPlayers do
if closestPlayers[i] ~= PlayerId() and closestPlayers[i] ~= -1 then
local dist = #(GetEntityCoords(GetPlayerPed(closestPlayers[i])) - coords)
if closestDistance == -1 or dist < closestDistance then
closestPlayer = closestPlayers[i]
closestDistance = dist
end
end
end
return closestPlayer, closestDistance
end
function VyronCore.Functions.GetPeds(ignoreList)
local ignore = {}
for _, ped in ipairs(ignoreList or {}) do ignore[ped] = true end
local peds = {}
for _, ped in ipairs(GetGamePool('CPed')) do
if not ignore[ped] then peds[#peds + 1] = ped end
end
return peds
end
function VyronCore.Functions.GetClosestPed(coords, ignoreList)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
local closestDistance, closestPed = -1, -1
for _, ped in ipairs(VyronCore.Functions.GetPeds(ignoreList)) do
local dist = #(GetEntityCoords(ped) - coords)
if closestDistance == -1 or dist < closestDistance then
closestPed = ped
closestDistance = dist
end
end
return closestPed, closestDistance
end
function VyronCore.Functions.GetClosestVehicle(coords)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
local closestDistance, closestVehicle = -1, -1
for _, veh in ipairs(GetGamePool('CVehicle')) do
local dist = #(GetEntityCoords(veh) - coords)
if closestDistance == -1 or dist < closestDistance then
closestVehicle = veh
closestDistance = dist
end
end
return closestVehicle, closestDistance
end
function VyronCore.Functions.GetClosestObject(coords)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
local closestDistance, closestObject = -1, -1
for _, obj in ipairs(GetGamePool('CObject')) do
local dist = #(GetEntityCoords(obj) - coords)
if closestDistance == -1 or dist < closestDistance then
closestObject = obj
closestDistance = dist
end
end
return closestObject, closestDistance
end
function VyronCore.Functions.GetClosestBone(entity, list)
local playerCoords = GetEntityCoords(PlayerPedId())
local bone, coords, distance
for _, element in pairs(list) do
local boneCoords = GetWorldPositionOfEntityBone(entity, element.id or element)
local boneDistance = #(playerCoords - boneCoords)
if not distance or boneDistance < distance then
bone, coords, distance = element, boneCoords, boneDistance
end
end
if not bone then
bone = { id = GetEntityBoneIndexByName(entity, 'bodyshell'), type = 'remains', name = 'bodyshell' }
coords = GetWorldPositionOfEntityBone(entity, bone.id)
distance = #(coords - playerCoords)
end
return bone, coords, distance
end
function VyronCore.Functions.GetBoneDistance(entity, boneType, boneIndex)
local bone = boneType == 1 and GetPedBoneIndex(entity, boneIndex) or GetEntityBoneIndexByName(entity, boneIndex)
return #(GetWorldPositionOfEntityBone(entity, bone) - GetEntityCoords(PlayerPedId()))
end
-- ============================================================================
-- GESTIÓN DE VEHÍCULOS Y PROPIEDADES (TUNING / ESTADO)
-- ============================================================================
function VyronCore.Functions.LoadModel(model, timeout)
timeout = timeout or 5000
local modelHash = type(model) ~= 'number' and joaat(model) or model
if HasModelLoaded(modelHash) then return true, modelHash end
if not IsModelValid(modelHash) and not IsModelInCdimage(modelHash) then
print(('^1[Vyron-core] Modelo inexistente: %s^0'):format(tostring(model)))
return false, modelHash
end
RequestModel(modelHash)
local deadline = GetGameTimer() + timeout
while not HasModelLoaded(modelHash) and GetGameTimer() < deadline do
Wait(0)
end
return HasModelLoaded(modelHash), modelHash
end
function VyronCore.Functions.SpawnVehicle(model, cb, coords, isnetworked, teleportInto)
local ped = PlayerPedId()
local loaded, modelHash = VyronCore.Functions.LoadModel(model)
if not loaded then return end
local spawnCoords = coords and vec4(coords.x, coords.y, coords.z, coords.w or GetEntityHeading(ped))
or vec4(GetEntityCoords(ped), GetEntityHeading(ped))
isnetworked = isnetworked == nil or isnetworked
local veh = CreateVehicle(modelHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, spawnCoords.w, isnetworked, false)
local netid = NetworkGetNetworkIdFromEntity(veh)
SetVehicleHasBeenOwnedByPlayer(veh, true)
SetNetworkIdCanMigrate(netid, true)
SetVehicleNeedsToBeHotwired(veh, false)
SetVehRadioStation(veh, 'OFF')
SetVehicleFuelLevel(veh, 100.0)
SetModelAsNoLongerNeeded(modelHash)
if teleportInto then
TaskWarpPedIntoVehicle(ped, veh, -1)
end
if cb then cb(veh) end
return veh
end
function VyronCore.Functions.DeleteVehicle(vehicle)
if not DoesEntityExist(vehicle) then return end
SetEntityAsMissionEntity(vehicle, true, true)
DeleteVehicle(vehicle)
end
function VyronCore.Functions.SpawnClear(coords, radius)
coords = coords and (type(coords) == 'table' and vec3(coords.x, coords.y, coords.z) or coords) or GetEntityCoords(PlayerPedId())
radius = radius or 3.0
for _, veh in ipairs(GetGamePool('CVehicle')) do
if #(GetEntityCoords(veh) - coords) <= radius then
return false
end
end
return true
end
function VyronCore.Functions.GetPlate(vehicle)
if not vehicle or vehicle == 0 then return nil end
return VyronCore.Shared.Trim(GetVehicleNumberPlateText(vehicle))
end
function VyronCore.Functions.GetVehicleLabel(vehicle)
if not vehicle or vehicle == 0 then return '' end
local model = GetEntityModel(vehicle)
local sharedVeh = VyronCore.Shared.GetVehicle(model)
if sharedVeh then return sharedVeh.name end
return GetLabelText(GetDisplayNameFromVehicleModel(model))
end
function VyronCore.Functions.GetVehicleProperties(vehicle)
if not DoesEntityExist(vehicle) then return nil end
local pearlescentColor, wheelColor = GetVehicleExtraColours(vehicle)
local colorPrimary, colorSecondary = GetVehicleColours(vehicle)
if GetIsVehiclePrimaryColourCustom(vehicle) then
local r, g, b = GetVehicleCustomPrimaryColour(vehicle)
colorPrimary = { r, g, b }
end
if GetIsVehicleSecondaryColourCustom(vehicle) then
local r, g, b = GetVehicleCustomSecondaryColour(vehicle)
colorSecondary = { r, g, b }
end
local extras = {}
for extraId = 0, 12 do
if DoesExtraExist(vehicle, extraId) then
extras[tostring(extraId)] = IsVehicleExtraTurnedOn(vehicle, extraId) == 1
end
end
local modLivery = GetVehicleMod(vehicle, 48)
if modLivery == -1 and GetVehicleLivery(vehicle) ~= 0 then
modLivery = GetVehicleLivery(vehicle)
end
local tireHealth, tireBurstState, tireBurstCompletely = {}, {}, {}
for i = 0, 3 do tireHealth[i] = GetVehicleWheelHealth(vehicle, i) end
for i = 0, 5 do
tireBurstState[i] = IsVehicleTyreBurst(vehicle, i, false)
tireBurstCompletely[i] = IsVehicleTyreBurst(vehicle, i, true)
end
local windowStatus, doorStatus = {}, {}
for i = 0, 7 do windowStatus[i] = IsVehicleWindowIntact(vehicle, i) == 1 end
for i = 0, 5 do doorStatus[i] = IsVehicleDoorDamaged(vehicle, i) == 1 end
local hasCustomXenon, xr, xg, xb = GetVehicleXenonLightsCustomColor(vehicle)
local xenonColor = hasCustomXenon and { xr, xg, xb } or GetVehicleXenonLightsColor(vehicle)
return {
model = GetEntityModel(vehicle),
plate = VyronCore.Functions.GetPlate(vehicle),
plateIndex = GetVehicleNumberPlateTextIndex(vehicle),
bodyHealth = VyronCore.Shared.Round(GetVehicleBodyHealth(vehicle), 0.1),
engineHealth = VyronCore.Shared.Round(GetVehicleEngineHealth(vehicle), 0.1),
tankHealth = VyronCore.Shared.Round(GetVehiclePetrolTankHealth(vehicle), 0.1),
fuelLevel = VyronCore.Shared.Round(GetVehicleFuelLevel(vehicle), 0.1),
dirtLevel = VyronCore.Shared.Round(GetVehicleDirtLevel(vehicle), 0.1),
oilLevel = VyronCore.Shared.Round(GetVehicleOilLevel(vehicle), 0.1),
color1 = colorPrimary,
color2 = colorSecondary,
pearlescentColor = pearlescentColor,
dashboardColor = GetVehicleDashboardColour(vehicle),
wheelColor = wheelColor,
wheels = GetVehicleWheelType(vehicle),
wheelSize = GetVehicleWheelSize(vehicle),
wheelWidth = GetVehicleWheelWidth(vehicle),
tireHealth = tireHealth,
tireBurstState = tireBurstState,
tireBurstCompletely = tireBurstCompletely,
windowTint = GetVehicleWindowTint(vehicle),
windowStatus = windowStatus,
doorStatus = doorStatus,
neonEnabled = {
IsVehicleNeonLightEnabled(vehicle, 0),
IsVehicleNeonLightEnabled(vehicle, 1),
IsVehicleNeonLightEnabled(vehicle, 2),
IsVehicleNeonLightEnabled(vehicle, 3)
},
neonColor = { GetVehicleNeonLightsColour(vehicle) },
interiorColor = GetVehicleInteriorColour(vehicle),
extras = extras,
tyreSmokeColor = { GetVehicleTyreSmokeColor(vehicle) },
xenonColor = xenonColor,
modSpoilers = GetVehicleMod(vehicle, 0),
modFrontBumper = GetVehicleMod(vehicle, 1),
modRearBumper = GetVehicleMod(vehicle, 2),
modSideSkirt = GetVehicleMod(vehicle, 3),
modExhaust = GetVehicleMod(vehicle, 4),
modFrame = GetVehicleMod(vehicle, 5),
modGrille = GetVehicleMod(vehicle, 6),
modHood = GetVehicleMod(vehicle, 7),
modFender = GetVehicleMod(vehicle, 8),
modRightFender = GetVehicleMod(vehicle, 9),
modRoof = GetVehicleMod(vehicle, 10),
modEngine = GetVehicleMod(vehicle, 11),
modBrakes = GetVehicleMod(vehicle, 12),
modTransmission = GetVehicleMod(vehicle, 13),
modHorns = GetVehicleMod(vehicle, 14),
modSuspension = GetVehicleMod(vehicle, 15),
modArmor = GetVehicleMod(vehicle, 16),
modKit17 = GetVehicleMod(vehicle, 17),
modTurbo = IsToggleModOn(vehicle, 18),
modKit19 = GetVehicleMod(vehicle, 19),
modSmokeEnabled = IsToggleModOn(vehicle, 20),
modKit21 = GetVehicleMod(vehicle, 21),
modXenon = IsToggleModOn(vehicle, 22),
modFrontWheels = GetVehicleMod(vehicle, 23),
modBackWheels = GetVehicleMod(vehicle, 24),
modCustomTiresF = GetVehicleModVariation(vehicle, 23),
modCustomTiresR = GetVehicleModVariation(vehicle, 24),
modPlateHolder = GetVehicleMod(vehicle, 25),
modVanityPlate = GetVehicleMod(vehicle, 26),
modTrimA = GetVehicleMod(vehicle, 27),
modOrnaments = GetVehicleMod(vehicle, 28),
modDashboard = GetVehicleMod(vehicle, 29),
modDial = GetVehicleMod(vehicle, 30),
modDoorSpeaker = GetVehicleMod(vehicle, 31),
modSeats = GetVehicleMod(vehicle, 32),
modSteeringWheel = GetVehicleMod(vehicle, 33),
modShifterLeavers = GetVehicleMod(vehicle, 34),
modAPlate = GetVehicleMod(vehicle, 35),
modSpeakers = GetVehicleMod(vehicle, 36),
modTrunk = GetVehicleMod(vehicle, 37),
modHydrolic = GetVehicleMod(vehicle, 38),
modEngineBlock = GetVehicleMod(vehicle, 39),
modAirFilter = GetVehicleMod(vehicle, 40),
modStruts = GetVehicleMod(vehicle, 41),
modArchCover = GetVehicleMod(vehicle, 42),
modAerials = GetVehicleMod(vehicle, 43),
modTrimB = GetVehicleMod(vehicle, 44),
modTank = GetVehicleMod(vehicle, 45),
modWindows = GetVehicleMod(vehicle, 46),
modKit47 = GetVehicleMod(vehicle, 47),
modLivery = modLivery,
modKit49 = GetVehicleMod(vehicle, 49),
liveryRoof = GetVehicleRoofLivery(vehicle)
}
end
function VyronCore.Functions.SetVehicleProperties(vehicle, props)
if not DoesEntityExist(vehicle) or type(props) ~= 'table' then return end
if props.extras then
for id, enabled in pairs(props.extras) do
SetVehicleExtra(vehicle, tonumber(id), enabled and 0 or 1)
end
end
local colorPrimary, colorSecondary = GetVehicleColours(vehicle)
local pearlescentColor, wheelColor = GetVehicleExtraColours(vehicle)
SetVehicleModKit(vehicle, 0)
if props.plate then SetVehicleNumberPlateText(vehicle, props.plate) end
if props.plateIndex then SetVehicleNumberPlateTextIndex(vehicle, props.plateIndex) end
if props.bodyHealth then SetVehicleBodyHealth(vehicle, props.bodyHealth + 0.0) end
if props.engineHealth then SetVehicleEngineHealth(vehicle, props.engineHealth + 0.0) end
if props.tankHealth then SetVehiclePetrolTankHealth(vehicle, props.tankHealth + 0.0) end
if props.fuelLevel then SetVehicleFuelLevel(vehicle, props.fuelLevel + 0.0) end
if props.dirtLevel then SetVehicleDirtLevel(vehicle, props.dirtLevel + 0.0) end
if props.oilLevel then SetVehicleOilLevel(vehicle, props.oilLevel + 0.0) end
if props.color1 then
if type(props.color1) == 'number' then
ClearVehicleCustomPrimaryColour(vehicle)
SetVehicleColours(vehicle, props.color1, colorSecondary)
else
SetVehicleCustomPrimaryColour(vehicle, props.color1[1], props.color1[2], props.color1[3])
end
end
if props.color2 then
if type(props.color2) == 'number' then
ClearVehicleCustomSecondaryColour(vehicle)
SetVehicleColours(vehicle, type(props.color1) == 'number' and props.color1 or colorPrimary, props.color2)
else
SetVehicleCustomSecondaryColour(vehicle, props.color2[1], props.color2[2], props.color2[3])
end
end
if props.pearlescentColor then SetVehicleExtraColours(vehicle, props.pearlescentColor, wheelColor) end
if props.interiorColor then SetVehicleInteriorColour(vehicle, props.interiorColor) end
if props.dashboardColor then SetVehicleDashboardColour(vehicle, props.dashboardColor) end
if props.wheelColor then SetVehicleExtraColours(vehicle, props.pearlescentColor or pearlescentColor, props.wheelColor) end
if props.wheels then SetVehicleWheelType(vehicle, props.wheels) end
if props.tireHealth then
for idx, health in pairs(props.tireHealth) do SetVehicleWheelHealth(vehicle, tonumber(idx), health) end
end
if props.tireBurstState then
for idx, burst in pairs(props.tireBurstState) do
if burst then SetVehicleTyreBurst(vehicle, tonumber(idx), false, 1000.0) end
end
end
if props.tireBurstCompletely then
for idx, burst in pairs(props.tireBurstCompletely) do
if burst then SetVehicleTyreBurst(vehicle, tonumber(idx), true, 1000.0) end
end
end
if props.windowTint then SetVehicleWindowTint(vehicle, props.windowTint) end
if props.windowStatus then
for idx, intact in pairs(props.windowStatus) do
if not intact then SmashVehicleWindow(vehicle, tonumber(idx)) end
end
end
if props.doorStatus then
for idx, broken in pairs(props.doorStatus) do
if broken then SetVehicleDoorBroken(vehicle, tonumber(idx), true) end
end
end
if props.neonEnabled then
for i = 0, 3 do SetVehicleNeonLightEnabled(vehicle, i, props.neonEnabled[i + 1]) end
end
if props.neonColor then SetVehicleNeonLightsColour(vehicle, props.neonColor[1], props.neonColor[2], props.neonColor[3]) end
if props.wheelSize then SetVehicleWheelSize(vehicle, props.wheelSize) end
if props.wheelWidth then SetVehicleWheelWidth(vehicle, props.wheelWidth) end
if props.tyreSmokeColor then SetVehicleTyreSmokeColor(vehicle, props.tyreSmokeColor[1], props.tyreSmokeColor[2], props.tyreSmokeColor[3]) end
local modMap = {
{ 'modSpoilers', 0 }, { 'modFrontBumper', 1 }, { 'modRearBumper', 2 }, { 'modSideSkirt', 3 },
{ 'modExhaust', 4 }, { 'modFrame', 5 }, { 'modGrille', 6 }, { 'modHood', 7 },
{ 'modFender', 8 }, { 'modRightFender', 9 }, { 'modRoof', 10 }, { 'modEngine', 11 },
{ 'modBrakes', 12 }, { 'modTransmission', 13 }, { 'modHorns', 14 }, { 'modSuspension', 15 },
{ 'modArmor', 16 }, { 'modKit17', 17 }, { 'modKit19', 19 }, { 'modKit21', 21 },
{ 'modPlateHolder', 25 }, { 'modVanityPlate', 26 }, { 'modTrimA', 27 }, { 'modOrnaments', 28 },
{ 'modDashboard', 29 }, { 'modDial', 30 }, { 'modDoorSpeaker', 31 }, { 'modSeats', 32 },
{ 'modSteeringWheel', 33 }, { 'modShifterLeavers', 34 }, { 'modAPlate', 35 }, { 'modSpeakers', 36 },
{ 'modTrunk', 37 }, { 'modHydrolic', 38 }, { 'modEngineBlock', 39 }, { 'modAirFilter', 40 },
{ 'modStruts', 41 }, { 'modArchCover', 42 }, { 'modAerials', 43 }, { 'modTrimB', 44 },
{ 'modTank', 45 }, { 'modWindows', 46 }, { 'modKit47', 47 }, { 'modKit49', 49 }
}
for _, m in ipairs(modMap) do
if props[m[1]] ~= nil then SetVehicleMod(vehicle, m[2], props[m[1]], false) end
end
if props.modTurbo ~= nil then ToggleVehicleMod(vehicle, 18, props.modTurbo) end
if props.modSmokeEnabled ~= nil then ToggleVehicleMod(vehicle, 20, props.modSmokeEnabled) end
if props.modXenon ~= nil then ToggleVehicleMod(vehicle, 22, props.modXenon) end
if props.xenonColor then
if type(props.xenonColor) == 'table' then
SetVehicleXenonLightsCustomColor(vehicle, props.xenonColor[1], props.xenonColor[2], props.xenonColor[3])
else
SetVehicleXenonLightsColor(vehicle, props.xenonColor)
end
end
if props.modFrontWheels ~= nil then SetVehicleMod(vehicle, 23, props.modFrontWheels, props.modCustomTiresF or false) end
if props.modBackWheels ~= nil then SetVehicleMod(vehicle, 24, props.modBackWheels, props.modCustomTiresR or false) end
if props.modLivery ~= nil then
SetVehicleMod(vehicle, 48, props.modLivery, false)
SetVehicleLivery(vehicle, props.modLivery)
end
if props.liveryRoof ~= nil then SetVehicleRoofLivery(vehicle, props.liveryRoof) end
end
-- ============================================================================
-- UTILIDADES DE ENTORNO, PARTÍCULAS Y TEXTO 3D
-- ============================================================================
function VyronCore.Functions.DrawText3D(x, y, z, text)
SetTextScale(0.35, 0.35)
SetTextFont(4)
SetTextProportional(true)
SetTextColour(255, 255, 255, 215)
BeginTextCommandDisplayText('STRING')
SetTextCentre(true)
AddTextComponentSubstringPlayerName(text)
SetDrawOrigin(x, y, z, 0)
EndTextCommandDisplayText(0.0, 0.0)
local factor = #text / 370
DrawRect(0.0, 0.0125, 0.017 + factor, 0.03, 15, 15, 20, 140)
ClearDrawOrigin()
end
function VyronCore.Functions.LoadParticleDictionary(dictionary, timeout)
timeout = timeout or 5000
if HasNamedPtfxAssetLoaded(dictionary) then return true, dictionary end
RequestNamedPtfxAsset(dictionary)
local deadline = GetGameTimer() + timeout
while not HasNamedPtfxAssetLoaded(dictionary) and GetGameTimer() < deadline do
Wait(0)
end
return HasNamedPtfxAssetLoaded(dictionary), dictionary
end
function VyronCore.Functions.GetStreetNametAtCoords(coords)
local s1, s2 = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
return { main = GetStreetNameFromHashKey(s1), cross = GetStreetNameFromHashKey(s2) }
end
function VyronCore.Functions.GetZoneAtCoords(coords)
return GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z))
end
function VyronCore.Functions.GetCardinalDirection(entity)
entity = DoesEntityExist(entity) and entity or PlayerPedId()
local heading = GetEntityHeading(entity)
if heading >= 315 or heading < 45 then return 'Norte'
elseif heading >= 45 and heading < 135 then return 'Oeste'
elseif heading >= 135 and heading < 225 then return 'Sur'
else return 'Este' end
end
function VyronCore.Functions.GetGroundZCoord(coords)
if not coords then return nil end
local ok, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z, false)
return ok and vector3(coords.x, coords.y, groundZ) or coords
end
-- Auto-exportar todas las funciones de cliente
for functionName, func in pairs(VyronCore.Functions) do
if type(func) == 'function' then
exports(functionName, func)
end
end
