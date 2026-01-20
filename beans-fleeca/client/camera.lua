local currentCam = nil
local isInCameraView = false
local camHeading = 0.0
local camPitch = 0.0
local currentBankId = nil

local function DrawText3D(pos, text)
    local onScreen, _x, _y = World3dToScreen2d(pos.x, pos.y, pos.z)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 255)
    SetTextEntry("STRING")
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(_x, _y)
end


local function CancelCameraView()
    if currentCam then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(currentCam, false)
        currentCam = nil
    end
    isInCameraView = false
end

local function RotToVec(rot)
    local radX = math.rad(rot.x)
    local radZ = math.rad(rot.z)
    return vec3(-math.sin(radZ) * math.cos(radX), math.cos(radZ) * math.cos(radX), math.sin(radX))
end

local function HackCameras(bankId)
    local bank = Config.Banks[bankId]
    if not bank or not bank.camera then return end
    if not bank.camera.securitysystem or not bank.camera.rotation or not bank.camera.officePanel then
        print("⚠️ Incomplete camera configuration for bank:", bankId)
        return
    end
    currentBankId = bankId

    -- Get security computer prop
    local prop = GetClosestObjectOfType(
        bank.camera.securitysystem.x,
        bank.camera.securitysystem.y,
        bank.camera.securitysystem.z,
        2.0,
        168901740,
        false, false, false
    )

    if not DoesEntityExist(prop) then
        print("⚠️ Security computer prop not found")
        return
    end

    -- Camera placement
    local offset = GetOffsetFromEntityInWorldCoords(prop, 0.0, 0.0, -0.5)
    camHeading = bank.camera.rotation[2] or 0.0
    camPitch = bank.camera.rotation[1] or 0.0

    DoScreenFadeOut(500)
    while not IsScreenFadedOut() do Wait(0) end

    currentCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(currentCam, offset.x, offset.y, offset.z)
    SetCamRot(currentCam, camPitch, 0.0, camHeading)
    SetCamActive(currentCam, true)
    RenderScriptCams(true, false, 0, true, true)
    Wait(250)

    isInCameraView = true
    DoScreenFadeIn(500)

    TriggerEvent('ox_lib:notify', {
        type = 'inform',
        description = 'Use WASD to rotate. Press BACKSPACE to exit. Aim at the computer to hack.'
    })

    CreateThread(function()
        while isInCameraView do
            Wait(0)

            if IsControlJustPressed(0, 177) then
                CancelCameraView()
                break
            end

            -- WASD control
            local speed = 0.5
            if IsControlPressed(0, 32) then camPitch += speed end -- W
            if IsControlPressed(0, 33) then camPitch -= speed end -- S
            if IsControlPressed(0, 34) then camHeading += speed end -- A
            if IsControlPressed(0, 35) then camHeading -= speed end -- D

            camPitch = math.max(-89.0, math.min(89.0, camPitch))
            SetCamRot(currentCam, camPitch, 0.0, camHeading, 2)

            -- Raycast to target computer
            local compCoords = bank.camera.officePanel
            local camCoords = GetCamCoord(currentCam)
            local camRot = GetCamRot(currentCam, 2)
            local forwardVec = RotToVec(camRot)
            local dest = camCoords + forwardVec * 100.0

            local rayHandle = StartShapeTestRay(camCoords.x, camCoords.y, camCoords.z, dest.x, dest.y, dest.z, -1, 0, 0)
            local _, hit, endCoords = GetShapeTestResult(rayHandle)

            if hit and #(endCoords - compCoords) < 1.0 then
                DrawText3D(compCoords, '[E] Hack Security')

                if IsControlJustPressed(0, 38) then
                    ClearPedTasks(PlayerPedId())

                    local minigameKey = bank.camera.minigame or "none"
                    local dev, game = string.match(minigameKey, "([^:]+):([^:]+)")

                    if not dev or not game then
                        print("⚠️ Invalid minigame key format:", minigameKey)
                        TriggerEvent('ox_lib:notify', {
                            type = 'error',
                            description = 'Invalid minigame config'
                        })
                        return
                    end

                    local success = exports['beans-minigames']:PlayMinigame(dev, game)

                    if success then
                        if Config.HackingXP.enabled then
                            TriggerServerEvent(
                                'beans-xpbridge:server:addXP',
                                Config.HackingXP.minigame.skill,
                                Config.HackingXP.minigame.amount
                            )
                        end

                        CancelCameraView()
                        TriggerEvent('beans-fleeca:client:computerHacked', currentBankId)
                    else
                        TriggerEvent('ox_lib:notify', {
                            type = 'error',
                            description = 'Hack failed!'
                        })
                    end
                end
            end
        end
    end)
end


RegisterNetEvent('beans-fleeca:client:HackCameras', function(bankId)
    HackCameras(bankId)
end)
