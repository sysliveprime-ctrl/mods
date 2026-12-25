-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Versioned, single-writer persistence helpers for Realistic Diving.
local S = { KEY = "dive_computer_stats", VERSION = 2, MAX_BYTES = 1048576, blocked = false }
local function integer(n, minimum)
    return type(n) == "number" and n == n and n >= minimum and n < 9007199254740991 and n % 1 == 0
end
local function valid_global(g)
    if type(g) ~= "table" or not integer(g.dive_count, 0) then return false end
    for _, k in ipairs({ "max_depth_m", "longest_dive_s", "max_distance_m", "total_underwater_s", "total_distance_m" }) do
        local n = g[k]
        if type(n) ~= "number" or n ~= n or n < 0 or n >= 1000000000000 then return false end
    end
    return true
end
function S.copy(t)
    local r = {}
    if type(t) == "table" then for k, v in pairs(t) do r[k] = v end end
    return r
end
function S.open()
    local ok, saved = pcall(vise.storage.get, S.KEY)
    if not ok then return nil, nil, "lecture du stockage impossible" end
    if type(saved) == "table" and saved.reset_pending then
        return nil, nil, "reinitialisation incomplete; recharger le script"
    end
    if saved == nil then
        return { version = 2, global = { max_depth_m = 0, longest_dive_s = 0, max_distance_m = 0,
            total_underwater_s = 0, total_distance_m = 0, dive_count = 0 }, last_dive = {}, active_dive = false, active_log = false,
            history = {}, next_id = 1, revision = 0 }, nil
    end
    if type(saved) ~= "table" or (saved.version ~= 1 and saved.version ~= 2) or not valid_global(saved.global) then
        return nil, nil, "format de stockage inconnu"
    end
    if saved.version == 1 then
        local count = saved.global.dive_count
        if not integer(count, 0) then return nil, nil, "compteur historique invalide" end
        return { version = 2, global = saved.global, last_dive = saved.last_dive or {},
            active_dive = false, active_log = false, legacy_active = saved.active_dive or false,
            history = {}, next_id = count + 1, revision = 0 }, saved, nil
    end
    if type(saved.history) ~= "table" or not integer(saved.next_id, 1) or not integer(saved.revision, 0)
        or not integer(saved.global.dive_count, 0) then return nil, nil, "historique invalide" end
    local ids, maximum = {}, 0
    local record_count = 0
    for k in pairs(saved.history) do
        if not integer(k, 1) or k > #saved.history then return nil, nil, "liste historique invalide" end
        record_count += 1
    end
    if record_count ~= #saved.history then return nil, nil, "liste historique incomplete" end
    for _, r in ipairs(saved.history) do
        if type(r) ~= "table" or not integer(r[1], 1) or ids[r[1]]
            or (r[4] ~= false and not integer(r[4], 0)) or not integer(r[5], 0)
            or (r[6] ~= false and not integer(r[6], 0)) then
            return nil, nil, "fiche invalide"
        end
        ids[r[1]], maximum = true, math.max(maximum, r[1])
    end
    if saved.active_log and (type(saved.active_log) ~= "table" or type(saved.active_dive) ~= "table"
        or saved.active_log.id ~= saved.next_id or type(saved.active_dive.underwater_s) ~= "number"
        or saved.active_dive.underwater_s < 0 or type(saved.active_dive.max_depth_m) ~= "number"
        or type(saved.active_dive.distance_m) ~= "number") then
        return nil, nil, "immersion en cours invalide"
    end
    if saved.next_id <= maximum or saved.next_id <= saved.global.dive_count then
        return nil, nil, "prochain identifiant invalide"
    end
    return saved, saved, nil
end
-- Estimate JSON size for warnings only. The host serializer is authoritative.
local function size(v)
    if type(v) == "string" then
        local _, escapes = v:gsub('[%c"\\]', '')
        return #v + 2 + escapes * 5
    elseif type(v) == "number" then return #tostring(v)
    elseif type(v) == "boolean" then return v and 4 or 5
    elseif type(v) ~= "table" then return 4 end
    local n, count, array = 2, 0, true
    for k in pairs(v) do
        count += 1
        if not integer(k, 1) or k > #v then array = false end
    end
    for k, value in pairs(v) do
        n += size(value) + 1
        if not array then n += size(tostring(k)) + 1 end
    end
    return n
end
function S.estimate(root) return size({ [S.KEY] = root }) end
function S.write(root, changes, operation, verify)
    if S.blocked then return nil, "ecritures suspendues; recharger le script" end
    local read_ok, actual = pcall(vise.storage.get, S.KEY)
    local matches = read_ok and ((actual == nil and root.revision == 0)
        or (type(actual) == "table" and not actual.reset_pending and
            ((actual.version == 1 and operation == "migrate-v2")
            or (actual.revision == root.revision and (actual.reset_epoch or 0) == (root.reset_epoch or 0)))))
    if not matches then
        S.blocked = true
        return nil, "stockage modifie ou reinitialisation en cours; recharger le script"
    end
    local next_root = S.copy(root)
    for k, v in pairs(changes) do next_root[k] = v end
    next_root.version, next_root.revision, next_root.operation = 2, root.revision + 1, operation
    local estimate = S.estimate(next_root)
    if estimate > S.MAX_BYTES then return nil, "capacite maximale atteinte" end
    local ok, saved = pcall(vise.storage.set, S.KEY, next_root)
    if not ok or saved ~= true then
        local read_ok, actual = pcall(vise.storage.get, S.KEY)
        if read_ok and type(actual) == "table" and actual.revision == next_root.revision
            and actual.operation == operation then return next_root, nil, estimate end
        if not read_ok or (actual == nil and root.revision > 0)
            or (type(actual) == "table" and actual.revision ~= root.revision and actual.version ~= 1) then
            S.blocked = true
        end
        return nil, "ecriture refusee ou incertaine"
    end
    if verify then
        local read_ok, actual = pcall(vise.storage.get, S.KEY)
        if not read_ok or type(actual) ~= "table" or actual.revision ~= next_root.revision
            or actual.operation ~= operation then
            S.blocked = true
            return nil, "verification impossible; recharger le script"
        end
    end
    return next_root, nil, estimate
end
function S.xyz(x, y, z)
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then return false end
    return { math.round(x * 100), math.round(y * 100), math.round(z * 100) }
end
function S.encode(id, profile, meta)
    return { id, meta.character or false, meta.started or false, meta.depth_seen and math.round(profile.max_depth_m * 10) or false,
        math.round(profile.underwater_s * 1000), meta.distance_seen and math.round(profile.distance_m * 100) or false,
        meta.required or false, meta.credited or false, meta.done or false, meta.stops or false,
        meta.incidents or false, false, meta.start_xyz or false, meta.deep_xyz or false,
        meta.end_xyz or false, false, false }
end
function S.view(r)
    local name = type(r[16]) == "string" and r[16] or ("Plongée N° " .. string.format("%03d", r[1]))
    local duration = type(r[5]) == "number" and r[5] / 1000 or nil
    local distance = type(r[6]) == "number" and r[6] / 100 or nil
    local date = nil
    if type(r[3]) == "number" then
        local ok, text = pcall(vise.time.date, "%d.%m.%Y %H:%M", r[3])
        if ok and type(text) == "string" then date = text end
    end
    return { id = r[1], name = name, date = date, character = r[2], depth = type(r[4]) == "number" and r[4]/10 or nil,
        duration = duration, distance = distance, speed = duration and duration > 0 and distance and distance/duration or nil,
        required = r[7], credited = r[8], done = r[9], stops = r[10], incidents = r[11],
        favorite = r[12] == true, start_xyz = r[13], deep_xyz = r[14], end_xyz = r[15], notes = r[17] }
end
-- Preferences share this script's KV store, with an independent key and schema.
-- Never replace the history root or clear the shared store.
S.PREFERENCES_KEY = "dive_user_preferences"
local preferences_blocked = false

local function read_preferences()
    local ok, value = pcall(vise.storage.get, S.PREFERENCES_KEY)
    if not ok then return nil, false end
    return value, true
end

function S.preferences_write(schema, current, candidate)
    if S.blocked or preferences_blocked then return nil, "ecritures de preferences suspendues; recharger le script" end
    local valid, why = schema.validate(candidate)
    if not valid then return nil, why end
    if current ~= nil and not schema.validate(current) then return nil, "preferences actuelles invalides" end
    local actual, read_ok = read_preferences()
    if not read_ok then return nil, "lecture des preferences impossible" end
    if (current == nil and actual ~= nil) or (current ~= nil and not schema.equal(actual, current)) then
        return nil, "preferences modifiees ailleurs; recharger le script"
    end
    local next_value = schema.copy(candidate)
    next_value.revision = if current then current.revision + 1 else 1
    valid, why = schema.validate(next_value)
    if not valid then return nil, why end
    local called, saved = pcall(vise.storage.set, S.PREFERENCES_KEY, next_value)
    local check, verified = read_preferences()
    if verified and schema.equal(check, next_value) then return next_value end
    local unchanged = verified and ((current == nil and check == nil) or schema.equal(check, current))
    if not (unchanged and (not called or saved ~= true)) then
        -- An uncertain write must not be followed by another write in this session.
        preferences_blocked = true
        return nil, "verification des preferences impossible; recharger le script"
    end
    return nil, "ecriture des preferences refusee"
end

function S.preferences_open(schema)
    local value, ok = read_preferences()
    if not ok then return nil, "lecture des preferences impossible" end
    if value == nil then return S.preferences_write(schema, nil, schema.defaults()) end
    if type(value) ~= "table" then return nil, "preferences invalides" end
    if value.version ~= schema.VERSION then
        if S.blocked or preferences_blocked then return nil, "migration suspendue" end
        local migrated = schema.migrate(value)
        if not migrated then return nil, "version des preferences inconnue" end
        local latest, read_ok = read_preferences()
        local normalized = if read_ok then schema.migrate(latest) else nil
        if not normalized or not schema.equal(migrated, normalized) then
            return nil, "preferences modifiees pendant la migration"
        end
        migrated.revision += 1
        if not schema.validate(migrated) then return nil, "revision invalide" end
        pcall(vise.storage.set, S.PREFERENCES_KEY, migrated)
        local check, verified = read_preferences()
        if verified and schema.equal(check, migrated) then return migrated end
        preferences_blocked = true
        return nil, "migration non verifiee; recharger le script"
    end
    local valid, why = schema.validate(value)
    if not valid then return nil, why end
    return schema.copy(value)
end

function S.preferences_reset(schema, current, confirmed)
    if confirmed ~= true then return nil, "confirmation requise" end
    return S.preferences_write(schema, current, schema.defaults())
end

-- The history key is the durable transaction journal. Once the empty pending
-- root is written, recovery always rolls forward. Old personal data is never
-- copied into the journal.
local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
-- Checkpoints are small, independent values. VISE may still serialize the
-- shared backing file on each set; avoid traversing the history in Luau.
S.CHECKPOINT_KEY = "dive_active_checkpoint"
local function checkpoint_valid(c)
    return type(c) == "table" and c.version == 1 and integer(c.epoch, 0)
        and integer(c.token, 1) and type(c.meta) == "table"
        and integer(c.meta.id, 1) and c.meta.checkpoint_token == c.token
        and type(c.profile) == "table"
        and type(c.profile.underwater_s) == "number" and c.profile.underwater_s >= 0
        and c.profile.underwater_s < 1000000000000
        and type(c.profile.max_depth_m) == "number" and c.profile.max_depth_m >= 0
        and c.profile.max_depth_m < 1000000000000
        and type(c.profile.distance_m) == "number" and c.profile.distance_m >= 0
        and c.profile.distance_m < 1000000000000
end
function S.checkpoint_read(root)
    local ok, c = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    if not ok then return nil, "lecture du point de recuperation impossible" end
    if c == nil then return nil end
    if not checkpoint_valid(c) then return nil, "point de recuperation invalide" end
    if c.epoch ~= (root.reset_epoch or 0) or c.meta.id ~= root.next_id
        or c.token == root.checkpoint_closed then return nil end
    return c
end
function S.checkpoint_write(root, profile, meta)
    if S.blocked then return false, "ecritures suspendues" end
    local next_value = {version=1, epoch=root.reset_epoch or 0,
        token=meta.checkpoint_token, profile=profile, meta=meta}
    if not checkpoint_valid(next_value) or meta.id ~= root.next_id then
        return false, "point de recuperation invalide"
    end
    local ok, actual = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    if not ok then return false, "lecture du point de recuperation impossible" end
    if actual ~= nil then
        if not checkpoint_valid(actual) then return false, "point de recuperation invalide" end
        if same(actual, next_value) then return true end
        if actual.epoch > next_value.epoch or
            (actual.epoch == next_value.epoch and actual.meta.id == meta.id
                and actual.token ~= next_value.token and actual.token ~= root.checkpoint_closed) then
            return false, "point de recuperation modifie"
        end
    end
    pcall(vise.storage.set, S.CHECKPOINT_KEY, next_value)
    local read_ok, check = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    if read_ok and same(check, next_value) then return true end
    return false, "ecriture du point de recuperation non verifiee"
end
function S.checkpoint_clear(root)
    local ok, c = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    if not ok then return false end
    if c == nil then return true end
    -- Only remove the checkpoint closed by this commit, or one from an
    -- earlier reset epoch. Never remove a newer session's checkpoint.
    if not checkpoint_valid(c) or not (c.epoch < (root.reset_epoch or 0)
        or (c.epoch == (root.reset_epoch or 0) and c.token == root.checkpoint_closed)) then return false end
    pcall(vise.storage.remove, S.CHECKPOINT_KEY)
    local read_ok, check = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    return read_ok and check == nil
end
local function verified_set(key, value)
    pcall(vise.storage.set, key, value)
    local ok, actual = pcall(vise.storage.get, key)
    return ok and same(actual, value)
end
local function empty_root(revision, epoch)
    return {version=2, revision=revision, reset_epoch=epoch, operation="reset-complete",
        global={max_depth_m=0,longest_dive_s=0,max_distance_m=0,total_underwater_s=0,
            total_distance_m=0,dive_count=0}, last_dive={}, active_dive=false,
        active_log=false, history={}, next_id=1}
end
local function finish_reset(marker, schema)
    if type(marker) == "table" and type(marker.reset_preferences) == "table" then
        marker.reset_preferences = schema.migrate(marker.reset_preferences)
    end
    if type(marker) ~= "table" or marker.reset_pending ~= true
        or not integer(marker.revision,1) or not integer(marker.reset_epoch,1)
        or not schema.validate(marker.reset_preferences)
        or marker.reset_preferences.setup_complete ~= false
        or not same(marker.global,empty_root(0,0).global)
        or type(marker.history) ~= "table" or next(marker.history) ~= nil
        or marker.next_id ~= 1 then
        return nil, "marqueur de reinitialisation invalide"
    end
    if not verified_set(S.PREFERENCES_KEY, marker.reset_preferences) then
        return nil, "reinitialisation incomplete; recharger le script"
    end
    -- The pending marker is durable. Recovery retries this removal if needed.
    local removed = pcall(vise.storage.remove, S.CHECKPOINT_KEY)
    local read_ok, checkpoint = pcall(vise.storage.get, S.CHECKPOINT_KEY)
    if not removed or not read_ok or checkpoint ~= nil then
        return nil, "suppression du point de recuperation non verifiee; recharger le script"
    end
    local root = empty_root(marker.revision+1, marker.reset_epoch)
    if not verified_set(S.KEY, root) then
        return nil, "finalisation non verifiee; recharger le script"
    end
    return root, marker.reset_preferences
end
function S.recover_reset(schema)
    local ok, actual = pcall(vise.storage.get, S.KEY)
    if not ok then return false, "lecture du stockage impossible" end
    if type(actual) == "table" and actual.reset_pending == true then
        local root, why = finish_reset(actual, schema)
        if not root then S.blocked = true return false, why end
    end
    return true
end
function S.full_reset(root, schema, current, confirmed)
    if confirmed ~= true or S.blocked or preferences_blocked then
        return nil, nil, "reinitialisation indisponible"
    end
    local ok, actual = pcall(vise.storage.get, S.KEY)
    local prefs, pref_ok = read_preferences()
    if not ok or not pref_ok or type(root) ~= "table" or root.active_log or root.active_dive
        or not schema.validate(current) or not schema.equal(prefs,current)
        or not (same(actual,root) or (actual == nil and root.revision == 0 and root.global.dive_count == 0)) then
        return nil, nil, "stockage modifie ou immersion active"
    end
    local epoch = root.revision + 1
    local target = schema.defaults()
    target.revision = current.revision + 1
    if not schema.validate(target) then return nil, nil, "revision invalide" end
    local marker = empty_root(root.revision+1, epoch)
    marker.operation, marker.reset_pending, marker.reset_preferences = "reset-pending", true, target
    if not verified_set(S.KEY, marker) then
        S.blocked, preferences_blocked = true, true
        return nil, nil, "reinitialisation non verifiee; recharger le script"
    end
    local new_root, new_prefs = finish_reset(marker, schema)
    if not new_root then
        S.blocked, preferences_blocked = true, true
        return nil, nil, new_prefs
    end
    return new_root, new_prefs
end

return S
