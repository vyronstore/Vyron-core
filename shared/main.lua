--[[
    Vyron Core (Vyron-core) - Inicialización Compartida y Exports Base
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Config = VyronConfig or {}
VyronCore.Shared = VyronCore.Shared or {}
VyronCore.ClientCallbacks = {}
VyronCore.ServerCallbacks = {}

---Obtiene el objeto principal del núcleo o solo los módulos filtrados solicitados
---@param filters? ('Config'|'Shared'|'ClientCallbacks'|'ServerCallbacks'|'PlayerData'|'Functions'|'Players'|'PlayersByCitizenId'|'PlayerBuckets'|'EntityBuckets'|'UsableItems'|'Commands')[]
---@return table
local function GetCoreObject(filters)
    if type(filters) ~= 'table' or #filters == 0 then
        return VyronCore
    end

    local results = {}
    for i = 1, #filters do
        local key = filters[i]
        if VyronCore[key] ~= nil then
            results[key] = VyronCore[key]
        end
    end

    return results
end

exports('GetCoreObject', GetCoreObject)

---Consulta cualquier tabla compartida (Jobs, Gangs, Items, Vehicles, Weapons, Locations...) o un elemento concreto
---@param namespace 'Vehicles'|'VehicleHashes'|'Items'|'Gangs'|'Jobs'|'Locations'|'Weapons'|'StarterItems'|string
---@param item? string
---@return any
function GetShared(namespace, item)
    local ns = VyronCore.Shared[namespace]
    if not ns then return nil end

    if item ~= nil then
        return ns[item]
    end

    return ns
end

exports('GetShared', GetShared)
