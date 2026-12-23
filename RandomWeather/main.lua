-- Random Weather for ViceMenu (ViceHook 0.12.0 or newer): every few game hours the weather is replaced by one picked
-- at random. The Lua twin of the PengVIn mod of the same name; the choosing is the same.
-- shortcut: sets the weather with the game's own script native, so a mission's scripted weather can be replaced
-- outside cutscenes; needs a "mission running" native that this build's table does not name.

-- label, the game's name, group (1 fair, 2 wet, 3 severe, 4 rare), roughness 0 (sunny) to 9 (hurricane), and which
-- looks exist: bit 0 the plain one, then winter, spring, summer, autumn (SUFFIX).
local W = {
  {"High pressure", "am_highpressure", 1, 0, 31},
  {"High pressure, cool", "am_highpressure_cool", 1, 0, 1},
  {"Sunny", "am_sunny", 1, 0, 31},
  {"Clear", "am_clear", 1, 0, 31},
  {"Clear, cool", "am_clear_cool", 1, 0, 25},
  {"Scattered clouds", "am_scattered_clouds", 1, 1, 31},
  {"Cloudy", "am_clouds", 1, 2, 29},
  {"Mixed", "am_mixed", 1, 2, 31},
  {"Mixed, heavy", "am_mixed_heavy", 1, 3, 25},
  {"Bright overcast", "am_overcast_bright", 1, 2, 31},
  {"Light overcast", "am_overcast_light", 1, 3, 1},
  {"Overcast", "am_overcast", 1, 3, 25},
  {"Haze", "am_haze", 1, 1, 25},
  {"Haze, cool", "am_haze_cool", 1, 1, 9},
  {"Heavy haze", "am_veryhaze", 1, 2, 9},
  {"Misty", "am_misty", 2, 2, 23},
  {"Patchy mist", "am_patchymist", 2, 2, 23},
  {"Fog", "am_fog", 2, 3, 23},
  {"Dense fog", "am_veryfoggy", 2, 4, 23},
  {"Sea fog", "am_seafog", 2, 3, 23},
  {"Drizzle", "am_drizzle", 2, 3, 31},
  {"Shower", "am_shower", 2, 4, 31},
  {"Clearing shower", "am_shower_clear", 2, 3, 28},
  {"Mixed shower", "am_shower_mixed", 2, 4, 28},
  {"Heavy mixed shower", "am_shower_mixedh", 2, 4, 28},
  {"Thin shower", "am_shower_thin", 2, 3, 28},
  {"Thick shower", "am_shower_thick", 2, 5, 28},
  {"Convection", "am_convection", 2, 4, 31},
  {"Rain", "am_rain", 2, 5, 29},
  {"Heavy shower", "am_heavyshowera", 3, 5, 25},
  {"Long heavy shower", "am_heavyshowerb", 3, 6, 25},
  {"Heavy rain", "am_heavyrain", 3, 6, 29},
  {"Thunder", "am_thunder", 3, 6, 25},
  {"Thick thunder", "am_thunder_thick", 3, 7, 24},
  {"Lightning", "am_thunder_lightning", 3, 7, 25},
  {"Thunderstorm", "am_thunder_storm", 3, 7, 25},
  {"Tropical storm", "am_tropical_storm", 3, 8, 25},
  {"Hurricane", "am_hurricane", 3, 9, 17},
  {"Sandstorm", "sandstorm", 4, 5, 1},
  {"Hail", "hail", 4, 6, 1},
}
local SUFFIX = {"", "_w", "_sp", "_su", "_au"}
local EVERY = {"1 game hour", "2 game hours", "3 game hours", "6 game hours", "12 game hours"}
local EVERY_HOURS = {1, 2, 3, 6, 12}
local MIXES = {"Anything, equally likely", "Balanced", "Mostly fair", "Stormy"}
local MIX_WEIGHTS = {{1, 1, 1, 1}, {6, 4, 2, 1}, {10, 3, 1, 0}, {2, 4, 6, 1}}  -- per group
local FLOWS = {"Natural: drifts a few steps at a time", "Wild: anything can follow"}
local TIMINGS = {"Varied: half to double the time", "Exact"}
local SEASONS = {"Any season's look", "Plain only", "Winter", "Spring", "Summer", "Autumn"}
local BLENDS = {"At once", "15 seconds", "30 seconds", "60 seconds", "2 minutes"}
local BLEND_SECONDS = {0, 15, 30, 60, 120}
local NEAR = {6, 6, 3, 1}  -- natural flow: how likely a weather 0, 1, 2, 3 roughness steps away is; further: never

local cfg = vh.settings({
  {key = "on", label = "Random weather", default = true},
  {key = "every", label = "Change every", default = EVERY[2], options = EVERY},
  {key = "mix", label = "Mix", default = MIXES[1], options = MIXES},
  {key = "flow", label = "Flow", default = FLOWS[1], options = FLOWS},
  {key = "timing", label = "Timing", default = TIMINGS[1], options = TIMINGS},
  {key = "season", label = "Seasonal looks", default = SEASONS[1], options = SEASONS},
  {key = "blend", label = "Change over", default = BLENDS[3], options = BLENDS},
  {key = "clock", label = "Follow the time of day", default = true},
  {key = "wind", label = "Wind follows the weather", default = true},
  {key = "warn", label = "Storm warning", default = true},
  {key = "start", label = "Change when the game starts", default = true},
  {key = "say", label = "Say the new weather", default = true},
})

local function index(list, value) for i, v in ipairs(list) do if v == value then return i end end return 1 end

-- The looks of weather i the season setting (1 any, 2 plain only, 3 to 6 one season) allows, as a bit mask; a season
-- the weather has no look for falls back to the plain look.
local function looks(i, season)
  local all = W[i][5]
  if season == 1 then return all end
  if season == 2 then return all & 1 end
  local bit = 1 << (season - 2)
  return (all & bit) ~= 0 and bit or (all & 1)
end

-- How much the clock favours weather i (2 is neutral): mist and fog belong to the night and the morning, thunder and
-- convection to the afternoon and evening. No hour: the clock does not matter.
local function by_hour(i, hour)
  local name = W[i][2]
  if not hour then return 2 end
  if name:find("mist") or name:find("fog") then
    return hour >= 3 and hour <= 9 and 6 or hour >= 11 and hour <= 18 and 1 or 2
  elseif name:find("thunder") or name:find("convection") then
    return hour >= 13 and hour <= 20 and 5 or 2
  end
  return 2
end

-- The weather and its look (an index into SUFFIX): by the mix's weights, never `last` again, only weathers with a
-- look the season allows. With `natural`, weathers close to `last` in roughness are far more likely and those more
-- than three steps away are left out. rnd(n) gives a whole number from 0 to n - 1.
local function pick(mix, natural, season, hour, last, rnd)
  local function weight(i, nat)
    local near = 1
    if last == i then near = 0
    elseif last and nat then near = NEAR[math.abs(W[i][4] - W[last][4]) + 1] or 0 end
    if looks(i, season) == 0 then return 0 end
    return MIX_WEIGHTS[mix][W[i][3]] * near * by_hour(i, hour)
  end
  local function total(nat) local t = 0 for i = 1, #W do t = t + weight(i, nat) end return t end
  -- a mix that leaves nothing near enough falls back to any weather of the mix
  natural = natural and total(true) > 0
  local left, chosen = rnd(math.max(1, total(natural))), 1
  for i = 1, #W do
    local w = weight(i, natural)
    if left < w then chosen = i break end
    left = left - w
  end
  local mask, bits = math.max(1, looks(chosen, season)), {}
  for b = 0, 4 do if (mask & (1 << b)) ~= 0 then bits[#bits + 1] = b + 1 end end
  return chosen, bits[rnd(#bits) + 1]
end

-- Game hours until the next change: `every`, or with `varied` anything from half of it to double (at least one).
-- Rough weather (6 and up: heavy rain, thunder, storms) passes in half the time.
local function wait(every, varied, rough, rnd)
  if rough >= 6 then every = math.max(1, every // 2) end
  if not varied then return math.max(1, every) end
  local lo, hi = math.max(1, every // 2), math.max(1, every * 2)
  return lo + rnd(hi - lo + 1)
end

-- Wind in m/s: about 1 to 2 when calm, up to about 15 in a hurricane. u is 0 to 1.
local function wind(rough, u)
  local base = 1 + 1.2 * math.max(0, math.min(9, rough))
  return base + u * (1 + base * 0.2)
end

-- Whether to warn: the forecast is rough (7 or more), rougher than now, and at most one game hour away.
local function warns(next_rough, now_rough, hours_left) return next_rough >= 7 and next_rough > now_rough and hours_left <= 1 end

-- The game's name hash (joaat of the lower-case name).
local function joaat(s)
  local h = 0
  for i = 1, #s do
    h = (h + s:lower():byte(i)) & 0xFFFFFFFF
    h = (h + (h << 10)) & 0xFFFFFFFF
    h = h ~ (h >> 6)
  end
  h = (h + (h << 3)) & 0xFFFFFFFF
  h = h ~ (h >> 11)
  return (h + (h << 15)) & 0xFFFFFFFF
end

local function rnd(n) return math.random(0, n - 1) end

local said = {}
-- A native by name; on an error, says so once and gives `default`.
local function native(default, name, ...)
  local ok, value = pcall(vh.native, name, ...)
  if ok then return value end
  if not said[name] then said[name] = true vh.log("goes on without " .. name .. ": " .. tostring(value)) end
  return default
end

local last, wait_h, pending, hold, forecast, warned, windy  -- forecast: {weather, look, the settings it was drawn under}
local seen_hour, passed = nil, 0

-- Counts game hours as the clock's hour changes; true when `every` have passed (and at the first hour seen when
-- at_start). A clock set by hand counts as one hour.
local function due(hour, every, at_start)
  if seen_hour == nil then seen_hour = hour return at_start end
  if seen_hour == hour then return false end
  seen_hour, passed = hour, passed + 1
  if passed >= math.max(1, every) then passed = 0 return true end
  return false
end
local function left(every) return math.max(1, every - passed) end

local page = vh.page("Random Weather")
page:action("Change the weather now", function() pending = true end)
page:action("Weather forecast", function()
  local now = last and W[last][1] or "the game's own"
  local nxt = forecast and W[forecast[1]][1] or "?"
  local when = hold and "held" or string.format("in about %d game hours", left(wait_h or 1))
  vh.notify(string.format("Weather now: %s. Next: %s, %s", now, nxt, when))
end)
page:action("Hold or release the weather", function()
  hold = not hold
  vh.notify(hold and "Weather held" or "Weather released")
end)

vh.on_frame(function()
  local hour = native(nil, "CLOCK::GET_CLOCK_HOURS")
  if not hour then return end
  local every = EVERY_HOURS[index(EVERY, cfg.every)]
  local varied = cfg.timing == TIMINGS[1]
  local rough = last and W[last][4] or 0
  wait_h = wait_h or wait(every, varied, rough, rnd)
  -- the forecast: drawn ahead for the hour it is due, and again when a setting it depends on changes
  local season = index(SEASONS, cfg.season)
  local sig = cfg.mix .. "|" .. cfg.flow .. "|" .. season .. "|" .. tostring(cfg.clock)
  if not forecast or forecast[3] ~= sig then
    local at = cfg.clock and (hour + left(wait_h)) % 24 or nil
    local i, look = pick(index(MIXES, cfg.mix), cfg.flow == FLOWS[1], season, at, last, rnd)
    forecast, warned = {i, look, sig}, false
  end
  if not warned and cfg.on and not hold and cfg.warn and warns(W[forecast[1]][4], rough, left(wait_h)) then
    warned = true
    vh.notify("Storm warning: " .. W[forecast[1]][1]:lower() .. " within the hour")
  end
  -- the wind is given back once when the setting or the mod is turned off: a negative speed is the game's own again
  if windy and not (cfg.on and cfg.wind) then
    windy = false
    native(nil, "MISC::SET_WIND_SPEED", -1.0)
  end
  if due(hour, wait_h, cfg.start) and cfg.on and not hold then pending = true end
  if not pending then return end
  -- a scene keeps its own weather (the first is the game's "a cutscene is playing", unnamed in this table)
  if native(false, "AUDIO::_0x5729033625EDA6F2") or native(false, "CAM::IS_SCREEN_FADED_OUT") then return end
  pending = false
  local i, look = forecast[1], forecast[2]
  forecast, last = nil, i
  wait_h = wait(every, varied, W[i][4], rnd)
  local name = W[i][2] .. SUFFIX[look]
  local blend = BLEND_SECONDS[index(BLENDS, cfg.blend)]
  -- (name hash, true, true, blend over time, its seconds, false, false): as the PengVIn mod passes them
  local ok, why = pcall(vh.native, "MISC::SET_WEATHER_TYPE", joaat(name), true, true, blend > 0, blend + 0.0, false, false)
  if not ok then
    if not said.set then said.set = true vh.log("the weather could not be set: " .. tostring(why)) end
    return
  end
  local speed = -1
  if cfg.on and cfg.wind then
    speed = wind(W[i][4], math.random())
    windy = true
    native(nil, "MISC::SET_WIND_SPEED", speed)
  end
  vh.log(string.format("weather set to %s (%s) at %02dh over %d s, wind %.0f m/s, next in %d game hours", W[i][1], name, hour, blend, speed, wait_h))
  if cfg.say then vh.notify("Weather: " .. W[i][1]) end
end)

-- for the tests
if RANDOM_WEATHER_TEST then
  RANDOM_WEATHER_TEST.logic = {W = W, looks = looks, by_hour = by_hour, pick = pick, wait = wait, wind = wind, warns = warns, joaat = joaat}
end
