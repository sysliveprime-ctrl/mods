-- rubber-bullets/lib/rubber_brain.luau
-- Чистые решения: по снимку педов выдаёт список действий. Нативов нет.

local Rules = require("rubber_rules")

local Brain = {}

-- Сколько секунд после собственного оглушения урон педа не считается попаданием игрока.
local SELF_HIT_WINDOW_S = 0.3

-- Оглушение в сборке 1.0.2.1 держится только сочетанием двух задач (пробы 7–15):
--   TASK::TASK_COWER с большим временем держит педа в скрюченной позе сколько угодно;
--   TASK::TASK_KNOCKED_OUT укладывает педа (в пробах - на 2–5 секунд), срабатывает только на сидящем
--   педе и только один раз: повторные уклады, урон перед укладом, снятие задач и
--   «оживление» педа уклад заново не взводят (210 укладов подряд не дали ни одного падения).
-- Поэтому мозг выдаёт «сидеть» на всё оставшееся время, пробует уложить педа и, если
-- уклад не сработал или уже отработал, возвращает педа в позу «сидеть» до конца оглушения.
local KO_DELAY_S = 0.5           -- уклад не раньше, чем через столько секунд после «сидеть»
local KO_MAX_TRIES = 2          -- сколько раз пробовать уложить педа
local RE_COWER_S = 1.0          -- через сколько секунд после прошлой задачи «сидеть» выдать её снова, пока пед не лежит
local SIT_ISSUES = 2            -- сколько раз выдать «сидеть», когда попытки уклада кончились; дальше педа не трогаем
local SIT_REPEAT_S = 3.0        -- пауза перед повторной выдачей: если первую съел подъём с земли
local COWER_MARGIN_S = 0.5      -- запас времени задачи «сидеть» сверх оглушения
local COWER_RENEW_BEFORE_S = 1.0 -- за сколько секунд до конца задачи «сидеть» продлить её
local AGONY_SETTLE_S = 2.0      -- корчи: через сколько лежащий пед считается уложенным
local AGONY_RETRY_S = 2.5       -- корчи: через сколько повторить, если пед на ногах
-- Перед подъёмом пед отключается: корчи -> без сознания -> четвереньки (решение владельца 22.12.2026).
local PASS_OUT_S = 10.0
-- Иногда игра сама переводит раненого из корчей в нокаут раньше срока. Вернуть корчи из нокаута нельзя
-- (журнал 22.12.2026: 6 повторов впустую), поэтому это и есть отключка, а срок укорачивается до PASS_OUT_S.
local KO_SET_S = 1.0            -- как часто писать остаток нокаута
local KO_SET_MIN_S = 0.2
local AGONY_HOLD_S = 1.0        -- как часто заново отодвигать смерть от потери крови
-- Голова ниже корня больше чем на столько — пед лежит на земле. Стоя +0,65, сидя около 0, лёжа -0,5…-1,0;
-- корпус у лежащего в нокауте «прямой», наклон его не показывает (журнал 21.12.2026).
local GROUND_HEAD = -0.5
-- Подъём ведёт сама игра: срок нокаута вышел, и её задача поднимает педа с анимацией. Снимать состояние нокаута
-- снаружи нельзя: задача после этого не заканчивается, и пед трясётся или висит на коленях (замер 22.12.2026).
-- Скрипт ждёт, пока голова поднимется выше STAND_HEAD над корнем (стоя 0,65), а через RISE_MAX_S поднимает силой.
local STAND_HEAD = 0.4
local RISE_MAX_S = 15.0         -- с запасом: пед какое-то время стоит на четвереньках
-- Сколько секунд ждать ответа натива урона после высаженной обоймы, прежде чем добить педа.
local KILL_CHECK_S = 0.5

-- Игра сама опускает здоровье оглушённого педа до ~5. Такое падение не считается попаданием:
-- урон игрока с множителем 0,05 даёт несколько единиц, а падение до 5 — почти всё здоровье.
local MAX_RAW_HIT = 300.0

local function new_hold()
    return {
        health = nil,
        cower_until = nil,
        cower_at = nil,
        ko_at = -1000.0,
        ko_tries = 0,
        down_logged = false,
        down_at = nil,
        brief = false,
        landed = false,
        passed_out = false,
        shot_out = false,
        held_at = -1000.0,
        sit_logged = false,
        sit_issues = 0,
    }
end

local function cower_ms(left)
    return math.floor((left + COWER_MARGIN_S) * 1000 + 0.5)
end

-- Удержание оглушения: здоровье, задача «сидеть», уклад.
-- emit(kind, extra) — куда складывать действия.
local function hold_step(h, now_s, left, lying, health, label, emit, restore)
    if restore ~= false and h.health ~= nil and health ~= nil and health < h.health then
        emit("restore_health", { health = h.health })
    end

    -- Задача «сидеть» кончилась раньше оглушения: продлеваем её.
    if h.cower_until ~= nil and h.cower_until - now_s < COWER_RENEW_BEFORE_S
        and left > COWER_RENEW_BEFORE_S then
        emit("cower", { ms = cower_ms(left) })
        h.cower_until = now_s + left + COWER_MARGIN_S
        h.cower_at = now_s
    end

    if lying then
        if not h.down_logged then
            h.down_logged = true
            h.down_at = now_s
            emit("log", { text = label .. " лежит" })
        end
        return
    end
    if h.down_logged and h.down_at ~= nil then
        emit("log", { text = string.format("%s поднялся, лежал %.1f с", label, now_s - h.down_at) })
    end
    h.down_logged = false

    -- Не лежит. Уклад — только после свежей задачи «сидеть» и не больше KO_MAX_TRIES раз.
    local fresh = h.cower_at ~= nil and h.ko_at <= h.cower_at
    if h.ko_tries < KO_MAX_TRIES and fresh and now_s - h.cower_at >= KO_DELAY_S then
        emit("knockout", { seconds = left })
        h.ko_tries += 1
        h.ko_at = now_s
        return
    end

    -- Уклад не сработал или уже отработал: пед должен сидеть, пока оглушение не кончится.
    -- Уклад сбрасывает задачу «сидеть», поэтому после него её надо выдать снова. Но выданная заново
    -- задача начинается с начала: при обновлении раз в секунду вставший пед не садился, а топтался на
    -- месте до конца оглушения (игра 21.12.2026). Спросить игру, сидит ли пед, нечем: обработчик
    -- PED::_IS_PED_COWERING в сборке 1.0.2.1 всегда отвечает 0. Поэтому, когда попытки уклада кончились,
    -- задача выдаётся SIT_ISSUES раз и больше не трогается; по времени её продлевает блок выше.
    local exhausted = h.ko_tries >= KO_MAX_TRIES
    if exhausted and h.sit_issues >= SIT_ISSUES then
        return
    end
    local gap = RE_COWER_S
    if exhausted and h.sit_issues > 0 then gap = SIT_REPEAT_S end
    if h.cower_at == nil or now_s - h.cower_at >= gap then
        emit("cower", { ms = cower_ms(left) })
        h.cower_until = now_s + left + COWER_MARGIN_S
        h.cower_at = now_s
        if exhausted then
            h.sit_issues += 1
            if not h.sit_logged then
                h.sit_logged = true
                emit("log", { text = label .. " сидит до конца оглушения" })
            end
        end
    end
end

-- Лежит ли пед на земле: регдолл, наклон корпуса или голова у земли.
local function on_ground(p)
    return p.lying == true or (p.head ~= nil and p.head < GROUND_HEAD)
end

-- Корчи от боли (решение владельца 22.12.2026): игра выводит педа из строя один раз, и до подъёма он больше
-- ничего не получает, кроме отключки в конце. Прочие задачи поверх перебивали бы позу: пед садился и трясся.
local function hold_brief(h, rec, now_s, left, p, emit, restore)
    if restore and h.health ~= nil and p.health ~= nil and p.health < h.health then
        emit("restore_health", { health = h.health })
    end
    -- Попадание по лежащему без сознания срок не продлевает: игра уже поднимает его по своему таймеру.
    if h.out_until ~= nil and rec.until_s > h.out_until then rec.until_s = h.out_until end
    -- dying: игра считает педа тяжело раненым, то есть он корчится. nil - натив не ответил, судим по позе.
    local ground = p.dying == true or on_ground(p)
    if ground and not h.down_logged then
        h.down_logged = true
        h.down_at = now_s
        emit("log", { text = "пед лежит" })
    elseif not ground and h.down_logged then
        h.down_logged = false
        emit("log", { text = string.format("пед поднялся, лежал %.1f с (высота %s, голова %s)",
            now_s - (h.down_at or now_s), tostring(p.height), tostring(p.head)) })
    end
    local since = now_s - h.ko_at
    -- Без ответа натива первые секунды не в счёт: пед падает от самого выстрела.
    if p.dying == true or (p.dying == nil and since >= AGONY_SETTLE_S and ground) then h.landed = true end
    if h.landed then
        if not h.passed_out and (h.shot_out or p.dying == false or left <= PASS_OUT_S) then
            -- От выстрела по корчащемуся - без сознания до конца срока: иначе он встал бы раньше, чем без выстрела.
            local out = if h.shot_out then left else math.min(left, PASS_OUT_S)
            rec.until_s = now_s + out
            h.passed_out = true
            h.out_until = rec.until_s
            h.ko_set_at = now_s
            emit("knockout", { seconds = out })
            emit("log", { text = string.format("пед отключился на %.1f с%s", out, if h.shot_out then " от выстрела" elseif p.dying == false then " (игра сама)" else "") })
        elseif h.passed_out then
            -- Срок нокаута игра прибавляет к своему (замер 22.12.2026: оставалось 65-100 с вместо 10),
            -- поэтому остаток раз в KO_SET_S пишется напрямую.
            if now_s - h.ko_set_at >= KO_SET_S and left > KO_SET_MIN_S then
                emit("ko_left", { seconds = left })
                h.ko_set_at = now_s
            end
        elseif p.dying ~= false and now_s - h.held_at >= AGONY_HOLD_S then
            emit("agony_hold")
            h.held_at = now_s
        end
    elseif since >= AGONY_RETRY_S and p.lying ~= true and h.ko_tries < KO_MAX_TRIES then
        emit("agony")
        h.ko_tries += 1
        h.ko_at = now_s
    end
end

-- Пед поднимается после нокаута. true - подъём закончен (сам или силой).
local function rise_step(r, now_s, p, emit)
    if p.health ~= nil and r.health ~= nil and p.health < r.health then
        emit("restore_health", { health = r.health })
    end
    if p.lying ~= true and (p.head == nil or p.head > STAND_HEAD) then
        emit("risen")
        emit("log", { text = string.format("пед встал сам за %.1f с", now_s - r.at) })
        return true
    end
    if now_s - r.at >= RISE_MAX_S then
        emit("force_up")
        emit("log", { text = string.format("пед сам не встал, поднят скриптом (голова %s)", tostring(p.head)) })
        return true
    end
    return false
end

function Brain.new(cfg)
    return {
        cfg = cfg,
        state = Rules.new_state(),
        protected = {},
        last_health = {},
        holds = {},
        rising = {},
        self_hit_until = {},
        extend_logged = {},
        lying_now = {},
        bursts = {},
        killable = {},
        kill_check = {},
        max_raw = 0.0,
        shotgun_samples = 0,
        shotgun_logged = false,
        skip_logged = false,
    }
end

-- Полный залп дробовика. Пока константа не измерена в игре, она калибруется по наблюдаемому
-- урону: первые два выстрела считаются одной дробиной, дальше за полный залп берётся
-- максимальный урон из увиденных.
local function full_blast(b, cfg, class, raw)
    local full = cfg.shotgun_full_blast_damage
    if class ~= "shotgun" then return full, false end
    if full ~= nil and full > 0 then return full, false end
    b.shotgun_samples += 1
    if raw > b.max_raw then b.max_raw = raw end
    if b.shotgun_samples >= 3 then return b.max_raw, true end
    return 0.0, false
end

-- Лежит ли пед. Снимок даёт lying по регдоллу и наклону корпуса.
local function lying(p)
    if p.lying ~= nil then return p.lying == true end
    return false
end

local function forget(b, key)
    b.last_health[key] = nil
    b.holds[key] = nil
    b.rising[key] = nil
    b.self_hit_until[key] = nil
    b.extend_logged[key] = nil
    b.lying_now[key] = nil
    b.bursts[key] = nil
    b.killable[key] = nil
    b.kill_check[key] = nil
    Rules.forget(b.state, key)
end

-- Педы, которые сейчас оглушены: их снимок нужен мозгу, даже если они ушли из поля зрения.
-- Истёкшее оглушение тоже входит, пока мозг не выдал «встать» (Rules.expired обнуляет until_s): иначе
-- пед, которого не видит перебор, забывался в этот самый тик и оставался лежать (21.12.2026).
function Brain.stunned_keys(b, _now_s)
    local out = {}
    for key, rec in pairs(b.state.peds) do
        if rec.until_s > 0.0 or b.rising[key] ~= nil then
            table.insert(out, key)
        end
    end
    return out
end

function Brain.step(b, ctx)
    local cfg = b.cfg
    local actions = {}

    local function push(kind, ped, extra)
        local a = extra or {}
        a.kind = kind
        a.ped = ped
        table.insert(actions, a)
    end

    local active = ctx.rubber and ctx.class ~= nil
    local seen = {}

    for _, p in ipairs(ctx.peds) do
        local key = p.key
        seen[key] = true
        b.lying_now[key] = lying(p)

        if ctx.rubber then
            push("clear_blood", key)
        end

        if p.dead then
            if b.protected[key] then
                push("unprotect", key)
                b.protected[key] = nil
            end
            if b.state.armor ~= nil then b.state.armor[key] = nil end
            forget(b, key)
        else
            local killable = b.killable[key] == true
            if killable then
                local chk = b.kill_check[key]
                if chk ~= nil then
                    if p.health < chk.health then
                        b.kill_check[key] = nil
                        push("log", key, { text = "урон подействовал, пед ещё жив" })
                    elseif ctx.now_s - chk.at >= KILL_CHECK_S then
                        b.kill_check[key] = nil
                        if chk.raw >= chk.limit then
                            push("kill_force", key)
                            push("log", key, { text = "урон не подействовал, пед добит" })
                        else
                            push("log", key, { text = "урона не хватило, пед добивается следующими попаданиями" })
                        end
                    end
                end
            end
            if not killable then
                if active and not b.protected[key] then
                    push("protect", key)
                    b.protected[key] = true
                elseif (not active) and b.protected[key] then
                    push("unprotect", key)
                    b.protected[key] = nil
                end
            end

            -- Бронированным пед остаётся и после того, как выстрелы сняли с него всю броню.
            local armored = (p.armour or 0) > 0
                or (cfg.armor_reset_s ~= nil and Rules.armor_sum(b.state, cfg, key, ctx.now_s) ~= nil)

            local prev = b.last_health[key]
            b.last_health[key] = p.health
            local was_stunned = Rules.is_stunned(b.state, key, ctx.now_s)
            local touched = false

            local function emit(kind, extra)
                push(kind, key, extra)
            end

            -- Попадание: здоровье упало, урон нанёс игрок, и это не наш собственный урон.
            -- hit_by_player == nil означает «натив не ответил» — тогда считаем попаданием.
            -- По оглушённому педу попаданием считается только урон, который натив прямо
            -- приписал игроку, и только небольшой: игра сама роняет здоровье оглушённого до ~5.
            -- Удар в броню здоровья может не снять: тогда попадание видно по отметке игры «урон от игрока».
            local armour_hit = armored and p.hit_by_player == true
            if active and not killable and prev ~= nil and p.health ~= nil and p.health > 0
                and (p.health < prev or armour_hit) then
                local by_player = p.hit_by_player ~= false
                if was_stunned then by_player = p.hit_by_player == true end
                local own = (b.self_hit_until[key] or 0.0) > ctx.now_s
                local raw = math.max(0, prev - p.health) / cfg.player_damage_mult
                local game_drop = was_stunned and raw > MAX_RAW_HIT
                if by_player and not game_drop then
                    -- Серия попаданий считается и в первые 0,3 с после оглушения.
                    local br = b.bursts[key]
                    if br == nil then
                        br = Rules.new_burst()
                        b.bursts[key] = br
                    end
                    local hits, total_raw = Rules.burst_step(br, ctx.weapon_hash, raw, ctx.now_s, cfg.burst_gap_s)
                    -- Порог смерти: число попаданий подряд из настроек, иначе размер обоймы ствола.
                    local need = cfg.kill_hits or ctx.clip
                    if need ~= nil and need > 0 and hits >= need and cfg.clip_kills then
                        -- Резиновый патрон игры сам не убивает: порог попаданий в одного педа убивает его сразу.
                        b.killable[key] = true
                        push("kill_force", key)
                        push("log", key, { text = string.format("попаданий подряд %d, пед убит", hits) })
                        touched = true
                    elseif need ~= nil and need > 0 and hits >= need then
                        -- Высажена целая обойма: защита снимается, наносится накопленный урон.
                        b.killable[key] = true
                        if b.protected[key] then
                            push("unprotect", key)
                            b.protected[key] = nil
                        end
                        push("apply_damage", key, { amount = total_raw })
                        push("log", key, { text = "обойма высажена, защита снята" })
                        -- Проверка через KILL_CHECK_S: урон должен уменьшить здоровье. Если натив урона
                        -- не сработал, а накопленного урона хватало на педа с бронёй — пед добивается.
                        b.kill_check[key] = {
                            health = p.health or 0,
                            limit = (p.health or 0) + (p.armour or 0),
                            raw = total_raw,
                            at = ctx.now_s,
                        }
                        touched = true
                    elseif not own then
                        local full, calibrated = full_blast(b, cfg, ctx.class, raw)
                        local pellets = Rules.pellets(cfg, ctx.class, raw, full)
                        if calibrated and not b.shotgun_logged then
                            b.shotgun_logged = true
                            emit("log", { text = string.format("калибровка дробовика: полный залп %d", math.floor(full)) })
                        end
                        -- Зона из снимка (кости модели); если кости не прочитаны — корпус.
                        local zone = p.zone or "body"
                        -- Урон как от удара: здоровье после попадания считает скрипт, а не патрон игры.
                        local dmg = Rules.hit_damage(cfg, ctx.class, zone, armored, p.in_vehicle == true)
                        local health_left = nil
                        if dmg ~= nil then health_left = prev - dmg end
                        local by_armor = armored and (cfg.classes[ctx.class] or {}).armor_points ~= nil
                        if by_armor then health_left = math.max(prev, p.health) end
                        local before = Rules.remaining(b.state, key, ctx.now_s)
                        local res = Rules.register_hit(b.state, cfg, key, ctx.class, pellets, zone,
                            armored, p.in_vehicle == true, ctx.now_s, health_left)
                        if res == "stun" then
                            local left = Rules.remaining(b.state, key, ctx.now_s)
                            local h = new_hold()
                            b.rising[key] = nil
                            if health_left == nil then
                                h.health = prev
                                emit("restore_health", { health = prev })
                            else
                                -- Игра ставит в нокауте здоровье 10, и следующая пуля могла бы убить.
                                h.health = cfg.after_ko_health
                                h.brief = true
                            end
                            if h.brief then
                                emit("agony")
                                h.ko_tries = 1
                            else
                                emit("cower", { ms = cower_ms(left) })
                                h.cower_until = ctx.now_s + left + COWER_MARGIN_S
                                h.cower_at = ctx.now_s
                            end
                            h.ko_at = ctx.now_s
                            b.holds[key] = h
                            b.self_hit_until[key] = ctx.now_s + SELF_HIT_WINDOW_S
                            b.extend_logged[key] = nil
                            touched = true
                            emit("log", { text = "пед оглушён" })
                        elseif res == "extend" then
                            local left = Rules.remaining(b.state, key, ctx.now_s)
                            local h = b.holds[key]
                            if h == nil then
                                h = new_hold()
                                b.holds[key] = h
                            end
                            local keep = prev
                            if health_left ~= nil then keep = math.max(prev, cfg.after_ko_health or 0) end
                            h.health = keep
                            emit("restore_health", { health = keep })
                            if not h.brief and (h.cower_until == nil
                                or h.cower_until - ctx.now_s < left + COWER_MARGIN_S - 0.1) then
                                emit("cower", { ms = cower_ms(left) })
                                h.cower_until = ctx.now_s + left + COWER_MARGIN_S
                                h.cower_at = ctx.now_s
                            end
                            b.self_hit_until[key] = ctx.now_s + SELF_HIT_WINDOW_S
                            touched = true
                            -- Выстрел по корчащемуся отключает его сразу (решение владельца 22.12.2026).
                            if h.brief and not h.passed_out then
                                h.shot_out = true
                                b.state.peds[key].until_s = ctx.now_s + math.max(before, PASS_OUT_S)
                            end
                            if not h.brief and not b.extend_logged[key] then
                                b.extend_logged[key] = true
                                emit("log", { text = "оглушение продлено" })
                            end
                        elseif health_left ~= nil then
                            -- Не свалило: здоровье остаётся сниженным, как после удара.
                            emit("restore_health", { health = health_left })
                            b.last_health[key] = health_left
                            touched = true
                            if by_armor then
                                -- Дробь одного выстрела может прийти в соседние тики: это одно попадание.
                                if ctx.class == "shotgun" then b.self_hit_until[key] = ctx.now_s + SELF_HIT_WINDOW_S end
                                emit("log", { text = string.format("броня: набрано %.0f из %d",
                                    Rules.armor_sum(b.state, cfg, key, ctx.now_s) or 0, cfg.armor_threshold) })
                            end
                        end
                    end
                    -- Резина не уменьшает здоровье педа: после попадания, которое не оглушило и не убило,
                    -- здоровье возвращается. Иначе выстрел в голову убивает педа с малым здоровьем.
                    if cfg.keep_health and not touched and not b.killable[key] then
                        emit("restore_health", { health = prev })
                    end
                elseif not by_player and not b.skip_logged then
                    b.skip_logged = true
                    emit("log", { text = "урон не от игрока — пропуск" })
                end
            end

            local r = b.rising[key]
            if r ~= nil and not killable and rise_step(r, ctx.now_s, p, emit) then b.rising[key] = nil end

            -- Удержание оглушения: здоровье каждый тик, задача «сидеть» и уклад.
            if Rules.is_stunned(b.state, key, ctx.now_s) and not touched then
                local left = Rules.remaining(b.state, key, ctx.now_s)
                local h = b.holds[key]
                if h == nil then
                    h = new_hold()
                    b.holds[key] = h
                end
                if h.brief then
                    hold_brief(h, b.state.peds[key], ctx.now_s, left, p, emit, not killable)
                else
                    hold_step(h, ctx.now_s, left, lying(p), p.health, "пед", emit, not killable)
                end
            end
        end
    end

    -- Педы, которых нет в снимке: забываем всё, чтобы таблицы не росли и не было ложных ударов.
    for key in pairs(b.last_health) do
        if not seen[key] then forget(b, key) end
    end

    for key in pairs(b.protected) do
        if not seen[key] then
            push("unprotect", key)
            b.protected[key] = nil
            forget(b, key)
        end
    end

    for key in pairs(b.killable) do
        if not seen[key] then
            forget(b, key)
        end
    end

    for key in pairs(b.bursts) do
        if not seen[key] then
            forget(b, key)
        end
    end

    if b.state.armor ~= nil then
        for key, a in pairs(b.state.armor) do
            if ctx.now_s - a.at > cfg.armor_reset_s then b.state.armor[key] = nil end
        end
    end

    for _, key in ipairs(Rules.expired(b.state, ctx.now_s)) do
        -- Оглушение кончилось: снимаем задачи, чтобы пед встал.
        local h = b.holds[key]
        if h ~= nil and h.brief then
            b.rising[key] = { at = ctx.now_s, health = h.health }
            push("getup", key) -- только отметка: педа поднимает сама игра
        else
            push("wake", key)
        end
        if h ~= nil and h.down_logged and h.down_at ~= nil then
            push("log", key, { text = string.format("пед лежал до конца, %.1f с", ctx.now_s - h.down_at) })
        end
        b.holds[key] = nil
        b.self_hit_until[key] = nil
        b.extend_logged[key] = nil
        b.lying_now[key] = nil
        push("log", key, { text = "пед пришёл в себя" })
    end

    -- Кровь с игрока снимается, пока в руках резиновый ствол.
    if ctx.rubber then
        push("clear_blood", ctx.player_key)
    end

    return actions
end

return Brain
