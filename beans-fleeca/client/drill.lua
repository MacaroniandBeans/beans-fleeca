local drillCam = nil
local drillSoundId = nil

RegisterNetEvent("beans-fleeca:playDrillSound", function(coords)
    local soundId = GetSoundId()
    PlaySoundFromCoord(soundId, "Drill", coords.x, coords.y, coords.z, "DLC_HEIST_FLEECA_SOUNDSET", false, 0, false)

    -- Optional cleanup
    SetTimeout(5000, function()
        StopSound(soundId)
        ReleaseSoundId(soundId)
    end)
end)

RegisterNetEvent("beans-fleeca:client:drillAnimation", function(ped, coords, cbEvent)
    lib.requestAnimDict("anim@heists@fleeca_bank@drilling", 1000)
    lib.requestModel('hei_p_m_bag_var22_arm_s', 1000)
    lib.requestModel('ch_prop_ch_heist_drill', 1000)

    -- Face target
    local pedCoords = GetEntityCoords(ped)
    local heading = GetHeadingFromVector_2d(coords.x - pedCoords.x, coords.y - pedCoords.y)
    SetEntityHeading(ped, heading)

    -- Drill animation
    TaskPlayAnim(ped, "anim@heists@fleeca_bank@drilling", "drill_straight_fail", 8.0, -8.0, -1, 1, 0, false, false, false)

    -- Bag prop
    local drillBag = CreateObject(`hei_p_m_bag_var22_arm_s`, coords.x, coords.y, coords.z, true, true, false)
    AttachEntityToEntity(drillBag, ped, GetPedBoneIndex(ped, 60309), 0.08, 0.03, 0.01, 120.0, 80.0, 180.0, true, true, false, true, 1, true)

    -- Drill prop
    local drillProp = CreateObject(`ch_prop_ch_heist_drill`, coords.x, coords.y, coords.z, true, true, false)
    AttachEntityToEntity(drillProp, ped, GetPedBoneIndex(ped, 57005), 0.15, 0.0, -0.02, 90.0, 270.0, 0.0, true, true, false, true, 1, true)

    -- Sound
    drillSoundId = GetSoundId()
    PlaySoundFromCoord(drillSoundId, "Drill", coords.x, coords.y, coords.z, "DLC_HEIST_FLEECA_SOUNDSET", false, 0, false)
    SetVariableOnSound(drillSoundId, "DrillVolume", 0.3)

    -- Camera
    local offset = GetOffsetFromEntityInWorldCoords(ped, 0.6, -1.25, 0.75)
    drillCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    SetCamCoord(drillCam, offset.x, offset.y, offset.z)
    PointCamAtEntity(drillCam, ped, 0.0, 0.0, 0.65, true)
    SetCamFov(drillCam, 55.0)
    SetCamActive(drillCam, true)
    RenderScriptCams(true, true, 500, true, true)

    TriggerEvent(cbEvent, {
        bag = drillBag,
        drill = drillProp
    })
end)

RegisterNetEvent("beans-fleeca:client:stopDrillAnimation", function(ped, props)
    ClearPedTasksImmediately(ped)

    if props.bag and DoesEntityExist(props.bag) then
        DeleteEntity(props.bag)
    end

    if props.drill and DoesEntityExist(props.drill) then
        DeleteEntity(props.drill)
    end

    if drillCam then
        RenderScriptCams(false, true, 500, true, true)
        DestroyCam(drillCam, true)
        drillCam = nil
    end

    if drillSoundId then
        StopSound(drillSoundId)
        ReleaseSoundId(drillSoundId)
        drillSoundId = nil
    end
end)


