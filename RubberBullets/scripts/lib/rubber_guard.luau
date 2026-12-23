-- rubber-bullets/lib/rubber_guard.luau
-- Защита машин и объектов, пока в руках резиновый ствол. Нативов нет.

local Guard = {}

function Guard.new(cfg)
    return { cfg = cfg, vehicles = {}, objects = {} }
end

-- active — резиновый ствол в руках; vehicles — хэндлы машин рядом;
-- target_object — объект под прицелом (или nil).
-- Возвращает действия: protect_vehicle, restore_vehicle, protect_object, restore_object.
function Guard.step(g, now_s, active, vehicles, target_object)
    local actions = {}
    local seen_v = {}
    local seen_o = {}

    if active then
        for _, v in ipairs(vehicles or {}) do
            seen_v[v] = true
            local rec = g.vehicles[v]
            if rec == nil then
                g.vehicles[v] = { last_s = now_s }
            else
                rec.last_s = now_s
            end
            table.insert(actions, { kind = "protect_vehicle", vehicle = v })
        end
        if target_object ~= nil then
            seen_o[target_object] = true
            local rec = g.objects[target_object]
            if rec == nil then
                g.objects[target_object] = { last_s = now_s }
            else
                rec.last_s = now_s
            end
            table.insert(actions, { kind = "protect_object", object = target_object })
        end
    end

    for v, rec in pairs(g.vehicles) do
        if not seen_v[v] and (not active or now_s - rec.last_s >= g.cfg.vehicles.forget_s) then
            g.vehicles[v] = nil
            table.insert(actions, { kind = "restore_vehicle", vehicle = v })
        end
    end

    for o, rec in pairs(g.objects) do
        if not seen_o[o] and (not active or now_s - rec.last_s >= g.cfg.objects.forget_s) then
            g.objects[o] = nil
            table.insert(actions, { kind = "restore_object", object = o })
        end
    end

    return actions
end

return Guard
