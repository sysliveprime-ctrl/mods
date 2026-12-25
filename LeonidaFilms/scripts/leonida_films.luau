-- kz-tick-timer v2 (kziox): every 10 s logs this script's tick time (total, avg, max, ticks over 4 ms). Behaviour unchanged.
-- docks into KZIOX OS (kz_dock 1.2)
if type(os) == "table" and type(os.clock) == "function" then pcall(function()
    local orig_on_tick = vise.on_tick
    local st = { n = 0, sum = 0, max = 0, over = 0, t = os.clock() }
    vise.on_tick = function(fn: any, ...: any): any
        return orig_on_tick(function(dt: number, ...: any)
            local t0 = os.clock()
            fn(dt, ...)
            local t1 = os.clock()
            local ms = (t1 - t0) * 1000
            st.n += 1; st.sum += ms
            if ms > st.max then st.max = ms end
            if ms > 4 then st.over += 1 end
            if t1 - st.t >= 10 then
                vise.log(string.format("prof leonida_films: %d ticks, %.1f ms total, avg %.2f, max %.1f, over4ms %d", st.n, st.sum, st.sum / math.max(st.n, 1), st.max, st.over))
                st.n, st.sum, st.max, st.over, st.t = 0, 0, 0, 0, t1
            end
        end, ...)
    end
end) end
-- Leonida Films v1.4 by kziox  (GTA VI 1.0.2.1, VISE 0.9.x, needs VISF)
--
-- An adult-film career for your character (Jason or Lucia), built on VISF. Studios send job offers to the "Leonida Films"
-- app on your phone: accept one, drive to the set on the map, meet your co-star and the director,
-- then start the scene with VISF as usual (its own start key, shown on the Keys page, next to the
-- co-star). The studio pays when the scene wraps: more for a longer take and more variety
-- (stage changes). Fame grows with every job and unlocks better studios and pay.
-- Everyone here is a fictional adult; looks are the game's own ambient peds.
--
-- Needs VISF, as its author ships it, and kz-visf-bridge.asi (plugins), which tells this
-- script when a VISF scene starts and ends ("visf:scene" events).
--
-- v1.3.2: the owners of the five studios come to the show in their best clothes and fetch their own prize.
-- v1.2.0: a big digital screen over the stage. Guests stay in their seats.
-- v1.1.2: you go to the awards as the one you play; when Jason and Lucia are both nominated, both are there.
-- v1.1.1: the awards are rare: every two weeks of the game's own calendar (about 28 hours of play), or a month, half a year, a year.
-- v1.1.0: a cast of twenty, ten women and ten men. A bigger hall with 24 guests, curtains, moving lights, music and a dance at the
-- end; a hundred different ways to take a prize. Jason and Lucia have their own faces on the screens.
-- v1.0.0: the Neon Palm Awards: every season six prizes, voted by one jury with one rule for everybody, and a real evening at
-- the opera house. Co-stars remember you. A rival takes jobs and talks. Now and then something happens on the set.
-- v0.9.3: your co-star's face is on the minimap, in a pink ring. The doors of a studio you work for are unlocked, and with a job they open
-- as you walk up. Your co-star stays on set until the film is done, also when you stop a scene and start again.
-- v0.9.2: a cast of twelve, six women and six men, each with their own look and a poster on their films.
-- v0.9.1: a star can have a look of her own (the same hair and outfit at every booking) and a cover for her films, a
-- dressed portrait. You and your co-star face each other on the set (the game wants radians).
-- v0.9: a film goes from the set to Afterdark by itself: 45 s of editing, then it is live (or it waits for you, your
-- choice). Its page shows the studio it was made in and the real length of your take. Title pictures only, no footage.
-- v0.8.2: Jason is only ever paired with women, Lucia only with men; offers and a booked job follow when you switch.
-- v0.8.1: you are expected at the studios: people and police there leave you alone. Your co-star keeps her own hair and
-- clothes after a scene (her look is saved when she arrives and given back when the scene is over).
-- v0.8: every studio films in its own place, a real interior of the game. Get near on foot (or skip the drive) and the
-- crew lets you in; the Shoot page lets you out again. On a studio's page you can visit it, or give it another room.
-- v0.6: the timer shows for every VISF scene, booked or not; without a job you set its goal on the Shoot page.
-- v0.5: every job has a set length. A timer shows how much the director still needs, he says when he has enough, and
-- an early stop leaves you 3 minutes to go on before the take is cut.
-- v0.4: both phone apps are full page apps (lib/kz_app.luau): jobs, shoot, career and studios in Leonida Films; channel,
-- videos, rankings and earnings in Afterdark. Bookings survive a restart, studios remember how you treat them.
-- The apps show text and title art of places only.
--
-- Phone app works with keyboard and controller. Keyboard extras in the KZIOX Mods menu (F2).

local H = require("vise_helpers")
local okUI, GameUI = pcall(require, "game_ui")
if not okUI then
    GameUI = nil
end

local N = vise.native.call
local failures: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): (boolean, ...any)
    local r = table.pack(pcall(N, name, sig, ...))
    if not r[1] then
        local key = name .. ": " .. tostring(r[2])
        if not failures[key] then
            failures[key] = true
            vise.log("leonida_films: " .. key)
        end
    end
    return table.unpack(r, 1, r.n)
end
local function log(s: string)
    vise.log("leonida_films: " .. s)
end
local function handle_buffer(h: string): buffer
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    return b
end

local WALLET = 0x96F2DE61

-- ---------------------------------------------------------------------------
-- Career
-- ---------------------------------------------------------------------------

local function load_num(key: string, default: number): number
    local v = vise.storage.get(key)
    return if type(v) == "number" and v == v then v else default
end
local function load_list(key: string): { { string } } -- "a|b;c|d"
    local raw, out = vise.storage.get(key), {}
    if type(raw) == "string" then
        for rec in string.gmatch(raw, "[^;]+") do table.insert(out, string.split(rec, "|")) end
    end
    return out
end
local function save_list(key: string, list: { { any } })
    local parts = {}
    for _, rec in list do
        local f = {}
        for i, v in rec do f[i] = string.gsub(tostring(v), "[|;]", " ") end
        table.insert(parts, table.concat(f, "|"))
    end
    vise.storage.set(key, table.concat(parts, ";"))
end

local fame = load_num("fame", 0) -- 0..100
local jobs_done = load_num("jobs_done", 0)
local earned = load_num("earned", 0)
local best_pay = load_num("best_pay", 0)
local played = load_num("played", 0) -- seconds with the mod
local rep: { number } = {} -- per studio, -3..5
local cool: { number } = {} -- per studio: no offers until `played` reaches this
for i = 1, 5 do rep[i], cool[i] = load_num("rep" .. i, 0), load_num("cool" .. i, 0) end
local deal: any = nil -- { si, done }: a three-film contract
do
    local si = load_num("deal_studio", 0)
    if si >= 1 and si <= 5 then deal = { si = si, done = load_num("deal_done", 0) } end
end
local history = load_list("history") -- newest first: title, studio, pay, rating
local goals_paid = load_num("goals", 0) -- how many career goals were paid

local function save_career()
    vise.storage.set("fame", fame)
    vise.storage.set("jobs_done", jobs_done)
    vise.storage.set("earned", earned)
    vise.storage.set("best_pay", best_pay)
    vise.storage.set("played", math.floor(played))
    vise.storage.set("goals", goals_paid)
    for i = 1, 5 do
        vise.storage.set("rep" .. i, rep[i])
        vise.storage.set("cool" .. i, math.floor(cool[i]))
    end
    vise.storage.set("deal_studio", if deal ~= nil then deal.si else 0)
    vise.storage.set("deal_done", if deal ~= nil then deal.done else 0)
    save_list("history", history)
end

-- Cash: + pays you, - charges you (never below zero). false: it didn't happen.
local function cash(delta: number): boolean
    if delta < 0 then
        local okb, have = call("VISE::_ADD_CASH", "u32,i64->i64", WALLET, 0)
        if not (okb and type(have) == "number" and have >= -delta) then return false end
    end
    local okc, bal = call("VISE::_ADD_CASH", "u32,i64->i64", WALLET, math.floor(delta))
    return okc and type(bal) == "number" and bal >= 0
end
local function money(n: number): string
    local t = tostring(math.floor(math.abs(n)))
    t = string.gsub(string.reverse(string.gsub(string.reverse(t), "(%d%d%d)", "%1,")), "^,", "")
    return (if n < 0 then "-$" else "$") .. t
end
local function change_rep(si: number, by: number) rep[si] = math.clamp(rep[si] + by, -3, 5) end
local function mood(si: number): string
    local v = rep[si]
    return if v >= 4 then "Любит тебя" elseif v >= 2 then "Недурно к тебе" elseif v >= 0 then "Neutral" elseif v >= -1 then "Annoyed" else "Angry"
end

local TITLES = { { 0, "Unknown" }, { 10, "Newcomer" }, { 30, "Восходящая звезда" }, { 55, "Headliner" }, { 80, "Superstar" } }
local function fame_title(): string
    local t = "Unknown"
    for _, v in TITLES do if fame >= v[1] then t = v[2] end end
    return t
end

-- ---------------------------------------------------------------------------
-- Offers
-- ---------------------------------------------------------------------------

-- where a studio films: the co-star's spot and yours (your middle, 1 m above the floor). Checked in the game, 1.0.2.1
type Set = { place: string, x: number, y: number, z: number, lx: number, ly: number, lz: number }
type Studio = { name: string, min_fame: number, base: number, set: Set }
local STUDIOS: { Studio } = {
    { name = "Neon Keys Media", min_fame = 0, base = 1200, set = { place = "Steamy Studios", x = -1247.7, y = 1.05, z = 2.62, lx = -1248.9, ly = 1.0, lz = 2.62 } },
    { name = "Sunset Strip Studios", min_fame = 10, base = 2000, set = { place = "Jet Set Photography", x = -1675.4, y = 255.6, z = 3.57, lx = -1674.2, ly = 256.6, lz = 3.57 } },
    { name = "Velvet Palm Pictures", min_fame = 30, base = 3500, set = { place = "Мотель «Velvet Palm»", x = -1136.2, y = -965.8, z = 5.31, lx = -1134.6, ly = -965.8, lz = 5.31 } },
    { name = "Starlight Features", min_fame = 55, base = 6000, set = { place = "Особняк Сесилии", x = -1418.9, y = 3362.4, z = 33.72, lx = -1418.9, ly = 3363.9, lz = 33.72 } },
    { name = "Golden Coast Premium", min_fame = 80, base = 10000, set = { place = "Пентхаус Pegassi", x = -14.7, y = -921.9, z = 184.37, lx = -13.1, ly = -921.9, lz = 184.37 } },
}
local SHOOTS = { "романтическая сцена", "съёмка в доме на пляже", "съёмка в люксе отеля", "ночной спецвыпуск",
    "вечеринка у бассейна", "закулисный спецвыпуск" }
type Star = { name: string, model: string, woman: boolean, outfit: number?, cover: number? } -- outfit: one of the model's own
local COSTARS: { Star } = { -- a booking remembers its star by number: add new ones at the end
    { name = "Valentina Ray", model = "0xFBC6586561543E14", woman = true, outfit = 0xBF7DBCEA, cover = 12 },
    { name = "Jade Rivers", model = "0x5937DFEB3631FAB4", woman = true, outfit = 0x13B56228, cover = 13 },
    { name = "Coco Bell", model = "0x8B01C97D337A33A0", woman = true, outfit = 0x67FB0A96, cover = 14 },
    { name = "Mia Santos", model = "0x40022E97995816F1", woman = true, outfit = 0x5B7D71B7, cover = 15 },
    { name = "Axel Stone", model = "0x65A0119E29FDFD3D", woman = false, outfit = 0xEA5E0F7A, cover = 18 },
    { name = "Rafael Dean", model = "0x435EA93D343CEADF", woman = false, outfit = 0xE7640CAA, cover = 19 },
    { name = "Chase Monroe", model = "0x4E3AFE31326EF34F", woman = false, outfit = 0x6B1A931D, cover = 20 },
    { name = "Scarlett Vega", model = "0x42F8BE656D5B90EA", woman = true, outfit = 0xE7640CAA, cover = 16 },
    { name = "Roxy Lane", model = "0x2511F824A75AF21E", woman = true, outfit = 0xDC7E739B, cover = 17 },
    { name = "Marco Steel", model = "0x6BF4635CB7E301F1", woman = false, outfit = 0x4D85D5C8, cover = 21 },
    { name = "Jax Rivera", model = "0xA5899E852304550D", woman = false, outfit = 0x3F4D392B, cover = 22 },
    { name = "Luca Moretti", model = "0x885AFD55813398D7", woman = false, outfit = 0x0CFED7DF, cover = 23 },
    { name = "Naomi Blaze", model = "0xD7BEF0BF9AEDC957", woman = true, outfit = 0xE7640CAA, cover = 26 },
    { name = "Selena Cruz", model = "0x42F8BE656D5B90EA", woman = true, outfit = 0x1D2C68C2, cover = 27 },
    { name = "Bianca Rossi", model = "0x42F8BE656D5B90EA", woman = true, outfit = 0x2D7117FB, cover = 28 },
    { name = "Mei Tanaka", model = "0x99639DB7E96597F0", woman = true, outfit = 0x5B7D71B7, cover = 29 },
    { name = "Vince Romano", model = "0x0EB3DC935D8F5D51", woman = false, outfit = 0xBF7DBCEA, cover = 30 },
    { name = "Tyrell Banks", model = "0x5811C7659F82FBAB", woman = false, outfit = 0x8CBF576E, cover = 31 },
    { name = "Finn Archer", model = "0x91D8F38C82134E06", woman = false, outfit = 0x0DF24A4E, cover = 32 },
    { name = "Diego Fuentes", model = "0xD9A837F1D496EC8B", woman = false, outfit = 0x13B56228, cover = 33 },
}
-- What co-stars think of you (-3..5), and everything about the awards (filled in further down).
local AW: any = { bond = {}, snub = {}, holders = {}, rival_subs = 0, boast = 0, trophies = 0 }
function AW.pid(ci: number): number return if ci <= 12 then ci else ci + 4 end -- a co-star's number at the awards (13-16 are the rivals, Jason and Lucia)
do
    local l = load_list("bonds")
    for i in COSTARS do AW.bond[i] = math.clamp(tonumber(l[i] and l[i][1]) or 0, -3, 5) AW.snub[i] = tonumber(l[i] and l[i][2]) or 0 end
end
function AW.change_bond(i: number, by: number)
    if AW.bond[i] == nil then return end
    AW.bond[i] = math.clamp(AW.bond[i] + by, -3, 5)
    if by < 0 and AW.bond[i] <= -2 then AW.snub[i] = played + 1200 end
    local l = {}
    for k, v in AW.bond do l[k] = { v, math.floor(AW.snub[k]) } end
    save_list("bonds", l)
end
function AW.feeling(i: number): string
    local b = AW.bond[i] or 0
    return if b <= -2 then "Злится на тебя" elseif b < 0 then "Cool" elseif b == 0 then "Новенький(ая) для тебя" elseif b < 3 then "Friendly" elseif b < 5 then "Отличная парочка" else "Inseparable"
end
-- Jason films with women, Lucia with men. Anyone else (a mission character, or not loaded yet) changes nothing.
local as_lucia = vise.storage.get("as_lucia") == true
local function pick_star(): number
    local fit: { number } = {}
    for i, c in COSTARS do
        if c.woman ~= as_lucia and AW.snub[i] <= played then -- someone you let down takes no job with you for a while
            for _ = 1, 3 + math.max(0, AW.bond[i]) do table.insert(fit, i) end -- and friends ask for you
        end
    end
    if #fit == 0 then for i, c in COSTARS do if c.woman ~= as_lucia then table.insert(fit, i) end end end
    return fit[math.random(1, #fit)]
end
local DIRECTOR_MODEL = "0x4754418711B410C1" -- cs_club_vip_guest

-- how long each kind of shoot runs, seconds: shortest, longest
local LENGTHS = { { 90, 150 }, { 120, 210 }, { 120, 210 }, { 150, 240 }, { 120, 180 }, { 60, 120 } }
type Offer = { studio: Studio, si: number, shoot: string, card: number, costar: Star, ci: number, pay: number, asked: boolean, len: number }

local function make_offer(si: number): Offer
    local st = STUDIOS[si]
    local pay = (st.base * (0.85 + math.random() * 0.3) + fame * 40) * (1 + rep[si] * 0.04)
    if deal ~= nil and deal.si == si then pay *= 1.15 end
    local k, ci = math.random(1, #SHOOTS), pick_star()
    local len = math.random(LENGTHS[k][1] // 15, LENGTHS[k][2] // 15) * 15
    pay *= 0.8 + len / 600 -- longer takes pay more
    pay *= 1 + AW.bond[ci] * 0.03 + (if AW.holders[AW.pid(ci)] then 0.1 else 0) -- good company pays, and so does an award winner
    return { studio = st, si = si, shoot = SHOOTS[k], card = k, costar = COSTARS[ci], ci = ci, pay = math.floor(pay / 50 + 0.5) * 50, asked = false, len = len }
end
local offers: { Offer } = {}
local function new_offer(): Offer?
    local open: { number } = {}
    for i, s in STUDIOS do
        if fame >= s.min_fame and played >= cool[i] then table.insert(open, i) end
    end
    if #open == 0 then -- nobody is calling: the studio that forgives you first has a cheaper job, so you are never stuck
        local best = 1
        for i, st in STUDIOS do if fame >= st.min_fame and cool[i] < cool[best] then best = i end end
        local o = make_offer(best)
        o.pay = math.floor(o.pay * 0.7 / 50 + 0.5) * 50
        return o
    end
    local missing: { number } = {}
    for _, i in open do
        local there = false
        for _, o in offers do if o.si == i then there = true break end end
        if not there then table.insert(missing, i) end
    end
    if #missing > 0 then return make_offer(missing[math.random(1, #missing)]) end -- every studio open to you gets a place on the list
    return make_offer(open[math.random(math.max(1, #open - 1), #open)]) -- then mostly the best studio you unlocked
end

local offer_i = 1
local offer_refresh = 0.0

local function fill_offers()
    while #offers < 4 do
        local o = new_offer()
        if o == nil then break end
        table.insert(offers, o :: Offer)
    end
    if deal ~= nil then -- the studio you signed with always has something for you
        for _, o in offers do if o.si == deal.si then return end end
        table.insert(offers, 1, make_offer(deal.si))
        if #offers > 4 then table.remove(offers) end
    end
end
local function refresh_offers()
    table.clear(offers)
    fill_offers()
    offer_i = 1
    offer_refresh = 600 -- new offers every 10 real minutes
end
refresh_offers()

-- ---------------------------------------------------------------------------
-- Messages and controls text
-- ---------------------------------------------------------------------------

local function notify(text: string, seconds: number?)
    log(text)
    if AW.busy ~= nil and AW.busy() then return end -- not during the show
    local g = (vise :: any).gameui
    if g ~= nil and g.hud ~= nil then
        local ok, id = pcall(g.hud, 6, "", text, 0, seconds or 6)
        if ok and id then
            return
        end
    end
    if GameUI ~= nil then
        pcall(GameUI.hint, "LEONIDA FILMS", text, seconds or 7)
    end
end

-- The PS5 pad reaches the game through VODKA, not XInput, so ask the game whether a pad is in use.
local function pad_on(): boolean
    local ok, kbm = pcall(vise.native.call, "PAD::IS_USING_KEYBOARD_AND_MOUSE", "i32->b", 0)
    return ok and kbm == false
end

-- Under VODKA the game says "гусь занят" even on keyboard, so name both.
-- Is VISF ready, and which keys does it listen to? kz-visf-bridge.asi looks and says it every few seconds ("visf:setup").
local SU: any = { got = nil, key = { quick_start = "F8", pad_quick_start = "L1 + крестовина вверх" } }
vise.events.on("visf:setup", function(p: any)
    if type(p) ~= "table" then return end
    SU.got = p
    if type(p.keys) == "table" then SU.key = p.keys end
end)
function SU.named(k: string): string?
    local v = SU.key[k]
    return if type(v) == "string" and v ~= "" then v else nil
end
function SU.start_keys(): string
    local k, p = SU.named("quick_start"), SU.named("pad_quick_start")
    if k ~= nil and p ~= nil then return k .. " на клавиатуре, " .. p .. " на геймпаде" end
    return k or p or "клавиша не назначена, см. «Клавиши» в приложении"
end

-- ---------------------------------------------------------------------------
-- World helpers (same calls as Paparazzi / Ober Driver)
-- ---------------------------------------------------------------------------

-- kziox: a safe place to land a teleport: about `dist` m from the target (your side first, then 7 more directions),
-- on walkable ground (PATH::GET_SAFE_COORD_FOR_PED: not indoors, not water; pavement first) and never on a road
-- (PATH::IS_POINT_ON_ROAD, as Ober does), facing the target. Never inside the target's car or a wall at their exact
-- height, which killed Jason on a "go to" before, and never in traffic.
local function safe_land(tx: number, ty: number, tz: number, dist: number): (number, number, number, number)
    local me = H.player_ped()
    local mx, my = tx + dist, ty
    if me ~= nil then
        local okm, px, py = H.entity_coords(me)
        if okm then
            mx, my = px, py
        end
    end
    local base = math.atan2(my - ty, mx - tx)
    if mx == tx and my == ty then
        base = 0
    end
    local function face(x: number, y: number): number
        return math.atan2(-(tx - x), ty - y) -- radians
    end
    local fallback: { number }? = nil
    for _, turn in { 0, 45, -45, 90, -90, 135, -135, 180 } do
        local a = base + math.rad(turn)
        local ax, ay = tx + math.cos(a) * dist, ty + math.sin(a) * dist
        for _, flags in { 1 + 4 + 8, 4 + 8 } do
            local out = buffer.create(16)
            local ok, found = call("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", ax, ay, tz, true, out, flags)
            if ok and found == true then
                local qx, qy, qz = buffer.readf32(out, 0), buffer.readf32(out, 4), buffer.readf32(out, 8)
                local ddx, ddy = qx - tx, qy - ty
                local qd = math.sqrt(ddx * ddx + ddy * ddy)
                if qd > dist * 0.5 and qd < dist * 3 then
                    local okr, road = call("PATH::IS_POINT_ON_ROAD", "v3->b", qx, qy, qz)
                    if not (okr and road == true) then
                        return qx, qy, qz, face(qx, qy)
                    end
                    if fallback == nil then
                        fallback = { qx, qy, qz }
                    end
                end
            end
        end
    end
    if fallback ~= nil then
        local f = fallback :: { number }
        return f[1], f[2], f[3], face(f[1], f[2])
    end
    local ax, ay = tx + math.cos(base) * dist, ty + math.sin(base) * dist
    return ax, ay, tz + 0.5, face(ax, ay)
end

local function alive(h: string?): boolean
    if h == nil or not vise.native.handle_valid(h) then
        return false
    end
    local oke, ex = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    if not (oke and ex == true) then
        return false
    end
    local okd, dead = call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
    return not (okd and dead == true)
end

local function peds_near(x: number, y: number, z: number, radius: number): { string }
    local out = {}
    local okc, set = call("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
    if not okc then
        return out
    end
    local okn = call("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, radius, set, 1)
    if okn then
        local oks, size = call("ITEMSETS::GET_ITEMSET_SIZE", "i32->i32", set)
        if oks and type(size) == "number" then
            for i = 0, math.min(size, 64) - 1 do
                local oki, item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
                if oki then
                    local okp, ped = call("MISC::_GET_PED_FROM_INDEXED_ITEM", "i32->h", item)
                    if okp and vise.native.handle_valid(ped) then
                        table.insert(out, ped)
                    end
                end
            end
        end
    end
    call("ITEMSETS::DESTROY_ITEMSET", "i32->", set)
    return out
end

local function model_of(h: string): string?
    local ok, m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    return if ok and type(m) == "string" then string.upper(m) else nil
end

local function find_spawned(x: number, y: number, z: number, model: string, taken: { [string]: boolean }): string?
    for _, p in peds_near(x, y, z, 12) do
        if not taken[p] and model_of(p) == string.upper(model) then
            local okm, mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", p)
            if not (okm and mission == true) then
                return p
            end
        end
    end
    return nil
end

-- Peds come from VISE's npc_director: it streams the model in (STREAMING::REQUEST_MODEL) before
-- VISE::_CREATE_PED and hands back the ped. v0.1-0.3 skipped the model request, so nobody appeared
-- ("партнёр так и не явился"). Rent's gangs use the same director on 1.0.2.1.
local okND, NpcDirector = pcall(require, "npc_director")
local cast: any = nil
if okND then
    cast = NpcDirector.Director.new({ auto_cleanup_on_unload = true, default_cleanup_mode = "delete",
        prune_dead_on_tick = false })
else
    vise.log("leonida_films: npc_director missing: " .. tostring(NpcDirector))
end

local function keep(p: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p, true, true)
    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", p, true)
    call("TASK::TASK_STAND_STILL", "h,i32->", p, -1)
end

-- ---------- the co-star's own look ----------
-- VISF takes a partner's clothes off piece by piece, and by the time it puts them back most of her own look is no longer
-- loaded, hair included. So a full copy is kept from her arrival on, and given back once VISF is through.
type Look = { ped: string, coll: number, due: number?, tries: number, given: number }
local look: Look? = nil
-- Let a look go while someone still wears it and she loses her hair again, so it is held until she is gone.
type Held = { ped: string, coll: number?, req: string? }
local held: { Held } = {}
local held_check = 0.0
local function let_held_go(all: boolean)
    for i = #held, 1, -1 do
        local h = held[i]
        if all or not vise.native.handle_valid(h.ped) or #held > 6 and i == 1 then
            if h.coll ~= nil then call("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", h.coll) end
            if h.req ~= nil then call("MISC::_RELEASE_OUTFIT_REQUEST", "h->", h.req) end
            table.remove(held, i)
        end
    end
end
local function drop_look()
    local l = look
    look = nil
    if l ~= nil then table.insert(held, { ped = l.ped, coll = l.coll }) end
end
local function save_look(p: string)
    drop_look()
    local ok, c = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->u32")
    if not ok or type(c) ~= "number" or c % 65536 == 65535 then return end
    local okc, copied = call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,u32->b", p, c)
    local okl, loads = false, false
    if okc and copied == true then okl, loads = call("VISE::_LOAD_OUTFIT_COLLECTION", "u32->b", c) end
    if not (okl and loads == true) then
        call("MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", c)
        log("не удалось сохранить внешний вид партнёра")
        return
    end
    look = { ped = p, coll = c, due = nil, tries = 0, given = 0 }
    log("внешний вид партнёра сохранён")
end
-- A star with a look of her own: ask the game for it, put it on her, and only then keep the copy.
local dressing: { ped: string, req: string, t: number, on: boolean }? = nil
local function dress(p: string, star: Star)
    dressing = nil
    if star.outfit ~= nil then
        local ok, req = call("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", star.model, star.outfit)
        if ok and type(req) == "string" and req ~= string.rep("\0", 16) then
            dressing = { ped = p, req = req, t = 0, on = false }
            table.insert(held, { ped = p, req = req })
            return
        end
        log("обычный наряд недоступен: надето что-то другое")
    end
    save_look(p)
end
local function tick_dressing(dt: number)
    held_check -= dt
    if held_check <= 0 then held_check = 5 let_held_go(false) end
    local d = dressing
    if d == nil then return end
    if not vise.native.handle_valid(d.ped) then dressing = nil return end
    d.t += dt
    if not d.on then
        local ok, ready = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", d.req)
        if ok and ready == true then
            call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", d.ped, d.req, false)
            d.on, d.t = true, 0
        end
    end
    if (d.on and d.t > 0.7) or d.t > 6 then
        dressing = nil
        save_look(d.ped)
    end
end
local function tick_look(dt: number, busy: boolean)
    local l = look
    if l == nil then return end
    if not vise.native.handle_valid(l.ped) then drop_look() return end
    if busy then l.due = nil return end -- a scene is on
    if l.due == nil then return end
    l.due = (l.due :: number) - dt
    if (l.due :: number) > 0 then return end
    l.due = 0.5
    l.tries += 1
    local ok, req = call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "u32->h", l.coll)
    if ok and req ~= nil and req ~= 0 then
        local okh, ready = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", req)
        if okh and ready == true then
            call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", l.ped, req, false)
            l.given += 1
            log("партнёр снова в своём обычном виде")
            l.due = nil
            return
        end
    end
    if l.tries > 20 then l.due = nil log("не удалось загрузить внешний вид партнёра") end
end

local function let_go(p: string?)
    if p == nil or not vise.native.handle_valid(p) then
        return
    end
    call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false)
    call("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", p, false)
    call("TASK::TASK_WANDER_STANDARD", "h,f32,i32->", p, 40000.0, 0)
    if cast ~= nil then
        pcall(cast.release, cast, p)
        return
    end
    call("ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", handle_buffer(p))
end

-- ---------------------------------------------------------------------------
-- The job
-- ---------------------------------------------------------------------------

local function mmss(s: number): string s = math.max(0, math.floor(s)) return string.format("%d:%02d", s // 60, s % 60) end
local free_t: number? = nil -- a scene without a job: how long it has run
local free_goal = math.clamp(load_num("free_goal", 120), 30, 600)
type Job = {
    offer: Offer,
    x: number, y: number, z: number,
    phase: string, -- travel | spawning | ready | filming | wrap
    timer: number,
    costar: string?,
    director: string?,
    blip: number?,
    scene_serial: number,
    scene_time: number,
    stages: number,
}
local job: Job? = nil
local last_serial = -1
local scene_active = false
local scene_stages = 0
local bridge_seen = false

vise.events.on("visf:scene", function(p: any)
    if type(p) ~= "table" then
        return
    end
    bridge_seen = true
    if scene_active ~= (p.active == true) then log("сцена VISF " .. (if p.active == true then "started" else "ended")) end
    if scene_active and p.active ~= true and look ~= nil then look.due, look.tries = 1.8, 0 end -- after VISF's own try (0.3 s)
    scene_active = p.active == true
    if type(p.serial) == "number" then
        last_serial = p.serial
    end
    if type(p.stages) == "number" then
        scene_stages = p.stages
    end
end)

local function end_job(why: string)
    if job == nil then
        return
    end
    local j = job :: Job
    if why ~= "unload" then vise.storage.set("booking", "") end
    if why == "cancelled" or why == "ушёл(ла)" then
        change_rep(j.offer.si, -1)
        cool[j.offer.si] = played + 1200
        if deal ~= nil and deal.si == j.offer.si then
            change_rep(j.offer.si, -1)
            deal = nil
            why ..= ", контракт сорван"
        end
        AW.change_bond(j.offer.ci, -2)
        for i = #offers, 1, -1 do if offers[i].si == j.offer.si then table.remove(offers, i) end end
        fill_offers()
        save_career()
    end
    if j.blip ~= nil and GameUI ~= nil then
        pcall(GameUI.remove_blip, j.blip)
    end
    if GameUI ~= nil and GameUI.map ~= nil and GameUI.map.destination ~= nil then
        pcall(GameUI.map.destination.clear)
    end
    let_go(j.costar)
    let_go(j.director)
    log("работа окончена: " .. why)
    job = nil
end

-- ---------- where each studio films ----------
local own: { [number]: Set } = {} -- a room you gave to a studio instead of its own place
for _, f in load_list("studio_rooms") do
    local n = {}
    for i = 1, 7 do n[i] = tonumber(f[i]) end
    if #f == 7 and #n == 7 and STUDIOS[n[1]] ~= nil then
        own[n[1]] = { place = "Твоя собственная комната", x = n[2], y = n[3], z = n[4], lx = n[5], ly = n[6], lz = n[7] }
    end
end
local function save_own()
    local list = {}
    for si, q in own do
        local f: { any } = { si }
        for _, v in { q.x, q.y, q.z, q.lx, q.ly, q.lz } do table.insert(f, string.format("%.2f", v)) end
        table.insert(list, f)
    end
    save_list("studio_rooms", list)
end
local function set_of(si: number): Set return own[si] or STUDIOS[si].set end
local function photo_of(si: number, else_card: number): number return if own[si] == nil then 6 + si else else_card end
local function ground_under(x: number, y: number, z: number): number?
    local zb, nb = buffer.create(16), buffer.create(16)
    local ok, hit = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, zb, nb)
    return if ok and hit == true then buffer.readf32(zb, 0) else nil
end
local function interior_of(ped: string): number
    local ok, id = call("INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
    return if ok and type(id) == "number" then id else 0
end
local function on_foot(ped: string): boolean
    local ok, v = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false)
    return not (ok and v == true)
end
local function save_room(si: number): string -- what to tell the player
    local me = H.player_ped()
    if me == nil then return "Не сейчас" end
    if not on_foot(me) then return "Сначала выйди из машины" end
    local ok, x, y, z = H.entity_coords(me)
    local id = interior_of(me)
    log(string.format("save room: interior %d at %.1f %.1f %.1f", id, x or 0, y or 0, z or 0))
    if not ok then return "Не сейчас" end
    if id == 0 then return "Сначала зайди в здание" end
    local okf, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", me)
    if not (okf and type(fx) == "number" and type(fy) == "number") then return "Не сейчас" end
    local cx, cy = x + fx * 1.6, y + fy * 1.6
    local mine, theirs = ground_under(x, y, z + 0.4), ground_under(cx, cy, z + 0.4)
    if mine == nil or theirs == nil or math.abs(mine - theirs) > 0.3 then return "Встань на открытом ровном месте" end
    own[si] = { place = "Твоя собственная комната", x = cx, y = cy, z = z + (theirs - mine), lx = x, ly = y, lz = z }
    save_own()
    return STUDIOS[si].name .. " съёмок здесь сейчас"
end

-- Going to a room: you are held in place until its floor is there, and brought back if it doesn't load.
local warp: any = nil
local outside: { number }? = nil -- where you stood before the crew let you in
do
    local f = load_list("outside")[1]
    local x, y, z = tonumber(f and f[1]), tonumber(f and f[2]), tonumber(f and f[3])
    if x ~= nil and y ~= nil and z ~= nil then outside = { x, y, z } end
end
local function set_outside(o: { number }?)
    outside = o
    save_list("outside", if o == nil then {} else { { string.format("%.2f", o[1]), string.format("%.2f", o[2]), string.format("%.2f", o[3]) } })
end
local kept, kept_out = 0, 0.0 -- the interior held in memory, and for how long you have been out of it
local door_rest = 0.0 -- no letting in again for this long
local function hold(ped: string, on: boolean) call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, on) end
local function let_interior_go()
    if kept ~= 0 then call("INTERIOR::UNPIN_INTERIOR", "i32->", kept) kept = 0 end
end
local function warp_to(land: { number }, tx: number, ty: number, out: boolean?): boolean
    local me = H.player_ped()
    if me == nil or warp ~= nil then return false end
    if not on_foot(me) then notify("Сначала выйди из машины.", 4) return false end
    local ok, x, y, z = H.entity_coords(me)
    if not ok then return false end
    if out ~= true and interior_of(me) == 0 then set_outside({ x, y, z }) end
    warp = { t = 0, x = land[1], y = land[2], z = land[3], out = out == true, back = { x, y, z },
        h = if out == true then 0 else math.atan2(-(tx - land[1]), ty - land[2]) } -- radians
    H.teleport_entity(me, land[1], land[2], land[3], warp.h)
    hold(me, true)
    return true
end
-- You work here: while you are in a studio, or at its door with a job, nobody treats you as a trespasser.
local guest = false
local function set_guest(on: boolean)
    local me = H.player_ped()
    if me == nil then return end
    if on ~= guest then log(if on then "вас здесь ждут: люди и полиция вас не трогают" else "всё как обычно: люди и полиция снова реагируют на вас") end
    guest = on
    call("PLAYER::SET_EVERYONE_IGNORE_PLAYER", "h,b->", me, on)
    call("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", me, on)
end
local guest_check = 0.0
local function tick_guest(dt: number)
    guest_check -= dt
    if guest_check > 0 then return end
    guest_check = 0.5
    local me = H.player_ped()
    if me == nil then return end
    local ok, x, y, z = H.entity_coords(me)
    if not ok then return end
    local here = false
    local jb = job :: any
    if warp ~= nil and not warp.out or (AW.busy ~= nil and AW.busy()) then here = true
    elseif jb ~= nil and jb.land ~= nil and (jb.x - x) ^ 2 + (jb.y - y) ^ 2 < 35 * 35 then here = true -- at the door, with a job
    elseif interior_of(me) ~= 0 then
        for si in STUDIOS do
            if fame >= STUDIOS[si].min_fame then
                local q = set_of(si)
                if (q.lx - x) ^ 2 + (q.ly - y) ^ 2 < 35 * 35 and math.abs(q.lz - z) < 8 then here = true break end
            end
        end
    end
    if here or guest then set_guest(here) end -- set again each time: the game or a new character can clear it
end

-- ---------- the studio's doors ----------
-- A studio you work for doesn't lock you out: its doors are unlocked, and with a job booked they swing open when you walk up.
-- The game keeps one list of all its doors; where it is and what a record looks like is in VISE's notes (world-doors-1.0.2.1).
-- The list is only read, with VISE's checked reads; unlocking and opening go through the game's own calls.
-- Reading it costs time, so it is read once per studio, a crumb per frame, and the studio's doors are remembered for good:
-- a door keeps its number. From then on nothing is read any more.
local tick_doors: (number) -> ()
do
    type Door = { id: string, x: number, y: number, z: number, home: boolean, tries: number, rest: number, swung: number, goes: number, done: boolean, told: boolean }
    local r8, r16, r32 = buffer.readu8, buffer.readu16, buffer.readu32
    local function read(at: number, n: number): buffer? return (vise :: any).memory.read(at, n) end
    local function ptr(b: buffer, o: number): number return r32(b, o + 4) * 4294967296 + r32(b, o) end
    local LIST_TYPE = 0xABC4750 -- how far into the game the type of its lists of people sits
    local t, look_at = 0.0, 0.0
    local place, doors = "", {} :: { Door } -- the studio whose doors are at hand
    local scan: any = nil -- a read under way
    local scans: { [string]: boolean } = {}
    local unlocked = 0
    local function key_of(q: Set): string return string.format("doors2_%.0f_%.0f", q.x, q.y) end
    local function add(id: string, x: number, y: number, z: number, q: Set)
        table.insert(doors, { id = id, x = x, y = y, z = z, home = (x - q.x) ^ 2 + (y - q.y) ^ 2 < 14 * 14 and math.abs(z - q.z) < 4, tries = 0, rest = 0, swung = -99, goes = 0, done = false, told = false })
    end
    -- the first list of people the game hands out points back into the game, and so to its start
    local function start_scan(me: string)
        local cell = buffer.create(64)
        if not call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", me, cell, -1) or ptr(cell, 0) < 0x10000 then return end
        local head = read(ptr(cell, 0), 8)
        local base = if head ~= nil then ptr(head, 0) - LIST_TYPE else 0
        if base < 0x10000 or base % 0x1000 ~= 0 then log("двери: список игры не найден") return end
        local m, h, p = read(base, 2), read(base + 0x7C22880, 16), read(base + 0xABBE2E8, 8)
        if m == nil or h == nil or p == nil or r16(m, 0) ~= 0x5A4D then log("двери: список игры не найден") return end
        local q = read(ptr(p, 0), 16)
        local groups, count = r32(h, 0), r32(h, 4)
        if q == nil or groups < 16 or groups > 1024 or bit32.band(groups, groups - 1) ~= 0 or count == 0 or count > groups * 16 then log("двери: список игры выглядит иначе") return end
        scan = { at = ptr(h, 8), groups = groups, g = 0, recs = {}, k = 0, items = ptr(q, 0), size = r32(q, 8), cap = r32(q, 12), found = {} }
        if scan.size < 0x80 or scan.size > 0x400 then scan = nil end
    end
    local function scan_on(q: Set): boolean -- true: done
        local c = scan
        if c.g < c.groups then -- 15 groups in one read
            local n = math.min(15, c.groups - c.g)
            local b = read(c.at + c.g * 0x110, n * 0x110)
            if b == nil then c.found = nil return true end
            for g = 0, n - 1 do
                for i = 0, 15 do
                    local o = g * 0x110
                    if r8(b, o + i) < 128 then table.insert(c.recs, { r32(b, o + 16 + i * 16), r32(b, o + 20 + i * 16), ptr(b, o + 24 + i * 16) }) end
                end
            end
            c.g += n
            return false
        end
        for _ = 1, 2 do
            c.k += 1
            local r = c.recs[c.k]
            if r == nil then return true end
            local b = read(r[3] + 0x10, 0x20)
            if b ~= nil and r32(b, 0) == r[1] and r32(b, 4) == r[2] then
                local obj = r32(b, 0x1C)
                local idx = bit32.band(obj, 0x1FFFF)
                if obj ~= 0x1FFFF and idx < c.cap then
                    local o = read(c.items + idx * c.size + 0x70, 16)
                    if o ~= nil then -- a spot is kept as a 32 m tile and the place in it
                        local x, y, z = buffer.readf32(o, 0) + buffer.readi16(o, 12) * 32, buffer.readf32(o, 4) + buffer.readi16(o, 14) * 32, buffer.readf32(o, 8)
                        if (x - q.x) ^ 2 + (y - q.y) ^ 2 < 40 * 40 then table.insert(c.found, { string.format("0x%08X%08X", r[2], r[1]), x, y, z }) end
                    end
                end
            end
        end
        return false
    end
    local function near_studio(x: number, y: number, z: number): (Set?, boolean)
        local j = job :: any
        if j ~= nil and j.land ~= nil and (j.x - x) ^ 2 + (j.y - y) ^ 2 < 45 * 45 then return set_of(j.offer.si), true end
        for si, st in STUDIOS do
            local q = set_of(si)
            if fame >= st.min_fame and (q.x - x) ^ 2 + (q.y - y) ^ 2 < 45 * 45 and math.abs(q.z - z) < 30 then return q, false end
        end
        return nil, false
    end
    local function look(d: Door, x: number, y: number, z: number, working: boolean)
        local away = math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2)
        local close = away < 5 and math.abs(d.z - z) < 3
        if away > 8 then d.done = false end -- you left: it opens again next time you come
        if t < d.rest or not (d.home or close) then return end -- a neighbour's door only when you stand at it
        local ok, locked = call("OBJECT::_IS_LOCKED_DOOR", "u64->b", d.id)
        if not ok then d.rest = t + 60 return end
        if locked == true then
            d.tries += 1
            d.rest = t + (if d.tries <= 6 then 0.5 else 15)
            if d.tries % 3 == 0 then call("OBJECT::_SET_DOOR_LOCK_STATE", "u64,i32->", d.id, 0)
            else call("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", d.id, true, 1, 0, 0) end
            if d.tries == 6 then log(string.format("дверь в %.0f м осталась заперта", away)) end
            return
        end
        d.rest = t + 1
        if d.tries > 0 and not d.told then
            d.told = true
            unlocked += 1
            if unlocked <= 12 then log(string.format("%s дверь открыта, %.0f м", if d.home then "studio" else "nearby", away)) end
        end
        if working and d.home and not scene_active and close and not d.done and t - d.swung > (if d.goes > 0 then 4 else 12) then
            local okr, open = call("OBJECT::_GET_DOOR_OPEN_RATIO", "u64->f32", d.id)
            if okr and type(open) == "number" and math.abs(open) < 0.5 then
                -- a door can swing to one side only: first the side it already leans to, then the other; after 4 goes it is let be
                d.swung = t
                d.goes += 1
                if d.goes <= 4 then
                    local side = if open < -0.02 then -1 else 1
                    if d.goes % 2 == 0 then side = -side end
                    call("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", d.id, side, false, 2)
                    log(string.format("двери студии велели открыться, сторона %d (%.0f м, было %.2f)", side, away, open))
                end
            elseif okr and type(open) == "number" and d.goes > 0 then
                d.goes, d.done = 0, true -- opened once per visit, or it would flap while you stand there
                d.swung = t
                log(string.format("дверь студии открыта (%.2f)", open))
            end
        end
    end
    tick_doors = function(dt: number)
        t += dt
        if warp ~= nil or t < look_at then return end
        local me = H.player_ped()
        if me == nil then return end
        local ok, x, y, z = H.entity_coords(me)
        if not ok then return end
        local q, working = near_studio(x, y, z)
        if q == nil then look_at = t + 2 scan = nil place = "" doors = {} return end
        local key = key_of(q)
        if key ~= place then
            place, doors, scan = key, {}, nil
            for _, f in load_list(key) do
                local dx, dy, dz = tonumber(f[2]), tonumber(f[3]), tonumber(f[4])
                if dx ~= nil and dy ~= nil and dz ~= nil and #f[1] == 18 then add(f[1], dx, dy, dz, q) end
            end
            if #doors > 0 then log(string.format("двери: здесь известно %d", #doors)) end
        end
        if #doors == 0 and scan == nil and not scans[key] and not scene_active and (vise :: any).memory ~= nil then
            scans[key] = true
            start_scan(me)
        end
        if scan ~= nil then
            if not scan_on(q) then return end
            local found = scan.found
            scan = nil
            if found ~= nil and #found > 0 then
                local home, list = 0, {}
                for _, f in found do
                    add(f[1], f[2], f[3], f[4], q)
                    if doors[#doors].home then home += 1 end
                    table.insert(list, { f[1], string.format("%.2f", f[2]), string.format("%.2f", f[3]), string.format("%.2f", f[4]) })
                end
                if home > 0 then save_list(key, list) end
                log(string.format("doors: %d of the studio and %d around it, remembered", home, #doors - home))
            else
                log("двери: здесь ничего не найдено")
            end
            return
        end
        look_at = t + 0.25
        for _, d in doors do look(d, x, y, z, working) end
    end
end

-- ---------- your co-star on the map, and on the set ----------
-- One dot: first the mark where your co-star waits, then the co-star. The old dot goes only once the new one is there.
-- The game makes no dot for a person on 1.0.2.1 (MAP::BLIP_ADD_FOR_ENTITY gives nothing), so a pink one is moved along.
-- It shows the co-star's face in a pink ring; a plain pink marker if the picture can't be made.
local rings: { [number]: number } = {}
local function ring_of(star: Star): number?
    local c = star.cover or 0
    if rings[c] ~= nil then return rings[c] end
    local ok, sprite, why = pcall(function()
        return GameUI.map.sprite("films_face" .. c, { image = "leonida_films/face" .. c .. ".png", shape = "circle", fit = "cover", rim = 14, rim_color = 0xFF4FA3 })
    end)
    if not (ok and type(sprite) == "number") then log("no face for the map: " .. tostring(if ok then why else sprite)) sprite = nil end
    local oks, st, why2 = pcall(function()
        return GameUI.map.style("films_star" .. c, if sprite ~= nil then { sprite = sprite, size = 1.6 } else { sprite_color = 0xFF4FA3, size = 1.3 })
    end)
    if oks and type(st) == "number" then rings[c] = st return st end
    log("нет розовой метки: " .. tostring(if oks then why2 else st))
    return nil
end
local function put_dot(j: Job, on_star: boolean)
    if GameUI == nil then return end
    local name, x, y, z = j.offer.costar.name, j.x, j.y, j.z
    if on_star then
        local okc, cx, cy, cz = H.entity_coords(j.costar :: string)
        if okc then x, y, z = cx, cy, cz end
    end
    local text = if on_star then name else name .. ", " .. j.offer.studio.name
    local ok, id, why = pcall(GameUI.map.blip, { x = x, y = y, z = z }, { text = text, style = if on_star then ring_of(j.offer.costar) else nil })
    if not (ok and type(id) == "number") then ok, id, why = pcall(GameUI.map.blip, { x = x, y = y, z = z }) end
    if not (ok and type(id) == "number") then log("нет точки на карте: " .. tostring(why or id)) return end
    if j.blip ~= nil and j.blip ~= id then
        if on_star then pcall(GameUI.map.destination.clear) end -- you have arrived
        pcall(GameUI.remove_blip, j.blip)
    end
    j.blip = id
    ;(j :: any).dot = on_star
    if on_star then log(name .. " на твоей карте, в розовом кольце") else pcall(GameUI.map.destination.set_blip, id) end
end
local dot_t = 0.0
local function move_dot(j: Job, dt: number)
    dot_t -= dt
    if dot_t > 0 or (j :: any).dot ~= true or j.blip == nil or j.costar == nil or not vise.native.handle_valid(j.costar) then return end
    dot_t = 0.25
    local ok, x, y, z = H.entity_coords(j.costar :: string)
    if ok then call("MAP::SET_BLIP_COORDS", "i32,v3->b", j.blip, x, y, z) end
end
-- Between scenes your co-star waits. VISF gives nobody an order to wait afterwards, so it is given again, and someone who
-- strayed is put back on the mark.
local function mind_costar(j: Job, dt: number)
    local x = j :: any
    if scene_active then x.mind, x.after = 0, true return end
    x.mind = (x.mind or 0) + dt
    if x.mind < (if x.after then 2.6 else 1) then return end -- 2.6 s: after the clothes are back on
    x.mind = 0
    local p = j.costar :: string
    local ok, px, py, pz = H.entity_coords(p)
    if not ok then return end
    local off = math.sqrt((px - j.x) ^ 2 + (py - j.y) ^ 2)
    local moved = x.px ~= nil and (px - x.px) ^ 2 + (py - x.py) ^ 2 > 0.25
    if off > 6 or math.abs(pz - j.z) > 3 then
        H.teleport_entity(p, j.x, j.y, j.z)
        keep(p)
        log(string.format("партнёр отвлёкся на %.0f м: возвращён на место", off))
        px, py = j.x, j.y
    elseif x.after or moved then
        keep(p)
    end
    x.after, x.px, x.py = false, px, py
end

local function leave_studio()
    local o = outside
    if o ~= nil and warp_to(o, 0, 0, true) then set_outside(nil) door_rest = 25 end
end
local function tick_warp(dt: number)
    door_rest = math.max(0, door_rest - dt)
    local me = H.player_ped()
    if me == nil then return end
    if warp == nil then
        if kept ~= 0 then -- let the building go once you are well out of it
            kept_out = if interior_of(me) == 0 then kept_out + dt else 0
            if kept_out > 20 then let_interior_go() end
        end
        return
    end
    warp.t += dt
    call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", warp.x, warp.y, warp.z)
    if warp.t > 1 and not warp.out and not warp.asked then
        local ok, id = call("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", warp.x, warp.y, warp.z)
        if ok and type(id) == "number" and id > 0 then
            warp.asked = true
            if id ~= kept then
                let_interior_go()
                kept, kept_out = id, 0
                call("INTERIOR::PIN_INTERIOR_IN_MEMORY", "i32->", id)
                call("INTERIOR::SET_INTERIOR_ACTIVE", "i32,b->", id, true)
            end
        end
    end
    if warp.t > 1.5 then
        local g = ground_under(warp.x, warp.y, warp.z + 0.4)
        if g ~= nil and math.abs(g - (warp.z - 1)) < 0.7 and (warp.out or interior_of(me) ~= 0) then
            hold(me, false)
            log(string.format("%s через %.1f с", if warp.out then "снаружи" else "в студии", warp.t))
            warp = nil
            return
        end
    end
    if warp.t > 15 then
        local was = warp
        warp = nil
        hold(me, false)
        if was.out then return end
        local b = was.back
        H.teleport_entity(me, b[1], b[2], b[3])
        set_outside(nil)
        door_rest = 60
        log("студия не загрузилась: возвращён назад")
        notify("Студия сейчас не открыта. Попробуй через минуту или отмени в приложении.", 6)
    end
end

local function book(o: Offer, x: number, y: number, z: number, exact: boolean, land: { number }?)
    job = {
        offer = o, x = x, y = y, z = z, phase = "travel", timer = 0,
        costar = nil, director = nil, blip = nil, scene_serial = -1, scene_time = 0, stages = 0,
    }
    local j = job :: Job
    ;(j :: any).exact = exact
    ;(j :: any).land = land
    put_dot(j, false)
    save_list("booking", { { o.si, o.card, o.ci, o.pay, string.format("%.2f", x), string.format("%.2f", y), string.format("%.2f", z), if exact then 1 else 0, o.len,
        if land ~= nil then string.format("%.2f", land[1]) else "", if land ~= nil then string.format("%.2f", land[2]) else "", if land ~= nil then string.format("%.2f", land[3]) else "" } })
end
local function accept(o: Offer): boolean
    if job ~= nil then
        notify("У тебя уже забронирована съёмка. Открой приложение и сначала отмени её.", 5)
        return false
    end
    local q = set_of(o.si)
    book(o, q.x, q.y, q.z, true, { q.lx, q.ly, q.lz })
    local luck = math.random() -- now and then something happens on the set
    ;(job :: any).twist = if luck < 0.14 then "late" elseif luck < 0.30 then "more" elseif luck < 0.40 then "boss" else nil
    local at = table.find(offers, o)
    if at ~= nil then table.remove(offers, at) end
    fill_offers()
    offer_i = 1
    notify(string.format("Забронировано: %s, %s с %s, %s. Студия на твоей карте: %s.", o.studio.name, o.shoot, o.costar.name, money(o.pay), q.place), 7)
    return true
end
local function restore_booking() -- the shoot you had booked when the game closed
    local b = load_list("booking")[1]
    if b == nil or #b < 8 or job ~= nil then return end
    local n: { number } = {}
    for i, v in b do n[i] = tonumber(v) or 0 end
    if STUDIOS[n[1]] == nil or SHOOTS[n[2]] == nil or COSTARS[n[3]] == nil then return end
    if COSTARS[n[3]].woman == as_lucia then n[3] = pick_star() end
    if tonumber(b[10]) ~= nil then -- a studio job: the studio's spots as they are now
        local q = set_of(n[1])
        n[5], n[6], n[7], n[10], n[11], n[12] = q.x, q.y, q.z, q.lx, q.ly, q.lz
    end
    book({ studio = STUDIOS[n[1]], si = n[1], shoot = SHOOTS[n[2]], card = n[2], costar = COSTARS[n[3]], ci = n[3], pay = n[4], asked = true, len = math.clamp(n[9] or 120, 30, 600) }, n[5], n[6], n[7], n[8] == 1,
        if tonumber(b[10]) ~= nil and tonumber(b[11]) ~= nil and tonumber(b[12]) ~= nil then { n[10], n[11], n[12] } else nil)
    log("бронь съёмки восстановлена")
end

-- Who are you playing? On a switch, the offers and a job nobody has turned up for yet get a co-star who fits.
local who_check = 0.0
local function tick_who(dt: number)
    who_check -= dt
    if who_check > 0 then return end
    who_check = 1
    local ok, h = call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    if not ok or (h ~= 0x072B3FF4 and h ~= 0xD058819F) then return end
    local lucia = h == 0xD058819F
    if lucia == as_lucia then return end
    as_lucia = lucia
    vise.storage.set("as_lucia", lucia)
    log("играешь за " .. (if lucia then "Лючия: партнёры — мужчины" else "Джейсон: партнёрши — женщины"))
    local function fix(o: Offer)
        if o.costar.woman == as_lucia then
            o.ci = pick_star()
            o.costar = COSTARS[o.ci]
        end
    end
    for _, o in offers do fix(o) end
    if job ~= nil and (job :: Job).phase == "travel" then
        local j = job :: Job
        if j.offer.costar.woman == as_lucia then
            fix(j.offer)
            local b = load_list("booking")[1]
            if b ~= nil then b[3] = tostring(j.offer.ci) save_list("booking", { b }) end
            notify("Новый партнёр для твоей съёмки: " .. j.offer.costar.name .. ".", 5)
        end
    end
end

local post_video_fwd: ((Job, number) -> ())? = nil
local function wrap_up(j: Job)
    vise.storage.set("booking", "") -- done: it must not come back after a restart
    local secs = j.scene_time
    local take = math.clamp(secs / j.offer.len, 0.2, 1.0) -- a full take is as long as the job says
    local x = j :: any
    local variety = 1 + math.min(5, j.stages) * (if x.twist == "boss" then 0.16 else 0.08) -- up to +40% for 5+ stage changes, double with the producer watching
    if x.twist == "late" then variety *= 1.1 end
    local extra_take = x.twist == "more" and secs >= j.offer.len + 30
    if extra_take then variety *= 1.25 end
    local fame_bonus = 1 + fame / 200
    local pay = math.floor(j.offer.pay * take * variety * fame_bonus / 10 + 0.5) * 10
    local paid = cash(pay)
    local gain = math.floor(2 + take * 3 + math.min(5, j.stages) * 0.6 + 0.5)
    fame = math.min(100, fame + gain)
    jobs_done += 1
    if paid then
        earned += pay
        best_pay = math.max(best_pay, pay)
    end
    local si = j.offer.si
    local good = take >= 0.75
    change_rep(si, if good then 1 else 0)
    local was = AW.feeling(j.offer.ci)
    AW.change_bond(j.offer.ci, if take >= 0.95 then 1 elseif take < 0.6 then -1 else 0)
    if AW.film ~= nil then x.film, x.likes = AW.film(j, take) end
    local extra = ""
    if deal ~= nil and deal.si == si then
        deal.done += 1
        if deal.done >= 3 then
            local bonus = j.offer.studio.base * 2
            if cash(bonus) then earned += bonus end
            extra = string.format(" Контракт завершён: бонус %s!", money(bonus))
            deal = nil
        end
    end
    table.insert(history, 1, { j.offer.shoot .. " с " .. j.offer.costar.name, j.offer.studio.name, pay, if take >= 1 and j.stages >= 4 then "Perfect" elseif good then "Good" else "Short" })
    while #history > 12 do table.remove(history) end
    save_career()
    if post_video_fwd ~= nil then
        (post_video_fwd :: (Job, number) -> ())(j, take)
    end
    local rating = if take >= 1 and j.stages >= 4 then "\"Снято — идеально!\""
        elseif take >= 0.75 then "\"Хороший дубль, годится.\""
        else "\"Коротко, но сойдёт.\""
    if extra_take then extra ..= " Дополнительные 30 секунд заплатили на 25% больше." end
    if AW.feeling(j.offer.ci) ~= was then extra ..= string.format(" %s: %s.", j.offer.costar.name, string.lower(AW.feeling(j.offer.ci))) end
    if x.film ~= nil then extra ..= " Твой фильм называется " .. x.film .. "." end
    notify(string.format("%s %s заплатили тебе %s%s. Слава +%d (%s).%s", rating, j.offer.studio.name, money(pay),
        if paid then "" else " (выплата не прошла — см. лог)", gain, fame_title(), extra), 8)
end

local function tick_job(j: Job, dt: number)
    j.timer += dt
    local me = H.player_ped()
    if me == nil then
        return
    end
    local okm, mx, my = H.entity_coords(me)
    local d = if okm then math.sqrt((mx - j.x) ^ 2 + (my - j.y) ^ 2) else 9999

    local land = (j :: any).land
    if land ~= nil and (j.phase == "travel" or j.phase == "ready") and warp == nil and door_rest <= 0 and d < 35 and interior_of(me) == 0 then
        if on_foot(me) then
            (j :: any).door = ((j :: any).door or 0) + dt
            local _, _, _, my_z = H.entity_coords(me)
            if (j :: any).door > (if math.abs((my_z or 0) - land[3]) > 5 then 1.5 else 15) then
                (j :: any).door = 0
                door_rest = 20
                if warp_to(land, j.x, j.y) then notify("Съёмочная группа вас пропускает.", 3) end
            end
        elseif not (j :: any).park then
            (j :: any).park = true
            notify("Ты у студии. Выйди из машины — и группа вас пропустит.", 5)
        end
    else
        (j :: any).door = 0
    end
    if j.phase == "travel" then
        (j :: any).dist = d
        local near = d < 120
        if (j :: any).land ~= nil then -- indoors: only once you are in the room, or the co-star would fall through a floor that isn't there yet
            local _, _, _, mz = H.entity_coords(me)
            near = warp == nil and d < 14 and math.abs((mz or 0) - j.z) < 2.5 and interior_of(me) ~= 0
        end
        if near and (j :: any).twist == "late" and ((j :: any).late or 25) > 0 then
            local x = j :: any
            if x.late == nil then x.late = 25 notify(string.format("Режиссёр: \"%s застрял в пробке. Полминуты! Добавлю 10%% за ожидание.\"", j.offer.costar.name), 7) end
            x.late -= dt
            near = false
        end
        if near then
            j.phase, j.timer = "spawning", 0
            local h = if okm then math.atan2(-(mx - j.x), my - j.y) else 0 -- looking at you, in radians
            local function spawn(model: string, x: number, y: number, what: string, got: (string) -> (), snap: boolean?)
                if cast == nil then
                    return
                end
                -- a spot taken from where a real person stands already has the right height; snapping it
                -- picks the highest surface there and can put the co-star on a roof
                cast:spawn_async({ model = model, x = x, y = y, z = j.z, heading = h,
                    snap_ground = if snap ~= nil then snap else not (j :: any).exact,
                    mission_entity = true, block_non_temp_events = true, behavior = "none", tag = "films",
                    timeout_ms = 8000 }, function(ped: string?, err: string?)
                    if ped == nil then
                        log(what .. " не появился(ась): " .. tostring(err))
                        return
                    end
                    if job ~= j then
                        pcall(cast.delete, cast, ped)
                        return
                    end
                    got(ped)
                end)
            end
            log(string.format("труппа вызвана на площадку (%.0f м)", d))
            spawn(j.offer.costar.model, j.x, j.y, "co-star", function(p)
                log("партнёр " .. j.offer.costar.name .. " на площадке")
                j.costar = p
                keep(p)
                dress(p, j.offer.costar)
            end)
            -- the director stands 14 m off: VISF starts the scene with the NEAREST person within 10 m of you,
            -- so he must be out of that range when you stand next to your co-star
            if (j :: any).land == nil then -- in a room he directs over the phone: no space to keep him out of the way
            spawn(DIRECTOR_MODEL, j.x + 14.0, j.y + 1.0, "director", function(p)
                log("режиссёр на площадке")
                j.director = p
                keep(p)
            end, true)
            end
        end
    elseif j.phase == "spawning" then
        -- the director's callbacks fill j.costar / j.director
        if j.costar ~= nil and dressing == nil and (j.director ~= nil or j.timer > 10 or (j :: any).land ~= nil) then
            j.phase, j.timer = "ready", 0
            log("площадка готова")
            put_dot(j, true)
        elseif j.timer > 20 then
            notify("Съёмка сорвалась — партнёр так и не явился. Ничего страшного.", 5)
            end_job("появление не удалось")
        end
    elseif j.phase == "ready" then
        if not alive(j.costar) then
            local x = j :: any -- taken away by the game: called back, the job goes on
            x.lost = (x.lost or 0) + 1
            if x.lost > 3 then
                notify("Партнёр не смог прийти. Съёмка отменяется, без потерь.", 5)
                end_job("партнёр пропал(а)")
                return
            end
            log("партнёр пропал(а): звоним снова")
            let_go(j.director)
            j.costar, j.director, j.phase, j.timer = nil, nil, "travel", 0
            x.told = nil
            put_dot(j, false)
            return
        end
        mind_costar(j, dt)
        -- the director turns to watch you every 2 s (not every frame: that restarts his task each tick)
        if j.director ~= nil and alive(j.director) and math.floor(j.timer / 2) ~= math.floor((j.timer - dt) / 2) then
            call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", j.director :: string, me, 2000, 0, 0, 0)
        end
        if d < 15 and not (j :: any).told then
            (j :: any).told = true
            if not bridge_seen or SU.problem() ~= nil then
                log("VISF не запущен или отсутствует kz-visf-bridge.asi")
                local bad = SU.problem()
                notify("VISF не готов" .. (if bad ~= nil then ": " .. bad.short else "") .. ". Открой Leonida Films > Съёмка > Проверка готовности.", 10)
            end
            notify(string.format("Режиссёр: \"Места! Встреть %s. Встань прямо рядом, потом начни сцену (%s).\"",
                j.offer.costar.name, SU.start_keys()), 9)
            if (j :: any).twist == "boss" then (j :: any).boss = 10 end
        end
        if (j :: any).boss ~= nil then
            (j :: any).boss -= dt
            if (j :: any).boss <= 0 then (j :: any).boss = nil notify("Режиссёр: \"Продюсер сегодня смотрит. Разнообразие платится вдвойне!\"", 6) end
        end
        if scene_active and last_serial ~= j.scene_serial and d < 20 then
            j.scene_serial = last_serial
            j.phase, j.timer = "filming", 0
            j.scene_time, j.stages = 0, 0
            ;(j :: any).base, (j :: any).wait, (j :: any).said = 0, nil, 0
            notify(string.format("Режиссёр: \"...и МОЦО! Мне нужно %s этого.\"", mmss(j.offer.len)), 5)
        end
        if d > 400 then -- not a take yet: the crew waits, the booking stays
            log("ты ушёл(ла) до первого дубля: бронь остаётся")
            let_go(j.director)
            if cast ~= nil and j.costar ~= nil then pcall(cast.delete, cast, j.costar) end
            j.costar, j.director, j.phase, j.timer = nil, nil, "travel", 0
            ;(j :: any).told = nil
            put_dot(j, false)
        end
    elseif j.phase == "filming" then
        if scene_active then
            local x = j :: any
            if x.wait ~= nil then -- going on after a stop
                x.wait, x.base = nil, j.stages
                notify("Режиссёр: \"Хорошо, снимаем дальше!\"", 3)
            end
            local before = j.scene_time
            j.scene_time += dt
            j.stages = x.base + scene_stages
            local len = j.offer.len
            local function passed(t: number): boolean return before < t and j.scene_time >= t end
            if passed(len) then notify(if x.twist == "more" then "Режиссёр: \"Понял! Но мне это нравится. Ещё 30 секунд — и добавлю 25%.\"" else "Режиссёр: \"Понял! Заканчивай, когда захочешь.\"", 7)
            elseif x.twist == "more" and passed(len + 30) then notify("Режиссёр: \"ВОТ это — то самое. Заканчивай, когда захочешь.\"", 6)
            elseif passed(len - 15) then notify("Режиссёр: \"Ещё 15 секунд...\"", 4)
            elseif len >= 120 and passed(len / 2) then notify("Режиссёр: \"Половина пройдена, выглядишь отлично.\"", 4) end
        elseif j.scene_time >= j.offer.len or d > 60 or not alive(j.costar) then
            notify("Режиссёр: \"СТОП!\"", 2)
            wrap_up(j)
            j.phase, j.timer = "wrap", 0
        else -- stopped too early: 3 minutes to go on, 25 s if you walk away
            mind_costar(j, dt)
            local x = j :: any
            if x.wait == nil then
                x.wait = 180
                notify(string.format("Режиссёр: \"Подожди, мне ещё нужно %s! Начни заново или обрезаем здесь.\"", mmss(j.offer.len - j.scene_time)), 7)
            end
            x.wait -= if d > 15 then dt * 7 else dt
            if x.wait <= 0 then
                notify("Режиссёр: \"СТОП!\"", 2)
                wrap_up(j)
                j.phase, j.timer = "wrap", 0
            end
        end
    elseif j.phase == "wrap" then
        if alive(j.costar) then mind_costar(j, dt) end
        if j.timer > 20 then
            end_job("wrapped")
        end
    end
end


-- ---------------------------------------------------------------------------
-- Afterdark: your channel. A finished shoot arrives as a new video; you choose the price and when it goes out, and can
-- promote it. Views bring subscribers and money while you play.
-- ---------------------------------------------------------------------------

type Video = { title: string, studio: string, age: number, peak: number, tail: number, likes_pct: number,
    views: number, card: number, out: boolean, price: number, boost: number, promo: number, promos: number,
    len: number, looks: number, place: string, edit: number } -- take in seconds, position changes, where, seconds of editing left
local videos: { Video } = {}
local PAYOUT_EVERY = 300 -- seconds of play
local payout_timer = PAYOUT_EVERY
local MAX_VIDEOS = 40
local PRICES = { { name = "Free", share = 6, subs = 1.5 }, { name = "Standard", share = 12, subs = 1.0 }, { name = "Premium", share = 26, subs = 0.6 } }
local subs = load_num("subs", -1)
local due = load_num("due", 0) -- dollars earned, not paid out yet
local ad_total = load_num("ad_total", 0) -- paid out so far
local payouts: { number } = {} -- the last 12, oldest first
for _, p in load_list("payouts") do table.insert(payouts, tonumber(p[1]) or 0) end

local function save_videos()
    local list = {}
    for _, v in videos do
        table.insert(list, { v.title, v.studio, string.format("%.0f", v.age), string.format("%.0f", v.peak), string.format("%.3f", v.tail),
            string.format("%.3f", v.likes_pct), string.format("%.0f", v.views), v.card, if v.out then 1 else 0, v.price,
            string.format("%.2f", v.boost), string.format("%.0f", v.promo), v.promos,
            string.format("%.0f", v.len), v.looks, v.place, string.format("%.0f", v.edit) })
    end
    save_list("videos_v4", list)
    vise.storage.set("subs", math.floor(subs))
    vise.storage.set("due", due)
    vise.storage.set("ad_total", ad_total)
    local ps = {}
    for i, p in payouts do ps[i] = { math.floor(p) } end
    save_list("payouts", ps)
end
local function card_of(title: string): number
    for i, sh in SHOOTS do if string.find(title, sh, 1, true) ~= nil then return i end end
    return 1
end
local function load_videos()
    local n = tonumber
    local list = load_list("videos_v4")
    if #list > 0 then
        for _, f in list do
            if #f == 13 or #f == 17 then
                table.insert(videos, { title = f[1], studio = f[2], age = n(f[3]) or 0, peak = n(f[4]) or 0, tail = n(f[5]) or 0, likes_pct = n(f[6]) or 0.9,
                    views = n(f[7]) or 0, card = math.clamp(n(f[8]) or 1, 1, 23), out = f[9] == "1", price = math.clamp(n(f[10]) or 2, 1, 3), boost = n(f[11]) or 1,
                    promo = n(f[12]) or 0, promos = n(f[13]) or 0,
                    len = math.max(1, n(f[14]) or 90), looks = n(f[15]) or 0, place = f[16] or "", edit = n(f[17]) or 0 })
                if #f == 13 and f[9] ~= "1" then -- made in a studio before v0.9, still waiting: give it its place, and post the newest
                    local v = videos[#videos]
                    for si, st in STUDIOS do if st.name == v.studio then v.card, v.place = photo_of(si, v.card), set_of(si).place end end
                    if #videos == 1 then v.edit = 45 end
                end
            end
        end
    else -- videos from v0.3 (kept as they were under the old name)
        for _, f in load_list("videos") do
            if #f == 8 then
                local views = n(f[7]) or 0
                table.insert(videos, { title = f[1], studio = f[2], age = n(f[3]) or 0, peak = n(f[4]) or 0, tail = n(f[5]) or 0, likes_pct = n(f[6]) or 0.9,
                    views = views, card = card_of(f[1]), out = true, price = 2, boost = 1, promo = 0, promos = 0,
                    len = 90, looks = 0, place = "", edit = 0 })
                due += math.max(0, views - (n(f[8]) or 0)) / 1000 * 12
            end
        end
    end
    for _, v in videos do -- films made before their star had a cover
        for _, c in COSTARS do if c.cover ~= nil and string.find(v.title, c.name .. ":", 1, true) ~= nil then v.card = c.cover end end
    end
    if subs < 0 then
        subs = 0
        for _, v in videos do subs += v.views * 0.004 end
    end
end
load_videos()

local function game_hour(): number
    local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    return if ok and type(h) == "number" then h else 12
end
local function clock_text(): string
    local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    local ok2, m = call("CLOCK::GET_CLOCK_MINUTES", "->i32")
    return if ok and ok2 and type(h) == "number" and type(m) == "number" then string.format("%02d:%02d", h, m) else ""
end
local function prime(): boolean local h = game_hour() return h >= 19 or h < 2 end

local auto_post = vise.storage.get("auto_post") ~= false -- new films go live by themselves
local new_price = math.clamp(load_num("new_price", 2), 1, 3) -- and at this price
local function post_video(j: Job, take: number)
    local quality = take * (1 + math.min(5, j.stages) * 0.1) -- 0.4 .. 1.5
    local studio_boost = j.offer.studio.base / 1200 -- bigger studios, bigger audience
    local peak = math.floor((20000 + fame * 3000) * quality * (0.7 + studio_boost * 0.3) * (0.8 + math.random() * 0.4))
    table.insert(videos, 1, { title = string.format("%s: %s", j.offer.costar.name, (j :: any).film or j.offer.shoot), studio = j.offer.studio.name, age = 0, peak = peak,
        tail = peak / 3600 * 0.05, likes_pct = (j :: any).likes or math.clamp(0.72 + quality * 0.15 + (math.random() - 0.5) * 0.08, 0.5, 0.99),
        views = 0, card = j.offer.costar.cover or photo_of(j.offer.si, j.offer.card), out = false, price = new_price, boost = 1, promo = 0, promos = 0,
        len = math.max(1, math.floor(j.scene_time)), looks = j.stages, place = set_of(j.offer.si).place, edit = 45 })
    while #videos > MAX_VIDEOS do table.remove(videos) end
    save_videos()
end
post_video_fwd = post_video

local function release(v: Video): string
    local boost, why = 1 + math.min(1, subs / 200000), "Вышло"
    if prime() then boost *= 1.2 why = "Вышло в прайм-тайм: +20% просмотров" end
    for _, o in videos do
        if o ~= v and o.out and o.age < 600 then boost *= 0.85 why = "Вышло, но похожее на прошлое видео" break end
    end
    v.out, v.age, v.boost, v.edit = true, 0, boost, 0
    save_videos()
    return why
end
local function promo_cost(v: Video): number return math.max(100, math.floor(v.peak / 1000 * PRICES[v.price].share * 0.5 / 50 + 0.5) * 50) end
local function price_reach(p: number): number return if p == 1 then 1.6 elseif p == 2 then 1 else 0.3 + fame / 250 end
local function rate(v: Video): number -- views a second
    if not v.out then return 0 end
    local base = (v.peak / 900 * math.exp(-v.age / 900) + v.tail) * v.boost + (if v.promo > 0 then v.peak * 0.6 / 600 else 0)
    return base * price_reach(v.price)
end
local function pay_out(share: number): number
    local pay = math.floor(due * share)
    if pay < 1 or not cash(pay) then return 0 end
    due = 0
    earned += pay
    ad_total += pay
    table.insert(payouts, pay)
    while #payouts > 12 do table.remove(payouts, 1) end
    save_career()
    save_videos()
    return pay
end
local save_timer = 0.0
local function tick_videos(dt: number)
    for _, v in videos do
        if not v.out and v.edit > 0 then
            v.edit -= dt
            if v.edit <= 0 then
                v.edit = 0
                if auto_post then
                    release(v)
                    notify("Afterdark: твой новый фильм в эфире. " .. v.title .. ".", 6)
                else
                    save_videos()
                    notify("Afterdark: твой новый фильм смонтирован. Выпусти его в приложении.", 6)
                end
            end
        end
    end
    for _, v in videos do
        if v.out then
            local n = rate(v) * dt
            v.age += dt
            v.promo = math.max(0, v.promo - dt)
            v.views += n
            due += n / 1000 * PRICES[v.price].share
            subs += n * 0.004 * v.likes_pct * PRICES[v.price].subs
        end
    end
    save_timer += dt
    if save_timer > 120 then
        save_timer = 0
        save_videos()
        save_career()
    end
    payout_timer -= dt
    if payout_timer <= 0 then
        payout_timer = PAYOUT_EVERY
        local pay = pay_out(1)
        if pay > 0 then notify(string.format("Выплата Afterdark: %s.", money(pay)), 5) end
    end
end

local function short_num(n: number): string
    if n >= 1e6 then return string.format("%.1fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.1fK", n / 1e3) end
    return tostring(math.floor(n))
end
local function offer_text(o: Offer): string
    return string.format("%s хочет тебя на %s с %s. Оплата: %s.", o.studio.name, o.shoot, o.costar.name, money(o.pay))
end

-- Rival channels: they grow with the time you play.
local RIVALS = { { "Moonlight Leonida", 2400000, 9000 }, { "Neon Nights TV", 1250000, 7000 }, { "Vice After Hours", 640000, 5200 }, { "Palm & Silk", 310000, 3600 },
    { "Ocean Drive Late", 120000, 2100 }, { "Flamingo Club", 45000, 1100 }, { "Motel Six Pictures", 12000, 420 }, { "Bayou Heat", 2500, 120 } }
local function ranking(): ({ { any } }, number)
    local list = { { "You", subs, true } }
    for _, c in RIVALS do table.insert(list, { c[1], c[2] + c[3] * played / 3600, false }) end
    if AW.rival_channel ~= nil then local n, v = AW.rival_channel() table.insert(list, { n, v, false }) end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    for i, c in list do if c[3] then return list, i end end
    return list, #list
end

-- Career goals, paid once each.
local GOALS = {
    { "Первый фильм", 500, function(): (number, number) return jobs_done, 1 end }, { "10 тыс. просмотров всего", 1000, function() local t = 0 for _, v in videos do t += v.views end return t, 10000 end },
    { "5 фильмов", 2500, function() return jobs_done, 5 end }, { "1 000 подписчиков", 3000, function() return subs, 1000 end },
    { "Слава 30", 5000, function() return fame, 30 end }, { "15 фильмов", 8000, function() return jobs_done, 15 end },
    { "50 тыс. подписчиков", 20000, function() return subs, 50000 end }, { "Слава 80", 30000, function() return fame, 80 end } }
local goal_timer = 5.0
local function tick_goals(dt: number)
    goal_timer -= dt
    if goal_timer > 0 or goals_paid >= #GOALS then return end
    goal_timer = 5
    local g = GOALS[goals_paid + 1]
    local have, need = g[3]()
    if have >= need and cash(g[2]) then
        goals_paid += 1
        earned += g[2]
        save_career()
        notify(string.format("Цель карьеры достигнута: %s. Бонус %s.", g[1], money(g[2])), 6)
    end
end

-- ---------------------------------------------------------------------------
-- The phone apps (lib/kz_app.luau)
-- ---------------------------------------------------------------------------
local clock = 0.0
local app_registered = false
local confirm_until = 0.0
local Films: any, After: any = nil, nil
local tick_player_impl: any = nil
local okKit, Kit: any = pcall(require, "kz_app")
if not okKit then vise.log("leonida_films: phone kit missing (lib/kz_app.luau): " .. tostring(Kit)) end
local hub_action: string? = nil
local GOOD, BAD, GOLD, DIM = { 104, 222, 150, 1 }, { 246, 92, 96, 1 }, { 250, 200, 92, 1 }, { 164, 154, 184, 1 }

local function cap(t: string): string return string.upper(string.sub(t, 1, 1)) .. string.sub(t, 2) end
local function art_head(ui: any, card: number, big: string, small: string, tag: string?): number
    local w, h = ui.W - 48, 300
    ui.card(card, 24, 128, w, h)
    ui.part("frame", 24, 128, w, h)
    ui.box(26, 128 + h - 92, w - 4, 90, { 12, 8, 20, 0.78 })
    ui.text(big, 46, 128 + h - 88, 40, ui.C.TEXT, "condensed", nil, w - 44)
    ui.text(small, 46, 128 + h - 40, 25, ui.C.ACC, "bold", nil, w - 44)
    if tag ~= nil then
        local tw = math.clamp(#tag * 13 + 30, 150, 330)
        ui.box(40, 144, tw, 40, { 12, 8, 20, 0.8 })
        ui.text(tag, 40 + tw / 2, 150, 24, ui.C.TEXT, "bold", "center", tw - 10)
    end
    return 128 + h + 14
end
local function hero(ui: any, icon: string, word: string, big: string, line: string, part: number?)
    ui.part("hero", 24, 128, ui.W - 48, 214, ui.C.ACC)
    ui.icon(icon, 44, 144, 44, ui.C.INK)
    ui.text(word, 100, 150, 26, ui.C.INK, "bold", nil, ui.W - 230)
    ui.text(big, 46, 192, 68, ui.C.INK, "condensed", nil, ui.W - 190)
    ui.text(line, 46, 272, 26, ui.C.INK, "bold", nil, ui.W - 190)
    if part ~= nil then
        ui.box(46, 312, ui.W - 190, 10, { 22, 14, 32, 0.25 })
        ui.box(46, 312, (ui.W - 190) * math.clamp(part, 0, 1), 10, ui.C.INK)
    end
end

-- ---------------------------------------------------------------------------
-- The Neon Palm Awards, your co-stars' memory, and the rival
-- (the jury is in lib/kz_awards.luau, the evening in lib/kz_awardshow.luau)
-- ---------------------------------------------------------------------------
do
    local okA, Jury = pcall(require, "kz_awards")
    local okS, Show = pcall(require, "kz_awardshow")
    local okB, Business = pcall(require, "kz_business")
    local okC, Carpet = pcall(require, "kz_redcarpet")
    local okW, Wardrobe = pcall(require, "kz_wardrobe")
    local okP, Pics = pcall(require, "kz_pic")
    AW.pics = Pics
    local okT, Trophies = pcall(require, "kz_trophies")
    if not (okB and okC and okW and okT and okP) then okA = false Jury = "один из kz_business, kz_redcarpet, kz_wardrobe, kz_trophies" end
    if not okA or not okS then log("премия: файл отсутствует: " .. tostring(if okA then Show else Jury)) Jury = nil end
    AW.on = Jury ~= nil
    local RIVAL = { { name = "Dante Knox", woman = false, model = "0x6BF4635CB7E301F1", outfit = 0x40FB3F0F, handle = "dante_knox" }, { name = "Sienna Cross", woman = true, model = "0x42F8BE656D5B90EA", outfit = 0x30799ED4, handle = "sienna.cross" } }
    local people: { any } = {}
    -- numbers in here: 1-12 the first twelve co-stars, 13-14 the rivals, 15-16 Jason and Lucia, 17 and up the later co-stars
    local pid = AW.pid
    local function star_of(p: number): number? return if p <= 12 then p elseif p >= 17 then p - 4 else nil end
    for i, c in COSTARS do people[pid(i)] = { name = c.name, woman = c.woman, model = c.model, outfit = c.outfit, face = "f" .. (if c.cover ~= nil then c.cover - 11 else i) .. ".png" } end -- faces are named after the covers
    for i, r in RIVAL do people[12 + i] = { name = r.name, woman = r.woman, model = r.model, outfit = r.outfit, face = "f" .. (12 + i) .. ".png" } end
    people[15], people[16] = { name = "Jason", woman = false, face = "me15.png" }, { name = "Lucia", woman = true, face = "me16.png" }
    local names: { string } = {}
    for i, p in people do names[i] = p.name end
    local studio_names: { string } = {}
    for i, s in STUDIOS do studio_names[i] = s.name end
    local function me_id(): number return if as_lucia then 16 else 15 end
    local function rival(): any return RIVAL[if as_lucia then 2 else 1] end
    local function is_me(n: any): boolean return table.find(n.who, 15) ~= nil or table.find(n.who, 16) ~= nil end

    -- ---------- the season ----------
    -- counted in days of the game's own clock (one is two hours of play), sleeping included
    local S = { no = load_num("aw_no", 1), days = load_num("aw_days", 0), made = load_num("aw_made", 0), wait = load_num("aw_wait", Jury and Jury.WINDOW or 3), unsaved = 0.0 }
    do
        local EVERY = { { 14, "2 недели" }, { 30, "Month" }, { 182, "Полгода" }, { 365, "Year" } }
        local every = math.clamp(math.floor(load_num("aw_every", 1)), 1, #EVERY)
        function AW.season(): number return EVERY[every][1] end
        function AW.every_row(): any return { icon = "clock", label = "Шоу каждые", value = EVERY[every][2], go = function() every = every % #EVERY + 1 vise.storage.set("aw_every", every) end } end
        function AW.in_days(d: number): string
            if d >= 1.95 then return string.format("%d дней", math.ceil(d - 0.05)) end
            local h = math.max(1, math.ceil(d * 24))
            return if h == 1 then "1 час" else h .. " часов"
        end
        local clock_was: number?, date_was = nil, 0
        local clock_t = 0.0
        -- how many days went by since the last look; setting the clock back counts for nothing
        function AW.days_passed(dt: number): number
            clock_t += dt
            if clock_t < 1 then return 0 end
            clock_t = 0
            local ok, h = call("CLOCK::GET_CLOCK_HOURS", "->i32")
            local ok2, m = call("CLOCK::GET_CLOCK_MINUTES", "->i32")
            local ok3, d = call("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
            if not (ok and ok2 and ok3) or type(h) ~= "number" or type(m) ~= "number" or type(d) ~= "number" then return 0 end
            local now, was, same = h * 60 + m, clock_was, d == date_was
            clock_was, date_was = now, d
            if was == nil then return 0 end
            return math.max(0, now - was + (if same then 0 else 1440)) / 1440
        end
    end
    local films: { any } = {}
    for _, f in load_list("aw_films") do
        local n = {}
        for i = 2, 7 do n[i] = tonumber(f[i]) end
        if n[2] and n[3] and n[4] and n[5] and n[6] and n[7] and people[n[3]] and people[n[4]] and STUDIOS[n[2]] then table.insert(films, { title = f[1], si = n[2], a = n[3], b = n[4], take = n[5], stages = n[6], likes = n[7] }) end
    end
    local form: { number } = {}
    for i, f in load_list("aw_form") do form[i] = tonumber(f[1]) or 0 end
    if #form < #people and Jury ~= nil then form = Jury.new_form(#people, math.random) end
    local noms: any = nil
    local nom_rows = load_list("aw_noms")
    if #nom_rows > 0 then
        noms = {}
        for _, f in nom_rows do
            local who = {}
            for _, w in string.split(f[4] or "", ",") do local i = tonumber(w) if i ~= nil and people[i] ~= nil then table.insert(who, i) end end
            noms[f[1]] = noms[f[1]] or {}
            table.insert(noms[f[1]], { name = f[2], line = f[3], who = who })
        end
    end
    local biz: any = nil -- what the stars do to each other
    if Jury ~= nil then
        biz = Business.new({ people = people, films = films, form = function() return form end, score = Jury.score, me = me_id, day = function() return S.days end, load = load_list, save = save_list,
            tell = function(t: string) notify("Новости индустрии: " .. t, 6) end, quiet = function() return scene_active or (job ~= nil and (job :: Job).phase ~= "travel") or AW.busy() or noms ~= nil or (Films ~= nil and Films.is_open()) or (After ~= nil and After.is_open()) end })
        AW.shelf = Trophies.new(call, H, function(t: string) log("премия: " .. t) end, load_list, save_list)
    end
    local hall = load_list("aw_hall") -- newest first: season, prize, winner, line, yours
    AW.trophies = load_num("aw_trophies", 0)
    AW.holders = {} -- last season's best actress and actor: everybody pays more for them
    for _, f in load_list("aw_holders") do local i = tonumber(f[1]) if i ~= nil then AW.holders[i] = true end end
    local used: { [string]: boolean } = {}
    for _, f in films do used[f.title] = true end
    local function save()
        for k, v in { aw_no = S.no, aw_days = S.days, aw_made = S.made, aw_wait = S.wait, aw_trophies = AW.trophies, rival_subs = math.floor(AW.rival_subs) } do vise.storage.set(k, v) end
        local l = {}
        for _, f in films do table.insert(l, { f.title, f.si, f.a, f.b, string.format("%.3f", f.take), f.stages, string.format("%.3f", f.likes) }) end
        save_list("aw_films", l)
        l = {}
        for i, v in form do l[i] = { string.format("%.2f", v) } end
        save_list("aw_form", l)
        l = {}
        if noms ~= nil then for _, c in Jury.CATS do for _, n in noms[c.id] or {} do table.insert(l, { c.id, n.name, n.line, table.concat(n.who, ",") }) end end end
        save_list("aw_noms", l)
        save_list("aw_hall", hall)
        l = {}
        for i in AW.holders do table.insert(l, { i }) end
        save_list("aw_holders", l)
    end
    AW.rival_subs = load_num("rival_subs", 1800)
    local STATION = 1 -- on; the show picks one of the game's own stations
    AW.music = if load_num("aw_music", 1) == 1 then STATION else nil
    -- your film goes in like anybody else's
    function AW.film(j: any, take: number): (string, number)
        if Jury == nil then return j.offer.shoot, 0.8 end
        local title = Jury.make_film(1, 1, {}, math.random, used).title
        local f = { title = title, si = j.offer.si, a = me_id(), b = pid(j.offer.ci), take = take, stages = math.min(5, j.stages), likes = Jury.likes(take, j.stages, math.random) }
        table.insert(films, f)
        local worst, n = nil :: number?, 0 -- a long season: your twelve best stay in
        for i, o in films do if o.a == f.a then n += 1 if worst == nil or Jury.score(o) < Jury.score(films[worst]) then worst = i end end end
        if n > 12 and worst ~= nil then table.remove(films, worst) end
        save()
        biz.film(f)
        return title, f.likes
    end
    local function buzz(f: any): string
        local s = Jury.score(f)
        return if s >= 88 then "Разговоры о премии" elseif s >= 76 then "Strong" elseif s >= 60 then "Decent" else "Forgettable"
    end
    local function others_make_one()
        local W, ME = {}, {}
        for i = 1, #people do if i ~= 15 and i ~= 16 then table.insert(if people[i].woman then W else ME, i) end end
        local a, b = W[math.random(#W)], ME[math.random(#ME)]
        local first = biz.next_lead() -- somebody who took a part has a film to make
        if first ~= nil and people[first] ~= nil then if people[first].woman then a = first else b = first end end
        local f = Jury.make_film(a, b, form, math.random, used)
        table.insert(films, f)
        S.made += 1
        biz.film(f)
        for i, r in RIVAL do if f.a == 12 + i or f.b == 12 + i then AW.rival_subs += Jury.score(f) * (20 + fame) end end
    end
    local FILMS = 24 -- the others make this many a season
    local function my_noms(): { string }
        local out = {}
        for _, c in Jury.CATS do for _, n in (noms or {})[c.id] or {} do if is_me(n) then table.insert(out, c.name) break end end end
        return out
    end
    local function announce()
        while S.made < FILMS do others_make_one() end
        noms = Jury.judge(films, people, studio_names, math.random) -- sealed now; the evening changes nothing
        S.wait = Jury.WINDOW
        save()
        local mine = my_noms()
        notify(if #mine > 0 then string.format("Neon Palm Awards: ты номинирован(а)! %s. Шоу в оперном театре, см. «Карьера».", table.concat(mine, ", ")) else "Neon Palm Awards: номианты объявлены. Тебя в списке нет, но ты приглашён(а). См. «Карьера».", 10)
        fame = math.min(100, fame + #mine)
    end
    local PRIZE = { film = 15000, woman = 12000, man = 12000, pair = 8000, crowd = 8000, studio = 0 }
    local function finish(was_there: boolean)
        AW.pics.drop("leonida_awards/sheet1.png")
        if noms == nil then return end
        local won, got = {}, 0
        AW.holders = {}
        local rows, prizes = {}, {}
        for _, c in Jury.CATS do
            local w = (noms[c.id] or {})[1]
            if w ~= nil then
                local yes = is_me(w)
                table.insert(rows, { S.no, c.name, w.name, w.line, if yes then 1 else 0 })
                if yes then
                    table.insert(won, c.name)
                    AW.trophies += 1
                    got += PRIZE[c.id]
                    fame = math.min(100, fame + 4)
                    for _, i in w.who do local c = star_of(i) if c ~= nil and AW.bond[c] ~= nil then AW.change_bond(c, 1) end end
                end
                if c.id == "woman" or c.id == "man" then for _, i in w.who do AW.holders[i] = true end end
                for _, i in w.who do prizes[i] = (prizes[i] or 0) + 1 end
                for _, i in w.who do if i == 13 or i == 14 then AW.rival_subs *= 1.25 AW.boast = 900 end end
            end
        end
        for i = #rows, 1, -1 do table.insert(hall, 1, rows[i]) end
        while #hall > 36 do table.remove(hall) end
        if got > 0 and cash(got) then earned += got end
        notify(if #won > 0 then string.format("Ты победил(а): %s! Приз %s.", table.concat(won, ", "), money(got)) elseif was_there then "Сегодня без премии для тебя. Начинается новый сезон." else "Neon Palm Awards прошли без тебя. Победители — в твоём приложении.", 9)
        S.no += 1
        S.days, S.made, S.wait = 0, 0, Jury.WINDOW
        table.clear(films) table.clear(used)
        noms = nil
        form = Jury.new_form(#people, math.random)
        biz.settle(prizes)
        AW.post_told = false
        save()
        save_career()
        fill_offers()
    end

    -- ---------- the evening ----------
    local evening: any = nil
    local going = 0.0 -- on the way in
    local pin: number? = nil
    local arrived = 0.0
    local function drop_pin() if pin ~= nil and GameUI ~= nil then pcall(GameUI.map.destination.clear) pcall(GameUI.remove_blip, pin) end pin = nil end
    local walk_in: any = nil -- the red carpet: { t, home, ev }
    local closet: any = nil -- dressed outside, and the same clothes go in
    AW.carpet, AW.small = load_num("aw_carpet", 1) == 1, load_num("aw_small", 0) == 1
    function AW.busy(): boolean return evening ~= nil or going > 0 or walk_in ~= nil end
    function AW.room() -- the awards' pictures and the apps' don't fit together
        if Films ~= nil then Films.free("шоу") end
        if After ~= nil then After.free("шоу") end
    end
    local function go_in()
        local p = Show.PLACE
        if job ~= nil and ((job :: Job).phase == "filming" or (job :: Job).phase == "wrap") then notify("Сначала закончи съёмку.", 4) return end
        if scene_active then notify("Не посреди сцены.", 4) return end
        if AW.carpet and AW.walked ~= true then
            local me = H.player_ped()
            if me == nil or not on_foot(me) then notify("Сначала выйди из машины.", 4) return end
            local ok, x, y, z = H.entity_coords(me)
            if not ok then return end
            local c = Carpet.PLACE
            walk_in = { t = 0.0, home = { x, y, z } }
            AW.room()
            H.teleport_entity(me, c.x, c.y, c.z)
            hold(me, true)
            return
        end
        if warp_to({ p.x, p.y, p.z }, p.x, p.y + 5) then going = 22 if AW.walked and AW.came_from ~= nil then set_outside(AW.came_from) end end
        if going <= 0 and closet ~= nil then closet.home() closet = nil end
        AW.walked, AW.came_from = nil, nil
    end
    -- somebody to walk in with: from your nominated film, or whoever likes you best
    -- who you take: "" is whoever fits best, "-" is nobody, else a co-star's name
    AW.date = tostring(vise.storage.get("aw_date") or "")
    function AW.dates(): { string }
        local l = { "", "-" }
        for i, c in COSTARS do if c.woman ~= as_lucia and (AW.bond[i] or 0) > -2 then table.insert(l, c.name) end end -- not somebody who's angry with you
        return l
    end
    function AW.date_row(): any
        local function turn(by: number)
            local l = AW.dates()
            local k = table.find(l, AW.date) or 1
            AW.date = l[(k - 1 + by) % #l + 1]
            vise.storage.set("aw_date", AW.date)
        end
        local now = if table.find(AW.dates(), AW.date) ~= nil then AW.date else ""
        return { icon = "heart", label = "Войди с", value = if now == "" then "Кто подойдёт" elseif now == "-" then "Nobody" else now, side = turn, go = function() turn(1) end }
    end
    function AW.company(): number?
        if AW.date == "-" then return nil end
        if table.find(AW.dates(), AW.date) ~= nil then for i, c in COSTARS do if c.name == AW.date then return pid(i) end end end
        for _, c in Jury.CATS do for _, n in (noms or {})[c.id] or {} do
            if #n.who == 2 and table.find(n.who, me_id()) ~= nil then local o = if n.who[1] == me_id() then n.who[2] else n.who[1] if star_of(o) ~= nil then return o end end
        end end
        local best, top = nil :: number?, 0
        for i, c in COSTARS do if c.woman ~= as_lucia and (AW.bond[i] or 0) > top then best, top = pid(i), AW.bond[i] end end
        return best
    end
    function AW.tick_carpet(dt: number)
        local w = walk_in
        w.t += dt
        local me = H.player_ped()
        if me == nil then return end
        local function inside()
            walk_in = nil
            AW.walked, AW.came_from = true, w.home
            go_in()
        end
        if w.ev == nil then
            local c = Carpet.PLACE
            call("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", c.x, c.y, c.z)
            local g = if w.t > 2 then ground_under(c.x, c.y, c.z + 0.4) else nil
            if (g ~= nil and w.t > 4) or w.t > 12 then
                closet = Wardrobe.new(call, function(t: string) log("премия: " .. t) end)
                local o = AW.company()
                w.ev = Carpet.new({ call = call, H = H, ND = NpcDirector, log = function(t: string) log("премия: " .. t) end, hold = hold, name = names[me_id()], closet = closet,
                    guest = if o ~= nil then { model = people[o].model, outfit = people[o].outfit, name = names[o] } else nil }, inside)
            end
            return
        end
        if AW.next_pressed() then w.ev.skip() end
        local ok, e = pcall(function() w.ev.tick(dt) if walk_in ~= nil then w.ev.paint(dt) end end)
        if not ok then log("премия: красная дорожка: " .. tostring(e)) pcall(w.ev.close, false) if walk_in ~= nil then inside() end end
    end
    AW.go = function() if noms ~= nil and evening == nil and going <= 0 then go_in() end end
    local function start_show()
        going = 0
        drop_pin()
        AW.room()
        local models = {}
        for i, p in people do models[i] = p end
        -- you always go; the other one of Jason and Lucia comes along when nominated too
        local other = 31 - me_id()
        for _, l in noms do for _, n in l do if table.find(n.who, other) ~= nil then
            local o = table.clone(people[other])
            o.model = if other == 16 then "0x6B13B6B43F959856" else "0xFBF1DAE41545B75D"
            models[other] = o
        end end end
        log("премия: " .. names[me_id()] .. (if models[other].model ~= nil then " and " .. names[other] else "") .. " на шоу")
        local ok, e = pcall(Show.new, { call = call, H = H, ND = NpcDirector, log = log, models = models, names = names, me = me_id(), hold = hold, music = AW.music, closet = closet, small = AW.small, mates = biz.mates() }, Jury.CATS, noms, function(finished: boolean)
            evening = nil
            AW.pics.drop("leonida_awards/sheet1.png")
            if finished then finish(true) end
        end)
        if not ok and closet ~= nil then closet.home() end
        closet = nil
        if ok then evening = e log("премия: шоу начинается") else log("премия: шоу не может начаться: " .. tostring(e)) finish(true) end
    end
    local was_down = false
    local function next_pressed(): boolean
        local down = false
        for _, n in { "INPUT_SPRINT", "INPUT_GAME_MENU_ACCEPT" } do local ok, v = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, vise.joaat(n)) if ok and v == true then down = true end end
        local okk, k = pcall(vise.input.is_down, "RETURN")
        if okk and k == true then down = true end
        local hit = down and not was_down
        was_down = down
        return hit
    end
    AW.next_pressed = next_pressed
    function AW.hud() if evening ~= nil then evening.hud() end end
    function AW.close() drop_pin()
        if walk_in ~= nil then
            if walk_in.ev ~= nil then walk_in.ev.close(false) end
            local me = H.player_ped()
            if me ~= nil then hold(me, false) H.teleport_entity(me, walk_in.home[1], walk_in.home[2], walk_in.home[3]) end
            walk_in = nil
        end
        if closet ~= nil then closet.home() closet = nil end
        if Jury ~= nil then Show.unload(call) end
        if AW.shelf ~= nil then AW.shelf.close() end if evening ~= nil then evening.close(false) evening = nil end if AW.on then save() end end

    -- ---------- the rival ----------
    local steal = 420 + math.random() * 300
    AW.boast = 0
    local LINES = { "Мило. Я снял(а) это с одного дубля.", "У моего кота актёрский диапазон шире.", "Увидимся на Neon Palms. В зале.", "Кого-нибудь пришлите им на курсы актерского мастерства.", "Я отказался(ась) от этого сценария.", "Смелый ход — выпускать это в ту же неделю, что и моё." }
    local PROUD = { "Видел(а), кто победил? Я.", "Моя статуэтка здоровается.", "Лучший за сезон. Теперь официально." }
    function AW.rival_comment(k: number): (string, string)
        local l = if AW.boast > 0 then PROUD else LINES
        return rival().handle, l[k % #l + 1]
    end
    function AW.rival_channel(): (string, number) return rival().name, AW.rival_subs end
    local function tick_rival(dt: number)
        AW.boast = math.max(0, AW.boast - dt)
        AW.rival_subs += dt * (0.3 + fame / 100)
        steal -= dt
        if steal > 0 then return end
        steal = 1300 + math.random() * 900 -- you're not the only one they steal from
        if job ~= nil or #offers < 3 or (Films ~= nil and Films.is_open()) then steal = 60 return end
        local pick = {}
        for i, o in offers do if not o.asked and not (deal ~= nil and deal.si == o.si) then table.insert(pick, i) end end
        if #pick == 0 then return end
        local o = table.remove(offers, pick[math.random(#pick)]) :: Offer
        offer_i = 1
        notify(string.format("%s только что забрал(а) работу %s с %s. В следующий раз будь быстрее.", rival().name, o.studio.name, o.costar.name), 6)
    end

    function AW.tick(dt: number)
        if Jury == nil then return end
        AW.pics.tick(dt)
        Show.late(dt)
        if evening ~= nil then
            if next_pressed() then evening.skip() end
            local ok, e = pcall(function() local v = evening v.tick(dt) v.paint(dt) end)
            if not ok then log("премия: " .. tostring(e)) local ev = evening evening = nil pcall(ev.close, false) finish(true) end
            return
        end
        if walk_in ~= nil then AW.tick_carpet(dt) return end
        tick_rival(dt)
        biz.tick(dt)
        AW.shelf.tick(dt)
        if AW.post_told == false and S.days >= 0.3 and not scene_active then AW.post_told = true notify("Afterdark: фото с церемонии вышли.", 6) end
        local gone = AW.days_passed(dt)
        if gone > 0 then
            if noms == nil then S.days += gone else S.wait -= gone end
            S.unsaved = (S.unsaved or 0) + gone
            if S.unsaved > 0.04 then S.unsaved = 0 vise.storage.set("aw_days", S.days) vise.storage.set("aw_wait", S.wait) end
        end
        local me = H.player_ped()
        if noms == nil then
            local due_now = math.min(FILMS, math.floor(S.days / AW.season() * FILMS))
            if S.made < due_now then others_make_one() end
            if S.days >= AW.season() and not scene_active and (job == nil or (job :: Job).phase ~= "filming") then announce() end
            return
        end
        if going > 0 then
            going -= dt
            if warp == nil and me ~= nil and interior_of(me) ~= 0 then start_show() elseif going <= 0 or (warp == nil and going < 6) then going = 0 notify("Оперный театр не открылся. Попробуй через минуту.", 5) end
            return
        end
        if S.wait <= 0 then drop_pin() finish(false) return end
        if pin ~= nil and me ~= nil and warp == nil then -- there by yourself: the doors open for guests
            local ok, x, y = H.entity_coords(me)
            local p = Show.PLACE
            if ok and (x - p.x) ^ 2 + (y - p.y) ^ 2 < 32 * 32 and on_foot(me) then arrived += dt if arrived > 2 then arrived = 0 go_in() end else arrived = 0 end
        end
    end

    -- ---------- in the app ----------
    local function card_head(line: string, part: number?): (any) -> (number, number)
        return function(ui: any)
            hero(ui, "career", "NEON PALM AWARDS", "Сезон " .. S.no, line, part)
            return 356, 7
        end
    end
    local function films_view(): any
        return { title = "В гонке", rows = function()
            local out = {}
            for i = #films, 1, -1 do
                local f = films[i]
                local mine = f.a == 15 or f.a == 16
                table.insert(out, { icon = if mine then "career" else "shoot", label = f.title, sub = (if f.a == me_id() then "You" else names[f.a]) .. " and " .. names[f.b], value = buzz(f), tint = if mine then GOLD else nil })
            end
            if #out == 0 then table.insert(out, { icon = "shoot", label = "В этом сезоне фильмов ещё нет", off = true }) end
            return out
        end, head = function() return 128, 9 end }
    end
    local function noms_view(): any
        return { title = "Номианты", rows = function()
            local out = {}
            for _, c in Jury.CATS do
                local l = table.clone((noms or {})[c.id] or {})
                table.sort(l, function(a: any, b: any) return a.name < b.name end)
                for _, n in l do table.insert(out, { icon = if is_me(n) then "career" else "people", label = n.name, sub = c.name, tint = if is_me(n) then GOLD else nil, value = if is_me(n) then "You" else nil :: any }) end
            end
            return out
        end, head = function() return 128, 9 end }
    end
    local function hall_view(only_mine: boolean?): any
        return { title = if only_mine then "Твои статуэтки" else "Прошлые победители", rows = function()
            local out = {}
            if only_mine and AW.trophies > 0 then
                table.insert(out, { icon = "up", label = "Поставь их перед собой", sub = "Встань у полки или стола дома", tint = GOOD, go = function()
                    Films.say(if AW.shelf.place(math.floor(AW.trophies)) then "Вот они" else "Нет места. Подойди ближе")
                end })
                if AW.shelf.count() > 0 then table.insert(out, { icon = "lock", label = "Убери их обратно", go = function() AW.shelf.remove() Films.say("Опять в коробке") end }) end
            end
            for _, h in hall do if only_mine and h[5] ~= 1 and h[5] ~= "1" then continue end table.insert(out, { icon = if h[5] == 1 or h[5] == "1" then "career" else "people", label = tostring(h[3]), sub = string.format("%s, сезон %s", tostring(h[2]), tostring(h[1])), tint = if h[5] == 1 or h[5] == "1" then GOLD else nil }) end
            if #out == 0 then table.insert(out, { icon = "career", label = if only_mine then "Пока никого. Жюри ждёт" else "Пока никто не выиграл", off = true }) end
            return out
        end, head = function() return 128, 9 end }
    end
    function AW.race_view(woman: boolean): any
        return { title = if woman then "Борьба за лучшую роль (актриса)" else "Борьба за лучшую роль (актёр)", rows = function()
            local out = {}
            for k, q in biz.race(woman) do
                local you = q.i == me_id()
                table.insert(out, { icon = if you then "career" elseif k == 1 then "up" else "people", label = string.format("%d. %s", k, if you then "You" else q.name), sub = if q.films == 1 then "1 фильм" else q.films .. " фильмов", value = string.format("%.0f", q.points), tint = if you then GOLD else nil })
            end
            if #out == 0 then table.insert(out, { icon = "people", label = "Пока никто не выпустил фильм", off = true }) end
            return out
        end, head = function() return 128, 9 end }
    end
    function AW.feuds_view(): any
        return { title = "Feuds", rows = function()
            local out = {}
            for _, f in biz.feuds() do
                local a, b, x, y = f.an, f.bn, f.pa, f.pb
                if y > x then a, b, x, y = b, a, y, x end
                table.insert(out, { icon = "ranks", label = a .. " vs " .. b, sub = if x < 1 then "Фильмов ещё нет" elseif y < 1 then a .. " лидирует" else string.format("%s лидирует, %.0f против %.0f", a, x, y) })
            end
            return out
        end, head = function() return 128, 9 end }
    end
    -- a row holds a short line and a longer one under it
    function AW.split(t: string): (string, string?)
        if #t <= 27 then return t, nil end
        local cut = 27
        while cut > 10 and string.sub(t, cut, cut) ~= " " do cut -= 1 end
        return string.sub(t, 1, cut - 1), string.sub(t, cut + 1)
    end
    function AW.news_view(): any
        return { title = "Новости индустрии", rows = function()
            local out = {}
            for _, n in biz.news() do
                local a, b = AW.split(n.text)
                table.insert(out, { icon = n.icon, label = a, sub = b })
            end
            if #out == 0 then table.insert(out, { icon = "chat", label = "Тихий раз", off = true }) end
            return out
        end, head = function() return 128, 9 end }
    end
    -- the day after, on Afterdark: the winners, and what people say about it
    function AW.post_view(): any
        local mine_won = false
        local rows, best = {}, { woman = nil :: string?, man = nil :: string? }
        for _, h in hall do if tonumber(h[1]) == S.no - 1 then
            local yours = h[5] == 1 or h[5] == "1"
            mine_won = mine_won or yours
            if h[2] == "Лучшая актриса" then best.woman = tostring(h[3]) elseif h[2] == "Лучший актёр" then best.man = tostring(h[3]) end
            table.insert(rows, 1, { icon = if yours then "career" else "up", label = tostring(h[3]), sub = tostring(h[2]), tint = if yours then GOLD else nil })
        end end
        local r = rival()
        local rival_won = AW.boast > 0
        local says = {
            { r.handle, if rival_won then "Я освободил(а) полку ещё в январе. Ни капли сомнений." elseif mine_won then "Поздравляю. Жюри было откуплено сэндвичами, да?" else "Никто из нас не выиграл. Я сделал(а) это с лучшей причёской." },
            { "sunny_vb", (best.woman or "She") .. " заслужил(а) это. Больше ничего слушать не буду." }, { "nightowl", (best.man or "He") .. "? Перед всеми? Ладно, нормально. Нормально." },
            { "neonrider", "Кто выбрал эту музыку — и на мою свадьбу его позвать?" }, { "mrs_palms", "Платья! Костюмы! Стулья могли бы быть мягче." }, { "keylento_kai", if mine_won then "Говорила(а) же. Подписчик(ца) с первого дня." else "Тебя обокрали. В следующий сезон." },
            { "dj_tide", "Фото с красной дорожки лучше всей моей галереи." } }
        for _, c in says do local a, b = AW.split(c[2]) table.insert(rows, { icon = "chat", label = a, sub = (if b ~= nil then b .. "  " else "") .. "@" .. c[1] }) end
        return { title = "Вечер премии", rows = function() return table.clone(rows) end, head = function(ui: any) hero(ui, "career", "ПОСЛЕ ВЕЧЕРА", "Neon Palm Awards", "Сезон " .. (S.no - 1) .. ": кто победил", nil) return 356, 7 end }
    end
    function AW.post_row(): any
        if S.no < 2 or S.days < 0.3 or S.days > 4 or noms ~= nil or #hall == 0 or tonumber(hall[1][1]) ~= S.no - 1 then return nil end
        return { icon = "career", label = "Вечер премии", sub = "Победители и комментарии", value = "HOT", tint = GOLD, go = function() After.show(AW.post_view()) end }
    end
    function AW.rules_view(): any
        return { title = "Как голосует жюри", rows = function() return {
            { icon = "clock", label = "Полный дубль считается больше всего", sub = "Дай режиссёру всё запрошенное время" }, { icon = "shoot", label = "Потом разнообразие", sub = "Пять изменений в фильме — это максимум" },
            { icon = "heart", label = "Потом зрители", sub = "Лайки на Afterdark" }, { icon = "studios", label = "И немного: студия", sub = "Крупнее имена, лучше декорации" },
            { icon = "people", label = "То же для всех", sub = "Три фильма на звезду в зачёте, у жюри бывает настроение" },
            { icon = "ranks", label = "Никто не забирает всё вечером", sub = "Не больше двух наград на один фильм или одну звезду" }, } end, head = function() return 128, 9 end }
    end
    function AW.view(): any
        return { title = "Awards", rows = function()
            local out: { any } = {}
            if noms ~= nil then
                table.insert(out, { icon = "up", label = "Идти на шоу", value = "Пропустить поездку", tint = GOOD, go = function() hub_action = "films_show" Films.say("Отправляемся в оперный театр") end })
                table.insert(out, { icon = "route", label = "Ехать туда", go = function()
                    if pin == nil and GameUI ~= nil then
                        local p = Show.PLACE
                        local ok, id = pcall(GameUI.map.blip, { x = p.x, y = p.y, z = p.z }, { text = "Neon Palm Awards" })
                        if ok and type(id) == "number" then pin = id pcall(GameUI.map.destination.set_blip, id) end
                    end
                    Films.say("Оно на твоей карте")
                end })
                table.insert(out, { icon = "people", label = "Номианты", value = if #my_noms() > 0 then "Ты: " .. #my_noms() else nil :: any, tint = GOLD, go = function() Films.show(noms_view()) end })
            end
            table.insert(out, { icon = "ranks", label = "Борьба за лучшую роль (актриса)", value = (function() local q = biz.race(true)[1] return if q ~= nil then (if q.i == me_id() then "You" else string.split(q.name, " ")[1]) else nil end)(), go = function() Films.show(AW.race_view(true)) end })
            table.insert(out, { icon = "ranks", label = "Борьба за лучшую роль (актёр)", value = (function() local q = biz.race(false)[1] return if q ~= nil then (if q.i == me_id() then "You" else string.split(q.name, " ")[1]) else nil end)(), go = function() Films.show(AW.race_view(false)) end })
            table.insert(out, { icon = "people", label = "Feuds", go = function() Films.show(AW.feuds_view()) end })
            table.insert(out, { icon = "chat", label = "Новости индустрии", go = function() Films.show(AW.news_view()) end })
            table.insert(out, { icon = "shoot", label = "Фильмы в гонке", value = tostring(#films), go = function() Films.show(films_view()) end })
            table.insert(out, { icon = "career", label = "Твои статуэтки", value = tostring(math.floor(AW.trophies)), tint = GOLD, go = function() Films.show(hall_view(true)) end })
            table.insert(out, { icon = "ranks", label = "Прошлые победители", go = function() Films.show(hall_view()) end })
            table.insert(out, AW.every_row())
            table.insert(out, { icon = "route", label = "Красная дорожка", value = if AW.carpet then "On" else "Off", go = function() AW.carpet = not AW.carpet vise.storage.set("aw_carpet", if AW.carpet then 1 else 0) end })
            if AW.carpet then table.insert(out, AW.date_row()) end
            table.insert(out, { icon = "people", label = "Guests", value = if AW.small then "Меньше (быстрее)" else "Everybody", go = function() AW.small = not AW.small vise.storage.set("aw_small", if AW.small then 1 else 0) end })
            table.insert(out, { icon = "chat", label = "Музыка на шоу", value = if AW.music ~= nil then "On" else "Off", go = function() AW.music = if AW.music ~= nil then nil else STATION vise.storage.set("aw_music", if AW.music ~= nil then 1 else 0) end })
            table.insert(out, { icon = "chat", label = "Как голосует жюри", go = function() Films.show(AW.rules_view()) end })
            return out
        end, head = function(ui: any)
            if noms ~= nil then return card_head("Шоу ждёт " .. AW.in_days(S.wait), nil)(ui) end
            return card_head("Номианты через " .. AW.in_days(AW.season() - S.days), S.days / AW.season())(ui)
        end }
    end
    function AW.row(): any
        return { icon = "career", label = "Neon Palm Awards", sub = if noms ~= nil then "Шоу началось!" else "Сезон " .. S.no, value = if noms ~= nil then AW.in_days(S.wait) else AW.in_days(AW.season() - S.days), tint = GOLD, go = function() Films.show(AW.view()) end }
    end
end

-- ---------- setup check and keys ----------
do
    local PORT = "На LibertyCity он называется \"VISF - VISE Compatible\", от Frou Dump."
    -- each check: icon, label, state ("ok", "look", "bad", "wait"), value, short, text
    function SU.checks(): { any }
        local g, out = SU.got, {}
        local function add(icon: string, label: string, state: string, value: string, text: string, short: string?)
            table.insert(out, { icon = icon, label = label, state = state, value = value, text = text, short = short or value })
        end
        add("check", "VISE", "ok", "Running", "Мод запускает VISE. Если бы он не работал, ты бы не видел эту страницу.")
        if g == nil then
            if clock < 25 then add("clock", "Вспомогательный плагин", "wait", "Looking...", "Дай пару секунд после запуска игры.")
            else
                add("cross", "Вспомогательный плагин", "bad", if bridge_seen then "Старая версия" else "Missing", "Скопируй kz-visf-bridge.asi из архива в папку плагинов, поверх старого если есть. Сначала закрой игру — Windows блокирует файл пока она работает.",
                    if bridge_seen then "вспомогательный плагин старой версии" else "вспомогательный плагин отсутствует")
            end
            return out
        end
        add("check", "Вспомогательный плагин", "ok", "OK", "kz-visf-bridge.asi на месте и рассказывает приложению про VISF.")
        local n = (if g.port then 1 else 0) + (if g.vise_port then 1 else 0) + (if g.original then 1 else 0) + (if g.plus then 1 else 0)
        if n == 0 then
            if g.f_port or g.f_vise_port or g.f_original or g.f_plus then
                add("cross", "VISF", "bad", "Не запущен", "Файлы на месте, но игра их не загрузила. Проверь что VISF включён в списке модов лаунчера, потом запусти игру заново. " .. PORT, "он установлен, но не запустился")
            else
                add("cross", "VISF", "bad", "Не установлен", "VISF — отдельный мод. Без него этот не снимает. " .. PORT .. " Скопируй его файлы в папку игры при закрытой игре.", "он не установлен")
            end
            return out
        end
        if n > 1 then add("cross", "VISF", "bad", "Две сразу", "Работают две версии VISF. Закрой игру и оставь одну. Чтобы оставить VISE Compatible — убери bbc_mods.dll. xinput1_4.dll не трогай, он нужен VISE.", "две версии работают одновременно")
        elseif g.original then add("check", "VISF", "look", "Original", "Это оригинальный VISF. Рядом с VISE может глючить. Если сцены работают — ничего не меняй. Если нет — используй VISE Compatible. " .. PORT)
        elseif g.plus then add("check", "VISF", "look", "VISF+", "Это VISF+, другая версия. Этот мод с ней не тестировали. Если сцены работают — ничего не меняй.")
        else add("check", "VISF", "ok", "OK", "VISF для VISE запущен.") end
        local e = string.lower(tostring(g.enabled or ""))
        if e == "0" or e == "false" or e == "off" then
            add("cross", "Включён", "bad", "Off", "VISF выключен. Открой меню паузы, найди VISF Settings (или Mod Settings > Intimacy) и включи.", "он выключен")
        elseif e == "" then add("check", "Включён", "look", "Не задано", "В твоём mods.ini нет строки для VISF. Если сцены не запускаются — открой меню паузы, найди VISF Settings (или Mod Settings > Intimacy) и включи.")
        else add("check", "Включён", "ok", "Yes", "VISF включён.") end
        if (tonumber(g.packs) or 0) < 1 then add("cross", "Файлы анимаций", "bad", "Missing", "Файлы анимаций VISF не на месте. Скопируй весь VISF-архив заново, с папками, не только .dll файл.", "его файлы анимаций отсутствуют")
        else add("check", "Файлы анимаций", "ok", string.format("%d паков", g.packs), "Файлы анимаций VISF на месте.") end
        if not g.log and not bridge_seen then add("cross", "Working", "bad", "Нет ответа", "VISF загрузился, но ничего не записал в свой лог. Запусти игру заново. Если так и будет — VISF может не подходить к твоей версии игры (ему нужна 1.0.2.1).", "он не отвечает")
        else add("check", "Working", "ok", "Yes", "VISF отвечает.") end
        return out
    end
    function SU.problem(): any
        for _, c in SU.checks() do if c.state == "bad" then return c end end
        return nil
    end
    local TINT: { [string]: any } = { ok = GOOD, look = GOLD, bad = BAD, wait = DIM }
    local function check_view(label: string): any
        local function now(): any
            for _, c in SU.checks() do if c.label == label then return c end end
            return nil
        end
        return { title = label, rows = function() return {} end, head = function(ui: any)
            local c = now()
            if c == nil then ui.wrap("Сначала исправь пункт выше.", 32, 140, 30, ui.W - 64, ui.C.TEXT) return 560, 2 end
            ui.icon(c.icon, 32, 136, 52, TINT[c.state])
            ui.text(c.value, 100, 138, 44, TINT[c.state], "condensed")
            ui.wrap(c.text, 32, 220, 30, ui.W - 64, ui.C.TEXT)
            return 640, 2
        end }
    end
    function SU.keys_view(): any
        local LIST = { { "quick_start", "Начать сцену", "play" }, { "end_scene", "Закончить сцену", "cross" }, { "next_stage", "Следующая стадия", "right" }, { "prev_stage", "Предыдущая стадия", "left" },
            { "next_pack", "Следующий пак анимаций", "right" }, { "prev_pack", "Предыдущий пак", "left" }, { "speed_up", "Faster", "up" }, { "speed_down", "Slower", "clock" }, { "cycle_camera", "Сменить камеру", "videos" } }
        return { title = "Клавиши VISF", rows = function()
            local out = {}
            for _, k in LIST do table.insert(out, { icon = k[3], label = k[2], sub = "Гусь: " .. (SU.named("pad_" .. k[1]) or "не задано"), value = SU.named(k[1]) or (if SU.got == nil then "?" else "Не задано") }) end
            return out
        end, head = function(ui: any)
            ui.text("Старт: встань рядом с партнёром", 32, 126, 25, ui.C.DIM)
            return 176, 6 -- the game draws 360 pieces at most, and every letter is one
        end }
    end
    function SU.view(): any
        return { title = "Проверка готовности", rows = function()
            local out = {}
            for _, c in SU.checks() do table.insert(out, { icon = c.icon, label = c.label, value = c.value, tint = TINT[c.state], go = function() Films.show(check_view(c.label)) end }) end
            table.insert(out, { icon = "tag", label = "Клавиши VISF", go = function() Films.show(SU.keys_view()) end })
            return out
        end, head = function(ui: any)
            local bad = SU.problem()
            ui.text(if bad ~= nil then "Ещё не готово" elseif SU.got == nil then "Looking..." else "Готово к съёмке", 32, 126, 44, if bad ~= nil then BAD elseif SU.got == nil then DIM else GOOD, "condensed")
            ui.wrap(if bad ~= nil then "Открой красную строку, чтобы увидеть, что делать." else "Открой строку, чтобы прочитать больше.", 32, 186, 25, ui.W - 64, ui.C.DIM)
            return 236, 8
        end }
    end
    function SU.rows(out: { any })
        local bad = SU.problem()
        table.insert(out, { icon = if bad ~= nil then "cross" else "check", label = "Проверка готовности", value = if bad ~= nil then "Исправь меня" elseif SU.got == nil then "..." else "OK", tint = if bad ~= nil then BAD else GOOD, go = function() Films.show(SU.view()) end })
        table.insert(out, { icon = "tag", label = "Клавиши VISF", go = function() Films.show(SU.keys_view()) end })
    end
end

-- ---------- Leonida Films ----------
local function offer_view(o: Offer)
    return { title = "Предложение работы", rows = function()
        local out: { any } = {}
        if job ~= nil then table.insert(out, { icon = "lock", label = "У тебя забронирована съёмка", off = true, go = function() Films.go("shoot") end })
        else table.insert(out, { icon = "check", label = "Accept", value = money(o.pay), tint = GOOD, go = function()
            if accept(o) then Films.go("shoot") Films.say("Забронировано. Студия на твоей карте") end end }) end
        table.insert(out, { icon = "money", label = if o.asked then "Финальное предложение" else "Попросить на 20% больше", off = o.asked, go = function()
            if o.asked then Films.say("Они не пойдут выше") return end
            o.asked = true
            if math.random() < math.clamp(0.35 + fame / 200 + rep[o.si] * 0.06, 0.1, 0.9) then
                o.pay = math.floor(o.pay * 1.2 / 50 + 0.5) * 50
                Films.say("Они сказали «да»!")
            elseif math.random() < 0.5 then Films.say("Нет, это наше финальное предложение")
            else
                local at = table.find(offers, o)
                if at ~= nil then table.remove(offers, at) end
                fill_offers()
                Films.show(nil)
                Films.say("Они отдали работу другому")
            end
        end })
        table.insert(out, { icon = "heart", label = AW.feeling(o.ci), sub = if AW.holders[AW.pid(o.ci)] then "Премия получена: +10% к оплате" else o.costar.name, tint = if AW.bond[o.ci] >= 3 then GOLD else nil })
        return out
    end, head = function(ui: any)
        local y = art_head(ui, photo_of(o.si, o.card), cap(o.shoot), "с " .. o.costar.name, set_of(o.si).place)
        ui.tiles(y, { { "studios", o.studio.name, mood(o.si) }, { "clock", "Length", mmss(o.len) } })
        return y + 126, 3
    end }
end
local function studio_view(si: number)
    local st = STUDIOS[si]
    return { title = st.name, rows = function()
        local mine = deal ~= nil and deal.si == si
        local label, value, ok = "Подписать на 3 фильма", money(st.base * 2) .. " бонус", false
        if fame < st.min_fame then label, value = "Locked", string.format("Слава %d", st.min_fame)
        elseif mine then label, value = "Твой контракт", string.format("%d из 3 фильмов", deal.done)
        elseif deal ~= nil then label, value = "Заключён с другой студией", nil :: any
        elseif rep[si] < 1 then label, value = "Сначала сним для них хороший фильм", nil :: any
        else ok = true end
        local out: { any } = { { icon = if ok or mine then "check" else "lock", label = label, value = value, off = not (ok or mine), go = function()
            if ok then
                deal = { si = si, done = 0 }
                fill_offers()
                save_career()
                Films.say("Подписано! +15% оплаты пока не закончится")
            end
        end } }
        if fame >= st.min_fame then
            local busy = job ~= nil and (job :: Job).phase ~= "travel"
            local q = set_of(si)
            table.insert(out, { icon = "home", label = "Посетить студию", value = q.place, off = busy, go = function()
                if not busy and warp_to({ q.lx, q.ly, q.lz }, q.x, q.y) then Films.say("Перемещаю тебя туда") end
            end })
            table.insert(out, { icon = "check", label = "Снимать в комнате, где я", go = function() Films.say(save_room(si)) end })
            if own[si] ~= nil then
                table.insert(out, { icon = "cross", label = "Обратно к " .. st.set.place, go = function()
                    own[si] = nil
                    save_own()
                    Films.say("Обратно в " .. st.set.place)
                end })
            end
        end
        return out
    end, head = function(ui: any)
        local wait = cool[si] - played
        art_head(ui, photo_of(si, 6), "От " .. money(st.base), if fame < st.min_fame then string.format("Нужна слава %d, у тебя %d", st.min_fame, math.floor(fame)) elseif wait > 0 then "Не звонят тебе " .. mmss(wait) else "Звонит тебе с предложениями", mood(si))
        ui.wrap("Контракт платит на 15% больше за фильм и бонус после трёх.", 32, 446, 25, ui.W - 64, ui.C.DIM)
        return 526, 4
    end }
end
if okKit then
    Films = Kit.new({ name = "Leonida Films", log = "leonida_films: приложение: ", accent = { 250, 200, 92, 1 }, picture = "leonida_films/studio.png", picture_name = "leonida_films_studio", clock = clock_text,
        pages = { { id = "jobs", tab = "Jobs", title = "Leonida Films", icon = "jobs" }, { id = "shoot", tab = "Shoot", title = "Моя съёмка", icon = "shoot" },
            { id = "career", tab = "Career", title = "Career", icon = "career" }, { id = "studios", tab = "Studios", title = "Studios", icon = "studios" } },
        rows = function(p: string)
            local out: { any } = {}
            if p == "jobs" then
                local bad = SU.problem()
                if bad ~= nil then table.insert(out, { icon = "cross", label = "VISF не готов", value = "Fix", tint = BAD, go = function() Films.show(SU.view()) end }) end
                for i, o in offers do
                    if bad ~= nil and i > 3 then break end -- room on the page
                    table.insert(out, { icon = "shoot", label = o.studio.name, sub = mmss(o.len) .. ", " .. o.shoot .. " с " .. o.costar.name, value = money(o.pay), tint = GOOD, go = function() Films.show(offer_view(o)) end })
                end
                if #out == 0 then table.insert(out, { icon = "clock", label = "Сейчас нет предложений", off = true }) end
            elseif p == "shoot" then
                local me = H.player_ped()
                if outside ~= nil and me ~= nil and interior_of(me) ~= 0 and (job == nil or (job :: Job).phase == "wrap") then
                    table.insert(out, { icon = "home", label = "Покинуть студию", tint = GOLD, go = function() hub_action = "films_leave" Films.say("Обратно на улицу") end })
                end
                if job == nil then
                    local function set(by: number) free_goal = math.clamp(free_goal + by * 30, 30, 600) vise.storage.set("free_goal", free_goal) end
                    table.insert(out, { icon = "jobs", label = "Найти работу", go = function() Films.go("jobs") end })
                    table.insert(out, { icon = "clock", label = "Таймер без работы", value = mmss(free_goal), side = set, go = function() if free_goal >= 600 then free_goal = 0 end set(1) end })
                    SU.rows(out)
                    return out
                end
                local j = job :: Job
                local busy = j.phase == "filming" or j.phase == "wrap"
                table.insert(out, { icon = "route", label = "Отметить студию на карте", off = busy, go = function()
                    if j.blip ~= nil and GameUI ~= nil then pcall(GameUI.map.destination.set_blip, j.blip) end
                    Films.say("Оно на твоей карте")
                end })
                table.insert(out, { icon = "up", label = "Пропустить поездку", off = busy, go = function() if not busy then hub_action = "films_goto" Films.say("Перемещаю тебя в студию") end end })
                local hot = clock < confirm_until
                table.insert(out, { icon = "cross", label = if hot then "Уверен(а)? Нажми ещё раз" else "Отменить съёмку", tint = BAD, off = busy, go = function()
                    if busy then return end
                    if clock < confirm_until then confirm_until = 0 end_job("cancelled") Films.say("Отменено. Они будут недовольны") else confirm_until = clock + 3 end
                end })
                SU.rows(out)
            elseif p == "career" then
                if AW.on then table.insert(out, AW.row()) end
                if goals_paid < #GOALS then
                    local g = GOALS[goals_paid + 1]
                    local have, need = g[3]()
                    table.insert(out, { icon = "check", label = "Цель: " .. g[1], sub = string.format("%s of %s", short_num(math.min(have, need)), short_num(need)), value = money(g[2]), tint = GOLD })
                end
                for _, h in history do
                    table.insert(out, { icon = "shoot", label = cap(h[1]), sub = (h[2] or "") .. ", " .. (h[4] or ""), value = money(tonumber(h[3]) or 0), tint = GOOD })
                end
                if #history == 0 then table.insert(out, { icon = "shoot", label = "Здесь появятся твои фильмы", off = true }) end
            else
                for i, st in STUDIOS do
                    local locked = fame < st.min_fame
                    table.insert(out, { icon = if locked then "lock" else "studios", label = st.name, off = locked,
                        sub = if locked then string.format("Откроется при славе %d", st.min_fame) elseif deal ~= nil and deal.si == i then string.format("Контракт: %d из 3 фильмов", deal.done) else mood(i),
                        value = money(st.base) .. "+", go = function() Films.show(studio_view(i)) end })
                end
            end
            return out
        end,
        head = function(p: string, ui: any)
            if p == "jobs" then
                hero(ui, "career", string.upper(fame_title()), string.format("Слава %d", math.floor(fame)), string.format("Новые предложения через %s", mmss(offer_refresh)), fame / 100)
                return 356, 7
            elseif p == "shoot" then
                if job == nil then
                    hero(ui, "shoot", "НИЧЕГО НЕ ЗАБРОНИРОВАНО", "Свободно сегодня", "Выбери работу, потом иди в студию")
                    return 356, 5
                end
                local j = job :: Job
                local word = if j.phase == "travel" then "Идти на площадку" elseif j.phase == "spawning" then "Труппа прибывает" elseif j.phase == "ready" then "Готово к съёмке" elseif j.phase == "filming" then "Filming" else "Wrapped"
                local y = art_head(ui, photo_of(j.offer.si, j.offer.card), cap(j.offer.shoot), "с " .. j.offer.costar.name .. " for " .. j.offer.studio.name, word)
                ui.tiles(y, { { "money", "Pay", money(j.offer.pay) }, if j.phase == "filming" then { "clock", "Take", mmss(j.scene_time) .. " / " .. mmss(j.offer.len) } else { "route", "Distance", if j.phase == "travel" then string.format("%d m", (j :: any).dist or 0) else "На площадке" } })
                ui.text(if j.phase == "ready" then "Рядом с партнёром: " .. (SU.named("quick_start") or "?") .. " or " .. (SU.named("pad_quick_start") or "?") else string.format("Режиссёру нужно %s. Разнообразие платится сверху.", mmss(j.offer.len)), 32, y + 126, 25, ui.C.DIM, nil, nil, ui.W - 64)
                return y + 168, 3
            elseif p == "career" then
                ui.tiles(128, { { "career", "Fame", string.format("%d", math.floor(fame)) }, { "shoot", "Films", tostring(math.floor(jobs_done)) }, { "money", "Earned", money(earned) }, { "money", "Лучшая оплата", money(best_pay) } })
                return 384, 6
            end
            return 128, 9
        end })

    -- ---------- Afterdark ----------
    local COMMENTS = { "Этот свет нереальный.", "Лучший пока!", "Работа камеры отличная.", "Кто выбрал это место? Уах.", "Подписался(ась) сразу.", "Лучшее в Леониде.", "Эта студия никогда не промахивается.", "Концовка меня зацепила.",
        "Смотрю из Порт-Геллхорна.", "Загружай ещё, пожалуйста.", "Саундтрек — огонь!", "Чистое кино.", "Mile Zero шлёт привет.", "Это что, Vice Beach?", "10/10, без замечаний.", "Стоит подписки.", "Мой новый любимый канал." }
    local NAMES = { "sunny_vb", "gatorfan88", "neonrider", "keylento_kai", "mrs_palms", "late_shift", "boardwalk_bo", "dj_tide", "leo_nida", "marinamike", "nightowl", "coastalcat" }
    local function comment(v: Video, i: number): (string, string)
        local k = #v.title * 7 + math.floor(v.peak) % 97 + i * 5
        if i % 9 == 4 and AW.rival_comment ~= nil then return AW.rival_comment(k) end
        return NAMES[k % #NAMES + 1], COMMENTS[(k * 3 + i) % #COMMENTS + 1]
    end
    local playing: any = nil -- { v, t, on }
    tick_player_impl = function(dt: number)
        if playing ~= nil and playing.on then
            playing.t += dt
            if playing.t >= playing.v.len then playing.t, playing.on = playing.v.len, false end
        end
    end
    local function player_view(v: Video)
        playing = { v = v, t = 0, on = true }
        return { title = "Сейчас играет", rows = function()
            local p = playing
            return { { icon = if p.on then "pause" else "play", label = if p.t >= v.len then "Смотреть заново" elseif p.on then "Pause" else "Play", go = function() if p.t >= v.len then p.t = 0 end p.on = not p.on end,
                side = function(by) p.t = math.clamp(p.t + by * 10, 0, v.len) end, value = mmss(p.t) .. " / " .. mmss(v.len) } }
        end, head = function(ui: any)
            local p, w, h = playing, ui.W - 48, 326
            local k = math.clamp(p.t / v.len, 0, 1)
            ui.card(v.card, 24, 128, w, h, nil, k)
            ui.part("frame", 24, 128, w, h)
            if p.t < 4 or not p.on then
                local ty = if v.card >= 12 then 328 else 230 -- under the name on a cover
                ui.box(26, ty, w - 4, 94, { 12, 8, 20, 0.72 })
                ui.text(v.title, ui.W / 2, ty + 10, 38, ui.C.TEXT, "condensed", "center", w - 40)
                ui.text(if v.place ~= "" then "Снято в " .. v.place else v.studio, ui.W / 2, ty + 60, 25, ui.C.ACC, "bold", "center", w - 40)
            end
            ui.box(40, 128 + h - 24, w - 32, 6, { 255, 255, 255, 0.35 })
            ui.box(40, 128 + h - 24, (w - 32) * k, 6, ui.C.ACC)
            ui.icon("dot", 32 + (w - 32) * k, 128 + h - 30, 18, ui.C.ACC)
            local y = 470
            ui.icon("play", 34, y + 2, 26, ui.C.DIM)
            ui.text(short_num(v.views) .. " просмотров", 68, y, 27, ui.C.TEXT, "bold")
            ui.icon("heart", 330, y + 2, 26, ui.C.ACC)
            ui.text(string.format("%d%% лайков", math.floor(v.likes_pct * 100 + 0.5)), 366, y, 27, ui.C.TEXT, "bold")
            local first = math.floor(p.t / 5)
            for i = 0, 2 do
                local who, what = comment(v, first - i + 50)
                ui.text(who, 34, y + 50 + i * 74, 23, ui.C.ACC, "bold")
                ui.text(what, 34, y + 78 + i * 74, 26, if i == 0 then ui.C.TEXT else ui.C.DIM, nil, nil, w - 20)
            end
            return 750, 2
        end }
    end
    local function comments_view(v: Video)
        return { title = "Comments", rows = function()
            local out = {}
            for i = 1, math.min(12, math.floor(v.views / 400)) do
                local who, what = comment(v, i)
                table.insert(out, { icon = "chat", label = what, sub = who })
            end
            if #out == 0 then table.insert(out, { icon = "chat", label = "Комментариев пока нет", off = true }) end
            return out
        end, head = function() return 128, 9 end }
    end
    local function video_view(v: Video): any
        return { title = "Video", rows = function()
            local out: { any } = {}
            if not v.out and v.edit > 0 then table.insert(out, { icon = "clock", label = "Идёт монтаж", value = mmss(v.edit), off = true })
            elseif not v.out then table.insert(out, { icon = "up", label = "Выпустить сейчас", value = if prime() then "Прайм-тайм" else "Лучше после 19:00", tint = if prime() then GOOD else GOLD, go = function() After.say(release(v)) end }) end
            table.insert(out, { icon = "play", label = if v.out then "Play" else "Preview", go = function() After.show(player_view(v)) end })
            table.insert(out, { icon = "tag", label = "Price", value = PRICES[v.price].name, side = function(by) v.price = math.clamp(v.price + by, 1, 3) end, go = function() v.price = v.price % 3 + 1 end })
            if v.out then
                local cost = promo_cost(v)
                local done = v.promos >= 2
                table.insert(out, { icon = "up", label = if v.promo > 0 then "Промо идёт" elseif done then "Уже продвигался дважды" else "Продвинуть", value = if v.promo > 0 then mmss(v.promo) elseif done then nil :: any else money(cost),
                    off = done and v.promo <= 0, tint = GOLD, go = function()
                        if v.promo > 0 or done then return end
                        if cash(-cost) then
                            v.promo, v.promos = 600, v.promos + 1
                            save_videos()
                            After.say("Промо на 10 минут")
                        else After.say("У тебя не хватает денег") end
                    end })
                table.insert(out, { icon = "chat", label = "Comments", value = short_num(v.views * 0.002), go = function() After.show(comments_view(v)) end })
            end
            return out
        end, head = function(ui: any)
            local y = art_head(ui, v.card, v.title, if v.place ~= "" then v.studio .. ", " .. v.place else v.studio, if v.out then mmss(v.len) elseif v.edit > 0 then "Editing" else "Не выпущен")
            ui.tiles(y, if v.out then { { "play", "Views", short_num(v.views) }, { "heart", "Likes", string.format("%d%%", math.floor(v.likes_pct * 100 + 0.5)) } }
                else { { "clock", "Length", mmss(v.len) }, { "tag", "За 1 тыс. просмотров", money(PRICES[v.price].share) } })
            return y + 126, 4
        end }
    end
    local function video_row(v: Video): any
        return { icon = if v.out then "videos" else "up", label = v.title, sub = if v.out then string.format("%d%% лайков, %s", math.floor(v.likes_pct * 100 + 0.5), PRICES[v.price].name) elseif v.edit > 0 then (if auto_post then "Выйдет через " else "Готов через ") .. mmss(v.edit) else "Готов к выпуску",
            value = if v.out then short_num(v.views) else "NEW", tint = if v.out then nil else GOLD, go = function() After.show(video_view(v)) end }
    end
    After = Kit.new({ name = "Afterdark", log = "leonida_films: afterdark: ", accent = { 255, 92, 122, 1 }, picture = "leonida_films/studio.png", picture_name = "leonida_films_studio", clock = clock_text,
        pages = { { id = "home", tab = "Home", title = "Afterdark", icon = "home" }, { id = "videos", tab = "Videos", title = "Мои видео", icon = "videos" },
            { id = "ranks", tab = "Ranks", title = "Топ каналов", icon = "ranks" }, { id = "money", tab = "Earnings", title = "Earnings", icon = "money" } },
        rows = function(p: string)
            local out: { any } = {}
            if p == "home" then
                local post = if AW.post_row ~= nil then AW.post_row() else nil
                if post ~= nil then table.insert(out, post) end
                for i = 1, math.min(3, #videos) do table.insert(out, video_row(videos[i])) end
                if #videos == 0 then table.insert(out, { icon = "shoot", label = "Видео пока нет", sub = "Сначала закончи съёмку Leonida Films", off = true }) end
                local _, at = ranking()
                table.insert(out, { icon = "ranks", label = "Твоё место", value = "#" .. at, go = function() After.go("ranks") end })
            elseif p == "videos" then
                for _, v in videos do table.insert(out, video_row(v)) end
                if #videos == 0 then table.insert(out, { icon = "shoot", label = "Видео пока нет", sub = "Сначала закончи съёмку Leonida Films", off = true }) end
            elseif p == "ranks" then
                local list, at = ranking()
                for i, c in list do
                    table.insert(out, { icon = if i == 1 then "career" else "people", label = string.format("%d. %s", i, c[1]), value = short_num(c[2]), tint = if i == at then GOLD else nil })
                end
            else
                table.insert(out, { icon = "money", label = "Забрать деньги", sub = "10% комиссия, или жди бесплатной выплаты", value = money(due * 0.9), tint = GOOD, off = due * 0.9 < 1, go = function()
                    local pay = pay_out(0.9)
                    After.say(if pay > 0 then money(pay) .. " в твоём кошельке" else "Пока нечего выплачивать")
                end })
                table.insert(out, { icon = "clock", label = "Следующая выплата", value = mmss(payout_timer) })
                local function flip() auto_post = not auto_post vise.storage.set("auto_post", auto_post) end
                table.insert(out, { icon = "up", label = "Публиковать новые фильмы", value = if auto_post then "Само" else "Спроси меня", side = function() flip() end, go = flip })
                local function price(by: number) new_price = (new_price - 1 + by) % 3 + 1 vise.storage.set("new_price", new_price) end
                table.insert(out, { icon = "tag", label = "Цена новых фильмов", value = PRICES[new_price].name, side = price, go = function() price(1) end })
            end
            return out
        end,
        head = function(p: string, ui: any)
            if p == "home" then
                local now, total = 0, 0
                for _, v in videos do now += rate(v) total += v.views end
                hero(ui, "people", "SUBSCRIBERS", short_num(subs), string.format("%s просмотров, +%s в минуту", short_num(total), short_num(now * 60)))
                return 356, 7
            elseif p == "money" then
                ui.tiles(128, { { "money", "Еще не выплачено", money(due) }, { "money", "Выплачено пока", money(ad_total) } })
                ui.part("tile", 24, 252, ui.W - 48, 300)
                ui.text("Последние выплаты", 48, 268, 26, ui.C.DIM, "bold")
                local top = 1
                for _, v in payouts do top = math.max(top, v) end
                for i, v in payouts do
                    local h = math.max(3, v / top * 180)
                    ui.box(48 + (i - 1) * 44, 530 - h, 32, h, if i == #payouts then ui.C.GOLD else ui.C.ACC)
                end
                if #payouts == 0 then ui.text("Здесь появится твоя первая выплата", ui.W / 2, 390, 27, ui.C.DIM, nil, "center") else ui.text("Лучший " .. money(top), ui.W - 48, 268, 26, ui.C.TEXT, "bold", "right") end
                return 566, 4
            end
            return 128, 9
        end })
end
local function tick_player(dt: number) if tick_player_impl ~= nil then tick_player_impl(dt) end end

local docks: { any } = {} -- inside KZIOX OS when that is there, else icons of their own
local function register_app(dt: number)
    if not app_registered and okKit then
        app_registered = true
        local Dock: any = require("kz_dock")
        for _, a in { { "leonida_films", "Leonida Films", "leonida_films/films_icon.png", Films }, { "afterdark", "Afterdark", "leonida_films/afterdark.png", After } } do
            table.insert(docks, Dock.new({ id = a[1], label = a[2], icon_path = a[3], app = a[4], log = "leonida_films: " .. a[2] .. ": " }))
        end
    end
    for _, d in docks do d.tick(dt) end
end

-- KZIOX Mods menu (keyboard)
local function hub_rows()
    vise.events.emit("kz_hub:add", { id = "films_accept", label = "Принять текущее предложение", group = "Leonida Films" })
    vise.events.emit("kz_hub:add", { id = "films_next", label = "Следующее предложение", group = "Leonida Films" })
    vise.events.emit("kz_hub:add", { id = "films_goto", label = "Идти на площадку (рядом с партнёром)", group = "Leonida Films" })
    vise.events.emit("kz_hub:add", { id = "films_cancel", label = "Отменить забронированную съёмку", group = "Leonida Films" })
end
vise.events.on("kz_hub:hello", function()
    hub_rows()
end)
vise.events.on("kz_hub:run", function(p: any)
    if type(p) == "table" and type(p.id) == "string" and string.sub(p.id, 1, 6) == "films_" then
        hub_action = p.id
    end
end)
hub_rows()

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

-- the timer on screen, for every VISF scene: with the game's own sprites, because VISE's overlay skips frames (it flickers)
do
    local okd, D: any = pcall(require, "ui_kit_draw")
    local native = false
    -- rect(x, y, w, h, r, g, b, a) and text(x, y, line, r, g, b)
    local function timer(rect: any, text: any)
        local j: any = job
        local shoot = j ~= nil and j.phase == "filming"
        if not shoot and free_t == nil then return end
        local t: number = if shoot then j.scene_time else free_t :: number
        local need: number = if shoot then j.offer.len else free_goal
        local wait = if shoot then j.wait else nil
        local k = math.clamp(t / need, 0, 1)
        local done = k >= 1
        local cr, cg, cb = 0.98, 0.78, 0.36
        if done then cr, cg, cb = 0.41, 0.87, 0.59 elseif wait ~= nil then cr, cg, cb = 0.96, 0.36, 0.38 end
        local line = if wait ~= nil then string.format("Начать заново в течение %d с, ещё нужно %s", math.ceil(wait), mmss(need - t))
            elseif done and shoot then "Заканчивай когда хочешь, " .. mmss(t) else string.format("%s of %s", mmss(t), mmss(need))
        rect(0, 0, 430, 62, 0.07, 0.05, 0.10, 0.84)
        text(12, 9, if wait ~= nil then "STOPPED" elseif done and shoot then "ПОНЯТНО" elseif done then "GOAL" elseif shoot then "REC" else "TIME", cr, cg, cb)
        text(90, 9, line, 0.93, 0.92, 0.97)
        rect(12, 40, 406, 8, 1, 1, 1, 0.16)
        rect(12, 40, math.max(8, 406 * k), 8, cr, cg, cb, 1)
    end
    vise.on_tick(function(dt: number)
        if not okd or AW.busy() or (free_t == nil and (job == nil or (job :: any).phase ~= "filming")) then return end
        D.begin_frame(dt)
        native = D.backend() == "game"
        if native then
            pcall(timer, function(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number)
                D.rect(18 + x * 0.75, 249 + y * 0.75, w * 0.75, h * 0.75, { r * 255, g * 255, b * 255, a })
            end, function(x: number, y: number, s: string, r: number, g: number, b: number)
                D.text(s, 18 + x * 0.75, 248 + y * 0.75, { size = 19, color = { r * 255, g * 255, b * 255, 1 }, max_width = 250 })
            end)
        end
        D.end_frame()
    end)
    vise.ui.on_hud(function()
        if AW.hud ~= nil and AW.busy() then AW.hud() return end
        if native then return end
        timer(function(x: number, y: number, w: number, h: number, r: number, g: number, b: number, a: number) vise.ui.draw_rect(24 + x, 332 + y, w, h, r, g, b, a, 4) end,
            function(x: number, y: number, s: string, r: number, g: number, b: number) vise.ui.draw_text(24 + x, 332 + y, s, r, g, b, 1) end)
    end)
end

local bridge_warned = false
local restored = false

vise.on_tick(function(dt: number)
    local step = math.clamp(if dt > 0 then dt else 1 / 60, 0.001, 0.25)
    clock += step
    if GameUI ~= nil and GameUI.update ~= nil then
        pcall(GameUI.update)
    end
    if not vise.native.available() then
        return
    end
    register_app(step)

    if hub_action ~= nil then
        local a = hub_action
        hub_action = nil
        if a == "films_accept" and job == nil and offers[offer_i] ~= nil then
            accept(offers[offer_i])
        elseif a == "films_next" then
            offer_i = (offer_i % math.max(1, #offers)) + 1
            if offers[offer_i] ~= nil then notify(offer_text(offers[offer_i]), 7) end
        elseif a == "films_goto" then
            if job == nil then
                notify("Съёмка не забронирована. Сначала прими её в приложении Leonida Films.", 4)
            else
                local j = job :: Job
                local tx, ty, tz = j.x, j.y, j.z
                if j.costar ~= nil and alive(j.costar) then
                    local okc, cx, cy, cz = H.entity_coords(j.costar :: string)
                    if okc then
                        tx, ty, tz = cx, cy, cz
                    end
                end
                local me = H.player_ped()
                if (j :: any).land ~= nil then
                    warp_to((j :: any).land, j.x, j.y)
                elseif me ~= nil then
                    local lx, ly, lz, lh = safe_land(tx, ty, tz, 3)
                    H.teleport_entity(me, lx, ly, lz, lh)
                    log("телепортирован на площадку")
                end
            end
        elseif a == "films_show" and AW.go ~= nil then
            AW.go()
        elseif a == "films_leave" then
            leave_studio()
        elseif a == "films_cancel" and job ~= nil then
            end_job("cancelled")
            notify("Съёмка отменена.", 3)
        end
    end
    tick_who(step)
    if not restored and clock > 8 and H.player_ped() ~= nil then
        restored = true
        restore_booking()
    end
    played += step
    tick_warp(step)
    tick_guest(step)
    tick_doors(step)
    tick_dressing(step)
    tick_look(step, scene_active)
    if Films ~= nil then
        Films.tick(step)
        After.tick(step)
    end
    if scene_active and not (job ~= nil and (job :: Job).phase == "filming") then
        if free_t == nil then log("сцена началась (без брони): таймер вкл") end
        local before = free_t or 0
        free_t = before + step
        if before < free_goal and before + step >= free_goal then notify("Таймер: ты достиг " .. mmss(free_goal) .. ".", 4) end
    elseif free_t ~= nil then
        log("сцена окончена после " .. mmss(free_t :: number))
        free_t = nil
    end
    tick_player(step)
    tick_goals(step)
    tick_videos(step)
    if AW.tick ~= nil then AW.tick(step) end

    offer_refresh -= step
    if offer_refresh <= 0 and job == nil then
        refresh_offers()
        notify("Leonida Films: новые предложения работы. Загляни в приложение.", 5)
    end

    if cast ~= nil then
        pcall(cast.tick, cast, step)
    end
    if job ~= nil then
        move_dot(job :: Job, step)
        tick_job(job :: Job, step)
        if not bridge_seen and not bridge_warned and clock > 30 then
            bridge_warned = true
            log("no VISF scene seen yet on this shoot (fine until you start one)")
        end
    end
end)

vise.on_unload(function()
    if Films ~= nil then
        pcall(Films.unload)
        pcall(After.unload)
    end
    if AW.close ~= nil then pcall(AW.close) end
    if guest then set_guest(false) end
    if warp ~= nil then -- never leave the player frozen
        local me = H.player_ped()
        if me ~= nil then
            H.teleport_entity(me, warp.back[1], warp.back[2], warp.back[3])
            hold(me, false)
        end
    end
    drop_look()
    let_held_go(true)
    let_interior_go()
    save_career()
    save_videos()
    end_job("unload")
    if GameUI ~= nil and GameUI.close_all ~= nil then
        pcall(GameUI.close_all)
    end
end)

log(string.format("v1.4 загружен. %s, слава %d, %d работ, заработано $%d.", fame_title(), fame, jobs_done, earned))
