-- I-05, offline only. A preview never reserves a cab or authorizes a ride.
local Vehicle = {}

-- Same host.native boundary as Game.new. Never call world.check for a preview:
-- it can bind the cab even when no order is started.
function Vehicle.reader(native)
    return function(player)
        local call = native.call
        local function exists(handle)
            return handle ~= nil and native.handle_valid(handle)
                and call("ENTITY::DOES_ENTITY_EXIST", "h->b", handle) == true
        end
        if not exists(player) then return nil, nil end
        local cab = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", player, false)
        if not exists(cab) or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", cab, -1) ~= player then
            return nil, nil
        end
        return cab, call("ENTITY::GET_ENTITY_MODEL", "h->u64", cab)
    end
end

-- One fresh snapshot per search. Keep the profile preference separate from
-- the effective tariff. Only an explicit false can restrict Comfort.
function Vehicle.forSearch(ride, player, read, classes, manualEconomy)
    if ride.phase ~= "home" and ride.phase ~= "receipt" then return nil end
    local result = {economy=manualEconomy, reason="missing"}
    local ok, cab, model = pcall(read, player)
    if not ok then
        result.reason = "api"
        return result
    end
    if cab == nil or model == nil then return result end
    -- VISE 0.9.0 returns u64 as 0x and exactly 16 uppercase hex digits.
    if type(model) ~= "string" or #model ~= 18 or not model:match("^0x[0-9A-F]+$")
        or model == "0x0000000000000000" then
        result.reason = "invalid"
        return result
    end
    result.cab, result.model = cab, model
    -- Only explicit entries count. Never invoke __index on the map or the rule.
    result.reason = "unknown"
    if type(classes) ~= "table" then return result end
    local rule = rawget(classes, model)
    if type(rule) ~= "table" then return result end
    local category, comfort = rawget(rule, "category"), rawget(rule, "comfort")
    if type(category) ~= "string" or category == "" or type(comfort) ~= "boolean" then return result end
    result.reason, result.category, result.comfort = "known", category, comfort
    result.economy = manualEconomy or not comfort
    return result
end

return Vehicle
