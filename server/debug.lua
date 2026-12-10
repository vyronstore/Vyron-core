--[[
    Vyron Core (Vyron-core) - Sistema de Telemetría y Depuración
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}

---Imprime de forma recursiva y segura cualquier estructura de datos en consola
---@param tbl any
---@param indent? number
---@param visited? table
local function dumpTable(tbl, indent, visited)
    indent = indent or 0
    visited = visited or {}

    if type(tbl) ~= 'table' then
        print(('%s ^0%s'):format(string.rep('  ', indent), tostring(tbl)))
        return
    end

    if visited[tbl] then
        print(('%s ^8[Referencia Circular]^0'):format(string.rep('  ', indent)))
        return
    end
    visited[tbl] = true

    for k, v in pairs(tbl) do
        local vType = type(v)
        local prefix = ('%s ^3%s:^0'):format(string.rep('  ', indent), tostring(k))

        if vType == 'table' then
            print(prefix)
            dumpTable(v, indent + 1, visited)
        elseif vType == 'boolean' then
            print(('%s ^1%s^0'):format(prefix, tostring(v)))
        elseif vType == 'function' then
            print(('%s ^9[function]^0'):format(prefix))
        elseif vType == 'number' then
            print(('%s ^5%s^0'):format(prefix, tostring(v)))
        elseif vType == 'string' then
            print(('%s ^2\'%s\'^0'):format(prefix, v))
        else
            print(('%s ^6%s^0'):format(prefix, tostring(v)))
        end
    end
end

---Imprime un volcado de depuración en consola indicando el recurso origen
---@param tbl any
---@param indent? number
function VyronCore.Debug(tbl, indent)
    if VyronConfig and VyronConfig.Server and VyronConfig.Server.debug == false then return end
    local resource = GetInvokingResource() or 'Vyron-core'
    local timestamp = os.date('%H:%M:%S')
    print(('^5[%s] [%s : DEBUG]^0'):format(timestamp, resource))
    dumpTable(tbl, indent)
    print(('^5[%s] [FIN DEBUG]^0'):format(timestamp))
end

---Muestra un error formateado en consola
---@param resource string
---@param msg string
function VyronCore.ShowError(resource, msg)
    print(('^1[%s] [%s:ERROR]^0 %s'):format(os.date('%H:%M:%S'), resource or 'Vyron-core', tostring(msg)))
end

---Muestra un mensaje de éxito/info formateado en consola
---@param resource string
---@param msg string
function VyronCore.ShowSuccess(resource, msg)
    print(('^2[%s] [%s:OK]^0 %s'):format(os.date('%H:%M:%S'), resource or 'Vyron-core', tostring(msg)))
end

---Evento de red para depuración enviada desde cliente (solo si debug está activo)
RegisterNetEvent('VyronCore:Server:Debug', function(tbl, indent, resource)
    if not (VyronConfig and VyronConfig.Server and VyronConfig.Server.debug) then return end
    local src = source
    resource = resource or ('Cliente #' .. tostring(src))
    print(('^5[%s] [%s : CLIENT DEBUG]^0'):format(os.date('%H:%M:%S'), resource))
    dumpTable(tbl, indent)
    print('^5[FIN CLIENT DEBUG]^0')
end)
