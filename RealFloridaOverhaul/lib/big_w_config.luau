--!nonstrict
-- The Big W v1.5.0 - settings. Edit, save, and the bar rebuilds itself while the game runs.

local Config = {}

-- Built-in Fort Lauderdale waterfront locations (switchable anytime in the VISE menu):
--   river: Fort Lauderdale New River / Las Olas waterfront (1:1 Wharf Fort Lauderdale setting — default!).
--   beach: Fort Lauderdale beachfront hotels (Waning Sands), facing the Atlantic Ocean.
Config.presets = {
    river = {
        name = "New River Waterfront (Las Olas)",
        x = 250.0, y = 4382.0, z = 2.6, heading_deg = 105.0,
        floor = 2.62,            -- the bank slopes to the water: the floor lies level with the sidewalk
    },
    beach = {
        name = "Fort Lauderdale Beach",
        x = 625.0, y = 4050.0, z = 4.2, heading_deg = -72.3,
    },
}

-- Where The Wharf stands by default until you switch presets or use "Move The Big W Here".
Config.default_place = Config.presets.river

Config.build_distance = 120.0    -- metres: the bar is built when you come this close...
Config.remove_distance = 160.0   -- ...and removed when you are this far away
Config.custom_models = true      -- The Big W's own turf deck, dock pilings, bar, umbrellas, food trucks & lawn games
Config.guests = true             -- bartender and guests (standing + seated in the VIP lounge, picnic tables & bar)
Config.food_truck = true         -- row of 4 Wharf food trucks/airstreams beside the deck
Config.night_lights = true       -- backlit THE BIG W marquee, string lights & food-truck window glow after dark

-- The radio on the bar plays the station you listened to last in a car, or one the game picks. To always hear the
-- same one, put its number here, for example: Config.radio_station = 0x612945DC
Config.music = true
Config.music_volume = 1.0        -- 0 to 1
Config.speakers = true           -- the big speakers and two more spots play as well, not only the radio on the bar
Config.radio_station = nil

Config.charge_money = true       -- every order costs its price, as at any bar; false: on the house

-- The menu, top to bottom (12 drinks and 12 dishes at most). Jaden serves the drinks, the trucks serve the food.
--   heal: health given back. alcohol: how much it counts toward getting tipsy (0 = none).
Config.menu = {
    { name = "Bluey", note = "bright blue Long Island Iced Tea", price = 18, heal = 60, alcohol = 1.5, kind = "drink", prop = "bigw_bluey", fallback = "prop_am_drinkable_bluelagoon_01a" },
    { name = "Las Olas Mojito", note = "rum, lime, mint", price = 15, heal = 35, alcohol = 1.0, kind = "drink", prop = "prop_am_drinkable_cocktail_mojito_01a", fallback = "prop_am_drink_cocktail_03b" },
    { name = "Wharf Rum Punch", note = "dark rum, pineapple", price = 16, heal = 35, alcohol = 1.0, kind = "drink", prop = "prop_am_drinkable_rumrunner_01a", fallback = "prop_am_drink_cocktail_02a" },
    { name = "Miami Vice Frozen", note = "half colada, half daiquiri", price = 17, heal = 40, alcohol = 1.0, kind = "drink", prop = "prop_am_drinkable_pinacolada_01a", fallback = "prop_am_drink_cocktail_02a" },
    { name = "Green Cup Special", note = "ask the bartender", price = 20, heal = 40, alcohol = 1.5, kind = "drink", prop = "prop_am_drink_cocktail_03b", fallback = "prop_am_drink_cocktail_03a" },
    { name = "Birria Tacos", note = "three, with consome", price = 16, heal = 80, alcohol = 0.0, kind = "food", item = 0x6DBAEA0E },
    { name = "Lobster Roll", note = "warm butter, brioche", price = 28, heal = 100, alcohol = 0.0, kind = "food", item = 0x342C6FB4 },
    { name = "Wood-Fired Pizza", note = "whole pie", price = 22, heal = 100, alcohol = 0.0, kind = "food", item = 0x368F81F6 },
    { name = "Mojo Donuts", note = "warm glazed & guava", price = 10, heal = 50, alcohol = 0.0, kind = "food", item = 0xB8399391 },
    { name = "Ice Water", note = "sobers you up", price = 0, heal = 5, alcohol = -2.0, kind = "drink", prop = "prop_am_drink_cocktail_03a", fallback = "prop_am_drink_cocktail_03c" },
}

-- Tipsy effect: it starts after about two drinks and grows with each one.
Config.tipsy = true
Config.tipsy_from = 2.0          -- alcohol level where the camera starts to sway
Config.tipsy_full = 6.0          -- level of the strongest sway
Config.sober_minutes_per_drink = 1.5

return Config
