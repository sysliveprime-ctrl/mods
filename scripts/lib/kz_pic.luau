--!strict
-- Pictures that come and go (Leonida Films, by kziox). VISE has room for only so many big pictures at once: the phone apps'
-- sheet (16 MB) and the awards' (8 MB) don't fit together. So whoever is on gives it back when done, and a picture that finds
-- no room is asked for again instead of given up on.
local M = {}
local have: { [string]: any } = {}
local gone: { any } = {} -- to be let go: the game may still be drawing them
local wait: { [string]: number } = {}
local clock = 0.0
local said = false
local function bridge(): any return (vise :: any).gameui end
local function let_go()
    local g = bridge()
    for i = #gone, 1, -1 do
        local p = gone[i]
        if clock >= p.at then
            local ok, done, why = pcall(g.picture_release, p.key)
            p.tries += 1
            if (ok and done ~= nil and done ~= false) or p.tries > 30 or (type(why) == "string" and string.find(why, "not_found") ~= nil) then
                table.remove(gone, i)
            else p.at = clock + 0.25 end
        end
    end
end
-- once a tick, from the script
function M.tick(dt: number) clock += dt if #gone > 0 then let_go() end end
function M.get(path: string, name: string): any
    local p = have[path]
    if p ~= nil then return p end
    if clock < (wait[path] or 0) then return nil end
    for _, q in gone do if q.path == path then return nil end end -- on its way out: ask again in a moment
    local g = bridge()
    if type(g) ~= "table" or type(g.picture_load) ~= "function" then return nil end
    local ok, key, why = pcall(g.picture_load, path, name)
    if ok and type(key) == "string" then
        p = { key = key, name = name }
        have[path] = p
        return p
    end
    wait[path] = clock + 1.5
    if not said then said = true vise.log("kz_pic: no room for " .. path .. " ещё нет: " .. tostring(if ok then why else key)) end
    return nil
end
function M.drop(path: string)
    local p = have[path]
    if p == nil then return end
    have[path] = nil
    table.insert(gone, { key = p.key, path = path, at = clock + 0.15, tries = 0 })
end
function M.has(path: string): boolean return have[path] ~= nil end
return M
