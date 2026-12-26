-- phone_grid.luau — безопасное добавление плиток на домашний экран телефона.
--
-- Что выяснили по живому логу (24.12.2026) и докам VISE (docs/ui/phone.md):
--
--  * VISE 0.9.8 при переполнении сетки НЕ включает пагинацию, а дописывает плитки
--    сверх 4x4 в тот же список: в логе "app add ... landing count=10 room=16",
--    затем count=11, count=12 — отсюда 5-й ряд, который лезет вниз.
--  * home_status() читается из скрипт-кучи телефона и отвечает только когда домашний
--    экран собран, т.е. при открытом телефоне. При закрытом — "unavailable".
--  * app_add при закрытом телефоне не теряется: VISE ставит его в очередь
--    ("pending fill=closed") и роняет в следующий fill.
--
-- Правило отсюда:
--  1. Плитку ставим только при открытом телефоне — тогда VISE сам решает, на первую
--     страницу её класть или отдать pager'у ("Next Page 2/N").
--  2. Никогда не блокируем добавление из-за «сетка полна»: лучше пусть VISE разложит
--     сам, чем приложение исчезнет.
--  3. Один раз добавленное имя запоминается — перезагрузка скрипта не даёт дубликат.

local M = {}

-- имя -> id уже добавленной нами плитки
local known = {}

-- Живой доступ к gameui/phone. Никакого кэша на этапе загрузки скрипта:
-- иначе при раннем require получим nil навсегда и плитки не появится вообще.
local function gameui()
    local g = vise.gameui
    if type(g) ~= "table" then return nil end
    return g
end

local function phone_api()
    local g = gameui()
    if not g then return nil end
    if type(g.available) == "function" then
        local ok = pcall(g.available)
        if not ok then return nil end
    end
    local phone = g.phone
    if type(phone) ~= "table" then return nil end
    return phone
end

-- Телефон открыт? true/false, либо nil если API нет.
function M.is_open()
    local phone = phone_api()
    if not phone or type(phone.is_open) ~= "function" then return nil end
    local ok, open = pcall(phone.is_open)
    if not ok then return nil end
    return open == true
end

-- Статус домашней страницы или nil, если читать нечего.
function M.status()
    local phone = phone_api()
    if not phone or type(phone.home_status) ~= "function" then return nil end
    local ok, status = pcall(phone.home_status)
    if not ok or type(status) ~= "table" then return nil end
    return status
end

-- Свободные слоты до наших плиток, либо nil.
function M.free_slots()
    local status = M.status()
    if status == nil then return nil end
    return tonumber(status.free_slots)
end

-- Безопасно добавляет плитку. Возвращает: id (number?), error (string?)
-- Блокировки нет: VISE сам решает, на какую страницу положить плитку
-- (у него есть multipage: "syncing a multipage add", "page %u/%u shown").
function M.safe_app_add(name, label, icon_key)
    if known[name] ~= nil then
        return known[name], nil
    end

    local phone = phone_api()
    if not phone or type(phone.app_add) ~= "function" then
        return nil, "app_add недоступен"
    end

    local ok, id, why = pcall(phone.app_add, name, label, icon_key)
    if ok and type(id) == "number" then
        known[name] = id
        return id, nil
    end
    return nil, tostring(why or id)
end

-- Безопасно удаляет плитку (по имени или по id)
function M.safe_app_remove(name_or_id)
    local phone = phone_api()
    if not phone or type(phone.app_remove) ~= "function" then
        return false, "app_remove недоступен"
    end
    local id = name_or_id
    if type(name_or_id) == "string" then id = known[name_or_id] end
    if id == nil then return false, "плитка не найдена" end
    local ok = pcall(phone.app_remove, id)
    if ok then known[name_or_id] = nil end
    return ok, nil
end

-- Забывает имя, чтобы плитку можно было поставить заново (например после app_remove).
function M.forget(name)
    known[name] = nil
end

return M
