-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Realistic Diving: underwater depth and ear compensation HUD.
-- Native reads run in on_tick; on_hud draws only cached state.

local diving_detected = false
local stats_underwater_state = nil
local depth_available = false
local depth_meters = 0.0
local dive_computer_visible = false
local dive_computer_was_underwater = false
local dive_computer_page = 1

local dive_computer_cache = {
    current_depth = "INDISPONIBLE",
    max_depth = "--",
    immersion = "00:00",
    stat_max_depth = "0.0 m",
    stat_immersion = "00:00",
    stat_distance = "0.0 m",
    stat_average_speed = "0.0 m/s",
    record_max_depth = "0.0 m",
    record_longest_dive = "00:00",
    record_max_distance = "0.0 m",
    record_total_time = "00:00",
    record_total_distance = "0.0 m",
    record_dive_count = "0",
    decompression = "AUCUNE",
    next_stop = "AUCUN",
    equalization = "OK",
    ascent = "NORMALE",
    speed = "VITESSE : 0.0 m/s",
    equalization_ok = true,
    ascent_ok = true,
}

-- Equipment is used only for the computer and statistics.
-- A nil reading is unknown. Two matching samples confirm a change.
local equipment = {
    masks = {
        [0x072B3FF4] = { 0x3CA5F7B6 }, -- Jason, tested
        [0xD058819F] = { 0xF7016E22 }, -- Lucia, pending in-game validation
    },
    elapsed = 0.25, candidate = nil, samples = 0,
    character = nil, state = nil, raw = nil,
    wet = nil, dry = false, dry_seconds = 0.0, session = false,
}

function equipment.read(name, signature, ...)
    local ok, value = pcall(vise.native.call, name, signature, ...)
    if not ok then return nil end
    return value
end

function equipment.sample()
    equipment.raw, equipment.wet, equipment.dry = nil, nil, false
    if not vise.native.available() then
        equipment.candidate, equipment.samples, equipment.dry_seconds = nil, 0, 0.0
        return
    end
    local ped = equipment.read("PLAYER::PLAYER_PED_ID", "->h")
    local character = equipment.read("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    if not vise.native.handle_valid(ped) or type(character) ~= "number" then
        equipment.candidate, equipment.samples, equipment.dry_seconds = nil, 0, 0.0
        return
    end
    if character ~= equipment.character then
        equipment.character = character
        equipment.state, equipment.candidate, equipment.samples = nil, nil, 0
        equipment.session, equipment.dry_seconds = false, 0.0
    end
    local masks = equipment.masks[character]
    if masks and #masks > 0 then
        local any, unknown = false, false
        for _, hash in ipairs(masks) do
            local worn = equipment.read("PED::IS_META_PED_USING_COMPONENT", "h,u32->b", ped, hash)
            if worn == true then any = true
            elseif worn ~= false then unknown = true end
        end
        if any then equipment.raw = true
        elseif not unknown then equipment.raw = false end
    end
    if equipment.raw == nil then
        equipment.candidate, equipment.samples = nil, 0
    elseif equipment.candidate == equipment.raw then
        equipment.samples += 1
        if equipment.samples >= 2 then equipment.state = equipment.raw end
    else
        equipment.candidate, equipment.samples = equipment.raw, 1
    end

    -- Underwater is sufficient evidence of water even if the water flag lags.
    local in_water = equipment.read("ENTITY::IS_ENTITY_IN_WATER", "h->b", ped)
    if diving_detected then in_water = true end
    if type(in_water) == "boolean" then
        equipment.wet = in_water
        if in_water then equipment.dry_seconds = 0.0
        else equipment.dry_seconds += 0.25 end
        equipment.dry = equipment.dry_seconds >= 0.75
    else
        equipment.dry_seconds = 0.0
    end
end

function equipment.update(dt)
    equipment.elapsed += math.max(0.0, dt)
    if equipment.elapsed >= 0.25 then
        equipment.elapsed = equipment.elapsed % 0.25
        equipment.sample()
    end
    if equipment.dry then
        equipment.session = false
    elseif diving_detected and equipment.state == true and equipment.raw == true then
        equipment.session = true
    end
end

local function update_dive_computer_visibility()
    local underwater = equipment.session and equipment.state == true and diving_detected
    if not equipment.session or equipment.state == false then
        dive_computer_visible = false
    elseif underwater and not dive_computer_was_underwater then
        dive_computer_visible = true
        dive_computer_page = 1
    end
    dive_computer_was_underwater = underwater
end


local function update_dive_computer_page()
    if not dive_computer_visible then
        return
    end

    local left_ok, left_pressed = pcall(vise.input.pad_just_pressed, "DPAD_LEFT")
    local right_ok, right_pressed = pcall(vise.input.pad_just_pressed, "DPAD_RIGHT")
    if left_ok and left_pressed == true then
        dive_computer_page = if dive_computer_page <= 1 then 2 else dive_computer_page - 1
    elseif right_ok and right_pressed == true then
        dive_computer_page = if dive_computer_page >= 2 then 1 else dive_computer_page + 1
    end
end

local COMPENSATION_INTERVAL_METERS = 5.0
local compensation_interval = COMPENSATION_INTERVAL_METERS
local compensation_hold_seconds = 0.75
local compensation_queue = {}
local next_threshold = compensation_interval
local last_depth = nil
local compensation_reference_depth = 0.0
local dive_active = false
local pending_elapsed = 0.0
local hold_elapsed = 0.0
local require_trigger_release = false
local success_seconds = 0.0
local COMPENSATION_DAMAGE_GRACE_SECONDS = 2.0
local COMPENSATION_DAMAGE_PER_SECOND = 1.0
local compensation_damage_elapsed = 0.0
local compensation_theoretical_damage = 0.0
local apply_real_damage_deltas
local real_damage_last_seen = { equalization = 0.0, ascent = 0.0, deco_violation = 0.0 }

local pad_connected = false
local pad_type = "none"
local pad_backend = "none"
local pad_name = nil
local left_trigger_down = false
local right_trigger_down = false

local player_position_available = false
local player_position_x = 0.0
local player_position_y = 0.0
local player_position_z = 0.0

local function update_diving_state()
    diving_detected = false
    stats_underwater_state = nil
    depth_available = false
    player_position_available = false

    if not vise.native.available() then
        return
    end

    local ok_ped, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok_ped or not vise.native.handle_valid(ped) then
        return
    end

    local ok_underwater, underwater = pcall(
        vise.native.call,
        "PED::IS_PED_SWIMMING_UNDER_WATER",
        "h->b",
        ped
    )
    if ok_underwater and type(underwater) == "boolean" then stats_underwater_state = underwater end
    if not ok_underwater or not underwater then
        return
    end

    diving_detected = true

    local ok_pos, x, y, z = pcall(
        vise.native.call,
        "ENTITY::GET_ENTITY_COORDS",
        "h,b->v3",
        ped,
        true
    )
    if not ok_pos or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        return
    end
    player_position_x = x
    player_position_y = y
    player_position_z = z
    player_position_available = true

    -- GET_WATER_HEIGHT's second argument is a float* out parameter.
    -- VISE marshals `buf` as the address of a non-empty Luau buffer.
    local water_height_out = buffer.create(4)
    local ok_water, water_found = pcall(
        vise.native.call,
        "WATER::GET_WATER_HEIGHT_NO_WAVES",
        "v3,buf->b",
        x,
        y,
        z,
        water_height_out
    )
    if not ok_water or not water_found then
        return
    end

    local ok_read, surface_z = pcall(buffer.readf32, water_height_out, 0)
    if not ok_read or type(surface_z) ~= "number" then
        return
    end

    local computed_depth = surface_z - z
    if computed_depth ~= computed_depth or computed_depth < 0.0 or computed_depth > 100000.0 then
        return
    end

    depth_meters = computed_depth
    depth_available = true
end

local function read_controller_state()
    local ok_connected, connected = pcall(vise.input.pad_connected)
    pad_connected = ok_connected and connected == true
    pad_type = "none"
    pad_backend = "none"
    pad_name = nil
    left_trigger_down = false
    right_trigger_down = false

    if not pad_connected then
        return
    end

    local ok_type, controller_type = pcall(vise.input.pad_type)
    if ok_type and type(controller_type) == "string" then
        pad_type = controller_type
    end

    local ok_backend, backend = pcall(vise.input.pad_backend)
    if ok_backend and type(backend) == "string" then
        pad_backend = backend
    end

    local ok_name, controller_name = pcall(vise.input.pad_name)
    if ok_name and type(controller_name) == "string" then
        pad_name = controller_name
    end

    local ok_left, left_down = pcall(vise.input.pad_is_down, "LT")
    local ok_right, right_down = pcall(vise.input.pad_is_down, "RT")
    left_trigger_down = ok_left and left_down == true
    right_trigger_down = ok_right and right_down == true
end

local function queue_has_threshold(threshold)
    for _, queued_threshold in ipairs(compensation_queue) do
        if queued_threshold == threshold then
            return true
        end
    end
    return false
end

local function enqueue_threshold(threshold)
    if not queue_has_threshold(threshold) then
        table.insert(compensation_queue, threshold)
    end
end

local function reset_dive_state()
    dive_active = false
    last_depth = nil
    compensation_reference_depth = 0.0
    next_threshold = compensation_interval
    table.clear(compensation_queue)
    pending_elapsed = 0.0
    hold_elapsed = 0.0
    require_trigger_release = false
    success_seconds = 0.0
    compensation_damage_elapsed = 0.0
end

local function update_compensation_theoretical_damage(elapsed)
    local duration = math.max(0.0, elapsed)
    local before = compensation_damage_elapsed
    local after = before + duration
    local damage_seconds = math.max(0.0, after - COMPENSATION_DAMAGE_GRACE_SECONDS)
        - math.max(0.0, before - COMPENSATION_DAMAGE_GRACE_SECONDS)
    compensation_damage_elapsed = after

    if damage_seconds <= 0.0 then
        return
    end

    compensation_theoretical_damage += damage_seconds * COMPENSATION_DAMAGE_PER_SECOND

end

local function update_compensation(dt)
    read_controller_state()
    local elapsed = math.max(0.0, dt)
    success_seconds = math.max(0.0, success_seconds - elapsed)

    if not diving_detected then
        if dive_active then
            reset_dive_state()
        end
        return
    end

    if not depth_available then
        hold_elapsed = 0.0
        return
    end

    if not dive_active then
        dive_active = true
        if apply_real_damage_deltas ~= nil then
            apply_real_damage_deltas()
        end
        compensation_damage_elapsed = 0.0
        compensation_theoretical_damage = 0.0
        real_damage_last_seen.equalization = 0.0
        last_depth = depth_meters
        next_threshold = compensation_interval
        while next_threshold <= depth_meters do
            enqueue_threshold(next_threshold)
            next_threshold += compensation_interval
        end
    else
        if depth_meters > last_depth then
            while next_threshold <= depth_meters do
                enqueue_threshold(next_threshold)
                next_threshold += compensation_interval
            end
        elseif depth_meters < last_depth then
            -- A shallower depth re-arms the next interval. Preserve all
            -- outstanding requests still reached by the player.
            compensation_reference_depth = math.min(compensation_reference_depth, depth_meters)
            local retained = {}
            for _, threshold in ipairs(compensation_queue) do
                if threshold <= depth_meters then
                    table.insert(retained, threshold)
                end
            end
            compensation_queue = retained
            next_threshold = compensation_reference_depth + compensation_interval
            if #retained > 0 then
                next_threshold = math.max(next_threshold, retained[#retained] + compensation_interval)
            end

            if #compensation_queue == 0 then
                pending_elapsed = 0.0
                hold_elapsed = 0.0
            end
        end
        last_depth = depth_meters
    end

    if #compensation_queue == 0 then
        compensation_damage_elapsed = 0.0
        if not left_trigger_down and not right_trigger_down then
            require_trigger_release = false
        end
        hold_elapsed = 0.0
        return
    end

    if require_trigger_release then
        update_compensation_theoretical_damage(elapsed)
        if not left_trigger_down and not right_trigger_down then
            require_trigger_release = false
        end
        hold_elapsed = 0.0
        return
    end

    local damage_elapsed = elapsed
    if left_trigger_down and right_trigger_down then
        local until_success = math.max(0.0, compensation_hold_seconds - hold_elapsed)
        if until_success <= elapsed then
            damage_elapsed = until_success
        end
    end
    update_compensation_theoretical_damage(damage_elapsed)

    pending_elapsed += elapsed
    if left_trigger_down and right_trigger_down then
        hold_elapsed += elapsed
        if hold_elapsed >= compensation_hold_seconds then
            table.remove(compensation_queue, 1)
            compensation_reference_depth = depth_meters
            -- Existing requests from a fast descent stay queued.
            next_threshold = math.max(next_threshold, compensation_reference_depth + compensation_interval)
            pending_elapsed = 0.0
            hold_elapsed = 0.0
            success_seconds = 2.0
            compensation_damage_elapsed = 0.0
            require_trigger_release = true
        end
    else
        hold_elapsed = 0.0
    end
end

-- Independent arcade decompression system. The equalisation state above remains
-- separate; only the cached depth sample is shared.
local TEST_MODE = false
local DECO_LONG_INTERVAL_SECONDS = 1.0
local DECO_MAX_TOTAL_SECONDS = 264.0
local DECO_REQUIREMENT_MULTIPLIER = 1.10
local DECO_MIN_DEPTH_METERS = 10.0
local DECO_BASE_POINTS = {
    { 10.0, 20.0 }, { 15.0, 60.0 }, { 20.0, 90.0 }, { 25.0, 105.0 },
    { 30.0, 120.0 }, { 35.0, 135.0 }, { 40.0, 150.0 },
}
-- Arcade tuning: one equivalent exposure minute adds six required stop seconds.
local DECO_EXPOSURE_SECONDS_PER_EQUIVALENT_MINUTE = 6.0
local DECO_ASCENT_WARNING_MPS = 0.35
local DECO_ASCENT_SEVERE_MPS = 0.60
local DECO_ASCENT_DAMAGE_MPS = 0.80
local DECO_ASCENT_SEVERE_DELAY = 0.75
local DECO_ASCENT_DAMAGE_DELAY = 2.0
local DECO_SPEED_CLEAR_HYSTERESIS = 0.08
local DECO_VIOLATION_DAMAGE_CAP = 100.0
local DECO_STOP_VIOLATION_GRACE_SECONDS = 2.0
local DECO_STOP_VIOLATION_ESCALATION_SECONDS = 10.0
local DECO_SURFACE_VIOLATION_ESCALATION_SECONDS = 2.0

local DECO_DEPTH_BANDS = {
    { upper = 10.0, weight = 0.25, key = "0-10" },
    { upper = 15.0, weight = 1.0, key = "10-15" },
    { upper = 20.0, weight = 1.5, key = "15-20" },
    { upper = 25.0, weight = 2.0, key = "20-25" },
    { upper = 30.0, weight = 3.0, key = "25-30" },
    { upper = 40.0, weight = 4.0, key = "30-40" },
    { upper = math.huge, weight = 5.0, key = "40+" },
}

local DECO_TIERS = {
    { min_depth = 10.0, stops = {
        { depth = 6.0, low = 5.0, high = 7.0, weight = 60.0 },
    } },
    { min_depth = 20.0, stops = {
        { depth = 12.0, low = 11.0, high = 13.0, weight = 30.0 },
        { depth = 6.0, low = 5.0, high = 7.0, weight = 60.0 },
    } },
    { min_depth = 30.0, stops = {
        { depth = 12.0, low = 11.0, high = 13.0, weight = 70.0 },
        { depth = 6.0, low = 5.0, high = 7.0, weight = 55.0 },
        { depth = 3.0, low = 2.0, high = 4.0, weight = 40.0 },
    } },
    { min_depth = 40.0, stops = {
        { depth = 18.0, low = 17.0, high = 19.0, weight = 40.0 },
        { depth = 12.0, low = 11.0, high = 13.0, weight = 65.0 },
        { depth = 6.0, low = 5.0, high = 7.0, weight = 45.0 },
        { depth = 3.0, low = 2.0, high = 4.0, weight = 30.0 },
    } },
}
local deco_active = false
local deco_sample_accumulator = 0.0
local deco_profile_low_confidence = false
local deco_surface_seconds = 0.0
local deco_previous_depth = nil
local deco_previous_sample_dt = 0.0
local deco_max_depth = 0.0
local deco_underwater_seconds = 0.0
local deco_band_seconds = {}
local deco_exposure_equivalent = 0.0
local deco_base_seconds = 0.0
local deco_bonus_seconds = 0.0
local deco_total_required = 0.0
local deco_total_credited = 0.0
local deco_stops = {}
local deco_stage_history = {}
local deco_supplemental_counter = 0
local deco_active_stage = nil
local deco_last_plan_tier = nil
local deco_last_plan_total = nil
local deco_ascent_rate = 0.0
local deco_rate_samples = {}
local deco_severe_seconds = 0.0
local deco_damage_seconds = 0.0
local deco_theoretical_damage = 0.0
local deco_speed_state = "CALME"
local deco_premature_violation_active = false
local deco_was_underwater = false
local deco_stop_violation_active = false
local deco_stop_violation_seconds = 0.0
local deco_surface_violation_active = false
local deco_stop_rearm_required = false
local deco_violation_theoretical_damage = 0.0
local deco_violation_gravity = 1.0
local deco_surface_damage_this_tick = false
-- A profile owns its violation cap. Surface consequences can outlive that
-- profile, including across a subsequent immersion.
local deco_violation_budget = { damage = 0.0 }
local deco_surface_penalties = {}

local REAL_DAMAGE_ENABLED = true
local REAL_DAMAGE_MIN_HEALTH = 0
local real_damage_fraction = { equalization = 0.0, ascent = 0.0, deco_violation = 0.0 }
local real_damage_faulted = false
local real_damage_clock, real_damage_read_retry_at = 0.0, 0.0
local real_damage_health_floor_logged = false
local real_damage_read_error_logged = false

local function real_damage_get_player_ped(): string?
    local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok or not vise.native.handle_valid(ped) then
        return nil
    end
    return ped
end

local function real_damage_read_health(ped: string): (boolean, number?)
    local ok, health = pcall(vise.native.call, "ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    if not ok or type(health) ~= "number" or health ~= health
        or health < 0 or health > 2147483647 or health % 1 ~= 0 then
        return false, nil
    end
    return true, health
end

-- Watched Luau files have isolated environments; mirror the project helper's
-- exact health-setter call locally instead of requiring its library file.
local ViseHelpers = {}
function ViseHelpers.set_entity_health(
    entity: string,
    health: number,
    respect_invincible: boolean?,
    p4: boolean?
): boolean
    if not vise.native.available() or not vise.native.handle_valid(entity) then
        return false
    end
    local hp = math.max(0, math.floor(health))
    local ok = pcall(
        vise.native.call,
        "ENTITY::SET_ENTITY_HEALTH",
        "h,i32,u64,u64,b,b->",
        entity,
        hp,
        "0x0000000000000000",
        "0x0000000000000000",
        respect_invincible == true,
        p4 == true
    )
    return ok
end

local notify_diving_blur

local function real_damage_apply_source(source: string, key: string, theoretical_total: number, ped: string?)
    if type(theoretical_total) ~= "number" or theoretical_total ~= theoretical_total
        or theoretical_total == math.huge or theoretical_total < 0 then
        vise.log("REAL_DAMAGE ERROR: invalid theoretical total for " .. source)
        real_damage_faulted = true
        return
    end

    local previous = real_damage_last_seen[key]
    local delta = theoretical_total - previous
    if delta < 0.0 then
        -- Known dive resets rebase this source explicitly after a final flush.
        -- Treat any unannounced decrease as a reset; never turn it into damage.
        vise.log(string.format(
            "REAL_DAMAGE reset detected for %s (%.3f -> %.3f); baseline rebased",
            source,
            previous,
            theoretical_total
        ))
        real_damage_last_seen[key] = theoretical_total
        delta = 0.0
    else
        real_damage_last_seen[key] = theoretical_total
    end

    if not REAL_DAMAGE_ENABLED or real_damage_faulted or not ped
        or real_damage_clock < real_damage_read_retry_at then
        -- Drop unobserved deltas while unavailable. Never replay them later.
        real_damage_fraction[key] = 0.0
        return
    end

    local accumulated = real_damage_fraction[key] + delta * 5.0
    local whole_points = math.floor(accumulated)
    if whole_points < 1 then
        real_damage_fraction[key] = accumulated
        return
    end

    local health_ok, health_before = real_damage_read_health(ped)
    if not health_ok or health_before == nil then
        real_damage_fraction[key] = 0.0
        real_damage_read_retry_at = real_damage_clock + 1.0
        if not real_damage_read_error_logged then
            real_damage_read_error_logged = true
            vise.log("REAL_DAMAGE: health read failed; skipping damage until a later read")
        end
        return
    end
    real_damage_read_error_logged = false

    if health_before <= REAL_DAMAGE_MIN_HEALTH then
        real_damage_fraction[key] = accumulated - whole_points
        if not real_damage_health_floor_logged then
            real_damage_health_floor_logged = true
            vise.log("REAL_DAMAGE floor reached: health is 0 or lower; no setter call made")
        end
        return
    end
    real_damage_health_floor_logged = false

    local points_to_apply = math.min(whole_points, health_before - REAL_DAMAGE_MIN_HEALTH)
    local target_health = math.max(REAL_DAMAGE_MIN_HEALTH, health_before - points_to_apply)
    -- Consume the integer portion before the setter. If its outcome is unclear,
    -- the global fault latch prevents an automatic retry or duplicate damage.
    real_damage_fraction[key] = accumulated - whole_points

    local setter_ok = ViseHelpers.set_entity_health(ped, target_health, false, false)
    if not setter_ok then
        real_damage_faulted = true
        vise.log("REAL_DAMAGE ERROR: SET_ENTITY_HEALTH failed; automatic application disabled")
        return
    end

    local after_ok, health_after = real_damage_read_health(ped)
    if not after_ok or health_after == nil then
        real_damage_faulted = true
        vise.log("REAL_DAMAGE ERROR: post-set health read failed; automatic application disabled")
        return
    end
    if health_after ~= target_health then
        real_damage_faulted = true
        vise.log(string.format(
            "REAL_DAMAGE ERROR: expected health %d, observed %d; automatic application disabled",
            target_health,
            health_after
        ))
        return
    end

    if health_after < health_before and notify_diving_blur ~= nil then
        if key == "ascent" then
            pcall(notify_diving_blur, "ascent")
        elseif key == "deco_violation" then
            pcall(notify_diving_blur, if deco_surface_damage_this_tick
                then "surface" else "stop")
        end
    end

end

apply_real_damage_deltas = function()
    if not REAL_DAMAGE_ENABLED or real_damage_faulted then
        return
    end
    local totals = {
        equalization = compensation_theoretical_damage,
        ascent = deco_theoretical_damage,
        deco_violation = deco_violation_theoretical_damage,
    }
    local pending = false
    for key, total in pairs(totals) do
        if total > real_damage_last_seen[key] or real_damage_fraction[key] >= 1.0 then
            pending = true
            break
        end
    end
    if not pending then
        return
    end

    local ped = real_damage_get_player_ped()
    real_damage_apply_source("equalization", "equalization", compensation_theoretical_damage, ped)
    real_damage_apply_source("ascent", "ascent", deco_theoretical_damage, ped)
    real_damage_apply_source("decompression_violation", "deco_violation", deco_violation_theoretical_damage, ped)
end
local function deco_reset_dive(skip_damage_flush)
    if not skip_damage_flush and apply_real_damage_deltas ~= nil then
        apply_real_damage_deltas()
    end
    deco_sample_accumulator = 0.0
    deco_profile_low_confidence = false
    deco_surface_seconds = 0.0
    deco_previous_depth = nil
    deco_previous_sample_dt = 0.0
    deco_max_depth = 0.0
    deco_underwater_seconds = 0.0
    deco_band_seconds = {}
    deco_exposure_equivalent = 0.0
    deco_base_seconds = 0.0
    deco_bonus_seconds = 0.0
    deco_total_required = 0.0
    deco_total_credited = 0.0
    deco_stops = {}
    deco_stage_history = {}
    deco_supplemental_counter = 0
    deco_active_stage = nil
    deco_last_plan_tier = nil
    deco_last_plan_total = nil
    deco_ascent_rate = 0.0
    deco_rate_samples = {}
    deco_severe_seconds = 0.0
    deco_damage_seconds = 0.0
    deco_theoretical_damage = 0.0
    deco_speed_state = "CALME"
    deco_premature_violation_active = false
    deco_stop_violation_active = false
    deco_stop_violation_seconds = 0.0
    deco_surface_violation_active = false
    deco_stop_rearm_required = false
    -- Keep the cumulative damage ledger monotonic across profiles. Each
    -- profile has its own cap; pending surface penalties retain that budget.
    deco_violation_budget = { damage = 0.0 }
    real_damage_last_seen.ascent = 0.0
    deco_violation_gravity = 1.0
end

local function deco_total_weight(stops)
    local total = 0.0
    for _, stop in ipairs(stops) do
        total += stop.weight
    end
    return total
end

local function deco_select_tier(max_depth)
    local selected = nil
    for _, tier in ipairs(DECO_TIERS) do
        if max_depth >= tier.min_depth then
            selected = tier
        else
            break
        end
    end
    return selected
end

local function deco_progressive_base(depth)
    if depth < DECO_MIN_DEPTH_METERS then return 0.0 end
    for i = 2, #DECO_BASE_POINTS do
        local a, b = DECO_BASE_POINTS[i-1], DECO_BASE_POINTS[i]
        if depth <= b[1] then
            return a[2] + (b[2] - a[2]) * (depth - a[1]) / (b[1] - a[1])
        end
    end
    return DECO_BASE_POINTS[#DECO_BASE_POINTS][2]
end

local function deco_rebuild_plan()
    local tier = deco_select_tier(deco_max_depth)
    if tier == nil then
        deco_base_seconds = 0.0
        deco_bonus_seconds = 0.0
        if deco_total_required <= 0.0 then
            deco_total_required = 0.0
            deco_stops = {}
            deco_active_stage = nil
            deco_last_plan_tier = nil
            deco_last_plan_total = 0.0
        end
        return
    end

    deco_base_seconds = deco_progressive_base(deco_max_depth)
    local exposure_bonus = deco_exposure_equivalent * DECO_EXPOSURE_SECONDS_PER_EQUIVALENT_MINUTE
    local calculated_total = DECO_REQUIREMENT_MULTIPLIER * (deco_base_seconds + exposure_bonus)
    calculated_total = math.min(DECO_MAX_TOTAL_SECONDS, calculated_total)
    deco_total_required = math.max(deco_total_required, calculated_total)
    deco_bonus_seconds = math.max(0.0, deco_total_required - deco_base_seconds)

    local previous_tier = deco_last_plan_tier
    local previous_total = deco_last_plan_total
    local tier_changed = previous_tier ~= tier.min_depth
    if not tier_changed and previous_total ~= nil
        and math.abs(deco_total_required - previous_total) < 0.001 then
        return
    end

    local target_remaining = math.max(0.0, deco_total_required - deco_total_credited)
    local old_by_key = {}
    local existing_remaining = 0.0
    for _, old_stop in ipairs(deco_stops) do
        old_by_key[old_stop.history_key] = old_stop
        existing_remaining += math.max(0.0, old_stop.remaining)
    end

    local rebuilt = {}
    local eligible = {}
    for _, stop in ipairs(tier.stops) do
        local history_key = tostring(stop.depth)
        local old_stop = old_by_key[history_key]
        local previously_credited = deco_stage_history[history_key] or 0.0
        local entry = {
            depth = stop.depth,
            low = stop.low,
            high = stop.high,
            remaining = old_stop and math.max(0.0, old_stop.remaining) or 0.0,
            weight = stop.weight,
            history_key = history_key,
            previously_credited = previously_credited,
        }
        table.insert(rebuilt, entry)

        -- Never add new obligation to a stage that has already earned credit
        -- and reached zero. Fresh or still-due stages remain eligible.
        if old_stop == nil or entry.remaining > 0.01 or previously_credited <= 0.01 then
            table.insert(eligible, entry)
        end
    end

    -- Supplemental stages are distinct historical obligations and survive every rebuild.
    local supplemental_prefix = "supplemental:"
    for _, old_stop in ipairs(deco_stops) do
        if string.sub(old_stop.history_key, 1, #supplemental_prefix) == supplemental_prefix then
            local entry = {
                depth = old_stop.depth,
                low = old_stop.low,
                high = old_stop.high,
                remaining = math.max(0.0, old_stop.remaining),
                weight = old_stop.weight,
                history_key = old_stop.history_key,
                previously_credited = deco_stage_history[old_stop.history_key] or 0.0,
                is_supplemental = true,
            }
            table.insert(rebuilt, entry)
            if entry.remaining > 0.01 then
                table.insert(eligible, entry)
            end
        end
    end

    local amount_to_add = 0.0
    if tier_changed then
        -- Rebalance only the unpaid global remainder on a profile change.
        for _, stop in ipairs(rebuilt) do
            stop.remaining = 0.0
        end
        amount_to_add = target_remaining
    elseif target_remaining > existing_remaining + 0.001 then
        amount_to_add = target_remaining - existing_remaining
    elseif target_remaining < existing_remaining - 0.001 then
        -- Reconcile only unpaid seconds; credited time is immutable.
        local scale = if existing_remaining > 0.0
            then target_remaining / existing_remaining
            else 0.0
        for _, stop in ipairs(rebuilt) do
            if stop.remaining > 0.01 then
                stop.remaining *= scale
            else
                stop.remaining = 0.0
            end
        end
    end

    if amount_to_add > 0.0 then
        if #eligible == 0 then
            -- All existing stages are complete: create a separate supplemental
            -- visit at the shallowest profile zone instead of reopening a completed key.
            local anchor = rebuilt[#rebuilt]
            if anchor ~= nil then
                deco_supplemental_counter += 1
                table.insert(rebuilt, {
                    depth = anchor.depth,
                    low = anchor.low,
                    high = anchor.high,
                    remaining = amount_to_add,
                    weight = anchor.weight,
                    history_key = "supplemental:" .. tostring(deco_supplemental_counter),
                    previously_credited = 0.0,
                    is_supplemental = true,
                })
            end
        else
            local eligible_weight = deco_total_weight(eligible)
            if eligible_weight > 0.0 then
                for _, stop in ipairs(eligible) do
                    stop.remaining += amount_to_add * stop.weight / eligible_weight
                end
            end
        end
    end

    deco_last_plan_tier = tier.min_depth
    deco_last_plan_total = deco_total_required
    deco_stops = rebuilt
    deco_active_stage = nil
    for _, stop in ipairs(deco_stops) do
        if stop.remaining > 0.01 then
            deco_active_stage = stop
            break
        end
    end
end
local function deco_select_active_stage()
    deco_active_stage = nil
    for _, stop in ipairs(deco_stops) do
        if stop.remaining > 0.01 then
            deco_active_stage = stop
            break
        end
    end
end

local function deco_depth_weight(depth)
    for _, band in ipairs(DECO_DEPTH_BANDS) do
        if depth < band.upper then
            return band.weight, band.key
        end
    end
    return 5.0, "40+"
end

local function deco_is_in_active_zone(depth)
    return deco_active_stage ~= nil
        and depth >= deco_active_stage.low
        and depth <= deco_active_stage.high
end

local function deco_violation_severity()
    local remaining = math.max(0.0, deco_total_required - deco_total_credited)
    deco_violation_gravity = math.max(1.0, math.min(2.0, 1.0 + remaining / 120.0))
    return deco_violation_gravity
end

local function deco_apply_violation_damage(weighted_seconds, budget, gravity)
    if weighted_seconds <= 0.0 then
        return
    end
    budget = budget or deco_violation_budget
    gravity = gravity or deco_violation_severity()
    local increment = math.min(math.max(0.0, DECO_VIOLATION_DAMAGE_CAP - budget.damage),
        weighted_seconds * gravity)
    budget.damage += increment
    deco_violation_theoretical_damage += increment
end

local function deco_update_stop_violation(dt, depth)
    local remaining = math.max(0.0, deco_total_required - deco_total_credited)
    local outside_after_premature_ascent = remaining > 0.01
        and deco_active_stage ~= nil
        and deco_premature_violation_active
        and not deco_is_in_active_zone(depth)

    if not outside_after_premature_ascent then
        if deco_stop_violation_active then
            deco_stop_violation_active = false
            deco_stop_violation_seconds = 0.0

        end
        return
    end

    if not deco_stop_violation_active then
        deco_stop_violation_active = true
        deco_stop_violation_seconds = 0.0
    end

    local before = deco_stop_violation_seconds
    local after = before + math.max(0.0, dt)
    deco_stop_violation_seconds = after
    deco_violation_severity()

    local standard_rate_seconds = math.max(
        0.0,
        math.min(after, DECO_STOP_VIOLATION_ESCALATION_SECONDS)
            - math.max(before, DECO_STOP_VIOLATION_GRACE_SECONDS)
    )
    local escalated_rate_seconds = math.max(
        0.0,
        after - math.max(before, DECO_STOP_VIOLATION_ESCALATION_SECONDS)
    )
    deco_apply_violation_damage(standard_rate_seconds + escalated_rate_seconds * 2.0)
end

local function deco_advance_surface_penalty(penalty, dt)
    local before = penalty.elapsed
    local after = before + math.max(0.0, dt)
    penalty.elapsed = after
    local standard = math.max(0.0, math.min(after, DECO_SURFACE_VIOLATION_ESCALATION_SECONDS)
        - math.max(before, 0.25))
    local escalated = math.max(0.0, after - math.max(before, DECO_SURFACE_VIOLATION_ESCALATION_SECONDS))
    local before_damage = penalty.budget.damage
    deco_apply_violation_damage((standard * 2.0 + escalated * 4.0) * (2.0 / 3.0),
        penalty.budget, penalty.gravity)
    if penalty.budget.damage > before_damage then deco_surface_damage_this_tick = true end
end

local function deco_update_surface_penalties(dt)
    for i = #deco_surface_penalties, 1, -1 do
        local penalty = deco_surface_penalties[i]
        deco_advance_surface_penalty(penalty, dt)
        if penalty.budget.damage >= DECO_VIOLATION_DAMAGE_CAP then
            table.remove(deco_surface_penalties, i)
        end
    end
end

local deco_depth_boundaries = { 5.0 }
do
    local seen = { [5.0] = true }
    local function add_boundary(depth)
        if depth < math.huge and not seen[depth] then
            seen[depth] = true
            table.insert(deco_depth_boundaries, depth)
        end
    end
    for _, band in ipairs(DECO_DEPTH_BANDS) do add_boundary(band.upper) end
    for _, point in ipairs(DECO_BASE_POINTS) do add_boundary(point[1]) end
    for _, tier in ipairs(DECO_TIERS) do
        add_boundary(tier.min_depth)
        for _, stop in ipairs(tier.stops) do
            add_boundary(stop.low)
            add_boundary(stop.high)
        end
    end
end
local deco_interval_points, deco_sorted_rates = {}, {}
local function deco_add_boundary(points, d0, dz, boundary)
    if dz == 0.0 then return end
    local t = (boundary - d0) / dz
    if t > 0.0 and t < 1.0 then table.insert(points, t) end
end
local function deco_interpolate_interval(d0, d1, interval_seconds, allow_stop_credit)
    if interval_seconds <= 0.0 then
        return
    end

    local points = deco_interval_points
    table.clear(points)
    points[1], points[2] = 0.0, 1.0
    local dz = d1 - d0
    -- Split at every possible tier and stop boundary. A new tier or active
    -- stage must never receive credit for time before it became active.
    for _, boundary in ipairs(deco_depth_boundaries) do deco_add_boundary(points, d0, dz, boundary) end
    table.sort(points)

    local ascent_rate = (d0 - d1) / interval_seconds
    table.insert(deco_rate_samples, ascent_rate)
    while #deco_rate_samples > 3 do
        table.remove(deco_rate_samples, 1)
    end
    local sorted_rates = deco_sorted_rates
    table.clear(sorted_rates)
    for i, rate in ipairs(deco_rate_samples) do sorted_rates[i] = rate end
    table.sort(sorted_rates)
    deco_ascent_rate = sorted_rates[math.ceil(#sorted_rates / 2)] or 0.0
    if #deco_rate_samples < 2 then
        deco_ascent_rate = 0.0
    end

    for i = 1, #points - 1 do
        local t0 = points[i]
        local t1 = points[i + 1]
        local cursor = t0
        while cursor < t1 do
            local depth_start = d0 + dz * cursor
            local mid_depth = d0 + dz * ((cursor + t1) * 0.5)
            local stage = deco_active_stage
            local can_credit = allow_stop_credit ~= false and stage ~= nil and stage.remaining > 0.01
                and deco_total_required - deco_total_credited > 0.01
                and mid_depth >= stage.low and mid_depth <= stage.high
            local segment_seconds = interval_seconds * (t1 - cursor)
            if can_credit then
                segment_seconds = math.min(segment_seconds, stage.remaining,
                    math.max(0.0, deco_total_required - deco_total_credited))
            end
            -- A numerically empty remainder cannot earn another credit.
            if segment_seconds <= 0.000000001 then break end
            local next_cursor = math.min(t1, cursor + segment_seconds / interval_seconds)
            local depth_end = d0 + dz * next_cursor
            local _, band_key = deco_depth_weight(math.max(0.0, mid_depth))
            deco_band_seconds[band_key] = (deco_band_seconds[band_key] or 0.0) + segment_seconds
            deco_underwater_seconds += segment_seconds
            local a = math.max(0.0, depth_start - 5.0) / 15.0
            local b = math.max(0.0, depth_end - 5.0) / 15.0
            deco_exposure_equivalent += (segment_seconds / 60.0) * (a*a + a*b + b*b) / 3.0
            if can_credit then
                stage.remaining -= segment_seconds
                deco_total_credited += segment_seconds
                local key = stage.history_key
                deco_stage_history[key] = (deco_stage_history[key] or 0.0) + segment_seconds
            end
            deco_max_depth = math.max(deco_max_depth, depth_end)
            deco_rebuild_plan()
            deco_select_active_stage()
            cursor = next_cursor
        end
    end
end

local function deco_update_ascent_warnings(dt)
    local speed = deco_ascent_rate
    local severe_limit = DECO_ASCENT_SEVERE_MPS
    local damage_limit = DECO_ASCENT_DAMAGE_MPS

    if speed >= DECO_ASCENT_WARNING_MPS then
        deco_speed_state = "REMONTÉE RAPIDE"
        if speed >= severe_limit then
            deco_severe_seconds += dt
        else
            deco_severe_seconds = math.max(0.0, deco_severe_seconds - dt)
        end
        if speed >= damage_limit then
            deco_damage_seconds += dt
        else
            deco_damage_seconds = 0.0
        end

        if deco_severe_seconds >= DECO_ASCENT_SEVERE_DELAY then
            deco_speed_state = "REMONTÉE DANGEREUSE"
        end
        if deco_damage_seconds >= DECO_ASCENT_DAMAGE_DELAY then
            deco_speed_state = "SANCTION THÉORIQUE"
            deco_theoretical_damage += math.max(0.0, dt) * 5.0
        end
    elseif speed < DECO_ASCENT_WARNING_MPS - DECO_SPEED_CLEAR_HYSTERESIS then
        deco_speed_state = "CALME"
        deco_severe_seconds = 0.0
        deco_damage_seconds = 0.0
    end


end

local function deco_mark_profile_low_confidence(reason)
    if not deco_profile_low_confidence then
        vise.log("WARNING low-confidence profile: " .. reason)
    end
    deco_profile_low_confidence = true
end

local function deco_forget_sample()
    deco_surface_seconds = 0.0
    deco_previous_depth = nil
    deco_sample_accumulator = 0.0
    deco_ascent_rate = 0.0
    table.clear(deco_rate_samples)
    deco_severe_seconds, deco_damage_seconds, deco_speed_state = 0.0, 0.0, "CALME"
end

local function deco_update(dt)
    local elapsed = math.max(0.0, dt)
    deco_surface_damage_this_tick = false
    -- Previously triggered consequences run independently of the current
    -- immersion. Re-entering water cannot cancel or duplicate them.
    deco_update_surface_penalties(elapsed)

    if diving_detected and not depth_available then
        deco_forget_sample()
        return
    end

    if not diving_detected then
        -- A failed native read is unknown, never evidence of surfacing.
        if stats_underwater_state ~= false then
            deco_forget_sample()
            return
        end
        if deco_active then
            if deco_sample_accumulator > 0.0 and deco_previous_depth ~= nil then
                deco_mark_profile_low_confidence("MESURE DE PROFONDEUR MANQUANTE")
                deco_interpolate_interval(deco_previous_depth, deco_previous_depth, deco_sample_accumulator, false)
                deco_sample_accumulator = 0.0
                deco_rebuild_plan()
                deco_select_active_stage()
            end
            deco_surface_seconds += elapsed
            if deco_surface_seconds >= 0.25 and deco_was_underwater
                and deco_active_stage ~= nil and deco_active_stage.remaining > 0.01
                and deco_total_credited + 0.01 < deco_total_required then
                deco_was_underwater = false
                if not deco_surface_violation_active then
                    deco_surface_violation_active = true
                    local penalty = { elapsed = 0.25, budget = deco_violation_budget,
                        gravity = deco_violation_severity() }
                    table.insert(deco_surface_penalties, penalty)
                    deco_advance_surface_penalty(penalty, math.max(0.0, deco_surface_seconds - 0.25))
                end
                deco_premature_violation_active = false
                deco_stop_rearm_required = true
                deco_stop_violation_active = false
                deco_stop_violation_seconds = 0.0
            end
        end
        if deco_active and deco_surface_seconds >= 2.0 then
            deco_active = false
            deco_previous_depth = nil
            deco_active_stage = nil
        end
        return
    end

    deco_surface_seconds = 0.0
    if not deco_active then
        deco_reset_dive()
        deco_active = true
        deco_previous_depth = depth_meters
        deco_max_depth = depth_meters
        deco_was_underwater = true
        deco_rebuild_plan()
        return
    end

    deco_was_underwater = true
    deco_sample_accumulator += elapsed
    local sample_dt = deco_sample_accumulator
    local current_depth = depth_meters
    if current_depth ~= current_depth or current_depth < 0.0 or current_depth > 100000.0 then
        deco_mark_profile_low_confidence("VALEUR DE PROFONDEUR INVALIDE")
        return
    end

    if sample_dt <= 0.0 then
        deco_max_depth = math.max(deco_max_depth, current_depth)
        deco_rebuild_plan()
        deco_select_active_stage()
        deco_previous_depth = current_depth
        return
    end
    deco_sample_accumulator = 0.0

    if deco_previous_depth ~= nil then
        local allow_stop_credit = sample_dt <= DECO_LONG_INTERVAL_SECONDS
        if not allow_stop_credit then
            deco_mark_profile_low_confidence(
                string.format("INTERVALLE DE MESURE LONG (%.2f s)", sample_dt)
            )
        end
        deco_interpolate_interval(
            deco_previous_depth,
            current_depth,
            sample_dt,
            allow_stop_credit
        )

    else
        deco_max_depth = math.max(deco_max_depth, current_depth)
    end

    deco_previous_depth = current_depth
    deco_rebuild_plan()
    deco_select_active_stage()
    deco_update_ascent_warnings(math.min(sample_dt, DECO_LONG_INTERVAL_SECONDS))

    -- Preserve the premature-ascent flag used by stop violation tracking.
    if not (deco_max_depth >= 8.0 and deco_max_depth < 10.0 and deco_total_required <= 0.0)
        and deco_total_required > deco_total_credited + 0.01 and deco_active_stage ~= nil then
        if depth_meters >= deco_active_stage.low then
            deco_stop_rearm_required = false
        end
        if not deco_stop_rearm_required and depth_meters < deco_active_stage.low - 0.3
            and deco_ascent_rate > 0.05 then
            deco_premature_violation_active = true
        elseif depth_meters >= deco_active_stage.low then
            deco_premature_violation_active = false
        end
    end
    deco_update_stop_violation(elapsed, depth_meters)
end

local function dive_computer_format_duration(seconds)
    if type(seconds) ~= "number" or seconds ~= seconds or seconds < 0.0 then
        return "--:--"
    end
    local whole_seconds = math.floor(seconds)
    return string.format("%02d:%02d", math.floor(whole_seconds / 60), whole_seconds % 60)
end


-- Persistent statistics and individual history. Only this script writes storage.
local MIN_LOGGED_DIVE_SECONDS = 180
local history = { enabled = false, root = nil, store = nil, session = nil, surface = 0,
    wait_surface = false, cold = nil, generation = 0, sent = -1, checkpoint = 0, retry = 0 }
local dive_stats_global = { max_depth_m = 0, longest_dive_s = 0, max_distance_m = 0,
    total_underwater_s = 0, total_distance_m = 0, dive_count = 0 }
local dive_stats_current = { max_depth_m = 0, underwater_s = 0, distance_m = 0 }
local dive_stats_last = { max_depth_m = 0, underwater_s = 0, distance_m = 0 }
local dive_stats_active = false
local dive_stats_previous_position = nil
local dive_stats_storage_writable = false
local function dive_stats_number(v)
    return type(v) == "number" and v == v and v >= 0 and v < 1000000000000
end
local function dive_stats_eligible(seconds)
    -- Absorb floating-point accumulation error at the 180-second boundary.
    return seconds >= MIN_LOGGED_DIVE_SECONDS - 0.0000001
end
local function history_clock()
    local ok, stamp = pcall(vise.time.now)
    if not ok or not dive_stats_number(stamp) or stamp < 946684800 or stamp > 4102444800 then return nil end
    local valid, fields = pcall(vise.time.date, "!*t", stamp)
    if not valid or type(fields) ~= "table" or type(fields.year) ~= "number"
        or fields.year < 2000 or fields.year > 2100 then return nil end
    local round_ok, round = pcall(vise.time.now, fields)
    local format_ok, formatted = pcall(vise.time.date, "%d.%m.%Y %H:%M", stamp)
    if not round_ok or type(round) ~= "number" or math.abs(round-stamp) > 1
        or not format_ok or type(formatted) ~= "string" or not formatted:match("^%d%d%.%d%d%.%d%d%d%d %d%d:%d%d$") then return nil end
    return stamp
end
do
    local ok, mod = pcall(require, "realistic_diving_dive_history_store")
    if ok and type(mod) == "table" then
        history.store = mod
        history.separate_checkpoints = type(mod.checkpoint_read) == "function"
            and type(mod.checkpoint_write) == "function" and type(mod.checkpoint_clear) == "function"
        local schema_ok, reset_schema = pcall(require, "realistic_diving_dive_preferences")
        local recovery_ok, recovered, recovery_error = false, false, "schema indisponible"
        if schema_ok and type(reset_schema) == "table" then
            recovery_ok, recovered, recovery_error = pcall(mod.recover_reset, reset_schema)
        end
        history.reset_blocked = not recovery_ok or recovered ~= true
        local opened, root, original, err = false, nil, nil, recovery_error
        if not history.reset_blocked then
            opened, root, original, err = pcall(mod.open)
        end
        if opened and root then
            history.root, history.enabled = root, true
            for k, v in pairs(dive_stats_global) do
                local value = root.global[k]
                if not dive_stats_number(value) then history.enabled = false break end
                dive_stats_global[k] = value
            end
            if type(root.last_dive) == "table" then
                for k, v in pairs(dive_stats_last) do
                    if dive_stats_number(root.last_dive[k]) then dive_stats_last[k] = root.last_dive[k] end
                end
            end
            dive_stats_current = mod.copy(dive_stats_last)
            if history.enabled and original and original.version == 1 then
                local migrated, why = mod.write(root, {}, "migrate-v2", true)
                if migrated then history.root = migrated
                else history.enabled = false; pcall(vise.log, "Dive history migration: " .. tostring(why)) end
            end
        else
            pcall(vise.log, "Dive history: " .. tostring(err or root))
        end
    else
        pcall(vise.log, "Dive history module unavailable: " .. tostring(mod))
    end
    dive_stats_storage_writable = history.enabled
end
-- Preferences are independent of dive statistics and never gate gameplay.
local dive_preferences = { value = nil, schema = nil, store = history.store, writable = false, display = require("realistic_diving_dive_display") }
do
    local initialized, init_error = pcall(function()
        local loaded, schema = pcall(require, "realistic_diving_dive_preferences")
        if loaded and type(schema) == "table" then
            dive_preferences.schema = schema
            dive_preferences.value = schema.defaults()
            if not history.reset_blocked and dive_preferences.store and type(dive_preferences.store.preferences_open) == "function" then
                local ok, value, why = pcall(dive_preferences.store.preferences_open, schema)
                if ok and value then
                    dive_preferences.value, dive_preferences.writable = value, true
                else
                    pcall(vise.log, "Dive preferences: " .. tostring(if ok then why else value))
                end
            else
                pcall(vise.log, "Dive preferences: storage manager unavailable")
            end
        else
            pcall(vise.log, "Dive preferences module unavailable: " .. tostring(schema))
        end
    end)
    if not initialized then
        dive_preferences.writable = false
        pcall(vise.log, "Dive preferences initialization: " .. tostring(init_error))
    end
end

function dive_preferences.save(candidate)
    if not dive_preferences.writable then return false, "stockage des preferences indisponible" end
    local ok, value, why = pcall(dive_preferences.store.preferences_write,
        dive_preferences.schema, dive_preferences.value, candidate)
    if not ok or not value then return false, if ok then why else "erreur de sauvegarde" end
    dive_preferences.value = value
    return true
end

function dive_preferences.reset(confirmed)
    if not dive_preferences.writable then return false, "stockage des preferences indisponible" end
    local ok, value, why = pcall(dive_preferences.store.preferences_reset,
        dive_preferences.schema, dive_preferences.value, confirmed)
    if not ok or not value then return false, if ok then why else "erreur de sauvegarde" end
    dive_preferences.value = value
    return true
end

do
    local ok, hot = pcall(vise.hot.take)
    local root = history.root
    if history.enabled and root then
        if ok and type(hot) == "table" and (hot.epoch or 0) == (root.reset_epoch or 0)
            and type(hot.meta) == "table"
            and hot.meta.id == root.next_id and type(hot.profile) == "table"
            and dive_stats_number(hot.profile.underwater_s) then
            history.session, dive_stats_current, dive_stats_active = hot.meta, hot.profile, true
        elseif history.separate_checkpoints then
            local checkpoint, why = history.store.checkpoint_read(root)
            if why then
                history.enabled, dive_stats_storage_writable = false, false
                pcall(vise.log, "Dive history recovery: " .. tostring(why))
            elseif checkpoint then
                history.cold = { meta = checkpoint.meta, profile = checkpoint.profile }
                history.wait_surface = true
            elseif type(root.active_log) == "table" and type(root.active_dive) == "table" then
                -- Resume checkpoints written by older versions.
                history.cold = { meta = root.active_log, profile = root.active_dive }
                history.wait_surface = true
            else
                history.store.checkpoint_clear(root)
            end
        elseif type(root.active_log) == "table" and type(root.active_dive) == "table" then
            history.cold = { meta = root.active_log, profile = root.active_dive }
            history.wait_surface = true
        end
    end
end
local function dive_stats_save(active_stats)
    if not history.enabled or not history.root or not active_stats or not history.session then return false end
    local meta = history.session
    if not meta.checkpoint_token then meta.checkpoint_token = history.root.revision + 1 end
    local saved, why
    if history.separate_checkpoints then
        saved, why = history.store.checkpoint_write(history.root, active_stats, meta)
    else
        local root
        root, why = history.store.write(history.root, {global=dive_stats_global, last_dive=dive_stats_last,
            active_dive=active_stats, active_log=meta}, "checkpoint", false)
        if root then history.root, saved = root, true end
    end
    if not saved then
        if history.last_error ~= why then pcall(vise.log, "Dive history save: " .. tostring(why)); history.last_error = why end
        return false
    end
    history.last_error = nil
    if history.size_revision ~= history.root.revision then
        history.size_revision = history.root.revision
        history.size_estimate = history.store.estimate(history.root)
    end
    local bytes = history.size_estimate
    if bytes and bytes >= 49152 and not history.warn64 then
        history.warn64 = true
        pcall(vise.log, "Dive history: estimated storage above 48 KiB; default 64 KiB installations may fill soon")
    end
    if bytes and bytes >= 786432 and not history.warn_full then
        history.warn_full = true
        pcall(vise.log, "Dive history: estimated storage above 75% of 1 MiB; archive expansion needed")
    end
    return true
end
function history.finish(profile, meta)
    if not history.enabled or not history.root or type(meta) ~= "table" then return false end
    local root = history.root
    if meta.id ~= root.next_id then
        pcall(vise.log, "Dive history: session ID mismatch; writes suspended")
        history.enabled = false
        return false
    end
    local global, last, records, next_id = dive_stats_global, dive_stats_last, root.history, root.next_id
    local eligible = dive_stats_eligible(profile.underwater_s)
    if eligible then
        global = history.store.copy(dive_stats_global)
        global.max_depth_m = math.max(global.max_depth_m, profile.max_depth_m)
        global.longest_dive_s = math.max(global.longest_dive_s, profile.underwater_s)
        global.max_distance_m = math.max(global.max_distance_m, profile.distance_m)
        global.total_underwater_s += profile.underwater_s
        global.total_distance_m += profile.distance_m
        global.dive_count += 1
        last, records, next_id = profile, history.store.copy(root.history), root.next_id + 1
        table.insert(records, history.store.encode(meta.id, profile, meta))
    end
    local next_root, why = history.store.write(root, { global = global, last_dive = last,
        history = records, next_id = next_id, active_dive = false, active_log = false,
        checkpoint_closed = meta.checkpoint_token or root.checkpoint_closed },
        (eligible and "finish:" or "discard:") .. tostring(meta.id), true)
    if not next_root then
        if history.last_error ~= why then pcall(vise.log, "Dive history finish: " .. tostring(why)); history.last_error = why end
        return false
    end
    history.root, history.last_error = next_root, nil
    if history.separate_checkpoints and meta.checkpoint_token and not history.store.checkpoint_clear(next_root) then
        pcall(vise.log, "Dive history: closed checkpoint cleanup deferred")
    end
    dive_stats_global, dive_stats_last, dive_stats_current = global, last, last
    dive_stats_active, dive_stats_previous_position = false, nil
    history.session, history.cold, history.pending = nil, nil, false
    history.surface, history.checkpoint = 0, 0
    if eligible then history.generation += 1 end
    return true
end
function history.delete(id)
    if not history.enabled or not history.root then return false, "stockage indisponible" end
    local records, found = {}, false
    for _, r in ipairs(history.root.history) do
        if r[1] == id then found = true else table.insert(records, r) end
    end
    if not found then return false, "fiche introuvable" end
    local next_root, why = history.store.write(history.root, { history = records }, "delete:" .. tostring(id), true)
    if not next_root then return false, why end
    history.root, history.generation = next_root, history.generation + 1
    return true
end
function history.set_favorite(id, favorite)
    if not history.enabled or not history.root then return false, "stockage indisponible" end
    if type(favorite) ~= "boolean" then return false, "statut invalide" end
    local records = history.store.copy(history.root.history)
    local found = false
    for i, r in ipairs(records) do
        if r[1] == id then
            found = true
            if (r[12] == true) == favorite then return true end
            local updated = history.store.copy(r)
            updated[12] = favorite
            records[i] = updated
            break
        end
    end
    if not found then return false, "fiche introuvable" end
    local operation = "favorite:" .. tostring(id) .. ":" .. tostring(favorite)
    local next_root, why = history.store.write(history.root, { history = records }, operation, true)
    if not next_root then return false, why end
    history.root, history.generation = next_root, history.generation + 1
    return true
end
local function custom_log(message)
    pcall(vise.log, "[DIVE LOG CUSTOM] " .. message)
end
-- The VISE Luau runtime does not expose utf8.len. Validate Unicode scalar
-- sequences locally, including overlong encodings and surrogate values.
local function custom_text_length(s, limit)
    if type(s) ~= "string" or #s > limit*4 then return nil end
    local i, count = 1, 0
    while i <= #s do
        local a = string.byte(s, i)
        local width
        if a < 128 then
            if a < 32 or a == 127 then return nil end
            width = 1
        elseif a >= 194 and a <= 223 then width = 2
        elseif a >= 224 and a <= 239 then width = 3
        elseif a >= 240 and a <= 244 then width = 4
        else return nil end
        if i+width-1 > #s then return nil end
        for j=1,width-1 do
            local b = string.byte(s, i+j)
            if b < 128 or b > 191 then return nil end
        end
        if width > 1 then
            local b = string.byte(s, i+1)
            if (a == 224 and b < 160) or (a == 237 and b > 159)
                or (a == 240 and b < 144) or (a == 244 and b > 143) then return nil end
        end
        count += 1
        if count > limit then return nil end
        i += width
    end
    return count
end
function history.set_custom(id, name, note)
    custom_log("start id=" .. tostring(id))
    if not dive_stats_storage_writable or not history.enabled or not history.root then
        custom_log("stage=storage unavailable")
        return false, "stockage indisponible"
    end
    local name_len, note_len = custom_text_length(name, 32), custom_text_length(note, 250)
    custom_log("validation name_chars=" .. tostring(name_len) .. " note_chars=" .. tostring(note_len))
    if name_len == nil or note_len == nil then return false, "texte invalide" end
    if string.match(name, "^%s*$") then name = "" end
    local records = history.store.copy(history.root.history)
    local found = false
    for i, r in ipairs(records) do
        if r[1] == id then
            local updated = history.store.copy(r)
            updated[16], updated[17] = if name == "" then false else name, if note == "" then false else note
            records[i], found = updated, true
            break
        end
    end
    if not found then custom_log("stage=lookup not found"); return false, "fiche introuvable" end
    custom_log("stage=write revision=" .. tostring(history.root.revision))
    local called, next_root, why, bytes = pcall(history.store.write, history.root,
        { history = records }, "custom:" .. tostring(id), true)
    if not called then
        custom_log("stage=write exception_type=" .. type(next_root))
        return false, "ecriture impossible"
    end
    if not next_root then
        local reason = if why == "capacite maximale atteinte" then "capacity"
            elseif why == "verification impossible; recharger le script" then "verification"
            elseif why == "ecritures suspendues; recharger le script" then "blocked"
            elseif why == "ecriture refusee ou incertaine" then "write"
            else "other"
        custom_log("stage=write failed reason=" .. reason)
        return false, why
    end
    history.root, history.generation = next_root, history.generation + 1
    custom_log("stage=verified revision=" .. tostring(next_root.revision) .. " estimated_bytes=" .. tostring(bytes))
    return true
end
function history.observe()
    local m = history.session
    if not m then return end
    if deco_active then
        m.required = math.max(m.required or 0, deco_total_required)
        m.credited = math.max(m.credited or 0, deco_total_credited)
        m.stage_seen = m.stage_seen or {}
        for _, stop in ipairs(deco_stops) do
            local key = stop.history_key
            local credit = deco_stage_history[key] or 0
            if stop.remaining > 0.01 or credit > 0.01 then
                m.stage_seen[key] = (m.stage_seen[key] or false) or (credit > 0.01 and stop.remaining <= 0.01)
            end
        end
        local total, done = 0, 0
        for _, complete in pairs(m.stage_seen) do total += 1; if complete then done += 1 end end
        m.stops, m.done = total, done
    end
    local flags = m.incidents or 0
    if deco_speed_state ~= "CALME" then flags = bit32.bor(flags, 1) end
    if deco_stop_violation_active then flags = bit32.bor(flags, 2) end
    if deco_surface_violation_active then flags = bit32.bor(flags, 4) end
    m.incidents = flags
end
local stats_cache_depth, stats_cache_seconds, stats_cache_distance, stats_cache_speed, stats_cache_units
local function dive_stats_refresh_cache()
    local current = dive_stats_current
    local units = dive_preferences.value and dive_preferences.value.units
    local display = dive_preferences.display
    if stats_cache_depth ~= current.max_depth_m or stats_cache_units ~= units then
        dive_computer_cache.stat_max_depth = display.depth(current.max_depth_m, units)
        stats_cache_depth = current.max_depth_m
    end
    local seconds = math.floor(current.underwater_s)
    if stats_cache_seconds ~= seconds then
        dive_computer_cache.stat_immersion = dive_computer_format_duration(seconds)
        stats_cache_seconds = seconds
    end
    if stats_cache_distance ~= current.distance_m or stats_cache_units ~= units then
        dive_computer_cache.stat_distance = display.distance(current.distance_m, units, 1)
        stats_cache_distance = current.distance_m
    end
    local speed = if current.underwater_s > 0 then current.distance_m / current.underwater_s else 0
    if stats_cache_speed ~= speed or stats_cache_units ~= units then
        dive_computer_cache.stat_average_speed = display.speed(speed, units)
        stats_cache_speed = speed
    end
    stats_cache_units = units
end
local function dive_stats_update(dt)
    if not history.enabled then return end
    dt = math.max(0, dt)
    local surfaced = stats_underwater_state == false
    if surfaced then history.surface += dt else history.surface = 0 end
    if history.cold then
        history.retry += dt
        if history.retry < 5 and history.cold_attempted then return end
        history.retry, history.cold_attempted = 0, true
        local cold = history.cold
        if not history.finish(cold.profile, cold.meta) then return end
    end
    if history.wait_surface then
        if history.surface >= 2 then history.wait_surface = false end
        return
    end
    if history.pending then
        history.retry += dt
        if history.retry < 5 then return end
        history.retry = 0
        if not history.finish(dive_stats_current, history.session) then return end
    end
    local raw_measuring = diving_detected and stats_underwater_state == true and equipment.raw == true
    if history.provisional and not raw_measuring then
        history.session, history.provisional = nil, false
        dive_stats_active, dive_stats_previous_position = false, nil
    end
    local measuring = raw_measuring and equipment.state == true
    if history.provisional and measuring then
        history.provisional, dive_stats_active = false, true
    end
    if not history.session and raw_measuring then
        local stamp = history_clock()
        if not stamp and not history.clock_warned then
            history.clock_warned = true
            pcall(vise.log, "Dive history: civil clock unavailable")
        end
        history.session = { id = history.root.next_id, character = equipment.character,
            checkpoint_token = history.root.revision + 1,
            started = stamp or false, incidents = 0, start_xyz = false, deep_xyz = false, end_xyz = false }
        dive_stats_current = { max_depth_m = 0, underwater_s = 0, distance_m = 0 }
        history.provisional = not measuring
        dive_stats_active, dive_stats_previous_position = measuring, nil
        history.checkpoint = 0
    end
    if history.session then
        local m = history.session
        if raw_measuring then
            dive_stats_current.underwater_s += dt
            if depth_available and (not m.depth_seen or depth_meters > dive_stats_current.max_depth_m) then
                m.depth_seen = true
                dive_stats_current.max_depth_m = depth_meters
                m.deep_xyz = false
            end
            if player_position_available then
                if not m.start_xyz then
                    m.start_xyz = history.store.xyz(player_position_x, player_position_y, player_position_z)
                end
                if depth_available and not m.deep_xyz and depth_meters >= dive_stats_current.max_depth_m then
                    m.deep_xyz = history.store.xyz(player_position_x, player_position_y, player_position_z)
                end
                if not m.end_xyz or m.end_xyz == m.start_xyz or m.end_xyz == m.deep_xyz then m.end_xyz = {} end
                m.end_xyz[1], m.end_xyz[2], m.end_xyz[3] = math.round(player_position_x * 100),
                    math.round(player_position_y * 100), math.round(player_position_z * 100)
                if dive_stats_previous_position then
                    local dx = player_position_x - dive_stats_previous_position.x
                    local dy = player_position_y - dive_stats_previous_position.y
                    local dz = player_position_z - dive_stats_previous_position.z
                    dive_stats_current.distance_m += math.sqrt(dx*dx + dy*dy + dz*dz)
                    m.distance_seen = true
                end
                if not dive_stats_previous_position then dive_stats_previous_position = {} end
                dive_stats_previous_position.x, dive_stats_previous_position.y, dive_stats_previous_position.z =
                    player_position_x, player_position_y, player_position_z
            else dive_stats_previous_position = nil end
        else dive_stats_previous_position = nil end
        if history.surface >= 2 then
            if not history.finish(dive_stats_current, m) then history.pending, history.retry = true, 0 end
        elseif not history.provisional then
            history.checkpoint += dt
            if history.checkpoint >= 15 then history.checkpoint = 0; dive_stats_save(dive_stats_current) end
        end
    end
end
if vise.hot and type(vise.hot.keep) == "function" then
    pcall(vise.hot.keep, function()
        if history.enabled and history.root and history.session and dive_stats_active then
            return { meta = history.session, profile = dive_stats_current, epoch = history.root.reset_epoch or 0 }
        end
        return nil
    end)
end

local function dive_computer_refresh_cache()
    dive_computer_cache.current_depth = if depth_available
        then dive_preferences.display.depth(depth_meters, dive_preferences.value and dive_preferences.value.units)
        else "INDISPONIBLE"
    dive_computer_cache.max_depth = if deco_active
        then dive_preferences.display.depth(deco_max_depth, dive_preferences.value and dive_preferences.value.units)
        else "--"
    dive_computer_cache.immersion = if deco_active
        then dive_computer_format_duration(deco_underwater_seconds)
        else "00:00"

    local remaining = math.max(0.0, deco_total_required - deco_total_credited)
    if remaining > 0.01 then
        dive_computer_cache.decompression = dive_computer_format_duration(remaining)
        if deco_active_stage ~= nil then
            dive_computer_cache.next_stop = dive_preferences.display.stop(deco_active_stage.low,
                deco_active_stage.high, dive_preferences.value and dive_preferences.value.units)
        else
            dive_computer_cache.next_stop = "EN ATTENTE"
        end
    else
        dive_computer_cache.decompression = "AUCUNE"
        dive_computer_cache.next_stop = "AUCUN"
    end

    if #compensation_queue > 0 then
        dive_computer_cache.equalization = "ÉGALISATION REQUISE"
        dive_computer_cache.equalization_ok = false
    else
        dive_computer_cache.equalization = "ÉGALISATION OK"
        dive_computer_cache.equalization_ok = true
    end

    dive_computer_cache.ascent_ok = deco_speed_state == "CALME"
    local ascent_label = "NORMALE"
    if deco_speed_state == "CALME" then
        if deco_ascent_rate > 0.0 then
            ascent_label = "DOUCE"
        end
    elseif deco_speed_state == "REMONTÉE RAPIDE" then
        ascent_label = "RAPIDE"
    elseif deco_speed_state == "REMONTÉE DANGEREUSE"
        or deco_speed_state == "SANCTION THÉORIQUE" then
        ascent_label = "DANGER"
    end
    dive_computer_cache.ascent = ascent_label
    dive_computer_cache.speed = "VITESSE : " .. dive_preferences.display.speed(math.abs(deco_ascent_rate), dive_preferences.value and dive_preferences.value.units)
end

-- OCEAN PRO artwork is optional. The HUD keeps its primitive fallback.
local ocean_pro_retry = {}
local ocean_pro_hud_frame = 0
local ocean_pro_labels = require("realistic_diving_ocean_pro_labels")
local ocean_strings = require("realistic_diving_dive_ui_strings")
local ocean_lettering = require("realistic_diving_dive_ui_atlas")
local ocean_pro_text_metrics, ocean_pro_text_w, ocean_pro_text_h = {}, 0, 0

local function dive_computer_draw_hud()
    if not dive_computer_visible then return end

    pcall(function()
        ocean_pro_hud_frame += 1
        local viewport_w, viewport_h = vise.ui.viewport_size()
        if type(viewport_w) ~= "number" or type(viewport_h) ~= "number"
            or viewport_w <= 0 or viewport_h <= 0 then
            viewport_w, viewport_h = 1920, 1080
        end
        local requested_scale = (dive_preferences.value and dive_preferences.value.computer_scale or 100) / 100
        local scale = math.min(requested_scale, math.max(1, viewport_w-48)/470, math.max(1, viewport_h-24)/420)
        local panel_w = 470 * scale
        local panel_h = 420 * scale
        local panel_x = math.max(24, viewport_w - panel_w - 24)
        local panel_y = math.max(12, math.min(math.floor(viewport_h * 0.10), viewport_h - panel_h - 12))
        local cyan = {0.02, 0.92, 0.96, 1}
        local white = {0.93, 0.98, 1.0, 1}
        local muted = {0.67, 0.81, 0.87, 1}
        local green = {0.20, 0.94, 0.55, 1}
        local orange = {1.0, 0.69, 0.13, 1}
        local red = {1.0, 0.30, 0.26, 1}
        local dark = {0.012, 0.045, 0.085, 0.88}
        local track = {0.06, 0.20, 0.26, 0.95}

        local function rect(x, y, w, h, c, radius)
            if w <= 0 or h <= 0 then return end
            vise.ui.draw_rect(panel_x+x*scale, panel_y+y*scale, w*scale, h*scale,
                c[1], c[2], c[3], c[4], (radius or 0)*scale)
        end
        local function line(x1, y1, x2, y2, c, thickness)
            vise.ui.draw_line(panel_x+x1*scale, panel_y+y1*scale,
                panel_x+x2*scale, panel_y+y2*scale, c[1], c[2], c[3], c[4], (thickness or 1)*scale)
        end
        if ocean_pro_text_w ~= viewport_w or ocean_pro_text_h ~= viewport_h then
            ocean_pro_text_metrics, ocean_pro_text_w, ocean_pro_text_h = {}, viewport_w, viewport_h
        end
        local function metrics(s)
            local m = ocean_pro_text_metrics[s]
            if not m then
                local w, h = vise.ui.measure_text(s)
                m = {w=if type(w) == "number" and w > 0 then w else #s*8,
                     h=if type(h) == "number" and h > 0 then h else 16}
                ocean_pro_text_metrics[s] = m
            end
            return m
        end
        local function text_width(s)
            s = ocean_strings.text(s,dive_preferences.value and dive_preferences.value.language)
            local m = metrics(s)
            return if scale == 1 or ocean_pro_labels[s] then m.w else m.w/scale
        end
        local function text(s, x, y, c, centered)
            local original = s
            local language = dive_preferences.value and dive_preferences.value.language or "fr"
            s = ocean_strings.text(s,language)
            local label = ocean_pro_labels[original]
            local translated = s ~= original
            local letters = ocean_lettering[language] and ocean_lettering[language][s]
            -- Limit headings to their own cards. Numeric values use the segmented renderer.
            local limit = if y == 62 then (if x < 235 then 185 else 195)
                elseif y == 151 then (if x == 177 then 236 elseif x == 235 then 390 else nil)
                elseif y == 210 or y == 306 or y == 124 or y == 271 then 190
                elseif y == 59 then 390 else nil
            local m = metrics(s)
            local available = if limit then limit*scale else math.huge
            if label and ((scale ~= 1 and not translated) or (translated and letters) or m.w > available) then
                local ratio = if translated and letters then letters[4]/letters[3] else label.ratio
                local width = math.min(m.w,limit or math.huge)
                local height = width*ratio
                local px = if centered then x-width/2 else x
                local py = y + math.max(0, (m.h-height)/2)
                local key = "label_"..language.."_"..label.file
                local folder = if translated then language.."/" else ""
                if (not translated or letters) and (not ocean_pro_retry[key] or ocean_pro_hud_frame >= ocean_pro_retry[key]) then
                    local ok, drawn = pcall(vise.ui.draw_image, "realistic_diving_assets/ocean_pro/labels/"..folder..label.file,
                        panel_x+px*scale, panel_y+py*scale, width*scale, height*scale, c[1],c[2],c[3],c[4])
                    if ok and drawn == true then ocean_pro_retry[key] = nil return end
                    ocean_pro_retry[key] = ocean_pro_hud_frame + 300
                end
                -- Native text cannot be scaled. Use a concise localized label if needed.
                local short = {
                    fr={["DISTANCE SOUS L’EAU"]="DISTANCE",["TEMPS D’IMMERSION"]="DURÉE",
                        ["PROFONDEUR MAX."]="PROF. MAX.",["PROFONDEUR"]="PROF.",
                        ["DÉCOMPRESSION"]="DÉCOMP.",["PROCHAIN PALIER"]="PALIER",
                        ["TEMPS TOTAL"]="DURÉE",["VITESSE MOYENNE"]="VIT. MOY.",["ÉGALISATION REQUISE"]="ÉGALISER",
                        ["ÉGALISATION EN COURS"]="ÉGALISATION",["STATISTIQUES DE LA PLONGÉE"]="STATISTIQUES"},
                    en={["DISTANCE SOUS L’EAU"]="DIVE DIST.",["DÉCOMPRESSION"]="DECOMP.",
                        ["PROCHAIN PALIER"]="NEXT STOP",["VITESSE MOYENNE"]="AVG. SPEED",
                        ["ÉGALISATION REQUISE"]="EQUALIZE",["STATISTIQUES DE LA PLONGÉE"]="DIVE STATS"},
                    de={["DISTANCE SOUS L’EAU"]="TAUCHWEG",["VITESSE MOYENNE"]="Ø TEMPO",
                        ["VITESSE"]="TEMPO",["TEMPS TOTAL"]="ZEIT",
                        ["DÉCOMPRESSION"]="DEKOMP.",["PROCHAIN PALIER"]="STOPP",
                        ["ÉGALISATION EN COURS"]="GLEICHE AUS",["ÉGALISATION REQUISE"]="AUSGLEICH",
                        ["STATISTIQUES DE LA PLONGÉE"]="TAUCHDATEN"},
                    it={["ÉGALISATION EN COURS"]="COMPENSANDO",["ÉGALISATION REQUISE"]="COMPENSA",
                        ["DISTANCE SOUS L’EAU"]="DIST. SUB",["TEMPS D’IMMERSION"]="TEMPO SUB",
                        ["DÉCOMPRESSION"]="DECOMP.",["PROCHAIN PALIER"]="SOSTA",["PROFONDEUR"]="PROF.",
                        ["VITESSE MOYENNE"]="VEL. MEDIA",["TEMPS TOTAL"]="TEMPO TOT.",
                        ["STATISTIQUES DE LA PLONGÉE"]="STAT. IMMERSIONE"},
                    es={["ÉGALISATION EN COURS"]="COMPENSANDO",["ÉGALISATION REQUISE"]="COMPENSAR",
                        ["TEMPS D’IMMERSION"]="TIEMPO",["DISTANCE SOUS L’EAU"]="DIST. BUCEO",
                        ["DÉCOMPRESSION"]="DESCOMP.",["PROCHAIN PALIER"]="PARADA",["PROFONDEUR"]="PROF.",
                        ["VITESSE MOYENNE"]="VEL. MEDIA",["TEMPS TOTAL"]="TIEMPO",
                        ["STATISTIQUES DE LA PLONGÉE"]="ESTAD. BUCEO"},
                    ["pt-BR"]={["DISTANCE SOUS L’EAU"]="DIST. SUB",["TEMPS D’IMMERSION"]="TEMPO SUB",
                        ["PROFONDEUR"]="PROFUND.",["DÉCOMPRESSION"]="DESCOMP.",
                        ["PROCHAIN PALIER"]="PARADA",["VITESSE MOYENNE"]="VEL. MÉDIA",
                        ["TEMPS TOTAL"]="TEMPO TOT.",["ÉGALISATION REQUISE"]="EQUALIZAR",
                        ["STATISTIQUES DE LA PLONGÉE"]="ESTAT. MERGULHO"}
                }
                if m.w > available and short[language] and short[language][original] then
                    s = short[language][original]
                    m = metrics(s)
                end
                local px_native = if centered then x-m.w/(2*scale) else x
                vise.ui.draw_text(panel_x+px_native*scale, panel_y+y*scale, s, c[1],c[2],c[3],c[4])
                return
            end
            local px = if centered then x - text_width(s)*0.5 else x
            vise.ui.draw_text(panel_x+px*scale, panel_y+y*scale, s, c[1], c[2], c[3], c[4])
        end
        local function image(name, x, y, w, h, c)
            local path = "realistic_diving_assets/ocean_pro/ocean_pro_" .. name .. ".png"
            if ocean_pro_retry[name] and ocean_pro_hud_frame < ocean_pro_retry[name] then return false end
            local ok, drawn = pcall(vise.ui.draw_image, path, panel_x+x*scale, panel_y+y*scale,
                w*scale, h*scale, c[1], c[2], c[3], c[4])
            if ok and drawn == true then ocean_pro_retry[name] = nil return true end
            ocean_pro_retry[name] = ocean_pro_hud_frame + 300
            return false
        end
        local function card(x, y, w, h, border)
            rect(x, y, w, h, border or cyan, 8)
            rect(x+1, y+1, w-2, h-2, dark, 7)
        end
        local function bar(x, y, w, h, fraction, color)
            rect(x, y, w, h, track, h*0.5)
            local filled = (w-2)*math.clamp(fraction, 0, 1)
            if filled > 0 then rect(x+1, y+1, filled, h-2, color, (h-2)*0.5) end
        end
        local function icon(name, x, y, size)
            if image(name, x, y, size, size, cyan) then return end
            -- Small line symbols remain recognizable without the PNGs.
            local cx, cy = x+size*0.5, y+size*0.5
            if name == "up" or name == "down" or name == "depth" then
                local sign = if name == "up" then -1 else 1
                line(cx, cy-sign*size*0.34, cx, cy+sign*size*0.32, cyan, 2)
                line(cx, cy+sign*size*0.32, cx-size*0.23, cy+sign*size*0.08, cyan, 2)
                line(cx, cy+sign*size*0.32, cx+size*0.23, cy+sign*size*0.08, cyan, 2)
            elseif name == "timer" or name == "speed" then
                rect(cx-size*0.33, cy-size*0.30, size*0.66, size*0.66, cyan, size*0.3)
                rect(cx-size*0.27, cy-size*0.24, size*0.54, size*0.54, dark, size*0.25)
                line(cx, cy+size*0.08, cx+size*0.17, cy-size*0.12, cyan, 2)
            else
                line(x+size*0.12, cy, x+size*0.88, cy, cyan, 2)
                line(x+size*0.12, cy, x+size*0.30, cy-size*0.20, cyan, 2)
                line(x+size*0.88, cy, x+size*0.70, cy+size*0.20, cyan, 2)
            end
        end

        local segments = {
            ["0"]="abcdef", ["1"]="bc", ["2"]="abged", ["3"]="abgcd", ["4"]="fbgc",
            ["5"]="afgcd", ["6"]="afgecd", ["7"]="abc", ["8"]="abcdefg", ["9"]="abcdfg",
        }
        local function digits_width(s, h)
            local width = 0
            for i=1,#s do
                local ch = string.sub(s,i,i)
                width += if ch == "." or ch == "," or ch == ":" then h*0.11 else h*0.57
                if i < #s then width += h*0.09 end
            end
            return width
        end
        local function digits(s, left, y, h, color)
            local w, t, gap = h*0.57, h*0.075, h*0.09
            local x = left
            for i=1,#s do
                local ch = string.sub(s,i,i)
                if ch == "." or ch == "," then
                    rect(x, y+h-t, h*0.11, t, color, t*0.4)
                    if ch == "," then rect(x+h*0.025,y+h,h*0.055,t*0.7,color,t*0.25) end
                    x += h*0.11+gap
                elseif ch == ":" then
                    rect(x, y+h*0.30, t, t, color, t*0.4)
                    rect(x, y+h*0.67, t, t, color, t*0.4)
                    x += h*0.11+gap
                elseif ch == "-" then
                    rect(x+t, y+h*0.5-t*0.5, w-2*t, t, color, t*0.4)
                    x += w+gap
                else
                    local half = h*0.5
                    local shapes = {
                        a={x+t,y,w-2*t,t}, b={x+w-t,y+t,t,half-1.5*t},
                        c={x+w-t,y+half+0.5*t,t,half-1.5*t},
                        d={x+t,y+h-t,w-2*t,t}, e={x,y+half+0.5*t,t,half-1.5*t},
                        f={x,y+t,t,half-1.5*t}, g={x+t,y+half-t*0.5,w-2*t,t},
                    }
                    local active = segments[ch] or ""
                    for j=1,#active do
                        local r = shapes[string.sub(active,j,j)]
                        if r then rect(r[1],r[2],r[3],r[4],color,t*0.4) end
                    end
                    x += w+gap
                end
            end
        end
        local function number_group(s, unit, cx, y, h, max_w, color, below)
            if not s or not string.match(s, "^[%d%.:%-]+$") then
                text(s or "--", cx, y+h*0.3, color, true)
                return
            end
            if dive_preferences.value and dive_preferences.value.language ~= "en" then
                s = string.gsub(s, "%.", ",")
            end
            local unit_w = if unit and not below then text_width(unit)+6 else 0
            local width = digits_width(s, h)
            if width+unit_w > max_w then
                h *= math.max(0.15, (max_w-unit_w)/width)
                width = digits_width(s, h)
            end
            local left = cx-(width+unit_w)*0.5
            digits(s, left, y, h, color)
            if unit then
                if below then text(unit, cx, y+h+1, color, true)
                else text(unit, left+width+6, y+h*0.48, color, false) end
            end
        end

        if not image("frame", 0, 0, 470, 420, {1,1,1,1}) then
            rect(0, 0, 470, 420, cyan, 12)
            rect(2, 2, 466, 416, {0.012,0.035,0.065,0.98}, 11)
            text("LEONIDA", 90, 25, white, true)
            line(21, 50, 449, 50, cyan, 1.5)
            text("OCEAN PRO", 235, 404, muted, true)
        end
        text("DIVE COMPUTER", 270, 25, cyan, true)
        text(tostring(dive_computer_page) .. " / 2", 412, 25, cyan, true)

        if dive_computer_page == 1 then
            card(30, 58, 410, 84, {0.08,0.62,0.75,0.8})
            line(235, 64, 235, 136, cyan, 1)
            text("PROFONDEUR", 128, 62, muted, true)
            text("TEMPS D’IMMERSION", 342, 62, muted, true)
            local depth, depth_unit = string.match(dive_computer_cache.current_depth, "^(%d+%.?%d*) (%S+)$")
            if depth then number_group(depth, depth_unit, 128, 85, 45, 185, cyan, false)
            else text(dive_computer_cache.current_depth, 128, 99, muted, true) end
            number_group(dive_computer_cache.immersion, nil, 342, 85, 45, 187, white, false)

            local requested = #compensation_queue > 0
            local holding = requested and hold_elapsed > 0
            local eq_color = if holding then orange elseif requested then red else green
            local controller = dive_preferences.value and dive_preferences.value.controller
            local eq_text = if holding then "ÉGALISATION EN COURS"
                elseif requested then "ÉGALISATION REQUISE" else "ÉGALISATION OK"
            card(30, 147, 410, 53, eq_color)
            if requested then
                text(eq_text, 177, 151, eq_color, true)
                local ps = controller == "playstation"
                local left_key, right_key = if ps then "L2" else "LT", if ps then "R2" else "RT"
                local function trigger(key, x)
                    local ok, drawn = pcall(vise.ui.draw_image, "realistic_diving_assets/ocean_pro/hud/key_"..key..".png",
                        panel_x+x*scale, panel_y+150*scale, 24*scale, 24*scale,
                        eq_color[1],eq_color[2],eq_color[3],eq_color[4])
                    if not ok or drawn ~= true then text(key, x+12, 151, eq_color, true) end
                end
                trigger(left_key, 310)
                text("+", 345, 151, eq_color, true)
                trigger(right_key, 357)
            else text(eq_text, 235, 151, eq_color, true) end
            bar(53, 181, 364, 8, if requested then hold_elapsed / compensation_hold_seconds else 0, eq_color)

            card(21, 207, 210, 72, {0.08,0.62,0.75,0.8})
            card(239, 207, 210, 72, {0.08,0.62,0.75,0.8})
            text("DÉCOMPRESSION", 126, 210, muted, true)
            text("PROCHAIN PALIER", 344, 210, muted, true)
            local remaining = math.max(0, deco_total_required-deco_total_credited)
            local deco_color = if remaining > 0.01 then white else green
            number_group(dive_computer_cache.decompression, nil, 126, 231, 38, 190, deco_color, false)
            local lo, hi, stop_unit = string.match(dive_computer_cache.next_stop, "^(%d+%.?%d*)[^%d%.]+(%d+%.?%d*) (%S+)$")
            if lo and hi then number_group(lo .. "-" .. hi, stop_unit, 344, 231, 36, 190, orange, false)
            else text(dive_computer_cache.next_stop, 344, 238, if remaining > 0.01 then orange else muted, true) end

            local stage = deco_active_stage
            local fraction, stage_color = 0, track
            if remaining > 0.01 and stage then
                local credit = deco_stage_history[stage.history_key] or 0
                local total = credit + math.max(0, stage.remaining)
                fraction = if total > 0 then credit / total else 0
                local in_zone = depth_available and depth_meters >= stage.low and depth_meters <= stage.high
                stage_color = if deco_premature_violation_active or deco_surface_violation_active then red
                    elseif in_zone and not deco_stop_violation_active then cyan else orange
            elseif deco_total_required > 0 and remaining <= 0.01 then
                fraction, stage_color = 1, green
            end
            bar(53, 286, 364, 8, fraction, stage_color)

            card(21, 302, 210, 73, {0.08,0.62,0.75,0.8})
            card(239, 302, 210, 73, {0.08,0.62,0.75,0.8})
            text("REMONTÉE", 126, 306, muted, true)
            local status_color = if dive_computer_cache.ascent == "DANGER" then red
                elseif dive_computer_cache.ascent == "RAPIDE" then orange else green
            text(dive_computer_cache.ascent, 126, 332, status_color, true)
            text("VITESSE", 324, 306, muted, true)
            local speed, speed_unit = string.match(dive_computer_cache.speed, "^VITESSE : (%d+%.%d+) (%S+)$")
            number_group(speed or "--", speed_unit, 317, 330, 30, 118, white, false)
            if depth_available and math.abs(deco_ascent_rate) > 0.05 then
                icon(if deco_ascent_rate > 0 then "up" else "down", 382, 334, 24)
            end
            local level = math.clamp(math.abs(deco_ascent_rate)/DECO_ASCENT_DAMAGE_MPS, 0, 1)
            for i=1,7 do
                rect(414, 366-i*7, 15, 4, if i/7 <= level then cyan else track, 1)
            end
        elseif dive_computer_page == 2 then
            text("STATISTIQUES DE LA PLONGÉE", 235, 59, cyan, true)
            local function stat_card(x, y, name, title, value, unit, color, kind)
                card(x, y, 210, 140, {0.08,0.62,0.75,0.8})
                icon(name, x+90, y+5, 30)
                text(title, x+105, y+36, muted, true)
                local number
                if kind == "time" then number = string.match(value, "^(%d+:%d+)$")
                else
                    local actual_unit
                    number, actual_unit = string.match(value, "^(%d+%.?%d*) (%S+)$")
                    unit = actual_unit or unit
                end
                number_group(number or value, number and unit or nil, x+105, y+61, 44, 187, color, true)
            end
            stat_card(21, 88, "depth", "PROFONDEUR MAX.", dive_computer_cache.stat_max_depth, "m", cyan, "depth")
            stat_card(239, 88, "timer", "TEMPS TOTAL", dive_computer_cache.stat_immersion, nil, white, "time")
            stat_card(21, 235, "distance", "DISTANCE SOUS L’EAU", dive_computer_cache.stat_distance, "m", orange, "distance")
            stat_card(239, 235, "speed", "VITESSE MOYENNE", dive_computer_cache.stat_average_speed, "m/s", cyan, "speed")
        end

        line(47, 385, 40, 391, cyan, 2)
        line(40, 391, 47, 397, cyan, 2)
        line(423, 385, 430, 391, cyan, 2)
        line(430, 391, 423, 397, cyan, 2)
        for page=1,2 do
            local x = if page == 1 then 220 else 242
            rect(x, 387, 8, 8, cyan, 4)
            if page ~= dive_computer_page then rect(x+1.5, 388.5, 5, 5, dark, 2.5) end
        end
    end)
end


-- Equalization sound follows the existing request queue.
local pressure_sound_id = nil
local pressure_sound_retry = 0.0

local function stop_pressure_sound()
    if pressure_sound_id ~= nil then
        pcall(vise.audio.stop, pressure_sound_id)
        pressure_sound_id = nil
    end
    pressure_sound_retry = 0.0
end

local function update_pressure_sound(dt)
    if not diving_detected or #compensation_queue == 0 or not player_position_available then
        stop_pressure_sound()
        return
    end
    local ped = real_damage_get_player_ped()
    if ped == nil then
        stop_pressure_sound()
        return
    end
    local ok_dead, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    if not ok_dead or dead then
        stop_pressure_sound()
        return
    end

    -- Keep both the source and this script's listener at the player.
    pcall(vise.audio.listener, player_position_x, player_position_y, player_position_z, 0.0)
    if pressure_sound_id ~= nil then
        local ok_playing, playing = pcall(vise.audio.playing, pressure_sound_id)
        if ok_playing and not playing then
            pressure_sound_id = nil
        else
            pcall(vise.audio.move, pressure_sound_id, player_position_x, player_position_y, player_position_z)
            return
        end
    end
    pressure_sound_retry = math.max(0.0, pressure_sound_retry - math.max(0.0, dt))
    if pressure_sound_retry > 0.0 then
        return
    end
    local ok, id = pcall(vise.audio.play_at, "realistic_diving_assets/diving_pressure.wav",
        player_position_x, player_position_y, player_position_z, { volume = 0.25 })
    if ok and type(id) == "number" then
        pressure_sound_id = id
    else
        pressure_sound_retry = 1.0
    end
end

-- Visual consequences of verified health loss.
local diving_blur_profiles = {
    ascent = { strength = 0.50, duration = 10 },
    stop = { strength = 0.70, duration = 20 },
    surface = { strength = 0.90, duration = 40 },
}
local diving_blur_vars = {
    { name = "postfx_dof_fnumber", target = 1.4 },
    { name = "postfx_dof_override_fnumber_blend", target = 1.0 },
    { name = "postfx_dof_focus_distance", target = 0.30 },
    { name = "postfx_dof_override_focus_distance_blend", target = 1.0 },
}
for _, variable in ipairs(diving_blur_vars) do
    variable.hash = vise.joaat(variable.name)
end
local blur_set = "VISE::_SET_TIMECYCLE_VAR_OVERRIDE"
local blur_get = "VISE::_GET_TIMECYCLE_VAR"
local blur_clear = "VISE::_CLEAR_TIMECYCLE_VAR_OVERRIDE"
local blur_held = {}
local blur_seen = {}
local blur_active = nil
local blur_ped = nil
local blur_age = 0.0
local blur_strength = 0.0
local blur_start = 0.0

local function clear_diving_blur()
    for hash in pairs(blur_held) do
        pcall(vise.native.call, blur_clear, "u32->b", hash)
    end
    blur_held = {}
    blur_active = nil
    blur_ped = nil
    blur_age = 0.0
    blur_strength = 0.0
    blur_start = 0.0
end

notify_diving_blur = function(kind)
    if blur_seen[kind] then return end
    blur_seen[kind] = true
    local profile = diving_blur_profiles[kind]
    if profile == nil then return end
    if blur_active ~= nil and diving_blur_profiles[blur_active].strength > profile.strength then return end
    local ped = real_damage_get_player_ped()
    if ped == nil then return end
    local ok, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    if not ok or dead then return end
    blur_start = blur_strength
    blur_active = kind
    blur_ped = ped
    blur_age = 0.0
end

local blur_values = {}
local function update_diving_blur(dt)
    if deco_speed_state ~= "SANCTION THÉORIQUE" or not diving_detected then blur_seen.ascent = nil end
    if not deco_stop_violation_active then blur_seen.stop = nil end
    if not deco_surface_violation_active and #deco_surface_penalties == 0 then blur_seen.surface = nil end
    if blur_active == nil then return end
    local ped = real_damage_get_player_ped()
    if ped == nil or ped ~= blur_ped then
        clear_diving_blur()
        return
    end
    local ok_dead, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    if not ok_dead or dead then
        clear_diving_blur()
        return
    end
    local profile = diving_blur_profiles[blur_active]
    blur_age += math.max(0.0, dt)
    if blur_age >= profile.duration then
        clear_diving_blur()
        return
    end
    local rise = math.min(1.0, blur_age)
    blur_strength = blur_start + (profile.strength - blur_start) * rise
    if blur_age > profile.duration - 5.0 then
        blur_strength *= (profile.duration - blur_age) / 5.0
    end
    local values = blur_values
    for i, variable in ipairs(diving_blur_vars) do
        local ok, base = pcall(vise.native.call, blur_get, "u32->f32", variable.hash)
        if not ok or type(base) ~= "number" or base ~= base or math.abs(base) > 1000000 then
            clear_diving_blur()
            return
        end
        values[i] = base + (variable.target - base) * blur_strength
    end
    for i, variable in ipairs(diving_blur_vars) do
        local ok, applied = pcall(vise.native.call, blur_set, "u32,f32->b", variable.hash, values[i])
        if not ok or not applied then
            clear_diving_blur()
            return
        end
        blur_held[variable.hash] = true
    end
end
-- Phone application is optional and isolated from diving mechanics.
local dive_log_ui = nil
local dive_log_failed = false
do
    local ok, result = pcall(require, "realistic_diving_leonida_dive_log_ui")
    if ok and type(result) == "table" then
        dive_log_ui = result
    else
        dive_log_failed = true
        pcall(vise.log, "Leonida Dive Log: module unavailable: " .. tostring(result))
    end
end

local function run_dive_log(method, ...)
    if dive_log_failed or not dive_log_ui then return end
    local ok, err = pcall(dive_log_ui[method], ...)
    if not ok then
        dive_log_failed = true
        pcall(dive_log_ui.close)
        pcall(vise.log, "Leonida Dive Log disabled: " .. tostring(err))
    end
end

-- Read-only phone snapshot, using the same values as the Dive Computer records page.
local function application_reset_allowed()
    return stats_underwater_state == false and not diving_detected and not deco_active
        and not equipment.session and not dive_stats_active
        and not history.session and not history.cold and not history.pending and not history.wait_surface
        and history.enabled and dive_preferences.writable
end
local function reset_application()
    if not application_reset_allowed() then return false, "reinitialisation interdite pendant une immersion" end
    local called, root, prefs, why = pcall(history.store.full_reset, history.root,
        dive_preferences.schema, dive_preferences.value, true)
    if not called or not root then
        -- A write may have reached storage. No old cache may write again.
        history.enabled, dive_stats_storage_writable, dive_preferences.writable = false, false, false
        history.store.blocked = true
        return false, if called then why else "reinitialisation incertaine; recharger le script"
    end
    history.root, history.session, history.cold = root, nil, nil
    history.pending, history.wait_surface, history.provisional = false, false, false
    history.surface, history.checkpoint, history.retry = 0, 0, 0
    history.last_error, history.warn64, history.warn_full = nil, false, false
    history.generation, history.sent = history.generation + 1, -1
    dive_stats_global = history.store.copy(root.global)
    dive_stats_last = {max_depth_m=0, underwater_s=0, distance_m=0}
    dive_stats_current = history.store.copy(dive_stats_last)
    dive_stats_active, dive_stats_previous_position = false, nil
    dive_preferences.value = prefs
    dive_stats_refresh_cache()
    return true
end
local phone_sync = { open = false }
local guide_constants = {hold=compensation_hold_seconds, min=MIN_LOGGED_DIVE_SECONDS, surface=2}
local function display_round_key(n)
    local whole = math.floor(n)
    -- Keep exact half-way values distinct, regardless of printf tie rounding.
    if n - whole == 0.5 then return whole + 0.5 end
    return math.floor(n + 0.5)
end
local function distance_display_key(m, imperial)
    local threshold = if imperial then 1609.344 else 1000
    if m >= threshold then return -1 - display_round_key(m / threshold * 100) end
    return display_round_key(m * (if imperial then 3.280839895013123 else 1))
end
local function publish_dive_log_stats()
    if not dive_log_ui or dive_log_failed or not dive_log_ui.is_open() then
        phone_sync.open = false
        return
    end
    local opening = not phone_sync.open
    phone_sync.open = true
    local prefs = dive_preferences.value
    if opening or phone_sync.prefs ~= prefs then
        run_dive_log("set_preferences", prefs)
        phone_sync.prefs = prefs
        phone_sync.stats = nil
    end
    if opening then run_dive_log("set_guide_constants", guide_constants) end
    local allowed = application_reset_allowed()
    if opening or phone_sync.allowed ~= allowed then
        run_dive_log("set_reset_allowed", allowed)
        phone_sync.allowed = allowed
    end
    local pref_request = dive_log_ui.take_preferences_request()
    if pref_request then
        local called, ok, why = pcall(function()
            if pref_request.kind == "reset_all" then return reset_application() end
            if pref_request.kind == "save" then return dive_preferences.save(pref_request.value) end
            return false, "demande inconnue"
        end)
        if not called then why, ok = ok, false end
        if not ok then pcall(vise.log, "Dive preferences save: " .. tostring(why)) end
        run_dive_log("preferences_result", ok == true, dive_preferences.value)
    end
    local custom_id, name, note = dive_log_ui.take_custom_request()
    if custom_id then
        local called, ok, why = pcall(history.set_custom, custom_id, name, note)
        if not called then
            custom_log("stage=handler exception_type=" .. type(ok))
            why, ok = "erreur interne", false
        end
        custom_log("stage=ui_result ok=" .. tostring(ok == true))
        run_dive_log("custom_result", custom_id, name, note, ok, why)
    end
    if not dive_stats_storage_writable then
        if opening or phone_sync.stats ~= false then run_dive_log("set_stats", nil) end
        phone_sync.stats = false
        return
    end
    if history.sent ~= history.generation then
        local views = {}
        for i = #history.root.history, 1, -1 do
            table.insert(views, history.store.view(history.root.history[i]))
        end
        run_dive_log("set_history", views)
        history.sent = history.generation
    end
    local g, current = dive_stats_global, dive_stats_current
    local eligible = dive_stats_active and dive_stats_eligible(current.underwater_s)
    local active_time = if eligible then current.underwater_s else 0
    local active_distance = if eligible then current.distance_m else 0
    local depth = math.max(g.max_depth_m, if eligible then current.max_depth_m else 0)
    local longest = math.max(g.longest_dive_s, active_time)
    local distance = math.max(g.max_distance_m, active_distance)
    local count = g.dive_count + (if eligible then 1 else 0)
    local total_time = g.total_underwater_s + active_time
    local total_distance = g.total_distance_m + active_distance
    local imperial = prefs and prefs.units == "imperial"
    local dk = display_round_key(depth * (if imperial then 3.280839895013123 else 1) * 10)
    local lk, tk = math.floor(longest), math.floor(total_time)
    local mk, ak = distance_display_key(distance, imperial), distance_display_key(total_distance, imperial)
    local k = phone_sync.stats
    if not k or k.depth ~= dk or k.longest ~= lk or k.distance ~= mk or k.count ~= count
        or k.time ~= tk or k.total_distance ~= ak then
        run_dive_log("set_stats", {max_depth_m=depth, longest_dive_s=longest, max_distance_m=distance,
            dive_count=count, total_underwater_s=total_time, total_distance_m=total_distance})
        phone_sync.stats = {depth=dk, longest=lk, distance=mk, count=count, time=tk, total_distance=ak}
    end
    local id = dive_log_ui.take_delete_request()
    if id then
        local ok, why = history.delete(id)
        run_dive_log("delete_result", id, ok, why)
    end
    local favorite_id, favorite = dive_log_ui.take_favorite_request()
    if favorite_id then
        local called, ok, why = pcall(history.set_favorite, favorite_id, favorite)
        if not called then why, ok = ok, false end
        if not ok then pcall(vise.log, "Dive favorite save: " .. tostring(why)) end
        run_dive_log("favorite_result", favorite_id, favorite, ok, why)
    end
end
local deco_update_error_logged = false
local actor_ped, actor_character, actor_dead = nil, nil, false

local function reset_actor_dive_state()
    -- Close the old character's statistical session before replacing its
    -- transient state. A failed commit remains pending for the normal retry.
    if history.session and not history.provisional then
        local called, finished = pcall(history.finish, dive_stats_current, history.session)
        if not called or not finished then
            history.pending, history.retry = true, 0
        end
    elseif history.provisional then
        history.session, history.provisional = nil, false
        dive_stats_active, dive_stats_previous_position = false, nil
    end
    stop_pressure_sound()
    clear_diving_blur()
    table.clear(blur_seen)
    reset_dive_state()
    compensation_damage_elapsed, compensation_theoretical_damage = 0.0, 0.0
    deco_active, deco_was_underwater = false, false
    deco_reset_dive(true)
    table.clear(deco_surface_penalties)
    deco_surface_damage_this_tick = false
    deco_violation_theoretical_damage = 0.0
    for key in pairs(real_damage_last_seen) do
        real_damage_last_seen[key], real_damage_fraction[key] = 0.0, 0.0
    end
    equipment.session, equipment.state, equipment.raw = false, nil, nil
    equipment.candidate, equipment.samples, equipment.dry_seconds = nil, 0, 0.0
    dive_computer_visible, dive_computer_was_underwater = false, false
    dive_computer_page = 1
end

local function update_actor_context()
    local ped = real_damage_get_player_ped()
    if not ped then return false end
    local ok_character, character = pcall(vise.native.call, "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
    local ok_dead, dead = pcall(vise.native.call, "ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    if not ok_character or type(character) ~= "number" or not ok_dead or type(dead) ~= "boolean" then
        return false
    end
    if (actor_ped ~= nil and (actor_ped ~= ped or actor_character ~= character))
        or (dead and not actor_dead) then
        reset_actor_dive_state()
    end
    actor_ped, actor_character, actor_dead = ped, character, dead
    return not dead
end

vise.on_tick(function(dt: number)
    real_damage_clock += math.max(0, dt)
    if not update_actor_context() then
        diving_detected, depth_available, stats_underwater_state = false, false, nil
        deco_forget_sample()
        run_dive_log("update", dt)
        return
    end
    local ok = pcall(update_diving_state)
    if not ok then
        diving_detected = false
        depth_available = false
    end

    run_dive_log("update", dt)
    local equipment_ok = pcall(equipment.update, dt)
    if not equipment_ok then
        equipment.raw, equipment.wet, equipment.dry = nil, nil, false
    end
    local phone_open = dive_log_ui and not dive_log_failed and dive_log_ui.is_open()
    pcall(update_dive_computer_visibility)
    if not phone_open then pcall(update_dive_computer_page) end
    local mechanics_ok = pcall(update_compensation, dt)
    if not mechanics_ok then
        hold_elapsed = 0.0
    end

    pcall(update_pressure_sound, dt)

    local deco_ok, deco_error = pcall(deco_update, dt)
    if not deco_ok and not deco_update_error_logged then
        vise.log("DECOMPRESSION ERROR: " .. tostring(deco_error))
    end
    deco_update_error_logged = not deco_ok
    if not history.pending then pcall(history.observe) end
    pcall(dive_stats_update, dt)
    pcall(publish_dive_log_stats)

    pcall(update_diving_blur, dt)

    if apply_real_damage_deltas ~= nil then
        local damage_ok = pcall(apply_real_damage_deltas)
        if not damage_ok and not real_damage_faulted then
            real_damage_faulted = true
            vise.log("REAL_DAMAGE ERROR: central application failed; automatic application disabled")
        end
    end

    if dive_computer_visible and dive_computer_page == 1 then
        pcall(dive_computer_refresh_cache)
    elseif dive_computer_visible and dive_computer_page == 2 then
        pcall(dive_stats_refresh_cache)
    end
end)

vise.ui.on_hud(function()
    run_dive_log("draw")
    dive_computer_draw_hud()
end)

if type(vise) == "table" and type(vise.on_unload) == "function" then
    pcall(vise.on_unload, function()
        if dive_log_ui then pcall(dive_log_ui.close) end
        stop_pressure_sound()
        clear_diving_blur()
        if dive_stats_active then
            dive_stats_save(dive_stats_current)
        end
    end)
end
if TEST_MODE then vise.log("Realistic Diving diagnostics enabled") end
vise.log("Realistic Diving ready")






