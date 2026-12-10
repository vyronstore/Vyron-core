--[[
    Vyron Core (Vyron-core) - Sistema Declarativo de Comandos
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Commands = {
    List = {},
    IgnoreAce = {
        ['god'] = true,
        ['user'] = true
    }
}
/*
-- Sincronización de jerarquía ACE al iniciar
CreateThread(function()
    local permissions = VyronConfig.Permissions or { 'god', 'admin', 'mod' }
    for i = 1, #permissions do
        local perm = permissions[i]
        ExecuteCommand(('add_ace vyron.%s %s allow'):format(perm, perm))
    end
end)
*/
---Registra un comando en Vyron-core con validación de argumentos y permisos ACE
---@param name string|string[]
---@param options { help: string, params?: table[], restricted?: string|string[], argsRequired?: boolean }
---@param handler fun(source: number, args: string[], rawCommand: string)
function VyronCore.Commands.Register(name, options, handler)
    local names = type(name) == 'table' and name or { name }
    local perm = options.restricted or 'user'
    local isRestricted = perm ~= 'user'

    for _, cmdName in ipairs(names) do
        local lowerName = cmdName:lower()

                RegisterCommand(lowerName, function(source, args, rawCommand)
            if isRestricted and source > 0 and not VyronCore.Functions.HasPermission(source, perm) then
                return VyronCore.Functions.Notify(source, _lang('error.no_access'), 'error')
            end

            if options.argsRequired and options.params and #args < #options.params then
                if source > 0 then
                    VyronCore.Functions.Notify(source, _lang('error.missing_args2'), 'error')
                else
                    print(('[Vyron-core] Faltan argumentos para /%s'):format(lowerName))
                end
                return
            end

            handler(source, args, rawCommand)
        end, false)


        if type(perm) == 'table' then
            for _, p in ipairs(perm) do
                if not VyronCore.Commands.IgnoreAce[p] then
                    ExecuteCommand(('add_ace vyron.%s command.%s allow'):format(p, lowerName))
                end
            end
        elseif not VyronCore.Commands.IgnoreAce[perm] then
            ExecuteCommand(('add_ace vyron.%s command.%s allow'):format(perm, lowerName))
        end

        VyronCore.Commands.List[lowerName] = {
            name = lowerName,
            permission = perm,
            help = options.help or '',
            params = options.params or {},
            argsRequired = options.argsRequired == true,
            handler = handler
        }
    end
end

---Actualiza las sugerencias del chat del jugador según sus permisos reales
---@param source number
function VyronCore.Commands.Refresh(source)
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return end

    local suggestions = {}
    for cmd, info in pairs(VyronCore.Commands.List) do
        if info.permission == 'user' or IsPlayerAceAllowed(tostring(source), 'command.' .. cmd) then
            suggestions[#suggestions + 1] = {
                name = '/' .. cmd,
                help = info.help,
                params = info.params
            }
        else
            TriggerClientEvent('chat:removeSuggestion', source, '/' .. cmd)
        end
    end
    TriggerClientEvent('chat:addSuggestions', source, suggestions)
end

-- ============================================================================
-- COMANDOS DE ADMINISTRACIÓN Y TELETRANSPORTE
-- ============================================================================

VyronCore.Commands.Register('tp', {
    help = _lang('command.tp.help'),
    restricted = 'admin',
    params = {
        { name = 'id/zona/x', help = 'ID jugador, nombre de zona o coordenada X' },
        { name = 'y',         help = 'Coordenada Y (opcional)' },
        { name = 'z',         help = 'Coordenada Z (opcional)' }
    }
}, function(source, args)
    if not args[1] then
        return VyronCore.Functions.Notify(source, _lang('error.missing_args'), 'error')
    end

    if not args[2] and not args[3] then
        local targetId = tonumber(args[1])
        if targetId then
            local targetPed = GetPlayerPed(targetId)
            if targetPed ~= 0 then
                TriggerClientEvent('VyronCore:Command:TeleportToCoords', source, GetEntityCoords(targetPed))
            else
                VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
            end
            return
        end

        local loc = VyronCore.Shared.GetLocation(args[1])
        if loc then
            TriggerClientEvent('VyronCore:Command:TeleportToCoords', source, loc)
        else
            VyronCore.Functions.Notify(source, _lang('error.location_not_exist'), 'error')
        end
        return
    end

    local x = tonumber((args[1]:gsub(',', '')))
    local y = tonumber((args[2] or ''):gsub(',', ''))
    local z = tonumber((args[3] or ''):gsub(',', ''))
    local w = args[4] and tonumber((args[4]:gsub(',', ''))) or false

    if x and y and z then
        TriggerClientEvent('VyronCore:Command:TeleportToCoords', source,
            vector4(x + 0.0, y + 0.0, z + 0.0, w and (w + 0.0) or 0.0))
    else
        VyronCore.Functions.Notify(source, _lang('error.wrong_format'), 'error')
    end
end)

VyronCore.Commands.Register('tpm', {
    help = _lang('command.tpm.help'),
    restricted = 'admin'
}, function(source)
    TriggerClientEvent('VyronCore:Command:GoToMarker', source)
end)

VyronCore.Commands.Register('goto', {
    help = 'Teletransportarse hacia un jugador',
    restricted = 'admin',
    argsRequired = true,
    params = { { name = 'id', help = 'ID del jugador' } }
}, function(source, args)
    local targetId = tonumber(args[1])
    local targetPed = targetId and GetPlayerPed(targetId) or 0
    if targetPed == 0 then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    TriggerClientEvent('VyronCore:Command:TeleportToCoords', source, GetEntityCoords(targetPed))
end)

VyronCore.Commands.Register('bring', {
    help = 'Traer a un jugador hacia tu posición',
    restricted = 'admin',
    argsRequired = true,
    params = { { name = 'id', help = 'ID del jugador' } }
}, function(source, args)
    local targetId = tonumber(args[1])
    local targetPed = targetId and GetPlayerPed(targetId) or 0
    if targetPed == 0 then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    TriggerClientEvent('VyronCore:Command:TeleportToCoords', targetId, GetEntityCoords(GetPlayerPed(source)))
end)

VyronCore.Commands.Register('announce', {
    help = 'Envía un anuncio global a todos los jugadores',
    restricted = 'admin',
    argsRequired = true,
    params = { { name = 'mensaje', help = 'Texto del anuncio' } }
}, function(_, args)
    local msg = table.concat(args, ' ')
    TriggerClientEvent('vyron_lib:client:notify', -1, {
        title = 'ANUNCIO DEL SERVIDOR',
        description = msg,
        type = 'warning',
        duration = 8000
    })
end)

VyronCore.Commands.Register('togglepvp', {
    help = _lang('command.togglepvp.help'),
    restricted = 'admin'
}, function(source)
    VyronConfig.Server.pvp = not VyronConfig.Server.pvp
    TriggerClientEvent('VyronCore:Client:PvpHasToggled', -1, VyronConfig.Server.pvp)
    VyronCore.Functions.Notify(source, ('PVP %s'):format(VyronConfig.Server.pvp and 'Activado' or 'Desactivado'), 'info')
end)
-- ============================================================================
-- PERMISOS Y ESTADO DEL SERVIDOR
-- ============================================================================

VyronCore.Commands.Register('addpermission', {
    help = _lang('command.addpermission.help'),
    restricted = 'god',
    argsRequired = true,
    params = {
        { name = 'id',      help = 'ID del jugador' },
        { name = 'permiso', help = 'Nivel de permiso (god, admin, mod)' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    VyronCore.Functions.AddPermission(target.PlayerData.source, tostring(args[2]):lower())
    VyronCore.Functions.Notify(source, 'Permiso asignado correctamente.', 'success')
end)

VyronCore.Commands.Register('removepermission', {
    help = _lang('command.removepermission.help'),
    restricted = 'god',
    argsRequired = true,
    params = {
        { name = 'id',      help = 'ID del jugador' },
        { name = 'permiso', help = 'Nivel de permiso' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    VyronCore.Functions.RemovePermission(target.PlayerData.source, tostring(args[2]):lower())
    VyronCore.Functions.Notify(source, 'Permiso revocado correctamente.', 'success')
end)

VyronCore.Commands.Register('openserver', {
    help = _lang('command.openserver.help'),
    restricted = 'admin'
}, function(source)
    if not VyronConfig.Server.closed then
        return VyronCore.Functions.Notify(source, _lang('error.server_already_open'), 'error')
    end
    VyronConfig.Server.closed = false
    VyronCore.Functions.Notify(source, _lang('success.server_opened'), 'success')
end)

VyronCore.Commands.Register('closeserver', {
    help = _lang('command.closeserver.help'),
    restricted = 'admin',
    params = { { name = 'motivo', help = 'Motivo del cierre' } }
}, function(source, args)
    if VyronConfig.Server.closed then
        return VyronCore.Functions.Notify(source, _lang('error.server_already_closed'), 'error')
    end
    local reason = #args > 0 and table.concat(args, ' ') or 'Servidor en mantenimiento'
    VyronConfig.Server.closed = true
    VyronConfig.Server.closedReason = reason

    for src in pairs(VyronCore.Players) do
        if not VyronCore.Functions.HasPermission(src, 'admin') then
            VyronCore.Functions.Kick(src, reason)
        end
    end
    VyronCore.Functions.Notify(source, _lang('success.server_closed'), 'success')
end)

-- ============================================================================
-- VEHÍCULOS Y LIMPIEZA DE ENTIDADES
-- ============================================================================

VyronCore.Commands.Register('car', {
    help = _lang('command.car.help'),
    restricted = 'admin',
    argsRequired = true,
    params = { { name = 'modelo', help = 'Nombre del modelo (ej. sultan)' } }
}, function(source, args)
    TriggerClientEvent('VyronCore:Command:SpawnVehicle', source, args[1])
end)

VyronCore.Commands.Register('dv', {
    help = _lang('command.dv.help'),
    restricted = 'admin',
    params = { { name = 'radio', help = 'Radio en metros (opcional)' } }
}, function(source, args)
    local radius = tonumber(args[1])
    if radius and radius > 0 then
        local pedCoords = GetEntityCoords(GetPlayerPed(source))
        local count = 0
        for _, veh in ipairs(GetAllVehicles()) do
            if #(GetEntityCoords(veh) - pedCoords) <= radius then
                DeleteEntity(veh)
                count += 1
            end
        end
        VyronCore.Functions.Notify(source, ('Eliminados %d vehículos en un radio de %dm.'):format(count, radius),
            'success')
    else
        TriggerClientEvent('VyronCore:Command:DeleteVehicle', source)
    end
end)

VyronCore.Commands.Register('dvall', {
    help = _lang('command.dvall.help'),
    restricted = 'admin'
}, function(source)
    local vehicles = GetAllVehicles()
    for _, veh in ipairs(vehicles) do
        DeleteEntity(veh)
    end
    VyronCore.Functions.Notify(source, ('Eliminados %d vehículos del mapa.'):format(#vehicles), 'info')
end)

VyronCore.Commands.Register('dvp', {
    help = _lang('command.dvp.help'),
    restricted = 'admin'
}, function()
    for _, ped in ipairs(GetAllPeds()) do
        if not IsPedAPlayer(ped) then DeleteEntity(ped) end
    end
end)

VyronCore.Commands.Register('dvo', {
    help = _lang('command.dvo.help'),
    restricted = 'admin'
}, function()
    for _, obj in ipairs(GetAllObjects()) do
        DeleteEntity(obj)
    end
end)

-- ============================================================================
-- ECONOMÍA, TRABAJOS Y BANDAS
-- ============================================================================

VyronCore.Commands.Register('givemoney', {
    help = _lang('command.givemoney.help'),
    restricted = 'admin',
    argsRequired = true,
    params = {
        { name = 'id',       help = 'ID del jugador' },
        { name = 'tipo',     help = 'cash / bank / crypto' },
        { name = 'cantidad', help = 'Cantidad' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    local amount = tonumber(args[3])
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    if not amount or amount <= 0 then
        return VyronCore.Functions.Notify(source, _lang('error.wrong_format'), 'error')
    end
    target.Functions.AddMoney(tostring(args[2]):lower(), amount, 'Admin give money')
end)

VyronCore.Commands.Register('setmoney', {
    help = _lang('command.setmoney.help'),
    restricted = 'admin',
    argsRequired = true,
    params = {
        { name = 'id',       help = 'ID del jugador' },
        { name = 'tipo',     help = 'cash / bank / crypto' },
        { name = 'cantidad', help = 'Cantidad' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    local amount = tonumber(args[3])
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    if not amount or amount < 0 then
        return VyronCore.Functions.Notify(source, _lang('error.wrong_format'), 'error')
    end
    target.Functions.SetMoney(tostring(args[2]):lower(), amount, 'Admin set money')
end)

VyronCore.Commands.Register('job', {
    help = _lang('command.job.help')
}, function(source)
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return end
    local job = Player.PlayerData.job
    VyronCore.Functions.Notify(source, _lang('info.job_info', {
        value = job.label,
        value2 = job.grade.name,
        value3 = job.onduty and 'En servicio' or 'Fuera de servicio'
    }), 'info')
end)

VyronCore.Commands.Register('duty', {
    help = 'Entrar o salir de servicio en tu trabajo actual'
}, function(source)
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return end
    local newDuty = not Player.PlayerData.job.onduty
    Player.Functions.SetJobDuty(newDuty)
    VyronCore.Functions.Notify(source, newDuty and 'Has entrado de servicio.' or 'Has salido de servicio.', 'info')
end)

VyronCore.Commands.Register('setjob', {
    help = _lang('command.setjob.help'),
    restricted = 'admin',
    argsRequired = true,
    params = {
        { name = 'id',      help = 'ID del jugador' },
        { name = 'trabajo', help = 'Código del trabajo' },
        { name = 'rango',   help = 'Nivel de rango' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    target.Functions.SetJob(tostring(args[2]):lower(), tonumber(args[3]) or 0)
end)

VyronCore.Commands.Register('gang', {
    help = _lang('command.gang.help')
}, function(source)
    local Player = VyronCore.Functions.GetPlayer(source)
    if not Player then return end
    local gang = Player.PlayerData.gang
    VyronCore.Functions.Notify(source, _lang('info.gang_info', {
        value = gang.label,
        value2 = gang.grade.name
    }), 'info')
end)

VyronCore.Commands.Register('setgang', {
    help = _lang('command.setgang.help'),
    restricted = 'admin',
    argsRequired = true,
    params = {
        { name = 'id',    help = 'ID del jugador' },
        { name = 'banda', help = 'Código de banda' },
        { name = 'rango', help = 'Nivel de rango' }
    }
}, function(source, args)
    local target = VyronCore.Functions.GetPlayer(tonumber(args[1]))
    if not target then
        return VyronCore.Functions.Notify(source, _lang('error.not_online'), 'error')
    end
    target.Functions.SetGang(tostring(args[2]):lower(), tonumber(args[3]) or 0)
end)

-- ============================================================================
-- COMUNICACIÓN Y ROL (/ooc, /me, /do)
-- ============================================================================

VyronCore.Commands.Register('ooc', {
    help = _lang('command.ooc.help'),
    argsRequired = true,
    params = { { name = 'mensaje', help = 'Mensaje fuera de personaje' } }
}, function(source, args)
    local message = table.concat(args, ' ')
    local senderCoords = GetEntityCoords(GetPlayerPed(source))
    local senderName = GetPlayerName(source)

    for _, src in pairs(VyronCore.Functions.GetPlayers()) do
        local dist = #(senderCoords - GetEntityCoords(GetPlayerPed(src)))
        if src == source or dist < 20.0 then
            TriggerClientEvent('chat:addMessage', src, {
                color = { 120, 180, 255 },
                multiline = true,
                args = { ('OOC | %s [%d]'):format(senderName, source), message }
            })
        elseif VyronCore.Functions.HasPermission(src, 'admin') and VyronCore.Functions.IsOptin(src) then
            TriggerClientEvent('chat:addMessage', src, {
                color = { 255, 200, 100 },
                multiline = true,
                args = { ('OOC Global | %s [%d]'):format(senderName, source), message }
            })
        end
    end
end)
VyronCore.Commands.Register('me', {
    help = _lang('command.me.help'),
    argsRequired = true,
    params = { { name = 'acción', help = 'Acción de tu personaje' } }
}, function(source, args)
    local msg = table.concat(args, ' '):gsub('[~<].-[>~]', '')
    local senderCoords = GetEntityCoords(GetPlayerPed(source))
    for _, src in pairs(VyronCore.Functions.GetPlayers()) do
        if src == source or #(senderCoords - GetEntityCoords(GetPlayerPed(src))) < 20.0 then
            TriggerClientEvent('VyronCore:Command:ShowMe3D', src, source, msg)
        end
    end
end)
VyronCore.Commands.Register('do', {
    help = 'Describe una situación o entorno alrededor de tu personaje',
    argsRequired = true,
    params = { { name = 'entorno', help = 'Descripción de entorno' } }
}, function(source, args)
    local msg = table.concat(args, ' '):gsub('[~<].-[>~]', '')
    local senderCoords = GetEntityCoords(GetPlayerPed(source))
    for _, src in pairs(VyronCore.Functions.GetPlayers()) do
        if src == source or #(senderCoords - GetEntityCoords(GetPlayerPed(src))) < 20.0 then
            TriggerClientEvent('VyronCore:Command:ShowDo3D', src, source, msg)
        end
    end
end)
