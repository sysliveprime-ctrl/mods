--!strict
-- Real Brands VI v1.8.3
-- Real vehicle makes and models, full vehicle names on the map, and real firearm names, shown through
-- VISE's text functions, plus native .dgtex car badges, a Chevrolet gauge cluster, ammo boxes, Miami
-- sports jerseys and real streetwear and luxury clothing textures.
-- License: MIT

local VERSION = "1.8.3"
local TAG = "[RealBrandsVI] "

local ok_cfg, Config = pcall(require, "real_brands_vi_config")
if not ok_cfg or type(Config) ~= "table" then
    vise.log(TAG .. "ERROR: could not load scripts/lib/real_brands_vi_config.luau: " .. tostring(Config))
    return
end

local native_hashes: { number } = {}
local gameui_hashes: { number } = {}
local initialized = false

-- Clothes: the first names (shops, brands and the sports gear) use the two stores above. The rest use the game item
-- text store, which has room of its own, so the shared stores are never filled up by shirts and shoes.
local CLOTHES_IN_STORES = 120
local item_text_count = 0

-- Deterministic order so primary HUD makes, iconic car models, and core firearms always claim slots first.
local CATEGORY_ORDER = {
    "car_makes",
    "car_models_iconic",
    "car_models_expanded",
    "weapon_makes",
    "weapon_models",
    "car_makes_extra",
    "weapon_models_long",
    "car_makes_more",
    "weapon_desert_eagle",
    "weapon_models_more",
    "clothes_and_shops",
    "vehicle_names",
    "vehicle_info_names",
}

-- These go to the gameui store first, so the native store keeps room for other mods.
local GAMEUI_FIRST: { [string]: boolean } = {
    vehicle_names = true,
    vehicle_info_names = true,
}

local function should_load_category(cat_name: string, enabled: any, compact_hud_only: boolean): boolean
    if cat_name == "car_makes_extra" then
        if compact_hud_only then return false end
        return enabled.car_makes == true and enabled.car_makes_extra ~= false
    end
    if cat_name == "weapon_models_long" then
        if compact_hud_only then return false end
        return enabled.weapon_models == true and enabled.weapon_models_long ~= false
    end
    if cat_name == "car_makes_more" then return enabled.car_makes == true end
    if cat_name == "weapon_desert_eagle" or cat_name == "weapon_models_more" then return enabled.weapon_models == true end
    if cat_name == "vehicle_names" or cat_name == "vehicle_info_names" or cat_name == "clothes_and_shops" then
        return not compact_hud_only and enabled[cat_name] == true
    end
    return enabled[cat_name] == true
end

local function set_native(hash: number, text: string): boolean
    local nat = (vise :: any).native
    if type(nat) ~= "table" or type(nat.call) ~= "function" then return false end
    local ok, res = pcall(nat.call, "VISE::_SET_TEXT_LABEL", "u32,str->b", hash, text)
    return ok and res == true
end

local function set_gameui(hash: number, text: string): (boolean, string)
    local g = (vise :: any).gameui
    if type(g) ~= "table" or type(g.text_override) ~= "function" then return false, "no_text_api" end
    local ok, res, err = pcall(g.text_override, hash, text)
    if ok and res == true then return true, "" end
    return false, tostring(ok and err or res)
end

local function set_text_dual(hash: number, text: string, gameui_first: boolean): (boolean, string)
    if gameui_first then
        local ok, why = set_gameui(hash, text)
        if ok then return true, "gameui" end
        if set_native(hash, text) then return true, "native" end
        return false, why
    end
    if set_native(hash, text) then return true, "native" end
    local ok, why = set_gameui(hash, text)
    if ok then return true, "gameui" end
    return false, why
end

local function set_item_text(hash: number, text: string): boolean
    local nat = (vise :: any).native
    if type(nat) ~= "table" or type(nat.call) ~= "function" then return false end
    local words = buffer.create(#text + 1)
    buffer.writestring(words, 0, text)
    local ok, res = pcall(nat.call, "VISE::_TEXT_SET", "u64,buf->i32", hash, words)
    return ok and res == 1
end

local function apply_all()
    if initialized then return end

    local compact_hud_only = ((Config :: any).compact_hud_only == true)
    local enabled = (Config :: any).enabled or {}
    local categories = (Config :: any).categories or {}
    local seen: { [number]: boolean } = {}
    local native_count = 0
    local gameui_count = 0
    local failed_count = 0
    local clothes = 0

    for _, cat_name in ipairs(CATEGORY_ORDER) do
        local entries = categories[cat_name]
        if should_load_category(cat_name, enabled, compact_hud_only) and type(entries) == "table" then
            for _, item in ipairs(entries) do
                local new_name = item.name
                local hashes = item.hashes
                if type(new_name) == "string" and #new_name > 0 and #new_name <= 255 and type(hashes) == "table" then
                    for _, h in ipairs(hashes) do
                        if type(h) == "number" and h ~= 0 and not seen[h] then
                            seen[h] = true
                            local ok, where
                            if cat_name == "clothes_and_shops" then
                                clothes += 1
                                if clothes > CLOTHES_IN_STORES and set_item_text(h, new_name) then
                                    ok, where = true, "item"
                                else
                                    ok, where = set_text_dual(h, new_name, false)
                                end
                            else
                                ok, where = set_text_dual(h, new_name, GAMEUI_FIRST[cat_name] == true)
                            end
                            if ok then
                                if where == "native" then
                                    native_count += 1
                                    table.insert(native_hashes, h)
                                elseif where == "item" then
                                    item_text_count += 1
                                else
                                    gameui_count += 1
                                    table.insert(gameui_hashes, h)
                                end
                            else
                                failed_count += 1
                                if failed_count <= 5 then
                                    vise.log(string.format("%sWARN: failed 0x%08X (%s -> %s): %s",
                                        TAG, h, tostring(item.orig), new_name, tostring(where)))
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    initialized = true
    local mode_str = compact_hud_only and "compact HUD" or "full"
    vise.log(string.format("%sv%s (%s mode) loaded: %d brand/model label(s) overridden (%d native, %d gameui, %d item text, %d failed)",
        TAG, VERSION, mode_str, native_count + gameui_count + item_text_count, native_count, gameui_count, item_text_count, failed_count))
end

vise.on_tick(function(_dt: number)
    if not initialized then
        apply_all()
    end
end)

vise.on_unload(function()
    local nat = (vise :: any).native
    if type(nat) == "table" and type(nat.call) == "function" then
        for _, h in ipairs(native_hashes) do
            pcall(nat.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", h)
        end
    end
    local g = (vise :: any).gameui
    if type(g) == "table" and type(g.text_clear) == "function" then
        for _, h in ipairs(gameui_hashes) do
            pcall(g.text_clear, h)
        end
    end
    vise.log(string.format("%sunloaded: cleared %d native + %d gameui brand override(s)",
        TAG, #native_hashes, #gameui_hashes))
end)
