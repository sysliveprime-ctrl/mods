--!strict
-- The business (Leonida Films, by kziox): what the stars do to each other between two shows. Feuds, stolen roles, who is
-- ahead, and the news about it. No game calls in here; the player is one name on the list like anybody else.
local M = {}
export type Ctx = {
    people: { any }, films: { any }, form: () -> { number }, score: (any) -> number, me: () -> number, day: () -> number,
    load: (string) -> { any }, save: (string, { any }) -> (), tell: (string) -> (), quiet: () -> boolean,
}
local TOOK = { -- first the one who gets the part, then the one who had it
    "%s took a lead role from %s. The ink wasn't dry.", "%s outbid %s for a part. By one dollar.", "%s is in, %s is out. The studio blames the schedule.",
    "%s had lunch with a producer. %s lost a role over dessert.", "%s showed up at %s's audition. And got it.", "%s got the script first. %s got the news second.",
    "%s now has the trailer with the window. %s had it on Monday.", "%s replaced %s two days before the shoot.",
}
local SAID = { -- something in between, no harm done
    "%s, asked about %s: \"Who?\"", "%s купил(а) билборд напротив дома %s.", "%s sent %s a cactus. No card.", "%s and %s wore the same jacket. Neither went home to change.",
    "%s unfollowed %s. Then followed again, to be seen unfollowing.", "%s says %s is \"a very brave actor\".", "%s parked in %s's spot at the studio. All week.",
}
local AHEAD = { "%s moves ahead of %s in the race for the Neon Palm.", "%s overtakes %s. The bookmakers are awake.", "New leader in the feud: %s passes %s." }
local HIT = { "%s with %s and %s is the talk of the town.", "Critics stood up for %s, with %s and %s." }
local FLOP = { "%s with %s and %s opened to four people. One was asleep.", "%s: %s and %s would like you to forget it." }
local MAX_NEWS = 14

function M.new(c: Ctx): any
    local S = {} :: any
    local feuds: { any } = {}
    local news: { any } = {} -- newest first: icon, text, day of the season
    local N = #c.people
    local function name(i: number): string return c.people[i].name end
    local function pick(l: { string }): string return l[math.random(#l)] end
    for _, f in c.load("star_feuds") do
        local a, b, lead = tonumber(f[1]), tonumber(f[2]), tonumber(f[3])
        if a ~= nil and b ~= nil and c.people[a] ~= nil and c.people[b] ~= nil then table.insert(feuds, { a = a, b = b, lead = lead or 0 }) end
    end
    for _, f in c.load("star_news") do if type(f[2]) == "string" then table.insert(news, { icon = tostring(f[1]), text = f[2], day = tonumber(f[3]) or 0 }) end end
    local function save()
        local l = {}
        for _, f in feuds do table.insert(l, { f.a, f.b, f.lead }) end
        c.save("star_feuds", l)
        l = {}
        for _, n in news do table.insert(l, { n.icon, n.text, string.format("%.1f", n.day) }) end
        c.save("star_news", l)
    end
    S.save = save
    local told = 2 -- one story in three comes as a message, the rest waits in the app
    local function add(icon: string, text: string, loud: boolean?)
        table.insert(news, 1, { icon = icon, text = text, day = c.day() })
        while #news > MAX_NEWS do table.remove(news) end
        told += 1
        if (loud or told >= 3) and not c.quiet() then told = 0 c.tell(text) end
        save()
    end
    S.add = add

    -- where everybody stands: the two best films count, as with the jury
    function S.points(i: number): (number, number)
        local a, b, n = 0, 0, 0
        for _, f in c.films do if f.a == i or f.b == i then
            local s = c.score(f)
            n += 1
            if s > a then a, b = s, a elseif s > b then b = s end
        end end
        return if n == 0 then 0 elseif n == 1 then a - 5 else (a + b) / 2, n
    end
    function S.race(woman: boolean): { any }
        local l = {}
        for i = 1, N do if c.people[i].woman == woman then
            local p, n = S.points(i)
            if n > 0 then table.insert(l, { i = i, name = name(i), points = p, films = n }) end
        end end
        table.sort(l, function(x, y) return if x.points == y.points then x.name < y.name else x.points > y.points end)
        return l
    end
    -- a new season: the two big mouths each pick somebody, and two more pairs can't stand each other
    function S.new_season()
        table.clear(feuds)
        local free: { [boolean]: { number } } = { [true] = {}, [false] = {} }
        for i = 1, N do if i < 13 or i > 16 then table.insert(free[c.people[i].woman == true], i) end end
        local function one(woman: boolean): number return table.remove(free[woman], math.random(#free[woman])) :: number end
        table.insert(feuds, { a = 13, b = one(false), lead = 0 })
        table.insert(feuds, { a = 14, b = one(true), lead = 0 })
        for _, w in { true, false } do table.insert(feuds, { a = one(w), b = one(w), lead = 0 }) end
        save()
    end
    if #feuds == 0 and N >= 24 then S.new_season() end
    function S.feuds(): { any }
        local out = {}
        for _, f in feuds do
            local pa, pb = S.points(f.a), S.points(f.b)
            table.insert(out, { a = f.a, b = f.b, an = name(f.a), bn = name(f.b), pa = pa, pb = pb })
        end
        return out
    end
    function S.mates(): { [number]: number }
        local m = {}
        for _, f in feuds do m[f.a], m[f.b] = f.b, f.a end
        return m
    end
    function S.news(): { any } return news end

    local function leads()
        for _, f in feuds do
            local pa, na = S.points(f.a)
            local pb, nb = S.points(f.b)
            local lead = if na + nb == 0 or math.abs(pa - pb) < 1 then f.lead elseif pa > pb then f.a else f.b
            if lead ~= f.lead then
                local was = f.lead
                f.lead = lead
                if was ~= 0 then add("ranks", string.format(pick(AHEAD), name(lead), name(if lead == f.a then f.b else f.a)), true) else save() end
            end
        end
    end
    -- somebody's film came out
    function S.film(f: any)
        local s = c.score(f)
        local mine = f.a == 15 or f.a == 16
        if s >= 90 and (mine or math.random() < 0.6) then add("career", string.format(pick(HIT), f.title, name(f.a), name(f.b)))
        elseif s < 55 and not mine then add("shoot", string.format(pick(FLOP), f.title, name(f.a), name(f.b))) end
        leads()
    end
    -- who makes the next film, if somebody just took the part from somebody else
    local waiting: { number } = {}
    function S.next_lead(): number? return table.remove(waiting, 1) end
    local function clash()
        local a, b
        if #feuds > 0 and math.random() < 0.6 then
            local f = feuds[math.random(#feuds)]
            a, b = f.a, f.b
            if math.random() < 0.5 then a, b = b, a end
        else
            repeat a, b = math.random(N), math.random(N) until a ~= b and c.people[a].woman == c.people[b].woman and a ~= 15 and a ~= 16 and b ~= 15 and b ~= 16
        end
        if math.random() < 0.3 then add("chat", string.format(pick(SAID), name(a), name(b))) return end
        local form = c.form()
        form[a] = math.clamp((form[a] or 0) + 0.2, -1.6, 1.6)
        form[b] = math.clamp((form[b] or 0) - 0.2, -1.6, 1.6)
        if #waiting < 3 then table.insert(waiting, a) end
        add("shoot", string.format(pick(TOOK), name(a), name(b)))
    end
    S.clash = clash
    local at = 200 + math.random() * 200
    function S.tick(dt: number)
        at -= dt
        if at > 0 then return end
        if c.quiet() then at = 45 return end
        at = 360 + math.random() * 300
        clash()
    end
    -- after the show: won[i] = how many prizes
    function S.settle(won: { [number]: number })
        for _, f in feuds do
            local x, y = won[f.a] or 0, won[f.b] or 0
            if x ~= y then
                local w, l = if x > y then f.a else f.b, if x > y then f.b else f.a
                add("career", string.format("%s beat %s at the Neon Palms. That feud is settled. For now.", name(w), name(l)))
            end
        end
        S.new_season()
    end
    return S
end
return M
