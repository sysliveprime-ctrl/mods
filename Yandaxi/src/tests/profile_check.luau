local Profile = require("../scripts/lib/yandaxi_profile")
local KEY, BACKUP, LEGACY = "driver_profile_v2", "driver_profile_backup_v2", "driver_ratings_v1"

local function fixture(legacy)
    local data = {[LEGACY]=legacy, sound="custom", money=42}
    local host = {writes=0, reads={}}
    function host.get(key)
        host.reads[key] = (host.reads[key] or 0)+1
        return data[key]
    end
    function host.set(key, value)
        host.writes += 1
        data[key] = value
        -- Some hosts return nothing. Readback is required either way.
    end
    return host, data
end

local function expect(session, trips, ratings, level)
    local state = session.state
    assert(state.trips == trips and state.ratings == ratings and state.level == level)
    if ratings == "" then assert(state.rating == nil) end
end

for _,row in {
    {49,5,"comfort","comfort"},
    {50,3.00,"comfort","comfort"},
    {50,3.01,"comfort","comfort_plus"},
    {50,3.04,"comfort","comfort_plus"},
    {99,5,"comfort_plus","comfort_plus"},
    {100,3.50,"comfort_plus","comfort_plus"},
    {100,3.51,"comfort_plus","business"},
    {100,3.52,"comfort","business"},
    {100,3.21,"business","business"},
    {100,3.20,"business","comfort_plus"},
    {100,2.81,"business","comfort_plus"},
    {100,2.80,"business","comfort"},
    {50,2.81,"comfort_plus","comfort_plus"},
    {50,2.80,"comfort_plus","comfort"},
    {50,2.804,"comfort_plus","comfort"},
    {100,3.204,"business","comfort_plus"},
    {100,3.504,"comfort_plus","comfort_plus"},
    {100,3.506,"comfort_plus","business"},
    {100,3.004,"comfort","comfort"},
    {100,nil,"comfort","comfort"},
} do
    assert(Profile.level(row[1],row[2],row[3]) == row[4])
end
print("PASS profile uses displayed hundredths and both boundaries for each unlock")

do
    local host, data = fixture(nil)
    local p = Profile.open(host)
    expect(p,0,"","comfort")
    assert(not p.record(nil) and not p.record({result="unknown"}) and host.writes == 0)
    for _=1,50 do assert(p.record({result="wallet"})) end
    expect(Profile.open(host),50,"","comfort")
    local before = p.state
    local paid = {result="bank",stars=5}
    expect({state=Profile.advance(before,paid)},51,"5","comfort_plus")
    assert(p.state == before and before.trips == 50)
    assert(p.record(paid))
    assert(p.record({result="bank",stars=1,earlyStop=true}))
    assert(p.record({result="unknown",stars=3}))
    expect(Profile.open(host),51,"513","comfort_plus")
    for _,bad in {0,6,2.5,"5",false} do
        assert(not p.record({result="unknown",stars=bad}))
    end
    assert(p.record({result="wallet",stars=0}))
    expect(Profile.open(host),52,"513","comfort_plus")
    assert(data.money == 42)
end
print("PASS profile counts only confirmed full trips, independently of optional stars")

do
    local initial = string.rep("3",13)
    local host, data = fixture(initial)
    local p = Profile.open(host)
    expect(p,13,initial,"comfort")
    assert(p.state.rating == 3 and data[KEY] and data[BACKUP] == data[KEY])
    local legacyReads = host.reads[LEGACY]
    for i=14,100 do
        assert(p.record({result="wallet",stars=5}))
        local expected = if i < 50 then "comfort" elseif i < 100 then "comfort_plus" else "business"
        expect(Profile.open(host),i,initial..string.rep("5",i-13),expected)
    end
    assert(host.reads[LEGACY] == legacyReads and data[LEGACY] == initial)
    local stale = Profile.open(host)
    local before, writes = data[KEY], host.writes
    assert(not p.reset(false,true) and not p.reset(true,false) and not p.reset())
    assert(data[KEY] == before and host.writes == writes)
    assert(p.reset(true,true))
    expect(p,0,"","comfort")
    assert(data[BACKUP] == before and data[LEGACY] == initial)
    assert(data.money == 42 and data.sound == "custom")
    assert(not stale.record({result="bank",stars=5}) and stale.error == "stale")
    assert(not stale.reset(true,true))
    expect(Profile.open(host),0,"","comfort")
    assert(p.record({result="bank",stars=4}))
    expect(Profile.open(host),1,"4","comfort")
    data[KEY] = nil
    local damaged = Profile.open(host)
    assert(damaged.error == "recovery" and not damaged.reset(true,true))
    expect(damaged,0,"","comfort")
end
print("PASS profile migrates once, recovers from low start and fences stale sessions after reset")

do
    -- Rolling windows of exactly 100 stars. Seed an unlocked career, then
    -- cross each downgrade boundary one hundredth at a time across reloads.
    local host = fixture(string.rep("4",100))
    local p = Profile.open(host)
    for i=1,120 do
        local stars = if i <= 100 then 3 else 2
        assert(p.record({result="wallet",stars=stars}))
        if i == 79 or i == 80 or i == 119 or i == 120 then
            p = Profile.open(host)
            local level = if i < 80 then "business" elseif i < 120 then "comfort_plus" else "comfort"
            assert(p.state.rating == (400-i)/100 and p.state.level == level)
        end
        assert(p.state.trips == 100+i and #p.state.ratings == 100)
        if i == 1 then assert(p.state.ratings == string.rep("4",99).."3") end
    end
    for i=1,36 do
        assert(p.record({result="bank",stars=5}))
        local level = if i <= 10 then "comfort" elseif i <= 35 then "comfort_plus" else "business"
        assert(Profile.open(host).state.level == level)
    end
end
print("PASS profile keeps the latest 100 ratings, persists both holds, drops and reopens")

do
    for _,key in {KEY,BACKUP,LEGACY} do
        local host = fixture("45")
        local get = host.get
        function host.get(k)
            if k == key then error("read failed") end
            return get(k)
        end
        local p = Profile.open(host)
        assert(p.error == "read")
        host.get = get
        assert(not p.record({result="bank",stars=4}) and not p.reset(true,true))
        assert(host.writes == 0)
    end
    for _,bad in {false,5,{}, "0","15x",string.rep("1",101)} do
        local host = fixture(bad)
        assert(Profile.open(host).error == "invalid" and host.writes == 0)
    end
    for _,bad in {false,{}, "","3:0:comfort::","2:1:business:5:","2:3:comfort:123","2:0:comfort:0:"} do
        local host, data = fixture("555")
        data[KEY] = bad
        local p = Profile.open(host)
        assert(p.error == "invalid" and not p.reset(true,true))
        assert(host.writes == 0 and not host.reads[LEGACY])
    end
    local p = Profile.open(nil)
    assert(not p.record({result="wallet",stars=3}) and not p.reset(true,true))
    expect(p,1,"3","comfort")
    local host = fixture("4")
    host.set = nil
    assert(Profile.open(host).error == "readonly")
end
print("PASS profile refuses writes on read errors, missing APIs or malformed storage")

do
    local host, data = fixture("45")
    local set = host.set
    host.set = function() return false end
    local p = Profile.open(host)
    assert(p.error == "backup" and not p.reset(true,true))
    expect(p,2,"45","comfort")
    assert(data[KEY] == nil and data[LEGACY] == "45")
    host.set = set
    local retry = Profile.open(host)
    expect(retry,2,"45","comfort")
    local raw = data[KEY]
    function host.set(key,value)
        if key == KEY then return nil,"full" end
        set(key,value)
        return true
    end
    assert(not retry.record({result="bank",stars=4}) and retry.error == "write")
    expect(retry,3,"454","comfort")
    assert(data[KEY] == raw)
    host.set = set
    assert(retry.record({result="wallet"}) and retry.error == nil)
    expect(Profile.open(host),4,"454","comfort")
end
print("PASS profile preserves failed migration source and saves pending trips on recovery")

for _,fault in {"read","backup","refuse","drop","corrupt","throw","verify","unreadable","rollback"} do
    local host, data = fixture("345")
    local p = Profile.open(host)
    local prior, raw, get, set = p.state, data[KEY], host.get, host.set
    data[BACKUP] = "2:2:comfort:34:"
    local attempts, checks = 0, 0
    function host.get(key)
        if key == KEY then
            if fault == "read" then error("unreadable") end
            if attempts == 1 then
                checks += 1
                if fault == "unreadable" or fault == "verify" and checks == 1 then
                    return nil,"unreadable"
                end
            end
        end
        return get(key)
    end
    function host.set(key,value)
        if key == BACKUP and fault == "backup" then return true end
        if key == KEY then
            attempts += 1
            if fault == "rollback" and attempts == 2 then return false end
            if attempts == 1 then
                if fault == "refuse" then return false end
                if fault == "drop" then return true end
                if fault == "corrupt" then
                    data[KEY] = "broken"
                    return true
                end
                if fault == "throw" or fault == "rollback" then
                    data[KEY] = value
                    error("post-write")
                end
            end
        end
        set(key,value)
        return true
    end
    assert(not p.reset(true,true) and p.error and p.state == prior)
    if fault == "read" or fault == "backup" then assert(attempts == 0) end
    if fault == "rollback" or fault == "unreadable" or fault == "corrupt" then
        assert(p.error == "recovery" and data[BACKUP] == raw)
        assert(not p.reset(true,true) and attempts == (if fault == "rollback" then 2 else 1))
        -- The primary is ambiguous. Prove the recovery copy works without
        -- modifying it or pretending the failed operation restored the key.
        local recovery, copy = fixture(nil)
        copy[KEY] = data[BACKUP]
        expect(Profile.open(recovery),3,"345","comfort")
    else
        host.get, host.set = get, set
        assert(data[KEY] == raw)
        expect(Profile.open(host),3,"345","comfort")
    end
    if fault == "verify" or fault == "throw" then assert(attempts == 2) end
end
print("PASS profile verifies backup and reset, protects session on failure and retains recovery copy")

for _,when in {"backup","verify","throw","rollback","unreadable"} do
    local host, data = fixture("345")
    local p = Profile.open(host)
    local prior, get, set = p.state, host.get, host.set
    local foreign = "2:4:comfort:3455:"
    local attempts = 0
    function host.set(key,value)
        set(key,value)
        if key == BACKUP and when == "backup" then data[KEY] = foreign end
        if key == KEY then
            attempts += 1
            if when == "verify" or when == "throw" then data[KEY] = foreign end
            if when == "throw" or when == "rollback" then error("post-write") end
        end
    end
    function host.get(key)
        local value = get(key)
        if key == KEY and attempts == 1 then
            if when == "rollback" then data[KEY] = foreign end
            if when == "unreadable" then
                data[KEY] = foreign
                return nil,"offline"
            end
        end
        return value
    end
    assert(not p.reset(true,true) and p.state == prior and p.error)
    assert(attempts == (if when == "backup" then 0 else 1) and data[KEY] == foreign)
    host.get, host.set = get, set
    local writes = host.writes
    assert(not p.record({result="bank",stars=1}) and not p.reset(true,true))
    assert(host.writes == writes)
    expect(Profile.open(host),4,"3455","comfort")
end
print("PASS profile never rolls back another writer during backup, verification or compensation")

for _,fault in {KEY,BACKUP,"afterBackup"} do
    local host, data = fixture("54")
    local p = Profile.open(host)
    local get, writes, original = host.get, host.writes, data[KEY]
    function host.get(key)
        if key == fault or fault == "afterBackup" and key == KEY and host.writes > writes then
            return nil,"busy"
        end
        return get(key)
    end
    assert(not p.record({result="bank",stars=3}) and p.error == "read")
    assert(host.writes == writes + (if fault == "afterBackup" then 1 else 0))
    assert(data[KEY] == original)
    host.get = get
    assert(p.record({result="wallet",stars=2}) and not p.error)
    expect(Profile.open(host),4,"5432","comfort")
end
do
    local host, data = fixture("54")
    local p = Profile.open(host)
    local get, writes, prior = host.get, host.writes, p.state
    function host.get() error("busy") end
    assert(not p.reset(true,true) and p.error == "read" and p.state == prior)
    host.get = get
    data[KEY] = "2:0:comfort::"
    assert(not p.record({result="wallet",stars=2}) and p.error == "stale")
    assert(host.writes == writes)
    expect(Profile.open(host),0,"","comfort")
end
print("PASS profile saves pending trips after a transient preflight error only on the same source")

for _,changed in {false,true} do
    local host, data = fixture("45")
    local get = host.get
    function host.get(key)
        if key == LEGACY and host.reads[key] then error("busy") end
        return get(key)
    end
    local p = Profile.open(host)
    assert(p.error == "read" and not p.reset(true,true) and host.writes == 0)
    host.get = get
    if changed then data[LEGACY] = "451" end
    local ok = p.record({result="bank",stars=3})
    if changed then
        assert(not ok and p.error == "stale" and host.writes == 0)
    else
        assert(ok and not p.error and data[BACKUP] == "2:2:comfort:45:")
        expect(Profile.open(host),3,"453","comfort")
    end
end
print("PASS migration retry checks the original legacy ratings and keeps pending trips separate")

for _,fault in {"drop","truncate","changed","foreign"} do
    local host, data = fixture("45")
    local set = host.set
    local migrated = "2:2:comfort:45:"
    function host.set(key,value)
        if key == BACKUP then
            set(key,value)
            if fault == "changed" then data[LEGACY] = "451" end
            if fault == "foreign" then data[KEY] = "2:0:comfort::" end
        elseif fault ~= "drop" then
            set(key,if fault == "truncate" then value:sub(1,-2) else value)
        end
    end
    local p = Profile.open(host)
    expect(p,2,"45","comfort")
    assert(p.error and data[BACKUP] == migrated)
    assert(data[LEGACY] == (if fault == "changed" then "451" else "45"))
    assert(data[KEY] == (if fault == "foreign" then "2:0:comfort::"
        elseif fault == "truncate" then migrated:sub(1,-2) else nil))
    host.set = set
    local writes = host.writes
    assert(not p.reset(true,true) and not p.record({result="wallet",stars=2}))
    local reopened = Profile.open(host)
    expect(reopened,0,"","comfort")
    if fault ~= "foreign" then
        assert(reopened.error and not reopened.reset(true,true))
    end
    assert(host.writes == writes)
end
print("PASS incomplete migration retains a verified copy and never revives a missing primary")

for _,v in {{25,"comfort_plus","comfort"},{50,"business","comfort_plus"},{99,"business","comfort_plus"}} do
    local h,data=fixture()
    data[KEY]="2:"..v[1]..":"..v[2]..":555:"
    local profile=Profile.open(h)
    expect(profile,v[1],"555",v[3])
    assert(not profile.error and h.writes==0)
    profile.beginDay(1000)
    expect(Profile.open(h),v[1],"555",v[3])
end
do
    local h,data=fixture()
    data[KEY]="2:119:business:555:D:100:19:0:"
    local profile=Profile.open(h)
    local write=h.set
    h.set=function() return false end
    assert(not profile.reserveBonus(100) and not profile.state.day.pending)
    h.set=write
    assert(profile.reserveBonus(100))
    local reopened=Profile.open(h)
    assert(reopened.state.day.pending and not reopened.reserveBonus(100))
    reopened.beginDay(99)
    assert(reopened.state.day.start==100)
    reopened.beginDay(1540)
    assert(reopened.state.day.count==0 and not reopened.state.day.pending)
end
print("PASS 25/50 save compatibility, pre-credit write failure, pending on reload and clock rollback")
