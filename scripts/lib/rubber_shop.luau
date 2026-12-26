-- rubber-bullets/lib/rubber_shop.luau
-- Регистрация резиновых стволов в колесе оружия и в магазинах через мосты VISE.
-- Нативов нет: модуль работает с таблицей моста (в игре это vise), поэтому проверяется офлайн.
-- У vise.shop.add_item две формы вызова:
--   A — как объявляет sdk/luau/vise.d.luau: add_item(item_hash, { filter_mask, price, force_unlock });
--   B — как вызывает scripts/lib/shop.luau из этой же сборки: add_item({ item_hash, filter_mask_match, ... }).
-- Сначала пробуется A, при отказе — B; сработавшая форма запоминается.
-- Магазины — главное: в игре 20.12.2026 они принимают форму A, а колесо VISE 0.9.0
-- отказывает всем вызовам (invalid_arg). Поэтому отказ колеса не считается провалом:
-- мод пишет одну строку и перепроверяет колесо раз в WHEEL_RETRY_S секунд.

local Shop = {}

Shop.RETRY_S = 2.0
Shop.MAX_ATTEMPTS = 30
Shop.WHEEL_TRIES = 5
Shop.WHEEL_RETRY_S = 30.0

local function bridge_fn(bridge, section, name)
    if type(bridge) ~= "table" then return nil end
    local part = bridge[section]
    if type(part) ~= "table" then return nil end
    local fn = part[name]
    if type(fn) ~= "function" then return nil end
    return fn
end

-- Вызов функции моста: true и статус. Ошибка вызова тоже становится статусом.
local function call_bridge(fn, ...)
    if fn == nil then return false, "мост недоступен" end
    local ok, a, b = pcall(fn, ...)
    if not ok then return false, tostring(a) end
    return a == true, b
end

-- Идентификатор предмета: хэш имени, приведённый к беззнаковому 32-битному числу.
function Shop.item_id(joaat, name)
    if type(joaat) ~= "function" or type(name) ~= "string" then return nil end
    local ok, h = pcall(joaat, name)
    if not ok or type(h) ~= "number" then return nil end
    return h % 4294967296
end

function Shop.new(cfg)
    return {
        cfg = cfg,
        ids = {},
        wheel = {},
        shop = {},
        shape = nil,
        attempts = 0,
        next_s = 0.0,
        state = "wait",
        wait_key = nil,
        wheel_tries = 0,
        wheel_down = nil,
        wheel_logged = false,
        wheel_next_s = 0.0,
    }
end

function Shop.register_wheel(bridge, id, w)
    local fn = bridge_fn(bridge, "item", "register_wheel_item")
    if fn == nil then return false, "vise.item недоступен" end
    return call_bridge(fn, { item_id = id, template_id = w.template, name = w.name })
end

function Shop.add_shop_a(bridge, id)
    local fn = bridge_fn(bridge, "shop", "add_item")
    if fn == nil then return false, "vise.shop недоступен" end
    return call_bridge(fn, id, { filter_mask = 0, price = -1, force_unlock = true })
end

function Shop.add_shop_b(bridge, id)
    local fn = bridge_fn(bridge, "shop", "add_item")
    if fn == nil then return false, "vise.shop недоступен" end
    return call_bridge(fn, {
        item_hash = id,
        filter_mask_match = 0,
        price_override = -1,
        force_unlock = true,
        category_hash = 0,
    })
end

-- Регистрация в магазинах. Возвращает ok, статус и форму вызова ("A" или "B").
function Shop.register_shop(bridge, id, shape)
    if shape ~= "B" then
        local ok, st = Shop.add_shop_a(bridge, id)
        if ok or shape == "A" then return ok, st, "A" end
        local okb, stb = Shop.add_shop_b(bridge, id)
        if okb then return true, nil, "B" end
        return false, tostring(st) .. " / " .. tostring(stb), nil
    end
    local ok, st = Shop.add_shop_b(bridge, id)
    return ok, st, "B"
end

-- Шаг регистрации. Возвращает состояние ("wait", "ready", "shop_only", "failed") и строки лога.
function Shop.step(s, bridge, joaat, now_s)
    local lines = {}
    if s.state == "failed" or s.state == "ready" then return s.state, lines end
    if type(now_s) ~= "number" or now_s < s.next_s then return s.state, lines end
    -- В shop_only магазины уже готовы: перепроверяется только колесо и редко.
    local wait_s = Shop.RETRY_S
    if s.state == "shop_only" then wait_s = Shop.WHEEL_RETRY_S end
    s.next_s = now_s + wait_s
    s.attempts += 1

    local weapons = s.cfg.weapons or {}
    if #weapons == 0 then
        s.state = "failed"
        table.insert(lines, "регистрация стволов не выполнена: в настройках нет списка стволов")
        return s.state, lines
    end

    local item_ok = call_bridge(bridge_fn(bridge, "item", "is_available"))
    local shop_ok = call_bridge(bridge_fn(bridge, "shop", "is_available"))
    local wait_key = tostring(item_ok) .. ":" .. tostring(shop_ok)
    if wait_key ~= s.wait_key then
        s.wait_key = wait_key
        if not item_ok or not shop_ok then
            table.insert(lines, string.format("мосты VISE: колесо %s, магазины %s; ждём",
                tostring(item_ok), tostring(shop_ok)))
        else
            table.insert(lines, "мосты VISE готовы: колесо и магазины")
        end
    end
    if not shop_ok then
        -- Магазины — главное; пока их мост не готов, попытки не ограничены:
        -- загрузка игры и сохранения может идти долго.
        return s.state, lines
    end

    local try_wheel = s.state ~= "shop_only" or now_s >= s.wheel_next_s
    local all_shop = true
    local all_wheel = true
    local wheel_status = nil
    for i, w in ipairs(weapons) do
        local id = s.ids[i]
        if id == nil then
            id = Shop.item_id(joaat, w.id)
            s.ids[i] = id
        end
        if id == nil then
            all_shop = false
            all_wheel = false
        else
            if not s.shop[i] then
                local ok, st, shape = Shop.register_shop(bridge, id, s.shape)
                s.shop[i] = ok
                if shape ~= nil then s.shape = shape end
                table.insert(lines, string.format("%s id=%d магазин=%s форма=%s %s",
                    w.id, id, tostring(ok), tostring(s.shape), tostring(st)))
            end
            if not s.shop[i] then all_shop = false end
            if not s.wheel[i] then
                if item_ok and try_wheel then
                    local ok, st = Shop.register_wheel(bridge, id, w)
                    if ok then
                        s.wheel[i] = true
                        table.insert(lines, string.format("%s id=%d колесо=true", w.id, id))
                    else
                        wheel_status = tostring(st)
                    end
                end
                if not s.wheel[i] then all_wheel = false end
            end
        end
    end

    if item_ok and try_wheel then
        s.wheel_tries += 1
        if all_wheel then
            if s.wheel_down ~= nil then
                table.insert(lines, "колесо: регистрация получилась")
                s.wheel_down = nil
            end
        elseif wheel_status ~= nil then
            if s.wheel_down ~= wheel_status then
                s.wheel_down = wheel_status
                s.wheel_logged = false
            end
            if not s.wheel_logged and s.wheel_tries >= Shop.WHEEL_TRIES then
                s.wheel_logged = true
                table.insert(lines, string.format(
                    "колесо: отказ (%s); стволы продаются в магазинах, повтор раз в %d с",
                    wheel_status, math.floor(Shop.WHEEL_RETRY_S)))
            end
        end
        if s.state == "shop_only" then
            s.wheel_next_s = now_s + Shop.WHEEL_RETRY_S
        end
    end

    if all_shop and all_wheel then
        s.state = "ready"
        table.insert(lines, "резиновые стволы зарегистрированы в колесе и магазинах")
    elseif all_shop and s.wheel_logged then
        if s.state ~= "shop_only" then
            s.state = "shop_only"
            s.wheel_next_s = now_s + Shop.WHEEL_RETRY_S
            s.next_s = s.wheel_next_s
        end
    elseif not all_shop and s.attempts >= Shop.MAX_ATTEMPTS then
        s.state = "failed"
        table.insert(lines, "регистрация стволов не выполнена: мост отказал")
    end
    return s.state, lines
end

return Shop
