--[[
    Vyron Core (Vyron-core) - Funciones del Servidor y Puente SQL
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Players = VyronCore.Players or {}
VyronCore.PlayersByCitizenId = VyronCore.PlayersByCitizenId or {}
VyronCore.PlayerBuckets = VyronCore.PlayerBuckets or {}
VyronCore.EntityBuckets = VyronCore.EntityBuckets or {}
VyronCore.UsableItems = VyronCore.UsableItems or {}
VyronCore.Commands = VyronCore.Commands or {}
VyronCore.Functions = VyronCore.Functions or {}

-- ============================================================================
-- PUENTE SÍNCRONO/ASÍNCRONO PARA VYRON_SQL
-- ============================================================================

VyronSQL = VyronSQL or {}

local function wrapSqlMethod(method)
    return function(query, params)
        local p = promise.new()
        exports['Vyron_sql'][method](exports['Vyron_sql'], query, params or {}, function(result, err)
            if err then
                print(('^1[Vyron-core:SQL] Error en %s: %s^0'):format(method, tostring(err)))
                p:resolve(nil)
            else
                p:resolve(result)
            end
        end, 'Vyron-core')
        return Citizen.Await(p)
    end
end

VyronSQL.query = wrapSqlMethod('query')
VyronSQL.single = wrapSqlMethod('single')
VyronSQL.scalar = wrapSqlMethod('scalar')
VyronSQL.insert = wrapSqlMethod('insert')
VyronSQL.update = wrapSqlMethod('update')
VyronSQL.prepare = wrapSqlMethod('prepare')

function VyronSQL.transaction(queries)
    local p = promise.new()
    exports['Vyron_sql']:transaction(queries, function(success, err)
        if err then
            print(('^1[Vyron-core:SQL] Error en transacción: %s^0'):format(tostring(err)))
            p:resolve(false)
        else
            p:resolve(success == true)
        end
    end, 'Vyron-core')
    return Citizen.Await(p)
end

CreateThread(function()
    if GetResourceState('Vyron_lib') ~= 'started' then
        print('^1[Vyron-core] ERROR CRÍTICO: Vyron_lib no está iniciado.^0')
        return
    end
    if GetResourceState('Vyron_sql') ~= 'started' then
        print('^1[Vyron-core] ERROR CRÍTICO: Vyron_sql no está iniciado.^0')
        return
    end

    local attempts = 0
    while not exports['Vyron_sql']:isReady() and attempts < 50 do
        Wait(100)
        attempts += 1
    end

    if exports['Vyron_sql']:isReady() then
        print(('^5[Vyron-core]^0 Núcleo inicializado correctamente (v%s) | Idioma: ^2%s^0'):format(
            GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or '1.0.0',
            VyronConfig.Locale or 'es'
        ))
    else
        print('^1[Vyron-core] ERROR CRÍTICO: Vyron_sql no logró conectar con la base de datos.^0')
    end
end)

-- ============================================================================
-- GETTERS DE ENTIDADES Y JUGADORES
-- ============================================================================

function VyronCore.Functions.GetCoords(entity)
    local coords = GetEntityCoords(entity, false)
    local heading = GetEntityHeading(entity)
    return vector4(coords.x, coords.y, coords.z, heading)
end

function VyronCore.Functions.GetIdentifier(source, idtype)
    if GetConvarInt('sv_fxdkMode', 0) == 1 then return 'license:fxdk' end
    return GetPlayerIdentifierByType(source,
        idtype or (VyronConfig.Characters and VyronConfig.Characters.identifierType) or 'license')
end

function VyronCore.Functions.GetSource(identifier)
    for src, _ in pairs(VyronCore.Players) do
        local idens = GetPlayerIdentifiers(src)
        for _, id in pairs(idens) do
            if identifier == id then return src end
        end
    end
    return 0
end

function VyronCore.Functions.GetPlayer(source)
    if tonumber(source) ~= nil then
        return VyronCore.Players[tonumber(source)]
    else
        return VyronCore.Players[VyronCore.Functions.GetSource(source)]
    end
end

function VyronCore.Functions.GetPlayerByCitizenId(citizenid)
    return VyronCore.PlayersByCitizenId[citizenid]
end

function VyronCore.Functions.GetOfflinePlayerByCitizenId(citizenid)
    if VyronCore.Player and VyronCore.Player.GetOfflinePlayer then
        return VyronCore.Player.GetOfflinePlayer(citizenid)
    end
    return nil
end

function VyronCore.Functions.GetPlayerByLicense(license)
    if VyronCore.Player and VyronCore.Player.GetPlayerByLicense then
        return VyronCore.Player.GetPlayerByLicense(license)
    end
    return nil
end

function VyronCore.Functions.GetPlayerByPhone(number)
    for _, Player in pairs(VyronCore.Players) do
        if Player.PlayerData.charinfo and tostring(Player.PlayerData.charinfo.phone) == tostring(number) then
            return Player
        end
    end
    return nil
end

function VyronCore.Functions.GetPlayerByAccount(account)
    for _, Player in pairs(VyronCore.Players) do
        if Player.PlayerData.charinfo and Player.PlayerData.charinfo.account == account then
            return Player
        end
    end
    return nil
end

function VyronCore.Functions.GetPlayerByCharInfo(property, value)
    for _, Player in pairs(VyronCore.Players) do
        local charinfo = Player.PlayerData.charinfo
        if charinfo and charinfo[property] ~= nil and charinfo[property] == value then
            return Player
        end
    end
    return nil
end

function VyronCore.Functions.GetPlayers()
    local sources = {}
    for k in pairs(VyronCore.Players) do
        sources[#sources + 1] = k
    end
    return sources
end

function VyronCore.Functions.GetVyronPlayers()
    return VyronCore.Players
end

function VyronCore.Functions.GetPlayersByJob(job, checkOnDuty)
    local players = {}
    local count = 0
    for src, Player in pairs(VyronCore.Players) do
        local playerData = Player.PlayerData
        if playerData.job.name == job or playerData.job.type == job then
            if checkOnDuty then
                if playerData.job.onduty then
                    players[#players + 1] = src
                    count += 1
                end
            else
                players[#players + 1] = src
                count += 1
            end
        end
    end
    return players, count
end

function VyronCore.Functions.GetPlayersOnDuty(job)
    return VyronCore.Functions.GetPlayersByJob(job, true)
end

function VyronCore.Functions.GetDutyCount(job)
    local _, count = VyronCore.Functions.GetPlayersByJob(job, true)
    return count
end

function VyronCore.Functions.GetClosestPlayer(source, coords)
    local ped = GetPlayerPed(source)
    local players = GetPlayers()
    local closestDistance, closestPlayer = -1, -1
    if coords then
        coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords
    else
        coords = GetEntityCoords(ped)
    end
    for i = 1, #players do
        local playerId = tonumber(players[i])
        local playerPed = GetPlayerPed(playerId)
        if playerPed ~= ped then
            local distance = #(GetEntityCoords(playerPed) - coords)
            if closestDistance == -1 or distance < closestDistance then
                closestPlayer = playerId
                closestDistance = distance
            end
        end
    end
    return closestPlayer, closestDistance
end

function VyronCore.Functions.GetClosestObject(source, coords)
    local ped = GetPlayerPed(source)
    local objects = GetAllObjects()
    local closestDistance, closestObject = -1, -1
    if coords then
        coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords
    else
        coords = GetEntityCoords(ped)
    end
    for i = 1, #objects do
        local distance = #(GetEntityCoords(objects[i]) - coords)
        if closestDistance == -1 or distance < closestDistance then
            closestObject = objects[i]
            closestDistance = distance
        end
    end
    return closestObject, closestDistance
end

function VyronCore.Functions.GetClosestVehicle(source, coords)
    local ped = GetPlayerPed(source)
    local vehicles = GetAllVehicles()
    local closestDistance, closestVehicle = -1, -1
    if coords then
        coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords
    else
        coords = GetEntityCoords(ped)
    end
    for i = 1, #vehicles do
        local distance = #(GetEntityCoords(vehicles[i]) - coords)
        if closestDistance == -1 or distance < closestDistance then
            closestVehicle = vehicles[i]
            closestDistance = distance
        end
    end
    return closestVehicle, closestDistance
end

function VyronCore.Functions.GetClosestPed(source, coords)
    local ped = GetPlayerPed(source)
    local peds = GetAllPeds()
    local closestDistance, closestPed = -1, -1
    if coords then
        coords = type(coords) == 'table' and vector3(coords.x, coords.y, coords.z) or coords
    else
        coords = GetEntityCoords(ped)
    end
    for i = 1, #peds do
        if peds[i] ~= ped then
            local distance = #(GetEntityCoords(peds[i]) - coords)
            if closestDistance == -1 or distance < closestDistance then
                closestPed = peds[i]
                closestDistance = distance
            end
        end
    end
    return closestPed, closestDistance
end

-- ============================================================================
-- ROUTING BUCKETS (INSTANCIAS)
-- ============================================================================

function VyronCore.Functions.GetBucketObjects()
    return VyronCore.PlayerBuckets, VyronCore.EntityBuckets
end

function VyronCore.Functions.SetPlayerBucket(source, bucket)
    if source and bucket ~= nil then
        local plicense = VyronCore.Functions.GetIdentifier(source, 'license')
        Player(source).state:set('instance', bucket, true)
        SetPlayerRoutingBucket(source, bucket)
        if plicense then
            VyronCore.PlayerBuckets[plicense] = { id = source, bucket = bucket }
        end
        return true
    end
    return false
end

function VyronCore.Functions.SetEntityBucket(entity, bucket)
    if entity and bucket ~= nil then
        SetEntityRoutingBucket(entity, bucket)
        VyronCore.EntityBuckets[entity] = { id = entity, bucket = bucket }
        return true
    end
    return false
end

function VyronCore.Functions.GetPlayersInBucket(bucket)
    local pool = {}
    for _, v in pairs(VyronCore.PlayerBuckets) do
        if v.bucket == bucket then pool[#pool + 1] = v.id end
    end
    return pool
end

function VyronCore.Functions.GetEntitiesInBucket(bucket)
    local pool = {}
    for _, v in pairs(VyronCore.EntityBuckets) do
        if v.bucket == bucket then pool[#pool + 1] = v.id end
    end
    return pool
end

-- ============================================================================
-- VEHÍCULOS, SALARIOS, CALLBACKS E ÍTEMS
-- ============================================================================
function VyronCore.Functions.SpawnVehicle(source, model, coords, warp)
    local ped = GetPlayerPed(source)
    model = type(model) == 'string' and joaat(model) or model
    if not coords then coords = GetEntityCoords(ped) end
    local heading = coords.w or 0.0
    local veh = CreateVehicle(model, coords.x, coords.y, coords.z, heading, true, true)
    local t = 0
    while not DoesEntityExist(veh) and t < 1000 do
        Wait(0)
        t += 1
    end
    if warp and DoesEntityExist(veh) then
        t = 0
        while GetVehiclePedIsIn(ped, false) ~= veh and t < 100 do
            Wait(0)
            t += 1
            TaskWarpPedIntoVehicle(ped, veh, -1)
        end
    end
    t = 0
    while DoesEntityExist(veh) and NetworkGetEntityOwner(veh) ~= source and t < 1000 do
        Wait(0)
        t += 1
    end
    return veh
end

function VyronCore.Functions.CreateVehicle(source, model, vehtype, coords, warp)
    model = type(model) == 'string' and joaat(model) or model
    vehtype = vehtype or 'automobile'
    if not coords then coords = GetEntityCoords(GetPlayerPed(source)) end
    local heading = coords.w or 0.0
    local veh = CreateVehicleServerSetter(model, vehtype, coords.x, coords.y, coords.z, heading)
    local t = 0
    while not DoesEntityExist(veh) and t < 1000 do
        Wait(0)
        t += 1
    end
    if warp and DoesEntityExist(veh) then
        TaskWarpPedIntoVehicle(GetPlayerPed(source), veh, -1)
    end
    return veh
end

function PaycheckInterval()
    local interval = (VyronConfig.Money and VyronConfig.Money.paycheckInterval) or 30
    if not next(VyronCore.Players) then
        SetTimeout(interval * 60 * 1000, PaycheckInterval)
        return
    end
    CreateThread(function()
        for _, Player in pairs(VyronCore.Players) do
            if Player and Player.PlayerData and Player.PlayerData.job then
                local jobName = Player.PlayerData.job.name
                local jobData = VyronCore.Shared.Jobs[jobName]
                local gradeLevel = tostring(Player.PlayerData.job.grade and Player.PlayerData.job.grade.level or 0)
                local gradeData = jobData and jobData.grades and jobData.grades[gradeLevel]
                local payment = (gradeData and gradeData.payment) or Player.PlayerData.job.payment or 0
                if payment > 0 and ((jobData and jobData.offDutyPay) or Player.PlayerData.job.onduty) then
                    Player.Functions.AddMoney('bank', payment, 'paycheck')
                    VyronCore.Functions.Notify(
                        Player.PlayerData.source,
                        _lang('info.received_paycheck', { value = VyronCore.Shared.FormatMoney(payment) }),
                        'success'
                    )
                end
                Wait(50)
            end
        end
    end)
    SetTimeout(interval * 60 * 1000, PaycheckInterval)
end

function VyronCore.Functions.TriggerClientCallback(name, source, ...)
    if not source then return end
    local cb = nil
    local args = { ... }
    if VyronCore.Shared.IsFunction(args[1]) then
        cb = args[1]
        table.remove(args, 1)
    end
    local key = name .. tostring(source)
    VyronCore.ClientCallbacks[key] = {
        callback = cb,
        promise = promise.new()
    }
    TriggerClientEvent('VyronCore:Client:TriggerClientCallback', source, name, table.unpack(args))
    if cb == nil then
        Citizen.Await(VyronCore.ClientCallbacks[key].promise)
        local value = VyronCore.ClientCallbacks[key].promise.value
        VyronCore.ClientCallbacks[key] = nil
        return value
    end
end

function VyronCore.Functions.CreateCallback(name, cb)
    VyronCore.ServerCallbacks[name] = cb
end

function VyronCore.Functions.CreateUseableItem(item, data)
    local rawFunc = nil
    if type(data) == 'table' then
        if rawget(data, '__cfx_functionReference') then
            rawFunc = data
        elseif data.cb then
            rawFunc = data.cb
        elseif data.callback then
            rawFunc = data.callback
        end
    elseif type(data) == 'function' then
        rawFunc = data
    end
    if rawFunc then
        VyronCore.UsableItems[item] = {
            func = rawFunc,
            resource = GetInvokingResource()
        }
    end
end

function VyronCore.Functions.CanUseItem(item)
    return VyronCore.UsableItems[item]
end

function VyronCore.Functions.UseItem(source, item)
    if GetResourceState('Vyron_inventory') == 'started' then
        exports['Vyron_inventory']:UseItem(source, item)
        return
    end
    local usable = VyronCore.UsableItems[item]
    if usable and usable.func then
        usable.func(source, item)
    end
end

function VyronCore.Functions.HasItem(source, items, amount)
    if GetResourceState('Vyron_inventory') == 'started' then
        return exports['Vyron_inventory']:HasItem(source, items, amount)
    end
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return false end
    return Player.Functions.HasItem(items, amount)
end

-- ============================================================================
-- PERMISOS, EXPULSIONES, BANS Y NOTIFICACIONES
-- ============================================================================
function VyronCore.Functions.Kick(source, reason, setKickReason, deferrals)
    local discord = (VyronConfig.Server and VyronConfig.Server.discord) or ''
    reason = ('\n%s\n🔸 Discord: %s'):format(reason, discord)
    if setKickReason then setKickReason(reason) end
    CreateThread(function()
        if deferrals then
            deferrals.update(reason)
            Wait(2500)
        end
        if source then DropPlayer(source, reason) end
    end)
end

function VyronCore.Functions.IsWhitelisted(source)
    if not (VyronConfig.Server and VyronConfig.Server.whitelist) then return true end
    return VyronCore.Functions.HasPermission(source, 'admin')
end

function VyronCore.Functions.AddPermission(source, permission)
    if not IsPlayerAceAllowed(source, permission) then
        ExecuteCommand(('add_principal player.%s vyron.%s'):format(source, permission))
        if VyronCore.Commands and VyronCore.Commands.Refresh then
            VyronCore.Commands.Refresh(source)
        end
    end
end

function VyronCore.Functions.RemovePermission(source, permission)
    if permission then
        if IsPlayerAceAllowed(source, permission) then
            ExecuteCommand(('remove_principal player.%s vyron.%s'):format(source, permission))
            if VyronCore.Commands and VyronCore.Commands.Refresh then
                VyronCore.Commands.Refresh(source)
            end
        end
    else
        for _, perm in pairs(VyronConfig.Permissions or {}) do
            if IsPlayerAceAllowed(source, perm) then
                ExecuteCommand(('remove_principal player.%s vyron.%s'):format(source, perm))
            end
        end
        if VyronCore.Commands and VyronCore.Commands.Refresh then
            VyronCore.Commands.Refresh(source)
        end
    end
end

function VyronCore.Functions.HasPermission(source, permission)
    local src = tostring(source)
    if type(permission) == 'string' then
        return IsPlayerAceAllowed(src, 'vyron.' .. permission)
    elseif type(permission) == 'table' then
        for _, permLevel in pairs(permission) do
            if IsPlayerAceAllowed(src, 'vyron.' .. permLevel) then
                return true
            end
        end
    end
    return false
end



function VyronCore.Functions.GetPermission(source)
    local perms = {}
    for _, v in pairs(VyronConfig.Permissions or {}) do
        if VyronCore.Functions.HasPermission(source, v) then
            perms[v] = true
        end
    end
    return perms
end

function VyronCore.Functions.IsOptin(source)
    if not VyronCore.Functions.HasPermission(source, 'admin') then return false end
    local Player = VyronCore.Functions.GetPlayer(source)
    return Player and Player.PlayerData.optin or false
end

function VyronCore.Functions.ToggleOptin(source)
    if not VyronCore.Functions.HasPermission(source, 'admin') then return end
    local Player = VyronCore.Functions.GetPlayer(source)
    if Player then
        Player.PlayerData.optin = not Player.PlayerData.optin
        Player.Functions.SetPlayerData('optin', Player.PlayerData.optin)
    end
end

function VyronCore.Functions.IsPlayerBanned(source)
    local plicense = VyronCore.Functions.GetIdentifier(source, 'license')
    if not plicense then return false end
    local result = VyronSQL.single('SELECT id, reason, expire FROM bans WHERE license = ?', { plicense })
    if not result then return false end
    if os.time() < tonumber(result.expire or 0) then
        local timeTable = os.date('*t', tonumber(result.expire))
        local msg = ('Has sido baneado del servidor:\n%s\nTu sanción expira el %02d/%02d/%d a las %02d:%02d'):format(
            result.reason or 'Sin motivo especificado',
            timeTable.day, timeTable.month, timeTable.year, timeTable.hour, timeTable.min
        )
        return true, msg
    else
        VyronSQL.query('DELETE FROM bans WHERE id = ?', { result.id })
    end
    return false
end

function VyronCore.Functions.GetDatabaseInfo()
    local details = { exists = false, database = '' }
    local connectionString = GetConvar('vyron_sql_connection', '')
    if connectionString == '' then
        connectionString = GetConvar('mysql_connection_string', '')
    end
    if connectionString == '' then return details end
    if connectionString:find('mysql://') then
        local stripped = connectionString:sub(9)
        local slashPos = stripped:find('/')
        if slashPos then
            details.database = stripped:sub(slashPos + 1):gsub('[%?]+[%w%p]*$', '')
            details.exists = true
        end
    else
        for part in connectionString:gmatch('[^;]+') do
            local k, v = part:match('^%s*(.-)%s*=%s*(.-)%s*$')

            if k and (k:lower() == 'database' or k:lower() == 'db') then
                details.database = v
                details.exists = true
                break
            end
        end
    end
    return details
end

function VyronCore.Functions.IsLicenseInUse(license)
    local players = GetPlayers()
    for _, player in pairs(players) do
        if VyronCore.Functions.GetIdentifier(player, 'license') == license then
            return true
        end
    end
    return false
end

function VyronCore.Functions.Notify(source, text, texttype, length)
    TriggerClientEvent('vyron_lib:client:notify', source, {
        title = (VyronConfig.Server and VyronConfig.Server.name) or 'Vyron Core',
        description = text,
        type = texttype or 'info',
        duration = length or (VyronConfig.Notify and VyronConfig.Notify.duration) or 5000
    })
end

RegisterNetEvent('Vyron:Notify', function(text, texttype, length)
    local src = source
    if not src or src == 0 then return end
    VyronCore.Functions.Notify(src, text, texttype, length)
end)

for functionName, func in pairs(VyronCore.Functions) do
    if type(func) == 'function' then
        exports(functionName, func)
    end
end
