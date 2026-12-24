--!nonstrict
-- Dirty Work: налёты на тайники. Кто-то рассказывает тебе, где банда держит товар; ты забираешь его, и тебе платят только за
-- то, что продашь. Что ты держишь — хранится в хранилище скрипта.
local R = {}
local function pick(t) return t[math.random(#t)] end

-- имя, обычная цена за штуку, что лежит на земле, сколько в куче
R.DRUGS = {
    coke = { "КОКАИН", 900, "prop_am_com_drugs_coke_bagged_01a", 3, 7 },
    half = { "ПОЛУКИРПИЧ", 12500, "prop_am_coke_bale_01a", 1, 2 },
    brick = { "КИРПИЧ КОКАИНА", 24000, "prop_am_coke_bale_01a", 1, 1 },
    weed = { "ТРАВКА", 240, "prop_am_com_drugs_weed_bagged_01a", 8, 18 },
    oil = { "МАСЛО ДЛЯ ВАЙПА", 320, "prop_am_com_drugs_weed_bagged_01a", 5, 10 },
    crystal = { "КРИСТАЛЛ", 650, "prop_am_com_drugs_pharma_bagged_01a", 3, 8 },
    pills = { "ТАБЛЕТКИ", 280, "prop_am_com_drugs_pharma_bagged_01a", 6, 14 },
    molly = { "МЭЛИ", 450, "prop_am_com_drugs_pharma_bagged_01a", 4, 9 },
    acid = { "КИСЛОТА", 350, "prop_am_com_drugs_pharma_bagged_01a", 4, 9 },
    watch = { "ЗОЛОТЫЕ ЧАСЫ", 2600, nil, 1, 4 },
    ring = { "КОЛЬЦА С АЛМАЗАМИ", 4200, nil, 1, 3 },
    bonds = { "ОБЛИГАЦИИ НА ПРЕДЪЯВИТЕЛЯ", 7500, nil, 1, 2 },
    cards = { "КЛОНИРОВАННЫЕ КАРТЫ", 450, nil, 6, 20 },
    drive = { "ЖЁСТКИЙ ДИСК", 9500, nil, 1, 1 },
    shrooms = { "ГРИБЫ", 220, "prop_am_com_drugs_mushrooms_bagged_01a", 6, 14 },
}
R.HELD = { "brick", "half", "coke", "crystal", "molly", "acid", "oil", "pills", "shrooms", "weed", "drive", "bonds", "ring", "watch", "cards" }
R.ORDER = { "brick", "half", "coke", "crystal", "molly", "acid", "oil", "pills", "shrooms", "weed" }

-- Банды, которые не одна из больших.
R.CREWS = {
    { name = "БАНДА С ПРИЧАЛА", key = "dockside", models = { "g_m_m_italian_mafia_01", "g_m_m_italian_mafia_02", "ie_gange_m_00" } },
    { name = "НОЧНАЯ СМЕНА", key = "nightshift", models = { "ie_driby_m_00", "g_m_m_cashcity_00", "ie_stick_m_00", "ie_gange_m_02" } },
    { name = "КАМПУСНЫЕ ТОРГОВЦЫ", key = "campus", models = { "g_m_m_cmp_ectsy_00", "g_m_m_cmp_indwg_00", "ie_gangi_m_01", "g_m_m_cmp_indwg_grd_00" } },
    { name = "ЖЕЛЕЗНЫЕ СВЯТЫЕ", key = "ironsaints", models = { "g_m_m_fap_00", "g_m_m_fap_01", "g_m_m_fap_02", "ie_hopam_m_00", "ie_atmrb_m_00" } },
    { name = "ТРАЙЛЕРНЫЕ ВАРАНА", key = "cooks", models = { "g_m_m_cmp_grlab_00", "g_m_m_cmp_chop_00", "ie_gange_m_01", "ie_gangi_m_00" } },
    { name = "ПРИБРЕЖНЫЙ КАРТЕЛЬ", key = "coastal", models = { "g_m_m_coa_cartel_00", "g_m_m_cmp_drgkp_grd_00" } },
}
-- Сколько их: в основном настоящая банда, иногда горстка, иногда маленькая армия.
function R.size(threat)
    local roll = math.random() + (threat - 3) * 0.05
    if roll < 0.25 then return math.random(4, 7) end
    if roll < 0.68 then return math.random(8, 13) end
    if roll < 0.92 then return math.random(14, 20) end
    return math.random(21, 28)
end
-- Что у каждого с собой: в основном пистолеты, кое-где биты и ножи, потяжелее для охранников и опасных банд.
R.BATS = { [0x29E48687] = true, [0x4969611C] = true }
function R.weapon(threat, tough, heavy)
    local roll = math.random()
    if heavy or tough and threat >= 4 then return pick({ 0x298D4E30, 0x9B877501, 0xF238661C }) end
    if tough then return if roll < 0.5 then 0x9B877501 elseif roll < 0.7 then 0xF238661C else 0x5875B5DC end
    if roll < 0.2 then return 0x29E48687 end -- бита
    if roll < 0.28 then return 0x4969611C end -- нож
    return if roll < 0.28 + threat * 0.05 then 0x9B877501 else 0x5875B5DC
end

-- Каждый налёт — один из этих: как называется, что они держат, сколько лишних людей, и что говорит наводка.
-- %g банда, %d товар, %p место.
R.SCENES = {
    { "ТОЧКА СБЫТА", { "coke", "coke", "weed", "pills" }, 0, {
        "%g торгует %d из %p весь день. Мешок не уходит с их ног.",
        "Я покупал у %g в %p час назад. Они сидят на тяжёлом %d.",
        "%g считают деньги в %p. Половина из них под своим же %d." } },
    { "ПАРТИЯ", { "brick", "half", "half", "coke" }, 2, {
        "Пришла партия для %g. Лежит на земле в %p, пока не приедет их водитель.",
        "%g скинули часть и делят её в %p. Кирпичи. Не иди один.",
        "Грузовик сломался. %g сидят на всем грузе в %p, потные." } },
    { "ФЕРМА ДЕНЕГ", { "weed", "weed", "oil", "oil" }, 0, {
        "%p слышно с дороги. %g только что срезали урожай.",
        "%g сушат и фасуют в %p. Лёгкая банда, большие мешки.",
        "Мой кузен триммит для %g. Говорит, весь урожай сегодня в %p." } },
    { "ЗАПАСЫ ДЛЯ ВЕЧЕРИНКИ", { "molly", "acid", "pills", "coke" }, 0, {
        "Выходные фестиваля. %g раздают %d в %p как конфеты.",
        "%g снабжают каждый клуб на полосе. Загружаются в %p.",
        "Пацаны крутят это для %g в %p. Товар настоящий,though: %d." } },
    { "ВАРКА", { "crystal", "crystal", "pills", "crystal" }, 1, {
        "%g варили прошлой ночью. Партия остывает в %p.",
        "Что-то воняет в %p. Это %g и куча %d.",
        "%g-варщик должен мне денег. Сказал, где партия: %p." } },
    { "СМЕНА", { "half", "crystal", "weed", "molly" }, 1, {
        "%g меняются с приезжими в %p. Каждый принёс что-нибудь.",
        "Две банды, одна сделка, весь %d что можешь унести. %p. Спрашивай %g.",
        "%g думают, что %p безопасно из-за камер. Камеры не работают." } },
    { "СОБИРАТЕЛИ", { "shrooms", "acid", "shrooms", "weed" }, -1, {
        "%g провели неделю в болоте и вернулись с %d. Они в %p.",
        "Никто толком не сторожит. %g, %p, куча %d." } },
}
R.TIPS_FROM = { "Дэкс, ночной вахтёр", "Роза из прачечной", "Пеликан, моторист лодок", "Смоукс, отставной бегун", "Джуни, повар линии",
    "Беа, залоговое бюро", "Тито на автомойке", "Коуч, автобусный водитель", "Медсестра Кей", "Ламар, парикмахер", "Винк, бармен", "Старый Полли, рыболовный магазин" }

-- Напарники за найм: список людей, один из них наугад каждый раз, и как их зовут.
R.MEN = { "НАЁМНИК", { "a_m_x_aa_criminalcity_casual_mixed_mid_00", "a_m_y_aa_hiphop_casual_mixed_mid_00", "a_m_y_aa_streetwear_casual_mixed_mid_00",
    "a_m_x_aa_motorcycleclassic_casual_mixed_mid_00", "a_m_y_aa_genpopcuban_casual_mixed_mid_00", "a_m_x_aa_genpopcuban_casual_mixed_mid_00" },
    { "Буги", "Свитч", "Танк", "Дикон", "Рико", "Найн", "Питбуль", "Слим", "Мосс", "Каттер", "Хэтч", "Бишоп", "Гейтор", "Нокс", "Смоук", "Дизель", "Эхо", "Уэс" } }
R.WOMEN = { "НАЁМНИЦА", { "g_f_m_finalchapter_00", "g_f_m_cashcity_00", "ie_dtft_f_00", "ie_psmug_f_00", "g_f_m_fap_02" },
    { "Ви", "Рокси", "Нова", "Текс", "Крикет", "Джинкс", "Сейбл", "Датч", "Марз", "Кат-Ай", "Люкс", "Рейвен", "Пеппер", "Индиго", "Сторм", "Ру" } }
-- Дела, где вся банда против.
function R.crewed(c) return c.kind == "wipe" or c.kind == "turf" or c.raid ~= nil end

function R.name(key) return R.DRUGS[key][1] end
-- Today's street price: every product goes up and down on its own from day to day.
function R.price(key, day)
    local n = 0
    for i = 1, #key do n = n * 31 + string.byte(key, i) end
    local s = math.sin((n % 977) * 12.9898 + day * 78.233) * 43758.5453
    local swing = 0.75 + (s - math.floor(s)) * 0.6
    return math.floor(R.DRUGS[key][2] * swing / 5 + 0.5) * 5
end
function R.worth(bag, day)
    local total = 0
    for key, n in pairs(bag) do total += n * R.price(key, day) end
    return total
end

-- Turns a contract into a raid.
function R.make(c, day, mult)
    if math.random() < 0.45 then c.gang = pick(R.CREWS) end
    local scene = pick(R.SCENES)
    c.targets = R.size(c.threat) + math.max(0, scene[3])
    local piles, bag = {}, {}
    for i = 1, math.min(4, 2 + (if c.targets > 7 then 1 else 0) + (if c.targets > 13 then 1 else 0)) do
        local key = scene[2][i]
        local d = R.DRUGS[key]
        local n = math.max(1, math.floor(math.random(d[4], d[5]) * (0.75 + c.threat * 0.06 + c.targets * 0.035) * mult + 0.5))
        table.insert(piles, { key = key, n = n })
        bag[key] = (bag[key] or 0) + n
    end
    local line = pick(scene[4])
    line = string.gsub(line, "%%g", c.gang.name)
    line = string.gsub(line, "%%d", string.lower(R.name(piles[1].key)))
    line = string.gsub(line, "%%p", c.place.name)
    c.raid = { scene = scene[1], piles = piles, bag = bag, from = pick(R.TIPS_FROM) }
    c.why = line
    c.who = c.gang.name
    c.duo = c.targets >= 10
    c.guards, c.goal, c.extra, c.model, c.look, c.car = 0, nil, 0, nil, nil, nil
    -- наводка — это только чьё-то предположение
    c.best = math.floor(R.worth(bag, day) * (0.85 + math.random() * 0.3) / 50 + 0.5) * 50
    c.pay = c.best
    return c
end

-- Марка: один человек, с чем-то при нём. Напугай — отдаст. Или кто-то его ждёт, или
-- это твоё: использовать или продавать. %n — имя марки, %t что при нём, %c клиент.
R.MARKS = {
    { "БЕГУН", { "coke", "pills" }, { "Таскает %t через весь город пешком. Живой дороже мёртвого.", "Он возит %t для людей, которые не знают, что он прилаживает. Не убивай, просто отбери." } },
    { "ВАРЩИК", { "crystal", "molly" }, { "%n носит свой собственный %t, потому что никому не верит. Направь в него что-нибудь.", "Эта неделя получил товаром: %t. Ломается легко." } },
    { "ГРОВЕР", { "weed", "oil" }, { "%n развозит образцы: %t. Всё, что у него есть, — большой рот.", "Он разносит %t руками. За него драться не станет." } },
    { "КУРЬЕР", { "watch", "ring" }, { "Ювелирный курьер. %t в его куртке, и он останавливается на обед каждый день.", "У %n %t при нём до пяти. Он не герой." } },
    { "БУХГАЛТЕР", { "bonds", "cards" }, { "Носит %t домой каждую ночь. Напугай — отдаст.", "%n держит %t там, где может чувствует. Лучше живым: он наполнит снова." } },
    { "РЕШАЛА", { "drive" }, { "%t, который он носит, стоит больше, чем он. И его не ломай.", "%n продаёт то, что на этом %t, кому угодно. Успей раньше." } },
}
R.CLIENTS = { "Брокер", "Мистер Эйбел", "Доминга", "Санни", "Николай", "Тётушка Фэй", "Келл", "Профессор" }
function R.list(loot)
    local out = {}
    for _, l in ipairs(loot) do table.insert(out, (if l.n > 1 then l.n .. " " else "") .. string.lower(R.name(l.key))) end
    return table.concat(out, " и ")
end
function R.mark(c, day, mult)
    local m = pick(R.MARKS)
    local loot, worth = {}, 0
    for i, key in ipairs(m[2]) do
        if i == 1 or math.random() < 0.55 then
            local d = R.DRUGS[key]
            local n = math.max(1, math.floor(math.random(d[4], d[5]) * (0.9 + c.threat * 0.08) * mult + 0.5))
            table.insert(loot, { key = key, n = n })
            worth += n * R.price(key, day)
        end
    end
    local first = string.match(c.who, "^%S+") or c.who
    local line = string.gsub(pick(m[3]), "%%n", first)
    c.why = string.gsub(line, "%%t", R.list(loot))
    c.role, c.loot, c.targets, c.guards = m[1], loot, 0, 0
    if math.random() < 0.5 then
        c.client = pick(R.CLIENTS)
        c.why ..= " " .. c.client .. " его ждёт."
        c.pay = math.floor(worth * 1.05 / 50 + 0.5) * 50 -- честная цена, и покупателя искать не надо
        c.goal, c.extra = nil, 0
    else
        c.why ..= " Всё, что у него есть — твоё."
        c.pay, c.goal, c.extra = math.floor(worth / 50 + 0.5) * 50, nil, 0
    end
    c.best = c.pay
    return c
end

-- Что ты держишь ------------------------------------------------------------------------------------------
R.held = {}
function R.load()
    local raw = vise.storage.get("product")
    R.held = {}
    if type(raw) == "string" then
        for key, n in string.gmatch(raw, "(%w+)=(%d+)") do
            if R.DRUGS[key] ~= nil then R.held[key] = tonumber(n) end
        end
    end
end
local function store()
    local out = {}
    for key, n in pairs(R.held) do
        if n > 0 then table.insert(out, key .. "=" .. n) end
    end
    vise.storage.set("product", table.concat(out, "|"))
end
function R.add(key, n)
    R.held[key] = math.max(0, (R.held[key] or 0) + n)
    if R.held[key] == 0 then R.held[key] = nil end
    store()
end
function R.empty()
    R.held = {}
    store()
end

-- Мешки на земле -----------------------------------------------------------------------------------------
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return h ~= nil and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function remove(h)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    N("OBJECT::DELETE_OBJECT", "buf->", b)
end
-- На чём разложен тайник, и что вокруг; потом что-нибудь, чтобы спрятать мешок за этим.
R.TABLES = { "prop_am_table_plastic_folding_01a", "prop_am_table_picnic_01a", "prop_am_table_metal_03a", "prop_am_table_plastic_02a", "prop_am_table_wood_05a" }
R.SEATS = { "prop_am_chair_plastic_01a", "prop_am_chair_metal_01a", "prop_am_chair_plastic_02a" }
R.COVER = { "prop_am_crate_wood_01a", "prop_am_barrel_metal_01a", "prop_am_box_cardboard_pile_01a", "prop_am_crate_wood_05a", "prop_am_pallet_box_01a" }
local function known(name) return N("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(name)) == true end
local function choose(list)
    local ok = {}
    for _, name in ipairs(list) do
        if known(name) then table.insert(ok, name) end
    end
    return if #ok > 0 then pick(ok) else nil
end
-- Насколько верх выше начала, насколько низ глубже, и половина его длины.
local function size(name)
    local lo, hi = buffer.create(16), buffer.create(16)
    N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", vise.mm3_64(name), lo, hi)
    local bottom, top = buffer.readf32(lo, 8), buffer.readf32(hi, 8)
    if top - bottom < 0.05 or top - bottom > 4 then return nil end
    return top, bottom, (buffer.readf32(hi, 0) - buffer.readf32(lo, 0)) / 2, (buffer.readf32(hi, 4) - buffer.readf32(lo, 4)) / 2
end
local function make(out, name, x, y, z, near)
    local thing = { x = x, y = y, z = z, model = vise.mm3_64(name), t = 0, near = near, scenery = true }
    N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", thing.model, x, y, z, false)
    table.insert(out, thing)
end
function R.facing(x, y, tx, ty) return math.atan2(ty - y, tx - x) - math.pi / 2 end
-- Расставляет место: стол с мешками на нём и места вокруг (или мешки на земле, когда игре нечего дать нам
-- стол), и на больших делах один мешок вне взгляда за чем-нибудь рядом. ground(x, y, z) находит пол.
function R.put(c, x, y, z, near, ground, private)
    local piles, things = {}, {}
    local plan = { x = x, y = y, z = z, seats = {}, hx = 0.6, hy = 0.6 }
    local count = #c.raid.piles
    -- a table only now and then, and only where nobody can see it from the street; mostly it's stacked behind things
    local name = if private and math.random() < 0.25 then choose(R.TABLES) else nil
    plan.table = name ~= nil
    local top, bottom, hx, hy
    if name ~= nil then top, bottom, hx, hy = size(name) end
    local tz = z
    if top ~= nil then
        tz = z - bottom
        make(things, name, x, y, tz, near)
        plan.hx, plan.hy = hx, hy
        for i = 1, 2 do
            local seat = choose(R.SEATS)
            local _, low = nil, nil
            if seat ~= nil then _, low = size(seat) end
            if low ~= nil then
                -- at the two ends of the table, a little back from it
                local side = if i == 1 then 1 else -1
                local sx, sy = x, y
                if hx >= hy then sx += side * (hx + 0.55) else sy += side * (hy + 0.55) end
                make(things, seat, sx, sy, z - low, near)
                things[#things].turn = R.facing(sx, sy, x, y)
                table.insert(plan.seats, { sx, sy })
            end
        end
    end
    -- crates, barrels and boxes in a rough half circle: the bags are tucked in behind them
    local nooks = {}
    if top == nil then
        plan.hx, plan.hy = 1.4, 1.4
        local turn = math.random() * 6.28
        for i = 1, math.max(3, count) do
            local a = turn + (i - 1) * 0.95
            local cover = choose(R.COVER)
            local _, low, cx, cy = nil, nil, nil, nil
            if cover ~= nil then _, low, cx, cy = size(cover) end
            if low ~= nil then
                local gx, gy, gz = x + math.cos(a) * 2, y + math.sin(a) * 2, z
                if ground ~= nil then
                    local fx, fy, fz = ground(gx, gy, z, 1)
                    if fx ~= nil and math.abs(fz - z) < 1 then gz = fz end
                end
                make(things, cover, gx, gy, gz - low, near)
                things[#things].turn = a + math.random() * 0.6
                local back = math.max(0.3, 2 - math.min(1.3, math.max(cx, cy) + 0.3))
                table.insert(nooks, { x + math.cos(a) * back, y + math.sin(a) * back, gz + 0.04 })
            end
        end
    end
    for i, p in ipairs(c.raid.piles) do
        local px, py, pz = x + math.cos(i / count * 6.28) * 0.75, y + math.sin(i / count * 6.28) * 0.75, z + 0.04
        local hidden = i == count and count >= 3
        if hidden then
            local a = math.random() * 6.28
            local gx, gy, gz = x + math.cos(a) * 7, y + math.sin(a) * 7, z
            if ground ~= nil then
                local fx, fy, fz = ground(gx, gy, z, 5)
                if fx ~= nil then gx, gy, gz = fx, fy, fz else gx, gy = x + math.cos(a) * 3, y + math.sin(a) * 3 end
            end
            local cover = choose(R.COVER)
            local _, low, cx, cy = nil, nil, nil, nil
            if cover ~= nil then _, low, cx, cy = size(cover) end
            local back = 0.6
            if low ~= nil then
                make(things, cover, gx, gy, gz - low, near)
                plan.cover = { gx, gy }
                back = math.min(1.6, math.max(cx, cy) + 0.3)
            end
            -- on the far side of it, seen from the table
            local away = math.atan2(gy - y, gx - x)
            px, py, pz = gx + math.cos(away) * back, gy + math.sin(away) * back, gz + 0.04
        elseif nooks[i] ~= nil then
            px, py, pz = nooks[i][1], nooks[i][2], nooks[i][3]
        elseif top ~= nil then
            -- in a row along the table's longer side
            local along = (i - (math.min(count, 3) + (if count >= 4 then 0 else -1)) / 2 - 0.5) * 0.36
            if hx >= hy then px, py = x + math.clamp(along, -hx + 0.1, hx - 0.1), y else px, py = x, y + math.clamp(along, -hy + 0.1, hy - 0.1) end
            pz = tz + top + 0.03
        end
        local pile = { key = p.key, n = p.n, x = px, y = py, z = pz, model = vise.mm3_64(R.DRUGS[p.key][3]), t = 0, near = near,
            hidden = hidden, late = if top ~= nil and not hidden then 1.2 else 0 }
        table.insert(piles, pile)
    end
    return piles, things, plan
end
-- Тайник где положено: всё в одном месте у стены, бок о бок, на столе когда с улицы никто не видит,
-- иначе на земле между парой ящиков. at: { x, y, z, front }
function R.lay(c, at, near, private)
    local piles, things = {}, {}
    local plan = { desk = nil }
    local fx, fy = math.cos(at.front), math.sin(at.front)
    local ux, uy = -fy, fx -- along the wall
    local name = if private and math.random() < 0.6 then choose(R.TABLES) else nil
    local top, bottom, hx, hy = nil, nil, nil, nil
    if name ~= nil then top, bottom, hx, hy = size(name) end
    local back, z, long = -0.2, nil, 0
    if top ~= nil then
        make(things, name, at.x, at.y, at.z - bottom, near)
        things[1].turn = if hx >= hy then at.front + math.pi / 2 else at.front
        long = math.max(hx, hy)
        z = at.z - bottom + top + 0.01
        plan.desk = math.min(hx, hy) + 0.45
    end
    -- каждая куча берёт столько места, сколько нужно; что велико для стола — стоит на земле в конце ряда
    local row, floor, high, low_ = {}, {}, 0, 0
    for _, p in ipairs(c.raid.piles) do
        local _, low, cx, cy = size(R.DRUGS[p.key][3])
        local half = math.clamp(math.max(cx or 0.15, cy or 0.15), 0.1, 0.75)
        local e = { p = p, half = half, low = low or 0 }
        if top ~= nil and (half > 0.3 or high + half * 2 + 0.06 > long * 2 - 0.1) then table.insert(floor, e) low_ += half * 2 + 0.15
        else table.insert(row, e) high += half * 2 + (if top ~= nil then 0.06 else 0.15) end
    end
    local function line(list, start, room, on_top, out)
        local o = start
        for _, e in ipairs(list) do
            o += e.half
            table.insert(piles, { key = e.p.key, n = e.p.n, x = at.x + ux * o + fx * out, y = at.y + uy * o + fy * out, z = (if on_top then z else at.z + 0.02) - e.low, model = vise.mm3_64(R.DRUGS[e.p.key][3]), t = 0,
                near = near, hidden = false, late = if on_top then 1.2 else 0 })
            o += e.half + room
        end
        return o
    end
    if top ~= nil then
        line(row, -high / 2, 0.06, true, 0)
        if #floor > 0 then long = math.max(long, line(floor, long + 0.2, 0.15, false, 0)) end
    else
        line(row, -high / 2, 0.15, false, back)
        long = high / 2
    end
    for side = -1, 1, 2 do -- something at both ends
        local cover = choose(R.COVER)
        if cover ~= nil then
            local _, low, cx, cy = size(cover)
            if low ~= nil then
                local o = side * (long + 0.45 + math.max(cx, cy))
                make(things, cover, at.x + ux * o - fx * 0.25, at.y + uy * o - fy * 0.25, at.z - low, near)
                things[#things].turn = at.front + side * 0.2
            end
        end
    end
    return piles, things, plan
end
-- Находит мешки, когда игра их сделала. Истина, когда один только что подняли встроенной подсказкой игры.
function R.watch(p, dt, close)
    if p.taken then return false end
    if p.late ~= nil then
        -- стол должен быть там, прежде чем что-нибудь кладут на него
        p.late -= dt
        if p.late > 0 then return false end
        p.late = nil
        N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", p.model, p.x, p.y, p.z, false)
    end
    if p.ent == nil then
        p.t += dt
        if p.t < 0.5 then return false end
        p.t = 0
        for _, e in ipairs(p.near(p.x, p.y, p.z, if p.scenery then 1.2 else 0.5, 3, 20)) do
            if N("ENTITY::GET_ENTITY_MODEL", "h->u64", e) == p.model then
                p.ent = e
                if p.turn ~= nil then N("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, p.turn) end
                break
            end
        end
        return false
    end
    return close and not there(p.ent)
end
-- Что делает банда, пока ничего не случилось: встроенные rutины игры (фасуют таблетки, курят трубку, пьют,
-- стоят вокруг и болтают), и один из них таскает вещи туда-сюда.
R.ACTS = {
    bag = { 0x5AD7D015 }, -- bagging pills at a table
    sit = { 0x66C55B51, 0xBA722BE2, 0x4B54EE60, 0x53646925, 0x293DB535 }, -- on a chair: drinking, smoking
    talk = { 0xE6B77638, 0x5C7082E0, 0x9C6DD335, 0xC5F4E955, 0xC62144F0, 0x209CE39D, 0x68299154 }, -- standing about together
    high = { 0x9D68B197, 0x00D32D0C, 0xE0752EC6, 0x9DF29BB7, 0x5ECF315D }, -- a pipe, or already feeling it
}
R.ACTS.post = { 0xAD5C9085, 0xC6315488, 0xC62144F0 } -- keeping watch
R.ACTS.lean = { 0x4226A092, 0x289A69E5, 0xE1D399AD, 0xB0941CD8, 0xBB02456C } -- back against the wall
R.ACTS.smoke = { 0x53C5566F, 0x1C1FF1BA, 0x53C5566F } -- a cigarette, or on the phone
local AT_TABLE = { "bag", "sit", "sit" }
local AROUND = { "walk", "talk", "talk", "smoke", "guard", "walk", "talk", "talk", "smoke", "walk", "high", "talk", "talk", "move", "walk", "guard" }
local WALK, WALK_CLIP = "gameplay@locomotion@male_generic@carry@heavy@standing@two_hands@walk", "walk_neutral"
-- Даёт каждому в очереди место и чем заняться: ходить с пушкой, стоять парами и тройками
-- talking, smoking, keeping watch, all within reach of the stuff. plan.floor(x, y) finds a place to stand, or nil.
function R.cast(queue, plan)
    local seats, talkers = 0, 0
    local wide = plan.hx >= plan.hy
    local turn = math.random() * 6.28
    local floor = plan.floor or function(x, y) return x, y, plan.z end
    -- somewhere r metres out, trying other directions when a wall or the road is in the way
    local function out(a, r)
        for k = 0, 5 do
            local b = a + k * 1.1
            local x, y, z = floor(plan.x + math.cos(b) * r, plan.y + math.sin(b) * r)
            if x ~= nil and math.abs(z - plan.z) < 2.5 then return x, y, z end
        end
        return nil
    end
    local group = nil
    for i, q in ipairs(queue) do
        local part = if plan.table and i <= 3 then AT_TABLE[i] else AROUND[(i - 1) % #AROUND + 1]
        local a = turn + i * 2.4
        local x, y, z, tx, ty = nil, nil, nil, plan.x, plan.y
        if part == "bag" then
            if wide then x, y = plan.x, plan.y - plan.hy - 0.4 else x, y = plan.x - plan.hx - 0.4, plan.y end
            z = plan.z
        elseif part == "sit" then
            seats += 1
            local seat = plan.seats[seats]
            if seat ~= nil then x, y, z = seat[1], seat[2], plan.z else part = "smoke" end
        end
        if part == "talk" then
            talkers += 1
            local n = (talkers - 1) % 2
            if n == 0 then
                local gx, gy, gz = out(a, 4 + math.random() * 7)
                group = if gx ~= nil then { gx, gy, gz, math.random() * 6.28 } else nil
            end
            if group ~= nil then
                local side = group[4] + n * math.pi
                x, y, z = group[1] + math.cos(side) * 0.55, group[2] + math.sin(side) * 0.55, group[3]
                tx, ty = group[1], group[2]
            else
                part = "guard"
            end
        elseif part == "smoke" or part == "high" then
            x, y, z = out(a, 3.5 + math.random() * 7)
            if x ~= nil then tx, ty = x + math.cos(a), y + math.sin(a) end
        elseif part == "walk" then
            x, y, z = out(a, 4 + math.random() * 7)
        elseif part == "move" then
            local cover = plan.cover
            if cover == nil then
                part = "guard"
            else
                local far = R.facing(plan.x, plan.y, cover[1], cover[2]) + math.pi / 2
                local r = math.max(plan.hx, plan.hy) + 1.6
                q.a = { plan.x + math.cos(far) * r, plan.y + math.sin(far) * r }
                q.b = { cover[1] - math.cos(far) * 1.4, cover[2] - math.sin(far) * 1.4 }
                x, y, z, tx, ty = q.a[1], q.a[2], plan.z, q.b[1], q.b[2]
            end
        end
        if x == nil and part ~= "guard" then part = "guard" end
        q.part = part
        q.show = plan.private == true and (part == "walk" or part == "guard")
        if x ~= nil then
            q.x, q.y, q.z, q.turn = x, y, z, R.facing(x, y, tx, ty)
        end
    end
end
local UNARMED = 0x5595784F
-- Один человек, который интересует, и кто с ним. queue[1] — цель, остальные за ней присматривают.
--   home / office  a detail: one towards the street, the others spread around the property
--   out            один, или с тем, кого знает: болтают, курят, в телефоне
function R.stage(queue, plan, scene)
    local turn = math.random() * 6.28
    local street = plan.way or turn
    local function out(a, r)
        for k = 0, 6 do
            local b = a + (if k % 2 == 0 then 1 else -1) * k * 0.45
            local x, y, z = plan.floor(plan.x + math.cos(b) * r, plan.y + math.sin(b) * r)
            if x ~= nil and math.abs(z - plan.z) < 3 then return x, y, z end
        end
        return nil
    end
    local function put(q, part, x, y, z, tx, ty)
        q.part = part
        if x ~= nil then q.x, q.y, q.z, q.turn = x, y, z, R.facing(x, y, tx, ty) end
    end
    local boss = queue[1]
    if boss == nil then return end
    local second = queue[2]
    local chat = second ~= nil and (scene == "out" or math.random() < 0.4)
    if chat then
        put(boss, "talk", plan.x + math.cos(turn) * 0.55, plan.y + math.sin(turn) * 0.55, plan.z, plan.x, plan.y)
        put(second, "talk", plan.x - math.cos(turn) * 0.55, plan.y - math.sin(turn) * 0.55, plan.z, plan.x, plan.y)
    else
        put(boss, if math.random() < 0.75 then "smoke" else "walk", plan.x, plan.y, plan.z, plan.x + math.cos(street), plan.y + math.sin(street))
    end
    for i = if chat then 3 else 2, #queue do
        local n = i - (if chat then 2 else 1)
        local q = queue[i]
        if scene == "out" then
            local x, y, z = out(turn + n * 2.1, 4 + math.random() * 4)
            put(q, "smoke", x, y, z, plan.x, plan.y)
        elseif n == 1 then
            local x, y, z = out(street, 11)
            put(q, "guard", x, y, z, plan.x + math.cos(street) * 40, plan.y + math.sin(street) * 40)
        else
            local a = street + n * 1.7 + math.random() * 0.4
            local x, y, z = out(a, 10 + math.random() * 10)
            put(q, if n % 2 == 0 then "walk" elseif math.random() < 0.25 then "smoke" else "guard", x, y, z, plan.x + math.cos(a) * 60, plan.y + math.sin(a) * 60)
        end
        q.show = plan.private == true and scene == "home" and q.part == "walk"
    end
end
-- Рутина одного человека, несколько раз в секунду, пока никто ничего не заметил.
function R.act(m, dt, z, set_scenario, near)
    if m.part == nil then return end
    m.act_t = (m.act_t or 0) + dt
    if m.act == nil then
        if m.act_t < 2 then return end -- they get their gun first, then put it away
        m.act = true
        if m.part == "walk" or m.part == "guard" then
            -- бродит по своему участку, или держится поста; пушка показывается только там, где другие не видят
            N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
            if not m.show then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, UNARMED, true, 0, false, false) end
            local reach, rest = 9, 3 + math.random() * 5
            if m.part == "guard" then reach, rest = 2.5, 8 + math.random() * 8 end
            if m.indoors then reach, rest = 1.6, 6 + math.random() * 9 end
            N("TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->", m.ped, m.at[1], m.at[2], m.z or z, reach, 2, rest, false)
            return
        end
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
        N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, UNARMED, true, 0, false, false)
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", m.ped, m.at[1], m.at[2], (m.z or z) + 1, false, false, true, 0)
        N("ENTITY::SET_ENTITY_HEADING", "h,f32->", m.ped, m.turn)
        if m.part == "move" then
            m.leg, m.pause = "b", 0.5
            pcall(vise.anim.request_dict, WALK)
            m.box = { x = m.at[1], y = m.at[2], z = z + 1.6, model = vise.mm3_64("prop_am_box_cardboard_01a"), t = 0, near = near }
            N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", m.box.model, m.box.x, m.box.y, m.box.z, false)
        else
            set_scenario(m.ped, pick(R.ACTS[m.part]), { keep_blocking = true, play_enter_anim = false })
        end
        return
    end
    if m.part ~= "move" then return end
    -- туда-обратно с коробкой
    if m.box.ent == nil then
        R.watch(m.box, dt, false)
        if m.box.ent ~= nil then
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.box.ent, false, false)
            N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.box.ent, m.ped, 0, 0, 0.42, 0.12, 0, 0, 0, false, false, false, false, 2)
        end
    end
    if m.pause ~= nil then
        m.pause -= dt
        if m.pause > 0 then return end
        m.pause = nil
        local to = m[m.leg]
        local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", m.ped, false)
        if x == nil then return end
        N("ENTITY::SET_ENTITY_HEADING", "h,f32->", m.ped, R.facing(x, y, to[1], to[2]))
        pcall(vise.anim.play, m.ped, WALK, WALK_CLIP, { loop = true, rate = 1, blend_in = 0.25, blend_out = 0.25, auto_request = true })
        m.walked = 0
        return
    end
    m.walked += dt
    local to = m[m.leg]
    local x, y = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", m.ped, false)
    if x == nil then return end
    local far = math.sqrt((x - to[1]) ^ 2 + (y - to[2]) ^ 2)
    if far < 0.6 or m.walked > 14 or (m.last ~= nil and far > m.last + 0.05 and m.walked > 1) then
        pcall(vise.anim.stop, m.ped, WALK, WALK_CLIP, 4)
        m.leg = if m.leg == "b" then "a" else "b"
        m.pause, m.last = 2 + math.random() * 3, nil
        return
    end
    m.last = far
end
-- Something happened (or it's over): they drop what they were doing.
function R.stop(m, clear)
    if m.box ~= nil then
        if there(m.box.ent) then remove(m.box.ent) end
        m.box = nil
    end
    if m.act then
        m.act = nil
        m.part = nil
        clear(m.ped, false)
    end
    m.part = nil
end
-- Когда большая часть банды ушла, остальные теряют дух: некоторые бегут, некоторые поднимают руки или просят.
function R.break_up(crew, player, flee, clear)
    local ran, gave = 0, 0
    for _, m in ipairs(crew) do
        if not m.down and not m.yield and not m.ran then
            R.stop(m, clear)
            clear(m.ped, false)
            m.fighting = false
            N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, UNARMED, true, 0, false, false)
            if math.random() < 0.5 then
                m.ran, m.run_t = true, 0
                ran += 1
                N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", m.ped, 46, false)
                N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
                flee(m.ped)
            else
                m.yield = true
                gave += 1
                N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
                if math.random() < 0.6 then
                    N("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", m.ped, -1, player, -1, 0)
                else
                    N("TASK::TASK_COWER", "h,i32,h,i32->", m.ped, -1, player, 0)
                end
            end
        end
    end
    return ran, gave
end
R.remove, R.choose, R.measure, R.prop = remove, choose, size, make
function R.take(p)
    p.taken = true
    if there(p.ent) then remove(p.ent) end
    p.ent = nil
    R.add(p.key, p.n)
end
function R.sweep(piles)
    for _, p in ipairs(piles or {}) do
        if not p.taken and there(p.ent) then remove(p.ent) end
        p.ent = nil
    end
end
-- Кто где сидит на обратном пути, решается один раз: водитель для каждой машины сначала, он впереди в первой, все остальные
-- где есть место. Два человека никогда не получают одно место. Никто без места не ждёт: они идут пешком.
function R.places(q, crew, alive)
    if q.placed then return end
    q.placed = true
    local free = {}
    for _, seat in ipairs({ -1, 0, 1, 2 }) do
        for _, car in ipairs(q.cars) do
            if there(car) then
                local n = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", (N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)))
                if seat + 2 <= (if type(n) == "number" and n > 0 then n else 4) then table.insert(free, { car, seat }) end
            end
        end
    end
    local people = {}
    for i = 2, #crew do if alive(crew[i]) then table.insert(people, crew[i]) end end
    local boss = if crew[1] ~= nil and alive(crew[1]) then crew[1] else nil
    if boss ~= nil then
        local at = if #people == 0 then 1 else nil -- nobody left to drive him
        for k, f in ipairs(free) do if at == nil and f[2] == 0 then at = k end end
        if at ~= nil and free[at] ~= nil then boss.place = table.remove(free, at) else table.insert(people, boss) end
    end
    for _, m in ipairs(people) do m.place = table.remove(free, 1) end
end

-- МОЙ ТАЙНИК, в приложении. u: head, row, pair, foot, money, day, sell (nil: не сейчас)
function R.page(u, Phone, c)
    u.head("МОЙ ТАЙНИК")
    local y, any = 92, false
    for _, key in ipairs(R.HELD) do
        local n = R.held[key]
        if n ~= nil then
            any = true
            u.pair(y, n .. " x " .. R.name(key), u.money(n * R.price(key, u.day)), c.white)
            y += 23
        end
    end
    if not any then
        for _, line in ipairs(Phone.wrap("Ничего при тебе. Ограби тайник: платят за то, что продал, а не за то, что пришёл. Что положил — лежит в твоих безопасных домах.", 326, 20)) do
            Phone.text(16, y, line, c.dim, 20)
            y += 21
        end
    end
    Phone.rect(12, y + 5, 336, 1.5, c.line)
    u.pair(y + 10, "ЦЕННОСТЬ СЕГОДНЯ", u.money(R.worth(R.held, u.day)), c.hot)
    u.pair(y + 33, "ЦЕНЫ", "НОВЫЕ КАЖДЫЙ ДЕНЬ")
    y += 66
    if any and u.sell ~= nil then
        u.row(y, 32, "НАЙТИ ПОКУПАТЕЛЯ", ">", u.sell)
        y += 40
    end
    y += 6
    Phone.text(16, y, "ЦЕНА ЗА ШТУКУ", c.dim, 18)
    y += 20
    for i, key in ipairs(R.ORDER) do
        local x = if i % 2 == 1 then 16 else 186
        Phone.text(x, y, R.name(key), c.ink, 18)
        Phone.text(x + 158, y, u.money(R.price(key, u.day)), c.white, 18, "right")
        if i % 2 == 0 then y += 20 end
    end
    u.foot("ENTER / BACKSPACE")
end
return R
