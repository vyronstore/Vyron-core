--[[
    Vyron Core (Vyron-core) - Sistema de Localización y Traducciones
    Copyright (c) 2026 VYRON STORE
]]

---@class VyronLocale
---@field phrases table<string, string>
---@field fallback VyronLocale|false
---@field warnOnMissing boolean
---@field currentLocale string
VyronLocale = {}
VyronLocale.__index = VyronLocale

---Escapa caracteres mágicos de Lua en el valor de reemplazo (evita fallos si un jugador tiene '%' en su nombre)
---@param str any
---@return string
local function escapeReplacement(str)
    return (tostring(str):gsub('%%', '%%%%'))
end

---Realiza las sustituciones nombradas %{clave} o posicionales %s/%d
---@param phrase string
---@param subs? table|any
---@param ... any
---@return string
local function translateKey(phrase, subs, ...)
    if type(phrase) ~= 'string' then
        error('[Vyron-core] TypeError: translateKey esperaba un string como primer argumento.')
    end

    if subs == nil then
        return phrase
    end

    if type(subs) == 'table' then
        local result = phrase
        for k, v in pairs(subs) do
            local pattern = '%%{' .. tostring(k) .. '}'
            result = result:gsub(pattern, escapeReplacement(v))
        end
        return result
    end

    local ok, formatted = pcall(string.format, phrase, subs, ...)
    return ok and formatted or phrase
end

---Crea una nueva instancia de localización
---@param opts { phrases?: table<string, any>, fallbackLang?: VyronLocale, warnOnMissing?: boolean, locale?: string }
---@return VyronLocale
function VyronLocale:new(opts)
    opts = opts or {}
    local instance = setmetatable({}, VyronLocale)

    instance.fallback = opts.fallbackLang and VyronLocale:new({
        warnOnMissing = false,
        phrases = opts.fallbackLang.phrases
    }) or false

    instance.warnOnMissing = opts.warnOnMissing == nil and true or opts.warnOnMissing and true or false
    instance.currentLocale = opts.locale or (VyronConfig and VyronConfig.Locale) or 'es'
    instance.phrases = {}

    instance:extend(opts.phrases or {})
    return instance
end

---Añade o amplía frases de forma recursiva (soporta tablas anidadas con puntos ej: 'error.not_online')
---@param phrases table<string, any>
---@param prefix? string
function VyronLocale:extend(phrases, prefix)
    for key, phrase in pairs(phrases) do
        local fullKey = prefix and ('%s.%s'):format(prefix, key) or tostring(key)
        if type(phrase) == 'table' then
            self:extend(phrase, fullKey)
        else
            self.phrases[fullKey] = tostring(phrase)
        end
    end
end

---Limpia todas las frases almacenadas en memoria
function VyronLocale:clear()
    self.phrases = {}
end

---Reemplaza por completo el diccionario actual
---@param phrases table<string, any>
function VyronLocale:replace(phrases)
    self:clear()
    self:extend(phrases or {})
end

---Obtiene o cambia el código de idioma activo
---@param newLocale? string
---@return string
function VyronLocale:locale(newLocale)
    if newLocale then
        self.currentLocale = newLocale
    end
    return self.currentLocale
end

---Traduce una clave dada con soporte para respaldo automático
---@param key string
---@param subs? table|any
---@param ... any
---@return string
function VyronLocale:t(key, subs, ...)
    local phrase = self.phrases[key]

    if type(phrase) == 'string' then
        return translateKey(phrase, subs, ...)
    end

    if self.warnOnMissing then
        print(('^3[Vyron-core] Aviso: Clave de traducción no encontrada: "%s"^0'):format(tostring(key)))
    end

    if self.fallback then
        return self.fallback:t(key, subs, ...)
    end

    return tostring(key)
end

---Comprueba si existe una clave en el diccionario
---@param key string
---@return boolean
function VyronLocale:has(key)
    return self.phrases[key] ~= nil
end

---Elimina claves de forma recursiva
---@param target string|table
---@param prefix? string
function VyronLocale:delete(target, prefix)
    if type(target) == 'string' then
        self.phrases[target] = nil
    elseif type(target) == 'table' then
        for key, value in pairs(target) do
            local fullKey = prefix and ('%s.%s'):format(prefix, key) or tostring(key)
            if type(value) == 'table' then
                self:delete(value, fullKey)
            else
                self.phrases[fullKey] = nil
            end
        end
    end
end

-- Helper global unificado para usar en cualquier archivo de Vyron-core
---@param key string
---@param subs? table|any
---@param ... any
---@return string
function _lang(key, subs, ...)
    if Lang and Lang.t then
        return Lang:t(key, subs, ...)
    end
    return tostring(key)
end
