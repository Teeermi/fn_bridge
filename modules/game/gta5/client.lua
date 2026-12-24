local GAME = {}
local AmericasM = FnBridgeAmericasM == true
local Owner = { entity = {}, blip = {}, cam = {} }
local Rendering = {}
local Dark, Shaking = nil, nil
local Warned = {}
local Zero = { x = 0.0, y = 0.0, z = 0.0 }
local Self = GetCurrentResourceName()
local Shared = Self == 'fn_bridge'

local function Can(action, native)
    if _G[native] then return true end

    if not Warned[action] then
        Warned[action] = true
        print(('^3[fn_bridge] GAME.%s does nothing in this game, %s is not available^0'):format(action, native))
    end

    return false
end

local function Alt(native, hash, ...)
    local fn = _G[native]
    if fn then return fn(...) end

    return Citizen.InvokeNative(hash, ...)
end

local function Caller()
    return Shared and GetInvokingResource() or Self
end

local function Track(kind, handle, opts)
    if handle and handle ~= 0 and not (opts and opts.keep) then Owner[kind][handle] = Caller() end

    return handle ~= 0 and handle or nil
end

local function Hash(model)
    return type(model) == 'string' and joaat(model) or model
end

local function Heading(coords, opts)
    if opts.heading then return opts.heading + 0.0 end

    local kind = type(coords)
    if kind == 'vector4' or kind == 'table' then return (coords.w or coords.heading or 0.0) + 0.0 end

    return 0.0
end

local function Await(done, timeout)
    local deadline = GetGameTimer() + (timeout or 10000)
    while not done() do
        if GetGameTimer() >= deadline then return false end
        Wait(0)
    end

    return true
end

GAME.Map = function()
    return 'gta5'
end

GAME.ModelExists = function(model)
    return IsModelInCdimage(Hash(model)) and true or false
end

GAME.LoadModel = function(model, timeout)
    local hash = Hash(model)
    if not IsModelInCdimage(hash) then return nil end

    RequestModel(hash)
    if not Await(function() return HasModelLoaded(hash) end, timeout) then return nil end

    return hash
end

GAME.IsModelLoaded = function(model)
    return HasModelLoaded(Hash(model)) and true or false
end

GAME.ReleaseModel = function(model)
    SetModelAsNoLongerNeeded(Hash(model))
end

GAME.GetModelSize = function(model)
    return GetModelDimensions(Hash(model))
end

local function Apply(entity, props, placed)
    if props.coords then
        local c = props.coords
        if props.offset then
            SetEntityCoords(entity, c.x, c.y, c.z, false, false, false, props.clearArea == true)
        else
            SetEntityCoordsNoOffset(entity, c.x, c.y, c.z, false, false, false)
        end
    end
    if props.heading and not placed then SetEntityHeading(entity, props.heading + 0.0) end
    if props.rotation then SetEntityRotation(entity, props.rotation.x, props.rotation.y, props.rotation.z, 2, true) end
    if props.ground then PlaceObjectOnGroundProperly(entity) end
    if props.collision ~= nil then SetEntityCollision(entity, props.collision, props.keepPhysics ~= false) end
    if props.frozen ~= nil then FreezeEntityPosition(entity, props.frozen) end
    if props.visible ~= nil then SetEntityVisible(entity, props.visible, false) end
    if props.alpha == false then ResetEntityAlpha(entity) elseif props.alpha then SetEntityAlpha(entity, props.alpha, false) end
    if props.invincible ~= nil then SetEntityInvincible(entity, props.invincible) end
    if props.calm ~= nil then SetBlockingOfNonTemporaryEvents(entity, props.calm) end
    if props.noFlee and Can('SetEntity', 'SetPedFleeAttributes') then SetPedFleeAttributes(entity, 0, false) end
    if props.ragdoll ~= nil then SetPedCanRagdoll(entity, props.ragdoll) end
    if props.keepTask ~= nil then SetPedKeepTask(entity, props.keepTask) end
    if props.health then SetEntityHealth(entity, props.health) end
    if props.mission then SetEntityAsMissionEntity(entity, true, true) end
end

GAME.SetEntity = function(entity, props)
    if not entity or entity == 0 then return false end

    Apply(entity, props or {})

    return true
end

local function Spawn(action, native, model, opts, create)
    opts = opts or {}
    if not Can(action, native) then return nil end

    local hash = GAME.LoadModel(model, opts.timeout)
    local entity = hash and create(hash)
    if hash then SetModelAsNoLongerNeeded(hash) end
    if not entity or entity == 0 then
        local key = ('%s:%s:%s'):format(action, Caller(), tostring(model))
        if not Warned[key] then
            Warned[key] = true
            print(('^3[fn_bridge] GAME.%s: model %s did not load or spawn (resource %s)^0'):format(action, tostring(model), Caller()))
        end
        return nil
    end

    Apply(entity, opts, true)

    return Track('entity', entity, opts)
end

GAME.SpawnPed = function(model, coords, opts)
    opts = opts or {}
    local ped = Spawn('SpawnPed', 'CreatePed', model, opts, function(hash)
        return CreatePed(opts.pedType or 4, hash, coords.x, coords.y, coords.z, Heading(coords, opts), opts.network == true, opts.scriptHost == true)
    end)
    if ped and opts.scenario then GAME.PlayScenario(ped, opts.scenario) end

    return ped
end

GAME.SpawnObject = function(model, coords, opts)
    opts = opts or {}
    local native = opts.offset and 'CreateObject' or 'CreateObjectNoOffset'

    return Spawn('SpawnObject', native, model, opts, function(hash)
        local network, door = opts.network == true, opts.door == true
        local object = opts.offset and CreateObject(hash, coords.x, coords.y, coords.z, network, network, door)
            or CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, network, network, door)
        if object and object ~= 0 and (opts.heading or type(coords) == 'vector4') then SetEntityHeading(object, Heading(coords, opts)) end

        return object
    end)
end

GAME.SpawnWeapon = function(weapon, coords, opts)
    opts = opts or {}
    if not Can('SpawnWeapon', 'CreateWeaponObject') then return nil end

    local hash = Hash(weapon)
    local whole = opts.body and GetWeaponComponentTypeModel(Hash(opts.body))

    return Spawn('SpawnWeapon', 'CreateWeaponObject', whole or GetWeapontypeModel(hash), opts, function(model)
        RequestWeaponAsset(hash, 31, 0)
        if not Await(function() return HasWeaponAssetLoaded(hash) end, opts.timeout) then return nil end

        local parts, models = {}, {}
        for _, name in ipairs(opts.components or {}) do
            local part = GetWeaponComponentTypeModel(Hash(name))
            local ready = part == 0 or GAME.LoadModel(part, opts.timeout)
            if ready then parts[#parts + 1] = Hash(name) end
            if ready and part ~= 0 then models[#models + 1] = part end
        end

        local object = CreateWeaponObject(hash, 50, coords.x, coords.y, coords.z, true, 1.0, whole and model or 0)
        if object and object ~= 0 then
            for _, part in ipairs(parts) do GiveWeaponComponentToWeaponObject(object, part) end
            SetWeaponObjectTintIndex(object, opts.tint or 0)
        end
        for _, part in ipairs(models) do SetModelAsNoLongerNeeded(part) end
        RemoveWeaponAsset(hash)

        return object
    end)
end

GAME.SpawnVehicle = function(model, coords, opts)
    opts = opts or {}

    return Spawn('SpawnVehicle', 'CreateVehicle', model, opts, function(hash)
        local host = opts.scriptHost
        if host == nil then host = opts.network == true end

        return CreateVehicle(hash, coords.x, coords.y, coords.z, Heading(coords, opts), opts.network == true, host == true)
    end)
end

GAME.ClonePed = function(ped, opts)
    opts = opts or {}
    if not Can('ClonePed', 'ClonePed') or not ped or not DoesEntityExist(ped) then return nil end

    local clone = ClonePed(ped, opts.network == true, opts.scriptHost == true, opts.headBlend ~= false)
    if not clone or clone == 0 or not DoesEntityExist(clone) then return nil end

    Apply(clone, opts)

    return Track('entity', clone, opts)
end

GAME.DeleteEntity = function(entity)
    if not entity then return false end

    Owner.entity[entity] = nil
    if not DoesEntityExist(entity) then return false end

    SetEntityAsMissionEntity(entity, true, true)
    DeleteEntity(entity)

    return true
end

GAME.AttachEntity = function(entity, target, opts)
    opts = opts or {}
    local o, r = opts.offset or Zero, opts.rot or Zero
    local bone = opts.bone and GetPedBoneIndex(target, opts.bone) or opts.boneIndex or 0

    AttachEntityToEntity(entity, target, bone, o.x, o.y, o.z, r.x, r.y, r.z, opts.detachWhenDead == true, opts.soft == true, opts.collision == true, opts.isPed == true, opts.vertex or 2, opts.fixedRot ~= false)
end

GAME.DetachEntity = function(entity, opts)
    opts = opts or {}
    DetachEntity(entity, opts.dynamic ~= false, opts.collision ~= false)
end

GAME.GetBoneCoords = function(ped, bone, offset)
    local o = offset or Zero

    return GetPedBoneCoords(ped, bone, o.x, o.y, o.z)
end

GAME.GetComponent = function(ped, slot)
    if not Can('GetComponent', 'GetPedDrawableVariation') then return nil end

    return GetPedDrawableVariation(ped, slot), GetPedTextureVariation(ped, slot), GetPedPaletteVariation(ped, slot)
end

GAME.SetComponent = function(ped, slot, drawable, texture, palette)
    SetPedComponentVariation(ped, slot, drawable, texture or 0, palette or 0)
end

GAME.GetProp = function(ped, slot)
    if not Can('GetProp', 'GetPedPropIndex') then return nil end

    return GetPedPropIndex(ped, slot), GetPedPropTextureIndex(ped, slot)
end

GAME.SetProp = function(ped, slot, index, texture, attach)
    if not index or index < 0 then
        if Can('SetProp', 'ClearPedProp') then ClearPedProp(ped, slot) end
    elseif Can('SetProp', 'SetPedPropIndex') then
        SetPedPropIndex(ped, slot, index, texture or 0, attach ~= false)
    end
end

GAME.GetClothing = function(ped)
    local clothes = { components = {}, props = {} }
    for slot = 0, 11 do
        local drawable, texture, palette = GAME.GetComponent(ped, slot)
        if drawable then clothes.components[slot] = { drawable = drawable, texture = texture, palette = palette } end
    end
    for slot = 0, 7 do
        local drawable, texture = GAME.GetProp(ped, slot)
        if drawable then clothes.props[slot] = { drawable = drawable, texture = texture } end
    end

    return clothes
end

GAME.ClearProps = function(ped)
    ClearAllPedProps(ped)
end

GAME.ResetClothing = function(ped)
    if Can('ResetClothing', 'SetPedDefaultComponentVariation') then SetPedDefaultComponentVariation(ped) end
end

GAME.GetClothingCollections = function(ped)
    local out = {}
    if not Can('GetClothingCollections', 'GetPedCollectionsCount') then return out end
    for i = 0, GetPedCollectionsCount(ped) - 1 do out[#out + 1] = GetPedCollectionName(ped, i) or '' end

    return out
end

GAME.CountClothing = function(ped, kind, slot, collection, number)
    local native = ('GetNumberOfPedCollection%s%sVariations'):format(kind == 'prop' and 'Prop' or '', number and 'Texture' or 'Drawable')
    if not Can('CountClothing', native) then return 0 end
    if number then return _G[native](ped, slot, collection, number) end

    return _G[native](ped, slot, collection)
end

GAME.ClothingNumber = function(ped, kind, slot, collection, number)
    local native = kind == 'prop' and 'GetPedPropGlobalIndexFromCollection' or 'GetPedDrawableGlobalIndexFromCollection'
    if not Can('ClothingNumber', native) then return nil end
    local all = _G[native](ped, slot, collection, number)

    return all and all >= 0 and all or nil
end

GAME.WearClothing = function(ped, kind, slot, collection, number, texture)
    if kind == 'prop' then
        if not Can('WearClothing', 'SetPedCollectionPropIndex') then return false end
        SetPedCollectionPreloadPropData(ped, slot, collection, number, texture or 0)
        Await(function() return HasPedPreloadPropDataFinished(ped) end, 1500)
        SetPedCollectionPropIndex(ped, slot, collection, number, texture or 0, true)
        ReleasePedPreloadPropData(ped)
    else
        if not Can('WearClothing', 'SetPedCollectionComponentVariation') then return false end
        SetPedCollectionPreloadVariationData(ped, slot, collection, number, texture or 0)
        Await(function() return HasPedPreloadVariationDataFinished(ped) end, 1500)
        SetPedCollectionComponentVariation(ped, slot, collection, number, texture or 0, 0)
        ReleasePedPreloadVariationData(ped)
    end

    return true
end

GAME.RandomClothing = function(ped, props)
    SetPedRandomComponentVariation(ped, 0)
    if props then SetPedRandomProps(ped) end
end

GAME.PlayScenario = function(ped, name, opts)
    opts = opts or {}

    if opts.coords then
        local c = opts.coords
        TaskStartScenarioAtPosition(ped, name, c.x, c.y, c.z, Heading(c, opts), opts.duration or 0, opts.sitting == true, opts.teleport ~= false)
    elseif AmericasM then
        Alt('TaskStartScenarioInPlaceHash', 0xEDD6EAB0ADB4ABC9, ped, joaat(name), opts.duration or -1, opts.enter ~= false, 0, -1.0, false)
    else
        TaskStartScenarioInPlace(ped, name, opts.duration or 0, opts.enter ~= false)
    end
end

GAME.IsInScenario = function(ped)
    return IsPedUsingAnyScenario(ped) and true or false
end

GAME.LoadAnimDict = function(dict, timeout)
    RequestAnimDict(dict)

    return Await(function() return HasAnimDictLoaded(dict) end, timeout or 5000)
end

GAME.IsAnimDictLoaded = function(dict)
    return HasAnimDictLoaded(dict) and true or false
end

GAME.ReleaseAnimDict = function(dict)
    RemoveAnimDict(dict)
end

GAME.PlayAnim = function(ped, dict, name, opts)
    opts = opts or {}
    if not HasAnimDictLoaded(dict) and not GAME.LoadAnimDict(dict, opts.timeout) then return false end

    TaskPlayAnim(ped, dict, name, opts.blendIn or 8.0, opts.blendOut or -8.0, opts.duration or -1, opts.flag or 0, opts.rate or 0.0, opts.lockX == true, opts.lockY == true, opts.lockZ == true)
    if opts.release then RemoveAnimDict(dict) end

    return true
end

GAME.StopAnim = function(ped, dict, name, blendOut)
    StopAnimTask(ped, dict, name, blendOut or 1.0)
end

GAME.IsPlayingAnim = function(ped, dict, name, flag)
    return IsEntityPlayingAnim(ped, dict, name, flag or 3) and true or false
end

GAME.IsFighting = function(ped)
    return (IsPedArmed(ped, 7) or IsPedInMeleeCombat(ped)) and true or false
end

GAME.IsSwimming = function(ped)
    return IsPedSwimming(ped) and true or false
end

GAME.SetWeaponTint = function(ped, weapon, tint)
    if Can('SetWeaponTint', 'SetPedWeaponTintIndex') then SetPedWeaponTintIndex(ped, Hash(weapon), tint or 0) end
end

GAME.WeaponTakesComponent = function(weapon, component)
    return Can('WeaponTakesComponent', 'DoesWeaponTakeWeaponComponent') and DoesWeaponTakeWeaponComponent(Hash(weapon), Hash(component)) and true or false
end

GAME.SetWeaponComponent = function(ped, weapon, component, on)
    if on == false then
        if Can('SetWeaponComponent', 'RemoveWeaponComponentFromPed') then RemoveWeaponComponentFromPed(ped, Hash(weapon), Hash(component)) end
    elseif Can('SetWeaponComponent', 'GiveWeaponComponentToPed') then
        GiveWeaponComponentToPed(ped, Hash(weapon), Hash(component))
    end
end

GAME.ClearTasks = function(ped, immediately)
    if immediately then ClearPedTasksImmediately(ped) else ClearPedTasks(ped) end
end

GAME.LoadClipSet = function(clipset, timeout)
    RequestClipSet(clipset)

    return Await(function() return HasClipSetLoaded(clipset) end, timeout or 5000)
end

GAME.ReleaseClipSet = function(clipset)
    if Can('ReleaseClipSet', 'RemoveClipSet') then RemoveClipSet(clipset) end
end

GAME.SetWalkStyle = function(ped, clipset, blend)
    if not clipset then
        ResetPedMovementClipset(ped, blend or 0.0)
        return true
    end
    if not Can('SetWalkStyle', 'SetPedMovementClipset') then return false end
    if not HasClipSetLoaded(clipset) and not GAME.LoadClipSet(clipset) then return false end

    SetPedMovementClipset(ped, clipset, blend or 0.2)

    return true
end

GAME.CreateCamera = function(opts)
    opts = opts or {}
    local name = opts.name or 'DEFAULT_SCRIPTED_CAMERA'
    local cam
    if opts.coords then
        local c, r = opts.coords, opts.rot or Zero
        cam = CreateCamWithParams(name, c.x, c.y, c.z, r.x, r.y, r.z, (opts.fov or 50.0) + 0.0, opts.active == true, 2)
        opts.coords, opts.rot = nil, nil
    else
        cam = CreateCam(name, opts.active == true)
    end
    if not cam or cam == 0 then return nil end

    GAME.SetCamera(cam, opts)

    return Track('cam', cam, opts)
end

GAME.SetCamera = function(cam, opts)
    if opts.coords then SetCamCoord(cam, opts.coords.x, opts.coords.y, opts.coords.z) end
    if opts.rot then SetCamRot(cam, opts.rot.x, opts.rot.y, opts.rot.z, 2) end
    if opts.fov then SetCamFov(cam, opts.fov + 0.0) end

    local a = opts.attach
    if a then
        local o = a.offset or Zero
        if a.hard then
            local r = a.rot or Zero
            HardAttachCamToEntity(cam, a.entity, r.x, r.y, r.z, o.x, o.y, o.z, a.relative ~= false)
        else
            AttachCamToEntity(cam, a.entity, o.x, o.y, o.z, a.relative ~= false)
        end
    end

    local target = opts.pointAt
    if type(target) == 'number' then
        local o = opts.pointOffset or Zero
        PointCamAtEntity(cam, target, o.x, o.y, o.z, true)
    elseif target then
        PointCamAtCoord(cam, target.x, target.y, target.z)
    end

    if opts.active ~= nil then SetCamActive(cam, opts.active) end
end

GAME.InterpolateCamera = function(to, from, ms, easeCoords, easeRot)
    SetCamActiveWithInterp(to, from, ms or 1000, easeCoords or 1, easeRot or 1)
end

GAME.RenderCameras = function(render, easeMs, opts)
    local ease = opts and opts.ease
    if ease == nil then ease = (easeMs or 0) > 0 end
    Rendering[Caller()] = render or nil
    RenderScriptCams(render, ease, easeMs or 0, true, not (opts and opts.allThreads == false))
end

GAME.DestroyCamera = function(cam, opts)
    if not cam then return end

    Owner.cam[cam] = nil
    if DoesCamExist(cam) then DestroyCam(cam, opts ~= nil and opts.allThreads == true) end
end

GAME.ShakeCamera = function(cam, name, amplitude, instant)
    if cam then
        if name then ShakeCam(cam, name, amplitude or 1.0) else StopCamShaking(cam, instant ~= false) end
    elseif name then
        Shaking = Caller()
        ShakeGameplayCam(name, amplitude or 1.0)
    else
        Shaking = nil
        StopGameplayCamShaking(instant ~= false)
    end
end

GAME.SetFocus = function(target)
    if not target then return ClearFocus() end
    if type(target) == 'number' then return SetFocusEntity(target) end

    SetFocusPosAndVel(target.x, target.y, target.z, 0.0, 0.0, 0.0)
end

GAME.LoadCollision = function(coords)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
end

-- The screen blur is the first thing the smooth graphics mode turns off.
GAME.BlurIn = function(ms)
    local prefs = FN_PREFS or FN_BRIDGE and FN_BRIDGE.PREFS
    if prefs and prefs.Get('gfx') == 'low' then return end
    if Can('BlurIn', 'TriggerScreenblurFadeIn') then TriggerScreenblurFadeIn(ms or 500) end
end

GAME.BlurOut = function(ms)
    if Can('BlurOut', 'TriggerScreenblurFadeOut') then TriggerScreenblurFadeOut(ms or 500) end
end

-- Lighter graphics: { shadows? = 0.0 to 1.0, near?, sampling?, lights?, models? }. nil gives the game its own values back.
-- Fog, greenery, draw distance and brightness stay as they are, so nobody sees more than others.
GAME.SetGraphics = function(opts)
    if not Can('SetGraphics', 'CascadeShadowsInitSession') then return end
    local o = opts or {}

    CascadeShadowsInitSession()
    if o.sampling then
        CascadeShadowsSetShadowSampleType(o.sampling)
    else
        Alt('CascadeShadowsClearShadowSampleType', 0x27CB772218215325)
    end
    CascadeShadowsEnableEntityTracker(o.near == true)
    if o.shadows then CascadeShadowsSetCascadeBoundsScale(o.shadows + 0.0) end
    DisableVehicleDistantlights(o.lights == false)
    SetReducePedModelBudget(o.models == false)
    SetReduceVehicleModelBudget(o.models == false)
end

GAME.GetFrameCount = function()
    return GetFrameCount()
end

GAME.GetScreenSize = function()
    local w, h = GetActiveScreenResolution()
    return { w = w, h = h }
end

GAME.FadeOut = function(ms, wait)
    Dark = Caller()
    DoScreenFadeOut(ms or 500)
    if wait then Await(IsScreenFadedOut, (ms or 500) + 5000) end
end

GAME.FadeIn = function(ms, wait)
    Dark = nil
    DoScreenFadeIn(ms or 500)
    if wait then Await(IsScreenFadedIn, (ms or 500) + 5000) end
end

GAME.HideHudThisFrame = function()
    if Can('HideHudThisFrame', 'HideHudAndRadarThisFrame') then HideHudAndRadarThisFrame() end
end

GAME.PlayScreenEffect = function(name, duration, loop)
    AnimpostfxPlay(name, duration or 0, loop == true)
end

GAME.StopScreenEffect = function(name)
    if name then AnimpostfxStop(name) else AnimpostfxStopAll() end
end

GAME.SetTimecycle = function(name, strength)
    if not name then return ClearTimecycleModifier() end
    if not Can('SetTimecycle', 'SetTimecycleModifier') then return end

    SetTimecycleModifier(name)
    if strength then SetTimecycleModifierStrength(strength + 0.0) end
end

GAME.SetTimecycleStrength = function(strength)
    if Can('SetTimecycleStrength', 'SetTimecycleModifierStrength') then SetTimecycleModifierStrength(strength + 0.0) end
end

GAME.LoadScaleform = function(name, timeout)
    if not Can('LoadScaleform', 'RequestScaleformMovie') then return nil end

    local handle = RequestScaleformMovie(name)
    if not handle or handle == 0 then return nil end
    if not Await(function() return HasScaleformMovieLoaded(handle) end, timeout or 5000) then return nil end

    return handle
end

GAME.DrawScaleform = function(handle)
    if handle and Can('DrawScaleform', 'DrawScaleformMovieFullscreen') then DrawScaleformMovieFullscreen(handle, 255, 255, 255, 255, 0) end
end

GAME.ReleaseScaleform = function(handle)
    if handle and Can('ReleaseScaleform', 'SetScaleformMovieAsNoLongerNeeded') then SetScaleformMovieAsNoLongerNeeded(handle) end
end

GAME.SetWaypoint = function(coords)
    if not coords then return SetWaypointOff() end
    if Can('SetWaypoint', 'SetNewWaypoint') then SetNewWaypoint(coords.x + 0.0, coords.y + 0.0) end
end

GAME.GetWaypoint = function()
    if AmericasM then
        if not IsWaypointActive() then return nil end

        return Alt('GetWaypointCoords', 0x3C0878C4D64CF2F8, Citizen.ResultAsVector())
    end

    local blip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(blip) then return nil end

    return GetBlipInfoIdCoord(blip)
end

GAME.SetBlip = function(blip, opts)
    if opts.sprite then SetBlipSprite(blip, opts.sprite) end
    if opts.display then SetBlipDisplay(blip, opts.display) end
    if opts.scale then SetBlipScale(blip, opts.scale + 0.0) end
    if opts.colour then SetBlipColour(blip, opts.colour) end
    if opts.shortRange ~= nil then SetBlipAsShortRange(blip, opts.shortRange) end
    if opts.alpha then SetBlipAlpha(blip, opts.alpha) end
    if opts.flash ~= nil and Can('SetBlip', 'SetBlipFlashes') then SetBlipFlashes(blip, opts.flash) end
    if opts.route ~= nil then SetBlipRoute(blip, opts.route) end
    if opts.routeColour then SetBlipRouteColour(blip, opts.routeColour) end
    if opts.label then
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(opts.label)
        EndTextCommandSetBlipName(blip)
    end
end

GAME.AddBlip = function(target, opts)
    opts = opts or {}
    local blip
    if type(target) == 'number' then
        blip = AddBlipForEntity(target)
    elseif opts.radius then
        blip = AddBlipForRadius(target.x, target.y, target.z, opts.radius + 0.0)
    else
        blip = AddBlipForCoord(target.x, target.y, target.z)
    end
    if not blip or blip == 0 then return nil end

    GAME.SetBlip(blip, opts)

    return Track('blip', blip, opts)
end

GAME.RemoveBlip = function(blip)
    if not blip then return end

    Owner.blip[blip] = nil
    if DoesBlipExist(blip) then RemoveBlip(blip) end
end

GAME.GetBlips = function(sprite)
    local list = {}
    if not Can('GetBlips', 'GetFirstBlipInfoId') then return list end

    local blip = GetFirstBlipInfoId(sprite)
    while DoesBlipExist(blip) do
        list[#list + 1] = blip
        blip = GetNextBlipInfoId(sprite)
    end

    return list
end

GAME.GetBlipCoords = function(blip)
    if not Can('GetBlipCoords', 'GetBlipInfoIdCoord') then return nil end

    return GetBlipInfoIdCoord(blip)
end

GAME.GetStreetName = function(coords)
    local street, crossing = GetStreetNameAtCoord(coords.x, coords.y, coords.z)
    local name = GetStreetNameFromHashKey(street)

    return name, crossing and crossing ~= 0 and GetStreetNameFromHashKey(crossing) or nil
end

GAME.GetZoneName = function(coords)
    if not Can('GetZoneName', 'GetNameOfZone') then return nil end

    return GetNameOfZone(coords.x, coords.y, coords.z)
end

GAME.PlaySound = function(name, set, opts)
    opts = opts or {}

    if opts.coords then
        if Can('PlaySound', 'PlaySoundFromCoord') then PlaySoundFromCoord(-1, name, opts.coords.x, opts.coords.y, opts.coords.z, set, false, (opts.range or 0) + 0.0, false) end
    elseif opts.entity then
        PlaySoundFromEntity(-1, name, opts.entity, set, opts.network == true, 0)
    elseif Can('PlaySound', 'PlaySoundFrontend') then
        PlaySoundFrontend(-1, name, set, opts.flag ~= false)
    end
end

GAME.DisableControls = function(controls, group)
    if controls == 'all' then return DisableAllControlActions(group or 0) end

    for _, control in ipairs(controls) do DisableControlAction(group or 0, control, true) end
end

-- the game names letters and F keys itself (t_E) and gives the rest as a number
local Buttons = {
    b_100 = 't_LMB', b_101 = 't_RMB', b_102 = 't_MMB', b_194 = 't_↑', b_195 = 't_↓', b_196 = 't_←', b_197 = 't_→',
    b_1000 = 't_Shift', b_1001 = 't_Shift', b_1002 = 't_Tab', b_1003 = 't_Enter', b_1004 = 't_Backspace', b_1008 = 't_Home', b_1009 = 't_PgUp',
    b_1010 = 't_PgDn', b_1012 = 't_Caps', b_1013 = 't_Ctrl', b_1014 = 't_Ctrl', b_1015 = 't_Alt', b_2000 = 't_Space',
}

GAME.GetControlLabel = function(control, group)
    if not Can('GetControlLabel', 'GetControlInstructionalButton') then return nil end

    local label = GetControlInstructionalButton(group or 0, control, true)

    return Buttons[label] or label
end

GAME.SetClock = function(hour, minute, second)
    if AmericasM then
        if hour then Alt('SetClockTime', 0x04D21127C5AD3A60, hour, minute or 0, second or 0, false) end
        return
    end

    if hour then NetworkOverrideClockTime(hour, minute or 0, second or 0) else NetworkClearClockTimeOverride() end
end

GAME.Raycast = function(from, to, flags, ignore, radius, waitMs, options)
    if not Can('Raycast', 'GetShapeTestResult') then return false end

    local handle
    if radius then
        handle = StartShapeTestCapsule(from.x, from.y, from.z, to.x, to.y, to.z, radius + 0.0, flags or -1, ignore or 0, options or 7)
    elseif waitMs then
        handle = StartShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags or -1, ignore or 0, options or 7)
    else
        handle = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, flags or -1, ignore or 0, options or 7)
    end
    local status, hit, coords, normal, entity = GetShapeTestResult(handle)
    if waitMs then
        local started = GetGameTimer()
        while status == 1 and GetGameTimer() - started < waitMs do
            Wait(0)
            status, hit, coords, normal, entity = GetShapeTestResult(handle)
        end
    end

    return hit == true or hit == 1, coords, normal, entity
end

GAME.DrawLine = function(from, to, r, g, b, a)
    if Can('DrawLine', 'DrawLine') then DrawLine(from.x, from.y, from.z, to.x, to.y, to.z, r or 255, g or 255, b or 255, a or 255) end
end

GAME.GiveWeapon = function(ped, weapon)
    if not Can('GiveWeapon', 'GiveWeaponToPed') then return end
    if not weapon then return RemoveAllPedWeapons(ped, true) end

    local hash = Hash(weapon)
    GiveWeaponToPed(ped, hash, 250, false, true)
    SetCurrentPedWeapon(ped, hash, true)
end

GAME.SeatPed = function(ped, vehicle, seat)
    if Can('SeatPed', 'SetPedIntoVehicle') then SetPedIntoVehicle(ped, vehicle, seat or -1) end
end

GAME.SetVehicleLook = function(vehicle, look)
    if not Can('SetVehicleLook', 'SetVehicleColours') then return end

    local c, a, b = look.colors, look.rgb, look.rgb2
    if c then SetVehicleColours(vehicle, c[1], c[2]) end
    if a then SetVehicleCustomPrimaryColour(vehicle, a[1], a[2], a[3]) end
    if b then SetVehicleCustomSecondaryColour(vehicle, b[1], b[2], b[3]) end
    if look.plate then SetVehicleNumberPlateText(vehicle, look.plate) end
end

GAME.SpinWheels = function(vehicle, speed)
    if not Can('SpinWheels', 'SetVehicleWheelRotationSpeed') then return end

    -- 0.33 m is the usual wheel radius, forward motion is negative in the game
    for i = 0, GetVehicleNumberOfWheels(vehicle) - 1 do SetVehicleWheelRotationSpeed(vehicle, i, -speed / 0.33) end
end

GAME.SetAnimSpeed = function(ped, dict, name, rate)
    if Can('SetAnimSpeed', 'SetEntityAnimSpeed') then SetEntityAnimSpeed(ped, dict, name, rate + 0.0) end
end

GAME.ShootBetween = function(from, to, weapon, shooter)
    if not Can('ShootBetween', 'ShootSingleBulletBetweenCoords') then return false end

    local hash = Hash(weapon)
    if GetWeaponDamageType(hash) ~= 3 then return false end
    if not HasWeaponAssetLoaded(hash) then
        RequestWeaponAsset(hash, 31, 0)
        if not Await(function() return HasWeaponAssetLoaded(hash) end, 500) then return false end
    end
    ShootSingleBulletBetweenCoords(from.x, from.y, from.z, to.x, to.y, to.z, 0, true, hash, shooter or 0, true, false, -1.0)

    return true
end

GAME.PlayParticle = function(coords, asset, name, scale)
    if not Can('PlayParticle', 'StartParticleFxNonLoopedAtCoord') then return false end

    if not HasNamedPtfxAssetLoaded(asset) then
        RequestNamedPtfxAsset(asset)
        if not Await(function() return HasNamedPtfxAssetLoaded(asset) end, 1000) then return false end
    end
    UseParticleFxAsset(asset)

    return StartParticleFxNonLoopedAtCoord(name, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, (scale or 1.0) + 0.0, false, false, false) and true or false
end

local FreeSpeed = { [14] = true, [15] = true, [16] = true, [21] = true }

GAME.SetVehicleSpeedLimit = function(vehicle, kmh)
    if not DoesEntityExist(vehicle) or FreeSpeed[GetVehicleClass(vehicle)] or not Can('SetVehicleSpeedLimit', 'SetVehicleMaxSpeed') then return false end
    SetVehicleMaxSpeed(vehicle, (tonumber(kmh) or 0) / 3.6)
    return true
end

AddEventHandler('onResourceStop', function(resource)
    for entity, owner in pairs(Owner.entity) do
        if owner == resource then
            Owner.entity[entity] = nil
            if DoesEntityExist(entity) then
                SetEntityAsMissionEntity(entity, true, true)
                DeleteEntity(entity)
            end
        end
    end
    for blip, owner in pairs(Owner.blip) do
        if owner == resource then
            Owner.blip[blip] = nil
            if DoesBlipExist(blip) then RemoveBlip(blip) end
        end
    end
    for cam, owner in pairs(Owner.cam) do
        if owner == resource then
            Owner.cam[cam] = nil
            if DoesCamExist(cam) then DestroyCam(cam, false) end
        end
    end
    if Rendering[resource] then
        Rendering[resource] = nil
        RenderScriptCams(false, false, 0, true, true)
    end
    if Dark == resource then
        Dark = nil
        DoScreenFadeIn(0)
    end
    if Shaking == resource then
        Shaking = nil
        StopGameplayCamShaking(true)
    end
end)

if Shared then
    FN_BRIDGE.GameProviders.gta5 = GAME
elseif FN_BRIDGE and FN_BRIDGE.gameName == 'gta5' then
    FN_BRIDGE.GAME = GAME
end
