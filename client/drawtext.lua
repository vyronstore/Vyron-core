--[[
    Vyron Core (Vyron-core) - Puente de TextUI 2D conectado a Vyron_lib
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}
VyronCore.Functions = VyronCore.Functions or {}

local positionMap = {
    left = 'left-center',
    right = 'right-center',
    top = 'top-center',
    bottom = 'bottom-center',
    ['left-center'] = 'left-center',
    ['right-center'] = 'right-center',
    ['top-center'] = 'top-center',
    ['bottom-center'] = 'bottom-center'
}

local function normalizeOptions(positionOrOptions, icon)
    if type(positionOrOptions) == 'table' then
        local pos = positionOrOptions.position and positionMap[positionOrOptions.position] or positionOrOptions.position
        return {
            position = pos or 'right-center',
            icon = positionOrOptions.icon or icon
        }
    end

    return {
        position = positionMap[positionOrOptions] or 'right-center',
        icon = icon
    }
end

local function drawText(text, position, icon)
    local opts = normalizeOptions(position, icon)
    if vyron and vyron.showTextUI then
        vyron.showTextUI(text, opts)
    elseif GetResourceState('Vyron_lib') == 'started' then
        exports['Vyron_lib']:showTextUI(text, opts)
    end
end

local function changeText(text, position, icon)
    drawText(text, position, icon)
end

local function hideText()
    if vyron and vyron.hideTextUI then
        vyron.hideTextUI()
    elseif GetResourceState('Vyron_lib') == 'started' then
        exports['Vyron_lib']:hideTextUI()
    end
end

local function keyPressed()
    CreateThread(function()
        Wait(250)
        hideText()
    end)
end

local function isTextOpen()
    if vyron and vyron.isTextUIOpen then
        return vyron.isTextUIOpen()
    elseif GetResourceState('Vyron_lib') == 'started' then
        return exports['Vyron_lib']:isTextUIOpen()
    end
    return false, nil
end

-- Métodos en VyronCore.Functions
VyronCore.Functions.DrawText = drawText
VyronCore.Functions.ChangeText = changeText
VyronCore.Functions.HideText = hideText
VyronCore.Functions.KeyPressed = keyPressed
VyronCore.Functions.IsTextOpen = isTextOpen

-- Eventos de red propios de Vyron-core
RegisterNetEvent('VyronCore:Client:DrawText', function(text, position, icon)
    drawText(text, position, icon)
end)

RegisterNetEvent('VyronCore:Client:ChangeText', function(text, position, icon)
    changeText(text, position, icon)
end)

RegisterNetEvent('VyronCore:Client:HideText', function()
    hideText()
end)

RegisterNetEvent('VyronCore:Client:KeyPressed', function()
    keyPressed()
end)

-- Exports directos
exports('DrawText', drawText)
exports('ChangeText', changeText)
exports('HideText', hideText)
exports('KeyPressed', keyPressed)
exports('IsTextOpen', isTextOpen)
