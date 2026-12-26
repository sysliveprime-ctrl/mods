-- rubber-bullets/rubber_bullets.luau
-- Резиновые пули: три отдельных ствола с резиной, которые продаются у всех вендоров.
-- Резина работает, только пока такой ствол в руках.
-- Экран: vise.ui.on_hud + vise.ui.draw_text(x, y, текст, r, g, b, a) и draw_rect, координаты в пикселях.
-- Оглушение педа — задача «сидеть» TASK::TASK_COWER и уклад TASK::TASK_KNOCKED_OUT
-- (см. lib/rubber_game.luau и lib/rubber_brain.luau).

local Rules = require("rubber_rules")
local Brain = require("rubber_brain")
local Game = require("rubber_game")
local Guard = require("rubber_guard")
local Shop = require("rubber_shop")
local Sweep = require("rubber_sweep")

vise.log("rubber: скрипт загружен")

local cfg = {}
for k, v in pairs(Rules.DEFAULT_CONFIG) do cfg[k] = v end

local brain = Brain.new(cfg)
local guard = Guard.new(cfg)
local shop_state = Shop.new(cfg)
local sweep = Sweep.new()
local now_s = 0.0
local report_s = 0.0
local tick_errors = 0
local bones_logged = false
local rubber_now = false
local clip_of = {}
local clip_warned = false
local sweep_phase = 0
local log_budget = 0
-- buffered: педы с запасом здоровья (хэндл -> прежние потолок и здоровье). hit_log_left: сколько строк
-- о попаданиях ещё писать в лог.
local buffered = {}
local modifier_reset = false
local buffer_warned = false
local killable_health = {}
local real_health = {}
local report_left = 3
local watch_until = {}
local ko_health = {}
local player_rescued = false
local player_state_seen = nil
local probe_at_s = nil
local player_state_log_left = 150
local player_state_pending = false
local player_state_ped = nil
local clip_kill_check = {}
local stripped = {}
local stripped_count = 0
local watch_state = {}
local watch_log_left = 400
local weapon_mod_at = -100
local ammo_switch_left = {}
local ammo_move_failed = {}
local ammo_cap = {}
local ammo_empty = {}
local weapon_mod_line = ""
local death_logged = {}
local hit_log_left = 400
local diag_health = {}
local diag_player_health = nil
local LOG_PER_TICK = 16
-- Названия в магазине: каким меткам текст уже задан и сколько было попыток.
local NAME_TRIES = 6
local name_set = {}
local name_tries = {}

-- Лог VISE пишет не больше 16 строк от скрипта за тик: лишние строки отбрасываются.
local function log_line(text)
    if log_budget <= 0 then return end
    log_budget -= 1
    vise.log(text)
end

pcall(function()
    vise.ui.on_hud(function()
        if rubber_now then
            local x, y = 24, 24
            vise.ui.draw_rect(x, y, 150, 34, 0.06, 0.07, 0.11, 0.84, 8.0)
            vise.ui.draw_rect(x, y, 4, 34, 0.28, 0.94, 0.92, 0.96, 2.0)
            vise.ui.draw_text(x + 14, y + 8, "РЕЗИНА", 0.28, 0.94, 0.92, 1.0)
        end
    end)
end)

local function apply_guard(a)
    if a.kind == "protect_vehicle" then
        Game.protect_vehicle(a.vehicle)
    elseif a.kind == "restore_vehicle" then
        if Game.exists(a.vehicle) then
            Game.restore_vehicle(a.vehicle)
        end
    elseif a.kind == "protect_object" then
        Game.set_can_be_damaged(a.object, false)
    elseif a.kind == "restore_object" then
        if Game.exists(a.object) then
            Game.set_can_be_damaged(a.object, true)
        end
    end
end

local function tick(dt)
    now_s += dt
    log_budget = LOG_PER_TICK
    sweep_phase = (sweep_phase % cfg.sweep.phases) + 1

    local _, shop_lines = Shop.step(shop_state, vise, vise.joaat, now_s)
    for _, line in ipairs(shop_lines) do
        log_line("rubber: " .. line)
    end

    local player = Game.player_ped()
    if player == nil then
        -- Игрок недоступен (загрузка, сцена): защиту машин и объектов снимаем, найденное забываем.
        for _, a in ipairs(Guard.step(guard, now_s, false, nil, nil)) do
            apply_guard(a)
        end
        Sweep.clear(sweep, "vehicles")
        Sweep.clear(sweep, "peds")
        return
    end

    -- Один раз после загрузки скрипта: если прошлая версия оставила игрока в нокауте, поднимаем его.
    if not player_rescued then
        player_rescued = true
        local lying = Game.is_lying(player)
        local before = Game.ped_state_report(player)
        -- Лежащего игрока поднимаем силой; стоящему только снимаем нокаут игры, если он остался.
        -- Полный опрос состояния пишется до и через 1,5 с после (диагностика 21.12.2026).
        local yes, nums = Game.state_probe(player)
        log_line("rubber: опрос игрока до: " .. yes)
        log_line("rubber: опрос игрока до: " .. nums)
        -- Обездвиженного пешком игрока (игра отвечает "стоит, не регдолл", а он лежит под прицелом
        -- полиции) подъём силой поднимает - проверено в игре 21.12.2026. Сам скрипт так не поднимает:
        -- это может быть арест самой игры. Для такого случая есть клавиша cfg.rescue_key.
        local frozen = Game.is_static(player) and not Game.in_vehicle(player)
        if frozen then log_line("rubber: игрок обездвижен; поднять - клавиша " .. tostring(cfg.rescue_key)) end
        if lying then
            log_line(string.format("rubber: игрок поднят силой при загрузке (лежит %s, обездвижен %s): %s",
                tostring(lying), tostring(frozen), tostring(Game.force_up(player))))
        else
            Game.recover(player, nil)
        end
        probe_at_s = now_s + 4.0
        log_line(string.format("rubber: игрок при загрузке: лежит %s; до: %s; после: %s",
            tostring(lying), before, Game.ped_state_report(player)))
    end

    -- Аварийная клавиша: поднять игрока силой.
    if type(cfg.rescue_key) == "string" and vise.input.just_pressed(cfg.rescue_key) then
        local yes = Game.state_probe(player)
        log_line(string.format("rubber: клавиша %s: игрок поднят силой %s; до этого: %s",
            cfg.rescue_key, tostring(Game.force_up(player)), yes))
        probe_at_s = now_s + 4.0
    end

    if probe_at_s ~= nil and now_s >= probe_at_s then
        probe_at_s = nil
        local yes, nums = Game.state_probe(player)
        log_line("rubber: опрос игрока после: " .. yes)
        log_line("rubber: опрос игрока после: " .. nums)
    end

    -- Наблюдение: каждая смена состояния игрока, как его описывает сама игра.
    if player_state_log_left > 0 then
        local st = Game.player_state_report(player, Game.player_index())
        if st ~= player_state_seen then
            player_state_seen = st
            player_state_log_left -= 1
            log_line("rubber: состояние игрока: " .. st)
            player_state_pending = true
        end
    end

    local weapon = Game.current_weapon(player)
    local class = Rules.rubber_class(cfg, weapon, vise.joaat)
    rubber_now = class ~= nil
    local clip = nil
    if rubber_now and weapon ~= nil then
        clip = clip_of[weapon]
        if clip == nil then
            local c = Game.max_ammo_in_clip(player, weapon)
            if c ~= nil and c > 0 then
                clip_of[weapon] = c
                clip = c
            elseif not clip_warned then
                clip_warned = true
                log_line("rubber: размер обоймы не прочитан, убийство обоймой пока недоступно")
            end
        end
    end

    -- Прошлая версия скрипта ослабляла исходящий урон игрока; возвращаем его один раз после загрузки.
    if not modifier_reset then
        modifier_reset = true
        Game.set_ped_outgoing_damage(player, 1.0)
    end

    -- Резиновый пистолет: множитель урона этого оружия у игрока (раз в 5 с, игра может его сбросить)
    -- и ответ игры, считает ли она ствол несмертельным (в лог при изменении).
    if now_s - weapon_mod_at >= 5 then
        weapon_mod_at = now_s
        -- Названия в магазине: свой текст для текстовых меток игры (cfg.shop_names). Текст держит VISE,
        -- пока игра запущена; задаём один раз, при отказе пробуем до NAME_TRIES раз (метки могут быть
        -- ещё не загружены).
        for _, n in ipairs(cfg.shop_names or {}) do
            local tries = name_tries[n.label] or 0
            if not name_set[n.label] and tries < NAME_TRIES then
                name_tries[n.label] = tries + 1
                if Game.set_text_label(n.label, n.text) == true then
                    name_set[n.label] = true
                    log_line(string.format("rubber: название в магазине: метка %08X = %s", n.label, n.text))
                elseif tries + 1 == NAME_TRIES then
                    log_line(string.format("rubber: название в магазине: метка %08X не принята", n.label))
                end
            end
        end
        -- Наши стволы (cfg.rubber_ammo): множитель урона, запас резиновых патронов игры и переключение
        -- на них ствола в руках. Строка в журнал - при изменении.
        local parts = {}
        for _, r in ipairs(cfg.rubber_ammo or {}) do
            local ok = Game.set_weapon_damage(player, r.weapon, 0.1)
            local nl = Game.weapon_non_lethal(r.weapon)
            local at = Game.ammo_state(player, r.weapon)
            if type(at) == "number" and at ~= 0 then
                -- Ствол у игрока есть. Запас резиновых патронов - отдельный, пополняем из обычных
                -- того же ствола, затем переключаем ствол на них, если он заряжен боевыми.
                local have = Game.ammo_by_type(player, r.ammo)
                local move = Rules.ammo_to_move(have, Game.ammo_by_type(player, r.usual), ammo_cap[r.weapon])
                if move > 0 and (ammo_move_failed[r.weapon] or 0) < 3 then
                    local moved, taken = Game.move_ammo(player, r.usual, r.ammo, move)
                    ammo_move_failed[r.weapon] = if taken then 0 else (ammo_move_failed[r.weapon] or 0) + 1
                    -- Поместилось не всё: больше этого числа резиновых игра не даёт.
                    if taken and moved < move then ammo_cap[r.weapon] = have + moved end
                    log_line(string.format("rubber: резиновые патроны (%s): было %d, взято из обычных %d из %d, стало %s, обычных осталось %s",
                        r.name, have, moved, move, tostring(Game.ammo_by_type(player, r.ammo)),
                        tostring(Game.ammo_by_type(player, r.usual))))
                end
                -- Обычные снять не удалось три раза: ствол не должен остаться пустым, пополняем как раньше.
                if move > 0 and have < r.below and (ammo_move_failed[r.weapon] or 0) >= 3 then
                    Game.set_ammo_by_type(player, r.ammo, r.refill)
                    log_line("rubber: резиновые патроны (" .. r.name .. "): запасное пополнение, стало "
                        .. tostring(Game.ammo_by_type(player, r.ammo)))
                end
                if have == 0 and move == 0 then
                    if not ammo_empty[r.weapon] then
                        ammo_empty[r.weapon] = true
                        log_line("rubber: патроны кончились (" .. r.name .. "): нет ни резиновых, ни обычных")
                    end
                else
                    ammo_empty[r.weapon] = nil
                end
                -- Переключаем, только когда ствол в руках: тогда текущий патрон можно прочитать.
                if weapon == r.weapon then
                    local cur = Game.current_ammo_type(player)
                    local left = ammo_switch_left[r.weapon] or 12
                    if cur ~= r.ammo and left > 0 then
                        ammo_switch_left[r.weapon] = left - 1
                        local sw = Game.set_weapon_ammo_type(player, r.weapon, r.ammo)
                        local after = Game.current_ammo_type(player)
                        log_line("rubber: переключение на резиновые (" .. r.name .. "): вызов " .. tostring(sw)
                            .. ", заряжен был " .. tostring(cur) .. ", стал " .. tostring(after))
                        cur = after
                    end
                    if cur == r.ammo then ammo_switch_left[r.weapon] = 12 end
                    at = cur
                end
            end
            table.insert(parts, r.name .. ": множитель урона " .. tostring(ok) .. ", несмертельный по мнению игры "
                .. tostring(nl) .. ", тип " .. tostring(at))
        end
        local line = "rubber: стволы: " .. table.concat(parts, "; ")
        if line ~= weapon_mod_line then
            weapon_mod_line = line
            log_line(line)
        end
    end

    local wanted = Game.wanted_level(player)
    local known = Brain.stunned_keys(brain, now_s)

    -- Перебор: за тик обходится доля точек сетки, найденное копится в sweep.
    local target = nil
    if rubber_now then
        target = Game.target_any(Game.player_index())
        if cfg.vehicles.sweep then
            for _, h in ipairs(Game.sweep_vehicles(player, cfg.vehicles.radius, cfg.vehicles.grid,
                sweep_phase, cfg.sweep.phases, cfg.vehicles.max_count)) do
                Sweep.touch(sweep, "vehicles", h, now_s, false)
            end
        end
        if target ~= nil and Game.is_vehicle(target) then
            Sweep.touch(sweep, "vehicles", target, now_s, true)
        end
    else
        Sweep.clear(sweep, "vehicles")
    end
    if rubber_now or #known > 0 then
        for _, h in ipairs(Game.sweep_peds(player, cfg.scan.radius, cfg.scan.grid,
            sweep_phase, cfg.sweep.phases, cfg.scan_count)) do
            Sweep.touch(sweep, "peds", h, now_s, false)
        end
    else
        Sweep.clear(sweep, "peds")
    end

    -- Пед под прицелом (захват или свободный прицел) попадает в снимок раньше выстрела.
    if target ~= nil and target ~= player and Game.is_ped(target) then
        Sweep.touch(sweep, "peds", target, now_s, true)
    end
    local ped_handles = Sweep.list(sweep, "peds", now_s, cfg.scan.keep_s, cfg.scan_count)
    local peds = Game.snapshot_peds(player, ped_handles, rubber_now, known)

    -- Машины, в которых сидят педы из снимка, тоже защищаются.
    if rubber_now then
        for _, p in ipairs(peds) do
            if p.in_vehicle == true then
                local v = Game.vehicle_of_ped(p.key)
                if v ~= nil then Sweep.touch(sweep, "vehicles", v, now_s, false) end
            end
        end
    end

    local vehicles = nil
    if rubber_now then
        vehicles = Sweep.list(sweep, "vehicles", now_s, cfg.vehicles.keep_s, cfg.vehicles.max_count)
    end
    local target_object = nil
    if target ~= nil and Game.is_object(target) then
        target_object = target
    end
    for _, a in ipairs(Guard.step(guard, now_s, rubber_now, vehicles, target_object)) do
        apply_guard(a)
    end

    local player_health = Game.health(player)
    -- Вторая строка к смене состояния: когда и с каким игроком это было (смена персонажа, возрождение,
    -- арест). Здоровье и розыск берём уже прочитанные в этом тике. Полицией мод не управляет:
    -- оценка угрозы только читается, по ней видно, шокеры у полиции или огнестрел.
    if player_state_pending then
        player_state_pending = false
        -- Сам идентификатор в журнал не пишется: его строка обрывает запись. Пишем только, сменился ли он.
        local changed = player_state_ped ~= nil and player_state_ped ~= player
        player_state_ped = player
        log_line(string.format("rubber: игрок в этот момент: %d с, персонаж сменился %s, здоровье %s, розыск %s, в руках %s, угроза %s",
            math.floor(now_s), tostring(changed), tostring(player_health), tostring(wanted), tostring(weapon),
            tostring(Game.threat_state(player))))
    end
    if not bones_logged then
        local models = Game.bones_known()
        if models > 0 then
            bones_logged = true
            log_line("rubber: кости прочитаны, моделей " .. tostring(models))
        end
    end

    if now_s - report_s >= 10.0 then
        report_s = now_s
        local armored = 0
        for _, p in ipairs(peds) do
            if (p.armour or 0) > 0 then armored += 1 end
        end
        log_line(string.format("rubber: педов в кадре %d, с бронёй %d, оружие %s, класс %s, розыск %d",
            #peds, armored, tostring(weapon), tostring(class), wanted))
        if rubber_now and weapon ~= nil then
            -- временная диагностика: обойма и запас патронов нашего ствола и Nipper (2700727975) для сравнения
            local t, n = Game.ammo_state(player, weapon)
            local nt, nn = Game.ammo_state(player, 2700727975)
            log_line(string.format("rubber: патроны: обойма %s, тип %s, запас %s; Nipper: обойма %s, тип %s, запас %s",
                tostring(Game.max_ammo_in_clip(player, weapon)), tostring(t), tostring(n),
                tostring(Game.max_ammo_in_clip(player, 2700727975)), tostring(nt), tostring(nn)))
        end
    end

    -- Неуязвимый пед здоровья не теряет. Если игра отметила, что урон ему нанёс игрок, а здоровье
    -- не упало, попадание засчитывается с условным уроном nominal_hit.
    if rubber_now then
        local seen_real = {}
        local stunned_set = {}
        for _, k in ipairs(known) do stunned_set[k] = true end
        for _, p in ipairs(peds) do
            seen_real[p.key] = true
            local prev = real_health[p.key]
            real_health[p.key] = p.health
            local rec = buffered[p.key]
            if rec ~= nil and not p.dead and prev ~= nil and p.health < cfg.ped_buffer / 2 then
                -- Игра сама сбросила здоровье педа с запасом (ставит 10): возвращаем запас и считаем
                -- это обычным попаданием резины.
                local fatal, writhe = Game.injury_state(p.key)
                local back = rec.health + cfg.ped_buffer
                Game.set_health(p.key, back)
                if hit_log_left > 0 then
                    hit_log_left -= 1
                    log_line(string.format("rubber: игра сбросила здоровье педа %d -> %d, возвращено %d; смертельно ранен %s, корчится %s",
                        prev, p.health, back, tostring(fatal), tostring(writhe)))
                end
                real_health[p.key] = back
                diag_health[p.key] = nil
                if stunned_set[p.key] then
                    -- Пед уже оглушён: сброс здоровья - часть его состояния, новым попаданием не считается.
                    p.health = back
                    p.hit_by_player = false
                else
                    p.health = math.max(prev, back) - cfg.nominal_hit
                    p.hit_by_player = true
                end
            elseif rec ~= nil and p.dead and prev ~= nil and not death_logged[p.key] then
                death_logged[p.key] = true
                if hit_log_left > 0 then
                    hit_log_left -= 1
                    log_line(string.format("rubber: пед с запасом погиб, здоровье %d -> %d", prev, p.health))
                end
            elseif rec ~= nil and p.hit_by_player == true and not p.dead
                and prev ~= nil and p.health >= prev then
                p.health = prev - cfg.nominal_hit
                if hit_log_left > 0 then
                    hit_log_left -= 1
                    log_line(string.format("rubber: попадание по признаку урона, здоровье %d не изменилось, зона %s",
                        prev, tostring(p.zone)))
                end
            end
        end
        for k in pairs(real_health) do
            if not seen_real[k] then real_health[k] = nil end
        end
    end

    -- Временная диагностика урона: каждое падение здоровья педа из снимка и игрока, не больше 60 строк.
    if rubber_now then
        local seen_now = {}
        for _, p in ipairs(peds) do
            seen_now[p.key] = true
            local prev = diag_health[p.key]
            if prev ~= nil and p.health < prev and hit_log_left > 0 then
                hit_log_left -= 1
                log_line(string.format("rubber: урон по педу: %d -> %d, зона %s, кость %s, от игрока %s, мёртв %s",
                    prev, p.health, tostring(p.zone), tostring(p.bone), tostring(p.hit_by_player), tostring(p.dead)))
            end
            diag_health[p.key] = p.health
            -- Наблюдение за педом после попадания игрока: 40 секунд пишем каждую смену состояния.
            if prev ~= nil and p.health < prev and p.hit_by_player then
                watch_until[p.key] = now_s + 40
            end
            local till = watch_until[p.key]
            if till ~= nil then
                if now_s > till then
                    watch_until[p.key] = nil
                    watch_state[p.key] = nil
                else
                    local st = Game.ped_state_report(p.key)
                    if st ~= watch_state[p.key] and watch_log_left > 0 then
                        watch_log_left -= 1
                        watch_state[p.key] = st
                        log_line(string.format("rubber: состояние педа (здоровье %d): %s", p.health, st))
                    end
                end
            end
        end
        for k in pairs(diag_health) do
            if not seen_now[k] then diag_health[k] = nil end
        end
        if diag_player_health ~= nil and player_health ~= nil and player_health < diag_player_health and hit_log_left > 0 then
            hit_log_left -= 1
            log_line(string.format("rubber: урон по игроку: %d -> %d, розыск %d",
                diag_player_health, player_health, wanted))
        end
        diag_player_health = player_health
    end

    local ctx = {
        now_s = now_s,
        rubber = rubber_now,
        class = class,
        weapon_hash = weapon,
        clip = clip,
        player_key = player,
        peds = peds,
    }

    -- Проверка смерти от обоймы: если обнуление здоровья не убило, наносим урон боевым патроном .38.
    for ped_key, at in pairs(clip_kill_check) do
        if now_s >= at then
            clip_kill_check[ped_key] = nil
            if Game.exists(ped_key) then
                local dead = Game.is_dead(ped_key)
                if not dead then
                    Game.apply_damage(ped_key, 1000, player, 2700727975)
                end
                log_line(string.format("rubber: обойма, проверка: погиб от обнуления здоровья %s; %s",
                    tostring(dead), Game.ped_state_report(ped_key)))
            end
        end
    end

    -- Наблюдение: с каждого педа один раз снимается запас здоровья от прошлых версий скрипта.
    if cfg.observe_only then
        for _, p in ipairs(peds) do
            if not stripped[p.key] then
                stripped[p.key] = true
                if Game.strip_buffer(p.key, cfg.ped_buffer) then
                    stripped_count += 1
                    diag_health[p.key] = nil
                    real_health[p.key] = nil
                    log_line("rubber: с педа снят старый запас здоровья, всего снято " .. tostring(stripped_count))
                end
            end
        end
    end

    -- Включены оглушение (knockout, cower, wake), здоровье оглушённого (restore_health)
    -- и смерть от целой обоймы (kill_force). Запас здоровья и накопленный урон выключены.
    local hands_off = {
        protect = true, unprotect = true,
        clear_blood = true, apply_damage = true,
    }
    local actions = Brain.step(brain, ctx)
    for _, a in ipairs(actions) do
        if cfg.observe_only and hands_off[a.kind] and not (a.kind == "clear_blood" and a.ped == player) then
            -- наблюдение: педов не трогаем
        elseif a.kind == "protect" then
            -- Запас здоровья: пуля не убивает, попадание видно по падению здоровья.
            if buffered[a.ped] == nil then
                local before = nil
                if report_left > 0 then before = Game.health_report(a.ped) end
                local rec = Game.buffer_ped(a.ped, cfg.ped_buffer)
                buffered[a.ped] = rec
                if before ~= nil then
                    report_left -= 1
                    log_line("rubber: запас: до - " .. before)
                    log_line("rubber: запас: после - " .. Game.health_report(a.ped))
                end
                if rec == nil and not buffer_warned then
                    buffer_warned = true
                    log_line("rubber: запас здоровья педу не выдан, натив не ответил")
                end
            end
        elseif a.kind == "unprotect" then
            local rec = buffered[a.ped]
            buffered[a.ped] = nil
            if rec ~= nil then
                Game.unbuffer_ped(a.ped, rec)
                killable_health[a.ped] = rec.health
            end
        elseif a.kind == "restore_health" then
            Game.set_health(a.ped, a.health)
        elseif a.kind == "cower" then
            Game.cower(a.ped, a.ms, player)
        elseif a.kind == "agony" then
            if ko_health[a.ped] == nil then ko_health[a.ped] = Game.health(a.ped) or 0 end
            local down, delayed = Game.agony(a.ped)
            log_line(string.format("rubber: корчи: игра приняла %s, смерть от потери крови отложена %s; %s",
                tostring(down), tostring(delayed), Game.ped_state_report(a.ped)))
        elseif a.kind == "agony_hold" then
            Game.hold_agony(a.ped)
        elseif a.kind == "knockout" then
            if ko_health[a.ped] == nil then ko_health[a.ped] = Game.health(a.ped) or 0 end
            Game.knock_out(a.ped, a.seconds)
            Game.set_ko_left(a.ped, a.seconds)
            Game.allow_getup(a.ped)
        elseif a.kind == "ko_left" then
            Game.set_ko_left(a.ped, a.seconds)
        elseif a.kind == "risen" then
            ko_health[a.ped] = nil
            local now_hp = Game.health(a.ped)
            if now_hp ~= nil and now_hp < (cfg.after_ko_health or 0) then
                Game.set_health(a.ped, cfg.after_ko_health)
            end
            log_line("rubber: после подъёма: здоровье " .. tostring(now_hp))
        elseif a.kind == "wake" or a.kind == "force_up" then
            -- wake - конец долгого оглушения (cower); force_up - запасной путь: игра педа не подняла.
            local before = ko_health[a.ped]
            ko_health[a.ped] = nil
            if before ~= nil then
                -- Как после кулака: встаёт с пониженным здоровьем (cfg.after_ko_health), а не с прежним.
                local ok_rec = Game.recover(a.ped, cfg.after_ko_health or before)
                log_line(string.format("rubber: вывод из нокаута %s: здоровье до нокаута %s, сейчас %s; %s",
                    tostring(ok_rec), tostring(before), tostring(Game.health(a.ped)), Game.ped_state_report(a.ped)))
            end
            if a.kind == "wake" then Game.wake(a.ped) else Game.force_up(a.ped) end
        elseif a.kind == "clear_blood" then
            Game.clear_blood(a.ped)
        elseif a.kind == "apply_damage" then
            Game.apply_damage(a.ped, a.amount, player, weapon)
            -- Обойма высажена: если накопленного урона хватало на настоящее здоровье педа, он погибает
            -- наверняка, даже когда натив урона не сработал.
            local real = killable_health[a.ped]
            if real ~= nil and a.amount >= real then
                Game.set_health(a.ped, 0)
                log_line(string.format("rubber: обойма: накоплено %d при здоровье %d, пед убит", math.floor(a.amount), real))
            end
        elseif a.kind == "kill_force" then
            -- Целая обойма в одного педа: обнуляем здоровье. Через полсекунды проверка, погиб ли он.
            local before = Game.health(a.ped)
            ko_health[a.ped] = nil
            Game.set_health(a.ped, 0)
            clip_kill_check[a.ped] = now_s + 0.5
            log_line(string.format("rubber: обойма: здоровье %s -> %s; %s",
                tostring(before), tostring(Game.health(a.ped)), Game.ped_state_report(a.ped)))
        elseif a.kind == "log" then
            log_line("rubber: " .. a.text)
        end
    end

    killable_health = {}

    -- Запас не спасает от суммы попаданий: пед погибает, когда потерял столько, сколько у него было
    -- своего здоровья (в логе 100001 -> 0 после серии попаданий на 150). Поэтому после каждого
    -- попадания здоровье возвращается к полному запасу, а память о прошлом здоровье сдвигается туда же,
    -- чтобы следующее попадание было видно как падение.
    if rubber_now then
        for _, p in ipairs(peds) do
            local rec = buffered[p.key]
            local now_hp = real_health[p.key]
            if rec ~= nil and not p.dead and now_hp ~= nil and brain.killable[p.key] ~= true then
                local full = rec.health + cfg.ped_buffer
                if now_hp < full then
                    Game.set_health(p.key, full)
                    real_health[p.key] = full
                    diag_health[p.key] = full
                    if brain.last_health[p.key] ~= nil then
                        brain.last_health[p.key] = full
                    end
                    local hold = brain.holds[p.key]
                    if hold ~= nil then hold.health = full end
                end
            end
        end
    end
end

-- Ошибка в тике не должна убивать мод: пишем её в лог (не больше пяти раз) и работаем дальше.
-- Скрипт выгружается (перезагрузка или удаление файла): педы в нокауте остались бы лежать навсегда
-- со здоровьем 10, новая версия скрипта о них не знает. Выводим их из нокаута.
if type(vise.on_unload) == "function" then
    vise.on_unload(function(reason)
        if reason == "shutdown" then return end
        for ped_key, health in pairs(ko_health) do
            Game.recover(ped_key, health)
            Game.force_up(ped_key)
        end
    end)
end

vise.on_tick(function(dt)
    if not vise.native.available() then return end
    local ok, err = pcall(tick, dt)
    if not ok then
        tick_errors += 1
        if tick_errors <= 5 then
            vise.log("rubber: ошибка в тике: " .. tostring(err))
        end
    end
end)
