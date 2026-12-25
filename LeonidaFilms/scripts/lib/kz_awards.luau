--!strict
-- The Neon Palm Awards (Leonida Films, by kziox): the season, the films everybody makes, and the jury.
-- No game calls in here. The rule of the house: one way of scoring for everybody. A film is a film, whoever is in it;
-- the jury never looks at who the player is, and the winners are settled before the show starts.
local M = {}

M.WINDOW = 3 -- days of the game's clock the theatre waits for you
M.CATS = {
    { id = "crowd", name = "Audience Choice" }, { id = "studio", name = "Studio of the Season" }, { id = "pair", name = "Best On-Screen Pair" },
    { id = "man", name = "Лучший актёр" }, { id = "woman", name = "Лучшая актриса" }, { id = "film", name = "Film of the Season" }, -- the big one last
}
local FIRST = { "Midnight", "Velvet", "Neon", "Golden", "Salt", "Paradise", "Slow", "Crimson", "Electric", "Last", "Paper", "Summer", "Silver", "Hidden", "Coral", "Lucky" }
local SECOND = { "Tides", "Hours", "Motel", "Promise", "Avenue", "Heat", "Letters", "Skyline", "Harbor", "Secrets", "Mirage", "Weekend", "Storm", "Palms", "Signal", "Hearts" }

export type Film = { title: string, si: number, a: number, b: number, take: number, stages: number, likes: number }
export type Nominee = { name: string, line: string, who: { number }, film: Film?, score: number }

local function bell(r: () -> number, s: number): number -- a bell curve around 0
    return math.sqrt(-2 * math.log(math.max(1e-9, r()))) * math.cos(2 * math.pi * r()) * s
end

-- the same likes the player's films get in Afterdark
function M.likes(take: number, stages: number, r: () -> number): number
    return math.clamp(0.72 + take * (1 + math.min(5, stages) * 0.1) * 0.15 + (r() - 0.5) * 0.08, 0.5, 0.99)
end
-- 0..100. How much of the take the director got, how much variety, the studio, and what the audience thinks.
function M.score(f: Film): number
    return 40 * f.take + 26 * math.min(5, f.stages) / 5 + 10 * f.si / 5 + 24 * math.clamp((f.likes - 0.7) / 0.27, 0, 1)
end

-- people: { name, woman } ; form: how good a season each is having
function M.new_form(count: number, r: () -> number): { number }
    local f = {}
    for i = 1, count do f[i] = math.clamp(bell(r, 0.8), -1.6, 1.6) end
    return f
end
function M.make_film(a: number, b: number, form: { number }, r: () -> number, used: { [string]: boolean }): Film
    local lift = ((form[a] or 0) + (form[b] or 0)) / 2
    local take = if r() < 0.84 + lift * 0.1 then 1 else 0.6 + r() * 0.38
    local stages = math.clamp(math.floor(4.2 + lift * 0.9 + bell(r, 1) + 0.5), 1, 5)
    local si = 1 + math.floor(r() * 5)
    local title = ""
    for _ = 1, 40 do
        title = FIRST[1 + math.floor(r() * #FIRST)] .. " " .. SECOND[1 + math.floor(r() * #SECOND)]
        if not used[title] then break end
    end
    used[title] = true
    return { title = title, si = si, a = a, b = b, take = take, stages = stages, likes = M.likes(take, stages, r) }
end

-- The jury: four nominees a prize, best first (the first is the winner). `out` people are not in the running.
function M.judge(films: { Film }, people: { { name: string, woman: boolean } }, studios: { string }, r: () -> number): { [string]: { Nominee } }
    local all: { { f: Film, j: number } } = {}
    for _, f in films do table.insert(all, { f = f, j = M.score(f) + bell(r, 7) }) end -- the mood of the jury, the same for all
    table.sort(all, function(x, y) return x.j > y.j end)
    -- nobody can flood the jury: a film only counts while both its stars have fewer than three better ones in
    local seen: { { f: Film, j: number } } = {}
    local entered: { [number]: number } = {}
    for _, s in all do
        local a, b = entered[s.f.a] or 0, entered[s.f.b] or 0
        if a < 3 and b < 3 then entered[s.f.a], entered[s.f.b] = a + 1, b + 1 table.insert(seen, s) end
    end
    local out: { [string]: { Nominee } } = {}
    local function top(list: { Nominee }): { Nominee }
        table.sort(list, function(x, y) return x.score > y.score end)
        while #list > 4 do table.remove(list) end
        return list
    end
    local function cast(f: Film): string return people[f.a].name .. " and " .. people[f.b].name end
    local L: { Nominee } = {}
    for _, s in seen do table.insert(L, { name = s.f.title, line = cast(s.f), who = { s.f.a, s.f.b }, film = s.f, score = s.j }) end
    out.film = top(L)
    for _, woman in { true, false } do
        L = {}
        for i, p in people do
            if p.woman == woman then
                local best: { any } = {}
                for _, s in seen do if s.f.a == i or s.f.b == i then table.insert(best, s) if #best == 2 then break end end end
                if #best > 0 then -- the two best films count; one film alone is a thin season
                    local v = if #best == 2 then (best[1].j + best[2].j) / 2 else best[1].j - 5
                    table.insert(L, { name = p.name, line = "for " .. best[1].f.title, who = { i }, film = best[1].f, score = v + bell(r, 5) })
                end
            end
        end
        out[if woman then "woman" else "man"] = top(L)
    end
    local pairs_: { [string]: any } = {}
    for _, s in seen do
        local k = math.min(s.f.a, s.f.b) .. "-" .. math.max(s.f.a, s.f.b)
        if pairs_[k] == nil then pairs_[k] = { name = cast(s.f), line = "in " .. s.f.title, who = { s.f.a, s.f.b }, film = s.f, score = 0.4 * s.j + 60 * s.f.likes + bell(r, 5) } end
    end
    L = {}
    for _, n in pairs_ do table.insert(L, n) end
    out.pair = top(L)
    L = {}
    for _, s in seen do table.insert(L, { name = s.f.title, line = cast(s.f), who = { s.f.a, s.f.b }, film = s.f, score = s.f.likes * 100 + bell(r, 2) }) end
    out.crowd = top(L)
    L = {}
    for si, name in studios do
        local n, sum, first = 0, 0, nil :: any
        for _, s in seen do if s.f.si == si and n < 3 then n += 1 sum += s.j first = first or s.f end end
        if n > 0 then table.insert(L, { name = name, line = "с " .. first.title, who = {}, film = first, score = sum / n - (if n < 2 then 4 else 0) + bell(r, 2) }) end
    end
    out.studio = top(L)
    -- nobody sweeps the evening: a film takes two prizes at most, and so does a person. The next best comes up instead.
    local film_has: { [any]: number }, one_has: { [number]: number } = {}, {}
    for _, id in { "film", "man", "woman", "crowd", "pair" } do
        local list = out[id]
        for k, n in list do
            local free = (film_has[n.film] or 0) < 2
            for _, i in n.who do if (one_has[i] or 0) >= 2 then free = false end end
            if free then table.remove(list, k) table.insert(list, 1, n) break end
        end
        local w = list[1]
        if w ~= nil then
            film_has[w.film] = (film_has[w.film] or 0) + 1
            for _, i in w.who do one_has[i] = (one_has[i] or 0) + 1 end
        end
    end
    return out
end
return M
