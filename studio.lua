-- Photo studio shared by the fn_* scripts, loaded as a shared script next to callback.lua.
FN_STUDIO = {}

local PART = 12000

if IsDuplicityVersion() then
    local MAX, IDLE = 400000, 900
    local open = {}

    local function whole(v, top)
        v = type(v) == 'number' and math.tointeger(v)
        return v and v >= 1 and v <= top and v or nil
    end

    -- o.may(src): still allowed? o.allow(name): expected picture? o.save(name, base64): address or true once it is kept.
    function FN_STUDIO.Open(src, o)
        local token = ('%x%x'):format(math.random(0, 0x7fffffff), math.random(0, 0x7fffffff))
        open[src] = { token = token, at = os.time(), saved = 0, may = o.may, allow = o.allow, save = o.save }
        return token
    end

    function FN_STUDIO.Part(src, token, name, i, n, part)
        local s = open[src]
        if not s or s.token ~= token or os.time() - s.at > IDLE or not s.may(src) then return { ok = false, err = 'denied' } end
        n = whole(n, MAX // PART + 1)
        i = n and whole(i, n)
        if not i or type(name) ~= 'string' or type(part) ~= 'string' or #part > PART or part:find('[^%w%+/=]') or not s.allow(name) then
            return { ok = false, err = 'bad' }
        end
        s.at = os.time()
        if i == 1 then s.picture = { name = name, n = n } end
        local p = s.picture
        if not p or p.name ~= name or p.n ~= n or #p ~= i - 1 then return { ok = false, err = 'bad' } end
        p[i] = part
        if i < n then return { ok = true } end

        s.picture = nil
        local b64 = table.concat(p)
        if b64:sub(1, 5) ~= 'UklGR' or b64:sub(13, 16) ~= 'RUJQ' then return { ok = false, err = 'image' } end
        local url = s.save(name, b64)
        if not url then return { ok = false, err = 'upload' } end
        s.saved = s.saved + 1
        return { ok = true, url = url }
    end

    function FN_STUDIO.Close(src, token)
        local s = open[src]
        if not s or s.token ~= token then return end
        open[src] = nil
        return s.saved
    end

    AddEventHandler('playerDropped', function() open[source] = nil end)
    return
end

local SCREENS = { a = { 0, 255, 0 }, b = { 255, 0, 255 } }
local on, cam, backdrop, waiting, before = false, nil, nil, nil, nil

FN_STUDIO.BASE = vector3(-2600.0, -3200.0, 240.0)

local function poly(a, b, c, rgb)
    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, rgb[1], rgb[2], rgb[3], 255)
    DrawPoly(a.x, a.y, a.z, c.x, c.y, c.z, b.x, b.y, b.z, rgb[1], rgb[2], rgb[3], 255)
end

local function draw()
    while on do
        FN_BRIDGE.GAME.HideHudThisFrame()
        local b = backdrop
        if b then
            local rgb = SCREENS[b.screen]
            poly(b.wall[1], b.wall[2], b.wall[3], rgb)
            poly(b.wall[1], b.wall[3], b.wall[4], rgb)
            poly(b.floor[1], b.floor[2], b.floor[3], rgb)
            poly(b.floor[1], b.floor[3], b.floor[4], rgb)
        end
        Wait(0)
    end
end

local function behind(centre, eye, size)
    local dir = centre - eye
    local flat = #vector3(dir.x, dir.y, 0.0)
    local fwd = vector3(dir.x / flat, dir.y / flat, 0.0)
    local right = vector3(fwd.y, -fwd.x, 0.0)
    local back = centre + fwd * (size * 1.6)
    local half = size * 12.0
    local up, low = vector3(0.0, 0.0, half), vector3(0.0, 0.0, size * 3.0)
    local z = centre.z - size * 1.2
    return {
        wall = { back - right * half - low, back + right * half - low, back + right * half + up, back - right * half + up },
        floor = {
            vector3(eye.x - right.x * half, eye.y - right.y * half, z), vector3(eye.x + right.x * half, eye.y + right.y * half, z),
            vector3(back.x + right.x * half, back.y + right.y * half, z), vector3(back.x - right.x * half, back.y - right.y * half, z),
        },
    }
end

local function grab(o, phase)
    local p = promise.new()
    waiting = { phase = phase, name = o.name, p = p }
    SendNUIMessage({ type = 'fn:studio', phase = phase, name = o.name, size = o.px, bare = o.bare, minus = o.minus })
    SetTimeout(8000, function() if waiting and waiting.p == p then p:resolve({ ok = false, err = 'timeout' }) end end)
    local r = Citizen.Await(p)
    waiting = nil
    return r
end

RegisterNUICallback('fn_studio', function(d, cb)
    cb({})
    if waiting and type(d) == 'table' and d.phase == waiting.phase and d.name == waiting.name then waiting.p:resolve(d) end
end)

function FN_STUDIO.Start()
    if on then return false end
    on = true
    local GAME, ped = FN_BRIDGE.GAME, PlayerPedId()
    before = {
        frozen = IsEntityPositionFrozen(ped) and true or false, visible = IsEntityVisible(ped) and true or false,
        invincible = GetPlayerInvincible_2(PlayerId()) and true or false,
    }
    FreezeEntityPosition(ped, true)
    SetEntityVisible(ped, false, false)
    SetEntityInvincible(ped, true)
    GAME.SetFocus(FN_STUDIO.BASE)
    SetWeatherTypeNowPersist('EXTRASUNNY')
    SetWind(0.0)
    GAME.SetClock(13, 0, 0)
    cam = GAME.CreateCamera({ active = true })
    GAME.RenderCameras(true)
    CreateThread(draw)
    return true
end

-- o: name, centre, eye, size (radius of the item in metres), fov, px (side of the picture), settle (ms before the first shot),
-- bare (only remember this shot), minus (leave out what the bare shot already shows). Returns the picture, the error, cut by the edge.
function FN_STUDIO.Shoot(o)
    if not on then return nil, 'stopped' end
    FN_BRIDGE.GAME.SetCamera(cam, { coords = o.eye, pointAt = o.centre, fov = o.fov or 30.0 })
    SetCamNearClip(cam, 0.01)
    backdrop = behind(o.centre, o.eye, o.size)
    backdrop.screen = 'a'
    Wait(o.settle or 700)
    local r = grab(o, 'a')
    if not on then return nil, 'stopped' end
    if r.ok then
        backdrop.screen = 'b'
        Wait(o.settle and math.min(o.settle, 250) or 250)
        r = grab(o, 'b')
    end
    backdrop = nil
    return r.ok and r.image or nil, r.err, r.cut
end

function FN_STUDIO.Upload(send, name, b64)
    local n = math.ceil(#b64 / PART)
    for i = 1, n do
        local r
        repeat
            r = send(name, i, n, b64:sub((i - 1) * PART + 1, i * PART))
            local busy = r and r.err == 'busy'
            if busy then Wait(50) end
        until not busy
        if not r or not r.ok then return false, r and r.err or 'server' end
    end
    return true
end

function FN_STUDIO.Stop()
    if not on then return end
    on, backdrop = false, nil
    local GAME, ped = FN_BRIDGE.GAME, PlayerPedId()
    GAME.RenderCameras(false)
    GAME.DestroyCamera(cam)
    cam = nil
    GAME.SetFocus()
    ClearWeatherTypePersist()
    SetWind(-1.0)
    GAME.SetClock()
    SetEntityVisible(ped, before.visible, false)
    SetEntityInvincible(ped, before.invincible)
    FreezeEntityPosition(ped, before.frozen)
end

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then FN_STUDIO.Stop() end
end)
