--!nonstrict
-- Swipe - Better Relationship 1.5.0-beta, by Luskinha. Picks the language and starts the app (scripts/lib/swipe_app.luau).
-- To choose the language yourself: Swipe > Profile > Language
local GameUI = require("game_ui")
local Helpers = require("vise_helpers")
local NpcDirector = require("npc_director")
-- the game gives its language as a hash: the short name ("en") or the Windows one ("pt-br", "fr-fr", ...)
local CODES = { [0x08659ED8] = "en", [0x742DDC13] = "en", [0xDDF224D2] = "en", [0x2FA33D33] = "en", [0xDD6A9F8B] = "en", [0x091A7C7A] = "en", [0x4EA6040C] = "en", [0x42E5FEE4] = "en", [0x1650935A] = "en", [0x9A3099FC] = "en", [0xD8F72914] = "en", [0xC6D26A6B] = "en", [0xA17EED51] = "en", [0xBA606ACF] = "en", [0xEBC6C2FB] = "en", [0xEECF456C] = "en", [0xAFC3D89A] = "en", [0xCABA3527] = "en", [0xE6ED6ABD] = "en", [0xDCC4DDD7] = "en", [0xF87347AB] = "en", [0x70224ABF] = "en", [0xC15B10C4] = "es", [0x4500CA9A] = "es", [0xA39448F0] = "es", [0xC4064D13] = "es", [0x034C4642] = "es", [0xC5EECB88] = "es", [0x98A308E9] = "es", [0x8547E8CB] = "es", [0x97D8F03D] = "es", [0x3DC27F8A] = "es", [0x6E3D9C33] = "es", [0xEC0E969F] = "es", [0x9AC57502] = "es", [0xB446EDD9] = "es", [0x55C4032C] = "es", [0x5AC9851F] = "es", [0xC26D5A49] = "es", [0x3620ABEA] = "es", [0x603A181C] = "es", [0x51E77B7B] = "es", [0xE0F793F1] = "es", [0xE43A1A7A] = "es", [0xDD3ECFEF] = "es", [0x7FDC03C0] = "es", [0x566F6B97] = "es", [0x1DEDFA5D] = "es", [0x560283B5] = "es", [0x5B7CF369] = "es", [0x79A3D40B] = "es", [0x4E20FDF7] = "es", [0xB341F502] = "es", [0x5A7F0530] = "es", [0x11A1FBA3] = "es", [0x24F3E90E] = "es", [0x25A130AA] = "es", [0x5B1AAF2E] = "es", [0x25E92C48] = "es", [0xBCC4F740] = "pt", [0x6FCDF60B] = "pt", [0xCA775CAC] = "pt", [0x5DEC5368] = "pt", [0xDBC18060] = "pt", [0x97B2C494] = "pt", [0xF1A36B0C] = "pt", [0xBA47BFAD] = "pt", [0xCB77E319] = "pt", [0xA91B1A88] = "pt", [0x75917626] = "pt", [0x195048D1] = "pt", [0xDDFBAFAB] = "pt", [0x9C65EF2B] = "pt", [0x39739C32] = "pt", [0xCEFFB43A] = "pt", [0x7689245F] = "pt", [0x096F445A] = "pt", [0x4B1B60A6] = "pt", [0x07156510] = "pt", [0xAA176149] = "fr", [0xBFEAB481] = "fr", [0xBB542388] = "fr", [0x4760BEF3] = "fr", [0x2D0786ED] = "fr", [0x60DE8ADB] = "fr", [0xDEB6014C] = "fr", [0xC27948C3] = "fr", [0x2F201FBF] = "fr", [0x3A392150] = "fr", [0xD15ECF91] = "fr", [0xDD73691E] = "fr", [0xDF9DFF58] = "fr", [0x73BF145B] = "fr", [0x01BEB59C] = "fr", [0x6B7F14D0] = "fr", [0x243F8C0E] = "fr", [0x7BF4AC91] = "fr", [0xE112CDA9] = "fr", [0xA06CF6CC] = "fr", [0x0001B600] = "fr", [0xADC3B73D] = "fr", [0x64CB58DA] = "de", [0x2FCD635A] = "de", [0x466C13BB] = "de", [0xB8AA75F2] = "de", [0x924E2ED1] = "de", [0x83D211B9] = "de", [0xAAFB5BF4] = "de", [0xDE0C4C14] = "de", [0x81EAE46E] = "de", [0xC9D5B8BD] = "de", [0x68AD11AB] = "de", [0x4897C61A] = "de", [0x16E0B732] = "it", [0x7C717A3D] = "it", [0x5E09BB3E] = "it", [0xFB42F249] = "it", [0x7BE2555E] = "it", [0x85F57482] = "it", [0x673E400C] = "it", [0xED8FE475] = "it", [0x0FFE1DB5] = "pl", [0x659E0E4E] = "pl", [0x696D7DC1] = "pl", [0x83DFB10D] = "pl", [0xA5392CD9] = "pl", [0xCF079985] = "ru", [0xCC6E55BC] = "ru", [0xFFD1874E] = "ru", [0x8156C0E6] = "ru", [0xAEF4954D] = "ru", [0xB0869F31] = "ru", [0xC01D2EE2] = "ru", [0x89E75E52] = "ru", [0xC7D8A30C] = "ru", [0xEF72DCA4] = "ru" }
local TEXTS = {
  en = function() return require("swipe_lang_en") end,
  es = function() return require("swipe_lang_es") end,
  pt = function() return require("swipe_lang_pt") end,
  fr = function() return require("swipe_lang_fr") end,
  de = function() return require("swipe_lang_de") end,
  it = function() return require("swipe_lang_it") end,
  pl = function() return require("swipe_lang_pl") end,
  ru = function() return require("swipe_lang_ru") end,
}
local app, tried = nil, false
local Lx = { all = { { "en", "English" }, { "es", "Español" }, { "pt", "Português" }, { "fr", "Français" }, { "de", "Deutsch" }, { "it", "Italiano" }, { "pl", "Polski" }, { "ru", "Русский" } } }
-- a choice ("auto" or a language) -> the language, and where it came from
local function pick(choice)
  if TEXTS[choice] then return choice, "chosen in the app" end
  local ok, h = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
  local id = if ok and type(h) == "number" then string.format("0x%08X", h) else "unreadable"
  local code = if ok and type(h) == "number" then CODES[h] else nil
  return code or "en", if code then "game language " .. id else "game language " .. id .. " is not one of ours, using English"
end
Lx.pick = pick
local function start(choice)
  local code, why = pick(choice)
  local texts = TEXTS[code]()
  for i, t in ipairs(texts) do Lx[i] = t end
  Lx.choice, Lx.code = choice, code
  for _, l in ipairs(Lx.all) do if l[1] == code then Lx.name = l[2] end end
  Lx.cards = code == "ru"
  Lx.m = if code == "fr" then "Matchs" elseif code == "it" then "Match" elseif code == "pl" then "Matche" elseif code == "ru" then "Матчи" else "Matches"
  Lx.s = if code == "en" then "s" else ""
  require("swipe_app")(Lx, vise, require, GameUI, Helpers, NpcDirector)
  app = Lx
  vise.log("swipe: language " .. code .. " (" .. why .. ")")
end
local function begin()
  local okg, saved = pcall(vise.storage.get, "swipe_lang")
  local choice = if okg and type(saved) == "string" and TEXTS[saved] then saved else "auto"
  local ok, err = pcall(start, choice)
  if not ok then vise.log("swipe: could not start: " .. tostring(err)) end
end
vise.on_tick(function(dt)
  if app then
    app.on_tick(dt)
    if app.want and app.ready() then
      -- another language was chosen: stop the app as a reload would, start it again
      app.want = nil
      local ok, err = pcall(app.on_unload, "language")
      if not ok then vise.log("swipe: language change, closing: " .. tostring(err)) end
      app = nil
      begin()
    end
    return
  end
  if tried then return end
  tried = true
  begin()
end)
vise.ui.on_hud(function()
  if app then app.on_hud() end
end)
vise.on_unload(function(reason)
  if app then app.on_unload(reason) end
end)
