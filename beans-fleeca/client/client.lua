
local activeTargets = {}
local hackedPCs = {}
local usedLootSpots = {}
local spawnedPeds = {}

local function PlayGateHackScene(bankId, ped, _, _, callback)
    local animDict = "anim@heists@ornate_bank@hack"
    local anims = {
        enter = "hack_enter",
        loop = "hack_loop",
        exit = "hack_exit",
        bag = {
            model = `hei_p_m_bag_var22_arm_s`,
            enter = "hack_enter_bag",
            loop = "hack_loop_bag",
            exit = "hack_exit_bag"
        },
        laptop = {
            model = `hei_prop_hst_laptop`,
            enter = "hack_enter_laptop",
            loop = "hack_loop_laptop",
            exit = "hack_exit_laptop"
        },
        card = {
            model = `hei_prop_heist_card_hack_02`,
            enter = "hack_enter_card",
            loop = "hack_loop_card",
            exit = "hack_exit_card"
        }
    }

    lib.requestAnimDict(animDict)
    lib.requestModel(anims.bag.model)
    lib.requestModel(anims.laptop.model)
    lib.requestModel(anims.card.model)

    local sceneCoords = Config.Banks[bankId].gateScene.coords
    local sceneHeading = Config.Banks[bankId].gateScene.heading
    local origin = vec3(sceneCoords.x, sceneCoords.y, sceneCoords.z + 0.35)

    FreezeEntityPosition(ped, true)
    SetPedCoordsKeepVehicle(ped, origin)
    SetEntityHeading(ped, sceneHeading)

    local bag = CreateObject(anims.bag.model, origin, true, true, false)
    local laptop = CreateObject(anims.laptop.model, origin, true, true, false)
    local card = CreateObject(anims.card.model, origin, true, true, false)

    local scene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, scene, animDict, anims.enter, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, scene, animDict, anims.bag.enter, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, scene, animDict, anims.laptop.enter, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, scene, animDict, anims.card.enter, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(scene)
    Wait(6200)

    local loopScene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, loopScene, animDict, anims.loop, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, loopScene, animDict, anims.bag.loop, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, loopScene, animDict, anims.laptop.loop, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, loopScene, animDict, anims.card.loop, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(loopScene)

    local bank = Config.Banks[bankId]
    local minigameKey = bank.gateMinigame or "none"
    local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")
    local success = false

    if dev and game then
        success = exports['beans-minigames']:PlayMinigame(dev, game)
    else
        print("⚠️ Invalid gate minigame config:", minigameKey)
    end

    local exitScene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, exitScene, animDict, anims.exit, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, exitScene, animDict, anims.bag.exit, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, exitScene, animDict, anims.laptop.exit, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, exitScene, animDict, anims.card.exit, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(exitScene)
    Wait(7500)

    DeleteEntity(bag)
    DeleteEntity(laptop)
    DeleteEntity(card)
    FreezeEntityPosition(ped, false)

    if callback then callback(success) end
end
local function StartGateHack(bankId)
    local ped = PlayerPedId()
    local bank = Config.Banks[bankId]
    if not bank or not bank.gateScene then return end

    local sceneCoords = bank.gateScene.coords

    if #(GetEntityCoords(ped) - sceneCoords) > 3.0 then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = 'Too far from the gate terminal.'
        })
        return
    end

    PlayGateHackScene(bankId, ped, nil, nil, function(success)
        if success then
            if bank.doorids and bank.doorids.gate then
                TriggerServerEvent("beans-fleeca:sv:doorlock", bank.doorids.gate, false)
            else
                print(("[FLEECA] Missing doorids.gate for bankId: %s"):format(bankId))
            end

            TriggerEvent('ox_lib:notify', {
                type = 'success',
                description = 'Gate unlocked!'
            })
        else
            TriggerEvent('ox_lib:notify', {
                type = 'error',
                description = 'Gate hack failed.'
            })
        end
    end)
end

local function SpawnGateHackTarget(bankId)
    local bank = Config.Banks[bankId]
    if not bank or not bank.gateHackScene then return end

    exports.ox_target:addSphereZone({
        name = 'gateHack_' .. bankId,
        coords = bank.gateHackScene.coords,
        radius = 2.0,
        debug = false,
        options = {{
            icon = 'fas fa-lock',
            label = 'Hack Gate',
            distance = 2.0,
            onSelect = function()
                StartGateHack(bankId)
                -- 🚫 Auto-remove this target after activation
                exports.ox_target:removeZone('gateHack_' .. bankId)
            end,
            canInteract = function(entity, distance, coords, name)
                local hasItem = exports.ox_inventory:Search('count', Config.Keycard) > 0
                if not hasItem then
                    TriggerEvent('ox_lib:notify', {
                        type = 'error',
                        description = 'You need a keycard.'
                    })
                end
                return hasItem
            end,
        }},
    })
end




local function StartHack(bankId)
        local policeCount = lib.callback.await('beans-fleeca:server:getPoliceCount', false)
    if policeCount < Config.RequiredPolice then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = ('Not enough police online (%d required)'):format(Config.RequiredPolice)
        })
        return
    end
    if Config.GlobalCooldownEnabled then
        local onCooldown = lib.callback.await("projectx-robberyutility:server:CheckOnCooldown", false)
        if onCooldown then
            TriggerEvent('ox_lib:notify', {
                type = 'error',
                description = 'A robbery is already in progress. Please wait.'
            })
            return
        end
    end
exports.tk_dispatch:addCall({
    title = "10-90 | Fleeca Robbery In Progress",
    code = "10-90",
    priority = "Priority 1",
    coords = GetEntityCoords(PlayerPedId()),
    callsign = "Grid-01",
    gender = true,
    weapon = true,
    vehicle = false,
    showLocation = true,
    playSound = true,
    blip = {
        sprite = 431,   -- Bank/robbery icon
        scale = 1.2,
        color = 1,      -- Red
        flash = true
    },
    jobs = { "police" }
})


    local ped = PlayerPedId()
    local bank = Config.Banks[bankId]
    if not bank or bank.powerbox.busy then return end

    bank.powerbox.busy = true

    -- Face the powerbox
    local coords = bank.powerbox.coords
    local heading = GetHeadingFromVector_2d(coords.x - GetEntityCoords(ped).x, coords.y - GetEntityCoords(ped).y)
    SetEntityHeading(ped, heading)

    -- Play animation
    lib.requestAnimDict("anim@amb@clubhouse@tutorial@bkr_tut_ig3@", 1000)
    TaskPlayAnim(ped, "anim@amb@clubhouse@tutorial@bkr_tut_ig3@", "machinic_loop_mechandplayer", 8.0, -8.0, -1, 1, 0, false, false, false)

    -- Parse configured minigame
    local minigameKey = bank.powerbox.minigame or "none"
    local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")

    if not dev or not game then
        print("⚠️ Invalid minigame key format:", minigameKey)
        ClearPedTasks(ped)
        bank.powerbox.busy = false
        return
    end

    -- Run the exported minigame
    local success = exports['beans-minigames']:PlayMinigame(dev, game)

    ClearPedTasks(ped)
    bank.powerbox.busy = false

    if success then
        -- Activate global cooldown if configured
if Config.GlobalCooldownEnabled then
TriggerServerEvent("projectx-robberyutility:server:ActivateUtilityCooldown")
end


        TriggerEvent('beans-fleeca:client:HackCameras', bankId)
        if Config.HackingXP.enabled then
            TriggerEvent('beans-xpbridge:client:addXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.amount)
    end

    else
        TriggerEvent('ox_lib:notify', { type = 'error', description = 'Hack failed!' })
        TriggerEvent('beans-xpbridge:client:removeXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.failAmount)
if Config.HackStrikes and Config.HackStrikes.enabled and bankId then
TriggerServerEvent('beans-fleeca:addHeistStrike', bankId) -- or `time` if trucks

    print(('[FLEECA] Strike added → %d (bank: %s)'):format(HeistStrikes[bankId], bankId))
end

print(('[FLEECA] Strike added → %d (bank: %s)'):format(HeistStrikes[bankId], bankId))


    end
    TriggerServerEvent("beans-fleeca:server:resetDoors", bankId)
end


local function intimidateNpcSecurityBox(securityPed)
    local playerPed = PlayerPedId()
    local weapon = GetSelectedPedWeapon(playerPed)

    if weapon == `WEAPON_UNARMED` then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = "You think you scare me?"
        })
        return
    end

    -- Face the ped
    local pedCoords = GetEntityCoords(securityPed)
    local playerCoords = GetEntityCoords(playerPed)
    local headingToPed = GetHeadingFromVector_2d(pedCoords.x - playerCoords.x, pedCoords.y - playerCoords.y)
    SetEntityHeading(playerPed, headingToPed)

    -- Freeze player and play anim
    FreezeEntityPosition(playerPed, true)
    RequestAnimDict("random@shop_robbery")
    while not HasAnimDictLoaded("random@shop_robbery") do Wait(10) end
    TaskPlayAnim(playerPed, "random@shop_robbery", "robbery_intro_loop_b", 8.0, -8.0, 5000, 1, 0, false, false, false)

    -- Cower animation for NPC
    TaskCower(securityPed, 5000)
    Wait(5000)

    -- Cleanup
    ClearPedTasks(playerPed)
    FreezeEntityPosition(playerPed, false)

    -- ✅ Trigger secure server-side loot logic
    for bankId, bankData in pairs(Config.Banks) do
        if bankData.SecurityBox then
            local boxCoords = vec3(bankData.SecurityBox.coords.x, bankData.SecurityBox.coords.y, bankData.SecurityBox.coords.z)
            if #(pedCoords - boxCoords) < 2.0 then
                TriggerServerEvent('beans-fleeca:server:lootSecurityBox', bankId)
                break
            end
        end
    end
end


RegisterNetEvent('beans-fleeca:client:trySpawnSecurityBoxPed', function(bankId)
    print("🔥 [DEBUG] Entered TrySpawnSecurityBoxPed (networked)")

    spawnedPeds[bankId] = spawnedPeds[bankId] or {}

    if spawnedPeds[bankId].securityBox then
        print('⛔️ SecurityBox ped already spawned for bankId:', bankId)
        return
    end

    local strikes = lib.callback.await('beans-xpbridge:getStrikes', false) or 0
    if strikes >= (Config.HackStrikes.maxStrikes or 3) then
        print('[FLEECA] Max strikes reached, not spawning SecurityBox ped.')
        return
    end

    local box = Config.Banks[bankId].SecurityBox
    if not box then return end

    lib.requestModel(box.pedModel, 1000)

    local coords = box.coords
    local ped = CreatePed(0, box.pedModel, coords.x, coords.y, coords.z - 1.0, coords.w, false, false)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    exports.ox_target:addLocalEntity(ped, {
        {
            label = "Intimidate Security",
            icon = "fas fa-user-shield",
            onSelect = function()
                intimidateNpcSecurityBox(ped)
            end,
            canInteract = function()
                return true
            end
        }
    })

    spawnedPeds[bankId].securityBox = ped
end)






local function DrillVaultSpot(bankId, spotIndex, coords)
    local ped = PlayerPedId()

    -- Load resources
    RequestAmbientAudioBank("DLC_HEIST_FLEECA_SOUNDSET", false)
    RequestAmbientAudioBank("DLC_MPHEIST\\HEIST_FLEECA_DRILL", false)
    RequestAmbientAudioBank("DLC_MPHEIST\\HEIST_FLEECA_DRILL_2", false)
    lib.requestAnimDict("anim@heists@fleeca_bank@drilling", 1000)
    RequestNamedPtfxAsset("core")
    while not HasNamedPtfxAssetLoaded("core") do Wait(5) end

    -- Face the loot coords
    local heading = GetHeadingFromVector_2d(coords.x - GetEntityCoords(ped).x, coords.y - GetEntityCoords(ped).y)
    SetEntityHeading(ped, heading)

    -- Play animation
    TaskPlayAnim(ped, "anim@heists@fleeca_bank@drilling", "drill_straight_fail", 8.0, -8.0, -1, 1, 0, false, false, false)

    -- Attach drill prop
    local drillProp = CreateObject(`ch_prop_ch_heist_drill`, coords.x, coords.y, coords.z, true, true, false)
    AttachEntityToEntity(drillProp, ped, GetPedBoneIndex(ped, 57005), 0.15, 0.0, -0.01, 90.0, -90.0, 180.0, true, true, false, true, 1, true)

    -- 🔊 Sync sound to all players nearby
    TriggerServerEvent("beans-fleeca:syncDrillSound", coords)

    -- Begin drill loop
    local drilling = true
    CreateThread(function()
        while drilling do
            if not IsEntityPlayingAnim(ped, "anim@heists@fleeca_bank@drilling", "drill_straight_fail", 3) then
                TaskPlayAnim(ped, "anim@heists@fleeca_bank@drilling", "drill_straight_fail", 8.0, -8.0, -1, 1, 0, false, false, false)
            end

            UseParticleFxAssetNextCall("core")
            StartNetworkedParticleFxNonLoopedAtCoord("sp_ent_sparking_wires", coords.x, coords.y, coords.z + 1.0, 0.0, 0.0, GetEntityHeading(ped), 1.0, false, false, false)

            ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.05)
            Wait(600)
        end
    end)

    -- Run configured minigame
    local minigameKey = Config.Banks[bankId].vaultLoot.minigame or "none"
    local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")
    local success = false

    if dev and game then
        success = exports['beans-minigames']:PlayMinigame(dev, game)
    else
        print("⚠️ Invalid drill minigame config:", minigameKey)
    end

    Wait(3000)
    drilling = false

    -- Cleanup
    DeleteEntity(drillProp)
    ClearPedTasks(ped)
    RemoveNamedPtfxAsset("core")

    -- Handle result
    if success then
        usedLootSpots[bankId][spotIndex] = true

        -- 🧮 Fetch penalty % based on strike level
        local strikes = lib.callback.await('beans-fleeca:getHeistStrikes', false, bankId) or 0
        local penaltyPercent = Config.HackStrikes.lootPenalty[strikes] or 0

        for _, entry in ipairs(Config.Banks[bankId].vaultLoot.lootTable or {}) do
            local chance = entry.chance
            if penaltyPercent > 0 then
                chance = chance - math.floor((chance * penaltyPercent) / 100)
            end

            if math.random(1, 100) <= chance then
                TriggerServerEvent("beans-fleeca:server:giveVaultLoot", entry.item)
            end
        end
    else
        if Config.HackingXP.enabled then
            TriggerEvent('beans-xpbridge:client:removeXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.amount)
        end

        if Config.HackStrikes and Config.HackStrikes.enabled and bankId then
            TriggerServerEvent('beans-fleeca:addHeistStrike', bankId)
        end

        TriggerEvent('ox_lib:notify', { type = 'error', description = 'Drilling failed.' })
    end
end


local function SpawnVaultLootTargets(bankId)
    local bank = Config.Banks[bankId]
    if not bank or not bank.vaultLoot then return end

    usedLootSpots[bankId] = usedLootSpots[bankId] or {}

    for i, lootCoords in ipairs(bank.vaultLoot.spots or {}) do
        if usedLootSpots[bankId][i] then goto continue end

        exports.ox_target:addBoxZone({
            coords = lootCoords,
            size = vec3(0.8, 0.8, 1.0),
            rotation = 0,
            debug = false,
            options = {{
                icon = "fas fa-box",
                label = "Drill Lockbox",
                distance = 2.5,
                onSelect = function()
                    DrillVaultSpot(bankId, i, lootCoords)
                end,
                canInteract = function()
                    return not usedLootSpots[bankId][i]
                end
            }}
        })

        ::continue::
    end
end

local function OpenVaultDoor(doorCoords, headingStart, headingEnd, duration)
    local door = GetClosestObjectOfType(doorCoords.x, doorCoords.y, doorCoords.z, 5.0, `v_ilev_gb_vauldr`, false, false, false)
    if door == 0 then
        print("Vault door not found.")
        return
    end

    -- Ensure control
    if not NetworkHasControlOfEntity(door) then
        NetworkRequestControlOfEntity(door)
        local timeout = GetGameTimer() + 1000
        while not NetworkHasControlOfEntity(door) and GetGameTimer() < timeout do
            Wait(10)
        end
    end

    FreezeEntityPosition(door, false) -- Unfreeze before moving
    SetEntityHeading(door, headingStart)

    local startTime = GetGameTimer()
    local endTime = startTime + duration

    CreateThread(function()
        while GetGameTimer() < endTime do
            local now = GetGameTimer()
            local progress = (now - startTime) / duration
            local newHeading = headingStart + ((headingEnd - headingStart) * progress)
            SetEntityHeading(door, newHeading)
            Wait(15)
        end

        SetEntityHeading(door, headingEnd)
        FreezeEntityPosition(door, true) -- Freeze after animation
    end)
end

local function StartGateHack(bankId)
    local ped = PlayerPedId()
    local bank = Config.Banks[bankId]
    if not bank or not bank.gateHackScene then return end

    local sceneCoords = bank.gateHackScene.coords
    local sceneHeading = bank.gateHackScene.heading

    if #(GetEntityCoords(ped) - sceneCoords) > 3.0 then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = 'Too far from the gate terminal.'
        })
        return
    end

    PlayVaultHackScene(bankId, ped, sceneCoords, sceneHeading, function(success)
        if success then
            if bank.doorids and bank.doorids.officedoor then
                TriggerServerEvent("beans-fleeca:sv:doorlock", bank.doorids.officedoor, false)
            else
                print(("[FLEECA] Missing doorids.officedoor for bankId: %s"):format(bankId))
            end

            TriggerEvent('ox_lib:notify', {
                type = 'success',
                description = 'Gate unlocked!'
            })
        else
            TriggerEvent('ox_lib:notify', {
                type = 'error',
                description = 'Gate hack failed.'
            })
        end
    end)
end

local function RegisterGateHackTarget(bankId)
    local bank = Config.Banks[bankId]
    if not bank or not bank.gateHackScene then return end

    exports.ox_target:addBoxZone({
        coords = bank.gateHackScene.coords,
        size = vec3(1.0, 1.0, 1.0),
        rotation = 0.0,
        options = {{
            label = "Hack Gate Terminal",
            icon = "fas fa-terminal",
            onSelect = function()
                StartGateHack(bankId)
            end
        }}
    })
end


local function PlayVaultHackScene(bankId, ped, _, _, callback)
    local animDict = "anim@heists@ornate_bank@hack"
    local anims = {
        enter = "hack_enter",
        loop = "hack_loop",
        exit = "hack_exit",
        bag = {
            model = `hei_p_m_bag_var22_arm_s`,
            enter = "hack_enter_bag",
            loop = "hack_loop_bag",
            exit = "hack_exit_bag"
        },
        laptop = {
            model = `hei_prop_hst_laptop`,
            enter = "hack_enter_laptop",
            loop = "hack_loop_laptop",
            exit = "hack_exit_laptop"
        },
        card = {
            model = `hei_prop_heist_card_hack_02`,
            enter = "hack_enter_card",
            loop = "hack_loop_card",
            exit = "hack_exit_card"
        }
    }

    -- ⏬ Load animation and props
    lib.requestAnimDict(animDict)
    lib.requestModel(anims.bag.model)
    lib.requestModel(anims.laptop.model)
    lib.requestModel(anims.card.model)

    -- 📌 Use exact configured scene coords + slight elevation
    local sceneCoords = Config.Banks[bankId].hackScene.coords
    local sceneHeading = Config.Banks[bankId].hackScene.heading
    local origin = vec3(sceneCoords.x, sceneCoords.y, sceneCoords.z + 0.35)

    -- 🧱 Freeze and prep
    FreezeEntityPosition(ped, true)
    SetPedCoordsKeepVehicle(ped, origin)
    SetEntityHeading(ped, sceneHeading)

    -- 🧰 Create props
    local bag = CreateObject(anims.bag.model, origin, true, true, false)
    local laptop = CreateObject(anims.laptop.model, origin, true, true, false)
    local card = CreateObject(anims.card.model, origin, true, true, false)

    -- 🎬 ENTER animation
    local scene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, scene, animDict, anims.enter, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, scene, animDict, anims.bag.enter, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, scene, animDict, anims.laptop.enter, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, scene, animDict, anims.card.enter, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(scene)
    Wait(6200)

    -- 🔁 LOOP animation during minigame
    local loopScene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, loopScene, animDict, anims.loop, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, loopScene, animDict, anims.bag.loop, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, loopScene, animDict, anims.laptop.loop, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, loopScene, animDict, anims.card.loop, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(loopScene)

    -- 🧠 Run the minigame
    local bank = Config.Banks[bankId]
    local minigameKey = bank.vaultLoot.minigame or "none"
    local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")
    local success = false

    if not dev or not game then
        print("⚠️ Invalid vault minigame config:", minigameKey)
    else
        success = exports['beans-minigames']:PlayMinigame(dev, game)
    end

    -- 🎬 EXIT animation
    local exitScene = NetworkCreateSynchronisedScene(origin.x, origin.y, origin.z, 0.0, 0.0, sceneHeading, 2, false, false, 1.0, 0, 1.3)
    NetworkAddPedToSynchronisedScene(ped, exitScene, animDict, anims.exit, 1.0, -1.0, 13, 16, 1000.0, 0)
    NetworkAddEntityToSynchronisedScene(bag, exitScene, animDict, anims.bag.exit, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(laptop, exitScene, animDict, anims.laptop.exit, 4.0, -4.0, 1)
    NetworkAddEntityToSynchronisedScene(card, exitScene, animDict, anims.card.exit, 4.0, -4.0, 1)
    NetworkStartSynchronisedScene(exitScene)
    Wait(7500)

    -- 🧹 Cleanup
    DeleteEntity(bag)
    DeleteEntity(laptop)
    DeleteEntity(card)
    FreezeEntityPosition(ped, false)

    -- 📈 XP/Strikes
    if Config.HackingXP.enabled then
        if success then
            SpawnGateHackTarget(bankId)
            TriggerEvent('beans-xpbridge:client:addXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.amount)
        else
            TriggerEvent('beans-xpbridge:client:removeXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.failAmount)
        end
    end

    if not success and Config.HackStrikes and Config.HackStrikes.enabled then
        TriggerServerEvent('beans-xpbridge:server:addStrike')
    end

    if callback then callback(success) end
end




local function StartVaultHack(bankId)
    local ped = PlayerPedId()
    local bank = Config.Banks[bankId]
    if not bank or not bank.hackScene then return end

    local sceneCoords = bank.hackScene.coords
    local sceneHeading = bank.hackScene.heading

    if #(GetEntityCoords(ped) - sceneCoords) > 3.0 then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = 'Too far from the terminal.'
        })
        return
    end

    PlayVaultHackScene(bankId, ped, sceneCoords, sceneHeading, function(success)
        if success then
            if Config.HackStrikes and Config.HackStrikes.enabled and bankId then
    TriggerServerEvent('beans-fleeca:resetHeistStrikes', bankId)
end

            if bank.doorids and bank.doorids.vault then
                TriggerServerEvent("beans-fleeca:sv:doorlock", bank.doorids.vault, false)
            else
                print(("[FLEECA] Missing doorids.vault for bankId: %s"):format(bankId))
            end

            TriggerEvent('ox_lib:notify', {
                type = 'success',
                description = 'Vault unlocked!'
            })

            OpenVaultDoor(
                bank.vaultdoor.coords,
                bank.vaultdoor.heading.closed,
                bank.vaultdoor.heading.open,
                3000
            )

            print('📦 Spawning loot and security ped...')
            if Config.HackingXP.enabled then
                TriggerEvent('beans-xpbridge:client:removeXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.failAmount)
            end
            TriggerServerEvent('beans-xpbridge:server:resetStrikes')
            TriggerServerEvent('beans-fleeca:server:trySpawnSecurityBoxPed', bankId)
            SpawnVaultLootTargets(bankId)
            RegisterGateHackTarget(bankId)
        else
            TriggerEvent('ox_lib:notify', {
                type = 'error',
                description = 'Vault hack failed.'
            })
        end
    end)
end




local function EnableVaultTerminalTarget(bankId)
    local bank = Config.Banks[bankId]
    if not bank or not bank.camera or not bank.camera.vaultTerminal then return end
    if activeTargets[bankId] and activeTargets[bankId].terminal then return end

    activeTargets[bankId] = activeTargets[bankId] or {}

    activeTargets[bankId].terminal = exports.ox_target:addBoxZone({
        coords = bank.camera.vaultTerminal,
        size = vec3(1.0, 1.0, 1.0),
        rotation = 0,
        debug = false,
        options = {{
            icon = 'fas fa-terminal',
            label = 'Hack Vault Terminal',
            distance = 2.5,
            onSelect = function()
                StartVaultHack(bankId)
            end
        }}
    })
end

local function TryEnableVaultTerminal(bankId)
    local hacked = hackedPCs[bankId]
    if hacked and hacked.PC1 and hacked.PC2 and hacked.PC3 then
        if not Config.Banks[bankId].camera.allPCsHacked then
            Config.Banks[bankId].camera.allPCsHacked = true

            TriggerEvent('ox_lib:notify', {
                type = 'success',
                description = 'Security system fully disabled. You may now hack the vault!'
            })
            EnableVaultTerminalTarget(bankId)
        end
    end
end

local function AddHackPC(bankId, pcName, coords)
    exports.ox_target:addBoxZone({
        coords = coords,
        size = vec3(0.7, 0.7, 1.0),
        rotation = 0,
        debug = false,
        options = { {
            icon = 'fas fa-microchip',
            label = 'Hack Terminal ' .. pcName,
            distance = 2.5,
            canInteract = function()
                return Config.Banks[bankId].camera.hacked and not (hackedPCs[bankId] and hackedPCs[bankId][pcName])
            end,
            onSelect = function()
                local hasItem = (exports.ox_inventory:Search("count", Config.Keycard) or 0) > 0
                if not hasItem then
                    TriggerEvent('ox_lib:notify', {
                        type = 'error',
                        description = 'Missing keycard.'
                    })
                    return
                end

                local ped = PlayerPedId()

                -- Face terminal
                local pedCoords = GetEntityCoords(ped)
                local heading = GetHeadingFromVector_2d(coords.x - pedCoords.x, coords.y - pedCoords.y)
                SetEntityHeading(ped, heading)

                -- Anim
                lib.requestAnimDict("anim@scripted@data_leak@fix_pro_ig4_pro_laptop@", 1000)
                TaskPlayAnim(ped, "anim@scripted@data_leak@fix_pro_ig4_pro_laptop@", "fix_pro_ig4_pro_laptop_grab_player", 8.0, -8.0, -1, 1, 0, false, false, false)

                -- Run minigame
                local minigameKey = Config.Banks[bankId].camera.minigame or "none"
                local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")

                if not dev or not game then
                    ClearPedTasks(ped)
                    TriggerEvent('ox_lib:notify', { type = 'error', description = 'Invalid minigame config.' })
                    return
                end

                local success = exports['beans-minigames']:PlayMinigame(dev, game)
                ClearPedTasks(ped)

                if success then
                    if Config.HackingXP.enabled then
                        TriggerEvent('beans-xpbridge:client:addXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.amount)
                    end

                    hackedPCs[bankId] = hackedPCs[bankId] or {}
                    hackedPCs[bankId][pcName] = true

                    TriggerEvent('ox_lib:notify', {
                        type = 'success',
                        description = pcName .. ' hacked.'
                    })

                    if hackedPCs[bankId].PC1 and hackedPCs[bankId].PC2 and hackedPCs[bankId].PC3 then
                        TriggerServerEvent('beans-fleeca:server:removeKeycard')
                    end
                    TryEnableVaultTerminal(bankId)
                else
                    if Config.HackingXP.enabled then
                        TriggerEvent('beans-xpbridge:client:removeXP', Config.HackingXP.minigame.skill, Config.HackingXP.minigame.failAmount)
                    end
if Config.HackStrikes and Config.HackStrikes.enabled and bankId then
TriggerServerEvent('beans-fleeca:addHeistStrike', bankId) -- or `time` if trucks

    print(('[FLEECA] Strike added → %d (bank: %s)'):format(HeistStrikes[bankId], bankId))
end
   
                    TriggerEvent('ox_lib:notify', {
                        type = 'error',
                        description = 'Hack failed.'
                    })
                end
            end
        } }
    })
end

RegisterNetEvent('beans-fleeca:client:computerHacked', function(bankId)
    if bankId ~= 'hawick' then return end

    Config.Banks[bankId].camera.hacked = true
    hackedPCs[bankId] = {}

    TriggerEvent('ox_lib:notify', {
        type = 'success',
        description = 'Security system disabled! Now hack all terminals to continue.'
    })

    TriggerServerEvent("beans-fleeca:sv:doorlock", Config.Banks[bankId].doorids.officedoor, false)

    local pcs = Config.Banks[bankId].hackpcs
    AddHackPC(bankId, 'PC1', pcs.PC1)
    AddHackPC(bankId, 'PC2', pcs.PC2)
    AddHackPC(bankId, 'PC3', pcs.PC3)
end)



for bankName, bankData in pairs(Config.Banks) do
    local powerbox = bankData.powerbox

    lib.zones.sphere({
        coords = powerbox.coords,
        radius = 40.0,
        debug = false,
        onEnter = function()
            if not activeTargets[bankName] then
                activeTargets[bankName] = {}

                -- Powerbox Hack
                activeTargets[bankName].powerbox = exports.ox_target:addSphereZone({
                    coords = powerbox.coords,
                    radius = powerbox.radius or 2.0,
                    debug = false,
                    options = {{
                        icon = 'fas fa-laptop-code',
                        label = 'Hack',
                        distance = 2.5,
                        canInteract = function()
                            return not Config.Banks[bankName].powerbox.busy
                        end,
                        onSelect = function()
                            StartHack(bankName)
                        end
                    }}
                })
            end
        end,
        onExit = function()
            if activeTargets[bankName] then
                for _, zoneId in pairs(activeTargets[bankName]) do
                    exports.ox_target:removeZone(zoneId)
                end
                activeTargets[bankName] = nil
            end
        end
    })
end

local function intimidateNpc(ped)
    local playerPed = PlayerPedId()
    local weapon = GetSelectedPedWeapon(playerPed)

    if weapon == `WEAPON_UNARMED` then
        TriggerEvent('ox_lib:notify', {
            type = 'error',
            description = "You think you scare me?"
        })
        return
    end

    -- Face the ped
    local pedCoords = GetEntityCoords(ped)
    local playerCoords = GetEntityCoords(playerPed)
    local headingToPed = GetHeadingFromVector_2d(pedCoords.x - playerCoords.x, pedCoords.y - playerCoords.y)
    SetEntityHeading(playerPed, headingToPed)

    -- Freeze and animate player
    FreezeEntityPosition(playerPed, true)
    lib.requestAnimDict("random@shop_robbery")
    TaskPlayAnim(playerPed, "random@shop_robbery", "robbery_intro_loop_b", 8.0, -8.0, 5000, 1, 0, false, false, false)

    -- Ped cowers
    TaskCower(ped, 5000)

    -- Wait and unfreeze
    Wait(5000)
    ClearPedTasks(playerPed)
    FreezeEntityPosition(playerPed, false)

    -- Give item
    TriggerServerEvent("beans-fleeca:server:addKeycard")
end

for bankName, bankData in pairs(Config.Banks) do
    local pedData = bankData.bankManager
    if not pedData then goto continue end

    lib.zones.sphere({
        coords = pedData.coords.xyz,
        radius = pedData.radius or 40.0,
        debug = false,
        onEnter = function()
            -- 🛠 Ensure spawnedPeds[bankName] is a table, not a boolean
            spawnedPeds[bankName] = spawnedPeds[bankName] or {}

            -- ✅ Skip if bankManager already spawned
            if spawnedPeds[bankName].bankManager then return end

            lib.requestModel(pedData.model, 1000)
            local ped = CreatePed(0, pedData.model, pedData.coords.x, pedData.coords.y, pedData.coords.z - 1.0, pedData.coords.w, false, false)
            SetEntityInvincible(ped, true)
            FreezeEntityPosition(ped, true)
            SetBlockingOfNonTemporaryEvents(ped, true)

            exports.ox_target:addLocalEntity(ped, {
                {
                    label = "Oh no! Here take it.",
                    icon = "fas fa-key",
                    canInteract = function()
                        return Config.Banks[bankName].camera.hacked
                    end,
                    onSelect = function()
                        intimidateNpc(ped)
                    end
                }
            })

            -- 🔐 Save the ped under bankManager
            spawnedPeds[bankName].bankManager = ped
        end
    })

    ::continue::
end


RegisterNetEvent("beans-fleeca:client:closeVaultDoor", function(coords, openHeading, closedHeading, duration)
    local door = GetClosestObjectOfType(coords.x, coords.y, coords.z, 5.0, `v_ilev_gb_vauldr`, false, false, false)
    if door == 0 then
        print("Vault door not found during reset.")
        return
    end

    -- Request control
    if not NetworkHasControlOfEntity(door) then
        NetworkRequestControlOfEntity(door)
        local timeout = GetGameTimer() + 1000
        while not NetworkHasControlOfEntity(door) and GetGameTimer() < timeout do
            Wait(10)
        end
    end

    FreezeEntityPosition(door, false)
    SetEntityHeading(door, openHeading)

    local startTime = GetGameTimer()
    local endTime = startTime + duration

    CreateThread(function()
        while GetGameTimer() < endTime do
            local now = GetGameTimer()
            local progress = (now - startTime) / duration
            local newHeading = openHeading + ((closedHeading - openHeading) * progress)
            SetEntityHeading(door, newHeading)
            Wait(15)
        end

        SetEntityHeading(door, closedHeading)
        FreezeEntityPosition(door, true)
    end)
end)



RegisterCommand("checkstrikes", function(_, args)
    local heistId = args[1]
    if not heistId then
        print("^1[DEBUG]^0 Usage: /checkstrikes [heistId] (e.g. hawick, vespucci, etc)")
        return
    end

    local strikes = lib.callback.await('beans-fleeca:getHeistStrikes', false, heistId) or 0
    print(("^3[HEIST DEBUG]^0 Heist ID: ^2%s^0 | Strikes: ^1%d^0"):format(heistId, strikes))
end, false)







