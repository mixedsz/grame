-- Gun Plug Server-side Code

RegisterNetEvent('addWeaponToInventory', function(weapon, ammo)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    local weaponItem = string.lower(weapon)
    exports.ox_inventory:AddItem(source, weaponItem, 1)
    Zen.Functions.Notify(source, 'Received weapon!', 'gun', '#0EA5E9')
end)
