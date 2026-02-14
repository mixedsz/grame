local Redzone = Zen.Config.Redzones
local kills, headshots, reward = 0, 0, 0
local closestZone = nil
local plyZone = false
local currentZoneWeapon = nil

print('[REDZONE] Client loading... Found ' .. #Redzone.Zones .. ' zones')

local function perform(action, zone)
    local zoneData = Redzone.Zones[zone]

    if not zoneData then return end

    TriggerServerEvent('redzones:action', action, zone)

    if action == 'enter' then
        kills = 0
        headshots = 0
        reward = zoneData.reward

        -- Store current zone weapon
        if zoneData.weapon then
            currentZoneWeapon = GetHashKey(zoneData.weapon)
        end

        SendNUIMessage({
            action = 'showRedzoneUI',
            location = zoneData.label
        })

        SetTimeout(100, function()
            SendNUIMessage({
                action = 'updateRedzoneUI',
                kills = kills,
                reward = reward
            })
        end)

        if cache.vehicle and Redzone.OnEnter and Redzone.OnEnter['Delete Vehicle'] then
            DeleteVehicle(cache.vehicle, false)
        end

        if Redzone.OnEnter and Redzone.OnEnter['Toggle Money/Map'] then
            Zen.Functions.NUI('hideMoneyUI', {})
            DisplayRadar(false)
        end
    else
        closestZone = nil
        currentZoneWeapon = nil

        SendNUIMessage({
            action = 'hideRedzoneUI'
        })

        if Redzone.OnEnter and Redzone.OnEnter['Toggle Money/Map'] then
            Zen.Functions.NUI('showMoneyUI', {})
            DisplayRadar(true)
        end
    end
end

-- ============================================================
-- ALWAYS draw sphere markers in a separate thread
-- ============================================================
CreateThread(function()
    while true do
        Wait(0)
        for i = 1, #Redzone.Zones do
            local zone = Redzone.Zones[i]
            -- DrawMarker scales differently than AddBlipForRadius
            -- Through testing: DrawMarker needs RADIUS (not diameter) to match blip visual size
            local sphereScale = zone.radius

            DrawMarker(
                28,                          -- type 28 = sphere
                zone.coords.x,
                zone.coords.y,
                zone.coords.z,
                0.0, 0.0, 0.0,               -- direction
                0.0, 0.0, 0.0,               -- rotation
                sphereScale,                 -- scale X - using radius to match blip
                sphereScale,                 -- scale Y - using radius to match blip
                sphereScale,                 -- scale Z - using radius to match blip
                255, 0, 0, 150,              -- RGBA: bright red, semi-transparent
                false, false, 2, false, nil, nil, false
            )
        end
    end
end)

-- ============================================================
-- Zone detection using lib.points
-- ============================================================
for i = 1, #Redzone.Zones do
    local zone = Redzone.Zones[i]

    print('[REDZONE] Setting up zone: ' .. zone.label .. ' at ' .. tostring(zone.coords) .. ' radius=' .. zone.radius)

    -- Create map blip (skull icon on map)
    if zone.blip and zone.blip.enabled then
        Zen.Functions.CreateBlip(zone.coords, {
            Name = '~HUD_COLOUR_REDLIGHT~Redzone | ~w~' .. zone.label,
            Type = zone.blip.type or 310,
            Color = zone.blip.color or 1
        })
        print('[REDZONE] Created blip for ' .. zone.label)
    end

    -- Create radius blip (red circle on minimap)
    if Redzone.ShowRadiusOnMap then
        Zen.Functions.CreateRadiusBlip(zone.coords, {
            Color = Redzone.RadiusBlip and Redzone.RadiusBlip.Color or 1,
            Alpha = Redzone.RadiusBlip and Redzone.RadiusBlip.Alpha or 100,
            Radius = zone.radius
        })
        print('[REDZONE] Created radius blip for ' .. zone.label)
    end

    -- Create the zone point for enter/exit detection
    local zoneIndex = i
    local point = lib.points.new(zone.coords, zone.radius, {
        zoneId = zoneIndex,
        zoneRadius = zone.radius,
        zoneCoords = zone.coords,
        insideZone = false,
    })

    function point:onEnter()
        print('[REDZONE] Player ENTERED zone ' .. self.zoneId)
        self.insideZone = true
        plyZone = true
        closestZone = self.zoneId
        perform('enter', self.zoneId)

        -- Give weapon IMMEDIATELY on zone enter (client-side only, no server)
        local zoneData = Redzone.Zones[self.zoneId]
        if zoneData and zoneData.weapon then
            local weaponHash = GetHashKey(zoneData.weapon)
            currentZoneWeapon = weaponHash

            -- Give weapon directly to ped
            GiveWeaponToPed(cache.ped, weaponHash, 9999, false, true)
            SetCurrentPedWeapon(cache.ped, weaponHash, true)
            print('[REDZONE] Weapon given: ' .. zoneData.weapon)
        end
    end

    function point:onExit()
        print('[REDZONE] Player EXITED zone ' .. self.zoneId)
        if self.insideZone then
            self.insideZone = false
            plyZone = false
            perform('exit', self.zoneId)
            closestZone = nil

            -- Remove weapon IMMEDIATELY on zone exit
            if currentZoneWeapon then
                RemoveWeaponFromPed(cache.ped, currentZoneWeapon)
                SetCurrentPedWeapon(cache.ped, GetHashKey('WEAPON_UNARMED'), true)
                print('[REDZONE] Weapon removed')
                currentZoneWeapon = nil
            end
        end
    end

    function point:nearby()
        -- Block weapon wheel while inside AND force weapon to stay equipped
        if self.insideZone then
            BlockWeaponWheelThisFrame()
            DisableControlAction(0, 37, true)
            DisableControlAction(0, 199, true)

            -- Force zone weapon to stay equipped every frame
            if currentZoneWeapon then
                local currentWeapon = GetSelectedPedWeapon(cache.ped)
                if currentWeapon ~= currentZoneWeapon then
                    SetCurrentPedWeapon(cache.ped, currentZoneWeapon, true)
                end
            end
        end
    end

    print('[REDZONE] Zone ' .. zone.label .. ' point created successfully')
end

print('[REDZONE] All zones initialized')

RegisterNetEvent('redzones:kills', function(_kills, _headshot)
    if _headshot then headshots = headshots + 1 end
    kills = _kills

    SendNUIMessage({
        action = 'updateRedzoneUI',
        kills = kills,
        reward = ((kills + 1) * reward)
    })
end)

AddEventHandler('esx:onPlayerDeath', function(data)
    if closestZone ~= nil and plyZone == true then
        local currentZone = Redzone.Zones[closestZone]

        local killer = (data.killedByPlayer and data.killerServerId) or -1
        local headshot = false

        if killer and killer ~= -1 then
            local bulletHit, boneHit = GetPedLastDamageBone(cache.ped)
            if bulletHit then
                if (boneHit == 31086) then
                    headshot = true
                end
            end

            TriggerServerEvent('redzones:killed', killer, currentZone.reward, currentZone.label, headshot)
        end

        local spawn = math.random(#currentZone.revives)
        SetTimeout(600, function()
            TriggerEvent('deathscreen:revive', currentZone.revives[spawn])
        end)
    end
end)
