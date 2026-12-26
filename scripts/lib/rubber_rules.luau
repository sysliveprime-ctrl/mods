-- rubber-bullets/lib/rubber_rules.luau
-- Чистые правила резиновых пуль: очки шока, пороги, таймеры. Нативов нет.

local Rules = {}

Rules.DEFAULT_CONFIG = {
    -- Названия стволов в магазине. label — текстовая метка игры, которой задаётся text. Свою метку
    -- завести нельзя, поэтому это метка записи-донора ствола (пистолет: 7F0243FE = 2130854910);
    -- плагин rubber_items 0.123 ставит её названием нашего предмета. См. docs/knowledge/shop-and-weapon.md.
    shop_names = {
        { label = 2130854910, text = "Travmat" },
        -- Дробовик: метка донора E33BF980 = 3812358528 (плагин 0.125).
        { label = 3812358528, text = "Travmat-12" },
    },
    -- Резиновые патроны самой игры: несмертельным ствол делает патрон с типом урона 5. Купить их
    -- нельзя: пока ствол у игрока, скрипт берёт их из обычных патронов того же ствола (usual), один к одному,
    -- и заряжает ими ствол в руках; множитель урона 0.1. Перевод - только когда резиновые кончились: у игры
    -- предел 100 патронов на тип, и доливка из обычных на каждом выстреле держала счётчик на 100
    -- (владелец 22.12.2026: «бесконечная обойма»). below и refill - запасное пополнение, если перевод не удался.
    -- Пистолет: .38 резина C2A7045A. Дробовик: 3DF292D0 из шаблона 73C0E6BD (плагин 0.125).
    rubber_ammo = {
        { weapon = 3852363428, ammo = 3265725530, usual = 1950175060, below = 16, refill = 48, name = "пистолет" },
        { weapon = 675796909, ammo = 1039307472, usual = 2416459067, below = 8, refill = 24, name = "дробовик" },
    },
    threshold = 100,
    threshold_armored = 160,
    -- Бронированные (решение владельца 22.12.2026: «для бронированных, например, спецназа нужно больше выстрелов»).
    -- Попадание прибавляет armor_points класса с множителем зоны, на armor_threshold пед падает; здоровье по дороге
    -- не снижается. Счёт обнуляется, если в педа не попадали armor_reset_s секунд.
    armor_threshold = 100,
    armor_reset_s = 30,
    zone_head = 2.0,
    zone_body = 1.0,
    zone_limb = 0.6,
    vehicle_factor = 0.5,
    idle_reset_s = 5,
    -- Вместе с продлением от новых попаданий пед корчится не дольше этого.
    max_stun_s = 60,
    -- Урон как от удара кулаком (решение владельца 21.12.2026: «как после кулака»). Кулак в игре снимает
    -- около 35 из 150, нокаут игры — здоровье 10, пед лежит 3-4 с и встаёт (docs/knowledge/nonlethal.md).
    -- Вместо нокаута резина валит педа корчиться от боли на 25-60 с (решение владельца 22.12.2026).
    -- Попадание снимает hit_damage класса с множителем зоны; если здоровья остаётся не больше ko_at_health —
    -- нокаут игры. В нокауте и после него у педа не меньше after_ko_health: не 10, как после кулака, чтобы
    -- следующая резиновая пуля не убила (пуля в голову убила педа со здоровьем 10, 21.12.2026).
    ko_at_health = 40,
    after_ko_health = 40,
    hold_every_s = 2.0,
    -- Урон игрока по педу не ослабляется (множителя для него в игре не нашлось): вместо этого педу
    -- на время резины даётся запас здоровья ped_buffer, см. Game.buffer_ped.
    player_damage_mult = 1.0,
    -- Запас 5000 не хватил: отдельные попадания снимают около 5040 разом (в логе 5110 -> 0 и 5050 -> 10),
    -- похоже на множитель за голову. Запас взят с большим избытком.
    ped_buffer = 100000,
    -- Скрипт не даёт педам запас здоровья и не меняет им ранения: несмертельным пистолет делает
    -- резиновый патрон самой игры. Скрипт только оглушает после попаданий и убивает за целую обойму.
    observe_only = true,
    -- Урон одного попадания, когда пед неуязвим и здоровье не падает (пистолет в игре снимал 20-40).
    nominal_hit = 40,
    -- Пауза между попаданиями, после которой счёт начинается заново. В неё должны уложиться
    -- перезарядка и прицеливание в упавшего: порог смерти больше одной обоймы.
    burst_gap_s = 6.0,
    -- Порог попаданий в одного педа убивает его напрямую: резиновый патрон игры сам не убивает.
    clip_kills = true,
    -- Попадание игрока резиной не уменьшает здоровье педа: скрипт сразу возвращает прежнее.
    -- В игре 21.12.2026 резиновая пуля в голову убила педа, лежавшего со здоровьем 10.
    keep_health = true,
    -- Сколько попаданий подряд в одного педа убивает (решение владельца: 8 - мало, пусть будет 30).
    -- nil - размер обоймы ствола.
    kill_hits = 30,
    weapons = {
        { id = "WEAPON_VISE_RUBBER_PISTOL", template = 908866430, class = "pistol", name = "Пистолет (резина)" },
        { id = "WEAPON_VISE_RUBBER_RIFLE", template = 697126448, class = "rifle", name = "Винтовка (резина)" },
        { id = "WEAPON_VISE_RUBBER_SHOTGUN", template = 2764380846, class = "shotgun", name = "Дробовик (резина)" },
    },
    scan_count = 8,
    sweep = { phases = 7 },
    scan = { radius = 50.0, grid = 7, keep_s = 1.0 },
    shotgun_pellets = 8,
    shotgun_full_blast_damage = 0, -- измерить в Задаче 1
    -- Зона попадания берётся из костей модели (Game.zone_for); таблиц индексов костей нет.
    classes = {
        -- hit_damage: сколько здоровья снимает попадание в корпус. stun_s ± stun_spread: сколько секунд
        -- пед корчится от боли, потом скрипт поднимает его.
        pistol = { points = 35, stun_s = 42.5, stun_spread = 17.5, hit_damage = 30, armor_points = 12.5 },
        rifle = { points = 60, stun_s = 42.5, stun_spread = 17.5, hit_damage = 45, armor_points = 20 },
        -- armor_points: в корпус бронированному нужно 8 пуль пистолета, 5 винтовки, 3 выстрела дробовика.
        -- one_shot: оглушает первое же попадание (решение владельца 21.12.2026: дробовик вырубает с 1 выстрела).
        shotgun = { points = 25, stun_s = 42.5, stun_spread = 17.5, hit_damage = 150, one_shot = true, armor_points = 34 },
    },
    -- Аварийная клавиша: поднять игрока силой (снять нокаут, позу и задачи). 21.12.2026 игрок
    -- трижды оставался лежать обездвиженным под прицелом полиции на несколько минут.
    -- Полицией мод не управляет (решение владельца 21.12.2026): шокеры и арест ведёт сама игра.
    rescue_key = "F9",
    -- sweep = false: перебор машин вокруг выключен. Первый же вызов GET_CLOSEST_VEHICLE в игре (20.12.2026)
    -- упал внутри натива (чтение по нулевому указателю) и уронил игру. Защищается только машина под прицелом.
    vehicles = { sweep = false, radius = 60.0, grid = 7, max_count = 8, keep_s = 1.0, forget_s = 2.0 },
    objects = { forget_s = 5.0 },
}

-- Класс резинового ствола по хэшу оружия в руках. joaat — функция хэширования имён VISE.
function Rules.rubber_class(cfg, weapon_hash, joaat)
    if type(weapon_hash) ~= "number" or type(joaat) ~= "function" then return nil end
    for _, w in ipairs(cfg.weapons or {}) do
        local id = joaat(w.id)
        if type(id) == "number" and id % 4294967296 == weapon_hash then return w.class end
    end
    return nil
end

-- Сколько обычных патронов переложить в резиновые: have - резиновых сейчас, usual - обычных, cap - сколько
-- резиновых помещается (nil - предел не встречался). Только когда резиновые кончились: иначе счётчик после
-- каждого выстрела снова полный (бесконечная обойма), см. docs/knowledge/nonlethal.md.
function Rules.ammo_to_move(have, usual, cap)
    if type(have) ~= "number" or type(usual) ~= "number" or have ~= 0 then return 0 end
    return math.max(0, math.min(usual, (cap or math.huge) - have))
end

-- Серия попаданий игрока по одному педу.
function Rules.new_burst()
    return { hits = 0, raw = 0.0, last_s = -1000.0, weapon = nil }
end

-- Считает попадание в серию. Смена ствола или пауза длиннее gap_s серию обнуляют.
function Rules.burst_step(rec, weapon_hash, raw, now_s, gap_s)
    if rec.weapon ~= weapon_hash or now_s - rec.last_s > gap_s then
        rec.hits = 0
        rec.raw = 0.0
    end
    rec.weapon = weapon_hash
    rec.last_s = now_s
    rec.hits += 1
    rec.raw += raw
    return rec.hits, rec.raw
end

function Rules.class_for(is_pistol, is_rifle, is_shotgun)
    if is_pistol then return "pistol" end
    if is_rifle then return "rifle" end
    if is_shotgun then return "shotgun" end
    return nil
end

function Rules.pellets(cfg, class, raw_damage, full_blast_damage)
    if class ~= "shotgun" then return 1 end
    if full_blast_damage == nil or full_blast_damage <= 0 then return 1 end
    local n = math.floor((raw_damage / full_blast_damage) * cfg.shotgun_pellets + 0.5)
    if n < 1 then return 1 end
    if n > cfg.shotgun_pellets then return cfg.shotgun_pellets end
    return n
end

function Rules.zone_multiplier(cfg, zone)
    if zone == "head" then return cfg.zone_head end
    if zone == "limb" then return cfg.zone_limb end
    return cfg.zone_body
end

function Rules.shock_points(cfg, class, pellets, zone, in_vehicle)
    local c = cfg.classes[class]
    if c == nil then return 0.0 end
    local pts = c.points * pellets * Rules.zone_multiplier(cfg, zone)
    if in_vehicle then pts = pts * cfg.vehicle_factor end
    return pts
end

-- Сколько здоровья снимает попадание: урон класса, зона, машина; по педу с бронёй — в
-- threshold / threshold_armored раз меньше. nil — у класса урон не задан.
function Rules.hit_damage(cfg, class, zone, armored, in_vehicle)
    local c = cfg.classes[class]
    if c == nil or c.hit_damage == nil then return nil end
    local d = c.hit_damage * Rules.zone_multiplier(cfg, zone)
    if in_vehicle then d = d * cfg.vehicle_factor end
    if armored then d = d * cfg.threshold / cfg.threshold_armored end
    return math.floor(d + 0.5)
end

function Rules.new_state()
    return { peds = {} }
end

-- health_left: сколько здоровья останется после попадания (по урону Rules.hit_damage). Если задано,
-- нокаут решает оно (не больше cfg.ko_at_health), иначе очки шока.
-- Сколько набрал бронированный пед до падения; nil - по нему давно не попадали. Счёт хранится отдельно от
-- state.peds: пед за укрытием пропадает из снимка и забывается, а набранное должно остаться.
function Rules.armor_sum(state, cfg, ped_key, now_s)
    local a = state.armor ~= nil and state.armor[ped_key] or nil
    if a == nil or now_s - a.at > cfg.armor_reset_s then return nil end
    return a.sum
end

function Rules.register_hit(state, cfg, ped_key, class, pellets, zone, armored, in_vehicle, now_s, health_left)
    local c = cfg.classes[class]
    if c == nil then return "none" end

    local rec = state.peds[ped_key]
    if rec == nil then
        rec = { shock = 0.0, until_s = 0.0, stun_s = 0.0, started_s = 0.0, last_hit_s = -1000.0 }
        state.peds[ped_key] = rec
    end

    if rec.until_s > now_s then
        rec.until_s = math.min(now_s + rec.stun_s, rec.started_s + cfg.max_stun_s)
        rec.last_hit_s = now_s
        return "extend"
    end

    if now_s - rec.last_hit_s > cfg.idle_reset_s then
        rec.shock = 0.0
    end
    rec.last_hit_s = now_s
    rec.shock = rec.shock + Rules.shock_points(cfg, class, pellets, zone, in_vehicle)

    local need = if armored then cfg.threshold_armored else cfg.threshold
    local down = rec.shock >= need
    if health_left ~= nil then down = health_left <= (cfg.ko_at_health or 0) end
    down = down or c.one_shot == true
    if armored and c.armor_points ~= nil then
        local pts = c.armor_points * Rules.zone_multiplier(cfg, zone)
        if in_vehicle then pts *= cfg.vehicle_factor end
        state.armor = state.armor or {}
        state.armor[ped_key] = { sum = (Rules.armor_sum(state, cfg, ped_key, now_s) or 0.0) + pts, at = now_s }
        down = state.armor[ped_key].sum >= cfg.armor_threshold
    end
    if down then
        if state.armor ~= nil and state.armor[ped_key] ~= nil then state.armor[ped_key].sum = 0.0 end
        rec.shock = 0.0
        rec.stun_s = c.stun_s
        if c.stun_spread ~= nil then
            rec.stun_s += c.stun_spread * (2 * (cfg.random or math.random)() - 1)
        end
        rec.started_s = now_s
        rec.until_s = now_s + rec.stun_s
        return "stun"
    end
    return "none"
end

function Rules.is_stunned(state, ped_key, now_s)
    local rec = state.peds[ped_key]
    return rec ~= nil and rec.until_s > now_s
end

-- Сколько секунд оглушения осталось. Ноль, если пед не оглушён.
function Rules.remaining(state, ped_key, now_s)
    local rec = state.peds[ped_key]
    if rec == nil then return 0.0 end
    local left = rec.until_s - now_s
    if left <= 0.0 then return 0.0 end
    return left
end

function Rules.expired(state, now_s)
    local out = {}
    for key, rec in pairs(state.peds) do
        if rec.until_s > 0.0 and rec.until_s <= now_s then
            rec.until_s = 0.0
            table.insert(out, key)
        end
    end
    return out
end

function Rules.forget(state, ped_key)
    state.peds[ped_key] = nil
end

return Rules
