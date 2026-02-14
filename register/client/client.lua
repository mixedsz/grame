-- Register Client - Uses custom NUI
local isRegistering = false
local resourceName = GetCurrentResourceName()

local function openRegister()
    if isRegistering then return end
    isRegistering = true

    -- Freeze player during registration
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, true)

    -- Small delay for UI to be ready
    Wait(500)

    -- Show the NUI register form
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'setVisible', toggle = true })
end

local function finishRegister()
    -- Hide NUI and release focus
    SendNUIMessage({ action = 'setVisible', toggle = false })
    SetNuiFocus(false, false)

    -- Unfreeze and show player
    local ped = PlayerPedId()
    FreezeEntityPosition(ped, false)
    SetEntityVisible(ped, true, false)

    -- Enable controls and UI
    ToggleUIs(true)

    isRegistering = false
end

-- Handle form submission from NUI
RegisterNUICallback('ConfirmRegister', function(data, cb)
    cb('ok')

    -- Run in a thread so lib.callback.await works properly
    CreateThread(function()
        -- Validate
        if not data.firstName or #data.firstName < 3 then
            Zen.Functions.Notify('First name must be at least 3 characters!', 'xmark', '#EC4899')
            isRegistering = false
            Wait(500)
            return openRegister()
        end

        if not data.lastName or #data.lastName < 3 then
            Zen.Functions.Notify('Last name must be at least 3 characters!', 'xmark', '#EC4899')
            isRegistering = false
            Wait(500)
            return openRegister()
        end

        -- Only allow letters
        if not data.firstName:match('^[a-zA-Z]+$') or not data.lastName:match('^[a-zA-Z]+$') then
            Zen.Functions.Notify('Names can only contain letters!', 'xmark', '#EC4899')
            isRegistering = false
            Wait(500)
            return openRegister()
        end

        -- Send to server
        local success = lib.callback.await('fatal:registerPlayer', false, data)

        if success then
            Zen.Functions.Notify('Character created! Welcome ' .. data.firstName .. ' ' .. data.lastName, 'check', '#0EA5E9')
            finishRegister()
        else
            Zen.Functions.Notify('Registration failed! Please try again.', 'xmark', '#EC4899')
            isRegistering = false
            Wait(500)
            return openRegister()
        end
    end)
end)

-- Command to manually open register (for testing)
RegisterCommand('register', function()
    openRegister()
end, false)

-- Event triggered by server when player needs to register
RegisterNetEvent('register:open', function()
    openRegister()
end)

-- Safety: On resource restart, ensure all players are visible and unfrozen
AddEventHandler('onResourceStart', function(resource)
    if resource == resourceName then
        Wait(2000) -- Wait for things to settle
        local ped = PlayerPedId()
        if ped and DoesEntityExist(ped) then
            -- Check if player already has a character (don't make invisible again)
            local isNew = lib.callback.await('register:isNewPlayer', false)
            if not isNew then
                -- Player already registered, make sure they are visible
                SetEntityVisible(ped, true, false)
                FreezeEntityPosition(ped, false)
                SetNuiFocus(false, false)
                SendNUIMessage({ action = 'setVisible', toggle = false })
            end
        end
    end
end)
