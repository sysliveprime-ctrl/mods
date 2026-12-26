-- Read-only phone pagination diagnostics. Remove this script to stop logging.
local phone = vise.gameui.phone
local elapsed = 0
local last = ""
vise.on_tick(function(dt)
    elapsed += dt
    if elapsed < 1 then return end
    elapsed = 0
    if not phone or not phone.is_open() then
        last = ""
        return
    end
    local ok, status, reason = pcall(phone.home_status)
    local line
    if not ok or type(status) ~= "table" then
        line = "status unavailable: " .. tostring(ok and reason or status)
    else
        local parts = {}
        local good, rows = pcall(phone.home_apps)
        if good and type(rows) == "table" then
            for _, row in rows do
                table.insert(parts, tostring(row.slot) .. "=" .. tostring(row.display_name or row.label_hash))
            end
        end
        line = "page=" .. tostring(status.page_index) .. "/" .. tostring(status.page_count)
            .. " free=" .. tostring(status.free_slots) .. " mode=" .. tostring(status.overflow_mode)
            .. " slots=[" .. table.concat(parts, ", ") .. "]"
    end
    if line ~= last then
        vise.log("[phone-paging-diag] " .. line)
        last = line
    end
end)
