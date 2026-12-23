-- Pure catalogue selection. No host calls or route ownership.
local Dispatch = {}
local function distance(a, b)
    return math.sqrt((a.x-b.x)^2 + (a.y-b.y)^2 + (a.z-b.z)^2)
end

-- Compare the names shown on the phone, even for different branches of
-- one chain. Going back between the same two places is also a repeat.
local function samePair(route, a, b)
    return (route.from==a and route.to==b) or (route.from==b and route.to==a)
end

function Dispatch.new(places)
    return function(here, offers, completed, rejected, far)
        local recent = {}
        local function avoid(route, priority)
            recent[route.from] = math.max(recent[route.from] or 0,priority)
            recent[route.to] = math.max(recent[route.to] or 0,priority)
        end
        for i,route in offers do avoid(route,i) end
        if rejected then avoid(rejected,5) end

        local function blocked(a,b)
            if rejected and samePair(rejected,a,b) then return true end
            for _,route in offers do
                if samePair(route,a,b) then return true end
            end
            for _,route in completed do
                if samePair(route,a,b) then return true end
            end
            return false
        end

        -- Prefer fresh endpoints, then the least recent. Only the complete
        -- pair is forbidden, so a street with a single kerb still works.
        local function ranked(origin, trip, distant)
            local choices = {}
            for _,p in places do
                if rejected and rejected.avoid and rejected.avoid[p] then continue end
                local d = distance(origin,p)
                local inRange = if distant then d>1800 and d<=4000 else d>=400 and d<=1800
                if not trip or (inRange and p.label~=origin.label
                    and (origin.area==3)==(p.area==3) and not blocked(origin.label,p.label)) then
                    local score = d + (if trip and origin.area~=p.area then 450 else 0)
                    table.insert(choices,{point=p,score=score,age=recent[p.label] or 0})
                end
            end
            table.sort(choices,function(a,b) return a.score<b.score end)
            return choices
        end

        local function sample(choices,limit,span)
            local pool,age = {},math.huge
            for i,choice in choices do
                if span and choice.score>choices[1].score+span then break end
                if choice.age<age then
                    table.clear(pool)
                    age = choice.age
                end
                if choice.age==age and #pool<limit then table.insert(pool,i) end
                if age==0 and #pool==limit then break end
            end
            return pool[math.random(1,#pool)]
        end

        -- Expand past the local radius only if every closer pickup has
        -- exhausted its eligible destinations. No native probes here.
        local pickups = ranked(here,false,false)
        while #pickups>0 do
            local i = sample(pickups,6,850)
            local start = pickups[i].point
            local ends = ranked(start,true,false)
            if #ends>0 then
                -- A long trip can only replace the destination of a viable
                -- ordinary pair. Never chase a distant pickup to fill a quota.
                if far and not rejected then
                    local distant = ranked(start,true,true)
                    if #distant>0 then ends = distant end
                end
                return start,ends[sample(ends,10,nil)].point
            end
            table.remove(pickups,i)
        end
        return nil,nil
    end
end

Dispatch.distance = distance
Dispatch.samePair = samePair
return Dispatch
