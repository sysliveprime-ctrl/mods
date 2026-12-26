-- OneBind 1.0.0: controller input for !!OneBind.asi. OneBind works without this
-- file, by keyboard and mouse only.
local function emit(name, value)
    pcall(vise.events.emit, name, value)
end
local function read(name, signature, ...)
    local ok, value = pcall(vise.native.call, name, signature, ...)
    return if ok then value else nil
end

-- Controller for OneBind: raw buttons go to the plugin, one bit each in
-- the order below, then the left stick's four directions, then the pad's family.
local input = vise.input
if not (input and input.pad_connected) then return end
local PAD = { "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "A", "B", "X", "Y",
    "LB", "RB", "LT", "RT", "LS", "RS", "VIEW", "START" }
local FAMILY = { xbox = 1, dualsense = 2, dualshock = 3, nintendo = 4, generic = 5 }
local padTopic = "onebind.v1.pad"
local pad = { family = 0, checked = 1, sent = -1, age = 0 }
-- Game actions on those buttons, off while the menu is open. From VISE's
-- ui_kit_game.luau (hashes) and status-hud.luau (D-pad names).
local BLOCK = {
    0x4CF871D0, 0x0F39B3D4, 0x972F8D1E, 0xE8342FF2, 0x580C4473, 0xF1301666,
    0xAC4BD4F1, 0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xF84FA74F,
    0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11, 0x7DCA9C75,
    0xB73BCA77, 0xF19BE385, 0x9469BE68, 0xCEE12B50, 0xD0842EDF, 0xF78D7337,
    0x7F8D09B8, 0x9959A6F0, 0xF8982F00, 0xF63A17F9, 0x26A18F47, 0x09A92B8B,
    0xF6BB7378, 0x424BD2D2, 0xFEFAB9B4, 0x63A0D258, 0x65D24C98, 0x22E0F7E7,
    0x9785CE13, 0x889A626F, 0x4D8FB4C1, 0xFDA83190,
}
for _, name in {
    "PHONE_RESPOND", "SCRIPT_PAD_UP", "HUD_QUICK_SELECT_TOGGLE_FLASHLIGHT", "HUD_QUICK_SELECT_AUDIO_UP",
    "GAME_MENU_UP_ALT", "VEH_HEADLIGHT", "VEH_SELECT_NEXT_WEAPON", "VEH_ROOF",
    "VEH_GRAPPLING_HOOK", "VEH_TOGGLE_HOOK_ATTACH", "VEH_TRAIN_DECOUPLE", "VEH_FLY_SELECT_NEXT_WEAPON",
    "VEH_FLY_VERTICAL_FLIGHT_MODE", "SHOP_MENU_RIGHT", "GAME_MENU_INCREASE_AMOUNT", "GAME_MENU_INCREASE_SLIDER",
    "MAP_MENU_RIGHT", "SCRIPT_PAD_RIGHT", "ACTIVITY_SHOW_SCOREBOARD", "HUD_QUICK_SELECT_TRAY_RIGHT",
    "GAME_MENU_RIGHT_ALT", "VEH_INDICATOR_RIGHT", "SCRIPT_PAD_DOWN", "HUD_QUICK_SELECT_AUDIO_DOWN",
    "GAME_MENU_DOWN_ALT", "ITEM_HAND_SWAP", "VEH_NEXT_RADIO", "VEH_SHUFFLE",
    "VEH_TOGGLE_EXTERIOR", "VEH_DRIVE_ASSIST", "SHOP_MENU_LEFT", "GAME_MENU_DECREASE_AMOUNT",
    "GAME_MENU_DECREASE_SLIDER", "MAP_MENU_LEFT", "SCRIPT_PAD_LEFT", "HUD_QUICK_SELECT_TRAY_LEFT",
    "GAME_MENU_LEFT_ALT", "VEH_RADIO_ON_OFF", "WEAPON_HOMING_NEW_TARGET", "VEH_INDICATOR_LEFT",
} do
    table.insert(BLOCK, vise.joaat("INPUT_" .. name))
end
local menuHold = 0
vise.events.on("onebind.v1.menu", function(open)
    menuHold = if open == 1 then 0.6 else 0 -- repeated while it stays open
end)
local function ask(f, ...)
    local ok, value = pcall(f, ...)
    return if ok then value else nil
end
local function padTick(dt)
    pad.checked += dt
    if pad.checked >= 0.5 then
        pad.checked = 0
        pad.family = if ask(input.pad_connected) == true then FAMILY[ask(input.pad_type)] or 5 else 0
    end
    local value = 0
    if pad.family > 0 then
        for i, name in PAD do
            if ask(input.pad_is_down, name) == true then value += 2 ^ (i - 1) end
        end
        local x, y = ask(input.pad_axis, "LX") or 0, ask(input.pad_axis, "LY") or 0
        if math.max(math.abs(x), math.abs(y)) > 0.6 then
            local way = if math.abs(y) >= math.abs(x) then (if y > 0 then 0 else 1) else (if x < 0 then 2 else 3)
            value += 2 ^ (16 + way)
        end
        value += pad.family * 2 ^ 20
    end
    pad.age += dt
    if value ~= pad.sent or pad.age >= 0.5 then
        emit(padTopic, value)
        pad.sent, pad.age = value, 0
    end
    if menuHold > 0 then
        menuHold -= dt
        if pad.family > 0 then
            for _, action in BLOCK do
                read("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
            end
        end
    end
end

vise.on_tick(padTick)
vise.on_unload(function()
    emit(padTopic, 0)
end)
