-- rubber-bullets/lib/rubber_game.luau
-- Обёртки нативов сборки 1.0.2.1. В офлайне нативы недоступны, поэтому каждый вызов закрыт проверкой.
-- Проверено в игре 19.12.2026:
--   оружие читается через WEAPON::GET_CURRENT_PED_WEAPON, хэш лежит в младших 32 битах буфера;
--   класс оружия — через WEAPON::IS_WEAPON_* с сигнатурой u32->b;
--   педы и машины перебираются по сетке точек вокруг игрока: GET_CLOSEST_PED и
--   GET_CLOSEST_VEHICLE в каждой точке (буфер GET_PED_NEARBY_PEDS содержит указатель, не хэндлы);
--   кости читаются по хэшу имени: ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME с сигнатурой h,i32->i32
--   (строка в эту сигнатуру не проходит: все имена дают -1);
--   высота над землёй ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND: стоя 1,03, лёжа 0,21;
--   высота головы над корнем ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE: стоя 0,65, сидя около 0.
-- Оглушение делается двумя задачами:
--   TASK::TASK_COWER держит педа в скрюченной позе заданное время (миллисекунды);
--   TASK::TASK_KNOCKED_OUT укладывает педа; длительность - миллисекунды (код 0x5815A70, 21.12.2026).
--   До 21.12 сюда шли секунды (75 = 0,075 с), в пробах - 5000, поэтому пед лежал 2–5 с. Срабатывает только
--   на сидящем педе и только один раз: повторные уклады, урон, пакеты урона и сценарии
--   уклад заново не взводят (пробы 13–15). Поэтому пед получает «сидеть» на всё оглушение,
--   один-два уклада, а после них сидит скрючившись до конца оглушения.
-- PED::_REQUEST_RAGDOLL_FOR_PED в сборке 1.0.2.1 вызывать нельзя: сигнатуры у натива нет в базе,
-- а вызов с неверной сигнатурой роняет игру (19.12.2026: обращение по адресу 0x138C).
-- PED::_IS_PED_COWERING в этой сборке — заглушка, поэтому поза «сидит» не читается.

local Rules = require("rubber_rules")

local Game = {}

-- Поза «лежит»: регдолл, либо корпус наклонён сильнее этого значения, либо высота над землёй
-- меньше этого значения. Замеры 19.12.2026: стоя наклон 1,00 и высота 1,03; лёжа наклон 0,05–0,30
-- и высота 0,15–0,21; на неровной поверхности лежащий пед бывает на высоте 0,65.
Game.LYING_HEIGHT = 0.6
Game.LYING_UPRIGHT = 0.5

local function call(name, sig, ...)
    if not vise.native.available() then return false end
    return pcall(vise.native.call, name, sig, ...)
end

function Game.player_ped()
    local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(ped) then return nil end
    return ped
end

function Game.player_index()
    local ok, v = call("PLAYER::GET_PLAYER_INDEX", "->i32")
    if not ok or type(v) ~= "number" then return 0 end
    return v
end

function Game.exists(h)
    local ok, v = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and v == true
end

function Game.is_ped(h)
    local ok, v = call("ENTITY::IS_ENTITY_A_PED", "h->b", h)
    return ok and v == true
end

function Game.health(h)
    local ok, v = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
    if not ok or type(v) ~= "number" then return nil end
    return v
end

function Game.set_health(h, hp)
    if type(hp) ~= "number" then return false end
    return call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->",
        h, math.max(0, math.floor(hp)), "0x0000000000000000", "0x0000000000000000", false, false)
end

function Game.armour(h)
    local ok, v = call("PED::_GET_PED_TOTAL_ARMOUR", "h->f32", h)
    if not ok or type(v) ~= "number" then return 0.0 end
    return v
end

function Game.in_vehicle(h)
    local ok, v = call("PED::IS_PED_SITTING_IN_ANY_VEHICLE", "h->b", h)
    return ok and v == true
end

function Game.is_dead(h)
    local ok, v = call("ENTITY::IS_ENTITY_DEAD", "h->b", h)
    return ok and v == true
end

-- Тяжело ранен: во время корчей true, в нокауте и после подъёма false (журнал 22.12.2026). nil - нет ответа.
function Game.is_dying(h)
    local ok, v = call("PED::IS_PED_FATALLY_INJURED", "h->b", h)
    if not ok or type(v) ~= "boolean" then return nil end
    return v
end

-- Высота педа над землёй. nil — натив не ответил.
function Game.height_above_ground(h)
    local ok, v = call("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h,b->f32", h, true)
    if not ok or type(v) ~= "number" then return nil end
    return v
end

-- В регдолле ли пед. nil — натив не ответил.
function Game.is_ragdoll(h)
    local ok, v = call("PED::IS_PED_RAGDOLL", "h->b", h)
    if not ok then return nil end
    return v == true
end

-- Наклон корпуса: 1,00 стоя, 0,05–0,30 лёжа. nil — натив не ответил.
function Game.upright(h)
    local ok, v = call("ENTITY::GET_ENTITY_UPRIGHT_VALUE", "h->f32", h)
    if not ok or type(v) ~= "number" then return nil end
    return v
end

-- Запасной признак «лежит» — высота над землёй меньше порога. nil — натив не ответил.
function Game.lying_by_height(h)
    local hag = Game.height_above_ground(h)
    if hag == nil then return nil end
    return hag < Game.LYING_HEIGHT
end

-- Лежит ли пед: регдолл, либо корпус наклонён. Если натив наклона не ответил — по высоте
-- над землёй. nil — нативы не ответили.
function Game.is_lying(h)
    if Game.is_ragdoll(h) == true then return true end
    local up = Game.upright(h)
    if up ~= nil then return up < Game.LYING_UPRIGHT end
    return Game.lying_by_height(h)
end

-- Уклад: пед падает и лежит. Натив ждёт миллисекунды: таймер задачи (+0x220) складывает это число
-- с часами игры, а они идут 1000 в секунду (проверено по памяти игры 21.12.2026).
-- В машине педа сначала снимает с сиденья.
function Game.knock_out(h, seconds)
    if type(seconds) ~= "number" or seconds <= 0 then return false end
    if Game.in_vehicle(h) then
        call("PED::KNOCK_PED_OFF_VEHICLE", "h->", h)
    end
    return call("TASK::TASK_KNOCKED_OUT", "h,i32,b->", h, math.max(1, math.floor(seconds * 1000 + 0.5)), false)
end

-- Корчи от боли: игра сама выводит педа из строя (уровень ранения 3, код 0x2B82B10) - он лежит и корчится.
-- В игре такой пед потом умирает от потери крови, поэтому срок до смерти сразу отодвигается; поднимает
-- его Game.recover. Возвращает, приняла ли игра оба вызова.
Game.BLEEDOUT_S = 600.0
function Game.agony(h)
    if h == nil or not Game.exists(h) or Game.is_dead(h) then return false, false end
    if Game.in_vehicle(h) then
        call("PED::KNOCK_PED_OFF_VEHICLE", "h->", h)
    end
    local ok, v = call("PED::_FORCE_AI_INCAPACITATION", "h->b", h)
    return ok and v == true, Game.hold_agony(h)
end

-- Отодвинуть смерть от потери крови. Повторяется, пока пед корчится: игра может завести срок заново.
function Game.hold_agony(h)
    return call("PED::_SET_PED_BLEEDOUT_TIME", "h,f32->", h, Game.BLEEDOUT_S) == true
end

-- Вывести педа из нокаута. TASK_KNOCKED_OUT переводит педа в состояние "в нокауте" и ставит здоровье 10;
-- само оно не проходит. Снимаем состояние, сбрасываем ранения и возвращаем здоровье, что было до нокаута.
function Game.recover(h, health)
    if h == nil or not vise.native.handle_valid(h) or not Game.exists(h) or Game.is_dead(h) then return false end
    -- Натив сам проверяет, что пед ранен, и снимает ранение (0x2B82ED0); здоровому ничего не делает.
    call("PED::_REVIVE_DYING_PED", "h->", h)
    call("PED::_REMOVE_KNOCKED_OUT_STATE", "h->", h)
    call("PED::_RESET_PED_INJURY_STATE", "h->", h)
    if type(health) == "number" then
        local now = Game.health(h)
        if now ~= nil and health > now then
            Game.set_health(h, health)
        end
    end
    return true
end

-- Наблюдение за игроком: как сама игра описывает его состояние (шокер и арест ведёт она сама).
function Game.player_state_report(ped, player_index)
    local _, stun = call("PED::IS_PED_BEING_STUNNED", "h,i32->b", ped, 0)
    local _, incap = call("PED::IS_PED_INCAPACITATED", "h->b", ped)
    local _, downed = call("PED::_IN_DOWNED_MOTION_STATE", "h->b", ped)
    local _, arrested = call("PLAYER::IS_PLAYER_BEING_ARRESTED", "h,b->b", ped, true)
    local okp, prog = call("PLAYER::_GET_MINIGAME_INTERACTION_PROGRESS", "i32->f32", player_index or 0)
    local mg = "нет"
    if okp and type(prog) == "number" and prog > 0 then mg = "идёт" end
    return string.format("шокер %s, выведен из строя %s, сбит с ног %s, регдолл %s, лежит %s, нокаут %s, арест %s, мини-игра игры %s",
        tostring(stun), tostring(incap), tostring(downed), tostring(Game.is_ragdoll(ped)),
        tostring(Game.is_lying(ped)), tostring(Game.was_knocked_out(ped)), tostring(arrested), mg)
end

-- Полный опрос состояния педа: какие из ответов игры "да". Только чтение, для журнала.
local PROBE = {
    { "ENTITY::IS_ENTITY_DEAD", "мёртв" }, { "ENTITY::IS_ENTITY_ATTACHED", "прикреплён" },
    { "ENTITY::IS_ENTITY_IN_AIR", "в воздухе" }, { "ENTITY::IS_ENTITY_IN_WATER", "в воде" },
    { "ENTITY::IS_ENTITY_STATIC", "статичен" }, { "ENTITY::IS_ENTITY_UPSIDEDOWN", "вверх ногами" },
    { "PED::IS_PED_BEING_JACKED", "выкидывают" }, { "PED::IS_PED_BEING_STEALTH_KILLED", "стелс-убийство" },
    { "PED::IS_PED_FALLING", "падает" }, { "PED::IS_PED_FALLING_OVER", "опрокидывается" },
    { "PED::IS_PED_FATALLY_INJURED", "смертельно ранен" }, { "PED::IS_PED_IN_MELEE_COMBAT", "рукопашная" },
    { "PED::IS_PED_ON_FOOT", "пешком" }, { "PED::IS_PED_RAGDOLL", "регдолл" },
    { "PED::IS_PED_SITTING_IN_ANY_VEHICLE", "в транспорте" }, { "PED::IS_PED_STOPPED", "остановлен" },
    { "PED::IS_PED_SWIMMING", "плывёт" }, { "PED::IS_PED_USING_ACTION_MODE", "боевая стойка" },
    { "PED::WAS_PED_KNOCKED_OUT", "был нокаут" }, { "PED::IS_PED_INCAPACITATED", "выведен из строя" },
    { "PED::_IN_DOWNED_MOTION_STATE", "сбит с ног" }, { "TASK::IS_PED_CUFFED", "в наручниках" },
    { "TASK::IS_PED_GETTING_UP", "встаёт" }, { "TASK::IS_PED_IN_WRITHE", "корчится" },
    { "TASK::IS_PED_STILL", "неподвижен" }, { "TASK::IS_PED_WALKING", "идёт" }, { "TASK::IS_PED_RUNNING", "бежит" },
}

function Game.state_probe(ped)
    local yes = {}
    for _, q in ipairs(PROBE) do
        local ok, v = call(q[1], "h->b", ped)
        if ok and v == true then table.insert(yes, q[2]) end
    end
    local _, max = call("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    local nums = string.format("потолок здоровья %s, вертикаль %s, высота над землёй %s",
        tostring(max), tostring(Game.upright(ped)), tostring(Game.height_above_ground(ped)))
    return table.concat(yes, ", "), nums
end

-- Сущность обездвижена игрой (поза по задаче, сцена). Только чтение.
function Game.is_static(h)
    local ok, v = call("ENTITY::IS_ENTITY_STATIC", "h->b", h)
    return ok and v == true
end

-- Насколько опасным полиция считает педа: 0 - розыска нет, 2 - полиция берёт шокеры, 3 - огнестрел
-- (наблюдения 21.12.2026, docs/knowledge/police.md). Только чтение.
function Game.threat_state(ped)
    local ok, v = call("LAW::_GET_THREAT_STATE_OF_PED", "h->i32", ped)
    if not ok then return nil end
    return v
end

-- Остаток нокаута. TASK_KNOCKED_OUT прибавляет срок к уже идущему, а этот натив пишет таймер задачи напрямую
-- (0x44E3260 -> 0x5815A70). Пока задачи нокаута у педа нет, ничего не делает.
function Game.set_ko_left(h, seconds)
    if type(seconds) ~= "number" or seconds <= 0 then return false end
    return (call("TASK::_TASK_KNOCKED_OUT_SET_DURATION", "h,i32->", h, math.max(1, math.floor(seconds * 1000 + 0.5))))
end

-- Сколько раз пед может сам встать из нокаута (0x1C2B9A0, компонент ранений +0x120). У игры 0 или 1; число
-- от 1400 - метка для плагина (0.126): без неё игра не поднимает педа, пока ближе 30 м есть кто-то в сознании.
Game.OUR_GETUPS = 1500
function Game.allow_getup(h)
    return (call("PED::_SET_PED_KNOCKOUT_THRESHOLD", "h,i32->", h, Game.OUR_GETUPS))
end

-- Поднять педа силой: снять нокаут игры и ранения, сбросить состояние нокаута и задачи немедленно.
-- Для случая, когда обычный вывод из нокаута не поднял.
function Game.force_up(h)
    if not Game.recover(h, nil) then return false end
    call("PED::_SET_KNOCKED_OUT_STATE", "h,b,b->", h, false, true)
    return (call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", h, true, true))
end

-- Задача «сидеть, закрыв голову»: держит педа беспомощным заданное время в миллисекундах.
-- Третий аргумент натива — от кого пед прячется (так его разбирает 0x44EA840: хэндл → сущность, можно
-- нулевой). Раньше сюда передавался сам пед, и он сидя крутился на месте (игра 21.12.2026). Теперь это
-- threat — игрок; без него или с самим педом задача не выдаётся.
function Game.cower(h, ms, threat)
    if type(ms) ~= "number" or ms <= 0 then return false end
    if threat == nil or threat == h then return false end
    if Game.in_vehicle(h) then
        call("PED::KNOCK_PED_OFF_VEHICLE", "h->", h)
    end
    return call("TASK::TASK_COWER", "h,i32,h,i32->", h, math.floor(ms), threat, 0)
end

-- Липкий признак: остаётся true и после того, как пед встал. Для состояния не годится.
function Game.was_knocked_out(h)
    local ok, v = call("PED::WAS_PED_KNOCKED_OUT", "h->b", h)
    return ok and v == true
end

function Game.clear_tasks(h)
    return call("TASK::CLEAR_PED_TASKS", "h,b,b->", h, true, true)
end

-- Снять задачи, чтобы пед встал. Мёртвому или выгруженному педу задачи не трогаем.
function Game.wake(h)
    if h == nil or not vise.native.handle_valid(h) or not Game.exists(h) then return false end
    return Game.clear_tasks(h)
end

function Game.last_damage_bone(h)
    local buf = buffer.create(8)
    local ok = call("PED::GET_PED_LAST_DAMAGE_BONE", "h,buf->b", h, buf)
    if not ok then return nil end
    return buffer.readu32(buf, 0)
end

-- Был ли урон нанесён именно этим атакующим. nil — натив не ответил, вызывающий решает сам.
function Game.damaged_by(victim, attacker)
    local ok, v = call("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", victim, attacker, true, true)
    if not ok then return nil end
    return v == true
end

function Game.clear_last_damage(h)
    return call("ENTITY::CLEAR_ENTITY_LAST_DAMAGE_ENTITY", "h->", h)
end

-- Разбор буфера оружия: хэш лежит в младших 32 битах, старшие 32 бита нулевые.
function Game.weapon_hash_from_buffer(buf)
    local lo = buffer.readu32(buf, 0)
    local hi = buffer.readu32(buf, 4)
    if lo == 0 and hi == 0 then return nil end
    if lo ~= 0 then return lo end
    return hi
end

-- Хэндл из буфера со списком сущностей: 16 байт на запись, индекс с нуля.
function Game.handle_at(buf, index)
    return buffer.readstring(buf, index * 16, 16)
end

-- Хэндл — живой пед, а не мусор из буфера. Иначе nil.
function Game.valid_ped(h, player)
    if h == nil or not vise.native.handle_valid(h) then return nil end
    if player ~= nil and h == player then return nil end
    if not Game.exists(h) then return nil end
    if not Game.is_ped(h) then return nil end
    local hp = Game.health(h)
    if hp == nil or hp <= 0 then return nil end
    return h
end

-- Хэш оружия в руках. В сборке 1.0.2.1 натива WEAPON::_GET_PED_CURRENT_HELD_WEAPON нет,
-- поэтому читаем WEAPON::GET_CURRENT_PED_WEAPON: хэш лежит в младших 32 битах буфера.
function Game.current_weapon(h)
    local buf = buffer.create(16)
    local ok = call("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", h, buf, 0, false)
    if not ok then return nil end
    return Game.weapon_hash_from_buffer(buf)
end

function Game.weapon_class(hash)
    local okp, p = call("WEAPON::IS_WEAPON_PISTOL", "u32->b", hash)
    local okr, r = call("WEAPON::IS_WEAPON_RIFLE", "u32->b", hash)
    local oks, s = call("WEAPON::IS_WEAPON_SHOTGUN", "u32->b", hash)
    return Rules.class_for(okp and p == true, okr and r == true, oks and s == true)
end

-- Кости: имя кости хэшируется тем же JOAAT32, что и в игре, и передаётся числом.
local BONE_NAMES_HEAD = { "SKEL_Head", "SKEL_Neck_1" }
local BONE_NAMES_LIMB = {
    "SKEL_L_UpperArm", "SKEL_R_UpperArm", "SKEL_L_LowerArm", "SKEL_R_LowerArm",
    "SKEL_L_Thigh", "SKEL_R_Thigh", "SKEL_L_Calf", "SKEL_R_Calf",
    "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_L_Foot", "SKEL_R_Foot",
}
local bone_cache = {}

local function bone_index(ped, name)
    if type(vise.joaat) ~= "function" then return nil end
    local hash = vise.joaat(name)
    if type(hash) ~= "number" then return nil end
    local ok, v = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", ped, hash)
    if not ok or type(v) ~= "number" or v <= 0 then return nil end
    return v
end

-- Кости модели педа. Кэшируются по хэшу модели: у разных моделей индексы могут отличаться.
-- Хэш модели в сборке 1.0.2.1 читается 64-битным: в игре 19.12.2026 кэш видел два разных значения.
local function bones_of(ped)
    local ok, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
    local key = ok and tostring(model) or "?"
    local cached = bone_cache[key]
    if cached ~= nil then return cached end
    local entry = { head = {}, limb = {}, count = 0, head_idx = nil }
    for _, name in ipairs(BONE_NAMES_HEAD) do
        local i = bone_index(ped, name)
        if i ~= nil then
            entry.head[i] = true
            entry.count += 1
            if entry.head_idx == nil then entry.head_idx = i end
        end
    end
    for _, name in ipairs(BONE_NAMES_LIMB) do
        local i = bone_index(ped, name)
        if i ~= nil then
            entry.limb[i] = true
            entry.count += 1
        end
    end
    bone_cache[key] = entry
    return entry
end

-- Хэши имён костей по зонам. PED::GET_PED_LAST_DAMAGE_BONE отдаёт хэш имени кости (JOAAT32),
-- а не индекс кости в модели; когда кости попадания нет - хэш SKEL_ROOT (разбор кода игры 21.12.2026).
local ZONE_NAMES_LIMB = {
    "SKEL_L_UpperArm", "SKEL_R_UpperArm", "SKEL_L_LowerArm", "SKEL_R_LowerArm",
    "SKEL_L_Forearm", "SKEL_R_Forearm", "SKEL_L_Clavicle", "SKEL_R_Clavicle",
    "SKEL_L_Thigh", "SKEL_R_Thigh", "SKEL_L_Calf", "SKEL_R_Calf",
    "SKEL_L_Hand", "SKEL_R_Hand", "SKEL_L_Foot", "SKEL_R_Foot",
    "SKEL_L_Toe0", "SKEL_R_Toe0",
}
local zone_hashes = nil

local function zone_table()
    if zone_hashes ~= nil then return zone_hashes end
    if type(vise.joaat) ~= "function" then return nil end
    local t = { head = {}, limb = {}, root = vise.joaat("SKEL_ROOT") }
    for _, name in ipairs({ "SKEL_Head", "SKEL_Neck_1", "SKEL_Neck_2" }) do
        t.head[vise.joaat(name)] = true
    end
    for _, name in ipairs(ZONE_NAMES_LIMB) do
        t.limb[vise.joaat(name)] = true
    end
    zone_hashes = t
    return t
end

-- Зона попадания: "head", "limb" или "body". nil — кость попадания не известна.
function Game.zone_for(ped, bone)
    if ped == nil or type(bone) ~= "number" or bone <= 0 then return nil end
    local t = zone_table()
    if t == nil or bone == t.root then return nil end
    if t.head[bone] then return "head" end
    if t.limb[bone] then return "limb" end
    return "body"
end

-- Высота головы над корнем педа: стоя около 0,65, сидя около 0, лёжа около -0,1.
-- После конца регдолла значение может залипать, поэтому годится только для журнала.
function Game.head_above_root(h)
    local idx = bones_of(h).head_idx
    if idx == nil then return nil end
    local ok, _, _, hz = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", h, idx)
    if not ok or type(hz) ~= "number" then return nil end
    local okc, _, _, rz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not okc or type(rz) ~= "number" then return nil end
    return hz - rz
end

-- Сколько моделей с прочитанными костями: для журнала.
function Game.bones_known()
    local n = 0
    for _, b in pairs(bone_cache) do
        if b.count > 0 then n += 1 end
    end
    return n
end

-- Перебор сущностей в сборке 1.0.2.1. Списков нет: буфер PED::GET_PED_NEARBY_PEDS содержит
-- указатель на массив, а не хэндлы (проверено в игре 19.12.2026), а GET_CLOSEST_* возвращает
-- только ближайшую сущность к точке. Поэтому вокруг игрока строится сетка точек, и в каждой
-- точке запрашивается ближайшая сущность: разные точки дают разных педов и машины.
-- За тик обходится доля точек (phase из phases), найденное копит rubber_sweep.
--
-- Флаги PED::GET_CLOSEST_PED: с флагами по умолчанию (true, true и четыре false) натив
-- возвращает самого игрока — мод видел «0 педов в кадре». Ниже комбинации, которые
-- возвращают других педов (проба 19.12.2026: педы на 11, 63 и 110 м).
Game.CLOSEST_PED_FLAGS = {
    { true, false, false, true, false, false },
    { true, false, false, false, true, false },
    { false, true, false, true, true, false },
}

-- Точки выборки: сетка grid × grid в квадрате со стороной 2 * radius вокруг точки.
-- Возвращаются точки с номерами, сравнимыми с phase по модулю phases; r — радиус запроса
-- в точке: он покрывает клетку целиком (половина диагонали клетки плюс запас).
function Game.sweep_points(x, y, z, radius, grid, phase, phases)
    local out = {}
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then return out end
    if type(radius) ~= "number" or radius <= 0 then return out end
    if type(grid) ~= "number" or grid < 1 then return out end
    if type(phases) ~= "number" or phases < 1 then phases = 1 end
    local p = ((phase or 1) - 1) % phases
    local step = (2 * radius) / grid
    local q = step * 0.75
    for ix = 0, grid - 1 do
        for iy = 0, grid - 1 do
            if (ix * grid + iy) % phases == p then
                table.insert(out, {
                    x = x - radius + step * (ix + 0.5),
                    y = y - radius + step * (iy + 0.5),
                    z = z,
                    r = q,
                })
            end
        end
    end
    return out
end

function Game.is_vehicle(h)
    local ok, v = call("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", h)
    return ok and v == true
end

-- Машина, которой пользуется пед. nil — пед не в машине или натив не ответил.
function Game.vehicle_of_ped(ped)
    local ok, h = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not ok or h == nil or not vise.native.handle_valid(h) then return nil end
    if not Game.exists(h) then return nil end
    return h
end

-- Ближайший пед к точке. Перебираются комбинации флагов, пока не найдётся новый живой пед
-- в пределах radius от игрока. Уже виденного, мёртвого и далёкого педа пропускаем.
local function closest_ped_at(px, py, pz, x, y, r, radius, player, seen, out, cap)
    for _, flags in ipairs(Game.CLOSEST_PED_FLAGS) do
        local buf = buffer.create(16)
        local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
            x, y, pz, r, flags[1], flags[2], buf, flags[3], flags[4], flags[5], flags[6])
        if ok and found == true then
            local raw = Game.handle_at(buf, 0)
            if not vise.native.handle_valid(raw) then return end
            if not seen[raw] then
                seen[raw] = true
                local h = Game.valid_ped(raw, player)
                if h ~= nil then
                    local oke, ex, ey, ez = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", raw, true)
                    if oke then
                        local dx, dy, dz = ex - px, ey - py, ez - pz
                        if math.sqrt(dx * dx + dy * dy + dz * dz) <= radius then
                            if #out < cap then table.insert(out, h) end
                            return
                        end
                    end
                end
            end
        end
    end
end

-- Педы вокруг игрока: ближайший к игроку и ближайшие к точкам сетки.
function Game.sweep_peds(player, radius, grid, phase, phases, max_count)
    local out = {}
    local seen = {}
    local okc, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", player, true)
    if not okc then return out end
    local cap = max_count or 8
    closest_ped_at(px, py, pz, px, py, radius, radius, player, seen, out, cap)
    for _, p in ipairs(Game.sweep_points(px, py, pz, radius, grid, phase, phases)) do
        if #out >= cap then break end
        closest_ped_at(px, py, pz, p.x, p.y, p.r, radius, player, seen, out, cap)
    end
    return out
end

-- Пед под прицелом игрока. В этой сборке первый аргумент — индекс игрока (int), а не хэндл.
function Game.target_entity(player_index, player)
    local out = buffer.create(16)
    local ok, found = call("PLAYER::GET_PLAYER_TARGET_ENTITY", "i32,buf->b", player_index, out)
    if not ok or found ~= true then return nil end
    return Game.valid_ped(Game.handle_at(out, 0), player)
end

-- Снимок педов. Источники: handles — педы, найденные перебором; цель под прицелом
-- и педы, которых мод уже видел (known). track_hits включает чтение «кто нанёс урон»
-- сразу после чтения кости.
function Game.snapshot_peds(player, handles, track_hits, known)
    local out = {}
    local seen = {}
    local function add(h)
        if h == nil or h == player or seen[h] then return end
        if not Game.exists(h) or not Game.is_ped(h) then return end
        seen[h] = true
        local bone = Game.last_damage_bone(h)
        local hit = nil
        if track_hits then
            hit = Game.damaged_by(h, player)
            Game.clear_last_damage(h)
        end
        local hag = Game.height_above_ground(h)
        local lying = Game.is_lying(h)
        local entry = {
            key = h,
            health = Game.health(h) or 0,
            armour = Game.armour(h),
            in_vehicle = Game.in_vehicle(h),
            height = hag,
            lying = lying,
            head = Game.head_above_root(h),
            dead = Game.is_dead(h),
            dying = Game.is_dying(h),
            bone = bone,
            zone = Game.zone_for(h, bone),
            hit_by_player = hit,
        }
        table.insert(out, entry)
    end

    for _, h in ipairs(handles or {}) do
        add(h)
    end
    add(Game.target_entity(Game.player_index(), player))
    if type(known) == "table" then
        for _, h in ipairs(known) do
            add(h)
        end
    end
    return out
end

-- Раньше здесь вызывался PED::SET_PED_TO_PLAYER_WEAPON_DAMAGE_MODIFIER. Проверка в игре (20.12.2026) показала,
-- что он снижает урон педа ПО игроку, а не урон игрока по педу: педы умирали с одного выстрела в корпус,
-- а полиция с резиной не наносила урона и не могла оглушить. Урон игрока ослабляется целиком, через
-- Game.set_ped_outgoing_damage(игрок), поэтому по отдельному педу ничего делать не нужно.
function Game.set_player_damage_to_ped(_ped, mult)
    return type(mult) == "number"
end

-- Запас здоровья педу на время резины: потолок и здоровье поднимаются на extra, пуля снимает часть запаса
-- и не может убить. Возвращает запись для Game.unbuffer_ped или nil, если натив не ответил.
function Game.buffer_ped(ped, extra)
    if type(extra) ~= "number" or extra <= 0 then return nil end
    local health = Game.health(ped)
    local okm, max = call("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    if health == nil or health <= 0 or not okm or type(max) ~= "number" or max <= 0 then return nil end
    -- Выстрел в голову убивал педа и с запасом 100000 (в логе 100150 -> 0, урон от игрока).
    -- Множитель урона в голову ставится 1: тогда это обычное попадание.
    call("PED::_SET_PED_HEADSHOT_DAMAGE_MULTIPLIER", "h,f32->", ped, 1.0)
    if max > extra then
        -- Запас уже выдан прошлой копией скрипта (перезагрузка): второй раз не выдаём.
        call("PED::DISABLE_PED_INJURED_ON_GROUND_BEHAVIOUR", "h->", ped)
        Game.cap_injury(ped, 0)
        return { max = max - extra, health = math.max(1, math.min(health, max) - extra) }
    end
    if not call("PED::SET_PED_MAX_HEALTH", "h,i32->", ped, max + extra) then return nil end
    Game.set_health(ped, health + extra)
    -- Игра сама переводит подстреленного педа в состояние «ранен, лежит» и ставит ему здоровье 10
    -- (в логе 100044 -> 10, урон не от игрока). Это поведение педу отключается.
    call("PED::DISABLE_PED_INJURED_ON_GROUND_BEHAVIOUR", "h->", ped)
    Game.cap_injury(ped, 0)
    -- ENTITY::SET_ENTITY_INVINCIBLE здесь не ставить: с неуязвимыми педами игра зависла и упала (20.12.2026),
    -- последняя запись лога - здоровье неуязвимого педа 5050 -> 10.
    return { max = max, health = health }
end

-- Диагностика запаса: здоровье и три потолка здоровья педа, как их отдаёт игра.
function Game.health_report(ped)
    local _, pm = call("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    local _, em0 = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
    local _, em1 = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, true)
    return string.format("здоровье %s, потолок педа %s, потолок сущности %s / %s",
        tostring(Game.health(ped)), tostring(pm), tostring(em0), tostring(em1))
end

-- Состояние педа для диагностики: смертельно ранен, корчится на земле.
function Game.injury_state(ped)
    local ok1, fatal = call("PED::IS_PED_FATALLY_INJURED", "h->b", ped)
    local ok2, writhe = call("TASK::IS_PED_IN_WRITHE", "h->b", ped)
    return ok1 and fatal == true, ok2 and writhe == true
end

-- Снять с педа запас здоровья, оставшийся от прошлых версий скрипта: потолок выше extra означает,
-- что запас на нём есть. Возвращает true, если что-то снято.
function Game.strip_buffer(ped, extra)
    if type(extra) ~= "number" or extra <= 0 or not Game.exists(ped) or Game.is_dead(ped) then return false end
    local okm, max = call("PED::GET_PED_MAX_HEALTH", "h->i32", ped)
    if not okm or type(max) ~= "number" or max <= extra then return false end
    local health = Game.health(ped)
    if health == nil then return false end
    Game.set_health(ped, math.max(1, math.min(health, max) - extra))
    call("PED::SET_PED_MAX_HEALTH", "h,i32->", ped, max - extra)
    Game.cap_injury(ped, 6)
    return true
end

-- Диагностика: как игра сама описывает состояние педа после попадания.
function Game.ped_state_report(ped)
    local _, fatal = call("PED::IS_PED_FATALLY_INJURED", "h->b", ped)
    local _, writhe = call("TASK::IS_PED_IN_WRITHE", "h->b", ped)
    local _, ko = call("PED::WAS_PED_KNOCKED_OUT", "h->b", ped)
    local _, stun = call("PED::IS_PED_BEING_STUNNED", "h,i32->b", ped, 0)
    return string.format("мёртв %s, смертельно ранен %s, корчится %s, в нокауте %s, оглушён игрой %s",
        tostring(Game.is_dead(ped)), tostring(fatal), tostring(writhe), tostring(ko), tostring(stun))
end

-- Снять запас: педу возвращаются прежние потолок и здоровье. Мёртвого педа не трогаем.
-- Верхняя граница уровня ранения педа (0 - здоров ... 6). Пуля переводит педа на уровень 3
-- ("смертельно ранен", здоровье падает до трети) только когда граница не ниже 3: это проверяет код игры
-- по RVA 0x26D4AC8. В профиле натив назван _SET_PED_MIN_INJURY_LEVEL, но по коду (0x4BBD070) он пишет
-- именно верхнюю границу (+0xB4, по умолчанию 6).
function Game.cap_injury(ped, level)
    return (call("PED::_SET_PED_MIN_INJURY_LEVEL", "h,i32->", ped, level))
end

function Game.unbuffer_ped(ped, rec)
    if type(rec) ~= "table" or not Game.exists(ped) or Game.is_dead(ped) then return false end
    Game.cap_injury(ped, 6)
    Game.set_health(ped, rec.health)
    return call("PED::SET_PED_MAX_HEALTH", "h,i32->", ped, rec.max)
end

function Game.set_ped_outgoing_damage(ped, mult)
    local all_ok = true
    for dmg_type = 0, 18 do
        local ok = call("PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE", "h,i32,f32->", ped, dmg_type, mult)
        if not ok then all_ok = false end
    end
    return all_ok
end

-- Множитель урона конкретного оружия для педа (в игре: _SET_DAMAGE_MODIFIER_FOR_WEAPON).
function Game.set_weapon_damage(ped, weapon_hash, mult)
    local ok = call("PED::_SET_DAMAGE_MODIFIER_FOR_WEAPON", "h,u32,f32->", ped, weapon_hash, mult)
    return ok
end

-- Свой текст для текстовой метки игры (натив VISE, подпись из SDK: lib/game_ui.luau).
-- true — VISE принял текст; false — у игры нет такой метки; nil — натива нет.
function Game.set_text_label(hash, words)
    if type(words) ~= "string" or #words == 0 then return false end
    local b = buffer.create(#words + 1) -- последний байт остаётся нулём
    buffer.writestring(b, 0, words)
    local ok, v = call("VISE::_SET_TEXT_LABEL", "u32,buf->b", hash, b)
    if not ok then return nil end
    return v == true
end

-- Собственный ответ игры: считает ли она оружие несмертельным.
function Game.weapon_non_lethal(weapon_hash)
    local ok, v = call("WEAPON::_IS_WEAPON_NON_LETHAL", "u32->b", weapon_hash)
    if not ok then return nil end
    return v == true
end

function Game.wanted_level(player)
    local ok, v = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
    if not ok or type(v) ~= "number" then return 0 end
    return v
end

-- Снять кровь с педа.
function Game.clear_blood(h)
    return call("PED::CLEAR_PED_BLOOD_DAMAGE", "h->", h)
end

-- Размер обоймы ствола. nil — натив не ответил.
function Game.max_ammo_in_clip(h, weapon_hash)
    if type(weapon_hash) ~= "number" then return nil end
    local ok, v = call("WEAPON::GET_MAX_AMMO_IN_CLIP", "h,u32->i32", h, weapon_hash)
    if not ok or type(v) ~= "number" then return nil end
    return v
end

-- Диагностика патронов: тип патронов ствола и запас этого типа у педа. nil — натив не ответил.
function Game.ammo_state(h, weapon_hash)
    if type(weapon_hash) ~= "number" then return nil, nil end
    local ok, t = call("WEAPON::GET_PED_AMMO_TYPE_FROM_WEAPON", "h,u32->u32", h, weapon_hash)
    if not ok or type(t) ~= "number" then return nil, nil end
    local ok2, n = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", h, t)
    if not ok2 or type(n) ~= "number" then return t, nil end
    return t, n
end

-- Переключить ствол педа на другой тип патронов из списка этого ствола. Игра ищет тип в списке
-- патронов ствола (код 0x4AA3CB0) и, если его там нет, ничего не делает.
function Game.set_weapon_ammo_type(h, weapon_hash, ammo_type)
    return (call("WEAPON::_SET_AMMO_TYPE_FOR_PED_WEAPON", "h,u32,u32->", h, weapon_hash, ammo_type))
end

-- Тип патронов, которым сейчас заряжено оружие в руках педа. GET_PED_AMMO_TYPE_FROM_WEAPON для этого
-- не годится: по коду (0x5A8C920) он всегда отдаёт первый тип из списка ствола.
function Game.current_ammo_type(h)
    -- Не GET_WEAPON_OBJECT_FROM_PED: тот натив отделяет оружие от педа, и оно падает на землю.
    local ok, obj = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", h, 0)
    if not ok or not vise.native.handle_valid(obj) then return nil end
    local ok2, t = call("WEAPON::_GET_CURRENT_AMMO_TYPE_OF_PED_WEAPON_OBJECT", "h,h->u32", h, obj)
    if not ok2 or type(t) ~= "number" then return nil end
    return t
end

-- Запас патронов заданного типа у педа.
function Game.ammo_by_type(h, ammo_type)
    local ok, n = call("WEAPON::GET_PED_AMMO_BY_TYPE", "h,u32->i32", h, ammo_type)
    if not ok or type(n) ~= "number" then return nil end
    return n
end

-- Выставить запас патронов заданного типа. Четвёртый аргумент натива - причина. Прибавить можно и с 0, а
-- уменьшить игра даёт только с причиной из своего списка (код 0x11FC840), иначе молча ничего не делает.
local REASON_USED = 1368284188 -- joaat("USED")
function Game.set_ammo_by_type(h, ammo_type, amount, reason)
    return (call("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", h, ammo_type, amount, reason or 0))
end

-- Переложить n патронов из одного типа в другой. Сначала снимает и проверяет, что снялось: из ничего патроны
-- не появляются. Что не поместилось, возвращается. Ответ: сколько переложено и удалось ли снять.
function Game.move_ammo(h, from, to, n)
    local had, have = Game.ammo_by_type(h, from), Game.ammo_by_type(h, to)
    if had == nil or have == nil or n <= 0 or had < n then return 0, false end
    Game.set_ammo_by_type(h, from, had - n, REASON_USED)
    if Game.ammo_by_type(h, from) ~= had - n then return 0, false end
    Game.set_ammo_by_type(h, to, have + n)
    local got = math.max(0, (Game.ammo_by_type(h, to) or have) - have)
    if got < n then Game.set_ammo_by_type(h, from, had - got) end
    return got, true
end

-- Нанести урон педу от лица атакующего с указанным оружием.
function Game.apply_damage(ped, amount, attacker, weapon_hash)
    if type(amount) ~= "number" or amount <= 0 or type(weapon_hash) ~= "number" then return false end
    return call("PED::APPLY_DAMAGE_TO_PED", "h,i32,i32,h,b,u32->",
        ped, math.floor(amount + 0.5), 0, attacker, false, weapon_hash)
end

-- Нулевой 64-битный хэш модели строкой: «любая модель».
local U64_ZERO = "0x" .. string.rep("0", 16)

-- Машины вокруг игрока: ближайшая к игроку и ближайшие к точкам сетки.
-- Третий аргумент GET_CLOSEST_VEHICLE в сборке 1.0.2.1 — 64-битный хэш модели
-- (каталог сборки и SDK: v3,f32,u64,i32->h), ноль — любая модель.
function Game.sweep_vehicles(player, radius, grid, phase, phases, max_count)
    local out = {}
    local seen = {}
    local okc, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", player, true)
    if not okc then return out end
    local cap = max_count or 8

    local function at(x, y, r)
        local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", x, y, pz, r, U64_ZERO, 0)
        if not ok or h == nil or not vise.native.handle_valid(h) or seen[h] then return end
        seen[h] = true
        local oke, ex, ey, ez = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        if not oke then return end
        local dx, dy, dz = ex - px, ey - py, ez - pz
        if math.sqrt(dx * dx + dy * dy + dz * dz) > radius then return end
        if not Game.is_vehicle(h) then return end
        if #out < cap then table.insert(out, h) end
    end

    at(px, py, radius)
    for _, p in ipairs(Game.sweep_points(px, py, pz, radius, grid, phase, phases)) do
        if #out >= cap then break end
        at(p.x, p.y, p.r)
    end
    return out
end

-- Резиновый ствол в руках: покрышки не лопаются, бак не пробивается и не горит.
function Game.protect_vehicle(v)
    local a = call("VEHICLE::SET_VEHICLE_TYRES_CAN_BURST", "h,b->", v, false)
    local b = call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_DAMAGE", "h,b->", v, true)
    local c = call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_FIRES", "h,b->", v, true)
    return a and b and c
end

-- Обычное поведение машины.
function Game.restore_vehicle(v)
    local a = call("VEHICLE::SET_VEHICLE_TYRES_CAN_BURST", "h,b->", v, true)
    local b = call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_DAMAGE", "h,b->", v, false)
    local c = call("VEHICLE::SET_DISABLE_VEHICLE_PETROL_TANK_FIRES", "h,b->", v, false)
    return a and b and c
end

-- Сущность под прицелом игрока: пед, машина или объект. nil — под прицелом ничего нет.
function Game.target_any(player_index)
    local out = buffer.create(16)
    local ok, found = call("PLAYER::GET_PLAYER_TARGET_ENTITY", "i32,buf->b", player_index, out)
    if not ok or found ~= true then
        -- Захвата цели нет: берём то, во что игрок целится свободным прицелом.
        out = buffer.create(16)
        ok, found = call("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "i32,buf->b", player_index, out)
        if not ok or found ~= true then return nil end
    end
    local h = Game.handle_at(out, 0)
    if not vise.native.handle_valid(h) then return nil end
    if not Game.exists(h) then return nil end
    return h
end

function Game.is_object(h)
    local ok, v = call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", h)
    return ok and v == true
end

function Game.set_can_be_damaged(h, on)
    return call("ENTITY::SET_ENTITY_CAN_BE_DAMAGED", "h,b->", h, on)
end

return Game
