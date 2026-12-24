--!nonstrict
-- Dirty Work: снять одежду с того, кого убил или вырубил, и притворяться одним из них.
--   Меняется только одежда: лицо, волосы, кожа и татуировки остаются игрока. Только одного пола.
--   Форма полиции: копы игнорируют, одна-две звезды срезаются, полицейские машины открываются,
--   запертые двери в полицейских зданиях открываются. Одежда охраны и банды позволяет подойти к этим бандам на контрактах.
--   Маскировка тает, когда стреляешь или набиваешь звёзды, восстанавливается пока ведёшь себя тихо, и срывается на нуле.
local DATA = require("dirty_work_data")
local D = { kind = nil, label = nil, cover = 100, blown = false, status = nil }

local BODY = { "head", "heads", "hair", "hairstyles", "teeth", "eyes", "skin", "mouth", "beard", "beards", "facial_hair", "eyebrows" }
local LABELS = { police = "Полиция", coast = "Береговая охрана", yacht = "Экипаж яхты", security = "Охрана", rescue = "Спасатели",
    gang_kingfishers = "Кингфишерс", gang_finalchapter = "Файнал Чептер", gang_guardia = "Ла Гуардиа",
    gang_m7mara = "М7 Мара", gang_polillanegra = "Полья Негра", gang_san4san = "Сан 4 Сан",
    gang_koltandassoc = "Кольт и партнёры", civilian = "Гражданский", guest = "Гость вечеринки" }

local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function log(t) vise.log("dirty_work: " .. t) end
local function valid(h) return h ~= nil and vise.native.handle_valid(h) == true end
local function norm(h)
    if type(h) ~= "string" then return nil end
    local digits = string.match(h, "^0[xX](%x+)$")
    return if digits then "0x" .. string.upper(string.rep("0", 16 - #digits) .. digits) else nil
end
local kind_of = {}
for kind, names in pairs(DATA.KINDS) do
    for _, name in ipairs(names) do
        local h = norm(vise.mm3_64(name))
        if h ~= nil then kind_of[h] = kind end
    end
end
function D.kind_of(ped)
    return kind_of[norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", ped)) or ""] or "civilian"
end
function D.label_of(kind) return LABELS[kind] or "Гражданский" end

-- Сущности рядом с точкой (1 люди, 2 машины, 3 объекты) ------------------------------------------------------
local set = nil
function D.near(x, y, z, radius, what, most)
    if set == nil or N("ITEMSETS::IS_ITEMSET_VALID", "u64->b", set) ~= true then
        set = N("ITEMSETS::CREATE_ITEMSET", "b->u64", true)
        if set == nil then return {} end
    end
    N("ITEMSETS::_CLEAR_ITEMSET", "u64->", set)
    N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,u64,i32->i32", x, y, z, radius, set, what)
    local out = {}
    for i = 0, math.min(N("ITEMSETS::GET_ITEMSET_SIZE", "u64->i32", set) or 0, most or 40) - 1 do
        local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,u64->u64", i, set)
        local e = if item ~= nil then N("MISC::_GET_ENTITY_FROM_ITEM", "u64->h", item) else nil
        if valid(e) then table.insert(out, e) end
    end
    return out
end

-- Одежда --------------------------------------------------------------------------------------------------------
local function good(c) return type(c) == "number" and c > 0 and bit32.band(c, 65535) ~= 65535 end
local forget = function(_) end
local function drop(c)
    forget(c)
    N("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c)
end
-- Цвет волос и бороды — отдельные частицы, без метки, что это так: без этого списка у всех получался бы
-- цвет волос того, от кого была взята одежда.
local HAIR_COLOR = {}
for _, line in ipairs({
    "00186F21 0106D882 02851771 02F45B60 088F6611 0892669C 09002D44 0A583C2E 0DD7D3D0 0E566BDA 0F893530 1121B4AA 1184D696 12647B3D",
    "14CEA566 18661102 1DACD69D 1F0805BF 22D3D80E 263707E6 2944B2BF 2B7910FF 2E1280D4 302259C5 30808F68 30940296 321A31CE 3233C81B",
    "338D8B6A 34E9BB0D 36B094F3 37C7EC24 3A7A2F01 3C481C27 3CBFD9B5 416ACA84 41DBFD38 42A9A6B5 458F434E 45D17A9B 46D958D3 474B29D9",
    "480737A0 48A1C06F 4C110104 4DF17C18 4EF34235 57A81E4C 580EFB3E 58AF07F4 5A3E1AE1 5A9576B6 5B204000 5DC7F8D4 5E3FE0CE 60F85E8E",
    "637514CF 646DAC8E 6478EDA0 69E79DAA 6B322B61 6B5D21DE 6D0DC655 6E624BB7 6EB6A199 6FCE18C7 70C5ACD5 74BFAD8B 76A70332 7E926C2D",
    "7F2549E1 800AEF08 83AA2AEA 84947373 88B22352 88F3B695 8F2D6608 8F63638E 922B201D 95EEF727 9CEEFE09 9EB901A1 A1A05CA2 A20BACF8",
    "A215192A A4A8F773 A7316C3C AFA8B4C2 AFC035F6 B5617CB0 B8E9C6D3 BD83D07C C070C50C C45D63F4 C498014D C68CBD2B C8A2DC68 CA00E972",
    "CAB3FBD3 CBB610EE CCF95E21 CEA0725E D04280BC D085BCC8 D456FDAD D682827D DE12559E DE15F555 DE67B66D E1A4DCB9 E40E9604 E49D6DE7",
    "E6B433D3 E82DC9F9 E9320A85 EC17ADA7 EC21F1BD F1739E53 F9EB6D74 FB564B9F FC48B3FD FC93C855 FE4C15FC FF32A24A",
}) do
    for id in string.gmatch(line, "%x+") do HAIR_COLOR[id] = true end
end
local function is_hair_color(v) return HAIR_COLOR[string.upper(string.sub(v, -8))] == true end
D.log = function(_) end
local function copy(ped)
    local c = N("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
    if not good(c) then return nil end
    if N("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", ped, c) ~= true then
        drop(c)
        return nil
    end
    return c
end
local function clothes(ped)
    local c = copy(ped)
    if c == nil then return nil end
    for _, tag in ipairs(BODY) do
        local h = vise.joaat(tag)
        for _ = 1, 16 do
            if N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, h) ~= true then break end
        end
    end
    local list = {}
    for i = 0, 99 do
        local v = N("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
        if type(v) ~= "string" or string.match(v, "^0[xX]0*$") then break end
        table.insert(list, v)
    end
    drop(c)
    return if #list > 0 then list else nil
end
local dressing = nil
-- Часть, прочитанная как число и вставленная обратно, теряет ткань (штаны и ботинки становятся невидимыми), поэтому наряд
-- всегда переносится как целая копия человека, который его носит, и меняется только тело (лицо, кожа, волосы).
-- Ткань принадлежит человеку, от которого скопировано: наряд надо загружать, пока они ещё существуют (см. ready), и
-- можно надеть сильно позже.
local loaded = {}
forget = function(c) loaded[c] = nil end
local function load(c)
    if c == nil or loaded[c] then return c ~= nil end
    if N("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", c) ~= true then return false end
    loaded[c] = true
    return true
end
local function start(c, ped, done)
    if not load(c) then
        drop(c)
        return false
    end
    dressing = { c = c, t = 0, done = done or function() end, ped = ped }
    return true
end
local function list_of(c)
    local list = {}
    for i = 0, 99 do
        local v = N("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
        if type(v) ~= "string" or string.match(v, "^0[xX]0*$") then break end
        table.insert(list, v)
    end
    return list
end
local function strip_body(c)
    for _, tag in ipairs(BODY) do
        local h = vise.joaat(tag)
        for _ = 1, 16 do
            if N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, h) ~= true then break end
        end
    end
end
local function body_of(ped)
    local c = copy(ped)
    if c == nil then return nil end
    local all = list_of(c)
    strip_body(c)
    local rest, out = list_of(c), {}
    drop(c)
    for _, v in ipairs(all) do
        if not table.find(rest, v) or is_hair_color(v) then table.insert(out, v) end
    end
    return if #out > 0 then out else nil
end
local function drop_hair_color(c)
    local n = 0
    for _, v in ipairs(list_of(c)) do
        if is_hair_color(v) and N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, v) == true then n += 1 end
    end
    return n
end
-- Одевает ped во всё, что носит `from`, сохраняя его собственное лицо, кожу и волосы.
function D.dress_from(ped, from, done)
    if dressing ~= nil then return false end
    local body, c = body_of(ped), copy(from)
    if body == nil or c == nil then
        if c ~= nil then drop(c) end
        return false
    end
    strip_body(c)
    drop_hair_color(c)
    for _, v in ipairs(body) do
        N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", c, v)
    end
    return start(c, ped, done)
end
-- Весь наряд целиком: держится для потом (hold), надевается (wear: используется) или выбрасывается (release).
function D.hold(ped)
    local c = copy(ped)
    if c ~= nil then load(c) end
    return c
end
D.release = drop
-- Истина, когда у сохранённого наряда вся ткань, так что человек, от которого он, может уйти.
function D.ready(c)
    if c == nil then return true end
    local a = N("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", c)
    return valid(a) and N("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", a) == true
end
function D.wear(ped, c, done)
    if dressing ~= nil then return false end
    return start(c, ped, done)
end
local HEADGEAR = { "headwear", "hats", "balaclava", "bandana", "masks", "facewear" }
local function strip(c, tags)
    for _, tag in ipairs(tags) do
        for _ = 1, 6 do
            if N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(tag)) ~= true then break end
        end
    end
end
-- Два наряда для ped в одежде `from`, который в маске: без маски и в маске. Оба делаются, пока все ещё
-- в своей одежде (изменённого человека нельзя скопировать снова без потери ткани).
-- mask_from: кто-то другой с нужной маской, когда у `from` её нет.
function D.two_looks(ped, from, mask_from, mask_tag, keep_hair)
    local body = body_of(ped)
    local extra = {}
    if mask_from ~= nil then
        local c = copy(mask_from)
        if c ~= nil then
            local all = list_of(c)
            strip_body(c)
            all = list_of(c)
            N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(mask_tag))
            local rest = list_of(c)
            for _, v in ipairs(all) do
                if not table.find(rest, v) then table.insert(extra, v) end
            end
            drop(c)
        end
    end
    local bare, masked = copy(from), copy(from)
    if body == nil or bare == nil or masked == nil then
        if bare ~= nil then drop(bare) end
        if masked ~= nil then drop(masked) end
        return nil, nil
    end
    strip_body(bare)
    strip(bare, HEADGEAR)
    strip_body(masked)
    local theirs, own = drop_hair_color(bare), 0
    drop_hair_color(masked)
    for _, v in ipairs(body) do if is_hair_color(v) then own += 1 end end
    D.log(string.format("hair: %d colour pieces of their own, %d of somebody else's taken off", own, theirs))
    if #extra > 0 then
        strip(masked, HEADGEAR)
        for _, v in ipairs(extra) do N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", masked, v) end
    end
    for _, v in ipairs(body) do
        N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", bare, v)
        N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", masked, v)
    end
    if not keep_hair then strip(masked, { "hair" }) end -- or it pokes through the mask
    load(bare)
    load(masked)
    -- второй без маски, на когда всё кончено и маска снята
    local after = copy(from)
    if after ~= nil then
        strip_body(after)
        strip(after, HEADGEAR)
        drop_hair_color(after)
        for _, v in ipairs(body) do N("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", after, v) end
        load(after)
    end
    return bare, masked, after
end
function D.busy() return dressing ~= nil end
-- Есть на них что-нибудь с этой меткой?
function D.has(ped, tag)
    local c = copy(ped)
    if c == nil then return false end
    local yes = N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(tag)) == true
    drop(c)
    return yes
end
-- Частицы на них с меткой, как числа.
function D.pieces(ped, tag)
    local c, out = copy(ped), {}
    if c == nil then return out end
    local all = list_of(c)
    N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(tag))
    local rest = list_of(c)
    for _, v in ipairs(all) do
        if not table.find(rest, v) then table.insert(out, v) end
    end
    drop(c)
    return out
end
-- Что на человеке надето, словами, читается прямо из одежды.
local WORDS = { { "suit", "костюм" }, { "tie", "галстук" }, { "jackets", "куртка" }, { "blazer", "пиджак" }, { "vests", "жилет" },
    { "hoodies", "худи" }, { "sweaters", "свитер" }, { "jerseys", "джерси" }, { "polo", "поло" }, { "tshirts", "футболка" },
    { "shirts", "рубашка" }, { "tanktops", "майка" }, { "jeans", "джинсы" }, { "chinos", "чинос" }, { "cargo", "карго-штаны" },
    { "shorts", "шорты" }, { "skirt", "юбка" }, { "sneakers", "кроссовки" }, { "boots", "ботинки" }, { "sandals", "сандалии" },
    { "necklaces", "ожерелье" }, { "watches", "часы" }, { "bracelets", "браслет" }, { "rings", "кольца" } }
-- ...и что на голове и вокруг неё.
local HEAD = { { "dreadlocks", "дреды" }, { "cornrows", "косички" }, { "braids", "плетёнки" }, { "buzzcut", "под ноль" },
    { "curly", "кудрявые волосы" }, { "ponytail", "хвост" }, { "beard", "борода" }, { "beards", "борода" }, { "stubble", "щетина" },
    { "mustache", "усы" }, { "shades", "солнечные очки" }, { "glasses", "очки" }, { "visor", "визор" }, { "hats", "шляпа или кепка" } }
local function words(ped, list)
    local out, c = {}, nil
    for _, w in ipairs(list) do
        if c == nil then
            c = copy(ped)
            if c == nil then return out end
        end
        if N("MISC::_REMOVE_OUTFIT_COLLECTION_ITEMS_WITH_TAG", "i32,u32->b", c, vise.joaat(w[1])) == true then
            if not table.find(out, w[2]) then table.insert(out, w[2]) end
            drop(c)
            c = nil
        end
    end
    if c ~= nil then drop(c) end
    return out
end
function D.describe(ped) return words(ped, WORDS) end
function D.head(ped) return words(ped, HEAD) end
-- Тон кожи, из запчастички тела: только для тех, что смотрели в игре (DATA.TONES).
function D.tone(ped)
    local c = copy(ped)
    if c == nil then return nil end
    local tone = nil
    for i = 0, 99 do
        local v = N("VISE::_GET_OUTFIT_COLLECTION_ITEM", "i32,i32->u64", c, i)
        if type(v) ~= "string" or string.match(v, "^0[xX]0*$") then break end
        tone = tone or DATA.TONES[string.upper(string.sub(v, -8))]
    end
    drop(c)
    return tone
end
local function dress_tick(me, dt)
    local j = dressing
    if j == nil then return end
    j.t += dt
    local req = N("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", j.c)
    local loaded = valid(req) and N("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", req) == true
    if loaded or j.t > 8 then
        dressing = nil
        local ok = loaded and N("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", j.ped, req, false) == true
        drop(j.c)
        j.done(ok)
    end
end

-- Маскировка ---------------------------------------------------------------------------------------------------
local model = nil -- the character the disguise is on
local notify = function(_, _) end
function D.setup(o) notify = o.notify end
local function store_key(m) return "clothes_" .. tostring(m) end
local function stored(key)
    local v = vise.storage.get(key)
    return if type(v) == "string" and v ~= "" then v else nil
end
local function same(list, text)
    if list == nil or text == nil then return false end
    local a, b = table.clone(list), string.split(text, " ")
    table.sort(a)
    table.sort(b)
    return table.concat(a, " ") == table.concat(b, " ")
end
local ignoring = false
local function police_ignore(me, on)
    if ignoring ~= on then
        ignoring = on
        N("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", me, on)
    end
end

function D.can_take(me, ped)
    return N("PED::IS_PED_HUMAN", "h->b", ped) == true
        and N("PED::IS_PED_MALE", "h->b", ped) == N("PED::IS_PED_MALE", "h->b", me)
end
local told = {} -- каждый вид маскировки объясняется один раз
local worn_from = {} -- тела, с которых уже сняли одежду
local own = {} -- своя одежда каждого ведущего, держится с первой маскировки пока не надеты обратно
function D.take(me, ped)
    local kind = D.kind_of(ped)
    local m = norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?"
    local before = if own[m] == nil and not same(clothes(me), stored("worn_" .. store_key(m))) then D.hold(me) else nil
    local ok = D.dress_from(me, ped, function(done)
        if not done then
            if before ~= nil then drop(before) end
            notify("Маскировка", "Этот наряд не снимается начисто.")
            return
        end
        own[m] = own[m] or before
        vise.storage.set("worn_" .. store_key(m), table.concat(clothes(me) or {}, " "))
        vise.storage.set("kind_" .. store_key(m), kind)
        model, D.kind, D.label, D.cover, D.blown = m, kind, D.label_of(kind), 100, false
        if (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) > 0 then
            N("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", me) -- nobody saw the change
        end
        log("маскировка надета: " .. kind)
        if #worn_from > 30 then worn_from = {} end
        table.insert(worn_from, ped)
        if told[kind] then return end
        told[kind] = true
        notify("Маскировка: " .. D.label, if kind == "police"
            then "Копы принимают тебя за своего. Полицейские машины и участки открыты."
            elseif kind == "civilian" then "Новая одежда, новое лицо в толпе."
            else "Тебя примут за своего. Не привлекай внимания.")
    end)
    if not ok and before ~= nil then drop(before) end
    return ok
end
function D.has_own(me)
    return own[norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?"] ~= nil
end
function D.remove(me)
    local m = norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?"
    local c = own[m]
    if c == nil or dressing ~= nil then return false end
    own[m] = nil
    return start(c, me, function(ok)
        if not ok then return end
        vise.storage.set("worn_" .. store_key(m), "")
        D.kind, D.label, D.blown = nil, nil, false
        police_ignore(me, false)
        worn_from = {} -- you may want those again
        log("своя одежда снова на тебе")
    end)
end
-- истина, пока одежда ещё обманывает людей.
function D.good(kind)
    return D.kind ~= nil and not D.blown and (kind == nil or D.kind == kind)
end

-- Полиция бонусами -----------------------------------------------------------------------------------------------------
local unlocked = {} -- машины и двери, которые уже видели
local function perks(me, x, y, z)
    if #unlocked > 60 then unlocked = {} end
    if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", me, false, false, false) ~= true then
        for _, v in ipairs(D.near(x, y, z, 7, 2, 12)) do
            if not table.find(unlocked, v) and N("VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", v) == true then
                table.insert(unlocked, v)
                N("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
            end
        end
    end
    for _, p in ipairs(DATA.POLICE_PLACES) do
        if math.abs(x - p[1]) < 130 and math.abs(y - p[2]) < 130 then
            for _, o in ipairs(D.near(x, y, z, 5, 3, 60)) do
                -- the door call may only be asked of a real door
                if not table.find(unlocked, o) and N("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", o) == true
                    and N("OBJECT::_IS_PROP_A_DOOR", "h->b", o) == true then
                    table.insert(unlocked, o)
                    local door = N("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", o)
                    if type(door) == "string" and not string.match(door, "^0[xX]0*$")
                        and N("OBJECT::_IS_LOCKED_DOOR", "u64->b", door) == true then
                        N("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", door, true, 1, 0, 0)
                        N("OBJECT::_SET_DOOR_LOCK_STATE", "u64,i32->", door, 0)
                        log("открыл дверь у " .. p[3])
                    end
                end
            end
            break
        end
    end
end

-- Ближайшее тело, стоящее того чтобы раздеть, ищется несколько раз в секунду.
D.body = nil
local look, slow = 0, 0
function D.tick(me, dt)
    if dressing ~= nil then
        dress_tick(me, dt)
        return
    end
    look -= dt
    slow -= dt
    if look > 0 then return end
    look = 0.3
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
    if x == nil then return end
    D.body = nil
    local on_foot = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", me, false, false, false) ~= true
    if on_foot then
        for _, p in ipairs(D.near(x, y, z, 2.6, 1, 12)) do
            if p ~= me and (N("ENTITY::IS_ENTITY_DEAD", "h->b", p) == true or N("PED::IS_PED_INCAPACITATED", "h->b", p) == true
                or N("PED::WAS_PED_KNOCKED_OUT", "h->b", p) == true) and not table.find(worn_from, p) and D.can_take(me, p) then
                D.body = p
                break
            end
        end
    end
    if not D.checked then
        -- после перезагрузки: всё ещё в последней маскировке?
        D.checked = true
        local m = norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?"
        local kind = stored("kind_" .. store_key(m))
        if D.kind == nil and kind ~= nil and same(clothes(me), stored("worn_" .. store_key(m))) then
            model, D.kind, D.label, D.cover, D.blown = m, kind, D.label_of(kind), 100, false
        end
    end
    if D.kind == nil then return end
    if (norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?") ~= model then
        -- переключился на другого персонажа: маскировка остаётся у первого
        D.kind, D.label, D.blown = nil, nil, false
        police_ignore(me, false)
        return
    end
    local stars = N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0
    local shooting = N("PED::IS_PED_SHOOTING", "h->b", me) == true
    if D.blown then
        police_ignore(me, false)
        if stars == 0 then
            D.cover = math.min(100, D.cover + 0.9)
            if D.cover >= 60 then
                D.blown = false
                notify("Маскировка", "Всё улеглось. Твоя маскировка снова держится.") 
            end
        end
        return
    end
    if shooting then
        D.cover -= 7
    elseif stars == 0 then
        D.cover = math.min(100, D.cover + 0.6)
    end
    if D.kind == "police" then
        if stars >= 3 then
            D.cover = 0
        elseif stars > 0 then
            D.cover -= 18
            if D.cover > 0 then N("PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", me) end
        end
        police_ignore(me, D.cover > 0)
        if slow <= 0 then
            slow = 0.6
            perks(me, x, y, z)
        end
    elseif stars >= 2 then
        D.cover = 0
    end
    if D.cover <= 0 then
        D.cover, D.blown = 0, true
        police_ignore(me, false)
        notify("Маскировка сорвана", "Они знают, что это не твой " .. (if D.kind == "police" then "жетон" else "свой") .. ". Леги низко или смени одежду.")
    end
end
function D.unload(me)
    -- скрипт останавливается: своя одежда надевается обратно, иначе никто её не вспомнит
    if valid(me) then
        local m = norm(N("ENTITY::GET_ENTITY_MODEL", "h->u64", me)) or "?"
        local c = own[m]
        if c ~= nil then
            local a = N("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", c)
            if valid(a) and N("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", me, a, false) == true then
                vise.storage.set("worn_" .. store_key(m), "")
                vise.storage.set("kind_" .. store_key(m), "")
            end
        end
    end
    for _, c in pairs(own) do drop(c) end
    if valid(me) and ignoring then police_ignore(me, false) end
end
return D
