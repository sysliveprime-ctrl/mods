--!strict
-- Use an immutable PT Sans Bold strip, 64x96 per cell. Loading fonts during
-- HUD drawing can rebuild the shared DX12 font atlas.
local UI = {}
-- Generated driver cells (tools/driver_ui.py)
local driverCells: {[string]:{number}} = {
    home={2,2,386,739},
    bill={392,2,416,208},
    top={812,2,314,160},
    goal50={1130,2,314,99},
    goal100={1448,2,314,99},
    banner={392,214,416,92},
    shift={812,214,350,88},
    metrics={1166,214,356,88},
    phoneOrder={1526,214,386,82},
    buttonsphone0={392,310,356,70},
    buttonsphone1={752,310,356,70},
    keep_comfort={1766,2,278,56},
    keep_comfort_plus={1112,310,278,56},
    keep_business={1394,310,278,56},
    shiftSmall={1676,310,350,54},
    permit_comfort={392,384,242,52},
    permit_comfort_plus={638,384,242,52},
    permit_business={884,384,242,52},
    surge={1130,384,356,52},
    buttonskb0={1490,384,356,52},
    buttonskb1={392,440,356,52},
    buttonsxbox0={752,440,356,52},
    buttonsxbox1={1112,440,356,52},
    buttonsps0={1472,440,356,52},
    buttonsps1={392,496,356,52},
    icon_blue={1916,214,50,50},
    icon_green={1970,214,50,50},
    icon_red={1850,384,50,50},
    icon_amber={1904,384,50,50},
    icon_purple={1958,384,50,50},
    online={752,496,320,48},
    offline={1076,496,320,48},
    factor15={1832,440,82,44},
    factor20={1918,440,82,44},
    factor30={1400,496,82,44},
    remaining1={1486,496,250,42},
    remaining2={1740,496,250,42},
    remaining3={392,552,250,42},
    remaining4={646,552,250,42},
    remaining5={900,552,250,42},
    remaining6={1154,552,250,42},
    remaining7={1408,552,250,42},
    remaining8={1662,552,250,42},
    remaining9={392,598,250,42},
    remaining10={646,598,250,42},
    remaining11={900,598,250,42},
    remaining12={1154,598,250,42},
    remaining13={1408,598,250,42},
    remaining14={1662,598,250,42},
    remaining15={392,644,250,42},
    remaining16={646,644,250,42},
    remaining17={900,644,250,42},
    remaining18={1154,644,250,42},
    remaining19={1408,644,250,42},
    remaining20={1662,644,250,42},
    done={392,690,314,42},
    verify={710,690,314,42},
    large_economy={1028,690,218,40},
    large_comfort={1250,690,218,40},
    large_comfort_plus={1472,690,218,40},
    large_business={1694,690,218,40},
    day={392,736,214,40},
    earned={610,736,214,40},
    pending={828,736,214,40},
    urgent={1046,736,356,39},
    before={1406,736,213,36},
    again={1623,736,213,36},
    start={2,780,213,36},
    rewind={219,780,213,36},
    noClock={436,780,213,36},
    orders={1916,552,96,36},
    order={1916,598,96,36},
    few={1916,644,96,36},
    save={653,780,350,36},
    reward={1007,780,350,36},
    rewardWin={1361,780,350,36},
    rewardLate={2,820,350,36},
    off={1840,736,176,34},
    search={1715,780,176,34},
    badge_economy={1895,780,149,34},
    badge_comfort={356,820,149,34},
    badge_comfort_plus={509,820,149,34},
    badge_business={662,820,149,34},
    experience={815,820,312,34},
    more={1994,496,46,34},
    tripOne={1131,820,142,34},
    tripFew={1277,820,142,34},
    tripMany={1423,820,142,34},
    noCar={1569,820,310,32},
    other={2,860,310,32},
    moto={316,860,310,32},
    slash={2024,214,12,32},
    colon={2030,310,12,32},
    need50={630,860,267,30},
    met50={901,860,267,30},
    need100={1172,860,267,30},
    met100={1443,860,267,30},
    bill_fare={1916,690,105,30},
    bill_tip={1883,820,105,30},
    bill_rating={1714,860,105,30},
    bill_bonus={1823,860,105,30},
    addressA={2,896,220,28},
    addressB={226,896,220,28},
    car1={450,896,238,26},
    car2={692,896,238,26},
    car3={934,896,238,26},
    car4={1176,896,238,26},
    car5={1418,896,238,26},
    car6={1660,896,238,26},
    car7={2,928,238,26},
    car8={244,928,238,26},
    car9={486,928,238,26},
    car10={728,928,238,26},
    car11={970,928,238,26},
    car12={1212,928,238,26},
    car13={1454,928,238,26},
    car14={1696,928,238,26},
    car15={2,958,238,26},
    car16={244,958,238,26},
    car17={486,958,238,26},
    car18={728,958,238,26},
    car19={970,958,238,26},
    car20={1212,958,238,26},
    car21={1454,958,238,26},
    car22={1696,958,238,26},
    car23={2,988,238,26},
    car24={244,988,238,26},
    car25={486,988,238,26},
    car26={728,988,238,26},
    car27={970,988,238,26},
    car28={1212,988,238,26},
    car29={1454,988,238,26},
    car30={1696,988,238,26},
    car31={2,1018,238,26},
    car32={244,1018,238,26},
    car33={486,1018,238,26},
    car34={728,1018,238,26},
    car35={970,1018,238,26},
    car36={1212,1018,238,26},
    car37={1454,1018,238,26},
    car38={1696,1018,238,26},
    car39={2,1048,238,26},
    car40={244,1048,238,26},
    car41={486,1048,238,26},
    car42={728,1048,238,26},
    car43={970,1048,238,26},
    car44={1212,1048,238,26},
    car45={1454,1048,238,26},
    car46={1696,1048,238,26},
    car47={2,1078,238,26},
    car48={244,1078,238,26},
    car49={486,1078,238,26},
    car50={728,1078,238,26},
    car51={970,1078,238,26},
    car52={1212,1078,238,26},
    car53={1454,1078,238,26},
    car54={1696,1078,238,26},
    car55={2,1108,238,26},
    car56={244,1108,238,26},
    car57={486,1108,238,26},
    car58={728,1108,238,26},
    car59={970,1108,238,26},
    car60={1212,1108,238,26},
    car61={1454,1108,238,26},
    car62={1696,1108,238,26},
    car63={2,1138,238,26},
    car64={244,1138,238,26},
    car65={486,1138,238,26},
    car66={728,1138,238,26},
    car67={970,1138,238,26},
    car68={1212,1138,238,26},
    car69={1454,1138,238,26},
    car70={1696,1138,238,26},
    car71={2,1168,238,26},
    car72={244,1168,238,26},
    car73={486,1168,238,26},
    car74={728,1168,238,26},
    car75={970,1168,238,26},
    car76={1212,1168,238,26},
    car77={1454,1168,238,26},
    car78={1696,1168,238,26},
    car79={2,1198,238,26},
    car80={244,1198,238,26},
    car81={486,1198,238,26},
    car82={728,1198,238,26},
    car83={970,1198,238,26},
    car84={1212,1198,238,26},
    car85={1454,1198,238,26},
    car86={1696,1198,238,26},
    car87={2,1228,238,26},
    car88={244,1228,238,26},
    car89={486,1228,238,26},
    car90={728,1228,238,26},
    car91={970,1228,238,26},
    car92={1212,1228,238,26},
    car93={1454,1228,238,26},
    car94={1696,1228,238,26},
    car95={2,1258,238,26},
    car96={244,1258,238,26},
    car97={486,1258,238,26},
    car98={728,1258,238,26},
    car99={970,1258,238,26},
    car100={1212,1258,238,26},
    car101={1454,1258,238,26},
    car102={1696,1258,238,26},
    car103={2,1288,238,26},
    car104={244,1288,238,26},
    car105={486,1288,238,26},
    car106={728,1288,238,26},
    car107={970,1288,238,26},
    car108={1212,1288,238,26},
    car109={1454,1288,238,26},
    car110={1696,1288,238,26},
    car111={2,1318,238,26},
    car112={244,1318,238,26},
    car113={486,1318,238,26},
    car114={728,1318,238,26},
    car115={970,1318,238,26},
    car116={1212,1318,238,26},
    car117={1454,1318,238,26},
    car118={1696,1318,238,26},
    car119={2,1348,238,26},
    car120={244,1348,238,26},
    car121={486,1348,238,26},
    car122={728,1348,238,26},
    car123={970,1348,238,26},
    car124={1212,1348,238,26},
    car125={1454,1348,238,26},
    car126={1696,1348,238,26},
    car127={2,1378,238,26},
    car128={244,1378,238,26},
    car129={486,1378,238,26},
    car130={728,1378,238,26},
    car131={970,1378,238,26},
    car132={1212,1378,238,26},
    car133={1454,1378,238,26},
    car134={1696,1378,238,26},
    car135={2,1408,238,26},
    car136={244,1408,238,26},
    car137={486,1408,238,26},
    car138={728,1408,238,26},
    car139={970,1408,238,26},
    car140={1212,1408,238,26},
    car141={1454,1408,238,26},
    car142={1696,1408,238,26},
    car143={2,1438,238,26},
    car144={244,1438,238,26},
    car145={486,1438,238,26},
    car146={728,1438,238,26},
    car147={970,1438,238,26},
    car148={1212,1438,238,26},
    car149={1454,1438,238,26},
    car150={1696,1438,238,26},
    car151={2,1468,238,26},
    car152={244,1468,238,26},
    car153={486,1468,238,26},
    car154={728,1468,238,26},
    car155={970,1468,238,26},
    car156={1212,1468,238,26},
    car157={1454,1468,238,26},
    car158={1696,1468,238,26},
    car159={2,1498,238,26},
    car160={244,1498,238,26},
    pinA={2012,384,26,26},
    pinB={2004,440,26,26},
    msg_speed={486,1498,282,26},
    sub_speed={772,1498,282,26},
    msg_turn={1058,1498,282,26},
    sub_turn={1344,1498,282,26},
    msg_damage={1630,1498,282,26},
    sub_damage={2,1528,282,26},
    msg_earlyStop={288,1528,282,26},
    sub_earlyStop={574,1528,282,26},
    msg_orderSearch={860,1528,282,26},
    sub_orderSearch={1146,1528,282,26},
    msg_pickup={1432,1528,282,26},
    sub_pickup={1718,1528,282,26},
    msg_drive={2,1558,282,26},
    sub_drive={288,1558,282,26},
    msg_wait={574,1558,282,26},
    sub_wait={860,1558,282,26},
    msg_stop={1146,1558,282,26},
    sub_stop={1432,1558,282,26},
    msg_endStop={1718,1558,282,26},
    sub_endStop={2,1588,282,26},
    msg_searching={288,1588,282,26},
    sub_searching={574,1588,282,26},
    msg_checking={860,1588,282,26},
    sub_checking={1146,1588,282,26},
    msg_walk={1432,1588,282,26},
    sub_walk={1718,1588,282,26},
    msg_blocked={2,1618,282,26},
    sub_blocked={288,1618,282,26},
    msg_full={574,1618,282,26},
    sub_full={860,1618,282,26},
    msg_move={1146,1618,282,26},
    sub_move={1432,1618,282,26},
    msg_safe={1718,1618,282,26},
    sub_safe={2,1648,282,26},
    msg_enter={288,1648,282,26},
    sub_enter={574,1648,282,26},
    msg_exit={860,1648,282,26},
    sub_exit={1146,1648,282,26},
    msg_cancelstop={1432,1648,282,26},
    sub_cancelstop={1718,1648,282,26},
    msg_driverWait={2,1678,282,26},
    sub_driverWait={288,1678,282,26},
    msg_late={574,1678,282,26},
    sub_late={860,1678,282,26},
    msg_cancel={1146,1678,282,26},
    msg_offline={1432,1678,282,26},
    msg_why_blocked={1718,1678,282,26},
    msg_why_lost={2,1708,282,26},
    msg_why_exit={288,1708,282,26},
    msg_why_road={574,1708,282,26},
    msg_why_full={860,1708,282,26},
    msg_why_driver={1146,1708,282,26},
    msg_why_damage={1432,1708,282,26},
    msg_why_wanted={1718,1708,282,26},
    msg_why_mission={2,1738,282,26},
    msg_why_unavailable={288,1738,282,26},
    msg_why_money={574,1738,282,26},
    msg_why_vehicle={860,1738,282,26},
    msg_why_offline={1146,1738,282,26},
    msg_leveldown={1432,1738,282,26},
    msg_plus={1718,1738,282,26},
    sub_plus={2,1768,282,26},
    msg_business={288,1768,282,26},
    sub_business={574,1768,282,26},
    msg_retry={860,1768,282,26},
    sub_retry={1146,1768,282,26},
    msg_error={1432,1768,282,26},
    sub_error={1718,1768,282,26},
    msg_uncertain={2,1798,282,26},
    sub_uncertain={288,1798,282,26},
    msg_bank={574,1798,182,26},
    sub_bank={760,1798,282,26},
    msg_wallet={1046,1798,182,26},
    sub_wallet={1232,1798,282,26},
    msg_partial={1518,1798,182,26},
    sub_partial={1704,1798,282,26},
    msg_bonusWin={2,1828,282,26},
    msg_bonusLate={288,1828,282,26},
    msg_won={574,1828,282,26},
    msg_missed={860,1828,282,26},
    msg_bonus={1146,1828,282,26},
    msg_unrated={1432,1828,282,26},
    msg_level_economy={1718,1828,282,26},
    msg_level_comfort={2,1858,282,26},
    msg_level_comfort_plus={288,1858,282,26},
    msg_level_business={574,1858,282,26},
    edgeTop={860,1858,392,25},
    edgeBottom={1256,1858,392,25},
}
-- End driver cells
UI.driverCells = table.freeze(driverCells)

-- Small projection types keep rendering independent of the native world.
type Order = {
    client:number?, tariff:string?, earlyStop:boolean?, urgent:boolean?, rushWon:boolean?, seconds:number?,
    demand:number?, multiplier:number?, tripMeters:number?, tripEstimate:boolean?, economy:boolean?,
}
type Offer = Order & {
    from:number, to:number, amount:number, meters:number, estimate:boolean?, locked:boolean?,
    remaining:number, offerDuration:number,
}
type Hint = {phase:string, receipt:any?, driverWait:number?, earlyStop:boolean?, reason:string?, waiting:number?, passengerDistance:number?, boardRemaining:number?, radius:number, distance:number?}
type Timer = {phase:string, urgent:boolean?, rushWon:boolean?, seconds:number?}
local root = "media/yandaxi/"
local shared = {e04_star=true, r_places=true, v2_on=true, v2_off=true}

local function assets(language: string?): string
    return if language == "ru" then root else root .. "en/"
end

local widths: {[string]:number} = {[" "]=0.22, ["."]=0.28, [","]=0.28, m=0.79, c=0.45, s=0.45, ["~"]=0.6}

function UI.layout(w:number, h:number, x:any, y:any, rw:any, rh:any): (number, number, number)
    if not (type(x) == "number" and type(y) == "number" and type(rw) == "number" and type(rh) == "number"
        and x >= 0 and y >= 0 and rw > 0 and rh > 0 and x+rw <= 1 and y+rh <= 1) then
        x,y,rw,rh = 0.775,0.445,0.175,0.485
    end
    local k = math.min(w*rw/410, h*rh/838)
    return w*(x+rw/2)-205*k, h*(y+rh/2)-419*k, k
end

local function numberWidth(value:string, size:number):number
    local width = 0
    for i=1,#value do width += (widths[value:sub(i,i)] or 0.55)*size end
    return width
end

local function numberLabel(ui:any,x:number,y:number,k:number,value:string, cx:number, cy:number, size:number, white:boolean?, language:string?, strip:string?, green:boolean?)
    local glyphs = if language == "ru" then "0123456789$.,kmc~" else "0123456789$.,kms~"
    local atlas = assets(language) .. (strip or "digits.png")
    local px = size*k
    local cell = 64/76*px
    local top = y+cy*k-48/76*px
    local left = x+cx*k-numberWidth(value,px)/2
    local c = if white then 1 else 0.11
    for i=1,#value do
        local ch = value:sub(i,i)
        local advance = (widths[ch] or 0.55)*px
        local index = string.find(glyphs,ch,1,true)
        if index then
            local gx = left+(advance-cell)/2
            ui.push_clip_rect(gx,top,cell,1.5*cell)
            local ok = ui.draw_image(atlas,gx-(index-1)*cell,top,#glyphs*cell,1.5*cell,if green then 0 else c,if green then 0.47 else c,if green then 0.32 else c,1)
            ui.pop_clip_rect()
            if not ok then error("missing "..atlas) end
        end
        left += advance
    end
end

-- Generated by tools/city_ui.py. Logical 1024 x 1024, shared RU/EN layout.
local cityCells: {[string]:{number}} = {
    summary={2,2,392,212},
    history={398,2,352,96},
    stage_walk={2,218,334,60},
    stage_enter={340,218,334,60},
    stage_stop={678,218,334,60},
    stage_checking={2,282,334,60},
    stage_full={340,282,334,60},
    stage_blocked={678,282,334,60},
    stage_pickup={2,346,334,60},
    stage_wait={340,346,334,60},
    stage_search={678,346,334,60},
    timer={2,410,300,58},
    timeout={306,410,300,58},
    factors={610,410,350,44},
    demand={2,472,350,44},
    review_great={356,472,350,44},
    review_damage={2,520,350,44},
    review_speed={356,520,350,44},
    review_turn={2,568,350,44},
    review_damage_speed={356,568,350,44},
    review_damage_turn={2,616,350,44},
    review_rush={356,616,350,44},
    acceptText={754,2,108,40},
    rush={866,2,154,38},
    rushOnly={710,472,154,38},
    won={868,472,154,38},
    onTime={710,520,304,36},
    late={710,568,304,36},
    economy={710,616,128,36},
    comfort={842,616,128,36},
    comfort_plus={2,664,128,36},
    business={134,664,128,36},
    closed={266,664,128,36},
    name1={398,664,84,36},
    name2={486,664,84,36},
    name3={574,664,84,36},
    name4={662,664,84,36},
    name5={750,664,84,36},
    name6={838,664,84,36},
    name7={926,664,84,36},
    name8={2,704,84,36},
    name9={90,704,84,36},
    name10={178,704,84,36},
    name11={266,704,84,36},
    name12={354,704,84,36},
    missing={964,410,42,36},
    unknown={442,704,336,26},
    model={2,744,336,26},
    bike={342,744,336,26},
    no_rear={682,744,336,26},
    level={2,774,336,26},
    vehicle={342,774,336,26},
    unavailable={682,774,336,26},
    fallback={2,804,336,26},
    unknownPay={342,804,336,26},
    class={782,704,228,26},
    repair={682,804,228,26},
    curve={2,834,228,26},
    fixed={234,834,228,26},
    before={466,834,228,26},
    bank={698,834,228,26},
    wallet={2,864,228,26},
    resetText={234,864,228,26},
    backText={466,864,228,26},
    tariffText={698,864,228,26},
    again={2,894,228,26},
}

local function decimal(value:string,language:string?):string
    return if language=="ru" then (value:gsub("%.",",")) else value
end

local function distanceText(meters:number,estimate:boolean?,language:string?):string
    local shown = if meters<1000 then tostring(math.ceil(meters)).." m" else string.format("%.1f km",meters/1000)
    return (if estimate then "~" else "")..decimal(shown,language)
end

local function tier(order:Order):string
    return order.tariff or (if order.economy then "economy" else "comfort")
end

local function limitation(code:string):string
    return if cityCells[code] then code else "vehicle"
end

-- One extra VISE picture per language. Use the same clip API as the address
-- strip so native sprites, the compact phone and offline previews agree.
local function cityPanel(ui:any,x:number,y:number,k:number,language:string?)
    local atlas=root..(if language=="ru" then "atlas_city_ru.png" else "atlas_city_en.png")
    local function tile(name:string,l:number,t:number,scale:number?)
        local cell=cityCells[name]
        local s=k*(scale or 1)
        local left,top=x+l*k,y+t*k
        ui.push_clip_rect(left,top,cell[3]*s,cell[4]*s)
        local ok=ui.draw_image(atlas,left-cell[1]*s,top-cell[2]*s,1024*s,1024*s,1,1,1,1)
        ui.pop_clip_rect()
        if not ok then error("missing "..atlas) end
    end
    local function fit(value:string,cx:number,cy:number,size:number,width:number,white:boolean?)
        numberLabel(ui,x,y,k,value,cx,cy,math.min(size,width/numberWidth(value,1)),white,language)
    end
    local function timer(seconds:number,cx:number,cy:number,size:number,white:boolean)
        local total=math.clamp(math.ceil(seconds),0,5999)
        local offset=size*0.73
        fit(string.format("%02d",math.floor(total/60)),cx-offset,cy,size,50,white)
        fit(string.format("%02d",total%60),cx+offset,cy,size,50,white)
    end
    local function passenger(order:Order,l:number,t:number,scale:number?)
        if order.client then tile("name"..order.client,l,t,scale) end
    end
    local function rush(order:Order,l:number,t:number)
        if not order.urgent then return end
        if order.rushWon then
            tile("won",l,t)
        elseif order.seconds then
            tile("rush",l,t)
            timer(order.seconds,l+115.5,t+19,22,false)
        else
            tile("rushOnly",l,t)
        end
    end
    local function distance(meters:number?,estimate:boolean?,cx:number,cy:number,size:number,width:number)
        if meters then
            fit(distanceText(meters,estimate,language),cx,cy,size,width)
        else
            tile("missing",cx-21,cy-18)
        end
    end
    local function factors(order:Order,l:number,t:number)
        tile("factors",l,t)
        fit(decimal(string.format("%.1f",order.demand or 1),language),l+133,t+22,23,54)
        fit(decimal(string.format("%.2f",order.multiplier or 1),language),l+311,t+22,23,66)
    end
    local function center(name:string,cx:number,cy:number,scale:number?)
        local cell=cityCells[name]
        local s=scale or 1
        tile(name,cx-cell[3]*s/2,cy-cell[4]*s/2,s)
    end
    return {tile=tile,fit=fit,timer=timer,passenger=passenger,rush=rush,distance=distance,factors=factors,center=center}
end

-- Logical positions in the bilingual driver sheet, also used on the phone.
local function driver(ui:any,x:number,y:number,k:number,lang:string?)
    local path=root.."atlas_driver_"..(if lang=="ru" then "ru" else "en")..".png"
    return function(name:string,l:number,t:number,scale:number?)
        local cell=assert(driverCells[name],"driver cell "..name)
        local s=k*(scale or 1)
        local a,b=x+l*k,y+t*k
        ui.push_clip_rect(a,b,cell[3]*s,cell[4]*s)
        local ok=ui.draw_image(path,a-cell[1]*s,b-cell[2]*s,2048*s,2048*s,1,1,1,1)
        ui.pop_clip_rect()
        if not ok then error("missing "..path) end
    end
end

local function offerCard(ui:any,r:Offer,x:number,y:number,k:number,lang:string?,device:string?)
    local p=cityPanel(ui,x,y,k,lang)
    local draw=driver(ui,x,y,k,lang)
    local surge=(r.demand or 1)>1
    local extra=(if surge then 60 else 0)+(if r.urgent then 46 else 0)
    local phone=device==nil
    if not phone then
        draw("edgeTop",0,0)
        ui.draw_rect(x,y+24*k,392*k,(250+extra)*k,1,1,1,1,0)
        draw("edgeBottom",0,273+extra)
    end
    p.passenger(r,14,12,1.08)
    p.tile(tier(r),244,12)
    draw("metrics",18,60)
    p.distance(r.meters,r.estimate,104,116,31,151)
    p.distance(r.tripMeters,r.tripEstimate,288,116,31,151)
    local top=if phone then 170 else 156
    if surge then
        draw("surge",18,top)
        draw("factor"..math.round((r.demand or 1)*10),282,top+4)
        top+=60
    end
    if r.urgent then
        draw("urgent",18,top)
        p.timer(r.seconds or 0,312,top+20,21,false)
        top+=46
    end
    if phone then top+=(if extra==0 then 82 else 26) end
    for i,id in {r.from,r.to} do
        local key=if i==1 then "A" else "B"
        local line=top+(i-1)*(if phone then 92 else 35)
        if phone then
            draw("address"..key,54,line)
            line+=26
        end
        draw("pin"..key,18,line+5)
        local left,ay=x+54*k,y+line*k
        ui.push_clip_rect(left,ay,320*k,36*k)
        ui.draw_image(root.."r_places.png",left-(id%6)*320*k,ay-math.floor(id/6)*36*k,1920*k,2016*k,1,1,1,1)
        ui.pop_clip_rect()
    end
    local by=if phone then 564 else 232+extra
    local bh=if phone then 70 else 52
    draw("buttons"..(device or "phone")..(if surge then "1" else "0"),18,by)
    local remaining=math.clamp(r.remaining,0,r.offerDuration)
    if remaining>0 then
        ui.draw_rect(x+185*k,y+(by+bh-8)*k,174*k*remaining/r.offerDuration,3*k,
            if surge then 1 else 0.62,if surge then 1 else 0.36,if surge then 1 else 0,0.64,1*k)
    end
    p.fit(tostring(math.ceil(remaining))..(if lang=="ru" then " c" else " s"),342,by+bh/2,if phone then 22 else 19,54,surge)
end

function UI.offer(ui:any,ride:Offer,pad:string,language:string?)
    local device=if pad=="dualshock" or pad=="dualsense" then "ps" elseif pad=="none" then "kb" else "xbox"
    local extra=(if (ride.demand or 1)>1 then 60 else 0)+(if ride.urgent then 46 else 0)
    offerCard(ui,ride,1440,660-extra,1,language,device)
end

-- Independent of UI.hint. Keep the 12%-height zone banner and captions clear.
function UI.timer(ui:any,ride:Timer,w:number,h:number,language:string?)
    -- Arrival wins even at zero seconds. A failed exit task can leave phase=drive.
    if ride.rushWon or not (ride.phase=="drive" and ride.urgent and ride.seconds and w>0 and h>0) then return end
    local k=math.min(w*0.9/300,h/1080)
    local panel=cityPanel(ui,(w-300*k)/2,h*0.05,k,language)
    panel.tile(if ride.seconds>0 then "timer" else "timeout",0,0)
    panel.timer(ride.seconds,241,29,30,false)
end

function UI.passengerMarker(ui:any,pin:any)
    local w,h=ui.viewport_size()
    if w<=0 or h<=0 then return end
    local k=math.clamp(h/1080,0.8,2)
    local r,g,b=1,0.84,0.04
    local x,y=pin.x*w,pin.y*h
    local dx,dy=pin.dx or 0,pin.dy or 1
    for _,outline in {true,false} do
        for _,side in {-1,1} do
            local left = x+(side*10*dy-9*dx)*k
            local top = y-(side*10*dx+9*dy)*k
            if outline then ui.draw_line(left,top,x,y,0.05,0.05,0.06,0.94,8*k)
            else ui.draw_line(left,top,x,y,r,g,b,1,4*k) end
        end
    end
end

-- One shared sheet from tools/trip_ui.py, with English in the lower half.
local tripCells: {[string]:{number}} = {
    driverWait={2,2,354,60}, earlyStop={2,66,354,60}, partial={2,130,350,36},
    orderSearch={2,170,176,44}, dot={194,170,6,6}, earlyAddress={2,218,216,30},
}
local function tripSprite(ui:any,name:string,x:number,y:number,k:number,language:string?,alpha:number?)
    local cell=tripCells[name]
    local top=cell[2]+(if language=="ru" then 0 else 256)
    ui.push_clip_rect(x,y,cell[3]*k,cell[4]*k)
    local ok=ui.draw_image(root.."atlas_trip.png",x-cell[1]*k,y-top*k,384*k,512*k,1,1,1,alpha or 1)
    ui.pop_clip_rect()
    return ok
end

function UI.hint(ride:Hint):string?
    local phase = ride.phase
    if phase=="cancel" then return "cancelstop" end
    if phase=="checking" then return if ride.receipt then nil else "orderSearch" end
    if phase=="drive" then
        if ride.driverWait~=nil then return "driverWait" end
        if ride.earlyStop then return if ride.reason=="move" then "move" else "earlyStop" end
    end
    if ride.reason=="move" then return "move" end
    if phase=="pickup" and (ride.passengerDistance or ride.boardRemaining) then return "pickup" end
    if phase=="pickup" and ride.waiting~=nil then return "searching" end
    if phase=="board" and ride.reason then return ride.reason end
    if phase=="board" or phase=="exit" then return phase end
    if (phase=="pickup" or phase=="drive") and ride.distance and ride.distance<=100 then
        return if ride.distance<=ride.radius then "stop" else phase
    end
    return nil
end

local function zone(ui:any,ride:any,hint:string,x:number,y:number,k:number,language:string?)
    if (ride.phase=="board" or ride.phase=="pickup") and ride.boardStage
        and (ride.phase=="board" or ride.passengerDistance or ride.boardRemaining) then
        local stage=if ride.phase=="board" and ride.reason then ride.reason else ride.boardStage
        local panel=cityPanel(ui,x,y,k,language)
        panel.tile("stage_"..stage,10,0)
        panel.distance(ride.passengerDistance,false,233,30,22,74)
        if ride.boardRemaining and ride.boardRemaining<=10 then
            panel.fit(tostring(math.ceil(ride.boardRemaining))..(if language=="ru" then " c" else " s"),310,30,22,58)
        end
        return true
    end
    if hint=="driverWait" or hint=="earlyStop" then
        if not tripSprite(ui,hint,x,y,k,language) then return false end
        if hint=="driverWait" then
            -- The colon is baked into the badge. Round up until the last instant.
            local left=math.clamp(math.ceil(ride.driverWait),0,30)
            numberLabel(ui,x,y,k,"0",280,30,28,true,language)
            numberLabel(ui,x,y,k,string.format("%02d",left),311,30,28,true,language)
        end
        return true
    end
    local drawn=ui.draw_image(assets(language).."r_zone_"..hint..".png",x,y,354*k,60*k,1,1,1,1)
    if drawn and (hint=="pickup" or hint=="drive") then
        local left=math.ceil(ride.distance-ride.radius)
        numberLabel(ui,x,y,k,tostring(left).." m",300,30,26,nil,language)
    end
    return drawn
end

-- One top-right slot. Only the owner selected by tick draws here.
local function popup(ui:any,lang:string?,title:string,sub:string?,tone:string,progress:number?)
    local w,h=ui.viewport_size()
    local k=math.min(w/1920,h/1080)
    local x,y=w-504*k,74*k
    local draw=driver(ui,x,y,k,lang)
    draw("banner",0,0)
    draw("icon_"..tone,17,21)
    draw("msg_"..title,83,17)
    if sub then draw(sub,83,47) end
    if progress and progress>0 then
        local c=if tone=="green" then {0,0.65,0.46} elseif tone=="purple" then {0.5,0.21,0.86}
            elseif tone=="amber" then {0.97,0.62,0.05} else {0.8,0.23,0.17}
        ui.draw_rect(x+23*k,y+88*k,370*k*math.min(1,progress),4*k,c[1],c[2],c[3],0.8,1)
    end
    return cityPanel(ui,x,y,k,lang),draw
end

function UI.reaction(ui:any,key:string,left:number,language:string?)
    if left<=0 then return end
    local code=if key=="stop" then "earlyStop" else key
    popup(ui,language,code,"sub_"..code,if key=="stop" then "red" else "amber",left/3)
end

function UI.banner(ui:any,ride:any,_w:number,_h:number,language:string?)
    local hint=UI.hint(ride)
    if not hint then return end
    local name:string=hint
    if hint=="stop" and ride.phase=="drive" then name="endStop"
    elseif hint=="move" and (ride.phase=="drive" or ride.phase=="exit") then name="safe"
    elseif hint=="board" then name=ride.boardStage or "enter"
    elseif hint=="pickup" and (ride.passengerDistance or ride.boardRemaining) then
        name=ride.boardStage or "pickup"
    end
    if name=="search" then name="searching" end
    if not driverCells["sub_"..name] then name="checking" end
    local tone=if name=="driverWait" or name=="earlyStop" then "red"
        elseif name=="safe" or name=="move" or name=="full" or name=="blocked" or name=="cancelstop" then "amber"
        elseif name=="stop" or name=="endStop" or name=="enter" then "green" else "blue"
    local countdown = (ride.phase=="board" or ride.phase=="pickup") and ride.boardRemaining and ride.boardRemaining<=10
    local p,draw=popup(ui,language,name,if countdown then nil else "sub_"..name,tone,nil)
    if countdown then
        local small = name~="walk" and name~="wait"
        draw("sub_"..name,83,if small then 50 else 47,if small then 0.79 else 1)
        p.fit(tostring(math.ceil(ride.boardRemaining))..(if language=="ru" then " c" else " s"),350,60,19,64)
    end
    if name=="driverWait" then
        draw("colon",307,44)
        p.timer(ride.driverWait,313,60,21,false)
    elseif name=="pickup" or name=="drive" then
        p.distance(if ride.distance then math.max(0,ride.distance-ride.radius) else nil,false,285,60,20,127)
    elseif name=="wait" or name=="walk" then
        p.distance(ride.passengerDistance,false,254,60,20,99)

    end
end

function UI.notice(ui:any,n:any,language:string?)
    local kind=n.kind
    local key,sub,tone=kind,"sub_"..kind,"amber"
    if kind=="leveldown" then sub="msg_level_"..n.level
    elseif kind=="business" or kind=="plus" then tone="purple"
    elseif kind=="approach" then key,sub="blocked","sub_blocked"
    elseif kind=="offline" or kind=="cancel" then
        sub="msg_why_"..(n.reason or "unavailable")
        if not driverCells[sub] then sub="msg_why_unavailable" end
        tone="red"
    elseif kind=="error" or kind=="retry" then tone="red" end
    popup(ui,language,key,sub,tone,n.left/4)
end

function UI.miniReceipt(ui:any,n:any,lang:string?,_phoneVisible:boolean?)
    local b=n.bill
    if b.result~="bank" and b.result~="wallet" then
        popup(ui,lang,"uncertain","sub_uncertain","red",n.left/4)
        return
    end
    local x,y=1416,74
    local draw=driver(ui,x,y,1,lang)
    local p=cityPanel(ui,x,y,1,lang)
    local key=if b.earlyStop then "partial" else b.result
    draw("bill",0,0)
    if b.bonus and b.review then draw("banner",0,153) end
    draw(if b.earlyStop then "icon_amber" else "icon_green",17,21)
    draw("msg_"..key,83,17)
    local detail=if b.bonus then "msg_bonus" else "sub_"..key
    if b.urgent and not b.earlyStop then
        detail=if b.bonus then (if b.rushWon then "msg_bonusWin" else "msg_bonusLate")
            elseif b.rushWon then "msg_won" else "msg_missed"
    end
    draw(detail,83,47)
    p.fit("$"..b.amount,331,30,30,125)
    draw("bill_fare",21,91)
    p.fit("$"..b.base,144,106,20,79)
    draw(if b.bonus then "bill_bonus" else "bill_tip",211,91)
    p.fit("$"..(b.bonus or b.tip),353,106,20,84)
    if b.bonus then
        draw("bill_tip",21,120)
        p.fit("$"..b.tip,144,135,20,79)
    end
    local row=if b.bonus then 155 else 128
    if b.stars then
        for i=1,5 do
            ui.draw_image(assets(lang).."hud_bill_"..(if i<=b.stars then "star" else "empty")..".png",
                x+20+(i-1)*26,y+row,26,26,1,1,1,1)
        end
    else draw("msg_unrated",21,row) end
    if n.rating then
        draw("bill_rating",211,row-2)
        p.fit(decimal(string.format("%.2f",n.rating),lang),353,row+13,21,79)
    end
    if b.review then
        p.tile("review_"..b.review,33,if b.bonus then 187 else 158)
    end
    ui.draw_rect(x+23,y+(if b.bonus and b.review then 241 else 204),370*math.clamp(n.left/(if b.bonus then 5 else 4),0.001,1),4,0,0.62,0.43,0.8,1)
end

function UI.draw(ui:any, ride:any, pad:string, rx:any, ry:any, rw:any, rh:any, language:string?): boolean?
    local w,h = ui.viewport_size()
    if not (w > 0 and h > 0) then return nil end
    local x,y,k = UI.layout(w,h,rx,ry,rw,rh)
    local directory = assets(language)
    local function image(name:string, left:number, top:number, width:number, height:number): boolean
        return ui.draw_image((if shared[name] then root else directory) .. name .. ".png", x+left*k, y+top*k, width*k, height*k, 1,1,1,1)
    end
    local function label(value:string, cx:number, cy:number, size:number, white:boolean?)
        numberLabel(ui,x,y,k,value,cx,cy,size,white,language)
    end

    local function place(id:number,left:number,top:number,width:number)
        local height = width*36/320
        ui.push_clip_rect(x+left*k,y+top*k,width*k,height*k)
        local ok = image("r_places",left-(id%6)*width,top-math.floor(id/6)*height,width*6,height*56)
        ui.pop_clip_rect()
        if not ok then error("missing address atlas") end
    end

    local function dropoff(order:any,left:number,top:number,width:number)
        if order.earlyStop then
            tripSprite(ui,"earlyAddress",x+left*k,y+top*k,k*width/260,language)
        else
            place(order.to,left,top,width)
        end
    end

    local panel=cityPanel(ui,x,y,k,language)
    local function rating(value:number?,cx:number,cy:number)
        if value then
            panel.fit(decimal(string.format("%.2f",value),language),cx,cy,23,76)
        else
            panel.center("missing",cx,cy)
        end
    end
    local function fill(left:number,top:number,width:number,height:number,fraction:number,danger:boolean?)
        ui.draw_rect(x+left*k,y+top*k,width*k,height*k,0.94,0.95,0.96,1,18*k)
        if fraction>0 then
            ui.push_clip_rect(x+left*k,y+top*k,width*k*math.min(1,fraction),height*k)
            ui.draw_rect(x+left*k,y+top*k,width*k,height*k,1,if danger then 0.65 else 0.85,
                if danger then 0.59 else 0.14,1,18*k)
            ui.pop_clip_rect()
        end
    end
    local function profileScreen(confirm:boolean)
        ui.push_clip_rect(x,y,410*k,838*k)
        local ok=image("e04_profile",if confirm then -410 else 0,0,820,838)
        ui.pop_clip_rect()
        return ok
    end
    local draw=driver(ui,x,y,k,language)
    local function counter(n:number,total:number,cy:number)
        panel.fit(tostring(math.min(n,total)),299,cy,20,43)
        draw("slash",319,cy-16)
        panel.fit(tostring(total),353,cy,20,42)
    end
    local function progress(n:number,total:number,top:number,career:boolean)
        local width=314*k*math.clamp(n/total,0,1)
        if width>0 then
            ui.draw_rect(x+48*k,y+top*k,width,10*k,if career then 0.84 else 0,
                if career then 0.57 else 0.49,if career then 0 else 0.37,1,math.min(5*k,width/2))
        end
    end
    local function plural(n:number,one:string,few:string,many:string):string
        if n==1 or (language=="ru" and n%10==1 and n%100~=11) then return one end
        if language=="ru" and n%10>=2 and n%10<=4 and (n%100<12 or n%100>14) then return few end
        return many
    end
    local function dashboard(searching:boolean)
        local terms=ride.preview or ride
        local car=terms.vehicleStatus
        draw("home",12,61)
        draw(if searching then "search" else "off",198,80)
        local key=if not car or not car.model then "noCar" elseif car.modelId then "car"..car.modelId
            elseif car.source=="bike" then "moto" else "other"
        draw(key,47,172)
        if car and car.model then draw("badge_"..car.baseClass,46,211) end
        if terms.blocked then panel.center("closed",99,330)
        else draw("large_"..tier(terms),37,308) end
        if ride.rating then
            image("e04_star",297,308,21,22)
            panel.fit(decimal(string.format("%.2f",ride.rating),language),343,319,19,49)
        else
            panel.center("missing",332,319)
        end
        local day,now=ride.profile and ride.profile.state.day,ride.gameMinute
        if day and now and now>=day.start+1440 then day=nil end
        local count=if day then day.count else 0
        local pending=day and day.pending
        draw(if pending then "pending" elseif count==20 then "earned" else "day",48,378)
        draw(if pending then "verify" elseif count==20 then "done" else "remaining"..(20-count),48,421)
        progress(count,20,470,false)
        counter(count,20,498)
        if not now then draw("noClock",48,480)
        elseif day and now<day.start then draw("rewind",48,480)
        elseif not day then draw("start",48,480)
        else
            draw(if count==20 then "again" else "before",48,480)
            local cx=if count==20 then 150 elseif language=="ru" then 103 else 118
            draw("colon",cx-6,482)
            panel.timer(day.start%1440,cx,498,19,false)
        end
        -- Make room for a reason without hiding shift totals or the action.
        local compact=(ride.reason and not searching) or (ride.profile and ride.profile.error~=nil) or terms.blocked
        draw(if compact then "shiftSmall" else "shift",30,if compact then 524 else 539)
        if ride.reason and not searching then
            local name=if ride.reason=="cancelled" then "v2_cancelled" else "state_"..ride.reason
            image(name,86,579,238,70)
        elseif ride.profile and ride.profile.error then draw("save",30,596)
        elseif terms.blocked then
            panel.center(limitation((terms.reasons or {})[1] or "vehicle"),205,614)
        end
        local cy=if compact then 561 else 596
        local size=if compact then 22 else 29
        local amount=tostring(ride.count or 0)
        local length=math.min(43,numberWidth(amount,size))
        panel.fit(amount,225+length/2,cy,size,43)
        local scale=if compact then 0.8 else 1
        draw(plural(ride.count or 0,"order","few","orders"),232+length,cy-18*scale,scale)
        local income="$"..ride.income
        local font=if compact then 23 else 32
        panel.fit(income,45+math.min(141,numberWidth(income,font))/2,cy,font,141)
        draw(if searching then "offline" else "online",45,656)
    end
    local function career()
        local state=if ride.profile then ride.profile.state else {level="comfort",trips=0}
        local trips,level=state.trips,state.level
        local score=if ride.rating then string.format("%.2f",ride.rating) else nil
        draw("permit_"..level,47,163)
        local total=tostring(trips)
        panel.fit(total,43+math.min(156,numberWidth(total,32))/2,309,32,156)
        if score then
            image("e04_star",275,295,26,28)
            panel.fit(decimal(score,language),336,309,32,70)
        else
            panel.center("missing",339,309)
        end
        if level=="business" then
            draw("top",48,393)
        else
            local target=if level=="comfort" then 50 else 100
            local remaining=target-trips
            draw("goal"..target,48,388)
            counter(trips,target,444)
            progress(trips,target,470,true)
            if remaining>0 then
                local left=48
                if language=="ru" then
                    draw("more",left,490)
                    left+=46
                end
                local width=numberWidth(tostring(remaining),22)
                panel.fit(tostring(remaining),left+width/2,507,22,44)
                draw(plural(remaining,"tripOne","tripFew","tripMany"),left+width+6,490)
            else
                draw("experience",48,490)
            end
            -- Match Profile.level: compare the displayed hundredths, strictly above.
            local met=score~=nil and (tonumber(score) or 0)>(if target==50 then 3 else 3.5)
            draw((if met then "met" else "need")..target,48,531)
            if score then
                numberLabel(ui,x,y,k,decimal(score,language),339,546,20,false,language,nil,met)
            else
                panel.center("missing",339,546)
            end
        end
        if ride.resetFailed or (ride.profile and ride.profile.error) then
            draw("save",89,606,0.8)
        else
            draw("keep_"..level,96,596)
        end
    end
    local phase = ride.phase
    local page = ride.tab or phase
    if phase=="checking" and ride.receipt then page="receipt" end
    local prompt,base = "",380
    if page=="home" or page=="checking" then
        local searching = page=="checking"
        dashboard(searching)
        if searching then prompt,base = "v2_search",415 else prompt,base = "v2_home",660 end
    elseif page=="reset" then
        if not profileScreen(true) then return false end
        local state,choice=ride.profile.state,ride.resetPrompt
        rating(state.rating,325,377)
        panel.fit(tostring(state.trips),325,417,21,91)
        panel.center(state.level,304,457,0.9)
        fill(30,648,350,55,if choice.confirm then 0 else 1)
        panel.center("backText",205,675,1.22)
        fill(30,718,350,56,choice.seconds/3,true)
        if choice.confirm then
            ui.draw_rect(x+33*k,y+730*k,5*k,32*k,0.8,0.17,0.12,1,2*k)
        end
        panel.center("resetText",205,746,1.22)
        prompt,base = "v2_back",215
    elseif page=="profile" then
        if not profileScreen(false) then return false end
        career()
        if not image(if ride.sound then "v2_on" else "v2_off",324,689,50,30) then return false end
        prompt,base = "v2_profile",520
    elseif page=="income" then
        if not image("v2_income",0,0,410,838) then return false end
        local total="$"..ride.income
        local size=math.min(49,304/numberWidth(total,1))
        label(total,math.max(117,50+numberWidth(total,size)/2),221,size)
        label(tostring(ride.count),332,269,25)
        if #ride.history == 0 then
            if not image("v2_empty",30,395,350,95) then return false end
            prompt,base = "v2_back",215
        else
            local first = math.floor((ride.cursor-1)/3)*3+1
            local last=math.min(first+2,#ride.history)
            local cityPage=false
            for i=first,last do
                if ride.history[i].client then
                    cityPage=true
                    break
                end
            end
            for i=first,last do
                local row = ride.history[i]
                if cityPage then
                    local top=380+(i-first)*106
                    if i==ride.cursor then ui.draw_rect(x+25*k,y+(top-4)*k,360*k,104*k,1,0.83,0.04,1,23*k) end
                    panel.tile("history",29,top)
                    panel.passenger(row,34,4+top,0.9)
                    panel.fit("$"..row.amount,322,top+19,24,96)
                    if not image("r_ab",45,top+39,24,52) then return false end
                    place(row.from,78,top+37,230)
                    dropoff(row,78,top+63,230)
                else
                    local top=388+(i-first)*97
                    if i==ride.cursor then ui.draw_rect(x+25*k,y+(top-4)*k,360*k,94*k,1,0.83,0.04,1,23*k) end
                    if not image("r_row",29,top,352,86) then return false end
                    place(row.from,76,top+16,220)
                    dropoff(row,76,top+45,220)
                    label("$"..row.amount,333,top+43,26)
                end
            end
            prompt,base = "v2_income",565
        end
    elseif page=="receipt" or page=="record" then
        local receipt = if page=="record" then ride.history[ride.cursor] else ride.receipt
        if not image("r_bill",0,0,410,838) then return false end
        local paid=receipt.result=="bank" or receipt.result=="wallet"
        if paid then
            numberLabel(ui,x,y,k,"$"..receipt.amount,205,161,53,false,language,nil,true)
            panel.center(receipt.result,205,211,1.26)
            panel.fit("$"..receipt.base,320,264,24,108)
            panel.fit("$"..receipt.tip,320,303,23,108)
        else
            panel.center("unknownPay",205,177,1.08)
            panel.center("missing",320,264)
            panel.center("missing",320,303)
        end
        panel.center(tier(receipt),96,264,0.93)
        panel.distance(receipt.tripMeters,receipt.tripEstimate,210,264,19,100)
        panel.fit("$"..receipt.income,294,342,22,148)
        panel.factors(receipt,30,372)
        if receipt.fareType=="fallback" or receipt.fareType=="fixed" then
            panel.center(receipt.fareType,205,438)
        else
            panel.center("before",130,438)
            rating(receipt.ratingBefore,316,438)
        end
        if receipt.bonus then
            draw(if not receipt.urgent then "reward" elseif receipt.rushWon then "rewardWin" else "rewardLate",30,456)
        elseif receipt.earlyStop then
            if not tripSprite(ui,"partial",x+30*k,y+456*k,k,language) then return false end
        elseif receipt.urgent then
            panel.tile(if receipt.rushWon then "onTime" else "late",53,456)
        end
        panel.passenger(receipt,30,497)
        if receipt.stars then
            for i=1,receipt.stars do
                if not image("e04_star",374-28*i,501,26,28) then return false end
            end
        elseif not image("e04_unrated",266,501,107,28) then return false end
        if receipt.client and receipt.review and cityCells["review_"..receipt.review] then
            panel.tile("review_"..receipt.review,30,540)
        elseif receipt.why and not image("r_"..receipt.why,137,546,136,32) then return false end
        if not image("r_ab",39,602,26,56) then return false end
        place(receipt.from,73,600,290)
        dropoff(receipt,73,633,290)
        rating(receipt.rating,321,702)
        if paid and receipt.tariff and receipt.fareType then
            local row=if receipt.fareType=="curve" then 0 elseif receipt.fareType=="fallback" then 1
                elseif receipt.tariff=="economy" then 2 else 3
            ui.push_clip_rect(x+30*k,y+742*k,350*k,32*k)
            local ok=image("r_rates",30,742-row*32,350,128)
            ui.pop_clip_rect()
            if not ok then return false end
            if row<2 then
                panel.fit(decimal(string.format("%.1f",receipt.tariffFactor or 1),language),323,757,20,56)
            end
        end
        if page=="record" then
            prompt,base = "v2_back",215
        else
            prompt,base = "v2_again",610
        end
    elseif page=="offer" then
        prompt,base = "offer",510
        ui.draw_rect(x+12*k,y+61*k,386*k,739*k,1,1,1,1,0)
        draw("phoneOrder",12,61)
        offerCard(ui,ride,x+12*k,y+145*k,k*386/392,language,nil)
    elseif page=="cancel" then
        if not image("v2_search",0,0,410,838) then return false end
        if not image("state_cancel",30,462,350,104) then return false end
        prompt,base = "trip",210
    else
        local sheet = if page=="pickup" then "pickup" elseif page=="board" then "board" else "drive"
        if not image("r_"..sheet,0,0,410,838) then return false end
        place(ride.from,70,484,303)
        dropoff(ride,70,538,303)
        panel.passenger(ride,30,152)
        panel.tile(tier(ride),247,152)
        panel.rush(ride,128,396)
        if sheet=="drive" then
            local total=math.clamp(math.floor((if page=="exit" then ride.duration else ride.elapsed) or 0),0,5999)
            panel.timer(total,115,272,32,false)
            for _,dy in {-5,5} do
                ui.draw_rect(x+113*k,y+(270+dy)*k,4*k,4*k,0.11,0.11,0.12,1,2*k)
            end
        else
            panel.distance(ride.passengerDistance or ride.distance,false,115,271,28,155)
        end
        panel.distance(if ride.earlyStop then nil else ride.tripMeters,ride.tripEstimate,295,271,28,155)
        if (ride.demand or 1)>1 then
            draw("surge",27,326)
            draw("factor"..math.round(ride.demand*10),291,330)
        end
        local hint = UI.hint(ride)
        if hint and not zone(ui,ride,hint,x+28*k,y+683*k,k,language) then return false end
        prompt,base = "v2_trip",410
        if page=="exit" then
            ui.draw_rect(x+30*k,y+752*k,350*k,47*k,1,1,1,1,0)
            prompt,base = "trip",210
        elseif ride.confirm then
            ui.draw_rect(x+10*k,y+11*k,390*k,815*k,0,0,0,0.45,46*k)
            if not image("v2_confirm",28,368,354,112) then return false end
            prompt,base = "v2_confirm",420
        end
    end

    -- Keep prompts legible independently of the calibrated device size.
    local device = if pad == "dualshock" or pad == "dualsense" then "ps"
        elseif pad == "none" then "kb" else "xbox"
    local hint = if prompt:sub(1,3)=="v2_" then "v2_"..device.."_"..prompt:sub(4) else device.."_"..prompt
    local scale = math.min(math.max(h/1080,0.8),w*0.98/base,h/60)
    local pw,ph = base*scale,48*scale
    local px = math.clamp(x+205*k-pw/2,0,w-pw)
    local py = y+838*k+8*scale
    if py+ph > h then
        py = y-ph-8*scale
        if py < 0 then py = math.clamp(y+78*k,0,h-ph) end
    end
    return ui.draw_image(directory..hint..".png",px,py,pw,ph,1,1,1,1)
end

return UI
