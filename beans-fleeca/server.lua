local DoorNameToId = {}
local DoorCache = {}
local HeistStrikes = {} -- key = heistId (e.g., bankId or time), value = # of strikes

RegisterNetEvent('beans-fleeca:addHeistStrike', function(heistId)
    if not heistId then return end

    local maxStrikes = Config.HackStrikes.maxStrikes or 3
    HeistStrikes[heistId] = (HeistStrikes[heistId] or 0) + 1

    if HeistStrikes[heistId] > maxStrikes then
        HeistStrikes[heistId] = maxStrikes
    end

    print(('[HEIST] Strike added → %d (Heist ID: %s)'):format(HeistStrikes[heistId], heistId))
end)

lib.callback.register('beans-fleeca:getHeistStrikes', function(_, heistId)
    return HeistStrikes[heistId] or 0
end)

RegisterNetEvent('beans-fleeca:resetHeistStrikes', function(heistId)
    if heistId then
        HeistStrikes[heistId] = nil
        print(('[HEIST] Strikes reset for ID: %s'):format(heistId))
    end
end)



AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    -- Reset global fleeca cooldown
    Cooldown = false
    Duration = 0
    print('^2[beans-fleeca]^0 Global cooldown reset on resource start.')

    -- Load ox_doorlock cache
    MySQL.query('SELECT id, name, data FROM ox_doorlock', {}, function(results)
        for _, row in ipairs(results) do
            local data = json.decode(row.data or '{}')
            local coords = data.coords or { x = 0.0, y = 0.0, z = 0.0 }

            DoorNameToId[row.name] = row.id
            DoorCache[#DoorCache + 1] = {
                id = row.id,
                name = row.name,
                coords = vec3(coords.x, coords.y, coords.z)
            }
        end
        print(('Loaded %s ox_doorlock door IDs into cache'):format(#results))
    end)
end)


-- Lookup helper by name
local function GetDoorIdByName(name)
    return DoorNameToId[name]
end


RegisterNetEvent("beans-fleeca:server:disableSecurity", function(bank)
    if not Config.Banks[bank] or not Config.Banks[bank].camera then
        print("⚠️ Invalid bank configuration:", bank)
        return
    end
    Config.Banks[bank].camera.hacked = true
    TriggerClientEvent("beans-fleeca:client:securityDisabled", -1, bank)
end)


RegisterNetEvent("beans-fleeca:sv:doorlock", function(doorNames, locked)
    local lockState = locked and 1 or 0

    if type(doorNames) == "string" then
        doorNames = { doorNames }
    end

    for _, name in ipairs(doorNames) do
        local doorId = GetDoorIdByName(name)
        if not doorId then
            print(("Unknown door name: %s"):format(name))
        else
            TriggerEvent('ox_doorlock:setState', doorId, lockState)
        end
    end
end)

RegisterNetEvent('beans-fleeca:server:trySpawnSecurityBoxPed', function(bankId)
    TriggerClientEvent('beans-fleeca:client:trySpawnSecurityBoxPed', -1, bankId)
end)



RegisterNetEvent("beans-fleeca:server:resetDoors", function(bankId)
    local bank = Config.Banks[bankId]
    if not bank then return end

    SetTimeout(20 * 60 * 1000, function() -- 30 minutes
        -- Lock all doors defined for the bank
        if bank.doorids then
            for _, doorName in pairs(bank.doorids) do
                local doorId = GetDoorIdByName(doorName)
                if doorId then
                    TriggerEvent('ox_doorlock:setState', doorId, 1) -- 1 = locked
                end
            end
        end

        -- Close vault door
        if bank.vaultdoor then
            TriggerClientEvent("beans-fleeca:client:closeVaultDoor", -1,
                bank.vaultdoor.coords,
                bank.vaultdoor.heading.open,
                bank.vaultdoor.heading.closed,
                3000
            )
        end

        print(('[beans-fleeca] Doors reset for %s'):format(bankId))
    end)
end)


function RemoveItem(src, data)
    if Config.Inventory == "lj" then 
        exports['lj-inventory']:RemoveItem(src, data.item, data.amount, data.slot)
    elseif Config.Inventory == "qb" then
        exports['qb-inventory']:RemoveItem(src, data.item, data.amount, data.slot)
    elseif Config.Inventory == "ox" then 
        exports.ox_inventory:RemoveItem(src, data.item, data.amount, data.info, data.slot)
    elseif Config.Inventory == "ps" then
        exports['ps-inventory']:RemoveItem(src, data.item, data.amount, data.slot)
    elseif Config.Inventory == "custom" then
        -- ADD YOUR CUSTOM INVENTORY EXPORT/EVENT
    end
end

RegisterNetEvent('beans-fleeca:server:lootSecurityBox', function(bankId)
    local src = source
    local bank = Config.Banks[bankId]
    if not bank or not bank.SecurityBox or not bank.SecurityBox.lootTable then
        print("⚠️ Invalid SecurityBox configuration for bank:", bankId)
        return
    end

    for _, entry in ipairs(bank.SecurityBox.lootTable) do
        if entry.item then
            exports.ox_inventory:AddItem(src, entry.item, 1)
        end
    end
end)


RegisterNetEvent('beans-fleeca:server:giveVaultLoot', function(item)
    local src = source
    exports.ox_inventory:AddItem(src, item, 1)
end)

RegisterNetEvent('beans-fleeca:server:addKeycard', function(item)
    local src = source
    exports.ox_inventory:AddItem(src, Config.Keycard, 1)
end)

RegisterNetEvent('beans-fleeca:server:removeKeycard', function(item)
    local src = source
    exports.ox_inventory:RemoveItem(src, Config.Keycard, 1)
end)

RegisterNetEvent("beans-fleeca:syncDrillSound", function(coords)
    for _, player in ipairs(GetPlayers()) do
        local ped = GetPlayerPed(player)
        if DoesEntityExist(ped) then
            local dist = #(coords - GetEntityCoords(ped))
            if dist < 15.0 then
                TriggerClientEvent("beans-fleeca:playDrillSound", player, coords)
            end
        end
    end
end)


lib.callback.register('beans-fleeca:server:getPoliceCount', function()
    local players = GetPlayers()
    local count = 0

    for _, src in pairs(players) do
        local player = exports.qbx_core:GetPlayer(src)
        if player and player.job and Config.PoliceJobs[player.job.name] then
            count += 1
        end
    end

    return count
end)


RegisterCommand("resetfleeca", function(source, args, raw)
    print("^2[beans-fleeca]^0 Manual reset triggered.")

    -- Reset global cooldown flags
    Cooldown = false
    Duration = 0

    -- Lock all bank doors
    for bankId, bank in pairs(Config.Banks) do
        if bank.doorids then
            for _, doorName in pairs(bank.doorids) do
                local doorId = DoorNameToId[doorName]
                if doorId then
                    TriggerEvent('ox_doorlock:setState', doorId, 1)
                else
                    print(("^1[beans-fleeca]^0 Could not find door ID for '%s'"):format(doorName))
                end
            end
        end
    end

    -- Close vault doors manually
    TriggerClientEvent("beans-fleeca:client:closeVaultDoor", -1)

    -- Clear used loot spots on client
    TriggerClientEvent("beans-fleeca:client:clearUsedLootSpots", -1)
end, true)

