--!nonstrict
-- The Big W v1.5.0 - waterfront bar in Fort Lauderdale.
-- Runs on VISE 0.9.5 or newer; needs no other plugin.
-- Lock on to Jaden, the bartender, and press Order, as at any bar in the game. Drinks are held, drunk and
-- dropped with the game's own controls. The radio on the bar is a game station.
-- License: MIT
--
-- Natives are called from vise.on_tick only. Menu buttons just leave a request for the next tick.
-- Everything the script makes (props, food trucks, people, Big Ben, blip, prompts, radio, camera sway) is
-- removed again when you leave, when the script reloads and when it unloads.

local VERSION = "1.5.0"
local TAG = "[TheBigW] "

local ok_cfg, Config = pcall(require, "big_w_config")
if not ok_cfg or type(Config) ~= "table" then
    vise.log(TAG .. "ERROR: could not load scripts/lib/big_w_config.luau: " .. tostring(Config))
    return
end
local ok_lay, Layout = pcall(require, "big_w_layout")
if not ok_lay or type(Layout) ~= "table" then
    vise.log(TAG .. "ERROR: could not load scripts/lib/big_w_layout.luau: " .. tostring(Layout))
    return
end
local ok_ui, GameUI = pcall(require, "game_ui")
local ok_npc, NpcDirector = pcall(require, "npc_director")
local ok_nav, WorldNav = pcall(require, "world_nav")

local DECK_TOP = 0.18            -- the deck's walking surface above the highest ground under it: one low step
local DRUNK_SHAKE = 0x38208C89
local WALLET = 0x96F2DE61
local HAND_BONE = 28422
local NO_KEY = "0x0000000000000000"
local MAX_IN_FLIGHT = 4
local DELETE_PER_TICK = 8
local FIND_TICKS = 180
local SAVE_KEYS = { "x", "y", "z", "h" }

local floor, sqrt, sin, cos, pi = math.floor, math.sqrt, math.sin, math.cos, math.pi

-- ------------------------------------------------------------------ small helpers

local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then
        return a, b, c
    end
    return nil
end

local function valid(h)
    if h == nil then
        return false
    end
    local ok, yes = pcall(vise.native.handle_valid, h)
    return ok and yes == true
end

local function exists(h)
    return valid(h) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
end

local function clamp(v, lo, hi)
    if v < lo then
        return lo
    elseif v > hi then
        return hi
    end
    return v
end

local function key32(name)
    local h = vise.joaat(name)
    if type(h) == "number" and h < 0 then
        h = h + 4294967296
    end
    return h
end

local model_keys = {}
local function model_key(name)
    if model_keys[name] == nil then
        model_keys[name] = vise.mm3_64(name)
    end
    return model_keys[name]
end

local logged = {}
local function log_once(id, text)
    if not logged[id] then
        logged[id] = true
        vise.log(TAG .. text)
    end
end

local function notify(title, body, seconds)
    if ok_ui and type(GameUI.hint) == "function" then
        pcall(GameUI.hint, title, body, seconds or 5)
    end
end

-- ------------------------------------------------------------------ saved choices

local saved = {}
local function load_value(key, default)
    local ok, v = pcall(vise.storage.get, key)
    if ok and type(v) == type(default) then
        return v
    end
    return default
end
local function save_value(key, v)
    saved[key] = v
    pcall(vise.storage.set, key, v)
end

local PRESETS = Config.presets or {
    river = { name = "New River Waterfront (Las Olas)", x = 250.0, y = 4382.0, z = 2.6, heading_deg = 105.0, floor = 2.62 },
    beach = { name = "Fort Lauderdale Beach", x = 625.0, y = 4050.0, z = 4.2, heading_deg = -72.3 },
}
local D = Config.default_place or PRESETS.river
local place = {
    x = load_value("x", D.x),
    y = load_value("y", D.y),
    z = load_value("z", D.z),
    h = load_value("h", math.rad(D.heading_deg)),
}
-- Once: whoever still has an old default place gets the new one. A place you chose yourself stays.
if load_value("spot_ver", 0) < 4 then
    for _, old in ipairs({ { 124.0, 4378.0 }, { 270.0, 4369.0 } }) do
        if math.abs(place.x - old[1]) < 1.0 and math.abs(place.y - old[2]) < 1.0 then
            place = { x = D.x, y = D.y, z = D.z, h = math.rad(D.heading_deg) }
            for _, k in ipairs(SAVE_KEYS) do
                save_value(k, place[k])
            end
            break
        end
    end
    if load_value("volume", 0.8) < 1.0 then
        save_value("volume", 1.0)            -- louder since 1.5.0
    end
    save_value("spot_ver", 4)
end
local opt = {
    open = load_value("open", true),
    guests = load_value("guests", Config.guests ~= false),
    truck = load_value("truck", Config.food_truck ~= false),
    music = load_value("music", Config.music ~= false),
    volume = load_value("volume", Config.music_volume or 0.55),
}

local function spot_label()
    for _, p in pairs(PRESETS) do
        if math.abs(place.x - p.x) < 2.0 and math.abs(place.y - p.y) < 2.0 then
            return p.name or "Fort Lauderdale"
        end
    end
    return string.format("Custom (%.0f, %.0f)", place.x, place.y)
end

local function to_world(lx, ly)
    local c, s = cos(place.h), sin(place.h)
    return place.x + lx * c - ly * s, place.y + lx * s + ly * c
end

-- ------------------------------------------------------------------ player

local me = { ped = nil, x = 0.0, y = 0.0, z = 0.0, dist = 1e9 }

local function read_player()
    local ped = N("PLAYER::GET_PLAYER_PED", "i32->h", 0)
    if not valid(ped) then
        me.ped = nil
        return false
    end
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        me.ped = nil
        return false
    end
    me.ped, me.x, me.y, me.z = ped, x, y, z
    local dx, dy = x - place.x, y - place.y
    me.dist = sqrt(dx * dx + dy * dy)
    return true
end

local function player_vehicle()
    local v = me.ped and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me.ped, false) or nil
    if exists(v) then
        return v
    end
    return nil
end

-- ------------------------------------------------------------------ props
-- VISE::_CREATE_OBJECT only queues an object, so each one is looked for on the next ticks.

local owned = {}      -- handle -> true
local truck_objs = {} -- handle -> true (subset of owned for custom food trucks + their colliders)
local waiting = {}    -- placed in the queue, not found yet
local queue = {}      -- still to place
local closing = {}    -- handles waiting to be deleted a few per tick so leaving never hitches/crashes

local function ask_model(name)
    local key = model_key(name)
    if N("STREAMING::IS_MODEL_VALID", "u64->b", key) == false then
        return false
    end
    N("STREAMING::REQUEST_MODEL", "u64->", key)
    return true
end

local function model_ready(name)
    return N("STREAMING::HAS_MODEL_LOADED", "u64->b", model_key(name)) == true
end

local function delete_object(h, detach)
    owned[h] = nil
    truck_objs[h] = nil
    if exists(h) then
        if detach then
            N("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
        end
        N("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
    end
end

local function find_object(w)
    local key = model_key(w.model)
    for pass = 1, 2 do
        local h = N("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", w.x, w.y, w.z, w.radius or 0.35, key, NO_KEY, pass == 1)
        if valid(h) and not owned[h] then
            return h
        end
    end
    return nil
end

-- item: model, x, y, z, heading (radians), ghost, carried, truck_obj, done(handle)
local function place_object(item)
    if N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", model_key(item.model), item.x, item.y, item.z, false) ~= 1 then
        return false
    end
    item.ticks = 0
    waiting[#waiting + 1] = item
    return true
end

local function settle_object(w, h)
    owned[h] = true
    if w.truck_obj then
        truck_objs[h] = true
    end
    if w.cancelled then
        delete_object(h)
        return
    end
    if w.carried then
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
    else
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, w.x, w.y, w.z, false, false, false, 0.0)
        N("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, w.heading or 0.0)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
        if w.ghost then
            N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, false)
        end
    end
    if w.done then
        w.done(h)
    end
end

local function tick_waiting()
    local keep = {}
    local list = waiting
    waiting = {}
    for _, w in ipairs(list) do
        local h = find_object(w)
        if h then
            settle_object(w, h)
        else
            w.ticks = w.ticks + 1
            if w.ticks < FIND_TICKS then
                keep[#keep + 1] = w
            elseif w.missed then
                w.missed()
            end
        end
    end
    for _, w in ipairs(waiting) do   -- added by a done() above
        keep[#keep + 1] = w
    end
    waiting = keep
end

local function in_flight()
    local n, busy = 0, {}
    for _, w in ipairs(waiting) do
        busy[w.model] = true
        if w.build and not w.cancelled then
            n = n + 1
        end
    end
    return n, busy
end

-- ------------------------------------------------------------------ building the bar

local state = "away"             -- away, ground, models, props, open, closing
local state_s = 0.0
local floor_z = place.z
local models = {}
local built = 0
local crew = nil
local truck = nil
local truck_wait = nil
local prompts = {}
local big_ben = nil              -- { ped, dict, clip } fluffy white dog

local function set_state(s)
    state = s
    state_s = 0.0
end

-- The deck is a raised dock: its floor lies on the highest ground under it, so no sand comes through on a
-- sloping bank, and its sides reach half a metre down. Odd readings (a wall, a parked car) are left out.
local function measure_floor()
    for _, p in pairs(PRESETS) do
        if type(p.floor) == "number" and math.abs(place.x - p.x) < 2.0 and math.abs(place.y - p.y) < 2.0 then
            floor_z = p.floor
            return true
        end
    end
    if not ok_nav then
        return true
    end
    local samples = {}
    for _, lx in ipairs({ -10.5, -5.0, 0.0, 5.0, 10.5 }) do
        for _, ly in ipairs({ -4.2, 0.5, 5.5, 10.8 }) do
            local x, y = to_world(lx, ly)
            local ok, z, exact = pcall(WorldNav.resolve_ground_z, x, y, place.z + 1.2, place.z, { use_approx_fallback = false })
            if ok and exact == true and type(z) == "number" and math.abs(z - place.z) < 2.2 then
                samples[#samples + 1] = z
            end
        end
    end
    if #samples == 0 then
        return false
    end
    table.sort(samples)
    local middle = samples[math.ceil(#samples / 2)]
    floor_z = middle
    for _, z in ipairs(samples) do
        if z <= middle + 0.7 then
            floor_z = z
        end
    end
    return true
end

local function ground_at(x, y)
    if ok_nav then
        local ok, z, exact = pcall(WorldNav.resolve_ground_z, x, y, floor_z + 0.6, floor_z, { use_approx_fallback = false })
        if ok and exact == true and type(z) == "number" and math.abs(z - floor_z) < 2.0 then
            return z
        end
    end
    return floor_z
end

local function want_model(name)
    if models[name] == nil then
        if ask_model(name) then
            models[name] = "asked"
        else
            models[name] = "missing"
            log_once("m_" .. name, "model not found, left out: " .. name)
        end
    end
    return models[name] ~= "missing"
end

local function has_custom_trucks()
    return Config.custom_models ~= false and models["bigw_truck_tacos"] == "ready"
end

-- The model an item uses: its own, or a stock stand-in for one of The Big W's own models.
local function start_models()
    models = {}
    for _, item in ipairs(Layout.items) do
        item.use = nil
        if item.kind ~= "own" then
            item.use = want_model(item.model) and item.model or nil
        elseif Config.custom_models ~= false and want_model(item.model) then
            item.use = item.model
        else
            local other = Layout.stand_in[item.model]
            if other and want_model(other) then
                item.use = other
            end
        end
    end
end

local function models_done()
    local all = true
    for name, st in pairs(models) do
        if st == "asked" then
            if model_ready(name) then
                models[name] = "ready"
            else
                all = false
            end
        end
    end
    return all
end

local function enqueue_item(item, own_bar)
    if not (item.use and models[item.use] == "ready") then
        return
    end
    if item.need_own and not own_bar then
        return
    end
    local x, y = to_world(item.x, item.y)
    local on_deck = item.on_deck or math.abs(item.x) < 11.1 and item.y > -4.5 and item.y < 11.25
    local base = floor_z + DECK_TOP - 0.02     -- the deck model's own surface sits 2 cm above its layout height
    if item.model ~= "bigw_deck" then
        base = on_deck and floor_z + DECK_TOP or ground_at(x, y)
    end
    local is_ghost = item.kind == "ghost" and (own_bar or not item.fb)
    queue[#queue + 1] = {
        model = item.use, x = x, y = y, z = base + item.z, heading = place.h + math.rad(item.h),
        build = true, ghost = is_ghost, truck_obj = item.grp == "truck",
    }
end

local function start_props()
    queue = {}
    built = 0
    local own_bar = models["bigw_bar"] == "ready"
    for _, item in ipairs(Layout.items) do
        if item.grp ~= "truck" or opt.truck then
            enqueue_item(item, own_bar)
        end
    end
end

-- Whoever stands where the raised floor appears (after a teleport, say) is put on top of it.
local lift_wait = 0.0

local function lift_player(dt)
    lift_wait = lift_wait - dt
    if lift_wait > 0 or not me.ped or models["bigw_deck"] ~= "ready" or player_vehicle() then
        return
    end
    lift_wait = 0.5
    local dx, dy = me.x - place.x, me.y - place.y
    local c, d = cos(place.h), sin(place.h)
    local lx, ly = dx * c + dy * d, -dx * d + dy * c
    local below = floor_z + DECK_TOP + 1.0 - me.z      -- a standing person's middle is 1 m above their feet
    if math.abs(lx) < 11.2 and ly > -4.6 and ly < 11.3 and below > 0.12 and below < 2.6 then
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", me.ped, me.x, me.y, floor_z + DECK_TOP + 1.05, false, false, false, 0.0)
    end
end

-- Never two of one model at the same time: they are told apart only by where they stand.
local function tick_props()
    local n, busy = in_flight()
    local at = 1
    while n < MAX_IN_FLIGHT and at <= #queue do
        local item = queue[at]
        if busy[item.model] then
            at = at + 1
        else
            table.remove(queue, at)
            if place_object(item) then
                busy[item.model] = true
                built = built + 1
                n = n + 1
            end
        end
    end
    return #queue == 0 and n == 0
end

-- ------------------------------------------------------------------ animation

local PLAY_ONCE, PLAY_LOOP, PLAY_HOLD = 0, 1, 2

local function dict_ready(dict)
    local key = key32(dict)
    if N("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", key) == true then
        return true
    end
    N("STREAMING::REQUEST_ANIM_DICT", "u32->", key)
    return false
end

local function play_anim(ped, dict, clip, flags)
    local b = buffer.create(0x200)
    buffer.writeu32(b, 0x08, key32(dict))
    buffer.writeu32(b, 0x0C, type(clip) == "number" and clip or key32(clip))
    buffer.writef32(b, 0x14, 1.0)
    buffer.writef32(b, 0x18, 1.0)
    buffer.writef32(b, 0x20, 0.25)
    buffer.writef32(b, 0x24, 0.25)
    buffer.writei32(b, 0x28, -1)
    buffer.writeu32(b, 0x38, flags)
    buffer.writef32(b, 0x50, 0.25)
    N("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, b)
end

-- Glasses are handed out one at a time and appear above head height, so a new one is never
-- mistaken for a glass that already stands or is held close by. got(handle) runs once it is there.
local glasses = {}

local function hand_glass(ped, model, x, y, z, got, first)
    table.insert(glasses, first and 1 or #glasses + 1, {
        model = model, x = x, y = y, z = z, radius = 0.8, carried = true,
        done = function(h)
            if not exists(ped) or got(h) == false then
                delete_object(h)
                return
            end
            local bone = N("PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, HAND_BONE)
            -- Upright hand hold: visibly carries the Blue Long Island glass above your knuckles as you walk!
            local ox, oy, oz = 0.02, 0.03, -0.04
            if ped == me.ped then
                ox, oy, oz = 0.03, 0.02, -0.05
            end
            N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", h, ped, type(bone) == "number" and bone or -1, ox, oy, oz, 0.0, 0.0, 0.0, false, false, false, false, 2)
        end,
    })
end

local function tick_glasses()
    if #glasses == 0 then
        return
    end
    local _, busy = in_flight()
    if not busy[glasses[1].model] then
        place_object(table.remove(glasses, 1))
    end
end

-- ------------------------------------------------------------------ people

local people = {}                -- { ped, tag, dict, clips, at, wait, glass, seated }

-- While you are at the bar, the name the game shows for its bartenders reads "Jaden".
local BARTENDER_LABELS = { 0x5E83DE48, 0x85D5545C, 0xCE2E650D }
local jaden_labels = {}          -- label -> true once its words are ours
local jaden = nil

local function set_words(label, words)
    local b = buffer.create(#words + 1)
    buffer.writestring(b, 0, words)
    return N("VISE::_SET_TEXT_LABEL", "u32,buf->b", label, b) == true
end

local function name_jaden(ped, model)
    jaden = ped
    local want = { BARTENDER_LABELS[1], BARTENDER_LABELS[2], BARTENDER_LABELS[3] }
    want[#want + 1] = N("PLAYER::_GET_STANDARD_NAME_HASH_FOR_PED_MODEL", "u64->u32", model_key(model))
    local kind = buffer.create(16)
    want[#want + 1] = N("PLAYER::GET_DISCOVERABLE_NAME_HASH_AND_TYPE_FOR_ENTITY", "h,buf->u32", ped, kind)
    local done = {}
    for i = 1, 5 do
        local label = want[i]
        if type(label) == "number" and label ~= 0 and not jaden_labels[label] and set_words(label, "Jaden") then
            jaden_labels[label] = true
            done[#done + 1] = string.format("%08X", label)
        end
    end
    vise.log(TAG .. "Jaden is behind the bar (" .. model .. "), name labels: " .. table.concat(done, " "))
end

-- the name the game shows when you look at the dog
local function name_dog(ped, model)
    local kind = buffer.create(16)
    local done = {}
    for _, label in ipairs({ N("PLAYER::_GET_STANDARD_NAME_HASH_FOR_PED_MODEL", "u64->u32", model_key(model)) or 0,
        N("PLAYER::GET_DISCOVERABLE_NAME_HASH_AND_TYPE_FOR_ENTITY", "h,buf->u32", ped, kind) or 0 }) do
        if type(label) == "number" and label ~= 0 and not jaden_labels[label] and set_words(label, "Big Ben") then
            jaden_labels[label] = true
            done[#done + 1] = string.format("%08X", label)
        end
    end
    return table.concat(done, " ")
end

local function unname_jaden()
    for label in pairs(jaden_labels) do
        N("VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
    end
    jaden_labels = {}
    jaden = nil
end

local function take_glass(p)
    if p.glass then
        delete_object(p.glass, true)
        p.glass = nil
    end
end

local function hire(list, i, spec, tag)
    local name = list[i]
    if name == nil then
        log_once("p_" .. tag, "no usable character model for: " .. tag)
        return
    end
    if N("STREAMING::IS_MODEL_VALID", "u64->b", model_key(name)) == false then
        hire(list, i + 1, spec, tag)
        return
    end
    local x, y = to_world(spec.x, spec.y)
    local mine = crew
    crew:spawn_async({
        model = name, x = x, y = y, z = floor_z + DECK_TOP, heading = place.h + math.rad(spec.h),
        snap_ground = false, search_radius = 1.5, timeout_ms = 8000, tag = tag,
        block_non_temp_events = spec.staff == true, invincible = false,
    }, function(ped)
        if crew ~= mine then
            return
        end
        if ped then
            if spec.seated then
                N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
            end
            local p = { ped = ped, tag = tag, seat = spec.seat, sx = x, sy = y, dict = spec.dict, clips = spec.clips, at = 0, wait = 0.25 + #people * 0.25, seated = spec.seated == true }
            people[#people + 1] = p
            if tag == "jaden_bartender" then
                name_jaden(ped, name)
            end
            if spec.glass and models[spec.glass] == "ready" then
                hand_glass(ped, spec.glass, x, y, floor_z + 2.2, function(h)
                    if crew ~= mine then
                        return false
                    end
                    p.glass = h
                end)
            end
        else
            hire(list, i + 1, spec, tag)
        end
    end)
end

local function spawn_dog(list, i, spec)
    local name = list[i]
    if name == nil then
        log_once("p_dog", "no usable dog model found for Big Ben")
        return
    end
    if N("STREAMING::IS_MODEL_VALID", "u64->b", model_key(name)) == false then
        spawn_dog(list, i + 1, spec)
        return
    end
    local x, y = to_world(spec.x, spec.y)
    local mine = crew
    crew:spawn_async({
        model = name, x = x, y = y, z = floor_z + DECK_TOP + 0.02, heading = place.h + math.rad(spec.h),
        snap_ground = false, search_radius = 1.5, timeout_ms = 8000, tag = "big_ben",
        block_non_temp_events = true, invincible = true,
    }, function(ped)
        if crew ~= mine then
            return
        end
        if ped then
            N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, true)
            big_ben = {
                ped = ped,
                idle_dict = spec.idle_dict, idle_clip = spec.idle_clip,
                wait = 0.25,
            }
            dict_ready(spec.idle_dict)
            vise.log(TAG .. "Big Ben (" .. name .. ") is on the lawn, name labels: " .. name_dog(ped, name))
        else
            spawn_dog(list, i + 1, spec)
        end
    end)
end

-- the breeds, starting with the one you chose
local function dog_list()
    local all, from = Layout.dog.models, load_value("dog", 1)
    local list = {}
    for i = 0, #all - 1 do
        list[#list + 1] = all[(from + i - 1) % #all + 1]
    end
    return list
end

local function open_people()
    if not opt.guests or not ok_npc or crew then
        return
    end
    local ok, c = pcall(NpcDirector.Director.new)
    if not ok or type(c) ~= "table" then
        return
    end
    crew = c
    people = {}
    big_ben = nil
    local b = Layout.bartender
    hire(b.models, 1, { x = b.x, y = b.y, h = b.h, dict = b.dict, clips = b.clips, staff = true }, "jaden_bartender")
    if Layout.dog and Layout.dog.models then
        spawn_dog(dog_list(), 1, Layout.dog)
    end
    for i, g in ipairs(Layout.guests) do
        local set = Layout.guest_models[g.set]
        local turn = {}
        for k = 0, #set - 1 do
            turn[#turn + 1] = set[(i + k - 1) % #set + 1]
        end
        local act = Layout.guest_acts[g.act]
        hire(turn, 1, { x = g.x, y = g.y, h = g.h, dict = act.dict, clips = act.clips, glass = g.glass, seated = g.seated, seat = g.seat }, "guest " .. i)
    end
end

local function close_people()
    for _, p in ipairs(people) do
        take_glass(p)
    end
    if crew then
        pcall(function()
            crew:cleanup("delete")
        end)
    end
    crew = nil
    people = {}
    big_ben = nil
    unname_jaden()
end

-- The sitting clips do not all start at the same height. So the seat decides: measure where the hips are once the clip
-- runs, then move the guest until they rest on it.
local HIPS = { "SKEL_Pelvis", "SKEL_ROOT" }
local function settle(p)
    p.settled = (p.settled or 0) + 1
    if not p.seat or p.settled > 3 then
        return
    end
    for _, name in ipairs(HIPS) do
        local bone = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", p.ped, key32(name)) or -1
        if bone >= 0 then
            local bx, by, bz = N("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", p.ped, bone)
            local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", p.ped, true)
            if type(bz) == "number" and type(z) == "number" and math.abs(bz - z) < 1.5 then
                local up = floor_z + DECK_TOP + p.seat + 0.09 - bz
                local dx, dy = clamp(p.sx - bx, -0.6, 0.6), clamp(p.sy - by, -0.6, 0.6)
                if math.abs(up) < 1.5 and (math.abs(up) > 0.02 or math.abs(dx) > 0.03 or math.abs(dy) > 0.03) then
                    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p.ped, x + dx, y + dy, z + up, false, false, false, -1.0)
                    log_once("seat", string.format("guests are set onto their seats (the first one moved %.2f m up)", up))
                end
                return
            end
        end
    end
    log_once("hips", "the hips of a guest could not be found; guests sit where the clip puts them")
end

local function tick_people(dt)
    if not crew then
        return
    end
    pcall(function()
        crew:tick(dt)
    end)
    if big_ben then
        if not exists(big_ben.ped) then
            big_ben = nil
        else
            big_ben.wait = big_ben.wait - dt
            if big_ben.wait <= 0 then
                big_ben.wait = 1.0
                if big_ben.idle_dict and dict_ready(big_ben.idle_dict) then
                    local playing = N("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", big_ben.ped, key32(big_ben.idle_dict), key32(big_ben.idle_clip), 3)
                    if playing ~= true then
                        play_anim(big_ben.ped, big_ben.idle_dict, big_ben.idle_clip, PLAY_LOOP)
                    end
                end
            end
        end
    end
    for i = #people, 1, -1 do
        local p = people[i]
        p.wait = p.wait - dt
        if p.wait <= 0 then
            p.wait = 1.0
            if not exists(p.ped) then
                take_glass(p)
                table.remove(people, i)
            elseif N("PED::IS_PED_FLEEING", "h->b", p.ped) == true or N("PED::IS_PED_IN_COMBAT", "h,h->b", p.ped, me.ped) == true then
                if p.seated then
                    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", p.ped, false)
                    p.seated = false
                end
                p.scared = true          -- leave them to the game from here on
                take_glass(p)
            elseif not p.scared and dict_ready(p.dict) then
                local clip = p.clips[p.at]
                local playing = clip and N("ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", p.ped, key32(p.dict), type(clip) == "number" and clip or key32(clip), 3)
                if playing ~= true then
                    p.at = p.at % #p.clips + 1
                    play_anim(p.ped, p.dict, p.clips[p.at], #p.clips == 1 and PLAY_LOOP or PLAY_ONCE)
                elseif p.seated then
                    settle(p)
                end
            end
        end
    end
end

-- ------------------------------------------------------------------ food trucks (4 custom trailers OR fallback taco van)

local function close_truck()
    if truck and exists(truck) and truck ~= player_vehicle() then
        N("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(truck))
    end
    truck = nil
    if truck_wait then
        truck_wait.cancelled = true
    end
    -- Remove any spawned custom food trucks + their solid colliders
    local list = {}
    for h in pairs(truck_objs) do
        list[#list + 1] = h
    end
    for _, h in ipairs(list) do
        delete_object(h)
    end
    for _, w in ipairs(waiting) do
        if w.truck_obj then
            w.cancelled = true
        end
    end
    for i = #queue, 1, -1 do
        if queue[i].truck_obj then
            table.remove(queue, i)
        end
    end
end

local function open_truck()
    if not opt.truck then
        return
    end
    if has_custom_trucks() then
        if next(truck_objs) ~= nil then
            return
        end
        local own_bar = models["bigw_bar"] == "ready"
        for _, item in ipairs(Layout.items) do
            if item.grp == "truck" then
                enqueue_item(item, own_bar)
            end
        end
        return
    end
    if truck or truck_wait then
        return
    end
    local t = Layout.truck
    if not ask_model(t.model) then
        log_once("truck", "food truck model not in this game version")
        return
    end
    local x, y = to_world(t.x, t.y)
    truck_wait = { x = x, y = y, z = ground_at(x, y) + 0.4, h = place.h + math.rad(t.h), s = 0.0, model = t.model }
end

local function tick_truck(dt)
    local w = truck_wait
    if not w then
        return
    end
    w.s = w.s + dt
    if not w.made then
        if w.cancelled or w.s > 15 then
            truck_wait = nil
        elseif model_ready(w.model) then
            N("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", model_key(w.model), w.x, w.y, w.z, w.h)
            w.made, w.s = true, 0.0
        end
        return
    end
    local v = N("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", w.x, w.y, w.z, 4.0, model_key(w.model), 70)
    if exists(v) then
        truck_wait = nil
        N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", model_key(w.model))
        truck = v
        if w.cancelled then
            close_truck()
            return
        end
        N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", v, true, 0, true)
        N("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 2)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", v, true)
    elseif w.s > 6 then
        truck_wait = nil
    end
end

-- ------------------------------------------------------------------ the radio on the bar
-- A radio that plays one of the game's own stations. If this game version gives the radio prop no sound, the
-- radio of a hidden, parked van behind the bar plays instead.

local RADIO_PROPS = { "prop_am_radio_01a", "prop_am_stereo_01a", "prop_am_speaker_portable_01a" }
local STATIONS = { 0x612945DC, 0xAD4FAC9C }      -- stations the game itself puts on in parked cars
local radio = { more = {}, h = nil, van = nil, at = 0, model = nil, wait = 0.0, tries = 0, set = false, off = false }

local function radio_on(h)
    return exists(h) and N("AUDIO::_GET_ENTITY_RADIO_IS_ON", "h,i32->b", h, 0) == true
end

local function tune(h)
    local mine = N("AUDIO::_GET_PLAYER_RADIO_STATION_HASH", "->u32")
    local station = Config.radio_station
    if type(station) ~= "number" then
        station = STATIONS[1]
        if type(mine) == "number" and mine ~= 0 then      -- the station you listened to last
            station = mine
        end
    end
    N("AUDIO::_CHANGE_ENTITY_RADIO_STATION", "h,u32,i32,i32->", h, station, 0, 0)
    N("AUDIO::_TURN_ENTITY_RADIO_ON", "h,i32->", h, 0)
    N("AUDIO::_SET_ENTITY_RADIO_VOLUME", "h,f32,i32->", h, clamp(opt.volume, 0, 1) + 0.0, 0)
end

local function stop_radio(gone)
    for _, h in ipairs({ radio.h or false, radio.van or false, radio.more[1] or false, radio.more[2] or false, radio.more[3] or false, radio.more[4] or false }) do
        if h and exists(h) then
            N("AUDIO::_TURN_ENTITY_RADIO_OFF", "h,i32->", h, 0)
        end
    end
    if gone then
        if radio.van and exists(radio.van) then
            N("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(radio.van))
        end
        radio = { more = {}, h = nil, van = nil, at = 0, model = nil, wait = 0.0, tries = 0, set = false, off = false }
    end
end

local function place_radio()
    if radio.model == nil then
        radio.at = radio.at + 1
        local name = RADIO_PROPS[radio.at]
        if name == nil then
            return
        end
        if ask_model(name) then
            radio.model = name
        end
        return
    end
    if radio.asked or not model_ready(radio.model) then
        return
    end
    radio.asked = true
    local mine = radio
    local x, y = to_world(-2.35, -0.15)
    place_object({ model = radio.model, x = x, y = y, z = floor_z + DECK_TOP + 1.12, heading = place.h + pi, done = function(h)
        if radio == mine then
            radio.h = h
        end
    end })
end

local function place_van()
    local name = Layout.truck.model
    if radio.van_s == nil then
        radio.van_s = 0
        ask_model(name)
    end
    local x, y = to_world(0.0, -2.6)
    local z = floor_z - 1.5
    if not radio.van_made then
        if model_ready(name) then
            radio.van_made = true
            N("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", model_key(name), x, y, z, place.h)
        end
        return
    end
    local v = N("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", x, y, z, 5.0, model_key(name), 70)
    if exists(v) and v ~= truck then
        radio.van = v
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", v, false, false, false)
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", v, x, y, z, false, false, false, 0.0)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", v, true)
        N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", v, false)
        N("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 2)
        N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, true, true, false)
    end
end

-- The same station from four more places: unseen radios inside the big speakers and under two umbrellas.
local SPOTS = { { -5.6, 1.85, 1.5 }, { 5.6, 1.85, 1.5 }, { -6.9, 6.4, 2.4 }, { 5.4, 6.4, 2.4 } }
local function more_speakers()
    if Config.speakers == false then
        return
    end
    if not radio.more_asked then
        radio.more_asked = true
        local mine = radio
        for i, s in ipairs(SPOTS) do
            local x, y = to_world(s[1], s[2])
            place_object({ model = radio.model, x = x, y = y, z = floor_z + DECK_TOP + s[3], heading = place.h, ghost = true, done = function(h)
                if radio == mine then
                    mine.more[i] = h
                    N("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
                end
            end })
        end
        return
    end
    local on = 0
    for i = 1, #SPOTS do
        local h = radio.more[i]
        if h and exists(h) then
            if radio_on(h) then
                on = on + 1
            else
                tune(h)
            end
        end
    end
    if on > (radio.more_on or 0) then
        radio.more_on = on
        vise.log(TAG .. string.format("radio: %d more speakers play too", on))
    end
end

local function tick_radio(dt)
    radio.wait = radio.wait - dt
    if radio.wait > 0 then
        return
    end
    radio.wait = 1.0
    if not opt.music then
        if not radio.off then
            radio.off = true
            stop_radio(false)
        end
        return
    end
    radio.off = false
    local h = radio.van or radio.h
    if h == nil then
        if radio.at <= #RADIO_PROPS then
            place_radio()
        end
        return
    end
    if radio_on(h) then
        if radio.set and radio.h == h then
            more_speakers()
        end
        if not radio.set then
            radio.set = true
            vise.log(TAG .. "radio: on (" .. (radio.van and "the van behind the bar" or tostring(radio.model)) .. ")")
        end
        return
    end
    radio.tries = radio.tries + 1
    if radio.tries <= 5 or radio.van then
        if radio.tries <= 12 then
            tune(h)
        end
    elseif not radio.set then
        if radio.tries == 6 then
            vise.log(TAG .. "radio: the radio prop stays silent; using the van behind the bar")
        end
        if radio.tries < 40 then
            place_van()
            if radio.van then
                radio.tries = 0
            end
        end
    end
end

local function has_audio()
    return type(vise.audio) == "table" and type(vise.audio.play_at) == "function"
end

local function sound(file, volume)
    if has_audio() then
        pcall(vise.audio.play_at, "big_w/" .. file, me.x, me.y, me.z + 0.6, { near = 4.0, far = 18.0, volume = volume or 0.8 })
    end
end

-- ------------------------------------------------------------------ lights (string lights + backlit marquee + food trucks)

-- { x, y, z, range, intensity, r, g, b }
local LIGHTS = {
    -- Under bar canopy & counter
    {  0.0, -1.6, 2.45, 7, 3.0, 255, 186, 112 },
    { -3.2,  0.9, 2.40, 6, 2.4, 255, 186, 112 },
    {  3.2,  0.9, 2.40, 6, 2.4, 255, 186, 112 },
    -- Dedicated glowing backlit THE BIG W rooftop marquee lights!
    { -2.1,  1.72, 3.25, 5, 4.0, 255, 228, 170 },
    {  0.0,  1.72, 3.25, 5, 4.4, 255, 228, 170 },
    {  2.1,  1.72, 3.25, 5, 4.0, 255, 228, 170 },
    -- Patio string-light warm pools across the Astroturf courtyard & lawn games
    { -7.2,  5.8, 3.2, 9, 2.3, 255, 186, 112 },
    { -2.0,  6.4, 3.2, 9, 2.3, 255, 186, 112 },
    {  3.6,  6.5, 3.2, 9, 2.3, 255, 186, 112 },
    {  8.4,  6.5, 3.2, 8, 2.2, 255, 186, 112 },
    -- Entrance pergola archway warm lantern & marquee glow ("THE WHARF / FORT LAUDERDALE")
    { -1.2, 12.1, 3.35, 7, 3.6, 255, 224, 165 },
    {  0.5, 12.1, 3.35, 7, 4.0, 255, 224, 165 },
    {  2.2, 12.1, 3.35, 7, 3.6, 255, 224, 165 },
}
local TRUCK_LIGHTS = {
    { -11.7, -2.4, 2.0, 5, 2.4, 255, 200, 125 },
    { -11.7,  1.8, 2.0, 5, 2.4, 255, 200, 125 },
    { -11.7,  5.8, 2.0, 5, 2.4, 255, 200, 125 },
    { -11.7,  9.8, 2.0, 5, 2.4, 255, 200, 125 },
}
local dark, dark_wait = false, 0.0

local function tick_lights(dt)
    dark_wait = dark_wait - dt
    if dark_wait <= 0 then
        dark_wait = 2.0
        local h = N("CLOCK::GET_CLOCK_HOURS", "->i32")
        dark = type(h) == "number" and (h >= 19 or h < 6)
    end
    if not dark or Config.night_lights == false or me.dist > 95 then
        return
    end
    for _, l in ipairs(LIGHTS) do
        local x, y = to_world(l[1], l[2])
        N("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, floor_z + l[3], l[6], l[7], l[8], l[4] + 0.0, l[5])
    end
    if opt.truck then
        for _, l in ipairs(TRUCK_LIGHTS) do
            local x, y = to_world(l[1], l[2])
            N("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, floor_z + l[3], l[6], l[7], l[8], l[4] + 0.0, l[5])
        end
    end
end

-- ------------------------------------------------------------------ tipsy

local tipsy = { level = 0.0, on = false, wait = 0.0 }

local function sober_up()
    tipsy.level = 0.0
    if tipsy.on then
        tipsy.on = false
        N("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", false)
        if me.ped then
            N("AUDIO::SET_PED_IS_DRUNK", "h,b->", me.ped, false)
        end
    end
end

local function tick_tipsy(dt)
    if tipsy.level <= 0 and not tipsy.on then
        return
    end
    tipsy.level = math.max(0.0, tipsy.level - dt / (60.0 * math.max(0.1, Config.sober_minutes_per_drink or 1.5)))
    tipsy.wait = tipsy.wait - dt
    if tipsy.wait > 0 then
        return
    end
    tipsy.wait = 0.5
    if N("PED::IS_PED_DEAD_OR_DYING", "h,b->b", me.ped, true) == true then
        sober_up()
        return
    end
    local from, full = Config.tipsy_from or 2.0, Config.tipsy_full or 6.0
    if Config.tipsy == false or tipsy.level < from * 0.6 then
        if tipsy.on then
            local left = tipsy.level
            sober_up()
            tipsy.level = left
        end
        return
    end
    if not tipsy.on and tipsy.level < from then
        return
    end
    local strength = 0.35 + 1.15 * clamp((tipsy.level - from) / math.max(0.1, full - from), 0, 1)
    if not tipsy.on then
        tipsy.on = true
        N("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", DRUNK_SHAKE, strength)
        N("AUDIO::SET_PED_IS_DRUNK", "h,b->", me.ped, true)
    else
        N("CAMERA::SET_GAMEPLAY_CAM_SHAKE_AMPLITUDE", "f32->", strength)
    end
end

-- ------------------------------------------------------------------ orders


local function heal(amount)
    local hp = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", me.ped)
    local top = N("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", me.ped, false)
    if type(hp) ~= "number" or type(top) ~= "number" or hp <= 0 or hp >= top then
        return
    end
    N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", me.ped, math.min(top, floor(hp + amount)), NO_KEY, NO_KEY, false, false)
end

local function pay(price)
    if Config.charge_money ~= true or price <= 0 then
        return true
    end
    local have = N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, 0)
    if type(have) ~= "number" or have < 0 then
        return true                          -- the wallet cannot be read: on the house
    end
    if have < price then
        return false
    end
    local left = N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, -price)
    return type(left) == "number" and left >= 0
end

-- What you hold is one of the game's own drinks, started the way the game's scripts start it: the game shows its
-- own Drink and Drop buttons and plays its own moves. For the bar's cocktails the bottle it puts in your hand is
-- hidden and the right glass sits in its place.
local BOTTLE = 0x9A004546        -- the game's beer bottle
local FOODS = { 0x6DBAEA0E, 0x342C6FB4, 0x368F81F6, 0xB8399391 }      -- empanada, hot dog, sandwich, donut
local WAYS = { 0x8F4C46D5, 0xDD04D187, 0 }        -- how it is taken: bottle, can, the item's own
local held = nil                 -- { item, id, way, phase, s, model, glass, prop }
local leftovers = {}             -- glasses you dropped: { h, prop, s }

local function holding(ped)
    return N("TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,i32->b", ped, 0) == true
end

local function item_spec(id, way)
    local b = buffer.create(0x60)
    buffer.writeu32(b, 0x00, id)
    buffer.writei32(b, 0x08, -1)
    buffer.writeu32(b, 0x0C, way)
    buffer.writei32(b, 0x14, -1)
    buffer.writef32(b, 0x2C, -1.0)
    buffer.writei32(b, 0x30, 2)
    buffer.writei32(b, 0x34, 1)
    for _, at in ipairs({ 0x3B, 0x3C, 0x3E, 0x3F, 0x40 }) do
        buffer.writeu8(b, at, 1)
    end
    return b
end

local function begin_item(h)
    while h.way < #WAYS do
        h.way = h.way + 1
        local b = item_spec(h.id, WAYS[h.way])
        if N("TASK::CAN_START_ITEM_INTERACTION", "h,buf->b", me.ped, b) ~= false then
            N("TASK::_START_ITEM_INTERACTION", "h,buf->b", me.ped, b)
            h.s = 0.0
            return true
        end
    end
    return false
end

local function leave_glass(h)
    if h.glass then
        if h.prop and exists(h.prop) and exists(h.glass) then
            leftovers[#leftovers + 1] = { h = h.glass, prop = h.prop, s = 0.0 }
        else
            delete_object(h.glass, true)
        end
        h.glass = nil
    end
end

local function drop_held(now)
    if not held then
        return
    end
    local h = held
    held = nil
    if h.label then
        N("VISE::_CLEAR_TEXT_LABEL", "u32->b", h.label)
    end
    if now and me.ped and holding(me.ped) then
        N("TASK::_TASK_CLEAR_ITEM_INTERACTION", "h,i32,i32,i32->b", me.ped, 1, 1, 0)
    end
    if now and h.glass then
        delete_object(h.glass, true)
        h.glass = nil
    end
    leave_glass(h)
end

local function tick_leftovers(dt, all)
    for i = #leftovers, 1, -1 do
        local g = leftovers[i]
        g.s = g.s + dt
        if all or g.s > 12.0 or not exists(g.prop) or not exists(g.h) then
            delete_object(g.h, true)
            table.remove(leftovers, i)
        end
    end
end

local function boost_focus(amount)
    if not me.ped then
        return false
    end
    local cur = N("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", me.ped, 0)
    if type(cur) == "number" then
        local target = clamp(cur + amount, 0.0, 1.0)
        N("PLAYER::_SET_PLAYER_SPECIAL_ABILITY_METER", "h,i32,f32->", me.ped, 0, target)
        return true
    end
    return false
end

local function enjoyed(item)
    heal(item.heal or 0)
    if (item.alcohol or 0) > 0 then
        tipsy.level = math.min(tipsy.level + item.alcohol, (Config.tipsy_full or 6.0) + 1.0)
    elseif (item.alcohol or 0) < 0 then
        tipsy.level = math.max(0.0, tipsy.level + item.alcohol)
    end
end

local function take_order(index)
    local item = Config.menu[index]
    if item == nil or not me.ped or player_vehicle() or not pay(item.price or 0) then
        return
    end
    drop_held(true)
    local h = { item = item, way = 0, s = 0.0, phase = "ask" }
    if item.kind == "drink" then
        h.id = BOTTLE
        for _, name in ipairs({ item.prop or "", item.fallback or "" }) do
            if h.model == nil and name ~= "" and ask_model(name) then
                h.model = name
            end
        end
        if set_words(BOTTLE, item.name) then      -- the game's own buttons and item name read as what you ordered
            h.label = BOTTLE
        end
    else
        h.id = item.item or FOODS[1]
    end
    held = h
end

local function tick_order(dt)
    tick_leftovers(dt, false)
    local h = held
    if not h then
        return
    end
    h.s = h.s + dt
    if not me.ped or N("PED::IS_PED_DEAD_OR_DYING", "h,b->b", me.ped, true) == true then
        drop_held(true)
        return
    end
    if h.phase == "ask" then
        if h.model == nil or model_ready(h.model) or h.s > 4.0 then
            h.phase = "start"
            if not begin_item(h) then
                h.phase = "plain"
            end
        end
    elseif h.phase == "start" then
        if holding(me.ped) then
            h.phase, h.s, h.look = "held", 0.0, 0.0
            log_once("held_" .. h.way, string.format("%s is in your hand as a game item (way %d)", h.item.name, h.way))
        elseif h.s > 1.2 and not begin_item(h) then
            h.phase = "plain"
        end
    elseif h.phase == "held" then
        if not holding(me.ped) then
            if h.s > 3.0 then
                enjoyed(h.item)
            end
            drop_held(false)
            return
        end
        h.look = h.look - dt
        if h.look <= 0 and h.model and model_ready(h.model) then
            h.look = 0.25
            local prop = N("TASK::_GET_ITEM_INTERACTION_PROP_ENTITY", "h,i32->h", me.ped, 0)
            if exists(prop) then
                h.prop = prop
                N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", prop, false)
                if not h.glass and not h.asked then
                    h.asked = true
                    table.insert(glasses, 1, { model = h.model, x = me.x, y = me.y, z = me.z + 1.4, radius = 0.8, carried = true, done = function(g)
                        if held ~= h or not exists(h.prop) then
                            delete_object(g)
                            return
                        end
                        h.glass = g
                        N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", g, h.prop, -1, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2)
                    end })
                end
            end
        end
    else
        -- This game version would not hand it over: have it on the spot.
        log_once("plain", "the game did not accept the held item; it is eaten or drunk on the spot")
        sound(h.item.kind == "drink" and "drink.wav" or "eat.wav", 0.8)
        enjoyed(h.item)
        drop_held(true)
    end
end

local wanted_order = nil
local asked = {}                 -- requests from prompts & VISE menu, handled on the next tick
local food_menu = false

local function open_menu(food)
    if not ok_ui then
        return
    end
    local rows, index = {}, {}
    local cash = Config.charge_money == true and N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, 0) or nil
    for i, item in ipairs(Config.menu) do
        if #rows < 12 and (item.kind ~= "drink") == (food == true) then
            local text = item.name
            local price = Config.charge_money == true and item.price or 0
            if price > 0 then
                text = text .. "   $" .. price
            end
            rows[#rows + 1] = { text = text, enabled = not (type(cash) == "number" and cash >= 0 and cash < price) }
            index[#rows] = i
        end
    end
    local ok, shown, why = pcall(GameUI.menu, rows, {
        on_select = function(row)
            wanted_order = index[row]
        end,
    })
    if not ok or shown ~= true then
        log_once("menu", "the order menu did not open: " .. tostring(ok and why or shown))
    end
end

-- The game's own lock-on button (as its bartenders have): shown only while you are locked on to Jaden.
local ORDER_LABEL = 0x747EA558   -- the game's own word "Order"
local LOCKON_Y = 0x09A92B8B      -- input_interact_lockon_y
local lock = { id = nil, words = nil, shown = nil, bad = 0, again = 0.0 }

local function lock_drop()
    if lock.id then
        N("HUD::_UI_PROMPT_DELETE", "i32->", lock.id)
    end
    lock.id, lock.words, lock.shown = nil, nil, nil
end

local function lock_show(words)
    if lock.id and (lock.words ~= words or N("HUD::_UI_PROMPT_IS_VALID", "i32->b", lock.id) ~= true) then
        lock_drop()
    end
    if not lock.id then
        if lock.bad > 3 then
            return
        end
        local label = words
        if type(words) == "string" then
            label = key32("INTERACT_GREET")
            if not set_words(label, words) then
                label = ORDER_LABEL
            end
        end
        local id = N("HUD::_UI_PROMPT_REGISTER_BEGIN", "->i32")
        if type(id) == "number" and id ~= 0 then
            N("HUD::_UI_PROMPT_SET_CONTROL_ACTION", "i32,u32->i32", id, LOCKON_Y)
            N("HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, label)
            N("HUD::_UI_PROMPT_SET_STANDARD_MODE", "i32,i32->", id, 1)
            for _, a in ipairs({ 14, 17, 18 }) do
                N("HUD::_UI_PROMPT_SET_ATTRIBUTE", "i32,i32,b->", id, a, true)
            end
            N("HUD::_UI_PROMPT_END_REGISTRATION", "i32->", id)
            lock.id, lock.words, lock.bad = id, words, 0
        else
            lock.bad = lock.bad + 1
            log_once("lock", "the lock-on button could not be made")
        end
        if type(words) == "string" then
            N("VISE::_CLEAR_TEXT_LABEL", "u32->b", key32("INTERACT_GREET"))
        end
    end
    if lock.id and lock.shown ~= true then
        N("HUD::_UI_PROMPT_SET_VISIBLE", "i32,b->", lock.id, true)
        N("HUD::_UI_PROMPT_SET_ENABLED", "i32,b->", lock.id, true)
        lock.shown = true
    end
end

local function lock_hide()
    if lock.id and lock.shown ~= false then
        N("HUD::_UI_PROMPT_SET_VISIBLE", "i32,b->", lock.id, false)
        N("HUD::_UI_PROMPT_SET_ENABLED", "i32,b->", lock.id, false)
        lock.shown = false
    end
end

local function locked_on()
    local out = buffer.create(16)
    if N("PLAYER::GET_PLAYER_INTERACTION_TARGET_ENTITY", "i32,buf,i32,b->b", 0, out, 0, true) ~= true then
        return nil
    end
    return buffer.tostring(out)
end

-- The game does not report a press on this kind of button on every setup, so the control and the key behind it count too.
local function order_pressed()
    if lock.id and N("HUD::_UI_PROMPT_IS_JUST_PRESSED", "i32->b", lock.id) == true then
        return "button"
    end
    if N("PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, LOCKON_Y) == true then
        return "control"
    end
    local input = vise.input
    if type(input) == "table" then
        local ok, yes = pcall(input.just_pressed, "F")
        if ok and yes == true then
            return "F key"
        end
        ok, yes = pcall(input.pad_just_pressed, "Y")
        if ok and yes == true then
            return "Y on the controller"
        end
    end
    return nil
end

local function tick_lock(dt)
    lock.again = lock.again - dt
    if state ~= "open" or not me.ped or player_vehicle() or (GameUI.is_menu_open and GameUI.is_menu_open()) then
        lock_hide()
        return
    end
    local who = locked_on()
    if who == nil or jaden == nil or who ~= jaden then
        lock_hide()                  -- nobody else here takes orders, the dog least of all
        return
    end
    lock_show(ORDER_LABEL)
    if lock.again <= 0 then
        local how = order_pressed()
        if how then
            lock.again = 0.6
            log_once("order", "order button read from the " .. how)
            food_menu = false
            asked.menu = true
        end
    end
end

-- The food trucks have nobody to lock on to, so they keep the game's walk-up button.
local function open_prompts()
    if not ok_ui or #prompts > 0 or not opt.truck then
        return
    end
    local tp = Layout.truck_prompt or { x = Layout.truck.x + 2.4, y = Layout.truck.y, z = 1.4 }
    local x, y = to_world(tp.x, tp.y)
    local ok, handle, why = pcall(GameUI.prompt, { at = { x = x, y = y, z = floor_z + DECK_TOP + tp.z }, text = "Order Food", on_press = function()
        food_menu = true
        asked.menu = true
    end })
    if ok and handle ~= nil then
        prompts[#prompts + 1] = handle
    else
        log_once("prompt", "the food truck button could not be made: " .. tostring(ok and why or handle))
    end
end

local function close_prompts()
    for _, p in ipairs(prompts) do
        pcall(function()
            p:remove()
        end)
    end
    if #prompts > 0 and ok_ui and type(GameUI.close_menu) == "function" then
        pcall(GameUI.close_menu)
    end
    prompts = {}
    lock_drop()
end

-- ------------------------------------------------------------------ map pin (Full Pause-Map Overview + Minimap!)

local pin = { id = nil, wait = 0.0, tries = 0 }

local function drop_pin()
    if pin.id and ok_ui then
        pcall(GameUI.map.remove_blip, pin.id)
    end
    pin.id = nil
end

-- The bar is not on the map until you have found it. From then on it has the game's own bar icon, like any other bar.
local BAR_STYLE = 0x39BF93AB     -- blip_style_store_bar
local FOUND_AT = 30.0            -- metres: this close counts as having found it
local found = load_value("found", false)

local function make_pin()
    local at = { x = place.x, y = place.y, z = place.z }
    local called, id, why = pcall(GameUI.map.blip, at, { style = BAR_STYLE, text = "The Big W" })
    if not called or id == nil then
        called, id, why = pcall(GameUI.map.blip, at, { style = BAR_STYLE })
    end
    if not called or id == nil then
        return nil, tostring(called and why or id)
    end
    return id
end

local function tick_pin(dt)
    if not ok_ui or type(GameUI.map) ~= "table" then
        return
    end
    if not opt.open then
        drop_pin()
        return
    end
    if not found then
        if me.dist > FOUND_AT or state ~= "open" then
            return
        end
        found = true
        save_value("found", true)
        vise.log(TAG .. "found: the bar is on your map from now on")
    end
    if pin.id then
        return
    end
    pin.wait = pin.wait - dt
    if pin.wait > 0 then
        return
    end
    pin.tries = pin.tries + 1
    pin.wait = pin.tries < 60 and 1.0 or 10.0     -- a long loading screen must not cost you the icon
    local id, why = make_pin()
    if id ~= nil then
        pin.id = id
        vise.log(TAG .. string.format("map icon: on the map at (%.0f, %.0f) after %d tries", place.x, place.y, pin.tries))
        pin.tries = 0
    elseif pin.tries == 10 or pin.tries == 60 then
        vise.log(TAG .. "map icon: still waiting (" .. tostring(why) .. ")")
    end
end

-- ------------------------------------------------------------------ open and close

local function release_models()
    local keep_m = held and held.model or nil
    for name, st in pairs(models) do
        if st ~= "missing" and name ~= keep_m then
            N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", model_key(name))
        end
    end
    models = {}
end

local function close_bar(immediate)
    close_prompts()
    stop_radio(true)
    close_people()
    close_truck()
    for _, w in ipairs(waiting) do
        if not (w.carried and held) then
            w.cancelled = true
        end
    end
    glasses = {}
    queue = {}
    local keep = {}
    if held and held.glass then
        keep[held.glass] = true
    end
    for _, g in ipairs(leftovers) do
        keep[g.h] = true
    end
    local list = {}
    for h in pairs(owned) do
        if not keep[h] then
            list[#list + 1] = h
        end
    end
    if immediate or #list <= DELETE_PER_TICK then
        for _, h in ipairs(closing) do
            delete_object(h)
        end
        closing = {}
        for _, h in ipairs(list) do
            delete_object(h)
        end
        release_models()
        set_state("away")
    else
        for _, h in ipairs(list) do
            truck_objs[h] = nil
            closing[#closing + 1] = h
        end
        set_state("closing")
    end
end

local function tick_closing()
    for _ = 1, DELETE_PER_TICK do
        local n = #closing
        if n == 0 then
            break
        end
        local h = closing[n]
        closing[n] = nil
        owned[h] = nil
        if exists(h) then
            N("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
        end
    end
    if #closing == 0 then
        release_models()
        set_state("away")
    end
end

local function tick_bar(dt)
    state_s = state_s + dt
    if state == "closing" then
        tick_closing()
        return
    end
    if state == "away" then
        if opt.open and me.dist < (Config.build_distance or 120.0) then
            set_state("ground")
        end
        return
    end
    if not opt.open or me.dist > math.max(Config.remove_distance or 160.0, (Config.build_distance or 120.0) + 20.0) then
        close_bar(false)
        return
    end
    if state == "ground" then
        if state_s > 0.4 then
            if measure_floor() or state_s > 12.0 then
                start_models()
                set_state("models")
            end
        end
    elseif state == "models" then
        if models_done() or state_s > 25.0 then
            start_props()
            set_state("props")
        end
    elseif state == "props" then
        lift_player(dt)
        if tick_props() or state_s > 60.0 then
            set_state("open")
            open_truck()
            open_people()
            open_prompts()
            vise.log(string.format("%sopen: %d props at (%.1f, %.1f, %.1f)", TAG, built, place.x, place.y, floor_z))
        end
    elseif state == "open" then
        if #queue > 0 then
            tick_props()
        end
        lift_player(dt)
        tick_people(dt)
        tick_radio(dt)
        tick_lights(dt)
    end
end

-- ------------------------------------------------------------------ teleport

local warp = nil

local function end_warp()
    if not warp then
        return
    end
    if exists(warp.who) then
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", warp.who, false)
    end
    if warp.scene then
        N("STREAMING::LOAD_SCENE_STOP", "->")
    end
    N("STREAMING::CLEAR_FOCUS", "->")
    warp = nil
end

local function start_warp()
    if warp or not me.ped or N("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b") == true then
        return
    end
    local car = player_vehicle()
    local x, y = to_world(car and 0.0 or 0.9, car and 19.0 or 4.2)
    warp = { who = car or me.ped, car = car ~= nil, x = x, y = y, z = place.z, h = place.h + pi, s = 0.0, ready = 0 }
    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", warp.who, true)
    N("STREAMING::SET_FOCUS_POS_AND_VEL", "v3,v3->", x, y, warp.z, 0.0, 0.0, 0.0)
    if N("STREAMING::IS_LOAD_SCENE_ACTIVE", "->b") == true then
        N("STREAMING::LOAD_SCENE_STOP", "->")
    end
    warp.scene = N("STREAMING::LOAD_SCENE_START_SPHERE", "v3,f32,i32->b", x, y, warp.z, 60.0, 0) == true
end

local function tick_warp(dt)
    local w = warp
    if not w then
        return
    end
    w.s = w.s + dt
    if not exists(w.who) then
        end_warp()
        return
    end
    if w.landed then
        if w.s > 0.2 then
            end_warp()
        end
        return
    end
    N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", w.x, w.y, w.z)
    local scene = not w.scene or N("STREAMING::IS_LOAD_SCENE_LOADED", "->b") == true
    if scene and N("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", w.x, w.y, w.z) == true then
        w.ready = w.ready + 1
    else
        w.ready = 0
    end
    if (w.ready >= 3 and w.s > 0.3) or w.s > 8.0 then
        local z = w.z
        if ok_nav then
            local ok, gz, exact = pcall(WorldNav.resolve_ground_z, w.x, w.y, w.z + 0.6, w.z, { use_approx_fallback = false })
            if ok and exact == true and math.abs(gz - w.z) < 3.0 then
                z = gz
            end
        end
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", w.who, w.x, w.y, z + (w.car and 0.9 or 1.05), false, false, false, 0.0)
        N("ENTITY::SET_ENTITY_HEADING", "h,f32->", w.who, w.h)
        if w.car then
            N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", w.who, true, 0, true)
        else
            N("ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", w.who, false)
        end
        w.landed, w.s = true, 0.0
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", w.who, false)
    end
end

-- ------------------------------------------------------------------ moving the bar

local function moved()
    for _, k in ipairs(SAVE_KEYS) do
        save_value(k, place[k])
    end
    drop_pin()
    close_bar()
end

local function use_preset(key)
    local p = PRESETS[key]
    if not p then
        return
    end
    place.x, place.y, place.z, place.h = p.x, p.y, p.z, math.rad(p.heading_deg)
    moved()
    notify("The Big W", "Moved to " .. (p.name or key) .. ". Press Teleport to visit.", 5)
end

local function move_here()
    if not me.ped then
        return
    end
    local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", me.ped)
    if type(h) ~= "number" then
        return
    end
    local z = me.z - 1.0
    if ok_nav then
        local ok, gz, exact = pcall(WorldNav.resolve_ground_z, me.x, me.y, me.z + 0.3, z, { use_approx_fallback = false })
        if ok and exact == true and math.abs(gz - z) < 2.5 then
            z = gz
        end
    end
    -- You stand where guests order: the bar goes up two steps in front of you, facing you.
    place.h = h + pi
    place.x = me.x + 2.2 * sin(place.h)
    place.y = me.y - 2.2 * cos(place.h)
    place.z = z
    moved()
    notify("The Big W", "Moved here. Turn it from the VISE menu if you like.", 5)
end

local function turn(deg)
    place.h = (place.h + math.rad(deg)) % (2 * pi)
    moved()
end

-- ------------------------------------------------------------------ VISE menu

local function handle_requests()
    local a = asked
    asked = {}
    if a.warp then
        start_warp()
    end
    if a.gps then
        N("HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", place.x, place.y, place.z, 0)
    end
    if a.move then
        move_here()
    end
    if a.turn then
        turn(a.turn)
    end
    if a.preset then
        use_preset(a.preset)
    end
    if a.sober then
        sober_up()
    end
    if a.menu then
        open_menu(food_menu)
    end
    if a.guests ~= nil then
        opt.guests = a.guests
        save_value("guests", a.guests)
        if a.guests and state == "open" then
            open_people()
        elseif not a.guests then
            close_people()
        end
    end
    if a.truck ~= nil then
        opt.truck = a.truck
        save_value("truck", a.truck)
        if a.truck and state == "open" then
            open_truck()
        elseif not a.truck then
            close_truck()
        end
        if state == "open" then
            close_prompts()
            open_prompts()
        end
    end
    if a.open ~= nil then
        opt.open = a.open
        save_value("open", a.open)
    end
    if a.music ~= nil then
        opt.music = a.music
        save_value("music", a.music)
    end
    if a.dog then
        save_value("dog", load_value("dog", 1) % #Layout.dog.models + 1)
        if crew and big_ben then
            local old = big_ben.ped
            big_ben = nil
            if type(crew.delete) == "function" then
                pcall(crew.delete, crew, old)
            end
            if exists(old) then
                N("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(old))
            end
            spawn_dog(dog_list(), 1, Layout.dog)
        end
    end
    if a.volume ~= nil then
        opt.volume = a.volume
        save_value("volume", a.volume)
        for _, h in ipairs({ radio.h or false, radio.van or false, radio.more[1] or false, radio.more[2] or false, radio.more[3] or false, radio.more[4] or false }) do
            if h and exists(h) then
                N("AUDIO::_SET_ENTITY_RADIO_VOLUME", "h,f32,i32->", h, clamp(a.volume, 0, 1) + 0.0, 0)
            end
        end
    end
end

local STATUS = { away = "Closed (opens when you come near)", ground = "Setting up...", models = "Setting up...", props = "Setting up...", open = "Open", closing = "Packing up..." }

vise.ui.on_menu(function()
    vise.ui.window("The Big W", function()
        vise.ui.text("Waterfront bar, Fort Lauderdale - v" .. VERSION)
        vise.ui.text("Spot: " .. spot_label())
        vise.ui.text("Status: " .. (opt.open and STATUS[state] or "Switched off"))
        if me.dist < 1e8 then
            vise.ui.text(string.format("Distance: %.0f m", me.dist))
        end
        if vise.ui.button("Teleport to The Wharf") then
            asked.warp = true
        end
        vise.ui.same_line()
        if vise.ui.button("Set GPS") then
            asked.gps = true
        end
        vise.ui.separator()
        if vise.ui.button("New River (Las Olas)") then
            asked.preset = "river"
        end
        vise.ui.same_line()
        if vise.ui.button("Fort Lauderdale Beach") then
            asked.preset = "beach"
        end
        if vise.ui.button("Move The Big W Here") then
            asked.move = true
        end
        vise.ui.same_line()
        if vise.ui.button("Rotate left") then
            asked.turn = 15
        end
        vise.ui.same_line()
        if vise.ui.button("Rotate right") then
            asked.turn = -15
        end
        vise.ui.separator()
        for _, c in ipairs({ { "Open for business", "open" }, { "Bartender and guests", "guests" }, { "Food trucks", "truck" }, { "Radio", "music" } }) do
            local v, changed = vise.ui.checkbox(c[1], opt[c[2]])
            if changed then
                asked[c[2]] = v
            end
        end
        local v, changed = vise.ui.slider_float("Radio volume", opt.volume, 0.0, 1.0)
        if changed then
            asked.volume = v
        end
        if tipsy.level > 0.05 then
            vise.ui.separator()
            vise.ui.text(string.format("Drinks in you: %.1f", tipsy.level))
            if vise.ui.button("Sober up now") then
                asked.sober = true
            end
        end
    end)
end)

-- The same choices on the VISE menu's own page: Insert, "Extensions & Custom Menus", "The Big W". The window above only
-- shows on setups where VISE draws script windows, so this page is the one that always works.
local menu_page = nil
do
    local ok_mb, MenuBridge = pcall(require, "menu_bridge")
    if ok_mb and type(MenuBridge) == "table" and type(vise.menu) == "table" then
        local made, why = pcall(function()
            local bridge = MenuBridge.new()
            local page = bridge:add_menu("the_big_w", "The Big W", "Waterfront bar on the New River, by Las Olas in Fort Lauderdale")
            page:add_action("gps", "Set GPS", "Puts a waypoint on the bar", function()
                asked.gps = true
            end)
            page:add_action("warp", "Take Me There", "Moves you straight to the bar", function()
                asked.warp = true
            end)
            page:add_action("dog", "Big Ben: Next Breed", "Another dog, remembered for next time", function()
                asked.dog = true
            end)
            page:add_action("river", "Bar at the New River", "Las Olas, Fort Lauderdale", function()
                asked.preset = "river"
            end)
            page:add_action("beach", "Bar at Fort Lauderdale Beach", "The beachfront by the hotels", function()
                asked.preset = "beach"
            end)
            bridge:sync(true)
            menu_page = bridge
        end)
        if not made then
            vise.log(TAG .. "menu page: " .. tostring(why))
        end
    end
end

-- ------------------------------------------------------------------ main loop

local natives_ok = nil

vise.on_tick(function(dt)
    if natives_ok == nil then
        local ok, yes = pcall(vise.native.available)
        if not ok or yes ~= true then
            return
        end
        local okr, r = pcall(vise.native.resolve, "VISE::_CREATE_OBJECT")
        natives_ok = okr and r ~= nil
        if not natives_ok then
            vise.log(TAG .. "this VISE version cannot create objects; VISE 0.9.5 or newer is needed")
        end
    end
    if not natives_ok then
        return
    end
    dt = clamp(type(dt) == "number" and dt or 0.016, 0.0, 0.25)
    if not read_player() then
        return
    end
    if menu_page then
        pcall(menu_page.poll, menu_page)
    end
    handle_requests()
    if wanted_order then
        local index = wanted_order
        wanted_order = nil
        take_order(index)
    end
    tick_pin(dt)
    tick_warp(dt)
    tick_waiting()
    tick_glasses()
    tick_bar(dt)
    tick_truck(dt)
    tick_order(dt)
    if ok_ui then
        tick_lock(dt)
    end
    tick_tipsy(dt)
    if ok_ui then
        pcall(GameUI.update)
    end
end)

vise.on_unload(function()
    end_warp()
    drop_held(true)
    tick_leftovers(0.0, true)
    close_bar(true)
    for _, w in ipairs(waiting) do   -- objects the game has made but the script had not found yet
        local h = find_object(w)
        if h then
            owned[h] = true
            delete_object(h)
        end
    end
    sober_up()
    drop_pin()
end)

vise.log(string.format("%sv%s ready: The Big W at %s (%.1f, %.1f)", TAG, VERSION, spot_label(), place.x, place.y))
