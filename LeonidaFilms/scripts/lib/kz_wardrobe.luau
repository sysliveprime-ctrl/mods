--!strict
-- What everybody wears to the Neon Palm Awards (Leonida Films, by kziox). A person's face, hair and body stay their own; only the
-- clothes come from another outfit of the game. Each entry: the model and outfit the clothes belong to, and its pieces.
local W: { [string]: { model: string, outfit: number, items: { string } } } = {
    ["Valentina Ray"] = { model = "0x2F494440329FBCE4", outfit = 0x895CD1E1, items = { "0x44E21C901DD8D0E3", "0x2C5AD21B932B8C0A", "0x44E21C905BC92251", "0x44E21C900803C704", "0x44E21C90199F1C70", "0x44E21C9033791184" } },
    ["Jade Rivers"] = { model = "0x46F6AEB31BF1C3B7", outfit = 0x4D85D5C8, items = { "0x44E21C90D032BE9B", "0x44E21C90DCC34788", "0x07B2E66B883A2724", "0x44E21C90F3EC4BEA", "0x44E21C90C87F27CD", "0x44E21C9035B8B8B9" } },
    ["Coco Bell"] = { model = "0x14025792E77E3CF0", outfit = 0x3F4D392B, items = { "0x44E21C906019A3D6", "0x44E21C9017FEEBAD", "0x44E21C9042F96292", "0xFA6FCBE5A68AC3FB", "0x44E21C909E71D9B2", "0x44E21C900FFB8884", "0x44E21C90D388E48C", "0x44E21C90C87F27CD" } },
    ["Mia Santos"] = { model = "0x14025792E77E3CF0", outfit = 0xDC7E739B, items = { "0x44E21C9057800180", "0x44E21C907665C707", "0x44E21C90A68AC3FB", "0x44E21C90580E3A28", "0x44E21C90AE9C08A9" } },
    ["Axel Stone"] = { model = "0x37E46824DE0001A9", outfit = 0x5B4BF3B0, items = { "0x88B2D58C5F48C201", "0x0CA9532A7B9725A0", "0x44E21C90A247CB55", "0x668EB5C3FED108BC" } },
    ["Rafael Dean"] = { model = "0x37E46824DE0001A9", outfit = 0x0340C39B, items = { "0x88B2D58C359577FD", "0x0CA9532A6D7C0CD7", "0x668EB5C3318EB32A", "0x44E21C90181537D9", "0x44E21C908EB5AC02", "0x44E21C9097F15DD9", "0x44E21C90BD0A05DB" } },
    ["Chase Monroe"] = { model = "0x37E46824DE0001A9", outfit = 0xE7640CAA, items = { "0x88B2D58C411D7D97", "0x0CA9532A5BB0B35F", "0x44E21C90F7780C59", "0x44E21C90482058FF", "0x44E21C906497372E", "0x44E21C903A53446A", "0x668EB5C3D5C40C05", "0x44E21C90B0CEBDFE" } },
    ["Scarlett Vega"] = { model = "0x2F494440329FBCE4", outfit = 0xDC7E739B, items = { "0x43D6A65C932B8C0A", "0x13627DC6883A2724", "0x44E21C90580E3A28", "0x44E21C9060C58E74", "0x44E21C90C87F27CD" } },
    ["Roxy Lane"] = { model = "0x2F494440329FBCE4", outfit = 0x4A2A516D, items = { "0x0CA9532A405A7402", "0x44E21C9000E3C83C", "0x44E21C9043640DA3", "0x44E21C903C1DBD9B", "0x44E21C9088D358FE", "0x44E21C90BBE19A72", "0x44E21C9053125A68" } },
    ["Marco Steel"] = { model = "0x37E46824DE0001A9", outfit = 0x0CFED7DF, items = { "0x88B2D58C83CD8B0A", "0x44E21C90064BB9EB", "0x44E21C90FED108BC", "0x44E21C908EB5AC02", "0x44E21C903C0CBB33", "0x44E21C90BD0A05DB" } },
    ["Jax Rivera"] = { model = "0x5E71AA00C46D8770", outfit = 0x13B56228, items = { "0x88B2D58CDF93C60E", "0x44E21C9026CA593D", "0x44E21C900FAEF77B", "0x1E2F08347D79023F", "0x44E21C900DB3D75E", "0x44E21C900626680F" } },
    ["Luca Moretti"] = { model = "0x37E46824DE0001A9", outfit = 0xD19CE11C, items = { "0x88B2D58C0F5177CC", "0x0CA9532ACB0929EC", "0x668EB5C31D504966", "0x44E21C90EA48912F", "0x44E21C900626680F", "0x44E21C90EEB142E0", "0x44E21C905AA59E75" } },
    ["Naomi Blaze"] = { model = "0x2F494440329FBCE4", outfit = 0xE7640CAA, items = { "0x44E21C90BD501BC6", "0x44E21C9039E51DD2", "0x8509A8C1932B8C0A", "0x44E21C909BDCE820", "0x07B2E66B883A2724", "0x44E21C90997C3319" } },
    ["Selena Cruz"] = { model = "0x42F8BE656D5B90EA", outfit = 0x4A2A516D, items = { "0x44E21C90E17F7111", "0xEBFD59B50ACF836B", "0x44E21C901C2C1B67", "0xC0F27B48932B8C0A", "0x44E21C9090281BD7", "0x44E21C903C1DBD9B", "0x44E21C90510F7F8B", "0x44E21C9042E1C9F0" } },
    ["Bianca Rossi"] = { model = "0x14025792E77E3CF0", outfit = 0xE7640CAA, items = { "0x44E21C909615927F", "0x44E21C9007757EEA", "0x44E21C90E2FC1155", "0x44E21C90580E3A28", "0x44E21C9020350EF5" } },
    ["Mei Tanaka"] = { model = "0x2F494440329FBCE4", outfit = 0xAA168298, items = { "0x0CA9532AF16ABF73", "0x44E21C90944E3F71", "0xBACB9444932B8C0A", "0x6FA34840C6410AD8", "0x44E21C909E11D7C6", "0x44E21C9016430753", "0x44E21C904E8E0EE3" } },
    ["Vince Romano"] = { model = "0x37E46824DE0001A9", outfit = 0xDC7E739B, items = { "0x44E21C90DEF80A10", "0x668EB5C38C104169", "0xDD6CF7CCD8B971BF", "0xA5366F0EB54C9CC9", "0x44E21C905277E736", "0x44E21C90F7780C59" } },
    ["Tyrell Banks"] = { model = "0x5E71AA00C46D8770", outfit = 0xA47605D3, items = { "0x88B2D58C961B2FA5", "0x0CA9532A209B5747", "0x44E21C9053C1F3C6", "0x44E21C9085CEACDF", "0x44E21C90102643F3", "0x44E21C90FE65ABC4", "0x44E21C90017C1D2B" } },
    ["Finn Archer"] = { model = "0x5E71AA00C46D8770", outfit = 0xA09B6FA2, items = { "0x44E21C9026CA593D", "0x44E21C90841F6DEA", "0x44E21C90DC0BD592", "0x44E21C90102643F3", "0x44E21C90335E3B66", "0x88B2D58C9413A3B7", "0x44E21C907A1416C5" } },
    ["Diego Fuentes"] = { model = "0x37E46824DE0001A9", outfit = 0x67FB0A96, items = { "0x88B2D58C83CD8B0A", "0x44E21C909C9D4D19", "0x44E21C9008444F3E", "0x668EB5C347EC1CD2", "0x44E21C90181537D9" } },
    ["Dante Knox"] = { model = "0x37E46824DE0001A9", outfit = 0xBB5D2525, items = { "0x88B2D58CA073E26A", "0x0CA9532A8367A5AD", "0x44E21C904F0EFB9A", "0x1E2F0834B4B87F9D", "0x44E21C903FF3F00B", "0x44E21C90D2C83844", "0x44E21C90AC2B4A2C" } },
    ["Sienna Cross"] = { model = "0x2F494440329FBCE4", outfit = 0x6709FC7C, items = { "0x44E21C90569E4E2D", "0x44E21C90FAFF22FE", "0x521542D9932B8C0A", "0x6FA3484034B5AF43", "0xF4FA40F6883A2724", "0x44E21C90DCC34788", "0x44E21C90D6474275", "0x44E21C904EC83ECF" } },
    ["Jason"] = { model = "0x37E46824DE0001A9", outfit = 0xE7640CAA, items = { "0x88B2D58C411D7D97", "0x0CA9532A5BB0B35F", "0x44E21C90F7780C59", "0x44E21C90482058FF", "0x44E21C906497372E", "0x44E21C903A53446A", "0x668EB5C3D5C40C05", "0x44E21C90B0CEBDFE" } },
    ["Lucia"] = { model = "0x2F494440329FBCE4", outfit = 0xA47605D3, items = { "0x44E21C9004BFE86A", "0x44E21C90580E3A28", "0x77FCE95E932B8C0A", "0x44E21C90EA186CC1", "0x44E21C90199F1C70", "0x44E21C901BE95889", "0x44E21C90654C5A8D" } },
}

local M = {}
M.WEAR = W
local NONE = string.rep("\0", 16)
type Job = { ped: string, wear: any, req: string?, coll: number?, look: string?, t: number, step: number, keep: boolean }

function M.new(call: any, log: (string) -> ())
    local S = {} :: any
    local waiting: { Job }, busy: { Job } = {}, {}
    local held_req: { [string]: string }, held_coll: { number } = {}, {} -- kept until everybody has gone home
    local mine: any = nil -- your own clothes, to give back
    S.done, S.failed = 0, 0
    -- a collection's pieces; 0: the clothes alone, 1: with the body
    local function pieces(c: number, flag: number): { string }
        local out = buffer.create(64)
        local ok, r = call("MISC::_GET_ELEMENTS_OF_OUTFIT", "i32,buf,i32->b", c, out, flag)
        if not ok or r ~= true then return {} end
        local at = buffer.readu32(out, 4) * 4294967296 + buffer.readu32(out, 0)
        if at < 0x10000 then return {} end
        local mem = (vise :: any).memory
        local head = mem.read(at, 0x28)
        if head == nil then return {} end
        local n = buffer.readu32(head, 8)
        if n == 0 or n > 200 then return {} end
        local b = mem.read(at + 0x28, n * 8)
        if b == nil then return {} end
        local l = {}
        for i = 0, n - 1 do l[i + 1] = string.format("0x%08X%08X", buffer.readu32(b, i * 8 + 4), buffer.readu32(b, i * 8)) end
        return l
    end
    local function collection(): number?
        local ok, c = call("MISC::_REQUEST_OUTFIT_COLLECTION", "->i32")
        if not ok or type(c) ~= "number" or c == -1 then return nil end
        return c
    end
    local function drop(c: number?) if c ~= nil then call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c) end end
    function S.dress(ped: string, name: string, yours: boolean?)
        if W[name] ~= nil and (vise :: any).memory ~= nil then table.insert(waiting, { ped = ped, wear = W[name], t = 0, step = 0, keep = yours == true }) end
    end
    function S.idle(): boolean return #waiting == 0 and #busy == 0 end
    local function step(j: Job, dt: number): boolean? -- true: done, false: can't
        j.t += dt
        if j.t > 8 or not vise.native.handle_valid(j.ped) then return false end
        if j.step == 0 then
            local key = j.wear.model .. j.wear.outfit
            if held_req[key] == nil then
                local ok, req = call("VISE::_REQUEST_MODEL_OUTFIT", "u64,u32->h", j.wear.model, j.wear.outfit)
                if not ok or type(req) ~= "string" or req == NONE then return false end
                held_req[key] = req
            end
            j.req, j.step = held_req[key], 1
        elseif j.step == 1 then
            local ok, r = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", j.req)
            if not (ok and r == true) then return nil end
            local own = collection()
            if own == nil then return nil end
            call("MISC::_COPY_PED_OUTFIT_TO_COLLECTION", "h,i32->b", j.ped, own)
            local clothes: { [string]: boolean } = {}
            for _, p in pieces(own, 0) do clothes[p] = true end
            local body = {}
            for _, p in pieces(own, 1) do if not clothes[p] then table.insert(body, p) end end
            if j.keep and mine == nil then
                mine = { ped = j.ped, coll = own }
                pcall(vise.native.call, "VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", own)
            else drop(own) end
            if #body < 6 then return false end -- without a body there'd be only clothes
            local c = collection()
            if c == nil then return false end
            for _, p in body do call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, p) end
            local took = 0
            for _, p in j.wear.items do local oki, ri = call("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "i32,u64->b", c, p) if oki and ri == true then took += 1 end end
            if took < math.min(3, #j.wear.items) then drop(c) return false end
            local okl, taken = call("VISE::_LOAD_OUTFIT_COLLECTION", "i32->b", c)
            if not okl or taken ~= true then drop(c) return false end
            j.coll, j.step = c, 2
        else
            if j.look == nil then
                local ok, look = call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", j.coll)
                if not ok or type(look) ~= "string" or look == NONE then return nil end
                j.look = look
            end
            local ok, r = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", j.look)
            if not (ok and r == true) then return nil end
            if j.keep and mine ~= nil and mine.look == nil then -- first make sure your own clothes are ready to come back
                local okm, look = call("MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "i32->h", mine.coll)
                if not okm or type(look) ~= "string" or look == NONE then return nil end
                mine.look = look
            end
            if j.keep and mine ~= nil then
                local okm, rm = call("MISC::_HAS_OUTFIT_REQUEST_LOADED", "h->b", mine.look)
                if not (okm and rm == true) then return nil end
                mine.changed = true
            end
            call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", j.ped, j.look, false)
            table.insert(held_coll, j.coll :: number)
            return true
        end
        return nil
    end
    function S.tick(dt: number)
        while #busy < 3 and #waiting > 0 do table.insert(busy, table.remove(waiting, 1) :: Job) end
        for i = #busy, 1, -1 do
            local r = step(busy[i], dt)
            if r ~= nil then
                if r then S.done += 1 else S.failed += 1 drop(if busy[i].step == 2 then busy[i].coll else nil) end
                table.remove(busy, i)
                if #busy == 0 and #waiting == 0 then log(string.format("гардероб: %d одеты, %d остаются как есть", S.done, S.failed)) end
            end
        end
    end
    -- you change back at once; what was borrowed is let go a moment later (M.late)
    function S.home()
        table.clear(waiting) table.clear(busy)
        if mine ~= nil then
            if mine.changed and vise.native.handle_valid(mine.ped) then call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,h,b->b", mine.ped, mine.look, false) end
            table.insert(held_coll, mine.coll)
            mine = nil
        end
        table.insert(M.left, { t = 0, call = call, reqs = held_req, colls = held_coll })
        held_req, held_coll = {}, {}
    end
    return S
end

M.left = {} :: { any }
function M.late(dt: number)
    for i = #M.left, 1, -1 do
        local l = M.left[i]
        l.t += dt
        if l.t > 6 then
            for _, c in l.colls do l.call("MISC::_RELEASE_OUTFIT_COLLECTION", "i32->", c) end
            for _, r in l.reqs do l.call("MISC::_RELEASE_OUTFIT_REQUEST", "h->", r) end
            table.remove(M.left, i)
        end
    end
end
return M
