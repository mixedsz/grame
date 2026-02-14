-- K Menu Server-side Code
-- K menu purchases and shop handling

-- Shop purchase (same as general shop)
RegisterNetEvent('shop:purchase', function(item, amount, shopType)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- Get item info from Zen.Items
    local itemInfo = Zen.Items and Zen.Items[item]
    if not itemInfo then
        return Zen.Functions.Notify(source, 'Invalid item!', 'xmark', '#EC4899')
    end

    local price = itemInfo.price or 0

    if not xPlayer.canCarryItem(item, amount) then
        return Zen.Functions.Notify(source, 'Inventory full!', 'box', '#EC4899')
    end

    local totalPrice = price * amount

    if xPlayer.getMoney() >= totalPrice then
        xPlayer.removeMoney(totalPrice)
        xPlayer.addInventoryItem(item, amount)
        Zen.Functions.Notify(source, 'Purchased ' .. amount .. 'x ' .. (itemInfo.label or item), 'check', '#0EA5E9')
    else
        Zen.Functions.Notify(source, 'Not enough money!', 'dollar', '#EC4899')
    end
end)

-- Gun store purchase (same as police but for general stores)
RegisterNetEvent('gunstore:purchase', function(paymentType, weapon, shopType)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return end

    -- Get weapon info
    local weaponInfo = Zen.Weapons and Zen.Weapons[weapon]
    if not weaponInfo then
        return Zen.Functions.Notify(source, 'Invalid weapon!', 'xmark', '#EC4899')
    end

    local price = 0 -- Would come from config

    if paymentType == 'money' then
        if xPlayer.getMoney() >= price then
            xPlayer.removeMoney(price)
            local weaponItem = string.lower(weapon)
            exports.ox_inventory:AddItem(source, weaponItem, 1)
            Zen.Functions.Notify(source, 'Purchased weapon!', 'gun', '#0EA5E9')
        else
            Zen.Functions.Notify(source, 'Not enough money!', 'dollar', '#EC4899')
        end
    end
end)
