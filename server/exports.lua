--[[
    Vyron Core (Vyron-core) - Exports Públicos y Mutadores Dinámicos de Catálogos
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Functions = VyronCore.Functions or {}

local resourceName = GetCurrentResourceName()

-- ============================================================================
-- ACCESO PRINCIPAL AL NÚCLEO
-- ============================================================================

local function GetCoreObject()
    return VyronCore
end

exports('GetCoreObject', GetCoreObject)

local function GetCoreVersion(invokingResource)
    local version = GetResourceMetadata(resourceName, 'version', 0) or '1.0.0'
    if invokingResource and invokingResource ~= '' then
        print(('^5[Vyron-core]^0 %s verificó la versión del núcleo: ^2v%s^0'):format(invokingResource, version))
    end
    return version
end

VyronCore.Functions.GetCoreVersion = GetCoreVersion
exports('GetCoreVersion', GetCoreVersion)

-- ============================================================================
-- EXTENSIÓN EN TIEMPO DE EJECUCIÓN (MÉTODOS Y CAMPOS)
-- ============================================================================

local function SetMethod(methodName, handler)
    if type(methodName) ~= 'string' then return false, 'invalid_method_name' end
    if VyronCore.Functions[methodName] ~= nil then return false, 'method_exists' end

    VyronCore.Functions[methodName] = handler
    exports(methodName, handler)
    TriggerEvent('VyronCore:Server:UpdateObject')
    return true, 'success'
end

VyronCore.Functions.SetMethod = SetMethod
exports('SetMethod', SetMethod)

local function SetField(fieldName, data)
    if type(fieldName) ~= 'string' then return false, 'invalid_field_name' end
    if VyronCore[fieldName] ~= nil then return false, 'field_exists' end

    VyronCore[fieldName] = data
    TriggerEvent('VyronCore:Server:UpdateObject')
    return true, 'success'
end

VyronCore.Functions.SetField = SetField
exports('SetField', SetField)

-- ============================================================================
-- FÁBRICA GENÉRICA DE MUTADORES PARA CATÁLOGOS COMPARTIDOS (Jobs, Items, Gangs, Vehicles)
-- ============================================================================

local function registerSharedMutators(tableKey, singularName, pluralName)
    local function addSingle(key, value)
        if type(key) ~= 'string' then return false, ('invalid_%s_name'):format(singularName:lower()) end
        local normalizedKey = key:lower()
        if VyronCore.Shared[tableKey][normalizedKey] then
            return false, ('%s_exists'):format(singularName:lower())
        end

        VyronCore.Shared[tableKey][normalizedKey] = value
        TriggerClientEvent('VyronCore:Client:OnSharedUpdate', -1, tableKey, normalizedKey, value)
        TriggerEvent('VyronCore:Server:UpdateObject')
        return true, 'success'
    end

    local function addMultiple(entries)
        if type(entries) ~= 'table' then return false, 'invalid_table' end
        for k, v in pairs(entries) do
            if type(k) ~= 'string' then return false, ('invalid_%s_name'):format(singularName:lower()), v end
            if VyronCore.Shared[tableKey][k:lower()] then return false, ('%s_exists'):format(singularName:lower()), v end
        end
        local normalized = {}
        for k, v in pairs(entries) do
            local nk = k:lower()
            VyronCore.Shared[tableKey][nk] = v
            normalized[nk] = v
        end
        TriggerClientEvent('VyronCore:Client:OnSharedUpdateMultiple', -1, tableKey, normalized)
        TriggerEvent('VyronCore:Server:UpdateObject')
        return true, 'success', nil
    end

    local function removeSingle(key)
        if type(key) ~= 'string' then return false, ('invalid_%s_name'):format(singularName:lower()) end
        local normalizedKey = key:lower()
        if not VyronCore.Shared[tableKey][normalizedKey] then
            return false, ('%s_not_exists'):format(singularName:lower())
        end

        VyronCore.Shared[tableKey][normalizedKey] = nil
        TriggerClientEvent('VyronCore:Client:OnSharedUpdate', -1, tableKey, normalizedKey, nil)
        TriggerEvent('VyronCore:Server:UpdateObject')
        return true, 'success'
    end

    local function updateSingle(key, value)
        if type(key) ~= 'string' then return false, ('invalid_%s_name'):format(singularName:lower()) end
        local normalizedKey = key:lower()
        if not VyronCore.Shared[tableKey][normalizedKey] then
            return false, ('%s_not_exists'):format(singularName:lower())
        end

        VyronCore.Shared[tableKey][normalizedKey] = value
        TriggerClientEvent('VyronCore:Client:OnSharedUpdate', -1, tableKey, normalizedKey, value)
        TriggerEvent('VyronCore:Server:UpdateObject')
        return true, 'success'
    end

    local addFnName = 'Add' .. singularName
    local addMultiFnName = 'Add' .. pluralName
    local removeFnName = 'Remove' .. singularName
    local updateFnName = 'Update' .. singularName

    VyronCore.Functions[addFnName] = addSingle
    VyronCore.Functions[addMultiFnName] = addMultiple
    VyronCore.Functions[removeFnName] = removeSingle
    VyronCore.Functions[updateFnName] = updateSingle

    exports(addFnName, addSingle)
    exports(addMultiFnName, addMultiple)
    exports(removeFnName, removeSingle)
    exports(updateFnName, updateSingle)
end

registerSharedMutators('Jobs', 'Job', 'Jobs')
registerSharedMutators('Items', 'Item', 'Items')
registerSharedMutators('Gangs', 'Gang', 'Gangs')
registerSharedMutators('Vehicles', 'Vehicle', 'Vehicles')

-- ============================================================================
-- SEGURIDAD Y ANTI-EXPLOIT (INTEGRADO CON VYRON_SQL)
-- ============================================================================

local function ExploitBan(playerId, origin)
    local name = GetPlayerName(playerId) or 'Desconocido'
    local license = VyronCore.Functions.GetIdentifier(playerId, 'license')
    local discord = VyronCore.Functions.GetIdentifier(playerId, 'discord')
    local ip = VyronCore.Functions.GetIdentifier(playerId, 'ip')

    VyronSQL.insert(
        'INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        { name, license, discord, ip, tostring(origin or 'Exploit detectado'), 2147483647, 'Vyron Anti-Cheat' }
    )

    local discordUrl = (VyronConfig.Server and VyronConfig.Server.discord) or ''
    DropPlayer(playerId, _lang('info.exploit_banned', { discord = discordUrl }))
    TriggerEvent('VyronCore:Server:CreateLog', 'anticheat', 'Anti-Cheat', 'red',
        ('**%s** ha sido baneado permanentemente por explotar: `%s`'):format(name, tostring(origin)), true
    )
end

VyronCore.Functions.ExploitBan = ExploitBan
exports('ExploitBan', ExploitBan)
