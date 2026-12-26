-- One profile for all characters. Only the tick/settlement owner calls the
-- storage adapter. Rendering and tariff selection can read session.state.
local Profile = {}
local KEY, BACKUP, LEGACY = "driver_profile_v2", "driver_profile_backup_v2", "driver_ratings_v1"

function Profile.level(trips, rating, previous)
    if not rating or trips < 50 then return "comfort" end
    -- Match the phone's displayed hundredths, keeping the raw mean for quotes.
    local shown = tonumber(string.format("%.2f",rating))
    if trips >= 100 and (shown > 3.50 or previous == "business" and shown > 3.20) then
        return "business"
    end
    local hadPlus = previous == "comfort_plus" or previous == "business"
    if shown > 3.00 or hadPlus and shown > 2.80 then return "comfort_plus" end
    return "comfort"
end

local function snapshot(trips, ratings, previous, day)
    local sum = 0
    for i=1,#ratings do sum += string.byte(ratings,i)-48 end
    local rating = if #ratings > 0 then sum/#ratings else nil
    return table.freeze({
        trips=trips, ratings=ratings, rating=rating,
        level=Profile.level(trips,rating,previous), day=day,
    })
end

local EMPTY = snapshot(0,"",nil)

-- Call exactly once per settled receipt, before the next search. Stars and
-- confirmed payment are independent. Cancellations have no receipt.
function Profile.advance(state, receipt)
    if not receipt then return state end
    local paid = receipt.result == "bank" or receipt.result == "wallet"
    local full = paid and not receipt.earlyStop
    local stars, ratings = receipt.stars, state.ratings
    if type(stars) == "number" and stars >= 1 and stars <= 5 and stars%1 == 0 then
        ratings = string.sub(ratings..stars,-100)
    elseif not full then
        return state
    end
    local day = state.day
    if full and day and receipt.window == day.start and day.count<20 then
        local count = day.count
        if count<19 or (day.pending and receipt.bonus==1000) then
            day = table.freeze({start=day.start, count=count+1, pending=false})
        end
    end
    return snapshot(state.trips + (if full then 1 else 0),ratings,state.level,day)
end

-- The final delimiter detects a truncated window. An empty v2 record after
-- reset is authoritative even when the legacy key still holds old ratings.
local function encode(state)
    local raw = "2:"..state.trips..":"..state.level..":"..state.ratings..":"
    local day = state.day
    if day then
        raw ..= "D:"..day.start..":"..day.count..":"..(if day.pending then "1:" else "0:")
    end
    return raw
end

local function decode(raw)
    if type(raw) ~= "string" or #raw > 170 then return nil end
    local count, level, ratings, tail = raw:match("^2:(%d+):([a-z_]+):([1-5]*):(.*)$")
    local trips = tonumber(count)
    if not trips or #count > 12 or #ratings > 100 then return nil end
    local day
    if tail~="" then
        local start, n, pending = tail:match("^D:(%d+):(%d+):([01]):$")
        if not start or #start>12 or #n>2 or tonumber(n)>20 or (pending=="1" and n~="19") then return nil end
        -- Reset may keep an already paid/reserved window, never unearned progress.
        if tonumber(n)>trips and n~="20" and pending~="1" then return nil end
        day=table.freeze({start=tonumber(start),count=tonumber(n),pending=pending=="1"})
    end
    local state = snapshot(trips,ratings,level,day)
    if encode(state) == raw then return state end
    -- Pre-career.5 used 25/50. Validate the original level with those
    -- thresholds before recomputing it, preserving every trip and star.
    if not day and tostring(trips)==count and Profile.level(2*trips,state.rating,level)==level then
        return state
    end
    return nil
end

local function read(storage, key)
    if not storage or type(storage.get) ~= "function" then return false end
    local ok, value, err = pcall(storage.get,key)
    return ok and not err, value
end

local function verifiedWrite(storage, key, value)
    local ok, result, err = pcall(storage.set,key,value)
    local readable, saved = read(storage,key)
    return ok and result ~= false and not err and readable and saved == value, readable, saved
end

local function matches(storage, key, expected)
    local ok, value = read(storage,key)
    return ok and value == expected
end

local function load(storage)
    local ok, raw = read(storage,KEY)
    if not ok then return EMPTY, "read" end
    if raw ~= nil then
        local state = decode(raw)
        if not state then return EMPTY, "invalid" end
        return state, nil, raw
    end
    -- A missing primary with a backup is a damaged v2 store. Never implicitly
    -- restore an older career (possibly from before a successful reset).
    local checked, backup = read(storage,BACKUP)
    if not checked then return EMPTY, "read" end
    if backup ~= nil then return EMPTY, "recovery" end
    local found, legacy = read(storage,LEGACY)
    if not found then return EMPTY, "read" end
    if legacy == nil then return EMPTY end
    if type(legacy) ~= "string" or #legacy > 100 or legacy:find("[^1-5]") then
        return EMPTY, "invalid"
    end
    return snapshot(#legacy,legacy,nil), nil, nil, legacy
end

function Profile.open(storage)
    local state, problem, saved, legacy = load(storage)
    if not problem and type(storage.set) ~= "function" then problem = "readonly" end
    local session = {state=state, error=problem}

    local function fail(reason)
        -- Only a known source can be checked again after a transient fault.
        -- Open errors, conflicts and uncertain writes require a fresh session.
        if reason == "stale" or reason == "recovery" or reason == "invalid" then
            problem = reason
        end
        session.error = reason
        return false
    end

    local function check(key, expected)
        local ok, value = read(storage,key)
        if not ok then return fail("read") end
        if value ~= expected then return fail("stale") end
        return true
    end

    local function save(nextState)
        if problem then return false end
        local raw = encode(nextState)
        if not decode(raw) then return fail("invalid") end

        -- Recheck every part of the original source before the first write.
        -- A valid primary supersedes legacy data and any older backup.
        if saved then
            if not read(storage,BACKUP) then return fail("read") end
        elseif not check(LEGACY,legacy) or not check(BACKUP,nil) then
            return false
        end
        if not check(KEY,saved) then return false end

        -- Stage the original career even on migration. A partial primary
        -- must leave a verified v2 copy, without replaying v1 on restart.
        local backup = saved or (if legacy ~= nil then encode(state) else nil)
        if backup then
            if not verifiedWrite(storage,BACKUP,backup) then return fail("backup") end
            -- A second writer may have changed the source during staging.
            if legacy ~= nil and not check(LEGACY,legacy) then return false end
            if not check(KEY,saved) then return false end
        end
        local success, verified, observed = verifiedWrite(storage,KEY,raw)
        if not success then
            if verified and observed == saved then return fail("write") end
            -- A failed getter says nothing about the current value. Even
            -- after a setter throws, compensate only a freshly confirmed
            -- copy of our own write. Never repair unknown bytes in place.
            if verified and observed ~= raw then
                return fail(if decode(observed) then "stale" else "recovery")
            end
            if saved and matches(storage,BACKUP,saved) and matches(storage,KEY,raw)
                and verifiedWrite(storage,KEY,saved) then return fail("write") end
            return fail("recovery")
        end
        saved, legacy, session.error = raw, nil, nil
        return true
    end

    -- An accepted order opens a fixed 24-hour window. Neither going
    -- offline nor losing a passenger restarts it. Time is in game minutes.
    function session.beginDay(now)
        if not now then return end
        local old = session.state
        if old.day and now<old.day.start+1440 then return end
        local day = table.freeze({start=now,count=0,pending=false})
        session.state = snapshot(old.trips,old.ratings,old.level,day)
        save(session.state)
    end

    -- Fence the single combined payout before contacting the account.
    -- If the credit outcome is unknown, never repeat a possible payment.
    function session.reserveBonus(start)
        local old = session.state
        local d = old.day
        if not d or d.start~=start or d.count~=19 or d.pending then return false end
        local day = table.freeze({start=start,count=19,pending=true})
        local reserved = snapshot(old.trips,old.ratings,old.level,day)
        if not save(reserved) then return false end
        session.state = reserved
        return true
    end

    function session.rejectBonus(start)
        local old = session.state
        if not old.day or old.day.start~=start or not old.day.pending then return end
        local day = table.freeze({start=start,count=19,pending=false})
        session.state = snapshot(old.trips,old.ratings,old.level,day)
        save(session.state)
    end

    -- Keep normal trip feedback in memory even if storage is unavailable.
    -- A later successful save includes pending trips without replaying credit.
    function session.record(receipt)
        local nextState = Profile.advance(session.state,receipt)
        if nextState == session.state then return false end
        session.state = nextState
        return save(nextState)
    end

    -- The caller owns the separate release / hold screen. Clear history and
    -- shift statistics only on true. No money or settings are part of reset.
    function session.reset(offline, confirmed)
        -- A failed migration has no verified v2 primary.
        if offline ~= true or confirmed ~= true or legacy ~= nil then return false end
        local d=session.state.day
        local cleared=if d and (d.pending or d.count==20) then snapshot(0,"",nil,d) else EMPTY
        if not save(cleared) then return false end
        session.state = cleared
        return true
    end

    if legacy ~= nil then save(state) end
    return session
end

return Profile
