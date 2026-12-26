--!strict
-- The Neon Palm Awards, the evening itself (Leonida Films, by kziox): the foyer of the Galina Opera House, the guests, the
-- cameras and the graphics. Who wins is settled long before (lib/kz_awards.luau); this only opens the envelopes.
local M = {}
local DIR = "leonida_awards/"
local Draw: any = require("ui_kit_draw")
local Art = require("kz_awardart")
local Pic: any = require("kz_pic")
local Lines = require("kz_awardlines")
local Wardrobe = require("kz_wardrobe")
M.late = Wardrobe.late -- every tick, also between the shows
local X0, Y0, Z = -491.7, 700.7, 3.1 -- the spots below are metres from the front door; Z is a person on the lower floor
M.PLACE = { x = X0 - 7.3, y = Y0 - 19.5, z = Z, name = "Оперный театр Галины" }
-- The foyer becomes a theatre for the evening: a red curtain and a stage in front of the glass doors, rows of seats with an
-- aisle, and black drapes behind the last row. The stage looks north; the hall looks south.
local STAGE = { -5.0, -20.25 }
local SIDE = { -1.0, 0.0 } -- to the right, seen from the hall
local FRONT = { 0.0, 1.0 } -- towards the hall
local TURN = 0.0
local function spot(side: number, front: number): { number } return { STAGE[1] + SIDE[1] * side + FRONT[1] * front, STAGE[2] + SIDE[2] * side + FRONT[2] * front } end
local HOST = spot(1.95, -0.4)
local MIC_AT = spot(0, 0.5)
local HOST_MODEL, HOST_LOOK = "0x37E46824DE0001A9", 0x67FB0A96 -- a gentleman in a dark suit
-- The studios' owners: front row, best clothes. They fetch the prize for their studio.
local OWNERS = {
    ["Neon Keys Media"] = { name = "Gloria Vance", woman = true, model = "0x05FE32FB3876D61D", outfit = 0x8273B353, face = "o1.png" },
    ["Sunset Strip Studios"] = { name = "Sterling Wolfe", woman = false, model = "0x37E46824DE0001A9", outfit = 0xA47605D3, face = "o2.png" },
    ["Velvet Palm Pictures"] = { name = "Margaux Delacroix", woman = true, model = "0x6DE15B100C56BF74", outfit = 0xBFBDBC96, face = "o3.png" },
    ["Starlight Features"] = { name = "Vivian Ashcroft", woman = true, model = "0x9E64B8BEF9416991", outfit = 0x4A2A516D, face = "o4.png" },
    ["Golden Coast Premium"] = { name = "Augustus Crane", woman = false, model = "0x37E46824DE0001A9", outfit = 0xC6E0CD20, face = "o5.png" },
} :: { [string]: any }
local OWNER_SEATS = { { -6.7, -18.1 }, { -2.5, -18.1 }, { -7.5, -18.1 }, { -1.7, -18.1 }, { -8.3, -18.1 } }
local CHEER = 0x739EC644 -- stand_cheer
local MIC = "0x1F9585727E69B211" -- prop_am_microphone_stand_01a
local SIT = 0xCE2530B4 -- sit_chair
local SIT_M, SIT_W = "ambient@scenarios@sit@chair@male_a@average@base", "ambient@scenarios@sit@chair@female_a@average@base"
local SEATS = {} :: { { number } }
local YOU = { -4.1, -18.1 } -- front row, on the aisle
local CHAIRS = {} :: { { number } }
for _, y in { -18.1, -16.95, -15.8 } do for _, x in { -5.9, -4.1, -6.7, -3.3, -7.5, -2.5, -8.3, -1.7, -9.1, -0.9 } do
    table.insert(CHAIRS, { x, y })
    local taken = x == YOU[1] and y == YOU[2]
    for _, o in OWNER_SEATS do if o[1] == x and o[2] == y then taken = true end end
    if not taken then table.insert(SEATS, { x, y }) end
end end
-- everything that's brought in: model, x, y, height above the floor, turn, no bumping into it
local SPEAKER = "0x96F863459555C665"
local CHAIR, RED, BLACK = "0x4FBB13A713CD10B7", "0xDE24C203325FC3CA", "0xCDFE3E2D16DF44C1"
local THINGS = {} :: { any }
local function thing(m: string, x: number, y: number, z: number, h: number, soft: boolean?) table.insert(THINGS, { m = m, x = x, y = y, z = z, h = h, soft = soft == true }) end
thing(MIC, MIC_AT[1], MIC_AT[2], 0, 0)
for i = 0, 6 do for k = 0, 2 do thing(RED, -10.4 + i * 1.8, -21.28 + k * 0.2 - (i % 2) * 0.07, k * 1.8, 0, true) end end
for _, c in CHAIRS do thing(CHAIR, c[1], c[2], 0, 0, true) end
do local l = spot(1.95, 0.15) thing("0x9A2ACC32971C91D4", l[1], l[2], 0, math.pi, true) end -- lectern
do local l = spot(-1.7, 0) thing("0x272AC76A5B923176", l[1], l[2], 0, math.pi, true) end -- the big trophy
for _, x in { 4.3, -4.3 } do local l = spot(x, 0) thing("0x96F863459555C665", l[1], l[2], 0, math.pi, true) end -- speakers
for i = 0, 7 do for k = 0, 1 do thing(BLACK, -9.76 + i * 1.36, -14.5 - k * 0.12, k * 2.4, math.pi, true) end end
for i = 0, 3 do for k = 0, 1 do thing(BLACK, 0.25 - k * 0.12, -15.3 - i * 1.36, k * 2.4, math.pi / 2, true) thing(BLACK, -9.6 + k * 0.12, -15.3 - i * 1.36, k * 2.4, -math.pi / 2, true) end end -- the sides
local BOOMBOX, STEREO = "0xFA161DCB900A9258", "0xD6E689D51EF2AA32"
local TASTE: { [number]: number } = {} -- what suits the evening: the kind a club plays first
for _, g in { "Club_Dance", "Club_Edm", "Club_House", "Club_Pop", "Club_Techno", "Dance" } do TASTE[vise.joaat("Radio_Genre_" .. g)] = 3 end
for _, g in { "Latin_Dance", "Latin_Pop", "Latin_Hip_Hop", "Pop", "Pop_Rnb", "Synth_Pop", "Hip_Hop", "Modern_Hip_Hop", "Classic_Hip_Hop", "Funk", "African_Dance", "Rhythm_And_Blues" } do TASTE[vise.joaat("Radio_Genre_" .. g)] = 2 end
for _, g in { "Soul", "Motown", "Latin", "Reggae", "Reggae_Modern", "Jazz", "Smooth_Jazz", "Rock", "Modern_Rock", "Classic_Rock", "African_Pop" } do TASTE[vise.joaat("Radio_Genre_" .. g)] = 1 end
for _, g in { "Talk_Radio", "Off", "Unspecified", "Meditation" } do TASTE[vise.joaat("Radio_Genre_" .. g)] = 0 end -- anything else is music, and better than none
TASTE[0] = 0
-- The big screen over the stage: a flat TV of the game, four times its size, with a picture of our own on it.
local TV, TV_SIZE = "0xD7D2BDD6378113FE", 4.0
table.insert(THINGS, { m = TV, x = -5, y = -20.98, z = 3.42, h = math.pi, soft = true, scale = TV_SIZE })
local BOARD = 1024 -- a square picture: the TV shows its lower 9/16
local board_id: number? = nil -- the game has only a few of these: taken for the show, given back after it
local SWEEP = { TV, BOOMBOX, STEREO, MIC, CHAIR, RED, BLACK, "0x9A2ACC32971C91D4", "0x272AC76A5B923176", "0x96F863459555C665" }
export type Ctx = { call: any, H: any, ND: any, log: (string) -> (), models: { any }, names: { string }, me: number, hold: (string, boolean) -> (), music: number? }
local function off(x: number, y: number): (number, number) return X0 + x, Y0 + y end

-- takes away every piece of the set near the stage, also what an earlier evening may have left
function M.sweep(call: any, most: number): number
    local n = 0
    for _, m in SWEEP do
        local last = ""
        for _ = 1, most do
            local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", X0 - 5, Y0 - 18, Z, 14.0, m, 0, false)
            if not ok or type(h) ~= "string" or not vise.native.handle_valid(h) or h == last then break end
            last = h
            call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
            n += 1
        end
    end
    return n
end

-- the script goes: give the screen's picture back, there are only a few of them
function M.unload(call: any)
    if board_id ~= nil then call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", board_id) board_id = nil end
    BOARD = 1024
end

function M.new(ctx: Ctx, cats: { any }, noms: any, done: (boolean) -> ())
    local call, H = ctx.call, ctx.H
    do -- the owners join the people of the evening (from 101 on), and stand for their studios
        local models, names, copy = table.clone(ctx.models), table.clone(ctx.names), table.clone(noms)
        local order = {}
        for name in OWNERS do table.insert(order, name) end
        table.sort(order)
        local num = {}
        for k, name in order do num[name] = 100 + k models[100 + k] = OWNERS[name] names[100 + k] = OWNERS[name].name .. ", " .. name end
        if copy.studio ~= nil then
            local l = {}
            for i, n in copy.studio do l[i] = table.clone(n) if num[n.name] ~= nil then l[i].who = { num[n.name] } end end
            copy.studio = l
        end
        ctx, noms = table.clone(ctx) :: any, copy
        ctx.models, ctx.names = models, names
    end
    local THINGS_NOW = {} :: { any }
    for _, o in THINGS do table.insert(THINGS_NOW, { m = o.m, x = o.x, y = o.y, z = o.z, turn = o.h, soft = o.soft, scale = o.scale }) end
    local cast = ctx.ND.Director.new({ auto_cleanup_on_unload = true, default_cleanup_mode = "delete", prune_dead_on_tick = false })
    local S = {} :: any
    local peds: { [any]: string } = {}
    local seat: { [number]: { number } } = {}
    local t, total, stage_, over = 0.0, 0.0, "arrive", false
    local ci, sent, wanted = 0, 0, {} :: { any }
    local cam: any = nil
    local shot = { 0, 0, 0, 0, 0, 0, 50, 0, 0, 0 } :: { number }
    local shot_t = 0.0
    local draw: any = nil -- what is on the screen
    local bits: { { number } } = {}
    local sounds: { number } = {}

    local function sound(file: string, volume: number)
        local me = H.player_ped()
        local ok, x, y, z = false, 0, 0, 0
        if me ~= nil then ok, x, y, z = H.entity_coords(me) end
        if not ok or vise.audio == nil then return end
        pcall(vise.audio.listener, x, y, z, 0)
        local okp, id = pcall(vise.audio.play_at, DIR .. file, x, y, z, { volume = volume, near = 60, far = 120 })
        if okp and type(id) == "number" then table.insert(sounds, id) if #sounds > 12 then table.remove(sounds, 1) end end
    end
    -- ---------- camera ----------
    local function aim()
        local k = shot_t
        local x, y, z = shot[1] + shot[8] * k, shot[2] + shot[9] * k, shot[3] + shot[10] * k
        local dx, dy, dz = shot[4] - x, shot[5] - y, shot[6] - z
        local pitch, yaw = math.atan2(dz, math.sqrt(dx * dx + dy * dy)), math.atan2(-dx, dy)
        if cam == nil then
            local ok, c = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), x, y, z, pitch, 0, yaw, shot[7], true, 2)
            if not ok then return end
            cam = c
            call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
            call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        else
            call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, x, y, z, true)
            call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam, pitch, 0, yaw, 2, true)
        end
    end
    -- from, to, lens, and the drift of the camera in metres a second
    local function cut(x: number, y: number, z: number, tx: number, ty: number, tz: number, fov: number, vx: number?, vy: number?, vz: number?)
        shot = { X0 + x, Y0 + y, z, X0 + tx, Y0 + ty, tz, fov, vx or 0, vy or 0, vz or 0 }
        shot_t = 0
        aim()
        call("CAMERA::SET_CAM_FOV", "i32,f32->", cam, fov)
    end
    local hall = false -- the camera looks at the seats
    local function wide() cut(-5.0, -15.1, 3.95, -5.0, -21.0, 4.55, 54, 0, -0.07, 0) hall = false end
    -- the camera in front of the stage: how far away, how wide, how far to the side it aims
    local function front(away: number, fov: number, side: number, low: number?)
        local c, a = spot(side * 0.35, away), spot(side, 0)
        cut(c[1], c[2], low or 4.5, a[1], a[2], 3.5, fov, -FRONT[1] * 0.09, -FRONT[2] * 0.09)
        hall = false
    end
    local function at_host() front(3.6, 46, 1.35) end
    local function crowd(k: number)
        if k % 3 == 1 then cut(-5.0, -20.7, 4.7, -5.0, -16.4, 2.75, 66, 0.12, 0, 0)
        elseif k % 3 == 2 then cut(-9.1, -19.9, 4.1, -4.4, -16.8, 2.8, 62, 0.15, 0, 0)
        else cut(-0.6, -19.9, 4.1, -5.6, -16.8, 2.8, 62, -0.15, 0, 0) end
        hall = true
    end
    -- somebody in the hall; to the side when the screen needs room
    local function face(p: { number }, aside: number?, up: boolean?)
        local d = if p[2] > -17.5 then 0.95 else 2.0 -- between the rows
        local k, z = (aside or 0) * (if d < 1 then 0.75 else 1), if up then 3.62 else 3.24
        local y = p[2] - (if up then 0.55 else 0)
        cut(p[1] + 0.12, y - d, z + 0.14, p[1] + k, y, z, if d < 1 then 66 else 48, 0, 0.03)
        hall = true
    end
    local function facing(_: { number }): number return math.pi end
    local function at_stage(two: boolean) front(if two then 3.6 else 3.3, if two then 50 else 47, if two then 0.6 else 0.25) end
    local function camera_off()
        if cam ~= nil then
            pcall(vise.native.call, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
            pcall(vise.native.call, "CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false)
            cam = nil
        end
    end
    -- ---------- people ----------
    local function stand(p: string) call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, false, false) call("TASK::TASK_STAND_STILL", "h,i32->", p, -1) end
    -- what a winner does up there, or somebody at the party
    local function react(p: string?, what: any, h: number?)
        if p == nil then return end
        local l = if type(what) == "table" then what else Lines.DO[what]
        if l == nil then return end
        if S.legs ~= nil then S.legs(p, false) end
        ctx.hold(p, false)
        call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", p, l[math.random(#l)], -1, false, 0, h or TURN, false)
    end
    local told: { [string]: boolean } = {}
    local function put(p: string, q: { number }, h: number) local x, y = off(q[1], q[2]) H.teleport_entity(p, x, y, Z, h) end
    local sitting: { [any]: number } = {} -- who should be in a chair, and when to look again
    -- In the chair with the sitting animation itself, held in place: the game's own "sit" job left half of them standing.
    local sitting: { [any]: number } = {} -- who should be in a chair, and when to look again
    local anim: any = (vise :: any).anim
    -- The feet of somebody seated are lower than the floor here; the game would push them up from the chair for it.
    local loose: { [string]: boolean } = {}
    local function legs(p: string, seated: boolean)
        if (loose[p] == true) == seated then return end
        loose[p] = if seated then true else nil
        call("PED::SET_PED_LEG_IK_MODE", "h,i32->", p, if seated then 0 else 2)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", p, not seated, not seated)
    end
    S.legs = legs
    local function sit(p: string, q: { number }, woman: boolean)
        local x, y = off(q[1], q[2] - 0.04)
        ctx.hold(p, true)
        legs(p, true)
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
        H.teleport_entity(p, x, y, Z - 0.45, math.pi)
        if type(anim) == "table" and anim.play ~= nil then
            local ok, res = pcall(anim.play, p, if woman then SIT_W else SIT_M, "base", { loop = true, blend_in = 0, blend_out = 0.1, start_phase = math.random(), block_ik = true, ik_flags = 1 })
            if S.sat == nil then S.sat = true ctx.log("премия: садятся: " .. (if ok and type(res) == "table" then tostring(res.status) else tostring(res))) end
        else
            ctx.hold(p, false)
            call("TASK::TASK_START_SCENARIO_AT_POSITION", "h,u32,v3,f32,i32,b,b,i32,f32,b->", p, SIT, x, y, Z - 0.45, math.pi, -1, true, true, 0, -1.0, false)
        end
    end
    local function is_woman(k: any): boolean
        if k == ctx.me then return ctx.me == 16 end
        return ctx.models[k] ~= nil and ctx.models[k].woman == true
    end
    local me_sits, me_at = false, 0.0
    local function still(p: string, k: any): boolean
        if type(anim) ~= "table" or anim.is_playing == nil then return true end
        local ok, v = pcall(anim.is_playing, p, if is_woman(k) then SIT_W else SIT_M, "base")
        return not ok or v == true
    end
    local function sit_me() if not me_sits then me_sits, me_at = true, 0 end end
    local function tick_seats()
        for k, at in sitting do
            local p, q = peds[k], seat[k]
            if total >= at and p ~= nil and q ~= nil and vise.native.handle_valid(p) then
                local okz, _, _, z = H.entity_coords(p)
                if not still(p, k) then sit(p, q, is_woman(k)) S.again = (S.again or 0) + 1
                elseif okz and math.abs(z - (Z - 0.45)) > 0.05 then -- pushed up by the floor
                    local x, y = off(q[1], q[2] - 0.04)
                    if S.lift == nil then ctx.log(string.format("премия: %s сел(а) слишком высоко на %.2f", tostring(k), z - Z + 0.45)) end
                    S.lift = (S.lift or 0) + 1
                    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p, x, y, Z - 0.45, false, false, false, 0.0)
                end
                sitting[k] = total + 3
            end
        end
        local me = H.player_ped()
        if me_sits and me ~= nil and total >= me_at then
            if me_at == 0 or not still(me, ctx.me) then sit(me, YOU, is_woman(ctx.me)) end
            me_at = total + 3
        end
    end
    -- on their feet and cheering, or back in their seats
    local function cheer(who: { [any]: boolean }?, on: boolean)
        for k, p in peds do
            local q = seat[k]
            if q ~= nil and not (who ~= nil and who[k]) and vise.native.handle_valid(p) then
                local seated = sitting[k] ~= nil
                sitting[k] = if on then nil else total + 3
                if on then
                    legs(p, false)
                    ctx.hold(p, false)
                    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
                    put(p, { q[1], q[2] - 0.5 }, math.pi)
                    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", p, CHEER, -1, true, 0, math.pi, false)
                elseif not (seated and still(p, k)) then sit(p, q, is_woman(k)) end -- who sits already isn't disturbed
            end
        end
    end
    local function ped_of(i: number): string? return if i == ctx.me then H.player_ped() else peds[i] end
    local function seat_of(i: number): { number } return if i == ctx.me then YOU else seat[i] or YOU end
    local function walk(p: string, s: { number })
        local x, y = off(s[1], s[2])
        local b = buffer.create(80)
        buffer.writef32(b, 0, x) buffer.writef32(b, 4, y) buffer.writef32(b, 8, Z) buffer.writef32(b, 16, 1) buffer.writei32(b, 20, 15000) buffer.writef32(b, 32, 40000)
        local c = {}
        for i = 0, 9 do c[i + 1] = string.format("0x%08X%08X", buffer.readu32(b, i * 8 + 4), buffer.readu32(b, i * 8)) end
        call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, false, false)
        call("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", p, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
    end
    local function call_in(key: any, model: string, s: { number }, h: number, outfit: number?)
        local x, y = off(s[1], s[2])
        cast:spawn_async({ model = model, x = x, y = y, z = Z, heading = h, snap_ground = false, mission_entity = true, block_non_temp_events = true, behavior = "none", tag = "awards", timeout_ms = 9000 }, function(p: string?, err: string?)
            if p == nil then ctx.log("премия: гость не смог прийти: " .. tostring(err)) return end
            if over then pcall(cast.delete, cast, p) return end
            peds[key] = p
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
            call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", p, true)
            call("TASK::TASK_STAND_STILL", "h,i32->", p, -1)
            if outfit ~= nil then
                local ok, req = call("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", model, outfit)
                if ok and type(req) == "string" and req ~= string.rep("\0", 16) then table.insert(S.looks, { p = p, req = req, on = false }) end
            end
        end)
    end
    S.looks = {}
    local function tick_looks()
        for _, l in S.looks do
            if not l.on and vise.native.handle_valid(l.p) then
                local ok, ready = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", l.req)
                if ok and ready == true then l.on, l.at = true, total call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", l.p, l.req, false) end
            end
        end
    end
    -- evening wear: everybody has their own look first, then only the clothes change
    local closet = (ctx :: any).closet or Wardrobe.new(call, function(s: string) ctx.log("премия: " .. s) end)
    local dressed: { [any]: number } = {}
    if (ctx :: any).closet ~= nil then dressed.me = 0 end -- dressed on the red carpet already
    local function tick_closet(dt: number)
        for k, p in peds do
            if type(k) == "number" and k <= 100 and dressed[p] == nil then
                local ready = true
                for _, l in S.looks do if l.p == p and (not l.on or total - l.at < 0.8) then ready = false end end
                if ready then dressed[p] = total closet.dress(p, ctx.names[k]) end
            end
        end
        local me = H.player_ped()
        if me ~= nil and dressed.me == nil and total > 1 then dressed.me = total closet.dress(me, ctx.names[ctx.me], true) end
        closet.tick(dt)
    end
    for k, q in OWNER_SEATS do
        local m = ctx.models[100 + k]
        if m ~= nil then seat[100 + k] = q table.insert(wanted, { 100 + k, m.model, q, facing(q), m.outfit }) end
    end
    local front_row = #wanted
    local invited: { [number]: boolean }, room = {}, 14 -- a small show: the nominees, and a few more
    if (ctx :: any).small == true then for _, l in noms do for _, n in l do for _, i in n.who do invited[i] = true end end end end
    for i, m in ctx.models do
        local comes = true
        if (ctx :: any).small == true and not invited[i] then comes = #wanted - front_row < room end
        if comes and i <= 100 and i ~= ctx.me and m.model ~= nil then
            local s = SEATS[if i == 1 then #SEATS else #wanted - front_row + (if ctx.me == 1 then 1 else 0)] -- the big hat sits at the back
            if s ~= nil then seat[i] = s table.insert(wanted, { i, m.model, s, facing(s), m.outfit }) end
        end
    end
    table.insert(wanted, { "host", HOST_MODEL, HOST, TURN, HOST_LOOK })

    local set_ready, set_count, asked, swept = false, 0, 0, 0
    -- ---------- the music ----------
    -- The game's own radio. It picks a radio's station by the place it's switched on in, and in an opera house that's
    -- classical. So a few are switched on in the open, above the roof, and the one with the best station comes down.
    -- (Tuning one by hand does nothing, or brings the game down.)
    local radios: { any } = {}
    local music_step, music_at, music_tries = 0, 0.0, 0
    local function tick_music()
        if ctx.music == nil or ctx.music == 0 or music_step > 3 or total < 3 then return end
        if music_step == 0 then
            for k = 1, 8 do
                local x, y = off(-9 + k, -18)
                local r = { m = if k % 2 == 0 then BOOMBOX else STEREO, x = x, y = y, z = Z + 32 }
                table.insert(radios, r)
                call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", r.m, x, y, r.z, false)
            end
            music_step, music_at = 1, total
        elseif music_step == 1 then
            for _, r in radios do
                if r.h == nil then
                    local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", r.x, r.y, r.z - 2, 5.0, r.m, 0, false)
                    for _, o in radios do if o.h == h then ok = false end end
                    if ok and type(h) == "string" and vise.native.handle_valid(h) then
                        r.h = h
                        ctx.hold(h, true)
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, r.x, r.y, Z + 32, false, false, false, 0.0)
                        call("AUDIO::_TURN_ENTITY_RADIO_ON", "h,b->b", h, true)
                    end
                end
            end
            if total - music_at > 3 then music_step, music_at = 2, total end
        elseif total - music_at > 3 then
            music_at, music_tries = total, music_tries + 1
            local best, heard = nil :: any, ""
            for _, r in radios do
                if r.h ~= nil and vise.native.handle_valid(r.h) then
                    local _, g = call("AUDIO::_GET_ENTITY_RADIO_GENRE", "h->u32", r.h)
                    local _, st = call("AUDIO::_GET_ENTITY_RADIO_STATION", "h->u32", r.h)
                    r.st = if type(st) == "number" then st else 0
                    r.likes = if type(g) == "number" and r.st ~= 0 and r.st ~= 0xF60CF1EA then TASTE[g] or 1 else 0
                    heard ..= string.format(" %08x/%08x", r.st, if type(g) == "number" then g else 0)
                    if r.likes > 0 and (best == nil or r.likes > best.likes) then best = r end
                end
            end
            if (best == nil or best.likes < 2) and music_tries < 4 then return end -- they take a while to find their station
            music_step = 4
            local n = 0
            for _, r in radios do
                if r.h ~= nil and vise.native.handle_valid(r.h) then
                    if best ~= nil and r.st == best.st and n < 2 then -- under the floor: standing on it, it would change to classical again
                        n += 1
                        local x, y = off(-5, if n == 1 then -19.6 else -17.2)
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", r.h, x, y, Z - 1.5, false, false, false, 0.0)
                    else
                        call("AUDIO::_TURN_ENTITY_RADIO_OFF", "h,b->b", r.h, true)
                        call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(r.h))
                        r.h = nil
                    end
                end
            end
            ctx.log(string.format("awards: music: station %08x, taste %d, %d playing, heard%s", if best then best.st else 0, if best then best.likes else 0, n, heard))
        end
    end
    local function music_off()
        for _, r in radios do
            if r.h ~= nil and vise.native.handle_valid(r.h) then
                call("AUDIO::_TURN_ENTITY_RADIO_OFF", "h,b->b", r.h, true)
                call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(r.h))
            end
        end
        table.clear(radios)
    end

    -- ---------- the set ----------
    -- An object made exactly on the floor belongs to no room and stays invisible, so each is made a little higher and let down.
    local function tick_set()
        if set_ready or stage_ == "end" then return end
        if total <= 1.8 then swept += M.sweep(call, 6) end
        if total > 2 and asked < #THINGS_NOW then
            for _ = 1, 3 do
                asked += 1
                local o = THINGS_NOW[asked]
                if o ~= nil then
                    local x, y = off(o.x, o.y)
                    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", o.m, x, y, Z - 1 + o.z + 0.6, false)
                    o.at = total
                end
            end
        end
        local done_ = 0
        for _, o in THINGS_NOW do
            local x, y = off(o.x, o.y)
            if o.at ~= nil and o.h == nil and total - o.at < 12 then
                local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, Z - 1 + o.z + 0.6, if o.scale ~= nil then 6 else 0.3, o.m, 0, false)
                if ok and type(h) == "string" and vise.native.handle_valid(h) then
                    local okc, ox, oy, oz = H.entity_coords(h)
                    if okc and (o.scale ~= nil or math.abs(ox - x) + math.abs(oy - y) + math.abs(oz - (Z - 1 + o.z + 0.6)) < 0.25) then -- this one, not its neighbour
                        o.h, o.at = h, total
                        ctx.hold(h, true)
                        if o.soft then call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false) end
                        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, o.turn)
                        if o.scale ~= nil then call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", h, o.scale) S.tv = h end
                    end
                end
                if o.scale ~= nil and o.h == nil and total - o.at > 3 and (o.again or 0) < 4 then -- there's only one: ask again
                    o.again, o.at = (o.again or 0) + 1, total
                    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", o.m, x, y, Z - 1 + (if o.again % 2 == 1 then 1.2 else o.z), false)
                end
            elseif o.h ~= nil and not o.down and total - o.at > 0.4 then
                o.down = true
                call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o.h, x, y, Z - 1 + o.z, false, false, false, 0.0)
            end
            if o.down then done_ += 1 end
        end
        set_count = done_
        if done_ >= #THINGS_NOW then set_ready = true end
    end
    -- always at night: by day the clock goes on to the evening
    local function evening_time()
        local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
        if ok and type(h) == "number" and h >= 3 and h < 20 then call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", 21, 0, 0, false) end
    end
    local function lamp(x: number, y: number, z: number, r: number, g: number, b: number, range: number, power: number)
        local gx, gy = off(x, y)
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", gx, gy, z, math.floor(r), math.floor(g), math.floor(b), range, power)
    end
    -- The rig. mood: how bright the key is, the colours on the curtain, the hall. Everything glides, nothing flashes hard.
    local now = { key = 300, wash = 300, room = 300, beam = 0, foot = 100 }
    local COLOURS = { { 255, 40, 140 }, { 150, 60, 255 }, { 60, 90, 255 }, { 255, 90, 60 }, { 40, 200, 230 }, { 255, 170, 60 } }
    local function lights(dt: number)
        local want = { key = 1500, wash = 1000, room = 380, beam = 0, foot = 260 }
        if stage_ == "arrive" then want = { key = 500, wash = 900, room = 300, beam = 0, foot = 150 }
        elseif stage_ == "prize" then want = { key = 900, wash = 1200, room = 650, beam = 900, foot = 200 }
        elseif stage_ == "noms" then want = { key = 700, wash = 600, room = 300, beam = 0, foot = 150 }
        elseif stage_ == "envelope" then want = { key = 450 + 350 * math.sin(total * 4) ^ 2, wash = 260, room = 90, beam = 0, foot = 60 }
        elseif stage_ == "winner" then want = { key = 1700, wash = 1800, room = 700, beam = 1800, foot = 400 }
        elseif stage_ == "walk" then want = { key = 1700, wash = 1500, room = 500, beam = 1300, foot = 400 }
        elseif stage_ == "speech" then want = { key = 1900, wash = 850, room = 260, beam = 0, foot = 420 }
        elseif stage_ == "end" then want = { key = 900, wash = 1900, room = 600, beam = 2000, foot = 300 } end
        local g = math.clamp(dt * 3.5, 0, 1)
        for k, v in want do now[k] += (v - now[k]) * g end
        local party = stage_ == "winner" or stage_ == "end"
        -- two warm lamps from the front, a cool one behind: people stand out from the curtain
        lamp(-0.8, -18.3, 4.9, 255, 214, 170, 7.5, now.key * 1.15) -- from the sides: in front they'd shine back from the big screen
        lamp(-9.2, -18.3, 4.9, 255, 222, 186, 7.5, now.key * 1.05)
        lamp(-5.2, -21.0, 5.0, 150, 180, 255, 4.5, now.key * 0.30)
        for _, x in { -7.6, -5, -2.4 } do lamp(x, -19.3, 2.35, 255, 180, 110, 3, now.foot) end -- along the edge of the stage
        -- four colours on the curtain, sliding past each other
        for k = 0, 3 do
            local a = total * (if party then 1.6 else 0.22) + k * 1.7
            local c = COLOURS[(k + (if party then math.floor(total / 1.5) else 0)) % #COLOURS + 1]
            lamp(-9.8 + k * 3.2 + 0.7 * math.sin(a), -20.75, 3.4 + 1.6 * math.sin(a * 0.7 + k), c[1], c[2], c[3], 5, now.wash * 0.8)
        end
        -- the hall: violet from the sides, and faces when the camera looks at them
        lamp(-8.9, -16.6, 4.6, 120, 70, 255, 5.5, now.room * 0.7)
        lamp(-0.6, -16.6, 4.6, 255, 60, 150, 5.5, now.room * 0.7)
        lamp(-5, -16.4, 6.2, 255, 205, 170, 7, now.room * 0.5)
        if hall then lamp(shot[1] - X0, shot[2] - Y0 + 0.1, shot[3] + 0.6, 255, 220, 194, 6, if stage_ == "envelope" then 160 elseif party then 480 else 340) end
        -- two beams walking over the seats
        if now.beam > 60 then for k = -1, 1, 2 do
            local a = total * 1.1 * k
            lamp(-5 + 3.1 * math.sin(a), -17 + 1.4 * math.cos(a * 1.3), 4.5, 255, 246, 225, 2.6, now.beam * 0.5)
        end end
        if S.party == true then for k = 0, 3 do -- the mirror ball
            local a = total * 0.9 + k * math.pi / 2
            local c = COLOURS[(k + math.floor(total / 2)) % #COLOURS + 1]
            lamp(-5 + 3.4 * math.cos(a), -17.4 + 2.2 * math.sin(a), 3.6, c[1], c[2], c[3], 3, 1100)
        end end
    end

    -- ---------- the evening ----------
    local winners: { any } = {}
    local cur: any = nil
    local function mine(n: any): boolean return table.find(n.who, 15) ~= nil or table.find(n.who, 16) ~= nil end
    local function loser_line(): string
        local l = Lines.LOST[1]
        for _ = 1, 20 do l = Lines.LOST[math.random(#Lines.LOST)] if not told[l] then break end end
        told[l] = true
        return l
    end
    local function to(s: string) stage_, t = s, 0 S.beat = 0 end
    function S.first(i: number): string return string.split(ctx.names[i] or "", " ")[1] end
    -- somebody's enemy, when nominated for the same prize
    function S.feud(i: number): number?
        local m = ((ctx :: any).mates or {})[i]
        if m == nil or peds[m] == nil then return nil end
        for _, n in S.list do if #n.who == 1 and n.who[1] == m then return m end end
        return nil
    end
    local function throw_bits() bits = {} for _ = 1, 70 do table.insert(bits, { math.random() * 1456, -math.random() * 500, 60 + math.random() * 110, math.random() * 6, 1 + math.random(3) }) end end
    local function next_prize()
        ci += 1
        while cats[ci] ~= nil and (noms[cats[ci].id] == nil or #noms[cats[ci].id] == 0) do ci += 1 end
        cheer(nil, false)
        local me = H.player_ped()
        if me ~= nil then sit_me() end
        cur = cats[ci]
        if cur == nil then
            draw = { kind = "end", list = winners }
            wide() cheer(nil, true) sound("applause.wav", 0.8) throw_bits()
            to("end")
            return
        end
        local list = table.clone(noms[cur.id])
        S.winner = list[1]
        table.sort(list, function(a, b) return a.name < b.name end) -- the order says nothing about who wins
        S.list = list
        local jokes = Lines.HOST[cur.id] or { "" }
        draw = { kind = "prize", name = cur.name, n = ci, of = #cats, joke = jokes[math.random(#jokes)] }
        crowd(ci)
        sound("clap.wav", 0.5)
        to("prize")
    end
    local function close(finished: boolean)
        if over then return end
        over = true
        draw = nil
        camera_off()
        music_off()
        closet.home()
        for _, id in sounds do pcall(vise.audio.stop, id) end
        pcall(cast.cleanup, cast, "delete")
        for _, l in S.looks do call("MISC::_RELEASE_OUTFIT_REQUEST", "h->", l.req) end
        for _, o in THINGS_NOW do if o.h ~= nil and vise.native.handle_valid(o.h) then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h)) end end
        M.sweep(call, 80)
        M.unload(call)
        local me = H.player_ped()
        if me ~= nil then legs(me, false) call("TASK::CLEAR_PED_TASKS", "h,b,b->", me, false, false) ctx.hold(me, false) end
        done(finished)
    end
    S.close = close
    function S.skip() S.skipping = true end
    function S.tick(dt: number)
        if over then return end
        t += dt total += dt shot_t += dt
        pcall(cast.tick, cast, dt)
        tick_looks()
        tick_closet(dt)
        tick_set()
        tick_seats()
        lights(dt)
        tick_music()
        if cam ~= nil then aim() end
        for _, b in bits do b[2] += b[3] * dt b[1] += math.sin(total * 2 + b[4]) * 25 * dt end
        local skip = S.skipping == true
        S.skipping = false
        if stage_ == "arrive" then
            if S.beat == nil then
                S.beat = 0
                local me = H.player_ped()
                if me ~= nil then sit_me() end
                cut(-4.0, -18.6, 4.9, -11.5, -6.0, 6.2, 62, -0.12, 0.05, 0.02)
                draw = { kind = "title", line = "Гости прибывают" }
                sound("opening.wav", 0.75)
                evening_time()
            end
            if sent < #wanted and t > 3.5 + sent * 0.25 then sent += 1 local w = wanted[sent] call_in(w[1], w[2], w[3], w[4], w[5]) end
            local here = 0
            for _ in peds do here += 1 end
            if (here >= #wanted and set_ready and closet.idle() and t > 9) or t > 34 then
                ctx.log(string.format("премия: %d из %d гостей здесь, %d из %d предметов на площадке, %d старых убрано", here, #wanted, set_count, #THINGS_NOW, swept))
                if not set_ready then local m = {} for _, o in THINGS_NOW do if not o.down then m[o.m] = (m[o.m] or 0) + 1 end end for k, n in m do ctx.log("премия: нет " .. n .. " x " .. (if k == TV then "большой экран" else k)) end end
                cheer(nil, false)
                if peds.host ~= nil and vise.native.handle_valid(peds.host) then put(peds.host, HOST, TURN) stand(peds.host) end -- not on top of the lectern
                at_host()
                draw = { kind = "line", who = "Твой ведущий", text = "Добрый вечер, Леонида! Речи дольше десяти секунд, пожалуйста." }
                sound("clap.wav", 0.7)
                to("hello")
            end
        elseif stage_ == "hello" then
            if t > 5 or (skip and t > 0.6) then next_prize() end
        elseif stage_ == "prize" then
            if t > 4 or (skip and t > 0.5) then draw = { kind = "noms", name = cur.name, list = S.list } to("noms") end
        elseif stage_ == "noms" then
            local k = math.floor(t / 1.7) + 1
            if k ~= S.beat and S.list[k] ~= nil then -- the camera finds each of them
                S.beat = k
                local n = S.list[k]
                if #n.who > 0 then face(seat_of(n.who[1])) else wide() end
            end
            if t > #S.list * 1.7 + 1.6 or (skip and t > 0.5) then if S.board then wide() else at_host() end draw = { kind = "envelope", name = cur.name } sound("drum.wav", 0.8) to("envelope") end
        elseif stage_ == "envelope" then
            if t > 3.45 then
                local w = S.winner
                table.insert(winners, { cat = cur, n = w })
                draw = { kind = "winner", name = cur.name, n = w }
                sound("fanfare.wav", 0.85) sound("applause.wav", 0.9)
                throw_bits()
                cheer(nil, true)
                if #w.who > 0 then face(seat_of(w.who[1]), 0.45, w.who[1] ~= ctx.me) else crowd(ci) end
                ctx.log(string.format("премия: %s достаётся %s", cur.name, w.name))
                to("winner")
            end
        elseif stage_ == "winner" then
            if t > 3.4 or (skip and t > 0.8) then
                local w = S.winner
                local lost = nil :: number?
                for _, n in S.list do if n ~= w then for _, i in n.who do if i == ctx.me or ((i == 15 or i == 16) and lost == nil and peds[i] ~= nil) then lost = i end end end end
                if lost ~= nil and not mine(w) then
                    if lost ~= ctx.me and seat[lost] ~= nil then sit(peds[lost], seat[lost], is_woman(lost)) sitting[lost] = total + 3 end
                    face(seat_of(lost)) draw = { kind = "line", who = ctx.names[lost], text = loser_line() } to("lost")
                elseif #w.who == 1 and S.feud(w.who[1]) ~= nil then -- the camera knows where to look
                    local i = S.feud(w.who[1])
                    if seat[i] ~= nil and peds[i] ~= nil then sit(peds[i], seat[i], is_woman(i)) sitting[i] = total + 3 end
                    face(seat_of(i)) draw = { kind = "line", who = ctx.names[i], text = string.format(Lines.FEUD_LOST[math.random(#Lines.FEUD_LOST)], S.first(w.who[1])) } to("lost")
                else
                    local sad = {} -- now and then the camera finds somebody who didn't get it
                    for _, n in S.list do if n ~= w and #n.who > 0 and table.find(w.who, n.who[1]) == nil then table.insert(sad, n.who[1]) end end
                    if #sad > 0 and math.random() < 0.5 then
                        local i = sad[math.random(#sad)]
                        if seat[i] ~= nil and peds[i] ~= nil then sit(peds[i], seat[i], is_woman(i)) sitting[i] = total + 3 end
                        face(seat_of(i)) draw = { kind = "line", who = ctx.names[i], text = loser_line() } to("lost")
                    else S.beat = 0 to("walk") end
                end
            end
        elseif stage_ == "lost" then
            if t > 2.8 or (skip and t > 0.4) then to("walk") end
        elseif stage_ == "walk" then
            local w = S.winner
            if S.beat == 0 then
                S.beat = 1
                draw = nil
                for k, i in w.who do
                    local p = ped_of(i)
                    if p ~= nil then
                        legs(p, false)
                        ctx.hold(p, false)
                        sitting[i] = nil
                        if i == ctx.me then me_sits = false end
                        local from, dest = spot((k - 1) * 0.5 - 0.2, 3.3), spot((k - 1) * 0.95, 0)
                        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
                        put(p, from, math.pi)
                        walk(p, dest)
                    end
                end
                if #w.who > 0 then wide() end
            end
            if t > 4.2 or #w.who == 0 or (skip and t > 0.3) then
                for k, i in w.who do
                    local p = ped_of(i)
                    if p ~= nil then
                        put(p, spot((k - 1) * 0.95, 0), TURN)
                        stand(p)
                    end
                end
                local pool = Lines.SOLO
                if #w.who == 0 or w.who[1] > 100 then pool = Lines.HOUSE
                elseif #w.who == 2 then pool = Lines.TWO
                elseif Lines.ME[w.who[1]] ~= nil and math.random() < 0.6 then pool = Lines.ME[w.who[1]]
                elseif (w.who[1] == 13 or w.who[1] == 14) and math.random() < 0.7 then pool = Lines.RIVAL end
                if #w.who == 0 then at_host() else at_stage(#w.who == 2) end
                local say = pool[1]
                for _ = 1, 40 do say = pool[math.random(#pool)] if not told[say[1]] then break end end
                local foe = if #w.who == 1 then S.feud(w.who[1]) else nil
                if foe ~= nil then local l = Lines.FEUD[math.random(#Lines.FEUD)] say = { string.format(l[1], S.first(foe)), l[2] } end
                told[say[1]] = true
                for k, i in w.who do react(ped_of(i), if k == 1 or say[2] == "dance" or say[2] == "cheer" then say[2] else "calm") end
                draw = { kind = "speech", who = if #w.who == 0 then w.name elseif #w.who == 2 then ctx.names[w.who[1]] .. " and " .. ctx.names[w.who[2]] else ctx.names[w.who[1]], text = say[1], n = w }
                cheer((function() local s: { [any]: boolean } = {} for _, i in w.who do s[i] = true end return s end)(), false)
                to("speech")
            end
        elseif stage_ == "speech" then
            if S.beat == 0 and t > 5 then S.beat = 1 sound("clap.wav", 0.7) end
            if t > 6.6 or (skip and t > 0.5) then next_prize() end
        elseif stage_ == "end" then
            if S.party == nil and (t > 10 or (skip and t > 1.5)) then
                S.party, S.beat = true, 0
                draw = { kind = "party" }
                sound("fanfare.wav", 0.6)
                table.clear(sitting)
                for k, p in peds do
                    local q = seat[k]
                    if vise.native.handle_valid(p) then
                        legs(p, false)
                        ctx.hold(p, false)
                        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false)
                        if q ~= nil then put(p, { q[1], q[2] - 0.55 }, math.pi) end
                        react(p, Lines.PARTY, if q ~= nil then math.pi else TURN)
                    end
                end
                local me = H.player_ped()
                me_sits = false
                if me ~= nil then legs(me, false) ctx.hold(me, false) call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me, false, false) put(me, { YOU[1] + 0.2, YOU[2] - 1.2 }, 0) react(me, "dance", 0) end
                t = 0
            elseif S.party == true then
                local k = math.floor(t / 4) + 1
                if k ~= S.beat then
                    S.beat = k
                    if k == 1 then crowd(1) elseif k == 2 then cut(YOU[1] - 1.3, -20.75, 4.0, YOU[1] + 0.2, YOU[2] - 1.2, 3.35, 58, 0.12, 0, 0) hall = true elseif k == 3 then crowd(2) elseif k == 4 then crowd(3) else wide() end
                end
                if t > 20 or (skip and t > 1) then close(true) end
            end
        end
    end

    -- ---------- the screen, drawn for 1456 x 819 and scaled ----------
    -- Drawn with the game's own sprites, from one picture sheet: VISE's overlay leaves out a frame whenever a script is
    -- busy, so there everything would flicker. The overlay stays as the way out where the sheets can't be loaded.
    local U, fonts, OX, OY = 0.0, {} :: { [number]: number }, 0.0, 0.0
    local ui: any = vise.ui
    local native, ui_scale = false, 1.0
    local shadows = true
    local function sheet(k: number): any return Pic.get(DIR .. "sheet" .. k .. ".png", "kz_awards_v2_" .. k) end
    local function rect(x: number, y: number, w: number, h: number, c: { number }, a: number?)
        if native then Draw.rect(OX + x * U, OY + y * U, w * U, h * U, { c[1] * 255, c[2] * 255, c[3] * 255, a or 1 })
        else ui.draw_rect(OX + x * U, y * U, w * U, h * U, c[1], c[2], c[3], a or 1, 0) end
    end
    local function img(file: string, x: number, y: number, w: number, h: number, a: number?)
        if native then
            local tint = { 255, 255, 255, a or 1 }
            local q, p = Art.PICS[file], sheet(1)
            local function part(sx: number, sy: number, sw: number, sh: number, dx: number, dy: number, dw: number, dh: number)
                Draw.image(p, OX + dx * U, OY + dy * U, dw * U, dh * U, tint, { (q[1] + sx) / 2048, (q[2] + sy) / 1024, (q[1] + sx + sw) / 2048, (q[2] + sy + sh) / 1024 })
            end
            if file == "plate.png" then -- the ends keep their shape
                local e = 84 / 150 * h
                part(0, 0, 84, 150, x, y, e, h) part(86, 0, 20, 150, x + e, y, w - 2 * e, h) part(108, 0, 84, 150, x + w - e, y, e, h)
            elseif file == "card.png" then
                local e = 81
                for i, sx in { 0, 112, 150 } do for j, sy in { 0, 112, 150 } do
                    part(sx, sy, if i == 2 then 36 else 110, if j == 2 then 36 else 110, x + (if i == 1 then 0 elseif i == 2 then e else w - e), y + (if j == 1 then 0 elseif j == 2 then e else h - e),
                        if i == 2 then w - 2 * e else e, if j == 2 then h - 2 * e else e)
                end end
            else part(0, 0, q[3], q[4], x, y, w, h) end
        else ui.draw_image(DIR .. file, OX + x * U, y * U, w * U, h * U, 1, 1, 1, a or 1) end
    end
    local function font(px: number): number?
        local k = math.clamp(math.floor(px * U + 0.5), 8, 128)
        if fonts[k] == nil and ui.load_font ~= nil then fonts[k] = ui.load_font(DIR .. "font.ttf", k) or 0 end
        return if fonts[k] ~= 0 then fonts[k] else nil
    end
    local function letters(s: string, x: number, y: number, px: number, col: { number }, align: number?, max: number?, a: number?)
        local em = px / Art.LINE
        local bytes = { string.byte(s, 1, -1) } -- names and lines here are plain letters
        local w = 0
        for _, c in bytes do local g = Art.BIG.set[c] w += if g ~= nil then g[7] else Art.SPACE end
        if max ~= nil and w * em > max then em = max / w end
        local set = if em * U * ui_scale > 34 then Art.BIG else Art.SMALL
        local pic = sheet(1)
        local left, base = x - w * em * (align or 0), y + Art.ASC * em
        for pass = if shadows then 1 else 2, 2 do
            local tint = if pass == 1 then { 0, 0, 0, 0.75 * (a or 1) } else { col[1] * 255, col[2] * 255, col[3] * 255, a or 1 }
            local px0, dy = left + (if pass == 1 then 2 else 0), if pass == 1 then 2.5 else 0
            for _, c in bytes do
                local g = set.set[c]
                if g ~= nil then
                    Draw.image(pic, OX + (px0 + g[5] * em) * U, OY + (base + g[6] * em + dy) * U, g[3] / set.em * em * U, g[4] / set.em * em * U, tint, { g[1] / 2048, g[2] / 1024, (g[1] + g[3]) / 2048, (g[2] + g[4]) / 1024 })
                    px0 += g[7] * em
                else px0 += Art.SPACE * em end
            end
        end
    end
    local function text(s: string, x: number, y: number, px: number, col: { number }, align: number?, max: number?, a: number?)
        if native then letters(s, x, y, px, col, align, max, a) return end
        for _ = 1, 6 do
            local f = font(px)
            local pushed = f ~= nil and ui.push_font ~= nil and ui.push_font(f)
            local w = if ui.measure_text ~= nil then (ui.measure_text(s)) else #s * px * 0.42 * U
            if max == nil or w <= max * U or px < 15 then
                local tx = OX + x * U - w * (align or 0)
                ui.draw_text(tx + 2 * U, y * U + 2.5 * U, s, 0, 0, 0, 0.75 * (a or 1))
                ui.draw_text(tx, y * U, s, col[1], col[2], col[3], a or 1)
                if pushed then ui.pop_font() end
                return
            end
            if pushed then ui.pop_font() end
            px = math.floor(px * math.max(0.6, max * U / w * 0.99))
        end
    end
    local GOLD, WHITE, SOFT = { 0.97, 0.80, 0.44 }, { 1, 0.97, 0.92 }, { 0.80, 0.72, 0.84 }
    local function pic(i: number): string local m = ctx.models[i] return if m ~= nil and m.face ~= nil and Art.PICS[m.face] ~= nil then m.face else "me.png" end
    local function tile(n: any, cx: number, cy: number, r: number, win: boolean, a: number)
        local frame = if win then "frame_win.png" else "frame.png"
        local function one(file: string, x: number, y: number, q: number) img(file, x - q * 0.84, y - q * 0.84, q * 1.68, q * 1.68, a) img(frame, x - q, y - q, q * 2, q * 2, a) end
        if #n.who == 0 then one("st.png", cx, cy, r)
        elseif #n.who == 1 then one(pic(n.who[1]), cx, cy, r)
        else one(pic(n.who[2]), cx + r * 0.52, cy, r * 0.82) one(pic(n.who[1]), cx - r * 0.52, cy, r * 0.82) end
    end
    local function ease(x: number): number x = math.clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
    local function paint(vw: number, vh: number)
        if U ~= vh / 819 then U = vh / 819 fonts = {} end
        OX = (vw - 1456 * U) / 2
        local d, k = draw or { kind = "none" }, t
        shadows = d.kind == "party" or d.kind == "title" or d.kind == "prize" or d.kind == "envelope" or d.kind == "none"
        if d.kind ~= "none" and not (S.board and (d.kind == "envelope" or (d.kind == "noms" and #d.list > 0 and #d.list[1].who == 0))) then img("shade.png", -OX / U, 0, vw / U, 819, if d.kind == "party" then 0.25 elseif d.kind == "line" or d.kind == "speech" then 0.55 else 0.85) end
        -- the channel's corner, where the minimap is, and the button corner
        rect(14, 656, 246, 163, { 0.95, 0.74, 0.36 })
        rect(16, 658, 242, 161, { 0.07, 0.03, 0.12 })
        img("palm.png", 28, 676, 86, 120)
        text("THE NEON PALM", 124, 682, 24, WHITE, 0, 128)
        text("AWARDS", 124, 712, 34, GOLD, 0, 128)
        rect(124, 766, 11, 11, if total % 1.4 < 0.9 then { 1, 0.2, 0.3 } else { 0.35, 0.08, 0.14 })
        text("LIVE", 143, 758, 22, SOFT, 0)
        if d.kind == "title" then
            local a = ease(k / 1.2)
            rect(-OX / U - 2, 0, vw / U + 4, 819, { 0.05, 0.02, 0.09 }, math.clamp(0.9 - math.max(0, k - 5) * 0.05, 0.6, 0.9)) -- they are still building the set
            if native then
                img("burst.png", 328, -110, 800, 800, a * 0.25)
                img("emblem.png", 516, 130 - 20 * (1 - a), 424, 232, a)
                text("THE NEON PALM", 728, 340, 164, GOLD, 0.5, nil, a)
                text("AWARDS", 728, 478, 124, WHITE, 0.5, nil, a)
                rect(388, 556, 170, 3, GOLD, a) rect(898, 556, 170, 3, GOLD, a)
            else img("title.png", 208, 118 - 20 * (1 - a), 1040, 527, a) end
            text(d.line .. string.rep(".", math.floor(k * 2) % 4), 728, 700, 30, SOFT, 0.5)
        elseif d.kind == "line" then
            local a = ease(k / 0.5)
            img("plate.png", 290, 648, 1000, 115, a)
            text(d.who, 790, 662, 25, GOLD, 0.5, 900, a)
            text(d.text, 790, 699, 32, WHITE, 0.5, 900, a)
        elseif d.kind == "prize" then
            local a = ease(k / 0.7)
            img("palm.png", 674, 232 - 24 * (1 - a), 108, 151, a)
            text(string.format("ПРЕМИЯ %d ИЗ %d", d.n, d.of), 728, 402, 26, SOFT, 0.5, nil, a)
            text(string.upper(d.name), 728, 434, 92, GOLD, 0.5, 1200, a)
            if d.joke ~= nil and d.joke ~= "" then text("\"" .. d.joke .. "\"", 728, 570, 32, WHITE, 0.5, 1200, ease((k - 0.7) / 0.6)) end
        elseif d.kind == "noms" and S.board and #d.list > 0 and #d.list[1].who == 0 then -- the big screen has it
        elseif d.kind == "noms" then
            img("card.png", 270, 416, 1100, 337)
            text("НОМИНАНТЫ", 820, 432, 22, SOFT, 0.5)
            text(string.upper(d.name), 820, 458, 40, GOLD, 0.5, 800)
            local n = #d.list
            for i, q in d.list do
                local a = ease((k - (i - 1) * 1.7) / 0.6)
                if a > 0 then
                    local x = 820 + (i - (n + 1) / 2) * 258
                    tile(q, x, 590 + 14 * (1 - a), 60, false, a)
                    text(q.name, x, 656, 28, if mine(q) then GOLD else WHITE, 0.5, 240, a)
                    text(q.line, x, 694, 19, SOFT, 0.5, 240, a)
                end
            end
        elseif d.kind == "envelope" and not S.board then
            local a, shake = ease(k / 0.5), math.sin(k * 40) * math.clamp((k - 1.8) * 1.6, 0, 3)
            text("И ПРЕМИЯ ДОСТАЁТСЯ...", 728, 150, 58, WHITE, 0.5, nil, a)
            img("envelope.png", 478 + shake, 262 + 40 * (1 - a), 500, 316, a)
            text(string.upper(d.name), 728, 610, 34, GOLD, 0.5, 900, a)
        elseif d.kind == "winner" then
            local a = ease(k / 0.45)
            local z = 300 + 60 * a + math.sin(k * 2) * 8
            local cx = if #d.n.who == 0 then 728 else 400 -- the person is on the right of the picture
            img("burst.png", cx - z, 292 - z, z * 2, z * 2, a * 0.85)
            tile(d.n, cx, 292, 118 * (0.75 + 0.25 * a), true, a)
            img("plate.png", 280, 560, 1000, 160, a)
            text(string.upper(d.name), 780, 574, 27, GOLD, 0.5, 860, a)
            text(string.upper(d.n.name), 780, 602, 64, WHITE, 0.5, 860, a)
            shadows = true
            text(d.n.line, 780, 730, 27, SOFT, 0.5, 900, a)
        elseif d.kind == "speech" then
            local a = ease(k / 0.4)
            img("plate.png", 276, 648, 1040, 115, a)
            img("palm.png", 304, 602, 100, 140, a)
            text(string.upper(d.who), 826, 662, 25, GOLD, 0.5, 820, a)
            text("\"" .. d.text .. "\"", 826, 699, 32, WHITE, 0.5, 820, a)
        elseif d.kind == "party" then
            local a = ease(k / 0.6) * math.clamp(6 - k, 0, 1)
            if a > 0 then
                text("ПОСЛЕ ВЕЧЕРИНКИ", 728, 330, 110, GOLD, 0.5, nil, a)
                text("Спасибо, Леонида. Увидимся в следующем сезоне.", 728, 490, 34, WHITE, 0.5, nil, a)
            end
        elseif d.kind == "end" then
            img("card.png", 178, 200, 1100, 440)
            text("СЕГОДНЯШНИЕ ПОБЕДИТЕЛИ", 728, 218, 44, GOLD, 0.5)
            for i, w in d.list do
                local y = 284 + (i - 1) * 52
                text(w.cat.name, 270, y + 6, 24, SOFT, 0, 330)
                text(w.n.name, 1190, y, 32, if mine(w.n) then GOLD else WHITE, 1, 560)
            end
        end
        if d.kind == "winner" or d.kind == "end" or d.kind == "party" then
            local C = { { 0.97, 0.80, 0.44 }, { 1, 0.36, 0.55 }, { 0.42, 0.86, 0.90 }, { 1, 1, 1 } }
            for q, b in bits do
                if (q <= 26 or d.kind == "winner") and b[2] > -10 and b[2] < 830 then local c = C[b[5]] rect(b[1], b[2], 4 + 5 * math.abs(math.sin(total * 5 + b[4])), 8, c, 0.95) end
            end
        end
        if k > 1 and d.kind ~= "envelope" and d.kind ~= "title" then rect(1306, 84, 126, 38, { 0.07, 0.03, 0.12 }) rect(1306, 84, 3, 38, GOLD) text("Крест: далее", 1370, 91, 20, SOFT, 0.5) end
    end
    -- what the big screen shows; same units as above
    local function board()
        local GOLD, WHITE, SOFT = { 1, 0.80, 0.26 }, { 1, 1, 1 }, { 0.92, 0.80, 1 } -- brighter: the hall's light lies over it
        U, OX, OY, shadows = 1080 / 1456, 0, 1080 * 7 / 16, false
        for i = 0, 7 do rect(0, i * 103, 1456, 104, { 0.030 + i * 0.006, 0.004, 0.075 + 0.03 * math.sin(total * 0.5 + i * 0.6) }) end
        for _, y in { 14, 799 } do rect(14, y, 1428, 6, { 1, 0.74, 0.22 }) end
        for _, x in { 14, 1436 } do rect(x, 14, 6, 791, { 1, 0.74, 0.22 }) end
        local st, k = stage_, t
        local w = S.winner
        if st == "end" and S.party ~= true and #winners > 0 then -- one after the other
            local i = math.floor(k / 1.6) % #winners + 1
            w = winners[i].n
            S.shown = winners[i].cat.name
        elseif cur ~= nil then S.shown = cur.name end
        if st == "prize" and cur ~= nil then
            img("palm.png", 640, 90, 176, 246)
            text(string.format("ПРЕМИЯ %d ИЗ %d", ci, #cats), 728, 370, 56, SOFT, 0.5)
            text(string.upper(cur.name), 728, 450, 170, GOLD, 0.5, 1330)
        elseif st == "noms" then
            text("НОМИНАНТЫ", 728, 50, 60, SOFT, 0.5)
            text(string.upper(cur.name), 728, 118, 110, GOLD, 0.5, 1330)
            for i, q in S.list do
                local a = ease((k - (i - 1) * 1.7) / 0.5)
                if a > 0 then
                    local x = 728 + (i - (#S.list + 1) / 2) * 345
                    tile(q, x, 430, 122, false, a)
                    text(q.name, x, 590, 56, WHITE, 0.5, 325, a)
                end
            end
        elseif st == "envelope" then
            local shake = math.sin(k * 40) * math.clamp((k - 1.8) * 2, 0, 5)
            text("И ПРЕМИЯ ДОСТАЁТСЯ", 728, 50, 112, WHITE, 0.5, 1330)
            img("envelope.png", 398 + shake, 210, 660, 417)
            text(string.upper(cur.name), 728, 668, 84, GOLD, 0.5, 1330)
        elseif w ~= nil and (st == "winner" or st == "lost" or st == "walk" or st == "speech" or (st == "end" and S.party ~= true)) then
            local z = 390 + math.sin(total * 2) * 14
            img("burst.png", 728 - z, 350 - z, z * 2, z * 2, 0.8)
            tile(w, 728, 340, 190, true, 1)
            text(string.upper(S.shown or ""), 728, 34, 64, SOFT, 0.5, 1330)
            text(string.upper(w.name), 728, 610, 150, GOLD, 0.5, 1350)
        else
            local z = 470 + math.sin(total * 1.5) * 16
            img("burst.png", 728 - z, 400 - z, z * 2, z * 2, 0.35)
            img("emblem.png", 478, 70, 500, 273)
            if S.party == true then text("ПОСЛЕ ВЕЧЕРИНКИ", 728, 440, 180, GOLD, 0.5, 1330)
            else text("THE NEON PALM", 728, 360, 190, GOLD, 0.5, 1330) text("AWARDS", 728, 560, 150, WHITE, 0.5) end
        end
        U, OY = 0, 0 -- the paint after this sets its own
    end
    local board_n = 0
    local function tick_board()
        local tv = S.tv
        if tv == nil or not vise.native.handle_valid(tv) then S.board = false return end
        if board_id == nil then
            if total < (S.board_next or 0) then return end
            S.board_try = (S.board_try or 0) + 1
            BOARD = if S.board_try % 2 == 1 then 1024 else 512 -- a smaller one is better than none
            local ok, id = call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", BOARD, BOARD, 28, false)
            if not ok or type(id) ~= "number" or id <= 0 then -- none left: the show goes on, and asks again
                S.board_next = total + 1
                if S.board_try == 1 or S.board_try == 20 then ctx.log("awards: no surface for the big screen (" .. tostring(id) .. "), спрашиваем снова") end
                return
            end
            ctx.log(string.format("премия: поверхность большого экрана %d, ширина %d, пробуем %d", id, BOARD, S.board_try))
            board_id = id
        end
        board_n += 1
        if board_n > 3 then call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", tv, 0, board_id) end
        if board_n == 10 then S.board = true ctx.log("премия: большой экран включён") end
        if board_n > 6 and board_n % 3 ~= 0 then return end -- the picture stays; ten times a second is plenty
        local ow, oh, was = Draw.width(), Draw.height(), ui_scale
        Draw.set_screen(BOARD, BOARD)
        ui_scale = BOARD / 1080
        call("HUD::SET_TEXT_RENDER_ID", "i32->", board_id)
        local ok, e = pcall(board)
        U, OY = 0, 0
        local _, screen = call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
        call("HUD::SET_TEXT_RENDER_ID", "i32->", if type(screen) == "number" then screen else 0)
        Draw.set_screen(ow, oh)
        ui_scale = was
        if not ok and S.board_said == nil then S.board_said = true ctx.log("премия: большой экран: " .. tostring(e)) end
    end
    -- once every tick
    function S.paint(dt: number)
        if over then return end
        Draw.begin_frame(dt)
        if Draw.backend() == "game" and sheet(1) ~= nil then
            native = true
            ui_scale = (if ui.viewport_size ~= nil then select(2, ui.viewport_size()) else 1080) / Draw.height()
            local vw, vh = Draw.width(), Draw.height()
            paint(vw, vh)
            tick_board()
            S.pieces = math.max(S.pieces or 0, Draw.count())
        else native = false end
        Draw.end_frame()
    end
    -- the overlay, only where the sprites can't be had
    function S.hud()
        if over or native then return end
        paint(ui.viewport_size())
    end
    return S
end
return M
