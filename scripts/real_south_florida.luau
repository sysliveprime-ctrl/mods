--!strict
-- Real South Florida v1.10.1
-- Crash-free full-length South Florida / Miami place, park, landmark, street & highway names
-- (520 labels via VISE's dedicated 1,024-slot VISE::_SET_TEXT_LABEL store with automatic
-- overflow to vise.gameui.text_override, auto 10-language localization via LOCALIZATION::GET_CURRENT_LANGUAGE)
-- + native-style E11EVEN / Club Space map icons (vise.gameui.map sprite swaps)
-- + 10 native .dgtex custom map blips (0 picture_bind slots!).
-- License: MIT

local VERSION = "1.10.1"
local TAG = "[RealSouthFlorida] "

local ok_cfg, Config = pcall(require, "real_south_florida_places")
if not ok_cfg or type(Config) ~= "table" then
    vise.log(TAG .. "ERROR: could not load scripts/lib/real_south_florida_places.luau: " .. tostring(Config))
    return
end

local ok_i18n, I18n = pcall(require, "real_south_florida_i18n")

local native_hashes: { number } = {}
local gameui_hashes: { number } = {}
local text_done = false

local NATIVE_MOST = 480
local native_used = 0

local function set_text_dual(hash: number, text: string): (boolean, string)
    -- 1. Primary: VISE's dedicated native text-label store (256 default, up to 1024 via vise.ini)
    -- That store has 1,024 places for all mods together. Some stay free here: the game's own lists (ordering a drink,
    -- choosing between two things) need a dozen each time, and do not open when the store is full.
    local nat = (vise :: any).native
    if native_used < NATIVE_MOST and type(nat) == "table" and type(nat.call) == "function" then
        local ok_n, res_n = pcall(nat.call, "VISE::_SET_TEXT_LABEL", "u32,str->b", hash, text)
        if ok_n and res_n == true then
            native_used += 1
            return true, "native"
        end
    end
    -- 2. Seamless automatic overflow: vise.gameui.text_override (512 global slots)
    local g = (vise :: any).gameui
    if type(g) == "table" and type(g.text_override) == "function" then
        local ok_g, res_g, err_g = pcall(g.text_override, hash, text)
        if ok_g and res_g == true then
            return true, "gameui"
        end
        return false, tostring(ok_g and err_g or res_g)
    end
    return false, "no_text_api"
end

local function apply_text()
    if text_done then return end

    local enabled = (Config :: any).enabled or {}
    local categories = (Config :: any).categories or {}
    local lang = "en"
    if ok_i18n and type(I18n) == "table" and type((I18n :: any).detect_language) == "function" then
        lang = (I18n :: any).detect_language((Config :: any).language)
    end
    local seen: { [number]: boolean } = {}
    local native_count = 0
    local gameui_count = 0
    local failed_count = 0
    local localized_count = 0

    for cat_name, entries in pairs(categories) do
        if enabled[cat_name] ~= false and type(entries) == "table" then
            for _, item in ipairs(entries) do
                local base_name = item.name
                local new_name = base_name
                if type(base_name) == "string" and lang ~= "en" and ok_i18n and type(I18n) == "table" then
                    new_name = (I18n :: any).translate(base_name, lang)
                    if new_name ~= base_name then
                        localized_count += 1
                    end
                end
                local hashes = item.hashes
                if type(new_name) == "string" and #new_name > 0 and #new_name <= 255 and type(hashes) == "table" then
                    for _, h in ipairs(hashes) do
                        if type(h) == "number" and h ~= 0 and not seen[h] then
                            seen[h] = true
                            local ok, where = set_text_dual(h, new_name)
                            if ok then
                                if where == "native" then
                                    native_count += 1
                                    table.insert(native_hashes, h)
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

    text_done = true
    vise.log(string.format("%sv%s loaded (lang=%s, %d localized): %d text label(s) overridden (%d native, %d gameui, %d failed)",
        TAG, VERSION, lang, localized_count, native_count + gameui_count, native_count, gameui_count, failed_count))
end

-- ---------------------------------------------------------------------------
-- Native-style map icons. The title draws the blue pin, the dark outline and the dark
-- tint itself and only takes a white glyph from the sprite, so these swaps keep the
-- stock look: N1N reads E11EVEN and The Vault's V is the Club Space logo.
-- ---------------------------------------------------------------------------
local ICON_DIR = "real_south_florida_icons/"
local ICON_RETRY_S = 1.0
local ICON_MAX_TRIES = 120

local icon_sprites: { number } = {}
local icons_done = false
local icon_tries = 0
local icon_wait_s = 0.0

local function icon_list(): { { name: string, stock: string, image: string } }
    local line = (Config :: any).e11even_icon == "line"
    return {
        { name = "rsf_icon_e11even", stock = "BLIP_LOCATION_NIGHTCLUB_N1N", image = if line then "e11even_line.png" else "e11even.png" },
        { name = "rsf_icon_e11even_amb", stock = "BLIP_AMBIENT_LOCATION_NIGHTCLUB_N1N", image = "e11even_ambient.png" },
        { name = "rsf_icon_space", stock = "BLIP_LOCATION_NIGHTCLUB_THEVAULT", image = "club_space.png" },
        { name = "rsf_icon_space_amb", stock = "BLIP_AMBIENT_LOCATION_NIGHTCLUB_THEVAULT", image = "club_space_ambient.png" },
    }
end

local function drop_icons()
    local g = (vise :: any).gameui
    local map = type(g) == "table" and g.map or nil
    if type(map) == "table" and type(map.sprite_remove) == "function" then
        for _, sprite in ipairs(icon_sprites) do
            pcall(map.sprite_remove, sprite) -- also puts the title's own icon back
        end
    end
    icon_sprites = {}
end

local function apply_icons(dt: number)
    if (Config :: any).custom_blips == false then
        icons_done = true
        return
    end
    icon_wait_s -= dt
    if icon_wait_s > 0 then
        return
    end
    icon_wait_s = ICON_RETRY_S
    icon_tries += 1

    local g = (vise :: any).gameui
    local map = type(g) == "table" and g.map or nil
    if type(map) ~= "table" or type(map.sprite_add) ~= "function" or type(map.sprite_swap) ~= "function" then
        icons_done = true
        vise.log(TAG .. "map icons: this VISE has no map sprite swaps, the stock icons stay")
        return
    end

    local why = "the game UI is not ready"
    local ok_ready, ready = pcall(g.available)
    if ok_ready and ready == true then
        local swapped = 0
        for _, icon in ipairs(icon_list()) do
            local ok_add, sprite, add_err = pcall(map.sprite_add, icon.name, { image = ICON_DIR .. icon.image })
            if ok_add and type(sprite) == "number" and sprite ~= 0 then
                table.insert(icon_sprites, sprite)
                local ok_swap, done, swap_err = pcall(map.sprite_swap, icon.stock, sprite)
                if ok_swap and done == true then
                    swapped += 1
                else
                    why = icon.stock .. ": " .. tostring(swap_err or done)
                end
            else
                why = icon.image .. ": " .. tostring(add_err or sprite)
            end
        end
        if swapped == #icon_list() then
            icons_done = true
            vise.log(string.format("%smap icons: %d native-style icon(s) swapped in (E11EVEN, Club Space)", TAG, swapped))
            return
        end
        drop_icons()
    end

    if icon_tries >= ICON_MAX_TRIES then
        icons_done = true
        vise.log(TAG .. "map icons: gave up, the stock icons stay (" .. why .. ")")
    elseif icon_tries == 10 then
        vise.log(TAG .. "map icons: still waiting (" .. why .. ")")
    end
end

-- ---------------------------------------------------------------------------
-- Logo pins for places the title only marks with a generic icon. Same blue pin as the
-- clubs; the title draws the pin, the image is only the white glyph.
-- ---------------------------------------------------------------------------
local VENUE_PIN_PARENT = 0xDCE5CDF5 -- the title's nightclub pin style
local VENUES = {
    { id = "rsf_pin_kaseya", name = "Kaseya Center", image = "kaseya_center.png", x = -306.9, y = 451.0, z = 20.0 },
    { id = "rsf_pin_hardrock", name = "Hard Rock Stadium", image = "hard_rock_stadium.png", x = -1605.6, y = 1038.3, z = 20.0 },
}

local ok_ui, GameUI = pcall(require, "game_ui")
local venue_pins: { [string]: number } = {}
local venues_done = false
local venue_tries = 0
local venue_wait_s = 0.0

local function apply_venue_pins(dt: number)
    if (Config :: any).logo_pins == false or not ok_ui then
        venues_done = true
        return
    end
    venue_wait_s -= dt
    if venue_wait_s > 0 then
        return
    end
    venue_wait_s = ICON_RETRY_S
    venue_tries += 1
    local map = (GameUI :: any).map
    local why = "the game UI is not ready"
    local placed = 0
    for _, v in ipairs(VENUES) do
        if venue_pins[v.id] == nil then
            local sprite, sprite_err = map.sprite(v.id, { image = ICON_DIR .. v.image })
            local style, style_err = nil, sprite_err
            if sprite ~= nil then
                style, style_err = map.style(v.id .. "_style", { parent = VENUE_PIN_PARENT, sprite = sprite })
            end
            if style ~= nil then
                local blip, blip_err = map.blip({ x = v.x, y = v.y, z = v.z }, { style = style, text = v.name })
                if blip ~= nil then
                    venue_pins[v.id] = blip
                else
                    why = tostring(blip_err)
                end
            else
                why = tostring(style_err)
            end
        end
        if venue_pins[v.id] ~= nil then
            placed += 1
        end
    end
    if placed == #VENUES then
        venues_done = true
        vise.log(string.format("%smap pins: %d logo pin(s) added", TAG, placed))
    elseif venue_tries >= ICON_MAX_TRIES then
        venues_done = true
        vise.log(TAG .. "map pins: gave up (" .. why .. ")")
    end
end

local function drop_venue_pins()
    if not ok_ui then
        return
    end
    for _, blip in pairs(venue_pins) do
        pcall((GameUI :: any).map.remove_blip, blip)
    end
    venue_pins = {}
    for _, v in ipairs(VENUES) do
        pcall((GameUI :: any).map.remove_style, v.id .. "_style")
        pcall((GameUI :: any).map.remove_sprite, v.id)
    end
end

vise.on_tick(function(dt: number)
    if not text_done then
        apply_text()
    end
    if not icons_done then
        apply_icons(dt)
    elseif not venues_done then
        apply_venue_pins(dt)
    end
    if ok_ui and next(venue_pins) ~= nil then
        (GameUI :: any).update()
    end
end)

vise.on_unload(function()
    drop_venue_pins()
    drop_icons()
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
    vise.log(string.format("%sunloaded: cleared %d native + %d gameui text override(s)",
        TAG, #native_hashes, #gameui_hashes))
end)
