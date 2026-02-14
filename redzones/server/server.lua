-- Redzones Server-side Code
local Redzone = Zen.Config.Redzones
local playerKills = {}
local playerWeapons = {} -- Track which players have zone weapons

print('[REDZONE] Server loading...')

local function getESX()
    if not ESX then
        pcall(function()
            ESX = exports['es_extended']:getSharedObject()
        end)
    end
    return ESX
end

-- Give weapon directly on client (NO ox_inventory)
local function giveRedzoneWeapon(source, weapon)
    if not weapon then return end

    -- If we already gave this player a weapon, don't give again
    if playerWeapons[source] then
        print('[REDZONE] Player ' .. source .. ' already has zone weapon')
        return
    end

    -- Track it
    playerWeapons[source] = weapon

    -- Tell client to give weapon directly (no inventory)
    TriggerClientEvent('redzones:give:weapon', source, 'equip', weapon)
    print('[REDZONE] Gave weapon to ' .. source .. ': ' .. weapon)
end

-- Remove weapon directly on client (NO ox_inventory)
local function removeRedzoneWeapon(source, weapon)
    if not weapon then return end

    -- Tell client to remove weapon directly
    TriggerClientEvent('redzones:give:weapon', source, 'exit', weapon)
    print('[REDZONE] Removed weapon from ' .. source .. ': ' .. weapon)

    playerWeapons[source] = nil
end

RegisterNetEvent('redzones:action', function(action, zoneId)
    local source = source
    local zoneData = Redzone.Zones[zoneId]

    print('[REDZONE] Action: ' .. tostring(action) .. ' zone=' .. tostring(zoneId) .. ' player=' .. source)

    if action == 'enter' then
        playerKills[source] = 0

        if zoneData and zoneData.weapon then
            giveRedzoneWeapon(source, zoneData.weapon)
        end
    elseif action == 'exit' then
        if zoneData and zoneData.weapon then
            removeRedzoneWeapon(source, zoneData.weapon)
        end

        local kills = playerKills[source] or 0
        if kills > 0 then
            local esx = getESX()
            if esx then
                local xPlayer = esx.GetPlayerFromId(source)
                if xPlayer then
                    local reward = kills * (zoneData and zoneData.reward or 500)
                    xPlayer.addAccountMoney('black_money', reward)
                    Zen.Functions.Notify(source, 'You earned $' .. reward .. ' for ' .. kills .. ' kills!', 'dollar', '#0EA5E9')
                end
            end
        end

        playerKills[source] = 0
    end
end)

RegisterNetEvent('redzones:killed', function(killerId, reward, zoneName, headshot)
    local source = source

    playerKills[killerId] = (playerKills[killerId] or 0) + 1

    if headshot then
        reward = reward + 500
    end

    TriggerClientEvent('redzones:kills', killerId, playerKills[killerId], headshot)

    local esx = getESX()
    if esx then
        local xKiller = esx.GetPlayerFromId(killerId)
        if xKiller then
            xKiller.addAccountMoney('black_money', reward)
        end
    end
end)

-- Clean up tracking when player disconnects
AddEventHandler('playerDropped', function()
    local source = source
    playerWeapons[source] = nil
    playerKills[source] = nil
end)

print('[REDZONE] Server loaded')
