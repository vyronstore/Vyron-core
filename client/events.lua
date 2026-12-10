--[[
    Vyron Core (Vyron-core) - Gestión de Eventos del Cliente
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.PlayerData = VyronCore.PlayerData or {}
VyronCore.ServerCallbacks = VyronCore.ServerCallbacks or {}
VyronCore.ClientCallbacks = VyronCore.ClientCallbacks or {}

-- ============================================================================
-- CICLO DE SESIÓN DEL JUGADOR Y PVP
-- ============================================================================

local function applyPvpAndCollisionState(forceState)
    local ped = PlayerPedId()
    local pvpEnabled = forceState ~= nil and forceState or (VyronConfig.Server and VyronConfig.Server.pvp == true)

    SetCanAttackFriendly(ped, pvpEnabled, false)
    NetworkSetFriendlyFireOption(pvpEnabled)
    SetLocalPlayerAsGhost(false)
    SetEntityCollision(ped, true, true)
end

RegisterNetEvent('VyronCore:Client:OnPlayerLoaded', function()
    ShutdownLoadingScreenNui()
    LocalPlayer.state:set('isLoggedIn', true, false)

    applyPvpAndCollisionState()

    CreateThread(function()
        Wait(500)
        applyPvpAndCollisionState()

        local ped = PlayerPedId()
        local metadata = VyronCore.PlayerData and VyronCore.PlayerData.metadata or {}
        local maxHealth = GetEntityMaxHealth(ped)

        local savedHealth = tonumber(metadata.health)
        if savedHealth and savedHealth > 0 then
            SetEntityHealth(ped, math.min(maxHealth, math.floor(savedHealth)))
        else
            SetEntityHealth(ped, maxHealth)
        end

        local savedArmor = tonumber(metadata.armor)
        if savedArmor and savedArmor >= 0 then
            SetPedArmour(ped, math.min(100, math.floor(savedArmor)))
        else
            SetPedArmour(ped, 0)
        end
    end)
end)

RegisterNetEvent('VyronCore:Client:OnPlayerUnload', function()
    LocalPlayer.state:set('isLoggedIn', false, false)
    VyronCore.PlayerData = {}
end)

RegisterNetEvent('VyronCore:Client:PvpHasToggled', function(pvpState)
    applyPvpAndCollisionState(pvpState == true)
end)


-- ============================================================================
-- TELETRANSPORTE Y MARCADOR DEL MAPA (/tp, /goto, /bring, /tpm)
-- ============================================================================

RegisterNetEvent('VyronCore:Command:TeleportToCoords', function(x, y, z, h)
    local ped = PlayerPedId()
    if type(x) == 'vector3' or type(x) == 'vector4' or type(x) == 'table' then
        local coords = x
        SetPedCoordsKeepVehicle(ped, coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
        if coords.w then
            SetEntityHeading(ped, coords.w + 0.0)
        end
        return
    end

    if x and y and z then
        SetPedCoordsKeepVehicle(ped, x + 0.0, y + 0.0, z + 0.0)
        if h then
            SetEntityHeading(ped, h + 0.0)
        end
    end
end)

RegisterNetEvent('VyronCore:Command:GoToMarker', function()
    local blipMarker = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blipMarker) then
        return VyronCore.Functions.Notify(_lang('error.no_waypoint'), 'error', 4000)
    end

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do
        Wait(0)
    end

    local ped = PlayerPedId()
    local blipCoords = GetBlipInfoIdCoord(blipMarker)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local oldCoords = GetEntityCoords(ped)

    local x, y = blipCoords.x, blipCoords.y
    local groundZ = 850.0
    local found = false

    local targetEntity = vehicle > 0 and vehicle or ped
    FreezeEntityPosition(targetEntity, true)

    for z = 950.0, 0.0, -25.0 do
        NewLoadSceneStart(x, y, z, x, y, z, 50.0, 0)
        local deadline = GetGameTimer() + 1000
        while IsNetworkLoadingScene() and deadline > GetGameTimer() do
            Wait(0)
        end
        NewLoadSceneStop()

        SetPedCoordsKeepVehicle(ped, x, y, z)
        local colDeadline = GetGameTimer() + 1000
        while not HasCollisionLoadedAroundEntity(ped) and colDeadline > GetGameTimer() do
            RequestCollisionAtCoord(x, y, z)
            Wait(0)
        end

        found, groundZ = GetGroundZFor_3dCoord(x, y, z, false)
        if found then
            SetPedCoordsKeepVehicle(ped, x, y, groundZ)
            break
        end
        Wait(0)
    end

    FreezeEntityPosition(targetEntity, false)
    DoScreenFadeIn(500)

    if not found then
        SetPedCoordsKeepVehicle(ped, oldCoords.x, oldCoords.y, oldCoords.z)
        return VyronCore.Functions.Notify(_lang('error.tp_error'), 'error', 4000)
    end

    SetPedCoordsKeepVehicle(ped, x, y, groundZ)
    VyronCore.Functions.Notify(_lang('success.teleported_waypoint'), 'success', 4000)
end)

-- ============================================================================
-- GESTIÓN DE VEHÍCULOS (/car, /dv) E INFORMACIÓN DE ENTRADA/SALIDA
-- ============================================================================

RegisterNetEvent('VyronCore:Command:SpawnVehicle', function(vehName)
    local ped = PlayerPedId()
    local loaded, hash = VyronCore.Functions.LoadModel(vehName)
    if not loaded then
        return VyronCore.Functions.Notify('Modelo de vehículo no válido.', 'error')
    end

    local currentVeh = GetVehiclePedIsUsing(ped)
    if currentVeh ~= 0 then
        VyronCore.Functions.DeleteVehicle(currentVeh)
    end

    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local vehicle = CreateVehicle(hash, coords.x, coords.y, coords.z, heading, true, false)

    TaskWarpPedIntoVehicle(ped, vehicle, -1)
    SetVehicleFuelLevel(vehicle, 100.0)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetModelAsNoLongerNeeded(hash)

    local plate = VyronCore.Functions.GetPlate(vehicle)
    TriggerEvent('vehiclekeys:client:SetOwner', plate)
    if GetResourceState('Vyron_keys') == 'started' then
        exports['Vyron_keys']:GiveKeys(plate)
    end
end)

RegisterNetEvent('VyronCore:Command:DeleteVehicle', function()
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsUsing(ped)
    if veh ~= 0 then
        VyronCore.Functions.DeleteVehicle(veh)
        return
    end

    local pcoords = GetEntityCoords(ped)
    for _, v in ipairs(GetGamePool('CVehicle')) do
        if 5.0 >= #(pcoords - GetEntityCoords(v)) then
            VyronCore.Functions.DeleteVehicle(v)
        end
    end
end)

RegisterNetEvent('VyronCore:Client:VehicleInfo', function(info)
    local plate = VyronCore.Functions.GetPlate(info.vehicle)
    local hasKeys = true

    if GetResourceState('Vyron_keys') == 'started' then
        hasKeys = exports['Vyron_keys']:HasKeys(plate)
    end

    local data = {
        vehicle = info.vehicle,
        seat = info.seat,
        name = info.name,
        plate = plate,
        driver = GetPedInVehicleSeat(info.vehicle, -1),
        inseat = GetPedInVehicleSeat(info.vehicle, info.seat),
        haskeys = hasKeys
    }

    TriggerEvent('VyronCore:Client:' .. info.event .. 'Vehicle', data)
end)

-- ============================================================================
-- SINCRONIZACIÓN DE PLAYERDATA, NOTIFICACIONES Y CALLBACKS
-- ============================================================================

RegisterNetEvent('VyronCore:Player:SetPlayerData', function(val)
    VyronCore.PlayerData = val
end)

RegisterNetEvent('VyronCore:Client:OnPlayerUpdated', function(key, val)
    if key == 'all' then
        VyronCore.PlayerData = val
        TriggerEvent('VyronCore:Player:SetPlayerData', val)
        TriggerEvent('VyronCore:Client:OnJobUpdate', val.job)
        TriggerEvent('VyronCore:Client:OnGangUpdate', val.gang)
    elseif VyronCore.PlayerData and key then
        VyronCore.PlayerData[key] = val
        if key == 'job' then TriggerEvent('VyronCore:Client:OnJobUpdate', val) end
        if key == 'gang' then TriggerEvent('VyronCore:Client:OnGangUpdate', val) end
    end
end)

RegisterNetEvent('VyronCore:Notify', function(text, texttype, length)
    VyronCore.Functions.Notify(text, texttype, length)
end)

RegisterNetEvent('VyronCore:Client:TriggerClientCallback', function(name, ...)
    if not VyronCore.ClientCallbacks[name] then return end
    VyronCore.ClientCallbacks[name](function(...)
        TriggerServerEvent('VyronCore:Server:TriggerClientCallback', name, ...)
    end, ...)
end)

RegisterNetEvent('VyronCore:Client:TriggerCallback', function(name, ...)
    local serverCb = VyronCore.ServerCallbacks[name]
    if serverCb then
        serverCb.promise:resolve(...)
        if serverCb.callback then
            serverCb.callback(...)
        end
        VyronCore.ServerCallbacks[name] = nil
    end
end)

-- ============================================================================
-- RENDERIZADO 3D PARA ROL (/me Y /do)
-- ============================================================================

local function renderFloatingRoleplayText(coords, text, r, g, b)
    local onScreen, screenX, screenY = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end

    local camCoords = GetGameplayCamCoord()
    local dist = #(camCoords - coords)
    local scale = math.max(0.28, math.min(0.45, 180 / (GetGameplayCamFov() * math.max(dist, 1.0))))

    SetTextScale(scale, scale)
    SetTextFont(4)
    SetTextColour(r, g, b, 240)
    SetTextEdge(2, 0, 0, 0, 180)
    SetTextProportional(true)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(screenX, screenY)
end

RegisterNetEvent('VyronCore:Command:ShowMe3D', function(senderId, msg)
    local sender = GetPlayerFromServerId(senderId)
    if sender == -1 then return end

    CreateThread(function()
        local endTime = GetGameTimer() + 5500
        while endTime > GetGameTimer() do
            local targetPed = GetPlayerPed(sender)
            if DoesEntityExist(targetPed) then
                local coords = GetEntityCoords(targetPed)
                renderFloatingRoleplayText(vec3(coords.x, coords.y, coords.z + 1.0), ('* %s *'):format(msg), 255, 255,
                    255)
            end
            Wait(0)
        end
    end)
end)

RegisterNetEvent('VyronCore:Command:ShowDo3D', function(senderId, msg)
    local sender = GetPlayerFromServerId(senderId)
    if sender == -1 then return end

    CreateThread(function()
        local endTime = GetGameTimer() + 5500
        while endTime > GetGameTimer() do
            local targetPed = GetPlayerPed(sender)
            if DoesEntityExist(targetPed) then
                local coords = GetEntityCoords(targetPed)
                renderFloatingRoleplayText(vec3(coords.x, coords.y, coords.z + 0.85), ('[Entorno] %s'):format(msg), 120,
                    200, 255)
            end
            Wait(0)
        end
    end)
end)
-- ============================================================================
-- SINCRONIZACIÓN DINÁMICA DE CATÁLOGOS COMPARTIDOS
-- ============================================================================
RegisterNetEvent('VyronCore:Client:OnSharedUpdate', function(tableName, key, value)
    if VyronCore.Shared and VyronCore.Shared[tableName] then
        VyronCore.Shared[tableName][key] = value
        TriggerEvent('VyronCore:Client:UpdateObject')
    end
end)
RegisterNetEvent('VyronCore:Client:OnSharedUpdateMultiple', function(tableName, values)
    if VyronCore.Shared and VyronCore.Shared[tableName] then
        for key, value in pairs(values) do
            VyronCore.Shared[tableName][key] = value
        end
        TriggerEvent('VyronCore:Client:UpdateObject')
    end
end)
RegisterNetEvent('VyronCore:Client:SharedUpdate', function(sharedTable)
    VyronCore.Shared = sharedTable
end)
