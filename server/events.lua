--[[
    Vyron Core (Vyron-core) - Gestión de Eventos y Ciclo de Vida del Servidor
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.ServerCallbacks = VyronCore.ServerCallbacks or {}
VyronCore.ClientCallbacks = VyronCore.ClientCallbacks or {}

local updateCooldowns = {}
local bansTableChecked = false
local bansTableExists = false

-- ============================================================================
-- FILTRO DE CHAT Y LIMPIEZA DE RECURSOS
-- ============================================================================

AddEventHandler('chatMessage', function(_, _, message)
    if type(message) == 'string' and message:sub(1, 1) == '/' then
        CancelEvent()
    end
end)

AddEventHandler('onResourceStop', function(resName)
    for item, data in pairs(VyronCore.UsableItems or {}) do
        if data.resource == resName then
            VyronCore.UsableItems[item] = nil
        end
    end
end)

-- ============================================================================
-- CONEXIÓN Y DESCONEXIÓN DE JUGADORES (INTEGRADO CON VYRON_SQL)
-- ============================================================================

local function ensureBansTable()
    if bansTableChecked then return bansTableExists end
    local dbInfo = VyronCore.Functions.GetDatabaseInfo()
    if not dbInfo or not dbInfo.exists then return false end

    local result = VyronSQL.single(
        'SELECT TABLE_NAME FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = ? AND TABLE_NAME = "bans"',
        { dbInfo.database }
    )
    bansTableExists = (result ~= nil and result.TABLE_NAME ~= nil)
    bansTableChecked = true
    return bansTableExists
end

AddEventHandler('playerConnecting', function(name, _, deferrals)
    local src = source
    deferrals.defer()
    Wait(0)

    -- 1. Estado del servidor (mantenimiento)
    if VyronConfig.Server and VyronConfig.Server.closed and not VyronCore.Functions.HasPermission(src, 'admin') then
        return deferrals.done(VyronConfig.Server.closedReason or 'El servidor se encuentra en mantenimiento.')
    end

    -- 2. Comprobar que Vyron_sql esté operativo
    if GetResourceState('Vyron_sql') ~= 'started' or not exports['Vyron_sql']:isReady() then
        return deferrals.done(_lang('error.connecting_database_error'))
    end

    -- 3. Whitelist
    if VyronConfig.Server and VyronConfig.Server.whitelist then
        deferrals.update(_lang('info.checking_whitelisted', { value = name }))
        Wait(0)
        if not VyronCore.Functions.IsWhitelisted(src) then
            return deferrals.done(_lang('error.not_whitelisted'))
        end
    end

    -- 4. Validación de licencia y sesiones duplicadas
    deferrals.update(('Hola %s, verificando tu identidad en Vyron Core...'):format(name))
    Wait(0)

    local license = VyronCore.Functions.GetIdentifier(src, 'license')
    if not license then
        return deferrals.done(_lang('error.no_valid_license'))
    end

    if VyronConfig.Server and VyronConfig.Server.checkDuplicateLicense and VyronCore.Functions.IsLicenseInUse(license) then
        return deferrals.done(_lang('error.duplicate_license'))
    end

    -- 5. Verificación de sanciones en base de datos
    deferrals.update(_lang('info.checking_ban', { value = name }))
    Wait(0)

    if not ensureBansTable() then
        return deferrals.done(_lang('error.ban_table_not_found'))
    end

    local ok, isBanned, banReason = pcall(VyronCore.Functions.IsPlayerBanned, src)
    if not ok then
        return deferrals.done(_lang('error.connecting_database_error'))
    end
    if isBanned then
        return deferrals.done(banReason)
    end

    deferrals.update(_lang('info.join_server', { value = name }))
    Wait(0)
    deferrals.done()

    TriggerClientEvent('VyronCore:Client:SharedUpdate', src, VyronCore.Shared)
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    updateCooldowns[src] = nil

    local player = VyronCore.Players[src]
    if not player then return end

    TriggerEvent('VyronCore:Server:CreateLog', 'joinleave', 'Desconexión', 'red',
        ('**%s** (%s) se ha desconectado.\n**Motivo:** %s'):format(
            GetPlayerName(src) or 'Desconocido',
            player.PlayerData.license or 'N/A',
            tostring(reason)
        )
    )

    if player.Functions and player.Functions.Save then
        player.Functions.Save()
    end

    TriggerEvent('VyronCore:Server:PlayerDropped', src)
    TriggerEvent('VyronCore:Server:OnPlayerUnload', src)

    if player.PlayerData.license then
        VyronCore.PlayerBuckets[player.PlayerData.license] = nil
    end
    if player.PlayerData.citizenid then
        VyronCore.PlayersByCitizenId[player.PlayerData.citizenid] = nil
    end
    VyronCore.Players[src] = nil
end)

-- ============================================================================
-- CONTROL DEL ESTADO DEL SERVIDOR (ABRIR / CERRAR)
-- ============================================================================

RegisterNetEvent('VyronCore:Server:CloseServer', function(reason)
    local src = source
    if not VyronCore.Functions.HasPermission(src, 'admin') then
        return VyronCore.Functions.Kick(src, _lang('error.no_permission'))
    end

    reason = reason or 'Servidor en mantenimiento'
    VyronConfig.Server.closed = true
    VyronConfig.Server.closedReason = reason

    for k in pairs(VyronCore.Players) do
        if not VyronCore.Functions.HasPermission(k, 'admin') then
            VyronCore.Functions.Kick(k, reason)
        end
    end
end)

RegisterNetEvent('VyronCore:Server:OpenServer', function()
    local src = source
    if not VyronCore.Functions.HasPermission(src, 'admin') then
        return VyronCore.Functions.Kick(src, _lang('error.no_permission'))
    end
    VyronConfig.Server.closed = false
end)

-- ============================================================================
-- MOTOR DE CALLBACKS (SERVIDOR <-> CLIENTE)
-- ============================================================================

RegisterNetEvent('VyronCore:Server:TriggerClientCallback', function(name, ...)
    local src = source
    local key = name .. tostring(src)
    local clientCb = VyronCore.ClientCallbacks[key]
    if clientCb then
        clientCb.promise:resolve(...)
        if clientCb.callback then
            clientCb.callback(...)
        end
        VyronCore.ClientCallbacks[key] = nil
    end
end)

RegisterNetEvent('VyronCore:Server:TriggerCallback', function(name, ...)
    local cb = VyronCore.ServerCallbacks[name]
    if not cb then return end

    local src = source
    cb(src, function(...)
        TriggerClientEvent('VyronCore:Client:TriggerCallback', src, name, ...)
    end, ...)
end)

-- ============================================================================
-- ACTUALIZACIÓN DE ESTADO DEL JUGADOR Y DUTY
-- ============================================================================

RegisterNetEvent('VyronCore:UpdatePlayer', function()
    local src = source
    local now = GetGameTimer()
    if updateCooldowns[src] and (now - updateCooldowns[src]) < 10000 then return end
    updateCooldowns[src] = now

    local Player = VyronCore.Functions.GetPlayer(src)
    if not Player then return end

    local hungerRate = (VyronConfig.Player and VyronConfig.Player.hungerRate) or 4.2
    local thirstRate = (VyronConfig.Player and VyronConfig.Player.thirstRate) or 3.8

    local newHunger = math.max(0, (Player.PlayerData.metadata['hunger'] or 100) - hungerRate)
    local newThirst = math.max(0, (Player.PlayerData.metadata['thirst'] or 100) - thirstRate)

    Player.PlayerData.metadata['hunger'] = newHunger
    Player.PlayerData.metadata['thirst'] = newThirst

        if Player.Functions.UpdateClient then
        Player.Functions.UpdateClient('metadata', Player.PlayerData.metadata)
    elseif Player.Functions.UpdatePlayerData then
        Player.Functions.UpdatePlayerData()
    else
        TriggerClientEvent('VyronCore:Player:SetPlayerData', src, Player.PlayerData)
    end

end)

RegisterNetEvent('VyronCore:ToggleDuty', function()
    local src = source
    local Player = VyronCore.Functions.GetPlayer(src)
    if not Player then return end

    local newDuty = not Player.PlayerData.job.onduty
    Player.Functions.SetJobDuty(newDuty)

    VyronCore.Functions.Notify(src, newDuty and _lang('info.on_duty') or _lang('info.off_duty'), 'info')
    TriggerEvent('VyronCore:Server:SetDuty', src, newDuty)
    TriggerClientEvent('VyronCore:Client:SetDuty', src, newDuty)
end)

RegisterNetEvent('VyronCore:Server:OnPlayerLoaded', function()
    local src = source
    if not VyronCore.Players[src] then return end
    TriggerClientEvent('VyronCore:Client:OnPlayerLoaded', src)
end)

AddEventHandler('VyronCore:Server:OnPlayerUpdated', function(src, key, val)
    if key == 'job' then
        TriggerEvent('VyronCore:Server:OnJobUpdate', src, val)
    elseif key == 'gang' then
        TriggerEvent('VyronCore:Server:OnGangUpdate', src, val)
    elseif key == 'all' and type(val) == 'table' then
        TriggerEvent('VyronCore:Server:OnJobUpdate', src, val.job)
        TriggerEvent('VyronCore:Server:OnGangUpdate', src, val.gang)
    end
end)

-- ============================================================================
-- EVENTOS DE VEHÍCULOS Y EJECUCIÓN DE COMANDOS DESDE MENÚS UI
-- ============================================================================

RegisterServerEvent('baseevents:enteringVehicle', function(veh, seat, modelName)
    TriggerClientEvent('VyronCore:Client:VehicleInfo', source, {
        vehicle = veh, seat = seat, name = modelName, event = 'Entering'
    })
end)

RegisterServerEvent('baseevents:enteredVehicle', function(veh, seat, modelName)
    TriggerClientEvent('VyronCore:Client:VehicleInfo', source, {
        vehicle = veh, seat = seat, name = modelName, event = 'Entered'
    })
end)

RegisterServerEvent('baseevents:enteringAborted', function()
    TriggerClientEvent('VyronCore:Client:AbortVehicleEntering', source)
end)

RegisterServerEvent('baseevents:leftVehicle', function(veh, seat, modelName)
    TriggerClientEvent('VyronCore:Client:VehicleInfo', source, {
        vehicle = veh, seat = seat, name = modelName, event = 'Left'
    })
end)
-- ============================================================================
-- EJECUCIÓN DE COMANDOS DESDE MENÚS UI (BLINDADO)
-- ============================================================================
RegisterNetEvent('VyronCore:CallCommand', function(command, args)
    local src = source

    -- 1. Validación estricta de tipos (Evita los SCRIPT ERROR si envían números o tablas)
    if type(command) ~= 'string' then return end
    if args ~= nil and type(args) ~= 'table' then return end

    local cmdInfo = VyronCore.Commands and VyronCore.Commands.List[command:lower()]
    if not cmdInfo then return end

    local Player = VyronCore.Functions.GetPlayer(src)
    if not Player then return end

    -- 2. Validación de permisos unificada con VyronCore.Commands.Register
    if cmdInfo.permission == 'user' or VyronCore.Functions.HasPermission(src, cmdInfo.permission) then
        if cmdInfo.argsRequired and #cmdInfo.params > 0 and (not args or not args[#cmdInfo.params]) then
            VyronCore.Functions.Notify(src, _lang('error.missing_args2'), 'error')
        else
            cmdInfo.handler(src, args or {}, command)
        end
    else
        VyronCore.Functions.Notify(src, _lang('error.no_access'), 'error')
    end
end)

-- ============================================================================
-- CALLBACKS NATIVOS DE SPAWN DE VEHÍCULOS (BLINDADO CON COOLDOWN Y LÍMITES)
-- ============================================================================
local vehSpawnCooldowns = {}

VyronCore.Functions.CreateCallback('VyronCore:Server:SpawnVehicle', function(source, cb, model, coords, warp)
    local now = GetGameTimer()
    -- Cooldown de 2 segundos para evitar que un jugador llene el mapa de coches
    if vehSpawnCooldowns[source] and (now - vehSpawnCooldowns[source]) < 2000 then
        return cb(nil)
    end
    vehSpawnCooldowns[source] = now

    -- Validar que el modelo sea string o número válido
    if type(model) ~= 'string' and type(model) ~= 'number' then
        return cb(nil)
    end

    local veh = VyronCore.Functions.SpawnVehicle(source, model, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)

VyronCore.Functions.CreateCallback('VyronCore:Server:CreateVehicle', function(source, cb, model, coords, warp, vehtype)
    local now = GetGameTimer()
    if vehSpawnCooldowns[source] and (now - vehSpawnCooldowns[source]) < 2000 then
        return cb(nil)
    end
    vehSpawnCooldowns[source] = now

    if type(model) ~= 'string' and type(model) ~= 'number' then
        return cb(nil)
    end

    local veh = VyronCore.Functions.CreateVehicle(source, model, vehtype, coords, warp)
    cb(DoesEntityExist(veh) and NetworkGetNetworkIdFromEntity(veh) or nil)
end)
