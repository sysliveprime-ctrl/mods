-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Presentation only. Stored and gameplay values always remain metric.
local D = {}
local feet = 3.280839895013123
local mile = 1609.344
function D.depth(m, units)
    if type(m) ~= "number" then return "--" end
    return string.format("%.1f %s", m * (if units == "imperial" then feet else 1), if units == "imperial" then "ft" else "m")
end
function D.speed(mps, units, precision)
    if type(mps) ~= "number" then return "--" end
    return string.format("%." .. tostring(precision or 1) .. "f %s", mps * (if units == "imperial" then feet else 1), if units == "imperial" then "ft/s" else "m/s")
end
function D.distance(m, units, precision)
    if type(m) ~= "number" then return "--" end
    if units == "imperial" then
        if m >= mile then return string.format("%.2f mi", m/mile) end
        return string.format("%." .. tostring(precision or 0) .. "f ft", m*feet)
    end
    if m >= 1000 then return string.format("%.2f km", m/1000) end
    return string.format("%." .. tostring(precision or 0) .. "f m", m)
end
function D.stop(low, high, units)
    if units == "imperial" then
        -- Round inward so the displayed range never promises an invalid depth.
        local lower = math.ceil(low * feet * 10) / 10
        local upper = math.floor(high * feet * 10) / 10
        return string.format("%.1f–%.1f ft", lower, upper)
    end
    return string.format("%.0f–%.0f m", low, high)
end
local ps = {A="Croix", B="Cercle", X="Carré", Y="Triangle", LB="L1", RB="R1", LT="L2", RT="R2", RS="R3"}
function D.button(key, controller)
    return if controller == "playstation" then ps[key] or key else key
end
return D
