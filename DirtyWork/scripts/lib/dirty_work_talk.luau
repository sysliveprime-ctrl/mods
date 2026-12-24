--!nonstrict
-- Dirty Work: разговоры. Короткие перепалки между тобой и тем, кто едет или работает с тобой: когда кто-то садится в твою машину,
-- по пути к делу, когда ты проверяешь напарника, и в драке. Там, где у игры есть записанная реплика, которая подходит, этот
-- человек говорит её вслух, своим голосом (ничего не добавляется, играет то, что уже есть в игре). Всё остальное —
-- написано, субтитрами.
local UI = require("ui_kit")
local Keys = require("dirty_work_keys")
local Prompt = Keys.Prompt
local WorldNav = require("world_nav")
local T = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return type(h) == "string" and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h) return N("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" then return x, y, z end
    return nil
end
local function riding(h) return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true end

-- Что они говорят. Каждая запись — перепалка: они, ты, они... (">" впереди — это ты).
local L = {}
L.ride = { -- кто-то садится
    { "Эй. Как дела?", ">Нормально. Пристегнись." },
    { "Здарова. Как жизнь, брат?", ">Жаловаться не буду. У тебя?", "Да всё то же." },
    { "Йо. Классная тачка.", ">Ничего не трогай." },
    { "Эй, эй. Ты цел?", ">Да, я норм. Ты?", "Всегда." },
    { "Как жизнь?", ">Тебе скажу." },
    { "Вот и ты. Как сам?", ">Занято. Ты знаешь как.", "Да, знаю." },
    { "Ценю, что подобрали.", ">Да не стоит." },
    { "Чёрт, тут жарко. Включи кондей.", ">Уже включён." },
    { ">Садись. Как дела?", "Нормально, нормально. Лучше, когда сяду." },
    { ">Эй. Ты в порядке?", "Да. Длинный день. А у тебя?", ">То же." },
}
L.stranger = {
    { "Эй. Спасибо, что подобрали.", ">Не за что. Куда едем?" },
    { "Как дела? Как день?", ">Пока ничего." },
    { "Здорово. Классная машина.", ">Спасибо. Ремень." },
    { ">Эй. Как жизнь?", "Нормально. У тебя?", ">Еду." },
    { ">Здарова.", "Привет, брат. Ценю." },
}
L.job = { -- напарник садится на дело
    { "Здарова. С кем сегодня встречаемся?", ">Скажу по пути.", "Ладно мне." },
    { "Эй. Что-нибудь перекусить взял?", ">Мы на работе.", "Значит, нет." },
    { "Как дела? Выглядишь готовым.", ">Я всегда готов." },
    { "Ладно, я в деле. Как делаем?", ">Тихо, если можно.", "А если нельзя?", ">Громко." },
    { ">Эй. Готов?", "Рождён готов. Веди." },
    { ">Как дела?", "Спроси, когда закончим." },
    { "Йо. Маска в кармане. Погнали.", ">Держи её там, пока близко." },
}
L.hot = { -- садятся, когда полиция или банда сзади
    { "Погнали, погнали, погнали!", ">Еду!" }, { "Веди! Чего стоишь?", ">Держись за что-нибудь." },
    { "Это было близко. Двигай!", ">Ляг." }, { "Я в деле! Газуй!" },
}
L.near = { -- последний отрезок
    { "Почти приехали. Ты нормально?", ">Я ладно. Держись меня.", "Прямо за тобой." },
    { "То место впереди?", ">То самое. Жди моего сигнала.", "Понял. Ты первый." },
    { ">Мы близко. Ты готов?", "Да. Скажи, когда." },
    { ">Никто не стреляет, пока я не скажу. Ясно?", "Ты главный." },
    { "Сердце колотится. Это нормально?", ">Значит, ты в тонусе." },
}
L.before = { -- ты проверяешь их перед началом
    { ">Ты нормально?", "Да, я ладно. Жду тебя." },
    { ">Как чувствуешь?", "Как будто это должно кончиться. Давай." },
    { ">Готов к этому?", "Насколько смогу. Ты веди." },
    { ">Сомнения есть?", "Были в машине. Теперь ушли." },
    { ">Помни, я стреляю первым.", "Помню. Подберу того, кто рядом с твоим." },
    { ">Ты уверен, что ладно?", "Ещё раз спроси — я начну волноваться." },
}
L.after = {
    { ">Ты цел?", "Ни царапины. А ты?", ">Я ладно." },
    { ">Как держишься?", "Руки трясутся. В остальном норм." },
    { ">Ты хорошо сработал.", "Долго тебя просить." },
    { ">Все целы?", "Насколько я вижу. Давай уйдём отсюда." },
    { ">Это было громко.", "Чуть-чуть. Но я ладно. Спасибо, что спросил." },
    { ">Ты в порядке?", "Да. Уши звенят. Что ты сказал?" },
}
L.hurt = {
    { ">Ты кровью истекаешь.", "Ничего. Ладно, что-то есть.", ">Не вертись. Я тут." },
    { ">Куда попал?", "В бок. Не дави. Ой. Я сказал — не надо.", ">Вот. Это задержит." },
    { ">Говори. Насколько плохо?", "Адски щиплет. Ходить ещё могу.", ">Дай забинтую." },
}
L.bad = {
    { ">Эй. Эй, смотри на меня. Ты ещё здесь?", "Еле. Скажи, что выглядит лучше, чем ощущается.", ">Выглядит нормально. Держись." },
    { ">Не бросай меня.", "Не собирался. Помочь можешь?", ">Я тут. Дыши." },
}
L.hit = { "Меня зацепили!", "Попали! Я ещё стою!", "Ах! Откуда это?", "Мне в руку!", "Это больно!", "Везение, и всё!",
    "Я ладно! Продолжай!", "Кто-нибудь, снимите этого с меня!", "Серьёзно? Хорошую куртку?" }
L.open = { "Вот и так!", "Твой!", "Я того, что рядом с ним!", "Двигаюсь!", "Открой по ним!", "Прикрываю!" }
L.kill = { "Взят!", "Он валится!", "Один меньше!", "Уложил его!", "Лежи!" }
L.seen = { "Нас спалили!", "Он смотрит прямо на нас!", "Вот и тихости!", "Нас заметили!" }

L.ask = { "Эй, брат, тебе высадить?", ">Тебе домой нужно?", ">Куда тебя высадить?", ">Прогнать тебя домой?" }
L.yes = { "Да, было бы отлично. Отвези меня к %s.", "Не против? Тогда %s, пожалуйста.", "Конечно. %s. За бензинплачу. Шучу.", "Да. %s. Ноги сегодня отваливаются." }
L.phone = { "Не, я вызову машину. Нас не должно быть вместе видно.", "Я ладно, вызову Uber.", "Уже едет. Езжай, я в порядке.", "Ценю, но я вызову машину. Так безопаснее." }
L.walk = { "Не, тут хорошо. Мне воздух нужен.", "Пойду пешком. Прояснит голову.", "Тут нормально. Я кого-то знаю за углом." }
L.thanks = { { "Это мне. Спасибо за поездку.", ">Всегда. Не попадайся." }, { "Тут идеально. Позови на следующий раз.", ">Знаешь, позову." }, { "Ценю. Иди домой, поспи.", ">И тебе." } }
L.deal = {
    { "Ты вовремя. Мне это нравится.", ">Деньги есть?", "Мешок есть?" },
    { "Это всё?", ">Это всё. Всё до единого.", "Покажи." },
    { ">Тихо тут.", "Поэтому я выбрал это. Покажи." },
    { "Мои парни нервничают, так что давай коротко.", ">Коротко мне тоже." },
    { ">Твои знакомые?", "Они просто смотрят. Положи сюда." },
}
L.dealt = { "Вес на месте. Рад был иметь дело.", "Вот что мне нравится. Твои деньги там.", "Хорошо. В следующий раз столько же.", "Чистая работа. Нас здесь никогда не было." }
L.trunk = { "Открой багажник. Пошли.", "Это кладем назад. Загружай." }
L.worn = { "Это я приберу. Загружай.", "Это остаётся при мне. Двигаемся." }
L.setup = { "План изменился. Мешок оставь, уходи.", "Ничего личного. Мешок остаётся, ты — нет.", "Ты один пришёл? Это ошибка." }
L.off = { "Что за чёрт? Сделка срывается!", "Это обман! Свалите их!", "Стреляйте! Стреляйте!" }
L.stick = {
    { ">Не двигайся. Отдай.", "Хорошо! Хорошо! Забирай, только не стреляй!" },
    { ">Ты знаешь, что это. Опорожни карманы.", "Пожалуйста. У меня семья. Вот, вот!" },
    { ">Медленно-медленно. Что у тебя есть?", "Всё здесь! Забирай!" },
    { ">Руки. Сейчас отдай, что несёшь.", "Ты не знаешь, чьё это. Ладно! Ладно!" },
}
L.down = { "Меня зацепили. Не могу встать.", "Ах. Плохо. Не бросай меня здесь.", "Я не чувствую... просто иди сюда!", "Я валюсь! Я валюсь!" }
L.help = { ">Держись. Смотри на меня.", ">Я тут. Дыши.", ">Не сегодня. Слышишь? Не сегодня." }
L.lift = { ">Вставай. Я подхвачу.", ">Давай, мы уходим. Держись.", ">Тяжелее, чем выглядишь." }
L.up = { "Ладно. Ладно, я встал. Я тебе должен.", "Это болело сильнее, чем выстрел. Спасибо.", "Я могу ходить. Кажется, могу." }
L.drive = { { "Холодно. Почему так холодно?", ">Говори со мной. Почти приехали." }, { "Если я не выберусь...", ">Замолчи. Выберешься." }, { "Ты ведёшь как моя мать.", ">Хорошо. Злись на меня." } }
L.fight = { "Ты не того выбрал!", "Не сегодня!", "Ты думаешь, ты первый, кто пытается?" }
local last = {} -- what was said lately, so it doesn't come round again soon
local function fresh(kind)
    local list, used = L[kind], last[kind] or {}
    last[kind] = used
    local i = 1
    for _ = 1, 12 do
        i = math.random(#list)
        if not table.find(used, i) then break end
    end
    table.insert(used, i)
    while #used > math.max(1, #list // 2) do table.remove(used, 1) end
    return list[i]
end
local screen = require("dirty_work_say")
local function show(who, text, seconds)
    screen.say(who, text, seconds)
end
-- Настоящие голоса -----------------------------------------------------------------------------------------------------
-- Как выглядит запрос к игре описано в заметках самой VISE (docs/re-deep/ambient-speech-1.0.2.1.md).
T.know = {} -- ped = name: the rest of your crew
T.peds = {} -- name = who that is right now
local HELLO = { "GREET_BUDDY", "GREET_FRIENDLY", "GENERIC_GREET" }
local ANSWER = { "GREET_RESPONSE", "GREET_FRIENDLY", "GENERIC_GREET" }
local YES = { "GENERIC_AGREE" }
-- Обмены: кто (истина — это ты) и реплики, которые подходят, лучшие первыми.
local SAY = {
    ride = { { true, HELLO }, { false, ANSWER } }, stranger = { { true, { "GREET_FRIENDLY" } }, { false, ANSWER } }, job = { { true, HELLO }, { false, ANSWER } },
    hot = { { false, { "GENERIC_SHOCKED_HIGH", "GENERIC_FRIGHTENED_HIGH" } } },
    before = { { true, HELLO }, { false, YES } }, after = { { true, HELLO }, { false, { "GENERIC_EXCITED", "GENERIC_IMPRESSED", "GENERIC_AGREE" } } },
    thanks = { { false, { "THANKS_FRIENDLY" } }, { true, YES } },
}
local ONE = {
    up = { "THANKS_FRIENDLY" }, down = { "DYING_HELP", "GENERIC_SHOCKED_HIGH", "GENERIC_CURSE_HIGH" },
    hit = { "GENERIC_CURSE_HIGH", "GENERIC_SHOCKED_HIGH", "GENERIC_FRIGHTENED_HIGH" }, open = { "FIGHT", "COVER_ME", "MOVE_IN" },
    kill = { "GENERIC_EXCITED", "GENERIC_IMPRESSED", "VOCAL_FX_MOCK" }, seen = { "TAKE_COVER", "GENERIC_SHOCKED", "FALL_BACK" },
}
local marks = {}
local function mark(line) -- the game looks lines up by the hash of the name before its last mixing step
    local h = marks[line]
    if h == nil then
        h = 0
        for i = 1, #line do
            h = bit32.band(h + string.byte(string.lower(string.sub(line, i, i))), 0xFFFFFFFF)
            h = bit32.band(h + bit32.lshift(h, 10), 0xFFFFFFFF)
            h = bit32.bxor(h, bit32.rshift(h, 6))
        end
        marks[line] = h
    end
    return h
end
T.mark = mark
local mouth = {}
local function speaking(ped)
    return N("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped) == true or (N("AUDIO::_GET_PLAYING_SPEECH_CONTEXT", "h->u32", ped) or 0) ~= 0
end
local function you() return N("PLAYER::PLAYER_PED_ID", "->h") end
-- Первая из этих реплик, которую этот человек записал, или nil.
local function has(ped, lines)
    if not there(ped) or dead(ped) then return nil end
    for _, line in ipairs(lines) do
        if N("AUDIO::DOES_CONTEXT_EXIST_FOR_THIS_PED", "h,u32,b->b", ped, mark(line), false) == true then return line end
    end
    return nil
end
local function say(ped, line, loud)
    if mouth[ped] ~= nil then mouth[ped].t, mouth[ped].said = 0, false end
    N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, false)
    local b = buffer.create(0x60)
    buffer.writeu32(b, 0x10, mark(line))
    buffer.writeu32(b, 0x18, 0xFFFFFFFF) -- any take of it
    buffer.writeu32(b, 0x1C, vise.joaat(if loud then "SPEECH_PARAMS_FORCE_SHOUTED" else "SPEECH_PARAMS_FORCE"))
    buffer.writeu32(b, 0x24, 4)
    buffer.writeu32(b, 0x28, 2)
    buffer.writeu32(b, 0x40, 2)
    buffer.writeu8(b, 0x44, 1)
    buffer.writeu8(b, 0x46, 1)
    return N("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", ped, b) == true
end
T.has, T.say = has, say
-- Никто не бормочет что-то своё поверх обмена: ped = секунд осталось.
local still = {}
local function be_still(ped, seconds)
    still[ped] = seconds
    N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, true)
end
local function still_step(dt)
    for ped, t in pairs(still) do
        still[ped] = t - dt
        if t - dt <= 0 then
            still[ped] = nil
            if there(ped) then N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, false) end
        end
    end
end
-- Один за другим: { ped, line, with = второй }. Следующий ждёт, пока последний не закончит по-настоящему.
local acts, act = {}, nil
local function acts_step(dt)
    if act == nil then
        if #acts == 0 then return end
        act = table.remove(acts, 1)
        act.t, act.wait, act.calm = 0, 0, 0
    end
    if not there(act.ped) or dead(act.ped) then act = nil return end
    act.t += dt
    if not act.on then
        -- сначала глоток тишины, от обоих
        act.calm = if speaking(act.ped) or (act.with ~= nil and there(act.with) and speaking(act.with)) then 0 else act.calm + dt
        if act.calm < 0.35 and act.t < 6 then return end
        if act.calm < 0.35 then act = nil return end -- they won't stop talking: leave it
        if act.with ~= nil and there(act.with) then be_still(act.with, 10) end
        still[act.ped] = nil
        if not say(act.ped, act.line) then act = nil return end
    T.log("голос: " .. act.line)
        act.on, act.t, act.quiet = true, 0, 0
        return
    end
    if speaking(act.ped) then
        act.heard, act.quiet = true, 0
    else
        act.quiet += dt
    end
    -- начинается не сразу; конец, когда услышано и потом остановилось
    if (act.heard and act.quiet > 0.25) or (not act.heard and act.t > 2) or act.t > 9 then
        be_still(act.ped, 10)
        act = nil
    end
end
local function perform(kind, name)
    local ped, plan = T.peds[name], SAY[kind]
    if plan == nil or ped == nil or not there(ped) then return false end
    local out, theirs = {}, false
    for _, p in ipairs(plan) do
        local from = if p[1] then you() else ped
        local line = has(from, p[2])
        if line ~= nil then
            theirs = theirs or not p[1]
            table.insert(out, { ped = from, line = line })
        end
    end
    if not theirs then return false end -- they have no voice for this: it's written instead
    for _, a in ipairs(out) do
        a.with = if a.ped == ped then you() else ped
        table.insert(acts, a)
    end
    return true
end
local function voice(kind, name, loud)
    local ped, lines = T.peds[name], ONE[kind]
    if lines == nil or ped == nil or not there(ped) then return false end
    if speaking(ped) then return true end -- already saying something of their own
    local own = {}
    for _, line in ipairs(lines) do if has(ped, { line }) ~= nil then table.insert(own, line) end end
    if #own == 0 then return false end
    return say(ped, own[math.random(#own)], loud)
end
T.me = "ВЫ" -- имя главного героя, заполняется модом
T.log = function(_) end
local talking = 0
-- Обмен с кем-то.
function T.chat(kind, name)
    if talking > 0 or act ~= nil or #acts > 0 then return false end
    if perform(kind, name) then return true end
    for _, line in ipairs(fresh(kind)) do
        local mine = string.sub(line, 1, 1) == ">"
        local text = if mine then string.sub(line, 2) else line
        local seconds = 1.3 + #text * 0.045
        show(if mine then T.me else name, text, seconds)
        talking += seconds
    end
    return true
end
function T.line(kind, name, mine) -- one line, straight away
    if not mine and voice(kind, name) then return end
    local text = fresh(kind)
    if string.sub(text, 1, 1) == ">" then text, mine = string.sub(text, 2), true end
    local seconds = 1.3 + #text * 0.045
    show(if mine then T.me else name, text, seconds)
    talking += seconds
end
function T.free() return talking <= 0 and act == nil and #acts == 0 end
-- Один крик в драке; никогда два в несколько секунд.
local quiet = 0
function T.shout(kind, name)
    if quiet > 0 or talking > 0 then return end
    quiet = 5 + math.random() * 4
    if voice(kind, name, true) then return end
    show(name, fresh(kind), 1.6)
end

-- Что они говорят сами: когда кто-то что-то сказал, их держат в тишине какое-то время.
-- own: один из персонажей сюжета, со своим голосом. Им разрешено говорить больше, чем наёмному.
function T.hush(ped, dt, own)
    local m = mouth[ped]
    if m == nil then
        m = { t = 0, said = false }
        mouth[ped] = m
    end
    if m.t > 0 then
        m.t -= dt
        if m.t <= 0 then N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, false) end
        return
    end
    m.wait = (m.wait or 0) - dt
    if m.wait > 0 then return end
    m.wait = 0.15
    local now = N("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped) == true
    if m.said and not now then
        m.t = if own then 7 + math.random() * 6 else 14 + math.random() * 12
        N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, true)
    end
    m.said = now
end
function T.unhush(ped)
    if mouth[ped] ~= nil and there(ped) then N("AUDIO::STOP_PED_SPEAKING", "h,b->", ped, false) end
    mouth[ped] = nil
end

-- Проверка напарника: встроенная подсказка игры на нём, когда вы рядом пешком.
local ask, ask_on, rest = nil, nil, 0
local function drop()
    if ask ~= nil then Prompt.remove(ask) end
    ask, ask_on = nil, nil
end
T.drop = function() drop() T.unhint() still_step(1e9) end
T.unhint = function() end
-- who = { ped, name, phase = "before" / "after", busy, ride = спрашивает, нужна ли им поездка }
local checked, hint = {}, nil
local function unhint()
    if hint ~= nil then hint:remove() end
    hint = nil
end
local function ask_ride(who)
    T.line("ask", who.name, true)
    local answer, where_to = who.ride()
    if answer == "yes" then
        local text = string.format(fresh("yes"), where_to)
        show(who.name, text, 1.6 + #text * 0.045)
    elseif answer ~= nil then
        T.line(answer, who.name)
    end
    T.log("поездка домой: " .. tostring(answer))
end
function T.check(dt, who, me)
    rest = math.max(0, rest - dt)
    -- в машине с тобой, после дела
    if who ~= nil and who.ride ~= nil and not who.busy and rest == 0 and talking <= 0 and there(who.ped) and riding(me) and riding(who.ped) and not UI.busy() then
        if hint == nil then hint = Keys.label(who.ped, "{E} Нужна поездка домой?", { height = 0.9 }) end
        if vise.input.just_pressed("E") or vise.input.pad_just_pressed("X") then
            unhint()
            rest = 3
            ask_ride(who)
        end
    else
        unhint()
    end
    local near = false
    if who ~= nil and not who.busy and rest == 0 and talking <= 0 and there(who.ped) and not dead(who.ped) and not riding(me) and not riding(who.ped) and not UI.busy() then
        local x, y, z = where(who.ped)
        local px, py, pz = where(me)
        near = x ~= nil and px ~= nil and WorldNav.dist3d(x, y, z, px, py, pz) < 2.6
    end
    if not near then drop() return end
    if ask_on ~= who.ped then
        drop()
        ask_on = who.ped
        ask = Prompt.on(who.ped, if who.ride ~= nil and checked[who.ped] then "НУЖНА ПОЕЗДКА ДОМОЙ?" else "ПРОВЕРИТЬ " .. who.name, 0, 0, 0.35)
    end
    if (ask ~= nil and Prompt.pressed(ask)) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X") then
        drop()
        if who.ride ~= nil and checked[who.ped] then
            rest = 3
            ask_ride(who)
            return
        end
        checked[who.ped] = who.phase == "after" or nil
        rest = if who.ride ~= nil then 1 else 10
        local health, most = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", who.ped), N("ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", who.ped)
        local part = if type(health) == "number" and type(most) == "number" and most > 0 then health / most else 1
        N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", who.ped, me, 3000)
        T.log(string.format("проверил %s, здоровье %d%%", who.name, math.floor(part * 100)))
        if part < 0.8 then
            T.chat(if part < 0.45 then "bad" else "hurt", who.name)
            N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64->", who.ped, most, "0x0", "0x0") -- patched up
        else
            T.chat(who.phase, who.name)
        end
    end
end

T.unhint = unhint
-- Любой, кто садится, пока ты за рулём, здоровается, и ты тоже.
local NAMES = {}
for model, name in pairs({ player_story000_01 = "JASON", player_story000_00 = "LUCIA", cs_cal = "CAL", cs_brian_heder = "BRIAN", cs_andy = "ANDY" }) do
    NAMES[string.lower(vise.mm3_64(model))] = name
end
local car, since, greeted, look = nil, 0, {}, 0
function T.rides(dt, me, partner, hot)
    if partner ~= nil then T.peds[partner.name] = partner.ped end
    look -= dt
    if look > 0 then return end
    local step = 0.4 - look
    look = 0.4
    for ped, t in pairs(greeted) do
        greeted[ped] = t - step
        if t <= 0 then greeted[ped] = nil end
    end
    if not riding(me) then car = nil return end
    local v = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    if not there(v) then car = nil return end
    if N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, -1) ~= me then return end
    local new = car ~= v
    if new then car, since = v, 0 end
    since += step
    for seat = 0, 2 do
        local ped = N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, seat)
        if there(ped) and ped ~= me and not dead(ped) then
            local mine = partner ~= nil and partner.ped == ped
            if greeted[ped] == nil then
                greeted[ped] = 240
                -- кто уже сидит в машине, которую ты только что угнал, не для разговоров
                if (since > 1.2 or mine) and N("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped) ~= true then
                    local model = string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", ped)))
                    local name = if mine then partner.name else T.know[ped] or NAMES[model]
                    local kind = if hot then "hot" elseif (mine and partner.phase == "before") or T.know[ped] ~= nil then "job" elseif name ~= nil then "ride" else "stranger"
                    T.peds[name or "PASSENGER"] = ped
                    if kind ~= "hot" or mine then T.chat(kind, name or "PASSENGER") end
                    T.log((name or "пассажир") .. " сел")
                end
            else
                greeted[ped] = 240 -- всё ещё в машине
            end
        end
    end
end
function T.tick(dt)
    talking = math.max(0, talking - dt)
    still_step(dt)
    acts_step(dt)
    quiet = math.max(0, quiet - dt)
end
return T
