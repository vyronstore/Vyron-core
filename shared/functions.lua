--[[
    Vyron Core (Vyron-core) - Funciones y Tablas Compartidas
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Shared = VyronCore.Shared or {}

local StringCharset = {}
local NumberCharset = {}

for i = 48, 57 do NumberCharset[#NumberCharset + 1] = string.char(i) end
for i = 65, 90 do StringCharset[#StringCharset + 1] = string.char(i) end
for i = 97, 122 do StringCharset[#StringCharset + 1] = string.char(i) end

-- Ítems iniciales al crear un personaje nuevo
VyronCore.Shared.StarterItems = {
    ['phone'] = { amount = 1, item = 'phone' },
    ['id_card'] = { amount = 1, item = 'id_card' },
    ['driver_license'] = { amount = 1, item = 'driver_license' }
}

---Genera una cadena aleatoria de letras de longitud N (iterativo, sin riesgo de stack overflow)
---@param length number
---@return string
function VyronCore.Shared.RandomStr(length)
    if not length or length <= 0 then return '' end
    local chars = table.create(length, 0)
    for i = 1, length do
        chars[i] = StringCharset[math.random(1, #StringCharset)]
    end
    return table.concat(chars)
end

---Genera una cadena aleatoria de números de longitud N
---@param length number
---@return string
function VyronCore.Shared.RandomInt(length)
    if not length or length <= 0 then return '' end
    local nums = table.create(length, 0)
    for i = 1, length do
        nums[i] = NumberCharset[math.random(1, #NumberCharset)]
    end
    return table.concat(nums)
end

---Genera un CitizenID único con formato VYR + 5 dígitos (ej. VYR48291)
---@return string
function VyronCore.Shared.GenerateCitizenId()
    return ('VYR%s'):format(VyronCore.Shared.RandomInt(5))
end

---Divide una cadena de texto usando un delimitador
---@param str string
---@param delimiter string
---@return string[]
function VyronCore.Shared.SplitStr(str, delimiter)
    if type(str) ~= 'string' then return {} end
    if not delimiter or delimiter == '' then return { str } end

    local result = {}
    local from = 1
    local delimFrom, delimTo = string.find(str, delimiter, from, true)

    while delimFrom do
        result[#result + 1] = string.sub(str, from, delimFrom - 1)
        from = delimTo + 1
        delimFrom, delimTo = string.find(str, delimiter, from, true)
    end

    result[#result + 1] = string.sub(str, from)
    return result
end

---Elimina espacios en blanco al principio y al final de un texto
---@param value any
---@return string|nil
function VyronCore.Shared.Trim(value)
    if value == nil then return nil end
    return (tostring(value):gsub('^%s*(.-)%s*$', '%1'))
end

---Convierte la primera letra de una cadena a mayúscula
---@param value any
---@return string|nil
function VyronCore.Shared.FirstToUpper(value)
    if value == nil then return nil end
    return (tostring(value):gsub('^%l', string.upper))
end

---Redondea un número al número de decimales indicado
---@param value number
---@param numDecimalPlaces? number
---@return number
function VyronCore.Shared.Round(value, numDecimalPlaces)
    if not numDecimalPlaces or numDecimalPlaces <= 0 then
        return math.floor(value + 0.5)
    end
    local power = 10 ^ numDecimalPlaces
    return math.floor((value * power) + 0.5) / power
end

---Formatea una cantidad monetaria con separador de miles y símbolo configurado
---@param amount number
---@param includeSymbol? boolean
---@return string
function VyronCore.Shared.FormatMoney(amount, includeSymbol)
    local num = math.floor(tonumber(amount) or 0)
    local formatted = tostring(math.abs(num))
    local k
    while true do
        formatted, k = formatted:gsub('^(-?%d+)(%d%d%d)', '%1,%2')
        if k == 0 then break end
    end
    local sign = num < 0 and '-' or ''
    if includeSymbol == false then
        return sign .. formatted
    end
    local symbol = (VyronConfig and VyronConfig.Money and VyronConfig.Money.currencySymbol) or '$'
    return ('%s%s%s'):format(sign, symbol, formatted)
end

---Comprueba si un valor es una función nativa o una referencia de función de FiveM
---@param value any
---@return boolean
function VyronCore.Shared.IsFunction(value)
    if type(value) == 'table' then
        return value.__cfx_functionReference ~= nil and type(value.__cfx_functionReference) == 'string'
    end
    return type(value) == 'function'
end

---Activa o desactiva un extra de vehículo de forma segura (sin riesgo de bucle infinito)
---@param vehicle number
---@param extra number
---@param enable boolean
function VyronCore.Shared.ChangeVehicleExtra(vehicle, extra, enable)
    if IsDuplicityVersion() then return end
    if not DoesEntityExist(vehicle) or not DoesExtraExist(vehicle, extra) then return end

    local disableFlag = not enable
    local attempts = 0
    while attempts < 5 do
        SetVehicleExtra(vehicle, extra, disableFlag)
        local currentState = IsVehicleExtraTurnedOn(vehicle, extra)
        if (enable and currentState) or (not enable and not currentState) then
            break
        end
        attempts += 1
    end
end

---Aplica una tabla de extras por defecto a un vehículo
---@param vehicle number
---@param config table<number|string, boolean>
function VyronCore.Shared.SetDefaultVehicleExtras(vehicle, config)
    if IsDuplicityVersion() or not DoesEntityExist(vehicle) then return end

    for i = 1, 20 do
        if DoesExtraExist(vehicle, i) then
            SetVehicleExtra(vehicle, i, true)
        end
    end

    if type(config) ~= 'table' then return end
    for id, enabled in pairs(config) do
        local extraId = tonumber(id)
        if extraId then
            VyronCore.Shared.ChangeVehicleExtra(vehicle, extraId, enabled ~= false)
        end
    end
end

-- Índices de torsos masculinos sin guantes (GTA V)
VyronCore.Shared.MaleNoGloves = {
    [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true,
    [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true,
    [12] = true, [13] = true, [14] = true, [15] = true, [18] = true, [26] = true,
    [52] = true, [53] = true, [54] = true, [55] = true, [56] = true, [57] = true,
    [58] = true, [59] = true, [60] = true, [61] = true, [62] = true, [112] = true,
    [113] = true, [114] = true, [118] = true, [125] = true, [132] = true
}

-- Índices de torsos femeninos sin guantes (GTA V)
VyronCore.Shared.FemaleNoGloves = {
    [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true,
    [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true,
    [12] = true, [13] = true, [14] = true, [15] = true, [19] = true, [59] = true,
    [60] = true, [61] = true, [62] = true, [63] = true, [64] = true, [65] = true,
    [66] = true, [67] = true, [68] = true, [69] = true, [70] = true, [71] = true,
    [129] = true, [130] = true, [131] = true, [135] = true, [142] = true,
    [149] = true, [153] = true, [157] = true, [161] = true, [165] = true
}
