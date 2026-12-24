--!nonstrict
-- Dirty Work: твоя собственная машина. Что она, как выглядит и едет ли ещё, так чтобы кто-то мог явиться в одной
-- такой же. Какие слоты держат облик машины: список частей Kerosene; подгонка их по проходам: вычислено ViceNET.
local G = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return type(h) == "string" and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
G.log = function(_) end
-- покраска, обёртки, колёса, кузов, фары, стёкла, салон. Не двигатель, не текст номера.
local SLOTS = {
    0x975AC445, 0x70CC453C, 0x011A656D, 0xF58F0E57, 0x39D5E253, 0xC603838C, 0x8CBB1281, 0xAFF34718, 0x5B3D6626,
    0x3E67C803, 0x22102152, 0xF75A745A, 0x96C92330, 0x2709D15C, 0x45331854, 0x7C20A488, 0x6132676B, 0x53C722E4,
    0x3DB98196, 0x8B99C9BC, 0xE2CC7268, 0x79259AC6, 0x5DABD1FE, 0xD2BA6A19, 0x90C4FF07, 0x113E14BB, 0x17937B6A,
    0x892F1B11, 0x40665BB5, 0x1E262ED5, 0x07BE9004, 0x9A861297, 0x607F6345, 0xE3BFB1AC, 0x9377C44B, 0x69916BD7,
    0x814A6407, 0xE2F7859B, 0xDDB76582, 0xEC1EC086, 0x13A1A102, 0x7280F71F, 0xFDB508CB, 0x96853611, 0x5A3D8325,
    0xE2A9482F, 0xCA4430C4, 0x6111A819, 0x0EE0D415, 0xAF7C31EC, 0x6B7CD98D, 0xFCC27E2B, 0x45080836, 0x1B060A0C,
    0x805D8F10, 0x46268FEE, 0xD2D6ADDC, 0xCA4AD6F8, 0x22C10B34, 0xFA976E8F, 0xA8729566, 0xB341236F, 0xAE6293FD,
    0x574AC2CD, 0x6AE72F96, 0x9128A436, 0x12E67559, 0x9D8534A4, 0x90F3C780, 0x24976C6B, 0x2B768E01, 0x97B2584C,
    0xD1588A4A, 0x659DA09B, 0xB55E9119, 0xE7A4B1F5, 0x8D48FD33, 0xA0E3AB7F, 0x8CB81681, 0xEF9F3DC2, 0xBC96A7E5,
    0x87C4912B, 0xF6A0EA1C, 0xEE6777A4, 0x7057084C, 0x661831AD, 0x8D608FF1, 0x1C9DD6FE, 0xD450D996, 0x6A3DB192,
    0x3F7F3587, 0xA49E0F7D, 0x80116E55, 0x232D2B5F, 0x63E56DDF, 0xA657751C, 0x11AF89BA, 0xBF7DCC43, 0xE03DFE17,
    0x5A6D7716, 0x1E614435, 0x439FDDAC, 0x253270AB, 0x4149E54F, 0x1EAD7C99, 0x95786AEB, 0x75139CD6, 0x1466F110,
    0x312AAB15, 0x40C38113, 0x8148C386, 0xA008B82C, 0x8ECA95B0, 0xA6C3459D, 0x8FA5BFC6, 0x216993EA, 0xF977AF0D,
    0x74D5E091, 0x6E24E5B7, 0xAC89920D, 0xFC3062EC, 0x7E462AEC, 0x3957BE3F, 0x5F2AC772,
}
G.car, G.model, G.parts = nil, nil, {}
local wait, since = 0, 0
local function in_slot(car, slot)
    local v = N("VEHICLE::_GET_CURRENT_MOD_ITEM_IN_SLOT_ON_VEHICLE", "h,u32->i32", car, slot)
    return if type(v) == "number" and v ~= 0 and v ~= -1 then v % 4294967296 else nil
end
local function look()
    if not there(G.car) then return end
    local parts = {}
    for _, slot in ipairs(SLOTS) do
        local item = in_slot(G.car, slot)
        if item ~= nil then table.insert(parts, { slot, item }) end
    end
    if #parts > 0 then G.parts = parts end
end
G.look = look
G.kept = {} -- машины которые тебе дали: игра убирает их снова когда ты на них едешь
local fits = {}
-- Каждый тик. skip(car): true для машины которая не твоя (твоих напарников).
function G.tick(dt, me, skip)
    for i = #fits, 1, -1 do
        local f = fits[i]
        f.t -= dt
        if f.t <= 0 then
            if not there(f.car) then
                table.remove(fits, i)
            else
                -- игра перестраивает машину между двумя проходами, так что то что не взялось в первый раз берётся в следующий
                local miss = 0
                for _, p in ipairs(f.parts) do
                    if in_slot(f.car, p[1]) ~= p[2] then
                        miss += 1
                        N("VEHICLE::_ADD_MOD_ITEM_TO_VEHICLE", "h,u32->", f.car, p[2])
                    end
                end
                f.pass += 1
                f.t = 1 + f.pass
                G.log(string.format("копия твоей машины, проход %d: %d из %d частей отличались", f.pass, miss, #f.parts))
                if f.pass >= 4 or miss == 0 then table.remove(fits, i) end
            end
        end
    end
    wait -= dt
    if wait > 0 then return end
    wait = 1
    if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", me, false, false, false) ~= true then since = 0 return end
    local car = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    if not there(car) or skip(car) then since = 0 return end
    if car ~= G.car then
        G.car, since = car, 0
        G.model, G.parts = nil, {}
    end
    since += 1
    for i = #G.kept, 1, -1 do
        if not there(G.kept[i]) or (G.kept[i] == car and since > 3) then
            if there(G.kept[i]) then
                local b = buffer.create(16)
                buffer.writestring(b, 0, G.kept[i])
                N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
            end
            table.remove(G.kept, i)
        end
    end
    if since == 3 or G.model == nil then
        local model = N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)
        if N("VEHICLE::IS_THIS_MODEL_A_CAR", "u64->b", model) == true then G.model = model else G.model = nil end
        if since == 3 then look() end
    end
end
-- Сделать эту похожей на твою. Нужно несколько секунд в мире прежде чем части прилипнут.
function G.fit(car)
    look()
    if #G.parts == 0 then return end
    table.insert(fits, { car = car, parts = table.clone(G.parts), t = 3.2, pass = 0 })
end
-- Твоя езда кончена? Также true когда её больше нет.
function G.wrecked()
    if not there(G.car) or N("ENTITY::IS_ENTITY_DEAD", "h->b", G.car) == true then return true end
    if N("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", G.car, false, false) == false then return true end
    local engine, shell = N("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", "h->f32", G.car), N("VEHICLE::GET_VEHICLE_BODY_HEALTH", "h->f32", G.car)
    return (type(engine) == "number" and engine < 0.45) or (type(shell) == "number" and shell < 0.4)
end
return G
