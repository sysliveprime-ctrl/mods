--!strict
-- The bank's transactions as the game keeps them: finds the list the stock ATM
-- shows in the game's memory and reads it, with the names in the game's own
-- texts. Reads only. The places are those of game build 1.0.2.1; everything is
-- checked first, and without the list rows() gives nil. Call inside vise.on_tick.

local History = {}

-- From the start of the game's image
local HEAP = 0xABCE178 -- where the scripts' data starts
local LIST_TYPE = 0xABC4750 -- what the list's first field points at
local TEXTS = 0xAB44380 -- the game's text tables
-- From the start of the scripts' data
local USUAL = 0x470130 -- where the list was found
local HEAP_SIZE = 0x890000

local MOST = 100 -- transactions the game keeps
local RECORD = 40 -- bytes of each
local CHUNK = 4096
local PER_TICK = 6 -- chunks searched per tick: more makes the game stutter
local ATM_TEXT = 0x26361B31 -- "ATM", the title of the stock ATM's transactions

-- who, title: codes; icon: a picture's key; amount: below 0 when paid.
export type Row = { who: number, title: number, icon: string?, amount: number, balance: number, name: string? }

type Read = (at: number, size: number) -> buffer?
local function real_read(at: number, size: number): buffer?
    if at < 0x10000 or at > 0x7FFFFFFFFFFF then
        return nil
    end
    return (vise :: any).memory.read(at, size)
end
local function real_image(): number?
    local ok, base = pcall(vise.native.call, "VISE::_GAME_IMAGE_BASE" :: any, "->u64")
    return if ok and type(base) == "string" then tonumber(base) else nil
end
local read: Read = real_read
local image_of: () -> number? = real_image

local image: number? = nil
local list: number? = nil -- the list's address, once found
local searching: number? = nil -- how far into the scripts' data
local names: { [number]: string } = {} -- "" when the game has no such text
local tables: { number }? = nil

local function u32(at: number): number
    local b = read(at, 4)
    return if b then buffer.readu32(b, 0) else 0
end
local function number64(b: buffer, at: number): number
    return buffer.readu32(b, at) + buffer.readu32(b, at + 4) * 0x100000000
end
local function u64(at: number): number
    local b = read(at, 8)
    return if b then number64(b, 0) else 0
end

-- Finding the list --------------------------------------------------------------

local function is_list(at: number): boolean
    local b = read(at, RECORD)
    return b ~= nil and image ~= nil and number64(b, 0) == image + LIST_TYPE and buffer.readu32(b, 0x0C) == MOST
        and buffer.readu32(b, 0x08) <= MOST and buffer.readu32(b, 0x10) == RECORD
end

-- Starts looking, when the list is not known or has moved.
function History.wake()
    image = image or image_of()
    if image == nil or (list ~= nil and is_list(list)) then
        return
    end
    list = nil
    if searching == nil then
        local usual = u64(image + HEAP) + USUAL
        if is_list(usual) then
            list = usual
            vise.log("ATM: the game's transactions found")
        else
            searching = 0
        end
    end
end

-- Every tick: a part of the search, while there is one.
function History.tick()
    if searching == nil or image == nil then
        return
    end
    local heap = u64(image + HEAP)
    local wanted = string.pack("<I4I4", (image + LIST_TYPE) % 0x100000000, (image + LIST_TYPE) // 0x100000000)
    for _ = 1, PER_TICK do
        local from = searching :: number
        if heap == 0 or from >= HEAP_SIZE then
            searching = nil
            vise.log("ATM: the game's transactions were not found")
            return
        end
        local b = read(heap + from, CHUNK)
        local text = if b then buffer.tostring(b) else ""
        local found = string.find(text, wanted, 1, true)
        while found ~= nil do
            if is_list(heap + from + found - 1) then
                list, searching = heap + from + found - 1, nil
                vise.log(string.format("ATM: the game's transactions found at %X", from + found - 1))
                return
            end
            found = string.find(text, wanted, found + 1, true)
        end
        searching = from + CHUNK
    end
end

-- Texts ---------------------------------------------------------------------------

-- The game's text tables, the last loaded first, as the game asks them.
local function text_tables(): { number }
    local result: { number } = {}
    if image == nil then
        return result
    end
    local pool = read(image + TEXTS, 0x140)
    if pool == nil then
        return result
    end
    local first, records, size = buffer.readu32(pool, 0x08), number64(pool, 0x38), buffer.readu32(pool, 0x40)
    local groups, count, order = number64(pool, 0x100), buffer.readu32(pool, 0x11C), number64(pool, 0x120)
    if count > 200 or size == 0 or size > 0x1000 then
        return result
    end
    for i = count - 1, 0, -1 do
        local group = u64(groups + 8 * u32(order + 8 * i + 4))
        local many, items = u32(group + 4), u64(group + 8)
        for j = math.min(many, 64) - 1, 0, -1 do
            local index = bit32.band(u32(items + 8 * j + 4) - first, 0x3FFFFF)
            local record = u64(records + index * size)
            local at = if record ~= 0 then u64(record) else 0
            if at ~= 0 then
                table.insert(result, at)
            end
        end
    end
    return result
end

-- One table: groups of 16 marks (7 bits of the code) and 16 pairs of code and entry.
local function text_in(at: number, code: number): string?
    local head = read(at, 16)
    if head == nil then
        return nil
    end
    local groups, data = buffer.readu32(head, 0), number64(head, 8)
    if groups == 0 or bit32.band(groups, groups - 1) ~= 0 then
        return nil
    end
    local mark, group = bit32.band(code, 0x7F), bit32.band(bit32.rshift(code, 7), groups - 1)
    for _ = 1, 8 do
        local b = read(data + group * 0x110, 0x110)
        if b == nil then
            return nil
        end
        local free = false
        for i = 0, 15 do
            local m = buffer.readu8(b, i)
            if m == mark and buffer.readu32(b, 0x10 + i * 16) == code then
                local entry = number64(b, 0x18 + i * 16)
                local text = u64(entry + 8)
                return if text > 0xFFFF then (vise :: any).memory.read_string(text) else nil
            end
            free = free or m >= 0x80
        end
        if free then
            return nil
        end
        group = bit32.band(group + 1, groups - 1)
    end
    return nil
end

function History.text(code: number): string?
    if code == 0 then
        return nil
    end
    local known = names[code]
    if known == nil then
        tables = tables or text_tables()
        known = ""
        for i, at in tables :: { number } do
            local text = text_in(at, code)
            if text ~= nil and text ~= "" then
                known = text
                if i > 1 then -- the others are most likely there too
                    table.insert(tables :: { number }, 1, table.remove(tables :: { number }, i) :: number)
                end
                break
            end
        end
        names[code] = known
    end
    return if known ~= "" then known else nil
end

-- Rows ----------------------------------------------------------------------------

-- The transactions, newest first; nil when the list is not known.
function History.rows(): { Row }?
    if list == nil or not is_list(list) then
        return nil
    end
    local count = u32(list + 8)
    if count == 0 then
        return {}
    end
    local b = read(list + RECORD, count * RECORD)
    if b == nil then
        return nil
    end
    local rows: { Row } = {}
    for i = count - 1, 0, -1 do
        local at = i * RECORD
        local low, high = buffer.readu32(b, at + 24), buffer.readu32(b, at + 28)
        table.insert(rows, {
            who = buffer.readu32(b, at + 8),
            title = buffer.readu32(b, at + 16),
            icon = if low == 0 and high == 0 then nil else string.format("0x%08X%08X", high, low),
            amount = buffer.readi32(b, at + 32),
            balance = buffer.readi32(b, at + 36),
        })
    end
    return rows
end

-- Our own transactions have no name in the game's list, the stock ATM's have the
-- player's: give ours the same. own: newest first.
function History.claim(rows: { Row }, own: { { kind: string, amount: number } })
    local me = 0
    for _, row in rows do
        if row.title == ATM_TEXT and row.who ~= 0 then
            me = row.who
            break
        end
    end
    local from = 1
    for _, entry in own do
        local amount = if entry.kind == "deposit" then entry.amount else -entry.amount
        for i = from, #rows do
            local row = rows[i]
            if row.who == 0 and row.title == 0 and row.amount == amount then
                row.who, row.title = me, ATM_TEXT
                from = i + 1
                break
            end
        end
    end
end

-- Forgets the texts and their tables: the game may have loaded others.
function History.forget()
    table.clear(names)
    tables = nil
end

function History.test(fake: Read?, base: number?)
    read = fake or real_read
    image_of = if fake then function(): number? return base end else real_image
    image, list, searching = nil, nil, nil
    History.forget()
end

return History
