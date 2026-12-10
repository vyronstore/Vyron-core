--[[
    Vyron Core (Vyron-core) - Bucles de Supervivencia y Sincronización del Cliente
    Copyright (c) 2026 VYRON STORE
]]

VyronCore = VyronCore or {}

local loopsActive = false

local function startPlayerLoops()
    if loopsActive then return end
    loopsActive = true

    -- Desactiva la regeneración automática de vida nativa de GTA V
    SetPlayerHealthRechargeMultiplier(PlayerId(), 0.0)

    -- Hilo 1: Sincronización periódica de hambre, sed y guardado con el servidor
    CreateThread(function()
        while loopsActive and LocalPlayer.state.isLoggedIn do
            local updateMinutes = (VyronConfig.Characters and VyronConfig.Characters.saveInterval) or 5
            Wait(updateMinutes * 60 * 1000)
            if loopsActive and LocalPlayer.state.isLoggedIn then
                TriggerServerEvent('VyronCore:UpdatePlayer')
            end
        end
    end)

    -- Hilo 2: Efectos de desnutrición / deshidratación y control de regeneración
    CreateThread(function()
        Wait(3000) -- Margen para que Vyron_Appearance y PlayerData terminen de sincronizar
        while loopsActive and LocalPlayer.state.isLoggedIn do
            SetPlayerHealthRechargeMultiplier(PlayerId(), 0.0)

            local statusInterval = (VyronConfig.Player and VyronConfig.Player.statusInterval) or 5000
            local metadata = VyronCore.PlayerData and VyronCore.PlayerData.metadata

            if metadata and metadata.hunger ~= nil and metadata.thirst ~= nil and not metadata.isdead and not metadata.inlaststand then
                if 0 >= metadata.hunger or 0 >= metadata.thirst then
                    local ped = PlayerPedId()
                    local currentHealth = GetEntityHealth(ped)
                    if currentHealth > 100 then
                        SetEntityHealth(ped, math.max(100, currentHealth - math.random(5, 10)))
                    end
                end
            end

            Wait(statusInterval)
        end
    end)
end

-- Arranca los bucles al cargar personaje y los detiene al cerrar sesión
RegisterNetEvent('VyronCore:Client:OnPlayerLoaded', function()
    startPlayerLoops()
end)

RegisterNetEvent('VyronCore:Client:OnPlayerUnload', function()
    loopsActive = false
end)

-- Respaldo por si el recurso se reinicia estando el jugador ya dentro
CreateThread(function()
    Wait(1000)
    if LocalPlayer.state.isLoggedIn then
        startPlayerLoops()
    end
end)
