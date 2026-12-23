-- Owns the selected cab, its doors and telemetry. Never chooses a passenger.
export type DriverStatus = "ready" | "unavailable" | "dead" | "wanted" | "absent" | "differentCab" | "notDriving"

local tiers = {economy=true, comfort=true, comfort_plus=true, business=true}
-- Generated fleet (tools/driver_ui.py)
local fleet = {
    ["0xE10EC77986103679"]={id=1,tier="business",sport=false}, -- cavalcade3
    ["0xFD47A5EC186F2E11"]={id=2,tier="business",sport=true}, -- vstr
    ["0xD3A19CECE719C563"]={id=3,tier="business",sport=true}, -- elegy
    ["0xD97CB42A0C5CC67D"]={id=4,tier="business",sport=true}, -- paragon
    ["0x2E0B7176D1978A5C"]={id=5,tier="business",sport=false}, -- dubsta
    ["0xFC18BB001EEEAB2F"]={id=6,tier="business",sport=true}, -- schafters
    ["0x503D4B6178ED53FF"]={id=7,tier="business",sport=true}, -- schafter3
    ["0xCECE28CC3ED61D3E"]={id=8,tier="business",sport=true}, -- spritz
    ["0x4892BE1F9E76DE37"]={id=9,tier="business",sport=true}, -- banshee
    ["0x89A0FB6C8537830E"]={id=10,tier="business",sport=false}, -- gauntlet5
    ["0x1E4C5B339626C217"]={id=11,tier="business",sport=false}, -- gauntlet4
    ["0xDFEDAFE6AF0544CA"]={id=12,tier="business",sport=false}, -- jubilee
    ["0xE35F4C932B2E9C3F"]={id=13,tier="business",sport=false}, -- windsor2
    ["0xF2126B1FE8E6E83C"]={id=14,tier="business",sport=true}, -- raiden
    ["0x81C17FD1616D25F4"]={id=15,tier="business",sport=true}, -- akane
    ["0x7BC49229355A3150"]={id=16,tier="business",sport=true}, -- mambagt
    ["0x30034415462A23E1"]={id=17,tier="business",sport=false}, -- vigero3
    ["0x2C2AED8CDC208C27"]={id=18,tier="business",sport=true}, -- blista2
    ["0x08B52B6B0C6D8F2C"]={id=19,tier="business",sport=true}, -- chavosxs
    ["0x370BE17E0B6B7ED5"]={id=20,tier="business",sport=true}, -- sugoi
    ["0x17E47FD641C94862"]={id=21,tier="business",sport=true}, -- sultan
    ["0xCAD62DB35E82D608"]={id=22,tier="business",sport=true}, -- vectre
    ["0xD8AD81C94214C243"]={id=23,tier="business",sport=true}, -- fr36
    ["0x40992EE4E6B8203D"]={id=24,tier="business",sport=false}, -- baller8
    ["0xE2DB600C92AC9F01"]={id=25,tier="business",sport=true}, -- zorrusso
    ["0xAB50F48174204E80"]={id=26,tier="business",sport=true}, -- carbonizzare
    ["0xA7F6AF9F0637077C"]={id=27,tier="business",sport=true}, -- cheetah2
    ["0xFC18EF4CCE88602D"]={id=28,tier="business",sport=true}, -- italirsx
    ["0xEAAF21F38026627D"]={id=29,tier="business",sport=true}, -- coquette
    ["0xD71B36A1BD18A62C"]={id=30,tier="business",sport=true}, -- coquette2
    ["0x96F79E5E3405B7E9"]={id=31,tier="business",sport=true}, -- coquette4
    ["0xDEAC79748CD8CB2C"]={id=32,tier="business",sport=false}, -- contender
    ["0x4C4015FEB328AF2C"]={id=33,tier="business",sport=true}, -- futo
    ["0xF213540D1A44A7F7"]={id=34,tier="business",sport=true}, -- penumbra
    ["0xAB82B7E169E2278E"]={id=35,tier="business",sport=true}, -- penumbraff
    ["0x23C17EE8ED35894A"]={id=36,tier="business",sport=true}, -- drafter
    ["0xDA58F0E6EFC40711"]={id=37,tier="business",sport=true}, -- animus
    ["0x973E6181F0D879DD"]={id=38,tier="business",sport=true}, -- tailgater2
    ["0x910B1F8191B0BE04"]={id=39,tier="business",sport=true}, -- jugular
    ["0x541613F9417C82BA"]={id=40,tier="business",sport=true}, -- infernus2
    ["0xC5DFEB180225A12A"]={id=41,tier="business",sport=true}, -- tempesta
    ["0xA01897A6CC17886A"]={id=42,tier="business",sport=false}, -- toros
    ["0xB6D4DCD1E5ACCBE0"]={id=43,tier="business",sport=true}, -- vitello
    ["0xD13C87879EDBAE35"]={id=44,tier="business",sport=true}, -- cometretro
    ["0xF061C09618DF81F2"]={id=45,tier="business",sport=true}, -- comet7
    ["0x45F41128D3E3CCE2"]={id=46,tier="business",sport=true}, -- growler
    ["0xE37CF089BDAFE9F0"]={id=47,tier="business",sport=true}, -- neon
    ["0x53A3F4AE497E0C3B"]={id=48,tier="business",sport=true}, -- furia
    ["0x9132B1FA6B156C7C"]={id=49,tier="business",sport=true}, -- emerus
    ["0x4D7D198C1208432D"]={id=50,tier="business",sport=true}, -- wymankitcar
    ["0x4491DD0C59FF2889"]={id=51,tier="business",sport=true}, -- sungrazer
    ["0x72439F02BA1A9AC3"]={id=52,tier="business",sport=true}, -- transgressor
    ["0x98616824B640027A"]={id=53,tier="business",sport=true}, -- thrax
    ["0x321B763D05866BAD"]={id=54,tier="business",sport=true}, -- cypher
    ["0x4956E53AFB9AE09A"]={id=55,tier="business",sport=true}, -- sentinelclassic2
    ["0xD9B8ECE077B55D68"]={id=56,tier="business",sport=true}, -- grouse
    ["0x5E9E7A5F19DC7A1A"]={id=57,tier="comfort_plus",sport=false}, -- buccaneer
    ["0xE0E74980BEB45423"]={id=58,tier="comfort_plus",sport=false}, -- devanity
    ["0xD15B07BA93B816BD"]={id=59,tier="comfort_plus",sport=false}, -- hermes
    ["0x2334AD44ED971FF4"]={id=60,tier="comfort_plus",sport=false}, -- schutzen
    ["0x4BAA0F622BBAB2AD"]={id=61,tier="comfort_plus",sport=false}, -- xls
    ["0x81BDC927EE9C8D03"]={id=62,tier="comfort_plus",sport=false}, -- bison
    ["0x090032E09079F6FE"]={id=63,tier="comfort_plus",sport=false}, -- bison1800
    ["0x8F3AF4A6D6096AE5"]={id=64,tier="comfort_plus",sport=false}, -- bison3800
    ["0x4A107770FE63D53A"]={id=65,tier="comfort_plus",sport=false}, -- buffalo
    ["0x006FB8715D528CAE"]={id=66,tier="comfort_plus",sport=false}, -- buffalo6
    ["0x879E06ECBD2569E2"]={id=67,tier="comfort_plus",sport=false}, -- gresleyxt
    ["0x42DC813EB4C33611"]={id=68,tier="comfort_plus",sport=false}, -- kamacho
    ["0xBFB1B6CF400D352A"]={id=69,tier="comfort_plus",sport=false}, -- mesa
    ["0x48AE8B3AD2BCF538"]={id=70,tier="comfort_plus",sport=false}, -- stallion
    ["0x6D2E53BDC0867BE1"]={id=71,tier="comfort_plus",sport=false}, -- burrito
    ["0xEAA63C6E490A96D5"]={id=72,tier="comfort_plus",sport=false}, -- granger3600lx
    ["0x0BF60E4074345147"]={id=73,tier="comfort_plus",sport=false}, -- picador
    ["0x3D45E1E69EC09232"]={id=74,tier="comfort_plus",sport=false}, -- tulip
    ["0x4D2A4F546914F0A4"]={id=75,tier="comfort_plus",sport=false}, -- vamos
    ["0x0969E976D376E60B"]={id=76,tier="comfort_plus",sport=false}, -- landstalker2
    ["0xAC66DA55BED1EB5F"]={id=77,tier="comfort_plus",sport=false}, -- baller2
    ["0x7D409A35DAD5745B"]={id=78,tier="comfort_plus",sport=false}, -- phoenix
    ["0xBCAF15C845737BDD"]={id=79,tier="comfort_plus",sport=false}, -- vivanite
    ["0x4F973E5E23201EB3"]={id=80,tier="comfort_plus",sport=false}, -- patriot3
    ["0x233129AD7F008CCF"]={id=81,tier="comfort_plus",sport=false}, -- astron
    ["0xA6476A758597B199"]={id=82,tier="comfort_plus",sport=false}, -- deviant
    ["0x98DF87F7F6F8963D"]={id=83,tier="comfort_plus",sport=false}, -- reblagts
    ["0x96CED66C211414ED"]={id=84,tier="comfort_plus",sport=false}, -- aleutian
    ["0x72FF33CB56CBAFCB"]={id=85,tier="comfort_plus",sport=false}, -- caracara4x4
    ["0x01A1AE9AB2380F78"]={id=86,tier="comfort_plus",sport=false}, -- dominator
    ["0x5C47104599AA0B25"]={id=87,tier="comfort_plus",sport=false}, -- dominatorclassic
    ["0xC9B18CF6B7CCF553"]={id=88,tier="comfort_plus",sport=false}, -- dominator7
    ["0x72D7BF7ED381CA0C"]={id=89,tier="comfort_plus",sport=false}, -- dominator9
    ["0x2C53994D504CB073"]={id=90,tier="comfort_plus",sport=false}, -- reclaimer
    ["0x1798B68C10F9C5D6"]={id=91,tier="comfort_plus",sport=false}, -- riata
    ["0x5414B212485DF7C9"]={id=92,tier="comfort_plus",sport=false}, -- sandking_4dr
    ["0xEBFC100021CE01E2"]={id=93,tier="comfort_plus",sport=false}, -- lasso
    ["0x8DB3B5E206EACA67"]={id=94,tier="comfort",sport=false}, -- emperor
    ["0x3FF96578A9E94CCE"]={id=95,tier="comfort",sport=false}, -- manana
    ["0xFDF0D712CD97F52C"]={id=96,tier="comfort",sport=false}, -- hellion
    ["0x6034E585C058FD02"]={id=97,tier="comfort",sport=false}, -- bison4
    ["0x9F29DF31FB88898F"]={id=98,tier="comfort",sport=false}, -- bison900
    ["0x109C27150483CB0F"]={id=99,tier="comfort",sport=false}, -- dorado
    ["0xAFB9906D03F76A66"]={id=100,tier="comfort",sport=false}, -- minivan
    ["0x96E180FBD7265F71"]={id=101,tier="comfort",sport=false}, -- yougaxl
    ["0x1226EFAFEE3CCE80"]={id=102,tier="comfort",sport=false}, -- granger
    ["0xD955DFF62D34D472"]={id=103,tier="comfort",sport=false}, -- meritlx
    ["0xA8F68CE7E46E0D83"]={id=104,tier="comfort",sport=false}, -- impaler5
    ["0xB0BE6E84D970FC62"]={id=105,tier="comfort",sport=false}, -- parkland
    ["0xFDC2384703533C75"]={id=106,tier="comfort",sport=false}, -- rancher
    ["0x606B327520962239"]={id=107,tier="comfort",sport=false}, -- tulip2
    ["0x896C98E9E590C2EB"]={id=108,tier="comfort",sport=false}, -- yosemite1500
    ["0x6B51DDE796318472"]={id=109,tier="comfort",sport=false}, -- chino
    ["0xFD7543F31248CA3A"]={id=110,tier="comfort",sport=false}, -- ruiner
    ["0x3E06C57806FDECD2"]={id=111,tier="comfort",sport=false}, -- asterope2
    ["0xE6D023B848F1A02C"]={id=112,tier="comfort",sport=false}, -- rebel
    ["0x3907B800D6180FB1"]={id=113,tier="comfort",sport=false}, -- pmp700
    ["0x460AE9E4BC7992D1"]={id=114,tier="comfort",sport=false}, -- zion2
    ["0xA3BA78A119B73731"]={id=115,tier="comfort",sport=false}, -- guardiantx2
    ["0x2F81C06CC0A606B0"]={id=116,tier="comfort",sport=false}, -- hustler
    ["0xE72C86983FEF4C16"]={id=117,tier="comfort",sport=false}, -- lowline
    ["0x218ED6596DF2B209"]={id=118,tier="comfort",sport=false}, -- marshall
    ["0xF8725D4D916C3935"]={id=119,tier="comfort",sport=false}, -- montagnepu
    ["0x272CFEA2B47C0A26"]={id=120,tier="comfort",sport=false}, -- reclaimerclassic
    ["0xFD9FB6022CD2E727"]={id=121,tier="comfort",sport=false}, -- riataclassic
    ["0xF1F7FF01F23FE089"]={id=122,tier="comfort",sport=false}, -- rumpo
    ["0x0BC314DB3E5FF14F"]={id=123,tier="comfort",sport=false}, -- sandkingxt
    ["0x72B512241F9BB986"]={id=124,tier="comfort",sport=false}, -- shifter
    ["0xFBE64412FD712CE6"]={id=125,tier="comfort",sport=false}, -- speedo
    ["0xE5735C4129014981"]={id=126,tier="comfort",sport=false}, -- stanier55
    ["0xB30F87FE30CA5AC0"]={id=127,tier="comfort",sport=false}, -- willard
    ["0x334A71C4C0F2E29E"]={id=128,tier="economy",sport=false}, -- primo
    ["0x1A57DBC37E9F7092"]={id=129,tier="economy",sport=false}, -- greta
    ["0xF2AE22B4FF884488"]={id=130,tier="economy",sport=false}, -- bogan
    ["0x1064EA864C37F874"]={id=131,tier="economy",sport=false}, -- swamp
    ["0x9694FFEC76339500"]={id=132,tier="economy",sport=false}, -- youga2
    ["0xEFBDE46D13A6E565"]={id=133,tier="economy",sport=false}, -- boxville
    ["0x17CBD2686317A450"]={id=134,tier="economy",sport=false}, -- taco
    ["0xAEBBE86DFF3FAC68"]={id=135,tier="economy",sport=false}, -- crawler
    ["0xB9B9435DF4F32CE5"]={id=136,tier="economy",sport=false}, -- declasse500
    ["0x5003005B5D442414"]={id=137,tier="economy",sport=false}, -- bobcatxl
    ["0x263BED25BE0A4AFA"]={id=138,tier="economy",sport=false}, -- impaler6
    ["0xB74B3DC9EF39491E"]={id=139,tier="economy",sport=false}, -- walton
    ["0x3A3B70BC9FAEDEE9"]={id=140,tier="economy",sport=false}, -- yosemite
    ["0x10B562DEC1E138AA"]={id=141,tier="economy",sport=false}, -- dominatorbuggy
    ["0x6CA96923A869BA29"]={id=142,tier="economy",sport=false}, -- arcturus
    ["0x37BBC46694970469"]={id=143,tier="economy",sport=false}, -- wastelander
    ["0xE1548070616D0EAA"]={id=144,tier="economy",sport=false}, -- bfinjection4
    ["0xF6A2671DB763F034"]={id=145,tier="economy",sport=false}, -- allander
    ["0x096412BE222F408B"]={id=146,tier="economy",sport=false}, -- feroci
    ["0xF859BABFBA9680C7"]={id=147,tier="economy",sport=false}, -- intruder
    ["0x585D8E38D55ED8B4"]={id=148,tier="economy",sport=false}, -- iota
    ["0xFDA9BEA1D416F987"]={id=149,tier="economy",sport=false}, -- blast
    ["0x047F7E807B407545"]={id=150,tier="economy",sport=false}, -- outlaw
    ["0x21D5061307A28EDC"]={id=151,tier="economy",sport=false}, -- journey
    ["0x78BDE0055076A5DE"]={id=152,tier="economy",sport=false}, -- woodland
    ["0x65A46D35B8A9CFAD"]={id=153,tier="economy",sport=false}, -- ganado
    ["0xAB8A9425D879B1C4"]={id=154,tier="economy",sport=false}, -- montagne
    ["0xA50F1E0137DD851F"]={id=155,tier="economy",sport=false}, -- montagnexl
    ["0xC5101D817A676095"]={id=156,tier="economy",sport=false}, -- slamvan
    ["0x72373068D9E0599E"]={id=157,tier="economy",sport=false}, -- stanier
    ["0xBF0A70C52349C98F"]={id=158,tier="economy",sport=false}, -- stanierg2
    ["0x071F190F26C024CC"]={id=159,tier="economy",sport=false}, -- moocher
    ["0x2559BA9E0E35B891"]={id=160,tier="economy",sport=false}, -- trotter
}
-- End fleet
local careerRules = {
    models=fleet,
    classes={[1]="comfort",[2]="comfort",[8]="economy",[17]="economy"},
}
local function modelKey(model)
    if type(model)=="string" and #model==18 and model:match("^0x%x+$")
        and model~="0x0000000000000000" then return "0x"..model:sub(3):upper() end
    return nil
end

local function normalized(value)
    return if type(value)=="number" and value>=0 and value<=1 then value else nil
end

local function baseClass(rules, model, class, kind, rear)
    if kind=="bike" then return "economy", "bike" end
    if kind~="car" then return "economy", "unknown" end
    local tier = model and type(rules.models)=="table" and rules.models[model]
    local sport = type(tier)=="table" and tier.sport
    if type(tier)=="table" then tier=tier.tier end
    local source = "model"
    if not tiers[tier] then
        tier = class and type(rules.classes)=="table" and rules.classes[class]
        if tier~="comfort" and tier~="economy" then return "economy", "unknown" end
        source = "class"
    end
    if not rear and not sport and tier~="economy" then return "economy", "no_rear" end
    return tier, source
end

return function(world, api)
    local native, call, position = api.native, api.native.call, api.position
    local exists, optional, NO_ENTITY = api.exists, api.optional, api.noEntity
    -- host.vehicleRules is optional. Only verified u64 model keys can grant
    -- higher tiers. Numeric class codes map to economy or comfort at most.
    local rules = if api.host and type(api.host.vehicleRules)=="table" then api.host.vehicleRules else careerRules
    local cab, comfort, selectedModel
    local capacity, bike, single = 0, false, false
    local function occupantAt(seat)
        local ped = call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",cab,seat)
        if ped and ped~=NO_ENTITY and native.handle_valid(ped) then return ped end
        return nil
    end

    local function free(seat)
        if seat<0 or seat>=capacity then return false end
        -- Only with exactly one passenger can "any passenger" (-2) identify seat 0.
        local vacant = call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", cab, seat)
        if vacant~=true and not (single and vacant==false
            and call("VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", cab, -2)==true) then return false end
        local direct = call("VEHICLE::IS_SEAT_WARP_ONLY", "h,i32->b", cab, seat)
        if occupantAt(seat) then return false end
        if direct==false then return true end
        -- Banshee and Coquette D10 can report five slots with every seat
        -- warp-only. Trust a verified sport model for front entry, never for -2.
        if direct==true and seat==0 then
            local car = not bike and selectedModel and fleet[selectedModel]
            if (single or (car and car.sport)) and native.resolve("TASK::TASK_WARP_PED_INTO_VEHICLE") then
                return true,true
            end
        end
        return false
    end

    -- City.15 compatibility only. Career never uses speed as class evidence.
    local function classify(model)
        if not modelKey(model) then return nil end
        local speed = optional("VEHICLE::GET_VEHICLE_MODEL_ESTIMATED_MAX_SPEED","u64->f32",model)
            or optional("VEHICLE::GET_VEHICLE_ESTIMATED_MAX_SPEED","h->f32",cab)
        if speed and speed>=10 and speed<=35 then return false end
        if speed and speed>=45 and speed<=120 then return true end
        return nil
    end

    function world.comfortAllowed()
        return comfort
    end

    -- Optional on this build. A missing or invalid channel invalidates the
    -- sample, so it can never look like a pristine car or a collision.
    function world.health()
        local okBody, body = pcall(call,"VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",cab)
        local okEngine, engine = pcall(call,"VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",cab)
        if okBody and normalized(body) and okEngine and normalized(engine) then
            return {body=body, engine=engine}
        end
        return nil
    end

    -- Root velocity, not bone 0. Optional on unsupported builds.
    function world.motion()
        local ok,x,y = pcall(call,"ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",cab,-1)
        if ok and type(x)=="number" and type(y)=="number" and x*x+y*y<150^2 then
            local fx,fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",cab)
            -- Signed sideways speed so opposite slides count separately.
            return x,y,x*fy-y*fx
        end
        return nil
    end

    function world.hasFreeSeat(seat)
        if seat~=nil then return free(seat) end
        return free(0) or free(1) or free(2)
    end

    -- Keep observations separate even when current policy cancels them alike.
    function world.driverStatus(player): (DriverStatus, string?)
        if not exists(player) then return "unavailable", nil end
        if call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", player, true) ~= false then return "dead", nil end
        if call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) ~= 0 then return "wanted", nil end
        local current = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", player, false)
        if current==NO_ENTITY or not exists(current) then return "absent", nil end
        if cab and cab ~= current then return "differentCab", nil end
        if call("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", current, -1) ~= player then
            return "notDriving", nil
        end
        return "ready", current
    end

    local function driveable(current)
        local dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", current)
        if dead==true then return false end
        if dead~=false then return nil end
        local ready = call("VEHICLE::IS_VEHICLE_DRIVEABLE", "h,b,b->b", current, false, false)
        return if type(ready)=="boolean" then ready else nil
    end

    local function vehicleKind(model)
        if call("VEHICLE::IS_THIS_MODEL_A_CAR","u64->b",model)==true then return "car" end
        if native.resolve("VEHICLE::IS_THIS_MODEL_A_BIKE")
            and native.resolve("VEHICLE::IS_THIS_MODEL_A_BICYCLE")
            and call("VEHICLE::IS_THIS_MODEL_A_BIKE","u64->b",model)==true
            and call("VEHICLE::IS_THIS_MODEL_A_BICYCLE","u64->b",model)==false then return "bike" end
        return "unsupported"
    end

    local function preview(current)
        local model = modelKey(call("ENTITY::GET_ENTITY_MODEL","h->u64",current))
        if not model then return nil,nil end
        return model,vehicleKind(model)
    end

    -- Rear access is structural. A current occupant does not remove a row.
    local function rearRow(current, count)
        if not count or count%1~=0 then return false end
        for seat=1,math.min(count-1,2) do
            local ok, warp = pcall(call,"VEHICLE::IS_SEAT_WARP_ONLY","h,i32->b",current,seat)
            if ok and warp==false then return true end
        end
        return false
    end

    -- Preview without acquiring a cab. After prepare, take one snapshot per
    -- offer and retain it in Ride. Later observations never modify that table.
    function world.vehicleStatus(player)
        local ok, status, current = pcall(world.driverStatus,player)
        if not ok or status~="ready" then
            return {baseClass="economy", class="economy", blocked=true,
                reasons={if ok then status else "unavailable"}}
        end
        local model, kind, count
        if cab then
            model,kind,count = selectedModel,if bike then "bike" else "car",capacity
        else
            local read, key, vehicleType = pcall(preview,current)
            if read then model,kind = key,vehicleType end
            count = optional("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS","h->i32",current)
        end
        local class = optional("VEHICLE::GET_VEHICLE_CLASS","h->i32",current)
        if class and (class<0 or class%1~=0) then class=nil end
        local rear = kind=="car" and rearRow(current,count)
        local base, source = baseClass(rules,model,class,kind,rear)
        local reasons = {}
        if base=="economy" then table.insert(reasons,source) end
        -- Only a disabled vehicle blocks service. Trip damage is tracked by Quality.
        local body = normalized(optional("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",current))
        local engine = normalized(optional("VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",current))
        local checked, drivable = pcall(driveable,current)
        local blockReason
        if body==0 or engine==0 or (checked and drivable==false) then blockReason = "repair"
        elseif not checked or drivable==nil then blockReason = "unavailable"
        elseif kind=="unsupported" or (count and count<1) then blockReason = "vehicle" end
        if blockReason then table.insert(reasons,1,blockReason) end
        return {baseClass=base, class=base,
            reasons=reasons, blocked=blockReason~=nil, source=source, rear=rear,
            cab=current, model=model, modelId=if model and fleet[model] then fleet[model].id else nil,
            vehicleClass=class}
    end

    function world.check(player, requireSeat, allowWalk)
        local status, current = world.driverStatus(player)
        if status=="wanted" then return "wanted" end
        local away = allowWalk and cab and (status=="absent" or status=="notDriving")
        if away then
            if not exists(cab) then return "damage" end
            local driver = occupantAt(-1)
            if driver and driver~=player then return "driver" end
            current = cab
        elseif status~="ready" then return "driver" end
        if not driveable(current) then return "damage" end
        if not cab then
            local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", current)
            local kind = vehicleKind(model)
            if kind=="unsupported" then return "vehicle" end
            bike = kind=="bike"
            local count:any = call("VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS", "h->i32", current)
            if type(count)~="number" or count%1~=0 or count<1 then return "vehicle" end
            single = count==1
            capacity = if bike then 1 else math.min(count,3)
            cab,selectedModel = current,modelKey(model)
            comfort = if world.experimental then classify(model) else nil
        end
        if away then return "away" end
        if requireSeat and not world.hasFreeSeat() then return "full" end
        return nil
    end

    function world.stopped()
        local speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", cab)
        return speed >= 0 and speed < 0.3
    end

    local function sideOf(b)
        local a = position(cab)
        local fx,fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", cab)
        return if (b.x-a.x)*fy - (b.y-a.y)*fx < 0 then 1 else 2
    end

    local function choose(near,previous,failed)
        -- A van can report a free rear seat with no usable door on that side.
        for _,seat in {0,near,3-near} do
            if seat~=previous and seat~=failed and free(seat) then return seat end
        end
        if previous~=nil and previous~=failed and free(previous) then return previous end
        return nil
    end

    -- Approach the chosen passenger door on foot (including a change of side).
    -- The VISE sbuf layout is the one used by ober_walk.nav on 1.0.2.1.
    local function door(seat,from)
        local c = position(cab)
        local fx,fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", cab)
        local k = if seat==1 then -1.9 else 1.9
        if bike then k = if (from.x-c.x)*fy - (from.y-c.y)*fx < 0 then -1.1 else 1.1 end
        local offset = if bike then -0.55 elseif seat==0 then 0.6 else -0.7
        return {x=c.x+fy*k+fx*offset, y=c.y-fx*k+fy*offset, z=c.z}
    end

    return {
        handle=function() return cab end,
        capacity=function() return capacity end,
        isBike=function() return bike end,
        occupantAt=occupantAt, free=free, sideOf=sideOf, choose=choose, door=door,
        release=function(stale)
            cab,comfort,selectedModel = nil,nil,nil
            capacity,bike,single = 0,false,false
            if stale then lastCab,lastModel = nil,nil end
        end,
    }
end
