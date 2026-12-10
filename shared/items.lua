VyronCore.Shared = VyronCore.Shared or {}
VyronCore.Shared.Items = {}

local function syncInventoryItems()
    if GetResourceState('Vyron_Inventory') == 'started' then
        VyronCore.Shared.Items = exports['Vyron_Inventory']:GetItems()
    end
end

CreateThread(function()
    while GetResourceState('Vyron_Inventory') ~= 'started' do
        Wait(100)
    end
    syncInventoryItems()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == 'Vyron_Inventory' then
        syncInventoryItems()
    end
end)
