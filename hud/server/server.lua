-- HUD Server-side Code
-- HUD is mostly client-side, but we sync some data

-- No need to re-register esx:setAccountMoney or esx:setJob here.
-- ESX already handles these events internally in player.lua and broadcasts
-- to clients. Re-registering them causes duplicate calls and format errors.
