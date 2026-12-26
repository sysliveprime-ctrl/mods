-- Real Apps VI v1.5.0 - Complete Phone Home Screen Rebrand Configuration
-- Toggle any app on/off below. Save while running to hot-reload.
-- All 48 visual overrides (36 icons + 4 in-app brand assets + 8 Miami wallpapers) load
-- natively via .dgtex in mods\textures\real-apps\ (0 picture_bind slots, 0 out_of_memory!).
-- All 79 text labels use VISE's dedicated 1,024-slot VISE::_SET_TEXT_LABEL store (with gameui fallback)
-- and support Auto 10-Language Localization via LOCALIZATION::GET_CURRENT_LANGUAGE.

local Config = {}

Config.language = "auto"      -- "auto" detects GTA VI's active language, or force "en", "fr", "es", "de", "pt", "it", "pl", "ru", "ja", "ko", "zh", "zh-tw"
Config.compact_labels = false -- false = all 79 phone labels (default via 1,024-slot native store!) | true = 54 core labels

Config.enabled = {
    -- Core Social, Rideshare, Messaging, Payments & AI (v1.0 - v1.1)
    uber = true,       -- RydeMe -> Uber
    cashapp = true,    -- BuckMe -> Cash App
    whatsapp = true,   -- WhatUp -> WhatsApp
    instagram = true,  -- Snapmatic -> Instagram
    chatgpt = true,    -- WAiNK -> ChatGPT
    -- Complete Phone Home Screen Expansion (v1.2)
    weather = true,    -- Weather -> Weather Channel
    news = true,       -- News / Weazel News -> Miami Herald
    maps = true,       -- Map -> Google Maps icon
    photos = true,     -- Gallery -> Photos (iOS rainbow flower)
    camera = true,     -- Camera -> Pro Camera icon
    fitness = true,    -- Fitness -> Apple Fitness rings icon
    tinder = true,     -- Dating -> Tinder icon
    coinbase = true,   -- DacityCoin -> Coinbase
    zillow = true,     -- Vice City Real Estate -> Zillow
    aaa = true,        -- Scooter Bros -> AAA Roadside
    reminders = true,  -- Reminders -> iOS Reminders icon
    phone = true,      -- Contacts/Phone -> Glossy iOS Phone icon
    settings = true,   -- Settings -> Metallic iOS Precision Gear icon
}

-- Core App Titles & Primary Prompts (54 verified hashes — always active)
Config.apps = {
    -- RydeMe -> Uber (5 core)
    uber = {
        { hash = 0x2AA4BEB8, text = "Uber", orig = "RydeMe" },
        { hash = 0x603D2DCF, text = "Uber", orig = "RydeMe" },
        { hash = 0x78BD0218, text = "Uber", orig = "RydeMe" },
        { hash = 0xD6BAEA7D, text = "Book an Uber", orig = "Book a RydeMe" },
        { hash = 0x5EA28566, text = "~BLIP_APP_TAXI~ Uber & Taxis", orig = "~BLIP_APP_TAXI~ RydeMe & Taxis" },
    },
    -- BuckMe -> Cash App (5 core)
    cashapp = {
        { hash = 0x507D7316, text = "Cash App", orig = "BuckMe" },
        { hash = 0x657D1C6D, text = "Cash App", orig = "BuckMe" },
        { hash = 0x7FF52330, text = "Cash App", orig = "BuckMe" },
        { hash = 0xCD5A5627, text = "Cash App", orig = "BuckMe" },
        { hash = 0xE7149948, text = "Cash App", orig = "BuckMe" },
    },
    -- WhatUp -> WhatsApp (17 core)
    whatsapp = {
        { hash = 0x0B981EB8, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x0BDCC349, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x0D291C77, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x2017EB6A, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x26AEB1E5, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x32ED6F78, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x34C28D7E, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x4F3FF967, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x50174756, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x85991D64, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x9694A80E, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0xAFB350CD, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0xB5CAA4DE, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0xE56D0467, text = "WhatsApp", orig = "WhatUp" },
        { hash = 0x728A2DAC, text = "Open WhatsApp", orig = "Open WhatUp" },
        { hash = 0x160EB246, text = "Open in WhatsApp", orig = "Open in WhatUp" },
        { hash = 0x2F7C3C18, text = "WhatsApp message sent.", orig = "WhatUp message sent." },
    },
    -- Snapmatic -> Instagram (4 core)
    instagram = {
        { hash = 0x05D93905, text = "Instagram", orig = "Snapmatic" },
        { hash = 0x34B5A344, text = "Instagram", orig = "Snapmatic" },
        { hash = 0x543D4174, text = "Open Instagram", orig = "Open Snapmatic" },
        { hash = 0x3E5F0C51, text = "Open in Instagram", orig = "Open in Snapmatic" },
    },
    -- WAiNK -> ChatGPT (5 core)
    chatgpt = {
        { hash = 0x037D2F90, text = "ChatGPT", orig = "WAiNK" },
        { hash = 0x4B0C05D9, text = "ChatGPT", orig = "WAiNK" },
        { hash = 0x58AE89A5, text = "ChatGPT", orig = "WAiNK" },
        { hash = 0xBC92A1E4, text = "ChatGPT", orig = "WAiNK" },
        { hash = 0xF7BD72DC, text = "~BLIP_APP_AI_ASSISTANT~ ChatGPT", orig = "~BLIP_APP_AI_ASSISTANT~ WAiNK" },
    },
    -- Weather -> Weather Channel (2 core)
    weather = {
        { hash = 0x6D09E55D, text = "Weather Channel", orig = "Weather" },
        { hash = 0x5A900898, text = "Weather Channel", orig = "Weather App" },
    },
    -- News / Weazel News -> Miami Herald (3 core)
    news = {
        { hash = 0x50F26D82, text = "Miami Herald", orig = "News" },
        { hash = 0x5E481FAC, text = "Miami Herald", orig = "News App" },
        { hash = 0x40E10ECE, text = "Miami Herald", orig = "Weazel News" },
    },
    -- Gallery -> Photos (5 core)
    photos = {
        { hash = 0x68F8F1BC, text = "Photos", orig = "Gallery" },
        { hash = 0x82EE0DB3, text = "Photos", orig = "Gallery" },
        { hash = 0xF60827C7, text = "Photos", orig = "Gallery App" },
        { hash = 0x28580B82, text = "Open in Photos", orig = "Open in Gallery" },
        { hash = 0xD89C4291, text = "~BLIP_APP_GALLERY~ Photos", orig = "~BLIP_APP_GALLERY~ Gallery" },
    },
    -- DacityCoin -> Coinbase (2 core)
    coinbase = {
        { hash = 0xD53BBA1A, text = "Coinbase", orig = "DacityCoin" },
        { hash = 0x916E99DF, text = "Coinbase", orig = "DacityCoin App" },
    },
    -- Vice City Real Estate -> Zillow (3 core)
    zillow = {
        { hash = 0x03455954, text = "Zillow", orig = "Vice City Real Estate" },
        { hash = 0xBDE010D8, text = "Zillow", orig = "Vice City Real Estate" },
        { hash = 0xD6A63FC6, text = "Zillow", orig = "Vice City Real Estate" },
    },
    -- Scooter Bros -> AAA Roadside (3 core)
    aaa = {
        { hash = 0x691E6786, text = "AAA Roadside", orig = "Scooter Bros" },
        { hash = 0x90E1654F, text = "AAA Roadside", orig = "Scooter Bros" },
        { hash = 0xA35B1CFC, text = "~BLIP_APP_VEHICLE_MANAGEMENT~ AAA Roadside", orig = "~BLIP_APP_VEHICLE_MANAGEMENT~ Scooter Bros" },
    },
}

-- Extended Stats & Tutorial Sentences (25 hashes — auto-enabled if compact_labels = false)
Config.extended_apps = {
    uber = {
        { hash = 0xA5447B7B, text = "Uber Trips", orig = "RydeMe Trips" },
        { hash = 0x4511A5CD, text = "Uber Trips Paid For", orig = "RydeMe Trips Paid For" },
        { hash = 0x6F5D7253, text = "20% off all Uber rides", orig = "20% off all RydeMe journeys" },
        { hash = 0xDDC7283B, text = "You can use the ~b~Uber~b~ app ~BLIP_APP_TAXI~ to order a ride.", orig = "You can use the ~b~RydeMe~b~ app ~BLIP_APP_TAXI~ to order a ride." },
    },
    cashapp = {
        { hash = 0x084A7955, text = "Cash App Earned", orig = "BuckMe Earned" },
        { hash = 0xB011A8DF, text = "Cash App Earned", orig = "BuckMe Earned" },
        { hash = 0x478A484E, text = "Total Cash App Funds Lost", orig = "Total BuckMe Funds Lost" },
        { hash = 0x2BF49BCB, text = "Complete the Cash App Offer", orig = "Complete the BuckMe Offer" },
        { hash = 0xC4FB7318, text = "Complete the Cash App Offer", orig = "Complete the BuckMe Offer" },
        { hash = 0x23E56D11, text = "Cash App Family Savings Account Deposits", orig = "BuckMe Family Savings Account Deposits" },
        { hash = 0x299E374B, text = "Cash App Family Savings Account Interest", orig = "BuckMe Family Savings Account Interest" },
        { hash = 0x43F70218, text = "Cash App Tier: Buckin' Broke", orig = "BuckMe Tier: Buckin' Broke" },
        { hash = 0x2FB35991, text = "Cash App Tier: Decently Bucked", orig = "BuckMe Tier: Decently Bucked" },
        { hash = 0x0B31908E, text = "Cash App Tier: Rich as Buck", orig = "BuckMe Tier: Rich as Buck" },
        { hash = 0x1652A148, text = "You've hit your Cash App ~BLIP_APP_PAYMENT~ account balance limit.", orig = "You've hit your BuckMe ~BLIP_APP_PAYMENT~ account balance limit." },
        { hash = 0x1B1B3789, text = "Make room in your Cash App ~BLIP_APP_PAYMENT~ account to receive the full payment.", orig = "Make room in your BuckMe ~BLIP_APP_PAYMENT~ account to receive the full payment." },
        { hash = 0x45C13AF4, text = "Deposit some pocket or stashed cash into your Cash App account at an ATM.", orig = "Deposit some pocket or stashed cash into your BuckMe account at an ATM." },
        { hash = 0xAC3043FA, text = "Deposit some pocket or stashed cash into your Cash App account at an ATM.", orig = "Deposit some pocket or stashed cash into your BuckMe account at an ATM." },
        { hash = 0x01441537, text = "Complete the introductory Cash App offer to increase your balance limit.", orig = "Complete the introductory BuckMe offer to increase your balance limit." },
        { hash = 0xA7F81E3C, text = "Complete the introductory Cash App offer to increase your balance limit.", orig = "Complete the introductory BuckMe offer to increase your balance limit." },
    },
    instagram = {
        { hash = 0xA08F7ED2, text = "Instagram Animals", orig = "Snapmatic Animals" },
    },
    chatgpt = {
        { hash = 0xB01EB973, text = "ChatGPT IT", orig = "WAiNK IT" },
        { hash = 0xF375E1F2, text = "ChatGPT Location", orig = "WAiNK Location" },
        { hash = 0x47B73E78, text = "ChatGPT Locations", orig = "WAiNK Locations" },
    },
    aaa = {
        { hash = 0x7BDF3962, text = "AAA Roadside Updated ~BLIP_APP_VEHICLE_MANAGEMENT~", orig = "Scooter Bros Updated ~BLIP_APP_VEHICLE_MANAGEMENT~" },
    },
}

-- Verified GTA VI 1.0.2.1 stock phone icon asset keys (from data/ttdb/ui/ttdb_ui.ttpf)
-- All 16 stock phone apps override both their 128x128 home-screen tile icon and 64x64 small header/notification icon (32 icons total).
Config.icons = {
    uber = {
        { asset_key = "0xDA894B11C537CEA3", file = "real_apps_vi_icons/uber.png",            name = "real_apps_vi_uber" },
        { asset_key = "0x5258A6679AD39175", file = "real_apps_vi_icons/uber_small.png",      name = "real_apps_vi_uber_small" },
    },
    cashapp = {
        { asset_key = "0x156F0D13148B5B28", file = "real_apps_vi_icons/cashapp.png",         name = "real_apps_vi_cashapp" },
        { asset_key = "0xB0D6B9AC7C0A906E", file = "real_apps_vi_icons/cashapp_small.png",   name = "real_apps_vi_cashapp_small" },
    },
    whatsapp = {
        { asset_key = "0xCD6D915AFE40B53A", file = "real_apps_vi_icons/whatsapp.png",        name = "real_apps_vi_whatsapp" },
        { asset_key = "0x3656CF6A2E116706", file = "real_apps_vi_icons/whatsapp_small.png",  name = "real_apps_vi_whatsapp_small" },
    },
    instagram = {
        { asset_key = "0x2F76EE0DE2C140A5", file = "real_apps_vi_icons/instagram.png",       name = "real_apps_vi_instagram" },
        { asset_key = "0x7F9823C73700F193", file = "real_apps_vi_icons/instagram_small.png", name = "real_apps_vi_instagram_small" },
    },
    chatgpt = {
        { asset_key = "0xF697BDD61881D527", file = "real_apps_vi_icons/chatgpt.png",         name = "real_apps_vi_chatgpt" },
        { asset_key = "0x6F2F359F5D2F6DF1", file = "real_apps_vi_icons/chatgpt_small.png",   name = "real_apps_vi_chatgpt_small" },
    },
    weather = {
        { asset_key = "0x45259314ED0862B0", file = "real_apps_vi_icons/weather.png",         name = "real_apps_vi_weather" },
        { asset_key = "0xD313AEBDA770FF1A", file = "real_apps_vi_icons/weather_small.png",   name = "real_apps_vi_weather_small" },
    },
    news = {
        { asset_key = "0x7B83E24910C3369E", file = "real_apps_vi_icons/news.png",            name = "real_apps_vi_news" },
        { asset_key = "0xC84816F912EEDCB5", file = "real_apps_vi_icons/news_small.png",      name = "real_apps_vi_news_small" },
    },
    maps = {
        { asset_key = "0x4294EAA5DFFA421F", file = "real_apps_vi_icons/maps.png",            name = "real_apps_vi_maps" },
        { asset_key = "0xA6E26E2C18026376", file = "real_apps_vi_icons/maps_small.png",      name = "real_apps_vi_maps_small" },
    },
    photos = {
        { asset_key = "0xFBC21C2FEC307055", file = "real_apps_vi_icons/photos.png",          name = "real_apps_vi_photos" },
        { asset_key = "0xD569E67C3F0A4929", file = "real_apps_vi_icons/photos_small.png",    name = "real_apps_vi_photos_small" },
    },
    camera = {
        { asset_key = "0xC25D6A6B7CA1E49F", file = "real_apps_vi_icons/camera.png",          name = "real_apps_vi_camera" },
        { asset_key = "0x6182BAD3FA62F297", file = "real_apps_vi_icons/camera_small.png",    name = "real_apps_vi_camera_small" },
    },
    fitness = {
        { asset_key = "0x69DAF42E4BEC0869", file = "real_apps_vi_icons/fitness.png",         name = "real_apps_vi_fitness" },
        { asset_key = "0xD7E778CFD1CD7B40", file = "real_apps_vi_icons/fitness_small.png",   name = "real_apps_vi_fitness_small" },
    },
    tinder = {
        { asset_key = "0xA846CC4AAF2D03F0", file = "real_apps_vi_icons/tinder.png",          name = "real_apps_vi_tinder" },
        { asset_key = "0x60E26F6510AE41BF", file = "real_apps_vi_icons/tinder_small.png",    name = "real_apps_vi_tinder_small" },
    },
    coinbase = {
        { asset_key = "0x59F80CD85776D231", file = "real_apps_vi_icons/coinbase.png",        name = "real_apps_vi_coinbase" },
        { asset_key = "0x6E133476D9E05D34", file = "real_apps_vi_icons/coinbase_small.png",  name = "real_apps_vi_coinbase_small" },
    },
    zillow = {
        { asset_key = "0x60DED01BD56F4A89", file = "real_apps_vi_icons/zillow.png",          name = "real_apps_vi_zillow" },
        { asset_key = "0xA7216D3FD3F95729", file = "real_apps_vi_icons/zillow_small.png",    name = "real_apps_vi_zillow_small" },
    },
    aaa = {
        { asset_key = "0x45A89A7F0A26424B", file = "real_apps_vi_icons/aaa.png",             name = "real_apps_vi_aaa" },
        { asset_key = "0x8430F86271A0AD2D", file = "real_apps_vi_icons/aaa_small.png",       name = "real_apps_vi_aaa_small" },
    },
    reminders = {
        { asset_key = "0x246AC175D94E4D38", file = "real_apps_vi_icons/reminders.png",       name = "real_apps_vi_reminders" },
        { asset_key = "0xA40F6B14BBB6E725", file = "real_apps_vi_icons/reminders_small.png", name = "real_apps_vi_reminders_small" },
    },
    phone = {
        { asset_key = "0x904F71E17BE02FFC", file = "real_apps_vi_icons/phone.png",           name = "real_apps_vi_phone" },
        { asset_key = "0x2653EA1B8EC17E33", file = "real_apps_vi_icons/phone_small.png",     name = "real_apps_vi_phone_small" },
    },
    settings = {
        { asset_key = "0x6FC7906F07CE87BA", file = "real_apps_vi_icons/settings.png",        name = "real_apps_vi_settings" },
        { asset_key = "0xC6405EC1DB475269", file = "real_apps_vi_icons/settings_small.png",  name = "real_apps_vi_settings_small" },
    },
}

-- Custom In-App Splash Screens, Tiled Backgrounds & Mini HUD Icons (0 text slots used!)
Config.inapp_assets = {
    cashapp = {
        { asset_key = "0x402CF0E3091E8C12", file = "real_apps_vi_icons/cashapp_bg.png",      name = "real_apps_vi_cashapp_bg" },      -- payment_bg (1024x1024 emerald $ background)
        { asset_key = "0x2EF3AC1CFEFF1484", file = "real_apps_vi_icons/cashapp_mini.png",    name = "real_apps_vi_cashapp_mini" },    -- cash_type_payment_app (64x64 HUD $)
    },
    coinbase = {
        { asset_key = "0x326332501E829C22", file = "real_apps_vi_icons/coinbase_splash.png", name = "real_apps_vi_coinbase_splash" }, -- crypto_splash (512x1024 Coinbase splash)
    },
    aaa = {
        { asset_key = "0xB4D73C63634DC0F8", file = "real_apps_vi_icons/aaa_badge.png",       name = "real_apps_vi_aaa_badge" },       -- scooter bros in-app avatar (128x128)
    },
}

-- Custom Miami Vice Sunset & Brickell Skyline Phone Wallpapers (replaces stock abstract/bokeh wallpapers; toggle via Config.wallpapers_enabled)
Config.wallpapers = {
    { asset_key = "0xE165444BE32F36AD", file = "real_apps_vi_icons/wp_miami_sunset.png", name = "real_apps_vi_wp_sunset_1" },
    { asset_key = "0x051AB219C911B857", file = "real_apps_vi_icons/wp_miami_sunset.png", name = "real_apps_vi_wp_sunset_2" },
    { asset_key = "0x2754C78C4A0D308D", file = "real_apps_vi_icons/wp_vice_neon.png",    name = "real_apps_vi_wp_neon_1" },
    { asset_key = "0xB119B9E37B706912", file = "real_apps_vi_icons/wp_vice_neon.png",    name = "real_apps_vi_wp_neon_2" },
    { asset_key = "0x68C27CEE5AD6DE04", file = "real_apps_vi_icons/wp_miami_sunset.png", name = "real_apps_vi_wp_sunset_3" },
    { asset_key = "0xB7DD21803A78E96A", file = "real_apps_vi_icons/wp_vice_neon.png",    name = "real_apps_vi_wp_neon_3" },
    { asset_key = "0x7B06721C79854198", file = "real_apps_vi_icons/wp_miami_sunset.png", name = "real_apps_vi_wp_sunset_4" },
    { asset_key = "0x87E7EB0953988ECD", file = "real_apps_vi_icons/wp_vice_neon.png",    name = "real_apps_vi_wp_neon_4" },
}

return Config
