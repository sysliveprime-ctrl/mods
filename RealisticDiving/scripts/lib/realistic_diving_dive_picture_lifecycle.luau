-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Owns pictures shared by the phone UI. Retire after submitted frames drain.
local M = {}
local frame, loaded_at = 0, -1
local retired = {}
local function log(s) pcall(vise.log, "Dive Log pictures: "..s) end

function M.tick()
    frame += 1
    -- Bound native releases to one per frame. A failed release stays queued.
    for name,p in pairs(retired) do
        if frame >= p.due then
            local ok,result,why = pcall(vise.gameui.picture_release,p.key)
            if ok and result == true then
                retired[name] = nil
            else
                p.due = frame+120
                log("release failed "..name.." reason="..tostring(if ok then why or result else result))
            end
            break
        end
    end
end

function M.load(path,name)
    local p = retired[name]
    if p then
        retired[name] = nil
        return p -- still live; cancel its pending release
    end
    if loaded_at == frame then return nil,"deferred" end
    loaded_at = frame
    local ok,key,why = pcall(vise.gameui.picture_load,path,name)
    if ok and type(key) == "string" then
        return {key=key,name=name}
    end
    return nil,tostring(if ok then why or key else key)
end

function M.retire(p)
    if not p then return end
    local old = retired[p.name]
    if old and old.key == p.key then return end
    if old then log("name collision on retirement: "..p.name) return end
    p.due = frame+8
    retired[p.name] = p
end

function M.has_retired_prefix(prefix)
    for name in pairs(retired) do
        if string.sub(name,1,#prefix) == prefix then return true end
    end
    return false
end

function M.shutdown()
    -- No more frames will be submitted by this UI after shutdown.
    for name,p in pairs(retired) do
        local ok,result,why = pcall(vise.gameui.picture_release,p.key)
        if not ok or result ~= true then
            log("shutdown release failed "..name.." reason="..tostring(if ok then why or result else result))
        end
        retired[name] = nil
    end
end
return M
