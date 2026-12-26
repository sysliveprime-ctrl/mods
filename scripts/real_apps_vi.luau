--!strict
-- Real Apps VI v1.5.2
-- Rebrands 100% of GTA VI's in-game smartphone — 79 verified app labels via VISE's 1,024-slot
-- VISE::_SET_TEXT_LABEL store (with automatic overflow to vise.gameui.text_override and
-- auto 10-language localization via LOCALIZATION::GET_CURRENT_LANGUAGE),
-- PLUS 48 native .dgtex visual overrides in mods\textures\real-apps\ (36 home/small icons,
-- 4 in-app brand assets & 8 Miami phone wallpapers — 0 picture_bind slots used!).
-- License: MIT

local VERSION = "1.5.2"
local TAG = "[RealAppsVI] "

local ok_cfg, Config = pcall(require, "real_apps_vi_config")
if not ok_cfg or type(Config) ~= "table" then
    vise.log(TAG .. "ERROR: could not load scripts/lib/real_apps_vi_config.luau: " .. tostring(Config))
    return
end

local ok_i18n, I18n = pcall(require, "real_apps_vi_i18n")

local native_hashes: { number } = {}
local gameui_hashes: { number } = {}
local text_done = false

local function set_text_dual(hash: number, text: string): (boolean, string)
    local nat = (vise :: any).native
    if type(nat) == "table" and type(nat.call) == "function" then
        local ok_n, res_n = pcall(nat.call, "VISE::_SET_TEXT_LABEL", "u32,str->b", hash, text)
        if ok_n and res_n == true then
            return true, "native"
        end
    end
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
    local apps_tbl = (Config :: any).apps or {}
    local ext_tbl = (Config :: any).extended_apps or {}
    local compact_labels = ((Config :: any).compact_labels == true)
    local lang = "en"
    if ok_i18n and type(I18n) == "table" and type((I18n :: any).detect_language) == "function" then
        lang = (I18n :: any).detect_language((Config :: any).language)
    end
    local seen: { [number]: boolean } = {}
    local native_count = 0
    local gameui_count = 0
    local failed_count = 0
    local localized_count = 0

    local function apply_table(tbl: any)
        if type(tbl) ~= "table" then return end
        for app_key, entries in pairs(tbl) do
            if enabled[app_key] ~= false and type(entries) == "table" then
                for _, item in ipairs(entries) do
                    local h = item.hash
                    local base_txt = item.text
                    local txt = base_txt
                    if type(base_txt) == "string" and lang ~= "en" and ok_i18n and type(I18n) == "table" then
                        txt = (I18n :: any).translate(base_txt, lang)
                        if txt ~= base_txt then
                            localized_count += 1
                        end
                    end
                    if type(h) == "number" and h ~= 0 and type(txt) == "string" and #txt > 0 and #txt <= 255 and not seen[h] then
                        seen[h] = true
                        local ok, where = set_text_dual(h, txt)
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
                                vise.log(string.format("%sWARN: text failed 0x%08X (%s): %s",
                                    TAG, h, tostring(app_key), tostring(where)))
                            end
                        end
                    end
                end
            end
        end
    end

    apply_table(apps_tbl)
    if not compact_labels then
        apply_table(ext_tbl)
    end

    text_done = true
    vise.log(string.format("%sv%s loaded (lang=%s, %d localized): %d app label(s) overridden (%d native, %d gameui, %d failed)",
        TAG, VERSION, lang, localized_count, native_count + gameui_count, native_count, gameui_count, failed_count))
end

vise.on_tick(function(_dt: number)
    if not text_done then
        apply_text()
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
    vise.log(string.format("%sunloaded: cleared %d native + %d gameui label(s)",
        TAG, #native_hashes, #gameui_hashes))
end)
