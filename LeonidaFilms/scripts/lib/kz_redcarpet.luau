--!strict
-- The red carpet of the Neon Palm Awards (Leonida Films, by kziox): the steps in front of the Galina Opera House at night,
-- photographers on both sides, their flashes, and you on the way to the door.
local M = {}
local Draw: any = require("ui_kit_draw")
local Art = require("kz_awardart")
local Pic: any = require("kz_pic")
local DX, DY, GROUND = -491.4, 700.8, 3.23 -- the middle of the glass doors
local C = math.sqrt(0.5)
local AWAY, IN = -math.pi / 4, math.pi * 3 / 4 -- headings: out of the building, and towards it
-- metres out from the doors, and to the side (left when you walk in)
local function at(out: number, side: number): (number, number) return DX + out * C + side * C, DY + out * C - side * C end
M.PLACE = (function() local x, y = at(9.6, 0) return { x = x, y = y, z = GROUND + 1 } end)()
local CLOTH, ROPE, SOFTBOX = "0xDE24C203325FC3CA", "0x97C486D62A4673A8", "0xA717D14357068406"
local THINGS = {} :: { any }
for i = 0, 9 do for _, s in { -0.635, 0.625 } do -- red velvet in squares, laid down flat: small ones have small folds
    local x, y = at(0.55 + i * 1.0, s - 0.055)
    table.insert(THINGS, { m = CLOTH, x = x, y = y, z = 0.052 - (i % 2) * 0.004, h = AWAY, flat = 1, scale = 0.5 })
end end
for i = 0, 3 do for _, s in { -1, 1 } do local x, y = at(2.0 + i * 1.95, s * 1.55) table.insert(THINGS, { m = ROPE, x = x, y = y, z = 0, h = AWAY + math.pi / 2 }) end end
for _, s in { -1, 1 } do local x, y = at(1.4, s * 3.0) table.insert(THINGS, { m = SOFTBOX, x = x, y = y, z = 0, h = AWAY }) end
local PRESS = { "0x07F4C803D9744B83", "0xE8F40118498AED8F", "0x6F3265BA09A9FF12", "0x07F4C803D9744B83", "0x7085FB0DE41CA88A", "0x083CF77D618D74F4" } -- photographers, and people from the papers
local STAND, KNEEL = vise.joaat("stand_camera_takephoto"), vise.joaat("kneel_photograph")
local SHOUT = { "Over here! Over here!", "Who are you wearing?", "Look left! Your other left!", "One smile! Just one!", "Are you two together?", "Is it true about the yacht?", "Say something about the rival!", "Turn around! Slowly!",
    "Do you think you'll win?", "Beautiful! Don't move!", "My editor loves you!", "This way, superstar!" }

-- ctx: call, H, ND, log, hold, name (who arrives), guest (somebody who walks with you: model, outfit, name), closet
function M.new(ctx: any, done: () -> ()): any
    local call, H = ctx.call, ctx.H
    local cast = ctx.ND.Director.new({ auto_cleanup_on_unload = true, default_cleanup_mode = "delete", prune_dead_on_tick = false })
    local S = {} :: any
    local t, total, step, over = 0.0, 0.0, "load", false
    local press: { any } = {}
    local objs: { any } = {}
    local guest: string? = nil
    local cam: any = nil
    local shot, shot_t = { 0, 0, 0, 0, 0, 0, 0, 0, 0 } :: { number }, 0.0
    local flash: { any } = {}
    local line, line_t, shouts = "", 0.0, 0
    for _, o in THINGS do table.insert(objs, table.clone(o)) end

    local function aim()
        local x, y, z = shot[1] + shot[7] * shot_t, shot[2] + shot[8] * shot_t, shot[3] + shot[9] * shot_t
        local dx, dy, dz = shot[4] - x, shot[5] - y, shot[6] - z
        local pitch, yaw = math.atan2(dz, math.sqrt(dx * dx + dy * dy)), math.atan2(-dx, dy)
        if cam == nil then
            local ok, c = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"), x, y, z, pitch, 0, yaw, 50, true, 2)
            if not ok then return end
            cam = c
            call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
            call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
        else
            call("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, x, y, z, true)
            call("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam, pitch, 0, yaw, 2, true)
        end
    end
    -- camera and target, both in metres out, to the side and up; then the drift
    local function cut(o: number, s: number, u: number, to: number, ts: number, tu: number, fov: number, vo: number, vs: number)
        local x, y = at(o, s)
        local tx, ty = at(to, ts)
        local x1, y1 = at(o + vo, s + vs)
        shot, shot_t = { x, y, GROUND + u, tx, ty, GROUND + tu, x1 - x, y1 - y, 0 }, 0
        aim()
        if cam ~= nil then call("CAMERA::SET_CAM_FOV", "i32,f32->", cam, fov) end
    end
    local function walk(p: string, out: number, side: number, pace: number)
        local x, y = at(out, side)
        local b = buffer.create(80)
        buffer.writef32(b, 0, x) buffer.writef32(b, 4, y) buffer.writef32(b, 8, GROUND + 1) buffer.writef32(b, 16, pace) buffer.writei32(b, 20, 20000) buffer.writef32(b, 32, 40000)
        local c = {}
        for i = 0, 9 do c[i + 1] = string.format("0x%08X%08X", buffer.readu32(b, i * 8 + 4), buffer.readu32(b, i * 8)) end
        call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, false, false)
        call("TASK::TASK_GO_STRAIGHT_TO_COORD", "h,u64,u64,u64,u64,u64,u64,u64,u64,u64,u64->", p, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10])
    end
    local function pose(p: string, hash: number, h: number)
        call("TASK::CLEAR_PED_TASKS", "h,b,b->", p, false, false)
        call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->", p, hash, -1, true, 0, h, false)
    end
    local function come(model: string, out: number, side: number, h: number, got: (string) -> ())
        local x, y = at(out, side)
        cast:spawn_async({ model = model, x = x, y = y, z = GROUND + 1, heading = h, snap_ground = false, mission_entity = true, block_non_temp_events = true, behavior = "none", tag = "carpet", timeout_ms = 9000 }, function(p: string?, err: string?)
            if p == nil then ctx.log("red carpet: somebody couldn't come: " .. tostring(err)) return end
            if over then pcall(cast.delete, cast, p) return end
            call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
            call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", p, true)
            got(p)
        end)
    end
    local PRESS_AT = {}
    for i = 1, 4 do for _, s in { -1, 1 } do table.insert(PRESS_AT, { 1.5 + i * 1.5 + (if s > 0 then 0.5 else 0), s * (if i % 2 == 0 then 2.45 else 2.25), i % 2 == 0 }) end end
    local sent = 0
    local function people()
        if sent < #PRESS_AT and total > 0.6 + sent * 0.2 then
            sent += 1
            local q = PRESS_AT[sent]
            local h = if q[2] > 0 then AWAY + math.pi / 2 else AWAY - math.pi / 2 -- to the carpet, and a little outwards
            h += (if q[2] > 0 then -0.45 else 0.45)
            come(PRESS[(sent * 5 + (S.mix or 0)) % #PRESS + 1], q[1], q[2], h, function(p: string)
                table.insert(press, { p = p, out = q[1], side = q[2], up = if q[3] then 1.0 else 1.6, next = total + math.random() * 1.5 })
                pose(p, if q[3] then KNEEL else STAND, h)
            end)
        elseif sent == #PRESS_AT then
            sent += 1
            if ctx.guest ~= nil then come(ctx.guest.model, 10.6, 0.75, IN, function(p: string)
                guest = p
                call("TASK::TASK_STAND_STILL", "h,i32->", p, -1)
                local ok, req = call("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", ctx.guest.model, ctx.guest.outfit)
                if ok and type(req) == "string" and req ~= string.rep("\0", 16) then S.look = req end
            end) end
        end
        if S.look ~= nil and S.looked == nil and guest ~= nil then
            local ok, r = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", S.look)
            if ok and r == true then S.looked = total call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", guest, S.look, false) end
        end
        if S.looked ~= nil and S.worn == nil and total - S.looked > 0.8 then S.worn = true ctx.closet.dress(guest, ctx.guest.name) end
    end
    local asked = 0
    local function things()
        if total > 0.8 then for _ = 1, 2 do
            asked += 1
            local o = objs[asked]
            if o ~= nil then o.t = total call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", o.m, o.x, o.y, GROUND + o.z + 0.4, false) end
        end end
        for _, o in objs do
            if o.t ~= nil and o.h_ == nil and total - o.t < 10 then
                local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", o.x, o.y, GROUND + o.z + 0.4, 0.5, o.m, 0, false)
                if ok and type(h) == "string" and vise.native.handle_valid(h) then
                    local taken = false
                    for _, q in objs do if q.h_ == h then taken = true end end
                    if not taken then
                        o.h_ = h
                        ctx.hold(h, true)
                        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", h, false, false)
                        if o.scale ~= nil then call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", h, o.scale) end
                        call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, if o.flat ~= nil then -math.pi / 2 * o.flat else 0, 0, o.h, 2, true)
                        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, o.x, o.y, GROUND + o.z, false, false, false, 0.0)
                    end
                end
            end
        end
    end
    local function ready(): boolean
        for _, o in objs do if o.h_ == nil then return false end end
        return #press >= #PRESS_AT and ctx.closet.idle() and (ctx.guest == nil or S.worn == true)
    end
    local function lamp(o: number, s: number, u: number, r: number, g: number, b: number, range: number, power: number)
        local x, y = at(o, s)
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, GROUND + u, r, g, b, range, power)
    end
    local function lights(dt: number)
        for i = 0, 3 do lamp(2 + i * 2.6, 0, 3.4, 255, 214, 176, 5, 260) end
        if S.face ~= nil then lamp(S.face + 2.1, 0.9, 2.1, 255, 228, 205, 4.5, 900) lamp(S.face + 2.1, -1.0, 2.1, 255, 236, 220, 4.5, 700) end
        lamp(10.8, 2.6, 2.8, 255, 226, 196, 6, 380)
        lamp(10.8, -2.6, 2.8, 210, 200, 255, 6, 260)
        for _, s in { -1, 1 } do for i = 0, 2 do lamp(3 + i * 3, s * 2.0, 0.35, 255, 150, 90, 2.2, 110) end end
        if step == "load" then return end
        for _, p in press do -- one flash, and now and then a second right after
            if total >= p.next then
                p.next = total + (if math.random() < 0.35 then 0.22 else 0.7 + math.random() * 1.6)
                table.insert(flash, { p = p, t = 0 })
                if math.random() < 0.5 and vise.audio ~= nil and S.click ~= nil then S.click() end
            end
        end
        for i = #flash, 1, -1 do
            local f = flash[i]
            f.t += dt
            if f.t > 0.12 then table.remove(flash, i) else
                local s = f.p.side
                lamp(f.p.out + 0.1, s - math.sign(s) * 0.45, f.p.up + 0.1, 235, 242, 255, 7, 2600 * (1 - f.t / 0.14))
            end
        end
    end
    local function say()
        shouts += 1
        for _ = 1, 10 do local l = SHOUT[math.random(#SHOUT)] if l ~= line then line = l break end end
        line_t = total
    end
    local function place(p: string, out: number, side: number, h: number) local x, y = at(out, side) H.teleport_entity(p, x, y, GROUND + 1, h) end
    local function close(finished: boolean)
        if over then return end
        over = true
        if cam ~= nil and not finished then
            pcall(vise.native.call, "CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
            pcall(vise.native.call, "CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false)
        end
        pcall(cast.cleanup, cast, "delete")
        if S.look ~= nil then call("MISC::_RELEASE_OUTFIT_REQUEST", "h->", S.look) end
        for _, o in objs do if o.h_ ~= nil and vise.native.handle_valid(o.h_) then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(o.h_)) end end
        local me = H.player_ped()
        if me ~= nil then call("TASK::CLEAR_PED_TASKS", "h,b,b->", me, false, false) end
        if finished then
            if cam ~= nil then call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0) call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false) end
            done()
        end
    end
    S.close = close
    function S.skip() S.skipping = true end
    local function to(s: string) step, t = s, 0 end
    function S.tick(dt: number)
        if over then return end
        t += dt total += dt shot_t += dt
        pcall(cast.tick, cast, dt)
        ctx.closet.tick(dt)
        local me = H.player_ped()
        if me == nil then return end
        if S.first == nil then
            S.first = true
            S.mix = math.random(6)
            local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
            if ok and type(h) == "number" and h >= 3 and h < 20 then call("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", 21, 0, 0, false) end
            call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", me, false, false) -- the phone goes away: nothing can be drawn over it
            place(me, 10.6, 0, IN)
            ctx.hold(me, true)
            cut(1.2, 0.2, 2.0, 8, 0, 1.0, 58, 0, 0)
            ctx.closet.dress(me, ctx.name, true)
        end
        things() people() lights(dt)
        if cam ~= nil then aim() end
        local skip = S.skipping == true
        S.skipping = false
        if skip and total > 1.5 then close(true) return end
        if step ~= "load" and total - line_t > 2.6 then say() end
        if step == "load" then
            if (ready() and t > 4) or t > 16 then
                local n = 0
                for _, o in objs do if o.h_ ~= nil then n += 1 end end
                ctx.log(string.format("red carpet: %d photographers, %d of %d things", #press, n, #objs))
                ctx.hold(me, false)
                walk(me, 5.3, 0, 1)
                if guest ~= nil then walk(guest, 5.3, 0.8, 1) end
                cut(2.0, -0.9, 1.9, 9.5, 0.2, 1.05, 52, 0.12, 0) -- from the door: the whole carpet
                line_t = total
                to("in")
            end
        elseif step == "in" then
            S.face = 10.6 - t * 1.0
            if t > 3.0 and S.cut2 == nil then S.cut2 = true cut(7.4, 3.0, 1.5, 6.2, 0, 1.3, 46, -0.25, 0) end -- between the photographers
            if t > 5.6 then
                place(me, 5.3, 0, AWAY) pose(me, S.pose or 0x209CE39D, AWAY)
                if guest ~= nil then place(guest, 5.3, 0.8, AWAY) pose(guest, 0x08F52994, AWAY) end
                cut(8.4, -0.5, 1.45, 5.3, 0.35, 1.2, 40, -0.12, 0.05)
                S.face = 5.3 to("pose")
            end
        elseif step == "pose" then
            if t > 3.6 and S.cut3 == nil then S.cut3 = true cut(7.0, 0.25, 1.62, 5.3, 0.3, 1.5, 40, -0.05, 0.03) end
            if t > 7 then
                for _, p in { me, guest or me } do call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", p, false, false) end
                place(me, 5.2, 0, IN)
                if guest ~= nil then place(guest, 5.2, 0.8, IN) end
                walk(me, 0.9, 0, 1)
                if guest ~= nil then walk(guest, 0.9, 0.8, 1) end
                cut(10.6, 0, 2.3, 2, 0, 1.4, 44, -0.35, 0)
                S.face = nil to("out")
            end
        elseif step == "out" then
            if t > 4.4 then close(true) end
        end
    end
    -- ---------- the screen ----------
    local U = 1.0
    local function letters(pic: any, s: string, x: number, y: number, px: number, col: { number }, a: number)
        local em, w = px / Art.LINE, 0
        local bytes = { string.byte(s, 1, -1) }
        for _, c in bytes do local g = Art.BIG.set[c] w += if g ~= nil then g[7] else Art.SPACE end
        local set = if em * U > 34 then Art.BIG else Art.SMALL
        for pass = 1, 2 do
            local px0, dy = x - w * em / 2 + (if pass == 1 then 2 else 0), if pass == 1 then 2.5 else 0
            local tint = if pass == 1 then { 0, 0, 0, 0.75 * a } else { col[1], col[2], col[3], a }
            for _, c in bytes do
                local g = set.set[c]
                if g ~= nil then
                    Draw.image(pic, S.ox + (px0 + g[5] * em) * U, (y + Art.ASC * em + g[6] * em + dy) * U, g[3] / set.em * em * U, g[4] / set.em * em * U, tint, { g[1] / 2048, g[2] / 1024, (g[1] + g[3]) / 2048, (g[2] + g[4]) / 1024 })
                    px0 += g[7] * em
                else px0 += Art.SPACE * em end
            end
        end
    end
    function S.paint(dt: number)
        if over then return end
        Draw.begin_frame(dt)
        local _, screen = call("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
        call("HUD::SET_TEXT_RENDER_ID", "i32->", if type(screen) == "number" then screen else 0)
        local pic = Pic.get("leonida_awards/sheet1.png", "kz_awards_v2_1")
        if Draw.backend() == "game" and pic ~= nil then
            local vw, vh = Draw.width(), Draw.height()
            U = vh / 819
            S.ox = (vw - 1456 * U) / 2
            local dark = if step == "load" then 1 elseif step == "in" then math.clamp(1 - t / 0.7, 0, 1) elseif step == "out" then math.clamp((t - 3.5) / 0.7, 0, 1) else 0
            if dark > 0 then Draw.rect(0, 0, vw, vh, { 13, 5, 23, dark }) end
            if step == "load" then
                local q = Art.PICS["emblem.png"]
                Draw.image(pic, S.ox + 516 * U, 130 * U, 424 * U, 232 * U, { 255, 255, 255, 1 }, { q[1] / 2048, q[2] / 1024, (q[1] + q[3]) / 2048, (q[2] + q[4]) / 1024 })
                letters(pic, "THE RED CARPET", 728, 350, 150, { 247, 204, 112 }, 1)
                letters(pic, "Your car is pulling up" .. string.rep(".", math.floor(t * 2) % 4), 728, 540, 34, { 204, 184, 214 }, 1)
            end
            if step ~= "load" and dark < 0.5 then
                Draw.rect(S.ox + 1306 * U, 84 * U, 126 * U, 36 * U, { 18, 8, 31, 0.85 })
                Draw.rect(S.ox + 1306 * U, 84 * U, 3 * U, 36 * U, { 247, 204, 112, 1 })
                letters(pic, "Крест: пропустить", 1370, 90, 20, { 255, 247, 235 }, 1)
            end
            if step ~= "load" and line ~= "" and total - line_t < 2.2 and dark < 0.5 then
                letters(pic, "\"" .. line .. "\"", 728, 716, 40, { 255, 247, 235 }, math.clamp(math.min(total - line_t, line_t + 2.2 - total) / 0.25, 0, 1))
            end
        end
        Draw.end_frame()
    end
    return S
end
return M
