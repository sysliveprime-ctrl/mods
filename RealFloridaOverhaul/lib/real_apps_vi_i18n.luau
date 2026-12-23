--!strict
-- Real Apps VI v1.5.0 - Auto 10-Language Localization Module
-- Translates smartphone UI action phrases & labels (FR / ES / DE / PT / IT / PL / RU / JA / KO / ZH)
-- via LOCALIZATION::GET_CURRENT_LANGUAGE while keeping global app brands (Uber, WhatsApp, Instagram,
-- Cash App, ChatGPT, Coinbase, Zillow, Miami Herald) authentic.

local I18n = {}

I18n.LANG_ID_MAP = {
    [0] = "en",
    [1] = "fr",
    [2] = "de",
    [3] = "it",
    [4] = "es",
    [5] = "pt",
    [6] = "pl",
    [7] = "ru",
    [8] = "ko",
    [9] = "zh-tw",
    [10] = "ja",
    [11] = "es",
    [12] = "zh",
}

local T: { [string]: { [string]: string } } = {
    fr = {
        ["Book an Uber"] = "Commander un Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber et taxis",
        ["Open WhatsApp"] = "Ouvrir WhatsApp",
        ["Open in WhatsApp"] = "Ouvrir dans WhatsApp",
        ["WhatsApp message sent."] = "Message WhatsApp envoyé.",
        ["Open Instagram"] = "Ouvrir Instagram",
        ["Open in Instagram"] = "Ouvrir dans Instagram",
        ["Weather Channel"] = "Météo",
        ["Photos"] = "Photos",
        ["Open in Photos"] = "Ouvrir dans Photos",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Photos",
        ["Uber Trips"] = "Courses Uber",
        ["Uber Trips Paid For"] = "Courses Uber payées",
        ["20% off all Uber rides"] = "-20 % sur toutes les courses Uber",
        ["Cash App Earned"] = "Gains Cash App",
        ["Total Cash App Funds Lost"] = "Total fonds Cash App perdus",
        ["Instagram Animals"] = "Animaux Instagram",
    },
    es = {
        ["Book an Uber"] = "Pedir un Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber y taxis",
        ["Open WhatsApp"] = "Abrir WhatsApp",
        ["Open in WhatsApp"] = "Abrir en WhatsApp",
        ["WhatsApp message sent."] = "Mensaje de WhatsApp enviado.",
        ["Open Instagram"] = "Abrir Instagram",
        ["Open in Instagram"] = "Abrir en Instagram",
        ["Weather Channel"] = "El Tiempo",
        ["Photos"] = "Fotos",
        ["Open in Photos"] = "Abrir en Fotos",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Fotos",
        ["Uber Trips"] = "Viajes en Uber",
        ["Uber Trips Paid For"] = "Viajes en Uber pagados",
        ["20% off all Uber rides"] = "20 % de descuento en viajes Uber",
        ["Cash App Earned"] = "Ganado en Cash App",
        ["Total Cash App Funds Lost"] = "Fondos perdidos en Cash App",
        ["Instagram Animals"] = "Animales en Instagram",
    },
    de = {
        ["Book an Uber"] = "Uber buchen",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber & Taxis",
        ["Open WhatsApp"] = "WhatsApp öffnen",
        ["Open in WhatsApp"] = "In WhatsApp öffnen",
        ["WhatsApp message sent."] = "WhatsApp-Nachricht gesendet.",
        ["Open Instagram"] = "Instagram öffnen",
        ["Open in Instagram"] = "In Instagram öffnen",
        ["Weather Channel"] = "Wetter",
        ["Photos"] = "Fotos",
        ["Open in Photos"] = "In Fotos öffnen",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Fotos",
        ["Uber Trips"] = "Uber-Fahrten",
        ["20% off all Uber rides"] = "20 % Rabatt auf alle Uber-Fahrten",
    },
    pt = {
        ["Book an Uber"] = "Pedir um Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber e Táxis",
        ["Open WhatsApp"] = "Abrir WhatsApp",
        ["Open in WhatsApp"] = "Abrir no WhatsApp",
        ["WhatsApp message sent."] = "Mensagem do WhatsApp enviada.",
        ["Open Instagram"] = "Abrir Instagram",
        ["Open in Instagram"] = "Abrir no Instagram",
        ["Weather Channel"] = "Clima",
        ["Photos"] = "Fotos",
        ["Open in Photos"] = "Abrir em Fotos",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Fotos",
        ["Uber Trips"] = "Viagens de Uber",
        ["20% off all Uber rides"] = "20% de desconto em viagens Uber",
    },
    it = {
        ["Book an Uber"] = "Prenota un Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber e Taxi",
        ["Open WhatsApp"] = "Apri WhatsApp",
        ["Open in WhatsApp"] = "Apri in WhatsApp",
        ["WhatsApp message sent."] = "Messaggio WhatsApp inviato.",
        ["Open Instagram"] = "Apri Instagram",
        ["Open in Instagram"] = "Apri in Instagram",
        ["Weather Channel"] = "Meteo",
        ["Photos"] = "Foto",
        ["Open in Photos"] = "Apri in Foto",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Foto",
        ["Uber Trips"] = "Corse Uber",
    },
    pl = {
        ["Book an Uber"] = "Zamów Ubera",
        ["Open WhatsApp"] = "Otwórz WhatsApp",
        ["Open in WhatsApp"] = "Otwórz w WhatsApp",
        ["WhatsApp message sent."] = "Wysłano wiadomość WhatsApp.",
        ["Open Instagram"] = "Otwórz Instagram",
        ["Open in Instagram"] = "Otwórz na Instagramie",
        ["Weather Channel"] = "Pogoda",
        ["Photos"] = "Zdjęcia",
        ["Open in Photos"] = "Otwórz w Zdjęciach",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Zdjęcia",
    },
    ru = {
        ["Book an Uber"] = "Вызвать Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber и такси",
        ["Open WhatsApp"] = "Открыть WhatsApp",
        ["Open in WhatsApp"] = "Открыть в WhatsApp",
        ["WhatsApp message sent."] = "Сообщение WhatsApp отправлено.",
        ["Open Instagram"] = "Открыть Instagram",
        ["Open in Instagram"] = "Открыть в Instagram",
        ["Weather Channel"] = "Погода",
        ["Photos"] = "Фото",
        ["Open in Photos"] = "Открыть в Фото",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ Фото",
        ["Uber Trips"] = "Поездки Uber",
    },
    ja = {
        ["Book an Uber"] = "Uberを配車",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber & タクシー",
        ["Open WhatsApp"] = "WhatsAppを開く",
        ["Open in WhatsApp"] = "WhatsAppで開く",
        ["WhatsApp message sent."] = "WhatsAppメッセージを送信しました。",
        ["Open Instagram"] = "Instagramを開く",
        ["Open in Instagram"] = "Instagramで開く",
        ["Weather Channel"] = "天気",
        ["Photos"] = "写真",
        ["Open in Photos"] = "写真で開く",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ 写真",
        ["Uber Trips"] = "Uber乗車回数",
    },
    ko = {
        ["Book an Uber"] = "Uber 호출",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber 및 택시",
        ["Open WhatsApp"] = "WhatsApp 열기",
        ["Open in WhatsApp"] = "WhatsApp에서 열기",
        ["WhatsApp message sent."] = "WhatsApp 메시지를 보냈습니다.",
        ["Open Instagram"] = "Instagram 열기",
        ["Open in Instagram"] = "Instagram에서 열기",
        ["Weather Channel"] = "날씨",
        ["Photos"] = "사진",
        ["Open in Photos"] = "사진에서 열기",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ 사진",
        ["Uber Trips"] = "Uber 이용 횟수",
    },
    zh = {
        ["Book an Uber"] = "呼叫 Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber 与出租车",
        ["Open WhatsApp"] = "打开 WhatsApp",
        ["Open in WhatsApp"] = "在 WhatsApp 中打开",
        ["WhatsApp message sent."] = "WhatsApp 消息已发送。",
        ["Open Instagram"] = "打开 Instagram",
        ["Open in Instagram"] = "在 Instagram 中打开",
        ["Weather Channel"] = "天气",
        ["Photos"] = "相册",
        ["Open in Photos"] = "在相册中打开",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ 相册",
        ["Uber Trips"] = "Uber 行程",
    },
    ["zh-tw"] = {
        ["Book an Uber"] = "預約 Uber",
        ["~BLIP_APP_TAXI~ Uber & Taxis"] = "~BLIP_APP_TAXI~ Uber 與計程車",
        ["Open WhatsApp"] = "開啟 WhatsApp",
        ["Open in WhatsApp"] = "在 WhatsApp 中開啟",
        ["WhatsApp message sent."] = "已傳送 WhatsApp 訊息。",
        ["Open Instagram"] = "開啟 Instagram",
        ["Open in Instagram"] = "在 Instagram 中開啟",
        ["Weather Channel"] = "天氣",
        ["Photos"] = "相簿",
        ["Open in Photos"] = "在相簿中開啟",
        ["~BLIP_APP_GALLERY~ Photos"] = "~BLIP_APP_GALLERY~ 相簿",
        ["Uber Trips"] = "Uber 行程",
    },
}

function I18n.detect_language(setting: any): string
    if type(setting) == "string" and setting ~= "" and setting ~= "auto" then
        return string.lower(setting)
    end
    local nat = (vise :: any).native
    if type(nat) == "table" and type(nat.call) == "function" then
        local ok, lang_id = pcall(nat.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
        if ok and type(lang_id) == "number" then
            local mapped = I18n.LANG_ID_MAP[lang_id]
            if mapped ~= nil then
                return mapped
            end
        end
    end
    return "en"
end

function I18n.translate(text: string, lang: string): string
    if lang == "en" then
        return text
    end
    local tbl = T[lang]
    if tbl ~= nil then
        local hit = tbl[text]
        if hit ~= nil then
            return hit
        end
    end
    return text
end

return I18n
