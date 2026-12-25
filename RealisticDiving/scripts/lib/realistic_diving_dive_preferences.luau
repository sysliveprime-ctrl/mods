-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Presentation preferences only. All gameplay values remain in metric units.
local P = { VERSION = 2 }

P.choices = {
    language = { "fr", "en", "de", "it", "es", "pt-BR" },
    controller = { "xbox", "playstation" },
    units = { "metric", "imperial" },
    keyboard = { "azerty", "qwerty" },
    computer_scale = { 75, 100, 125, 150 },
}

local fields = {
    version=true, revision=true, language=true, controller=true, units=true,
    keyboard=true, computer_scale=true, setup_complete=true, guide_completed=true,
}
local allowed = {}
for field, values in pairs(P.choices) do
    allowed[field] = {}
    for _, value in ipairs(values) do allowed[field][value] = true end
end

function P.defaults()
    return {
        version = P.VERSION, revision = 0, language = "fr", controller = "xbox",
        units = "metric", keyboard = "azerty", computer_scale = 100, setup_complete = false, guide_completed = false,
    }
end

function P.validate(value)
    if type(value) ~= "table" then return false, "preferences invalides" end
    if value.version ~= P.VERSION then return false, "version des preferences inconnue" end
    for key in pairs(value) do
        if not fields[key] then return false, "champ de preferences inconnu" end
    end
    local rev = value.revision
    if type(rev) ~= "number" or rev ~= rev or rev < 0 or rev >= 9007199254740990 or rev % 1 ~= 0 then
        return false, "revision invalide"
    end
    if type(value.setup_complete) ~= "boolean" then return false, "etat de configuration invalide" end
    if type(value.guide_completed) ~= "boolean" then return false, "etat du guide invalide" end
    for field, values in pairs(allowed) do
        if value[field] == nil or not values[value[field]] then return false, "choix invalide : " .. field end
    end
    return true
end

-- Version 1 had no guide flag. Validate the converted record before accepting it.
function P.migrate(value)
    if type(value) ~= "table" then return nil end
    if value.version == P.VERSION then return if P.validate(value) then P.copy(value) else nil end
    if value.version ~= 1 or value.guide_completed ~= nil then return nil end
    local converted = {}
    for key, v in pairs(value) do converted[key] = v end
    converted.version, converted.guide_completed = P.VERSION, false
    return if P.validate(converted) then converted else nil
end

function P.equal(a, b)
    if not P.validate(a) or not P.validate(b) then return false end
    for key in pairs(fields) do if a[key] ~= b[key] then return false end end
    return true
end

function P.copy(value)
    local result = {}
    for key in pairs(fields) do result[key] = value[key] end
    return result
end

return P
