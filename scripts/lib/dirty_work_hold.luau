--!nonstrict
-- Dirty Work: что-то подержанное, надетое или положенное куда-то, правильной стороной вверх. Вызов attach игры хочет поворот относительно
-- кости, так это вычисляется из того как кость повёрнута в этот момент.
local H = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
-- Повороты это x, y, z в радианах, применяются y сначала, потом x, потом z.
local function matrix(x, y, z)
    local sx, cx, sy, cy, sz, cz = math.sin(x), math.cos(x), math.sin(y), math.cos(y), math.sin(z), math.cos(z)
    return { cz * cy - sz * sx * sy, -sz * cx, cz * sy + sz * sx * cy,
        sz * cy + cz * sx * sy, cz * cx, sz * sy - cz * sx * cy,
        -cx * sy, sx, cx * cy }
end
local function under(a, b) -- a повёрнут назад, умножить на b
    local o = {}
    for r = 0, 2 do
        for c = 0, 2 do o[r * 3 + c + 1] = a[r + 1] * b[c + 1] + a[r + 4] * b[c + 4] + a[r + 7] * b[c + 7] end
    end
    return o
end
local function angles(m)
    local x = math.asin(math.clamp(m[8], -1, 1))
    return x, math.atan2(-m[7], m[9]), math.atan2(-m[2], m[5])
end
H.matrix, H.under, H.angles = matrix, under, angles
H.scale = 1 -- повороты игры в радианах (поставь 180 / pi для градусов)
-- Ставит `thing` на кость `ped`: вправо, вперёд и вверх это метры от кости пока человек стоит, поворот вокруг вертикали.
function H.on(thing, ped, bone, right, front, up, turn, pitch)
    local index = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(bone))
    if type(index) ~= "number" or index < 0 then return false end
    local bx, by, bz = N("ENTITY::_GET_WORLD_ROTATION_OF_ENTITY_BONE", "h,i32,b,i32->v3", ped, index, false, 2)
    local facing = N("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if type(bx) ~= "number" or type(facing) ~= "number" then return false end
    local s = H.scale
    local bm = matrix(bx / s, by / s, bz / s)
    local ch, sh = math.cos(facing), math.sin(facing)
    local wx, wy = right * ch - front * sh, right * sh + front * ch
    local ox = bm[1] * wx + bm[4] * wy + bm[7] * up
    local oy = bm[2] * wx + bm[5] * wy + bm[8] * up
    local oz = bm[3] * wx + bm[6] * wy + bm[9] * up
    local rx, ry, rz = angles(under(bm, matrix(pitch or 0, 0, facing + (turn or 0))))
    N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", thing, false, false)
    N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", thing, ped, index, ox, oy, oz, rx * s, ry * s, rz * s, false, false, false, false, 2)
    return true
end
return H
